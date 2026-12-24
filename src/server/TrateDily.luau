--!strict
-- Dily vsech tri trati (BlackwakeTrack je sklada). Dekorace nekoliduji: doskakuje se jen na plosiny Jump.
-- m je vzdy stred horni plochy plosiny. Dily pohyblivych plosin posouva klient i s plosinou.
local Shared = game:GetService("ReplicatedStorage").Shared
local Course = require(Shared.Blackwake)
local Studs = require(Shared.Studs)

local Dily = {}
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local ink, rope, brass = rgb(28, 29, 53), rgb(247, 215, 149), rgb(255, 170, 35)
local dark, wood, honey = rgb(92, 48, 37), rgb(161, 85, 49), rgb(222, 141, 65)
local mint, red = rgb(68, 247, 195), rgb(214, 45, 59)
local lemon, orange, bone = rgb(255, 209, 44), rgb(255, 108, 27), rgb(255, 245, 215)
local pink, plum, aqua = rgb(255, 122, 204), rgb(126, 62, 176), rgb(98, 236, 255)

local function piece(parent: Instance, name: string, at: CFrame, size: Vector3, color: Color3, glow: boolean?): Part
	local p = Studs.dil(parent, name, at, size, color)
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	if glow then
		p.Material = Enum.Material.Neon
		p.CastShadow = false
	end
	return p
end

local function lantern(parent: Instance, m: CFrame, fire: Color3?)
	piece(parent, "Cap", m * cf(0, 0.8, 0), v(1.6, 0.4, 1.6), ink)
	piece(parent, "Base", m * cf(0, -0.8, 0), v(1.6, 0.4, 1.6), brass)
	local light = piece(parent, "GhostFire", m, v(1.1, 1.25, 1.1), fire or mint, true)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = fire or mint, 10, 1.25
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
		-- Cislo clanku cte klient, ktery chapadlo vlni (client/Controllers/TrateNalada)
		piece(tentacleModel, "Curl", center, v(w, len+0.38, w), if i%2 == 0 then rgb(114,38,122) else rgb(156,49,121)):SetAttribute("Joint", i)
		piece(tentacleModel, "Sucker", center * cf(-w/2, 0, side*w*0.19), v(0.3, w*0.54, w*0.54), rgb(255,154,144)):SetAttribute("Joint", i)
		joint *= cf(0, len, 0)
	end
	tentacleModel.WorldPivot = m
	tentacleModel:SetAttribute("Side", side)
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

-- Pruhledna koule (bublina, perla). Koule ma vystupky vypnute.
local function ball(parent: Instance, name: string, at: CFrame, size: number, color: Color3, transparency: number, glow: boolean?): Part
	local p = piece(parent, name, at, Vector3.one * size, color, glow)
	p.Shape = Enum.PartType.Ball
	if not glow then p.Material = Enum.Material.SmoothPlastic end
	p.Transparency = transparency
	p.CastShadow = false
	return p
end

-- Laguna --------------------------------------------------------------------------------------------

local function turtle(parent: Instance, m: CFrame, size: Vector3)
	local shell, skin = rgb(38, 132, 98), rgb(126, 205, 104)
	piece(parent, "Shell", m * cf(0, -1.15, 0), v(size.X + 0.5, 1.1, size.Z + 0.5), shell)
	piece(parent, "Belly", m * cf(0, -2.1, 0), v(size.X - 1, 1.1, size.Z - 1), rope)
	local head = m * cf(size.X/2 + 1.3, -0.95, 0)
	piece(parent, "Head", head, v(2.3, 1.9, 2.3), skin)
	for _, s in {-1, 1} do
		piece(parent, "Eye", head * cf(0.75, 0.35, 1.17*s), v(0.55, 0.65, 0.12), ink)
		piece(parent, "Flipper", m * cf(size.X/2 - 1, -1.8, s*(size.Z/2 + 1.1)) * rot(s*0.25, s*0.35, 0), v(1.8, 0.5, 3), skin)
		piece(parent, "Flipper", m * cf(-size.X/2 + 0.9, -1.8, s*(size.Z/2 + 0.7)) * rot(s*0.25, -s*0.35, 0), v(1.4, 0.5, 2.1), skin)
	end
