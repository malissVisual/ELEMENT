--!strict
-- Uroda (zadani autora 20. 12.: vizualni stranka farmy): zorane pole, cedulka a plodiny ve studs
-- stylu se ctyrmi fazemi rustu, domecek farmy v peti urovnich (kulna, stodola, statek, panske sidlo,
-- velkostatek s mlynem) a vybava farmy (kropeni, kompost a strasak, kazda ve trech stupnich).
-- Pole lezi v predni casti pudorysu farmy (u branky, -Z), domecek stoji u zadni hrany.
-- Pozemek roste s urovni (Stavby.FARMY, 8 az 16 studu): pribyvaji radky i rostliny, dum je vetsi, stoji vlevo vzadu
-- a vedle nej vyroste neco noveho (balik slamy, studna, jablon, sklenik). Rozvrzeni pocita Uroda.plan(strana);
-- bez strany plati 8 a holy domek. Behem prestavby je na poli staveniste (Uroda.staveniste).
-- Vsechno je jen na pohled: krome zdi domku a sila dily nekoliduji, nejdou zasahnout mysi
-- ani paprskem a o nicem nerozhoduji. Sazi a sklizi se dal v okne Farm (zpravy Zasadit a Sklidit).
local Plodiny = require(script.Parent.Plodiny)
local Studs = require(script.Parent.Studs)

local Uroda = {}
local rgb = Color3.fromRGB

-- Faze rustu
Uroda.SEMINKO = 1
Uroda.VYHONEK = 2
Uroda.ROSTE = 3 -- rostlina s malym nezralym plodem
Uroda.ZRALA = 4
-- Od jakeho podilu casu rustu zacina vyhonek a nezraly plod
Uroda.OD_VYHONKU = 0.2
Uroda.OD_PLODU = 0.6

Uroda.VRCH_ZAHONU = 0.4 -- deska zahonu nad travou (stavi ji Farma)
Uroda.HREBEN = 0.3 -- vyska radku nad deskou
Uroda.MERA_OBRA = 1.9

-- Rozvrzeni farmy se stranou `strana` v mistnich souradnicich (stred farmy, -Z je branka)
export type Plan = {
	strana: number,
	radky: { number }, -- X stredu radku, vedou od branky k domku
	sirka: number, -- sirka radku
	delka: number,
	stredZ: number, -- Z stredu radku
	mezery: { number }, -- X uprostred mezi radky
	mista: { Vector3 }, -- kde rostou rostliny
	obr: Vector3, -- kde roste jedina obri plodina
	meraObra: number,
	cedule: Vector3,
	kompost: Vector3,
	strasak: Vector3,
	predek: number, -- Z predniho okraje radku
	domekOd: number, -- Z prednich sten domku: odtud dozadu je dvur
	dum: number, -- meritko domku
	dx: number, -- posun domku
	dz: number,
	vybava: number, -- meritko vybavy
}

-- strana -> kolik radku, rostlin na radek, meritko domku a obri plodiny
local ROZVRH: { [number]: { number } } = { [8] = { 3, 1, 1, 1.9 }, [10] = { 4, 2, 1.1, 2.2 }, [12] = { 4, 3, 1.2, 2.5 }, [14] = { 5, 3, 1.3, 2.9 }, [16] = { 6, 4, 1.4, 3.3 } }
local plany: { [number]: Plan } = {}

function Uroda.plan(strana: number?): Plan
	local s = if strana and ROZVRH[strana] then strana else 8
	local hotovy = plany[s]
	if hotovy then
		return hotovy
	end
	local n, naRadek, dum = ROZVRH[s][1], ROZVRH[s][2], ROZVRH[s][3]
	local dz = s / 2 - 0.6 - 3.4 * dum -- zadni stena domku zustava u zadniho plotu, vlevo taky
	local domekOd, predek = 0.9 * dum + dz, 0.7 - s / 2
	local roztec = (s - 3.2) / (n - 1)
	local radky, mezery, mista = {}, {}, {}
	for i = 1, n do
		radky[i] = (i - (n + 1) / 2) * roztec
		if i > 1 then
			mezery[i - 1] = radky[i] - roztec / 2
		end
	end
	local stredni = (n + 1) // 2
	if s == 8 then
		mista = { Vector3.new(-2.4, 0, -2), Vector3.new(0, 0, -0.5), Vector3.new(2.4, 0, -2) }
	else
		-- Vpredu ve strednim radku je kompost, vzadu v krajnich cedulka a strasak
		local od, po = predek + 1, domekOd - 1.3
		for i, x in radky do
			for k = 1, naRadek do
				if not (i == stredni and k == 1) and not ((i == 1 or i == n) and k == naRadek) then
					table.insert(mista, Vector3.new(x, 0, od + (po - od) * (k - 1) / (naRadek - 1)))
				end
			end
		end
	end
	local vybava = 1 + (s - 8) * 0.04
	local plan: Plan = {
		strana = s, radky = radky, sirka = if s == 8 then 2 else 1.8, delka = domekOd - predek, stredZ = (domekOd + predek) / 2,
		mezery = mezery, mista = mista, obr = Vector3.new(-0.2, 0, (domekOd + predek) / 2 - 0.3), meraObra = ROZVRH[s][4],
		cedule = Vector3.new(radky[1] - 0.2, 0, domekOd - 0.4), kompost = Vector3.new(radky[stredni], 0, predek + 0.05 + 0.6 * vybava),
		strasak = Vector3.new(radky[n] + 0.05, 0, domekOd - 0.6), predek = predek, domekOd = domekOd, dum = dum, dx = -dz, dz = dz, vybava = vybava,
	}
	plany[s] = plan
	return plan
end

local RADEK = rgb(128, 90, 58)
local KUL = rgb(120, 84, 56)
local PRKNO = rgb(214, 170, 110)
local KREM = rgb(240, 228, 196)

local BARVY: { [string]: Color3 } = {
	kopecek = rgb(150, 108, 70),
	stonek = rgb(96, 170, 80),
	list = rgb(76, 160, 70),
	tmavyList = rgb(52, 124, 60),
	nezraly = rgb(186, 214, 120),
	pruh = rgb(44, 128, 64),
	stopka = rgb(92, 120, 50),
	slupka = rgb(150, 200, 90),
	zlata = rgb(255, 214, 92),
}
local ZLATY_PLOD = rgb(255, 200, 44)

-- Jeden dil rostliny. x a z = posun od stredu rostliny, y = spodek dilu nad hrebenem radku.
-- barva = klic z BARVY, "plod" = barva plodiny, "seminko" = jeji svetly odstin.
type Dil = { jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: string }

local function d(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: string): Dil
	return { jmeno = jmeno, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, barva = barva }
end

local SEMINKO: { Dil } = { d("Mound", 0, 0, 0, 1.2, 0.25, 1.2, "kopecek"), d("Seed", 0, 0.25, 0, 0.5, 0.3, 0.5, "seminko") }

