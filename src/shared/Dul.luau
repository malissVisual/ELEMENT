--!strict
-- Crystal Mine: pravidla a cisla dolu v jeskyni na konci Farmlandu (napad autora 24. 12.). Vzhled je v Shared.Hora,
-- server v Systems/Dul, jiskry a rozsypani zavory v Controllers/Dul.
-- Dul otevre koupe parcely ZONA. Potom sam tezi: kazdou PERIODU pripravi jednu davku zlata
-- a vzacne gem, nejvys ZASOBA davek najednou, tedy 16 minut prace. Davka je pevny zaklad a kousek z toho,
-- co za minutu vydelaji mazlicci: dul tak pomuze i pozdeji, ale mazlicky ani farmu neprekona
-- (nejvys asi desetina jejich vydelku a 15 zlata za minutu navic).
--
-- V sale jsou navic krystalove zily, ktere hrac kope sam (Shared.Jeskyne, Systems/Zily). Krystaly plati trenink
-- mazlicku u oltare (Shared.Trenink, Systems/Trenink). Vsech sest zil da 12 krystalu (se zlatou
-- zilou a netopyrem v prumeru 17) a dorostou za 6 az 15 minut: kdo se vraci hned, jak neco doroste, ma nejvys
-- asi 100 krystalu za hodinu. Jeden mazlicek stoji cely 168.
local Config = require(script.Parent.Config)
local Zony = require(script.Parent.Zony)

local Dul = {}

Dul.ZONA = if Config.HRAD.X < 0 then 7 else 8 -- parcela, na jejimz konci je vchod do hory (Obrys.HORA)
Dul.PERIODA = 240 -- sekund na davku
Dul.ZASOBA = 4
Dul.ZAKLAD = 60
Dul.PODIL = 0.4 -- z prijmu mazlicku za minutu
Dul.STROP = 900 -- nejvys zlata v davce
Dul.SANCE_GEMU = 0.08 -- na davku, tedy asi jeden gem za 50 minut tezby

-- Velikosti zil: kolik daji krystalu, kolik snesou uderu a za kolik sekund dorostou
Dul.VELIKOSTI = {
	{ krystalu = 1, uderu = 2, doroste = 360 },
	{ krystalu = 2, uderu = 3, doroste = 600 },
	{ krystalu = 3, uderu = 4, doroste = 900 },
}
Dul.ZILY = { 1, 1, 2, 2, 3, 3 } -- velikost podle poradi, mista jsou v Shared.Jeskyne
Dul.VZACNA = 3 -- zlata zila da trikrat tolik
-- Krystalovy netopyr: po vytezeni zily obcas vyleti a hrac ho chyta. Skoku x cekani = jak dlouho v jeskyni zustane.
Dul.NETOPYR = { sance = 0.15, krystalu = 3, skoku = 6, ceka = 3.2, dosah = 11 }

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

function Dul.zila(i: number): { krystalu: number, uderu: number, doroste: number }
	return Dul.VELIKOSTI[Dul.ZILY[i]]
end

-- Je dorostla zila zlata (asi kazda jedenacta)? Pocita se z ulozeneho casu dorusteni, takze to odchod ze hry
-- a navrat nezmeni. Uplne prvni zily (cas 0) jsou vzdy obycejne.
function Dul.jeVzacna(i: number, cas: number): boolean
	return cas > 0 and (cas % 9973 * 7919 + i * 104729) % 11 == 0
end

function Dul.krystalu(i: number, cas: number): number
	return Dul.zila(i).krystalu * (if Dul.jeVzacna(i, cas) then Dul.VZACNA else 1)
end

-- Casy, kdy zily dorostou (os.time, 0 = jeste nikdy vytezena). Starsi profil pole nema: vsechny zily jsou plne.
-- Cas dal nez jedno dorusteni (posunute hodiny) se zkrati, at zila nezmizi navzdy.
function Dul.nacistZily(ulozene: unknown, ted: number): { number }
	local casy: { number } = {}
	for i in Dul.ZILY do
		local cas = if typeof(ulozene) == "table" then (ulozene :: any)[i] else nil
		casy[i] = if typeof(cas) == "number" and cas == cas then math.clamp(math.floor(cas), 0, ted + Dul.zila(i).doroste) else 0
	end
	return casy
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
