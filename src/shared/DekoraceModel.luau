--!strict
-- Vzhled ozdob ostrova (Shared.Dekorace). Stejny model stavi server na ostrove i klient v kartach Build a v nahledu.
-- Predek miri k -Z, misto = stred pudorysu na zemi. Koliduje jen to, do ceho se ma narazit.
--
-- Atribut Zije rika klientovi (Controllers/Dekorace), jak se cast hybe. Server nic nehybe.
--   "kyve"    model: naklani se kolem sveho pivotu. Osa "x" | "z" | "xz", Sila ve stupnich, Tempo; Houpe = sila s hracem
--   "skok"    model: po pouziti vyskoci a otoci se
--   "ptak"    model: obcas poskoci a klovne
--   "motyl"   model o dvou kridlech: leta kolem sveho pivotu, Okruh = polomer
--   "svetlo"  dil: vecer se rozsviti barvou Zar (a jeho PointLight, kdyz ho ma)
--   "plamen"  dil: poskakuje, po fouknuti vyletne
--   "voda"    dil: vodni proud, pulzuje od sve spodni hrany
-- Atribut Vyzva (dil): Systems/Dekorace k nemu prida vyzvu: "sednout", "houpat", "foukat", "mince", "stouchnout".
local Config = require(script.Parent.Config)
local Dekorace = require(script.Parent.Dekorace)
local Druhy = require(script.Parent.Druhy)
local Studs = require(script.Parent.Studs)
local StudsPets = require(script.Parent.StudsPets)

local DekoraceModel = {}

DekoraceModel.PREDPONA = "Ozdoba_" -- jmeno modelu v obsahu ostrova: Ozdoba_<cislo>
DekoraceModel.STITEK = "Decoration"

-- Podoba sochy: nejlepsi mazlicek majitele
export type Socha = { druh: string, faze: number, zlata: boolean }

local rgb = Color3.fromRGB
local INK = rgb(20, 32, 57)
local DREVO, DREVO_TMAVE, DREVO_SVETLE = rgb(150, 100, 62), rgb(96, 66, 46), rgb(196, 140, 84)
local KAMEN, KAMEN_TMAVY, KAMEN_SVETLY = rgb(142, 146, 156), rgb(98, 104, 118), rgb(186, 190, 198)
local ZLATA, KREM, BILA = rgb(255, 205, 70), rgb(255, 243, 210), rgb(255, 255, 255)
local CERVENA, RUZOVA, MODRA, TYRKYS = rgb(232, 72, 72), rgb(255, 140, 178), rgb(64, 140, 230), rgb(72, 196, 190)
local LIST, LIST_TMAVY = rgb(92, 170, 74), rgb(60, 130, 62)
local SKLO, ZAR = rgb(244, 226, 178), rgb(255, 206, 112)
local VODA = rgb(110, 200, 246)

type Stavitel = {
	-- dil jen na pohled a dil, do ktereho se narazi: x, spodek, z, sirka, vyska, hloubka
	d: (Instance, string, number, number, number, number, number, number, Color3) -> Part,
	pevny: (Instance, string, number, number, number, number, number, number, Color3) -> Part,
	skupina: (string, string, CFrame) -> Model, -- jmeno, druh pohybu, pivot
	m: CFrame,
	model: Model,
	socha: Socha?,
}

local function svetlo(dil: BasePart, jas: number, dosah: number)
	dil:SetAttribute("Zije", "svetlo")
	dil:SetAttribute("Zar", ZAR)
	if jas > 0 then
		local s = Instance.new("PointLight")
		s.Color = rgb(255, 204, 130)
		s.Brightness = jas
		s.Range = dosah
		s.Enabled = false -- rozsveci ho klient podle denni doby
		s.Parent = dil
	end
end

local function castice(dil: BasePart, textura: string, barva: Color3, barva2: Color3, velikost: number, kolik: number, zivot: number, rychlost: number, tiha: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/" .. textura .. ".dds"
	e.Color = ColorSequence.new(barva, barva2)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, velikost), NumberSequenceKeypoint.new(1, velikost * 0.25) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(zivot * 0.7, zivot)
	e.Speed = NumberRange.new(rychlost * 0.7, rychlost)
	e.SpreadAngle = Vector2.new(24, 24)
	e.Acceleration = Vector3.new(0, -tiha, 0)
	e.Rate = kolik
	e.LightEmission = 0.5
	e.Enabled = false -- zapina klient jen u ozdob pobliz
	e.Parent = dil
	return e
