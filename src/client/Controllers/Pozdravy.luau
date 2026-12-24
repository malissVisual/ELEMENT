--!strict
-- Kolo pozdravu (prototyp, Config.PROTOTYP.POZDRAVY). Male tlacitko vpravo (klavesa G) otevre client/KoloPozdravu.
--   mavani, tanec, jasot   standardni animace ze skriptu Animate vlastni postavy, ostatnim je preda Animator
--   sed, ruka na placnuti, ukazka partaka   poza z client/PozaPostavy, kresli ji kazdy klient sam po zprave
--   placnuti               dva hraci k sobe pristoupi a pleskne to; koho s kym spojit, urci Systems/Pozdravy
-- Partak hrace pozdrav zopakuje (Controllers/Partak). Zveda-li nekdo blizko ruku, tlacitko se zmeni na High five
-- a staci na nej klepnout. Pozdravy funguji i v pristavu a na parkouru, na rozdil od ostatnich malych tlacitek.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Pravidla = require(ReplicatedStorage.Shared.Pozdravy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local KoloPozdravu = require(script.Parent.Parent.KoloPozdravu)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Odemceni = require(script.Parent.Parent.Odemceni)
local Okna = require(script.Parent.Parent.Okna)
local PozaPostavy = require(script.Parent.Parent.PozaPostavy)
local Sceny = require(script.Parent.Parent.Sceny)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local Partak = require(script.Parent.Partak)
local Zvuky = require(script.Parent.Zvuky)

local Pozdravy = {}

type Aktivni = {
	druh: string,
	hrac: Player?, -- nil = zkusebni postava
	od: number,
	konec: number,
	misto: Vector3,
	stoji: boolean, -- krok ho ukonci
	poza: boolean, -- kresli ho PozaPostavy, ne animace postavy
	stopa: AnimationTrack?,
	bublina: BillboardGui?,
	kam: BasePart?, -- za kym se vlastni postava natoci
}

local ja = Players.LocalPlayer
local T = Texty.POZDRAVY
local BARVA, BARVA_VYZVY = Styl.INK, Styl.ZELENA
local VODOROVNE = Vector3.new(1, 0, 1)
local DOHLED = 120
local ROZESTUP = 3.1 -- studu mezi postavami, kdy se dlane potkaji

local aktivni: { [Model]: Aktivni } = {}
local krokPoz: RBXScriptConnection? = nil
local vrstva: ScreenGui -- bubliny
local stopy: { [Animator]: { [string]: AnimationTrack } } = setmetatable({}, { __mode = "k" }) :: any

---------------------------------------------------------------------------------------------------
-- Postavy
---------------------------------------------------------------------------------------------------

local function ziva(postava: Model?): (Humanoid?, BasePart?)
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	if clovek and clovek.Health > 0 and koren and koren:IsA("BasePart") then
		return clovek, koren
	end
	return nil, nil
end

-- Animace pozdravu, kterou si postava prinesla od Robloxu (skript Animate ma pro kazdy slozku)
local function animacePostavy(postava: Model, jmeno: string?): Animation?
	local animate = postava:FindFirstChild("Animate")
	local slozka = animate and jmeno and animate:FindFirstChild(jmeno)
	if not slozka then
		return nil
	end
	local vsechny: { Animation } = {}
	for _, a in slozka:GetChildren() do
		if a:IsA("Animation") and a.AnimationId ~= "" then
			table.insert(vsechny, a)
		end
	end
	return if #vsechny > 0 then vsechny[math.random(1, #vsechny)] else nil
end

local function prehrat(clovek: Humanoid, animace: Animation, dokola: boolean): AnimationTrack?
	local animator = clovek:FindFirstChildOfClass("Animator")
	if not animator then
		return nil
	end
	local jeho = stopy[animator] or {}
	stopy[animator] = jeho
	local stopa = jeho[animace.AnimationId]
	if not stopa then
		local ok, nova = pcall(function(): AnimationTrack
			return animator:LoadAnimation(animace)
		end)
		if not ok then
			return nil
		end
		stopa = nova
		jeho[animace.AnimationId] = nova
	end
	stopa.Priority = Enum.AnimationPriority.Action
	stopa.Looped = dokola
	stopa:Play(0.15)
	return stopa
end

-- Obrazek pozdravu nad hlavou
local function novaBublina(postava: Model, p: Pravidla.Pozdrav, trva: number): BillboardGui?
	local hlava = postava:FindFirstChild("Head")
	if not hlava or not hlava:IsA("BasePart") then
		return nil
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Greeting"
	g.Size = UDim2.fromScale(2.6, 2.6)
	g.StudsOffsetWorldSpace = Vector3.new(0, 3.5, 0) -- nad jmenem hrace
	g.MaxDistance = 110
	g.LightInfluence = 0
	g.Adornee = hlava
	local kruh = Instance.new("Frame")
	kruh.Name = "Circle"
	kruh.AnchorPoint = Vector2.new(0.5, 0.5)
	kruh.Position = UDim2.fromScale(0.5, 0.5)
	kruh.Size = UDim2.fromScale(0.2, 0.2)
	kruh.BackgroundColor3 = p.barva
	kruh.BorderSizePixel = 0
	kruh.Parent = g
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0.3, 0)
	roh.Parent = kruh
	Styl.obtah(kruh, Styl.OKRAJ, 2.5)
	Obrazky.ikona(kruh, p.ikona, UDim2.fromScale(0.5, 0.5), 10).Size = UDim2.fromScale(0.74, 0.74)
	g.Parent = vrstva
	TweenService:Create(kruh, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(0.86, 0.86) }):Play()
	if p.id == "petka" then
		-- Ruka ceka: znacka poskakuje, dokud nekdo neplacne
		TweenService:Create(g, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffset = Vector3.new(0, 0.5, 0) }):Play()
	end
	task.delay(math.min(trva, if p.id == "petka" then trva else 2), function()
		if g.Parent then
			TweenService:Create(kruh, TweenInfo.new(0.16), { Size = UDim2.fromScale(0, 0) }):Play()
			task.wait(0.18)
			g:Destroy()
		end
	end)
	return g
