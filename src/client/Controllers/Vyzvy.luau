--!strict
-- Vyzvy k akci ("E  Build", "C  Cut") ve stylu hry misto sedeho okenka Robloxu (zadani autora 24. 12.:
-- "predelat cele UI vcetne pop-up ikonek, aby melo vlastni styl"). Je to mala tmava kostka s klavesou: visi pod
-- mistem, ke kteremu patri, takze nezakryva hrace ani bublinu s udery nad nim (Controllers/Znacky).
-- Pravidla vyzev se nemeni, jen je kresli tenhle soubor. Vyzvy, ktere uz styl Custom maji (navstevy a vlajky,
-- Controllers/Pisen), si dal kresli jejich majitel.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Obrazky = require(script.Parent.Parent.Obrazky)
local Styl = require(script.Parent.Parent.Styl)

local Vyzvy = {}

local SIRKA = 340 -- plocha, ve ktere kostka lezi uprostred (px)
local VYSKA, VYSKA_DOTYK = 42, 52
local KLAVESA = 30
local POD_VEDLEJSI = 50 -- vyzva na druhe klavese (sekani porostu) visi o radek niz

type Tabulka = { gui: BillboardGui, uklid: { RBXScriptConnection } }

local NASE = "BrickPrompt" -- mistni atribut: vyzvu kreslime my (slaba tabulka by zaznam o vyzve casem zahodila)
local videt: { [ProximityPrompt]: Tabulka } = {}

local function prevzit(d: Instance)
	if d:IsA("ProximityPrompt") and d.Style == Enum.ProximityPromptStyle.Default then
		d:SetAttribute(NASE, true)
		d.Style = Enum.ProximityPromptStyle.Custom
	end
end

local function nazevKlavesy(klavesa: Enum.KeyCode): string
	local text = UserInputService:GetStringForKeyCode(klavesa)
	return if text ~= "" then string.upper(text) else klavesa.Name
end

local function skryt(vyzva: ProximityPrompt)
	local t = videt[vyzva]
	if t then
		videt[vyzva] = nil
		for _, c in t.uklid do
			c:Disconnect()
		end
		t.gui:Destroy()
	end
end

