--!strict
-- Krmeni, povyseni a dorustani mazlicka ve vybehu (zadani autora 20. 12.: "mazlicky musis vykrmit",
-- mlade -> junior -> dospely). Server po kazdem nakrmeni posle vsem zpravu Krmeni a klient ji prehraje:
--   krmeni      k mazlickovi dopadne kostickova bobule, mazlicek k ni poskoci, sni ji, poskoci radosti
--               a vyleti srdicko. Dalsi krmeni behem toho se jen pricte (nejvys jedna bobule na mazlicka,
--               srdicek nejvys tri).
--   povyseni    uvnitr faze jen par zlatych jisker a male "Lv 3"
--   dorustani   do dalsi faze: mazlicek se rozzari, kratce se smrskne a vyskoci do nove velikosti
--               s prstencem hvezd v barve zivlu; nad nim je 2 s stitek "Grew up!" s novou fazi a majitel
--               dostane nahore kratkou kartu se dvema portrety (Baby -> Junior). Karta se pri dalsim
--               dorusteni jen prepise, neradi se do fronty a nebere klepnuti oknu Collection pod ni.
-- Vsechno je jen na pohled: o jidle, urovni i fazi rozhodl server a model ve vybehu uz stoji v nove
-- velikosti. Mistni dily lezi ve slozce workspace.PetCare, ktera po poslednim efektu zmizi.
-- S mazlickem pri tom hybe tento modul (atribut Rezie zastavi Controllers/Prochazka), velikost pri
-- dorustani kresli client/PohybMazlicka podle atributu Roste a RosteOd.
-- Nahrazuje drivejsi sloup hvezdicek a zpravu "grew into" z Controllers/Efekty a zvuky urovne ze Zvuky.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Sceny = require(script.Parent.Parent.Sceny)
local Prochazka = require(script.Parent.Prochazka)
local Zvuky = require(script.Parent.Zvuky)

local Krmeni = {}

local hrac = Players.LocalPlayer

local JMENO_SLOZKY = "PetCare"
local JMENO_KROKU = "PetCare"
local JMENO_CASTIC = "CareEffect"
local DOHLED = 220 -- dal od kamery se ve svete nic nehraje
local SLYSET = 70 -- host dal od mazlicka krmeni neslysi

-- Krmeni: casy v sekundach od chvile, kdy bobule zacne padat
local PAD = 0.26 -- bobule dopadne
local SKOK = 0.36 -- mazlicek k ni poskoci
local JI = 0.58 -- u bobule: zmensuje se a mizi
local SNEDENO = 0.76
local RADOST = 0.84 -- poskok radosti
local RADOST_TRVA = 0.42
local SRDCE = 0.92 -- vyleti prvni srdicko
local SRDCE_TRVA = 0.95
local SRDCE_ODSTUP = 0.14
local NEJVIC_SRDCI = 3

-- Dorustani: casy od zacatku zare
local ZAR = 0.32 -- jak dlouho se rozsveci, nez se zacne smrskavat
local VYSKOK = ZAR + Pohyb.RUST_TRVA * Pohyb.RUST_SMRSK -- vyskoci do nove velikosti
local VYSKOK_TRVA = 0.5
local STITEK_TRVA = 2
local KARTA_TRVA = 2.6
local POVYSENI_TRVA = 1.1
-- Novy model ceka do vyskoku hluboko pod ostrovem (stary vzhled zatim hraje kopie); nad hranici,
-- pod kterou Roblox dily maze
local ODLOZIT = CFrame.new(0, -120, 0)

local BILA = Sceny.BILA
local ZLATA = Sceny.ZLATA
local TMAVA = Sceny.TMAVA
local FONT = Sceny.FONT
local RUZOVA = Color3.fromRGB(255, 62, 112)
local ven = Sceny.ven
local hladce = Sceny.hladce
local pruzne = Sceny.pruzne

type Zprava = { majitel: number, ostrov: number, habitat: number, tvor: number, druh: string, pred: number, level: number, mera: number }
type Srdce = { model: Model, od: number, strana: number }

type Akt = {
	klic: string,
	z: Zprava,
	druh: Druhy.Druh,
	moje: boolean,
	obsah: Instance,
	slozka: Folder,
	model: Model?,
	zaklad: CFrame?, -- kde mazlicek stal, kdyz akt zacal (kolem toho se hybe)
	polomer: number,
	vyska: number,
	k: number, -- velikost efektu podle velikosti mazlicka
	barvy: { Color3 },
	konec: number,
	pohybDo: number, -- do kdy s mazlickem hybe tento modul
	-- krmeni
	jidlo: number?, -- kdy bobule zacala padat
	porci: number,
	bobule: Model?,
	kamBobule: Vector3,
	kousnuto: boolean,
	srdce: { Srdce },
	srdciVen: number,
	-- povyseni uvnitr faze
	povyseni: number?, -- kdy ho ukazat
	uroven: number,
	cislo: Part?,
	cisloOd: number,
	-- dorustani
	rust: number?, -- kdy zacne zare
	rustFaze: number,
	rustPred: number,
	rustOd: number,
	rustLevel: number,
	vyskocil: boolean,
	stary: Model?, -- kopie modelu ze stare faze: sviti a smrskava se, pri vyskoku ji vystrida novy model
	staraVyska: number,
	zare: Highlight?,
	stitek: Part?,
	stitekOd: number,
}

