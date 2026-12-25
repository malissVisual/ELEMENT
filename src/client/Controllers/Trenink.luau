--!strict
-- Okno Pet Training u krystaloveho oltare v jeskyni (zadani autora 24. 12.: "vylepseni zivotu, zlata a sily").
-- Vlevo zivy mazlicek a pod nim karty vsech mazlicku, vpravo tri vlastnosti: kolik je ted, kolik bude, kolik
-- stupnu z peti maji, cena v krystalech a pod ni tlacitko Train. Jedno klepnuti trenuje. Cenu i vysledek urcuje server
-- (Systems/Trenink), cisla jsou ze stejnych vzorcu jako v souboji (Shared.Boj, Shared.Druhy, Shared.Trenink).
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
local Zivly = require(script.Parent.Parent.Zivly)
local Partak = require(script.Parent.Partak)
local Zvuky = require(script.Parent.Zvuky)

local Trenink = {}
local hrac = Players.LocalPlayer
local T = Texty.TRENINK
local OKNO = "Trenink"
local DOSAH = 8 -- vyzva u oltare
local ODCHOD = 17 -- dal od oltare se okno zavre (server dovoli 22)
local POTVRZENI = 2 -- sekund, po ktere tlacitko ceka na odpoved serveru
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

type Radek = { karta: Frame, bonus: TextLabel, cislo: TextLabel, dilky: { Frame }, cena: Frame, cenaText: TextLabel, b: Styl.Tlacitko }
type Karta = { t: TextButton, portret: Frame, uroven: TextLabel, obtah: UIStroke, id: number }

-- Rozvrzeni v bodech navrhu: vlevo jeviste a karty mazlicku, vpravo tri vlastnosti a jedna veta
local LEVY, HORE, DOLE = 8, 36, 392
local JW, JH = 320, 236 -- jeviste
local KARTA_W, KARTA_H, ROZTEC, NAJEDNOU = 74, 108, 82, 4
local PRAVY_X, PRAVY_W, RADEK_H = 340, 412, 104

