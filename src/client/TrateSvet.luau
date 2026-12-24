--!strict
-- Krajina kolem trati lovu vajec (24. 12.: kazda trat ma mit vlastni svet). Blackwake Run: vraky, lucerny,
-- mlha u hladiny a lebkova skala za pokladem. Jelly Lagoon: velke pruhledne meduzy, koraly, rasy, bubliny
-- a letajici ryby. Kraken Climb: velka chapadla, vir kolem hlavy, utesy a bourkove mraky.
-- Nad kazdou truhlou se toci obri vejce, ktere je videt uz ze startu.
--
-- Vsechno stoji jen na klientovi, bez kolize a mimo skoky: plosiny, prekazky ani cas trati se nemeni.
-- Krajina jedne trati ma 130 az 260 dilu a je na mori jen po dobu lovu. Kdy vyjede z vody a kdy se hybe,
-- rozhoduje Controllers/TrateNalada, tady jsou tvary a vzorce pohybu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)

local Svet = {}

local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local SEA = Course.SEA

local INK, TMAVA, DREVO, MED = rgb(28, 29, 53), rgb(92, 48, 37), rgb(140, 78, 48), rgb(222, 141, 65)
local LANO, MOSAZ, KOST = rgb(247, 215, 149), rgb(255, 170, 35), rgb(255, 245, 215)
local TYRKYS, VODA, RUZOVA = rgb(68, 247, 195), rgb(98, 236, 255), rgb(255, 122, 204)
local FIALOVA, KORAL, ORANZ = rgb(196, 110, 255), rgb(255, 111, 97), rgb(255, 160, 72)
local PENA, SKALA, HADR = rgb(236, 250, 255), rgb(74, 88, 128), rgb(190, 184, 170)
local CHAPADLO, CHAPADLO2, PRISAVKA = rgb(114, 38, 122), rgb(156, 49, 121), rgb(255, 154, 144)

-- Kus krajiny: vyjizdi z vody a hybe se najednou
export type Kus = {
	model: Model,
	koren: CFrame,
	dily: { BasePart },
	od: { CFrame }, -- klidova poloha dilu vuci korenu
	ram: { CFrame },
	poradi: number, -- 1 az pocet plosin: s kterou plosinou vyjede
	hloubka: number,
	nebe: boolean, -- mraky a vejce se nevynoruji, jen se objevi
	pruhlednost: { number },
	zdvih: number, -- 0 = pryc, 1 = na miste; -1 = jeste nepolozeny
	hybat: ((k: Kus, koren: CFrame, t: number) -> ())?,
	emitory: { ParticleEmitter },
}

local function novy(jmeno: string, koren: CFrame, poradi: number, nebe: boolean?): Kus
	local model = Instance.new("Model")
	model.Name = jmeno
	return {
		model = model, koren = koren, dily = {}, od = {}, ram = {}, poradi = poradi, hloubka = 0,
		nebe = nebe == true, pruhlednost = {}, zdvih = -1, hybat = nil, emitory = {},
	}
end

local function zapsat(k: Kus, p: BasePart, od: CFrame)
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	table.insert(k.dily, p)
	table.insert(k.od, od)
	table.insert(k.ram, k.koren * od)
	table.insert(k.pruhlednost, p.Transparency)
end

local function dil(k: Kus, jmeno: string, od: CFrame, velikost: Vector3, barva: Color3, pruhlednost: number?): Part
	local p = Studs.dil(k.model, jmeno, k.koren * od, velikost, barva)
	p.Transparency = pruhlednost or 0
	zapsat(k, p, od)
	return p
end

local function sviti(k: Kus, jmeno: string, od: CFrame, velikost: Vector3, barva: Color3, dosah: number?): Part
	local p = dil(k, jmeno, od, velikost, barva)
	p.Material = Enum.Material.Neon
	if dosah then
		local s = Instance.new("PointLight")
		s.Color, s.Range, s.Brightness, s.Shadows = barva, dosah, 1.3, false
		s.Parent = p
	end
	return p
end

local function koule(k: Kus, jmeno: string, od: CFrame, prumer: number, barva: Color3, pruhlednost: number): Part
	local p = dil(k, jmeno, od, Vector3.one * prumer, barva, pruhlednost)
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.SmoothPlastic
	return p
end

-- Vzorce pohybu -------------------------------------------------------------------------------------

-- Cely kus jako jeden pevny celek
function Svet.tuhe(k: Kus, koren: CFrame)
	for i, od in k.od do
		k.ram[i] = koren * od
	end
end

-- Pohupovani na vlnach
local function houpani(vyska: number, naklon: number, tempo: number, faze: number): (Kus, CFrame, number) -> ()
	return function(k, koren, t)
		local a = t * tempo + faze
		Svet.tuhe(k, koren * cf(0, vyska * sin(a), 0) * rot(naklon * sin(a * 0.8 + 1), 0, naklon * cos(a * 0.7)))
	end
end

export type Clanek = { sirka: number, delka: number, uhel: number }

-- Clanky chapadla presne podle modelu na serveru (server/TrateDily.tentacle), at klidova poloha sedi
Svet.CHAPADLO = {} :: { Clanek }
for i, uhel in { 8, 18, 30, 35, 46, 50, 40 } do
	Svet.CHAPADLO[i] = { sirka = 3.2 - i * 0.34, delka = 2.95 - i * 0.2, uhel = uhel }
end

