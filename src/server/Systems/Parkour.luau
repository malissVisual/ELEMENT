--!strict
-- Jediny autor pokusu je server. Klient dostava pouze informace pro animaci a HUD.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Track = require(script.Parent.Parent.BlackwakeTrack)
local Data = require(script.Parent.Data)
local Pisen = require(script.Parent.Pisen)
local Tvorove = require(script.Parent.Tvorove)

local Parkour = {}
local event = Sit.zprava("Blackwake")
local reward = assert(Druhy.najit(Course.EGG))
local horizontal = Vector3.new(1, 0, 1)
local pads: {Part} = {}
local surface = RaycastParams.new()
surface.FilterType = Enum.RaycastFilterType.Include
surface.IgnoreWater = true

type Chase = {pos: Vector3, start: number, nextSync: number, caught: number?}
type Run = {
	character: Model,
	step: number,
	last: number,
	previous: Vector3,
	chase: Chase?,
	claim: number?,
	full: boolean,
}
local runs: {[Player]: Run} = {}
local retry: {[Player]: boolean} = {}

local function clear(player: Player)
	if runs[player] then
		runs[player] = nil
		player:SetAttribute("OnCourse", nil)
		if player.Parent == Players then event:FireClient(player, "reset") end
	end
end

local function feetY(h: Humanoid, root: BasePart): number
	local leg = if h.RigType == Enum.HumanoidRigType.R6 then 2 else 0
	return root.Position.Y - root.Size.Y / 2 - h.HipHeight - leg
end

local function wet(h: Humanoid, root: BasePart): boolean
	return h:GetState() == Enum.HumanoidStateType.Swimming or feetY(h, root) <= Course.SEA + 0.1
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

local function dock(player: Player, character: Model, root: BasePart)
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	character:PivotTo(Course.arrival(player:GetAttribute("Ostrov") or 1))
end

local function pursue(player: Player, run: Run, chase: Chase, h: Humanoid, root: BasePart, now: number, dt: number)
	if chase.caught then
		if now - chase.caught >= Course.GRAB_TIME then
			retry[player] = true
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

local function claim(player: Player, run: Run, root: BasePart, now: number)
	local data = Data.data(player)
	if not data then return end
	if not run.claim then
		run.claim = now
		event:FireClient(player, "hold")
		return
	end
	if now - run.claim < 0.65 then return end
	if not Tvorove.datVejce(player, data, reward, true) then
		if not run.full then event:FireClient(player, "full") end
		run.full = true
		return
	end
	-- Po cele dobe u vejce stala ziva postava na cilove plosine.
	-- Vyhra uz neni rozbehnuty pokus. Nikdy nemazeme stare vejce ani data.nese.
	clear(player)
	dock(player, run.character, root)
	if data.nese == "" and not data.startHotov then
		-- Stejne pravidlo jako pri nacteni profilu s prvnim vejcem v hnizde.
		data.startHotov = true
	end
	Data.zmeneno(player)
	local sail = Pisen.odemknout(player, data)
	event:FireClient(player, "win", sail)
	Tvorove.obnovit(player)
end

local function landing(h: Humanoid, root: BasePart): number?
	-- Paprsek zasahuje jen skutecne plochy, ne papouska, cedule, vejce nebo jine hrace.
	if h.FloorMaterial == Enum.Material.Air then return nil end
	local p = root.Position
	local hit = workspace:Raycast(p, Vector3.new(0, feetY(h, root) - p.Y - 0.65, 0), surface)
	if not hit then return nil end
	return hit.Instance:GetAttribute("Step")
end

local function tickPlayer(player: Player, now: number, dt: number)
	local c = player.Character
	local run = runs[player]
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not c or not h or h.Health <= 0 or not root or not root:IsA("BasePart") or (run and run.character ~= c) then
		clear(player)
		return
	end

	local p = root.Position
	if not run then
		if math.abs(p.X - Course.PADS[1].top.X) > 6 or math.abs(p.Z) > 5.5 then return end
		if wet(h, root) or landing(h, root) ~= 1 then return end
		runs[player] = {character = c, step = 1, last = now, previous = p, full = false}
		player:SetAttribute("OnCourse", true)
		event:FireClient(player, "step", 1)
		return
	end

	if run.chase then
		pursue(player, run, run.chase, h, root, now, dt)
		return
	end
	-- Teleport domu nebo navrat po prknech ukonci pokus. Volne plavani mimo trat je bezpecne.
	if (p - run.previous).Magnitude > 18 + dt * 32 or p.X < 27 or p.X > Course.FINISH.X + 24 or math.abs(p.Z) > 30 then
		clear(player)
		return
	end
	run.previous = p
	if wet(h, root) then
		local start = Course.watch(p)
		run.chase = {pos = start, start = now, nextSync = now + Course.LUNGE_TIME}
		run.claim = nil
		event:FireClient(player, "chase", start)
		return
	end

	local at = landing(h, root)
	if at == run.step + 1 and now - run.last >= 0.23 then
		run.step = at
		run.last = now
		event:FireClient(player, "step", at)
	elseif at == 1 and run.step > 1 then
		run.step = 1
		run.last = now
		event:FireClient(player, "step", 1)
	end
	if at == #pads and run.step == #pads and ((p - Course.PRIZE) * horizontal).Magnitude <= 3.4 then
		claim(player, run, root, now)
	elseif run.claim then
		run.claim = nil
		run.full = false
		event:FireClient(player, "step", run.step)
	end
end

local function bind(player: Player)
	player.CharacterRemoving:Connect(function(character)
		local run = runs[player]
		if run and run.character == character then clear(player) end
	end)
	player.CharacterAdded:Connect(function(character)
		if not retry[player] then return end
		retry[player] = nil
		local root = character:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.25)
		if root and root:IsA("BasePart") and player.Character == character and character.Parent then
			dock(player, character, root)
		end
	end)
end

function Parkour.start()
	pads = Track.build(workspace:WaitForChild("Harbor"), reward)
	surface.FilterDescendantsInstances = pads
	Players.PlayerAdded:Connect(bind)
	for _, player in Players:GetPlayers() do bind(player) end
	Players.PlayerRemoving:Connect(function(player)
		retry[player] = nil
		runs[player] = nil
	end)
	RunService.Heartbeat:Connect(function(dt)
		local now = os.clock()
		for _, player in Players:GetPlayers() do tickPlayer(player, now, dt) end
	end)
end

return Parkour
