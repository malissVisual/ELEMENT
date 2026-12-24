--!strict
-- Ovladani souboje pres obrazovku (24. 12., drive pruh v Hud.postavitSouboj). Nahore portrety a velke zivoty
-- obou souperu se stavy, mezi nimi kdo je na tahu. Dole karty 2 az 4 utoku: obrazek, ucinek, zivel a stitek,
-- jestli je utok proti tomuhle souperi silny nebo slaby. Po souboji je misto karet vysledek (client/VysledekSouboje).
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
	ja: Utoky.Bojovnik,
	souper: Utoky.Bojovnik,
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
	koruna: number?, -- odveta krale: tahle vyhra dala korunu s timto cislem
}
export type Napojeni = {
	zacit: () -> boolean, -- zavre okno Battle; false = hrac ho mezitim zavrel sam
	hud: (videt: boolean) -> (), -- pocitadla a dlazdice Hud
	zpet: () -> (), -- znovu otevre okno Battle
}

local hex = Color3.fromHex
local BILA = Color3.new(1, 1, 1)
local SILNY, SLABY, BEZE, POMOC = hex("1E8A50"), hex("B23A48"), hex("3A5578"), hex("2C7F9E")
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
}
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
		Styl.okraj(ram, NAHORE, 4)
		Styl.obtah(ram, Styl.INK, 3)
		local vyrez = Styl.ram(ram, "Face", if zprava then PANEL - 57 else 5, 4, 52, 52, Styl.KARTA, 11)
		local portret = Obrazky.misto(vyrez, UDim2.fromOffset(26, 26), 52)
		local od = if zprava then 8 else 63
		local jmeno = Styl.text(ram, "Title", od + (if zprava then 46 else 0), 3, 166, 24, 17, nil, if zprava then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left)
		local zivel1 = Obrazky.misto(ram, UDim2.fromOffset(if zprava then 19 else PANEL - 19, 15), 21)
		local zivel2 = Obrazky.misto(ram, UDim2.fromOffset(if zprava then 42 else PANEL - 42, 15), 21)
		local pozadi = Styl.ram(ram, "Bar", od, 29, 213, 24, Styl.INK, 8)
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
		cislo.TextStrokeTransparency = 0.3
		local stavy = Styl.ram(ram, "Effects", 0, NAHORE + 4, PANEL, 24)
		Styl.rada(stavy, 5, if zprava then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left)
		return { ram = ram, portret = portret, jmeno = jmeno, zivel1 = zivel1, zivel2 = zivel2, pruh = pruh, duch = duch, cislo = cislo, stavy = stavy, pomer = 1 }
	end
	local moje = strana("Mine", 0, false)
	local jeho = strana("Rival", 424, true)

	local tah = Styl.ram(horni, "Turn", 290, 8, 128, 44, Styl.VNITREK, 12)
	Styl.nastred(tah)
	Styl.okraj(tah, 44, 4)
	Styl.obtah(tah, Styl.INK, 3)
	local tahText = Styl.text(tah, "Text", 4, 2, 120, 36, 21)

	local odejit = Styl.tlacitko(horni, "Leave", 716, 6, 40, 40, Styl.CERVENA, 20)
	odejit.napis.Text = "X"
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
	local hlaska = Styl.ram(dolni, "Ticker", 120, CELKEM - KARTA - 34, 520, 28, Styl.INK, 10)
	hlaska.BackgroundTransparency = 0.2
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
	Styl.okraj(nastup, 88, 5)
	Styl.obtah(nastup, Styl.INK, 4)
	local nastupPortret = Obrazky.misto(nastup, UDim2.fromOffset(48, 42), 70)
	local nastupJmeno = Styl.text(nastup, "Title", 96, 6, 400, 36, 29, nil, Enum.TextXAlignment.Left)
	local nastupPopis = Styl.text(nastup, "Story", 96, 42, 474, 36, 17, Styl.KREM, Enum.TextXAlignment.Left)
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
		hlaskaText.TextColor3 = barva or Styl.KREM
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
			Styl.obtah(f, Styl.INK, 2)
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

	local function jmenoSoupere(z: Zprava): string
		local druh = Druhy.najit(z.souper.druh)
		return Boj.jmenoSoupere(z.patro) or (if druh then druh.jmeno else "?")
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

	local function predstavit(z: Zprava)
		local mujDruh, jehoDruh = Druhy.najit(z.ja.druh), Druhy.najit(z.souper.druh)
		local strazce = Boj.jmenoSoupere(z.patro)
		Obrazky.portret(moje.portret, z.ja.druh, false, Druhy.faze(z.ja.level))
		Obrazky.portret(jeho.portret, z.souper.druh, false, if strazce then 3 else Druhy.faze(z.souper.level))
		moje.jmeno.Text = Texty.level(if mujDruh then mujDruh.jmeno else "?", z.ja.level)
		jeho.jmeno.Text = Texty.level(jmenoSoupere(z), z.souper.level)
		jeho.jmeno.TextColor3 = if strazce then Styl.ZLATA else hex("FFB3A8")
		elementy(moje.zivel1, moje.zivel2, mujDruh)
		elementy(jeho.zivel1, jeho.zivel2, jehoDruh)
	end

	-- Velka cedule pri nastupu: kdo prave prisel
	local function cedule(z: Zprava, muj: boolean)
		local b = if muj then z.ja else z.souper
		local druh = Druhy.najit(b.druh)
		local strazce = if muj then nil else Boj.jmenoSoupere(z.patro)
		Obrazky.portret(nastupPortret, b.druh, false, if strazce then 3 else Druhy.faze(b.level))
		nastupJmeno.Text = Texty.level(if muj then (if druh then druh.jmeno else "?") else jmenoSoupere(z), b.level)
		nastupJmeno.TextColor3 = if strazce then Styl.ZLATA elseif muj then hex("9BF0B4") else hex("FFB3A8")
		nastupPopis.Text = if muj then (if UserInputService.PreferredInput == Enum.PreferredInput.Touch then Texty.PRESKOCIT_KLEP else Texty.PRESKOCIT_KLIK) else Boj.etapa(z.patro).uvod
		elementy(nastupZivel1, nastupZivel2, druh)
		nastup.Visible = true
		-- Vjede ze strany, na ktere bojovnik stoji
		nastup.Position = UDim2.fromOffset(if muj then -260 else 440, CELKEM - 92)
		TweenService:Create(nastup, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(90, CELKEM - 92) }):Play()
	end

	local function obtahnout()
		for _, k in karty do
			local vybrana = predem ~= nil and k.id == predem
			k.k.obtah.Color = if vybrana then Styl.ZLATA else Styl.INK
			k.k.obtah.Thickness = if vybrana then 5 else 3
		end
	end

	-- Karty podle posledni zpravy. zive = hrac je na tahu.
	local function ukazatKarty(z: Zprava, vyskocit: boolean)
		local mujDruh, jehoDruh = Druhy.najit(z.ja.druh), Druhy.najit(z.souper.druh)
		if not mujDruh or not jehoDruh then
			return
		end
		local naucene = z.ja.utoky or {}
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
			KartaUtoku.vzhled(karta, k.id, mujDruh)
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
		-- Rada po prohre se pocita z toho, co hrac doma ma (posledni zprava Stav)
		local rada: RadaSouboje.Rada? = nil
		local stav, bojoval = OknoBoj.souboj()
		if not vyhra then
			local zivlovy = z.mujTyp ~= nil and z.mujTyp ~= "zakladni"
			rada = RadaSouboje.vybrat(z.ja, z.souper, z.patro, zivlovy and (z.mujNasobek or 1) < 1, if stav then stav.tvorove else {}, bojoval)
		end
		vysledek.ukazat({
			vyhra = vyhra, patro = z.patro, ja = z.ja, souper = z.souper, jmenoSoupere = jmenoSoupere(z),
			odmena = z.odmena or 0, gemy = z.gemy or 0, vejce = z.vejce, vRuce = z.vRuce, titul = z.titul, koruna = z.koruna,
			rada = rada, dojo = stav ~= nil and stav.dojo ~= nil,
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
		ukazatKarty(z, poNastupu)
		local chysta = if z.chysta then Utoky.najit(z.chysta) else nil
		if chysta then
			rict(Texty.utokChysta(jmenoSoupere(z), chysta.jmeno), Styl.ZLATA)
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
		zivoty(true, math.max(0, z.ja.zivoty), z.ja.maxZivoty)
		zivoty(false, math.max(0, z.souper.zivoty), z.souper.maxZivoty)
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
			local mujDruh = Druhy.najit(z.ja.druh)
			if faze == "uvodSouper" or faze == "uvodJa" then
				hrajeSe, uvod = true, true
				preskocit.Visible = true
				radaKaret.Visible = false
				rict("")
				cedule(z, faze == "uvodJa")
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
					preskocit.Visible = false
				end
				if faze == "ja" then
					naTahu(Texty.BOJ.mujUtok, Styl.MODRA)
					rict(Texty.utokZasah(if mujDruh then mujDruh.jmeno else "?", jmenoUtoku(z.mujTyp), z.dal or 0, z.mujNasobek or 1))
				elseif faze == "souper" then
					naTahu(Texty.BOJ.jehoTah, Styl.CERVENA)
					rict(Texty.utokZasah(jmenoSoupere(z), jmenoUtoku(z.jehoTyp), z.dostal or 0, z.jehoNasobek or 1), hex("FFB3A8"))
				elseif faze == "vynechal" then
					rict(`{jmenoSoupere(z)}: {Texty.UTOK_OMRACEN}`, Styl.ZLATA)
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
	preskocit.Activated:Connect(function()
		if uvod then
			Zapas.pospichat()
		elseif dohrano then
			vysledek.dokoncit()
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
		tahText.TextColor3 = if ceka then Styl.KREM:Lerp(Styl.ZLATA, 0.5 + 0.5 * math.sin(ted * 5)) else BILA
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
