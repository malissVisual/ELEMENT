--!strict
-- Zivot v jeskyni Crystal Mine: prach a kapky ve vzduchu, jiskry pri kopani, krystaly leti do pocitadla, dorustani
-- zil, vznasejici se oltar a krystalovy netopyr. Co se stalo a kolik to dalo, rozhodl server (Systems/Zily),
-- tady je jen vzhled u tohoto hrace. Mista a modely jsou v Shared.Jeskyne.
-- Kdyz hrac neni u zadne otevrene jeskyne, nic z toho nebezi.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Mista = require(ReplicatedStorage.Shared.Jeskyne)
local Hora = require(ReplicatedStorage.Shared.Hora)
local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Kvalita = require(script.Parent.Parent.Kvalita)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Styl = require(script.Parent.Parent.Styl)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)
local Zvuky = require(script.Parent.Zvuky)

local Jeskyne = {}
local hrac = Players.LocalPlayer
local nahoda = Random.new()
local T = Texty.JESKYNE
local ZLATO = Color3.fromRGB(255, 214, 90)
local DOHLED = 110 -- studu od kamery: dal se jiskry nedelaji
local POBLIZ = 60 -- jeskyne, u ktere se hybe oltar a netopyr
local LET = 0.7 -- sekund, nez krystal doleti do pocitadla
local JISKRA = "rbxasset://textures/particles/sparkles_main.dds"

local jeskyne: Model? = nil -- nejblizsi otevrena jeskyne
local uvnitr = false -- hrac je v ni

local function kamera(): Vector3
	local k = workspace.CurrentCamera
	return if k then k.CFrame.Position else Vector3.zero
end

local function kdeJsem(): Vector3
	local postava = hrac.Character
	return if postava then postava:GetPivot().Position else kamera()
end

local function neviditelny(velikost: Vector3, kde: Vector3): Part
	local p = Instance.new("Part")
	p.Name = "CaveFx"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = velikost
	p.Position = kde
	return p
end

---------------------------------------------------------------------------------------------------
-- Pocitadlo krystalu: na konci rady men, jen v moji jeskyni
---------------------------------------------------------------------------------------------------

local VYSKA, SIRKA = 46, 104 -- stejne jako desticka gemu, vedle ktere stoji
local pocitadlo: { gui: ScreenGui, karta: Frame, mera: UIScale, cislo: TextLabel, znak: Frame }? = nil
local desticka: GuiObject? = nil -- desticka gemu v Hud, podle ni se pocitadlo srovna
local mam = 0 -- posledni stav ze serveru
local vidim = 0 -- co je napsane
local leti = 0 -- krystaly na ceste

local function napsat(kolik: number)
	vidim = kolik
	if pocitadlo then
		pocitadlo.cislo.Text = Styl.sCarkami(kolik)
	end
end

local function vyrobitPocitadlo(): typeof(pocitadlo)
	local gui = Instance.new("ScreenGui")
	gui.Name = "CaveCounter"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 1
	gui.Enabled = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local karta = Styl.ram(gui, "Crystals", 0, 0, SIRKA, VYSKA, Styl.PANEL, Styl.ROH)
	Styl.podlozka(karta)
	local mera = Instance.new("UIScale")
	mera.Parent = karta
	local znak = Obrazky.ikona(karta, "Krystal", UDim2.fromOffset(24, VYSKA / 2), 32)
	local cislo = Styl.text(karta, "Amount", 46, 10, 50, 26, 20, Styl.TEXT, Enum.TextXAlignment.Left)
	gui.Parent = hrac:WaitForChild("PlayerGui")
	return { gui = gui, karta = karta, mera = mera, cislo = cislo, znak = znak }
end

local function srovnatPocitadlo()
	local p = pocitadlo
	if not p then
		return
	end
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local hud = plocha and plocha:FindFirstChild("Hud")
	local k = workspace.CurrentCamera
	local moje = uvnitr and jeskyne ~= nil and jeskyne:GetAttribute("Majitel") == hrac.UserId
	if not moje or not hud or not hud:IsA("ScreenGui") or not hud.Enabled or Okna.jeOtevrene() or not k or k.CameraType ~= Enum.CameraType.Custom then
		p.gui.Enabled = false
		return
	end
	if not desticka or not desticka:IsDescendantOf(hud) then
		local nalezena = hud:FindFirstChild("Gemy", true)
		desticka = if nalezena and nalezena:IsA("GuiObject") then nalezena else nil
	end
	local d = desticka
	if d then
		local meritko = math.max(0.4, d.AbsoluteSize.Y / VYSKA)
		local kde = d.AbsolutePosition - p.gui.AbsolutePosition
		p.mera.Scale = meritko
		p.karta.Position = UDim2.fromOffset(kde.X + d.AbsoluteSize.X + 8 * meritko, kde.Y)
	else
		p.karta.Position = UDim2.fromOffset(16, 66)
	end
	p.gui.Enabled = true
