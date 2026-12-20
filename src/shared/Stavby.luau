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

export type Misto = { o: number, x: number, z: number }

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
	startHotov: boolean?,
}

Stavby.STRANY = Config.HABITATY.STRANA -- strana pudorysu habitatu podle urovne
Stavby.KUS = 6 -- kolik mista zabira lezici kus neporadku
Stavby.ZAHON = 8 -- strana zahonu
Stavby.STOJANY_Z = -Config.OSTROV.SPAWN_OD_STREDU + 7 -- stojany s prvnimi vejci mezi spawnem a hradem
Stavby.CESTA = 4 -- pul sirky cesty stredem ostrova (spawn, hrad, most), na ceste se nestavi
Stavby.NEJVIC_UROVEN = #Config.HABITATY.KAPACITA
Stavby.ELEMENTY = { "Ohen", "Voda", "Zeme", "Vzduch" } -- poradi v nabidce stavby

-- Strana pudorysu. Habitat roste s urovni.
function Stavby.strana(typ: string, uroven: number?): number
	if typ == "zahon" then
		return Stavby.ZAHON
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
-- vynechat = stavba, ktera se prave stehuje nebo roste a sama sobe neprekazi: typ a id habitatu nebo poradi zahonu.
-- uroven = uroven habitatu, o ktery jde (urcuje velikost; novy habitat ma 1).
-- Vraci false a duvod: "misto" (spatne souradnice nebo ostrov), "breh", "cesta", "zona" (nekoupena),
-- "neporadek" (v ceste lezi kus neporadku), "obsazeno".
function Stavby.lze(r: Rozlozeni, typ: string, o: unknown, x: unknown, z: unknown, vynechatTyp: string?, vynechat: number?, uroven: number?): (boolean, string?)
	if typeof(o) ~= "number" or typeof(x) ~= "number" or typeof(z) ~= "number" then
		return false, "misto"
	end
	if o % 1 ~= 0 or x % 1 ~= 0 or z % 1 ~= 0 or o < 1 or o > Stavby.ostrovu(r.zony) then
		return false, "misto"
	end
	local s = Stavby.strana(typ, uroven)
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
	return true, nil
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
function Stavby.vyhnoutHradu(r: Rozlozeni)
	-- Stejne rozlozeni s uklizenymi zonami: `lze` v nem hlida jen breh, cestu, hrad a ostatni stavby.
	-- Nahradni misto (na neuklizene nebo nekoupene zemi) tak nikdy nelezi pres jinou stavbu.
	local volne: Rozlozeni = { zony = table.create(#r.zony, 0), habitaty = r.habitaty, zahony = r.zahony, startHotov = r.startHotov }
	local function presunout(typ: string, o: number, x: number, z: number, vynechat: number, uroven: number?): (number, number)
		local neuklizene: Posun? = nil -- vlastni zeme s prekazkou
		local nekoupene: Posun? = nil
		for _, p in posuny() do -- od nejblizsiho
			local lze, duvod = Stavby.lze(r, typ, o, x + p.dx, z + p.dz, typ, vynechat, uroven)
			if lze then
				return x + p.dx, z + p.dz
			end
			if (duvod == "neporadek" and not neuklizene) or (duvod == "zona" and not neuklizene and not nekoupene) then
				if Stavby.lze(volne, typ, o, x + p.dx, z + p.dz, typ, vynechat, uroven) then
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
	for _, h in r.habitaty do
		local strana = Stavby.stranaHabitatu(h)
		if Stavby.uHradu(h.o, h.x, h.z, strana) then
			-- Puvodni maly habitat se stehuje ve sve velikosti: zkusime novou a pri neuspechu zustane
			h.x, h.z = presunout("habitat", h.o, h.x, h.z, h.id, h.uroven)
		end
	end
	for i, m in r.zahony do
		if Stavby.uHradu(m.o, m.x, m.z, Stavby.ZAHON) then
			m.x, m.z = presunout("zahon", m.o, m.x, m.z, i, nil)
		end
	end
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
