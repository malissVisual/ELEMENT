--!strict
-- Hnizda s vejci na skalkach v mori (napad autora N7, 20. 12.). Pravidla a polohy jsou v
-- Shared.Skalky. Tady se skalky jednou pri startu postavi a server tu rozhoduje, jestli hrac vejce
-- dostane: musi mit za sebou prvni vejce, prazdne ruce, stat u hnizda a hnizdo toho zivlu se mu uz
-- muselo znovu naplnit. Vejce pak nese v naruci (data.nese) a do veze ho polozi Systems/Start.
-- Kazda skalka ma za hnizdem vysokou siluetu podle zivlu, at je poznat uz z brehu: sopka s lavou, obri
-- koral, velka muchomurka a kamenny vetrnik. Hlidace, kour, zare a pohyb kresli klient
-- (Controllers/SkalkyZivot): cte atribut modelu Hlidac (kde hlidac stoji) a dily WindBlade, WindHub,
-- ClamLid, DriftCloud a Crater.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Skalky)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Presun = require(script.Parent.Parent.Presun)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)
local Ukoly = require(script.Parent.Ukoly)
local Partak = require(script.Parent.Partak)

local Skalky = {}
local rgb = Color3.fromRGB
local nahoda = Random.new()

local DNO = -(Config.MORE.HLOUBKA + 1) -- skalka saha az do pisku na dne
local BREH = 0.2 -- vrch nizkeho brehu tesne nad hladinou
local VRCH = 1.6 -- vrch skaly, na ktere lezi hnizdo (z brehu se na ni vyjde bez skoku)
local BREH_X, BREH_Z = 18, 15 -- pudorys brehu, stejny u vsech skalek
local MERITKO_VEJCE = 0.8
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local DREVO = rgb(130, 77, 52)
local SLAMA = rgb(214, 178, 96)
local BILA = rgb(244, 240, 232)

-- Kvadr s vystupky. x a z = stred vzhledem k mistu, y0 a y1 = spodek a vrch nad hladinou.
local function kvadr(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3, koliduje: boolean): Part
	local p = Studs.dil(rodic, jmeno, m * CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(sx, y1 - y0, sz), barva)
	p.CanCollide = koliduje
	p.CanTouch = false
	p.CanQuery = koliduje -- po skale se da chodit, paprsek pod nohama ji musi najit
	return p
end

-- Svitici kostka. dosah = dosah svetla ve studech (0 = jen sviti sama).
local function zare(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3, dosah: number): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.Size = Vector3.new(sx, y1 - y0, sz)
	p.CFrame = m * CFrame.new(x, (y0 + y1) / 2, z)
	p.Color = barva
	p.Material = Enum.Material.Neon
	p.CastShadow = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	if dosah > 0 then
		local svetlo = Instance.new("PointLight")
		svetlo.Color = barva
		svetlo.Range = dosah
		svetlo.Brightness = 1.6
		svetlo.Shadows = false
		svetlo.Parent = p
	end
	p.Parent = rodic
	return p
end

-- Breh skalky a ctyri sikme najezdy z hloubky. Plavec ma nohy tri study pod hladinou a o kolmou
-- hranu brehu se zastavi; po sikme desce vyjede sam (zkouska s MoveTo: ze 12 smeru 7, bez najezdu
-- 1 ze 3). Kdo nevyjede, vyskoci, a vejce jde vzit i z vody vedle skalky (dosah vyzvy).
local function breh(model: Model, m: CFrame, barva: Color3)
	kvadr(model, "Shore", m, 0, 0, DNO, BREH, BREH_X, BREH_Z, barva, true)
	local DELKA, TLOUSTKA, DOLU = 14, 1, 6
	local sklon = math.asin((BREH + DOLU) / DELKA)
	local function deska(uhel: number, odStredu: number, sirka: number, vrch: number)
		local cf = m * CFrame.Angles(0, uhel, 0) * CFrame.new(0, vrch, -odStredu) * CFrame.Angles(-sklon, 0, 0) * CFrame.new(0, -TLOUSTKA / 2, -DELKA / 2)
		local p = Studs.dil(model, "Ramp", cf, Vector3.new(sirka, TLOUSTKA, DELKA), barva:Lerp(rgb(40, 60, 80), 0.18))
		p.CanTouch = false
	end
	-- U brehu vede az na nej, do stran presahuje jen pod hladinou (jinak z vody trci tenka hrana)
	local function najezd(uhel: number, odStredu: number, sirka: number)
		deska(uhel, odStredu, sirka, BREH)
		deska(uhel, odStredu, sirka + 16, -0.9)
	end
	najezd(0, BREH_Z / 2, BREH_X)
	najezd(math.pi, BREH_Z / 2, BREH_X)
	najezd(math.pi / 2, BREH_X / 2, BREH_Z)
	najezd(-math.pi / 2, BREH_X / 2, BREH_Z)
