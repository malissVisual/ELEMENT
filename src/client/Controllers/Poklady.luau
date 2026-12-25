--!strict
-- Zakopane poklady (prototyp): svitici kus mapy vyskoci z prekazky a doleti k hraci, truhla vyjede z jamy,
-- otevre se a vyletaji z ni mince. Pravidla a odmeny jsou na serveru (Systems/Poklady), tady je jen vzhled.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Poklady)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Gemy = require(script.Parent.Parent.Gemy)
local Pruhy = require(script.Parent.Parent.Pruhy)
local Styl = require(script.Parent.Parent.Styl)

local Poklady = {}
local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local nahoda = Random.new()
local PERGAMEN, ZLATO, DREVO = rgb(244, 220, 160), rgb(255, 208, 70), rgb(138, 84, 48)

local function dil(rodic: Instance, cf: CFrame, velikost: Vector3, barva: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = barva
	p.Size = velikost
	p.CFrame = cf
	p.Parent = rodic
	return p
end

local function jiskry(rodic: Instance, kolik: number, rychlost: number)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Color = ColorSequence.new(ZLATO, Color3.new(1, 1, 1))
	e.Size = NumberSequence.new(0.8, 0)
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(rychlost * 0.6, rychlost)
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = 0.8
	e.Parent = rodic
	e:Emit(kolik)
end

local function kusMapy(z: any)
	local model = Instance.new("Model")
	model.Name = "MapPiece"
	local papir = dil(model, CFrame.new(), Vector3.new(2, 2.4, 0.2), PERGAMEN, true)
	dil(model, CFrame.new(0.2, -0.2, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.2, 0.25, 0.3), rgb(224, 58, 50))
	dil(model, CFrame.new(0.2, -0.2, 0) * CFrame.Angles(0, 0, math.rad(-45)), Vector3.new(1.2, 0.25, 0.3), rgb(224, 58, 50))
	local svetlo = Instance.new("PointLight")
	svetlo.Color, svetlo.Range, svetlo.Brightness = ZLATO, 14, 2
	svetlo.Parent = papir
	model.WorldPivot = CFrame.new()
	model:PivotTo(CFrame.new(z.misto))
	model.Parent = workspace
	jiskry(papir, 24, 14)
	local kdo = Players:GetPlayerByUserId(z.majitel)
	local t = 0
	local nahore = z.misto + Vector3.new(0, 6, 0)
	while t < 1.9 do
		t += RunService.PreRender:Wait()
		local postava = kdo and kdo.Character
		local kde = z.misto:Lerp(nahore, 1 - (1 - math.min(1, t / 0.5)) ^ 3)
		if t > 1.3 and postava then
			local a = math.min(1, (t - 1.3) / 0.6)
			kde = nahore:Lerp(postava:GetPivot().Position, a * a)
			model:ScaleTo(math.max(0.15, 1 - a * 0.8))
		end
		model:PivotTo(CFrame.new(kde) * CFrame.Angles(0, t * 6, 0))
	end
	model:Destroy()
end

local function truhla(z: any)
	local m: CFrame = z.misto
	local slozka = Instance.new("Folder")
	slozka.Name = "TreasureChest"
	dil(slozka, m * CFrame.new(0, 0.14, 0), Vector3.new(5, 0.26, 5), rgb(40, 26, 20))
	local telo = Instance.new("Model")
	dil(telo, CFrame.new(0, 0.9, 0), Vector3.new(3.6, 1.8, 2.4), DREVO)
	dil(telo, CFrame.new(0, 1.7, 0), Vector3.new(3.3, 0.3, 2.1), ZLATO, true)
	for _, x in { -1.3, 1.3 } do
		dil(telo, CFrame.new(x, 0.9, 0), Vector3.new(0.4, 1.9, 2.5), ZLATO)
	end
	telo.WorldPivot = CFrame.new()
	telo.Parent = slozka
	local viko = Instance.new("Model")
	dil(viko, CFrame.new(0, 0.45, -1.2), Vector3.new(3.7, 0.9, 2.5), DREVO)
	dil(viko, CFrame.new(0, 0.1, -2.5), Vector3.new(0.8, 0.9, 0.3), ZLATO)
	viko.WorldPivot = CFrame.new() -- pant vzadu
	viko.Parent = slozka
	slozka.Parent = workspace

	type Mince = { p: Part, v: Vector3 }
	local mince: { Mince } = {}
	local pant = CFrame.new(0, 1.85, 1.2)
	local t, otevreno = 0, false
	while t < 5 do
		local dt = RunService.PreRender:Wait()
		t += dt
		local vys = 1 - (1 - math.min(1, t / 0.9)) ^ 3
		local trese = if t > 0.9 and t < 1.3 then math.sin(t * 60) * 0.06 else 0
		local cf = m * CFrame.new(trese, -2.2 + vys * 2.5, 0)
		telo:PivotTo(cf)
		viko:PivotTo(cf * pant * CFrame.Angles(math.rad(105) * math.clamp((t - 1.3) / 0.3, 0, 1), 0, 0))
		if t > 1.3 and not otevreno then
			otevreno = true
			local bod = dil(slozka, cf * CFrame.new(0, 2.4, 0), Vector3.one, ZLATO)
			bod.Transparency = 1
			jiskry(bod, 40, 22)
			local druh = if z.vejce then Druhy.najit(z.vejce) else nil
			-- Zlato a gemy s obrazky vedle sebe, pod nimi pripadne vejce
			local gemu = Gemy.kolik(z.gemy)
			local w, h = 240, if druh then 76 else 44
			local tabule = Instance.new("BillboardGui")
			tabule.Name = "ChestReward"
			tabule.Size = UDim2.fromOffset(w + 24, h + 24)
			tabule.StudsOffset = Vector3.new(0, 4.5, 0)
			tabule.AlwaysOnTop = true
			tabule.LightInfluence = 0
			tabule.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			local f = Styl.ram(tabule, "Chip", 12, 12, w, h, Styl.PANEL, Styl.ROH)
			Styl.podlozka(f)
			local rada = Styl.ram(f, "Reward", 0, 4, w, 36)
			Styl.rada(rada, 6)
			Styl.znak(rada, "Zlato", 28, 1)
			Styl.volnyText(rada, "Gold", 36, 20, nil, 2).Text = `+{Styl.sCarkami(z.zlato)}`
			if gemu > 0 then
				Styl.ram(rada, "Gap", 0, 0, 6, 1).LayoutOrder = 3
				Styl.znak(rada, "Gemy", 28, 4)
				Styl.volnyText(rada, "Gems", 36, 20, nil, 5).Text = `+{gemu}`
			end
			if druh then
				Styl.text(f, "Egg", 12, 44, w - 24, 22, 16, Styl.TLUMENA).Text = Texty.POKLADY.vejce(druh.jmeno)
			end
			Styl.nastred(f)
			Styl.poskocit(f, 0.4)
			tabule.Parent = bod
			for i = 1, 16 do
				local p = dil(slozka, bod.CFrame, Vector3.new(0.25, 1, 1), if i % 5 == 0 then Styl.TYRKYS else ZLATO, i % 5 == 0)
				p.Shape = Enum.PartType.Cylinder
				local uhel = i / 16 * 2 * math.pi
				mince[i] = { p = p, v = Vector3.new(math.cos(uhel) * nahoda:NextNumber(5, 11), nahoda:NextNumber(24, 36), math.sin(uhel) * nahoda:NextNumber(5, 11)) }
			end
		end
		for _, c in mince do
			c.v -= Vector3.new(0, 70 * dt, 0)
			local kam = c.p.Position + c.v * dt
			if kam.Y < m.Y + 0.5 then
				kam = Vector3.new(kam.X, m.Y + 0.5, kam.Z)
				c.v = Vector3.new(c.v.X * 0.5, -c.v.Y * 0.35, c.v.Z * 0.5)
			end
			c.p.CFrame = CFrame.new(kam) * CFrame.Angles(t * 5, t * 7, 0)
			c.p.Transparency = math.clamp((t - 4) / 0.8, 0, 1)
		end
	end
	slozka:Destroy()
end

-- Mapa v panelu: tri dily pergamenu se zamky jako skladacka. Chybejici dil je tmava dira, novy priskoci
-- shora a s poslednim se dily srazi k sobe v jednu mapu s cestou a cervenym X.
local DIL_X, DIL_Y = 32, 40
local DIL_VLEVO, DIL_NAHORE = 12, 10 -- kde v pruhu zacina prvni dil
type Mapa = { nastavit: (mam: number, slozit: boolean) -> () }
local function mapa(rodic: GuiObject): Mapa
	local HNEDA, CESTA = rgb(150, 104, 58), rgb(122, 78, 44)
	local dily: { { f: Frame, skok: UIScale } } = {}
	local function tvar(kam: Instance, x: number, y: number, w: number, h: number, barva: Color3, polomer: number, uhel: number?): Frame
		local f = Styl.ram(kam, "Mark", x + w / 2, y + h / 2, w, h, barva, polomer)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Rotation = uhel or 0
		return f
	end
	for i = 1, Pravidla.KUSU do
		local dira = Styl.ram(rodic, "Slot" .. i, DIL_VLEVO + (i - 1) * (DIL_X + 5), DIL_NAHORE, DIL_X, DIL_Y, Styl.DRAHA, 5)
		dira.BackgroundTransparency = 0.3
		Styl.obtah(dira, Styl.VYPNUTA, 1)
		local f = Styl.ram(rodic, "Piece" .. i, 0, 0, DIL_X, DIL_Y, if i == 2 then rgb(236, 208, 144) else PERGAMEN, 4)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.ZIndex = 10 - i -- zamek dilu lezi pres souseda vpravo
		Styl.obtah(f, HNEDA, 2)
		if i < Pravidla.KUSU then
			local zamek = tvar(f, DIL_X - 4, 15, 11, 11, f.BackgroundColor3, 6)
			Styl.obtah(zamek, HNEDA, 2)
			tvar(f, DIL_X - 9, 13, 8, 15, f.BackgroundColor3, 0) -- zakryje obrys uvnitr dilu
		end
		if i == 1 then
			tvar(f, 3, 4, 17, 13, rgb(98, 178, 214), 6) -- more
			tvar(f, 7, 7, 9, 6, rgb(104, 176, 92), 3) -- ostruvek
			tvar(f, 6, 30, 7, 3, CESTA, 1, -20)
			tvar(f, 17, 25, 7, 3, CESTA, 1, -20)
		elseif i == 2 then
			tvar(f, 9, 5, 12, 12, rgb(104, 176, 92), 6) -- palma
			tvar(f, 14, 14, 3, 7, CESTA, 0)
			tvar(f, 5, 27, 7, 3, CESTA, 1, 25)
			tvar(f, 16, 31, 7, 3, CESTA, 1, 5)
		else
			tvar(f, 6, 30, 6, 3, CESTA, 1, -30)
			tvar(f, 7, 13, 20, 5, rgb(224, 58, 50), 2, 45)
			tvar(f, 7, 13, 20, 5, rgb(224, 58, 50), 2, -45)
		end
		local skok = Instance.new("UIScale")
		skok.Parent = f
		dily[i] = { f = f, skok = skok }
	end
	local minule = 0
	return {
		nastavit = function(mam: number, slozit: boolean)
			for i, d in dily do
				local volne = UDim2.fromOffset(DIL_VLEVO + (i - 1) * (DIL_X + 5) + DIL_X / 2, DIL_NAHORE + DIL_Y / 2)
				local spolu = UDim2.fromOffset(DIL_VLEVO + 5 + (i - 1) * DIL_X + DIL_X / 2, DIL_NAHORE + DIL_Y / 2)
				local novy = i <= mam and (i == mam or slozit) and not (slozit and i <= minule)
				d.f.Visible = i <= mam
				d.f.Position = volne
				d.skok.Scale = 1
				if novy then
					d.f.Position = volne - UDim2.fromOffset(0, 34)
					d.skok.Scale = 1.5
					local doba = TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
					TweenService:Create(d.f, doba, { Position = volne }):Play()
					TweenService:Create(d.skok, doba, { Scale = 1 }):Play()
				end
				if slozit then
					task.delay(0.6, function()
						TweenService:Create(d.f, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = spolu }):Play()
					end)
				end
				local dira = rodic:FindFirstChild("Slot" .. i)
				if dira and dira:IsA("GuiObject") then
					dira.Visible = not slozit
				end
			end
			minule = if slozit then 0 else mam
		end,
	}
