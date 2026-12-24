--!strict
-- Spolecny vzhled oken a hlavni obrazovky. Od 0.41.0 klidny (autor: "boli me oci, kdyz koukam na to UI"):
-- jedna tmava barva ve trech stupnich, zelena = hlavni akce, zlata = vybrane nebo mena, cervena = chyba.
-- Zadne dalsi barvy tlacitek, tenke obrysy, tucne jen nadpisy a tlacitka, drobny text ma klidnejsi pismo. Rozmery jsou v bodech
-- navrhu (okno 760 x 400), zvetsuje je meritko okna (client/Okna). Nejmensi pismo je 15 bodu: na nizkem
-- telefonu (meritko 0,735) to da 11 px.
local TweenService = game:GetService("TweenService")

local Obrazky = require(script.Parent.Obrazky)

local Styl = {}

local hex = Color3.fromHex
Styl.INK = hex("131A26")
Styl.PANEL = hex("1C2534")
Styl.VNITREK = hex("232E40")
Styl.KARTA = hex("2D3A4F")
Styl.VYBRANA = hex("3C4D69")
Styl.KREM = hex("F1F4F8")
Styl.TLUMENA = hex("A6B3C5")
Styl.ZLATA = hex("F5CB62")
Styl.ZELENA = hex("2B9163")
Styl.TYRKYS = hex("9CD5E2")
Styl.CERVENA = hex("CC5A62")
Styl.MODRA = hex("42587A") -- vedlejsi tlacitko: hned vedle hlavniho zeleneho, ale nekrici
Styl.VYPNUTA = hex("3A4558")
Styl.CHYBI = hex("F0A0A0") -- cena, na kterou hrac nema
Styl.PISMO = Font.fromEnum(Enum.Font.FredokaOne)
Styl.PISMO_DROBNE = Font.new(Font.fromEnum(Enum.Font.Nunito).Family, Enum.FontWeight.Bold)
local DROBNE = 16 -- do teto velikosti je text drobny

function Styl.pismo(velikost: number): Font
	return if velikost <= DROBNE then Styl.PISMO_DROBNE else Styl.PISMO
end

function Styl.zaoblit(prvek: GuiObject, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = prvek
end

function Styl.obtah(prvek: GuiObject, barva: Color3, sila: number): UIStroke
	local cara = Instance.new("UIStroke")
	cara.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cara.Color = barva
	-- Tmavy obrys jen oddeli prvek od pozadi, barevny (vybrane, vzacnost) smi byt silnejsi
	cara.Thickness = if barva == Styl.INK then math.min(sila, 2) else math.min(sila, 3)
	cara.Parent = prvek
	return cara
end

-- Tmavsi pruh dole (px z vysky prvku). Barvi jen pozadi prvku, proto text a obrazky lezi v jeho detech.
function Styl.okraj(prvek: GuiObject, vyska: number, px: number)
	local kde = math.clamp(1 - px / vyska, 0.02, 0.99)
	local dole = Color3.fromRGB(222, 222, 230)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(kde, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(kde + 0.002, dole),
		ColorSequenceKeypoint.new(1, dole),
	})
	g.Parent = prvek
end

function Styl.ram(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3?, polomer: number?): Frame
	local f = Instance.new("Frame")
	f.Name = jmeno
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BorderSizePixel = 0
	if barva then
		f.BackgroundColor3 = barva
	else
		f.BackgroundTransparency = 1
	end
	if polomer then
		Styl.zaoblit(f, polomer)
	end
	f.Parent = rodic
	return f
end

