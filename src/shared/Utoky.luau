--!strict
-- Utoky mazlicku (napad autora 24. 12.: "pridal bych jim vic utoku, aby si mohl pak v nejaky mistnosti
-- naucit nejaky utok novy nebo vylepsit"). Mazlicek se rodi se dvema utoky (zakladni a zivlovy, pocita je
-- Shared.Boj) a v Training Dojo se nauci az dva dalsi: utoky svych zivlu a ctyri obecne. Kazdy ma tri urovne.
-- Tady jsou seznam, ceny a jeden tah souboje; o cene, uceni a vysledku rozhoduje server
-- (Systems/Dojo, Systems/Souboje), klient podle stejnych cisel jen kresli.
-- Profil mazlicka: `utoky` = { [id] = uroven 1 az 3 } vsechno, co kdy umel, `sloty` = nejvys dve id, se kterymi
-- jde do souboje. Vymeneny utok si uroven pamatuje a vrati se zdarma.
-- Vypnuti: Config.PROTOTYP.UTOKY = false (v souboji zustanou dva puvodni utoky, dojo se neukaze).
--
-- Vyvazeni (prepis do Pythonu, 1500 souboju na dvojici, 24. 12.): mazlicek bez naucenych utoku ma proti
-- strazcum a krali zhruba stejne sance jako drive, krizenec s jednim utokem urovne 1 vyhraje nad kralem
-- typicky o 5 az 40 bodu casteji, zakladni druhy krale neporazi ani se dvema utoky urovne 3 (Zephyrl asi 3 %).
-- Druha kontrola 24. 12.: jeden utok urovne 1 zvedne sanci na vyhru v prumeru o 6 az 26 bodu, urovne 3 o 13 az 38.
-- Stone Guard a Gale Flurry byly nad ostatnimi, Snack Break a Focus samotne skoro nepomahaly.
local Boj = require(script.Parent.Boj)
local Config = require(script.Parent.Config)
local Druhy = require(script.Parent.Druhy)

local Utoky = {}

export type Utok = {
	id: string,
	jmeno: string,
	popis: string, -- jeden kratky radek: co dela
	ucinek: string, -- dve tri slova na tlacitko v souboji
	znak: string, -- obrazek (client/Obrazky)
	jak: string, -- podoba v arene: "silny" | "vic" | "horeni" | "leceni" | "stit" | "omraceni" | "posila"
	zivel: Druhy.Element?, -- nil = obecny utok (nema vyhodu ani nevyhodu)
	vsechny: boolean?, -- utok strazce: pocita se ze vsech jeho zivlu
	zasahy: { number }, -- nasobek sily za kazdy zasah
	ceka: number, -- kolik dalsich tahu se nabiji
	horeni: number?, -- poskozeni za tah (nasobek sily), hori HORI_TAHU tahy
	leceni: number?, -- podil nejvyssich zivotu
	stit: number?, -- o kolik zmensi pristi uder soupere
	omraceni: number?, -- sance, ze souper vynecha tah
	posila: number?, -- nasobek pristiho uderu
	od: number, -- od ktere urovne mazlicka jde naucit
	cena: number, -- zaklad ceny ve zlate
}

Utoky.SLOTU = 2
Utoky.NEJVIC_UROVEN = 3
Utoky.HORI_TAHU = 2
local NASOBEK_UROVNE = { 1, 1.12, 1.25 }
local SOUPER_SLABSI = 0.75 -- naucitelny utok v rukou soupere
Utoky.SANCE_SOUPERE = 0.25 -- jak casto souper pouzije svuj zvlastni utok, kdyz je nabity

