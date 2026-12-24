--!strict
-- Co je ve vzduchu (24. 12.: lepsi celkova atmosfera). Kazde misto ma svuj drobny pohyb:
--   Farmland  ve dne zlaty pyl, v poryvu vetru par listku, vecer svetlusky
--   Blossom   vecer svetlusky (okvetni listky tam sype Controllers/Pocasi)
--   Frost     ledovy prach, ktery se trpyti, a para od ust postav (snih sype Controllers/Pocasi)
--   more      jiskry slunce nebo mesice na hladine
--   jeskyne   pomaly prach v barvach krystalu
-- Kolik ceho je, rika vaha mista z Controllers/Nalada. Zdroje jsou neviditelne dily, ktere jedou s hracem,
-- castice zustavaji ve svete a unasi je workspace.GlobalWind. Pri Rate 0 zdroj nestoji nic.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Kvalita = require(script.Parent.Parent.Kvalita)
local DenNoc = require(script.Parent.DenNoc)
local Nalada = require(script.Parent.Nalada)
local Vitr = require(script.Parent.Vitr)

local Vzduch = {}

local rgb = Color3.fromRGB
local hrac = Players.LocalPlayer
local KROK = 0.1
local JISKRA = "rbxasset://textures/particles/sparkles_main.dds"
local CHUMAC = "rbxasset://textures/particles/smoke_main.dds"
local PARA_DOSAH = 45 -- komu dalsimu je videt para od ust
local PARA_MEZI = 2.6

type Bod = NumberSequenceKeypoint
local function bod(t: number, x: number): Bod
	return NumberSequenceKeypoint.new(t, x)
end

-- Rozsviti se, zustane a zhasne
local KLIDNE = NumberSequence.new({ bod(0, 1), bod(0.15, 0.25), bod(0.8, 0.25), bod(1, 1) })
-- Za zivot dvakrat pohasne (svetlusky, ledovy prach)
local BLIKA = NumberSequence.new({ bod(0, 1), bod(0.15, 0), bod(0.35, 0.85), bod(0.55, 0), bod(0.75, 0.85), bod(0.88, 0.1), bod(1, 1) })
local ZABLESK = NumberSequence.new({ bod(0, 1), bod(0.4, 0.15), bod(0.55, 0.15), bod(1, 1) })

local function prostor(jmeno: string, velikost: Vector3): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = velikost
	p.Parent = workspace
	return p
end

local function zdroj(kde: BasePart, jmeno: string, textura: string, barva: ColorSequence, velikost: NumberSequence, pruhlednost: NumberSequence, zivot: NumberRange): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = jmeno
	e.Texture = textura
	e.Color = barva
	e.Size = velikost
	e.Transparency = pruhlednost
	e.Lifetime = zivot
	e.Speed = NumberRange.new(0.2, 0.9)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.Rate = 0
	e.Enabled = false
	e.Parent = kde
	return e
end

local function pustit(e: ParticleEmitter, rate: number)
	local r = math.floor(rate * 2 + 0.5) / 2 -- po pulkach, at se vlastnost neprepisuje porad
	if e.Rate ~= r then
		e.Rate = r
		e.Enabled = r > 0
	end
end

---------------------------------------------------------------------------------------------------
-- Para od ust na Frostu
---------------------------------------------------------------------------------------------------

local pary: { [Player]: ParticleEmitter } = {}

local function para(h: Player): ParticleEmitter?
	local postava = h.Character
	local hlava = postava and postava:FindFirstChild("Head")
	if not hlava or not hlava:IsA("BasePart") then
		return nil
	end
	local stara = pary[h]
	local uchyt = stara and stara.Parent
	if stara and uchyt and uchyt.Parent == hlava then
		return stara
	end
	if uchyt then
		uchyt:Destroy()
	end
	local a = Instance.new("Attachment")
	a.Name = "FrostBreath"
	a.Position = Vector3.new(0, -hlava.Size.Y * 0.2, -hlava.Size.Z * 0.6)
	local e = Instance.new("ParticleEmitter")
	e.Texture = CHUMAC
	e.Color = ColorSequence.new(rgb(240, 250, 255))
	e.Size = NumberSequence.new({ bod(0, 0.15), bod(1, 0.95) })
	e.Transparency = NumberSequence.new({ bod(0, 0.6), bod(0.3, 0.7), bod(1, 1) })
	e.Lifetime = NumberRange.new(0.8, 1.3)
	e.Speed = NumberRange.new(1.2, 2)
	e.Drag = 1.6
	e.Acceleration = Vector3.new(0, 0.5, 0)
	e.EmissionDirection = Enum.NormalId.Front
	e.SpreadAngle = Vector2.new(12, 12)
	e.Rotation = NumberRange.new(0, 360)
	e.LightInfluence = 0.6
	e.Rate = 0
	e.Parent = a
	a.Parent = hlava
	pary[h] = e
	return e
end

local function zrusitParu(h: Player)
	local e = pary[h]
	pary[h] = nil
	local a = e and e.Parent
	if a then
		a:Destroy()
	end
end

local function dychat(oko: Vector3)
	for _, h in Players:GetPlayers() do
		local postava = h.Character
		if postava and (postava:GetPivot().Position - oko).Magnitude < PARA_DOSAH then
			local e = para(h)
			if e then
				e:Emit(3)
			end
		end
	end
end

---------------------------------------------------------------------------------------------------

