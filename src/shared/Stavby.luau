--!strict
-- Stavby na ostrove (zadani autora 19. 12.): habitaty pro mazlicky a zahony farmy stavi hrac volne,
-- hrad lihne stoji uprostred od zacatku. Ciste vypocty bez instanci: stejna pravidla pouziva klient
-- pro nahled (zeleny nebo cerveny pudorys) i server, ktery o umisteni rozhoduje.
--
-- Misto stavby = cislo ostrova a cele souradnice stredu vzhledem ke stredu ostrova (viz Obrys.luau).
local Config = require(script.Parent.Config)
local Druhy = require(script.Parent.Druhy)
local Obrys = require(script.Parent.Obrys)
local Pozemky = require(script.Parent.Pozemky)
local Zony = require(script.Parent.Zony)

local Stavby = {}

-- uroven ma jen farma (1 az Plodiny.NEJVIC_UROVEN, viz Plodiny.urovenFarmy)
export type Misto = { o: number, x: number, z: number, uroven: number? }

export type Habitat = {
	id: number,
	element: string, -- zivel: bydli tu mazlicci, kteri ho maji
	uroven: number, -- 1 az #Config.HABITATY.KAPACITA
	puvodni: boolean?, -- pred 0.30.0, pokud neni misto pro zvetseni
	o: number,
	x: number,
	z: number,
	zlato: number, -- vydelek, ktery ceka v pokladne habitatu
}

-- Co pravidla potrebuji vedet o hraci (profil na serveru, stav na klientovi)
export type Rozlozeni = {
	zony: { number },
	habitaty: { Habitat },
	zahony: { Misto },
	arena: Misto?, -- arena na souboje (nejvys jedna)
	chovna: Misto?, -- chovna na krizeni (nejvys jedna)
	startHotov: boolean?,
}

Stavby.STRANY = Config.HABITATY.STRANA -- strana pudorysu habitatu podle urovne
Stavby.KUS = 6 -- kolik mista zabira lezici kus neporadku
Stavby.ZAHON = 8 -- strana zahonu
Stavby.ARENA = 22 -- strana areny (stejna jako Arena.STRANA, hlida Budovy.start)
Stavby.CHOVNA = 20 -- strana chovny (stejna jako Chovna.STRANA, hlida Budovy.start)
Stavby.STOJANY_Z = -Config.OSTROV.SPAWN_OD_STREDU + 7 -- stojany s prvnimi vejci mezi spawnem a hradem
Stavby.CESTA = 4 -- pul sirky cesty stredem ostrova (spawn, hrad, most), na ceste se nestavi
Stavby.NEJVIC_UROVEN = #Config.HABITATY.KAPACITA
Stavby.ELEMENTY = { "Ohen", "Voda", "Zeme", "Vzduch" } -- poradi v nabidce stavby