Utoky.SEZNAM = {
	{ id = "ember_rush", jmeno = "Ember Rush", popis = "Hits and burns for 2 turns.", ucinek = "Burns 2 turns", znak = "Plamen", jak = "horeni", zivel = "Ohen", zasahy = { 1 }, ceka = 2, horeni = 0.45, od = 2, cena = 160 },
	{ id = "meteor_drop", jmeno = "Meteor Drop", popis = "One huge fiery hit.", ucinek = "Huge hit", znak = "Meteor", jak = "silny", zivel = "Ohen", zasahy = { 2 }, ceka = 3, od = 4, cena = 320 },
	{ id = "healing_rain", jmeno = "Healing Rain", popis = "Restores 25% of your health.", ucinek = "Heals you", znak = "Lek", jak = "leceni", zivel = "Voda", zasahy = {}, ceka = 3, leceni = 0.25, od = 2, cena = 160 },
	{ id = "bubble_shield", jmeno = "Bubble Shield", popis = "Splashes and halves the next hit.", ucinek = "Hit + shield", znak = "Stit", jak = "stit", zivel = "Voda", zasahy = { 0.8 }, ceka = 2, stit = 0.5, od = 4, cena = 320 },
	{ id = "stone_guard", jmeno = "Stone Guard", popis = "Two pebbles and a thick stone wall.", ucinek = "Big shield", znak = "Stit", jak = "stit", zivel = "Zeme", zasahy = { 0.45, 0.45 }, ceka = 2, stit = 0.55, od = 2, cena = 160 },
	{ id = "quake_slam", jmeno = "Quake Slam", popis = "Shakes the ground. May stun.", ucinek = "May stun", znak = "Omraceni", jak = "omraceni", zivel = "Zeme", zasahy = { 1.1 }, ceka = 3, omraceni = 0.4, od = 4, cena = 320 },
	{ id = "gale_flurry", jmeno = "Gale Flurry", popis = "Four quick cuts of wind.", ucinek = "4 hits", znak = "Kombo", jak = "vic", zivel = "Vzduch", zasahy = { 0.37, 0.37, 0.37, 0.37 }, ceka = 2, od = 2, cena = 160 },
	{ id = "thunder_clap", jmeno = "Thunder Clap", popis = "A loud clap. Often stuns.", ucinek = "Often stuns", znak = "Omraceni", jak = "omraceni", zivel = "Vzduch", zasahy = { 1 }, ceka = 3, omraceni = 0.5, od = 4, cena = 320 },
	{ id = "double_tap", jmeno = "Double Tap", popis = "Two fast hits, ready again soon.", ucinek = "2 hits", znak = "Petka", jak = "vic", zasahy = { 0.78, 0.78 }, ceka = 1, od = 1, cena = 100 },
	{ id = "snack_break", jmeno = "Snack Break", popis = "Munch a berry, restore 20% health.", ucinek = "Heals you", znak = "susenka", jak = "leceni", zasahy = {}, ceka = 3, leceni = 0.2, od = 2, cena = 140 },
	{ id = "focus", jmeno = "Focus", popis = "Next attack hits twice as hard.", ucinek = "Next hit x2", znak = "Posila", jak = "posila", zasahy = {}, ceka = 2, posila = 2.3, od = 3, cena = 240 },
	{ id = "head_bonk", jmeno = "Head Bonk", popis = "A mighty bonk. Slow to recharge.", ucinek = "Strong hit", znak = "Krumpac", jak = "silny", zasahy = { 1.9 }, ceka = 3, od = 3, cena = 240 },
} :: { Utok }

-- Utoky strazcu ostrovu: naucit se nedaji
local STRAZCU: { Utok } = {
	{ id = "thorn_crash", jmeno = "Thorn Crash", popis = "", ucinek = "", znak = "Meteor", jak = "silny", vsechny = true, zasahy = { 1.1 }, ceka = 3, od = 1, cena = 0 },
	{ id = "petal_drain", jmeno = "Petal Drain", popis = "", ucinek = "", znak = "Lek", jak = "leceni", vsechny = true, zasahy = { 1 }, ceka = 3, leceni = 0.05, od = 1, cena = 0 },
	{ id = "frost_barrage", jmeno = "Frost Barrage", popis = "", ucinek = "", znak = "Kombo", jak = "vic", vsechny = true, zasahy = { 0.39, 0.39, 0.39 }, ceka = 3, od = 1, cena = 0 },
	{ id = "royal_inferno", jmeno = "Royal Inferno", popis = "", ucinek = "", znak = "Plamen", jak = "horeni", vsechny = true, zasahy = { 0.75 }, ceka = 3, horeni = 0.14, od = 1, cena = 0 },
}

-- Zvlastni utok soupere podle jeho cisla (Shared.Boj). V prvnim dungeonu ho ma jen strazce, dal kazdy hlavni souper
-- podle sveho druhu. Strazci a kral maji vlastni.
local SOUPERU: { [number]: string } = { [10] = "thorn_crash", [20] = "petal_drain", [30] = "frost_barrage", [31] = "royal_inferno" }
local PODLE_DRUHU: { [string]: string } = {
	vodni = "bubble_shield", vzdusny = "gale_flurry", pisek = "stone_guard", para = "ember_rush", led = "bubble_shield",
	blesk = "meteor_drop", lava = "quake_slam", priroda = "stone_guard",
}

