--!strict
-- Mazlicci se ve svem habitatu prochazeji (zadani autora 19. 12.). Jen pohled na klientovi:
-- server stavi modely Tvor_<id> ve slozce Habitat_<id> a v atributech slozky rika, kde je podlaha
-- (Podlaha) a jak daleko od stredu se smi chodit (Vybeh). Nic se neposila ani neuklada.
-- Kdyz hrac prijde blizko, mazlicek se zastavi, otoci se k nemu a chvili stoji. Pak ho muze pozdravit
-- Pozdrav, ktery hybe vnitrnim modelem Vzhled vzhledem k vnejsimu (ten se pri tom smi dal otacet).
-- Kdyz server model postavi znovu (krmeni zvedlo uroven, pribyl soused, vybeh se vylepsil), mazlicek
-- zustane stat tam, kde byl: polohu si pamatujeme podle jmena a novy model se na ni vrati.
-- Atribut Rezie (os.clock(), do kdy) na modelu Tvor_<id>: po tu dobu mazlickem hybe nekdo jiny
-- (Controllers/Krmeni pri krmeni a dorustani), tady jen stoji a dycha.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Pohyb = require(script.Parent.Parent.PohybMazlicka)

local Prochazka = {}

type Chuze = {
	x: number, -- kde mazlicek je (od stredu podlahy)
	z: number,
	cilX: number,
	cilZ: number,
	smer: number, -- kam se diva (uhel kolem Y)
	ceka: number, -- os.clock(), do kdy stoji
	krok: number, -- faze kroku podle ujite vzdalenosti
	kostra: Pohyb.Kostra?,
	podlaha: CFrame, -- podlaha, pro kterou stav plati (po prestavbe habitatu zacina znovu)
	polomer: number, -- polovina pudorysu modelu (server ji dava do atributu Polomer)
	naposled: number, -- os.clock(), kdy se s nim naposled pocitalo
}

local RYCHLOST = 2.4 -- studu za sekundu
local OTACENI = 5 -- jak rychle se otaci (vyssi = rychleji)
local BLIZKO = 17 -- kdyz je hrac takhle blizko, mazlicek se zastavi (Pozdrav zdravi do 14 studu)
local STOJI = 2.2 -- jak dlouho po odchodu hrace jeste stoji (pozdrav trva 1,65 s)
local DOHLED = 170 -- dal od kamery se nic nehybe
local NAVAZAT = 0.6 -- model postaveny znovu do teto doby navaze na polohu predchoziho

local hrac = Players.LocalPlayer
local chuze: { [Model]: Chuze } = setmetatable({}, { __mode = "k" }) :: any
-- Posledni stav kazdeho mazlicka podle cesty ve svete (ostrov, vybeh, id): prezije vymenu modelu
local pamet: { [string]: Chuze } = {}
local nahoda = Random.new()

-- Nejkratsi rozdil dvou uhlu
local function rozdil(a: number, b: number): number
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

local function novyCil(stav: Chuze, vybeh: number)
	stav.cilX = nahoda:NextNumber(-vybeh, vybeh)
	stav.cilZ = nahoda:NextNumber(-vybeh, vybeh - 1.8) -- pred kulisami zadniho plotu
end

-- Odstup dvou mazlicku je soucet jejich polomeru (mlade 0,6 az 0,8 studu, dospely az 2,2).
-- Kridla se smeji trochu prekryt, proto jen 85 %.
local ODSTUP = 0.85
local POLOMER = 1.6 -- kdyz model polomer nema (zalozni vzhled)

-- Kdyz se z pohledu hrace potkaji dve jmenovky, nechame tu blizsi.
-- Poradi se meni jen pri prekryvu. Na vzdalenych ostrovech to resi MaxDistance.
local function jmenovky(kamera: Camera, tvorove: { Model })
	local radky: { { gui: BillboardGui, bod: Vector3 } } = {}
	for _, tvor in tvorove do
		local vzhled = tvor:FindFirstChild("Vzhled")
		local hlava = vzhled and vzhled:FindFirstChild("Head")
		if not hlava or not hlava:IsA("BasePart") then continue end
		local gui = hlava:FindFirstChildOfClass("BillboardGui")
		if not gui then continue end
		local bod, videt = kamera:WorldToViewportPoint(hlava.Position + kamera.CFrame.UpVector * gui.StudsOffset.Y)
		if videt and bod.Z > 0 then
			table.insert(radky, { gui = gui, bod = bod })
		else
			gui.Enabled = true
		end
	end
	table.sort(radky, function(a, b) return a.bod.Z < b.bod.Z end)
	local ohnisko = kamera.ViewportSize.Y / (2 * math.tan(math.rad(kamera.FieldOfView) / 2))
	for i, r in radky do
		local videt = true
		for j = 1, i - 1 do
			local pred = radky[j]
			local rozdilBodu = r.bod - pred.bod
			local meritko = ohnisko / pred.bod.Z
			if pred.gui.Enabled and math.abs(rozdilBodu.X) < math.min(128, 6 * meritko)
				and math.abs(rozdilBodu.Y) < math.min(22, meritko + 4) then
				videt = false
				break
			end
		end
		r.gui.Enabled = videt
	end