-- Stred kazdeho clanku. vlna = jak moc se chapadlo sviji, ohyb = 1 klid, mensi = napriamene, vetsi = svinute.
function Svet.chapadlo(clanky: { Clanek }, pata: CFrame, strana: number, t: number, vlna: number, ohyb: number, kam: { CFrame })
	local kloub = pata
	for i, c in clanky do
		kloub *= rot(rad(c.uhel) * strana * ohyb + vlna * sin(t * 1.15 - i * 0.75), 0, 1.2 * vlna * sin(t * 0.8 - i * 0.6))
		kam[i] = kloub * cf(0, c.delka / 2, 0)
		kloub *= cf(0, c.delka, 0)
	end
end

-- Prisavka lezi na boku clanku (stejne jako na serveru)
function Svet.prisavka(c: Clanek, strana: number): CFrame
	return cf(-c.sirka / 2, 0, strana * c.sirka * 0.19)
end

-- Spolecne -----------------------------------------------------------------------------------------

type Stavby = { () -> Kus? }

-- Obri vejce nad truhlou v cili s kruhem jisker v barve vzacnosti
local function obriVejce(c: Course.Course, seznam: Stavby)
	table.insert(seznam, function()
		local druh = Druhy.najit(c.egg)
		if not druh then return nil end
		local barva = Krizeni.popis(c.egg).barva
		local koren = cf(c.prize + v(0, 15, 0))
		local k = novy("GiantEgg", koren, #c.pads, true)
		local vejce = Vajicko.postavit(druh, koren, 3.2)
		for _, p in vejce:GetDescendants() do
			if p:IsA("BasePart") then zapsat(k, p, koren:ToObjectSpace(p.CFrame)) end
		end
		vejce.Parent = k.model
		local vejceDilu = #k.dily
		for i = 1, 10 do
			sviti(k, "Orbit", cf(), Vector3.one * (if i % 2 == 0 then 1.1 else 0.7), if i % 2 == 0 then barva else KOST, if i == 1 then 34 else nil)
		end
		k.hybat = function(kus, stred, t)
			local tocit = stred * cf(0, 0.9 * sin(t * 1.3), 0) * rot(0, t * 0.7 % (2 * pi), 0.06 * sin(t * 0.9))
			for i, od in kus.od do
				if i <= vejceDilu then
					kus.ram[i] = tocit * od
				else
					local a = (i - vejceDilu) * pi / 5 - t * 0.9 % (2 * pi)
					kus.ram[i] = stred * cf(cos(a) * 9.5, 7 + 2.4 * sin(a * 2 + t), sin(a) * 9.5) * rot(a, a, 0)
				end
			end
		end
		return k
	end)
end

-- Emitor v neviditelnem dilu, ktery patri ke kusu
local function castice(k: Kus, jmeno: string, od: CFrame, prostor: Vector3): (Part, ParticleEmitter)
	local p = dil(k, jmeno, od, prostor, PENA, 1)
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Enabled = false -- zapina je TrateNalada podle vzdalenosti
	e.Parent = p
	table.insert(k.emitory, e)
	return p, e
end

-- Nizka mlha u hladiny. Lezi po stranach trati, plosiny zustavaji citelne.
local function mlha(seznam: Stavby, x: number, z: number, sx: number, sz: number, poradi: number, barva: Color3)
	table.insert(seznam, function()
		local k = novy("Mist", cf(x, SEA + 0.8, z), poradi, true)
		local _, e = castice(k, "MistSource", cf(), v(sx, 0.6, sz))
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(barva)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 5), NumberSequenceKeypoint.new(1, 11) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.8), NumberSequenceKeypoint.new(0.7, 0.84), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(6, 9)
		e.Speed = NumberRange.new(0.3, 0.9)
		e.SpreadAngle = Vector2.new(80, 80)
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-8, 8)
		e.Rate = 2.4
		return k
	end)
end

-- 1) Blackwake Run ---------------------------------------------------------------------------------

local function predekVraku(koren: CFrame, poradi: number): Kus
	local k = novy("WreckBow", koren, poradi)
	dil(k, "Hull", cf(0, 0.6, 0), v(9, 6, 20), INK)
	dil(k, "Hull", cf(0, 4.6, 1), v(11, 2.4, 22), TMAVA)
	dil(k, "Deck", cf(0, 6, 1), v(10, 0.5, 21), DREVO)
	dil(k, "Bow", cf(0, 2.6, -13), v(7, 6.6, 6), TMAVA)
	dil(k, "BowTip", cf(0, 4.2, -17.4), v(4, 4.6, 3.4), INK)
	dil(k, "Bowsprit", cf(0, 9, -21.6) * rot(0.35, 0, 0), v(0.9, 0.9, 12), DREVO)
	dil(k, "Mast", cf(0, 15, 2) * rot(0, 0, 0.12), v(1.7, 19, 1.7), TMAVA)
	dil(k, "Yard", cf(-1, 21, 2) * rot(0, 0, 0.2), v(16, 0.9, 0.9), DREVO)
	for _, s in { -1, 1 } do
		dil(k, "Band", cf(s * 5.6, 5, 1), v(0.5, 0.7, 22.4), MOSAZ)
		for i = 0, 1 do
			sviti(k, "Gunport", cf(s * 5.6, 3.9, -4 + i * 8), v(0.4, 1.5, 1.7), TYRKYS, if i == 0 then 16 else nil)
		end
	end
	-- Roztrhana plachta: pruhy visi z rahna a vlaji
	local prvni = #k.dily + 1
	local zavesy: { CFrame }, delky = {}, { 8, 4.5, 9.5, 6, 3 }
	for i, delka in delky do
		zavesy[i] = cf(-1, 21, 2) * rot(0, 0, 0.2) * cf(-6.4 + (i - 1) * 3.1, -0.4, -0.2)
		dil(k, "TornSail", zavesy[i] * cf(0, -delka / 2, 0), v(2.8, delka, 0.4), if i % 2 == 0 then HADR else KOST)
	end
	k.hybat = function(kus, stred, t)
		local tedy = stred * cf(0, 0.25 * sin(t * 0.9), 0) * rot(0.015 * sin(t * 0.7), 0, 0.03 * sin(t * 0.6))
		for i, od in kus.od do
			local z = i - prvni + 1
			kus.ram[i] = tedy * (if z >= 1 then zavesy[z] * rot(0.3 * sin(t * 2.3 - z * 0.8), 0, 0) * cf(0, -delky[z] / 2, 0) else od)
		end
	end
	return k
