--!strict
-- Mali namornici (24. 12.: vic zivota kolem lovu vajec): kachna, krab a kostlivec z kostek s vystupky.
-- Slouzi jako posadka kapitanovy lodi (BlackwakeShip) i jako prodavaci a hlidka v pristavu
-- (Controllers/PristavZivot). Model kouka k -Z, pocatek ma u nohou. Nic nekoliduje a nic se neposila.
-- Kdo je hybe, vola spocitat() a dily posune sam (najednou s ostatnimi), nebo postavit().
local Studs = require(game:GetService("ReplicatedStorage").Shared.Studs)

local Namornici = {}

local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, abs = math.sin, math.abs
local INK, ZLUTA, ORANZOVA = rgb(28, 29, 53), rgb(255, 209, 44), rgb(255, 108, 27)
local CERVENA, KOST, MOSAZ = rgb(214, 45, 59), rgb(255, 245, 215), rgb(255, 170, 35)
local TYRKYS, BILA, MODRA = rgb(68, 247, 195), rgb(250, 250, 255), rgb(46, 92, 160)

-- Kus tela: cislo kloubu (1 telo, 2 hlava, 3 ruka na -X, 4 ruka na +X), jmeno, stred, velikost, barva, sviti
type Kus = { any }
type Vzor = { osy: { Vector3 }, kusy: { Kus } }
export type Namornik = {
	model: Model,
	dily: { BasePart },
	ramy: { CFrame }, -- kam dily patri, plni spocitat()
	spocitat: (kde: CFrame, t: number, nalada: string) -> (),
	postavit: (kde: CFrame, t: number, nalada: string) -> (),
}

