--!strict
-- Crystal Mine zblizka: rozsypani zavory po koupi parcely, tocici se kola a kladivo, cedule nad vozikem
-- a mince po vybrani. Cas, davky a odmena jsou na serveru (Systems/Dul), tady je jen vzhled.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hora = require(ReplicatedStorage.Shared.Hora)
local Pravidla = require(ReplicatedStorage.Shared.Dul)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Gemy = require(script.Parent.Parent.Gemy)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Styl = require(script.Parent.Parent.Styl)
local Zvuky = require(script.Parent.Zvuky)

local Dul = {}
local hrac = Players.LocalPlayer
local nahoda = Random.new()
local STITEK = "CrystalMine"
local POHYB_DO = 170 -- studu od kamery, dal se kola netoci

type Kus = { p: BasePart, v: Vector3, toci: CFrame }
type Stroj = { gear: { BasePart }, vez: { BasePart }, kladivo: BasePart?, kde: Vector3 }

local function jiskry(kde: Vector3, barva: Color3, kolik: number, velikost: number, rychlost: number)
	local bod = Instance.new("Part")
	bod.Anchored, bod.CanCollide, bod.CanQuery, bod.CanTouch = true, false, false, false
	bod.Transparency = 1
	bod.Size = Vector3.one
	bod.CFrame = CFrame.new(kde)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Color = ColorSequence.new(barva, Color3.new(1, 1, 1))
	e.Size = NumberSequence.new(velikost, 0)
	e.Lifetime = NumberRange.new(0.5, 1.1)
	e.Speed = NumberRange.new(rychlost * 0.5, rychlost)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = bod
	bod.Parent = workspace
	e:Emit(kolik)
	task.delay(1.5, function()
		bod:Destroy()
	end)
end

-- Kusy leti po oblouku, dopadnou na zem a zmizi
local function letet(kusy: { Kus }, zem: number, doba: number)
	local t = 0
	while t < doba do
		local dt = RunService.PreRender:Wait()
		t += dt
		for _, k in kusy do
			k.v -= Vector3.new(0, 70 * dt, 0)
			local cf = k.p.CFrame * k.toci:Lerp(CFrame.identity, 1 - math.min(1, dt * 60))
			local kam = k.p.Position + k.v * dt
			if kam.Y < zem + 0.5 then
				kam = Vector3.new(kam.X, zem + 0.5, kam.Z)
				k.v = Vector3.new(k.v.X * 0.6, -k.v.Y * 0.3, k.v.Z * 0.6)
			end
			k.p.CFrame = cf.Rotation + kam
			k.p.Transparency = math.clamp((t - doba + 0.7) / 0.7, 0, 1)
		end
	end
end

-- Zavora se rozleti ven z jeskyne. Server uz ji smazal, tady lita jeji mistni kopie.
local function rozsypat(povrch: CFrame)
	local slozka = Instance.new("Folder")
	slozka.Name = "BarricadeFx"
	Hora.zavora(slozka, povrch, "")
	local ram = Hora.ram(povrch)
	local kusy: { Kus } = {}
	for _, p in slozka:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			if p.Name == "Block" then
				p:Destroy()
			else
				local ven = ram:VectorToWorldSpace(Vector3.new(nahoda:NextNumber(-14, 14), nahoda:NextNumber(14, 30), nahoda:NextNumber(-20, -8)))
				table.insert(kusy, { p = p, v = ven, toci = CFrame.Angles(nahoda:NextNumber(-0.16, 0.16), nahoda:NextNumber(-0.1, 0.1), nahoda:NextNumber(-0.16, 0.16)) })
			end
		end
	end
	slozka.Parent = workspace
	jiskry((ram * CFrame.new(0, 4, 0)).Position, Color3.fromRGB(190, 176, 160), 40, 2.6, 18)
	letet(kusy, ram.Y, 2.6)
	slozka:Destroy()
end

local function gemy(z: any)
	local kde: CFrame = z.misto
	local slozka = Instance.new("Folder")
	slozka.Name = "MineReward"
	local bod = Instance.new("Part")
	bod.Anchored, bod.CanCollide, bod.CanQuery, bod.CanTouch = true, false, false, false
	bod.Transparency = 1
	bod.Size = Vector3.one
	bod.CFrame = kde * CFrame.new(0, 2, 0)
	bod.Parent = slozka
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromOffset(140, 60)
	tabule.StudsOffset = Vector3.new(0, 4, 0)
	tabule.AlwaysOnTop = true
	tabule.LightInfluence = 0
	local karta = Styl.ram(tabule, "Reward", 20, 8, 100, 44, Styl.PANEL, Styl.ROH)
	Styl.podlozka(karta)
	Styl.rada(karta, 6)
	Styl.znak(karta, "Gemy", 30, 1)
	Styl.volnyText(karta, "Value", 44, 22, nil, 2).Text = `+{z.gemy}`
	Styl.nastred(karta)
	Styl.poskocit(karta, 0.5)
	tabule.Parent = bod
	local kusy: { Kus } = {}
	local kusu = 6 + z.davek * 3
	for i = 1, kusu do
		local gem = i <= z.gemy -- velke jsou opravdove gemy, ostatni jen drobne ulomky kolem
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.Material = if gem then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Color = if gem then Styl.TYRKYS else Color3.fromRGB(150, 236, 248)
		p.Size = Vector3.one * (if gem then 1.1 else 0.4)
		p.CFrame = bod.CFrame
		p.Parent = slozka
		local uhel = i / kusu * 2 * math.pi
		table.insert(kusy, {
			p = p,
			v = Vector3.new(math.cos(uhel) * nahoda:NextNumber(3, 7), nahoda:NextNumber(18, 26), math.sin(uhel) * nahoda:NextNumber(3, 7)),
			toci = CFrame.Angles(0.1, 0.14, 0),
		})
	end
	slozka.Parent = workspace
	jiskry(bod.Position, Color3.fromRGB(150, 236, 248), 26, 0.8, 16)
	letet(kusy, kde.Y - 1.8, 2.2)
	slozka:Destroy()