end

local function zebra(koren: CFrame, poradi: number): Kus
	local k = novy("WreckRibs", koren, poradi)
	dil(k, "Keel", cf(0, 0.2, 0), v(2.2, 1.6, 27), INK)
	for i = 0, 4 do
		local z, vys = -10 + i * 5, 6.4 - math.abs(i - 2) * 1.1
		for _, s in { -1, 1 } do
			dil(k, "Rib", cf(s * 3.4, 2.4, z) * rot(0, 0, -s * 0.75), v(1, 5.6, 1.3), TMAVA)
			dil(k, "Rib", cf(s * 5.3, 4 + vys / 2, z) * rot(0, 0, s * 0.12), v(0.95, vys, 1.2), DREVO)
		end
	end
	dil(k, "Plank", cf(5.9, 5.4, -3) * rot(0.05, 0, 0.1), v(0.5, 1.4, 14), MED)
	dil(k, "Plank", cf(-5.9, 7.2, 4) * rot(-0.08, 0, -0.1), v(0.5, 1.3, 11), MED)
	k.hybat = houpani(0.2, 0.012, 0.8, poradi)
	return k
end

-- Zad vraku stoji ve vode kolmo, v oknech se porad sviti
local function zadVraku(koren: CFrame, poradi: number): Kus
	local k = novy("WreckStern", koren, poradi)
	dil(k, "Stern", cf(0, 5, 0), v(14, 14, 8), rgb(81, 18, 45))
	dil(k, "Stern", cf(0, 0, 5), v(12, 8, 9), INK)
	dil(k, "Rail", cf(0, 12.6, -0.4), v(15.4, 1.6, 9), DREVO)
	dil(k, "Trim", cf(0, 9.8, -4.2), v(14.4, 0.7, 0.7), MOSAZ)
	dil(k, "Trim", cf(0, 5, -4.2), v(14.4, 0.7, 0.7), MOSAZ)
	for i = -1, 1 do
		sviti(k, "Window", cf(i * 4.2, 7.4, -4.1), v(2.7, 3.2, 0.4), if i == 0 then rgb(255, 214, 120) else TYRKYS, if i == 0 then 18 else nil)
		dil(k, "WindowBar", cf(i * 4.2, 7.4, -4.35), v(0.35, 3.2, 0.3), INK)
	end
	dil(k, "Rudder", cf(0, 1.4, -4.8), v(1.1, 6, 1.6), DREVO)
	k.hybat = houpani(0.3, 0.02, 0.75, poradi)
	return k
end

-- Kul s ramenem, lucerna se na nem kyve
local function lucerna(koren: CFrame, poradi: number, ohen: Color3, svetlo: boolean): Kus
	local k = novy("LanternPost", koren, poradi)
	dil(k, "Post", cf(0, 3.2, 0) * rot(0, 0, 0.05), v(1.2, 11, 1.2), TMAVA)
	dil(k, "PostArm", cf(1.7, 8, 0), v(4, 0.7, 0.7), DREVO)
	local zaves = cf(3.2, 7.7, 0)
	local casti = { cf(0, -0.5, 0), cf(0, -1.8, 0), cf(0, -2.75, 0) }
	dil(k, "Cap", zaves * casti[1], v(1.5, 0.5, 1.5), INK)
	sviti(k, "GhostFire", zaves * casti[2], v(1.2, 1.7, 1.2), ohen, if svetlo then 18 else nil)
	dil(k, "Base", zaves * casti[3], v(1.5, 0.35, 1.5), MOSAZ)
	k.hybat = function(kus, stred, t)
		local kyv = zaves * rot(0.16 * sin(t * 1.7 + poradi), 0, 0.12 * sin(t * 1.3 + poradi * 2))
		for i, od in kus.od do
			kus.ram[i] = stred * (if i > 2 then kyv * casti[i - 2] else od)
		end
	end
	return k
end

local function plovouci(koren: CFrame, poradi: number, sud: boolean): Kus
	local k = novy("Flotsam", koren, poradi)
	if sud then
		dil(k, "Barrel", cf(0, 0.2, 0), v(2.6, 3, 2.6), DREVO)
		dil(k, "Hoop", cf(0, 0.9, 0), v(2.85, 0.4, 2.85), INK)
	else
		dil(k, "Crate", cf(0, 0, 0), v(3, 3, 3), MED)
		dil(k, "Lid", cf(0, 1.55, 0), v(3.3, 0.4, 3.3), TMAVA)
	end
	k.hybat = houpani(0.45, 0.22, 1.2, poradi * 1.7)
	return k
end

