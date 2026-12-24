--!strict
-- Ryby z kostek pro rybareni (Shared.Ryby). Kazda kouka k -Z, stred ma v pocatku a meri asi dva study.
-- Dily jsou jen na pohled: nekoliduji a nejde je zasahnout. Hybe jimi RybyModel.pohnout (mrskani ocasem).
local Studs = require(script.Parent.Studs)

local RybyModel = {}

type Kostka = { x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3, ocas: boolean?, neon: boolean?, naklon: number? }
export type Model3D = { model: Model, dily: { BasePart }, mista: { CFrame }, ocas: { boolean }, kloub: number, delka: number }

local rgb = Color3.fromRGB
local BILA, OKO = rgb(250, 250, 244), rgb(20, 32, 57)

local function k(x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3, ocas: boolean?): Kostka
	return { x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, barva = barva, ocas = ocas }
end

-- Bezna ryba: telo, bricho, hlava, oci, hrbetni a bocni ploutve, ocas ze dvou dilu
local function ryba(w: number, h: number, l: number, telo: Color3, bricho: Color3, ploutev: Color3, navic: { Kostka }?): { Kostka }
	local s = {
		k(0, 0, 0, w, h, l, telo),
		k(0, -h * 0.36, -0.04, w + 0.06, h * 0.34, l * 0.86, bricho),
		k(0, -h * 0.04, -l / 2 - 0.16, w * 0.8, h * 0.68, 0.34, telo),
		k(0, h / 2 + 0.13, l * 0.05, w * 0.3, 0.3, l * 0.5, ploutev),
		k(0, 0, l / 2 + 0.16, w * 0.55, h * 0.45, 0.36, telo, true),
		k(0, 0, l / 2 + 0.48, w * 0.32, h * 1.05, 0.34, ploutev, true),
	}
	for _, strana in { -1, 1 } do
		table.insert(s, k(strana * (w / 2 + 0.03), h * 0.14, -l / 2 + 0.1, 0.1, 0.26, 0.26, BILA))
		table.insert(s, k(strana * (w / 2 + 0.07), h * 0.14, -l / 2 + 0.06, 0.08, 0.15, 0.15, OKO))
		table.insert(s, k(strana * (w / 2 + 0.14), -h * 0.12, 0.05, 0.3, 0.12, 0.4, ploutev))
	end
	for _, d in navic or {} do
		table.insert(s, d)
	end
	return s
end

-- Svisly pruh pres telo
local function pruh(z: number, sirka: number, w: number, h: number, barva: Color3): Kostka
	return k(0, 0, z, w + 0.1, h + 0.06, sirka, barva)
end

local function zarici(d: Kostka): Kostka
	d.neon = true
	return d
end

