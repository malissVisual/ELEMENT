--!strict
-- Lihnuti jako udalost (zadani autora 20. 12.: "otevres menu a nechas ho hatchovat"). Kdyz server
-- vylihne vejce (Systems/Tvorove), posle vsem zpravu Lihnuti a klient u veze prehraje kratkou scenu:
--   0,00 s  vejce v hnizde se rozkolebe, majiteli se kamera podiva na hnizdo
--   0,25 s  svetle praskliny ve trech stupnich (Vajicko.praskliny), pri kazdem vejce nadskoci
--   0,90 s  skorapka se rozleti na kostky, zablesk a hvezdy v barve zivlu, z hnizda vyskoci mlade
--           se jmenem, vzacnosti (Krizeni.popis) a u noveho druhu se zlatym "New!"
--   1,90 s  mlade odleti obloukem do sveho vybehu, kde uz stoji skutecny mazlicek ze serveru
--   2,55 s  dopad: hvezdy u mazlicka, skutecny mazlicek se ukaze
--   2,75 s  kamera se vrati k postave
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
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Sceny = require(script.Parent.Parent.Sceny)
local Prochazka = require(script.Parent.Prochazka)
local Zvuky = require(script.Parent.Zvuky)

local Lihnuti = {}

local hrac = Players.LocalPlayer

local JMENO_SLOZKY = "HatchScene"
local JMENO_KROKU = "HatchScene"
local DOHLED = 260 -- host dal od veze scenu nehraje
local SLYSET = 90 -- host dal od veze ji neslysi

-- Casy sceny v sekundach od zpravy ze serveru
local PRASKLINY = { 0.25, 0.5, 0.72 }
local VYBUCH = 0.9
local ODLET = 1.9
local DOPAD = 2.55
local KONEC = 2.75
local NAJEZD = 0.4 -- jak dlouho kamera jede k hnizdu
local STREPY = 0.7 -- jak dlouho leti skorapka (zmizi driv, nez si hrac zacne cist jmeno)

