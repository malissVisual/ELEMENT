--!strict
-- Lihnuti jako udalost (zadani autora 20. 12.: "otevres menu a nechas ho hatchovat"). Kdyz server
-- vylihne vejce (Systems/Tvorove), posle vsem zpravu Lihnuti a klient u veze prehraje kratkou scenu:
--   napeti    vejce tuka cim dal silneji, pri kazde prasklince (Vajicko.praskliny) z nej odpadnou kousky
--             skorapky a zevnitr sviti vic; posledni praskliny prozradi barvu vzacnosti
--   vybuch    skorapka se rozleti, zablesk a hvezdy v barve zivlu, z hnizda vyskoci mlade s kouskem
--             skorapky na hlave, setrese ho, zamava do kamery a zaraduje se; nad nim jmeno, vzacnost
--             (Krizeni.popis) a u noveho druhu zlate "New!"
--             Common poskoci, Uncommon se zatoci, Rare udela salto a zarve, Epic se vznese ve svetelnem
--             sloupu, dopadne az se zatrese kamera a zarve. Za vzacnejsimi se toci paprsky.
--   odlet     mlade odleti obloukem do sveho vybehu, kde uz stoji skutecny mazlicek ze serveru
--   dopad     hvezdy, skutecny mazlicek se ukaze, raduje se a sousede s nim; kamera zpatky k postave
-- Cela scena trva podle vzacnosti asi 5 az 7 s (casy pocita `casy`).
-- Od 24. 12. ji majitel vidi jen u druhu, ktery jeste nema (`novy` ve zprave). Znamy druh mu kameru nebere:
-- vylihne se behem vteriny rovnou ve svete (client/RychleLihnuti). Hostum se nic nezmenilo.
-- Majitel scenu preskoci klepnutim kamkoli. Host vidi totez ve svete, jen bez kamery a bez preskoceni.
-- Scena je jen na pohled: o vylihnuti rozhodl server a mazlicek uz ve vybehu stoji. Vsechno, co tu
-- vznikne, je mistni a lezi ve slozce workspace.HatchScene, ktera se po scene cela smaze.
-- Skutecny mazlicek je do dopadu jen mistne pruhledny (LocalTransparencyModifier), nic se mu nemeni.
-- Nahrazuje drivejsi vybuch jisker u noveho mazlicka (Controllers/Efekty) a zvuk hned po zprave Stav.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local RychleLihnuti = require(script.Parent.Parent.RychleLihnuti)
local Sceny = require(script.Parent.Parent.Sceny)
local Prochazka = require(script.Parent.Prochazka)
local Zvuky = require(script.Parent.Zvuky)

local Lihnuti = {}

local hrac = Players.LocalPlayer

local JMENO_SLOZKY = "HatchScene"
local JMENO_KROKU = "HatchScene"
local DOHLED = 260 -- host dal od veze scenu nehraje
local SLYSET = 90 -- host dal od veze ji neslysi

-- Casy sceny v sekundach od zpravy ze serveru, podle vzacnosti (Krizeni.stupen 1 az 4)
type Casy = { praskliny: { number }, vybuch: number, odlet: number, dopad: number, konec: number }
-- Co mlade po vybuchu predvadi: doba, nalada (PohybMazlicka). Prvni je vyskok z hnizda, posledni dobiha.
type Kousek = { od: number, nalada: string }
local VYBUCH = { 1.7, 1.8, 2, 2.5 }
local VYSKOK = { 0.5, 0.6, 0.75, 1.25 } -- jak dlouho je po vybuchu ve vzduchu
local KUSY: { { { any } } } = {
	{ { "otrepe", 0.7 }, { "mava", 0.8 }, { "radost", 0.7 } },
	{ { "otrepe", 0.7 }, { "mava", 0.8 }, { "radost", 0.8 } },
	{ { "otrepe", 0.65 }, { "rev", 0.8 }, { "mava", 0.9 } },
	{ { "rev", 0.85 }, { "otrepe", 0.65 }, { "mava", 1 } },
}
local PAPRSKU = { 0, 6, 8, 12 }
local LET = 0.65
-- Jak dlouho kamera jede k hnizdu: z dalky a z nadhledu Build dele, at nepreskoci
local NAJEZD, NAJEZD_NEJVIC = 0.45, 0.85
local NAJEZD_RYCHLE = 130 -- studu za sekundu
local POLE = 58 -- zorne pole u vejce a za letu
local POLE_MLADE = 42 -- pri predstaveni mladete: uzsi pole, okoli ustoupi
local PRED_HNIZDEM = 8 -- bliz by kamera vjela do okraje velkeho hnizda
local SKLON = math.tan(math.rad(13)) -- kamera se diva mirne shora
local STREPY = 0.7 -- jak dlouho leti skorapka (zmizi driv, nez si hrac zacne cist jmeno)

local KROK_MLADETE = StudsPets.KROK[StudsPets.MLADE] -- jako mlade na urovni 1 ve vybehu
local VELKE = 2.5 -- kolikrat je mlade v hnizde vetsi, at je z dalky videt; za letu se zmensi na skutecnou velikost
local TIHA = 58
local NAD_HNIZDEM = 1.5 -- o kolik nad dnem hnizda mlade poskakuje: okraj misky by mu jinak zakryl nohy
-- Kamera za letu mladete (T47): od pohledu na hnizdo by se jen otocila za mladetem a velke hnizdo na
-- vrcholu veze by ji zakrylo vybeh. Proto se zvedne nad vez a posune pres ni smerem k vybehu.
local NAD_VEZI = 30 -- vyska kamery nad zemi veze (dno hnizda na vrcholu lezi ve 21 studech)
local PRED_VEZ = 9 -- nejmene o tolik od stredu veze smerem k vybehu: hnizdo i strecha zustanou za kamerou
local ODSTUP = 38 -- k dalekemu vybehu (terasa, dalsi ostrov) leti kamera za mladetem a zastavi tak daleko pred nim
local NAD_VYBEHEM = 20 -- a aspon tak vysoko nad nim
local PRES_HNIZDO = 5 -- oblouk kamery nahoru cestou pres vez, at neproleti mladetem a jeho stitkem

