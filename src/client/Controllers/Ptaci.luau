--!strict
-- Hejno na obzoru (24. 12.: lepsi celkova atmosfera). Jednou za minutu az dve preleti v dalce klin sedmi ptaku.
-- Nic nedelaji, jen davaji mori rozmer. V noci, v jeskyni a pri slabe grafice neleti. Racci nad ostrovem jsou
-- v Controllers/Zivot. Rozpocet: 14 dilu jen po dobu preletu.
local RunService = game:GetService("RunService")

local Kvalita = require(script.Parent.Parent.Kvalita)
local DenNoc = require(script.Parent.DenNoc)
local Nalada = require(script.Parent.Nalada)

local Ptaci = {}

local PTAKU = 7
local RYCHLOST = 17
local DRAHA = 380
local MEZI_OD, MEZI_DO = 50, 100
local nahoda = Random.new()

local function kridlo(slozka: Folder): Part
	local p = Instance.new("Part")
	p.Name = "FlockWing"
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = Vector3.new(3.4, 0.3, 1.3)
	p.Color = Color3.fromRGB(70, 84, 116)
	p.Transparency = 1
	p.Parent = slozka
	return p
end

local function prelet(kamera: Camera)
	local vpred = kamera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if vpred.Magnitude < 0.05 then
		return
	end
	-- Napric pohledem, 150 az 220 studu daleko
	local dopredu = vpred.Unit
	local strana = Vector3.new(-dopredu.Z, 0, dopredu.X) * (if nahoda:NextNumber() < 0.5 then 1 else -1)
	local let = (strana + dopredu * nahoda:NextNumber(-0.25, 0.25)).Unit
	local oko = kamera.CFrame.Position
	local stred = Vector3.new(oko.X, 0, oko.Z) + dopredu * nahoda:NextNumber(150, 220) + Vector3.new(0, nahoda:NextNumber(56, 84), 0)
	local od = CFrame.lookAt(stred - let * (DRAHA / 2), stred)

	local slozka = Instance.new("Folder")
	slozka.Name = "Flock"
	local dily: { BasePart } = {}
	local faze: { number } = {}
	for i = 1, PTAKU do
		table.insert(dily, kridlo(slozka))
		table.insert(dily, kridlo(slozka))
		faze[i] = nahoda:NextNumber(0, 2)
	end
	slozka.Parent = workspace
	local kam: { CFrame } = table.create(PTAKU * 2, CFrame.identity)
	local cas, videt = 0, 1
	while cas * RYCHLOST < DRAHA do
		cas += math.min(RunService.PreRender:Wait(), 0.1)
		local u = cas * RYCHLOST / DRAHA
		for i = 1, PTAKU do
			local rada = math.floor(i / 2) -- 0 vede, dalsi po dvojicich za nim
			local bok = if i % 2 == 0 then -1 else 1
			local misto = od * CFrame.new(bok * rada * 5, 1.2 * math.sin(cas * 0.7 + faze[i]), rada * 5.5 - cas * RYCHLOST)
			local mavnuti = 0.15 + 0.55 * math.sin(cas * 7 + faze[i])
			kam[i * 2 - 1] = misto * CFrame.Angles(0, 0, -mavnuti) * CFrame.new(-1.6, 0, 0)
			kam[i * 2] = misto * CFrame.Angles(0, 0, mavnuti) * CFrame.new(1.6, 0, 0)
		end
		workspace:BulkMoveTo(dily, kam, Enum.BulkMoveMode.FireCFrameChanged)
		local p = math.floor((1 - math.clamp(math.min(u, 1 - u) / 0.12, 0, 1)) * 10 + 0.5) / 10
		if p ~= videt then
			videt = p
			for _, d in dily do
				d.Transparency = p
			end
		end
	end
	slozka:Destroy()
end

function Ptaci.start()
	Kvalita.poPriletu()
	task.wait(nahoda:NextNumber(8, 20))
	while true do
		local kamera = workspace.CurrentCamera
		if kamera and Kvalita.uroven() > 3 and DenNoc.noc() < 0.3 and Nalada.misto("jeskyne") < 0.1 then
			prelet(kamera)
		end
		task.wait(nahoda:NextNumber(MEZI_OD, MEZI_DO))
	end
end

return Ptaci
