--!strict
-- Trenink v Crystal Mine (zadani autora 24. 12.): krystaly z jeskyne trvale zvedaji vlastnosti mazlicka.
-- Ciste vypocty bez instanci. O cene a vysledku rozhoduje server (Systems/Trenink), vzorce v Boj.bojovnik a
-- Druhy.prijem berou trenink jako posledni nepovinny udaj. Mazlicek ze stareho profilu trenink nema (nil).
local Trenink = {}

export type Stupne = { sila: number?, zivoty: number?, zlato: number? } -- stupen 0 az STUPNU, nil = 0

Trenink.VLASTNOSTI = { "sila", "zivoty", "zlato" }
Trenink.STUPNU = 5
Trenink.CENY = { 3, 6, 10, 15, 22 } -- krystaly za dalsi stupen
-- Pridavek za stupen: nejvys 20 % utoku a zivotu, 50 % zlata
local PODIL: { [string]: number } = { sila = 0.04, zivoty = 0.04, zlato = 0.1 }

function Trenink.jeVlastnost(vlastnost: unknown): boolean
	return typeof(vlastnost) == "string" and PODIL[vlastnost] ~= nil
end

function Trenink.stupen(trenink: Stupne?, vlastnost: string): number
	local s = if trenink then (trenink :: any)[vlastnost] else nil
	return if typeof(s) == "number" then s else 0
end

-- Cim se nasobi vlastnost mazlicka (1 = bez treninku)
function Trenink.nasobek(trenink: Stupne?, vlastnost: string): number
	return 1 + Trenink.stupen(trenink, vlastnost) * (PODIL[vlastnost] or 0)
end

-- Hodnota vlastnosti i s treninkem. Kazdy stupen prida aspon 1, jinak by mlade mazlicek zaplatil krystaly za nic (12 -> 12).
function Trenink.pridat(zaklad: number, trenink: Stupne?, vlastnost: string): number
	return math.max(math.floor(zaklad) + Trenink.stupen(trenink, vlastnost), math.floor(zaklad * Trenink.nasobek(trenink, vlastnost)))
end

-- Kolik krystalu stoji dalsi stupen, nil = uz je na konci
function Trenink.cena(trenink: Stupne?, vlastnost: string): number?
	return Trenink.CENY[Trenink.stupen(trenink, vlastnost) + 1]
end

-- Ulozeny trenink: nezname a poskozene udaje se zahodi. Bez jedineho stupne vraci nil.
function Trenink.nacist(u: unknown): Stupne?
	if typeof(u) ~= "table" then
		return nil
	end
	local vysledek: { [string]: number } = {}
	for _, vlastnost in Trenink.VLASTNOSTI do
		local s = (u :: any)[vlastnost]
		if typeof(s) == "number" and s == s and s >= 1 then
			vysledek[vlastnost] = math.min(math.floor(s), Trenink.STUPNU)
		end
	end
	return if next(vysledek) then vysledek :: any else nil
end

return Trenink
