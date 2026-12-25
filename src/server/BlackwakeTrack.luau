--!strict
-- Stavba tri trati Egg Huntu. Kazda plosina ma vlastni model Step_i: pevny dil Jump<i> a dekorace.
-- Server nic neposouva. Pohyb, brany a paprsek nad vejcem dela klient (client/BlackwakeMotion) podle spolecneho casu.
local Shared = game:GetService("ReplicatedStorage").Shared
local Course = require(Shared.Blackwake)
local Druhy = require(Shared.Druhy)
local Krizeni = require(Shared.Krizeni)
local Lov = require(Shared.Lov)
local Molo = require(Shared.Molo)
local Studs = require(Shared.Studs)
local Text = require(Shared.Texty).BLACKWAKE
local Vajicko = require(Shared.Vajicko)
local D = require(script.Parent.TrateDily)

local Track = {}
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local piece, C = D.piece, D.colors
local teal = rgb(20, 118, 127)
local font = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)

local function line(parent: Instance, name: string, content: string, color: Color3, y: number, height: number): TextLabel
	local text = Instance.new("TextLabel")
	text.Name = name
	text.Position, text.Size = UDim2.fromScale(0, y), UDim2.fromScale(1, height)
	text.BackgroundTransparency = 1
	text.FontFace = font
	text.TextScaled = true
	text.TextColor3 = color
	text.Text = content
	text.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = C.ink, 2.5
	stroke.Parent = text
	return text
end

local function billboard(parent: Instance, name: string, at: CFrame, width: number, height: number, dist: number): BillboardGui
	local anchor = piece(parent, name, at, Vector3.one, C.ink)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Name = "Gui"
	gui.Size = UDim2.fromScale(width, height)
	gui.MaxDistance = dist
	gui.Parent = anchor
	return gui
end

local function egg(parent: Instance, name: string, druh: Druhy.Druh, at: CFrame, scale: number)
	local model = Vajicko.postavit(druh, at, scale)
	model.Name = name
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then p.CanCollide, p.CanQuery, p.CanTouch = false, false, false end
	end
	model.Parent = parent
end

local function dock(parent: Instance, m: CFrame, c: Course.Course, druh: Druhy.Druh, depth: number)
	-- Pruh kratkych smerovek vede od vystupu pod oblouk, nikde neprekazi ve skoku.
	for _, side in {-1, 1} do
		for i = 1, 3 do
			piece(parent, "Arrow", m * cf(-17 + i * 3, -0.29, side * 0.95) * rot(0, -side * 0.78, 0), v(0.8, 0.07, 3.25), c.theme)
		end
		local post = m * cf(-4, 0, side * 6)
		piece(parent, "PierPost", post * cf(0, 4.65, 0), v(1.4, 10, 1.4), C.dark)
		for _, y in {0.5, 6.7, 9.5} do
			piece(parent, "Lashing", post * cf(0, y, 0), v(1.65, 0.55, 1.65), C.rope)
		end
		D.lantern(parent, post * cf(0, 10.6, 0), c.glow)
		piece(parent, "Banner", post * cf(0, 6.5, side * 1.65), v(0.5, 5, 2.1), c.theme)
		piece(parent, "GoldTrim", post * cf(0, 4.45, side * 1.65), v(0.6, 0.4, 2.2), C.brass)
	end
	piece(parent, "Arch", m * cf(-4, 9, 0), v(1, 1.6, 14), C.ink)
	piece(parent, "ArchGold", m * cf(-4, 8.15, 0), v(1.1, 0.23, 14), C.brass)
	if c.id == "blackwake" then
		D.skull(parent, m * cf(-4.9, 9.68, 0))
	end
	piece(parent, "StartLine", m * cf(4.4, 0.03, 0), v(0.6, 0.06, depth), c.glow, true)

	-- Zavrena brana. Klient ji pri otevreni spusti pod prkna. Start hlida i server.
	local gate = Instance.new("Model")
	gate.Name = "Gate"
	local wall = piece(gate, "Wall", m * cf(-4, 4, 0), v(0.9, 8.4, 11), c.theme)
	wall.Transparency = 0.72
	wall.CanCollide = true
	for i = -3, 3 do
		piece(gate, "Bar", m * cf(-4, 4, i * 1.6), v(0.6, 8.2, 0.6), C.ink)
	end
	for _, y in {1.6, 6.2} do
		piece(gate, "Beam", m * cf(-4, y, 0), v(0.85, 0.7, 11), C.brass)
	end
	gate.Parent = parent

	-- Podstavec s vejcem, o ktere se tu bezi
	local stand = m * cf(-7.5, -0.35, -7.5)
	piece(parent, "Stand", stand * cf(0, 1, 0), v(3, 2, 3), C.dark)
	piece(parent, "StandTop", stand * cf(0, 2.1, 0), v(3.4, 0.3, 3.4), C.brass)
	egg(parent, "ShowEgg", druh, stand * cf(0, 2.3, 0), 0.75)

	local rarity = Krizeni.popis(c.egg)
	local gui = billboard(parent, "GateSign", m * cf(-4, 15.5, 0), 17, 6.6, 150)
	line(gui, "Title", string.upper(Text.courses[c.id].title), C.bone, 0, 0.36)
	line(gui, "Egg", Text.egg(rarity.jmeno, druh.jmeno), rarity.barva:Lerp(C.bone, 0.25), 0.36, 0.23)
	line(gui, "Status", "", C.lemon, 0.59, 0.24)
	line(gui, "Record", Text.noRecord, C.bone, 0.84, 0.16)
