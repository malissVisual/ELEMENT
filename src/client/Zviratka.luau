--!strict
-- Zviratka z kostek (24. 12.: zivejsi Blossom, Frost a more). Hlidaci hnizd na skalkach (jiskrik, krabik,
-- zabka, ptacek), tucnaci, zelva, delfin, velryba a vazka. Model kouka k -Z, +X ma po pravici.
-- Suchozemci maji pocatek u nohou, morska zvirata ve stredu tela.
-- Nic nekoliduje a nic se neposila. Kdo zviratko vodi, vola kazdy snimek postavit(kde, cas, nalada, sila);
-- mezi naladami se prechazi plynule. Mimo zaber kamery se dily neposouvaji, volat se ma postavit() dal.
local Studs = require(game:GetService("ReplicatedStorage").Shared.Studs)
local Zaber = require(script.Parent.Zaber)

local Zviratka = {}

local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, abs, pi = math.sin, math.cos, math.abs, math.pi

local INK, BILA, KREM = rgb(28, 29, 53), rgb(250, 250, 255), rgb(255, 240, 206)
local ORANZ, ZLUTA, LAVA = rgb(255, 146, 48), rgb(255, 214, 80), rgb(255, 112, 36)
local CEDIC, CEDIC_SVETLY = rgb(72, 60, 68), rgb(98, 82, 88)
local KORAL, KORAL_TMAVY = rgb(255, 118, 128), rgb(226, 84, 104)
local ZELENA, ZELENA_TMAVA, CERVENA = rgb(126, 200, 88), rgb(76, 146, 66), rgb(226, 72, 66)
local NEBESKA, NEBESKA_TMAVA, RUZOVA = rgb(138, 206, 250), rgb(62, 98, 158), rgb(255, 156, 170)
local DELFIN, DELFIN_BRICHO = rgb(92, 158, 216), rgb(222, 240, 250)
local VELRYBA, VELRYBA_HRBET, VELRYBA_BRICHO = rgb(64, 104, 168), rgb(82, 126, 190), rgb(214, 228, 238)

-- Kus tela: cislo kloubu, jmeno, stred, velikost, barva (nebo jmeno barvy z palety), sviti
type Kloub = { rodic: number, osa: Vector3 }
type Vzor = { poza: string, klouby: { Kloub }, kusy: { { any } } }
export type Zviratko = {
	model: Model,
	dily: { BasePart },
	postavit: (kde: CFrame, t: number, nalada: string, sila: number?) -> (),
}

local function k(rodic: number, x: number, y: number, z: number): Kloub
	return { rodic = rodic, osa = v(x, y, z) }
end

