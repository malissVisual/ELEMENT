--!strict
-- Okno Pet Training u krystaloveho oltare v jeskyni (zadani autora 24. 12.: "vylepseni zivotu, zlata a sily").
-- Vlevo zivy mazlicek a rada vsech mazlicku, vpravo tri vlastnosti: kolik stupnu z peti maji, kolik je ted,
-- kolik bude a cena v krystalech. Jedno klepnuti trenuje. Cenu i vysledek urcuje server (Systems/Trenink),
-- cisla jsou ze stejnych vzorcu jako v souboji (Shared.Boj, Shared.Druhy, Shared.Trenink).
-- Vyzvu Train si dava klient na dil AltarSpot vlastniho oltare (stejne jako Controllers/Dojo).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Trenink)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Kvalita = require(script.Parent.Parent.Kvalita)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Styl = require(script.Parent.Parent.Styl)
local Partak = require(script.Parent.Partak)
local Zvuky = require(script.Parent.Zvuky)
require(script.Parent.Parent.IkonyJeskyne) -- obrazek "Krystal" a barva okna

local Trenink = {}
local hrac = Players.LocalPlayer
local T = Texty.TRENINK
local OKNO = "Trenink"
local DOSAH = 8 -- vyzva u oltare
local ODCHOD = 17 -- dal od oltare se okno zavre (server dovoli 22)
local POTVRZENI = 2 -- sekund, po ktere tlacitko ceka na odpoved serveru
local FIALOVA = Color3.fromHex("8A5AD6")
local KRYSTAL = Color3.fromHex("C9A2FF")

type Tvor = { id: number, druh: string, level: number, trenink: Pravidla.Stupne? }
type Stav = { tvorove: { Tvor }, krystaly: number? }

local stav: Stav? = nil
local vybrany = 0
local ceka = 0 -- os.clock() odeslaneho treninku, 0 = nic neceka
local kreslit: (() -> ())? = nil
local oslavit: ((vlastnost: string, stupen: number) -> ())? = nil

-- Vlastnosti v poradi radku: obrazek a barva
local RADKY = {
	{ klic = "sila", ikona = "Souboj", barva = Color3.fromHex("D9534F") },
	{ klic = "zivoty", ikona = "Krizeni", barva = Color3.fromHex("E0679A") },
	{ klic = "zlato", ikona = "Zlato", barva = Color3.fromHex("E0A52E") },
}

local function najitTvora(id: number): Tvor?
	for _, tvor in if stav then stav.tvorove else {} do
		if tvor.id == id then
			return tvor
		end
	end
	return nil
end

local function hodnota(druh: Druhy.Druh, level: number, trenink: Pravidla.Stupne?, vlastnost: string): number
	if vlastnost == "zlato" then
		return Druhy.prijem(druh, level, trenink)
	end
	local b = Boj.bojovnik(druh, level, nil, trenink)
	return if vlastnost == "sila" then b.sila else b.maxZivoty
end

local function vylepseny(trenink: Pravidla.Stupne?, vlastnost: string): Pravidla.Stupne
	local novy: any = {}
	for _, v in Pravidla.VLASTNOSTI do
		novy[v] = Pravidla.stupen(trenink, v) + (if v == vlastnost then 1 else 0)
	end
	return novy
end

---------------------------------------------------------------------------------------------------
-- Okno
---------------------------------------------------------------------------------------------------

type Radek = { karta: Frame, bonus: TextLabel, cislo: TextLabel, dilky: { Frame }, b: Styl.Tlacitko }
type Dlazdice = { t: TextButton, obraz: Frame, obtah: UIStroke, id: number }

local JW, JH = 324, 244 -- jeviste