end

local function treasure(parent: Instance, c: Course.Course, m: CFrame, druh: Druhy.Druh)
	local rarity = Krizeni.popis(c.egg)
	local chest = cf(c.prize) * m.Rotation
	piece(parent, "Chest", chest * cf(0, 1, 0), v(4, 2, 6), C.wood)
	piece(parent, "Lid", chest * cf(2.15, 3.1, 0) * rot(0, 0, -0.27), v(0.85, 3.35, 6), C.dark)
	for _, side in {-1, 1} do
		piece(parent, "Strap", chest * cf(0, 1, side * 2.4), v(4.2, 2.2, 0.55), C.brass)
	end
	piece(parent, "Lock", chest * cf(-2.1, 1.3, 0), v(0.3, 1.3, 1.3), C.brass)
	local gold = piece(parent, "Treasure", chest * cf(0, 2.12, 0), v(3.8, 0.2, 5.8), C.lemon, true)
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = rarity.barva
	sparkles.Parent = gold
	egg(parent, "PrizeEgg", druh, chest * cf(0, 2.6, 0), 1.1)
	local gui = billboard(parent, "PrizeSign", chest * cf(0, 9.5, 0), 19, 2.4, 150)
	line(gui, "Egg", Text.egg(rarity.jmeno, druh.jmeno), rarity.barva:Lerp(C.bone, 0.25), 0, 1)
	-- Sloup svetla v barve vzacnosti. Sviti jen pri otevrenem lovu (klient).
	local beam = piece(parent, "PrizeBeam", cf(c.prize + v(0, 85, 0)), v(2.4, 160, 2.4), rarity.barva, true)
	beam.Transparency = 1
end

local function cove(parent: Instance, m: CFrame, c: Course.Course)
	local lagoon = c.id == "lagoon"
	piece(parent, "Reef", m * cf(0, -3.1, 0), v(12, 5, 13), if lagoon then rgb(74, 88, 128) else C.dark)
	piece(parent, "Beach", m * cf(0, -1.2, 0), v(13.3, 1.1, 14.3), if lagoon then C.pink else C.honey)
	for _, side in {-1, 1} do
		local post = m * cf(5.75, 0, side * 5.85)
		piece(parent, "Post", post * cf(0, 2.6, 0), v(1.4, 5.6, 1.4), if lagoon then rgb(255, 111, 97) else C.dark)
		D.lantern(parent, post * cf(0, 6, 0), c.glow)
		for i = 1, 4 do
			local coin = m * cf(i - 1, 0, side * (3.4 + (i % 2)))
			piece(parent, "Doubloons", coin * cf(0, i * 0.13, 0), v(1.15, i * 0.26, 1.15), if i % 2 == 0 then C.brass else C.lemon)
		end
	end
	if lagoon then
		-- Otevrena obri musle za pokladem
		for i = -2, 2 do
			piece(parent, "GiantShell", m * cf(7, 3.4 - math.abs(i) * 0.7, i * 2.5) * rot(0, 0, -0.22), v(0.9, 8 - math.abs(i) * 1.3, 2.4), if i % 2 == 0 then C.pink else C.bone)
		end
	end