end

local function jelly(parent: Instance, m: CFrame, size: Vector3, color: Color3)
	piece(parent, "Bell", m * cf(0, -1.1, 0), v(size.X + 0.7, 0.95, size.Z + 0.7), color)
	piece(parent, "Glow", m * cf(0, -1.7, 0), v(size.X - 0.6, 0.35, size.Z - 0.6), aqua, true)
	for i = 1, 8 do
		local a = i * math.pi/4 + 0.3
		local length = 2.4 + (i % 3)*0.7
		piece(parent, "Tendril", m * cf(math.cos(a)*size.X*0.36, -1.8 - length/2, math.sin(a)*size.Z*0.36), v(0.5, length, 0.5), if i%2 == 0 then color else bone)
	end
	-- Sipky nahoru: tady se skace vys nez jinde
	for _, s in {-1, 1} do
		piece(parent, "Spring", m * cf(0, 0.05, s*0.75) * rot(0, -s*0.78, 0), v(0.55, 0.1, 2.4), bone, true)
	end
end

local function coral(parent: Instance, m: CFrame, size: Vector3, height: number, turn: number)
	local color = if turn % 2 == 0 then rgb(255, 111, 97) else rgb(255, 160, 72)
	piece(parent, "Coral", m * cf(0, -height/2 - 0.3, 0), v(size.X*0.46, height - 0.6, size.Z*0.46), color)
	piece(parent, "Crown", m * cf(0, -1.2, 0), v(size.X*0.78, 1.1, size.Z*0.78), color)
	piece(parent, "Reef", m * cf(0, -height + 0.6, 0), v(size.X + 1.6, 1.8, size.Z + 1.6), rgb(74, 88, 128))
	for i = 1, 3 do
		local out = m * rot(0, i*2.1 + turn, 0) * cf(size.X*0.42, -height*(0.24 + i*0.17), 0)
		piece(parent, "Branch", out, v(2.6, 0.9, 0.9), color)
		piece(parent, "Branch", out * cf(1.1, 1.2, 0), v(0.9, 2.2, 0.9), color)
		piece(parent, "Polyp", out * cf(1.1, 2.45, 0), v(1.2, 0.4, 1.2), if i%2 == 0 then aqua else pink, true)
	end
end

local function bubble(parent: Instance, m: CFrame, size: Vector3)
	ball(parent, "Bubble", m * cf(0, -size.X*0.42, 0), size.X*1.12, aqua, 0.55)
	ball(parent, "Shine", m * cf(-size.X*0.27, -1.15, -size.Z*0.4), 0.9, bone, 0.1, true)
	ball(parent, "Shine", m * cf(-size.X*0.12, -1.7, -size.Z*0.49), 0.5, bone, 0.1, true)
end

local function clam(parent: Instance, m: CFrame, size: Vector3, color: Color3)
	piece(parent, "Shell", m * cf(0, -1.1, 0), v(size.X + 0.8, 0.9, size.Z + 0.8), color)
	piece(parent, "Shell", m * cf(0, -1.9, 0), v(size.X - 1, 0.9, size.Z - 1), bone)
	local lid = m * cf(0, 1.4, -size.Z/2 - 0.75) * rot(-0.35, 0, 0)
	piece(parent, "Lid", lid, v(size.X, 3.4, 0.6), color)
	for i = -1, 1 do
		piece(parent, "Ridge", lid * cf(i*size.X*0.3, 0.2, -0.4), v(0.7, 3.4, 0.4), bone)
	end
	ball(parent, "Pearl", m * cf(size.X*0.3, 0.45, -size.Z/2 + 0.4), 1, bone, 0)
