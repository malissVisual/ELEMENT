--!strict
-- Zivot kolem cesty a hradu (24. 12.): v kasne tece voda a obcas vyskoci rybka, zlata socha se leskne a praporky
-- nad cestou vlaji. Dily stavi server (Shared.Hrad, Shared.Ozdoby), tady se jen mistne hybou, a to jen
-- do DOSAH studu od postavy. Kdyz hrac odejde, vsechno se vrati, jak to server postavil.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Nadvori = {}

local hrac = Players.LocalPlayer

local DOSAH = 75
local PREHLED = 1
local BILA = Color3.new(1, 1, 1)

type Kasna = {
	hrad: Instance,
	voda: BasePart,
	proud: BasePart,
	slozka: Folder,
	pruhy: { Part },
	kruhy: { Part },
	rybka: { Part },
}

local praporky: { [BasePart]: CFrame } = {}
local kasny: { [Instance]: Kasna } = {}

local function dil(rodic: Instance, jmeno: string, velikost: Vector3, barva: Color3, neon: boolean?, tvar: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Shape = tvar or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = barva
	p.Size = velikost
	p.Parent = rodic
	return p
end

local function castice(rodic: Instance, misto: CFrame, objem: Vector3, barva: Color3, velikost: number, zivot: number, rychlost: number, za: number, povrch: boolean): ()
	local kotva = dil(rodic, "Emitter", objem, barva)
	kotva.Transparency = 1
	kotva.CFrame = misto
	local z = Instance.new("ParticleEmitter")
	z.Color = ColorSequence.new(BILA, barva)
	z.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, velikost), NumberSequenceKeypoint.new(1, 0) })
	z.Lifetime = NumberRange.new(zivot * 0.6, zivot)
	z.Speed = NumberRange.new(rychlost * 0.5, rychlost)
	z.EmissionDirection = Enum.NormalId.Top
	z.SpreadAngle = Vector2.new(35, 35)
	z.LightEmission = 0.7
	z.Rate = za
	if povrch then
		z.Shape = Enum.ParticleEmitterShape.Box
		z.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	end
	z.Parent = kotva
end

local function zalozitKasnu(hrad: Instance)
	local voda, proud = hrad:FindFirstChild("FountainWater"), hrad:FindFirstChild("FountainJet")
	if not voda or not voda:IsA("BasePart") or not proud or not proud:IsA("BasePart") then
		return
	end
	local slozka = Instance.new("Folder")
	slozka.Name = "FountainLife"
	local k: Kasna = { hrad = hrad, voda = voda, proud = proud, slozka = slozka, pruhy = {}, kruhy = {}, rybka = {} }
	for i = 1, 3 do
		k.pruhy[i] = dil(slozka, "Foam", Vector3.new(0.2, 0.36, 0.2), BILA, true)
	end
	for i = 1, 2 do
		k.kruhy[i] = dil(slozka, "Ring", Vector3.new(0.04, 0.2, 0.2), Color3.fromRGB(214, 244, 255), false, Enum.PartType.Cylinder)
	end
	local oranzova = Color3.fromRGB(255, 140, 60)
	k.rybka[1] = dil(slozka, "Fish", Vector3.new(0.6, 0.34, 0.24), oranzova)
	k.rybka[2] = dil(slozka, "Fish", Vector3.new(0.26, 0.42, 0.12), Color3.fromRGB(255, 226, 190))
	castice(slozka, proud.CFrame * CFrame.new(0, -proud.Size.Y / 2 + 0.1, 0), Vector3.new(0.6, 0.1, 0.3), Color3.fromRGB(150, 226, 255), 0.3, 0.6, 2.6, 9, false)
	local socha = hrad:FindFirstChild("Statue")
	if socha and socha:IsA("BasePart") then
		castice(slozka, socha.CFrame * CFrame.new(0, 0.6, 0), Vector3.new(2.6, 2.6, 1.8), Color3.fromRGB(255, 226, 120), 0.5, 0.9, 0.3, 2, true)
	end
	slozka.Parent = workspace
	kasny[hrad] = k
end

local function zrusitKasnu(k: Kasna)
	k.slozka:Destroy()
	kasny[k.hrad] = nil
