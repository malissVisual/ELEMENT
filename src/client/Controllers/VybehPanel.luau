--!strict
-- Panel vybehu (napad autora N5b, 20. 12.: "kdyz kliknu na habitat, chci krmit mazlicka a videt, jak mu
-- hazim jidlo, on ho jde snist; lip udelej leveling a kolik potrebujes; jidlo po castech, ale bez limitu").
-- Klik nebo klepnuti na vlastni vybeh (plot, podlaha, mazlicek) nebo E u branky otevre u kraje obrazovky
-- maly panel: mazlicci vybehu s portretem, fazi, urovni, pruhem do dalsi urovne s cisly a tlacitkem Feed
-- s cenou jedne davky. Drzeni tlacitka krmi dal v rytmu hozene bobule (Controllers/Krmeni). Dole je odkaz
-- na vylepseni vybehu v Build. O jidle a urovni rozhoduje server (zprava Nakrmit), tady se jen ukazuje stav.
-- Mince nad vybehem ma vlastni ClickDetector (Systems/Tvorove) a plochu pro prst (Controllers/Sber):
-- ten je v modelu Coin hloubeji nez nas ve slozce vybehu, takze klik na minci dal vybira zlato.
-- Modul nevyzaduje Hud (Hud pres Controllers/Mazlicci vyzaduje jeho).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Klik = require(script.Parent.Parent.Klik)
local Okna = require(script.Parent.Parent.Okna)
local Stavba = require(script.Parent.Parent.Stavba)
local Krmeni = require(script.Parent.Krmeni)
local Vyloha = require(script.Parent.Vyloha)

local VybehPanel = {}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local TMAVA = rgb(21, 36, 61)
local KARTA = rgb(39, 62, 92)
local ZELENA = rgb(36, 173, 105)
local VYPNUTA = rgb(110, 116, 130)
local ZLATA = rgb(255, 200, 40)
local SEDY_TEXT = rgb(170, 178, 200)

local SIRKA = 372 -- sirka panelu v bodech navrhu (meritko jako Hud: 790 x 500)
local PRST = 44 -- nejmensi vyska tlacitka Feed a krizku ve skutecnych pixelech
local NAHORE = 62 -- panel zacina pod horni radou pocitadel a tlacitkem Harbor (body navrhu)
local NAHORE_VLEVO = 190 -- vlevo je pod pocitadly jeste Collect, prijem za minutu a stitek milniku; kdyz se panel vejde, zacne az pod nimi
local DLAZDICE = 84 -- dolni pas s dlazdicemi oken (body navrhu)

-- Horni okraj panelu. volno = kolik bodu zbyva pod panelem, kdyz stoji uplne nahore (po dolni okraj plochy).
-- Vlevo je pod pocitadly Collect, prijem a stitek milniku a dole dlazdice oken (T45):
-- 1. vejde se pod stitek i nad dlazdice: zacne pod stitkem;
-- 2. vejde se nad dlazdice jen vys: skonci tesne nad nimi, Collect a stitek, ktere zakryje, Hud schova;
-- 3. nad dlazdice se nevejde: zacne pod stitkem, kdyz se vejde na obrazovku (dlazdice Hud schova), jinak pod pocitadly.
local function horniOkraj(vpravo: boolean, volno: number): number
	if vpravo then
		return NAHORE
	end
	local nadDlazdicemi = volno - DLAZDICE
	if nadDlazdicemi >= NAHORE_VLEVO then
		return NAHORE_VLEVO
	elseif nadDlazdicemi >= NAHORE then
		return nadDlazdicemi
	end
	return if volno >= NAHORE_VLEVO then NAHORE_VLEVO else NAHORE
end
local PEVNA = "\u{00A0}" -- pevna mezera: napis na tlacitku se nezalomi, jen zmensi
local PREHLED = 0.4 -- jak casto se kontroluji vybehy a zavreni (sekundy)
local ODEJIT = 55 -- hrac dal od vybehu: panel se zavre
local E_DOSAH = 8
local JMENO_KLIKU = "PetsClick"
local JMENO_MISTA = "PetsSpot"

type Tvor = { id: number, druh: string, level: number, xp: number, domov: number }
type Habitat = { id: number, element: string, uroven: number }
type Stav = { habitaty: { Habitat }, tvorove: { Tvor }, jidlo: number }

type Radek = {
	ram: Frame,
	portret: Frame,
	jmeno: TextLabel,
	popis: TextLabel,
	vypln: Frame,
	cisla: TextLabel,
	krmit: TextButton,
	max: TextLabel,
	tvor: number, -- id mazlicka, ktereho radek ukazuje (0 = zadneho)
	podil: number, -- naposled ukazany podil pruhu
	uroven: number,
}

local stav: Stav? = nil
local gui: ScreenGui? = nil
local otevreny: number? = nil -- id vybehu
local radky: { Radek } = {}
local drzeni: {}? = nil -- znacka prave bezici smycky krmeni drzenim
local drzenyVstup: InputObject? = nil
local hlaska = 0 -- os.clock(), do kdy paticka rika "malo jidla"
local prekreslit: (() -> ())? = nil
local zvyrazneni: Highlight? = nil

local function napis(rodic: Instance, velikost: number, zarovnani: Enum.TextXAlignment?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.TextSize = velikost
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
	t.Text = ""
	t.Parent = rodic
	return t
end

local function zaoblit(prvek: GuiObject, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = prvek
end

local function sCarkami(cislo: number): string
	local vysledek = tostring(math.floor(cislo))
	while true do
		local novy, pocet = vysledek:gsub("^(%d+)(%d%d%d)", "%1,%2")
		vysledek = novy
		if pocet == 0 then
			return vysledek
		end
	end
end

local function slozkaVybehu(id: number): Instance?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	return obsah and obsah:FindFirstChild("Habitat_" .. id)
end

local function najitHabitat(s: Stav, id: number): Habitat?
	for _, h in s.habitaty do
		if h.id == id then
			return h
		end
	end
	return nil
end

local function najitTvora(s: Stav, id: number): Tvor?
	for _, t in s.tvorove do
		if t.id == id then
			return t
		end
	end
	return nil
end

-- Kolik jidla stoji jedna davka (server: Systems/Tvorove.nakrmit)
local function davka(tvor: Tvor): number
	return Config.TVOROVE.JIDLA_NA_KRMENI * tvor.level
end

-- Smi hrac prave otevrit panel? Ne pri stavbe (Hud je vypnuty) a tazeni stavby, scene, otevrenem okne a vyloze farmy.
local function povoleno(): boolean
	if Stavba.poklada() or Okna.jeOtevrene() then
		return false
	end
	local playerGui = hrac:FindFirstChildOfClass("PlayerGui")
	local hud = playerGui and playerGui:FindFirstChild("Hud")
	if not hud or not hud:IsA("ScreenGui") or not hud.Enabled then
		return false
	end
	local okno = hud:FindFirstChild("Okno", true)
	if okno and okno:IsA("GuiObject") and okno.Visible then
		return false
	end
	local kamera = workspace.CurrentCamera
	return kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom
end

function VybehPanel.jeOtevreny(): boolean
	return otevreny ~= nil
end

function VybehPanel.zavrit()
	otevreny = nil
	drzeni = nil
	drzenyVstup = nil
	if gui then
		gui.Enabled = false
	end
	local z = zvyrazneni
	if z then
		z.Adornee = nil
	end
end

-- Posle jedno nakrmeni. Vraci false, kdyz to nejde (neni jidlo, mazlicek je na maximu nebo uz neni).
local function nakrmit(idTvora: number): boolean
	local s = stav
	local tvor = if s then najitTvora(s, idTvora) else nil
	if not s or not tvor or tvor.level >= Config.TVOROVE.MAX_LEVEL then
		return false
	end
	if s.jidlo <= 0 then
		hlaska = os.clock() + 2.2
		if prekreslit then
			prekreslit()
		end
		return false
	end
	Sit.zprava("Nakrmit"):FireServer(idTvora)
	return true
end

-- Drzeni tlacitka: prvni davka hned, dalsi v rytmu hozene bobule, dokud hrac drzi a je cim krmit
local function zacitDrzet(idTvora: number, vstup: InputObject)
	local znacka = {}
	drzeni = znacka
	drzenyVstup = vstup
	task.spawn(function()
		while drzeni == znacka and otevreny do
			if not nakrmit(idTvora) then
				break
			end
			task.wait(Krmeni.RYTMUS)
		end
		if drzeni == znacka then
			drzeni = nil
		end
	end)
end

local function postavit(): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = "HabitatPanel"
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = 4 -- nad Hud, pod kartou dorusteni a scenami
	g.Enabled = false

	local plocha = Instance.new("Frame")
	plocha.Name = "Area"
	plocha.BackgroundTransparency = 1
	plocha.Parent = g
	local meritko = Instance.new("UIScale")
	meritko.Parent = plocha

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.BackgroundColor3 = TMAVA
	panel.Active = true -- klepnuti na panel nema projit do sveta
	panel.Parent = plocha
	zaoblit(panel, 16)
	local okraj = Instance.new("UIStroke")
	okraj.Thickness = 3
	okraj.Color = KARTA
	okraj.Parent = panel

	local znak = Obrazky.misto(panel, UDim2.fromOffset(28, 28), 34)
	znak.Name = "Element"
	local nadpis = napis(panel, 22, Enum.TextXAlignment.Left)
	nadpis.Name = "Title"
	Obrazky.limit(nadpis, 22)
	local jidloZnak = Obrazky.ikona(panel, "bobule", UDim2.fromOffset(0, 0), 24)
	jidloZnak.Name = "FoodIcon"
	local jidlo = napis(panel, 19, Enum.TextXAlignment.Left)
	jidlo.Name = "Food"
	jidlo.TextColor3 = rgb(255, 190, 205)
	Obrazky.limit(jidlo, 19)
	local zavrit = Instance.new("TextButton")
	zavrit.Name = "Close"
	zavrit.BackgroundColor3 = rgb(230, 80, 80)
	zavrit.FontFace = FONT
	zavrit.TextSize = 22
	zavrit.TextColor3 = Color3.new(1, 1, 1)
	zavrit.Text = Texty.ZAVRIT
	zavrit.Parent = panel
	zaoblit(zavrit, 12)
	zavrit.Activated:Connect(VybehPanel.zavrit)

	local seznam = Instance.new("Frame")
	seznam.Name = "Pets"
	seznam.BackgroundTransparency = 1
	seznam.Parent = panel

	local prazdno = napis(seznam, 17)
	prazdno.Name = "Empty"
	prazdno.Size = UDim2.new(1, -16, 0, 60)
	prazdno.Position = UDim2.fromOffset(8, 6)
	prazdno.TextWrapped = true
	prazdno.TextColor3 = SEDY_TEXT
	prazdno.Text = Texty.PANEL_PRAZDNY

	local mist = napis(panel, 16, Enum.TextXAlignment.Left)
	mist.Name = "Spots"
	mist.TextColor3 = SEDY_TEXT
	Obrazky.limit(mist, 16)
	local vylepsit = Instance.new("TextButton")
	vylepsit.Name = "Upgrade"
	vylepsit.BackgroundColor3 = rgb(28, 178, 181)
	vylepsit.FontFace = FONT
	vylepsit.TextSize = 17
	vylepsit.TextColor3 = Color3.new(1, 1, 1)
	vylepsit.Text = Texty.PANEL_VYLEPSIT
	vylepsit.Parent = panel
	zaoblit(vylepsit, 10)
	Obrazky.vedle(vylepsit, "Build", 24)
	vylepsit.Activated:Connect(function()
		local id = otevreny
		if not id then
			return
		end
		VybehPanel.zavrit()
		Stavba.otevrit(false)
		Stavba.klikStavba("habitat", id) -- v Build rovnou oznaci tenhle vybeh a ukaze jeho kartu
	end)
	local maximum = napis(panel, 17, Enum.TextXAlignment.Right)
	maximum.Name = "MaxLevel"
	maximum.TextColor3 = ZLATA
	maximum.Text = Texty.HABITAT_MAX

	local function novyRadek(poradi: number): Radek
		local ram = Instance.new("Frame")
		ram.Name = "Pet" .. poradi
		ram.BackgroundColor3 = KARTA
		ram.Parent = seznam
		zaoblit(ram, 12)
		local portret = Obrazky.misto(ram, UDim2.new(0, 31, 0.5, 0), 52)
		local jmeno = napis(ram, 18, Enum.TextXAlignment.Left)
		jmeno.Name = "Name"
		-- Sloupec s textem je 62 az 213 bodu, vpravo od nej stoji Feed. Nahore jmeno s fazi pres celou sirku
		-- (na telefonu by se vedle urovne zmensilo k necitelnosti), pod nim pruh s cisly a vedle nej uroven.
		jmeno.Position = UDim2.fromOffset(62, 5)
		jmeno.Size = UDim2.fromOffset(151, 22)
		Obrazky.limit(jmeno, 18)
		local popis = napis(ram, 15, Enum.TextXAlignment.Right)
		popis.Name = "Level"
		popis.AnchorPoint = Vector2.new(0, 1)
		popis.Position = UDim2.new(0, 175, 1, -7)
		popis.Size = UDim2.fromOffset(38, 18)
		popis.TextColor3 = ZLATA
		Obrazky.limit(popis, 15)
		local pruh = Instance.new("Frame")
		pruh.Name = "Bar"
		pruh.AnchorPoint = Vector2.new(0, 1)
		pruh.Position = UDim2.new(0, 62, 1, -7)
		pruh.Size = UDim2.fromOffset(109, 20)
		pruh.BackgroundColor3 = TMAVA
		pruh.BorderSizePixel = 0
		pruh.Parent = ram
		zaoblit(pruh, 7)
		local vypln = Instance.new("Frame")
		vypln.Name = "Fill"
		vypln.Size = UDim2.fromScale(0, 1)
		vypln.BackgroundColor3 = ZELENA
		vypln.BorderSizePixel = 0
		vypln.Parent = pruh
		zaoblit(vypln, 7)
		local cisla = napis(pruh, 17)
		cisla.Name = "XP"
		cisla.Size = UDim2.fromScale(1, 1)
		cisla.ZIndex = 2
		cisla.TextStrokeTransparency = 0.4
		cisla.TextStrokeColor3 = TMAVA
		local krmit = Instance.new("TextButton")
		krmit.Name = "Feed"
		krmit.AnchorPoint = Vector2.new(1, 0.5)
		krmit.Position = UDim2.new(1, -7, 0.5, 0)
		krmit.BackgroundColor3 = ZELENA
		krmit.FontFace = FONT
		krmit.TextSize = 19
		krmit.TextColor3 = Color3.new(1, 1, 1)
		krmit.Text = ""
		krmit.Parent = ram
		zaoblit(krmit, 12)
		Obrazky.vedle(krmit, "bobule", 24)
		local max = napis(ram, 17)
		max.Name = "Max"
		max.AnchorPoint = Vector2.new(1, 0.5)
		max.Position = UDim2.new(1, -7, 0.5, 0)
		max.TextColor3 = ZLATA
		max.Text = Texty.MAX
		max.Visible = false
		local r: Radek = { ram = ram, portret = portret, jmeno = jmeno, popis = popis, vypln = vypln, cisla = cisla, krmit = krmit, max = max, tvor = 0, podil = 0, uroven = 0 }
		-- Stisk mysi nebo prstu: krmi hned a drzenim dal. Ovladac a klavesnice jdou pres Activated.
		krmit.InputBegan:Connect(function(vstup: InputObject)
			if vstup.UserInputType == Enum.UserInputType.MouseButton1 or vstup.UserInputType == Enum.UserInputType.Touch then
				if r.tvor ~= 0 then
					zacitDrzet(r.tvor, vstup)
				end
			end
		end)
		krmit.Activated:Connect(function(vstup: InputObject)
			local typ = if vstup then vstup.UserInputType else nil
			if typ ~= Enum.UserInputType.MouseButton1 and typ ~= Enum.UserInputType.Touch and r.tvor ~= 0 then
				nakrmit(r.tvor)
			end
		end)
		return r
	end

	prekreslit = function()
		local s = stav
		local id = otevreny
		local h = if s and id then najitHabitat(s, id) else nil
		if not s or not id or not h then
			return
		end
		local velikost = g.AbsoluteSize
		local pomer = math.clamp(math.min(velikost.X / 790, velikost.Y / 500), 0.25, 1)
		meritko.Scale = pomer
		plocha.Size = UDim2.fromOffset(velikost.X / pomer, velikost.Y / pomer)
		-- Feed a krizek maji i na zmensenem telefonu aspon PRST skutecnych pixelu
		local prst = math.clamp(math.ceil(PRST / pomer), 48, 72)
		-- Na nizke obrazovce (telefon nalezato ma 500 bodu navrhu na vysku) jsou radky tesneji, at se vejdou ctyri
		local vyskaRadku = prst + (if velikost.Y / pomer < 560 then 8 else 12)
		local hlava = prst + 10
		-- Kdyz by se panel pod horni radu (pocitadla, Harbor) nevesel, radky se nejdriv stahnou k sobe
		local obyvatel = 0
		for _, tvor in s.tvorove do
			if tvor.domov == id then
				obyvatel += 1
			end
		end
		-- Paticka s tlacitkem Upgrade je na zmensenem telefonu vysoka jako plocha pro prst (T45: mela 24 px)
		local jdeVylepsit = Stavby.cenaVylepseni(h.uroven) ~= nil
		local patka = if jdeVylepsit and pomer < 0.999 then prst else 36
		if obyvatel > 0 then
			local naRadky = velikost.Y / pomer - NAHORE - 6 - hlava - patka - 12
			vyskaRadku = math.clamp(math.floor(naRadky / obyvatel), prst + 6, vyskaRadku)
		end

		local zivel = Druhy.JMENA_ELEMENTU[h.element :: Druhy.Element] or h.element
		Obrazky.nastav(znak, h.element)
		znak.Position = UDim2.fromOffset(28, hlava / 2)
		nadpis.Text = (string.gsub(Texty.habitatZivlu(zivel), " ", PEVNA))
		nadpis.Position = UDim2.fromOffset(50, 4)
		nadpis.Size = UDim2.new(1, -50 - prst - 104, 0, hlava - 8)
		zavrit.Size = UDim2.fromOffset(prst, prst)
		zavrit.Position = UDim2.new(1, -prst - 5, 0, 5)
		jidloZnak.Position = UDim2.new(1, -prst - 86, 0, hlava / 2)
		jidlo.Position = UDim2.new(1, -prst - 72, 0, 4)
		jidlo.Size = UDim2.fromOffset(62, hlava - 8)
		jidlo.Text = sCarkami(s.jidlo)
		okraj.Color = Druhy.BARVY_ELEMENTU[h.element :: Druhy.Element] or KARTA

		local moji: { Tvor } = {}
		for _, tvor in s.tvorove do
			if tvor.domov == id then
				table.insert(moji, tvor)
			end
		end
		table.sort(moji, function(a, b)
			return a.id < b.id
		end)
		for i, tvor in moji do
			local r = radky[i]
			if not r then
				r = novyRadek(i)
				radky[i] = r
			end
			local druh = Druhy.najit(tvor.druh)
			local faze = Druhy.faze(tvor.level)
			local naMaximu = tvor.level >= Config.TVOROVE.MAX_LEVEL
			local novyTvor = r.tvor ~= tvor.id
			r.tvor = tvor.id
			r.ram.Visible = true
			r.ram.Position = UDim2.fromOffset(0, (i - 1) * vyskaRadku)
			r.ram.Size = UDim2.new(1, 0, 0, vyskaRadku - 6)
			r.ram:SetAttribute("Tvor", tvor.id)
			Obrazky.portret(r.portret, tvor.druh, false, faze)
			r.jmeno.Text = `{Texty.FAZE[faze] or ""} {if druh then druh.jmeno else tvor.druh}`
			r.popis.Text = Texty.panelUroven(tvor.level)
			local treba = Druhy.xpNaDalsi(tvor.level)
			local podil = if naMaximu then 1 else math.clamp(tvor.xp / treba, 0, 1)
			r.cisla.Text = if naMaximu then Texty.MAX else Texty.xp(tvor.xp, treba)
			r.vypln.BackgroundColor3 = if naMaximu then ZLATA else ZELENA
			if novyTvor or tvor.level ~= r.uroven then
				-- Jiny mazlicek nebo nova uroven: pruh skoci (po povyseni zacina zase od nuly)
				r.vypln.Size = UDim2.fromScale(podil, 1)
			elseif podil ~= r.podil then
				TweenService:Create(r.vypln, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(podil, 1) }):Play()
			end
			r.podil = podil
			r.uroven = tvor.level
			r.krmit.Visible = not naMaximu
			r.max.Visible = naMaximu
			r.krmit.Size = UDim2.fromOffset(130, prst)
			r.max.Size = UDim2.fromOffset(130, prst)
			if not naMaximu then
				local muze = s.jidlo > 0
				r.krmit.Text = (string.gsub(Texty.nakrmit(if muze then math.min(s.jidlo, davka(tvor)) else davka(tvor)), " ", PEVNA))
				r.krmit.BackgroundColor3 = if muze then ZELENA else VYPNUTA
				r.krmit:SetAttribute("Davka", davka(tvor))
			end
		end
		for i = #moji + 1, #radky do
			radky[i].ram.Visible = false
			radky[i].tvor = 0
		end
		prazdno.Visible = #moji == 0
		local vyskaSeznamu = if #moji == 0 then 72 else #moji * vyskaRadku
		seznam.Position = UDim2.fromOffset(8, hlava + 4)
		seznam.Size = UDim2.new(1, -16, 0, vyskaSeznamu)

		-- Paticka: obsazenost a odkaz na vylepseni (karta vybehu je v Build)
		local dole = hlava + 4 + vyskaSeznamu
		local kapacita = Stavby.kapacita(h.uroven)
		local maloJidla = os.clock() < hlaska
		mist.Position = UDim2.fromOffset(12, dole)
		mist.Size = UDim2.new(1, -24 - 178, 0, patka)
		mist.Text = if maloJidla then Texty.PANEL_MALO_JIDLA else Texty.panelMist(#moji, kapacita)
		mist.TextColor3 = if maloJidla then rgb(255, 150, 150) else SEDY_TEXT
		vylepsit.Visible = jdeVylepsit
		maximum.Visible = not jdeVylepsit
		vylepsit.Position = UDim2.new(1, -178, 0, dole)
		vylepsit.Size = UDim2.fromOffset(170, patka)
		maximum.Position = UDim2.new(1, -178, 0, dole)
		maximum.Size = UDim2.fromOffset(166, 36)
		panel.Size = UDim2.fromOffset(SIRKA, dole + patka + 8)
		panel:SetAttribute("Habitat", id)
		panel:SetAttribute("Prst", math.floor(prst * pomer + 0.5))
		-- Pocet radku meni vysku panelu: vyska polohy se prepocita, strana zustava (urcuje ji umistit pri otevreni)
		local volno = plocha.Size.Y.Offset - panel.Size.Y.Offset - 6
		local horni = horniOkraj(panel.AnchorPoint.X > 0.5, volno)
		panel.Position = UDim2.new(panel.Position.X.Scale, panel.Position.X.Offset, 0, math.max(6, math.min(horni, volno)))
	end

	-- Panel stoji u kraje obrazovky na opacne strane, nez je vybeh, at je na mazlicky videt
	local function umistit()
		local id = otevreny
		local slozka = if id then slozkaVybehu(id) else nil
		local podlaha = if slozka then slozka:GetAttribute("Podlaha") else nil
		local kamera = workspace.CurrentCamera
		local vpravo = true
		if kamera and typeof(podlaha) == "CFrame" then
			local bod = kamera:WorldToViewportPoint(podlaha.Position)
			vpravo = bod.Z <= 0 or bod.X < kamera.ViewportSize.X * 0.55
		end
		panel.AnchorPoint = Vector2.new(if vpravo then 1 else 0, 0)
		-- Kdyz se vysoky panel (ctyri mazlicci na telefonu) pod horni radu nevejde, posune se vys
		local volno = plocha.Size.Y.Offset - panel.Size.Y.Offset - 6
		local horni = horniOkraj(vpravo, volno)
		panel.Position = UDim2.new(if vpravo then 1 else 0, if vpravo then -14 else 14, 0, math.max(6, math.min(horni, volno)))
		panel:SetAttribute("Vpravo", vpravo)
	end
	-- Hud podle obdelniku panelu schova radu, kterou by panel prekryl (na telefonu konec jejiho radku)
	local function hlasit()
		local odkud = panel.AbsolutePosition
		hrac:SetAttribute("PanelVybehu", if g.Enabled then Rect.new(odkud, odkud + panel.AbsoluteSize) else nil)
	end
	panel:GetPropertyChangedSignal("AbsolutePosition"):Connect(hlasit)
	panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(hlasit)
	g:GetPropertyChangedSignal("Enabled"):Connect(hlasit)
	g:SetAttribute("Umistit", 0)
	g:GetAttributeChangedSignal("Umistit"):Connect(umistit)
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if prekreslit and otevreny then
			prekreslit()
		end
	end)

	g.Parent = hrac:WaitForChild("PlayerGui")
	return g
end

function VybehPanel.otevrit(id: number)
	local s = stav
	if not s or not najitHabitat(s, id) or not slozkaVybehu(id) then
		return
	end
	Vyloha.zavrit()
	local g = gui
	if not g then
		g = postavit()
		gui = g
	end
	local zmena = otevreny ~= id
	otevreny = id
	hlaska = 0
	if zmena then
		drzeni = nil
		for _, r in radky do
			r.tvor = 0 -- jiny vybeh: pruhy se nemaji animovat ze stavu predchoziho
		end
	end
	if prekreslit then
		prekreslit()
	end
	g:SetAttribute("Umistit", (g:GetAttribute("Umistit") :: number) + 1)
	g.Enabled = true
	-- Jemny obrys vybehu, ke kteremu panel patri
	local slozka = slozkaVybehu(id)
	local domek = slozka and slozka:FindFirstChild("Home")
	local z = zvyrazneni
	if not z then
		z = Instance.new("Highlight")
		z.Name = "HabitatSelected"
		z.FillTransparency = 1
		z.OutlineTransparency = 0.15
		z.DepthMode = Enum.HighlightDepthMode.Occluded
		z.Parent = workspace -- obrys se kresli jen ze sveta, ne z PlayerGui
		zvyrazneni = z
	end
	local h = najitHabitat(s, id)
	z.OutlineColor = (if h then Druhy.BARVY_ELEMENTU[h.element :: Druhy.Element] else nil) or Color3.new(1, 1, 1)
	z.Adornee = domek
end

-- Vlastni vybehy dostanou mistni ClickDetector (klik a klepnuti) a u branky vyzvu na E
local function osetritVybehy()
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	if not obsah then
		return
	end
	for _, slozka in obsah:GetChildren() do
		if string.sub(slozka.Name, 1, 8) ~= "Habitat_" then
			continue
		end
		local id = tonumber(string.sub(slozka.Name, 9))
		local podlaha = slozka:GetAttribute("Podlaha")
		local vybeh = slozka:GetAttribute("Vybeh")
		if not id or typeof(podlaha) ~= "CFrame" or typeof(vybeh) ~= "number" then
			continue
		end
		if not slozka:FindFirstChild(JMENO_KLIKU) then
			local klik = Instance.new("ClickDetector")
			klik.Name = JMENO_KLIKU
			klik.MaxActivationDistance = 90
			klik.MouseClick:Connect(function()
				-- Jen kratky klik: podrzeny vybeh se zveda a tahne (Stavba)
				Klik.kratky(function()
					if povoleno() and not Vyloha.jeOtevrena() then
						VybehPanel.otevrit(id)
					end
				end)
			end)
			klik.Parent = slozka
		end
		local misto = slozka:FindFirstChild(JMENO_MISTA)
		-- Branka je na strane -Z, plot 2,8 studu za plochou, po ktere mazlicci chodi
		local kde = podlaha * CFrame.new(0, 1.4, -(vybeh + 2.8))
		if not misto then
			local dil = Instance.new("Part")
			dil.Name = JMENO_MISTA
			dil.Anchored = true
			dil.CanCollide = false
			dil.CanQuery = false
			dil.CanTouch = false
			dil.Transparency = 1
			dil.Size = Vector3.one
			dil.CFrame = kde
			local vyzva = Instance.new("ProximityPrompt")
			vyzva.Name = "PetsPrompt"
			vyzva.ActionText = Texty.VYZVA_VYBEH
			vyzva.HoldDuration = 0
			vyzva.MaxActivationDistance = E_DOSAH
			vyzva.RequiresLineOfSight = false
			vyzva.Triggered:Connect(function()
				if povoleno() and not Vyloha.jeOtevrena() then
					VybehPanel.otevrit(id)
				end
			end)
			vyzva.Parent = dil
			dil.Parent = slozka
			misto = dil
		elseif misto:IsA("BasePart") and misto.CFrame ~= kde then
			misto.CFrame = kde -- vybeh po vylepseni vyrostl
		end
		local vyzva = misto:FindFirstChildOfClass("ProximityPrompt")
		if vyzva then
			local s = stav
			local h = if s then najitHabitat(s, id) else nil
			local zivel = if h then Druhy.JMENA_ELEMENTU[h.element :: Druhy.Element] or h.element else ""
			local objekt = if h then Texty.habitatZivlu(zivel) else ""
			if vyzva.ObjectText ~= objekt then
				vyzva.ObjectText = objekt
			end
			-- U otevreneho panelu tehoz vybehu vyzva neprekazi
			local skryt = otevreny == id
			if vyzva.Enabled == skryt then
				vyzva.Enabled = not skryt
			end
		end
	end
end

-- Zavrit, kdyz hrac odesel, vybeh zmizel, otevrel okno, stavbu nebo vylohu, nebo bezi scena
local function hlidat()
	local id = otevreny
	if not id then
		return
	end
	local slozka = slozkaVybehu(id)
	local podlaha = if slozka then slozka:GetAttribute("Podlaha") else nil
	local s = stav
	if not slozka or typeof(podlaha) ~= "CFrame" or not s or not najitHabitat(s, id) or not povoleno() or Vyloha.jeOtevrena() then
		VybehPanel.zavrit()
		return
	end
	local postava = hrac.Character
	if postava and (postava:GetPivot().Position - podlaha.Position).Magnitude > ODEJIT then
		VybehPanel.zavrit()
		return
	end
	local z = zvyrazneni
	if z and (not z.Adornee or not z.Adornee.Parent) then
		z.Adornee = slozka:FindFirstChild("Home") -- server model po vylepseni postavil znovu
	end
	if hlaska ~= 0 and os.clock() >= hlaska then
		hlaska = 0
		if prekreslit then
			prekreslit()
		end
	end
end

function VybehPanel.start()
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		if otevreny and prekreslit then
			prekreslit()
		end
	end)
	UserInputService.InputEnded:Connect(function(vstup: InputObject)
		if drzeni and (vstup == drzenyVstup or vstup.UserInputType == Enum.UserInputType.MouseButton1) then
			drzeni = nil
			drzenyVstup = nil
		end
	end)
	while true do
		osetritVybehy()
		hlidat()
		task.wait(PREHLED)
	end
end

return VybehPanel
