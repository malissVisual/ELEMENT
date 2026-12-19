--!strict
-- HUD: zlato v rohu, vyber vydelku, menu a obchod s vajicky.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Hud = {}

type Stav = {
	tvorove: { { id: number, druh: string, level: number, xp: number } },
	lihen: { druh: string, zbyva: number }?,
	nasbirano: number,
	prijem: number, -- zlato za sekundu
}

local hrac = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local TMAVA = Color3.fromRGB(30, 34, 46)
local SEDA = Color3.fromRGB(44, 50, 66)
local ZELENA = Color3.fromRGB(80, 190, 110)
local VYPNUTA = Color3.fromRGB(110, 116, 130)

local stav: Stav? = nil
local stavPrijat = 0 -- os.clock(), kdy stav prisel
local obnovovace: { () -> () } = {} -- funkce, ktere prekresli casti HUDu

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

local function text(rodic: Instance, velikost: number, zarovnani: Enum.TextXAlignment?): TextLabel
	local napis = Instance.new("TextLabel")
	napis.BackgroundTransparency = 1
	napis.FontFace = FONT
	napis.TextSize = velikost
	napis.TextColor3 = Color3.new(1, 1, 1)
	napis.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
	napis.Text = ""
	napis.Parent = rodic
	return napis
end

local function tlacitko(rodic: Instance, popis: string, barva: Color3): TextButton
	local t = Instance.new("TextButton")
	t.BackgroundColor3 = barva
	t.FontFace = FONT
	t.TextSize = 22
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = popis
	t.AutoButtonColor = true
	t.Parent = rodic
	zaoblit(t, 12)
	return t
end

-- 1234567 -> "1,234,567"
local function sCarkami(cislo: number): string
	local vysledek = tostring(math.floor(cislo))
	while true do
		local novy, pocet = vysledek:gsub("^(%d+)(%d%d%d)", "%1,%2")
		vysledek = novy
		if pocet == 0 then
			return vysledek
		end
	end
end

local function zlato(): number
	local hodnota = hrac:GetAttribute("Zlato")
	return if typeof(hodnota) == "number" then hodnota else 0
end

-- Kolik sekund jeste zbyva do vylihnuti (nil = lihen je prazdna)
local function zbyvaLihnuti(): number?
	local s = stav
	if not s or not s.lihen then
		return nil
	end
	return math.max(0, math.ceil(s.lihen.zbyva - (os.clock() - stavPrijat)))
end

local function postavitZlato(gui: ScreenGui)
	local ramecek = Instance.new("Frame")
	ramecek.Name = "Zlato"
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

	local cislo = text(ramecek, 26, Enum.TextXAlignment.Left)
	cislo.Name = "Cislo"
	cislo.Position = UDim2.fromOffset(50, 0)
	cislo.Size = UDim2.new(1, -62, 1, 0)
	cislo.Text = "..."

	local function obnovit()
		cislo.Text = sCarkami(zlato())
	end
	hrac:GetAttributeChangedSignal("Zlato"):Connect(obnovit)
	obnovit()

	-- Vyber vydelku od tvoru
	local vyber = tlacitko(gui, Texty.VYBRAT, ZELENA)
	vyber.Name = "Vybrat"
	vyber.Position = UDim2.new(0, 16, 0, 72)
	vyber.Size = UDim2.fromOffset(200, 44)
	vyber.Visible = false
	obrys(vyber, 2)
	vyber.Activated:Connect(function()
		Sit.zprava("Vybrat"):FireServer()
	end)

	local prijem = text(gui, 18, Enum.TextXAlignment.Left)
	prijem.Name = "Prijem"
	prijem.Position = UDim2.new(0, 24, 0, 118)
	prijem.Size = UDim2.fromOffset(200, 24)
	obrys(prijem, 2)

	table.insert(obnovovace, function()
		local s = stav
		if not s or s.prijem <= 0 then
			vyber.Visible = false
			prijem.Text = ""
			return
		end
		local ceka = math.floor(s.nasbirano + (os.clock() - stavPrijat) * s.prijem)
		vyber.Visible = true
		vyber.Text = `{Texty.VYBRAT} +{sCarkami(ceka)}`
		vyber.BackgroundColor3 = if ceka > 0 then ZELENA else VYPNUTA
		prijem.Text = Texty.zaMinutu(math.floor(s.prijem * 60 + 0.5))
	end)
end

