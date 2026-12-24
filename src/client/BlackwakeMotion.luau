--!strict
-- Pohyb trati u tohoto hrace: plosiny, brany, chapadla, vejce a paprsek. Poloha vychazi ze spolecneho casu,
-- takze ji vsichni vidi stejne a server ji umi spocitat (Blackwake.place). Odraz, delo, drolici se prkna
-- a uder chapadla plati jen pro vlastni postavu, kterou fyzikalne ridi jeji klient. Postup a odmenu soudi server.
-- Trat, ktera zrovna neni na mori, lezi v lokalni slozce mimo workspace: nekresli se, nesviti a nic nestoji.
-- Pri prijezdu kapitana plosiny jedna po druhe vyjedou z vody a po lovu zase klesnou (casy v Shared.Lov).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Sceny = require(script.Parent.Sceny)
local UtokEfekt = require(script.Parent.UtokEfekt)

local Motion = {}
local player = Players.LocalPlayer
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local NEAR = 110 -- studu od trati, odkud se jeji pohyb pocita
local GATE_DROP = 10.5
local FAR_AWAY = 1e9

-- Skupina dilu, ktera se hybe jako celek vuci sve klidove poloze
type Group = { parts: { BasePart }, offsets: { CFrame }, alpha: { number }, rest: CFrame, frames: { CFrame }, seen: number }
type Item = { pad: Course.Pad, part: BasePart, group: Group, broken: number?, step: Riser }
-- Kus trati, ktery vyjizdi z vody najednou. y = o kolik je prave pod svym mistem.
type Riser = { roots: { Instance }, group: Group, depth: number, lift: number, y: number }
type Track = {
	course: Course.Course,
	model: Instance,
	color: Color3, -- barva vzacnosti vejce
	steps: { Riser }, extras: Riser?,
	items: { Item },
	gate: Group, wall: BasePart, gateDown: number,
	egg: Group, show: Group, beam: BasePart, beamOn: boolean,
	sweep: Group?,
}
export type Hooks = { sound: (file: string, rate: number, volume: number) -> () }

-- skip = casti, ktere maji vlastni skupinu (brana, vejce) nebo se nehybou (paprsek)
local function group(root: Instance, rest: CFrame, skip: { Instance }?): Group
	local g: Group = { parts = {}, offsets = {}, alpha = {}, rest = rest, frames = {}, seen = 1 }
	local function add(d: Instance)
		if skip and table.find(skip, d) then return end
		if d:IsA("BasePart") then
			table.insert(g.parts, d)
			table.insert(g.offsets, rest:ToObjectSpace(d.CFrame))
			table.insert(g.alpha, d.Transparency)
		end
		for _, child in d:GetChildren() do add(child) end
	end
	add(root)
	return g
end

local function riser(roots: { Instance }, g: Group): Riser
	-- Tak hluboko, aby se pod hladinu schoval i nejvyssi dil
	local top = Course.SEA
	for _, p in g.parts do
		local c, s = p.CFrame, p.Size / 2
		top = math.max(top, p.Position.Y + math.abs(c.RightVector.Y) * s.X + math.abs(c.UpVector.Y) * s.Y + math.abs(c.LookVector.Y) * s.Z)
	end
	return { roots = roots, group = g, depth = top - Course.SEA + 1, lift = 1, y = 0 }
end