-- Ploutev krouzi u vraku. Jen vyhruzka, nikoho nehoni.
local function ploutev(koren: CFrame, poradi: number, polomerX: number, polomerZ: number, tempo: number): Kus
	local k = novy("SharkFin", koren, poradi)
	local modra = rgb(58, 103, 140)
	dil(k, "Fin", cf(0, 0.7, 0) * rot(-0.35, 0, 0), v(0.5, 2.8, 2), modra)
	dil(k, "Fin", cf(0, 0.1, 0.9), v(0.55, 1.6, 2.6), modra)
	dil(k, "FinWake", cf(-0.7, 0, 2.6) * rot(0, -0.3, 0), v(0.3, 0.24, 3.4), PENA, 0.2)
	dil(k, "FinWake", cf(0.7, 0, 2.6) * rot(0, 0.3, 0), v(0.3, 0.24, 3.4), PENA, 0.2)
	k.hybat = function(kus, stred, t)
		local a = t * tempo + poradi
		local misto = v(cos(a) * polomerX, -0.3 + 0.35 * sin(t * 0.7 + poradi), sin(a) * polomerZ)
		local smer = v(-sin(a) * polomerX, 0, cos(a) * polomerZ) * math.sign(tempo)
		Svet.tuhe(kus, stred * CFrame.lookAt(misto, misto + smer) * rot(0, 0.12 * sin(t * 5), 0))
	end
	return k
end

-- Lebkova skala za pokladem, tlamou k zacatku trati. Podle ni hrac od prvniho skoku vi, kam bezi.
local function lebka(koren: CFrame, poradi: number): Kus
	local k = novy("SkullRock", koren, poradi)
	local kamen, svetly = rgb(120, 122, 132), rgb(150, 152, 158)
	dil(k, "Rock", cf(0, 0, 3), v(26, 4, 18), rgb(84, 88, 102))
	dil(k, "Rock", cf(-11, 3, 6), v(7, 7, 9), rgb(98, 102, 116))
	dil(k, "Rock", cf(12, 2.4, 4), v(6, 6, 10), rgb(98, 102, 116))
	dil(k, "Skull", cf(0, 6, 3), v(13, 9, 10), kamen)
	dil(k, "Skull", cf(0, 14, 3), v(19, 9, 13), svetly)
	dil(k, "Skull", cf(0, 20, 3.4), v(15, 4, 11), kamen)
	dil(k, "Cheek", cf(-7.6, 9.4, -2.2), v(4, 2, 4), kamen)
	dil(k, "Cheek", cf(7.6, 9.4, -2.2), v(4, 2, 4), kamen)
	dil(k, "Nose", cf(0, 10.8, -3.6), v(2, 2.6, 0.6), INK)
	dil(k, "Maw", cf(0, 5, -2.1), v(10, 5, 0.6), INK)
	for i = -2, 2 do
		dil(k, "Tooth", cf(i * 2, 7, -2.7), v(1.3, if i % 2 == 0 then 2.6 else 1.8, 0.9), KOST)
	end
	local oci = #k.dily + 1
	for _, s in { -1, 1 } do
		dil(k, "Socket", cf(s * 4.6, 14, -3.6), v(5.2, 4.6, 0.6), INK)
		sviti(k, "EyeFire", cf(s * 4.6, 13.8, -4), v(2.4, 2.4, 0.6), TYRKYS, 26)
	end
	k.hybat = function(kus, stred, t)
		for i, od in kus.od do
			-- Ohynky v ocich se stridave divaji doleva a doprava
			local oko = i > oci and (i - oci) % 2 == 1
			kus.ram[i] = stred * (if oko then od * cf(1.1 * sin(t * 0.6), 0.3 * sin(t * 2.7), 0) else od)
		end
	end
	return k
end

local function bludicky(poradi: number, mista: { Vector3 }): Kus
	local k = novy("Wisps", cf(0, SEA, 0), poradi, true)
	for _, m in mista do
		sviti(k, "Wisp", cf(m), Vector3.one * 0.9, TYRKYS, nil)
	end
	k.hybat = function(kus, stred, t)
		for i, od in kus.od do
			local a = t * 0.5 + i * 1.9
			kus.ram[i] = stred * od * cf(4 * sin(a), 1.4 * sin(a * 2.1), 3 * cos(a * 0.8)) * rot(a, a, 0)
		end
	end
	return k
end

local function blackwake(c: Course.Course, s: Stavby)
	local function pridat(f: () -> Kus) table.insert(s, f) end
	pridat(function() return predekVraku(cf(66, SEA, -33) * rot(0.05, -0.9, 0.16), 4) end)
	pridat(function() return zebra(cf(124, SEA, -27) * rot(0, 1.35, 0.06), 10) end)
	pridat(function() return zadVraku(cf(172, SEA - 1, 36) * rot(0.14, 0.5, -0.1), 14) end)
	-- Skala stoji za zatokou, celem k molu (mistni -Z miri na -X)
	pridat(function() return lebka(cf(226, SEA, -2) * rot(0, pi / 2, 0), 18) end)
	-- Po obou stranach trati, na strane kapitana az za jeho clunem
	for i, m in { v(47, 0, -15), v(92, 0, -20), v(108, 0, -16), v(152, 0, -20), v(182, 0, -17) } do
		pridat(function() return lucerna(cf(m + v(0, SEA, 0)) * rot(0, i * 0.7 + 0.4, 0), 2 + i * 3, TYRKYS, i % 2 == 1) end)
	end
	for i, m in { v(62, 0, 27), v(96, 0, 30), v(130, 0, 27), v(206, 0, 28) } do
		pridat(function() return lucerna(cf(m + v(0, SEA, 0)) * rot(0, i * 1.3, 0), 1 + i * 4, if i % 2 == 0 then TYRKYS else rgb(255, 196, 74), i % 2 == 0) end)
	end
	for i, m in { v(56, 0, -14), v(78, 0, -17), v(103, 0, -24), v(141, 0, -15), v(164, 0, -19), v(112, 0, 29), v(146, 0, 31), v(196, 0, -16) } do
		pridat(function() return plovouci(cf(m + v(0, SEA, 0)) * rot(0, i * 1.1, 0), 1 + i * 2, i % 2 == 0) end)
	end
	pridat(function() return ploutev(cf(84, SEA, -21), 5, 9, 3.4, 0.6) end)
	pridat(function() return ploutev(cf(150, SEA, -16), 12, 8, 3, -0.7) end)
	pridat(function() return ploutev(cf(191, SEA, -15), 16, 7, 3.2, 0.8) end)
	pridat(function() return bludicky(9, { v(72, 7, -18), v(100, 9, 27), v(128, 8, -18), v(160, 10, 28), v(190, 8, -18), v(214, 12, 14) }) end)
	mlha(s, 70, -20, 46, 14, 3, rgb(206, 240, 232))
	mlha(s, 122, -22, 50, 14, 9, rgb(206, 240, 232))
	mlha(s, 178, -20, 46, 14, 14, rgb(206, 240, 232))
	mlha(s, 80, 31, 56, 12, 5, rgb(206, 240, 232))
	mlha(s, 150, 32, 64, 12, 12, rgb(206, 240, 232))
	mlha(s, 226, -2, 16, 38, 18, rgb(180, 244, 226))
