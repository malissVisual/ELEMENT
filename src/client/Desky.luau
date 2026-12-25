--!strict
-- Zaklad noveho vzhledu oken (25. 12., navrh builds/navrh-ui): plne barvy, seriznute rohy, tlusta spodni hrana
-- a tmavy obrys. Zadna zare ani prechody. Pouziva ho Build, My Pets, Battle a hlavni obrazovka, ostatni okna kresli stejny vzhled pres Styl.deska.
-- Vsechno se kresli na platno s pevnymi body navrhu (1600 x 900). Polohy jsou v podilech rodice, takze se pri
-- zmene okna prepocitaji samy; pismo, obrysy a seriznuti, ktere se meri v pixelech, srovna Desky.meritko.
-- Deska je jeden bily obrazek (ObrazkyOken.DESKA) pres 9-slice, naskladany v nekolika barvach na sebe.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Obrazky = require(script.Parent.Obrazky)
local ObrazkyOken = require(script.Parent.ObrazkyOken)
local Pruzina = require(script.Parent.Pruzina)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local Desky = {}

local PISMO = Font.new("rbxasset://fonts/families/LuckiestGuy.json")
local DROBNE = Font.new("rbxasset://fonts/families/TitilliumWeb.json", Enum.FontWeight.Bold)
local RADEK_DROBNEHO = 1.521 -- vyska radku TitilliumWeb ku velikosti pisma
local NEJMENSI = 12 -- px: drobny text se na telefonu nezmensi pod tuhle velikost (nejvys o ctvrtinu)
local PRST = 44 -- px, nejmensi plocha pro prst
local OBRYS = 3.5 -- obrys pismen
local HRANA = 4.5 -- svetly a tmavy prouzek po obvodu lice
local BILA = Color3.new(1, 1, 1)
local CERNA = Color3.new(0, 0, 0)

-- Barvy, ktere nejsou podle zivlu
Desky.ZLATA = Color3.fromHex("FFB71F") -- hlavni akce a vybrany druh stavby
Desky.CERVENA = Color3.fromHex("E23A35") -- krizek
Desky.VYPNUTA = Color3.fromHex("5C5670") -- zamcene nebo ted nejde
Desky.CHYBI = Color3.fromHex("FF9A94") -- cena, na kterou hrac nema

-- Barvy okna podle zivlu: obrys, okno, zapustena plocha, tlacitko, velka deska a jeji spodek
export type Barvy = { obrys: Color3, okno: Color3, jamka: Color3, tlacitko: Color3, deska: Color3, spodek: Color3 }
local function barvy(obrys: string, okno: string, jamka: string, tlacitko: string, deska: string, spodek: string): Barvy
	local hex = Color3.fromHex
	return { obrys = hex(obrys), okno = hex(okno), jamka = hex(jamka), tlacitko = hex(tlacitko), deska = hex(deska), spodek = hex(spodek) }
end
Desky.ZIVLY = {
	Ohen = barvy("2A0A0C", "7A231B", "531513", "E2571F", "C9431D", "9C2C17"),
	Voda = barvy("061A3A", "1B5B9E", "123F75", "2596E8", "2F9BE0", "1C6FB4"),
	Zeme = barvy("0C2410", "2B6324", "1C4519", "4FA634", "4C9A35", "35732A"),
	Vzduch = barvy("12283F", "3F709C", "2A5073", "6FB0E6", "86BFEC", "5F98C8"),
} :: { [string]: Barvy }
Desky.DLAZDICE_ZIVLU = {
	Ohen = Color3.fromHex("E2571F"), Voda = Color3.fromHex("2596E8"), Zeme = Color3.fromHex("4FA634"), Vzduch = Color3.fromHex("8CC4F0"),
} :: { [string]: Color3 }

------------------------------------------------------------------------
-- Platno
------------------------------------------------------------------------

export type Platno = {
	f: Frame,
	w: number,
	h: number,
	m: number, -- kolik px ma bod navrhu
	obrys: Color3,
	mery: { () -> () }, -- co se meri v pixelech
	obrysy: { (barva: Color3) -> () },
}