local function ukazat(vyzva: ProximityPrompt, vstup: Enum.ProximityPromptInputType, rodic: Instance)
	skryt(vyzva)
	local kde = vyzva.Parent
	if not kde or not (kde:IsA("PVInstance") or kde:IsA("Attachment")) then
		return
	end
	local dotyk = vstup == Enum.ProximityPromptInputType.Touch
	local vedlejsi = vyzva.Name == "Trim"
	local vyska = if dotyk then VYSKA_DOTYK else VYSKA
	local posun = vyzva.UIOffset.Y + (if vedlejsi then POD_VEDLEJSI else 0)

	local gui = Instance.new("BillboardGui")
	gui.Name = "ActionPrompt"
	gui.Adornee = kde
	gui.Size = UDim2.fromOffset(SIRKA, vyska + 12)
	gui.SizeOffset = Vector2.new(-vyzva.UIOffset.X / SIRKA, -0.5 - posun / (vyska + 12))
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Active = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Cela kostka je tlacitko: na dotyku se na ni klepne, mysi jde kliknout taky
	local deska = Instance.new("TextButton")
	deska.Name = "Plate"
	deska.AnchorPoint = Vector2.new(0.5, 0.5)
	deska.Position = UDim2.fromScale(0.5, 0.5)
	deska.BackgroundColor3 = Styl.PANEL
	deska.BorderSizePixel = 0
	deska.AutoButtonColor = false
	deska.Text = ""
	Styl.zaoblit(deska, 11)
	Styl.obtah(deska, Styl.INK, 2)
	Styl.plastika(deska, vyska, 4)
	local meritko = Instance.new("UIScale")
	meritko.Scale = 0.6
	meritko.Parent = deska
	deska.Parent = gui

	local klavesaY = (vyska - KLAVESA) / 2 - 1
	local klavesa = Styl.ram(deska, "Key", 8, klavesaY, KLAVESA, KLAVESA, Styl.KREM, 7)
	Styl.plastika(klavesa, KLAVESA, 5)
	Styl.obtah(klavesa, Styl.INK, 2)
	if dotyk then
		Obrazky.ikona(klavesa, "Mavani", UDim2.fromScale(0.5, 0.45), 24)
	elseif vstup == Enum.ProximityPromptInputType.Gamepad then
		local obrazek = Instance.new("ImageLabel")
		obrazek.BackgroundTransparency = 1
		obrazek.Size = UDim2.fromScale(1, 1)
		obrazek.Image = UserInputService:GetImageForKeyCode(vyzva.GamepadKeyCode)
		obrazek.ImageColor3 = Styl.INK
		obrazek.Parent = klavesa
	else
		local pismeno = Styl.text(klavesa, "Letter", 0, 0, KLAVESA, KLAVESA - 4, 20, Styl.INK)
		pismeno.Text = nazevKlavesy(vyzva.KeyboardKeyCode)
	end

	local textX = 8 + KLAVESA + 9
	local akce = Styl.text(deska, "Action", textX, 0, 10, vyska - 3, 20, Styl.KREM, Enum.TextXAlignment.Left)
	local predmet = Styl.text(deska, "Object", textX, 0, 10, vyska - 3, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
	akce.TextScaled = false -- sirka kostky se pocita podle textu, ne naopak
	predmet.TextScaled = false
	akce.TextWrapped = false
	predmet.TextWrapped = false

	local function rozlozit()
		akce.Text = vyzva.ActionText
		-- Co hrac dela, je velke, u ceho stoji, je jen vedle; stejne slovo se neopakuje
		predmet.Text = if vedlejsi or vyzva.ObjectText == vyzva.ActionText then "" else vyzva.ObjectText
		local a = if akce.TextBounds.X > 0 then akce.TextBounds.X else #akce.Text * 10
		local p = if predmet.Text == "" then 0 elseif predmet.TextBounds.X > 0 then predmet.TextBounds.X else #predmet.Text * 8
		akce.Size = UDim2.fromOffset(a + 2, vyska - 3)
		predmet.Position = UDim2.fromOffset(textX + a + 8, 1)
		predmet.Size = UDim2.fromOffset(p + 2, vyska - 3)
		deska.Size = UDim2.fromOffset(math.min(SIRKA - 8, textX + a + (if p > 0 then p + 8 else 0) + 14), vyska)
	end

	-- Vyzva, ktera se drzi, ma dole pruh
	local pruh: Frame? = nil
	if vyzva.HoldDuration > 0 then
		local f = Styl.ram(deska, "Hold", 9, vyska - 8, 0, 4, Styl.ZLATA, 2)
		pruh = f
	end

	local function stisk(dole: boolean)
		klavesa.Position = UDim2.fromOffset(8, klavesaY + (if dole then 2 else 0))
		if pruh then
			local cil = if dole then UDim2.new(1, -18, 0, 4) else UDim2.fromOffset(0, 4)
			TweenService:Create(pruh, TweenInfo.new(if dole then vyzva.HoldDuration else 0.12, Enum.EasingStyle.Linear), { Size = cil }):Play()
		end
	end

	local uklid: { RBXScriptConnection } = {}
	local drzi = false
	table.insert(uklid, deska.InputBegan:Connect(function(i: InputObject)
		if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and i.UserInputState ~= Enum.UserInputState.Change then
			drzi = true
			vyzva:InputHoldBegin()
		end
	end))
	table.insert(uklid, deska.InputEnded:Connect(function(i: InputObject)
		if drzi and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then
			drzi = false
			vyzva:InputHoldEnd()
		end
	end))
	table.insert(uklid, vyzva.PromptButtonHoldBegan:Connect(function()
		stisk(true)
	end))
	table.insert(uklid, vyzva.PromptButtonHoldEnded:Connect(function()
		stisk(false)
	end))
	table.insert(uklid, vyzva.Triggered:Connect(function()
		meritko.Scale = 0.9
		stisk(true)
		TweenService:Create(meritko, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		task.delay(0.1, stisk, false)
	end))
	table.insert(uklid, vyzva:GetPropertyChangedSignal("ActionText"):Connect(rozlozit))
	table.insert(uklid, vyzva:GetPropertyChangedSignal("ObjectText"):Connect(rozlozit))
	table.insert(uklid, akce:GetPropertyChangedSignal("TextBounds"):Connect(rozlozit))
	table.insert(uklid, predmet:GetPropertyChangedSignal("TextBounds"):Connect(rozlozit))
	rozlozit()

	videt[vyzva] = { gui = gui, uklid = uklid }
	gui.Parent = rodic
	TweenService:Create(meritko, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function Vyzvy.start()
	local rodic = Players.LocalPlayer:WaitForChild("PlayerGui")
	ProximityPromptService.PromptShown:Connect(function(vyzva: ProximityPrompt, vstup: Enum.ProximityPromptInputType)
		if vyzva:GetAttribute(NASE) == true then
			ukazat(vyzva, vstup, rodic)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(skryt)
	workspace.DescendantAdded:Connect(prevzit)
	for _, d in workspace:GetDescendants() do
		prevzit(d)
	end
end

return Vyzvy
