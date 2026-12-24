--!strict
-- Kapitanova lod pro prijezd k pristavu (autor 24. 12.: pirat jednou za cas priplave na stred mapy).
-- Asi 50 dilu bez kolize, stavi se jednou u kazdeho klienta. Kde prave je, rika BlackwakeShip.at podle casu lovu,
-- takze ji vsichni vidi na stejnem miste. Mistni osy: pocatek na hladine, prid miri dopredu (-Z).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Sceny = require(script.Parent.Sceny)

local Ship = {}
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local navy, ink, oak, wine = rgb(27, 38, 65), rgb(20, 15, 34), rgb(114, 55, 33), rgb(81, 18, 45)
local gold, bone, ghost = rgb(255, 186, 36), rgb(224, 240, 197), rgb(34, 253, 199)

-- Kotvi vedle hradby pristavu: mimo vsechny tri trate, majaky, boje i skaly (Systems/Kulisy).
-- Pripluje mezerou mezi domovskymi ostrovy.
local STOP = v(-42, Course.SEA, 62)
local FROM = v(-253, Course.SEA, 212)
local HEADING_IN = (STOP - FROM).Unit
local TO_PIER = -v(STOP.X, 0, STOP.Z).Unit
Ship.STOP, Ship.TO_PIER = STOP, TO_PIER
Ship.DECK = cf(0, 6.4, -12) -- kde stoji kapitan
Ship.SCALE = 1.7 -- kolikrat je tu kapitan vetsi nez v clunu

export type Rig = { model: Model, move: (at: CFrame) -> (), paint: (color: Color3) -> () }

