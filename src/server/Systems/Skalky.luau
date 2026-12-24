--!strict
-- Hnizda s vejci na skalkach v mori (napad autora N7, 20. 12.). Pravidla a polohy jsou v
-- Shared.Skalky. Tady se skalky jednou pri startu postavi a server tu rozhoduje, jestli hrac vejce
-- dostane: musi mit za sebou prvni vejce, prazdne ruce, stat u hnizda a hnizdo toho zivlu se mu uz
-- muselo znovu naplnit. Vejce pak nese v naruci (data.nese) a do veze ho polozi Systems/Start.
-- Kazda skalka vypada podle zivlu, at je poznat uz z brehu: sopecna skala s lavou, koralovy utes,
-- mechovy ostruvek s parezem a vysoky utes ve vetru.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Skalky)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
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
	local function najezd(uhel: number, odStredu: number, sirka: number)
		local cf = m * CFrame.Angles(0, uhel, 0) * CFrame.new(0, BREH, -odStredu) * CFrame.Angles(-sklon, 0, 0) * CFrame.new(0, -TLOUSTKA / 2, -DELKA / 2)
		local p = Studs.dil(model, "Ramp", cf, Vector3.new(sirka, TLOUSTKA, DELKA), barva:Lerp(rgb(40, 60, 80), 0.18))
		p.CanTouch = false
	end
	najezd(0, BREH_Z / 2, BREH_X + 16)
	najezd(math.pi, BREH_Z / 2, BREH_X + 16)
	najezd(math.pi / 2, BREH_X / 2, BREH_Z + 16)
	najezd(-math.pi / 2, BREH_X / 2, BREH_Z + 16)
end

-- Kratky napis nad hnizdem, kdyz si nekdo vezme vejce. Vidi ho vsichni okolo.
local function oznamit(misto: Vector3, text: string, barva: Color3)
	local kotva = Instance.new("Part")
	kotva.Name = "EggTaken"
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
	oznamit(hnizdo.Position, if stesti then Texty.skalkaStesti(druh.jmeno) else Texty.skalkaVejce(druh.jmeno), if stesti then rgb(255, 221, 120) else BILA)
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

-- Sopecna skala: tmavy cedic, zhave spary a dva hroty
local function ohen(model: Model, m: CFrame, misto: Pravidla.Misto)
	local CEDIC, CEDIC_SVETLY, LAVA = rgb(58, 52, 56), rgb(86, 76, 78), rgb(255, 120, 40)
	breh(model, m, CEDIC_SVETLY)
	kvadr(model, "Rock", m, -1, 1, BREH, VRCH, 12, 10, CEDIC, true)
	kvadr(model, "Spike", m, -6, 4, VRCH, 7.2, 3, 3, CEDIC, true)
	kvadr(model, "Spike", m, -6.5, 0.5, VRCH, 4.8, 2, 3, CEDIC_SVETLY, true)
	kvadr(model, "Spike", m, 5.5, 4.5, BREH, 4.2, 3, 2, CEDIC, true)
	zare(model, "Lava", m, 3.6, -1, VRCH, VRCH + 0.15, 0.6, 5, LAVA, 0)
	zare(model, "Lava", m, 1.2, -3, VRCH, VRCH + 0.15, 5, 0.6, LAVA, 0)
	zare(model, "Lava", m, 6.5, -3.5, BREH, BREH + 0.15, 4, 0.6, LAVA, 0)
	zare(model, "Vent", m, 4.5, 2, VRCH, VRCH + 1.2, 1.6, 1.6, LAVA, 16)
	hnizdo(model, m, -1.5, 0.5, VRCH, misto)
end

-- Koralovy utes: pisek, svetly kamen a barevne koraly
local function voda(model: Model, m: CFrame, misto: Pravidla.Misto)
	local PISEK, UTES = rgb(245, 217, 138), rgb(214, 190, 164)
	local RUZOVA, TYRKYS, FIALOVA = rgb(255, 128, 160), rgb(60, 200, 190), rgb(170, 120, 230)
	breh(model, m, PISEK)
	kvadr(model, "Rock", m, -1, 1, BREH, VRCH, 12, 10, UTES, true)
	kvadr(model, "Coral", m, -6, 4, VRCH, 5.4, 1.6, 1.6, RUZOVA, false)
	kvadr(model, "Coral", m, -6, 4, 4, 4.8, 4, 1.2, RUZOVA, false)
	kvadr(model, "Coral", m, 4, 4.5, VRCH, 4.6, 1.4, 1.4, TYRKYS, false)
	kvadr(model, "Coral", m, 4, 4.5, 3.4, 4.1, 1.2, 3.4, TYRKYS, false)
	kvadr(model, "Coral", m, 7, -4, BREH, 2.6, 1.4, 1.4, FIALOVA, false)
	kvadr(model, "Coral", m, 7, -4, 1.8, 2.4, 3.2, 1.2, FIALOVA, false)
	kvadr(model, "Shell", m, 6, 1, BREH, BREH + 0.6, 1.6, 1.2, BILA, false)
	kvadr(model, "Shell", m, -7.5, -5, BREH, BREH + 0.5, 1.2, 1.4, RUZOVA:Lerp(BILA, 0.6), false)
	zare(model, "Pearl", m, 3.8, -2.2, VRCH, VRCH + 1, 1, 1, rgb(190, 235, 255), 14)
	hnizdo(model, m, -1.5, 0.5, VRCH, misto)
