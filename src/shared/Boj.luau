--!strict
-- Pravidla souboju a krizeni: ciste vypocty, pouziva je server (a klient pro nahled).
local Druhy = require(script.Parent.Druhy)
local Trenink = require(script.Parent.Trenink)

local Boj = {}

Boj.CENA_KRIZENI = 200

-- Pribeh (napad autora N6, 20. 12.: "storymode s bossy, at mazlicci k necemu jsou"). Byvala vez
-- s deseti patry a bossem je ted cesta pres tri ostrovy: kazda kapitola ma tri zkousky a strazce
-- ostrova se jmenem, na konci ceka kral ve stare vezi. Poradi a sila zkousek zustaly jako u pater,
-- strazci jsou navic. Postup je dal v profilu jako data.patro (cislo posledni vyhrane etapy);
-- profil z doby veze se pri nacteni prepocita pres Boj.PREVOD_VEZE.
-- zivoty = nasobek zivotu proti stejnemu druhu na stejnem levelu. Zkouska ma 0.8 (prvni 0.5, je na
-- rozehrati: s 0.8 ji vodni mazlicek na levelu 1 vyhral jen v 1 pokusu z 10). Od 24. 12.
-- rostou zivoty az ke krali (1.55), aby pribeh neskoncil driv nez stavba ostrovu: bez naucenych utoku
-- ho krizenec na levelu 10 porazi nejvys ve 14 % pokusu, s beznou dvojici utoku urovne 2 v 8 az 74 %.
-- Strazci (simulace 1500 pokusu na dvojici, hrac voli lepsi utok): Old Thornback pada pred
-- ohnivym na levelu 4 v 81 % a pred vzdusnym vzdy, vodni na nej nestaci (0 % na levelu 4, 32 % na 6);
-- Lady Petalwing chce krizence na levelu 8 (72 az 100 %, Vapurr nestaci);
-- Frostjaw krizence na levelu 10 (43 az 92 %, Frostnip 20 %), nebo s utoky z dojo.
export type Etapa = {
	druh: string,
	level: number,
	zivoty: number,
	kapitola: number,
	strazce: boolean, -- strazce ostrova nebo kral: korunka, vetsi podoba, vejce jeho druhu
	kral: boolean?, -- posledni etapa
	jmeno: string?, -- jmeno strazce
	uvod: string, -- jedna veta pred soubojem (okno Battle)
	porazen: string?, -- kratka veta po prvni vyhre nad strazcem (stoji na radku s odmenou, na telefonu se musi vejit)
	zlato: number,
}
export type Kapitola = { jmeno: string, podtitul: string }

Boj.KAPITOLY = {
	{ jmeno = "Farmland", podtitul = "The Overgrown Path" },
	{ jmeno = "Blossom", podtitul = "The Petal Court" },
	{ jmeno = "Frost", podtitul = "The Frozen Stair" },
	{ jmeno = "The Old Tower", podtitul = "Heart of the Isles" },
} :: { Kapitola }

local ETAPY: { Etapa } = {
	{ druh = "zemni", level = 1, zivoty = 0.5, kapitola = 1, strazce = false, zlato = 60, uvod = "A grumpy Mossback blocks the garden path." },
	{ druh = "ohnivy", level = 2, zivoty = 0.8, kapitola = 1, strazce = false, zlato = 120, uvod = "Something is scorching the berry fields." },
	{ druh = "vodni", level = 3, zivoty = 0.8, kapitola = 1, strazce = false, zlato = 180, uvod = "A Puddlefin splashes everyone who walks by." },
	{ druh = "zemni", level = 4, zivoty = 1, kapitola = 1, strazce = true, zlato = 300, jmeno = "Old Thornback", uvod = "Old Thornback has guarded Farmland for a hundred years. Air pets shake him.", porazen = "Old Thornback bows!" },
	{ druh = "vzdusny", level = 4, zivoty = 0.8, kapitola = 2, strazce = false, zlato = 300, uvod = "Petals swirl. A Zephyrl wants a race." },
	{ druh = "pisek", level = 5, zivoty = 0.9, kapitola = 2, strazce = false, zlato = 360, uvod = "A Dunerake buried the bridge in sand." },
	{ druh = "para", level = 6, zivoty = 1, kapitola = 2, strazce = false, zlato = 420, uvod = "Warm mist hides the blossom trees." },
	{ druh = "priroda", level = 7, zivoty = 1.3, kapitola = 2, strazce = true, zlato = 700, jmeno = "Lady Petalwing", uvod = "Lady Petalwing rules the Petal Court. Earth and Air break her guard.", porazen = "Lady Petalwing yields!" },
	{ druh = "led", level = 8, zivoty = 1.2, kapitola = 3, strazce = false, zlato = 540, uvod = "The first frost bites." },
	{ druh = "blesk", level = 9, zivoty = 1.1, kapitola = 3, strazce = false, zlato = 600, uvod = "Lightning dances over the ice." },
	{ druh = "lava", level = 10, zivoty = 1.05, kapitola = 3, strazce = false, zlato = 660, uvod = "The ice is melting. Something hot waits ahead." },
	{ druh = "led", level = 10, zivoty = 1.25, kapitola = 3, strazce = true, zlato = 1100, jmeno = "Frostjaw", uvod = "Frostjaw sleeps under the glacier. Fire and Earth wake him.", porazen = "Frostjaw melts away!" },
	{ druh = "lava", level = 10, zivoty = 1.55, kapitola = 4, strazce = true, kral = true, zlato = 1500, jmeno = "The Ember King", uvod = "The Ember King waits in the heart of the old tower. Bring Water and Air.", porazen = "The Ember King kneels!" },
}

