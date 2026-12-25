--!strict
-- Okno Farm (zadani autora 20. 12.: "kdyz kliknu na farm, ukaze se mi ta farma v pozadi podle levelu
-- a uvidim veci, co muzu farmovat; zasadit rovnou bez menu", 24. 12.: dalsi upgrady, 25. 12.: cisty styl).
-- Jedno okno pro dlazdici Farm v Hud i pro klik na farmu ve svete (Controllers/Sber): vlevo seznam plodin
-- nebo vylepseni, vpravo ziva farma i s vybavou a pod ni jedno velke tlacitko (Plant, Harvest, Upgrade).
-- Plodina je vybrana predem, takze zasadit jde jednim klepnutim.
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
local Ploty = require(ReplicatedStorage.Shared.Ploty)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local DenNoc = require(script.Parent.DenNoc)
local Zvuky = require(script.Parent.Zvuky)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Scenka = require(script.Parent.Parent.Scenka)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local Zivly = require(script.Parent.Parent.Zivly)
local ZivaFarma = require(script.Parent.Parent.ZivaFarma)

local Vyloha = {}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local hex = Color3.fromHex
local DOSAH = 60 -- dal od farmy se okno otevrene klikem na ni samo zavre

type Farma = { uroven: number?, o: number, x: number, z: number, kropeni: number?, puda: number?, strasak: number?, stavi: Stavenist.Stavi?, s: number?, plevel: number? }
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
local vsechny = false -- sazi se na vsech prazdnych farmach; zapne se samo, kdyz jsou prazdne aspon dve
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
	rozmer: (w: number, h: number) -> (),
	vycistit: () -> (),
}
local MISTO = CFrame.identity
local PRICHOD = 0.5 -- jak dlouho prileti nova vec

