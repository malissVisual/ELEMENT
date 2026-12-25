--!strict
-- Ovladani souboje pres obrazovku. Nahore jeden pruh: portrety a zivoty obou souperu, mezi nimi misto a patro.
-- Pod pruhem je zbytek obou tymu (padly ma krizek) a stavy. Dole podnos s kartami 2 az 4 utoku a nad nim jedina
-- hlaska: co se deje nebo co ma hrac udelat. Po padu predstavi cedule dalsiho z tymu a karty se vymeni.
-- Po souboji je misto karet vysledek (client/VysledekSouboje).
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
local Zivly = require(script.Parent.Zivly)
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

local SIRKA, VYSKA = VysledekSouboje.SIRKA, 430
local NAHORE, BOK, PRUH_X = 60, 320, 52 -- horni pruh: vyska, sirka jedne strany, odkud zacina
local PODNOS, HLASKA, KONEC = KartaUtoku.H + 24, 32, VysledekSouboje.VYSKA -- vysky dole
local CELKEM = PODNOS + 8 + HLASKA -- cela spodni cast; vysledek je nizsi
local NASTUP_W, NASTUP_UZKY = 640, 420 -- cedule s pribehem soupere; s jednou kratkou vetou
local LAVICKA = 40 -- portret cekajiciho mazlicka pod pruhem
local PRST = 44
local CEKANI = 2 -- s, po kterych jde utok zadat znovu, kdyz server neodpovedel

type Portret = { f: Frame, portret: Frame, padl: Frame }
type Strana = {
	tvar: Portret,
	blik: Frame, -- cervene bliknuti pri zasahu
	jmeno: TextLabel,
	level: TextLabel,
	koruna: Frame, -- jen strazce a kral
	zivel1: Frame,
	zivel2: Frame,
	pruh: Frame,
	duch: Frame, -- svetla stopa, ktera ubyva se zpozdenim
	stavy: { [string]: Frame },
	cislo: TextLabel,
	pomer: number,
	tym: { Portret }, -- ostatni z tymu pod pruhem
}
type Karta = { k: KartaUtoku.Karta, t: TextButton, id: string, ceka: number }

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

-- Mazlicek pred obrazkem sveho zivlu. Portret ma kolem sebe volny okraj, proto je vetsi nez ramecek a ten ho orizne.
-- lavicka = ceka pod pruhem nad svetem: tmavy okraj a po padu krizek (kdo bojuje, ma misto nej zivoty na nule)
local function novyPortret(rodic: Instance, jmeno: string, x: number, y: number, strana: number, lavicka: boolean?): Portret
	local f = Styl.ram(rodic, jmeno, x, y, strana, strana, Styl.KARTA, 8)
	f.ClipsDescendants = true
	local portret = Obrazky.misto(f, UDim2.fromOffset(strana / 2, strana / 2), math.floor(strana * 1.3))
	local padl = Styl.ram(f, "Down", 0, 0, strana, strana, Styl.INK, 8)
	padl.BackgroundTransparency = 0.35
	padl.ZIndex = 5
	padl.Visible = false
	if lavicka then
		Styl.obtah(f, Styl.PANEL, 2)
		Obrazky.nastav(Obrazky.misto(padl, UDim2.fromOffset(strana / 2, strana / 2), math.floor(strana * 0.55)), "Krizek", Styl.CHYBI)
	end
	return { f = f, portret = portret, padl = padl }
end

local function nastavPortret(p: Portret, b: Utoky.Bojovnik, strazce: boolean)
	local druh, faze = Druhy.najit(b.druh), Druhy.faze(b.level)
	-- Ztlumene pozadi: v malem ctverecku by v nem mazlicek stejne barvy zanikl
	Zivly.karta(p.f, if druh then druh.elementy[1] else "Voda", 8).ImageColor3 = Styl.TLUMENA:Lerp(Styl.INK, 0.25)
	Obrazky.portret(p.portret, b.druh, false, if strazce then math.max(3, faze) else faze)
