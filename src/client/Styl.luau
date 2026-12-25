--!strict
-- Spolecny vzhled oken a hlavni obrazovky. Od 25. 12. "cisty" (navrh 1): tmave modre plochy, jedno pismo,
-- rovna tlacitka s malym zaoblenim, zadne ozdobne ramy. Barvu do oken prinaseji mazlicci a obrazky zivlu.
-- Zelena = hlavni akce, zlata = vybrane a mena, cervena = chyba. Pravidla jsou v docs/Nas styl UI.
-- Barvu textu urcuje podklad sam (Styl.citelny): kdo chce hlavni text, pise Styl.TEXT, a na syte barve
-- nebo nad svetem z nej bude bily. Rozmery jsou v bodech navrhu (okno 760 x 400), zvetsuje je meritko okna
-- (client/Okna). Nejmensi pismo je 15 bodu: na nizkem telefonu (meritko 0,735) to da 11 px.
local TweenService = game:GetService("TweenService")

local Obrazky = require(script.Parent.Obrazky)

local Styl = {}

local hex = Color3.fromHex
Styl.TEXT = hex("14182A") -- hlavni text; na tmavem podkladu se sam prepne na bily
Styl.TLUMENA = hex("AEB6D0") -- vedlejsi text; na svetlem podkladu sam ztmavne
Styl.BILA = hex("FFFFFF")
Styl.PANEL = hex("161B2E") -- okno, lista dole, meny
Styl.VNITREK = hex("101423") -- plocha v okne
Styl.KARTA = hex("252C45")
Styl.VYBRANA = hex("3B4569")
Styl.DRAHA = hex("0C1020") -- draha pruhu, stitek s cislem
Styl.OKRAJ = hex("343D5E") -- klidny okraj karty; zlata patri jen ramu okna a vyberu
Styl.VYBER = hex("FFC83D") -- okraj vybrane karty
Styl.INK = hex("0A0D1A") -- jen stin, clona pres zamcene a obrys pismen nad svetem
Styl.ZLATA = hex("FFC83D")
Styl.ZELENA = hex("2A9F47")
Styl.TYRKYS = hex("1C93BC")
Styl.CERVENA = hex("D8323A")
Styl.MODRA = hex("3B4569") -- vedlejsi tlacitko
Styl.VYLEPSENI = hex("2B70DC") -- vylepsit
Styl.KRIZEK = hex("3B4569")
Styl.ZALOZKA = hex("4A5FC4") -- vybrana zalozka
-- Barva okna podle obrazku v nadpisu a dlazdice dole podle jmena
Styl.AKCENT = {
	Build = hex("F08A2C"), Farma = hex("4FB03C"), Sbirka = hex("7B4FE0"), Hrad = hex("2F8FEA"), Obchod = hex("EBA41A"),
	Souboj = hex("DC3A30"), Passy = hex("E058AC"), Dojo = hex("C9573F"), Krizeni = hex("E0679A"), Pristav = hex("2FA3B5"),
	Plachty = hex("2F8FC4"), Kniha = hex("4F9FB8"), Fajfka = hex("3FA66A"), bobule = hex("C8506E"), Krystal = hex("8A5AD6"),
} :: { [string]: Color3 }
Styl.VYPNUTA = hex("2C334F") -- ustoupi do pozadi, ale napis zustane citelny
Styl.CHYBI = hex("FF8A84") -- cena, na kterou hrac nema
Styl.PISMO = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
Styl.PISMO_DROBNE = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
local DROBNE = 16 -- do teto velikosti je text drobny

---------------------------------------------------------------------------------------------------
-- Citelnost: barva textu podle toho, na cem lezi
---------------------------------------------------------------------------------------------------

local function svetlost(c: Color3): number
	local function slozka(v: number): number
		return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * slozka(c.R) + 0.7152 * slozka(c.G) + 0.0722 * slozka(c.B)
end

function Styl.kontrast(a: Color3, b: Color3): number
	local x, y = svetlost(a), svetlost(b)
	return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
