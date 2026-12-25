--!strict
-- Pravidla souboju a krizeni: ciste vypocty, pouziva je server (a klient pro nahled).
local Config = require(script.Parent.Config)
local Druhy = require(script.Parent.Druhy)
local Trenink = require(script.Parent.Trenink)
local Zony = require(script.Parent.Zony)

local Boj = {}

Boj.CENA_KRIZENI = 200

-- Dungeony (autor schvalil 24. 12., docs/Dungeony): tri mista po deseti patrech a kral. Kazde misto ma vlastni postup
-- (profil `dungeony`), na desatem patre ceka strazce: poprve da vejce sveho druhu, trofej a klic. Kral pusti jen
-- se tremi klici. Uvnitr hry je kazdy souper jedno cislo: 10 * (dungeon - 1) + patro, kral je 31.
-- Do 24. 12. to byla jedna rada 13 etap; stare profily prevadi Boj.zPribehu, profily z doby veze jeste pred tim
-- Boj.PREVOD_VEZE.
-- zivoty = nasobek zivotu proti stejnemu druhu na stejnem levelu. Bojuje tym proti tymu, vzdy jeden na jednoho:
-- `pred` jsou pomocnici v poradi nastupu, hlavni souper jde posledni. Simulace 25. 12. (prepis do Pythonu): strazci
-- a kral jsou stejne silni jako driv. Nejlepsi tym bez utoku z dojo porazi Old Thornbacka na urovni 1 az 2 (dva
-- mazlicci), Lady Petalwing na 6, Frostjawa na 7 a krale na 9 az 10. Mezi nimi patra rostou plynule.
export type Pomocnik = { druh: string, level: number, zivoty: number }
export type Etapa = {
	druh: string,
	level: number,
	zivoty: number,
	pred: { Pomocnik },
	dungeon: number, -- poradi v Boj.DUNGEONY
	patro: number, -- 1 az Boj.PATER, kral 1
	strazce: boolean, -- strazce mista nebo kral: korunka, vetsi podoba, vejce jeho druhu
	kral: boolean,
	jmeno: string?, -- jmeno strazce
	uvod: string, -- jedna veta pri nastupu soupere
	porazen: string?, -- kratka veta po prvni vyhre nad strazcem (stoji na radku s odmenou, na telefonu se musi vejit)
	zlato: number,
}

Boj.TYM = 3 -- nejvic mazlicku v tymu
Boj.PATER = 10
Boj.KRAL = 4 -- kral je ctvrte misto s jedinym souperem
-- Poradi je soucast profilu. Misto cislo n lezi na ostrove cislo n (Config.OSTROVY), kral bojuje v arene doma.
Boj.DUNGEONY = {
	{ jmeno = "Farmland" },
	{ jmeno = "Blossom" },
	{ jmeno = "Frost" },
	{ jmeno = "King" },
} :: { { jmeno: string } }

