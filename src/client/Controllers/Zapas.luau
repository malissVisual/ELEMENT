--!strict
-- Souboj v arene je videt (zadani autora 20. 12.) a od 24. 12. je to show. Server da do modelu Arena
-- model Fight, do jeho atributu zapise oba tymy (TymJa, TymSouper) a potom kazdy tah (Systems/Souboje).
-- Tady z nich na klientovi vznika vsechno, co je videt, i podoby Mine (mazlicek hrace) a Foe (souper):
--   nastup           -> souper a pak mazlicek doskoci na pisek a zarve, kamera majitele je predstavi
--   utok             -> kazdy utok ma vlastni predstaveni (client/UtokShow)
--   zasah            -> zasazeny se otrese a bile blikne, nad nim vyleti cislo poskozeni
--   pad v tymu       -> padly si sedne, zmizi v prachu a na jeho misto doskoci dalsi z tymu
--   posledni uder    -> zpomali se cas a kamera jde bliz
--   konec            -> porazeny si sedne, kolem hlavy mu krouzi hvezdicky a zamava; vitez slavi
--   zvuky            -> hraji ve chvili, kdy se to v arene stane (Controllers/Zvuky.hrat)
-- Majitel i host jdou stejnou cestou (atributy), takze oba vidi totez. O nicem se tu nerozhoduje a nic se
-- neposila serveru. Kameru ma jen majitel, dokud ho drzi pruh souboje (client/PruhSouboje): ten dostava
-- pres Zapas.poslouchat zivoty, stavy a cast souboje, takze ukazuje vzdy to, co je prave videt v arene.
-- Vsechno bezi podle hodin souboje (h.cas): zpomaleni i spech meni jejich rychlost na jednom miste.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Pohybnik = require(script.Parent.Parent.PohybMazlicka)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)
local UtokShow = require(script.Parent.Parent.UtokShow)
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
local FONT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
local POMER_STITKU = 0.28 -- vyska pruhu zivotu se jmenem vuci jeho sirce
local SPECH = 2.4 -- hrac uz vybral dalsi utok: zbytek tahu se dohraje rychleji
local SPECH_NASTUPU = 7 -- klepnuti pri nastupu
local POMALU = 0.38 -- rychlost casu pri poslednim uderu

-- Jeden pohyb podoby: od casu `od` trva `trva` sekund, `jak(t)` vraci posun vuci mistu (t 0 az 1)
type Pohyb = { od: number, trva: number, jak: (t: number) -> CFrame }

type Bojovnik = {
	h: UtokShow.Hodiny,
	model: Model,
	zaklad: CFrame, -- kde stoji (nohy), predkem k souperi
	strana: number, -- 1 = mazlicek hrace, -1 = souper
	boss: boolean, -- strazce nebo kral
	nos: number, -- jak daleko pred mistem konci telo
	vyska: number,
	polomer: number, -- pulka sirky
	pohyby: { Pohyb },
	faze: number, -- posun dychani, at se oba nehybou stejne
	skryty: boolean, -- jeste nenastoupil
	porazeny: number?, -- h.cas, kdy si sedl
	otoc: number, -- natoceni ke kamere (vitez), radiany
	otocCil: number,
	kotva: Part, -- nad hlavou: pruh zivotu a cisla
	pruh: Frame,
	zivoty: TextLabel,
	zbyva: number,
	max: number,
	barva: Color3, -- barva zivlu pro cisla jeho zivlovych utoku
	zivly: { Druhy.Element },
	stavy: Frame, -- znacky nad pruhem zivotu (hori, stit, posila)
	stit: Part?, -- bublina kolem bojovnika
	ohen: Part?, -- plaminky, dokud hori
	hvezdy: { Part }, -- krouzi nad omracenym a nad porazenym
	figurka: Pohybnik.Figurka?, -- vyraz a tlapky
	nalada: string,
	naladaOd: number, -- h.cas
	naladaTrva: number,
}

-- Prubeh kola s naucenymi utoky (Systems/Souboje, atribut Jevy)
export type StavBojovnika = { hori: number?, stit: number?, posila: number? }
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
	padl: string, -- "ja" nebo "souper", kdyz padleho vystridal dalsi z tymu
	kdoJa: number, -- kdo z tymu bojuje po tahu
	kdoSouper: number,
}

-- Jeden z tymu, jak ho server zapsal (Souboje.zapisTymu)
type Clen = { druh: string, level: number, max: number, krok: number, faze: number, boss: boolean?, jmeno: string? }

type Souboj = {
	h: UtokShow.Hodiny,
	model: Model,
	ja: Bojovnik,
	souper: Bojovnik,
	tymJa: { Clen },
	tymSouper: { Clen },
	muj: boolean, -- souboj tohoto hrace
	stred: Vector3,
	fronta: { Tah },
	bezi: boolean,
	uvod: boolean, -- prave probiha nastup
	faze: string, -- posledni ohlasena cast
	oslava: boolean,
	zrusen: boolean,
	spojeni: { RBXScriptConnection },
	-- Kamera majitele: "siroky" oba bojovniky, "detail" bojovnika `hvezda` zepredu, "dopad" ho pri poslednim uderu
	zaber: string,
	hvezda: Bojovnik,
	strih: boolean, -- pristi snimek kamera skoci, misto aby prejela
	otres: number,
}

local souboje: { [Model]: Souboj } = {}

-- Kdo ukazuje souboj na obrazovce (client/PruhSouboje). Faze: "uvodSouper", "uvodJa", "volno", "ja",
-- "souper", "vynechal", "padlJa", "padlSouper", "dalsiJa", "dalsiSouper", "vyhra", "prohra".
export type Posluchac = {
	zivoty: (muj: boolean, kolik: number, max: number) -> (),
	stavy: (muj: boolean, stav: StavBojovnika?) -> (),
	faze: (faze: string) -> (),
}
local posluchac: Posluchac? = nil

-- Pohled majitele do areny po dobu souboje
local hrac = Players.LocalPlayer
local sleduji = false
local vyrezOd, vyrezDo = 0.2, 0.72 -- svisla cast obrazovky mezi panely (0 nahore, 1 dole), kam patri bojovnici
local kameraKde: CFrame? = nil
local kameraFov = 60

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

