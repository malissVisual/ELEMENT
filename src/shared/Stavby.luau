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

-- Jak daleko od stredu habitatu se mazlicci prochazeji (pul strany bez plotu a bez tela mazlicka)
function Stavby.vybeh(uroven: number): number
	return Stavby.strana("habitat", uroven) / 2 - 2.6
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
	if math.abs(x) < Stavby.CESTA + pul then
		return false, "cesta"
	end
	-- Zona musi byt hrace. Okraje o kousek dovnitr, at stavba na hranici dvou zon patri jen do te, kde opravdu lezi.
	-- Stavet se da i mezi neporadkem, jen ne pres kus, ktery jeste lezi.
	local zonyStavby: { [number]: boolean } = {}
	for _, rz in { z - pul + 0.5, z, z + pul - 0.5 } do
		local zona = Zony.zonaMista(o, rz)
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
	if r.startHotov == false and o == 1 and math.abs(x) < 9 + pul and math.abs(z + 15) < 4 + pul then
		return false, "cesta"
	end
	for _, h in r.habitaty do
		if h.o == o and not (vynechatTyp == "habitat" and vynechat == h.id) and prekryv(x, z, s, h.x, h.z, Stavby.strana("habitat", h.uroven)) then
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

-- Kde v habitatu mazlicci zacinaji, kdyz jich tam bydli `pocet` (posuny od stredu v podilu vybehu).
-- Odtud se pak sami prochazeji (klient, Controllers/Prochazka).
local MISTA = {
	{ Vector3.new(0, 0, 0) },
	{ Vector3.new(-0.7, 0, 0.1), Vector3.new(0.7, 0, 0.1) },
	{ Vector3.new(-0.7, 0, -0.5), Vector3.new(0.7, 0, -0.5), Vector3.new(0, 0, 0.7) },
	{ Vector3.new(-0.7, 0, -0.7), Vector3.new(0.7, 0, -0.7), Vector3.new(-0.7, 0, 0.7), Vector3.new(0.7, 0, 0.7) },
}

function Stavby.mistaTvoru(pocet: number, uroven: number): { Vector3 }
	local vybeh = Stavby.vybeh(uroven)
	local mista = {}
	for i, podil in MISTA[math.clamp(pocet, 1, #MISTA)] do
		mista[i] = podil * vybeh
	end
	return mista
end

return Stavby
