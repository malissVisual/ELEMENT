--!strict
-- Mosty z rozcesti (napad autora N2, 20. 12. odpoledne): na konci Farmlandu stoji rozcestnik a od nej vede
-- most ke kazdemu dalsimu ostrovu. Most na zacatku nestoji. Je rozdeleny na useky: hrac usek zaplati
-- u cedule a prkna se pred nim sama poskladaji (jako v tycoonu). Po poslednim useku je ostrov jeho.
-- Rano 20. 12. mosty staly zavalene a useky se po koupi uklizely naradim; profil z te doby ma kazdy
-- koupeny usek rovnou postaveny, o nic zaplaceneho hrac neprijde.
-- Ciste vypocty bez instanci, pouziva je server i klient.
--
-- Profil `mosty` ma jedno cislo na usek, useky vsech mostu jdou za sebou (most na Blossom, potom na Frost):
--   -1 = usek jeste nestoji
--    0 = postaveno, da se projit
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)
local Pozemky = require(script.Parent.Pozemky)
local Zony = require(script.Parent.Zony)

local Mosty = {}

Mosty.SIRKA = 10 -- sirka mostovky (prkna presahuji o kousek)
Mosty.VRCH = 0.13 -- vrch prken nad travou ostrova (viz Krajina.mostUsek)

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

-- Novy hrac: zadny usek nestoji
function Mosty.nove(): { number }
	return table.create(Mosty.POCET, -1)
end

-- Nacte mosty z ulozeneho profilu. ma = ktere ostrovy hrac ma (Zony.maVProfilu). Most na ostrov, ktery
-- hrac uz ma, stoji vzdy cely: stary profil (bez pole `mosty`) o nic neprijde a nic neplati znovu. Usek
-- koupeny v dobe zavalenych mostu (kladne cislo = lezici prekazky) je zaplaceny, proto stoji taky.
-- Rozestavene smi byt mosty ke vsem ostrovum, ktere hrac nema (na rozcesti si vybira).
function Mosty.nacist(ulozene: any, ma: { boolean }): { number }
	local mosty: { number } = {}
	local seznam = if typeof(ulozene) == "table" then ulozene else {}
	for usek, u in USEKY do
		local hodnota = seznam[usek]
		local stoji = ma[u.ostrov] == true or (typeof(hodnota) == "number" and hodnota >= 0)
		mosty[usek] = if stoji then 0 else -1
	end
	-- Useky se stavi popořadě: za prvni mezerou uz nic stat nemuze (poskozeny profil)
	for usek, u in USEKY do
		if u.poradi > 1 and mosty[usek - 1] ~= 0 then
			mosty[usek] = -1
		end
	end
	return mosty
end

-- Kolik useku mostu na dany ostrov stoji a kolik jich most ma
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

-- Je most na dany ostrov cely?
function Mosty.hotovy(mosty: { number }, ostrov: number): boolean
	local n, celkem = Mosty.uklizeno(mosty, ostrov)
	return celkem > 0 and n == celkem
end

-- Smi hrac usek postavit? Na moste ke kazdemu ostrovu, ktery jeste nema, a az za predchozim usekem.
-- zony = parcely hrace (podle nich se pozna, ktere ostrovy ma).
function Mosty.lzeKoupit(mosty: { number }, usek: number, zony: { number }): boolean
	local u = USEKY[usek]
	return u ~= nil and mosty[usek] == -1 and not Zony.ma(zony, u.ostrov) and (u.poradi == 1 or mosty[usek - 1] == 0)
end

