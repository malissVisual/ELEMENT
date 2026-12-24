--!strict
-- Prisery na Farmlandu na obrazovce (zadani autora 24. 12.). Server (Systems/Prisery) posouva neviditelne kotvy
-- ve Workspace.Monsters, tady k nim patri vzhled ze studs dilu, pohyb, ukazatel zivota, mec a srdce hrace.
-- Utok: klavesa F, levy klik do sveta, klepnuti na priseru nebo tlacitko s mecem. Trefi se nejblizsi prisera.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Prisery)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Klavesy = require(script.Parent.Parent.Klavesy)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Sceny = require(script.Parent.Parent.Sceny)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local Efekty = require(script.Parent.Efekty)
local Naradi = require(script.Parent.Naradi)
local Partak = require(script.Parent.Partak)
local Zvuky = require(script.Parent.Zvuky)

local Prisery = {}

local rgb = Color3.fromRGB
local VODOROVNE = Vector3.new(1, 0, 1)
local BLIZKO = 45 -- odtud je videt tlacitko a srdce
local T = Texty.PRISERY

type Prisera = {
	kotva: BasePart,
	model: Model,
	hlina: Model,
	druh: Pravidla.Druh,
	cf: CFrame,
	faze: number,
	zasahOd: number,
	zivot: Frame,
	tabule: BillboardGui,
	ocka: { BasePart },
	stav: string,
}

local hrac = Players.LocalPlayer
local prisery: { [BasePart]: Prisera } = {}
local posledniSek = 0
local ran = 0 -- kolik ran hrac prave ma; srdci je podle partaka (Pravidla.srdci)
local nahoda = Random.new()

---------------------------------------------------------------------------------------------------
-- Vzhled. Pivot je na zemi pod stredem, -Z je predek.
---------------------------------------------------------------------------------------------------

local function dilek(m: Model, jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3): Part
	local p = Studs.dil(m, jmeno, CFrame.new(x, y, z), Vector3.new(sx, sy, sz), barva)
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	return p
end

local OKO = rgb(255, 214, 74)

