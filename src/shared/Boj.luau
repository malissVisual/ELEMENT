--!strict
-- Pravidla souboju a krizeni: ciste vypocty, pouziva je server (a klient pro nahled).
local Druhy = require(script.Parent.Druhy)

local Boj = {}

Boj.POCET_PATER = 11 -- 10 pater a boss
Boj.CENA_KRIZENI = 200

-- Zivoty souperu proti stejnemu druhu na stejnem levelu.
-- Boss s nasobkem 2 nesel porazit ani na levelu 10 (simulace: 0 % ze 20 000 pokusu).
-- S 1.3 ho nejlepsi krizenci na levelu 10 porazi asi ve 2 pokusech ze 3.
local ZIVOTY_PATRA = 0.8
-- Prvni patro je na rozehrati: s 0.8 ho vodni mazlicek na levelu 1 vyhral jen v 1 pokusu z 10.
local ZIVOTY_PRVNIHO_PATRA = 0.5
local ZIVOTY_BOSSE = 1.3
local LEVEL_BOSSE = 10

-- Kdo koho porazi: Voda > Ohen > Vzduch > Zeme > Voda
local PORAZI: { [Druhy.Element]: Druhy.Element } = {
	Voda = "Ohen",
	Ohen = "Vzduch",
	Vzduch = "Zeme",
	Zeme = "Voda",
}

export type Bojovnik = {
	druh: string,
	level: number,
	sila: number,
	zivoty: number, -- aktualni
	maxZivoty: number,
}

function Boj.bojovnik(druh: Druhy.Druh, level: number, nasobekZivotu: number?): Bojovnik
	local nasobek = Druhy.nasobekLevelu(level)
	local zivoty = math.floor(druh.zivoty * nasobek * (nasobekZivotu or 1))
	return {
		druh = druh.id,
		level = level,
		sila = math.floor(druh.sila * nasobek),
		zivoty = zivoty,
		maxZivoty = zivoty,
	}
end

-- Nasobek elementalniho utoku: 1.5 pri vyhode, 0.75 pri nevyhode, jinak 1
function Boj.nasobekElementu(utocnik: { Druhy.Element }, obrance: { Druhy.Element }): number
	local nevyhoda = false
	for _, mujElement in utocnik do
		for _, jehoElement in obrance do
			if PORAZI[mujElement] == jehoElement then
				return 1.5
			end
			if PORAZI[jehoElement] == mujElement then
				nevyhoda = true
			end
		end
	end
	return if nevyhoda then 0.75 else 1
end

-- Poskozeni jednoho utoku. typ = "zakladni" nebo "element". nahoda je 0.9 az 1.1.
function Boj.poskozeni(utocnik: Bojovnik, obrance: Bojovnik, typ: string, nahoda: number): (number, number)
	local a = Druhy.najit(utocnik.druh)
	local o = Druhy.najit(obrance.druh)
	local nasobek = 1
	local zaklad = utocnik.sila
	if typ == "element" and a and o then
		nasobek = Boj.nasobekElementu(a.elementy, o.elementy)
		zaklad *= 1.25 * nasobek
	end
	return math.max(1, math.floor(zaklad * nahoda)), nasobek
end

-- Souper na danem patre veze (1 az 10, 11 = boss)
local SOUPERI = { "zemni", "ohnivy", "vodni", "vzdusny", "pisek", "para", "priroda", "led", "blesk", "lava" }

function Boj.souper(patro: number): Bojovnik
	if patro >= Boj.POCET_PATER then
		local boss = Druhy.najit("lava") :: Druhy.Druh
		return Boj.bojovnik(boss, LEVEL_BOSSE, ZIVOTY_BOSSE)
	end
	local druh = Druhy.najit(SOUPERI[patro]) :: Druhy.Druh
	return Boj.bojovnik(druh, patro, if patro == 1 then ZIVOTY_PRVNIHO_PATRA else ZIVOTY_PATRA)
end

function Boj.odmena(patro: number): number
	return if patro >= Boj.POCET_PATER then 1500 else 60 * patro
end

-- Jaky druh vznikne z dvou elementu
local KRIZENCI: { [string]: string } = {
	OhenOhen = "ohnivy", VodaVoda = "vodni", ZemeZeme = "zemni", VzduchVzduch = "vzdusny",
	OhenVoda = "para", VodaOhen = "para",
	OhenZeme = "lava", ZemeOhen = "lava",
	OhenVzduch = "blesk", VzduchOhen = "blesk",
	VodaZeme = "priroda", ZemeVoda = "priroda",
	VodaVzduch = "led", VzduchVoda = "led",
	ZemeVzduch = "pisek", VzduchZeme = "pisek",
}

-- Krizeni: z kazdeho rodice se vezme jeden nahodny element.
function Boj.krizenec(rodicA: Druhy.Druh, rodicB: Druhy.Druh, nahoda: Random): string
	local a = rodicA.elementy[nahoda:NextInteger(1, #rodicA.elementy)]
	local b = rodicB.elementy[nahoda:NextInteger(1, #rodicB.elementy)]
	return KRIZENCI[a .. b]
end

-- Vsechny vysledky, ktere z dvojice mohou vzniknout: kazda kombinace elementu jednou, tedy se stejnou
-- vahou, s jakou je losuje Boj.krizenec. Server z nich vybira jen ty, pro ktere ma hrac misto,
-- a okno Breed podle nich pozna, jestli ma tlacitko smysl.
function Boj.moznosti(rodicA: Druhy.Druh, rodicB: Druhy.Druh): { string }
	local vysledky: { string } = {}
	for _, a in rodicA.elementy do
		for _, b in rodicB.elementy do
			table.insert(vysledky, KRIZENCI[a .. b])
		end
	end
	return vysledky
end

return Boj