local function hlasit(s: Souboj, faze: string)
	s.faze = faze
	if s.muj and posluchac then
		posluchac.faze(faze)
	end
end

local function mujSouboj(): Souboj?
	for _, s in souboje do
		if s.muj then
			return s
		end
	end
	return nil
end

---------------------------------------------------------------------------------------------------
-- Kamera majitele
---------------------------------------------------------------------------------------------------

-- Postavi kameru tak, aby to, co stoji na `nohy` a je `vyska` vysoke a `sirka` siroke, vyplnilo cast obrazovky
-- mezi panely. smer = vodorovne od bojovniku ke kamere. Dal nez `nejdal` uz je zed areny: zaber se pak rozsiri.
local function kompozice(nohy: Vector3, smer: Vector3, vyska: number, sirka: number, fovZaklad: number, nejdal: number, sklon: number): (CFrame, number)
	local kamera = workspace.CurrentCamera
	local okno = if kamera then kamera.ViewportSize else Vector2.new(1280, 720)
	local pomer = math.max(okno.X / math.max(okno.Y, 1), 0.4)
	local kdeNohy = vyrezDo - 0.03
	local vyskaZaberu = math.max(vyska / math.max(kdeNohy - vyrezOd, 0.15), sirka / (0.92 * pomer))
	local fov = fovZaklad
	local dal = vyskaZaberu / (2 * math.tan(math.rad(fov / 2)))
	if dal > nejdal then
		dal = nejdal
		fov = math.min(80, math.deg(2 * math.atan(vyskaZaberu / (2 * dal))))
	end
	dal = math.max(dal, 4)
	local podStredem = math.atan((kdeNohy - 0.5) * 2 * math.tan(math.rad(fov / 2)))
	local odkud = nohy + smer * dal + Vector3.new(0, math.max(dal * math.tan(sklon + podStredem), 0.5), 0)
	local kam = nohy + Vector3.new(0, odkud.Y - nohy.Y - dal * math.tan(sklon), 0)
	return CFrame.lookAt(odkud, kam), fov
end

-- Podoba Max je dvakrat vyssi nez dospely: od ni kamera poodstoupi, at ma hlavu pod horni listou
-- vpredu = o kolik je jeji hlava blize kamere nez nohy, od kterych se vzdalenost meri
local function dalkaZblizka(b: Bojovnik, bezne: number, vpredu: number): number
	if b.vyska > Arena.VYSKA_MAX then
		return math.min(vpredu + b.vyska, Arena.POHLED_MAX + vpredu * 0.6)
	end
	return math.clamp(b.vyska * 1.65, bezne, Arena.POHLED_NEJDAL)
end

-- Brana areny stoji mezi kamerou a bojovniky, jen kdyz kamera kvuli podobam Max poodstoupi pred ni
local skrytaBrana: { BasePart } = {}
local function schovatBranu(arena: Instance?)
	if arena and #skrytaBrana == 0 then
		for _, d in arena:GetChildren() do
			if d:IsA("BasePart") and (Arena.BRANA[d.Name] or (d.Name == "Ivy" and d.Size.Y > 1.8 and d.Size.X == 1)) then
				d.LocalTransparencyModifier = 1
				table.insert(skrytaBrana, d)
			end
		end
	elseif not arena then
		for _, d in skrytaBrana do
			d.LocalTransparencyModifier = 0
		end
		table.clear(skrytaBrana)
	end
end

local function zaber(s: Souboj): (CFrame, number)
	local arena = s.model.Parent
	local misto = if arena and arena:IsA("Model") then arena:GetPivot() else CFrame.new(s.stred)
	local kBrane = misto.LookVector
	local b = s.hvezda
	if s.zaber == "detail" then
		-- Do tvare: trochu ze strany od brany, at zustane videt arena
		local smer = (b.zaklad.LookVector * 0.8 + kBrane * 0.75).Unit
		return kompozice(b.zaklad.Position, smer, b.vyska + 0.9, b.polomer * 2 + 1.4, 46, dalkaZblizka(b, 8, b.nos), math.rad(7))
	elseif s.zaber == "dopad" then
		local smer = (kBrane + b.zaklad.LookVector * 0.3).Unit
		local nohy = b.zaklad.Position + b.zaklad.LookVector * 1.1
		return kompozice(nohy, smer, b.vyska + 1.2, b.nos * 2 + 3.4, 50, dalkaZblizka(b, 8.5, 0), math.rad(8))
	end
	local nahore, doStran = 0, 0
	for _, kdo in { s.ja, s.souper } do
		nahore = math.max(nahore, kdo.vyska + 0.7)
		doStran = math.max(doStran, math.abs(misto:PointToObjectSpace(kdo.zaklad.Position).X) + kdo.nos + 1)
	end
	local stred = misto.Position
	return kompozice(Vector3.new(stred.X, s.ja.zaklad.Position.Y, stred.Z), kBrane, nahore, doStran * 2, 60, if nahore > Arena.VYSKA_MAX then Arena.POHLED_MAX else Arena.POHLED_NEJDAL, math.rad(12))
end

local function snimekKamery(dt: number)
	if not sleduji then
		return
	end
	local s = mujSouboj()
	local kamera = workspace.CurrentCamera
	if not s or not kamera or not s.model.Parent then
		return
	end
	local kam, fov = zaber(s)
	local ted = kameraKde
	if s.strih or not ted then
		s.strih = false
		ted = kam
		kameraFov = fov
	else
		local k = 1 - math.exp(-dt * (if s.zaber == "dopad" then 9 else 4.5))
		ted = ted:Lerp(kam, k)
		kameraFov += (fov - kameraFov) * k
	end
	kameraKde = ted
	local arena = s.model.Parent
	local dalka = if arena and arena:IsA("Model") then arena:GetPivot():PointToObjectSpace(ted.Position).Z else 0
	schovatBranu(if dalka < -Arena.POHLED_NEJDAL then arena else nil)
	s.otres = math.max(0, s.otres - dt * 2.6)
	local sila = s.otres * s.otres * (if GuiService.ReducedMotionEnabled then 0.15 else 0.5)
	local t = os.clock() * 34
	kamera.CameraType = Enum.CameraType.Scriptable
	kamera.CFrame = ted * CFrame.new(math.noise(t, 0) * sila, math.noise(0, t) * sila, 0) * CFrame.Angles(0, 0, math.noise(t, 7) * sila * 0.06)
	kamera.FieldOfView = kameraFov