end

local function kreslitKasnu(k: Kasna, ted: number)
	local hladina = k.voda.CFrame * CFrame.new(0, k.voda.Size.Y / 2, 0)
	local vyska = k.proud.Size.Y
	for i, p in k.pruhy do
		local u = (ted * 1.3 + i / 3) % 1
		p.CFrame = k.proud.CFrame * CFrame.new((i - 2) * 0.13, vyska * (0.4 - u * 0.8), 0)
	end
	for i, p in k.kruhy do
		local u = (ted * 0.6 + i / 2) % 1
		local prumer = 0.3 + u * 1.05
		p.Size = Vector3.new(0.04, prumer, prumer)
		p.Transparency = 0.3 + u * 0.7
		p.CFrame = hladina * CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, math.pi / 2)
	end
	-- Rybka jednou za 7 s preskoci z jednoho konce kasny na druhy
	local t = ted % 14
	local smer = if t < 7 then 1 else -1
	local u = (t % 7) / 0.9
	local videt = u < 1
	for i, p in k.rybka do
		p.Transparency = if videt then 0 else 1
		if videt then
			local m = hladina * CFrame.new(smer * (u - 0.5) * 2.6, math.sin(u * math.pi) * 1.5 - 0.3, -0.35)
				* CFrame.Angles(0, if smer > 0 then 0 else math.pi, 0) * CFrame.Angles(0, 0, (0.5 - u) * 2.2)
			p.CFrame = if i == 1 then m else m * CFrame.new(-0.4, 0, 0)
		end
	end
end

local function prehled()
	local postava = hrac.Character
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local kde = if postava then postava:GetPivot().Position else nil
	for p, cf in praporky do
		if not p:IsDescendantOf(workspace) then
			praporky[p] = nil
		elseif not kde or (cf.Position - kde).Magnitude > DOSAH then
			p.CFrame = cf
			praporky[p] = nil
		end
	end
	for hrad, k in kasny do
		if not hrad:IsDescendantOf(workspace) or not kde or (k.voda.Position - kde).Magnitude > DOSAH then
			zrusitKasnu(k)
		end
	end
	if not kde or not ostrovy then
		return
	end
	local function hledat(rodic: Instance?)
		for _, p in if rodic then rodic:GetChildren() else {} do
			if p.Name == "Bunting" and p:IsA("BasePart") and not praporky[p] and (p.Position - kde).Magnitude <= DOSAH then
				praporky[p] = p.CFrame
			end
		end
	end
	for _, ostrov in ostrovy:GetChildren() do
		if not ostrov:IsA("Model") or (ostrov:GetPivot().Position - kde).Magnitude > 400 then
			continue
		end
		hledat(ostrov:FindFirstChild("Dekorace"))
		local dalsi = ostrov:FindFirstChild("Islands")
		for _, model in if dalsi then dalsi:GetChildren() else {} do
			hledat(model)
		end
		local obsah = ostrov:FindFirstChild("Obsah")
		local hrad = obsah and obsah:FindFirstChild("Lihen")
		local voda = hrad and hrad:FindFirstChild("FountainWater")
		if hrad and voda and voda:IsA("BasePart") and not kasny[hrad] and (voda.Position - kde).Magnitude <= DOSAH then
			zalozitKasnu(hrad)
		end
	end
end

function Nadvori.start()
	local od = 0
	RunService.PreRender:Connect(function(dt: number)
		od += dt
		if od >= PREHLED then
			od = 0
			prehled()
		end
		local ted = os.clock()
		for p, cf in praporky do
			local vlna = math.sin(ted * 2.6 + cf.Position.X * 0.9 + cf.Position.Z * 0.9)
			p.CFrame = cf * CFrame.new(0, p.Size.Y / 2, 0) * CFrame.Angles(0.18 + vlna * 0.3, 0, vlna * 0.06) * CFrame.new(0, -p.Size.Y / 2, 0)
		end
		for _, k in kasny do
			if k.voda.Parent and k.proud.Parent then
				kreslitKasnu(k, ted)
			end
		end
	end)
end

return Nadvori
