--!strict
-- Okno Farm (zadani autora 20. 12.: "kdyz kliknu na farm, ukaze se mi ta farma v pozadi podle levelu
-- a uvidim veci, co muzu farmovat; zasadit rovnou bez menu", 24. 12.: hezci okno a dalsi upgrady,
-- navrh docs/UI-farm.png). Jedno okno pro dlazdici Farm v Hud i pro klik na farmu ve svete
-- (Controllers/Sber): vlevo ziva farma i s vybavou, co na ni roste a dum, vpravo plodiny a vylepseni.
-- Tlacitko All farms zasadi (nebo sklidi) na vsech farmach naraz. O cenach, case i sklizni rozhoduje
-- server (zpravy Zasadit, Sklidit, Farma), okno jen predem ukaze, na co hrac ma.
-- Okno je samostatne (client/Okna). Modul nevyzaduje Hud ani Sber.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local DenNoc = require(script.Parent.DenNoc)
local Zvuky = require(script.Parent.Zvuky)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Scenka = require(script.Parent.Parent.Scenka)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local ZivaFarma = require(script.Parent.Parent.ZivaFarma)

local Vyloha = {}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local hex = Color3.fromHex
local DOSAH = 60 -- dal od farmy se okno otevrene klikem na ni samo zavre

type Farma = { uroven: number?, o: number, x: number, z: number, kropeni: number?, puda: number?, strasak: number? }
type Stav = {
	zahony: { Farma },
	farma: { { plodina: string, zbyva: number } },
	jidlo: number,
	tvorove: { any },
	startHotov: boolean?,
	nese: string?,
	lihen: any,
	lihen2: any,
	lihen3: any,
}
local stav: Stav? = nil
local stavPrijat = 0

local okno: Okna.Okno? = nil
local vybrana = 1 -- cislo farmy v okne
local zeSveta = false -- otevreno klikem na farmu: po zasazeni nebo odchodu se zavre
local vsechny = false -- sazi se na vsech prazdnych farmach
local cekam = 0 -- os.clock(), kdy hrac klepl na plodinu (server zasazeni jeste nepotvrdil)
local obnovit: (() -> ())? = nil

---------------------------------------------------------------------------------------------------
-- Zive jeviste: farma na sve urovni i s koupenou vybavou a s tim, co na ni prave roste. Pohyby jsou stejne
-- jako ve svete (client/ZivaFarma). Koupena vec prileti s poskokem, protoze se stavi jen to, co se zmenilo.
---------------------------------------------------------------------------------------------------

type Cast = { model: Model, klic: string, od: number, s: ZivaFarma.Skupina }
type Let = { model: Model, start: Vector3, bod: Vector3, ceka: number, od: number }
type Jeviste = {
	ukaz: (cislo: number, kde: Farma, plodina: Plodiny.Plodina?, faze: number, vzacna: string?, zbyva: number) -> (),
	krok: (t: number, dt: number) -> (),
	sklidit: () -> (), -- plody vyskoci a vyleti dolu k tlacitku
	vyska: (h: number) -> (),
	vycistit: () -> (),
}
local MISTO = CFrame.identity
local PRICHOD = 0.5 -- jak dlouho prileti nova vec