end

-- Pruh souboje: pri souboji se kamera diva do areny hrace, po nem se vrati k postave
function Zapas.sledovat(zapnout: boolean)
	if sleduji == zapnout then
		return
	end
	sleduji = zapnout
	kameraKde = nil
	if zapnout then
		schovatCedule()
		return
	end
	vratitCedule()
	schovatBranu(nil)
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

-- Kde na vysku obrazovky je mezi panely misto pro bojovniky (0 nahore, 1 dole)
function Zapas.vyrez(od: number, po: number)
	vyrezOd, vyrezDo = math.clamp(od, 0, 0.45), math.clamp(po, 0.5, 1)
end

function Zapas.poslouchat(kdo: Posluchac)
	posluchac = kdo
end

-- Podoby dorazi driv nez zprava o zacatku souboje: pruh si rekne, kdo prave nastupuje
function Zapas.pripomenout()
	local s = mujSouboj()
	if s and s.uvod and s.faze ~= "" then
		hlasit(s, s.faze)
	end
end

-- Neco se v nem prave odehrava (nastup nebo tah)?
function Zapas.hraje(): boolean
	local s = mujSouboj()
	return s ~= nil and (s.uvod or s.bezi)
end

-- Hrac nechce cekat: nastup nebo tah se dohraje rychleji
function Zapas.pospichat()
	local s = mujSouboj()
	if s and (s.uvod or s.bezi) then
		s.h.pospech = if s.uvod then SPECH_NASTUPU else SPECH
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

local function stredTela(b: Bojovnik): Vector3
	return (b.zaklad * CFrame.new(0, b.vyska * 0.5, 0)).Position
end

local function ukazatStavy(s: Souboj, b: Bojovnik, stav: StavBojovnika?)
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
	local hori = stav ~= nil and (stav.hori or 0) > 0
	local kryje = stav ~= nil and (stav.stit or 0) > 0
	if hori then
		znacka("Plamen")
	end
	if kryje then
		znacka("Stit")
	end
	if stav and stav.posila then
		znacka("Posila")
	end
	if b.stit and not kryje then
		b.stit:Destroy()
		b.stit = nil
	end
	-- Dokud hori, stoupaji z nej plaminky
	if hori and not b.ohen then
		local dil = kotva(stredTela(b))
		dil.Size = Vector3.new(b.polomer * 1.4, b.vyska * 0.6, b.polomer * 1.4)
		local zdroj = Instance.new("ParticleEmitter")
		zdroj.Color = ColorSequence.new(Color3.fromRGB(255, 200, 80), Color3.fromRGB(255, 90, 40))
		zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		zdroj.Lifetime = NumberRange.new(0.4, 0.8)
		zdroj.Speed = NumberRange.new(1.5, 3)
		zdroj.EmissionDirection = Enum.NormalId.Top
		zdroj.SpreadAngle = Vector2.new(14, 14)
		zdroj.LightEmission = 0.8
		zdroj.Rate = 14
		zdroj.Parent = dil
		b.ohen = dil
	elseif not hori and b.ohen then
		b.ohen:Destroy()
		b.ohen = nil
	end
	if s.muj and posluchac then
		posluchac.stavy(b == s.ja, stav)
	end
end

local function ukazatZivoty(s: Souboj, b: Bojovnik, kolik: number, hned: boolean)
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
	b.zbyva = kolik
	if s.muj and posluchac then
		posluchac.zivoty(b == s.ja, math.max(0, kolik), b.max)
	end
end

-- Zmeri podobu v jejim vlastnim smeru: kam az dosahne dopredu, jak je vysoka a siroka
local function novyBojovnik(h: UtokShow.Hodiny, model: Model, jmeno: string, max: number, druhId: string, boss: boolean, strana: number): Bojovnik
	local zaklad = model:GetPivot()
	local nos, vyska, polomer = 0.5, 1, 0.5
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") then
			local p = zaklad:PointToObjectSpace(d.Position)
			-- Podoba je vuci svetu otocena o ctvrt kruhu: jeji delka je ve svete sirka nebo delka dilu
			local rozmer = zaklad:VectorToObjectSpace(d.CFrame:VectorToWorldSpace(d.Size))
			nos = math.max(nos, -p.Z + math.abs(rozmer.Z) / 2)
			vyska = math.max(vyska, p.Y + d.Size.Y / 2)
			polomer = math.max(polomer, math.abs(p.X) + math.abs(rozmer.X) / 2)
		end
	end
	local druh = Druhy.najit(druhId)
	local zivly: { Druhy.Element } = if druh then druh.elementy else {}
	local barva = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else BILA
	-- Pruh zivotu je velky podle bojovnika: nad mladetem maly, nad bossem siroky
	local sirka = math.clamp(1.3 + vyska * 0.85, 2.4, 5.2)
	local nadHlavou = vyska + 0.4 + sirka * POMER_STITKU / 2
	local dil, pruh, zivoty = stitekZivotu((zaklad * CFrame.new(0, nadHlavou, 0)).Position, jmeno, boss, sirka)
	return {
		h = h,
		model = model,
		zaklad = zaklad,
		strana = strana,
		boss = boss,
		nos = nos,
		vyska = vyska,
		polomer = polomer,
		pohyby = {},
		faze = strana * 1.15,
		skryty = false,
		porazeny = nil,
		otoc = 0,
		otocCil = 0,
		kotva = dil,
		pruh = pruh,
		zivoty = zivoty,
		zbyva = max,
		max = max,
		barva = (barva or BILA):Lerp(BILA, 0.35),
		zivly = zivly,
		stavy = stitekStavu(dil, sirka),
		stit = nil,
		ohen = nil,
		hvezdy = {},
		figurka = Pohybnik.figurka(model),
		nalada = "klid",
		naladaOd = 0,
		naladaTrva = 0,
	}
end

