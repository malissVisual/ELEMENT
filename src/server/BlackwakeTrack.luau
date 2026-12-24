--!strict
-- Jedina kolizni plocha na prekazku. Studs, obruce, zobaky i mince jsou dekorace.
local Shared = game:GetService("ReplicatedStorage").Shared
local Course = require(Shared.Blackwake)
local Druhy = require(Shared.Druhy)
local Studs = require(Shared.Studs)
local Text = require(Shared.Texty).BLACKWAKE
local Vajicko = require(Shared.Vajicko)

local Track = {}
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local ink, rope, brass = rgb(28, 29, 53), rgb(247, 215, 149), rgb(255, 170, 35)
local dark, wood, honey = rgb(92, 48, 37), rgb(161, 85, 49), rgb(222, 141, 65)
local teal, mint, red = rgb(20, 118, 127), rgb(68, 247, 195), rgb(214, 45, 59)
local lemon, orange, bone = rgb(255, 209, 44), rgb(255, 108, 27), rgb(255, 245, 215)

local function piece(parent: Instance, name: string, at: CFrame, size: Vector3, color: Color3, glow: boolean?): Part
	local p = Studs.dil(parent, name, at, size, color)
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	if glow then
		p.Material = Enum.Material.Neon
		p.CastShadow = false
	end
	return p
end

local function sign(parent: Instance, at: CFrame, title: string, width: number, dist: number)
	local anchor = piece(parent, "Sign", at, Vector3.one, ink)
	anchor.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(width, 2.4)
	gui.MaxDistance = dist
	gui.Parent = anchor
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	text.TextScaled = true
	text.TextColor3 = bone
	text.Text = title
	text.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = ink
	stroke.Thickness = 2.5
	stroke.Parent = text
end

local function lantern(parent: Instance, m: CFrame)
	piece(parent, "Cap", m * cf(0, 0.8, 0), v(1.6, 0.4, 1.6), ink)
	piece(parent, "Base", m * cf(0, -0.8, 0), v(1.6, 0.4, 1.6), brass)
	local light = piece(parent, "GhostFire", m, v(1.1, 1.25, 1.1), mint, true)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = mint, 10, 1.25
	glow.Parent = light
end

local function skull(parent: Instance, m: CFrame)
	piece(parent, "Skull", m, v(0.35, 2.3, 3.2), bone)
	piece(parent, "Jaw", m * cf(0, -1.35, 0), v(0.35, 0.6, 1.85), bone)
	for _, side in {-1, 1} do
		piece(parent, "Socket", m * cf(-0.2, 0, 0.8 * side) * rot(side * 0.28, 0, 0), v(0.22, 0.8, 0.9), ink)
		piece(parent, "Eye", m * cf(-0.34, 0, 0.8 * side), v(0.1, 0.3, 0.25), mint, true)
		piece(parent, "Tooth", m * cf(-0.2, -1.5, 0.34 * side), v(0.1, 0.35, 0.15), ink)
		piece(parent, "Bone", m * cf(0.28, -0.12, 0) * rot(side * 0.48, 0, 0), v(0.24, 0.33, 6), bone)
	end
end

local function dock(parent: Instance, m: CFrame)
	-- Pruh kratkych smerovek vede od vystupu pod oblouk, nikde neprekazi ve skoku.
	for _, side in {-1, 1} do
		for i = 1, 3 do
			piece(parent, "Arrow", m * cf(-17 + i * 3, -0.29, side * 0.95) * rot(0, -side * 0.78, 0), v(0.8, 0.07, 3.25), teal)
		end
		local post = m * cf(-4, 0, side * 6)
		piece(parent, "PierPost", post * cf(0, 4.65, 0), v(1.4, 10, 1.4), dark)
		for _, y in {0.5, 6.7, 9.5} do
			piece(parent, "Lashing", post * cf(0, y, 0), v(1.65, 0.55, 1.65), rope)
		end
		lantern(parent, post * cf(0, 10.6, 0))
		piece(parent, "Banner", post * cf(0, 6.5, side * 1.65), v(0.5, 5, 2.1), red)
		piece(parent, "GoldTrim", post * cf(0, 4.45, side * 1.65), v(0.6, 0.4, 2.2), brass)
	end
	piece(parent, "Arch", m * cf(-4, 9, 0), v(1, 1.6, 14), ink)
	piece(parent, "ArchGold", m * cf(-4, 8.15, 0), v(1.1, 0.23, 14), brass)
	skull(parent, m * cf(-4.9, 9.68, 0))
	sign(parent, m * cf(-4, 13, 0), Text.title, 19, 80)
	piece(parent, "StartLine", m * cf(4.4, 0.03, 0), v(0.6, 0.06, 10), mint, true)
