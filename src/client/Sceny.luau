--!strict
-- Spolecne kousky kratkych scen na klientovi (lihnuti u veze, krmeni a dorustani ve vybehu, prulet
-- nad novym ostrovem): prubehy pohybu, castice na kotve, ktera sama zmizi, vraceni kamery k postave
-- a pruhledne tlacitko pres celou obrazovku, kterym hrac scenu preskoci. Druha pulka souboru je Film:
-- spolecny ramec scen s kamerou. Nic neposila serveru.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Texty = require(game:GetService("ReplicatedStorage").Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Styl = require(script.Parent.Styl)

local Sceny = {}

local hrac = Players.LocalPlayer
local STUDIO = RunService:IsStudio()

Sceny.BILA = Color3.fromRGB(255, 255, 255)
Sceny.ZLATA = Color3.fromRGB(255, 214, 92)
Sceny.TMAVA = Color3.fromRGB(21, 36, 61)
Sceny.FONT = Styl.PISMO

-- Rychle na zacatku, pomalu ke konci
function Sceny.ven(u: number): number
	local v = 1 - math.clamp(u, 0, 1)
	return 1 - v * v * v
end

-- Pomalu, rychle, pomalu (jizda kamery)
function Sceny.hladce(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Jeste jemnejsi rozjezd a dojezd nez `hladce`: ani zrychleni nikde neskoci (dlouhe navraty kamery)
function Sceny.jemne(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * u * (u * (u * 6 - 15) + 10)
end

-- Prestreli cil a vrati se
function Sceny.pruzne(u: number): number
	u = math.clamp(u, 0, 1)
	local c = 1.70158
	return 1 + (c + 1) * (u - 1) ^ 3 + c * (u - 1) ^ 2
end

-- Jen ve Studiu: workspace:SetAttribute(atribut, 0.1) scenu zpomali (0 ji zastavi), at jdou jednotlive
-- faze prohlednout a vyfotit. Ve hre plyne cas vzdy normalne.
function Sceny.rychlost(atribut: string): number
	local rychlost = if STUDIO then workspace:GetAttribute(atribut) else nil
	return if typeof(rychlost) == "number" then math.clamp(rychlost, 0, 4) else 1
end

-- Neviditelny dil na miste. Se zivotem sam zmizi.
function Sceny.kotva(rodic: Instance, jmeno: string, misto: Vector3, zivot: number?): Part
	local dil = Instance.new("Part")
	dil.Name = jmeno
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.Transparency = 1
	dil.Size = Vector3.one
	dil.Position = misto
	dil.Parent = rodic
	if zivot then
		Debris:AddItem(dil, zivot)
	end
	return dil
end

export type Castice = {
	barva: Color3,
	barva2: Color3?,
	pocet: number,
	velikost: number,
	rychlost: NumberRange,
	zivot: NumberRange,
	rozptyl: number, -- stupne od smeru nahoru, 180 = do vsech stran
	tiha: number,
	brzda: number?,
	kolem: boolean?, -- prstenec: castice leti vodorovne do vsech stran
}

-- Jednorazovy vybuch castic. Castice ziji dele nez scena (dopad na konci, preskoceni), proto ma
-- kotva vlastni zivot a lezi primo ve workspace pod jmenem `jmeno`.
function Sceny.castice(jmeno: string, misto: Vector3, c: Castice)
	local dil = Sceny.kotva(workspace, jmeno, misto, c.zivot.Max + 0.5)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Color = ColorSequence.new(c.barva, c.barva2 or Sceny.BILA)
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, c.velikost), NumberSequenceKeypoint.new(1, 0) })
	zdroj.Lifetime = c.zivot
	zdroj.Speed = c.rychlost
	zdroj.EmissionDirection = Enum.NormalId.Top
	if c.kolem then
		-- Dil lezi na boku: vejir castic kolem jeho osy X je pak vodorovny kruh
		dil.CFrame = CFrame.new(misto) * CFrame.Angles(0, 0, math.pi / 2)
		zdroj.SpreadAngle = Vector2.new(180, 0)
	else
		zdroj.SpreadAngle = Vector2.new(c.rozptyl, c.rozptyl)
	end
	zdroj.Acceleration = Vector3.new(0, -c.tiha, 0)
	zdroj.Drag = c.brzda or 0
	zdroj.RotSpeed = NumberRange.new(-220, 220)
	zdroj.Rotation = NumberRange.new(0, 360)
	zdroj.LightEmission = 0.6
	zdroj.Rate = 0
	zdroj.Parent = dil
	zdroj:Emit(c.pocet)
end

