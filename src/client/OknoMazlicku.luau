--!strict
-- Okno My Pets (25. 12., navrh art/navrh-ui/n_pets.png): vlevo velky mazlicek, jeho rust, cisla a hlavni tlacitka,
-- vpravo filtr zivlu, razeni a karty. Modul jen kresli a hlasi klepnuti, logiku ma Controllers/Mazlicci.
-- Jeviste, karty a posuvny seznam pouziva i sbirka druhu (Controllers/Kniha) ve stejnem okne.
-- Rozmery jsou v bodech navrhu 1600 x 900.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Desky = require(script.Parent.Desky)
local Obrazky = require(script.Parent.Obrazky)
local Pohyb = require(script.Parent.PohybMazlicka)
local Pruzina = require(script.Parent.Pruzina)
local Scenka = require(script.Parent.Scenka)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)

local OknoMazlicku = {}

local BILA = Color3.new(1, 1, 1)
local CERNA = Color3.new(0, 0, 0)
local B = Desky.ZIVLY.Voda -- okno je vzdy modre, barvu zivlu maji karty a jeviste
local RUZOVA = Color3.fromHex("D95591")
OknoMazlicku.BARVY = B

local W, H = 1600, 900
local OKNO_X, OKNO_Y, OKNO_W = 80, 70, 1440
local X, Y, SLOUPEC = 112, 166, 500 -- levy sloupec
local G = 652 -- prvni karta
local VLEVO, VPRAVO = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
OknoMazlicku.X, OknoMazlicku.Y, OknoMazlicku.SLOUPEC, OknoMazlicku.G = X, Y, SLOUPEC, G

-- Vyska okna a svisly rozsah i s nadpisem. Na nizkem telefonu je okno nizsi (ubrat), aby bylo vsechno vetsi.
type Rozmer = { ubrat: number, od: number, po: number }
local BEZNY: Rozmer = { ubrat = 0, od = 26, po = 845 }
local NIZKY: Rozmer = { ubrat = 36, od = 26, po = 806 }
local OKNO_H = 752
local SIRE = 1500 -- sirka okna i s nadpisem a krizkem
local NEJVIC = 1.8

local function barvaZivlu(zivel: string): Color3
	return Desky.DLAZDICE_ZIVLU[zivel] or B.tlacitko
end

---------------------------------------------------------------------------------------------------
-- Dily spolecne se sbirkou druhu
---------------------------------------------------------------------------------------------------

-- Tlacitko s napisem, pripadne s obrazkem, ktery vlevo nahore precniva
function OknoMazlicku.tlacitko(p: Desky.Platno, rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, popis: string, velikost: number, barva: Color3, hloubka: number, akce: () -> (), ikona: string?): (Desky.Deska, TextLabel)
	local d = Desky.deska(p, rodic, jmeno, x, y, w, h, barva, math.min(28, h * 0.3), hloubka, if barva == Desky.ZLATA then 0.55 else nil)
	local od = if ikona then 62 else 10
	if ikona then
		Desky.ikona(d.lic, ikona, -5, -12, 70)
	end
	local t = Desky.napis(p, d.lic, "Label", od, 0, w - od - 10, h, velikost)
	t.Text = string.upper(popis)
	Desky.klik(p, d, akce)
	return d, t
end

-- Maly stitek na desce (NEW!, With you, !). Lezi na lici, takze se zamackne s nim.
function OknoMazlicku.stitek(p: Desky.Platno, lic: Frame, jmeno: string, x: number, y: number, w: number, popis: string, barva: Color3): (Frame, TextLabel)
	local d = Desky.deska(p, lic, jmeno, x, y, w, 36, barva, 9, 5)
	d.t.ZIndex = 8
	d.t.Visible = false
	local t = Desky.napis(p, d.lic, "Text", 4, 0, w - 8, 36, 26)
	t.Text = string.upper(popis)
	return d.t, t
end

-- Jeviste: velky zivy mazlicek na dvoubarevne desce, vlevo nahore jmeno, zivly a vzacnost.
-- nadZemi = kolik bodu od spodni hrany stoji tlapky.
export type Jeviste = {
	d: Desky.Deska,
	dole: Frame, -- pas SLOUPEC x 70 u spodni hrany pro vlastni udaje
	ukaz: (druh: Druhy.Druh, faze: number, neznamy: string?) -> (), -- neznamy = napis misto jmena, mazlicek je silueta
	vyska: (h: number) -> (),
	hrej: (poza: Pohyb.Poza, skok: number, otoceni: number) -> (), -- skok v nasobku vysky mazlicka
}
local VYSKA, FOV = 3, 22 -- studu, stupnu
local NAD, BOK = 70, 20 -- o kolik obraz precniva pres desku, at se rohy a vyskok neoriznou