end

local function ukoncit(postava: Model)
	local a = aktivni[postava]
	if not a then
		return
	end
	aktivni[postava] = nil
	if a.stopa then
		a.stopa:Stop(0.2)
	end
	if a.bublina then
		a.bublina:Destroy()
	end
	if a.poza and a.hrac == nil and postava.Parent then
		PozaPostavy.nastavit(postava, {}, 0, true) -- zkusebni postave klouby nikdo jiny nevrati
	end
	if a.hrac and a.stoji then
		Partak.konecPozdravu(a.hrac)
	end
end

-- Pred fyzikou: animace uz klouby nastavila. Bezi jen, kdyz nekdo zdravi.
local function krok()
	local ted = os.clock()
	local kamera = workspace.CurrentCamera
	for postava, a in aktivni do
		local clovek, koren = ziva(postava)
		if not postava.Parent or not clovek or not koren or ted >= a.konec then
			ukoncit(postava)
			continue
		end
		if a.stoji then
			local d = koren.Position - a.misto
			if (d * VODOROVNE).Magnitude > 1.6 or math.abs(d.Y) > 1.6 or (a.hrac == ja and clovek.MoveDirection.Magnitude > 0.1) then
				a.konec = math.min(a.konec, ted + 0.2)
				if a.stopa then
					a.stopa:Stop(0.2)
				end
			end
		end
		if a.poza and kamera and (koren.Position - kamera.CFrame.Position).Magnitude < DOHLED then
			local vaha = Sceny.hladce(math.min((ted - a.od) / 0.2, (a.konec - ted) / 0.2))
			PozaPostavy.nastavit(postava, PozaPostavy.poza(postava, a.druh, ted - a.od, Pravidla.UDER), vaha, a.hrac == nil)
		end
		local kam = a.kam
		if kam and kam.Parent and a.hrac == ja and clovek.MoveDirection.Magnitude < 0.1 and not clovek.Sit then
			local smer = (kam.Position - koren.Position) * VODOROVNE
			if smer.Magnitude > 0.5 then
				koren.CFrame = koren.CFrame:Lerp(CFrame.lookAt(koren.Position, koren.Position + smer), 0.25)
			end
		end
	end
	if next(aktivni) == nil and krokPoz then
		krokPoz:Disconnect()
		krokPoz = nil
	end