local function postavit()
	local okno = Okna.nove(OKNO, "PetTraining", "Krystal", T.jmeno, 214)
	local prst = okno.prst
	local hlavni = Styl.ram(okno.panel, "Main", 0, 0, 760, 400)
	-- Krystaly jsou videt vzdy: v Hud pocitadlo nemaji
	local mamText = Styl.cip(hlavni, "Crystals", 586, -13, 110, 34, Styl.VNITREK, "Krystal", 19)

	-- Jeviste s mazlickem
	local jeviste = Styl.ram(hlavni, "Stage", 14, 40, JW, JH, Color3.new(1, 1, 1), 16)
	jeviste.ClipsDescendants = true
	Styl.obtah(jeviste, Styl.INK, 2)
	local pozadi = Instance.new("UIGradient")
	pozadi.Rotation = 90
	pozadi.Color = ColorSequence.new(Color3.fromHex("33284F"), Color3.fromHex("5A3F92"))
	pozadi.Parent = jeviste
	local zar = Styl.ram(jeviste, "Glow", 0, 0, JW, JH, KRYSTAL)
	zar.BackgroundTransparency = 1
	local plocha = Styl.ram(jeviste, "Pet", 0, 0, JW, JH - 40)
	plocha.ZIndex = 2
	local scena = Obrazky.scena(plocha, JW / (JH - 40))
	local jmeno = Styl.text(jeviste, "Name", 52, JH - 50, JW - 104, 26, 21)
	jmeno.ZIndex = 4
	Styl.obrys(jmeno, 2.2)
	local stupne = Styl.text(jeviste, "Training", 52, JH - 25, JW - 104, 20, 16, KRYSTAL)
	stupne.ZIndex = 4
	Styl.obrys(stupne, 1.6)
	local prazdno = Styl.text(jeviste, "Empty", 40, 90, JW - 80, 60, 20)
	prazdno.ZIndex = 4
	prazdno.Text = T.zadny
	Styl.obrys(prazdno, 2.5)

	-- Rada mazlicku pod jevistem
	local rada = Instance.new("ScrollingFrame")
	rada.Name = "Pets"
	rada.Position = UDim2.fromOffset(14, 292)
	rada.Size = UDim2.fromOffset(JW, 62)
	rada.BackgroundColor3 = Styl.VNITREK
	rada.BorderSizePixel = 0
	rada.ScrollBarThickness = 4
	rada.ScrollBarImageColor3 = Styl.TLUMENA
	rada.ScrollingDirection = Enum.ScrollingDirection.X
	rada.CanvasSize = UDim2.new()
	rada.Parent = hlavni
	Styl.zaoblit(rada, 12)
	local dlazdice: { Dlazdice } = {}

	local napoveda = Styl.text(hlavni, "Hint", 14, 360, 732, 30, 17, Styl.TLUMENA)

	local cas = 0 -- vlastni hodiny predstaveni mazlicka, pri treninku skoci na radost
	local skokOd = -10

	local function vybrat(id: number)
		if id ~= vybrany then
			vybrany = id
			ceka = 0
			cas = 0
			if kreslit then
				kreslit()
			end
		end
	end
	local function posunout(o: number)
		local s = stav
		if not s or #s.tvorove == 0 then
			return
		end
		local kde = 1
		for i, tvor in s.tvorove do
			if tvor.id == vybrany then
				kde = i
			end
		end
		local novy = (kde - 1 + o) % #s.tvorove + 1
		vybrat(s.tvorove[novy].id)
		rada.CanvasPosition = Vector2.new(math.max(0, ((novy - 1) * 58 - JW / 2 + 32) * rada.AbsoluteSize.X / JW), 0)
	end
	local sipky: { TextButton } = {}
	for i, o in { -1, 1 } do
		local b = Styl.tlacitko(jeviste, if o < 0 then "Previous" else "Next", if o < 0 then 6 else JW - 50, JH - 50, 44, 44, Styl.MODRA, 22)
		b.napis.Text = if o < 0 then "<" else ">"
		b.t.ZIndex = 5
		prst(b.t, function()
			posunout(o)
		end)
		sipky[i] = b.t
	end

	local function kreslitRadu(s: Stav)
		for i, tvor in s.tvorove do
			local d = dlazdice[i]
			if not d then
				local t = Instance.new("TextButton")
				t.Name = "Pet" .. i
				t.Position = UDim2.fromOffset(6 + (i - 1) * 58, 5)
				t.Size = UDim2.fromOffset(52, 48)
				t.BackgroundColor3 = Styl.KARTA
				t.BorderSizePixel = 0
				t.Text = ""
				t.AutoButtonColor = false
				t.Parent = rada
				Styl.zaoblit(t, 9)
				local nova: Dlazdice = { t = t, obraz = Obrazky.misto(t, UDim2.fromOffset(26, 24), 42), obtah = Styl.obtah(t, Styl.INK, 2), id = 0 }
				dlazdice[i] = nova
				prst(t, function()
					vybrat(nova.id)
				end)
				d = nova
			end
			d.id = tvor.id
			d.t.Visible = true
			local druh = Druhy.najit(tvor.druh)
			if druh then
				Obrazky.portret(d.obraz, tvor.druh, false, Druhy.faze(tvor.level))
				d.t.BackgroundColor3 = Styl.KARTA:Lerp(Druhy.BARVY_ELEMENTU[druh.elementy[1]], 0.45)
			end
			d.obtah.Color = if tvor.id == vybrany then Styl.ZLATA else Styl.INK
			d.obtah.Thickness = if tvor.id == vybrany then 3 else 2
		end
		for i = #s.tvorove + 1, #dlazdice do
			dlazdice[i].t.Visible = false
		end
		-- Panel ma meritko (Okna), do CanvasSize se pocita samo
		rada.CanvasSize = UDim2.fromOffset(8 + #s.tvorove * 58, 0)
	end

	-- Tri vlastnosti
	local radky: { Radek } = {}
	for i, r in RADKY do
		local karta = Styl.ram(hlavni, "Stat" .. i, 350, 46 + (i - 1) * 104, 396, 98, Styl.KARTA:Lerp(r.barva, 0.22), 14)
		Styl.obtah(karta, Styl.INK, 2)
		local znak = Styl.ram(karta, "Icon", 12, 14, 48, 48, r.barva, 11)
		Styl.plastika(znak, 48, 5)
		Styl.obtah(znak, Styl.INK, 2)
		Obrazky.ikona(znak, r.ikona, UDim2.fromOffset(24, 23), 34)
		local nazev = Styl.text(karta, "Label", 72, 8, 110, 22, 18, nil, Enum.TextXAlignment.Left)
		nazev.Text = T.vlastnosti[r.klic]
		Styl.obrys(nazev, 1.8)
		local bonus = Styl.text(karta, "Bonus", 184, 8, 70, 22, 16, KRYSTAL, Enum.TextXAlignment.Right)
		Styl.obrys(bonus, 1.6)
		local cislo = Styl.text(karta, "Value", 72, 31, 184, 30, 23, nil, Enum.TextXAlignment.Left)
		Styl.obrys(cislo, 2)
		local dilky: { Frame } = {}
		for d = 1, Pravidla.STUPNU do
			local f = Styl.ram(karta, "Stage" .. d, 12 + (d - 1) * 49, 72, 45, 15, Styl.INK, 5)
			Styl.obtah(f, Styl.INK, 1.5)
			dilky[d] = f
		end
		local b = Styl.tlacitko(karta, "Train", 268, 16, 116, 62, Styl.ZELENA, 24, "Krystal", 30)
		prst(b.t, function()
			local tvor, s = najitTvora(vybrany), stav
			local cena = if tvor then Pravidla.cena(tvor.trenink, r.klic) else nil
			if not tvor or not s or not cena or (s.krystaly or 0) < cena or os.clock() - ceka < POTVRZENI then
				return
			end
			ceka = os.clock()
			Sit.zprava("Trenink"):FireServer(tvor.id, r.klic)
		end)
		radky[i] = { karta = karta, bonus = bonus, cislo = cislo, dilky = dilky, b = b }
	end

	local function prekreslit()
		local s = stav
		if not s or not okno.jeOtevrene() then
			return
		end
		if not najitTvora(vybrany) and s.tvorove[1] then
			vybrany = s.tvorove[1].id
		end
		local mam = s.krystaly or 0
		mamText.Text = Styl.sCarkami(mam)
		kreslitRadu(s)
		local tvor = najitTvora(vybrany)
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		prazdno.Visible = druh == nil
		plocha.Visible = druh ~= nil
		for _, t in sipky do
			t.Visible = #s.tvorove > 1
		end
		if not tvor or not druh then
			jmeno.Text, stupne.Text, napoveda.Text = "", "", T.rada
			for _, r in radky do
				r.karta.Visible = false
			end
			return
		end
		scena.ukaz(druh.id, Druhy.faze(tvor.level), Druhy.BARVY_ELEMENTU[druh.elementy[1]])
		jmeno.Text = `{druh.jmeno} Lv {tvor.level}`
		local celkem, nejlevnejsi = 0, math.huge
		for i, popis in RADKY do
			local r = radky[i]
			local ma = Pravidla.stupen(tvor.trenink, popis.klic)
			local cena = Pravidla.cena(tvor.trenink, popis.klic)
			celkem += ma
			r.karta.Visible = true
			for d, f in r.dilky do
				f.BackgroundColor3 = if d <= ma then popis.barva:Lerp(Color3.new(1, 1, 1), 0.25) else Styl.INK
			end
			r.bonus.Text = if ma > 0 then `+{math.floor((Pravidla.nasobek(tvor.trenink, popis.klic) - 1) * 100 + 0.5)}%` else ""
			local ted = hodnota(druh, tvor.level, tvor.trenink, popis.klic)
			if cena then
				local pak = hodnota(druh, tvor.level, vylepseny(tvor.trenink, popis.klic), popis.klic)
				r.cislo.Text = `{Styl.sCarkami(ted)} → {Styl.sCarkami(pak)}`
				r.b.napis.Text = tostring(cena)
				nejlevnejsi = math.min(nejlevnejsi, cena)
			else
				r.cislo.Text = Styl.sCarkami(ted)
				r.b.napis.Text = T.hotovo
			end
			if r.b.znak then
				r.b.znak.Visible = cena ~= nil
			end
			local jde = cena ~= nil and mam >= cena
			Styl.zapnout(r.b, jde, Styl.ZELENA)
			r.b.napis.TextColor3 = if cena and not jde then Styl.CHYBI else Styl.KREM
		end
		stupne.Text = T.stupne(celkem, #RADKY * Pravidla.STUPNU)
		napoveda.Text = if nejlevnejsi == math.huge then T.plny elseif mam < nejlevnejsi then T.chybi(nejlevnejsi - mam) else T.rada
	end
	kreslit = prekreslit

	-- Kostky krystalu se slitnou do mazlicka, ten se zaraduje a nova cast rady poskoci
	oslavit = function(vlastnost: string, stupen: number)
		ceka = 0
		if not okno.jeOtevrene() then
			return
		end
		for i, popis in RADKY do
			if popis.klic ~= vlastnost then
				continue
			end
			local r = radky[i]
			local f = r.dilky[stupen]
			if f then
				Styl.poskocit(f, 1.7)
			end
			Styl.poskocit(r.b.obsah, 0.8)
			Styl.vyletet(r.karta, 160, 26, T.stoupl(T.vlastnosti[vlastnost]), popis.barva:Lerp(Color3.new(1, 1, 1), 0.55))
			Zvuky.hrat(if stupen >= Pravidla.STUPNU then "vzacna" else "level")
			-- Radost s otockou je v predstaveni mazlicka od 9,4. sekundy (Pohyb.predstaveni)
			cas = 9.5
			skokOd = os.clock()
			zar.BackgroundTransparency = 0.25
			TweenService:Create(zar, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
			local kolik = if Kvalita.klid() then 0 else 16
			for k = 1, kolik do
				local uhel = k / kolik * 2 * math.pi
				local velky = 9 + k % 3 * 4
				local p = Styl.ram(jeviste, "Spark", JW / 2 + math.cos(uhel) * 190, JH / 2 - 16 + math.sin(uhel) * 140, velky, velky, if k % 2 == 0 then KRYSTAL else popis.barva, 3)
				p.AnchorPoint = Vector2.new(0.5, 0.5)
				p.Rotation = k * 40
				p.ZIndex = 3
				local dovnitr = TweenInfo.new(0.32 + k % 4 * 0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				TweenService:Create(p, dovnitr, { Position = UDim2.fromOffset(JW / 2, JH / 2 - 10), Rotation = k * 40 + 180 }):Play()
				task.delay(dovnitr.Time, function()
					-- a z mazlicka vystrikne vzhuru
					TweenService:Create(p, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Position = UDim2.fromOffset(JW / 2 + math.cos(uhel) * 120, JH / 2 - 40 - math.abs(math.sin(uhel)) * 90),
						BackgroundTransparency = 1,
						Rotation = k * 40 + 360,
					}):Play()
				end)
				task.delay(dovnitr.Time + 0.55, function()
					p:Destroy()
				end)
			end
			break
		end
	end

	local bezeni: RBXScriptConnection? = nil
	okno.poZmene(function(otevrene: boolean)
		if bezeni then
			bezeni:Disconnect()
			bezeni = nil
		end
		if not otevrene then
			return
		end
		ceka = 0
		prekreslit()
		bezeni = RunService.RenderStepped:Connect(function(dt: number)
			cas += dt
			local u = (os.clock() - skokOd - 0.32) / 0.5
			scena.tocit(cas * 0.6, if u > 0 and u < 1 then math.sin(u * math.pi) * 0.22 else 0)
		end)
	end)
end

local function otevrit()
	local partak = Partak.zvoleny()
	if partak > 0 and najitTvora(partak) then
		vybrany = partak
	end
	Okna.otevrit(OKNO)
end

---------------------------------------------------------------------------------------------------

-- Oltar na mem ostrove (jen s otevrenym dolem)
local function mojeMisto(): BasePart?
	local cislo = hrac:GetAttribute("Ostrov")
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = if ostrovy and typeof(cislo) == "number" then ostrovy:FindFirstChild("Ostrov_" .. cislo) else nil
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local jeskyne = obsah and obsah:FindFirstChild("Cave")
	local oltar = jeskyne and jeskyne:FindFirstChild("Altar")
	local misto = oltar and oltar:FindFirstChild("AltarSpot")
	return if misto and misto:IsA("BasePart") then misto else nil
end

local function obnovitVyzvu(okno: () -> boolean)
	local misto = mojeMisto()
	if not misto then
		if okno() then
			Okna.zavrit()
		end
		return
	end
	if not misto:FindFirstChild("TrainPrompt") then
		local nova = Instance.new("ProximityPrompt")
		nova.Name = "TrainPrompt"
		nova.ActionText = T.vyzva
		nova.ObjectText = T.oltar
		nova.HoldDuration = 0
		nova.MaxActivationDistance = DOSAH
		nova.RequiresLineOfSight = false
		nova.Triggered:Connect(otevrit)
		nova.Parent = misto
	end
	local postava = hrac.Character
	if okno() and (not postava or (postava:GetPivot().Position - misto.Position).Magnitude > ODCHOD) then
		Okna.zavrit()
	end
end

function Trenink.start()
	local otevreno = false
	Okna.poZmene(function(jmeno: string?)
		otevreno = jmeno == OKNO
	end)
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		if kreslit then
			kreslit()
		end
	end)
	Sit.zprava("Trenink").OnClientEvent:Connect(function(_: number, vlastnost: string, stupen: number)
		if oslavit then
			oslavit(vlastnost, stupen)
		end
	end)
	postavit()
	while true do
		obnovitVyzvu(function(): boolean
			return otevreno
		end)
		task.wait(0.25)
	end
end

return Trenink