end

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
	local dolni = cast("Bottom", true, CELKEM)

	-- Tlacitko ma i na telefonu plochu aspon 44 px (velikost dopocita rozmery)
	local dotyky: { { t: TextButton, plocha: TextButton } } = {}
	local function dotyk(t: TextButton, akce: () -> ())
		local plocha = Instance.new("TextButton")
		plocha.Name = "Hit"
		plocha.AnchorPoint = Vector2.new(0.5, 0.5)
		plocha.Position = UDim2.fromScale(0.5, 0.5)
		plocha.BackgroundTransparency = 1
		plocha.Text = ""
		plocha.Selectable = false
		plocha.ZIndex = 5
		plocha.Parent = t
		plocha.Activated:Connect(akce)
		t.Activated:Connect(akce) -- ovladac vybira samotne tlacitko
		table.insert(dotyky, { t = t, plocha = plocha })
	end

	---------------------------------------------------------------------------------------------
	-- Nahore: souperi a mezi nimi misto a patro
	---------------------------------------------------------------------------------------------
	local lista = Styl.ram(horni, "Fighters", PRUH_X, 0, SIRKA - 2 * PRUH_X, NAHORE, Styl.PANEL, Styl.ROH)
	Styl.podlozka(lista)
	Styl.stin(lista)

	-- zprava = souper: vsechno zrcadlove, portrety jsou u vnejsich kraju
	local function strana(jmenoRamu: string, x: number, zprava: boolean): Strana
		local ram = Styl.ram(lista, jmenoRamu, x, 0, BOK, NAHORE)
		local kraj = if zprava then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
		local tvar = novyPortret(ram, "Face", if zprava then BOK - 52 else 8, 8, 44)
		local blik = Styl.ram(tvar.f, "Flash", 0, 0, 44, 44, Styl.CERVENA, 8)
		blik.BackgroundTransparency = 1
		blik.ZIndex = 4

		local od, W = if zprava then 8 else 60, 252
		local jmeno = Styl.text(ram, "Title", if zprava then od + 126 else od, 7, 126, 22, 18, nil, if zprava then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left)
		local info = Styl.ram(ram, "Info", if zprava then od else od + 126, 7, 126, 22)
		Styl.rada(info, 4, if zprava then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right)
		local function misto(i: number): number
			return if zprava then 5 - i else i
		end
		local koruna = Styl.znak(info, "Koruna", 20, misto(1))
		koruna.Visible = false
		local level = Styl.volnyText(info, "Level", 22, 16, Styl.TLUMENA, misto(2))
		local zivel1, zivel2 = Styl.znak(info, "Ohen", 20, misto(4)), Styl.znak(info, "Ohen", 20, misto(3))

		-- Souperuv pruh ubyva zrcadlove, oba tedy miri ke stredu
		local pozadi = Styl.ram(ram, "Bar", od, 32, W, 20, Styl.DRAHA, 6)
		local function vypln(jmeno_: string, barva: Color3): Frame
			local f = Styl.ram(pozadi, jmeno_, 0, 0, 0, 0, barva, 6)
			f.AnchorPoint = Vector2.new(if zprava then 1 else 0, 0)
			f.Position = UDim2.fromScale(if zprava then 1 else 0, 0)
			f.Size = UDim2.fromScale(1, 1)
			return f
		end
		local duch = vypln("Ghost", Styl.TLUMENA)
		local pruh = vypln("Fill", Styl.ZELENA)
		local cislo = Styl.text(pozadi, "Value", 0, 0, W, 20, 16)
		cislo.ZIndex = 3
		cislo.TextStrokeColor3 = Styl.INK
		cislo.TextStrokeTransparency = 0.4

		-- Pod pruhem od kraje: zbytek tymu a hned vedle stavy bojujiciho
		local pod = Styl.ram(ram, "Strip", if zprava then BOK - 384 else 0, NAHORE + 6, 384, LAVICKA)
		Styl.rada(pod, 6, kraj)
		local tym: { Portret } = {}
		for i = 1, Boj.TYM do
			local p = novyPortret(pod, "Team" .. i, 0, 0, LAVICKA, true)
			p.f.LayoutOrder = i
			tym[i] = p
		end
		local stavy: { [string]: Frame } = {}
		for i, stav in { { "Plamen", Texty.BOJ.hori }, { "Stit", Texty.BOJ.stit }, { "Posila", Texty.BOJ.posila } } do
			local f = Styl.ram(pod, stav[1], 0, 0, 0, 32, Styl.PANEL, 8)
			Styl.podlozka(f)
			f.AutomaticSize = Enum.AutomaticSize.X
			f.LayoutOrder = if zprava then -i else 10 + i
			f.Visible = false
			local okraje = Instance.new("UIPadding")
			okraje.PaddingLeft, okraje.PaddingRight = UDim.new(0, 8), UDim.new(0, 10)
			okraje.Parent = f
			Styl.rada(f, 5)
			Styl.znak(f, stav[1], 20, 1)
			Styl.volnyText(f, "Text", 32, 16, nil, 2).Text = stav[2]
			stavy[stav[1]] = f
		end
		return {
			tvar = tvar, blik = blik, jmeno = jmeno, level = level, koruna = koruna, zivel1 = zivel1, zivel2 = zivel2,
			pruh = pruh, duch = duch, stavy = stavy, cislo = cislo, pomer = 1, tym = tym,
		}
	end
	local moje = strana("Mine", 0, false)
	local jeho = strana("Rival", BOK + 120, true)
	for i, x in { BOK, BOK + 120 } do
		Styl.ram(lista, "Line" .. i, x - 1, 14, 2, NAHORE - 28, Styl.OKRAJ)
	end
	local misto = Styl.text(lista, "Place", BOK + 6, 9, 108, 23, 19)
	local patro = Styl.text(lista, "Floor", BOK + 6, 31, 108, 20, 16, Styl.TLUMENA)

	local odejit = Styl.tlacitko(horni, "Leave", SIRKA - 44, 8, 44, 44, Styl.KRIZEK, 20, "Krizek", 18)

	---------------------------------------------------------------------------------------------
	-- Dole: hlaska, karty utoku, predstaveni bojovnika a vysledek
	---------------------------------------------------------------------------------------------
	local hlaska = Styl.ram(dolni, "Ticker", SIRKA / 2, HLASKA / 2, 0, HLASKA, Styl.PANEL, 8)
	hlaska.AnchorPoint = Vector2.new(0.5, 0.5)
	hlaska.AutomaticSize = Enum.AutomaticSize.X
	Styl.podlozka(hlaska)
	local okrajeHlasky = Instance.new("UIPadding")
	okrajeHlasky.PaddingLeft, okrajeHlasky.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
	okrajeHlasky.Parent = hlaska
	local hlaskaText = Styl.volnyText(hlaska, "Text", HLASKA, 18)

	-- Podnos s kartami je tak siroky, kolik utoku mazlicek ma
	local karty: { Karta } = {}
	local W, MEZERA, OKRAJ_PODNOSU = KartaUtoku.W, 8, 12
	local radaKaret = Styl.ram(dolni, "Attacks", 0, CELKEM - PODNOS, SIRKA, PODNOS, Styl.PANEL, Styl.ROH)
	Styl.podlozka(radaKaret)
	Styl.stin(radaKaret)
	for i = 1, 2 + Utoky.SLOTU do
		local k = KartaUtoku.nova(radaKaret, "Attack" .. i)
		k.t.Position = UDim2.fromOffset(OKRAJ_PODNOSU + (i - 1) * (W + MEZERA) + W / 2, PODNOS / 2) -- ukotvena za stred
		karty[i] = { k = k, t = k.t, id = "", ceka = 0 }
	end

	local nastup = Styl.ram(dolni, "Intro", 0, CELKEM - PODNOS, NASTUP_W, PODNOS, Styl.PANEL, Styl.ROH)
	Styl.podlozka(nastup)
	Styl.stin(nastup)
	local nastupTvar = novyPortret(nastup, "Face", 12, 12, 80)
	local nastupJmeno = Styl.text(nastup, "Title", 104, 12, 380, 32, 26, nil, Enum.TextXAlignment.Left)
	local nastupPopis = Styl.text(nastup, "Story", 104, 48, 524, 44, 17, Styl.TLUMENA, Enum.TextXAlignment.Left)
	nastupPopis.TextWrapped = true
	nastupPopis.TextYAlignment = Enum.TextYAlignment.Top
	local nastupInfo = Styl.ram(nastup, "Info", 488, 16, 140, 24)
	Styl.rada(nastupInfo, 5, Enum.HorizontalAlignment.Right)
	local nastupKoruna = Styl.znak(nastupInfo, "Koruna", 24, 1)
	local nastupLevel = Styl.volnyText(nastupInfo, "Level", 24, 18, nil, 2)
	local nastupZivel2, nastupZivel1 = Styl.znak(nastupInfo, "Ohen", 24, 3), Styl.znak(nastupInfo, "Ohen", 24, 4)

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
	local vyskaDole = CELKEM

	local function rozmery()
		local v = gui.AbsoluteSize
		if v.X < 1 or v.Y < 1 then
			return
		end
		local m = math.clamp(math.min((v.X - 12) / SIRKA, v.Y / VYSKA), 0.4, 1.35)
		for _, meritko in meritka do
			meritko.Scale = m
		end
		Styl.dorovnat(gui, m)
		local prst = math.ceil(PRST / m)
		for _, d in dotyky do
			d.plocha.Size = UDim2.fromOffset(math.max(d.t.Size.X.Offset, prst), math.max(d.t.Size.Y.Offset, prst))
		end
		local kamera = workspace.CurrentCamera
		local cela = if kamera then kamera.ViewportSize.Y else v.Y
		local shora = GuiService:GetGuiInset().Y
		Zapas.vyrez((shora + 4 + (NAHORE + 6) * m) / cela, (shora + v.Y - 6 - vyskaDole * m) / cela)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(rozmery)

	-- Jedina veta na obrazovce. Prazdna = nic nerika.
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
		s.pruh.BackgroundColor3 = if pomer > 0.5 then Styl.ZELENA elseif pomer > 0.2 then Styl.AKCENT.Build else Styl.CERVENA
		local cil = UDim2.fromScale(pomer, 1)
		TweenService:Create(s.pruh, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = cil }):Play()
		TweenService:Create(s.duch, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, 0, false, if ubylo then 0.35 else 0), { Size = cil }):Play()
		if ubylo then
			-- Zasazeny portret blikne a trhne sebou
			Styl.poskocit(s.tvar.portret, 0.78)
			s.blik.BackgroundTransparency = 0.35
			TweenService:Create(s.blik, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		end
	end

	local function stavy(muj: boolean, stav: Zapas.StavBojovnika?)
		local s = (if muj then moje else jeho).stavy
		s.Plamen.Visible = stav ~= nil and (stav.hori or 0) > 0
		s.Stit.Visible = stav ~= nil and (stav.stit or 0) > 0
		s.Posila.Visible = stav ~= nil and stav.posila ~= nil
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

	-- Kdo bojuje, je v pruhu. Pod nim jsou ostatni: kdo je pred nim, uz padl. padl = i ten na kolbisti prave padl.
	local function znakyTymu(z: Zprava, muj: boolean, poTahu: boolean, padl: boolean)
		local s = if muj then moje else jeho
		local tym = if muj then z.mujTym else z.jehoTym
		local _, kdo = naKolbisti(z, muj, poTahu)
		s.tvar.padl.Visible = padl
		for i, znak in s.tym do
			local b = tym[i]
			znak.f.Visible = b ~= nil and i ~= kdo
			if b then
				nastavPortret(znak, b, not muj and strazceJmeno(z, i) ~= nil)
				znak.padl.Visible = i < kdo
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

	-- Horni pruh podle toho, kdo stoji na kolbisti (po tahu)
	local function predstavit(z: Zprava)
		for _, muj in { true, false } do
			local s = if muj then moje else jeho
			local b, kdo = naKolbisti(z, muj, true)
			local strazce = not muj and strazceJmeno(z, kdo) ~= nil
			nastavPortret(s.tvar, b, strazce)
			s.jmeno.Text = jmeno(z, muj, true)
			s.level.Text = `Lv {b.level}`
			s.koruna.Visible = strazce
			elementy(s.zivel1, s.zivel2, Druhy.najit(b.druh))
			znakyTymu(z, muj, true, b.zivoty <= 0)
		end
		local etapa = Boj.etapa(z.patro)
		misto.Text = if etapa.kral then Texty.DUNGEON.kral else Boj.DUNGEONY[etapa.dungeon].jmeno
		misto.Position = UDim2.fromOffset(BOK + 6, if etapa.kral then 18 else 9)
		patro.Visible = not etapa.kral
		patro.Text = Texty.BOJ.patro(etapa.patro)
	end

	-- Cedule pri nastupu: kdo prave prisel. dalsi = vystridal padleho.
	local function cedule(z: Zprava, muj: boolean, dalsi: boolean)
		local b, kdo = naKolbisti(z, muj, true)
		local strazce = not muj and strazceJmeno(z, kdo) ~= nil
		nastavPortret(nastupTvar, b, strazce)
		nastupJmeno.Text = jmeno(z, muj, true)
		nastupLevel.Text = `Lv {b.level}`
		nastupKoruna.Visible = strazce
		nastupPopis.Text = if dalsi then (if muj then Texty.TYM.mujNastup(#z.mujTym - kdo) else Texty.TYM.jehoNastup(#z.jehoTym - kdo))
			elseif muj then (if UserInputService.PreferredInput == Enum.PreferredInput.Touch then Texty.PRESKOCIT_KLEP
				elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then Texty.PRESKOCIT_OVLADAC
				else Texty.PRESKOCIT_KLIK)
			else Boj.etapa(z.patro).uvod
		elementy(nastupZivel1, nastupZivel2, Druhy.najit(b.druh))
		-- Pribeh soupere potrebuje dva radky, ostatnim staci uzsi cedule se jmenem a vetou uprostred vysky
		local pribeh = not muj and not dalsi
		local w = if pribeh then NASTUP_W else NASTUP_UZKY
		nastup.Size = UDim2.fromOffset(w, PODNOS)
		nastupJmeno.Position, nastupJmeno.Size = UDim2.fromOffset(104, if pribeh then 12 else 20), UDim2.fromOffset(w - 264, 32)
		nastupPopis.Position, nastupPopis.Size = UDim2.fromOffset(104, if pribeh then 48 else 54), UDim2.fromOffset(w - 116, if pribeh then 44 else 24)
		nastupInfo.Position = UDim2.fromOffset(w - 152, if pribeh then 16 else 24)
		nastup.Visible = true
		-- Vjede ze strany, na ktere bojovnik stoji
		local x = (SIRKA - w) / 2
		nastup.Position = UDim2.fromOffset(x + (if muj then -300 else 300), CELKEM - PODNOS)
		TweenService:Create(nastup, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x, CELKEM - PODNOS) }):Play()
	end

	local function obtahnout()
		for _, k in karty do
			k.k.obtah.Color = if predem ~= nil and k.id == predem then Styl.VYBER else Styl.OKRAJ
		end
	end

	-- Karty podle posledni zpravy. vyjet = podnos se teprve objevuje.
	local function ukazatKarty(z: Zprava, vyjet: boolean)
		local ja = naKolbisti(z, true, true)
		local mujDruh, jehoDruh = Druhy.najit(ja.druh), Druhy.najit((naKolbisti(z, false, true)).druh)
		if not mujDruh or not jehoDruh then
			return
		end
		local naucene = ja.utoky or {}
		local pocet = 2 + math.min(#naucene, Utoky.SLOTU)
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
			-- Stitek jen u vyhody a nevyhody: stejny vypocet jako na serveru
			local utoci = u == nil or #u.zasahy > 0
			local nasobek = if utocnyZivel and utoci then Boj.nasobekElementu(utocnyZivel, jehoDruh.elementy) else 1
			karta.stitek.Visible = utocnyZivel ~= nil and nasobek ~= 1 and k.ceka <= 0
			if utocnyZivel and nasobek ~= 1 then
				local jmenoZivlu = Druhy.JMENA_ELEMENTU[protiCemu(utocnyZivel, jehoDruh.elementy, nasobek > 1)]
				karta.stitek.BackgroundColor3 = if nasobek > 1 then Styl.ZELENA else Styl.CERVENA
				karta.stitekText.Text = if nasobek > 1 then Texty.BOJ.silny(jmenoZivlu) else Texty.BOJ.slaby(jmenoZivlu)
			end
			if k.ceka > 0 then
				k.t.BackgroundColor3 = Styl.VYPNUTA
				karta.ucinek.Text = Texty.BOJ.nabiji(k.ceka)
			end
		end
		local sirka = pocet * (W + MEZERA) - MEZERA + 2 * OKRAJ_PODNOSU
		local cil = UDim2.fromOffset((SIRKA - sirka) / 2, CELKEM - PODNOS)
		radaKaret.Size = UDim2.fromOffset(sirka, PODNOS)
		radaKaret.Position = cil
		if vyjet then
			radaKaret.Position = cil + UDim2.fromOffset(0, PODNOS + 20)
			TweenService:Create(radaKaret, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = cil }):Play()
		end
		obtahnout()
	end

	local function poslat(id: string)
		predem = nil
		poslano = os.clock()
		cekaDo = poslano + CEKANI
		rict("")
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
			vyhra = vyhra, patro = z.patro, ja = z.ja, jmenoSoupere = jmeno(z, false, true),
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
			rict(Texty.utokChysta(jmeno(z, false, true), chysta.jmeno), Styl.CHYBI)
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
		vyskaDole = CELKEM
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
				rict(Texty.TYM.padlKdo(jmeno(z, muj, false)), if muj then Styl.CHYBI else nil)
				radaKaret.Visible = false
			elseif faze == "dalsiJa" or faze == "dalsiSouper" then
				hrajeSe = true
				radaKaret.Visible = false
				predstavit(z)
				rict("") -- kdo prisel, rekne cedule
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
					rict(Texty.utokZasah(jmeno(z, true, false), jmenoUtoku(z.mujTyp)))
				elseif faze == "souper" then
					rict(Texty.utokZasah(jmeno(z, false, false), jmenoUtoku(z.jehoTyp)), Styl.CHYBI)
				elseif faze == "vynechal" then
					rict(`{jmeno(z, false, false)}: {Texty.UTOK_OMRACEN}`)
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
				Styl.poskocit(k.k.ucinek, 1.25) -- jeste se nabiji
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
	dotyk(odejit.t, odchod)
	dotyk(vysledek.dal.t, function()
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
		-- Plnou barvu maji karty, ktere jde prave pouzit, a utok vybrany dopredu
		local ceka = not hrajeSe and not dohrano and cekaDo == nil
		for _, k in karty do
			local jde = (ceka and k.ceka <= 0) or (predem ~= nil and predem == k.id)
			k.k.clona.Visible = not jde
			k.t.BackgroundTransparency = if jde then 0 else 0.4
		end
		if dohrano then
			vysledek.snimek()
			preskocit.Visible = vysledek.bezi()
		end
	end)

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

return PruhSouboje