end

local function manta(parent: Instance, m: CFrame, size: Vector3)
	local blue, pale = rgb(64, 84, 178), rgb(150, 190, 255)
	piece(parent, "Belly", m * cf(0, -1.1, 0), v(size.X - 0.6, 0.9, size.Z - 0.6), pale)
	for _, s in {-1, 1} do
		piece(parent, "Wing", m * cf(-0.3, -0.35, s*(size.Z/2 + 1.6)) * rot(-s*0.22, 0, 0), v(size.X - 1.4, 0.6, 3.4), blue)
		piece(parent, "Tip", m * cf(-0.9, 0.35, s*(size.Z/2 + 3.9)) * rot(-s*0.42, 0, 0), v(size.X - 3.6, 0.5, 1.9), blue)
		piece(parent, "Horn", m * cf(size.X/2 + 0.9, -0.6, s*1.7), v(1.8, 0.55, 0.8), blue)
		piece(parent, "Eye", m * cf(size.X/2 + 0.05, -0.65, s*2.4), v(0.3, 0.6, 0.6), aqua, true)
	end
	piece(parent, "Tail", m * cf(-size.X/2 - 2.4, -0.7, 0), v(4.8, 0.4, 0.5), blue)
end

-- Vrak v chapadlech ---------------------------------------------------------------------------------

-- Rahno od plosiny ke stezni. Mistni +X miri od stezne ven.
local function spar(parent: Instance, m: CFrame, length: number, color: Color3)
	piece(parent, "Yard", m * cf(-length/2, -1.05, 0), v(length, 0.8, 0.8), color)
	piece(parent, "Lashing", m * cf(-0.4, -1.05, 0), v(0.9, 1.15, 1.15), rope)
end

local function mortar(parent: Instance, m: CFrame, size: Vector3, height: number)
	piece(parent, "Barrel", m * cf(0, -1.9, 0), v(size.X - 1.6, 2.6, size.Z - 1.6), ink)
	piece(parent, "Muzzle", m * cf(0, -1, 0), v(size.X + 0.5, 0.8, size.Z + 0.5), brass)
	piece(parent, "Raft", m * cf(0, -height/2 - 1.5, 0), v(size.X + 1, height - 3, size.Z + 1), dark)
	for _, s in {-1, 1} do
		piece(parent, "Wheel", m * cf(s*(size.X/2 - 0.1), -2.6, 0), v(0.7, 2.8, 2.8), wood)
		piece(parent, "Aim", m * cf(0, 0.05, s*0.9) * rot(0, -s*0.78, 0), v(0.6, 0.1, 2.8), lemon, true)
	end
	piece(parent, "Fuse", m * cf(size.X/2 - 0.4, 0.5, -size.Z/2 + 0.4), v(0.3, 1.2, 0.3), rope)
	piece(parent, "Spark", m * cf(size.X/2 - 0.4, 1.25, -size.Z/2 + 0.4), v(0.55, 0.55, 0.55), orange, true)
end

local function hull(parent: Instance, m: CFrame, size: Vector3)
	for i = -1, 1 do
		piece(parent, "Rib", m * cf(i*2.6, -2.7, 0), v(0.9, 4.6, size.Z - 0.6), dark)
	end
	piece(parent, "Planks", m * cf(0, -2.2, size.Z/2 - 0.2) * rot(0.16, 0, 0), v(size.X + 1.4, 3.4, 0.5), wood)
	piece(parent, "Planks", m * cf(0, -2.2, -size.Z/2 + 0.2) * rot(-0.16, 0, 0), v(size.X + 1.4, 3.4, 0.5), wood)
	piece(parent, "Keel", m * cf(0, -5, 0), v(size.X + 3, 0.9, 1.2), ink)
	spar(parent, m * cf(-size.X/2, -0.6, 0), 10, dark)
end