Boj.POCET_PATER = #ETAPY -- 13 etap; jmeno zustalo z doby veze

-- Cislo etapy, kterou ma za sebou hrac, ktery ve stare vezi (10 pater a boss) vyhral patro n.
-- Strazce, pres ktereho by se k dalsi etape nedostal, se pocita jako porazeny.
Boj.PREVOD_VEZE = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 13 }

function Boj.etapa(patro: number): Etapa
	return ETAPY[math.clamp(patro, 1, #ETAPY)]
end

-- Kolikata je etapa ve sve kapitole a kolik jich kapitola ma
function Boj.vKapitole(patro: number): (number, number)
	local etapa = Boj.etapa(patro)
	local poradi, celkem = 0, 0
	for i, e in ETAPY do
		if e.kapitola == etapa.kapitola then
			celkem += 1
			if i <= patro then
				poradi += 1
			end
		end
	end
	return poradi, celkem
end

-- Nadpis etapy: "Farmland 2/4 · Trial 2" nebo "Old Thornback · Guardian of Farmland"
function Boj.nazev(patro: number): string
	local etapa = Boj.etapa(patro)
	local kapitola = Boj.KAPITOLY[etapa.kapitola]
	if etapa.strazce and etapa.jmeno then
		return if etapa.kral then `{etapa.jmeno} · {kapitola.jmeno}` else `{etapa.jmeno} · Guardian of {kapitola.jmeno}`
	end
	local poradi, celkem = Boj.vKapitole(patro)
	return `{kapitola.jmeno} {poradi}/{celkem} · Trial {poradi}`
end

-- Jmeno soupere nad jeho hlavou v arene (strazce jmenem, jinak nil = druh a level)
function Boj.jmenoSoupere(patro: number): string?
	return Boj.etapa(patro).jmeno
end

-- Kolik strazcu (vcetne krale) uz hrac porazil; trofeje v arene
function Boj.porazenychStrazcu(patro: number): number
	local pocet = 0
	for i, e in ETAPY do
		if e.strazce and i <= patro then
			pocet += 1
		end
	end
	return pocet
end

-- Odveta krale (T42): po prvni vyhre nad kralem ho hrac muze vyzvat znovu. Kazda poprve vyhrana odveta
-- da korunu (data.kral, 0 az Boj.KORUN) a pristi kral ma vic zivotu. Mazlicci konci na levelu 10, proto
-- zivoty rostou jen malo. Od 24. 12. pocitaji s utoky z Training Dojo: kral sam ma 1,55, proto koruny
-- zacinaji na 1,6. Ted (prepis do Pythonu, 100 souboju na dvojici) dava bezna
-- dvojice utoku urovne 3 u pate koruny asi 3 az 31 % (Magmaw 64 %), dobre zvolena 41 az 95 %. Bez dojo
-- (PROTOTYP.UTOKY = false) by kral ani koruny skoro nesly: pak vratit krali 1,3 a korunam 1,33 1,36 1,39 1,45 1,55.
export type Odveta = { zivoty: number, zlato: number, gemy: number }
local ODVETY: { Odveta } = {
	{ zivoty = 1.6, zlato = 1600, gemy = 2 },
	{ zivoty = 1.64, zlato = 1700, gemy = 2 },
	{ zivoty = 1.68, zlato = 1800, gemy = 3 },
	{ zivoty = 1.73, zlato = 2000, gemy = 3 },
	{ zivoty = 1.78, zlato = 2500, gemy = 5 },
}
Boj.KORUN = #ODVETY

-- O kterou korunu hrac prave hraje: 0 = krale jeste neporazil (bezny pribeh), jinak 1 az Boj.KORUN.
-- Se vsemi korunami se opakuje posledni odveta (uz jen za ctvrtinu zlata krale).
function Boj.koruna(patro: number, korun: number): number
	if patro < Boj.POCET_PATER then
		return 0
	end
	return math.clamp(korun + 1, 1, Boj.KORUN)
end

function Boj.odveta(koruna: number): Odveta?
	return ODVETY[koruna]
end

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

-- trenink = stupne z Crystal Mine (tvor.trenink), souper zadny nema
function Boj.bojovnik(druh: Druhy.Druh, level: number, nasobekZivotu: number?, trenink: Trenink.Stupne?): Bojovnik
	local nasobek = Druhy.nasobekLevelu(level)
	local zivoty = Trenink.pridat(druh.zivoty * nasobek * (nasobekZivotu or 1), trenink, "zivoty")
	return {
		druh = druh.id,
		level = level,
		sila = Trenink.pridat(druh.sila * nasobek, trenink, "sila"),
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

-- Souper v dane etape pribehu (1 az Boj.POCET_PATER). koruna = odveta krale (Boj.koruna), nil = bezny pribeh.
function Boj.souper(patro: number, koruna: number?): Bojovnik
	local etapa = Boj.etapa(patro)
	local odveta = if koruna and etapa.kral then ODVETY[koruna] else nil
	return Boj.bojovnik(Druhy.najit(etapa.druh) :: Druhy.Druh, etapa.level, if odveta then odveta.zivoty else etapa.zivoty)
end

function Boj.odmena(patro: number): number
	return Boj.etapa(patro).zlato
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