-- Modely podle id plodiny, v kazdem ctyri faze. Zrala je nejvetsi a jedina ma barvu plodiny.
local MODELY: { [string]: { { Dil } } } = {
	bobule = {
		SEMINKO,
		{ d("Stem", 0, 0, 0, 0.3, 0.8, 0.3, "stonek"), d("Leaves", 0, 0.8, 0, 1.1, 0.6, 1.1, "list") },
		{ d("Bush", 0, 0, 0, 1.8, 1.3, 1.8, "list"), d("Bud", 0, 1.3, 0, 0.9, 0.6, 0.9, "nezraly") },
		{ d("Bush", 0, 0, 0, 2, 1.1, 2, "tmavyList"), d("Fruit", 0, 1.1, 0, 1.6, 1.2, 1.6, "plod") },
	},
	meloun = {
		SEMINKO,
		{ d("Leaf", 0, 0, 0, 1.8, 0.2, 1.4, "list"), d("Stem", 0, 0.2, 0, 0.4, 0.7, 0.4, "stonek") },
		{ d("Leaf", 0, 0, 0, 2, 0.2, 2.2, "list"), d("Bud", 0, 0.2, 0, 1.2, 1, 1.4, "nezraly") },
		{ d("Fruit", 0, 0, 0, 1.8, 1.6, 2.4, "plod"), d("Stripe", 0, 0, 0, 1.9, 1.65, 0.7, "pruh") },
	},
	dyne = {
		SEMINKO,
		{ d("Leaf", 0, 0, 0, 2, 0.2, 1.6, "tmavyList"), d("Stem", 0, 0.2, 0, 0.4, 0.8, 0.4, "stonek") },
		{ d("Leaf", 0, 0, 0, 2, 0.2, 2.2, "tmavyList"), d("Bud", 0, 0.2, 0, 1.3, 1.1, 1.3, "nezraly") },
		{ d("Fruit", 0, 0, 0, 2, 1.7, 2, "plod"), d("Stalk", 0, 1.7, 0, 0.5, 0.6, 0.5, "stopka") },
	},
	-- Kukurice: vysoke steblo se dvema klasy
	kukurice = {
		SEMINKO,
		{ d("Stem", 0, 0, 0, 0.3, 1.4, 0.3, "stonek"), d("Leaves", 0, 0.5, 0, 1.4, 0.2, 0.5, "list") },
		{ d("Stem", 0, 0, 0, 0.4, 2.3, 0.4, "stonek"), d("Leaves", 0, 0.7, 0, 1.8, 0.2, 0.6, "list"), d("Bud", 0, 1.3, 0, 0.9, 0.9, 0.8, "slupka") },
		{
			d("Stem", 0, 0, 0, 0.4, 3, 0.4, "stonek"), d("Leaves", 0, 0.6, 0, 1.9, 0.2, 0.6, "tmavyList"),
			d("Husk", 0, 1, 0, 1.8, 0.6, 0.8, "slupka"), d("Fruit", -0.6, 1.6, 0, 0.6, 1.1, 0.6, "plod"), d("Fruit", 0.6, 1.6, 0, 0.6, 1.1, 0.6, "plod"),
		},
	},
	-- Hvezdne ovoce: kerik s plody a zlatou hvezdou nahore
	hvezda = {
		SEMINKO,
		{ d("Stem", 0, 0, 0, 0.4, 1, 0.4, "stonek"), d("Leaves", 0, 1, 0, 1.3, 0.4, 1.3, "tmavyList") },
		{ d("Stem", 0, 0, 0, 0.4, 1, 0.4, "stonek"), d("Bush", 0, 1, 0, 1.9, 0.8, 1.9, "tmavyList"), d("Bud", 0, 1.8, 0, 0.8, 0.6, 0.8, "nezraly") },
		{
			d("Stem", 0, 0, 0, 0.5, 0.9, 0.5, "stonek"), d("Bush", 0, 0.9, 0, 2, 0.6, 2, "tmavyList"),
			d("Fruit", 0, 1.5, 0, 1.9, 0.7, 0.8, "plod"), d("Fruit", 0, 1.2, 0, 0.8, 1.7, 0.7, "plod"), d("Glow", 0, 2.9, 0, 0.4, 0.4, 0.4, "zlata"),
		},
	},
}
local VYCHOZI = MODELY.bobule -- plodina, ktera jeste nema vlastni model

local function ozdoba(p: BasePart)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end

-- Faze rustu. cas = jak dlouho plodina roste, hotovo = os.time(), kdy dozraje, ted = os.time().
function Uroda.faze(cas: number, hotovo: number, ted: number): number
	local zbyva = hotovo - ted
	if zbyva <= 0 then
		return Uroda.ZRALA
	end
	local podil = 1 - zbyva / math.max(cas, 1)
	if podil < Uroda.OD_VYHONKU then
		return Uroda.SEMINKO
	elseif podil < Uroda.OD_PLODU then
		return Uroda.VYHONEK
	end
	return Uroda.ROSTE
end

