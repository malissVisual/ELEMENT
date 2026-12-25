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

local PRIKAZY: { { text: string, co: string, hodnota: string? } } = {
	{ text = "+10k gold, food, gems", co = "bohatstvi" },
	{ text = "Full sample island", co = "ostrov" },
	{ text = "Pirate arrives", co = "pirat" },
	{ text = "Hunt: Blackwake Run", co = "lov", hodnota = "blackwake" },
	{ text = "Hunt: Jelly Lagoon", co = "lov", hodnota = "lagoon" },
	{ text = "Hunt: Kraken Climb", co = "lov", hodnota = "kraken" },
	{ text = "Hunt: real schedule", co = "lov", hodnota = "" },
	{ text = "Weather: Golden Hour", co = "pocasi", hodnota = "golden" },
	{ text = "Weather: Growth Spurt", co = "pocasi", hodnota = "rainbow" },
	{ text = "Weather: Shooting Stars", co = "pocasi", hodnota = "stars" },
	{ text = "Weather: off", co = "pocasi", hodnota = "" },
	{ text = "Pet makes a wish", co = "prani" },
	{ text = "Visit: guest arrives", co = "navsteva" },
	{ text = "High five test friend", co = "pozdravy" },
	{ text = "Decorate island", co = "ozdoby" },
	{ text = "Treasure map", co = "poklad" },
	{ text = "Training Dojo", co = "dojo" },
	{ text = "Finish all buildings", co = "stavby" },
	{ text = "Crystal Mine", co = "dul" },
	{ text = "60 crystals and cave", co = "krystaly" },
	{ text = "What's new window", co = "novinky" },
	{ text = "Finish daily tasks", co = "ukoly" },
	{ text = "Monster wave", co = "prisery" },
	{ text = "Mood: dawn, day, sunset, night", co = "nalada" },
	{ text = "Dolphins and whale", co = "more" },
	{ text = "Fishing: rare bite", co = "ryba" },
	{ text = "Dungeons: one boss next", co = "dungeony", hodnota = "boss", barva = Styl.CERVENA },
	{ text = "Dungeons: three keys", co = "dungeony", hodnota = "klice", barva = Styl.CERVENA },
	{ text = "Dungeons: King beaten", co = "dungeony", hodnota = "kral", barva = Styl.CERVENA },
	{ text = "Go to Blossom", co = "ostrovy", hodnota = "2" },
	{ text = "Go to Frost", co = "ostrovy", hodnota = "3" },
}

function Zkouska.start()
	if not RunService:IsStudio() then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "PrototypeTest"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 60
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Dva sloupce tlacitek 250 x 32
	local seznam = Styl.ram(gui, "List", 0, 0, 0, 0, nil, Styl.ROH)
	Styl.podlozka(seznam)
	seznam.AnchorPoint = Vector2.new(0, 0.5)
	seznam.Position = UDim2.new(0, 72, 0.5, 0)
	seznam.Size = UDim2.new(0, 548, 0.8, 0)
	seznam.Visible = false
	local posuv = Instance.new("ScrollingFrame")
	posuv.Name = "Scroll"
	posuv.BackgroundTransparency = 1
	posuv.BorderSizePixel = 0
	posuv.Position = UDim2.fromOffset(16, 16)
	posuv.Size = UDim2.new(1, -24, 1, -32)
	posuv.AutomaticCanvasSize = Enum.AutomaticSize.Y
	posuv.CanvasSize = UDim2.new()
	posuv.ScrollBarThickness = 4
	posuv.Parent = seznam
	local mrizka = Instance.new("UIGridLayout")
	mrizka.CellSize = UDim2.fromOffset(250, 32)
	mrizka.CellPadding = UDim2.fromOffset(8, 8)
	mrizka.SortOrder = Enum.SortOrder.LayoutOrder
	mrizka.Parent = posuv

	local otevrit = Styl.tlacitko(gui, "Open", 0, 0, 56, 32, Styl.MODRA, 16)
	otevrit.napis.Text = "TEST"
	otevrit.t.AnchorPoint = Vector2.new(0, 0.5)
	otevrit.t.Position = UDim2.new(0, 8, 0.5, 0)
	local function prepnout()
		seznam.Visible = not seznam.Visible
	end
	otevrit.t.Activated:Connect(prepnout)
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
	for i, p in PRIKAZY do
		local b = Styl.tlacitko(posuv, "Command", 0, 0, 250, 32, Styl.MODRA, 16)
		b.napis.Text = p.text
		b.t.LayoutOrder = i
		b.t.Activated:Connect(function()
			Sit.zprava("Zkouska"):FireServer(p.co, p.hodnota)
			seznam.Visible = false
		end)
	end
end

return Zkouska
