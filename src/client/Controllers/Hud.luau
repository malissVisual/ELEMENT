--!strict
-- HUD: zlato v rohu, vyber vydelku, menu a obchod s vajicky.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Hud = {}

type Stav = {
	tvorove: { { id: number, druh: string, level: number, xp: number } },
	lihen: { druh: string, zbyva: number }?,
	nasbirano: number,
	prijem: number, -- zlato za sekundu
	jidlo: number,
	patro: number,
	farma: { { plodina: string, zbyva: number } },
	objevene: { [string]: boolean },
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
local poStavu: { () -> () } = {} -- funkce, ktere se zavolaji, kdyz prijde novy stav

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

	-- Jidlo
	local jidlo = Instance.new("Frame")
	jidlo.Name = "Jidlo"
	jidlo.Position = UDim2.new(0, 228, 0, 16)
	jidlo.Size = UDim2.fromOffset(150, 48)
	jidlo.BackgroundColor3 = TMAVA
	jidlo.BackgroundTransparency = 0.2
	jidlo.Parent = gui
	zaoblit(jidlo, 24)
	local ikona = Instance.new("Frame")
	ikona.Position = UDim2.fromOffset(6, 6)
	ikona.Size = UDim2.fromOffset(36, 36)
	ikona.BackgroundColor3 = Color3.fromRGB(200, 60, 110)
	ikona.Parent = jidlo
	zaoblit(ikona, 18)
	obrys(ikona, 2)
	local kolik = text(jidlo, 26, Enum.TextXAlignment.Left)
	kolik.Position = UDim2.fromOffset(50, 0)
	kolik.Size = UDim2.new(1, -62, 1, 0)
	kolik.Text = "0"
	table.insert(poStavu, function()
		local s = stav
		if s then
			kolik.Text = sCarkami(s.jidlo)
		end
	end)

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

-- Obsah okna Farm: vyber plodiny a 4 pole
local function postavitFarmu(rodic: Frame)
	local vybrana = Plodiny.SEZNAM[1]
	local vyber = Instance.new("Frame")
	vyber.Size = UDim2.new(1, 0, 0, 56)
	vyber.BackgroundTransparency = 1
	vyber.Parent = rodic
	local radaVyberu = Instance.new("UIListLayout")
	radaVyberu.FillDirection = Enum.FillDirection.Horizontal
	radaVyberu.SortOrder = Enum.SortOrder.LayoutOrder
	radaVyberu.Padding = UDim.new(0, 10)
	radaVyberu.Parent = vyber

	local tlacitkaPlodin: { [string]: TextButton } = {}
	for poradi, plodina in Plodiny.SEZNAM do
		local t = tlacitko(vyber, Texty.plodina(plodina.jmeno, plodina.cena, plodina.cas, plodina.jidlo), SEDA)
		t.LayoutOrder = poradi
		t.Size = UDim2.new(1 / #Plodiny.SEZNAM, -7, 1, 0)
		t.TextSize = 16
		t.Activated:Connect(function()
			vybrana = plodina
		end)
		tlacitkaPlodin[plodina.id] = t
	end

	local mrizka = Instance.new("Frame")
	mrizka.Position = UDim2.fromOffset(0, 68)
	mrizka.Size = UDim2.new(1, 0, 1, -68)
	mrizka.BackgroundTransparency = 1
	mrizka.Parent = rodic
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.SortOrder = Enum.SortOrder.LayoutOrder
	rada.Padding = UDim.new(0, 10)
	rada.Parent = mrizka

	local pole: { { plod: Frame, popis: TextLabel, akce: TextButton } } = {}
	for i = 1, Plodiny.POCET_POLI do
		local karta = Instance.new("Frame")
		karta.LayoutOrder = i
		karta.Size = UDim2.new(1 / Plodiny.POCET_POLI, -8, 1, 0)
		karta.BackgroundColor3 = Color3.fromRGB(110, 76, 48)
		karta.Parent = mrizka
		zaoblit(karta, 14)

		local plod = Instance.new("Frame")
		plod.AnchorPoint = Vector2.new(0.5, 0)
		plod.Position = UDim2.new(0.5, 0, 0, 24)
		plod.Size = UDim2.fromOffset(64, 64)
		plod.Parent = karta
		zaoblit(plod, 32)
		obrys(plod, 3)

		local popis = text(karta, 18)
		popis.Position = UDim2.fromOffset(0, 100)
		popis.Size = UDim2.new(1, 0, 0, 44)

		local akce = tlacitko(karta, Texty.ZASADIT, ZELENA)
		akce.AnchorPoint = Vector2.new(0.5, 1)
		akce.Position = UDim2.new(0.5, 0, 1, -10)
		akce.Size = UDim2.new(1, -20, 0, 40)
		akce.Activated:Connect(function()
			local s = stav
			local zasazeno = s and s.farma[i]
			if zasazeno and zasazeno.plodina ~= "" then
				Sit.zprava("Sklidit"):FireServer(i)
			else
				Sit.zprava("Zasadit"):FireServer(i, vybrana.id)
			end
		end)
		pole[i] = { plod = plod, popis = popis, akce = akce }
	end

	table.insert(obnovovace, function()
		for id, t in tlacitkaPlodin do
			t.BackgroundColor3 = if id == vybrana.id then Color3.fromRGB(80, 150, 235) else SEDA
		end
		local s = stav
		if not s then
			return
		end
		local ubehlo = os.clock() - stavPrijat
		for i, prvky in pole do
			local zasazeno = s.farma[i]
			local plodina = zasazeno and Plodiny.najit(zasazeno.plodina)
			if zasazeno and plodina then
				local zbyva = math.max(0, math.ceil(zasazeno.zbyva - ubehlo))
				prvky.plod.Visible = true
				prvky.plod.BackgroundColor3 = if zbyva > 0 then Color3.fromRGB(90, 160, 70) else plodina.barva
				prvky.popis.Text = if zbyva > 0 then Texty.roste(plodina.jmeno, zbyva) else Texty.zrale(plodina.jmeno, plodina.jidlo)
				prvky.akce.Text = Texty.SKLIDIT
				prvky.akce.Visible = zbyva == 0
			else
				prvky.plod.Visible = false
				prvky.popis.Text = ""
				prvky.akce.Text = Texty.ZASADIT
				prvky.akce.Visible = true
				prvky.akce.BackgroundColor3 = if zlato() >= vybrana.cena then ZELENA else VYPNUTA
			end
		end
	end)
end

-- Obsah okna Collection: 10 druhu (objevene barevne) a seznam mych tvoru s krmenim
local function postavitSbirku(rodic: Frame)
	local druhy = Instance.new("Frame")
	druhy.Size = UDim2.new(1, 0, 0, 70)
	druhy.BackgroundColor3 = SEDA
	druhy.Parent = rodic
	zaoblit(druhy, 14)
	local radaDruhu = Instance.new("UIListLayout")
	radaDruhu.FillDirection = Enum.FillDirection.Horizontal
	radaDruhu.SortOrder = Enum.SortOrder.LayoutOrder
	radaDruhu.HorizontalAlignment = Enum.HorizontalAlignment.Center
	radaDruhu.VerticalAlignment = Enum.VerticalAlignment.Center
	radaDruhu.Padding = UDim.new(0, 6)
	radaDruhu.Parent = druhy

	local znacky: { [string]: { kruh: Frame, jmeno: TextLabel, druh: Druhy.Druh } } = {}
	for poradi, id in Druhy.PORADI do
		local druh = Druhy.najit(id)
		if druh then
			local bunka = Instance.new("Frame")
			bunka.LayoutOrder = poradi
			bunka.Size = UDim2.fromOffset(60, 60)
			bunka.BackgroundTransparency = 1
			bunka.Parent = druhy
			local kruh = Instance.new("Frame")
			kruh.AnchorPoint = Vector2.new(0.5, 0)
			kruh.Position = UDim2.new(0.5, 0, 0, 2)
			kruh.Size = UDim2.fromOffset(36, 36)
			kruh.Parent = bunka
			zaoblit(kruh, 18)
			obrys(kruh, 2)
			local jmeno = text(bunka, 11)
			jmeno.Position = UDim2.fromOffset(-4, 40)
			jmeno.Size = UDim2.new(1, 8, 0, 18)
			znacky[id] = { kruh = kruh, jmeno = jmeno, druh = druh }
		end
	end

	-- Krizeni: vyber dvou rodicu
	local rodice: { number } = {}
	local prekreslit: () -> ()
	local napoveda = text(rodic, 16, Enum.TextXAlignment.Left)
	napoveda.Position = UDim2.fromOffset(8, 76)
	napoveda.Size = UDim2.new(1, -180, 0, 40)
	napoveda.TextColor3 = Color3.fromRGB(170, 178, 200)
	napoveda.Text = Texty.KRIZENI_NAPOVEDA
	local krizit = tlacitko(rodic, Texty.krizit(Boj.CENA_KRIZENI), VYPNUTA)
	krizit.AnchorPoint = Vector2.new(1, 0)
	krizit.Position = UDim2.new(1, 0, 0, 78)
	krizit.Size = UDim2.fromOffset(160, 36)
	krizit.TextSize = 18
	krizit.Activated:Connect(function()
		if #rodice == 2 then
			Sit.zprava("Krizit"):FireServer(rodice[1], rodice[2])
			table.clear(rodice)
			prekreslit()
		end
	end)
	table.insert(obnovovace, function()
		local s = stav
		local jde = #rodice == 2 and s ~= nil and s.lihen == nil and zlato() >= Boj.CENA_KRIZENI
		krizit.BackgroundColor3 = if jde then Color3.fromRGB(200, 90, 200) else VYPNUTA
	end)

	local seznam = Instance.new("ScrollingFrame")
	seznam.Position = UDim2.fromOffset(0, 122)
	seznam.Size = UDim2.new(1, 0, 1, -122)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 6
	seznam.AutomaticCanvasSize = Enum.AutomaticSize.Y
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = rodic
	local radky = Instance.new("UIListLayout")
	radky.SortOrder = Enum.SortOrder.LayoutOrder
	radky.Padding = UDim.new(0, 6)
	radky.Parent = seznam

	prekreslit = function()
		local s = stav
		if not s then
			return
		end
		for id, znacka in znacky do
			local mam = s.objevene[id] == true
			znacka.kruh.BackgroundColor3 = if mam then znacka.druh.barva else Color3.fromRGB(70, 74, 86)
			znacka.jmeno.Text = if mam then znacka.druh.jmeno else "???"
		end
		for _, stary in seznam:GetChildren() do
			if stary:IsA("Frame") then
				stary:Destroy()
			end
		end
		for poradi, tvor in s.tvorove do
			local druh = Druhy.najit(tvor.druh)
			if druh then
				local radek = Instance.new("Frame")
				radek.LayoutOrder = poradi
				radek.Size = UDim2.new(1, -10, 0, 52)
				radek.BackgroundColor3 = SEDA
				radek.Parent = seznam
				zaoblit(radek, 12)
				local kruh = Instance.new("Frame")
				kruh.Position = UDim2.fromOffset(8, 8)
				kruh.Size = UDim2.fromOffset(36, 36)
				kruh.BackgroundColor3 = druh.barva
				kruh.Parent = radek
				zaoblit(kruh, 18)
				obrys(kruh, 2)
				local jmeno = text(radek, 20, Enum.TextXAlignment.Left)
				jmeno.Position = UDim2.fromOffset(54, 0)
				jmeno.Size = UDim2.new(0.36, -54, 1, 0)
				jmeno.Text = Texty.level(druh.jmeno, tvor.level)
				local info = text(radek, 16, Enum.TextXAlignment.Left)
				info.Position = UDim2.new(0.36, 0, 0, 0)
				info.Size = UDim2.new(0.3, 0, 1, 0)
				info.TextColor3 = Color3.fromRGB(170, 178, 200)
				local naMaximu = tvor.level >= Config.TVOROVE.MAX_LEVEL
				info.Text = if naMaximu
					then Texty.zaMinutu(Druhy.prijem(druh, tvor.level))
					else `XP {tvor.xp}/{Druhy.xpNaDalsi(tvor.level)} · {Texty.zaMinutu(Druhy.prijem(druh, tvor.level))}`
				if not naMaximu then
					local davka = math.min(s.jidlo, Config.TVOROVE.JIDLA_NA_KRMENI * tvor.level)
					local krmit = tlacitko(radek, Texty.nakrmit(if davka > 0 then davka else Config.TVOROVE.JIDLA_NA_KRMENI * tvor.level), if davka > 0 then ZELENA else VYPNUTA)
					krmit.AnchorPoint = Vector2.new(1, 0.5)
					krmit.Position = UDim2.new(1, -8, 0.5, 0)
					krmit.Size = UDim2.fromOffset(130, 38)
					krmit.TextSize = 18
					krmit.Activated:Connect(function()
						Sit.zprava("Nakrmit"):FireServer(tvor.id)
					end)
				else
					local max = text(radek, 20)
					max.AnchorPoint = Vector2.new(1, 0.5)
					max.Position = UDim2.new(1, -8, 0.5, 0)
					max.Size = UDim2.fromOffset(130, 38)
					max.TextColor3 = Color3.fromRGB(255, 200, 40)
					max.Text = Texty.MAX
				end
				local vybrany = table.find(rodice, tvor.id)
				local pick = tlacitko(radek, if vybrany then Texty.VYBRANY else Texty.VYBRAT_RODICE, if vybrany then Color3.fromRGB(200, 90, 200) else Color3.fromRGB(80, 86, 104))
				pick.AnchorPoint = Vector2.new(1, 0.5)
				pick.Position = UDim2.new(1, -146, 0.5, 0)
				pick.Size = UDim2.fromOffset(76, 38)
				pick.TextSize = 16
				pick.Activated:Connect(function()
					local kde = table.find(rodice, tvor.id)
					if kde then
						table.remove(rodice, kde)
					elseif #rodice < 2 then
						table.insert(rodice, tvor.id)
					end
					prekreslit()
				end)
			end
		end
	end
	table.insert(poStavu, prekreslit)
end

type ZpravaSouboje = {
	udalost: string,
	patro: number,
	ja: Boj.Bojovnik,
	souper: Boj.Bojovnik,
	dal: number?,
	mujNasobek: number?,
	dostal: number?,
	jehoNasobek: number?,
	konec: string?,
	odmena: number?,
	vejce: string?,
}

-- Obsah okna Battle: vyber bojovnika a samotny souboj
local function postavitSouboj(rodic: Frame)
	local souboj: ZpravaSouboje? = nil

	-- 1) Vyber bojovnika
	local vyber = Instance.new("Frame")
	vyber.Size = UDim2.fromScale(1, 1)
	vyber.BackgroundTransparency = 1
	vyber.Parent = rodic
	local cil = text(vyber, 22, Enum.TextXAlignment.Left)
	cil.Size = UDim2.new(1, 0, 0, 56)
	cil.BackgroundTransparency = 0
	cil.BackgroundColor3 = SEDA
	zaoblit(cil, 14)
	local odsazeni = Instance.new("UIPadding")
	odsazeni.PaddingLeft = UDim.new(0, 16)
	odsazeni.Parent = cil
	local seznam = Instance.new("ScrollingFrame")
	seznam.Position = UDim2.fromOffset(0, 66)
	seznam.Size = UDim2.new(1, 0, 1, -66)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 6
	seznam.AutomaticCanvasSize = Enum.AutomaticSize.Y
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = vyber
	local radky = Instance.new("UIListLayout")
	radky.SortOrder = Enum.SortOrder.LayoutOrder
	radky.Padding = UDim.new(0, 6)
	radky.Parent = seznam

	table.insert(poStavu, function()
		local s = stav
		if not s then
			return
		end
		local patro = math.min(s.patro + 1, Boj.POCET_PATER)
		local souper = Boj.souper(patro)
		local druhSoupere = Druhy.najit(souper.druh)
		local nazev = if patro >= Boj.POCET_PATER then Texty.BOSS else Texty.patro(patro)
		cil.Text = `{nazev}:  {Texty.level(if druhSoupere then druhSoupere.jmeno else "?", souper.level)}  ·  HP {souper.maxZivoty}`
		for _, stary in seznam:GetChildren() do
			if stary:IsA("GuiObject") then
				stary:Destroy()
			end
		end
		if #s.tvorove == 0 then
			local nic = text(seznam, 22)
			nic.Size = UDim2.new(1, 0, 0, 60)
			nic.TextColor3 = Color3.fromRGB(170, 178, 200)
			nic.Text = Texty.ZADNY_TVOR
		end
		for poradi, tvor in s.tvorove do
			local druh = Druhy.najit(tvor.druh)
			if druh then
				local ja = Boj.bojovnik(druh, tvor.level)
				local radek = Instance.new("Frame")
				radek.LayoutOrder = poradi
				radek.Size = UDim2.new(1, -10, 0, 52)
				radek.BackgroundColor3 = SEDA
				radek.Parent = seznam
				zaoblit(radek, 12)
				local kruh = Instance.new("Frame")
				kruh.Position = UDim2.fromOffset(8, 8)
				kruh.Size = UDim2.fromOffset(36, 36)
				kruh.BackgroundColor3 = druh.barva
				kruh.Parent = radek
				zaoblit(kruh, 18)
				obrys(kruh, 2)
				local jmeno = text(radek, 20, Enum.TextXAlignment.Left)
				jmeno.Position = UDim2.fromOffset(54, 0)
				jmeno.Size = UDim2.new(0.45, -54, 1, 0)
				jmeno.Text = Texty.level(druh.jmeno, tvor.level)
				local info = text(radek, 16, Enum.TextXAlignment.Left)
				info.Position = UDim2.new(0.45, 0, 0, 0)
				info.Size = UDim2.new(0.3, 0, 1, 0)
				info.TextColor3 = Color3.fromRGB(170, 178, 200)
				info.Text = `HP {ja.maxZivoty} · ATK {ja.sila}`
				local bojovat = tlacitko(radek, Texty.BOJOVAT, Color3.fromRGB(235, 100, 90))
				bojovat.AnchorPoint = Vector2.new(1, 0.5)
				bojovat.Position = UDim2.new(1, -8, 0.5, 0)
				bojovat.Size = UDim2.fromOffset(110, 38)
				bojovat.Activated:Connect(function()
					Sit.zprava("SoubojStart"):FireServer(tvor.id)
				end)
			end
		end
	end)

	-- 2) Souboj
	local arena = Instance.new("Frame")
	arena.Size = UDim2.fromScale(1, 1)
	arena.BackgroundTransparency = 1
	arena.Visible = false
	arena.Parent = rodic

	local function panel(vpravo: boolean)
		local ramecek = Instance.new("Frame")
		ramecek.Position = if vpravo then UDim2.new(0.5, 6, 0, 0) else UDim2.new(0, 0, 0, 0)
		ramecek.Size = UDim2.new(0.5, -6, 0, 130)
		ramecek.BackgroundColor3 = SEDA
		ramecek.Parent = arena
		zaoblit(ramecek, 14)
		local kruh = Instance.new("Frame")
		kruh.Position = UDim2.fromOffset(14, 14)
		kruh.Size = UDim2.fromOffset(56, 56)
		kruh.Parent = ramecek
		zaoblit(kruh, 28)
		obrys(kruh, 3)
		local jmeno = text(ramecek, 22, Enum.TextXAlignment.Left)
		jmeno.Position = UDim2.fromOffset(82, 14)
		jmeno.Size = UDim2.new(1, -92, 0, 56)
		local pozadi = Instance.new("Frame")
		pozadi.Position = UDim2.new(0, 14, 1, -44)
		pozadi.Size = UDim2.new(1, -28, 0, 28)
		pozadi.BackgroundColor3 = TMAVA
		pozadi.Parent = ramecek
		zaoblit(pozadi, 10)
		local pruh = Instance.new("Frame")
		pruh.Size = UDim2.fromScale(1, 1)
		pruh.BackgroundColor3 = ZELENA
		pruh.Parent = pozadi
		zaoblit(pruh, 10)
		local cislo = text(pozadi, 16)
		cislo.Size = UDim2.fromScale(1, 1)
		cislo.ZIndex = 2
		return function(b: Boj.Bojovnik)
			local druh = Druhy.najit(b.druh)
			kruh.BackgroundColor3 = if druh then druh.barva else VYPNUTA
			jmeno.Text = Texty.level(if druh then druh.jmeno else "?", b.level)
			local pomer = math.clamp(b.zivoty / b.maxZivoty, 0, 1)
			TweenService:Create(pruh, TweenInfo.new(0.25), { Size = UDim2.fromScale(pomer, 1) }):Play()
			pruh.BackgroundColor3 = if pomer > 0.5 then ZELENA elseif pomer > 0.2 then Color3.fromRGB(240, 180, 50) else Color3.fromRGB(230, 80, 80)
			cislo.Text = `{b.zivoty} / {b.maxZivoty}`
		end
	end
	local ukazMe = panel(false)
	local ukazSoupere = panel(true)

	local zapis = text(arena, 18)
	zapis.Position = UDim2.fromOffset(0, 138)
	zapis.Size = UDim2.new(1, 0, 1, -200)
	zapis.TextWrapped = true
	zapis.TextColor3 = Color3.fromRGB(210, 216, 235)

	local zakladni = tlacitko(arena, Texty.UTOK_ZAKLADNI, Color3.fromRGB(80, 150, 235))
	zakladni.AnchorPoint = Vector2.new(0, 1)
	zakladni.Position = UDim2.new(0, 0, 1, 0)
	zakladni.Size = UDim2.new(0.5, -6, 0, 52)
	local element = tlacitko(arena, Texty.UTOK_ELEMENT, Color3.fromRGB(235, 100, 90))
	element.AnchorPoint = Vector2.new(1, 1)
	element.Position = UDim2.new(1, 0, 1, 0)
	element.Size = UDim2.new(0.5, -6, 0, 52)
	local dal = tlacitko(arena, Texty.POKRACOVAT, ZELENA)
	dal.AnchorPoint = Vector2.new(0.5, 1)
	dal.Position = UDim2.new(0.5, 0, 1, 0)
	dal.Size = UDim2.new(0.5, 0, 0, 52)
	dal.Visible = false

	zakladni.Activated:Connect(function()
		Sit.zprava("SoubojUtok"):FireServer("zakladni")
	end)
	element.Activated:Connect(function()
		Sit.zprava("SoubojUtok"):FireServer("element")
	end)
	dal.Activated:Connect(function()
		souboj = nil
		Sit.zprava("SoubojKonec"):FireServer()
		arena.Visible = false
		vyber.Visible = true
	end)

	Sit.zprava("Souboj").OnClientEvent:Connect(function(zprava: ZpravaSouboje)
		souboj = zprava
		vyber.Visible = false
		arena.Visible = true
		ukazMe(zprava.ja)
		ukazSoupere(zprava.souper)
		local mujDruh = Druhy.najit(zprava.ja.druh)
		local jehoDruh = Druhy.najit(zprava.souper.druh)
		local radkyZapisu = {}
		if zprava.dal and mujDruh then
			table.insert(radkyZapisu, Texty.zasah(mujDruh.jmeno, zprava.dal, zprava.mujNasobek or 1))
		end
		if zprava.dostal and jehoDruh then
			table.insert(radkyZapisu, Texty.zasah(jehoDruh.jmeno, zprava.dostal, zprava.jehoNasobek or 1))
		end
		if zprava.konec == "vyhra" then
			table.insert(radkyZapisu, `{Texty.VYHRA}  {Texty.odmena(zprava.odmena or 0)}`)
			if zprava.vejce then
				table.insert(radkyZapisu, Texty.vejceZdarma(zprava.vejce))
			end
		elseif zprava.konec == "prohra" then
			table.insert(radkyZapisu, Texty.PROHRA)
		end
		zapis.Text = table.concat(radkyZapisu, "\n")
		local konec = zprava.konec ~= nil
		zakladni.Visible = not konec
		element.Visible = not konec
		dal.Visible = konec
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
		{ jmeno = "Farma", text = Texty.FARMA, barva = Color3.fromRGB(200, 150, 60), obsah = novyObsah("Farma") },
		{ jmeno = "Sbirka", text = Texty.SBIRKA, barva = Color3.fromRGB(80, 150, 235), obsah = novyObsah("Sbirka") },
		{ jmeno = "Souboj", text = Texty.SOUBOJ, barva = Color3.fromRGB(235, 100, 90), obsah = novyObsah("Souboj") },
	}
	postavitObchod(zalozky[1].obsah)
	postavitFarmu(zalozky[2].obsah)
	postavitSbirku(zalozky[3].obsah)
	postavitSouboj(zalozky[4].obsah)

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
	lista.Size = UDim2.fromOffset(4 * 150 + 3 * 12, 60)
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

	-- Tutorial: jedna rada podle toho, co hrac jeste neudelal
	local rada = text(gui, 22)
	rada.Name = "Rada"
	rada.AnchorPoint = Vector2.new(0.5, 0)
	rada.Position = UDim2.new(0.5, 0, 0, 76)
	rada.Size = UDim2.fromOffset(700, 40)
	rada.BackgroundTransparency = 0.2
	rada.BackgroundColor3 = TMAVA
	rada.Visible = false
	zaoblit(rada, 20)
	table.insert(obnovovace, function()
		local s = stav
		if not s then
			return
		end
		local zbyva = zbyvaLihnuti()
		local napoveda: string? = nil
		if #s.tvorove == 0 then
			napoveda = if zbyva == nil then Texty.RADA_KUP_VEJCE elseif zbyva > 0 then Texty.RADA_LIHNE_SE else Texty.RADA_VYLIHNI
		elseif s.patro == 0 then
			napoveda = Texty.RADA_BOJUJ
		end
		rada.Visible = napoveda ~= nil
		rada.Text = napoveda or ""
	end)

	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		stavPrijat = os.clock()
		for _, funkce in poStavu do
			funkce()
		end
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