function Vzduch.start()
	Kvalita.poPriletu()
	Players.PlayerRemoving:Connect(zrusitParu)

	local okolo = prostor("AirAround", Vector3.new(76, 20, 76))
	local nizko = prostor("Fireflies", Vector3.new(70, 5, 70))
	local hladina = prostor("SeaGlitter", Vector3.new(170, 0.2, 170))

	local pyl = zdroj(okolo, "Pollen", CHUMAC, ColorSequence.new(rgb(255, 238, 170), rgb(255, 250, 222)), NumberSequence.new(0.16, 0.24), KLIDNE, NumberRange.new(5, 8))
	pyl.LightEmission, pyl.LightInfluence = 0.5, 0.3
	pyl.WindAffectsDrag, pyl.Drag = true, 0.35

	local listky = zdroj(okolo, "GustLeaves", CHUMAC, ColorSequence.new(rgb(150, 206, 92), rgb(236, 206, 96)), NumberSequence.new(0.42), KLIDNE, NumberRange.new(3, 5))
	listky.Squash = NumberSequence.new(0.5)
	listky.RotSpeed = NumberRange.new(-160, 160)
	listky.Acceleration = Vector3.new(0, -1.1, 0)
	listky.WindAffectsDrag, listky.Drag = true, 0.9

	local prach = zdroj(okolo, "DiamondDust", JISKRA, ColorSequence.new(rgb(236, 250, 255), rgb(186, 226, 255)), NumberSequence.new(0.2), BLIKA, NumberRange.new(2.5, 4.5))
	prach.LightEmission, prach.LightInfluence = 0.9, 0
	prach.Acceleration = Vector3.new(0, -0.35, 0)
	prach.WindAffectsDrag, prach.Drag = true, 0.25

	local krystal = zdroj(okolo, "CaveMotes", JISKRA, ColorSequence.new(rgb(196, 140, 255), rgb(110, 232, 226)), NumberSequence.new(0.22), BLIKA, NumberRange.new(4, 7))
	krystal.LightEmission, krystal.LightInfluence = 1, 0

	local musky = zdroj(nizko, "Fireflies", JISKRA, ColorSequence.new(rgb(232, 255, 120), rgb(255, 224, 110)), NumberSequence.new(0.4), BLIKA, NumberRange.new(4, 7))
	musky.LightEmission, musky.LightInfluence = 1, 0
	musky.Speed = NumberRange.new(0.4, 1.3)

	local trpyt = zdroj(hladina, "SeaGlitter", JISKRA, ColorSequence.new(rgb(255, 255, 255)), NumberSequence.new(0.75), ZABLESK, NumberRange.new(0.5, 1.1))
	trpyt.LightEmission, trpyt.LightInfluence = 1, 0
	trpyt.Speed = NumberRange.new(0)

	local barvaTrpytu = Color3.new(1, 1, 1)
	local odPary = 0
	while true do
		local dt = task.wait(KROK)
		local kamera = workspace.CurrentCamera
		local postava = hrac.Character
		if not kamera then
			continue
		end
		local oko, ohnisko = kamera.CFrame.Position, kamera.Focus.Position
		local kde = if postava then postava:GetPivot().Position else ohnisko
		local noc = DenNoc.noc()
		local den = 1 - noc
		local jeskyne = Nalada.misto("jeskyne")
		local venku = 1 - jeskyne
		local mira = Kvalita.podil() * (if Kvalita.klid() then 0.5 else 1)
		local farma, frost, blossom = Nalada.misto("farma") * venku, Nalada.misto("frost"), Nalada.misto("blossom")

		okolo.CFrame = CFrame.new(ohnisko + kamera.CFrame.LookVector * Vector3.new(14, 0, 14) + Vector3.new(0, 7, 0))
		nizko.CFrame = CFrame.new(kde + Vector3.new(0, 0.5, 0))

		pustit(pyl, 12 * farma * den * mira)
		local fouka = Vitr.sila(kde.X, kde.Z, workspace:GetServerTimeNow() % 10000)
		pustit(listky, if fouka > 0.7 then 5 * farma * mira else 0)
		pustit(prach, 16 * frost * mira)
		pustit(krystal, 9 * jeskyne * mira)
		pustit(musky, if noc > 0.5 and postava then 16 * noc * mira * math.max(farma, blossom) else 0)

		-- Trpyt: deska lezi tesne nad hladinou, pod travou a plazi ji proto neni videt
		local dopredu = kamera.CFrame.LookVector * Vector3.new(1, 0, 1)
		local smer = if dopredu.Magnitude > 0.05 then dopredu.Unit else Vector3.zero
		hladina.CFrame = CFrame.new(oko.X + smer.X * 70, Config.MORE.HLADINA + 0.35, oko.Z + smer.Z * 70)
		pustit(trpyt, 60 * venku * mira * (if oko.Y < 120 then 1 else 0))
		local slunce = Nalada.vzhled().barvy.opar:Lerp(Color3.new(1, 1, 1), 0.45)
		if math.abs(slunce.R - barvaTrpytu.R) + math.abs(slunce.G - barvaTrpytu.G) + math.abs(slunce.B - barvaTrpytu.B) > 0.03 then
			barvaTrpytu = slunce
			trpyt.Color = ColorSequence.new(slunce)
		end

		if frost > 0.5 then
			odPary += dt
			if odPary >= PARA_MEZI then
				odPary = 0
				dychat(oko)
			end
		elseif next(pary) ~= nil then
			for h in table.clone(pary) do
				zrusitParu(h)
			end
		end
	end
end

return Vzduch