local function postavitJeviste(rodic: Frame, w: number, h: number): Jeviste
	local obloha = Styl.ram(rodic, "Sky", 0, 0, w, h, nil, 16)
	obloha.BackgroundTransparency = 0
	obloha.ClipsDescendants = true
	local mraky: { { f: Frame, sirka: number, rychlost: number, od: number } } = {}
	for i, m in { { 70, 9, 22 }, { 46, 14, 58 }, { 58, 6, 88 } } do
		local f = Styl.ram(obloha, "Cloud", 0, m[3], m[1], 16, Color3.new(1, 1, 1), 8)
		f.BackgroundTransparency = 0.25
		Styl.ram(f, "Puff", m[1] * 0.25, -9, m[1] * 0.42, 18, Color3.new(1, 1, 1), 9).BackgroundTransparency = 0.25
		mraky[i] = { f = f, sirka = m[1], rychlost = m[2], od = i * 97 }
	end
	local pohled, kamera = Scenka.pohled(obloha, 28)
	pohled.ZIndex = 2
	Styl.zaoblit(pohled, 16)
	Scenka.kvadr(pohled, "Grass", 0, -0.5, -20, 160, 1, 70, rgb(118, 196, 104))
	for i, k in { { -15, 5, 3 }, { -10, 4, 2 }, { 10, 5, 2.4 }, { 15, 4, 3.4 }, { 20, 6, 2.6 }, { -21, 6, 3.6 } } do
		Scenka.kvadr(pohled, "Bush", k[1], k[3] / 2, 13, k[2], k[3], 3, if i % 2 == 0 then rgb(88, 170, 86) else rgb(76, 152, 80))
	end
	Scenka.kvadr(pohled, "Bed", 0, Uroda.VRCH_ZAHONU / 2, 0, 7.8, Uroda.VRCH_ZAHONU, 7.8, rgb(92, 62, 42))
	local zivot = Instance.new("Model") -- slepice a koure
	zivot.Name = "Life"
	zivot.Parent = pohled

	local davka = ZivaFarma.davka()
	local cisloFarmy = 0
	local casti: { [string]: Cast } = {}
	local domek: ZivaFarma.Domek? = nil
	local rostliny: { ZivaFarma.Rostlina } = {}
	local rosteId, rosteFaze, rosteVzacna = "", 0, nil :: string?
	local fazeOd, dozraje, trva = 0, 0, 1
	local utrzeno = 0
	local lety: { Let } = {}
	local pomer = w / h
	local stred, dalka = Vector3.zero, 30
	local cilStred, cilDalka = Vector3.zero, 30
	local smer = Vector3.new(-0.3, 0.32, -1).Unit
	local minulaNoc = -1

	-- Postavi cast farmy, kdyz se zmenil jeji klic. Vraci true, kdyz je nova.
	local function cast(jmeno: string, klic: string, prileti: boolean, stavba: (Model) -> ()): boolean
		local stara = casti[jmeno]
		if stara and stara.klic == klic then
			return false
		end
		if stara then
			stara.model:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = jmeno
		stavba(m)
		m.Parent = pohled
		local dily: { BasePart } = {}
		local soucet = Vector3.zero
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(dily, d)
				soucet += d.Position
			end
		end
		-- Vec roste ze zeme pod svym stredem
		local zaklad = if #dily > 0 then CFrame.new(soucet.X / #dily, Uroda.VRCH_ZAHONU, soucet.Z / #dily) else MISTO
		casti[jmeno] = { model = m, klic = klic, od = if prileti then os.clock() else -10, s = ZivaFarma.skupina(dily, zaklad) }
		return true
	end

	-- Kamera ustoupi tak, aby se vesel cely domek i zahon
	local function zamerit(hned: boolean)
		local dum = casti.House
		local min, max = Vector3.new(-3.9, 0, -3.9), Vector3.new(3.9, 1, 3.9)
		if dum then
			for i, misto in dum.s.mista do
				local p, pul = (dum.s.zaklad * misto).Position, dum.s.velikosti[i] / 2
				min, max = min:Min(p - pul), max:Max(p + pul)
			end
		end
		local osy = CFrame.lookAt(Vector3.zero, -smer)
		local tangens = math.tan(math.rad(kamera.FieldOfView / 2))
		cilStred, cilDalka = (min + max) / 2, 0
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local roh = osy:VectorToObjectSpace((max - min) * Vector3.new(x, y, z) / 2)
					cilDalka = math.max(cilDalka, roh.Z + math.max(math.abs(roh.X) / pomer, math.abs(roh.Y)) / tangens)
				end
			end
		end
		cilDalka = math.max(cilDalka * 1.04, 18)
		if hned then
			stred, dalka = cilStred, cilDalka
		end
	end

	local function ukaz(cislo: number, kde: Farma, plodina: Plodiny.Plodina?, faze: number, vzacna: string?, zbyva: number)
		local stejna = cislo == cisloFarmy
		cisloFarmy = cislo
		local videna = if faze >= Uroda.ROSTE then vzacna else nil -- vzacna uroda se prozradi az s prvnim plodem
		local obri = videna == "obri"
		local uroven = Plodiny.urovenFarmy(kde)
		cast("Soil", tostring(Plodiny.stupen(kde, "puda")), false, function(m: Model)
			Uroda.radky(m, MISTO, Plodiny.stupen(kde, "puda"))
		end)
		local stary = domek
		if not casti.House or casti.House.klic ~= tostring(uroven) then
			if stary then
				ZivaFarma.zrusit(stary)
			end
			cast("House", tostring(uroven), stejna, function(m: Model)
				Uroda.domek(m, MISTO, uroven)
			end)
			local novy = ZivaFarma.domek(casti.House.model, MISTO, uroven)
			ZivaFarma.podrobne(novy, zivot)
			domek = novy
			zamerit(not stejna)
		end
		for _, vec in Plodiny.VYBAVA do
			local nova = cast("Gear_" .. vec.id, `{Plodiny.stupen(kde, vec.id)}:{obri}`, stejna, function(m: Model)
				Uroda.vybava(m, MISTO, kde, obri, vec.id)
			end)
			if nova and stejna and domek then
				ZivaFarma.radost(domek, os.clock(), 1.2)
			end
		end
		local id = if plodina then plodina.id else ""
		if cast("Crops", `{id}:{faze}:{videna or ""}`, false, function(m: Model)
			if plodina then
				Uroda.osadit(m, MISTO, plodina, faze, videna)
			end
		end) then
			rostliny = ZivaFarma.rostliny(casti.Crops.model, MISTO, videna)
			rosteId, rosteFaze, rosteVzacna = id, faze, videna
			fazeOd = if stejna then os.clock() else -10
			utrzeno = 0
		elseif not stejna then
			fazeOd = -10
			utrzeno = 0
		end
		dozraje = os.clock() + zbyva
		trva = if plodina then Plodiny.cas(plodina, kde) else 1
	end

	local function sklidit()
		local plodina = rosteId
		if plodina == "" or utrzeno > 0 then
			return
		end
		local ted = os.clock()
		utrzeno = ted
		if domek then
			ZivaFarma.radost(domek, ted, 1.6)
		end
		local mista = Uroda.mistaRostlin(rosteVzacna)
		for i = 1, 7 do
			local model = ZivaFarma.plod(plodina, false, rosteVzacna)
			model:ScaleTo(if rosteVzacna == "obri" then 0.9 else 0.65)
			model.Parent = pohled
			local kde = mista[(i - 1) % #mista + 1]
			local start = if i % 2 == 1 then Vector3.new(-0.7, 1.4, 1) else Vector3.new(kde.X, 1.6, kde.Z)
			table.insert(lety, { model = model, start = start, bod = Vector3.new((i - 4) * 1.05, 0.4, -4.2 - (i % 2) * 0.8), ceka = 0.42 + i * 0.05, od = ted })
		end
	end

	local function krokLetu(t: number)
		for i = #lety, 1, -1 do
			local l = lety[i]
			local u = t - l.od
			local v = (u - l.ceka) / 0.35
			if v >= 1 then
				l.model:Destroy()
				table.remove(lety, i)
				continue
			end
			local kde: Vector3
			if v < 0 then
				local a = math.min(u / 0.36, 1)
				kde = l.start:Lerp(l.bod, a) + Vector3.new(0, if a < 1 then math.sin(a * math.pi) * 3.4 else math.abs(math.sin((u - 0.36) * 9)) * 0.5, 0)
			else
				-- Dolu ke kamere, kde je tlacitko a pocet jidla
				kde = l.bod:Lerp((kamera.CFrame * CFrame.new(0, -dalka * 0.17, -dalka * 0.5)).Position, v * v)
			end
			l.model:PivotTo(CFrame.new(kde) * CFrame.Angles(0, u * 5 + i, 0))
		end
	end

	local function krok(t: number, dt: number)
		local noc = DenNoc.noc()
		if math.abs(noc - minulaNoc) > 0.03 then
			minulaNoc = noc
			Scenka.prechod(obloha, hex("6FC3F7"):Lerp(hex("1B2A5C"), noc), hex("DDF3FF"):Lerp(hex("6A5C9E"), noc))
			pohled.Ambient = rgb(178, 185, 204):Lerp(rgb(104, 112, 160), noc)
			pohled.LightColor = rgb(255, 246, 220):Lerp(rgb(150, 160, 215), noc)
		end
		for _, m in mraky do
			m.f.Position = UDim2.fromOffset((m.od + t * m.rychlost) % (w + m.sirka) - m.sirka, m.f.Position.Y.Offset)
		end
		local plynule = math.min(1, dt * 5)
		stred, dalka = stred:Lerp(cilStred, plynule), dalka + (cilDalka - dalka) * plynule
		kamera.CFrame = CFrame.lookAt(stred + CFrame.Angles(0, math.sin(t * 0.5) * 0.16, 0) * smer * dalka, stred)

		local prichazi = false
		for jmeno, c in casti do
			if c.od > 0 then
				local u = (t - c.od) / PRICHOD
				if u >= 1 then
					c.od = -10
					ZivaFarma.nastavit(c.s, c.s.zaklad, 1, davka)
				else
					ZivaFarma.nastavit(c.s, c.s.zaklad, ZivaFarma.pruzne(u), davka)
					prichazi = prichazi or jmeno == "House"
				end
			end
		end
		local mera = 1
		if rosteId ~= "" then
			mera = Uroda.mera(rosteId, rosteFaze, 1 - (dozraje - t) / trva, rosteVzacna)
			local u = (t - fazeOd) / 0.45
			if u < 1 then
				mera *= 0.6 + 0.4 * ZivaFarma.pruzne(u)
			end
			if utrzeno > 0 then
				if t - utrzeno > 2.5 then
					utrzeno = 0 -- server sklizen nepotvrdil
				else
					mera *= math.clamp(1 - (t - utrzeno) / 0.16, 0.02, 1)
				end
			end
			ZivaFarma.krokRostlin(rostliny, t, mera, rosteFaze >= Uroda.ZRALA and utrzeno == 0, davka)
		end
		if domek then
			local vrch = if rosteVzacna == "obri" and utrzeno == 0
				then Uroda.VRCH_ZAHONU + Uroda.HREBEN + Uroda.vyska(rosteId, rosteFaze, rosteVzacna) * mera
				else nil
			ZivaFarma.krokDomku(domek, t, dt, noc, not prichazi, vrch, davka)
		end
		krokLetu(t)
		ZivaFarma.provest(davka, false)
	end

	return {
		ukaz = ukaz,
		krok = krok,
		sklidit = sklidit,
		vyska = function(nova: number)
			if obloha.Size.Y.Offset ~= nova then
				obloha.Size = UDim2.fromOffset(w, nova)
				pomer = w / nova
				zamerit(true)
			end
		end,
		vycistit = function()
			for _, l in lety do
				l.model:Destroy()
			end
			table.clear(lety)
			cisloFarmy = 0 -- po otevreni nic neprilita
		end,
	}
end

-- Jiskry z hvezdicek pres jeviste po nakupu
local function jiskry(rodic: GuiObject, x: number, y: number)
	for i = 1, 8 do
		local f = Obrazky.ikona(rodic, "Passy", UDim2.fromOffset(x, y), 20)
		f.ZIndex = 6
		local uhel = i / 8 * 2 * math.pi
		TweenService:Create(f, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(x + math.cos(uhel) * 92, y + math.sin(uhel) * 66),
			Size = UDim2.fromOffset(5, 5),
		}):Play()
		task.delay(0.6, function()
			f:Destroy()
		end)
	end
