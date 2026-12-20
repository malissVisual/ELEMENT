--!strict
-- Nad prekazkou, kterou jde odklidit, se toci naradi, kterym se odklizi (krumpac, sekera, lopata).
-- Hrac tak uz z dalky vidi, co ho ceka. Jen u prekazek blizko hrace, vsechno je mistni (server o tom nevi).
-- Kdyz prekazka zmizi, vyletnou z mista hvezdicky.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Prekazky = require(ReplicatedStorage.Shared.Prekazky)

local Znacky = {}

local DOHLED = 60 -- dal od postavy se znacky nedelaji
local NEJVIC = 16 -- kolik znacek nejvys najednou (nejblizsi prekazky)
local PREHLED = 0.4 -- jak casto se seznam prekazek prepocita

type Znacka = {
	model: Model,
	misto: Vector3, -- kde znacka visi (nad vrskem prekazky)
	zeme: Vector3, -- stred prekazky, odtud leti hvezdicky
	zony: Instance?, -- slozka Zones ostrova: kdyz zmizi i ona, ostrov se uklizel cely a nikdo nic neodklidil
	faze: number,
}

local znacky: { [BasePart]: Znacka } = {}
local hrac = Players.LocalPlayer

-- Kde hrac je: postava, jinak kamera
local function kdeJsem(): Vector3?
	local postava = hrac.Character
	if postava then
		return postava:GetPivot().Position
	end
	local kamera = workspace.CurrentCamera
	return if kamera then kamera.Focus.Position else nil
end

local function hvezdicky(misto: Vector3)
	local kotva = Instance.new("Part")
	kotva.Name = "ClearBurst"
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.Position = misto
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Color = ColorSequence.new(Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 255, 255))
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
	zdroj.Lifetime = NumberRange.new(0.5, 0.9)
	zdroj.Speed = NumberRange.new(10, 18)
	zdroj.SpreadAngle = Vector2.new(180, 180)
	zdroj.Acceleration = Vector3.new(0, -28, 0)
	zdroj.RotSpeed = NumberRange.new(-180, 180)
	zdroj.LightEmission = 0.6
	zdroj.Rate = 0
	zdroj.Parent = kotva
	kotva.Parent = workspace
	zdroj:Emit(26)
	Debris:AddItem(kotva, 1.5)
end

local function zrusit(dil: BasePart, z: Znacka)
	z.model:Destroy()
	znacky[dil] = nil
end

local function pridat(dil: BasePart)
	local nastroj = dil:GetAttribute("Nastroj")
	if nastroj ~= "krumpac" and nastroj ~= "sekera" and nastroj ~= "lopata" then
		return
	end
	local vrch = dil.Position.Y + 3
	local prekazka = dil.Parent
	if prekazka and prekazka:IsA("Model") then
		local stred, velikost = prekazka:GetBoundingBox()
		vrch = stred.Position.Y + velikost.Y / 2
	end
	local model = Prekazky.naradi(nastroj)
	model.Name = "ToolMarker"
	model.Parent = workspace
	znacky[dil] = {
		model = model,
		misto = Vector3.new(dil.Position.X, vrch + 1.4, dil.Position.Z),
		zeme = dil.Position,
		zony = dil:FindFirstAncestor("Zones"),
		faze = (dil.Position.X * 0.37 + dil.Position.Z * 0.53) % (2 * math.pi),
	}
end

-- Ktere prekazky maji mit znacku: nejblizsich NEJVIC do vzdalenosti DOHLED
local function prehled()
	local ja = kdeJsem()
	if not ja then
		return
	end
	for dil, z in znacky do
		if not dil:IsDescendantOf(workspace) then
			-- Prekazka zmizela (nekdo ji odklidil): hvezdicky a konec znacky
			if (z.zeme - ja).Magnitude <= DOHLED and z.zony and z.zony:IsDescendantOf(workspace) then
				hvezdicky(z.zeme)
			end
			zrusit(dil, z)
		end
	end
	local blizko: { { dil: BasePart, d: number } } = {}
	for _, dil in CollectionService:GetTagged(Prekazky.STITEK) do
		if dil:IsA("BasePart") and dil:IsDescendantOf(workspace) then
			local d = (dil.Position - ja).Magnitude
			if d <= DOHLED then
				table.insert(blizko, { dil = dil, d = d })
			end
		end
	end
	table.sort(blizko, function(a, b): boolean
		return a.d < b.d
	end)
	local vybrane: { [BasePart]: boolean } = {}
	for i = 1, math.min(NEJVIC, #blizko) do
		vybrane[blizko[i].dil] = true
	end
	for dil, z in znacky do
		if not vybrane[dil] then
			zrusit(dil, z)
		end
	end
	for dil in vybrane do
		if not znacky[dil] then
			pridat(dil)
		end
	end
end

-- Naradi stoji nasadou dolu, hlavou nahoru, pomalu se toci a pohupuje
local NA_VYSKU = CFrame.Angles(math.rad(90), 0, 0)
local NAKLON = CFrame.Angles(0, 0, math.rad(14))

local function kreslit()
	local ted = os.clock()
	for _, z in znacky do
		local vyska = math.sin(ted * 2.2 + z.faze) * 0.35
		z.model:PivotTo(CFrame.new(z.misto + Vector3.new(0, vyska, 0)) * CFrame.Angles(0, ted * 1.6 + z.faze, 0) * NAKLON * NA_VYSKU)
	end
end

function Znacky.start()
	local odPrehledu = PREHLED
	RunService.PreRender:Connect(function(dt: number)
		odPrehledu += dt
		if odPrehledu >= PREHLED then
			odPrehledu = 0
			prehled()
		end
		kreslit()
	end)
end

return Znacky