end

-- 2) Jelly Lagoon ----------------------------------------------------------------------------------

-- Velka pruhledna meduza se vznasi nad vodou a pulzuje: vrstvy zvonu se k sobe stahuji a chapadla se rozeviraji
local function meduza(koren: CFrame, poradi: number, m: number, barva: Color3): Kus
	local k = novy("GiantJelly", koren, poradi)
	local zvon = { { 0, 9.6, 1.4 }, { 1.6, 8.4, 2 }, { 3.4, 6, 1.7 }, { 4.7, 3.4, 1 } }
	for i, z in zvon do
		dil(k, "Bell", cf(0, z[1] * m, 0), v(z[2], z[3], z[2]) * m, if i == 1 then barva:Lerp(KOST, 0.35) else barva, 0.32 + i * 0.03)
	end
	sviti(k, "Core", cf(0, 1.6 * m, 0), v(3, 2.4, 3) * m, VODA, 22)
	local prvni = #k.dily
	local HADICEK = 6
	for i = 1, HADICEK do
		for j = 1, 2 do
			dil(k, "Tendril", cf(), v(0.75 - j * 0.12, 4.4, 0.75 - j * 0.12) * m, if (i + j) % 2 == 0 then barva else KOST, 0.18)
		end
	end
	k.hybat = function(kus, stred, t)
		local faze = t * 1.5 + poradi
		local stah = 0.5 + 0.5 * sin(faze)
		local tedy = stred * cf(1.6 * sin(t * 0.3 + poradi), 1.3 * sin(faze - 0.9), 1.2 * cos(t * 0.25 + poradi)) * rot(0.06 * sin(t * 0.6 + poradi), t * 0.1 % (2 * pi), 0.06 * cos(t * 0.5))
		for i, z in zvon do
			kus.ram[i] = tedy * cf(0, z[1] * m * (1.12 - 0.26 * stah), 0)
		end
		kus.ram[prvni] = tedy * kus.od[prvni]
		for i = 1, HADICEK do
			local a = i * 2 * pi / HADICEK
			local rozevreni = 0.1 + 0.3 * stah
			local kloub = tedy * rot(0, a, 0) * cf(3.1 * m, -0.5 * m, 0) * rot(0.12 * sin(faze + i), 0, rozevreni)
			kus.ram[prvni + i * 2 - 1] = kloub * cf(0, -2.1 * m, 0)
			kus.ram[prvni + i * 2] = kloub * cf(0, -4.2 * m, 0) * rot(0.16 * sin(faze - 1 + i), 0, -rozevreni * 1.5 - 0.1 * sin(faze - 0.8)) * cf(0, -2.1 * m, 0)
		end
	end
	return k
end

-- Utes s koraly a rasami, rasy se kyvou
local function utes(koren: CFrame, poradi: number, druh: number): Kus
	local k = novy("CoralReef", koren, poradi)
	local barva = if druh % 3 == 0 then KORAL elseif druh % 3 == 1 then ORANZ else RUZOVA
	dil(k, "Reef", cf(0, -0.6, 0), v(10, 3, 8), SKALA)
	dil(k, "Sand", cf(0.6, 1, 0.4), v(7.6, 0.5, 5.6), rgb(255, 226, 178))
	dil(k, "Coral", cf(-2.2, 3.6, 0), v(1.7, 5.4, 1.7), barva)
	dil(k, "Coral", cf(-0.4, 3.8, 0), v(2.6, 1.2, 1.2), barva)
	dil(k, "Coral", cf(0.8, 5.2, 0), v(1.2, 3, 1.2), barva)
	sviti(k, "Polyp", cf(-2.2, 6.6, 0), v(2.3, 0.6, 2.3), if druh % 2 == 0 then VODA else RUZOVA, if druh % 2 == 0 then 14 else nil)
	sviti(k, "Polyp", cf(0.8, 6.9, 0), v(1.7, 0.5, 1.7), VODA, nil)
	local prvni = #k.dily
	local paty = { v(3, 1.2, 1.4), v(3.8, 1.2, -1.2) }
	for i = 1, #paty do
		for j = 1, 3 do
			dil(k, "Kelp", cf(), v(1.1 - j * 0.15, 2.5, 0.4), if j % 2 == 0 then rgb(62, 196, 132) else rgb(34, 150, 120))
		end
	end
	k.hybat = function(kus, stred, t)
		for i = 1, prvni do kus.ram[i] = stred * kus.od[i] end
		for i, pata in paty do
			local kloub = stred * cf(pata)
			for j = 1, 3 do
				kloub *= rot(0.1 * sin(t * 1.4 - j * 0.8 + i), 0, 0.17 * sin(t * 1.1 - j * 0.9 + i * 2 + druh))
				kus.ram[prvni + (i - 1) * 3 + j] = kloub * cf(0, 1.25, 0)
				kloub *= cf(0, 2.4, 0)
			end
		end
	end
	return k
