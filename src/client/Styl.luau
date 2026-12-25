--!strict
-- Spolecny vzhled oken a hlavni obrazovky. Od 25. 12. stejny jako client/Desky: plne barvy, seriznute rohy, tmavy
-- obrys, spodni hrana, nadpisy tucnym pismem s obrysem. Zadna zare ani prechody. Desku z prvku udela Styl.deska,
-- vola ji samo tlacitko, karta (Styl.obtah se skryt) a plovouci panel (Styl.stin). Barvu bere z BackgroundColor3.
-- Zlata = hlavni akce a vybrana zalozka, zelena = potvrdit, modra = vedlejsi, cervena = zavrit a chyba.
-- Barvu textu urcuje podklad sam (Styl.citelny): kdo chce hlavni text, pise Styl.TEXT. Rozmery jsou v bodech
-- navrhu (okno 760 x 400), zvetsuje je meritko okna (client/Okna). Nejmensi pismo je 15 bodu.
local TweenService = game:GetService("TweenService")

local Obrazky = require(script.Parent.Obrazky)
local ObrazkyOken = require(script.Parent.ObrazkyOken)

local Styl = {}

local hex = Color3.fromHex
Styl.TEXT = hex("14182A") -- hlavni text; na tmavem podkladu se sam prepne na bily
Styl.TLUMENA = hex("C6DDF7") -- vedlejsi text; na svetlem podkladu sam ztmavne
Styl.BILA = hex("FFFFFF")
Styl.PANEL = hex("1B5B9E") -- okno, lista dole, meny
Styl.VNITREK = hex("123F75") -- plocha v okne
Styl.KARTA = hex("2A72BA")
Styl.VYBRANA = hex("2596E8")
Styl.DRAHA = hex("0A2850") -- draha pruhu, stitek s cislem
Styl.OKRAJ = hex("061A3A") -- tmavy obrys karty v klidu
Styl.VYBER = hex("FFFFFF") -- okraj vybrane karty
Styl.INK = hex("061A3A") -- jen stin, clona pres zamcene a obrys pismen nad svetem
Styl.ZLATA = hex("FFB71F")
Styl.ZELENA = hex("4FA634")
Styl.TYRKYS = hex("1FA9D0")
Styl.CERVENA = hex("E23A35")
Styl.MODRA = hex("2596E8") -- vedlejsi tlacitko
Styl.VYLEPSENI = hex("FFB71F") -- vylepsit
Styl.KRIZEK = hex("E23A35")
Styl.ZALOZKA = hex("FFB71F") -- vybrana zalozka
-- Barva okna podle obrazku v nadpisu a dlazdice dole podle jmena
Styl.AKCENT = {
	Build = hex("F08A2C"), Farma = hex("4FB03C"), Sbirka = hex("7B4FE0"), Hrad = hex("2F8FEA"), Obchod = hex("EBA41A"),
	Souboj = hex("DC3A30"), Passy = hex("E058AC"), Dojo = hex("C9573F"), Krizeni = hex("E0679A"), Pristav = hex("2FA3B5"),
	Plachty = hex("2F8FC4"), Kniha = hex("4F9FB8"), Fajfka = hex("3FA66A"), bobule = hex("C8506E"), Krystal = hex("8A5AD6"),
} :: { [string]: Color3 }
Styl.VYPNUTA = hex("5C5670") -- ustoupi do pozadi, ale napis zustane citelny
Styl.CHYBI = hex("FF9A94") -- cena, na kterou hrac nema
Styl.PISMO = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
Styl.PISMO_DROBNE = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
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
		if prvek.BackgroundTransparency < 0.6 or prvek:GetAttribute("Podklad") then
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
	-- Nadpisy maji obrys, takze jsou citelne vsude. Drobny text se ridi podkladem.
	local barva = if podklad and not (z.velky and podklad ~= Styl.VYPNUTA) then prizpusobit(z.chce, podklad, z.velky)
		elseif z.chce == Styl.TEXT then Styl.BILA else z.chce
	z.pise = true
	t.TextColor3 = barva
	z.pise = false
	if (z.velky or not podklad) and z.stin == nil then
		-- Pismena primo na obrazku nebo nad svetem maji vzdy tmavy obrys
		z.stin = true
		if not t:FindFirstChildOfClass("UIStroke") then
			Styl.obrys(t :: any, if z.velky then 2 else 1.5)
		end
	end
	for _, obrys in t:GetChildren() do
		if obrys:IsA("UIStroke") and obrys.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
			-- Tmava pismena na svetlem podkladu (klavesa E) by se s tmavym obrysem slila
			obrys.Enabled = (z.velky or podklad == nil) and svetlost(barva) > 0.1
		end
	end
	podleOkna(t)