local VZORY: { [string]: Vzor } = {
	kachna = {
		osy = { Vector3.zero, v(0, 2.5, -0.8), v(-1.6, 2.2, 0.2), v(1.6, 2.2, 0.2) },
		kusy = {
			{ 1, "Body", v(0, 1.6, 0.2), v(3, 2.3, 3.6), ZLUTA },
			{ 1, "Shirt", v(0, 1.1, 0.2), v(3.14, 0.5, 3.74), MODRA },
			{ 1, "Shirt", v(0, 2, 0.2), v(3.14, 0.5, 3.74), MODRA },
			{ 1, "Tail", v(0, 2.3, 2.3), v(1.6, 1, 1), ZLUTA },
			{ 1, "Foot", v(-0.8, 0.2, -0.3), v(1, 0.4, 1.5), ORANZOVA },
			{ 1, "Foot", v(0.8, 0.2, -0.3), v(1, 0.4, 1.5), ORANZOVA },
			{ 2, "Head", v(0, 3.7, -1), v(2.5, 2.3, 2.3), ZLUTA },
			{ 2, "Bill", v(0, 3.3, -2.6), v(1.8, 0.6, 1.1), ORANZOVA },
			{ 2, "Bandana", v(0, 4.6, -1), v(2.7, 0.6, 2.5), CERVENA },
			{ 2, "Knot", v(1.5, 4.5, 0), v(0.7, 0.7, 0.7), CERVENA },
			{ 2, "Eye", v(-0.75, 4, -2.18), v(0.5, 0.7, 0.12), INK },
			{ 2, "Eye", v(0.75, 4, -2.18), v(0.5, 0.7, 0.12), INK },
			{ 3, "Wing", v(-1.75, 1.4, 0.3), v(0.5, 1.7, 2), MOSAZ },
			{ 4, "Wing", v(1.75, 1.4, 0.3), v(0.5, 1.7, 2), MOSAZ },
		},
	},
	krab = {
		osy = { Vector3.zero, v(0, 2.4, -0.6), v(-1.9, 1.8, -0.4), v(1.9, 1.8, -0.4) },
		kusy = {
			{ 1, "Shell", v(0, 1.7, 0), v(4, 1.8, 2.7), CERVENA },
			{ 1, "Belly", v(0, 1.15, -0.15), v(3.4, 0.8, 2.7), ORANZOVA },
			{ 1, "Mouth", v(0, 1.75, -1.38), v(1.5, 0.35, 0.12), INK },
			{ 1, "Leg", v(-1.7, 0.45, -0.8), v(0.6, 0.9, 0.6), ORANZOVA },
			{ 1, "Leg", v(1.7, 0.45, -0.8), v(0.6, 0.9, 0.6), ORANZOVA },
			{ 1, "Leg", v(-1.7, 0.45, 0.9), v(0.6, 0.9, 0.6), ORANZOVA },
			{ 1, "Leg", v(1.7, 0.45, 0.9), v(0.6, 0.9, 0.6), ORANZOVA },
			{ 2, "Stalk", v(-0.8, 2.9, -0.7), v(0.35, 0.9, 0.35), CERVENA },
			{ 2, "Stalk", v(0.8, 2.9, -0.7), v(0.35, 0.9, 0.35), CERVENA },
			{ 2, "Eyeball", v(-0.8, 3.6, -0.7), v(0.9, 0.9, 0.9), BILA },
			{ 2, "Eyeball", v(0.8, 3.6, -0.7), v(0.9, 0.9, 0.9), BILA },
			{ 2, "Eye", v(-0.75, 3.6, -1.18), v(0.4, 0.5, 0.12), INK },
			{ 2, "Eye", v(0.75, 3.6, -1.18), v(0.4, 0.5, 0.12), INK },
			{ 2, "Hat", v(0, 3, 0.6), v(2.2, 0.8, 1.5), BILA },
			{ 2, "Hat", v(0, 3.8, 0.6), v(2.7, 0.9, 1.9), BILA },
			{ 3, "Arm", v(-2.3, 1.4, -0.6), v(0.6, 1.1, 0.6), ORANZOVA },
			{ 3, "Claw", v(-2.4, 0.4, -0.7), v(1.2, 1.4, 1.1), CERVENA },
			{ 4, "Arm", v(2.3, 1.4, -0.6), v(0.6, 1.1, 0.6), ORANZOVA },
			{ 4, "Claw", v(2.4, 0.4, -0.7), v(1.2, 1.4, 1.1), CERVENA },
		},
	},
	kostlivec = {
		osy = { Vector3.zero, v(0, 3.3, 0), v(-1.15, 3, 0), v(1.15, 3, 0) },
		kusy = {
			{ 1, "Leg", v(-0.5, 0.7, 0), v(0.45, 1.4, 0.5), KOST },
			{ 1, "Leg", v(0.5, 0.7, 0), v(0.45, 1.4, 0.5), KOST },
			{ 1, "Belt", v(0, 1.55, 0), v(1.6, 0.5, 0.9), CERVENA },
			{ 1, "Spine", v(0, 2.3, 0.1), v(0.45, 1.4, 0.45), KOST },
			{ 1, "Rib", v(0, 2.25, 0), v(1.6, 0.3, 0.9), KOST },
			{ 1, "Rib", v(0, 2.85, 0), v(1.9, 0.35, 1), KOST },
			{ 2, "Skull", v(0, 4.2, 0), v(2, 1.7, 1.8), KOST },
			{ 2, "Jaw", v(0, 3.25, -0.15), v(1.3, 0.4, 1.3), KOST },
			{ 2, "Socket", v(-0.48, 4.25, -0.9), v(0.55, 0.65, 0.1), INK },
			{ 2, "Socket", v(0.48, 4.25, -0.9), v(0.55, 0.65, 0.1), INK },
			{ 2, "EyeGlow", v(-0.48, 4.25, -0.97), v(0.22, 0.25, 0.08), TYRKYS, true },
			{ 2, "EyeGlow", v(0.48, 4.25, -0.97), v(0.22, 0.25, 0.08), TYRKYS, true },
			{ 2, "Bandana", v(0, 5.1, 0), v(2.2, 0.6, 2), MODRA },
			{ 3, "Arm", v(-1.15, 2.1, 0), v(0.4, 1.7, 0.4), KOST },
			{ 3, "Hand", v(-1.15, 1.1, 0), v(0.6, 0.5, 0.6), KOST },
			{ 4, "Arm", v(1.15, 2.1, 0), v(0.4, 1.7, 0.4), KOST },
			{ 4, "Hand", v(1.15, 1.1, 0), v(0.6, 0.5, 0.6), KOST },
		},
	},
}