-- Vyraz na chvili: "rev" pri utoku, "bolest" pri zasahu, "radost" po vyhre
local function tvarit(b: Bojovnik, nalada: string, trva: number)
	b.nalada, b.naladaOd, b.naladaTrva = nalada, b.h.cas, trva
end

local function pohyb(b: Bojovnik, zaJak: number, trva: number, jak: (t: number) -> CFrame)
	table.insert(b.pohyby, { od = b.h.cas + zaJak, trva = trva, jak = jak })
end

local function zatrast(s: Souboj, sila: number)
	s.otres = math.min(1.6, math.max(s.otres, sila))
end

local function otrest(b: Bojovnik, sila: number)
	tvarit(b, "bolest", 0.45 + 0.15 * sila)
	pohyb(b, 0, 0.42, function(t: number): CFrame
		local u = 1 - t
		return CFrame.new(0.2 * sila * math.sin(t * 34) * u, 0.35 * sila * math.sin(t * math.pi) * u, 0.7 * sila * math.sin(math.min(1, t * 2.2) * math.pi / 2) * u) * CFrame.Angles(0.26 * sila * u, 0, 0.1 * sila * math.sin(t * 20) * u)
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

-- Hvezdicky krouzici nad hlavou (omraceny a porazeny)
local function odtocit(b: Bojovnik)
	for _, dil in b.hvezdy do
		dil:Destroy()
	end
	table.clear(b.hvezdy)
end

local function zatocit(b: Bojovnik, pocet: number)
	odtocit(b)
	for i = 1, pocet do
		-- Hvezda ze dvou zkrizenych kostek: druha lezi v prvni
		local s = math.clamp(b.vyska * 0.13, 0.24, 0.5)
		for k = 0, 1 do
			local dil = kotva(stredTela(b))
			dil.Name = "DizzyStar"
			dil.Transparency = 0
			dil.CastShadow = false
			dil.Material = Enum.Material.Neon
			dil.Color = if i % 2 == 0 then BILA else ZLATA
			dil.Size = Vector3.new(s, s, s * 0.5)
			dil:SetAttribute("Uhel", i / pocet * math.pi * 2)
			dil:SetAttribute("Sklon", k * math.pi / 4)
			table.insert(b.hvezdy, dil)
		end
	end
end

-- Zasah: otres, bliknuti, cislo a pruh zivotu
local function zasah(s: Souboj, utocnik: Bojovnik, cil: Bojovnik, kolik: number, nasobek: number, zivel: boolean, zbyva: number, nahlas: boolean, prvni: boolean, posledni: boolean, barvaUtoku: Color3?)
	if nahlas then
		Zvuky.hrat(if nasobek > 1 or posledni then "uderSilny" elseif nasobek < 1 then "uderSlaby" else "uder")
	end
	otrest(cil, if posledni then 1.8 elseif nasobek > 1 then 1.5 elseif nasobek < 1 then 0.6 else 1)
	-- Silny uder na okamzik zastavi cas
	if posledni or nasobek > 1 then
		s.h.stop = os.clock() + (if posledni then 0.12 else 0.06)
	end
	local barva = if nasobek < 1 then SEDA elseif barvaUtoku then barvaUtoku elseif zivel then utocnik.barva else BILA
	local sirka = if nasobek > 1 or posledni then 5.4 elseif nasobek < 1 then 2.6 else 3.6
	local nad = (cil.zaklad * CFrame.new(0, cil.vyska * 0.75, 0)).Position
	poskozeni(nad, if nasobek > 1 or posledni then `-{kolik}!` else `-{kolik}`, barva, sirka)
	if prvni and nasobek ~= 1 then
		poskozeni(nad + Vector3.new(0, 1.1, 0), if nasobek > 1 then Texty.BOJ_SUPER else Texty.BOJ_SLABE, if nasobek > 1 then ZLATA else SEDA, 4.6, 0.16)
	end
	ukazatZivoty(s, cil, zbyva, false)
end

---------------------------------------------------------------------------------------------------
-- Nastup a konec
---------------------------------------------------------------------------------------------------

-- Doskoci pres zed areny na sve misto a zarve
local function nastoupit(s: Souboj, b: Bojovnik, nahlas: boolean, dozneni: number?): boolean
	local h = s.h
	b.skryty = false
	tvarit(b, "leti", 0.42)
	pohyb(b, 0, 0.42, function(t: number): CFrame
		return CFrame.new(0, 2.6 * (1 - t) + 2.4 * math.sin(t * math.pi), 6.5 * (1 - t)) * CFrame.Angles(0.3 * (1 - t) - 0.2 * math.sin(t * math.pi), 0, 0)
	end)
	if not UtokShow.cekat(h, 0.42) then return false end
	local zem = b.zaklad.Position
	local vaha = math.clamp(b.vyska / 3, 0.5, 1.6)
	zatrast(s, 0.5 * vaha)
	UtokShow.strepy(h, zem + Vector3.new(0, 0.3, 0), zem.Y, { Color3.fromRGB(214, 190, 140), Color3.fromRGB(194, 166, 116) }, 8, 0.3 * vaha, 4)
	UtokEfekt.vlna(zem, Color3.fromRGB(236, 218, 176), 2 + vaha)
	pohyb(b, 0, 0.2, function(t: number): CFrame
		return CFrame.Angles(-0.14 * math.sin(t * math.pi), 0, 0)
	end)
	if nahlas then
		Zvuky.hrat("dosed")
	end
	if not UtokShow.cekat(h, 0.22) then return false end
	tvarit(b, "rev", 0.8)
	if nahlas and b.strana < 0 and b.boss then
		Zvuky.hrat("boss")
	end
	pohyb(b, 0.1, 0.6, function(t: number): CFrame
		return CFrame.new(math.sin(t * 60) * 0.04, 0, -0.35 * math.sin(t * math.pi))
	end)
	for i = 0, 1 do
		if not UtokShow.cekat(h, 0.16) then return false end
		zatrast(s, 0.45 * vaha)
		UtokEfekt.vlna(zem + Vector3.new(0, 0.1 + i * 0.1, 0), b.barva, (2.6 + i * 1.2) * vaha)
	end
	return UtokShow.cekat(h, dozneni or 0.5)
end

local function nastup(s: Souboj)
	s.uvod = true
	s.ja.skryty, s.souper.skryty = true, true
	local nahlas = s.muj
	s.zaber, s.hvezda, s.strih = "detail", s.souper, true
	hlasit(s, "uvodSouper")
	if not UtokShow.cekat(s.h, 0.25) or not nastoupit(s, s.souper, nahlas) then return end
	if s.souper.boss and not UtokShow.cekat(s.h, 0.45) then return end
	s.hvezda, s.strih = s.ja, true
	hlasit(s, "uvodJa")
	if not UtokShow.cekat(s.h, 0.12) or not nastoupit(s, s.ja, nahlas) then return end
	s.zaber = "siroky"
	if not UtokShow.cekat(s.h, 0.3) then return end
	s.h.pospech = 1
	s.uvod = false
	if not s.bezi then
		hlasit(s, "volno")
	end
end

-- Porazeny si jen sedne, nad hlavou mu krouzi hvezdicky a mava (pozu kresli snimek)
local function posadit(b: Bojovnik)
	b.porazeny = b.h.cas
	b.otocCil = -b.strana * math.rad(38) -- napul ke kamere, at je videt, jak mava
	zatocit(b, 4)
	for _, stitek in b.kotva:GetChildren() do
		if stitek:IsA("BillboardGui") and stitek.Name == "Health" then
			stitek.Enabled = false
		end
	end
end

-- Vitez se otoci ke kamere, raduje se a poskakuje, dokud hrac souboj nezavre
local function slavit(s: Souboj, b: Bojovnik)
	s.oslava = true
	b.otocCil = -b.strana * math.rad(62)
	tvarit(b, "radost", math.huge)
	task.spawn(function()
		while s.oslava and not s.zrusen do
			poskocit(b, 0, 0.9)
			poskocit(b, 0.45, 0.55)
			if not UtokShow.cekat(s.h, 1.6) then
				return
			end
		end
	end)
end

-- Postavi podobu jednoho z tymu. i = 1 mazlicek hrace, 2 souper. nil = model se nepovedl.
local function postavitClena(h: UtokShow.Hodiny, model: Model, clen: Clen?, i: number, muj: boolean): Bojovnik?
	if not clen then
		return nil
	end
	local podoba = Arena.postavitBojovnika(model, i, { druh = clen.druh, krok = clen.krok, faze = clen.faze, boss = clen.boss })
	if not podoba then
		return nil
	end
	local druh = Druhy.najit(clen.druh)
	local jmeno = clen.jmeno or Texty.level(if druh then druh.jmeno else "?", clen.level)
	local b = novyBojovnik(h, podoba, jmeno, clen.max, clen.druh, clen.boss == true, if i == 1 then 1 else -1)
	-- Majitel ma zivoty a stavy velke v pruhu souboje, nad hlavami by mu jen prekazely
	if muj then
		for _, stitek in b.kotva:GetChildren() do
			if stitek:IsA("BillboardGui") then
				stitek.Enabled = false
			end
		end
	end
	return b
end

-- Bojovnik zmizi v oblacku prachu i se vsim, co na nem visi
local function odklidit(b: Bojovnik)
	if not b.skryty then
		vypustit((b.zaklad * CFrame.new(0, b.vyska * 0.4, 0)).Position, {
			barva = Color3.fromRGB(226, 214, 186), pocet = 10, velikost = 1,
			rychlost = NumberRange.new(2, 5), zivot = NumberRange.new(0.3, 0.6), rozptyl = 180, tiha = -2,
		})
	end
	odtocit(b)
	b.kotva:Destroy()
	if b.stit then
		b.stit:Destroy()
		b.stit = nil
	end
	if b.ohen then
		b.ohen:Destroy()
		b.ohen = nil
	end
	b.model:Destroy()
end

-- Padly si sedne a zmizi, vitez se zaraduje a na volne misto doskoci dalsi z tymu.
-- Vraci false, kdyz souboj mezitim zmizel.
local function vystridat(s: Souboj, muj: boolean, kdo: number, nahlas: boolean): boolean
	local stary, vitez = if muj then s.ja else s.souper, if muj then s.souper else s.ja
	ukazatStavy(s, stary, nil)
	s.h.tempo = 1
	s.zaber, s.hvezda = "dopad", stary
	posadit(stary)
	tvarit(vitez, "radost", 0.9)
	poskocit(vitez, 0.1, 0.6)
	hlasit(s, if muj then "padlJa" else "padlSouper")
	if not UtokShow.cekat(s.h, 0.5) then return false end
	local novy = postavitClena(s.h, s.model, (if muj then s.tymJa else s.tymSouper)[kdo], if muj then 1 else 2, s.muj)
	if not novy then
		return true -- podoba se nepostavila: souboj jde dal, zivoty dozene pruh
	end
	novy.skryty = true
	odklidit(stary)
	if muj then
		s.ja = novy
	else
		s.souper = novy
	end
	s.zaber, s.hvezda, s.strih = "detail", novy, true
	hlasit(s, if muj then "dalsiJa" else "dalsiSouper")
	ukazatZivoty(s, novy, novy.max, true)
	if not UtokShow.cekat(s.h, 0.12) or not nastoupit(s, novy, nahlas, if novy.boss then nil else 0.15) then return false end
	s.zaber = "siroky"
	return UtokShow.cekat(s.h, 0.2)
end

local function dohrano(s: Souboj, konec: string, nahlas: boolean)
	local vyhra = konec == "vyhra"
	local vitez, porazeny = if vyhra then s.ja else s.souper, if vyhra then s.souper else s.ja
	ukazatStavy(s, s.ja, nil)
	ukazatStavy(s, s.souper, nil)
	s.h.tempo, s.h.pospech = 1, 1
	-- Nejdriv je videt, jak si porazeny sedne
	s.zaber, s.hvezda = "dopad", porazeny
	posadit(porazeny)
	if not UtokShow.cekat(s.h, 1.1) then return end
	slavit(s, vitez)
	s.zaber, s.hvezda = "detail", s.ja -- po vyhre slavici mazlicek, po prohre mazlicek, ktery mava
	if vyhra then
		local nad = vitez.zaklad.Position + Vector3.new(0, vitez.vyska + 0.6, 0)
		for _, barva in KONFETY do
			vypustit(nad, {
				barva = barva, pocet = 14, velikost = 0.42,
				rychlost = NumberRange.new(14, 26), zivot = NumberRange.new(1.2, 2.2), rozptyl = 42, tiha = 26,
			})
		end
		UtokShow.mince(s.h, stredTela(vitez), vitez.zaklad.Position.Y, 14)
	end
	if nahlas then
		Zvuky.hrat(konec)
	end
	hlasit(s, konec)
	if UtokShow.cekat(s.h, 3.2) then
		s.zaber = "siroky"
	end
end

---------------------------------------------------------------------------------------------------
-- Tahy
---------------------------------------------------------------------------------------------------

-- Zvuky souboje slysi majitel a kdo stoji s kamerou do 70 studu od areny
local function slysim(s: Souboj): boolean
	if s.muj then
		return true
	end
	local kamera = workspace.CurrentCamera
	return kamera ~= nil and (kamera.CFrame.Position - s.stred).Magnitude <= 70
end

local function strana(b: Bojovnik): UtokShow.Strana
	return { zem = b.zaklad.Position, stred = stredTela(b), vyska = b.vyska, polomer = b.polomer }
end

-- Jeden utok: jmeno, predstaveni, zasahy jeden po druhem a co se stalo utocnikovi samemu.
-- posledni = tenhle utok souboj rozhodne, jeho posledni zasah je zpomaleny a zblizka.
local function zahratUtok(s: Souboj, kdo: Bojovnik, cil: Bojovnik, v: Utoky.Vysledek, nahlas: boolean, posledni: boolean, konec: boolean): boolean
	local h = s.h
	local u = Utoky.najit(v.id)
	local zivel = if u then u.zivel or (if u.vsechny then kdo.zivly[1] else nil) elseif v.id == "element" then Boj.zivelUtoku(kdo.zivly, cil.zivly) else nil
	local barvaZivlu = if zivel then Druhy.BARVY_ELEMENTU[zivel]:Lerp(BILA, 0.2) else nil
	local barva: Color3? = barvaZivlu or (if u then UtokEfekt.OBECNA else nil)
	local mezera = (kdo.zaklad.Position - cil.zaklad.Position).Magnitude
	local k: UtokShow.Kontext = {
		h = h,
		od = strana(kdo),
		kam = strana(cil),
		barva = barva or BILA,
		zivel = zivel,
		skok = math.max(0.8, mezera - kdo.nos - cil.nos + 0.25),
		pohyb = function(trva: number, jak: (t: number) -> CFrame)
			pohyb(kdo, 0, trva, jak)
		end,
		nalada = function(druh: string, trva: number)
			tvarit(kdo, druh, trva)
		end,
		otres = function(sila: number)
			zatrast(s, sila)
		end,
	}
	tvarit(kdo, "rev", 0.8)
	local jmeno = if u then u.jmeno elseif v.id == "element" then Texty.UTOK_ELEMENT else nil
	if jmeno then
		-- Jmeno utoku na jednom radku mezi bojovniky; nad utocnikem prekryvalo jmenovku a zivoty
		poskozeni((kdo.zaklad.Position + cil.zaklad.Position) / 2 + Vector3.new(0, 0.5, 0), jmeno, barva or BILA, 3.6, 0.2)
		if not UtokShow.cekat(h, 0.2) then return false end
	end
	local pocet = #v.zasahy
	if pocet > 0 then
		local zbyde = 0
		for _, dal in v.zasahy do
			zbyde += dal
		end
		for i, dal in v.zasahy do
			zbyde -= dal
			local smrt = posledni and i == pocet
			if smrt and konec then
				h.pospech = 1
				h.tempo = POMALU
				s.zaber, s.hvezda = "dopad", cil
			end
			if not UtokShow.naraz(v.id, k, i, pocet) then return false end
			UtokShow.dopad(v.id, k, if smrt then math.max(v.nasobek, 1.5) else v.nasobek)
			zasah(s, kdo, cil, dal, v.nasobek, v.id == "element", math.min(cil.max, v.zbyva + zbyde), nahlas, i == 1, smrt, barva)
		end
		if v.kryto and cil.stit then
			UtokEfekt.prasknout(cil.stit)
			cil.stit = nil
		end
		if posledni then
			local pokracuje = UtokShow.cekat(h, if konec then 0.34 else 0.2)
			h.tempo = 1
			return pokracuje
		end
	elseif not v.stit then
		if not UtokShow.podpora(v.id, k) then return false end
	end
	if v.omracil then
		if not UtokShow.cekat(h, 0.2) then return false end
		poskozeni((cil.zaklad * CFrame.new(0, cil.vyska + 0.6, 0)).Position, Texty.UTOK_OMRACEN, ZLATA, 4.4)
		zatocit(cil, 3)
	end
	local sirka = math.max(kdo.vyska, kdo.nos * 2)
	if v.vyleceno > 0 then
		if #v.zasahy > 0 and not UtokShow.cekat(h, 0.45) then return false end
		tvarit(kdo, "radost", 0.7)
		UtokEfekt.leceni(stredTela(kdo), sirka * 0.55)
		poskozeni((kdo.zaklad * CFrame.new(0, kdo.vyska, 0)).Position, `+{v.vyleceno}`, ZELENA, 3.8)
		ukazatZivoty(s, kdo, v.moje, false)
		if nahlas then
			Zvuky.hrat("krmeni")
		end
	end
	if v.stit then
		if not UtokShow.cekat(h, 0.3) then return false end
		if v.id == "stone_guard" then
			UtokShow.zdi(h, k.od)
			if not UtokShow.cekat(h, 0.35) then return false end
		end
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
		tvarit(kdo, "rev", 0.7)
		poskocit(kdo, 0, 0.6)
		zatrast(s, 0.4)
		if nahlas then
			Zvuky.hrat("level")
		end
	end
	return true
end

-- Tah bez zapisu Jevy (dojo je vypnute): stejny prubeh jen ze dvou zakladnich utoku
local function zeZapisu(tah: Tah): Jevy
	local function vysledek(id: string, dal: number, nasobek: number, zbyva: number, moje: number): Utoky.Vysledek
		return {
			id = if id == "" then "zakladni" else id, zasahy = { dal }, nasobek = nasobek, vyleceno = 0, stit = false, posila = false,
			zapalil = false, omracil = false, kryto = false, zbyva = zbyva, moje = moje,
		}
	end
	return {
		ja = vysledek(tah.mujTyp, tah.dal, tah.mujNasobek, tah.zivotySouper, tah.zivotyJa),
		souper = if tah.dostal > 0 then vysledek(tah.jehoTyp, tah.dostal, tah.jehoNasobek, tah.zivotyJa, tah.zivotySouper) else nil,
	}
end

-- Horeni na konci kola. Vraci false, kdyz souboj mezitim zmizel.
local function horet(s: Souboj, b: Bojovnik, kolik: number?, zbyva: number, nahlas: boolean, konec: boolean): boolean
	if not kolik or kolik <= 0 then
		return true
	end
	if not UtokShow.cekat(s.h, 0.35) then return false end
	local dohorel = zbyva <= 0
	if dohorel and konec then
		s.h.pospech, s.h.tempo = 1, POMALU
		s.zaber, s.hvezda = "dopad", b
		if not UtokShow.cekat(s.h, 0.15) then return false end
	end
	poskozeni((b.zaklad * CFrame.new(0, b.vyska * 0.75, 0)).Position, `-{kolik}`, UtokEfekt.POSILA, 3)
	UtokEfekt.jiskry(stredTela(b), UtokEfekt.POSILA, 14, 0.6, 7, -12)
	otrest(b, if dohorel then 1.4 else 0.5)
	ukazatZivoty(s, b, zbyva, false)
	if nahlas then
		Zvuky.hrat("uderSlaby")
	end
	local pokracuje = not dohorel or UtokShow.cekat(s.h, 0.3)
	s.h.tempo = 1
	return pokracuje
end

local function prehrat(s: Souboj, tah: Tah)
	local ja, souper = s.ja, s.souper
	local nahlas = slysim(s)
	local jevy = tah.jevy or zeZapisu(tah)
	-- Zpomaleny a zblizka je jen uplne posledni zasah souboje, pri stridani tymu by zdrzoval
	local konec = tah.konec ~= ""
	-- Padl nekdo primo utokem?
	local padl = (tah.konec == "vyhra" or tah.padl == "souper") and (jevy.ja.zbyva or 0) <= 0
	local padnu = tah.konec == "prohra" or tah.padl == "ja"
	hlasit(s, "ja")
	if not zahratUtok(s, ja, souper, jevy.ja, nahlas, padl, konec) then return end
	if not padl then
		if not UtokShow.cekat(s.h, 0.3) then return end
		local jeho = jevy.souper
		if jeho then
			hlasit(s, "souper")
			if not zahratUtok(s, souper, ja, jeho, nahlas, padnu and (jeho.zbyva or 0) <= 0, konec) then return end
			if not UtokShow.cekat(s.h, 0.2) then return end
		elseif jevy.vynechal then
			hlasit(s, "vynechal")
			poskozeni((souper.zaklad * CFrame.new(0, souper.vyska * 0.8, 0)).Position, Texty.UTOK_VYNECHAL, SEDA, 4)
			tvarit(souper, "bolest", 0.8)
			pohyb(souper, 0, 0.9, function(t: number): CFrame
				return CFrame.Angles(0, 0, 0.2 * math.sin(t * math.pi * 4) * (1 - t))
			end)
			if not UtokShow.cekat(s.h, 0.8) then return end
			odtocit(souper)
		end
		if not horet(s, souper, jevy.horiSouper, tah.zivotySouper, nahlas, konec) or not horet(s, ja, jevy.horiJa, tah.zivotyJa, nahlas, konec) then return end
	end
	-- Smrtici utok nedohraje leceni utocnika (Petal Drain), a ten bojuje dal: pruh viteze se srovna podle serveru
	if tah.konec ~= "" or tah.padl ~= "" then
		ukazatZivoty(s, if padnu then souper else ja, if padnu then tah.zivotySouper else tah.zivotyJa, false)
	end
	if tah.konec ~= "" then
		dohrano(s, tah.konec, nahlas)
		return
	end
	if tah.padl ~= "" then
		local muj = tah.padl == "ja"
		if not vystridat(s, muj, if muj then tah.kdoJa else tah.kdoSouper, nahlas) then return end
	end
	ukazatStavy(s, s.ja, jevy.stavJa)
	ukazatStavy(s, s.souper, jevy.stavSouper)
	UtokShow.cekat(s.h, 0.1)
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
		padl = retezec(model:GetAttribute("Padl")),
		kdoJa = cislo(model:GetAttribute("KdoJa"), 1),
		kdoSouper = cislo(model:GetAttribute("KdoSouper"), 1),
	}
