--!strict
-- Jediny autor pokusu je server: kdy je lov otevreny, kdo na ktere plosine stoji a kdo dostane vejce.
-- Klient dostava pouze informace pro animaci a HUD. Rozvrh lovu je v Shared.Lov, trate v Shared.Blackwake.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Poklady = require(ReplicatedStorage.Shared.Poklady)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Track = require(script.Parent.Parent.BlackwakeTrack)
local Presun = require(script.Parent.Parent.Presun)
local Data = require(script.Parent.Data)
local Pisen = require(script.Parent.Pisen)
local Tvorove = require(script.Parent.Tvorove)
local Ukoly = require(script.Parent.Ukoly)
local Partak = require(script.Parent.Partak)

local Text = Texty.BLACKWAKE
local Parkour = {}
local event = Sit.zprava("Blackwake")
local horizontal = Vector3.new(1, 0, 1)

type Chase = {pos: Vector3, start: number, nextSync: number, caught: number?}
type Run = {
	course: Course.Course,
	hunt: number, -- poradi lovu, ke kteremu pokus patri
	character: Model,
	step: number,
	last: number,
	begun: number, -- spolecny cas, kdy hrac opustil startovni prkna
	previous: Vector3,
	chase: Chase?,
	claim: number?,
	finished: number?, -- cas behu, jakmile hrac dobehl k vejci
	full: boolean,
	counted: boolean?, -- dobeh uz se zapocetl (s plnymi hnizdy jde od vejce odejit a vratit se)
}
-- Paluba s ohnem: kdo na ni dosel, po smrti pokracuje odtud. Plati jen v tomtez lovu.
type Saved = {course: Course.Course, hunt: number, step: number, begun: number}
type Finisher = {id: number, name: string, time: number, crew: boolean} -- crew = posadka mu za tento lov nezaplatila uz jinde
local runs: {[Player]: Run} = {}