end

-- Male bubliny stoupaji z vody po stranach trati. S plosinou Bubble si je nikdo nesplete: jsou nejvys 1,7 siroke.
local function bubliny(koren: CFrame, poradi: number, delka: number, pocet: number): Kus
	local k = novy("Bubbles", koren, poradi, true)
	local nahoda = Random.new(poradi * 13 + 5)
	type Bublina = { misto: Vector3, vyska: number, tempo: number, faze: number }
	local b: { Bublina } = {}
	for i = 1, pocet do
		local strana = if i % 2 == 0 then -1 else 1
		b[i] = {
			misto = v(nahoda:NextNumber(-delka / 2, delka / 2), 0, strana * nahoda:NextNumber(8, 16)),
			vyska = nahoda:NextNumber(9, 22), tempo = nahoda:NextNumber(0.09, 0.18), faze = nahoda:NextNumber(),
		}
		koule(k, "FoamBubble", cf(b[i].misto), nahoda:NextNumber(0.6, 1.7), if i % 3 == 0 then KOST else VODA, 0.45)
	end
	k.hybat = function(kus, stred, t)
		for i, x in b do
			local u = (t * x.tempo + x.faze) % 1
			kus.ram[i] = stred * cf(x.misto + v(0.8 * sin(t * 1.6 + i), -1 + u * x.vyska, 0.8 * cos(t * 1.3 + i)))
		end
	end
	return k
end

-- Hejno letajicich ryb skace obloukem podel trati a zase mizi pod hladinou
local function letajiciRyby(koren: CFrame, poradi: number, od: Vector3, kam: Vector3): Kus
	local k = novy("FlyingFish", koren, poradi, true)
	local POCET, DILU = 5, 4
	local telo = { cf(0, 0, 0), cf(0, 0, 1.5), cf(-1, 0.3, 0) * rot(0, 0, -0.4), cf(1, 0.3, 0) * rot(0, 0, 0.4) }
	for i = 1, POCET do
		local barva = if i % 2 == 0 then VODA else rgb(120, 140, 255)
		dil(k, "Fish", telo[1], v(0.9, 1, 2.2), barva)
		dil(k, "FishTail", telo[2], v(0.3, 1.2, 0.9), RUZOVA)
		dil(k, "FishFin", telo[3], v(1.6, 0.15, 0.9), KOST)
		dil(k, "FishFin", telo[4], v(1.6, 0.15, 0.9), KOST)
	end
	local smer = kam - od
	k.hybat = function(kus, stred, t)
		for i = 1, POCET do
			local u = (t * 0.16 - i * 0.035) % 1
			-- Tri skoky za cestu, zbytek cyklu je hejno pod vodou
			local w = math.clamp(u / 0.6, 0, 1)
			local skok = w * 3 % 1
			local y = if u < 0.6 then 5.5 * 4 * skok * (1 - skok) - 1 else -8
			local sklon = if u < 0.6 then 0.9 * (1 - 2 * skok) else 0
			local misto = od + smer * w + v(0, y, (i % 3 - 1) * 2.2)
			local ryba = stred * CFrame.lookAt(misto, misto + smer) * rot(sklon, 0, 0.2 * sin(t * 14 + i))
			for j, d in telo do kus.ram[(i - 1) * DILU + j] = ryba * d end
		end
	end
	return k
end

-- Koralova brana za truhlou
local function koralovaBrana(koren: CFrame, poradi: number): Kus
	local k = novy("CoralGate", koren, poradi)
	for _, s in { -1, 1 } do
		dil(k, "Reef", cf(s * 13, 0, 0), v(9, 4, 9), SKALA)
		dil(k, "Tower", cf(s * 13, 8, 0), v(4.4, 13, 4.4), KORAL)
		dil(k, "Tower", cf(s * 11.6, 17, 0) * rot(0, 0, s * 0.35), v(3.6, 8, 3.6), KORAL)
		dil(k, "Branch", cf(s * 16.4, 11, 0), v(4.4, 1.6, 1.6), ORANZ)
		dil(k, "Branch", cf(s * 18, 13.4, 0), v(1.5, 4.4, 1.5), ORANZ)
		sviti(k, "Polyp", cf(s * 18, 15.9, 0), v(2.4, 0.6, 2.4), VODA, 16)
	end
	dil(k, "Lintel", cf(0, 21.6, 0), v(21, 3, 3.4), ORANZ)
	local perly = #k.dily
	for i = -2, 2 do
		koule(k, "Pearl", cf(i * 4, 18.6 - math.abs(i) * 0.6, -0.4), if i == 0 then 2.8 else 1.7, KOST, 0)
	end
	k.hybat = function(kus, stred, t)
		for i, od in kus.od do
			kus.ram[i] = stred * (if i > perly then od * cf(0, 0.45 * sin(t * 1.6 + i), 0.3 * sin(t + i)) else od)
		end
	end
	return k
end