end

-- Neviditelne sedadlo. Samo hrace nechyta (CanTouch), posadi ho vyzva.
local function sedadlo(rodic: Instance, cf: CFrame, vyzva: string)
	local s = Instance.new("Seat")
	s.Name = "Seat"
	s.Anchored = true
	s.CanCollide, s.CanTouch, s.CanQuery = false, false, false
	s.Transparency = 1
	s.Size = Vector3.new(1.6, 0.4, 1.4)
	s.CFrame = cf
	s:SetAttribute("Vyzva", vyzva)
	s.Parent = rodic
end

-- Neviditelny bod vyzvy uprostred ozdoby
local function bod(s: Stavitel, y: number, vyzva: string)
	local p = s.d(s.model, "Spot", 0, y, 0, 1, 1, 1, BILA)
	p.Transparency = 1
	p.CastShadow = false
	p:SetAttribute("Vyzva", vyzva)
end

local function motyl(s: Stavitel, x: number, y: number, z: number, okruh: number, barva: Color3)
	local g = s.skupina("Butterfly", "motyl", CFrame.new(x, y, z))
	g:SetAttribute("Okruh", okruh)
	for _, strana in { -1, 1 } do
		local k = s.d(g, "Wing", x + strana * 0.24, y, z, 0.44, 0.08, 0.56, barva)
		k.CastShadow = false
		Studs.povrch(k, true)
	end
end

local STAVITELE: { [string]: (Stavitel) -> () } = {}

function STAVITELE.kvetiny(s: Stavitel)
	s.pevny(s.model, "Planter", 0, 0, 0, 3.6, 0.9, 3.6, DREVO)
	s.d(s.model, "Trim", 0, 0.7, 0, 3.8, 0.3, 3.8, DREVO_SVETLE)
	s.d(s.model, "Soil", 0, 0.9, 0, 3, 0.2, 3, rgb(92, 62, 42))
	local KVETY = {
		{ -1, -1, 1.1, RUZOVA }, { 1, -0.9, 0.9, rgb(255, 221, 120) }, { 0, 0.1, 1.7, CERVENA },
		{ -0.9, 1, 1.3, rgb(170, 140, 255) }, { 1, 1, 1.5, BILA },
	} :: { { any } }
	for i, k in KVETY do
		local x, z, h, barva = k[1], k[2], k[3], k[4]
		local g = s.skupina("Flower", "kyve", CFrame.new(x, 1, z))
		g:SetAttribute("Sila", 6)
		g:SetAttribute("Tempo", 1.3 + i * 0.13)
		s.d(g, "Stem", x, 1, z, 0.25, h, 0.25, LIST_TMAVY)
		s.d(g, "Leaf", x + 0.3, 1.1, z, 0.6, 0.2, 0.35, LIST)
		s.d(g, "Petals", x, 1 + h, z, 1, 0.35, 1, barva)
		s.d(g, "Heart", x, 1.3 + h, z, 0.45, 0.25, 0.45, if barva == BILA then ZLATA else KREM)
	end
	motyl(s, 0, 3.6, 0, 1.3, rgb(120, 210, 255))
end

function STAVITELE.lampa(s: Stavitel)
	s.pevny(s.model, "Base", 0, 0, 0.4, 1.6, 0.6, 1.6, KAMEN_TMAVY)
	s.pevny(s.model, "Post", 0, 0.6, 0.4, 0.6, 5.8, 0.6, INK)
	s.d(s.model, "Ring", 0, 1.6, 0.4, 0.9, 0.3, 0.9, ZLATA)
	s.d(s.model, "Arm", 0, 6.2, -0.2, 0.4, 0.4, 2, INK)
	s.d(s.model, "Tip", 0, 6.6, 0.4, 0.8, 0.4, 0.8, ZLATA)
	local g = s.skupina("Lantern", "kyve", CFrame.new(0, 6.2, -0.8))
	g:SetAttribute("Sila", 5)
	g:SetAttribute("Osa", "xz")
	s.d(g, "Chain", 0, 5.8, -0.8, 0.15, 0.4, 0.15, INK)
	s.d(g, "Roof", 0, 5.4, -0.8, 1.3, 0.4, 1.3, INK)
	svetlo(s.d(g, "Glass", 0, 4.3, -0.8, 0.95, 1.1, 0.95, SKLO), 1.5, 17)
	s.d(g, "Bottom", 0, 4.1, -0.8, 1.15, 0.2, 1.15, INK)