end

function Poklady.start()
	if not Config.PROTOTYP.POKLADY then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Treasure"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- zamky dilu mapy lezi pres souseda i se svou kresbou
	gui.Parent = hrac:WaitForChild("PlayerGui")
	-- 360 x 60: dily mapy 12-118, texty 132-348
	local ram = Styl.ram(gui, "Toast", 0, 0, 360, 60, Styl.PANEL, Styl.ROH)
	Styl.podlozka(ram)
	Styl.stin(ram)
	local pruh = Pruhy.novy(gui, ram, 0)
	local obrazek = mapa(ram)
	local nadpis = Styl.text(ram, "Label", 132, 8, 216, 24, 20, nil, Enum.TextXAlignment.Left)
	local popis = Styl.text(ram, "Detail", 132, 32, 216, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)

	-- Novy kus mapy nahradi zpravu o starsim
	local function ukazat(titul: string, radek: string, mam: number, sekund: number, slozit: boolean)
		Pruhy.ohlasit(pruh, sekund, function()
			nadpis.Text, popis.Text = titul, radek
			obrazek.nastavit(mam, slozit)
		end, nil, true)
	end

	Sit.zprava("Poklad").OnClientEvent:Connect(function(z: any)
		if z.akce == "kus" then
			if z.majitel == hrac.UserId then
				ukazat(Texty.POKLADY.kus, Texty.POKLADY.zbyva(Pravidla.KUSU - z.kusy), z.kusy, 4, false)
			end
			kusMapy(z)
		elseif z.akce == "mapa" then
			ukazat(Texty.POKLADY.mapa(z.ostrov), Texty.POKLADY.kopej, Pravidla.KUSU, 8, true)
		elseif z.akce == "truhla" then
			truhla(z)
		end
	end)
end

return Poklady
