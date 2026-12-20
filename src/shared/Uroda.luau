--!strict
-- Uroda (zadani autora 20. 12.: vizualni stranka farmy): zorane pole, cedulka a plodiny ve studs
-- stylu se ctyrmi fazemi rustu a domecek farmy ve trech urovnich (kulna, stodola, statek).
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
}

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

-- Kolik dilu ma plodina na jednom zahonu v dane fazi
function Uroda.dilu(id: string, faze: number): number
	return #Uroda.MISTA * #model(id, faze)
end

-- Tri radky zorane hliny na desce zahonu. misto = stred zahonu na povrchu travy.
function Uroda.radky(rodic: Instance, misto: CFrame)
	for _, x in Uroda.RADKY do
		local cf = misto * CFrame.new(x, Uroda.VRCH_ZAHONU + Uroda.HREBEN / 2, Uroda.STRED_RADKU)
		ozdoba(Studs.dil(rodic, "Row", cf, Vector3.new(Uroda.SIRKA_RADKU, Uroda.HREBEN, Uroda.DELKA_RADKU), RADEK))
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
function Uroda.osadit(rodic: Instance, misto: CFrame, plodina: Plodiny.Plodina, faze: number)
	local zem = Uroda.VRCH_ZAHONU + Uroda.HREBEN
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

-- Tri urovne, kazda s jinym obrysem: nizka kulna s rovnou strechou, stodola se sedlovou strechou
-- a sudem, statek s kominem, silem a korouhvi. Vsechno stoji za polem (z od 1,2) a do vysky plotu
-- (1,5 nad travou) nepresahuje 3,4 studu od stredu, at se nedotyka ohradky.
local DOMKY: { { Kus } } = {
	{
		k("ShedWall", -0.3, 2.3, 0, 2.9, 3.6, 2, PRKNA, true),
		k("ShedDoor", -0.3, 1.27, 0, 2.1, 1, 0.1, TMAVE_DREVO),
		k("ShedRoof", -0.3, 2.3, 2.9, 3.2, 4.2, 2.6, SLAMA),
		k("ShedRoof", -0.3, 2.95, 3.2, 3.5, 4.2, 1.3, SLAMA),
		k("Crate", 2.5, 2.5, 0, 1.2, 1.2, 1.2, BEDNA),
		k("ToolHandle", -2.75, 1.9, 0, 2.2, 0.25, 0.25, TMAVE_DREVO),
		k("ToolHead", -2.75, 1.9, 2.2, 2.5, 0.8, 0.25, KOV),
	},
	{
		k("BarnWall", -0.7, 2.35, 0, 3, 4.6, 2.1, STODOLA, true),
		k("BarnDoor", -0.7, 1.27, 0, 2.3, 1.8, 0.1, VRATA),
		k("BarnTrim", -0.7, 1.25, 2.3, 2.55, 2.2, 0.14, KREM),
		k("BarnTrim", -0.7, 1.24, 0, 2.3, 0.14, 0.14, KREM),
		k("BarnTrim", -2.85, 1.27, 0, 3, 0.3, 0.1, KREM),
		k("BarnTrim", 1.45, 1.27, 0, 3, 0.3, 0.1, KREM),
		k("BarnRoof", -0.7, 2.35, 3, 3.45, 5.2, 2.8, SINDEL),
		k("BarnRoof", -0.7, 2.35, 3.45, 3.9, 5.2, 1.9, SINDEL),
		k("BarnRoof", -0.7, 2.35, 3.9, 4.35, 5.2, 1, SINDEL),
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
}
Uroda.UROVNI = #DOMKY

-- Kolik dilu ma domecek dane urovne
function Uroda.diluDomku(uroven: number): number
	return #DOMKY[math.clamp(uroven, 1, #DOMKY)]
end

-- Domecek farmy dane urovne. misto = stred farmy na povrchu travy, stoji na desce pole.
function Uroda.domek(rodic: Instance, misto: CFrame, uroven: number)
	for _, kus in DOMKY[math.clamp(uroven, 1, #DOMKY)] do
		local cf = misto * CFrame.new(kus.x, Uroda.VRCH_ZAHONU + (kus.y0 + kus.y1) / 2, kus.z)
		local p = Studs.dil(rodic, kus.jmeno, cf, Vector3.new(kus.sx, kus.y1 - kus.y0, kus.sz), kus.barva)
		p.CanCollide = kus.pevny
		p.CanTouch = false
		p.CanQuery = false
	end
end

return Uroda