end

function STAVITELE.trpaslik(s: Stavitel)
	-- Muchomurka vedle nej
	s.pevny(s.model, "Stalk", 0.95, 0, 0.6, 0.5, 0.8, 0.5, KREM)
	s.d(s.model, "Cap", 0.95, 0.8, 0.6, 1.2, 0.5, 1.2, CERVENA)
	s.d(s.model, "Dot", 0.75, 1.3, 0.4, 0.3, 0.1, 0.3, BILA)
	s.d(s.model, "Dot", 1.2, 1.3, 0.85, 0.25, 0.1, 0.25, BILA)
	local x, z = -0.3, 0
	local g = s.skupina("Gnome", "skok", CFrame.new(x, 0, z))
	for _, n in { -0.4, 0.4 } do
		s.d(g, "Boot", x + n, 0, z - 0.1, 0.6, 0.4, 0.9, DREVO_TMAVE)
		s.d(g, "Hand", x + n * 2.2, 1, z - 0.2, 0.4, 0.4, 0.5, rgb(255, 206, 170))
		s.d(g, "Sleeve", x + n * 2.1, 1.3, z, 0.4, 0.6, 0.6, MODRA)
		s.d(g, "Eye", x + n * 0.6, 2.35, z - 0.57, 0.18, 0.25, 0.1, INK)
	end
	s.pevny(g, "Body", x, 0.4, z, 1.4, 1.5, 1.1, MODRA)
	s.d(g, "Belt", x, 0.8, z, 1.5, 0.3, 1.2, INK)
	s.d(g, "Buckle", x, 0.8, z - 0.6, 0.4, 0.3, 0.12, ZLATA)
	s.d(g, "Head", x, 1.9, z, 1.2, 0.9, 1.05, rgb(255, 206, 170))
	s.d(g, "Nose", x, 2.05, z - 0.65, 0.35, 0.3, 0.3, rgb(255, 170, 140))
	s.d(g, "Beard", x, 1.25, z - 0.5, 1.1, 0.8, 0.35, BILA)
	s.d(g, "HatA", x, 2.7, z, 1.5, 0.4, 1.4, CERVENA)
	s.d(g, "HatB", x, 3.1, z, 1.05, 0.5, 1, CERVENA)
	s.d(g, "HatC", x + 0.1, 3.6, z, 0.6, 0.5, 0.6, CERVENA)
	s.d(g, "HatTip", x + 0.25, 4.1, z, 0.35, 0.35, 0.35, BILA)
	bod(s, 1.5, "stouchnout")
end

function STAVITELE.lavicka(s: Stavitel)
	for _, x in { -1.9, 1.9 } do
		s.d(s.model, "Leg", x, 0, 0, 0.5, 1.4, 1.8, INK)
		s.d(s.model, "Arm", x, 2.2, -0.2, 0.5, 0.3, 1.9, INK)
		s.d(s.model, "ArmPost", x, 1.4, -0.9, 0.4, 0.8, 0.4, INK)
		s.d(s.model, "BackPost", x, 1.4, 0.8, 0.4, 2, 0.4, INK)
	end
	s.pevny(s.model, "Plank", 0, 1.4, -0.15, 4.4, 0.35, 1.9, DREVO_SVETLE)
	s.pevny(s.model, "Back", 0, 2.7, 0.75, 4.4, 0.9, 0.35, DREVO_SVETLE)
	s.d(s.model, "BackLow", 0, 2.05, 0.75, 4.4, 0.4, 0.3, DREVO)
	-- Polstarky
	s.d(s.model, "Cushion", -1, 1.7, -0.15, 1.5, 0.2, 1.4, CERVENA)
	s.d(s.model, "Cushion", 1, 1.7, -0.15, 1.5, 0.2, 1.4, TYRKYS)
	for _, x in { -1, 1 } do
		sedadlo(s.model, s.m * CFrame.new(x, 1.75, -0.2), "sednout")
	end
	local g = s.skupina("Bird", "ptak", CFrame.new(1.4, 3.6, 0.75))
	s.d(g, "Body", 1.4, 3.65, 0.75, 0.6, 0.55, 0.8, rgb(90, 180, 240))
	s.d(g, "Belly", 1.4, 3.65, 0.4, 0.45, 0.4, 0.2, KREM)
	s.d(g, "Head", 1.4, 4.1, 0.5, 0.5, 0.45, 0.5, rgb(90, 180, 240))
	s.d(g, "Beak", 1.4, 4.18, 0.18, 0.2, 0.18, 0.25, ZLATA)
	s.d(g, "Tail", 1.4, 3.8, 1.3, 0.35, 0.15, 0.5, rgb(54, 130, 200))
