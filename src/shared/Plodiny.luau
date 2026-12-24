--!strict
-- Plodiny na farme (den 9): za zlato se zasadi, po case da jidlo.
export type Plodina = {
	id: string,
	jmeno: string, -- anglicky, vidi ho hrac
	barva: Color3,
	cena: number, -- zlato za zasazeni
	cas: number, -- sekundy rustu
	jidlo: number, -- kolik jidla da sklizen
	uroven: number, -- od ktere urovne farmy jde zasadit (1 az Plodiny.NEJVIC_UROVEN)
}

local Config = require(script.Parent.Config)

local Plodiny = {}

Plodiny.POCET_POLI = 4

Plodiny.SEZNAM = {
	{ id = "bobule", jmeno = "Berries", barva = Color3.fromRGB(200, 60, 110), cena = 10, cas = 20, jidlo = 25, uroven = 1 },
	{ id = "meloun", jmeno = "Melon", barva = Color3.fromRGB(90, 190, 90), cena = 40, cas = 90, jidlo = 150, uroven = 2 },
	{ id = "dyne", jmeno = "Pumpkin", barva = Color3.fromRGB(240, 150, 40), cena = 150, cas = 300, jidlo = 700, uroven = 3 },
	{ id = "kukurice", jmeno = "Corn", barva = Color3.fromRGB(250, 208, 64), cena = 400, cas = 600, jidlo = 2100, uroven = 4 },
	{ id = "hvezda", jmeno = "Starfruit", barva = Color3.fromRGB(176, 120, 255), cena = 1000, cas = 1200, jidlo = 6000, uroven = 5 },
} :: { Plodina }

-- Urovne farmy (zadani autora 20. 12.): farma je domecek, vylepsenim odemyka dalsi plodiny
Plodiny.NEJVIC_UROVEN = #Config.FARMA.VYLEPSENI + 1

local podleId: { [string]: Plodina } = {}
for _, plodina in Plodiny.SEZNAM do
	podleId[plodina.id] = plodina
end

-- Kde lezi zahon profilu z doby pred volnou stavbou (vzhledem k povrchu travy). Puvodni mista vpravo od spawnu
-- zabral 20. 12. hrad, proto jsou zahony hned za nim: mimo cestu, hrad i stare pevne vybehy.
local STARE_ZAHONY = { Vector3.new(19, 0, -22), Vector3.new(28, 0, -22), Vector3.new(10, 0, -22), Vector3.new(19, 0, -31) }

