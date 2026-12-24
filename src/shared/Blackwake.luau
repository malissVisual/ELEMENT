--!strict
-- Tri parkoury u pristavu (24. 12.: "nejaky vic ruzny parkoury pro lepsi vajicka"). Stejna mapa pro server
-- (doskoky a odmena), klienta (pohyb plosin, sipka, kapitan) i stavbu modelu. Jen vypocty, zadne instance.
-- Pohyblive plosiny pocita ciste funkce casu (Blackwake.place). Obe strany pouzivaji workspace:GetServerTimeNow().
local Config = require(script.Parent.Config)
local Molo = require(script.Parent.Molo)

local Blackwake = {}
Blackwake.SEA = Config.MORE.HLADINA
Blackwake.GRAB_TIME = 0.85
Blackwake.LUNGE_TIME = 0.42
Blackwake.DECK = 28 -- kdo je tak blizko stredu mola, uz neni na trati
Blackwake.CRUMBLE = 0.85 -- sekund, nez se drolici plosina utrhne
Blackwake.CRUMBLE_BACK = 3.2 -- sekund od doslapnuti, nez je zase zpatky
Blackwake.FUSE = 0.55 -- sekund mezi doslapnutim na delo a vystrelem

local SEA = Blackwake.SEA

export type Move = { by: Vector3, period: number, phase: number }
export type Blink = { period: number, phase: number, on: number }
export type Pad = {
	kind: string,
	top: Vector3, -- stred horni plochy v klidu
	size: Vector3,
	angle: number,
	exit: Vector3?, -- lavka: kde z ni hrac schazi
	move: Move?, -- plosina jezdi sem a tam
	blink: Blink?, -- plosina mizi a objevuje se
	crumble: boolean?, -- plosina se po doslapnuti utrhne
	bounce: number?, -- rychlost odrazu vzhuru
	launch: number?, -- delo: sekund letu na dalsi plosinu
}
export type Sweep = { center: Vector3, length: number, period: number, arms: number }
export type Course = {
	id: string,
	egg: string, -- druh vejce v cili
	theme: Color3, -- barva praporu a doplnku
	glow: Color3, -- barva luceren
	heading: number, -- smer trati: mistni +X je (cos, 0, -sin)
	forward: Vector3,
	start: Vector3, -- kde hrac po smrti nebo vyhre stoji na mole
	pads: { Pad },
	finish: Vector3,
	prize: Vector3,
	check: number?, -- plosina, od ktere se po smrti pokracuje
	sweep: Sweep?,
	low: Vector3,
	high: Vector3,
	watch: (position: Vector3) -> Vector3, -- kde prave krouzi kapitanuv clun
}

type Extra = { move: Move?, blink: Blink?, crumble: boolean?, bounce: number?, launch: number?, angle: number? }

local function pad(kind: string, x: number, z: number, height: number, width: number, depth: number, extra: Extra?): Pad
	local e: Extra = extra or {}
	return {
		kind = kind, top = Vector3.new(x, SEA + height, z), size = Vector3.new(width, 0.65, depth), angle = e.angle or 0,
		move = e.move, blink = e.blink, crumble = e.crumble, bounce = e.bounce, launch = e.launch,
	}
end

local function slide(x: number, y: number, z: number, period: number, phase: number): Move
	return { by = Vector3.new(x, y, z), period = period, phase = phase }
end

local function ghost(period: number, phase: number, on: number): Blink
	return { period = period, phase = phase, on = on }
end

-- Prkna se na lomech prekryvaji. Jejich tops jsou ve stejne vysce, bez neviditelnych schodu.
local function plank(x: number, z: number, x2: number, z2: number, width: number): Pad
	local length = Vector2.new(x2 - x, z2 - z).Magnitude
	local p = pad("Plank", (x+x2)/2, (z+z2)/2, 5.2, length + 1.1, width)
	p.angle = math.atan2(z - z2, x2 - x)
	p.exit = Vector3.new(x2, p.top.Y, z2)
	return p
end

