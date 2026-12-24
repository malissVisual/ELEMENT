--!strict
-- Crystal Mine: pravidla a cisla dolu v jeskyni na konci Farmlandu (napad autora 24. 12.). Vzhled je v Shared.Hora,
-- server v Systems/Dul, jiskry a rozsypani zavory v Controllers/Dul.
-- Dul otevre koupe parcely ZONA. Potom sam tezi: kazdou PERIODU pripravi jednu davku zlata
-- a vzacne gem, nejvys ZASOBA davek najednou, tedy 16 minut prace. Davka je pevny zaklad a kousek z toho,
-- co za minutu vydelaji mazlicci: dul tak pomuze i pozdeji, ale mazlicky ani farmu neprekona
-- (nejvys asi desetina jejich vydelku a 15 zlata za minutu navic).
local Config = require(script.Parent.Config)
local Zony = require(script.Parent.Zony)

local Dul = {}

Dul.ZONA = if Config.HRAD.X < 0 then 7 else 8 -- zadni parcela, za kterou hora stoji (Hora.UHEL)
Dul.PERIODA = 240 -- sekund na davku
Dul.ZASOBA = 4
Dul.ZAKLAD = 60
Dul.PODIL = 0.4 -- z prijmu mazlicku za minutu
Dul.STROP = 900 -- nejvys zlata v davce
Dul.SANCE_GEMU = 0.08 -- na davku, tedy asi jeden gem za 50 minut tezby

-- Je dul otevreny? zony = data.zony hrace.
function Dul.otevreno(zony: { number }): boolean
	return Zony.koupena(zony, Dul.ZONA)
end

-- Kolik davek ceka ve voziku. od = cas posledniho vybrani (data.dul).
function Dul.hotovo(od: number, ted: number): number
	return math.clamp(math.floor((ted - od) / Dul.PERIODA), 0, Dul.ZASOBA)
end

-- Za kolik sekund bude dalsi davka, 0 = vozik je plny
function Dul.zbyva(od: number, ted: number): number
	if Dul.hotovo(od, ted) >= Dul.ZASOBA then
		return 0
	end
	return Dul.PERIODA - math.max(0, ted - od) % Dul.PERIODA
end

-- Novy cas po vybrani: rozdelana davka zustane, z plneho voziku se zacina znovu
function Dul.poVybrani(od: number, ted: number): number
	local davek = Dul.hotovo(od, ted)
	return if davek >= Dul.ZASOBA then ted else od + davek * Dul.PERIODA
end

-- Zlato v jedne davce, prijem = vydelek vsech mazlicku za minutu
function Dul.davka(prijem: number): number
	return math.min(Dul.STROP, Dul.ZAKLAD + math.floor(math.max(0, prijem) * Dul.PODIL / 5) * 5)
end

-- Cas z ulozeneho profilu. Starsi profil pole nema: kdo uz parcelu ma, zacina tezit ted.
-- Cas z budoucnosti (posunute hodiny) by dul zastavil, proto se zkrati.
function Dul.nacist(ulozeny: unknown, zony: { number }, ted: number): number?
	if not Dul.otevreno(zony) then
		return nil
	end
	if typeof(ulozeny) ~= "number" or ulozeny ~= ulozeny or ulozeny < 0 then
		return ted
	end
	return math.min(ulozeny, ted)
end

return Dul
