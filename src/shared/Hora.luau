--!strict
-- Hora s jeskyni na konci Farmlandu (napad autora 24. 12.: "myslel jsem, ze by Farmland byl spis nejaka hora,
-- ze by tam byla jeskyne a celkove takovy biom a nejaka budova po odemknuti mista").
-- Stoji na plazi a v mori ZA okrajem travy vzadu, vzdy naproti vezi (ta stoji vpredu u clunu a horu by zakryla).
-- Na trave se tim nemeni zadna vyska ani misto ke stavbe (Obrys.vyska, Stavby.lze), do pruhu u brehu zasahuje
-- jen vchod. Mosty z rozcesti vedou jinudy.
--
-- Vlastni souradnice hory (Hora.ram): pocatek = okraj travy ve smeru Hora.UHEL, ve vysce horni terasy.
--   +Z ven od stredu ostrova (do hory), Y = 0 podlaha jeskyne. Hladina more je na Y = -10, plaz na -9.
--   Cisla x v tomhle souboru: + k mostu, - ke clunu. Na strane +X ostrova je ram zrcadleny, prevadi je STRANA.
-- Telo je z vrstev (VRSTVY). Kazda je pudorys z nekolika elips slozeny z pruhu Studs.obrys, jeskyne je
-- v nich vynechana, takze zadny dil nevisi pres pruchod. Co patri jen majiteli (zavora, tezebni vez, vozik),
-- stavi Systems/Dul pres Hora.zavora a Hora.stroj. Pravidla tezby jsou v Shared.Dul.
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)
local Pozemky = require(script.Parent.Pozemky)
local Studs = require(script.Parent.Studs)

local Hora = {}
local rgb = Color3.fromRGB

local STRANA = if Config.HRAD.X < 0 then -1 else 1 -- -1 = hora je na strane +X ostrova
Hora.UHEL = -52 * STRANA -- stupne jako v Obrysu: 0 = +Z (rozcesti), 90 = +X
Hora.JMENO = "Mountain"
Hora.PUL_VCHODU = 4.5 -- pul sirky vchodu mezi tramy
Hora.VYSKA_VCHODU = 10.4 -- a jeho vyska pod prekladem

local PODLAHA = -0.08 -- skala lezi tesne pod travou terasy, at se plochy neprekryvaji ve stejne vysce
local DNO = -27
local HLADINA = -10

local KAMEN = { rgb(104, 100, 108), rgb(130, 124, 126), rgb(152, 146, 142), rgb(176, 170, 164) }
local SNIH, SNIH_STIN = rgb(244, 249, 255), rgb(214, 228, 242)
local MECH, MECH_SVETLY = rgb(92, 158, 74), rgb(122, 188, 92)
local DREVO, DREVO_SVETLE, DREVO_TMAVE = rgb(130, 88, 56), rgb(176, 126, 80), rgb(92, 60, 42)
local KOV = rgb(78, 84, 96)
local JEHLICI, JEHLICI_SVETLE = rgb(44, 120, 70), rgb(74, 150, 84)
local VODA, PENA = rgb(92, 190, 240), rgb(232, 248, 255)
local FIALOVA, TYRKYS, RUZOVA = rgb(176, 112, 255), rgb(84, 226, 240), rgb(255, 128, 214)
local ZARE = rgb(255, 214, 150)
Hora.KRYSTALY = { FIALOVA, TYRKYS, RUZOVA }