local function model(id: string, faze: number): { Dil }
	local faze4 = MODELY[id] or VYCHOZI
	return faze4[math.clamp(faze, 1, #faze4)]
end

-- Kde na poli stoji rostliny (obri je jen jedna)
function Uroda.mistaRostlin(vzacna: string?, strana: number?): { Vector3 }
	local plan = Uroda.plan(strana)
	return if vzacna == "obri" then { plan.obr } else plan.mista
end

-- Vyska rostliny nad hrebenem radku
function Uroda.vyska(id: string, faze: number, vzacna: string?, strana: number?): number
	local vrch = 0
	for _, dil in model(id, faze) do
		vrch = math.max(vrch, dil.y + dil.sy)
	end
	return vrch * (if vzacna == "obri" and faze >= Uroda.ROSTE then Uroda.plan(strana).meraObra else 1)
end

-- Meritko rostliny uvnitr faze, aby rostla plynule: faze zacina tak vysoka, jak skoncila ta predchozi.
-- podil = kolik casu rustu uz ubehlo (0 az 1).
function Uroda.mera(id: string, faze: number, podil: number, vzacna: string?, strana: number?): number
	if faze >= Uroda.ZRALA then
		return 1
	end
	local od = if faze == Uroda.SEMINKO then 0 elseif faze == Uroda.VYHONEK then Uroda.OD_VYHONKU else Uroda.OD_PLODU
	local po = if faze == Uroda.SEMINKO then Uroda.OD_VYHONKU elseif faze == Uroda.VYHONEK then Uroda.OD_PLODU else 1
	local start = if faze == Uroda.SEMINKO then 0.55 else math.clamp(Uroda.vyska(id, faze - 1) / Uroda.vyska(id, faze, vzacna, strana), 0.4, 0.95)
	return start + (1 - start) * math.clamp((podil - od) / (po - od), 0, 1)
end

-- Hlina radku podle stupne vybavy "puda": cim lepsi, tim tmavsi
local BARVY_RADKU = { rgb(110, 74, 46), rgb(90, 58, 38), rgb(70, 44, 34) }

-- Radky zorane hliny na desce zahonu. misto = stred zahonu na povrchu travy. Pudu je videt i na tvaru: od stupne 2
-- maji zahony drevene bocnice, na stupni 3 kamenne a vpredu na kazdem kvetinu.
function Uroda.radky(rodic: Instance, misto: CFrame, puda: number?, strana: number?)
	local plan = Uroda.plan(strana)
	local stupen = puda or 0
	local barva = BARVY_RADKU[stupen] or RADEK
	local y = Uroda.VRCH_ZAHONU
	for i, x in plan.radky do
		ozdoba(Studs.dil(rodic, "Row", misto * CFrame.new(x, y + Uroda.HREBEN / 2, plan.stredZ), Vector3.new(plan.sirka, Uroda.HREBEN, plan.delka), barva))
		if stupen >= 2 then
			local bok = if stupen >= 3 then rgb(176, 172, 162) else rgb(170, 128, 84)
			local vyska = Uroda.HREBEN + (if stupen >= 3 then 0.3 else 0.18)
			for _, s in { -1, 1 } do
				ozdoba(Studs.dil(rodic, "BedSide", misto * CFrame.new(x + s * (plan.sirka / 2 + 0.05), y + vyska / 2, plan.stredZ), Vector3.new(0.2, vyska, plan.delka), bok))
			end
			ozdoba(Studs.dil(rodic, "BedEnd", misto * CFrame.new(x, y + vyska / 2, plan.predek), Vector3.new(plan.sirka + 0.3, vyska, 0.2), bok))
			if stupen >= 3 then
				local kvet = if i % 2 == 0 then rgb(240, 110, 150) else rgb(255, 232, 150)
				ozdoba(Studs.dil(rodic, "BedFlower", misto * CFrame.new(x + plan.sirka / 2 - 0.25, y + vyska + 0.2, plan.predek), Vector3.new(0.45, 0.4, 0.45), kvet))
			end
		end
	end
end

-- Cedulka v rohu zahonu. Tabulka ma barvu toho, co na zahonu roste, na prazdnem je drevena.
function Uroda.cedule(rodic: Instance, misto: CFrame, plodina: Plodiny.Plodina?, strana: number?)
	local plan = Uroda.plan(strana)
	local m = plan.vybava
	local pata = misto * CFrame.new(plan.cedule + Vector3.new(0, Uroda.VRCH_ZAHONU, 0))
	ozdoba(Studs.dil(rodic, "SignPost", pata * CFrame.new(0, 1.2 * m, 0), Vector3.new(0.4, 2.4 * m, 0.4), KUL))
	local barva = if plodina then plodina.barva else PRKNO
	ozdoba(Studs.dil(rodic, "Sign", pata * CFrame.new(0, 1.9 * m, -0.35), Vector3.new(1.6 * m, m, 0.3), barva))
end

-- Rostliny jedne plodiny v dane fazi. misto = stred zahonu na povrchu travy.
-- vzacna = "obri" (jedna velka) nebo "zlata" (zlate plody, zlatave listy a hvezda); ukaze se od faze ROSTE.
function Uroda.osadit(rodic: Instance, misto: CFrame, plodina: Plodiny.Plodina, faze: number, vzacna: string?, strana: number?)
	local plan = Uroda.plan(strana)
	local zem = Uroda.VRCH_ZAHONU + Uroda.HREBEN
	local druh = if faze >= Uroda.ROSTE then vzacna else nil
	if druh == "obri" then
		local m = plan.meraObra
		for _, dil in model(plodina.id, faze) do
			local barva = if dil.barva == "plod" then plodina.barva else BARVY[dil.barva] or BARVY.list
			local cf = misto * CFrame.new(plan.obr.X + dil.x * m, zem + (dil.y + dil.sy / 2) * m, plan.obr.Z + dil.z * m)
			ozdoba(Studs.dil(rodic, dil.jmeno, cf, Vector3.new(dil.sx, dil.sy, dil.sz) * m, barva))
		end
		return
	elseif druh == "zlata" then
		local vrch = Uroda.vyska(plodina.id, faze)
		for _, kde in plan.mista do
			for _, dil in model(plodina.id, faze) do
				local plod = dil.barva == "plod" or dil.barva == "nezraly" or dil.barva == "slupka"
				local barva = if plod then ZLATY_PLOD else (BARVY[dil.barva] or BARVY.list):Lerp(BARVY.zlata, 0.45)
				local cf = misto * CFrame.new(kde.X + dil.x, zem + dil.y + dil.sy / 2, kde.Z + dil.z)
				local p = Studs.dil(rodic, dil.jmeno, cf, Vector3.new(dil.sx, dil.sy, dil.sz), barva)
				p.Reflectance = if plod then 0.2 else 0
				ozdoba(p)
			end
			local hvezda = Studs.dil(rodic, "Star", misto * CFrame.new(kde.X, zem + vrch + 0.45, kde.Z) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.5, 0.5, 0.3), BARVY.zlata)
			hvezda.Material = Enum.Material.Neon
			ozdoba(hvezda)
		end
		return
	end
	for _, kde in plan.mista do
		for _, dil in model(plodina.id, faze) do
			local barva = if dil.barva == "plod"
				then plodina.barva
				elseif dil.barva == "seminko" then plodina.barva:Lerp(KREM, 0.5)
				else BARVY[dil.barva] or BARVY.list
			local cf = misto * CFrame.new(kde.X + dil.x, zem + dil.y + dil.sy / 2, kde.Z + dil.z)
			ozdoba(Studs.dil(rodic, dil.jmeno, cf, Vector3.new(dil.sx, dil.sy, dil.sz), barva))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Domecek farmy
---------------------------------------------------------------------------------------------------

-- Jeden dil domku. x a z = stred vzhledem ke stredu farmy, y0 a y1 = spodek a vrch nad deskou.
type Kus = { jmeno: string, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3, pevny: boolean }

local function k(jmeno: string, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3, pevny: boolean?): Kus
	return { jmeno = jmeno, x = x, z = z, y0 = y0, y1 = y1, sx = sx, sz = sz, barva = barva, pevny = pevny == true }
end

local TMAVE_DREVO = rgb(104, 66, 46)
local PRKNA = rgb(184, 130, 76)
local SLAMA = rgb(206, 176, 96)
local BEDNA = rgb(170, 128, 84)
local KOV = rgb(150, 150, 156)
local STODOLA = rgb(150, 74, 58)
local CERVENA = rgb(198, 64, 52)
local VRATA = rgb(104, 52, 42)
local SINDEL = rgb(96, 60, 44)
local SUD = rgb(156, 104, 62)
local OBRUC = rgb(80, 60, 50)
local KAMEN = rgb(150, 146, 138)
local TMAVY_KAMEN = rgb(128, 124, 118)
local OMITKA = rgb(232, 220, 190)
local SKLO = rgb(150, 200, 230)
local TASKY = rgb(176, 92, 62)
local SILO = rgb(204, 198, 184)
local BILA = rgb(244, 242, 232)
local TYRKYS = rgb(78, 156, 164)
local BRIDLICE = rgb(62, 82, 128)
local ZLATO = rgb(255, 206, 84)
local SVETLO = rgb(255, 232, 150)
local KVET = rgb(240, 110, 150)
local ZELEN = rgb(76, 160, 70)

-- Pet urovni, kazda vyssi a s jinym obrysem: nizka kulna s rovnou strechou, stodola se sedlovou strechou
-- a sudem, statek s kominem, silem a korouhvi, patrove sidlo s modrou strechou a dvema sily, velkostatek
-- se zlatou strechou a vetrnym mlynem. Vsechno stoji za polem (z od 1,2) a do vysky plotu
-- (1,5 nad travou) nepresahuje 3,4 studu od stredu, at se nedotyka ohradky.
local DOMKY: { { Kus } } = {
	{
		k("ShedWall", -0.3, 2.3, 0, 2.9, 3.6, 2, PRKNA, true),
		k("ShedDoor", -0.3, 1.27, 0, 2.1, 1, 0.1, TMAVE_DREVO),
		k("ShedRoof", -0.3, 2.3, 2.9, 3.2, 4.2, 2.6, SLAMA),
		k("ShedRoof", -0.3, 2.95, 3.2, 3.5, 4.2, 1.3, SLAMA),
		k("ShedWindow", -1.55, 1.27, 1.2, 2, 0.7, 0.1, SKLO),
		k("Chimney", 1.1, 2.9, 3.5, 4.5, 0.5, 0.5, KOV),
		k("ChimneyCap", 1.1, 2.9, 4.5, 4.7, 0.75, 0.75, OBRUC),
		k("Crate", 2.5, 2.5, 0, 1.2, 1.2, 1.2, BEDNA),
		k("ToolHandle", -2.75, 1.9, 0, 2.2, 0.25, 0.25, TMAVE_DREVO),
		k("ToolHead", -2.75, 1.9, 2.2, 2.5, 0.8, 0.25, KOV),
	},
	{
		k("BarnWall", -0.7, 2.35, 0, 3, 4.6, 2.1, CERVENA, true),
		k("BarnDoor", -0.7, 1.27, 0, 2.3, 1.8, 0.1, VRATA),
		k("BarnTrim", -0.7, 1.25, 2.3, 2.55, 2.2, 0.14, KREM),
		k("BarnTrim", -0.7, 1.24, 0, 2.3, 0.14, 0.14, KREM),
		k("BarnTrim", -2.85, 1.27, 0, 3, 0.3, 0.1, KREM),
		k("BarnTrim", 1.45, 1.27, 0, 3, 0.3, 0.1, KREM),
		k("BarnRoof", -0.7, 2.35, 3, 3.45, 5.2, 2.8, SINDEL),
		k("BarnRoof", -0.7, 2.35, 3.45, 3.9, 5.2, 1.9, SINDEL),
		k("BarnRoof", -0.7, 2.35, 3.9, 4.35, 5.2, 1, SINDEL),
		-- Vikyr na seno, komin a cerpadlo s vetrnikem nad sudem
		k("BarnLoft", -0.7, 1.6, 3, 4.6, 1.8, 1.4, CERVENA),
		k("BarnWindow", -0.7, 0.87, 3.4, 4.3, 0.9, 0.1, SKLO),
		k("BarnLoftRoof", -0.7, 1.6, 4.6, 5, 2.4, 1.9, SINDEL),
		k("Chimney", -2.7, 2.9, 3.45, 5, 0.6, 0.6, KOV),
		k("ChimneyCap", -2.7, 2.9, 5, 5.2, 0.8, 0.8, OBRUC),
		k("PumpTower", 2.7, 2.4, 1.5, 5.8, 0.45, 0.45, BILA),
		k("PumpHub", 2.7, 2, 5.2, 5.6, 0.4, 0.5, OBRUC),
		k("PumpSail", 2.7, 1.72, 4.1, 6.7, 0.5, 0.12, KREM),
		k("PumpSail", 2.7, 1.7, 5.15, 5.65, 2.6, 0.12, KREM),
		k("Barrel", 2.7, 2.4, 0, 1.5, 1.3, 1.3, SUD),
		k("BarrelBand", 2.7, 2.4, 0.9, 1.1, 1.4, 1.4, OBRUC),
	},
	{
		k("HouseBase", -1, 2.3, 0, 0.5, 4.8, 2.2, KAMEN),
		k("HouseWall", -1, 2.3, 0.5, 3.4, 4.6, 2, OMITKA, true),
		k("HouseDoor", -1, 1.27, 0.5, 2.5, 1, 0.1, TMAVE_DREVO),
		k("HouseWindow", -2.5, 1.27, 1.5, 2.4, 0.9, 0.1, SKLO),
		k("HouseWindow", 0.5, 1.27, 1.5, 2.4, 0.9, 0.1, SKLO),
		k("HouseBeam", -1, 1.26, 3.1, 3.4, 4.6, 0.12, TMAVE_DREVO),
		k("HouseRoof", -1.1, 2.3, 3.4, 3.9, 5, 2.8, TASKY),
		k("HouseRoof", -1.1, 2.3, 3.9, 4.4, 5, 1.9, TASKY),
		k("HouseRoof", -1.1, 2.3, 4.4, 4.9, 5, 1, TASKY),
		k("Chimney", -2.6, 2.9, 3.9, 5.7, 0.8, 0.8, TMAVY_KAMEN),
		k("ChimneyCap", -2.6, 2.9, 5.7, 5.9, 1, 1, OBRUC),
		k("Silo", 2.5, 2.4, 0, 4.8, 1.8, 1.8, SILO, true),
		k("SiloBand", 2.5, 2.4, 1.5, 1.7, 1.9, 1.9, KAMEN),
		k("SiloBand", 2.5, 2.4, 3.2, 3.4, 1.9, 1.9, KAMEN),
		k("SiloCap", 2.5, 2.4, 4.8, 5.2, 2.2, 2.2, TASKY),
		k("SiloTip", 2.5, 2.4, 5.2, 5.6, 1.2, 1.2, TASKY),
		k("VanePole", 2.5, 2.4, 5.6, 6.6, 0.2, 0.2, OBRUC),
		k("Vane", 2.8, 2.4, 6.2, 6.5, 1, 0.15, OBRUC),
	},
	{
		k("ManorBase", -1, 2.3, 0, 0.5, 4.8, 2.2, KAMEN),
		k("ManorWall", -1, 2.3, 0.5, 3.2, 4.6, 2, BILA, true),
		k("ManorDoor", -1, 1.27, 0.5, 2.4, 1.2, 0.1, TMAVE_DREVO),
		k("ManorPorch", -1, 1.4, 2.5, 2.75, 2, 1, BRIDLICE),
		k("ManorWindow", -2.6, 1.27, 1.2, 2.3, 0.9, 0.1, SKLO),
		k("ManorWindow", 0.6, 1.27, 1.2, 2.3, 0.9, 0.1, SKLO),
		k("ManorBand", -1, 2.3, 3.2, 3.5, 4.9, 2.3, TMAVE_DREVO),
		k("ManorUpper", -1, 2.3, 3.5, 5.7, 4.6, 2, TYRKYS),
		k("ManorWindow", -2.6, 1.27, 4.1, 5.2, 0.9, 0.1, SVETLO),
		k("ManorWindow", -1, 1.27, 4.1, 5.2, 0.9, 0.1, SVETLO),
		k("ManorWindow", 0.6, 1.27, 4.1, 5.2, 0.9, 0.1, SVETLO),
		k("FlowerBox", -2.6, 1.15, 3.8, 4.1, 1.1, 0.3, KVET),
		k("FlowerBox", 0.6, 1.15, 3.8, 4.1, 1.1, 0.3, KVET),
		k("ManorRoof", -1, 2.3, 5.7, 6.2, 5.2, 2.8, BRIDLICE),
		k("ManorRoof", -1, 2.3, 6.2, 6.7, 5.2, 2, BRIDLICE),
		k("ManorRoof", -1, 2.3, 6.7, 7.2, 5.2, 1.1, BRIDLICE),
		k("Chimney", -2.7, 2.9, 6.2, 7.9, 0.8, 0.8, TMAVY_KAMEN),
		k("ChimneyCap", -2.7, 2.9, 7.9, 8.1, 1, 1, OBRUC),
		k("Silo", 2.4, 2.4, 0, 6.2, 1.8, 1.8, SILO, true),
		k("SiloBand", 2.4, 2.4, 1.9, 2.1, 1.9, 1.9, BRIDLICE),
		k("SiloBand", 2.4, 2.4, 4.2, 4.4, 1.9, 1.9, BRIDLICE),
		k("SiloCap", 2.4, 2.4, 6.2, 6.6, 2.2, 2.2, ZLATO),
		k("SiloTip", 2.4, 2.4, 6.6, 7.1, 1.2, 1.2, ZLATO),
		k("VanePole", 2.4, 2.4, 7.1, 8.3, 0.2, 0.2, OBRUC),
		k("Vane", 2.75, 2.4, 7.8, 8.15, 1.2, 0.15, ZLATO),
	},
	{
		k("EstateBase", -1.1, 2.3, 0, 0.6, 4.6, 2.2, TMAVY_KAMEN),
		k("EstateWall", -1.1, 2.3, 0.6, 3.4, 4.4, 2, BILA, true),
		k("EstateDoor", -1.1, 1.27, 0.6, 2.6, 1.4, 0.1, TMAVE_DREVO),
		k("EstateKnob", -0.7, 1.2, 1.5, 1.7, 0.2, 0.1, ZLATO),
		k("EstatePorch", -1.1, 1.4, 2.7, 3, 2.4, 1, ZLATO),
		k("EstateWindow", -2.7, 1.27, 1.3, 2.5, 0.8, 0.1, SVETLO),
		k("EstateWindow", 0.5, 1.27, 1.3, 2.5, 0.8, 0.1, SVETLO),
		k("EstateBand", -1.1, 2.3, 3.4, 3.7, 4.7, 2.3, ZLATO),
		k("EstateUpper", -1.1, 2.3, 3.7, 6, 4.4, 2, STODOLA),
		k("EstateWindow", -2.6, 1.27, 4.3, 5.5, 0.9, 0.1, SVETLO),
		k("EstateWindow", -1.1, 1.27, 4.3, 5.5, 0.9, 0.1, SVETLO),
		k("EstateWindow", 0.4, 1.27, 4.3, 5.5, 0.9, 0.1, SVETLO),
		k("EstateRoof", -1.1, 2.3, 6, 6.5, 5, 2.8, ZLATO),
		k("EstateRoof", -1.1, 2.3, 6.5, 7, 5, 2, ZLATO),
		k("EstateAttic", -1.1, 2.3, 7, 8.4, 2, 1.6, BILA),
		k("EstateWindow", -1.1, 1.47, 7.3, 8.1, 0.8, 0.1, SVETLO),
		k("EstateRoof", -1.1, 2.3, 8.4, 8.9, 2.6, 2.2, ZLATO),
		k("EstateRoof", -1.1, 2.3, 8.9, 9.4, 1.4, 1.2, ZLATO),
		k("Chimney", -3, 2.9, 6.5, 8.2, 0.8, 0.8, TMAVY_KAMEN),
		k("ChimneyCap", -3, 2.9, 8.2, 8.45, 1, 1, OBRUC),
		k("FlagPole", -1.1, 2.3, 9.4, 11, 0.2, 0.2, OBRUC),
		k("Flag", -0.45, 2.3, 10.2, 11, 1.1, 0.15, KVET),
		-- Vetrny mlyn: lopaty jsou pred vezi, vysoko nad polem
		k("MillTower", 2.3, 2.5, 0, 3.4, 2.1, 1.8, SILO, true),
		k("MillTower", 2.3, 2.5, 3.4, 6.8, 1.7, 1.5, BILA),
		k("MillDoor", 2.3, 1.57, 0, 1.6, 0.8, 0.1, TMAVE_DREVO),
		k("MillCap", 2.3, 2.5, 6.8, 7.3, 2.1, 1.9, BRIDLICE),
		k("MillCap", 2.3, 2.5, 7.3, 7.8, 1.3, 1.2, BRIDLICE),
		k("MillAxle", 2.3, 1.5, 5.8, 6.3, 0.5, 0.6, OBRUC),
		k("MillSail", 2.3, 1.2, 4.35, 7.75, 0.6, 0.15, KREM),
		k("MillSail", 2.3, 1.18, 5.75, 6.35, 3.3, 0.15, KREM),
	},
}
Uroda.UROVNI = #DOMKY

-- Kolik dilu ma domecek dane urovne
function Uroda.diluDomku(uroven: number): number
	return #DOMKY[math.clamp(uroven, 1, #DOMKY)]
end

-- Kusy na desce pole. misto = stred farmy na povrchu travy.
local function slozit(rodic: Instance, misto: CFrame, kusy: { Kus })
	for _, kus in kusy do
		local cf = misto * CFrame.new(kus.x, Uroda.VRCH_ZAHONU + (kus.y0 + kus.y1) / 2, kus.z)
		local p = Studs.dil(rodic, kus.jmeno, cf, Vector3.new(kus.sx, kus.y1 - kus.y0, kus.sz), kus.barva)
		p.CanCollide = kus.pevny
		p.CanTouch = false
		p.CanQuery = false
	end
end

-- Kusy vedle domku a oblouk nad brankou. x a z jsou uz primo v mistnich souradnicich farmy.
local JABLKO = rgb(222, 58, 62)
local LISTI = rgb(86, 170, 76)
local LISTI2 = rgb(66, 146, 66)

-- Dvur vedle domku: s kazdym zvetsenim pozemku tam vyroste neco jineho. x, z = stred volneho mista.
local function dvur(cislo: number, x: number, z: number): { Kus }
	if cislo == 1 then
		-- Baliky slamy
		return {
			k("HayBale", x, z + 0.5, 0, 1, 1.2, 1.5, SLAMA), k("HayBand", x, z + 0.5, 0, 1.04, 1.26, 0.2, SUD),
			k("HayBale", x, z - 0.75, 0, 0.9, 1.2, 0.9, SLAMA), k("HayBale", x, z + 0.4, 1, 1.9, 1, 1.2, SLAMA), k("HayBand", x, z + 0.4, 1, 1.94, 1.06, 0.2, SUD),
		}
	elseif cislo == 2 then
		-- Studna se striskou a vedrem
		return {
			k("WellRing", x, z, 0, 1.1, 2.1, 2.1, KAMEN, true), k("WellWater", x, z, 1.1, 1.16, 1.4, 1.4, rgb(70, 160, 232)),
			k("WellPost", x - 0.9, z, 1.1, 3.4, 0.25, 0.25, TMAVE_DREVO), k("WellPost", x + 0.9, z, 1.1, 3.4, 0.25, 0.25, TMAVE_DREVO),
			k("WellBeam", x, z, 2.9, 3.1, 1.8, 0.2, TMAVE_DREVO), k("WellRope", x, z, 2.1, 2.9, 0.1, 0.1, KREM), k("WellBucket", x, z, 1.5, 2.1, 0.6, 0.6, SUD),
			k("WellRoof", x, z, 3.4, 3.8, 2.6, 2.4, TASKY), k("WellRoof", x, z, 3.8, 4.2, 2.6, 1.3, TASKY),
		}
	elseif cislo == 3 then
		-- Jablon s bednou jablek a ulem
		return {
			k("AppleTrunk", x, z + 0.2, 0, 3.2, 0.9, 0.9, TMAVE_DREVO, true), k("AppleLeaves", x, z + 0.2, 2.8, 4.6, 3.8, 3.2, LISTI2),
			k("AppleLeaves", x, z + 0.2, 4.6, 6, 2.8, 2.4, LISTI), k("AppleLeaves", x, z + 0.2, 6, 6.8, 1.5, 1.3, LISTI),
			k("Apple", x - 1.3, z - 1.45, 3.2, 3.75, 0.5, 0.5, JABLKO), k("Apple", x + 0.7, z - 1.45, 3.9, 4.45, 0.5, 0.5, JABLKO),
			k("Apple", x + 1.95, z, 3.3, 3.85, 0.5, 0.5, JABLKO), k("Apple", x - 0.3, z - 1.05, 5, 5.5, 0.5, 0.5, JABLKO),
			k("AppleCrate", x - 1.2, z - 1, 0, 0.8, 1.1, 1.1, BEDNA), k("Apple", x - 1.4, z - 1, 0.8, 1.15, 0.4, 0.4, JABLKO), k("Apple", x - 1, z - 0.8, 0.8, 1.15, 0.4, 0.4, JABLKO),
			k("Hive", x + 1.3, z - 0.9, 0, 0.5, 1, 1, BILA), k("Hive", x + 1.3, z - 0.9, 0.5, 1, 1.1, 1.1, ZLATO), k("Hive", x + 1.3, z - 0.9, 1, 1.5, 0.8, 0.8, ZLATO),
		}
	end
	-- Sklenik (stena je pruhledna, viz Uroda.domek)
	local kusy = {
		k("GreenhouseBase", x, z, 0, 0.6, 4.8, 3.2, KAMEN, true), k("GlassWall", x, z, 0.6, 3.4, 4.5, 2.9, SKLO),
		k("GreenhouseRoof", x, z, 3.4, 3.7, 4.9, 3.3, BILA), k("GlassRoof", x, z, 3.7, 4.5, 4.4, 2.2, SKLO), k("GreenhouseRidge", x, z, 4.5, 4.75, 4.7, 0.5, ZLATO),
		k("GreenhousePlant", x - 1.3, z, 0.6, 2.4, 0.9, 1.6, LISTI), k("GreenhousePlant", x, z, 0.6, 1.9, 0.9, 1.6, KVET), k("GreenhousePlant", x + 1.3, z, 0.6, 2.6, 0.9, 1.6, LISTI2),
		k("GreenhouseDoor", x, z - 1.5, 0.6, 2.9, 1.1, 0.12, BILA),
	}
	for _, sx in { -2.25, 2.25 } do
		for _, sz in { -1.45, 1.45 } do
			table.insert(kusy, k("GreenhousePost", x + sx, z + sz, 0.6, 3.4, 0.25, 0.25, BILA))
		end
	end
	return kusy
end

-- Oblouk nad brankou od tretiho zvetseni: dreveny, s kvetinami, zlaty s hvezdou
local function brana(cislo: number, z: number): { Kus }
	local barva = if cislo >= 4 then ZLATO elseif cislo == 3 then BILA else TMAVE_DREVO
	local kusy = {
		k("GatePost", -1.9, z, -0.4, 5.4, 0.6, 0.6, barva), k("GatePost", 1.9, z, -0.4, 5.4, 0.6, 0.6, barva),
		k("GateBeam", 0, z, 5.4, 5.95, 5, 0.7, barva), k("GateSign", 0, z - 0.1, 5.95, 7, 2.6, 0.4, CERVENA), k("GateCrop", 0, z - 0.35, 6.15, 6.8, 0.8, 0.2, ZLATO),
	}
	if cislo >= 3 then
		for i, x in { -2.3, -1.2, 1.2, 2.3 } do
			table.insert(kusy, k("GateLeaves", x, z, 5.95, 6.4, 0.9, 0.9, LISTI))
			table.insert(kusy, k("GateFlower", x, z - 0.4, 6, 6.4, 0.4, 0.3, if i % 2 == 0 then KVET else SVETLO))
		end
	end
	if cislo >= 4 then
		table.insert(kusy, k("GateStar", 0, z, 7, 7.5, 1.2, 0.4, ZLATO))
		table.insert(kusy, k("GateStar", 0, z, 7.5, 8, 0.5, 0.4, ZLATO))
	end
	return kusy
end

-- Domecek farmy dane urovne. misto = stred farmy na povrchu travy, stoji na desce pole.
-- strana = strana pozemku: domek je podle ni vetsi a pribude dvur s brankou. Bez ni jen holy domek (obrazek v okne).
function Uroda.domek(rodic: Instance, misto: CFrame, uroven: number, strana: number?)
	local plan = Uroda.plan(strana)
	local m = plan.dum
	for _, kus in DOMKY[math.clamp(uroven, 1, #DOMKY)] do
		local cf = misto * CFrame.new(kus.x * m + plan.dx, Uroda.VRCH_ZAHONU + (kus.y0 + kus.y1) / 2 * m, kus.z * m + plan.dz)
		local p = Studs.dil(rodic, kus.jmeno, cf, Vector3.new(kus.sx, kus.y1 - kus.y0, kus.sz) * m, kus.barva)
		p.CanCollide, p.CanTouch, p.CanQuery = kus.pevny, false, false
	end
	local cislo = (plan.strana - 8) // 2
	if cislo >= 1 then
		local vpravo = plan.strana / 2 - 0.6
		slozit(rodic, misto, dvur(cislo, vpravo - plan.dz, (plan.domekOd + vpravo) / 2))
	end
	if cislo >= 2 then
		slozit(rodic, misto, brana(cislo, 0.35 - plan.strana / 2))
	end
	for _, dil in rodic:GetChildren() do
		if dil:IsA("BasePart") and string.sub(dil.Name, 1, 5) == "Glass" then
			dil.Transparency = 0.55
			dil.Material = Enum.Material.SmoothPlastic
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Farma v prestavbe
---------------------------------------------------------------------------------------------------

local PLEVEL = { rgb(74, 132, 58), rgb(96, 154, 66), rgb(58, 112, 54), rgb(120, 168, 74) }

-- Trs plevele: vysoka trava s par kvitky. zeme = kde vyrusta.
function Uroda.trs(zeme: CFrame, cislo: number): Model
	local model = Instance.new("Model")
	for i = 1, 9 do
		local uhel = i * 2.4 + cislo
		local dal = 0.18 + 0.1 * i
		local vyska = 1.3 + ((i * 7 + cislo * 3) % 5) * 0.32
		local cf = zeme * CFrame.new(math.cos(uhel) * dal, vyska / 2 - 0.1, math.sin(uhel) * dal) * CFrame.Angles(math.sin(uhel) * 0.22, uhel, -math.cos(uhel) * 0.22)
		ozdoba(Studs.dil(model, "Blade", cf, Vector3.new(0.34, vyska, 0.34), PLEVEL[(i + cislo) % #PLEVEL + 1]))
	end
	for i = 1, 2 do
		local x, z = (i - 1.5) * 1.1, if cislo % 2 == 0 then 0.4 else -0.5
		ozdoba(Studs.dil(model, "Weed", zeme * CFrame.new(x, 1, z), Vector3.new(0.16, 2, 0.16), PLEVEL[3]))
		ozdoba(Studs.dil(model, "WeedFlower", zeme * CFrame.new(x, 2.1, z), Vector3.new(0.5, 0.36, 0.5), if (i + cislo) % 2 == 0 then rgb(250, 214, 92) else rgb(206, 170, 232)))
	end
	model.WorldPivot = zeme
	return model
end

-- Zarostla prvni farma (urovne 1): misto radku drn, popinave rostliny na domku a mech na strese
function Uroda.zarostla(rodic: Instance, misto: CFrame)
	local kusy: { Kus } = {
		k("Turf", 0, -1.2, 0, 0.12, 7.2, 4.6, PLEVEL[1]), k("Turf", -1.6, -1.8, 0.12, 0.24, 2.6, 2.2, PLEVEL[2]), k("Turf", 1.9, -0.6, 0.12, 0.24, 2.4, 2.6, PLEVEL[4]),
		k("Vines", -2.6, 0.82, 0, 2.6, 0.9, 0.16, PLEVEL[3]), k("Vines", -1.9, 0.8, 0, 1.4, 0.7, 0.2, PLEVEL[2]), k("Vines", 2.5, 0.82, 0, 1.9, 1, 0.16, PLEVEL[1]),
		k("Bush", -3.1, 1.6, 0, 1.3, 1.1, 1.5, PLEVEL[2]), k("Bush", 3.1, 2.4, 0, 1.6, 1.1, 1.8, PLEVEL[3]), k("Bush", 3, 0.4, 0, 0.9, 0.9, 0.9, PLEVEL[4]),
		k("OldPlank", 1, -3, 0.12, 0.3, 2.2, 0.5, PRKNA),
	}
	slozit(rodic, misto, kusy)
end

local VYSTRAHA = rgb(255, 196, 40)
local CERNA = rgb(48, 46, 58)

-- Pole je rozkopane a branka zahrazena: dokud se stavi, neseje se ani nesklizi
function Uroda.staveniste(rodic: Instance, misto: CFrame, strana: number?)
	local plan = Uroda.plan(strana)
	local kraj, m = plan.strana / 2, plan.vybava
	local kusy: { Kus } = {}
	-- Hromady hliny misto radku
	for i, x in plan.radky do
		local z = plan.stredZ + (if i % 2 == 0 then 0.9 else -0.7) * m
		table.insert(kusy, k("DirtPile", x, z, 0, 0.45, 1.9, 1.9 * m, rgb(128, 90, 58)))
		table.insert(kusy, k("DirtPile", x, z, 0.45, 0.85 + 0.2 * (i % 2), 1.1, 1.1 * m, rgb(150, 108, 70)))
	end
	-- Prkna a cihly na stavbu
	local px, pz = plan.radky[1], plan.predek + 0.9
	for i = 0, 2 do
		table.insert(kusy, k("Planks", px, pz, i * 0.28, i * 0.28 + 0.24, 1.9 - i * 0.25, 1, PRKNA))
	end
	local cx = plan.radky[#plan.radky]
	table.insert(kusy, k("Bricks", cx, pz, 0, 0.55, 1.6, 1, CERVENA))
	table.insert(kusy, k("Bricks", cx - 0.2, pz, 0.55, 1.1, 1, 0.9, CERVENA))
	-- Kuzely v rozich pole
	for _, sx in { -1, 1 } do
		local x, z = sx * (kraj - 0.95), plan.domekOd - 0.9
		table.insert(kusy, k("Cone", x, z, 0, 0.15, 0.9, 0.9, CERNA))
		table.insert(kusy, k("Cone", x, z, 0.15, 0.6, 0.6, 0.6, rgb(255, 122, 40)))
		table.insert(kusy, k("Cone", x, z, 0.6, 0.8, 0.45, 0.45, BILA))
		table.insert(kusy, k("Cone", x, z, 0.8, 1.2, 0.3, 0.3, rgb(255, 122, 40)))
	end
	-- Zavora pres branku: pruhovane brevno na dvou kozach
	local bz = -kraj + 0.35
	for _, x in { -1.3, 1.3 } do
		table.insert(kusy, k("BarrierLeg", x, bz, -0.4, 2.6, 0.3, 0.5, CERNA))
		table.insert(kusy, k("BarrierLamp", x, bz, 2.6, 3, 0.45, 0.45, rgb(255, 150, 40)))
	end
	for i = 0, 5 do
		table.insert(kusy, k("Barrier", -1.75 + i * 0.7, bz - 0.2, 0.35, 0.85, 0.7, 0.25, if i % 2 == 0 then VYSTRAHA else CERNA))
		table.insert(kusy, k("Barrier", -1.75 + i * 0.7, bz - 0.2, 1.7, 2.2, 0.7, 0.25, if i % 2 == 0 then CERNA else VYSTRAHA))
	end
	slozit(rodic, misto, kusy)
	for _, dil in rodic:GetChildren() do
		if dil.Name == "BarrierLamp" and dil:IsA("BasePart") then
			dil.Material = Enum.Material.Neon
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Vybava farmy (24. 12.): co si hrac na farmu dokoupil, je na ni i videt
---------------------------------------------------------------------------------------------------

local MODRA = rgb(70, 150, 230)
local TRUBKA = rgb(120, 136, 156)
local KOMPOST = rgb(84, 56, 38)
local PLATNO = rgb(222, 196, 140)
local KOSILE = rgb(206, 70, 62)
local KABAT = rgb(98, 76, 190)
local VRANA = rgb(44, 46, 60)

-- Stoji v mezerach mezi radky (x = -1,2 a 1,2), na volnem predku prostredniho radku a za pravou rostlinou.
-- Vsechno zustava nad deskou 8 x 8 a nic nekoliduje. Stupen je cely obrazek, ne pridavek k nizsimu.
local VYBAVA: { [string]: { { Kus } } } = { -- x a z jsou od mista vybavy (Plan.kompost, Plan.strasak)
	puda = {
		{
			k("Compost", 0, 0, 0.3, 0.65, 1.4, 1, KOMPOST),
			k("Compost", 0, 0, 0.65, 0.95, 0.8, 0.6, KOMPOST),
		},
		{
			k("CompostCrate", 0, 0, 0.3, 1, 1.6, 1.1, BEDNA),
			k("Compost", 0, 0, 1, 1.25, 1.3, 0.8, KOMPOST),
			k("Sprout", 0.3, 0, 1.25, 1.65, 0.3, 0.3, ZELEN),
		},
		{
			k("CompostCrate", 0, 0, 0.3, 1.1, 1.8, 1.2, BEDNA),
			k("CompostTrim", 0, 0, 1.1, 1.25, 1.9, 1.3, ZLATO),
			k("Compost", 0, 0, 1.25, 1.5, 1.4, 0.8, KOMPOST),
			k("Sprout", -0.45, 0, 1.5, 2, 0.25, 0.25, ZELEN),
			k("Flower", -0.45, 0, 2, 2.35, 0.5, 0.5, KVET),
			k("Sprout", 0.4, 0, 1.5, 1.8, 0.25, 0.25, ZELEN),
			k("Flower", 0.4, 0, 1.8, 2.15, 0.5, 0.5, SVETLO),
		},
	},
	strasak = {
		{
			k("ScarecrowPole", 0, 0, 0.3, 2.1, 0.25, 0.25, KUL),
			k("ScarecrowArms", 0, 0, 1.5, 1.75, 1.7, 0.25, KUL),
			k("ScarecrowHead", 0, 0, 2.1, 2.7, 0.6, 0.6, PLATNO),
			k("ScarecrowHat", 0, 0, 2.7, 2.95, 1, 0.9, BEDNA),
		},
		{
			k("ScarecrowPole", 0, 0, 0.3, 1.1, 0.25, 0.25, KUL),
			k("ScarecrowShirt", 0, 0, 1.1, 2.1, 0.9, 0.5, KOSILE),
			k("ScarecrowArms", 0, 0, 1.65, 2, 1.9, 0.4, KOSILE),
			k("ScarecrowHead", 0, 0, 2.1, 2.8, 0.7, 0.7, PLATNO),
			k("ScarecrowHat", 0, 0, 2.8, 3, 1.3, 1.1, SLAMA),
			k("ScarecrowHat", 0, 0, 3, 3.4, 0.7, 0.6, SLAMA),
		},
		{
			k("ScarecrowPole", 0, 0, 0.3, 1.1, 0.3, 0.3, KUL),
			k("ScarecrowCoat", 0, 0, 1.1, 2.4, 1, 0.6, KABAT),
			k("ScarecrowButton", 0, -0.33, 1.5, 1.7, 0.2, 0.1, ZLATO),
			k("ScarecrowButton", 0, -0.33, 1.95, 2.15, 0.2, 0.1, ZLATO),
			k("ScarecrowArms", 0, 0, 1.95, 2.3, 2, 0.45, KABAT),
			k("ScarecrowHead", 0, 0, 2.4, 3.1, 0.75, 0.75, PLATNO),
			k("ScarecrowHat", 0, 0, 3.1, 3.3, 1.4, 1.1, ZLATO),
			k("ScarecrowHat", 0, 0, 3.3, 3.9, 0.75, 0.65, ZLATO),
			k("Crow", -0.7, 0, 2.3, 2.75, 0.4, 0.55, VRANA),
			k("CrowBeak", -0.7, -0.35, 2.45, 2.6, 0.15, 0.2, ZLATO),
		},
	},
}

-- Zavlaha podle rozvrzeni: postrikovac v kazde druhe mezere, potom v kazde i s trubkou, nakonec mosty pres cele pole
local function zavlaha(plan: Plan, stupen: number): { Kus }
	local kusy: { Kus } = {}
	local n = #plan.mezery
	if stupen >= 3 then
		local sirka = plan.strana - 1.2
		for _, posun in if plan.strana >= 14 then { -0.25, 0.25 } else { 0 } do
			local z = plan.stredZ + 0.1 + posun * plan.delka
			table.insert(kusy, k("SprinklerPole", plan.mezery[1], z, 0, 3.9, 0.35, 0.35, ZLATO))
			table.insert(kusy, k("SprinklerPole", plan.mezery[n], z, 0, 3.9, 0.35, 0.35, ZLATO))
			table.insert(kusy, k("SprinklerBeam", 0, z, 3.9, 4.2, sirka, 0.4, MODRA))
			for _, x in plan.radky do
				table.insert(kusy, k("SprinklerHead", x, z, 3.5, 3.9, 0.6, 0.6, TRUBKA))
			end
			table.insert(kusy, k("SprinklerTank", 0, z, 4.2, 5, 1.4, 1.1, MODRA))
			table.insert(kusy, k("SprinklerBand", 0, z, 4.5, 4.7, 1.5, 1.2, ZLATO))
		end
		return kusy
	end
	for i, x in plan.mezery do
		if stupen >= 2 then
			table.insert(kusy, k("SprinklerPipe", x, plan.stredZ, 0, 0.2, 0.25, plan.delka - 0.2, TRUBKA))
		elseif i % 2 == 0 then
			continue
		end
		local vrch, sirka = if stupen >= 2 then 2.7 else 2.5, if stupen >= 2 then 1.3 else 1
		table.insert(kusy, k("SprinklerPole", x, plan.stredZ + 0.5, 0, vrch, 0.3, 0.3, TRUBKA))
		table.insert(kusy, k("SprinklerHead", x, plan.stredZ + 0.5, vrch, vrch + 0.3, sirka, 0.35, MODRA))
	end
	return kusy
end

-- Kapky z postrikovace. V nahledech (ViewportFrame) se castice nekresli, vadit tam nemuzou.
local function kapky(hlavice: Instance, stupen: number, hlavic: number)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Name = "Water"
	zdroj.Color = ColorSequence.new(rgb(150, 214, 255))
	zdroj.Size = NumberSequence.new(0.14)
	zdroj.Transparency = NumberSequence.new(0.2, 0.7)
	zdroj.Lifetime = NumberRange.new(0.5, 0.8)
	zdroj.Rate = (4 + 2 * stupen) * math.min(1, 3 / hlavic)
	zdroj.Speed = NumberRange.new(2, 3.5)
	zdroj.EmissionDirection = Enum.NormalId.Bottom
	zdroj.SpreadAngle = Vector2.new(55, 55)
	zdroj.Acceleration = Vector3.new(0, -9, 0)
	zdroj.Parent = hlavice
end

-- Vybava jedne farmy. farma = zaznam ze zahony (stupne v polich kropeni, puda a strasak).
-- obri = na poli roste obri plodina: postrikovac a kompost jsou pod ni a nekresli se. jen = id jedine vybavy.
function Uroda.vybava(rodic: Instance, misto: CFrame, farma: any, obri: boolean?, jen: string?, strana: number?)
	local plan = Uroda.plan(strana)
	for _, v in Plodiny.VYBAVA do
		local id = v.id
		local stupen = Plodiny.stupen(farma, id)
		if stupen == 0 or (jen and jen ~= id) or (obri and id ~= "strasak") then
			continue
		end
		if id == "kropeni" then
			slozit(rodic, misto, zavlaha(plan, stupen))
			local hlavice: { Instance } = {}
			for _, dil in rodic:GetChildren() do
				if dil.Name == "SprinklerHead" then
					table.insert(hlavice, dil)
				end
			end
			for _, dil in hlavice do
				kapky(dil, stupen, #hlavice)
			end
		elseif VYBAVA[id] then
			local kde, m = if id == "puda" then plan.kompost else plan.strasak, plan.vybava
			local kusy: { Kus } = {}
			for _, kus in VYBAVA[id][stupen] or {} do
				table.insert(kusy, k(kus.jmeno, kde.X + kus.x * m, kde.Z + kus.z * m, kus.y0 * m, kus.y1 * m, kus.sx * m, kus.sz * m, kus.barva))
			end
			slozit(rodic, misto, kusy)
		end
	end
end

return Uroda
