--!strict
-- Zive 3D scenky v oknech Shop, Battle, Passes a Nests (autor 24. 12.: "vic zivota do toho"). Mazlicci
-- v nich dychaji, rvou a mavaji stejnymi pohyby jako v okne My Pets (client/PohybMazlicka).
-- Kamera stoji na strane -Z, kde maji mazlicci oblicej. Kladne X je proto na obrazovce VLEVO.
-- Scenka nic neaktualizuje sama: okno, ktere ji vlastni, ji hybe jen kdyz je otevrene.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Pohyb = require(script.Parent.PohybMazlicka)
local Styl = require(script.Parent.Styl)

local Scenka = {}

export type Herec = {
	model: Model, figurka: Pohyb.Figurka?, vyska: number, polomer: number,
	rozmery: { [BasePart]: Vector3 }?, -- puvodni velikosti dilu, kdyz je zrovna zmackly (Scenka.zmacknout)
}

function Scenka.pohled(rodic: GuiObject, fov: number): (ViewportFrame, Camera)
	local pohled = Instance.new("ViewportFrame")
	pohled.Name = "Scene3D"
	pohled.BackgroundTransparency = 1
	pohled.Size = UDim2.fromScale(1, 1)
	pohled.Active = false
	pohled.Ambient = Color3.fromRGB(178, 185, 204)
	pohled.LightColor = Color3.fromRGB(255, 246, 220)
	pohled.LightDirection = Vector3.new(0.45, -0.75, 0.65)
	pohled.ZIndex = rodic.ZIndex
	-- Zem a kopce by jinak precnivaly pres kulate rohy jeviste
	local roh = rodic:FindFirstChildOfClass("UICorner")
	if roh then
		roh:Clone().Parent = pohled
	end
	pohled.Parent = rodic
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = fov
	kamera.Parent = pohled
	pohled.CurrentCamera = kamera
	return pohled, kamera
end

-- Mazlicek vysoky presne `vyska` studu, tlapkami v pocatku
function Scenka.tvor(rodic: Instance, id: string, faze: number, vyska: number): Herec?
	local model = StudsPets.create(id, CFrame.identity, 0.25, faze)
	if not model then
		return nil
	end
	local stred, rozmery = model:GetBoundingBox()
	local puvodni = stred.Position.Y + rozmery.Y / 2
	model:ScaleTo(model:GetScale() * vyska / math.max(puvodni, 0.1))
	local _, nove = model:GetBoundingBox()
	model.Parent = rodic
	return { model = model, figurka = Pohyb.figurka(model), vyska = vyska, polomer = math.max(nove.X, nove.Z) / 2, rozmery = nil }
end

function Scenka.hrej(h: Herec, kde: CFrame, poza: Pohyb.Poza)
	if h.figurka then
		Pohyb.poza(h.figurka, kde, poza)
	else
		h.model:PivotTo(kde)
	end
end

-- Oci a pusu meni kazdy snimek Pohyb.poza sam, jejich velikosti se zmacknuti nedotyka
local VLASTNI_VELIKOST: { [string]: boolean } = { Eye = true, Mouth = true, Tongue = true, HappyEye = true }

-- Pruzne telo: mira 0.8 = splacnuty a sirsi, 1.2 = natazeny a uzsi, 1 = beze zmeny. Volat hned po Scenka.hrej
-- se stejnym `kde`, dily se posouvaji od pozy, kterou prave dostaly.
function Scenka.zmacknout(h: Herec, kde: CFrame, mira: number)
	local puvodni = h.rozmery
	if math.abs(mira - 1) < 0.005 then
		if puvodni then
			h.rozmery = nil
			for dil, velikost in puvodni do
				dil.Size = velikost
			end
		end
		return
	end
	if not puvodni then
		local nove: { [BasePart]: Vector3 } = {}
		for _, dil in h.model:GetChildren() do
			if dil:IsA("BasePart") and not VLASTNI_VELIKOST[dil.Name] then
				nove[dil] = dil.Size
			end
		end
		h.rozmery = nove
		puvodni = nove
	end
	local boky = 1 / math.sqrt(mira)
	local mera = Vector3.new(boky, mira, boky)
	local rozmery = puvodni :: { [BasePart]: Vector3 }
	for _, dil in h.model:GetChildren() do
		if dil:IsA("BasePart") then
			local misto = kde:ToObjectSpace(dil.CFrame)
			dil.CFrame = kde * (misto.Rotation + misto.Position * mera)
			local velikost = rozmery[dil]
			if velikost then
				dil.Size = velikost * mera
			end
		end
	end
end

-- Vejce vysoke `vyska` studu, spodkem v pocatku
function Scenka.vejce(rodic: Instance, id: string, vyska: number): Model?
	local druh = Druhy.najit(id)
	if not druh then
		return nil
	end
	local model = Vajicko.postavit(druh, CFrame.identity, vyska / Vajicko.VYSKA)
	model.Parent = rodic
	return model
end

function Scenka.kvadr(rodic: Instance, jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3): Part
	return Studs.dil(rodic, jmeno, CFrame.new(x, y, z), Vector3.new(sx, sy, sz), barva)
end

-- Vejce se kyva; jednou za `perioda` sekund se rozklepe. Vraci naklon (radiany) a poskok (0 az 1).
function Scenka.kyvani(t: number, perioda: number): (number, number)
	local c = t % perioda
	if c < 0.7 then
		local sila = 1 - c / 0.7
		return math.sin(c * 38) * 0.17 * sila, math.abs(math.sin(c * 9)) * 0.5 * sila
	end
	return math.sin(t * 1.4) * 0.035, 0
end

-- Pruzny prichod 0 -> 1 s malym prekmitem
function Scenka.pruzne(u: number): number
	local x = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

function Scenka.prechod(prvek: GuiObject, nahore: Color3, dole: Color3)
	prvek.BackgroundColor3 = Color3.new(1, 1, 1)
	local stary = prvek:FindFirstChild("Sky")
	local g = if stary and stary:IsA("UIGradient") then stary else Instance.new("UIGradient")
	g.Name = "Sky"
	g.Rotation = 90
	g.Color = ColorSequence.new(nahore, dole)
	g.Parent = prvek
	Styl.podkladSeZmenil(prvek) -- text na nem si znovu vybere svetlou nebo tmavou
end

return Scenka