end

function STAVITELE.piknik(s: Stavitel)
	for ix = -1, 1 do
		for iz = -1, 1 do
			local p = s.d(s.model, "Blanket", ix * 2.1, 0, iz * 2.1, 2.1, 0.16, 2.1, if (ix + iz) % 2 == 0 then CERVENA else KREM)
			p.CastShadow = false
		end
	end
	-- Kosik
	s.pevny(s.model, "Basket", 1.9, 0.16, 1.9, 1.8, 1, 1.4, DREVO_SVETLE)
	s.d(s.model, "BasketRim", 1.9, 1.1, 1.9, 2, 0.25, 1.6, DREVO)
	s.d(s.model, "Handle", 1.9, 2, 1.9, 1.9, 0.25, 0.35, DREVO)
	for _, x in { -0.85, 0.85 } do
		s.d(s.model, "HandleSide", 1.9 + x, 1.3, 1.9, 0.25, 0.75, 0.35, DREVO)
	end
	s.d(s.model, "Bread", 1.6, 1.3, 1.9, 0.5, 0.4, 1.2, rgb(220, 160, 84))
	-- Dort uprostred
	s.d(s.model, "Plate", 0, 0.16, 0, 1.7, 0.14, 1.7, BILA)
	s.d(s.model, "Cake", 0, 0.3, 0, 1.3, 0.6, 1.3, rgb(190, 120, 74))
	s.d(s.model, "Icing", 0, 0.9, 0, 1.4, 0.3, 1.4, RUZOVA)
	s.d(s.model, "Candle", 0, 1.2, 0, 0.18, 0.5, 0.18, BILA)
	svetlo(s.d(s.model, "CandleFlame", 0, 1.7, 0, 0.22, 0.3, 0.22, ZLATA), 0.9, 9)
	s.d(s.model, "Apple", -1.1, 0.16, 1.1, 0.5, 0.5, 0.5, CERVENA)
	s.d(s.model, "Apple", -1.7, 0.16, 1.5, 0.5, 0.5, 0.5, LIST)
	for _, smer in { -1, 1 } do
		local x, z = smer * 2, -1.7
		s.d(s.model, "Cushion", x, 0.16, z, 1.6, 0.35, 1.6, if smer == 1 then MODRA else ZLATA)
		-- Sedi sikmo k dortu
		sedadlo(s.model, s.m * CFrame.lookAt(Vector3.new(x, 0.35, z), Vector3.new(0, 0.35, 0)), "sednout")
	end
	motyl(s, 0, 2.7, 0, 1.6, ZLATA)
end

function STAVITELE.ohniste(s: Stavitel)
	for i = 0, 7 do
		local a = i * math.pi / 4
		local p = s.pevny(s.model, "Stone", 0, 0, 0, 1.2, if i % 2 == 0 then 0.8 else 0.6, 0.9, if i % 2 == 0 then KAMEN else KAMEN_TMAVY)
		p.CFrame = s.m * CFrame.Angles(0, a, 0) * CFrame.new(0, p.Size.Y / 2, -1.75)
	end
	s.d(s.model, "Ash", 0, 0, 0, 2.6, 0.2, 2.6, rgb(58, 52, 56))
	for i = 0, 2 do
		local p = s.d(s.model, "Log", 0, 0.3, 0, 0.5, 0.5, 2.5, DREVO)
		p.CFrame = s.m * CFrame.Angles(0, i * math.pi / 3, 0) * CFrame.new(0, 0.55, 0) * CFrame.Angles(math.rad(12), 0, 0)
	end
	local PLAMENY = { { 0, 0, 1, 2.1, rgb(255, 138, 48) }, { 0.45, 0.25, 0.7, 1.4, rgb(255, 180, 64) }, { -0.4, -0.3, 0.6, 1.2, rgb(255, 224, 110) } } :: { { any } }
	for i, f in PLAMENY do
		local p = s.d(s.model, "FireTongue", f[1], 0.7, f[2], f[3], f[4], f[3], f[5])
		p.Material = Enum.Material.Neon
		p.CastShadow = false
		p:SetAttribute("Zije", "plamen")
		if i == 1 then
			local l = Instance.new("PointLight")
			l.Color = rgb(255, 170, 90)
			l.Brightness = 1.6
			l.Range = 16
			l.Parent = p
			castice(p, "sparkles_main", rgb(255, 224, 130), rgb(255, 120, 50), 0.35, 7, 1.4, 5, -2)
		end
	end
	-- Marshmallow na klacku
	local klacek = s.d(s.model, "Stick", 0, 0, 0, 0.18, 0.18, 2.4, DREVO_TMAVE)
	klacek.CFrame = s.m * CFrame.lookAt(Vector3.new(1.95, 0.7, 1), Vector3.new(0.4, 2.2, 0.1))
	local cukr = s.d(s.model, "Marshmallow", 0, 0, 0, 0.45, 0.45, 0.45, BILA)
	cukr.CFrame = klacek.CFrame * CFrame.new(0, 0, -1.2)
	bod(s, 1.2, "foukat")