local STAVITELE: { [string]: (Model) -> { BasePart } } = {
	-- Bahnak: tri hroudy na sobe, trs travy a houba na hlave
	bahnik = function(m: Model)
		local bahno, tmave, travaB = rgb(128, 88, 56), rgb(96, 64, 42), rgb(92, 168, 72)
		dilek(m, "Foot", -0.7, 0.35, -0.1, 0.9, 0.7, 1.3, tmave)
		dilek(m, "Foot", 0.7, 0.35, -0.1, 0.9, 0.7, 1.3, tmave)
		dilek(m, "Body", 0, 1.35, 0, 2.6, 1.5, 2.2, bahno)
		dilek(m, "Belly", 0, 1.2, -1.1, 1.8, 0.9, 0.3, tmave)
		dilek(m, "Head", 0, 2.6, -0.1, 2.1, 1.2, 1.8, bahno:Lerp(Color3.new(1, 1, 1), 0.1))
		dilek(m, "Arm", -1.6, 1.4, -0.3, 0.7, 1.4, 0.9, tmave)
		dilek(m, "Arm", 1.6, 1.4, -0.3, 0.7, 1.4, 0.9, tmave)
		dilek(m, "Grass", -0.4, 3.35, 0, 1, 0.4, 1, travaB)
		dilek(m, "Stem", 0.55, 3.45, 0.2, 0.3, 0.6, 0.3, rgb(244, 232, 208))
		dilek(m, "Cap", 0.55, 3.9, 0.2, 0.9, 0.4, 0.9, rgb(218, 64, 58))
		dilek(m, "Mouth", 0, 2.25, -1.02, 0.9, 0.22, 0.12, rgb(44, 28, 22))
		return { dilek(m, "Eye", -0.5, 2.75, -1.03, 0.45, 0.4, 0.12, OKO), dilek(m, "Eye", 0.5, 2.75, -1.03, 0.45, 0.4, 0.12, OKO) }
	end,
	-- Kaminek: maly rychly krab z kamene
	kaminek = function(m: Model)
		local kamen, tmavy = rgb(136, 142, 156), rgb(92, 98, 114)
		for _, s in { -1, 1 } do
			dilek(m, "Leg", s * 0.75, 0.3, -0.5, 0.35, 0.6, 0.35, tmavy)
			dilek(m, "Leg", s * 0.75, 0.3, 0.5, 0.35, 0.6, 0.35, tmavy)
			dilek(m, "Claw", s * 1.1, 0.8, -1, 0.5, 0.5, 0.8, tmavy)
		end
		dilek(m, "Body", 0, 1.05, 0, 1.8, 1, 1.7, kamen)
		dilek(m, "Shell", 0, 1.7, 0.1, 1.3, 0.5, 1.2, kamen:Lerp(Color3.new(1, 1, 1), 0.15))
		dilek(m, "Moss", 0.2, 2, 0.2, 0.7, 0.2, 0.7, rgb(92, 168, 72))
		dilek(m, "Crystal", -0.4, 2.1, 0.1, 0.3, 0.7, 0.3, rgb(120, 220, 240))
		return { dilek(m, "Eye", -0.4, 1.2, -0.88, 0.35, 0.35, 0.12, rgb(255, 120, 90)), dilek(m, "Eye", 0.4, 1.2, -0.88, 0.35, 0.35, 0.12, rgb(255, 120, 90)) }
	end,
	-- Balvan: velky golem s pestmi az u zeme
	balvan = function(m: Model)
		local kamen, tmavy, svetly = rgb(116, 120, 134), rgb(80, 84, 98), rgb(148, 152, 164)
		dilek(m, "Leg", -0.9, 0.7, 0, 1.2, 1.4, 1.4, tmavy)
		dilek(m, "Leg", 0.9, 0.7, 0, 1.2, 1.4, 1.4, tmavy)
		dilek(m, "Body", 0, 2.6, 0, 3.8, 2.6, 2.6, kamen)
		dilek(m, "Shoulders", 0, 3.9, 0.1, 4.6, 0.9, 2.8, svetly)
		dilek(m, "Head", 0, 4.7, -0.5, 1.9, 1.3, 1.7, kamen)
		dilek(m, "Brow", 0, 5.2, -1.4, 2, 0.35, 0.3, tmavy)
		dilek(m, "Moss", 1, 4.45, 0.3, 1.6, 0.3, 1.8, rgb(92, 168, 72))
		dilek(m, "Core", 0, 2.7, -1.35, 1, 1, 0.2, rgb(255, 150, 70)).Material = Enum.Material.Neon
		for _, s in { -1, 1 } do
			dilek(m, "Arm", s * 2.5, 2.7, -0.2, 1, 2, 1.2, tmavy)
			dilek(m, "Fist", s * 2.5, 1.2, -0.4, 1.5, 1.4, 1.7, svetly)
		end
		return { dilek(m, "Eye", -0.45, 4.75, -1.4, 0.5, 0.35, 0.12, OKO), dilek(m, "Eye", 0.45, 4.75, -1.4, 0.5, 0.35, 0.12, OKO) }
	end,
}

local function kopka(polomer: number): Model
	local m = Instance.new("Model")
	m.Name = "MonsterDirt"
	m.WorldPivot = CFrame.identity
	for i = 1, 6 do
		local u = i / 6 * 2 * math.pi
		dilek(m, "Dirt", math.cos(u) * polomer * 0.7, 0.25, math.sin(u) * polomer * 0.7, 0.9, 0.7, 0.9, if i % 2 == 0 then rgb(122, 84, 54) else rgb(98, 66, 42))
	end
	dilek(m, "Dirt", 0, 0.45, 0, polomer * 1.1, 0.9, polomer * 1.1, rgb(110, 74, 48))
	return m
end