end

-- Dorazil model ze serveru cely? Prenos ho nekdy rozdeli do dvou snimku; kdybychom ho usadili driv,
-- pozdejsi dily by zustaly stat na miste ze serveru. Server proto posila pocet dilu v atributu Dilu.
-- Kdo ho nema nebo ceka dele nez sekundu, bere se jako cely.
-- Neuplny model je do te doby mistne pruhledny, at na miste ze serveru neproblikne jeho torzo.
local cele: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local videnOd: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any
local skryte: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Prochazka.uplny(model: Model): boolean
	if cele[model] then
		return true
	end
	local dilu = model:GetAttribute("Dilu")
	local ted = os.clock()
	local od = videnOd[model]
	if not od then
		videnOd[model] = ted
		od = ted
	end
	if typeof(dilu) == "number" and ted - od < 1 then
		local mam = 0
		for _, prvek in model:GetDescendants() do
			if prvek:IsA("BasePart") then
				mam += 1
			end
		end
		if mam < dilu then
			return false
		end
	end
	cele[model] = true
	if skryte[model] then
		skryte[model] = nil
		for _, prvek in model:GetDescendants() do
			if prvek:IsA("BasePart") then
				prvek.LocalTransparencyModifier = 0
			end
		end
	end
	return true
end

local function pohnout(model: Model, podlaha: CFrame, vybeh: number, dt: number, ted: number, clovek: Vector3?, sousede: { Model })
	local stav = chuze[model]
	if not stav and not Prochazka.uplny(model) then
		return -- zbytek modelu teprve prijde
	end
	if not stav or stav.podlaha ~= podlaha then
		local mistne = podlaha:ToObjectSpace(model:GetPivot())
		local _, otoceni = mistne:ToOrientation()
		local polomer = model:GetAttribute("Polomer")
		local novy: Chuze = {
			x = math.clamp(mistne.X, -vybeh, vybeh),
			z = math.clamp(mistne.Z, -vybeh, vybeh),
			cilX = 0,
			cilZ = 0,
			smer = otoceni,
			ceka = ted + nahoda:NextNumber(0.3, 2.5),
			krok = nahoda:NextNumber(0, 6),
			podlaha = podlaha,
			polomer = if typeof(polomer) == "number" then polomer else POLOMER,
			naposled = ted,
		}
		novyCil(novy, vybeh)
		-- Server model vymenil: mazlicek navaze tam, kde stal ten predchozi
		local klic = model:GetFullName()
		local minuly = pamet[klic]
		if minuly and minuly ~= stav and ted - minuly.naposled < NAVAZAT then
			novy.x = math.clamp(minuly.x, -vybeh, vybeh)
			novy.z = math.clamp(minuly.z, -vybeh, vybeh)
			novy.smer = minuly.smer
			novy.cilX = math.clamp(minuly.cilX, -vybeh, vybeh)
			novy.cilZ = math.clamp(minuly.cilZ, -vybeh, vybeh - 1.8)
			novy.ceka = minuly.ceka
			novy.krok = minuly.krok
			minuly.kostra = nil
			model:PivotTo(podlaha * CFrame.new(novy.x, 0, novy.z) * CFrame.Angles(0, novy.smer, 0))
		end
		pamet[klic] = novy
		chuze[model] = novy
		stav = novy
	end
	stav.naposled = ted
	-- Rezie: mazlickem prave hybe scena krmeni nebo dorustani, tady jen stoji a dycha
	local rezie = model:GetAttribute("Rezie")
	local drzi = typeof(rezie) == "number" and ted < rezie
	if drzi then
		stav.ceka = math.max(stav.ceka, (rezie :: number) + 0.5)
	end
	local predX, predZ = stav.x, stav.z
	local cilSmer = stav.smer
	local uHrace = drzi
	if clovek and not drzi then
		local kde = podlaha:PointToObjectSpace(clovek)
		local dx, dz = kde.X - stav.x, kde.Z - stav.z
		if math.abs(kde.Y) < 12 and dx * dx + dz * dz < BLIZKO * BLIZKO then
			uHrace = true
			stav.ceka = math.max(stav.ceka, ted + STOJI)
			-- Otoci se celem k hraci: Pozdrav zdravi jen toho, kdo stoji pred mazlickem
			if dx * dx + dz * dz > 1 then
				cilSmer = math.atan2(-dx, -dz)
			end
		end
	end
	if not uHrace and ted >= stav.ceka then
		local dx, dz = stav.cilX - stav.x, stav.cilZ - stav.z
		local zbyva = math.sqrt(dx * dx + dz * dz)
		if zbyva < 0.25 then
			stav.ceka = ted + nahoda:NextNumber(1.2, 4.5)
			novyCil(stav, vybeh)
		else
			cilSmer = math.atan2(-dx, -dz)
			-- Jde, az kdyz je skoro otoceny k cili
			if math.abs(rozdil(stav.smer, cilSmer)) < 0.6 then
				local ujde = math.min(zbyva, RYCHLOST * dt)
				stav.x += dx / zbyva * ujde
				stav.z += dz / zbyva * ujde
			end
		end
	end
	-- Mazlicci si nelezou do cesty: kdo je moc blizko jineho, ustoupi a najde si jiny cil
	if not uHrace then
		for _, soused in sousede do
			local jiny = if soused ~= model then chuze[soused] else nil
			if jiny and jiny.podlaha == podlaha then
				local dx, dz = stav.x - jiny.x, stav.z - jiny.z
				local d = math.sqrt(dx * dx + dz * dz)
				local ROZESTUP = (stav.polomer + jiny.polomer) * ODSTUP
				if d < ROZESTUP then
					if d < 0.05 then
						dx, dz, d = nahoda:NextNumber(-1, 1), nahoda:NextNumber(-1, 1), 1
					end
					local ustup = math.min(ROZESTUP - d, RYCHLOST * dt)
					stav.x = math.clamp(stav.x + dx / d * ustup, -vybeh, vybeh)
					stav.z = math.clamp(stav.z + dz / d * ustup, -vybeh, vybeh - 1.8)
					local kCili = math.sqrt((stav.cilX - jiny.x) ^ 2 + (stav.cilZ - jiny.z) ^ 2)
					if kCili < ROZESTUP then
						novyCil(stav, vybeh)
					end
				end
			end
		end
	end
	local draha = math.sqrt((stav.x - predX)^2 + (stav.z - predZ)^2)
	if not drzi and (draha > 0 or math.abs(rozdil(stav.smer, cilSmer)) >= 0.01) then
		stav.smer += rozdil(stav.smer, cilSmer) * math.min(1, dt * OTACENI)
		model:PivotTo(podlaha * CFrame.new(stav.x, 0, stav.z) * CFrame.Angles(0, stav.smer, 0))
	end
	local kamera = workspace.CurrentCamera
	if not kamera then return end
	local kdeJe = model:GetPivot().Position
	local vzdalenost = (kamera.CFrame.Position - kdeJe).Magnitude
	-- Hrac s oddalenou kamerou stoji u mazlicka: jemne pohyby ma videt taky, proto se pocita i vzdalenost postavy
	local postava = Players.LocalPlayer.Character
	if postava then
		vzdalenost = math.min(vzdalenost, (postava:GetPivot().Position - kdeJe).Magnitude + 12)
	end
	-- Kostra jen zblizka; mazlicek, ktery prave dorusta (atribut Roste), ji dostane i z dalky
	if not stav.kostra and (vzdalenost <= 46 or model:GetAttribute("Roste") ~= nil) then
		stav.kostra = Pohyb.priprav(model)
	end
	local kostra = stav.kostra
	if kostra then
		stav.krok += draha / (1.85 * kostra.krok)
		Pohyb.kresli(kostra, ted, stav.krok, draha > 0.001, vzdalenost)
	end
