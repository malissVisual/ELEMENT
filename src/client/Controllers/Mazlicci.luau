--!strict
-- Okno My Pets (napad autora N5d, 20. 12.: "svoje mazlicky udelat vlastni menu a v tom collection book
-- nekde v rohu"; 24. 12. predelane podle navrhu docs/UI-my-pets.png). Vlevo jeviste: vybrany mazlicek
-- se toci na podstavci, pod nim rust, vlastnosti, Feed (otevre okno krmeni, client/OknoKrmeni) a Find (natoci
-- kameru k mazlickovi, ukaze nad nim sipku a zblizka otevre panel jeho vybehu). Vpravo mrizka karet
-- s filtrem zivlu a razenim. Okno je samostatne (client/Okna), otevira ho dlazdice Pets v Hud.
-- V rohu je tlacitko knihy (Controllers/Kniha) s poctem objevenych druhu; novy objev ho na chvili
-- zvyrazni a Hud podle Mazlicci.novinka() rozsviti odznak na dlazdici.
-- Vykon: karet je jen tolik, kolik je videt (12), a kresli se jen pri otevrenem okne.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local PravidlaPartaka = require(ReplicatedStorage.Shared.Partak)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local OknoKrmeni = require(script.Parent.Parent.OknoKrmeni)
local PraniMazlicka = require(script.Parent.Parent.PraniMazlicka)
local Scenka = require(script.Parent.Parent.Scenka)
local Styl = require(script.Parent.Parent.Styl)
local Kniha = require(script.Parent.Kniha)
local Partak = require(script.Parent.Partak)
local VybehPanel = require(script.Parent.VybehPanel)

local Mazlicci = {}

type Stav = Kniha.Stav
type Tvor = { id: number, druh: string, level: number, xp: number, domov: number, trenink: Trenink.Stupne? }
export type Sluzby = {
	otevrit: (jmeno: string) -> (), -- otevre jine okno ("Krizeni" = Breed, "Hrad" = hnizda)
	vejceVChovne: () -> boolean,
}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local hex = Color3.fromHex
local TMAVA = rgb(21, 36, 61)

local NOVINKA_TRVA = 20 -- jak dlouho po objevu sviti odznak na dlazdici (sekundy)
local SIPKA_TRVA = 5

local stav: Stav? = nil
local znam: { [string]: boolean }? = nil -- druhy objevene v minulem stavu
local poZmeneStavu: (() -> ())? = nil
local sluzby: Sluzby = {
	otevrit = function(_jmeno: string) end,
	vejceVChovne = function(): boolean
		return false
	end,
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

---------------------------------------------------------------------------------------------------
-- Okno (navrh z Figmy 24. 12.: docs/UI-my-pets.png). Rozmery jsou v bodech navrhu 760 x 400.
---------------------------------------------------------------------------------------------------

local SLOUPCU = 4
local KARTA_W, KARTA_H = 106, 130
local KROK_X, KROK_Y = 116, 142
local OKRAJ = 8 -- misto kolem mrizky pro stitek urovne, ktery presahuje roh karty
local KARET = 12 -- videt jsou nejvys tri rady po ctyrech (dve cele a kus)

type Karta = {
	b: TextButton,
	obtah: UIStroke,
	podklad: Frame,
	portret: Frame,
	uroven: TextLabel,
	zivly: { Frame },
	jmeno: TextLabel,
	vypln: Frame,
	prani: Frame, -- kolecko s obrazkem prani
	praniZnak: Frame,
	sHracem: Frame, -- odznak With you
	tvor: number, -- id mazlicka na karte (0 = zadny)
	kde: number, -- poradi v mrizce, na ktere karta stoji
	podpis: string,
}

local function zlatychZaMinutu(tvor: Tvor): number
	local druh = Druhy.najit(tvor.druh)
	return if druh then Druhy.prijem(druh, tvor.level, tvor.trenink) else 0
end

local RAZENI: { (Tvor) -> number } = {
	zlatychZaMinutu,
	function(tvor: Tvor): number
		return tvor.level + math.clamp(tvor.xp / Druhy.xpNaDalsi(tvor.level), 0, 0.99)
	end,
	function(tvor: Tvor): number
		return Krizeni.stupen(tvor.druh) * 1000 + tvor.level
	end,
}

-- Karta a jeviste v barve zivlu. Krizenec prechazi z prvniho do druheho.
local function barvyDruhu(druh: Druhy.Druh): (Color3, Color3)
	local prvni = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
	return prvni, Druhy.BARVY_ELEMENTU[druh.elementy[2] or druh.elementy[1]]
end

-- Cely rust mazlicka od vylihnuti po dospelost, 0 az 1 (tri zastavky: Baby 0, Junior 0.5, Adult 1)
local function rust(tvor: Tvor): number
	return math.clamp((Druhy.faze(tvor.level) - 1 + (if Druhy.dalsiFaze(tvor.level) then Druhy.postupFaze(tvor.level, tvor.xp) else 0)) / 2, 0, 1)
end

-- Kolik XP mazlicek dostal mezi dvema stavy (davka mohla prejit pres nekolik urovni)
local function ziskXp(odLevelu: number, odXp: number, tvor: Tvor): number
	if tvor.level < odLevelu or (tvor.level == odLevelu and tvor.xp <= odXp) then
		return 0
	end
	local zisk = tvor.xp - odXp
	for level = odLevelu, tvor.level - 1 do
		zisk += Druhy.xpNaDalsi(level)
	end
	return zisk
end

local function carkovany(ram: Frame, w: number, h: number, barva: Color3)
	local function carka(x: number, y: number, sw: number, sh: number)
		Styl.ram(ram, "Dash", x, y, sw, sh, barva, 1)
	end
	for x = 10, w - 18, 14 do
		carka(x, 0, 8, 3)
		carka(x, h - 3, 8, 3)
	end
	for y = 10, h - 18, 14 do
		carka(0, y, 3, 8)
		carka(w - 3, y, 3, 8)
	end
end

-- Karta nad mazlickem: co da hraci, kdyz s nim jde (utok, mec, srdce, schopnost). Vraci funkci na prekresleni.
local function kartaSebou(rodic: Frame): (Tvor?, boolean) -> ()
	local f = Styl.ram(rodic, "WalksWithYou", 6, 6, 252, 48, Styl.INK, 9)
	f.BackgroundTransparency = 0.2
	f.ZIndex = 3
	local nadpis = Styl.text(f, "Title", 7, 1, 174, 21, 15, Styl.KREM, Enum.TextXAlignment.Left)
	local utok = Styl.text(f, "Hits", 184, 1, 61, 21, 15, Styl.ZLATA, Enum.TextXAlignment.Right)
	local function dilek(x: number, w: number): (Frame, TextLabel)
		local d = Styl.ram(f, "Perk", x, 23, w, 22, Styl.VNITREK, 7)
		return Obrazky.misto(d, UDim2.fromOffset(12, 11), 17), Styl.text(d, "Value", 23, 0, w - 26, 22, 14, Styl.KREM, Enum.TextXAlignment.Left)
	end
	local mecZnak, mec = dilek(4, 72)
	local srdceZnak, srdce = dilek(79, 77)
	local umiZnak, umi = dilek(159, 89)
	Obrazky.nastav(mecZnak, "Souboj")
	Obrazky.nastav(srdceZnak, "Krizeni")
	local jdeMinule: number? = nil
	return function(tvor: Tvor?, jde: boolean)
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		f.Visible = druh ~= nil
		if not tvor or not druh then
			return
		end
		local s = PravidlaPartaka.staty(druh.id, tvor.level, tvor.trenink)
		local T = Texty.PETS_SEBOU
		nadpis.Text = if jde then T.jde else T.kdyby
		f.BackgroundColor3 = if jde then Styl.ZELENA:Lerp(Styl.INK, 0.55) else Styl.INK
		utok.Text = T.utok(s.kousnuti)
		mec.Text = T.mec(s.mec)
		srdce.Text = T.srdce(s.srdce, Config.TVOROVE.FAZE[2])
		srdce.TextColor3 = if s.srdce > 0 then Styl.KREM else Styl.TLUMENA
		umi.Text = PravidlaPartaka.schopnost(druh.id)
		Obrazky.nastav(umiZnak, druh.elementy[1])
		if jde and jdeMinule == 0 then
			Styl.poskocit(f, 0.85)
		end
		jdeMinule = if jde then tvor.id else 0
	end
end

local function postavit()
	local okno = Okna.nove("Sbirka", "MyPets", "Sbirka", Texty.MOJI_MAZLICCI, 182)
	local prst = okno.prst
	local hlavni = Styl.ram(okno.panel, "Main", 0, 0, 760, 400)
	local knihaStrana = Styl.ram(okno.panel, "Book", 44, 60, 672, 326)
	knihaStrana.Visible = false

	local vybrany = 0 -- id mazlicka na jevisti
	local filtr: string? = nil -- zivel
	local razeni = 1
	local poradi: { number } = {} -- id mazlicku tak, jak jsou v mrizce
	local minule: { id: number, level: number, xp: number }? = nil
	local uhel, skokOd = 0, 0
	local kniha: Kniha.Ovladani
	local poStavu: { () -> () } = {} -- prekresleni knihy

	-- Hlavicka
	local jidlo = Styl.cip(hlavni, "Food", 286, 12, 122, 34, Styl.VNITREK, "bobule", 17)
	local sbirka = Styl.tlacitko(hlavni, "BookButton", 418, 10, 170, 40, Styl.KARTA, 16, "Kniha", 24)
	local krizit = Styl.tlacitko(hlavni, "Breed", 596, 10, 100, 40, Styl.KARTA, 16, "Krizeni", 24)
	local function znacka(rodic: TextButton, popis: string, w: number): Frame
		-- Vetsina odznaku je nad tlacitkem, at nezakryva jeho napis
		local f = Styl.ram(rodic, "Badge", rodic.Size.X.Offset - w + 6, -16, w, 22, Styl.ZLATA, 9)
		f.ZIndex = 5
		Styl.obtah(f, Styl.INK, 2)
		Styl.text(f, "Text", 2, 0, w - 4, 22, 15, Styl.INK).Text = popis
		f.Visible = false
		return f
	end
	local novyStitek = znacka(sbirka.t, Texty.KNIHA_NOVY, 48)
	local vejceStitek = znacka(krizit.t, "!", 22)
	krizit.napis.Text = Texty.PETS_KRIZIT
	prst(krizit.t, function()
		sluzby.otevrit("Krizeni")
	end, -1)

	-- Jeviste: pozadi v barve zivlu, pomalu se tocici paprsky a mazlicek na podstavci
	local jeviste = Styl.ram(hlavni, "Stage", 14, 44, 264, 342, Styl.VNITREK, 16)
	local ramJeviste = Styl.obtah(jeviste, Styl.KARTA, 3)
	local pozadi = Instance.new("CanvasGroup") -- na rozdil od ClipsDescendants orizne i otocene paprsky
	pozadi.Name = "Backdrop"
	pozadi.Size = UDim2.fromOffset(264, 192)
	pozadi.BorderSizePixel = 0
	pozadi.Parent = jeviste
	Styl.zaoblit(pozadi, 16)
	local paprsky = Styl.ram(pozadi, "Rays", 132, 92, 460, 460)
	paprsky.AnchorPoint = Vector2.new(0.5, 0.5)
	for i = 0, 5 do
		local p = Styl.ram(paprsky, "Ray", 230, 230, 34, 460, Color3.new(1, 1, 1))
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Rotation = i * 30
		p.BackgroundTransparency = 0.9
	end
	for _, prumer in { 230, 160, 100 } do
		local kruh = Styl.ram(pozadi, "Glow", 132, 92, prumer, prumer, Color3.new(1, 1, 1), prumer / 2)
		kruh.AnchorPoint = Vector2.new(0.5, 0.5)
		kruh.BackgroundTransparency = 0.9
	end
	Styl.ram(jeviste, "Cover", 0, 176, 264, 40, Styl.VNITREK)
	-- Nad mazlickem lezi karta kartaSebou, bez partaka ma celou vysku
	local nahore = if Config.PROTOTYP.PARTAK then 44 else 0
	local plocha = Styl.ram(jeviste, "Pet", 0, nahore, 264, 180 - nahore)
	local scena = Obrazky.scena(plocha, 264 / (180 - nahore))

	local detail = Styl.ram(jeviste, "Detail", 0, 176, 264, 166)
	local jmenovka = Styl.ram(detail, "NameRow", 14, 6, 190, 28)
	Styl.rada(jmenovka, 8, Enum.HorizontalAlignment.Left)
	local jmeno = Styl.volnyText(jmenovka, "Name", 28, 22, nil, 1)
	Styl.obrys(jmeno, 2.2)
	local vzacnost = Styl.ram(jmenovka, "Rarity", 0, 0, 0, 22, Styl.TLUMENA, 8)
	vzacnost.AutomaticSize = Enum.AutomaticSize.X
	vzacnost.LayoutOrder = 2
	local odsazeni = Instance.new("UIPadding")
	odsazeni.PaddingLeft = UDim.new(0, 7)
	odsazeni.PaddingRight = UDim.new(0, 7)
	odsazeni.Parent = vzacnost
	local vzacnostText = Styl.volnyText(vzacnost, "Text", 22, 15, Styl.INK)
	local zivlyDetail = { Obrazky.misto(detail, UDim2.fromOffset(240, 20), 24), Obrazky.misto(detail, UDim2.fromOffset(214, 20), 24) }

	local draha = Styl.ram(detail, "Growth", 26, 44, 212, 12, Styl.INK, 6)
	local vypln = Styl.ram(draha, "Fill", 0, 0, 0, 12, Styl.TYRKYS, 6)
	local zastavky: { Frame } = {}
	for i = 1, 3 do
		local z = Styl.ram(draha, "Stop" .. i, (i - 1) * 106, 6, 22, 22, Styl.KARTA, 6)
		z.AnchorPoint = Vector2.new(0.5, 0.5)
		z.ZIndex = 2
		Styl.obtah(z, Styl.INK, 2.5)
		zastavky[i] = z
	end
	local rustText = Styl.text(detail, "Level", 14, 62, 96, 20, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local chybiText = Styl.text(detail, "NextLevel", 112, 62, 140, 20, 15, Styl.KREM, Enum.TextXAlignment.Right)
	local sila = Styl.cip(detail, "Attack", 12, 86, 66, 26, Styl.INK, "Souboj", 15)
	local zivoty = Styl.cip(detail, "Health", 83, 86, 70, 26, Styl.INK, "Krizeni", 15)
	local prijem = Styl.cip(detail, "Income", 158, 86, 96, 26, Styl.INK, "Zlato", 15)
	local krmit = Styl.tlacitko(detail, "Feed", 12, 118, 146, 42, Styl.ZELENA, 18, "bobule", 24)
	local najit = Styl.tlacitko(detail, "Find", 166, 118, 86, 42, Styl.MODRA, 17, "Najit", 22)
	najit.napis.Text = Texty.PETS_NAJIT
	-- Partak (prototyp): vybrany mazlicek jde s hracem. V rade pak stoji tri tlacitka, Find je jen obrazek.
	local sPartakem = Config.PROTOTYP.PARTAK == true
	local vzit = Styl.tlacitko(detail, "TakeAlong", 111, 118, 94, 42, Styl.MODRA, 15)
	vzit.t.Visible = sPartakem
	local sebou = if sPartakem then kartaSebou(jeviste) else nil
	-- Bublina s pranim vybraneho mazlicka
	local mrak = Styl.ram(jeviste, "Wish", 122, 60, 132, 32, Styl.KREM, 14)
	mrak.ZIndex = 4
	mrak.Visible = false
	Styl.obtah(mrak, Styl.INK, 2.5)
	Styl.nastred(mrak)
	local mrakTecka = Styl.ram(mrak, "Dot", 14, 37, 10, 10, Styl.KREM, 5)
	Styl.obtah(mrakTecka, Styl.INK, 2)
	local mrakZnak = Obrazky.misto(mrak, UDim2.fromOffset(18, 16), 24)
	local mrakText = Styl.text(mrak, "Caption", 33, 0, 94, 32, 16, Styl.INK, Enum.TextXAlignment.Left)
	local prosi: string? = nil -- co si vybrany mazlicek preje
	if sPartakem then
		krmit.t.Size = UDim2.fromOffset(94, 42)
		krmit.obsah.Size = UDim2.fromOffset(94, 38)
		krmit.napis.TextSize = 15
		najit.t.Position = UDim2.fromOffset(210, 118)
		najit.t.Size = UDim2.fromOffset(42, 42)
		najit.obsah.Size = UDim2.fromOffset(42, 38)
		najit.napis.Visible = false
	end
	local kreslit: () -> () = function() end
	local prazdno = Styl.text(jeviste, "Empty", 24, 200, 216, 110, 18, Styl.TLUMENA)
	prazdno.TextWrapped = true
	prazdno.Text = Texty.PETS_ZADNY

	local function najitTvora(id: number): Tvor?
		local s = stav
		if s then
			for _, tvor in s.tvorove do
				if tvor.id == id then
					return tvor
				end
			end
		end
		return nil
	end

	local function kreslitDetail()
		local s = stav
		local tvor = najitTvora(vybrany)
		detail.Visible = tvor ~= nil
		plocha.Visible = tvor ~= nil
		prazdno.Visible = tvor == nil
		if sebou then
			sebou(tvor, tvor ~= nil and Partak.zvoleny() == tvor.id)
		end
		local prani = if tvor then PraniMazlicka.ceho(tvor.id) else nil
		mrak.Visible = prani ~= nil
		if prani and prani ~= prosi then
			Obrazky.nastav(mrakZnak, PraniMazlicka.IKONY[prani])
			mrakText.Text = Texty.PRANI[prani]
			Styl.poskocit(mrak, 0.4)
		end
		prosi = prani
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		if not s or not tvor or not druh then
			Scenka.prechod(pozadi, Styl.KARTA, Styl.VNITREK)
			ramJeviste.Color = Styl.KARTA
			minule = nil
			return
		end
		local barva = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
		local _, druha = barvyDruhu(druh)
		Scenka.prechod(pozadi, barva:Lerp(Color3.new(1, 1, 1), 0.18), druha:Lerp(Styl.INK, 0.45))
		ramJeviste.Color = barva:Lerp(Styl.PANEL, 0.25)
		local faze = Druhy.faze(tvor.level)
		scena.ukaz(druh.id, faze, barva)
		jmeno.Text = druh.jmeno
		local stupen = Krizeni.popis(druh.id)
		jmeno.TextSize = if #druh.elementy > 1 and #stupen.jmeno > 5 then 19 else 23 -- vedle delsiho stitku a dvou zivlu
		vzacnost.BackgroundColor3 = stupen.barva
		vzacnostText.Text = stupen.jmeno
		for i, znak in zivlyDetail do
			-- Prvni zivel stoji vlevo, u jednoho zivlu zustane jen pravy obrazek
			local zivel = druh.elementy[#druh.elementy + 1 - i]
			znak.Visible = zivel ~= nil
			if zivel then
				Obrazky.nastav(znak, zivel)
			end
		end
		local naMaximu = tvor.level >= Config.TVOROVE.MAX_LEVEL
		rustText.Text = Texty.petsFaze(Texty.FAZE[faze], tvor.level)
		chybiText.Text, chybiText.TextColor3 = PraniMazlicka.doUrovne(tvor.level, tvor.xp, s.jidlo)
		for i, z in zastavky do
			z.BackgroundColor3 = if faze >= i then Styl.ZLATA else Styl.KARTA
		end
		local cil = UDim2.fromOffset(212 * rust(tvor), 12)
		local m = minule
		local zisk = if m and m.id == tvor.id then ziskXp(m.level, m.xp, tvor) else 0
		if zisk > 0 then
			TweenService:Create(vypln, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = cil }):Play()
			Styl.vyletet(detail, 26 + cil.X.Offset, 32, Texty.petsZiskXp(zisk), Styl.TYRKYS)
			skokOd = os.clock()
		elseif not m or m.id ~= tvor.id or m.level ~= tvor.level or m.xp ~= tvor.xp then
			vypln.Size = cil
		end
		minule = { id = tvor.id, level = tvor.level, xp = tvor.xp }
		local bojovnik = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink)
		sila.Text = Styl.sCarkami(bojovnik.sila)
		zivoty.Text = Styl.sCarkami(bojovnik.maxZivoty)
		prijem.Text = Texty.petsZaMinutu(Styl.sCarkami(zlatychZaMinutu(tvor)))
		-- Okno krmeni jde otevrit vzdy: bez jidla ukaze cestu na farmu, na nejvyssi urovni pohar
		krmit.napis.Text = if naMaximu then Texty.PETS_MAX else Texty.KRMENI.otevrit;
		(krmit.znak :: Frame).Visible = not naMaximu
		Styl.zapnout(krmit, true, if naMaximu then Styl.ZALOZKA else Styl.ZELENA)
		Styl.zapnout(najit, modelTvora(tvor) ~= nil, Styl.MODRA) -- partak ve vybehu neni
		if sPartakem then
			local jde = Partak.zvoleny() == tvor.id
			vzit.napis.Text = if jde then Texty.PETS_DOMU else Texty.PETS_VZIT
			vzit.t.BackgroundColor3 = if jde then Styl.ZALOZKA else Styl.VYLEPSENI
		end
	end

	prst(krmit.t, function()
		if najitTvora(vybrany) then
			OknoKrmeni.otevrit(vybrany, function()
				Okna.otevrit("Sbirka") -- vybrany mazlicek zustal
			end)
		end
	end, 1)
	prst(vzit.t, function()
		local tvor = najitTvora(vybrany)
		if tvor then
			Partak.zvolit(if Partak.zvoleny() == tvor.id then 0 else tvor.id)
		end
	end, 1)
	hrac:GetAttributeChangedSignal("PartakId"):Connect(function()
		if okno.jeOtevrene() then
			kreslit() -- i odznak na karte
		end
	end)
	hrac:GetAttributeChangedSignal("Prani"):Connect(function()
		if okno.jeOtevrene() then
			kreslit()
		end
	end)
	prst(najit.t, function()
		local tvor = najitTvora(vybrany)
		local model = if tvor then modelTvora(tvor) else nil
		if not tvor or not model then
			return
		end
		okno.zavrit()
		local druh = Druhy.najit(tvor.druh)
		local kde = model:GetPivot().Position
		ukazatKamerou(model)
		ukazatSipku(model, if druh then druh.jmeno else "")
		local postava = hrac.Character
		if postava and (postava:GetPivot().Position - kde).Magnitude < 45 then
			VybehPanel.otevrit(tvor.domov)
		end
	end, 1)

	-- Mrizka
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "Pets"
	seznam.Position = UDim2.fromOffset(284, 106)
	seznam.Size = UDim2.fromOffset(470, 284)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 5
	seznam.ScrollBarImageColor3 = Styl.TLUMENA
	seznam.ScrollingDirection = Enum.ScrollingDirection.Y
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = hlavni
	-- Znacka na zacatku platna: podle ni pozname, kam az hrac seznam posunul (v bodech navrhu)
	local zacatek = Styl.ram(seznam, "Top", 0, 0, 1, 1)
	local function mistoKarty(i: number): UDim2
		local radek, sloupec = (i - 1) // SLOUPCU, (i - 1) % SLOUPCU
		return UDim2.fromOffset(OKRAJ + sloupec * KROK_X + KARTA_W / 2, OKRAJ + radek * KROK_Y + KARTA_H / 2)
	end

	local karty: { Karta } = {}
	local function novaKarta(cislo: number): Karta
		local b = Instance.new("TextButton")
		b.Name = "Card" .. cislo
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(KARTA_W, KARTA_H)
		b.BorderSizePixel = 0
		b.Text = ""
		b.AutoButtonColor = false
		b.Parent = seznam
		Styl.zaoblit(b, 14)
		local obtah = Styl.obtah(b, Styl.TLUMENA, 3)
		local podklad = Styl.ram(b, "Plate", 5, 5, 96, 78, Styl.INK, 10)
		local portret = Obrazky.misto(podklad, UDim2.fromScale(0.5, 0.5), 78)
		local zivly = {}
		for i = 1, 2 do
			local znak = Obrazky.misto(b, UDim2.fromOffset(91 - (i - 1) * 21, 16), 20)
			znak.ZIndex = 4
			zivly[i] = znak
		end
		local stitek = Styl.ram(b, "Level", -4, -4, 32, 26, Styl.INK, 9)
		stitek.ZIndex = 5
		local uroven = Styl.text(stitek, "Text", 2, 0, 28, 26, 17)
		local nazev = Styl.text(b, "Name", 4, 85, 98, 21, 17)
		Styl.obrys(nazev, 2)
		local pruh = Styl.ram(b, "Bar", 10, 109, 86, 11, Styl.INK, 5)
		local plno = Styl.ram(pruh, "Fill", 0, 0, 0, 11, Styl.TYRKYS, 5)
		local prani = Styl.ram(b, "Wish", 72, 54, 30, 30, Styl.KREM, 15)
		prani.ZIndex = 5
		prani.Visible = false
		Styl.obtah(prani, Styl.INK, 2.5)
		local praniZnak = Obrazky.misto(prani, UDim2.fromScale(0.5, 0.5), 22)
		local sHracem = Styl.ram(b, "WithYou", 5, 62, 66, 21, Styl.ZELENA, 7)
		sHracem.ZIndex = 4
		sHracem.Visible = false
		Styl.obtah(sHracem, Styl.INK, 2)
		local sHracemText = Styl.text(sHracem, "Text", 3, 0, 60, 20, 14)
		sHracemText.Text = Texty.PETS_SEBOU.odznak
		Styl.obrys(sHracemText, 1.5)
		local k: Karta = { sHracem = sHracem, b = b, obtah = obtah, podklad = podklad, portret = portret, uroven = uroven, zivly = zivly, jmeno = nazev, vypln = plno, prani = prani, praniZnak = praniZnak, tvor = 0, kde = 0, podpis = "" }
		prst(b, function()
			if k.tvor ~= 0 and k.tvor ~= vybrany then
				vybrany = k.tvor
				uhel, skokOd = 0, os.clock()
				kreslit()
			end
		end)
		return k
	end
	local vejce = Instance.new("TextButton")
	vejce.Name = "HatchEgg"
	vejce.AnchorPoint = Vector2.new(0.5, 0.5)
	vejce.Size = UDim2.fromOffset(KARTA_W, KARTA_H)
	vejce.BackgroundTransparency = 1
	vejce.Text = ""
	vejce.Parent = seznam
	carkovany(Styl.ram(vejce, "Border", 0, 0, KARTA_W, KARTA_H), KARTA_W, KARTA_H, Styl.TLUMENA)
	Styl.text(vejce, "Plus", 0, 26, KARTA_W, 44, 44, Styl.TLUMENA).Text = "+"
	local vejceText = Styl.text(vejce, "Caption", 6, 74, KARTA_W - 12, 38, 16, Styl.TLUMENA)
	vejceText.TextWrapped = true
	vejceText.Text = Texty.PETS_VEJCE
	prst(vejce, function()
		sluzby.otevrit("Hrad")
	end)

	local function vyplnit(k: Karta, kde: number, tvor: Tvor)
		if k.kde ~= kde then
			k.kde = kde
			k.b.Position = mistoKarty(kde)
		end
		k.b.Visible = true
		local vybrana = tvor.id == vybrany
		local prani = PraniMazlicka.ceho(tvor.id)
		local jde = Partak.zvoleny() == tvor.id
		local podpis = `{tvor.id}:{tvor.druh}:{tvor.level}:{tvor.xp}:{vybrana}:{prani or ""}:{jde}`
		if k.podpis == podpis then
			return
		end
		k.podpis = podpis
		k.tvor = tvor.id
		local druh = Druhy.najit(tvor.druh)
		if not druh then
			return
		end
		local prvni, druha = barvyDruhu(druh)
		Scenka.prechod(k.b, Styl.KARTA:Lerp(prvni, if vybrana then 0.95 else 0.7), Styl.VNITREK:Lerp(druha, if vybrana then 0.5 else 0.28))
		k.obtah.Color = if vybrana then Styl.ZLATA else Styl.INK
		k.obtah.Thickness = if vybrana then 3 else 2
		Scenka.prechod(k.podklad, prvni:Lerp(Color3.new(1, 1, 1), 0.3), druha:Lerp(Styl.INK, 0.5))
		Obrazky.portret(k.portret, druh.id, false, Druhy.faze(tvor.level))
		k.uroven.Text = tostring(tvor.level)
		k.jmeno.Text = druh.jmeno
		k.sHracem.Visible = jde
		k.prani.Visible = prani ~= nil
		if prani then
			Obrazky.nastav(k.praniZnak, PraniMazlicka.IKONY[prani])
		end
		for i, znak in k.zivly do
			local zivel = druh.elementy[#druh.elementy + 1 - i]
			znak.Visible = zivel ~= nil
			if zivel then
				Obrazky.nastav(znak, zivel)
			end
		end
		local naMaximu = tvor.level >= Config.TVOROVE.MAX_LEVEL
		k.vypln.BackgroundColor3 = if naMaximu then Styl.ZLATA else Styl.TYRKYS
		k.vypln.Size = UDim2.fromOffset(86 * (if naMaximu then 1 else math.clamp(tvor.xp / Druhy.xpNaDalsi(tvor.level), 0, 1)), 11)
	end

	local function kreslitMrizku()
		local n = #poradi
		vejce.Position = mistoKarty(n + 1)
		seznam.CanvasSize = UDim2.fromOffset(0, OKRAJ * 2 + (n // SLOUPCU) * KROK_Y + KARTA_H)
		local m = math.max(okno.panel.AbsoluteSize.Y / 400, 0.01)
		local posun = math.max(0, (seznam.AbsolutePosition.Y - zacatek.AbsolutePosition.Y) / m)
		local prvni = math.clamp((posun - OKRAJ) // KROK_Y, 0, n // SLOUPCU) * SLOUPCU + 1
		local pouzite: { [number]: boolean } = {}
		for kde = prvni, math.min(n, prvni + KARET - 1) do
			local tvor = najitTvora(poradi[kde])
			if tvor then
				local slot = (kde - 1) % KARET + 1
				local k = karty[slot]
				if not k then
					k = novaKarta(slot)
					karty[slot] = k
				end
				pouzite[slot] = true
				vyplnit(k, kde, tvor)
			end
		end
		for slot, k in karty do
			if not pouzite[slot] then
				k.b.Visible = false
			end
		end
	end

	-- Mazlicky radi jen pri otevreni, zmene filtru, razeni nebo poctu. Pri krmeni tak karta neutece pod prstem.
	local function seradit()
		local s = stav
		local vyber: { Tvor } = {}
		if s then
			for _, tvor in s.tvorove do
				local druh = Druhy.najit(tvor.druh)
				if druh and (not filtr or table.find(druh.elementy, filtr :: any)) then
					table.insert(vyber, tvor)
				end
			end
		end
		local podle = RAZENI[razeni]
		table.sort(vyber, function(a: Tvor, b: Tvor): boolean
			local x, y = podle(a), podle(b)
			return if x == y then a.id < b.id else x > y
		end)
		table.clear(poradi)
		for i, tvor in vyber do
			poradi[i] = tvor.id
		end
		if not najitTvora(vybrany) then
			vybrany = poradi[1] or 0
		end
	end
	local pocet = -1

	local tlacitkaFiltru: { { b: Styl.Tlacitko, zivel: string? } } = {}
	local razeniB = Styl.tlacitko(hlavni, "Sort", 612, 57, 132, 44, Styl.KARTA, 16)

	local function prekreslit()
		local s = stav
		if not s then
			return
		end
		if pocet ~= #s.tvorove then
			pocet = #s.tvorove
			seradit()
		end
		jidlo.Text = Styl.sCarkami(s.jidlo)
		local mam, celkem = kniha.objeveno()
		sbirka.napis.Text = Texty.petsSbirka(mam, celkem)
		razeniB.napis.Text = Texty.PETS_RAZENI[razeni]
		for _, f in tlacitkaFiltru do
			local barva = if f.zivel then Druhy.BARVY_ELEMENTU[f.zivel :: Druhy.Element] else Styl.ZALOZKA
			f.b.t.BackgroundColor3 = if f.zivel == filtr then barva else Styl.KARTA:Lerp(barva, 0.22)
			f.b.obtah.Color = if f.zivel == filtr then Styl.ZLATA else Styl.INK
			f.b.napis.TextColor3 = if f.zivel == filtr then Styl.KREM else Styl.TLUMENA
		end
		kreslitDetail()
		kreslitMrizku()
	end
	kreslit = prekreslit

	-- Karty se objevi jedna po druhe
	local function predvest()
		for _, k in karty do
			if k.b.Visible then
				local kde = (k.kde - 1) % KARET
				Styl.poskocit(k.b, 0.7, kde * 0.02)
			end
		end
	end
	local function zmenitVyber()
		seznam.CanvasPosition = Vector2.zero
		seradit()
		prekreslit()
		predvest()
	end
	-- Filtr zivlu: rada se posouva do strany, kdyz se vsechny zivly nevejdou
	local filtry = Instance.new("ScrollingFrame")
	filtry.Name = "Filters"
	filtry.Position = UDim2.fromOffset(286, 51)
	filtry.Size = UDim2.fromOffset(320, 54)
	filtry.BackgroundTransparency = 1
	filtry.BorderSizePixel = 0
	filtry.ScrollBarThickness = 0
	filtry.ScrollingDirection = Enum.ScrollingDirection.X
	filtry.CanvasSize = UDim2.fromOffset(12 + #Stavby.ELEMENTY * 62 + 54, 0)
	filtry.Parent = hlavni
	for i = 0, #Stavby.ELEMENTY do
		local zivel: string? = if i > 0 then Stavby.ELEMENTY[i] else nil
		local b = Styl.tlacitko(filtry, zivel or "All", 6 + i * 62, 5, if i == 0 then 54 else 50, 44, Styl.KARTA, 17, zivel, 28)
		b.napis.Text = if zivel then "" else Texty.PETS_VSE
		b.napis.Visible = zivel == nil
		table.insert(tlacitkaFiltru, { b = b, zivel = zivel })
		prst(b.t, function()
			filtr = zivel
			zmenitVyber()
		end)
	end
	prst(razeniB.t, function()
		razeni = razeni % #RAZENI + 1
		zmenitVyber()
	end)
	seznam:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if okno.jeOtevrene() and hlavni.Visible then
			kreslitMrizku()
		end
	end)

	-- Kniha sbirky zabere vnitrek okna
	local function ukazatSeznam()
		knihaStrana.Visible = false
		hlavni.Visible = true
	end
	kniha = Kniha.postavit(knihaStrana, {
		stav = function(): any
			return stav
		end,
		poStavu = function(f: () -> ())
			table.insert(poStavu, f)
		end,
		liny = function(rodic: GuiObject, kresliKnihu: () -> ()): () -> ()
			return function()
				if rodic.Visible and okno.jeOtevrene() then
					kresliKnihu()
				end
			end
		end,
		text = function(rodic: Instance, velikost: number, zarovnani: Enum.TextXAlignment?): TextLabel
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.FontFace = Styl.PISMO
			t.TextSize = velikost
			t.TextColor3 = Styl.KREM
			t.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
			t.Text = ""
			t.Parent = rodic
			return t
		end,
		tlacitko = function(rodic: Instance, popis: string, barva: Color3): TextButton
			local b = Instance.new("TextButton")
			b.BackgroundColor3 = barva
			b.BorderSizePixel = 0
			b.AutoButtonColor = false
			b.FontFace = Styl.PISMO
			b.TextColor3 = Styl.KREM
			b.TextSize = 19
			b.Text = popis
			b.Parent = rodic
			Styl.zaoblit(b, 12)
			Styl.obtah(b, Styl.INK, 2.5)
			return b
		end,
		prst = function(t: GuiButton, akce: () -> ())
			prst(t, akce)
		end,
		zaoblit = Styl.zaoblit,
	}, ukazatSeznam, nove)
	prst(sbirka.t, function()
		hlavni.Visible = false
		knihaStrana.Visible = true
		kniha.otevrit(nil)
	end, -1)

	poZmeneStavu = function()
		if okno.jeOtevrene() then
			prekreslit()
			for _, f in poStavu do
				f()
			end
		end
	end

	-- Mazlicek a paprsky se toci jen pri otevrenem okne
	local toceni: RBXScriptConnection? = nil
	okno.poZmene(function(otevrene: boolean)
		if toceni then
			toceni:Disconnect()
			toceni = nil
		end
		if not otevrene then
			ukazatSeznam() -- okno se vzdy otevira na mazliccich
			return
		end
		uhel, skokOd, minule = 0, os.clock(), nil
		seznam.CanvasPosition = Vector2.zero
		seradit()
		prekreslit()
		predvest()
		toceni = RunService.RenderStepped:Connect(function(dt: number)
			if not hlavni.Visible then
				return
			end
			local ted = os.clock()
			uhel += dt * 0.6
			local t = (ted - skokOd) / 0.38
			scena.tocit(uhel, if t < 1 then math.sin(t * math.pi) * 0.16 else 0)
			paprsky.Rotation = ted * 8 % 360
			local sviti = next(nove) ~= nil
			novyStitek.Visible = sviti
			sbirka.obtah.Color = if sviti and ted * 2 % 1 < 0.5 then Styl.ZLATA else Styl.INK
			vejceStitek.Visible = sluzby.vejceVChovne()
			-- Bublina se pohupuje; kdyz ma mazlicek chut na svacinu, blika tlacitko Feed
			mrak.Rotation = math.sin(ted * 3) * 2
			krmit.obtah.Color = if prosi == "svacina" and ted * 2 % 1 < 0.5 then Styl.ZLATA else Styl.INK
		end)
	end)
end

-- Hud preda cestu do ostatnich oken
function Mazlicci.nastavit(nove_: Sluzby)
	sluzby = nove_
end

function Mazlicci.start()
	-- Nejdriv poslouchat, pak stavet: prvni stav nesmi utect
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		-- Novy objev (po vylihnuti): kniha se zvyrazni. Prvni stav je jen vychozi.
		local driv = znam
		local ted: { [string]: boolean } = {}
		for _, id in Druhy.PORADI do
			if novy.objevene[id] == true then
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
		if poZmeneStavu then
			poZmeneStavu()
		end
	end)
	OknoKrmeni.start()
	postavit()
end

return Mazlicci
