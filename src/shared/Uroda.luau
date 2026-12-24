--!strict
-- Uroda (zadani autora 20. 12.: vizualni stranka farmy): zorane pole, cedulka a plodiny ve studs
-- stylu se ctyrmi fazemi rustu, domecek farmy v peti urovnich (kulna, stodola, statek, panske sidlo,
-- velkostatek s mlynem) a vybava farmy (kropeni, kompost a strasak, kazda ve trech stupnich).
-- Pole lezi v predni casti pudorysu farmy (u branky, -Z), domecek stoji u zadni hrany.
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
Uroda.RADKY = { -2.4, 0, 2.4 } -- mistni X tri radku, vedou od branky k domku
Uroda.SIRKA_RADKU = 2
Uroda.DELKA_RADKU = 4.2
Uroda.STRED_RADKU = -1.2 -- mistni Z stredu radku: pole saha od -3,3 po 0,9
-- Na kazdem radku roste jedna rostlina, stridave vpredu a vzadu
Uroda.MISTA = { Vector3.new(-2.4, 0, -2), Vector3.new(0, 0, -0.5), Vector3.new(2.4, 0, -2) }
-- Obri plodina (Plodiny.VZACNE) roste jedina uprostred pole, mezi cedulkou a strasakem
Uroda.MISTO_OBRA = Vector3.new(-0.2, 0, -1.5)
Uroda.MERA_OBRA = 1.9
-- Cedulka stoji na konci leveho radku pred domkem a diva se k brance
Uroda.CEDULE = Vector3.new(-2.6, 0, 0.5)
Uroda.DOMEK_OD = 0.9 -- od tohoto mistniho Z dozadu patri pudorys domku (vcetne presahu strechy)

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
function Uroda.mistaRostlin(vzacna: string?): { Vector3 }
	return if vzacna == "obri" then { Uroda.MISTO_OBRA } else Uroda.MISTA
end

-- Vyska rostliny nad hrebenem radku
function Uroda.vyska(id: string, faze: number, vzacna: string?): number
	local vrch = 0
	for _, dil in model(id, faze) do
		vrch = math.max(vrch, dil.y + dil.sy)
	end
	return vrch * (if vzacna == "obri" and faze >= Uroda.ROSTE then Uroda.MERA_OBRA else 1)
end

-- Meritko rostliny uvnitr faze, aby rostla plynule: faze zacina tak vysoka, jak skoncila ta predchozi.
-- podil = kolik casu rustu uz ubehlo (0 az 1).
function Uroda.mera(id: string, faze: number, podil: number, vzacna: string?): number
	if faze >= Uroda.ZRALA then
		return 1
	end
	local od = if faze == Uroda.SEMINKO then 0 elseif faze == Uroda.VYHONEK then Uroda.OD_VYHONKU else Uroda.OD_PLODU
	local po = if faze == Uroda.SEMINKO then Uroda.OD_VYHONKU elseif faze == Uroda.VYHONEK then Uroda.OD_PLODU else 1
	local start = if faze == Uroda.SEMINKO then 0.55 else math.clamp(Uroda.vyska(id, faze - 1) / Uroda.vyska(id, faze, vzacna), 0.4, 0.95)
	return start + (1 - start) * math.clamp((podil - od) / (po - od), 0, 1)
end

-- Kolik dilu ma plodina na jednom zahonu v dane fazi
function Uroda.dilu(id: string, faze: number): number
	return #Uroda.MISTA * #model(id, faze)
end

-- Hlina radku podle stupne vybavy "puda": cim lepsi, tim tmavsi
local BARVY_RADKU = { rgb(110, 74, 46), rgb(90, 58, 38), rgb(70, 44, 34) }

-- Tri radky zorane hliny na desce zahonu. misto = stred zahonu na povrchu travy.
function Uroda.radky(rodic: Instance, misto: CFrame, puda: number?)
	local barva = BARVY_RADKU[puda or 0] or RADEK
	for _, x in Uroda.RADKY do
		local cf = misto * CFrame.new(x, Uroda.VRCH_ZAHONU + Uroda.HREBEN / 2, Uroda.STRED_RADKU)
		ozdoba(Studs.dil(rodic, "Row", cf, Vector3.new(Uroda.SIRKA_RADKU, Uroda.HREBEN, Uroda.DELKA_RADKU), barva))
	end
end

-- Cedulka v rohu zahonu. Tabulka ma barvu toho, co na zahonu roste, na prazdnem je drevena.
function Uroda.cedule(rodic: Instance, misto: CFrame, plodina: Plodiny.Plodina?)
	local pata = misto * CFrame.new(Uroda.CEDULE + Vector3.new(0, Uroda.VRCH_ZAHONU, 0))
	ozdoba(Studs.dil(rodic, "SignPost", pata * CFrame.new(0, 1.2, 0), Vector3.new(0.4, 2.4, 0.4), KUL))
	local barva = if plodina then plodina.barva else PRKNO
	ozdoba(Studs.dil(rodic, "Sign", pata * CFrame.new(0, 1.9, -0.35), Vector3.new(1.6, 1, 0.3), barva))