-- Obsah okna Shop: stav lihne a 4 vajicka
local function postavitObchod(rodic: Frame)
	local lihen = Instance.new("Frame")
	lihen.Name = "Lihen"
	lihen.Size = UDim2.new(1, 0, 0, 56)
	lihen.BackgroundColor3 = SEDA
	lihen.Parent = rodic
	zaoblit(lihen, 14)

	local popis = text(lihen, 22, Enum.TextXAlignment.Left)
	popis.Position = UDim2.fromOffset(16, 0)
	popis.Size = UDim2.new(1, -170, 1, 0)

	local lihnout = tlacitko(lihen, Texty.VYLIHNOUT, ZELENA)
	lihnout.Name = "Vylihnout"
	lihnout.AnchorPoint = Vector2.new(1, 0.5)
	lihnout.Position = UDim2.new(1, -8, 0.5, 0)
	lihnout.Size = UDim2.fromOffset(140, 40)
	lihnout.Activated:Connect(function()
		Sit.zprava("Vylihnout"):FireServer()
	end)

	local mrizka = Instance.new("Frame")
	mrizka.Name = "Vejce"
	mrizka.Position = UDim2.fromOffset(0, 68)
	mrizka.Size = UDim2.new(1, 0, 1, -68)
	mrizka.BackgroundTransparency = 1
	mrizka.Parent = rodic
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.SortOrder = Enum.SortOrder.LayoutOrder
	rada.Padding = UDim.new(0, 10)
	rada.Parent = mrizka

	local koupit: { { tlacitko: TextButton, cena: number } } = {}
	local poradi = 0
	for _, id in Druhy.PORADI do
		local druh = Druhy.najit(id)
		local cena = druh and druh.cenaVejce
		if druh and cena then
			poradi += 1
			local karta = Instance.new("Frame")
			karta.Name = druh.id
			karta.LayoutOrder = poradi
			karta.Size = UDim2.new(0.25, -8, 1, 0)
			karta.BackgroundColor3 = SEDA
			karta.Parent = mrizka
			zaoblit(karta, 14)

			local vejce = Instance.new("Frame")
			vejce.AnchorPoint = Vector2.new(0.5, 0)
			vejce.Position = UDim2.new(0.5, 0, 0, 14)
			vejce.Size = UDim2.fromOffset(64, 84)
			vejce.BackgroundColor3 = druh.barva
			vejce.Parent = karta
			local ovalny = Instance.new("UICorner")
			ovalny.CornerRadius = UDim.new(0.5, 0)
			ovalny.Parent = vejce
			obrys(vejce, 3)

			local jmeno = text(karta, 22)
			jmeno.Position = UDim2.fromOffset(0, 104)
			jmeno.Size = UDim2.new(1, 0, 0, 26)
			jmeno.Text = druh.jmeno

			local info = text(karta, 16)
			info.Position = UDim2.fromOffset(0, 130)
			info.Size = UDim2.new(1, 0, 0, 40)
			info.TextColor3 = Color3.fromRGB(170, 178, 200)
			info.Text = `{Druhy.JMENA_ELEMENTU[druh.elementy[1]]} · {druh.casLihnuti}s\n{Texty.zaMinutu(druh.prijem)}`

			local kup = tlacitko(karta, `{Texty.KOUPIT} {cena}`, ZELENA)
			kup.Name = "Koupit"
			kup.AnchorPoint = Vector2.new(0.5, 1)
			kup.Position = UDim2.new(0.5, 0, 1, -10)
			kup.Size = UDim2.new(1, -20, 0, 40)
			kup.Activated:Connect(function()
				Sit.zprava("KoupitVejce"):FireServer(druh.id)
			end)
			table.insert(koupit, { tlacitko = kup, cena = cena })
		end
	end

	table.insert(obnovovace, function()
		local s = stav
		local zbyva = zbyvaLihnuti()
		local vLihni = s and s.lihen and Druhy.najit(s.lihen.druh)
		if vLihni and zbyva then
			if zbyva > 0 then
				popis.Text = Texty.lihneSe(vLihni.jmeno, zbyva)
				lihnout.Visible = false
			else
				popis.Text = Texty.pripraveno(vLihni.jmeno)
				lihnout.Visible = true
			end
		else
			popis.Text = Texty.LIHEN_PRAZDNA
			lihnout.Visible = false
		end
		local mam = zlato()
		for _, polozka in koupit do
			local jde = vLihni == nil and mam >= polozka.cena
			polozka.tlacitko.BackgroundColor3 = if jde then ZELENA else VYPNUTA
		end
	end)
