--!strict
-- Rybareni na serveru (prototyp, Config.PROTOTYP.RYBARENI): mista u vody, cas zaberu, ulovek a odmena.
-- Klient posila jen "nahodil" (id mista), "sekl", "vytahl" a "dost". Druh ryby se losuje az pri zaberu a hracum
-- se rekne, az kdyz je venku. Kdo rybari a kde, je v atributu hrace Rybari (id mista), takze ho uvidi i ten,
-- kdo prijde pozdeji. Nic se neuklada: rekordy plati do konce navstevy, do profilu jde jen jidlo a zlato.
-- Zpravy klientum do 180 studu (Rybareni): { akce, hrac, ... }
--   hod { misto }             nahozeno, splavek leti na vodu
--   zaber                     splavek se potopil
--   tah { doba, velka }       hrac sekl vcas a tahne
--   brzy                      zatahl moc brzy, ceka dal
--   utekla                    zaber propasl nebo rybu nevytahl, splavek zustal ve vode
--   ulovek { ryba, cm, jidlo, zlato, mapa, prvni, rekord, nej }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Config = require(ReplicatedStorage.Shared.Config)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Pocasi = require(ReplicatedStorage.Shared.Pocasi)
local PokladyPravidla = require(ReplicatedStorage.Shared.Poklady)
local Ryby = require(ReplicatedStorage.Shared.Ryby)
local RybyModel = require(ReplicatedStorage.Shared.RybyModel)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Brzda = require(script.Parent.Parent.Brzda)
local Presun = require(script.Parent.Parent.Presun)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Parkour = require(script.Parent.Parkour)
local Poklady = require(script.Parent.Poklady)
local Tvorove = require(script.Parent.Tvorove)

local Rybareni = {}

type Rybar = {
	misto: Ryby.Misto,
	postava: Model,
	od: number, -- kdy sedl k vode
	faze: "ceka" | "zaber" | "tah" | "ukazuje",
	kdy: number, -- kdy tahle faze sama skonci
	tahOd: number,
	ryba: Ryby.Ryba?,
	marne: number,
}

local KROK = 0.1
local DOJDE = 1.5 -- sekund, nez se postava posadi na misto
local VODOROVNE = Vector3.new(1, 0, 1)

local rybari: { [Player]: Rybar } = {}
local rekordy: { [Player]: { [string]: number } } = {}
local priste: { [Player]: string } = {} -- zkusebni nabidka: co hraci zabere jako dalsi
local mapaZLahve: { [number]: number } = {} -- UserId -> kdy naposled nasel v lahvi kus mapy
local nahoda = Random.new()
local smi = Brzda.nova(6, 0.35)
local nejvetsi = 0
local tabule: { TextLabel } = {}

local function koren(postava: Model?): BasePart?
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	local r = postava and postava:FindFirstChild("HumanoidRootPart")
	return if postava and postava.Parent and clovek and clovek.Health > 0 and r and r:IsA("BasePart") then r else nil
end

local function poslat(z: { [string]: any }, kde: Vector3)
	for _, hrac in Players:GetPlayers() do
		local jeho = koren(hrac.Character)
		if hrac == z.hrac or (jeho and (jeho.Position - kde).Magnitude < Ryby.DOHLED) then
			Sit.zprava("Rybareni"):FireClient(hrac, z)
		end
	end
end

local function bojuje(hrac: Player): boolean
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local arena = ostrov and ostrov.obsah:FindFirstChild("Arena")
	return arena ~= nil and arena:FindFirstChild(Arena.JMENO_SOUBOJE) ~= nil
end

local function zaneprazdnen(hrac: Player): boolean
	return hrac:GetAttribute("OnCourse") == true or Parkour.lovi(hrac) or bojuje(hrac) or Data.data(hrac) == nil
end

-- Kolik lidi rybari u stejne vody (vcetne hrace)
local function spolu(skupina: string): number
	local n = 0
	for _, r in rybari do
		if r.misto.skupina == skupina then
			n += 1
		end
	end
	return n
end

local function ukoncit(hrac: Player)
	if rybari[hrac] then
		rybari[hrac] = nil
		if hrac.Parent then
			hrac:SetAttribute("Rybari", nil) -- klienti prut schovaji podle atributu
		end
	end
end

-- Splavek lezi ve vode a ceka se na zaber. letel = jeste musi dopadnout.
local function cekat(hrac: Player, r: Rybar, letel: boolean)
	r.faze, r.ryba = "ceka", nil
	r.kdy = os.clock() + (if letel then Ryby.HOD else 0) + (if priste[hrac] then 2.5 else Ryby.cekani(spolu(r.misto.skupina), nahoda))