end

function STAVITELE.houpacka(s: Stavitel)
	for _, x in { -2.9, 2.9 } do
		for _, z in { -1, 1 } do
			local noha = s.pevny(s.model, "Leg", x, 0, z, 0.55, 7.2, 0.55, DREVO)
			noha.CFrame = s.m * CFrame.new(x, 3.5, z * 0.95) * CFrame.Angles(math.rad(-z * 12), 0, 0)
		end
		s.d(s.model, "Brace", x, 2.2, 0, 0.4, 0.4, 2.4, DREVO_TMAVE)
	end
	s.d(s.model, "Beam", 0, 6.8, 0, 6.8, 0.6, 0.6, DREVO_SVETLE)
	for _, x in { -3.4, 3.4 } do
		s.d(s.model, "Knob", x, 6.65, 0, 0.4, 0.9, 0.9, ZLATA)
	end
	local g = s.skupina("SwingSeat", "kyve", CFrame.new(0, 6.8, 0))
	g:SetAttribute("Sila", 4)
	g:SetAttribute("Houpe", 34)
	g:SetAttribute("Tempo", 2.1)
	for _, x in { -1.05, 1.05 } do
		s.d(g, "Rope", x, 1.9, 0, 0.18, 4.9, 0.18, KREM)
	end
	s.d(g, "Board", 0, 1.6, 0, 2.6, 0.3, 1.3, CERVENA)
	sedadlo(g, s.m * CFrame.new(0, 1.75, 0), "houpat")
end

function STAVITELE.oblouk(s: Stavitel)
	for _, x in { -3.4, 3.4 } do
		s.pevny(s.model, "Foot", x, 0, 0, 1.2, 0.8, 1.2, KAMEN)
		s.pevny(s.model, "Post", x, 0.8, 0, 0.7, 6.2, 0.7, DREVO)
		s.d(s.model, "Ribbon", x, 2.6, 0, 0.85, 0.5, 0.85, CERVENA)
		s.d(s.model, "Cap", x, 7, 0, 1.05, 0.5, 1.05, ZLATA)
		-- Vlajka na spici
		s.d(s.model, "Pole", x, 7.5, 0, 0.2, 1.6, 0.2, DREVO_TMAVE)
	end
	-- Oblouk ze stupnu
	for _, k in { { 2.5, 7.3, 1.4 }, { 1.4, 7.8, 1.4 }, { 0, 8.1, 1.9 }, { -1.4, 7.8, 1.4 }, { -2.5, 7.3, 1.4 } } do
		s.d(s.model, "Bow", k[1], k[2], 0, k[3], 0.55, 0.6, DREVO_SVETLE)
	end
	s.d(s.model, "Star", 0, 8.65, 0, 0.8, 0.8, 0.5, ZLATA).CFrame = s.m * CFrame.new(0, 8.95, 0) * CFrame.Angles(0, 0, math.pi / 4)
	local BARVY = { CERVENA, ZLATA, LIST, MODRA, RUZOVA }
	local VYSKY = { 7.3, 7.8, 8.1, 7.8, 7.3 }
	for i = 1, 5 do
		local x = 3.6 - i * 1.2
		local y = VYSKY[i]
		local g = s.skupina("Pennant", "kyve", CFrame.new(x, y, 0))
		g:SetAttribute("Sila", 13)
		g:SetAttribute("Tempo", 2.4)
		s.d(g, "Flag", x, y - 1, 0, 0.95, 1, 0.14, BARVY[i])
		s.d(g, "FlagTip", x, y - 1.4, 0, 0.5, 0.4, 0.14, BARVY[i])
	end
	for i, x in { -3.4, 3.4 } do
		local g = s.skupina("TopFlag", "kyve", CFrame.new(x, 8.9, 0))
		g:SetAttribute("Sila", 12)
		g:SetAttribute("Osa", "y")
		g:SetAttribute("Tempo", 3)
		s.d(g, "Cloth", x + (if i == 1 then 0.7 else -0.7), 8.2, 0, 1.2, 0.8, 0.14, if i == 1 then MODRA else CERVENA)
	end