-- Cislo zasahu: jen obkreslene cislice, chodi rychle za sebou. Zpravy a odmeny jsou kostky (Efekty.cislo).
local function napsat(misto: Vector3, text: string, barva: Color3, velikost: number, doba: number)
	local kotva = Sceny.kotva(workspace, "MonsterText", misto, doba)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromOffset(260, 40)
	tabule.AlwaysOnTop = true
	tabule.LightInfluence = 0
	local napis = Instance.new("TextLabel")
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.FontFace = Sceny.FONT
	napis.TextSize = velikost
	napis.TextColor3 = barva
	Styl.obrys(napis, 2.5)
	napis.Text = text
	napis.Parent = tabule
	tabule.Parent = kotva
	task.spawn(function()
		local od = os.clock()
		while kotva.Parent and os.clock() - od < doba do
			tabule.StudsOffsetWorldSpace = Vector3.new(0, (os.clock() - od) * 3, 0)
			task.wait()
		end
	end)
end

local function pridat(kotva: Instance)
	if not kotva:IsA("BasePart") or prisery[kotva] then
		return
	end
	local druh: Pravidla.Druh? = nil
	for _, d in Pravidla.DRUHY do
		if d.id == kotva:GetAttribute("Druh") then
			druh = d
		end
	end
	local stavitel = druh and STAVITELE[druh.id]
	if not druh or not stavitel then
		return
	end
	local model = Instance.new("Model")
	model.Name = "Monster"
	model.WorldPivot = CFrame.identity
	local ocka = stavitel(model)
	for _, o in ocka do
		o.Material = Enum.Material.Neon
	end
	local hlina = kopka(druh.polomer)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromOffset(80, 16)
	tabule.StudsOffsetWorldSpace = Vector3.new(0, druh.vyska + 1.1, 0)
	tabule.AlwaysOnTop = true
	tabule.LightInfluence = 0
	tabule.MaxDistance = 70
	tabule.Enabled = false
	tabule.Adornee = kotva
	local ram = Instance.new("Frame")
	ram.Size = UDim2.fromScale(1, 1)
	ram.BackgroundColor3 = Styl.INK
	ram.BorderSizePixel = 0
	ram.Parent = tabule
	Styl.zaoblit(ram, 6)
	local zivot = Instance.new("Frame")
	zivot.Position = UDim2.fromOffset(2, 2)
	zivot.Size = UDim2.new(1, -4, 1, -4)
	zivot.BackgroundColor3 = Styl.CERVENA
	zivot.BorderSizePixel = 0
	zivot.Parent = ram
	Styl.zaoblit(zivot, 4)
	Styl.okraj(zivot, 12, 4)
	tabule.Parent = model
	hlina:PivotTo(kotva.CFrame)
	model:PivotTo(kotva.CFrame * CFrame.new(0, -druh.vyska - 2, 0))
	hlina.Parent = workspace
	model.Parent = workspace
	prisery[kotva] = {
		kotva = kotva, model = model, hlina = hlina, druh = druh, cf = kotva.CFrame, faze = nahoda:NextNumber(0, 6),
		zasahOd = 0, zivot = zivot, tabule = tabule, ocka = ocka, stav = "",
	}
end

local function odebrat(kotva: Instance)
	local p = if kotva:IsA("BasePart") then prisery[kotva] else nil
	if p then
		prisery[kotva :: BasePart] = nil
		p.model:Destroy()
		p.hlina:Destroy()
	end
end