end

-- Bily, nebo tmavy text? Na syte barve bily, na svetle tmavy.
function Styl.naBarve(podklad: Color3): Color3
	return if Styl.kontrast(Styl.BILA, podklad) >= 3 then Styl.BILA else Styl.TEXT
end

local function prizpusobit(chce: Color3, podklad: Color3, velky: boolean): Color3
	local jiste = Styl.naBarve(podklad)
	if chce == Styl.TEXT or chce == Styl.BILA then
		return if podklad == Styl.VYPNUTA then Styl.TLUMENA else jiste
	end
	local potreba = if velky then 3 else 4.5
	for krok = 0, 1, 0.1 do
		local barva = chce:Lerp(jiste, krok)
		if Styl.kontrast(barva, podklad) >= potreba then
			return barva
		end
	end
	return jiste
end

type Zapis = { chce: Color3, pise: boolean, velky: boolean, stin: boolean? }
local zapisy: { [Instance]: Zapis } = setmetatable({}, { __mode = "k" }) :: any
local naPodkladu: { [Instance]: { [Instance]: boolean } } = setmetatable({}, { __mode = "k" }) :: any
local cekaji: { [TextLabel | TextButton]: boolean } = {}
local planovano = false
local vyhodnotit: (t: TextLabel | TextButton) -> ()
local podleOkna: (t: Instance) -> ()

local function naplanovat(t: TextLabel | TextButton)
	cekaji[t] = true
	if planovano then
		return
	end
	planovano = true
	task.defer(function()
		planovano = false
		local davka = cekaji
		cekaji = {}
		for prvek in davka do
			vyhodnotit(prvek)
		end
	end)
end

-- Podklad zmenil barvu nebo prechod: texty na nem se prepocitaji
function Styl.podkladSeZmenil(prvek: Instance)
	for t in naPodkladu[prvek] or {} do
		naplanovat(t :: any)
	end
end

local function hlidat(prvek: GuiObject, t: Instance)
	local texty = naPodkladu[prvek]
	if not texty then
		texty = setmetatable({}, { __mode = "k" }) :: any
		naPodkladu[prvek] = texty
		local function zmena()
			Styl.podkladSeZmenil(prvek)
		end
		prvek:GetPropertyChangedSignal("BackgroundColor3"):Connect(zmena)
		prvek:GetPropertyChangedSignal("BackgroundTransparency"):Connect(zmena)
	end
	texty[t] = true
end

