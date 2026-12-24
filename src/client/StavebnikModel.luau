--!strict
-- Stavebnik (zadani autora 24. 12.: "at tam jde nejaky stavebnik"): kostkovy panacek ve stylu mazlicku se zlutou
-- helmou, laclem, opaskem a kladivem. Jen model a jeho postoj; co dela, ridi Controllers/Stavebnik.
-- Pocatek je na zemi mezi chodidly, diva se k -Z, vysoky je asi 3,9 studu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)

local StavebnikModel = {}

StavebnikModel.VYSKA = 3.9

local rgb = Color3.fromRGB
local KUZE = rgb(246, 198, 160)
local KOSILE = rgb(238, 226, 200)
local LACL = rgb(62, 98, 164)
local HELMA = rgb(250, 200, 54)
local HELMA_LEM = rgb(226, 170, 34)
local OPASEK = rgb(112, 74, 46)
local BOTY = rgb(78, 54, 40)
local VLASY = rgb(120, 76, 44)
local TMAVA = rgb(34, 36, 48)
local ZLATA = rgb(255, 214, 92)
local DREVO = rgb(176, 122, 74)
local OCEL = rgb(150, 160, 176)

-- cast tela, jmeno, stred a velikost od pocatku, barva
type Popis = { cast: string, jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3 }
local function d(cast: string, jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3): Popis
	return { cast = cast, jmeno = jmeno, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, barva = barva }
end

local DILY: { Popis } = {
	d("telo", "Shirt", 0, 1.95, 0, 1.5, 0.95, 0.96, KOSILE),
	d("telo", "Overalls", 0, 1.22, 0, 1.54, 0.56, 1, LACL),
	d("telo", "Bib", 0, 1.86, -0.47, 0.96, 0.8, 0.12, LACL),
	d("telo", "Belt", 0, 1.42, 0, 1.64, 0.22, 1.1, OPASEK),
	d("telo", "Buckle", 0, 1.42, -0.56, 0.34, 0.26, 0.1, ZLATA),
	d("telo", "Pouch", -0.84, 1.24, -0.1, 0.24, 0.46, 0.5, OPASEK),
	d("hlava", "Head", 0, 2.98, 0, 1.36, 1.1, 1.2, KUZE),
	d("hlava", "Eye", -0.3, 3.08, -0.61, 0.17, 0.27, 0.06, TMAVA),
	d("hlava", "Eye", 0.3, 3.08, -0.61, 0.17, 0.27, 0.06, TMAVA),
	d("hlava", "Nose", 0, 2.92, -0.68, 0.28, 0.24, 0.2, rgb(236, 172, 134)),
	d("hlava", "Moustache", 0, 2.72, -0.66, 0.86, 0.22, 0.18, VLASY),
	d("hlava", "Helmet", 0, 3.68, 0.02, 1.5, 0.46, 1.34, HELMA),
	d("hlava", "Brim", 0, 3.42, -0.16, 1.66, 0.14, 1.72, HELMA_LEM),
	d("hlava", "Ridge", 0, 3.96, 0.02, 0.34, 0.16, 1.2, HELMA_LEM),
	d("rukaP", "ArmR", 0.97, 1.92, 0, 0.42, 0.9, 0.52, KOSILE),
	d("rukaP", "HandR", 0.97, 1.34, 0, 0.42, 0.32, 0.5, KUZE),
	d("rukaP", "Handle", 0.97, 1.34, -0.7, 0.18, 0.18, 1.3, DREVO),
	d("rukaP", "HammerHead", 0.97, 1.34, -1.34, 0.36, 0.84, 0.4, OCEL),
	d("rukaL", "ArmL", -0.97, 1.92, 0, 0.42, 0.9, 0.52, KOSILE),
	d("rukaL", "HandL", -0.97, 1.34, 0, 0.42, 0.32, 0.5, KUZE),
	d("nohaP", "LegR", 0.38, 0.72, 0, 0.62, 0.66, 0.72, LACL),
	d("nohaP", "BootR", 0.38, 0.2, -0.08, 0.66, 0.4, 0.92, BOTY),
	d("nohaL", "LegL", -0.38, 0.72, 0, 0.62, 0.66, 0.72, LACL),
	d("nohaL", "BootL", -0.38, 0.2, -0.08, 0.66, 0.4, 0.92, BOTY),
}