local function kreslit(p: Prisera, dt: number, ted: number)
	local stav = p.kotva:GetAttribute("Stav")
	local od = p.kotva:GetAttribute("Od")
	local vek = if typeof(od) == "number" then math.max(0, workspace:GetServerTimeNow() - od) else 0
	local cil = p.kotva.CFrame
	local pohyb = ((cil.Position - p.cf.Position) * VODOROVNE).Magnitude
	p.cf = if pohyb > 12 then cil else p.cf:Lerp(cil, 1 - math.exp(-dt * 10))
	if stav ~= p.stav then
		p.stav = if typeof(stav) == "string" then stav else ""
		if stav == "leze" then
			Zvuky.hrat("stavba", 0.7)
			Sceny.castice("MonsterDust", cil.Position + Vector3.yAxis, { barva = rgb(140, 100, 66), pocet = 16, velikost = 1, rychlost = NumberRange.new(6, 13), zivot = NumberRange.new(0.4, 0.9), rozptyl = 60, tiha = 24, brzda = 1.5 })
		end
	end
	local jde = math.clamp(pohyb / 0.6, 0, 1)
	p.faze += dt * (3 + jde * p.druh.rychlost * 0.9)
	local hloubka, naklon, zvedni = 0, 0, 0
	if stav == "hlina" then
		hloubka = p.druh.vyska + 2
		p.hlina:PivotTo(cil * CFrame.new(math.sin(ted * 38) * 0.12, math.abs(math.sin(ted * 9)) * 0.18, math.cos(ted * 31) * 0.12))
	elseif stav == "leze" then
		hloubka = (1 - Sceny.pruzne(math.clamp(vek / Pravidla.LEZE, 0, 1))) * p.druh.vyska
	elseif stav == "zahrabava" then
		hloubka = Sceny.hladce(math.clamp(vek / Pravidla.ZAHRABAVA, 0, 1)) * (p.druh.vyska + 2)
	elseif stav == "naprah" then
		-- Zaklon a prudky vypad: hrac vidi, kdy uhnout
		local u = math.clamp(vek / p.druh.naprah, 0, 1)
		naklon = if u < 0.75 then u / 0.75 * 0.45 else 0.45 - (u - 0.75) / 0.25 * 1.05
		zvedni = if u < 0.75 then u * 0.6 else 0
	end
	p.hlina.Parent = if stav == "hlina" or stav == "leze" or stav == "zahrabava" then workspace else nil
	local otres = math.max(0, 1 - (ted - p.zasahOd) / 0.22)
	local skok = math.abs(math.sin(p.faze)) * (0.08 + jde * (if p.druh.id == "balvan" then 0.25 else 0.55))
	p.model:PivotTo(
		p.cf * CFrame.new(math.sin(ted * 60) * otres * 0.25, skok + zvedni - hloubka, otres * 0.7)
			* CFrame.Angles(naklon + otres * 0.35, 0, math.sin(p.faze) * (0.05 + jde * 0.08))
	)
	local zluta = if stav == "naprah" then rgb(255, 70, 50) else OKO
	for _, o in p.ocka do
		o.Color = zluta
	end
	local zivoty, plne = p.kotva:GetAttribute("Zivoty"), p.kotva:GetAttribute("Plne")
	if typeof(zivoty) == "number" and typeof(plne) == "number" then
		p.zivot.Size = UDim2.new(math.clamp(zivoty / plne, 0, 1), -4, 1, -4)
		p.tabule.Enabled = stav ~= "hlina" and stav ~= "zahrabava"
	end
end

---------------------------------------------------------------------------------------------------
-- Utok hrace, srdce a tlacitko
---------------------------------------------------------------------------------------------------

local function mojeMisto(): Vector3?
	local postava = hrac.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	return if postava and clovek and clovek.Health > 0 then postava:GetPivot().Position else nil
end

-- Nejblizsi prisera, na kterou jde utocit
local function nejblizsi(): (Prisera?, number)
	local ja = mojeMisto()
	local nej: Prisera?, dal = nil, math.huge
	if ja then
		for _, p in prisery do
			if p.stav ~= "hlina" and p.stav ~= "zahrabava" and p.stav ~= "" then
				local d = ((p.kotva.Position - ja) * VODOROVNE).Magnitude - p.druh.polomer
				if d < dal then
					nej, dal = p, d
				end
			end
		end
	end
	return nej, dal
end

local function smi(): boolean
	local kamera = workspace.CurrentCamera
	return not Okna.jeOtevrene() and not Stavba.poklada() and kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom
end

