--!strict
-- Partak (prototyp 24. 12.): mazlicek, ktereho si hrac vzal s sebou. Cisla, texty a sila vyhody.
-- Vypina se v Config.PROTOTYP.PARTAK. Vyber je v profilu (data.partak = id mazlicka, 0 = zadny) a server ho
-- zverejni v atributech hrace: PartakId, PartakDruh, PartakLevel.
local Druhy = require(script.Parent.Druhy)

local Partak = {}

-- Vyhoda podle zivlu; krizenec ma obe napul. Na parkouru zadna neplati.
Partak.OHEN_SEKUND = 1 -- o kolik sekund celkem driv je prekazka odklizena
Partak.ZEME_SANCE = 0.2 -- sance, ze se pri uklidu najde zlato navic
Partak.ZEME_ZLATO = 15
Partak.VODA_PLAVANI = 0.4 -- o kolik rychleji hrac plave
Partak.VZDUCH_SKOK = 0.08 -- o kolik vetsi odraz (asi o 17 % vyssi skok)

-- XP za to, co hrac dela s partakem (na urovni 1; kazda dalsi uroven pridava XP_ZA_UROVEN).
-- Krmeni na zacatku hry da asi 50 XP za minutu, aktivni hrac s partakem dostane zhruba tolik navic.
Partak.XP = {
	uklid = 8, -- odklizena prekazka (i u jineho hrace)
	sklizen = 10, -- jedna farma
	lov = 60, -- dobehnuty Egg Hunt
	hnizdo = 25, -- vejce ze skalky v mori
	vyhra = 20, -- vyhrany souboj, at bojoval kdokoli
	chuze = 4, -- za CHUZE_STUDU, nejvys jednou za CHUZE_SEKUND (12 za minutu)
}
Partak.XP_ZA_UROVEN = 0.25
Partak.CHUZE_STUDU = 240
Partak.CHUZE_SEKUND = 20
-- Nejkratsi doba mezi dvema odmenami za totez (jen kde by slo odmenu opakovat na miste)
Partak.XP_ODSTUP = { lov = 45 } :: { [string]: number }

Partak.MEZI_TRIKY = 1.2 -- sekund mezi dvema triky jednoho hrace
Partak.TRIKU = 3

-- Jak silnou vyhodu daneho zivlu druh dava: 1 cista, 0,5 krizenec, 0 zadna
function Partak.sila(druh: unknown, zivel: Druhy.Element): number
	local popis = if typeof(druh) == "string" then Druhy.najit(druh) else nil
	if popis and table.find(popis.elementy, zivel) then
		return 1 / #popis.elementy
	end
	return 0
end

-- Jedna anglicka veta do okna My Pets
function Partak.vyhoda(druh: string): string
	local casti: { string } = { "Bonus XP" } -- pruh v okne ma misto asi na 35 znaku
	local ohen, voda = Partak.sila(druh, "Ohen"), Partak.sila(druh, "Voda")
	local zeme, vzduch = Partak.sila(druh, "Zeme"), Partak.sila(druh, "Vzduch")
	if ohen > 0 then
		table.insert(casti, `junk -{Partak.OHEN_SEKUND * ohen}s`)
	end
	if voda > 0 then
		table.insert(casti, `swim +{math.round(Partak.VODA_PLAVANI * voda * 100)}%`)
	end
	if zeme > 0 then
		table.insert(casti, `{math.round(Partak.ZEME_SANCE * zeme * 100)}% +{Partak.ZEME_ZLATO} gold`)
	end
	if vzduch > 0 then
		table.insert(casti, `jump +{math.round(((1 + Partak.VZDUCH_SKOK * vzduch) ^ 2 - 1) * 100)}%`)
	end
	return table.concat(casti, " · ")
end

function Partak.zisk(kolik: number): string
	return `+{kolik} XP`
end
function Partak.uroven(level: number): string
	return `Level {level}!`
end
function Partak.stitek(jmeno: string, level: number): string
	return `{jmeno} · Lv {level}`
end

function Partak.nalez(zlato: number): string
	return `Your buddy dug up {zlato} gold!`
end

return Partak