-- Suchozemci: 1 telo, 2 hlava, 3 a 4 ruka na -X a +X, 5 ocas, 6 vicka, 7 a 8 noha na -X a +X
local VZORY: { [string]: Vzor } = {
	jiskrik = {
		poza = "zem",
		klouby = { k(0, 0, 0, 0), k(1, 0, 1.4, -1.2), k(1, -1.2, 0.9, -0.9), k(1, 1.2, 0.9, -0.9), k(1, 0, 1.1, 1.6), k(2, 0, 2, -2.9), k(1, -1.2, 0.7, 1.2), k(1, 1.2, 0.7, 1.2) },
		kusy = {
			{ 1, "Body", v(0, 1.05, 0.2), v(2.3, 1.3, 3.2), CEDIC },
			{ 1, "Belly", v(0, 0.55, 0.2), v(1.9, 0.5, 2.8), ORANZ },
			{ 1, "Glow", v(0, 1.72, 0.2), v(0.5, 0.14, 2.6), LAVA, true },
			{ 1, "Spike", v(0, 1.95, -0.6), v(0.5, 0.6, 0.5), ORANZ },
			{ 1, "Spike", v(0, 1.95, 0.7), v(0.5, 0.6, 0.5), ORANZ },
			{ 2, "Head", v(0, 1.8, -2), v(2.5, 1.7, 1.9), CEDIC },
			{ 2, "Snout", v(0, 1.35, -3.05), v(1.7, 0.8, 0.5), CEDIC_SVETLY },
			{ 2, "Smile", v(0, 1.3, -3.32), v(0.9, 0.16, 0.1), INK },
			{ 2, "Horn", v(-0.9, 2.85, -1.6), v(0.45, 0.7, 0.45), ORANZ },
			{ 2, "Horn", v(0.9, 2.85, -1.6), v(0.45, 0.7, 0.45), ORANZ },
			{ 2, "Eye", v(-0.72, 2.05, -2.97), v(0.62, 0.7, 0.12), ZLUTA },
			{ 2, "Eye", v(0.72, 2.05, -2.97), v(0.62, 0.7, 0.12), ZLUTA },
			{ 2, "Pupil", v(-0.64, 2.05, -3.04), v(0.28, 0.5, 0.1), INK },
			{ 2, "Pupil", v(0.64, 2.05, -3.04), v(0.28, 0.5, 0.1), INK },
			{ 6, "Lid", v(-0.72, 2.05, -3), v(0.7, 0.78, 0.26), CEDIC_SVETLY },
			{ 6, "Lid", v(0.72, 2.05, -3), v(0.7, 0.78, 0.26), CEDIC_SVETLY },
			{ 3, "Paw", v(-1.3, 0.45, -1), v(0.6, 0.9, 0.7), CEDIC_SVETLY },
			{ 4, "Paw", v(1.3, 0.45, -1), v(0.6, 0.9, 0.7), CEDIC_SVETLY },
			{ 7, "Paw", v(-1.2, 0.35, 1.2), v(0.7, 0.7, 0.9), CEDIC_SVETLY },
			{ 8, "Paw", v(1.2, 0.35, 1.2), v(0.7, 0.7, 0.9), CEDIC_SVETLY },
			{ 5, "Tail", v(0, 1.2, 2.4), v(1.1, 0.9, 1.6), CEDIC },
			{ 5, "Tail", v(0, 1.9, 3.2), v(0.8, 1.3, 0.8), CEDIC_SVETLY },
			{ 5, "Flame", v(0, 2.8, 3.2), v(1, 0.9, 1), LAVA, true },
			{ 5, "Flame", v(0, 3.4, 3.2), v(0.55, 0.6, 0.55), ZLUTA, true },
		},
	},
	krabik = {
		poza = "zem",
		klouby = { k(0, 0, 0, 0), k(1, 0, 1.9, -0.5), k(1, -1.6, 1.4, -0.4), k(1, 1.6, 1.4, -0.4), k(1, 0, 1, 1), k(2, 0, 3.1, -1), k(1, -1.4, 0.7, 0), k(1, 1.4, 0.7, 0) },
		kusy = {
			{ 1, "Shell", v(0, 1.35, 0), v(3.4, 1.5, 2.3), KORAL },
			{ 1, "Belly", v(0, 0.8, -0.12), v(2.8, 0.6, 2.3), KREM },
			{ 1, "Smile", v(0, 1.35, -1.18), v(1.1, 0.18, 0.1), INK },
			{ 1, "Star", v(0.6, 2.18, 0.3), v(1.3, 0.24, 0.4), ZLUTA },
			{ 1, "Star", v(0.6, 2.18, 0.3), v(0.4, 0.26, 1.3), ZLUTA },
			{ 1, "Spot", v(-0.9, 2.14, 0.4), v(0.6, 0.12, 0.6), KORAL_TMAVY },
			{ 7, "Leg", v(-1.5, 0.35, -0.6), v(0.5, 0.7, 0.5), KORAL_TMAVY },
			{ 7, "Leg", v(-1.5, 0.35, 0.7), v(0.5, 0.7, 0.5), KORAL_TMAVY },
			{ 8, "Leg", v(1.5, 0.35, -0.6), v(0.5, 0.7, 0.5), KORAL_TMAVY },
			{ 8, "Leg", v(1.5, 0.35, 0.7), v(0.5, 0.7, 0.5), KORAL_TMAVY },
			{ 2, "Stalk", v(-0.7, 2.4, -0.6), v(0.32, 0.9, 0.32), KORAL_TMAVY },
			{ 2, "Stalk", v(0.7, 2.4, -0.6), v(0.32, 0.9, 0.32), KORAL_TMAVY },
			{ 2, "Eyeball", v(-0.7, 3.1, -0.6), v(0.9, 0.9, 0.9), BILA },
			{ 2, "Eyeball", v(0.7, 3.1, -0.6), v(0.9, 0.9, 0.9), BILA },
			{ 2, "Pupil", v(-0.64, 3.1, -1.08), v(0.4, 0.5, 0.12), INK },
			{ 2, "Pupil", v(0.64, 3.1, -1.08), v(0.4, 0.5, 0.12), INK },
			{ 6, "Lid", v(-0.7, 3.1, -1.06), v(0.8, 0.8, 0.24), KORAL },
			{ 6, "Lid", v(0.7, 3.1, -1.06), v(0.8, 0.8, 0.24), KORAL },
			{ 3, "Arm", v(-2, 1.2, -0.6), v(0.5, 0.9, 0.5), KORAL_TMAVY },
			{ 3, "Claw", v(-2.2, 0.6, -0.8), v(1.2, 1.1, 1), KORAL },
			{ 3, "Pinch", v(-2.2, 0.36, -1.32), v(0.2, 0.62, 0.1), INK },
			{ 4, "Arm", v(2, 1.2, -0.6), v(0.5, 0.9, 0.5), KORAL_TMAVY },
			{ 4, "Claw", v(2.2, 0.6, -0.8), v(1.2, 1.1, 1), KORAL },
			{ 4, "Pinch", v(2.2, 0.36, -1.32), v(0.2, 0.62, 0.1), INK },
		},
	},
	zabka = {
		poza = "zem",
		klouby = { k(0, 0, 0, 0), k(1, 0, 1.5, -0.6), k(1, -1.2, 1.1, -0.7), k(1, 1.2, 1.1, -0.7), k(1, 0, 1, 1.4), k(2, 0, 2.65, -1.4), k(1, -1.4, 0.9, 0.9), k(1, 1.4, 0.9, 0.9) },
		kusy = {
			{ 1, "Body", v(0, 1, 0.2), v(2.6, 1.5, 2.6), ZELENA },
			{ 1, "Belly", v(0, 0.7, -1), v(2.1, 0.9, 0.4), KREM },
			{ 1, "Moss", v(0, 1.85, 0.6), v(2, 0.3, 1.6), ZELENA_TMAVA },
			{ 1, "Stem", v(0.5, 2.2, 0.8), v(0.34, 0.6, 0.34), KREM },
			{ 1, "Cap", v(0.5, 2.65, 0.8), v(1.1, 0.45, 1.1), CERVENA },
			{ 1, "Spot", v(0.5, 2.9, 0.8), v(0.4, 0.12, 0.4), BILA },
			{ 2, "Head", v(0, 1.85, -0.9), v(2.7, 1.1, 1.9), ZELENA },
			{ 2, "Bulge", v(-0.85, 2.65, -1), v(0.9, 0.7, 0.9), ZELENA },
			{ 2, "Bulge", v(0.85, 2.65, -1), v(0.9, 0.7, 0.9), ZELENA },
			{ 2, "Eye", v(-0.85, 2.65, -1.47), v(0.66, 0.56, 0.12), ZLUTA },
			{ 2, "Eye", v(0.85, 2.65, -1.47), v(0.66, 0.56, 0.12), ZLUTA },
			{ 2, "Pupil", v(-0.8, 2.65, -1.54), v(0.3, 0.44, 0.1), INK },
			{ 2, "Pupil", v(0.8, 2.65, -1.54), v(0.3, 0.44, 0.1), INK },
			{ 2, "Smile", v(0, 1.62, -1.87), v(1.7, 0.16, 0.1), INK },
			{ 2, "Cheek", v(-1.05, 1.86, -1.87), v(0.44, 0.3, 0.1), RUZOVA },
			{ 2, "Cheek", v(1.05, 1.86, -1.87), v(0.44, 0.3, 0.1), RUZOVA },
			{ 6, "Lid", v(-0.85, 2.65, -1.5), v(0.82, 0.64, 0.26), ZELENA_TMAVA },
			{ 6, "Lid", v(0.85, 2.65, -1.5), v(0.82, 0.64, 0.26), ZELENA_TMAVA },
			{ 3, "Arm", v(-1.35, 0.55, -0.9), v(0.6, 1.1, 0.7), ZELENA_TMAVA },
			{ 4, "Arm", v(1.35, 0.55, -0.9), v(0.6, 1.1, 0.7), ZELENA_TMAVA },
			{ 7, "Leg", v(-1.45, 0.65, 0.9), v(0.8, 1.1, 1.5), ZELENA_TMAVA },
			{ 7, "Foot", v(-1.6, 0.15, 0.3), v(0.9, 0.3, 1.6), ZELENA },
			{ 8, "Leg", v(1.45, 0.65, 0.9), v(0.8, 1.1, 1.5), ZELENA_TMAVA },
			{ 8, "Foot", v(1.6, 0.15, 0.3), v(0.9, 0.3, 1.6), ZELENA },
		},
	},
	ptacek = {
		poza = "zem",
		klouby = { k(0, 0, 0, 0), k(1, 0, 2.2, 0), k(1, -0.95, 2, 0.1), k(1, 0.95, 2, 0.1), k(1, 0, 0.8, 0.9), k(2, 0, 3, -0.9), k(1, -0.45, 0.4, 0), k(1, 0.45, 0.4, 0) },
		kusy = {
			{ 1, "Body", v(0, 1.3, 0.1), v(1.8, 2, 1.7), NEBESKA_TMAVA },
			{ 1, "Belly", v(0, 1.15, -0.72), v(1.4, 1.5, 0.3), BILA },
			{ 2, "Head", v(0, 2.85, -0.1), v(1.7, 1.4, 1.5), NEBESKA_TMAVA },
			{ 2, "Face", v(0, 2.8, -0.82), v(1.4, 1.1, 0.2), BILA },
			{ 2, "Beak", v(0, 2.6, -1.35), v(0.6, 0.7, 0.9), ORANZ },
			{ 2, "BeakTip", v(0, 2.55, -1.9), v(0.5, 0.45, 0.3), CERVENA },
			{ 2, "Eye", v(-0.45, 3, -0.95), v(0.26, 0.36, 0.1), INK },
			{ 2, "Eye", v(0.45, 3, -0.95), v(0.26, 0.36, 0.1), INK },
			{ 2, "Tuft", v(0, 3.75, 0.1), v(0.3, 0.6, 0.8), NEBESKA },
			{ 6, "Lid", v(-0.45, 3, -0.94), v(0.4, 0.42, 0.2), NEBESKA },
			{ 6, "Lid", v(0.45, 3, -0.94), v(0.4, 0.42, 0.2), NEBESKA },
			{ 3, "Wing", v(-1.1, 1.2, 0.15), v(0.35, 1.7, 1.4), NEBESKA },
			{ 4, "Wing", v(1.1, 1.2, 0.15), v(0.35, 1.7, 1.4), NEBESKA },
			{ 5, "Tail", v(0, 0.8, 1.2), v(1, 0.35, 0.8), NEBESKA },
			{ 7, "Foot", v(-0.45, 0.15, -0.3), v(0.6, 0.3, 1), ORANZ },
			{ 8, "Foot", v(0.45, 0.15, -0.3), v(0.6, 0.3, 1), ORANZ },
		},
	},
	tucnak = {
		poza = "zem",
		klouby = { k(0, 0, 0, 0), k(1, 0, 2.7, 0), k(1, -1.05, 2.5, 0), k(1, 1.05, 2.5, 0), k(1, 0, 0.5, 0.8), k(2, 0, 3.45, -0.9), k(1, -0.55, 0.4, 0), k(1, 0.55, 0.4, 0) },
		kusy = {
			{ 1, "Body", v(0, 1.55, 0), v(2, 2.5, 1.7), "telo" },
			{ 1, "Belly", v(0, 1.4, -0.78), v(1.5, 2, 0.3), BILA },
			{ 1, "Scarf", v(0, 2.72, 0), v(2.14, 0.42, 1.9), "sala" },
			{ 1, "Scarf", v(0.6, 2.2, -1), v(0.5, 0.9, 0.2), "sala" },
			{ 2, "Head", v(0, 3.5, 0), v(1.8, 1.4, 1.6), "telo" },
			{ 2, "Face", v(0, 3.36, -0.76), v(1.4, 0.95, 0.2), BILA },
			{ 2, "Beak", v(0, 3.2, -1.15), v(0.6, 0.36, 0.7), ORANZ },
			{ 2, "Eye", v(-0.45, 3.55, -0.89), v(0.26, 0.36, 0.1), INK },
			{ 2, "Eye", v(0.45, 3.55, -0.89), v(0.26, 0.36, 0.1), INK },
			{ 2, "Cheek", v(-0.56, 3.12, -0.88), v(0.28, 0.2, 0.08), RUZOVA },
			{ 2, "Cheek", v(0.56, 3.12, -0.88), v(0.28, 0.2, 0.08), RUZOVA },
			{ 6, "Lid", v(-0.45, 3.55, -0.88), v(0.42, 0.44, 0.2), "telo" },
			{ 6, "Lid", v(0.45, 3.55, -0.88), v(0.42, 0.44, 0.2), "telo" },
			{ 3, "Flipper", v(-1.2, 1.6, 0), v(0.3, 1.9, 1), "telo" },
			{ 4, "Flipper", v(1.2, 1.6, 0), v(0.3, 1.9, 1), "telo" },
			{ 5, "Tail", v(0, 0.5, 1), v(0.7, 0.4, 0.6), "telo" },
			{ 7, "Foot", v(-0.55, 0.15, -0.3), v(0.8, 0.3, 1.2), ORANZ },
			{ 8, "Foot", v(0.55, 0.15, -0.3), v(0.8, 0.3, 1.2), ORANZ },
		},
	},
	-- 1 telo, 2 hlava, 3 a 4 predni ploutve, 5 a 6 zadni
	zelva = {
		poza = "zelva",
		klouby = { k(0, 0, 0, 0), k(1, 0, 0.2, -1.9), k(1, -1.5, 0, -1), k(1, 1.5, 0, -1), k(1, -1.2, 0, 1.5), k(1, 1.2, 0, 1.5) },
		kusy = {
			{ 1, "Shell", v(0, 0.35, 0), v(3.4, 1.1, 4), rgb(74, 150, 98) },
			{ 1, "Shell", v(0, 1.05, 0), v(2.4, 0.5, 2.8), rgb(104, 184, 116) },
			{ 1, "Plate", v(0, 1.36, 0), v(1, 0.16, 1.2), rgb(214, 226, 120) },
			{ 1, "Plate", v(-1.1, 0.94, -1.1), v(0.8, 0.14, 0.8), rgb(214, 226, 120) },
			{ 1, "Plate", v(1.1, 0.94, 1.1), v(0.8, 0.14, 0.8), rgb(214, 226, 120) },
			{ 1, "Belly", v(0, -0.3, 0), v(2.8, 0.4, 3.6), KREM },
			{ 2, "Head", v(0, 0.35, -2.7), v(1.4, 1.2, 1.6), rgb(140, 206, 130) },
			{ 2, "Eye", v(-0.72, 0.55, -3), v(0.1, 0.42, 0.42), INK },
			{ 2, "Eye", v(0.72, 0.55, -3), v(0.1, 0.42, 0.42), INK },
			{ 2, "Smile", v(0, 0.1, -3.52), v(0.8, 0.14, 0.1), INK },
			{ 3, "Flipper", v(-2.5, 0, -1.1), v(2.2, 0.28, 1.1), rgb(140, 206, 130) },
			{ 4, "Flipper", v(2.5, 0, -1.1), v(2.2, 0.28, 1.1), rgb(140, 206, 130) },
			{ 5, "Flipper", v(-1.6, 0, 2), v(1, 0.28, 1), rgb(140, 206, 130) },
			{ 6, "Flipper", v(1.6, 0, 2), v(1, 0.28, 1), rgb(140, 206, 130) },
		},
	},
	-- 1 telo, 2 hlava, 3 ocas, 4 ocasni ploutev, 5 a 6 bocni ploutve
	delfin = {
		poza = "skok",
		klouby = { k(0, 0, 0, 0), k(1, 0, 0, -2.2), k(1, 0, 0, 2), k(3, 0, 0, 4.2), k(1, -0.9, -0.6, -1.2), k(1, 0.9, -0.6, -1.2) },
		kusy = {
			{ 1, "Body", v(0, 0, 0), v(2, 2.1, 4.6), DELFIN },
			{ 1, "Belly", v(0, -0.85, -0.2), v(1.7, 0.6, 4.4), DELFIN_BRICHO },
			{ 1, "Fin", v(0, 1.5, 0.4), v(0.4, 1.2, 1.3), DELFIN },
			{ 2, "Head", v(0, 0, -3), v(1.8, 1.8, 1.9), DELFIN },
			{ 2, "Snout", v(0, -0.35, -4.4), v(0.9, 0.7, 1.2), DELFIN },
			{ 2, "Belly", v(0, -0.75, -3.2), v(1.5, 0.5, 1.6), DELFIN_BRICHO },
			{ 2, "Eye", v(-0.92, 0.15, -3.2), v(0.1, 0.4, 0.4), INK },
			{ 2, "Eye", v(0.92, 0.15, -3.2), v(0.1, 0.4, 0.4), INK },
			{ 3, "Tail", v(0, 0, 3.1), v(1.4, 1.4, 2.4), DELFIN },
			{ 4, "Fluke", v(0, 0, 4.8), v(3.4, 0.3, 1.3), DELFIN },
			{ 5, "Flipper", v(-1.5, -0.7, -1.2), v(1.4, 0.26, 0.9), DELFIN },
			{ 6, "Flipper", v(1.5, -0.7, -1.2), v(1.4, 0.26, 0.9), DELFIN },
		},
	},
	velryba = {
		poza = "skok",
		klouby = { k(0, 0, 0, 0), k(1, 0, 0, -8), k(1, 0, 0, 8.6), k(3, 0, 0.4, 17), k(1, -4.6, -2.2, -5), k(1, 4.6, -2.2, -5) },
		kusy = {
			{ 1, "Body", v(0, 0, 0), v(10, 8, 18), VELRYBA },
			{ 1, "Back", v(0, 4.3, 0.6), v(7, 1, 14), VELRYBA_HRBET },
			{ 1, "Belly", v(0, -3.4, -0.6), v(8.4, 2.4, 16.6), VELRYBA_BRICHO },
			{ 1, "Groove", v(-2, -4.62, -2), v(0.5, 0.2, 13), VELRYBA },
			{ 1, "Groove", v(0, -4.62, -2), v(0.5, 0.2, 13), VELRYBA },
			{ 1, "Groove", v(2, -4.62, -2), v(0.5, 0.2, 13), VELRYBA },
			{ 1, "Fin", v(0, 5.4, 5), v(1, 1.6, 2.6), VELRYBA },
			{ 2, "Head", v(0, 0.2, -11.4), v(9, 6.8, 6.4), VELRYBA },
			{ 2, "Jaw", v(0, -3, -11.8), v(8, 1.8, 7), VELRYBA_BRICHO },
			{ 2, "Eye", v(-4.56, -0.8, -10), v(0.2, 1.3, 1.3), BILA },
			{ 2, "Eye", v(4.56, -0.8, -10), v(0.2, 1.3, 1.3), BILA },
			{ 2, "Pupil", v(-4.68, -0.8, -10.2), v(0.2, 0.8, 0.7), INK },
			{ 2, "Pupil", v(4.68, -0.8, -10.2), v(0.2, 0.8, 0.7), INK },
			{ 3, "Tail", v(0, 0.2, 11.8), v(6, 5, 7), VELRYBA },
			{ 3, "Tail", v(0, 0.5, 16), v(3.4, 2.8, 3), VELRYBA_HRBET },
			{ 4, "Fluke", v(0, 0.6, 18.8), v(13, 0.9, 3.8), VELRYBA },
			{ 5, "Flipper", v(-7, -2.6, -5), v(5, 0.8, 2.8), VELRYBA_HRBET },
			{ 6, "Flipper", v(7, -2.6, -5), v(5, 0.8, 2.8), VELRYBA_HRBET },
		},
	},
	-- 1 telo, 2 a 3 kridla
	vazka = {
		poza = "vazka",
		klouby = { k(0, 0, 0, 0), k(1, -0.12, 0.12, -0.2), k(1, 0.12, 0.12, -0.2) },
		kusy = {
			{ 1, "Head", v(0, 0, -0.75), v(0.5, 0.42, 0.4), "telo" },
			{ 1, "Eye", v(-0.22, 0.08, -0.86), v(0.22, 0.26, 0.28), INK },
			{ 1, "Eye", v(0.22, 0.08, -0.86), v(0.22, 0.26, 0.28), INK },
			{ 1, "Body", v(0, 0, -0.2), v(0.36, 0.36, 0.7), "telo" },
			{ 1, "Tail", v(0, 0.02, 0.8), v(0.2, 0.2, 1.4), "sala" },
			{ 2, "Wing", v(-0.95, 0.12, -0.35), v(1.6, 0.05, 0.4), "kridlo" },
			{ 2, "Wing", v(-0.85, 0.12, 0.12), v(1.4, 0.05, 0.36), "kridlo" },
			{ 3, "Wing", v(0.95, 0.12, -0.35), v(1.6, 0.05, 0.4), "kridlo" },
			{ 3, "Wing", v(0.85, 0.12, 0.12), v(1.4, 0.05, 0.36), "kridlo" },
		},
	},
}

