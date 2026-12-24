--!strict
-- Male pocitadlo ve hre, samostatny 3D zaber pri chyteni. Nikdy neprepisujeme scenu jineho hrace.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Course = require(ReplicatedStorage.Shared.Blackwake)
local Text = require(ReplicatedStorage.Shared.Texty).BLACKWAKE

local Gui = {}
local rgb, v = Color3.fromRGB, Vector3.new
local navy, cream, gold = rgb(20, 33, 54), rgb(255, 247, 217), rgb(255, 193, 62)
local cyan, rust = rgb(56, 233, 190), rgb(186, 36, 54)
local font = Font.fromEnum(Enum.Font.FredokaOne)
local count = #Course.PADS - 1

local function rect(parent: Instance, name: string, color: Color3, pos: UDim2, size: UDim2, radius: number): Frame
	local f = Instance.new("Frame")
	f.Name, f.BackgroundColor3, f.Position, f.Size = name, color, pos, size
	f.BorderSizePixel = 0
	if radius > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

local function outline(parent: Instance, color: Color3, width: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = color, width
	s.Parent = parent
	return s
end

local function label(parent: Instance, name: string, color: Color3, pos: UDim2, size: UDim2, max: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name, l.Position, l.Size = name, pos, size
	l.BackgroundTransparency = 1
	l.FontFace, l.TextScaled, l.TextColor3 = font, true, color
	l.Text = ""
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = max
	constraint.Parent = l
	l.Parent = parent
	return l
end

local function scare(parent: Instance)
	local overlay = Instance.new("ScreenGui")
	overlay.Name = "BlackwakeCapture"
	overlay.IgnoreGuiInset = true
	overlay.DisplayOrder = 220
	overlay.ResetOnSpawn = false
	overlay.Enabled = false
	overlay.Parent = parent
	local back = rect(overlay, "Night", navy, UDim2.fromScale(0,0), UDim2.fromScale(1,1), 0)
	back.Active = true
	local tint = Instance.new("UIGradient")
	back.BackgroundColor3 = Color3.new(1, 1, 1)
	tint.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(15, 9, 29)),
		ColorSequenceKeypoint.new(0.52, rgb(150, 21, 49)),
		ColorSequenceKeypoint.new(1, rgb(16, 8, 24)),
	})
	tint.Rotation = 90
	tint.Parent = back
	-- Komiksove paprsky, jediny najezd bez bileho zablesku nebo blikani.
	for i = 0, 27 do
		local ray = rect(back, "Ray", rgb(248, 63, 54), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.7, if i%3 == 0 then 0.042 else 0.014), 0)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Rotation = i*180/28
		ray.BackgroundTransparency = 0.86
	end
	local frame = Instance.new("ViewportFrame")
	frame.Size = UDim2.fromScale(1,1)
	frame.BackgroundTransparency = 1
	frame.Ambient = rgb(159, 147, 161)
	frame.LightColor = rgb(255, 220, 180)
	frame.LightDirection = v(0.45, -0.55, 1)
	frame.Parent = back
	local world = Instance.new("WorldModel")
	world.Parent = frame
	local camera = Instance.new("Camera")
	camera.FieldOfView = 42
	camera.Parent = frame
	frame.CurrentCamera = camera
	local taunt = label(back, "Taunt", gold, UDim2.fromScale(0.08, 0.09), UDim2.fromScale(0.84, 0.085), 44)
	taunt.Rotation = -3
	outline(taunt, navy, 3)
	local death = label(back, "Death", cream, UDim2.fromScale(0.06, 0.67), UDim2.fromScale(0.88, 0.17), 96)
	death.Text = Text.death
	death.Rotation = -3
	outline(death, rgb(82, 12, 27), 5)
	local details = label(back, "Result", gold, UDim2.fromScale(0.08, 0.86), UDim2.fromScale(0.84, 0.07), 29)
	details.Text = Text.lost
	outline(details, navy, 2)
	local function show(age: number, dead: boolean)
		if not overlay.Enabled then
			taunt.Text = Text.got[math.random(1, #Text.got)]
			overlay.Enabled = true
		end
		taunt.Visible = age >= 0.15
		death.Visible, details.Visible = dead, dead
		local aspect = frame.AbsoluteSize.X / math.max(frame.AbsoluteSize.Y, 1)
		local zoom = 12.5 + 9 * math.exp(-age * 13) + (if dead then 3 else 0)
		camera.CFrame = CFrame.lookAt(v(0, 7.7, -zoom/math.min(1, aspect)), v(0, 7.7, 0)) * CFrame.Angles(0, 0, 0.11*math.exp(-age*4)*math.sin(age*20))
	end
	return {screen = overlay, world = world, show = show}
end

function Gui.new(parent: Instance)
	local hud = Instance.new("ScreenGui")
	hud.Name = "BlackwakeHUD"
	hud.ResetOnSpawn = false
	hud.DisplayOrder = -1
	hud.Parent = parent
	local panel = rect(hud, "Run", navy, UDim2.new(0.5, 0, 0, 68), UDim2.fromOffset(370, 56), 14)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Visible = false
	local rim = outline(panel, gold, 2)
	local scale = Instance.new("UIScale")
	scale.Parent = panel
	local function resize()
		local size = hud.AbsoluteSize
		local factor = math.clamp(math.min(size.X/790, size.Y/500), 0.38, 1)
		scale.Scale = math.min(math.max(factor, 0.66), size.X * 0.86 / 370)
		panel.Position = UDim2.new(0.5, 0, 0, math.ceil(69 * factor))
	end
	hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	local status = label(panel, "Status", cream, UDim2.fromOffset(12, 5), UDim2.fromOffset(346, 28), 19)
	local second = label(panel, "Detail", gold, UDim2.fromOffset(10, 28), UDim2.fromOffset(350, 21), 15)
	local segments: {Frame} = {}
	local spacing = 348 / count
	for i = 1, count do
		segments[i] = rect(panel, "Step"..i, cyan, UDim2.fromOffset(13 + (i-1)*spacing, 37), UDim2.fromOffset(spacing - 4, 9), 4)
	end
	local function update(mode: string, step: number, sail: boolean)
		local chase, win = mode == "chase", mode == "win"
		local progress = mode == "run" or mode == "hold"
		panel.Visible = mode ~= "hide"
		panel.BackgroundColor3 = if chase then rust else navy
		rim.Color = if chase then cream elseif win then cyan else gold
		status.TextColor3 = if win then cyan else cream
		second.Visible = win
		second.Text = if sail then Text.winSail else Text.winEgg
		status.Position = UDim2.fromOffset(12, if progress or win then 4 else 6)
		status.Size = UDim2.fromOffset(346, if progress or win then 28 else 42)
		status.TextWrapped = true
		local walking = Course.PADS[step + 1] and Course.PADS[step + 1].kind == "Plank"
			or Course.PADS[step] and Course.PADS[step].kind == "Plank"
		status.Text = if chase then Text.chase elseif win then Text.win elseif mode == "full" then Text.full
			elseif mode == "hold" then Text.hold elseif step == #Course.PADS then Text.take
			elseif step > 1 then string.format("%s    %d / %d", if walking then Text.walk else Text.title, step-1, count)
			else Text.rule
		for i, bar in segments do
			bar.Visible = progress
			bar.BackgroundColor3 = if i < step then cyan elseif i == step then gold else rgb(61, 77, 95)
		end
	end
	return {update = update, panel = panel, capture = scare(parent)}
end

return Gui
