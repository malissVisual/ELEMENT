--!strict
-- Souboj v arene je videt (zadani autora 20. 12.). Server postavi v modelu Arena model Fight
-- s podobami Mine (mazlicek hrace) a Foe (souper z veze) a kazdy tah zapise do jeho atributu
-- (Systems/Souboje). Tady z nich na klientovi vznika vsechno, co se hybe:
--   utok             -> utocnik skoci k souperi a vrati se
--   zasah            -> zasazeny se otrese a bile blikne, nad nim vyleti cislo poskozeni
--                       (zivlovy utok barvou zivlu, silny zasah vetsi, slaby mensi a sedy)
--   zivoty           -> pruh se jmenem nad obema bojovniky
--   vyhra            -> souper se rozpadne na kosticky, hvezdy a konfety, mazlicek poskakuje
--   prohra           -> mazlicek se zmensi a zmizi v oblacku, souper si poskoci
--   zvuky            -> uder (silny hloubeji, slaby jen tukne), vyhra, prohra a nastup bosse hraji
--                       ve chvili, kdy se to v arene stane (Controllers/Zvuky.hrat)
-- Majitel i host jdou stejnou cestou (atributy), takze oba vidi totez. O nicem se tu nerozhoduje
-- a nic se neposila serveru. Za snimek se hybe jen se dvema modely a jen kdyz je souboj blizko.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Pohybnik = require(script.Parent.Parent.PohybMazlicka)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)
local Zvuky = require(script.Parent.Zvuky)

local Zapas = {}

local DOSAH = 220 -- dal od kamery se podoby nehybou
local BILA = Color3.fromRGB(255, 255, 255)
local SEDA = Color3.fromRGB(176, 182, 194)
local ZLATA = Color3.fromRGB(255, 214, 92)
local TMAVA = Color3.fromRGB(21, 36, 61)
local ZELENA = Color3.fromRGB(70, 206, 120)
local ORANZOVA = Color3.fromRGB(240, 180, 50)
local CERVENA = Color3.fromRGB(230, 80, 80)
local KONFETY = {
	Color3.fromRGB(255, 96, 110),
	Color3.fromRGB(255, 214, 92),
	Color3.fromRGB(96, 200, 255),
	Color3.fromRGB(140, 230, 120),
	Color3.fromRGB(214, 140, 255),
}
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local POMER_STITKU = 0.28 -- vyska pruhu zivotu se jmenem vuci jeho sirce

-- Jeden pohyb podoby: od casu `od` trva `trva` sekund, `jak(t)` vraci posun vuci mistu (t 0 az 1)
type Pohyb = { od: number, trva: number, jak: (t: number) -> CFrame }

type Bojovnik = {
	model: Model,
	zaklad: CFrame, -- kde stoji (nohy), predkem k souperi
	nos: number, -- jak daleko pred mistem konci telo
	vyska: number,
	nadHlavou: number, -- jak vysoko nad piskem je stred pruhu zivotu
	vrch: number, -- horni okraj pruhu zivotu nad piskem (kvuli zaberu kamery)
	pohyby: { Pohyb },
	faze: number, -- posun dychani, at se oba nehybou stejne
	pryc: boolean, -- porazeny uz neni videt
	kotva: Part, -- nad hlavou: pruh zivotu a cisla
	pruh: Frame,
	zivoty: TextLabel,
	max: number,
	barva: Color3, -- barva zivlu pro cisla jeho zivlovych utoku
	kostky: { Color3 },
	stavy: Frame, -- znacky nad pruhem zivotu (hori, stit, posila)
	stit: Part?, -- bublina kolem bojovnika
	figurka: Pohybnik.Figurka?, -- vyraz a tlapky
	nalada: string,
	naladaOd: number, -- os.clock()
	naladaTrva: number,
}

-- Prubeh kola s naucenymi utoky (Systems/Souboje, atribut Jevy)
type StavBojovnika = { hori: number?, stit: number?, posila: number? }
type Jevy = {
	ja: Utoky.Vysledek,
	souper: Utoky.Vysledek?,
	vynechal: boolean?, -- omraceny souper nehral
	horiSouper: number?,
	horiJa: number?,
	stavJa: StavBojovnika?,
	stavSouper: StavBojovnika?,
}

-- Jeden tah, jak ho server zapsal do atributu
type Tah = {
	dal: number,
	mujNasobek: number,
	mujTyp: string,
	dostal: number,
	jehoNasobek: number,
	jehoTyp: string,
	konec: string,
	zivotyJa: number,
	zivotySouper: number,
	jevy: Jevy?,
}

type Souboj = {
	model: Model,
	ja: Bojovnik,
	souper: Bojovnik,
	stred: Vector3,
	fronta: { Tah },
	bezi: boolean,
	oslava: boolean,
	zrusen: boolean,
	spojeni: { RBXScriptConnection },
}

local souboje: { [Model]: Souboj } = {}

-- Pohled majitele do areny po dobu souboje (okno Battle je tou dobou jen pruh dole)
local hrac = Players.LocalPlayer
local sleduji = false
local pohled: Tween? = nil

-- Jmenovky ve svete (cedule parcel a mostu, vybehy, mazlicci, trofeje, hnizda na skalkach, mince
-- a ikony sberu) by v zaberu souboje svitily mezi bojovniky a za zdi areny. Po dobu pohledu do areny
-- je klient majitele schova (T45), po souboji je vrati. Ostatni hraci je vidi dal.
-- Schovava se pres PlayerToHideFrom, ne pres Enabled: Enabled si prepinaji vlastnici jmenovek sami
-- (Sber, Vyloha, Krmeni), takze po souboji maji presne stav, jaky by mely bez nej. Zmena je jen
-- na tomto klientovi; kdyz hrac uprostred souboje odejde, neni co vracet.
local NECHAT = { Health = true, Damage = true, Status = true, Float = true } -- napisy souboje a letajici cisla (Efekty)
local schovaneCedule: { [BillboardGui]: Player | false } = {} -- komu byla jmenovka schovana predtim
local noveCedule: { RBXScriptConnection } = {}

