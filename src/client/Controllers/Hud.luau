--!strict
-- HUD (dny 3 a 4): zlato v rohu obrazovky a menu se tremi tlacitky.
-- Tlacitka zatim jen otevrou prazdne okno, obsah pribude v dalsich dnech.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Texty = require(ReplicatedStorage.Shared.Texty)

local Hud = {}

local hrac = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local TMAVA = Color3.fromRGB(30, 34, 46)

local function zaoblit(prvek: GuiObject, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = prvek
end

local function obrys(prvek: Instance, tloustka: number)
	local cara = Instance.new("UIStroke")
	cara.Color = TMAVA
	cara.Thickness = tloustka
	cara.Parent = prvek
end

-- 1234567 -> "1,234,567"
local function sCarkami(cislo: number): string
	local text = tostring(math.floor(cislo))
	while true do
		local novy, pocet = text:gsub("^(%d+)(%d%d%d)", "%1,%2")
		text = novy
		if pocet == 0 then
			return text
		end
	end
end

local function postavitZlato(gui: ScreenGui)
	local ramecek = Instance.new("Frame")
	ramecek.Name = "Zlato"
	ramecek.AnchorPoint = Vector2.new(0, 0)
	ramecek.Position = UDim2.new(0, 16, 0, 16)
	ramecek.Size = UDim2.fromOffset(200, 48)
	ramecek.BackgroundColor3 = TMAVA
	ramecek.BackgroundTransparency = 0.2
	ramecek.Parent = gui
	zaoblit(ramecek, 24)

	local mince = Instance.new("Frame")
	mince.Name = "Mince"
	mince.Position = UDim2.fromOffset(6, 6)
	mince.Size = UDim2.fromOffset(36, 36)
	mince.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
	mince.Parent = ramecek
	zaoblit(mince, 18)
	obrys(mince, 2)

	local cislo = Instance.new("TextLabel")
	cislo.Name = "Cislo"
	cislo.Position = UDim2.fromOffset(50, 0)
	cislo.Size = UDim2.new(1, -62, 1, 0)
	cislo.BackgroundTransparency = 1
	cislo.FontFace = FONT
	cislo.TextSize = 26
	cislo.TextColor3 = Color3.new(1, 1, 1)
	cislo.TextXAlignment = Enum.TextXAlignment.Left
	cislo.Text = "..."
	cislo.Parent = ramecek

	local function obnovit()
		local zlato = hrac:GetAttribute("Zlato")
		if typeof(zlato) == "number" then
			cislo.Text = sCarkami(zlato)
		end
	end
	hrac:GetAttributeChangedSignal("Zlato"):Connect(obnovit)
	obnovit()
end

local function postavitMenu(gui: ScreenGui)
	-- Okno, ktere tlacitka otevrou
	local okno = Instance.new("Frame")
	okno.Name = "Okno"
	okno.AnchorPoint = Vector2.new(0.5, 0.5)
	okno.Position = UDim2.fromScale(0.5, 0.45)
	okno.Size = UDim2.fromScale(0.6, 0.6)
	okno.BackgroundColor3 = TMAVA
	okno.Visible = false
	okno.Parent = gui
	zaoblit(okno, 20)
	local omezeni = Instance.new("UISizeConstraint")
	omezeni.MaxSize = Vector2.new(720, 480)
	omezeni.Parent = okno

	local nadpis = Instance.new("TextLabel")
	nadpis.Name = "Nadpis"
	nadpis.Position = UDim2.fromOffset(24, 12)
	nadpis.Size = UDim2.new(1, -96, 0, 44)
	nadpis.BackgroundTransparency = 1
	nadpis.FontFace = FONT
	nadpis.TextSize = 32
	nadpis.TextColor3 = Color3.new(1, 1, 1)
	nadpis.TextXAlignment = Enum.TextXAlignment.Left
	nadpis.Parent = okno

	local obsah = Instance.new("TextLabel")
	obsah.Name = "Obsah"
	obsah.Position = UDim2.fromOffset(24, 68)
	obsah.Size = UDim2.new(1, -48, 1, -92)
	obsah.BackgroundColor3 = Color3.fromRGB(44, 50, 66)
	obsah.FontFace = FONT
	obsah.TextSize = 28
	obsah.TextColor3 = Color3.fromRGB(170, 178, 200)
	obsah.Text = Texty.BRZY
	obsah.Parent = okno
	zaoblit(obsah, 14)

	local zavrit = Instance.new("TextButton")
	zavrit.Name = "Zavrit"
	zavrit.AnchorPoint = Vector2.new(1, 0)
	zavrit.Position = UDim2.new(1, -12, 0, 12)
	zavrit.Size = UDim2.fromOffset(44, 44)
	zavrit.BackgroundColor3 = Color3.fromRGB(230, 80, 80)
	zavrit.FontFace = FONT
	zavrit.TextSize = 26
	zavrit.TextColor3 = Color3.new(1, 1, 1)
	zavrit.Text = Texty.ZAVRIT
	zavrit.Parent = okno
	zaoblit(zavrit, 12)

	local otevrene: string? = nil
	local function prepnout(jmeno: string?)
		if jmeno == nil or jmeno == otevrene then
			otevrene = nil
			okno.Visible = false
			return
		end
		otevrene = jmeno
		nadpis.Text = jmeno
		okno.Visible = true
		okno.Size = UDim2.fromScale(0.54, 0.54)
		TweenService:Create(okno, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(0.6, 0.6),
		}):Play()
	end
	zavrit.Activated:Connect(function()
		prepnout(nil)
	end)

	-- Lista s tlacitky dole uprostred
	local lista = Instance.new("Frame")
	lista.Name = "Menu"
	lista.AnchorPoint = Vector2.new(0.5, 1)
	lista.Position = UDim2.new(0.5, 0, 1, -16)
	lista.Size = UDim2.fromOffset(3 * 150 + 2 * 12, 60)
	lista.BackgroundTransparency = 1
	lista.Parent = gui
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.Padding = UDim.new(0, 12)
	rada.Parent = lista

	local tlacitka = {
		{ jmeno = "Obchod", text = Texty.OBCHOD, barva = Color3.fromRGB(80, 190, 110) },
		{ jmeno = "Sbirka", text = Texty.SBIRKA, barva = Color3.fromRGB(80, 150, 235) },
		{ jmeno = "Souboj", text = Texty.SOUBOJ, barva = Color3.fromRGB(235, 100, 90) },
	}
	for poradi, popis in tlacitka do
		local tlacitko = Instance.new("TextButton")
		tlacitko.Name = popis.jmeno
		tlacitko.LayoutOrder = poradi
		tlacitko.Size = UDim2.fromOffset(150, 60)
		tlacitko.BackgroundColor3 = popis.barva
		tlacitko.FontFace = FONT
		tlacitko.TextSize = 26
		tlacitko.TextColor3 = Color3.new(1, 1, 1)
		tlacitko.Text = popis.text
		tlacitko.Parent = lista
		zaoblit(tlacitko, 16)
		obrys(tlacitko, 3)
		tlacitko.Activated:Connect(function()
			prepnout(popis.text)
		end)
	end
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.Parent = hrac:WaitForChild("PlayerGui")

	postavitZlato(gui)
	postavitMenu(gui)
end

return Hud
