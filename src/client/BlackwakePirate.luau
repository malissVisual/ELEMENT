--!strict
-- Kapitan je lokalni loutka. Jeho polohu pri honicce urcuje server, kamera i klouby jsou jen obraz.
-- Ve svetovem modelu lekacky se pouzije stejna hlava, celist, hak i papousek.
local Studs = require(game:GetService("ReplicatedStorage").Shared.Studs)
local Pirate = {}
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, pi = math.sin, math.cos, math.pi
local ink, tar, navy = rgb(20, 15, 34), rgb(42, 30, 48), rgb(27, 38, 65)
local coat, wine, red = rgb(153, 26, 60), rgb(81, 18, 45), rgb(243, 47, 54)
local bone, shadow, tooth = rgb(224, 240, 197), rgb(146, 174, 146), rgb(255, 247, 215)
local gold, brass, oak = rgb(255, 186, 36), rgb(175, 95, 31), rgb(114, 55, 33)
local ice, ghost, lime = rgb(154, 224, 234), rgb(34, 253, 199), rgb(144, 227, 53)

local function group(parent: Instance?, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.WorldPivot = CFrame.identity
	m.Parent = parent
	return m
end

local function block(parent: Instance, name: string, pos: Vector3, size: Vector3, color: Color3, angle: CFrame?, studs: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	if studs then Studs.povrch(p) end
	p.Size, p.Color = size, color
	p.CFrame = cf(pos) * (angle or CFrame.identity)
	p.Parent = parent
	return p
end

-- Hruba latka a vystouple stehy jsou skutecny relief. Zaber smrti ho vidi i ve ViewportFrame.
local function patch(parent: Model, center: Vector3, angle: number, color: Color3)
	local basis = cf(center) * rot(0, 0, angle)
	block(parent, "Patchwork", center, v(0.94, 0.73, 0.07), color, rot(0, 0, angle)).Material = Enum.Material.Fabric
	for i = -1, 1 do
		local stitch = basis * cf(i*0.28, 0.32, -0.06)
		block(parent, "Stitch", stitch.Position, v(0.066, 0.25, 0.066), tooth, rot(0, 0, angle - 0.25))
	end
end

local function gnawedLeg(leg: Model)
	leg.Name = "GnawedLeg"
	local tilt = rot(0, 0, -0.2)
	block(leg, "TornPants", v(0, -0.5, 0), v(1.47, 1.15, 1.65), navy, nil, true)
	-- Nerovny dolni okraj nohavice, zub a dva suky na konci okousane holene.
	for j, length in {0.76, 0.35, 0.15, 0.52, 0.91} do
		block(leg, "Rip", v((j-3)*0.29, -1.02 - length/2, -0.57), v(0.29, length, 0.49), if j%2 == 0 then tar else navy)
	end
	block(leg, "Shin", v(-0.15, -1.87, 0.02), v(0.53, 1.76, 0.58), bone, tilt).Material = Enum.Material.Sand
	block(leg, "Knuckle", v(-0.62, -2.54, 0.04), v(0.56, 0.6, 0.74), tooth, tilt)
	block(leg, "Knuckle", v(-0.09, -2.69, -0.06), v(0.61, 0.57, 0.71), bone, rot(0, 0, 0.3))
	block(leg, "SharkTooth", v(-0.58, -1.31, -0.87), v(0.32, 0.43, 0.17), tooth, rot(0, 0, 0.73))
	block(leg, "Crack", v(-0.15, -2.08, -0.31), v(0.09, 0.42, 0.09), shadow, rot(0, 0, 0.52))
end

-- Vsechny obliny jsou protahle SpecialMesh. Obycejny Part typu Ball by z nich udelal koule.
local function oval(parent: Model, name: string, pos: Vector3, size: Vector3, color: Color3, angle: CFrame?): Part
	local p = block(parent, name, pos, size, color, angle)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function headPieces(model: Model)
	local head = group(model, "Captain")
	local jaw = group(model, "Jaw")
	local pupils = group(model, "EvilEye")
	local hat = group(model, "Tricorn")
	local skin, blush, ash = rgb(221, 161, 162), rgb(174, 89, 106), rgb(106, 56, 76)
	local black, abyss = rgb(19, 9, 21), rgb(6, 3, 10)
	local ivory = rgb(255, 244, 224)
	-- Hlava ma povrch elipsoidu. Skvrny i slzy sleduji zakriveni lice.
	oval(head, "SaltSkin", v(0, 1.9, 0), v(5.3, 5.54, 4.74), skin)
	local function mark(x: number, y: number, width: number, height: number, color: Color3, roll: number)
		local z = -2.37 * math.sqrt(math.max(0.01, 1 - (x/2.65)^2 - ((y-1.9)/2.77)^2))
		local n = v(x/2.65^2, (y-1.9)/2.77^2, z/2.37^2).Unit
		local at = v(x,y,z) + n*0.018
		oval(head, "Stain", at, v(width,height,0.075), color, CFrame.lookAt(Vector3.zero,n) * rot(0,0,roll))
	end
	local eyes: {Part} = {}
	for i, s in {-1,1} do
		-- Usiska, prouzek morskych ras a zlata nausnice.
		oval(head, "Ear", v(s*2.81,2.45,0.08), v(1.75,0.75,0.88), skin, rot(0,0,-s*0.48))
		oval(head, "InnerEar", v(s*2.88,2.36,-0.23), v(1.3,0.42,0.31), blush, rot(0,0,-s*0.48))
		oval(head, "Fluke", v(s*3.48,1.99,0.14), v(0.38,0.89,0.51), ash, rot(0,0,s*0.24))
		for j = 1,3 do
			oval(head, "Kelp", v(s*(2.49-j*0.16),1.1 + j*0.16,j*0.52), v(0.54,3.55+j*0.3,0.81), if j==2 then navy else ink, rot(-0.2,0,s*0.19))
		end
		-- Siroke ocnice bez oboci. Maly zorni bod se hybe oddelene od belma.
		local x, y = 1.17*s, if i == 1 then 2.22 else 2.13
		local tilt = rot(0, -s*0.23, 0)
		oval(head, "Bruise", v(x,y,-1.92), v(2.36,2.46,0.74), ash, tilt)
		oval(head, "Socket", v(x,y,-2.05), v(2.16,2.23,0.91), black, tilt)
		oval(head, "Lid", v(x,y,-2.27), v(1.88,1.98,0.73), abyss, tilt)
		local sclera = oval(head, "Sclera", v(x,y,-2.41), v(1.58,1.68,0.97), ivory)
		sclera.Reflectance = 0.09
		eyes[i] = sclera
		oval(pupils, "Iris", v(x,y,-2.895), v(0.335,0.345,0.08), abyss)
		oval(pupils, "Glint", v(x-0.058,y+0.078,-2.943), v(0.076,0.076,0.055), ivory).Material = Enum.Material.Neon
		-- Cerny dehet steka z ocnic, pruhy jsou ruzne dlouhe.
		for j = 1,3 do
			local size = if j == i then 1.0 else 0.62 - 0.08*j
			mark(s*(1.09+j*0.22),1.53 - size*0.42,0.17-j*0.026,size,if j == i then black else ash,0.09*s)
		end
		oval(head, "Nostril", v(s*0.155,1.12,-2.29), v(0.18,0.29,0.14), black, rot(0,0,s*0.35))
	end
	for i = 1,10 do
		local a = i * math.pi/5
		block(head, "Earring", v(3.12+0.31*cos(a),1.66+0.41*sin(a),-0.18), v(0.13,0.29,0.15), gold, rot(0,0,a))
	end
	-- Nepravidelna pigmentace, opakovatelna i po respawnu.
	local rng = Random.new(741)
	for i = 1,28 do
		local x = rng:NextNumber(-2.2, 2.2)
		local y = rng:NextNumber(2.94,3.95)
		if (x/2.65)^2 + ((y-1.9)/2.77)^2 < 0.93 then
			mark(x,y,rng:NextNumber(0.06,0.25),rng:NextNumber(0.07,0.26),skin:Lerp(blush,rng:NextNumber(0.2,0.65)),i)
		end
	end
	-- Usmev je oblouk pres celou tvar. Spodni rada zubu patri pohyblive celisti.
	oval(head, "Chin", v(0,-0.12,-0.84), v(3.15,1.74,2.37), blush)
	for j = -9,9 do
		local q = j/9
		local x, z = 2.1*q, -2.28+0.75*q*q
		local top, bottom = 0.61+0.66*q*q, -0.39+1.59*q*q
		local slope = rot(0,-0.58*q,0) * rot(0,0,0.77*q)
		local center = v(x,(top+bottom)/2,z)
		oval(head, "Lip", center, v(0.62,top-bottom+0.3,0.56), rgb(103,31,56), slope)
		oval(head, "Grin", center-v(0,0,0.1), v(0.59,top-bottom+0.14,0.55), abyss, slope)
		if math.abs(j) <= 7 then
			local len = (1-0.64*q*q) * (if math.abs(j)==5 then 0.64 else rng:NextNumber(0.25,0.44))
			local tilt = slope * rot(0,0,rng:NextNumber(-0.16,0.16))
			oval(head, "Fang", v(x,top-len*0.45,z-0.385), v(0.17,len,0.17), if j==-3 then gold else tooth, tilt)
			if j ~= -2 and j ~= 4 then
				oval(jaw, "Fang", v(x,bottom+0.11,z-0.36), v(0.16,0.27-0.12*q*q,0.16), bone, tilt)
			end
		end
	end
	oval(jaw, "ChinBraid", v(0,-0.93,-1.31), v(0.68,1.05,0.72), navy)
	block(jaw, "BraidGold", v(0,-1.27,-1.36), v(0.56,0.23,0.58), gold)
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 5, 0.72, rgb(255, 133, 139)
	light.Parent = eyes[1]
	-- Tricorn se zvednutymi rohy, perem a lebkou.
	block(hat, "Scarf", v(0, 2.85, 0), v(4.29, 0.71, 3.48), red, rot(0, 0, -0.035)).Material = Enum.Material.Fabric
	block(hat, "Brim", v(0, 3.25, 0), v(6.6, 0.45, 4), ink, nil, true)
	block(hat, "Crown", v(0, 4.12, 0), v(3.95, 1.54, 3.5), navy).Material = Enum.Material.Fabric
	block(hat, "CrownGold", v(0, 4.9, 0), v(3.87, 0.22, 3.46), gold).Material = Enum.Material.CorrodedMetal
	patch(hat, v(2.6, 4.01, -1.99), 0.28, rgb(77, 89, 107))
	for i, x in {-2.86, -2.45, -1.85, 1.62} do
		block(hat, "Chip", v(x, 3.27, -2.02), v(0.22, i*0.072, 0.06), brass, rot(0, 0, i*0.3))
	end
	for _, s in {-1, 1} do
		local tilt = rot(0, 0, s*0.34)
		block(hat, "Wing", v(2.27*s, 3.91, -0.3), v(2.53, 1.1, 3.21), navy, tilt, true)
		block(hat, "Braid", v(2.13*s, 4.48, -0.32), v(2.67, 0.23, 3.35), gold, tilt)
		block(hat, "Crossbones", v(0, 3.98, -1.93), v(2.67, 0.19, 0.22), bone, rot(0, 0, s*0.43))
		block(hat, "Socket", v(0.25*s, 4.22, -2.25), v(0.22, 0.29, 0.13), ink)
	end
	block(hat, "JollyRoger", v(0, 4.23, -2.1), v(1.1, 0.85, 0.25), tooth)
	block(hat, "Fang", v(0, 3.71, -2.1), v(0.66, 0.28, 0.25), tooth)
	for i = 1, 3 do
		block(hat, "Plume", v(-2 - 0.4*i, 4.45 + 0.58*i, 0.35), v(1.34 - i*0.2, 0.98, 0.7), if i == 3 then gold else red, rot(0, 0, 0.4 + i*0.16))
	end
	hat:ScaleTo(1.17)
	return head, jaw, pupils, eyes, light, hat
end

local function bodyPieces(model: Model)
	local torso = group(model, "Coat")
	block(torso, "Jacket", v(0, 1.38, 0), v(3.7, 3.27, 2.35), coat).Material = Enum.Material.Fabric
	block(torso, "Hump", v(-1.02, 2.53, 1.13), v(2.63, 2.65, 1.81), wine, rot(-0.24, 0, 0.31), true)
	patch(torso, v(-1.48, 1.34, -1.29), -0.22, wine)
	for i = 1, 3 do
		block(torso, "Button", v(1.41, 0.74+i*0.52, -1.32), v(0.23, 0.24, 0.17), gold)
		block(torso, "Rib", v(0.08, 0.86 + i*0.27, -1.36), v(1.27-i*0.09, 0.14, 0.21), bone, rot(0, 0, -0.12))
	end
	block(torso, "Vest", v(0, 1.75, -1.2), v(1.7, 2.4, 0.16), ink)
	block(torso, "Cravat", v(0, 2.51, -1.32), v(0.91, 1.26, 0.33), bone)
	block(torso, "Belt", v(0, 0.43, 0), v(4.12, 0.76, 2.66), tar).Material = Enum.Material.Fabric
	block(torso, "Buckle", v(0, 0.43, -1.38), v(1.02, 0.78, 0.25), gold)
	block(torso, "Clasp", v(0, 0.43, -1.53), v(0.58, 0.36, 0.11), ink)
	local arms, legs = {} :: {Model}, {} :: {Model}
	for i, s in {-1, 1} do
		block(torso, "Lapel", v(1.05*s, 1.93, -1.29), v(0.34, 2.55, 0.3), gold, rot(0, 0, -s*0.22))
		block(torso, "Tail", v(s*1.09, -0.72, 1.41), v(1.96, 2.52, 0.51), wine, rot(-0.3, 0, s*0.15), true)
		local leg = group(model, "Leg")
		legs[i] = leg
		if i == 1 then
			gnawedLeg(leg)
		else
			block(leg, "Breeches", v(0, -0.72, 0), v(1.37, 1.61, 1.55), navy, nil, true)
			block(leg, "Cuff", v(0, -1.56, 0), v(1.55, 0.47, 1.68), brass)
			block(leg, "Boot", v(0, -2.22, 0), v(1.48, 1.37, 1.64), tar)
			block(leg, "Toe", v(0, -2.68, -0.43), v(1.54, 0.65, 2.23), ink, nil, true)
		end
		local arm = group(model, "Arm")
		arms[i] = arm
		block(arm, "Sleeve", v(0, -0.93, 0), v(1.25, 2.64, 1.59), wine, nil, true)
		block(arm, "Epaulette", v(0, 0.32, 0), v(1.52, 0.57, 1.78), gold, nil, true)
		block(arm, "Cuff", v(0, -2.07, 0), v(1.5, 0.55, 1.77), gold)
		if i == 1 then
			block(arm, "Pauldron", v(-0.22, 0.48, 0), v(2.15, 1.31, 2.17), brass, rot(0, 0, -0.17)).Material = Enum.Material.CorrodedMetal
			for j = 1, 3 do
				block(arm, "Barnacle", v(-1.15+j*0.39, 0.71-j*0.12, -1.14), v(0.39, 0.4, 0.27), shadow, rot(0, 0, j))
				block(arm, "Pit", v(-1.15+j*0.39, 0.71-j*0.12, -1.29), v(0.21, 0.18, 0.07), navy)
			end
			block(arm, "Chain", v(0, -1.44, 0), v(1.43, 0.35, 1.7), ink, rot(0, 0, -0.13)).Material = Enum.Material.DiamondPlate
			block(arm, "Socket", v(0, -2.65, 0), v(0.86, 0.66, 1.02), ink)
			-- Hak je oblouk ze sedmi kratkych kovovych dilu.
			for j = 0, 6 do
				local a = j * 0.63
				block(arm, "Hook", v(0.78 - 0.78*cos(a), -3 - 0.78*sin(a), 0), v(0.41 - 0.04*j, 0.61, 0.45 - j*0.04), ice, rot(0, 0, a))
			end
		else
			patch(arm, v(0.07, -0.84, -0.84), 0.23, rgb(153, 77, 51))
			block(arm, "Palm", v(0, -2.7, 0), v(1.25, 0.86, 1.34), bone)
			for j = -1, 1 do
				block(arm, "Finger", v(0, -3.4, 0.48*j), v(0.74, 0.85, 0.33), tooth, rot(0, 0, -0.37))
			end
			block(arm, "Thumb", v(-0.69, -2.84, 0), v(0.57, 0.91, 0.76), shadow, rot(0, 0, -0.8))
		end
	end
	local bird = group(model, "Crackers")
	block(bird, "Tail", v(0, -0.35, 0.69), v(0.5, 1.3, 0.5), ghost, rot(-0.7, 0, 0))
	block(bird, "Breast", v(0, 0.34, 0), v(0.92, 0.96, 0.96), lime)
	block(bird, "Head", v(0, 1.13, -0.16), v(1.05, 0.85, 1.13), red)
	block(bird, "Bill", v(0, 1, -0.83), v(0.55, 0.46, 0.69), gold)
	for _, s in {-1, 1} do
		block(bird, "Eye", v(s*0.33, 1.27, -0.76), v(0.21, 0.24, 0.16), ink)
		block(bird, "Wing", v(s*0.48, 0.3, 0.12), v(0.31, 0.94, 0.66), ice, rot(-0.33, 0, 0))
	end
	return torso, arms, legs, bird
end

function Pirate.skiff(): Model
	local boat = group(nil, "GhostSkiff")
	block(boat, "Keel", v(0, 0.39, 0), v(10.8, 1.8, 4.8), navy, nil, true)
	block(boat, "Deck", v(0, 1.42, 0), v(10.8, 0.44, 4.9), oak, nil, true)
	for _, s in {-1, 1} do
		block(boat, "Gunwale", v(0, 1.66, s*2.58), v(11, 0.58, 0.51), gold, nil, true)
		block(boat, "Wake", v(0, 0.46, s*2.49), v(10, 0.29, 0.35), ghost).Material = Enum.Material.Neon
		block(boat, "Prow", v(s*5.92, 1.3, 0), v(2.2, 2.28, 4.94), navy, rot(0, 0, 0.33*s), true)
		block(boat, "Trim", v(s*5.87, 2.43, 0), v(2.65, 0.34, 5), gold, rot(0, 0, 0.33*s))
		block(boat, "Lantern", v(s*6.66, 3.13, 0), v(0.82, 1.12, 0.82), ghost).Material = Enum.Material.Neon
		block(boat, "Hood", v(s*6.66, 3.74, 0), v(1.07, 0.25, 1.07), ink)
	end
	return boat
end

-- scale: kolikrat vetsi ma byt (kapitan na palube lodi musi byt videt z ostrovu)
function Pirate.new(scale: number?)
	local size = scale or 1
	local model = group(nil, "CaptainBlackwake")
	local torso, arms, legs, bird = bodyPieces(model)
	local head, jaw, eye, eyes, light, hat = headPieces(model)
	if size ~= 1 then
		for _, part in {torso, head, jaw, eye, hat, bird, arms[1], arms[2], legs[1], legs[2]} do
			part:ScaleTo(part:GetScale() * size)
		end
	end
	local function pose(at: CFrame, goal: Vector3, time: number, run: number, grab: number, angry: boolean)
		-- Klouby se pocitaji v puvodni velikosti kolem pocatku, na misto je posadi az put
		local base = if size == 1 then at else CFrame.identity
		local target = if size == 1 then goal else at:PointToObjectSpace(goal) / size
		local function put(part: Model, frame: CFrame)
			part:PivotTo(if size == 1 then frame else at * (frame.Rotation + frame.Position * size))
		end
		local phase = time * 14
		local stride = sin(phase) * run
		-- Kratsi krok na okousane noze. Na zdrave bota poradne dupne.
		local lift = 0.1*sin(time*2.3) + 0.38*math.abs(stride) + 0.26*stride
		local hip = base * cf(0, 3.04 + lift, 0)
		local body = hip * rot(-0.12 - run*0.21 - grab*0.12, -stride*0.14, -0.13 + 0.04*sin(time*2.2) + 0.17*stride)
		put(torso, body)
		for i, side in {-1, 1} do
			local swing = side*stride
			put(legs[i], hip * cf(side*0.87, 0, 0) * rot(swing*(if i==1 then 0.61 else 0.98), 0, 0.08*side))
			local reach = if i == 1 then 0.68 else 0.23
			local pitch = reach + 0.16*sin(time*2.4 + i) - swing*0.95
			put(arms[i], body * cf(2.48*side, if i == 1 then 2.85 else 2.41, 0) * rot(pitch + grab*(1.95 - pitch), -side*0.18*grab, side*(0.2 + 0.28*grab)))
		end
		local neck = body * cf(0, 3.87, -0.55)
		local dir = neck:PointToObjectSpace(target)
		local yaw = math.clamp(math.atan2(-dir.X, -dir.Z), -0.68, 0.68)
		local pitch = math.clamp(math.atan2(dir.Y - 1.6, math.max(1, -dir.Z)), -0.5, 0.36)
		local face = neck * rot(pitch + 0.085, yaw, 0.1*cos(time*1.7) + 0.08*grab)
		put(head, face)
		put(hat, face * cf(0, 0.51, 0) * rot(-0.09, 0.08, 0.085))
		put(jaw, face * rot(-0.018 - 0.014*sin(time*5) - 0.088*grab - run*0.032, 0, 0))
		put(eye, face * cf(yaw*0.13, pitch*0.13 + 0.018*sin(time*2.7), 0))
		local eyeColor = if angry then rgb(255, 170, 147) else rgb(255, 244, 224)
		if eyes[1].Color ~= eyeColor then
			for _, sclera in eyes do sclera.Color = eyeColor end
			light.Color = if angry then rgb(255, 28, 17) else rgb(255, 133, 139)
			light.Brightness = if angry then 2.1 else 0.72
		end
		put(bird, body * cf(2.9, 3.23 + 0.28*math.max(0, sin(time*5)), 0.08) * rot(0, 0.25*sin(time*4), -0.17))
	end
	return {model = model, pose = pose, hat = hat}
end

return Pirate
