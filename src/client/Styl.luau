--!strict
-- Spolecny vzhled oken a hlavni obrazovky. Od 0.41.0 klidny (autor: "boli me oci, kdyz koukam na to UI"):
-- jedna tmava barva ve trech stupnich, zelena = hlavni akce, zlata = vybrane nebo mena, cervena = chyba.
-- Drobny text ma klidnejsi pismo. Od 0.43.0 vlastni kostkovy styl (autor: "profesionalni, ne obycejne"): nadpis okna je
-- kostkova cedule s vystupky v barve okna (AKCENT), tlacitka jsou plasticka a jejich text ma obrys, karty maji barvu
-- toho, co ukazuji (plodina, zivel). Podklad oken zustava tmavy a klidny. Rozmery jsou v bodech
-- navrhu (okno 760 x 400), zvetsuje je meritko okna (client/Okna). Nejmensi pismo je 15 bodu: na nizkem
-- telefonu (meritko 0,735) to da 11 px.
local TweenService = game:GetService("TweenService")

local Obrazky = require(script.Parent.Obrazky)

local Styl = {}

local hex = Color3.fromHex
-- Tmave modra podle navrhu z Canvy (24. 12.): sytejsi nez drivejsi seda, porad klidna
Styl.INK = hex("0F1730")
Styl.PANEL = hex("18233F")
Styl.VNITREK = hex("202D50")
Styl.KARTA = hex("2B3B66")
Styl.VYBRANA = hex("3B5088")
Styl.KREM = hex("F1F4F8")
Styl.TLUMENA = hex("AAB7D4")
Styl.ZLATA = hex("F5CB62")
Styl.ZELENA = hex("2FB35C")
Styl.TYRKYS = hex("9CD5E2")
Styl.CERVENA = hex("CC5A62")
Styl.MODRA = hex("3F5B92") -- vedlejsi tlacitko: hned vedle hlavniho zeleneho, ale nekrici
Styl.VYLEPSENI = hex("2F7BE8") -- vylepsit
Styl.KRIZEK = hex("DE4B52")
Styl.ZALOZKA = hex("C98A2C") -- vybrana zalozka
-- Barva okna podle obrazku v nadpisu a dlazdice dole podle jmena
Styl.AKCENT = {
	Build = hex("F08A2C"), Farma = hex("4FB03C"), Sbirka = hex("8E5CE0"), Hrad = hex("2F8FEA"), Obchod = hex("F0AE22"),
	Souboj = hex("E0444C"), Passy = hex("E058AC"), Dojo = hex("C9573F"), Krizeni = hex("E0679A"), Pristav = hex("2FA3B5"),
	Plachty = hex("2F8FC4"), Kniha = hex("4F9FB8"), Fajfka = hex("3FA66A"), bobule = hex("C8506E"),
} :: { [string]: Color3 }
Styl.VYPNUTA = hex("414B66")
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
	t.TextSize = if velikost <= DROBNE then velikost + 2 else velikost
	t.TextColor3 = barva or Styl.KREM
	t.LayoutOrder = poradi or 0
	t.Text = ""
	t.Parent = rodic
	return t
end

-- Obrys pismen: text je citelny i na barevne karte
function Styl.obrys(t: TextLabel, sila: number?, barva: Color3?): UIStroke
	local cara = Instance.new("UIStroke")
	cara.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	cara.LineJoinMode = Enum.LineJoinMode.Round
	cara.Color = barva or Styl.INK
	cara.Thickness = sila or 2
	cara.Parent = t
	return cara
end

-- Vystupky kostky na horni hrane prvku: poznavaci znameni nasich nadpisu, krizku a bublin
function Styl.vystupky(prvek: GuiObject, barva: Color3, sirka: number, kolik: number, siroke: number?)
	local krok = sirka / kolik
	local w = siroke or 16
	for i = 1, kolik do
		local v = Styl.ram(prvek, "Stud", krok * (i - 0.5) - w / 2, -6, w, 7, barva:Lerp(Color3.new(1, 1, 1), 0.28), 3)
		Styl.obtah(v, Styl.INK, 2)
	end
end

-- Barevny lem a zar nahore: kazde okno ma svou barvu, podklad zustava tmavy. Vraci funkci, ktera barvu zmeni.
function Styl.lem(panel: GuiObject, polomer: number): (barva: Color3) -> ()
	local zare = Styl.ram(panel, "Glow", 0, 0, 0, 0, Color3.new(1, 1, 1), polomer)
	zare.Size = UDim2.new(1, 0, 0, 130)
	zare.ZIndex = 0
	local slabne = Instance.new("UIGradient")
	slabne.Rotation = 90
	slabne.Transparency = NumberSequence.new(0.68, 1)
	slabne.Parent = zare
	local ram = Styl.ram(panel, "Rim", 5, 5, 0, 0, nil, polomer - 4)
	ram.Size = UDim2.new(1, -10, 1, -12)
	ram.ZIndex = 0
	local cara = Styl.obtah(ram, Styl.KREM, 2)
	return function(barva: Color3)
		zare.BackgroundColor3 = barva
		cara.Color = barva:Lerp(Styl.PANEL, 0.35)
	end
end