end

-- Rostliny jedne plodiny v dane fazi. misto = stred zahonu na povrchu travy.
-- vzacna = "obri" (jedna velka) nebo "zlata" (zlate plody, zlatave listy a hvezda); ukaze se od faze ROSTE.
function Uroda.osadit(rodic: Instance, misto: CFrame, plodina: Plodiny.Plodina, faze: number, vzacna: string?)
	local zem = Uroda.VRCH_ZAHONU + Uroda.HREBEN
	local druh = if faze >= Uroda.ROSTE then vzacna else nil
	if druh == "obri" then
		local m = Uroda.MERA_OBRA
		for _, dil in model(plodina.id, faze) do
			local barva = if dil.barva == "plod" then plodina.barva else BARVY[dil.barva] or BARVY.list
			local cf = misto * CFrame.new(Uroda.MISTO_OBRA.X + dil.x * m, zem + (dil.y + dil.sy / 2) * m, Uroda.MISTO_OBRA.Z + dil.z * m)
			ozdoba(Studs.dil(rodic, dil.jmeno, cf, Vector3.new(dil.sx, dil.sy, dil.sz) * m, barva))
		end
		return
	elseif druh == "zlata" then
		local vrch = Uroda.vyska(plodina.id, faze)
		for _, kde in Uroda.MISTA do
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
	for _, kde in Uroda.MISTA do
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

