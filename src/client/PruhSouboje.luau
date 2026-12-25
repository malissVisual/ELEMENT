--!strict
-- Ovladani souboje pres obrazovku (24. 12., drive pruh v Hud.postavitSouboj). Nahore portrety a velke zivoty
-- obou souperu se stavy, mezi nimi kdo je na tahu. Dole karty 2 az 4 utoku: obrazek, ucinek, zivel a stitek,
-- jestli je utok proti tomuhle souperi silny nebo slaby. Pod panely jsou znaky obou tymu: kdo bojuje (zlaty
-- obrys), kdo ceka a kdo padl (krizek). Po padu predstavi cedule dalsiho z tymu a karty se vymeni. Po souboji je misto karet vysledek (client/VysledekSouboje).
-- Prostredek zustava volny pro arenu: souboj v ni prehrava Controllers/Zapas a hlasi sem zivoty, stavy a casti
-- souboje, takze panely ukazuji vzdy to, co je prave videt. O souboji rozhoduje server (Systems/Souboje).
-- Kdyz podoby v arene nejsou (jeste nedorazily, chyba), pruh se ridi primo zpravami a hra pokracuje.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Gemy = require(script.Parent.Gemy)
local KartaUtoku = require(script.Parent.KartaUtoku)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local OknoBoj = require(script.Parent.OknoBoj)
local RadaSouboje = require(script.Parent.RadaSouboje)
local Styl = require(script.Parent.Styl)
local VysledekSouboje = require(script.Parent.VysledekSouboje)
local Zapas = require(script.Parent.Controllers.Zapas)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local PruhSouboje = {}

type Zprava = {
	udalost: string,
	patro: number,
	ja: Utoky.Bojovnik, -- kdo v tomhle tahu bojoval (i kdyz prave padl)
	souper: Utoky.Bojovnik,
	mujTym: { Utoky.Bojovnik },
	jehoTym: { Utoky.Bojovnik },
	muj: number, -- kolikaty z tymu bojuje po tahu
	jeho: number,
	padl: string?, -- "ja" nebo "souper": padleho uz vystridal dalsi
	dal: number?,
	mujNasobek: number?,
	mujTyp: string?,
	dostal: number?,
	jehoNasobek: number?,
	jehoTyp: string?,
	jevy: { vynechal: boolean?, stavJa: Zapas.StavBojovnika?, stavSouper: Zapas.StavBojovnika? }?,
	chysta: string?, -- zvlastni utok, ktery souper udela priste
	konec: string?,
	odmena: number?,
	gemy: number?,
	vejce: string?,
	vRuce: boolean?, -- vejce strazce se neveslo do hnizd, hrac ho nese
	titul: string?, -- veta po prvni vyhre nad strazcem
	klic: boolean?, -- prvni vyhra nad strazcem dungeonu dala klic
	koruna: number?, -- odveta krale: tahle vyhra dala korunu s timto cislem
}
export type Napojeni = {
	zacit: () -> boolean, -- zavre okno Battle; false = hrac ho mezitim zavrel sam
	hud: (videt: boolean) -> (), -- pocitadla a dlazdice Hud
	zpet: () -> (), -- znovu otevre okno Battle
}

local hex = Color3.fromHex
local BILA = Color3.new(1, 1, 1)
local SILNY, SLABY, BEZE, POMOC = Styl.ZELENA, Styl.CERVENA, Styl.DRAHA, Styl.TYRKYS
local ORANZOVA = hex("F0B432")
local FIALOVA = hex("8A5CB8")
local SIRKA, VYSKA = 760, 430
local NAHORE, KARTA, KONEC = 62, KartaUtoku.H, VysledekSouboje.VYSKA -- vysky hornich panelu, karet a vysledku
local PRST = 44
local CEKANI = 2 -- s, po kterych jde utok zadat znovu, kdyz server neodpovedel

type Strana = {
	ram: Frame,
	portret: Frame,
	jmeno: TextLabel,
	zivel1: Frame,
	zivel2: Frame,
	pruh: Frame,
	duch: Frame, -- svetla stopa, ktera ubyva se zpozdenim
	cislo: TextLabel,
	stavy: Frame,
	pomer: number,
	tym: { Znak },
}
type Znak = { f: Frame, obtah: UIStroke, portret: Frame, krizek: TextLabel }
type Karta = { k: KartaUtoku.Karta, t: TextButton, id: string, ceka: number, x: number }

-- Ktery zivel soupere dela utok silnym nebo slabym (jeho jmeno rika stitek na karte)
local function protiCemu(utok: { Druhy.Element }, souper: { Druhy.Element }, silny: boolean): Druhy.Element
	for _, zivel in souper do
		local n = Boj.nasobekElementu(utok, { zivel })
		if (silny and n > 1) or (not silny and n < 1) then
			return zivel
		end
	end
	return souper[1]