-- Spici mazlicek: "z" vyleti sikmo nahoru, roste a zmizi
function Sceny.zzz(misto: Vector3, velikost: number)
	local dil = Sceny.kotva(workspace, "SleepText", misto, 1.9)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(velikost * 0.5, velikost * 0.5)
	tabule.MaxDistance = 60
	tabule.Parent = dil
	local napis = Instance.new("TextLabel")
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.FontFace = Sceny.FONT
	napis.TextScaled = true
	napis.Text = "z"
	napis.TextColor3 = Color3.fromRGB(206, 226, 255)
	napis.TextStrokeColor3 = Sceny.TMAVA
	napis.TextStrokeTransparency = 0.2
	napis.Parent = tabule
	TweenService:Create(tabule, TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(velikost, velikost),
		StudsOffset = Vector3.new(0.9, 1.7, 0) * velikost,
	}):Play()
	TweenService:Create(napis, TweenInfo.new(1.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

-- Svetelny sloup od zeme: vyslehne a zuzi se do ztracena
function Sceny.sloup(rodic: Instance, misto: Vector3, sirka: number, vyska: number, barva: Color3, doba: number)
	local dil = Sceny.kotva(rodic, "Beam", misto, doba + 0.1)
	dil.Shape = Enum.PartType.Cylinder
	dil.CastShadow = false
	dil.Material = Enum.Material.Neon
	dil.Color = barva
	dil.Transparency = 0.45
	dil.Size = Vector3.new(vyska, sirka, sirka)
	dil.CFrame = CFrame.new(misto + Vector3.new(0, vyska / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	TweenService:Create(dil, TweenInfo.new(doba, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(vyska, sirka * 0.12, sirka * 0.12),
		Transparency = 1,
	}):Play()
end

-- Kamera zpatky k postave (jen kdyz ji scena drzi)
function Sceny.vratitKameru()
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

-- Pruhledne tlacitko pres celou obrazovku s radou "Tap to skip": klepnuti zavola `naKlik`.
-- Vraci vrstvu, kterou scena po sobe smaze.
function Sceny.preskoceni(jmeno: string, naKlik: () -> ()): ScreenGui?
	local rodic = hrac:FindFirstChildOfClass("PlayerGui")
	if not rodic then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = jmeno
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None -- pruhy az ke kraji i pod vyrezem telefonu
	gui.DisplayOrder = 40
	local plocha = Instance.new("TextButton")
	plocha.Name = "Skip"
	plocha.BackgroundTransparency = 1
	plocha.Size = UDim2.fromScale(1, 1)
	plocha.Text = ""
	plocha.AutoButtonColor = false
	plocha.Parent = gui
	local rada = Instance.new("TextLabel")
	rada.Name = "Hint"
	rada.BackgroundTransparency = 1
	rada.AnchorPoint = Vector2.new(0.5, 1)
	rada.Position = UDim2.fromScale(0.5, 0.86)
	rada.Size = UDim2.new(0.6, 0, 0, 26)
	rada.FontFace = Sceny.FONT
	rada.TextScaled = true
	local vstup = UserInputService.PreferredInput
	rada.Text = if vstup == Enum.PreferredInput.Touch then Texty.PRESKOCIT_KLEP
		elseif vstup == Enum.PreferredInput.Gamepad then Texty.PRESKOCIT_OVLADAC
		else Texty.PRESKOCIT_KLIK
	rada.TextColor3 = Sceny.BILA
	rada.TextTransparency = 0.15
	rada.TextStrokeColor3 = Sceny.TMAVA
	rada.TextStrokeTransparency = 0.3
	rada.Parent = plocha
	plocha.Activated:Connect(naKlik)
	gui.Parent = rodic
	return gui
end

-- ===== Film: spolecny ramec vsech scen s kamerou (24. 12.) =====
-- Lihnuti, dorustani, novy ostrov, objev ruiny, dostavba i prilet na ostrov maji stejny jazyk: HUD, okna a
-- jmenovky sveta zmizi, zajedou tmave pruhy, kamera plynule najede, napis sedi v dolni tretine a nakonec
-- se kamera vrati tam, kde byla. Najednou bezi nejvys jeden film; dulezitejsi (vyssi vaha) nahradi mensi.
-- Uklid je na jednom miste (uvolnit) a probehne vzdy: konec, klepnuti, chyba, smrt, odchod i pojistka casu.
local JMENO_FILMU = "Film"
local PRUH = 0.085 -- vyska tmaveho pruhu (dil vysky obrazovky)
local NAVRAT = 0.45
local NAVRAT_PRESKOK = 0.22
local NAVRAT_PRESKOK_NEJVIC = 0.6
local NAVRAT_RYCHLE = 220 -- studu za sekundu: z daleka se po preskoceni vraci o neco dele, at kamera neskoci
local KLID = 0.6 -- tak dlouho po zacatku se klepnuti nepocita
local KLAVESY: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonB] = true }
-- Skok preskoci jen film, ktery si o to rekne (prilet). U jinych by ho zrusil hrac, ktery si zrovna poskakuje.
local SKOK: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.ButtonA] = true }
local DALEKY_POSUN = 70 -- kdyz se postava behem filmu presunula dal, vraci se kamera za jeji zada
local PLYNULE = 0.2 -- jak rychle se krok casu plynuleho filmu prizpusobi skutecnym snimkum