end

-- Krystaly vyleti z mista ve svete a po oblouku doleti do pocitadla. Kazdy, ktery dopadne, prida jednicku.
local function letDoPocitadla(misto: Vector3, kolik: number)
	leti += kolik
	srovnatPocitadlo()
	local p, k = pocitadlo, workspace.CurrentCamera
	local function pristal()
		leti -= 1
		napsat(if leti <= 0 then mam else math.min(mam, vidim + 1))
	end
	if not p or not p.gui.Enabled or not k then
		for _ = 1, kolik do
			task.delay(LET, pristal)
		end
		return
	end
	local bod = k:WorldToScreenPoint(misto)
	local od = Vector2.new(bod.X, bod.Y) - p.gui.AbsolutePosition
	for i = 1, kolik do
		task.delay((i - 1) * 0.11, function()
			local znak = Obrazky.misto(p.karta, UDim2.fromOffset(0, 0), 26)
			Obrazky.nastav(znak, "Krystal")
			znak.ZIndex = 5
			local m = math.max(p.mera.Scale, 0.1)
			local start = (od - (p.karta.AbsolutePosition - p.gui.AbsolutePosition)) / m
			local cil = Vector2.new(24, VYSKA / 2)
			local bok = Vector2.new(nahoda:NextNumber(-70, 70), nahoda:NextNumber(-110, -50))
			local t0 = os.clock()
			while true do
				local u = math.min(1, (os.clock() - t0) / LET)
				local e = u * u * (3 - 2 * u)
				local stred = start + bok
				local kde = (start:Lerp(stred, e)):Lerp(stred:Lerp(cil, e), e)
				znak.Position = UDim2.fromOffset(kde.X, kde.Y)
				znak.Rotation = (1 - e) * 200
				if u >= 1 then
					break
				end
				RunService.PreRender:Wait()
			end
			znak:Destroy()
			pristal()
			Styl.poskocit(p.znak, 1.35)
			Zvuky.hrat("plod", 1 + i * 0.06)
		end)
	end
end

---------------------------------------------------------------------------------------------------
-- Efekty ve svete
---------------------------------------------------------------------------------------------------

-- Ulomky, ktere vyleti ze zily a dopadnou na podlahu
local function ulomky(misto: Vector3, barva: Color3, kolik: number)
	for _ = 1, math.max(2, math.floor(kolik * Kvalita.podil())) do
		local p = neviditelny(Vector3.new(0.3, nahoda:NextNumber(0.4, 0.8), 0.3), misto)
		p.Transparency = 0
		p.Material = Enum.Material.Neon
		p.Color = barva:Lerp(Color3.new(1, 1, 1), nahoda:NextNumber(0, 0.4))
		p.Parent = workspace
		local v = Vector3.new(nahoda:NextNumber(-9, 9), nahoda:NextNumber(8, 17), nahoda:NextNumber(-9, 9))
		local doba = (v.Y + math.sqrt(v.Y * v.Y + 2 * 50 * 1.8)) / 50 -- let na podlahu, ktera je 1,8 studu niz
		task.spawn(function()
			local t0 = os.clock()
			local otoceni = CFrame.Angles(nahoda:NextNumber(-6, 6), nahoda:NextNumber(-6, 6), 0)
			while true do
				local t = os.clock() - t0
				if t >= doba then
					break
				end
				p.CFrame = CFrame.new(misto + v * t - Vector3.new(0, 25 * t * t, 0)) * CFrame.identity:Lerp(otoceni, t / doba)
				RunService.PreRender:Wait()
			end
			TweenService:Create(p, TweenInfo.new(0.5), { Size = Vector3.one * 0.05, Transparency = 1 }):Play()
			task.wait(0.5)
			p:Destroy()
		end)
	end