end

local function nest(parent: Instance, m: CFrame, size: Vector3, c: Course.Course)
	piece(parent, "Frame", m * cf(0, -1.2, 0), v(size.X + 0.8, 1.2, size.Z + 0.8), C.dark)
	piece(parent, "Frame", m * cf(0, -2.2, 0), v(size.X - 3, 0.9, size.Z - 3), C.wood)
	for _, side in {-1, 1} do
		D.lantern(parent, m * cf(size.X/2 - 0.8, 1, side * (size.Z/2 - 0.8)), c.glow)
		piece(parent, "Rail", m * cf(1.5, 1.6, side * (size.Z/2 - 0.2)), v(size.X - 4, 0.5, 0.4), C.rope)
	end
end

local function build(harbor: Instance, c: Course.Course): {Part}
	local model = Instance.new("Model")
	model.Name = "Track_" .. c.id
	local druh = assert(Druhy.najit(c.egg))
	if c.id == "blackwake" then
		D.tentacle(model, cf(86, Course.SEA - 0.6, -12), 1)
		D.tentacle(model, cf(98, Course.SEA - 0.6, 9), -1)
	elseif c.id == "kraken" then
		D.kraken(model, c.heading)
	end
	if c.sweep then D.sweep(model, c.sweep) end
	local pads: {Part} = {}
	for i, def in c.pads do
		local step = Instance.new("Model")
		step.Name = "Step_" .. i
		local kind, size, m = def.kind, def.size, cf(def.top) * rot(0, def.angle, 0)
		local height = def.top.Y - Course.SEA + 0.45
		local color, transparency, rim = C.honey, 0, true
		if kind == "Dock" then
			dock(step, m, c, druh, size.Z)
			color, rim = teal, false
		elseif kind == "Cove" then
			cove(step, m, c)
			treasure(step, c, m, druh)
			color, rim = C.rope, false
		elseif kind == "Nest" then
			nest(step, m, size, c)
			treasure(step, c, m, druh)
			color, rim = C.honey, false
		elseif kind == "Crate" then
			D.crate(step, m, size.X, height)
		elseif kind == "Barrel" then
			D.barrel(step, m, height, size.X)
			color = C.brass
		elseif kind == "Plank" then
			D.plank(step, m, size, assert(def.exit), if def.angle > 0 then -1 else 1)
			color = C.dark
		elseif kind == "Mast" then
			piece(step, "Mast", m * cf(0, -height/2 - 0.3, 0), v(2.4, height - 0.6, 2.4), C.dark)
			for j = 1, 3 do
				piece(step, "Hemp", m * cf(0, -1.4 - j*0.52, 0), v(2.85, 0.36, 2.85), C.rope)
			end
			color = C.brass
		elseif kind == "Shark" then
			D.shark(step, m)
			color = rgb(103, 163, 195)
		elseif kind == "Duck" then
			D.duck(step, m, if i % 2 == 0 then 1 else -1, size)
			color = C.lemon
		elseif kind == "Cannon" then
			D.cannon(step, m)
			color = C.red
		elseif kind == "Beam" then
			for _, s in {-1, 1} do
				piece(step, "Mast", m * cf(s * 2, -height/2 - 0.3, 0), v(1.5, height - 0.6, 1.5), C.dark)
				piece(step, "Rope", m * cf(s * 2, -1, 0), v(2, 0.65, 2), C.rope)
			end
			color = teal
		elseif kind == "Turtle" then
			D.turtle(step, m, size)
			color = rgb(62, 168, 112)
		elseif kind == "Jelly" then
			local tone = if i % 2 == 0 then rgb(196, 110, 255) else C.pink
			D.jelly(step, m, size, tone)
			color = tone:Lerp(C.bone, 0.3)
		elseif kind == "Coral" then
			D.coral(step, m, size, height, i)
			color = rgb(255, 196, 150)
		elseif kind == "Bubble" then
			D.bubble(step, m, size)
			color, transparency, rim = C.aqua, 0.25, false
		elseif kind == "Clam" then
			D.clam(step, m, size, if i % 2 == 0 then C.pink else rgb(196, 110, 255))
			color, rim = C.bone, false
		elseif kind == "Manta" then
			D.manta(step, m, size)
			color = rgb(92, 116, 214)
		elseif kind == "Mortar" then
			D.mortar(step, m, size, height)
			color = C.red
		elseif kind == "Hull" then
			D.hull(step, m, size)
			color = C.wood
		elseif kind == "Rotten" then
			D.rotten(step, m, size)
			color, rim = rgb(140, 104, 72), false
		elseif kind == "Ghost" then
			D.ghost(step, m, size)
			color, transparency, rim = C.mint, 0.3, false
		elseif kind == "Lift" then
			D.lift(step, m, size)
			color = C.honey
		elseif kind == "Rest" then
			D.rest(step, m, size)
			color, rim = C.wood, false
		elseif kind == "Spar" or kind == "Yard" then
			D.spar(step, m, 13, if kind == "Yard" then C.wood else C.dark)
			color = if kind == "Yard" then C.lemon else C.brass
		else
			for j = -2, 2 do
				piece(step, "Timber", m * cf(j * 1.2, -height/2 - 0.3, 0), v(1.15, height - 0.6, 5.95), if j%2 == 0 then C.wood else C.dark)
			end
			color = C.red
		end
		local pad = Studs.dil(step, "Jump"..i, m * cf(0, -size.Y/2, 0), size, color)
		pad:SetAttribute("Step", i)
		pad.CanTouch = false
		pad.Transparency = transparency
		pads[i] = pad
		if rim and i > 1 then
			-- Lem kazde plosiny sviti barvou vzacnosti vejce, at je z dalky videt, o co se bezi
			local glow = Lov.PIRATE
			piece(step, "Rim", m * cf(0, -0.72, 0), v(size.X + 0.15, 0.23, size.Z + 0.15), if glow then Krizeni.popis(c.egg).barva else C.ink, glow)
		end
		step.Parent = model
	end
	model.Parent = harbor
	return pads
