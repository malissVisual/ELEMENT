--!strict
-- Krmeni, povyseni a dorustani mazlicka ve vybehu (zadani autora 20. 12.: "mazlicky musis vykrmit",
-- mlade -> junior -> dospely). Server po kazdem nakrmeni posle vsem zpravu Krmeni a klient ji prehraje:
--   krmeni      majitel hodi kostickovou bobuli (zadani autora 20. 12.: "abych videl, jak mu hazim jidlo,
--               on ho jde snist"): leti obloukem od jeho ruky do vybehu, mazlicek se k ni otoci, dojde si
--               pro ni, sni ji, poskoci radosti a vyleti srdicko. Dalsi krmeni behem toho hodi dalsi
--               bobuli vedle (nejvys tri najednou, srdicek nejvys tri). Kdyz majitel neni videt nebo
--               stoji daleko, bobule spadne shora jako driv. Mazlicek zustane stat tam, kde dojedl.
--               Vyhlizi ji s otevrenou pusou, zvyka, zaraduje se a olizne se (nalady v PohybMazlicka).
--   povyseni    uvnitr faze jen par zlatych jisker a male "Lv 3"
--   dorustani   do dalsi faze: mazlicek se vznese, toci se a pulzuje svetlem, kolem nej krouzi kostky
--               v barvach zivlu; pak se smrskne a vyskoci do nove velikosti
--               s prstencem hvezd, dospely zarve a sousede se raduji s nim; nad nim je 2 s stitek "Grew up!".
--               Kolem mazlicka se pri zari zveda svetelny zamotek, ktery pri vyskoku praskne.
--               Majitel to vidi jako kratky film (Sceny.film, asi 3,7 s): kamera pred mazlicka, ten se k ni
--               pri premene otoci, dole jmeno, nova faze a sila a zlato predtim a potom. Kdyz film nejde
--               (souboj, stavba, navsteva) nebo ho hrac preskoci pred vyskokem, dostane kartu nahore.
-- Vsechno je jen na pohled: o jidle, urovni i fazi rozhodl server a model ve vybehu uz stoji v nove
-- velikosti. Mistni dily lezi ve slozce workspace.PetCare, ktera po poslednim efektu zmizi.
-- S mazlickem pri tom hybe tento modul (atribut Rezie zastavi Controllers/Prochazka), velikost pri
-- dorustani kresli client/PohybMazlicka podle atributu Roste a RosteOd.
-- Dokud ma majitel otevrene okno krmeni (client/OknoKrmeni), hraje se jeho mazlickum vsechno bez zvuku, karty
-- a filmu (Krmeni.tise): stejnou chvili ukazuje okno a kamera filmu by ho zavrela.
-- Nahrazuje drivejsi sloup hvezdicek a zpravu "grew into" z Controllers/Efekty a zvuky urovne ze Zvuky.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local TreninkMazlicka = require(script.Parent.Parent.TreninkMazlicka)
local Prochazka = require(script.Parent.Prochazka)
local Zvuky = require(script.Parent.Zvuky)

local Krmeni = {}

local hrac = Players.LocalPlayer

local JMENO_SLOZKY = "PetCare"
local JMENO_KROKU = "PetCare"
local JMENO_CASTIC = "CareEffect"
local DOHLED = 220 -- dal od kamery se ve svete nic nehraje
local NAPIS_DOHLED = 110 -- napisy maji stalou velikost v pixelech, z vetsi dalky by jen prekazely
local SLYSET = 70 -- host dal od mazlicka krmeni neslysi

-- Krmeni: casy v sekundach
local LET_NEJMIN = 0.38 -- jak dlouho bobule leti od hrace (roste se vzdalenosti)
local LET_NEJVIC = 0.9
local PAD = 0.26 -- bobule bez hazejiciho pada shora
local ODRAZ = 0.14 -- po dopadu se splacne a odskoci
local OTOCKA = 0.18 -- mazlicek se k bobuli otoci
local CHUZE = 5.5 -- studu za sekundu, kdyz si pro bobuli jde
local JI_TRVA = 0.2 -- jedna bobule: zmensuje se a mizi
local RADOST_PO = 0.08 -- poskok radosti po poslednim soustu
local RADOST_TRVA = 0.42
local SRDCE_TRVA = 0.95
local SRDCE_ODSTUP = 0.14
local NEJVIC_SRDCI = 3
local NEJVIC_BOBULI = 3 -- vic jich najednou neleti ani nelezi; dalsi porce se jen pricte
local HOD_NEJDAL = 120 -- hazejici dal od vybehu: bobule pada shora

-- Okno krmeni je otevrene: mym mazlickum ve svete bez zvuku, karty a filmu
local potichu = false
function Krmeni.tise(ano: boolean)
	potichu = ano
end

-- Dorustani: casy od zacatku zare
local ZAR = 1.15 -- jak dlouho se rozsveci, nez se zacne smrskavat
local VYSKOK = ZAR + Pohyb.RUST_TRVA * Pohyb.RUST_SMRSK -- vyskoci do nove velikosti
local VYSKOK_TRVA = 0.5
local VZNOS = 1.3 -- jak vysoko se pri zari vznese
local KOSTEK = 8 -- krouzi kolem nej
local STITEK_TRVA = 2
local KARTA_TRVA = 2.6
local POVYSENI_TRVA = 1.1
-- Svetelny zamotek: prstence svitivych desek, ktere se pri zari zvednou od zeme
local PRSTENCU = 3
local DESEK = 6
-- Film majitele
local PRED_RUSTEM = 0.3 -- kamera vyjede uz s poslednim soustem
local FILM_PO = 2.2 -- jak dlouho po vyskoku jeste trva
local NAPIS_PO = 0.22
local FILM_POLE = 45
local FILM_SKLON = math.rad(15)
local FILM_DALKA = 140 -- postava dal od mazlicka film nedostane
-- Novy model ceka do vyskoku hluboko pod ostrovem (stary vzhled zatim hraje kopie); nad hranici,
-- pod kterou Roblox dily maze
local ODLOZIT = CFrame.new(0, -120, 0)

local BILA = Sceny.BILA
local ZLATA = Sceny.ZLATA
local RUZOVA = Color3.fromRGB(255, 62, 112)
local ven = Sceny.ven
local hladce = Sceny.hladce
local pruzne = Sceny.pruzne

type Zprava = { majitel: number, ostrov: number, habitat: number, tvor: number, druh: string, pred: number, level: number, mera: number }
type Srdce = { model: Model, od: number, strana: number }
-- Jedna hozena bobule: od = kdy vyletela, dopad = kdy dopadne, ji = kdy se do ni mazlicek pusti
type Bobule = { model: Model, od: number, dopad: number, odkud: Vector3?, kam: Vector3, ji: number, snedeno: number, kousnuto: boolean }

type Akt = {
	klic: string,
	z: Zprava,
	druh: Druhy.Druh,
	moje: boolean,
	obsah: Instance,
	slozka: Folder,
	model: Model?,
	posledni: Model?, -- predchozi model (server ho po zmene urovne vymeni), kvuli naladam
	zaklad: CFrame?, -- kde mazlicek stal, kdyz akt zacal (kolem toho se hybe)
	polomer: number,
	vyska: number,
	k: number, -- velikost efektu podle velikosti mazlicka
	barvy: { Color3 },
	konec: number,
	pohybDo: number, -- do kdy s mazlickem hybe tento modul
	-- krmeni
	krmi: boolean, -- uz dostal aspon jednu bobuli (casy niz plati)
	smer: CFrame?, -- kde stal, otoceny k mistu, kam bobule dopadaji
	otocOd: number, -- kdy se k nim zacal otacet
	cil: Vector3, -- kam bobule dopadaji
	cesta: number, -- kolik studu k nim ujde
	jdi: number, -- kdy vyrazi
	dosel: number, -- kdy u nich stoji
	bobule: { Bobule },
	hozeno: number, -- kolik bobuli uz v tomhle krmeni letelo (dalsi dopadaji vedle)
	snedeno: number, -- kdy doji posledni bobuli
	radost: number, -- kdy poskoci radosti
	raduje: boolean,
	srdce: { Srdce },
	dluh: number, -- kolik srdicek jeste vyleti
	srdciVen: number,
	srdceDalsi: number, -- nejdriv kdy smi vyletet dalsi srdicko
	srdcePo: number, -- pri dorustani srdicka pockaji az po vyskoku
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
	kostky: { Part },
	staraKostra: Pohyb.Kostra?,
	stary: Model?, -- kopie modelu ze stare faze: sviti a smrskava se, pri vyskoku ji vystrida novy model
	staraVyska: number,
	zare: Highlight?,
	zamotek: { Part },
	stitek: Part?,
	stitekOd: number,
	-- film majitele
	film: Sceny.Film?,
	filmZkousen: boolean,
	filmOd: number, -- zacatek zare, podle ktereho bezi zaber
	filmSmer: Vector3, -- od mazlicka ke kamere (vodorovne)
	filmZaber: number, -- kolik studu na vysku kamera zabere
	natoceni: number, -- o kolik se pri premene otocil ke kamere
	nahoru: number, -- jak vysoko nad zemi prave je
	urovenPred: number, -- pro srovnani sily
	napsano: boolean,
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
		if not potichu then
			Zvuky.hrat(jmeno)
		end
		return
	end
	local kamera = workspace.CurrentCamera
	local zaklad = a.zaklad
	if kamera and zaklad and (kamera.CFrame.Position - zaklad.Position).Magnitude <= SLYSET then
		Zvuky.hrat(jmeno)
	end
end

-- Odkud majitel hazi: prava ruka jeho postavy. nil = neni videt nebo stoji moc daleko.
local function ruka(majitel: number, cil: Vector3): Vector3?
	local kdo = Players:GetPlayerByUserId(majitel)
	local postava = kdo and kdo.Character
	if not postava then
		return nil
	end
	local dil = postava:FindFirstChild("RightHand") or postava:FindFirstChild("Right Arm") or postava:FindFirstChild("HumanoidRootPart")
	if not dil or not dil:IsA("BasePart") or (dil.Position - cil).Magnitude > HOD_NEJDAL then
		return nil
	end
	return dil.Position
end

-- Kde mazlicek v case t stoji na zemi (bez poskoku): otoci se k bobuli a dojde si pro ni.
local function stanoviste(a: Akt, t: number): CFrame?
	local zaklad = a.zaklad
	local smer = a.smer
	if not zaklad or not a.krmi or not smer then
		return zaklad
	end
	local otoceny = zaklad:Lerp(smer, hladce((t - a.otocOd) / OTOCKA))
	local u = if a.dosel > a.jdi then (t - a.jdi) / (a.dosel - a.jdi) elseif t >= a.jdi then 1 else 0
	return otoceny * CFrame.new(0, 0, -a.cesta * hladce(u))
end

-- Po krmeni zustane tam, kde dojedl, a odtud se zase prochazi (Controllers/Prochazka)
local function usadit(a: Akt, model: Model)
	local kde = stanoviste(a, math.huge)
	if kde then
		Prochazka.postavit(model, kde * CFrame.Angles(0, a.natoceni, 0))
	end
end

local function zahoditBobule(a: Akt)
	for _, b in a.bobule do
		b.model:Destroy()
	end
	table.clear(a.bobule)
end

local function najitModel(a: Akt): Model?
	local slozka = a.obsah:FindFirstChild("Habitat_" .. a.z.habitat)
	local model = slozka and slozka:FindFirstChild("Tvor_" .. a.z.tvor)
	-- Model, ktery ze serveru jeste nedorazil cely, se nebere (viz Prochazka.uplny)
	return if model and model:IsA("Model") and Prochazka.uplny(model) then model else nil
end

-- Kostka s napisem na neviditelne kotve nad mazlickem, v barve jeho zivlu. radky = { text, barva, velikost }.
local function tabule(a: Akt, jmeno: string, w: number, radky: { { any } }): Part
	local h = 9
	for _, radek in radky do
		h += radek[3] + 5
	end
	local dil = Sceny.kotva(a.slozka, "Sign", Vector3.zero)
	local gui = Instance.new("BillboardGui")
	gui.Name = jmeno
	gui.Size = UDim2.fromOffset(w + 8, h + 22)
	gui.SizeOffset = Vector2.new(0, 0.5) -- hrot miri na mazlicka i z dalky
	gui.LightInfluence = 0
	gui.MaxDistance = NAPIS_DOHLED
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Adornee = dil
	local obsah = Instance.new("Frame")
	obsah.Name = "Rows"
	obsah.BackgroundTransparency = 1
	obsah.AnchorPoint = Vector2.new(0.5, 1)
	obsah.Position = UDim2.fromScale(0.5, 1)
	obsah.Size = UDim2.fromScale(1, 1)
	obsah.Parent = gui
	local mera = Instance.new("UIScale")
	mera.Scale = 0.2
	mera.Parent = obsah
	local f = Styl.bublina(obsah, 4, 9, w, h, (a.barvy[1] or Styl.MODRA):Lerp(Styl.PANEL, 0.4))
	local y = 2
	for i, radek in radky do
		local napis = Styl.text(f, "Row" .. i, 6, y, w - 12, radek[3] + 5, radek[3], radek[2])
		Styl.obrys(napis, 2)
		napis.Text = radek[1]
		y += radek[3] + 5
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

local function ukazatKartu(druh: Druhy.Druh, pred: number, faze: number, urovenPred: number, uroven: number, idTvora: number)
	if potichu then
		return
	end
	local trenink = TreninkMazlicka.stupne(idTvora)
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
	ram.Size = UDim2.fromOffset(400, 64)
	local zivel = Druhy.BARVY_ELEMENTU[druh.elementy[1]] or Styl.MODRA
	ram.BackgroundColor3 = Styl.PANEL:Lerp(zivel, 0.2)
	ram.BorderSizePixel = 0
	ram.Parent = plocha
	Styl.zaoblit(ram, 14)
	Styl.vystupky(ram, zivel, 400, 6)
	Styl.plastika(ram, 64, 5)
	Styl.obtah(ram, Styl.INK, 2)
	local pop = Instance.new("UIScale")
	pop.Scale = 0.6
	pop.Parent = ram

	local stary = Obrazky.misto(ram, UDim2.fromOffset(30, 32), 40)
	stary.Name = "Before"
	Obrazky.portret(stary, druh.id, false, pred)
	local sipka = Instance.new("TextLabel")
	sipka.Name = "Arrow"
	sipka.BackgroundTransparency = 1
	sipka.AnchorPoint = Vector2.new(0.5, 0.5)
	sipka.Position = UDim2.fromOffset(64, 31)
	sipka.Size = UDim2.fromOffset(22, 26)
	sipka.Font = Enum.Font.GothamBold
	sipka.TextScaled = true
	sipka.Text = "→"
	sipka.TextColor3 = Styl.ZLATA
	sipka.Parent = ram
	local novy = Obrazky.misto(ram, UDim2.fromOffset(106, 30), 52)
	novy.Name = "After"
	Obrazky.portret(novy, druh.id, false, faze)

	local function radek(jmeno: string, text: string, barva: Color3, y: number, vyska: number, velikost: number)
		local napis = Styl.text(ram, jmeno, 140, y, 250, vyska, velikost, barva, Enum.TextXAlignment.Left)
		Styl.obrys(napis, 1.8)
		napis.Text = text
	end
	radek("Title", Texty.vyrostl(druh.jmeno, faze), Styl.ZLATA, 6, 26, 21)
	radek("Phases", `{Texty.VYROSTL_SILA} {Boj.bojovnik(druh, urovenPred, nil, trenink).sila}  →  {Boj.bojovnik(druh, uroven, nil, trenink).sila}`, Styl.KREM, 32, 23, 18)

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
-- Film dorustani: jen pro majitele, kamera a napis pres Sceny.film
------------------------------------------------------------------------

-- Odkud se kamera na mazlicka diva: zepredu vybehu (kulisy stoji u zadniho plotu), co nejbliz soucasnemu
-- pohledu hrace, a tak, aby mezi kamerou a mazlickem nestal strom ani dum
local function vybratSmer(a: Akt, stred: Vector3, dal: number): Vector3
	local kamera = workspace.CurrentCamera
	local slozka = a.obsah:FindFirstChild("Habitat_" .. a.z.habitat)
	local podlaha = slozka and slozka:GetAttribute("Podlaha")
	local vpred = if typeof(podlaha) == "CFrame" then podlaha.LookVector else Vector3.zAxis
	local odHrace = if kamera then (kamera.CFrame.Position - stred) * Vector3.new(1, 0, 1) else vpred
	odHrace = if odHrace.Magnitude > 0.5 then odHrace.Unit else vpred
	local kolem = RaycastParams.new()
	kolem.FilterType = Enum.RaycastFilterType.Exclude
	local mimo: { Instance } = {}
	for _, kdo in Players:GetPlayers() do
		if kdo.Character then
			table.insert(mimo, kdo.Character)
		end
	end
	kolem.FilterDescendantsInstances = mimo
	local nejlepsi, nejCena = vpred, math.huge
	for _, stupne in { 0, 25, -25, 50, -50, 75, -75 } do
		local smer = CFrame.Angles(0, math.rad(stupne), 0):VectorToWorldSpace(vpred)
		local cena = math.acos(math.clamp(smer:Dot(odHrace), -1, 1)) * 0.5 + math.abs(math.rad(stupne)) * 0.6
		local ke = smer * dal * math.cos(FILM_SKLON) + Vector3.new(0, dal * math.sin(FILM_SKLON), 0)
		if workspace:Raycast(stred, ke * 1.1, kolem) then
			cena += 10
		end
		if cena < nejCena then
			nejCena = cena
			nejlepsi = smer
		end
	end
	return nejlepsi
end

local function zaberFilmu(a: Akt): (CFrame?, number?, Vector3?)
	local cas = hodiny - a.filmOd
	local stoji = stanoviste(a, hodiny)
	if akty[a.klic] ~= a or not stoji or cas > VYSKOK + FILM_PO then
		return nil
	end
	-- Mazlicek sedi nad stredem obrazu, dole zbyva misto na jmeno a cisla
	local stred = stoji.Position + Vector3.new(0, a.filmZaber * 0.2, 0)
	local kam = stred + Vector3.new(0, a.nahoru * 0.6 - a.filmZaber * 0.11, 0)
	local dal = a.filmZaber / (2 * math.tan(math.rad(FILM_POLE / 2)))
	if cas < VYSKOK then
		dal *= 1.12 - 0.26 * hladce(cas / VYSKOK) -- k zamotku se pomalu priblizuje
	else
		dal *= 0.86 + 0.14 * ven((cas - VYSKOK) / 0.35) -- a pri vyskoku odskoci
	end
	local uhel = math.rad(-10 + 20 * math.clamp(cas / (VYSKOK + FILM_PO), 0, 1))
	local smer = CFrame.Angles(0, uhel, 0):VectorToWorldSpace(a.filmSmer)
	local kde = kam + smer * dal * math.cos(FILM_SKLON) + Vector3.new(0, dal * math.sin(FILM_SKLON), 0)
	return CFrame.lookAt(kde, kam), FILM_POLE, stred
end

local function zacitFilm(a: Akt, stoji: CFrame)
	a.filmZkousen = true
	local rust = a.rust
	local postava = hrac.Character
	if not rust or not postava or (postava:GetPivot().Position - stoji.Position).Magnitude > FILM_DALKA or not Sceny.muzeFilm(3) then
		return
	end
	local kamera = workspace.CurrentCamera
	local okno = if kamera then kamera.ViewportSize else Vector2.new(16, 9)
	local pomer = math.max(okno.X, 1) / math.max(okno.Y, 1)
	local vyska = math.max(a.vyska, a.staraVyska * 1.2)
	a.filmZaber = math.max(vyska / 0.4, a.polomer * 2 / (0.6 * pomer), 5)
	a.filmOd = rust
	local dal = a.filmZaber / (2 * math.tan(math.rad(FILM_POLE / 2)))
	a.filmSmer = vybratSmer(a, stoji.Position + Vector3.new(0, vyska * 0.5, 0), dal * 1.12)
	-- Pri premene se otoci celem ke kamere
	local mistne = stoji:VectorToObjectSpace(a.filmSmer)
	a.natoceni = math.atan2(-mistne.X, -mistne.Z)
	-- Panel vybehu vyzaduje tento modul, proto si ho bereme az tady
	local Panel = (require :: any)(script.Parent.VybehPanel)
	local panel = Panel.jeOtevreny()
	if panel then
		Panel.zavrit()
	end
	a.film = Sceny.film({
		jmeno = "GrowScene",
		vaha = 3,
		atribut = "PetCareSpeed",
		nejdele = 12,
		najezd = 0.5,
		ostrost = 16,
		vratitOkno = true,
		zaber = function()
			return zaberFilmu(a)
		end,
		konec = function()
			a.film = nil
			if panel then
				-- Az se kamera vrati: panel se pri cizi kamere sam zavira
				task.delay(0.7, function()
					if Sceny.muzeFilm(0) then
						Panel.otevrit(a.z.habitat)
					end
				end)
			end
		end,
	})
	if a.film then
		a.pohybDo = math.max(a.pohybDo, rust + VYSKOK + FILM_PO + 0.3)
		a.konec = math.max(a.konec, a.pohybDo + 0.1)
	else
		a.natoceni = 0
	end
end

-- Zamotek pri vyskoku praskne: desky odleti a zmizi
local function prasknout(a: Akt, stred: Vector3)
	for _, deska in a.zamotek do
		local ven_ = deska.Position - stred
		local smer = if ven_.Magnitude > 0.05 then ven_.Unit else Vector3.yAxis
		TweenService:Create(deska, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = deska.CFrame * CFrame.Angles(1.6, 0.8, 2.2) + smer * 5 * a.k + Vector3.new(0, 1.5 * a.k, 0),
			Size = deska.Size * 0.15,
			Transparency = 1,
		}):Play()
		Debris:AddItem(deska, 0.45)
	end
	table.clear(a.zamotek)
end

-- Desky zamotku: prstenec po prstenci se zvednou od zeme, toci se a tesne pred vyskokem se sevrou
local function kreslitZamotek(a: Akt, dt: number, stred: Vector3)
	local zacatek = ZAR * 0.3
	if dt < zacatek then
		return
	end
	local vyska = math.max(a.vyska, a.staraVyska) * 1.25
	local polomer = a.polomer + 0.45 * a.k
	if #a.zamotek == 0 then
		for i = 1, PRSTENCU * DESEK do
			local barva = (a.barvy[i % #a.barvy + 1]):Lerp(BILA, if i % 2 == 0 then 0.55 else 0.25)
			local deska = kostka(a.slozka, "Cocoon", Vector3.new(polomer * 1.1, vyska / PRSTENCU * 0.94, 0.16 * a.k), CFrame.new(stred), barva, Enum.Material.Neon)
			deska.Transparency = 1
			a.zamotek[i] = deska
		end
	end
	local v = (dt - zacatek) / (ZAR - zacatek)
	local sevrit = 1 - 0.22 * hladce((dt - ZAR) / (VYSKOK - ZAR))
	for i, deska in a.zamotek do
		local prstenec = math.floor((i - 1) / DESEK)
		local u = hladce((v - prstenec * 0.2) / 0.6)
		local uhel = ((i - 1) % DESEK) / DESEK * 2 * math.pi + prstenec * 0.5 + dt * 1.8
		local dal = polomer * (1.6 - 0.6 * u) * sevrit
		local y = vyska * ((prstenec + 0.5) / PRSTENCU - 0.08) - (1 - u) * vyska * 0.6
		deska.Transparency = 1 - 0.62 * u
		deska.CFrame = CFrame.new(stred + Vector3.new(0, y, 0)) * CFrame.Angles(0, uhel, 0) * CFrame.new(0, 0, -dal)
	end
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
	if model and model.Parent then
		if model:GetAttribute("Rezie") ~= nil then
			usadit(a, model)
		end
		model:SetAttribute("Rezie", nil)
	end
	a.slozka:Destroy()
end

-- Mazlicek ma novy model (server ho po zmene urovne stavi znovu): usadit ho na stare misto a do
-- spravne velikosti jeste pred prvnim snimkem, na kterem bude videt.
local function prevzit(a: Akt, model: Model, t: number, rychlost: number)
	local minuly = a.posledni
	if minuly and minuly ~= model then
		Pohyb.prenest(minuly, model)
	end
	a.model = model
	a.posledni = model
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

	local nahoru, sklon, kyv, kolem = 0, 0, 0, 0
	local dorusta = a.rust ~= nil
	-- Kde prave stoji na zemi (otoceny k bobuli, na ceste k ni nebo u ni)
	local stoji: CFrame = stanoviste(a, t) or zaklad

	-- Krmeni
	if a.krmi then
		for i = #a.bobule, 1, -1 do
			local b = a.bobule[i]
			local bobule = b.model
			if t < b.dopad then
				local u = math.clamp((t - b.od) / (b.dopad - b.od), 0, 1)
				local odkud = b.odkud
				bobule:ScaleTo(a.k)
				if odkud then
					-- Hod: oblouk od ruky, tim vyssi, cim dal hrac stoji
					local dalka = (b.kam - odkud).Magnitude
					local vyska = math.clamp(dalka * 0.22, 1.8, 9)
					local kde = odkud:Lerp(b.kam, u) + Vector3.new(0, 4 * u * (1 - u) * vyska, 0)
					bobule:PivotTo(CFrame.new(kde) * CFrame.Angles(u * 7, u * 5, 0))
				else
					bobule:PivotTo(CFrame.new(b.kam + Vector3.new(0, 5.5 * (1 - u * u), 0)) * CFrame.Angles(0, u * 5, 0))
				end
			elseif t < b.ji then
				-- Dopad: kratce se splacne a odskoci, pak lezi a ceka
				local u = math.clamp((t - b.dopad) / ODRAZ, 0, 1)
				bobule:ScaleTo(a.k)
				bobule:PivotTo(CFrame.new(b.kam + Vector3.new(0, math.sin(u * math.pi) * 0.22 * a.k, 0)))
			elseif t < b.snedeno then
				local u = (t - b.ji) / (b.snedeno - b.ji)
				bobule:ScaleTo(math.max(a.k * (1 - u), 0.02))
				bobule:PivotTo(CFrame.new(b.kam + Vector3.new(0, 0.25 * a.k * u, 0)))
				sklon = -0.24 * math.sin(u * math.pi)
			else
				bobule:Destroy()
				table.remove(a.bobule, i)
			end
			if t >= b.ji and not b.kousnuto then
				b.kousnuto = true
				a.dluh = math.min(a.dluh + 1, NEJVIC_SRDCI)
				a.srdceDalsi = math.max(a.srdceDalsi, b.snedeno + 0.1)
				zvuk(a, "krmeni")
				local kdo = a.stary or a.model
				if kdo then
					Pohyb.naladit(kdo, "zvyka", b.snedeno - t + 0.35)
				end
				Sceny.castice(JMENO_CASTIC, b.kam + Vector3.new(0, 0.4 * a.k, 0), {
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
		end
		if t >= a.jdi and t < a.dosel then
			-- Jde si pro ni drobnymi poskoky
			local u = (t - a.jdi) / (a.dosel - a.jdi)
			local kroku = math.max(1, math.floor(a.cesta / (1.3 * a.k) + 0.5))
			nahoru = math.abs(math.sin(u * math.pi * kroku)) * 0.32 * a.k
		elseif not dorusta and t >= a.radost and t < a.radost + RADOST_TRVA then
			-- Radost: jen kdyz hned potom nedorusta (to ma vlastni vyskok)
			local u = (t - a.radost) / RADOST_TRVA
			nahoru = math.sin(u * math.pi) * 1.05 * a.k
			kyv = math.sin(u * math.pi * 2) * 0.14
		end
		if not dorusta and not a.raduje and t >= a.radost then
			a.raduje = true
			local kdo = a.model
			if kdo then
				Pohyb.naladit(kdo, "radost", RADOST_TRVA + 0.25)
				Pohyb.naladit(kdo, "oblizne", 1, RADOST_TRVA + 0.25)
			end
		end
		-- Srdicka: za kazde sousto jedno, nejvys tri najednou. Pri dorustani az po vyskoku.
		local smi = t >= a.srdceDalsi and t >= a.srdcePo and not (a.rust ~= nil and not a.vyskocil)
		if smi and a.dluh > 0 and #a.srdce < NEJVIC_SRDCI then
			a.dluh -= 1
			a.srdciVen += 1
			a.srdceDalsi = t + SRDCE_ODSTUP
			local strana = (a.srdciVen - 1) % 3
			table.insert(a.srdce, { model = postavitSrdce(a.slozka), od = t, strana = if strana == 0 then 0 elseif strana == 1 then -1 else 1 })
		end
	end

	-- Dorustani
	local rust = a.rust
	if a.vyskocil then
		kolem = a.natoceni
	end
	if rust and a.moje and not a.filmZkousen and t >= rust - PRED_RUSTEM then
		if potichu then
			a.filmZkousen = true -- promenu prave ukazuje okno krmeni
		else
			zacitFilm(a, stoji)
		end
	end
	if a.film and not a.napsano and a.vyskocil and t >= a.filmOd + VYSKOK + NAPIS_PO then
		a.napsano = true
		local trenink = TreninkMazlicka.stupne(a.z.tvor)
		Sceny.napsat(a.film, {
			maly = `{Texty.FAZE[a.rustPred] or ""}  →  {Texty.FAZE[a.rustFaze] or ""}`,
			velky = Texty.vyrostl(a.druh.jmeno, a.rustFaze),
			srovnani = {
				{ klic = "Souboj", popis = Texty.VYROSTL_SILA, od = Boj.bojovnik(a.druh, a.urovenPred, nil, trenink).sila, na = Boj.bojovnik(a.druh, a.rustLevel, nil, trenink).sila },
				{ klic = "Zlato", popis = Texty.VYROSTL_ZLATO, od = Druhy.prijem(a.druh, a.urovenPred, trenink), na = Druhy.prijem(a.druh, a.rustLevel, trenink) },
			},
		})
	end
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
			local sila: number
			if dt < ZAR then
				-- Pulzuje cim dal rychleji
				local u = dt / ZAR
				sila = (0.25 + 0.5 * u) * (0.72 + 0.28 * math.sin(dt * (9 + 16 * u)))
			else
				sila = if dt < VYSKOK then 0.85 else 0.85 * (1 - (dt - VYSKOK) / 0.4)
			end
			if sila <= 0 then
				a.zare = nil
				zare:Destroy()
			else
				zare.FillTransparency = 1 - sila
				zare.OutlineTransparency = 1 - math.min(1, sila * 1.3)
			end
		end
		if dt >= 0 and dt < VYSKOK then
			-- Vznese se, dvakrat se otoci a kostky v barvach zivlu se k nemu stahuji
			local u = math.clamp(dt / ZAR, 0, 1)
			nahoru = VZNOS * a.k * hladce(u) + 0.08 * math.sin(dt * 9)
			kolem = (4 * math.pi + a.natoceni) * u * u
			if #a.kostky == 0 then
				for i = 1, KOSTEK do
					local barva = if i % 3 == 0 then ZLATA else a.barvy[i % #a.barvy + 1]
					a.kostky[i] = kostka(a.slozka, "Spark", Vector3.one * 0.3 * a.k, CFrame.new(stoji.Position), barva, Enum.Material.Neon)
				end
			end
			local v = math.clamp(dt / VYSKOK, 0, 1)
			for i, p in a.kostky do
				local uhel = i / KOSTEK * 2 * math.pi + dt * (3 + 7 * v)
				local dal = (a.polomer + 1.1 * a.k) * math.sin(math.min(1, v * 1.6 + 0.15) * math.pi * 0.5) * (1 - 0.75 * v * v * v)
				p.CFrame = CFrame.new(stoji.Position + Vector3.new(math.cos(uhel) * dal, nahoru + a.vyska * (0.1 + 0.8 * ((i / KOSTEK + v * 1.5) % 1)), math.sin(uhel) * dal))
					* CFrame.Angles(uhel, uhel * 2, 0)
			end
			kreslitZamotek(a, dt, stoji.Position + Vector3.new(0, nahoru, 0))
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
				a.staraKostra = nil
				kopie:Destroy()
				if zare then
					zare.Adornee = a.model
				end
			end
			for _, p in a.kostky do
				p:Destroy()
			end
			table.clear(a.kostky)
			local nad = stoji.Position + Vector3.new(0, a.vyska * 0.5, 0)
			hvezdy(a, nad)
			local novy = a.model
			if novy then
				-- Do konce rustu kresli obycejne, vyraz prijde s dopadem
				local po = VYSKOK_TRVA + 0.1
				if a.rustFaze >= 3 then
					Pohyb.naladit(novy, "rev", 0.85, po)
					po += 0.85
				end
				Pohyb.naladit(novy, "radost", 1.1, po)
				Pohyb.naladit(novy, "mava", 1.2, po + 1.1)
			end
			Prochazka.oslava(stoji.Position, 14, 1.6, a.model)
			zvuk(a, "rust")
			local stary = a.stitek
			if stary then
				stary:Destroy()
			end
			a.stitek = tabule(a, "GrewUp", 140, {
				{ Texty.VYROSTL, Styl.ZLATA, 24 },
				{ Texty.FAZE[a.rustFaze] or "", Styl.KREM, 18 },
			})
			a.stitekOd = t
			local gui = (a.stitek :: Part):FindFirstChildOfClass("BillboardGui")
			if gui then
				gui:SetAttribute("Faze", a.rustFaze)
			end
			if a.film then
				Sceny.zablesk(a.film, 0.75, 0.45)
				Sceny.otrast(a.film, if a.rustFaze >= 3 then 0.5 else 0.28)
			elseif a.moje then
				ukazatKartu(a.druh, a.rustPred, a.rustFaze, a.urovenPred, a.rustLevel, a.z.tvor)
			end
			prasknout(a, stoji.Position + Vector3.new(0, nahoru + a.vyska * 0.5, 0))
		end
		if dt >= VYSKOK and dt < VYSKOK + VYSKOK_TRVA then
			local u = (dt - VYSKOK) / VYSKOK_TRVA
			nahoru = VZNOS * a.k * (1 - u) ^ 2 + math.sin(u * math.pi) * (1 + 0.5 * a.rustFaze)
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
		local nad = stoji.Position + Vector3.new(0, a.vyska + 0.4, 0)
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
		a.cislo = tabule(a, "LevelUp", 66, { { Texty.urovenKratce(a.uroven), Styl.ZLATA, 19 } })
		a.cisloOd = t
	end

	a.nahoru = nahoru
	-- Mazlicek: po dobu pohybu ho drzi tento modul
	local tvor = a.model
	if tvor then
		if t < a.pohybDo then
			local postoj = stoji * CFrame.new(0, nahoru, 0) * CFrame.Angles(0, kolem, 0) * CFrame.Angles(sklon, 0, kyv)
			local kopie = a.stary
			tvor:SetAttribute("Rezie", os.clock() + 0.3)
			if kopie then
				local dtR = if rust then t - rust else -1
				if dtR > ZAR then
					kopie:ScaleTo(1 - (1 - Pohyb.RUST_STAH) * hladce((dtR - ZAR) / (VYSKOK - ZAR)))
				end
				kopie:PivotTo(postoj)
				local kostra = a.staraKostra
				if kostra and dtR < ZAR then
					local kamera = workspace.CurrentCamera
					local dal = if kamera then (kamera.CFrame.Position - postoj.Position).Magnitude else 0
					Pohyb.zij(kostra, os.clock(), 0, false, dal * 0.6, if dtR > 0 then "premena" else nil)
				elseif kostra then
					a.staraKostra = nil
					Pohyb.vychozi(kostra) -- smrskava se cely model, dily musi byt na svych mistech
				end
				tvor:PivotTo(ODLOZIT * postoj)
			else
				tvor:PivotTo(postoj)
			end
		elseif tvor:GetAttribute("Rezie") ~= nil then
			tvor:SetAttribute("Rezie", nil)
			usadit(a, tvor)
		end
		if rychlost ~= 1 and rust and not a.vyskocil and tvor:GetAttribute("Roste") ~= nil then
			-- Zpomalena scena ve Studiu: rust se ridi skutecnym casem, proto ho drzime podle casu sceny
			tvor:SetAttribute("Roste", os.clock() + (rust + ZAR - t) / math.max(rychlost, 0.01))
		end
	end

	-- Napisy a srdicka jdou s mazlickem
	local videt = a.stary or tvor
	local hlava = (if videt then videt:GetPivot().Position else stoji.Position) + Vector3.new(0, a.vyska, 0)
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
		if potichu then
			return -- povyseni ukaze okno krmeni
		elseif moje and faze > fazePred then
			Zvuky.hrat("rust")
			ukazatKartu(druh, fazePred, faze, z.pred, z.level, z.tvor)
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
			posledni = nil,
			zaklad = nil,
			polomer = 1,
			vyska = 1.5,
			k = 1,
			barvy = barvy,
			konec = t,
			pohybDo = t,
			krmi = false,
			smer = nil,
			otocOd = t,
			cil = Vector3.zero,
			cesta = 0,
			jdi = t,
			dosel = t,
			bobule = {},
			hozeno = 0,
			snedeno = t,
			radost = t,
			raduje = false,
			srdce = {},
			dluh = 0,
			srdciVen = 0,
			srdceDalsi = t,
			srdcePo = t,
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
			kostky = {},
			staraKostra = nil,
			stary = nil,
			staraVyska = 0,
			zare = nil,
			zamotek = {},
			stitek = nil,
			stitekOd = 0,
			film = nil,
			filmZkousen = false,
			filmOd = 0,
			filmSmer = Vector3.zAxis,
			filmZaber = 8,
			natoceni = 0,
			nahoru = 0,
			urovenPred = z.pred,
			napsano = false,
		}
		akty[klic] = novy
		a = novy
	end
	local akt = a :: Akt
	akt.z = z
	local rychlost = Sceny.rychlost("PetCareSpeed")

	-- Krmeni: kazda porce je jedna hozena bobule. Dokud se mazlicek hybe (jde, ji, raduje se, dorusta),
	-- dalsi bobule dopadaji vedle prvni a sni je po rade; nad NEJVIC_BOBULI se porce jen pricte.
	if akt.krmi and t < akt.pohybDo and akt.zaklad then
		if #akt.bobule < NEJVIC_BOBULI then
			akt.hozeno += 1
			-- Vedle prvni: stridave vlevo a vpravo od smeru, kterym mazlicek prisel
			local smer = akt.smer or (akt.zaklad :: CFrame)
			local strana = if akt.hozeno % 2 == 0 then 1 else -1
			local kam = akt.cil + smer.RightVector * (strana * 0.55 * akt.k * math.ceil((akt.hozeno - 1) / 2))
			local odkud = ruka(z.majitel, kam)
			local let = if odkud then math.clamp(0.3 + (kam - odkud).Magnitude / 60, LET_NEJMIN, LET_NEJVIC) else PAD
			local ji = math.max(t + let, akt.snedeno, akt.dosel) + 0.04
			table.insert(akt.bobule, { model = postavitBobuli(akt.slozka), od = t, dopad = t + let, odkud = odkud, kam = kam, ji = ji, snedeno = ji + JI_TRVA, kousnuto = false })
			akt.snedeno = ji + JI_TRVA
		else
			akt.dluh = math.min(akt.dluh + 1, NEJVIC_SRDCI)
		end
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
		zahoditBobule(akt)
		akt.natoceni = 0
		akt.krmi = true
		akt.smer = nil
		akt.cesta = 0
		akt.hozeno = 1
		akt.dluh = 0
		akt.otocOd = t
		akt.jdi = t
		akt.dosel = t
		akt.snedeno = t + 0.3
		local zaklad = akt.zaklad
		if zaklad then
			local stoji = zaklad.Position
			-- Kam dopadne: kus pred mazlickem smerem k hazejicimu, uvnitr plochy, po ktere smi chodit
			local kam = (zaklad * CFrame.new(0, 0, -(akt.polomer + 0.75 * akt.k))).Position
			local odkud = ruka(z.majitel, stoji)
			local mez = slozkaHabitatu and slozkaHabitatu:GetAttribute("Vybeh")
			if odkud then
				local ja = podlaha:PointToObjectSpace(stoji)
				local on = podlaha:PointToObjectSpace(odkud)
				local dx, dz = on.X - ja.X, on.Z - ja.Z
				local d = math.sqrt(dx * dx + dz * dz)
				if d > 0.5 then
					local krok = math.min(d - 1.5, akt.polomer + 2.6 * akt.k)
					local x, zz = ja.X + dx / d * krok, ja.Z + dz / d * krok
					if typeof(mez) == "number" then
						x = math.clamp(x, -mez, mez)
						zz = math.clamp(zz, -mez, mez - 1.8)
					end
					kam = podlaha:PointToWorldSpace(Vector3.new(x, ja.Y, zz))
				end
			end
			local vodorovne = Vector3.new(kam.X - stoji.X, 0, kam.Z - stoji.Z)
			if vodorovne.Magnitude > 0.05 then
				akt.smer = CFrame.lookAt(stoji, stoji + vodorovne)
			end
			-- Zastavi tak, aby mel bobuli u tlamy
			akt.cesta = math.max(0, vodorovne.Magnitude - (akt.polomer + 0.35 * akt.k))
			akt.cil = kam
			local let = if odkud then math.clamp(0.3 + (kam - odkud).Magnitude / 60, LET_NEJMIN, LET_NEJVIC) else PAD
			akt.jdi = t + math.max(OTOCKA, let - 0.12)
			akt.dosel = akt.jdi + (if akt.cesta > 0 then math.clamp(akt.cesta / CHUZE, 0.16, 0.7) else 0)
			local ji = math.max(t + let + ODRAZ * 0.5, akt.dosel) + 0.04
			table.insert(akt.bobule, { model = postavitBobuli(akt.slozka), od = t, dopad = t + let, odkud = odkud, kam = kam, ji = ji, snedeno = ji + JI_TRVA, kousnuto = false })
			akt.snedeno = ji + JI_TRVA
		end
	end
	akt.radost = akt.snedeno + RADOST_PO
	akt.raduje = false
	local jedlik = akt.model
	local posledniBobule = akt.bobule[#akt.bobule]
	if jedlik and posledniBobule and akt.rust == nil and #akt.bobule == 1 then
		Pohyb.naladit(jedlik, "ceka", math.max(0.1, posledniBobule.ji - t))
	end
	local poJidle = akt.snedeno + 0.04

	if faze > fazePred then
		-- Dorustani zacne, az bobuli sni. Kdyz uz dorusta, zacne znovu od zare.
		akt.rust = math.max(t, poJidle)
		akt.srdcePo = (akt.rust :: number) + VYSKOK + 0.12
		akt.rustFaze = faze
		akt.rustPred = fazePred
		akt.rustOd = if typeof(z.mera) == "number" then math.clamp(z.mera, 0.4, 1) else 0.78
		akt.rustLevel = z.level
		if akt.film then
			akt.filmOd = akt.rust :: number -- dalsi faze behem filmu: zaber zacne znovu
		else
			akt.urovenPred = z.pred
			akt.filmZkousen = false
			akt.natoceni = 0
		end
		akt.napsano = false
		akt.vyskocil = false
		akt.povyseni = nil
		local model = najitModel(akt)
		local level = model and model:GetAttribute("Level")
		if model and not akt.stary and typeof(level) == "number" and Druhy.faze(level) < faze then
			-- Jeste stoji model stare faze (server ho vymeni vzapeti). Jeho kopie odehraje zari a
			-- smrsknuti, novy model nastoupi az pri vyskoku: tvar se nezmeni driv nez velikost.
			-- Kopie musi vzniknout ze zakladniho postoje, jinak by si zapamatovala rozzvykanou pusu
			Prochazka.vychozi(model)
			local kopie = model:Clone()
			kopie.Name = "Before"
			kopie:SetAttribute("Rezie", nil)
			kopie.Parent = akt.slozka
			akt.stary = kopie
			akt.staraKostra = Pohyb.priprav(kopie)
			Pohyb.prenest(model, kopie)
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
	local pohyb = akt.radost + RADOST_TRVA
	local konec = akt.radost + 0.1 + NEJVIC_SRDCI * SRDCE_ODSTUP + SRDCE_TRVA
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
	TreninkMazlicka.start()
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