local podleId: { [string]: Utok } = {}
local jenStrazce: { [string]: boolean } = {}
for _, u in Utoky.SEZNAM do
	podleId[u.id] = u
end
for _, u in STRAZCU do
	podleId[u.id] = u
	jenStrazce[u.id] = true
end

function Utoky.zapnuto(): boolean
	return Config.PROTOTYP.UTOKY == true
end

function Utoky.najit(id: string): Utok?
	return podleId[id]
end

-- Utok, ktery se da naucit (ne utok strazce)
function Utoky.kNauceni(id: unknown): Utok?
	return if typeof(id) == "string" and not jenStrazce[id] then podleId[id] else nil
end

function Utoky.umiSeNaucit(u: Utok, druh: Druhy.Druh): boolean
	return u.zivel == nil or table.find(druh.elementy, u.zivel) ~= nil
end

-- Utoky, ktere se druh muze naucit: nejdriv jeho zivlu, pak obecne
function Utoky.proDruh(druh: Druhy.Druh): { Utok }
	local seznam: { Utok } = {}
	for _, zivel in druh.elementy do
		for _, u in Utoky.SEZNAM do
			if u.zivel == zivel then
				table.insert(seznam, u)
			end
		end
	end
	for _, u in Utoky.SEZNAM do
		if u.zivel == nil then
			table.insert(seznam, u)
		end
	end
	return seznam
end

