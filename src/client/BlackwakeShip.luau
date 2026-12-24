--!strict
-- Kapitanova lod pro prijezd k pristavu (autor 24. 12.: pirat jednou za cas priplave na stred mapy).
-- Asi 130 dilu bez kolize, stavi se jednou u kazdeho klienta. Kde prave je, rika BlackwakeShip.at podle casu lovu,
-- takze ji vsichni vidi na stejnem miste. Mistni osy: pocatek na hladine, prid miri dopredu (-Z).
-- Plachty se nadouvaji ve vetru, vlajka a cary vlaji a na palube zije posadka (Namornici): kachna u kormidla,
-- krab u lana a kostlivec v kosi na stezni. Pri plavbe se pred pridi zveda vlna a za zadi zustava pena.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Namornici = require(script.Parent.Namornici)
local Sceny = require(script.Parent.Sceny)

local Ship = {}
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local navy, ink, oak, wine = rgb(27, 38, 65), rgb(20, 15, 34), rgb(114, 55, 33), rgb(81, 18, 45)
local gold, bone, ghost = rgb(255, 186, 36), rgb(224, 240, 197), rgb(34, 253, 199)
local foam = rgb(236, 250, 255)

-- Kotvi vedle hradby pristavu: mimo vsechny tri trate, majaky, boje i skaly (Systems/Kulisy).
-- Pripluje mezerou mezi domovskymi ostrovy.
local STOP = v(-42, Course.SEA, 62)
local FROM = v(-253, Course.SEA, 212)
local HEADING_IN = (STOP - FROM).Unit
local TO_PIER = -v(STOP.X, 0, STOP.Z).Unit
Ship.STOP, Ship.TO_PIER = STOP, TO_PIER
Ship.DECK = cf(0, 6.4, -12) -- kde stoji kapitan
Ship.SCALE = 1.7 -- kolikrat je tu kapitan vetsi nez v clunu

local DEEP = 64 -- tak hluboko se lod schova i se spickou stezne

-- t = spolecny cas pohybu, mood = nalada posadky, way = 0 az 1, jak rychle lod prave pluje
export type Rig = {
	model: Model,
	move: (at: CFrame, t: number, mood: string, way: number) -> (),
	paint: (color: Color3) -> (),
}

-- Plachta z peti nebo tri svislych pruhu. Vitr fouka od zadi, prostredek se vyklene dopredu.
type Sail = { x: number, y: number, z: number, half: number, belly: number, parts: { Part } }
local function belly(s: Sail, x: number, t: number): (number, number)
	local wind = s.belly * (1 + 0.16 * math.sin(t * 1.5) + 0.07 * math.sin(t * 4.1 + x * 0.35))
	local k = x / s.half
	return wind * (1 - k * k), -2 * wind * k / s.half -- vyklenuti a jeho sklon
end

local function spray(p: Part, size: number, life: NumberRange, speed: NumberRange, spread: number, fall: number): ParticleEmitter
	p.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(foam)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed = life, speed
	e.SpreadAngle = Vector2.new(spread, spread)
	e.Acceleration = v(0, -fall, 0)
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-40, 40)
	e.Rate, e.Enabled = 0, false
	e.Parent = p
	return e