end

-- Hned ted spocita polohu a postoj jednoho mazlicka (bez chuze). Vola se pro model, ktery server prave
-- postavil znovu, at se na sve misto a do sve velikosti dostane driv, nez ho hrac poprve uvidi.
function Prochazka.hned(model: Model)
	local slozka = model.Parent
	local podlaha = slozka and slozka:GetAttribute("Podlaha")
	local vybeh = slozka and slozka:GetAttribute("Vybeh")
	if typeof(podlaha) == "CFrame" and typeof(vybeh) == "number" and model:IsDescendantOf(workspace) then
		pohnout(model, podlaha, vybeh, 0, os.clock(), nil, {})
	end
end

-- Mazlicek od ted stoji na miste `kde` (ve svete) a odtud se zase prochazi. Vola Controllers/Krmeni,
-- kdyz si mazlicek dosel pro hozenou bobuli: bez toho by po skonceni Rezie skocil zpatky.
function Prochazka.postavit(model: Model, kde: CFrame)
	local stav = chuze[model]
	if not stav then
		model:PivotTo(kde)
		return
	end
	local slozka = model.Parent
	local vybeh = slozka and slozka:GetAttribute("Vybeh")
	local mez = if typeof(vybeh) == "number" then vybeh else math.huge
	local mistne = stav.podlaha:ToObjectSpace(kde)
	local _, otoceni = mistne:ToOrientation()
	stav.x = math.clamp(mistne.X, -mez, mez)
	stav.z = math.clamp(mistne.Z, -mez, mez)
	stav.smer = otoceni
	model:PivotTo(stav.podlaha * CFrame.new(stav.x, 0, stav.z) * CFrame.Angles(0, stav.smer, 0))