end

-- Velka tabule proti mistu, kam hraci pripluji. Vlevo lov a odpocet (pise klient), vpravo poradi (pise server).
local function board(harbor: Instance)
	local model = Instance.new("Model")
	model.Name = "HuntBoard"
	local m = Molo.STRED * cf(0, 0, 14.5)
	for _, side in {-1, 1} do
		piece(model, "Post", m * cf(side * 13, 9, 0), v(1.4, 18, 1.4), C.dark)
		D.lantern(model, m * cf(side * 13, 18.8, 0), C.lemon)
	end
	piece(model, "Frame", m * cf(0, 11.5, 0.3), v(26, 13, 0.8), C.brass)
	local panel = piece(model, "Panel", m * cf(0, 11.5, -0.2), v(25, 12, 0.6), C.ink)
	panel.FrontSurface = Enum.SurfaceType.Smooth
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Gui"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	gui.Parent = panel
	local function column(name: string, x: number, width: number): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.Position, f.Size = UDim2.fromScale(x, 0.04), UDim2.fromScale(width, 0.92)
		f.BackgroundTransparency = 1
		f.Parent = gui
		return f
	end
	local hunt, list = column("Hunt", 0.02, 0.55), column("List", 0.6, 0.38)
	line(hunt, "Title", Text.hunt, C.lemon, 0, 0.17)
	line(hunt, "Course", "", C.bone, 0.18, 0.21)
	line(hunt, "Egg", "", C.bone, 0.39, 0.13)
	line(hunt, "State", "", C.bone, 0.55, 0.13)
	line(hunt, "Clock", "", C.lemon, 0.67, 0.33)
	line(list, "Title", Text.finishers, C.lemon, 0, 0.17)
	for i = 1, 5 do
		local row = line(list, "Place" .. i, if i == 1 then Text.nobody else "", C.bone, 0.06 + i * 0.155, 0.13)
		row.TextXAlignment = Enum.TextXAlignment.Left
	end
	model.Parent = harbor
end

function Track.build(harbor: Instance): {[string]: {Part}}
	local all: {[string]: {Part}} = {}
	for _, c in Course.COURSES do
		all[c.id] = build(harbor, c)
	end
	board(harbor)
	return all
end

return Track
