--!strict
-- Mala oslava nove veci na obrazovce (24. 12.). Kdyz client/Odemceni pusti dalsi tlacitko, vyleti z nej konfety
-- a vedle vyskoci karticka, ktera jednou vetou rekne, k cemu je. Sama zmizi, klepnuti ji zavre hned.
-- Ukazuje vzdy na skutecne tlacitko: kdyz ho okno, film nebo stavba schova, karticka pocka s nim.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Odemceni = require(script.Parent.Parent.Odemceni)
local Okna = require(script.Parent.Parent.Okna)
local Styl = require(script.Parent.Parent.Styl)
local Zvuky = require(script.Parent.Zvuky)

local Odemykani = {}

local W, H = 284, 62
local TRVA = 5.2 -- sekund na ocich
local NEJDELE = 30 -- na schovane tlacitko se dele neceka
local KONFETY = { Styl.ZLATA, Styl.TYRKYS, Color3.fromHex("FF7AA8"), Color3.fromHex("8BF08B"), Styl.KREM }

-- Kde tlacitko je: vrstva, (ramecek,) jmeno. Ostatni jsou dlazdice dolni listy.
local VPRAVO: { [string]: { string } } = {
	Ukoly = { "DailyButton", "Tasks" },
	Novinky = { "WhatsNewButton", "News" },
	Pozdravy = { "GreetingButton", "Greet" },
	Pristav = { "Hud", "Cesta" },
}

type Novinka = { jmeno: string, cil: GuiObject?, ram: TextButton, mera: UIScale, zbyva: number, konec: number, ukazana: boolean, vpravo: boolean }

local hrac = Players.LocalPlayer
local fronta: { string } = {}
local ted: Novinka? = nil

local function najit(jmeno: string): GuiObject?
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local kde = VPRAVO[jmeno]
	local rodic = plocha and plocha:FindFirstChild(if kde then kde[1] else "Hud")
	if rodic and not kde then
		rodic = rodic:FindFirstChild("Menu", true)
	end
	local prvek = rodic and rodic:FindFirstChild(if kde then kde[2] else jmeno, true)
	return if prvek and prvek:IsA("GuiObject") then prvek else nil
end

local function videt(prvek: Instance): boolean
	local p: Instance? = prvek
	while p do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		elseif p:IsA("ScreenGui") then
			return p.Enabled
		end
		p = p.Parent
	end
	return false
end

local function karticka(gui: ScreenGui, jmeno: string, vpravo: boolean): (TextButton, UIScale)
	local popis = Texty.ODEMCENO[jmeno]
	local t = Instance.new("TextButton")
	t.Name = "Unlocked"
	t.AnchorPoint = if vpravo then Vector2.new(1, 0.5) else Vector2.new(0.5, 1)
	t.Size = UDim2.fromOffset(W, H)
	t.BackgroundColor3 = Styl.PANEL
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Visible = false
	Styl.zaoblit(t, 14)
	Styl.okraj(t, H, 4)
	Styl.obtah(t, Styl.ZLATA, 3)
	-- Spicka k tlacitku
	local spicka = Styl.ram(t, "Pointer", 0, 0, 16, 16, Styl.ZLATA)
	spicka.AnchorPoint = Vector2.new(0.5, 0.5)
	spicka.Position = if vpravo then UDim2.new(1, 4, 0.5, 0) else UDim2.new(0.5, 0, 1, 4)
	spicka.Rotation = 45
	spicka.ZIndex = 0
	local kostka = Styl.ram(t, "Tile", 9, 9, 42, 42, Styl.KARTA, 11)
	Styl.obtah(kostka, Styl.INK, 2)
	Obrazky.ikona(kostka, popis.obrazek, UDim2.fromScale(0.5, 0.5), 34)
	Styl.text(t, "Title", 60, 6, W - 70, 26, 21, Styl.ZLATA, Enum.TextXAlignment.Left).Text = popis.nazev
	Styl.text(t, "Detail", 60, 32, W - 70, 22, 17, Styl.KREM, Enum.TextXAlignment.Left).Text = popis.popis
	local cedulka = Styl.ram(t, "New", 10, -10, 46, 20, Styl.CERVENA, 9)
	cedulka.ZIndex = 3
	cedulka.Rotation = -6
	Styl.obtah(cedulka, Styl.INK, 2)
	local nove = Styl.text(cedulka, "Text", 2, 0, 42, 19, 15)
	nove.Text = Texty.ODEMCENO_NOVE
	nove.ZIndex = 4
	local mera = Instance.new("UIScale")
	mera.Name = "Pop"
	mera.Parent = t
	t.Parent = gui
	return t, mera