end

-- Mechovy ostruvek: hlina, mech, parez, houby a stromek
local function zeme(model: Model, m: CFrame, misto: Pravidla.Misto)
	local HLINA, MECH, LIST = rgb(110, 84, 58), rgb(96, 150, 70), rgb(58, 132, 62)
	breh(model, m, HLINA)
	kvadr(model, "Rock", m, -1, 1, BREH, VRCH, 12, 10, MECH, true)
	kvadr(model, "Stump", m, 4.2, 3.6, VRCH, 3.6, 2.4, 2.4, DREVO, true)
	kvadr(model, "Trunk", m, -6, 4.5, VRCH, 6, 1.4, 1.4, DREVO, true)
	kvadr(model, "Leaves", m, -6, 4.5, 6, 8.4, 5, 5, LIST, false)
	kvadr(model, "Leaves", m, -6, 4.5, 8.4, 10, 3, 3, LIST:Lerp(BILA, 0.12), false)
	kvadr(model, "Stem", m, 6.4, -3.4, BREH, 1.7, 0.6, 0.6, BILA, false)
	kvadr(model, "Cap", m, 6.4, -3.4, 1.7, 2.3, 1.8, 1.8, rgb(220, 70, 60), false)
	kvadr(model, "Stem", m, 4.4, -4.6, BREH, 1.3, 0.5, 0.5, BILA, false)
	kvadr(model, "Cap", m, 4.4, -4.6, 1.3, 1.8, 1.4, 1.4, rgb(220, 70, 60), false)
	kvadr(model, "Fern", m, -7, -3.5, BREH, 2, 2.4, 2.4, LIST, false)
	zare(model, "Firefly", m, 4.2, 3.6, 4.4, 4.9, 0.5, 0.5, rgb(210, 255, 140), 14)
	hnizdo(model, m, -1.5, 0.5, VRCH, misto)
end

-- Vysoky utes ve vetru: svetly kamen ve trech stupnich, hnizdo nahore, oblacky a vetrny rukav
local function vzduch(model: Model, m: CFrame, misto: Pravidla.Misto)
	local KAMEN, KAMEN_SVETLY, OBLAK = rgb(196, 204, 214), rgb(226, 232, 238), rgb(250, 252, 255)
	local MODRA = rgb(120, 190, 235)
	breh(model, m, KAMEN)
	kvadr(model, "Rock", m, -1, 1, BREH, VRCH, 13, 11, KAMEN_SVETLY, true)
	-- Schody: kazdy stupen je o 2,6 studu vys a nechava pod sebou rimsu, na kterou se da vyskocit
	kvadr(model, "Step", m, -2, 1.5, VRCH, VRCH + 2.6, 9.6, 8, KAMEN, true)
	kvadr(model, "Step", m, -3, 2, VRCH + 2.6, VRCH + 5.2, 6.4, 6.4, KAMEN_SVETLY, true)
	kvadr(model, "Pole", m, 4.5, -3, VRCH, 9, 0.6, 0.6, DREVO, false)
	kvadr(model, "Sock", m, 6.3, -3, 8, 9, 3, 0.8, MODRA, false)
	kvadr(model, "Sock", m, 8.4, -3, 8.2, 8.8, 1.2, 0.6, BILA, false)
	kvadr(model, "Cloud", m, 8, 5, 6.4, 7.6, 5, 3, OBLAK, false)
	kvadr(model, "Cloud", m, 9, 5.4, 7.6, 8.4, 3, 2, OBLAK, false)
	kvadr(model, "Cloud", m, -9.5, -4, 9.6, 10.6, 4, 2.6, OBLAK, false)
	zare(model, "Star", m, 4.5, -3, 9, 9.7, 0.7, 0.7, rgb(200, 235, 255), 16)
	hnizdo(model, m, -3, 2, VRCH + 5.2, misto)
end

local STAVITELE: { [string]: (Model, CFrame, Pravidla.Misto) -> () } = {
	Ohen = ohen,
	Voda = voda,
	Zeme = zeme,
	Vzduch = vzduch,
}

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
		-- Kazda skalka je natocena jinak, at dve stejne vedle sebe nevypadaji jako kopie
		local m = Pravidla.poloha(misto) * CFrame.Angles(0, (misto.id * 2.4) % (2 * math.pi), 0)
		STAVITELE[misto.zivel](model, m, misto)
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

return Skalky