local BILA = Sceny.BILA
local ZLATA = Sceny.ZLATA
local TMAVA = Sceny.TMAVA
local FONT = Sceny.FONT
local ven = Sceny.ven
local pruzne = Sceny.pruzne

type Zprava = { majitel: number, ostrov: number, hnizdo: number, druh: string, habitat: number, tvor: number, novy: boolean }
type Strep = { dil: BasePart, kdy: number, odkud: CFrame, v: Vector3, osa: Vector3, toceni: number, velikost: Vector3 }

type Scena = {
	z: Zprava,
	druh: Druhy.Druh,
	cas: number, -- sekundy od zacatku sceny
	moje: boolean,
	slysim: boolean,
	obsah: Instance,
	slozka: Folder,
	misto: CFrame, -- spodek vejce
	meritko: number,
	vyska: number, -- vyska vejce
	vejce: Model?,
	stupen: number,
	vzacnost: number,
	casy: Casy,
	kousky: { Kousek }, -- casy od vybuchu
	svetlo: PointLight?,
	figurka: Pohyb.Figurka?,
	mera: number, -- soucasna velikost mladete
	cepicka: { { dil: BasePart, velikost: Vector3, misto: CFrame } }, -- skorapka na hlave
	paprsky: { { dil: BasePart, uhel: number, delka: number, sirka: number } },
	dopadlDolu: boolean, -- po vyskoku stoji zase v hnizde
	vyskok: number, -- jak vysoko nad hnizdem mlade prave je (kamera jde kousek s nim)
	vybuchlo: boolean,
	strepy: { Strep },
	mlade: Model?,
	vyskaMladete: number,
	predstaveno: boolean,
	stitek: Part?, -- napis ve svete, jen pro hosty
	smer: Vector3, -- kam se mlade v hnizde diva
	posledni: Vector3, -- kde bylo mlade naposled (kvuli kamere a dopadu)
	dopadlo: boolean,
	skryty: Instance?,
	skryteDily: { BasePart },
	skryteStitky: { BillboardGui },
	barvy: { Color3 },
	pohled1: CFrame,
	pohled2: CFrame,
	kam2: Vector3,
	odletKamery: Vector3, -- kde kamera skoncila predstaveni a odkud leti za mladetem
	povrch: CFrame, -- zem pod vezi
	pohled3: Vector3?, -- odkud se kamera diva na let a dopad (spocita se pri odletu)
	film: Sceny.Film?, -- jen u majitele: kamera, schovany HUD a napis (Sceny.film)
}

local scena: Scena? = nil
local nahoda = Random.new()

-- Cas sceny. Jen ve Studiu ho zpomali workspace:SetAttribute("HatchSceneSpeed", 0.1) (0 scenu zastavi).
local function ubehlo(s: Scena, dt: number): number
	s.cas += dt * Sceny.rychlost("HatchSceneSpeed")
	return s.cas
end

-- Castice ziji dele nez scena (dopad na konci, preskoceni), proto maji kotvu primo ve workspace
local function vypustit(misto: Vector3, c: Sceny.Castice)
	Sceny.castice("HatchEffect", misto, c)
end

-- Hvezdy v barvach zivlu druhu, do vsech stran
local function hvezdy(s: Scena, misto: Vector3, pocet: number, velikost: number)
	for _, barva in s.barvy do
		vypustit(misto, {
			barva = barva,
			barva2 = BILA,
			pocet = pocet,
			velikost = velikost,
			rychlost = NumberRange.new(9, 20),
			zivot = NumberRange.new(0.6, 1.2),
			rozptyl = 180,
			tiha = 18,
		})
	end
	vypustit(misto, {
		barva = ZLATA,
		barva2 = BILA,
		pocet = math.ceil(pocet * 0.6),
		velikost = velikost * 0.8,
		rychlost = NumberRange.new(6, 14),
		zivot = NumberRange.new(0.7, 1.3),
		rozptyl = 60,
		tiha = 10,
	})
end

local function zvuk(s: Scena, jmeno: string)
	if s.slysim then
		Zvuky.hrat(jmeno)
	end
end

-- Skutecny mazlicek ve vybehu (server ho stavi po zprave Stav, muze dorazit az behem sceny)
local function skutecny(s: Scena): Model?
	local slozka = s.obsah:FindFirstChild("Habitat_" .. s.z.habitat)
	local model = slozka and slozka:FindFirstChild("Tvor_" .. s.z.tvor)
	-- Model, ktery jeste nedorazil cely, se nebere: do te doby ho schovava Prochazka a pak by ho odkryla
	return if model and model:IsA("Model") and Prochazka.uplny(model) then model else nil
end

local function ukazatSkutecneho(s: Scena)
	for _, dil in s.skryteDily do
		dil.LocalTransparencyModifier = 0
	end
	for _, stitek in s.skryteStitky do
		stitek.Enabled = true
	end
	s.skryteDily = {}
	s.skryteStitky = {}
	s.skryty = nil
end

-- Do dopadu je skutecny mazlicek mistne pruhledny, at ve vybehu nestoji driv, nez tam mlade doleti
local function skrytSkutecneho(s: Scena)
	local model = skutecny(s)
	if not model or model == s.skryty then
		return
	end
	ukazatSkutecneho(s) -- server model vymenil: stary uz neexistuje, seznam zacina znovu
	s.skryty = model
	for _, prvek in model:GetDescendants() do
		if prvek:IsA("BasePart") then
			prvek.LocalTransparencyModifier = 1
			table.insert(s.skryteDily, prvek)
		elseif prvek:IsA("BillboardGui") and prvek.Enabled then
			prvek.Enabled = false
			table.insert(s.skryteStitky, prvek)
		end
	end
end

-- Kam mlade leti: ke skutecnemu mazlickovi, jinak na podlahu vybehu
local function cil(s: Scena): Vector3?
	local model = skutecny(s)
	if model then
		return model:GetPivot().Position
	end
	local slozka = s.obsah:FindFirstChild("Habitat_" .. s.z.habitat)
	local podlaha = slozka and slozka:GetAttribute("Podlaha")
	return if typeof(podlaha) == "CFrame" then podlaha.Position else nil
end