end

-- Tucne pismo ma mala pismena jen jako jinak vysoka velka, takze by slova skakala. Pise se proto cele velkymi.
local function velkymi(t: TextLabel | TextButton)
	if t.FontFace.Family == Styl.PISMO.Family and not t.RichText then
		local velke = string.upper(t.Text)
		if velke ~= t.Text then
			t.Text = velke
		end
	end
end

-- Od ted se barva textu ridi podkladem. TextColor3 se nastavuje dal normalne, tady se jen doladi.
function Styl.citelny(t: TextLabel | TextButton, velikost: number)
	if zapisy[t] then
		return
	end
	local z: Zapis = { chce = t.TextColor3, pise = false, velky = velikost > DROBNE }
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
	local function text()
		velkymi(t)
	end
	t:GetPropertyChangedSignal("Text"):Connect(text)
	t:GetPropertyChangedSignal("FontFace"):Connect(function()
		z.velky = t.FontFace.Family == Styl.PISMO.Family
		velkymi(t)
		naplanovat(t)
	end)
	text()
	naplanovat(t)
end

---------------------------------------------------------------------------------------------------
-- Stavebni kousky
---------------------------------------------------------------------------------------------------

function Styl.pismo(velikost: number): Font
	return if velikost <= DROBNE then Styl.PISMO_DROBNE else Styl.PISMO
end

-- Tvar kazde plochy: seriznuta deska s tmavym obrysem. Zapustena (VNITREK, DRAHA) nema spodni hranu, clona (INK)
-- je jen jedna vrstva. Do vysky 16 nebo s polomerem do 4 je to pruh ci dilek: hranaty, draha pruhu ma obrys.
Styl.ROH, Styl.ROH_OKNA = 5, 5
local OBRYS = 2 -- tloustka obrysu v bodech navrhu, vsude stejna
function Styl.zaoblit(prvek: GuiObject, polomer: number)
	local h, barva = prvek.Size.Y.Offset, prvek.BackgroundColor3
	if polomer <= 4 or (h > 0 and h <= 16) then
		if barva == Styl.DRAHA then
			local cara = Instance.new("UIStroke")
			cara.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			cara.LineJoinMode = Enum.LineJoinMode.Miter
			cara.Color = Styl.OKRAJ
			cara.Thickness = OBRYS
			cara.Parent = prvek
		end
		return
	end
	local zapustena = barva == Styl.VNITREK or barva == Styl.DRAHA or barva == Styl.INK
	Styl.deska(prvek, math.clamp(h * 0.2, 6, 14), if zapustena then 0 else math.clamp(h * 0.09, 3, 6))
end

-- Deska nebo vyrez prvku: funkce, ktera prebarvi jeho obrys (nil = klid)
local desky: { [Instance]: (obrys: Color3?) -> () } = setmetatable({}, { __mode = "k" }) :: any

