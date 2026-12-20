--!strict
-- Zastavene mosty (zadani autora 20. 12.): most na dalsi ostrov stoji od zacatku, ale je zavaleny.
-- Je rozdeleny na useky. Usek hrac koupi u cedule, uklidi naradim kus po kusu (stejne jako parcelu,
-- viz Shared.Zony a Systems/Uklid) a po poslednim useku se ostrov za mostem odemkne.
-- Ciste vypocty bez instanci, pouziva je server i klient.
--
-- Profil `mosty` ma jedno cislo na usek, useky vsech mostu jdou za sebou (most na Blossom, potom na Frost):
--   -1 = usek jeste neni koupeny
--    0 = uklizeno, da se projit
--   >0 = koupeno, bity rikaji, ktere kusy jeste lezi (bit k-1 = kus k), stejne jako u zon
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)

local Mosty = {}

Mosty.KUSU = Config.MOSTY.KUSU
Mosty.PLNA = 2 ^ Config.MOSTY.KUSU - 1 -- vsechny kusy na miste
Mosty.SIRKA = 10 -- sirka mostovky (prkna presahuji o kousek)
Mosty.VRCH = 0.13 -- vrch prken nad travou ostrova (viz Krajina.most)

type Usek = { ostrov: number, poradi: number, cena: number }
local CENY: { { number } } = Config.MOSTY.CENY :: any
local USEKY: { Usek } = {}
local PRVNI: { [number]: number } = {} -- cislo prvniho useku mostu na dany ostrov
for ostrov = 2, #Config.OSTROVY do
	PRVNI[ostrov] = #USEKY + 1
	for poradi, cena in CENY[ostrov] or {} do
		table.insert(USEKY, { ostrov = ostrov, poradi = poradi, cena = cena })
	end
end
Mosty.POCET = #USEKY

-- Ostrov, ke kteremu most s timto usekem vede (0 = takovy usek neni)
function Mosty.ostrov(usek: number): number
	local u = USEKY[usek]
	return if u then u.ostrov else 0
end

-- Prvni a posledni usek mostu na dany ostrov (prvni > posledni = ostrov most nema)
function Mosty.useky(ostrov: number): (number, number)
	local prvni = PRVNI[ostrov]
	if not prvni then
		return 1, 0
	end
	return prvni, prvni + #(CENY[ostrov] or {}) - 1
end

-- Kolikaty je usek ve svem moste a kolik useku most ma
function Mosty.poradi(usek: number): (number, number)
	local u = USEKY[usek]
	if not u then
		return 0, 0
	end
	return u.poradi, #CENY[u.ostrov]
end

function Mosty.cena(usek: number): number?
	local u = USEKY[usek]
	return if u then u.cena else nil
end

-- Novy hrac: zadny usek neni koupeny
function Mosty.nove(): { number }
	return table.create(Mosty.POCET, -1)
end

-- Nacte mosty z ulozeneho profilu. ostrovu = kolik ostrovu hrac ma. Most na ostrov, ktery hrac uz ma,
-- je vzdy cely uklizeny: stary profil (bez pole `mosty`) o nic neprijde a nic neplati znovu.
function Mosty.nacist(ulozene: any, ostrovu: number): { number }
	local mosty: { number } = {}
	local seznam = if typeof(ulozene) == "table" then ulozene else {}
	for usek, u in USEKY do
		local stav = -1
		local hodnota = seznam[usek]
		if u.ostrov <= ostrovu then
			stav = 0
		elseif typeof(hodnota) == "number" and hodnota % 1 == 0 and hodnota >= -1 and hodnota <= Mosty.PLNA then
			stav = hodnota
		end
		mosty[usek] = stav
	end
	return mosty
end

-- Kolik useku mostu na dany ostrov je uklizeno a kolik jich most ma
function Mosty.uklizeno(mosty: { number }, ostrov: number): (number, number)
	local prvni, posledni = Mosty.useky(ostrov)
	local n = 0
	for usek = prvni, posledni do
		if mosty[usek] == 0 then
			n += 1
		end
	end
	return n, posledni - prvni + 1
end

-- Je most na dany ostrov cely pruchozi?
function Mosty.hotovy(mosty: { number }, ostrov: number): boolean
	local n, celkem = Mosty.uklizeno(mosty, ostrov)
	return celkem > 0 and n == celkem
end

-- Smi hrac usek koupit? Jen na moste k dalsimu ostrovu v poradi a az po uklizeni predchoziho useku.
-- ostrovu = kolik ostrovu hrac ma.
function Mosty.lzeKoupit(mosty: { number }, usek: number, ostrovu: number): boolean
	local u = USEKY[usek]
	return u ~= nil and mosty[usek] == -1 and u.ostrov == ostrovu + 1 and (u.poradi == 1 or mosty[usek - 1] == 0)
end

-- Prvni usek, ktery na moste k danemu ostrovu jeste neni uklizeny (nil = most je pruchozi)
function Mosty.dalsi(mosty: { number }, ostrov: number): number?
	local prvni, posledni = Mosty.useky(ostrov)
	for usek = prvni, posledni do
		if mosty[usek] ~= 0 then
			return usek
		end
	end
	return nil
end