-- Silne klice: slabe by Roblox smazal, i kdyz prvek dal visi na obrazovce. Okna vznikaji jen jednou.
local rozmery: { [Instance]: Vector2 } = {}

-- Poloha a velikost v bodech navrhu, pocatek je levy horni roh rodice
function Desky.dat(prvek: GuiObject, x: number, y: number, w: number, h: number)
	local r = rozmery[prvek.Parent :: Instance] or Vector2.one
	rozmery[prvek] = Vector2.new(w, h)
	prvek.Position = UDim2.fromScale(x / r.X, y / r.Y)
	prvek.Size = UDim2.fromScale(w / r.X, h / r.Y)
end

function Desky.platno(rodic: Instance, jmeno: string, w: number, h: number): Platno
	local f = Instance.new("Frame")
	f.Name = jmeno
	f.BackgroundTransparency = 1
	f.Parent = rodic
	rozmery[f] = Vector2.new(w, h)
	return { f = f, w = w, h = h, m = 1, obrys = CERNA, mery = {}, obrysy = {} }
end

function Desky.meritko(p: Platno, m: number)
	p.m = m
	p.f.Size = UDim2.fromOffset(p.w * m, p.h * m)
	for _, zmerit in p.mery do
		zmerit()
	end
end

-- Tmavy obrys desek i pismen (podle zivlu okna)
function Desky.obarvitObrysy(p: Platno, barva: Color3)
	if p.obrys ~= barva then
		p.obrys = barva
		for _, obarvit in p.obrysy do
			obarvit(barva)
		end
	end
end

local function vPixelech(p: Platno, zmerit: () -> ())
	table.insert(p.mery, zmerit)
	zmerit()
end