end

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
	local sails: { Sail } = {}
	local function sail(y: number, z: number, width: number, height: number, strips: number, deep: number): Sail
		local s: Sail = { x = 0, y = y, z = z, half = width / 2, belly = deep, parts = {} }
		for i = 1, strips do
			-- Sousedni pruhy se kousek prekryvaji, at mezi nimi ve vetru neni skvira
			s.parts[i] = dye(part("Sail", v((i - 0.5) * width / strips - width / 2, y, z), v(width / strips + 0.35, height, 0.55), bone))
		end
		table.insert(sails, s)
		return s
	end
	local main = sail(31, 1.7, 25, 13, 5, 2.6)
	sail(42, 1.9, 16, 6.6, 3, 1.5)
	sail(27, 12.9, 16, 11, 3, 1.9)
	local rags: { { part: Part, x: number, length: number } } = {}
	for i, length in { 3.6, 1.4, 2.8, 0.9, 3.2 } do -- roztrhany spodni okraj
		local x = -10 + (i - 1) * 5
		table.insert(rags, { part = dye(part("Rag", v(x, 24.6 - length / 2, 1.7), v(3.4, length, 0.5), bone)), x = x, length = length })
	end
	-- Lebka se nadouva s prostrednim pruhem plachty
	local emblem = { part("Skull", v(0, 32.4, 1.2), v(6.4, 5, 0.5), ink), part("Jaw", v(0, 29.2, 1.2), v(4, 1.6, 0.5), ink) }
	for _, side in { -1, 1 } do
		table.insert(emblem, dye(part("Socket", v(side * 1.5, 32.6, 0.9), v(1.5, 1.7, 0.3), ghost, nil, true)))
	end
	-- Strazni kos, zerd a vlajka ze ctyr dilu
	part("CrowsNest", v(0, 48.3, 3), v(5, 0.6, 5), oak)
	for _, side in { -1, 1 } do
		part("NestRail", v(side * 2.3, 49.4, 3), v(0.5, 1.7, 5), oak)
		part("NestRail", v(0, 49.4, 3 + side * 2.3), v(4.2, 1.7, 0.5), oak)
	end
	part("FlagPole", v(0, 53, 4.6), v(0.5, 9.4, 0.5), oak)
	local flag: { Part } = {}
	for i = 1, 4 do
		flag[i] = part("Flag", v(0, 55.6, 4.6 + i * 1.5), v(0.3, 3.4 - i * 0.2, 1.6), if i == 2 then bone else ink)
	end
	-- Kormidlo na zadi, sud a dela na palube
	part("Helm", v(-3.4, 14, 11.6), v(0.6, 2.4, 0.6), oak)
	local helm = { part("Wheel", v(-3.4, 15.4, 11.3), v(3, 0.5, 0.4), gold), part("Wheel", v(-3.4, 15.4, 11.3), v(0.5, 3, 0.4), gold) }
	for _, side in { -1, 1 } do
		part("Cannon", v(side * 5.4, 7.4, 6.5), v(3.4, 1.3, 1.3), ink)
		part("Muzzle", v(side * 7.2, 7.4, 6.5), v(0.5, 1.6, 1.6), gold)
	end
	part("Barrel", v(-4.6, 7.6, 1.5), v(2, 2.6, 2), wine)
	-- Lano, za ktere krab taha, vede z paluby k rahnu
	part("Rope", v(4.6, 20, 1), v(0.25, 27, 0.25), bone, rot(0, 0, -0.1))
	-- Vlna pred pridi: s rychlosti se zveda, na kotve lezi pod hladinou
	local swell: { { part: Part, x: number, z: number, i: number, side: number } } = {}
	for _, side in { -1, 1 } do
		for i = 1, 3 do
			local x, z = side * (3.4 + i * 2.5), -24 + i * 5.5
			local p = part("Swell", v(x, -4, z), v(2.8, 2.4 - i * 0.4, 6.4), foam)
			p.Transparency = 0.12
			table.insert(swell, { part = p, x = x, z = z, i = i, side = side })
		end
	end
	local bow = spray(part("BowSpray", v(0, 1, -26), v(9, 1, 3), foam), 5, NumberRange.new(0.6, 1.2), NumberRange.new(9, 18), 38, 26)
	local wake = spray(part("SternWake", v(0, 0.3, 21), v(11, 0.4, 3), foam), 9, NumberRange.new(2.4, 3.8), NumberRange.new(0.05, 0.1), 0, 0)
	wake.Orientation = Enum.ParticleOrientation.VelocityPerpendicular -- pena lezi na hladine

	-- Posadka: kde stoji a jak je natocena vuci lodi
	local crew = {
		{ who = Namornici.novy("kachna", 0.95), at = cf(-3.4, 12.8, 14.6), idle = "klid" },
		{ who = Namornici.novy("krab", 1), at = cf(4.4, 6.4, -1.6) * rot(0, 0.5, 0), idle = "maka" },
		{ who = Namornici.novy("kostlivec", 0.95), at = cf(0, 48.6, 2.8), idle = "klid" },
	}
	model.WorldPivot = CFrame.identity

	local parts: { BasePart }, offsets: { CFrame }, frames: { CFrame } = {}, {}, {}
	local index: { [Instance]: number } = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(offsets, p.CFrame)
			index[p] = #parts
		end
	end
	for _, c in crew do
		c.who.model.Parent = model
		index[c.who.model] = #parts -- dily namornika nasleduji za timto poradim
		for _, p in c.who.dily do
			table.insert(parts, p)
			table.insert(offsets, CFrame.identity)
		end
	end
	local rest = table.clone(offsets)

	-- Zive dily jen prepisi svoji polohu v ramci lodi, posune je spolecny BulkMoveTo
	local function live(t: number, mood: string, way: number)
		for _, s in sails do
			local n = #s.parts
			for i, p in s.parts do
				local x = (i - 0.5) * 2 * s.half / n - s.half
				local out, slope = belly(s, x, t)
				offsets[index[p]] = cf(x, s.y, s.z - out) * rot(0, math.atan(slope), 0)
			end
		end
		for _, r in rags do
			local out = belly(main, r.x, t)
			offsets[index[r.part]] = cf(r.x, 24.7, 1.7 - out) * rot(0.35 * math.sin(t * 3.1 + r.x), 0, 0) * cf(0, -r.length / 2, 0)
		end
		local out = belly(main, 0, t)
		for _, p in emblem do offsets[index[p]] = cf(0, 0, -out) * rest[index[p]] end
		-- Kazdy dalsi dil vlajky navazuje na konec predchoziho
		local joint = cf(0, 55.6, 4.8)
		for i, p in flag do
			joint *= rot(0, (0.1 + i * 0.07) * math.sin(t * 5.2 - i * 0.95), 0)
			offsets[index[p]] = joint * cf(0, 0, 0.75)
			joint *= cf(0, 0, 1.5)
		end
		local steer = rot(0, 0, 0.7 * math.sin(t * 0.8) * (0.3 + way))
		for i, p in helm do offsets[index[p]] = cf(-3.4, 15.4, 11.3 - i * 0.05) * steer end
		for _, w in swell do
			local up = -4.4 + way * (4.6 - w.i * 0.5 + 0.5 * math.sin(t * 6 + w.i * 1.3 + w.side))
			offsets[index[w.part]] = cf(w.x + w.side * 0.5 * way, up, w.z) * rot(0, w.side * -0.34, w.side * 0.35)
		end
		for i, c in crew do
			c.who.spocitat(c.at, t + i * 1.7, if mood == "" then c.idle else mood)
			table.move(c.who.ramy, 1, #c.who.ramy, index[c.who.model] + 1, offsets)
		end
	end
	return {
		model = model,
		move = function(at: CFrame, t: number, mood: string, way: number)
			live(t, mood, way)
			for i, offset in offsets do frames[i] = at * offset end
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
			local on = way > 0.04 and math.abs(at.Y) < 4
			if bow.Enabled ~= on then bow.Enabled, wake.Enabled = on, on end
			if on then bow.Rate, wake.Rate = 10 + 40 * way, 5 + 13 * way end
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

-- Jak rychle lod prave pluje (0 = kotvi, 1 = nejrychleji)
function Ship.way(u: number): number
	if u < 0 or u >= Lov.GONE then return 0 end
	if u < Lov.SAIL then return 1 - u / Lov.SAIL end
	if u < Lov.AWAY then return 0 end
	return math.min(1, 1.6 * (u - Lov.AWAY) / (Lov.GONE - Lov.AWAY))
end

-- Kde je lod v case u od zacatku lovu. nil = na mori zadna neni.
function Ship.at(u: number): CFrame?
	if u < 0 or u >= Lov.GONE then return nil end
	if u < Lov.SAIL then
		-- Vynori se z vody a brzdi k pristavu
		local t = u / Lov.SAIL
		local way = 1 - (1 - t) * (1 - t)
		local deep = -DEEP * (1 - Sceny.ven(u / 1.6))
		return facing(FROM:Lerp(STOP, way) + v(0, deep, 0), turn(yaw(HEADING_IN), yaw(TO_PIER), (t - 0.6) / 0.4))
	elseif u < Lov.AWAY then
		return facing(STOP, yaw(TO_PIER))
	end
	-- Otoci se a potopi se cestou zpatky
	local t = (u - Lov.AWAY) / (Lov.GONE - Lov.AWAY)
	local deep = -DEEP * math.clamp((u - Lov.GONE + 1.8) / 1.8, 0, 1) ^ 2
	return facing(STOP:Lerp(FROM, t * t) + v(0, deep, 0), turn(yaw(TO_PIER), yaw(-HEADING_IN), t / 0.45))
end

return Ship
