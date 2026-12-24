--!strict
-- Sledovani z clunu a animace patri kazdemu hraci zvlast. Zadna zprava odsud nejde na server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Text = require(ReplicatedStorage.Shared.Texty).BLACKWAKE
local Pirate = require(script.Parent.Parent.BlackwakePirate)
local Gui = require(script.Parent.Parent.BlackwakeGui)
local Controller = {}
local player = Players.LocalPlayer
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local horizontal = v(1, 0, 1)
local gold, white = Color3.fromRGB(255, 195, 43), Color3.fromRGB(227, 255, 253)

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
	label.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	label.TextScaled, label.TextWrapped = true, true
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = Color3.fromRGB(22, 16, 35), 2
	stroke.Parent = label
	return gui, label
end

function Controller.start()
	local hud = Gui.new(player:WaitForChild("PlayerGui"))
	local pirate, boat, arrow = Pirate.new(), Pirate.skiff(), marker()
	local bubble, line = speech(pirate.hat)
	local foam: {Part} = {}
	for i = 1, 12 do foam[i] = effect("Splash", v(0.4, 0.48, 0.4), white) end
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "BlackwakeStorm"
	tint.TintColor = Color3.fromRGB(230, 202, 228)
	tint.Contrast, tint.Brightness, tint.Saturation = 0.14, -0.1, -0.15
	tint.Enabled = false
	tint.Parent = Lighting

	local step, mode, lastHud = 0, "idle", ""
	local sayUntil, wonUntil = 0, 0
	local start, target, position = Vector3.zero, Vector3.zero, Vector3.zero
	local direction = Vector3.zAxis
	local chasing, grabbed, dead, wonSail = false, false, false, false
	local chaseAt, grabAt, nextFoot = 0, 0, 0
	local function show(modeName: string)
		local key = modeName..step
		if key == lastHud then return end
		lastHud = key
		hud.update(modeName, step, wonSail)
	end
	local function reset()
		chasing, grabbed, dead = false, false, false
		mode, step, sayUntil, wonUntil = "idle", 0, 0, 0
		hud.capture.screen.Enabled = false
		tint.Enabled = false
		pirate.model.Parent, boat.Parent, arrow.Parent = nil, nil, nil
		for _, p in foam do p.Parent = nil end
		show("hide")
	end
	player.CharacterAdded:Connect(reset)
	player.CharacterRemoving:Connect(function()
		if not dead then reset() end
	end)

	Sit.zprava("Blackwake").OnClientEvent:Connect(function(action: string, value: any)
		local now = os.clock()
		if action == "reset" then
			if not dead then reset() end
		elseif action == "step" then
			mode, step, wonUntil = "run", value, 0
			sound(hud.panel, "action_jump_land.mp3", 1.1 + step*0.055, 0.3)
			local kind = Course.PADS[step].kind
			if kind == "Duck" then
				sound(hud.panel, "oof.ogg", 1.85, 0.35)
			end
			local taunt = Text.taunts[step]
			if taunt then
				line.Text = taunt
				sayUntil = now + 2.25
			end
		elseif action == "hold" or action == "full" then
			mode = action
		elseif action == "win" then
			wonSail, wonUntil = value, now + 5.2
			sound(hud.panel, "volume_slider.ogg", 1.45, 0.37)
		elseif action == "chase" then
			chasing, chaseAt, nextFoot = true, now, now + Course.LUNGE_TIME
			start, target, position = value, value, value
			tint.Enabled = true
			bubble.Enabled = false
			arrow.Parent = nil
			sound(hud.panel, "impact_water.mp3", 0.78, 0.56)
		elseif action == "pursue" then
			target = value
		elseif action == "grab" then
			grabbed, grabAt, position = true, now, value
			sound(hud.panel, "impact_explosion_03.mp3", 0.75, 0.36)
		elseif action == "dead" then
			dead = true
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

	local function watch(camera: Camera, root: BasePart, now: number)
		local p = root.Position
		local origin = Course.watch(p)
		local buoy = cf(origin) * cf(0, 0.19*math.sin(now*2.75), 0) * rot(0.035*math.cos(now*2), 0, 0.025*math.sin(now*2))
		boat.Parent, pirate.model.Parent = workspace, workspace
		boat:PivotTo(buoy * cf(0, -1.65, 0))
		local flat = (p - origin) * horizontal
		local yaw = if flat.Magnitude > 0.1 then CFrame.lookAt(Vector3.zero, flat) else CFrame.identity
		pirate.pose(buoy * yaw, p + v(0, 1, 0), now, 0, 0, false)
		bubble.Enabled = now < sayUntil

		local nextPad = Course.PADS[step+1]
		if nextPad and now >= wonUntil then
			local goal = Course.PADS[step+2]
			local here = Course.PADS[step]
			local center = if here and here.exit then here.exit else nextPad.top
			local point = center + v(0, 0.31 + 0.09*math.sin(now*4), 0)
			local angle = if nextPad.exit then nextPad.angle elseif goal then math.atan2(nextPad.top.Z - goal.top.Z, goal.top.X - nextPad.top.X) else 0
			arrow:PivotTo(cf(point) * rot(0, angle, 0))
			arrow.Parent = if goal then workspace else nil
		else
			arrow.Parent = nil
		end
		local away = (camera.CFrame.Position - p).Magnitude > 100
		show(if away then "hide" elseif now < wonUntil then "win" elseif step > 0 then mode elseif p.X > 5 then "ready" else "hide")
	end

	RunService:BindToRenderStep("BlackwakeRun", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		if not camera or not root or not root:IsA("BasePart") then return end
		if chasing then
			hunt(camera, root, os.clock(), dt)
		elseif player:GetAttribute("VPristavu") and root.Position.X < Course.FINISH.X + 35 then
			watch(camera, root, os.clock())
		elseif pirate.model.Parent then
			pirate.model.Parent, arrow.Parent, boat.Parent = nil, nil, nil
			show("hide")
		end
	end)
end

return Controller