-- Barva pod textem, nil = svet nebo obrazek
local function podTextem(t: TextLabel | TextButton): Color3?
	local prvek: Instance? = t
	while prvek and prvek:IsA("GuiObject") do
		hlidat(prvek, t)
		if prvek:GetAttribute("NaObrazku") then
			return nil
		end
		if prvek.BackgroundTransparency < 0.6 then
			local prechod = prvek:FindFirstChildOfClass("UIGradient")
			if prechod and #prechod.Color.Keypoints >= 2 then
				local body = prechod.Color.Keypoints
				local vyska = math.max(prvek.AbsoluteSize.Y, 1)
				local u = math.clamp((t.AbsolutePosition.Y + t.AbsoluteSize.Y / 2 - prvek.AbsolutePosition.Y) / vyska, 0, 1)
				local barva = if prechod.Name == "Lip" then Styl.BILA else body[1].Value:Lerp(body[#body].Value, u)
				local zaklad = prvek.BackgroundColor3
				return Color3.new(barva.R * zaklad.R, barva.G * zaklad.G, barva.B * zaklad.B)
			end
			return prvek.BackgroundColor3
		end
		if prvek ~= t and prvek:IsA("ViewportFrame") then
			return nil
		end
		prvek = prvek.Parent
	end
	return nil
end

function vyhodnotit(t: TextLabel | TextButton)
	local z = zapisy[t]
	if not z or not t.Parent then
		return
	end
	local podklad = podTextem(t)
	local barva = if podklad then prizpusobit(z.chce, podklad, z.velky) elseif z.chce == Styl.TEXT then Styl.BILA else z.chce
	z.pise = true
	t.TextColor3 = barva
	z.pise = false
	podleOkna(t)
	if not podklad and z.stin == nil then
		-- Pismena primo na obrazku nebo nad svetem maji vzdy tmavy obrys
		z.stin = true
		if not t:FindFirstChildOfClass("UIStroke") then
			Styl.obrys(t :: any, if z.velky then 2 else 1.5)
		end
	end
	for _, obrys in t:GetChildren() do
		if obrys:IsA("UIStroke") and obrys.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			obrys.Enabled = podklad == nil -- obrys potrebuji jen pismena nad svetem
		end
	end
end

-- Od ted se barva textu ridi podkladem. TextColor3 se nastavuje dal normalne, tady se jen doladi.
function Styl.citelny(t: TextLabel | TextButton, velikost: number)
	if zapisy[t] then
		return
	end
	local z: Zapis = { chce = t.TextColor3, pise = false, velky = velikost >= 18 }
	zapisy[t] = z
	t:GetPropertyChangedSignal("TextColor3"):Connect(function()
		-- Kazdy cizi zapis je nova chtena barva, i kdyz se zrovna rovna te doladene
		if not z.pise then
			z.chce = t.TextColor3
			naplanovat(t)
		end
	end)
	t.AncestryChanged:Connect(function()
		naplanovat(t)
	end)
	naplanovat(t)
end

---------------------------------------------------------------------------------------------------
-- Stavebni kousky
---------------------------------------------------------------------------------------------------

function Styl.pismo(velikost: number): Font
	return if velikost <= DROBNE then Styl.PISMO_DROBNE else Styl.PISMO
end

-- Rohy jsou v cele hre stejne: okno 16, vsechno ostatni nejvys 10. Kolecka a tenke pruhy zustavaji kulate.
Styl.ROH, Styl.ROH_OKNA = 10, 16
function Styl.zaoblit(prvek: GuiObject, polomer: number)
	local w, h = prvek.Size.X.Offset, prvek.Size.Y.Offset
	local kulate = (math.abs(w - h) <= 2 and polomer >= w * 0.45) or h <= 16
	local nejvic = if kulate then polomer elseif w >= 300 and h >= 150 then Styl.ROH_OKNA else Styl.ROH
	local roh = prvek:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, math.min(polomer, nejvic))
	roh.Parent = prvek
end

-- Tween na klidovou barvu nemusi skoncit na chlup presne
local function skoro(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.01
end

-- Okraj prvku. V klidu (Styl.OKRAJ) jen vlasova linka, barevny (vybrane, vzacnost) je silny.
-- skryt = v klidu neni videt vubec (tlacitka).
function Styl.obtah(prvek: GuiObject, barva: Color3, sila: number, skryt: boolean?): UIStroke
	local cara = Instance.new("UIStroke")
	cara.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cara.Color = barva
	local function podleBarvy()
		local klid = skoro(cara.Color, Styl.OKRAJ) or skoro(cara.Color, Styl.INK)
		cara.Thickness = if klid then 1.5 else math.clamp(sila, 2, 3)
		if skryt then
			cara.Transparency = if klid then 1 else 0
		end
	end
	podleBarvy()
	cara:GetPropertyChangedSignal("Color"):Connect(podleBarvy)
	cara.Parent = prvek
	return cara
end

-- Mekky stin pod plovoucim prvkem
function Styl.stin(prvek: GuiObject, sila: number?): UIShadow
	local velky = sila or 1
	local s = Instance.new("UIShadow")
	s.Color = Styl.INK
	s.Transparency = if velky > 1 then 0.7 else 0.82
	s.BlurRadius = UDim.new(0, 16 * velky)
	s.Offset = UDim2.fromOffset(0, 5 * velky)
	s.Parent = prvek
	return s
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

-- Pismo roste s oknem: strop velikosti (UITextSizeConstraint) je v pixelech obrazovky a UIScale ho nezvetsi,
-- proto ho podle meritka okna nastavuje Styl.dorovnat. Meritko si okno pamatuje v atributu pro pozdejsi texty.
local MERITKO = "Meritko"
local stropy: { [Instance]: { limit: UITextSizeConstraint, zaklad: number } } = setmetatable({}, { __mode = "k" }) :: any
local volne: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function zvetsit(t: Instance, meritko: number)
	local strop, zaklad = stropy[t], volne[t]
	if strop then
		strop.limit.MaxTextSize = math.round(strop.zaklad * math.max(meritko, 1))
	elseif zaklad then
		-- Text v rade zmensuje meritko okna. Na telefonu se proto dorovna, aby radek mel aspon 15 px.
		(t :: TextLabel).TextSize = zaklad * math.clamp(15 / (zaklad * meritko), 1, 1.25)
	end
end

function podleOkna(t: Instance)
	local p = t.Parent
	while p and p:IsA("GuiObject") do
		local m = p:GetAttribute(MERITKO)
		if typeof(m) == "number" then
			zvetsit(t, m)
			return
		end
		p = p.Parent
	end
end

function Styl.dorovnat(okno: Instance, meritko: number)
	okno:SetAttribute(MERITKO, meritko)
	for t in stropy do
		if t:IsDescendantOf(okno) then
			zvetsit(t, meritko)
		end
	end
	for t in volne do
		if t:IsDescendantOf(okno) then
			zvetsit(t, meritko)
		end
	end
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
	t.TextColor3 = barva or Styl.TEXT
	t.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
	t.Text = ""
	local zaklad = if velikost <= DROBNE then velikost + 1 else velikost -- drobne pismo je opticky mensi
	stropy[t] = { limit = Obrazky.limit(t, zaklad), zaklad = zaklad }
	t.Parent = rodic
	Styl.citelny(t, velikost)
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
	t.TextColor3 = barva or Styl.TEXT
	t.LayoutOrder = poradi or 0
	volne[t] = t.TextSize
	t.Text = ""
	t.Parent = rodic
	Styl.citelny(t, velikost)
	return t
end

-- Obrys pismen nad svetem nebo obrazkem. Na plose okna se sam vypne.
function Styl.obrys(t: TextLabel, sila: number?, barva: Color3?): UIStroke
	local cara = Instance.new("UIStroke")
	cara.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	cara.LineJoinMode = Enum.LineJoinMode.Round
	cara.Color = barva or Styl.INK
	cara.Thickness = math.min(sila or 2, 2)
	cara.Transparency = 0.15
	cara.Parent = t
	Styl.citelny(t, t.TextSize)
	naplanovat(t)
	return cara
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

-- Hlavni tlacitko: barva dolu mirne tmavne. Zadna silna spodni hrana, ta vypadala jako hracka.
local function lem(t: GuiObject)
	local g = Instance.new("UIGradient")
	g.Name = "Lip"
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.84, 0.84, 0.87))
	g.Parent = t
