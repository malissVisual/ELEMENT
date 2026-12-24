--!strict
-- Egg Hunt (zadani autora 24. 12.: parkour celoserverove, jednou za cas, vejce podle trate).
-- Rozvrh se pocita jen z casu, takze je na vsech serverech stejny a prechod na jiny server nic neprinese.
-- Kazdych 600 s jeden lov: 0-60 s se hraci schazi u zavrene brany, 60-300 s je otevreno, pak zavreno.
-- Kdo vybehl vcas, smi dobehnout do 60 s po zavreni. O startu, krocich a odmene rozhoduje server.
local RunService = game:GetService("RunService")

local Lov = {}
Lov.PERIOD = 600
Lov.OPEN = 60
Lov.CLOSE = 300
Lov.GRACE = 60

export type State = {
	index: number, -- poradi lovu od roku 1970, uklada se do profilu jako posledni vybrany
	id: string, -- trat tohoto lovu
	phase: string, -- "lobby" | "open" | "closed"
	left: number, -- sekund do otevreni (lobby, closed) nebo do zavreni (open)
	grace: boolean, -- zavreno, ale rozbehnute pokusy jeste plati
	next: string, -- trat, kterou ma hrac prave cekat (po zavreni uz ta pristi)
	nextIndex: number,
}

-- Vahy podle toho, co se behalo minule. Epicka trat nikdy dvakrat za sebou, dlouhodobe vychazi
-- 50 % Blackwake Run, 30 % Jelly Lagoon a 20 % Kraken Climb.
type Weight = { id: string, w: number }
local WEIGHTS: { Weight } = { { id = "blackwake", w = 0.4 }, { id = "lagoon", w = 0.4 }, { id = "kraken", w = 0.2 } }
local BLOCK = 144 -- lovu za den: vyber se odviji od zacatku dne, at ho jde spocitat odkudkoliv

local function roll(index: number): number
	local x = index % 2147483647
	for _ = 1, 3 do
		x = bit32.bxor(x, bit32.rshift(x, 13)) % 2147483647
		x = (x * 48271 + 11) % 2147483647
	end
	return x / 2147483647
end

local memory: { [number]: string } = {}
function Lov.pick(index: number): string
	local known = memory[index]
	if known then return known end
	local first = index - index % BLOCK
	-- Prvni lov dne je vzdy Blackwake Run, takze ani pres pulnoc nejde epicka trat dvakrat za sebou.
	local previous = "blackwake"
	memory[first] = previous
	for i = first + 1, first + BLOCK - 1 do
		local total = 0
		for _, option in WEIGHTS do
			if option.id ~= previous or previous == "blackwake" then total += option.w end
		end
		local at = roll(i) * total
		local chosen = "blackwake"
		for _, option in WEIGHTS do
			if option.id == previous and previous ~= "blackwake" then continue end
			chosen = option.id
			at -= option.w
			if at < 0 then break end
		end
		memory[i] = chosen
		previous = chosen
	end
	return memory[index]
end

function Lov.state(now: number): State
	local index = math.floor(now / Lov.PERIOD)
	local u = now - index * Lov.PERIOD
	local phase = if u < Lov.OPEN then "lobby" elseif u < Lov.CLOSE then "open" else "closed"
	local left = if phase == "lobby" then Lov.OPEN - u elseif phase == "open" then Lov.CLOSE - u else Lov.PERIOD + Lov.OPEN - u
	local grace = phase == "closed" and u < Lov.CLOSE + Lov.GRACE
	local id = Lov.pick(index)
	local nextIndex = if phase == "closed" then index + 1 else index
	local following = Lov.pick(nextIndex)
	if RunService:IsStudio() then
		-- Jen pro zkousky: workspace:SetAttribute("LovFaze", "open") a workspace:SetAttribute("LovTrat", "kraken")
		local force, track = workspace:GetAttribute("LovFaze"), workspace:GetAttribute("LovTrat")
		if track == "blackwake" or track == "lagoon" or track == "kraken" then
			id, following = track :: string, track :: string
		end
		if force == "lobby" or force == "open" or force == "closed" then
			phase, grace = force :: string, false
			nextIndex = if phase == "closed" then index + 1 else index
			local length = if phase == "lobby" then Lov.OPEN elseif phase == "open" then Lov.CLOSE - Lov.OPEN else Lov.PERIOD - Lov.CLOSE + Lov.OPEN
			left = length - now % length
		end
	end
	return { index = index, id = id, phase = phase, left = left, grace = grace, next = following, nextIndex = nextIndex }
end

-- 252 -> "4:12"
function Lov.clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end

-- Cas behu: 83.42 -> "1:23.4"
function Lov.time(seconds: number): string
	local tenths = math.max(0, math.floor(seconds * 10))
	return string.format("%d:%02d.%d", tenths // 600, tenths // 10 % 60, tenths % 10)
end

return Lov