end

local function precistTym(model: Model, atribut: string): { Clen }
	local ok, tym = pcall(function(): any
		return HttpService:JSONDecode(retezec(model:GetAttribute(atribut)))
	end)
	return if ok and typeof(tym) == "table" then tym else {}
end

local function zrusit(model: Model)
	local s = souboje[model]
	if not s then
		return
	end
	souboje[model] = nil
	s.zrusen = true
	s.oslava = false
	s.h.konec = true
	for _, spoj in s.spojeni do
		spoj:Disconnect()
	end
	odklidit(s.ja)
	odklidit(s.souper)
end

local function pridat(model: Instance)
	if not model:IsA("Model") or souboje[model] or not model:IsDescendantOf(workspace) then
		return
	end
	local h: UtokShow.Hodiny = { cas = 0, tempo = 1, pospech = 1, stop = 0, konec = false }
	local muj = model:GetAttribute("Majitel") == hrac.UserId
	local tymJa, tymSouper = precistTym(model, "TymJa"), precistTym(model, "TymSouper")
	local ja = postavitClena(h, model, tymJa[cislo(model:GetAttribute("KdoJa"), 1)], 1, muj)
	local souper = postavitClena(h, model, tymSouper[cislo(model:GetAttribute("KdoSouper"), 1)], 2, muj)
	if not ja or not souper then
		-- Podoby nejsou: pruh souboje se ridi primo zpravami (PruhSouboje.dohnat)
		if ja then
			odklidit(ja)
		end
		if souper then
			odklidit(souper)
		end
		return
	end
	local s: Souboj = {
		h = h,
		model = model,
		ja = ja,
		souper = souper,
		tymJa = tymJa,
		tymSouper = tymSouper,
		muj = muj,
		stred = model:GetPivot().Position,
		fronta = {},
		bezi = false,
		uvod = false,
		faze = "",
		oslava = false,
		zrusen = false,
		spojeni = {},
		zaber = "siroky",
		hvezda = souper,
		strih = true,
		otres = 0,
	}
	souboje[model] = s
	-- Kdo prisel po vystridani, vidi uz dalsiho z tymu: ten ma jeste vsechny zivoty
	local padl = retezec(model:GetAttribute("Padl"))
	ukazatZivoty(s, ja, if padl == "ja" then ja.max else cislo(model:GetAttribute("ZivotyJa"), ja.max), true)
	ukazatZivoty(s, souper, if padl == "souper" then souper.max else cislo(model:GetAttribute("ZivotySouper"), souper.max), true)
	table.insert(s.spojeni, model:GetAttributeChangedSignal("Tah"):Connect(function()
		if cislo(model:GetAttribute("Tah"), 0) <= 0 then
			return
		end
		table.insert(s.fronta, precistTah(model))
		if #s.fronta > 1 then
			h.pospech = SPECH -- host nebo pomaly pocitac dohani
		end
		if s.bezi then
			return
		end
		s.bezi = true
		task.spawn(function()
			while s.uvod and not s.zrusen do
				h.pospech = SPECH_NASTUPU
				task.wait()
			end
			local konec = false
			while not s.zrusen and not konec and #s.fronta > 0 do
				local tah = table.remove(s.fronta, 1) :: Tah
				konec = tah.konec ~= ""
				prehrat(s, tah)
			end
			s.bezi = false
			h.pospech = 1
			if not konec and not s.zrusen then
				hlasit(s, "volno")
			end
		end)
	end))
	local konec = retezec(model:GetAttribute("Konec"))
	if konec ~= "" then
		-- Kdo prisel az po konci (nebo se arena presunula po dobojovani), vidi rovnou viteze a sediciho porazeneho
		posadit(if konec == "vyhra" then souper else ja)
		slavit(s, if konec == "vyhra" then ja else souper)
	elseif cislo(model:GetAttribute("Tah"), 0) == 0 and model:GetAttribute("Zacatek") == true then
		-- Nastup jen na zacatku souboje, ne kdyz se podoby stavi znovu po presunu areny
		nastup(s)
	end