-- Vrstvy, ktere si Enabled prepinaji samy (nebo je kresli Roblox): film na ne nesaha
local VLASTNI: { [string]: boolean } = {
	Hud = true, -- hlida se kazdy snimek zvlast (zavirana Stavba ho zapina)
	IslandBuilder = true,
	IslandBuilderSafe = true,
	HabitatPanel = true,
	BlackwakeCapture = true,
	BlackwakeHUD = true,
	DojoScene = true,
	FightBar = true,
	IntroCover = true, -- uvodni zed (client/Uvod), pod ni prilet zacina
	TouchGui = true,
}

export type Popis = {
	jmeno: string, -- jmeno vrstvy (Hud podle HatchScene a IslandScene pozna, ze bezi scena)
	vaha: number, -- lihnuti 5, novy ostrov 4, objev a dorustani 3, prilet 2, dostavba 1
	vynutit: boolean?, -- i kdyz kameru drzi Build (lihnuti zvolene v Build)
	atribut: string?, -- zpomaleni ve Studiu
	nejdele: number?, -- pojistka v sekundach
	najezd: number?, -- jak dlouho kamera najizdi z pohledu hrace
	ostrost: number?, -- polomer ostreho mista ve studech, za nim se obraz jemne rozmaze
	vratitOkno: boolean?, -- po filmu znovu otevrit okno, ze ktereho hrac prisel
	navrat: number?, -- jak dlouho se kamera na konci vraci k hraci (bez udani NAVRAT)
	plynule: boolean?, -- jeden dlouhy snimek posune cas jen o kousek: kamera radsi zpomali, nez by poskocila
	skokPreskoci: boolean?, -- film preskoci i mezernik a A na ovladaci
	smiPreskocit: (() -> boolean)?, -- false = klepnuti a klavesy se zatim nepocitaji
	zaber: (t: number, dt: number) -> (CFrame?, number?, Vector3?), -- pohled, zorne pole, na co ostrit; nil = konec
	konec: ((preskoceno: boolean) -> ())?, -- zavola se prave jednou, jeste nez se kamera vrati
}
export type Film = {
	p: Popis,
	t: number,
	bezi: boolean, -- kamera patri scene (pri navratu uz ne)
	gui: ScreenGui,
	platno: Frame,
	pruhy: { Frame },
	odkud: CFrame, -- kam se kamera vrati
	najezdOd: CFrame, -- odkud vyjela (u navazujiciho filmu z predchozi sceny)
	fovOd: number,
	korenOd: Vector3?,
	postava: Model?,
	bylaVolna: boolean,
	posledni: CFrame,
	posledniFov: number,
	navrat: number?,
	navratTrva: number,
	dt: number, -- vyhlazeny krok casu (jen plynule)
	otres: number,
	ostreni: DepthOfFieldEffect?,
	cisla: { { napis: TextLabel, od: number, na: number, kdy: number } },
	titulek: Frame?,
	hotovo: boolean,
	uklid: { () -> () },
}

local film: Film? = nil
local posledniOkno: string? = nil
Okna.poZmene(function(jmeno)
	posledniOkno = jmeno
end)

local function vrstva(jmeno: string): ScreenGui?
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local gui = plocha and plocha:FindFirstChild(jmeno)
	return if gui and gui:IsA("ScreenGui") then gui else nil
end

local function stavi(): boolean
	local stavba = vrstva("IslandBuilder")
	return stavba ~= nil and stavba.Enabled
end

local function koren(postava: Model?): BasePart?
	local dil = postava and postava:FindFirstChild("HumanoidRootPart")
	return if dil and dil:IsA("BasePart") then dil else nil
end

local function zije(postava: Model?): boolean
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	return clovek ~= nil and clovek.Health > 0
end

-- Hrac stoji na svem souostrovi (ne na mole, na navsteve ani na parkouru)
function Sceny.jsemDoma(): boolean
	local naOstrove = hrac:GetAttribute("NaOstrove")
	return hrac:GetAttribute("VPristavu") ~= true
		and hrac:GetAttribute("OnCourse") ~= true
		and (naOstrove == nil or naOstrove == hrac:GetAttribute("Ostrov"))
end

-- Jde ted pustit scenu s kamerou? Ne pri souboji, stavbe, parkouru, na navsteve a po smrti.
function Sceny.muzeFilm(vaha: number): boolean
	local kamera = workspace.CurrentCamera
	local bezici = film
	if not kamera or not Sceny.jsemDoma() or stavi() or not zije(hrac.Character) then
		return false
	end
	if bezici then
		return vaha > bezici.p.vaha
	end
	return kamera.CameraType == Enum.CameraType.Custom
end

function Sceny.beziFilm(): boolean
	return film ~= nil
end

