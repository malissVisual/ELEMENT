--!strict
-- Stejna mapa pro skutecne doskoky, sipku na klientovi a lodku hlidkujici podél trati.
local Config = require(script.Parent.Config)
local Molo = require(script.Parent.Molo)

local Blackwake = {}
Blackwake.SEA = Config.MORE.HLADINA
Blackwake.EGG = "lava"
Blackwake.GRAB_TIME = 0.85
Blackwake.LUNGE_TIME = 0.42
Blackwake.START = Molo.STRED.Position + Vector3.new(16, 0, 0)

export type Pad = { kind: string, top: Vector3, size: Vector3, angle: number, exit: Vector3? }
local function pad(kind: string, x: number, z: number, height: number, width: number, depth: number): Pad
	return {kind = kind, top = Vector3.new(x, Blackwake.SEA + height, z), size = Vector3.new(width, 0.65, depth), angle = 0}
end

-- Prkna se na lomech prekryvaji. Jejich tops jsou ve stejne vysce, bez neviditelnych schodu.
local function plank(x: number, z: number, x2: number, z2: number, width: number): Pad
	local length = Vector2.new(x2 - x, z2 - z).Magnitude
	local p = pad("Plank", (x+x2)/2, (z+z2)/2, 5.2, length + 1.1, width)
	p.angle = math.atan2(z - z2, x2 - x)
	p.exit = Vector3.new(x2, p.top.Y, z2)
	return p
end

Blackwake.PADS = {
	pad("Dock",    35,   0, 2.35, 11, 10),
	pad("Crate",   46,   0, 2.8,   7,  7),
	pad("Barrel",  55,  -4, 3.65,  6,  6),
	pad("Barrel",  64,  -8, 4.45,  6,  6),
	pad("Beam",    73,  -5, 5.2,   6,  5.5),
	plank(75, -5, 87, 1.5, 2.65),
	plank(87, 1.5, 98, -6, 2.25),
	plank(98, -6, 109, -1, 1.95),
	pad("Raft",   111,  -1, 5.2,   6,  6),
	pad("Duck",   121,   4, 3.4,   6,  6),
	pad("Duck",   131,   2, 3.95,  5.5,  5.5),
	pad("Crate",  140,  -3, 4.85,  5,  5),
	pad("Cannon", 150,  -8, 5.9,   5,  5),
	pad("Beam",   160,  -5, 6.6,   6,  3),
	pad("Barrel", 170,   0, 5.3,   4.6, 4.6),
	pad("Mast",   179,   5, 6.3,   4,  4),
	pad("Shark",  189,   1, 4.8,   5,  5),
	pad("Cove",   201,  -2, 4.55, 13, 14),
}
Blackwake.FINISH = Blackwake.PADS[#Blackwake.PADS].top
Blackwake.PRIZE = Blackwake.FINISH + Vector3.new(1, 0, 0)

-- Stejne misto po ceste z domova i po smrti, s rozestupem pro vic hracu.
function Blackwake.arrival(index: number): CFrame
	local start = Blackwake.START + Vector3.new(-4 * math.floor((index - 1) / 3), 4, ((index - 1) % 3 - 1) * 3)
	return CFrame.lookAt(start, Blackwake.PADS[1].top + Vector3.new(0, 3.65, 0))
end

-- Kapitan drzi bokem, aby nezakryval pristi doskok a aby se mohl odrazit z lodi.
function Blackwake.watch(position: Vector3): Vector3
	return Vector3.new(math.clamp(position.X + 13, 49, Blackwake.FINISH.X + 13), Blackwake.SEA + 1.65, 18)
end

return Blackwake
