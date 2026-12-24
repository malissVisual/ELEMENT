--!strict
-- Zlata stopa k mistu, o kterem prave mluvi rada nahore (24. 12.). Male sipky bezi po zemi kousek pred hracem
-- cestou, kudy se da opravdu projit, a nad cilem se houpe velka sipka. Vidi ji jen tento hrac.
--   prvni kroky (client/Odemceni)   vede sama
--   potom                           jen k ukolu, ktery si hrac vybral v seznamu ukolu (client/HudRada)
-- Cestu s vejcem k vezi kresli Controllers/Prilet. Cile se ctou z rady a ze stavu, nic se neposila serveru.
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Skalky = require(ReplicatedStorage.Shared.Skalky)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Okna = require(script.Parent.Parent.Okna)
local Sceny = require(script.Parent.Parent.Sceny)
local Smerovka = require(script.Parent.Parent.Smerovka)
local Hud = require(script.Parent.Hud)

local Stopa = {}

local SIPEK = 5
local ROZESTUP = 5
local BEH = 3.5 -- studu za sekundu
local OD_HRACE = 3
local VELIKOST = 0.7 -- sipka nad cilem proti te u veze
local U_CILE, ZASE = 9, 14 -- od okraje cile: tady sipky zmizi a odtud zase vedou
local PREPOCET = 1.5 -- jak casto nejvys se hleda cesta
local ZE_STOPY = 9 -- studu od cesty, pak se hleda nova
local DOHLED = 260 -- dal se cesta nehleda

-- misto = na zemi, okolo = kolik studu od nej saha stavba, vyska = kde se houpe sipka
type Cil = { klic: string, misto: Vector3, okolo: number, vyska: number }
type Znacky = { slozka: Folder, velka: Model, male: { Model } }

local hrac = Players.LocalPlayer
local znacky: Znacky? = nil
local cil: Cil? = nil
local cesta: { Vector3 } = {}
local cestaKam: Vector3? = nil
local hledanoV = 0
local hleda = false
local uCile = false

local function koren(): BasePart?
	local postava = hrac.Character
	local dil = postava and postava:FindFirstChild("HumanoidRootPart")
	return if dil and dil:IsA("BasePart") then dil else nil
end

local function ostrov(): (CFrame?, Instance?)
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local model = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	if model and model:IsA("Model") then
		return model:GetPivot(), model:FindFirstChild("Obsah")
	end
	return nil, nil
end