-- Cedulka ve svete, ktera roste a zmensuje se s tabuli: rovne rohy a obrys v pomeru k jeji vysce.
function Styl.hrany(prvek: GuiObject, podil: number)
	local cara = Instance.new("UIStroke")
	cara.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cara.LineJoinMode = Enum.LineJoinMode.Miter
	cara.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	cara.Color = Styl.OKRAJ
	cara.Thickness = podil
	cara.Parent = prvek
end

-- Jeviste 3D sceny nebo portret: obsah je oriznuty, proto obrys a seriznute rohy lezi nad nim jako dva obrazky.
-- Rohy maji barvu toho, co je pod jevistem.
function Styl.vyrez(prvek: GuiObject)
	prvek.ClipsDescendants = true
	local function vrstva(jmeno: string, obrazek: string, z: number): ImageLabel
		local f = Instance.new("ImageLabel")
		f.Name = jmeno
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromScale(1, 1)
		f.Image = obrazek
		f.ScaleType = Enum.ScaleType.Slice
		f.SliceCenter = ObrazkyOken.RAMEC_STRED
		f.SliceScale = OBRYS / ObrazkyOken.RAMEC_SILA
		f.ZIndex = z
		f.Parent = prvek
		return f
	end
	local rohy = vrstva("StageCorners", ObrazkyOken.ROHY, 18)
	local ramec = vrstva("StageOutline", ObrazkyOken.RAMEC, 19)
	ramec.ImageColor3 = Styl.OKRAJ
	desky[prvek] = function(barva: Color3?) -- vyber (Styl.obtah) jen prebarvi obrys
		ramec.ImageColor3 = barva or Styl.OKRAJ
	end
	local hlidany: RBXScriptConnection? = nil
	local function podJevistem()
		if hlidany then
			hlidany:Disconnect()
			hlidany = nil
		end
		local p = prvek.Parent
		while p and p:IsA("GuiObject") do
			local deska = p
			local barva = deska:GetAttribute("Podklad")
			if typeof(barva) == "Color3" then
				rohy.ImageColor3 = barva
				hlidany = deska:GetAttributeChangedSignal("Podklad"):Connect(podJevistem)
				return
			end
			p = deska.Parent
		end
		rohy.ImageColor3 = Styl.PANEL
	end
	prvek.AncestryChanged:Connect(podJevistem)
	podJevistem()
end

local CERNA = Color3.new(0, 0, 0)