end

local function barrel(parent: Instance, m: CFrame, h: number, w: number)
	piece(parent, "Oak", m * cf(0, -h/2 - 0.3, 0), v(w - 0.1, h - 0.6, w - 0.1), wood)
	for _, y in {-0.9, -h + 0.5} do
		piece(parent, "Hoop", m * cf(0, y, 0), v(w + 0.25, 0.55, w + 0.25), ink)
	end
	for _, side in {-1, 1} do
		piece(parent, "Stave", m * cf(side*w/2, -h/2, 0), v(0.45, h - 1.5, 3.5), honey)
		piece(parent, "Stave", m * cf(0, -h/2, side*w/2), v(3.5, h - 1.5, 0.45), honey)
	end
end

local function crate(parent: Instance, m: CFrame, w: number, h: number)
	piece(parent, "Cargo", m * cf(0, -h/2 - 0.3, 0), v(w - 0.2, h - 0.6, w - 0.2), wood)
	for i = 1, 4 do
		local face = m * rot(0, i * math.pi/2, 0) * cf(0, -h/2, -w/2)
		piece(parent, "Brace", face * rot(0, 0, math.atan((h - 1.2)/(w - 0.6))), v(w, 0.6, 0.34), honey)
		piece(parent, "Corner", face * cf(w/2 - 0.3, -0.3, 0), v(0.6, h - 0.6, 0.45), dark)
	end
end

local function duck(parent: Instance, m: CFrame, side: number, size: Vector3)
	local body = m * rot(0, if side > 0 then 0 else math.pi, 0)
	piece(parent, "BathToy", body * cf(0, -2.35, 0), v(size.X, 3.6, size.Z), lemon)
	piece(parent, "Tail", body * cf(0, -1.1, size.Z/2 + 0.4) * rot(-0.3, 0, 0), v(3, 1.4, 1.5), lemon)
	local head = body * cf(0, 0.8, -size.Z/2 - 1.22)
	piece(parent, "Head", head, v(3.6, 3.5, 3.5), lemon)
	piece(parent, "Bill", head * cf(0, -0.6, -2.05), v(3.45, 0.8, 1.45), orange)
	piece(parent, "Bandana", head * cf(0, 1.4, 0), v(3.85, 0.7, 3.7), red)
	piece(parent, "Knot", head * cf(-1.9, 1.2, 1.65) * rot(0, 0, 0.4), v(1.15, 0.85, 0.8), red)
	for _, s in {-1, 1} do
		local eye = head * cf(1.8 * s, 0.23, -0.8)
		piece(parent, "Eye", eye, v(0.22, 0.85, 0.75), ink)
		piece(parent, "Gleam", eye * cf(0.12 * s, 0.15, -0.1), v(0.12, 0.24, 0.23), bone)
		piece(parent, "Wing", body * cf((size.X/2 + 0.15) * s, -1.65, 0.6), v(0.55, 1.65, 3.7), brass)
	end
end

local function plank(parent: Instance, m: CFrame, size: Vector3, finish: Vector3, bend: number)
	-- Spodni tram drzi pevnou, neklouzavou plochu. Prkna nad nim maji zrezle nyty a ruzne letokruhy.
	for j = -4, 4 do
		local board = m * cf(j * (size.X - 2.5)/9, 0.045, 0)
		local width = size.Z - 0.05 * (j % 3)
		piece(parent, "Plank", board, v((size.X - 2.5)/9 - 0.07, 0.09, width), if j%3 == 0 then honey else wood)
		piece(parent, "Nail", board * cf(0, 0.06, (if j%2 == 0 then -1 else 1)*(width/2 - 0.23)), v(0.2, 0.08, 0.2), ink)
	end
	for _, s in {-1, 1} do
		piece(parent, "Hemp", m * cf(0, -0.36, s*(size.Z/2 - 0.05)), v(size.X, 0.27, 0.27), rope)
	end
	local post = cf(finish) * cf(0, 0, bend*2.35)
	piece(parent, "BrokenMast", post * cf(0, -1.75, 0), v(0.85, 8, 0.85), dark)
	lantern(parent, post * cf(0, 2.5, 0))
