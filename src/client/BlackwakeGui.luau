--!strict
-- Ukazatel lovu a behu v pristavu a 3D zaber pri chyteni. Nikdy neprepisujeme scenu jineho hrace.
-- Ukazatel ma stejnou stavbu jako pozvanka (Controllers/Lov): vlevo vejce, vedle dva radky, vpravo cas.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Text = require(ReplicatedStorage.Shared.Texty).BLACKWAKE
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Styl = require(script.Parent.Styl)

local Gui = {}
local v = Vector3.new

-- Mrizka karty 400 x 60: vejce 10-58, texty 68-292, cas 300-388
local WIDTH, HEIGHT = 400, 60
local LEFT, HALF, FULL = 68, 224, 320 -- texty vedle casu a pres celou kartu

-- Meritko hlavni obrazovky (stejne jako Controllers/Hud)
function Gui.meritkoHudu(gui: ScreenGui): number
	return math.clamp(math.min(gui.AbsoluteSize.X / 790, gui.AbsoluteSize.Y / 500), 0.25, 1)
end

-- Volne misto v horni rade mezi menami vlevo a tlacitky vpravo, v px vuci `gui`
function Gui.horniMezera(gui: ScreenGui): (number, number)
	local m = Gui.meritkoHudu(gui)
	local left, right = 0, gui.AbsoluteSize.X - 90 * m -- vpravo je vzdy aspon sloupec malych tlacitek
	local function find(layer: string, name: string): GuiObject?
		local g = gui.Parent and gui.Parent:FindFirstChild(layer)
		local o = if g and g:IsA("ScreenGui") and g.Enabled then g:FindFirstChild(name, true) else nil
		return if o and o:IsA("GuiObject") and o.Visible and o.AbsolutePosition.Y - gui.AbsolutePosition.Y < 60 * m then o else nil
	end
	for _, name in { "Zlato", "Jidlo", "Gemy" } do
		local o = find("Hud", name)
		if o then left = math.max(left, o.AbsolutePosition.X + o.AbsoluteSize.X - gui.AbsolutePosition.X) end
	end
	local cave = find("CaveCounter", "Crystals")
	if cave then left = math.max(left, cave.AbsolutePosition.X + cave.AbsoluteSize.X - gui.AbsolutePosition.X) end
	local travel = find("Hud", "Cesta")
	if travel then right = math.min(right, travel.AbsolutePosition.X - gui.AbsolutePosition.X) end
	return (if left > 0 then left else 410 * m) + 8 * m, right - 8 * m
end