-- Text v ramecku. Kdyz se nevejde, zmensi se.
function Styl.text(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, velikost: number, barva: Color3?, zarovnani: Enum.TextXAlignment?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = jmeno
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	t.FontFace = Styl.pismo(velikost)
	t.TextSize = velikost
	t.TextColor3 = barva or Styl.KREM
	t.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
	t.Text = ""
	Obrazky.limit(t, if velikost <= DROBNE then velikost + 2 else velikost) -- drobne pismo je opticky mensi
	t.Parent = rodic
	return t
end

-- Text, ktery si sirku urci sam (do rady vedle obrazku)
function Styl.volnyText(rodic: Instance, jmeno: string, vyska: number, velikost: number, barva: Color3?, poradi: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = jmeno
	t.BackgroundTransparency = 1
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, vyska)
	t.FontFace = Styl.pismo(velikost)
	t.TextSize = if velikost <= DROBNE then velikost + 1 else velikost
	t.TextColor3 = barva or Styl.KREM
	t.LayoutOrder = poradi or 0
	t.Text = ""
	t.Parent = rodic
	return t
end

-- Vodorovna rada: deti se skladaji vedle sebe podle LayoutOrder
function Styl.rada(prvek: GuiObject, mezera: number, zarovnani: Enum.HorizontalAlignment?)
	local r = Instance.new("UIListLayout")
	r.FillDirection = Enum.FillDirection.Horizontal
	r.HorizontalAlignment = zarovnani or Enum.HorizontalAlignment.Center
	r.VerticalAlignment = Enum.VerticalAlignment.Center
	r.SortOrder = Enum.SortOrder.LayoutOrder
	r.Padding = UDim.new(0, mezera)
	r.Parent = prvek
end

function Styl.znak(rodic: GuiObject, klic: string, velikost: number, poradi: number?): Frame
	local f = Obrazky.ikona(rodic, klic, UDim2.fromOffset(0, 0), velikost)
	f.AnchorPoint = Vector2.zero -- misto mu urcuje rada
	f.LayoutOrder = poradi or 0
	return f
end

-- Stitek s obrazkem a cislem (zlato, jidlo, vlastnosti mazlicka)
function Styl.cip(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3, klic: string, velikost: number): TextLabel
	local f = Styl.ram(rodic, jmeno, x, y, w, h, barva, 9)
	Styl.rada(f, 5)
	Styl.znak(f, klic, h - 8, 1)
	return Styl.volnyText(f, "Value", h, velikost, nil, 2)
end

export type Tlacitko = { t: TextButton, napis: TextLabel, znak: Frame?, obtah: UIStroke, obsah: Frame }

-- Dilek na mackani: tmavy obrys, spodni okraj a uprostred obrazek s napisem.
-- Klik a plochu pro prst mu da az prst() okna (client/Okna).
function Styl.tlacitko(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3, velikost: number, klic: string?, znakVelky: number?): Tlacitko
	local t = Instance.new("TextButton")
	t.Name = jmeno
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	t.BackgroundColor3 = barva
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Parent = rodic
	Styl.zaoblit(t, 12)
	Styl.okraj(t, h, 4)
	local obtah = Styl.obtah(t, Styl.INK, 2.5)
	local obsah = Styl.ram(t, "Content", 0, 0, w, h - 4)
	Styl.rada(obsah, 6)
	local znak = if klic then Styl.znak(obsah, klic, znakVelky or 24, 1) else nil
	local napis = Styl.volnyText(obsah, "Caption", h - 4, velikost, nil, 2)
	napis.FontFace = Styl.PISMO
	return { t = t, napis = napis, znak = znak, obtah = obtah, obsah = obsah }
end

function Styl.zapnout(b: Tlacitko, jde: boolean, barva: Color3)
	b.t.Active = jde
	b.t.BackgroundColor3 = if jde then barva else Styl.VYPNUTA
end

-- Nadpis okna: obrazek a jmeno primo na panelu. visi = stitek nad horni hranou (Build).
function Styl.titul(rodic: Instance, klic: string, popis: string, sirka: number, visi: boolean?)
	local f = Styl.ram(rodic, "TitleTile", if visi then 16 else 10, if visi then -30 else 4, sirka, 38, if visi then Styl.PANEL else nil, 12)
	f.ZIndex = 3
	Obrazky.ikona(f, klic, UDim2.fromOffset(24, 19), 28)
	local t = Styl.text(f, "Title", 46, 1, sirka - 50, 36, 23, Styl.KREM, Enum.TextXAlignment.Left)
	t.Text = popis
end

-- Ukotvi prvek za stred, aby pri poskoceni rostl na vsechny strany
function Styl.nastred(prvek: GuiObject)
	prvek.Position += UDim2.fromOffset(prvek.Size.X.Offset / 2, prvek.Size.Y.Offset / 2)
	prvek.AnchorPoint = Vector2.new(0.5, 0.5)
end

-- Prvek poskoci (nakup, vyber): kratke zvetseni a zpet. Meritko si drzi jako dite.
function Styl.poskocit(prvek: GuiObject, od: number, zpozdeni: number?)
	local stare = prvek:FindFirstChild("Pop")
	local m: UIScale
	if stare and stare:IsA("UIScale") then
		m = stare
	else
		m = Instance.new("UIScale")
		m.Name = "Pop"
		m.Parent = prvek
	end
	m.Scale = od
	TweenService:Create(m, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, zpozdeni or 0), { Scale = 1 }):Play()
end

-- Napis, ktery vyleti nahoru a zmizi ("+20 XP")
function Styl.vyletet(rodic: Instance, x: number, y: number, popis: string, barva: Color3)
	local t = Styl.volnyText(rodic, "Gain", 24, 20, barva)
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromOffset(x, y)
	t.ZIndex = 8
	t.TextStrokeColor3 = Styl.INK
	t.TextStrokeTransparency = 0.2
	t.Text = popis
	TweenService:Create(t, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x, y - 30) }):Play()
	TweenService:Create(t, TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.55), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		t:Destroy()
	end)
end

-- Kratky zapis do uzkych mist: 122600 = 122.6k
function Styl.kratce(cislo: number): string
	if cislo < 10000 then
		return Styl.sCarkami(cislo)
	end
	local delit, znak = 1000, "k"
	if cislo >= 1000000 then
		delit, znak = 1000000, "M"
	end
	return (string.gsub(string.format("%.1f", math.floor(cislo / delit * 10) / 10), "%.0$", "")) .. znak
end

-- 1234567 -> "1,234,567"
function Styl.sCarkami(cislo: number): string
	local vysledek = tostring(math.floor(cislo))
	while true do
		local novy, pocet = string.gsub(vysledek, "^(%d+)(%d%d%d)", "%1,%2")
		vysledek = novy
		if pocet == 0 then
			return vysledek
		end
	end
end

return Styl
