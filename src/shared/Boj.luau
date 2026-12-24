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
-- zivoty = nasobek zivotu proti stejnemu druhu na stejnem levelu. Od 24. 12. se bojuje tym proti tymu,
-- vzdy jeden na jednoho (zadani autora): cisla nize patri poslednimu souperi etapy, pomocniky pred nim ma
-- Boj.POMOCNICI. Simulace (prepis do Pythonu nad temito cisly): prvni tri zkousky jdou s jednim
-- mazlickem urovne 1 az 3, Old Thornback se dvema urovne 4, krale porazi tri krizenci urovne 9 az 10
-- s utoky z dojo podle vyberu zivlu v prumeru v 50 az 75 % pokusu, jeden sam nikdy.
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
	{ druh = "ohnivy", level = 2, zivoty = 0.55, kapitola = 1, strazce = false, zlato = 120, uvod = "Something is scorching the berry fields." },
	{ druh = "vodni", level = 3, zivoty = 0.55, kapitola = 1, strazce = false, zlato = 180, uvod = "A Puddlefin splashes everyone who walks by." },
	{ druh = "zemni", level = 4, zivoty = 1, kapitola = 1, strazce = true, zlato = 300, jmeno = "Old Thornback", uvod = "Old Thornback has guarded Farmland for a hundred years. Air pets shake him.", porazen = "Old Thornback bows!" },
	{ druh = "vzdusny", level = 4, zivoty = 0.9, kapitola = 2, strazce = false, zlato = 300, uvod = "Petals swirl. A Zephyrl wants a race." },
	{ druh = "pisek", level = 5, zivoty = 0.75, kapitola = 2, strazce = false, zlato = 360, uvod = "A Dunerake buried the bridge in sand." },
	{ druh = "para", level = 6, zivoty = 0.95, kapitola = 2, strazce = false, zlato = 420, uvod = "Warm mist hides the blossom trees." },
	{ druh = "priroda", level = 7, zivoty = 1.4, kapitola = 2, strazce = true, zlato = 700, jmeno = "Lady Petalwing", uvod = "Lady Petalwing rules the Petal Court. Earth and Air break her guard.", porazen = "Lady Petalwing yields!" },
	{ druh = "led", level = 8, zivoty = 1.2, kapitola = 3, strazce = false, zlato = 540, uvod = "The first frost bites." },
	{ druh = "blesk", level = 9, zivoty = 1.25, kapitola = 3, strazce = false, zlato = 600, uvod = "Lightning dances over the ice." },
	{ druh = "lava", level = 10, zivoty = 1.3, kapitola = 3, strazce = false, zlato = 660, uvod = "The ice is melting. Something hot waits ahead." },
	{ druh = "led", level = 10, zivoty = 1.75, kapitola = 3, strazce = true, zlato = 1100, jmeno = "Frostjaw", uvod = "Frostjaw sleeps under the glacier. Fire and Earth wake him.", porazen = "Frostjaw melts away!" },
	{ druh = "lava", level = 10, zivoty = 1.95, kapitola = 4, strazce = true, kral = true, zlato = 1500, jmeno = "The Ember King", uvod = "The Ember King waits in the heart of the old tower. Bring Water and Air.", porazen = "The Ember King kneels!" },
}

