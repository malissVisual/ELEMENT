--!strict
-- Hlazeni a prani mazlicku (prototyp, Config.PROTOTYP.PRANI). Cisla spolecna pro server a klienta.
-- Mazlicek ma obcas nad hlavou bublinu s pranim. Nejvys jedno na hrace a jen v pameti serveru; ostatni ho
-- vidi z atributu hrace Prani = "id mazlicka:druh". Od 24. 12. prijde prani jen asi jednou za sest minut (autor:
-- "peti jsou moc otravni, furt neco chteji") a da ctvrtinu minutoveho vydelku a trochu jidla. XP neda, urovne jsou
-- jen z jidla. Svacina neni jidlo: kupuje se za zlato ve stanku u mola (Shared.Stanek) a vrati se dvojnasobnou odmenou.
-- "vzit" = mazlicek z vybehu chce jit s hracem (drive "Run with me!", autor nevedel, co po nem chce).
local Prani = {}

export type DruhPrani = "pohladit" | "svacina" | "vzit" | "trik"
Prani.DRUHY = { "pohladit", "svacina", "vzit", "trik" } :: { DruhPrani }

-- Kdy prani prijde a jak dlouho vydrzi (sekundy)
Prani.PRVNI = NumberRange.new(120, 180) -- po prichodu
Prani.DALSI = NumberRange.new(300, 420) -- po splneni nebo zmizeni predchoziho
Prani.TRVA = 60
Prani.TRVA_SVACINA = 150 -- hrac pro ni muze dojit ke stanku
Prani.DOHLED = 48 -- prani dostane jen mazlicek, ktereho ma hrac pobliz

Prani.HLADIT_TRVA = 1.7 -- jak dlouho trva jedno pohlazeni
Prani.MEZI_HLAZENIM = 1.4 -- nejkratsi doba mezi dvema pohlazenimi jednoho hrace
Prani.DOSAH = 8 -- od postavy k mazlickovi; server pridava rezervu na zpozdeni

Prani.JIDLO = 20 -- za splnene prani
Prani.PODIL_ZLATA = 0.25 -- z vydelku za minutu
Prani.MIN_ZLATA = 10
Prani.MAX_ZLATA = 500

Prani.SVACIN = 5 -- kolik svacin hrac unese
Prani.SVACIN_NA_ZACATEK = 1 -- prvni je zdarma, i pro starsi profil
Prani.ZLATO_NAVSTEVA = 5 -- host pohladil ciziho mazlicka: dostane on i majitel
Prani.NAVSTEVA_ODSTUP = 600 -- znovu stejna dvojice hracu

function Prani.zlato(prijemZaMinutu: number): number
	return math.clamp(math.round(prijemZaMinutu * Prani.PODIL_ZLATA), Prani.MIN_ZLATA, Prani.MAX_ZLATA)
end

-- Zlato za splnene prani. Svacina stoji zlato, proto vraci dvakrat tolik.
function Prani.odmena(druh: DruhPrani, prijemZaMinutu: number): number
	return Prani.zlato(prijemZaMinutu) * (if druh == "svacina" then 2 else 1)
end

-- Cena svaciny ve stanku: vzdy pod odmenou za ni, po petkach
function Prani.cenaSvaciny(prijemZaMinutu: number): number
	return math.clamp(math.round(prijemZaMinutu * 0.1 / 5) * 5, 10, 200)
end

-- Svaciny z ulozeneho profilu, starsi profil pole nema
function Prani.nacistSvaciny(ulozene: unknown): number
	return if typeof(ulozene) == "number" and ulozene == ulozene then math.clamp(math.floor(ulozene), 0, Prani.SVACIN) else Prani.SVACIN_NA_ZACATEK
end

function Prani.zapsat(tvor: number, druh: DruhPrani): string
	return `{tvor}:{druh}`
end

function Prani.precist(zapis: unknown): (number?, DruhPrani?)
	if typeof(zapis) == "string" then
		local id, druh = string.match(zapis, "^(%d+):(%a+)$")
		if id and druh and table.find(Prani.DRUHY :: { string }, druh) then
			return tonumber(id), druh :: DruhPrani
		end
	end
	return nil, nil
end

return Prani