local function schovatJmenovku(prvek: Instance)
	if prvek:IsA("BillboardGui") and not NECHAT[prvek.Name] and schovaneCedule[prvek] == nil and prvek.PlayerToHideFrom ~= hrac then
		schovaneCedule[prvek] = prvek.PlayerToHideFrom or false
		prvek.PlayerToHideFrom = hrac
	end
end

local function schovatCedule()
	local koreny: { Instance } = { workspace }
	local playerGui = hrac:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		table.insert(koreny, playerGui) -- ikony sberu a mince visi v PlayerGui s kotvou ve svete
	end
	for _, koren in koreny do
		for _, prvek in koren:GetDescendants() do
			schovatJmenovku(prvek)
		end
	end
	if #noveCedule > 0 then
		return
	end
	-- Server behem souboje stavi vybehy a mazlicky znovu (zprava Stav): nove jmenovky schovat taky
	for _, koren in koreny do
		table.insert(noveCedule, koren.DescendantAdded:Connect(function(prvek: Instance)
			if prvek:IsA("BillboardGui") then
				-- az po tvurci: jmeno a kotvu nastavuje tesne pred vlozenim nebo po nem
				task.defer(function()
					if sleduji then
						schovatJmenovku(prvek)
					end
				end)
			end
		end))
	end
end

local function vratitCedule()
	for _, spojeni in noveCedule do
		spojeni:Disconnect()
	end
	table.clear(noveCedule)
	for tabule, puvodne in schovaneCedule do
		-- jen kdyz ji mezitim neprepsal server (jmeno majitele ostrova)
		if tabule.PlayerToHideFrom == hrac then
			tabule.PlayerToHideFrom = puvodne or nil
		end
	end
	table.clear(schovaneCedule)
end

local function namirit()
	local kamera = workspace.CurrentCamera
	if not sleduji or not kamera then
		return
	end
	for model, s in souboje do
		local arena = model.Parent
		if model:GetAttribute("Majitel") == hrac.UserId and arena and arena:IsA("Model") then
			local misto = arena:GetPivot()
			-- Zaber podle velikosti bojovniku: dole zabira asi tretinu obrazovky pruh okna Battle (nohy
			-- bojovniku jsou proto nad nim), nahore je zlato a tlacitko Harbor, pod ktere patri pruhy zivotu.
			local okno = kamera.ViewportSize
			local pomer = math.max(okno.X / math.max(okno.Y, 1), 0.4)
			local nahore, doStran = 0, 0
			for _, b in { s.ja, s.souper } do
				nahore = math.max(nahore, b.vrch + 0.2)
				doStran = math.max(doStran, math.abs(misto:PointToObjectSpace(b.zaklad.Position).X) + b.nos + 1.2)
			end
			-- Na nizke obrazovce (telefon) konci horni rada HUDu az ve ctvrtine vysky a pruh okna Battle
			-- zacina az pod tremi ctvrtinami: bojovnici tam stoji niz a zaber konci pod horni radou,
			-- jinak jmeno nad vysokym bojovnikem (boss) lezelo v horni rade vedle gemu.
			local nizka = okno.Y < 500
			local NOHY = if nizka then 0.69 else 0.58 -- kde na vysce obrazovky stoji bojovnici (0 nahore, 1 dole)
			local POD_HUDEM = if nizka then 0.24 else 0.2 -- horni cast obrazovky patri HUDu
			local vyskaZaberu = math.max(nahore / (NOHY - POD_HUDEM), 2 * doStran / (0.92 * pomer))
			local fov = 60
			local dal = vyskaZaberu / (2 * math.tan(math.rad(fov / 2)))
			if dal > Arena.POHLED_NEJDAL then
				-- Dal uz je zed s branou: misto couvani se rozsiri zaber
				dal = Arena.POHLED_NEJDAL
				fov = math.min(if nizka then 80 else 78, math.deg(2 * math.atan(vyskaZaberu / (2 * dal))))
			end
			dal = math.max(dal, 5.5)
			local polovina = math.tan(math.rad(fov / 2))
			local sklon = math.rad(12) -- kamera se diva mirne dolu
			local podStredem = math.atan((NOHY - 0.5) * 2 * polovina)
			local nohy = s.ja.zaklad.Position.Y - misto.Position.Y
			local vyska = nohy + dal * math.tan(sklon + podStredem)
			local odkud = misto:PointToWorldSpace(Vector3.new(0, vyska, -dal))
			local kam = misto:PointToWorldSpace(Vector3.new(0, vyska - dal * math.tan(sklon), 0))
			kamera.CameraType = Enum.CameraType.Scriptable
			schovatCedule()
			if pohled then
				pohled:Cancel()
			end
			local t = TweenService:Create(kamera, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.lookAt(odkud, kam),
				FieldOfView = fov,
			})
			pohled = t
			t:Play()
			return
		end
	end
end

-- Hud: pri souboji se kamera diva do areny hrace, po nem se vrati k postave
function Zapas.sledovat(zapnout: boolean)
	if sleduji == zapnout then
		return
	end
	sleduji = zapnout
	if zapnout then
		namirit()
		return
	end
	if pohled then
		pohled:Cancel()
		pohled = nil
	end
	vratitCedule()
	local kamera = workspace.CurrentCamera
	if kamera and kamera.CameraType == Enum.CameraType.Scriptable then
		kamera.CameraType = Enum.CameraType.Custom
		kamera.FieldOfView = 70
		local postava = hrac.Character
		local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
		if clovek then
			kamera.CameraSubject = clovek
		end
	end
end