end

function STAVITELE.balon(s: Stavitel)
	s.pevny(s.model, "Anchor", 0, 0, 0, 1.6, 0.8, 1.6, KAMEN_TMAVY)
	s.d(s.model, "AnchorRing", 0, 0.8, 0, 0.7, 0.3, 0.7, ZLATA)
	for _, x in { -1.6, 1.6 } do
		s.d(s.model, "Sandbag", x, 0, 0.6, 0.9, 0.7, 0.8, rgb(206, 170, 112))
		s.d(s.model, "SandbagTie", x, 0.7, 0.6, 0.4, 0.2, 0.35, DREVO_TMAVE)
	end
	local g = s.skupina("Balloon", "kyve", CFrame.new(0, 1, 0))
	g:SetAttribute("Sila", 3.5)
	g:SetAttribute("Osa", "xz")
	g:SetAttribute("Tempo", 0.7)
	s.d(g, "Tether", 0, 1, 0, 0.18, 3, 0.18, KREM)
	s.d(g, "Basket", 0, 4, 0, 1.8, 1.2, 1.8, DREVO_SVETLE)
	s.d(g, "BasketRim", 0, 5.1, 0, 2.05, 0.3, 2.05, DREVO)
	for _, x in { -0.8, 0.8 } do
		for _, z in { -0.8, 0.8 } do
			s.d(g, "Line", x, 5.3, z, 0.12, 1.5, 0.12, KREM)
		end
	end
	svetlo(s.d(g, "Burner", 0, 5.8, 0, 0.5, 0.6, 0.5, SKLO), 1.2, 14)
	-- Obal po vrstvach, strany barevne a rohy kremove
	for i, v in { { 6.7, 2.4, 0.8 }, { 7.5, 4, 1 }, { 8.5, 5.2, 2.2 }, { 10.7, 4.2, 1 }, { 11.7, 2.6, 0.7 } } do
		s.d(g, "Envelope", 0, v[1], 0, v[2], v[3], v[2] * 0.62, if i % 2 == 0 then ZLATA else CERVENA)
		s.d(g, "Envelope", 0, v[1] + 0.02, 0, v[2] * 0.62, v[3] - 0.04, v[2], if i % 2 == 0 then CERVENA else KREM)
	end
	s.d(g, "Crown", 0, 12.4, 0, 0.9, 0.4, 0.9, ZLATA)
end

function STAVITELE.kasna(s: Stavitel)
	for _, k in { { 0, -3.3, 5.4, 1.2 }, { 0, 3.3, 5.4, 1.2 }, { -3.3, 0, 1.2, 5.4 }, { 3.3, 0, 1.2, 5.4 } } do
		s.pevny(s.model, "Wall", k[1], 0, k[2], k[3], 1.5, k[4], KAMEN)
		s.d(s.model, "Rim", k[1], 1.5, k[2], k[3] + (if k[3] > 2 then 0 else 0.3), 0.35, k[4] + (if k[4] > 2 then 0 else 0.3), KAMEN_SVETLY)
	end
	for _, x in { -2.8, 2.8 } do
		for _, z in { -2.8, 2.8 } do
			s.pevny(s.model, "Corner", x, 0, z, 1.4, 1.9, 1.4, KAMEN_TMAVY)
			s.d(s.model, "CornerTop", x, 1.9, z, 0.8, 0.3, 0.8, ZLATA)
		end
	end
	local hladina = s.pevny(s.model, "Pool", 0, 0, 0, 5.6, 1.1, 5.6, VODA)
	hladina.Transparency = 0.15
	s.pevny(s.model, "Column", 0, 1.1, 0, 1.2, 2.3, 1.2, KAMEN)
	s.d(s.model, "Bowl", 0, 3.4, 0, 3, 0.5, 3, KAMEN_SVETLY)
	s.d(s.model, "BowlWater", 0, 3.85, 0, 2.5, 0.12, 2.5, VODA)
	s.d(s.model, "Spout", 0, 3.9, 0, 0.7, 0.6, 0.7, ZLATA)
	local function proud(x: number, y: number, z: number, sirka: number, vyska: number, hloubka: number): Part
		local p = s.d(s.model, "Water", x, y, z, sirka, vyska, hloubka, rgb(176, 228, 255))
		p.Transparency = 0.3
		p.CastShadow = false
		p:SetAttribute("Zije", "voda")
		return p
	end
	castice(proud(0, 4.4, 0, 0.45, 1.6, 0.45), "sparkles_main", BILA, VODA, 0.3, 14, 0.9, 7, 18)
	for _, k in { { 0, -1.55 }, { 0, 1.55 }, { -1.55, 0 }, { 1.55, 0 } } do
		proud(k[1], 1.1, k[2], if k[1] == 0 then 0.9 else 0.22, 2.7, if k[1] == 0 then 0.22 else 0.9)
	end
	bod(s, 2, "mince")
