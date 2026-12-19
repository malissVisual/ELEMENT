--!strict
-- Jedno pole na profil. -1 = trava, 0 = volny vybeh, kladne cislo = ID mazlicka.
local Config = require(script.Parent.Config)
local Pozemky = {}

-- Poradi je soucast ulozeneho profilu. Prochod mezi radami vede k mostu.
local body = {
	Vector3.new(-28, 0, -11), Vector3.new(-11, 0, -11), Vector3.new(11, 0, -11), Vector3.new(28, 0, -11),
	Vector3.new(-28, 0, 11), Vector3.new(-11, 0, 11), Vector3.new(11, 0, 11), Vector3.new(28, 0, 11),
	Vector3.new(-28, 0, 28), Vector3.new(-11, 0, 28), Vector3.new(11, 0, 28), Vector3.new(28, 0, 28),
}
Pozemky.POCET = #body

function Pozemky.stred(domov: CFrame, ostrov: number): CFrame
	return domov * CFrame.new(0, 0, Config.OSTROVY[ostrov].vzdalenost)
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