-- Jak daleko a na co ma hrac kameru nastavenou. Vychozi kamera Robloxu si priblizeni pamatuje sama a po scene
-- na nej hned skoci, proto se film musi vratit presne tam. Cte se jen, kdyz kameru drzi hrac.
local oddaleni = 22
local ohnisko = Vector3.new(0, 1.5, 0) -- na co se kamera diva vzhledem ke korenu postavy
local pusteno = 0 -- kdy film naposled vratil kameru: hned potom v ni jeste zbyvaji jeho cisla
local function zapamatovat()
	local kamera = workspace.CurrentCamera
	local dil = koren(hrac.Character)
	if film or os.clock() - pusteno < 0.1 or not kamera or not dil or kamera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local nad = kamera.Focus.Position - dil.Position
	if nad.Magnitude < 6 then -- jinak se kamera diva na nekoho jineho (sledovani mazlicka)
		ohnisko = nad
		oddaleni = math.clamp((kamera.CFrame.Position - kamera.Focus.Position).Magnitude, 0.5, 100)
	end
end
task.spawn(function()
	while true do
		task.wait(0.25)
		zapamatovat()
	end
end)

local function zaPostavou(dil: BasePart, smer: Vector3): CFrame
	local kam = dil.Position + ohnisko
	return CFrame.lookAt(kam - smer * oddaleni, kam)
end

-- Pohled zpatky u postavy: tam, kde kamera byla, jen posunuta o to, co postava mezitim usla
local function pohledDomu(f: Film): CFrame
	local dil = koren(hrac.Character)
	local od = f.korenOd
	if not dil then
		return f.odkud
	end
	if f.bylaVolna and od and (dil.Position - od).Magnitude < DALEKY_POSUN then
		return f.odkud + (dil.Position - od)
	end
	local vpred = dil.CFrame.LookVector * Vector3.new(1, 0, 1)
	vpred = if vpred.Magnitude > 0.05 then vpred.Unit else Vector3.zAxis
	return zaPostavou(dil, (vpred * 20 - Vector3.new(0, 9, 0)).Unit)
end

local function skoncit(f: Film, preskoceno: boolean)
	if f.hotovo then
		return
	end
	f.hotovo = true
	local konec = f.p.konec
	if konec then
		local ok, chyba = pcall(konec, preskoceno)
		if not ok then
			warn("[Sceny]", chyba)
		end
	end
end

-- Pusti kameru a vrati vsechno, co film schoval. Smi se volat kdykoli a opakovane.
local function uvolnit(f: Film)
	if film ~= f then
		return
	end
	film = nil
	f.bezi = false
	RunService:UnbindFromRenderStep(JMENO_FILMU)
	for _, vratit in f.uklid do
		local ok, chyba = pcall(vratit)
		if not ok then
			warn("[Sceny]", chyba)
		end
	end
	f.gui:Destroy()
	if f.ostreni then
		f.ostreni:Destroy()
	end
	Sceny.vratitKameru()
	pusteno = os.clock()
	skoncit(f, true)
end

-- Schova HUD, ostatni vrstvy, jmenovky sveta, vyzvy a dotykove ovladani. Kazdy krok hned zapise, jak se vraci.
local function schovat(f: Film, plocha: Instance)
	local okno = posledniOkno
	Okna.zavrit()
	table.insert(f.uklid, function()
		local hud = vrstva("Hud")
		if hud and not stavi() then
			hud.Enabled = true
		end
		if okno and f.p.vratitOkno and hud and hud.Enabled then
			-- Az po navratu kamery: okno se samo zavira, dokud ji drzi scena
			task.defer(Okna.otevrit, okno)
		end
	end)
	local vypnute: { ScreenGui } = {}
	table.insert(f.uklid, function()
		for _, gui in vypnute do
			gui.Enabled = true
		end
	end)
	for _, gui in plocha:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled and gui ~= f.gui and not VLASTNI[gui.Name] then
			gui.Enabled = false
			table.insert(vypnute, gui)
		end
	end

	-- Jmenovky pres PlayerToHideFrom jako pri souboji (Controllers/Zapas): Enabled si prepinaji jejich vlastnici
	local cedule: { BillboardGui } = {}
	local function skryt(prvek: Instance)
		if prvek:IsA("BillboardGui") and prvek.PlayerToHideFrom == nil then
			prvek.PlayerToHideFrom = hrac
			table.insert(cedule, prvek)
		end
	end
	local spojeni: { RBXScriptConnection } = {}
	table.insert(f.uklid, function()
		for _, s in spojeni do
			s:Disconnect()
		end
		for _, tabule in cedule do
			if tabule.PlayerToHideFrom == hrac then
				tabule.PlayerToHideFrom = nil :: any
			end
		end
	end)
	for _, koren_ in { workspace :: Instance, plocha } do
		for _, prvek in koren_:QueryDescendants("BillboardGui") do
			skryt(prvek)
		end
		table.insert(spojeni, koren_.DescendantAdded:Connect(skryt))
	end

	local vyzvy = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false
	table.insert(f.uklid, function()
		ProximityPromptService.Enabled = vyzvy
	end)
	GuiService.TouchControlsEnabled = false
	table.insert(f.uklid, function()
		-- V Build ho podle pohledu ridi Stavba; ta se mohla behem filmu i zavrit
		GuiService.TouchControlsEnabled = true
	end)
end