function Plodiny.misto(pole: number): Vector3
	return STARE_ZAHONY[(pole - 1) % #STARE_ZAHONY + 1]
end

-- Vzacna uroda (24. 12.): obri nebo zlata plodina. Je zapsana rovnou v poli `plodina` profilu za znamenkem
-- plus ("dyne+zlata"), takze nepotrebuje nove pole a stare profily plati. Losuje ji server pri zasazeni.
export type Vzacna = { SANCE: number, NASOBEK: number }
Plodiny.VZACNE = (Config.FARMA.VZACNE :: any) :: { [string]: Vzacna }

-- "dyne+zlata" -> "dyne", "zlata"; "dyne" -> "dyne", nil
function Plodiny.rozlozit(zapis: string): (string, string?)
	local id, vzacna = string.match(zapis, "^(%a+)%+(%a+)$")
	if id and vzacna and Plodiny.VZACNE[vzacna] then
		return id, vzacna
	end
	return zapis, nil
end

function Plodiny.zapsat(id: string, vzacna: string?): string
	return if vzacna then `{id}+{vzacna}` else id
end

-- los = nahodne cislo 0 az 1. Vraci druh vzacne urody, nebo nil (vetsinou).
function Plodiny.vylosovat(los: number): string?
	if los < Plodiny.VZACNE.zlata.SANCE then
		return "zlata"
	elseif los < Plodiny.VZACNE.zlata.SANCE + Plodiny.VZACNE.obri.SANCE then
		return "obri"
	end
	return nil
end

-- Najde plodinu podle id i podle zapisu z pole farmy (vcetne vzacne)
function Plodiny.najit(id: string): Plodina?
	return podleId[(Plodiny.rozlozit(id))]
end

-- Uroven farmy z profilu nebo ze stavu, ktery dostal klient. Farma ulozena pred urovnemi pole
-- `uroven` nema a plati pro ni STARA_UROVEN, at hrac neprijde o plodiny, ktere uz sazel.
function Plodiny.urovenFarmy(farma: { uroven: number? }?): number
	local uroven = if farma then farma.uroven else nil
	if typeof(uroven) ~= "number" or uroven ~= uroven then
		return Config.FARMA.STARA_UROVEN
	end
	return math.clamp(math.floor(uroven), 1, Plodiny.NEJVIC_UROVEN)
end

-- Cena vylepseni farmy z urovne `uroven` o jednu vys. nil = uz je na nejvyssi.
function Plodiny.cenaVylepseni(uroven: number): number?
	return Config.FARMA.VYLEPSENI[uroven]
end

-- Jde plodina zasadit na farme teto urovne?
function Plodiny.odemcena(plodina: Plodina, uroven: number): boolean
	return plodina.uroven <= uroven
end

-- Plodina, kterou uroven odemkne (kazda uroven jednu)
function Plodiny.odemyka(uroven: number): Plodina?
	for _, plodina in Plodiny.SEZNAM do
		if plodina.uroven == uroven then
			return plodina
		end
	end
	return nil
end

---------------------------------------------------------------------------------------------------
-- Vybava farmy (zadani autora 22. 12.: "dalsi upgrady na farmu"). Kazda farma ma vlastni stupne v polich
-- `kropeni`, `puda` a `strasak` sveho zaznamu v profilu (zahony[i]). Chybejici pole = 0 (nic nekoupeno).
-- O cene, case, jidle i nahode rozhoduje server, klient stejnymi funkcemi jen pocita, co ukaze.
---------------------------------------------------------------------------------------------------

export type Vybaveni = { id: string, ceny: { number }, ucinek: { number } }

Plodiny.VYBAVA = {
	{ id = "kropeni", ceny = Config.FARMA.KROPENI.CENY, ucinek = Config.FARMA.KROPENI.CAS },
	{ id = "puda", ceny = Config.FARMA.PUDA.CENY, ucinek = Config.FARMA.PUDA.JIDLO },
	{ id = "strasak", ceny = Config.FARMA.STRASAK.CENY, ucinek = Config.FARMA.STRASAK.SANCE },
} :: { Vybaveni }

local vybavaPodleId: { [string]: Vybaveni } = {}
for _, v in Plodiny.VYBAVA do
	vybavaPodleId[v.id] = v
end

function Plodiny.vybaveni(id: string): Vybaveni?
	return vybavaPodleId[id]
end

-- Koupeny stupen vybavy na farme (0 = nic). farma = zaznam ze zahony (profil i stav na klientovi).
function Plodiny.stupen(farma: any, id: string): number
	local v = vybavaPodleId[id]
	local hodnota = if v and typeof(farma) == "table" then farma[id] else nil
	if not v or typeof(hodnota) ~= "number" or hodnota ~= hodnota then
		return 0
	end
	return math.clamp(math.floor(hodnota), 0, #v.ceny)
end

-- Cena dalsiho stupne (nil = uz je nejvyssi, nebo takova vybava neni)
function Plodiny.cenaVybavy(farma: any, id: string): number?
	local v = vybavaPodleId[id]
	return if v then v.ceny[Plodiny.stupen(farma, id) + 1] else nil
end

-- Jakou uroven domku potrebuje dalsi stupen vybavy
function Plodiny.urovenProVybavu(farma: any, id: string): number
	return Plodiny.stupen(farma, id) + 1
end

-- Ucinek stupne: nasobek casu, nasobek jidla, nebo sance (stupen 0 = bez ucinku)
function Plodiny.ucinek(id: string, stupen: number): number
	local v = vybavaPodleId[id]
	return (if v then v.ucinek[stupen] else nil) or (if id == "strasak" then 0 else 1)
end

-- Jak dlouho plodina roste na teto farme (sekundy)
function Plodiny.cas(plodina: Plodina, farma: any): number
	return math.max(1, math.ceil(plodina.cas * Plodiny.ucinek("kropeni", Plodiny.stupen(farma, "kropeni"))))
end

-- Kolik jidla da jedna sklizen na teto farme (bez passu a bez strasaka). vzacna = "obri", "zlata" nebo nil.
function Plodiny.sklizen(plodina: Plodina, farma: any, vzacna: string?): number
	local popis = if vzacna then Plodiny.VZACNE[vzacna] else nil
	return math.floor(plodina.jidlo * Plodiny.ucinek("puda", Plodiny.stupen(farma, "puda")) + 0.5) * (if popis then popis.NASOBEK else 1)
end

-- Sance, ze sklizen bude dvojita (0 az 1)
function Plodiny.sanceDvojite(farma: any): number
	return Plodiny.ucinek("strasak", Plodiny.stupen(farma, "strasak"))
end

return Plodiny