local function sekat(jenBlizko: boolean): boolean
	local p, dal = nejblizsi()
	local postava = hrac.Character
	if not p or not postava or not smi() or os.clock() - posledniSek < Pravidla.PAUZA_MECE then
		return false
	end
	if jenBlizko and dal > Pravidla.DOSAH_MECE + 5 then
		return false -- klik do sveta daleko od priser neni utok
	end
	posledniSek = os.clock()
	Naradi.svihnout(postava, "mec", p.kotva.Position)
	Zvuky.hrat("klik", 1.8)
	if dal <= Pravidla.DOSAH_MECE then
		Sit.zprava("Prisery"):FireServer("sek", p.kotva:GetAttribute("Id"))
	end
	return true
end

type Panel = { gui: ScreenGui, tlacitko: TextButton, rana: Frame, rada: Frame?, srdci: number, srdce: { Frame } }

local function postavitPanel(): Panel
	local gui = Instance.new("ScreenGui")
	gui.Name = "MonsterFight"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	local rana = Instance.new("Frame")
	rana.Size = UDim2.fromScale(1, 1)
	rana.BackgroundColor3 = Styl.CERVENA
	rana.BackgroundTransparency = 1
	rana.BorderSizePixel = 0
	rana.Active = false
	rana.Parent = gui
	-- Nad skokem na telefonu, na pocitaci vpravo dole
	local t = Instance.new("TextButton")
	t.Name = "Attack"
	t.AnchorPoint = Vector2.new(1, 1)
	t.Position = UDim2.new(1, -28, 1, -130)
	t.Size = UDim2.fromOffset(84, 84)
	t.BackgroundColor3 = Styl.AKCENT.Souboj
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = true
	t.Parent = gui
	Styl.zaoblit(t, 16)
	Styl.plastika(t, 84, 7)
	Styl.obtah(t, Styl.INK, 2.5)
	Obrazky.ikona(t, "Souboj", UDim2.fromOffset(42, 32), 46)
	Klavesy.stitek(t, "F", UDim2.fromOffset(4, 4))
	local popis = Instance.new("TextLabel")
	popis.BackgroundTransparency = 1
	popis.Position = UDim2.fromOffset(0, 55)
	popis.Size = UDim2.new(1, 0, 0, 20)
	popis.FontFace = Styl.PISMO
	popis.TextSize = 17
	popis.TextColor3 = Styl.KREM
	popis.Text = T.utok
	popis.ZIndex = 3
	Styl.obrys(popis, 2)
	popis.Parent = t
	gui.Parent = hrac:WaitForChild("PlayerGui")
	return { gui = gui, tlacitko = t, rana = rana, rada = nil, srdci = 0, srdce = {} }
end

-- Srdce lezi v kostce nad tlacitkem, za ztracenym zustane tmavy dulek. Pocet se meni s partakem,
-- srdce od nej maji dulek v jeho barve.
local function ukazatSrdce(panel: Panel)
	local srdci = Pravidla.srdci(hrac:GetAttribute("PartakLevel"))
	if srdci ~= panel.srdci then
		if panel.rada then
			panel.rada:Destroy()
		end
		local sirka = srdci * 34 + 10
		local rada = Styl.ram(panel.gui, "Hearts", 0, 0, sirka, 42, Styl.PANEL, 12)
		rada.AnchorPoint = Vector2.new(0.5, 1)
		rada.Position = UDim2.new(1, -math.max(70, sirka / 2 + 14), 1, -224) -- nad tlacitkem, delsi rada roste doleva
		Styl.vystupky(rada, Styl.AKCENT.Souboj, sirka, srdci)
		Styl.plastika(rada, 42, 5)
		Styl.obtah(rada, Styl.INK, 2)
		panel.rada, panel.srdci = rada, srdci
		table.clear(panel.srdce)
		for i = 1, srdci do
			local x = 5 + (i - 1) * 34
			Styl.ram(rada, "Slot", x + 3, 5, 28, 28, if i > Pravidla.RAN then Styl.ZELENA:Lerp(Styl.INK, 0.45) else Styl.INK, 8)
			table.insert(panel.srdce, Obrazky.ikona(rada, "Krizeni", UDim2.fromOffset(x + 17, 19), 28))
		end
	end
	-- Kdo zraneny poslal partaka domu, ma jeste jedno srdce (stejne pocita server)
	local zbyva = math.max(1, srdci - ran)
	for i, s in panel.srdce do
		s.Visible = i <= zbyva
	end