end

local function vystrelit(gui: ScreenGui, stred: Vector2, m: number)
	for i = 1, 14 do
		local k = Styl.ram(gui, "Confetti", 0, 0, 10 * m, 10 * m, KONFETY[(i - 1) % #KONFETY + 1], 2)
		k.AnchorPoint = Vector2.new(0.5, 0.5)
		k.Position = UDim2.fromOffset(stred.X, stred.Y)
		local uhel = i / 14 * 2 * math.pi
		local kam = stred + Vector2.new(math.cos(uhel), math.sin(uhel)) * (62 + i % 3 * 18) * m
		TweenService:Create(k, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(kam.X, kam.Y), Rotation = 200 }):Play()
		TweenService:Create(k, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.45), { Position = UDim2.fromOffset(kam.X, kam.Y + 30 * m), BackgroundTransparency = 1 }):Play()
		task.delay(0.9, k.Destroy, k)
	end
end

function Odemykani.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "UnlockCard"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3 -- nad HUD, pod okny
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = hrac:WaitForChild("PlayerGui")

	Odemceni.poZmene(function(jmeno: string, slavit: boolean)
		if slavit and Texty.ODEMCENO[jmeno] then
			table.insert(fronta, jmeno)
		end
	end)

	local function zavrit(n: Novinka)
		if ted == n then
			ted = nil
		end
		n.ram.Active = false
		TweenService:Create(n.mera, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
		task.delay(0.2, n.ram.Destroy, n.ram)
	end

	RunService.RenderStepped:Connect(function(dt: number)
		local n = ted
		if not n then
			local jmeno = table.remove(fronta, 1)
			if not jmeno then
				return
			end
			local vpravo = VPRAVO[jmeno] ~= nil
			local ram, mera = karticka(gui, jmeno, vpravo)
			local nova: Novinka = { jmeno = jmeno, cil = nil, ram = ram, mera = mera, zbyva = TRVA, konec = os.clock() + NEJDELE, ukazana = false, vpravo = vpravo }
			ram.Activated:Connect(function()
				zavrit(nova)
			end)
			ted = nova
			return
		end
		local cil = n.cil or najit(n.jmeno)
		n.cil = cil
		local jde = cil ~= nil and cil.AbsoluteSize.X > 1 and videt(cil) and not Okna.jeOtevrene()
		n.ram.Visible = jde
		if not jde or not cil then
			if os.clock() > n.konec then
				zavrit(n)
			end
			return
		end
		local v = gui.AbsoluteSize
		local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.68, 1) -- pismo zustane citelne i na telefonu
		local roh = cil.AbsolutePosition - gui.AbsolutePosition
		local stred = roh + cil.AbsoluteSize / 2
		if n.vpravo then
			n.ram.Position = UDim2.fromOffset(roh.X - 16 * m, math.max(stred.Y, (H / 2 + 14) * m))
		else
			-- Nad dlazdici se houpe sipka rady, karticka stoji nad ni a nevyjede z obrazovky
			local pul = W / 2 * m + 8
			n.ram.Position = UDim2.fromOffset(math.clamp(stred.X, pul, math.max(pul, v.X - pul)), roh.Y - 48 * m)
		end
		if not n.ukazana then
			n.ukazana = true
			n.mera.Scale = 0
			TweenService:Create(n.mera, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.15), { Scale = m }):Play()
			vystrelit(gui, stred, m)
			Zvuky.hrat("level", 1.15)
		end
		n.zbyva -= dt
		if n.zbyva <= 0 then
			zavrit(n)
		end
	end)
end

return Odemykani