end

-- Porazeny: dosedne na zadek, chvili ma zavrene oci a pak vzdycky na okamzik zamava
local function pozaPorazeneho(t: number): Pohybnik.Poza
	local sed = math.clamp(t / 0.35, 0, 1)
	local mava = t > 1.1 and (t - 1.1) % 3.4 < 1.7
	return {
		sed = sed,
		hlava = Vector3.new(-7 + 3 * math.sin(t * 2), 8 * math.sin(t * 1.3), 13 * math.sin(t * 2.1)),
		oci = if t < 1.1 then "mrk" elseif mava then "stesti" elseif t % 3.1 > 2.92 then "mrk" else nil,
		pusa = if mava then 0.45 else 0.2,
		tlapkaP = if mava then 0.8 + 0.3 * math.sin(t * 13) else 0,
		kridla = if mava then 8 else -12,
		ocas = 9 * math.sin(t * 2.4),
	}
end

-- Jednou za snimek: hodiny souboje, podoby dychaji a prehravaji sve pohyby
local function snimek(dt: number)
	if next(souboje) == nil then
		return
	end
	local kamera = workspace.CurrentCamera
	for _, s in souboje do
		local h = s.h
		h.cas += math.min(dt, 0.1) * (if os.clock() < h.stop then 0.05 else h.tempo * h.pospech)
		if kamera and (kamera.CFrame.Position - s.stred).Magnitude > DOSAH then
			continue
		end
		local ted = h.cas
		for _, b in { s.ja, s.souper } do
			if b.skryty then
				b.model:PivotTo(b.zaklad * CFrame.new(0, -300, 0))
				continue
			end
			-- Dychani: lehke pohupovani, pri kterem nohy zustavaji na pisku
			b.otoc += (b.otocCil - b.otoc) * (1 - math.exp(-dt * 7))
			local cf = b.zaklad * CFrame.Angles(0, b.otoc, 0)
			local sedi = b.porazeny
			if not sedi then
				cf *= CFrame.new(0, 0.05 + 0.05 * math.sin(ted * 3.2 + b.faze), 0) * CFrame.Angles(0.03 * math.sin(ted * 3.2 + b.faze), 0, 0)
			end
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
				local p = if sedi then pozaPorazeneho(ted - sedi)
					elseif t < b.naladaTrva then Pohybnik.nalada(b.nalada, t)
					else Pohybnik.nalada("klid", ted + b.faze)
				-- Hlavu pootoci ke kamere, at je mu videt do tvare
				if kamera then
					local bok = math.clamp(cf:PointToObjectSpace(kamera.CFrame.Position).X / 6, -1, 1)
					p.hlava = (p.hlava or Vector3.zero) + Vector3.new(0, -26 * bok, 0)
				end
				Pohybnik.poza(figurka, cf, p)
			else
				b.model:PivotTo(cf)
			end
			-- Hvezdicky krouzi nad hlavou
			local r = b.polomer * 0.6 + 0.35
			for _, dil in b.hvezdy do
				local uhel = cislo(dil:GetAttribute("Uhel"), 0) + ted * 3.4
				local kde = cf * Vector3.new(0, b.vyska * (if sedi then 0.96 else 1.02) + 0.25 + 0.12 * math.sin(uhel * 2), 0)
				dil.CFrame = CFrame.new(kde + Vector3.new(math.cos(uhel) * r, 0, math.sin(uhel) * r)) * CFrame.Angles(0, 0, ted * 2 + cislo(dil:GetAttribute("Sklon"), 0))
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
	RunService.RenderStepped:Connect(snimekKamery)
end

return Zapas
