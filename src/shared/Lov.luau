--!strict
-- Egg Hunt (zadani autora 24. 12.: parkour celoserverove, jednou za cas, vejce podle trate).
-- Rozvrh se pocita jen z casu, takze je na vsech serverech stejny a prechod na jiny server nic neprinese.
-- Kazdych 600 s jeden lov: 0-60 s se hraci schazi u zavrene brany, 60-300 s je otevreno, pak zavreno.
-- Kdo vybehl vcas, smi dobehnout do 60 s po zavreni. O startu, krocich a odmene rozhoduje server.
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)

local Lov = {}
Lov.PERIOD = 600
Lov.OPEN = 60
Lov.CLOSE = 300
Lov.GRACE = 60

-- Prijezd kapitana (autor 24. 12.: pirat jednou za cas priplave a rozprostre parkour pres more).
-- Vsechno jsou sekundy od zacatku lovu, takze i kdo prijde pozdeji, vidi more ve spravnem stavu.
Lov.PIRATE = Config.PROTOTYP.PIRAT
Lov.SAIL = 9 -- lod dopluje k pristavu, kapitan se smeje
Lov.SLAM = 12 -- dupne a trat se zacne rozvinovat od mola ven
Lov.FIRST = 12.6 -- vyjede prvni plosina
Lov.STEP = 0.36 -- rozestup dalsich
Lov.RISE = 0.8 -- jak dlouho jedna plosina vyjizdi
Lov.READY = 20.5 -- trat o 18 plosinach je cela venku (12,6 + 17 * 0,36 + 0,8 = 19,5)
Lov.END = Lov.CLOSE + Lov.GRACE -- posledni pokus skoncil, plosiny se od konce potapeji
Lov.SINK_STEP = 0.3
Lov.SINK = 0.7
Lov.AWAY = 366.5 -- more je prazdne (360 + 17 * 0,3 + 0,7 = 365,8) a lod odplouva
Lov.GONE = 376

-- Posadka: vsichni, kdo dobehnou tentyz lov na tomtez serveru. Za kazdeho dalsiho dostanou zlato vsichni,
-- kdo uz v cili byli, a novacek za kazdeho z nich taky. Vyplati se tedy volat kamarady a pockat na ne.
Lov.CREW_MINUTES = 3 -- zlato za jednoho clena = tolik minut vydelku hrace
Lov.CREW_MIN, Lov.CREW_MAX = 60, 3000
Lov.CREW_MATES = 5 -- nejvys za tolik clenu
Lov.CREW_GEM = 3 -- s tolika cleny dostane kazdy z posadky jeden gem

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

-- Ktery lov prave plati a kdy zacal
local function moment(now: number): (number, number)
	if RunService:IsStudio() then
		-- Jen pro zkousky: workspace.LovPrijezd = cas, od ktereho se prehraje cely lov znovu
		local from = workspace:GetAttribute("LovPrijezd")
		if typeof(from) == "number" and now >= from and now < from + Lov.PERIOD then
			return math.floor(from / Lov.PERIOD), from
		end
	end
	local index = math.floor(now / Lov.PERIOD)
	return index, index * Lov.PERIOD
end

local function forcedTrack(): string?
	local track = if RunService:IsStudio() then workspace:GetAttribute("LovTrat") else nil
	return if track == "blackwake" or track == "lagoon" or track == "kraken" then track :: string else nil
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
	local index, start = moment(now)
	local u = now - start
	local phase = if u < Lov.OPEN then "lobby" elseif u < Lov.CLOSE then "open" else "closed"
	local left = if phase == "lobby" then Lov.OPEN - u elseif phase == "open" then Lov.CLOSE - u else Lov.PERIOD + Lov.OPEN - u
	local grace = phase == "closed" and u < Lov.CLOSE + Lov.GRACE
	local id = Lov.pick(index)
	local nextIndex = if phase == "closed" then index + 1 else index
	local following = Lov.pick(nextIndex)
	if RunService:IsStudio() then
		-- Jen pro zkousky: workspace:SetAttribute("LovFaze", "open") a workspace:SetAttribute("LovTrat", "kraken")
		local force, track = workspace:GetAttribute("LovFaze"), forcedTrack()
		if track then
			id, following = track, track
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

export type Show = {
	id: string, -- trat, ktera je venku, vyjizdi nebo se potapi
	start: number, -- zacatek lovu, podle nej se pozna, ze scenu uz hrac videl
	u: number, -- sekund od zacatku lovu
}

-- Co je prave na mori. S vynucenou fazi (LovFaze) je trat hned cela venku nebo hned pryc.
function Lov.show(now: number): Show
	local index, start = moment(now)
	local id, u = Lov.pick(index), now - start
	if RunService:IsStudio() then
		id = forcedTrack() or id
		local force = workspace:GetAttribute("LovFaze")
		if force == "lobby" or force == "open" then
			u = Lov.READY + 1
		elseif force == "closed" then
			u = Lov.GONE + 1
		end
	end
	return { id = id, start = start, u = u }
end

-- Jak je i-ta z n plosin venku: 0 = pod vodou, 1 = na svem miste a pevna.
-- slow = kolikrat pomaleji jede (velke dekorace jako vrak a chapadla).
function Lov.lift(u: number, i: number, n: number, slow: number?): number
	local k = slow or 1
	local up = math.clamp((u - Lov.FIRST - (i - 1) * Lov.STEP) / (Lov.RISE * k), 0, 1)
	local down = math.clamp((u - Lov.END - (n - i) * Lov.SINK_STEP) / (Lov.SINK * k), 0, 1)
	return math.min(up, 1 - down)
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