local PODOBY: { [string]: { Kostka } } = {
	sardinka = ryba(0.42, 0.56, 1.5, rgb(142, 172, 204), rgb(236, 242, 246), rgb(92, 122, 158), {
		k(0, 0.16, 0.02, 0.48, 0.1, 1.3, rgb(74, 104, 142)),
	}),
	makrela = ryba(0.52, 0.68, 1.8, rgb(38, 126, 142), rgb(226, 238, 230), rgb(24, 86, 104), {
		pruh(-0.45, 0.14, 0.42, 0.68, rgb(20, 72, 92)), pruh(-0.05, 0.14, 0.42, 0.68, rgb(20, 72, 92)), pruh(0.35, 0.14, 0.42, 0.68, rgb(20, 72, 92)),
	}),
	platys = {
		-- Placka: obe oci nahore
		k(0, 0, 0, 1.5, 0.3, 1.5, rgb(206, 172, 116)), k(0, -0.04, 0, 1.9, 0.18, 1.1, rgb(176, 138, 88)),
		k(0, -0.12, 0, 1.3, 0.14, 1.7, rgb(246, 232, 200)), k(0, 0, -0.86, 0.9, 0.26, 0.3, rgb(206, 172, 116)),
		k(-0.24, 0.22, -0.6, 0.24, 0.2, 0.24, BILA), k(0.24, 0.22, -0.6, 0.24, 0.2, 0.24, BILA),
		k(-0.24, 0.3, -0.63, 0.13, 0.1, 0.13, OKO), k(0.24, 0.3, -0.63, 0.13, 0.1, 0.13, OKO),
		k(0.4, 0.17, 0.2, 0.26, 0.06, 0.26, rgb(150, 110, 66)), k(-0.35, 0.17, 0.42, 0.22, 0.06, 0.22, rgb(150, 110, 66)),
		k(0, 0, 0.92, 0.5, 0.22, 0.4, rgb(206, 172, 116), true), k(0, 0, 1.24, 0.95, 0.16, 0.32, rgb(150, 110, 66), true),
	},
	klaun = ryba(0.6, 0.86, 1.36, rgb(255, 128, 44), rgb(255, 154, 72), rgb(240, 96, 30), {
		pruh(-0.42, 0.2, 0.6, 0.86, BILA), pruh(0.12, 0.24, 0.6, 0.86, BILA), k(0, 0, 1.0, 0.36, 0.42, 0.1, BILA, true),
	}),
	fugu = ryba(1.2, 1.16, 1.24, rgb(246, 206, 82), rgb(255, 246, 214), rgb(232, 150, 52), {
		k(0.4, 0.68, -0.3, 0.14, 0.24, 0.14, rgb(196, 140, 52)), k(-0.4, 0.68, -0.3, 0.14, 0.24, 0.14, rgb(196, 140, 52)),
		k(0.42, 0.68, 0.34, 0.14, 0.24, 0.14, rgb(196, 140, 52)), k(-0.42, 0.68, 0.34, 0.14, 0.24, 0.14, rgb(196, 140, 52)),
		k(0.7, -0.3, 0.2, 0.24, 0.14, 0.14, rgb(196, 140, 52)), k(-0.7, -0.3, 0.2, 0.24, 0.14, 0.14, rgb(196, 140, 52)),
		k(0, -0.14, -0.82, 0.36, 0.22, 0.12, rgb(236, 120, 110)),
	}),
	chnapal = ryba(0.64, 1.0, 1.8, rgb(236, 82, 62), rgb(255, 178, 96), rgb(186, 44, 66), {
		k(0, 0.74, -0.24, 0.16, 0.24, 0.3, rgb(255, 178, 96)), k(0, 0.2, 0.02, 0.7, 0.16, 1.5, rgb(255, 128, 74)),
	}),
	uhor = {
		k(0, 0.12, -1.0, 0.44, 0.44, 0.7, rgb(78, 78, 160)), k(0.1, 0.02, -0.45, 0.42, 0.42, 0.6, rgb(66, 64, 142)),
		k(-0.08, -0.02, 0.1, 0.4, 0.4, 0.62, rgb(78, 78, 160)), k(0.08, 0, 0.64, 0.36, 0.36, 0.6, rgb(66, 64, 142), true),
		k(0, 0.02, 1.16, 0.26, 0.5, 0.56, rgb(150, 142, 232), true), k(0, 0.36, -0.2, 0.12, 0.2, 1.5, rgb(150, 142, 232)),
		k(-0.24, 0.2, -1.16, 0.08, 0.2, 0.2, rgb(255, 238, 150)), k(0.24, 0.2, -1.16, 0.08, 0.2, 0.2, rgb(255, 238, 150)),
		zarici(k(0, 0.36, -1.0, 0.2, 0.06, 0.2, rgb(214, 226, 255))), zarici(k(0.1, 0.25, -0.45, 0.16, 0.06, 0.16, rgb(214, 226, 255))),
		k(0, -0.04, -1.38, 0.3, 0.2, 0.12, rgb(150, 142, 232)),
	},
	duhovka = ryba(0.56, 0.84, 2.0, rgb(116, 196, 150), rgb(252, 240, 226), rgb(232, 110, 150), {
		pruh(-0.7, 0.2, 0.5, 0.78, rgb(238, 92, 92)), pruh(-0.42, 0.2, 0.5, 0.78, rgb(255, 170, 70)), pruh(-0.14, 0.2, 0.5, 0.78, rgb(255, 224, 92)),
		pruh(0.42, 0.2, 0.5, 0.78, rgb(92, 160, 240)), pruh(0.7, 0.2, 0.5, 0.78, rgb(168, 116, 226)),
	}),
	zlatakoi = ryba(0.68, 0.86, 2.0, rgb(255, 206, 72), rgb(255, 246, 214), rgb(255, 160, 52), {
		k(0.1, 0.4, -0.5, 0.52, 0.14, 0.5, rgb(255, 250, 236)), k(-0.1, 0.4, 0.4, 0.52, 0.14, 0.4, rgb(240, 104, 44)),
		k(-0.22, -0.24, -1.24, 0.08, 0.3, 0.08, rgb(255, 160, 52)), k(0.22, -0.24, -1.24, 0.08, 0.3, 0.08, rgb(255, 160, 52)),
		k(0, 0, 1.72, 0.18, 1.2, 0.3, rgb(255, 224, 140), true),
	}),
	hvezdice = ryba(0.6, 0.9, 1.7, rgb(58, 62, 148), rgb(120, 112, 214), rgb(255, 226, 120), {
		zarici(k(0.3, 0.14, 0.1, 0.12, 0.18, 0.18, rgb(255, 240, 170))), zarici(k(-0.3, 0.14, 0.1, 0.12, 0.18, 0.18, rgb(255, 240, 170))),
		zarici(k(0.3, -0.08, 0.5, 0.12, 0.13, 0.13, rgb(255, 240, 170))), zarici(k(-0.3, -0.08, 0.5, 0.12, 0.13, 0.13, rgb(255, 240, 170))),
		zarici(k(0, 0.82, 0.05, 0.16, 0.34, 0.34, rgb(255, 226, 120))), k(0, 0.72, 0.05, 0.14, 0.14, 0.8, rgb(255, 226, 120)),
	}),
	mecoun = ryba(0.6, 0.76, 2.4, rgb(66, 108, 196), rgb(224, 236, 250), rgb(38, 66, 142), {
		k(0, 0.06, -2.1, 0.12, 0.12, 1.5, rgb(158, 178, 214)), k(0, 0.72, -0.46, 0.16, 0.7, 0.44, rgb(38, 66, 142)),
	}),
	bota = {
		k(0, 0.42, 0.42, 0.66, 1.2, 0.7, rgb(138, 90, 52)), k(0, -0.1, -0.24, 0.68, 0.5, 1.1, rgb(138, 90, 52)),
		k(0, -0.42, -0.06, 0.76, 0.16, 1.72, rgb(66, 46, 38)), k(0, 1.04, 0.42, 0.78, 0.2, 0.82, rgb(176, 124, 76)),
		k(0, 0.2, 0.02, 0.4, 0.08, 0.14, rgb(246, 232, 200)), k(0, 0.42, 0.04, 0.4, 0.08, 0.12, rgb(246, 232, 200)),
		k(0.24, 1.18, 0.4, 0.2, 0.3, 0.2, rgb(74, 168, 88)), k(-0.2, 0.1, -0.7, 0.24, 0.18, 0.24, rgb(236, 120, 110)),
		k(0, 0.12, -0.52, 0.5, 0.06, 0.4, rgb(74, 168, 88)),
	},
	lahev = {
		k(0, 0, 0.2, 0.7, 0.7, 1.2, rgb(118, 206, 170)), k(0, 0, -0.52, 0.44, 0.44, 0.3, rgb(118, 206, 170)),
		k(0, 0, -0.82, 0.32, 0.32, 0.36, rgb(150, 226, 196)), k(0, 0, -1.08, 0.26, 0.26, 0.24, rgb(176, 124, 76)),
		k(0, 0.02, 0.2, 0.74, 0.34, 0.8, rgb(246, 226, 172)), k(0, 0.04, 0.2, 0.78, 0.36, 0.14, rgb(224, 58, 50)),
	},
}