end

local function tentacle(parent: Instance, m: CFrame, side: number)
	local tentacleModel = Instance.new("Model")
	tentacleModel.Name = "Tentacle"
	local joint = m
	for i, degrees in {8, 18, 30, 35, 46, 50, 40} do
		local w = 3.2 - i*0.34
		local len = 2.95 - i*0.2
		joint *= rot(math.rad(degrees)*side, 0, 0)
		local center = joint * cf(0, len/2, 0)
		piece(tentacleModel, "Curl", center, v(w, len+0.38, w), if i%2 == 0 then rgb(114,38,122) else rgb(156,49,121))
		piece(tentacleModel, "Sucker", center * cf(-w/2, 0, side*w*0.19), v(0.3, w*0.54, w*0.54), rgb(255,154,144))
		joint *= cf(0, len, 0)
	end
	tentacleModel.WorldPivot = m
	tentacleModel.Parent = parent
end

local function shark(parent: Instance, m: CFrame)
	local blue = rgb(58, 103, 140)
	piece(parent, "Shark", m * cf(0,-2.9,0), v(5,4.6,5), blue)
	piece(parent, "Snout", m * cf(-2.6,-1.62,0), v(1.45,1.4,4.5), blue)
	piece(parent, "Mouth", m * cf(-2.7,-3.18,0), v(0.66,1.85,4.6), ink)
	piece(parent, "Jaw", m * cf(-2.65,-4.24,0), v(1.5,0.65,4.9), bone)
	for j = -2, 2 do
		for _, s in {-1, 1} do
			piece(parent, "Tooth", m * cf(-3.13,-3.14 + s*0.69,j*0.84) * rot(math.pi/4,0,0), v(0.27,0.58,0.58), bone)
		end
	end
	for _, s in {-1,1} do
		piece(parent, "Fin", m * cf(0,-3.21,s*3.48) * rot(-s*0.39,0,0), v(2.4,0.66,3.55), blue)
		piece(parent, "SharkEye", m * cf(-2.63,-0.87,s*1.95), v(0.8,0.85,0.9), ink)
		piece(parent, "Glare", m * cf(-3.05,-0.88,s*1.95), v(0.15,0.42,0.35), red, true)
	end
end

local function cannon(parent: Instance, m: CFrame)
	piece(parent, "Carriage", m * cf(0, -3.5, 0), v(4.95, 5.8, 4.95), dark)
	local bore = m * cf(0, -2.65, -3.5) * rot(0.15, 0, 0)
	piece(parent, "Cannon", bore, v(3.2, 2.7, 5), ink)
	piece(parent, "Muzzle", bore * cf(0, 0, -2.4), v(3.6, 3.1, 0.65), brass)
	piece(parent, "Bore", bore * cf(0, 0, -2.76), v(2.5, 2, 0.14), ink)
	for _, s in {-1, 1} do
		piece(parent, "Wheel", m * cf(3 * s, -3.9, 0), v(0.8, 3, 3), wood)
		piece(parent, "Axle", m * cf(3.5 * s, -3.9, 0), v(0.4, 1, 1), brass)
	end
end

