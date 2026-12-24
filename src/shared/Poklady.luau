--!strict
-- Zakopane poklady (prototyp, autor 24. 12.): z odklizene prekazky obcas vypadne svitici kus mapy. Tri kusy
-- slozi mapu a na nekterem ostrove hrace se objevi X, kde hrac na tri kroky vykope truhlu.
-- Tady jsou cisla a vyber mista, o vsem rozhoduje server (Systems/Poklady). Vypinac: Config.PROTOTYP.POKLADY.
local Druhy = require(script.Parent.Druhy)
local Obrys = require(script.Parent.Obrys)
local Stavby = require(script.Parent.Stavby)

local Poklady = {}
Poklady.KUSU = 3 -- kousku na jednu mapu
Poklady.SANCE = 1 / 6
Poklady.JISTE = 8 -- nejpozdeji kazda osma prekazka kus da
Poklady.JISTE_PRVNI = 4 -- uplne prvni kus drive, at hrac poklady pozna
Poklady.KROKU = 3
Poklady.DOBA = 1 -- sekund drzeni na jeden krok
Poklady.MINUT = 8 -- zlato = tolik minut vydelku mazlicku
Poklady.ZLATO_OD, Poklady.ZLATO_DO = 150, 8000
Poklady.GEMY_OD, Poklady.GEMY_DO = 2, 3
Poklady.SANCE_VEJCE = 0.15
Poklady.GEMY_MISTO_VEJCE = 3 -- kdyz pro vejce neni volne hnizdo
Poklady.MODEL = "Treasure"

-- Pole profilu `poklad`. o, x, z = kde lezi X (nil = zadne), krok = kolik kroku uz je vykopano.
export type Poklad = { kusy: number, bez: number, nalezeno: number, o: number?, x: number?, z: number?, krok: number }

local function cele(h: any, nejvic: number): number
	return if typeof(h) == "number" and h == h then math.clamp(math.floor(h), 0, nejvic) else 0
end

-- Pole z ulozeneho profilu (starsi profil ho nema)
function Poklady.nacist(u: any): Poklad
	local p: Poklad = { kusy = 0, bez = 0, nalezeno = 0, krok = 0 }
	if typeof(u) == "table" then
		p.kusy, p.bez, p.nalezeno = cele(u.kusy, Poklady.KUSU), cele(u.bez, Poklady.JISTE), cele(u.nalezeno, 1e6)
		if typeof(u.o) == "number" and typeof(u.x) == "number" and typeof(u.z) == "number" then
			p.o, p.x, p.z, p.krok = u.o, u.x, u.z, cele(u.krok, Poklady.KROKU - 1)
		end
	end
	return p
end

-- Smi X lezet tady? Stejna pravidla jako stavba se stranou `strana`: vlastni parcela, mimo stavby,
-- prekazky, cestu, vez, breh i hranu terasy.
function Poklady.volne(r: Stavby.Rozlozeni, o: number, x: number, z: number, strana: number): boolean
	local smi = Stavby.lze(r, "zahon", o, x, z, nil, nil, nil, strana)
	return smi and Stavby.volnoPredDvermi(r, "zahon", o, x, z)
end

-- Nahodne volne misto na nekterem ostrove hrace (nil = vsude plno)
function Poklady.misto(r: Stavby.Rozlozeni, nahoda: Random): (number?, number?, number?)
	local ostrovy: { number } = {}
	for o = 1, #r.zony do
		if Stavby.ma(r.zony, o) then
			table.insert(ostrovy, o)
		end
	end
	for pokus = 1, 600 do
		local o = ostrovy[nahoda:NextInteger(1, #ostrovy)]
		local x, z = nahoda:NextInteger(-Obrys.NEJVETSI, Obrys.NEJVETSI), nahoda:NextInteger(-Obrys.NEJVETSI, Obrys.NEJVETSI)
		if Poklady.volne(r, o, x, z, if pokus <= 400 then 10 else 7) then
			return o, x, z
		end
	end
	return nil, nil, nil
end

-- Vydelek vsech bydlicich mazlicku za minutu
function Poklady.prijem(tvorove: { any }): number
	local celkem = 0
	for _, t in tvorove do
		local druh = Druhy.najit(t.druh)
		if druh and t.domov > 0 then
			celkem += Druhy.prijem(druh, t.level)
		end
	end
	return celkem
end

return Poklady