end

local function nahodit(hrac: Player, r: Rybar)
	cekat(hrac, r, true)
	poslat({ akce = "hod", hrac = hrac, misto = r.misto.id }, r.misto.splavek)
end

local function zacit(hrac: Player, id: unknown)
	local misto = Ryby.misto(id)
	local postava = hrac.Character
	local r = koren(postava)
	if not misto or not postava or not r or rybari[hrac] or zaneprazdnen(hrac) then
		return
	end
	local d = r.Position - misto.sed.Position
	if (d * VODOROVNE).Magnitude > Ryby.DOSAH_VYZVY + 3 or math.abs(d.Y) > 8 then
		return
	end
	for _, jiny in rybari do
		if jiny.misto == misto then
			return
		end
	end
	Presun.vstat(postava)
	local novy: Rybar = { misto = misto, postava = postava, od = os.clock(), faze = "ceka", kdy = 0, tahOd = 0, ryba = nil, marne = 0 }
	rybari[hrac] = novy
	hrac:SetAttribute("Rybari", misto.id)
	nahodit(hrac, novy)
end

-- Kus mapy z lahve. Poklady umi kus jen vylosovat jako po uklizene prekazce (nejpozdeji osmy pokus ho da jiste).
local function kusMapy(hrac: Player, data: Data.DataHrace, kde: Vector3): boolean
	local ted = os.clock()
	if not Config.PROTOTYP.POKLADY or data.poklad.kusy >= PokladyPravidla.KUSU or ted - (mapaZLahve[hrac.UserId] or -math.huge) < Ryby.LAHEV_ZNOVU then
		return false
	end
	local melo = data.poklad.kusy
	for _ = 1, PokladyPravidla.JISTE do
		Poklady.odklizeno(hrac, kde)
		if data.poklad.kusy ~= melo then
			mapaZLahve[hrac.UserId] = ted
			return true
		end
	end
	return false
end

local function napsatRekord(kdo: string, ryba: string, cm: number)
	nejvetsi = cm
	for i, text in { kdo, Texty.RYBARENI.naTabuli(ryba, cm) } do
		if tabule[i] then
			tabule[i].Text = text
		end
	end
end

local function chytit(hrac: Player, r: Rybar)
	local data = Data.data(hrac)
	local ryba = r.ryba
	if not data or not ryba then
		ukoncit(hrac)
		return
	end
	local kde = r.misto.sed.Position
	local z: { [string]: any } = { akce = "ulovek", hrac = hrac, ryba = ryba.id, jidlo = ryba.jidlo, zlato = ryba.zlato or 0 }
	if ryba.id == "lahev" then
		z.mapa = kusMapy(hrac, data, kde)
		if not z.mapa then
			z.zlato = Ryby.LAHEV_ZLATO
		end
	elseif not ryba.tretka then
		if nahoda:NextNumber() < Ryby.BONUS then
			z.zlato += nahoda:NextInteger(Ryby.BONUS_ZLATO[1], Ryby.BONUS_ZLATO[2])
		end
		local cm = Ryby.delka(ryba, nahoda)
		local jeho = rekordy[hrac] or {}
		rekordy[hrac] = jeho
		z.cm = cm
		z.prvni = jeho[ryba.id] == nil
		z.rekord = not z.prvni and cm > jeho[ryba.id]
		jeho[ryba.id] = math.max(cm, jeho[ryba.id] or 0)
		if cm > nejvetsi then
			z.nej = true
			napsatRekord(hrac.DisplayName, ryba.jmeno, cm)
		end
	end
	data.jidlo += ryba.jidlo
	if z.zlato > 0 then
		Data.pridatZlato(hrac, z.zlato)
	end
	Data.zmeneno(hrac)
	priste[hrac] = nil
	r.faze, r.ryba, r.marne, r.kdy = "ukazuje", nil, 0, os.clock() + Ryby.UKAZKA
	poslat(z, kde)
	task.delay(0.9, function() -- cisla nahore pribudou, az ryba doleti
		if hrac.Parent and Data.data(hrac) then
			Tvorove.poslatStav(hrac)
		end
	end)
end