local function rotten(parent: Instance, m: CFrame, size: Vector3)
	for i = -1, 1 do
		piece(parent, "Crack", m * cf(i*size.X*0.31, 0.04, (i%2)*0.6) * rot(0, 0.35*i + 0.2, 0), v(0.22, 0.08, size.Z*0.72), ink)
	end
	piece(parent, "Splinter", m * cf(size.X/2 + 0.4, -0.4, 1.2) * rot(0, 0.2, 0.1), v(1.4, 0.4, 0.9), wood)
	piece(parent, "Splinter", m * cf(size.X/2 + 0.3, -0.4, -1) * rot(0, -0.3, -0.1), v(1, 0.4, 0.7), dark)
	piece(parent, "Under", m * cf(0, -0.85, 0), v(size.X - 1.2, 0.4, 0.9), dark)
end

local function ghost(parent: Instance, m: CFrame, size: Vector3)
	for i = -1, 1, 2 do
		piece(parent, "Glow", m * cf(0, -0.75, i*size.Z*0.36), v(size.X + 0.3, 0.25, 0.4), mint, true)
	end
	local light = piece(parent, "Wisp", m * cf(0, -1.5, 0), v(0.9, 0.9, 0.9), mint, true)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = mint, 11, 1
	glow.Parent = light
end

local function lift(parent: Instance, m: CFrame, size: Vector3)
	for _, x in {-1, 1} do
		for _, z in {-1, 1} do
			piece(parent, "Rope", m * cf(x*(size.X/2 - 0.2), 4, z*(size.Z/2 - 0.2)), v(0.22, 8, 0.22), rope)
		end
	end
	piece(parent, "Crate", m * cf(0, -1.4, 0), v(size.X - 0.8, 1.5, size.Z - 0.8), wood)
	piece(parent, "Band", m * cf(0, -1.4, 0), v(size.X - 0.6, 0.4, size.Z - 0.6), brass)
end

local function rest(parent: Instance, m: CFrame, size: Vector3)
	piece(parent, "Frame", m * cf(0, -1.1, 0), v(size.X + 0.6, 1, size.Z + 0.6), dark)
	for _, s in {-1, 1} do
		piece(parent, "Brace", m * cf(0, -2, s*4), v(size.X - 1, 0.9, 0.9), wood)
		piece(parent, "Brace", m * cf(s*4, -2.8, 0), v(0.9, 0.9, size.Z - 1), wood)
		lantern(parent, m * cf(s*(size.X/2 - 0.7), 1, size.Z/2 - 0.7), lemon)
		lantern(parent, m * cf(s*(size.X/2 - 0.7), 1, -size.Z/2 + 0.7), lemon)
	end
end

-- Dve chapadla nizko nad palubou. Klient je otaci kolem stezne (Blackwake.sweepAngle).
local function sweep(parent: Instance, s: Course.Sweep): Model
	local model = Instance.new("Model")
	model.Name = "Sweep"
	for arm = 1, s.arms do
		local base = cf(s.center + v(0, 0.75, 0)) * rot(0, -(arm - 1)*2*math.pi/s.arms, 0)
		for i = 1, 5 do
			local w = 1.65 - i*0.13
			local length = s.length/5
			piece(model, "Arm", base * cf((i - 0.5)*length, 0, 0), v(length + 0.15, w, w), if i%2 == 0 then rgb(114, 38, 122) else rgb(156, 49, 121))
			piece(model, "Sucker", base * cf((i - 0.5)*length, -w*0.1, w*0.5), v(length*0.45, w*0.5, 0.25), rgb(255, 154, 144))
		end
		piece(model, "Warning", base * cf(s.length - 0.4, 0, 0), v(0.8, 1.15, 1.15), lemon, true)
	end
	model.WorldPivot = cf(s.center)
	model.Parent = parent
	return model
end

