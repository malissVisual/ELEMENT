--!strict
-- Zive more (24. 12.: vice zivota). Plavec za sebou nechava stopu, penu, kapky od zaberu a bubliny,
-- doprovazi ho hejno rybek a po chvili zelva. V dalce obcas proskoci tri delfini a vyskoci velryba.
--   stopa     u kazdeho plavce do 90 studu od kamery,
--   hejno     jen kdyz hrac plave nebo stoji u skalky s hnizdem; kdyz do nej vpluje, rozprchne se,
--   zelva     po 6 s plavani, 45 s plave vedle; kdo k ni pripluje bliz, tomu udela vykrut,
--   delfini   jednou za 28 az 50 s, velryba jednou za 150 az 240 s, vzdy ve volne vode (Shared.MoreMista)
--             a tam, kam se kamera diva.
-- Vsechno je jen u tohoto hrace, s nicim nekoliduje a nic se neposila.
-- Zkouska ve Studiu: zmena atributu workspace MoreTed posle delfiny hned a velrybu za nimi (nabidka TEST).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Lov = require(ReplicatedStorage.Shared.Lov)
local MoreMista = require(ReplicatedStorage.Shared.MoreMista)
local Skalky = require(ReplicatedStorage.Shared.Skalky)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Sceny = require(script.Parent.Parent.Sceny)
local Zaber = require(script.Parent.Parent.Zaber)
local Zviratka = require(script.Parent.Parent.Zviratka)
local Zvuky = require(script.Parent.Zvuky)

local More = {}

local hrac = Players.LocalPlayer
local nahoda = Random.new()
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local HLADINA = Config.MORE.HLADINA
local VODOROVNE = v(1, 0, 1)
local PENA, VODA = rgb(244, 252, 255), rgb(150, 222, 250)

local slozka: Folder? = nil
local function kam(): Folder
	local s = slozka
	if s and s.Parent == workspace then
		return s
	end
	local nova = Instance.new("Folder")
	nova.Name = "SeaLife"
	nova.Parent = workspace
	slozka = nova
	return nova
end

-- Kruh, ktery se rozbehne po hladine
local function kruh(misto: Vector3, od: number, az: number, doba: number)
	local p = Sceny.kotva(kam(), "Ripple", v(misto.X, HLADINA + 0.14, misto.Z), doba + 0.1)
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.SmoothPlastic
	p.Color = PENA
	p.CastShadow = false
	p.Transparency = 0.35
	p.Size = v(0.08, od, od)
	p.CFrame = cf(p.Position) * rot(0, 0, math.pi / 2)
	TweenService:Create(p, TweenInfo.new(doba, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = v(0.08, az, az), Transparency = 1 }):Play()
end

local function cakni(misto: Vector3, sila: number)
	local dole = v(misto.X, HLADINA + 0.2, misto.Z)
	Sceny.castice("SeaSplash", dole, {
		barva = PENA, barva2 = VODA, pocet = math.floor(14 + 8 * sila), velikost = 0.5 * sila,
		rychlost = NumberRange.new(5 * math.sqrt(sila), 13 * math.sqrt(sila)), zivot = NumberRange.new(0.5, 0.6 + 0.3 * math.sqrt(sila)),
		rozptyl = 38, tiha = 26,
	})
	kruh(dole, 1.2 * sila, 6 * sila, 0.7 + 0.15 * sila)
end

---------------------------------------------------------------------------------------------------
-- Stopa za plavcem
---------------------------------------------------------------------------------------------------

type Plavec = {
	dil: Part,
	stopa: Trail,
	pena: ParticleEmitter,
	bubliny: ParticleEmitter,
	zabery: { ParticleEmitter },
	minule: Vector3,
	smer: Vector3,
	odZaberu: number,
	strana: number,
}

local plavci: { [Player]: Plavec } = {}

