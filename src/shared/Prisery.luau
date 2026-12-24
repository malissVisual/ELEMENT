--!strict
-- Zakladni prisery na Farmlandu (zadani autora 24. 12.: "nejaky basic mobs, na ktere utocis"): pravidla, cisla a chuze.
-- Ciste vypocty bez instanci. O zivotech, zasahu a odmene rozhoduje Systems/Prisery, kresli Controllers/Prisery.
-- Souradnice jsou mistni souradnice Farmlandu (Obrys): -Z k clunu. Hrac od mola hledi k +Z, vpravo ma -X (vez).
local Config = require(script.Parent.Config)
local Dekorace = require(script.Parent.Dekorace)
local Dvur = require(script.Parent.Dvur)
local Hora = require(script.Parent.Hora)
local Obrys = require(script.Parent.Obrys)
local Stavby = require(script.Parent.Stavby)
local Zony = require(script.Parent.Zony)

local Prisery = {}

export type Druh = {
	id: string,
	zivoty: number,
	rychlost: number, -- studu za sekundu (hrac bezi 16)
	polomer: number,
	vyska: number,
	dosah: number, -- jak daleko od sebe da ranu (od stredu ke stredu)
	naprah: number, -- sekund mezi naprahem a ranou: cas uhnout
	pauza: number, -- sekund mezi dvema ranami
	odhozeni: number, -- studu za sekundu po zasahu; 0 = ranou se neda prerusit
	zlato: number,
	podil: number, -- k tomu dil z prijmu mazlicku za minutu
	jidlo: number, -- sance, ze vypadne jidlo
}

Prisery.DRUHY = {
	{ id = "bahnik", zivoty = 30, rychlost = 7, polomer = 1.5, vyska = 3.4, dosah = 4.4, naprah = 0.6, pauza = 1.8, odhozeni = 17, zlato = 8, podil = 0.08, jidlo = 0.12 },
	{ id = "kaminek", zivoty = 20, rychlost = 11, polomer = 1.1, vyska = 2.2, dosah = 3.8, naprah = 0.45, pauza = 1.5, odhozeni = 24, zlato = 6, podil = 0.06, jidlo = 0.12 },
	{ id = "balvan", zivoty = 90, rychlost = 5, polomer = 2.4, vyska = 5.4, dosah = 5.8, naprah = 0.85, pauza = 2.2, odhozeni = 0, zlato = 20, podil = 0.2, jidlo = 0.5 },
} :: { Druh }
Prisery.STROP_ZLATA = 400 -- nejvys za jednu priseru
Prisery.JIDLO = Config.TVOROVE.JIDLA_NA_KRMENI -- jedno krmeni
Prisery.XP = 3 -- partakovi toho, kdo priseru porazil

-- Vlny. Cas bezi, jen kdyz je majitel doma a hybe se.
Prisery.PRVNI = 75 -- sekund do prvni vlny v navsteve
Prisery.MEZI = { 210, 300 } -- a mezi dalsimi
Prisery.NEJVYS = 5 -- zivych na jednom ostrove
Prisery.VAROVANI = 4.5 -- jak dlouho se hlina jen trese
Prisery.LEZE = 0.7 -- a jak dlouho prisera leze ven
Prisery.ZAHRABAVA = 0.9
Prisery.CEKA = 14 -- kolik sekund stoji u dvora (nebo u hrace, ktery ma otevrene okno), nez to vzda

-- Hrac
Prisery.RAN = 3 -- po teto rane omdli
Prisery.NEZRANITELNY = 1.5 -- sekund po rane
Prisery.LECENI = 8 -- za jak dlouho bez rany se jedna zahoji
Prisery.MEC = 10
Prisery.KRIT = { SANCE = 0.15, NASOBEK = 2 }
Prisery.DOSAH_MECE = 7.5 -- od hrace k okraji prisery
Prisery.PAUZA_MECE = 0.38 -- sekund mezi svihy
Prisery.DOSAH_PARTAKA = 14
Prisery.PAUZA_PARTAKA = 2.4
function Prisery.kousnuti(level: number): number
	return 4 + level
end

function Prisery.odmena(druh: Druh, prijem: number): number
	return math.min(Prisery.STROP_ZLATA, druh.zlato + math.floor(math.max(0, prijem) * druh.podil))
end