end

local function zapsat(postava: Model, a: Aktivni)
	ukoncit(postava)
	aktivni[postava] = a
	if not krokPoz then
		krokPoz = RunService.PreSimulation:Connect(krok)
	end
end

local function ukazat(postava: Model, hrac: Player?, id: string)
	local p = Pravidla.najit(id)
	local clovek, koren = ziva(postava)
	if not p or not clovek or not koren then
		return
	end
	ukoncit(postava)
	local animace = if hrac then animacePostavy(postava, p.animace) else nil
	local stopa: AnimationTrack? = nil
	if animace and hrac == ja then
		stopa = prehrat(clovek, animace, p.id == "tanec")
	end
	local ted = os.clock()
	zapsat(postava, {
		druh = id, hrac = hrac, od = ted, konec = ted + p.trva, misto = koren.Position, stoji = p.stoji == true,
		poza = animace == nil or (hrac == ja and stopa == nil), stopa = stopa, bublina = novaBublina(postava, p, p.trva), kam = nil,
	})
	if hrac then
		task.delay(0.35, function()
			local a = aktivni[postava]
			if a and a.od == ted then
				Partak.zopakovat(hrac, id, p.trva - 0.35)
			end
		end)
	end
end

---------------------------------------------------------------------------------------------------
-- Placnuti
---------------------------------------------------------------------------------------------------

-- Vlastni postava popojde k druhe, aby se dlane potkaly. Jen po pevne zemi a ne na parkouru.
local function priblizit(postava: Model, druha: Model, podil: number)
	local clovek, koren = ziva(postava)
	local _, jeho = ziva(druha)
	if not clovek or not koren or not jeho or ja:GetAttribute("OnCourse") == true or clovek.FloorMaterial == Enum.Material.Air or clovek.Sit then
		return
	end
	local d = (jeho.Position - koren.Position) * VODOROVNE
	if d.Magnitude < ROZESTUP + 0.3 then
		return
	end
	local cesta = d.Unit * (d.Magnitude - ROZESTUP) * podil
	local paprsek = RaycastParams.new()
	paprsek.RespectCanCollide = true
	paprsek.IgnoreWater = false
	paprsek.FilterDescendantsInstances = { postava, druha }
	if workspace:Raycast(koren.Position, cesta, paprsek) then
		return
	end
	for _, u in { 0.35, 0.7, 1 } do
		local zem = workspace:Raycast(koren.Position + cesta * u, Vector3.new(0, -6, 0), paprsek)
		if not zem or zem.Material == Enum.Material.Water then
			return
		end
	end
	local start = koren.Position
	clovek:MoveTo(start + cesta)
	task.delay(0.8, function()
		-- O neco se zasekl: nenechat ho tlacit do prekazky
		if clovek.Parent and koren.Parent and (koren.Position - start).Magnitude < 1 then
			clovek:MoveTo(koren.Position)
		end
	end)
end