local function zacitNavrat(f: Film, preskoceno: boolean)
	if not f.bezi then
		return
	end
	f.bezi = false
	f.navrat = 0
	if preskoceno then
		local daleko = (pohledDomu(f).Position - f.posledni.Position).Magnitude
		f.navratTrva = math.clamp(daleko / NAVRAT_RYCHLE, NAVRAT_PRESKOK, NAVRAT_PRESKOK_NEJVIC)
	else
		f.navratTrva = f.p.navrat or NAVRAT
	end
	Sceny.skrytTitulek(f)
	for i, pruh in f.pruhy do
		TweenService:Create(pruh, TweenInfo.new(f.navratTrva, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.fromScale(0, if i == 1 then -PRUH - 0.01 else 1),
		}):Play()
	end
	skoncit(f, preskoceno)
end

-- Konec zvenku (scena dobehla driv, nez jeji zaber)
function Sceny.konecFilmu(f: Film?, preskoceno: boolean?)
	if f and film == f then
		zacitNavrat(f, preskoceno == true)
	end
end

local function krokFilmu(f: Film, dt: number)
	local kamera = workspace.CurrentCamera
	local postava = hrac.Character
	if
		not kamera
		or postava ~= f.postava
		or (postava ~= nil and not zije(postava))
		or not (Sceny.jsemDoma() or (f.p.vynutit and hrac:GetAttribute("VPristavu") ~= true))
	then
		uvolnit(f)
		return
	end
	local hud = vrstva("Hud")
	if hud and hud.Enabled then
		hud.Enabled = false
	end
	if GuiService.TouchControlsEnabled then
		GuiService.TouchControlsEnabled = false -- Build se behem lihnuti zavrel a joystick vratil
	end
	if not f.bylaVolna and postava and kamera.CameraType == Enum.CameraType.Custom then
		-- Film zacal pri stavbe z nadhledu a Build kameru mezitim pustil: domu vede uz pohled hrace
		local dil, smer = koren(postava), kamera.CFrame.LookVector
		if dil and math.abs(smer.Y) < 0.9 then -- pohled kolmo dolu je jeste z Build, ten nechceme
			f.odkud, f.korenOd, f.bylaVolna = zaPostavou(dil, smer), dil.Position, true
		end
	end
	if f.p.plynule then
		f.dt += (math.min(dt, 1 / 15) - f.dt) * PLYNULE
		dt = f.dt
	end
	dt = math.min(dt, 0.1) * (if f.p.atribut then Sceny.rychlost(f.p.atribut) else 1)
	f.t += dt
	local pohled, fov, ostrit
	if f.bezi then
		if f.t > (f.p.nejdele or 9) then
			zacitNavrat(f, false)
		else
			pohled, fov, ostrit = f.p.zaber(f.t, dt)
			if film ~= f then
				return -- zaber film ukoncil nebo pustil dulezitejsi
			elseif not pohled and f.bezi then
				zacitNavrat(f, false)
			end
		end
	end
	if f.bezi and pohled then
		local u = Sceny.hladce(f.t / math.max(f.p.najezd or 0.5, 0.01))
		local cil = pohled :: CFrame
		local pole = fov or 60
		if u < 1 then
			cil = f.najezdOd:Lerp(cil, u)
			pole = f.fovOd + (pole - f.fovOd) * u
		end
		f.posledni = cil
		f.posledniFov = pole
		if f.otres > 0.01 then
			cil *= CFrame.new(f.otres * math.sin(f.t * 61), f.otres * math.sin(f.t * 73 + 1), 0)
			f.otres *= math.exp(-7 * dt)
		end
		kamera.CameraType = Enum.CameraType.Scriptable
		kamera.CFrame = cil
		kamera.FieldOfView = pole
		kamera.Focus = if ostrit then CFrame.new(ostrit) else cil * CFrame.new(0, 0, -20)
		local ostreni = f.ostreni
		if ostreni then
			ostreni.Enabled = ostrit ~= nil
			if ostrit then
				ostreni.FocusDistance = (ostrit - cil.Position).Magnitude
			end
		end
	else
		-- Navrat bezi skutecnym casem i pri zpomaleni ve Studiu
		local n = (f.navrat or 0) + math.max(dt, 1 / 240)
		f.navrat = n
		local u = if f.p.navrat then Sceny.jemne(n / f.navratTrva) else Sceny.hladce(n / f.navratTrva)
		if n >= f.navratTrva then
			kamera.CFrame = pohledDomu(f)
			uvolnit(f)
			return
		end
		kamera.CameraType = Enum.CameraType.Scriptable
		kamera.CFrame = f.posledni:Lerp(pohledDomu(f), u)
		kamera.FieldOfView = f.posledniFov + (70 - f.posledniFov) * u
		if f.ostreni then
			f.ostreni.Enabled = false
		end
	end
	for i = #f.cisla, 1, -1 do
		local c = f.cisla[i]
		local u = (f.t - c.kdy) / 0.6
		if u > 0 then
			c.napis.Text = Styl.sCarkami(math.round(c.od + (c.na - c.od) * Sceny.ven(u)))
			if u >= 1 then
				table.remove(f.cisla, i)
			end
		end
	end