-- Domecek farmy dane urovne. misto = stred farmy na povrchu travy, stoji na desce pole.
function Uroda.domek(rodic: Instance, misto: CFrame, uroven: number)
	slozit(rodic, misto, DOMKY[math.clamp(uroven, 1, #DOMKY)])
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
local VYBAVA: { [string]: { { Kus } } } = {
	kropeni = {
		{
			k("SprinklerPole", -1.2, -0.7, 0, 2.5, 0.25, 0.25, TRUBKA),
			k("SprinklerHead", -1.2, -0.7, 2.5, 2.8, 1, 0.3, MODRA),
		},
		{
			k("SprinklerPipe", -1.2, -1.2, 0, 0.2, 0.25, 4, TRUBKA),
			k("SprinklerPole", -1.2, -0.7, 0, 2.7, 0.3, 0.3, TRUBKA),
			k("SprinklerHead", -1.2, -0.7, 2.7, 3, 1.3, 0.35, MODRA),
			k("SprinklerPipe", 1.2, -1.2, 0, 0.2, 0.25, 4, TRUBKA),
			k("SprinklerPole", 1.2, -0.7, 0, 2.7, 0.3, 0.3, TRUBKA),
			k("SprinklerHead", 1.2, -0.7, 2.7, 3, 1.3, 0.35, MODRA),
		},
		{
			-- Zavlahovy most pres cele pole
			k("SprinklerPole", -1.2, -1.1, 0, 3.9, 0.35, 0.35, ZLATO),
			k("SprinklerPole", 1.2, -1.1, 0, 3.9, 0.35, 0.35, ZLATO),
			k("SprinklerBeam", 0, -1.1, 3.9, 4.2, 6.8, 0.4, MODRA),
			k("SprinklerHead", -2.4, -1.1, 3.5, 3.9, 0.6, 0.6, TRUBKA),
			k("SprinklerHead", 0, -1.1, 3.5, 3.9, 0.6, 0.6, TRUBKA),
			k("SprinklerHead", 2.4, -1.1, 3.5, 3.9, 0.6, 0.6, TRUBKA),
			k("SprinklerTank", 0, -1.1, 4.2, 5, 1.4, 1.1, MODRA),
			k("SprinklerBand", 0, -1.1, 4.5, 4.7, 1.5, 1.2, ZLATO),
		},
	},
	puda = {
		{
			k("Compost", 0, -2.65, 0.3, 0.65, 1.4, 1, KOMPOST),
			k("Compost", 0, -2.65, 0.65, 0.95, 0.8, 0.6, KOMPOST),
		},
		{
			k("CompostCrate", 0, -2.65, 0.3, 1, 1.6, 1.1, BEDNA),
			k("Compost", 0, -2.65, 1, 1.25, 1.3, 0.8, KOMPOST),
			k("Sprout", 0.3, -2.65, 1.25, 1.65, 0.3, 0.3, ZELEN),
		},
		{
			k("CompostCrate", 0, -2.65, 0.3, 1.1, 1.8, 1.2, BEDNA),
			k("CompostTrim", 0, -2.65, 1.1, 1.25, 1.9, 1.3, ZLATO),
			k("Compost", 0, -2.65, 1.25, 1.5, 1.4, 0.8, KOMPOST),
			k("Sprout", -0.45, -2.65, 1.5, 2, 0.25, 0.25, ZELEN),
			k("Flower", -0.45, -2.65, 2, 2.35, 0.5, 0.5, KVET),
			k("Sprout", 0.4, -2.65, 1.5, 1.8, 0.25, 0.25, ZELEN),
			k("Flower", 0.4, -2.65, 1.8, 2.15, 0.5, 0.5, SVETLO),
		},
	},
	strasak = {
		{
			k("ScarecrowPole", 2.45, 0.3, 0.3, 2.1, 0.25, 0.25, KUL),
			k("ScarecrowArms", 2.45, 0.3, 1.5, 1.75, 1.7, 0.25, KUL),
			k("ScarecrowHead", 2.45, 0.3, 2.1, 2.7, 0.6, 0.6, PLATNO),
			k("ScarecrowHat", 2.45, 0.3, 2.7, 2.95, 1, 0.9, BEDNA),
		},
		{
			k("ScarecrowPole", 2.45, 0.3, 0.3, 1.1, 0.25, 0.25, KUL),
			k("ScarecrowShirt", 2.45, 0.3, 1.1, 2.1, 0.9, 0.5, KOSILE),
			k("ScarecrowArms", 2.45, 0.3, 1.65, 2, 1.9, 0.4, KOSILE),
			k("ScarecrowHead", 2.45, 0.3, 2.1, 2.8, 0.7, 0.7, PLATNO),
			k("ScarecrowHat", 2.45, 0.3, 2.8, 3, 1.3, 1.1, SLAMA),
			k("ScarecrowHat", 2.45, 0.3, 3, 3.4, 0.7, 0.6, SLAMA),
		},
		{
			k("ScarecrowPole", 2.45, 0.3, 0.3, 1.1, 0.3, 0.3, KUL),
			k("ScarecrowCoat", 2.45, 0.3, 1.1, 2.4, 1, 0.6, KABAT),
			k("ScarecrowButton", 2.45, -0.03, 1.5, 1.7, 0.2, 0.1, ZLATO),
			k("ScarecrowButton", 2.45, -0.03, 1.95, 2.15, 0.2, 0.1, ZLATO),
			k("ScarecrowArms", 2.45, 0.3, 1.95, 2.3, 2, 0.45, KABAT),
			k("ScarecrowHead", 2.45, 0.3, 2.4, 3.1, 0.75, 0.75, PLATNO),
			k("ScarecrowHat", 2.45, 0.3, 3.1, 3.3, 1.4, 1.1, ZLATO),
			k("ScarecrowHat", 2.45, 0.3, 3.3, 3.9, 0.75, 0.65, ZLATO),
			k("Crow", 1.75, 0.3, 2.3, 2.75, 0.4, 0.55, VRANA),
			k("CrowBeak", 1.75, -0.05, 2.45, 2.6, 0.15, 0.2, ZLATO),
		},
	},
}

-- Kapky z postrikovace. V nahledech (ViewportFrame) se castice nekresli, vadit tam nemuzou.
local function kapky(hlavice: Instance, stupen: number)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Name = "Water"
	zdroj.Color = ColorSequence.new(rgb(150, 214, 255))
	zdroj.Size = NumberSequence.new(0.14)
	zdroj.Transparency = NumberSequence.new(0.2, 0.7)
	zdroj.Lifetime = NumberRange.new(0.5, 0.8)
	zdroj.Rate = 4 + 2 * stupen
	zdroj.Speed = NumberRange.new(2, 3.5)
	zdroj.EmissionDirection = Enum.NormalId.Bottom
	zdroj.SpreadAngle = Vector2.new(55, 55)
	zdroj.Acceleration = Vector3.new(0, -9, 0)
	zdroj.Parent = hlavice
end

-- Vybava jedne farmy. farma = zaznam ze zahony (stupne v polich kropeni, puda a strasak).
-- obri = na poli roste obri plodina: postrikovac a kompost jsou pod ni a nekresli se. jen = id jedine vybavy.
function Uroda.vybava(rodic: Instance, misto: CFrame, farma: any, obri: boolean?, jen: string?)
	for id, stupne in VYBAVA do
		if (jen and jen ~= id) or (obri and id ~= "strasak") then
			continue
		end
		local stupen = Plodiny.stupen(farma, id)
		local kusy = stupne[stupen]
		if kusy then
			slozit(rodic, misto, kusy)
			if id == "kropeni" then
				for _, dil in rodic:GetChildren() do
					if dil.Name == "SprinklerHead" then
						kapky(dil, stupen)
					end
				end
			end
		end
	end
end

return Uroda
