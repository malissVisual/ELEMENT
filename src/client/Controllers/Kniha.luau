--!strict
-- Collection Book (napad autora N5d, 20. 12.: "knizku na collection ... v tom collection book nekde v rohu").
-- Kniha se otevira tlacitkem v rohu okna My Pets (Controllers/Mazlicci) a zabere cely panel okna.
-- 24. 12. prekreslena na obrazkovou knihu:
--   obsah       leva strana ctyri prvni druhy a cena za celou sbirku, prava strana sest krizencu
--   druh        vlevo jeviste s mazlickem v krajine jeho zivlu (client/Biom), vpravo vzacnost, zivly,
--               vlastnosti a obrazkovy navod, jak ho ziskat (krizenec = rodic + rodic = vejce)
--   zalozky     obsah a vsechny zivly ze Stavby.ELEMENTY (delsi rada se posouva); zivel vybere jen sve
--               druhy a sipky pak listuji mezi nimi
-- Neobjeveny druh je tmava silueta. Kdyz ma hrac vsechny, kniha zezlatne (jen vzhled, zadna odmena).
-- Druh objeveny od posledniho otevreni ma razitko NEW!, dokud si jeho stranku hrac neotevre.
-- Nic se tu neposila: objevene druhy jsou v profilu (data.objevene) a prijdou se zpravou Stav.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Blackwake = require(ReplicatedStorage.Shared.Blackwake)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Biom = require(script.Parent.Parent.Biom)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Parent.Scenka)
local Styl = require(script.Parent.Parent.Styl)
local Zvuky = require(script.Parent.Zvuky)

local Kniha = {}

-- Co kniha dostane od okna My Pets (Controllers/Mazlicci)
export type Okno = {
	stav: () -> any, -- posledni Stav ze serveru nebo nil
	poStavu: (f: () -> ()) -> (), -- zavolat po kazdem novem stavu
	liny: (rodic: GuiObject, kreslit: () -> (), podpis: (() -> string)?) -> (() -> ()), -- kreslit, jen kdyz je videt
	text: (rodic: Instance, velikost: number, zarovnani: Enum.TextXAlignment?) -> TextLabel,
	tlacitko: (rodic: Instance, popis: string, barva: Color3) -> TextButton,
	prst: (t: GuiButton, akce: () -> (), nejvicDole: number?) -> (), -- klik s plochou pro prst
	zaoblit: (prvek: GuiObject, polomer: number) -> (),
}
export type Stav = {
	habitaty: { { id: number, element: string, uroven: number, o: number } },
	tvorove: { { id: number, druh: string, level: number, xp: number, domov: number } },
	jidlo: number,
	objevene: { [string]: boolean },
}

export type Ovladani = {
	otevrit: (id: string?) -> (), -- nalistuje druh (nil = prvni nove objeveny, jinak obsah)
	objeveno: () -> (number, number), -- kolik druhu hrac objevil a kolik jich je
}

local hex = Color3.fromHex
local PAPIR = hex("FFF6DC")
local PAPIR_TMAVY = hex("F0E0B8")
local PAPIR_OKRAJ = hex("D9C596")
local DESKY = hex("8A4B32")
local HRBET = hex("5E301F")
local ZLATE_DESKY = hex("E8A92E")
local ZLATY_HRBET = hex("A86F14")
local INKOUST = hex("3A2C38")
local SEDY_INKOUST = hex("7D6A5C")
local STIN = hex("0A101E") -- silueta neobjeveneho druhu
local BILA = Color3.new(1, 1, 1)

local VYSKA = 3 -- vyska mazlicka na jevisti (studu)
local FOV = 22
local STRANA_X, STRANA_Y, STRANA_W, STRANA_H = 24, 68, 328, 314 -- leva strana v panelu 760 x 400
local PRAVA_X = 356
local ZALOZKY: { string } = { "Kniha" }
for _, zivel in Stavby.ELEMENTY do
	table.insert(ZALOZKY, zivel)
end
local ZALOZKA_KROK = 62
local KONFET = 14
-- Co druh po klepnuti predvede (PohybMazlicka.nalada) a jak dlouho
local KOUSKY = { { "mava", 1.5 }, { "rev", 0.75 }, { "radost", 1.6 }, { "hraje", 1.6 } } :: { { any } }

-- Nejvyssi hodnoty v sade: prouzky vlastnosti jsou vuci nim
local nejSila, nejZivoty, nejPrijem = 1, 1, 1
for _, id in Druhy.PORADI do
	local d = Druhy.najit(id)
	if d then
		nejSila, nejZivoty, nejPrijem = math.max(nejSila, d.sila), math.max(nejZivoty, d.zivoty), math.max(nejPrijem, d.prijem)
	end
end

local function barvaZivlu(zivel: string): Color3
	return Druhy.BARVY_ELEMENTU[zivel :: Druhy.Element]
end

-- Krizenec prechazi z barvy prvniho zivlu do druheho
local function barvyDruhu(druh: Druhy.Druh): (Color3, Color3)
	return barvaZivlu(druh.elementy[1]), barvaZivlu(druh.elementy[2] or druh.elementy[1])
end

-- Zakladni druh zivlu, tedy rodic do receptu
local function rodicZivlu(zivel: string): Druhy.Druh?
	for _, id in Druhy.PORADI do
		local d = Druhy.najit(id)
		if d and #d.elementy == 1 and d.elementy[1] == zivel then
			return d
		end
	end
	return nil
end