local akty: { [string]: Akt } = {}
local hodiny = 0 -- cas sceny; jen ve Studiu ho zpomali workspace:SetAttribute("PetCareSpeed", 0.2)
local bezi = false
local koren: Folder? = nil

local function slozkaKorene(): Folder
	local f = koren
	if not f or not f.Parent then
		local nova = Instance.new("Folder")
		nova.Name = JMENO_SLOZKY
		nova.Parent = workspace
		koren = nova
		f = nova
	end
	return f :: Folder
end

local function kostka(rodic: Instance, jmeno: string, velikost: Vector3, misto: CFrame, barva: Color3, material: Enum.Material): Part
	local dil = Instance.new("Part")
	dil.Name = jmeno
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.CastShadow = false
	dil.Material = material
	dil.Color = barva
	dil.Size = velikost
	dil.CFrame = misto
	dil.TopSurface = Enum.SurfaceType.Smooth
	dil.BottomSurface = Enum.SurfaceType.Smooth
	dil.Parent = rodic
	return dil
end

-- Kostickova bobule: tri plody, lesk, listek a stopka. Pivot je dole uprostred.
local function postavitBobuli(rodic: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Berry"
	local plast = Enum.Material.SmoothPlastic
	kostka(model, "Fruit", Vector3.new(0.62, 0.62, 0.62), CFrame.new(0, 0.31, 0), Color3.fromRGB(226, 64, 118), plast)
	kostka(model, "Fruit", Vector3.new(0.46, 0.46, 0.46), CFrame.new(0.34, 0.23, 0.14), Color3.fromRGB(200, 60, 110), plast)
	kostka(model, "Fruit", Vector3.new(0.4, 0.4, 0.4), CFrame.new(-0.3, 0.2, -0.16), Color3.fromRGB(238, 92, 140), plast)
	kostka(model, "Shine", Vector3.new(0.16, 0.16, 0.06), CFrame.new(-0.14, 0.46, -0.31), Color3.fromRGB(255, 214, 228), plast)
	kostka(model, "Leaf", Vector3.new(0.4, 0.1, 0.4), CFrame.new(0, 0.67, 0), Color3.fromRGB(96, 178, 84), plast)
	kostka(model, "Stalk", Vector3.new(0.1, 0.2, 0.1), CFrame.new(0, 0.82, 0), Color3.fromRGB(76, 132, 64), plast)
	model.WorldPivot = CFrame.new()
	model.Parent = rodic
	return model
end

-- Kostickove srdicko z sesti dilu (mrizka 7 x 6). Pivot je uprostred, cely model se toci ke kamere.
local RADY_SRDCE: { { number } } = {
	-- stred X, stred Y, sirka, vyska v policcich
	{ -1.5, 2.5, 2, 1 },
	{ 1.5, 2.5, 2, 1 },
	{ 0, 1, 7, 2 },
	{ 0, -0.5, 5, 1 },
	{ 0, -1.5, 3, 1 },
	{ 0, -2.5, 1, 1 },
}
local function postavitSrdce(rodic: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Heart"
	local policko = 0.13
	for _, r in RADY_SRDCE do
		kostka(model, "Heart", Vector3.new(r[3] * policko, r[4] * policko, policko), CFrame.new(r[1] * policko, r[2] * policko, 0), RUZOVA, Enum.Material.Neon)
	end
	model.WorldPivot = CFrame.new()
	model.Parent = rodic
	return model
end

local function zvuk(a: Akt, jmeno: string)
	if a.moje then
		Zvuky.hrat(jmeno)
		return
	end
	local kamera = workspace.CurrentCamera
	local zaklad = a.zaklad
	if kamera and zaklad and (kamera.CFrame.Position - zaklad.Position).Magnitude <= SLYSET then
		Zvuky.hrat(jmeno)
	end
end

local function najitModel(a: Akt): Model?
	local slozka = a.obsah:FindFirstChild("Habitat_" .. a.z.habitat)
	local model = slozka and slozka:FindFirstChild("Tvor_" .. a.z.tvor)
	-- Model, ktery ze serveru jeste nedorazil cely, se nebere (viz Prochazka.uplny)
	return if model and model:IsA("Model") and Prochazka.uplny(model) then model else nil
end

-- Napis na neviditelne kotve nad mazlickem. radky = { text, barva, podil vysky }.
local function tabule(a: Akt, jmeno: string, sirka: number, vyska: number, radky: { { any } }): Part
	local dil = Sceny.kotva(a.slozka, "Sign", Vector3.zero)
	local gui = Instance.new("BillboardGui")
	gui.Name = jmeno
	gui.Size = UDim2.fromScale(sirka, vyska)
	gui.LightInfluence = 0
	gui.MaxDistance = DOHLED
	gui.Adornee = dil
	local obsah = Instance.new("Frame")
	obsah.Name = "Rows"
	obsah.BackgroundTransparency = 1
	obsah.Size = UDim2.fromScale(1, 1)
	obsah.Parent = gui
	local mera = Instance.new("UIScale")
	mera.Scale = 0.2
	mera.Parent = obsah
	local y = 0
	for i, radek in radky do
		local napis = Instance.new("TextLabel")
		napis.Name = "Row" .. i
		napis.BackgroundTransparency = 1
		napis.Position = UDim2.fromScale(0, y)
		napis.Size = UDim2.fromScale(1, radek[3])
		napis.FontFace = FONT
		napis.TextScaled = true
		napis.Text = radek[1]
		napis.TextColor3 = radek[2]
		napis.TextStrokeColor3 = TMAVA
		napis.TextStrokeTransparency = 0
		napis.Parent = obsah
		y += radek[3]
	end
	gui.Parent = dil
	TweenService:Create(mera, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	return dil
end

-- Napis ke konci zmizi (zmensi se do ztracena)
local function schovatTabuli(dil: Part)
	local gui = dil:FindFirstChildOfClass("BillboardGui")
	local obsah = gui and gui:FindFirstChild("Rows")
	local mera = obsah and obsah:FindFirstChildOfClass("UIScale")
	if mera then
		TweenService:Create(mera, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
	end
end

------------------------------------------------------------------------
-- Karta v HUD: jen pro majitele, jedna, pri dalsim dorusteni se prepise
------------------------------------------------------------------------

local karta: ScreenGui? = nil
local kartaPoradi = 0

local function schovatKartu()
	local gui = karta
	if gui then
		karta = nil
		gui:Destroy()
	end
end

local function ukazatKartu(druh: Druhy.Druh, pred: number, faze: number)
	local rodic = hrac:FindFirstChildOfClass("PlayerGui")
	if not rodic then
		return
	end
	schovatKartu()
	kartaPoradi += 1
	local poradi = kartaPoradi
	local gui = Instance.new("ScreenGui")
	gui.Name = "GrowCard"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6 -- nad Hud, pod vrstvou pro preskoceni scen
	gui:SetAttribute("Druh", druh.id)
	gui:SetAttribute("Faze", faze)
	-- Stejne meritko jako Hud (Controllers/Hud.prizpusobit): karta sedi hned pod napovedou, a kdyz
	-- napoveda videt neni (otevrene okno), na jejim miste nad oknem
	local hud = rodic:FindFirstChild("Hud")
	local rada = hud and hud:FindFirstChild("Rada", true)
	local shora = if rada and rada:IsA("GuiObject") and rada.Visible then 130 else 66
	local plocha = Instance.new("Frame")
	plocha.Name = "Area"
	plocha.BackgroundTransparency = 1
	plocha.Parent = gui
	local meritko = Instance.new("UIScale")
	meritko.Parent = plocha
	local function prizpusobit()
		local velikost = gui.AbsoluteSize
		local pomer = math.clamp(math.min(velikost.X / 790, velikost.Y / 500), 0.25, 1)
		meritko.Scale = pomer
		plocha.Size = UDim2.fromOffset(velikost.X / pomer, velikost.Y / pomer)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit)

	local ram = Instance.new("Frame")
	ram.Name = "Card"
	ram.AnchorPoint = Vector2.new(0.5, 0)
	ram.Position = UDim2.new(0.5, 12, 0, shora)
	ram.Size = UDim2.fromOffset(350, 64)
	ram.BackgroundColor3 = TMAVA
	ram.BackgroundTransparency = 0.05
	ram.Parent = plocha
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, 14)
	roh.Parent = ram
	local okraj = Instance.new("UIStroke")
	okraj.Color = ZLATA
	okraj.Thickness = 2
	okraj.Parent = ram
	local pop = Instance.new("UIScale")
	pop.Scale = 0.6
	pop.Parent = ram

	local stary = Obrazky.misto(ram, UDim2.fromOffset(30, 34), 40)
	stary.Name = "Before"
	Obrazky.portret(stary, druh.id, false, pred)
	local sipka = Instance.new("TextLabel")
	sipka.Name = "Arrow"
	sipka.BackgroundTransparency = 1
	sipka.AnchorPoint = Vector2.new(0.5, 0.5)
	sipka.Position = UDim2.fromOffset(64, 34)
	sipka.Size = UDim2.fromOffset(22, 26)
	sipka.Font = Enum.Font.GothamBold
	sipka.TextScaled = true
	sipka.Text = "→"
	sipka.TextColor3 = ZLATA
	sipka.Parent = ram
	local novy = Obrazky.misto(ram, UDim2.fromOffset(106, 32), 56)
	novy.Name = "After"
	Obrazky.portret(novy, druh.id, false, faze)

	local function radek(jmeno: string, text: string, barva: Color3, y: number, vyska: number, velikost: number)
		local napis = Instance.new("TextLabel")
		napis.Name = jmeno
		napis.BackgroundTransparency = 1
		napis.Position = UDim2.fromOffset(140, y)
		napis.Size = UDim2.new(1, -150, 0, vyska)
		napis.FontFace = FONT
		napis.TextSize = velikost
		napis.TextScaled = true
		napis.TextXAlignment = Enum.TextXAlignment.Left
		napis.Text = text
		napis.TextColor3 = barva
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = velikost
		limit.MinTextSize = 8
		limit.Parent = napis
		napis.Parent = ram
	end
	radek("Title", Texty.vyrostl(druh.jmeno, faze), ZLATA, 8, 26, 21)
	radek("Phases", `{Texty.FAZE[pred] or ""}  →  {Texty.FAZE[faze] or ""}`, BILA, 34, 22, 17)

	gui.Parent = rodic
	prizpusobit()
	karta = gui
	TweenService:Create(pop, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(KARTA_TRVA, function()
		if kartaPoradi == poradi and karta == gui then
			local zmizet = TweenService:Create(pop, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
			zmizet:Play()
			task.wait(0.17)
			if karta == gui then
				schovatKartu()
			end
		end
	end)
end

------------------------------------------------------------------------
-- Jeden akt = vsechno, co se prave deje kolem jednoho mazlicka
------------------------------------------------------------------------

local function ukoncit(a: Akt)
	if akty[a.klic] ~= a then
		return
	end
	akty[a.klic] = nil
	local model = a.model
	local zaklad = a.zaklad
	if model and model.Parent then
		if zaklad and model:GetAttribute("Rezie") ~= nil then
			model:PivotTo(zaklad)
		end
		model:SetAttribute("Rezie", nil)
	end
	a.slozka:Destroy()
end

-- Mazlicek ma novy model (server ho po zmene urovne stavi znovu): usadit ho na stare misto a do
-- spravne velikosti jeste pred prvnim snimkem, na kterem bude videt.
local function prevzit(a: Akt, model: Model, t: number, rychlost: number)
	a.model = model
	-- Vysku merime driv, nez PohybMazlicka model pro rust zmensi
	a.vyska = model:GetExtentsSize().Y
	local polomer = model:GetAttribute("Polomer")
	if typeof(polomer) == "number" then
		a.polomer = polomer
	end
	local rust = a.rust
	local level = model:GetAttribute("Level")
	if rust and not a.vyskocil and typeof(level) == "number" and Druhy.faze(level) == a.rustFaze then
		if a.stary and a.staraVyska > 0 and a.vyska > 0 then
			-- Faze se lisi i tvarem: novy model vyskoci presne z vysky, na kterou se stary smrskl
			a.rustOd = math.clamp(a.staraVyska / a.vyska, 0.4, 1)
		end
		model:SetAttribute("RosteOd", a.rustOd)
		model:SetAttribute("Roste", os.clock() + (rust + ZAR - t) / math.max(rychlost, 0.01))
	end
	if t < a.pohybDo then
		model:SetAttribute("Rezie", os.clock() + 0.3)
	end
	Prochazka.hned(model)
	if not a.zaklad then
		a.zaklad = model:GetPivot()
		a.k = math.clamp(a.vyska / 2.2, 0.6, 1.5)
	end
	local zare = a.zare
	if zare then
		zare.Adornee = a.stary or model
	end
end

local function hvezdy(a: Akt, misto: Vector3)
	for _, barva in a.barvy do
		-- Prstenec v barve zivlu
		Sceny.castice(JMENO_CASTIC, misto, {
			barva = barva,
			barva2 = BILA,
			pocet = 22,
			velikost = 1 * a.k,
			rychlost = NumberRange.new(15, 17),
			zivot = NumberRange.new(0.55, 0.8),
			rozptyl = 0,
			tiha = 0,
			brzda = 3,
			kolem = true,
		})
	end
	Sceny.castice(JMENO_CASTIC, misto, {
		barva = ZLATA,
		barva2 = BILA,
		pocet = 14,
		velikost = 0.8 * a.k,
		rychlost = NumberRange.new(8, 14),
		zivot = NumberRange.new(0.7, 1.2),
		rozptyl = 24,
		tiha = 6,
	})
end

local function kresli(a: Akt, t: number, rychlost: number)
	local model = najitModel(a)
	if model and model ~= a.model then
		prevzit(a, model, t, rychlost)
	elseif not model then
		a.model = nil
	end
	local zaklad = a.zaklad
	if not zaklad then
		return -- vybeh jeste neni videt (nebo je moc daleko a nenacetl se)
	end

	local vpred, nahoru, sklon, kyv = 0, 0, 0, 0
	local dorusta = a.rust ~= nil

	-- Krmeni
	local jidlo = a.jidlo
	if jidlo then
		local dt = t - jidlo
		local dosah = 0.7 * a.k
		if not a.bobule and not a.kousnuto and dt < JI then
			a.kamBobule = (zaklad * CFrame.new(0, 0, -(a.polomer + 0.75 * a.k))).Position
			a.bobule = postavitBobuli(a.slozka)
		end
		local bobule = a.bobule
		if bobule then
			if dt < PAD then
				local u = dt / PAD
				bobule:ScaleTo(a.k)
				bobule:PivotTo(CFrame.new(a.kamBobule + Vector3.new(0, 5.5 * (1 - u * u), 0)) * CFrame.Angles(0, u * 5, 0))
			elseif dt < JI then
				-- Dopad: kratce se splacne a odskoci
				local u = math.clamp((dt - PAD) / 0.14, 0, 1)
				bobule:ScaleTo(a.k)
				bobule:PivotTo(CFrame.new(a.kamBobule + Vector3.new(0, math.sin(u * math.pi) * 0.22 * a.k, 0)))
			elseif dt < SNEDENO then
				local u = (dt - JI) / (SNEDENO - JI)
				bobule:ScaleTo(math.max(a.k * (1 - u), 0.02))
				bobule:PivotTo(CFrame.new(a.kamBobule + Vector3.new(0, 0.25 * a.k * u, 0)))
			else
				a.bobule = nil
				bobule:Destroy()
			end
		end
		if dt >= JI and not a.kousnuto then
			a.kousnuto = true
			zvuk(a, "krmeni")
			Sceny.castice(JMENO_CASTIC, a.kamBobule + Vector3.new(0, 0.4 * a.k, 0), {
				barva = Color3.fromRGB(226, 64, 118),
				barva2 = Color3.fromRGB(255, 190, 210),
				pocet = 7,
				velikost = 0.45 * a.k,
				rychlost = NumberRange.new(4, 8),
				zivot = NumberRange.new(0.3, 0.5),
				rozptyl = 70,
				tiha = 26,
			})
		end
		if dt >= SKOK and dt < JI then
			local u = (dt - SKOK) / (JI - SKOK)
			vpred = dosah * ven(u)
			nahoru = math.sin(u * math.pi) * 0.5 * a.k
		elseif dt >= JI and dt < SNEDENO then
			local u = (dt - JI) / (SNEDENO - JI)
			vpred = dosah
			sklon = -0.24 * math.sin(u * math.pi)
		elseif dt >= SNEDENO and dt < RADOST + RADOST_TRVA then
			vpred = dosah * (1 - hladce((dt - SNEDENO) / 0.2))
			-- Radost: jen kdyz hned potom nedorusta (to ma vlastni vyskok)
			if not dorusta and dt >= RADOST then
				local u = (dt - RADOST) / RADOST_TRVA
				nahoru = math.sin(u * math.pi) * 1.05 * a.k
				kyv = math.sin(u * math.pi * 2) * 0.14
			end
		end
		-- Srdicka: za kazde krmeni jedno, nejvys tri
		local kdySrdce = if dorusta then math.huge else jidlo + SRDCE
		if a.rust and a.vyskocil then
			kdySrdce = (a.rust :: number) + VYSKOK + 0.12
		end
		local chci = math.min(a.porci, NEJVIC_SRDCI)
		while a.srdciVen < chci and t >= kdySrdce + a.srdciVen * SRDCE_ODSTUP do
			a.srdciVen += 1
			local strana = if a.srdciVen == 1 then 0 elseif a.srdciVen == 2 then -1 else 1
			table.insert(a.srdce, { model = postavitSrdce(a.slozka), od = t, strana = strana })
		end
	end

	-- Dorustani
	local rust = a.rust
	if rust then
		local dt = t - rust
		local zare = a.zare
		if dt >= 0 and not zare and not a.vyskocil then
			local nova = Instance.new("Highlight")
			nova.Name = "Glow"
			nova.DepthMode = Enum.HighlightDepthMode.Occluded
			nova.FillColor = Color3.fromRGB(255, 252, 230)
			nova.OutlineColor = a.barvy[1] or ZLATA
			nova.FillTransparency = 1
			nova.OutlineTransparency = 1
			nova.Adornee = a.stary or a.model
			nova.Parent = a.slozka
			a.zare = nova
			zare = nova
		end
		if zare then
			-- Rozsveci se, pri vyskoku zableskne a zhasne
			local sila = if dt < VYSKOK then 0.75 * ven(dt / ZAR) else 0.75 * (1 - (dt - VYSKOK) / 0.35)
			if sila <= 0 then
				a.zare = nil
				zare:Destroy()
			else
				zare.FillTransparency = 1 - sila
				zare.OutlineTransparency = 1 - math.min(1, sila * 1.3)
			end
		end
		if dt >= ZAR and dt < VYSKOK then
			-- Pred vyskokem se prikrci (velikost stahuje PohybMazlicka)
			kyv = math.sin(dt * 60) * 0.05
		end
		if dt >= VYSKOK and not a.vyskocil then
			a.vyskocil = true
			local kopie = a.stary
			if kopie then
				-- Zablesk: stary vzhled mizi, novy model (uz ve stazene velikosti) nastupuje na jeho misto
				a.stary = nil
				kopie:Destroy()
				if zare then
					zare.Adornee = a.model
				end
			end
			local nad = zaklad.Position + Vector3.new(0, a.vyska * 0.5, 0)
			hvezdy(a, nad)
			zvuk(a, "rust")
			local stary = a.stitek
			if stary then
				stary:Destroy()
			end
			a.stitek = tabule(a, "GrewUp", 5.2, 2.1, {
				{ Texty.VYROSTL, ZLATA, 0.56 },
				{ Texty.FAZE[a.rustFaze] or "", BILA, 0.44 },
			})
			a.stitekOd = t
			local gui = (a.stitek :: Part):FindFirstChildOfClass("BillboardGui")
			if gui then
				gui:SetAttribute("Faze", a.rustFaze)
			end
			if a.moje then
				ukazatKartu(a.druh, a.rustPred, a.rustFaze)
			end
		end
		if dt >= VYSKOK and dt < VYSKOK + VYSKOK_TRVA then
			local u = (dt - VYSKOK) / VYSKOK_TRVA
			nahoru = math.sin(u * math.pi) * (1 + 0.5 * a.rustFaze)
		elseif dt >= VYSKOK + VYSKOK_TRVA + 0.3 then
			-- Hotovo: dalsi krmeni je zase obycejne (stitek dobiha sam)
			a.rust = nil
			local zbyla = a.zare
			if zbyla then
				a.zare = nil
				zbyla:Destroy()
			end
		end
	end

	-- Povyseni uvnitr faze: par jisker a male cislo urovne
	local povyseni = a.povyseni
	if povyseni and t >= povyseni then
		a.povyseni = nil
		local nad = zaklad.Position + Vector3.new(0, a.vyska + 0.4, 0)
		Sceny.castice(JMENO_CASTIC, nad, {
			barva = ZLATA,
			barva2 = BILA,
			pocet = 6,
			velikost = 0.55,
			rychlost = NumberRange.new(4, 7),
			zivot = NumberRange.new(0.5, 0.8),
			rozptyl = 40,
			tiha = 8,
		})
		zvuk(a, "level")
		local stare = a.cislo
		if stare then
			stare:Destroy()
		end
		a.cislo = tabule(a, "LevelUp", 2.3, 0.8, { { Texty.urovenKratce(a.uroven), ZLATA, 1 } })
		a.cisloOd = t
	end

	-- Mazlicek: po dobu pohybu ho drzi tento modul
	local tvor = a.model
	if tvor then
		if t < a.pohybDo then
			local postoj = zaklad * CFrame.new(0, nahoru, -vpred) * CFrame.Angles(sklon, 0, kyv)
			local kopie = a.stary
			tvor:SetAttribute("Rezie", os.clock() + 0.3)
			if kopie then
				local dtR = if rust then t - rust else -1
				if dtR > ZAR then
					kopie:ScaleTo(1 - (1 - Pohyb.RUST_STAH) * hladce((dtR - ZAR) / (VYSKOK - ZAR)))
				end
				kopie:PivotTo(postoj)
				tvor:PivotTo(ODLOZIT * postoj)
			else
				tvor:PivotTo(postoj)
			end
		elseif tvor:GetAttribute("Rezie") ~= nil then
			tvor:SetAttribute("Rezie", nil)
			tvor:PivotTo(zaklad)
		end
		if rychlost ~= 1 and rust and not a.vyskocil and tvor:GetAttribute("Roste") ~= nil then
			-- Zpomalena scena ve Studiu: rust se ridi skutecnym casem, proto ho drzime podle casu sceny
			tvor:SetAttribute("Roste", os.clock() + (rust + ZAR - t) / math.max(rychlost, 0.01))
		end
	end

	-- Napisy a srdicka jdou s mazlickem
	local stoji = a.stary or tvor
	local hlava = (if stoji then stoji:GetPivot().Position else zaklad.Position) + Vector3.new(0, a.vyska, 0)
	local stitek = a.stitek
	if stitek then
		local dt = t - a.stitekOd
		if dt >= STITEK_TRVA + 0.2 then
			a.stitek = nil
			stitek:Destroy()
		else
			if dt >= STITEK_TRVA and stitek:GetAttribute("Mizi") ~= true then
				stitek:SetAttribute("Mizi", true)
				schovatTabuli(stitek)
			end
			stitek.Position = hlava + Vector3.new(0, 2.5, 0)
		end
	end
	local cislo = a.cislo
	if cislo then
		local dt = t - a.cisloOd
		if dt >= POVYSENI_TRVA + 0.2 then
			a.cislo = nil
			cislo:Destroy()
		else
			if dt >= POVYSENI_TRVA and cislo:GetAttribute("Mizi") ~= true then
				cislo:SetAttribute("Mizi", true)
				schovatTabuli(cislo)
			end
			cislo.Position = hlava + Vector3.new(0, 2 + 0.7 * ven(dt / POVYSENI_TRVA), 0)
		end
	end
	if #a.srdce > 0 then
		local kamera = workspace.CurrentCamera
		local oko = if kamera then kamera.CFrame.Position else hlava + Vector3.new(0, 0, -10)
		for i = #a.srdce, 1, -1 do
			local s = a.srdce[i]
			local dt = t - s.od
			if dt >= SRDCE_TRVA then
				s.model:Destroy()
				table.remove(a.srdce, i)
			else
				local u = dt / SRDCE_TRVA
				local mera = a.k * (if dt < 0.16 then 0.2 + 0.9 * pruzne(dt / 0.16) else 1.1 * (1 - math.max(0, u - 0.7) / 0.3 * 0.9))
				local kde = hlava + Vector3.new(0, (0.35 + 1.7 * ven(u)) * math.max(a.k, 0.8), 0)
				local stranou = (oko - kde):Cross(Vector3.yAxis)
				if stranou.Magnitude > 0.01 then
					kde += stranou.Unit * (s.strana * 0.75 * a.k + math.sin(u * 7 + s.strana) * 0.12)
				end
				s.model:ScaleTo(math.max(mera, 0.02))
				s.model:PivotTo(CFrame.lookAt(kde, Vector3.new(oko.X, kde.Y, oko.Z)))
			end
		end
	end
end

local function krok(dt: number)
	local rychlost = Sceny.rychlost("PetCareSpeed")
	hodiny += math.min(dt, 0.1) * rychlost
	for _, a in akty do
		if hodiny >= a.konec or not a.obsah:IsDescendantOf(workspace) then
			ukoncit(a)
		else
			kresli(a, hodiny, rychlost)
		end
	end
	if next(akty) == nil then
		bezi = false
		RunService:UnbindFromRenderStep(JMENO_KROKU)
		local f = koren
		if f then
			koren = nil
			f:Destroy()
		end
	end
end

local function prijmout(z: Zprava)
	local druh = Druhy.najit(z.druh)
	if not druh then
		return
	end
	local moje = z.majitel == hrac.UserId
	local faze, fazePred = Druhy.faze(z.level), Druhy.faze(z.pred)
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. z.ostrov)
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local slozkaHabitatu = obsah and obsah:FindFirstChild("Habitat_" .. z.habitat)
	local podlaha = slozkaHabitatu and slozkaHabitatu:GetAttribute("Podlaha")
	local kamera = workspace.CurrentCamera
	if not obsah or typeof(podlaha) ~= "CFrame" or not kamera or (kamera.CFrame.Position - podlaha.Position).Magnitude > DOHLED then
		-- Vybeh neni videt: majitel aspon uslysi povyseni a pri dorusteni dostane kartu
		if moje and faze > fazePred then
			Zvuky.hrat("rust")
			ukazatKartu(druh, fazePred, faze)
		elseif moje and z.level > z.pred then
			Zvuky.hrat("level")
		end
		return
	end

	local klic = `{z.ostrov}/{z.tvor}`
	local t = hodiny
	local a = akty[klic]
	if a and a.z.habitat ~= z.habitat then
		ukoncit(a) -- mezitim se prestehoval
		a = nil
	end
	if not a then
		local barvy: { Color3 } = {}
		for _, zivel in druh.elementy do
			local barva = Druhy.BARVY_ELEMENTU[zivel]
			if not table.find(barvy, barva) then
				table.insert(barvy, barva)
			end
		end
		local slozka = Instance.new("Folder")
		slozka.Name = "Pet_" .. z.tvor
		slozka.Parent = slozkaKorene()
		local novy: Akt = {
			klic = klic,
			z = z,
			druh = druh,
			moje = moje,
			obsah = obsah,
			slozka = slozka,
			model = nil,
			zaklad = nil,
			polomer = 1,
			vyska = 1.5,
			k = 1,
			barvy = barvy,
			konec = t,
			pohybDo = t,
			jidlo = nil,
			porci = 0,
			bobule = nil,
			kamBobule = Vector3.zero,
			kousnuto = false,
			srdce = {},
			srdciVen = 0,
			povyseni = nil,
			uroven = z.pred,
			cislo = nil,
			cisloOd = 0,
			rust = nil,
			rustFaze = faze,
			rustPred = fazePred,
			rustOd = 1,
			rustLevel = z.level,
			vyskocil = false,
			stary = nil,
			staraVyska = 0,
			zare = nil,
			stitek = nil,
			stitekOd = 0,
		}
		akty[klic] = novy
		a = novy
	end
	local akt = a :: Akt
	akt.z = z
	local rychlost = Sceny.rychlost("PetCareSpeed")

	-- Krmeni: bobule pada jen jedna. Dokud se mazlicek hybe (ji, raduje se, dorusta), dalsi porce
	-- se jen prictou k rozehrane a pridaji srdicko.
	local jidlo = akt.jidlo
	if jidlo and t < akt.pohybDo then
		akt.porci += 1
	else
		-- Novy zacatek: mazlicek mezitim mohl poodejit, proto se bere misto, kde stoji ted
		local model = najitModel(akt)
		if model then
			if model ~= akt.model then
				prevzit(akt, model, t, rychlost)
			end
			akt.zaklad = model:GetPivot()
			akt.k = math.clamp(akt.vyska / 2.2, 0.6, 1.5)
		end
		local stara = akt.bobule
		if stara then
			akt.bobule = nil
			stara:Destroy()
		end
		akt.jidlo = t
		akt.porci = 1
		akt.srdciVen = 0
		akt.kousnuto = false
		jidlo = t
	end
	local poJidle = (jidlo :: number) + SNEDENO + 0.04

	if faze > fazePred then
		-- Dorustani zacne, az bobuli sni. Kdyz uz dorusta, zacne znovu od zare.
		akt.rust = math.max(t, poJidle)
		akt.rustFaze = faze
		akt.rustPred = fazePred
		akt.rustOd = if typeof(z.mera) == "number" then math.clamp(z.mera, 0.4, 1) else 0.78
		akt.rustLevel = z.level
		akt.vyskocil = false
		akt.povyseni = nil
		local model = najitModel(akt)
		local level = model and model:GetAttribute("Level")
		if model and not akt.stary and typeof(level) == "number" and Druhy.faze(level) < faze then
			-- Jeste stoji model stare faze (server ho vymeni vzapeti). Jeho kopie odehraje zari a
			-- smrsknuti, novy model nastoupi az pri vyskoku: tvar se nezmeni driv nez velikost.
			local kopie = model:Clone()
			kopie.Name = "Before"
			kopie:SetAttribute("Rezie", nil)
			kopie.Parent = akt.slozka
			akt.stary = kopie
			akt.staraVyska = model:GetExtentsSize().Y
		elseif model then
			-- Model nove faze uz stoji: hned ho stahnout na starou velikost, at pred zari neproblikne velky
			prevzit(akt, model, t, rychlost)
		end
	elseif z.level > z.pred then
		akt.uroven = z.level
		local rust = akt.rust
		akt.povyseni = if rust and not akt.vyskocil then rust + VYSKOK + 0.6 else math.max(t, poJidle - 0.1)
	end

	local rust = akt.rust
	local pohyb = (jidlo :: number) + RADOST + RADOST_TRVA
	local konec = (jidlo :: number) + SRDCE + NEJVIC_SRDCI * SRDCE_ODSTUP + SRDCE_TRVA
	if rust then
		pohyb = math.max(pohyb, rust + VYSKOK + VYSKOK_TRVA)
		konec = math.max(konec, rust + VYSKOK + STITEK_TRVA + 0.3, rust + VYSKOK + 0.3 + NEJVIC_SRDCI * SRDCE_ODSTUP + SRDCE_TRVA)
	end
	local povyseni = akt.povyseni
	if povyseni then
		konec = math.max(konec, povyseni + POVYSENI_TRVA + 0.3)
	end
	akt.pohybDo = math.max(akt.pohybDo, pohyb)
	akt.konec = math.max(akt.konec, konec)

	if not bezi then
		bezi = true
		-- Pred kamerou a pred vykreslenim: vymeneny model se usadi driv, nez je poprve videt
		RunService:BindToRenderStep(JMENO_KROKU, Enum.RenderPriority.Camera.Value - 1, krok)
	end
end

function Krmeni.start()
	Sit.zprava("Krmeni").OnClientEvent:Connect(function(z: Zprava)
		if
			typeof(z) ~= "table"
			or typeof(z.majitel) ~= "number"
			or typeof(z.ostrov) ~= "number"
			or typeof(z.habitat) ~= "number"
			or typeof(z.tvor) ~= "number"
			or typeof(z.druh) ~= "string"
			or typeof(z.pred) ~= "number"
			or typeof(z.level) ~= "number"
		then
			return
		end
		prijmout(z)
	end)
end

return Krmeni