local function cislo(hodnota: unknown, jinak: number): number
	return if typeof(hodnota) == "number" then hodnota else jinak
end

local function retezec(hodnota: unknown): string
	return if typeof(hodnota) == "string" then hodnota else ""
end

local function kotva(misto: Vector3): Part
	local dil = Instance.new("Part")
	dil.Name = "FightEffect"
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.Transparency = 1
	dil.Size = Vector3.one
	dil.Position = misto
	dil.Parent = workspace
	return dil
end

type Castice = { barva: Color3, barva2: Color3?, pocet: number, velikost: number, rychlost: NumberRange, zivot: NumberRange, rozptyl: number, tiha: number }

local function vypustit(misto: Vector3, c: Castice)
	local dil = kotva(misto)
	Debris:AddItem(dil, c.zivot.Max + 0.5)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Color = ColorSequence.new(c.barva, c.barva2 or c.barva)
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, c.velikost), NumberSequenceKeypoint.new(1, 0) })
	zdroj.Lifetime = c.zivot
	zdroj.Speed = c.rychlost
	zdroj.EmissionDirection = Enum.NormalId.Top
	zdroj.SpreadAngle = Vector2.new(c.rozptyl, c.rozptyl)
	zdroj.Acceleration = Vector3.new(0, -c.tiha, 0)
	zdroj.RotSpeed = NumberRange.new(-220, 220)
	zdroj.Rotation = NumberRange.new(0, 360)
	zdroj.LightEmission = 0.5
	zdroj.Rate = 0
	zdroj.Parent = dil
	zdroj:Emit(c.pocet)
end

-- Cislo poskozeni: vyleti nad zasazenym a zmizi. sirka ve studech urcuje i velikost pisma.
local function poskozeni(misto: Vector3, text: string, barva: Color3, sirka: number, pomer: number?)
	local dil = kotva(misto)
	Debris:AddItem(dil, 1.5)
	local stitek = Instance.new("BillboardGui")
	stitek.Name = "Damage"
	stitek.Size = UDim2.fromScale(sirka, sirka * (pomer or 0.42))
	stitek.StudsOffset = Vector3.new(0, 0, 2.5) -- bliz ke kamere, at cislo neskonci za pruhem zivotu
	stitek.LightInfluence = 0
	stitek.MaxDistance = DOSAH
	stitek.Adornee = dil
	local napis = Instance.new("TextLabel")
	napis.BackgroundTransparency = 1
	napis.Size = UDim2.fromScale(1, 1)
	napis.FontFace = FONT
	napis.TextScaled = true
	napis.Text = text
	napis.TextColor3 = barva
	napis.TextStrokeColor3 = TMAVA
	napis.TextStrokeTransparency = 0
	napis.Parent = stitek
	stitek:SetAttribute("Text", text)
	stitek.Parent = dil
	local mera = Instance.new("UIScale")
	mera.Scale = 0.4
	mera.Parent = napis
	TweenService:Create(mera, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(stitek, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 2, 0) }):Play()
	local mizet = TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.8)
	TweenService:Create(napis, mizet, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

-- Pruh zivotu se jmenem nad hlavou. Vraci kotvu, vypln pruhu a napis s cisly.
local function stitekZivotu(misto: Vector3, jmeno: string, boss: boolean, sirka: number): (Part, Frame, TextLabel)
	local dil = kotva(misto)
	local stitek = Instance.new("BillboardGui")
	stitek.Name = "Health"
	stitek.Size = UDim2.fromScale(sirka, sirka * POMER_STITKU)
	stitek.LightInfluence = 0
	stitek.MaxDistance = DOSAH
	stitek.Adornee = dil
	local napis = Instance.new("TextLabel")
	napis.Name = "Title" -- ne "Name": to je vlastnost kazde instance
	napis.BackgroundTransparency = 1
	napis.Size = UDim2.fromScale(1, 0.5)
	napis.FontFace = FONT
	napis.TextScaled = true
	napis.Text = jmeno
	napis.TextColor3 = if boss then ZLATA else BILA
	napis.TextStrokeColor3 = TMAVA
	napis.TextStrokeTransparency = 0
	napis.Parent = stitek
	local pozadi = Instance.new("Frame")
	pozadi.Name = "Bar"
	pozadi.Position = UDim2.fromScale(0.04, 0.56)
	pozadi.Size = UDim2.fromScale(0.92, 0.38)
	pozadi.BackgroundColor3 = TMAVA
	pozadi.BorderSizePixel = 0
	pozadi.Parent = stitek
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0.4, 0)
	roh.Parent = pozadi
	local okraj = Instance.new("UIStroke")
	okraj.Color = TMAVA
	okraj.Thickness = 2
	okraj.Parent = pozadi
	local pruh = Instance.new("Frame")
	pruh.Name = "Fill"
	pruh.Size = UDim2.fromScale(1, 1)
	pruh.BackgroundColor3 = ZELENA
	pruh.BorderSizePixel = 0
	pruh.Parent = pozadi
	local roh2 = Instance.new("UICorner")
	roh2.CornerRadius = UDim.new(0.4, 0)
	roh2.Parent = pruh
	local zivoty = Instance.new("TextLabel")
	zivoty.Name = "Value"
	zivoty.BackgroundTransparency = 1
	zivoty.Size = UDim2.fromScale(1, 1)
	zivoty.ZIndex = 2
	zivoty.FontFace = FONT
	zivoty.TextScaled = true
	zivoty.TextColor3 = BILA
	zivoty.TextStrokeColor3 = TMAVA
	zivoty.TextStrokeTransparency = 0.2
	zivoty.Parent = pozadi
	stitek.Parent = dil
	return dil, pruh, zivoty
end