end

-- Socha: barvy mazlicka prevedene na kamen (dosahl-li nejvyssi urovne, na zlato)
local function zkamenet(barva: Color3, zlata: boolean): Color3
	local jas = barva.R * 0.3 + barva.G * 0.59 + barva.B * 0.11
	if zlata then
		return rgb(150, 98, 24):Lerp(rgb(255, 232, 130), jas)
	end
	return rgb(70, 76, 92):Lerp(rgb(214, 218, 224), jas)
end

function STAVITELE.socha(s: Stavitel)
	s.pevny(s.model, "Step", 0, 0, 0, 5.8, 0.6, 5.8, KAMEN_TMAVY)
	s.pevny(s.model, "Pedestal", 0, 0.6, 0, 4.4, 1.8, 4.4, KAMEN)
	s.d(s.model, "PedestalTop", 0, 2.4, 0, 4.9, 0.4, 4.9, KAMEN_SVETLY)
	s.d(s.model, "Plaque", 0, 1.1, -2.25, 2.4, 0.9, 0.2, ZLATA)
	s.d(s.model, "Paw", 0, 1.25, -2.38, 0.55, 0.35, 0.1, DREVO_TMAVE)
	for i = -1, 1 do
		s.d(s.model, "Toe", i * 0.3, 1.65, -2.38, 0.2, 0.2, 0.1, DREVO_TMAVE)
	end
	for _, x in { -2.45, 2.45 } do
		s.d(s.model, "Torch", x, 0.6, -2.45, 0.6, 1, 0.6, INK)
		svetlo(s.d(s.model, "TorchLight", x, 1.6, -2.45, 0.45, 0.6, 0.45, SKLO), if x < 0 then 1.2 else 0, 13)
	end
	local podoba = s.socha or { druh = Druhy.PORADI[1], faze = 2, zlata = false }
	local tvor = StudsPets.create(podoba.druh, s.m * CFrame.new(0, 2.8, 0), 0.25, podoba.faze)
	if tvor then
		-- Vsechny sochy jsou stejne velke, at uz je mazlicek mlade nebo dospely
		local _, rozmer = tvor:GetBoundingBox()
		local meritko = math.min(4.6 / math.max(rozmer.Y, 0.1), 5.6 / math.max(rozmer.X, rozmer.Z, 0.1))
		tvor:ScaleTo(tvor:GetScale() * meritko)
		tvor.Name = "PetStatue"
		for _, p in tvor:GetDescendants() do
			if p:IsA("BasePart") then
				p.Color = zkamenet(p.Color, podoba.zlata)
				p.Material = Enum.Material.Plastic
				if p:IsA("MeshPart") then p.TextureID = "" end -- kamen nema malovane barvy
			end
		end
		tvor:SetAttribute("Druh", nil) -- neni to zivy mazlicek
		tvor.Parent = s.model
	end
	local lesk = s.d(s.model, "Shine", 0, 2.8, 0, 4, 4, 4, BILA)
	lesk.Transparency = 1
	castice(lesk, "sparkles_main", if podoba.zlata then ZLATA else BILA, BILA, 0.45, if podoba.zlata then 5 else 2, 1.2, 0.4, 0)
end

