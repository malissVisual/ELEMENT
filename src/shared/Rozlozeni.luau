--!strict
-- Kde lezi ostrovy: v kruhu kolem stredu sveta.
-- Ciste vypocty z Configu (zadne instance), takze server i klient dostanou stejny vysledek.
local Config = require(script.Parent.Config)

local Rozlozeni = {}

-- Jeden ostrov pro kazdeho hrace a jeden navic: Roblox obcas na chvili pusti
-- na plny server o hrace vic (kdyz jiny hrac zrovna odchazi).
Rozlozeni.POCET_OSTROVU = Config.OSTROV.MAX_HRACU + 1

-- Vzdalenost stredu dvou sousednich ostrovu
local ROZESTUP = 2 * Config.OSTROV.POLOMER_PLAZE + Config.OSTROV.MEZERA

-- Polomer kruhu, na kterem lezi stredy ostrovu
local function vypocitatPolomer(pocet: number): number
	if pocet <= 1 then
		return Config.OSTROV.MIN_POLOMER_KRUHU
	end
	-- dva sousedni ostrovy na kruhu jsou od sebe 2 * R * sin(pi / pocet)
	local potreba = ROZESTUP / (2 * math.sin(math.pi / pocet))
	return math.max(Config.OSTROV.MIN_POLOMER_KRUHU, potreba)
end

Rozlozeni.POLOMER_KRUHU = vypocitatPolomer(Rozlozeni.POCET_OSTROVU)

-- Stred ostrova na urovni hladiny. Predek (LookVector) miri ke stredu sveta.
function Rozlozeni.stredOstrova(index: number): CFrame
	local uhel = (index - 1) / Rozlozeni.POCET_OSTROVU * 2 * math.pi
	local polomer = Rozlozeni.POLOMER_KRUHU
	local hladina = Config.MORE.HLADINA
	local pozice = Vector3.new(math.cos(uhel) * polomer, hladina, math.sin(uhel) * polomer)
	return CFrame.lookAt(pozice, Vector3.new(0, hladina, 0))
end

-- Cislo ostrova, na jehoz souostrovi bod lezi (0 = blizko stredu sveta, tam je pristav).
-- Dalsi ostrovy hrace pokracuji od domovskeho smerem od stredu, proto staci uhel.
function Rozlozeni.ostrovNa(bod: Vector3): number
	local vodorovne = Vector3.new(bod.X, 0, bod.Z)
	if vodorovne.Magnitude < Rozlozeni.POLOMER_KRUHU - Config.OSTROV.POLOMER_PLAZE - 20 then
		return 0
	end
	local uhel = math.atan2(bod.Z, bod.X)
	local index = math.round(uhel / (2 * math.pi) * Rozlozeni.POCET_OSTROVU) % Rozlozeni.POCET_OSTROVU
	return index + 1
end

-- Polovina strany ctverce more, ktery pokryje vsechny ostrovy i okraj za nimi
function Rozlozeni.polovinaMore(): number
	return Rozlozeni.POLOMER_KRUHU + Config.OSTROV.POLOMER_PLAZE + Config.MORE.OKRAJ
end

return Rozlozeni