type Radek = { any }
-- druh, level, zivoty, zlato, uvod, pomocnici
local PATRA: { { Radek } } = {
	{
		{ "zemni", 1, 0.5, 40, "A grumpy Mossback blocks the garden path.", {} },
		{ "ohnivy", 1, 0.6, 45, "Something is scorching the berry fields.", {} },
		{ "vodni", 1, 0.45, 50, "A Puddlefin splashes everyone who walks by.", { { "zemni", 1, 0.35 } } },
		{ "ohnivy", 2, 0.55, 55, "Smoke rises from the old barn.", { { "zemni", 1, 0.35 } } },
		{ "zemni", 2, 0.6, 60, "This Mossback naps on the only road.", { { "vodni", 2, 0.35 } } },
		{ "vodni", 3, 0.55, 65, "The well is bubbling. Somebody lives in it!", { { "ohnivy", 2, 0.4 } } },
		{ "vzdusny", 3, 0.7, 70, "A Zephyrl stole all the scarecrow hats.", { { "vodni", 2, 0.4 } } },
		{ "vodni", 3, 0.6, 80, "Three rascals guard the mill pond.", { { "zemni", 3, 0.4 }, { "ohnivy", 3, 0.35 } } },
		{ "ohnivy", 4, 0.75, 90, "One last guard. The gate is right behind it.", { { "vzdusny", 3, 0.4 }, { "vodni", 3, 0.45 } } },
		{ "zemni", 4, 1, 300, "Old Thornback has guarded Farmland for a hundred years. Air pets shake him.", { { "vodni", 3, 0.45 }, { "ohnivy", 3, 0.45 } }, "Old Thornback", "Old Thornback bows!" },
	},
	{
		{ "vzdusny", 4, 0.9, 120, "Petals swirl. A Zephyrl wants a race.", { { "ohnivy", 4, 0.7 } } },
		{ "vodni", 5, 0.95, 130, "The garden pond has a new boss.", { { "zemni", 4, 0.65 } } },
		{ "pisek", 5, 0.7, 140, "A Dunerake buried the bridge in sand.", { { "vzdusny", 4, 0.6 }, { "zemni", 5, 0.7 } } },
		{ "priroda", 5, 0.75, 150, "The roses here bite back.", { { "vzdusny", 5, 0.6 }, { "ohnivy", 5, 0.65 } } },
		{ "blesk", 6, 0.8, 160, "Sparks jump between the lanterns.", { { "zemni", 5, 0.7 }, { "vodni", 5, 0.7 } } },
		{ "para", 6, 0.95, 170, "Warm mist hides the blossom trees.", { { "vodni", 5, 0.75 }, { "ohnivy", 5, 0.75 } } },
		{ "pisek", 6, 1.05, 180, "Somebody built a sand castle in the ruins.", { { "vzdusny", 6, 0.75 }, { "vodni", 6, 0.75 } } },
		{ "para", 7, 1.1, 190, "The tea house is steaming a bit too much.", { { "ohnivy", 6, 0.8 }, { "vzdusny", 6, 0.85 } } },
		{ "pisek", 7, 1.2, 200, "The last knight of the Petal Court.", { { "zemni", 6, 0.8 }, { "ohnivy", 6, 0.85 } } },
		{ "priroda", 7, 1.4, 700, "Lady Petalwing rules the Petal Court. Earth and Air break her guard.", { { "zemni", 6, 0.85 }, { "vodni", 6, 0.85 } }, "Lady Petalwing", "Lady Petalwing yields!" },
	},
	{
		{ "led", 7, 1.15, 200, "The first frost bites.", { { "vodni", 7, 0.9 }, { "vzdusny", 7, 0.9 } } },
		{ "led", 8, 1.2, 215, "Snowballs fly from behind the wall.", { { "vodni", 7, 0.95 }, { "vzdusny", 7, 0.95 } } },
		{ "priroda", 8, 1.4, 230, "A Bloomtail that never feels cold.", { { "zemni", 8, 1 }, { "vodni", 8, 1 } } },
		{ "blesk", 9, 1.1, 245, "The northern lights are crackling.", { { "vzdusny", 8, 1 }, { "para", 8, 1 } } },
		{ "blesk", 9, 1.25, 260, "Lightning dances over the ice.", { { "vzdusny", 8, 1 }, { "para", 8, 1 } } },
		{ "pisek", 9, 1.2, 275, "A sandstorm in the snow? Strange.", { { "zemni", 9, 1 }, { "para", 9, 1 } } },
		{ "lava", 9, 1.3, 290, "Something hot sleeps under the stairs.", { { "ohnivy", 9, 1.15 }, { "pisek", 9, 1.05 } } },
		{ "lava", 10, 1.3, 305, "The ice is melting. Hurry!", { { "ohnivy", 9, 1.15 }, { "pisek", 9, 1.05 } } },
		{ "led", 10, 1.5, 320, "You can hear Frostjaw snoring.", { { "vodni", 10, 1.15 }, { "priroda", 10, 1.05 } } },
		{ "led", 10, 1.75, 1100, "Frostjaw sleeps under the glacier. Fire and Earth wake him.", { { "vodni", 10, 1.25 }, { "vzdusny", 10, 1.25 } }, "Frostjaw", "Frostjaw melts away!" },
	},
	{
		{ "lava", 10, 1.95, 1500, "The Ember King has waited for you. Bring Water and Air.", { { "para", 10, 1.25 }, { "blesk", 10, 1.25 } }, "The Ember King", "The Ember King kneels!" },
	},
}
local ETAPY: { Etapa } = {}
for dungeon, patra in PATRA do
	for patro, r in patra do
		local pred: { Pomocnik } = {}
		for i, p in r[6] do
			pred[i] = { druh = p[1], level = p[2], zivoty = p[3] }
		end
		table.insert(ETAPY, {
			druh = r[1], level = r[2], zivoty = r[3], zlato = r[4], uvod = r[5], pred = pred, jmeno = r[7], porazen = r[8],
			dungeon = dungeon, patro = patro, strazce = r[7] ~= nil, kral = dungeon == Boj.KRAL,
		})
	end
end

Boj.POCET_PATER = #ETAPY -- 31, zaroven cislo krale

-- Postup hrace: posledni porazene patro v kazdem dungeonu a jestli uz padl kral
export type Postup = { dungeony: { number }, kralPadl: boolean }