-- Rada znacek nad pruhem zivotu: co na bojovnikovi prave je
local function stitekStavu(kde: Part, sirka: number): Frame
	local stitek = Instance.new("BillboardGui")
	stitek.Name = "Status"
	stitek.Size = UDim2.fromScale(sirka, sirka * 0.24)
	stitek.StudsOffsetWorldSpace = Vector3.new(0, sirka * (POMER_STITKU + 0.24) / 2 + 0.1, 0)
	stitek.LightInfluence = 0
	stitek.MaxDistance = DOSAH
	stitek.Adornee = kde
	local radek = Instance.new("Frame")
	radek.Size = UDim2.fromScale(1, 1)
	radek.BackgroundTransparency = 1
	radek.Parent = stitek
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rada.Padding = UDim.new(0.03, 0)
	rada.Parent = radek
	stitek.Parent = kde
	return radek
end

local function ukazatStavy(b: Bojovnik, stav: StavBojovnika?)
	for _, stary in b.stavy:GetChildren() do
		if stary:IsA("Frame") then
			stary:Destroy()
		end
	end
	local function znacka(klic: string)
		local f = Instance.new("Frame")
		f.Name = klic
		f.BackgroundColor3 = TMAVA
		f.BackgroundTransparency = 0.25
		f.Size = UDim2.fromScale(1, 1)
		f.SizeConstraint = Enum.SizeConstraint.RelativeYY
		local roh = Instance.new("UICorner")
		roh.CornerRadius = UDim.new(0.25, 0)
		roh.Parent = f
		local art = Instance.new("Frame")
		art.BackgroundTransparency = 1
		art.Position = UDim2.fromScale(0.12, 0.12)
		art.Size = UDim2.fromScale(0.76, 0.76)
		art.Parent = f
		Obrazky.nastav(art, klic)
		f.Parent = b.stavy
	end
	if stav and (stav.hori or 0) > 0 then
		znacka("Plamen")
	end
	if stav and (stav.stit or 0) > 0 then
		znacka("Stit")
	end
	if stav and stav.posila then
		znacka("Posila")
	end
	if b.stit and not (stav and (stav.stit or 0) > 0) then
		b.stit:Destroy()
		b.stit = nil
	end
end

local function ukazatZivoty(b: Bojovnik, kolik: number, hned: boolean)
	local pomer = math.clamp(kolik / math.max(b.max, 1), 0, 1)
	local cil = UDim2.fromScale(pomer, 1)
	if hned then
		b.pruh.Size = cil
	else
		TweenService:Create(b.pruh, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = cil }):Play()
	end
	b.pruh.BackgroundColor3 = if pomer > 0.5 then ZELENA elseif pomer > 0.2 then ORANZOVA else CERVENA
	b.zivoty.Text = `{math.max(0, kolik)} / {b.max}`
	b.kotva:SetAttribute("Zivoty", kolik)
end

-- Zmeri podobu v jejim vlastnim smeru: kam az dosahne dopredu a jak je vysoka
local function novyBojovnik(model: Model, jmeno: string, max: number, druhId: string, boss: boolean, poradi: number): Bojovnik
	local zaklad = model:GetPivot()
	local nos, vyska = 0.5, 1
	local kostky: { Color3 } = {}
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") then
			local p = zaklad:PointToObjectSpace(d.Position)
			-- Podoba je vuci svetu otocena o ctvrt kruhu: jeji delka je ve svete sirka nebo delka dilu
			local delka = math.abs(zaklad:VectorToObjectSpace(d.CFrame:VectorToWorldSpace(d.Size)).Z)
			nos = math.max(nos, -p.Z + delka / 2)
			vyska = math.max(vyska, p.Y + d.Size.Y / 2)
			if d.Size.Magnitude > 0.5 and #kostky < 16 then
				table.insert(kostky, d.Color)
			end
		end
	end
	local druh = Druhy.najit(druhId)
	local barva = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else BILA
	-- Pruh zivotu je velky podle bojovnika: nad mladetem maly, nad bossem siroky
	local sirka = math.clamp(1.3 + vyska * 0.85, 2.4, 5.2)
	local nadHlavou = vyska + 0.4 + sirka * POMER_STITKU / 2
	local dil, pruh, zivoty = stitekZivotu((zaklad * CFrame.new(0, nadHlavou, 0)).Position, jmeno, boss, sirka)
	return {
		model = model,
		zaklad = zaklad,
		nos = nos,
		vyska = vyska,
		nadHlavou = nadHlavou,
		vrch = nadHlavou + sirka * POMER_STITKU / 2,
		pohyby = {},
		faze = poradi * 2.3,
		pryc = false,
		kotva = dil,
		pruh = pruh,
		zivoty = zivoty,
		max = max,
		barva = (barva or BILA):Lerp(BILA, 0.35),
		kostky = kostky,
		stavy = stitekStavu(dil, sirka),
		stit = nil,
		figurka = Pohybnik.figurka(model),
		nalada = "klid",
		naladaOd = 0,
		naladaTrva = 0,
	}
end

-- Vyraz na chvili: "rev" pri utoku, "bolest" pri zasahu, "radost" po vyhre
local function tvarit(b: Bojovnik, nalada: string, trva: number)
	b.nalada, b.naladaOd, b.naladaTrva = nalada, os.clock(), trva
end

local function pohyb(b: Bojovnik, zaJak: number, trva: number, jak: (t: number) -> CFrame)
	table.insert(b.pohyby, { od = os.clock() + zaJak, trva = trva, jak = jak })
end

-- Skok k souperi a zpet. Zasah prijde v okamziku `NARAZ` sekund po zacatku.
local NARAZ = 0.16
local function vyrazit(b: Bojovnik, jakDaleko: number)
	tvarit(b, "rev", 0.7)
	pohyb(b, 0, 0.5, function(t: number): CFrame
		local k: number
		if t < 0.32 then
			k = (t / 0.32) ^ 2 -- rozbeh
		elseif t < 0.42 then
			k = 1
		else
			k = 1 - ((t - 0.42) / 0.58) ^ 0.7
		end
		return CFrame.new(0, 0.5 * math.sin(math.min(t / 0.42, 1) * math.pi), -jakDaleko * k) * CFrame.Angles(-0.3 * k, 0, 0)
	end)
