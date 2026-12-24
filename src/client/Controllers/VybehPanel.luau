--!strict
-- Panel vybehu (napad autora N5b, 20. 12.: "kdyz kliknu na habitat, chci krmit mazlicka a videt, jak mu
-- hazim jidlo, on ho jde snist; lip udelej leveling a kolik potrebujes; jidlo po castech, ale bez limitu").
-- Klik nebo klepnuti na vlastni vybeh (plot, podlaha, mazlicek) nebo E u branky otevre u kraje obrazovky
-- maly panel: mazlicci vybehu s portretem, fazi, urovni, pruhem do dalsi urovne s cisly a tlacitkem Feed
-- s cenou jedne davky. Drzeni tlacitka krmi dal v rytmu hozene bobule (Controllers/Krmeni). Dole je odkaz
-- na vylepseni vybehu v Build. O jidle a urovni rozhoduje server (zprava Nakrmit), tady se jen ukazuje stav.
-- Mince nad vybehem ma vlastni ClickDetector (Systems/Tvorove) a plochu pro prst (Controllers/Sber):
-- ten je v modelu Coin hloubeji nez nas ve slozce vybehu, takze klik na minci dal vybira zlato.
-- 24. 12. (navrh ve Figme "Habitat panel"): mazlicci v radcich ziji, po nakrmeni se raduji a vyleti nad nimi XP.
-- Modul nevyzaduje Hud (Hud pres Controllers/Mazlicci vyzaduje jeho).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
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
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local PraniMazlicka = require(script.Parent.Parent.PraniMazlicka)
local Scenka = require(script.Parent.Parent.Scenka)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local Krmeni = require(script.Parent.Krmeni)
local Vyloha = require(script.Parent.Vyloha)

local VybehPanel = {}

local hrac = Players.LocalPlayer
local ZELENA = Styl.ZELENA
local ZLATA = Styl.ZLATA
local SEDY_TEXT = Styl.TLUMENA

local SIRKA = 372 -- sirka panelu v bodech navrhu (meritko jako Hud: 790 x 500)
local PRST = 44 -- nejmensi vyska tlacitka Feed a krizku ve skutecnych pixelech
local NAHORE = 62 -- panel zacina pod horni radou pocitadel a tlacitkem Harbor (body navrhu)
local NAHORE_VLEVO = 190 -- vlevo je pod pocitadly jeste Collect, prijem za minutu a stitek milniku; kdyz se panel vejde, zacne az pod nimi
local KRMIT_SIRKA = 124 -- tlacitko Feed
local RADOST = 1.5 -- jak dlouho se mazlicek po nakrmeni raduje (sekundy)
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
	obtah: UIStroke,
	portret: Frame,
	pohled: ViewportFrame,
	kamera: Camera,
	herec: Scenka.Herec?,
	klic: string, -- druh a faze mazlicka ve scence
	jmeno: TextLabel,
	popis: TextLabel,
	prijem: Frame,
	prijemText: TextLabel,
	pruh: Frame,
	vypln: Frame,
	cisla: TextLabel,
	krmit: Styl.Tlacitko,
	max: TextLabel,
	bublina: Frame, -- obrazek prani v rohu portretu
	bublinaZnak: Frame,
	prosi: string?, -- co si mazlicek preje
	tvor: number, -- id mazlicka, ktereho radek ukazuje (0 = zadneho)
	podil: number, -- naposled ukazany podil pruhu
	uroven: number,
	xp: number,
	radostOd: number, -- os.clock(), kdy ho hrac naposled nakrmil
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

	local panel = Styl.ram(plocha, "Panel", 0, 0, SIRKA, 200, Styl.PANEL, 18)
	panel.Active = true -- klepnuti na panel nema projit do sveta
	Styl.okraj(panel, 200, 4)
	Styl.obtah(panel, Styl.INK, 4)
	local obarvitLem = Styl.lem(panel, 18)

	local titul = Styl.ram(panel, "TitleTile", 8, 7, 200, 44, Styl.KARTA, 12)
	Styl.plastika(titul, 44, 6)
	Styl.obtah(titul, Styl.INK, 2.5)
	titul.Rotation = -1
	local znak = Obrazky.misto(titul, UDim2.new(0, 24, 0.5, -2), 32)
	znak.Name = "Element"
	local nadpis = Styl.text(titul, "Title", 46, 0, 150, 40, 21, nil, Enum.TextXAlignment.Left)
	Styl.obrys(nadpis, 2.2)
	local jidloCip = Styl.ram(panel, "FoodChip", 0, 7, 86, 44, Styl.VNITREK, 12)
	Obrazky.ikona(jidloCip, "bobule", UDim2.new(0, 18, 0.5, 0), 24).Name = "FoodIcon"
	local jidlo = Styl.text(jidloCip, "Food", 33, 0, 48, 40, 18, nil, Enum.TextXAlignment.Left)
	local zavrit = Styl.tlacitko(panel, "Close", 0, 7, 48, 48, Styl.KRIZEK, 22)
	zavrit.napis.Text = Texty.ZAVRIT
	zavrit.t.Activated:Connect(VybehPanel.zavrit)

	local seznam = Styl.ram(panel, "Pets", 0, 0, 100, 100)
	local prazdno = Styl.text(seznam, "Empty", 8, 6, SIRKA - 32, 60, 17, SEDY_TEXT)
	prazdno.TextWrapped = true
	prazdno.Text = Texty.PANEL_PRAZDNY

	local mist = Styl.text(panel, "Spots", 0, 0, 100, 36, 16, SEDY_TEXT, Enum.TextXAlignment.Left)
	local vylepsit = Styl.tlacitko(panel, "Upgrade", 0, 0, 178, 44, Styl.VYLEPSENI, 18, "Build", 24)
	vylepsit.napis.Text = Texty.PANEL_VYLEPSIT
	vylepsit.t.Activated:Connect(function()
		local id = otevreny
		if not id then
			return
		end
		VybehPanel.zavrit()
		Stavba.otevrit(false)
		Stavba.klikStavba("habitat", id) -- v Build rovnou oznaci tenhle vybeh a ukaze jeho kartu
	end)
	local maximum = Styl.text(panel, "MaxLevel", 0, 0, 166, 36, 17, ZLATA, Enum.TextXAlignment.Right)
	maximum.Text = Texty.HABITAT_MAX

	-- Tlacitku se meni vyska podle telefonu, obsah s obrazkem a napisem ji musi nasledovat
	local function velikost(b: Styl.Tlacitko, w: number, h: number)
		b.t.Size = UDim2.fromOffset(w, h)
		b.obsah.Size = UDim2.fromOffset(w, h - 4)
		b.napis.Size = UDim2.fromOffset(0, h - 4)
	end

	local function novyRadek(poradi: number): Radek
		local ram = Styl.ram(seznam, "Pet" .. poradi, 0, 0, 100, 60, Styl.KARTA, 13)
		local obtah = Styl.obtah(ram, Styl.INK, 2.5)
		-- Zivy mazlicek pred pozadim sveho zivlu, pres dolni roh ma stitek s urovni
		local portret = Styl.ram(ram, "Portrait", 5, 4, 50, 50, nil, 10)
		portret.BackgroundTransparency = 0
		local pohled, kamera = Scenka.pohled(portret, 24)
		local popis = Styl.text(portret, "Level", 0, 0, 42, 18, 15, ZLATA)
		popis.AnchorPoint = Vector2.new(0, 1)
		popis.Position = UDim2.new(0, -2, 1, 3)
		popis.BackgroundTransparency = 0
		popis.BackgroundColor3 = Styl.INK
		popis.ZIndex = 3
		Styl.zaoblit(popis, 6)
		local jmeno = Styl.text(ram, "Name", 0, 4, 100, 22, 18, nil, Enum.TextXAlignment.Left)
		Styl.obrys(jmeno, 2)
		-- Vydelek se vejde jen do vyssiho radku (PC)
		local prijem = Styl.ram(ram, "Income", 0, 27, 120, 18)
		Styl.rada(prijem, 4, Enum.HorizontalAlignment.Left)
		Styl.znak(prijem, "Zlato", 17, 1)
		local prijemText = Styl.volnyText(prijem, "Value", 18, 15, Styl.KREM, 2)
		local bublina = Styl.ram(portret, "Wish", 0, 0, 26, 26, Styl.KREM, 13)
		bublina.AnchorPoint = Vector2.new(0.5, 0.5)
		bublina.Position = UDim2.new(1, -8, 0, 8)
		bublina.ZIndex = 4
		bublina.Visible = false
		Styl.obtah(bublina, Styl.INK, 2)
		local bublinaZnak = Obrazky.misto(bublina, UDim2.fromScale(0.5, 0.5), 20)
		local pruh = Styl.ram(ram, "Bar", 0, 0, 100, 20, Styl.INK, 8)
		pruh.AnchorPoint = Vector2.new(0, 1)
		local vypln = Styl.ram(pruh, "Fill", 0, 0, 0, 20, ZELENA, 8)
		vypln.Size = UDim2.fromScale(0, 1)
		local cisla = Styl.text(pruh, "XP", 0, 0, 100, 20, 15)
		cisla.Size = UDim2.fromScale(1, 1)
		cisla.ZIndex = 2
		Styl.obrys(cisla, 1.5)
		Styl.obtah(pruh, Styl.INK, 2)
		local krmit = Styl.tlacitko(ram, "Feed", 0, 0, KRMIT_SIRKA, 48, ZELENA, 18, "bobule", 24)
		krmit.t.AnchorPoint = Vector2.new(1, 0.5)
		krmit.t.Position = UDim2.new(1, -7, 0.5, -2)
		local max = Styl.text(ram, "Max", 0, 0, KRMIT_SIRKA, 40, 20, ZLATA)
		max.AnchorPoint = Vector2.new(1, 0.5)
		max.Position = UDim2.new(1, -7, 0.5, -2)
		max.Text = Texty.MAX
		max.Visible = false
		local r: Radek = {
			ram = ram, obtah = obtah, portret = portret, pohled = pohled, kamera = kamera, herec = nil, klic = "", jmeno = jmeno, popis = popis,
			prijem = prijem, prijemText = prijemText, pruh = pruh, vypln = vypln, cisla = cisla, krmit = krmit, max = max,
			bublina = bublina, bublinaZnak = bublinaZnak, prosi = nil,
			tvor = 0, podil = 0, uroven = 0, xp = 0, radostOd = 0,
		}
		-- Stisk mysi nebo prstu: krmi hned a drzenim dal. Ovladac a klavesnice jdou pres Activated.
		krmit.t.InputBegan:Connect(function(vstup: InputObject)
			if vstup.UserInputType == Enum.UserInputType.MouseButton1 or vstup.UserInputType == Enum.UserInputType.Touch then
				if r.tvor ~= 0 then
					Styl.poskocit(krmit.t, 0.9)
					zacitDrzet(r.tvor, vstup)
				end
			end
		end)
		krmit.t.Activated:Connect(function(vstup: InputObject)
			local typ = if vstup then vstup.UserInputType else nil
			if typ ~= Enum.UserInputType.MouseButton1 and typ ~= Enum.UserInputType.Touch and r.tvor ~= 0 then
				nakrmit(r.tvor)
			end
		end)
		return r
	end

	-- Mazlicek ve scence radku. Kamera ho ma celeho, i kdyz pri radosti vyskoci.
	local function obsadit(r: Radek, druh: string, faze: number)
		local klic = `{druh}:{faze}`
		if klic == r.klic then
			return
		end
		r.klic = klic
		if r.herec then
			r.herec.model:Destroy()
		end
		local herec = Scenka.tvor(r.pohled, druh, faze, 3)
		r.herec = herec
		if herec then
			local dalka = math.max(1.85, herec.polomer * 1.05) / math.tan(math.rad(12)) + herec.polomer
			local kam = Vector3.new(0, 1.55, 0)
			r.kamera.CFrame = CFrame.lookAt(kam + Vector3.new(-0.28, 0.2, -1).Unit * dalka, kam)
		end
		local d = Druhy.najit(druh)
		local barva = if d then Druhy.BARVY_ELEMENTU[d.elementy[1]] else Styl.MODRA
		Scenka.prechod(r.ram, Styl.KARTA:Lerp(barva, 0.5), Styl.VNITREK:Lerp(barva, 0.18)) -- radek v barve zivlu
		Scenka.prechod(r.portret, barva:Lerp(Color3.new(1, 1, 1), 0.3), barva:Lerp(Styl.INK, 0.4))
	end

	-- Mazlicci v otevrenem panelu dychaji a rozhlizeji se, nakrmeny se raduje (30krat za sekundu)
	local odKresleni = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if not otevreny then
			return
		end
		odKresleni += dt
		if odKresleni < 1 / 31 then
			return
		end
		odKresleni = 0
		local ted = os.clock()
		for i, r in radky do
			local herec = r.herec
			if not herec or not r.ram.Visible then
				continue
			end
			local od = ted - r.radostOd
			local raduje = od < RADOST
			r.obtah.Color = if raduje then ZLATA else Styl.INK
			r.krmit.obtah.Color = if r.prosi == "svacina" and ted * 2 % 1 < 0.5 then ZLATA else Styl.INK
			if r.prosi then
				r.bublina.Rotation = math.sin(ted * 4) * 8
			end
			if raduje then
				Scenka.hrej(herec, CFrame.new(0, 0.35 * math.abs(math.sin(od * 7)), 0), Pohyb.nalada("radost", od))
			else
				local poza, skok, otoceni = Pohyb.predstaveni(ted + i * 3.7)
				Scenka.hrej(herec, CFrame.new(0, skok * 2, 0) * CFrame.Angles(0, otoceni, 0), poza)
			end
		end
	end)

	prekreslit = function()
		local s = stav
		local id = otevreny
		local h = if s and id then najitHabitat(s, id) else nil
		if not s or not id or not h then
			return
		end
		local obrazovka = g.AbsoluteSize
		local pomer = math.clamp(math.min(obrazovka.X / 790, obrazovka.Y / 500), 0.25, 1)
		meritko.Scale = pomer
		plocha.Size = UDim2.fromOffset(obrazovka.X / pomer, obrazovka.Y / pomer)
		-- Feed a krizek maji i na zmensenem telefonu aspon PRST skutecnych pixelu
		local prst = math.clamp(math.ceil(PRST / pomer), 48, 72)
		-- Na nizke obrazovce (telefon nalezato ma 500 bodu navrhu na vysku) jsou radky tesneji, at se vejdou ctyri
		local vyskaRadku = prst + (if obrazovka.Y / pomer < 560 then 8 elseif obrazovka.Y / pomer < 680 then 12 else 34)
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
			local naRadky = obrazovka.Y / pomer - NAHORE - 6 - hlava - patka - 12
			vyskaRadku = math.clamp(math.floor(naRadky / obyvatel), prst + 6, vyskaRadku)
		end

		local zivel = Druhy.JMENA_ELEMENTU[h.element :: Druhy.Element] or h.element
		Obrazky.nastav(znak, h.element)
		nadpis.Text = (string.gsub(Texty.habitatZivlu(zivel), " ", PEVNA))
		local sirkaTitulu = SIRKA - prst - 86 - 32
		titul.Size = UDim2.fromOffset(sirkaTitulu, prst)
		titul.BackgroundColor3 = (Druhy.BARVY_ELEMENTU[h.element :: Druhy.Element] or Styl.MODRA):Lerp(Styl.INK, 0.12)
		nadpis.Size = UDim2.fromOffset(sirkaTitulu - 54, prst - 6)
		obarvitLem(Druhy.BARVY_ELEMENTU[h.element :: Druhy.Element] or Styl.MODRA)
		jidloCip.Position = UDim2.fromOffset(sirkaTitulu + 16, 7)
		jidloCip.Size = UDim2.fromOffset(86, prst)
		jidlo.Size = UDim2.fromOffset(48, prst)
		jidlo.Text = Styl.kratce(s.jidlo)
		jidlo.TextColor3 = if s.jidlo > 0 then Styl.KREM else Styl.CHYBI
		velikost(zavrit, prst, prst)
		zavrit.t.Position = UDim2.fromOffset(SIRKA - prst - 8, 7)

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
			local povysil = not novyTvor and tvor.level > r.uroven
			local pribylo = if novyTvor or povysil then 0 else tvor.xp - r.xp
			r.tvor = tvor.id
			r.xp = tvor.xp
			r.ram.Visible = true
			r.ram.Position = UDim2.fromOffset(0, (i - 1) * vyskaRadku)
			local vyska = vyskaRadku - 6
			r.ram.Size = UDim2.new(1, 0, 0, vyska)
			r.ram:SetAttribute("Tvor", tvor.id)
			-- Ctverec s mazlickem podle vysky radku, vedle nej sloupec se jmenem a pruhem, vpravo Feed
			local ctverec = math.min(vyska - 12, 66)
			r.portret.Position = UDim2.fromOffset(6, (vyska - 4 - ctverec) / 2)
			r.portret.Size = UDim2.fromOffset(ctverec, ctverec)
			obsadit(r, tvor.druh, faze)
			local zleva = ctverec + 15
			local sloupec = SIRKA - 16 - zleva - KRMIT_SIRKA - 14
			local nizky = vyska < 58 -- jmeno a pruh se do nizkeho radku vejdou jen tesne pod sebe
			r.jmeno.Position = UDim2.fromOffset(zleva, if nizky then 1 elseif vyska >= 74 then 5 else 4)
			r.jmeno.Size = UDim2.fromOffset(sloupec, if nizky then 20 else 22)
			r.jmeno.Text = `{Texty.FAZE[faze] or ""} {if druh then druh.jmeno else tvor.druh}`
			r.prijem.Visible = vyska >= 74
			r.prijem.Position = UDim2.fromOffset(zleva, 27)
			-- Prani ma ve vyssim radku prednost pred vydelkem, v nizkem zbyde bublina u portretu
			local prani = PraniMazlicka.ceho(tvor.id)
			r.prijemText.Text = if prani then Texty.PRANI[prani] elseif druh then Texty.petsZaMinutu(tostring(Druhy.prijem(druh, tvor.level))) else ""
			r.prijemText.TextColor3 = if prani then PraniMazlicka.RUZOVA else Styl.KREM
			local minceZnak = r.prijem:FindFirstChildOfClass("Frame")
			if minceZnak then
				minceZnak.Visible = prani == nil
			end
			r.bublina.Visible = prani ~= nil
			if prani and prani ~= r.prosi then
				Obrazky.nastav(r.bublinaZnak, PraniMazlicka.IKONY[prani])
				Styl.poskocit(r.bublina, 0.4)
			end
			r.prosi = prani
			r.pruh.Position = UDim2.new(0, zleva, 1, if nizky then -7 else -9)
			r.pruh.Size = UDim2.fromOffset(sloupec, if nizky then 18 else 20)
			r.popis.Text = Texty.panelUroven(tvor.level)
			local treba = Druhy.xpNaDalsi(tvor.level)
			local podil = if naMaximu then 1 else math.clamp(tvor.xp / treba, 0, 1)
			r.cisla.Text = if naMaximu then Texty.MAX else (PraniMazlicka.doUrovne(tvor.level, tvor.xp, s.jidlo))
			r.vypln.BackgroundColor3 = if naMaximu then ZLATA else ZELENA
			if novyTvor or tvor.level ~= r.uroven then
				-- Jiny mazlicek nebo nova uroven: pruh skoci (po povyseni zacina zase od nuly)
				r.vypln.Size = UDim2.fromScale(podil, 1)
			elseif podil ~= r.podil then
				TweenService:Create(r.vypln, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(podil, 1) }):Play()
			end
			r.podil = podil
			r.uroven = tvor.level
			if povysil or pribylo > 0 then
				r.radostOd = os.clock()
				Styl.vyletet(r.ram, zleva + sloupec / 2, 16, if povysil then `{Texty.panelUroven(tvor.level)}!` else Texty.petsZiskXp(pribylo), if povysil then ZLATA else Styl.TYRKYS)
				if povysil then
					Styl.poskocit(r.portret, 1.3)
				end
			end
			r.krmit.t.Visible = not naMaximu
			r.max.Visible = naMaximu
			velikost(r.krmit, KRMIT_SIRKA, prst)
			if not naMaximu then
				local muze = s.jidlo > 0
				r.krmit.napis.Text = Texty.nakrmit(if muze then math.min(s.jidlo, davka(tvor)) else davka(tvor))
				r.krmit.t.BackgroundColor3 = if muze then ZELENA else Styl.VYPNUTA
				r.krmit.t:SetAttribute("Davka", davka(tvor))
			end
		end
		for i = #moji + 1, #radky do
			radky[i].ram.Visible = false
			radky[i].tvor = 0
		end
		prazdno.Visible = #moji == 0
		local vyskaSeznamu = if #moji == 0 then 72 else #moji * vyskaRadku
		seznam.Position = UDim2.fromOffset(8, hlava + 6)
		seznam.Size = UDim2.new(1, -16, 0, vyskaSeznamu)

		-- Paticka: obsazenost a odkaz na vylepseni (karta vybehu je v Build)
		local dole = hlava + 6 + vyskaSeznamu
		local kapacita = Stavby.kapacita(h.uroven)
		local maloJidla = os.clock() < hlaska
		mist.Position = UDim2.fromOffset(12, dole)
		mist.Size = UDim2.fromOffset(SIRKA - 24 - 186, patka)
		mist.Text = if maloJidla then Texty.PANEL_MALO_JIDLA else Texty.panelMist(#moji, kapacita)
		mist.TextColor3 = if maloJidla then Styl.CHYBI else SEDY_TEXT
		vylepsit.t.Visible = jdeVylepsit
		maximum.Visible = not jdeVylepsit
		vylepsit.t.Position = UDim2.fromOffset(SIRKA - 186, dole)
		velikost(vylepsit, 178, patka)
		maximum.Position = UDim2.fromOffset(SIRKA - 178, dole)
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
	if zmena then
		for i, r in radky do
			if r.ram.Visible then
				Styl.poskocit(r.portret, 0.5, i * 0.05)
			end
		end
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
		-- Obrys se kresli jen ze sveta, ne z PlayerGui. Bez cile (Adornee = nil) obtahne sveho rodice, proto ma
		-- vlastni prazdnou slozku: primo ve workspace by po zavreni panelu obtahl cely ostrov.
		local slozka = Instance.new("Folder")
		slozka.Name = "HabitatOutline"
		slozka.Parent = workspace
		z.Parent = slozka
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
	hrac:GetAttributeChangedSignal("Prani"):Connect(function()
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