local function lagoon(c: Course.Course, s: Stavby)
	local function pridat(f: () -> Kus) table.insert(s, f) end
	for i, m in { v(-66, 17, 21), v(-106, 25, 27), v(-147, 21, 25), v(-200, 27, 30), v(-88, 19, -46), v(-160, 25, -47) } do
		pridat(function() return meduza(cf(m + v(0, SEA, 0)), 2 + i * 2, 0.9 + (i % 3) * 0.22, if i % 3 == 0 then VODA:Lerp(rgb(90, 110, 255), 0.5) elseif i % 3 == 1 then RUZOVA else FIALOVA) end)
	end
	for i, m in { v(-56, 0, 11), v(-88, 0, 14), v(-116, 0, 12), v(-150, 0, 12), v(-206, 0, 16), v(-68, 0, -40), v(-104, 0, -42), v(-142, 0, -40), v(-178, 0, -42) } do
		pridat(function() return utes(cf(m + v(0, SEA, 0)) * rot(0, i * 1.4, 0), 1 + i * 1.8 // 1, i) end)
	end
	pridat(function() return bubliny(cf(-85, SEA, -7), 5, 80, 14) end)
	pridat(function() return bubliny(cf(-165, SEA, -7), 12, 80, 14) end)
	pridat(function() return letajiciRyby(cf(0, SEA, 0), 8, v(-62, 0, 9), v(-150, 0, 18)) end)
	pridat(function() return koralovaBrana(cf(-229, SEA, -6) * rot(0, -pi / 2, 0), 18) end)
	-- Trpyt ve vzduchu nad celou lagunou
	for i, x in { -80, -130, -185 } do
		table.insert(s, function()
			local k = novy("LagoonGlitter", cf(x, SEA + 9, -7), 4 + i * 4, true)
			local _, e = castice(k, "GlitterSource", cf(), v(50, 16, 40))
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(VODA, RUZOVA)
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0) })
			e.Lifetime = NumberRange.new(3, 5)
			e.Speed = NumberRange.new(0.4, 1.2)
			e.SpreadAngle = Vector2.new(30, 30)
			e.LightEmission, e.LightInfluence = 0.8, 0
			e.Rate = 7
			return k
		end)
	end
end

-- 3) Kraken Climb ----------------------------------------------------------------------------------

local VELKE: { Clanek } = {}
for i, uhel in { 3, 5, 8, 10, 14, 20, 28, 36, 44 } do
	VELKE[i] = { sirka = 6.2 - i * 0.6, delka = 6.4 - i * 0.36, uhel = uhel }
end

-- Velke chapadlo se sviji. Jednou za cas se napriami a uderi do vody (Svet.uder rekne, kdy dopadlo).
Svet.UDER = 11 -- sekund mezi udery jednoho chapadla
Svet.DOPAD = 1.55 -- sekund od zacatku uderu do dopadu
local function velkeChapadlo(koren: CFrame, poradi: number, strana: number): Kus
	local k = novy("BigTentacle", koren, poradi)
	for i, c in VELKE do
		dil(k, "Curl", cf(), v(c.sirka, c.delka + 0.9, c.sirka), if i % 2 == 0 then CHAPADLO else CHAPADLO2)
	end
	for _, c in VELKE do
		dil(k, "Sucker", cf(), v(0.5, c.sirka * 0.54, c.sirka * 0.54), PRISAVKA)
	end
	local n = #VELKE
	local clanky: { CFrame } = {}
	-- Klidova poloha je potreba pro hloubku, ze ktere chapadlo vyjede
	local function rozlozit(kam: { CFrame }, pata: CFrame, t: number, vlna: number, ohyb: number, sklon: number)
		Svet.chapadlo(VELKE, pata * rot(strana * sklon, 0, 0), strana, t, vlna, ohyb, clanky)
		for i, stred in clanky do
			kam[i] = stred
			kam[n + i] = stred * Svet.prisavka(VELKE[i], strana)
		end
	end
	rozlozit(k.od, CFrame.identity, 0, 0, 1, 0)
	k.hloubka = 46
	k.hybat = function(kus, stred, t)
		local u = Svet.uder(poradi, t)
		local ohyb, vlna, sklon = 1, 0.09, 0
		if u < 0.9 then -- naprah: narovna se a zakloni
			local a = u / 0.9
			a = a * a * (3 - 2 * a)
			ohyb, vlna, sklon = 1 - 0.7 * a, 0.09 - 0.07 * a, -0.25 * a
		elseif u < Svet.DOPAD then -- uder celou delkou
			local a = (u - 0.9) / (Svet.DOPAD - 0.9)
			ohyb, vlna, sklon = 0.3 + 0.08 * a, 0.02, -0.25 + 1.5 * a * a
		elseif u < 4 then -- zpatky do klidu
			local a = (u - Svet.DOPAD) / (4 - Svet.DOPAD)
			a = a * a * (3 - 2 * a)
			ohyb, vlna, sklon = 0.38 + 0.62 * a, 0.02 + 0.07 * a, 1.25 * (1 - a)
		end
		rozlozit(kus.ram, stred, t + poradi * 1.9, vlna, ohyb, sklon)
	end
	return k
end

-- Kolik sekund ubehlo od zacatku posledniho uderu chapadla s timto poradim
function Svet.uder(poradi: number, t: number): number
	return (t + poradi * 2.35) % Svet.UDER
end

