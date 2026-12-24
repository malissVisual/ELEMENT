--!strict
-- Training Dojo (napad autora 24. 12.: "aby si mohl pak v nejaky mistnosti naucit nejaky utok novy nebo
-- vylepsit"). Drevena telocvicna s otevrenym prednim prucelim: hrac vejde na zinenku, uprostred stoji
-- dreveny panak, na zadni stene visi svitici svitek kazdeho zivlu. Tady je jen vzhled a mista pro scenu;
-- stavbu a uceni ridi server (Systems/Budovy, Systems/Dojo).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Studs = require(ReplicatedStorage.Shared.Studs)

local Dojo = {}

Dojo.JMENO = "TrainingDojo" -- model v Obsahu ostrova
Dojo.DVERE = "DojoDoor" -- neviditelny dil u vchodu, ke kteremu klient prida vyzvu
Dojo.STRANA = 16 -- strana pudorysu ve studech
Dojo.PODLAHA = 0.7 -- vyska zinenky nad travou

-- Mista pro scenu po nauceni (vzhledem ke stredu budovy): kde stoji mazlicek a kde panak
Dojo.MAZLICEK = CFrame.new(0, Dojo.PODLAHA, -3.4) * CFrame.Angles(0, math.pi, 0) -- oblicej (-Z) k panakovi
Dojo.PANAK = CFrame.new(0, Dojo.PODLAHA, 2.4)

local DREVO = Color3.fromRGB(150, 98, 60)
local DREVO_TMAVE = Color3.fromRGB(92, 58, 44)
local DREVO_SVETLE = Color3.fromRGB(206, 158, 104)
local ZINENKA = Color3.fromRGB(164, 190, 112)
local ZINENKA_OKRAJ = Color3.fromRGB(58, 96, 84)
local STENA = Color3.fromRGB(246, 232, 204)
local STRECHA = Color3.fromRGB(196, 66, 62)
local STRECHA_TMAVA = Color3.fromRGB(142, 44, 52)
local ZLATA = Color3.fromRGB(255, 210, 92)
local SLAMA = Color3.fromRGB(228, 192, 104)
local PAPIR = Color3.fromRGB(255, 246, 220)
local KAMEN = Color3.fromRGB(142, 142, 138)
local KER = Color3.fromRGB(94, 156, 78)

local function dil(model: Instance, jmeno: string, misto: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	return Studs.dil(model, jmeno, misto * CFrame.new(x, spodek + vyska / 2, z), Vector3.new(sx, vyska, sz), barva)
end

-- Dil jen na pohled: nekoliduje a nejde zasahnout mysi ani paprskem
local function ozdoba(model: Instance, jmeno: string, misto: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	local p = dil(model, jmeno, misto, x, spodek, z, sx, vyska, sz, barva)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- Svitek zivlu na zadni stene: papir mezi dvema tycemi a svitici znak
local function svitek(model: Model, misto: CFrame, x: number, z: number, zivel: Druhy.Element)
	local barva = Druhy.BARVY_ELEMENTU[zivel]
	ozdoba(model, "ScrollRod", misto, x, 5.1, z - 0.15, 2.4, 0.3, 0.4, DREVO_TMAVE)
	ozdoba(model, "Scroll", misto, x, 2.4, z, 2, 2.7, 0.14, PAPIR)
	ozdoba(model, "ScrollRod", misto, x, 2.1, z - 0.15, 2.4, 0.3, 0.4, DREVO_TMAVE)
	local znak = ozdoba(model, "ScrollGlow", misto, x, 3.2, z - 0.14, 1.1, 1.1, 0.16, barva)
	znak.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
	znak.Material = Enum.Material.Neon
	local jadro = ozdoba(model, "ScrollCore", misto, x, 3.5, z - 0.24, 0.5, 0.5, 0.12, barva:Lerp(Color3.new(1, 1, 1), 0.6))
	jadro.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
	jadro.Material = Enum.Material.Neon
end

-- Postavi dojo se stredem v `misto` (povrch travy, vchod miri k -Z). Vraci model.
function Dojo.postavit(rodic: Instance, misto: CFrame): Model
	local model = Instance.new("Model")
	model.Name = Dojo.JMENO
	local P = Dojo.PODLAHA

	-- Podlaha: drevena plosina a na ni zinenka s tmavym okrajem
	dil(model, "Base", misto, 0, 0, 0.4, 15, 0.5, 14, DREVO)
	dil(model, "MatEdge", misto, 0, 0.5, -0.4, 11.4, 0.1, 11, ZINENKA_OKRAJ)
	for ix = -1, 1, 2 do
		for iz = -1, 1, 2 do
			dil(model, "Mat", misto, ix * 2.7, 0.5, -0.4 + iz * 2.6, 5.2, 0.2, 5, if ix == iz then ZINENKA else ZINENKA:Lerp(PAPIR, 0.18))
		end
	end
	dil(model, "Step", misto, 0, 0, -7.1, 6, 0.3, 1.2, KAMEN)

	-- Zadni stena se svitky, nizke bocni steny, sloupy a tram nad vchodem
	dil(model, "Wall", misto, 0, 0.5, 6.7, 14.4, 5.6, 0.8, STENA)
	ozdoba(model, "Beam", misto, 0, 5.6, 6.2, 14.4, 0.5, 0.4, DREVO_TMAVE)
	ozdoba(model, "Beam", misto, 0, 0.5, 6.2, 14.4, 0.6, 0.4, DREVO_TMAVE)
	for _, s in { -1, 1 } do
		dil(model, "SideWall", misto, s * 6.9, 0.5, 1.4, 0.7, 1.9, 10, STENA)
		dil(model, "SideRail", misto, s * 6.9, 2.4, 1.4, 0.9, 0.4, 10.4, DREVO_TMAVE)
		dil(model, "Post", misto, s * 6.9, 0.5, 6.7, 1, 6.4, 1, DREVO_TMAVE)
		dil(model, "Post", misto, s * 6.9, 0.5, 0.6, 0.9, 6.2, 0.9, DREVO_TMAVE)
		-- Vstupni brana
		dil(model, "GatePost", misto, s * 5, 0, -6.6, 1, 6.6, 1, STRECHA)
		dil(model, "GateFoot", misto, s * 5, 0, -6.6, 1.5, 0.8, 1.5, KAMEN)
		ozdoba(model, "Lantern", misto, s * 3.6, 4.1, -6.6, 0.9, 1.1, 0.9, ZLATA).Material = Enum.Material.Neon
		ozdoba(model, "LanternCap", misto, s * 3.6, 5.2, -6.6, 1.1, 0.25, 1.1, DREVO_TMAVE)
	end
	dil(model, "GateBeam", misto, 0, 5.5, -6.6, 12, 0.6, 0.8, STRECHA)
	dil(model, "GateTop", misto, 0, 6.6, -6.6, 13.6, 0.7, 1.2, STRECHA_TMAVA)
	ozdoba(model, "GateTip", misto, -6.9, 7, -6.6, 0.8, 0.7, 1.2, STRECHA_TMAVA)
	ozdoba(model, "GateTip", misto, 6.9, 7, -6.6, 0.8, 0.7, 1.2, STRECHA_TMAVA)
	-- Znak doja na brane: hvezda ze dvou ctvercu
	for i = 0, 1 do
		local z = ozdoba(model, "Crest", misto, 0, 5.4, -7.12, 1.2, 1.2, 0.2, ZLATA)
		z.CFrame *= CFrame.Angles(0, 0, i * math.pi / 4)
	end

	-- Strecha jen nad zadni polovinou, at je dovnitr videt
	for i = 0, 3 do
		dil(model, "Roof", misto, 0, 6.7 + i * 0.7, 3.8, 16 - i * 2, 0.7, 8 - i * 1.7, if i % 2 == 0 then STRECHA else STRECHA_TMAVA)
	end
	ozdoba(model, "RoofRidge", misto, 0, 9.5, 3.8, 9, 0.4, 1.2, ZLATA)

	for i, zivel in { "Ohen", "Voda", "Zeme", "Vzduch" } :: { Druhy.Element } do
		svitek(model, misto, (i - 2.5) * 3.1, 6.1, zivel)
	end
	local zdroj = ozdoba(model, "Glow", misto, 0, 5, 1, 0.4, 0.4, 0.4, ZLATA)
	zdroj.Transparency = 1
	local svetlo = Instance.new("PointLight")
	svetlo.Color = Color3.fromRGB(255, 222, 170)
	svetlo.Range = 16
	svetlo.Brightness = 0.9
	svetlo.Shadows = false
	svetlo.Parent = zdroj

	-- Dreveny panak: vlastni model, po uderu se na klientovi zakymaci
	local panak = Instance.new("Model")
	panak.Name = "Dummy"
	local kde = misto * Dojo.PANAK
	dil(panak, "DummyFoot", kde, 0, 0, 0, 1.8, 0.3, 1.8, DREVO_TMAVE)
	dil(panak, "DummyPost", kde, 0, 0.3, 0, 0.6, 1.1, 0.6, DREVO)
	dil(panak, "DummyBody", kde, 0, 1.2, 0, 1.6, 1.9, 1.2, SLAMA)
	ozdoba(panak, "DummyBelt", kde, 0, 1.7, 0, 1.7, 0.3, 1.3, STRECHA)
	ozdoba(panak, "DummyArms", kde, 0, 2.3, 0, 3.4, 0.5, 0.5, DREVO)
	ozdoba(panak, "DummyHead", kde, 0, 3.1, 0, 1.2, 1.1, 1.1, DREVO_SVETLE)
	ozdoba(panak, "DummyBand", kde, 0, 3.7, 0, 1.3, 0.25, 1.2, STRECHA)
	for _, s in { -1, 1 } do
		ozdoba(panak, "DummyEye", kde, s * 0.28, 3.4, -0.56, 0.18, 0.24, 0.1, DREVO_TMAVE)
	end
	ozdoba(panak, "DummyMark", kde, 0, 2.05, -0.62, 0.7, 0.7, 0.1, STRECHA)
	panak.WorldPivot = kde
	panak.Parent = model

	-- Cvicne pomucky: zavazi, obruce, stoh prken a gong
	for _, z in { 3.4, 4.8 } do
		ozdoba(model, "Weight", misto, -5.7, P, z, 0.4, 0.4, 1, DREVO_TMAVE)
		ozdoba(model, "WeightEnd", misto, -5.7, P - 0.1, z - 0.6, 0.8, 0.8, 0.4, KAMEN)
		ozdoba(model, "WeightEnd", misto, -5.7, P - 0.1, z + 0.6, 0.8, 0.8, 0.4, KAMEN)
	end
	for i = 0, 2 do
		ozdoba(model, "Board", misto, -5.6, 0.5 + i * 0.3, 0.6, 1.4, 0.28, 1.8, if i % 2 == 0 then DREVO_SVETLE else DREVO)
	end
	for _, s in { -1, 1 } do
		ozdoba(model, "GongPost", misto, 5.6, 0.5, 2.6 + s * 1.1, 0.3, 3, 0.3, DREVO_TMAVE)
	end
	ozdoba(model, "GongBar", misto, 5.6, 3.4, 2.6, 0.3, 0.3, 2.8, DREVO_TMAVE)
	for i = 0, 1 do
		local g = ozdoba(model, "Gong", misto, 5.6, 1.3, 2.6, 0.24, 1.5, 1.5, ZLATA)
		g.CFrame *= CFrame.Angles(i * math.pi / 4, 0, 0)
	end
	ozdoba(model, "Ball", misto, 5.4, P - 0.1, -0.6, 1.1, 1.1, 1.1, STRECHA)

	-- Kere u vchodu
	for i, k in { { -7, -5.4 }, { 7, -5.6 }, { -7.1, -3.4 }, { 7.1, -3.2 } } do
		ozdoba(model, "Bush", misto, k[1], 0, k[2], 1.6, 1.1 + (i % 2) * 0.4, 1.6, if i % 2 == 0 then KER else KER:Lerp(ZINENKA, 0.5))
	end

	model.WorldPivot = misto
	model.Parent = rodic
	return model
end

return Dojo