-- krok = zvetseni. Neznamy druh nakresli jako sardinku.
function RybyModel.postavit(rodic: Instance, id: string, misto: CFrame, krok: number): Model3D
	local podoba = PODOBY[id] or PODOBY.sardinka
	local model = Instance.new("Model")
	model.Name = "CaughtFish"
	local r: Model3D = { model = model, dily = {}, mista = {}, ocas = {}, kloub = math.huge, delka = 0 }
	for i, d in podoba do
		local kde = CFrame.new(d.x * krok, d.y * krok, d.z * krok)
		local p = Studs.dil(model, "Fish", misto * kde, Vector3.new(d.sx, d.sy, d.sz) * krok, d.barva)
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		if d.neon then
			p.Material = Enum.Material.Neon
		end
		r.dily[i], r.mista[i], r.ocas[i] = p, kde, d.ocas == true
		if d.ocas then
			r.kloub = math.min(r.kloub, (d.z - d.sz / 2) * krok)
		end
		r.delka = math.max(r.delka, (math.abs(d.z) + d.sz / 2) * krok)
	end
	model.Parent = rodic
	return r
end

-- mrsk = vychyleni ocasu v radianech
function RybyModel.pohnout(r: Model3D, misto: CFrame, mrsk: number)
	local ramy = table.create(#r.dily) :: { CFrame }
	local ohyb = if r.kloub < math.huge then CFrame.new(0, 0, r.kloub) * CFrame.Angles(0, mrsk, 0) * CFrame.new(0, 0, -r.kloub) else CFrame.identity
	for i, kde in r.mista do
		ramy[i] = if r.ocas[i] then misto * ohyb * kde else misto * kde
	end
	workspace:BulkMoveTo(r.dily, ramy, Enum.BulkMoveMode.FireCFrameChanged)
end

return RybyModel