-- Mistni souradnice hory na ostrove. povrch = stred travy domovskeho ostrova.
local pata = Obrys.polomer(1, math.sin(math.rad(Hora.UHEL)), math.cos(math.rad(Hora.UHEL)))
local RAM = CFrame.new(pata * math.sin(math.rad(Hora.UHEL)), Obrys.TERASY[#Obrys.TERASY].vyska, pata * math.cos(math.rad(Hora.UHEL)))
	* CFrame.Angles(0, math.rad(Hora.UHEL), 0)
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

-- Hlavni vrchol se nahoru zuzuje a mirne nakloni ke clunu. Tam ma i druhy,
-- nizsi vrchol, mezi nimi pada vodopad. Na opacne strane, k mostu, je jen nizky hreben.
-- celo = vrstva ma i rovnou stenu se vchodem (CELO)
local VRSTVY: { Vrstva } = {
	{ od = DNO, po = -6, barva = KAMEN[1], celo = true, elipsy = { { x = -15, z = 23, a = 27, b = 21 }, { x = 9, z = 9, a = 11, b = 8.5 }, { x = -35.5, z = 17.5, a = 13.5, b = 13 } } },
	{ od = -6, po = PODLAHA, barva = KAMEN[2], celo = true, elipsy = { { x = -15, z = 23, a = 25.5, b = 20 }, { x = 9, z = 9, a = 10.5, b = 8 }, { x = -35, z = 17.5, a = 12, b = 11.5 } } },
	{ od = PODLAHA, po = 6, barva = KAMEN[1], celo = true, elipsy = { { x = -15, z = 23, a = 24.5, b = 19 }, { x = 9, z = 9, a = 9.5, b = 7 }, { x = -34.5, z = 18, a = 10.5, b = 10 } } },
	{ od = 6, po = 12, barva = KAMEN[2], celo = true, elipsy = { { x = -15, z = 23, a = 22.5, b = 17.5 }, { x = 9, z = 9, a = 6.5, b = 5.5 }, { x = -34, z = 19, a = 9, b = 9 } } },
	{ od = 12, po = 17, barva = KAMEN[3], celo = true, elipsy = { { x = -15, z = 23, a = 20, b = 15.5 }, { x = -33.5, z = 20, a = 7.5, b = 7.5 } } },
	{ od = 17, po = 22, barva = KAMEN[2], elipsy = { { x = -15.5, z = 23, a = 17, b = 13.5 }, { x = -34.5, z = 20.5, a = 6, b = 6 } } },
	{ od = 22, po = 27, barva = KAMEN[3], elipsy = { { x = -16, z = 23, a = 14, b = 11.5 }, { x = -35, z = 21, a = 4.4, b = 4.4 } } },
	{ od = 27, po = 32, barva = KAMEN[4], elipsy = { { x = -16.5, z = 23.5, a = 11.5, b = 9.5 } } },
	{ od = 32, po = 36, barva = SNIH_STIN, elipsy = { { x = -17, z = 23.5, a = 9, b = 7.5 } } },
	{ od = 36, po = 40, barva = SNIH, elipsy = { { x = -17.5, z = 24, a = 6.4, b = 5.4 } } },
	{ od = 40, po = 43, barva = SNIH, elipsy = { { x = -18, z = 24, a = 3.6, b = 3.2 } } },
}

-- Rovna stena se vchodem a pod ni plosina, ktera navaze na terasu
local CELO = { x = 10, od = 2, po = 14 }
local PLOSINA = { x = 9, od = -4 }

-- Hora se nesmi dotknout ostrova za mostem (Blossom vlevo, Frost vpravo), mezi nimi zustane pruh vody
local SOUSED = Pozemky.stred(CFrame.identity, if STRANA == 1 then 2 else 3).Position
local OD_SOUSEDA = 76

-- Je misto uvnitr jeskyne? Chodba siroka 12 (tri pruhy), za ni sal s nizsim okrajem a vyssim stredem.
local function vJeskyni(vrstva: Vrstva, x: number, z: number): boolean
	if vrstva.od < PODLAHA or vrstva.od >= 17 then
		return false
	end
	if vrstva.od >= 12 then
		return ((x + 9) / 9) ^ 2 + ((z - 22) / 7) ^ 2 < 1
	end
	if math.abs(x) < 6 and z < 14 then
		return true
	end
	return ((x + 8) / 13) ^ 2 + ((z - 21) / 10.5) ^ 2 < 1
end

-- Lezi misto ve skale vrstvy? Okraj je zvlneny, u kazde vrstvy jinak: vznikaji rimsy.
local function veSkale(i: number, x: number, z: number): boolean
	local v = VRSTVY[i]
	if v.celo and math.abs(x) < CELO.x and z < CELO.po and z >= (if v.od < PODLAHA then PLOSINA.od else CELO.od) then
		if v.od >= PODLAHA or math.abs(x) < PLOSINA.x or z >= CELO.od then
			return not vJeskyni(v, x, z)
		end
	end
	for k, e in v.elipsy do
		local dx, dz = (x - e.x) / e.a, (z - e.z) / e.b
		local uhel = math.atan2(dx, dz)
		local vlna = 1 + 0.06 * math.sin(3 * uhel + i * 1.7 + k) + 0.05 * math.sin(5 * uhel - i * 2.3)
		if dx * dx + dz * dz < vlna * vlna then
			-- Skala nikdy nesaha nad travu ostrova ani do pruhu s plotem
			local misto = RAM * Vector3.new(x * STRANA, 0, z)
			if math.sqrt((misto.X - SOUSED.X) ^ 2 + (misto.Z - SOUSED.Z) ^ 2) < OD_SOUSEDA then
				return false
			end
			return not vJeskyni(v, x, z) and not Obrys.uvnitr(1, misto.X, misto.Z, -1)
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
local function krystaly(rodic: Instance, m: CFrame, x: number, y: number, z: number, vyska: number, barva: Color3, natoceni: number): Part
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
	t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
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
	-- Bila pena kolem paty hory na hladine
	for _, p in Studs.obrys(model, "MountainFoam", mriz, function(mx: number, z: number): boolean
		local x = (mx + 2) * STRANA
		return z > 10 and not veSkale(1, x, z) and (veSkale(1, x, z - 2) or veSkale(1, x - 2, z - 1) or veSkale(1, x + 2, z - 1))
	end, 48, HLADINA - 0.3, HLADINA + 0.2, PENA):GetChildren() do
		jenNaPohled(p :: BasePart).CastShadow = false
	end
end

-- Vodopad po schodech hory: v kazde vrstve svisly pruh na stene a tenka voda na rimse nad nim.
-- Miri k ostrovu a ke clunu, takze je videt uz pri prijezdu.
local VODOPAD = { x = -26, sirka = 3.4, odVrstvy = 7 }
local function vodopad(model: Model, m: CFrame)
	local nad: number? = nil -- kde zacina vrstva o patro vys
	for i = VODOPAD.odVrstvy, 1, -1 do
		local v = VRSTVY[i]
		-- Nejblizsi skala v cele sirce vodopadu
		local z = math.huge
		for _, dx in { -1.6, 0, 1.6 } do
			z = math.min(z, predek(i, VODOPAD.x + dx) or math.huge)
		end
		if z == math.huge then
			continue
		end
		local dole = math.max(v.od, HLADINA + 0.6)
		local zad = nad or z + 4
		if zad > z then
			local voda = kvadr(model, "WaterTop", m, VODOPAD.x, (z + zad) / 2 - 0.3, v.po, v.po + 0.35, VODOPAD.sirka, zad - z + 0.6, VODA)
			voda.CastShadow = false
		end
		local pruh = kvadr(model, "Waterfall", m, VODOPAD.x, z - 0.3, dole, v.po + 0.35, VODOPAD.sirka, 0.6, if i % 2 == 0 then VODA else VODA:Lerp(PENA, 0.3))
		pruh.CastShadow = false
		nad = z
	end
	local z = nad or 0
	kvadr(model, "WaterFoam", m, VODOPAD.x, z - 1.4, HLADINA + 0.9, HLADINA + 1.9, VODOPAD.sirka + 1.6, 2, PENA).CastShadow = false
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
		kvadr(model, "Boulder", m, s * 8.2, -2.6, PODLAHA - 1, 2, 2.4, 2.4, KAMEN[2], true)
		krystaly(model, m, s * 6.9, 0, -1.2, 2.6, if s > 0 then TYRKYS else FIALOVA, s * 0.6)
	end
	kvadr(model, "MineBeam", m, 0, 1.6, vyska, vyska + 1.6, pul * 2 + 5, 2.2, DREVO_TMAVE, true)
	local prkno = kvadr(model, "MineSign", m, 0, 0.9, vyska + 1.8, vyska + 4.6, 10.4, 0.6, DREVO_SVETLE)
	Hora.napis(prkno, Enum.NormalId.Front, napis, rgb(62, 40, 30))
	-- Dvere vypadaji hloubeji s pricnou vyztuhou v chodbe
	for _, s in { -1, 1 } do
		kvadr(model, "MineBeam", m, s * 5.4, 9, PODLAHA, 11, 1.2, 1.4, DREVO, true)
	end
	kvadr(model, "MineBeam", m, 0, 9, 10.8, 12, 12, 1.6, DREVO_TMAVE, true)
	-- Stezka ze sterku. Zacina az v pruhu u brehu, kde se nestavi (Obrys.OKRAJ).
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
	zarit(krystaly(model, m, 1.6, 0, 27, 6.4, FIALOVA, -0.3), FIALOVA, 22, 1.4)
	zarit(krystaly(model, m, -18.4, 0, 18, 5.6, TYRKYS, -1.4), TYRKYS, 22, 1.3)
	krystaly(model, m, -5.6, 0, 29.6, 3.6, RUZOVA, -2.2)
	krystaly(model, m, -7.4, 0, 12.2, 3.2, TYRKYS, 0.7)
	krystaly(model, m, 3.2, 0, 15.6, 2.6, RUZOVA, -0.9)
	-- Zlate zily ve skale chodby
	for _, z in { { -5.95, 5.4, 4.2 }, { 5.95, 7, 6.4 }, { -5.95, 12.4, 7.4 } } do
		local zila = kvadr(model, "GoldVein", m, z[1], z[2], z[3], z[3] + 0.9, 0.4, 1.8, rgb(255, 204, 84))
		zila.CastShadow = false
	end
end

-- Skaly a stromky na rimsach a kolem paty, vlajka na vrcholu
local function biom(model: Model, m: CFrame)
	for _, b in { { 12, 9, 0.9 }, { -29, 14.4, 1.1 }, { -2, 13.5, 0.9 }, { -40.5, 17, 0.8 } } do
		local vrch, x, z = VRSTVY[1].po, b[1], b[2]
		for i, v in VRSTVY do
			if veSkale(i, x, z) then
				vrch = v.po
			end
		end
		borovice(model, m, x, vrch, z, b[3])
	end
	-- Balvany v melcine
	for _, b in { { -47, 27, 6, -5 }, { -40, 36, 4, -7.6 } } do
		kvadr(model, "Boulder", m, b[1], b[2], DNO, b[4], b[3], b[3] - 1, KAMEN[2], true)
	end
	-- Krystaly na uboci, at je hora poznat i vecer
	for i, k in { { -6, 6, 3.4 }, { -33, 5, 3 }, { -12, 7, 2.8 } } do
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
		local ruda = kvadr(model, "Ore_" .. i, v, 0, 0, -0.6 + (i - 1) * 0.6, i * 0.6, 2.5 - math.max(0, i - 3) * 0.7, 3.5 - math.max(0, i - 3) * 1.1, if i % 2 == 0 then rgb(255, 214, 96) else rgb(240, 182, 62))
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
