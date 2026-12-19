--!strict
-- Zony (zadani autora 19. 12.): ostrov je rozdeleny na zony plne neporadku.
-- Zonu hrac nejdriv koupi, potom uklidi kus po kusu a teprve v uklizene zone stavi vybehy.
-- Ciste vypocty bez instanci, pouziva je server i klient.
--
-- Profil `zony` ma jedno cislo na zonu (tri zony na ostrov, v poradi pozemku):
--   -1 = zona jeste neni koupena
--    0 = uklizeno, da se stavet
--   >0 = koupeno, bity rikaji, ktere kusy neporadku jeste lezi (bit k-1 = kus k)
local Config = require(script.Parent.Config)
local Pozemky = require(script.Parent.Pozemky)

local Zony = {}

Zony.NA_OSTROV = Config.ZONY.NA_OSTROV
Zony.MIST = Pozemky.POCET / Config.ZONY.NA_OSTROV -- pozemku v jedne zone
Zony.KUSU = Config.ZONY.KUSU
Zony.PLNA = 2 ^ Config.ZONY.KUSU - 1 -- vsechny kusy na miste

-- Cislo zony, do ktere pozemek patri
function Zony.zona(pozemek: number): number
	return math.ceil(pozemek / Zony.MIST)
end

-- Ostrov, na kterem zona lezi
function Zony.ostrov(zona: number): number
	return math.ceil(zona / Zony.NA_OSTROV)
end

-- Cena zony. Zony dalsich ostrovu jsou v cene ostrova, proto nil.
function Zony.cena(zona: number): number?
	return Config.ZONY.CENY[zona]
end

-- Da se v zone stavet?
function Zony.uklizena(zony: { number }, zona: number): boolean
	return zony[zona] == 0
end

function Zony.lezi(stav: number, kus: number): boolean
	return stav > 0 and bit32.band(stav, bit32.lshift(1, kus - 1)) ~= 0
end

function Zony.zbyva(stav: number): number
	local n = 0
	for kus = 1, Zony.KUSU do
		if Zony.lezi(stav, kus) then
			n += 1
		end
	end
	return n
end

-- Stav zony po uklizeni jednoho kusu
function Zony.bezKusu(stav: number, kus: number): number
	return if Zony.lezi(stav, kus) then stav - bit32.lshift(1, kus - 1) else stav
end

-- Smi hrac zonu koupit? Kupuje se popořadě a jen zony s cenou.
function Zony.lzeKoupit(zony: { number }, zona: number): boolean
	return zony[zona] == -1 and Zony.cena(zona) ~= nil and (zona == 1 or zony[zona - 1] ~= -1)
end

-- Novy hrac: prvni zona je jeho (neuklizena), dalsi si koupi
function Zony.nove(): { number }
	local zony = {}
	for zona = 1, Zony.NA_OSTROV do
		zony[zona] = if Zony.cena(zona) == 0 then Zony.PLNA else -1
	end
	return zony
end

-- Novy ostrov prinese tri koupene, ale neuklizene zony
function Zony.pridatOstrov(zony: { number })
	for _ = 1, Zony.NA_OSTROV do
		table.insert(zony, Zony.PLNA)
	end
end

-- Nacte zony z ulozeneho profilu. Profil ulozeny pred zonami (bez pole `zony`) ma vsechno uklizene,
-- at stary hrac o nic neprijde. Zona, kde uz neco stoji, je vzdy uklizena.
function Zony.nacist(ulozene: any, pozemky: { number }): { number }
	local zony: { number } = {}
	local stare = typeof(ulozene) ~= "table"
	for zona = 1, #pozemky / Zony.MIST do
		local hodnota = if stare then 0 else ulozene[zona]
		local stav = Zony.PLNA
		if typeof(hodnota) == "number" and hodnota % 1 == 0 and hodnota >= -1 and hodnota <= Zony.PLNA then
			stav = hodnota
		end
		local cena = Zony.cena(zona)
		if stav == -1 and (cena == nil or cena == 0) then
			stav = Zony.PLNA -- zona zdarma a zony koupeneho ostrova nemohou byt zamcene
		end
		for pozemek = (zona - 1) * Zony.MIST + 1, zona * Zony.MIST do
			if pozemky[pozemek] >= 0 then
				stav = 0
			end
		end
		zony[zona] = stav
	end
	return zony
end

-- Stred zony na povrchu ostrova (mezi jejimi pozemky)
function Zony.stred(domov: CFrame, zona: number): CFrame
	local prvni = Pozemky.poloha(domov, (zona - 1) * Zony.MIST + 1)
	local posledni = Pozemky.poloha(domov, zona * Zony.MIST)
	return prvni:Lerp(posledni, 0.5)
end

-- Kde lezi kus neporadku: na pozemcich a mezi nimi, stred zony (cesta k mostu) zustava volny
local POSUNY = {
	Vector3.new(-28, 0, 1.5),
	Vector3.new(-19.5, 0, -2.5),
	Vector3.new(-11, 0, 2),
	Vector3.new(11, 0, -2),
	Vector3.new(19.5, 0, 2.5),
	Vector3.new(28, 0, -1.5),
}

function Zony.kus(domov: CFrame, zona: number, kus: number): CFrame
	return Zony.stred(domov, zona) * CFrame.new(POSUNY[(kus - 1) % #POSUNY + 1]) * CFrame.Angles(0, (zona * 7 + kus * 3) % 6, 0)
end

return Zony