-- Ke kteremu ostrovu hrace vest (rady v Hud): k tomu s rozestavenym mostem, jinak k nejlevnejsimu, ktery
-- jeste nema. Pri shode rozhoduje, kolik zlata do konce mostu zbyva. 0 = hrac ma vsechny ostrovy.
function Mosty.cil(mosty: { number }, zony: { number }): number
	local cil, cilStoji, cilZbyva = 0, false, math.huge
	for ostrov = 2, #Config.OSTROVY do
		if Zony.ma(zony, ostrov) then
			continue
		end
		local prvni, posledni = Mosty.useky(ostrov)
		local stoji, zbyva = false, 0
		for usek = prvni, posledni do
			if mosty[usek] == 0 then
				stoji = true
			else
				zbyva += USEKY[usek].cena
			end
		end
		if posledni >= prvni and ((stoji and not cilStoji) or (stoji == cilStoji and zbyva < cilZbyva)) then
			cil, cilStoji, cilZbyva = ostrov, stoji, zbyva
		end
	end
	return cil
end

-- Prvni usek, ktery na moste k danemu ostrovu jeste nestoji (nil = most je cely)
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

-- Osa mostu na dany ostrov. Pocatek lezi na plosine rozcesti (Pozemky.PLOSINA od jejiho stredu) ve vysce
-- rozcesti, +Z miri po mostovce k ostrovu. Kdyz rozcesti stoji vys nez ostrov, osa klesa s mostem.
-- domov = povrch domovskeho ostrova.
function Mosty.osa(domov: CFrame, ostrov: number): CFrame
	local dx, dz, uhel, daleko = Pozemky.smer(ostrov)
	local vodorovne = daleko - Pozemky.PLOSINA - Mosty.kraj(ostrov)
	local sklon = math.atan2(Pozemky.VYSKA_ROZCESTI, vodorovne)
	return domov
		* CFrame.new(dx * Pozemky.PLOSINA, Pozemky.VYSKA_ROZCESTI, Pozemky.ROZCESTI + dz * Pozemky.PLOSINA)
		* CFrame.Angles(0, uhel, 0)
		* CFrame.Angles(sklon, 0, 0)
end

-- Delka mostovky od rozcesti po okraj ostrova (merena po mostovce)
function Mosty.delka(ostrov: number): number
	local _, _, _, daleko = Pozemky.smer(ostrov)
	local vodorovne = daleko - Pozemky.PLOSINA - Mosty.kraj(ostrov)
	return math.sqrt(vodorovne * vodorovne + Pozemky.VYSKA_ROZCESTI * Pozemky.VYSKA_ROZCESTI)
end

-- Zacatek a konec useku na ose jeho mostu (Mosty.osa). Useky deli most na stejne dily.
function Mosty.usek(usek: number): (number, number)
	local u = USEKY[usek]
	local dil = Mosty.delka(u.ostrov) / #CENY[u.ostrov]
	return (u.poradi - 1) * dil, u.poradi * dil
end

-- Na ktere strane osy mostu je vnejsi zabradli (dal od druheho mostu): 1 = mistni -X, -1 = mistni +X.
-- Cedule obou mostu tak na rozcesti stoji daleko od sebe a jejich napisy se neprekryvaji.
local function vnejsi(ostrov: number): number
	local dx = Pozemky.smer(ostrov)
	return if dx > 0 then -1 else 1
end

-- Misto na mostovce (x napric, z po ose mostu) se svislou osou Y: cedule, kuly provazu a zabrana stoji
-- rovne, i kdyz most z rozcesti klesa. Pred zacatkem mostu (z < 0) lezi misto na rovne plosine rozcesti.
local function rovne(domov: CFrame, ostrov: number, x: number, z: number): CFrame
	local bod = Mosty.osa(domov, ostrov) * Vector3.new(x, 0, math.max(z, 0))
	local _, _, uhel = Pozemky.smer(ostrov)
	return (domov.Rotation + bod) * CFrame.Angles(0, uhel, 0) * CFrame.new(0, Mosty.VRCH, math.min(z, 0))
end

