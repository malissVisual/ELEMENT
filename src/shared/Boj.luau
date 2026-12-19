--!strict
-- Pravidla souboju a krizeni: ciste vypocty, pouziva je server (a klient pro nahled).
local Druhy = require(script.Parent.Druhy)

local Boj = {}

Boj.POCET_PATER = 11 -- 10 pater a boss
Boj.CENA_KRIZENI = 200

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
		return Boj.bojovnik(boss, 10, 2)
	end
	local druh = Druhy.najit(SOUPERI[patro]) :: Druhy.Druh
	return Boj.bojovnik(druh, patro, 0.8)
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

return Boj