local function prijmout(hrac: Player, co: unknown, id: unknown)
	if not smi(hrac) then
		return
	end
	local r = rybari[hrac]
	if co == "nahodil" then
		zacit(hrac, id)
	elseif not r then
		return
	elseif co == "dost" then
		ukoncit(hrac)
	elseif co == "sekl" then
		local ted = os.clock()
		local ryba = r.ryba
		if r.faze == "zaber" and ryba then
			r.faze, r.marne, r.tahOd, r.kdy = "tah", 0, ted, ted + ryba.tah + Ryby.LIMIT_TAHU
			poslat({ akce = "tah", hrac = hrac, doba = ryba.tah, velka = ryba.tah >= 2.3 }, r.misto.splavek)
		elseif r.faze == "ceka" then
			-- Vyplasil ryby. Cekani se jen prodlouzi, zatahnout naslepo se nevyplati.
			r.kdy = math.max(r.kdy, ted + Ryby.PLASENI)
			poslat({ akce = "brzy", hrac = hrac }, r.misto.splavek)
		end
	elseif co == "vytahl" then
		local ryba = r.ryba
		if r.faze == "tah" and ryba and os.clock() - r.tahOd >= ryba.tah * Ryby.TAH_OD then
			chytit(hrac, r)
		end
	end
end

local function plati(hrac: Player, r: Rybar, ted: number): boolean
	local telo = koren(r.postava)
	if not telo or hrac.Character ~= r.postava or zaneprazdnen(hrac) then
		return false
	end
	local d = telo.Position - r.misto.sed.Position
	return ted - r.od < DOJDE or ((d * VODOROVNE).Magnitude <= Ryby.DOSAH and math.abs(d.Y) <= 7)
end

local function krok()
	local ted = os.clock()
	for hrac, r in rybari do
		if not plati(hrac, r, ted) then
			ukoncit(hrac)
		elseif ted < r.kdy then
			continue
		elseif r.faze == "ceka" then
			local pocasi = Pocasi.stav(os.time())
			local zkusebni = Ryby.najit(priste[hrac])
			r.ryba = zkusebni or Ryby.vylosovat(r.misto.kde, Ryby.doba(workspace:GetServerTimeNow()), if pocasi then pocasi.druh else nil, nahoda)
			r.faze, r.kdy = "zaber", ted + Ryby.OKNO + Ryby.REZERVA
			poslat({ akce = "zaber", hrac = hrac }, r.misto.splavek)
		elseif r.faze == "ukazuje" then
			nahodit(hrac, r)
		else -- propasl zaber nebo rybu nevytahl
			r.marne += 1
			if r.marne >= Ryby.MARNYCH then
				ukoncit(hrac)
			else
				cekat(hrac, r, false)
				poslat({ akce = "utekla", hrac = hrac }, r.misto.splavek)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Vybaveni u vody
---------------------------------------------------------------------------------------------------

local rgb = Color3.fromRGB
local DREVO = rgb(120, 84, 56)
local KREM, INK, ZLATA = rgb(255, 249, 223), rgb(20, 32, 57), rgb(255, 223, 75)

local function dil(rodic: Instance, jmeno: string, misto: CFrame, velikost: Vector3, barva: Color3): Part
	local p = Studs.dil(rodic, jmeno, misto, velikost, barva)
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	return p
end

-- Kbelik s rybou, ktera kouka ven (6 dilu a ryba)
local function kbelik(rodic: Instance, m: CFrame, ryba: string)
	dil(rodic, "Bucket", m * CFrame.new(0, 0.6, 0), Vector3.new(1.2, 1.2, 1.2), rgb(64, 148, 240))
	dil(rodic, "BucketRim", m * CFrame.new(0, 1.2, 0), Vector3.new(1.4, 0.2, 1.4), KREM).CastShadow = false
	dil(rodic, "BucketWater", m * CFrame.new(0, 1.28, 0), Vector3.new(1.05, 0.1, 1.05), rgb(150, 222, 250)).CastShadow = false
	RybyModel.pohnout(RybyModel.postavit(rodic, ryba, m, 0.6), m * CFrame.new(0, 1.3, 0) * CFrame.Angles(math.rad(65), 0, 0), 0.4)
end