-- Plosina na kruhu kolem stezne: uhel ve stupnich (0 = +X, 90 = +Z), mistni +X miri od stezne ven
local MAST = Vector3.new(64, SEA, 84)
Blackwake.MAST = MAST
local function ring(kind: string, degrees: number, radius: number, height: number, side: number, extra: Extra?): Pad
	local a = math.rad(degrees)
	local p = pad(kind, MAST.X + math.cos(a) * radius, MAST.Z + math.sin(a) * radius, height, side, side, extra)
	p.angle = -a
	return p
end

local function course(id: string, egg: string, theme: Color3, glow: Color3, heading: number, pads: { Pad }, prize: number, watch: (Vector3) -> Vector3, check: number?, sweep: Sweep?): Course
	local forward = Vector3.new(math.cos(heading), 0, -math.sin(heading))
	local low, high = pads[1].top, pads[1].top
	for _, p in pads do
		low, high = low:Min(p.top), high:Max(p.top)
	end
	local dock, finish = pads[1].top, pads[#pads].top
	local start = dock - forward * 19
	return {
		id = id, egg = egg, theme = theme, glow = glow, heading = heading, forward = forward, pads = pads,
		start = Vector3.new(start.X, Molo.STRED.Position.Y, start.Z),
		finish = finish, prize = finish + forward * prize, check = check, sweep = sweep, watch = watch,
		low = low - Vector3.one * 26, high = high + Vector3.one * 26,
	}
end

-- 1) Puvodni trat. Dve kachny od 24. 12. plavou do stran.
local RUN: { Pad } = {
	pad("Dock",    35,   0, 2.35, 11, 10),
	pad("Crate",   46,   0, 2.8,   7,  7),
	pad("Barrel",  55,  -4, 3.65,  6,  6),
	pad("Barrel",  64,  -8, 4.45,  6,  6),
	pad("Beam",    73,  -5, 5.2,   6,  5.5),
	plank(75, -5, 87, 1.5, 2.65),
	plank(87, 1.5, 98, -6, 2.25),
	plank(98, -6, 109, -1, 1.95),
	pad("Raft",   111,  -1, 5.2,   6,  6),
	pad("Duck",   121,   3, 3.4,   6,  6, { move = slide(0, 0, 3.5, 5, 0) }),
	pad("Duck",   131,   1, 3.95,  5.5,  5.5, { move = slide(0, 0, 3.5, 5, 0.25) }),
	pad("Crate",  140,  -3, 4.85,  5,  5),
	pad("Cannon", 150,  -8, 5.9,   5,  5),
	pad("Beam",   160,  -5, 6.6,   6,  3),
	pad("Barrel", 170,   0, 5.3,   4.6, 4.6),
	pad("Mast",   179,   5, 6.3,   4,  4),
	pad("Shark",  189,   1, 4.8,   5,  5),
	pad("Cove",   201,  -2, 4.55, 13, 14),
}

-- 2) Laguna: meduzy vyhazuji hrace na koralove sloupy, bubliny mizi, rejnoci a zelvy vozi.
local LAGOON: { Pad } = {
	pad("Dock",    -35,   -7.6, 2.35, 11, 8, { angle = math.pi }),
	pad("Turtle",  -47.5, -6.5, 2.8,  6.5, 6.5, { angle = math.pi }),
	pad("Turtle",  -57,   -6,   3.2,  7, 7, { move = slide(0, 0, 4, 5, 0), angle = math.pi }),
	pad("Clam",    -66,   -9,   3.8,  6, 6, { crumble = true, angle = math.pi }),
	pad("Jelly",   -75,   -9,   3.4,  7, 7, { bounce = 80 }),
	pad("Coral",   -85.5, -6,   15,   7, 7),
	pad("Bubble",  -94.5, -3,   15.6, 5.5, 5.5, { blink = ghost(4.6, 0, 0.7) }),
	pad("Bubble", -103,   -7,   16.4, 5.5, 5.5, { blink = ghost(4.6, 0.65, 0.7) }),
	pad("Coral",  -111.5, -10,  16,   5, 5),
	pad("Manta",  -124,   -8,   14.6, 7, 6, { move = slide(5.5, 0, 0, 6, 0), angle = math.pi }),
	pad("Jelly",  -139.5, -5,   9,    7, 7, { bounce = 70 }),
	pad("Jelly",  -150.5, -9,   10,   7, 7, { bounce = 70 }),
	pad("Jelly",  -161,   -4,   12,   7, 7, { bounce = 74 }),
	pad("Coral",  -171.5, -8,   20,   6, 6),
	pad("Bubble", -179.5, -11,  20.6, 5.5, 5.5, { blink = ghost(4.2, 0.2, 0.68) }),
	pad("Clam",   -188,   -8,   19.4, 5.5, 5.5, { crumble = true, angle = math.pi }),
	pad("Manta",  -197,   -7,   17.6, 7, 6, { move = slide(0, 0, 4, 5, 0.5), angle = math.pi }),
	pad("Cove",   -211,   -6,   5,   13, 14, { angle = math.pi }),
}

