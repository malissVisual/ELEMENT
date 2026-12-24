--!strict
-- Nalada trati lovu vajec (24. 12.): ridi krajinu z client/TrateSvet. Postavi ji, kdyz kapitan priplouva,
-- vysouva ji z more spolu s plosinami (stejny cas Lov.lift), hybe s ni, kdyz je hrac nablizku, a po lovu ji
-- potopi s bublinami a smaze. K tomu barva svetla podle trati (vrstva sceny v Controllers/Nalada) a u Krakena
-- dest a blesky.
-- Vsechno je jen u tohoto hrace, bez kolize. Plosiny a jejich casy patri BlackwakeMotion, na ty se nesaha:
-- odtud se jen vlni chapadla a hybou zornice krakena, ktere stoji na mori s trati.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Course = require(ReplicatedStorage.Shared.Blackwake)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Obloha = require(ReplicatedStorage.Shared.Obloha)
local Sceny = require(script.Parent.Parent.Sceny)
local Svet = require(script.Parent.Parent.TrateSvet)
local TrateDojem = require(script.Parent.Parent.TrateDojem)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)
local NaladaSveta = require(script.Parent.Nalada)

local Nalada = {}

local hrac = Players.LocalPlayer
local v, cf, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local SEA = Course.SEA
local PRIPRAVA = 9 -- sekund pred prvni plosinou se krajina zacne stavet
local NA_SNIMEK = 0.003 -- kolik sekund z jednoho snimku smi stavba zabrat
local BLIZKO, DALEKO = 130, 300 -- studu od kamery: plynuly pohyb, kazdy ctvrty snimek, dal uz nic
local CASTICE_OD = 190
local PENA, FIALOVA = rgb(224, 246, 255), rgb(190, 150, 255)

-- Barva svetla na trati: vrak v zelene mlze, laguna v ruzovem oparu, u Krakena fialova bourka.
-- Opar houstne jen malo, dalsi plosiny a brana musi byt videt.
local BARVY: { [string]: Obloha.Uprava } = {
	blackwake = {
		krat = { nadech = v(0.85, 0.945, 0.945), opar = v(0.86, 1, 0.97), voda = v(0.85, 0.95, 0.9) },
		plus = { kontrast = 0.07, sytost = -0.1, svetlost = -0.03, hustota = 0.02 },
	},
	lagoon = {
		krat = { nadech = v(1, 0.945, 1), opar = v(1.06, 0.93, 1.03), voda = v(1.5, 1.05, 1.02) },
		plus = { kontrast = 0.04, sytost = 0.1, svetlost = 0.01, zare = 0.05 },
	},
	kraken = {
		krat = { nadech = v(0.84, 0.82, 0.985), opar = v(0.72, 0.68, 0.86), dalka = v(0.7, 0.62, 0.9), mraky = v(0.55, 0.52, 0.7), kostky = v(0.55, 0.52, 0.7), voda = v(1.1, 0.72, 0.85) },
		plus = { kontrast = 0.1, sytost = -0.02, svetlost = -0.06, pokryti = 0.25, paprsky = -0.1 },
	},
}
local ZABLESK: Obloha.Uprava = { plus = { svetlost = 0.09 } }

type Krajina = { id: string, start: number, model: Model, kusy: { Svet.Kus }, zije: boolean }
type Chapadlo = { pata: CFrame, strana: number, dily: { BasePart }, clanek: { number }, prisavka: { boolean }, ram: { CFrame } }

local krajina: Krajina? = nil

local function zrusit()
	local k = krajina
	if k then
		k.zije = false
		k.model:Destroy()
		krajina = nil
	end
end

local function postavit(c: Course.Course, start: number)
	zrusit()
	local model = Instance.new("Model")
	model.Name = "CourseScenery"
	model.Parent = workspace
	local nova: Krajina = { id = c.id, start = start, model = model, kusy = {}, zije = true }
	krajina = nova
	task.spawn(function()
		local od = os.clock()
		for _, stavba in Svet.stavby(c) do
			if os.clock() - od > NA_SNIMEK then
				task.wait()
				od = os.clock()
			end
			if not nova.zije then return end
			local kus = stavba()
			if kus then
				Svet.dokoncit(kus)
				table.insert(nova.kusy, kus)
			end
		end
	end)
end