end

-- Kratky napis nad hnizdem, kdyz si nekdo vezme vejce. Vidi ho vsichni okolo. Z atributu pozna klient,
-- kdo si jake vejce vzal, a zahraje k tomu oslavu (Controllers/SkalkyZivot).
local function oznamit(misto: Vector3, text: string, barva: Color3, kdo: Player, druh: string, stesti: boolean)
	local kotva = Instance.new("Part")
	kotva.Name = "EggTaken"
	kotva:SetAttribute("Kdo", kdo.UserId)
	kotva:SetAttribute("Druh", druh)
	kotva:SetAttribute("Stesti", stesti)
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.Position = misto + Vector3.new(0, 7.5, 0)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(15, 2.2)
	tabule.MaxDistance = 120
	tabule.Parent = kotva
	local popis = Instance.new("TextLabel")
	popis.Size = UDim2.fromScale(1, 1)
	popis.BackgroundTransparency = 1
	popis.FontFace = FONT
	popis.TextScaled = true
	popis.TextColor3 = barva
	popis.Text = text
	popis.Parent = tabule
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = rgb(30, 30, 30)
	obrys.Parent = popis
	kotva.Parent = workspace
	Debris:AddItem(kotva, 2.2)
end

local function vzit(hrac: Player, misto: Pravidla.Misto, hnizdo: BasePart)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not data or not ostrov or not ostrov.platny or not data.startHotov or data.nese ~= "" then
		return
	end
	if not clovek or clovek.Health <= 0 or not koren or not koren:IsA("BasePart") then
		return
	end
	if (koren.Position - hnizdo.Position).Magnitude > Pravidla.DOSAH then
		return
	end
	local ted = os.time()
	if (data.skalky[misto.zivel] or 0) > ted then
		return
	end
	local zakladni = Pravidla.zakladni(misto.zivel)
	if not zakladni then
		return
	end
	local druh: Druhy.Druh = zakladni
	local stesti = false
	if nahoda:NextNumber() < Pravidla.STESTI then
		local krizenci = Pravidla.krizenci(misto.zivel)
		if #krizenci > 0 then
			druh = krizenci[nahoda:NextInteger(1, #krizenci)]
			stesti = true
		end
	end
	data.nese = druh.id
	data.skalky[misto.zivel] = ted + Pravidla.OBNOVA
	Ukoly.pripsat(hrac, "nest")
	Partak.xp(hrac, Partak.XP.hnizdo, "hnizdo")
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
	oznamit(hnizdo.Position, if stesti then Texty.skalkaStesti(druh.jmeno) else Texty.skalkaVejce(druh.jmeno), if stesti then rgb(255, 221, 120) else BILA, hrac, druh.id, stesti)
end

-- Hnizdo z vetvi se slamou a vejcem. y = vyska povrchu, na kterem lezi.
local function hnizdo(model: Model, m: CFrame, x: number, z: number, y: number, misto: Pravidla.Misto)
	kvadr(model, "Straw", m, x, z, y, y + 0.4, 4.4, 4.4, SLAMA, false)
	kvadr(model, "Twig", m, x - 2.4, z, y, y + 1, 0.8, 5.6, DREVO, false)
	kvadr(model, "Twig", m, x + 2.4, z, y, y + 1, 0.8, 5.6, DREVO, false)
	kvadr(model, "Twig", m, x, z - 2.4, y, y + 1, 4, 0.8, DREVO:Lerp(BILA, 0.12), false)
	kvadr(model, "Twig", m, x, z + 2.4, y, y + 1, 4, 0.8, DREVO:Lerp(BILA, 0.12), false)

	local druh = Pravidla.zakladni(misto.zivel)
	if druh then
		local vejce = Vajicko.postavit(druh, m * CFrame.new(x, y + 0.4, z), MERITKO_VEJCE)
		vejce.Name = "Egg"
		for _, p in vejce:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
			end
		end
		vejce.Parent = model
	end

	-- Neviditelna kotva nese vyzvu a napis. Text napisu a zapnuti vyzvy si kazdy klient upravi podle
	-- sveho cekani (Controllers/Skalky), tady je stav "hnizdo je plne".
	local kotva = Instance.new("Part")
	kotva.Name = "Nest"
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.new(4, 4, 4)
	kotva.CFrame = m * CFrame.new(x, y + 2, z)
	kotva.Parent = model

	local jmenoZivlu = Druhy.JMENA_ELEMENTU[misto.zivel]
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.ActionText = Texty.SKALKA_VZIT
	vyzva.ObjectText = Texty.skalkaHnizdo(jmenoZivlu)
	vyzva.HoldDuration = 0.3
	vyzva.MaxActivationDistance = 14 -- dosahne i z vody u brehu a ze spodniho stupne utesu
	vyzva.RequiresLineOfSight = false
	vyzva.Parent = kotva
	vyzva.Triggered:Connect(function(kdo: Player)
		vzit(kdo, misto, kotva)
	end)

	local tabule = Instance.new("BillboardGui")
	tabule.Name = "Label"
	tabule.Size = UDim2.fromScale(12, 3.4)
	tabule.StudsOffset = Vector3.new(0, 6, 0)
	-- Je videt z vody a z pruhu u brehu (skalky lezi 58 az 74 studu od kraje travy, kamera 27 studu
	-- za postavou). Z cesty a ze stredu ostrova uz ne: napis tam svitil pres pocitadla v HUD (T47; do te doby 260).
	tabule.MaxDistance = 110
	tabule.Parent = kotva
	local function radek(jmeno: string, odY: number, vyska: number, barva: Color3, text: string)
		local popis = Instance.new("TextLabel")
		popis.Name = jmeno
		popis.Position = UDim2.fromScale(0, odY)
		popis.Size = UDim2.fromScale(1, vyska)
		popis.BackgroundTransparency = 1
		popis.FontFace = FONT
		popis.TextScaled = true
		popis.TextColor3 = barva
		popis.Text = text
		popis.Parent = tabule
		local obrys = Instance.new("UIStroke")
		obrys.Thickness = 2
		obrys.Color = rgb(30, 30, 30)
		obrys.Parent = popis
	end
	radek("Title", 0, 0.56, Druhy.BARVY_ELEMENTU[misto.zivel]:Lerp(BILA, 0.35), Texty.skalkaHnizdo(jmenoZivlu))
	radek("Info", 0.58, 0.42, BILA, Texty.SKALKA_HOTOVO)
end

-- Kde u hnizda stoji hlidac (kouka k -Z, na hrace se otaci u klienta)
local function hlidac(model: Model, m: CFrame, x: number, y: number, z: number)
	model:SetAttribute("Hlidac", m * CFrame.new(x, y, z))
end

-- Sopka: tmavy cedic ve ctyrech stupnich, z krateru tece lava na vsechny strany a k hnizdu az na breh
local function ohen(model: Model, m: CFrame, misto: Pravidla.Misto)
	local CEDIC, CEDIC_SVETLY, LAVA, ZHAVA = rgb(66, 56, 62), rgb(92, 80, 84), rgb(255, 106, 34), rgb(255, 196, 70)
	breh(model, m, CEDIC_SVETLY)
	kvadr(model, "Rock", m, -1, 1, BREH, VRCH, 12, 10, CEDIC, true)
	-- Stupne sopky: spodek, vrch, sirka, hloubka. Osa lezi v x = -1, z = 12.5.
	local OSA_X, OSA_Z = -1, 12.5
	local STUPNE = { { DNO, 5, 17, 12 }, { 5, 9.5, 13, 9.6 }, { 9.5, 13.5, 9.4, 7.2 }, { 13.5, 16.5, 6.4, 5.2 } }
	for i, st in STUPNE do
		kvadr(model, "Cone", m, OSA_X, OSA_Z, st[1], st[2], st[3], st[4], if i % 2 == 1 then CEDIC else CEDIC_SVETLY, true)
	end
	for _, strana in { -1, 1 } do
		kvadr(model, "Rim", m, OSA_X + strana * 2.7, OSA_Z, 16.5, 17.7, 1, 5.2, CEDIC, false)
		kvadr(model, "Rim", m, OSA_X, OSA_Z + strana * 2.1, 16.5, 17.3, 4.4, 1, CEDIC, false)
	end
	zare(model, "Crater", m, OSA_X, OSA_Z, 16.5, 17, 4.4, 3.2, ZHAVA, 42)
	-- Lava: na kazdem stupni svisly pruh po stene a kratky pruh po rimse pod nim. K hnizdu (-Z) a dozadu
	-- stece cela, do stran jen pres dva horni stupne. Pruh se s kazdym stupnem posune, at neni jako pravitko.
	for _, strana in { -1, 1 } do
		for i = 4, 1, -1 do
			local st = STUPNE[i]
			local x = OSA_X + strana * (0.5 + (4 - i) * 1.1) * -1
			local stena = OSA_Z + strana * (st[4] / 2 + 0.12)
			zare(model, "Lava", m, x, stena, math.max(st[1], BREH), st[2] + 0.12, 1.7, 0.3, if i == 4 then ZHAVA else LAVA, 0)
			if i > 1 then
				local dalsi = STUPNE[i - 1]
				local rimsa = (dalsi[4] - st[4]) / 2
				zare(model, "Lava", m, x + strana * -0.55, OSA_Z + strana * (st[4] / 2 + rimsa / 2 + 0.1), st[1], st[1] + 0.16, 2.8, rimsa + 0.3, LAVA, 0)
			end
		end
		for i = 4, 3, -1 do
			local st = STUPNE[i]
			zare(model, "Lava", m, OSA_X + strana * (st[3] / 2 + 0.12), OSA_Z + strana * 0.6, st[1], st[2] + 0.12, 0.3, 1.5, LAVA, 0)
		end
	end
	kvadr(model, "Spike", m, -6.6, 1.4, VRCH, 4.8, 2, 3, CEDIC_SVETLY, true)
	kvadr(model, "Spike", m, 7.4, 3.4, BREH, 4.2, 2.4, 2, CEDIC, true)
	zare(model, "Lava", m, 4.7, -0.6, VRCH, VRCH + 0.15, 0.6, 5, LAVA, 0)
	zare(model, "Lava", m, 2.2, -3.4, VRCH, VRCH + 0.15, 5.4, 0.6, LAVA, 0)
	zare(model, "Lava", m, 6.8, -3.5, BREH, BREH + 0.15, 3.4, 0.6, LAVA, 0)
	hnizdo(model, m, -1.5, 0.5, VRCH, misto)
	hlidac(model, m, 3, VRCH, -0.9)
end

-- Koralovy utes: za hnizdem obri koral, trubky a vejir, u vody zeva se svitici perlou
local function voda(model: Model, m: CFrame, misto: Pravidla.Misto)
	local PISEK, UTES = rgb(245, 217, 138), rgb(214, 190, 164)
	local RUZOVA, RUZOVA_SVETLA = rgb(255, 118, 150), rgb(255, 178, 194)
	local TYRKYS, TYRKYS_SVETLY, FIALOVA = rgb(60, 200, 190), rgb(150, 240, 226), rgb(170, 120, 230)
	breh(model, m, PISEK)
	kvadr(model, "Rock", m, -1, 1, BREH, VRCH, 12, 10, UTES, true)
	kvadr(model, "Reef", m, -0.5, 12.4, DNO, 1.4, 16, 10, UTES, true)
	-- Obri koral: kmen, dve ramena a na nich vetve se svetlou spickou
	kvadr(model, "Coral", m, -3.4, 12.6, 1.4, 12, 2.2, 2.2, RUZOVA, false)
	kvadr(model, "Coral", m, -3.4, 12.6, 6, 7.8, 9.4, 1.7, RUZOVA, false)
	kvadr(model, "Coral", m, -3.4, 12.6, 9.4, 11, 1.7, 7, RUZOVA, false)
	for _, vetev in { { -7.3, 12.6, 7.8, 12.4 }, { 0.5, 12.6, 7.8, 10.6 }, { -3.4, 9.9, 11, 14 }, { -3.4, 15.3, 11, 13 }, { -3.4, 12.6, 12, 16 } } do
		kvadr(model, "Coral", m, vetev[1], vetev[2], vetev[3], vetev[4], 1.6, 1.6, RUZOVA, false)
		kvadr(model, "CoralTip", m, vetev[1], vetev[2], vetev[4], vetev[4] + 0.9, 1.9, 1.9, RUZOVA_SVETLA, false)
	end
	for _, trubka in { { 4.6, 11.4, 8, 2.4 }, { 6.7, 13.8, 5.4, 2 }, { 3.8, 14.8, 11, 2.2 } } do
		kvadr(model, "Tube", m, trubka[1], trubka[2], 1.4, trubka[3], trubka[4], trubka[4], TYRKYS, false)
		zare(model, "TubeGlow", m, trubka[1], trubka[2], trubka[3], trubka[3] + 0.3, trubka[4] - 0.7, trubka[4] - 0.7, TYRKYS_SVETLY, 0)
	end
	kvadr(model, "Fan", m, -7.2, 8.9, 1.2, 5.6, 4.6, 0.7, FIALOVA, false)
	kvadr(model, "Fan", m, -7.2, 8.9, 5.6, 7, 3, 0.7, FIALOVA:Lerp(BILA, 0.2), false)
	kvadr(model, "Coral", m, -6, 4, VRCH, 4.4, 1.4, 1.4, TYRKYS, false)
	kvadr(model, "Coral", m, -6, 4, 3.2, 3.9, 3.2, 1.2, TYRKYS, false)
	kvadr(model, "Coral", m, 7.6, 2.4, BREH, 2.8, 1.4, 1.4, FIALOVA, false)
	kvadr(model, "Coral", m, 7.6, 2.4, 1.8, 2.4, 1.2, 3.2, FIALOVA, false)
	-- Zeva: viko se u klienta otvira a zavira kolem pantu (atribut Pant)
	kvadr(model, "Clam", m, 6.4, -4, BREH, 0.95, 3.4, 2.6, FIALOVA:Lerp(BILA, 0.45), false)
	zare(model, "Pearl", m, 6.4, -4.2, 0.95, 1.9, 1, 1, rgb(200, 238, 255), 14)
	local pant = m * CFrame.new(6.4, 0.95, -2.7)
	local viko = kvadr(model, "ClamLid", m, 6.4, -4, 0.95, 1.65, 3.4, 2.6, FIALOVA:Lerp(BILA, 0.3), false)
	viko.CFrame = pant * CFrame.Angles(0.9, 0, 0) * CFrame.new(0, 0.35, -1.3)
	viko:SetAttribute("Pant", pant)
	kvadr(model, "Shell", m, -7.5, -5, BREH, BREH + 0.5, 1.2, 1.4, RUZOVA:Lerp(BILA, 0.6), false)
	hnizdo(model, m, -1.5, 0.5, VRCH, misto)
	hlidac(model, m, 3, VRCH, -1)
end

-- Mechovy ostruvek: nad hnizdem se tyci obri muchomurka, vedle ni mala, dal stromek, parez a kapradi
local function zeme(model: Model, m: CFrame, misto: Pravidla.Misto)
	local HLINA, MECH, LIST = rgb(110, 84, 58), rgb(96, 150, 70), rgb(58, 132, 62)
	local KLOBOUK, NOHA = rgb(226, 70, 60), rgb(250, 236, 208)
	breh(model, m, HLINA)
	kvadr(model, "Rock", m, -1, 1, BREH, VRCH, 12, 10, MECH, true)
	kvadr(model, "Mound", m, 0, 12.6, DNO, 1.8, 16, 10, HLINA, true)
	kvadr(model, "Mound", m, 0, 12.6, 1.8, 2.6, 14.6, 8.8, MECH, true)
	kvadr(model, "BigStem", m, -1, 12.6, 2.6, 10.4, 3.2, 3.2, NOHA, true)
	kvadr(model, "BigStem", m, -1, 12.6, 7.4, 8, 4.4, 4.4, NOHA:Lerp(BILA, 0.4), false) -- prstenec
	kvadr(model, "Gills", m, -1, 12.6, 10, 10.6, 10.4, 9.4, NOHA, false)
	kvadr(model, "BigCap", m, -1, 12.6, 10.6, 12.6, 14, 12.4, KLOBOUK, false)
	kvadr(model, "BigCap", m, -1, 12.6, 12.6, 14.6, 10.6, 9.4, KLOBOUK, false)
	kvadr(model, "BigCap", m, -1, 12.6, 14.6, 15.8, 6.2, 5.6, KLOBOUK:Lerp(BILA, 0.1), false)
	for _, s in { { -5.8, 8.4, 12.6 }, { 4.2, 8.2, 12.6 }, { 4, 16.8, 12.6 }, { -5.4, 17, 12.6 }, { 1.6, 9.6, 14.6 }, { -3.8, 14.8, 14.6 }, { -0.8, 12.4, 15.8 } } do
		kvadr(model, "CapSpot", m, s[1], s[2], s[3], s[3] + 0.4, 2, 2, BILA, false)
	end
	for _, s in { { -3.4, 6.3 }, { 1.8, 6.3 }, { -1, 18.9 } } do
		kvadr(model, "CapSpot", m, s[1], s[2], 11, 12.2, 1.8, 0.4, BILA, false)
	end
	kvadr(model, "Stem", m, 6, 10.4, 2.6, 5.6, 1.4, 1.4, NOHA, false)
	kvadr(model, "Cap", m, 6, 10.4, 5.4, 6.8, 5, 5, rgb(240, 150, 64), false)
	kvadr(model, "Cap", m, 6, 10.4, 6.8, 7.6, 3, 3, rgb(246, 172, 90), false)
	kvadr(model, "Stump", m, 4.2, 3.8, VRCH, 3.4, 2.4, 2.4, DREVO, true)
	kvadr(model, "Trunk", m, -6, 4.5, VRCH, 5, 1.4, 1.4, DREVO, true)
	kvadr(model, "Leaves", m, -6.4, 4.2, 5, 7.4, 4.4, 4, LIST, false)
	kvadr(model, "Leaves", m, -6.4, 4.2, 7.4, 8.8, 2.8, 2.6, LIST:Lerp(BILA, 0.12), false)
	kvadr(model, "Stem", m, 6.8, -3.4, BREH, 1.7, 0.6, 0.6, BILA, false)
	kvadr(model, "Cap", m, 6.8, -3.4, 1.7, 2.3, 1.8, 1.8, KLOBOUK, false)
	kvadr(model, "Stem", m, 5.6, -5.4, BREH, 1.3, 0.5, 0.5, BILA, false)
	kvadr(model, "Cap", m, 5.6, -5.4, 1.3, 1.8, 1.4, 1.4, KLOBOUK, false)
	kvadr(model, "Fern", m, -7, -3.5, BREH, 2, 2.4, 2.4, LIST, false)
	zare(model, "Firefly", m, 4.2, 3.8, 3.8, 4.3, 0.5, 0.5, rgb(210, 255, 140), 14)
	hnizdo(model, m, -1.5, 0.5, VRCH, misto)
	hlidac(model, m, 3.1, VRCH, -1.1)
end

-- Vysoky utes ve vetru: svetly kamen ve trech stupnich s hnizdem nahore a za nim velky vetrnik.
-- Lopatky toci klient kolem naboje WindHub, mraky a kameny ve vzduchu se u nej pohupuji.
local function vzduch(model: Model, m: CFrame, misto: Pravidla.Misto)
	local KAMEN, KAMEN_SVETLY, OBLAK = rgb(196, 204, 214), rgb(226, 232, 238), rgb(250, 252, 255)
	local MODRA, ZLATA, TRAVA = rgb(104, 184, 240), rgb(255, 206, 92), rgb(140, 204, 116)
	breh(model, m, KAMEN)
	kvadr(model, "Rock", m, -1, 1, BREH, VRCH, 13, 11, KAMEN_SVETLY, true)
	-- Schody: kazdy stupen je o 2,6 studu vys a nechava pod sebou rimsu, na kterou se da vyskocit
	kvadr(model, "Step", m, -2, 1.5, VRCH, VRCH + 2.6, 9.6, 8, KAMEN, true)
	kvadr(model, "Step", m, -3, 2, VRCH + 2.6, VRCH + 5.2, 6.4, 6.4, KAMEN_SVETLY, true)
	kvadr(model, "Tower", m, 1, 13, DNO, 4, 13, 9, KAMEN, true)
	kvadr(model, "Tower", m, 1, 13, 4, 9, 8, 6.4, KAMEN_SVETLY, true)
	kvadr(model, "Grass", m, 1, 13, 9, 9.6, 8.6, 7, TRAVA, true)
	kvadr(model, "WindPole", m, 1, 12.6, 9.6, 21, 1.4, 1.4, DREVO, false)
	local naboj = kvadr(model, "WindHub", m, 1, 11.2, 18.2, 19.8, 1.6, 1.6, ZLATA, false)
	for i = 0, 3 do
		local p = Studs.dil(model, "WindBlade", naboj.CFrame * CFrame.Angles(0, 0, i * math.pi / 2) * CFrame.new(1, 4, 0.3), Vector3.new(2.6, 6.4, 0.4), if i % 2 == 0 then MODRA else BILA)
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	end
	kvadr(model, "Pole", m, 4.9, -3, VRCH, 9, 0.6, 0.6, DREVO, false)
	kvadr(model, "Sock", m, 6.7, -3, 8, 9, 3, 0.8, MODRA, false)
	kvadr(model, "Sock", m, 8.8, -3, 8.2, 8.8, 1.2, 0.6, BILA, false)
	for _, o in { { 9.4, 6, 8.4, 5.4, 3 }, { -9.8, -3, 11.6, 5, 3 }, { -7.6, 14, 15, 6, 3.4 }, { 10, 15, 13, 4.4, 2.8 } } do
		kvadr(model, "DriftCloud", m, o[1], o[2], o[3], o[3] + 1.2, o[4], o[5], OBLAK, false)
		kvadr(model, "DriftCloud", m, o[1] + 0.5, o[2], o[3] + 1.2, o[3] + 2, o[4] * 0.56, o[5] * 0.7, OBLAK, false)
	end
	zare(model, "Star", m, 4.9, -3, 9, 9.7, 0.7, 0.7, rgb(200, 235, 255), 16)
	hnizdo(model, m, -3, 2, VRCH + 5.2, misto)
	hlidac(model, m, 1.6, VRCH + 2.6, 0.2)
end

local STAVITELE: { [string]: (Model, CFrame, Pravidla.Misto) -> () } = {
	Ohen = ohen,
	Voda = voda,
	Zeme = zeme,
	Vzduch = vzduch,
}

-- Kazda skalka je natocena jinak, at dve stejne vedle sebe nevypadaji jako kopie
local function natoceni(misto: Pravidla.Misto): CFrame
	return Pravidla.poloha(misto) * CFrame.Angles(0, (misto.id * 2.4) % (2 * math.pi), 0)
end

function Skalky.init()
	local slozka = Instance.new("Folder")
	slozka.Name = Pravidla.SLOZKA
	local dilu = 0
	for _, misto in Pravidla.MISTA do
		local model = Instance.new("Model")
		model.Name = "Rock_" .. misto.id
		-- Skalka se klientovi nacte cela naraz (hnizdo, vejce i napis), i kdyz je streamovani zapnute
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model:SetAttribute("Zivel", misto.zivel)
		STAVITELE[misto.zivel](model, natoceni(misto), misto)
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				dilu += 1
			end
		end
		CollectionService:AddTag(model, Pravidla.STITEK)
		model.Parent = slozka
	end
	slozka.Parent = workspace
	print(`[Skalky] Postaveno {#Pravidla.MISTA} skalek s hnizdy, {dilu} dilu`)
end

-- Jen ve Studiu (nabidka TEST): naplni hraci vsechna hnizda a postavi ho k dalsimu zivlu v poradi,
-- na skalku, ktera je k nemu nejbliz
local PORADI: { string } = { "Ohen", "Voda", "Zeme", "Vzduch" }
local naRade: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
function Skalky.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	local postava = hrac.Character
	if not RunService:IsStudio() or not data or not postava then
		return
	end
	data.startHotov = true
	data.nese = ""
	table.clear(data.skalky)
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
	local i = (naRade[hrac] or 0) % #PORADI + 1
	naRade[hrac] = i
	local kde = postava:GetPivot().Position
	local nejblizsi: Pravidla.Misto? = nil
	local nejmene = math.huge
	for _, misto in Pravidla.MISTA do
		local dal = (Pravidla.poloha(misto).Position - kde).Magnitude
		if misto.zivel == PORADI[i] and dal < nejmene then
			nejblizsi, nejmene = misto, dal
		end
	end
	if nejblizsi then
		-- Na breh pred hnizdo, tvari k nemu
		Presun.na(postava, natoceni(nejblizsi) * CFrame.new(-1, BREH + 3.5, -6) * CFrame.Angles(0, math.pi, 0))
	end
end

return Skalky
