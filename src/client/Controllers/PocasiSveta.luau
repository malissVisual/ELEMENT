--!strict
-- Pocasi celeho sveta (prototyp, rozvrh v Shared.Pocasi): nebe, zem a stitek s odpoctem. Jen vzhled.
--   Golden Hour     nizke zlate slunce, zlaty prach ze zeme a trpyt nad vybehy
--   Growth Spurt    (klic "rainbow") jen osete farmy jemne jiskri. Obri duhu a barevne kapky autor 24. 12. zrusil.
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
local Texty = require(ReplicatedStorage.Shared.Texty)
local Pruhy = require(script.Parent.Parent.Pruhy)
local Styl = require(script.Parent.Parent.Styl)

local PocasiSveta = {}
local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local nahoda = Random.new()
local BILA = Color3.new(1, 1, 1)

type Vzhled = { hodiny: number, odstin: Color3, jas: number, sytost: number, barva: Color3 }
local VZHLED: { [string]: Vzhled } = {
	golden = { hodiny = 17.2, odstin = rgb(255, 226, 170), jas = 0.03, sytost = 0.12, barva = rgb(255, 210, 80) },
	rainbow = { hodiny = 13, odstin = rgb(246, 255, 238), jas = 0, sytost = 0.04, barva = rgb(150, 232, 130) },
	stars = { hodiny = 18.7, odstin = rgb(196, 206, 255), jas = 0.04, sytost = 0.05, barva = rgb(190, 170, 255) },
}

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
		local barva = if druh == "golden" then ColorSequence.new(rgb(255, 222, 100)) else ColorSequence.new(rgb(214, 246, 150), rgb(120, 214, 110))
		for i = 1, 4 do
			trpyty[i] = dil("Glow", Vector3.new(if druh == "golden" then 14 else 7, 0.2, if druh == "golden" then 14 else 7))
			castice(trpyty[i], if druh == "golden" then 9 else 8, barva, if druh == "golden" then 0.8 else 0.6, 1.6, 3).Enabled = false
			trpyty[i].Parent = slozka
		end
	end
	if druh == "golden" then
		castice(zem, 22, ColorSequence.new(rgb(255, 214, 90), rgb(255, 244, 190)), 0.45, 3, 3)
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
	-- Prvnich 7 s velky pruh s vysvetlenim (hlaska), potom maly stitek s odpoctem, kdyz je nahore misto
	local ram = Styl.ram(plocha, "Pill", 0, 0, 230, 32, Styl.PANEL, 12)
	Styl.obtah(ram, Styl.INK, 2)
	local pruh = Pruhy.novy(plocha, ram, 10)
	local nadpis = Styl.text(ram, "Title", 10, 4, 210, 24, 19)
	local popis = Styl.text(ram, "Info", 10, 36, 340, 24, 18)

	local function kreslit(druh: string, zbyva: number, velky: boolean)
		local text = Texty.POCASI[druh]
		ram.Size = if velky then UDim2.fromOffset(360, 66) else UDim2.fromOffset(230, 32)
		nadpis.Size = UDim2.fromOffset(if velky then 340 else 210, if velky then 32 else 24)
		nadpis.TextColor3 = VZHLED[druh].barva
		nadpis.Text = `{text.jmeno}  {Lov.clock(zbyva)}`
		popis.Text = text.popis
		popis.Visible = velky
	end

	local minule = ""
	local uklid: (() -> ())? = nil
	while true do
		local s = Pravidla.stav(workspace:GetServerTimeNow())
		local klic = if s then `{s.druh}{s.index}` else ""
		if klic ~= minule then
			minule = klic
			pruh.chci = false
			if uklid then
				uklid()
				uklid = nil
				task.wait(4.2) -- nebe se nejdriv vrati, az pak se smi zmenit znovu
			end
			if s then
				uklid = spustit(s.druh)
				local druh, zbyva = s.druh, s.zbyva
				Pruhy.ohlasit(pruh, 7, function()
					kreslit(druh, zbyva, true)
				end, 30, true)
			end
		end
		pruh.chci = s ~= nil
		if s then
			kreslit(s.druh, s.zbyva, pruh.hlaska)
		end
		task.wait(0.25)
	end
end

return PocasiSveta