-- Kam spicka chapadla dopadne
function Svet.mistoDopadu(k: Kus): Vector3
	local p = k.ram[#VELKE].Position
	return v(p.X, SEA, p.Z)
end

local function vir(koren: CFrame, poradi: number, polomer: number, pocet: number, tempo: number): Kus
	local k = novy("Whirlpool", koren, poradi)
	for i = 1, pocet do
		dil(k, "Foam", cf(), v(1.5, 0.3, polomer * 4.4 / pocet), if i % 2 == 0 then PENA else rgb(176, 160, 226), 0.25)
	end
	k.hybat = function(kus, stred, t)
		for i = 1, pocet do
			local a = i * 2 * pi / pocet + t * tempo % (2 * pi)
			kus.ram[i] = stred * rot(0, -a, 0) * cf(polomer + 1.4 * sin(i * 2.4 + t * 0.8), 0.12 + 0.12 * sin(t * 2 + i), 0) * rot(0, 0.18 * math.sign(tempo), 0)
		end
	end
	return k
end

local function mraky(koren: CFrame, poradi: number): Kus
	local k = novy("StormClouds", koren, poradi, true)
	local nahoda = Random.new(77)
	type Mrak = { uhel: number, polomer: number, vyska: number }
	local m: { Mrak } = {}
	for i = 1, 14 do
		m[i] = { uhel = i * 2 * pi / 7 + (if i > 7 then 0.4 else 0), polomer = if i > 7 then 15 else 33, vyska = nahoda:NextNumber(-3, 4) + (if i > 7 then 5 else 0) }
		dil(k, "Cloud", cf(), v(nahoda:NextNumber(20, 30), nahoda:NextNumber(5, 8), nahoda:NextNumber(14, 20)), if i % 3 == 0 then rgb(92, 84, 128) elseif i % 3 == 1 then rgb(66, 62, 98) else rgb(78, 72, 112), 0.04)
	end
	k.hybat = function(kus, stred, t)
		for i, x in m do
			kus.ram[i] = stred * rot(0, -x.uhel - t * 0.025 % (2 * pi), 0) * cf(x.polomer, x.vyska + 0.8 * sin(t * 0.4 + i), 0) * rot(0, pi / 2, 0)
		end
	end
	return k
end

local function skalniZuby(koren: CFrame, poradi: number, vyska: number): Kus
	local k = novy("StormRock", koren, poradi)
	dil(k, "Rock", cf(0, vyska / 2 - 2, 0) * rot(0.08, 0.3, -0.1), v(5, vyska + 4, 4.6), rgb(70, 62, 96))
	dil(k, "Rock", cf(3.4, vyska / 3 - 2, 1) * rot(-0.06, 0.8, 0.16), v(3.8, vyska * 0.66 + 4, 3.6), rgb(88, 78, 118))
	dil(k, "Surf", cf(1.4, 0, 0.4), v(11, 0.4, 9), PENA, 0.35)
	return k
end

local function kraken(c: Course.Course, s: Stavby)
	local function pridat(f: () -> Kus) table.insert(s, f) end
	local stezen = cf(Course.MAST)
	local function kolem(stupne: number, polomer: number): CFrame
		return stezen * rot(0, -rad(stupne), 0) * cf(polomer, 0, 0)
	end
	-- Chapadla nechavaji volnou stranu k molu (240 stupnu). Ohybaji se i uderi ven od vraku.
	for i, stupne in { 318, 12, 52, 98, 148 } do
		local strana = if i % 2 == 0 then 1 else -1
		pridat(function() return velkeChapadlo(kolem(stupne, 41) * rot(0, strana * pi / 2 + 0.5, 0) * cf(0, -1.5, 0), 3 + i * 2, strana) end)
	end
	pridat(function() return vir(stezen, 5, 14.5, 12, 0.5) end)
	pridat(function() return vir(stezen, 7, 32, 16, -0.22) end)
	pridat(function() return mraky(stezen * cf(0, 98, 0), 12) end)
	for i, m in { { 340, 52, 13 }, { 34, 54, 17 }, { 76, 50, 11 }, { 124, 53, 15 }, { 172, 46, 10 } } do
		pridat(function() return skalniZuby(kolem(m[1], m[2]) * rot(0, i * 1.3, 0), 2 + i * 3, m[3]) end)
	end
	for i, m in { { 345, 38 }, { 30, 39 }, { 74, 38 }, { 121, 39 }, { 168, 38 }, { 192, 40 } } do
		pridat(function() return plovouci(kolem(m[1], m[2]) * rot(0, i, 0), 4 + i * 2, i % 2 == 0) end)
	end
	mlha(s, 64, 122, 70, 14, 8, rgb(196, 176, 232))
	mlha(s, 106, 84, 14, 66, 10, rgb(196, 176, 232))
end

local STAVBY: { [string]: (Course.Course, Stavby) -> () } = { blackwake = blackwake, lagoon = lagoon, kraken = kraken }

-- Seznam funkci, z nichz kazda postavi jeden kus. Volajici je pousti po castech, at se snimek nezasekne.
function Svet.stavby(c: Course.Course): Stavby
	local seznam: Stavby = {}
	obriVejce(c, seznam)
	local f = STAVBY[c.id]
	if f then f(c, seznam) end
	return seznam
end

-- Pohyb se poprve spocita uz pri stavbe: z nej se pozna, jak vysoko kus saha a jak hluboko se ma schovat
function Svet.dokoncit(k: Kus)
	local hybat = k.hybat
	if hybat then hybat(k, k.koren, 0) end
	local vrch = SEA
	for i, p in k.dily do
		local c, s = k.ram[i], p.Size / 2
		vrch = math.max(vrch, c.Position.Y + math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z)
	end
	k.hloubka = math.max(k.hloubka, vrch - SEA + 2)
end

return Svet
