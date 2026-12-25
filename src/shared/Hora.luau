--!strict
-- Hora s jeskyni na konci Farmlandu (napad autora 24. 12.: "myslel jsem, ze by Farmland byl spis nejaka hora,
-- ze by tam byla jeskyne a celkove takovy biom a nejaka budova po odemknuti mista").
-- 24. 12. se prestehovala do ostrova (autor: "dal bych ji vic do ostrova a prizpusobil bych tomu i teren"):
-- vchod je na horni terase celem k ceste, predhuri stoupa po kamennych stupnich z travy a zada padaji do more.
-- Pudorys, na kterem se nestavi, je v Obrys.HORA (paty) a skala z nej nikde nevylezne.
--
-- Vlastni souradnice hory (Hora.ram): pocatek = Obrys.HORA, ve vysce horni terasy.
--   +Z do hory (ven od ostrova), Y = 0 podlaha jeskyne. Treti rada parcel je na Y = -4, druha na -8,
--   hladina more na -10, plaz na -9.
--   Cisla x v tomhle souboru: + k mostu, - ke clunu. Na strane +X ostrova je ram zrcadleny, prevadi je STRANA.
-- Telo je z vrstev (VRSTVY). Kazda je pudorys z nekolika elips slozeny z pruhu Studs.obrys, jeskyne je
-- v nich vynechana, takze zadny dil nevisi pres pruchod. Co patri jen majiteli (zavora, tezebni vez, vozik,
-- krystalove zily a oltar), stavi Systems/Dul a Systems/Zily. Pravidla tezby jsou v Shared.Dul.
local Obrys = require(script.Parent.Obrys)
local Studs = require(script.Parent.Studs)

local Hora = {}
local rgb = Color3.fromRGB

local STRANA = -Obrys.HORA.smer -- -1 = hora je na strane +X ostrova
Hora.STRANA = STRANA
Hora.UHEL = 90 * Obrys.HORA.smer -- stupne jako v Obrysu: 0 = +Z (rozcesti), 90 = +X
Hora.JMENO = "Mountain"
Hora.PUL_VCHODU = 4.5 -- pul sirky vchodu mezi tramy
Hora.VYSKA_VCHODU = 10.4 -- a jeho vyska pod prekladem

local PODLAHA = -0.08 -- skala lezi tesne pod travou terasy, at se plochy neprekryvaji ve stejne vysce
local DNO = -27
local HLADINA = -10

local KAMEN = { rgb(104, 100, 108), rgb(130, 124, 126), rgb(152, 146, 142), rgb(176, 170, 164) }
local SNIH, SNIH_STIN = rgb(244, 249, 255), rgb(214, 228, 242)
local TRAVA, STERK = rgb(88, 176, 72), rgb(158, 150, 134)
local MECH, MECH_SVETLY = rgb(92, 158, 74), rgb(122, 188, 92)
local DREVO, DREVO_SVETLE, DREVO_TMAVE = rgb(130, 88, 56), rgb(176, 126, 80), rgb(92, 60, 42)
local KOV = rgb(78, 84, 96)
local JEHLICI, JEHLICI_SVETLE = rgb(44, 120, 70), rgb(74, 150, 84)
local VODA, PENA = rgb(92, 190, 240), rgb(232, 248, 255)
local FIALOVA, TYRKYS, RUZOVA = rgb(176, 112, 255), rgb(84, 226, 240), rgb(255, 128, 214)
local ZARE = rgb(255, 214, 150)
Hora.KRYSTALY = { FIALOVA, TYRKYS, RUZOVA }

-- Mistni souradnice hory na ostrove. povrch = stred travy domovskeho ostrova.
local TERASA = Obrys.TERASY[#Obrys.TERASY].vyska
local RAM = CFrame.new(Obrys.HORA.x, TERASA, Obrys.HORA.z) * CFrame.Angles(0, math.rad(Hora.UHEL), 0)
function Hora.ram(povrch: CFrame): CFrame
	return povrch * RAM
end

-- Kde stoji hrac pred vchodem, celem k nemu
function Hora.predVchodem(povrch: CFrame): CFrame
	return Hora.ram(povrch) * CFrame.new(0, 3.5, -5) * CFrame.Angles(0, math.pi, 0)
end

-- Vozik s vytezenym zlatem: stred korby na koleji v jeskyni
Hora.VOZIK = CFrame.new(0, 2, 18)

-- x, z = stred elipsy, a, b = poloosy
type Elipsa = { x: number, z: number, a: number, b: number }
type Vrstva = { od: number, po: number, barva: Color3, elipsy: { Elipsa }, celo: boolean? }

-- Hlavni vrchol se nahoru zuzuje. Smerem ke clunu ma druhy, nizsi vrchol, mezi nimi pada vodopad do tunky
-- na treti rade parcel. Na opacne strane, k mostu, je jen nizky hreben.
-- celo = vrstva ma i rovnou stenu se vchodem (CELO)
local VRSTVY: { Vrstva } = {
	{ od = DNO, po = -6, barva = KAMEN[1], elipsy = { { x = -11, z = 23, a = 27, b = 22 }, { x = 9, z = 9, a = 10.5, b = 8 }, { x = -26, z = 27, a = 12, b = 13 } } },
	{ od = -6, po = PODLAHA, barva = KAMEN[2], elipsy = { { x = -11, z = 23, a = 26, b = 21 }, { x = 9, z = 9, a = 10, b = 7.5 }, { x = -26, z = 27, a = 11.5, b = 12 } } },
	{ od = PODLAHA, po = 6, barva = KAMEN[1], celo = true, elipsy = { { x = -11, z = 23, a = 24.5, b = 19.5 }, { x = 9, z = 9, a = 9, b = 7 }, { x = -26, z = 27, a = 11, b = 11.5 } } },
	{ od = 6, po = 12, barva = KAMEN[2], celo = true, elipsy = { { x = -11, z = 23, a = 23, b = 18.5 }, { x = 9, z = 9, a = 6.5, b = 5.5 }, { x = -26.5, z = 27, a = 10, b = 10.5 } } },
	{ od = 12, po = 17, barva = KAMEN[3], celo = true, elipsy = { { x = -11, z = 23, a = 20.5, b = 15.5 }, { x = -26.5, z = 27.5, a = 8.5, b = 9 } } },
	{ od = 17, po = 22, barva = KAMEN[2], elipsy = { { x = -11, z = 23.5, a = 17.5, b = 13.5 }, { x = -27.5, z = 28, a = 7, b = 7.5 } } },
	{ od = 22, po = 27, barva = KAMEN[3], elipsy = { { x = -11.5, z = 24, a = 14.5, b = 11.5 }, { x = -28, z = 28, a = 5, b = 5.5 } } },
	{ od = 27, po = 32, barva = KAMEN[4], elipsy = { { x = -12, z = 24, a = 11.5, b = 9.5 } } },
	{ od = 32, po = 36, barva = SNIH_STIN, elipsy = { { x = -12.5, z = 24, a = 9, b = 7.5 } } },
	{ od = 36, po = 40, barva = SNIH, elipsy = { { x = -13, z = 24.5, a = 6.4, b = 5.4 } } },
	{ od = 40, po = 43, barva = SNIH, elipsy = { { x = -13.5, z = 24.5, a = 3.6, b = 3.2 } } },
}

-- Rovna stena se vchodem
local CELO = { x = Obrys.HORA.celo, od = 2, po = 14 }
-- Tunka pod vodopadem: lezi uvnitr paty (Obrys.HORA.paty), stupne predhuri ji vynechaji
local TUNKA = { x = -26, z = 3.9, sirka = 8, hloubka = 4 }
-- Sal jeskyne: stred a poloosy
local SAL = { x = -12, z = 22, a = 17, b = 11 }

-- Misto hory (x, z) v mistnich souradnicich ostrova
local function naOstrove(x: number, z: number): (number, number)
	return Obrys.HORA.x + z * Obrys.HORA.smer, Obrys.HORA.z + x
end

-- Vyska zeme ostrova pod mistem hory (0 = horni terasa, -4 treti rada, -8 druha rada a plaz)
local function zem(x: number, z: number): number
	local ox, oz = naOstrove(x, z)
	return Obrys.vyska(1, ox, oz) - TERASA
end
Hora.zem = zem

-- Je misto uvnitr jeskyne? Chodba siroka 12 (tri pruhy), za ni sal s nizsim okrajem a vyssim stredem.
local function vJeskyni(vrstva: Vrstva, x: number, z: number): boolean
	if vrstva.od < PODLAHA or vrstva.od >= 17 then
		return false
	end
	if vrstva.od >= 12 then
		return ((x - SAL.x) / 12) ^ 2 + ((z - SAL.z) / 7.5) ^ 2 < 1
	end
	if math.abs(x) < 6 and z < 20 then
		return true
	end
	return ((x - SAL.x) / SAL.a) ^ 2 + ((z - SAL.z) / SAL.b) ^ 2 < 1
end

-- Lezi misto ve skale vrstvy? Okraj je zvlneny, u kazde vrstvy jinak: vznikaji rimsy.
local function veSkale(i: number, x: number, z: number): boolean
	local v = VRSTVY[i]
	-- Vrstva cela pod zemi terasy se nestavi. Pruh skaly je siroky 4, proto se pta i o kousek niz ke clunu.
	if v.po <= math.min(zem(x, z), zem(x - 3, z)) then
		return false
	end
	local ox, oz = naOstrove(x, z)
	if not Obrys.vHore(ox, oz, 0) then
		return false -- skala nikdy neleze na misto, kde se smi stavet
	end
	if v.celo and math.abs(x) < CELO.x and z < CELO.po then
		return z >= CELO.od and not vJeskyni(v, x, z)
	end
	for k, e in v.elipsy do
		local dx, dz = (x - e.x) / e.a, (z - e.z) / e.b
		local uhel = math.atan2(dx, dz)
		local vlna = 1 + 0.06 * math.sin(3 * uhel + i * 1.7 + k) + 0.05 * math.sin(5 * uhel - i * 2.3)
		if dx * dx + dz * dz < vlna * vlna then
			return not vJeskyni(v, x, z)
		end
	end
	return false
end

-- Predni okraj vrstvy ve sloupci x (kde zacina skala pri pohledu z ostrova), nil = vrstva tam neni
local function predek(i: number, x: number): number?
	for z = -6, 40 do
		if veSkale(i, x, z + 0.5) then
			return z
		end
	end
	return nil
end

local function jenNaPohled(p: BasePart): BasePart
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- Kvadr: x, z = stred, y0 a y1 = spodek a vrch. koliduje = da se na nem stat.
local function kvadr(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3, koliduje: boolean?): Part
	local p = Studs.dil(rodic, jmeno, m * CFrame.new(x * STRANA, (y0 + y1) / 2, z), Vector3.new(sx, y1 - y0, sz), barva)
	if not koliduje then
		jenNaPohled(p)
		p.CastShadow = sx * sz >= 4
	end
	return p
end

local function zarit(p: BasePart, barva: Color3, dosah: number, jas: number)
	local svetlo = Instance.new("PointLight")
	svetlo.Color = barva
	svetlo.Range = dosah
	svetlo.Brightness = jas
	svetlo.Shadows = false
	svetlo.Parent = p
end

-- Trs krystalu: jeden vysoky sviti (Neon), dva mensi kolem jsou z plastu, at neni jeskyne prepalena
function Hora.krystaly(rodic: Instance, m: CFrame, x: number, y: number, z: number, vyska: number, barva: Color3, natoceni: number): Part
	local kde = m * CFrame.new(x * STRANA, y - 0.3, z) * CFrame.Angles(0, natoceni * STRANA, 0)
	local hlavni = Studs.dil(rodic, "MineCrystal", kde * CFrame.Angles(0.12, 0, -0.1) * CFrame.new(0, vyska / 2, 0), Vector3.new(vyska * 0.26, vyska, vyska * 0.26), barva)
	hlavni.Material = Enum.Material.Neon
	hlavni.CastShadow = false
	jenNaPohled(hlavni)
	for i, s in { -1, 1 } do
		local h = vyska * (0.7 - i * 0.12)
		local p = Studs.dil(rodic, "MineCrystal", kde * CFrame.new(s * vyska * 0.24, 0, i * 0.3 - 0.4) * CFrame.Angles(0.1 * s, 0.5, -0.34 * s) * CFrame.new(0, h / 2, 0), Vector3.new(vyska * 0.2, h, vyska * 0.2), barva:Lerp(Color3.new(1, 1, 1), 0.25))
		p.CastShadow = false
		jenNaPohled(p)
	end
	return hlavni
end
local krystaly = Hora.krystaly

local function borovice(rodic: Instance, m: CFrame, x: number, y: number, z: number, s: number)
	kvadr(rodic, "PineTrunk", m, x, z, y - 0.2, y + 2 * s, 1.2 * s, 1.2 * s, DREVO_TMAVE)
	kvadr(rodic, "Pine", m, x, z, y + 1.6 * s, y + 3.8 * s, 4.4 * s, 4.4 * s, JEHLICI)
	kvadr(rodic, "Pine", m, x, z, y + 3.8 * s, y + 5.8 * s, 3 * s, 3 * s, JEHLICI_SVETLE)
	kvadr(rodic, "Pine", m, x, z, y + 5.8 * s, y + 7.4 * s, 1.5 * s, 1.5 * s, SNIH)
end

-- Text na desce (pevna cedule, zadny Billboard)
function Hora.napis(deska: BasePart, strana: Enum.NormalId, text: string, barva: Color3)
	local plocha = Instance.new("SurfaceGui")
	plocha.Face = strana
	plocha.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	plocha.PixelsPerStud = 40
	plocha.LightInfluence = 0.3
	plocha.MaxDistance = 140
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
	t.TextScaled = true
	t.TextColor3 = barva
	t.Text = text
	t.Parent = plocha
	plocha.Parent = deska
end

local function telo(model: Model, m: CFrame)
	-- Pruhy jsou siroke 4 a zacinaji na x = 2, at ma chodba tri cele pruhy (od -6 do 6)
	local mriz = m * CFrame.new(2, 0, 0)
	for i, v in VRSTVY do
		Studs.obrys(model, "Rock", mriz, function(mx: number, z: number): boolean
			local x = (mx + 2) * STRANA
			return veSkale(i, x, z)
		end, 48, v.od, v.po, v.barva)
	end
	-- Mech na dvou rimsach: kde nad vrstvou uz dalsi neni
	for i, barva in { [4] = MECH, [6] = MECH_SVETLY } do
		local vrch = VRSTVY[i].po
		for _, p in Studs.obrys(model, "MountainMoss", mriz, function(mx: number, z: number): boolean
			local x = (mx + 2) * STRANA
			return veSkale(i, x, z) and not veSkale(i + 1, x, z) and not veSkale(i + 1, x, z - 1)
		end, 48, vrch - 0.3, vrch + 0.3, barva):GetChildren() do
			jenNaPohled(p :: BasePart)
		end
	end
	-- Bila pena kolem paty hory na hladine (na ostrove a na plazi neni)
	for _, p in Studs.obrys(model, "MountainFoam", mriz, function(mx: number, z: number): boolean
		local x = (mx + 2) * STRANA
		local ox, oz = naOstrove(x, z)
		return z > 10 and not Obrys.uvnitr(1, ox, oz, -Obrys.PLAZ) and not veSkale(1, x, z)
			and (veSkale(1, x, z - 2) or veSkale(1, x - 2, z - 1) or veSkale(1, x + 2, z - 1))
	end, 48, HLADINA - 0.3, HLADINA + 0.2, PENA):GetChildren() do
		jenNaPohled(p :: BasePart).CastShadow = false
	end
	-- Kamenna podlaha: v jeskyni nesmi byt videt trava terasy
	Studs.obrys(model, "MineFloor", mriz, function(mx: number, z: number): boolean
		return z > 2 and vJeskyni(VRSTVY[3], (mx + 2) * STRANA, z)
	end, 48, -0.6, 0.06, rgb(96, 90, 104))
end

-- Predhuri: z travy vedou ke skale dva kamenne stupne a do nich zasahuji travnate jazyky, takze hora
-- z ostrova vyrusta a nestoji na nem jako kulisa. Kazda rada parcel lezi jinak vysoko, stupne se stavi pro kazdou zvlast.
local function predhuri(model: Model, m: CFrame)
	local mriz = m * CFrame.new(2, 0, 0)
	local STUPEN, VYSSI = 1.1, 2.4
	local function stupen(x: number, z: number, odstup: number): boolean
		local ox, oz = naOstrove(x, z)
		if not Obrys.uvnitr(1, ox, oz, 0) or not Obrys.vHore(ox, oz, odstup) or veSkale(3, x, z) then
			return false
		end
		if math.abs(x) < 8 and z < 4 or (math.abs(x) < CELO.x and z >= CELO.od) then
			return false -- zaprazi a chodba
		end
		return math.abs(x - TUNKA.x) > TUNKA.sirka / 2 + 1.5 or z > TUNKA.z + TUNKA.hloubka
	end
	for _, y in { 0, -4, -8 } do
		-- Spodek saha pod hranu nizsi terasy, at stupen na kraji nevisi
		Studs.obrys(model, "Foothill", mriz, function(mx: number, z: number): boolean
			local x = (mx + 2) * STRANA
			return zem(x, z) == y and stupen(x, z, 0) and not stupen(x, z, -2)
		end, 48, y - 4.2, y + STUPEN, STERK)
		Studs.obrys(model, "Foothill", mriz, function(mx: number, z: number): boolean
			local x = (mx + 2) * STRANA
			return zem(x, z) == y and stupen(x, z, -2)
		end, 48, y - 4.2, y + VYSSI, KAMEN[3])
		for _, p in Studs.obrys(model, "MountainMoss", mriz, function(mx: number, z: number): boolean
			local x = (mx + 2) * STRANA
			return zem(x, z) == y and stupen(x, z, 0) and not stupen(x, z, -2) and math.sin(x * 0.8) + math.sin(z * 1.1 + x * 0.3) > 0.1
		end, 48, y + STUPEN - 0.3, y + STUPEN + 0.15, TRAVA):GetChildren() do
			jenNaPohled(p :: BasePart).CastShadow = false
		end
	end
	-- Balvany, trsy travy a kere na stupnich: { x, z, velikost, druh }
	for i, b in { { -36.5, 15, 2.6, 1 }, { -33, 9.4, 1.8, 2 }, { -18.6, 2.6, 2.4, 1 }, { -14, 1.6, 1.6, 3 }, { -21.4, 2.8, 1.5, 2 }, { 12.4, 2, 2.2, 1 }, { 17, 4.4, 1.6, 2 }, { 19, 8, 1.8, 3 }, { -30.6, 5.6, 1.7, 3 } } do
		local x, z, s = b[1], b[2], b[3]
		local ox, oz = naOstrove(x, z)
		if not Obrys.uvnitr(1, ox, oz, 0) or not Obrys.vHore(ox, oz, 0.5) then
			continue
		end
		local y = zem(x, z)
		if b[4] == 1 then
			local kde = m * CFrame.new(x * STRANA, y + s * 0.45, z) * CFrame.Angles(0.06, i * 0.9, -0.05)
			Studs.dil(model, "Boulder", kde, Vector3.new(s * 1.25, s * 1.5, s), KAMEN[i % 2 + 2])
			jenNaPohled(Studs.dil(model, "BoulderMoss", kde * CFrame.new(0, s * 0.78, 0), Vector3.new(s, 0.3, s * 0.8), MECH)).CastShadow = false
		elseif b[4] == 2 then
			kvadr(model, "FootBush", m, x, z, y, y + STUPEN + s, s * 1.4, s * 1.3, rgb(70, 148, 60))
			kvadr(model, "FootBush", m, x + s * 0.6, z - 0.2, y, y + STUPEN + s * 0.55, s, s, rgb(104, 184, 80))
		else
			for k = -1, 1 do
				local steblo = jenNaPohled(Studs.dil(model, "FootGrass", m * CFrame.new(x * STRANA + k * 0.5, y + STUPEN + s * 0.35, z + math.abs(k) * 0.3) * CFrame.Angles(0, 0, k * -0.25), Vector3.new(0.35, s * 0.9, 0.35), if k == 0 then MECH_SVETLY else MECH))
				steblo.CastShadow = false
			end
		end
	end
end

-- Stezka ze sterku od cesty stredem ostrova ke vchodu. Lezi na trave jen jako dlazba: stavba ji smi zakryt.
function Hora.stezka(rodic: Instance, povrch: CFrame)
	local m = Hora.ram(povrch)
	local konec = -(math.abs(Obrys.HORA.x) - Obrys.SCHODY.pul - 1.6)
	local i = 0
	local z = -Obrys.HORA.zapraz + 0.6
	while z > konec do
		i += 1
		local posun = math.sin(i * 1.3) * 0.7
		local p = kvadr(rodic, "MinePath", m, posun, z, -0.2, 0.12, 4.6 + (i % 3) * 0.6, 2.7, if i % 2 == 0 then rgb(150, 132, 112) else rgb(168, 148, 124))
		p.CastShadow = false
		if i % 4 == 2 then
			local s = if i % 8 == 2 then 1 else -1
			kvadr(rodic, "MinePath", m, posun + s * 3.6, z + 0.6, -0.2, 0.45, 0.9, 0.8, KAMEN[3]).CastShadow = false
		end
		z -= 3
	end
end

-- Vodopad po schodech hory: v kazde vrstve svisly pruh na stene a tenka voda na rimse nad nim. Konci v tunce
-- na treti rade parcel. Miri k ceste, takze je videt z cele horni casti ostrova.
local VODOPAD = { x = TUNKA.x, sirka = 3.4, odVrstvy = 7 }
local function vodopad(model: Model, m: CFrame)
	local nad: number? = nil -- kde zacina vrstva o patro vys
	local dno = zem(VODOPAD.x, TUNKA.z)
	for i = VODOPAD.odVrstvy, 1, -1 do
		local v = VRSTVY[i]
		if v.po <= dno then
			break
		end
		-- Nejblizsi skala v cele sirce vodopadu
		local z = math.huge
		for _, dx in { -1.6, 0, 1.6 } do
			z = math.min(z, predek(i, VODOPAD.x + dx) or math.huge)
		end
		if z == math.huge then
			continue
		end
		local dole = math.max(v.od, dno + 0.4)
		local zad = nad or z + 4
		if zad > z then
			local voda = kvadr(model, "WaterTop", m, VODOPAD.x, (z + zad) / 2 - 0.3, v.po, v.po + 0.35, VODOPAD.sirka, zad - z + 0.6, VODA)
			voda.CastShadow = false
		end
		local pruh = kvadr(model, "Waterfall", m, VODOPAD.x, z - 0.3, dole, v.po + 0.35, VODOPAD.sirka, 0.6, if i % 2 == 0 then VODA else VODA:Lerp(PENA, 0.3))
		pruh.CastShadow = false
		nad = z
	end
	-- Tunka: hladina, kamenny lem a pena pod vodopadem
	local zadek = math.max((nad or 6) + 0.4, TUNKA.z + 1)
	local predekTunky = TUNKA.z - TUNKA.hloubka / 2
	kvadr(model, "PoolWater", m, TUNKA.x, (zadek + predekTunky) / 2, dno - 0.3, dno + 0.5, TUNKA.sirka - 1, zadek - predekTunky, VODA).CastShadow = false
	kvadr(model, "PoolFoam", m, TUNKA.x, zadek - 1.2, dno + 0.4, dno + 1.1, VODOPAD.sirka + 1.4, 1.8, PENA).CastShadow = false
	for i, k in { { 0, predekTunky, 4.2, 1 }, { -3, predekTunky + 0.3, 2.4, 1.3 }, { 3.1, predekTunky + 0.2, 2.6, 1.2 } } do
		kvadr(model, "PoolRim", m, TUNKA.x + k[1], k[2], dno - 0.3, dno + 0.7 + (i % 2) * 0.3, k[3], k[4], KAMEN[i % 2 + 3], true)
	end
	for _, s in { -1, 1 } do
		kvadr(model, "PoolRim", m, TUNKA.x + s * (TUNKA.sirka / 2 - 0.2), (zadek + predekTunky) / 2, dno - 0.3, dno + 1.1, 1.3, zadek - predekTunky + 0.6, KAMEN[3], true)
	end
end

-- Vchod: drevene tramy, prkno s napisem, lucerny, balvany a stezka od travy
local function vchod(model: Model, m: CFrame, napis: string)
	local pul, vyska = Hora.PUL_VCHODU, Hora.VYSKA_VCHODU
	for _, s in { -1, 1 } do
		kvadr(model, "MineBeam", m, s * (pul + 0.75), 1.7, PODLAHA, vyska + 1.6, 1.5, 2, DREVO, true)
		-- Lucerna visi na tramu, sviti obe
		kvadr(model, "MineHook", m, s * (pul + 0.75), 0.3, 8.3, 8.7, 0.4, 1.2, KOV)
		local sklo = kvadr(model, "Lamp", m, s * (pul + 0.75), -0.1, 6.9, 8.3, 1, 1, ZARE)
		sklo.Material = Enum.Material.Neon
		zarit(sklo, ZARE, 16, 0.9)
		-- Balvany drzi hrace na plosine a lemuji vchod
		kvadr(model, "Boulder", m, s * 8.4, 0.4, PODLAHA - 1, 4.2, 3, 3.4, KAMEN[3], true)
		kvadr(model, "BoulderMoss", m, s * 8.4, 0.4, 4.2, 4.6, 2.6, 3, MECH)
		kvadr(model, "Boulder", m, s * 6.1, -3.2, PODLAHA - 1, 1.7, 2, 2, KAMEN[2], true)
		krystaly(model, m, s * 6.2, 0, -1.2, 2.6, if s > 0 then TYRKYS else FIALOVA, s * 0.6)
	end
	kvadr(model, "MineBeam", m, 0, 1.6, vyska, vyska + 1.6, pul * 2 + 5, 2.2, DREVO_TMAVE, true)
	local prkno = kvadr(model, "MineSign", m, 0, 0.9, vyska + 1.8, vyska + 4.6, 10.4, 0.6, DREVO_SVETLE)
	Hora.napis(prkno, Enum.NormalId.Front, napis, rgb(62, 40, 30))
	-- Dvere vypadaji hloubeji s pricnou vyztuhou v chodbe
	for _, s in { -1, 1 } do
		kvadr(model, "MineBeam", m, s * 5.4, 9, PODLAHA, 11, 1.2, 1.4, DREVO, true)
	end
	kvadr(model, "MineBeam", m, 0, 9, 10.8, 12, 12, 1.6, DREVO_TMAVE, true)
	-- Zaprazi ze sterku, dal k ceste pokracuje Hora.stezka
	for i, z in { -3.8, -0.9, 2.3 } do
		kvadr(model, "MinePath", m, (i % 2) * 0.5 - 0.25, z, -0.1, 0.12, 6.4, 2.9, if i % 2 == 0 then rgb(150, 132, 112) else rgb(168, 148, 124))
	end
end

-- Uvnitr jeskyne: kolej s prazci, krystaly u sten a dve svetla
local function uvnitr(model: Model, m: CFrame)
	for _, s in { -1, 1 } do
		kvadr(model, "MineRail", m, s * 1.3, 12.6, 0.12, 0.42, 0.3, 17, KOV)
	end
	for i = 0, 5 do
		kvadr(model, "MineTie", m, 0, 5.2 + i * 3, -0.06, 0.16, 4, 1, DREVO_TMAVE)
	end
	kvadr(model, "MineStop", m, 0, 21.6, 0, 1.6, 3.6, 0.8, DREVO, true)
	-- Tri barevna svetla v salu, tezitelne zily jsou mimo ne (Shared.Jeskyne)
	zarit(krystaly(model, m, -13.5, 0, 31.2, 6.6, FIALOVA, -0.3), FIALOVA, 15, 2)
	zarit(krystaly(model, m, -25.6, 0, 27.6, 5, TYRKYS, -1.4), TYRKYS, 14, 1.8)
	zarit(krystaly(model, m, 0.6, 0, 28, 4.6, RUZOVA, 0.8), RUZOVA, 14, 1.6)
	krystaly(model, m, -15.4, 0, 12.8, 2.6, RUZOVA, -2.2)
	krystaly(model, m, -23.4, 0, 16, 3, FIALOVA, 0.7)
	-- Krapniky pod nizsim stropem salu
	for i, k in { { -22, 27, 3 }, { -18.5, 14.5, 2.2 }, { -5, 28.6, 2.6 }, { -26, 22, 1.8 }, { 2.6, 21.6, 2 } } do
		kvadr(model, "Stalactite", m, k[1], k[2], 12 - k[3] * 0.5, 12.1, 1.3, 1.3, KAMEN[2])
		kvadr(model, "Stalactite", m, k[1], k[2], 12 - k[3], 12 - k[3] * 0.5, 0.7, 0.7, KAMEN[i % 2 + 2])
	end
	-- Zlate zily ve skale chodby
	for _, z in { { -5.95, 5.4, 4.2 }, { 5.95, 7, 6.4 }, { 5.95, 15.8, 7.4 } } do
		local zila = kvadr(model, "GoldVein", m, z[1], z[2], z[3], z[3] + 0.9, 0.4, 1.8, rgb(255, 204, 84))
		zila.CastShadow = false
	end
end

-- Skaly a stromky na rimsach a kolem paty, vlajka na vrcholu
local function biom(model: Model, m: CFrame)
	for _, b in { { 13, 9, 0.9 }, { -31.5, 20.5, 1.1 }, { 7.4, 8.6, 0.9 }, { -35.5, 30, 0.8 } } do
		local vrch, x, z = -math.huge, b[1], b[2]
		for i, v in VRSTVY do
			if veSkale(i, x, z) then
				vrch = v.po
			end
		end
		if vrch > -7 then
			borovice(model, m, x, vrch, z, b[3])
		end
	end
	-- Balvany na plazi a v melcine za horou
	for _, b in { { -39, 37, 5, -5 }, { 15, 33, 4, -7.6 }, { 10, 38, 3, -8.4 } } do
		kvadr(model, "Boulder", m, b[1], b[2], DNO, b[4], b[3], b[3] - 1, KAMEN[2], true)
	end
	-- Krystaly na uboci, at je hora poznat i vecer
	for i, k in { { -6, 6, 3.4 }, { -33, 5, 3 }, { -15, 7, 2.8 } } do
		local z = predek(k[2], k[1])
		if z then
			krystaly(model, m, k[1], VRSTVY[k[2]].od, z - 0.6, k[3], Hora.KRYSTALY[i], i)
		end
	end
	local vrchol = VRSTVY[#VRSTVY]
	local e = vrchol.elipsy[1]
	kvadr(model, "PeakPole", m, e.x, e.z, vrchol.po, vrchol.po + 6, 0.5, 0.5, DREVO_TMAVE)
	kvadr(model, "PeakFlag", m, e.x + 1.7, e.z, vrchol.po + 3.8, vrchol.po + 5.8, 3, 0.2, rgb(232, 72, 72)).CastShadow = false
end

-- Pevna hora ostrova, stejna pro vsechny. napis = text nad vchodem.
function Hora.postavit(rodic: Instance, povrch: CFrame, napis: string): Model
	local m = Hora.ram(povrch)
	local model = Instance.new("Model")
	model.Name = Hora.JMENO
	telo(model, m)
	predhuri(model, m)
	vodopad(model, m)
	vchod(model, m, napis)
	uvnitr(model, m)
	biom(model, m)
	model.WorldPivot = m
	model.Parent = rodic
	return model
end

-- Zavora ve vchodu, dokud misto neni koupene: prkna, kameny a tabule. Klient ji po koupi rozhodi.
function Hora.zavora(rodic: Instance, povrch: CFrame, napis: string): Model
	local m = Hora.ram(povrch)
	local model = Instance.new("Model")
	model.Name = "Barricade"
	-- Neviditelna stena drzi vchod zavreny i mezi prkny
	local stena = kvadr(model, "Block", m, 0, 3.4, 0, Hora.VYSKA_VCHODU, Hora.PUL_VCHODU * 2, 1, DREVO, true)
	stena.Transparency = 1
	stena.CastShadow = false
	for i, p in { { 1.6, 0.05 }, { 4.1, -0.09 }, { 6.6, 0.07 }, { 9, -0.05 } } do
		local prkno = Studs.dil(model, "Plank", m * CFrame.new(0, p[1], 2.5 + (i % 2) * 0.2) * CFrame.Angles(0, 0, p[2]), Vector3.new(10.4, 1.3, 0.5), if i % 2 == 0 then DREVO_SVETLE else DREVO)
		jenNaPohled(prkno)
	end
	for i, k in { { -3.4, 2.6, 0.3 }, { 3, 3, -0.4 }, { -0.4, 2, 0.7 }, { 1.2, 1.6, 0.2 } } do
		local s = k[2]
		local kamen = Studs.dil(model, "Rubble", m * CFrame.new(k[1], s * 0.4, 1.2 - (i % 2) * 0.7) * CFrame.Angles(0, k[3], 0.08), Vector3.new(s * 1.2, s * 0.9, s), KAMEN[i])
		jenNaPohled(kamen)
	end
	local tabule = Studs.dil(model, "Notice", m * CFrame.new(0, 5.4, 1.9) * CFrame.Angles(0, 0, -0.03), Vector3.new(7.6, 3, 0.4), rgb(244, 226, 184))
	jenNaPohled(tabule)
	Hora.napis(tabule, Enum.NormalId.Front, napis, rgb(120, 44, 36))
	model.WorldPivot = m
	model.Parent = rodic
	return model
end

-- Tezebni dum v jeskyni: bouda s drapakem a vozik na koleji. Kola a kladivo toci klient (Controllers/Dul)
-- podle jmen Gear, Hammer a HeadWheel; ruda ve voziku ma jmena Ore_1 az Ore_<zasoba>.
function Hora.stroj(rodic: Instance, povrch: CFrame, zasoba: number): Model
	local m = Hora.ram(povrch)
	local model = Instance.new("Model")
	model.Name = "Works"
	-- Bouda u zadni steny salu, otevrena ke koleji
	local bx, bz = -11.4, 23.6
	kvadr(model, "HutFloor", m, bx, bz, -0.05, 0.5, 9, 7, DREVO_TMAVE, true)
	for _, s in { -1, 1 } do
		for _, k in { -1, 1 } do
			kvadr(model, "HutPost", m, bx + s * 4, bz + k * 3, 0.5, 7.4, 0.9, 0.9, DREVO, true)
		end
	end
	kvadr(model, "HutWall", m, bx, bz + 3, 0.5, 5.6, 7.2, 0.5, DREVO_SVETLE, true)
	kvadr(model, "HutWall", m, bx - 4, bz, 0.5, 3.4, 0.5, 5.2, DREVO_SVETLE, true)
	kvadr(model, "HutRoof", m, bx, bz, 7.4, 8.2, 10.4, 8.4, rgb(196, 84, 66), true)
	kvadr(model, "HutRoof", m, bx, bz, 8.2, 9.2, 7.6, 5.8, rgb(214, 104, 80), true)
	kvadr(model, "HutRoof", m, bx, bz, 9.2, 10, 4.6, 3.2, rgb(228, 124, 92), true)
	-- Kladivo busi do krystalu, kolo ho pohani, zlab vede k voziku
	kvadr(model, "Anvil", m, bx - 0.6, bz + 0.4, 0.5, 1.7, 2.6, 2.2, KOV, true)
	krystaly(model, m, bx - 0.6, 1.7, bz + 0.4, 1.8, TYRKYS, 0.4)
	local kladivo = kvadr(model, "Hammer", m, bx - 0.6, bz + 0.4, 4.6, 6, 1.9, 1.9, rgb(96, 104, 120))
	kladivo:SetAttribute("Doma", kladivo.CFrame)
	for i = 0, 1 do
		local kolo = Studs.dil(model, "Gear", m * CFrame.new((bx + 2.6) * STRANA, 4.6, bz - 3.1) * CFrame.Angles(0, 0, i * math.pi / 4), Vector3.new(2.7, 2.7, 0.5 + i * 0.1), rgb(222, 172, 78))
		kolo:SetAttribute("Doma", kolo.CFrame)
		jenNaPohled(kolo)
	end
	local zlab = Studs.dil(model, "Chute", m * CFrame.new(-4.4 * STRANA, 3.5, 20) * CFrame.Angles(0, -0.32 * STRANA, -0.28 * STRANA), Vector3.new(6.4, 0.4, 2), KOV)
	jenNaPohled(zlab)

	-- Vozik
	local v = m * Hora.VOZIK
	kvadr(model, "CartBody", v, 0, 0, -1.1, -0.6, 3, 4, KOV, true)
	for _, s in { -1, 1 } do
		kvadr(model, "CartBody", v, s * 1.5, 0, -0.9, 1.2, 0.4, 4.4, rgb(118, 82, 60), true)
		kvadr(model, "CartBody", v, 0, s * 2, -0.9, 1.2, 2.6, 0.4, rgb(140, 98, 70), true)
		for _, k in { -1, 1 } do
			kvadr(model, "CartWheel", v, s * 1.4, k * 1.2, -1.6, -0.6, 0.4, 1, KOV)
		end
	end
	for i = 1, zasoba do
		local ruda = kvadr(model, "Ore_" .. i, v, 0, 0, -0.6 + (i - 1) * 0.6, i * 0.6, 2.5 - math.max(0, i - 3) * 0.7, 3.5 - math.max(0, i - 3) * 1.1, if i % 2 == 0 then rgb(120, 232, 246) else rgb(58, 186, 226))
		ruda.CastShadow = false
	end

	-- Tezni vez nad vchodem: je videt pres cely ostrov, ze dul bezi
	local vrch = 17
	for _, s in { -1, 1 } do
		local noha = Studs.dil(model, "HeadLeg", m * CFrame.new(s * 2.6, vrch + 4, 7) * CFrame.Angles(0, 0, s * 0.2), Vector3.new(1, 8.6, 1), DREVO)
		jenNaPohled(noha)
	end
	kvadr(model, "HeadBeam", m, 0, 7, vrch + 7.8, vrch + 8.8, 5, 1.2, DREVO_TMAVE)
	for i = 0, 1 do
		local kolo = Studs.dil(model, "HeadWheel", m * CFrame.new(0, vrch + 5.6, 5.9) * CFrame.Angles(0, 0, i * math.pi / 4), Vector3.new(4, 4, 0.5 + i * 0.1), if i == 0 then rgb(222, 172, 78) else rgb(196, 146, 60))
		kolo:SetAttribute("Doma", kolo.CFrame)
		jenNaPohled(kolo)
	end
	kvadr(model, "HeadRoof", m, 0, 6.6, vrch + 8.8, vrch + 9.6, 7, 4.6, rgb(196, 84, 66))
	kvadr(model, "HeadRoof", m, 0, 6.6, vrch + 9.6, vrch + 10.3, 4.6, 2.6, rgb(214, 104, 80))
	model.WorldPivot = m
	model.Parent = rodic
	return model
end

return Hora
