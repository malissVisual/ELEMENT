--!strict
-- Uroda (zadani autora 20. 12.: vizualni stranka farmy): zorany zahon, cedulka a plodiny ve studs
-- stylu se ctyrmi fazemi rustu. Vsechno je jen na pohled: dily nekoliduji, nejdou zasahnout mysi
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
Uroda.RADKY = { -2.4, 0, 2.4 } -- mistni X tri radku, vedou od branky dozadu
Uroda.SIRKA_RADKU = 2
Uroda.DELKA_RADKU = 6
-- Na kazdem radku roste jedna rostlina, stridave vpredu a vzadu
Uroda.MISTA = { Vector3.new(-2.4, 0, -1.3), Vector3.new(0, 0, 1.3), Vector3.new(2.4, 0, -1.3) }
-- Cedulka stoji v zadnim levem rohu a diva se k brance
Uroda.CEDULE = Vector3.new(-2.6, 0, 3)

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
		local cf = misto * CFrame.new(x, Uroda.VRCH_ZAHONU + Uroda.HREBEN / 2, 0)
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

return Uroda