end

local function otrest(b: Bojovnik, sila: number)
	tvarit(b, "bolest", 0.5)
	pohyb(b, 0, 0.38, function(t: number): CFrame
		local u = 1 - t
		return CFrame.new(0.2 * sila * math.sin(t * 34) * u, 0, 0.55 * sila * u) * CFrame.Angles(0.22 * sila * u, 0, 0)
	end)
	-- Bile bliknuti pres celou podobu
	local zar = Instance.new("Highlight")
	zar.Name = "Hit"
	zar.DepthMode = Enum.HighlightDepthMode.Occluded
	zar.FillColor = BILA
	zar.FillTransparency = 0.1
	zar.OutlineTransparency = 1
	zar.Adornee = b.model
	zar.Parent = b.kotva
	TweenService:Create(zar, TweenInfo.new(0.28), { FillTransparency = 1 }):Play()
	Debris:AddItem(zar, 0.32)
end

local function poskocit(b: Bojovnik, zaJak: number, vyska: number)
	pohyb(b, zaJak, 0.42, function(t: number): CFrame
		return CFrame.new(0, vyska * math.sin(t * math.pi), 0) * CFrame.Angles(0, 0, 0.12 * math.sin(t * math.pi * 2))
	end)
end

-- Zasah: otres, bliknuti, cislo a pruh zivotu. Vraci nic, jen ukaze.
local function zasah(utocnik: Bojovnik, cil: Bojovnik, kolik: number, nasobek: number, zivel: boolean, zbyva: number, nahlas: boolean, barvaUtoku: Color3?)
	if nahlas then
		Zvuky.hrat(if nasobek > 1 then "uderSilny" elseif nasobek < 1 then "uderSlaby" else "uder")
	end
	otrest(cil, if nasobek > 1 then 1.5 elseif nasobek < 1 then 0.6 else 1)
	local barva = if nasobek < 1 then SEDA elseif barvaUtoku then barvaUtoku elseif zivel then utocnik.barva else BILA
	local sirka = if nasobek > 1 then 5.4 elseif nasobek < 1 then 2.6 else 3.6
	local nad = (cil.zaklad * CFrame.new(0, cil.vyska * 0.75, 0)).Position
	poskozeni(nad, if nasobek > 1 then `-{kolik}!` else `-{kolik}`, barva, sirka)
	vypustit(nad, {
		barva = barvaUtoku or (if zivel then utocnik.barva else BILA),
		barva2 = BILA,
		pocet = if nasobek > 1 then 16 else 8,
		velikost = 0.5,
		rychlost = NumberRange.new(6, 12),
		zivot = NumberRange.new(0.25, 0.5),
		rozptyl = 180,
		tiha = 14,
	})
	ukazatZivoty(cil, zbyva, false)
end

local function schovat(b: Bojovnik)
	b.pryc = true
	b.pohyby = {}
	b.model:PivotTo(b.zaklad * CFrame.new(0, -400, 0))
	for _, stitek in b.kotva:GetChildren() do
		if stitek:IsA("BillboardGui") then
			stitek.Enabled = false
		end
	end
	if b.stit then
		b.stit:Destroy()
		b.stit = nil
	end
end

-- Porazeny souper se rozpadne na kosticky ve svych barvach
local function rozpad(b: Bojovnik)
	local stred = (b.zaklad * CFrame.new(0, b.vyska * 0.5, 0)).Position
	local nahoda = Random.new()
	local zem = b.zaklad.Position.Y
	local mera = math.clamp(b.vyska / 2.4, 0.7, 1.8)
	for i, barva in b.kostky do
		local s = nahoda:NextNumber(0.4, 0.75) * mera
		local k = Instance.new("Part")
		k.Name = "FightCube"
		k.Anchored = true
		k.Size = Vector3.new(s, s, s)
		k.Color = barva
		k.Material = Enum.Material.Plastic
		k.TopSurface = Enum.SurfaceType.Studs
		k.CanCollide = false
		k.CanQuery = false
		k.CanTouch = false
		k.CastShadow = false
		local start = stred + Vector3.new(nahoda:NextNumber(-0.6, 0.6), nahoda:NextNumber(-0.5, 0.6), nahoda:NextNumber(-0.6, 0.6)) * b.vyska * 0.4
		k.CFrame = CFrame.new(start)
		k.Parent = workspace
		-- Vyleti do stran a nahoru, spadne na pisek, odskoci a zmizi
		local uhel = i / #b.kostky * math.pi * 2 + nahoda:NextNumber(-0.3, 0.3)
		local smer = Vector3.new(math.cos(uhel), 0, math.sin(uhel))
		local dolet = nahoda:NextNumber(1.6, 3.6) * mera
		local vrchol = CFrame.new(start + smer * dolet * 0.55 + Vector3.new(0, nahoda:NextNumber(1.6, 3.2) * mera, 0)) * CFrame.Angles(nahoda:NextNumber(0, 6), nahoda:NextNumber(0, 6), 0)
		local dopad = CFrame.new(Vector3.new(start.X, zem + s / 2, start.Z) + smer * dolet) * CFrame.Angles(0, nahoda:NextNumber(0, 6), 0)
		local nahoru = TweenService:Create(k, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = vrchol })
		nahoru.Completed:Once(function()
			TweenService:Create(k, TweenInfo.new(0.5, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = dopad }):Play()
		end)
		nahoru:Play()
		TweenService:Create(k, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 1.15), { Size = Vector3.zero, Transparency = 1 }):Play()
		Debris:AddItem(k, 1.6)
	end
	schovat(b)
end