-- 3) Vrak v chapadlech krakena: delo vystreli hrace na trosky, pak se stoupa ve spirale kolem stezne.
-- Uprostred je paluba s ohnem (odtud se po smrti pokracuje) a dve chapadla, ktera se musi preskakovat.
local HEADING = -math.atan2(0.596, 0.803)
local CLIMB: { Pad } = {
	pad("Dock",    28.1,  20.9, 2.35, 11, 8.5, { angle = HEADING }),
	pad("Barrel",  37.6,  29.6, 3.2,  6, 6),
	pad("Raft",    42.6,  38,   3.6,  6.5, 6.5, { move = slide(3.2, 0, -1.8, 5, 0) }),
	pad("Barrel",  46.8,  46.8, 4.6,  6, 6),
	pad("Mortar",  51,    55.4, 5.4,  7, 7, { launch = 0.85 }),
	ring("Hull",   245, 15.5, 16, 8),
	ring("Rotten", 284, 16, 19, 5.2, { crumble = true }),
	ring("Spar",   322, 16, 22, 4.6),
	ring("Ghost",  360, 16, 25, 5.2, { blink = ghost(4.6, 0, 0.7) }),
	ring("Yard",    37, 15.5, 28, 5.4, { move = slide(-1.3, 0, 1.8, 4.6, 0) }),
	pad("Rest", MAST.X, MAST.Z, 31, 17, 17),
	ring("Lift",   201, 15.5, 34, 5.4, { move = slide(0, 1.8, 0, 5, 0) }),
	ring("Ghost",  239, 16, 37, 5.2, { blink = ghost(4.2, 0.1, 0.68) }),
	ring("Rotten", 277, 16, 40, 5.2, { crumble = true }),
	ring("Yard",   315, 16, 43, 5.2, { move = slide(1, 0, 1, 4.2, 0.3) }),
	ring("Ghost",  353, 16, 46, 5, { blink = ghost(4, 0.5, 0.68) }),
	ring("Rotten",  31, 14, 49, 5, { crumble = true }),
	pad("Nest", MAST.X, MAST.Z, 52, 13, 13, { angle = HEADING }),
}

local rgb = Color3.fromRGB
Blackwake.COURSES = {
	course("blackwake", "lava", rgb(214, 45, 59), rgb(68, 247, 195), 0, RUN, 1, function(p)
		-- Kapitan drzi bokem, aby nezakryval pristi doskok a aby se mohl odrazit z lodi.
		return Vector3.new(math.clamp(p.X + 13, 49, 214), SEA + 1.65, 18)
	end),
	course("lagoon", "blesk", rgb(255, 104, 196), rgb(98, 236, 255), math.pi, LAGOON, 1, function(p)
		return Vector3.new(math.clamp(p.X - 13, -224, -62), SEA + 1.65, -26)
	end),
	course("kraken", "led", rgb(126, 62, 176), rgb(255, 196, 74), HEADING, CLIMB, 2.4, function(p)
		-- Na cestu k vraku pluje clun po boku hrace, kolem stezne krouzi kousek pred nim
		local flat = (p - MAST) * Vector3.new(1, 0, 1)
		local away = flat.Magnitude
		local a = math.atan2(flat.Z, flat.X) + 0.75
		local round = MAST + Vector3.new(math.cos(a), 0, math.sin(a)) * 26
		local beside = Vector3.new(math.max(p.X, 40) + 19, SEA, p.Z - 4)
		local at = round:Lerp(beside, math.clamp((away - 30) / 14, 0, 1))
		return Vector3.new(at.X, SEA + 1.65, at.Z)
	end, 11, { center = Vector3.new(MAST.X, SEA + 31, MAST.Z), length = 10.5, period = 5.2, arms = 2 }),
} :: { Course }