end

local function postavitMenu(gui: ScreenGui)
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
	omezeni.MaxSize = Vector2.new(720, 400)
	omezeni.MinSize = Vector2.new(560, 360)
	omezeni.Parent = okno

	local nadpis = text(okno, 32, Enum.TextXAlignment.Left)
	nadpis.Name = "Nadpis"
	nadpis.Position = UDim2.fromOffset(24, 12)
	nadpis.Size = UDim2.new(1, -96, 0, 44)

	local zavrit = tlacitko(okno, Texty.ZAVRIT, Color3.fromRGB(230, 80, 80))
	zavrit.Name = "Zavrit"
	zavrit.AnchorPoint = Vector2.new(1, 0)
	zavrit.Position = UDim2.new(1, -12, 0, 12)
	zavrit.Size = UDim2.fromOffset(44, 44)

	-- Kazda zalozka ma vlastni obsah
	local function novyObsah(jmeno: string): Frame
		local obsah = Instance.new("Frame")
		obsah.Name = jmeno
		obsah.Position = UDim2.fromOffset(24, 68)
		obsah.Size = UDim2.new(1, -48, 1, -92)
		obsah.BackgroundTransparency = 1
		obsah.Visible = false
		obsah.Parent = okno
		return obsah
	end
	local function brzy(obsah: Frame)
		local napis = text(obsah, 28)
		napis.Size = UDim2.fromScale(1, 1)
		napis.BackgroundTransparency = 0
		napis.BackgroundColor3 = SEDA
		napis.TextColor3 = Color3.fromRGB(170, 178, 200)
		napis.Text = Texty.BRZY
		zaoblit(napis, 14)
	end

	local zalozky = {
		{ jmeno = "Obchod", text = Texty.OBCHOD, barva = ZELENA, obsah = novyObsah("Obchod") },
		{ jmeno = "Sbirka", text = Texty.SBIRKA, barva = Color3.fromRGB(80, 150, 235), obsah = novyObsah("Sbirka") },
		{ jmeno = "Souboj", text = Texty.SOUBOJ, barva = Color3.fromRGB(235, 100, 90), obsah = novyObsah("Souboj") },
	}
	postavitObchod(zalozky[1].obsah)
	brzy(zalozky[2].obsah)
	brzy(zalozky[3].obsah)

	local otevrene: string? = nil
	local function prepnout(jmeno: string?)
		if jmeno == nil or jmeno == otevrene then
			otevrene = nil
			okno.Visible = false
			return
		end
		otevrene = jmeno
		for _, zalozka in zalozky do
			zalozka.obsah.Visible = zalozka.jmeno == jmeno
			if zalozka.jmeno == jmeno then
				nadpis.Text = zalozka.text
			end
		end
		okno.Visible = true
		local mera = Instance.new("UIScale")
		mera.Scale = 0.9
		mera.Parent = okno
		local tween = TweenService:Create(mera, TweenInfo.new(0.15, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		tween.Completed:Connect(function()
			mera:Destroy()
		end)
		tween:Play()
	end
	zavrit.Activated:Connect(function()
		prepnout(nil)
	end)

	local lista = Instance.new("Frame")
	lista.Name = "Menu"
	lista.AnchorPoint = Vector2.new(0.5, 1)
	lista.Position = UDim2.new(0.5, 0, 1, -16)
	lista.Size = UDim2.fromOffset(3 * 150 + 2 * 12, 60)
	lista.BackgroundTransparency = 1
	lista.Parent = gui
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.SortOrder = Enum.SortOrder.LayoutOrder
	rada.Padding = UDim.new(0, 12)
	rada.Parent = lista

	for poradi, zalozka in zalozky do
		local t = tlacitko(lista, zalozka.text, zalozka.barva)
		t.Name = zalozka.jmeno
		t.LayoutOrder = poradi
		t.Size = UDim2.fromOffset(150, 60)
		t.TextSize = 26
		obrys(t, 3)
		t.Activated:Connect(function()
			prepnout(zalozka.jmeno)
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

	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		stavPrijat = os.clock()
	end)
	Sit.zprava("ChciStav"):FireServer()

	-- Casovace a tlacitka staci prekreslit par krat za sekundu
	local naposled = 0
	RunService.Heartbeat:Connect(function()
		local ted = os.clock()
		if ted - naposled < 0.2 then
			return
		end
		naposled = ted
		for _, obnovit in obnovovace do
			obnovit()
		end
	end)
end

return Hud
