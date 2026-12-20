--!strict
-- Jedno pole na profil. -1 = trava, 0 = volny vybeh, kladne cislo = ID mazlicka.
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)
local Pozemky = {}

-- Rozcesti (napad autora N2, 20. 12.): drevena plosina na konci cesty pres Farmland. Stoji na ni
-- rozcestnik a vychazi z ni most ke kazdemu dalsimu ostrovu (Shared.Mosty, vzhled Krajina.rozcesti).
Pozemky.ROZCESTI = Obrys.VRCHOL.z -- mistni z stredu plosiny (cesta konci pred schody na vrchol)
Pozemky.PLOSINA = 6 -- tak daleko od stredu plosiny zacinaji prkna mostu
Pozemky.POLOMER_PLOSINY = Obrys.VRCHOL.polomer -- usti obou mostu lezi cela na plosine
Pozemky.VYSKA_ROZCESTI = Obrys.VRCHOL.vyska -- o kolik stoji plosina nad travou (mosty z ni k ostrovum klesaji)

-- Kterym smerem lezi ostrov od rozcesti: jednotkovy smer (x, z) v mistnich souradnicich domovskeho
-- ostrova, uhel natoceni kolem svisle osy a vzdalenost stredu ostrova od stredu plosiny.
function Pozemky.smer(ostrov: number): (number, number, number, number)
	local popis = Config.OSTROVY[ostrov]
	local dx, dz = popis.x, popis.z - Pozemky.ROZCESTI
	local daleko = math.sqrt(dx * dx + dz * dz)
	return dx / daleko, dz / daleko, math.atan2(dx, dz), daleko
end

-- Zadny stred ostrova neni od stredu domovskeho dal (pro hledani ostrovu v dohledu)
local nejdal = 0
for _, popis in Config.OSTROVY do
	nejdal = math.max(nejdal, math.sqrt(popis.x * popis.x + popis.z * popis.z))
end
Pozemky.NEJDAL = nejdal

-- Poradi je soucast ulozeneho profilu. Prochod mezi radami vede k mostu.
local body = {
	Vector3.new(-28, 0, -11), Vector3.new(-11, 0, -11), Vector3.new(11, 0, -11), Vector3.new(28, 0, -11),
	Vector3.new(-28, 0, 11), Vector3.new(-11, 0, 11), Vector3.new(11, 0, 11), Vector3.new(28, 0, 11),
	Vector3.new(-28, 0, 28), Vector3.new(-11, 0, 28), Vector3.new(11, 0, 28), Vector3.new(28, 0, 28),
}
Pozemky.POCET = #body

-- Stred ostrova na urovni travy. Dalsi ostrovy jsou natocene k rozcesti: jejich -Z (prichod, zacatek
-- cesty a prvni rada parcel) miri k mostu, stejne jako driv, kdyz lezely v rade za sebou.
function Pozemky.stred(domov: CFrame, ostrov: number): CFrame
	if ostrov == 1 then
		return domov
	end
	local popis = Config.OSTROVY[ostrov]
	local _, _, uhel = Pozemky.smer(ostrov)
	return domov * CFrame.new(popis.x, 0, popis.z) * CFrame.Angles(0, uhel, 0)
end

function Pozemky.ostrov(index: number): number
	return math.ceil(index / #body)
end

function Pozemky.poloha(domov: CFrame, index: number): CFrame
	return Pozemky.stred(domov, Pozemky.ostrov(index)) * CFrame.new(body[(index - 1) % #body + 1])
end

-- Kde lezel pozemek ve starem pevnem rozlozeni: cislo ostrova a misto vzhledem k jeho stredu.
-- Od 0.29.0 stoji stavby volne (shared/Stavby.luau), tohle slouzi jen prevodu starych profilu.
function Pozemky.misto(index: number): (number, Vector3)
	return Pozemky.ostrov(index), body[(index - 1) % #body + 1]
end

function Pozemky.index(pole: {number}, cislo: unknown): number?
	if typeof(cislo) == "number" and cislo % 1 == 0 and cislo >= 1 and cislo <= #pole then
		return cislo
	end
	return nil
end

function Pozemky.pridatOstrov(pole: {number})
	for _ = 1, #body do
		table.insert(pole, -1)
	end
end

-- Starsi profily nemaji pole, drive se tvorove rozmistovali automaticky.
function Pozemky.nacist(ulozene: any, id: {[number]: number}, pocet: number): {number}
	local pole: {number} = {}
	local seznam = if typeof(ulozene) == "table" then ulozene else {}
	local ostrovu = math.clamp(math.max(math.floor(#seznam / #body), math.ceil(pocet / #body)), 1, #Config.OSTROVY)
	local umisten: {[number]: boolean} = {}
	for i = 1, ostrovu * #body do
		local stary = seznam[i]
		local novy = if typeof(stary) == "number" then id[stary] else nil
		if novy and not umisten[novy] then
			pole[i] = novy
			umisten[novy] = true
		else
			pole[i] = if stary == 0 then 0 else -1
		end
	end
	for i = 1, pocet do
		if not umisten[i] then
			local volny = table.find(pole, -1) or table.find(pole, 0)
			if volny then
				pole[volny] = i
			end
		end
	end
	return pole
end

return Pozemky