-- Z prvku udela seriznutou desku s tmavym obrysem a spodni hranou. Prvek sam je pruhledny (vrstvy jsou jeho deti
-- pod nim), barvu a pruhlednost ale vsichni dal nastavuji na nem. Rozmer se nemeni, hrana je uvnitr vysky.
-- Vrstvy lezi ve slozce, aby si jich nevsimlo UIListLayout prvku. Vraci funkci pro barvu obrysu (vybrana), nil = klid.
function Styl.deska(prvek: GuiObject, rez: number, hrana: number): (obrys: Color3?) -> ()
	local hotova = desky[prvek]
	if hotova then
		return hotova
	end
	local slozka = Instance.new("Folder")
	slozka.Name = "Plate"
	slozka.Parent = prvek
	type Vrstva = { f: ImageLabel, vlevo: number, nahore: number, vpravo: number, dole: number }
	local vrstvy: { Vrstva } = {}
	-- Vnitrni okraje prvku (UIPadding) by vrstvy stahly dovnitr
	local function rozlozit()
		local o = prvek:FindFirstChildOfClass("UIPadding")
		local l, n, r, d = 0, 0, 0, 0
		if o then
			l, n, r, d = o.PaddingLeft.Offset, o.PaddingTop.Offset, o.PaddingRight.Offset, o.PaddingBottom.Offset
		end
		for _, v in vrstvy do
			v.f.Position = UDim2.fromOffset(v.vlevo - l, v.nahore - n)
			v.f.Size = UDim2.new(1, l + r - v.vlevo - v.vpravo, 1, n + d - v.nahore - v.dole)
		end
	end
	local function vrstva(jmeno: string, z: number, vlevo: number, nahore: number, vpravo: number, dole: number, uber: number): Vrstva
		local f = Instance.new("ImageLabel")
		f.Name = jmeno
		f.BackgroundTransparency = 1
		f.Image = ObrazkyOken.DESKA
		f.ScaleType = Enum.ScaleType.Slice
		f.SliceCenter = ObrazkyOken.STRED
		f.SliceScale = math.max(rez - uber, 1) / ObrazkyOken.REZ
		f.ZIndex = z
		f.Parent = slozka
		local v = { f = f, vlevo = vlevo, nahore = nahore, vpravo = vpravo, dole = dole }
		table.insert(vrstvy, v)
		return v
	end
	local clona = prvek.BackgroundColor3 == Styl.INK
	local obrys = vrstva("PlateOutline", -5, -OBRYS, -OBRYS, -OBRYS, -OBRYS, -1.2)
	local strana = vrstva("PlateSide", -4, 0, 0, 0, 0, 0)
	local svetla = vrstva("PlateLight", -3, 0, 0, 0, hrana, 0)
	local lic = vrstva("PlateFace", -2, 2, 2, 0, hrana, 1.2)
	rozlozit()
	prvek.ChildAdded:Connect(function(dite: Instance)
		if dite:IsA("UIPadding") then
			rozlozit()
		end
	end)
	local vybrana: Color3? = nil
	local function obarvit()
		local c = prvek.BackgroundColor3
		local ploche = c == Styl.VYPNUTA
		obrys.f.ImageColor3 = vybrana or Styl.OKRAJ
		strana.f.ImageColor3 = c:Lerp(CERNA, 0.42)
		-- Zapustena plocha ma nahore stin misto svetla
		svetla.f.ImageColor3 = if hrana == 0 then c:Lerp(CERNA, 0.28) else c:Lerp(Styl.BILA, if ploche then 0.12 else 0.34)
		lic.f.ImageColor3 = c
		prvek:SetAttribute("Podklad", c)
	end
	local function pruhlednost()
		local v = prvek.BackgroundTransparency
		if v < 1 then
			for _, w in vrstvy do
				-- Pres pruhledne lice by prosvitaly spodni vrstvy, proto je videt jen ono
				w.f.ImageTransparency = if v < 0.1 then 0 elseif w == lic then v else 1
			end
			prvek.BackgroundTransparency = 1
		end
	end
	prvek:GetPropertyChangedSignal("BackgroundColor3"):Connect(obarvit)
	prvek:GetPropertyChangedSignal("BackgroundTransparency"):Connect(pruhlednost)
	obarvit()
	if clona then
		obrys.f.Visible, strana.f.Visible, svetla.f.Visible = false, false, false
		lic.vlevo, lic.nahore = 0, 0
		rozlozit()
	end
	if prvek.BackgroundTransparency >= 1 then
		-- Pruhledny prvek je videt, az kdyz mu nekdo da podklad (Styl.podlozka)
		for _, w in vrstvy do
			w.f.ImageTransparency = 1
		end
	end
	pruhlednost()
	local function oznacit(barva: Color3?)
		vybrana = barva
		local o = if barva then -2 * OBRYS else -OBRYS
		obrys.vlevo, obrys.nahore, obrys.vpravo, obrys.dole = o, o, o, o
		rozlozit()
		obarvit()
	end
	desky[prvek] = oznacit
	return oznacit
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
	cara.Parent = prvek
	if skryt or desky[prvek] then
		-- Tlacitko a karta: misto cary se obarvi obrys desky
		local oznacit = Styl.deska(prvek, math.clamp(prvek.Size.Y.Offset * 0.2, 6, 14), math.clamp(prvek.Size.Y.Offset * 0.09, 3, 6))
		cara.Thickness = 0
		local function podleVyberu()
			local klid = not cara.Enabled or skoro(cara.Color, Styl.OKRAJ) or skoro(cara.Color, Styl.INK)
			oznacit(if klid then nil else cara.Color)
		end
		cara:GetPropertyChangedSignal("Color"):Connect(podleVyberu)
		cara:GetPropertyChangedSignal("Enabled"):Connect(podleVyberu)
		podleVyberu()
		return cara
	end
	local function podleBarvy()
		local klid = skoro(cara.Color, Styl.OKRAJ) or skoro(cara.Color, Styl.INK)
		cara.Thickness = if klid then 1.5 else math.clamp(sila, 2, 3)
	end
	podleBarvy()
	cara:GetPropertyChangedSignal("Color"):Connect(podleBarvy)
	return cara