-- Suchozemec: cisla pozy, ktera se mezi naladami prolinaji
-- 1 zdvih, 2 predklon, 3 kolebani, 4 otocka, 5 hlava dolu, 6 hlava do strany, 7 naklon hlavy,
-- 8 leva ruka, 9 prava ruka, 10 ocas, 11 vicka (1 = zavrena), 12 krok
local function pozaNaZemi(t: number, nalada: string, p: { number })
	local dech = sin(t * 2.2)
	p[1], p[2], p[3], p[4] = 0.05 * dech, 0, 0.02 * sin(t * 1.3), 0
	p[5], p[6], p[7] = 0.05 * dech, 0.35 * sin(t * 0.6), 0.08 * sin(t * 1.1)
	p[8], p[9], p[10] = 0.12 + 0.05 * dech, 0.12 + 0.05 * dech, 0.35 * sin(t * 3)
	p[11], p[12] = if t % 3.6 > 3.44 then 1 else 0, 0
	if nalada == "spi" then
		p[1], p[2], p[5], p[6], p[7] = -0.12 + 0.07 * sin(t * 1.4), 0.06, 0.34 + 0.05 * sin(t * 1.4), 0, 0.12
		p[8], p[9], p[10], p[11] = 0.05, 0.05, 0.1, 1
	elseif nalada == "mava" then
		p[1], p[3], p[6], p[7] = 0.14 * abs(sin(t * 5.5)), 0.05 * sin(t * 5.5), 0, 0.16 * sin(t * 5.5)
		p[9], p[10] = 2.35 + 0.45 * sin(t * 11), 0.5 * sin(t * 9)
	elseif nalada == "radost" then
		local u = (t % 1.7) / 0.62
		p[1], p[4] = 1.1 * abs(sin(t * 6)), if u < 1 then 2 * pi * u * u * (3 - 2 * u) else 0
		p[5], p[6], p[7] = -0.2, 0, 0.12 * sin(t * 6)
		p[8], p[9], p[10] = 2.3 + 0.35 * sin(t * 13), 2.3 - 0.35 * sin(t * 13), 0.6 * sin(t * 12)
	elseif nalada == "skok" then
		p[5], p[6], p[8], p[9] = -0.25, 0, 1.9, 1.9
	elseif nalada == "chuze" then
		p[1], p[3], p[6] = 0.1 * abs(sin(t * 9)), 0.17 * sin(t * 9), 0
		p[8], p[9], p[12] = 0.5 + 0.15 * sin(t * 9), 0.5 - 0.15 * sin(t * 9), sin(t * 9)
	elseif nalada == "klouze" then
		-- Na brise: telo lezi dopredu, hlava se zvedne, ploutve vesluji
		p[1], p[2], p[3], p[5], p[6] = 0.85, 1.42, 0.05 * sin(t * 7), -1.05, 0
		p[8], p[9] = 0.7 + 0.35 * sin(t * 10), 0.7 + 0.35 * sin(t * 10)
	elseif nalada == "leti" then
		p[1], p[2], p[6] = 0.25 * sin(t * 3), 0.2, 0
		p[8], p[9] = 1.4 + 0.75 * sin(t * 22), 1.4 + 0.75 * sin(t * 22)
	elseif nalada == "ukazuje" then
		p[1], p[6], p[7] = 0.3 * abs(sin(t * 5)), 0, 0.1 * sin(t * 5)
		p[8], p[9], p[10] = 1.2 + 0.25 * sin(t * 10), 1.2 + 0.25 * sin(t * 10), 0.5 * sin(t * 10)
	end