end

function Prisery.start()
	if not Config.PROTOTYP.PRISERY then
		return
	end
	local slozka = workspace:WaitForChild("Monsters")
	slozka.ChildAdded:Connect(pridat)
	slozka.ChildRemoved:Connect(odebrat)
	for _, k in slozka:GetChildren() do
		pridat(k)
	end
	local panel = postavitPanel()
	panel.tlacitko.Activated:Connect(function()
		sekat(false)
	end)
	UserInputService.InputBegan:Connect(function(vstup: InputObject, gui: boolean)
		if gui or UserInputService:GetFocusedTextBox() then
			return
		end
		if vstup.KeyCode == Enum.KeyCode.F or vstup.KeyCode == Enum.KeyCode.ButtonR2 then
			sekat(false)
		elseif vstup.UserInputType == Enum.UserInputType.MouseButton1 then
			sekat(true)
		end
	end)
	UserInputService.TouchTapInWorld:Connect(function(_: Vector2, gui: boolean)
		if not gui then
			sekat(true)
		end
	end)
	Sit.zprava("Prisery").OnClientEvent:Connect(function(z: any)
		if typeof(z) ~= "table" then
			return
		end
		local ja = mojeMisto()
		if z.akce == "vlna" then
			Zvuky.hrat("boss", 1.3)
			if ja then
				Efekty.cislo(ja + Vector3.new(0, 5, 0), T.vlna(z.pocet), Styl.CERVENA, nil, 2.4)
				if z.prvni then
					task.delay(2.2, function()
						Efekty.cislo((mojeMisto() or ja) + Vector3.new(0, 5, 0), T.rada, Styl.MODRA, nil, 3.4)
					end)
				end
			end
		elseif z.akce == "vypad" then
			-- Partak vyrazi, zasah za nim prijde o Pravidla.VYPAD pozdeji
			local pan = Players:GetPlayerByUserId(z.kdo)
			for _, p in prisery do
				if pan and p.kotva:GetAttribute("Id") == z.id then
					Partak.zautocit(pan, p.kotva, p.druh.polomer)
				end
			end
		elseif z.akce == "zasah" then
			local barvaZivlu = if z.zivel then Druhy.BARVY_ELEMENTU[z.zivel :: Druhy.Element] else nil
			for _, p in prisery do
				if p.kotva:GetAttribute("Id") == z.id then
					p.zasahOd = os.clock()
					local nad = p.kotva.Position + Vector3.new(nahoda:NextNumber(-1, 1), p.druh.vyska + 1, 0)
					napsat(nad, if z.krit then `{z.kolik}!` else tostring(z.kolik), if z.krit then Styl.AKCENT.Build elseif barvaZivlu then barvaZivlu:Lerp(Color3.new(1, 1, 1), 0.4) else Styl.KREM, if z.krit then 34 else 24, 0.7)
					if barvaZivlu then
						-- Ohen a vzduch stoupaji, voda a hlina padaji
						Sceny.castice("BuddyHit", p.kotva.Position + Vector3.new(0, p.druh.vyska * 0.55, 0), {
							barva = barvaZivlu:Lerp(Color3.new(1, 1, 1), 0.35), barva2 = barvaZivlu, pocet = 16, velikost = 0.55,
							rychlost = NumberRange.new(7, 13), zivot = NumberRange.new(0.3, 0.6), rozptyl = 120,
							tiha = if z.zivel == "Ohen" or z.zivel == "Vzduch" then -6 else 30, brzda = 2,
						})
					end
				end
			end
			Zvuky.hrat(if z.krit then "uderSilny" else "uder", if z.zivel then 1.9 else 1.3)
		elseif z.akce == "smrt" and typeof(z.kde) == "Vector3" then
			local barva = if z.druh == "bahnik" then rgb(128, 88, 56) else rgb(136, 142, 156)
			for i = 1, 14 do
				local k = Studs.dil(workspace, "MonsterBit", CFrame.new(z.kde + Vector3.new(nahoda:NextNumber(-1, 1), nahoda:NextNumber(1, 3), nahoda:NextNumber(-1, 1))), Vector3.one * nahoda:NextNumber(0.4, 0.9), barva:Lerp(if i % 2 == 0 then Color3.new(1, 1, 1) else Color3.new(), 0.12))
				k.Anchored, k.CanCollide, k.CanTouch, k.CanQuery = false, false, false, false
				k.AssemblyLinearVelocity = Vector3.new(nahoda:NextNumber(-14, 14), nahoda:NextNumber(16, 30), nahoda:NextNumber(-14, 14))
				Debris:AddItem(k, 0.9)
			end
			Zvuky.hrat("sklizen", 0.8)
			if z.zlato > 0 then
				Efekty.cislo(z.kde + Vector3.new(0, 4, 0), T.odmena(z.zlato, z.jidlo), Styl.ZLATA, nil, 1.8, "Zlato")
				Zvuky.hrat("zlato")
			end
		elseif z.akce == "rana" then
			ran = z.ran
			ukazatSrdce(panel)
			Zvuky.hrat("uderSilny", 0.8)
			panel.rana.BackgroundTransparency = 0.6
		elseif z.akce == "zahojeno" then
			ran = z.ran
			ukazatSrdce(panel)
		elseif z.akce == "vzdaly" then
			local kde = mojeMisto()
			if kde then
				Efekty.cislo(kde + Vector3.new(0, 5, 0), T.vzdaly, Styl.ZELENA, nil, 2)
			end
			Zvuky.hrat("vylepseni")
		elseif z.akce == "omdlel" then
			ran = 0
			ukazatSrdce(panel)
			panel.rana.BackgroundTransparency = 0.2
			Zvuky.hrat("prohra")
			task.delay(1, function()
				local kde = mojeMisto()
				if kde then
					Efekty.cislo(kde + Vector3.new(0, 5, 0), T.omdlel, Styl.ZELENA, nil, 2.6)
				end
			end)
		end
	end)
	ukazatSrdce(panel)
	hrac:GetAttributeChangedSignal("PartakLevel"):Connect(function()
		ukazatSrdce(panel)
	end)
	-- Kdo ma otevrene okno nebo stavi, na toho prisery neutoci
	local minule = false
	task.spawn(function()
		while true do
			task.wait(0.2)
			local ted = Okna.jeOtevrene() or Stavba.poklada() or Sceny.beziFilm()
			local plocha = hrac:FindFirstChildOfClass("PlayerGui")
			local builder = plocha and plocha:FindFirstChild("IslandBuilder")
			ted = ted or (builder ~= nil and builder:IsA("ScreenGui") and builder.Enabled)
			local hud = plocha and plocha:FindFirstChild("Hud")
			local okno = hud and hud:FindFirstChild("Okno", true)
			ted = ted or (okno ~= nil and okno:IsA("GuiObject") and okno.Visible)
			if ted ~= minule then
				minule = ted
				Sit.zprava("Prisery"):FireServer("okno", ted)
			end
			local _, dal = nejblizsi()
			panel.gui.Enabled = not ted and (dal < BLIZKO or ran > 0) and Okna.volno()
		end
	end)
	RunService.PreRender:Connect(function(dt: number)
		local ted = os.clock()
		for _, p in prisery do
			kreslit(p, math.min(dt, 0.1), ted)
		end
		if panel.rana.BackgroundTransparency < 1 then
			panel.rana.BackgroundTransparency = math.min(1, panel.rana.BackgroundTransparency + dt * 1.4)
		end
	end)
end

return Prisery