-- Trat Egg Huntu, na ktere se da vejce druhu vyhrat
local function tratDruhu(id: string): string?
	for _, c in Blackwake.COURSES do
		if c.egg == id then
			local text = Texty.BLACKWAKE.courses[c.id]
			return if text then text.title else nil
		end
	end
	return nil
end

local function objeveno(s: Stav?): (number, number)
	local n = 0
	if s then
		for _, id in Druhy.PORADI do
			if s.objevene[id] == true then
				n += 1
			end
		end
	end
	return n, #Druhy.PORADI
end

-- Portret mazlicka; neobjeveny jen jako silueta
local function portret(f: Frame, id: string, znamy: boolean, faze: number)
	Obrazky.portret(f, id, false, faze)
	local pohled = f:FindFirstChildOfClass("ViewportFrame")
	if pohled then
		pohled.ImageColor3 = if znamy then BILA else STIN
	end
end

-- rodic = ramecek v okne My Pets (44, 60, 672 x 326; je videt jen pri otevrene knize).
-- zpet = navrat na seznam mazlicku. nove = druhy objevene od posledniho otevreni (kniha z nej odebira,
-- co hrac videl).
function Kniha.postavit(rodic: Frame, okno: Okno, zpet: () -> (), nove: { [string]: boolean }): Ovladani
	local prst = okno.prst
	-- Kniha kresli v souradnicich celeho panelu (760 x 400)
	local platno = Styl.ram(rodic, "Canvas", -44, -60, 760, 400)

	local strana = 0 -- 0 = obsah, jinak poradi v Druhy.PORADI
	local filtr: string? = nil -- zivel
	local razitko: string? = nil -- druh, ktery ma na otevrene strance NEW!
	local cela = false -- hrac ma vsechny druhy
	local lista = false

	-- Hlavicka: zpet a postup sbirky
	local zpatky = Styl.tlacitko(platno, "Back", 206, -16, 122, 40, Styl.MODRA, 17)
	zpatky.napis.Text = Texty.KNIHA_ZPET
	prst(zpatky.t, zpet)
	local postup = Styl.ram(platno, "Progress", 336, -16, 358, 40, Styl.VNITREK, 12)
	Styl.obtah(postup, Styl.INK, 2)
	local pocitadlo = Styl.text(postup, "Discovered", 14, 1, 290, 22, 18, Styl.KREM, Enum.TextXAlignment.Left)
	Styl.obrys(pocitadlo, 1.8)
	local zlab = Styl.ram(postup, "Track", 14, 23, 292, 12, Styl.INK, 6)
	local vypln = Styl.ram(zlab, "Fill", 0, 0, 0, 12, Styl.ZLATA, 6)
	local cilKoruna = Obrazky.misto(postup, UDim2.fromOffset(333, 20), 34)

	-- Zalozky vykukuji zpod desek. Kdyz se zivly nevejdou, rada se posouva nahoru a dolu.
	local radaZalozek = Instance.new("ScrollingFrame")
	radaZalozek.Name = "Tabs"
	radaZalozek.Position = UDim2.fromOffset(680, 62)
	radaZalozek.Size = UDim2.fromOffset(78, 328)
	radaZalozek.BackgroundTransparency = 1
	radaZalozek.BorderSizePixel = 0
	radaZalozek.ScrollBarThickness = 0
	radaZalozek.ScrollingDirection = Enum.ScrollingDirection.Y
	radaZalozek.CanvasSize = UDim2.fromOffset(0, 14 + #ZALOZKY * ZALOZKA_KROK)
	radaZalozek.Parent = platno
	local zalozky: { { t: TextButton, obtah: UIStroke, barva: Color3 } } = {}
	for i, klic in ZALOZKY do
		local t = Instance.new("TextButton")
		t.Name = "Tab" .. klic
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.Position = UDim2.fromOffset(0, 10 + (i - 1) * ZALOZKA_KROK)
		t.Size = UDim2.fromOffset(62, 56)
		t.Parent = radaZalozek
		Styl.zaoblit(t, 12)
		Styl.plastika(t, 56, 5)
		local obtah = Styl.obtah(t, Styl.INK, 2)
		Obrazky.ikona(t, klic, UDim2.fromOffset(37, 26), 34)
		zalozky[i] = { t = t, obtah = obtah, barva = if i == 1 then Styl.ZALOZKA else barvaZivlu(klic) }
	end

	-- Desky, okraje listu a obe strany
	local desky = Styl.ram(platno, "Cover", 14, 60, 680, 330, DESKY, 16)
	desky.ZIndex = 2
	Styl.obtah(desky, Styl.INK, 3)
	local hrbet = Styl.ram(desky, "Spine", 330, 0, 20, 330, HRBET)
	local rohy: { Frame } = {}
	for _, x in { 0, 660 } do
		for _, y in { 0, 310 } do
			local roh = Styl.ram(desky, "Corner", x, y, 20, 20, ZLATE_DESKY, 8)
			table.insert(rohy, roh)
		end
	end
	for i = 2, 1, -1 do -- naznak dalsich listu pod vrchnim
		Styl.ram(desky, "Leaves", STRANA_X - 14 - i * 2, STRANA_Y - 60 + i * 2, STRANA_W, STRANA_H, if i == 2 then PAPIR_OKRAJ else PAPIR_TMAVY, 8)
		Styl.ram(desky, "Leaves", PRAVA_X - 14 + i * 2, STRANA_Y - 60 + i * 2, STRANA_W, STRANA_H, if i == 2 then PAPIR_OKRAJ else PAPIR_TMAVY, 8)
	end
	local function papir(jmeno: string, vlevo: boolean): Frame
		local f = Styl.ram(platno, jmeno, if vlevo then STRANA_X else PRAVA_X, STRANA_Y, STRANA_W, STRANA_H, BILA, 8)
		f.ZIndex = 3
		f.ClipsDescendants = true
		-- Papir tmavne ke hrbetu
		local g = Instance.new("UIGradient")
		g.Color = if vlevo
			then ColorSequence.new({ ColorSequenceKeypoint.new(0, PAPIR), ColorSequenceKeypoint.new(0.9, PAPIR), ColorSequenceKeypoint.new(1, PAPIR_OKRAJ) })
			else ColorSequence.new({ ColorSequenceKeypoint.new(0, PAPIR_OKRAJ), ColorSequenceKeypoint.new(0.1, PAPIR), ColorSequenceKeypoint.new(1, PAPIR) })
		g.Parent = f
		return f
	end
	local leva, prava = papir("PageLeft", true), papir("PageRight", false)
	local obsahL = Styl.ram(leva, "Contents", 0, 0, STRANA_W, STRANA_H)
	local obsahP = Styl.ram(prava, "Contents", 0, 0, STRANA_W, STRANA_H)
	local druhL = Styl.ram(leva, "Species", 0, 0, STRANA_W, STRANA_H)
	local druhP = Styl.ram(prava, "Species", 0, 0, STRANA_W, STRANA_H)

	local jit: (cil: number) -> () -- otoci list na jinou stranku

	local function stitekNovy(rodicStitku: Instance, x: number, y: number, w: number): Frame
		local f = Styl.ram(rodicStitku, "New", x, y, w, 24, Styl.ZLATA, 8)
		f.ZIndex = 8
		f.Rotation = -8
		Styl.obtah(f, Styl.INK, 2)
		Styl.text(f, "Text", 3, 1, w - 6, 22, 16, Styl.INK).Text = Texty.KNIHA_NOVY
		f.Visible = false
		return f
	end

	---------------------------------------------------------------------------------------------
	-- Obsah
	type Karta = { id: string, t: TextButton, obrazek: Frame, jmeno: TextLabel, okraj: UIStroke, novy: Frame, zavoj: Frame }
	local karty: { Karta } = {}
	local function karta(rodicKarty: GuiObject, poradi: number, x: number, y: number, w: number, h: number, naLezato: boolean)
		local id = Druhy.PORADI[poradi]
		local druh = if id then Druhy.najit(id) else nil
		if not druh then
			return
		end
		local t = Instance.new("TextButton")
		t.Name = "Card_" .. id
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.Position = UDim2.fromOffset(x, y)
		t.Size = UDim2.fromOffset(w, h)
		t.Parent = rodicKarty
		Styl.zaoblit(t, 12)
		local okraj = Styl.obtah(t, Krizeni.popis(id).barva, 3)
		local obrazek: Frame
		local jmeno: TextLabel
		if naLezato then
			obrazek = Obrazky.misto(t, UDim2.fromOffset(42, h / 2), 76)
			jmeno = Styl.text(t, "Name", 76, 12, w - 80, 28, 18, Styl.KREM)
			Obrazky.ikona(t, druh.elementy[1], UDim2.fromOffset(78 + (w - 84) / 2, 56), 26)
		else
			obrazek = Obrazky.misto(t, UDim2.fromOffset(w / 2, 46), 84)
			jmeno = Styl.text(t, "Name", 4, 85, w - 8, 23, 18, Styl.KREM)
			for i, zivel in druh.elementy do
				Obrazky.ikona(t, zivel, UDim2.fromOffset(w / 2 + (i - 1.5) * 26, 119), 21)
			end
		end
		Styl.obrys(jmeno, 2, INKOUST)
		local zavoj = Styl.ram(t, "Veil", 0, 0, w, h, PAPIR, 12)
		zavoj.BackgroundTransparency = 0.25
		zavoj.ZIndex = 6
		zavoj.Visible = false
		Styl.nastred(t) -- pri otevreni knihy karty poskoci
		table.insert(karty, { id = id, t = t, obrazek = obrazek, jmeno = jmeno, okraj = okraj, novy = stitekNovy(t, w - 58, -5, 62), zavoj = zavoj })
		prst(t, function()
			if filtr and not table.find(druh.elementy, filtr :: any) then
				filtr = nil -- jiny zivel: listuje se zase vsim
			end
			jit(poradi)
		end)
	end
	Styl.text(obsahL, "Title", 10, 5, 308, 24, 19, SEDY_INKOUST).Text = Texty.KNIHA_PRVNI
	Styl.text(obsahP, "Title", 10, 5, 308, 24, 19, SEDY_INKOUST).Text = Texty.KNIHA_KRIZENCI
	-- Mrizky se posouvaji, az jim nebude stacit misto na strance (ctyri zakladni druhy a sest krizencu se vejdou)
	local function mrizka(rodicMrizky: Frame, vyska: number): ScrollingFrame
		local s = Instance.new("ScrollingFrame")
		s.Name = "Cards"
		s.Position = UDim2.fromOffset(0, 26)
		s.Size = UDim2.fromOffset(STRANA_W, vyska)
		s.BackgroundTransparency = 1
		s.BorderSizePixel = 0
		s.ScrollBarThickness = 5
		s.ScrollBarImageColor3 = SEDY_INKOUST
		s.ScrollingDirection = Enum.ScrollingDirection.Y
		s.Parent = rodicMrizky
		return s
	end
	local zakladni, krizenci = mrizka(obsahL, 189), mrizka(obsahP, STRANA_H - 26)
	local zakladnich, krizencu = 0, 0
	for i, id in Druhy.PORADI do
		local d = Druhy.najit(id)
		if d and #d.elementy == 1 then
			karta(zakladni, i, 10 + zakladnich % 2 * 157, 8 + zakladnich // 2 * 92, 151, 84, true)
			zakladnich += 1
		elseif d then
			karta(krizenci, i, 9 + krizencu % 3 * 106, 8 + krizencu // 3 * 140, 98, 132, false)
			krizencu += 1
		end
	end
	zakladni.CanvasSize = UDim2.fromOffset(0, 4 + math.ceil(zakladnich / 2) * 92)
	krizenci.CanvasSize = UDim2.fromOffset(0, 4 + math.ceil(krizencu / 3) * 140)

	-- Cena za celou sbirku: kniha zezlatne
	local cena = Styl.ram(obsahL, "GoldenBook", 10, 218, 308, 88, hex("4A3226"), 14)
	local cenaOkraj = Styl.obtah(cena, HRBET, 3)
	local paprsky = Styl.ram(cena, "Rays", 46, 44, 0, 0)
	for i = 0, 5 do
		local p = Styl.ram(paprsky, "Ray", 0, 0, 11, 82, Styl.ZLATA)
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Rotation = i * 30
		p.BackgroundTransparency = 0.75
	end
	local koruna = Obrazky.misto(cena, UDim2.fromOffset(46, 44), 60)
	local cenaNadpis = Styl.text(cena, "Title", 90, 5, 208, 26, 22, Styl.ZLATA, Enum.TextXAlignment.Left)
	Styl.obrys(cenaNadpis, 2)
	cenaNadpis.Text = Texty.KNIHA_ZLATA
	local cenaPopis = Styl.text(cena, "Info", 90, 30, 208, 34, 15, Styl.KREM, Enum.TextXAlignment.Left)
	cenaPopis.TextWrapped = true
	local tecky: { Frame } = {}
	local krokTecky = math.min(20, 208 / #Druhy.PORADI)
	for i = 1, #Druhy.PORADI do
		tecky[i] = Styl.ram(cena, "Pip", 90 + (i - 1) * krokTecky, 68, math.max(krokTecky - 6, 3), 12, HRBET, 5)
	end
	local konfety: { Frame } = {}
	local barvyKonfet = { Styl.ZLATA, Styl.CERVENA, Styl.TYRKYS, Styl.ZELENA, Styl.MODRA }
	for i = 1, KONFET do
		local k = Styl.ram(if i % 2 == 0 then obsahL else obsahP, "Confetti", 0, -20, 8, 11, barvyKonfet[i % #barvyKonfet + 1], 2)
		k.ZIndex = 9
		k.Visible = false
		konfety[i] = k
	end

	---------------------------------------------------------------------------------------------
	-- Stranka druhu vlevo: jeviste
	local jeviste = Instance.new("TextButton")
	jeviste.Name = "Stage"
	jeviste.Text = ""
	jeviste.AutoButtonColor = false
	jeviste.BorderSizePixel = 0
	jeviste.AnchorPoint = Vector2.new(0.5, 0.5) -- silueta se pri klepnuti zatrese kolem stredu
	jeviste.Position = UDim2.fromOffset(164, 157)
	jeviste.Size = UDim2.fromOffset(304, 290)
	jeviste.ClipsDescendants = true
	jeviste.Parent = druhL
	Styl.zaoblit(jeviste, 9) -- rohy scenky schova obrys, ViewportFrame je zaoblit neumi
	local jevisteOkraj = Styl.obtah(jeviste, INKOUST, 4)
	local pohled, kamera = Scenka.pohled(jeviste, FOV)
	local otaznik = Styl.text(jeviste, "Unknown", 102, 84, 100, 110, 96, Styl.KREM)
	otaznik.TextStrokeColor3 = Styl.INK
	otaznik.TextStrokeTransparency = 0.3
	otaznik.Text = "?"
	otaznik.ZIndex = 4
	local zivlyJeviste: { Frame } = {}
	for i = 1, 2 do
		local f = Styl.ram(jeviste, "Element", 256 - (i - 1) * 44, 10, 38, 38, Styl.INK, 19)
		f.BackgroundTransparency = 0.25
		f.ZIndex = 4
		zivlyJeviste[i] = f
	end
	local znakyJeviste = { Obrazky.misto(zivlyJeviste[1], UDim2.fromOffset(19, 19), 28), Obrazky.misto(zivlyJeviste[2], UDim2.fromOffset(19, 19), 28) }
	local novyDruh = stitekNovy(jeviste, 12, 14, 76)

	local herec: Scenka.Herec? = nil
	local krajina: Biom.Biom? = nil
	local naJevisti = "" -- id a jestli je objeveny
	local objevenNaJevisti = false
	local najeto, kousek, klepnuto = false, 1, 0
	local odPrichodu = 0
	jeviste.MouseEnter:Connect(function()
		najeto = true
	end)
	jeviste.MouseLeave:Connect(function()
		najeto = false
	end)
	jeviste.Activated:Connect(function()
		klepnuto = os.clock()
		kousek = kousek % #KOUSKY + 1
		Zvuky.hrat("klik")
	end)

	local function obsadit(druh: Druhy.Druh, znamy: boolean)
		local klic = druh.id .. tostring(znamy)
		if naJevisti == klic then
			return
		end
		naJevisti = klic
		objevenNaJevisti = znamy
		klepnuto, odPrichodu, najeto = 0, os.clock(), false
		if herec then
			herec.model:Destroy()
		end
		if krajina then
			krajina.model:Destroy()
		end
		local b = Biom.postavit(pohled, druh.elementy :: any)
		krajina = b
		local h = Scenka.tvor(pohled, druh.id, 3, VYSKA)
		herec = h
		if h then
			if not znamy then
				for _, dil in h.model:GetDescendants() do
					if dil:IsA("BasePart") then
						dil.Color = STIN
						if dil:IsA("MeshPart") then
							dil.TextureID = "" -- hladky mazlicek ma barvy v texture, ta by neobjeveny druh prozradila
						end
					end
				end
			end
			local dalka = math.max(15.5, h.polomer * 1.25 / math.tan(math.rad(FOV / 2)))
			local stred = Vector3.new(0, 1.75, 0)
			kamera.CFrame = CFrame.lookAt(stred + Vector3.new(0, 0.18, -1).Unit * dalka, stred)
		end
		local seda = hex("4B5570")
		Scenka.prechod(jeviste, if znamy then b.nahore else b.nahore:Lerp(seda, 0.75), if znamy then b.dole else b.dole:Lerp(seda, 0.75))
		pohled.ImageColor3 = if znamy then BILA else hex("8C97B4")
		otaznik.Visible = not znamy
		jevisteOkraj.Color = Krizeni.popis(druh.id).barva:Lerp(INKOUST, 0.15)
		for i, f in zivlyJeviste do
			local zivel = druh.elementy[i]
			f.Visible = zivel ~= nil
			if zivel then
				Obrazky.nastav(znakyJeviste[i], zivel)
			end
		end
	end

	---------------------------------------------------------------------------------------------
	-- Stranka druhu vpravo: udaje a navod
	local stuha = Styl.ram(druhP, "Ribbon", 8, 6, 312, 38, BILA, 10) -- jmeno na stuze v barve zivlu
	Styl.obtah(stuha, INKOUST, 2)
	local jmeno = Styl.text(stuha, "Name", 12, 2, 222, 34, 27, Styl.KREM, Enum.TextXAlignment.Left)
	Styl.obrys(jmeno, 2.5, INKOUST)
	local cislo = Styl.text(stuha, "Number", 238, 7, 64, 24, 18, Styl.KREM, Enum.TextXAlignment.Right)
	Styl.obrys(cislo, 2, INKOUST)
	local vzacnost = Styl.ram(druhP, "Rarity", 14, 50, 98, 28, BILA, 9)
	Styl.obtah(vzacnost, INKOUST, 2)
	local vzacnostText = Styl.text(vzacnost, "Text", 4, 2, 90, 24, 17, INKOUST)
	local zivly: { { ram: Frame, znak: Frame, jmeno: TextLabel } } = {}
	for i = 1, 2 do
		local f = Styl.ram(druhP, "Element" .. i, 120 + (i - 1) * 100, 50, 94, 28, PAPIR_TMAVY, 9)
		Styl.obtah(f, INKOUST, 2)
		local n = Styl.text(f, "Name", 32, 2, 58, 24, 17, Styl.KREM, Enum.TextXAlignment.Left)
		Styl.obrys(n, 1.8, INKOUST)
		zivly[i] = { ram = f, znak = Obrazky.misto(f, UDim2.fromOffset(17, 14), 24), jmeno = n }
	end

	type Cislo = { hodnota: TextLabel, pruh: Frame }
	local function vlastnost(i: number, klic: string, barva: Color3): Cislo
		local f = Styl.ram(druhP, "Stat" .. klic, 14 + (i - 1) * 102, 86, 96, 56, PAPIR_TMAVY:Lerp(barva, 0.28), 11)
		Obrazky.ikona(f, klic, UDim2.fromOffset(20, 22), 28)
		local hodnota = Styl.text(f, "Value", 37, 6, 56, 30, 23, INKOUST)
		local draha = Styl.ram(f, "Track", 8, 40, 80, 10, HRBET, 5)
		return { hodnota = hodnota, pruh = Styl.ram(draha, "Fill", 0, 0, 0, 10, barva:Lerp(BILA, 0.15), 5) }
	end
	local sila = vlastnost(1, "Souboj", Styl.CERVENA)
	local zivoty = vlastnost(2, "Krizeni", hex("F0709A"))
	local prijem = vlastnost(3, "Zlato", hex("E5A51E"))

	-- Navod: obrazky jsou tlacitka na stranky rodicu
	local navod = Styl.ram(druhP, "HowTo", 14, 148, 300, 112, PAPIR_TMAVY, 12)
	Styl.obtah(navod, PAPIR_OKRAJ, 2)
	Styl.text(navod, "Title", 10, 3, 280, 20, 16, SEDY_INKOUST, Enum.TextXAlignment.Left).Text = Texty.KNIHA_JAK
	local recept = Styl.ram(navod, "Recipe", 0, 22, 300, 62)
	local nakup = Styl.ram(navod, "Buy", 0, 22, 300, 86)
	local rodice: { { t: TextButton, obrazek: Frame, poradi: number } } = {}
	for i = 1, 2 do
		local t = Instance.new("TextButton")
		t.Name = "Parent" .. i
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.Position = UDim2.fromOffset(12 + (i - 1) * 88, 2)
		t.Size = UDim2.fromOffset(62, 58)
		t.Parent = recept
		Styl.zaoblit(t, 10)
		Styl.plastika(t, 58, 4)
		Styl.obtah(t, INKOUST, 2)
		local r = { t = t, obrazek = Obrazky.misto(t, UDim2.fromOffset(31, 29), 58), poradi = 0 }
		rodice[i] = r
		prst(t, function()
			if r.poradi > 0 then
				filtr = nil
				jit(r.poradi)
			end
		end)
	end
	Styl.text(recept, "Plus", 74, 14, 26, 34, 28, INKOUST).Text = "+"
	Styl.text(recept, "Equals", 164, 14, 26, 34, 28, INKOUST).Text = "="
	local vejceKrizence = Obrazky.misto(recept, UDim2.fromOffset(220, 31), 60)
	local sance = Styl.nalepka(recept, 240, 2, 56, 20)
	local lov = Styl.ram(navod, "Hunt", 10, 85, 280, 24)
	Obrazky.ikona(lov, "Pristav", UDim2.fromOffset(12, 12), 22)
	local lovText = Styl.text(lov, "Text", 28, 1, 250, 22, 16, INKOUST, Enum.TextXAlignment.Left)

	-- Zakladni druh: vejce z obchodu, nebo z hnizda na skalkach v mori
	local obchod = Styl.ram(nakup, "Shop", 10, 2, 137, 80, PAPIR, 10)
	local vejceObchod = Obrazky.misto(obchod, UDim2.fromOffset(36, 40), 66)
	Styl.text(obchod, "Label", 68, 10, 64, 24, 17, INKOUST).Text = Texty.KNIHA_VEJCE_OBCHOD
	Obrazky.ikona(obchod, "Zlato", UDim2.fromOffset(80, 54), 22)
	local cenaVejce = Styl.text(obchod, "Price", 98, 42, 38, 24, 18, INKOUST, Enum.TextXAlignment.Left)
	local hnizdo = Styl.ram(nakup, "SeaNest", 153, 2, 137, 80, PAPIR, 10)
	Obrazky.ikona(hnizdo, "Hnizdo", UDim2.fromOffset(36, 40), 54)
	local hnizdoText = Styl.text(hnizdo, "Label", 68, 14, 64, 52, 17, INKOUST)
	hnizdoText.TextWrapped = true
	hnizdoText.Text = Texty.KNIHA_HNIZDO
	hnizdo.Visible = Config.PROTOTYP.SKALKY

	local mam = Styl.text(druhP, "Owned", 74, 272, 180, 24, 18, INKOUST)
	local predchozi = Styl.tlacitko(druhP, "Previous", 14, 266, 54, 40, Styl.MODRA, 24)
	predchozi.napis.Text = "<"
	local dalsi = Styl.tlacitko(druhP, "Next", 260, 266, 54, 40, Styl.MODRA, 24)
	dalsi.napis.Text = ">"

	-- Nejblizsi stranka danym smerem, ktera projde filtrem (0 = obsah, nil = konec knihy)
	local function soused(o: number): number?
		local i = strana + o
		while i >= 1 and i <= #Druhy.PORADI do
			local d = Druhy.najit(Druhy.PORADI[i])
			if d and (not filtr or table.find(d.elementy, filtr :: any)) then
				return i
			end
			i += o
		end
		return if o < 0 then 0 else nil
	end

	---------------------------------------------------------------------------------------------
	-- Prekresleni: kazda strana zvlast, pri listovani se meni po sobe
	local function kreslitLevou(s: Stav)
		obsahL.Visible, druhL.Visible = strana == 0, strana > 0
		local druh = if strana > 0 then Druhy.najit(Druhy.PORADI[strana]) else nil
		if not druh then
			return
		end
		obsadit(druh, s.objevene[druh.id] == true)
		novyDruh.Visible = razitko == druh.id
	end

	local function kreslitPravou(s: Stav)
		obsahP.Visible, druhP.Visible = strana == 0, strana > 0
		local druh = if strana > 0 then Druhy.najit(Druhy.PORADI[strana]) else nil
		if not druh then
			return
		end
		local znamy = s.objevene[druh.id] == true
		druhP:SetAttribute("Druh", druh.id)
		druhP:SetAttribute("Objeven", znamy)
		jmeno.Text = if znamy then druh.jmeno else Texty.KNIHA_NEZNAMY
		cislo.Text = `{strana} / {#Druhy.PORADI}`
		local prvni, druha = barvyDruhu(druh)
		Scenka.prechod(stuha, prvni, druha:Lerp(INKOUST, 0.3))
		local stupen = Krizeni.popis(druh.id)
		vzacnostText.Text = stupen.jmeno
		vzacnost.BackgroundColor3 = stupen.barva
		for i, z in zivly do
			local zivel = druh.elementy[i]
			z.ram.Visible = zivel ~= nil
			if zivel then
				Obrazky.nastav(z.znak, zivel)
				z.jmeno.Text = Druhy.JMENA_ELEMENTU[zivel]
				z.ram.BackgroundColor3 = Druhy.BARVY_ELEMENTU[zivel]
			end
		end
		local function cisloDo(c: Cislo, hodnota: number, nejvic: number, popis: string)
			c.hodnota.Text = if znamy then popis else "?"
			c.pruh.Size = UDim2.fromScale(if znamy then hodnota / nejvic else 0, 1)
		end
		cisloDo(sila, druh.sila, nejSila, tostring(druh.sila))
		cisloDo(zivoty, druh.zivoty, nejZivoty, tostring(druh.zivoty))
		cisloDo(prijem, druh.prijem, nejPrijem, Texty.knihaMinuta(tostring(druh.prijem)))

		local otec = rodicZivlu(druh.elementy[1])
		local matka = if druh.elementy[2] then rodicZivlu(druh.elementy[2]) else nil
		recept.Visible, nakup.Visible = matka ~= nil, matka == nil
		if otec and matka then
			for i, d in { otec, matka } do
				local r = rodice[i]
				r.poradi = table.find(Druhy.PORADI, d.id) or 0
				r.t.BackgroundColor3 = Druhy.BARVY_ELEMENTU[d.elementy[1]]:Lerp(PAPIR, 0.4)
				portret(r.obrazek, d.id, s.objevene[d.id] == true, 2)
			end
			Obrazky.portret(vejceKrizence, druh.id, true)
			sance.Text = ""
			for _, v in Krizeni.sance(otec, matka) do
				if v.id == druh.id then
					sance.Text = `{v.procent}%`
				end
			end
		else
			Obrazky.portret(vejceObchod, druh.id, true)
			cenaVejce.Text = tostring(druh.cenaVejce or 0)
		end
		local trat = tratDruhu(druh.id)
		lov.Visible = matka ~= nil and trat ~= nil
		lovText.Text = `{Texty.KNIHA_LOV}: {trat or ""}`

		local kolik = 0
		for _, tvor in s.tvorove do
			if tvor.druh == druh.id then
				kolik += 1
			end
		end
		mam.Text = if znamy then Texty.knihaMam(kolik) else Texty.KNIHA_NEOBJEVEN
		Styl.zapnout(dalsi, soused(1) ~= nil, Styl.MODRA)
	end

	local function kreslitSpolecne(s: Stav)
		local n, celkem = objeveno(s)
		cela = n >= celkem
		pocitadlo.Text = Texty.knihaObjeveno(n, celkem)
		vypln.Size = UDim2.fromScale(n / math.max(celkem, 1), 1)
		Obrazky.nastav(cilKoruna, if cela then "Koruna" else "KorunaNe")
		desky.BackgroundColor3 = if cela then ZLATE_DESKY else DESKY
		hrbet.BackgroundColor3 = if cela then ZLATY_HRBET else HRBET
		for _, roh in rohy do
			roh.BackgroundColor3 = if cela then hex("FFF0A8") else ZLATE_DESKY
		end
		Obrazky.nastav(koruna, if cela then "Koruna" else "KorunaNe")
		paprsky.Visible = cela
		cena.BackgroundColor3 = if cela then ZLATY_HRBET else hex("4A3226")
		cenaOkraj.Color = if cela then Styl.ZLATA else HRBET
		cenaPopis.Text = if cela then Texty.KNIHA_ZLATA_HOTOVO else Texty.KNIHA_ZLATA_POPIS
		for i, t in tecky do
			t.BackgroundColor3 = if i <= n then Styl.ZLATA else HRBET
		end
		for _, k in konfety do
			k.Visible = cela
		end
		for _, k in karty do
			local druh = Druhy.najit(k.id)
			local znamy = s.objevene[k.id] == true
			portret(k.obrazek, k.id, znamy, 3)
			-- Objeveny druh sviti barvou zivlu, neobjeveny je jen vybledly otisk
			if druh then
				local prvni, druha = barvyDruhu(druh)
				Scenka.prechod(k.t, prvni:Lerp(PAPIR, if znamy then 0.2 else 0.65), druha:Lerp(if znamy then INKOUST else PAPIR_OKRAJ, if znamy then 0.25 else 0.6))
			end
			k.jmeno.Text = if znamy and druh then druh.jmeno else Texty.KNIHA_NEZNAMY
			k.novy.Visible = znamy and nove[k.id] == true
			k.zavoj.Visible = filtr ~= nil and druh ~= nil and not table.find(druh.elementy, filtr :: any)
		end
		-- Vybrana zalozka vyjede vic ven
		for i, z in zalozky do
			local vybrana = if filtr then ZALOZKY[i] == filtr else i == 1 and strana == 0
			z.t.Size = UDim2.fromOffset(if vybrana then 72 else 62, 56)
			z.t.BackgroundColor3 = if vybrana then z.barva else z.barva:Lerp(Styl.KARTA, 0.35)
			z.obtah.Color = if vybrana then Styl.ZLATA else Styl.INK
			z.obtah.Thickness = if vybrana then 3 else 2
		end
	end

	-- Hrac stranku videl: razitko zustane do prelistovani, tlacitko knihy uz zvyraznene neni
	local function videno(s: Stav)
		razitko = nil
		local id = Druhy.PORADI[strana]
		if id and nove[id] and s.objevene[id] == true then
			razitko = id
			nove[id] = nil
			kousek = 1
			task.delay(0.35, function()
				if razitko == id then
					klepnuto = os.clock() -- nove objeveny druh hrace hned pozdravi
					Styl.poskocit(novyDruh, 2)
				end
			end)
		end
	end

	local function prekreslit()
		local s = okno.stav() :: Stav?
		if not s or lista then
			return
		end
		kreslitSpolecne(s)
		kreslitLevou(s)
		kreslitPravou(s)
	end

	---------------------------------------------------------------------------------------------
	-- Listovani: prazdny list se slozi ke hrbetu a na druhe strane zase rozlozi. Pod nim se zatim vymeni
	-- obsah, takze hrac vidi novou stranku postupne.
	local list = Styl.ram(platno, "TurningLeaf", 0, STRANA_Y, 0, STRANA_H, BILA, 8)
	list.ZIndex = 5
	list.Visible = false
	local listStin = Instance.new("UIGradient")
	listStin.Parent = list
	local function listem(vpravo: boolean, otevira: boolean)
		-- List drzi u hrbetu: vpravo levou hranou, vlevo pravou
		list.AnchorPoint = Vector2.new(if vpravo then 0 else 1, 0)
		list.Position = UDim2.fromOffset(if vpravo then PRAVA_X else STRANA_X + STRANA_W, STRANA_Y)
		listStin.Color = if vpravo then ColorSequence.new(PAPIR_OKRAJ, PAPIR) else ColorSequence.new(PAPIR, PAPIR_OKRAJ)
		list.BackgroundTransparency = 0
		list.Size = UDim2.fromOffset(if otevira then 0 else STRANA_W, STRANA_H)
		list.Visible = true
		local t = TweenService:Create(list, TweenInfo.new(0.16, Enum.EasingStyle.Sine, if otevira then Enum.EasingDirection.Out else Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(if otevira then STRANA_W else 0, STRANA_H),
		})
		t:Play()
		t.Completed:Wait()
	end

	jit = function(cil: number)
		local s = okno.stav() :: Stav?
		if not s or lista then
			return
		end
		if cil == strana then
			kreslitSpolecne(s) -- jen jiny filtr
			if strana > 0 then
				kreslitPravou(s)
			end
			return
		end
		lista = true
		local vpred = cil > strana
		strana = cil
		videno(s)
		Zvuky.hrat("dosed")
		kreslitSpolecne(s)
		if vpred then
			kreslitPravou(s)
		else
			kreslitLevou(s)
		end
		listem(vpred, false)
		listem(not vpred, true)
		if vpred then
			kreslitLevou(s)
		else
			kreslitPravou(s)
		end
		local zmizet = TweenService:Create(list, TweenInfo.new(0.1), { BackgroundTransparency = 1 })
		zmizet:Play()
		zmizet.Completed:Wait()
		list.Visible = false
		lista = false
		prekreslit() -- behem listovani mohl prijit novy stav
	end
	prst(predchozi.t, function()
		jit(soused(-1) or 0)
	end)
	prst(dalsi.t, function()
		local kam = soused(1)
		if kam then
			jit(kam)
		end
	end)
	for i, z in zalozky do
		prst(z.t, function()
			if lista then
				return
			end
			local zivel = if i > 1 then ZALOZKY[i] else nil
			filtr = if filtr == zivel then nil else zivel -- druhe klepnuti filtr zrusi
			jit(0)
		end)
	end

	okno.poStavu(okno.liny(rodic, prekreslit))

	-- Kniha zije, jen dokud je videt (30krat za sekundu)
	local odKresleni = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if not rodic.Visible then
			return
		end
		odKresleni += dt
		if odKresleni < 1 / 31 then
			return
		end
		odKresleni = 0
		local plocha = rodic:FindFirstAncestorOfClass("ScreenGui")
		if not plocha or not plocha.Enabled then
			return
		end
		local ted = os.clock()
		if obsahL.Visible then
			if cela then
				paprsky.Rotation = ted * 14 % 360
				koruna.Rotation = 7 * math.sin(ted * 2)
				for i, k in konfety do
					local u = (ted * (0.16 + i % 4 * 0.02) + i * 0.27) % 1
					k.Position = UDim2.fromOffset((i * 71) % 310 + 12 * math.sin(ted * 2 + i), 2 + u * 296)
					k.Rotation = ted * 90 + i * 40
				end
			end
			return
		end
		local h, b = herec, krajina
		if not h then
			return
		end
		if b then
			b.hybat(ted)
		end
		local od = ted - klepnuto
		local prichod = Scenka.pruzne((ted - odPrichodu) / 0.45)
		if not objevenNaJevisti then
			jeviste.Rotation = if od < 0.4 then math.sin(od * 50) * 2.5 * (1 - od / 0.4) else 0
			otaznik.Rotation = 5 * math.sin(ted * 1.6)
			Scenka.hrej(h, CFrame.new(0, (prichod - 1) * 1.2, 0), Pohyb.nalada(if najeto then "zvedavy" else "klid", ted))
			return
		end
		jeviste.Rotation = 0
		local predvadi = KOUSKY[kousek]
		local poza: Pohyb.Poza, skok: number, otoceni: number = Pohyb.predstaveni(ted - odPrichodu)
		if od < predvadi[2] then
			poza, otoceni = Pohyb.nalada(predvadi[1], od), 0
			skok = if predvadi[1] == "rev" then 0 else 0.16 * math.abs(math.sin(od * 6.5)) * (1 - od / predvadi[2])
		end
		Scenka.hrej(h, CFrame.new(0, skok * VYSKA + (prichod - 1) * 1.2, 0) * CFrame.Angles(0, otoceni, 0), poza)
	end)

	return {
		otevrit = function(id: string?)
			local s = okno.stav() :: Stav?
			if lista then
				return
			end
			local poradi: number? = if id then table.find(Druhy.PORADI, id) else nil
			if not poradi and s then
				-- Bez urceni: prvni nove objeveny, jinak obsah
				for i, druh in Druhy.PORADI do
					if nove[druh] and s.objevene[druh] == true then
						poradi = i
						break
					end
				end
			end
			filtr = nil
			strana = poradi or 0
			odPrichodu = os.clock()
			if s then
				videno(s)
			end
			prekreslit()
			if strana == 0 then
				for i, k in karty do
					Styl.poskocit(k.t, 0.8, i * 0.025)
				end
			end
		end,
		objeveno = function(): (number, number)
			return objeveno(okno.stav() :: Stav?)
		end,
	}
end

return Kniha