local function novyPlavec(kde: Vector3): Plavec
	local dil = Sceny.kotva(kam(), "Swimmer", kde)
	local function bod(x: number, y: number, z: number): Attachment
		local a = Instance.new("Attachment")
		a.Position = v(x, y, z)
		a.Parent = dil
		return a
	end
	local stopa = Instance.new("Trail")
	stopa.Attachment0, stopa.Attachment1 = bod(-0.9, 0, 1), bod(0.9, 0, 1)
	stopa.FaceCamera = false -- lezi na hladine a za plavcem se rozsiruje
	stopa.Lifetime = 1.7
	stopa.MinLength = 0.3
	stopa.WidthScale = NumberSequence.new(0.8, 3.4)
	stopa.Color = ColorSequence.new(PENA, VODA)
	stopa.Transparency = NumberSequence.new(0.42, 1)
	stopa.LightInfluence = 1
	stopa.Enabled = false
	stopa.Parent = dil
	local function castice(rodic: Instance, barva: Color3): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(barva)
		e.Rotation = NumberRange.new(0, 360)
		e.Rate = 0
		e.Parent = rodic
		return e
	end
	local pena = castice(dil, PENA)
	pena.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	pena.Speed = NumberRange.new(0.05)
	pena.Lifetime = NumberRange.new(0.9, 1.5)
	pena.Size = NumberSequence.new(0.7, 2.8)
	pena.Transparency = NumberSequence.new(0.4, 1)
	pena.EmissionDirection = Enum.NormalId.Top
	local bubliny = castice(bod(0, -2.4, 0.4), rgb(216, 246, 255))
	bubliny.Speed = NumberRange.new(1.6, 3)
	bubliny.SpreadAngle = Vector2.new(35, 35)
	bubliny.Lifetime = NumberRange.new(0.7, 1.1)
	bubliny.Size = NumberSequence.new(0.18, 0.5)
	bubliny.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.85, 0.2), NumberSequenceKeypoint.new(1, 1) })
	local zabery: { ParticleEmitter } = {}
	for _, strana in { -1, 1 } do
		local e = castice(bod(strana * 1.7, 0.1, -0.8), PENA)
		e.Speed = NumberRange.new(4, 8)
		e.SpreadAngle = Vector2.new(28, 28)
		e.Acceleration = v(0, -26, 0)
		e.Lifetime = NumberRange.new(0.35, 0.6)
		e.Size = NumberSequence.new(0.42, 0.1)
		table.insert(zabery, e)
	end
	return { dil = dil, stopa = stopa, pena = pena, bubliny = bubliny, zabery = zabery, minule = kde, smer = Vector3.zAxis, odZaberu = 0, strana = 1 }
end

local function zrusitPlavce(kdo: Player)
	local p = plavci[kdo]
	if p then
		p.dil:Destroy()
		plavci[kdo] = nil
	end
end

-- Stred tela plavce lezi u hladiny. Stav Swimming vidi klient spolehlive jen u sve postavy.
local function plave(koren: BasePart): boolean
	local y = koren.Position.Y - HLADINA
	return y < 1.2 and y > -Config.MORE.HLOUBKA
end

local function korenHrace(kdo: Player): BasePart?
	local postava = kdo.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	return if koren and koren:IsA("BasePart") then koren else nil
end

local function stopy(dt: number, oko: Vector3)
	for kdo in plavci do
		if kdo.Parent == nil then
			zrusitPlavce(kdo)
		end
	end
	for _, kdo in Players:GetPlayers() do
		local koren = korenHrace(kdo)
		if not koren or not plave(koren) or (koren.Position - oko).Magnitude > 90 then
			zrusitPlavce(kdo)
			continue
		end
		local kde = v(koren.Position.X, HLADINA + 0.16, koren.Position.Z)
		local p = plavci[kdo]
		if not p then
			p = novyPlavec(kde)
			plavci[kdo] = p
		end
		local posun = (kde - p.minule)
		p.minule = kde
		if posun.Magnitude > 12 then
			p.stopa:Clear() -- presun, ne plavani
			posun = Vector3.zero
		end
		local rychlost = posun.Magnitude / math.max(dt, 1 / 240)
		if posun.Magnitude > 0.01 then
			local smer = p.smer:Lerp(posun.Unit, math.min(1, dt * 9))
			p.smer = if smer.Magnitude > 0.05 then smer.Unit else posun.Unit
		end
		p.dil.CFrame = CFrame.lookAt(kde, kde + p.smer)
		local jede = rychlost > 2.5
		local uHladiny = koren.Position.Y > HLADINA - 3.5
		p.stopa.Enabled = jede and uHladiny
		p.pena.Rate = if uHladiny then (if jede then 9 else 2) else 0
		p.bubliny.Rate = if jede then 12 else 4
		p.odZaberu += dt
		if jede and uHladiny and p.odZaberu > 0.5 then
			p.odZaberu = 0
			p.strana = 3 - p.strana
			p.zabery[p.strana]:Emit(4)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Hejno rybek