-- Odkud se kamera diva na dopad do vybehu: nad vezi, kousek pred ni smerem k cili; k dalekemu vybehu
-- leti za mladetem a zastavi ODSTUP pred nim. Je vys nez vez, stromy i terasy, takze vybeh na rovine,
-- na terase i na dalsim ostrove nic nezakryva.
local function nadVezi(s: Scena): Vector3
	local vez = s.povrch.Position
	local kam = cil(s) or (s.misto.Position + s.smer * 12)
	local vodorovne = Vector3.new(kam.X - vez.X, 0, kam.Z - vez.Z)
	local smer = if vodorovne.Magnitude > 1 then vodorovne.Unit else s.smer
	local pred = math.max(PRED_VEZ, vodorovne.Magnitude - ODSTUP)
	return vez + smer * pred + Vector3.new(0, math.max(NAD_VEZI, kam.Y - vez.Y + NAD_VYBEHEM), 0)
end

-- Jmeno, vzacnost a u noveho druhu "New!" nad mladetem
local function postavitStitek(s: Scena, misto: Vector3): Part
	local dil = Sceny.kotva(s.slozka, "HatchEffect", misto)
	local vzacnost = Krizeni.popis(s.druh.id)
	local tabule = Instance.new("BillboardGui")
	tabule.Name = "Label"
	tabule.Size = UDim2.fromScale(7.5, if s.z.novy then 3.6 else 2.6)
	tabule.StudsOffsetWorldSpace = Vector3.new(0, if s.z.novy then 1.8 else 1.3, 0)
	tabule.LightInfluence = 0
	tabule.MaxDistance = DOHLED
	tabule.Adornee = dil
	tabule:SetAttribute("Jmeno", s.druh.jmeno)
	tabule:SetAttribute("Vzacnost", vzacnost.jmeno)
	tabule:SetAttribute("Novy", s.z.novy)
	local obsah = Instance.new("Frame")
	obsah.Name = "Rows"
	obsah.BackgroundTransparency = 1
	obsah.Size = UDim2.fromScale(1, 1)
	obsah.Parent = tabule
	local mera = Instance.new("UIScale")
	mera.Scale = 0.2
	mera.Parent = obsah
	local function radek(jmeno: string, text: string, barva: Color3, y: number, vyska: number): TextLabel
		local napis = Instance.new("TextLabel")
		napis.Name = jmeno
		napis.BackgroundTransparency = 1
		napis.Position = UDim2.fromScale(0, y)
		napis.Size = UDim2.fromScale(1, vyska)
		napis.FontFace = FONT
		napis.TextScaled = true
		napis.Text = text
		napis.TextColor3 = barva
		napis.TextStrokeColor3 = TMAVA
		napis.TextStrokeTransparency = 0
		napis.Parent = obsah
		return napis
	end
	-- Vzacnost je barevna karticka s tmavym obrysem
	local function karticka(y: number, vyska: number)
		local ram = Instance.new("Frame")
		ram.Name = "RarityPlate"
		ram.AnchorPoint = Vector2.new(0.5, 0)
		ram.Position = UDim2.fromScale(0.5, y + vyska * 0.08)
		ram.Size = UDim2.fromScale(0.5, vyska * 0.84)
		ram.BackgroundColor3 = vzacnost.barva
		ram.Parent = obsah
		local roh = Instance.new("UICorner")
		roh.CornerRadius = UDim.new(0.4, 0)
		roh.Parent = ram
		local okraj = Instance.new("UIStroke")
		okraj.Color = TMAVA
		okraj.Thickness = 3
		okraj.Parent = ram
		local napis = radek("Rarity", vzacnost.jmeno, BILA, 0.12, 0.76)
		napis.Parent = ram
	end
	if s.z.novy then
		local novy = radek("New", Texty.NOVY_DRUH, ZLATA, 0, 0.3)
		novy.Rotation = -5
		local tep = Instance.new("UIScale")
		tep.Parent = novy
		TweenService:Create(tep, TweenInfo.new(0.32, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.16 }):Play()
		radek("Species", s.druh.jmeno, BILA, 0.3, 0.42)
		karticka(0.73, 0.27)
	else
		radek("Species", s.druh.jmeno, BILA, 0, 0.6)
		karticka(0.62, 0.38)
	end
	tabule.Parent = dil
	TweenService:Create(mera, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	return dil
end

-- Kousek skorapky odleti od vejce (dal ho vede krok). sila nasobi rychlost.
local function odletet(s: Scena, dil: BasePart, stred: Vector3, sila: number)
	local ven_ = dil.Position - stred
	local smer = if ven_.Magnitude > 0.05 then ven_.Unit else Vector3.yAxis
	local mocnina = math.sqrt(s.meritko) * sila
	local v = Vector3.new(smer.X, smer.Y * 0.6, smer.Z) * nahoda:NextNumber(9, 17) * mocnina + Vector3.new(0, nahoda:NextNumber(7, 15) * mocnina, 0)
	-- Ke kamere skorapka neleti: kus tesne pred objektivem by zakryl mlade. Co mirilo dopredu, odleti do stran.
	local dopredu = v:Dot(s.smer)
	if dopredu > 0 then
		v -= s.smer * dopredu * 1.3
	end
	dil.Parent = s.slozka
	table.insert(s.strepy, {
		dil = dil,
		kdy = s.cas,
		odkud = dil.CFrame,
		v = v,
		osa = Vector3.new(nahoda:NextNumber(-1, 1), nahoda:NextNumber(-1, 1), nahoda:NextNumber(0.1, 1)).Unit,
		toceni = nahoda:NextNumber(4, 11),
		velikost = dil.Size,
	})
end

-- Pri prasklinach odpadnou drobne kousky (skvrny, zubky, znaky zivlu), pri posledni i spicka
local function odloupnout(s: Scena, vejce: Model, kolik: number, spicka: boolean)
	local stred = (s.misto * CFrame.new(0, s.vyska * 0.45, 0)).Position
	local kousky: { BasePart } = {}
	for _, dil in vejce:GetChildren() do
		if not dil:IsA("BasePart") or dil.Name == "Shell" or dil.Name == "Crack" then
			continue
		elseif dil.Position.Y > s.misto.Y + s.vyska * 0.93 then
			if spicka then
				odletet(s, dil, stred, 0.8)
			end
		else
			table.insert(kousky, dil)
		end
	end
	for _ = 1, math.min(kolik, #kousky) do
		odletet(s, table.remove(kousky, nahoda:NextInteger(1, #kousky)) :: BasePart, stred, 0.6)
	end
	vypustit(stred + Vector3.new(0, s.vyska * 0.3, 0), {
		barva = Color3.fromRGB(255, 250, 214),
		barva2 = BILA,
		pocet = 5 + kolik * 2,
		velikost = 0.5 * math.sqrt(s.meritko),
		rychlost = NumberRange.new(6, 12),
		zivot = NumberRange.new(0.3, 0.6),
		rozptyl = 180,
		tiha = 14,
	})
end

-- Zaber na mlade po vybuchu: podle jeho skutecne velikosti zabere skoro pulku vysky obrazu a sedi nad
-- stredem. Dolni tretina zustane volna pro jmeno a vzacnost (Sceny.napsat), oblicej nic nezakryva.
local function predstaveni(s: Scena, velikost: Vector3)
	local kamera = workspace.CurrentCamera
	local okno = if kamera then kamera.ViewportSize else Vector2.new(16, 9)
	local pomer = math.max(okno.X, 1) / math.max(okno.Y, 1)
	local sirka = math.max(velikost.X, velikost.Z)
	local zaber = math.max(velikost.Y / 0.46, sirka / (0.62 * pomer), 5.6)
	local dal = math.max(zaber / (2 * math.tan(math.rad(POLE_MLADE / 2))), PRED_HNIZDEM)
	local stred = s.misto.Position + Vector3.new(0, NAD_HNIZDEM + velikost.Y * 0.5, 0)
	local kam = stred - Vector3.new(0, 0.11 * zaber, 0)
	s.kam2 = kam
	s.pohled2 = CFrame.lookAt(kam + s.smer * dal + Vector3.new(0, dal * SKLON, 0), kam)
end

-- Skorapka se rozleti: kazdy dil vejce dostane rychlost od stredu ven a dal ho vede krok()
local function rozbit(s: Scena)
	local vejce = s.vejce
	if not vejce then
		return
	end
	local stred = (vejce:GetPivot() * CFrame.new(0, s.vyska * 0.45, 0)).Position
	for _, dil in vejce:GetDescendants() do
		if not dil:IsA("BasePart") then
			continue
		end
		-- Praskliny zmizi hned, at ve vzduchu nezustanou svitit cary
		if dil.Name == "Crack" then
			dil.Transparency = 1
			continue
		end
		odletet(s, dil, stred, 1)
	end
	-- Zablesk: svitiva koule, ktera se rychle nafoukne a zmizi
	local zablesk = Instance.new("Part")
	zablesk.Name = "Flash"
	zablesk.Shape = Enum.PartType.Ball
	zablesk.Anchored = true
	zablesk.CanCollide = false
	zablesk.CanQuery = false
	zablesk.CanTouch = false
	zablesk.CastShadow = false
	zablesk.Material = Enum.Material.Neon
	zablesk.Color = Color3.fromRGB(255, 250, 220)
	zablesk.Transparency = 0.15
	zablesk.Size = Vector3.one * s.vyska * 0.5
	zablesk.Position = stred
	zablesk.Parent = s.slozka
	TweenService:Create(zablesk, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * s.vyska * 1.5,
		Transparency = 1,
	}):Play()
	Debris:AddItem(zablesk, 0.3)
	hvezdy(s, stred, 14 + 4 * s.vzacnost, 1.1 * math.sqrt(s.meritko))
	zvuk(s, "lihnuti")
	Sceny.otrast(s.film, 0.25 + 0.08 * s.vzacnost)
	local popis = Krizeni.popis(s.druh.id)
	if s.vzacnost >= 3 then
		Sceny.sloup(s.slozka, s.misto.Position, s.vyska * 0.9, 34, popis.barva, if s.vzacnost == 4 then 1.3 else 0.8)
		zvuk(s, if s.vzacnost == 4 then "ostrov" else "level")
	end
	-- Majiteli se obraz na okamzik rozzari
	Sceny.zablesk(s.film, 0.65, 0.4)
	local svetlo = s.svetlo
	if svetlo then
		svetlo.Color = if s.vzacnost >= 2 then popis.barva else svetlo.Color
		svetlo.Brightness = 6
		TweenService:Create(svetlo, TweenInfo.new(0.8), { Brightness = 1.2 }):Play()
	end

	-- Mlade: stavi se v pocatku a kazdy snimek se usadi na misto
	local mlade = StudsPets.create(s.druh.id, CFrame.new(), KROK_MLADETE, StudsPets.MLADE)
	if mlade then
		mlade.Name = "Hatchling"
		s.vyskaMladete = mlade:GetExtentsSize().Y
		s.figurka = Pohyb.figurka(mlade)
		-- Na hlave mu zustane kousek skorapky
		local hlava = mlade:FindFirstChild("Head")
		local temeno = mlade:FindFirstChild("Crown")
		local hladky = mlade:GetAttribute("Hladky") == true
		if hlava and hlava:IsA("BasePart") and (hladky or (temeno and temeno:IsA("BasePart"))) then
			local prvni = Druhy.BARVY_ELEMENTU[s.druh.elementy[1]]
			-- Hladka hlava ma v sobe i usi a chocholku: temeno lebky odhadne podle jeji hloubky
			local vrch, a = Vector3.new(0, math.min(0.88 * hlava.Size.Z - hlava.Size.Y / 2, hlava.Size.Y / 2), 0), 0.6 * hlava.Size.Z
			if not hladky then
				local t = temeno :: BasePart
				vrch, a = hlava.CFrame:PointToObjectSpace(t.Position) + Vector3.new(0, t.Size.Y / 2, 0), t.Size.X
			end
			local h = KROK_MLADETE
			for _, d in {
				{ Vector3.new(a * 0.84, h * 1.3, a * 0.6), vrch + Vector3.new(0, h * 0.65, 0), prvni:Lerp(BILA, 0.25) },
				{ Vector3.new(a * 0.6, h * 1.3, a * 0.8), vrch + Vector3.new(0, h * 0.7, 0), prvni:Lerp(BILA, 0.25) },
				{ Vector3.new(a * 0.42, h * 1, a * 0.42), vrch + Vector3.new(0, h * 1.8, 0), prvni:Lerp(BILA, 0.45) },
			} :: { { any } } do
				local kus = Studs.dil(s.slozka, "ShellCap", hlava.CFrame, d[1], d[3])
				kus.CanCollide = false
				kus.CanQuery = false
				kus.CanTouch = false
				table.insert(s.cepicka, { dil = kus, velikost = d[1], misto = CFrame.new(d[2]) * CFrame.Angles(0, 0, 0.12) })
			end
		end
		mlade:ScaleTo(0.3)
		mlade:PivotTo(s.misto)
		mlade.Parent = s.slozka
		s.mlade = mlade
		predstaveni(s, mlade:GetExtentsSize() * (VELKE / 0.3))
	end

	-- Paprsky za mladetem v barve vzacnosti
	for i = 1, PAPRSKU[s.vzacnost] do
		local dil = Sceny.kotva(s.slozka, "Ray", s.misto.Position)
		dil.CastShadow = false
		dil.Material = Enum.Material.Neon
		dil.Color = if i % 2 == 0 then BILA else popis.barva
		dil.Transparency = 1
		table.insert(s.paprsky, { dil = dil, uhel = i / PAPRSKU[s.vzacnost] * 2 * math.pi, delka = if i % 2 == 0 then 1.7 else 2.6, sirka = if i % 2 == 0 then 0.22 else 0.4 })
	end
end

-- Nalada mladete po vybuchu (dt sekund od vybuchu), s prechodem mezi kousky
local function pozaMladete(s: Scena, dt: number): Pohyb.Poza
	for i = #s.kousky, 1, -1 do
		local k = s.kousky[i]
		if dt >= k.od then
			local p = Pohyb.nalada(k.nalada, dt - k.od)
			local u = (dt - k.od) / 0.16
			local minuly = s.kousky[i - 1]
			if minuly and u < 1 then
				p = Pohyb.mezi(Pohyb.nalada(minuly.nalada, dt - minuly.od), p, u)
			end
			return p
		end
	end
	return Pohyb.nalada("leti", dt)
end

local function zahoditCepicku(s: Scena, leti: boolean)
	local stred = s.posledni
	for _, c in s.cepicka do
		if leti then
			odletet(s, c.dil, stred, 0.75)
		else
			c.dil:Destroy()
		end
	end
	table.clear(s.cepicka)
end

-- Dopad ve vybehu: hvezdy u mazlicka a skutecny mazlicek je zase videt
local function dopadnout(s: Scena)
	if s.dopadlo then
		return
	end
	s.dopadlo = true
	ukazatSkutecneho(s)
	zahoditCepicku(s, false)
	local kde = cil(s)
	if kde then
		hvezdy(s, kde + Vector3.new(0, 1, 0), 9, 0.9)
		Prochazka.oslava(kde, 14, 1.6) -- novy i jeho sousede
	end
	local mlade = s.mlade
	if mlade then
		s.mlade = nil
		mlade:Destroy()
	end
	local stitek = s.stitek
	if stitek then
		s.stitek = nil
		stitek:Destroy()
	end
end

-- Konec sceny (dobehla, hrac ji preskocil, nebo ji nahradilo dalsi lihnuti)
local function ukoncit(s: Scena)
	if scena ~= s then
		return
	end
	scena = nil
	RunService:UnbindFromRenderStep(JMENO_KROKU)
	if not s.vybuchlo then
		-- Preskoceno pred vybuchem: zvuk a hvezdy u hnizda zazni aspon jednou
		s.vybuchlo = true
		hvezdy(s, (s.misto * CFrame.new(0, s.vyska * 0.45, 0)).Position, 12, 1)
		zvuk(s, "lihnuti")
	end
	dopadnout(s)
	s.slozka:Destroy()
	Sceny.konecFilmu(s.film)
end

local function krok(dt: number)
	local s = scena
	if not s then
		return
	end
	local t = ubehlo(s, math.min(dt, 0.1))
	if t >= s.casy.konec or not s.obsah:IsDescendantOf(workspace) then
		ukoncit(s)
		return
	end
	if not s.dopadlo then
		skrytSkutecneho(s)
	end

	local VYBUCH, ODLET, DOPAD = s.casy.vybuch, s.casy.odlet, s.casy.dopad

	-- Vejce: ticho, tuknuti a dozneni; kazde dalsi je silnejsi a tesne pred vybuchem se trese porad
	local vejce = s.vejce
	if vejce and not s.vybuchlo then
		for i, kdy in s.casy.praskliny do
			if t >= kdy and s.stupen < i then
				s.stupen = i
				vejce:PivotTo(s.misto)
				Vajicko.praskliny(vejce, s.misto, s.meritko, i)
				zvuk(s, "prasklina")
				odloupnout(s, vejce, i + 1, i == #s.casy.praskliny)
				Sceny.otrast(s.film, 0.05 * i)
				if i == #s.casy.praskliny and s.vzacnost >= 2 then
					-- Prozradi, co je uvnitr
					local barva = Krizeni.popis(s.druh.id).barva
					for _, dil in vejce:GetChildren() do
						if dil:IsA("BasePart") and dil.Name == "Crack" then
							dil.Color = barva
						end
					end
					if s.svetlo then
						s.svetlo.Color = barva
					end
				end
			end
		end
		local naraz, skok = 0, 0
		for i, kdy in s.casy.praskliny do
			local u = t - kdy
			if u > 0 then
				naraz += (0.7 + 0.3 * i) * math.exp(-u * 6)
				if u < 0.2 then
					skok = math.sin(u / 0.2 * math.pi) * (0.22 + 0.16 * i) * s.meritko
				end
			end
		end
		local zaver = math.clamp((t - (VYBUCH - 0.32)) / 0.32, 0, 1)
		local sila = 0.03 + 0.14 * math.min(naraz, 1.5) + 0.14 * zaver
		if s.vzacnost == 4 then
			-- Epic se pred vybuchem vznese nad hnizdo
			skok += 1.4 * Sceny.hladce((t - 1.75) / 0.7) * s.meritko
		end
		if zaver > 0 then
			vejce:ScaleTo(1 + 0.14 * zaver * zaver)
		end
		local svetlo = s.svetlo
		if svetlo then
			svetlo.Brightness = s.stupen * 1.1 + 0.8 * math.min(naraz, 1.5) + 3 * zaver
		end
		vejce:PivotTo(s.misto * CFrame.new(0, skok, 0) * CFrame.Angles(sila * math.sin(t * 34), 0, sila * 0.8 * math.sin(t * 27 + 1)))
	end
	if t >= VYBUCH and not s.vybuchlo then
		s.vybuchlo = true
		rozbit(s)
	end

	-- Skorapka leti, toci se a ke konci se zmensi do ztracena
	for i = #s.strepy, 1, -1 do
		local strep = s.strepy[i]
		local od = t - strep.kdy
		if od >= STREPY then
			strep.dil:Destroy()
			table.remove(s.strepy, i)
		else
			local zbyva = 1 - math.clamp((od - STREPY * 0.5) / (STREPY * 0.5), 0, 1)
			strep.dil.CFrame = (strep.odkud + strep.v * od + Vector3.new(0, -0.5 * TIHA * od * od, 0)) * CFrame.fromAxisAngle(strep.osa, strep.toceni * od)
			if zbyva < 1 then
				strep.dil.Size = strep.velikost * math.max(zbyva, 0.02)
				strep.dil.Transparency = 1 - zbyva
			end
		end
	end

	-- Mlade: vyskoci z hnizda, pohupuje se a pak odleti obloukem do vybehu
	local mlade = s.mlade
	if mlade then
		local kde: Vector3
		local mera = VELKE
		local smer = s.smer
		local poza: Pohyb.Poza
		local toceni = CFrame.identity
		if t < ODLET then
			local dt = t - VYBUCH
			mera = 0.3 + (VELKE - 0.3) * pruzne(dt / 0.35)
			local trva = VYSKOK[s.vzacnost]
			local u = math.clamp(dt / trva, 0, 1)
			local vyskok = 0
			if u < 1 then
				local vrch = math.min(s.vyska * 0.42, 2.2)
				if s.vzacnost == 4 then
					-- Vznese se, dvakrat se pomalu otoci a prudce dopadne
					vyskok = if u < 0.86 then vrch * 1.15 * Sceny.hladce(u / 0.5) else vrch * 1.15 * (1 - ((u - 0.86) / 0.14) ^ 2)
					toceni = CFrame.Angles(0, 4 * math.pi * ven(u / 0.84), 0)
				else
					vyskok = 4 * u * (1 - u) * vrch * (if s.vzacnost == 3 then 1.3 else 1)
					if s.vzacnost == 3 then
						local stred = CFrame.new(0, s.vyskaMladete * mera * 0.5, 0)
						toceni = stred * CFrame.Angles(2 * math.pi * Sceny.hladce(u), 0, 0) * stred:Inverse()
					elseif s.vzacnost == 2 then
						toceni = CFrame.Angles(0, 2 * math.pi * Sceny.hladce(u), 0)
					end
				end
			elseif not s.dopadlDolu then
				s.dopadlDolu = true
				local silne = s.vzacnost >= 3
				Sceny.otrast(s.film, if s.vzacnost == 4 then 0.6 elseif silne then 0.25 else 0)
				vypustit(s.misto.Position + Vector3.new(0, NAD_HNIZDEM + 0.3, 0), {
					barva = if silne then Krizeni.popis(s.druh.id).barva else BILA,
					barva2 = BILA,
					pocet = if silne then 30 else 10,
					velikost = if silne then 1 else 0.6,
					rychlost = if silne then NumberRange.new(16, 20) else NumberRange.new(6, 9),
					zivot = NumberRange.new(0.4, 0.6),
					rozptyl = 0,
					tiha = 0,
					brzda = 3,
					kolem = true,
				})
			end
			poza = pozaMladete(s, dt)
			local posledni = s.kousky[#s.kousky]
			if u >= 1 and posledni.nalada == "radost" and dt >= posledni.od then
				vyskok = math.abs(math.sin((dt - posledni.od) * 8)) * 0.6
			end
			-- Pri otrepani mu skorapka odleti z hlavy
			for _, k in s.kousky do
				if k.nalada == "otrepe" and dt >= k.od + 0.3 and #s.cepicka > 0 then
					zahoditCepicku(s, true)
				end
			end
			s.vyskok = vyskok
			kde = s.misto.Position + Vector3.new(0, vyskok + NAD_HNIZDEM * ven(dt / 0.3), 0)
		else
			local u = math.clamp((t - ODLET) / (DOPAD - ODLET), 0, 1)
			poza = Pohyb.nalada("leti", t - ODLET)
			toceni = CFrame.Angles(0.35 * math.cos(u * math.pi), 0, 0) -- nahoru, pak stremhlav dolu
			local odkud = s.misto.Position + Vector3.new(0, NAD_HNIZDEM, 0)
			local kam = cil(s) or (odkud + s.smer * 12 - Vector3.new(0, s.vyska * 2, 0))
			local oblouk = math.max(5, (kam - odkud).Magnitude * 0.22)
			kde = odkud:Lerp(kam, u) + Vector3.new(0, oblouk * 4 * u * (1 - u), 0)
			mera = VELKE + (1 - VELKE) * ven(u)
			local vodorovne = Vector3.new(kam.X - odkud.X, 0, kam.Z - odkud.Z)
			if vodorovne.Magnitude > 0.5 then
				smer = vodorovne.Unit
			end
			if u >= 1 then
				s.posledni = kde
				dopadnout(s)
			end
		end
		if s.mlade then
			s.posledni = kde
			if mera ~= s.mera then
				s.mera = mera
				mlade:ScaleTo(mera)
				for _, c in s.cepicka do
					c.dil.Size = c.velikost * mera
				end
			end
			local koren = CFrame.lookAt(kde, kde + smer) * toceni
			if s.figurka then
				Pohyb.poza(s.figurka, koren, poza)
			else
				mlade:PivotTo(koren)
			end
			local hlava = mlade:FindFirstChild("Head")
			if hlava and hlava:IsA("BasePart") then
				for _, c in s.cepicka do
					c.dil.CFrame = hlava.CFrame * (c.misto.Rotation + c.misto.Position * mera)
				end
			end
			-- U vzacnych pockaji jmena, az mlade dopadne
			if t >= VYBUCH + (if s.vzacnost >= 3 then VYSKOK[s.vzacnost] else 0.12) and not s.predstaveno then
				s.predstaveno = true
				if s.film then
					local vzacnost = Krizeni.popis(s.druh.id)
					Sceny.napsat(s.film, {
						maly = if s.z.novy then Texty.NOVY_DRUH else nil,
						velky = s.druh.jmeno,
						stitek = { text = vzacnost.jmeno, barva = vzacnost.barva },
					})
				else
					s.stitek = postavitStitek(s, kde)
				end
			end
			if t >= ODLET and s.film then
				Sceny.skrytTitulek(s.film)
			end
			local stitek = s.stitek
			if stitek then
				stitek.Position = kde + Vector3.new(0, s.vyskaMladete * mera + 0.3, 0)
			end
		end
	end

	-- Paprsky: rozevrou se, pomalu se toci a pri odletu zhasnou
	if #s.paprsky > 0 then
		local dt = t - VYBUCH
		local sila = pruzne(dt / 0.4) * (1 - math.clamp((t - ODLET) / 0.25, 0, 1))
		local stred = s.misto.Position + Vector3.new(0, NAD_HNIZDEM + s.vyskaMladete * VELKE * 0.5, 0)
		local osa = CFrame.lookAt(stred, stred + s.smer)
		for _, p in s.paprsky do
			local delka = math.max(0.05, p.delka * sila * (1 + 0.12 * math.sin(t * 5 + p.uhel * 3)))
			p.dil.Transparency = if sila < 0.03 then 1 else 0.4
			p.dil.Size = Vector3.new(p.sirka, delka, 0.1)
			p.dil.CFrame = osa * CFrame.Angles(0, 0, p.uhel + t * 0.7) * CFrame.new(0, 1.6 + delka / 2, 1.8)
		end
	end
end

-- Kamera majitele (vede ji Sceny.film): u vejce se pomalu priblizuje, po vybuchu najede na mlade a kousek
-- ho obejde, za letu se zvedne nad vez a otaci se za nim
local function zaber(s: Scena): (CFrame, number, Vector3)
	local t = s.cas
	local VYBUCH, ODLET, DOPAD = s.casy.vybuch, s.casy.odlet, s.casy.dopad
	local uVejce = s.pohled1 * CFrame.new(0, 0, -1.1 * s.meritko * Sceny.hladce(t / VYBUCH))
	if t < VYBUCH then
		return uVejce, POLE, s.misto.Position
	elseif t < ODLET then
		local u = ven((t - VYBUCH) / 0.5)
		local stred = CFrame.new(s.kam2)
		local obejit = CFrame.Angles(0, math.rad(-7 + 14 * (t - VYBUCH) / (ODLET - VYBUCH)), 0)
		local bliz = stred * obejit * stred:Inverse() * s.pohled2 + Vector3.new(0, s.vyskok * 0.75, 0)
		s.odletKamery = bliz.Position
		return uVejce:Lerp(bliz, u), POLE + (POLE_MLADE - POLE) * u, s.kam2
	end
	local u = math.clamp((t - ODLET) / (DOPAD - ODLET), 0, 1)
	local nad = s.pohled3
	if not nad then
		nad = nadVezi(s)
		s.pohled3 = nad
	end
	local kde = s.odletKamery:Lerp(nad :: Vector3, Sceny.hladce(u)) + Vector3.new(0, PRES_HNIZDO * 4 * u * (1 - u), 0)
	return CFrame.lookAt(kde, s.kam2:Lerp(s.posledni, ven(u))), POLE_MLADE + (POLE - POLE_MLADE) * ven(u), s.posledni
end

-- Chyba uprostred sceny nesmi hraci nechat zabranou kameru
local function bezpecnyKrok(dt: number)
	local ok, chyba = pcall(krok, dt)
	if ok then
		return
	end
	warn("[Lihnuti]", chyba)
	local s = scena
	if s and not pcall(ukoncit, s) then
		scena = nil
		RunService:UnbindFromRenderStep(JMENO_KROKU)
		s.slozka:Destroy()
		Sceny.konecFilmu(s.film)
	end
end

-- Zalozni podoba, kdyz vez neni videt: aspon zvuk a hvezdy u noveho mazlicka
local function bezSceny(z: Zprava, druh: Druhy.Druh, obsah: Instance?)
	if z.majitel ~= hrac.UserId then
		return
	end
	RychleLihnuti.ohlasit(druh)
	Zvuky.hrat("lihnuti")
	task.spawn(function()
		local konec = os.clock() + 2
		while os.clock() < konec do
			local slozka = obsah and obsah:FindFirstChild("Habitat_" .. z.habitat)
			local model = slozka and slozka:FindFirstChild("Tvor_" .. z.tvor)
			if model and model:IsA("Model") then
				for _, zivel in druh.elementy do
					vypustit(model:GetPivot().Position + Vector3.new(0, 1, 0), {
						barva = Druhy.BARVY_ELEMENTU[zivel],
						pocet = 12,
						velikost = 1,
						rychlost = NumberRange.new(10, 20),
						zivot = NumberRange.new(0.7, 1.3),
						rozptyl = 180,
						tiha = 22,
					})
				end
				return
			end
			task.wait(0.15)
		end
	end)
end

local function zacit(z: Zprava)
	local druh = Druhy.najit(z.druh)
	if not druh then
		return
	end
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. z.ostrov)
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local vez = obsah and obsah:FindFirstChild("Lihen")
	local povrch = vez and vez:GetAttribute("Povrch")
	local kamera = workspace.CurrentCamera
	if not obsah or not vez or typeof(povrch) ~= "CFrame" or not kamera then
		bezSceny(z, druh, obsah)
		return
	end
	local moje = z.majitel == hrac.UserId
	local daleko = (povrch.Position - kamera.CFrame.Position).Magnitude
	if not moje and daleko > DOHLED then
		return
	end
	-- Majitel v pristavu nebo na navsteve: kamera mu k vezi neodleti (bylo to 310 studu od postavy),
	-- zustane zvuk a hvezdy u noveho mazlicka
	local kde = hrac:GetAttribute("NaOstrove")
	if moje and typeof(kde) == "number" and kde ~= z.ostrov then
		bezSceny(z, druh, obsah)
		return
	end
	if moje and not z.novy then
		RychleLihnuti.spustit(z, druh, obsah, vez, povrch)
		return
	end
	local stara = scena
	if stara then
		ukoncit(stara) -- dve lihnuti tesne po sobe: prvni scena skonci hned
	end

	local mistoVejce, meritko = Hrad.vejce(z.hnizdo)
	local misto = povrch * mistoVejce
	local vyska = Vajicko.VYSKA * meritko
	local slozka = Instance.new("Folder")
	slozka.Name = JMENO_SLOZKY
	slozka.Parent = workspace

	-- Vejce ze serveru zmizi s prestavbou veze; do te doby ho mistne schovame a kolebe se nase kopie
	local stare = vez:FindFirstChild("Vejce_" .. z.hnizdo)
	if stare then
		for _, dil in stare:GetDescendants() do
			if dil:IsA("BasePart") then
				dil.LocalTransparencyModifier = 1
			end
		end
	end
	local vejce = Vajicko.postavit(druh, misto, meritko)
	vejce.Parent = slozka

	local barvy: { Color3 } = {}
	for _, zivel in druh.elementy do
		local barva = Druhy.BARVY_ELEMENTU[zivel]
		if not table.find(barvy, barva) then
			table.insert(barvy, barva)
		end
	end

	-- Kamera stoji pred vezi (brana je na -Z), u bocnich hnizd na vnejsi strane, a diva se mirne shora
	local stranou = if z.hnizdo == 2 then -0.55 elseif z.hnizdo == 3 then 0.55 else 0.3
	local dopredu = (povrch * CFrame.Angles(0, -stranou, 0)):VectorToWorldSpace(Vector3.new(0, 0, -1))
	local dal1 = vyska * 2.3 / (2 * math.tan(math.rad(POLE / 2)))
	local stredVejce = misto.Position + Vector3.new(0, vyska * 0.5, 0)

	-- Program sceny podle vzacnosti. Znamy druh se predstavi kratceji.
	local vzacnost = math.clamp(Krizeni.stupen(druh.id), 1, #VYBUCH)
	local kousky: { Kousek } = {}
	local ukaz = VYSKOK[vzacnost]
	for i, k in KUSY[vzacnost] do
		if z.novy or vzacnost >= 3 or i < 3 then
			table.insert(kousky, { od = ukaz, nalada = k[1] })
			ukaz += k[2]
		end
	end
	local vybuch = VYBUCH[vzacnost]
	local casy: Casy = {
		praskliny = { vybuch * 0.24, vybuch * 0.53, vybuch * 0.78 },
		vybuch = vybuch,
		odlet = vybuch + ukaz,
		dopad = vybuch + ukaz + LET,
		konec = vybuch + ukaz + LET + 0.45,
	}
	-- Svetlo uvnitr vejce, sili s prasklinami
	local zdroj = Sceny.kotva(slozka, "Glow", misto.Position + dopredu * vyska * 0.55 + Vector3.new(0, vyska * 0.6, 0))
	local svetlo = Instance.new("PointLight")
	svetlo.Color = Color3.fromRGB(255, 240, 190)
	svetlo.Range = 14
	svetlo.Brightness = 0
	svetlo.Parent = zdroj

	local s: Scena = {
		z = z,
		druh = druh,
		cas = 0,
		moje = moje,
		slysim = moje or daleko <= SLYSET,
		obsah = obsah,
		slozka = slozka,
		misto = misto,
		meritko = meritko,
		vyska = vyska,
		vejce = vejce,
		stupen = 0,
		vzacnost = vzacnost,
		casy = casy,
		kousky = kousky,
		svetlo = svetlo,
		figurka = nil,
		mera = 0,
		cepicka = {},
		paprsky = {},
		dopadlDolu = false,
		vyskok = 0,
		vybuchlo = false,
		strepy = {},
		mlade = nil,
		vyskaMladete = 1.4,
		predstaveno = false,
		stitek = nil,
		smer = dopredu,
		posledni = misto.Position,
		dopadlo = false,
		skryty = nil,
		skryteDily = {},
		skryteStitky = {},
		barvy = barvy,
		pohled1 = CFrame.lookAt(stredVejce + dopredu * dal1 + Vector3.new(0, dal1 * SKLON, 0), stredVejce),
		pohled2 = CFrame.identity, -- doplni predstaveni() podle velikosti mladete
		kam2 = stredVejce,
		odletKamery = stredVejce + dopredu * dal1,
		povrch = povrch,
		pohled3 = nil,
		film = nil,
	}
	-- Kdyby se mlade nepodarilo postavit, zustane kamera u hnizda
	s.pohled2 = s.pohled1
	scena = s
	if moje then
		s.film = Sceny.film({
			jmeno = "HatchScene",
			vaha = 5,
			vynutit = true, -- vejce se lihne i z Build, ktere se teprve zavira
			atribut = "HatchSceneSpeed",
			nejdele = casy.konec + 2,
			najezd = math.clamp((kamera.CFrame.Position - s.pohled1.Position).Magnitude / NAJEZD_RYCHLE, NAJEZD, NAJEZD_NEJVIC),
			ostrost = 14,
			zaber = function()
				return zaber(s)
			end,
			konec = function()
				ukoncit(s)
			end,
		})
		if scena ~= s then
			return
		end
	end
	-- Pred kamerou filmu (Camera + 3), at zaber zna polohu mladete z tehoz snimku
	RunService:BindToRenderStep(JMENO_KROKU, Enum.RenderPriority.Camera.Value + 2, bezpecnyKrok)
end

function Lihnuti.start()
	Sit.zprava("Lihnuti").OnClientEvent:Connect(function(z: Zprava)
		if
			typeof(z) ~= "table"
			or typeof(z.majitel) ~= "number"
			or typeof(z.ostrov) ~= "number"
			or typeof(z.hnizdo) ~= "number"
			or typeof(z.druh) ~= "string"
			or typeof(z.habitat) ~= "number"
			or typeof(z.tvor) ~= "number"
			or typeof(z.novy) ~= "boolean"
		then
			return
		end
		zacit(z)
	end)
end

return Lihnuti