local function oslava(s: Souboj)
	local nad = s.stred + Vector3.new(0, 1.2, 0)
	vypustit((s.souper.zaklad * CFrame.new(0, s.souper.vyska * 0.5, 0)).Position, {
		barva = ZLATA, barva2 = BILA, pocet = 26, velikost = 0.8,
		rychlost = NumberRange.new(9, 18), zivot = NumberRange.new(0.5, 1), rozptyl = 180, tiha = 12,
	})
	for _, barva in KONFETY do
		vypustit(nad, {
			barva = barva, pocet = 14, velikost = 0.42,
			rychlost = NumberRange.new(16, 28), zivot = NumberRange.new(1.2, 2.2), rozptyl = 38, tiha = 26,
		})
	end
	-- Mazlicek se raduje, dokud hrac souboj nezavre
	s.oslava = true
	tvarit(s.ja, "radost", math.huge)
	task.spawn(function()
		while s.oslava and not s.zrusen do
			poskocit(s.ja, 0, 0.9)
			poskocit(s.ja, 0.45, 0.55)
			task.wait(1.5)
		end
	end)
end

local function porazka(s: Souboj)
	local b = s.ja
	local misto = (b.zaklad * CFrame.new(0, b.vyska * 0.4, 0)).Position
	-- Mazlicek si sedne a zmensuje se
	b.pohyby = {}
	local kroky = 9
	for i = 1, kroky do
		if s.zrusen then
			return
		end
		b.model:ScaleTo(1 - 0.72 * i / kroky)
		task.wait(0.05)
	end
	vypustit(misto, {
		barva = Color3.fromRGB(232, 236, 244), barva2 = Color3.fromRGB(170, 178, 196), pocet = 22, velikost = 1.5,
		rychlost = NumberRange.new(2, 6), zivot = NumberRange.new(0.5, 0.9), rozptyl = 180, tiha = -3,
	})
	schovat(b)
	b.model:ScaleTo(1)
	poskocit(s.souper, 0.1, 0.7)
	poskocit(s.souper, 0.55, 0.45)
end

-- Zvuky souboje slysi majitel a kdo stoji s kamerou do 70 studu od areny
local function slysim(s: Souboj): boolean
	if s.model:GetAttribute("Majitel") == hrac.UserId then
		return true
	end
	local kamera = workspace.CurrentCamera
	return kamera ~= nil and (kamera.CFrame.Position - s.stred).Magnitude <= 70
end

local function stredTela(b: Bojovnik): Vector3
	return (b.zaklad * CFrame.new(0, b.vyska * 0.5, 0)).Position
end

-- Jeden utok s naucenymi ucinky: pohyb utocnika, strela, zasahy jeden po druhem a co se stalo jemu samemu
local function zahratUtok(s: Souboj, kdo: Bojovnik, cil: Bojovnik, v: Utoky.Vysledek, nahlas: boolean, zrychlit: number)
	local u = Utoky.najit(v.id)
	tvarit(kdo, "rev", 0.8)
	local mezera = (kdo.zaklad.Position - cil.zaklad.Position).Magnitude
	local skok = math.max(0.8, mezera - kdo.nos - cil.nos + 0.25)
	local barva: Color3? = nil
	local jak = ""
	if u then
		jak = u.jak
		local zakladBarvy = if u.zivel then Druhy.BARVY_ELEMENTU[u.zivel]:Lerp(BILA, 0.2) elseif u.vsechny then kdo.barva else UtokEfekt.OBECNA
		barva = zakladBarvy
		-- Jmeno utoku na jednom radku mezi bojovniky; nad utocnikem prekryvalo jmenovku a zivoty
		poskozeni((kdo.zaklad.Position + cil.zaklad.Position) / 2 + Vector3.new(0, -0.7, 0), u.jmeno, zakladBarvy, 4.2, 0.2)
		task.wait(0.22 * zrychlit)
		if s.zrusen then return end
	end
	if #v.zasahy > 0 then
		if u and jak ~= "vic" then
			poskocit(kdo, 0, 0.8)
			task.wait(UtokEfekt.strela(jak, stredTela(kdo), stredTela(cil), cil.zaklad.Position, barva or BILA))
		else
			vyrazit(kdo, skok)
			task.wait(NARAZ)
		end
		if s.zrusen then return end
		local zbyde = 0
		for _, dal in v.zasahy do
			zbyde += dal
		end
		for i, dal in v.zasahy do
			zbyde -= dal
			if i > 1 then
				task.wait(0.13)
				if s.zrusen then return end
			end
			if u and jak == "vic" then
				UtokEfekt.strela("vic", stredTela(kdo), stredTela(cil), cil.zaklad.Position, barva or BILA)
			end
			zasah(kdo, cil, dal, v.nasobek, v.id == "element", math.min(cil.max, v.zbyva + zbyde), nahlas, barva)
		end
		if v.kryto and cil.stit then
			UtokEfekt.prasknout(cil.stit)
			cil.stit = nil
		end
	end
	local nadCilem = (cil.zaklad * CFrame.new(0, cil.vyska + 0.6, 0)).Position
	if v.omracil then
		task.wait(0.2 * zrychlit)
		if s.zrusen then return end
		poskozeni(nadCilem, Texty.UTOK_OMRACEN, ZLATA, 4.4)
	end
	local sirka = math.max(kdo.vyska, kdo.nos * 2)
	if v.vyleceno > 0 then
		UtokEfekt.leceni(stredTela(kdo), sirka * 0.55)
		poskozeni((kdo.zaklad * CFrame.new(0, kdo.vyska, 0)).Position, `+{v.vyleceno}`, ZELENA, 3.8)
		ukazatZivoty(kdo, v.moje, false)
		if nahlas then
			Zvuky.hrat("krmeni")
		end
	end
	if v.stit then
		if kdo.stit then
			kdo.stit:Destroy()
		end
		kdo.stit = UtokEfekt.bublina(stredTela(kdo), sirka * 1.25 + 0.6)
		if nahlas then
			Zvuky.hrat("dosed")
		end
	end
	if v.posila then
		UtokEfekt.posila(kdo.zaklad.Position, sirka * 0.6)
		poskocit(kdo, 0, 0.6)
		if nahlas then
			Zvuky.hrat("level")
		end
	end