end

local function napisNad(misto: Vector3, popis: string, barva: Color3)
	local bod = neviditelny(Vector3.one, misto)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromOffset(260, 34)
	tabule.StudsOffset = Vector3.new(0, 1.6, 0)
	tabule.AlwaysOnTop = true
	tabule.LightInfluence = 0
	local t = Styl.text(tabule, "Text", 0, 0, 260, 34, 23, barva)
	Styl.obrys(t, 2.4)
	t.Text = popis
	tabule.Parent = bod
	bod.Parent = workspace
	TweenService:Create(tabule, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 4.2, 0) }):Play()
	task.delay(1.4, function()
		bod:Destroy()
	end)
end

local function barvaZily(z: any): Color3
	if z.vzacna then
		return ZLATO
	end
	return Hora.KRYSTALY[((z.poradi or 1) - 1) % #Hora.KRYSTALY + 1]
end

-- Dorostla zila: krystaly vyjedou ze skaly
local function vyrust(model: Model)
	local dily: { { p: BasePart, v: Vector3, cf: CFrame } } = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and (p.Name == "Crystal" or string.sub(p.Name, 1, 6) == "Shard_") then
			table.insert(dily, { p = p, v = p.Size, cf = p.CFrame })
		end
	end
	local t0 = os.clock()
	while model.Parent do
		local u = math.min(1, (os.clock() - t0) / 1.1)
		local e = 1 - (1 - u) ^ 3
		for _, d in dily do
			d.p.Size = d.v * math.max(0.05, e)
			d.p.CFrame = d.cf * CFrame.new(0, -d.v.Y * (1 - e) / 2, 0)
		end
		if u >= 1 then
			break
		end
		RunService.PreRender:Wait()
	end
end

local function novaZila(model: Instance)
	task.wait() -- dily mohou dorazit o snimek pozdeji nez model
	if not model:IsA("Model") or not model.Parent then
		return
	end
	-- Navsteva zilu kopat nemuze, tak ji nad ni nema viset krumpac (Controllers/Znacky). Plati jen na tomto klientovi.
	local zasah = model:FindFirstChild("Hit")
	if zasah and model:GetAttribute("Majitel") ~= hrac.UserId then
		zasah:RemoveTag(Prekazky.STITEK)
	end
	local krystal = model:FindFirstChild("Crystal")
	local blizko = (model:GetPivot().Position - kamera()).Magnitude < DOHLED
	if model:GetAttribute("Stav") == "vzacna" and krystal and krystal:IsA("BasePart") then
		-- Zlata zila jiskri, je videt uz od vchodu
		local e = Instance.new("ParticleEmitter")
		e.Texture = JISKRA
		e.Color = ColorSequence.new(ZLATO, Color3.new(1, 1, 1))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.8, 1.6)
		e.Speed = NumberRange.new(0.6, 2)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission, e.LightInfluence = 0.9, 0
		e.Rate = 9 * Kvalita.podil()
		e.Parent = krystal
	end
	if model:GetAttribute("Nova") == true and blizko then
		if krystal and krystal:IsA("BasePart") then
			UtokEfekt.jiskry(krystal.Position, krystal.Color, 14, 0.5, 8, 4)
		end
		vyrust(model)
	end
end

---------------------------------------------------------------------------------------------------
-- Prach a kapky
---------------------------------------------------------------------------------------------------

type Kapka = { p: Part, od: Vector3, zem: number, pristi: number, pada: number, cak: ParticleEmitter }
local nalada: { slozka: Folder, kapky: { Kapka } }? = nil
local naladaPro: Model? = nil

local function zrusitNaladu()
	if nalada then
		nalada.slozka:Destroy()
		nalada = nil
	end
	naladaPro = nil
end