end

---------------------------------------------------------------------------------------------------
-- Okno (navrh z Figmy 24. 12.: docs/UI-farm.png). Rozmery jsou v bodech navrhu 760 x 400.
---------------------------------------------------------------------------------------------------

local function casem(sekund: number): string
	local s = math.max(0, math.ceil(sekund))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function zlato(): number
	local z = hrac:GetAttribute("Zlato")
	return if typeof(z) == "number" then z else 0
end

-- Hrac bez mazlicka a bez vejce si musi nechat zlato na prvni vejce (stejne pravidlo ma server)
local function rezerva(s: Stav, cena: number): boolean
	local maVejce = s.startHotov == false or (s.nese ~= nil and s.nese ~= "")
	for _, vejce in { s.lihen, s.lihen2, s.lihen3 } :: { any } do
		if vejce and vejce.druh and vejce.druh ~= "" then
			maVejce = true
		end
	end
	return #s.tvorove == 0 and not maVejce and zlato() - cena < Druhy.MIN_CENA
end

local function nasobekJidla(): number
	return if hrac:GetAttribute("Pass_DVOJITE_JIDLO") == true then 2 else 1
end

function Vyloha.jeOtevrena(): boolean
	return okno ~= nil and okno.jeOtevrene()
end

function Vyloha.zavrit()
	if okno then
		okno.zavrit()
	end
end

-- Kde farma stoji (stred zahonu), kvuli zavreni pri odchodu
local function mistoFarmy(cislo: number): Vector3?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local farma = obsah and obsah:FindFirstChild("Farma")
	local zahon = farma and farma:FindFirstChild("Zahon_" .. cislo)
	return if zahon and zahon:IsA("BasePart") then zahon.Position else nil
end