-- Nejkratsi mozny cas trati: vodorovna draha od startovnich prken k vejci (bez toho, co ujedou plosiny) rychlosti
-- behu a z toho 90 %, nejvys pul sekundy na plosinu. Vychazi 8,6 s Blackwake, 8,3 s Jelly Lagoon a 9 s Kraken.
-- Strop drzi limit pod zkouskou tools/blackwake-test, ktera postavu prenasi po 0,6 s (asi 9,6 s). Kdo je rychlejsi, nebezel.
local RUN_SPEED = 16
local fastest: {[string]: number} = {}
for _, c in Course.COURSES do
	local path = -c.pads[1].size.X / 2 - 3.4
	for i = 2, #c.pads do
		local a, b = c.pads[i - 1], c.pads[i]
		local ride = (if a.move then (a.move.by * horizontal).Magnitude else 0) + (if b.move then (b.move.by * horizontal).Magnitude else 0)
		path += math.max(0, ((b.top - a.top) * horizontal).Magnitude - ride)
	end
	fastest[c.id] = math.min(path / RUN_SPEED * 0.9, #c.pads * 0.5)
end
local saved: {[Player]: Saved} = {}
local retry: {[Player]: Course.Course} = {}
local finishers: {Finisher} = {}
local listed = 0 -- ke kteremu lovu patri `finishers`
local records: {[string]: Finisher} = {}
local harbor: Instance

local function clear(player: Player, reason: string?)
	if runs[player] then
		runs[player] = nil
		player:SetAttribute("OnCourse", nil)
		if player.Parent == Players then event:FireClient(player, reason or "reset") end
	end
end

local function feetY(h: Humanoid, root: BasePart): number
	return Course.feet(h, root).Y
end

local function wet(h: Humanoid, root: BasePart): boolean
	return h:GetState() == Enum.HumanoidStateType.Swimming or feetY(h, root) <= Course.SEA + 0.1
end

-- Plati jeste pokus? Rozbehnuty se smi dokoncit i kratce po zavreni brany.
local function valid(c: Course.Course, state: Lov.State): boolean
	return state.id == c.id and (state.phase == "open" or state.grace)
end

-- Nejde odplout behem honicky ani v tomtez snimku jako dopad do vody.
function Parkour.lovi(player: Player): boolean
	local run = runs[player]
	if not run then return false end
	if run.chase then return true end
	local h = run.character:FindFirstChildOfClass("Humanoid")
	local root = run.character:FindFirstChild("HumanoidRootPart")
	return h ~= nil and root ~= nil and root:IsA("BasePart") and wet(h, root)
end

local function dock(player: Player, character: Model, root: BasePart, c: Course.Course)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	Presun.na(character, Course.arrival(player:GetAttribute("Ostrov") or 1, c))
end

local function pursue(player: Player, run: Run, chase: Chase, h: Humanoid, root: BasePart, now: number, dt: number)
	if chase.caught then
		if now - chase.caught >= Course.GRAB_TIME then
			retry[player] = run.course
			root.Anchored = false
			h.Health = 0
			event:FireClient(player, "dead")
			clear(player)
		end
		return
	end

	local age = now - chase.start
	local target = root.Position
	local delta = (target - chase.pos) * horizontal
	local distance = delta.Magnitude
	if distance <= 3.8 and age >= Course.LUNGE_TIME then
		-- Kapitan zvedne hrace nad vodu. Teprve po kratkem zaberu ho zabije.
		chase.caught = now
		local facing = if distance > 0.01 then -delta.Unit else Vector3.zAxis
		local grip = Vector3.new(target.X, math.max(Course.SEA + 4, target.Y + 1), target.Z)
		root.Anchored = true
		root.CFrame = CFrame.lookAt(grip, grip + facing)
		event:FireClient(player, "grab", chase.pos)
		return
	end
	if age >= Course.LUNGE_TIME and distance > 0 then
		local speed = math.min(32, 8 + (age - Course.LUNGE_TIME) * 11)
		chase.pos += delta.Unit * math.min(speed * dt, distance)
	end
	-- Jen pronasledovany hrac potrebuje aktualizace. Mezisnimky dopocita klient.
	if now >= chase.nextSync then
		chase.nextSync = now + 0.08
		event:FireClient(player, "pursue", chase.pos)
	end
end

-- Poradi lovu na tabuli a rekord serveru u brany. Popisky pise server, vidi je i ten, kdo prijde pozdeji.
local function showList()
	local list = harbor:FindFirstChild("HuntBoard") and (harbor :: any).HuntBoard.Panel.Gui.List
	if not list then return end
	for i = 1, 5 do
		local f = finishers[i]
		local row = list:FindFirstChild("Place" .. i) :: TextLabel
		-- Prvni volny radek pod jmeny vysvetluje spolecnou odmenu
		row.Text = if f then `{i}. {f.name}  {Lov.time(f.time)}` elseif i == 1 then Text.nobody elseif i == math.max(2, #finishers + 1) then Texty.POSADKA.tabule else ""
	end
end

-- Dalsi clen posadky. `finishers` ma kazdeho hrace v jednom lovu jen jednou, takze se odmena neopakuje
-- ani po dalsim behu, ani po odchodu a navratu. Kdo uz odesel, nedostane nic. Lov bezi na vsech serverech
-- zaroven: komu posadka zaplatila jinde (data.lovParta), ten tu sam nic nedostane ani neprida ostatnim.
local function crew(newcomer: Player, hunt: number)
	local count = #finishers
	if count < 2 then return end
	local member: {[number]: boolean} = {}
	for _, f in finishers do member[f.id] = f.crew end
	for _, player in Players:GetPlayers() do
		local data = if member[player.UserId] then Data.data(player) else nil
		local mates = if player == newcomer then math.min(count - 1, Lov.CREW_MATES) elseif count - 1 <= Lov.CREW_MATES then 1 else 0
		local message: {[string]: any} = {kdo = newcomer.DisplayName, clenu = count}
		if data and mates > 0 then
			local each = math.clamp(math.floor(Poklady.prijem(data.tvorove) * Lov.CREW_MINUTES / 10) * 10, Lov.CREW_MIN, Lov.CREW_MAX)
			message.zlato = each * mates
			Data.pridatZlato(player, each * mates)
			if count == Lov.CREW_GEM or (player == newcomer and count > Lov.CREW_GEM) then
				message.gemy = 1
				Data.pridatGemy(player, 1)
			end
			data.lovParta = hunt
			Data.zmeneno(player)
			Tvorove.obnovit(player)
		end
		Sit.zprava("Posadka"):FireClient(player, message)
	end
end

local function finish(player: Player, run: Run, time: number)
	if listed ~= run.hunt then
		listed = run.hunt
		table.clear(finishers)
	end
	local name = player.DisplayName
	if #finishers == 0 then
		event:FireAllClients("first", {name = name, id = run.course.id, time = time})
	end
	local mine: Finisher? = nil
	for _, f in finishers do
		if f.id == player.UserId then mine = f end
	end
	if not mine then
		if RunService:IsStudio() and typeof(workspace:GetAttribute("LovParta")) == "number" then
			-- Jen pro zkousky s jednim hracem: workspace:SetAttribute("LovParta", 2) = tolik kamaradu uz dobehlo
			for i = #finishers + 1, math.min(workspace:GetAttribute("LovParta") :: number, 7) do
				table.insert(finishers, {id = -i, name = "Mate " .. i, time = 60 + i, crew = false})
			end
		end
		local data = Data.data(player)
		local fresh = data ~= nil and (data.lovParta or 0) < run.hunt
		table.insert(finishers, {id = player.UserId, name = name, time = time, crew = fresh})
		if fresh then crew(player, run.hunt) end
	elseif time < mine.time then
		mine.time = time
	end
	table.sort(finishers, function(a, b) return a.time < b.time end)
	showList()
	local best = records[run.course.id]
	if not best or time < best.time then
		records[run.course.id] = {id = player.UserId, name = name, time = time}
		local track = harbor:FindFirstChild("Track_" .. run.course.id)
		local sign = track and track:FindFirstChild("GateSign", true)
		local label = sign and sign:FindFirstChild("Record", true)
		if label and label:IsA("TextLabel") then label.Text = Text.record(name, Lov.time(time)) end
	end
end

local function claim(player: Player, run: Run, root: BasePart, now: number)
	local data = Data.data(player)
	if not data then return end
	if not run.claim then
		if not run.finished then
			local time = workspace:GetServerTimeNow() - run.begun
			if time < fastest[run.course.id] then
				-- Nemozne rychly beh (teleport po plosinach): bez vejce, zapisu na tabuli i odmen zpatky na molo
				clear(player)
				saved[player] = nil
				dock(player, run.character, root, run.course)
				return
			end
			run.finished = time
		end
		run.claim = now
		event:FireClient(player, "hold")
		return
	end
	if now - run.claim < 0.65 then return end
	local time = run.finished or 0
	if not run.counted then
		run.counted = true
		finish(player, run, time)
		Ukoly.pripsat(player, "hunt")
		Partak.xp(player, Partak.XP.lov, "lov")
	end
	if data.lov >= run.hunt then
		-- Vejce z tohoto lovu uz ma (i kdyz mezitim zmenil server). Behal jen o cas.
		clear(player)
		saved[player] = nil
		dock(player, run.character, root, run.course)
		event:FireClient(player, "again", time, run.course.id)
		return
	end
	local reward = assert(Druhy.najit(run.course.egg))
	if not Tvorove.datVejce(player, data, reward, true) then
		if not data.startHotov or data.nese ~= "" then
			if not run.full then event:FireClient(player, "full") end
			run.full = true
			return
		end
		-- Plna hnizda: vejce do naruce jako po strazci (Systems/Souboje). Do veze ho polozi Systems/Start, az bude misto.
		data.nese = reward.id
		Sit.zprava("Posadka"):FireClient(player, {vejce = reward.id})
	end
	data.lov = run.hunt
	-- Po cele dobe u vejce stala ziva postava na cilove plosine.
	-- Vyhra uz neni rozbehnuty pokus. Nikdy neprepiseme stare vejce v hnizde ani v naruci.
	clear(player)
	saved[player] = nil
	dock(player, run.character, root, run.course)
	if data.nese == "" and not data.startHotov then
		-- Stejne pravidlo jako pri nacteni profilu s prvnim vejcem v hnizde.
		data.startHotov = true
	end
	Data.zmeneno(player)
	local sail = Pisen.odemknout(player, data)
	event:FireClient(player, "win", {sail = sail, time = time}, run.course.id)
	Tvorove.obnovit(player)
end

-- Stoji hrac na plosine? Pohyblive a mizejici plosiny vidi server jen v klidove poloze, proto se jejich
-- misto pocita z casu a zkousi se i kratce zpet (poloha postavy prichazi od klienta se zpozdenim).
local function standing(p: Course.Pad, h: Humanoid, feet: Vector3, now: number): boolean
	local loose = p.move ~= nil or p.blink ~= nil or p.bounce ~= nil
	if not loose then
		if h.FloorMaterial == Enum.Material.Air then return false end
		local ok, height = Course.over(p, now, feet, 1.1)
		return ok and height > -1 and height < 0.9
	end
	-- Z meduzy hrac hned zase vyleti: server casto uvidi az postavu nad ni
	local top = if p.bounce then 6 else 1.4
	for i = 0, 3 do
		local t = now - i * 0.12
		if Course.solid(p, t) > 0 then
			local ok, height = Course.over(p, t, feet, 1.3)
			if ok and height > -1.3 and height < top then return true end
		end
	end
	return false
end

local function begin(player: Player, c: Course.Course, character: Model, p: Vector3, hunt: number, step: number, begun: number)
	runs[player] = {course = c, hunt = hunt, character = character, step = step, last = os.clock(), begun = begun, previous = p, full = false}
	player:SetAttribute("OnCourse", true)
	event:FireClient(player, "step", step, c.id, begun)
end

local function tickPlayer(player: Player, now: number, shared: number, state: Lov.State, dt: number)
	local character = player.Character
	local run = runs[player]
	local h = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not h or h.Health <= 0 or not root or not root:IsA("BasePart") or (run and run.character ~= character) then
		clear(player)
		return
	end

	local p = root.Position
	if not run then
		-- Start jen na prknech prave otevrene trate
		if state.phase ~= "open" then return end
		local c = Course.find(state.id)
		if not c or ((p - c.pads[1].top) * horizontal).Magnitude > 9 then return end
		if wet(h, root) or not standing(c.pads[1], h, Course.feet(h, root), shared) then return end
		saved[player] = nil
		begin(player, c, character, p, state.index, 1, shared)
		return
	end

	local c = run.course
	if run.chase then
		pursue(player, run, run.chase, h, root, now, dt)
		return
	end
	-- Cas lovu vyprsel: hrac nezustane viset nad vodou, vrati se na molo.
	if not valid(c, state) then
		clear(player, "over")
		saved[player] = nil
		dock(player, character, root, c)
		return
	end
	-- Teleport domu nebo navrat po prknech ukonci pokus. Volne plavani mimo trat je bezpecne.
	local pier = ((p - Molo.STRED.Position) * horizontal).Magnitude
	if (p - run.previous).Magnitude > 18 + dt * 32 or pier < Course.DECK
		or p.X < c.low.X or p.X > c.high.X or p.Z < c.low.Z or p.Z > c.high.Z or p.Y > c.high.Y then
		clear(player)
		saved[player] = nil
		return
	end
	run.previous = p
	if wet(h, root) then
		local start = c.watch(p)
		run.chase = {pos = start, start = now, nextSync = now + Course.LUNGE_TIME}
		run.claim = nil
		event:FireClient(player, "chase", start)
		return
	end

	local feet = Course.feet(h, root)
	local pads = c.pads
	local at: number? = nil
	if run.step < #pads and now - run.last >= 0.23 and standing(pads[run.step + 1], h, feet, shared) then
		at = run.step + 1
	elseif run.step + 1 < #pads and now - run.last >= 0.4 and standing(pads[run.step + 2], h, feet, shared) then
		-- Pri skoku pres jednu plosinu nebo kdyz se jeji dotek na serveru ztratil
		at = run.step + 2
	end
	if at then
		run.step = at
		run.last = now
		event:FireClient(player, "step", at, c.id, run.begun)
		if c.check and at >= c.check and not saved[player] then
			saved[player] = {course = c, hunt = run.hunt, step = c.check, begun = run.begun}
			event:FireClient(player, "check")
		end
	elseif standing(pads[1], h, feet, shared) then
		run.begun = shared -- cas bezi od posledniho kroku na startovnich prknech
		if run.step > 1 then
			run.step = 1
			run.last = now
			saved[player] = nil
			run.finished = nil
			run.full = false
		end
		if now - run.last > 0.5 or run.last == now then
			run.last = now
			event:FireClient(player, "step", 1, c.id, shared)
		end
	end
	if run.step == #pads and standing(pads[#pads], h, feet, shared) and ((p - c.prize) * horizontal).Magnitude <= 3.4 then
		claim(player, run, root, now)
	elseif run.claim then
		run.claim = nil
		run.full = false
		event:FireClient(player, "step", run.step, c.id, run.begun)
	end
end

local function bind(player: Player)
	player.CharacterRemoving:Connect(function(character)
		local run = runs[player]
		if run and run.character == character then clear(player) end
	end)
	player.CharacterAdded:Connect(function(character)
		local c = retry[player]
		if not c then return end
		retry[player] = nil
		local root = character:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.25)
		if not root or not root:IsA("BasePart") or player.Character ~= character or not character.Parent then return end
		local back = saved[player]
		local state = Lov.state(workspace:GetServerTimeNow())
		if back and back.course == c and valid(c, state) then
			root.AssemblyLinearVelocity = Vector3.zero
			local place = Course.checkpoint(c, player:GetAttribute("Ostrov") or 1)
			character:PivotTo(place)
			begin(player, c, character, place.Position, back.hunt, back.step, back.begun)
		else
			saved[player] = nil
			dock(player, character, root, c)
		end
	end)
end

-- Plosiny nesou jen, dokud jsou venku. Pohyb nahoru a dolu kresli klient podle stejneho casu (Lov.lift).
-- Vraci, jestli pred touto zmenou nejaka plosina nesla.
local function tide(pads: {[string]: {Part}}, show: Lov.Show): boolean
	local any = false
	for id, list in pads do
		for i, pad in list do
			local before = pad.CanCollide
			local out = not Lov.PIRATE or (show.id == id and Lov.lift(show.u, i, #list) >= 1)
			any = any or before
			if before ~= out then pad.CanCollide = out end
		end
	end
	return any
end

-- Trat se potapi: kdo na ni stoji bez pokusu, vrati se na molo. Rozbehnute pokusy konci v tickPlayer.
local function evacuate(c: Course.Course, now: number)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if runs[player] or not character or not h or h.Health <= 0 or not root or not root:IsA("BasePart") then continue end
		if ((root.Position - Molo.STRED.Position) * horizontal).Magnitude < Molo.POLOMER then continue end
		local feet = Course.feet(h, root)
		for _, pad in c.pads do
			local ok, height = Course.over(pad, now, feet, 1.5)
			if ok and height > -1.5 and height < 7 then
				dock(player, character, root, c)
				break
			end
		end
	end
end

function Parkour.start()
	harbor = workspace:WaitForChild("Harbor")
	local pads = Track.build(harbor)
	local shown = "" -- trat, ktera byla venku naposledy
	Players.PlayerAdded:Connect(bind)
	for _, player in Players:GetPlayers() do bind(player) end
	Players.PlayerRemoving:Connect(function(player)
		retry[player] = nil
		runs[player] = nil
		saved[player] = nil
	end)
	RunService.Heartbeat:Connect(function(dt)
		local now, shared = os.clock(), workspace:GetServerTimeNow()
		local state = Lov.state(shared)
		-- Nova brana, nova tabule. Vysledky minuleho lovu zustavaji viset az do dalsiho lobby.
		if state.phase ~= "closed" and listed ~= state.index then
			listed = state.index
			table.clear(finishers)
			showList()
		end
		local show = Lov.show(shared)
		local wasOut = tide(pads, show)
		local old = Course.find(shown)
		if wasOut and old and Lov.PIRATE and (show.u >= Lov.END or show.id ~= shown) then evacuate(old, shared) end
		shown = show.id
		for _, player in Players:GetPlayers() do tickPlayer(player, now, shared, state, dt) end
	end)
end

return Parkour
