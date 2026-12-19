--!strict
-- Stejna krajina pro lokalni nahled zamceneho ostrova i trvaly ostrov na serveru.
local Config = require(script.Parent.Config)
local Pozemky = require(script.Parent.Pozemky)
local Krajina = {}
local rgb = Color3.fromRGB
local drevo = rgb(130, 77, 52)
local svisle = CFrame.Angles(0, 0, math.pi / 2)

local function dil(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, material: Enum.Material, tvar: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Shape = tvar or Enum.PartType.Block
	p.Anchored = true
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = rodic
	return p
end

local function most(domov: CFrame, index: number, rodic: Instance)
	local zacatek = Config.OSTROVY[index - 1].vzdalenost + (if index == 2 then 51 else 45)
	local konec = Config.OSTROVY[index].vzdalenost - 45
	local delka = konec - zacatek
	local stred = domov * CFrame.new(0, 0, (zacatek + konec) / 2)
	dil(rodic, "Bridge", stred * CFrame.new(0, -0.55, 0), Vector3.new(10, 1, delka), drevo, Enum.Material.Wood)
	local pocet = math.ceil(delka / 2.5)
	for i = 1, pocet do
		local misto = stred * CFrame.new(0, 0.02, (i - 0.5) * delka / pocet - delka / 2)
		dil(rodic, "Board", misto, Vector3.new(10.3, 0.22, delka / pocet - 0.09), rgb(200, 145, 88), Enum.Material.Wood)
	end
	for _, strana in {-1, 1} do
		local kraj = stred * CFrame.new(4.8 * strana, 0, 0)
		dil(rodic, "Rail", kraj * CFrame.new(0, 2, 0), Vector3.new(0.45, 0.5, delka), drevo, Enum.Material.Wood)
		for i = 0, 4 do
			local bod = kraj * CFrame.new(0, 0, delka * (i / 4 - 0.5))
			dil(rodic, "Post", bod, Vector3.new(0.85, 5, 0.85), drevo, Enum.Material.Wood)
			dil(rodic, "Light", bod * CFrame.new(0, 2.65, 0), Vector3.one * 0.82, rgb(255, 215, 136), Enum.Material.Neon)
		end
	end
end

function Krajina.ostrov(domov: CFrame, index: number, nahled: boolean): Model
	local model = Instance.new("Model")
	model.Name = Config.OSTROVY[index].jmeno
	local stred = Pozemky.stred(domov, index)
	local zima = index == 3
	local breh = if zima then rgb(113, 181, 218) else rgb(242, 197, 149)
	local zem = if zima then rgb(213, 237, 248) else rgb(159, 202, 105)
	dil(model, "Shore", stred * CFrame.new(0, -10.5, 0) * svisle, Vector3.new(19, 118, 118), breh,
		if zima then Enum.Material.Glacier else Enum.Material.Sand, Enum.PartType.Cylinder)
	dil(model, "Ground", stred * CFrame.new(0, -1.5, 0) * svisle, Vector3.new(3, 104, 104), zem,
		if zima then Enum.Material.Snow else Enum.Material.Grass, Enum.PartType.Cylinder)
	for i, stupne in {27, 55, 85, 116, 154, 206, 244, 275, 305, 333} do
		local smer = stred * CFrame.Angles(0, math.rad(stupne), 0)
		local bod = smer * CFrame.new(0, 0, -46)
		local s = 0.8 + (i % 3) * 0.18
		dil(model, "Trunk", bod * CFrame.new(0, 3 * s, 0), Vector3.new(1.6, 6 * s, 1.6), drevo, Enum.Material.Wood)
		for j = 0, 2 do
			local velikost = (8 - j * 1.7) * s
			local barva = if zima then (if j == 2 then rgb(246, 254, 255) else rgb(39, 114 + j * 34, 128))
				else (if j == 2 then rgb(255, 201, 219) else rgb(249, 124 + j * 34, 167))
			local kr = bod * CFrame.new(if zima then 0 else (j - 1) * 2.2, (5 + j * 2) * s, 0)
			dil(model, "Crown", kr, Vector3.new(velikost, 5 * s, velikost), barva, Enum.Material.SmoothPlastic, Enum.PartType.Ball).CanCollide = false
		end
		local dekorace = smer * CFrame.new(4, 0.8, -43) * CFrame.Angles(0, 0, 0.32)
		dil(model, "Accent", dekorace, if zima then Vector3.new(1.6, 5, 1.6) else Vector3.new(3, 2, 3),
			if zima then rgb(126, 234, 255) else rgb(255, 176, 203), Enum.Material.SmoothPlastic,
			if zima then Enum.PartType.Block else Enum.PartType.Ball).CanCollide = false
	end
	if nahled then
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
			end
		end
	else
		most(domov, index, model)
	end
	return model
end

function Krajina.vybeh(rodic: Instance, misto: CFrame, index: number, obsazeno: boolean)
	local model = Instance.new("Model")
	model.Name = "Home_" .. index
	local okraj = if obsazeno then rgb(255, 208, 114) else rgb(237, 226, 190)
	dil(model, "Base", misto * CFrame.new(0, 0.12, 0), Vector3.new(13.5, 0.32, 13.5), okraj, Enum.Material.Wood)
	dil(model, "Grass", misto * CFrame.new(0, 0.30, 0), Vector3.new(12.6, 0.18, 12.6), rgb(121, 199, 110), Enum.Material.Grass)
	for _, x in {-1, 1} do
		for _, z in {-1, 1} do
			local roh = misto * CFrame.new(x * 6.1, 1.3, z * 6.1)
			dil(model, "Post", roh, Vector3.new(0.85, 2.6, 0.85), drevo, Enum.Material.Wood)
			dil(model, "Cap", roh * CFrame.new(0, 1.35, 0), Vector3.new(1, 0.3, 1), okraj, Enum.Material.Wood)
		end
		dil(model, "Fence", misto * CFrame.new(x * 6.1, 1.5, 0), Vector3.new(0.38, 0.64, 12), okraj, Enum.Material.Wood).CanCollide = false
	end
	dil(model, "Fence", misto * CFrame.new(0, 1.5, 6.1), Vector3.new(12, 0.64, 0.38), okraj, Enum.Material.Wood).CanCollide = false
	model.Parent = rodic
end

return Krajina
