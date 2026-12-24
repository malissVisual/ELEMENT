--!strict
-- Hnizda s vejci na skalkach v mori (napad autora N7, 20. 12.: "plavu pro vajicko").
-- V kazde mezere mezi dvema sousednimi souostrovimi trci z vody dve skalky, kazda s hnizdem jednoho
-- zivlu. Hrac k ni doplave, vezme si vejce do naruce (stejne noseni jako u prvniho vejce,
-- Systems/Start) a donese ho do veze. Hnizdo se mu po case naplni znovu. Skalky jsou spolecne pro
-- oba sousedy, cekani ma kazdy hrac svoje a pocita se podle zivlu, ne podle skalky.
-- Ciste vypocty (zadne instance): server podle nich stavi a rozhoduje, klient ukazuje odpocet.
local Druhy = require(script.Parent.Druhy)
local Rozlozeni = require(script.Parent.Rozlozeni)
local Config = require(script.Parent.Config)

local Skalky = {}

Skalky.OBNOVA = 480 -- sekund, nez se hraci hnizdo daneho zivlu naplni znovu
Skalky.STESTI = 0.08 -- sance, ze v hnizde lezi vejce krizence s timto zivlem
Skalky.DOSAH = 18 -- studu od hnizda, odkud server vejce vyda (vyzva pousti ze 14)
Skalky.STITEK = "EggRock" -- CollectionService: model jedne skalky (atribut Zivel)
Skalky.SLOZKA = "EggRocks"

export type Misto = {
	id: number,
	zivel: Druhy.Element,
	mezi: number, -- mezi kterymi dvema ostrovy v kruhu (1 = mezi prvnim a druhym)
	od: number, -- o kolik dal od stredu sveta nez kruh domovskych ostrovu (zaporne = bliz k pristavu)
}

local ZAKLADNI: { [string]: string } = { Ohen = "ohnivy", Voda = "vodni", Zeme = "zemni", Vzduch = "vzdusny" }

-- Kazdy ostrov ma mezeru vlevo a vpravo. Liche mezery maji Ohen a Vodu, sude Zemi a Vzduch, takze
-- hrac najde vsechny ctyri zivly u svych dvou sousedu. Pri lichem poctu ostrovu by se vedle sebe
-- sesly dve liche mezery, proto ma ta posledni vsechny ctyri.
local mista: { Misto } = {}
local function pridat(zivel: Druhy.Element, mezi: number, od: number)
	table.insert(mista, { id = #mista + 1, zivel = zivel, mezi = mezi, od = od })
end
local pocet = Rozlozeni.POCET_OSTROVU
for mezera = 1, pocet do
	if mezera == pocet and pocet % 2 == 1 then
		pridat("Ohen", mezera, -66)
		pridat("Zeme", mezera, -22)
		pridat("Voda", mezera, 22)
		pridat("Vzduch", mezera, 66)
	elseif mezera % 2 == 1 then
		pridat("Ohen", mezera, -40)
		pridat("Voda", mezera, 40)
	else
		pridat("Zeme", mezera, -40)
		pridat("Vzduch", mezera, 40)
	end
end
Skalky.MISTA = mista

-- Stred skalky na hladine, predkem (-Z) ke stredu sveta
function Skalky.poloha(m: Misto): CFrame
	local uhel = (m.mezi - 0.5) / Rozlozeni.POCET_OSTROVU * 2 * math.pi
	local r = Rozlozeni.POLOMER_KRUHU + m.od
	local hladina = Config.MORE.HLADINA
	return CFrame.lookAt(Vector3.new(math.cos(uhel) * r, hladina, math.sin(uhel) * r), Vector3.new(0, hladina, 0))
end

-- Druh, ktery v hnizde zivlu lezi obvykle
function Skalky.zakladni(zivel: string): Druhy.Druh?
	local id = ZAKLADNI[zivel]
	return if id then Druhy.najit(id) else nil
end

-- Krizenci, kteri maji tento zivel (stastny nalez)
function Skalky.krizenci(zivel: string): { Druhy.Druh }
	local vysledek: { Druhy.Druh } = {}
	for _, id in Druhy.PORADI do
		local druh = Druhy.najit(id)
		if druh and #druh.elementy > 1 and table.find(druh.elementy, zivel :: any) then
			table.insert(vysledek, druh)
		end
	end
	return vysledek
end

-- Kolik sekund hraci zbyva do noveho vejce u kazdeho zivlu (0 = hnizdo je plne). kdy = profil
-- (zivel -> os.time, od kdy je hnizdo zase plne).
function Skalky.zbyva(kdy: { [string]: number }, ted: number): { [string]: number }
	local vysledek: { [string]: number } = {}
	for zivel in ZAKLADNI do
		vysledek[zivel] = math.max(0, (kdy[zivel] or 0) - ted)
	end
	return vysledek
end

-- "3:05" z poctu sekund
function Skalky.cas(sekund: number): string
	local s = math.max(0, math.ceil(sekund))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- Vypnute skalky: zadna mista, takze se nestavi, nehlidaji a nikdo na ne neposila
if not require(script.Parent.Config).PROTOTYP.SKALKY then
	Skalky.MISTA = {}
end

return Skalky