local function postavitNaladu(model: Model)
	zrusitNaladu()
	local ram = model:GetPivot()
	local slozka = Instance.new("Folder")
	slozka.Name = "CaveAir"
	local sal = neviditelny(Mista.ROZMER, Mista.bod(ram, Mista.STRED))
	sal.CFrame = ram.Rotation + sal.Position
	for i, barva in { Color3.fromRGB(255, 236, 206), Hora.KRYSTALY[2] } do
		local e = Instance.new("ParticleEmitter")
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
		e.Texture = JISKRA
		e.Color = ColorSequence.new(barva)
		e.Size = NumberSequence.new(if i == 1 then 0.14 else 0.24)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(4, 7)
		e.Speed = NumberRange.new(0.15, 0.5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission, e.LightInfluence = 0.7, 0
		e.Rate = (if i == 1 then 9 else 3) * Kvalita.podil()
		e.Parent = sal
	end
	sal.Parent = slozka
	local kapky: { Kapka } = {}
	for _, k in Mista.KRAPNIKY do
		local od = Mista.bod(ram, k)
		local p = neviditelny(Vector3.new(0.16, 0.42, 0.16), od)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.fromRGB(150, 214, 240)
		p.Parent = slozka
		local louze = neviditelny(Vector3.one * 0.2, Vector3.new(od.X, ram.Y + 0.15, od.Z))
		local cak = Instance.new("ParticleEmitter")
		cak.Color = ColorSequence.new(Color3.fromRGB(190, 232, 250))
		cak.Size = NumberSequence.new(0.16, 0)
		cak.Lifetime = NumberRange.new(0.2, 0.4)
		cak.Speed = NumberRange.new(3, 6)
		cak.SpreadAngle = Vector2.new(50, 50)
		cak.Acceleration = Vector3.new(0, -30, 0)
		cak.Rate = 0
		cak.Parent = louze
		louze.Parent = slozka
		table.insert(kapky, { p = p, od = od, zem = ram.Y + 0.2, pristi = os.clock() + nahoda:NextNumber(0.5, 4), pada = 0, cak = cak })
	end
	slozka.Parent = workspace
	nalada, naladaPro = { slozka = slozka, kapky = kapky }, model
end

local function kapat(ted: number)
	for _, k in if nalada then nalada.kapky else {} do
		if ted < k.pristi then
			continue
		end
		if k.pada == 0 then
			k.pada = ted
			k.p.Transparency = 0.2
		end
		local t = ted - k.pada
		local y = k.od.Y - 30 * t * t
		if y <= k.zem then
			k.cak:Emit(5)
			k.p.Transparency = 1
			k.p.Position = k.od
			k.pada = 0
			k.pristi = ted + nahoda:NextNumber(1.6, 5)
		else
			k.p.Position = Vector3.new(k.od.X, y, k.od.Z)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Krystalovy netopyr
---------------------------------------------------------------------------------------------------

type Netopyr = { model: Model, dily: { { p: Part, cf: CFrame } }, kridla: { { p: Part, s: number } }, kde: Vector3, smer: Vector3 }
local netopyri: { [BasePart]: Netopyr } = {}

local function vyrobitNetopyra(kotva: BasePart): Netopyr
	local model = Instance.new("Model")
	model.Name = "CrystalBatLook"
	local dily: { { p: Part, cf: CFrame } } = {}
	local kridla: { { p: Part, s: number } } = {}
	local function dil(velikost: Vector3, barva: Color3, neon: boolean?): Part
		local p = neviditelny(velikost, kotva.Position)
		p.Name = "Bat"
		p.Transparency = 0
		p.Color = barva
		p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		p.Parent = model
		return p
	end
	local telo, svetla = Color3.fromRGB(92, 70, 150), Color3.fromRGB(132, 104, 196)
	table.insert(dily, { p = dil(Vector3.new(1.3, 1.3, 1.2), telo), cf = CFrame.identity })
	table.insert(dily, { p = dil(Vector3.new(0.9, 0.7, 0.3), svetla), cf = CFrame.new(0, -0.2, -0.55) })
	table.insert(dily, { p = dil(Vector3.new(0.5, 0.9, 0.5), Hora.KRYSTALY[2], true), cf = CFrame.new(0, 0.9, 0.1) * CFrame.Angles(0.2, 0.7, 0) })
	for _, s in { -1, 1 } do
		table.insert(dily, { p = dil(Vector3.new(0.4, 0.6, 0.25), svetla), cf = CFrame.new(s * 0.45, 0.85, -0.1) * CFrame.Angles(0, 0, -s * 0.25) })
		table.insert(dily, { p = dil(Vector3.new(0.24, 0.3, 0.1), Color3.new(1, 1, 1), true), cf = CFrame.new(s * 0.3, 0.2, -0.62) })
		table.insert(kridla, { p = dil(Vector3.new(1.9, 0.14, 1.1), svetla), s = s })
	end
	local svetlo = Instance.new("PointLight")
	svetlo.Color, svetlo.Range, svetlo.Brightness = Hora.KRYSTALY[2], 9, 1
	svetlo.Parent = dily[1].p
	if kotva:GetAttribute("Majitel") == hrac.UserId then
		local tabule = Instance.new("BillboardGui")
		tabule.Name = "BatSign"
		tabule.Size = UDim2.fromOffset(280, 30)
		tabule.StudsOffset = Vector3.new(0, 2.4, 0)
		tabule.AlwaysOnTop = true
		tabule.LightInfluence = 0
		tabule.MaxDistance = 60
		local t = Styl.text(tabule, "Text", 0, 0, 280, 30, 20)
		Styl.obrys(t, 2.4)
		t.Text = T.vyletel
		tabule.Parent = dily[1].p
	end
	model.Parent = workspace
	return { model = model, dily = dily, kridla = kridla, kde = kotva.Position, smer = Vector3.zAxis }
end

local function hybatNetopyrem(kotva: BasePart, n: Netopyr, dt: number, ted: number)
	local cil = kotva.Position + Vector3.new(math.sin(ted * 1.7) * 0.5, math.sin(ted * 3.1) * 0.35, 0)
	local posun = (cil - n.kde) * (1 - math.exp(-dt * 3.2))
	n.kde += posun
	-- Za letu kouka, kam leti, na miste na kameru
	local kam = if posun.Magnitude > 3 * dt then posun else kamera() - n.kde
	local vodorovne = Vector3.new(kam.X, 0, kam.Z)
	if vodorovne.Magnitude > 0.01 then
		local novy = n.smer:Lerp(vodorovne.Unit, 1 - math.exp(-dt * 7))
		n.smer = if novy.Magnitude > 0.05 then novy.Unit else vodorovne.Unit
	end
	local cf = CFrame.lookAlong(n.kde, n.smer)
	for _, d in n.dily do
		d.p.CFrame = cf * d.cf
	end
	local mavnuti = math.sin(ted * 19) * 0.75
	for _, k in n.kridla do
		k.p.CFrame = cf * CFrame.new(k.s * 0.6, 0.2, 0.1) * CFrame.Angles(0, 0, k.s * mavnuti) * CFrame.new(k.s * 0.95, 0, 0)
	end
end

---------------------------------------------------------------------------------------------------

-- Cas do dorusteni nad nejblizsi vytezenou zilou, jen majiteli
local casovac: { gui: BillboardGui, text: TextLabel }? = nil

local function ukazatCas()
	local j = jeskyne
	local nej: Model?, nejD = nil, 9
	if j and uvnitr and j:GetAttribute("Majitel") == hrac.UserId then
		local ja = kdeJsem()
		for _, z in j:GetChildren() do
			if z:IsA("Model") and z:GetAttribute("Stav") == "prazdna" then
				local d = (z:GetPivot().Position - ja).Magnitude
				if d < nejD then
					nej, nejD = z, d
				end
			end
		end
	end
	local c = casovac
	if not nej then
		if c then
			c.gui.Enabled = false
		end
		return
	end
	if not c then
		local gui = Instance.new("BillboardGui")
		gui.Name = "VeinTimer"
		gui.Size = UDim2.fromOffset(104, 32)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		local karta = Styl.ram(gui, "Panel", 0, 0, 104, 32, Styl.PANEL, 8)
		Styl.podlozka(karta)
		Obrazky.ikona(karta, "Krystal", UDim2.fromOffset(20, 16), 22)
		local text = Styl.text(karta, "Time", 38, 5, 54, 22, 17, nil, Enum.TextXAlignment.Left)
		gui.Parent = hrac:WaitForChild("PlayerGui")
		c = { gui = gui, text = text }
		casovac = c
	end
	assert(c)
	local doroste = nej:GetAttribute("Doroste")
	c.text.Text = T.doroste(math.max(0, math.ceil((if typeof(doroste) == "number" then doroste else 0) - workspace:GetServerTimeNow())))
	c.gui.Adornee = nej:FindFirstChild("Rock") :: any
	c.gui.Enabled = true
end

-- Dvakrat za sekundu: ktera jeskyne je nejbliz a jsem v ni?
local function prehled()
	local ja, nej, nejD = kdeJsem(), nil :: Model?, POBLIZ + 20
	for _, m in CollectionService:GetTagged("CrystalCave") do
		if m:IsA("Model") then
			local d = (m:GetPivot().Position - ja).Magnitude
			if d < nejD then
				nej, nejD = m, d
			end
		end
	end
	jeskyne = nej
	uvnitr = nej ~= nil and Mista.uvnitr(nej:GetPivot(), ja)
	if uvnitr and nej then
		if naladaPro ~= nej then
			postavitNaladu(nej)
		end
	elseif nalada then
		zrusitNaladu()
	end
end

local function udalost(z: any)
	if typeof(z) ~= "table" or typeof(z.misto) ~= "Vector3" then
		return
	end
	local moje = z.majitel == hrac.UserId
	local blizko = (z.misto - kamera()).Magnitude < DOHLED
	local barva = barvaZily(z)
	if z.akce == "uder" then
		if blizko then
			ulomky(z.misto, barva, 5)
			UtokEfekt.jiskry(z.misto, barva, 8, 0.4, 9, 26)
		end
	elseif z.akce == "vytezeno" or z.akce == "chycen" then
		local vzacna = z.vzacna == true
		if blizko then
			ulomky(z.misto, barva, if vzacna then 16 else 10)
			UtokEfekt.jiskry(z.misto, barva, if vzacna then 40 else 22, 0.6, 14, 16)
		end
		if moje then
			Zvuky.hrat(if vzacna or z.akce == "chycen" then "vzacna" else "prasklina")
			napisNad(z.misto, T.zisk(z.kolik), if vzacna then Styl.ZLATA else Color3.fromRGB(214, 184, 255))
			letDoPocitadla(z.misto, z.kolik)
		end
	elseif z.akce == "netopyr" then
		if blizko then
			UtokEfekt.jiskry(z.misto, barva, 16, 0.5, 9, 4)
		end
		if moje then
			Zvuky.hrat("dosed", 1.5)
		end
	elseif z.akce == "utekl" then
		if blizko then
			UtokEfekt.jiskry(z.misto, barva, 10, 0.4, 7, -6)
		end
		if moje then
			napisNad(z.misto, T.utekl, Styl.TLUMENA)
		end
	end
end

function Jeskyne.start()
	pocitadlo = vyrobitPocitadlo()
	napsat(0)
	Sit.zprava("Stav").OnClientEvent:Connect(function(stav: any)
		mam = if typeof(stav.krystaly) == "number" then stav.krystaly else 0
		-- Nove krystaly teprve poleti: zprava o nich prijde hned po stavu
		task.delay(0.2, function()
			if leti <= 0 then
				napsat(mam)
			end
		end)
	end)
	Sit.zprava("Zily").OnClientEvent:Connect(udalost)
	CollectionService:GetInstanceAddedSignal("CrystalVein"):Connect(novaZila)
	for _, model in CollectionService:GetTagged("CrystalVein") do
		task.spawn(novaZila, model)
	end

	task.spawn(function()
		while true do
			prehled()
			ukazatCas()
			srovnatPocitadlo()
			task.wait(0.25)
		end
	end)

	RunService.PreRender:Connect(function(dt: number)
		local j = jeskyne
		if not j or not j.Parent then
			if next(netopyri) then
				for kotva, n in netopyri do
					n.model:Destroy()
					netopyri[kotva] = nil
				end
			end
			return
		end
		local ted = os.clock()
		if uvnitr then
			kapat(ted)
		end
		local oltar = j:FindFirstChild("Altar")
		local krystal = oltar and oltar:FindFirstChild("AltarCrystal")
		if krystal and krystal:IsA("BasePart") then
			local doma = krystal:GetAttribute("Doma")
			if typeof(doma) == "CFrame" then
				krystal.CFrame = doma * CFrame.new(0, math.sin(ted * 1.6) * 0.22, 0) * CFrame.Angles(0, ted * 0.7, 0)
			end
		end
		local kotva = j:FindFirstChild("CrystalBat")
		if kotva and kotva:IsA("BasePart") then
			local n = netopyri[kotva] or vyrobitNetopyra(kotva)
			netopyri[kotva] = n
			hybatNetopyrem(kotva, n, dt, ted)
		end
		for k, n in netopyri do
			if k ~= kotva then
				n.model:Destroy()
				netopyri[k] = nil
			end
		end
	end)
end

return Jeskyne
