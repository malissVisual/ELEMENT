--!strict
-- Klavesove zkratky vybranych tlacitek (autor 24. 12.). Stitek s klavesou je videt jen hraci na klavesnici,
-- na telefonu a ovladaci zmizi. Zkratky hlavni obrazovky zapina Controllers/Hud, ve stavbe je hlida Stavba.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Styl = require(script.Parent.Styl)

local Klavesy = {}

local VYSKA = 18
local stitky: { [Frame]: boolean } = {}
local vstupy: InputContext? = nil

local function naKlavesnici(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
end

-- Maly tmavy stitek s klavesou. kde = stred stitku, patri dovnitr tlacitka.
function Klavesy.stitek(rodic: GuiObject, napis: string, kde: UDim2): Frame
	local sirka = if #napis == 1 then VYSKA else 10 + #napis * 8
	local f = Styl.ram(rodic, "Key", 0, 0, sirka, VYSKA, Styl.DRAHA, 5)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = kde
	f.ZIndex = 7
	Styl.obtah(f, Styl.OKRAJ, 2)
	local t = Styl.text(f, "Text", 0, 0, sirka, VYSKA, 15, Styl.TLUMENA)
	t.Text = napis
	t.ZIndex = 8
	f.Visible = naKlavesnici()
	stitky[f] = true
	f.Destroying:Connect(function()
		stitky[f] = nil
	end)
	return f
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	for f in stitky do
		f.Visible = naKlavesnici()
	end
end)

-- Stisk klavesy (Input Action System). Pri psani do chatu nedela nic.
function Klavesy.akce(jmeno: string, klavesa: Enum.KeyCode, funkce: () -> ())
	local kam = vstupy
	if not kam then
		local novy = Instance.new("InputContext")
		novy.Name = "HudShortcuts"
		novy.Parent = ReplicatedStorage
		vstupy = novy
		kam = novy
	end
	local a = Instance.new("InputAction")
	a.Name = jmeno
	a.Type = Enum.InputActionType.Bool
	local vazba = Instance.new("InputBinding")
	vazba.KeyCode = klavesa
	vazba.Parent = a
	a.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() then
			funkce()
		end
	end)
	a.Parent = kam
end

return Klavesy