local function plesknout(a: Model, b: Model, moje: boolean)
	local _, korenA = ziva(a)
	local _, korenB = ziva(b)
	local kamera = workspace.CurrentCamera
	if not korenA or not korenB or not kamera then
		return
	end
	local dlanA, dlanB = PozaPostavy.dlan(a), PozaPostavy.dlan(b)
	local bod = if dlanA and dlanB then (dlanA + dlanB) / 2 else (korenA.Position + korenB.Position) / 2 + Vector3.new(0, 1.7, 0)
	local dalka = (bod - kamera.CFrame.Position).Magnitude
	if dalka > DOHLED then
		return
	end
	Sceny.castice("HighFiveSparks", bod, {
		barva = Sceny.ZLATA, barva2 = Color3.fromHex("FF7AA8"), pocet = 26, velikost = 0.7,
		rychlost = NumberRange.new(9, 16), zivot = NumberRange.new(0.45, 0.8), rozptyl = 180, tiha = 18, brzda = 2,
	})
	Sceny.castice("HighFiveRing", bod, {
		barva = Sceny.BILA, barva2 = Sceny.ZLATA, pocet = 22, velikost = 0.45,
		rychlost = NumberRange.new(13, 14), zivot = NumberRange.new(0.3, 0.4), rozptyl = 0, tiha = 0, kolem = true,
	})
	local kotva = Sceny.kotva(workspace, "HighFiveText", bod + Vector3.new(0, 1.6, 0), 1.6)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(8, 1.7)
	tabule.MaxDistance = 100
	tabule.LightInfluence = 0
	tabule.Parent = kotva
	local napis = Instance.new("TextLabel")
	napis.AnchorPoint = Vector2.new(0.5, 0.5)
	napis.Position = UDim2.fromScale(0.5, 0.5)
	napis.Size = UDim2.fromScale(0.3, 0.3)
	napis.Rotation = -5
	napis.BackgroundTransparency = 1
	napis.FontFace = Sceny.FONT
	napis.TextScaled = true
	napis.TextColor3 = Sceny.ZLATA
	napis.TextStrokeColor3 = Sceny.TMAVA
	napis.TextStrokeTransparency = 0
	napis.Text = T.placli
	napis.Parent = tabule
	TweenService:Create(napis, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(1, 1) }):Play()
	TweenService:Create(tabule, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 1.6, 0) }):Play()
	TweenService:Create(napis, TweenInfo.new(0.35, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	if moje or dalka < 60 then
		Zvuky.hrat("uder", 1.3)
	end
	if moje then
		task.delay(0.1, Zvuky.hrat, "level")
	end
end

local function placnout(a: Model, b: Model, hracA: Player?, hracB: Player?)
	local _, korenA = ziva(a)
	local _, korenB = ziva(b)
	if not korenA or not korenB then
		return
	end
	local ted = os.clock()
	local function zacit(postava: Model, koren: BasePart, hrac: Player?, druhy: BasePart)
		zapsat(postava, {
			druh = "placnuti", hrac = hrac, od = ted, konec = ted + Pravidla.PLACNUTI_TRVA, misto = koren.Position, stoji = false,
			poza = true, stopa = nil, bublina = nil, kam = druhy,
		})
	end
	zacit(a, korenA, hracA, korenB)
	zacit(b, korenB, hracB, korenA)
	-- Zkusebni postava stoji, hrac k ni dojde sam
	if hracA == ja then
		priblizit(a, b, if hracB then 0.5 else 1)
	elseif hracB == ja then
		priblizit(b, a, if hracA then 0.5 else 1)
	end
	task.delay(Pravidla.UDER, function()
		if not a.Parent or not b.Parent then
			return
		end
		plesknout(a, b, hracA == ja or hracB == ja)
		if hracA then
			Partak.zopakovat(hracA, "placnuti", 1.8)
		end
		if hracB then
			Partak.zopakovat(hracB, "placnuti", 1.8)
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- Tlacitko
---------------------------------------------------------------------------------------------------

local function vrstvaVidet(jmeno: string): boolean
	local plocha = ja:FindFirstChildOfClass("PlayerGui")
	local gui = plocha and plocha:FindFirstChild(jmeno)
	return gui ~= nil and gui:IsA("ScreenGui") and gui.Enabled
end

-- Na rozdil od Okna.volno i v pristavu a na trati
local function povoleno(): boolean
	local clovek = ziva(ja.Character)
	local kamera = workspace.CurrentCamera
	return clovek ~= nil and kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom
		and vrstvaVidet("Hud") and not vrstvaVidet("IslandBuilder") and not vrstvaVidet("FightBar") and not vrstvaVidet("BlackwakeCapture")
		and not Okna.jeOtevrene() and not Stavba.poklada()
		and typeof(ja:GetAttribute("PanelVybehu")) ~= "Rect"
end

function Pozdravy.start()
	if not Config.PROTOTYP.POZDRAVY then
		return
	end
	local plocha = ja:WaitForChild("PlayerGui")
	vrstva = Instance.new("ScreenGui")
	vrstva.Name = "GreetingBubbles"
	vrstva.ResetOnSpawn = false
	vrstva.Parent = plocha

	local dalsi = 0
	local vyzvaDo = 0 -- dokud nekdo blizko drzi ruku nahore
	local vyzvaOd: Model? = nil
	local function zdravit(id: string)
		local ted = os.clock()
		local postava = ja.Character
		if ted < dalsi or not postava or not ziva(postava) or not povoleno() then
			return
		end
		dalsi = ted + Pravidla.MEZI
		if id == "petka" then
			vyzvaDo = 0
		end
		ukazat(postava, ja, id)
		Sit.zprava("Pozdravy"):FireServer(id)
	end
	local kolo = KoloPozdravu.postavit(function(id: string)
		Zvuky.hrat("klik")
		zdravit(id)
	end)

	local gui = Instance.new("ScreenGui")
	gui.Name = "GreetingButton"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = plocha
	local tl = Styl.tlacitko(gui, "Greet", 0, 0, 58, 58, Styl.PANEL, 18, "Mavani", 48)
	Styl.podlozka(tl.t)
	tl.t.AnchorPoint = Vector2.new(1, 0)
	tl.t.Visible = false
	tl.napis.Visible = false
	local mera = Instance.new("UIScale")
	mera.Parent = tl.t
	local klavesa = Styl.ram(tl.t, "Key", -7, 38, 24, 24, Styl.BILA, 7)
	klavesa.ZIndex = 3
	Styl.obtah(klavesa, Styl.OKRAJ, 2)
	Styl.text(klavesa, "Text", 0, 0, 24, 23, 17, Styl.INK).Text = "G"
	-- Vyzva k placnuti vlevo od tlacitka, taky jde zmacknout
	local bublina = Instance.new("TextButton")
	bublina.Name = "Invite"
	bublina.AnchorPoint = Vector2.new(1, 0.5)
	bublina.AutomaticSize = Enum.AutomaticSize.X
	bublina.Size = UDim2.fromOffset(0, 44)
	bublina.BackgroundColor3 = Styl.PANEL
	bublina.BorderSizePixel = 0
	bublina.AutoButtonColor = false
	bublina.FontFace = Styl.PISMO
	bublina.TextSize = 19
	bublina.TextColor3 = Styl.TEXT
	bublina.Visible = false
	bublina.Parent = gui
	Styl.zaoblit(bublina, 13)
	Styl.obtah(bublina, Styl.OKRAJ, 2.5)
	Styl.citelny(bublina, 19)
	local kraj = Instance.new("UIPadding")
	kraj.PaddingLeft, kraj.PaddingRight = UDim.new(0, 12), UDim.new(0, 12)
	kraj.Parent = bublina

	local function vyzvaPlati(): boolean
		local od = vyzvaOd
		if not od or os.clock() > vyzvaDo then
			return false
		end
		local _, jeho = ziva(od)
		local _, moje = ziva(ja.Character)
		return jeho ~= nil and moje ~= nil and (jeho.Position - moje.Position).Magnitude < Pravidla.DOSAH_VYZVY + 4
	end
	local function zmacknout()
		if kolo.jeOtevrene() then
			kolo.zavrit()
		elseif povoleno() then
			Zvuky.hrat("klik")
			if vyzvaPlati() then
				zdravit("petka")
			else
				kolo.otevrit()
			end
		end
	end
	tl.t.Activated:Connect(zmacknout)
	bublina.Activated:Connect(zmacknout)

	-- Klavesa G a sipka nahoru na ovladaci (Input Action System). B na ovladaci zavira otevrene kolo.
	local vstupy = Instance.new("InputContext")
	vstupy.Name = "GreetingInput"
	local function akce(rodic: InputContext, jmeno: string, klavesy: { Enum.KeyCode }, funkce: () -> ())
		local a = Instance.new("InputAction")
		a.Name = jmeno
		a.Type = Enum.InputActionType.Bool
		for _, k in klavesy do
			local vazba = Instance.new("InputBinding")
			vazba.Name = k.Name
			vazba.KeyCode = k
			vazba.Parent = a
		end
		a.Pressed:Connect(funkce)
		a.Parent = rodic
	end
	akce(vstupy, "Greet", { Enum.KeyCode.G, Enum.KeyCode.DPadUp }, function()
		-- Pri psani do chatu nic; s vybranou dlazdici patri krizovy ovladac vyberu
		if not UserInputService:GetFocusedTextBox()
			and not (kolo.jeOtevrene() and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad) then
			zmacknout()
		end
	end)
	vstupy.Parent = ReplicatedStorage
	local zavirani = Instance.new("InputContext")
	zavirani.Name = "GreetingWheelInput"
	akce(zavirani, "Close", { Enum.KeyCode.ButtonB }, kolo.zavrit)
	zavirani.Enabled = false
	zavirani.Parent = ReplicatedStorage

	Sit.zprava("Pozdravy").OnClientEvent:Connect(function(z: any)
		if typeof(z) ~= "table" then
			return
		elseif z.akce == "pozdrav" then
			-- Postava, ktera na tomto klientovi neni (streaming), prijde jako nil
			if typeof(z.postava) ~= "Instance" or typeof(z.co) ~= "string" then
				return
			end
			ukazat(z.postava, z.hrac, z.co)
			local _, jeho = ziva(z.postava)
			local _, moje = ziva(ja.Character)
			if z.co == "petka" and jeho and moje and (jeho.Position - moje.Position).Magnitude < Pravidla.DOSAH_VYZVY then
				vyzvaOd, vyzvaDo = z.postava, os.clock() + Pravidla.OKNO - 0.3
				bublina.Text = T.vyzva(if z.hrac then z.hrac.DisplayName else T.zkusebni)
				Styl.poskocit(bublina, 0.4)
			elseif vyzvaOd == z.postava then
				vyzvaDo = 0
			end
		elseif z.akce == "placnuti" and typeof(z.a) == "Instance" and typeof(z.b) == "Instance" then
			if z.a == vyzvaOd or z.b == vyzvaOd then
				vyzvaDo = 0
			end
			placnout(z.a, z.b, z.hracA, z.hracB)
		end
	end)

	while true do
		local v = gui.AbsoluteSize
		local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
		mera.Scale = math.max(m, 0.77) -- na telefonu aspon 44 px
		local smi = povoleno()
		if kolo.jeOtevrene() and not smi then
			kolo.zavrit()
		end
		zavirani.Enabled = kolo.jeOtevrene()
		-- Doma pod ukoly, novinkami a plachtami (sloupec s rozestupem 72), v pristavu pod tlacitky Home a Sails
		local krok = 72 * mera.Scale
		local plachty = plocha:FindFirstChild("SailsButton")
		local jejich = plachty and plachty:FindFirstChild("Sails")
		local x, y = 16 * m, 74 * m + (if jejich and jejich:IsA("GuiObject") and jejich.Visible then 3 else 2) * krok
		if ja:GetAttribute("VPristavu") == true or ja:GetAttribute("OnCourse") == true then
			y = 146 * m
		elseif UserInputService.PreferredInput == Enum.PreferredInput.Touch and y + 58 * mera.Scale > v.Y - 100 then
			-- Vpravo dole je tlacitko skoku: ustoupi o sloupec vlevo a o radu vys
			x += krok
			y -= krok
		end
		tl.t.Position = UDim2.new(1, -x, 0, y)
		-- Novy hrac tlacitko poprve uvidi, az bude koho pozdravit (client/Odemceni); vyzva plati vzdycky
		tl.t.Visible = smi and not kolo.jeOtevrene() and (Odemceni.ma("Pozdravy") or vyzvaPlati())
		klavesa.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		local zve = smi and not kolo.jeOtevrene() and vyzvaPlati()
		bublina.Position = UDim2.new(1, -x - 70 * mera.Scale, 0, y + 29 * mera.Scale)
		bublina.Visible = zve
		tl.t.BackgroundColor3 = if zve then BARVA_VYZVY else BARVA
		local znak = tl.znak
		if znak then
			Obrazky.nastav(znak, if zve then "Petka" else "Mavani")
		end
		tl.t.Rotation = if zve then 9 * math.sin(os.clock() * 12) else 0
		task.wait(if zve then 0.03 else 0.15)
	end
end

return Pozdravy