local KROK_MLADETE = 0.12 -- stejny krok jako mlade na urovni 1 ve vybehu (Systems/Tvorove)
local VELKE = 2 -- kolikrat je mlade v hnizde vetsi, at je z dalky videt; za letu se zmensi na skutecnou velikost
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
type Strep = { dil: BasePart, odkud: CFrame, v: Vector3, osa: Vector3, toceni: number, velikost: Vector3 }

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
	vybuchlo: boolean,
	strepy: { Strep },
	mlade: Model?,
	vyskaMladete: number,
	stitek: Part?,
	smer: Vector3, -- kam se mlade v hnizde diva
	posledni: Vector3, -- kde bylo mlade naposled (kvuli kamere a dopadu)
	dopadlo: boolean,
	skryty: Instance?,
	skryteDily: { BasePart },
	skryteStitky: { BillboardGui },
	barvy: { Color3 },
	kameraOd: CFrame?,
	fovOd: number,
	pohled1: CFrame,
	pohled2: CFrame,
	kam2: Vector3,
	povrch: CFrame, -- zem pod vezi
	pohled3: Vector3?, -- odkud se kamera diva na let a dopad (spocita se pri odletu)
	gui: ScreenGui?,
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
	if s.z.novy then
		local novy = radek("New", Texty.NOVY_DRUH, ZLATA, 0, 0.28)
		novy.Rotation = -4
		radek("Species", s.druh.jmeno, BILA, 0.28, 0.42)
		radek("Rarity", vzacnost.jmeno, vzacnost.barva, 0.7, 0.3)
	else
		radek("Species", s.druh.jmeno, BILA, 0, 0.58)
		radek("Rarity", vzacnost.jmeno, vzacnost.barva, 0.58, 0.42)
	end
	tabule.Parent = dil
	TweenService:Create(mera, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	return dil
end

-- Skorapka se rozleti: kazdy dil vejce dostane rychlost od stredu ven a dal ho vede krok()
local function rozbit(s: Scena)
	local vejce = s.vejce
	if not vejce then
		return
	end
	vejce:PivotTo(s.misto)
	local stred = (s.misto * CFrame.new(0, s.vyska * 0.45, 0)).Position
	for _, dil in vejce:GetDescendants() do
		if not dil:IsA("BasePart") then
			continue
		end
		local ven_ = dil.Position - stred
		local smer = if ven_.Magnitude > 0.05 then ven_.Unit else Vector3.yAxis
		-- Praskliny zmizi hned, at ve vzduchu nezustanou svitit cary
		if dil.Name == "Crack" then
			dil.Transparency = 1
			continue
		end
		local rychlost = nahoda:NextNumber(9, 17) * math.sqrt(s.meritko)
		local v = Vector3.new(smer.X, smer.Y * 0.6, smer.Z) * rychlost + Vector3.new(0, nahoda:NextNumber(7, 15) * math.sqrt(s.meritko), 0)
		-- Ke kamere skorapka neleti: kus tesne pred objektivem by zakryl mlade. Co mirilo dopredu, odleti do stran.
		local dopredu = v:Dot(s.smer)
		if dopredu > 0 then
			v -= s.smer * dopredu * 1.3
		end
		table.insert(s.strepy, {
			dil = dil,
			odkud = dil.CFrame,
			v = v,
			osa = Vector3.new(nahoda:NextNumber(-1, 1), nahoda:NextNumber(-1, 1), nahoda:NextNumber(-1, 1)).Unit,
			toceni = nahoda:NextNumber(4, 11),
			velikost = dil.Size,
		})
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
	hvezdy(s, stred, 16, 1.1 * math.sqrt(s.meritko))
	zvuk(s, "lihnuti")

	-- Mlade: stavi se v pocatku a kazdy snimek se usadi na misto
	local mlade = StudsPets.create(s.druh.id, CFrame.new(), KROK_MLADETE, StudsPets.MLADE)
	if mlade then
		mlade.Name = "Hatchling"
		s.vyskaMladete = mlade:GetExtentsSize().Y
		mlade:ScaleTo(0.3)
		mlade:PivotTo(s.misto)
		mlade.Parent = s.slozka
		s.mlade = mlade
	end
end

-- Dopad ve vybehu: hvezdy u mazlicka a skutecny mazlicek je zase videt
local function dopadnout(s: Scena)
	if s.dopadlo then
		return
	end
	s.dopadlo = true
	ukazatSkutecneho(s)
	local kde = cil(s)
	if kde then
		hvezdy(s, kde + Vector3.new(0, 1, 0), 9, 0.9)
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
	local gui = s.gui
	if gui then
		gui:Destroy()
	end
	if s.moje then
		Sceny.vratitKameru()
	end
end

local function krok(dt: number)
	local s = scena
	if not s then
		return
	end
	local t = ubehlo(s, math.min(dt, 0.1))
	if t >= KONEC or not s.obsah:IsDescendantOf(workspace) then
		ukoncit(s)
		return
	end
	if not s.dopadlo then
		skrytSkutecneho(s)
	end

	-- Vejce: kolebani, ktere sili, a nadskoceni pri kazde praskline
	local vejce = s.vejce
	if vejce and not s.vybuchlo then
		for i, kdy in PRASKLINY do
			if t >= kdy and s.stupen < i then
				s.stupen = i
				vejce:PivotTo(s.misto)
				Vajicko.praskliny(vejce, s.misto, s.meritko, i)
				zvuk(s, "prasklina")
			end
		end
		local sila = 0.05 + 0.13 * math.clamp(t / VYBUCH, 0, 1)
		local skok = 0
		for _, kdy in PRASKLINY do
			local u = (t - kdy) / 0.16
			if u > 0 and u < 1 then
				skok = math.sin(u * math.pi) * 0.3 * s.meritko
			end
		end
		vejce:PivotTo(s.misto * CFrame.new(0, skok, 0) * CFrame.Angles(sila * math.sin(t * 31), 0, sila * math.sin(t * 23 + 1)))
	end
	if t >= VYBUCH and not s.vybuchlo then
		s.vybuchlo = true
		rozbit(s)
	end

	-- Skorapka leti, toci se a ke konci se zmensi do ztracena
	if s.vybuchlo and #s.strepy > 0 then
		local dt = t - VYBUCH
		if dt >= STREPY then
			for _, strep in s.strepy do
				strep.dil:Destroy()
			end
			s.strepy = {}
		else
			local zbyva = 1 - math.clamp((dt - STREPY * 0.5) / (STREPY * 0.5), 0, 1)
			for _, strep in s.strepy do
				local posun = strep.v * dt + Vector3.new(0, -0.5 * TIHA * dt * dt, 0)
				strep.dil.CFrame = (strep.odkud + posun) * CFrame.fromAxisAngle(strep.osa, strep.toceni * dt)
				if zbyva < 1 then
					strep.dil.Size = strep.velikost * math.max(zbyva, 0.02)
					strep.dil.Transparency = 1 - zbyva
				end
			end
		end
	end

	-- Mlade: vyskoci z hnizda, pohupuje se a pak odleti obloukem do vybehu
	local mlade = s.mlade
	if mlade then
		local kde: Vector3
		local mera = VELKE
		local smer = s.smer
		if t < ODLET then
			local dt = t - VYBUCH
			mera = 0.3 + (VELKE - 0.3) * pruzne(dt / 0.3)
			local vyskok = if dt < 0.5 then math.sin(dt / 0.5 * math.pi) * math.min(s.vyska * 0.42, 2.2) else math.abs(math.sin((dt - 0.5) * 9)) * 0.45
			kde = s.misto.Position + Vector3.new(0, vyskok + NAD_HNIZDEM * ven(dt / 0.3), 0)
		else
			local u = math.clamp((t - ODLET) / (DOPAD - ODLET), 0, 1)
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
			mlade:ScaleTo(mera)
			mlade:PivotTo(CFrame.lookAt(kde, kde + smer))
			if t >= VYBUCH + 0.12 and not s.stitek then
				s.stitek = postavitStitek(s, kde)
			end
			local stitek = s.stitek
			if stitek then
				stitek.Position = kde + Vector3.new(0, s.vyskaMladete * mera + 0.3, 0)
			end
		end
	end

	-- Kamera majitele: najede na hnizdo, po vybuchu bliz k mladeti a za letu se za nim otaci
	if s.moje then
		local kamera = workspace.CurrentCamera
		if kamera then
			local odkud = s.kameraOd
			if not odkud then
				odkud = kamera.CFrame
				s.kameraOd = odkud
				s.fovOd = kamera.FieldOfView
			end
			local pohled: CFrame
			if t < VYBUCH then
				pohled = (odkud :: CFrame):Lerp(s.pohled1, ven(t / NAJEZD))
			elseif t < ODLET then
				pohled = s.pohled1:Lerp(s.pohled2, ven((t - VYBUCH) / 0.45))
			else
				local u = math.clamp((t - ODLET) / (DOPAD - ODLET), 0, 1)
				local nad = s.pohled3
				if not nad then
					nad = nadVezi(s)
					s.pohled3 = nad
				end
				local kde = s.pohled2.Position:Lerp(nad, Sceny.hladce(u)) + Vector3.new(0, PRES_HNIZDO * 4 * u * (1 - u), 0)
				pohled = CFrame.lookAt(kde, s.kam2:Lerp(s.posledni, ven(u)))
			end
			kamera.CameraType = Enum.CameraType.Scriptable
			kamera.CFrame = pohled
			kamera.FieldOfView = s.fovOd + (58 - s.fovOd) * ven(t / NAJEZD)
			kamera.Focus = CFrame.new(s.misto.Position)
		end
	end
end

-- Zalozni podoba, kdyz vez neni videt: aspon zvuk a hvezdy u noveho mazlicka
local function bezSceny(z: Zprava, druh: Druhy.Druh, obsah: Instance?)
	if z.majitel ~= hrac.UserId then
		return
	end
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
	local polovina = math.tan(math.rad(58 / 2))
	local dal1 = vyska * 2.3 / (2 * polovina)
	-- Po vybuchu zabira mlade se stitkem (od nohou po "New!" asi 7,4 studu). Sloupec se musi vejit mezi
	-- napovedu nahore a dlazdice dole; na telefonu saha napoveda niz (38 % vysky proti 27 % na PC).
	local okno = kamera.ViewportSize
	local nahore = if okno.Y < 500 then 0.38 else 0.27
	local DOLE = 0.84
	local zaber = 7.4 / (DOLE - nahore)
	local dal2 = zaber / (2 * polovina)
	local stredVejce = misto.Position + Vector3.new(0, vyska * 0.5, 0)
	local kam2 = misto.Position + Vector3.new(0, NAD_HNIZDEM + (DOLE - 0.5) * zaber, 0)
	local sklon = math.tan(math.rad(13))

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
		vybuchlo = false,
		strepy = {},
		mlade = nil,
		vyskaMladete = 1.4,
		stitek = nil,
		smer = dopredu,
		posledni = misto.Position,
		dopadlo = false,
		skryty = nil,
		skryteDily = {},
		skryteStitky = {},
		barvy = barvy,
		kameraOd = nil,
		fovOd = 70,
		-- Vejce lezi kus pod stredem obrazu: nahore je zlato a napoveda
		pohled1 = CFrame.lookAt(stredVejce + dopredu * dal1 + Vector3.new(0, dal1 * sklon + vyska * 0.28, 0), stredVejce + Vector3.new(0, vyska * 0.28, 0)),
		pohled2 = CFrame.lookAt(kam2 + dopredu * dal2 + Vector3.new(0, dal2 * sklon, 0), kam2),
		kam2 = kam2,
		povrch = povrch,
		pohled3 = nil,
		gui = nil,
	}
	scena = s
	if moje then
		-- Pruhledne tlacitko pres celou obrazovku: klepnuti scenu ukonci
		s.gui = Sceny.preskoceni("HatchScene", function()
			ukoncit(s)
		end)
	end
	-- Za kamerou hry (Stavba ma Camera + 1): po dobu sceny plati pohled na hnizdo, i kdyz se zrovna zavira Build
	RunService:BindToRenderStep(JMENO_KROKU, Enum.RenderPriority.Camera.Value + 2, krok)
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
		then
			return
		end
		zacit(z)
	end)
end

return Lihnuti