type KartaPlodiny = { misto: Frame, kamera: Camera?, pohled: ViewportFrame?, model: Model?, klic: string, jde: boolean, b: TextButton, obtah: UIStroke, stin: Frame, udaje: Frame, zamek: Frame, jidlo: TextLabel, cas: TextLabel, cena: TextLabel }
type KartaVybavy = { ram: Frame, dilky: { Frame }, ucinek: TextLabel, dalsi: TextLabel, koupit: Styl.Tlacitko, znak: Frame }

local function postavit()
	local o = Okna.nove("Farma", "FarmWindow", "Farma", Texty.FARMA, hex("C8963A"), 146)
	okno = o
	local prst = o.prst
	local panel = o.panel

	local hlaskaDo = 0
	local jidloPred: number? = nil -- jidlo pred sklizni, ktera se ceka od serveru
	local minule: { cislo: number, stupne: { [string]: number } }? = nil

	-- Hlavicka: zlato, hromadna akce a ctyri farmy
	local penize = Styl.cip(panel, "Gold", 172, 7, 108, 32, Styl.VNITREK, "Zlato", 17)
	local hromadne = Styl.tlacitko(panel, "AllFarms", 292, 10, 144, 40, Styl.KARTA, 16)
	local zalozky: { { b: Styl.Tlacitko, zamek: Frame, tecka: Frame } } = {}
	for i = 1, Plodiny.POCET_POLI do
		local b = Styl.tlacitko(panel, "Farm" .. i, 448 + (i - 1) * 62, 10, 50, 40, Styl.KARTA, 20)
		b.napis.Text = tostring(i)
		local zamek = Obrazky.ikona(b.t, "Zamek", UDim2.fromOffset(25, 18), 24)
		local tecka = Styl.ram(b.t, "Ready", 40, -6, 16, 16, Styl.ZELENA, 8)
		tecka.ZIndex = 5
		Styl.obtah(tecka, Styl.INK, 2.5)
		zalozky[i] = { b = b, zamek = zamek, tecka = tecka }
	end

	-- Vlevo farma, co na ni roste, a dum
	local levy = Styl.ram(panel, "Stage", 14, 44, 264, 342, Styl.VNITREK, 16)
	local jeviste = postavitJeviste(levy, 264, 200)
	local kryt = Styl.ram(levy, "Cover", 0, 184, 264, 40, Styl.VNITREK)
	-- Znacka vzacne urody a otazka slepice nad prazdnou farmou
	local znacka = Styl.ram(levy, "Rare", 10, 10, 128, 30, Styl.ZLATA, 10)
	znacka.ZIndex = 3
	Styl.obtah(znacka, Styl.INK, 2.5)
	local znackaText = Styl.text(znacka, "Text", 4, 3, 120, 24, 17, Styl.INK)
	znacka.Visible = false
	local otazka = Styl.ram(levy, "Ask", 37, 144, 190, 32, Styl.KREM, 12)
	otazka.ZIndex = 3
	Styl.obtah(otazka, Styl.INK, 2.5)
	Styl.text(otazka, "Text", 4, 4, 182, 24, 17, Styl.INK).Text = Texty.FARMA_CO_SAZET
	otazka.Visible = false
	local dole = Styl.ram(levy, "House", 0, 184, 264, 158)
	local roste = Styl.ram(dole, "Growing", 10, 10, 244, 46, Styl.KARTA, 11)
	local rosteZnak = Obrazky.misto(roste, UDim2.fromOffset(24, 23), 34)
	local rosteJmeno = Styl.text(roste, "Crop", 48, 4, 120, 22, 17, nil, Enum.TextXAlignment.Left)
	local rosteCas = Styl.text(roste, "Time", 168, 4, 66, 22, 17, Styl.ZLATA, Enum.TextXAlignment.Right)
	local draha = Styl.ram(roste, "Bar", 48, 30, 186, 9, Styl.INK, 5)
	local vypln = Styl.ram(draha, "Fill", 0, 0, 0, 9, Styl.ZELENA, 5)
	local sklidit = Styl.tlacitko(dole, "Harvest", 10, 10, 244, 46, Styl.ZELENA, 19, "bobule", 28)
	local dumText = Styl.text(dole, "Label", 14, 62, 56, 22, 17, nil, Enum.TextXAlignment.Left)
	dumText.Text = Texty.FARMA_DUM
	local hvezdy: { Frame } = {}
	for i = 1, Plodiny.NEJVIC_UROVEN do
		hvezdy[i] = Obrazky.misto(dole, UDim2.fromOffset(84 + (i - 1) * 25, 73), 21)
	end
	local dalsi = Styl.text(dole, "Next", 14, 86, 236, 19, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local dum = Styl.tlacitko(dole, "UpgradeHouse", 10, 109, 244, 42, Styl.ZLATA, 17)
	local dumZnak = Styl.znak(dum.obsah, "Zlato", 24, 3)
	local dumCena = Styl.volnyText(dum.obsah, "Price", 38, 18, Styl.INK, 4)

	-- Vpravo plodiny a vylepseni
	local pravy = Styl.ram(panel, "Right", 0, 0, 760, 400)
	Styl.text(pravy, "Plant", 292, 55, 90, 26, 19, nil, Enum.TextXAlignment.Left).Text = Texty.FARMA_PLODINY
	local hlaska = Styl.text(pravy, "Hint", 384, 57, 360, 22, 16, Styl.CHYBI, Enum.TextXAlignment.Right)
	Styl.text(pravy, "Upgrades", 292, 218, 300, 24, 19, nil, Enum.TextXAlignment.Left).Text = Texty.FARMA_VYBAVA
	local function rekni(popis: string)
		hlaska.Text = popis
		hlaskaDo = os.clock() + 2.2
	end

	-- Kolik farem vezme plodinu naraz: prazdne farmy, ktere ji umi
	local function prazdnych(s: Stav, plodina: Plodiny.Plodina?): number
		local n = 0
		for i, kde in s.zahony do
			local pole = s.farma[i]
			if i <= Plodiny.POCET_POLI and pole and pole.plodina == "" and (not plodina or Plodiny.odemcena(plodina, Plodiny.urovenFarmy(kde))) then
				n += 1
			end
		end
		return n
	end
	local function zralych(s: Stav): number
		local n = 0
		for i = 1, #s.zahony do
			local pole = s.farma[i]
			if pole and pole.plodina ~= "" and pole.zbyva <= os.clock() - stavPrijat then
				n += 1
			end
		end
		return n
	end

	local plodiny: { [string]: KartaPlodiny } = {}
	for i, plodina in Plodiny.SEZNAM do
		local b = Instance.new("TextButton")
		b.Name = plodina.id
		b.Position = UDim2.fromOffset(292 + (i - 1) * 92, 84)
		b.Size = UDim2.fromOffset(84, 130)
		b.BackgroundColor3 = Styl.KARTA
		b.BorderSizePixel = 0
		b.Text = ""
		b.AutoButtonColor = false
		b.Parent = pravy
		Styl.nastred(b)
		Styl.zaoblit(b, 13)
		Styl.okraj(b, 130, 5)
		local obtah = Styl.obtah(b, Styl.INK, 2.5)
		local misto = Styl.ram(b, "Fruit", 6, 2, 72, 48)
		Styl.text(b, "Name", 3, 49, 78, 20, 16).Text = plodina.jmeno
		local udaje = Styl.ram(b, "Numbers", 0, 0, 84, 130)
		local function radek(y: number, klic: string, barva: Color3): TextLabel
			local r = Styl.ram(udaje, "Row", 0, y, 84, 18)
			Styl.rada(r, 4)
			Styl.znak(r, klic, 16, 1)
			return Styl.volnyText(r, "Value", 18, 15, barva, 2)
		end
		local jidlo = radek(69, "bobule", Styl.KREM)
		local cas = radek(87, "Cas", Styl.TLUMENA)
		local cena = radek(105, "Zlato", Styl.ZLATA)
		local stin = Styl.ram(b, "Shade", 0, 0, 84, 130, Styl.PANEL, 13)
		stin.BackgroundTransparency = 0.45
		stin.ZIndex = 4
		local zamek = Styl.ram(b, "Lock", 0, 70, 84, 54)
		zamek.ZIndex = 5
		Obrazky.ikona(zamek, "Zamek", UDim2.fromOffset(42, 14), 26)
		Styl.text(zamek, "Needs", 2, 30, 80, 20, 15, Styl.TLUMENA).Text = Texty.farmaPotrebaDum(plodina.uroven)
		plodiny[plodina.id] = { misto = misto, kamera = nil, pohled = nil, model = nil, klic = "", jde = false, b = b, obtah = obtah, stin = stin, udaje = udaje, zamek = zamek, jidlo = jidlo, cas = cas, cena = cena }
		prst(b, function()
			local s = stav
			local kde = if s then s.zahony[vybrana] else nil
			local pole = if s then s.farma[vybrana] else nil
			if not s or not kde or not pole then
				return
			end
			if vsechny then
				if prazdnych(s, plodina) == 0 then
					rekni(if prazdnych(s, nil) == 0 then Texty.FARMA_ROSTE else Texty.farmaPotrebuje(plodina.uroven))
					return
				end
			elseif not Plodiny.odemcena(plodina, Plodiny.urovenFarmy(kde)) then
				rekni(Texty.farmaPotrebuje(plodina.uroven))
				return
			elseif pole.plodina ~= "" then
				rekni(Texty.FARMA_ROSTE)
				return
			end
			if zlato() < plodina.cena then
				rekni(Texty.FARMA_MALO_ZLATA)
			elseif rezerva(s, plodina.cena) then
				rekni(Texty.REZERVA)
			else
				cekam = os.clock()
				Sit.zprava("Zasadit"):FireServer(if vsechny then "vse" else vybrana, plodina.id)
			end
		end)
	end

	local function koupit(co: string, cena: number?)
		local s = stav
		if not s or not cena then
			return
		end
		if zlato() < cena then
			rekni(Texty.FARMA_MALO_ZLATA)
		elseif rezerva(s, cena) then
			rekni(Texty.REZERVA)
		else
			Sit.zprava("Farma"):FireServer(vybrana, co)
		end
	end

	local BARVY = { kropeni = Styl.MODRA, puda = hex("8A5A34"), strasak = hex("C8963A") } :: { [string]: Color3 }
	local ZNAKY = { kropeni = "Kropeni", puda = "Puda", strasak = "Strasak" } :: { [string]: string }
	local vybava: { [string]: KartaVybavy } = {}
	for i, vec in Plodiny.VYBAVA do
		local ram = Styl.ram(pravy, vec.id, 292 + math.floor((i - 1) * 153.5), 246, 145, 138, Styl.KARTA, 13)
		Styl.nastred(ram)
		Styl.okraj(ram, 138, 5)
		Styl.obtah(ram, Styl.INK, 2.5)
		local dlazdice = Styl.ram(ram, "Tile", 8, 8, 44, 44, BARVY[vec.id], 11)
		Styl.okraj(dlazdice, 44, 4)
		Styl.obtah(dlazdice, Styl.INK, 2)
		Obrazky.ikona(dlazdice, ZNAKY[vec.id], UDim2.fromOffset(22, 21), 34)
		Styl.text(ram, "Name", 58, 8, 83, 20, 16, nil, Enum.TextXAlignment.Left).Text = Texty.VYBAVA[vec.id]
		local dilky = {}
		for d = 1, 3 do
			dilky[d] = Styl.ram(ram, "Pip" .. d, 58 + (d - 1) * 26, 35, 21, 9, Styl.INK, 4)
		end
		local ucinek = Styl.text(ram, "Effect", 4, 56, 137, 19, 15)
		local dalsiUcinek = Styl.text(ram, "Next", 4, 75, 137, 18, 15, Styl.TLUMENA)
		local b = Styl.tlacitko(ram, "Buy", 8, 95, 129, 35, Styl.ZELENA, 17, "Zlato", 22)
		vybava[vec.id] = { ram = ram, dilky = dilky, ucinek = ucinek, dalsi = dalsiUcinek, koupit = b, znak = b.znak :: Frame }
		prst(b.t, function()
			local s = stav
			local kde = if s then s.zahony[vybrana] else nil
			if kde then
				koupit(vec.id, Plodiny.cenaVybavy(kde, vec.id))
			end
		end, -1)
	end

	-- Farma, ktera jeste nestoji
	local nestoji = Styl.ram(panel, "NotBuilt", 292, 84, 452, 300, Styl.VNITREK, 16)
	Obrazky.ikona(nestoji, "Farma", UDim2.fromOffset(226, 78), 84)
	local nestojiText = Styl.text(nestoji, "Text", 40, 130, 372, 56, 19)
	nestojiText.TextWrapped = true
	nestojiText.Text = Texty.FARMA_NESTOJI
	local postavitB = Styl.tlacitko(nestoji, "Build", 116, 206, 220, 52, Styl.ZLATA, 20)
	postavitB.napis.Text = Texty.FARMA_POSTAVIT
	postavitB.napis.TextColor3 = Styl.INK
	Styl.znak(postavitB.obsah, "Zlato", 28, 3)
	local postavitCena = Styl.volnyText(postavitB.obsah, "Price", 48, 20, Styl.INK, 4)

	-- Skutecny plod na karte plodiny. Sedy, dokud ho dum neumi.
	local function ukazPlod(k: KartaPlodiny, id: string, zamceny: boolean)
		local klic = `{id}:{zamceny}`
		if k.klic == klic then
			return
		end
		k.klic = klic
		local pohled = k.pohled
		if not pohled then
			local novy, kamera = Scenka.pohled(k.misto, 24)
			kamera.CFrame = CFrame.lookAt(Vector3.new(0, 1.15, 0) + Vector3.new(-0.3, 0.42, -1).Unit * 7.4, Vector3.new(0, 1.15, 0))
			k.pohled, k.kamera = novy, kamera
			pohled = novy
		end
		if k.model then
			k.model:Destroy()
		end
		local model = ZivaFarma.plod(id, zamceny)
		model.Parent = pohled
		k.model = model
	end

	-- Co na vybrane farme roste, je-li to vzacne a uz videt
	local function videnaVzacna(s: Stav): string?
		local kde, pole = s.zahony[vybrana], s.farma[vybrana]
		local plodina = if pole then Plodiny.najit(pole.plodina) else nil
		if not kde or not pole or not plodina then
			return nil
		end
		local _, vzacna = Plodiny.rozlozit(pole.plodina)
		return if Uroda.faze(Plodiny.cas(plodina, kde), pole.zbyva - (os.clock() - stavPrijat), 0) >= Uroda.ROSTE then vzacna else nil
	end

	local function sklizeno(s: Stav)
		jidloPred = s.jidlo
		local pole = s.farma[vybrana]
		if not pole or pole.plodina == "" or pole.zbyva > os.clock() - stavPrijat then
			return
		end
		jeviste.sklidit()
		local vzacna = videnaVzacna(s)
		if vzacna then
			Zvuky.hrat("vzacnaSklizen")
			Styl.vyletet(levy, 132, 128, Texty.vzacnaSklizen(vzacna, Plodiny.VZACNE[vzacna].NASOBEK), Styl.ZLATA)
		end
	end

	local prekreslit: () -> ()
	prst(postavitB.t, function()
		o.zavrit()
		Stavba.otevritStavbu("zahon")
	end)
	prst(sklidit.t, function()
		local s = stav
		if s then
			sklizeno(s)
			Sit.zprava("Sklidit"):FireServer(vybrana)
		end
	end)
	prst(dum.t, function()
		local s = stav
		local kde = if s then s.zahony[vybrana] else nil
		if kde then
			koupit("domek", Plodiny.cenaVylepseni(Plodiny.urovenFarmy(kde)))
		end
	end, 1)
	prst(hromadne.t, function()
		local s = stav
		if not s then
			return
		end
		if zralych(s) >= 2 then
			sklizeno(s)
			Sit.zprava("Sklidit"):FireServer("vse")
		else
			vsechny = not vsechny
			prekreslit()
		end
	end, -1)
	for i, z in zalozky do
		prst(z.b.t, function()
			vybrana = i
			zeSveta = false -- hrac prochazi farmy, odchod od te puvodni uz okno nezavre
			minule = nil
			prekreslit()
		end, -1)
	end

	local function kreslitVybavu(s: Stav, kde: Farma, uroven: number)
		local stupne: { [string]: number } = { domek = uroven }
		local predtim = minule
		local stejna = predtim ~= nil and predtim.cislo == vybrana
		for _, vec in Plodiny.VYBAVA do
			local k = vybava[vec.id]
			local stupen = Plodiny.stupen(kde, vec.id)
			stupne[vec.id] = stupen
			for d, dilek in k.dilky do
				dilek.BackgroundColor3 = if d <= stupen then Styl.ZLATA else Styl.INK
			end
			if stejna and predtim and stupen > predtim.stupne[vec.id] then
				Styl.poskocit(k.ram, 1.1)
				jiskry(levy, 132, 110)
			end
			k.ucinek.Text = Texty.ucinekVybavy(vec.id, Plodiny.ucinek(vec.id, stupen))
			local cena = Plodiny.cenaVybavy(kde, vec.id)
			local potreba = Plodiny.urovenProVybavu(kde, vec.id)
			k.dalsi.Text = if cena then Texty.dalsiUcinek(vec.id, Plodiny.ucinek(vec.id, stupen + 1)) else ""
			k.znak.Visible = cena ~= nil and uroven >= potreba
			if not cena then
				k.koupit.napis.Text = Texty.FARMA_MAX
				Styl.zapnout(k.koupit, false, Styl.ZELENA)
			elseif uroven < potreba then
				k.koupit.napis.Text = Texty.farmaPotrebuje(potreba)
				Styl.zapnout(k.koupit, false, Styl.ZELENA)
			else
				-- Na co zlato nestaci, je sede, ale klepnuti rekne proc
				k.koupit.napis.Text = Styl.sCarkami(cena)
				k.koupit.t.Active = true
				k.koupit.t.BackgroundColor3 = if zlato() >= cena and not rezerva(s, cena) then Styl.ZELENA else Styl.VYPNUTA
			end
		end
		if stejna and predtim and uroven > predtim.stupne.domek then
			Styl.poskocit(hvezdy[uroven], 1.8)
			jiskry(levy, 132, 90)
		end
		minule = { cislo = vybrana, stupne = stupne }
	end

	function prekreslit()
		local s = stav
		if not s then
			return
		end
		local stoji = math.min(#s.zahony, Plodiny.POCET_POLI)
		local ubehlo = os.clock() - stavPrijat
		penize.Text = Styl.sCarkami(zlato())
		for i, z in zalozky do
			local pole = s.farma[i]
			local ma = i <= stoji
			z.b.t.BackgroundColor3 = if i == vybrana then Styl.ZLATA else Styl.KARTA
			z.b.napis.TextColor3 = if i == vybrana then Styl.INK else Styl.KREM
			z.b.napis.Visible = ma
			z.zamek.Visible = not ma
			z.tecka.Visible = ma and pole ~= nil and pole.plodina ~= "" and pole.zbyva <= ubehlo
		end
		local zrale = zralych(s)
		local volnych = prazdnych(s, nil)
		hromadne.t.Visible = stoji >= 2
		if stoji < 2 then
			vsechny = false
		end
		if zrale >= 2 then
			hromadne.napis.Text = Texty.farmaSkliditVsechny(zrale)
			hromadne.t.BackgroundColor3 = Styl.ZELENA
			hromadne.napis.TextColor3 = Styl.KREM
		else
			hromadne.napis.Text = Texty.farmaVsechny(volnych)
			hromadne.t.BackgroundColor3 = if vsechny then Styl.ZLATA else Styl.KARTA
			hromadne.napis.TextColor3 = if vsechny then Styl.INK else Styl.KREM
		end
		if os.clock() > hlaskaDo then
			hlaska.Text = ""
		end

		local kde, pole = s.zahony[vybrana], s.farma[vybrana]
		pravy.Visible = kde ~= nil
		dole.Visible = kde ~= nil
		nestoji.Visible = kde == nil
		kryt.Visible = kde ~= nil
		jeviste.vyska(if kde then 200 else 342)
		if not kde or not pole then
			local cena = Config.BUDOVY.ZAHONY[#s.zahony + 1] or 0
			postavitCena.Text = if cena == 0 then Texty.FARMA_ZDARMA else Styl.sCarkami(cena)
			nestojiText.Text = if #s.zahony == 0 then Texty.FARMA_PRVNI else Texty.FARMA_NESTOJI
			postavitB.t.BackgroundColor3 = if zlato() >= cena then Styl.ZLATA else Styl.VYPNUTA
			postavitB.t.Active = zlato() >= cena
			znacka.Visible, otazka.Visible = false, false
			jeviste.ukaz(vybrana, { o = 1, x = 0, z = 0, uroven = 1 }, nil, 0, nil, 0) -- nahled nove farmy
			return
		end

		local uroven = Plodiny.urovenFarmy(kde)
		local roste_ = Plodiny.najit(pole.plodina)
		local zbyva = pole.zbyva - ubehlo
		local zrala = roste_ ~= nil and zbyva <= 0
		local _, vzacna = Plodiny.rozlozit(pole.plodina)
		jeviste.ukaz(vybrana, kde, roste_, if roste_ then Uroda.faze(Plodiny.cas(roste_, kde), zbyva, 0) else 0, vzacna, zbyva)
		local videna = videnaVzacna(s)
		if videna then
			znackaText.Text = Texty.vzacnaZnacka(videna, Plodiny.VZACNE[videna].NASOBEK)
			if not znacka.Visible then
				Styl.poskocit(znacka, 0.4)
			end
		end
		znacka.Visible = videna ~= nil
		otazka.Visible = roste_ == nil
		sklidit.t.Visible = zrala
		roste.Visible = not zrala
		if roste_ and zrala then
			Obrazky.nastav(sklidit.znak :: Frame, roste_.id)
			sklidit.napis.Text = Texty.farmaSklidit(Styl.sCarkami(Plodiny.sklizen(roste_, kde, vzacna) * nasobekJidla()))
		else
			Obrazky.nastav(rosteZnak, if roste_ then roste_.id else "Farma")
			rosteJmeno.Text = if roste_ then roste_.jmeno else Texty.FARMA_VYBER
			rosteCas.Text = if roste_ then casem(zbyva) else ""
			vypln.Size = UDim2.fromOffset(if roste_ then 186 * math.clamp(1 - zbyva / Plodiny.cas(roste_, kde), 0, 1) else 0, 9)
		end

		for i, h in hvezdy do
			Obrazky.nastav(h, if i <= uroven then "Passy" else "HvezdaNe")
		end
		local odemkne = Plodiny.odemyka(uroven + 1)
		dalsi.Text = if odemkne then Texty.farmaDalsi(odemkne.jmeno) else Texty.FARMA_VSE_ODEMCENO
		local cenaDomu = Plodiny.cenaVylepseni(uroven)
		dumZnak.Visible = cenaDomu ~= nil
		dumCena.Visible = cenaDomu ~= nil
		dum.t.Active = cenaDomu ~= nil
		dum.napis.Text = if cenaDomu then Texty.FARMA_VYLEPSIT_DUM else Texty.FARMA_DUM_MAX
		local naDum = cenaDomu ~= nil and zlato() >= cenaDomu and not rezerva(s, cenaDomu)
		dum.t.BackgroundColor3 = if naDum then Styl.ZLATA else Styl.VYPNUTA
		dum.napis.TextColor3 = if naDum then Styl.INK else Styl.KREM
		dumCena.TextColor3 = dum.napis.TextColor3
		dumCena.Text = if cenaDomu then Styl.sCarkami(cenaDomu) else ""

		for _, p in Plodiny.SEZNAM do
			local k = plodiny[p.id]
			local odemcena = Plodiny.odemcena(p, uroven)
			local farem = if vsechny then math.max(1, prazdnych(s, p)) else 1
			local tahle = not vsechny and roste_ ~= nil and roste_.id == p.id
			local jde = if vsechny then prazdnych(s, p) > 0 else odemcena and roste_ == nil
			k.jde = jde
			ukazPlod(k, p.id, not odemcena)
			k.udaje.Visible = odemcena
			k.zamek.Visible = not odemcena
			k.stin.Visible = not jde and not tahle
			k.b.BackgroundColor3 = if tahle then Styl.VYBRANA else Styl.KARTA
			k.obtah.Color = if tahle then Styl.ZLATA else Styl.INK
			k.obtah.Thickness = if tahle then 4 else 2.5
			k.jidlo.Text = Styl.sCarkami(Plodiny.sklizen(p, kde) * nasobekJidla())
			k.cas.Text = casem(Plodiny.cas(p, kde))
			k.cena.Text = if farem > 1 then `{Styl.sCarkami(p.cena)} x{farem}` else Styl.sCarkami(p.cena)
			k.cena.TextColor3 = if zlato() >= p.cena then Styl.ZLATA else Styl.CHYBI
		end
		kreslitVybavu(s, kde, uroven)
	end

	obnovit = function()
		local s = stav
		if not s then
			return
		end
		-- Sklizen dorazila: kolik jidla opravdu pribylo (i dvojita od strasaka)
		local pred = jidloPred
		if pred and s.jidlo > pred then
			jidloPred = nil
			Styl.vyletet(levy, 132, 178, Texty.farmaZisk(Styl.sCarkami(s.jidlo - pred)), Styl.ZLATA)
		end
		prekreslit()
	end

	local toceni: RBXScriptConnection? = nil
	o.poZmene(function(otevrene: boolean)
		if toceni then
			toceni:Disconnect()
			toceni = nil
		end
		cekam, jidloPred, minule, hlaskaDo = 0, nil, nil, 0
		jeviste.vycistit()
		if not otevrene then
			zeSveta, vsechny = false, false
			return
		end
		-- Z dlazdice: kdyz vybrana farma neni zrala a jina ano, ukaze se rovnou ta
		local s = stav
		if s and not zeSveta then
			local prvni: number? = nil
			for i = 1, math.min(#s.zahony, Plodiny.POCET_POLI) do
				local pole = s.farma[i]
				if pole and pole.plodina ~= "" and pole.zbyva <= os.clock() - stavPrijat and (not prvni or i == vybrana) then
					prvni = i
				end
			end
			vybrana = prvni or math.clamp(vybrana, 1, math.max(1, #s.zahony))
		end
		prekreslit()
		local n = 0
		for _, p in Plodiny.SEZNAM do
			Styl.poskocit(plodiny[p.id].b, 0.7, n * 0.02)
			n += 1
		end
		for _, vec in Plodiny.VYBAVA do
			Styl.poskocit(vybava[vec.id].ram, 0.7, n * 0.02)
			n += 1
		end
		toceni = RunService.RenderStepped:Connect(function(dt: number)
			local t = os.clock()
			jeviste.krok(t, math.min(dt, 0.1))
			otazka.Position = UDim2.fromOffset(37, 144 + math.round(3 * math.sin(t * 3)))
			-- Plody, ktere jde prave zasadit, se toci a jeden po druhem poskoci
			for i, p in Plodiny.SEZNAM do
				local k = plodiny[p.id]
				if k.model and k.jde then
					local c = (t - i * 0.22) % 2.6
					k.model:PivotTo(CFrame.new(0, if c < 0.4 then 0.4 * math.sin(c / 0.4 * math.pi) else 0, 0) * CFrame.Angles(0, t * 0.9 + i, 0))
				end
			end
		end)
	end)
end

-- Otevre okno na farme s poradim `cislo` (klik na vlastni farmu ve svete, Controllers/Sber)
function Vyloha.otevrit(cislo: number)
	local s = stav
	if Stavba.poklada() then
		return -- hrac prave tahne stavbu
	end
	if not s or not s.zahony[cislo] or not s.farma[cislo] or Okna.jeOtevrene() then
		return
	end
	vybrana = cislo
	zeSveta = true
	Okna.otevrit("Farma")
end

function Vyloha.start()
	-- Nejdriv poslouchat, pak stavet: prvni stav nesmi utect
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		stavPrijat = os.clock()
		if not Vyloha.jeOtevrena() then
			return
		end
		local pole = novy.farma[vybrana]
		if zeSveta and cekam > 0 and pole and pole.plodina ~= "" then
			Vyloha.zavrit() -- hrac prisel zasadit k farme a server zasazeni potvrdil
		elseif obnovit then
			obnovit()
		end
	end)
	postavit()
	local odMinule = 0
	RunService.Heartbeat:Connect(function(dt: number)
		if not Vyloha.jeOtevrena() then
			return
		end
		odMinule += dt
		if odMinule < 0.2 then
			return
		end
		odMinule = 0
		-- Okno otevrene klikem na farmu se zavre, kdyz od ni hrac odejde
		local postava = hrac.Character
		local misto = if zeSveta then mistoFarmy(vybrana) else nil
		if misto and postava and (postava:GetPivot().Position - misto).Magnitude > DOSAH then
			Vyloha.zavrit()
		elseif obnovit then
			obnovit()
		end
	end)
end

return Vyloha
