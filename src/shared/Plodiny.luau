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

function Plodiny.najit(id: string): Plodina?
	return podleId[id]
end

-- Uroven farmy z profilu nebo ze stavu, ktery dostal klient. Farma ulozena pred urovnemi pole
-- `uroven` nema a plati pro ni nejvyssi, at hrac neprijde o plodiny, ktere uz sazel.
function Plodiny.urovenFarmy(farma: { uroven: number? }?): number
	local uroven = if farma then farma.uroven else nil
	if typeof(uroven) ~= "number" or uroven ~= uroven then
		return Plodiny.NEJVIC_UROVEN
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

return Plodiny