-- Cislo etapy (1 az 13), kterou ma za sebou hrac, ktery ve stare vezi (10 pater a boss) vyhral patro n.
-- Strazce, pres ktereho by se k dalsi etape nedostal, se pocita jako porazeny.
Boj.PREVOD_VEZE = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 13 }

-- Postup z doby jedne rady 13 etap (strazci na 4, 8 a 12, kral 13): porazeny strazce = cele misto s klicem,
-- rozdelane zkousky pomerne (0, 2, 5 nebo 7 pater)
function Boj.zPribehu(etap: number): Postup
	local dungeony: { number } = {}
	for i = 1, Boj.KRAL - 1 do
		dungeony[i] = math.floor(math.clamp(etap - 4 * (i - 1), 0, 4) * Boj.PATER / 4)
	end
	return { dungeony = dungeony, kralPadl = etap >= 13 }
end

function Boj.klicu(dungeony: { number }): number
	local pocet = 0
	for i = 1, Boj.KRAL - 1 do
		if (dungeony[i] or 0) >= Boj.PATER then
			pocet += 1
		end
	end
	return pocet
end

-- Kolik souperu uz hrac poprve porazil (0 az Boj.POCET_PATER)
function Boj.vyhranych(p: Postup): number
	local pocet = if p.kralPadl then 1 else 0
	for i = 1, Boj.KRAL - 1 do
		pocet += p.dungeony[i] or 0
	end
	return pocet
end

-- Je tohle misto uz cele dobojovane?
function Boj.dohrany(dungeon: number, p: Postup): boolean
	if dungeon == Boj.KRAL then
		return p.kralPadl
	end
	return (p.dungeony[dungeon] or 0) >= Boj.PATER
end

-- Smi hrac dovnitr? Misto na dalsim ostrove chce ten ostrov, kral tri klice.
function Boj.otevreny(dungeon: number, p: Postup, zony: { number }): boolean
	if dungeon == Boj.KRAL then
		return p.kralPadl or Boj.klicu(p.dungeony) >= Boj.KRAL - 1
	end
	return Zony.ma(zony, dungeon)
end

-- Cislo soupere, na ktereho je v danem miste rada. Po poslednim patre se opakuje strazce (nebo kral).
function Boj.dalsi(dungeon: number, p: Postup): number
	if dungeon == Boj.KRAL then
		return Boj.POCET_PATER
	end
	return Boj.PATER * (dungeon - 1) + math.min((p.dungeony[dungeon] or 0) + 1, Boj.PATER)
end

-- Kam ma hrac jit bojovat: prvni otevrene nedobojovane misto. nil = vsechno otevrene uz vyhral.
function Boj.doporuceny(p: Postup, zony: { number }): number?
	for dungeon in Boj.DUNGEONY do
		if Boj.otevreny(dungeon, p, zony) and not Boj.dohrany(dungeon, p) then
			return dungeon
		end
	end
	return nil
end

function Boj.etapa(patro: number): Etapa
	return ETAPY[math.clamp(patro, 1, #ETAPY)]
end

-- Jmeno soupere nad jeho hlavou v arene (strazce jmenem, jinak nil = druh a level)
function Boj.jmenoSoupere(patro: number): string?
	return Boj.etapa(patro).jmeno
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
function Boj.koruna(kralPadl: boolean, korun: number): number
	if not kralPadl then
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

-- Tym soupere podle jeho cisla (1 az Boj.POCET_PATER) v poradi nastupu, posledni je hlavni souper.
-- koruna = odveta krale (Boj.koruna), nil = bezny pribeh.
function Boj.tymSoupere(patro: number, koruna: number?): { Bojovnik }
	local etapa = Boj.etapa(patro)
	local odveta = if koruna and etapa.kral then ODVETY[koruna] else nil
	local navic = if odveta then odveta.zivoty else 1
	local tym: { Bojovnik } = {}
	for _, p in etapa.pred do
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

-- Zlato za vyhru. Opakovana vyhra dava min: strazce desetinu (jde porazit porad dokola), kral ctvrtinu.
function Boj.odmena(patro: number, poprve: boolean): number
	local etapa = Boj.etapa(patro)
	return if poprve then etapa.zlato else math.floor(etapa.zlato / (if etapa.kral then 4 else 10))
end

-- Gemy za prvni vyhru. Zkousky je davaji jen na 3., 6. a 9. patre, dohromady tedy stejne jako driv za 13 etap.
function Boj.gemy(patro: number): number
	local etapa = Boj.etapa(patro)
	if etapa.kral then
		return Config.GEMY.ZA_BOSSE
	elseif etapa.strazce then
		return Config.GEMY.ZA_STRAZCE
	end
	return if etapa.patro % 3 == 0 then Config.GEMY.ZA_PATRO else 0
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
