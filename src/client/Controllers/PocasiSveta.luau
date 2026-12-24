--!strict
-- Pocasi celeho sveta (prototyp, rozvrh v Shared.Pocasi): nebe, zem a stitek s odpoctem. Jen vzhled.
--   Golden Hour     nizke zlate slunce, zlaty prach ze zeme a trpyt nad vybehy
--   Rainbow Rain    duha z kostek stoji v mori za ostrovy, barevne kapky s krouzky na zemi, osete farmy se trpyti
--   Shooting Stars  soumrak, meteory a hvezdy, ktere dopadnou na ostrovy (posila Systems/PocasiSveta)
-- Mimo udalost nebezi nic po snimcich, jen jednou za 0,25 s kontrola rozvrhu.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Pravidla = require(ReplicatedStorage.Shared.Pocasi)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Styl = require(script.Parent.Parent.Styl)

local PocasiSveta = {}
local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local nahoda = Random.new()
local BILA = Color3.new(1, 1, 1)
local DUHA = { rgb(255, 60, 60), rgb(255, 146, 36), rgb(255, 226, 48), rgb(70, 214, 88), rgb(40, 206, 236), rgb(60, 116, 255), rgb(168, 82, 245) }

type Vzhled = { hodiny: number, odstin: Color3, jas: number, sytost: number, barva: Color3 }
local VZHLED: { [string]: Vzhled } = {
	golden = { hodiny = 17.2, odstin = rgb(255, 226, 170), jas = 0.03, sytost = 0.12, barva = rgb(255, 210, 80) },
	rainbow = { hodiny = 13, odstin = rgb(232, 240, 255), jas = 0, sytost = 0.22, barva = rgb(122, 244, 255) },
	stars = { hodiny = 18.7, odstin = rgb(196, 206, 255), jas = 0.04, sytost = 0.05, barva = rgb(190, 170, 255) },
}

local gui: ScreenGui? = nil
local stitek: Frame? = nil

local function dil(jmeno: string, velikost: Vector3): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = velikost
	return p
end