end

-- Pusti film. nil = ted to nejde (souboj, stavba, navsteva, dulezitejsi scena); scena pak hraje jako pro hosta.
function Sceny.film(p: Popis): Film?
	local kamera = workspace.CurrentCamera
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	if not kamera or not plocha then
		return nil
	end
	local stary = film
	if stary and stary.p.vaha > p.vaha then
		return nil
	end
	if not p.vynutit and not Sceny.muzeFilm(p.vaha) then
		return nil
	end
	zapamatovat()
	local odkud, korenOd, volna = kamera.CFrame, nil :: Vector3?, kamera.CameraType == Enum.CameraType.Custom
	local dil = koren(hrac.Character)
	korenOd = if dil then dil.Position else nil
	local najezdOd, fovOd = kamera.CFrame, kamera.FieldOfView
	if stary then
		-- Zaber navaze na bezici film, domu se ale vrati tam, odkud vysel ten prvni
		odkud, korenOd, volna = stary.odkud, stary.korenOd, stary.bylaVolna
		uvolnit(stary)
	end

	local f: Film
	-- Klepnuti, ktere jeste patrilo tlacitku pred scenou (rychle krmeni), scenu nepreskoci
	local function preskocit(klid: number)
		if f.t > klid and (not p.smiPreskocit or p.smiPreskocit()) then
			zacitNavrat(f, true)
		end
	end
	local gui = Sceny.preskoceni(p.jmeno, function()
		preskocit(KLID)
	end)
	if not gui then
		return nil
	end
	local pruhy: { Frame } = {}
	for i = 1, 2 do
		local pruh = Instance.new("Frame")
		pruh.Name = "Bar"
		pruh.BackgroundColor3 = Styl.INK
		pruh.BorderSizePixel = 0
		pruh.Size = UDim2.fromScale(1, PRUH + 0.01)
		pruh.Position = UDim2.fromScale(0, if i == 1 then -PRUH - 0.01 else 1)
		pruh.ZIndex = 2
		pruh.Parent = gui
		TweenService:Create(pruh, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromScale(0, if i == 1 then -0.01 else 1 - PRUH),
		}):Play()
		pruhy[i] = pruh
	end
	local rada = gui:FindFirstChild("Hint", true)
	if rada and rada:IsA("TextLabel") then
		-- Rada sedi v dolnim pruhu, obraz zustane cisty
		rada.AnchorPoint = Vector2.new(0.5, 0.5)
		rada.Position = UDim2.fromScale(0.5, 1 - PRUH / 2)
		rada.Size = UDim2.new(0.6, 0, PRUH * 0.62, 0)
		rada.ZIndex = 3
		Obrazky.limit(rada, 24)
	end
	local platno = Instance.new("Frame")
	platno.Name = "Canvas"
	platno.BackgroundTransparency = 1
	platno.AnchorPoint = Vector2.new(0.5, 1)
	platno.Position = UDim2.fromScale(0.5, 1 - PRUH - 0.025)
	platno.Size = UDim2.fromOffset(760, 190)
	platno.ZIndex = 3
	platno.Parent = gui
	local mera = Instance.new("UIScale")
	mera.Scale = math.clamp(math.min(kamera.ViewportSize.X / 790, kamera.ViewportSize.Y / 520), 0.5, 1.7)
	mera.Parent = platno

	f = {
		p = p,
		t = 0,
		bezi = true,
		gui = gui,
		platno = platno,
		pruhy = pruhy,
		odkud = odkud,
		najezdOd = najezdOd,
		fovOd = fovOd,
		korenOd = korenOd,
		postava = hrac.Character,
		bylaVolna = volna,
		posledni = najezdOd,
		posledniFov = fovOd,
		navrat = nil,
		navratTrva = NAVRAT,
		dt = 1 / 60,
		otres = 0,
		ostreni = nil,
		cisla = {},
		titulek = nil,
		hotovo = false,
		uklid = {},
	}
	film = f
	local klavesy = UserInputService.InputBegan:Connect(function(vstup: InputObject)
		if (KLAVESY[vstup.KeyCode] or (p.skokPreskoci and SKOK[vstup.KeyCode])) and not UserInputService:GetFocusedTextBox() then
			preskocit(KLID)
		end
	end)
	table.insert(f.uklid, function()
		klavesy:Disconnect()
	end)
	local ok, chyba = pcall(schovat, f, plocha)
	if not ok then
		warn("[Sceny]", chyba)
		uvolnit(f)
		return nil
	end
	if p.ostrost then
		local ostreni = Instance.new("DepthOfFieldEffect")
		ostreni.Name = "FilmFocus"
		ostreni.InFocusRadius = p.ostrost
		ostreni.NearIntensity = 0
		ostreni.FarIntensity = 0.35
		ostreni.Enabled = false
		ostreni.Parent = kamera
		f.ostreni = ostreni
	end
	kamera.CameraType = Enum.CameraType.Scriptable -- hned: do prvniho snimku filmu s ni nikdo nepohne
	-- Za kamerou hry i za Stavbou (Camera + 1)
	RunService:BindToRenderStep(JMENO_FILMU, Enum.RenderPriority.Camera.Value + 3, function(dt: number)
		if film ~= f then
			return
		end
		local vPoradku, proc = pcall(krokFilmu, f, dt)
		if not vPoradku then
			warn("[Sceny]", proc)
			uvolnit(f)
		end
	end)
	return f