-- Slozeni vlny jako cisla do DRUHY. poradi = kolikata vlna teto navstevy.
function Prisery.vlna(poradi: number, nahoda: Random): { number }
	if poradi <= 1 then
		return if nahoda:NextNumber() < 0.5 then { 1 } else { 1, 1 }
	elseif poradi == 2 then
		return { 1, 2 }
	end
	local slozeni: { number } = {}
	if poradi % 3 == 0 then
		table.insert(slozeni, 3)
	end
	for _ = #slozeni + 1, nahoda:NextInteger(2, 4) do
		table.insert(slozeni, if nahoda:NextNumber() < 0.55 then 1 else 2)
	end
	return slozeni
end

---------------------------------------------------------------------------------------------------
-- Kudy se da jit
---------------------------------------------------------------------------------------------------

export type Prekazka = { x: number, z: number, pul: number }

-- Vsechno, co na Farmlandu stoji: stavby, neobjevene ruiny, ozdoby a neporadek
function Prisery.prekazky(r: Stavby.Rozlozeni): { Prekazka }
	local seznam: { Prekazka } = {}
	local function pridat(o: number, x: number, z: number, strana: number)
		if o == 1 then
			table.insert(seznam, { x = x, z = z, pul = strana / 2 })
		end
	end
	for _, h in r.habitaty do
		pridat(h.o, h.x, h.z, Stavby.stranaHabitatu(h))
	end
	for _, m in r.zahony do
		pridat(m.o, m.x, m.z, Stavby.ZAHON)
	end
	local arena, chovna, dojo = r.arena, r.chovna, Stavby.dojo(r)
	if arena then
		pridat(arena.o, arena.x, arena.z, Stavby.ARENA)
	end
	if chovna then
		pridat(chovna.o, chovna.x, chovna.z, Stavby.CHOVNA)
	end
	if dojo then
		pridat(dojo.o, dojo.x, dojo.z, Stavby.DOJO)
	end
	for typ, m in r.ruiny or {} do
		pridat(m.o, m.x, m.z, Stavby.strana(typ))
	end
	for _, m in Stavby.ozdoby(r) do
		pridat(m.o, m.x, m.z, Stavby.strana("ozdoba", Dekorace.index(m.id)))
	end
	for zona = 1, Zony.NA_OSTROV do
		local stav = r.zony[zona]
		for kus = 1, Zony.KUSU do
			if stav == -1 or Zony.lezi(stav, kus) then
				local x, z = Zony.mistoKusu(zona, kus)
				pridat(1, x, z, 4.4)
			end
		end
	end
	return seznam
end

-- Cely roh s vezi a dvorem je pro prisery zavreny (stejny roh, kde se nestavi: Stavby.uHradu)
local function uDvora(x: number, z: number, r: number): boolean
	return x - r < -Config.HRAD.OD_CESTY and z - r < Config.HRAD.KONEC
end

function Prisery.volno(prekazky: { Prekazka }, x: number, z: number, r: number): boolean
	if uDvora(x, z, r) or not Obrys.uvnitr(1, x, z, 1.8 + r) then
		return false
	end
	for _, p in prekazky do
		if math.abs(x - p.x) < p.pul + r and math.abs(z - p.z) < p.pul + r then
			return false
		end
	end
	return true
end

local SCHOD = 1.6 -- o tolik vys prisera vystoupi; dolu skoci odkudkoli
local DOHLED = 3.6 -- jak daleko pred sebe se diva
local UHEL = math.rad(20)
local STRANA_DRZI = 1.5 -- sekund: obchazi porad na stejnou stranu

local function pruchozi(prekazky: { Prekazka }, x: number, z: number, uhel: number, delka: number, r: number): boolean
	local sx, sz = math.sin(uhel), math.cos(uhel)
	local vyska = Obrys.vyska(1, x, z)
	local n = math.max(1, math.ceil(delka / 1.2))
	for i = 1, n do
		local d = delka * i / n
		local bx, bz = x + sx * d, z + sz * d
		if not Prisery.volno(prekazky, bx, bz, r) then
			return false
		end
		local nova = Obrys.vyska(1, bx, bz)
		if nova - vyska > SCHOD then
			return false
		end
		vyska = nova
	end
	return true
end

-- Kam jit, kdyz je cil nahore na terase: vede tam jen cesta po schodech uprostred
local function presSchody(x: number, z: number, cx: number, cz: number): (number, number)
	local sch = Obrys.SCHODY
	for _, t in Obrys.TERASY do
		local konec = t.z + sch.delka + 1.5
		if z < t.z and cz >= t.z then
			local kx = math.clamp(x, -2, 2)
			if math.abs(x) < 2.8 and z > t.z - 6 then
				return kx, konec
			end
			return kx, t.z - 3
		elseif z >= t.z and z < t.z + sch.delka and math.abs(x) < sch.pul and cz >= t.z and Obrys.vyska(1, cx, cz) > Obrys.vyska(1, x, z) + 1 then
			return x, konec
		end
	end
	return cx, cz
