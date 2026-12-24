--!strict
-- Seznam tvoru (den 5): 10 druhu, elementy, sila, vydelek.
-- Zakladni 4 druhy se kupuji jako vajicka, 6 krizencu vznikne krizenim.
local Config = require(script.Parent.Config)
local Trenink = require(script.Parent.Trenink)

export type Element = "Ohen" | "Voda" | "Zeme" | "Vzduch"

export type Druh = {
	id: string,
	jmeno: string, -- anglicky, vidi ho hrac
	elementy: { Element },
	barva: Color3,
	sila: number, -- zakladni utok
	zivoty: number,
	prijem: number, -- zlato za minutu na levelu 1
	cenaVejce: number?, -- nil = neda se koupit (jen krizenim)
	casLihnuti: number, -- sekundy
}

local Druhy = {}

Druhy.BARVY_ELEMENTU = {
	Ohen = Color3.fromRGB(240, 96, 48),
	Voda = Color3.fromRGB(64, 148, 240),
	Zeme = Color3.fromRGB(140, 110, 70),
	Vzduch = Color3.fromRGB(190, 230, 245),
}

Druhy.JMENA_ELEMENTU = {
	Ohen = "Fire",
	Voda = "Water",
	Zeme = "Earth",
	Vzduch = "Air",
}

-- Poradi, v jakem se druhy ukazuji v obchode a ve sbirce
Druhy.PORADI = {
	"ohnivy", "vodni", "zemni", "vzdusny",
	"para", "lava", "blesk", "priroda", "led", "pisek",
}

local SEZNAM: { Druh } = {
	{ id = "ohnivy", jmeno = "Cindrake", elementy = { "Ohen" }, barva = Color3.fromRGB(240, 96, 48), sila = 12, zivoty = 90, prijem = 30, cenaVejce = 50, casLihnuti = 15 },
	{ id = "vodni", jmeno = "Puddlefin", elementy = { "Voda" }, barva = Color3.fromRGB(64, 148, 240), sila = 10, zivoty = 110, prijem = 30, cenaVejce = 50, casLihnuti = 15 },
	{ id = "zemni", jmeno = "Mossback", elementy = { "Zeme" }, barva = Color3.fromRGB(120, 150, 70), sila = 9, zivoty = 130, prijem = 40, cenaVejce = 150, casLihnuti = 45 },
	{ id = "vzdusny", jmeno = "Zephyrl", elementy = { "Vzduch" }, barva = Color3.fromRGB(190, 230, 245), sila = 14, zivoty = 80, prijem = 40, cenaVejce = 150, casLihnuti = 45 },
	{ id = "para", jmeno = "Vapurr", elementy = { "Ohen", "Voda" }, barva = Color3.fromRGB(200, 200, 215), sila = 16, zivoty = 130, prijem = 90, casLihnuti = 120 },
	{ id = "lava", jmeno = "Magmaw", elementy = { "Ohen", "Zeme" }, barva = Color3.fromRGB(190, 60, 30), sila = 18, zivoty = 140, prijem = 100, casLihnuti = 150 },
	{ id = "blesk", jmeno = "Voltail", elementy = { "Ohen", "Vzduch" }, barva = Color3.fromRGB(250, 220, 60), sila = 20, zivoty = 110, prijem = 100, casLihnuti = 150 },
	{ id = "priroda", jmeno = "Bloomtail", elementy = { "Voda", "Zeme" }, barva = Color3.fromRGB(80, 190, 90), sila = 15, zivoty = 160, prijem = 100, casLihnuti = 150 },
	{ id = "led", jmeno = "Frostnip", elementy = { "Voda", "Vzduch" }, barva = Color3.fromRGB(150, 220, 250), sila = 18, zivoty = 125, prijem = 110, casLihnuti = 180 },
	{ id = "pisek", jmeno = "Dunerake", elementy = { "Zeme", "Vzduch" }, barva = Color3.fromRGB(225, 195, 120), sila = 17, zivoty = 140, prijem = 110, casLihnuti = 180 },
}

local podleId: { [string]: Druh } = {}
for _, druh in SEZNAM do
	podleId[druh.id] = druh
end

function Druhy.najit(id: string): Druh?
	return podleId[id]
end

local minimum = math.huge
for _, druh in SEZNAM do
	if druh.cenaVejce then
		minimum = math.min(minimum, druh.cenaVejce)
	end
end
Druhy.MIN_CENA = minimum

-- Zlato za minutu pro tvora na danem levelu
function Druhy.prijem(druh: Druh, level: number, trenink: Trenink.Stupne?): number
	return Trenink.pridat(druh.prijem * (1 + (level - 1) * 0.5), trenink, "zlato")
end

-- Kolik XP je potreba z daneho levelu na dalsi
function Druhy.xpNaDalsi(level: number): number
	-- Do urovne 3 jako driv, pak rychleji: kral vychazi asi po 2,5 hodine misto 1,8 (docs/Tempo a souboje)
	return math.floor(20 * level * level * math.max(1, level / 3))
end

-- Faze rustu podle urovne: 1 mlade, 2 junior, 3 dospely (hranice v Config.TVOROVE.FAZE)
function Druhy.faze(level: number): number
	local faze = 1
	for i, od in Config.TVOROVE.FAZE do
		if level >= od then
			faze = i
		end
	end
	return faze
end

-- Uroven, od ktere zacina dalsi faze. nil = mazlicek uz je dospely.
function Druhy.dalsiFaze(level: number): number?
	return Config.TVOROVE.FAZE[Druhy.faze(level) + 1]
end

-- Od ktere urovne se smi mazlicek krizit (junior)
Druhy.LEVEL_KRIZENI = Config.TVOROVE.FAZE[2]

-- Podil cesty do dalsi faze (0 az 1) vcetne rozpracovane urovne. Dospely ma 1.
function Druhy.postupFaze(level: number, xp: number): number
	local dalsi = Druhy.dalsiFaze(level)
	if not dalsi then
		return 1
	end
	local od = Config.TVOROVE.FAZE[Druhy.faze(level)]
	local kus = math.clamp(xp / Druhy.xpNaDalsi(level), 0, 1)
	return math.clamp((level - od + kus) / (dalsi - od), 0, 1)
end

-- Sila a zivoty rostou s levelem o 15 % za level
function Druhy.nasobekLevelu(level: number): number
	return 1 + (level - 1) * 0.15
end

return Druhy