-- Klouby: kolem ceho se cast tela otaci
local KLOUB: { [string]: Vector3 } = {
	telo = Vector3.new(0, 1.1, 0),
	hlava = Vector3.new(0, 2.44, 0),
	rukaP = Vector3.new(0.97, 2.26, 0),
	rukaL = Vector3.new(-0.97, 2.26, 0),
	nohaP = Vector3.new(0.38, 1.04, 0),
	nohaL = Vector3.new(-0.38, 1.04, 0),
}

-- Uhly v radianech. ruce: + dopredu a nahoru (pi = nad hlavou); stranou: ruka od tela; nohy: + dopredu;
-- predklon: + dopredu; pohled: hlava nahoru (+) a dolu, otocit: hlava do strany; zdvih: skok ve studech
export type Poza = {
	rukaP: number,
	rukaL: number,
	stranouP: number,
	stranouL: number,
	nohaP: number,
	nohaL: number,
	predklon: number,
	pohled: number,
	otocit: number,
	zdvih: number,
}
export type Panacek = {
	model: Model,
	dily: { BasePart },
	mista: { CFrame }, -- vuci kloubu sve casti tela
	casti: { string },
	velikosti: { Vector3 },
	cile: { CFrame },
	klouby: { [string]: CFrame },
	mira: number,
}

function StavebnikModel.poza(): Poza
	return { rukaP = 0, rukaL = 0, stranouP = 0, stranouL = 0, nohaP = 0, nohaL = 0, predklon = 0, pohled = 0, otocit = 0, zdvih = 0 }
end

function StavebnikModel.postavit(rodic: Instance): Panacek
	local model = Instance.new("Model")
	model.Name = "Builder"
	local p: Panacek = { model = model, dily = {}, mista = {}, casti = {}, velikosti = {}, cile = {}, klouby = {}, mira = 1 }
	for i, popis in DILY do
		local dil = Studs.dil(model, popis.jmeno, CFrame.identity, Vector3.new(popis.sx, popis.sy, popis.sz), popis.barva)
		dil.CanCollide, dil.CanQuery, dil.CanTouch, dil.CastShadow = false, false, false, popis.jmeno == "Shirt" or popis.jmeno == "Head"
		p.dily[i] = dil
		p.mista[i] = CFrame.new(Vector3.new(popis.x, popis.y, popis.z) - KLOUB[popis.cast])
		p.casti[i] = popis.cast
		p.velikosti[i] = dil.Size
		p.cile[i] = CFrame.identity
	end
	model.Parent = rodic
	return p
end

-- Postavi panacka na misto (chodidla, celem k -Z). mira = velikost, 1 = dospely
function StavebnikModel.ukazat(p: Panacek, misto: CFrame, poza: Poza, mira: number)
	if mira ~= p.mira then
		p.mira = mira
		for i, dil in p.dily do
			dil.Size = p.velikosti[i] * math.max(mira, 0.02)
		end
	end
	local k = p.klouby
	local telo = CFrame.new(0, poza.zdvih, 0) * CFrame.new(KLOUB.telo) * CFrame.Angles(-poza.predklon, 0, 0)
	k.telo = telo
	local zTela = -KLOUB.telo
	k.hlava = telo * CFrame.new(zTela + KLOUB.hlava) * CFrame.Angles(0, poza.otocit, 0) * CFrame.Angles(poza.pohled, 0, 0)
	k.rukaP = telo * CFrame.new(zTela + KLOUB.rukaP) * CFrame.Angles(0, 0, poza.stranouP) * CFrame.Angles(poza.rukaP, 0, 0)
	k.rukaL = telo * CFrame.new(zTela + KLOUB.rukaL) * CFrame.Angles(0, 0, -poza.stranouL) * CFrame.Angles(poza.rukaL, 0, 0)
	k.nohaP = CFrame.new(0, poza.zdvih, 0) * CFrame.new(KLOUB.nohaP) * CFrame.Angles(poza.nohaP, 0, 0)
	k.nohaL = CFrame.new(0, poza.zdvih, 0) * CFrame.new(KLOUB.nohaL) * CFrame.Angles(poza.nohaL, 0, 0)
	for i, cast in p.casti do
		local cf = k[cast] * p.mista[i]
		p.cile[i] = misto * CFrame.new(cf.Position * mira) * cf.Rotation
	end
	workspace:BulkMoveTo(p.dily, p.cile, Enum.BulkMoveMode.FireCFrameChanged)
end

return StavebnikModel