function Utoky.nasobekUrovne(uroven: number): number
	return NASOBEK_UROVNE[math.clamp(uroven, 1, #NASOBEK_UROVNE)]
end

export type Cena = { zlato: number, jidlo: number, gemy: number, level: number }

-- Cena urovne 1 (nauceni), 2 a 3 (vylepseni) a uroven mazlicka, kterou potrebuje. nil = vic urovni neni.
function Utoky.cena(u: Utok, uroven: number): Cena?
	if uroven == 1 then
		return { zlato = u.cena, jidlo = math.floor(u.cena / 4), gemy = 0, level = u.od }
	elseif uroven == 2 then
		return { zlato = math.floor(u.cena * 2.5), jidlo = u.cena, gemy = 0, level = math.min(u.od + 2, 10) }
	elseif uroven == 3 then
		return { zlato = u.cena * 6, jidlo = math.floor(u.cena * 2.5), gemy = 3, level = math.min(u.od + 4, 10) }
	end
	return nil
end

-- Cista data z profilu: znama id s urovni 1 az 3 a nejvys dva ruzne naucene sloty. nil = nic nauceneho.
function Utoky.opravit(druhId: string, utoky: unknown, sloty: unknown): ({ [string]: number }?, { string }?)
	local druh = Druhy.najit(druhId)
	if not druh or typeof(utoky) ~= "table" then
		return nil, nil
	end
	local ciste: { [string]: number } = {}
	for id, uroven in utoky :: { [any]: any } do
		local u = Utoky.kNauceni(id)
		if u and Utoky.umiSeNaucit(u, druh) and typeof(uroven) == "number" and uroven == uroven and uroven >= 1 then
			ciste[u.id] = math.floor(math.min(uroven, Utoky.NEJVIC_UROVEN))
		end
	end
	if next(ciste) == nil then
		return nil, nil
	end
	local vybrane: { string } = {}
	if typeof(sloty) == "table" then
		for _, id in sloty :: { any } do
			if typeof(id) == "string" and ciste[id] and not table.find(vybrane, id) and #vybrane < Utoky.SLOTU then
				table.insert(vybrane, id)
			end
		end
	end
	return ciste, vybrane
end

---------------------------------------------------------------------------------------------------
-- Souboj
---------------------------------------------------------------------------------------------------

export type Naucene = { id: string, uroven: number, ceka: number }

-- Bojovnik s utoky a stavy. Zakladni pole jsou stejna jako Boj.Bojovnik (posila se klientovi cely).
export type Bojovnik = Boj.Bojovnik & {
	utoky: { Naucene }?,
	hori: number?, -- kolik tahu jeste hori
	horiSila: number?,
	stit: number?, -- o kolik zmensi pristi uder
	posila: number?, -- nasobek pristiho uderu
	omracen: boolean?,
}

-- Co se pri jednom utoku stalo (server ho posila klientum, ti z nej delaji pohyb a cisla)
export type Vysledek = {
	id: string,
	zasahy: { number },
	nasobek: number, -- vyhoda zivlu
	vyleceno: number,
	stit: boolean,
	posila: boolean,
	zapalil: boolean,
	omracil: boolean,
	kryto: boolean, -- cil mel stit
	zbyva: number, -- zivoty cile po utoku
	moje: number, -- zivoty utocnika po utoku
}

-- Naucene utoky mazlicka pripravene do souboje
function Utoky.doSouboje(utoky: { [string]: number }?, sloty: { string }?): { Naucene }
	local seznam: { Naucene } = {}
	for _, id in sloty or {} do
		local uroven = utoky and utoky[id]
		if uroven and Utoky.kNauceni(id) then
			table.insert(seznam, { id = id, uroven = uroven, ceka = 0 })
		end
	end
	return seznam
end

function Utoky.soupere(patro: number): string?
	return SOUPERU[patro] or (if patro > Boj.PATER then PODLE_DRUHU[Boj.etapa(patro).druh] else nil)
end

-- Jeden utok. `nahoda` da rozptyl a sanci na omraceni. jeSouper = utok pocitace: naucitelne utoky ma slabsi
-- a hrace neomracuje (tah, ve kterem nejde nic delat, by nebavil).
function Utoky.provest(a: Bojovnik, o: Bojovnik, id: string, uroven: number, nahoda: Random, jeSouper: boolean): Vysledek
	local v: Vysledek = {
		id = id, zasahy = {}, nasobek = 1, vyleceno = 0, stit = false, posila = false, zapalil = false, omracil = false,
		kryto = false, zbyva = o.zivoty, moje = a.zivoty,
	}
	local kryti = 1 - (o.stit or 0)
	local posila = a.posila or 1
	local function uder(kolik: number)
		local dal = math.max(1, math.floor(kolik * posila * kryti))
		table.insert(v.zasahy, dal)
		o.zivoty = math.max(0, o.zivoty - dal)
	end

	local u = podleId[id]
	local sila = 1
	if u then
		sila = Utoky.nasobekUrovne(uroven) * (if jeSouper and not u.vsechny then SOUPER_SLABSI else 1)
		local druhA, druhO = Druhy.najit(a.druh), Druhy.najit(o.druh)
		if druhA and druhO and (u.zivel or u.vsechny) then
			v.nasobek = Boj.nasobekElementu(if u.zivel then { u.zivel } else druhA.elementy, druhO.elementy)
		end
		for _, z in u.zasahy do
			uder(a.sila * z * sila * v.nasobek * nahoda:NextNumber(0.9, 1.1))
		end
	else
		local dal, nasobek = Boj.poskozeni(a, o, id, nahoda:NextNumber(0.9, 1.1))
		v.nasobek = nasobek
		uder(dal)
	end
	if #v.zasahy > 0 then
		v.kryto = (o.stit or 0) > 0
		o.stit = nil
		a.posila = nil
	end
	if u then
		if u.horeni and o.zivoty > 0 then
			o.hori = Utoky.HORI_TAHU
			o.horiSila = math.max(1, math.floor(a.sila * u.horeni * sila * v.nasobek))
			v.zapalil = true
		end
		if u.leceni then
			local pred = a.zivoty
			a.zivoty = math.min(a.maxZivoty, a.zivoty + math.floor(a.maxZivoty * u.leceni * sila))
			v.vyleceno = a.zivoty - pred
		end
		if u.stit then
			a.stit = math.min(0.85, u.stit * (1 + (sila - 1) / 2))
			v.stit = true
		end
		if u.posila then
			a.posila = 1 + (u.posila - 1) * sila
			v.posila = true
		end
		if u.omraceni and not jeSouper and o.zivoty > 0 and nahoda:NextNumber() < u.omraceni * (1 + (sila - 1) * 0.6) then
			o.omracen = true
			v.omracil = true
		end
	end
	v.zbyva = o.zivoty
	v.moje = a.zivoty
	return v
end

-- Horeni na konci kola. Vraci poskozeni (0 = nehori).
function Utoky.horet(b: Bojovnik): number
	local tahu = b.hori or 0
	if tahu <= 0 then
		return 0
	end
	b.hori = if tahu > 1 then tahu - 1 else nil
	local dal = math.min(b.zivoty, b.horiSila or 1)
	b.zivoty -= dal
	return dal
end

return Utoky