local function cove(parent: Instance, m: CFrame, reward: Druhy.Druh)
	piece(parent, "Reef", m * cf(0, -3.1, 0), v(12, 5, 13), dark)
	piece(parent, "Beach", m * cf(0, -1.2, 0), v(13.3, 1.1, 14.3), honey)
	for _, side in {-1, 1} do
		local post = m * cf(5.75, 0, side * 5.85)
		piece(parent, "Post", post * cf(0, 2.6, 0), v(1.4, 5.6, 1.4), dark)
		lantern(parent, post * cf(0, 6, 0))
		for i = 1, 4 do
			local coin = m * cf(i - 1, 0, side * (3.4 + (i % 2)))
			piece(parent, "Doubloons", coin * cf(0, i * 0.13, 0), v(1.15, i * 0.26, 1.15), if i % 2 == 0 then brass else lemon)
		end
	end
	local chest = cf(Course.PRIZE)
	piece(parent, "Chest", chest * cf(0, 1, 0), v(4, 2, 6), wood)
	piece(parent, "Lid", chest * cf(2.15, 3.1, 0) * rot(0, 0, -0.27), v(0.85, 3.35, 6), dark)
	for _, side in {-1, 1} do
		piece(parent, "Strap", chest * cf(0, 1, side * 2.4), v(4.2, 2.2, 0.55), brass)
	end
	piece(parent, "Lock", chest * cf(-2.1, 1.3, 0), v(0.3, 1.3, 1.3), brass)
	local gold = piece(parent, "Treasure", chest * cf(0, 2.12, 0), v(3.8, 0.2, 5.8), lemon, true)
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = lemon
	sparkles.Parent = gold
	local egg = Vajicko.postavit(reward, chest * cf(0, 2.45, 0), 1.1)
	for _, p in egg:GetChildren() do
		if p:IsA("BasePart") then p.CanQuery, p.CanTouch = false, false end
	end
	egg.Parent = parent
	sign(parent, chest * cf(0, 9, 0), Text.egg, 19, 130)
end

function Track.build(harbor: Instance, reward: Druhy.Druh): {Part}
	local model = Instance.new("Model")
	model.Name = "BlackwakeRun"
	tentacle(model, cf(86, Course.SEA - 0.6, -12), 1)
	tentacle(model, cf(98, Course.SEA - 0.6, 9), -1)
	local pads: {Part} = {}
	for i, def in Course.PADS do
		local kind, size, m = def.kind, def.size, cf(def.top) * rot(0, def.angle, 0)
		local height = def.top.Y - Course.SEA + 0.45
		local color = honey
		if kind == "Dock" then
			dock(model, m)
			color = teal
		elseif kind == "Cove" then
			cove(model, m, reward)
			color = rope
		elseif kind == "Crate" then
			crate(model, m, size.X, height)
		elseif kind == "Barrel" then
			barrel(model, m, height, size.X)
			color = brass
		elseif kind == "Plank" then
			plank(model, m, size, assert(def.exit), if def.angle > 0 then -1 else 1)
			color = dark
		elseif kind == "Mast" then
			piece(model, "Mast", m * cf(0, -height/2 - 0.3, 0), v(2.4, height - 0.6, 2.4), dark)
			for j = 1, 3 do
				piece(model, "Hemp", m * cf(0, -1.4 - j*0.52, 0), v(2.85, 0.36, 2.85), rope)
			end
			color = brass
		elseif kind == "Shark" then
			shark(model, m)
			color = rgb(103, 163, 195)
		elseif kind == "Duck" then
			duck(model, m, if i % 2 == 0 then 1 else -1, size)
			color = lemon
		elseif kind == "Cannon" then
			cannon(model, m)
			color = red
		elseif kind == "Beam" then
			for _, s in {-1, 1} do
				piece(model, "Mast", m * cf(s * 2, -height/2 - 0.3, 0), v(1.5, height - 0.6, 1.5), dark)
				piece(model, "Rope", m * cf(s * 2, -1, 0), v(2, 0.65, 2), rope)
			end
			color = teal
		else
			for j = -2, 2 do
				piece(model, "Timber", m * cf(j * 1.2, -height/2 - 0.3, 0), v(1.15, height - 0.6, 5.95), if j%2 == 0 then wood else dark)
			end
			color = red
		end
		local pad = Studs.dil(model, "Jump"..i, m * cf(0, -size.Y/2, 0), size, color)
		pad:SetAttribute("Step", i)
		pad.CanTouch = false
		pads[i] = pad
		if i > 1 and i < #Course.PADS then
			piece(model, "Rim", m * cf(0, -0.72, 0), v(size.X + 0.15, 0.23, size.Z + 0.15), ink)
		end
	end
	model.Parent = harbor
	return pads
end

return Track
