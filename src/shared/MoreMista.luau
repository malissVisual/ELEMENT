--!strict
-- Kde co stoji v mori (24. 12.). Polohy kulis (Systems/Kulisy) a vypocet, jestli je nekde volna voda:
-- klient podle nej vybira, kde vyskoci delfini a velryba (Controllers/MorskyZivot).
-- Ciste vypocty bez instanci, server i klient dostanou stejny vysledek.
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)
local Pozemky = require(script.Parent.Pozemky)
local Rozlozeni = require(script.Parent.Rozlozeni)
local Skalky = require(script.Parent.Skalky)

local MoreMista = {}

-- Kde kulisa lezi. mezi = mezi kterymi dvema ostrovy v kruhu (1 = mezi prvnim a druhym, muze byt
-- i necele cislo). kruh = 0: od je vzdalenost od stredu sveta (more mezi pristavem a ostrovy).
-- kruh = 1: od je vzdalenost za kruhem domovskych ostrovu (more mezi misty dalsich ostrovu).
export type Misto = { mezi: number, kruh: number, od: number }

MoreMista.MAJAKY = {
	{ mezi = 3, kruh = 0, od = 165 },
	{ mezi = 7, kruh = 0, od = 165 },
	{ mezi = 9, kruh = 0, od = 165 },
} :: { Misto }
MoreMista.LODE = {
	{ mezi = 1, kruh = 1, od = 111 },
	{ mezi = 5, kruh = 1, od = 111 },
} :: { Misto }
MoreMista.SKALY = {
	{ mezi = 1.05, kruh = 0, od = 190 },
	{ mezi = 1.95, kruh = 0, od = 178 },
	{ mezi = 4.1, kruh = 0, od = 196 },
	{ mezi = 4.9, kruh = 0, od = 182 },
	{ mezi = 6.05, kruh = 0, od = 174 },
	{ mezi = 8, kruh = 0, od = 192 },
	-- Za kruhem lezi od N2 ostrovy sikmo od rozcesti (Config.OSTROVY x, z): skaly stoji uprostred mezery
	-- mezi dvema hraci, aspon 25 studu od plazi (vypocet v deniku 20. 12.)
	{ mezi = 2, kruh = 1, od = 124 },
	{ mezi = 3, kruh = 1, od = 132 },
	{ mezi = 4, kruh = 1, od = 134 },
	{ mezi = 6, kruh = 1, od = 126 },
	{ mezi = 7.05, kruh = 1, od = 98 },
	{ mezi = 8, kruh = 1, od = 118 },
	{ mezi = 9, kruh = 1, od = 110 },
} :: { Misto }

-- Stred kulisy na hladine, predkem (-Z) ke stredu sveta
function MoreMista.poloha(m: Misto): CFrame
	local uhel = (m.mezi - 0.5) / Rozlozeni.POCET_OSTROVU * 2 * math.pi
	local r = m.kruh * Rozlozeni.POLOMER_KRUHU + m.od
	local hladina = Config.MORE.HLADINA
	return CFrame.lookAt(Vector3.new(math.cos(uhel) * r, hladina, math.sin(uhel) * r), Vector3.new(0, hladina, 0))
end

MoreMista.PRISTAV = 62 -- kruh kolem mola, kde neni volna voda
MoreMista.TRATE = 250 -- pri lovu vajec v nem stoji trate a pluje kapitan

type Kruh = { x: number, z: number, r: number }
local kruhy: { Kruh }? = nil

-- Vsechno pevne, co stoji v mori, jako kruhy
local function prekazky(): { Kruh }
	local hotove = kruhy
	if hotove then
		return hotove
	end
	local seznam: { Kruh } = {}
	local function pridat(bod: Vector3, r: number)
		table.insert(seznam, { x = bod.X, z = bod.Z, r = r })
	end
	for i = 1, Rozlozeni.POCET_OSTROVU do
		local domov = Rozlozeni.stredOstrova(i)
		pridat(domov.Position, Obrys.S_PLAZI + 2)
		pridat(domov * Vector3.new(0, 0, -96), 18) -- molo a clun
		for ostrov = 2, #Config.OSTROVY do
			local stred = Pozemky.stred(domov, ostrov)
			pridat(stred.Position, Obrys.DALSI + Obrys.PLAZ_DALSICH + 2)
			local r = Obrys.ZRICENINA
			pridat((stred * CFrame.Angles(0, math.rad(r.uhel[ostrov]), 0)) * Vector3.new(0, 0, r.dal), r.polomer + 2)
			pridat(stred * Vector3.new(0, 0, 84), 30) -- obri tresen a ledova hora (Shared.Dominanty)
			local dx, dz, _, daleko = Pozemky.smer(ostrov)
			local pul = (daleko - Obrys.DALSI) / 2
			pridat(domov * Vector3.new(dx * pul, 0, Pozemky.ROZCESTI + dz * pul), 34) -- most
		end
	end
	for _, m in Skalky.MISTA do
		pridat(Skalky.poloha(m).Position, 25)
	end
	for _, m in MoreMista.MAJAKY do
		pridat(MoreMista.poloha(m).Position, 20)
	end
	for _, m in MoreMista.LODE do
		pridat(MoreMista.poloha(m).Position, 20)
	end
	for _, m in MoreMista.SKALY do
		pridat(MoreMista.poloha(m).Position, 10)
	end
	kruhy = seznam
	return seznam
end

-- Je v miste x, z volna hluboka voda? okraj = kolik studu musi byt k nejblizsi veci,
-- pristav = polomer kolem stredu sveta, kam se nesmi (PRISTAV, pri lovu TRATE).
function MoreMista.volno(x: number, z: number, okraj: number, pristav: number): boolean
	local daleko = Rozlozeni.polovinaMore() - 60
	if math.abs(x) > daleko or math.abs(z) > daleko or x * x + z * z < (pristav + okraj) ^ 2 then
		return false
	end
	for _, k in prekazky() do
		local dx, dz, r = x - k.x, z - k.z, k.r + okraj
		if dx * dx + dz * dz < r * r then
			return false
		end
	end
	return true
end

return MoreMista