-- Pomocnici, kteri nastupuji pred hlavnim souperem etapy (poradi = poradi nastupu). Strazce a kral jdou posledni.
Boj.TYM = 3 -- nejvic mazlicku v tymu
export type Pomocnik = { druh: string, level: number, zivoty: number }
Boj.POMOCNICI = {
	{},
	{ { druh = "zemni", level = 1, zivoty = 0.35 } },
	{ { druh = "ohnivy", level = 2, zivoty = 0.4 } },
	{ { druh = "vodni", level = 3, zivoty = 0.45 }, { druh = "ohnivy", level = 3, zivoty = 0.45 } },
	{ { druh = "ohnivy", level = 4, zivoty = 0.7 } },
	{ { druh = "vzdusny", level = 4, zivoty = 0.6 }, { druh = "zemni", level = 5, zivoty = 0.7 } },
	{ { druh = "vodni", level = 5, zivoty = 0.75 }, { druh = "ohnivy", level = 5, zivoty = 0.75 } },
	{ { druh = "zemni", level = 6, zivoty = 0.85 }, { druh = "vodni", level = 6, zivoty = 0.85 } },
	{ { druh = "vodni", level = 7, zivoty = 0.95 }, { druh = "vzdusny", level = 7, zivoty = 0.95 } },
	{ { druh = "vzdusny", level = 8, zivoty = 1 }, { druh = "para", level = 8, zivoty = 1 } },
	{ { druh = "ohnivy", level = 9, zivoty = 1.15 }, { druh = "pisek", level = 9, zivoty = 1.05 } },
	{ { druh = "vodni", level = 10, zivoty = 1.25 }, { druh = "vzdusny", level = 10, zivoty = 1.25 } },
	{ { druh = "para", level = 10, zivoty = 1.25 }, { druh = "blesk", level = 10, zivoty = 1.25 } },
} :: { { Pomocnik } }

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
-- da korunu (data.kral, 0 az Boj.KORUN) a pristi kral prijde s tuzsim tymem: zivoty = nasobek zivotu vsech
-- tri souperu. Mazlicci konci na levelu 10, proto pozdni koruny pocitaji i s treninkem (Shared.Trenink):
-- patou vyhraje tym s utoky urovne 3 a plnym treninkem asi v 80 % pokusu, bez treninku skoro nikdy.
export type Odveta = { zivoty: number, zlato: number, gemy: number }
local ODVETY: { Odveta } = {
	{ zivoty = 1.12, zlato = 1600, gemy = 2 },
	{ zivoty = 1.2, zlato = 1700, gemy = 2 },
	{ zivoty = 1.28, zlato = 1800, gemy = 3 },
	{ zivoty = 1.37, zlato = 2000, gemy = 3 },
	{ zivoty = 1.48, zlato = 2500, gemy = 5 },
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

-- Zivel, kterym mazlicek s vice zivly utoci: ten, ktery dava vyhodu, jinak prvni (popisek i podoba utoku)
function Boj.zivelUtoku(utocnik: { Druhy.Element }, obrance: { Druhy.Element }): Druhy.Element
	for _, zivel in utocnik do
		if Boj.nasobekElementu({ zivel }, obrance) > 1 then
			return zivel
		end
	end
	return utocnik[1]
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

-- Tym soupere v dane etape pribehu (1 az Boj.POCET_PATER) v poradi nastupu, posledni je hlavni souper.
-- koruna = odveta krale (Boj.koruna), nil = bezny pribeh.
function Boj.tymSoupere(patro: number, koruna: number?): { Bojovnik }
	local etapa = Boj.etapa(patro)
	local odveta = if koruna and etapa.kral then ODVETY[koruna] else nil
	local navic = if odveta then odveta.zivoty else 1
	local tym: { Bojovnik } = {}
	for _, p in Boj.POMOCNICI[math.clamp(patro, 1, #ETAPY)] do
		table.insert(tym, Boj.bojovnik(Druhy.najit(p.druh) :: Druhy.Druh, p.level, p.zivoty * navic))
	end
	table.insert(tym, Boj.bojovnik(Druhy.najit(etapa.druh) :: Druhy.Druh, etapa.level, etapa.zivoty * navic))
	return tym
end

-- Hlavni souper etapy (posledni z tymu)
function Boj.souper(patro: number, koruna: number?): Bojovnik
	local tym = Boj.tymSoupere(patro, koruna)
	return tym[#tym]
end

-- Hruby odhad souboje tymu bez nahody a bez naucenych utoku: 0 az 1 = jaky dil zivotu tymu by po vyhre
-- zbyl, -1 az 0 = jaky dil zivotu by zbyl souperum. Simulace: 0 az 0,1 je bez utoku asi 70 % vyher,
-- -0,1 az 0 asi 25 % (s utoky urovne 1 asi 73 %), pod -0,3 skoro nic.
function Boj.odhad(moji: { Bojovnik }, jeho: { Bojovnik }): number
	local function zbytek(tym: { Bojovnik }, kdo: number, zivoty: number): number
		local zbyva, celkem = zivoty, 0
		for i, b in tym do
			celkem += b.maxZivoty
			if i > kdo then
				zbyva += b.maxZivoty
			end
		end
		return zbyva / math.max(celkem, 1)
	end
	if #moji == 0 or #jeho == 0 then
		return if #jeho == 0 then 1 else -1
	end
	local i, j = 1, 1
	local mojeZivoty, jehoZivoty = moji[1].maxZivoty, jeho[1].maxZivoty
	while true do
		local a, o = moji[i], jeho[j]
		local mujDruh, jehoDruh = Druhy.najit(a.druh) :: Druhy.Druh, Druhy.najit(o.druh) :: Druhy.Druh
		-- Hrac dava lepsi ze dvou vrozenych utoku, souper je stridava
		local dam = a.sila * math.max(1, 1.25 * Boj.nasobekElementu(mujDruh.elementy, jehoDruh.elementy))
		local dostanu = o.sila * (1 + 1.25 * Boj.nasobekElementu(jehoDruh.elementy, mujDruh.elementy)) / 2
		local potrebuju, vydrzim = math.ceil(jehoZivoty / dam), math.ceil(mojeZivoty / dostanu)
		if potrebuju <= vydrzim then
			mojeZivoty -= (potrebuju - 1) * dostanu
			j += 1
			if j > #jeho then
				return zbytek(moji, i, mojeZivoty)
			end
			jehoZivoty = jeho[j].maxZivoty
		else
			jehoZivoty -= vydrzim * dam
			i += 1
			if i > #moji then
				return -zbytek(jeho, j, jehoZivoty)
			end
			mojeZivoty = moji[i].maxZivoty
		end
	end
end

export type Clen = { id: number, druh: string, level: number, trenink: Trenink.Stupne? }

-- Platny tym: jen vlastni mazlicci, kazdy jednou, nejvys Boj.TYM. ids muze prijit od klienta nebo z profilu.
function Boj.platnyTym(ids: unknown, tvorove: { Clen }): { number }
	local tym: { number } = {}
	if typeof(ids) ~= "table" then
		return tym
	end
	for i = 1, 16 do -- cizi seznam se neprochazi cely
		local id = (ids :: any)[i]
		if id == nil or #tym >= Boj.TYM then
			break
		end
		if typeof(id) == "number" and not table.find(tym, id) then
			for _, tvor in tvorove do
				if tvor.id == id and Druhy.najit(tvor.druh) then
					table.insert(tym, id)
					break
				end
			end
		end
	end
	return tym
end

-- Nejsilnejsi mazlicci bez ohledu na soupere: tym, dokud si hrac nevybere sam
function Boj.nejsilnejsi(tvorove: { Clen }): { number }
	local rada: { { id: number, sila: number } } = {}
	for _, tvor in tvorove do
		local druh = Druhy.najit(tvor.druh)
		if druh then
			local b = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink)
			table.insert(rada, { id = tvor.id, sila = b.sila * b.maxZivoty })
		end
	end
	table.sort(rada, function(a, b): boolean
		return if a.sila ~= b.sila then a.sila > b.sila else a.id < b.id
	end)
	local tym: { number } = {}
	for i = 1, math.min(#rada, Boj.TYM) do
		tym[i] = rada[i].id
	end
	return tym
end

-- Nejlepsi tym proti danym souperum a jeho odhad. Zkusi vsechna poradi osmi nejslibnejsich mazlicku.
function Boj.nejlepsiTym(tvorove: { Clen }, jeho: { Bojovnik }): ({ number }, number)
	type Kandidat = { id: number, b: Bojovnik, sam: number }
	local rada: { Kandidat } = {}
	for _, tvor in tvorove do
		local druh = Druhy.najit(tvor.druh)
		if druh then
			local b = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink)
			table.insert(rada, { id = tvor.id, b = b, sam = Boj.odhad({ b }, jeho) })
		end
	end
	table.sort(rada, function(a: Kandidat, b: Kandidat): boolean
		return if a.sam ~= b.sam then a.sam > b.sam else a.id < b.id
	end)
	local kolik = math.min(#rada, 8)
	local velikost = math.min(#rada, Boj.TYM)
	local nejlepsi: { number } = {}
	local nejvic = -math.huge
	local function zkusit(vybrani: { Kandidat })
		if #vybrani == velikost then
			local bojovnici: { Bojovnik } = {}
			for i, k in vybrani do
				bojovnici[i] = k.b
			end
			local odhad = Boj.odhad(bojovnici, jeho)
			if odhad > nejvic + 1e-6 then
				nejvic = odhad
				nejlepsi = {}
				for i, k in vybrani do
					nejlepsi[i] = k.id
				end
			end
			return
		end
		for i = 1, kolik do
			if not table.find(vybrani, rada[i]) then
				table.insert(vybrani, rada[i])
				zkusit(vybrani)
				table.remove(vybrani)
			end
		end
	end
	if velikost > 0 then
		zkusit({})
	end
	return nejlepsi, if velikost > 0 then nejvic else -1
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
