--!strict
-- Hlazeni a prani mazlicku (prototyp, Config.PROTOTYP.PRANI). Cisla spolecna pro server a klienta.
-- Mazlicek ma obcas nad hlavou bublinu s pranim. Nejvys jedno na hrace a jen v pameti serveru; ostatni ho
-- vidi z atributu hrace Prani = "id mazlicka:druh". Odmena je drobna: prani prijde asi jednou za dve minuty
-- a da 8 % minutoveho vydelku a trochu jidla. XP neda, urovne jsou od 24. 12. jen z jidla.
-- "vzit" = mazlicek z vybehu chce jit s hracem (drive "Run with me!", autor nevedel, co po nem chce).
local Prani = {}

export type DruhPrani = "pohladit" | "svacina" | "vzit" | "trik"
Prani.DRUHY = { "pohladit", "svacina", "vzit", "trik" } :: { DruhPrani }

-- Kdy prani prijde a jak dlouho vydrzi (sekundy)
Prani.PRVNI = NumberRange.new(20, 35) -- po prichodu
Prani.DALSI = NumberRange.new(75, 130) -- po splneni nebo zmizeni predchoziho
Prani.TRVA = 90
Prani.DOHLED = 48 -- prani dostane jen mazlicek, ktereho ma hrac pobliz

Prani.HLADIT_TRVA = 1.7 -- jak dlouho trva jedno pohlazeni
Prani.MEZI_HLAZENIM = 1.4 -- nejkratsi doba mezi dvema pohlazenimi jednoho hrace
Prani.DOSAH = 8 -- od postavy k mazlickovi; server pridava rezervu na zpozdeni

Prani.JIDLO = 10 -- za splnene prani
Prani.PODIL_ZLATA = 0.08 -- z vydelku za minutu
Prani.MIN_ZLATA = 3
Prani.MAX_ZLATA = 150
Prani.ZLATO_NAVSTEVA = 5 -- host pohladil ciziho mazlicka: dostane on i majitel
Prani.NAVSTEVA_ODSTUP = 600 -- znovu stejna dvojice hracu

function Prani.zlato(prijemZaMinutu: number): number
	return math.clamp(math.round(prijemZaMinutu * Prani.PODIL_ZLATA), Prani.MIN_ZLATA, Prani.MAX_ZLATA)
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
