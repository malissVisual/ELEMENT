--!strict
-- Plodiny na farme (den 9): za zlato se zasadi, po case da jidlo.
export type Plodina = {
	id: string,
	jmeno: string, -- anglicky, vidi ho hrac
	barva: Color3,
	cena: number, -- zlato za zasazeni
	cas: number, -- sekundy rustu
	jidlo: number, -- kolik jidla da sklizen
}

local Plodiny = {}

Plodiny.POCET_POLI = 4

Plodiny.SEZNAM = {
	{ id = "bobule", jmeno = "Berries", barva = Color3.fromRGB(200, 60, 110), cena = 10, cas = 20, jidlo = 15 },
	{ id = "meloun", jmeno = "Melon", barva = Color3.fromRGB(90, 190, 90), cena = 40, cas = 90, jidlo = 70 },
	{ id = "dyne", jmeno = "Pumpkin", barva = Color3.fromRGB(240, 150, 40), cena = 150, cas = 300, jidlo = 300 },
} :: { Plodina }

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

return Plodiny
