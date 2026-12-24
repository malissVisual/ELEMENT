--!strict
-- Hlazeni a prani mazlicku (prototyp, Config.PROTOTYP.PRANI). Cisla spolecna pro server a klienta.
-- Mazlicek ma obcas nad hlavou bublinu s pranim. Nejvys jedno na hrace a jen v pameti serveru; ostatni ho
-- vidi z atributu hrace Prani = "id mazlicka:druh:postup" (postup 0 az DILKU u behani).
-- Odmena je drobna: prani prijde asi jednou za dve minuty a da 8 % minutoveho vydelku.
local Prani = {}

export type DruhPrani = "pohladit" | "svacina" | "beh" | "trik"
Prani.DRUHY = { "pohladit", "svacina", "beh", "trik" } :: { DruhPrani }
Prani.DILKU = 5 -- na kolik dilku se deli pruh behani

-- Kdy prani prijde a jak dlouho vydrzi (sekundy)
Prani.PRVNI = NumberRange.new(20, 35) -- po prichodu
Prani.DALSI = NumberRange.new(75, 130) -- po splneni nebo zmizeni predchoziho
Prani.TRVA = 90
Prani.DOHLED = 48 -- prani dostane jen mazlicek, ktereho ma hrac pobliz

-- Kolik studu hrac ubehne vedle ohradky, nebo s partakem
Prani.BEH_VYBEH = 90
Prani.BEH_PARTAK = 150

Prani.HLADIT_TRVA = 1.7 -- jak dlouho trva jedno pohlazeni
Prani.MEZI_HLAZENIM = 1.4 -- nejkratsi doba mezi dvema pohlazenimi jednoho hrace
Prani.DOSAH = 8 -- od postavy k mazlickovi; server pridava rezervu na zpozdeni

Prani.XP = 6 -- za splnene prani (na urovni 1, dalsi urovne jako u partaka)
Prani.XP_HLAZENI = 2 -- za pohlazeni vlastniho mazlicka bez prani
Prani.XP_ODSTUP = 120 -- nejvys jednou za tolik sekund, at hladi kohokoli
Prani.XP_ZA_UROVEN = 0.25
Prani.PODIL_ZLATA = 0.08 -- z vydelku za minutu
Prani.MIN_ZLATA = 3
Prani.MAX_ZLATA = 150
Prani.ZLATO_NAVSTEVA = 5 -- host pohladil ciziho mazlicka: dostane on i majitel
Prani.NAVSTEVA_ODSTUP = 600 -- znovu stejna dvojice hracu

function Prani.zlato(prijemZaMinutu: number): number
	return math.clamp(math.round(prijemZaMinutu * Prani.PODIL_ZLATA), Prani.MIN_ZLATA, Prani.MAX_ZLATA)
end

function Prani.xp(zaklad: number, level: number): number
	return math.floor(zaklad * (1 + Prani.XP_ZA_UROVEN * (level - 1)))
end

function Prani.zapsat(tvor: number, druh: DruhPrani, dilek: number): string
	return `{tvor}:{druh}:{dilek}`
end

function Prani.precist(zapis: unknown): (number?, DruhPrani?, number)
	if typeof(zapis) == "string" then
		local id, druh, dilek = string.match(zapis, "^(%d+):(%a+):(%d+)$")
		if id and druh and dilek and table.find(Prani.DRUHY :: { string }, druh) then
			return tonumber(id), druh :: DruhPrani, tonumber(dilek) or 0
		end
	end
	return nil, nil, 0
end

return Prani