local function label(parent: Instance, name: string, y: number, height: number, max: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name, l.Position, l.Size = name, UDim2.fromScale(0.08, y), UDim2.fromScale(0.84, height)
	l.BackgroundTransparency = 1
	l.FontFace, l.TextScaled, l.TextColor3, l.Text = Styl.PISMO, true, Styl.BILA, ""
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = max
	limit.Parent = l
	-- Pismena lezi pres piratuv oblicej, proto maji obrys vzdy
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = Styl.INK, 3
	stroke.Parent = l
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
	local back = Instance.new("Frame")
	back.Name = "Night"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = Color3.new(1, 1, 1)
	back.BorderSizePixel = 0
	back.Active = true
	back.Parent = overlay
	local tint = Instance.new("UIGradient")
	tint.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Styl.INK),
		ColorSequenceKeypoint.new(0.55, Styl.INK:Lerp(Styl.CERVENA, 0.55)),
		ColorSequenceKeypoint.new(1, Styl.INK),
	})
	tint.Rotation = 90
	tint.Parent = back
	local frame = Instance.new("ViewportFrame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(159, 147, 161)
	frame.LightColor = Color3.fromRGB(255, 220, 180)
	frame.LightDirection = v(0.45, -0.55, 1)
	frame.Parent = back
	local world = Instance.new("WorldModel")
	world.Parent = frame
	local camera = Instance.new("Camera")
	camera.FieldOfView = 42
	camera.Parent = frame
	frame.CurrentCamera = camera
	local taunt = label(back, "Taunt", 0.09, 0.085, 40)
	local death = label(back, "Death", 0.68, 0.16, 84)
	death.Text = Text.death
	local details = label(back, "Result", 0.86, 0.06, 26)
	details.Text = Text.lost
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
	hud.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	hud.Parent = parent
	local panel = Styl.ram(hud, "Run", 0, 0, WIDTH, HEIGHT, Styl.PANEL, Styl.ROH)
	Styl.podlozka(panel)
	Styl.stin(panel)
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = panel

	-- Kdyz se karta vejde mezi meny a tlacitka, stoji v horni rade, jinak pod ni
	local function place()
		local x = hud.AbsoluteSize.X
		if x < 1 then return end
		local m = Gui.meritkoHudu(hud)
		local k = math.min(math.max(m, 0.72), (x - 16) / WIDTH)
		local left, right = Gui.horniMezera(hud)
		local half = WIDTH * k / 2
		scale.Scale = k
		panel.Position = UDim2.new(0.5, 0, 0, if x/2 - half >= left and x/2 + half <= right then 12*m else 66*m)
	end
	hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)

	local prize = Obrazky.misto(panel, UDim2.fromOffset(34, 30), 48)
	local status = Styl.text(panel, "Status", LEFT, 8, FULL, 24, 20, nil, Enum.TextXAlignment.Left)
	local second = Styl.text(panel, "Detail", LEFT, 32, FULL, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local clock = Styl.text(panel, "Time", 300, 8, 88, 24, 20, nil, Enum.TextXAlignment.Right)
	local under = Styl.text(panel, "Under", 300, 32, 88, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Right)
	local bar = Styl.ram(panel, "Bar", LEFT, 38, HALF, 8, Styl.DRAHA, 4)
	local fill = Styl.ram(bar, "Fill", 0, 0, 0, 8, Styl.ZELENA, 4)

	local lastMode = ""
	-- mode: hide, lobby, open, closed (pred behem) | run, hold, full, chase | win, again, over, check
	-- info = odpocet lovu nebo cas behu, sail = vyhra prinesla i novou plachtu
	local function update(mode: string, step: number, c: Course.Course, info: string, sail: boolean)
		local waiting = mode == "lobby" or mode == "open" or mode == "closed"
		panel.Visible = mode ~= "hide" and not (waiting and Okna.jeOtevrene()) -- odpocet pod oknem jen prekazi
		if not panel.Visible then
			lastMode = mode
			return
		end
		place()
		local pads = c.pads
		local count = #pads - 1
		local druh = Druhy.najit(c.egg)
		local egg = if druh then druh.jmeno else ""
		local rarity = Krizeni.popis(c.egg)
		local title = Text.courses[c.id].title
		local progress = mode == "run" or mode == "hold"
		local walking = pads[step + 1] and pads[step + 1].kind == "Plank" or pads[step] and pads[step].kind == "Plank"
		Obrazky.portret(prize, c.egg, true)

		status.Text = if waiting then title elseif mode == "chase" then Text.chase
			elseif mode == "win" then Text.win(egg) elseif mode == "again" then Text.again(info)
			elseif mode == "over" then Text.over elseif mode == "check" then Text.checkpoint
			elseif mode == "full" then Text.full elseif mode == "hold" then Text.hold
			elseif step == #pads then Text.take elseif step <= 1 then Text.rule
			elseif walking then Text.walk else title
		second.Text = if waiting then Text.egg(rarity.jmeno, egg)
			elseif mode == "win" then (if sail then Text.winSail(info) else Text.winEgg(info))
			elseif mode == "again" then Text.againInfo elseif mode == "over" then Text.overInfo
			elseif mode == "check" then Text.checkpointInfo elseif mode == "full" then Text.fullInfo else ""
		second.TextColor3 = if waiting then rarity.barva else Styl.TLUMENA
		clock.Text = if waiting or (progress and step > 1) then info else ""
		clock.TextColor3 = if mode == "open" then Styl.ZELENA else Styl.TEXT
		under.Text = if waiting then Text.under[mode] elseif progress then `{math.max(step - 1, 0)} / {count}` else ""
		bar.Visible = progress
		fill.Size = UDim2.fromOffset(HALF * math.clamp((step - 1) / count, 0, 1), 8)
		panel.BackgroundColor3 = if mode == "chase" then Styl.CERVENA else Styl.PANEL
		-- Jediny radek stoji uprostred karty, vedle casu je text uzsi
		status.Position = UDim2.fromOffset(LEFT, if second.Text == "" and not progress then 18 else 8)
		status.Size = UDim2.fromOffset(if clock.Text == "" then FULL else HALF, 24)
		second.Size = UDim2.fromOffset(if under.Text == "" then FULL else HALF, 20)
		if mode ~= lastMode and (mode == "win" or mode == "check") then
			Styl.poskocit(prize, 1.4)
		end
		lastMode = mode
	end
	return {update = update, panel = panel, capture = scare(parent)}
end

return Gui