local function castice(rodic: Instance, rychlostTvorby: number, barva: ColorSequence, velikost: number, zivot: number, rychlost: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Rate = rychlostTvorby
	e.Color = barva
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, velikost), NumberSequenceKeypoint.new(1, velikost * 0.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(zivot * 0.8, zivot * 1.2)
	e.Speed = NumberRange.new(rychlost * 0.8, rychlost * 1.2)
	e.SpreadAngle = Vector2.new(8, 8)
	e.LightEmission = 0.8
	e.LightInfluence = 0
	e.Parent = rodic
	return e
end

-- Hvezda z Neonu (dva kosoctverce). Stejna spadne na zem i leti po obloze.
local function hvezda(rodic: Instance, meritko: number): Model
	local m = Instance.new("Model")
	for i = 0, 1 do
		local p = dil("Star", Vector3.new(1.5, 1.5, 0.5) * meritko)
		p.Transparency = 0
		p.Material = Enum.Material.Neon
		p.Color = rgb(255, 236, 130)
		p.CFrame = CFrame.Angles(0, 0, math.rad(45 * i))
		p.Parent = m
	end
	m.WorldPivot = CFrame.new()
	m.Parent = rodic
	return m
end

-- Kde muze byt pod HUDem dalsi pruh: pod radou, pozvankou na Egg Hunt a zpravou o viteznem behu.
-- s_pocasim = pod stitkem pocasi (pouziva Controllers/Poklady).
function PocasiSveta.dole(moje: ScreenGui, meritko: number, sPocasim: boolean): number
	local plocha = hrac:WaitForChild("PlayerGui")
	local dole = if hrac:GetAttribute("VPristavu") == true then 130 * math.max(meritko, 0.72) else 62 * meritko
	local function pod(o: Instance?)
		if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.Y > 0 then
			dole = math.max(dole, o.AbsolutePosition.Y - moje.AbsolutePosition.Y + o.AbsoluteSize.Y + 6)
		end
	end
	local hud, lov = plocha:FindFirstChild("Hud"), plocha:FindFirstChild("EggHunt")
	pod(hud and hud:FindFirstChild("Rada", true))
	pod(lov and lov:FindFirstChild("Invite"))
	pod(lov and lov:FindFirstChild("First"))
	if sPocasim then
		pod(stitek)
	end
	return dole
end

-- Stavi se nebo bezi scena s vlastni kamerou: zadne pruhy navic
function PocasiSveta.ruseno(): boolean
	local builder = hrac:WaitForChild("PlayerGui"):FindFirstChild("IslandBuilder")
	local kamera = workspace.CurrentCamera
	return (builder ~= nil and builder:IsA("ScreenGui") and builder.Enabled) or (kamera ~= nil and kamera.CameraType == Enum.CameraType.Scriptable)
end

function PocasiSveta.meritko(moje: ScreenGui): number
	return math.clamp(math.min(moje.AbsoluteSize.X / 790, moje.AbsoluteSize.Y / 500), 0.72, 1)
end

-- Nejblizsi vlastni i cizi vybehy (golden) nebo farmy (rainbow), nad kterymi se ma trpytit
local function mistaTrpytu(druh: string, kde: Vector3): { CFrame }
	local mista: { CFrame } = {}
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	for _, ostrov in if ostrovy then ostrovy:GetChildren() else {} do
		local obsah = ostrov:FindFirstChild("Obsah")
		local farma = obsah and obsah:FindFirstChild("Farma")
		if druh == "golden" and obsah then
			for _, h in obsah:GetChildren() do
				local podlaha = h:GetAttribute("Podlaha")
				if typeof(podlaha) == "CFrame" then
					table.insert(mista, podlaha)
				end
			end
		elseif druh == "rainbow" and farma then
			for _, z in farma:GetChildren() do
				local cedule = if z:IsA("BasePart") then farma:FindFirstChild("Cedule_" .. z.Name:sub(7)) else nil
				if z:IsA("BasePart") and z.Name:sub(1, 6) == "Zahon_" and cedule and (cedule:GetAttribute("Plodina") or "") ~= "" then
					table.insert(mista, z.CFrame)
				end
			end
		end
	end
	table.sort(mista, function(a, b)
		return (a.Position - kde).Magnitude < (b.Position - kde).Magnitude
	end)
	return mista
end

-- Duha: sedm plnych pasu z kostek, ktere se dotykaji. Stoji v mori za mosty domovskeho ostrova hrace,
-- takze je videt pri beznem pohledu pres Farmland i z pristavu smerem k vlastnimu ostrovu.
local DUHA_Z, DUHA_DOLE, DUHA_R, DUHA_PAS, DUHA_DILKU = 310, -75, 200, 9, 22
local function postavitDuhu(): Folder
	local model = Instance.new("Folder")
	model.Name = "Rainbow"
	model.Parent = workspace
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local muj = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov") or 1))
	local povrch = if muj and muj:IsA("Model") then muj:GetPivot() else CFrame.new()
	local stred = CFrame.new(povrch.Position.X, DUHA_DOLE, povrch.Position.Z) * povrch.Rotation * CFrame.new(0, 0, DUHA_Z)
	local od, krok = math.rad(18), math.rad(144) / DUHA_DILKU
	task.spawn(function()
		-- Vyroste z jednoho brehu na druhy
		for i = 0, DUHA_DILKU - 1 do
			for b, barva in DUHA do
				local r = DUHA_R - (b - 0.5) * DUHA_PAS
				local delka = 2 * (r + DUHA_PAS / 2) * math.tan(krok / 2)
				local p = Studs.dil(model, "Band", stred * CFrame.Angles(0, 0, od + krok * (i + 0.5)) * CFrame.new(r, 0, 0), Vector3.new(DUHA_PAS, delka, 12), barva)
				p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			end
			task.wait(0.1)
			if not model.Parent then
				return
			end
		end
	end)
	return model
end

-- Kapky jako barevne kostky kolem hrace. Kazda dopadne presne na to, co pod ni je (zem, strecha, more),
-- a udela tam maly krouzek. Vraci funkci, ktera s nimi hne o jeden snimek.
local KAPEK, KROUZKU, KAPKY_R, KAPKY_VYS, KAPKY_V = 60, 40, 34, 30, 48
local function kapky(slozka: Instance): (dt: number, nohy: Vector3) -> ()
	type Kapka = { p: Part, y: number, zem: number, x: number, z: number }
	type Krouzek = { p: Part, t: number }
	local seznam: { Kapka } = {}
	local krouzky: { Krouzek } = {}
	local dily: { BasePart } = {}
	local mista: { CFrame } = {}
	for i = 1, KAPEK do
		local p = dil("Drop", Vector3.new(0.3, 1.7, 0.3))
		p.Transparency = 0.1
		p.Material = Enum.Material.Neon
		p.Color = DUHA[(i - 1) % #DUHA + 1]
		p.Parent = slozka
		seznam[i] = { p = p, y = -1, zem = 0, x = 0, z = 0 }
		dily[i] = p
	end
	for i = 1, KROUZKU do
		local p = dil("Splash", Vector3.new(0.08, 0.4, 0.4))
		p.Shape = Enum.PartType.Cylinder
		p.Material = Enum.Material.Neon
		p.Parent = slozka
		krouzky[i] = { p = p, t = 1 }
	end
	local paprsek = RaycastParams.new()
	paprsek.RespectCanCollide = true
	paprsek.IgnoreWater = false
	local dalsi, poprve = 0, true
	return function(dt: number, nohy: Vector3)
		local postava = hrac.Character
		paprsek.FilterDescendantsInstances = if postava then { postava } else {}
		for i, k in seznam do
			k.y -= KAPKY_V * dt
			if k.y <= k.zem then
				if not poprve then
					dalsi = dalsi % KROUZKU + 1
					local s = krouzky[dalsi]
					s.t = 0
					s.p.Color = k.p.Color
					s.p.CFrame = CFrame.new(k.x, k.zem + 0.08, k.z) * CFrame.Angles(0, 0, math.rad(90))
				end
				local uhel, r = nahoda:NextNumber(0, 2 * math.pi), math.sqrt(nahoda:NextNumber()) * KAPKY_R
				k.x, k.z = nohy.X + math.cos(uhel) * r, nohy.Z + math.sin(uhel) * r
				local shora = nohy.Y + KAPKY_VYS
				local zasah = workspace:Raycast(Vector3.new(k.x, shora, k.z), Vector3.new(0, -60, 0), paprsek)
				k.zem = if zasah then zasah.Position.Y else nohy.Y - 10
				k.y = math.max(k.zem + 1, shora - (if poprve then nahoda:NextNumber() * KAPKY_VYS else nahoda:NextNumber() * 4))
			end
			mista[i] = CFrame.new(k.x, k.y + 0.85, k.z)
		end
		poprve = false
		workspace:BulkMoveTo(dily, mista, Enum.BulkMoveMode.FireCFrameChanged)
		for _, s in krouzky do
			if s.t < 1 then
				s.t = math.min(1, s.t + dt / 0.35)
				local d = 0.4 + s.t * 1.8
				s.p.Size = Vector3.new(0.08, d, d)
				s.p.Transparency = 0.25 + s.t * 0.75
			end
		end
	end
end

-- Spusti vzhled jedne udalosti, vraci funkci, ktera ho uklidi
local function spustit(druh: string): () -> ()
	local v = VZHLED[druh]
	local slozka = Instance.new("Folder")
	slozka.Name = "WorldWeather"
	slozka.Parent = workspace
	local spojeni: { RBXScriptConnection } = {}

	-- Nebe: jen dve veci, ktere se na konci vrati. Nebe.luau na serveru je nastavuje jednou pri startu.
	local puvodniHodiny = Lighting.ClockTime
	local odstin = Instance.new("ColorCorrectionEffect")
	odstin.Name = "WorldWeather"
	odstin.Parent = Lighting
	local pomalu = TweenInfo.new(4, Enum.EasingStyle.Sine)
	TweenService:Create(Lighting, pomalu, { ClockTime = v.hodiny }):Play()
	TweenService:Create(odstin, pomalu, { TintColor = v.odstin, Brightness = v.jas, Saturation = v.sytost }):Play()

	-- Deska u zeme pro zlaty prach
	local zem = dil("Ground", Vector3.new(50, 0.2, 50))
	zem.Parent = slozka
	local trpyty: { Part } = {}
	if druh ~= "stars" then
		local barva = if druh == "golden" then ColorSequence.new(rgb(255, 222, 100)) else ColorSequence.new(rgb(255, 255, 170), rgb(90, 255, 130))
		for i = 1, 4 do
			trpyty[i] = dil("Glow", Vector3.new(if druh == "golden" then 14 else 7, 0.2, if druh == "golden" then 14 else 7))
			castice(trpyty[i], if druh == "golden" then 9 else 20, barva, if druh == "golden" then 0.8 else 1.2, 1.6, 4).Enabled = false
			trpyty[i].Parent = slozka
		end
	end
	local duha: Folder? = nil
	local prset: ((dt: number, nohy: Vector3) -> ())? = nil
	local opar = Lighting:FindFirstChildOfClass("Atmosphere")
	local hustota, zakal = if opar then opar.Density else 0, if opar then opar.Haze else 0
	if druh == "golden" then
		castice(zem, 22, ColorSequence.new(rgb(255, 214, 90), rgb(255, 244, 190)), 0.45, 3, 3)
	elseif druh == "rainbow" then
		duha = postavitDuhu()
		prset = kapky(slozka)
		if opar then
			-- Po desti je cisty vzduch: jinak by vzdalena duha vybledla do barvy oblohy
			TweenService:Create(opar, pomalu, { Density = 0.12, Haze = 0.3 }):Play()
		end
	end

	-- Hvezdy na zemi a meteory
	local spadle: { [Instance]: { model: Model, dopad: number, cil: Vector3, svetlo: BasePart? } } = {}
	local meteory: { { model: Model, od: Vector3, smer: Vector3, zacatek: number } } = {}
	if druh == "stars" then
		task.spawn(function()
			while slozka.Parent do
				local kamera = workspace.CurrentCamera
				if kamera and #meteory < 4 then
					local m = hvezda(slozka, 2.4)
					local uhel = nahoda:NextNumber(0, 2 * math.pi)
					local od = kamera.CFrame.Position + Vector3.new(math.cos(uhel) * 220, nahoda:NextNumber(110, 170), math.sin(uhel) * 220)
					local smer = Vector3.new(-math.sin(uhel), -0.45, math.cos(uhel)) * 130
					local a, b = Instance.new("Attachment"), Instance.new("Attachment")
					a.Position, b.Position = Vector3.new(0, 1.4, 0), Vector3.new(0, -1.4, 0)
					local prvni = m:FindFirstChildWhichIsA("BasePart")
					a.Parent, b.Parent = prvni, prvni
					m:PivotTo(CFrame.new(od))
					local stopa = Instance.new("Trail")
					stopa.Attachment0, stopa.Attachment1 = a, b
					stopa.FaceCamera = true
					stopa.LightEmission, stopa.LightInfluence = 1, 0
					stopa.Lifetime = 0.7
					stopa.Color = ColorSequence.new(rgb(255, 246, 190), rgb(170, 160, 255))
					stopa.Transparency = NumberSequence.new(0.1, 1)
					stopa.WidthScale = NumberSequence.new(1, 0)
					stopa.Parent = m
					table.insert(meteory, { model = m, od = od, smer = smer, zacatek = os.clock() })
				end
				task.wait(nahoda:NextNumber(0.5, 1.3))
			end
		end)
	end

	local function hvezdyNaZemi()
		local kde = workspace:FindFirstChild(Pravidla.SLOZKA)
		for znak, h in spadle do
			if not znak.Parent then
				h.model:Destroy()
				spadle[znak] = nil
			end
		end
		for _, znak in if kde then kde:GetChildren() else {} do
			local dopad = znak:GetAttribute("Dopad")
			if spadle[znak] or not znak:IsA("BasePart") or typeof(dopad) ~= "number" or znak:GetAttribute("Vzata") then
				continue
			end
			local m = hvezda(slozka, 1.3)
			castice(m:FindFirstChildWhichIsA("BasePart") :: Instance, 10, ColorSequence.new(rgb(255, 240, 160)), 0.7, 0.8, 3).SpreadAngle = Vector2.new(180, 180)
			local sloup = dil("Beacon", Vector3.new(30, 1, 1))
			sloup.Shape = Enum.PartType.Cylinder
			sloup.Material = Enum.Material.Neon
			sloup.Color = rgb(255, 236, 130)
			sloup.CFrame = CFrame.new(znak.Position + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(90))
			sloup.Parent = m
			spadle[znak] = { model = m, dopad = dopad, cil = znak.Position, svetlo = sloup }
		end
	end
	if druh == "stars" then
		table.insert(spojeni, Sit.zprava("Hvezda").OnClientEvent:Connect(function(z: any)
			local kde = workspace:FindFirstChild(Pravidla.SLOZKA)
			local znak = kde and kde:FindFirstChild(tostring(z.id))
			if znak then
				znak:SetAttribute("Vzata", true) -- jen u me, ostatni si ji jeste vezmou
				local h = spadle[znak]
				if h then
					h.model:Destroy()
					spadle[znak] = nil
				end
			end
			local bod = dil("StarBurst", Vector3.one)
			bod.Position = z.misto + Vector3.new(0, 2, 0)
			local e = castice(bod, 0, ColorSequence.new(rgb(255, 236, 130), BILA), 1, 0.7, 14)
			e.SpreadAngle = Vector2.new(180, 180)
			local tabule = Instance.new("BillboardGui")
			tabule.Size = UDim2.fromOffset(220, 34)
			tabule.AlwaysOnTop = true
			local t = Styl.text(tabule, "Reward", 0, 0, 220, 34, 24, Styl.ZLATA)
			t.TextStrokeColor3, t.TextStrokeTransparency = Styl.INK, 0
			t.Text = Texty.POCASI.hvezda(z.zlato, z.gemy, z.kolik, Pravidla.HVEZD)
			tabule.Parent = bod
			bod.Parent = workspace
			e:Emit(18)
			TweenService:Create(tabule, TweenInfo.new(1.3), { StudsOffset = Vector3.new(0, 4, 0) }):Play()
			Debris:AddItem(bod, 1.5)
		end))
	end

	local odPrehledu = 1
	table.insert(spojeni, RunService.PreRender:Connect(function(dt: number)
		local kamera = workspace.CurrentCamera
		if not kamera then
			return
		end
		local oko = kamera.CFrame.Position
		local postava = hrac.Character
		local nohy = if postava then postava:GetPivot().Position - Vector3.new(0, 2.8, 0) else oko - Vector3.new(0, 12, 0)
		zem.CFrame = CFrame.new(nohy)
		if prset then
			prset(dt, nohy)
		end
		odPrehledu += dt
		if odPrehledu >= 0.5 then
			odPrehledu = 0
			if druh == "stars" then
				hvezdyNaZemi()
			else
				local mista = mistaTrpytu(druh, nohy)
				for i, t in trpyty do
					local m = mista[i]
					local blizko = m ~= nil and (m.Position - nohy).Magnitude < 120
					if blizko then
						t.CFrame = m * CFrame.new(0, 0.6, 0)
					end
					(t:FindFirstChildOfClass("ParticleEmitter") :: ParticleEmitter).Enabled = blizko
				end
			end
		end
		local ted = workspace:GetServerTimeNow()
		for _, h in spadle do
			local do_dopadu = math.max(0, h.dopad - ted)
			local vyska = 1.8 + math.sin(ted * 3) * 0.3
			h.model:PivotTo(CFrame.new(h.cil + Vector3.new(do_dopadu * 26, vyska + do_dopadu * 60, 0)) * CFrame.Angles(0, ted * 2.5, 0))
			if h.svetlo then
				h.svetlo.Transparency = if do_dopadu > 0 then 1 else 0.75
				h.svetlo.CFrame = CFrame.new(h.cil + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(90))
			end
		end
		for i = #meteory, 1, -1 do
			local m = meteory[i]
			local t = os.clock() - m.zacatek
			if t > 1.6 then
				m.model:Destroy()
				table.remove(meteory, i)
			else
				m.model:PivotTo(CFrame.new(m.od + m.smer * t) * CFrame.Angles(0, 0, t * 6))
			end
		end
	end))

	return function()
		for _, s in spojeni do
			s:Disconnect()
		end
		slozka:Destroy()
		if duha then
			duha:Destroy()
			if opar then
				TweenService:Create(opar, pomalu, { Density = hustota, Haze = zakal }):Play()
			end
		end
		TweenService:Create(Lighting, pomalu, { ClockTime = puvodniHodiny }):Play()
		TweenService:Create(odstin, pomalu, { TintColor = BILA, Brightness = 0, Saturation = 0 }):Play()
		Debris:AddItem(odstin, 4.2)
	end
end

function PocasiSveta.start()
	if not Config.PROTOTYP.POCASI then
		return
	end
	local plocha = Instance.new("ScreenGui")
	plocha.Name = "WorldWeather"
	plocha.ResetOnSpawn = false
	plocha.DisplayOrder = -1 -- pod okny HUDu
	plocha.Parent = hrac:WaitForChild("PlayerGui")
	gui = plocha
	-- Prvnich 7 s velky pruh s vysvetlenim, potom maly stitek s odpoctem
	local ram = Styl.ram(plocha, "Pill", 0, 0, 230, 32, Styl.PANEL, 12)
	ram.AnchorPoint = Vector2.new(0.5, 0)
	ram.Visible = false
	local okraj = Styl.obtah(ram, Styl.ZLATA, 2)
	local mera = Instance.new("UIScale")
	mera.Parent = ram
	local nadpis = Styl.text(ram, "Title", 10, 4, 210, 24, 19)
	local popis = Styl.text(ram, "Info", 10, 36, 340, 24, 18)
	stitek = ram

	local minule, velkyDo = "", 0
	local uklid: (() -> ())? = nil
	while true do
		local s = Pravidla.stav(workspace:GetServerTimeNow())
		local klic = if s then `{s.druh}{s.index}` else ""
		if klic ~= minule then
			minule = klic
			if uklid then
				uklid()
				uklid = nil
				task.wait(4.2) -- nebe se nejdriv vrati, az pak se smi zmenit znovu
			end
			if s then
				uklid = spustit(s.druh)
				velkyDo = os.clock() + 7
			end
		end
		ram.Visible = s ~= nil and not PocasiSveta.ruseno()
		if s then
			local text = Texty.POCASI[s.druh]
			local velky = os.clock() < velkyDo
			local meritko = PocasiSveta.meritko(plocha)
			okraj.Color = VZHLED[s.druh].barva
			mera.Scale = meritko
			ram.Size = if velky then UDim2.fromOffset(360, 66) else UDim2.fromOffset(230, 32)
			nadpis.Size = UDim2.fromOffset(if velky then 340 else 210, if velky then 32 else 24)
			nadpis.TextColor3 = VZHLED[s.druh].barva
			nadpis.Text = `{text.jmeno}  {Lov.clock(s.zbyva)}`
			popis.Text = text.popis
			popis.Visible = velky
			ram.Position = UDim2.new(0.5, 0, 0, PocasiSveta.dole(plocha, meritko, false))
		end
		task.wait(0.25)
	end
end

return PocasiSveta