end

local function kloubyNaZemi(p: { number }, m: number, ven: { CFrame })
	ven[1] = cf(0, p[1] * m, 0) * rot(0, p[4], 0) * rot(-p[2], 0, p[3])
	ven[2] = rot(-p[5], p[6], p[7])
	ven[3] = rot(0, 0, -p[8])
	ven[4] = rot(0, 0, p[9])
	ven[5] = rot(0, p[10], 0)
	ven[6] = cf(0, 0, 0.45 * (1 - p[11]) * m) -- otevrena vicka jsou schovana v hlave
	ven[7] = rot(0.7 * p[12], 0, 0)
	ven[8] = rot(-0.7 * p[12], 0, 0)
end

-- druh = klic ve VZORY, paleta = barvy pojmenovanych kusu (telo, sala, kridlo)
function Zviratka.nove(druh: string, meritko: number, paleta: { [string]: Color3 }?): Zviratko
	local vzor = VZORY[druh]
	local m = meritko
	local model = Instance.new("Model")
	model.Name = "Critter"
	local dily: { BasePart }, od: { CFrame }, kloub: { number }, ramy: { CFrame } = {}, {}, {}, {}
	for i, kus in vzor.kusy do
		local barva: Color3 = if typeof(kus[5]) == "string" then (if paleta and paleta[kus[5]] then paleta[kus[5]] else INK) else kus[5]
		local p = Studs.dil(model, kus[2], CFrame.identity, kus[4] * m, barva)
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		if kus[6] then
			p.Material = Enum.Material.Neon
		elseif math.min(kus[4].X, kus[4].Y, kus[4].Z) < 0.5 then
			p.Material = Enum.Material.SmoothPlastic
		end
		dily[i], kloub[i], ramy[i] = p, kus[1], CFrame.identity
		od[i] = cf((kus[3] - vzor.klouby[kus[1]].osa) * m)
	end
	-- Klouby vzhledem k rodici v zakladnim postoji
	local spoj: { CFrame } = {}
	for i, kl in vzor.klouby do
		spoj[i] = cf((kl.osa - (if kl.rodic > 0 then vzor.klouby[kl.rodic].osa else Vector3.zero)) * m)
	end
	local natoceni: { CFrame }, svet: { CFrame } = {}, {}
	local cil: { number }, ted: { number } = {}, {}
	local minule = -1
	-- Koule, do ktere se zviratko vejde v kazde poze (i s poskokem)
	local polomer = 0
	for _, kus in vzor.kusy do
		polomer = math.max(polomer, (kus[3].Magnitude + kus[4].Magnitude / 2) * m)
	end
	polomer = polomer * 1.2 + 1.2 * m
	local naposled: Vector3? = nil -- kde stoji dily

	local function postavit(kde: CFrame, t: number, nalada: string, sila: number?)
		-- Prvni krok probehne vzdy. Stare misto se hlida taky: jinak by tam po otoceni kamery zustal stat.
		local kamera = workspace.CurrentCamera
		if naposled and kamera and not Zaber.vidi(kamera, kde.Position, polomer) and not Zaber.vidi(kamera, naposled, polomer) then
			minule = -1 -- po navratu do zaberu rovnou cela nalada, bez prolnuti
			return
		end
		naposled = kde.Position
		local s = sila or 1
		if vzor.poza == "zem" then
			pozaNaZemi(t, nalada, cil)
			-- Prolnuti s minulou pozou. Otocka se neprolina: jinak by se zviratko odtacelo zpatky.
			local u = if minule < 0 then 1 else 1 - math.exp(-14 * math.clamp(t - minule, 0, 0.2))
			minule = t
			for i, c in cil do
				local bylo = ted[i] or c
				ted[i] = if i == 4 then c else bylo + (c - bylo) * u
			end
			kloubyNaZemi(ted, m, natoceni)
		elseif vzor.poza == "zelva" then
			-- Zaber obema prednimi ploutvemi naraz, zadni kormidluji
			local z = sin(t * 2.6) * s
			natoceni[1] = rot(0.05 * z, 0, 0.05 * sin(t * 1.1))
			natoceni[2] = rot(0.08 * sin(t * 1.3), 0.25 * sin(t * 0.8), 0)
			natoceni[3] = rot(0, 0.45 * cos(t * 2.6) * s, -0.55 * z)
			natoceni[4] = rot(0, -0.45 * cos(t * 2.6) * s, 0.55 * z)
			natoceni[5] = rot(0, 0.3 * z, 0)
			natoceni[6] = rot(0, 0.3 * z, 0)
		elseif vzor.poza == "skok" then
			-- sila = prohnuti: kladne = hlava i ocas dolu (vrchol oblouku), zaporne = nahoru
			natoceni[1] = CFrame.identity
			natoceni[2] = rot(-0.3 * s, 0, 0)
			natoceni[3] = rot(0.35 * s + 0.12 * sin(t * 9), 0, 0)
			natoceni[4] = rot(0.35 * s + 0.25 * sin(t * 9 - 0.8), 0, 0)
			natoceni[5] = rot(0, 0, 0.35 + 0.25 * sin(t * 5))
			natoceni[6] = rot(0, 0, -0.35 - 0.25 * sin(t * 5))
		else
			local mavnuti = 0.55 * sin(t * 46)
			natoceni[1] = CFrame.identity
			natoceni[2] = rot(0, 0, -0.15 - mavnuti)
			natoceni[3] = rot(0, 0, 0.15 + mavnuti)
		end
		for i, kl in vzor.klouby do
			svet[i] = (if kl.rodic > 0 then svet[kl.rodic] else kde) * spoj[i] * natoceni[i]
		end
		for i, o in od do
			ramy[i] = svet[kloub[i]] * o
		end
		workspace:BulkMoveTo(dily, ramy, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return { model = model, dily = dily, postavit = postavit }
end

return Zviratka