-- Dominanta: kraken objima zlomeny stezen galeony. Oci hledi k molu.
local function kraken(parent: Instance, heading: number)
	local skin, light = rgb(126, 44, 138), rgb(170, 62, 142)
	local sucker = rgb(255, 154, 144)
	local base = cf(Course.MAST)
	local mast = Studs.dil(parent, "GreatMast", base * cf(0, 23, 0), v(3, 57, 3), dark)
	mast.CanTouch = false
	for i = 1, 8 do
		piece(parent, "Hoop", base * cf(0, 13 + i*4.6, 0), v(3.4, 0.6, 3.4), if i%2 == 0 then brass else rope)
	end
	-- Hlava pod prvni plosinou spiraly
	local head = base * rot(0, heading, 0)
	piece(parent, "Head", head * cf(0, 2, 0), v(17, 7, 17), skin)
	piece(parent, "Head", head * cf(0, 7, 0), v(14, 4, 14), light)
	piece(parent, "Head", head * cf(0, 10, 0), v(10, 3, 10), skin)
	for _, s in {-1, 1} do
		local eye = head * cf(-8.6, 3, s*4.4)
		piece(parent, "Eye", eye, v(0.8, 3.6, 3.6), lemon, true)
		piece(parent, "Pupil", eye * cf(-0.45, 0, 0), v(0.3, 3, 0.9), ink)
		piece(parent, "Brow", eye * cf(-0.3, 2.3, 0) * rot(s*0.32, 0, 0), v(1.6, 1, 4.6), skin)
	end
	-- Chapadlo ovinute kolem stezne az pod kos
	for i = 0, 27 do
		local a = i*0.62
		local y = 12.5 + i*1.36
		if math.abs(y - 31) < 2.6 then continue end -- paluba s ohnem
		local at = base * rot(0, -a, 0) * cf(2.7, y, 0) * rot(0.42, 0, 0)
		local w = 2.3 - i*0.045
		piece(parent, "Coil", at, v(w, w, 2.7), if i%2 == 0 then skin else light)
		if i%2 == 0 then piece(parent, "Sucker", at * cf(w/2, 0, 0), v(0.25, w*0.55, 1.1), sucker) end
	end
	-- Chapadla z vody kolem vraku, mimo cestu od mola
	for _, degrees in {-20, 25, 70, 115, 160} do
		local m = base * rot(0, -math.rad(degrees), 0) * cf(21, -0.8, 0) * rot(0, math.pi/2, 0)
		tentacle(parent, m, if degrees%2 == 0 then 1 else -1)
	end
	-- Roztrhana plachta a vlajka nad kosem
	local flag = base * rot(0, heading, 0)
	piece(parent, "FlagPole", flag * cf(0, 57, -5.5), v(0.5, 11, 0.5), dark)
	piece(parent, "Flag", flag * cf(-3, 60.4, -5.5), v(5.6, 3.6, 0.25), ink)
	piece(parent, "FlagMark", flag * cf(-3, 60.4, -5.5), v(1.7, 1.7, 0.4), bone)
end

Dily.colors = { ink = ink, rope = rope, brass = brass, dark = dark, wood = wood, honey = honey, mint = mint, red = red, lemon = lemon, bone = bone, pink = pink, plum = plum, aqua = aqua }
Dily.piece = piece
Dily.lantern = lantern
Dily.skull = skull
Dily.barrel = barrel
Dily.crate = crate
Dily.duck = duck
Dily.plank = plank
Dily.tentacle = tentacle
Dily.shark = shark
Dily.cannon = cannon
Dily.ball = ball
Dily.turtle = turtle
Dily.jelly = jelly
Dily.coral = coral
Dily.bubble = bubble
Dily.clam = clam
Dily.manta = manta
Dily.spar = spar
Dily.mortar = mortar
Dily.hull = hull
Dily.rotten = rotten
Dily.ghost = ghost
Dily.lift = lift
Dily.rest = rest
Dily.sweep = sweep
Dily.kraken = kraken

return Dily
