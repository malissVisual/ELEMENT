--!strict
-- Vyloha farmy (zadani autora 20. 12.: "kdyz kliknu na farm, ukaze se mi ta farma v pozadi podle levelu
-- a uvidim veci, co muzu farmovat, jako ve skleniku na vyloze; zasadit rovnou bez menu").
-- Klik na farmu (Controllers/Sber) otevre panel: nahore je scena s domkem farmy podle urovne a pred nim
-- na pultu stoji kostickove plodiny, pod kazdou je karta s cenou, casem a jidlem. Jedno klepnuti zasadi
-- (zprava Zasadit, rozhoduje server). Zamcena plodina je seda a rika, jakou uroven farma potrebuje.
-- Na farme, kde uz neco roste, panel ukaze zbyvajici cas, na zrale tlacitko Harvest.
-- Okno Farm v Hud pouziva stejnou scenu jako pozadi (Vyloha.sklenik) a slouzi k hromadnemu sazeni.
-- Modul nevyzaduje Hud ani Sber (oba vyzaduji jeho).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local Obrazky = require(script.Parent.Parent.Obrazky)

local Vyloha = {}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local TMAVA = rgb(21, 36, 61)
local KARTA = rgb(39, 62, 92)
local ZELENA = rgb(36, 173, 105)
local VYPNUTA = rgb(110, 116, 130)
local KREM = rgb(255, 249, 223)
local DOSAH = 60 -- dal od farmy se vyloha sama zavre

type Stav = {
	zahony: { { uroven: number?, o: number, x: number, z: number } },
	farma: { { plodina: string, zbyva: number } },
}
local stav: Stav? = nil
local stavPrijat = 0

local gui: ScreenGui? = nil
local oknoHud: Instance? = nil -- okno se zalozkami v Hud (hleda se jednou)
local otevrena: number? = nil -- cislo farmy
local cekam = 0 -- os.clock(), kdy hrac klepl na Plant (panel se zavre, az server zasazeni potvrdi)
local obnovit: (() -> ())? = nil

---------------------------------------------------------------------------------------------------
-- Kostickove modely
---------------------------------------------------------------------------------------------------

local function sedy(barva: Color3): Color3
	local h, s, v = barva:ToHSV()
	return Color3.fromHSV(h, s * 0.12, 0.35 + v * 0.4)
end

-- Zraly plod jako samostatny model (ikona nad farmou, pult vylohy). Spodek lezi v pocatku, plod je
-- asi 2 study vysoky. zamceny = sedy.
function Vyloha.plod(id: string, zamceny: boolean?): Model
	local model = Instance.new("Model")
	model.Name = "Crop"
	local plodina = Plodiny.najit(id)
	local barva = if plodina then plodina.barva else rgb(200, 60, 110)
	local function kostka(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3)
		local p = Studs.dil(model, jmeno, CFrame.new(x, y + sy / 2, z), Vector3.new(sx, sy, sz), if zamceny then sedy(c) else c)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
	end
	local list, stopka = rgb(76, 160, 70), rgb(92, 120, 50)
	if id == "meloun" then
		kostka("Fruit", 0, 0, 0, 2.4, 1.6, 1.8, barva)
		kostka("Stripe", -0.6, 0, 0, 0.4, 1.66, 1.86, rgb(44, 128, 64))
		kostka("Stripe", 0.6, 0, 0, 0.4, 1.66, 1.86, rgb(44, 128, 64))
		kostka("Stalk", 0, 1.66, 0, 0.3, 0.3, 0.3, stopka)
	elseif id == "dyne" then
		local tmava = barva:Lerp(rgb(120, 60, 20), 0.3)
		kostka("Fruit", 0, 0, 0, 2, 1.7, 2, barva)
		kostka("Rib", 0, 0.1, 0, 0.5, 1.5, 2.08, tmava)
		kostka("Rib", 0, 0.14, 0, 2.08, 1.42, 0.5, tmava)
		kostka("Stalk", 0, 1.7, 0, 0.5, 0.6, 0.5, stopka)
	else
		kostka("Berry", -0.52, 0, 0.1, 1, 1, 1, barva)
		kostka("Berry", 0.52, 0, -0.14, 1, 1, 1, barva:Lerp(Color3.new(1, 1, 1), 0.14))
		kostka("Berry", 0, 0.92, 0, 1, 1, 1, barva)
		kostka("Leaf", 0.12, 1.92, 0, 0.9, 0.2, 0.6, list)
		kostka("Stem", 0, 1.92, 0, 0.24, 0.5, 0.24, stopka)
	end
	model.WorldPivot = CFrame.new()
	return model
end

-- Scena skleniku do ramecku: vzadu domek farmy teto urovne se zahonem, vpredu pult a na nem plodiny.
-- Co uroven farmy neumi, je sede. Vraci ViewportFrame, ktery vyplni cely `rodic`.
-- Pri dalsim volani se stejnym rodicem se scena postavi znovu jen pri zmene urovne.
function Vyloha.sklenik(rodic: GuiObject, uroven: number): ViewportFrame
	local stary = rodic:FindFirstChild("Greenhouse")
	if stary and stary:IsA("ViewportFrame") then
		if stary:GetAttribute("Uroven") == uroven then
			return stary
		end
		stary:Destroy()
	end
	local okno = Instance.new("ViewportFrame")
	okno.Name = "Greenhouse"
	okno:SetAttribute("Uroven", uroven)
	okno.Size = UDim2.fromScale(1, 1)
	okno.BackgroundColor3 = rgb(150, 214, 236)
	okno.BorderSizePixel = 0
	okno.Ambient = rgb(170, 176, 186)
	okno.LightColor = rgb(255, 248, 232)
	okno.LightDirection = Vector3.new(0.4, -1, 0.7)
	okno.ZIndex = rodic.ZIndex
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, 12)
	roh.Parent = okno

	local svet = Instance.new("Model")
	svet.Name = "Scene"
	local function kvadr(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3)
		Studs.dil(svet, jmeno, CFrame.new(x, y, z), Vector3.new(sx, sy, sz), barva)
	end
	kvadr("Grass", 0, -0.5, 6, 60, 1, 40, rgb(118, 196, 104))
	-- Farma: deska zahonu, radky a domek stoji 10 studu za pultem
	local farma = CFrame.new(0, 0, 10)
	kvadr("Bed", 0, Uroda.VRCH_ZAHONU / 2, 10, 7.8, Uroda.VRCH_ZAHONU, 7.8, rgb(92, 62, 42))
	Uroda.radky(svet, farma)
	Uroda.domek(svet, farma, uroven)
	-- Sklenik: zebra a sloupky po stranach, vpredu dreveny pult
	local ram, sklo = rgb(240, 244, 236), rgb(196, 236, 246)
	for _, x in { -9.8, 9.8 } do
		kvadr("Frame", x, 4, 12, 0.6, 8, 0.6, ram)
		kvadr("Frame", x, 4, 2, 0.6, 8, 0.6, ram)
		kvadr("Glass", x, 4, 7, 0.2, 7.4, 9.4, sklo)
	end
	kvadr("Frame", 0, 8.2, 12, 23.6, 0.6, 0.6, ram)
	kvadr("Counter", 0, 0.5, 0, 17, 1, 2.6, rgb(176, 122, 70))
	kvadr("CounterTop", 0, 1.1, 0, 17.6, 0.2, 3, rgb(214, 170, 110))
	for i, plodina in Plodiny.SEZNAM do
		local plod = Vyloha.plod(plodina.id, not Plodiny.odemcena(plodina, uroven))
		plod:ScaleTo(1.25)
		-- Kamera se diva ve smeru +Z, takze +X je na obrazku vlevo: prvni plodina stoji nad prvni kartou
		plod:PivotTo(CFrame.new(((#Plodiny.SEZNAM + 1) / 2 - i) * 5.6, 1.2, 0) * CFrame.Angles(0, math.rad(198), 0))
		plod.Parent = svet
	end
	svet.Parent = okno

	local kamera = Instance.new("Camera")
	kamera.FieldOfView = 27
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 5.4, -12.6), Vector3.new(0, 2.5, 0.6))
	kamera.Parent = okno
	okno.CurrentCamera = kamera
	okno.Parent = rodic
	return okno
end

---------------------------------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------------------------------

local function napis(rodic: Instance, velikost: number): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.TextSize = velikost
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = ""
	t.Parent = rodic
	return t
end

local function zaoblit(prvek: GuiObject, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = prvek
end

local function casem(sekund: number): string
	local s = math.max(0, math.ceil(sekund))
	return string.format("%d:%02d", s // 60, s % 60)
end

function Vyloha.jeOtevrena(): boolean
	return otevrena ~= nil
end

function Vyloha.zavrit()
	otevrena = nil
	cekam = 0
	if gui then
		gui.Enabled = false
	end
end

-- Kde farma stoji (stred zahonu), kvuli zavreni pri odchodu
local function mistoFarmy(cislo: number): Vector3?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local farma = obsah and obsah:FindFirstChild("Farma")
	local zahon = farma and farma:FindFirstChild("Zahon_" .. cislo)
	return if zahon and zahon:IsA("BasePart") then zahon.Position else nil
end

local function postavit(): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = "Vyloha"
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = 4
	g.Enabled = false

	-- Klepnuti vedle panelu ho zavre
	local pozadi = Instance.new("TextButton")
	pozadi.Name = "Backdrop"
	pozadi.Size = UDim2.fromScale(1, 1)
	pozadi.BackgroundTransparency = 1
	pozadi.Text = ""
	pozadi.AutoButtonColor = false
	pozadi.Parent = g
	pozadi.Activated:Connect(Vyloha.zavrit)

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromOffset(560, 338)
	panel.BackgroundColor3 = TMAVA
	panel.Active = true -- klepnuti do panelu neprojde na pozadi
	panel.Parent = g
	zaoblit(panel, 18)
	local lem = Instance.new("UIStroke")
	lem.Color = KREM
	lem.Thickness = 2
	lem.Parent = panel
	local meritko = Instance.new("UIScale")
	meritko.Parent = panel
	-- Panel lezi mezi horni radou pocitadel a dlazdicemi dole (jako okna Hud), nic z nej pod nimi neskonci.
	-- Radu s napovedou po dobu vylohy prekryje stejne jako okno.
	local nahore: GuiObject? = nil
	local dole: GuiObject? = nil
	local function prizpusobit()
		local v = g.AbsoluteSize
		local hud = g.Parent and g.Parent:FindFirstChild("Hud")
		if hud and (not nahore or not nahore:IsDescendantOf(hud)) then
			local a, b = hud:FindFirstChild("Zlato", true), hud:FindFirstChild("Menu", true)
			nahore = if a and a:IsA("GuiObject") then a else nil
			dole = if b and b:IsA("GuiObject") then b else nil
		end
		local od, po = 0, v.Y
		if nahore and nahore.AbsoluteSize.Y > 0 then
			od = nahore.AbsolutePosition.Y - g.AbsolutePosition.Y + nahore.AbsoluteSize.Y + 5
		end
		if dole and dole.Visible and dole.AbsoluteSize.Y > 0 then
			po = dole.AbsolutePosition.Y - g.AbsolutePosition.Y - 5
		end
		if po - od < 120 then
			od, po = 0, v.Y
		end
		-- Nejvys meritko Hud, na vysku se musi vejit do pasu mezi pocitadly a dlazdicemi
		meritko.Scale = math.clamp(math.min(v.X / 790, v.Y / 500, (po - od) / 342), 0.25, 1)
		panel.Position = UDim2.new(0.5, 0, 0, (od + po) / 2)
	end
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit)
	g:GetPropertyChangedSignal("Enabled"):Connect(prizpusobit)

	local scena = Instance.new("Frame")
	scena.Name = "Scene"
	scena.Position = UDim2.fromOffset(8, 8)
	scena.Size = UDim2.new(1, -16, 0, 190)
	scena.BackgroundTransparency = 1
	scena.Parent = panel

	local nadpis = napis(panel, 22)
	nadpis.Name = "Title"
	nadpis.Position = UDim2.fromOffset(16, 14)
	nadpis.Size = UDim2.fromOffset(250, 32)
	nadpis.BackgroundTransparency = 0.15
	nadpis.BackgroundColor3 = TMAVA
	nadpis.ZIndex = 3
	zaoblit(nadpis, 10)

	local krizek = Instance.new("TextButton")
	krizek.Name = "Close"
	krizek.AnchorPoint = Vector2.new(1, 0)
	krizek.Position = UDim2.new(1, -12, 0, 12)
	krizek.Size = UDim2.fromOffset(68, 68) -- na iPhonu 16 (meritko 0,666) 45 px pro prst
	krizek.BackgroundColor3 = rgb(214, 70, 76)
	krizek.FontFace = FONT
	krizek.TextSize = 28
	krizek.TextColor3 = Color3.new(1, 1, 1)
	krizek.Text = "X"
	krizek.ZIndex = 3
	krizek.Parent = panel
	zaoblit(krizek, 12)
	krizek.Activated:Connect(Vyloha.zavrit)

	-- Karty plodin pod scenou, kazda pod svym plodem na pultu
	local karty = Instance.new("Frame")
	karty.Name = "Crops"
	karty.Position = UDim2.fromOffset(8, 206)
	karty.Size = UDim2.new(1, -16, 0, 124)
	karty.BackgroundTransparency = 1
	karty.Parent = panel
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.SortOrder = Enum.SortOrder.LayoutOrder
	rada.Padding = UDim.new(0, 8)
	rada.Parent = karty

	type Karta = { tlacitko: TextButton, jmeno: TextLabel, cena: TextLabel, zisk: TextLabel, akce: TextLabel, ikona: Frame }
	local seznam: { [string]: Karta } = {}
	for i, plodina in Plodiny.SEZNAM do
		local t = Instance.new("TextButton")
		t.Name = plodina.id
		t.LayoutOrder = i
		t.Size = UDim2.new(1 / #Plodiny.SEZNAM, -6, 1, 0)
		t.BackgroundColor3 = KARTA
		t.Text = ""
		t.AutoButtonColor = true
		t.Parent = karty
		zaoblit(t, 14)
		local jmeno = napis(t, 22)
		jmeno.Position = UDim2.fromOffset(0, 4)
		jmeno.Size = UDim2.new(1, 0, 0, 26)
		jmeno.Text = plodina.jmeno
		local ikona = Obrazky.ikona(t, "Zlato", UDim2.fromOffset(26, 46), 24)
		local cena = napis(t, 18)
		cena.Position = UDim2.fromOffset(42, 34)
		cena.Size = UDim2.new(1, -48, 0, 24)
		cena.TextXAlignment = Enum.TextXAlignment.Left
		local zisk = napis(t, 18)
		zisk.Position = UDim2.fromOffset(0, 58)
		zisk.Size = UDim2.new(1, 0, 0, 22)
		zisk.TextColor3 = rgb(255, 170, 190)
		local akce = napis(t, 20)
		akce.AnchorPoint = Vector2.new(0.5, 1)
		akce.Position = UDim2.new(0.5, 0, 1, -8)
		akce.Size = UDim2.new(1, -16, 0, 30)
		akce.BackgroundTransparency = 0
		akce.BackgroundColor3 = ZELENA
		zaoblit(akce, 10)
		seznam[plodina.id] = { tlacitko = t, jmeno = jmeno, cena = cena, zisk = zisk, akce = akce, ikona = ikona }
		t.Activated:Connect(function()
			local cislo = otevrena
			if cislo and t:GetAttribute("Jde") == true then
				cekam = os.clock()
				Sit.zprava("Zasadit"):FireServer(cislo, plodina.id)
			end
		end)
	end

	-- Stav farmy, na ktere uz neco roste nebo je zrale
	local roste = Instance.new("Frame")
	roste.Name = "Growing"
	roste.Position = karty.Position
	roste.Size = karty.Size
	roste.BackgroundColor3 = KARTA
	roste.Visible = false
	roste.Parent = panel
	zaoblit(roste, 14)
	local obrazek = Obrazky.ikona(roste, "bobule", UDim2.fromOffset(62, 62), 84)
	local popis = napis(roste, 24)
	popis.Position = UDim2.fromOffset(120, 3)
	popis.Size = UDim2.new(1, -132, 0, 28)
	popis.TextXAlignment = Enum.TextXAlignment.Left
	local pruh = Instance.new("Frame")
	pruh.Name = "Progress"
	pruh.Position = UDim2.fromOffset(120, 34)
	pruh.Size = UDim2.new(1, -136, 0, 12)
	pruh.BackgroundColor3 = TMAVA
	pruh.Parent = roste
	zaoblit(pruh, 9)
	local vypln = Instance.new("Frame")
	vypln.Name = "Fill"
	vypln.Size = UDim2.fromScale(0, 1)
	vypln.BackgroundColor3 = ZELENA
	vypln.Parent = pruh
	zaoblit(vypln, 9)
	local sklidit = Instance.new("TextButton")
	sklidit.Name = "Harvest"
	sklidit.Position = UDim2.fromOffset(120, 51) -- 68 px navrhu: na iPhonu 16 (meritko 0,666) 45 px pro prst
	sklidit.Size = UDim2.new(1, -136, 0, 68)
	sklidit.BackgroundColor3 = ZELENA
	sklidit.FontFace = FONT
	sklidit.TextSize = 22
	sklidit.TextColor3 = Color3.new(1, 1, 1)
	sklidit.Parent = roste
	zaoblit(sklidit, 12)
	sklidit.Activated:Connect(function()
		local cislo = otevrena
		if cislo and sklidit:GetAttribute("Jde") == true then
			Sit.zprava("Sklidit"):FireServer(cislo)
			Vyloha.zavrit()
		end
	end)

	obnovit = function()
		local s, cislo = stav, otevrena
		local kde = if s and cislo then s.zahony[cislo] else nil
		local pole = if s and cislo then s.farma[cislo] else nil
		if not s or not cislo or not kde or not pole then
			Vyloha.zavrit()
			return
		end
		local uroven = Plodiny.urovenFarmy(kde)
		Vyloha.sklenik(scena, uroven)
		nadpis.Text = Texty.vylohaNadpis(cislo, uroven)
		local plodina = Plodiny.najit(pole.plodina)
		if plodina and cekam > 0 then
			Vyloha.zavrit() -- server zasazeni potvrdil
			return
		end
		karty.Visible = plodina == nil
		roste.Visible = plodina ~= nil
		local nasobek = if hrac:GetAttribute("Pass_DVOJITE_JIDLO") == true then 2 else 1
		if plodina then
			local zbyva = pole.zbyva - (os.clock() - stavPrijat)
			Obrazky.nastav(obrazek, plodina.id)
			local zrala = zbyva <= 0
			popis.Text = if zrala then Texty.vylohaZrala(plodina.jmeno) else Texty.vylohaRoste(plodina.jmeno, casem(zbyva))
			vypln.Size = UDim2.fromScale(math.clamp(1 - zbyva / math.max(plodina.cas, 1), 0, 1), 1)
			sklidit:SetAttribute("Jde", zrala)
			sklidit.Text = if zrala then Texty.vylohaSklidit(plodina.jidlo * nasobek) else Texty.VYLOHA_CEKA
			sklidit.BackgroundColor3 = if zrala then ZELENA else VYPNUTA
			sklidit.AutoButtonColor = zrala
			return
		end
		local zlato = hrac:GetAttribute("Zlato")
		local mam = if typeof(zlato) == "number" then zlato else 0
		for _, p in Plodiny.SEZNAM do
			local k = seznam[p.id]
			local odemcena = Plodiny.odemcena(p, uroven)
			local staci = mam >= p.cena
			k.tlacitko:SetAttribute("Jde", odemcena and staci)
			k.tlacitko.AutoButtonColor = odemcena and staci
			k.tlacitko.BackgroundColor3 = if odemcena then KARTA else rgb(58, 62, 72)
			k.jmeno.TextColor3 = if odemcena then Color3.new(1, 1, 1) else rgb(170, 176, 188)
			Obrazky.nastav(k.ikona, if odemcena then "Zlato" else "Zamek")
			k.cena.Text = if odemcena then Texty.vylohaCena(p.cena, p.cas) else Texty.vylohaZamek(p.uroven)
			k.cena.TextColor3 = if odemcena and not staci then rgb(255, 120, 120) else Color3.new(1, 1, 1)
			k.zisk.Text = Texty.vylohaJidlo(p.jidlo * nasobek)
			k.zisk.TextTransparency = if odemcena then 0 else 0.5
			k.akce.Text = if not odemcena then Texty.VYLOHA_ZAMCENO elseif staci then Texty.ZASADIT else Texty.VYLOHA_MALO
			k.akce.BackgroundColor3 = if odemcena and staci then ZELENA else VYPNUTA
		end
	end

	prizpusobit()
	g.Parent = hrac:WaitForChild("PlayerGui")
	return g
end

-- Otevre vylohu farmy s poradim `cislo` (vlastni farma hrace)
function Vyloha.otevrit(cislo: number)
	local s = stav
	if not s or not s.zahony[cislo] or not s.farma[cislo] then
		return
	end
	local g = gui or postavit()
	gui = g
	otevrena = cislo
	cekam = 0
	g.Enabled = true
	if obnovit then
		obnovit()
	end
end

function Vyloha.start()
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		stavPrijat = os.clock()
		if otevrena and obnovit then
			obnovit()
		end
	end)
	local odMinule = 0
	RunService.Heartbeat:Connect(function(dt: number)
		local cislo = otevrena
		if not cislo then
			return
		end
		odMinule += dt
		if odMinule < 0.2 then
			return
		end
		odMinule = 0
		-- Zavre se pri odchodu od farmy, pri stavbe (Hud je vypnuty), pri otevreni okna i pri scene
		local playerGui = hrac:FindFirstChild("PlayerGui")
		local hud = playerGui and playerGui:FindFirstChild("Hud")
		if hud and (not oknoHud or not oknoHud:IsDescendantOf(hud)) then
			oknoHud = hud:FindFirstChild("Okno", true)
		end
		local okno = oknoHud
		local kamera = workspace.CurrentCamera
		local postava = hrac.Character
		local misto = mistoFarmy(cislo)
		local daleko = misto ~= nil and postava ~= nil and (postava:GetPivot().Position - misto).Magnitude > DOSAH
		if daleko
			or (hud and hud:IsA("ScreenGui") and not hud.Enabled)
			or (okno and okno:IsA("GuiObject") and okno.Visible)
			or (kamera and kamera.CameraType ~= Enum.CameraType.Custom)
		then
			Vyloha.zavrit()
		elseif obnovit then
			obnovit()
		end
	end)
end

return Vyloha