function OknoMazlicku.jeviste(p: Desky.Platno, rodic: Instance, h: number, nadZemi: number, akce: () -> ()): Jeviste
	local d = Desky.deska(p, rodic, "Stage", X, Y, SLOUPEC, h, B.deska, 36, 12, 0.3)
	local spodek = Desky.dvoubarevna(p, d, 0.684)
	local misto = Desky.ram(d.lic, "Pet", 0, 0, 1, 1)
	misto.ZIndex = 5
	local pohled, kamera = Scenka.pohled(misto, FOV)
	local dole = Desky.ram(d.lic, "Bottom", 0, 0, SLOUPEC, 70)
	dole.ZIndex = 7
	local nahore = Desky.ram(d.lic, "Top", 0, 0, SLOUPEC, 130)
	nahore.ZIndex = 7
	local jmeno = Desky.napis(p, nahore, "Name", 26, 16, 330, 60, 46, VLEVO)
	local znaky = { Desky.ikona(nahore, "Ohen", 22, 76, 46), Desky.ikona(nahore, "Voda", 68, 76, 46) }
	local stitek = Desky.jamka(p, nahore, "Kind", 0, 82, 100, 36, B.obrys, 10)
	stitek.f.ZIndex = 6
	local vzacnost = Desky.napis(p, nahore, "Rarity", 0, 82, 100, 36, 25)
	vzacnost.ZIndex = 7

	local stin = Instance.new("Part")
	stin.Name = "Shadow"
	stin.Shape = Enum.PartType.Cylinder
	stin.Anchored = true
	stin.Material = Enum.Material.SmoothPlastic
	stin.Color = B.obrys
	stin.Transparency = 0.55
	stin.CFrame = CFrame.Angles(0, 0, math.pi / 2)
	stin.Parent = pohled

	local klic = ""
	local barvaSpodku = B.spodek
	local herec: Scenka.Herec? = nil
	-- Vejde se vyska nad tlapkami i rozpeti kridel
	local function zamerit()
		local t = herec
		if t then
			local vyska, sirka = d.h + NAD, SLOUPEC + 2 * BOK
			local tlapky = NAD + d.h - nadZemi
			local videt = math.max(VYSKA * vyska / (d.h - nadZemi + 16), t.polomer * 2.3 * vyska / sirka)
			local stred = Vector3.new(0, (tlapky / vyska - 0.5) * videt, 0)
			local dalka = videt / 2 / math.tan(math.rad(FOV / 2)) + t.polomer * 0.6
			kamera.CFrame = CFrame.lookAt(stred + Vector3.new(-0.16, 0.14, -1).Unit * dalka, stred)
		end
	end
	local function vyska(nova: number)
		Desky.velikost(d, X, Y, SLOUPEC, nova)
		Desky.dat(misto, -BOK, -NAD, SLOUPEC + 2 * BOK, nova + NAD)
		Desky.dat(dole, 0, nova - 70, SLOUPEC, 70)
		Desky.dat(nahore, 0, 0, SLOUPEC, 130)
		spodek(barvaSpodku)
		zamerit()
	end
	vyska(h)
	Desky.klik(p, d, akce)

	return {
		d = d,
		dole = dole,
		vyska = vyska,
		ukaz = function(druh: Druhy.Druh, faze: number, neznamy: string?)
			local novy = `{druh.id}:{faze}:{neznamy ~= nil}`
			if novy == klic then
				return
			end
			klic = novy
			local b = Desky.ZIVLY[druh.elementy[1]] or B
			barvaSpodku = if neznamy then b.spodek:Lerp(B.obrys, 0.45) else b.spodek
			Desky.podoba(d, if neznamy then b.deska:Lerp(B.obrys, 0.45) else b.deska)
			spodek(barvaSpodku)
			jmeno.Text = string.upper(neznamy or druh.jmeno)
			for i, znak in znaky do
				local zivel = druh.elementy[i]
				znak.Visible = zivel ~= nil
				if zivel then
					Obrazky.nastav(znak, zivel)
				end
			end
			local stupen = Krizeni.popis(druh.id)
			local od, sirka = 30 + 46 * math.min(#druh.elementy, 2), Desky.sirka(stupen.jmeno, 25) + 30
			stitek.nastavit(od, 82, sirka, 36, B.obrys)
			Desky.dat(vzacnost, od, 83.5, sirka, 36)
			vzacnost.Text = string.upper(stupen.jmeno)
			vzacnost.TextColor3 = stupen.barva

			if herec then
				herec.model:Destroy()
			end
			pohled.ImageColor3 = if neznamy then Scenka.SILUETA else BILA
			local t = Scenka.tvor(pohled, druh.id, faze, VYSKA)
			herec = t
			if t then
				local prumer = math.min(t.polomer, VYSKA * 0.6) * 1.5
				stin.Size = Vector3.new(0.04, prumer, prumer)
				zamerit()
			end
		end,
		hrej = function(poza: Pohyb.Poza, skok: number, otoceni: number)
			if herec then
				Scenka.hrej(herec, CFrame.new(0, skok * VYSKA, 0) * CFrame.Angles(0, otoceni, 0), poza)
			end
		end,
	}
end

-- Utok, zivoty a zlato za minutu v jedne rade vysoke 66
function OknoMazlicku.cisla(p: Desky.Platno, rodic: Instance, y: number): (TextLabel, TextLabel, TextLabel)
	local function cislo(jmeno: string, klic: string, x: number, w: number): TextLabel
		Desky.ikona(rodic, klic, x, y + 6, 54)
		return Desky.napis(p, rodic, jmeno, x + 60, y, w, 66, 30, VLEVO)
	end
	return cislo("Attack", "Souboj", 12, 84), cislo("Health", "Lek", 160, 78), cislo("Income", "Zlato", 300, 134)
end

-- Posuvny seznam karet, ctyri v rade
local SLOUPCU, KROK_X, KROK_Y, KARTA_W, KARTA_H = 4, 212, 184, 200, 152
local OBSAH_X, OBSAH_Y = 8, 26 -- nad prvni radou je misto na usi mazlicku
OknoMazlicku.SLOUPCU, OknoMazlicku.KROK_X, OknoMazlicku.KARTA_W, OknoMazlicku.KARTA_H = SLOUPCU, KROK_X, KARTA_W, KARTA_H

export type Seznam = {
	s: ScrollingFrame,
	obsah: Frame, -- sem patri karty
	poli: (n: number) -> (), -- kolik poli se ma vejit
	ubrat: (kolik: number) -> (),
}
function OknoMazlicku.seznam(p: Desky.Platno, rodic: Instance, jmeno: string): Seznam
	local s = Instance.new("ScrollingFrame")
	s.Name = jmeno
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.ScrollBarImageColor3 = B.tlacitko
	s.TopImage, s.BottomImage = s.MidImage, s.MidImage -- posuvnik bez kulatych koncu
	s.Selectable = false
	s.Parent = rodic
	-- Obsah ma velikost v pixelech: podily by se jinak pocitaly z platna, ktere roste s poctem karet
	local obsah = Desky.ram(s, "Content", 0, 0, 868, 1000)
	local vyska = 0
	local function zmerit()
		obsah.Size = UDim2.fromOffset(868 * p.m, 1000 * p.m)
		s.CanvasSize = UDim2.fromOffset(0, vyska * p.m)
		s.ScrollBarThickness = math.max(4, math.round(12 * p.m))
	end
	table.insert(p.mery, zmerit)
	local function ubrat(kolik: number)
		Desky.dat(s, G - OBSAH_X, Y + 100 - OBSAH_Y, 868, 572 - kolik)
	end
	ubrat(0)
	zmerit()
	return {
		s = s, obsah = obsah, ubrat = ubrat,
		poli = function(n: number)
			local nova = OBSAH_Y + (math.max(n, 1) - 1) // SLOUPCU * KROK_Y + KARTA_H + 18
			if nova ~= vyska then
				vyska = nova
				zmerit()
			end
		end,
	}
end

-- Levy horni roh pole s poradim i
function OknoMazlicku.pole(i: number): (number, number)
	return OBSAH_X + (i - 1) % SLOUPCU * KROK_X, OBSAH_Y + (i - 1) // SLOUPCU * KROK_Y
end

-- Karta mazlicka: vlevo nahore uroven, dole jmeno, nahore muze precnivat stitek
export type Karta = {
	d: Desky.Deska, portret: Frame, uroven: TextLabel, jmeno: TextLabel, stitek: Frame, stitekText: TextLabel,
	obarvit: (barva: Color3, vybrana: boolean) -> (),
}
function OknoMazlicku.karta(p: Desky.Platno, rodic: Instance, jmeno: string, i: number, barvaStitku: Color3, akce: () -> ()): Karta
	local x, y = OknoMazlicku.pole(i)
	local d = Desky.deska(p, rodic, jmeno, x, y, KARTA_W, KARTA_H, B.tlacitko, 24, 10)
	local spodek = Desky.dvoubarevna(p, d, 0.684)
	local linka = d.lic:FindFirstChild("Line")
	if linka and linka:IsA("Frame") then
		linka.Visible = false -- na male karte ji navrh nema
	end
	local portret = Desky.ram(d.lic, "Portrait", 0, 0, 1, 1)
	portret.ZIndex = 5
	-- Pod mysi mazlicek povyroste od zeme. Zivy model ma kolem sebe volno, proto je ram vetsi nez karta.
	local function zvetsit(k: number)
		local s = 184 * k
		Desky.dat(portret, (KARTA_W - s) / 2, KARTA_H - s, s, s)
	end
	zvetsit(1)
	local pruzina = Pruzina.nova(1, zvetsit)
	local cislo = Desky.napis(p, d.lic, "Level", 12, 4, 60, 38, 34, VLEVO)
	local nazev = Desky.napis(p, d.lic, "Name", 6, 110, KARTA_W - 12, 38, 28)
	cislo.ZIndex, nazev.ZIndex = 7, 7
	local stitek, stitekText = OknoMazlicku.stitek(p, d.lic, "Tag", 58, -18, 140, "", barvaStitku)
	Desky.klik(p, d, akce, function(nad: boolean)
		pruzina.k(if nad then 1.1 else 1, 30, 0.5)
	end)
	return {
		d = d, portret = portret, uroven = cislo, jmeno = nazev, stitek = stitek, stitekText = stitekText,
		obarvit = function(barva: Color3, vybrana: boolean)
			Desky.podoba(d, barva, vybrana)
			spodek(barva:Lerp(CERNA, 0.2))
		end,
	}
end

-- Karty se jedna po druhe zhoupnou
function OknoMazlicku.zhoupnout(d: Desky.Deska, poradi: number)
	task.delay(poradi * 0.018, function()
		d.tlak.strc(-40)
	end)
end

-- Prazdne pole: zapustene misto, klepnuti vede k hnizdum
local function hnizdo(p: Desky.Platno, rodic: Instance, jmeno: string, akce: () -> ()): Frame
	local j = Desky.jamka(p, rodic, jmeno, 0, 0, KARTA_W, 162, B.jamka, 24)
	local obsah = Desky.ram(j.f, "Content", 0, 0, KARTA_W, 162)
	obsah.ZIndex = 3
	local plus = Desky.napis(p, obsah, "Plus", 0, 18, KARTA_W, 80, 74)
	plus.Text = "+"
	plus.TextTransparency = 0.3
	Desky.napis(p, obsah, "Label", 0, 104, KARTA_W, 38, 28).Text = string.upper(Texty.PETS_OKNO.lihnout)
	local t = Instance.new("TextButton")
	t.Name = "Hit"
	t.BackgroundTransparency = 1
	t.Text = ""
	t.AutoButtonColor = false
	t.Size = UDim2.fromScale(1, 1)
	t.ZIndex = 20
	t.Parent = j.f
	local tlak = Pruzina.nova(0, function(y: number)
		Desky.dat(obsah, 0, y, KARTA_W, 162)
	end)
	local function pustit()
		tlak.k(0, 38, 0.42)
	end
	local function sviti(ano: boolean)
		plus.TextTransparency = if ano then 0 else 0.3
	end
	t.MouseButton1Down:Connect(function()
		tlak.k(8, 90, 1)
	end)
	t.MouseButton1Up:Connect(pustit)
	t.InputEnded:Connect(function(vstup: InputObject)
		if vstup.UserInputType == Enum.UserInputType.Touch then
			pustit()
		end
	end)
	t.MouseEnter:Connect(function()
		sviti(UserInputService.PreferredInput ~= Enum.PreferredInput.Touch)
	end)
	t.MouseLeave:Connect(function()
		sviti(false)
		pustit()
	end)
	t.SelectionGained:Connect(function()
		sviti(true)
	end)
	t.SelectionLost:Connect(function()
		sviti(false)
	end)
	t.Activated:Connect(akce)
	return j.f
end

---------------------------------------------------------------------------------------------------
-- Okno
---------------------------------------------------------------------------------------------------

-- Jeden mazlicek v seznamu. prani = obrazek toho, co si preje.
export type Polozka = { id: number, druh: Druhy.Druh, faze: number, level: number, prani: string?, jde: boolean }
export type Detail = {
	id: number,
	druh: Druhy.Druh,
	faze: number,
	uroven: string, -- "Lv 8"
	fazeText: string,
	chybi: string, -- co chybi do dalsi urovne
	maloJidla: boolean,
	rust: number, -- 0 az pocet dilku pruhu
	zisk: string?, -- "+20 XP": prave dostal najist
	sila: string,
	zivoty: string,
	prijem: string,
	prosba: { ikona: string, text: string }?, -- co si zrovna preje, jinak v radku stoji staty
	staty: { nadpis: string, mec: string, srdce: string?, umi: string }?, -- co da hraci, kdyz jde s nim
	upozornit: boolean, -- radek se zmenil, at poskoci
	krmit: boolean,
	vzit: string?, -- napis tlacitka, nil = parta neni
	jde: boolean,
	najit: boolean,
}
export type Data = {
	jidlo: string,
	prazdno: boolean, -- hrac nema zadneho mazlicka
	filtr: string?,
	razeni: string,
	poradi: { Polozka },
	vybrany: number,
	detail: Detail?,
}
export type Akce = {
	zavrit: () -> (),
	kniha: () -> (),
	krizit: () -> (),
	hnizda: () -> (),
	filtr: (zivel: string?) -> (),
	radit: () -> (),
	vybrat: (id: number) -> (),
	pohladit: () -> (), -- klepnuti na velkeho mazlicka
	najit: () -> (),
	krmit: () -> (),
	vzit: () -> (),
}
export type Okno = {
	f: Frame,
	p: Desky.Platno,
	kniha: Frame, -- prazdna strana pro sbirku druhu
	ubrat: { (kolik: number) -> () }, -- na nizke obrazovce je okno o tolik bodu nizsi
	umistit: (sirka: number, vyska: number) -> (),
	ukaz: (d: Data) -> (),
	strana: (kniha: boolean) -> (),
	nahoru: () -> (), -- seznam na zacatek
	predvest: () -> (),
	odznaky: (kniha: boolean, krizeni: boolean) -> (),
	hrej: (poza: Pohyb.Poza, skok: number, otoceni: number) -> (),
	vybratOvladacem: () -> (),
	pripravit: (dech: () -> ()) -> (), -- karty prvni obrazovky predem po kouskach, at prvni otevreni neseka
}

-- Karet je jen tolik, kolik je videt, a rada navic na obou stranach (jinak by na ni ovladac nedosahl)
local RAD = 6
local KARET = RAD * SLOUPCU
local NEJMENE_POLI = 12

function OknoMazlicku.postavit(gui: ScreenGui, dilku: number, akce: Akce): Okno
	local p = Desky.platno(gui, "PetsWindow", W, H)
	p.obrys = B.obrys
	local f = p.f
	f.AnchorPoint = Vector2.new(0.5, 0.5)

	local okno = Desky.deska(p, f, "Window", OKNO_X, OKNO_Y, OKNO_W, OKNO_H, B.okno, 44, 14, 0.18, 5)
	okno.t.Active = true -- klepnuti do okna ho nezavre a nepropadne do sveta
	local nadpis = Desky.deska(p, f, "Header", OKNO_X - 22, OKNO_Y - 36, 360, 86, B.tlacitko, 24, 10)
	nadpis.t.Active = true
	Desky.ikona(nadpis.lic, "Sbirka", 16, 7, 70)
	local titul = Desky.napis(p, nadpis.lic, "Title", 96, 2, 254, 86, 54, Enum.TextXAlignment.Left)
	local krizek = Desky.deska(p, f, "Close", OKNO_X + OKNO_W - 62, OKNO_Y - 26, 84, 76, Desky.CERVENA, 18, 10)
	Desky.napis(p, krizek.lic, "Cross", 0, 0, 84, 76, 42).Text = "X"
	Desky.klik(p, krizek, akce.zavrit)
	local hlavni = Desky.ram(f, "Main", 0, 0, W, H)
	local knihaStrana = Desky.ram(f, "Book", 0, 0, W, H)
	knihaStrana.Visible = false

	-- Nahore jidlo, sbirka druhu a krizeni
	Desky.jamka(p, hlavni, "Food", 690, 86, 200, 50, B.jamka, 12)
	Desky.ikona(hlavni, "bobule", 670, 76, 68)
	local jidlo = Desky.napis(p, hlavni, "FoodValue", 740, 86, 142, 50, 30)
	local sbirka = OknoMazlicku.tlacitko(p, hlavni, "BookButton", 912, 80, 210, 62, Texty.PETS_OKNO.kniha, 32, B.tlacitko, 8, akce.kniha, "Kniha")
	local novyStitek = OknoMazlicku.stitek(p, sbirka.lic, "New", 150, -34, 78, Texty.KNIHA_NOVY, Desky.CERVENA)
	local krizit = OknoMazlicku.tlacitko(p, hlavni, "Breed", 1140, 80, 240, 62, Texty.PETS_KRIZIT, 32, RUZOVA, 8, akce.krizit, "Krizeni")
	local vejceStitek = OknoMazlicku.stitek(p, krizit.lic, "Ready", 206, -16, 42, "!", Desky.CERVENA)

	-- Jeviste. Dole na nem je rust: faze, co chybi do dalsi urovne a pruh z dilku (Junior, Adult, Max).
	local JEVISTE_H = 370
	local jeviste = OknoMazlicku.jeviste(p, hlavni, JEVISTE_H, 48, akce.pohladit)
	local uroven = Desky.deska(p, hlavni, "Level", X + SLOUPEC - 112, Y - 14, 126, 76, Desky.ZLATA, 18, 8, 0.55)
	local urovenText = Desky.napis(p, uroven.lic, "Text", 6, 0, 114, 76, 36)
	local najit = Desky.deska(p, hlavni, "Find", X + SLOUPEC - 84, Y + 86, 68, 60, B.tlacitko, 16, 8)
	Desky.ikona(najit.lic, "Najit", 11, 7, 46)
	Desky.klik(p, najit, akce.najit)
	local fazeText = Desky.napis(p, jeviste.dole, "Stage", 18, 0, 170, 34, 27, VLEVO)
	local chybiText = Desky.napis(p, jeviste.dole, "NextLevel", 190, 0, 294, 34, 27, VPRAVO)
	local plne: { Frame } = {}
	local dilekW = (450 - (dilku - 1) * 6) / dilku
	for i = 1, dilku do
		local draha = Desky.ram(jeviste.dole, "Growth_" .. i, 18 + (i - 1) * (dilekW + 6), 38, dilekW, 16, B.obrys)
		draha.ZIndex = 6
		plne[i] = Desky.ram(draha, "Fill", 0, 0, dilekW, 16, Desky.ZLATA)
		Desky.ram(plne[i], "Light", 0, 0, dilekW, 5, Desky.ZLATA:Lerp(BILA, 0.45))
		plne[i].Visible = false
	end
	local rust = Pruzina.nova(0, function(kolik: number)
		for i, plno in plne do
			local k = math.clamp(kolik - i + 1, 0, 1)
			plno.Visible = k > 0
			plno.Size = UDim2.fromScale(k, 1)
		end
	end)
	local zisk = Desky.napis(p, jeviste.dole, "Gain", 0, 0, 160, 40, 34)
	zisk.TextColor3 = Desky.ZLATA
	zisk.Visible = false
	local ziskObrys = zisk:FindFirstChildOfClass("UIStroke") :: UIStroke
	local ziskPohyby: { Tween } = {}
	local function vyletet(popis: string, podil: number)
		for _, t in ziskPohyby do
			t:Cancel()
		end
		Desky.dat(zisk, math.clamp(18 + 450 * podil - 80, 0, 340), -8, 160, 40)
		zisk.Text = popis
		zisk.TextTransparency, ziskObrys.Transparency = 0, 0
		zisk.Visible = true
		local zmizet = TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.6)
		ziskPohyby = {
			TweenService:Create(zisk, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = zisk.Position - UDim2.fromScale(0, 1) }),
			TweenService:Create(zisk, zmizet, { TextTransparency = 1 }),
			TweenService:Create(ziskObrys, zmizet, { Transparency = 1 }),
		}
		for _, t in ziskPohyby do
			t:Play()
		end
	end

	-- Pod jevistem cisla, radek o partakovi (nebo prani) a tlacitka
	local pod = Desky.ram(hlavni, "Below", X, Y + 400, SLOUPEC, 240)
	local cisla = Desky.ram(Desky.jamka(p, pod, "Stats", 0, 0, SLOUPEC, 118, B.jamka, 18).f, "Numbers", 0, 0, SLOUPEC, 118)
	cisla.ZIndex = 3
	local sila, zivoty, prijem = OknoMazlicku.cisla(p, cisla, 0)
	local radek = Desky.ram(cisla, "Extra", 0, 64, SLOUPEC, 48)
	radek.ZIndex = 6
	local radekSkok = Pruzina.nova(0, function(y: number)
		Desky.dat(radek, 0, 64 + y, SLOUPEC, 48)
	end)
	local bonus = Desky.ram(radek, "Buddy", 0, 0, SLOUPEC, 48)
	local bonusNadpis = Desky.drobny(p, bonus, "Title", 18, 0, 120, 48, 27)
	Desky.ikona(bonus, "Souboj", 140, 4, 40)
	local mec = Desky.napis(p, bonus, "Sword", 182, 0, 50, 48, 28, VLEVO)
	local srdceZnak = Desky.ikona(bonus, "Krizeni", 236, 4, 40)
	local srdce = Desky.napis(p, bonus, "Hearts", 278, 0, 46, 48, 28, VLEVO)
	local umi = Desky.napis(p, bonus, "Skill", 326, 0, 160, 48, 27, VPRAVO)
	local prosba = Desky.ram(radek, "Wish", 0, 0, SLOUPEC, 48)
	local prosbaZnak = Desky.ikona(prosba, "Krizeni", 16, 0, 48)
	local prosbaText = Desky.napis(p, prosba, "Caption", 76, 0, 400, 48, 30, VLEVO)

	-- Feed je hlavni akce. Na nejvyssi urovni uz neni co krmit, hlavni je Take along pres celou sirku.
	local krmit = OknoMazlicku.tlacitko(p, pod, "Feed", 0, 136, 288, 92, Texty.KRMENI.otevrit, 48, Desky.ZLATA, 14, akce.krmit)
	local krmitSam = OknoMazlicku.tlacitko(p, pod, "FeedAlone", 0, 136, SLOUPEC, 92, Texty.KRMENI.otevrit, 48, Desky.ZLATA, 14, akce.krmit)
	local vzit, vzitText = OknoMazlicku.tlacitko(p, pod, "TakeAlong", 304, 136, 196, 92, "", 30, B.tlacitko, 14, akce.vzit)
	local vzitSam, vzitSamText = OknoMazlicku.tlacitko(p, pod, "TakeAlongMain", 0, 136, SLOUPEC, 92, "", 48, Desky.ZLATA, 14, akce.vzit)

	-- Vpravo filtry a razeni. Kdyby zivlu pribylo, zuzi se.
	local filtry: { { d: Desky.Deska, zivel: string? } } = {}
	local vse = OknoMazlicku.tlacitko(p, hlavni, "Filter_All", G, Y, 120, 58, Texty.PETS_VSE, 30, Desky.ZLATA, 10, function()
		akce.filtr(nil)
	end)
	table.insert(filtry, { d = vse, zivel = nil })
	local krok = math.min(104, 428 / #Stavby.ELEMENTY)
	for i, zivel in Stavby.ELEMENTY do
		local d = Desky.deska(p, hlavni, "Filter_" .. zivel, G + 132 + (i - 1) * krok, Y, krok - 12, 58, barvaZivlu(zivel), 14, 10)
		Desky.ikona(d.lic, zivel, (krok - 12 - 52) / 2, 3, 52)
		Desky.klik(p, d, function()
			akce.filtr(zivel)
		end)
		table.insert(filtry, { d = d, zivel = zivel })
	end
	local razeni, razeniText = OknoMazlicku.tlacitko(p, hlavni, "Sort", G + 560, Y, 276, 58, "", 29, B.tlacitko, 10, akce.radit)

	local seznam = OknoMazlicku.seznam(p, hlavni, "Pets")
	type Slot = { k: Karta, prani: Desky.Jamka, praniZnak: Frame, id: number, kde: number, podpis: string }
	local sloty: { Slot } = {}
	local hnizda: { Frame } = {}

	-- Bez mazlicka jedina cesta dal: vylihnout vejce
	local prazdno = Desky.ram(hlavni, "Empty", X, Y, 1376, 628)
	local prazdnoObsah = Desky.ram(Desky.jamka(p, prazdno, "Back", 0, 0, 1376, 440, B.jamka, 36).f, "Content", 0, 0, 1376, 440)
	prazdnoObsah.ZIndex = 3
	Desky.ikona(prazdnoObsah, "Hnizdo", 578, 70, 220)
	Desky.napis(p, prazdnoObsah, "Text", 100, 310, 1176, 60, 42).Text = string.upper(Texty.PETS_ZADNY)
	local lihnout = OknoMazlicku.tlacitko(p, prazdno, "HatchFirst", 438, 474, 500, 92, Texty.PETS_VEJCE, 48, Desky.ZLATA, 14, akce.hnizda)

	local posledni: Data? = nil

	local function novySlot(cislo: number): Slot
		local s: Slot
		local k = OknoMazlicku.karta(p, seznam.obsah, "Card_" .. cislo, cislo, Desky.ZLATA, function()
			akce.vybrat(s.id)
		end)
		k.stitekText.Text = string.upper(Texty.PETS_SEBOU.jde)
		local prani = Desky.jamka(p, k.d.lic, "Wish", 144, 26, 48, 48, B.obrys, 10)
		prani.f.ZIndex = 7
		local praniZnak = Desky.ikona(prani.f, "Krizeni", 4, 4, 40)
		k.d.t.Visible = false
		s = { k = k, prani = prani, praniZnak = praniZnak, id = 0, kde = cislo, podpis = "" }
		return s
	end

	local function kreslitKarty()
		local d = posledni
		if not d or d.prazdno then
			return
		end
		-- Prvni rada, ktera je jeste videt, a jedna nad ni
		local posun = seznam.s.CanvasPosition.Y / p.m
		local rada = math.max(0, (posun - OBSAH_Y - KARTA_H - 14) // KROK_Y)
		local prvni = rada * SLOUPCU + 1
		local pouzite: { [number]: boolean } = {}
		for kde = prvni, math.min(#d.poradi, prvni + KARET - 1) do
			local co = d.poradi[kde]
			local cislo = (kde - 1) % KARET + 1
			local s = sloty[cislo]
			if not s then
				s = novySlot(cislo)
				sloty[cislo] = s
			end
			pouzite[cislo] = true
			if s.kde ~= kde then
				s.kde = kde
				local x, y = OknoMazlicku.pole(kde)
				Desky.dat(s.k.d.t, x, y, KARTA_W, KARTA_H)
			end
			s.k.d.t.Visible = true
			local vybrana = co.id == d.vybrany
			local podpis = `{co.id}:{co.druh.id}:{co.level}:{vybrana}:{co.prani or ""}:{co.jde}`
			if s.podpis ~= podpis then
				s.podpis = podpis
				s.id = co.id
				s.k.obarvit(barvaZivlu(co.druh.elementy[1]), vybrana)
				Obrazky.portretPozdeji(s.k.portret, co.druh.id, co.faze)
				s.k.uroven.Text = tostring(co.level)
				s.k.jmeno.Text = string.upper(co.druh.jmeno)
				s.k.stitek.Visible = co.jde
				s.prani.f.Visible = co.prani ~= nil
				if co.prani then
					Obrazky.nastav(s.praniZnak, co.prani)
				end
			end
		end
		for cislo, s in sloty do
			if not pouzite[cislo] then
				s.k.d.t.Visible = false
			end
		end
	end
	seznam.s:GetPropertyChangedSignal("CanvasPosition"):Connect(kreslitKarty)

	local ukazany = 0 -- id mazlicka na jevisti: jeho pruh rustu dojede plynule, cizi hned skoci
	local function kreslitDetail(d: Detail?)
		local je = d ~= nil
		jeviste.d.t.Visible, uroven.t.Visible, pod.Visible = je, je, je
		najit.t.Visible = d ~= nil and d.najit
		if not d then
			return
		end
		jeviste.ukaz(d.druh, d.faze)
		urovenText.Text = string.upper(d.uroven)
		fazeText.Text = string.upper(d.fazeText)
		chybiText.Text = string.upper(d.chybi)
		chybiText.TextColor3 = if d.maloJidla then Desky.CHYBI else BILA
		if ukazany == d.id then
			rust.k(d.rust, 14, 1)
		else
			rust.skoc(d.rust)
		end
		ukazany = d.id
		if d.zisk then
			vyletet(d.zisk, d.rust / dilku)
		end
		sila.Text, zivoty.Text, prijem.Text = d.sila, d.zivoty, d.prijem
		local prani, staty = d.prosba, d.staty
		prosba.Visible = prani ~= nil
		bonus.Visible = prani == nil and staty ~= nil
		if prani then
			Obrazky.nastav(prosbaZnak, prani.ikona)
			prosbaText.Text = string.upper(prani.text)
		elseif staty then
			bonusNadpis.Text = staty.nadpis
			mec.Text = staty.mec
			srdceZnak.Visible, srdce.Visible = staty.srdce ~= nil, staty.srdce ~= nil -- mlade srdce navic nedava
			srdce.Text = staty.srdce or ""
			umi.Text = string.upper(staty.umi)
		end
		if d.upozornit then
			radekSkok.strc(-700)
		end
		-- Bez jidla jde okno krmeni otevrit taky (ukaze cestu na farmu), ale zlate neni
		local barvaKrmeni = if d.maloJidla then B.tlacitko else Desky.ZLATA
		Desky.podoba(krmit, barvaKrmeni)
		Desky.podoba(krmitSam, barvaKrmeni)
		krmit.t.Visible = d.krmit and d.vzit ~= nil
		krmitSam.t.Visible = d.krmit and d.vzit == nil
		vzit.t.Visible = d.krmit and d.vzit ~= nil
		vzitSam.t.Visible = not d.krmit and d.vzit ~= nil
		vzitText.Text = string.upper(d.vzit or "")
		vzitSamText.Text = vzitText.Text
		Desky.podoba(vzitSam, if d.jde then B.tlacitko else Desky.ZLATA)
	end

	local function ukaz(d: Data)
		posledni = d
		jidlo.Text = d.jidlo
		prazdno.Visible = d.prazdno
		seznam.s.Visible, razeni.t.Visible = not d.prazdno, not d.prazdno
		razeniText.Text = string.upper(d.razeni)
		for _, x in filtry do
			local vybrany = x.zivel == d.filtr
			x.d.t.Visible = not d.prazdno
			if x.zivel then
				Desky.podoba(x.d, barvaZivlu(x.zivel), vybrany, vybrany)
			else
				Desky.podoba(x.d, if vybrany then Desky.ZLATA else B.tlacitko, false, vybrany)
			end
		end
		kreslitDetail(if d.prazdno then nil else d.detail)
		if d.prazdno then
			return
		end
		-- Zbytek posledni rady vyplni prazdna mista, nejmene jedno a nejmene tri rady
		local n = #d.poradi
		local poli = math.max(NEJMENE_POLI, (n // SLOUPCU + 1) * SLOUPCU)
		for i = 1, math.max(poli - n, #hnizda) do
			local h = hnizda[i]
			if not h then
				h = hnizdo(p, seznam.obsah, "Hatch_" .. i, akce.hnizda)
				hnizda[i] = h
			end
			h.Visible = i <= poli - n
			if h.Visible then
				local x, y = OknoMazlicku.pole(n + i)
				Desky.dat(h, x, y, KARTA_W, 162)
			end
		end
		seznam.poli(poli)
		kreslitKarty()
	end

	local rozmer: Rozmer? = nil
	local ubrat: { (number) -> () } = {
		function(kolik: number)
			Desky.velikost(okno, OKNO_X, OKNO_Y, OKNO_W, OKNO_H - kolik)
			jeviste.vyska(JEVISTE_H - kolik)
			Desky.dat(pod, X, Y + 400 - kolik, SLOUPEC, 240)
			seznam.ubrat(kolik)
		end,
	}

	return {
		f = f,
		p = p,
		kniha = knihaStrana,
		ubrat = ubrat,
		umistit = function(sirka: number, vyska: number)
			local r = if vyska < 520 then NIZKY else BEZNY
			local jiny = r ~= rozmer
			if jiny then
				rozmer = r
				for _, zmensit in ubrat do
					zmensit(r.ubrat)
				end
			end
			local m = math.clamp(math.min((sirka - 8) / SIRE, (vyska - 4) / (r.po - r.od)), 0.2, NEJVIC)
			if jiny or math.abs(m - p.m) > 0.0005 then
				Desky.meritko(p, m)
			end
			f.Position = UDim2.fromOffset(sirka / 2, vyska / 2 + (H - r.od - r.po) / 2 * m)
		end,
		ukaz = ukaz,
		strana = function(kniha: boolean)
			hlavni.Visible, knihaStrana.Visible = not kniha, kniha
			titul.Text = string.upper(if kniha then Texty.KNIHA else Texty.MOJI_MAZLICCI)
		end,
		nahoru = function()
			seznam.s.CanvasPosition = Vector2.zero
		end,
		predvest = function()
			for _, s in sloty do
				if s.k.d.t.Visible then
					OknoMazlicku.zhoupnout(s.k.d, (s.kde - 1) % KARET)
				end
			end
		end,
		odznaky = function(kniha: boolean, krizeni: boolean)
			novyStitek.Visible, vejceStitek.Visible = kniha, krizeni
		end,
		hrej = jeviste.hrej,
		pripravit = function(dech: () -> ())
			for cislo = 1, NEJMENE_POLI do
				if not sloty[cislo] then
					sloty[cislo] = novySlot(cislo)
					dech()
				end
			end
		end,
		vybratOvladacem = function()
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				for _, d in { lihnout, krmit, krmitSam, vzitSam } do
					if d.t.Visible and (d == lihnout) == prazdno.Visible then
						GuiService.SelectedObject = d.hit
						return
					end
				end
				GuiService.SelectedObject = krizek.hit
			end
		end,
	}
end

return OknoMazlicku