end

function Sceny.otrast(f: Film?, sila: number)
	if f then
		f.otres = math.max(f.otres, sila)
	end
end

-- Kratke rozzareni obrazu
function Sceny.zablesk(f: Film?, sila: number, doba: number, barva: Color3?)
	if not f or film ~= f then
		return
	end
	local bila = Instance.new("Frame")
	bila.Name = "Flash"
	bila.Size = UDim2.fromScale(1, 1)
	bila.BackgroundColor3 = barva or Color3.fromRGB(255, 250, 228)
	bila.BackgroundTransparency = 1 - sila
	bila.BorderSizePixel = 0
	bila.Active = false
	bila.ZIndex = 1
	bila.Parent = f.gui
	TweenService:Create(bila, TweenInfo.new(doba, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	Debris:AddItem(bila, doba + 0.1)
end

export type Srovnani = { klic: string, popis: string, od: number, na: number }
export type Titulek = {
	maly: string?, -- zlaty radek nad jmenem
	velky: string,
	pod: string?, -- veta pod jmenem
	stitek: { text: string, barva: Color3 }?, -- barevna karticka (vzacnost)
	srovnani: { Srovnani }?, -- predtim a potom, nove cislo dobehne
	barva: Color3?,
}

function Sceny.skrytTitulek(f: Film?)
	local stary = f and f.titulek
	if f and stary then
		f.titulek = nil
		f.cisla = {}
		local mera = stary:FindFirstChildOfClass("UIScale")
		if mera then
			TweenService:Create(mera, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.01 }):Play()
		end
		Debris:AddItem(stary, 0.17)
	end
end

-- Napis v dolni tretine obrazu. Stavba, mazlicek i jeho oblicej zustavaji nad nim volne.
function Sceny.napsat(f: Film?, t: Titulek)
	if not f or film ~= f or not f.bezi then
		return
	end
	Sceny.skrytTitulek(f)
	local ram = Instance.new("Frame")
	ram.Name = "Title"
	ram.BackgroundTransparency = 1
	ram.AnchorPoint = Vector2.new(0.5, 1)
	ram.Position = UDim2.fromScale(0.5, 1)
	ram.Size = UDim2.fromScale(1, 1)
	ram.ZIndex = 3
	ram.Parent = f.platno
	local svisle = Instance.new("UIListLayout")
	svisle.HorizontalAlignment = Enum.HorizontalAlignment.Center
	svisle.VerticalAlignment = Enum.VerticalAlignment.Bottom
	svisle.SortOrder = Enum.SortOrder.LayoutOrder
	svisle.Padding = UDim.new(0, 5)
	svisle.Parent = ram
	local function radek(jmeno: string, text: string, vyska: number, velikost: number, barva: Color3, poradi: number): TextLabel
		local napis = Styl.text(ram, jmeno, 0, 0, 740, vyska, velikost, barva)
		napis.LayoutOrder = poradi
		napis.ZIndex = 3
		napis.Text = text
		local obrys = Instance.new("UIStroke")
		obrys.Color = Styl.INK
		obrys.Thickness = if velikost > 30 then 3.5 else 2.5
		obrys.Parent = napis
		return napis
	end
	if t.maly then
		radek("Small", t.maly, 26, 24, Styl.ZLATA, 1)
	end
	radek("Big", t.velky, 54, 52, t.barva or Styl.BILA, 2)
	local stitek = t.stitek
	if stitek then
		local karta = Styl.ram(ram, "Plate", 0, 0, 150, 32, stitek.barva, 10)
		karta.LayoutOrder = 3
		karta.ZIndex = 3
		Styl.obtah(karta, Styl.OKRAJ, 3)
		local napis = Styl.text(karta, "Value", 8, 3, 134, 26, 21, Styl.TEXT)
		napis.ZIndex = 4
		napis.Text = stitek.text
		local obrys = Instance.new("UIStroke")
		obrys.Color = Styl.INK
		obrys.Thickness = 1.5
		obrys.Parent = napis
	end
	if t.pod then
		radek("Below", t.pod, 24, 21, Styl.BILA, 4)
	end
	local srovnani = t.srovnani
	if srovnani then
		local rada = Styl.ram(ram, "Compare", 0, 0, 740, 52)
		rada.LayoutOrder = 5
		Styl.rada(rada, 14)
		for i, c in srovnani do
			local cip = Styl.ram(rada, c.klic, 0, 0, 304, 50, Styl.PANEL, 12)
			cip.LayoutOrder = i
			cip.ZIndex = 3
			Styl.obtah(cip, Styl.OKRAJ, 3)
			Styl.rada(cip, 7)
			Styl.znak(cip, c.klic, 34, 1)
			local function slovo(jmeno: string, text: string, velikost: number, barva: Color3, poradi: number): TextLabel
				local napis = Styl.volnyText(cip, jmeno, 46, velikost, barva, poradi)
				napis.ZIndex = 4
				napis.Text = text
				return napis
			end
			slovo("Name", c.popis, 18, Styl.TLUMENA, 2)
			slovo("Before", Styl.sCarkami(c.od), 21, Styl.BILA, 3)
			slovo("Arrow", "→", 20, Styl.TLUMENA, 4)
			local nove = slovo("After", Styl.sCarkami(c.od), 28, Styl.ZLATA, 5)
			table.insert(f.cisla, { napis = nove, od = c.od, na = c.na, kdy = f.t + 0.3 })
		end
	end
	f.titulek = ram
	Styl.poskocit(ram, 0.4)
end

-- Hladka krivka pres ridici body (Catmull-Rom), u = 0 az 1 pres celou cestu
function Sceny.poCeste(body: { Vector3 }, u: number): Vector3
	local useku = #body - 1
	local kde = math.clamp(u, 0, 1) * useku
	local i = math.min(math.floor(kde), useku - 1)
	local v = kde - i
	local p0 = body[math.max(i, 1)]
	local p1 = body[i + 1]
	local p2 = body[i + 2]
	local p3 = body[math.min(i + 3, #body)]
	local v2, v3 = v * v, v * v * v
	return 0.5 * ((2 * p1) + (p2 - p0) * v + (2 * p0 - 5 * p1 + 4 * p2 - p3) * v2 + (3 * p1 - p0 - 3 * p2 + p3) * v3)
end

-- Klidna krivka pro let kamery (kubicky B-spline): na rozdil od `poCeste` body jen priblizne sleduje, zato nema
-- roh ani skok ve zrychleni. Zacina a konci presne v krajnich bodech a v obou se sama rozjede a zastavi.
-- u = 0 az 1. Hodi se na to, kam se kamera diva; pro drahu kamery je `draha`.
function Sceny.krivka(body: { Vector3 }, u: number): Vector3
	local n = #body
	local useku = n + 1
	local kde = math.clamp(u, 0, 1) * useku
	local i = math.min(math.floor(kde), useku - 1)
	local v = kde - i
	local p0 = body[math.clamp(i - 1, 1, n)]
	local p1 = body[math.clamp(i, 1, n)]
	local p2 = body[math.clamp(i + 1, 1, n)]
	local p3 = body[math.clamp(i + 2, 1, n)]
	local w = 1 - v
	local v2, v3 = v * v, v * v * v
	return (p0 * (w * w * w) + p1 * (3 * v3 - 6 * v2 + 4) + p2 * (-3 * v3 + 3 * v2 + 3 * v + 1) + p3 * v3) / 6
end

local VZORKU = 96
-- Tataz krivka merena delkou: podil 0,5 je pulka cesty. Kdyz podil roste rovnomerne, kamera leti stale stejne rychle.
-- Vraci funkci pro kazdy snimek; delky si spocita jednou predem.
function Sceny.draha(body: { Vector3 }): (podil: number) -> Vector3
	local delky = table.create(VZORKU + 1, 0)
	local minuly = Sceny.krivka(body, 0)
	for i = 1, VZORKU do
		local bod = Sceny.krivka(body, i / VZORKU)
		delky[i + 1] = delky[i] + (bod - minuly).Magnitude
		minuly = bod
	end
	local usek = 1 -- cas jde dopredu, hleda se od minuleho mista
	return function(podil: number): Vector3
		local kde = math.clamp(podil, 0, 1) * delky[VZORKU + 1]
		while usek > 1 and delky[usek] > kde do
			usek -= 1
		end
		while usek < VZORKU and delky[usek + 1] < kde do
			usek += 1
		end
		local delka = delky[usek + 1] - delky[usek]
		local v = if delka > 1e-6 then (kde - delky[usek]) / delka else 0
		return Sceny.krivka(body, (usek - 1 + v) / VZORKU)
	end
end

-- Jaky podil cesty je za sebou v case t: plynuly rozjezd (sekundy), stala rychlost, plynuly dojezd
function Sceny.jizda(t: number, trva: number, rozjezd: number, dojezd: number): number
	local function rampa(x: number): number -- plocha pod smoothstepem, cela rampa ma 1/2
		x = math.clamp(x, 0, 1)
		return x * x * x - x * x * x * x / 2
	end
	t = math.clamp(t, 0, trva)
	local ujel = rozjezd * rampa(t / rozjezd) + math.max(0, math.min(t, trva - dojezd) - rozjezd)
	if t > trva - dojezd then
		ujel += dojezd * (0.5 - rampa((trva - t) / dojezd))
	end
	return ujel / (trva - (rozjezd + dojezd) / 2)
end

return Sceny