function STAVITELE.strom(s: Stavitel)
	local KURA, KVET, KVET_SVETLY, KVET_TMAVY = rgb(92, 66, 92), rgb(176, 126, 232), rgb(212, 170, 255), rgb(136, 92, 200)
	s.pevny(s.model, "Trunk", 0, 0, 0, 1.6, 6, 1.6, KURA)
	for _, k in { { 0, -1.2, 0.9, 1.2 }, { 0, 1.2, 0.9, 1.2 }, { -1.2, 0, 1.2, 0.9 }, { 1.2, 0, 1.2, 0.9 } } do
		s.d(s.model, "Root", k[1], 0, k[2], k[3], 0.7, k[4], KURA)
	end
	s.d(s.model, "Branch", 1.4, 4.6, 0, 2, 0.7, 0.7, KURA)
	s.d(s.model, "Branch", -1.3, 5.1, 0.4, 1.8, 0.6, 0.6, KURA)
	s.d(s.model, "Crown", 0, 6, 0, 6.6, 1.6, 5, KVET_TMAVY)
	s.d(s.model, "Crown", 0, 6.05, 0, 5, 1.6, 6.6, KVET)
	s.d(s.model, "Crown", 0, 7.6, 0, 5.4, 1.6, 5.4, KVET)
	s.d(s.model, "Crown", 0, 9.2, 0, 3.8, 1.4, 3.8, KVET_SVETLY)
	local spicka = s.d(s.model, "Crown", 0, 10.6, 0, 2, 0.9, 2, KVET_SVETLY)
	castice(spicka, "sparkles_main", KVET_SVETLY, RUZOVA, 0.5, 4, 5, 1.4, 1.6)
	for i, k in { { 2.4, -1.7, 1.6 }, { -2.4, -1.6, 2.3 }, { 2.2, 1.9, 2.4 }, { -2.3, 1.8, 1.5 }, { 0.2, -2.7, 2.1 } } do
		local x, z, delka = k[1], k[2], k[3]
		local g = s.skupina("TreeLantern", "kyve", CFrame.new(x, 6, z))
		g:SetAttribute("Sila", 6)
		g:SetAttribute("Osa", "xz")
		g:SetAttribute("Tempo", 1 + i * 0.12)
		local y = 6 - delka
		s.d(g, "String", x, y, z, 0.12, delka, 0.12, KREM)
		s.d(g, "Lid", x, y - 0.15, z, 0.95, 0.2, 0.95, INK)
		svetlo(s.d(g, "Glass", x, y - 1.05, z, 0.8, 0.9, 0.8, if i % 2 == 0 then rgb(214, 246, 255) else SKLO), if i == 5 then 1.7 else 0, 18)
	end
end

-- Podoba sochy: mazlicek s nejvyssi urovni, pri shode vzacnejsi druh (stejne jako na karte v okne Islands)
function DekoraceModel.nejlepsi(tvorove: { { druh: string, level: number } }): Socha?
	local druh, level = nil :: string?, 0
	for _, t in tvorove do
		if not druh or t.level > level or (t.level == level and (table.find(Druhy.PORADI, t.druh) or 0) > (table.find(Druhy.PORADI, druh) or 0)) then
			druh, level = t.druh, t.level
		end
	end
	return if druh then { druh = druh, faze = Druhy.faze(level), zlata = level >= Config.TVOROVE.MAX_LEVEL } else nil
end

-- Postavi ozdobu. nil = neznamy druh. socha = podoba mazlicka na sose (jen druh "socha").
function DekoraceModel.postavit(rodic: Instance?, misto: CFrame, id: string, socha: Socha?): Model?
	local stavitel = STAVITELE[id]
	if not stavitel or not Dekorace.najit(id) then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Decor"
	local function pevny(kam: Instance, jmeno: string, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
		local p = Studs.dil(kam, jmeno, misto * CFrame.new(x, spodek + vyska / 2, z), Vector3.new(sx, vyska, sz), barva)
		p.CanTouch = false
		if math.min(sx, vyska, sz) < 0.6 then
			Studs.povrch(p, true)
		end
		return p
	end
	local function d(kam: Instance, jmeno: string, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
		local p = pevny(kam, jmeno, x, spodek, z, sx, vyska, sz, barva)
		p.CanCollide, p.CanQuery = false, false
		p.CastShadow = math.max(sx, vyska, sz) >= 1
		return p
	end
	local function skupina(jmeno: string, zije: string, pivot: CFrame): Model
		local g = Instance.new("Model")
		g.Name = jmeno
		g.WorldPivot = misto * pivot
		g:SetAttribute("Zije", zije)
		g.Parent = model
		return g
	end
	stavitel({ d = d, pevny = pevny, skupina = skupina, m = misto, model = model, socha = socha })
	model.WorldPivot = misto
	model.Parent = rodic
	return model
end

return DekoraceModel