local function postavitJeviste(rodic: Frame, w: number, h: number): Jeviste
	local obloha = Styl.ram(rodic, "Sky", 0, 0, w, h, nil, Styl.ROH)
	obloha.ClipsDescendants = true
	local nebe = Zivly.jeviste(obloha, "Vzduch", Styl.ROH)
	local pohled, kamera = Scenka.pohled(obloha, 28)
	pohled.ZIndex = 2
	Scenka.kvadr(pohled, "Grass", 0, -0.5, -20, 160, 1, 70, rgb(118, 196, 104))
	for i, k in { { -15, 5, 3 }, { -10, 4, 2 }, { 10, 5, 2.4 }, { 15, 4, 3.4 }, { 20, 6, 2.6 }, { -21, 6, 3.6 } } do
		Scenka.kvadr(pohled, "Bush", k[1], k[3] / 2, 13, k[2], k[3], 3, if i % 2 == 0 then rgb(88, 170, 86) else rgb(76, 152, 80))
	end
	local deska = Scenka.kvadr(pohled, "Bed", 0, Uroda.VRCH_ZAHONU / 2, 0, 7.8, Uroda.VRCH_ZAHONU, 7.8, rgb(92, 62, 42))
	local strana = 8 -- strana pozemku ukazane farmy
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
		local kraj = strana / 2 - 0.1
		local min, max = Vector3.new(-kraj, 0, -kraj), Vector3.new(kraj, 1, kraj)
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
		strana = Stavby.stranaFarmy(kde)
		deska.Size = Vector3.new(strana - 0.2, Uroda.VRCH_ZAHONU, strana - 0.2)
		-- Na farme se pracuje nebo je zarostla: misto radku a vybavy je videt proc
		local stav_ = if kde.stavi and not kde.stavi.nova then "prace" elseif kde.plevel then "plevel" else ""
		cast("Soil", `{Plodiny.stupen(kde, "puda")}:{strana}:{stav_}:{kde.plevel or 0}`, false, function(m: Model)
			if stav_ == "prace" then
				Uroda.staveniste(m, MISTO, strana)
			elseif stav_ == "plevel" then
				Uroda.zarostla(m, MISTO)
				for trs, bod in Stavby.PLEVEL.MISTA do
					if bit32.btest(kde.plevel or 0, bit32.lshift(1, trs - 1)) then
						Uroda.trs(CFrame.new(bod.X, Uroda.VRCH_ZAHONU, bod.Y), trs).Parent = m
					end
				end
			else
				Uroda.radky(m, MISTO, Plodiny.stupen(kde, "puda"), strana)
			end
		end)
		cast("Fence", tostring(strana), false, function(m: Model)
			Ploty.ohrada(m, MISTO, strana, 3, Ploty.FARMY[Stavby.velikostFarmy(kde)])
		end)
		local stary = domek
		local klicDomku = `{uroven}:{strana}`
		if not casti.House or casti.House.klic ~= klicDomku then
			if stary then
				ZivaFarma.zrusit(stary)
			end
			cast("House", klicDomku, stejna, function(m: Model)
				Uroda.domek(m, MISTO, uroven, strana)
			end)
			local novy = ZivaFarma.domek(casti.House.model, MISTO, uroven, strana)
			ZivaFarma.podrobne(novy, zivot)
			domek = novy
			zamerit(not stejna)
		end
		for _, vec in Plodiny.VYBAVA do
			local nova = cast("Gear_" .. vec.id, `{Plodiny.stupen(kde, vec.id)}:{obri}:{strana}:{stav_}`, stejna and stav_ == "", function(m: Model)
				if stav_ == "" then
					Uroda.vybava(m, MISTO, kde, obri, vec.id, strana)
				end
			end)
			if nova and stejna and domek then
				ZivaFarma.radost(domek, os.clock(), 1.2)
			end
		end
		local id = if plodina then plodina.id else ""
		if cast("Crops", `{id}:{faze}:{videna or ""}:{strana}`, false, function(m: Model)
			if plodina then
				Uroda.osadit(m, MISTO, plodina, faze, videna, strana)
			end
		end) then
			rostliny = ZivaFarma.rostliny(casti.Crops.model, MISTO, videna, strana)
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
		local mista = Uroda.mistaRostlin(rosteVzacna, strana)
		local plan = Uroda.plan(strana)
		for i = 1, 7 do
			local model = ZivaFarma.plod(plodina, false, rosteVzacna)
			model:ScaleTo(if rosteVzacna == "obri" then 0.9 else 0.65)
			model.Parent = pohled
			local kde = mista[(i - 1) % #mista + 1]
			local start = if i % 2 == 1 then Vector3.new(plan.dx - 0.7, 1.4, plan.domekOd) else Vector3.new(kde.X, 1.6, kde.Z)
			table.insert(lety, { model = model, start = start, bod = Vector3.new((i - 4) * 1.05, 0.4, -strana / 2 - 0.2 - (i % 2) * 0.8), ceka = 0.42 + i * 0.05, od = ted })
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
			nebe.ImageColor3 = Color3.new(1, 1, 1):Lerp(hex("4A4C96"), noc)
			pohled.Ambient = rgb(178, 185, 204):Lerp(rgb(104, 112, 160), noc)
			pohled.LightColor = rgb(255, 246, 220):Lerp(rgb(150, 160, 215), noc)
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
			mera = Uroda.mera(rosteId, rosteFaze, 1 - (dozraje - t) / trva, rosteVzacna, strana)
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
				then Uroda.VRCH_ZAHONU + Uroda.HREBEN + Uroda.vyska(rosteId, rosteFaze, rosteVzacna, strana) * mera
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
		rozmer = function(sirka: number, vyska: number)
			local novy = UDim2.fromOffset(sirka, vyska)
			if obloha.Size ~= novy then
				obloha.Size = novy
				pomer = sirka / vyska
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
		local f = Obrazky.ikona(rodic, "Hvezda", UDim2.fromOffset(x, y), 20)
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

---------------------------------------------------------------------------------------------------
-- Okno (cisty styl, docs/Nas styl UI). Vlevo zalozky a seznam (x 8 az 300), vpravo farma (x 312 az 752)
-- a pod ni jediny radek stavu s jednim velkym tlacitkem: co jde prave udelat, je vzdy na stejnem miste.
---------------------------------------------------------------------------------------------------

local SEZNAM_W, RADEK_PLODINY, RADEK_VYBAVY = 292, 56, 72

type Radek = { b: TextButton, obtah: UIStroke, jmeno: TextLabel, cenaZnak: Frame, cena: TextLabel }
type RadekPlodiny = {
	r: Radek, misto: Frame, zamek: Frame, pohled: ViewportFrame?, model: Model?, klic: string,
	jidloZnak: Frame, jidlo: TextLabel, casZnak: Frame, cas: TextLabel, potreba: TextLabel, nejlepsi: TextLabel,
}
type RadekVybavy = { r: Radek, znak: Frame, dilky: { Frame }, ucinek: TextLabel }

local function postavit()
	local o = Okna.nove("Farma", "FarmWindow", "Farma", Texty.FARMA, 146)
	okno = o
	local prst = o.prst
	local panel = o.panel

	local strana = "sazet" -- nebo "vylepsit"
	local volba: string? = nil -- plodina, kterou zasadi velke tlacitko
	local volbaVybavy = "domek"
	local hlaskaDo = 0
	local jidloPred: number? = nil -- jidlo pred sklizni, ktera se ceka od serveru
	local minule: { cislo: number, stupne: { [string]: number } }? = nil
	local prekreslit: () -> ()

	-- Hlavicka: farmy hrace a "+" pro dalsi (nad jevistem), vedle krizku zlato
	local zalozky: { { b: Styl.Tlacitko, tecka: Frame } } = {}
	for i = 1, Plodiny.POCET_POLI do
		local b = Styl.tlacitko(panel, "Farm" .. i, 312 + (i - 1) * 56, -12, 44, 32, Styl.KARTA, 18)
		local tecka = Styl.ram(b.t, "Ready", 31, 4, 9, 9, Styl.ZELENA, 5) -- na farme je zrala uroda
		tecka.ZIndex = 5
		zalozky[i] = { b = b, tecka = tecka }
	end
	local penize = Styl.cip(panel, "Gold", 560, -12, 136, 32, Styl.VNITREK, "Zlato", 17)

	-- Vlevo dve zalozky a pod nimi seznam: 5 plodin po 56, nebo 4 vylepseni po 72 bodech
	local seznam = Styl.ram(panel, "List", 8, 40, SEZNAM_W, 352)
	local tlSazet = Styl.tlacitko(seznam, "TabPlant", 0, 0, 142, 32, Styl.KARTA, 16)
	tlSazet.napis.Text = Texty.FARMA_PLODINY
	local tlVybava = Styl.tlacitko(seznam, "TabUpgrades", 150, 0, 142, 32, Styl.KARTA, 16)
	tlVybava.napis.Text = Texty.FARMA_VYBAVA
	local sazet = Styl.ram(seznam, "Crops", 0, 40, SEZNAM_W, 312)
	local vylepsit = Styl.ram(seznam, "Upgrades", 0, 40, SEZNAM_W, 312)

	-- Vpravo farma se znackou vzacne urody
	local scena = Styl.ram(panel, "Stage", 312, 40, 440, 284)
	scena:SetAttribute("NaObrazku", true) -- vyletujici napisy maji obrys (Styl.citelny)
	local jeviste = postavitJeviste(scena, 440, 284)
	local znackaText = Styl.cip(scena, "Rare", 12, 12, 132, 32, Styl.DRAHA, "Hvezda", 17)
	local znacka = znackaText.Parent :: Frame
	znacka.ZIndex = 3
	znacka.Visible = false

	-- Radek stavu (co se deje, cena nebo odmena, prubeh) a tlacitka
	local nadpis = Styl.text(panel, "Status", 312, 336, 208, 28, 19, nil, Enum.TextXAlignment.Left)
	local hodnota = Styl.ram(panel, "Value", 312, 364, 208, 28)
	Styl.rada(hodnota, 6, Enum.HorizontalAlignment.Left)
	local hodnotaRada = hodnota:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	local hodnotaZnak = Styl.znak(hodnota, "Zlato", 24, 1)
	local hodnotaText = Styl.volnyText(hodnota, "Number", 28, 20, nil, 2)
	local draha = Styl.ram(panel, "Bar", 312, 374, 208, 8, Styl.DRAHA, 4)
	local vypln = Styl.ram(draha, "Fill", 0, 0, 0, 8, Styl.ZELENA, 4)
	local hlaska = Styl.text(panel, "Hint", 312, 336, 208, 56, 16, Styl.CHYBI, Enum.TextXAlignment.Left)
	hlaska.TextWrapped = true
	nadpis.TextWrapped = true
	local hromadne = Styl.tlacitko(panel, "AllFarms", 312, 336, 208, 56, Styl.MODRA, 19)
	local hlavni = Styl.tlacitko(panel, "Main", 532, 336, 220, 56, Styl.ZELENA, 26)
	local hlavniAkce: (() -> ())? = nil
	local hlavniOd = 0 -- kdy tlacitko naposled zmenilo ucel

	local function rekni(popis: string)
		hlaska.Text = popis
		hlaskaDo = os.clock() + 2.2
	end

	-- akce nil = nejde zmacknout. barva nil = vypnute, ale klepnuti jeste rekne proc.
	local function nastavHlavni(popis: string, barva: Color3?, akce: (() -> ())?)
		if hlavni.napis.Text ~= popis then
			hlavni.napis.Text = popis
			hlavniOd = os.clock()
		end
		hlavni.t.BackgroundColor3 = barva or Styl.VYPNUTA
		hlavni.t.Active = akce ~= nil
		hlavniAkce = akce
	end

	-- Kde lezi jeviste a radek stavu: farma, ktera jeste nestoji, ma cele okno; tlacitko pro vsechny farmy
	-- zabere misto stavu, a ten se pak vejde na jeden radek nad nim.
	type Popis = { nadpis: string, znak: string?, cislo: string?, chybi: boolean?, podil: number? }
	local function ukazStav(z: Popis, nova: boolean)
		local nadTlacitky = hromadne.t.Visible
		local x, y, w = 312, 336, 208
		if nova then
			x, w = 8, 512
		elseif nadTlacitky then
			y, w = 288, 440
		end
		local sx, sw, sh = if nova then 8 else 312, if nova then 744 else 440, if nadTlacitky then 236 else 284
		scena.Position, scena.Size = UDim2.fromOffset(sx, 40), UDim2.fromOffset(sw, sh)
		jeviste.rozmer(sw, sh)

		local mluvi = os.clock() < hlaskaDo
		hlaska.Visible = mluvi
		hlaska.Position, hlaska.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, if nadTlacitky then 40 else 56)
		nadpis.Visible = not mluvi
		hodnota.Visible = not mluvi and z.cislo ~= nil
		draha.Visible = not mluvi and z.podil ~= nil
		local vpravo = nadTlacitky or z.podil ~= nil -- cislo na stejnem radku jako nadpis
		local sirka = if not vpravo then w elseif z.podil then 84 else 140
		nadpis.Text = z.nadpis
		nadpis.Position = UDim2.fromOffset(x, y)
		nadpis.Size = UDim2.fromOffset(
			if vpravo and z.cislo then w - sirka - 4 else w,
			if z.cislo then 28 elseif nadTlacitky then 40 else 56
		)
		hodnota.Position = UDim2.fromOffset(x + w - sirka, if vpravo then y else y + 28)
		hodnota.Size = UDim2.fromOffset(sirka, 28)
		hodnotaRada.HorizontalAlignment = if vpravo then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
		hodnotaZnak.Visible = z.znak ~= nil
		if z.znak then
			Obrazky.nastav(hodnotaZnak, z.znak)
		end
		hodnotaText.Text = z.cislo or ""
		hodnotaText.TextColor3 = if z.chybi then Styl.CHYBI else Styl.TEXT
		draha.Position = UDim2.fromOffset(x, if nadTlacitky then y + 32 else y + 38)
		draha.Size = UDim2.fromOffset(w, 8)
		vypln.Size = UDim2.fromScale(z.podil or 0, 1)
	end

	-- Kolik farem vezme plodinu naraz: prazdne farmy, ktere ji umi
	local function prazdnych(s: Stav, plodina: Plodiny.Plodina?): number
		local n = 0
		for i, kde in s.zahony do
			local pole = s.farma[i]
			if i <= Plodiny.POCET_POLI and pole and pole.plodina == "" and Stavenist.otevrena(kde) and (not plodina or Plodiny.odemcena(plodina, Plodiny.urovenFarmy(kde))) then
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
	local function jdeSazet(s: Stav, kde: Farma, p: Plodiny.Plodina): boolean
		return if vsechny then prazdnych(s, p) > 0 else Plodiny.odemcena(p, Plodiny.urovenFarmy(kde))
	end

	-- Co zasadi velke tlacitko: posledni volba hrace, jinak nejlepsi plodina, na kterou ma. Volba se drzi, aby
	-- se tlacitko nezmenilo pod prstem, kdyz mezitim pribude zlato.
	local function vybranaPlodina(s: Stav, kde: Farma): Plodiny.Plodina
		local drive = if volba then Plodiny.najit(volba) else nil
		if drive and jdeSazet(s, kde, drive) then
			return drive
		end
		local nej = Plodiny.SEZNAM[1]
		for _, p in Plodiny.SEZNAM do
			if jdeSazet(s, kde, p) and zlato() >= p.cena and not rezerva(s, p.cena) then
				nej = p
			end
		end
		volba = nej.id
		return nej
	end

	-- Radek seznamu: vpravo nahore cena, vybrany ma zlaty okraj
	local function radek(rodic: Frame, jmeno: string, y: number, h: number, zleva: number, shora: number, popis: string): Radek
		local b = Instance.new("TextButton")
		b.Name = jmeno
		b.Position = UDim2.fromOffset(0, y)
		b.Size = UDim2.fromOffset(SEZNAM_W, h)
		b.BackgroundColor3 = Styl.KARTA
		b.BorderSizePixel = 0
		b.Text = ""
		b.AutoButtonColor = false
		b.Parent = rodic
		Styl.zaoblit(b, Styl.ROH)
		local obtah = Styl.obtah(b, Styl.OKRAJ, 3, true)
		local t = Styl.text(b, "Name", zleva, shora, 184 - zleva, 24, 19, nil, Enum.TextXAlignment.Left)
		t.Text = popis
		local cenaRam = Styl.ram(b, "Price", 188, shora, 94, 24)
		Styl.rada(cenaRam, 5, Enum.HorizontalAlignment.Right)
		local cenaZnak = Styl.znak(cenaRam, "Zlato", 20, 1)
		return { b = b, obtah = obtah, jmeno = t, cenaZnak = cenaZnak, cena = Styl.volnyText(cenaRam, "Number", 24, 18, nil, 2) }
	end
	local function ukazCenu(r: Radek, klic: string?, popis: string, barva: Color3)
		r.cenaZnak.Visible = klic ~= nil
		if klic then
			Obrazky.nastav(r.cenaZnak, klic)
		end
		r.cena.Text = popis
		r.cena.TextColor3 = barva
	end

	-- Plodiny: obrazek, jmeno a cena, pod tim kolik da a jak dlouho roste (zamcena: cas a uroven farmy)
	local ZIVLY = { "Zeme", "Voda", "Ohen", "Vzduch", "Zeme" }
	local plodiny: { [string]: RadekPlodiny } = {}
	for i, plodina in Plodiny.SEZNAM do
		local r = radek(sazet, plodina.id, (i - 1) * (RADEK_PLODINY + 8), RADEK_PLODINY, 68, 5, plodina.jmeno)
		local misto = Styl.ram(r.b, "Fruit", 0, 0, RADEK_PLODINY, RADEK_PLODINY, Styl.VNITREK, Styl.ROH)
		Zivly.karta(misto, ZIVLY[(i - 1) % #ZIVLY + 1], Styl.ROH)
		local zamek = Obrazky.ikona(misto, "Zamek", UDim2.fromOffset(28, 28), 28)
		zamek.ZIndex = 4
		local function udaj(jmeno: string, x: number, w: number): TextLabel
			return Styl.text(r.b, jmeno, x, 30, w, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
		end
		local nejlepsi = Styl.text(r.b, "Best", 214, 30, 68, 20, 16, Styl.TEXT, Enum.TextXAlignment.Right)
		nejlepsi.Text = Texty.FARMA_NEJLEPSI
		local potreba = udaj("Needs", 150, 132)
		potreba.Text = Texty.farmaPotrebuje(plodina.uroven)
		plodiny[plodina.id] = {
			r = r, misto = misto, zamek = zamek, pohled = nil, model = nil, klic = "",
			jidloZnak = Obrazky.ikona(r.b, "bobule", UDim2.fromOffset(77, 40), 18), jidlo = udaj("Food", 91, 46),
			casZnak = Obrazky.ikona(r.b, "Cas", UDim2.fromOffset(151, 40), 18), cas = udaj("Time", 165, 48),
			potreba = potreba, nejlepsi = nejlepsi,
		}
		prst(r.b, function()
			local s = stav
			local kde = if s then s.zahony[vybrana] else nil
			local pole = if s then s.farma[vybrana] else nil
			if not s or not kde or not pole then
				return
			end
			if vsechny then
				if prazdnych(s, plodina) == 0 then
					rekni(Texty.farmaPotrebuje(plodina.uroven))
				else
					volba = plodina.id
				end
			elseif kde.plevel then
				rekni(Texty.FARMA_ZAROSTLA_RADA)
			elseif kde.stavi then
				rekni(Texty.STAVBA_UI.pracuje)
			elseif not Plodiny.odemcena(plodina, Plodiny.urovenFarmy(kde)) then
				strana, volbaVybavy = "vylepsit", "domek" -- rovnou tam, kde se dum vylepsuje
				rekni(Texty.farmaPotrebuje(plodina.uroven))
			elseif pole.plodina ~= "" then
				rekni(Texty.FARMA_ROSTE)
			else
				volba = plodina.id
				hlaskaDo = 0
			end
			prekreslit()
		end)
	end

	-- Vylepseni: obrazek, jmeno a cena, stupne a co prinese dalsi stupen
	local ZNAKY = { domek = "Farma", kropeni = "Kropeni", puda = "Puda", strasak = "Strasak" } :: { [string]: string }
	local VYLEPSENI = { "domek" }
	for _, vec in Plodiny.VYBAVA do
		table.insert(VYLEPSENI, vec.id)
	end
	local vybava: { [string]: RadekVybavy } = {}
	for i, id in VYLEPSENI do
		local r = radek(vylepsit, id, (i - 1) * (RADEK_VYBAVY + 8), RADEK_VYBAVY, 76, 6, Texty.VYBAVA[id])
		local dlazdice = Styl.ram(r.b, "Tile", 8, 8, 56, 56, Styl.VNITREK, 8)
		local dilky = {}
		for d = 1, if id == "domek" then Plodiny.NEJVIC_UROVEN else 3 do
			dilky[d] = Styl.ram(r.b, "Pip" .. d, 76 + (d - 1) * 22, 34, 18, 6, Styl.DRAHA, 3)
		end
		vybava[id] = {
			r = r, znak = Obrazky.ikona(dlazdice, ZNAKY[id], UDim2.fromOffset(28, 28), 44), dilky = dilky,
			ucinek = Styl.text(r.b, "Effect", 76, 45, 206, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left),
		}
		prst(r.b, function()
			volbaVybavy = id
			hlaskaDo = 0
			prekreslit()
		end)
	end

	-- Skutecny plod na radku plodiny. Zamceny je jen tmavy obrys.
	local function ukazPlod(k: RadekPlodiny, id: string, zamceny: boolean)
		local klic = `{id}:{zamceny}`
		if k.klic == klic then
			return
		end
		k.klic = klic
		local pohled = k.pohled
		if not pohled then
			local novy, kamera = Scenka.pohled(k.misto, 24)
			kamera.CFrame = CFrame.lookAt(Vector3.new(0, 0.95, 0) + Vector3.new(-0.3, 0.42, -1).Unit * 8, Vector3.new(0, 0.95, 0))
			k.pohled = novy
			pohled = novy
		end
		if k.model then
			k.model:Destroy()
		end
		pohled.ImageColor3 = if zamceny then rgb(34, 40, 58) else Color3.new(1, 1, 1)
		local obrazek = k.misto:FindFirstChild("ElementArt")
		if obrazek and obrazek:IsA("ImageLabel") then
			obrazek.ImageColor3 = if zamceny then Styl.VYPNUTA else Styl.BILA
		end
		local model = ZivaFarma.plod(id, false)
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
			Styl.vyletet(scena, 220, 128, Texty.vzacnaSklizen(vzacna, Plodiny.VZACNE[vzacna].NASOBEK), Styl.ZLATA)
		end
	end

	-- Akce velkeho tlacitka
	local function sklidit()
		local s = stav
		if s then
			sklizeno(s)
			Sit.zprava("Sklidit"):FireServer(vybrana)
		end
	end
	local function zasadit()
		local s = stav
		local kde = if s then s.zahony[vybrana] else nil
		if not s or not kde then
			return
		end
		local p = vybranaPlodina(s, kde)
		if zlato() < p.cena then
			rekni(Texty.FARMA_MALO_ZLATA)
		elseif rezerva(s, p.cena) then
			rekni(Texty.REZERVA)
		else
			cekam = os.clock()
			Sit.zprava("Zasadit"):FireServer(if vsechny then "vse" else vybrana, p.id)
		end
	end
	local function cenaVylepseni(kde: Farma, id: string): number?
		return if id == "domek" then Plodiny.cenaVylepseni(Plodiny.urovenFarmy(kde)) else Plodiny.cenaVybavy(kde, id)
	end
	local function koupit()
		local s = stav
		local kde = if s then s.zahony[vybrana] else nil
		local cena = if kde then cenaVylepseni(kde, volbaVybavy) else nil
		if not s or not cena then
			return
		end
		if zlato() < cena then
			rekni(Texty.FARMA_MALO_ZLATA)
		elseif rezerva(s, cena) then
			rekni(Texty.REZERVA)
		else
			Sit.zprava("Farma"):FireServer(vybrana, volbaVybavy)
		end
	end

	prst(hlavni.t, function()
		-- Druhe klepnuti po Harvest nesmi hned zasadit: tlacitko mezitim zmenilo ucel
		if hlavniAkce and os.clock() - hlavniOd > 0.35 then
			hlavniAkce()
			prekreslit()
		end
	end)
	prst(tlSazet.t, function()
		strana = "sazet"
		prekreslit()
	end, -1)
	prst(tlVybava.t, function()
		strana = "vylepsit"
		prekreslit()
	end, -1)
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
	end)
	for i, z in zalozky do
		prst(z.b.t, function()
			vybrana = i
			vsechny = false -- vybral si jednu farmu
			zeSveta = false -- hrac prochazi farmy, odchod od te puvodni uz okno nezavre
			minule, volba, hlaskaDo = nil, nil, 0
			prekreslit()
		end)
	end

	local function kreslitPlodiny(s: Stav, kde: Farma, uroven: number, naFarme: string?, vybranaId: string?, zrala: boolean)
		for _, p in Plodiny.SEZNAM do
			local k = plodiny[p.id]
			local odemcena = jdeSazet(s, kde, p)
			local tahle = naFarme == p.id
			ukazPlod(k, p.id, not odemcena)
			k.r.obtah.Color = if tahle or vybranaId == p.id then Styl.VYBER else Styl.OKRAJ
			k.r.jmeno.TextColor3 = if odemcena then Styl.TEXT else Styl.TLUMENA
			k.zamek.Visible = not odemcena
			k.potreba.Visible = not odemcena
			k.jidloZnak.Visible, k.jidlo.Visible = odemcena, odemcena
			k.jidlo.Text = Styl.sCarkami(Plodiny.sklizen(p, kde) * nasobekJidla())
			-- Zamcena nema jidlo ani cenu: cas se posune na jeho misto a za nim je, co ji odemkne
			k.casZnak.Position = UDim2.fromOffset(if odemcena then 151 else 77, 40)
			k.cas.Position = UDim2.fromOffset(if odemcena then 165 else 91, 30)
			k.cas.Text = casem(Plodiny.cas(p, kde))
			k.nejlepsi.Visible = odemcena and not tahle and uroven > 1 and p.uroven == uroven
			if tahle then
				ukazCenu(k.r, nil, if zrala then Texty.FARMA_ZRALA else Texty.FARMA_TAHLE, Styl.TEXT)
			elseif not odemcena then
				ukazCenu(k.r, nil, "", Styl.TLUMENA)
			else
				local cena = p.cena * (if vsechny then math.max(1, prazdnych(s, p)) else 1)
				ukazCenu(k.r, "Zlato", Styl.sCarkami(cena), if zlato() < p.cena then Styl.CHYBI else Styl.TEXT)
			end
		end
	end

	local function kreslitVybavu(kde: Farma, uroven: number)
		local stupne: { [string]: number } = {}
		local predtim = minule
		for _, id in VYLEPSENI do
			local k = vybava[id]
			local stupen = if id == "domek" then uroven else Plodiny.stupen(kde, id)
			stupne[id] = stupen
			for d, dilek in k.dilky do
				dilek.BackgroundColor3 = if d <= stupen then Styl.ZELENA else Styl.DRAHA
			end
			if predtim and predtim.cislo == vybrana and stupen > predtim.stupne[id] then
				Styl.poskocit(k.znak, 1.3)
				jiskry(scena, 220, 118)
				if id == "domek" then
					volba = nil -- odemkla se lepsi plodina
				end
			end
			k.r.obtah.Color = if id == volbaVybavy then Styl.VYBER else Styl.OKRAJ
			local cena = cenaVylepseni(kde, id)
			if id == "domek" then
				local odemkne = Plodiny.odemyka(uroven + 1)
				k.ucinek.Text = if odemkne then Texty.farmaOdemkne(odemkne.jmeno) else Texty.FARMA_VSE_ODEMCENO
			else
				local ted = Plodiny.ucinek(id, stupen)
				k.ucinek.Text = if not cena then Texty.ucinekVybavy(id, ted)
					elseif stupen == 0 then Texty.ucinekVybavy(id, Plodiny.ucinek(id, 1))
					else Texty.vybavaZmena(id, ted, Plodiny.ucinek(id, stupen + 1))
			end
			local potreba = if id == "domek" then 0 else Plodiny.urovenProVybavu(kde, id)
			if not cena then
				ukazCenu(k.r, nil, Texty.FARMA_MAX, Styl.TLUMENA)
			elseif uroven < potreba then
				ukazCenu(k.r, "Zamek", Texty.panelUroven(potreba), Styl.TLUMENA)
			else
				ukazCenu(k.r, "Zlato", Styl.sCarkami(cena), if zlato() < cena then Styl.CHYBI else Styl.TEXT)
			end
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
		penize.Text = Styl.zasoba(zlato())
		for i, z in zalozky do
			local pole = s.farma[i]
			local ma = i <= stoji
			z.b.t.Visible = i <= stoji + 1
			z.b.t.BackgroundColor3 = if i == vybrana then Styl.ZALOZKA else Styl.KARTA
			z.b.napis.Text = if ma then tostring(i) else "+"
			z.tecka.Visible = ma and i ~= vybrana and pole ~= nil and pole.plodina ~= "" and pole.zbyva <= ubehlo
		end

		local kde, pole = s.zahony[vybrana], s.farma[vybrana]
		seznam.Visible = kde ~= nil
		if not kde or not pole then
			local cena = Config.BUDOVY.ZAHONY[#s.zahony + 1] or 0
			local mam = zlato() >= cena
			hromadne.t.Visible, znacka.Visible = false, false
			ukazStav({
				nadpis = if #s.zahony == 0 then Texty.FARMA_PRVNI else Texty.FARMA_NESTOJI,
				znak = if cena > 0 then "Zlato" else nil,
				cislo = if cena > 0 then Styl.sCarkami(cena) else Texty.FARMA_ZDARMA,
				chybi = not mam,
			}, true)
			nastavHlavni(Texty.FARMA_POSTAVIT, if mam then Styl.ZELENA else nil, if mam then function()
				o.zavrit()
				Stavba.otevritStavbu("zahon")
			end else nil)
			jeviste.ukaz(vybrana, { o = 1, x = 0, z = 0, uroven = 1 }, nil, 0, nil, 0) -- nahled nove farmy
			return
		end

		-- Farma, na ktere stavebnik pracuje nebo na ktere roste plevel, je zavrena. Co na ni rostlo, pocka.
		local uroven = Plodiny.urovenFarmy(kde)
		local stavi = kde.stavi
		local slouzi = Stavenist.otevrena(kde)
		local roste = if slouzi then Plodiny.najit(pole.plodina) else nil
		local zbyva = pole.zbyva - ubehlo
		local zrala = roste ~= nil and zbyva <= 0
		local _, vzacna = Plodiny.rozlozit(pole.plodina)
		jeviste.ukaz(vybrana, kde, roste, if roste then Uroda.faze(Plodiny.cas(roste, kde), zbyva, 0) else 0, vzacna, zbyva)
		local videna = videnaVzacna(s)
		if videna then
			znackaText.Text = Texty.vzacnaZnacka(videna, Plodiny.VZACNE[videna].NASOBEK)
		end
		znacka.Visible = videna ~= nil

		-- Tlacitko pro vsechny farmy jen kdyz je na vic farmach co delat
		local zrale, volnych = zralych(s), prazdnych(s, nil)
		local prazdna = slouzi and roste == nil
		if stoji < 2 or volnych == 0 then
			vsechny = false
		end
		local naSazeni = strana == "sazet"
		hromadne.t.Visible = naSazeni and stoji >= 2 and (zrale >= 2 or volnych >= 2 or (volnych == 1 and not prazdna))
		sazet.Visible, vylepsit.Visible = naSazeni, not naSazeni
		for _, z in { { b = tlSazet, ano = naSazeni }, { b = tlVybava, ano = not naSazeni } } do
			z.b.t.BackgroundColor3 = if z.ano then Styl.ZALOZKA else Styl.KARTA
			z.b.napis.TextColor3 = if z.ano then Styl.TEXT else Styl.TLUMENA
		end

		local sazi = vsechny or prazdna
		local p = if sazi then vybranaPlodina(s, kde) else nil
		kreslitPlodiny(s, kde, uroven, if roste and not vsechny then roste.id else nil, if p then p.id else nil, zrala)
		kreslitVybavu(kde, uroven)

		-- Radek stavu a velke tlacitko
		if naSazeni and p then
			local mam = zlato() >= p.cena
			ukazStav({
				nadpis = Texty.FARMA_CO_SAZET, znak = "Zlato", chybi = not mam,
				cislo = Styl.sCarkami(p.cena * (if vsechny then prazdnych(s, p) else 1)),
			}, false)
			nastavHlavni(Texty.ZASADIT, if mam and not rezerva(s, p.cena) then Styl.ZELENA else nil, zasadit)
		elseif naSazeni and roste then
			if zrala then
				ukazStav({ nadpis = roste.jmeno, znak = "bobule", cislo = "+" .. Styl.sCarkami(Plodiny.sklizen(roste, kde, vzacna) * nasobekJidla()) }, false)
			else
				ukazStav({ nadpis = roste.jmeno, znak = "Cas", cislo = casem(zbyva), podil = math.clamp(1 - zbyva / Plodiny.cas(roste, kde), 0, 1) }, false)
			end
			nastavHlavni(Texty.SKLIDIT, if zrala then Styl.ZELENA else nil, if zrala then sklidit else nil)
		elseif stavi then
			local ted = workspace:GetServerTimeNow()
			ukazStav({
				nadpis = if stavi.nova then Texty.STAVBA_UI.staveni else Texty.VYBAVA[stavi.co or "domek"],
				znak = "Cas", cislo = casem(Stavenist.zbyva(stavi, ted)), podil = Stavenist.podil(stavi, ted),
			}, false)
			nastavHlavni(if naSazeni then Texty.ZASADIT else Texty.PANEL_VYLEPSIT, nil, nil)
		elseif not slouzi then
			ukazStav({ nadpis = Texty.FARMA_ZAROSTLA_RADA }, false)
			nastavHlavni(if naSazeni then Texty.ZASADIT else Texty.PANEL_VYLEPSIT, nil, nil)
		else
			local cena = cenaVylepseni(kde, volbaVybavy)
			local potreba = if volbaVybavy == "domek" then 0 else Plodiny.urovenProVybavu(kde, volbaVybavy)
			if not cena then
				ukazStav({ nadpis = Texty.VYBAVA_POPIS[volbaVybavy] }, false)
				nastavHlavni(Texty.FARMA_DUM_MAX, nil, nil)
			elseif uroven < potreba then
				ukazStav({ nadpis = Texty.farmaPotrebuje(potreba), znak = "Zlato", cislo = Styl.sCarkami(cena) }, false)
				nastavHlavni(Texty.PANEL_VYLEPSIT, nil, nil)
			else
				local mam = zlato() >= cena
				ukazStav({ nadpis = Texty.VYBAVA_POPIS[volbaVybavy], znak = "Zlato", cislo = Styl.sCarkami(cena), chybi = not mam }, false)
				nastavHlavni(Texty.PANEL_VYLEPSIT, if mam and not rezerva(s, cena) then Styl.VYLEPSENI else nil, koupit)
			end
		end

		-- Zelene je jen jedno: kdyz ma vybrana farma praci, tlacitko pro vsechny ustoupi
		if zrale >= 2 then
			hromadne.napis.Text = Texty.farmaSkliditVsechny(zrale)
			hromadne.t.BackgroundColor3 = if hlavni.t.BackgroundColor3 == Styl.ZELENA then Styl.MODRA else Styl.ZELENA
		else
			hromadne.napis.Text = Texty.farmaVsechny(volnych)
			hromadne.t.BackgroundColor3 = if vsechny then Styl.ZALOZKA else Styl.MODRA
		end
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
			vsechny = prazdnych(s, nil) >= 2
			Styl.vyletet(scena, 220, 190, Texty.farmaZisk(Styl.sCarkami(s.jidlo - pred)), Styl.ZLATA)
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
			zeSveta, vsechny, strana, volbaVybavy = false, false, "sazet", "domek"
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
		vsechny = s ~= nil and prazdnych(s, nil) >= 2
		local drive = if volba then Plodiny.najit(volba) else nil
		if drive and zlato() < drive.cena then
			volba = nil -- na minulou volbu uz hrac nema
		end
		prekreslit()
		toceni = RunService.RenderStepped:Connect(function(dt: number)
			local t = os.clock()
			jeviste.krok(t, math.min(dt, 0.1))
			-- Vybrana plodina se toci a obcas poskoci
			local k = if volba then plodiny[volba] else nil
			if k and k.model and k.r.obtah.Color == Styl.VYBER then
				local c = t % 2.6
				k.model:PivotTo(CFrame.new(0, if c < 0.4 then 0.35 * math.sin(c / 0.4 * math.pi) else 0, 0) * CFrame.Angles(0, t * 0.9, 0))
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