-- Klouby v case t. Ruka visi dolu: kladne otoceni kolem Z ji zveda do strany +X, kolem X dopredu (-Z).
local function klouby(vzor: Vzor, m: number, t: number, nalada: string, vysledek: { CFrame })
	local skok, naklon, natoceni, krouti = 0.05 * sin(t * 2.2), 0, 0.1 * sin(t * 0.7), 0.03 * sin(t * 1.3)
	local kyv, uklon = 0.05 * sin(t * 2.2 + 0.6), 0.25 * sin(t * 0.55)
	local leva, prava = v(0, 0, -0.12 - 0.05 * sin(t * 2.2)), v(0, 0, 0.12 + 0.05 * sin(t * 2.2))
	if nalada == "mava" then
		prava = v(0, 0, 2.45 + 0.45 * sin(t * 9))
		krouti = 0.08 * sin(t * 4.5)
		skok += 0.12 * abs(sin(t * 4.5))
	elseif nalada == "radost" then
		skok = 1.1 * abs(sin(t * 6))
		prava, leva = v(0, 0, 2.5 + 0.35 * sin(t * 12)), v(0, 0, -2.5 + 0.35 * sin(t * 12))
		kyv = -0.2
	elseif nalada == "strach" then
		-- Klepe se a ruce ma pred ocima
		krouti = 0.05 * sin(t * 38)
		naklon, kyv = 0.14, 0.2
		prava, leva = v(2.1 + 0.06 * sin(t * 31), 0, -0.3), v(2.1 + 0.06 * sin(t * 29), 0, 0.3)
	elseif nalada == "maka" then
		-- Taha za lano: predklon, zaklon
		local tah = sin(t * 3.4)
		naklon = -0.12 + 0.2 * tah
		prava, leva = v(1.35 + 0.45 * tah, 0, 0), v(1.35 - 0.45 * tah, 0, 0)
		uklon = 0
	end
	local telo = cf(0, skok * m, 0) * rot(-naklon, natoceni, krouti)
	vysledek[1] = telo
	vysledek[2] = telo * cf(vzor.osy[2] * m) * rot(-kyv, uklon, 0)
	vysledek[3] = telo * cf(vzor.osy[3] * m) * rot(leva.X, 0, leva.Z)
	vysledek[4] = telo * cf(vzor.osy[4] * m) * rot(prava.X, 0, prava.Z)
end

function Namornici.novy(druh: string, meritko: number): Namornik
	local vzor = VZORY[druh]
	local model = Instance.new("Model")
	model.Name = "Sailor"
	local dily: { BasePart }, od: { CFrame }, kloub: { number }, ramy: { CFrame } = {}, {}, {}, {}
	for i, k in vzor.kusy do
		local p = Studs.dil(model, k[2], CFrame.identity, k[4] * meritko, k[5])
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		if k[6] then
			p.Material = Enum.Material.Neon
		end
		dily[i], kloub[i], ramy[i] = p, k[1], CFrame.identity
		od[i] = cf((k[3] - vzor.osy[k[1]]) * meritko)
	end
	local ted: { CFrame } = {}
	local function spocitat(kde: CFrame, t: number, nalada: string)
		klouby(vzor, meritko, t, nalada, ted)
		for i, o in od do
			ramy[i] = kde * ted[kloub[i]] * o
		end
	end
	return {
		model = model,
		dily = dily,
		ramy = ramy,
		spocitat = spocitat,
		postavit = function(kde: CFrame, t: number, nalada: string)
			spocitat(kde, t, nalada)
			workspace:BulkMoveTo(dily, ramy, Enum.BulkMoveMode.FireCFrameChanged)
		end,
	}
end

return Namornici
