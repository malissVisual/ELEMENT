--!strict
-- Male pocitadlo ve hre, samostatny 3D zaber pri chyteni. Nikdy neprepisujeme scenu jineho hrace.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Text = require(ReplicatedStorage.Shared.Texty).BLACKWAKE
local Okna = require(script.Parent.Okna)
local Styl = require(script.Parent.Styl)

local Gui = {}
local rgb, v = Color3.fromRGB, Vector3.new
local navy, cream, gold = rgb(20, 33, 54), rgb(255, 247, 217), rgb(255, 193, 62)
local cyan, rust = rgb(56, 233, 190), rgb(186, 36, 54)
local font = Styl.PISMO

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
	overlay.ScreenInsets = Enum.ScreenInsets.None -- az ke kraji i pod vyrezem telefonu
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
	local panel = rect(hud, "Run", Styl.PANEL, UDim2.new(0.5, 0, 0, 68), UDim2.fromOffset(370, 56), 14)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Visible = false
	local rim = outline(panel, gold, 2)
	Styl.stin(panel)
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
	local status = label(panel, "Status", Styl.TEXT, UDim2.fromOffset(12, 5), UDim2.fromOffset(346, 28), 19)
	local second = label(panel, "Detail", gold, UDim2.fromOffset(10, 30), UDim2.fromOffset(350, 21), 17)
	local clock = label(panel, "Time", gold, UDim2.fromOffset(272, 5), UDim2.fromOffset(86, 26), 19)
	clock.TextXAlignment = Enum.TextXAlignment.Right
	for _, text in { status, second, clock } do
		Styl.citelny(text, 18)
	end
	local segments: {Frame} = {}
	local function measure(count: number)
		local spacing = 348 / count
		for i = 1, math.max(count, #segments) do
			segments[i] = segments[i] or rect(panel, "Step"..i, cyan, UDim2.new(), UDim2.new(), 4)
			segments[i].Position = UDim2.fromOffset(13 + (i-1)*spacing, 37)
			segments[i].Size = UDim2.fromOffset(spacing - 4, 9)
		end
	end
	local measured = 0
	-- mode: hide, lobby, open, closed (pred behem) | run, hold, full, chase | win, again, over, check
	-- info = odpocet lovu nebo cas behu, sail = vyhra prinesla i novou plachtu
	local function update(mode: string, step: number, c: Course.Course, info: string, sail: boolean)
		local waiting = mode == "lobby" or mode == "open" or mode == "closed"
		panel.Visible = mode ~= "hide" and not (waiting and Okna.jeOtevrene()) -- odpocet pod oknem jen prekazi
		if mode == "hide" then return end
		local pads = c.pads
		local count = #pads - 1
		if measured ~= count then
			measured = count
			measure(count)
		end
		local druh = Druhy.najit(c.egg)
		local egg = if druh then druh.jmeno else ""
		local rarity = Krizeni.popis(c.egg)
		local title = Text.courses[c.id].title
		local chase, done = mode == "chase", mode == "win" or mode == "again"
		local progress = mode == "run" or mode == "hold"
		panel.BackgroundColor3 = if chase then rust else Styl.PANEL
		rim.Color = if chase then cream elseif done then cyan elseif mode == "open" then rarity.barva elseif waiting then Styl.OKRAJ else gold
		status.TextColor3 = if done then Styl.ZELENA else Styl.TEXT
		second.TextColor3 = if waiting then rarity.barva else gold
		local walking = pads[step + 1] and pads[step + 1].kind == "Plank" or pads[step] and pads[step].kind == "Plank"
		status.Text = if chase then Text.chase elseif mode == "win" then Text.win(egg) elseif mode == "again" then Text.again(info)
			elseif mode == "over" then Text.over elseif mode == "check" then Text.checkpoint elseif mode == "full" then Text.full
			elseif mode == "hold" then Text.hold
			elseif mode == "lobby" then `{title}  {Text.opens} {info}`
			elseif mode == "open" then `{Text.open}  {info} {Text.left}`
			elseif mode == "closed" then `{Text.nextHunt}: {title}  {info}`
			elseif step == #pads then Text.take
			elseif step > 1 then string.format("%s    %d / %d", if walking then Text.walk else title, step-1, count)
			else Text.rule
		second.Text = if mode == "win" then (if sail then Text.winSail(info) else Text.winEgg(info)) elseif mode == "again" then Text.againInfo
			elseif mode == "open" then `{title}  •  {Text.egg(rarity.jmeno, egg)}` elseif waiting then Text.egg(rarity.jmeno, egg) else ""
		second.Visible = done or waiting
		clock.Visible = progress and step > 1
		clock.Text = info
		local tight = progress or done or waiting
		status.Position = UDim2.fromOffset(12, if tight then 4 else 6)
		status.Size = UDim2.fromOffset(if clock.Visible then 256 else 346, if tight then 28 else 42)
		status.TextWrapped = true
		for i, bar in segments do
			bar.Visible = progress and i <= count
			bar.BackgroundColor3 = if i < step then cyan elseif i == step then gold else Styl.DRAHA
		end
	end
	return {update = update, panel = panel, capture = scare(parent)}
end

return Gui