-- Kde stoji cedule useku: na konci toho, co uz stoji (u prvniho useku na plosine rozcesti), u vnejsiho
-- zabradli a natocena k prichazejicimu hraci.
function Mosty.cedule(domov: CFrame, usek: number): CFrame
	local z0 = Mosty.usek(usek)
	local ven = vnejsi(Mosty.ostrov(usek))
	if Mosty.poradi(usek) == 1 then
		-- Na rozcesti stoji cedule vsech mostu: kazda az u vnejsiho kraje sveho usti, at jsou co nejdal
		-- od sebe (12,4 studu misto 10,8) a jejich vyzvy se nepotkaji (Mosty.dosah)
		return rovne(domov, Mosty.ostrov(usek), -4.4 * ven, z0 - 1.6) * CFrame.Angles(0, math.rad(-12) * ven, 0)
	end
	return rovne(domov, Mosty.ostrov(usek), -2.9 * ven, z0 - 1.3) * CFrame.Angles(0, math.rad(-12) * ven, 0)
end

-- Z jake dalky jde usek u cedule zaplatit. Prvni useky maji cedule vedle sebe na rozcesti: dosah je
-- tam mensi nez pul vzdalenosti k nejblizsi sousedni ceduli, takze z jednoho mista hrac nikdy
-- nedosahne na dve. Po zaplaceni dilu jednoho mostu mu E na miste nezaplati dil druheho (T47).
Mosty.DOSAH = 8
function Mosty.dosah(usek: number): number
	if Mosty.poradi(usek) ~= 1 then
		return Mosty.DOSAH
	end
	local tady = Mosty.cedule(CFrame.identity, usek).Position
	local nejbliz = math.huge
	for jiny = 1, Mosty.POCET do
		if jiny ~= usek and Mosty.poradi(jiny) == 1 then
			nejbliz = math.min(nejbliz, (Mosty.cedule(CFrame.identity, jiny).Position - tady).Magnitude)
		end
	end
	return math.min(Mosty.DOSAH, nejbliz / 2 - 0.3)
end

-- Svitici ploska na zemi pred nepostavenym usekem (jako tlacitko v tycoonu, plati se u cedule vedle)
function Mosty.ploska(domov: CFrame, usek: number): CFrame
	local z0 = Mosty.usek(usek)
	-- U prvniho useku lezi ploska bliz k ceduli: jeji vyzva ma na rozcesti kratsi dosah (Mosty.dosah)
	local x = (if Mosty.poradi(usek) == 1 then -1 else 1.2) * vnejsi(Mosty.ostrov(usek))
	if z0 - 1.7 < 0 then
		-- Prvni usek: ploska lezi na rovne plosine rozcesti
		return rovne(domov, Mosty.ostrov(usek), x, z0 - 1.7) * CFrame.new(0, 0.08, 0)
	end
	return Mosty.osa(domov, Mosty.ostrov(usek)) * CFrame.new(x, Mosty.VRCH + 0.08, z0 - 1.7)
end

-- Provaz s praporky pres konec toho, co uz stoji: stred na mostovce a pul delky
function Mosty.provaz(domov: CFrame, usek: number): (CFrame, number)
	local z0 = Mosty.usek(usek)
	return rovne(domov, Mosty.ostrov(usek), 0, z0 - 0.3), Mosty.SIRKA / 2 - 0.7
end

-- Stred useku na mostovce (konfety, napisy)
function Mosty.stred(domov: CFrame, usek: number): CFrame
	local z0, z1 = Mosty.usek(usek)
	return Mosty.osa(domov, Mosty.ostrov(usek)) * CFrame.new(0, Mosty.VRCH, (z0 + z1) / 2)
end

-- Neviditelna zabrana na konci toho, co uz stoji: dal je jen voda, hrac nema spadnout z otevreneho konce
function Mosty.zabrana(domov: CFrame, usek: number): CFrame
	local z0 = Mosty.usek(usek)
	return rovne(domov, Mosty.ostrov(usek), 0, z0 + 0.5)
end

return Mosty