end

function Prochazka.start()
	-- Novy model mazlicka (vymena po krmeni): usadit hned, ne az pri dalsim kroku prochazky
	task.spawn(function()
		local ostrovy = workspace:WaitForChild("Ostrovy", 60)
		if ostrovy then
			ostrovy.DescendantAdded:Connect(function(prvek: Instance)
				if prvek:IsA("Model") and string.sub(prvek.Name, 1, 5) == "Tvor_" then
					task.defer(Prochazka.hned, prvek)
				elseif prvek:IsA("BasePart") then
					-- Dil mazlicka, ktery jeste neni cely: s poslednim dilem ho usadime (jeste pred vykreslenim)
					local rodic = prvek.Parent
					local tvor = if rodic and rodic.Name == "Vzhled" then rodic.Parent else rodic
					if tvor and tvor:IsA("Model") and string.sub(tvor.Name, 1, 5) == "Tvor_" and not cele[tvor] then
						if Prochazka.uplny(tvor) then
							task.defer(Prochazka.hned, tvor)
						else
							prvek.LocalTransparencyModifier = 1
							skryte[tvor] = true
						end
					end
				end
			end)
		end
	end)
	local minule = os.clock()
	local dalsi = 0
	local dalsiJmena = 0
	RunService.Heartbeat:Connect(function()
		local ted = os.clock()
		if ted < dalsi then
			return
		end
		dalsi = ted + 1 / 30
		local dt = math.min(ted - minule, 0.2)
		minule = ted
		local ostrovy = workspace:FindFirstChild("Ostrovy")
		local kamera = workspace.CurrentCamera
		if not ostrovy or not kamera then
			return
		end
		local oko = kamera.CFrame.Position
		local zkontrolovat = ted >= dalsiJmena
		if zkontrolovat then dalsiJmena = ted + 0.1 end
		local postava = hrac.Character
		local clovek: Vector3? = if postava then postava:GetPivot().Position else nil
		-- Pri stavbe z nadhledu postava stoji bokem, mazlicci se na ni neohlizeji
		local gui = hrac:FindFirstChildOfClass("PlayerGui")
		local stavba = gui and gui:FindFirstChild("IslandBuilder")
		if stavba and stavba:IsA("ScreenGui") and stavba.Enabled then
			clovek = nil
		end
		for _, ostrov in ostrovy:GetChildren() do
			local obsah = ostrov:FindFirstChild("Obsah")
			if not obsah then
				continue
			end
			for _, slozka in obsah:GetChildren() do
				local podlaha = slozka:GetAttribute("Podlaha")
				local vybeh = slozka:GetAttribute("Vybeh")
				if typeof(podlaha) ~= "CFrame" or typeof(vybeh) ~= "number" then
					continue
				end
				if (podlaha.Position - oko).Magnitude > DOHLED then
					continue
				end
				local tvorove: { Model } = {}
				for _, model in slozka:GetChildren() do
					if model:IsA("Model") and string.sub(model.Name, 1, 5) == "Tvor_" then
						table.insert(tvorove, model)
					end
				end
				for _, model in tvorove do
					pohnout(model, podlaha, vybeh, dt, ted, clovek, tvorove)
				end
				if zkontrolovat and #tvorove > 1 and (podlaha.Position - oko).Magnitude < 50 then
					jmenovky(kamera, tvorove)
				end
			end
		end
	end)
end

return Prochazka