-- Kam ve svete rada posila. nil = resi se v okne nebo misto nema.
local function najitCil(rada: Hud.RadaTed, ja: Vector3): Cil?
	local povrch, obsah = ostrov()
	if not povrch or not obsah then
		return nil
	end
	local s = rada.stav
	local nej: Cil? = nil
	local nejDaleko = math.huge
	local function zkusit(klic: string, misto: Vector3, okolo: number, vyska: number)
		local daleko = (misto - ja).Magnitude
		if daleko < nejDaleko then
			nej, nejDaleko = { klic = klic, misto = misto, okolo = okolo, vyska = vyska }, daleko
		end
	end
	local function habitat(h: any)
		zkusit("h" .. h.id, Stavby.svet(povrch, h.o, h.x, h.z).Position, Stavby.stranaHabitatu(h) / 2, 13)
	end

	local citac = rada.citac
	if citac == "nese" and s.startHotov == false then
		zkusit("vejce", (povrch * CFrame.new(Stavby.DVOREK.x, 0, Stavby.DVOREK.z)).Position, 4, 11)
	elseif citac == "nese" then
		-- Nejblizsi hnizdo v mori, ze ktereho jde prave ted vejce vzit (vyzvu zapina Controllers/Skalky)
		local skalky = workspace:FindFirstChild(Skalky.SLOZKA)
		for _, skala in if skalky then skalky:GetChildren() else {} do
			local hnizdo = skala:FindFirstChild("Nest")
			local vyzva = hnizdo and hnizdo:FindFirstChildWhichIsA("ProximityPrompt", true)
			if hnizdo and hnizdo:IsA("BasePart") and vyzva and vyzva.Enabled then
				zkusit(skala.Name, hnizdo.Position, 4, 9)
			end
		end
	elseif citac == "budov" and rada.obrazek == "Krumpac" then
		for typ, m in s.ruiny or {} do
			if (m :: any).stavba then
				zkusit("ruina" .. typ, Stavby.svet(povrch, m.o, m.x, m.z).Position, Stavby.strana(typ) / 2, 12)
			end
		end
	elseif citac == "osazeno" or (citac == "jidlo" and rada.obrazek == "Farma") then
		for i, farma in s.zahony do
			if farma.plevel or farma.stavi then
				continue
			end
			local pole = s.farma[i]
			local prazdne = not pole or pole.plodina == ""
			if prazdne == (citac == "osazeno") and (prazdne or pole.zbyva <= rada.ubehlo) then
				zkusit("f" .. i, Stavby.svet(povrch, farma.o, farma.x, farma.z).Position, Stavby.stranaFarmy(farma) / 2, 13)
			end
		end
	elseif citac == "vypleto" then
		for i, farma in s.zahony do
			if farma.plevel then
				zkusit("f" .. i, Stavby.svet(povrch, farma.o, farma.x, farma.z).Position, Stavby.stranaFarmy(farma) / 2, 13)
			end
		end
	elseif citac == "vyvoj" then
		-- Nejmladsi mazlicek, ktery jeste roste
		local domov, level = 0, Config.TVOROVE.MAX_LEVEL
		for _, tvor in s.tvorove do
			if tvor.level < level then
				domov, level = tvor.domov, tvor.level
			end
		end
		for _, h in s.habitaty do
			if h.id == domov then
				habitat(h)
			end
		end
	elseif citac == "zlato" then
		for _, h in s.habitaty do
			local model = obsah:FindFirstChild("Habitat_" .. h.id)
			if model and model:FindFirstChild("Coin") then
				habitat(h)
			end
		end
	elseif #rada.kusy > 0 then
		for _, k in rada.kusy do
			if Zony.lezi(s.zony[k.zona] or 0, k.kus) then
				zkusit(`k{k.zona}:{k.kus}`, Zony.kus(povrch, k.zona, k.kus).Position, 2, 7)
			end
		end
	elseif citac == "parcel" then
		for zona = 1, #s.zony do
			if Zony.lzeKoupit(s.zony, zona) then
				zkusit("p" .. zona, Zony.cedule(povrch, zona).Position, 1, 9)
			end
		end
	elseif citac == "useku" then
		local mosty = s.mosty or {}
		local usek = Mosty.dalsi(mosty, Mosty.cil(mosty, s.zony))
		if usek then
			zkusit("m" .. usek, Mosty.ploska(povrch, usek).Position, 0, 8)
		end
	elseif rada.obrazek == "Krizeni" then
		local chovna = s.chovna
		if chovna then
			zkusit("chovna", Stavby.svet(povrch, chovna.o, chovna.x, chovna.z).Position, Stavby.strana("chovna") / 2, 16)
		end
	end
	return nej
end

-- Cesta od hrace k okraji cile. Kdyz se tam projit neda, zustane jen velka sipka nad cilem.
local function hledatCestu(od: Vector3, c: Cil)
	hledanoV = os.clock()
	hleda = true
	cestaKam = c.misto
	task.spawn(function()
		local smer = (od - c.misto) * Vector3.new(1, 0, 1)
		local kam = c.misto
		if smer.Magnitude > 0.5 then
			kam += smer.Unit * math.min(c.okolo + 3, smer.Magnitude)
		end
		local body: { Vector3 } = {}
		local p = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 5 })
		local ok = pcall(function()
			p:ComputeAsync(od, kam + Vector3.new(0, 1, 0))
		end)
		if ok and p.Status == Enum.PathStatus.Success then
			for _, bod in p:GetWaypoints() do
				table.insert(body, bod.Position)
			end
		else
			hledanoV = os.clock() + 3 -- neda se tam dojit: dalsi pokus az za chvili
		end
		if cil and cil.klic == c.klic then
			cesta = body
		end
		hleda = false
	end)
end

local function schovat()
	local z = znacky
	if z then
		znacky = nil
		z.slozka:Destroy()
	end
	cil, cestaKam, uCile = nil, nil, false
	table.clear(cesta)
end

local function postavit(): Znacky
	local slozka = Instance.new("Folder")
	slozka.Name = "NextStep"
	local velka = Smerovka.dolu(slozka)
	velka:ScaleTo(VELIKOST)
	local male: { Model } = {}
	for i = 1, SIPEK do
		male[i] = Smerovka.naZemi(slozka)
		Smerovka.pruhlednost(male[i], 1)
	end
	slozka.Parent = workspace
	return { slozka = slozka, velka = velka, male = male }