function Desky.ram(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = jmeno
	f.BorderSizePixel = 0
	if barva then
		f.BackgroundColor3 = barva
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = rodic
	Desky.dat(f, x, y, w, h)
	return f
end

------------------------------------------------------------------------
-- Desky
------------------------------------------------------------------------

-- Jedna jednobarevna vrstva se seriznutymi rohy. Bez obrazku je to obycejny ram.
type Vrstva = { f: ImageLabel, rez: number, srovnat: () -> () }

local function vrstva(p: Platno, rodic: Instance, jmeno: string, z: number): Vrstva
	local f = Instance.new("ImageLabel")
	f.Name = jmeno
	f.BorderSizePixel = 0
	f.ZIndex = z
	if ObrazkyOken.DESKA ~= "" then
		f.BackgroundTransparency = 1
		f.Image = ObrazkyOken.DESKA
		f.ScaleType = Enum.ScaleType.Slice
		f.SliceCenter = ObrazkyOken.STRED
	end
	f.Parent = rodic
	local v: Vrstva = { f = f, rez = 1, srovnat = function() end }
	v.srovnat = function()
		f.SliceScale = math.max(0.01, v.rez * p.m / ObrazkyOken.REZ)
	end
	vPixelech(p, v.srovnat)
	return v
end

local function obarvit(v: Vrstva, barva: Color3)
	v.f.ImageColor3 = barva
	v.f.BackgroundColor3 = barva
end

local function polozit(v: Vrstva, x: number, y: number, w: number, h: number, rez: number)
	Desky.dat(v.f, x, y, w, h)
	v.rez = rez
	v.srovnat()
end

-- Rovnobezna cara o `o` bodu dovnitr ma seriznuti kratsi o tolik nasobku `o`
local ZKRACENI = 2 - math.sqrt(2)

export type Deska = {
	t: Frame, -- cela deska bez spodni hrany
	hit: TextButton?, -- plocha pro mys, prst i ovladac (Desky.klik)
	lic: Frame, -- sem patri obsah (ZIndex od 5): pri stisku se zamackne s licem
	srovnat: () -> (),
	w: number,
	h: number,
	rez: number,
	hloubka: number, -- tlusta spodni hrana
	barva: Color3,
	lesk: number, -- jak svetla je horni hrana
	vybrana: boolean, -- bily obrys
	zamacknuta: boolean, -- zustava dole (vybrany zivel)
	dole: boolean, -- prave ji nekdo drzi
	nad: boolean, -- je na ni mys nebo vyber ovladace
	tlak: Pruzina.Pruzina, -- jak hluboko je lic: 0 nahore, 1 = az dole na spodni hrane
}

function Desky.deska(p: Platno, rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3, rez: number, hloubka: number, lesk: number?, silaObrysu: number?): Deska
	local t = Desky.ram(rodic, jmeno, x, y, w, h)
	local ob = silaObrysu or 4
	local obrys, strana = vrstva(p, t, "Outline", 1), vrstva(p, t, "Side", 2)
	local lic = Desky.ram(t, "Face", 0, 0, w, h)
	lic.ZIndex = 3
	local bily, svetla, tmava, plocha = vrstva(p, lic, "Selected", 1), vrstva(p, lic, "Light", 2), vrstva(p, lic, "Dark", 3), vrstva(p, lic, "Color", 4)
	obarvit(bily, BILA)
	obarvit(obrys, p.obrys)
	table.insert(p.obrysy, function(c: Color3)
		obarvit(obrys, c)
	end)
	local d: Deska
	-- Jen posune lic a spodni hranu, vola se kazdy snimek behem stisku
	local function posunout(tlak: number)
		local posun = d.hloubka * math.min(tlak, 1)
		local telo = d.h + d.hloubka - posun
		Desky.dat(obrys.f, -ob, posun - ob, d.w + 2 * ob, telo + 2 * ob)
		Desky.dat(strana.f, 0, posun, d.w, telo)
		Desky.dat(lic, 0, posun, d.w, d.h)
	end
	d = {
		t = t, lic = lic, srovnat = function() end, w = w, h = h, rez = rez, hloubka = hloubka, barva = barva,
		lesk = lesk or 0.38, vybrana = false, zamacknuta = false, dole = false, nad = false, tlak = Pruzina.nova(0, posunout),
	}
	d.srovnat = function()
		local c, sirka, vyska = d.rez, d.w, d.h
		obrys.rez, strana.rez = c + ob * ZKRACENI, c
		obrys.srovnat()
		strana.srovnat()
		posunout(d.tlak.hodnota)
		local o = if d.vybrana then 4 else 0
		local uvnitr = c - o * ZKRACENI
		bily.f.Visible = d.vybrana
		polozit(bily, -2, -2, sirka + 4, vyska + 4, c + 2 * ZKRACENI)
		polozit(svetla, o, o, sirka - 2 * o, vyska - 2 * o, uvnitr)
		polozit(tmava, o + HRANA, o + HRANA, sirka - 2 * o - HRANA, vyska - 2 * o - HRANA, uvnitr)
		polozit(plocha, o + HRANA, o + HRANA, sirka - 2 * (o + HRANA), vyska - 2 * (o + HRANA), uvnitr - HRANA * ZKRACENI)
		local barvaLice = if d.nad then d.barva:Lerp(BILA, 0.12) else d.barva
		obarvit(strana, d.barva:Lerp(CERNA, 0.42))
		obarvit(svetla, barvaLice:Lerp(BILA, d.lesk))
		obarvit(tmava, barvaLice:Lerp(CERNA, 0.16))
		obarvit(plocha, barvaLice)
		t:SetAttribute("Podklad", d.barva) -- pro tools/ui_kontrola.luau
	end
	d.srovnat()
	return d
end

-- Kam ma lic dojet: stisk je hned dole, pusteni vyskoci s prekmitem, pod mysi se deska trochu zvedne
local function usadit(d: Deska)
	if d.dole then
		d.tlak.k(0.85, 90, 1)
	elseif d.zamacknuta then
		d.tlak.k(1 - 4 / d.hloubka, 45, 0.6)
	else
		d.tlak.k(if d.nad then -0.22 else 0, 38, 0.42)
	end
end

function Desky.podoba(d: Deska, barva: Color3, vybrana: boolean?, zamacknuta: boolean?)
	local v, z = vybrana == true, zamacknuta == true
	if d.barva ~= barva or d.vybrana ~= v or d.zamacknuta ~= z then
		local nove = v and not d.vybrana
		d.barva, d.vybrana, d.zamacknuta = barva, v, z
		d.srovnat()
		usadit(d)
		if nove and not z then
			d.tlak.strc(-14) -- prave vybrana deska nadskoci
		end
	end
end

function Desky.velikost(d: Deska, x: number, y: number, w: number, h: number)
	d.w, d.h = w, h
	Desky.dat(d.t, x, y, w, h)
	d.srovnat()
end

-- Spodni cast lice ma jinou barvu a nad ni je tmava linka (od = kde zacina, podil vysky)
function Desky.dvoubarevna(p: Platno, d: Deska, od: number): (barva: Color3) -> ()
	local pas = Desky.ram(d.lic, "LowerTop", 0, 0, 10, 10, CERNA)
	pas.ZIndex = 4
	local dno = vrstva(p, d.lic, "Lower", 4)
	local linka = Desky.ram(d.lic, "Line", 0, 0, 10, 5, CERNA)
	linka.BackgroundTransparency = 0.45
	linka.ZIndex = 4
	return function(barva: Color3)
		local y = d.h * od
		local w, h = d.w - 2 * HRANA, d.h - HRANA - y
		local rez = d.rez - HRANA * ZKRACENI
		-- Horni kus je rovny obdelnik, dole ma deska svuj seriznuty roh
		Desky.dat(pas, HRANA, y, w, h - rez - 4)
		pas.BackgroundColor3 = barva
		polozit(dno, HRANA, y, w, h, rez)
		obarvit(dno, barva)
		Desky.dat(linka, HRANA, y - 2.5, w, 5)
	end
end

-- Z desky udela tlacitko: klik s plochou aspon 44 px, pri stisku se lic zamackne do hrany.
-- Cvaknuti pri stisku a pusteni hraje Controllers/Zvuky. najeti = navic neco s obsahem pod mysi.
function Desky.klik(p: Platno, d: Deska, akce: () -> (), najeti: ((nad: boolean) -> ())?)
	local plocha = Instance.new("TextButton")
	plocha.Name = "Hit"
	plocha.BackgroundTransparency = 1
	plocha.Text = ""
	plocha.AutoButtonColor = false
	plocha.AnchorPoint = Vector2.new(0.5, 0.5)
	plocha.ZIndex = 20
	plocha.Parent = d.t
	vPixelech(p, function()
		local vyska = d.h + d.hloubka
		plocha.Position = UDim2.fromScale(0.5, vyska / 2 / d.h)
		plocha.Size = UDim2.fromOffset(math.max(d.w * p.m, PRST), math.max(vyska * p.m, PRST))
	end)
	local function stisk(dole: boolean)
		if d.dole ~= dole then
			d.dole = dole
			usadit(d)
		end
	end
	local function ukazat(nad: boolean)
		if d.nad ~= nad then
			d.nad = nad
			d.srovnat()
			usadit(d)
			if najeti then
				najeti(nad)
			end
		end
	end
	plocha.MouseEnter:Connect(function()
		-- Prst na tlacitko nenajizdi, jen ho mackne
		if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then
			ukazat(true)
		end
	end)
	plocha.SelectionGained:Connect(function()
		ukazat(true)
	end)
	plocha.SelectionLost:Connect(function()
		ukazat(false)
	end)
	plocha.MouseButton1Down:Connect(function()
		stisk(true)
	end)
	plocha.MouseButton1Up:Connect(function()
		stisk(false)
	end)
	plocha.MouseLeave:Connect(function()
		stisk(false)
		ukazat(false)
	end)
	plocha.InputEnded:Connect(function(vstup: InputObject)
		if vstup.UserInputType == Enum.UserInputType.Touch then
			stisk(false)
		end
	end)
	plocha.Activated:Connect(akce)
	d.hit = plocha
end

-- Zavrti se a zabruci: tlacitko klepnuti zachytilo, ale ted to nejde
function Desky.cuknout(d: Deska)
	Zvuky.hrat("nejde")
	if not GuiService.ReducedMotionEnabled then
		d.t.Rotation = 2.5
		TweenService:Create(d.t, TweenInfo.new(0.35, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
	end
end

-- Zapustena tmava plocha, obrys ma stejny jako deska
export type Jamka = { f: Frame, nastavit: (x: number, y: number, w: number, h: number, barva: Color3) -> () }

function Desky.jamka(p: Platno, rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3, rez: number): Jamka
	local f = Desky.ram(rodic, jmeno, x, y, w, h)
	local obrys, stin, dno = vrstva(p, f, "Outline", 0), vrstva(p, f, "Shade", 1), vrstva(p, f, "Color", 2)
	obarvit(obrys, p.obrys)
	table.insert(p.obrysy, function(c: Color3)
		obarvit(obrys, c)
	end)
	local function nastavit(nx: number, ny: number, nw: number, nh: number, c: Color3)
		Desky.dat(f, nx, ny, nw, nh)
		polozit(obrys, -4, -4, nw + 8, nh + 8, rez + 4 * ZKRACENI)
		polozit(stin, 0, 0, nw, nh, rez)
		polozit(dno, 3, 3, nw - 3, nh - 3, rez)
		obarvit(stin, c:Lerp(CERNA, 0.28))
		obarvit(dno, c)
		f:SetAttribute("Podklad", c)
	end
	nastavit(x, y, w, h, barva)
	return { f = f, nastavit = nastavit }
end

------------------------------------------------------------------------
-- Pismo, ikony, pruhy
------------------------------------------------------------------------

-- Nadpis, tlacitko nebo cislo s tmavym obrysem. Kdyz se nevejde, zmensi se.
function Desky.napis(p: Platno, rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, velikost: number, zarovnani: Enum.TextXAlignment?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = jmeno
	t.BackgroundTransparency = 1
	t.FontFace = PISMO
	t.TextColor3 = BILA
	t.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
	t.Text = ""
	t.ZIndex = 6
	t.Parent = rodic
	Desky.dat(t, x, y + velikost * 0.06, w, h) -- pismena sedi v radku o kousek vys nez uprostred
	local strop = Obrazky.limit(t, velikost)
	local obrys = Instance.new("UIStroke")
	obrys.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	obrys.LineJoinMode = Enum.LineJoinMode.Round
	obrys.Color = p.obrys
	obrys.Parent = t
	table.insert(p.obrysy, function(c: Color3)
		obrys.Color = c
	end)
	vPixelech(p, function()
		strop.MaxTextSize = math.max(1, math.round(velikost * p.m))
		obrys.Thickness = OBRYS * p.m
	end)
	return t
end

-- Drobny text bez obrysu. radku = na kolik radku se smi zalomit; y, h = kde ma lezet (jeden radek uprostred).
function Desky.drobny(p: Platno, rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, velikost: number, zarovnani: Enum.TextXAlignment?, radku: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = jmeno
	t.BackgroundTransparency = 1
	t.FontFace = DROBNE
	t.TextColor3 = BILA
	t.TextXAlignment = zarovnani or Enum.TextXAlignment.Left
	t.TextWrapped = (radku or 1) > 1
	t.Text = ""
	t.ZIndex = 6
	t.Parent = rodic
	local strop = Obrazky.limit(t, velikost)
	vPixelech(p, function()
		local v = velikost * math.clamp(NEJMENSI / math.max(velikost * p.m, 1), 1, 1.25)
		local vyska = math.max(h, v * RADEK_DROBNEHO * (radku or 1))
		Desky.dat(t, x, y + (h - vyska) / 2, w, vyska)
		strop.MaxTextSize = math.max(1, math.round(v * RADEK_DROBNEHO * p.m))
	end)
	return t
end

-- Ikona ze spolecneho atlasu (client/IkonyAtlas), meni se pres Obrazky.nastav
function Desky.ikona(rodic: GuiObject, klic: string, x: number, y: number, velikost: number): Frame
	local f = Obrazky.ikona(rodic, klic, UDim2.new(), velikost)
	f.AnchorPoint = Vector2.zero
	f.ZIndex = 6
	Desky.dat(f, x, y, velikost, velikost)
	return f
end

-- Sirky znaku LuckiestGuy v tisicinach velikosti, pro vystredeni rady obrazek + cislo
local SIRKY: { [string]: number } = {
	[" "] = 195, ["0"] = 633, ["1"] = 388, ["2"] = 509, ["3"] = 528, ["4"] = 539, ["5"] = 531, ["6"] = 573, ["7"] = 506,
	["8"] = 571, ["9"] = 555, [","] = 223, [":"] = 248, ["/"] = 505, I = 297, L = 452, M = 791, N = 704, W = 908,
}
function Desky.sirka(popis: string, velikost: number): number
	local celkem = 0
	for i = 1, #popis do
		celkem += SIRKY[string.upper(string.sub(popis, i, i))] or 600
	end
	return celkem * velikost / 1000
end

-- Obrazek a cislo vedle sebe, spolu uprostred sirky w. Bez obrazku zustane jen text a naopak.
export type Castka = { f: Frame, nastavit: (klic: string?, popis: string, malo: boolean?) -> () }

function Desky.castka(p: Platno, rodic: Instance, x: number, y: number, w: number, znak: number, velikost: number, vlevo: boolean?): Castka
	local f = Desky.ram(rodic, "Price", x, y, w, znak)
	f.ZIndex = 6
	local ikona = Desky.ikona(f, "Zlato", 0, 0, znak)
	local t = Desky.napis(p, f, "Value", 0, 0, w, znak, velikost, Enum.TextXAlignment.Left)
	local posun = velikost * 0.06
	return {
		f = f,
		nastavit = function(klic: string?, popis: string, malo: boolean?)
			ikona.Visible = klic ~= nil
			if klic then
				Obrazky.nastav(ikona, klic)
			end
			t.Text = popis
			t.TextColor3 = if malo then Desky.CHYBI else BILA
			local mezera = if klic and popis ~= "" then znak * 0.12 else 0
			local sIkonou = if klic then znak + mezera else 0
			local text = math.min(Desky.sirka(popis, velikost) + 4, w - sIkonou)
			local od = if vlevo then 0 else (w - sIkonou - text) / 2
			Desky.dat(ikona, od, 0, znak, znak)
			Desky.dat(t, od + sIkonou, posun, math.max(text, 1), znak)
		end,
	}
end

-- Pruh z dilku: plnych z celkem
export type Pruh = { f: Frame, nastavit: (celkem: number, plnych: number, prazdna: Color3) -> () }

function Desky.pruh(rodic: Instance, x: number, y: number, w: number, nejvic: number): Pruh
	local f = Desky.ram(rodic, "Segments", x, y, w, 14)
	f.ZIndex = 6
	local dilky: { Frame } = {}
	for i = 1, nejvic do
		dilky[i] = Desky.ram(f, "Segment_" .. i, 0, 0, 1, 14, CERNA)
		Desky.ram(dilky[i], "Light", 0, 0, 1, 4, Desky.ZLATA:Lerp(BILA, 0.45))
	end
	return {
		f = f,
		nastavit = function(celkem: number, plnych: number, prazdna: Color3)
			local n = math.clamp(celkem, 1, nejvic)
			local s = (w - (n - 1) * 6) / n
			for i, dilek in dilky do
				dilek.Visible = i <= n
				Desky.dat(dilek, (i - 1) * (s + 6), 0, s, 14)
				dilek.BackgroundColor3 = if i <= plnych then Desky.ZLATA else prazdna
				local svetlo = dilek:FindFirstChild("Light") :: Frame
				svetlo.Visible = i <= plnych
			end
		end,
	}
end

-- Vyrez z atlasu staveb do ctverce o strane s
function Desky.vyrez(rodic: Instance, jmeno: string): (ImageLabel, (v: ObrazkyOken.Vyrez, x: number, y: number, s: number) -> ())
	local o = Instance.new("ImageLabel")
	o.Name = jmeno
	o.BackgroundTransparency = 1
	o.ZIndex = 5
	o.Parent = rodic
	return o, function(v: ObrazkyOken.Vyrez, x: number, y: number, s: number)
		o.Image = v.id
		o.ImageRectOffset = v.kde
		o.ImageRectSize = v.velikost
		Desky.dat(o, x, y + v.od * s, s, v.vyska * s)
	end
end

return Desky