end

-- Kolo s naucenymi utoky: hrac, souper (nebo vynecha), horeni a znacky stavu
local function prehratJevy(s: Souboj, tah: Tah, jevy: Jevy, nahlas: boolean, zrychlit: number)
	local ja, souper = s.ja, s.souper
	zahratUtok(s, ja, souper, jevy.ja, nahlas, zrychlit)
	if s.zrusen or (tah.konec == "vyhra" and not jevy.souper and not jevy.vynechal) then
		return
	end
	task.wait(0.55 * zrychlit)
	if s.zrusen then return end
	if jevy.souper then
		zahratUtok(s, souper, ja, jevy.souper, nahlas, zrychlit)
		if s.zrusen then return end
	elseif jevy.vynechal then
		poskozeni((souper.zaklad * CFrame.new(0, souper.vyska * 0.8, 0)).Position, Texty.UTOK_VYNECHAL, SEDA, 4)
		otrest(souper, 0.5)
	end
	local function horet(b: Bojovnik, kolik: number?, zbyva: number)
		if kolik and kolik > 0 then
			poskozeni((b.zaklad * CFrame.new(0, b.vyska * 0.75, 0)).Position, `-{kolik}`, UtokEfekt.POSILA, 3)
			UtokEfekt.jiskry(stredTela(b), UtokEfekt.POSILA, 14, 0.6, 7, -12)
			ukazatZivoty(b, zbyva, false)
		end
	end
	if (jevy.horiSouper or 0) > 0 or (jevy.horiJa or 0) > 0 then
		task.wait(0.4 * zrychlit)
		if s.zrusen then return end
		horet(souper, jevy.horiSouper, tah.zivotySouper)
		horet(ja, jevy.horiJa, tah.zivotyJa)
	end
	ukazatStavy(ja, jevy.stavJa)
	ukazatStavy(souper, jevy.stavSouper)
end

