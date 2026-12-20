--!strict
-- Okno My Pets (napad autora N5d, 20. 12.: "svoje mazlicky udelat vlastni menu a v tom collection book
-- nekde v rohu"). Bydli v zalozce okna Hud (dlazdice Pets, drive Collection); Hud mu da ramecek a par
-- svych funkci (Kniha.Okno). Karta mazlicka: portret podle faze, jmeno, uroven, pruh do dalsi urovne
-- s cisly, co zbyva do dalsi faze, kde bydli, tlacitko Find (natoci kameru k mazlickovi, ukaze nad nim
-- sipku a zblizka otevre panel jeho vybehu) a Feed (jedna davka, rozhoduje server).
-- V rohu je tlacitko knihy (Controllers/Kniha) s poctem objevenych druhu; novy objev ho na chvili
-- zvyrazni a Hud podle Mazlicci.novinka() rozsviti odznak na dlazdici.
-- Vykon: karet je v okne jen tolik, kolik je videt (6 kusu), a po zprave Stav se jen prepisou texty.
-- Se 24 mazlicky tak prekresleni nestoji vic nez s jednim.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Kniha = require(script.Parent.Kniha)
local VybehPanel = require(script.Parent.VybehPanel)

local Mazlicci = {}

type Stav = Kniha.Stav
type Tvor = { id: number, druh: string, level: number, xp: number, domov: number }

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local TMAVA = rgb(21, 36, 61)
local SEDA = rgb(39, 62, 92)
local ZELENA = rgb(36, 173, 105)
local VYPNUTA = rgb(110, 116, 130)
local ZLATA = rgb(255, 200, 40)
local SEDY_TEXT = rgb(170, 178, 200)

local VYSKA = 68 -- vyska karty v bodech navrhu
local ROZTEC = 74 -- karta a mezera
local KARET = 6 -- kolik karet okno drzi (videt jsou nejvys ctyri a kus pate)
local NOVINKA_TRVA = 20 -- jak dlouho po objevu sviti odznak na dlazdici (sekundy)
local SIPKA_TRVA = 5

type Karta = {
	ram: Frame,
	portret: Frame,
	jmeno: TextLabel,
	vypln: Frame,
	cisla: TextLabel,
	info: TextLabel,
	najit: TextButton,
	krmit: TextButton,
	max: TextLabel,
	tvor: number, -- id mazlicka na karte (0 = zadny)
	podpis: string,
}

local nove: { [string]: boolean } = {} -- druhy objevene od posledniho otevreni knihy
local novinkaDo = 0

-- Sviti jeste novy objev? (odznak na dlazdici Pets)
function Mazlicci.novinka(): boolean
	return os.clock() < novinkaDo and next(nove) ~= nil
end

local function modelTvora(tvor: Tvor): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local slozka = obsah and obsah:FindFirstChild("Habitat_" .. tvor.domov)
	local model = slozka and slozka:FindFirstChild("Tvor_" .. tvor.id)
	return if model and model:IsA("Model") then model else nil
end

-- Sipka se jmenem nad mazlickem: par sekund ukazuje, kde je (i pres pul ostrova)
local sipka: Part? = nil
local sipkaPoradi = 0
local function ukazatSipku(model: Model, jmeno: string)
	local stara = sipka
	if stara then
		stara:Destroy()
	end
	sipkaPoradi += 1
	local poradi = sipkaPoradi
	local dil = Instance.new("Part")
	dil.Name = "PetFinder"
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.Transparency = 1
	dil.Size = Vector3.one
	local gui = Instance.new("BillboardGui")
	gui.Name = "Arrow"
	gui.Size = UDim2.fromOffset(150, 64)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 700
	gui.Adornee = dil
	local napis = Instance.new("TextLabel")
	napis.Name = "Name"
	napis.BackgroundTransparency = 1
	napis.Size = UDim2.new(1, 0, 0, 30)
	napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	napis.TextSize = 22
	napis.TextColor3 = rgb(255, 222, 77)
	napis.TextStrokeColor3 = TMAVA
	napis.TextStrokeTransparency = 0
	napis.Text = jmeno
	napis.Parent = gui
	local hrot = Instance.new("TextLabel")
	hrot.Name = "Tip"
	hrot.BackgroundTransparency = 1
	hrot.Position = UDim2.fromOffset(0, 26)
	hrot.Size = UDim2.new(1, 0, 0, 38)
	hrot.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	hrot.TextSize = 38
	hrot.TextColor3 = rgb(255, 222, 77)
	hrot.TextStrokeColor3 = TMAVA
	hrot.TextStrokeTransparency = 0
	hrot.Text = "v"
	hrot.Parent = gui
	gui.Parent = dil
	dil.Parent = workspace
	sipka = dil
	local od = os.clock()
	local spojeni: RBXScriptConnection
	spojeni = RunService.Heartbeat:Connect(function()
		local t = os.clock() - od
		if sipkaPoradi ~= poradi or t > SIPKA_TRVA or not model.Parent then
			spojeni:Disconnect()
			if sipka == dil then
				sipka = nil
			end
			dil:Destroy()
			return
		end
		local vyska = model:GetExtentsSize().Y
		dil.Position = model:GetPivot().Position + Vector3.new(0, vyska + 1.2 + math.abs(math.sin(t * 5)) * 0.8, 0)
	end)
end

-- Natoci volnou kameru od postavy smerem k mazlickovi (vzdalenost kamery zustane)
local function natocitKameru(kde: Vector3)
	local kamera = workspace.CurrentCamera
	if not kamera or kamera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local ohnisko = kamera.Focus.Position
	local smer = Vector3.new(kde.X - ohnisko.X, 0, kde.Z - ohnisko.Z)
	if smer.Magnitude < 1 then
		return
	end
	local dalka = math.clamp((kamera.CFrame.Position - ohnisko).Magnitude, 8, 60)
	local pohled = (smer.Unit + Vector3.new(0, -0.38, 0)).Unit
	-- Na dotykovem zarizeni se vychozi kamera (Follow) do pul sekundy vraci za zada postavy. Postava se proto
	-- otoci k mazlickovi taky, kamera pak za ni zustane stat.
	local postava = Players.LocalPlayer.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if koren and koren:IsA("BasePart") and clovek and clovek.SeatPart == nil and clovek.MoveDirection.Magnitude < 0.1 then
		koren.CFrame = CFrame.lookAt(koren.Position, koren.Position + smer.Unit)
	end
	kamera.CFrame = CFrame.lookAt(ohnisko - pohled * dalka, ohnisko)
end

-- Ukaze mazlicka kamerou. Na PC staci kameru natocit. Dotykova kamera si drzi vlastni smer a do pul
-- sekundy se vrati (overeno na simulovanem iPhonu 16): kdyz mazlicek po chvili na obrazovce neni,
-- kamera ho na SLEDOVANI sekund sleduje misto postavy. Krok hrace nebo konec doby ji vrati.
local SLEDOVANI = 3.5
local sledovaniPoradi = 0
local function ukazatKamerou(model: Model)
	natocitKameru(model:GetPivot().Position)
	sledovaniPoradi += 1
	local poradi = sledovaniPoradi
	task.delay(0.35, function()
		local kamera = workspace.CurrentCamera
		if poradi ~= sledovaniPoradi or not kamera or kamera.CameraType ~= Enum.CameraType.Custom or not model:IsDescendantOf(workspace) then
			return
		end
		local bod = kamera:WorldToViewportPoint(model:GetPivot().Position)
		local okno = kamera.ViewportSize
		if bod.Z > 0 and bod.X > okno.X * 0.1 and bod.X < okno.X * 0.9 and bod.Y > okno.Y * 0.1 and bod.Y < okno.Y * 0.9 then
			return -- natoceni drzi, mazlicek je videt
		end
		local postava = Players.LocalPlayer.Character
		local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
		local cil = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		if not clovek or not cil or kamera.CameraSubject ~= clovek then
			return
		end
		kamera.CameraSubject = cil
		local od = os.clock()
		while os.clock() - od < SLEDOVANI and poradi == sledovaniPoradi and cil:IsDescendantOf(workspace)
			and kamera.CameraSubject == cil and kamera.CameraType == Enum.CameraType.Custom and clovek.MoveDirection.Magnitude < 0.1 do
			task.wait(0.1)
		end
		-- Jina scena si mezitim mohla vzit kameru po svem: vraci se jen predmet, ktery nastavila tahle funkce
		if kamera.CameraSubject == cil or kamera.CameraSubject == nil then
			local ted = Players.LocalPlayer.Character
			kamera.CameraSubject = (ted and ted:FindFirstChildOfClass("Humanoid")) or clovek
		end
	end)
end

-- rodic = obsah zalozky v okne Hud (672 x 308 bodu navrhu)
function Mazlicci.postavit(rodic: Frame, okno: Kniha.Okno)
	local text, tlacitko, prst, zaoblit = okno.text, okno.tlacitko, okno.prst, okno.zaoblit

	local seznamStrana = Instance.new("Frame")
	seznamStrana.Name = "List"
	seznamStrana.Size = UDim2.fromScale(1, 1)
	seznamStrana.BackgroundTransparency = 1
	seznamStrana.Parent = rodic
	local knihaStrana = Instance.new("Frame")
	knihaStrana.Name = "Book"
	knihaStrana.Size = UDim2.fromScale(1, 1)
	knihaStrana.BackgroundTransparency = 1
	knihaStrana.Visible = false
	knihaStrana.Parent = rodic

	local function ukazatSeznam()
		knihaStrana.Visible = false
		seznamStrana.Visible = true
	end
	local kniha = Kniha.postavit(knihaStrana, okno, ukazatSeznam, nove)
	-- Okno se vzdy otevira na seznamu mazlicku
	rodic:GetPropertyChangedSignal("Visible"):Connect(function()
		if not rodic.Visible then
			ukazatSeznam()
		end
	end)

	-- Hlavicka: pocet mazlicku, okno Breed a v rohu kniha
	local pocet = text(seznamStrana, 21, Enum.TextXAlignment.Left)
	pocet.Name = "Count"
	pocet.Position = UDim2.fromOffset(6, 0)
	pocet.Size = UDim2.new(1, -360, 0, 48)
	Obrazky.limit(pocet, 21)
	local krizit = tlacitko(seznamStrana, Texty.OKNO_KRIZENI, rgb(200, 90, 200))
	krizit.Name = "Breed"
	krizit.AnchorPoint = Vector2.new(1, 0)
	krizit.Position = UDim2.new(1, -182, 0, 0)
	krizit.Size = UDim2.fromOffset(150, 48)
	krizit.TextSize = 18
	Obrazky.vedle(krizit, "Krizeni", 24)
	-- Plocha pro prst 44 px: nad tlacitkem lezi krizek okna, proto se pridava hlavne dolu (seznam zacina o 12 niz)
	prst(krizit, okno.otevritKrizeni, 13)
	local knizka = tlacitko(seznamStrana, "", rgb(176, 122, 70))
	knizka.Name = "BookButton"
	knizka.AnchorPoint = Vector2.new(1, 0)
	knizka.Position = UDim2.new(1, 0, 0, 0)
	knizka.Size = UDim2.fromOffset(174, 48)
	knizka.TextSize = 18
	Obrazky.vedle(knizka, "Kniha", 28)
	local zare = Instance.new("UIStroke")
	zare.Color = rgb(255, 222, 77)
	zare.Thickness = 0
	zare.ApplyStrokeMode = Enum.ApplyStrokeMode.Border -- bez toho by se obtahl napis, ne tlacitko
	zare.Parent = knizka
	local novyStitek = text(knizka, 14)
	novyStitek.Name = "New"
	novyStitek.AnchorPoint = Vector2.new(1, 0)
	novyStitek.Position = UDim2.new(1, 8, 0, -9)
	novyStitek.Size = UDim2.fromOffset(48, 20)
	novyStitek.BackgroundTransparency = 0
	novyStitek.BackgroundColor3 = rgb(255, 222, 77)
	novyStitek.TextColor3 = TMAVA
	novyStitek.Text = Texty.KNIHA_NOVY
	novyStitek.ZIndex = 4
	novyStitek.Visible = false
	zaoblit(novyStitek, 8)
	prst(knizka, function()
		seznamStrana.Visible = false
		knihaStrana.Visible = true
		kniha.otevrit(nil)
	end, 13)
	okno.obnovovat(function()
		krizit.Text = if okno.vejceVChovne() then Texty.VYZVEDNOUT else Texty.OKNO_KRIZENI
		local sviti = next(nove) ~= nil
		novyStitek.Visible = sviti
		-- Zare kolem knihy pulzuje, dokud hrac novy druh neuvidi
		zare.Thickness = if sviti then 2 + math.abs(math.sin(os.clock() * 4)) * 2 else 0
	end)

	local prazdno = text(seznamStrana, 19)
	prazdno.Name = "Empty"
	prazdno.Position = UDim2.fromOffset(20, 90)
	prazdno.Size = UDim2.new(1, -40, 0, 80)
	prazdno.TextWrapped = true
	prazdno.TextColor3 = SEDY_TEXT
	prazdno.Text = Texty.MAZLICCI_ZADNI
	prazdno.Visible = false

	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "Pets"
	seznam.Position = UDim2.fromOffset(0, 60)
	seznam.Size = UDim2.new(1, 0, 1, -60)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 6
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = seznamStrana
	-- Znacka na zacatku platna: podle ni pozname, kam az hrac seznam posunul (v bodech navrhu)
	local zacatek = Instance.new("Frame")
	zacatek.Name = "Top"
	zacatek.Size = UDim2.fromOffset(1, 1)
	zacatek.BackgroundTransparency = 1
	zacatek.Parent = seznam

	local karty: { Karta } = {}
	local function novaKarta(cislo: number): Karta
		local ram = Instance.new("Frame")
		ram.Name = "Card" .. cislo
		ram.Size = UDim2.new(1, -10, 0, VYSKA)
		ram.BackgroundColor3 = SEDA
		ram.Visible = false
		ram.Parent = seznam
		zaoblit(ram, 12)
		local portret = Obrazky.misto(ram, UDim2.new(0, 31, 0.5, 0), 54)
		local jmeno = text(ram, 20, Enum.TextXAlignment.Left)
		jmeno.Name = "Name"
		jmeno.Position = UDim2.fromOffset(62, 6)
		jmeno.Size = UDim2.fromOffset(204, 26)
		Obrazky.limit(jmeno, 20)
		local pruh = Instance.new("Frame")
		pruh.Name = "Bar"
		pruh.Position = UDim2.fromOffset(62, 38)
		pruh.Size = UDim2.fromOffset(204, 20)
		pruh.BackgroundColor3 = TMAVA
		pruh.BorderSizePixel = 0
		pruh.Parent = ram
		zaoblit(pruh, 8)
		local vypln = Instance.new("Frame")
		vypln.Name = "Fill"
		vypln.Size = UDim2.fromScale(0, 1)
		vypln.BackgroundColor3 = ZELENA
		vypln.BorderSizePixel = 0
		vypln.Parent = pruh
		zaoblit(vypln, 8)
		local cisla = text(pruh, 14)
		cisla.Name = "XP"
		cisla.Size = UDim2.fromScale(1, 1)
		cisla.ZIndex = 2
		cisla.TextStrokeTransparency = 0.4
		cisla.TextStrokeColor3 = TMAVA
		local info = text(ram, 16, Enum.TextXAlignment.Left)
		info.Name = "Info"
		info.Position = UDim2.fromOffset(276, 8)
		info.Size = UDim2.new(1, -276 - 216, 1, -16)
		info.TextColor3 = SEDY_TEXT
		Obrazky.limit(info, 16)
		local najit = tlacitko(ram, "", rgb(80, 150, 235))
		najit.Name = "Find"
		najit.AnchorPoint = Vector2.new(1, 0.5)
		najit.Position = UDim2.new(1, -152, 0.5, 0)
		najit.Size = UDim2.fromOffset(54, 52)
		Obrazky.ikona(najit, "Najit", UDim2.fromScale(0.5, 0.5), 34)
		local krmit = tlacitko(ram, "", ZELENA)
		krmit.Name = "Feed"
		krmit.AnchorPoint = Vector2.new(1, 0.5)
		krmit.Position = UDim2.new(1, -8, 0.5, 0)
		krmit.Size = UDim2.fromOffset(136, 52)
		krmit.TextSize = 20
		Obrazky.vedle(krmit, "bobule", 28)
		local max = text(ram, 19)
		max.Name = "Max"
		max.AnchorPoint = Vector2.new(1, 0.5)
		max.Position = UDim2.new(1, -8, 0.5, 0)
		max.Size = UDim2.fromOffset(136, 52)
		max.TextColor3 = ZLATA
		max.Text = Texty.MAX
		max.Visible = false
		local k: Karta = { ram = ram, portret = portret, jmeno = jmeno, vypln = vypln, cisla = cisla, info = info, najit = najit, krmit = krmit, max = max, tvor = 0, podpis = "" }
		prst(krmit, function()
			if k.tvor ~= 0 then
				Sit.zprava("Nakrmit"):FireServer(k.tvor)
			end
		end)
		prst(najit, function()
			local s = okno.stav() :: Stav?
			if not s or k.tvor == 0 then
				return
			end
			for _, tvor in s.tvorove do
				if tvor.id == k.tvor then
					local model = modelTvora(tvor)
					local druh = Druhy.najit(tvor.druh)
					if model then
						okno.zavrit()
						local kde = model:GetPivot().Position
						ukazatKamerou(model)
						ukazatSipku(model, if druh then druh.jmeno else "")
						local postava = hrac.Character
						if postava and (postava:GetPivot().Position - kde).Magnitude < 45 then
							VybehPanel.otevrit(tvor.domov)
						end
					end
					return
				end
			end
		end)
		return k
	end

	local function vyplnit(k: Karta, poradi: number, tvor: Tvor, s: Stav, zivly: { [number]: string })
		k.ram.Position = UDim2.fromOffset(0, (poradi - 1) * ROZTEC)
		k.ram.Visible = true
		k.ram.LayoutOrder = poradi
		local podpis = `{tvor.id}:{tvor.druh}:{tvor.level}:{tvor.xp}:{tvor.domov}:{s.jidlo}`
		if k.podpis == podpis then
			return
		end
		local jinyTvor = k.tvor ~= tvor.id
		k.tvor = tvor.id
		k.podpis = podpis
		k.ram:SetAttribute("Tvor", tvor.id)
		local druh = Druhy.najit(tvor.druh)
		local faze = Druhy.faze(tvor.level)
		local dalsiFaze = Druhy.dalsiFaze(tvor.level)
		local naMaximu = tvor.level >= Config.TVOROVE.MAX_LEVEL
		Obrazky.portret(k.portret, tvor.druh, false, faze)
		k.jmeno.Text = Texty.stitekTvora(faze, if druh then druh.jmeno else tvor.druh, tvor.level)
		local treba = Druhy.xpNaDalsi(tvor.level)
		local podil = if naMaximu then 1 else math.clamp(tvor.xp / treba, 0, 1)
		k.cisla.Text = if naMaximu then Texty.MAX else Texty.xp(tvor.xp, treba)
		k.vypln.BackgroundColor3 = if naMaximu then ZLATA else ZELENA
		if jinyTvor then
			k.vypln.Size = UDim2.fromScale(podil, 1)
		else
			TweenService:Create(k.vypln, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(podil, 1) }):Play()
		end
		local zivel = zivly[tvor.domov]
		local kFazi = if dalsiFaze then Texty.doFaze(dalsiFaze - tvor.level, faze + 1) else Texty.FAZE_HOTOVA
		k.info.Text = kFazi .. "\n" .. (if zivel then Texty.habitatZivlu(zivel) else Texty.MAZLICCI_BEZ_DOMOVA)
		k.najit.Visible = zivel ~= nil
		k.krmit.Visible = not naMaximu
		k.max.Visible = naMaximu
		if not naMaximu then
			local davka = Config.TVOROVE.JIDLA_NA_KRMENI * tvor.level
			-- Pevna mezera: napis se na uzkem tlacitku nezalomi na dva radky, jen se zmensi
			k.krmit.Text = (string.gsub(Texty.nakrmit(if s.jidlo > 0 then math.min(s.jidlo, davka) else davka), " ", "\u{00A0}"))
			k.krmit.BackgroundColor3 = if s.jidlo > 0 then ZELENA else VYPNUTA
		end
	end

	local function prekreslit()
		local s = okno.stav() :: Stav?
		if not s then
			return
		end
		local n = #s.tvorove
		pocet.Text = Texty.mazlickuCelkem(n, s.jidlo)
		local objeveno, celkem = kniha.objeveno()
		knizka.Text = Texty.knihaTlacitko(objeveno, celkem)
		prazdno.Visible = n == 0
		seznam.CanvasSize = UDim2.fromOffset(0, math.max(0, n * ROZTEC - (ROZTEC - VYSKA)))
		-- Ktere karty jsou videt: posun platna v bodech navrhu (okno ma vlastni meritko)
		local vyskaNavrhu = math.max(1, rodic.AbsoluteSize.Y)
		local m = vyskaNavrhu / 308
		local posun = math.max(0, (seznam.AbsolutePosition.Y - zacatek.AbsolutePosition.Y) / math.max(m, 0.01))
		local prvni = math.clamp(math.floor(posun / ROZTEC) + 1, 1, math.max(1, n))
		local posledni = math.min(n, prvni + KARET - 2)
		local zivly: { [number]: string } = {}
		for _, h in s.habitaty do
			zivly[h.id] = Druhy.JMENA_ELEMENTU[h.element :: Druhy.Element] or h.element
		end
		local pouzite: { [number]: boolean } = {}
		for poradi = prvni, posledni do
			local slot = (poradi - 1) % KARET + 1
			local k = karty[slot]
			if not k then
				k = novaKarta(slot)
				karty[slot] = k
			end
			pouzite[slot] = true
			vyplnit(k, poradi, s.tvorove[poradi], s, zivly)
		end
		for slot, k in karty do
			if not pouzite[slot] then
				k.ram.Visible = false
			end
		end
	end
	local kreslit = okno.liny(seznamStrana, prekreslit)
	okno.poStavu(kreslit)
	-- Posun seznamu a zmena velikosti okna: az po dokonceni rozlozeni
	local ceka = false
	local function naplanovat()
		if ceka then
			return
		end
		ceka = true
		task.defer(function()
			ceka = false
			if seznamStrana.Visible and rodic.Visible then
				prekreslit()
			end
		end)
	end
	seznam:GetPropertyChangedSignal("CanvasPosition"):Connect(naplanovat)
	seznam:GetPropertyChangedSignal("AbsoluteSize"):Connect(naplanovat)

	-- Novy objev (po vylihnuti): kniha se zvyrazni. Prvni stav je jen vychozi.
	local znam: { [string]: boolean }? = nil
	okno.poStavu(function()
		local s = okno.stav() :: Stav?
		if not s then
			return
		end
		local driv = znam
		local ted: { [string]: boolean } = {}
		for _, id in Druhy.PORADI do
			if s.objevene[id] == true then
				ted[id] = true
				if driv and not driv[id] then
					nove[id] = true
					novinkaDo = os.clock() + NOVINKA_TRVA
				end
			else
				nove[id] = nil -- jiny profil (zkusebni ve Studiu): co objevene neni, nema se zvyraznovat
			end
		end
		znam = ted
	end)
end

return Mazlicci