-- Strana pudorysu. Habitat roste s urovni.
function Stavby.strana(typ: string, uroven: number?): number
	if typ == "zahon" then
		return Stavby.ZAHON
	elseif typ == "arena" then
		return Stavby.ARENA
	elseif typ == "chovna" then
		return Stavby.CHOVNA
	end
	return Stavby.STRANY[math.clamp(uroven or 1, 1, #Stavby.STRANY)]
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

-- Kolik ostrovu hrac ma
function Stavby.ostrovu(zony: { number }): number
	return math.floor(#zony / Zony.NA_OSTROV)
end

-- Stred stavby ve svete. domov = povrch domovskeho ostrova.
function Stavby.svet(domov: CFrame, o: number, x: number, z: number): CFrame
	return Pozemky.stred(domov, o) * CFrame.new(x, 0, z)
end

local function prekryv(ax: number, az: number, a: number, bx: number, bz: number, b: number): boolean
	local dosah = (a + b) / 2
	return math.abs(ax - bx) < dosah and math.abs(az - bz) < dosah
end

function Stavby.uHradu(o: number, x: number, z: number, s: number): boolean
	return o == 1 and math.abs(x) < Config.HRAD.PUL_SIRKY + s / 2 and math.abs(z - Config.HRAD.Z) < Config.HRAD.PUL_HLOUBKY + s / 2
end

-- Pod kridly hradu nechame pruchod, pokud uz na miste stoji starsi stavba.
function Stavby.podHradbami(habitaty: { Habitat }, zahony: { Misto }): boolean
	for _, h in habitaty do
		if Stavby.uHradu(h.o, h.x, h.z, Stavby.stranaHabitatu(h)) then return true end
	end
	for _, m in zahony do
		if Stavby.uHradu(m.o, m.x, m.z, Stavby.ZAHON) then return true end
	end
	return false
end

-- Da se stavba typu `typ` postavit (nebo presunout) na misto o, x, z?
-- vynechat = stavba, ktera se prave stehuje nebo roste a sama sobe neprekazi: typ a id habitatu nebo poradi zahonu
-- (arena i chovna jsou jen jedna, staci typ "arena" nebo "chovna").
-- uroven = uroven habitatu, o ktery jde (urcuje velikost; novy habitat ma 1).
-- strana = vlastni pudorys stavby misto vychoziho (jen prepocet starych profilu: puvodni maly habitat).
-- Vraci false a duvod: "misto" (spatne souradnice nebo ostrov), "breh", "cesta", "zona" (nekoupena),
-- "neporadek" (v ceste lezi kus neporadku), "obsazeno".
function Stavby.lze(r: Rozlozeni, typ: string, o: unknown, x: unknown, z: unknown, vynechatTyp: string?, vynechat: number?, uroven: number?, strana: number?): (boolean, string?)
	if typeof(o) ~= "number" or typeof(x) ~= "number" or typeof(z) ~= "number" then
		return false, "misto"
	end
	if o % 1 ~= 0 or x % 1 ~= 0 or z % 1 ~= 0 or o < 1 or o > Stavby.ostrovu(r.zony) then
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
	if math.abs(x) < Stavby.CESTA + pul or Stavby.uHradu(o, x, z, s) then
		return false, "cesta"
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
	-- Dokud si novy hrac nevzal prvni vejce, stoji pred hradem stojany
	if r.startHotov == false and o == 1 and math.abs(x) < 9 + pul and math.abs(z - Stavby.STOJANY_Z) < 4 + pul then
		return false, "cesta"
	end
	for _, h in r.habitaty do
		if h.o == o and not (vynechatTyp == "habitat" and vynechat == h.id) and prekryv(x, z, s, h.x, h.z, Stavby.stranaHabitatu(h)) then
			return false, "obsazeno"
		end
	end
	for i, m in r.zahony do
		if m.o == o and not (vynechatTyp == "zahon" and vynechat == i) and prekryv(x, z, s, m.x, m.z, Stavby.ZAHON) then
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
	return true, nil
end

-- Arena a chovna maji dvere na strane k -Z a pred nimi vyzvu. Zustane u dveri volno, kdyz stavba `typ`
-- stane na miste o, x, z?
-- 1. Nova stavba (jakakoli) nesmi stat ve ctverci PRED_DVERMI pred dvermi areny nebo chovny, ktera uz stoji.
-- 2. Pred dvermi nove areny nebo chovny nesmi lezet kus neporadku (jeho vyzva by se hraci pletla s vyzvou
--    budovy), stat jina stavba ani vez, a stred ctverce musi byt na trave.
-- uroven = uroven habitatu (urcuje velikost). Jen doporuceni pro vyber mista: stavet jinde hrac smi.
Stavby.PRED_DVERMI = 6
function Stavby.volnoPredDvermi(r: Rozlozeni, typ: string, o: number, x: number, z: number, uroven: number?): boolean
	local d = Stavby.PRED_DVERMI
	local s = Stavby.strana(typ, uroven)
	local stojiArena, stojiChovna = r.arena, r.chovna
	if stojiArena and typ ~= "arena" and stojiArena.o == o and prekryv(x, z, s, stojiArena.x, stojiArena.z - Stavby.ARENA / 2 - d / 2, d) then
		return false
	end
	if stojiChovna and typ ~= "chovna" and stojiChovna.o == o and prekryv(x, z, s, stojiChovna.x, stojiChovna.z - Stavby.CHOVNA / 2 - d / 2, d) then
		return false
	end
	if typ ~= "arena" and typ ~= "chovna" then
		return true
	end
	local zd = z - s / 2 - d / 2
	if not Obrys.uvnitr(o, x, zd, Obrys.OKRAJ) or Stavby.uHradu(o, x, zd, d) then
		return false
	end
	for zona, stav in r.zony do
		if stav > 0 and Zony.ostrov(zona) == o then
			for kus = 1, Zony.KUSU do
				if Zony.lezi(stav, kus) then
					local kx, kz = Zony.mistoKusu(zona, kus)
					if prekryv(x, zd, d, kx, kz, Stavby.KUS) then
						return false
					end
				end
			end
		end
	end
	for _, h in r.habitaty do
		if h.o == o and prekryv(x, zd, d, h.x, h.z, Stavby.stranaHabitatu(h)) then
			return false
		end
	end
	for _, m in r.zahony do
		if m.o == o and prekryv(x, zd, d, m.x, m.z, Stavby.ZAHON) then
			return false
		end
	end
	local arena = r.arena
	if arena and typ ~= "arena" and arena.o == o and prekryv(x, zd, d, arena.x, arena.z, Stavby.ARENA) then
		return false
	end
	local chovna = r.chovna
	if chovna and typ ~= "chovna" and chovna.o == o and prekryv(x, zd, d, chovna.x, chovna.z, Stavby.CHOVNA) then
		return false
	end
	return true
end

-- Kusy neporadku, ktere brani stavbe `typ` na miste o, x, z: lezi pod ni, nebo (u areny a chovny) ve ctverci
-- pred jejimi dvermi. Napoveda podle nich hraci ukaze, co presne ma odklidit (Controllers/Hud).
export type Kus = { zona: number, kus: number }
function Stavby.kusyVCeste(r: Rozlozeni, typ: string, o: number, x: number, z: number, uroven: number?): { Kus }
	local s = Stavby.strana(typ, uroven)
	local d = Stavby.PRED_DVERMI
	local uDveri = typ == "arena" or typ == "chovna"
	local zd = z - s / 2 - d / 2
	local kusy: { Kus } = {}
	for zona, stav in r.zony do
		if stav > 0 and Zony.ostrov(zona) == o then
			for kus = 1, Zony.KUSU do
				if Zony.lezi(stav, kus) then
					local kx, kz = Zony.mistoKusu(zona, kus)
					if prekryv(x, z, s, kx, kz, Stavby.KUS) or (uDveri and prekryv(x, zd, d, kx, kz, Stavby.KUS)) then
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
		table.insert(stavby, { o = m.o, x = m.x, z = m.z, s = Stavby.ZAHON })
	end
	local arena = r.arena
	if arena then
		table.insert(stavby, { o = arena.o, x = arena.x, z = arena.z, s = Stavby.ARENA })
	end
	local chovna = r.chovna
	if chovna then
		table.insert(stavby, { o = chovna.o, x = chovna.x, z = chovna.z, s = Stavby.CHOVNA })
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

-- Po nacteni profilu: hrad se 20. 12. prestehoval na kraj ostrova. Stavba, ktera by ted stala v jeho pudorysu,
-- se posune na nejblizsi misto, kde stat smi (nejdriv na volnou zem hrace, pak na jeho neuklizenou, nakonec na nekoupenou;
-- zemi pod ni pak srovna uvolnitZony). Kdyz zadne misto neni, zustane a hrad ji necha pruchod.
-- Stejne rozlozeni s uklizenymi zonami: `lze` v nem hlida jen breh, cestu, hrad a ostatni stavby.
-- Nahradni misto (na neuklizene nebo nekoupene zemi) tak nikdy nelezi pres jinou stavbu.
local function bezNeporadku(r: Rozlozeni): Rozlozeni
	return { zony = table.create(#r.zony, 0), habitaty = r.habitaty, zahony = r.zahony, arena = r.arena, chovna = r.chovna, startHotov = r.startHotov }
end

-- Nejblizsi misto, kde stavba stat smi: nejdriv volna zem hrace, pak jeho neuklizena, nakonec nekoupena.
-- Kdyz zadne neni, vraci puvodni misto. volne = bezNeporadku(r), strana = vlastni pudorys (nil = vychozi).
local function presunout(r: Rozlozeni, volne: Rozlozeni, typ: string, o: number, x: number, z: number, vynechat: number, uroven: number?, strana: number?): (number, number)
	local neuklizene: Posun? = nil -- vlastni zeme s prekazkou
	local nekoupene: Posun? = nil
	for _, p in posuny() do -- od nejblizsiho
		local lze, duvod = Stavby.lze(r, typ, o, x + p.dx, z + p.dz, typ, vynechat, uroven, strana)
		if lze then
			return x + p.dx, z + p.dz
		end
		if (duvod == "neporadek" and not neuklizene) or (duvod == "zona" and not neuklizene and not nekoupene) then
			if Stavby.lze(volne, typ, o, x + p.dx, z + p.dz, typ, vynechat, uroven, strana) then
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
		if Stavby.uHradu(m.o, m.x, m.z, Stavby.ZAHON) then
			m.x, m.z = presunout(r, volne, "zahon", m.o, m.x, m.z, i, nil)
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
		srovnat("zahon", m, i, nil, Stavby.ZAHON)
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
		if m.o == o and prekryv(x, z, s, m.x, m.z, Stavby.ZAHON) then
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
	return true
end

function Stavby.mistoBudovy(r: Rozlozeni, typ: string): Misto?
	local velikost = Stavby.strana(typ)
	local strany = if typ == "chovna" then { 1, -1 } else { -1, 1 }
	local volne: Rozlozeni = { zony = table.clone(r.zony), habitaty = r.habitaty, zahony = r.zahony, arena = r.arena, chovna = r.chovna, startHotov = r.startHotov }
	for i, stav in volne.zony do
		if stav > 0 then
			volne.zony[i] = 0 -- vlastni zeme bez prekazek, nekoupena zustava nekoupena
		end
	end
	local neuklizene: Misto? = nil
	for o = 1, Stavby.ostrovu(r.zony) do
		-- Nejdriv misto s volnem pred dvermi (volnoPredDvermi) a s odstupem od ostatnich staveb (maOdstup),
		-- potom jen s volnem pred dvermi, potom jen s odstupem, nakonec prvni, kam se stavba na ostrove vejde.
		-- V kazde tride vyhrava misto nejbliz stredu sve strany, pri shode prvni zkousena strana.
		local zalozni: { Misto } = {}
		for _, strana in strany do
			local x0 = strana * (Stavby.CESTA + velikost / 2 + 6)
			for _, p in posuny() do -- od nejblizsiho
				local x, z = x0 + p.dx, p.dz
				local lze, duvod = Stavby.lze(r, typ, o, x, z)
				if lze then
					local dvere = Stavby.volnoPredDvermi(r, typ, o, x, z)
					local odstup = maOdstup(r, typ, o, x, z)
					if dvere and odstup then
						return { o = o, x = x, z = z }
					end
					local trida = if dvere then 1 elseif odstup then 2 else 3
					if not zalozni[trida] then
						zalozni[trida] = { o = o, x = x, z = z }
					end
				elseif duvod == "neporadek" and not neuklizene and Stavby.lze(volne, typ, o, x, z) then
					neuklizene = { o = o, x = x, z = z }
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