-- Polozi kus tam, kde ma byt. Vraci, jestli se s nim hnulo.
local function hybat(k: Svet.Kus, zdvih: number, t: number, snimek: number, i: number, oko: Vector3, lupa: number, rodic: Model)
	local zmena = k.zdvih ~= zdvih
	if zmena then
		k.zdvih = zdvih
		k.model.Parent = if zdvih > 0 then rodic else nil
		if k.nebe then
			-- Mraky, vejce a mlha se neplavi vodou, jen se vynori ze vzduchu
			for j, p in k.dily do p.Transparency = 1 - (1 - k.pruhlednost[j]) * zdvih end
		end
	end
	if zdvih <= 0 then return end
	if not zmena then
		if not k.hybat then return end
		local dal = (k.koren.Position - oko).Magnitude * lupa
		if dal > DALEKO or (dal > BLIZKO and (snimek + i) % 4 ~= 0) then return end
	end
	-- Stejny pohyb jako plosiny: vyskoci kousek nad hladinu a dosedne
	local y = if k.nebe or zdvih >= 1 then 0 else 1.4 * math.sin(math.pi * zdvih) - k.hloubka * (1 - Sceny.ven(zdvih))
	local koren = cf(0, y, 0) * k.koren
	if k.hybat then k.hybat(k, koren, t) else Svet.tuhe(k, koren) end
	workspace:BulkMoveTo(k.dily, k.ram, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Chapadla trati postavil server. Dokud trat stoji na miste, vlni se; na zacatku a na konci jsou v klidu,
-- at navazou na vyjezd a potopeni, ktere pocita BlackwakeMotion.
local function najitChapadla(trat: Instance): { Chapadlo }
	local seznam: { Chapadlo } = {}
	for _, model in trat:GetChildren() do
		local strana = model:GetAttribute("Side")
		if model.Name ~= "Tentacle" or not model:IsA("Model") or typeof(strana) ~= "number" then continue end
		local ch: Chapadlo = { pata = model.WorldPivot, strana = strana, dily = {}, clanek = {}, prisavka = {}, ram = {} }
		for _, p in model:GetChildren() do
			local i = p:GetAttribute("Joint")
			if p:IsA("BasePart") and typeof(i) == "number" and Svet.CHAPADLO[i] then
				table.insert(ch.dily, p)
				table.insert(ch.clanek, i)
				table.insert(ch.prisavka, p.Name == "Sucker")
				table.insert(ch.ram, p.CFrame)
			end
		end
		table.insert(seznam, ch)
	end
	return seznam
end

local clanky: { CFrame } = {}
local function vlnit(ch: Chapadlo, t: number, sila: number)
	Svet.chapadlo(Svet.CHAPADLO, ch.pata, ch.strana, t + ch.pata.X, 0.07 * sila, 1 + 0.06 * sila * math.sin(t * 0.9 + ch.pata.Z), clanky)
	for j, i in ch.clanek do
		ch.ram[j] = clanky[i] * (if ch.prisavka[j] then Svet.prisavka(Svet.CHAPADLO[i], ch.strana) else CFrame.identity)
	end
	workspace:BulkMoveTo(ch.dily, ch.ram, Enum.BulkMoveMode.FireCFrameChanged)
end

local function bublinky(misto: Vector3)
	local dil = Sceny.kotva(workspace, "SinkBubbles", misto, 4)
	dil.Size = v(5, 0.4, 5)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(PENA)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.8, 1.7), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.1, 0.6)
	e.Lifetime = NumberRange.new(0.5, 1.1)
	e.Speed = NumberRange.new(3, 7)
	e.SpreadAngle = Vector2.new(16, 16)
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 26
	e.Parent = dil
	task.delay(2.4, function() e.Enabled = false end)
end

local function dest(): (Part, ParticleEmitter)
	local dil = Sceny.kotva(workspace, "StormRain", Vector3.zero)
	dil.Size = v(70, 1, 70)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(rgb(196, 214, 255))
	e.Size = NumberSequence.new(0.5)
	e.Squash = NumberSequence.new(2.2)
	e.Transparency = NumberSequence.new(0.45)
	e.Lifetime = NumberRange.new(0.6, 0.75)
	e.Speed = NumberRange.new(58, 70)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.Orientation = Enum.ParticleOrientation.VelocityParallel
	e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	e.LightInfluence = 0.3
	e.Rate, e.Enabled = 0, false
	e.Parent = dil
	return dil, e
end

local function zvuk(soubor: string, vyska: number, hlasitost: number)
	local z = Instance.new("Sound")
	z.SoundId = "rbxasset://sounds/" .. soubor
	z.PlaybackSpeed, z.Volume = vyska, hlasitost
	z.Parent = workspace
	z:Play()
	Debris:AddItem(z, 6)