local function postavit()
	local okno = Okna.nove(OKNO, "PetTraining", "Krystal", T.jmeno, 214)
	local prst = okno.prst
	local hlavni = Styl.ram(okno.panel, "Main", 0, 0, 760, 400)
	-- Krystaly jsou videt vzdy: v Hud pocitadlo nemaji
	local mamText = Styl.cip(hlavni, "Crystals", 586, -13, 110, 34, Styl.VNITREK, "Krystal", 19)

	-- Bez mazlicka neni koho trenovat: jedna karta pres cele okno
	local prazdno = Styl.ram(hlavni, "Empty", LEVY, HORE, 744, DOLE - HORE, Styl.KARTA, Styl.ROH)
	Obrazky.ikona(prazdno, "Hnizdo", UDim2.fromOffset(372, 146), 96)
	Styl.text(prazdno, "Text", 40, 206, 664, 34, 22).Text = T.zadny

	-- Jeviste s mazlickem
	local jeviste = Styl.ram(hlavni, "Stage", LEVY, HORE, JW, JH, Styl.VNITREK, Styl.ROH)
	jeviste.ClipsDescendants = true
	local zar = Styl.ram(jeviste, "Glow", 0, 0, JW, JH, KRYSTAL, Styl.ROH)
	zar.BackgroundTransparency = 1
	local plocha = Styl.ram(jeviste, "Pet", 0, 0, JW, JH - 36)
	plocha.ZIndex = 2
	local scena = Obrazky.scena(plocha, JW / (JH - 36))
	local stitek = Styl.ram(jeviste, "NameTag", 70, JH - 36, JW - 140, 28, Styl.DRAHA, 8)
	stitek.BackgroundTransparency = 0.15
	stitek.ZIndex = 4
	local jmeno = Styl.text(stitek, "Name", 6, 3, JW - 152, 22, 17)

	-- Karty mazlicku pod jevistem. Seznam je o 3 body vetsi, aby neorizl okraj vybrane.
	local rada = Instance.new("ScrollingFrame")
	rada.Name = "Pets"
	rada.Position = UDim2.fromOffset(LEVY - 3, DOLE - KARTA_H - 3)
	rada.Size = UDim2.fromOffset(JW + 6, KARTA_H + 6)
	rada.BackgroundTransparency = 1
	rada.BorderSizePixel = 0
	rada.ScrollBarThickness = 5
	rada.ScrollBarImageColor3 = Styl.TLUMENA
	rada.ScrollingDirection = Enum.ScrollingDirection.X
	rada.CanvasSize = UDim2.new()
	rada.Parent = hlavni
	local karty: { Karta } = {}

	local napoveda = Styl.text(hlavni, "Hint", PRAVY_X, DOLE - 24, PRAVY_W, 24, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)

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

	local function kreslitRadu(s: Stav)
		local pocet = #s.tvorove
		local vyska = if pocet > NAJEDNOU then KARTA_H - 9 else KARTA_H -- pod kartami je posuvnik
		for i, tvor in s.tvorove do
			local k = karty[i]
			if not k then
				local t = Instance.new("TextButton")
				t.Name = "Pet" .. i
				t.Size = UDim2.fromOffset(KARTA_W, vyska)
				t.BorderSizePixel = 0
				t.Text = ""
				t.AutoButtonColor = false
				t.Parent = rada
				Styl.zaoblit(t, Styl.ROH)
				local uroven = Styl.text(t, "Level", 3, 0, KARTA_W - 6, 22, 16)
				uroven.AnchorPoint = Vector2.new(0, 1)
				uroven.Position = UDim2.new(0, 3, 1, -4)
				uroven.ZIndex = 4
				local nova: Karta = {
					t = t, portret = Obrazky.misto(t, UDim2.fromOffset(KARTA_W / 2, 43), 66), uroven = uroven,
					obtah = Styl.obtah(t, Styl.OKRAJ, 3, true), id = 0,
				}
				karty[i] = nova
				prst(t, function()
					vybrat(nova.id)
				end)
				k = nova
			end
			k.id = tvor.id
			k.t.Visible = true
			k.t.Size = UDim2.fromOffset(KARTA_W, vyska)
			k.t.Position = UDim2.fromOffset(3 + (i - 1) * ROZTEC, 3)
			k.uroven.Text = Texty.urovenKratce(tvor.level)
			local druh = Druhy.najit(tvor.druh)
			if druh then
				Zivly.karta(k.t, druh.elementy[1], Styl.ROH)
				Obrazky.portretPozdeji(k.portret, tvor.druh, Druhy.faze(tvor.level))
			end
			k.obtah.Color = if tvor.id == vybrany then Styl.VYBER else Styl.OKRAJ
		end
		for i = pocet + 1, #karty do
			karty[i].t.Visible = false
		end
		-- Panel ma meritko (Okna), do CanvasSize se pocita samo
		rada.CanvasSize = UDim2.fromOffset(if pocet > NAJEDNOU then 6 + pocet * ROZTEC - (ROZTEC - KARTA_W) else 0, 0)
	end

	-- Vybrany mazlicek ma byt v rade videt hned po otevreni
	local function kVybranemu()
		for i, tvor in if stav then stav.tvorove else {} do
			if tvor.id == vybrany then
				rada.CanvasPosition = Vector2.new(math.max(0, ((i - 0.5) * ROZTEC - JW / 2) * rada.AbsoluteSize.X / (JW + 6)), 0)
			end
		end
	end

	-- Tri vlastnosti
	local radky: { Radek } = {}
	for i, r in RADKY do
		local karta = Styl.ram(hlavni, "Stat" .. i, PRAVY_X, HORE + (i - 1) * (RADEK_H + 8), PRAVY_W, RADEK_H, Styl.KARTA, Styl.ROH)
		local znak = Styl.ram(karta, "Icon", 12, 12, 52, 52, Styl.VNITREK, 8)
		Obrazky.ikona(znak, r.ikona, UDim2.fromOffset(26, 26), 38)
		local nazev = Styl.text(karta, "Label", 76, 12, 110, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
		nazev.Text = T.vlastnosti[r.klic]
		local bonus = Styl.text(karta, "Bonus", 190, 12, 78, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Right)
		local cislo = Styl.text(karta, "Value", 76, 34, 192, 30, 22, nil, Enum.TextXAlignment.Left)
		local dilky: { Frame } = {}
		for d = 1, Pravidla.STUPNU do
			dilky[d] = Styl.ram(karta, "Stage" .. d, 12 + (d - 1) * 52, 78, 48, 12, Styl.DRAHA, 5)
		end
		local cenaRada = Styl.ram(karta, "Price", PRAVY_W - 124, 16, 112, 24)
		Styl.rada(cenaRada, 6)
		Styl.znak(cenaRada, "Krystal", 22, 1)
		local cenaText = Styl.volnyText(cenaRada, "Cost", 24, 19, nil, 2)
		local b = Styl.tlacitko(karta, "Train", PRAVY_W - 124, 48, 112, 40, Styl.VYLEPSENI, 19)
		prst(b.t, function()
			local tvor, s = najitTvora(vybrany), stav
			local cena = if tvor then Pravidla.cena(tvor.trenink, r.klic) else nil
			if not tvor or not s or not cena or (s.krystaly or 0) < cena or os.clock() - ceka < POTVRZENI then
				return
			end
			ceka = os.clock()
			Sit.zprava("Trenink"):FireServer(tvor.id, r.klic)
		end)
		radky[i] = { karta = karta, bonus = bonus, cislo = cislo, dilky = dilky, cena = cenaRada, cenaText = cenaText, b = b }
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
		local je = druh ~= nil
		prazdno.Visible = not je
		jeviste.Visible, rada.Visible, napoveda.Visible = je, je, je
		for _, r in radky do
			r.karta.Visible = je
		end
		if not tvor or not druh then
			return
		end
		Zivly.jeviste(jeviste, druh.elementy[1], Styl.ROH)
		scena.ukaz(druh.id, Druhy.faze(tvor.level), Druhy.BARVY_ELEMENTU[druh.elementy[1]])
		jmeno.Text = druh.jmeno
		local nejlevnejsi = math.huge
		for i, popis in RADKY do
			local r = radky[i]
			local ma = Pravidla.stupen(tvor.trenink, popis.klic)
			local cena = Pravidla.cena(tvor.trenink, popis.klic)
			for d, f in r.dilky do
				f.BackgroundColor3 = if d <= ma then Styl.ZELENA else Styl.DRAHA
			end
			r.bonus.Text = if ma > 0 then `+{math.floor((Pravidla.nasobek(tvor.trenink, popis.klic) - 1) * 100 + 0.5)}%` else ""
			local ted = hodnota(druh, tvor.level, tvor.trenink, popis.klic)
			if cena then
				local pak = hodnota(druh, tvor.level, vylepseny(tvor.trenink, popis.klic), popis.klic)
				r.cislo.Text = `{Styl.sCarkami(ted)} → {Styl.sCarkami(pak)}`
				r.cenaText.Text = tostring(cena)
				nejlevnejsi = math.min(nejlevnejsi, cena)
			else
				r.cislo.Text = Styl.sCarkami(ted)
			end
			r.cena.Visible = cena ~= nil
			r.b.napis.Text = if cena then T.trenovat else T.hotovo
			local jde = cena ~= nil and mam >= cena
			Styl.zapnout(r.b, jde, Styl.VYLEPSENI)
			r.cenaText.TextColor3 = if jde then Styl.TEXT else Styl.CHYBI
		end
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
				Styl.poskocit(f, 1.4)
			end
			Styl.poskocit(r.b.obsah, 0.8)
			Styl.vyletet(r.karta, 172, 44, T.stoupl(T.vlastnosti[vlastnost]), popis.barva:Lerp(Color3.new(1, 1, 1), 0.55))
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
		task.delay(0.05, kVybranemu) -- az bude mit seznam spocitanou velikost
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
