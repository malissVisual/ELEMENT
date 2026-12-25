--!strict
-- Data hrace (den 3): zlato a jeho ukladani do DataStore.
-- Zlato je videt u hrace jako atribut "Zlato" (nastavuje ho jen server).
--
-- Ostatni systemy pouzivaji:
--   Data.data(hrac)              - ulozena data hrace, nebo nil, kdyz jeste nejsou nactena
--   Data.pridatZlato(hrac, n)    - prida (nebo ubere) zlato, vraci false, kdyz na to hrac nema
--   Data.poNacteni(funkce)       - zavola se, kdyz jsou data hrace nactena
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dekorace = require(ReplicatedStorage.Shared.Dekorace)
local Dul = require(ReplicatedStorage.Shared.Dul)
local Prani = require(ReplicatedStorage.Shared.Prani)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Navstevy = require(ReplicatedStorage.Shared.Navstevy)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Poklady = require(ReplicatedStorage.Shared.Poklady)
local Porost = require(ReplicatedStorage.Shared.Porost)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zamek = require(ReplicatedStorage.Shared.Zamek)
local Ukoly = require(ReplicatedStorage.Shared.Ukoly)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Staveniste = require(ReplicatedStorage.Shared.Staveniste)
local Vydelek = require(script.Parent.Vydelek)

export type Tvor = {
	id: number, -- jedinecne cislo tvora u hrace
	druh: string, -- id z Shared.Druhy
	level: number,
	xp: number,
	domov: number, -- id habitatu, kde bydli (0 = zatim nikde, nevydelava)
	utoky: { [string]: number }?, -- naucene utoky a jejich uroven (Shared.Utoky); nil = jen dva vrozene
	sloty: { string }?, -- nejvys dva naucene utoky, se kterymi jde do souboje
	trenink: Trenink.Stupne?, -- stupne z Crystal Mine (Shared.Trenink), nil = netrenovany
}

export type Lihen = {
	druh: string,
	konec: number, -- os.time(), kdy se vejce vylihne
	cas: number?, -- kolik sekund lihnuti trvalo celkem (pro ukazatel postupu; stare vejce ho nema)
}

-- Jedno pole na farme. plodina = "" znamena prazdne pole.
export type Pole = {
	plodina: string,
	hotovo: number, -- os.time(), kdy plodina dozraje
}

-- Krizeni, ktere prave bezi v chovne. Vysledek je vylosovany hned, hrac ho uvidi az po case.
export type Krizeni = {
	a: number, -- id rodicu (zustavaji ve svych habitatech)
	b: number,
	druh: string, -- id druhu, ktery se z vejce vylihne
	konec: number, -- os.time(), kdy bude vejce v chovne hotove
	cas: number, -- kolik sekund cekani trva celkem (pro ukazatel postupu)
}

