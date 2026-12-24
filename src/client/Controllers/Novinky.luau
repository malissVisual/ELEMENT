--!strict
-- Okno What's new s update logem (shared/Novinky). Otevre se samo jednou po updatu, jinak tlacitkem
-- s knihou vpravo pod dennimi ukoly.
local Players = game:GetService("Players")

local Klient = script.Parent.Parent
local Obrazky = require(Klient.Obrazky)
local Okna = require(Klient.Okna)
local Styl = require(Klient.Styl)
local Seznam = require(game:GetService("ReplicatedStorage").Shared.Novinky)
local Sit = require(game:GetService("ReplicatedStorage").Shared.Sit)
local Texty = require(game:GetService("ReplicatedStorage").Shared.Texty)

local Novinky = {}

local BARVA = Color3.fromHex("E0703A")
local SIRKA_KARTY, VYSKA_KARTY, MEZERA = 354, 74, 8

function Novinky.start()
	local okno = Okna.nove("Novinky", "WhatsNew", "Kniha", Texty.NOVINKY_TITUL, BARVA, 230)
	local posuv = Instance.new("ScrollingFrame")
	posuv.Name = "List"
	posuv.Position = UDim2.fromOffset(16, 58)
	posuv.Size = UDim2.fromOffset(732, 328)
	posuv.BackgroundTransparency = 1
	posuv.BorderSizePixel = 0
	posuv.ScrollBarThickness = 6
	posuv.ScrollBarImageColor3 = Styl.TLUMENA
	posuv.Parent = okno.panel

	local y = 0
	for _, vydani in Seznam do
		local hlava = Styl.ram(posuv, "Version", 0, y, 716, 36)
		Styl.text(hlava, "Name", 6, 0, 500, 36, 22, Styl.ZLATA, Enum.TextXAlignment.Left).Text = vydani.nazev
		Styl.text(hlava, "Number", 510, 0, 200, 36, 16, Styl.TLUMENA, Enum.TextXAlignment.Right).Text = `{vydani.verze}  {vydani.den}`
		y += 40
		for i, zmena in vydani.zmeny do
			local sloupec = (i - 1) % 2
			local karta = Styl.ram(posuv, "Change", 2 + sloupec * (SIRKA_KARTY + MEZERA), y, SIRKA_KARTY, VYSKA_KARTY, Styl.KARTA, 12)
			Styl.okraj(karta, VYSKA_KARTY, 4)
			Obrazky.ikona(karta, zmena.ikona, UDim2.fromOffset(36, 35), 44)
			Styl.text(karta, "Title", 70, 6, 276, 24, 18, Styl.KREM, Enum.TextXAlignment.Left).Text = zmena.nazev
			local popis = Styl.text(karta, "Text", 70, 29, 276, 38, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
			popis.TextWrapped = true
			popis.TextYAlignment = Enum.TextYAlignment.Top
			popis.Text = zmena.popis
			if sloupec == 1 or i == #vydani.zmeny then
				y += VYSKA_KARTY + MEZERA
			end
		end
		y += 10
	end
	posuv.CanvasSize = UDim2.fromOffset(0, y)

	-- Tlacitko pod dennimi ukoly
	local gui = Instance.new("ScreenGui")
	gui.Name = "WhatsNewButton"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local tl = Styl.tlacitko(gui, "News", 0, 0, 58, 58, BARVA, 18, "Kniha", 38)
	tl.t.AnchorPoint = Vector2.new(1, 0)
	tl.t.Visible = false
	local mera = Instance.new("UIScale")
	mera.Parent = tl.t
	tl.t.Activated:Connect(function()
		Okna.otevrit("Novinky")
	end)

	local zprava = Sit.zprava("Novinky")
	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			zprava:FireServer("videl")
		end
	end)
	local nove, ptalSe = false, false
	zprava.OnClientEvent:Connect(function(ma: boolean)
		nove = ma
	end)
	Sit.zprava("Stav").OnClientEvent:Connect(function()
		if not ptalSe then
			ptalSe = true
			zprava:FireServer("mam")
		end
	end)

	while true do
		local v = gui.AbsoluteSize
		local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
		mera.Scale = math.max(m, 0.77)
		tl.t.Position = UDim2.new(1, -16 * m, 0, 74 * m + 66 * mera.Scale)
		local volno = Okna.volno()
		tl.t.Visible = volno
		if nove and volno then
			nove = false
			Okna.otevrit("Novinky")
		end
		task.wait(0.25)
	end
end

return Novinky