end

-- Podlozka nad svetem (lista dole, tlacitka po stranach, pocitadla): vsude stejna, skoro plna, aby byl text citelny.
function Styl.podlozka(prvek: GuiObject)
	prvek.BackgroundColor3 = Styl.PANEL
	prvek.BackgroundTransparency = 0.06
end

-- Tlacitko: jedna barva, maly roh, tenky svetly okraj nahore a uprostred obrazek s napisem. Barvu bere z pozadi, takze ji
-- staci menit tam. Klik a plochu pro prst mu da az prst() okna (client/Okna).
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
	local polomer = math.clamp(math.floor(h * 0.2), 6, Styl.ROH)
	Styl.zaoblit(t, polomer)
	local lesk = Styl.ram(t, "Shine", polomer, 0, 0, 1.5, Styl.BILA)
	lesk.Size = UDim2.new(1, -2 * polomer, 0, 1.5)
	local function podleStavu()
		lesk.Visible = t.BackgroundTransparency < 0.5 and t.BackgroundColor3 ~= Styl.VYPNUTA
	end
	t:GetPropertyChangedSignal("BackgroundColor3"):Connect(podleStavu)
	t:GetPropertyChangedSignal("BackgroundTransparency"):Connect(podleStavu)
	podleStavu()
	lesk.BackgroundTransparency = 0.78
	-- Pod mysi se okraj rozsviti
	t.MouseEnter:Connect(function()
		lesk.BackgroundTransparency = 0.35
	end)
	t.MouseLeave:Connect(function()
		lesk.BackgroundTransparency = 0.78
	end)
	-- Prechod ma jen hlavni tlacitko. Filtry, zalozky a vedlejsi tlacitka jsou plocha.
	local vedlejsi = barva == Styl.KARTA or barva == Styl.MODRA or barva == Styl.PANEL
	if not vedlejsi then
		lem(t)
		-- Vypnute tlacitko nejde zmacknout, proto je uplne ploche
		local hrana = t:FindFirstChild("Lip") :: UIGradient
		local function podleBarvy()
			hrana.Enabled = t.BackgroundColor3 ~= Styl.VYPNUTA
		end
		t:GetPropertyChangedSignal("BackgroundColor3"):Connect(podleBarvy)
		podleBarvy()
	end
	local obtah = Styl.obtah(t, Styl.OKRAJ, 3, true)
	local obsah = Styl.ram(t, "Content", 0, 0, w, h)
	Styl.rada(obsah, 6)
	local znak = if klic then Styl.znak(obsah, klic, znakVelky or 24, 1) else nil
	local napis = Styl.volnyText(obsah, "Caption", h, velikost, nil, 2)
	napis.FontFace = Styl.PISMO
	-- Bez napisu zustane obrazek presne uprostred
	local function jeNapis()
		napis.Visible = napis.Text ~= ""
	end
	napis:GetPropertyChangedSignal("Text"):Connect(jeNapis)
	jeNapis()
	if znak then
		-- Bily znak (sipka, krizek) ma barvu napisu
		Obrazky.podleTextu(znak, napis)
	end
	return { t = t, napis = napis, znak = znak, obtah = obtah, obsah = obsah }