function Ship.build(): Rig
	local model = Instance.new("Model")
	model.Name = "BlackwakeShip"
	model.WorldPivot = CFrame.identity
	local dyed: { Part } = {} -- plachty a svetla v barve vzacnosti lovu
	local function part(name: string, pos: Vector3, size: Vector3, color: Color3, angle: CFrame?, glow: boolean?): Part
		local p = Studs.dil(model, name, cf(pos) * (angle or CFrame.identity), size, color)
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		if glow then p.Material = Enum.Material.Neon end
		return p
	end
	local function dye(p: Part): Part
		table.insert(dyed, p)
		return p
	end

	part("Hull", v(0, 0.5, 0), v(12, 6, 36), ink)
	part("Hull", v(0, 4.4, 0), v(14, 3, 38), navy)
	part("Deck", v(0, 6.1, 0), v(13, 0.6, 37), oak)
	part("Bow", v(0, 2.2, -21), v(10, 7.4, 7), navy)
	part("BowTip", v(0, 3.6, -26), v(5.6, 5.4, 4), ink)
	part("Bowsprit", v(0, 8, -32), v(1, 1, 14), oak, rot(0.22, 0, 0))
	part("Skull", v(0, 5, -28.6), v(3.6, 3.2, 1.6), bone)
	part("Jaw", v(0, 3, -28.5), v(2.4, 1, 1.4), bone)
	part("Stern", v(0, 8.4, 15.5), v(14.4, 7.4, 8), wine)
	part("SternDeck", v(0, 12.4, 15.5), v(15.4, 0.8, 9), oak)
	part("SternRail", v(0, 13.6, 19.6), v(15.4, 1.8, 0.7), gold)
	for _, side in { -1, 1 } do
		part("Band", v(side * 7.1, 5.5, 0), v(0.5, 0.8, 38.4), gold)
		part("Rail", v(side * 6.7, 7.7, -5), v(0.7, 1.4, 28), oak)
		dye(part("Wake", v(side * 6.3, 0.3, 0), v(0.5, 0.5, 36), ghost, nil, true))
		part("Eye", v(side * 0.8, 5.3, -29.5), v(0.8, 0.9, 0.3), ghost, nil, true)
		for i = 0, 2 do
			dye(part("Gunport", v(side * 7.05, 3.9, -9 + i * 8), v(0.4, 1.5, 1.8), ghost, nil, true))
		end
		dye(part("Window", v(side * 3.6, 9.2, 19.6), v(2.4, 2.6, 0.4), ghost, nil, true))
		local lamp = dye(part("Lantern", v(side * 6.4, 15.6, 19.4), v(1.5, 2, 1.5), ghost, nil, true))
		local glow = Instance.new("PointLight")
		glow.Range, glow.Brightness, glow.Shadows = 40, 1.6, false
		glow.Parent = lamp
	end
	-- Hlavni stezen se dvema plachtami a lebkou, zadni s jednou. Kapitan stoji pred nimi.
	part("Mast", v(0, 27, 3), v(1.9, 42, 1.9), oak)
	part("Mast", v(0, 22, 14), v(1.5, 24, 1.5), oak)
	part("Yard", v(0, 38, 3), v(27, 1, 1), oak)
	part("Yard", v(0, 46, 3), v(18, 0.9, 0.9), oak)
	part("Yard", v(0, 33, 14), v(18, 0.9, 0.9), oak)
	dye(part("Sail", v(0, 31, 1.7), v(25, 13, 0.6), bone))
	dye(part("Sail", v(0, 42, 1.9), v(16, 6.6, 0.6), bone))
	dye(part("Sail", v(0, 27, 12.9), v(16, 11, 0.6), bone))
	for i, length in { 3.6, 1.4, 2.8, 0.9, 3.2 } do -- roztrhany spodni okraj
		dye(part("Rag", v(-10 + (i - 1) * 5, 24.6 - length / 2, 1.7), v(3.4, length, 0.5), bone))
	end
	part("Skull", v(0, 32.4, 1.2), v(6.4, 5, 0.5), ink)
	part("Jaw", v(0, 29.2, 1.2), v(4, 1.6, 0.5), ink)
	for _, side in { -1, 1 } do
		dye(part("Socket", v(side * 1.5, 32.6, 0.9), v(1.5, 1.7, 0.3), ghost, nil, true))
	end
	part("Flag", v(3.4, 47.2, 3), v(6, 3.2, 0.3), ink)
	model.WorldPivot = CFrame.identity

	local parts: { BasePart }, offsets: { CFrame }, frames: { CFrame } = {}, {}, {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(offsets, p.CFrame)
		end
	end
	return {
		model = model,
		move = function(at: CFrame)
			for i, offset in offsets do frames[i] = at * offset end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end,
		paint = function(color: Color3)
			for _, p in dyed do
				p.Color = if p.Material == Enum.Material.Neon then color else color:Lerp(bone, 0.35)
				local glow = p:FindFirstChildOfClass("PointLight")
				if glow then glow.Color = color end
			end
		end,
	}
end

local function facing(at: Vector3, angle: number): CFrame
	return cf(at) * rot(0, angle, 0)
end

-- Uhel, pri kterem prid (-Z) miri danym smerem
local function yaw(direction: Vector3): number
	return math.atan2(-direction.X, -direction.Z)
end

local function turn(from: number, to: number, t: number): number
	local delta = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + delta * Sceny.hladce(t)
end

-- Kde je lod v case u od zacatku lovu. nil = na mori zadna neni.
function Ship.at(u: number): CFrame?
	if u < 0 or u >= Lov.GONE then return nil end
	if u < Lov.SAIL then
		-- Vynori se z vody a brzdi k pristavu
		local t = u / Lov.SAIL
		local way = 1 - (1 - t) * (1 - t)
		local deep = -54 * (1 - Sceny.ven(u / 1.6))
		return facing(FROM:Lerp(STOP, way) + v(0, deep, 0), turn(yaw(HEADING_IN), yaw(TO_PIER), (t - 0.6) / 0.4))
	elseif u < Lov.AWAY then
		return facing(STOP, yaw(TO_PIER))
	end
	-- Otoci se a potopi se cestou zpatky
	local t = (u - Lov.AWAY) / (Lov.GONE - Lov.AWAY)
	local deep = -54 * math.clamp((u - Lov.GONE + 1.8) / 1.8, 0, 1) ^ 2
	return facing(STOP:Lerp(FROM, t * t) + v(0, deep, 0), turn(yaw(TO_PIER), yaw(-HEADING_IN), t / 0.45))
end

return Ship
