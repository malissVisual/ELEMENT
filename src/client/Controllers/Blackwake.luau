--!strict
-- Lobby Egg Huntu na mole, kapitan v clunu a honicka. Kapitan patri kazdemu hraci zvlast.
-- Zadna zprava odsud nejde na server. Pohyb trati je v client/BlackwakeMotion.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Text = require(ReplicatedStorage.Shared.Texty).BLACKWAKE
local Pirate = require(script.Parent.Parent.BlackwakePirate)
local Gui = require(script.Parent.Parent.BlackwakeGui)
local Motion = require(script.Parent.Parent.BlackwakeMotion)
local Dojem = require(script.Parent.Parent.TrateDojem)
local Controller = {}
local player = Players.LocalPlayer
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local horizontal = v(1, 0, 1)
local gold, white = Color3.fromRGB(255, 195, 43), Color3.fromRGB(227, 255, 253)
local shaky, springy, gone = Color3.fromRGB(255, 112, 40), Color3.fromRGB(98, 236, 255), Color3.fromRGB(255, 64, 84)
local ARC = 6 -- teckami naznaceny oblouk skoku

local function sound(parent: Instance, file: string, rate: number, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/"..file
	s.PlaybackSpeed, s.Volume = rate, volume
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 4)
end

local function effect(name: string, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color = name, size, color
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	return p
end

local function marker()
	local model = Instance.new("Model")
	model.Name = "NextJump"
	model.WorldPivot = CFrame.identity
	for _, side in {-1, 1} do
		local bar = effect("Chevron", v(0.52, 0.11, 1.99), gold)
		bar.CFrame = cf(0, 0, side*0.68) * rot(0, -side*0.8, 0)
		bar.Parent = model
	end
	return model
end

-- Ramecek kolem plosiny, na kterou se ma skocit, a tecky, ktere na ni od nohou hrace leti.
-- Barva rika, co plosina udela: zlata = pevna, oranzova = drobi se, modra = vyhodi, cervena = zrovna tu neni.
local function guide()
	local model = Instance.new("Model")
	model.Name = "JumpGuide"
	local bars: {Part}, dots: {Part} = {}, {}
	for i = 1, 4 do
		bars[i] = effect("Edge", Vector3.one, gold)
		bars[i].Parent = model
	end
	for i = 1, ARC do
		dots[i] = effect("Dot", Vector3.one * 0.5, gold)
		dots[i].Shape = Enum.PartType.Ball
		dots[i].Parent = model
	end
	local painted: Color3? = nil
	return {
		hide = function() model.Parent = nil end,
		show = function(pad: Course.Pad, from: Vector3?, shared: number, now: number)
			local at = Course.place(pad, shared)
			local solid = Course.solid(pad, shared)
			local color = if solid <= 0 then gone elseif pad.crumble then shaky elseif pad.bounce or pad.launch then springy else gold
			if painted ~= color then
				painted = color
				for _, p in bars do p.Color = color end
				for _, p in dots do p.Color = color end
			end
			local pulse = 0.5 + 0.5*math.sin(now*5)
			local x, z = pad.size.X/2 + 0.3 + 0.3*pulse, pad.size.Z/2 + 0.3 + 0.3*pulse
			for i, p in bars do
				local side = if i%2 == 0 then 1 else -1
				p.Size = if i <= 2 then v(0.3, 0.26, z*2 + 0.3) else v(x*2 + 0.3, 0.26, 0.3)
				p.CFrame = at * (if i <= 2 then cf(side*x, 0.02, 0) else cf(0, 0.02, side*z))
				p.Transparency = 0.15 + 0.35*pulse
			end
			for i, p in dots do
				if not from then
					p.Transparency = 1
					continue
				end
				local u = (i/ARC + now*0.55) % 1
				local goal = at.Position
				-- Oblouk konci tesne nad plosinou, at je ze strany videt i vyska skoku
				local rise = 2.6 + math.max(0, goal.Y - from.Y)*0.5
				p.Position = from:Lerp(goal, u) + v(0, 0.5 + rise*4*u*(1-u), 0)
				p.Transparency = 1 - 0.85*math.sin(math.pi*u)
			end
			model.Parent = workspace
		end,
	}
end

local function speech(head: Model)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Taunt"
	gui.Size = UDim2.fromScale(13.5, 3.1)
	gui.StudsOffsetWorldSpace = v(0, 4, 0)
	gui.MaxDistance = 79
	gui.Enabled = false
	gui.Parent = head:FindFirstChild("Crown")
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = white
	label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
	label.TextScaled, label.TextWrapped = true, true
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = Color3.fromRGB(22, 16, 35), 2
	stroke.Parent = label
	return gui, label
end

-- Velka tabule na mole a stitky nad branami. Odpocet si pocita kazdy klient sam, poradi pise server.
local function boards(harbor: Instance): (Lov.State) -> ()
	local hunt = (harbor:WaitForChild("HuntBoard") :: any):WaitForChild("Panel"):WaitForChild("Gui"):WaitForChild("Hunt")
	local signs: {[string]: TextLabel} = {}
	for _, c in Course.COURSES do
		local step = harbor:WaitForChild("Track_"..c.id):WaitForChild("Step_1")
		signs[c.id] = (step:WaitForChild("GateSign") :: any):WaitForChild("Gui"):WaitForChild("Status")
	end
	return function(state: Lov.State)
		local c = Course.find(state.next)
		if not c then return end
		local druh, rarity = Druhy.najit(c.egg), Krizeni.popis(c.egg)
		local time = Lov.clock(state.left)
		hunt.Course.Text = Text.courses[c.id].title
		hunt.Egg.Text = Text.egg(rarity.jmeno, if druh then druh.jmeno else "")
		hunt.Egg.TextColor3 = rarity.barva:Lerp(white, 0.25)
		hunt.State.Text = if state.phase == "open" then Text.open else Text.opens
		hunt.Clock.Text = time
		for id, label in signs do
			local mine = id == state.next
			label.Text = if not mine then Text.shut elseif state.phase == "open" then `{Text.open}  {time}` else `{Text.opens} {time}`
			label.TextColor3 = if mine then gold else Color3.fromRGB(176, 186, 198)
		end
	end
end

function Controller.start()
	local hud = Gui.new(player:WaitForChild("PlayerGui"))
	local pirate, boat, arrow = Pirate.new(), Pirate.skiff(), marker()
	local jump = guide()
	local bubble, line = speech(pirate.hat)
	local foam: {Part} = {}
	for i = 1, 12 do foam[i] = effect("Splash", v(0.4, 0.48, 0.4), white) end
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "BlackwakeStorm"
	tint.TintColor = Color3.fromRGB(230, 202, 228)
	tint.Contrast, tint.Brightness, tint.Saturation = 0.14, -0.1, -0.15
	tint.Enabled = false
	tint.Parent = Lighting

	local harbor = workspace:WaitForChild("Harbor")
	local writeBoards = boards(harbor)
	Motion.start(harbor, { sound = function(file, rate, volume)
		sound(hud.panel, file, rate, volume)
		-- Motion hlasi mechaniky pod nohama hrace jen zvukem. Ke kazdemu patri i obraz.
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then return end
		if file == "impact_explosion_03.mp3" then
			Dojem.vystrel(root)
		elseif file == "action_jump.mp3" then
			Dojem.odraz(root)
		elseif file == "action_falling.ogg" then
			Dojem.doutnak(root)
		elseif file == "impact_water.mp3" and rate == 0.6 then
			Dojem.uder(root) -- chapadlo na palube, cakance plosin maji vyssi ton
		end
	end })

	local step, mode, lastHud = 0, "idle", ""
	local course = Course.COURSES[1] -- trat, po ktere hrac bezi nebo na kterou ceka
	local begun, result, noteUntil, note = 0, "", 0, ""
	local sayUntil, wonUntil = 0, 0
	local start, target, position = Vector3.zero, Vector3.zero, Vector3.zero
	local direction = Vector3.zAxis
	local chasing, grabbed, dead, wonSail = false, false, false, false
	local chaseAt, grabAt, nextFoot = 0, 0, 0
	local watching = false -- hrac je v pristavu a vidi ukazatel lovu
	local stepAt, lastSlow, nextIdle, waveUntil, hopAt = 0, 0, 0, 0, -10
	local lastIdle, lastCall = 0, ""
	local airSince: number? = nil -- od kdy je postava ve vzduchu a jak rychle nejvic padala
	local fall = 0
	local backUntil = 0 -- po smrti se ceka, az server postavi hrace na molo nebo na palubu

	-- Kapitan neco zakrici, a kdyz pri tom mava, zveda i hak
	local function shout(text: string, time: number, wave: boolean)
		line.Text = text
		sayUntil = os.clock() + time
		if wave then waveUntil = sayUntil - 0.4 end
	end
	local function pick(list: {string}): string
		lastIdle = lastIdle % #list + 1
		return list[lastIdle]
	end
	local function show(modeName: string, info: string?)
		local key = modeName..step..course.id..(info or "")
		if key == lastHud then return end
		lastHud = key
		hud.update(modeName, step, course, info or "", wonSail)
	end
	local function reset()
		chasing, grabbed, dead = false, false, false
		mode, step, sayUntil, wonUntil, noteUntil = "idle", 0, 0, 0, 0
		hud.capture.screen.Enabled = false
		tint.Enabled = false
		pirate.model.Parent, boat.Parent, arrow.Parent = nil, nil, nil
		jump.hide()
		airSince, waveUntil = nil, 0
		for _, p in foam do p.Parent = nil end
		show("hide")
	end
	player.CharacterAdded:Connect(reset)
	player.CharacterRemoving:Connect(function()
		if not dead then reset() end
	end)

	Sit.zprava("Blackwake").OnClientEvent:Connect(function(action: string, value: any, id: string?, since: number?)
		local now = os.clock()
		if action == "reset" then
			if not dead then reset() end
		elseif action == "step" then
			course = Course.find(id or "") or course
			begun = since or begun
			local fresh = value ~= step
			mode, step, wonUntil = "run", value, 0
			if not fresh then return end
			stepAt, hopAt = now, now
			if step > 1 then
				local on = Course.place(course.pads[step], workspace:GetServerTimeNow()).Position
				Dojem.krok(on, Krizeni.popis(course.egg).barva)
			end
			sound(hud.panel, "action_jump_land.mp3", 1.1 + step*0.055, 0.3)
			if course.pads[step].kind == "Duck" then
				sound(hud.panel, "oof.ogg", 1.85, 0.35)
			end
			local taunt = Text.courses[course.id].taunts[step]
			if taunt then shout(taunt, 2.25, step == 1) end
		elseif action == "hold" or action == "full" then
			mode = action
		elseif action == "check" then
			note, noteUntil = "check", now + 2.6
			local fire = course.pads[course.check or 1]
			Dojem.kontrolniBod(fire.top)
			sound(hud.panel, "volume_slider.ogg", 1.2, 0.4)
		elseif action == "over" then
			if dead or chasing then return end
			reset()
			note, noteUntil = "over", now + 4
		elseif action == "win" or action == "again" then
			course = Course.find(id or "") or course
			local time = if action == "win" then value.time else value
			wonSail = action == "win" and value.sail == true
			note, noteUntil = "", 0
			mode, result, wonUntil = action, Lov.time(time), now + 5.2
			shout(if action == "win" then Text.shouts.win else Text.shouts.again, 4, true)
			nextIdle = now + 9
			sound(hud.panel, "volume_slider.ogg", 1.45, 0.37)
		elseif action == "chase" then
			chasing, chaseAt, nextFoot = true, now, now + Course.LUNGE_TIME
			start, target, position = value, value, value
			tint.Enabled = true
			bubble.Enabled = false
			arrow.Parent = nil
			jump.hide()
			local body = player.Character
			if body then Dojem.cakanec(body:GetPivot().Position, Course.SEA) end
			sound(hud.panel, "impact_water.mp3", 0.78, 0.56)
		elseif action == "pursue" then
			target = value
		elseif action == "grab" then
			grabbed, grabAt, position = true, now, value
			sound(hud.panel, "impact_explosion_03.mp3", 0.75, 0.36)
		elseif action == "dead" then
			dead = true
			backUntil = now + 14
			tint.Enabled = false
		end
	end)

	-- Kamera hry zustava v rezimu Custom. Jen v honicce se po vychozi kamere
	-- nastavi zaber z druhe strany hrace, aby pirat byl videt i pri padu pozpatku.
	local function hunt(camera: Camera, root: BasePart, now: number, dt: number)
		local age = now - chaseAt
		local grabAge = if grabbed then now - grabAt else 0
		if dead or grabAge >= 0.32 then
			boat.Parent = nil
			pirate.model.Parent = hud.capture.world
			pirate.pose(CFrame.identity, v(0, 8, -14), now, 0, 1, true)
			hud.capture.show(math.max(0, grabAge - 0.32), dead)
			show("hide")
			return
		end
		show("chase")
		pirate.model.Parent = workspace
		position = position:Lerp(target, 1 - math.exp(-26*dt))
		local playerPos = root.Position
		local delta = (position - playerPos) * horizontal
		if delta.Magnitude > 0.1 then direction = delta.Unit end
		local leap = math.clamp(age / Course.LUNGE_TIME, 0, 1)
		local height = Course.SEA + (start.Y - Course.SEA)*(1-leap) + 4*math.sin(leap*math.pi)
		local base = position * horizontal + v(0, height, 0)
		local grab = math.min(grabAge*4, 1)
		local run = if leap >= 1 and not grabbed then 1 else 0
		pirate.pose(CFrame.lookAt(base, base - direction), playerPos, now, run, grab, true)
		if now >= nextFoot and run > 0 then
			nextFoot = now + 0.224
			sound(hud.panel, "action_jump_land.mp3", 0.61, 0.51)
			sound(hud.panel, "impact_water.mp3", 1.45, 0.28)
		end
		for i, drop in foam do
			local t = (age*2.7 + i/12) % 1
			local side = if i%2 == 0 then 1 else -1
			local offset = direction*t*5 + direction:Cross(Vector3.yAxis)*side*(1 + 2*t)
			drop.Position = base + offset + v(0, 0.2 + 6*t*(1-t), 0)
			drop.Transparency = t
			drop.Parent = if run > 0 then workspace else nil
		end
		local mid = (playerPos*horizontal):Lerp(base*horizontal, 0.36) + v(0, Course.SEA + 3.9, 0)
		local side = direction:Cross(Vector3.yAxis)
		local eye = playerPos*horizontal - direction*(11 - 4*grab) + side*5 + v(0, Course.SEA + 10 - 4*grab, 0)
		camera.CFrame = CFrame.lookAt(eye, mid) * rot(0, 0, math.sin(age*15)*0.024*run)
	end

	-- Pokriky podle toho, co se prave deje. Posmesky k jednotlivym plosinam maji prednost.
	local function chatter(now: number, state: Lov.State, running: boolean)
		if now < sayUntil + 0.6 then return end
		if running then
			if state.phase == "open" and state.left <= 30 and lastCall ~= "hurry" .. state.index then
				lastCall = "hurry" .. state.index
				shout(Text.shouts.hurry, 2.6, true)
			elseif now - stepAt > 8 and lastSlow ~= stepAt then
				lastSlow = stepAt
				shout(pick(Text.shouts.slow), 2.6, false)
			end
		elseif state.phase == "open" and lastCall ~= "open" .. state.index and lastCall ~= "hurry" .. state.index then
			lastCall = "open" .. state.index
			nextIdle = now + 10
			shout(Text.shouts.open, 3, true)
		elseif now >= nextIdle then
			nextIdle = now + 11
			shout(pick(if state.phase == "open" then Text.shouts.lure else Text.shouts.wait), 3.2, true)
		end
	end

	-- Doskok na trati i na mole: prach podle toho, jak rychle hrac padal
	local function landing(h: Humanoid, root: BasePart, now: number)
		if h.FloorMaterial == Enum.Material.Air then
			airSince = airSince or now
			fall = math.max(fall, -root.AssemblyLinearVelocity.Y)
			return
		end
		local since = airSince
		if since and now - since > 0.18 and fall > 14 then
			local pad = course.pads[math.max(step, 1)]
			Dojem.doskok(Course.feet(h, root), if step > 1 and pad.bounce then springy elseif step > 1 then course.glow else white, fall)
		end
		airSince, fall = nil, 0
	end

	-- Server postavi hrace po smrti na molo pred branu nebo na palubu s ohnem. Teprve tam patri bublina.
	local function returned(character: Model, h: Humanoid, root: BasePart, now: number)
		if now >= backUntil then
			backUntil = 0
			return
		end
		if dead or h.Health <= 0 then return end
		local deck = if course.check then course.pads[course.check].top else nil
		local onDeck = deck ~= nil and (root.Position - deck).Magnitude < 13
		if onDeck or (root.Position - course.start).Magnitude < 13 then
			backUntil = 0
			Dojem.navrat(character, onDeck)
			sound(hud.panel, "volume_slider.ogg", 0.9, 0.45)
		end
	end

	local function watch(camera: Camera, root: BasePart, now: number, shared: number, state: Lov.State)
		local p = root.Position
		local running = step > 0
		if not running and now >= wonUntil then course = Course.find(state.next) or course end
		-- Pred behem kapitan ceka u brany, ktera se otevre
		local origin = course.watch(if running then p else course.pads[1].top)
		-- S kazdym dalsim krokem hrace kapitan vztekle dupne a clun se zhoupne
		local since = now - hopAt
		local rock = math.exp(-2.6*since)
		local hop = if since < 0.42 then 0.9*math.sin(math.pi*since/0.42) else 0
		local buoy = cf(origin) * cf(0, 0.19*math.sin(now*2.75) - 0.22*rock*math.sin(since*9), 0)
			* rot(0.035*math.cos(now*2), 0, 0.025*math.sin(now*2) + 0.11*rock*math.sin(since*8))
		-- Nez se trat rozvine a kdyz se potapi, je kapitan na lodi (Controllers/PiratPrijezd). Mezi lovy tu neni.
		local scene = Lov.show(shared)
		if running or not Lov.PIRATE or (scene.u >= Lov.READY and scene.u < Lov.END) then
			boat.Parent, pirate.model.Parent = workspace, workspace
			boat:PivotTo(buoy * cf(0, -1.65, 0))
			local flat = (p - origin) * horizontal
			local yaw = if flat.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, flat) else CFrame.identity
			chatter(now, state, running)
			local wave = math.clamp((waveUntil - now)*3, 0, 1)
			pirate.pose(buoy * yaw * cf(0, hop, 0), p + v(0, 1, 0), now, 0, wave*(0.42 + 0.3*math.sin(now*9)), false)
			bubble.Enabled = now < sayUntil
		elseif boat.Parent then
			boat.Parent, pirate.model.Parent = nil, nil
		end

		local pads = course.pads
		local nextPad = pads[step+1]
		if nextPad and now >= wonUntil and (running or state.phase == "open") then
			local goal = pads[step+2]
			local here = pads[step]
			local center = if here and here.exit then here.exit else Course.place(nextPad, shared).Position
			local point = center + v(0, 0.31 + 0.09*math.sin(now*4), 0)
			local angle = if nextPad.exit then nextPad.angle elseif goal then math.atan2(nextPad.top.Z - goal.top.Z, goal.top.X - nextPad.top.X) else 0
			arrow:PivotTo(cf(point) * rot(0, angle, 0))
			arrow.Parent = if goal then workspace else nil
			if running then
				local from = if not here then nil elseif here.exit then here.exit else Course.place(here, shared).Position
				jump.show(nextPad, if nextPad.exit then nil else from, shared, now)
			else
				jump.hide()
			end
		else
			arrow.Parent = nil
			jump.hide()
		end
		local away = (camera.CFrame.Position - p).Magnitude > 100
		if away then
			show("hide")
		elseif now < wonUntil then
			show(mode, result)
		elseif now < noteUntil then
			show(note)
		elseif running then
			show(mode, Lov.time(shared - begun))
		else
			show(state.phase, Lov.clock(state.left))
		end
	end

	-- Otevreni a zavreni brany je slyset po celem pristavu
	local lastPhase, nextBoard = "", 0
	local function horn(state: Lov.State)
		if state.phase == lastPhase then return end
		local before = lastPhase
		lastPhase = state.phase
		if before == "" or not player:GetAttribute("VPristavu") then return end
		if state.phase == "open" then
			sound(hud.panel, "volume_slider.ogg", 0.28, 1)
			sound(hud.panel, "volume_slider.ogg", 0.42, 0.8)
			sound(hud.panel, "impact_explosion_03.mp3", 0.55, 0.3)
		elseif state.phase == "closed" then
			sound(hud.panel, "impact_explosion_03.mp3", 0.4, 0.35)
		end
	end

	RunService:BindToRenderStep("BlackwakeRun", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		if not camera or not root or not root:IsA("BasePart") then return end
		local shared = workspace:GetServerTimeNow()
		if os.clock() >= nextBoard then
			nextBoard = os.clock() + 0.2
			local state = Lov.state(shared)
			horn(state)
			if root.Position.Magnitude < 320 then writeBoards(state) end
		end
		local h = character and character:FindFirstChildOfClass("Humanoid")
		if character and h then
			if backUntil > 0 then returned(character, h, root, os.clock()) end
			if not chasing and player:GetAttribute("VPristavu") then landing(h, root, os.clock()) end
		end
		if chasing then
			hunt(camera, root, os.clock(), dt)
		elseif player:GetAttribute("VPristavu") then
			watching = true
			watch(camera, root, os.clock(), shared, Lov.state(shared))
		elseif watching or pirate.model.Parent then
			watching = false
			pirate.model.Parent, arrow.Parent, boat.Parent = nil, nil, nil
			jump.hide()
			show("hide")
		end
		if not chasing then Dojem.kamera(camera, dt) end
	end)
end

return Controller
