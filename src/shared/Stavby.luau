--!strict
-- Stavby na ostrove (zadani autora 19. 12.): habitaty pro mazlicky a zahony farmy stavi hrac volne,
-- hrad lihne stoji uprostred od zacatku. Ciste vypocty bez instanci: stejna pravidla pouziva klient
-- pro nahled (zeleny nebo cerveny pudorys) i server, ktery o umisteni rozhoduje.
--
-- Misto stavby = cislo ostrova a cele souradnice stredu vzhledem ke stredu ostrova (viz Obrys.luau).
local Config = require(script.Parent.Config)
local Dekorace = require(script.Parent.Dekorace)
local Druhy = require(script.Parent.Druhy)
local Obrys = require(script.Parent.Obrys)
local Pozemky = require(script.Parent.Pozemky)
local Stavenist = require(script.Parent.Stavenist)
local Zony = require(script.Parent.Zony)

local Stavby = {}

-- uroven ma jen farma (1 az Plodiny.NEJVIC_UROVEN, viz Plodiny.urovenFarmy)
-- r = otoceni stavby: 0 az 3 ctvrtotacky kolem stredu (nil = 0, stavba ulozena pred otacenim), viz Stavby.svet
-- kropeni, puda, strasak = stupen vybavy farmy 1 az 3 (nil = nekoupena, viz Plodiny.VYBAVA)
export type Misto = {
	o: number,
	x: number,
	z: number,
	uroven: number?,
	r: number?,
	kropeni: number?,
	puda: number?,
	strasak: number?,
	s: number?, -- strana pozemku farmy (nil = 8, viz Stavby.stranaFarmy)
	plevel: number?, -- jen prvni farma: bity trsu, ktere na ni jeste rostou (nil = vyklizena, viz Stavby.prvniFarma)
	stavba: number?, -- jen ruiny: dostavovana stavba, bity hotovych casti (nil = ruina je jeste zarostla; viz Stavby.DOSTAVBA)
	stavi: Stavenist.Stavi?, -- prave se stavi nebo rekonstruuje (nil = hotovo)
}

export type Habitat = {
	id: number,
	element: string, -- zivel: bydli tu mazlicci, kteri ho maji
	uroven: number, -- 1 az #Config.HABITATY.KAPACITA
	puvodni: boolean?, -- pred 0.30.0, pokud neni misto pro zvetseni
	o: number,
	x: number,
	z: number,
	r: number?, -- otoceni: 0 az 3 ctvrtotacky (nil = 0)
	zlato: number, -- vydelek, ktery ceka v pokladne habitatu
	stavi: Stavenist.Stavi?, -- prave se stavi nebo rekonstruuje (nil = hotovo)
}

-- Co pravidla potrebuji vedet o hraci (profil na serveru, stav na klientovi)
export type Rozlozeni = {
	zony: { number },
	habitaty: { Habitat },
	zahony: { Misto },
	arena: Misto?, -- arena na souboje (nejvys jedna)
	chovna: Misto?, -- chovna na krizeni (nejvys jedna)
	dojo: Misto?, -- Training Dojo (nejvys jedno); cte se pres Stavby.dojo
	ruiny: { [string]: Misto }?, -- zarostle ruiny, ktere hrac jeste neobjevil: "arena" a "chovna" (viz Stavby.RUINY)
	ozdoby: { Dekorace.Ozdoba }?, -- ozdoby ostrova; ctou se pres Stavby.ozdoby
	startHotov: boolean?,
}

Stavby.STRANY = Config.HABITATY.STRANA -- strana pudorysu habitatu podle urovne
Stavby.KUS = 6 -- kolik mista zabira lezici kus neporadku
Stavby.ZAHON = 8 -- strana farmy urovne 1
Stavby.FARMY = { 8, 10, 12, 14, 16 } -- strana farmy podle urovne domku (vzhled k tomu: Uroda.plan)
Stavby.ARENA = 22 -- strana areny (stejna jako Arena.STRANA, hlida Budovy.start)
Stavby.CHOVNA = 20 -- strana chovny (stejna jako Chovna.STRANA, hlida Budovy.start)
Stavby.DOJO = 16 -- strana doja (stejna jako Dojo.STRANA, hlida Systems/Dojo)
-- Slepici dvorek s prvnim vejcem: na volnem travniku prvni parcely vlevo od cesty (mistni souradnice Farmlandu)
Stavby.DVOREK = { x = 36, z = -18, polomer = 9 }
Stavby.CESTA = 4 -- pul sirky cesty stredem ostrova (spawn, hrad, most), na ceste se nestavi
Stavby.NEJVIC_UROVEN = #Config.HABITATY.KAPACITA
Stavby.ELEMENTY = { "Ohen", "Voda", "Zeme", "Vzduch" } -- poradi v nabidce stavby

-- Dojo hrace. S vypnutym prototypem (Config.PROTOTYP.UTOKY) nestoji a nikomu neprekazi, v profilu zustava.
function Stavby.dojo(r: { dojo: Misto? }): Misto?
	return if Config.PROTOTYP.UTOKY == true then r.dojo else nil
end

-- Ozdoby hrace (Shared.Dekorace). Vypnuty prototyp: nestoji a nikomu neprekazi. Polozka s o = 0 lezi v zasobe.
-- Pravidla je znaji jako typ "ozdoba" a misto urovne berou poradi druhu v Dekorace.SEZNAM (urcuje pudorys).
local ZADNE: { Dekorace.Ozdoba } = {}
function Stavby.ozdoby(r: { ozdoby: { Dekorace.Ozdoba }? }): { Dekorace.Ozdoba }
	return if Config.PROTOTYP.OZDOBY == true then r.ozdoby or ZADNE else ZADNE
end

-- Stavby s dvermi, ktere nesmi mirit do skaly (arena, chovna, dojo)
local function maDvere(typ: string): boolean
	return typ == "arena" or typ == "chovna" or typ == "dojo"
end