function Blackwake.find(id: string): Course?
	for _, c in Blackwake.COURSES do
		if c.id == id then return c end
	end
	return nil
end

-- Trat, jejiz brana je k bodu nejbliz, a vzdalenost k ni
function Blackwake.nearest(p: Vector3): (Course, number)
	local best, distance = Blackwake.COURSES[1], math.huge
	for _, c in Blackwake.COURSES do
		local d = ((c.pads[1].top - p) * Vector3.new(1, 0, 1)).Magnitude
		if d < distance then best, distance = c, d end
	end
	return best, distance
end

-- Kde je horni plocha plosiny v case t
function Blackwake.place(p: Pad, t: number): CFrame
	local at = p.top
	local m = p.move
	if m then at += m.by * math.sin(2 * math.pi * ((t / m.period + m.phase) % 1)) end
	return CFrame.new(at) * CFrame.Angles(0, p.angle, 0)
end

function Blackwake.velocity(p: Pad, t: number): Vector3
	local m = p.move
	if not m then return Vector3.zero end
	local w = 2 * math.pi / m.period
	return m.by * (w * math.cos(2 * math.pi * ((t / m.period + m.phase) % 1)))
end

-- Mizejici plosina: 1 = pevna, mezi 0 a 1 = prave bledne (jeste drzi), 0 = neni
function Blackwake.solid(p: Pad, t: number): number
	local b = p.blink
	if not b then return 1 end
	local u = (t / b.period + b.phase) % 1
	if u >= b.on then return 0 end
	return math.clamp((b.on - u) * b.period / 0.8, 0.05, 1)
end

-- Uhel prvniho chapadla na palube v case t
function Blackwake.sweepAngle(s: Sweep, t: number): number
	return 2 * math.pi * ((t / s.period) % 1)
end

-- Bod na podrazkach postavy
function Blackwake.feet(h: Humanoid, root: BasePart): Vector3
	local leg = if h.RigType == Enum.HumanoidRigType.R6 then 2 else 0
	return root.Position - Vector3.new(0, root.Size.Y / 2 + h.HipHeight + leg, 0)
end

-- Jsou chodidla nad plosinou? Vraci i vysku nad ni.
function Blackwake.over(p: Pad, t: number, feet: Vector3, margin: number): (boolean, number)
	local at = Blackwake.place(p, t):PointToObjectSpace(feet)
	return math.abs(at.X) <= p.size.X / 2 + margin and math.abs(at.Z) <= p.size.Z / 2 + margin, at.Y
end

-- Kam hrac z domova pripluje: predni cast mola celem k varhanam, vsechny tri brany jsou v zaberu.
-- S trati: na molo pred jeji branu. Rozestup je pro vic hracu najednou.
function Blackwake.arrival(index: number, c: Course?): CFrame
	local row, column = math.floor((index - 1) / 3), (index - 1) % 3 - 1
	if not c then
		local at = Molo.STRED.Position + Vector3.new(column * 4, 4, -17 + row * 4)
		return CFrame.lookAt(at, at + Vector3.zAxis)
	end
	local side = Vector3.new(-c.forward.Z, 0, c.forward.X)
	local at = c.start - c.forward * (row * 3) + side * (column * 3) + Vector3.new(0, 4, 0)
	return CFrame.lookAt(at, at + c.forward)
end

-- Po smrti za palubou s ohnem: navrat na ni
function Blackwake.checkpoint(c: Course, index: number): CFrame
	local p = c.pads[c.check or 1]
	local a = index * 2.4
	local at = p.top + Vector3.new(math.cos(a) * 4.6, 4, math.sin(a) * 4.6)
	return CFrame.new(at)
end

return Blackwake