-- Prehraje jeden tah. `rychle` zkrati cekani, kdyz uz ceka dalsi tah.
local function prehrat(s: Souboj, tah: Tah)
	local function cekat(kolik: number)
		task.wait(if #s.fronta > 0 then kolik * 0.45 else kolik)
	end
	local ja, souper = s.ja, s.souper
	local nahlas = slysim(s)
	local mezera = (ja.zaklad.Position - souper.zaklad.Position).Magnitude
	local skok = math.max(0.8, mezera - ja.nos - souper.nos + 0.25)
	local jevy = tah.jevy
	if jevy then
		prehratJevy(s, tah, jevy, nahlas, if #s.fronta > 0 then 0.45 else 1)
		if s.zrusen then return end
	elseif tah.dal > 0 or tah.konec == "vyhra" then
		vyrazit(ja, skok)
		task.wait(NARAZ)
		if s.zrusen then return end
		zasah(ja, souper, tah.dal, tah.mujNasobek, tah.mujTyp == "element", tah.zivotySouper, nahlas)
	end
	if tah.konec == "vyhra" then
		cekat(0.3)
		if s.zrusen then return end
		rozpad(souper)
		oslava(s)
		if nahlas then
			Zvuky.hrat("vyhra")
		end
		return
	end
	if not jevy then
		cekat(0.55)
		if s.zrusen then return end
	end
	if not jevy and (tah.dostal > 0 or tah.konec == "prohra") then
		vyrazit(souper, skok)
		task.wait(NARAZ)
		if s.zrusen then return end
		zasah(souper, ja, tah.dostal, tah.jehoNasobek, tah.jehoTyp == "element", tah.zivotyJa, nahlas)
	end
	if tah.konec == "prohra" then
		cekat(0.4)
		if s.zrusen then return end
		if nahlas then
			Zvuky.hrat("prohra")
		end
		porazka(s)
		return
	end
	cekat(0.4)
end

local function precistTah(model: Model): Tah
	local jevy: Jevy? = nil
	local zapis = retezec(model:GetAttribute("Jevy"))
	if zapis ~= "" then
		local ok, vysledek = pcall(function(): any
			return HttpService:JSONDecode(zapis)
		end)
		if ok then
			jevy = vysledek
		end
	end
	return {
		jevy = jevy,
		dal = cislo(model:GetAttribute("Dal"), 0),
		mujNasobek = cislo(model:GetAttribute("MujNasobek"), 1),
		mujTyp = retezec(model:GetAttribute("MujTyp")),
		dostal = cislo(model:GetAttribute("Dostal"), 0),
		jehoNasobek = cislo(model:GetAttribute("JehoNasobek"), 1),
		jehoTyp = retezec(model:GetAttribute("JehoTyp")),
		konec = retezec(model:GetAttribute("Konec")),
		zivotyJa = cislo(model:GetAttribute("ZivotyJa"), 0),
		zivotySouper = cislo(model:GetAttribute("ZivotySouper"), 0),
	}
end

local function zrusit(model: Model)
	local s = souboje[model]
	if not s then
		return
	end
	souboje[model] = nil
	s.zrusen = true
	s.oslava = false
	for _, spoj in s.spojeni do
		spoj:Disconnect()
	end
	-- Kdo jeste stal, zmizi v oblacku prachu
	for _, b in { s.ja, s.souper } do
		if not b.pryc then
			vypustit((b.zaklad * CFrame.new(0, b.vyska * 0.4, 0)).Position, {
				barva = Color3.fromRGB(226, 214, 186), pocet = 10, velikost = 1,
				rychlost = NumberRange.new(2, 5), zivot = NumberRange.new(0.3, 0.6), rozptyl = 180, tiha = -2,
			})
		end
		b.kotva:Destroy()
		if b.stit then
			b.stit:Destroy()
			b.stit = nil
		end
	end
end

local function pridat(model: Instance)
	if not model:IsA("Model") or souboje[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local mujModel = model:WaitForChild(Arena.JMENA_BOJOVNIKU[1], 5)
	local jehoModel = model:WaitForChild(Arena.JMENA_BOJOVNIKU[2], 5)
	if not mujModel or not jehoModel or not mujModel:IsA("Model") or not jehoModel:IsA("Model") then
		return
	end
	if souboje[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local boss = model:GetAttribute("Boss") == true
	local jmenoStrazce = retezec(model:GetAttribute("Jmeno")) -- strazce z pribehu (Shared.Boj)
	local function jmeno(druhId: unknown, level: unknown): string
		local druh = if typeof(druhId) == "string" then Druhy.najit(druhId) else nil
		return Texty.level(if druh then druh.jmeno else "?", cislo(level, 1))
	end
	local ja = novyBojovnik(mujModel, jmeno(model:GetAttribute("DruhJa"), model:GetAttribute("LevelJa")), cislo(model:GetAttribute("MaxJa"), 1), retezec(model:GetAttribute("DruhJa")), false, 1)
	local souper = novyBojovnik(
		jehoModel,
		if jmenoStrazce ~= "" then jmenoStrazce elseif boss then Texty.BOSS else jmeno(model:GetAttribute("DruhSouper"), model:GetAttribute("LevelSouper")),
		cislo(model:GetAttribute("MaxSouper"), 1),
		retezec(model:GetAttribute("DruhSouper")),
		boss,
		2
	)
	local s: Souboj = {
		model = model,
		ja = ja,
		souper = souper,
		stred = model:GetPivot().Position,
		fronta = {},
		bezi = false,
		oslava = false,
		zrusen = false,
		spojeni = {},
	}
	souboje[model] = s
	ukazatZivoty(ja, cislo(model:GetAttribute("ZivotyJa"), ja.max), true)
	ukazatZivoty(souper, cislo(model:GetAttribute("ZivotySouper"), souper.max), true)
	-- Kdo prisel az po konci (nebo se arena presunula po dobojovani), porazeneho uz nevidi
	local konec = model:GetAttribute("Konec")
	if konec == "vyhra" then
		schovat(souper)
	elseif konec == "prohra" then
		schovat(ja)
	end
	if model:GetAttribute("Majitel") == hrac.UserId then
		namirit()
	end
	-- Nastup bosse: jen na zacatku souboje, ne kdyz se podoby stavi znovu po presunu areny
	if boss and konec == "" and cislo(model:GetAttribute("ZivotySouper"), 0) >= souper.max and cislo(model:GetAttribute("ZivotyJa"), 0) >= ja.max and slysim(s) then
		Zvuky.hrat("boss")
	end
	table.insert(s.spojeni, model:GetAttributeChangedSignal("Tah"):Connect(function()
		if cislo(model:GetAttribute("Tah"), 0) <= 0 then
			return
		end
		table.insert(s.fronta, precistTah(model))
		if s.bezi then
			return
		end
		s.bezi = true
		task.spawn(function()
			while not s.zrusen and #s.fronta > 0 do
				prehrat(s, table.remove(s.fronta, 1) :: Tah)
			end
			s.bezi = false
		end)
	end))
end

-- Jednou za snimek: podoby dychaji a prehravaji sve pohyby
local function snimek()
	if next(souboje) == nil then
		return
	end
	local kamera = workspace.CurrentCamera
	local ted = os.clock()
	for _, s in souboje do
		if kamera and (kamera.CFrame.Position - s.stred).Magnitude > DOSAH then
			continue
		end
		for _, b in { s.ja, s.souper } do
			if b.pryc then
				continue
			end
			-- Dychani: lehke pohupovani, pri kterem nohy zustavaji na pisku
			local cf = b.zaklad * CFrame.new(0, 0.05 + 0.05 * math.sin(ted * 3.2 + b.faze), 0) * CFrame.Angles(0.03 * math.sin(ted * 3.2 + b.faze), 0, 0)
			for i = #b.pohyby, 1, -1 do
				local p = b.pohyby[i]
				local t = (ted - p.od) / p.trva
				if t >= 1 then
					table.remove(b.pohyby, i)
				elseif t >= 0 then
					cf *= p.jak(t)
				end
			end
			local figurka = b.figurka
			if figurka then
				local t = ted - b.naladaOd
				local p = if t < b.naladaTrva then Pohybnik.nalada(b.nalada, t) else Pohybnik.nalada("klid", ted + b.faze)
				-- Hlavu pootoci ke kamere, at je mu videt do tvare
				if kamera then
					local bok = math.clamp(b.zaklad:PointToObjectSpace(kamera.CFrame.Position).X / 6, -1, 1)
					p.hlava = (p.hlava or Vector3.zero) + Vector3.new(0, -26 * bok, 0)
				end
				Pohybnik.poza(figurka, cf, p)
			else
				b.model:PivotTo(cf)
			end
		end
	end
end

function Zapas.start()
	CollectionService:GetInstanceAddedSignal(Arena.STITEK_SOUBOJE):Connect(function(model: Instance)
		task.spawn(pridat, model)
	end)
	CollectionService:GetInstanceRemovedSignal(Arena.STITEK_SOUBOJE):Connect(function(model: Instance)
		if model:IsA("Model") then
			zrusit(model)
		end
	end)
	for _, model in CollectionService:GetTagged(Arena.STITEK_SOUBOJE) do
		task.spawn(pridat, model)
	end
	RunService.Heartbeat:Connect(snimek)
end

return Zapas