end

local jmenoUtoku = KartaUtoku.jmeno

function PruhSouboje.postavit(napojeni: Napojeni)
	local gui = Instance.new("ScreenGui")
	gui.Name = "FightBar"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 5
	gui.Enabled = false

	-- Klepnuti kamkoli preskoci nastup, po souboji dopocita odmeny
	local preskocit = Instance.new("TextButton")
	preskocit.Name = "Skip"
	preskocit.Size = UDim2.fromScale(1, 1)
	preskocit.BackgroundTransparency = 1
	preskocit.Text = ""
	preskocit.AutoButtonColor = false
	preskocit.Selectable = false
	preskocit.Visible = false
	preskocit.Parent = gui

	local meritka: { UIScale } = {}
	local function cast(jmeno: string, dole: boolean, vyska: number): Frame
		local f = Styl.ram(gui, jmeno, 0, 0, SIRKA, vyska)
		f.AnchorPoint = Vector2.new(0.5, if dole then 1 else 0)
		f.Position = UDim2.new(0.5, 0, if dole then 1 else 0, if dole then -6 else 4)
		f.ZIndex = 2
		local m = Instance.new("UIScale")
		m.Parent = f
		table.insert(meritka, m)
		return f
	end
	local horni = cast("Top", false, NAHORE)
	local dolni = cast("Bottom", true, KONEC + 34)

	---------------------------------------------------------------------------------------------
	-- Nahore: souperi a kdo je na tahu
	---------------------------------------------------------------------------------------------
	local PANEL = 284
	local function strana(jmenoRamu: string, x: number, zprava: boolean): Strana
		local ram = Styl.ram(horni, jmenoRamu, x, 0, PANEL, NAHORE, Styl.PANEL, 14)
		Styl.stin(ram)
		Styl.obtah(ram, Styl.OKRAJ, 3)
		local vyrez = Styl.ram(ram, "Face", if zprava then PANEL - 57 else 5, 4, 52, 52, Styl.KARTA, 11)
		local portret = Obrazky.misto(vyrez, UDim2.fromOffset(26, 26), 52)
		local od = if zprava then 8 else 63
		local jmeno = Styl.text(ram, "Title", od + (if zprava then 46 else 0), 3, 166, 24, 17, nil, if zprava then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left)
		local zivel1 = Obrazky.misto(ram, UDim2.fromOffset(if zprava then 19 else PANEL - 19, 15), 21)
		local zivel2 = Obrazky.misto(ram, UDim2.fromOffset(if zprava then 42 else PANEL - 42, 15), 21)
		local pozadi = Styl.ram(ram, "Bar", od, 29, 213, 24, Styl.DRAHA, 8)
		-- Souperuv pruh ubyva zprava doleva zrcadlove, oba tedy miri ke stredu
		local function vypln(jmeno_: string, barva: Color3): Frame
			local f = Styl.ram(pozadi, jmeno_, 0, 0, 0, 0, barva, 8)
			f.AnchorPoint = Vector2.new(if zprava then 1 else 0, 0)
			f.Position = UDim2.fromScale(if zprava then 1 else 0, 0)
			f.Size = UDim2.fromScale(1, 1)
			return f
		end
		local duch = vypln("Ghost", hex("FFE9C2"))
		local pruh = vypln("Fill", Styl.ZELENA)
		local cislo = Styl.text(pozadi, "Value", 0, 0, 213, 24, 17)
		cislo.ZIndex = 3
		cislo.TextStrokeColor3 = Styl.INK
		cislo.TextStrokeTransparency = 1
		-- Tym: tri male znaky pod panelem u kraje obrazovky, stavy vedle nich
		local tym: { Znak } = {}
		for i = 1, Boj.TYM do
			local f = Styl.ram(ram, "Team" .. i, if zprava then PANEL - 32 * (Boj.TYM + 1 - i) else (i - 1) * 32 + 2, NAHORE + 4, 29, 29, Styl.KARTA, 8)
			local obtah_ = Styl.obtah(f, Styl.OKRAJ, 2)
			local obraz = Obrazky.misto(f, UDim2.fromOffset(14, 14), 27)
			local krizek = Styl.text(f, "Down", 0, 0, 29, 29, 24, Styl.CERVENA)
			krizek.ZIndex = 4
			krizek.Text = "X"
			Styl.obrys(krizek, 2)
			tym[i] = { f = f, obtah = obtah_, portret = obraz, krizek = krizek }
		end
		local stavy = Styl.ram(ram, "Effects", if zprava then 0 else 102, NAHORE + 6, PANEL - 102, 24)
		Styl.rada(stavy, 5, if zprava then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left)
		return { ram = ram, portret = portret, jmeno = jmeno, zivel1 = zivel1, zivel2 = zivel2, pruh = pruh, duch = duch, cislo = cislo, stavy = stavy, pomer = 1, tym = tym }
	end
	local moje = strana("Mine", 0, false)
	local jeho = strana("Rival", 424, true)

	local tah = Styl.ram(horni, "Turn", 290, 8, 128, 44, Styl.VNITREK, 12)
	Styl.nastred(tah)
	Styl.stin(tah)
	Styl.obtah(tah, Styl.OKRAJ, 3)
	local tahText = Styl.text(tah, "Text", 4, 2, 120, 36, 21)

	local odejit = Styl.tlacitko(horni, "Leave", 716, 6, 40, 40, Styl.PANEL, 20, "Krizek", 19)
	local odejitPlocha = Instance.new("TextButton")
	odejitPlocha.Name = "Hit"
	odejitPlocha.AnchorPoint = Vector2.new(1, 0)
	odejitPlocha.Position = UDim2.fromOffset(44, -6)
	odejitPlocha.BackgroundTransparency = 1
	odejitPlocha.Text = ""
	odejitPlocha.Selectable = false
	odejitPlocha.ZIndex = 5
	odejitPlocha.Parent = odejit.t

	---------------------------------------------------------------------------------------------
	-- Dole: hlaska, karty utoku, predstaveni soupere a vysledek
	---------------------------------------------------------------------------------------------
	local CELKEM = KONEC + 34
	local hlaska = Styl.ram(dolni, "Ticker", 120, CELKEM - KARTA - 34, 520, 28, Styl.PANEL, 14)
	hlaska.BackgroundTransparency = 0.08
	Styl.nastred(hlaska)
	local hlaskaText = Styl.text(hlaska, "Text", 8, 1, 504, 26, 17)

	local karty: { Karta } = {}
	local radaKaret = Styl.ram(dolni, "Attacks", 0, CELKEM - KARTA, SIRKA, KARTA)
	local W = KartaUtoku.W
	local function mistoKarty(x: number, y: number): UDim2 -- karta je ukotvena za stred
		return UDim2.fromOffset(x + W / 2, y + KARTA / 2)
	end
	for i = 1, 2 + Utoky.SLOTU do
		local k = KartaUtoku.nova(radaKaret, "Attack" .. i, false)
		karty[i] = { k = k, t = k.t, id = "", ceka = 0, x = 0 }
	end

	local nastup = Styl.ram(dolni, "Intro", 90, CELKEM - 92, 580, 88, Styl.PANEL, 16)
	Styl.stin(nastup)
	Styl.obtah(nastup, Styl.OKRAJ, 4)
	local nastupPortret = Obrazky.misto(nastup, UDim2.fromOffset(48, 42), 70)
	local nastupJmeno = Styl.text(nastup, "Title", 96, 6, 400, 36, 29, nil, Enum.TextXAlignment.Left)
	local nastupPopis = Styl.text(nastup, "Story", 96, 42, 474, 36, 17, Styl.TEXT, Enum.TextXAlignment.Left)
	nastupPopis.TextWrapped = true
	local nastupZivel1 = Obrazky.misto(nastup, UDim2.fromOffset(554, 24), 28)
	local nastupZivel2 = Obrazky.misto(nastup, UDim2.fromOffset(520, 24), 28)

	local vysledek = VysledekSouboje.postavit(dolni, CELKEM - KONEC)

	---------------------------------------------------------------------------------------------
	-- Stav
	---------------------------------------------------------------------------------------------
	local bezi = false
	local posledni: Zprava? = nil
	local hrajeSe = false -- v arene probiha nastup nebo tah
	local uvod = false
	local dohrano = false -- vysledek uz je na obrazovce
	local cekaDo: number? = nil -- utok odeslany serveru
	local poslano = 0
	local predem: string? = nil -- utok vybrany behem prehravani, odesle se hned po nem
	local klid = 0 -- jak dlouho se v arene nic nedeje, i kdyz by melo
	local vyskaDole = KARTA + 34

	local function rozmery()
		local v = gui.AbsoluteSize
		if v.X < 1 or v.Y < 1 then
			return
		end
		local m = math.clamp(math.min((v.X - 12) / (SIRKA + 8), v.Y / VYSKA), 0.4, 1.35)
		for _, meritko in meritka do
			meritko.Scale = m
		end
		local plocha = math.max(44, PRST / m + 4)
		odejitPlocha.Size = UDim2.fromOffset(plocha, plocha)
		local kamera = workspace.CurrentCamera
		local cela = if kamera then kamera.ViewportSize.Y else v.Y
		local shora = GuiService:GetGuiInset().Y
		Zapas.vyrez((shora + 4 + (NAHORE + 6) * m) / cela, (shora + v.Y - 6 - vyskaDole * m) / cela)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rozmery)

	local function naTahu(popis: string, barva: Color3)
		if tahText.Text ~= popis then
			tahText.Text = popis
			Styl.poskocit(tah, 1.18)
		end
		tah.BackgroundColor3 = barva
	end

	local function rict(popis: string, barva: Color3?)
		hlaska.Visible = popis ~= ""
		hlaskaText.TextColor3 = barva or Styl.TEXT
		if hlaskaText.Text ~= popis then
			hlaskaText.Text = popis
		end
	end

	local function zivoty(muj: boolean, kolik: number, max: number)
		local s = if muj then moje else jeho
		local pomer = math.clamp(kolik / math.max(max, 1), 0, 1)
		local ubylo = pomer < s.pomer
		s.pomer = pomer
		s.cislo.Text = `{Styl.sCarkami(kolik)} / {Styl.sCarkami(max)}`
		s.pruh.BackgroundColor3 = if pomer > 0.5 then Styl.ZELENA elseif pomer > 0.2 then ORANZOVA else Styl.CERVENA
		local cil = UDim2.fromScale(pomer, 1)
		TweenService:Create(s.pruh, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = cil }):Play()
		TweenService:Create(s.duch, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, if ubylo then 0.35 else 0), { Size = cil }):Play()
		if ubylo then
			-- Zasazeny portret blikne a trhne sebou
			Styl.poskocit(s.portret, 0.78)
			local vyrez = s.portret.Parent :: Frame
			vyrez.BackgroundColor3 = Styl.CERVENA
			TweenService:Create(vyrez, TweenInfo.new(0.5), { BackgroundColor3 = Styl.KARTA }):Play()
		end
	end

	local function stavy(muj: boolean, stav: Zapas.StavBojovnika?)
		local s = if muj then moje else jeho
		for _, prvek in s.stavy:GetChildren() do
			if prvek:IsA("Frame") then
				prvek:Destroy()
			end
		end
		local function cip(klic: string, popis: string, barva: Color3)
			local f = Styl.ram(s.stavy, klic, 0, 0, 0, 24, barva, 8)
			f.AutomaticSize = Enum.AutomaticSize.X
			local okraje = Instance.new("UIPadding")
			okraje.PaddingLeft, okraje.PaddingRight = UDim.new(0, 5), UDim.new(0, 8)
			okraje.Parent = f
			Styl.obtah(f, Styl.OKRAJ, 2)
			Styl.rada(f, 4)
			Styl.znak(f, klic, 18, 1)
			Styl.volnyText(f, "Text", 22, 15, nil, 2).Text = popis
		end
		if not stav then
			return
		end
		if (stav.hori or 0) > 0 then
			cip("Plamen", Texty.BOJ.hori, SLABY)
		end
		if (stav.stit or 0) > 0 then
			cip("Stit", Texty.BOJ.stit, POMOC)
		end
		if stav.posila then
			cip("Posila", Texty.BOJ.posila, FIALOVA)
		end
	end

	-- Kdo prave stoji na kolbisti. poTahu = i s tim, kdo vystridal padleho; jinak kdo tah odehral.
	local function naKolbisti(z: Zprava, muj: boolean, poTahu: boolean): (Utoky.Bojovnik, number)
		local tym, kdo = if muj then z.mujTym else z.jehoTym, if muj then z.muj else z.jeho
		if not poTahu and z.padl == (if muj then "ja" else "souper") then
			kdo -= 1
		end
		return tym[kdo] or (if muj then z.ja else z.souper), kdo
	end

	-- Jmeno strazce ma jen posledni z tymu soupere, ostatni jmeno sveho druhu
	local function strazceJmeno(z: Zprava, kdo: number): string?
		return if kdo >= #z.jehoTym then Boj.jmenoSoupere(z.patro) else nil
	end

	local function jmeno(z: Zprava, muj: boolean, poTahu: boolean): string
		local b, kdo = naKolbisti(z, muj, poTahu)
		local druh = Druhy.najit(b.druh)
		return (if muj then nil else strazceJmeno(z, kdo)) or (if druh then druh.jmeno else "?")
	end

	-- Znaky tymu: kdo je pred bojujicim, uz padl. padl = i ten na kolbisti prave padl.
	local function znakyTymu(z: Zprava, muj: boolean, poTahu: boolean, padl: boolean)
		local tym = if muj then z.mujTym else z.jehoTym
		local _, kdo = naKolbisti(z, muj, poTahu)
		for i, znak in (if muj then moje else jeho).tym do
			local b = tym[i]
			znak.f.Visible = b ~= nil and #tym > 1
			if b then
				if not muj then
					znak.f.Position = UDim2.fromOffset(PANEL - 32 * (#tym + 1 - i), NAHORE + 4)
				end
				local venku = i < kdo or (i == kdo and padl)
				local bojuje = i == kdo and not padl
				Obrazky.portret(znak.portret, b.druh, false, if not muj and strazceJmeno(z, i) then math.max(3, Druhy.faze(b.level)) else Druhy.faze(b.level))
				znak.krizek.Visible = venku
				znak.f.BackgroundColor3 = if venku then Styl.VYPNUTA elseif bojuje then Styl.VYBRANA else Styl.KARTA
				znak.obtah.Color = if bojuje then Styl.ZLATA else Styl.OKRAJ
				znak.obtah.Thickness = if bojuje then 3 else 2
			end
		end
	end

	local function elementy(znak1: Frame, znak2: Frame, druh: Druhy.Druh?)
		znak1.Visible = druh ~= nil
		znak2.Visible = druh ~= nil and druh.elementy[2] ~= nil
		if druh then
			Obrazky.nastav(znak1, druh.elementy[1])
			if druh.elementy[2] then
				Obrazky.nastav(znak2, druh.elementy[2])
			end
		end
	end

	-- Panely podle toho, kdo stoji na kolbisti (po tahu)
	local function predstavit(z: Zprava)
		local ja, souper = naKolbisti(z, true, true), naKolbisti(z, false, true)
		local strazce = strazceJmeno(z, z.jeho)
		Obrazky.portret(moje.portret, ja.druh, false, Druhy.faze(ja.level))
		Obrazky.portret(jeho.portret, souper.druh, false, if strazce then math.max(3, Druhy.faze(souper.level)) else Druhy.faze(souper.level))
		moje.jmeno.Text = Texty.level(jmeno(z, true, true), ja.level)
		jeho.jmeno.Text = Texty.level(jmeno(z, false, true), souper.level)
		jeho.jmeno.TextColor3 = if strazce then Styl.ZLATA else hex("FFB3A8")
		elementy(moje.zivel1, moje.zivel2, Druhy.najit(ja.druh))
		elementy(jeho.zivel1, jeho.zivel2, Druhy.najit(souper.druh))
		znakyTymu(z, true, true, ja.zivoty <= 0)
		znakyTymu(z, false, true, souper.zivoty <= 0)
	end

	-- Velka cedule pri nastupu: kdo prave prisel. dalsi = vystridal padleho.
	local function cedule(z: Zprava, muj: boolean, dalsi: boolean)
		local b, kdo = naKolbisti(z, muj, true)
		local strazce = if muj then nil else strazceJmeno(z, kdo)
		Obrazky.portret(nastupPortret, b.druh, false, if strazce then math.max(3, Druhy.faze(b.level)) else Druhy.faze(b.level))
		nastupJmeno.Text = Texty.level(jmeno(z, muj, true), b.level)
		nastupJmeno.TextColor3 = if strazce then Styl.ZLATA elseif muj then hex("9BF0B4") else hex("FFB3A8")
		nastupPopis.Text = if dalsi then (if muj then Texty.TYM.mujNastup(#z.mujTym - kdo) else Texty.TYM.jehoNastup(#z.jehoTym - kdo))
			elseif muj then (if UserInputService.PreferredInput == Enum.PreferredInput.Touch then Texty.PRESKOCIT_KLEP
				elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then Texty.PRESKOCIT_OVLADAC
				else Texty.PRESKOCIT_KLIK)
			else Boj.etapa(z.patro).uvod
		elementy(nastupZivel1, nastupZivel2, Druhy.najit(b.druh))
		nastup.Visible = true
		-- Vjede ze strany, na ktere bojovnik stoji
		nastup.Position = UDim2.fromOffset(if muj then -260 else 440, CELKEM - 92)
		TweenService:Create(nastup, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(90, CELKEM - 92) }):Play()
	end

	local function obtahnout()
		for _, k in karty do
			local vybrana = predem ~= nil and k.id == predem
			k.k.obtah.Color = if vybrana then Styl.VYBER else Styl.OKRAJ
			k.k.obtah.Thickness = if vybrana then 5 else 3
		end
	end

	-- Karty podle posledni zpravy. zive = hrac je na tahu.
	local function ukazatKarty(z: Zprava, vyskocit: boolean)
		local ja = naKolbisti(z, true, true)
		local mujDruh, jehoDruh = Druhy.najit(ja.druh), Druhy.najit((naKolbisti(z, false, true)).druh)
		if not mujDruh or not jehoDruh then
			return
		end
		local naucene = ja.utoky or {}
		local pocet = 2 + math.min(#naucene, Utoky.SLOTU)
		local krok = 192
		local od = (SIRKA - pocet * krok + 8) / 2
		for i, k in karty do
			k.t.Visible = i <= pocet
			if i > pocet then
				k.id = ""
				continue
			end
			local n = naucene[i - 2]
			local u = if n then Utoky.najit(n.id) else nil
			local utocnyZivel: { Druhy.Element }? = if i == 2 then mujDruh.elementy elseif u and u.zivel then { u.zivel } else nil
			k.id = if i == 1 then "zakladni" elseif i == 2 then "element" elseif n then n.id else ""
			k.ceka = if n then n.ceka else 0
			local karta = k.k
			KartaUtoku.vzhled(karta, k.id, mujDruh, Boj.zivelUtoku(mujDruh.elementy, jehoDruh.elementy))
			-- Stitek s vyhodou: stejny vypocet jako na serveru
			local utoci = u == nil or #u.zasahy > 0
			local nasobek = if utocnyZivel then Boj.nasobekElementu(utocnyZivel, jehoDruh.elementy) else 1
			if not utoci then
				karta.stitek.BackgroundColor3 = POMOC
				karta.stitekText.Text = Texty.BOJ.pomoc
			elseif utocnyZivel and nasobek ~= 1 then
				karta.stitek.BackgroundColor3 = if nasobek > 1 then SILNY else SLABY
				local jmenoZivlu = Druhy.JMENA_ELEMENTU[protiCemu(utocnyZivel, jehoDruh.elementy, nasobek > 1)]
				karta.stitekText.Text = if nasobek > 1 then Texty.BOJ.silny(jmenoZivlu) else Texty.BOJ.slaby(jmenoZivlu)
			else
				karta.stitek.BackgroundColor3 = BEZE
				karta.stitekText.Text = Texty.BOJ.beze
			end
			karta.clona.Visible = k.ceka > 0
			karta.clonaText.Text = Texty.BOJ.nabiji(k.ceka)
			k.x = od + (i - 1) * krok
			k.t.Position = mistoKarty(k.x, 0)
			if vyskocit then
				k.t.Position = mistoKarty(k.x, KARTA + 30)
				TweenService:Create(k.t, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, (i - 1) * 0.06), { Position = mistoKarty(k.x, 0) }):Play()
			end
		end
		obtahnout()
	end

	local function poslat(id: string)
		predem = nil
		poslano = os.clock()
		cekaDo = poslano + CEKANI
		naTahu(Texty.BOJ.mujUtok, Styl.MODRA)
		Sit.zprava("SoubojUtok"):FireServer(id)
	end

	-- Vysledek misto karet
	local function ukazatVysledek(z: Zprava)
		if dohrano then
			return
		end
		dohrano = true
		hrajeSe, uvod, predem, cekaDo = false, false, nil, nil
		nastup.Visible = false
		radaKaret.Visible = false
		rict("")
		local vyhra = z.konec == "vyhra"
		naTahu(if vyhra then Texty.VYHRA else Texty.BOJ.konec, if vyhra then Styl.ZELENA else Styl.VYPNUTA)
		zivoty(true, math.max(0, z.ja.zivoty), z.ja.maxZivoty)
		zivoty(false, math.max(0, z.souper.zivoty), z.souper.maxZivoty)
		stavy(true, nil)
		stavy(false, nil)
		znakyTymu(z, true, true, not vyhra)
		znakyTymu(z, false, true, vyhra)
		-- Rada po prohre se pocita z toho, co hrac doma ma (posledni zprava Stav)
		local rada: RadaSouboje.Rada? = nil
		local stav, bojoval = OknoBoj.souboj()
		if not vyhra then
			local zivlovy = z.mujTyp ~= nil and z.mujTyp ~= "zakladni"
			rada = RadaSouboje.vybrat(z.ja, z.souper, if z.jeho >= #z.jehoTym then z.patro else 0, zivlovy and (z.mujNasobek or 1) < 1, if stav then stav.tvorove else {}, bojoval, z.jehoTym)
		end
		vysledek.ukazat({
			vyhra = vyhra, patro = z.patro, ja = z.ja, souper = z.souper, jmenoSoupere = jmeno(z, false, true),
			mujTym = z.mujTym, jehoTym = z.jehoTym, muj = z.muj, jeho = z.jeho,
			odmena = z.odmena or 0, gemy = Gemy.kolik(z.gemy), vejce = z.vejce, vRuce = z.vRuce, titul = z.titul, koruna = z.koruna,
			rada = rada, dojo = stav ~= nil and stav.dojo ~= nil,
			klic = z.klic == true, postup = stav, zony = if stav then stav.zony else {},
		})
		preskocit.Visible = vysledek.bezi()
		vyskaDole = KONEC
		rozmery()
	end

	-- Hrac je na tahu: karty podle posledni zpravy, varovani pred zvlastnim utokem soupere
	local function naRade()
		local z = posledni
		if not z or dohrano then
			return
		end
		if z.konec then
			ukazatVysledek(z)
			return
		end
		local poNastupu = uvod or not radaKaret.Visible
		hrajeSe, uvod = false, false
		preskocit.Visible = false
		nastup.Visible = false
		radaKaret.Visible = true
		predstavit(z)
		ukazatKarty(z, poNastupu)
		local chysta = if z.chysta then Utoky.najit(z.chysta) else nil
		if chysta then
			rict(Texty.utokChysta(jmeno(z, false, true), chysta.jmeno), Styl.ZLATA)
			Styl.poskocit(hlaska, 1.08)
		else
			rict(Texty.SOUBOJ_ZACINA)
		end
		-- Utok vybrany uz behem prehravani
		local id = predem
		predem = nil
		if id then
			for _, k in karty do
				if k.id == id and k.ceka <= 0 then
					poslat(id)
					obtahnout()
					return
				end
			end
		end
		obtahnout()
		naTahu(Texty.BOJ.tvujTah, Styl.ZELENA)
	end

	-- Podoby v arene nejsou nebo se zasekly: panely dozenou skutecny stav a hraje se dal
	local function dohnat()
		local z = posledni
		if not z then
			return
		end
		predstavit(z)
		local ja, souper = naKolbisti(z, true, true), naKolbisti(z, false, true)
		zivoty(true, math.max(0, ja.zivoty), ja.maxZivoty)
		zivoty(false, math.max(0, souper.zivoty), souper.maxZivoty)
		local jevy = z.jevy
		stavy(true, if jevy then jevy.stavJa else nil)
		stavy(false, if jevy then jevy.stavSouper else nil)
		naRade()
	end

	local function skoncit(znovu: boolean)
		if not bezi then
			return
		end
		bezi = false
		posledni, predem, cekaDo = nil, nil, nil
		hrajeSe, uvod, dohrano = false, false, false
		gui.Enabled = false
		vysledek.skryt()
		Sit.zprava("SoubojKonec"):FireServer()
		GuiService.TouchControlsEnabled = true
		napojeni.hud(true)
		Zapas.sledovat(false)
		if znovu then
			napojeni.zpet()
		end
	end

	local function zacit(z: Zprava)
		bezi = true
		dohrano, hrajeSe, uvod = false, true, true
		predem, cekaDo, klid = nil, nil, 0
		vyskaDole = KARTA + 34
		vysledek.skryt()
		radaKaret.Visible = false
		nastup.Visible = false
		preskocit.Visible = true
		rict("")
		predstavit(z)
		moje.pomer, jeho.pomer = 0, 0 -- prvni nastaveni neblika jako zasah
		zivoty(true, z.ja.zivoty, z.ja.maxZivoty)
		zivoty(false, z.souper.zivoty, z.souper.maxZivoty)
		stavy(true, nil)
		stavy(false, nil)
		naTahu(Texty.BOJ.proti, Styl.CERVENA)
		gui.Enabled = true
		rozmery()
		GuiService.TouchControlsEnabled = false -- joystick by lezel pres arenu
		napojeni.hud(false)
		Zapas.sledovat(true)
		Zapas.pripomenout()
	end

	Zapas.poslouchat({
		zivoty = function(muj: boolean, kolik: number, max: number)
			if bezi and not dohrano then
				zivoty(muj, kolik, max)
			end
		end,
		stavy = function(muj: boolean, stav: Zapas.StavBojovnika?)
			if bezi and not dohrano then
				stavy(muj, stav)
			end
		end,
		faze = function(faze: string)
			local z = posledni
			if not bezi or not z or dohrano then
				return
			end
			klid = 0
			if faze == "uvodSouper" or faze == "uvodJa" then
				hrajeSe, uvod = true, true
				preskocit.Visible = true
				radaKaret.Visible = false
				rict("")
				cedule(z, faze == "uvodJa", false)
			elseif faze == "padlJa" or faze == "padlSouper" then
				hrajeSe = true
				local muj = faze == "padlJa"
				if muj then
					predem = nil -- vybrany utok patril padlemu
				end
				preskocit.Visible = true -- klepnuti stridani zrychli
				znakyTymu(z, muj, false, true)
				naTahu(Texty.TYM.padl, if muj then Styl.CERVENA else Styl.ZELENA)
				rict(Texty.TYM.padlKdo(jmeno(z, muj, false)), if muj then hex("FFB3A8") else Styl.ZLATA)
				radaKaret.Visible = false
			elseif faze == "dalsiJa" or faze == "dalsiSouper" then
				hrajeSe = true
				radaKaret.Visible = false
				predstavit(z)
				naTahu(Texty.TYM.dalsi, Styl.MODRA)
				rict(Texty.TYM.nastupuje(jmeno(z, faze == "dalsiJa", true)), Styl.ZLATA)
				cedule(z, faze == "dalsiJa", true)
			elseif faze == "volno" then
				naRade()
			elseif faze == "vyhra" or faze == "prohra" then
				if z.konec then
					ukazatVysledek(z)
				end
			else
				hrajeSe = true
				if uvod then
					uvod = false
					nastup.Visible = false
				end
				preskocit.Visible = true -- klepnuti mimo karty tah zrychli
				if faze == "ja" then
					naTahu(Texty.BOJ.mujUtok, Styl.MODRA)
					rict(Texty.utokZasah(jmeno(z, true, false), jmenoUtoku(z.mujTyp), z.dal or 0, z.mujNasobek or 1))
				elseif faze == "souper" then
					naTahu(Texty.BOJ.jehoTah, Styl.CERVENA)
					rict(Texty.utokZasah(jmeno(z, false, false), jmenoUtoku(z.jehoTyp), z.dostal or 0, z.jehoNasobek or 1), hex("FFB3A8"))
				elseif faze == "vynechal" then
					rict(`{jmeno(z, false, false)}: {Texty.UTOK_OMRACEN}`, Styl.ZLATA)
				end
			end
		end,
	})

	Sit.zprava("Souboj").OnClientEvent:Connect(function(z: Zprava)
		if z.udalost == "zacatek" or not bezi then
			if not bezi and not napojeni.zacit() then
				-- Okno se mezitim zavrelo: souboj nema kdo ridit, at v arene nikdo nezustane stat
				Sit.zprava("SoubojKonec"):FireServer()
				return
			end
			posledni = z
			zacit(z)
			return
		end
		posledni = z
		cekaDo = nil
		hrajeSe = true
		klid = 0
	end)

	---------------------------------------------------------------------------------------------
	-- Ovladani
	---------------------------------------------------------------------------------------------
	for _, k in karty do
		k.t.Activated:Connect(function()
			-- Dvojklik nesmi rovnou objednat i dalsi utok
			if not bezi or dohrano or k.id == "" or cekaDo or os.clock() - poslano < 0.5 then
				return
			end
			if k.ceka > 0 and not hrajeSe then
				Styl.poskocit(k.k.clonaText, 1.25) -- jeste se nabiji
				return
			end
			Zvuky.hrat("klik")
			Styl.poskocit(k.t, 0.93)
			if hrajeSe then
				-- Vyber dopredu: zbytek tahu se dohraje rychleji. Druhe klepnuti ho zrusi.
				predem = if predem == k.id then nil else k.id
				obtahnout()
				Zapas.pospichat()
				return
			end
			poslat(k.id)
			obtahnout()
		end)
	end
	-- Okno otevrene klikem ve svete by karty zakrylo: behem souboje se hned zase zavre
	Okna.poZmene(function(jmeno: string?)
		if jmeno and bezi then
			task.defer(function()
				if bezi then
					Okna.zavrit()
				end
			end)
		end
	end)
	local function preskoc()
		if uvod or (hrajeSe and not dohrano) then
			Zapas.pospichat()
		elseif dohrano then
			vysledek.dokoncit()
		end
	end
	preskocit.Activated:Connect(preskoc)
	-- Ovladac nema cim klepnout do plochy: preskakuje tlacitkem B jako u filmu (Sceny)
	UserInputService.InputBegan:Connect(function(vstup: InputObject)
		if vstup.KeyCode == Enum.KeyCode.ButtonB and bezi and preskocit.Visible then
			preskoc()
		end
	end)
	local function odchod()
		Zvuky.hrat("klik")
		skoncit(false)
	end
	odejit.t.Activated:Connect(odchod)
	odejitPlocha.Activated:Connect(odchod)
	vysledek.dal.t.Activated:Connect(function()
		if dohrano then
			Zvuky.hrat("klik")
			skoncit(true)
		end
	end)

	RunService.Heartbeat:Connect(function(dt: number)
		if not bezi then
			return
		end
		local ted = os.clock()
		if cekaDo and ted > cekaDo then
			cekaDo = nil
			predem = nil
			if not hrajeSe then
				naRade()
			end
		end
		if hrajeSe and not dohrano then
			klid = if Zapas.hraje() then 0 else klid + dt
			if klid > 1.8 then
				klid = 0
				dohnat()
			end
		end
		-- Na tahu: stitek dycha a nabite karty se lehce pohupuji
		local ceka = not hrajeSe and not dohrano and cekaDo == nil
		tahText.TextColor3 = BILA
		for i, k in karty do
			k.k.znak.Rotation = if ceka and k.ceka <= 0 then math.sin(ted * 3 + i) * 5 else 0
			k.t.BackgroundTransparency = if ceka or predem == k.id then 0 else 0.25
		end
		jeho.portret.Rotation = if hrajeSe then math.sin(ted * 9) * 3 else 0
		if dohrano then
			vysledek.snimek()
			preskocit.Visible = vysledek.bezi()
			vysledek.dal.t.Rotation = if ted % 3 < 0.4 then math.sin(ted % 3 * 45) * 2 else 0
		end
	end)

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return PruhSouboje