end

-- Blesk z mraku do more za vrakem. Jen jeden kratky zablesk, zadne blikani.
local function blesk(nahoda: Random): Vector3
	local uhel = math.rad(nahoda:NextNumber(-60, 170)) -- mimo stranu, odkud hrac prichazi
	local dole = Course.MAST + v(math.cos(uhel), 0, math.sin(uhel)) * nahoda:NextNumber(58, 86)
	local bod = dole + v(nahoda:NextNumber(-14, 14), 92, nahoda:NextNumber(-14, 14))
	for i = 1, 6 do
		local dalsi = if i == 6 then dole else bod:Lerp(dole, 1 / (7 - i)) + v(nahoda:NextNumber(-7, 7), 0, nahoda:NextNumber(-7, 7))
		local p = Instance.new("Part")
		p.Name = "Lightning"
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = rgb(236, 226, 255)
		p.Size = v(1.5 - i * 0.12, 1.5 - i * 0.12, (dalsi - bod).Magnitude + 0.6)
		p.CFrame = CFrame.lookAt(bod:Lerp(dalsi, 0.5), dalsi)
		p.Parent = workspace
		Debris:AddItem(p, 0.24)
		bod = dalsi
	end
	return dole
end

function Nalada.start()
	if not Config.PROTOTYP.LOV then return end
	-- BlackwakeMotion si nejdriv zapise klidove polohy vsech dilu trati. Teprve potom se s nimi smi hybat.
	ReplicatedStorage:WaitForChild("SunkenCourses")
	local pristav = workspace:WaitForChild("Harbor")
	local nahoda = Random.new()

	local barvaTed: Obloha.Uprava = BARVY.blackwake
	local sila, zablesk = 0, 0
	local mrholeni: Part? = nil
	local kapky: ParticleEmitter? = nil

	local chapadla: { Chapadlo } = {}
	local zornice: { { dil: BasePart, klid: CFrame } } = {}
	local ziveOd: number? = nil -- odkdy trat stoji cela na miste a smi se s jejimi chapadly hybat
	local minuleZdvihy: { number } = {}
	local dalsiBlesk, snimek, odPrehledu = 0, 0, 1
	local minulyUder: { [Svet.Kus]: number } = {}

	RunService.PreRender:Connect(function(dt)
		local kamera = workspace.CurrentCamera
		if not kamera then return end
		snimek += 1
		local oko = kamera.CFrame.Position
		local lupa = math.min(1, kamera.FieldOfView / 70) -- dalekohled z vyhlidky vidi zblizka i vzdalenou trat
		local ted = workspace:GetServerTimeNow()
		local show: Lov.Show = if Lov.PIRATE then Lov.show(ted) else { id = Lov.state(ted).id, start = 0, u = Lov.READY + 1 }
		local u, t = show.u, ted % 10000
		local c = Course.find(show.id)
		local venku = c ~= nil and u >= Lov.FIRST - PRIPRAVA and u < Lov.AWAY

		-- Stavba a uklid
		local k = krajina
		if k and (not venku or k.id ~= show.id or k.start ~= show.start) then
			zrusit()
			table.clear(minulyUder)
			table.clear(minuleZdvihy)
			chapadla, zornice, ziveOd = {}, {}, nil
			k = nil
		end
		if c and venku and not k then
			postavit(c, show.start)
			k = krajina
		end

		-- Barva svetla podle toho, jak blizko trati kamera je
		local cil = 0
		if c and k then
			local ven = (oko - oko:Max(c.low):Min(c.high)).Magnitude
			cil = math.clamp(1 - ven / 34, 0, 1) * Lov.lift(u, 9, #c.pads, 2)
			barvaTed = BARVY[c.id] or barvaTed
		end
		sila += (cil - sila) * (1 - math.exp(-2.5 * dt))
		zablesk = math.max(0, zablesk - dt * 3.2)
		NaladaSveta.scena("trat", barvaTed, sila)
		NaladaSveta.scena("blesk", ZABLESK, zablesk)

		-- Dest jen u vraku
		local prsi = c ~= nil and c.id == "kraken" and sila > 0.35
		if prsi and not kapky then
			mrholeni, kapky = dest()
		end
		if kapky and mrholeni then
			if kapky.Enabled ~= prsi then kapky.Enabled = prsi end
			if prsi then
				kapky.Rate = 95 * sila
				mrholeni.CFrame = cf(oko + kamera.CFrame.LookVector * v(1, 0, 1) * 18 + v(0, 24, 0))
			end
		end
		if not c or not k then return end

		-- Krajina
		local n = #c.pads
		odPrehledu += dt
		local prehled = odPrehledu >= 0.5
		if prehled then odPrehledu = 0 end
		for i, kus in k.kusy do
			hybat(kus, Lov.lift(u, kus.poradi, n, 1.6), t, snimek, i, oko, lupa, k.model)
			if prehled then
				local smi = kus.zdvih >= 1 and (kus.koren.Position - oko).Magnitude * lupa < CASTICE_OD
				for _, e in kus.emitory do
					if e.Enabled ~= smi then e.Enabled = smi end
				end
			end
			-- Uder velkeho chapadla do vody
			if kus.model.Name == "BigTentacle" and kus.zdvih >= 1 then
				local byl, je = minulyUder[kus] or 0, Svet.uder(kus.poradi, t)
				minulyUder[kus] = je
				if byl < Svet.DOPAD and je >= Svet.DOPAD and je - byl < 0.5 then
					local kde = Svet.mistoDopadu(kus)
					local dal = (kde - oko).Magnitude
					if dal < 200 then
						UtokEfekt.vlna(kde, FIALOVA, 18)
						Sceny.castice("TentacleSlam", kde, {
							barva = PENA, barva2 = FIALOVA, pocet = 34, velikost = 3.4,
							rychlost = NumberRange.new(18, 40), zivot = NumberRange.new(0.7, 1.3), rozptyl = 34, tiha = 50,
						})
						local blizko = 1 - dal / 200
						zvuk("impact_water.mp3", 0.5, 0.45 * blizko)
						TrateDojem.otres(0.45 * blizko * blizko)
					end
				end
			end
		end

		-- Potapejici se plosina po sobe necha bubliny
		if u >= Lov.END then
			for i, pad in c.pads do
				local zdvih = Lov.lift(u, i, n)
				if (minuleZdvihy[i] or 0) >= 1 and zdvih < 1 and (pad.top - oko).Magnitude < 330 then
					bublinky(v(pad.top.X, SEA + 0.2, pad.top.Z))
				end
				minuleZdvihy[i] = zdvih
			end
		elseif u >= Lov.READY then
			for i = 1, n do minuleZdvihy[i] = 1 end
		end

		-- Chapadla a oci na trati (stoji s vrakem, ktery vyjizdi jako pata plosina)
		if Lov.lift(u, 5, n, 2) >= 1 then
			local od = ziveOd
			if not od then
				od = ted
				ziveOd = ted
				local trat = pristav:FindFirstChild("Track_" .. c.id)
				if trat then
					chapadla = najitChapadla(trat)
					for _, p in trat:GetChildren() do
						if p.Name == "Pupil" and p:IsA("BasePart") then table.insert(zornice, { dil = p, klid = p.CFrame }) end
					end
				end
			end
			local klid = math.clamp((ted - (od :: number)) / 1.5, 0, 1) * math.clamp((Lov.END - u) / 1.5, 0, 1)
			for i, ch in chapadla do
				local dal = (ch.pata.Position - oko).Magnitude * lupa
				if klid < 1 or dal < BLIZKO or (dal < DALEKO and (snimek + i) % 4 == 0) then vlnit(ch, t, klid) end
			end
			local postava = hrac.Character
			if postava and #zornice > 0 then
				-- Kraken sleduje hrace
				local cilOci = postava:GetPivot().Position
				for _, z in zornice do
					local smer = z.klid:PointToObjectSpace(cilOci).Unit
					z.dil.CFrame = z.klid * cf(0, 0.28 * smer.Y * klid, 1.2 * smer.Z * klid)
				end
			end
		elseif ziveOd then
			chapadla, zornice, ziveOd = {}, {}, nil
		end

		-- Blesk nad vrakem
		if c.id == "kraken" and u >= Lov.READY and u < Lov.END and os.clock() >= dalsiBlesk then
			local prvni = dalsiBlesk == 0
			dalsiBlesk = os.clock() + nahoda:NextNumber(7, 14)
			local dal = (Course.MAST - oko).Magnitude
			if not prvni and dal < 260 then
				local kam = blesk(nahoda)
				UtokEfekt.vlna(kam, FIALOVA, 14)
				if sila > 0.2 then zablesk = 1 end
				task.delay(0.35 + dal / 300, zvuk, "impact_explosion_03.mp3", 0.34, 0.3 * (1 - dal / 260))
			end
		end
	end)
end

return Nalada
