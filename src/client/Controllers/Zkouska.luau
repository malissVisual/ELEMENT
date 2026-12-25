--!strict
-- Zkusebni nabidka prototypu (jen ve Studiu): tlacitko TEST vlevo uprostred, otevre se i klavesou T.
-- Server prikazy mimo Studio neposloucha (Systems/Zkouska).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Sit = require(game:GetService("ReplicatedStorage").Shared.Sit)
local Okna = require(script.Parent.Parent.Okna)
local Styl = require(script.Parent.Parent.Styl)

local Zkouska = {}

local PRIKAZY: { { text: string, co: string, hodnota: string?, barva: Color3 } } = {
	{ text = "+10k gold, food, gems", co = "bohatstvi", barva = Styl.ZELENA },
	{ text = "Full sample island", co = "ostrov", barva = Styl.ZELENA },
	{ text = "Pirate arrives", co = "pirat", barva = Styl.CERVENA },
	{ text = "Hunt: Blackwake Run", co = "lov", hodnota = "blackwake", barva = Styl.MODRA },
	{ text = "Hunt: Jelly Lagoon", co = "lov", hodnota = "lagoon", barva = Styl.MODRA },
	{ text = "Hunt: Kraken Climb", co = "lov", hodnota = "kraken", barva = Styl.MODRA },
	{ text = "Hunt: real schedule", co = "lov", hodnota = "", barva = Styl.VYPNUTA },
	{ text = "Weather: Golden Hour", co = "pocasi", hodnota = "golden", barva = Color3.fromHex("C8963A") },
	{ text = "Weather: Growth Spurt", co = "pocasi", hodnota = "rainbow", barva = Color3.fromHex("C8963A") },
	{ text = "Weather: Shooting Stars", co = "pocasi", hodnota = "stars", barva = Color3.fromHex("C8963A") },
	{ text = "Weather: off", co = "pocasi", hodnota = "", barva = Styl.VYPNUTA },
	{ text = "Pet makes a wish", co = "prani", barva = Color3.fromHex("D9507A") },
	{ text = "Visit: guest arrives", co = "navsteva", barva = Color3.fromHex("D9507A") },
	{ text = "High five test friend", co = "pozdravy", barva = Color3.fromHex("D9507A") },
	{ text = "Decorate island", co = "ozdoby", barva = Color3.fromHex("7E5CBE") },
	{ text = "Treasure map", co = "poklad", barva = Color3.fromHex("8A5A34") },
	{ text = "Training Dojo", co = "dojo", barva = Styl.CERVENA },
	{ text = "Finish all buildings", co = "stavby", barva = Styl.ZELENA },
	{ text = "Crystal Mine", co = "dul", barva = Color3.fromHex("7E5CBE") },
	{ text = "60 crystals and cave", co = "krystaly", barva = Color3.fromHex("7E5CBE") },
	{ text = "What's new window", co = "novinky", barva = Color3.fromHex("E0703A") },
	{ text = "Finish daily tasks", co = "ukoly", barva = Color3.fromHex("B85AC0") },
	{ text = "Monster wave", co = "prisery", barva = Styl.CERVENA },
	{ text = "Mood: dawn, day, sunset, night", co = "nalada", barva = Color3.fromHex("C8963A") },
	{ text = "Dolphins and whale", co = "more", barva = Styl.MODRA },
	{ text = "Fishing: rare bite", co = "ryba", barva = Styl.MODRA },
	{ text = "Go to Blossom", co = "ostrovy", hodnota = "2", barva = Color3.fromHex("D9507A") },
	{ text = "Go to Frost", co = "ostrovy", hodnota = "3", barva = Styl.MODRA },
}

function Zkouska.start()
	if not RunService:IsStudio() then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "PrototypeTest"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local function tlacitko(rodic: Instance, text: string, barva: Color3, velikost: UDim2): TextButton
		local t = Instance.new("TextButton")
		t.Text = text
		t.Size = velikost
		t.BackgroundColor3 = barva
		t.TextColor3 = Styl.TEXT
		t.FontFace = Styl.PISMO
		t.TextSize = 15
		t.Parent = rodic
		Styl.citelny(t, 15)
		Styl.zaoblit(t, 8)
		return t
	end

	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "List"
	seznam.AnchorPoint = Vector2.new(0, 0.5)
	seznam.Position = UDim2.new(0, 58, 0.5, 0)
	seznam.Size = UDim2.new(0, 214, 0.8, 0)
	seznam.AutomaticCanvasSize = Enum.AutomaticSize.Y
	seznam.CanvasSize = UDim2.new()
	seznam.ScrollBarThickness = 4
	seznam.BackgroundColor3 = Styl.PANEL
	seznam.BackgroundTransparency = 0.1
	seznam.Visible = false
	seznam.Parent = gui
	Styl.zaoblit(seznam, 10)
	local rada = Instance.new("UIListLayout")
	rada.Padding = UDim.new(0, 5)
	rada.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rada.Parent = seznam
	local okraj = Instance.new("UIPadding")
	okraj.PaddingTop = UDim.new(0, 8)
	okraj.PaddingBottom = UDim.new(0, 8)
	okraj.Parent = seznam

	local otevrit = tlacitko(gui, "TEST", Styl.PANEL, UDim2.fromOffset(48, 32))
	otevrit.Name = "Open"
	otevrit.AnchorPoint = Vector2.new(0, 0.5)
	otevrit.Position = UDim2.new(0, 6, 0.5, 0)
	local function prepnout()
		seznam.Visible = not seznam.Visible
	end
	otevrit.Activated:Connect(prepnout)
	UserInputService.InputBegan:Connect(function(vstup: InputObject, zpracovano: boolean)
		if not zpracovano and vstup.KeyCode == Enum.KeyCode.T then
			prepnout()
		end
	end)
	-- Zkouska vzhledu: atribut hrace OtevriOkno = jmeno okna (client/Okna), prazdny text okno zavre
	Players.LocalPlayer:GetAttributeChangedSignal("OtevriOkno"):Connect(function()
		local jmeno = Players.LocalPlayer:GetAttribute("OtevriOkno")
		if typeof(jmeno) == "string" and jmeno ~= "" then
			Okna.otevrit(jmeno)
		else
			Okna.zavrit()
		end
	end)
	for _, p in PRIKAZY do
		local t = tlacitko(seznam, p.text, p.barva, UDim2.new(1, -16, 0, 32))
		t.Activated:Connect(function()
			Sit.zprava("Zkouska"):FireServer(p.co, p.hodnota)
			seznam.Visible = false
		end)
	end
end

return Zkouska