-- Tabule s nejvetsim ulovkem. Stoji ve vode za kulem mezi misty a vys nez jeho lucerna: je videt pres cele
-- molo a nikomu, kdo sedi u vody, neprekazi v zaberu ani prutu.
local function postavitTabuli(rodic: Instance)
	local a = Ryby.UHEL_PRISTAVU
	local kde = (Molo.STRED * CFrame.new(math.sin(a) * 41.4, 0, math.cos(a) * 41.4)).Position
	local m = CFrame.lookAt(kde, Vector3.new(Molo.STRED.X, kde.Y, Molo.STRED.Z)) -- celem ke stredu mola
	for _, x in { -0.8, 0.8 } do
		dil(rodic, "BoardPost", m * CFrame.new(x, 1.5, 0), Vector3.new(0.6, 14, 0.6), DREVO)
	end
	local cedule = m * CFrame.new(0, 8.6, -0.4) * CFrame.Angles(math.rad(-6), 0, 0)
	dil(rodic, "BoardFrame", cedule * CFrame.new(0, 0, 0.1), Vector3.new(6.6, 3.4, 0.4), DREVO)
	local deska = dil(rodic, "Board", cedule, Vector3.new(6, 2.8, 0.4), rgb(36, 62, 100))
	deska.FrontSurface = Enum.SurfaceType.Smooth
	dil(rodic, "BoardRoof", cedule * CFrame.new(0, 1.9, -0.2), Vector3.new(7.2, 0.4, 1.4), rgb(64, 148, 240))
	RybyModel.pohnout(RybyModel.postavit(rodic, "zlatakoi", m, 1.3), cedule * CFrame.new(0, 2.8, -0.2) * CFrame.Angles(0, math.rad(90), 0), 0.25)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "BiggestCatch"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.MaxDistance = 90
	gui.LightInfluence = 0.6
	gui.Parent = deska
	local function radek(jmeno: string, y: number, vyska: number, barva: Color3, text: string): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = jmeno
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0.04, y)
		t.Size = UDim2.fromScale(0.92, vyska)
		t.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
		t.TextScaled = true
		t.TextColor3 = barva
		t.TextStrokeColor3 = INK
		t.TextStrokeTransparency = 0
		t.Text = text
		t.Parent = gui
		return t
	end
	radek("Title", 0.05, 0.28, ZLATA, Texty.RYBARENI.tabule)
	tabule[1] = radek("Who", 0.35, 0.3, KREM, Texty.RYBARENI.prazdna)
	tabule[2] = radek("Fish", 0.67, 0.27, KREM, Texty.RYBARENI.prazdna2)
end

local function postavit()
	local model = Instance.new("Model")
	model.Name = "FishingSpots"
	postavitTabuli(model)
	local a = Ryby.UHEL_PRISTAVU + math.rad(7.2)
	kbelik(model, Molo.STRED * CFrame.new(math.sin(a) * 36.4, 0, math.cos(a) * 36.4) * CFrame.Angles(0, 0.6, 0), "makrela")
	-- Doma kbelik u leve hrany mola, kousek pred mistem
	for _, m in Ryby.MISTA do
		if m.kde == "domov" and string.sub(m.id, -2) == "_1" then
			local ostrov = tonumber(string.match(m.id, "^o(%d+)_"))
			if ostrov then
				kbelik(model, Ryby.uMolaDoma(ostrov) * CFrame.new(-1.6, 0.2, -6.4), "platys")
			end
		end
	end
	model.Parent = workspace
end

---------------------------------------------------------------------------------------------------

-- Zkusebni nabidka: postavi hrace k volnemu mistu v pristavu a dalsi zaber bude vzacny (pokazde jiny)
local ZKUSEBNI = { "zlatakoi", "hvezdice", "mecoun", "duhovka", "uhor", "lahev", "bota" }
local zkousek = 0
function Rybareni.zkusebne(hrac: Player)
	local postava = hrac.Character
	if not Config.PROTOTYP.RYBARENI or not postava or not koren(postava) or zaneprazdnen(hrac) then
		return
	end
	ukoncit(hrac)
	local obsazeno: { [string]: boolean } = {}
	for _, r in rybari do
		obsazeno[r.misto.id] = true
	end
	for _, misto in Ryby.MISTA do
		if misto.kde == "pristav" and not obsazeno[misto.id] then
			priste[hrac] = ZKUSEBNI[zkousek % #ZKUSEBNI + 1]
			zkousek += 1
			Presun.na(postava, misto.sed * CFrame.new(0, 3.6, 2.5))
			return
		end
	end
end

function Rybareni.init()
	if Config.PROTOTYP.RYBARENI then
		postavit()
	end
end

function Rybareni.start()
	if not Config.PROTOTYP.RYBARENI then
		return
	end
	Sit.zprava("Rybareni").OnServerEvent:Connect(prijmout)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		ukoncit(hrac)
		rekordy[hrac], priste[hrac] = nil, nil
		local ted = os.clock()
		for id, kdy in mapaZLahve do
			if ted - kdy >= Ryby.LAHEV_ZNOVU then
				mapaZLahve[id] = nil
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(KROK)
			krok()
		end
	end)
end

return Rybareni