export type DataHrace = {
	verze: number,
	zlato: number,
	tvorove: { Tvor },
	habitaty: { Stavby.Habitat }, -- domovy mazlicku, hrac je stavi volne na ostrove (viz Shared.Stavby)
	dalsiHabitat: number,
	zahony: { Stavby.Misto }, -- farmy: kde stoji a jakou maji uroven (nejvys Plodiny.POCET_POLI); farma i patri poli farma[i]
	arena: Stavby.Misto?, -- arena na souboje (nil = nestoji). Bez ni se ve vezi nebojuje.
	arenaZdarma: boolean, -- hrac ma arenu v zasobe a postavi ji za 0 (stary profil, pro ktery se pri nacteni nenaslo misto)
	chovna: Stavby.Misto?, -- chovna na krizeni (nil = nestoji). Bez ni se nekrizi.
	chovnaZdarma: boolean, -- hrac ma chovnu v zasobe a postavi ji za 0 (stejne jako arenaZdarma)
	dojo: Stavby.Misto?, -- Training Dojo, kde se mazlicci uci utoky (nil = nestoji)
	ruiny: { [string]: Stavby.Misto }, -- ruiny areny a chovny ("arena", "chovna"; viz Stavby.RUINY), jejich `stavba` = dostavene casti. Hotova stavba je v `arena` / `chovna`.
	porost: { number }, -- co na parcelach Farmlandu jeste roste (viz Shared.Porost), jedno cislo na parcelu
	krizeni: Krizeni?, -- co se v chovne prave krizi nebo ceka na vyzvednuti (nil = nic)
	svet: number, -- verze sveta, ve ktere jsou ulozena mista staveb (Obrys.SVET). Profil bez ni je ze sveta 1.
	zony: { number }, -- stav zon vsech ostrovu (viz Shared.Zony): -2 ostrov hrac nema, -1 nekoupena, 0 uklizena, jinak bity lezicich kusu
	ostrovy: number, -- 1 = `zony` maji parcely vsech ostrovu a -2 u tech, ktere hrac nema; profil bez znacky mel ostrovy popořadě
	mosty: { number }, -- useky mostu z rozcesti (viz Shared.Mosty): -1 nestoji, 0 stoji
	dalsiId: number,
	startHotov: boolean, -- hrac uz dostal prvni vejce zdarma (stary profil zacatek preskoci)
	nese: string, -- id druhu vejce, ktere postava nese v naruci ("" = nic)
	pribeh: number, -- 2 = postup je v `dungeony` a `kralPadl`; 1 = jen `patro` ve 13 etapach; profil bez znacky je z doby veze
	lov: number, -- poradi posledniho lovu (Shared.Lov), ze ktereho uz hrac vejce dostal (0 = zadny)
	lovParta: number?, -- posledni lov, za ktery hraci zaplatila posadka (Systems/Parkour); nil = jeste zadny
	partak: number, -- id mazlicka, ktery chodi s hracem (Systems/Partak), 0 = zadny
	tym: { number }, -- id mazlicku do areny v poradi nastupu (Systems/Souboje), nejvys Boj.TYM
	poklad: Poklady.Poklad, -- kusy mapy a zakopana truhla (Shared.Poklady)
	dul: number?, -- os.time posledniho vybrani dolu v jeskyni (Shared.Dul), nil = jeste neni otevreny
	svaciny: number, -- svaciny ze stanku u mola (Shared.Prani), neni to jidlo
	krystaly: number, -- krystaly z jeskyne na trenink mazlicku (Shared.Trenink)
	zily: { number }, -- os.time, kdy krystalove zily v jeskyni dorostou (Shared.Dul.nacistZily), 0 = plna
	skalky: { [string]: number }, -- hnizda na skalkach v mori (Shared.Skalky): zivel -> os.time, od kdy je hraci zase plne
	lihenStoji: boolean, -- hrad lihne stoji od zacatku (od 0.28.0 vzdy true)
	lihen: Lihen?,
	lihen2: Lihen?, -- druhe hnizdo (pass nebo vylepseni hradu). Ulozene vejce zustava, i kdyz pass zrovna nejde overit.
	lihen3: Lihen?, -- treti hnizdo
	hrad: number, -- kolik dalsich hnizd si hrac koupil za gemy (0 az #Config.HRAD.CENA_HNIZDA)
	hnizdo: number, -- uroven rychlosti hnizd (0 az #Config.HRAD.RYCHLOST)
	gemy: number, -- vzacna mena na vylepseni hradu
	nakupy: { string }, -- ID uz zpracovanych nakupu za Robuxy (ochrana proti dvojimu pripsani)
	nasbirano: number, -- zlato k vybrani mimo habitaty (zbytek ze starsich verzi)
	vyberOd: number, -- os.time(), odkdy se pocita dalsi vydelek
	dungeony: { number }, -- posledni porazene patro v kazdem dungeonu (0 az Boj.PATER), poradi jako Boj.DUNGEONY
	kralPadl: boolean, -- hrac uz porazil krale
	patro: number, -- kolik souperu uz hrac poprve porazil, vzdy Boj.vyhranych(data)
	kral: number, -- koruny z odvet krale (0 az Boj.KORUN); pocitaji se az po vyhre nad kralem
	jidlo: number,
	novinky: string?, -- posledni verze update logu, kterou hrac videl (Systems/Novinky)
	ukoly: Ukoly.Zaznam?, -- denni ukoly a razitka (prototyp, Systems/Ukoly); nil = jeste nezacaly
	srdce: number?, -- kolik srdci dali ostrovu hoste (prototyp, Systems/Navstevy); nil = zadne
	srdceDen: Navstevy.Den?, -- dnesni pocty srdci kvuli dennimu stropu; nil = dnes jeste nic
	ozdoby: { Dekorace.Ozdoba }?, -- koupene ozdoby ostrova (prototyp, Systems/Dekorace), o = 0 lezi v zasobe; nil = zadne
	farma: { Pole }, -- vzdy Plodiny.POCET_POLI poli
	objevene: { [string]: boolean }, -- druhy, ktere hrac uz nekdy mel
	melodie: { string }, -- dokoncene melodie z pristavu ("slunce-vlna-musle")
	vzor: string, -- melodie vybrana jako vzor plachty ("" = zadna)
	cil: string, -- melodie, kterou chce hrac priste zahrat ("" = zadna)
}

type Profil = {
	data: DataHrace,
	zmeneno: boolean, -- je co ukladat
	zkusebni: boolean?, -- zkusebni profil ze Studia se nikdy neuklada
	uklada: boolean?, -- prave bezi zapis tohoto profilu
	ztracen: boolean?, -- zamek relace prevzal jiny server: profil se uz nikdy neulozi (Shared.Zamek)
	zamek: string?, -- id relace, pod kterym tento profil drzi zamek v ulozisti
	pusteno: boolean?, -- odchodove ulozeni se povedlo a zamek je pusteny: dalsi zapis uz neni potreba
}

local JMENO_ULOZISTE = "Hraci_v1"
local MAX_NAKUPU = 100 -- kolik poslednich ID nakupu si profil pamatuje
local POKUSU = 4

local Data = {}

-- Jmeno tohoto serveru v zamku relace (Shared.Zamek). Ve Studiu JobId neni, kazde spusteni ma vlastni.
local SERVER = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false)
-- Ve Studiu se cizi zamek nehlida: zkouska na vlastnim profilu nema cekat na server, ktery mezitim zmizel.
-- Zkouska zamku ve Studiu si hlidani zapne: workspace:SetAttribute("HlidatZamek", true) pred Play.
local function hlidatZamek(): boolean
	return not RunService:IsStudio() or workspace:GetAttribute("HlidatZamek") == true
end

local uloziste: DataStore? = nil
local bezUkladani = false -- jen Studio s neulozenou hrou: hraje se bez ukladani
local profily: { [Player]: Profil } = {}
local ukladaSe = 0 -- kolik ulozeni prave bezi (server se nesmi vypnout, dokud nedobehnou)
local relaci = 0 -- kolik profilu tento server nacetl (poradove cislo do id relace)
local poNacteni: { (hrac: Player, data: DataHrace) -> () } = {}

local function prazdnaFarma(): { Pole }
	local farma = {}
	for i = 1, Plodiny.POCET_POLI do
		farma[i] = { plodina = "", hotovo = 0 }
	end
	return farma
end

-- Hnizda hradu jsou v profilu pod temito jmeny (prvni dve jsou tam od starsich verzi)
local HNIZDA = { "lihen", "lihen2", "lihen3" }
Data.HNIZD = #HNIZDA

-- Vejce v hnizde cislo n (nil = prazdne nebo hnizdo neexistuje)
function Data.hnizdo(data: DataHrace, n: number): Lihen?
	local jmeno = HNIZDA[n]
	return if jmeno then (data :: any)[jmeno] else nil
end

function Data.doHnizda(data: DataHrace, n: number, vejce: Lihen?)
	local jmeno = HNIZDA[n]
	if jmeno then
		(data :: any)[jmeno] = vejce
	end
end

-- Kolik vajec ma hrac prave v hnizdech
function Data.vajec(data: DataHrace): number
	local pocet = 0
	for n = 1, #HNIZDA do
		if Data.hnizdo(data, n) then
			pocet += 1
		end
	end
	return pocet
end

local function noveData(): DataHrace
	local data: DataHrace = {
		verze = 3,
		habitaty = {},
		dalsiHabitat = 1,
		zahony = {},
		arena = nil,
		arenaZdarma = false,
		chovna = nil,
		chovnaZdarma = false,
		ruiny = { arena = table.clone(Stavby.RUINY.arena), chovna = table.clone(Stavby.RUINY.chovna) },
		porost = Porost.novy(),
		krizeni = nil,
		svet = Obrys.SVET,
		zony = Zony.nove(),
		ostrovy = 1,
		mosty = Mosty.nove(),
		zlato = Config.ZLATO.NA_ZACATKU,
		tvorove = {},
		dalsiId = 1,
		startHotov = false,
		nese = "",
		pribeh = 2,
		lov = 0,
		poklad = Poklady.nacist(nil),
		partak = 0,
		tym = {},
		skalky = {},
		lihenStoji = true,
		lihen = nil,
		hrad = 0,
		hnizdo = 0,
		gemy = 0,
		svaciny = Prani.SVACIN_NA_ZACATEK,
		krystaly = 0,
		zily = Dul.nacistZily(nil, 0),
		nakupy = {},
		nasbirano = 0,
		vyberOd = os.time(),
		dungeony = { 0, 0, 0 },
		kralPadl = false,
		patro = 0,
		kral = 0,
		jidlo = 0,
		farma = prazdnaFarma(),
		objevene = {},
		melodie = {},
		vzor = "",
		cil = "",
	}
	table.insert(data.zahony, Stavby.prvniFarma(data :: any))
	return data
end

local function klic(hrac: Player): string
	return "hrac_" .. hrac.UserId
end

-- Zkusi funkci nekolikrat, mezi pokusy ceka cim dal dele
local function opakovat<T>(funkce: () -> T): (boolean, T | string)
	local chyba: any = "?"
	for pokus = 1, POKUSU do
		local ok, vysledek = pcall(funkce)
		if ok then
			return true, vysledek
		end
		chyba = vysledek
		if pokus < POKUSU then
			task.wait(2 ^ pokus)
		end
	end
	return false, tostring(chyba)
end

-- Misto stavby z ulozeneho profilu (cele souradnice na ostrove, ktery hrac ma). ma = ktere ostrovy hrac ma.
local function nacistMisto(m: any, ma: { boolean }): Stavby.Misto?
	local o, x, z = m.o, m.x, m.z
	if typeof(o) ~= "number" or typeof(x) ~= "number" or typeof(z) ~= "number" or x ~= x or z ~= z then
		return nil
	end
	if o % 1 ~= 0 or o < 1 or not ma[o] then
		return nil
	end
	-- r = otoceni stavby (20. 12.): profil ulozeny pred otacenim pole nema a stavba stoji jako driv (0)
	return { o = o, x = math.clamp(math.round(x), -90, 90), z = math.clamp(math.round(z), -90, 90), r = Stavby.otoceni(m.r), stavi = Stavenist.nacist(m.stavi, os.time()) }
end

local function obyvatel(data: DataHrace, habitat: number): number
	local pocet = 0
	for _, tvor in data.tvorove do
		if tvor.domov == habitat then
			pocet += 1
		end
	end
	return pocet
end
Data.obyvatel = obyvatel

-- Mazlicky bez domova nastehuje do habitatu, kde je pro ne misto
local function ubytovat(data: DataHrace)
	for _, tvor in data.tvorove do
		local druh = Druhy.najit(tvor.druh)
		if tvor.domov == 0 and druh then
			for _, h in data.habitaty do
				if Stavenist.slouzi(h) and Stavby.muzeBydlet(druh, h.element) and obyvatel(data, h.id) < Stavby.kapacita(h.uroven) then
					tvor.domov = h.id
					break
				end
			end
		end
	end
end

-- Habitat, ktery zustal ve skale hory, protoze pro nej na plnem ostrove neni misto: hrac dostane cenu noveho,
-- i zlato z jeho pokladny a mazlicci se prestehuji. Cisla habitatu jsou po nacteni jejich poradi, proto se srovnaji.
local function uklidSkalu(data: DataHrace)
	for i = #data.habitaty, 1, -1 do
		local h = data.habitaty[i]
		if not Obrys.uHory(h.o, h.x, h.z, Stavby.stranaHabitatu(h) / 2) then
			continue
		end
		Vydelek.usadit(data, os.time()) -- vydelek z doby mimo hru patri jeste do stare pokladny
		local ceny = Config.HABITATY
		local cena = ceny.CENY[math.min(#data.habitaty, #ceny.CENY)] + h.zlato
		for uroven = 1, h.uroven - (if h.stavi and Stavenist.slouzi(h) then 0 else 1) do
			cena += ceny.VYLEPSENI[uroven] or 0
		end
		data.zlato += math.floor(cena)
		table.remove(data.habitaty, i)
		for _, tvor in data.tvorove do
			if tvor.domov == i then
				tvor.domov = 0
			elseif tvor.domov > i then
				tvor.domov -= 1
			end
		end
		for n, zbyly in data.habitaty do
			zbyly.id = n
		end
	end
	data.dalsiHabitat = #data.habitaty + 1
	ubytovat(data)
end

-- Habitaty a domovy mazlicku. Vraci, ktere ostrovy hrac ma (ma[ostrov], viz Zony.maVProfilu).
-- Profil od 0.29.0 ma pole `habitaty`. Starsi profil mel pevne pozemky (jeden vybeh na mazlicka):
-- z kazdeho vybehu se stane habitat prvni urovne na stejnem miste.
-- id = stare id mazlicka -> nove (mazlicci se pri nacteni cisluji znovu od 1).
local function nacistHabitaty(data: DataHrace, ulozene: any, id: { [number]: number }): { boolean }
	local ostrovu = Zony.prvnich(1)
	if typeof(ulozene.habitaty) == "table" then
		ostrovu = Zony.maVProfilu(ulozene.zony, ulozene.ostrovy == 1)
		local noveId: { [number]: number } = {}
		for _, h in ulozene.habitaty do
			if typeof(h) ~= "table" or not Stavby.jeElement(h.element) then
				continue
			end
			local misto = nacistMisto(h, ostrovu)
			if not misto then
				continue
			end
			local cislo = #data.habitaty + 1
			if typeof(h.id) == "number" then
				noveId[h.id] = cislo
			end
			table.insert(data.habitaty, {
				id = cislo,
				element = h.element,
				puvodni = if ulozene.verze ~= 3 or h.puvodni == true then true else nil,
				uroven = if typeof(h.uroven) == "number" then math.clamp(math.floor(h.uroven), 1, Stavby.NEJVIC_UROVEN) else 1,
				o = misto.o,
				x = misto.x,
				z = misto.z,
				r = misto.r,
				zlato = if typeof(h.zlato) == "number" and h.zlato == h.zlato then math.max(0, h.zlato) else 0,
				stavi = misto.stavi,
			})
		end
		for _, tvor in data.tvorove do
			tvor.domov = noveId[tvor.domov] or 0
		end
		-- Co se dostavelo, kdyz hrac nebyl ve hre, je hotove driv, nez se kontroluji domovy. Kazde vylepseni plati
		-- az od sveho konce: vydelek do te doby se zapise jeste do mensi pokladny.
		local ted = os.time()
		local konce: { number } = {}
		for _, h in data.habitaty do
			if h.stavi and h.stavi.konec <= ted then
				table.insert(konce, h.stavi.konec)
			end
		end
		table.sort(konce)
		for _, konec in konce do
			if konec > data.vyberOd then
				Vydelek.usadit(data, konec)
			end
			Staveniste.dokoncit(data, konec, false, true)
		end
	else
		local pole = Pozemky.nacist(ulozene.pozemky, id, #data.tvorove)
		ostrovu = Zony.prvnich(math.floor(#pole / Pozemky.POCET))
		-- Prazdny vybeh dostane zivel vejce, ktere na nej ceka v hnizde, jinak zivly popořadě
		local cekaji: { string } = {}
		for _, jmeno in { "lihen", "lihen2", "lihen3" } do
			local l = ulozene[jmeno]
			local druh = if typeof(l) == "table" and typeof(l.druh) == "string" then Druhy.najit(l.druh) else nil
			if druh then
				table.insert(cekaji, druh.elementy[1])
			end
		end
		local prazdnych = 0
		for index, hodnota in pole do
			if hodnota < 0 then
				continue
			end
			local tvor = data.tvorove[hodnota]
			local druh = tvor and Druhy.najit(tvor.druh)
			local element: string
			if druh then
				element = druh.elementy[1]
			else
				prazdnych += 1
				element = cekaji[prazdnych] or Stavby.ELEMENTY[(prazdnych - 1) % #Stavby.ELEMENTY + 1]
			end
			local o, misto = Pozemky.misto(index)
			local cislo = #data.habitaty + 1
			table.insert(data.habitaty, { id = cislo, element = element, uroven = 1, puvodni = true, o = o, x = misto.X, z = misto.Z, zlato = 0 })
			if tvor then
				tvor.domov = cislo
			end
		end
	end
	data.dalsiHabitat = #data.habitaty + 1
	-- Mazlicek smi bydlet jen v habitatu sveho zivlu, kde je misto. Jinak je zatim bez domova.
	local obsazeno: { [number]: number } = {}
	for _, tvor in data.tvorove do
		local h = data.habitaty[tvor.domov]
		local druh = Druhy.najit(tvor.druh)
		local pocet = obsazeno[tvor.domov] or 0
		if h and druh and Stavby.muzeBydlet(druh, h.element) and pocet < Stavby.kapacita(h.uroven) then
			obsazeno[tvor.domov] = pocet + 1
		else
			tvor.domov = 0
		end
	end
	ubytovat(data)
	return ostrovu
end

-- Ozdoby ostrova. Neznamy druh se zahodi. Ozdoba, ktera na svem miste stat nemuze (cizi ostrov, jina
-- stavba), jde do zasoby: hrac ji zaplatil a postavi si ji jinam. Cte se nakonec, az vsechny stavby stoji.
local function nacistOzdoby(data: DataHrace, ulozene: any)
	if typeof(ulozene) ~= "table" then
		return
	end
	local ozdoby: { Dekorace.Ozdoba } = {}
	data.ozdoby = ozdoby
	for _, u in ulozene do
		if #ozdoby >= Dekorace.STROP then
			break
		end
		local index = if typeof(u) == "table" then Dekorace.index(u.id) else nil
		if index then
			local lze, duvod = Stavby.lze(data :: any, "ozdoba", u.o, u.x, u.z, nil, nil, index)
			local stoji = lze or duvod == "vchod" -- dvere k ni hrac natocil pozdeji, nemizi mu kvuli tomu
			table.insert(ozdoby, {
				id = u.id,
				o = if stoji then u.o else 0,
				x = if stoji then u.x else 0,
				z = if stoji then u.z else 0,
				r = Stavby.otoceni(u.r),
			})
		end
	end
	if #ozdoby == 0 then
		data.ozdoby = nil
	end
end

-- Doplni chybejici polozky (kdyz v dalsich dnech pribudou nove)
local function opravit(ulozene: any): DataHrace
	local data = noveData()
	if typeof(ulozene) == "table" then
		data.zahony = {} -- prvni farmu z noveho profilu nahradi ulozene farmy
		-- Ruiny se urci az podle nactenych staveb (niz): do te doby zadne nestoji, at stavbam ze stareho profilu neprekazi
		data.ruiny = {}
		if typeof(ulozene.zlato) == "number" then
			data.zlato = math.max(0, math.floor(ulozene.zlato))
		end
		local id: {[number]: number} = {}
		if typeof(ulozene.tvorove) == "table" then
			for _, t in ulozene.tvorove do
				if typeof(t) == "table" and typeof(t.druh) == "string" and Druhy.najit(t.druh) then
					if typeof(t.id) == "number" and t.id > 0 then
						id[t.id] = #data.tvorove + 1
					end
					local utoky, sloty = Utoky.opravit(t.druh, t.utoky, t.sloty)
					table.insert(data.tvorove, {
						id = #data.tvorove + 1,
						druh = t.druh,
						utoky = utoky,
						sloty = sloty,
						trenink = Trenink.nacist(t.trenink),
						level = if typeof(t.level) == "number" then math.clamp(math.floor(t.level), 1, Config.TVOROVE.MAX_LEVEL) else 1,
						xp = if typeof(t.xp) == "number" then math.max(0, math.floor(t.xp)) else 0,
						domov = if typeof(t.domov) == "number" then t.domov else 0, -- stare id habitatu, prepise nacistHabitaty
					})
				end
			end
		end
		data.dalsiId = #data.tvorove + 1
		data.partak = if typeof(ulozene.partak) == "number" then id[ulozene.partak] or 0 else 0
		-- Tym do areny: mazlicci dostali nova id, neplatne a dvojite kusy vypadnou. Profil bez tymu dostane nejsilnejsi.
		local tym: { number } = {}
		if typeof(ulozene.tym) == "table" then
			for _, stare in ulozene.tym do
				if typeof(stare) == "number" and id[stare] then
					table.insert(tym, id[stare])
				end
			end
		end
		data.tym = Boj.platnyTym(tym, data.tvorove)
		if #data.tym == 0 then
			data.tym = Boj.nejsilnejsi(data.tvorove)
		end
		if typeof(ulozene.vyberOd) == "number" then
			data.vyberOd = math.min(ulozene.vyberOd, os.time())
		end
		local ostrovu = nacistHabitaty(data, ulozene, id) -- muze vyberOd posunout
		for n, jmeno in HNIZDA do
			local l = ulozene[jmeno]
			if typeof(l) == "table" and typeof(l.druh) == "string" and typeof(l.konec) == "number" and Druhy.najit(l.druh) then
				Data.doHnizda(data, n, { druh = l.druh, konec = l.konec, cas = if typeof(l.cas) == "number" and l.cas > 0 then l.cas else nil })
			end
		end
		local hrad, hnizdo, gemy = ulozene.hrad, ulozene.hnizdo, ulozene.gemy
		data.hrad = if typeof(hrad) == "number" and hrad % 1 == 0 then math.clamp(hrad, 0, #Config.HRAD.CENA_HNIZDA) else 0
		data.hnizdo = if typeof(hnizdo) == "number" and hnizdo % 1 == 0 then math.clamp(hnizdo, 0, #Config.HRAD.RYCHLOST) else 0
		data.gemy = if typeof(gemy) == "number" and gemy == gemy then math.max(0, math.floor(gemy)) else 0
		data.svaciny = Prani.nacistSvaciny(ulozene.svaciny)
		local krystaly = ulozene.krystaly
		data.krystaly = if typeof(krystaly) == "number" and krystaly == krystaly then math.clamp(math.floor(krystaly), 0, 1e6) else 0
		if typeof(ulozene.nakupy) == "table" then
			for _, id in ulozene.nakupy do
				if typeof(id) == "string" and #data.nakupy < MAX_NAKUPU then
					table.insert(data.nakupy, id)
				end
			end
		end
		-- Zacatek s prvnim vejcem: profil ulozeny pred nim ho preskoci. Nesene vejce zustava.
		local nese = ulozene.nese
		-- Od hnizd na skalkach (Shared.Skalky) muze hrac nest vejce kterehokoli druhu
		data.nese = if typeof(nese) == "string" and Druhy.najit(nese) ~= nil then nese else ""
		-- Lov z budoucnosti by hrace pripravil o vejce: nejvys ten prave bezici
		local lov = ulozene.lov
		if typeof(lov) == "number" and lov % 1 == 0 and lov > 0 then
			data.lov = math.min(lov, os.time() // Lov.PERIOD)
		end
		local parta = ulozene.lovParta
		if typeof(parta) == "number" and parta % 1 == 0 and parta > 0 then
			data.lovParta = math.min(parta, os.time() // Lov.PERIOD)
		end
		data.poklad = Poklady.nacist(ulozene.poklad)
		if typeof(ulozene.skalky) == "table" then
			for zivel, kdy in ulozene.skalky do
				-- Cekani nikdy neni delsi nez hodina, i kdyby v profilu bylo nesmyslne cislo
				if Stavby.jeElement(zivel) and typeof(kdy) == "number" and kdy == kdy then
					data.skalky[zivel] = math.min(kdy, os.time() + 3600)
				end
			end
		end
		data.startHotov = if typeof(ulozene.startHotov) == "boolean" then ulozene.startHotov else true
		if data.nese == "" and (#data.tvorove > 0 or Data.vajec(data) > 0) then
			data.startHotov = true
		end
		-- Zahony: od 0.29.0 maji vlastni misto. Starsi profil ma jen pocet (bez nej vsechny) na puvodnich mistech.
		-- Od 20. 12. je zahon farma s urovni (od 24. 12. 1 az 5). Farma ulozena bez urovne dostane 3,
		-- at hrac neprijde o plodiny, ktere uz sazel (Plodiny.urovenFarmy).
		local zahonu = 0
		if typeof(ulozene.zahony) == "table" then
			for _, m in ulozene.zahony do
				if #data.zahony < Plodiny.POCET_POLI and typeof(m) == "table" then
					local misto = nacistMisto(m, ostrovu)
					if misto then
						misto.uroven = Plodiny.urovenFarmy(m)
						misto.s = if table.find(Stavby.FARMY, (m :: any).s) then (m :: any).s else nil -- strana pozemku
						local plevel = (m :: any).plevel
						if typeof(plevel) == "number" and plevel % 1 == 0 and plevel > 0 and plevel < 2 ^ Stavby.PLEVEL.TRSU then
							misto.plevel = plevel
						end
						-- Vybava farmy (24. 12.): starsi profil ji nema, nula se neuklada
						for _, v in Plodiny.VYBAVA do
							local stupen = Plodiny.stupen(m, v.id)
							if stupen > 0 then
								(misto :: any)[v.id] = stupen
							end
						end
						table.insert(data.zahony, misto)
					end
				end
			end
			zahonu = #data.zahony
		else
			local stare = ulozene.zahonu
			zahonu = if typeof(stare) == "number" and stare % 1 == 0 and stare >= 0 and stare <= Plodiny.POCET_POLI then stare else Plodiny.POCET_POLI
		end
		if #data.tvorove == 0 and Data.vajec(data) == 0 and data.startHotov and data.nese == "" then
			data.zlato = math.max(data.zlato, Druhy.MIN_CENA)
		end
		if typeof(ulozene.nasbirano) == "number" then
			data.nasbirano = math.max(0, ulozene.nasbirano)
		end
		if ulozene.pribeh == 2 then
			local patra = if typeof(ulozene.dungeony) == "table" then ulozene.dungeony else {}
			for i = 1, #data.dungeony do
				local patro = patra[i]
				if typeof(patro) == "number" and patro == patro then
					data.dungeony[i] = math.clamp(math.floor(patro), 0, Boj.PATER)
				end
			end
			data.kralPadl = ulozene.kralPadl == true
		elseif typeof(ulozene.patro) == "number" and ulozene.patro == ulozene.patro then
			local etap = math.max(0, math.floor(ulozene.patro))
			-- Profil z doby veze (10 pater a boss) nema znacku pribeh: patra se nejdriv prepocitaji na 13 etap
			if ulozene.pribeh ~= 1 then
				etap = Boj.PREVOD_VEZE[math.min(etap, #Boj.PREVOD_VEZE)] or 0
			end
			local postup = Boj.zPribehu(etap)
			data.dungeony, data.kralPadl = postup.dungeony, postup.kralPadl
		end
		data.patro = Boj.vyhranych(data)
		-- Koruny z odvet krale ma jen ten, kdo ho porazil; stary profil bez pole zacina od nuly
		if typeof(ulozene.kral) == "number" and ulozene.kral == ulozene.kral and data.kralPadl then
			data.kral = math.clamp(math.floor(ulozene.kral), 0, Boj.KORUN)
		end
		if typeof(ulozene.novinky) == "string" then
			data.novinky = string.sub(ulozene.novinky, 1, 16)
		end
		if Ukoly.platny(ulozene.ukoly) then
			data.ukoly = ulozene.ukoly
		end
		data.srdce = Navstevy.nacistSrdce(ulozene.srdce)
		data.srdceDen = Navstevy.nacistDen(ulozene.srdceDen, os.time())
		if typeof(ulozene.jidlo) == "number" then
			data.jidlo = math.max(0, math.floor(ulozene.jidlo))
		end
		if typeof(ulozene.farma) == "table" then
			for i = 1, Plodiny.POCET_POLI do
				local pole = ulozene.farma[i]
				if typeof(pole) == "table" and typeof(pole.plodina) == "string" and typeof(pole.hotovo) == "number" and Plodiny.najit(pole.plodina) then
					data.farma[i] = { plodina = pole.plodina, hotovo = pole.hotovo }
					if typeof(ulozene.zahony) ~= "table" then
						zahonu = math.max(zahonu, i) -- ve starem profilu je osazeny zahon vzdy postaveny
					end
				end
			end
		end
		for i = #data.zahony + 1, zahonu do
			local misto = Plodiny.misto(i)
			table.insert(data.zahony, { o = 1, x = misto.X, z = misto.Z, uroven = Config.FARMA.STARA_UROVEN })
		end
		for i = #data.zahony + 1, Plodiny.POCET_POLI do
			data.farma[i] = { plodina = "", hotovo = 0 } -- na nepostavenem zahonu nic neroste
		end
		-- Svet 2 (20. 12.): ostrovy jsou 1,2x vetsi (Shared.Obrys). Profil ulozeny ve svete 1 (znacku `svet` nema)
		-- ma mista staveb v puvodnim meritku: jednou se prepocitaji, stavby zustanou stejne velke a kolem nich
		-- pribude misto. Arena a chovna se nactou niz, prepocet a kontrola kolizi (Stavby.poZvetseni) jsou az tam.
		local starySvet = not (typeof(ulozene.svet) == "number" and ulozene.svet >= Obrys.SVET)
		if starySvet then
			for _, h in data.habitaty do
				Stavby.zvetsitMisto(h, Obrys.MERITKO)
			end
			for _, m in data.zahony do
				Stavby.zvetsitMisto(m, Obrys.MERITKO)
			end
		end
		data.svet = Obrys.SVET
		-- Zony: stary profil (pevne pozemky) smel stavet jen v uklizene zone, takze kde neco stoji, je uklizeno.
		-- Od 0.29.0 se stavi i mezi neporadkem a zony se nacitaji tak, jak byly ulozeny.
		local zastaveno: { [number]: boolean } = {}
		if typeof(ulozene.habitaty) ~= "table" then
			for _, h in data.habitaty do
				zastaveno[Zony.zonaMista(h.o, h.x, h.z)] = true
			end
			for _, m in data.zahony do
				zastaveno[Zony.zonaMista(m.o, m.x, m.z)] = true
			end
		end
		data.zony = Zony.nacist(ulozene.zony, ostrovu, zastaveno)
		data.dul = Dul.nacist(ulozene.dul, data.zony, os.time())
		data.zily = Dul.nacistZily(ulozene.zily, os.time())
		-- Mosty: kdo ostrov uz ma, ma jeho most cely uklizeny (stary profil pole `mosty` nema).
		-- A kdyby profil mel most cely uklizeny bez ostrova (ulozeni uprostred), ostrov dostane.
		data.mosty = Mosty.nacist(ulozene.mosty, ostrovu)
		for o = 2, #Config.OSTROVY do
			if not ostrovu[o] and Mosty.hotovy(data.mosty, o) then
				Zony.datOstrov(data.zony, o)
				ostrovu[o] = true
			end
		end
		-- Arena (20. 12.): ulozena stoji tam, kde byla. Kdyz jeji misto neplati, ma ji hrac v zasobe.
		local ulozenaArena = ulozene.arena
		local arenaVZasobe = ulozene.arenaZdarma == true
		if typeof(ulozenaArena) == "table" then
			data.arena = nacistMisto(ulozenaArena, ostrovu)
			arenaVZasobe = data.arena == nil
		end
		-- Chovna (20. 12.): stejna pravidla jako arena.
		local ulozenaChovna = ulozene.chovna
		local chovnaVZasobe = ulozene.chovnaZdarma == true
		if typeof(ulozenaChovna) == "table" then
			data.chovna = nacistMisto(ulozenaChovna, ostrovu)
			chovnaVZasobe = data.chovna == nil
		end
		-- Training Dojo (24. 12.): kdyz jeho misto neplati, hrac si ho postavi znovu
		if typeof(ulozene.dojo) == "table" then
			data.dojo = nacistMisto(ulozene.dojo, ostrovu)
		end
		-- Farmy, arena, chovna a dojo dostavene v dobe, kdy hrac nebyl ve hre (habitaty resi nacistHabitaty)
		Staveniste.dokoncit(data, os.time(), false, true)
		if starySvet then
			local arena, chovna = data.arena, data.chovna
			if arena then
				Stavby.zvetsitMisto(arena, Obrys.MERITKO)
			end
			if chovna then
				Stavby.zvetsitMisto(chovna, Obrys.MERITKO)
			end
			-- Co by po prepoctu stalo pres breh, cestu, vez nebo jinou stavbu, uhne na nejblizsi volne misto
			Stavby.poZvetseni(data :: any)
		end
		Stavby.vyhnoutHradu(data :: any) -- hrad se 20. 12. prestehoval: co stalo na jeho novem miste, uhne
		Stavby.poTerasach(data :: any) -- kopec s terasami (N3): co lezelo pres hranu terasy, uhne do sve rady
		-- Budova, pro kterou na plnem ostrove misto neni, ve skale hory nezustane. Arena a chovna jdou do zasoby
		-- (hrac si je v Build postavi za 0), dojo zasobu nema, proto se vrati jeho cena.
		local function veSkale(m: Stavby.Misto?, typ: string): boolean
			return m ~= nil and Obrys.uHory(m.o, m.x, m.z, Stavby.strana(typ) / 2)
		end
		if veSkale(data.arena, "arena") then
			data.arena, arenaVZasobe = nil, true
		end
		if veSkale(data.chovna, "chovna") then
			data.chovna, chovnaVZasobe = nil, true
		end
		if veSkale(data.dojo, "dojo") then
			data.dojo = nil
			data.zlato += Config.BUDOVY.DOJO
		end
		uklidSkalu(data)
		Stavby.uvolnitZony(data :: any) -- parcely se 20. 12. zmenily: kde hrac stavi, tam mu zeme patri
		-- Profil ulozeny pred arenou (pole arenaZdarma v nem neni) nesmi o souboje prijit: kdo uz ma mazlicka
		-- nebo ve vezi vyhral, dostane arenu zdarma na nejblizsim volnem miste. Kdyz misto neni, ma ji v zasobe
		-- a postavi si ji v Build za 0. Novy hrac si arenu kupuje.
		if not data.arena and typeof(ulozene.arenaZdarma) ~= "boolean" and typeof(ulozenaArena) ~= "table" then
			local patro = ulozene.patro
			arenaVZasobe = #data.tvorove > 0 or (typeof(patro) == "number" and patro >= 1)
		end
		if not data.arena and arenaVZasobe and typeof(ulozene.arenaZdarma) ~= "boolean" then
			data.arena = Stavby.mistoAreny(data :: any)
			if data.arena then
				Stavby.uvolnitZony(data :: any) -- pod darovanou arenou nic nelezi
			end
		end
		data.arenaZdarma = data.arena == nil and arenaVZasobe
		-- Profil ulozeny pred chovnou (pole chovnaZdarma v nem neni) nesmi o krizeni prijit: kdo ma aspon
		-- dva mazlicky, dostane chovnu zdarma, jinak si ji koupi. Hleda se az po arene, at se neprekryvaji.
		if not data.chovna and typeof(ulozene.chovnaZdarma) ~= "boolean" and typeof(ulozenaChovna) ~= "table" then
			chovnaVZasobe = #data.tvorove >= 2
			if chovnaVZasobe then
				data.chovna = Stavby.mistoBudovy(data :: any, "chovna")
				if data.chovna then
					Stavby.uvolnitZony(data :: any) -- pod darovanou chovnou nic nelezi
				end
			end
		end
		data.chovnaZdarma = data.chovna == nil and chovnaVZasobe
		-- Ruiny (N8, 20. 12.): arena a chovna se uz nekupuji, hrac je objevi jako zarostle ruiny na Farmlandu.
		--   stavbu ma                      -> zustava, kde je, ruina nestoji
		--   ma ji v zasobe, profil pred ruinami -> dostane ji na pevnem miste, kdyz je to jeho zeme a nic tam nestoji;
		--                                     jinak mu zustane v zasobe a postavi si ji v Build za 0 jako driv
		--   nema ji                        -> ruina na ulozenem miste; profil pred ruinami ji ma na pevnem miste,
		--                                     a kdyz tam stoji jeho stavba, na nejblizsim volnem (nic se mu nezbori)
		local ulozeneRuiny = ulozene.ruiny
		local predRuinami = typeof(ulozeneRuiny) ~= "table"
		for _, typ in Stavby.TYPY_RUIN do
			local jeArena = typ == "arena"
			if (if jeArena then data.arena else data.chovna) then
				continue
			end
			if if jeArena then data.arenaZdarma else data.chovnaZdarma then
				local pevne = Stavby.RUINY[typ]
				local vlastni = table.clone(data.zony)
				for i, stav in vlastni do
					if stav > 0 then
						vlastni[i] = 0 -- vlastni zeme bez prekazek, nekoupena zustava nekoupena
					end
				end
				local volne: Stavby.Rozlozeni = { zony = vlastni, habitaty = data.habitaty, zahony = data.zahony, arena = data.arena, chovna = data.chovna, dojo = data.dojo, ruiny = data.ruiny }
				if predRuinami and ostrovu[pevne.o] and Stavby.lze(volne, typ, pevne.o, pevne.x, pevne.z) then
					local misto: Stavby.Misto = { o = pevne.o, x = pevne.x, z = pevne.z, r = pevne.r }
					if jeArena then
						data.arena = misto
						data.arenaZdarma = false
					else
						data.chovna = misto
						data.chovnaZdarma = false
					end
					Stavby.uvolnitZony(data :: any) -- pod darovanou stavbou nic nelezi
				end
				continue
			end
			local misto: Stavby.Misto? = nil
			local ulozena = if predRuinami then nil else ulozeneRuiny[typ]
			if typeof(ulozena) == "table" then
				misto = nacistMisto(ulozena, ostrovu)
				if misto and not Stavby.ruinaPlati(data :: any, typ, misto) then
					misto = nil
				end
			end
			misto = misto or Stavby.mistoRuiny(data :: any, typ)
			if misto then
				data.ruiny[typ] = misto
				-- Rozestavena budova (24. 12.) pokracuje, kde hrac prestal. Kdyz uz odkryta neni, je to zase ruina.
				local stavba = if typeof(ulozena) == "table" then ulozena.stavba else nil
				if typeof(stavba) == "number" and stavba % 1 == 0 and stavba >= 0 and stavba <= Stavby.DOSTAVENO and Stavby.ruinaOdkryta(data :: any, typ) then
					misto.stavba = math.min(stavba, Stavby.DOSTAVENO - 1)
				end
			elseif jeArena then
				data.arenaZdarma = true -- na ostrove neni kam: hrac o stavbu neprijde, postavi si ji sam
			else
				data.chovnaZdarma = true
			end
		end
		-- Ruina, kterou uz ma hrac odkrytou (stary profil s uklizenou parcelou), se probudi hned a potichu
		Stavby.objevit(data :: any)
		data.porost = Porost.nacist(ulozene.porost, data.zony) -- profil pred porostem ma sve parcely posekane
		-- Krizeni, ktere bezelo pri odchodu: cas bezi dal i bez hrace. Neplatny zaznam se zahodi.
		local k = ulozene.krizeni
		if typeof(k) == "table" and typeof(k.a) == "number" and typeof(k.b) == "number" and typeof(k.druh) == "string"
			and Druhy.najit(k.druh) and typeof(k.konec) == "number" and k.konec == k.konec then
			local cas = if typeof(k.cas) == "number" and k.cas == k.cas then math.clamp(math.floor(k.cas), 1, 3600) else 1
			-- konec nejdal `cas` od ted: posunute hodiny serveru nesmi cekani prodlouzit
			data.krizeni = { a = k.a, b = k.b, druh = k.druh, konec = math.min(math.floor(k.konec), os.time() + cas), cas = cas }
		end
		-- Bez posunu nebo mazani. Kazdy dalsi test uz pocita se zvetsenymi sousedy.
		for _, h in data.habitaty do
			if h.puvodni and Stavby.lze(data :: any, "habitat", h.o, h.x, h.z, "habitat", h.id, h.uroven) then
				h.puvodni = nil
			end
		end
		nacistOzdoby(data, ulozene.ozdoby)
		-- Bez farmy: prvni zarostla uz na ostrove stoji a ceka na vyklizeni (az po ozdobach, at zadnou nevytlaci)
		if #data.zahony == 0 then
			table.insert(data.zahony, Stavby.prvniFarma(data :: any))
		end
		if typeof(ulozene.objevene) == "table" then
			for druh, ano in ulozene.objevene do
				if typeof(druh) == "string" and ano == true and Druhy.najit(druh) then
					data.objevene[druh] = true
				end
			end
		end
		for _, tvor in data.tvorove do
			data.objevene[tvor.druh] = true
		end
		if typeof(ulozene.melodie) == "table" then
			for _, klic in ulozene.melodie do
				if typeof(klic) == "string" and Molo.rada(klic) and not table.find(data.melodie, klic) then
					table.insert(data.melodie, klic)
				end
			end
		end
		if typeof(ulozene.vzor) == "string" and table.find(data.melodie, ulozene.vzor) then
			data.vzor = ulozene.vzor
		end
		if typeof(ulozene.cil) == "string" and Molo.rada(ulozene.cil) and not table.find(data.melodie, ulozene.cil) then
			data.cil = ulozene.cil
		end
	end
	return data
end

local function ukazat(hrac: Player, data: DataHrace)
	-- Gemy hrac vidi az s otevrenou jeskyni (client/Gemy). Jdou pred zlatem: podle toho Hud po vstupu pozna,
	-- ze gemy schovane jsou, a ne ze jeste nedorazily.
	hrac:SetAttribute("Gemy", if Dul.otevreno(data.zony) then data.gemy else nil)
	hrac:SetAttribute("Zlato", data.zlato)
	hrac:SetAttribute("Svaciny", data.svaciny)
end

function Data.data(hrac: Player): DataHrace?
	local profil = profily[hrac]
	return if profil then profil.data else nil
end

function Data.poNacteni(funkce: (hrac: Player, data: DataHrace) -> ())
	table.insert(poNacteni, funkce)
	for hrac, profil in profily do
		task.spawn(funkce, hrac, profil.data)
	end
end

-- Prida zlato (zaporne cislo ubere). Vraci false, kdyz data nejsou nactena nebo hrac nema dost.
function Data.pridatZlato(hrac: Player, kolik: number): boolean
	local profil = profily[hrac]
	if not profil or kolik ~= kolik then
		return false
	end
	local nove = profil.data.zlato + math.floor(kolik)
	if nove < 0 then
		return false
	end
	profil.data.zlato = nove
	profil.zmeneno = true
	ukazat(hrac, profil.data)
	return true
end

-- Prida gemy (zaporne cislo ubere). Vraci false, kdyz data nejsou nactena nebo hrac nema dost.
function Data.pridatGemy(hrac: Player, kolik: number): boolean
	local profil = profily[hrac]
	if not profil or kolik ~= kolik then
		return false
	end
	local nove = profil.data.gemy + math.floor(kolik)
	if nove < 0 then
		return false
	end
	profil.data.gemy = nove
	profil.zmeneno = true
	ukazat(hrac, profil.data)
	return true
end

-- Prida svaciny (zaporne cislo ubere). false = data nejsou nactena, hrac zadnou nema nebo vic neunese.
function Data.pridatSvaciny(hrac: Player, kolik: number): boolean
	local profil = profily[hrac]
	local nove = if profil then profil.data.svaciny + kolik else -1
	if not profil or nove < 0 or nove > Prani.SVACIN then
		return false
	end
	profil.data.svaciny = nove
	profil.zmeneno = true
	ukazat(hrac, profil.data)
	return true
end

-- Zavolej po kazde zmene dat (krome zlata, to hlida pridatZlato), at se ulozi
function Data.zmeneno(hrac: Player)
	local profil = profily[hrac]
	if profil then
		profil.zmeneno = true
		ukazat(hrac, profil.data) -- prave koupena parcela s jeskyni ukaze gemy
	end
end

-- Jen pro zkouseni ve Studiu (system Test): nahradi data hrace zkusebnim profilem.
-- Projde stejnou kontrolou jako ulozena data a do konce navstevy se uz nic neulozi,
-- takze skutecny profil hrace zustane, jak byl.
function Data.zkusebniProfil(hrac: Player, ulozene: any): DataHrace?
	local profil = profily[hrac]
	if not profil or not RunService:IsStudio() then
		return nil
	end
	profil.zkusebni = true
	profil.zmeneno = false
	profil.data = opravit(ulozene)
	ukazat(hrac, profil.data)
	return profil.data
end

-- Cas pro zamek relace. Jsou to hodiny serveru: rozdil mezi servery kryje minutova rezerva v Zamek.PLATI.
local function ted(): number
	return os.time()
end

-- Id nove relace: kazde nacteni profilu ma vlastni, i kdyz se hrac vrati na tentyz server. Opozdeny
-- zapis nebo pusteni zamku z predchozi navstevy tak nove relaci nic nezmeni.
local function novyZamek(): string
	relaci += 1
	return `{SERVER}#{relaci}`
end

-- Pusti zamek relace bez zmeny profilu (hrac odesel behem nacitani, zkusebni profil se neuklada).
local function pustitZamek(userId: number, zamek: string)
	local sklad = uloziste
	if not sklad then
		return
	end
	ukladaSe += 1
	local ok, chyba = opakovat(function()
		sklad:UpdateAsync("hrac_" .. userId, function(stare: any): (any, { number }?)
			local nase, nove = Zamek.pustit(stare, zamek)
			if not nase then
				return nil
			end
			return nove, { userId }
		end)
		return true
	end)
	ukladaSe -= 1
	if not ok then
		warn(`[Data] Zamek profilu {userId} se nepodarilo pustit: {chyba}`)
	end
end

-- Ulozi profil. vzdy = i bez zmen (prubezne ulozeni obnovuje zamek relace). uvolnit = hrac odchazi:
-- zapise se i nezmeneny profil a zamek se pusti, at ho dalsi server muze hned nacist.
local function ulozit(hrac: Player, vzdy: boolean?, uvolnit: boolean?)
	local profil = profily[hrac]
	local sklad = uloziste
	local zamek = if profil then profil.zamek else nil
	if not profil or profil.uklada or profil.ztracen or profil.pusteno or not sklad or not zamek then
		return
	end
	if profil.zkusebni then
		-- Zkusebni profil ze Studia se neuklada, ale zamek po sobe nenecha
		if uvolnit then
			profil.pusteno = true
			pustitZamek(hrac.UserId, zamek)
		end
		return
	end
	if not (profil.zmeneno or vzdy or uvolnit) then
		return
	end
	profil.zmeneno = false
	profil.uklada = true
	ukladaSe += 1
	local kopie = HttpService:JSONDecode(HttpService:JSONEncode(profil.data)) -- hluboka kopie
	local ztraceno = false
	local ok, chyba = opakovat(function()
		ztraceno = false
		-- UpdateAsync misto SetAsync: zapis se rozhoduje nad tim, co je v ulozisti prave ted
		sklad:UpdateAsync(klic(hrac), function(stare: any): (any, { number }?)
			local nove = Zamek.zapsat(stare, kopie, zamek, ted(), uvolnit == true)
			if not nove then
				ztraceno = true
				return nil -- profil mezitim prevzal jiny server: nic neprepisovat
			end
			return nove, { hrac.UserId }
		end)
		return true
	end)
	ukladaSe -= 1
	profil.uklada = false
	if ztraceno then
		profil.ztracen = true
		warn(`[Data] Profil {hrac.Name} prevzal jiny server, tady se uz neuklada`)
		if hrac.Parent == Players then
			hrac:Kick(Texty.DATA_JINDE)
		end
	elseif not ok then
		profil.zmeneno = true
		warn(`[Data] Ulozeni {hrac.Name} selhalo: {chyba}`)
	elseif uvolnit then
		profil.pusteno = true -- vypnuti serveru i odchod hrace volaji ulozeni oba: druhe uz nic nezapise
	end
end

-- Nacte profil z uloziste a zapise si k nemu zamek relace. Kdyz profil jeste drzi jina relace (dopisuje
-- odchod, i z predchozi navstevy na tomto serveru), chvili se ceka; drzi-li ho dal, hrac se sem
-- nepusti, aby mu starsi profil neprepsal novejsi. nil = hrac byl vyhozen nebo odesel a zamek nedrzime.
local function nacistZUloziste(hrac: Player, sklad: DataStore, zamek: string): DataHrace?
	local zacatek = os.clock()
	local vysledek: any = nil
	while true do
		local zamceno = false
		local ok, chyba = opakovat(function(): any
			zamceno = false
			vysledek = nil
			sklad:UpdateAsync(klic(hrac), function(stare: any): (any, { number }?)
				-- Prosly cizi zamek (server spadl) se prepise nasim; zivy cizi zamek nacteni zastavi
				local nove = Zamek.vzit(stare, zamek, ted(), not hlidatZamek())
				if not nove then
					zamceno = true
					return nil
				end
				vysledek = nove
				return nove, { hrac.UserId }
			end)
			return true
		end)
		if not ok then
			-- Radsi hrace nepustit, nez mu prepsat ulozena data prazdnymi
			warn(`[Data] Nacteni {hrac.Name} selhalo: {chyba}`)
			hrac:Kick(Texty.DATA_SELHALA)
			return nil
		end
		if not zamceno then
			break
		end
		if hrac.Parent ~= Players then
			return nil -- odesel behem cekani, zamek jsme nevzali
		end
		if os.clock() - zacatek >= Zamek.CEKAT then
			warn(`[Data] Profil {hrac.Name} drzi jina relace, hrac nebyl vpusten`)
			hrac:Kick(Texty.DATA_JINDE_UKLADA)
			return nil
		end
		task.wait(Zamek.KROK)
	end
	-- Kdyby prevod ulozenych dat selhal, hrac nesmi zustat ve hre bez profilu
	local prevedeno, opravene = pcall(function(): DataHrace
		return if Zamek.prazdny(vysledek) then noveData() else opravit(vysledek)
	end)
	if not prevedeno then
		warn(`[Data] Prevod profilu {hrac.Name} selhal: {opravene}`)
		pustitZamek(hrac.UserId, zamek)
		hrac:Kick(Texty.DATA_SELHALA)
		return nil
	end
	return opravene
end

local function nacist(hrac: Player)
	if profily[hrac] then
		return
	end
	local mujZamek: string? = nil -- id relace, jakmile zamek v ulozisti drzime
	local data: DataHrace
	local sklad = uloziste
	if sklad then
		local zamek = novyZamek()
		ukladaSe += 1 -- server se nesmi vypnout mezi zapsanim zamku a jeho pustenim
		local nactene = nacistZUloziste(hrac, sklad, zamek)
		ukladaSe -= 1
		if not nactene then
			return
		end
		data = nactene
		mujZamek = zamek
	elseif bezUkladani then
		data = noveData()
	else
		-- Zivy server bez uloziste: hrac by hral a o vsechno prisel
		warn(`[Data] Uloziste neni dostupne, {hrac.Name} nemuze hrat`)
		hrac:Kick(Texty.DATA_SELHALA)
		return
	end
	if mujZamek and hrac.Parent ~= Players then
		pustitZamek(hrac.UserId, mujZamek) -- profil nevznikne, zamek relace po nem nesmi zustat
	end
	if hrac.Parent ~= Players then
		return -- odesel behem nacitani
	end
	profily[hrac] = { data = data, zmeneno = false, zamek = mujZamek }
	ukazat(hrac, data)
	for _, funkce in poNacteni do
		task.spawn(funkce, hrac, data)
	end
end

-- Ulozi profil hned a pocka na vysledek (nakup za Robuxy se smi potvrdit az po ulozeni).
-- Vraci true, kdyz je vsechno ulozene. Zkusebni profil a hra bez ukladani se berou jako ulozene.
function Data.ulozitHned(hrac: Player): boolean
	local profil = profily[hrac]
	if not profil then
		return false
	end
	if profil.zkusebni or bezUkladani then
		return true
	end
	while profil.uklada do
		task.wait(0.1)
	end
	if profily[hrac] ~= profil then
		return false
	end
	profil.zmeneno = true
	ulozit(hrac)
	return profily[hrac] == profil and not profil.zmeneno and not profil.ztracen
end

-- Zapise ID zpracovaneho nakupu (pamatujeme si jen posledni)
function Data.zapsatNakup(data: DataHrace, id: string)
	table.insert(data.nakupy, id)
	while #data.nakupy > MAX_NAKUPU do
		table.remove(data.nakupy, 1)
	end
end

-- Ulozeni pri odchodu a pri vypnuti serveru. Prubezne ukladani muze prave bezet:
-- pockame na nej a ulozime znovu, co se mezitim zmenilo nebo co selhalo.
local function ulozitNaKonec(hrac: Player)
	local profil = profily[hrac]
	if not profil then
		return
	end
	ukladaSe += 1 -- at server pri vypinani pocka i na tohle cekani
	while profil.uklada do
		task.wait(0.1)
	end
	ukladaSe -= 1
	ulozit(hrac, true, true) -- zapsat a pustit zamek relace, at ho dalsi server hned nacte
end

local function odejit(hrac: Player)
	local profil = profily[hrac]
	ulozitNaKonec(hrac)
	if profil and profily[hrac] == profil then
		profily[hrac] = nil
	end
end

function Data.init()
	-- V neulozene hre (soubor ve Studiu) DataStore nefunguje. Pak se hraje bez ukladani.
	-- Zkusebni cteni jen ve Studiu. Na zivem serveru by jediny vypadek pri startu vypnul ukladani
	-- vsem hracum az do konce serveru; tam se spolehame na kontrolu pri nacitani kazdeho hrace.
	local veStudiu = RunService:IsStudio()
	local ok, vysledek = pcall(function()
		local sklad = DataStoreService:GetDataStore(JMENO_ULOZISTE)
		if veStudiu then
			sklad:GetAsync("test")
		end
		return sklad
	end)
	if ok then
		uloziste = vysledek
	elseif veStudiu then
		bezUkladani = true
		warn(`[Data] Ukladani je vypnute (hra neni publikovana nebo nema povoleny pristup k API): {vysledek}`)
	else
		warn(`[Data] Uloziste se nepodarilo otevrit, hraci nebudou vpusteni: {vysledek}`)
	end
end

function Data.start()
	Players.PlayerAdded:Connect(nacist)
	Players.PlayerRemoving:Connect(odejit)
	for _, hrac in Players:GetPlayers() do
		task.spawn(nacist, hrac)
	end

	-- Prubezne ukladani
	task.spawn(function()
		while true do
			task.wait(Config.ZLATO.UKLADAT_KAZDYCH)
			for hrac in profily do
				task.spawn(ulozit, hrac, true) -- i bez zmen: obnovi zamek relace
			end
		end
	end)

	-- Pri vypnuti serveru ulozit vsechny
	game:BindToClose(function()
		for hrac in profily do
			task.spawn(ulozitNaKonec, hrac)
		end
		-- Pockat i na ulozeni, ktera zacala uz pri odchodu hrace
		local konec = os.clock() + 25
		while ukladaSe > 0 and os.clock() < konec do
			task.wait()
		end
	end)
end

return Data
