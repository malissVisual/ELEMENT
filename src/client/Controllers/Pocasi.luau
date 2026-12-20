--!strict
-- Pocasi dalsich ostrovu (zadani autora 20. 12.: vizualni stranka). Nad Blossomem padaji kolem
-- kamery pomalu ruzove okvetni listky, nad Frostem snezi. Na domovskem ostrove a na mori nic.
-- Plati pro ostrovy vsech hracu, tedy i pri navsteve.
--
-- Jeden ParticleEmitter (Rate nejvys 14) na neviditelne desce, ktera jede s kamerou: je nad ni
-- a kousek pred ni, castice padaji dolu a zustavaji ve svete. Ktery ostrov je pod kamerou,
-- se zjistuje dvakrat za vterinu z modelu `Islands/<jmeno>` pod ostrovy hracu (stejne jako Zivot).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)

local Pocasi = {}

type Druh = {
	barva: ColorSequence,
	velikost: NumberSequence,
	splacnuti: number, -- 0 = kulata vlocka, kladne = uzky listek
	zivot: NumberRange,
	rychlost: NumberRange,
	otaceni: NumberRange,
	vitr: Vector3,
	svit: number,
	vlivSvetla: number,
	hustota: number, -- Rate, nejvys 14
}

-- Podle poradi ostrova v Config.OSTROVY (2 = Blossom, 3 = Frost, stejne jako Krajina a Dominanty)
local DRUHY: { [number]: Druh } = {
	[2] = {
		barva = ColorSequence.new(Color3.fromRGB(255, 176, 203), Color3.fromRGB(255, 221, 232)),
		velikost = NumberSequence.new(0.55),
		splacnuti = 0.45,
		zivot = NumberRange.new(8, 10),
		rychlost = NumberRange.new(2.6, 3.6),
		otaceni = NumberRange.new(-70, 70),
		vitr = Vector3.new(0.9, 0, 0.5),
		svit = 0,
		vlivSvetla = 0.8,
		hustota = 11,
	},
	[3] = {
		barva = ColorSequence.new(Color3.fromRGB(246, 254, 255)),
		velikost = NumberSequence.new(0.38),
		splacnuti = 0,
		zivot = NumberRange.new(5.5, 7),
		rychlost = NumberRange.new(4.5, 6),
		otaceni = NumberRange.new(-20, 20),
		vitr = Vector3.new(0.5, 0, 0.2),
		svit = 0.25,
		vlivSvetla = 0.5,
		hustota = 14,
	},
}

local DOSAH = Obrys.DALSI + Obrys.PLAZ_DALSICH + 3 -- pocasi pada i kousek za plazi dalsiho ostrova
local NAD_KAMEROU = 16
local PRED_KAMEROU = 12
local DESKA = Vector3.new(56, 1, 56)
local PREHLED = 0.5 -- jak casto se zjistuje, co je pod kamerou (s)

local PRUHLEDNOST = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.08, 0.1),
	NumberSequenceKeypoint.new(0.85, 0.1),
	NumberSequenceKeypoint.new(1, 1),
})

local deska: Part? = nil
local zdroj: ParticleEmitter? = nil
local nad = 0 -- poradi ostrova pod kamerou, 0 = zadne pocasi
local odPrehledu = PREHLED
local bezi = false

-- Poradi ostrova s pocasim, nad kterym bod lezi (0 = zadny)
local function ostrovPod(bod: Vector3): number
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if not ostrovy then
		return 0
	end
	for _, model in ostrovy:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local dalsi = model:FindFirstChild("Islands")
		if not dalsi then
			continue
		end
		-- Model ostrova ma pivot ve stredu na urovni travy (Svet.postavitOstrov)
		local povrch = (model :: Model):GetPivot()
		for i in DRUHY do
			local popis = Config.OSTROVY[i]
			if not popis or not dalsi:FindFirstChild(popis.jmeno) then
				continue
			end
			local stred = Pozemky.stred(povrch, i).Position
			local dx, dz = bod.X - stred.X, bod.Z - stred.Z
			if dx * dx + dz * dz < DOSAH * DOSAH then
				return i
			end
		end
	end
	return 0
end

local function emitor(): (Part, ParticleEmitter)
	local d, z = deska, zdroj
	if d and z and d.Parent == workspace and z.Parent == d then
		return d, z
	end
	if d then
		d:Destroy()
	end
	local nova = Instance.new("Part")
	nova.Name = "Weather"
	nova.Anchored = true
	nova.CanCollide = false
	nova.CanTouch = false
	nova.CanQuery = false
	nova.CastShadow = false
	nova.Transparency = 1
	nova.Size = DESKA
	local novy = Instance.new("ParticleEmitter")
	novy.Enabled = false
	novy.Rate = 0
	novy.Texture = "rbxasset://textures/particles/smoke_main.dds"
	novy.EmissionDirection = Enum.NormalId.Bottom
	novy.SpreadAngle = Vector2.new(10, 10)
	novy.Rotation = NumberRange.new(0, 360)
	novy.Transparency = PRUHLEDNOST
	novy.Parent = nova
	nova.Parent = workspace
	deska = nova
	zdroj = novy
	return nova, novy
end

local function nastavit(i: number)
	if i == nad then
		return
	end
	nad = i
	local druh = DRUHY[i]
	if not druh then
		local z = zdroj
		if z then
			z.Enabled = false -- co uz pada, dopadne
		end
		return
	end
	local _, z = emitor()
	z:Clear() -- barva a velikost plati i pro castice ve vzduchu: listky se nesmi zmenit ve snih
	z.Color = druh.barva
	z.Size = druh.velikost
	z.Squash = NumberSequence.new(druh.splacnuti)
	z.Lifetime = druh.zivot
	z.Speed = druh.rychlost
	z.RotSpeed = druh.otaceni
	z.Acceleration = druh.vitr
	z.LightEmission = druh.svit
	z.LightInfluence = druh.vlivSvetla
	z.Rate = math.min(druh.hustota, 14)
	z.Enabled = true
end

local function krok(dt: number)
	local kamera = workspace.CurrentCamera
	if not kamera then
		return
	end
	local oko = kamera.CFrame
	odPrehledu += dt
	if odPrehledu >= PREHLED then
		odPrehledu = 0
		-- Kamera nad ostrovem, nebo aspon to, na co se diva (postava na ostrove, kamera oddalena nad more)
		local i = ostrovPod(oko.Position)
		if i == 0 then
			i = ostrovPod(kamera.Focus.Position)
		end
		nastavit(i)
	end
	if nad == 0 then
		return
	end
	local d = deska
	if d then
		local smer = Vector3.new(oko.LookVector.X, 0, oko.LookVector.Z)
		if smer.Magnitude > 0.01 then
			smer = smer.Unit * PRED_KAMEROU
		end
		d.CFrame = CFrame.new(oko.Position + smer + Vector3.new(0, NAD_KAMEROU, 0))
	end
end

function Pocasi.start()
	if bezi then
		return
	end
	bezi = true
	RunService.PreRender:Connect(krok)
end

return Pocasi
