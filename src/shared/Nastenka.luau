--!strict
-- Kapitanova nastenka u pristani (prototyp dennich ukolu): drevena tabule se tremi listky, sedmi razitky,
-- lucernou a bonusovou truhlou. Listky popisuje a viko truhly otevira klient (Controllers/Ukoly).
local Config = require(script.Parent.Config)
local Studs = require(script.Parent.Studs)

local Nastenka = {}
local rgb = Color3.fromRGB

local DREVO, TRAM, DESKA = rgb(96, 66, 46), rgb(150, 100, 62), rgb(196, 134, 70)
local PAPIR, NAVY, ZLATA = rgb(255, 243, 210), rgb(25, 55, 86), rgb(255, 205, 70)
local PRAZDNE, RAZITKO, LUCERNA = rgb(120, 92, 66), rgb(234, 84, 96), rgb(90, 84, 80)

-- Vpravo od mista, kde se hrac doma objevi (vlajka stoji vlevo), pred provazem prvni parcely.
-- Cesta a branka ke clunu zustavaji volne. Licem k prichozimu.
function Nastenka.misto(povrch: CFrame): CFrame
	local z = -Config.OSTROV.SPAWN_OD_STREDU
	return povrch * CFrame.lookAt(Vector3.new(12, 0, z + 2), Vector3.new(0, 0, z - 6))
end

local function hladky(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3): Part
	local p = Studs.dil(rodic, jmeno, cf, velikost, barva)
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.LeftSurface, p.RightSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.FrontSurface, p.BackSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

-- m = zem pod nastenkou, lice miri k mistni -Z (pro divaka je tedy +X vlevo)
function Nastenka.postavit(m: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "CaptainsBoard"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function dil(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3): Part
		return Studs.dil(model, jmeno, m * CFrame.new(x, y, z), Vector3.new(sx, sy, sz), barva)
	end
	for _, s in { -1, 1 } do
		dil("Post", s * 3.6, 3.6, 0, 0.8, 7.2, 0.8, DREVO)
	end
	model.PrimaryPart = dil("Board", 0, 4.4, 0, 6.4, 4.4, 0.5, DESKA)
	dil("Beam", 0, 6.9, 0, 6.8, 0.6, 0.7, TRAM)
	dil("Beam", 0, 1.9, 0, 6.8, 0.6, 0.7, TRAM)
	-- Striska a na ni kapitanska cepice
	dil("Roof", 0, 7.4, 0, 9, 0.4, 2.4, NAVY)
	dil("Roof", 0, 7.8, 0, 7, 0.4, 1.4, NAVY)
	dil("Cap", 0, 8.35, 0, 2, 0.7, 1.6, rgb(244, 240, 232))
	dil("Cap", 0, 8.9, 0, 2.6, 0.5, 2, NAVY)
	hladky(model, "Badge", m * CFrame.new(0, 8.45, -0.85), Vector3.new(0.6, 0.6, 0.2), ZLATA)

	for i = 1, 3 do
		hladky(model, "Note" .. i, m * CFrame.new(4 - i * 2, 5.2, -0.32) * CFrame.Angles(0, 0, (i - 2) * 0.05), Vector3.new(1.8, 2.3, 0.12), PAPIR)
		hladky(model, "Pin", m * CFrame.new(4 - i * 2, 6.25, -0.42), Vector3.new(0.26, 0.26, 0.2), RAZITKO)
	end
	for i = 1, 7 do
		hladky(model, "Stamp" .. i, m * CFrame.new(3.6 - i * 0.9, 3.3, -0.32), Vector3.new(0.62, 0.62, 0.14), PRAZDNE)
	end

	local lucerna = hladky(model, "Lantern", m * CFrame.new(3.9, 6.2, -0.9), Vector3.new(0.8, 0.9, 0.8), LUCERNA)
	lucerna.CanCollide = false
	local svetlo = Instance.new("PointLight")
	svetlo.Color, svetlo.Range, svetlo.Enabled = ZLATA, 14, false
	svetlo.Parent = lucerna

	dil("Chest", 0, 0.6, -1.7, 2.6, 1.2, 1.6, TRAM)
	hladky(model, "ChestGold", m * CFrame.new(0, 1.16, -1.7), Vector3.new(2.2, 0.12, 1.2), ZLATA)
	-- Viko se otaci kolem zadni hrany: tam ma model svuj pivot
	local viko = Instance.new("Model")
	viko.Name = "Lid"
	Studs.dil(viko, "Top", m * CFrame.new(0, 1.5, -1.7), Vector3.new(2.7, 0.6, 1.7), DREVO)
	hladky(viko, "Band", m * CFrame.new(0, 1.5, -1.7), Vector3.new(0.5, 0.66, 1.78), ZLATA)
	viko.WorldPivot = m * CFrame.new(0, 1.2, -0.85)
	viko:SetAttribute("Closed", viko.WorldPivot)
	viko.Parent = model

	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "Open"
	vyzva.MaxActivationDistance = 9
	vyzva.RequiresLineOfSight = false
	vyzva.Parent = model.PrimaryPart
	return model
end

-- Razitka a lucerna podle stavu (vidi je i navsteva)
function Nastenka.stav(model: Instance, razitek: number, sviti: boolean)
	for i = 1, 7 do
		local p = model:FindFirstChild("Stamp" .. i)
		if p and p:IsA("BasePart") then
			p.Color = if i <= razitek then (if i == 7 then ZLATA else RAZITKO) else PRAZDNE
		end
	end
	local lucerna = model:FindFirstChild("Lantern")
	if lucerna and lucerna:IsA("BasePart") then
		lucerna.Color = if sviti then ZLATA else LUCERNA
		lucerna.Material = if sviti then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local svetlo = lucerna:FindFirstChildOfClass("PointLight")
		if svetlo then
			svetlo.Enabled = sviti
		end
	end
end

return Nastenka
