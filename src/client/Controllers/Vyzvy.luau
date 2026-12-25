--!strict
-- Vyzvy k akci ("E  Build", "C  Cut") ve stylu hry misto sedeho okenka Robloxu (zadani autora 24. 12.:
-- "predelat cele UI vcetne pop-up ikonek, aby melo vlastni styl"). Na pocitaci a ovladaci tmava karticka
-- s klavesou, na telefonu tlacitko. Visi pod mistem, ke kteremu patri, takze nezakryva hrace ani pruh uderu nad nim
-- (Controllers/Znacky).
-- Pravidla vyzev se nemeni, jen je kresli tenhle soubor. Vyzvy, ktere uz styl Custom maji (navstevy a vlajky,
-- Controllers/Pisen), si dal kresli jejich majitel.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Styl = require(script.Parent.Parent.Styl)

local Vyzvy = {}

local SIRKA = 340 -- plocha, ve ktere karticka lezi uprostred (px)
local VYSKA, VYSKA_DOTYK = 40, 48
local KLAVESA = 26
local OKRAJ = 14 -- vlevo a vpravo od textu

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
	local posun = vyzva.UIOffset.Y + (if vedlejsi then vyska + 8 else 0) -- vyzva na druhe klavese (sekani porostu) visi o radek niz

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

	-- Cela karticka je tlacitko: na dotyku se na ni klepne, mysi jde kliknout taky
	local deska = Instance.new("TextButton")
	deska.Name = "Plate"
	deska.AnchorPoint = Vector2.new(0.5, 0.5)
	deska.Position = UDim2.fromScale(0.5, 0.5)
	Styl.podlozka(deska)
	if dotyk then
		deska.BackgroundColor3 = Styl.MODRA -- na telefonu je vyzva obycejne tlacitko, zadna klavesa
	end
	deska.BorderSizePixel = 0
	deska.AutoButtonColor = false
	deska.Text = ""
	Styl.zaoblit(deska, Styl.ROH)
	Styl.stin(deska)
	local meritko = Instance.new("UIScale")
	meritko.Scale = 0.6
	meritko.Parent = deska
	deska.Parent = gui

	local klavesaY = (vyska - KLAVESA) / 2
	local klavesa: Frame? = nil
	if not dotyk then
		local f = Styl.ram(deska, "Key", klavesaY, klavesaY, KLAVESA, KLAVESA, Styl.BILA, 6)
		klavesa = f
		if vstup == Enum.ProximityPromptInputType.Gamepad then
			local obrazek = Instance.new("ImageLabel")
			obrazek.BackgroundTransparency = 1
			obrazek.Size = UDim2.fromScale(1, 1)
			obrazek.Image = UserInputService:GetImageForKeyCode(vyzva.GamepadKeyCode)
			obrazek.ImageColor3 = Styl.INK
			obrazek.Parent = f
		else
			local pismeno = Styl.text(f, "Letter", 1, 0, KLAVESA - 2, KLAVESA, 18, Styl.INK)
			pismeno.Text = nazevKlavesy(vyzva.KeyboardKeyCode)
		end
	end

	local textX = if dotyk then OKRAJ else klavesaY + KLAVESA + 9
	local akce = Styl.text(deska, "Action", textX, 0, 10, vyska, 19, Styl.TEXT, Enum.TextXAlignment.Left)
	local predmet = Styl.text(deska, "Object", textX, 0, 10, vyska, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	akce.TextScaled = false -- sirka karticky se pocita podle textu, ne naopak
	predmet.TextScaled = false
	akce.TextWrapped = false
	predmet.TextWrapped = false

	local function rozlozit()
		akce.Text = vyzva.ActionText
		local a = if akce.TextBounds.X > 0 then akce.TextBounds.X else #akce.Text * 9
		-- Co hrac dela, je velke, u ceho stoji, je jen vedle; stejne slovo se neopakuje. Dlouhe jmeno
		-- (mazlicek jineho hrace) se zkrati, aby nepreteklo pres okraj.
		local popis = if vedlejsi or vyzva.ObjectText == vyzva.ActionText then "" else vyzva.ObjectText
		local vejde = math.max(0, (SIRKA - 8 - textX - a - 8 - OKRAJ) // 9)
		if (utf8.len(popis) or #popis) > vejde then
			local konec = utf8.offset(popis, math.max(1, vejde))
			popis = if vejde < 4 or not konec then "" else string.sub(popis, 1, konec - 1) .. "…"
		end
		predmet.Text = popis
		local p = if popis == "" then 0 elseif predmet.TextBounds.X > 0 then predmet.TextBounds.X else #popis * 8
		akce.Size = UDim2.fromOffset(a + 2, vyska)
		predmet.Position = UDim2.fromOffset(textX + a + 8, 0)
		predmet.Size = UDim2.fromOffset(p + 2, vyska)
		local sirka = textX + a + (if p > 0 then p + 8 else 0) + OKRAJ
		deska.Size = UDim2.fromOffset(math.clamp(sirka, if dotyk then 72 else 0, SIRKA - 8), vyska)
	end

	-- Vyzva, ktera se drzi, ma dole pruh
	local pruh: Frame? = nil
	if vyzva.HoldDuration > 0 then
		local f = Styl.ram(deska, "Hold", klavesaY, vyska - 5, 0, 3, Styl.ZELENA, 2)
		pruh = f
	end

	local function stisk(dole: boolean)
		if klavesa then
			klavesa.Position = UDim2.fromOffset(klavesaY, klavesaY + (if dole then 2 else 0))
		end
		if pruh then
			local cil = if dole then UDim2.new(1, -2 * klavesaY, 0, 3) else UDim2.fromOffset(0, 3)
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
