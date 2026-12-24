--!strict
-- Partak: mazlicek, ktereho si hrac vzal s sebou. Cisla, texty a sila vyhody.
-- K cemu je (autor 24. 12.: "at to ma nejaky smysl"): sam utoci na prisery, pridava hraci silu mece a srdce
-- a umi neco podle sveho zivlu. Urovne ziskava jen jidlem (Tvorove.nakrmit), za chozeni ani za praci XP neni.
-- Vypina se v Config.PROTOTYP.PARTAK. Vyber je v profilu (data.partak = id mazlicka, 0 = zadny) a server ho
-- zverejni v atributech hrace: PartakId, PartakDruh, PartakLevel, PartakXp.
local Boj = require(script.Parent.Boj)
local Druhy = require(script.Parent.Druhy)
local Trenink = require(script.Parent.Trenink)

local Partak = {}

-- Co partak hraci dava. Vychazi z utoku mazlicka (druh, uroven i trenink), srdce z veku.
export type Staty = {
	kousnuti: number, -- poskozeni jednoho jeho utoku na priseru
	mec: number, -- o kolik silnejsi je rana hracovym mecem
	srdce: number, -- o kolik ran vic hrac vydrzi
}

-- Baby 0, Junior 1, Adult 2 srdce navic. Max (Lv 10) je jen nova podoba, srdce ma jako Adult.
function Partak.srdce(level: unknown): number
	return if typeof(level) == "number" then math.min(Druhy.faze(level), 3) - 1 else 0
end

function Partak.staty(druhId: string, level: number, trenink: Trenink.Stupne?): Staty
	local druh = Druhy.najit(druhId)
	if not druh then
		return { kousnuti = 0, mec = 0, srdce = 0 }
	end
	local sila = Boj.bojovnik(druh, level, nil, trenink).sila
	-- Pul utoku a trochu za uroven (Cindrake 6 az 17). Nad 14 uz jen polovina, at krizenec nezabije golema sam hned.
	local rana = sila * 0.5 + (level - 1) * 0.3
	return {
		kousnuti = math.round(if rana > 14 then 14 + (rana - 14) / 2 else rana),
		mec = math.clamp(math.round(sila / 6), 2, 8),
		srdce = Partak.srdce(level),
	}
end

-- Vyhoda podle zivlu; krizenec ma obe napul. Na parkouru zadna neplati.
Partak.OHEN_UDER = 0.35 -- sance, ze uder naradim plati za dva
Partak.ZEME_SANCE = 0.2 -- sance, ze se pri uklidu najde zlato navic
Partak.ZEME_ZLATO = 15
Partak.VODA_PLAVANI = 0.4 -- o kolik rychleji hrac plave
Partak.VZDUCH_SKOK = 0.08 -- o kolik vetsi odraz (asi o 17 % vyssi skok)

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

-- Co umi podle zivlu: kratka anglicka slova na dilek v okne My Pets. Krizenec umi oboji napul.
local UMI: { [string]: { sam: string, dva: string } } = {
	Ohen = { sam = "Digs fast", dva = "Dig" },
	Voda = { sam = "Swims fast", dva = "Swim" },
	Zeme = { sam = "Finds gold", dva = "Gold" },
	Vzduch = { sam = "Jumps high", dva = "Jump" },
}
function Partak.schopnost(druhId: string): string
	local druh = Druhy.najit(druhId)
	if not druh then
		return ""
	elseif #druh.elementy == 1 then
		return UMI[druh.elementy[1]].sam
	end
	return `{UMI[druh.elementy[1]].dva} + {UMI[druh.elementy[2]].dva}`
end

-- Hlaska, kdyz se mazlicek prida k hraci
function Partak.pridalSe(jmeno: string, s: Staty): string
	local srdce = if s.srdce > 0 then `, +{s.srdce} {if s.srdce == 1 then "heart" else "hearts"}` else ""
	return `{jmeno} fights with you! +{s.mec} sword{srdce}`
end

-- Krmeni partaka ve svete (jine XP neni)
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