local function place(g: Group, at: CFrame)
	for i, offset in g.offsets do g.frames[i] = at * offset end
	workspace:BulkMoveTo(g.parts, g.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- 1 = jak byly postavene, 0 = neviditelne
local function fade(g: Group, amount: number)
	if math.abs(g.seen - amount) < 0.03 and amount > 0 and amount < 1 or g.seen == amount then return end
	g.seen = amount
	for i, p in g.parts do p.Transparency = 1 - (1 - g.alpha[i]) * amount end
end

function Motion.start(harbor: Instance, hooks: Hooks)
	local tracks: { Track } = {}
	for _, c in Course.COURSES do
		local model = harbor:WaitForChild("Track_" .. c.id)
		local items: { Item } = {}
		local first, last = model:WaitForChild("Step_1"), model:WaitForChild("Step_" .. #c.pads)
		local gate = first:WaitForChild("Gate")
		local egg, show = last:WaitForChild("PrizeEgg") :: Model, first:WaitForChild("ShowEgg") :: Model
		local beam = last:WaitForChild("PrizeBeam") :: BasePart
		local own: { Instance } = { gate, egg, show, beam }
		local steps: { Riser } = {}
		for i, pad in c.pads do
			local step = model:WaitForChild("Step_" .. i)
			local part = step:WaitForChild("Jump" .. i) :: BasePart
			local whole = riser({ step }, group(step, cf(pad.top) * rot(0, pad.angle, 0), own))
			steps[i] = whole
			if pad.move or pad.blink or pad.crumble or pad.bounce or pad.launch then
				table.insert(items, { pad = pad, part = part, group = whole.group, step = whole })
			end
		end
		-- Chapadla a vrak nepatri k zadne plosine, vyjedou najednou v pulce trati
		local loose: { Instance } = {}
		local extras: Group = { parts = {}, offsets = {}, alpha = {}, rest = CFrame.identity, frames = {}, seen = 1 }
		for _, child in model:GetChildren() do
			if string.sub(child.Name, 1, 5) == "Step_" then continue end
			table.insert(loose, child)
			local g = group(child, CFrame.identity)
			table.move(g.parts, 1, #g.parts, #extras.parts + 1, extras.parts)
			table.move(g.offsets, 1, #g.offsets, #extras.offsets + 1, extras.offsets)
			table.move(g.alpha, 1, #g.alpha, #extras.alpha + 1, extras.alpha)
		end
		local sweep = c.sweep
		table.insert(tracks, {
			course = c, items = items, model = model, steps = steps,
			color = Krizeni.popis(c.egg).barva,
			extras = if #loose > 0 then riser(loose, extras) else nil,
			gate = group(gate, CFrame.identity), wall = gate:WaitForChild("Wall") :: BasePart, gateDown = -1,
			egg = group(egg, cf(egg:GetBoundingBox().Position)), show = group(show, cf(show:GetBoundingBox().Position)),
			beam = beam, beamOn = false,
			sweep = if sweep then group(model:WaitForChild("Sweep"), cf(sweep.center)) else nil,
		})
	end

	local store = Instance.new("Folder")
	store.Name = "SunkenCourses"
	store.Parent = ReplicatedStorage

	local function shine(track: Track, on: boolean)
		if track.beamOn == on then return end
		track.beamOn = on
		track.beam.Transparency = if on then 0.55 else 1
	end

	-- Posune kus trati podle toho, jak je venku. Vraci true, kdyz se neco zmenilo.
	local function raise(track: Track, r: Riser, lift: number): boolean
		if r.lift == lift then return false end
		local before = r.lift
		r.lift = lift
		if lift <= 0 then
			for _, root in r.roots do root.Parent = store end
			return true
		end
		if before <= 0 then
			for _, root in r.roots do root.Parent = track.model end
		end
		r.y = if lift >= 1 then 0 else 1.4 * math.sin(math.pi * lift) - r.depth * (1 - Sceny.ven(lift))
		place(r.group, cf(0, r.y, 0) * r.group.rest)
		return true
	end

	-- Voda vystrikne a po hladine se rozbehne kruh v barve vzacnosti
	local function splash(track: Track, i: number, up: boolean)
		local top = track.course.pads[i].top
		local sea = v(top.X, Course.SEA + 0.4, top.Z)
		UtokEfekt.vlna(sea, track.color, if up then 11 else 7)
		Sceny.castice("CourseSplash", sea, {
			barva = Color3.fromRGB(214, 246, 255), barva2 = track.color, pocet = if up then 20 else 10, velikost = 2.4,
			rychlost = NumberRange.new(14, 30), zivot = NumberRange.new(0.5, 1.1), rozptyl = 24, tiha = 48,
		})
		local camera = workspace.CurrentCamera
		local far = if camera then (camera.CFrame.Position - sea).Magnitude else 400
		local volume = 0.5 * math.clamp(1 - far / 420, 0, 1)
		if volume > 0.02 then hooks.sound("impact_water.mp3", if up then 0.85 + i * 0.03 else 0.7, volume) end
	end

	-- More podle spolecneho casu. V klidu jen porovna cisla.
	local function unroll(track: Track, sea: Lov.Show)
		local here = sea.id == track.course.id
		local n = #track.steps
		for i, step in track.steps do
			local before = step.lift
			local lift = if here then Lov.lift(sea.u, i, n) else 0
			if not raise(track, step, lift) then continue end
			if i == 1 then
				if lift <= 0 then
					track.gateDown = -1
				else
					place(track.gate, cf(0, step.y - GATE_DROP * math.max(track.gateDown, 0), 0))
					place(track.show, cf(0, step.y, 0) * track.show.rest)
				end
			elseif i == n and lift > 0 then
				place(track.egg, cf(0, step.y, 0) * track.egg.rest)
			end
			-- Kdo prisel pozdeji, uvidi hotovou trat bez osmnacti vybuchu najednou
			if not here then continue end
			if before <= 0 and lift < 1 then
				splash(track, i, true)
			elseif before > 0 and before < 1 and lift >= 1 then
				UtokEfekt.vlna(track.course.pads[i].top + v(0, 0.2, 0), track.color, 8)
			elseif before < 1 and lift <= 0 and sea.u < Lov.AWAY then
				splash(track, i, false)
			end
		end
		local extras = track.extras
		if extras then raise(track, extras, if here then Lov.lift(sea.u, 5, n, 2) else 0) end
		shine(track, here and track.steps[n].lift >= 1)
	end

	local coolUntil, bounceUntil, bounceSpeed = 0, 0, 0
	local fuse: { item: Item, at: number }? = nil
	local flight: { from: Vector3, speed: Vector3, at: number, time: number }? = nil
	local safeUntil = 0 -- po navratu na palubu chapadla chvili nebiji
	player.CharacterAdded:Connect(function()
		flight, fuse, bounceUntil = nil, nil, 0
		safeUntil = workspace:GetServerTimeNow() + 4
	end)

	local function airborne(h: Humanoid)
		h:ChangeState(Enum.HumanoidStateType.Freefall)
	end

	-- Mechaniky pod nohama vlastni postavy
	local function feel(track: Track, h: Humanoid, root: BasePart, now: number)
		local feet = Course.feet(h, root)
		local grounded = h.FloorMaterial ~= Enum.Material.Air
		local onFuse = false
		for _, item in track.items do
			local pad = item.pad
			if not (pad.crumble or pad.bounce or pad.launch) or item.step.lift < 1 then continue end
			local ok, height = Course.over(pad, now, feet, 0.9)
			if not ok or height < -1.2 or height > 0.8 then continue end
			local velocity = root.AssemblyLinearVelocity
			if pad.crumble and grounded and not item.broken then
				item.broken = now
				hooks.sound("action_footsteps_plastic.mp3", 0.7, 0.5)
			elseif pad.bounce and now >= coolUntil and velocity.Y <= 8 then
				coolUntil = now + 0.4
				bounceUntil, bounceSpeed = now + 0.08, pad.bounce
				airborne(h)
				hooks.sound("action_jump.mp3", 0.62, 0.7)
			elseif pad.launch and grounded then
				onFuse = true
				if not fuse then
					fuse = { item = item, at = now + Course.FUSE }
					hooks.sound("action_falling.ogg", 1.7, 0.35)
				end
			end
		end
		if not onFuse then fuse = nil end
		local lit = fuse
		if lit and now >= lit.at then
			fuse = nil
			-- Balisticky oblouk na stred dalsi plosiny
			local index = table.find(track.course.pads, lit.item.pad)
			local target = index and track.course.pads[index + 1]
			local time = lit.item.pad.launch
			if target and time then
				local goal = Course.place(target, now + time).Position + v(0, root.Position.Y - feet.Y + 0.4, 0)
				local speed = (goal - root.Position) / time + v(0, workspace.Gravity * time / 2, 0)
				flight = { from = root.Position, speed = speed, at = now, time = time }
				airborne(h)
				hooks.sound("impact_explosion_03.mp3", 1.1, 0.6)
			end
		end
		local s = track.course.sweep
		if s and now >= coolUntil and now >= safeUntil then
			local flat = (feet - s.center) * v(1, 0, 1)
			local height = feet.Y - s.center.Y
			-- Tesne u stezne je klid: rameno by tam prejizdelo dele, nez trva skok
			if height > -1.5 and height < 1.35 and flat.Magnitude > 3.6 and flat.Magnitude < s.length then
				for arm = 1, s.arms do
					local a = Course.sweepAngle(s, now) + (arm - 1) * 2 * math.pi / s.arms
					local along = v(math.cos(a), 0, math.sin(a))
					if flat:Dot(along) > 0 and math.abs(flat:Cross(along).Y) < 0.95 then
						coolUntil = now + 1
						airborne(h)
						root.AssemblyLinearVelocity = flat.Unit * 30 + v(0, 30, 0)
						hooks.sound("impact_water.mp3", 0.6, 0.7)
						break
					end
				end
			end
		end
	end

	RunService.PreSimulation:Connect(function()
		local now = workspace:GetServerTimeNow()
		if Lov.PIRATE then
			local sea = Lov.show(now)
			for _, track in tracks do unroll(track, sea) end
		end
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local h = character and character:FindFirstChildOfClass("Humanoid")
		if not root or not root:IsA("BasePart") or not h then return end
		local p = root.Position
		local alive = h.Health > 0 and not root.Anchored
		local state: Lov.State? = nil
		for _, track in tracks do
			local c = track.course
			local start, finish = track.steps[1], track.steps[#track.steps]
			if start.lift <= 0 and finish.lift <= 0 then continue end
			local close = p:Max(c.low):Min(c.high)
			if (close - p).Magnitude > NEAR then continue end
			local hunt = state or Lov.state(now)
			state = hunt
			local open = hunt.phase == "open" and hunt.id == c.id

			-- Brana sjede pod prkna a po konci lovu zase vyjede
			local down = if open then 1 else 0
			if track.gateDown ~= down then
				local before = track.gateDown
				track.gateDown = if before < 0 then down else before + math.clamp(down - before, -0.025, 0.025)
				place(track.gate, cf(0, start.y - GATE_DROP * track.gateDown, 0))
				track.wall.CanCollide = track.gateDown < 0.5
			end
			if not Lov.PIRATE then shine(track, open or (hunt.grace and hunt.id == c.id)) end
			local turn = rot(0, now * 0.8 % (2 * math.pi), 0)
			place(track.egg, track.egg.rest * cf(0, finish.y + 0.25 * math.sin(now * 2 % (2 * math.pi)), 0) * turn)
			place(track.show, track.show.rest * cf(0, start.y, 0) * turn)
			local sweep, s, extras = track.sweep, c.sweep, track.extras
			if sweep and s and extras and extras.lift > 0 then place(sweep, sweep.rest * cf(0, extras.y, 0) * rot(0, -Course.sweepAngle(s, now), 0)) end

			for _, item in track.items do
				local pad = item.pad
				local step = item.step
				if step.lift <= 0 then continue end
				local at = Course.place(pad, now)
				local visible = Course.solid(pad, now)
				local solid = visible > 0
				-- Bledne az tesne pred zmizenim, cela doba predtim je plna
				local moved = pad.move ~= nil
				local since = if item.broken then now - item.broken else FAR_AWAY
				if since >= Course.CRUMBLE_BACK then
					if item.broken then
						item.broken = nil
						moved = true
					end
				elseif since < Course.CRUMBLE then
					local shake = 0.06 + since * 0.16
					at *= cf(shake * math.sin(now * 61 % (2 * math.pi)), 0, shake * math.cos(now * 47 % (2 * math.pi)))
					moved = true
				else
					local fall = since - Course.CRUMBLE
					at *= cf(0, -55 * fall * fall, 0) * rot(fall * 0.8, 0, fall * 0.5)
					visible = math.clamp(1 - fall * 1.6, 0, 1)
					solid = false
					moved = true
				end
				-- Dokud plosina vyjizdi, posouva ji unroll, tady se jen pripocte jeji vlastni pohyb
				if moved then place(item.group, cf(0, step.y, 0) * at) end
				if pad.move then item.part.AssemblyLinearVelocity = Course.velocity(pad, now) end
				fade(item.group, visible)
				-- Pevnost posila i server (trat venku nebo pod vodou), proto se porovnava skutecny stav dilu
				solid = solid and step.lift >= 1
				if item.part.CanCollide ~= solid then item.part.CanCollide = solid end
			end
			if alive and not flight and (close - p).Magnitude < 1 then feel(track, h, root, now) end
		end

		if not alive then
			flight, bounceUntil = nil, 0
			return
		end
		if now < bounceUntil then
			local velocity = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = v(velocity.X, bounceSpeed, velocity.Z)
		end
		local air = flight
		if air then
			local t = now - air.at
			if t >= air.time or (p - air.from).Magnitude > 90 or (t > 0.4 and h.FloorMaterial ~= Enum.Material.Air) then
				flight = nil
				root.AssemblyLinearVelocity = v(0, math.min(root.AssemblyLinearVelocity.Y, 0), 0)
			else
				-- Vodorovne se let drzi oblouku, i kdyby hrac pri vystrelu bezel jinam
				local want = air.from + air.speed * t - v(0, workspace.Gravity * t * t / 2, 0)
				local fix = (want - p) * v(4, 4, 4)
				root.AssemblyLinearVelocity = air.speed - v(0, workspace.Gravity * t, 0) + fix
			end
		end
	end)
end

return Motion