-- Nalepka pres roh karty ("BEST!")
function Styl.nalepka(rodic: Instance, x: number, y: number, sirka: number, velikost: number): TextLabel
	local t = Styl.text(rodic, "Sticker", x, y, sirka, velikost + 6, velikost, Styl.ZLATA)
	t.Rotation = 8
	t.ZIndex = 6
	Styl.obrys(t, 2.5)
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

-- Plasticke tlacitko: horni pulka svetlejsi, dole hrana kostky. Barvu bere z pozadi, takze ji staci menit tam.
function Styl.plastika(prvek: GuiObject, vyska: number, hrana: number)
	local pul, dole = 0.5, math.clamp(1 - hrana / vyska, 0.55, 0.98)
	local g = Instance.new("UIGradient")
	g.Name = "Brick"
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(pul, Color3.fromRGB(244, 244, 248)),
		ColorSequenceKeypoint.new(pul + 0.002, Color3.fromRGB(224, 224, 232)),
		ColorSequenceKeypoint.new(dole, Color3.fromRGB(214, 214, 224)),
		ColorSequenceKeypoint.new(dole + 0.002, Color3.fromRGB(142, 142, 160)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(142, 142, 160)),
	})
	g.Parent = prvek
	local lesk = Styl.ram(prvek, "Shine", 8, 4, 0, 3, Color3.new(1, 1, 1), 2)
	lesk.Size = UDim2.new(1, -16, 0, 3)
	lesk.BackgroundTransparency = 0.72
end

-- Kostka s vystupky a hrotem dolu: ikony nad budovami (Controllers/Sber)
function Styl.bublina(rodic: Instance, x: number, y: number, w: number, h: number, barva: Color3): Frame
	local hrot = Styl.ram(rodic, "Pointer", x + w / 2 - 7, y + h - 9, 14, 14, barva:Lerp(Styl.INK, 0.42), 3)
	hrot.Rotation = 45
	Styl.obtah(hrot, Styl.INK, 2)
	local f = Styl.ram(rodic, "Chip", x, y, w, h, barva, 10)
	f.ZIndex = 2
	Styl.vystupky(f, barva, w, math.max(2, math.floor(w / 26)))
	Styl.plastika(f, h, 5)
	Styl.obtah(f, Styl.INK, 2)
	return f
end

-- Dilek na mackani: tmavy obrys, spodni hrana a uprostred obrazek s napisem.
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
	Styl.plastika(t, h, 5)
	local obtah = Styl.obtah(t, Styl.INK, 2.5)
	local obsah = Styl.ram(t, "Content", 0, 0, w, h - 4)
	Styl.rada(obsah, 6)
	local znak = if klic then Styl.znak(obsah, klic, znakVelky or 24, 1) else nil
	local napis = Styl.volnyText(obsah, "Caption", h - 4, velikost, nil, 2)
	napis.FontFace = Styl.PISMO
	Styl.obrys(napis, 1.8)
	return { t = t, napis = napis, znak = znak, obtah = obtah, obsah = obsah }
end

function Styl.zapnout(b: Tlacitko, jde: boolean, barva: Color3)
	b.t.Active = jde
	b.t.BackgroundColor3 = if jde then barva else Styl.VYPNUTA
end

-- Hlavicka okna: kostkovy pruh v barve okna pres celou sirku, o kousek sirsi nez panel (y -20 az 32).
-- Lezi pod ostatnimi prvky panelu. Co ma okno nahore (zlato, zalozky, napoveda), patri na pruh: stred y 4.
function Styl.hlavicka(panel: GuiObject, sirka: number, klic: string, popis: string, sirkaTitulu: number)
	local barva = Styl.AKCENT[klic] or Styl.MODRA
	local f = Styl.ram(panel, "Header", -6, -20, sirka + 12, 52, barva, 14)
	f.ZIndex = 0
	Styl.vystupky(f, barva, sirka + 12, 12, 28)
	Styl.plastika(f, 52, 6)
	Styl.obtah(f, Styl.INK, 2)
	Obrazky.ikona(f, klic, UDim2.fromOffset(36, 23), 40)
	local t = Styl.text(f, "Title", 64, 2, sirkaTitulu - 52, 42, 27, Styl.KREM, Enum.TextXAlignment.Left)
	Styl.obrys(t, 2.5)
	t.Text = popis
end

-- Cedule listy Build: kostka v jeji barve, mirne naklonena pres horni hranu. visi = nad listou.
function Styl.titul(rodic: Instance, klic: string, popis: string, sirka: number, visi: boolean?)
	local barva = Styl.AKCENT[klic] or Styl.MODRA
	local f = Styl.ram(rodic, "TitleTile", if visi then 16 else 10, if visi then -36 else -17, sirka, 44, barva, 11)
	f.Rotation = -1.5
	f.ZIndex = 5
	Styl.vystupky(f, barva, sirka, math.max(2, math.floor(sirka / 34)))
	Styl.plastika(f, 44, 6)
	Styl.obtah(f, Styl.INK, 2)
	Obrazky.ikona(f, klic, UDim2.fromOffset(26, 19), 34)
	local t = Styl.text(f, "Title", 48, 0, sirka - 56, 39, 25, Styl.KREM, Enum.TextXAlignment.Left)
	Styl.obrys(t, 2.5)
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