-- Jak daleko od stredu ostrova zacinaji na jeho ose prkna mostu: kousek pred okrajem travy,
-- at most na ostrov dosedne (na domovskem 5 studu, na kulatych 7). Tam take konci dlazdena cesta.
function Mosty.kraj(ostrov: number): number
	return math.floor(Obrys.polomer(ostrov, 0, 1)) - (if ostrov == 1 then 5 else 7)
end

-- Kde most na dany ostrov zacina a konci: mistni z od stredu domovskeho ostrova
function Mosty.rozmezi(ostrov: number): (number, number)
	return Config.OSTROVY[ostrov - 1].vzdalenost + Mosty.kraj(ostrov - 1), Config.OSTROVY[ostrov].vzdalenost - Mosty.kraj(ostrov)
end

-- Zacatek a konec useku (mistni z od stredu domovskeho ostrova). Useky deli most na stejne dily.
function Mosty.usek(usek: number): (number, number)
	local u = USEKY[usek]
	local zacatek, konec = Mosty.rozmezi(u.ostrov)
	local dil = (konec - zacatek) / #CENY[u.ostrov]
	return zacatek + (u.poradi - 1) * dil, zacatek + u.poradi * dil
end

-- Co na useku lezi (druhy z Shared.Prekazky v biomu ostrova, ke kteremu most vede). V kazdem useku
-- jsou vsechna tri naradi. Bez potoku a vysokych stromu: na most patri kmeny, trni, balvany, kry a zaveje.
local DRUHY: { { number } } = {
	{ 5, 9, 1 }, -- Blossom: tresnovy kmen, sipkove trni, mechove balvany
	{ 6, 10, 8 }, -- hromada listku, stara zed, parez
	{ 7, 11, 9 }, -- ruzenin, pergola, trni
	{ 10, 3, 8 }, -- Frost: ledove kry, zavej, ojinena klada
	{ 6, 1, 11 }, -- snehove koule, ledove balvany, zmrzly ker
	{ 8, 4, 3 }, -- klada, skala s rampouchy, zavej
	{ 7, 2, 6 }, -- krystaly, sucha borovice, snehove koule
}

function Mosty.druh(usek: number, kus: number): number
	local rada = DRUHY[usek]
	local druh = rada and rada[kus]
	-- Kdyby v Configu pribyl usek bez radku vyse: krumpac, sekera, lopata dokola
	return druh or ((usek * 3 + kus - 1) % 12 + 1)
end

local U_CEDULE = 3 -- prvni study useku patri ceduli a provazu, prekazky lezi az za nimi
-- Posledni kus useku lezi o tolik bliz k zacatku (prostredni o pulku, prvni zustava na miste u provazu):
-- vysoka prekazka na konci useku prochazela ceduli dalsiho useku
local PRED_KONCEM = 1.5

-- Misto kusu na moste. domov = povrch domovskeho ostrova. Kusy lezi cik cak, at most opravdu zavali.
function Mosty.kus(domov: CFrame, usek: number, kus: number): CFrame
	local z0, z1 = Mosty.usek(usek)
	local krok = (z1 - z0 - U_CEDULE) / Mosty.KUSU
	local zpet = if Mosty.KUSU > 1 then (kus - 1) / (Mosty.KUSU - 1) * PRED_KONCEM else 0
	local strana = if (usek + kus) % 2 == 0 then 1 else -1
	return domov * CFrame.new(strana * 1.8, Mosty.VRCH, z0 + U_CEDULE + (kus - 0.5) * krok - zpet) * CFrame.Angles(0, ((usek * 3 + kus) % 4) * math.pi / 2, 0)
end

-- Kde stoji cedule useku: na zacatku useku u leveho zabradli, natocena k prichazejicimu hraci.
-- Stoji stranou, at je pres provaz videt, co na moste lezi.
function Mosty.cedule(domov: CFrame, usek: number): CFrame
	local z0 = Mosty.usek(usek)
	return domov * CFrame.new(-2.9, Mosty.VRCH, z0 + 0.6) * CFrame.Angles(0, math.rad(-12), 0)
end

-- Provaz s praporky pres most na zacatku useku: stred na mostovce a pul delky
function Mosty.provaz(domov: CFrame, usek: number): (CFrame, number)
	local z0 = Mosty.usek(usek)
	return domov * CFrame.new(0, Mosty.VRCH, z0 + 1.4), Mosty.SIRKA / 2 - 0.7
end

-- Stred useku na mostovce (konfety, napisy)
function Mosty.stred(domov: CFrame, usek: number): CFrame
	local z0, z1 = Mosty.usek(usek)
	return domov * CFrame.new(0, Mosty.VRCH, (z0 + z1) / 2)
end

-- Neviditelna zabrana useku: jeji stred na mostovce a delka podel mostu. Nekoupeny usek je zavreny
-- cely od cedule dal (na most se neda vylezt ani z plaze nebo z vody), koupeny a neuklizeny ma zed
-- jen na konci: hrac do nej vejde uklizet, ale dal neprojde.
function Mosty.zabrana(domov: CFrame, usek: number, koupeny: boolean): (CFrame, number)
	local z0, z1 = Mosty.usek(usek)
	if koupeny then
		return domov * CFrame.new(0, Mosty.VRCH, z1 - 0.5), 1
	end
	local od = z0 + 2
	return domov * CFrame.new(0, Mosty.VRCH, (od + z1) / 2), z1 - od
end

return Mosty