end

-- Cedule nad vozikem: kolik davek ceka, nebo za jak dlouho bude dalsi. Vidi ji jen majitel, ostatni nic nevyberou.
local function cedule(model: Instance): TextLabel?
	local kotva = model:FindFirstChild("Cart")
	if not kotva or model:GetAttribute("Majitel") ~= hrac.UserId then
		return nil
	end
	local gui = kotva:FindFirstChild("CartSign")
	if not gui then
		local nova = Instance.new("BillboardGui")
		nova.Name = "CartSign"
		nova.Size = UDim2.fromOffset(188, 36)
		nova.StudsOffset = Vector3.new(0, 3, 0)
		nova.MaxDistance = 45
		nova.LightInfluence = 0
		local ram = Styl.ram(nova, "Panel", 0, 0, 188, 36, Styl.PANEL, 8)
		Styl.podlozka(ram)
		Obrazky.ikona(ram, "Gemy", UDim2.fromOffset(22, 18), 26)
		Styl.text(ram, "Label", 42, 7, 134, 22, 17, nil, Enum.TextXAlignment.Left)
		nova.Parent = kotva
		gui = nova
	end
	local napis = (gui :: Instance):FindFirstChild("Label", true)
	return if napis and napis:IsA("TextLabel") then napis else nil
end

local function najitStroj(model: Instance): Stroj?
	local works = model:FindFirstChild("Works")
	if not works then
		return nil
	end
	local s: Stroj = { gear = {}, vez = {}, kladivo = nil, kde = (works :: Model):GetPivot().Position }
	for _, p in works:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("Doma") then
			if p.Name == "Gear" then
				table.insert(s.gear, p)
			elseif p.Name == "HeadWheel" then
				table.insert(s.vez, p)
			else
				s.kladivo = p
			end
		end
	end
	return s
end

local function otocit(dily: { BasePart }, uhel: number)
	for _, p in dily do
		p.CFrame = (p:GetAttribute("Doma") :: CFrame) * CFrame.Angles(0, 0, uhel)
	end
end

function Dul.start()
	local stroje: { [Instance]: Stroj } = {}

	Sit.zprava("Dul").OnClientEvent:Connect(function(z: any)
		if z.akce == "otevreno" then
			if z.majitel == hrac.UserId then
				Zvuky.hrat("uderSilny", 0.7)
			end
			rozsypat(z.misto)
		elseif z.akce == "vybrano" then
			if z.majitel == hrac.UserId then
				Zvuky.hrat("zlato", 1)
			end
			if Gemy.videt() then -- soused bez jeskyne o gemech jeste nevi
				gemy(z)
			end
		end
	end)

	-- Dvakrat za sekundu: ktere doly jsou nactene (StreamingEnabled) a co pise cedule
	task.spawn(function()
		while true do
			local nove: { [Instance]: Stroj } = {}
			for _, model in CollectionService:GetTagged(STITEK) do
				local stroj = najitStroj(model)
				if stroj then
					nove[model] = stroj
					local napis = cedule(model)
					if napis then
						local davek = tonumber(model:GetAttribute("Davek")) or 0
						local dalsi = tonumber(model:GetAttribute("Dalsi")) or 0
						napis.Text = if davek > 0
							then Texty.DUL.hotovo(davek, Pravidla.ZASOBA)
							else Texty.DUL.dalsi(math.max(0, math.ceil(dalsi - workspace:GetServerTimeNow())))
						napis.TextColor3 = if davek > 0 then Styl.ZELENA else Styl.TEXT
					end
				end
			end
			stroje = nove
			task.wait(0.5)
		end
	end)

	RunService.PreRender:Connect(function()
		local kamera = workspace.CurrentCamera
		if not kamera then
			return
		end
		local t = os.clock()
		for _, s in stroje do
			if (kamera.CFrame.Position - s.kde).Magnitude < POHYB_DO then
				otocit(s.vez, t * 0.8)
				otocit(s.gear, -t * 1.6)
				local kladivo = s.kladivo
				if kladivo then
					-- Pomalu nahoru, rychle dolu
					local faze = t % 1.4 / 1.4
					local vyska = if faze < 0.8 then faze / 0.8 else 1 - ((faze - 0.8) / 0.2) ^ 2
					kladivo.CFrame = (kladivo:GetAttribute("Doma") :: CFrame) * CFrame.new(0, vyska * 1.3 - 1, 0)
				end
			end
		end
	end)
end

return Dul