---------------------------------------------------------------------------------------------------

local RYB = 9
local BARVY_RYB = { rgb(255, 150, 60), rgb(255, 214, 84), rgb(255, 122, 140) }

type Hejno = {
	model: Model,
	dily: { BasePart },
	ramy: { CFrame },
	mista: { Vector3 },
	rychlosti: { Vector3 },
	stred: Vector3,
	konec: number?, -- od kdy se potapi
	naposled: Vector3?, -- kde stoji dily
}
local hejno: Hejno? = nil

local function noveHejno(uHrace: Vector3): Hejno
	local model = Instance.new("Model")
	model.Name = "FishSchool"
	local uhel = nahoda:NextNumber(0, 2 * math.pi)
	local h: Hejno = { model = model, dily = {}, ramy = {}, mista = {}, rychlosti = {}, stred = v(uHrace.X + math.cos(uhel) * 18, HLADINA - 7, uHrace.Z + math.sin(uhel) * 18), konec = nil, naposled = nil }
	for i = 1, RYB do
		local barva = BARVY_RYB[i % #BARVY_RYB + 1]
		local m = 0.8 + (i % 3) * 0.2
		for j, d in { { "Fish", v(0.5, 0.8, 1.7), barva }, { "FishTail", v(0.16, 0.9, 0.6), barva:Lerp(rgb(255, 255, 255), 0.4) } } :: { { any } } do
			local p = Studs.dil(model, d[1], cf(h.stred), d[2] * m, d[3])
			p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
			p.Material = Enum.Material.SmoothPlastic
			h.dily[(i - 1) * 2 + j] = p
			h.ramy[(i - 1) * 2 + j] = p.CFrame
		end
		h.mista[i] = h.stred + v(nahoda:NextNumber(-3, 3), nahoda:NextNumber(-1, 1), nahoda:NextNumber(-3, 3))
		h.rychlosti[i] = Vector3.zero
	end
	model.Parent = kam()
	return h
end

local function pohnoutHejno(dt: number, ted: number, uHrace: Vector3, uVody: boolean)
	local h = hejno
	if not h then
		if uVody then
			hejno = noveHejno(uHrace)
		end
		return
	end
	if not uVody and not h.konec then
		h.konec = ted
	elseif uVody and h.konec then
		h.konec = nil
	end
	local konec = h.konec
	if (konec and ted - konec > 3) or h.model.Parent == nil or (h.stred - uHrace).Magnitude > 90 then
		h.model:Destroy()
		hejno = nil
		return
	end
	-- Hejno krouzi kolem plavce tesne pod hladinou
	local a = ted * 0.4
	local cil = v(uHrace.X + math.cos(a) * 8.5, HLADINA - (if konec then 14 else 1.5), uHrace.Z + math.sin(a) * 8.5)
	h.stred = h.stred:Lerp(cil, math.min(1, dt * 1.3))
	for i = 1, RYB do
		local r = 1.2 + (i % 4) * 0.8
		local b = i * 2.4 + ted * 0.25
		local misto = h.stred + v(math.cos(b) * r, 0.35 * math.sin(ted * 1.4 + i), math.sin(b) * r)
		local kde = h.mista[i]
		local chce = (misto - kde) * 2.2
		if chce.Magnitude > 13 then
			chce = chce.Unit * 13
		end
		local ode = (kde - uHrace) * VODOROVNE
		if ode.Magnitude < 4.5 then
			-- Plavec vplul do hejna: rozprchne se
			chce = (if ode.Magnitude > 0.1 then ode.Unit else Vector3.xAxis) * 20
		end
		local rychlost = h.rychlosti[i]:Lerp(chce, math.min(1, dt * 4.5))
		h.rychlosti[i] = rychlost
		kde += rychlost * dt
		if not konec then
			kde = v(kde.X, math.min(kde.Y, HLADINA - 0.9), kde.Z)
		end
		h.mista[i] = kde
		local smer = if rychlost.Magnitude > 0.05 then v(rychlost.X, rychlost.Y * 0.4, rychlost.Z) else Vector3.zAxis
		if (smer * VODOROVNE).Magnitude < 0.02 then
			smer = Vector3.zAxis
		end
		local telo = CFrame.lookAt(kde, kde + smer) * rot(0, 0.16 * math.sin(ted * 13 + i * 2), 0)
		h.ramy[i * 2 - 1] = telo
		h.ramy[i * 2] = telo * cf(0, 0, 0.8) * rot(0, 0.6 * math.sin(ted * 13 + i * 2 - 1), 0) * cf(0, 0, 0.3)
	end
	local kamera = workspace.CurrentCamera
	local minule = h.naposled
	if minule and kamera and not Zaber.vidi(kamera, h.stred, 14) and not Zaber.vidi(kamera, minule, 14) then
		return -- mimo zaber hejno plave dal jen ve vypoctu
	end
	h.naposled = h.stred
	workspace:BulkMoveTo(h.dily, h.ramy, Enum.BulkMoveMode.FireCFrameChanged)
end

---------------------------------------------------------------------------------------------------
-- Zelva
---------------------------------------------------------------------------------------------------

local MERITKO_ZELVY = 0.95

type Zelva = { tvor: Zviratka.Zviratko, kde: Vector3, uhel: number, od: number, trikOd: number, dalsiTrik: number, odplouva: boolean }
local zelva: Zelva? = nil
local dalsiZelva = 0

local function pohnoutZelvu(dt: number, ted: number, uHrace: Vector3, plaveUz: number)
	local z = zelva
	if not z then
		if plaveUz > 6 and ted >= dalsiZelva then
			dalsiZelva = ted + 2
			local a = nahoda:NextNumber(0, 2 * math.pi)
			local kde = v(uHrace.X + math.cos(a) * 24, HLADINA - 8, uHrace.Z + math.sin(a) * 24)
			if MoreMista.volno(kde.X, kde.Z, 2, MoreMista.PRISTAV) then
				local tvor = Zviratka.nove("zelva", MERITKO_ZELVY)
				tvor.model.Name = "Turtle"
				tvor.postavit(cf(kde), ted, "plave")
				tvor.model.Parent = kam()
				zelva = { tvor = tvor, kde = kde, uhel = a, od = ted, trikOd = -10, dalsiTrik = 0, odplouva = false }
			end
		end
		return
	end
	local kHraci = (uHrace - z.kde) * VODOROVNE
	-- Do melciny u ostrova ani na breh skalky za hracem neleze
	if plaveUz <= 0 or ted - z.od > 45 or kHraci.Magnitude > 70 or not MoreMista.volno(z.kde.X, z.kde.Z, -3, MoreMista.PRISTAV) then
		z.odplouva = true
	end
	if z.tvor.model.Parent == nil or (z.odplouva and z.kde.Y < HLADINA - 10) then
		z.tvor.model:Destroy()
		zelva = nil
		dalsiZelva = ted + 35
		return
	end
	-- Plave po boku hrace; bok se pomalu meni, takze ho obcas obepluje
	local bok = ted * 0.22
	local cil = v(uHrace.X + math.cos(bok) * 6.5, 0, uHrace.Z + math.sin(bok) * 6.5)
	local kCili = (cil - z.kde) * VODOROVNE
	local rychlost = if z.odplouva then 7 else math.clamp(kCili.Magnitude * 1.1, 1.6, 17)
	if not z.odplouva and kCili.Magnitude > 0.5 then
		local chce = math.atan2(-kCili.X, -kCili.Z)
		local rozdil = (chce - z.uhel + math.pi) % (2 * math.pi) - math.pi
		z.uhel += math.clamp(rozdil, -2.4 * dt, 2.4 * dt)
	end
	local smer = v(-math.sin(z.uhel), 0, -math.cos(z.uhel))
	local hloubka = if z.odplouva then HLADINA - 14 else HLADINA - 0.75 + 0.2 * math.sin(ted * 1.3)
	local y = z.kde.Y + math.clamp(hloubka - z.kde.Y, -4 * dt, 4 * dt)
	z.kde = v(z.kde.X, y, z.kde.Z) + smer * (rychlost * dt)
	if kHraci.Magnitude < 4.8 and ted >= z.dalsiTrik and not z.odplouva and y > HLADINA - 1.6 then
		z.trikOd, z.dalsiTrik = ted, ted + 7
		cakni(z.kde, 1.2)
		Zvuky.hrat("plod", 0.8)
	end
	local u = (ted - z.trikOd) / 1.1
	local vykrut = if u < 1 then 2 * math.pi * Sceny.hladce(u) else 0
	local skok = if u < 1 then 1.8 * math.sin(math.pi * u) else 0
	z.tvor.postavit(cf(z.kde + v(0, skok, 0)) * rot(0, z.uhel, 0) * rot(math.clamp((hloubka - y) * 0.12, -0.5, 0.5), 0, vykrut), ted, "plave", if rychlost > 5 then 1 else 0.6)
end

---------------------------------------------------------------------------------------------------
-- Delfini a velryba v dalce
---------------------------------------------------------------------------------------------------

local paprsek = RaycastParams.new()
paprsek.IgnoreWater = true
paprsek.FilterType = Enum.RaycastFilterType.Exclude

-- Volna voda v zaberu kamery: stred a smer plavby napric pohledem. pul = kolik studu na obe strany.
local function najitMisto(kamera: Camera, od: number, az: number, okraj: number, pul: number): (Vector3?, Vector3)
	local oko = kamera.CFrame.Position
	local pohled = kamera.CFrame.LookVector * VODOROVNE
	if pohled.Magnitude < 0.05 then
		return nil, Vector3.xAxis
	end
	local pristav = if Lov.state(workspace:GetServerTimeNow()).phase == "closed" then MoreMista.PRISTAV else MoreMista.TRATE
	local stred = math.atan2(pohled.Z, pohled.X)
	local postava = hrac.Character
	paprsek.FilterDescendantsInstances = if postava then { postava } else {}
	for _ = 1, 8 do -- pokusu naraz malo, aby hledani nezdrzelo snimek; kdo neuspeje, zkusi to brzy znovu
		local a = stred + nahoda:NextNumber(-0.55, 0.55)
		local dal = nahoda:NextNumber(od, az)
		local bod = v(oko.X + math.cos(a) * dal, HLADINA, oko.Z + math.sin(a) * dal)
		local s = a + math.pi / 2 + nahoda:NextNumber(-0.4, 0.4)
		local smer = v(math.cos(s), 0, math.sin(s)) * (if nahoda:NextNumber() < 0.5 then 1 else -1)
		local volno = true
		for i = -2, 2 do
			local m = bod + smer * (pul * i / 2)
			if not MoreMista.volno(m.X, m.Z, okraj, pristav) then
				volno = false
				break
			end
		end
		if volno and not workspace:Raycast(oko, bod + v(0, 4, 0) - oko, paprsek) then
			return bod, smer
		end
	end
	return nil, Vector3.xAxis
end

local DELFINU, SKOKU = 3, 3
local DOBA_SKOKU, POD_VODOU = 1.3, 0.55
local DELKA_SKOKU, DELKA_POD, VYSKA_SKOKU = 18, 6, 6.5

type Hra = { start: number, od: Vector3, smer: Vector3, nad: { boolean } }
local delfini: { Zviratka.Zviratko } = {}
local hra: Hra? = nil
local dalsiDelfini = math.huge

local function pohnoutDelfiny(ted: number, kamera: Camera, plavu: boolean)
	local h = hra
	if not h then
		if ted < dalsiDelfini then
			return
		end
		local pul = SKOKU * (DELKA_SKOKU + DELKA_POD) / 2
		-- K plavci priplavou bliz
		local bod, smer = najitMisto(kamera, if plavu then 32 else 50, if plavu then 80 else 150, 8, pul)
		if not bod then
			dalsiDelfini = ted + 0.85
			return
		end
		for i = #delfini + 1, DELFINU do
			local d = Zviratka.nove("delfin", 0.95 + 0.15 * (i % 2))
			d.model.Name = "Dolphin"
			table.insert(delfini, d)
		end
		hra = { start = ted, od = bod - smer * pul, smer = smer, nad = {} }
		return
	end
	local boky = v(-h.smer.Z, 0, h.smer.X)
	local cyklus = DOBA_SKOKU + POD_VODOU
	local hotovo = true
	for i, d in delfini do
		local t = ted - h.start - (i - 1) * 0.42
		local n = math.floor(t / cyklus)
		if t < 0 or n >= SKOKU then
			if d.model.Parent then d.model.Parent = nil end
			hotovo = hotovo and t > 0
			continue
		end
		hotovo = false
		local f = (t - n * cyklus) / DOBA_SKOKU
		local dal, y, sklon, prohnuti: number
		if f <= 1 then
			dal = n * (DELKA_SKOKU + DELKA_POD) + f * DELKA_SKOKU
			y = -2 + (VYSKA_SKOKU + 2) * 4 * f * (1 - f)
			sklon = math.atan2((VYSKA_SKOKU + 2) * 4 * (1 - 2 * f), DELKA_SKOKU)
			prohnuti = 1 - 2 * math.abs(2 * f - 1)
		else
			local g = (f - 1) * DOBA_SKOKU / POD_VODOU
			dal = n * (DELKA_SKOKU + DELKA_POD) + DELKA_SKOKU + g * DELKA_POD
			y = -2 - 2.5 * math.sin(math.pi * g)
			sklon = -1 + 2 * g
			prohnuti = -1
		end
		local kde = h.od + h.smer * dal + boky * ((i - 2) * 5) + v(0, y, 0)
		local nad = y > 0.3
		if nad ~= (h.nad[i] == true) then
			h.nad[i] = nad
			cakni(kde, if nad then 1.3 else 2)
		end
		if not d.model.Parent then d.model.Parent = kam() end
		d.postavit(CFrame.lookAt(kde, kde + h.smer) * rot(sklon, 0, 0), ted + i, "skok", prohnuti)
	end
	if hotovo then
		hra = nil
		dalsiDelfini = ted + nahoda:NextNumber(28, 50)
	end
end

type Vyskok = { start: number, od: Vector3, smer: Vector3, fuk: boolean, ven: boolean, dopad: boolean }
local velryba: Zviratka.Zviratko? = nil
local vyskok: Vyskok? = nil
local dalsiVelryba = math.huge
local HRBET, POTOPENI, LET = 3.2, 1.8, 3.4 -- vyplave s fontankou, potopi se a vyskoci

local function pohnoutVelrybu(ted: number, kamera: Camera)
	local w = vyskok
	if not w then
		if ted < dalsiVelryba then
			return
		end
		local bod, smer = najitMisto(kamera, 105, 270, 24, 26)
		if not bod then
			dalsiVelryba = ted + 1.4
			return
		end
		velryba = velryba or Zviratka.nove("velryba", 0.85)
		vyskok = { start = ted, od = bod - smer * 26, smer = smer, fuk = false, ven = false, dopad = false }
		return
	end
	local tvor = velryba :: Zviratka.Zviratko
	local t = ted - w.start
	if t > HRBET + POTOPENI + LET then
		tvor.model.Parent = nil
		vyskok = nil
		dalsiVelryba = ted + nahoda:NextNumber(150, 240)
		return
	end
	if not tvor.model.Parent then
		tvor.model.Name = "Whale"
		tvor.model.Parent = kam()
	end
	local dal, y, sklon, naklon, prohnuti = 0, 0, 0, 0, 0
	if t < HRBET then
		dal = t * 6
		y = -15 + 12 * Sceny.hladce(t / 1.6)
		prohnuti = 0.3
		if t > 1.5 and not w.fuk then
			-- Fontanka z hrbetu
			w.fuk = true
			local kde = w.od + w.smer * (dal + 7) + v(0, 1.6, 0)
			Sceny.castice("WhaleSpout", kde, {
				barva = PENA, barva2 = VODA, pocet = 60, velikost = 1.5,
				rychlost = NumberRange.new(18, 27), zivot = NumberRange.new(0.9, 1.5), rozptyl = 9, tiha = 26,
			})
			kruh(kde, 8, 22, 1.4)
		end
	elseif t < HRBET + POTOPENI then
		-- Potopi se po hlave, naposled ukaze ocas
		local u = (t - HRBET) / POTOPENI
		dal = HRBET * 6 + u * 9
		y = -3 - 17 * u * u
		sklon = -0.75 * Sceny.hladce(u * 1.4)
		prohnuti = -1.4 * math.sin(math.pi * u)
	else
		local u = (t - HRBET - POTOPENI) / LET
		dal = HRBET * 6 + 9 + u * 17
		y = -21 + 29 * math.sin(math.pi * u) ^ 0.8
		local prekloneni = Sceny.hladce((u - 0.32) / 0.5)
		sklon = 1.15 - 1.4 * prekloneni
		naklon = 0.9 * prekloneni
		prohnuti = 0.9 * math.sin(math.pi * u)
		local kde = w.od + w.smer * dal
		if u > 0.16 and not w.ven then
			w.ven = true
			cakni(kde + w.smer * 6, 5)
		elseif u > 0.76 and not w.dopad then
			w.dopad = true
			cakni(kde + w.smer * 8, 8)
			cakni(kde - w.smer * 4, 6)
			kruh(kde, 20, 74, 2.4)
			kruh(kde, 8, 46, 1.6)
		end
	end
	local kde = w.od + w.smer * dal + v(0, HLADINA + y, 0)
	tvor.postavit(CFrame.lookAt(kde, kde + w.smer) * rot(sklon, 0, naklon), ted * 0.45, "skok", prohnuti)
end

---------------------------------------------------------------------------------------------------

local plaveOd: number? = nil -- od kdy hrac plave
local naposled = -100 -- kdy naposled plaval

local function uSkalky(kde: Vector3): boolean
	for _, m in Skalky.MISTA do
		if ((Skalky.poloha(m).Position - kde) * VODOROVNE).Magnitude < 30 then
			return true
		end
	end
	return false
end

local stojiUSkalky = false
local dalsiKontrola = 0

local function krok(dt: number)
	local kamera = workspace.CurrentCamera
	if not kamera then
		return
	end
	dt = math.min(dt, 0.1)
	local ted = os.clock()
	local koren = korenHrace(hrac)
	stopy(dt, kamera.CFrame.Position)
	local uHrace = if koren then koren.Position else kamera.CFrame.Position
	local plavu = koren ~= nil and plave(koren)
	if plavu then
		plaveOd = plaveOd or ted
		naposled = ted
	elseif ted - naposled > 3 then
		plaveOd = nil
	end
	if ted >= dalsiKontrola then
		dalsiKontrola = ted + 0.5
		stojiUSkalky = koren ~= nil and uSkalky(uHrace)
	end
	local od = plaveOd
	pohnoutHejno(dt, ted, uHrace, od ~= nil or stojiUSkalky)
	pohnoutZelvu(dt, ted, uHrace, if od then ted - od else 0)
	-- Novou podivanou nezacinat na trati a behem scen s kamerou, rozehranou dohrat
	local volno = hrac:GetAttribute("OnCourse") ~= true and not Sceny.beziFilm()
	if volno or hra then
		pohnoutDelfiny(ted, kamera, plavu)
	end
	if volno or vyskok then
		pohnoutVelrybu(ted, kamera)
	end
end

function More.start()
	local ted = os.clock()
	dalsiDelfini = ted + nahoda:NextNumber(14, 22)
	dalsiVelryba = ted + nahoda:NextNumber(70, 110)
	if RunService:IsStudio() then
		workspace:GetAttributeChangedSignal("MoreTed"):Connect(function()
			dalsiDelfini = 0
			dalsiVelryba = os.clock() + 7
		end)
	end
	RunService.PreRender:Connect(krok)
end

return More