-- Strana pudorysu. Habitat roste s urovni.
function Stavby.strana(typ: string, uroven: number?): number
	if typ == "zahon" then
		return Stavby.FARMY[math.clamp(uroven or 1, 1, #Stavby.FARMY)]
	elseif typ == "arena" then
		return Stavby.ARENA
	elseif typ == "chovna" then
		return Stavby.CHOVNA
	elseif typ == "dojo" then
		return Stavby.DOJO
	elseif typ == "ozdoba" then
		return Dekorace.SEZNAM[math.clamp(uroven or 1, 1, #Dekorace.SEZNAM)].strana
	end
	return Stavby.STRANY[math.clamp(uroven or 1, 1, #Stavby.STRANY)]
end

-- Strana stojici farmy. S urovni roste, ale jen kdyz je kolem misto (Stavby.rustFarmy), proto se uklada zvlast.
function Stavby.stranaFarmy(m: Misto): number
	local s = m.s
	return if typeof(s) == "number" and table.find(Stavby.FARMY, s) then s else Stavby.ZAHON
end

-- Poradi teto velikosti ve FARMY: pro pravidla (lze, volnoPredDvermi) to je "uroven" pudorysu
function Stavby.velikostFarmy(m: Misto): number
	return table.find(Stavby.FARMY, Stavby.stranaFarmy(m)) or 1
end

-- Stojici stavba muze mit puvodni pudorys. Nova stavba, presun i rust uz pouziji novy.
local stareStrany = { 12, 16, 20 }
function Stavby.stranaHabitatu(h: Habitat): number
	return if h.puvodni then stareStrany[h.uroven] else Stavby.strana("habitat", h.uroven)
end

function Stavby.vybeh(h: Habitat): number
	return Stavby.stranaHabitatu(h) / 2 - 2.8
end

function Stavby.jeElement(element: unknown): boolean
	return typeof(element) == "string" and Druhy.BARVY_ELEMENTU[element] ~= nil
end

function Stavby.kapacita(uroven: number): number
	return Config.HABITATY.KAPACITA[math.clamp(uroven, 1, Stavby.NEJVIC_UROVEN)]
end

-- Cena dalsiho habitatu, kdyz jich hrac uz ma `pocet`
function Stavby.cenaHabitatu(pocet: number): number
	local ceny = Config.HABITATY.CENY
	return ceny[math.min(pocet + 1, #ceny)]
end

-- Cena vylepseni habitatu z dane urovne (nil = uz je nejvyssi)
function Stavby.cenaVylepseni(uroven: number): number?
	return Config.HABITATY.VYLEPSENI[uroven]
end

-- Smi mazlicek daneho druhu bydlet v habitatu tohoto zivlu? Krizenec smi do obou svych zivlu.
function Stavby.muzeBydlet(druh: Druhy.Druh, element: string): boolean
	return table.find(druh.elementy, element :: any) ~= nil
end

-- Ma hrac ostrov? Ostrovy nejdou popořadě (na rozcesti si hrac vybira), proto se pta na kazdy zvlast.
function Stavby.ma(zony: { number }, o: number): boolean
	return Zony.ma(zony, o)
end

-- Kolik ostrovu hrac ma (vcetne domovskeho). Neni to cislo posledniho ostrova: na to je Stavby.ma.
function Stavby.pocetOstrovu(zony: { number }): number
	return Zony.ostrovu(zony)
end

-- Otoceni stavby (napad autora N4, 20. 12.): 0 az 3 ctvrtotacky kolem svisle osy ve stredu stavby.
-- Pudorysy jsou ctverce, takze se s otocenim nemeni, co stavba zabira: meni se jen, kam miri jeji
-- dvere (bez otoceni k -Z, tedy ke clunu). Presne matice bez zaokrouhlovaci chyby sinu a kosinu.
local OTOCENI: { [number]: CFrame } = {
	[0] = CFrame.new(),
	[1] = CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0),
	[2] = CFrame.new(0, 0, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1),
	[3] = CFrame.new(0, 0, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0),
}
-- Kam miri dvere otocene stavby v souradnicich ostrova (dx, dz)
local SMER_DVERI: { [number]: { number } } = { [0] = { 0, -1 }, [1] = { -1, 0 }, [2] = { 0, 1 }, [3] = { 1, 0 } }

-- Je `r` platne otoceni (cele cislo 0 az 3)? Kontroluje server u zprav Postavit a Presunout.
function Stavby.jeOtoceni(r: unknown): boolean
	return typeof(r) == "number" and r % 1 == 0 and r >= 0 and r <= 3
end

-- Otoceni z profilu nebo ze stavu: cokoli jineho nez 0 az 3 je 0
function Stavby.otoceni(r: unknown): number
	return if Stavby.jeOtoceni(r) then r :: number else 0
end

function Stavby.smerDveri(r: number?): (number, number)
	local smer = SMER_DVERI[Stavby.otoceni(r)]
	return smer[1], smer[2]
end

-- Stred stavby ve svete. domov = povrch domovskeho ostrova. r = otoceni stavby (nil = 0):
-- stavitele kladou dily vuci tomuto mistu, takze se s nim otoci cela stavba vcetne dveri.
-- Stavba stoji na zemi ve vysce sveho stredu (Farmland ma terasy, Obrys.vyska); pres hranu terasy
-- stavet nejde (Stavby.lze), takze cely pudorys lezi na jedne rovine.
function Stavby.svet(domov: CFrame, o: number, x: number, z: number, r: number?): CFrame
	return Pozemky.stred(domov, o) * CFrame.new(x, Obrys.vyska(o, x, z), z) * OTOCENI[Stavby.otoceni(r)]
end

local function prekryv(ax: number, az: number, a: number, bx: number, bz: number, b: number): boolean
	local dosah = (a + b) / 2
	return math.abs(ax - bx) < dosah and math.abs(az - bz) < dosah
end

-- Arena a chovna maji dvere a pred nimi ctverec PRED_DVERMI, kde stoji hrac u vyzvy (viz Stavby.volnoPredDvermi)
Stavby.PRED_DVERMI = 6

-- Stred ctverce PRED_DVERMI pred dvermi stavby se stranou `s` na miste x, z
function Stavby.predDvermi(x: number, z: number, s: number, otoceni: number?): (number, number)
	local dx, dz = Stavby.smerDveri(otoceni)
	local daleko = s / 2 + Stavby.PRED_DVERMI / 2
	return x + dx * daleko, z + dz * daleko
end

-- Arena a chovna: lezi ctverec pred dvermi na stejne rovine jako stavba? Dvere nesmi mirit do skalni steny
-- terasy ani nad sraz (tvrde pravidlo, hlida ho Stavby.lze). Schody v ceste stoupaji po pul studu: rozdil
-- do DVERE_SCHOD se bere jako stejna rovina, at stavba u cesty smi mit dvere k ni.
Stavby.DVERE_SCHOD = 1
function Stavby.dvereNaRovine(o: number, x: number, z: number, s: number, otoceni: number?): boolean
	local xd, zd = Stavby.predDvermi(x, z, s, otoceni)
	local zem = Obrys.vyska(o, x, z)
	local d = Stavby.PRED_DVERMI / 2
	for _, roh in { { 0, 0 }, { -d, -d }, { d, -d }, { -d, d }, { d, d } } do
		if math.abs(Obrys.vyska(o, xd + roh[1], zd + roh[2]) - zem) > Stavby.DVERE_SCHOD then
			return false
		end
	end
	return true
end

function Stavby.uHradu(o: number, x: number, z: number, s: number): boolean
	return o == 1 and x - s / 2 < -Config.HRAD.OD_CESTY and z - s / 2 < Config.HRAD.KONEC
end

-- Pod kridly hradu nechame pruchod, pokud uz na miste stoji starsi stavba.
function Stavby.podHradbami(habitaty: { Habitat }, zahony: { Misto }): boolean
	for _, h in habitaty do
		if Stavby.uHradu(h.o, h.x, h.z, Stavby.stranaHabitatu(h)) then return true end
	end
	for _, m in zahony do
		if Stavby.uHradu(m.o, m.x, m.z, Stavby.stranaFarmy(m)) then return true end
	end
	return false
end

-- Misto u mola, kde stoji srdicko, nastenka a vitaci brana (Shared.Navstevy, Nastenka, Prijezd). Velka stavba
-- se tam nevejde, mala ozdoba by jim stala v cele.
local function uMola(o: number, x: number, z: number, pul: number): boolean
	return o == 1 and math.abs(x) - pul < 17 and z - pul < 7 - Config.OSTROV.SPAWN_OD_STREDU
end

-- Prekryva ctverec nektera postavena ozdoba? vynechat = poradi ozdoby, ktera se prave stehuje
local function prekazejiOzdoby(r: Rozlozeni, o: number, x: number, z: number, s: number, vynechat: number?): boolean
	for i, m in Stavby.ozdoby(r) do
		if m.o == o and i ~= vynechat and prekryv(x, z, s, m.x, m.z, Stavby.strana("ozdoba", Dekorace.index(m.id))) then
			return true
		end
	end
	return false
end

-- Da se stavba typu `typ` postavit (nebo presunout) na misto o, x, z?
-- vynechat = stavba, ktera se prave stehuje nebo roste a sama sobe neprekazi: typ a id habitatu nebo poradi zahonu
-- (arena i chovna jsou jen jedna, staci typ "arena" nebo "chovna").
-- uroven = uroven habitatu, o ktery jde (urcuje velikost; novy habitat ma 1).
-- strana = vlastni pudorys stavby misto vychoziho (jen prepocet starych profilu: puvodni maly habitat).
-- Vraci false a duvod: "misto" (spatne souradnice nebo ostrov), "breh", "cesta", "zona" (nekoupena),
-- "neporadek" (v ceste lezi kus neporadku), "obsazeno", "ruina" (stoji tu neobjevena ruina nebo je to pred jejimi dvermi),
-- "terasa" (stavba by lezela pres hranu terasy nebo u basty vrcholu kopce),
-- "dvere" (dvere areny nebo chovny by mirily do steny terasy nebo nad sraz, viz Stavby.dvereNaRovine),
-- "vchod" (jen ozdoba: stala by pred dvermi areny, chovny nebo doja).
-- otoceni = otoceni stavby 0 az 3. Hlida se podle nej jen rovina pred dvermi areny a chovny; nil = volajici
-- otoceni teprve vybira nebo o dvere nejde (pak se dvere nekontroluji).
function Stavby.lze(r: Rozlozeni, typ: string, o: unknown, x: unknown, z: unknown, vynechatTyp: string?, vynechat: number?, uroven: number?, strana: number?, otoceni: number?): (boolean, string?)
	if typeof(o) ~= "number" or typeof(x) ~= "number" or typeof(z) ~= "number" then
		return false, "misto"
	end
	if o % 1 ~= 0 or x % 1 ~= 0 or z % 1 ~= 0 or o < 1 or not Stavby.ma(r.zony, o) then
		return false, "misto"
	end
	local s = strana or Stavby.strana(typ, uroven)
	local pul = s / 2
	if math.abs(x) > Obrys.NEJVETSI or math.abs(z) > Obrys.NEJVETSI then
		return false, "breh"
	end
	-- Cela stavba musi lezet na trave dal od brehu
	for _, roh in { { -pul, -pul }, { pul, -pul }, { -pul, pul }, { pul, pul }, { 0, -pul }, { 0, pul }, { -pul, 0 }, { pul, 0 } } do
		local rx, rz = x + roh[1], z + roh[2]
		if not Obrys.uvnitr(o, rx, rz, Obrys.OKRAJ) then
			return false, "breh"
		end
	end
	if Obrys.uHory(o, x, z, pul) then
		return false, "breh" -- skala hory konci ostrov stejne jako breh
	end
	if math.abs(x) < Stavby.CESTA + pul or Stavby.uHradu(o, x, z, s) or (typ == "ozdoba" and uMola(o, x, z, pul)) then
		return false, "cesta"
	end
	-- Cela stavba musi stat na jedne rovine: ne pres hranu terasy a ne u basty vrcholu
	if Obrys.presHranu(o, z - pul, z + pul) or Obrys.uVrcholu(o, x, z, pul) then
		return false, "terasa"
	end
	-- Dvere areny a chovny musi vest na stejnou rovinu, na ktere stavba stoji
	if otoceni ~= nil and maDvere(typ) and not Stavby.dvereNaRovine(o, x, z, s, otoceni) then
		return false, "dvere"
	end
	-- Zona musi byt hrace. Okraje o kousek dovnitr, at stavba na hranici dvou zon patri jen do te, kde opravdu lezi.
	-- Stavet se da i mezi neporadkem, jen ne pres kus, ktery jeste lezi.
	local zonyStavby: { [number]: boolean } = {}
	for _, rz in { z - pul + 0.5, z, z + pul - 0.5 } do
		local zona = Zony.zonaMista(o, x, rz)
		if not Zony.koupena(r.zony, zona) then
			return false, "zona"
		end
		zonyStavby[zona] = true
	end
	-- Neobjevena ruina drzi sve misto i ctverec pred dvermi: az ji hrac objevi, stoji tam hotova stavba.
	-- Kontroluje se pred neporadkem, ktery na ruine lezi, at hrac cte pravy duvod.
	local ruiny = r.ruiny
	if ruiny then
		for typRuiny, m in ruiny do
			if m.o == o then
				local strana = Stavby.strana(typRuiny)
				local xd, zd = Stavby.predDvermi(m.x, m.z, strana, m.r)
				if prekryv(x, z, s, m.x, m.z, strana) or prekryv(x, z, s, xd, zd, Stavby.PRED_DVERMI) then
					return false, "ruina"
				end
			end
		end
	end
	for zona in zonyStavby do
		local stav = r.zony[zona]
		for kus = 1, Zony.KUSU do
			if Zony.lezi(stav, kus) then
				local kx, kz = Zony.mistoKusu(zona, kus)
				if prekryv(x, z, s, kx, kz, Stavby.KUS) then
					return false, "neporadek"
				end
			end
		end
	end
	-- Dokud novy hrac nema prvni vejce ve vezi, je na travniku slepici dvorek
	local dvorek = Stavby.DVOREK
	if r.startHotov == false and o == 1 and math.abs(x - dvorek.x) < dvorek.polomer + pul and math.abs(z - dvorek.z) < dvorek.polomer + pul then
		return false, "cesta"
	end
	for _, h in r.habitaty do
		if h.o == o and not (vynechatTyp == "habitat" and vynechat == h.id) and prekryv(x, z, s, h.x, h.z, Stavby.stranaHabitatu(h)) then
			return false, "obsazeno"
		end
	end
	for i, m in r.zahony do
		if m.o == o and not (vynechatTyp == "zahon" and vynechat == i) and prekryv(x, z, s, m.x, m.z, Stavby.stranaFarmy(m)) then
			return false, "obsazeno"
		end
	end
	local arena = r.arena
	if arena and arena.o == o and vynechatTyp ~= "arena" and prekryv(x, z, s, arena.x, arena.z, Stavby.ARENA) then
		return false, "obsazeno"
	end
	local chovna = r.chovna
	if chovna and chovna.o == o and vynechatTyp ~= "chovna" and prekryv(x, z, s, chovna.x, chovna.z, Stavby.CHOVNA) then
		return false, "obsazeno"
	end
	local dojo = Stavby.dojo(r)
	if dojo and dojo.o == o and vynechatTyp ~= "dojo" and prekryv(x, z, s, dojo.x, dojo.z, Stavby.DOJO) then
		return false, "obsazeno"
	end
	if prekazejiOzdoby(r, o, x, z, s, if vynechatTyp == "ozdoba" then vynechat else nil) then
		return false, "obsazeno"
	end
	-- Ozdob je hodne a jsou male: pred dvere budovy je hrac postavit nesmi, jinak by si k ni zahradil cestu
	if typ == "ozdoba" and not Stavby.volnoPredDvermi(r, typ, o, x, z, uroven) then
		return false, "vchod"
	end
	return true, nil
end

-- Smi hrac stavbu polozit (nebo presunout) na tohle misto? Jako `lze`, navic musi zustat uzky pruchod k sousedum:
-- steny, ploty a sut ruin presahuji pudorys a stavba natlacena na hranu do nich vypadala zarazena (autor 24. 12.).
-- Dalsi duvod je "tesne". Ozdoby smi stat u stavby, stojici stavby a jejich rust se nemeni (na ty je `lze`).
Stavby.PRUCHOD = 1
Stavby.PRUCHOD_RUINA = 2
-- Je do pruchodu od nejakeho souseda? Druha hodnota: stavba, ktera se vynechava, stoji presne tady.
local function tesne(r: Rozlozeni, typ: string, o: number, x: number, z: number, s: number, vynechat: number?): (boolean, boolean)
	local blizko, naMiste = false, false
	local function soused(m: { o: number, x: number, z: number }, b: number, pruchod: number, jaSam: boolean)
		if m.o ~= o then
			return
		elseif jaSam then
			naMiste = m.x == x and m.z == z -- jen se otaci, kde uz stoji
		elseif prekryv(x, z, s, m.x, m.z, b + 2 * pruchod) then
			blizko = true
		end
	end
	for _, h in r.habitaty do
		soused(h, Stavby.stranaHabitatu(h), Stavby.PRUCHOD, typ == "habitat" and vynechat == h.id)
	end
	for i, m in r.zahony do
		soused(m, Stavby.stranaFarmy(m), Stavby.PRUCHOD, typ == "zahon" and vynechat == i)
	end
	for druhy, m in { arena = r.arena, chovna = r.chovna, dojo = Stavby.dojo(r) } :: { [string]: Misto } do
		soused(m, Stavby.strana(druhy), Stavby.PRUCHOD, vynechat ~= nil and typ == druhy)
	end
	for typRuiny, m in r.ruiny or {} do
		soused(m, Stavby.strana(typRuiny), Stavby.PRUCHOD_RUINA, false)
	end
	return blizko, naMiste
end

function Stavby.lzePolozit(r: Rozlozeni, typ: string, o: unknown, x: unknown, z: unknown, vynechatTyp: string?, vynechat: number?, uroven: number?, strana: number?, otoceni: number?): (boolean, string?)
	local ok, duvod = Stavby.lze(r, typ, o, x, z, vynechatTyp, vynechat, uroven, strana, otoceni)
	if not ok or typ == "ozdoba" or typeof(x) ~= "number" or typeof(z) ~= "number" then
		return ok, duvod
	end
	local s = strana or Stavby.strana(typ, uroven)
	local blizko, naMiste = tesne(r, typ, o :: number, x, z, s, if vynechatTyp == typ then vynechat or 1 else nil)
	if blizko and not naMiste then
		return false, "tesne"
	end
	return true, nil
end

-- Farma roste s urovni domku. Zvetsi pozemek na nejvetsi stranu, ktera se kolem ni vejde (nejvys Stavby.FARMY jeji
-- urovne). Stred se smi posunout jen tak, ze stary pozemek zustane uvnitr noveho: farma se odtahne od cesty nebo
-- od souseda. K ostatnim stavbam nechava pruchod. Kdyz misto neni, zustane, jak je. Vraci, jestli vyrostla.
function Stavby.rustFarmy(r: Rozlozeni, m: Misto): boolean
	local i = table.find(r.zahony, m)
	local ma = Stavby.velikostFarmy(m)
	local cil = math.clamp(m.uroven or 1, 1, #Stavby.FARMY)
	if not i or cil <= ma then
		return false
	end
	for k = cil, ma + 1, -1 do
		local s = Stavby.FARMY[k]
		local posun = (s - Stavby.FARMY[ma]) / 2
		local nx, nz, nejbliz = 0, 0, math.huge
		for dx = -posun, posun do
			for dz = -posun, posun do
				local x, z, d = m.x + dx, m.z + dz, dx * dx + dz * dz
				if d < nejbliz and Stavby.lze(r, "zahon", m.o, x, z, "zahon", i, k) and Stavby.volnoPredDvermi(r, "zahon", m.o, x, z, k) and not tesne(r, "zahon", m.o, x, z, s, i) then
					nx, nz, nejbliz = x, z, d
				end
			end
		end
		if nejbliz < math.huge then
			m.x, m.z, m.s = nx, nz, s
			return true
		end
	end
	return false
end

-- Kdyz stavbe na miste x, z prekazi jina stavba nebo ruina, vrati nejblizsi misto do MAGNET studu, kam polozit jde.
-- Jinak vrati puvodni misto (nahled v Build pak zustane cerveny a cedule napise proc).
local MAGNET = 3
function Stavby.prichytit(r: Rozlozeni, typ: string, o: number, x: number, z: number, vynechatTyp: string?, vynechat: number?, uroven: number?, otoceni: number?): (number, number)
	local ok, duvod = Stavby.lzePolozit(r, typ, o, x, z, vynechatTyp, vynechat, uroven, nil, otoceni)
	if ok or not (duvod == "tesne" or duvod == "obsazeno" or duvod == "ruina") then
		return x, z
	end
	local nx, nz, nejbliz = x, z, math.huge
	for dx = -MAGNET, MAGNET do
		for dz = -MAGNET, MAGNET do
			local d = dx * dx + dz * dz
			if d < nejbliz and Stavby.lzePolozit(r, typ, o, x + dx, z + dz, vynechatTyp, vynechat, uroven, nil, otoceni) then
				nx, nz, nejbliz = x + dx, z + dz, d
			end
		end
	end
	return nx, nz
end

-- Arena a chovna maji dvere (bez otoceni na strane k -Z, viz Stavby.smerDveri) a pred nimi vyzvu.
-- Zustane u dveri volno, kdyz stavba `typ` stane na miste o, x, z s otocenim `otoceni`?
-- 1. Nova stavba (jakakoli) nesmi stat ve ctverci PRED_DVERMI pred dvermi areny nebo chovny, ktera uz stoji.
-- 2. Pred dvermi nove areny nebo chovny nesmi lezet kus neporadku (jeho vyzva by se hraci pletla s vyzvou
--    budovy), stat jina stavba ani vez, a stred ctverce musi byt na trave.
-- uroven = uroven habitatu (urcuje velikost). Jen doporuceni pro vyber mista: stavet jinde hrac smi.
-- (Stavby.PRED_DVERMI a Stavby.predDvermi jsou vys, pouziva je uz Stavby.lze.)
function Stavby.volnoPredDvermi(r: Rozlozeni, typ: string, o: number, x: number, z: number, uroven: number?, otoceni: number?): boolean
	local d = Stavby.PRED_DVERMI
	local s = Stavby.strana(typ, uroven)
	local stojiArena, stojiChovna = r.arena, r.chovna
	if stojiArena and typ ~= "arena" and stojiArena.o == o then
		local ax, az = Stavby.predDvermi(stojiArena.x, stojiArena.z, Stavby.ARENA, stojiArena.r)
		if prekryv(x, z, s, ax, az, d) then
			return false
		end
	end
	if stojiChovna and typ ~= "chovna" and stojiChovna.o == o then
		local cx, cz = Stavby.predDvermi(stojiChovna.x, stojiChovna.z, Stavby.CHOVNA, stojiChovna.r)
		if prekryv(x, z, s, cx, cz, d) then
			return false
		end
	end
	local stojiDojo = Stavby.dojo(r)
	if stojiDojo and typ ~= "dojo" and stojiDojo.o == o then
		local dx, dz = Stavby.predDvermi(stojiDojo.x, stojiDojo.z, Stavby.DOJO, stojiDojo.r)
		if prekryv(x, z, s, dx, dz, d) then
			return false
		end
	end
	if not maDvere(typ) then
		return true
	end
	local xd, zd = Stavby.predDvermi(x, z, s, otoceni)
	-- Dvere nesmi mirit do brehu ani do veze. Cesta stredem ostrova je neblokuje: po ni se chodi.
	if not Obrys.uvnitr(o, xd, zd, Obrys.OKRAJ) or Stavby.uHradu(o, xd, zd, d) then
		return false
	end
	-- Na terasach musi ctverec pred dvermi lezet na stejne rovine jako stavba (ne pod srazem ani ve skale)
	local zem = Obrys.vyska(o, x, z)
	for _, roh in { { 0, 0 }, { -d / 2, -d / 2 }, { d / 2, -d / 2 }, { -d / 2, d / 2 }, { d / 2, d / 2 } } do
		if Obrys.vyska(o, xd + roh[1], zd + roh[2]) ~= zem then
			return false
		end
	end
	for zona, stav in r.zony do
		if stav > 0 and Zony.ostrov(zona) == o then
			for kus = 1, Zony.KUSU do
				if Zony.lezi(stav, kus) then
					local kx, kz = Zony.mistoKusu(zona, kus)
					if prekryv(xd, zd, d, kx, kz, Stavby.KUS) then
						return false
					end
				end
			end
		end
	end
	for _, h in r.habitaty do
		if h.o == o and prekryv(xd, zd, d, h.x, h.z, Stavby.stranaHabitatu(h)) then
			return false
		end
	end
	for _, m in r.zahony do
		if m.o == o and prekryv(xd, zd, d, m.x, m.z, Stavby.stranaFarmy(m)) then
			return false
		end
	end
	local arena = r.arena
	if arena and typ ~= "arena" and arena.o == o and prekryv(xd, zd, d, arena.x, arena.z, Stavby.ARENA) then
		return false
	end
	local chovna = r.chovna
	if chovna and typ ~= "chovna" and chovna.o == o and prekryv(xd, zd, d, chovna.x, chovna.z, Stavby.CHOVNA) then
		return false
	end
	if stojiDojo and typ ~= "dojo" and stojiDojo.o == o and prekryv(xd, zd, d, stojiDojo.x, stojiDojo.z, Stavby.DOJO) then
		return false
	end
	return not prekazejiOzdoby(r, o, xd, zd, d)
end

-- Kusy neporadku, ktere brani stavbe `typ` na miste o, x, z: lezi pod ni, nebo (u areny a chovny) ve ctverci
-- pred jejimi dvermi. Napoveda podle nich hraci ukaze, co presne ma odklidit (Controllers/Hud).
export type Kus = { zona: number, kus: number }
function Stavby.kusyVCeste(r: Rozlozeni, typ: string, o: number, x: number, z: number, uroven: number?, otoceni: number?): { Kus }
	local s = Stavby.strana(typ, uroven)
	local d = Stavby.PRED_DVERMI
	local uDveri = maDvere(typ)
	local xd, zd = Stavby.predDvermi(x, z, s, otoceni)
	local kusy: { Kus } = {}
	for zona, stav in r.zony do
		if stav > 0 and Zony.ostrov(zona) == o then
			for kus = 1, Zony.KUSU do
				if Zony.lezi(stav, kus) then
					local kx, kz = Zony.mistoKusu(zona, kus)
					if prekryv(x, z, s, kx, kz, Stavby.KUS) or (uDveri and prekryv(xd, zd, d, kx, kz, Stavby.KUS)) then
						table.insert(kusy, { zona = zona, kus = kus })
					end
				end
			end
		end
	end
	return kusy
end

-- Po nacteni profilu: kde uz stavba stoji, tam parcela hraci patri a pod stavbou nic nelezi.
-- Rozlozeni parcel a prekazek se muze mezi verzemi zmenit, stavby hrace maji prednost.
function Stavby.uvolnitZony(r: Rozlozeni)
	local stavby: { { o: number, x: number, z: number, s: number } } = {}
	for _, h in r.habitaty do
		table.insert(stavby, { o = h.o, x = h.x, z = h.z, s = Stavby.stranaHabitatu(h) })
	end
	for _, m in r.zahony do
		table.insert(stavby, { o = m.o, x = m.x, z = m.z, s = Stavby.stranaFarmy(m) })
	end
	local arena = r.arena
	if arena then
		table.insert(stavby, { o = arena.o, x = arena.x, z = arena.z, s = Stavby.ARENA })
	end
	local chovna = r.chovna
	if chovna then
		table.insert(stavby, { o = chovna.o, x = chovna.x, z = chovna.z, s = Stavby.CHOVNA })
	end
	local dojo = Stavby.dojo(r)
	if dojo then
		table.insert(stavby, { o = dojo.o, x = dojo.x, z = dojo.z, s = Stavby.DOJO })
	end
	for _, b in stavby do
		for _, rz in { b.z - b.s / 2 + 0.5, b.z, b.z + b.s / 2 - 0.5 } do
			local zona = Zony.zonaMista(b.o, b.x, rz)
			local stav = r.zony[zona]
			if stav == -1 then
				stav = Zony.PLNA
			end
			if stav and stav > 0 then
				for kus = 1, Zony.KUSU do
					local kx, kz = Zony.mistoKusu(zona, kus)
					if prekryv(b.x, b.z, b.s, kx, kz, Stavby.KUS) then
						stav = Zony.bezKusu(stav, kus)
					end
				end
			end
			if stav then
				r.zony[zona] = stav
			end
		end
	end
end

-- Posuny do 45 studu serazene od nejblizsiho (pri shode mensi dx, pak mensi dz). Pocita se jednou.
type Posun = { dx: number, dz: number, d: number }
local serazenePosuny: { Posun }? = nil
local function posuny(): { Posun }
	local hotove = serazenePosuny
	if hotove then
		return hotove
	end
	local nove: { Posun } = {}
	for dx = -45, 45 do
		for dz = -45, 45 do
			table.insert(nove, { dx = dx, dz = dz, d = dx * dx + dz * dz })
		end
	end
	table.sort(nove, function(a: Posun, b: Posun): boolean
		if a.d ~= b.d then
			return a.d < b.d
		end
		if a.dx ~= b.dx then
			return a.dx < b.dx
		end
		return a.dz < b.dz
	end)
	serazenePosuny = nove
	return nove
end

-- Po nacteni profilu: hrad se 24. 12. prestehoval do praveho rohu ostrova. Stavba, ktera by ted stala v jeho pudorysu,
-- se posune na nejblizsi misto, kde stat smi (nejdriv na volnou zem hrace, pak na jeho neuklizenou, nakonec na nekoupenou;
-- zemi pod ni pak srovna uvolnitZony). Kdyz zadne misto neni, zustane a hrad ji necha pruchod.
-- Stejne rozlozeni s uklizenymi zonami: `lze` v nem hlida jen breh, cestu, hrad a ostatni stavby.
-- Nahradni misto (na neuklizene nebo nekoupene zemi) tak nikdy nelezi pres jinou stavbu.
local function bezNeporadku(r: Rozlozeni): Rozlozeni
	-- Parcely ostrova, ktery hrac nema, zustavaji cizi: nahradni misto na nem byt nesmi
	local uklizene = table.create(#r.zony, 0)
	for zona, stav in r.zony do
		if stav == Zony.BEZ_OSTROVA then
			uklizene[zona] = stav
		end
	end
	return { zony = uklizene, habitaty = r.habitaty, zahony = r.zahony, arena = r.arena, chovna = r.chovna, dojo = r.dojo, ruiny = r.ruiny, ozdoby = r.ozdoby, startHotov = r.startHotov }
end

-- Nejblizsi misto, kde stavba stat smi: nejdriv volna zem hrace, pak jeho neuklizena, nakonec nekoupena.
-- Kdyz zadne neni, vraci puvodni misto. volne = bezNeporadku(r), strana = vlastni pudorys (nil = vychozi).
-- otoceni = otoceni areny nebo chovny, se kterym ma na novem miste stat (nil = dvere se nehlidaji).
local function presunout(r: Rozlozeni, volne: Rozlozeni, typ: string, o: number, x: number, z: number, vynechat: number, uroven: number?, strana: number?, otoceni: number?): (number, number)
	local neuklizene: Posun? = nil -- vlastni zeme s prekazkou
	local nekoupene: Posun? = nil
	for _, p in posuny() do -- od nejblizsiho
		local lze, duvod = Stavby.lze(r, typ, o, x + p.dx, z + p.dz, typ, vynechat, uroven, strana, otoceni)
		if lze then
			return x + p.dx, z + p.dz
		end
		if (duvod == "neporadek" and not neuklizene) or (duvod == "zona" and not neuklizene and not nekoupene) then
			if Stavby.lze(volne, typ, o, x + p.dx, z + p.dz, typ, vynechat, uroven, strana, otoceni) then
				if duvod == "neporadek" then
					neuklizene = p
				else
					nekoupene = p
				end
			end
		end
	end
	local kam = neuklizene or nekoupene
	if kam then
		return x + kam.dx, z + kam.dz
	end
	return x, z
end

function Stavby.vyhnoutHradu(r: Rozlozeni)
	local volne = bezNeporadku(r)
	for _, h in r.habitaty do
		local strana = Stavby.stranaHabitatu(h)
		if Stavby.uHradu(h.o, h.x, h.z, strana) then
			-- Puvodni maly habitat se stehuje ve sve velikosti: zkusime novou a pri neuspechu zustane
			h.x, h.z = presunout(r, volne, "habitat", h.o, h.x, h.z, h.id, h.uroven)
		end
	end
	for i, m in r.zahony do
		if Stavby.uHradu(m.o, m.x, m.z, Stavby.stranaFarmy(m)) then
			m.x, m.z = presunout(r, volne, "zahon", m.o, m.x, m.z, i, Stavby.velikostFarmy(m))
		end
	end
	for typ, m in { arena = r.arena, chovna = r.chovna, dojo = r.dojo } :: { [string]: Misto } do
		if Stavby.uHradu(m.o, m.x, m.z, Stavby.strana(typ)) then
			m.x, m.z = presunout(r, volne, typ, m.o, m.x, m.z, 1, nil)
		end
	end
end

-- Svet se zvetsil (Obrys.MERITKO, 20. 12.): misto stavby ze stareho profilu se vynasobi meritkem a zaokrouhli
-- na mrizku staveb. Stavba zustava stejne velka, kolem ni pribude misto.
function Stavby.zvetsitMisto(m: { x: number, z: number }, meritko: number)
	m.x = math.round(m.x * meritko)
	m.z = math.round(m.z * meritko)
end

-- Po prepoctu mist (zvetsitMisto): stavba, ktera by ted stala pres breh, cestu, vez nebo jinou stavbu,
-- se posune na nejblizsi misto, kde stat smi (stejne hledani jako vyhnoutHradu). Kazda stavba se zkousi
-- ve svem skutecnem pudorysu (puvodni maly habitat v malem). Kdyz misto neni, zustane, kde je: o stavbu
-- hrac neprijde. Zemi pod stavbami potom srovna uvolnitZony. Vraci, kolik staveb se posunulo.
function Stavby.poZvetseni(r: Rozlozeni): number
	local volne = bezNeporadku(r)
	local posunuto = 0
	local function srovnat(typ: string, m: { o: number, x: number, z: number }, vynechat: number, uroven: number?, strana: number)
		if Stavby.lze(volne, typ, m.o, m.x, m.z, typ, vynechat, uroven, strana) then
			return
		end
		local x, z = presunout(r, volne, typ, m.o, m.x, m.z, vynechat, uroven, strana)
		if x ~= m.x or z ~= m.z then
			m.x, m.z = x, z
			posunuto += 1
		end
	end
	for _, h in r.habitaty do
		srovnat("habitat", h, h.id, h.uroven, Stavby.stranaHabitatu(h))
	end
	for i, m in r.zahony do
		srovnat("zahon", m, i, nil, Stavby.stranaFarmy(m))
	end
	local arena = r.arena
	if arena then
		srovnat("arena", arena, 1, nil, Stavby.ARENA)
	end
	local chovna = r.chovna
	if chovna then
		srovnat("chovna", chovna, 1, nil, Stavby.CHOVNA)
	end
	return posunuto
end

-- Kopec s terasami (N3): stavba ulozena pred terasami muze lezet pres hranu nebo na vrcholu. Posune se do rady, ve ktere
-- ma stred, na nejblizsi misto, kde stat smi (nejdriv volna zem hrace, pak jeho neuklizena, nakonec nekoupena;
-- totez plati pro stavbu, ktera by od 24. 12. stala ve skale hory (Obrys.uHory), ta smi i na dalsi ostrov hrace;
-- zemi pod ni pak srovna uvolnitZony). Kdyz v te rade misto neni, hleda se kdekoli na ostrove, a kdyz ani
-- tam, zustane stat (o stavbu hrac neprijde, stoji pak ve vysce sveho stredu). Vraci, kolik staveb se posunulo.
-- Nakonec dvere areny a chovny: stavba ulozena dvermi do steny terasy nebo nad sraz (pred pravidlem
-- Stavby.dvereNaRovine) se otoci: nejdriv dvermi k ceste, potom od ni, pak jinam; bere se prvni otoceni,
-- ktere vyhovi a ma pred dvermi volno, jinak prvni, ktere vyhovi. Poloha stavby se tim nemeni.
-- Teprve kdyz nevyhovi zadne, posune se na nejblizsi misto, kde se svym otocenim stat smi.
-- Vola se pri kazdem nacteni profilu: stavba, ktera pres hranu nelezi, se ani nezkouma dal.
function Stavby.poTerasach(r: Rozlozeni): number
	local volne = bezNeporadku(r)
	local posunuto = 0
	local function srovnat(typ: string, m: { o: number, x: number, z: number }, vynechat: number, uroven: number?, strana: number)
		local vHore = Obrys.uHory(m.o, m.x, m.z, strana / 2)
		if not vHore and not Obrys.presHranu(m.o, m.z - strana / 2, m.z + strana / 2) and not Obrys.uVrcholu(m.o, m.x, m.z, strana / 2) then
			return
		end
		local rada = Zony.rada(Zony.zonaMista(m.o, m.x, m.z))
		local nejlepsi: Posun? = nil
		local nejlepsiTrida = 4
		for _, p in posuny() do -- od nejblizsiho
			local x, z = m.x + p.dx, m.z + p.dz
			if Zony.rada(Zony.zonaMista(m.o, x, z)) == rada then
				local lze, duvod = Stavby.lze(r, typ, m.o, x, z, typ, vynechat, uroven, strana)
				local trida = if lze then 1 elseif duvod == "neporadek" then 2 elseif duvod == "zona" then 3 else 4
				if trida > 1 and trida < nejlepsiTrida and not Stavby.lze(volne, typ, m.o, x, z, typ, vynechat, uroven, strana) then
					trida = 4
				end
				if trida < nejlepsiTrida then
					nejlepsi, nejlepsiTrida = p, trida
					if trida == 1 then
						break
					end
				end
			end
		end
		local x, z = m.x, m.z
		if nejlepsi then
			x, z = m.x + nejlepsi.dx, m.z + nejlepsi.dz
		else
			x, z = presunout(r, volne, typ, m.o, m.x, m.z, vynechat, uroven, strana)
			if x == m.x and z == m.z then
				-- V dosahu misto neni (velky vybeh na zastavenem ostrove): hledej jeste na druhe strane cesty
				local jx, jz = presunout(r, volne, typ, m.o, -m.x, m.z, vynechat, uroven, strana)
				if Stavby.lze(volne, typ, m.o, jx, jz, typ, vynechat, uroven, strana) then
					x, z = jx, jz
				end
			end
			if vHore and x == m.x and z == m.z then
				-- Farmland je plny a ve skale stavba zustat nemuze: jeste dalsi ostrovy hrace
				for o = 2, #Config.OSTROVY do
					for _, sx in if Stavby.ma(r.zony, o) then { 20, -20 } else {} do
						local jx, jz = presunout(r, volne, typ, o, sx, 0, vynechat, uroven, strana)
						if Stavby.lze(volne, typ, o, jx, jz, typ, vynechat, uroven, strana) then
							m.o, m.x, m.z = o, jx, jz
							posunuto += 1
							return
						end
					end
				end
				-- Ani tam: vybeh se vejde aspon ve starem mensim pudorysu (pole `puvodni`, uroven i obyvatele zustavaji)
				local h: Habitat? = if typ == "habitat" then (m :: any) :: Habitat else nil
				if h and not h.puvodni then
					h.puvodni = true
					local mala = Stavby.stranaHabitatu(h)
					for _, sx in { m.x, -m.x } do
						local jx, jz = presunout(r, volne, typ, m.o, sx, m.z, vynechat, uroven, mala)
						if Stavby.lze(volne, typ, m.o, jx, jz, typ, vynechat, uroven, mala) then
							m.x, m.z = jx, jz
							posunuto += 1
							return
						end
					end
					h.puvodni = nil
				end
			end
		end
		if x ~= m.x or z ~= m.z then
			m.x, m.z = x, z
			posunuto += 1
		end
	end
	for _, h in r.habitaty do
		srovnat("habitat", h, h.id, h.uroven, Stavby.stranaHabitatu(h))
	end
	for i, m in r.zahony do
		srovnat("zahon", m, i, nil, Stavby.stranaFarmy(m))
	end
	local function srovnatDvere(typ: string, m: Misto, strana: number)
		local puvodni = Stavby.otoceni(m.r)
		if Stavby.dvereNaRovine(m.o, m.x, m.z, strana, puvodni) then
			return
		end
		local nahradni: number? = nil
		-- Nejdriv dvermi k ceste stredem ostrova, potom od ni, nakonec ke clunu a k mostu
		for _, otoceni in { if m.x < 0 then 3 else 1, if m.x < 0 then 1 else 3, 0, 2 } do
			if Stavby.dvereNaRovine(m.o, m.x, m.z, strana, otoceni) then
				if Stavby.volnoPredDvermi(r, typ, m.o, m.x, m.z, nil, otoceni) then
					nahradni = otoceni
					break
				end
				nahradni = nahradni or otoceni
			end
		end
		if nahradni then
			m.r = nahradni
			posunuto += 1
			return
		end
		local x, z = presunout(r, volne, typ, m.o, m.x, m.z, 1, nil, strana, puvodni)
		if x ~= m.x or z ~= m.z then
			m.x, m.z = x, z
			posunuto += 1
		end
	end
	local arena = r.arena
	if arena then
		srovnat("arena", arena, 1, nil, Stavby.ARENA)
		srovnatDvere("arena", arena, Stavby.ARENA)
	end
	local chovna = r.chovna
	if chovna then
		srovnat("chovna", chovna, 1, nil, Stavby.CHOVNA)
		srovnatDvere("chovna", chovna, Stavby.CHOVNA)
	end
	local dojo = Stavby.dojo(r)
	if dojo then
		srovnat("dojo", dojo, 1, nil, Stavby.DOJO)
		srovnatDvere("dojo", dojo, Stavby.DOJO)
	end
	return posunuto
end

-- Arena zdarma pro profil ulozeny pred arenou (20. 12.): nejblizsi misto od stredu jedne strany ostrova,
-- kde arena stat smi. Hleda se stejne jako ve vyhnoutHradu: nejdriv volna zem hrace, potom jeho
-- neuklizena (prekazky pod arenou pak odstrani uvolnitZony). Na nekoupenou zem se nestavi.
-- nil = misto neni, hrac si arenu postavi sam.
-- Stejne se hleda misto pro chovnu (typ "chovna"): ta zkousi nejdriv pravou stranu ostrova, arena levou.
-- Darovana stavba ma stat volne: kolem ni MEZERA_DARU studu k ostatnim stavbam, k vezi a k ceste. Plati jen pro
-- vyber darovaneho mista, rucni stavbu hrace neomezuje (ta smi stat hranou k hrane, viz prekryv).
Stavby.MEZERA_DARU = 2
local function maOdstup(r: Rozlozeni, typ: string, o: number, x: number, z: number): boolean
	local s = Stavby.strana(typ) + 2 * Stavby.MEZERA_DARU
	if Stavby.uHradu(o, x, z, s) or math.abs(x) < Stavby.CESTA + s / 2 then
		return false
	end
	for _, h in r.habitaty do
		if h.o == o and prekryv(x, z, s, h.x, h.z, Stavby.stranaHabitatu(h)) then
			return false
		end
	end
	for _, m in r.zahony do
		if m.o == o and prekryv(x, z, s, m.x, m.z, Stavby.stranaFarmy(m)) then
			return false
		end
	end
	local arena = r.arena
	if arena and typ ~= "arena" and arena.o == o and prekryv(x, z, s, arena.x, arena.z, Stavby.ARENA) then
		return false
	end
	local chovna = r.chovna
	if chovna and typ ~= "chovna" and chovna.o == o and prekryv(x, z, s, chovna.x, chovna.z, Stavby.CHOVNA) then
		return false
	end
	local dojo = Stavby.dojo(r)
	if dojo and typ ~= "dojo" and dojo.o == o and prekryv(x, z, s, dojo.x, dojo.z, Stavby.DOJO) then
		return false
	end
	return true
end

function Stavby.mistoBudovy(r: Rozlozeni, typ: string): Misto?
	local velikost = Stavby.strana(typ)
	local strany = if typ == "chovna" then { 1, -1 } else { -1, 1 }
	local volne: Rozlozeni = { zony = table.clone(r.zony), habitaty = r.habitaty, zahony = r.zahony, arena = r.arena, chovna = r.chovna, dojo = r.dojo, ruiny = r.ruiny, ozdoby = r.ozdoby, startHotov = r.startHotov }
	for i, stav in volne.zony do
		if stav > 0 then
			volne.zony[i] = 0 -- vlastni zeme bez prekazek, nekoupena zustava nekoupena
		end
	end
	local neuklizene: Misto? = nil
	-- Darovana stavba miri dvermi k -Z (otoceni 0). Kde by tak mirila do steny terasy nebo nad sraz, otoci se
	-- k ceste, potom od cesty a nakonec k +Z. nil = na tom miste nevyhovi zadne otoceni, misto se preskoci.
	local function otoceniDaru(o: number, x: number, z: number): number?
		for _, otoceni in { 0, if x < 0 then 3 else 1, if x < 0 then 1 else 3, 2 } do
			if Stavby.dvereNaRovine(o, x, z, velikost, otoceni) then
				return otoceni
			end
		end
		return nil
	end
	for o = 1, #Config.OSTROVY do -- na ostrove, ktery hrac nema, `lze` nic nepovoli
		-- Nejdriv misto s volnem pred dvermi (volnoPredDvermi) a s odstupem od ostatnich staveb (maOdstup),
		-- potom jen s volnem pred dvermi, potom jen s odstupem, nakonec prvni, kam se stavba na ostrove vejde.
		-- V kazde tride vyhrava misto nejbliz stredu sve strany, pri shode prvni zkousena strana.
		local zalozni: { Misto } = {}
		for _, strana in strany do
			local x0 = strana * (Stavby.CESTA + velikost / 2 + 6)
			for _, p in posuny() do -- od nejblizsiho
				local x, z = x0 + p.dx, p.dz
				local lze, duvod = Stavby.lze(r, typ, o, x, z)
				local otoceni = if lze or duvod == "neporadek" then otoceniDaru(o, x, z) else nil
				-- Otoceni 0 se do profilu nepise (nil = 0), jako pred pravidlem o dverich
				local ulozit = if otoceni == 0 then nil else otoceni
				if lze and otoceni then
					local dvere = Stavby.volnoPredDvermi(r, typ, o, x, z, nil, otoceni)
					local odstup = maOdstup(r, typ, o, x, z)
					if dvere and odstup then
						return { o = o, x = x, z = z, r = ulozit }
					end
					local trida = if dvere then 1 elseif odstup then 2 else 3
					if not zalozni[trida] then
						zalozni[trida] = { o = o, x = x, z = z, r = ulozit }
					end
				elseif otoceni and duvod == "neporadek" and not neuklizene and Stavby.lze(volne, typ, o, x, z) then
					neuklizene = { o = o, x = x, z = z, r = ulozit }
				end
			end
		end
		local nahradni = zalozni[1] or zalozni[2] or zalozni[3]
		if nahradni then
			return nahradni
		end
	end
	return neuklizene
end

function Stavby.mistoAreny(r: Rozlozeni): Misto?
	return Stavby.mistoBudovy(r, "arena")
end

-- Ruiny (napad autora N8, 20. 12.): arena a chovna se nekupuji. Stoji na Farmlandu od zacatku jako zarostle
-- ruiny na pevnych mistech vzdalenejsich parcel (arena na druhe rade vpravo, chovna na treti vlevo) a hrac je
-- objevi postupem: koupi parcelu a odklidi kusy, ktere lezi na ruine a pred jejimi dvermi. Odkrytou ruinu
-- potom dostavi kladivem (zadani autora 24. 12.), kazdy uder na jinem miste pristavi ctvrtinu budovy. Potom je
-- to jeho stavba jako kazda jina (jde presunout a otocit). Dvere obou miri k ceste stredem ostrova.
-- Profil: `ruiny[typ]` = kde nedostavena ruina stoji; `arena` / `chovna` = nil znamena, ze ji hrac jeste nema.
--   ruiny[typ].stavba = nil     zarostla ruina
--   ruiny[typ].stavba = 0 az 14 odkryta, hotove casti jsou bity
Stavby.TYPY_RUIN = { "arena", "chovna" }
-- Prvni farma stoji na ostrove od zacatku, jen je zarostla (autor 24. 12.: "farmu prvni ta uz je na mape, ale je
-- zarostla"). Hrac z ni srpem poseka PLEVEL.TRSU trsu (Systems/Farma) a potom je jeho.
Stavby.PLEVEL = {
	TRSU = 6,
	DOSAH = 9, -- z jednoho mista u plotu se dosahne na vsechny
	MISTA = { Vector2.new(-2.5, -2.4), Vector2.new(0.2, -2.7), Vector2.new(2.5, -2.2), Vector2.new(-2.3, 0.2), Vector2.new(0.3, 0), Vector2.new(2.4, 0.3) }, -- od stredu farmy
}
local PRVNI_FARMA = { o = 1, x = 16, z = -24, r = 0 }

-- Zarostla prvni farma na svem miste, nebo na nejblizsim volnem. nil = na ostrove neni kam.
function Stavby.prvniFarma(r: Rozlozeni): Misto?
	local x, z = PRVNI_FARMA.x, PRVNI_FARMA.z
	if not Stavby.lze(r, "zahon", PRVNI_FARMA.o, x, z) then
		x, z = presunout(r, bezNeporadku(r), "zahon", PRVNI_FARMA.o, x, z, 0)
		if not Stavby.lze(r, "zahon", PRVNI_FARMA.o, x, z) then
			return nil
		end
	end
	return { o = PRVNI_FARMA.o, x = x, z = z, r = PRVNI_FARMA.r, uroven = 1, plevel = 2 ^ Stavby.PLEVEL.TRSU - 1 }
end

Stavby.RUINY = {
	arena = { o = 1, x = 29, z = 6, r = 1 },
	chovna = { o = 1, x = -28, z = 30, r = 3 },
} :: { [string]: Misto }

-- Dostavba: kam se do ktere ctvrtiny budovy tluce kladivem (mistni souradnice budovy, dvere miri k -Z).
-- Cast 1 = vlevo vpredu (-X, -Z), 2 = vpravo vpredu, 3 = vlevo vzadu, 4 = vpravo vzadu. Mista jsou od sebe dal
-- nez dvojnasobek dosahu vyzvy (DOSAH_DOSTAVBY), takze se hrac mezi udery musi vzdy presunout.
Stavby.DOSTAVBA = {
	arena = { Vector2.new(-6.5, -6), Vector2.new(6.5, -6), Vector2.new(-6.5, 6), Vector2.new(6.5, 6) },
	chovna = { Vector2.new(-6.5, -7), Vector2.new(6.5, -7), Vector2.new(-8, 5), Vector2.new(8, 5) },
} :: { [string]: { Vector2 } }
Stavby.CASTI = 4
Stavby.DOSTAVENO = 2 ^ Stavby.CASTI - 1
Stavby.DOSAH_DOSTAVBY = 5.8

-- Je cast `i` dostavovane budovy uz hotova?
function Stavby.castHotova(stavba: number, i: number): boolean
	return bit32.band(stavba, bit32.lshift(1, i - 1)) ~= 0
end

-- Kolik casti je hotovych
function Stavby.hotovychCasti(stavba: number): number
	local n = 0
	for i = 1, Stavby.CASTI do
		if Stavby.castHotova(stavba, i) then
			n += 1
		end
	end
	return n
end

-- Kde ma stat ruina hrace, ktery stavbu `typ` jeste nema: na pevnem miste, a kdyz tam uz stoji jeho stavba
-- (profil pred ruinami), na nejblizsim miste, kde nic nestoji (zeme nemusi byt jeho ani uklizena). Prednost
-- ma misto, kde je volno i pred dvermi. nil = na ostrove neni kam, stavbu pak hrac dostane do zasoby.
function Stavby.mistoRuiny(r: Rozlozeni, typ: string): Misto?
	local pevne = Stavby.RUINY[typ]
	if not pevne or not Stavby.ma(r.zony, pevne.o) then
		return nil
	end
	local volne = bezNeporadku(r)
	local nouzove: Misto? = nil
	for _, p in posuny() do -- od nejblizsiho
		local x, z = pevne.x + p.dx, pevne.z + p.dz
		if Stavby.lze(volne, typ, pevne.o, x, z, nil, nil, nil, nil, Stavby.otoceni(pevne.r)) then
			local misto: Misto = { o = pevne.o, x = x, z = z, r = pevne.r }
			if Stavby.volnoPredDvermi(volne, typ, pevne.o, x, z, nil, pevne.r) then
				return misto
			end
			nouzove = nouzove or misto
		end
	end
	return nouzove
end

-- Smi ruina `typ` stat na miste `m`? (breh, cesta, vez, stavby hrace a jina ruina; zeme nemusi byt jeho)
function Stavby.ruinaPlati(r: Rozlozeni, typ: string, m: Misto): boolean
	return (Stavby.lze(bezNeporadku(r), typ, m.o, m.x, m.z, nil, nil, nil, nil, Stavby.otoceni(m.r)))
end

-- Parcely, ktere si hrac musi koupit, nez ruinu objevi: ty, na kterych ruina stoji, a ta pred jejimi dvermi
local function zonyRuiny(typ: string, m: Misto): { number }
	local s = Stavby.strana(typ)
	local zony: { number } = {}
	local xd, zd = Stavby.predDvermi(m.x, m.z, s, m.r)
	for _, bod in { { m.x, m.z - s / 2 + 0.5 }, { m.x, m.z }, { m.x, m.z + s / 2 - 0.5 }, { xd, zd } } do
		local zona = Zony.zonaMista(m.o, bod[1], bod[2])
		if not table.find(zony, zona) then
			table.insert(zony, zona)
		end
	end
	table.sort(zony)
	return zony
end

-- Prvni parcela ruiny, kterou hrac jeste nema (nil = ma vsechny). Napoveda k ni hrace vede.
function Stavby.zonaRuiny(r: Rozlozeni, typ: string): number?
	local m = r.ruiny and r.ruiny[typ]
	if not m then
		return nil
	end
	for _, zona in zonyRuiny(typ, m) do
		if not Zony.koupena(r.zony, zona) then
			return zona
		end
	end
	return nil
end

-- Kusy neporadku, ktere jeste lezi na ruine nebo pred jejimi dvermi (na koupenych parcelach)
function Stavby.kusyRuiny(r: Rozlozeni, typ: string): { Kus }
	local m = r.ruiny and r.ruiny[typ]
	if not m then
		return {}
	end
	return Stavby.kusyVCeste(r, typ, m.o, m.x, m.z, nil, m.r)
end

-- Je ruina odkryta? Hrac ma jeji parcely a na ruine ani pred jejimi dvermi uz nic nelezi.
function Stavby.ruinaOdkryta(r: Rozlozeni, typ: string): boolean
	local m = r.ruiny and r.ruiny[typ]
	return m ~= nil and Stavby.zonaRuiny(r, typ) == nil and #Stavby.kusyRuiny(r, typ) == 0
end

-- Z ruiny je hotova stavba hrace na stejnem miste a se stejnym otocenim
local function probudit(r: Rozlozeni, typ: string, m: Misto)
	if r.ruiny then
		r.ruiny[typ] = nil
	end
	local misto: Misto = { o = m.o, x = m.x, z = m.z, r = m.r }
	if typ == "arena" then
		r.arena = misto
	else
		r.chovna = misto
	end
end

-- Ruiny odkryte ve starsi verzi hry (bez pole `stavba`) jsou rovnou stavby hrace: nic uz nedostavuje.
-- Vola se jen po nacteni profilu. Rozestavena stavba zustava rozestavena.
function Stavby.objevit(r: Rozlozeni): { string }
	local nove: { string } = {}
	for _, typ in Stavby.TYPY_RUIN do
		local m = r.ruiny and r.ruiny[typ]
		if m and m.stavba == nil and Stavby.ruinaOdkryta(r, typ) then
			probudit(r, typ, m)
			table.insert(nove, typ)
		end
	end
	return nove
end

-- Prave odkryte ruiny se daji dostavet. Vraci jejich typy. Vola se po koupi parcely a po uklizeni kusu.
function Stavby.odkryt(r: Rozlozeni): { string }
	local nove: { string } = {}
	for _, typ in Stavby.TYPY_RUIN do
		local m = r.ruiny and r.ruiny[typ]
		if m and m.stavba == nil and Stavby.ruinaOdkryta(r, typ) then
			m.stavba = 0
			table.insert(nove, typ)
		end
	end
	return nove
end

-- Uder kladivem do casti `i`. Vraci, jestli se neco zmenilo a jestli je budova hotova (potom uz je hrace).
function Stavby.dostavet(r: Rozlozeni, typ: string, i: number): (boolean, boolean)
	local m = r.ruiny and r.ruiny[typ]
	local stavba = m and m.stavba
	if not m or not stavba or i % 1 ~= 0 or i < 1 or i > Stavby.CASTI or Stavby.castHotova(stavba, i) then
		return false, false
	end
	stavba += bit32.lshift(1, i - 1)
	m.stavba = stavba
	if stavba < Stavby.DOSTAVENO then
		return true, false
	end
	probudit(r, typ, m)
	return true, true
end

-- Kde v habitatu mazlicci zacinaji, kdyz jich tam bydli `pocet` (posuny od stredu v podilu vybehu).
-- Odtud se pak sami prochazeji (klient, Controllers/Prochazka).
local MISTA = {
	{ Vector3.new(0, 0, 0) },
	{ Vector3.new(-0.7, 0, 0.1), Vector3.new(0.7, 0, 0.1) },
	{ Vector3.new(-0.7, 0, -0.5), Vector3.new(0.7, 0, -0.5), Vector3.new(0, 0, 0.7) },
	{ Vector3.new(-0.7, 0, -0.7), Vector3.new(0.7, 0, -0.7), Vector3.new(-0.7, 0, 0.7), Vector3.new(0.7, 0, 0.7) },
}

function Stavby.mistaTvoru(pocet: number, h: Habitat): { Vector3 }
	local vybeh = Stavby.vybeh(h)
	local mista = {}
	for i, podil in MISTA[math.clamp(pocet, 1, #MISTA)] do
		mista[i] = podil * vybeh
	end
	return mista
end

return Stavby