end

function Styl.zapnout(b: Tlacitko, jde: boolean, barva: Color3)
	b.t.Active = jde
	b.t.BackgroundColor3 = if jde then barva else Styl.VYPNUTA
end

-- Hlavicka okna: velka ikona a nazev primo na plose okna (y -20 az 32), bez pruhu.
-- Lezi pod ostatnimi prvky panelu. Co ma okno nahore (zlato, zalozky, napoveda), ma stred y 4.
function Styl.hlavicka(panel: GuiObject, _sirka: number, klic: string, popis: string, sirkaTitulu: number)
	local f = Styl.ram(panel, "Header", -6, -20, sirkaTitulu + 20, 52)
	f.ZIndex = 1
	Obrazky.ikona(f, klic, UDim2.fromOffset(42, 27), 40)
	local t = Styl.text(f, "Title", 72, 6, sirkaTitulu - 58, 42, 28, nil, Enum.TextXAlignment.Left)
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
	t.Text = popis
	TweenService:Create(t, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x, y - 30) }):Play()
	TweenService:Create(t, TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.55), { TextTransparency = 1 }):Play()
	task.delay(0.55, function()
		-- Tmavy obrys mizi spolu s pismem, jinak by po nem zustala skvrna
		for _, obrys in t:GetChildren() do
			if obrys:IsA("UIStroke") then
				TweenService:Create(obrys, TweenInfo.new(0.25, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
			end
		end
	end)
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

-- Zasoba na stitku okna: cele cislo, od milionu zkracene
function Styl.zasoba(cislo: number): string
	return if cislo >= 1000000 then Styl.kratce(cislo) else Styl.sCarkami(cislo)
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