end

export type Telo = { x: number, z: number, strana: number, stranaDo: number }

-- Jeden krok k cili. Do prekazky nejde, uhne ji stranou. Vraci, o kolik se posunula.
function Prisery.krok(prekazky: { Prekazka }, t: Telo, cilX: number, cilZ: number, rychlost: number, dt: number, r: number, ted: number): number
	local cx, cz = presSchody(t.x, t.z, cilX, cilZ)
	local dx, dz = cx - t.x, cz - t.z
	local dal = math.sqrt(dx * dx + dz * dz)
	if dal < 0.05 then
		return 0
	end
	local krok = math.min(dal, rychlost * dt)
	local videt = math.max(krok, math.min(dal, DOHLED))
	local primo = math.atan2(dx, dz)
	local uhel: number? = nil
	if pruchozi(prekazky, t.x, t.z, primo, videt, r) then
		uhel = primo
		if ted > t.stranaDo then
			t.strana = 0
		end
	else
		local strany = if t.strana ~= 0 then { t.strana, -t.strana } else { 1, -1 }
		if t.strana == 0 then
			-- Na zacatku obchazeni vyhraje strana s mensi zajizdkou, potom uz se nemeni
			for i = 1, 8 do
				for _, s in strany do
					if not uhel and pruchozi(prekazky, t.x, t.z, primo + s * i * UHEL, videt, r) then
						uhel, t.strana = primo + s * i * UHEL, s
					end
				end
			end
		else
			for _, s in strany do
				for i = 1, 8 do
					if not uhel and pruchozi(prekazky, t.x, t.z, primo + s * i * UHEL, videt, r) then
						uhel, t.strana = primo + s * i * UHEL, s
					end
				end
			end
		end
		t.stranaDo = ted + STRANA_DRZI
	end
	if not uhel then
		return 0
	end
	t.x += math.sin(uhel) * krok
	t.z += math.cos(uhel) * krok
	return krok
end

-- Odhozeni po zasahu: jen kdyz je kam
function Prisery.odhodit(prekazky: { Prekazka }, t: Telo, dx: number, dz: number, r: number)
	local delka = math.sqrt(dx * dx + dz * dz)
	if delka > 0.01 and pruchozi(prekazky, t.x, t.z, math.atan2(dx, dz), delka, r) then
		t.x += dx
		t.z += dz
	end
end

-- Kde prisery cekaji, kdyz je hrac ve dvore: na ceste pred vchodem, celem k nemu
function Prisery.cekani(poradi: number): (number, number)
	local vchod = Dvur.vchod()
	local rada = (poradi - 1) % 2
	return 4 * rada - 0.5, vchod.Z + (math.floor((poradi - 1) / 2) - 1 + 0.5 * rada) * 5
end

-- Kde prisera vyleze: pred jeskyni v hore, kdyz k ni hrac nema daleko, jinak ze zeme kus od nej.
-- jina = mista ostatnich ve vlne. nil = ostrov je plny.
local JESKYNE = (Hora.ram(CFrame.identity) * CFrame.new(0, 0, -11)).Position
Prisery.OD_JESKYNE = 55 -- hora stoji od 24. 12. na ostrove: z vetsi dalky by prisery sly k hraci moc dlouho
function Prisery.vylez(prekazky: { Prekazka }, hx: number, hz: number, r: number, jina: { Telo }, nahoda: Random): (number?, number?)
	local function jde(x: number, z: number): boolean
		if not Prisery.volno(prekazky, x, z, r + 0.4) then
			return false
		end
		for _, t in jina do
			if (t.x - x) ^ 2 + (t.z - z) ^ 2 < 25 then
				return false
			end
		end
		return true
	end
	local kJeskyni = math.sqrt((JESKYNE.X - hx) ^ 2 + (JESKYNE.Z - hz) ^ 2)
	if kJeskyni < Prisery.OD_JESKYNE and kJeskyni > 14 then
		for _ = 1, 14 do
			local x, z = JESKYNE.X + nahoda:NextNumber(-8, 8), JESKYNE.Z + nahoda:NextNumber(-8, 8)
			if jde(x, z) then
				return x, z
			end
		end
	end
	for pokus = 1, 70 do
		local uhel = nahoda:NextNumber(0, 2 * math.pi)
		local dal = if pokus < 45 then nahoda:NextNumber(18, 28) else nahoda:NextNumber(12, 45)
		local x, z = hx + math.sin(uhel) * dal, hz + math.cos(uhel) * dal
		if jde(x, z) then
			return x, z
		end
	end
	return nil, nil
end

return Prisery