end

-- Plovouci panel nad svetem nebo okno
function Styl.stin(prvek: GuiObject, sila: number?)
	Styl.deska(prvek, if (sila or 1) > 1 then 24 else 14, if (sila or 1) > 1 then 8 else 5)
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
	local obrys = t:FindFirstChildOfClass("UIStroke")
	if obrys and (strop or zaklad) then
		obrys.Thickness = math.clamp((if strop then strop.zaklad else zaklad) * 0.085, 1.4, 3) * math.max(meritko, 0.7)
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
	-- Vysvetleni na vic radku se cte lip drobnym pismem
	local odstavec = velikost <= 22 and w >= 200 and h >= velikost * 2.3
	t.FontFace = if odstavec then Styl.PISMO_DROBNE else Styl.pismo(velikost)
	t.TextSize = velikost
	t.TextColor3 = barva or Styl.TEXT
	t.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
	t.Text = ""
	local zaklad = if velikost <= DROBNE then velikost + 1 else velikost -- drobne pismo je opticky mensi
	stropy[t] = { limit = Obrazky.limit(t, zaklad), zaklad = zaklad }
	t.Parent = rodic
	Styl.citelny(t, if odstavec then DROBNE else velikost)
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

-- Podlozka nad svetem (lista dole, tlacitka po stranach, pocitadla): vsude stejna, skoro plna, aby byl text citelny.
function Styl.podlozka(prvek: GuiObject)
	prvek.BackgroundColor3 = Styl.PANEL
	prvek.BackgroundTransparency = 0
end

-- Tlacitko: deska a uprostred obrazek s napisem. Barvu bere z pozadi, takze ji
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
	local obtah = Styl.obtah(t, Styl.OKRAJ, 3, true)
	local obsah = Styl.ram(t, "Content", 0, 0, w, h - math.clamp(h * 0.09, 3, 6)) -- nad spodni hranou
	Styl.rada(obsah, 6)
	local krizek = klic == "Krizek" -- krizek je vsude stejne pismeno s obrysem jako v client/Desky
	local znak = if klic and not krizek then Styl.znak(obsah, klic, znakVelky or 24, 1) else nil
	local napis = Styl.volnyText(obsah, "Caption", h, if krizek then math.round(h * 0.52) else velikost, nil, 2)
	napis.FontFace = Styl.PISMO
	if krizek then
		napis.Text = "X"
	end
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

-- Hlavicka okna: deska s obrazkem a nazvem, ktera vlevo nahore precniva pres okno (konci na y 26).
-- Co ma okno nahore (zlato, zalozky, napoveda), ma stred y 4.
function Styl.hlavicka(panel: GuiObject, _sirka: number, klic: string, popis: string, sirkaTitulu: number)
	local f = Styl.ram(panel, "Header", -18, -42, sirkaTitulu + 26, 62, Styl.MODRA)
	f.ZIndex = 1
	Styl.deska(f, 15, 8)
	Obrazky.ikona(f, klic, UDim2.fromOffset(34, 28), 46)
	local t = Styl.text(f, "Title", 62, 9, sirkaTitulu - 46, 40, 32, nil, Enum.TextXAlignment.Left)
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