end

-- Kde na ceste hrac je: delka od zacatku a vzdalenost od ni
local function naCeste(ja: Vector3): (number, number)
	local ubehlo, nejKde, nejDaleko = 0, 0, math.huge
	for i = 1, #cesta - 1 do
		local a, b = cesta[i], cesta[i + 1]
		local usecka = b - a
		local delka = usecka.Magnitude
		if delka > 0.01 then
			local t = math.clamp((ja - a):Dot(usecka) / (delka * delka), 0, 1)
			local daleko = ((a + usecka * t - ja) * Vector3.new(1, 0, 1)).Magnitude
			if daleko < nejDaleko then
				nejKde, nejDaleko = ubehlo + delka * t, daleko
			end
			ubehlo += delka
		end
	end
	return nejKde, nejDaleko
end

-- Bod a smer v dane delce cesty (nil = za koncem)
local function bodCesty(kde: number): (Vector3?, Vector3?)
	for i = 1, #cesta - 1 do
		local usecka = cesta[i + 1] - cesta[i]
		local delka = usecka.Magnitude
		if delka > 0.01 then
			if kde <= delka then
				return cesta[i] + usecka * (kde / delka), usecka.Unit
			end
			kde -= delka
		end
	end
	return nil, nil
end

local function kreslit(z: Znacky, c: Cil, ja: Vector3)
	local ted = os.clock()
	z.velka:PivotTo(CFrame.new(c.misto + Vector3.new(0, c.vyska + 0.7 * math.sin(ted * 4), 0)) * CFrame.Angles(0, ted * 1.4, 0))
	local od = if #cesta > 1 then (naCeste(ja)) else 0
	for i, sipka in z.male do
		local kde = OD_HRACE + (i - 1) * ROZESTUP + (ted * BEH) % ROZESTUP
		local bod: Vector3?, smer: Vector3? = nil, nil
		if not uCile then
			bod, smer = bodCesty(od + kde)
		end
		if bod and smer and math.abs(smer.Y) < 0.95 then
			-- Prvni sipka se rozsviti a posledni zhasne, at zadna neproblikne
			local podil = math.clamp((kde - OD_HRACE) / 3, 0, 1) * math.clamp((OD_HRACE + SIPEK * ROZESTUP - kde) / 4, 0, 1)
			Smerovka.pruhlednost(sipka, 1 - 0.8 * podil)
			local zeme = bod + Vector3.new(0, 0.2, 0)
			sipka:PivotTo(CFrame.lookAt(zeme, zeme + smer))
		else
			Smerovka.pruhlednost(sipka, 1)
		end
	end
end

-- Ctyrikrat za sekundu: kam vest a jestli vubec
local function rozhodnout()
	local dil = koren()
	local rada = Hud.rada()
	local smi = dil ~= nil and rada ~= nil
		and rada.vede
		and Sceny.jsemDoma() and Okna.volno() and not Sceny.beziFilm()
		and hrac.Character ~= nil and hrac.Character:FindFirstChild("CarriedEgg") == nil
	if not smi or not dil or not rada then
		schovat()
		return
	end
	local ja = dil.Position
	local novy = najitCil(rada, ja)
	if not novy then
		schovat()
		return
	end
	local stary = cil
	if not stary or stary.klic ~= novy.klic then
		table.clear(cesta)
		cestaKam, uCile = nil, false
	end
	cil = novy
	local daleko = ((novy.misto - ja) * Vector3.new(1, 0, 1)).Magnitude - novy.okolo
	uCile = daleko < (if uCile then ZASE else U_CILE)
	znacky = znacky or postavit()
	if uCile or hleda or daleko > DOHLED or os.clock() - hledanoV < PREPOCET then
		return
	end
	local _, vedle = naCeste(ja)
	if cestaKam ~= novy.misto or vedle > ZE_STOPY then
		hledatCestu(ja, novy)
	end
end

function Stopa.start()
	local minule = 0
	RunService.Heartbeat:Connect(function()
		local ted = os.clock()
		if ted - minule >= 0.25 then
			minule = ted
			rozhodnout()
		end
		local z, c, dil = znacky, cil, koren()
		if z and c and dil then
			kreslit(z, c, dil.Position)
		end
	end)
end

return Stopa
