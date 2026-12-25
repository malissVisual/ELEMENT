--!strict
-- Hlazeni a prani mazlicku (prototyp, Config.PROTOTYP.PRANI). O prani a odmene rozhoduje Systems/Prani,
-- tady je jen pohled a jedna vyzva u nejblizsiho mazlicka (vlastniho i ciziho, ve vybehu i partaka).
--   hlazeni   postava se skloni a hladi, mazlicek dobehne k ruce, naklani se blahem a leti srdicka
--   svacina   hrac hodi susenku ze stanku u mola (Shared.Stanek); kdyz zadnou nema, dozvi se, kde ji koupit
--   prani     bublina nad hlavou; "Take me along!" je tlacitko, klepnuti mazlicka vezme s hracem
-- Vyzva ma vlastni klavesu F (ovladac Y, na dotyku klepnuti): Roblox ukaze jednu vyzvu na klavesu, takze
-- nikdy neprebije vyzvy na E (krmeni u branky, farma, dvere, uklid). Pohyb mazlicka vede Prochazka a Partak.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Prani)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stanek = require(ReplicatedStorage.Shared.Stanek)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Jmenovky = require(script.Parent.Parent.Jmenovky)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local PraniMazlicka = require(script.Parent.Parent.PraniMazlicka)
local Sceny = require(script.Parent.Parent.Sceny)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local ZivelMazlicka = require(script.Parent.Parent.ZivelMazlicka)
local Partak = require(script.Parent.Partak)
local Prochazka = require(script.Parent.Prochazka)
local VybehPanel = require(script.Parent.VybehPanel)
local Zvuky = require(script.Parent.Zvuky)

local Prani = {}

local PREHLED = 0.15
local PARTAK_ZNOVU = 120 -- partak je porad po ruce: po pohlazeni se vyzva bez prani na chvili schova
local RUZOVA = Color3.fromRGB(255, 118, 156)

type Bublina = { gui: BillboardGui, id: number, druh: Pravidla.DruhPrani, vlna: Tween }
type Cil = { majitel: Player, id: number, partak: boolean, misto: Vector3, akce: string, jmeno: string }
type Hladi = { od: number, konec: number, kam: Vector3 }

local ja = Players.LocalPlayer
local bubliny: { [Player]: Bublina } = {}
local cil: Cil? = nil
local hladimDo = 0
local hlazen: { [string]: number } = {} -- kdy jsem naposled hladil ktereho partaka
local ciziVyzvy: { [ProximityPrompt]: boolean } = {}
local hladici: { [Model]: Hladi } = {} -- postavy, ktere prave hladi
local krokPaze: RBXScriptConnection? = nil

---------------------------------------------------------------------------------------------------
-- Kde mazlicek je
---------------------------------------------------------------------------------------------------

local function vybehovy(majitel: Player, id: number): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(majitel:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	if obsah then
		for _, slozka in obsah:GetChildren() do
			if string.sub(slozka.Name, 1, 8) == "Habitat_" then
				local tvor = slozka:FindFirstChild("Tvor_" .. id)
				if tvor and tvor:IsA("Model") then
					return tvor
				end
			end
		end
	end
	return nil
end

-- Model mazlicka, jeho hlava a jestli je to partak
local function najit(majitel: Player, id: number): (Model?, BasePart?, boolean)
	if majitel:GetAttribute("PartakId") == id then
		local model, hlava = Partak.kde(majitel)
		return model, hlava, true
	end
	local model = vybehovy(majitel, id)
	local vzhled = model and model:FindFirstChild("Vzhled")
	local hlava = vzhled and vzhled:FindFirstChild("Head")
	return model, if hlava and hlava:IsA("BasePart") then hlava else nil, false
end

---------------------------------------------------------------------------------------------------
-- Srdicka, napisy a ruka
---------------------------------------------------------------------------------------------------

local function srdicka(misto: Vector3, pocet: number)
	local kotva = Sceny.kotva(workspace, "PetHearts", misto, 1.9)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(5, 5)
	tabule.SizeOffset = Vector2.new(0, 0.42)
	tabule.MaxDistance = 90
	tabule.Parent = kotva
	for i = 1, pocet do
		local x = 0.5 + (if pocet > 1 then ((i - 1) / (pocet - 1) - 0.5) * 0.7 else 0) + (math.random() - 0.5) * 0.12
		local velke = 0.17 + math.random() * 0.1
		local s = Instance.new("TextLabel")
		s.BackgroundTransparency = 1
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.fromScale(0.5 + (x - 0.5) * 0.35, 0.92)
		s.Size = UDim2.fromScale(0.02, 0.02)
		s.Rotation = (math.random() - 0.5) * 40
		s.TextScaled = true
		s.Text = "❤️"
		s.Parent = tabule
		local za = (i - 1) * 0.09
		TweenService:Create(s, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, za), { Size = UDim2.fromScale(velke, velke) }):Play()
		TweenService:Create(s, TweenInfo.new(1.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, za), {
			Position = UDim2.fromScale(x, 0.12 + math.random() * 0.3),
			Rotation = (math.random() - 0.5) * 50,
		}):Play()
		TweenService:Create(s, TweenInfo.new(0.4, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, za + 0.85), { TextTransparency = 1 }):Play()
	end
end

local function napis(misto: Vector3, text: string, sirka: number?)
	local kotva = Sceny.kotva(workspace, "PetReward", misto, 2)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(sirka or 7, if sirka then 1.5 else 0.95)
	tabule.MaxDistance = 90
	tabule.Parent = kotva
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = Sceny.FONT
	t.TextScaled = true
	t.TextColor3 = Sceny.ZLATA
	t.TextStrokeColor3 = Sceny.TMAVA
	t.TextStrokeTransparency = 0.15
	t.Text = text
	t.Parent = tabule
	TweenService:Create(tabule, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffset = Vector3.new(0, 2.2, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 1.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

-- Susenka preleti obloukem k cili (z pultu do ruky, z ruky k puse mazlicka)
local LET = 0.55
local function hodSusenku(odkud: Vector3, kam: BasePart)
	local model = Instance.new("Model")
	model.Name = "Snack"
	Stanek.susenka(model, CFrame.new(odkud), 1.1)
	model.WorldPivot = CFrame.new(odkud)
	model.Parent = workspace
	local od = os.clock()
	while model.Parent and kam:IsDescendantOf(workspace) and os.clock() - od < LET do
		local u = (os.clock() - od) / LET
		local misto = odkud:Lerp(kam.Position, u) + Vector3.new(0, math.sin(u * math.pi) * 2.2, 0)
		model:PivotTo(CFrame.new(misto) * CFrame.Angles(u * 6, u * 4, 0))
		RunService.PreRender:Wait()
	end
	model:Destroy()
end

local function svacin(): number
	return tonumber(ja:GetAttribute("Svaciny")) or 0
end

-- Kloub postavy (Motor6D, nebo AnimationConstraint u novejsich postav) o kus blize k poze
local function kloub(postava: Model, dil: string, jmeno: string, poza: CFrame, vaha: number)
	local cast = postava:FindFirstChild(dil)
	local k = cast and cast:FindFirstChild(jmeno)
	if k and (k:IsA("Motor6D") or k:IsA("AnimationConstraint")) then
		k.Transform = k.Transform:Lerp(poza, vaha)
	end
end

-- Pred fyzikou: animace uz klouby nastavila, na dobu hlazeni je prepiseme. Bezi jen, kdyz nekdo hladi.
local function hybatPazi()
	local ted = os.clock()
	for postava, h in hladici do
		local clovek = postava:FindFirstChildOfClass("Humanoid")
		if not postava.Parent or not clovek or ted >= h.konec then
			hladici[postava] = nil
			continue
		end
		if clovek.MoveDirection.Magnitude > 0.1 then
			h.konec = math.min(h.konec, ted + 0.15) -- odchazi
		end
		local vaha = Sceny.hladce(math.min((ted - h.od) / 0.25, (h.konec - ted) / 0.25))
		local tah = math.sin((ted - h.od) * 7.5)
		if postava:FindFirstChild("UpperTorso") then
			kloub(postava, "UpperTorso", "Waist", CFrame.Angles(math.rad(-30), math.rad(8), 0), vaha)
			kloub(postava, "RightUpperArm", "RightShoulder", CFrame.Angles(math.rad(58 + 13 * tah), 0, math.rad(-8)), vaha)
			kloub(postava, "RightLowerArm", "RightElbow", CFrame.Angles(math.rad(16 - 12 * tah), 0, 0), vaha)
		else
			kloub(postava, "Torso", "Right Shoulder", CFrame.Angles(0, 0, math.rad(58 + 13 * tah)), vaha)
		end
		-- Vlastni postava se k mazlickovi otoci; ostatni otaci jejich klient
		local koren = postava:FindFirstChild("HumanoidRootPart")
		if postava == ja.Character and koren and koren:IsA("BasePart") and clovek.MoveDirection.Magnitude < 0.1 and not clovek.Sit then
			local smer = (h.kam - koren.Position) * Vector3.new(1, 0, 1)
			if smer.Magnitude > 0.6 then
				koren.CFrame = koren.CFrame:Lerp(CFrame.lookAt(koren.Position, koren.Position + smer), 0.2)
			end
		end
	end
	if next(hladici) == nil and krokPaze then
		krokPaze:Disconnect()
		krokPaze = nil
	end
end

local function ukazatHlazeni(kdo: Player, majitel: Player, id: number)
	local postava = kdo.Character
	local model, hlava, partak = najit(majitel, id)
	local kamera = workspace.CurrentCamera
	if not postava or not model or not hlava or not kamera or (hlava.Position - kamera.CFrame.Position).Magnitude > 110 then
		return
	end
	local ted = os.clock()
	if partak then
		Partak.pritulit(majitel, postava, Pravidla.HLADIT_TRVA)
		Pohyb.naladit(model, "mazli", Pravidla.HLADIT_TRVA)
	else
		Prochazka.pritulit(model, postava, Pravidla.HLADIT_TRVA)
	end
	Pohyb.naladit(model, "radost", 0.9, Pravidla.HLADIT_TRVA)
	hladici[postava] = { od = ted, konec = ted + Pravidla.HLADIT_TRVA, kam = hlava.Position }
	if not krokPaze then
		krokPaze = RunService.PreSimulation:Connect(hybatPazi)
	end
	if kdo == ja then
		Zvuky.hrat("krmeni")
	end
	task.delay(0.45, function()
		if hlava:IsDescendantOf(workspace) then
			srdicka(hlava.Position + Vector3.new(0, hlava.Size.Y / 2, 0), 4)
		end
	end)
end

local function oslavit(majitel: Player, id: number, text: string)
	local model, hlava, partak = najit(majitel, id)
	if not model or not hlava then
		return
	end
	local misto = hlava.Position + Vector3.new(0, hlava.Size.Y / 2, 0)
	if partak then
		Partak.zaraduj(majitel, 1.6)
	else
		Prochazka.oslava(model:GetPivot().Position, 1, 1.6)
		local zivel = ZivelMazlicka.zivel(model)
		if zivel then
			ZivelMazlicka.efekt(model, zivel)
		end
	end
	srdicka(misto, 6)
	Sceny.castice("PetWish", misto, {
		barva = RUZOVA, barva2 = Sceny.ZLATA, pocet = 18, velikost = 0.5,
		rychlost = NumberRange.new(5, 9), zivot = NumberRange.new(0.6, 1), rozptyl = 70, tiha = 14,
	})
	if majitel == ja then
		napis(misto + Vector3.new(0, 1.4, 0), text)
		Zvuky.hrat("level")
	end
end

---------------------------------------------------------------------------------------------------
-- Bubliny
---------------------------------------------------------------------------------------------------

local function novaBublina(moje: boolean, id: number, druh: Pravidla.DruhPrani, rodic: Instance): Bublina
	local vzit = moje and druh == "vzit"
	local sirka = if vzit then 186 elseif moje then 144 else 54
	local g = Instance.new("BillboardGui")
	g.Name = "PetWish"
	g:AddTag(Jmenovky.PREDNOST)
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Size = UDim2.fromOffset(sirka + 8, 72)
	g.SizeOffset = Vector2.new(0, 0.5) -- spodkem u hlavy
	g.AlwaysOnTop = moje -- vlastni prani najde hrac i za budovou
	g.MaxDistance = 60 -- zdalky hrace nevola
	g.LightInfluence = 0
	g.ResetOnSpawn = false
	g.Enabled = false
	-- Tecky vedou od hlavy k mraku
	for i, velka in { 12, 7 } do
		local tecka = Styl.ram(g, "Dot", (sirka + 8) / 2 - velka / 2 + (i - 1) * 4, if i == 1 then 50 else 63, velka, velka, Styl.BILA, velka)
		Styl.obtah(tecka, Styl.OKRAJ, 2)
	end
	local mrak = Styl.ram(g, "Cloud", 4, 3, sirka, 46, Styl.BILA, 18)
	Styl.stin(mrak)
	Styl.obtah(mrak, Styl.OKRAJ, 3)
	Styl.nastred(mrak)
	Obrazky.ikona(mrak, PraniMazlicka.IKONY[druh], UDim2.fromOffset(27, 23), 34)
	if moje then
		local t = Styl.text(mrak, "Caption", 48, 7, sirka - 56, 32, 18, Styl.INK, Enum.TextXAlignment.Left)
		t.Text = Texty.PRANI[druh]
	end
	if vzit then
		g.Active = true
		local b = Instance.new("TextButton")
		b.Name = "TakeAlong"
		b.BackgroundTransparency = 1
		b.Text = ""
		b.Size = UDim2.fromScale(1, 1)
		b.ZIndex = 5
		b.Parent = mrak
		b.Activated:Connect(function()
			Zvuky.hrat("klik")
			Styl.poskocit(mrak, 0.8)
			Partak.zvolit(id)
		end)
	end
	Styl.poskocit(mrak, 0.2)
	g.Parent = rodic
	local vlna = TweenService:Create(g, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffset = Vector3.new(0, 0.35, 0) })
	vlna:Play()
	return { gui = g, id = id, druh = druh, vlna = vlna }
end

local function zrusitBublinu(hrac: Player)
	local b = bubliny[hrac]
	if b then
		bubliny[hrac] = nil
		b.vlna:Cancel()
		b.gui:Destroy()
	end
end

local function srovnatBubliny(rodic: Instance, videt: boolean)
	for _, hrac in Players:GetPlayers() do
		local id, druh = Pravidla.precist(hrac:GetAttribute("Prani"))
		local b = bubliny[hrac]
		if b and (b.id ~= id or b.druh ~= druh) then
			zrusitBublinu(hrac)
			b = nil
		end
		if not id or not druh then
			continue
		end
		local model, hlava = najit(hrac, id)
		local moje = hrac == ja
		if not b and model then
			b = novaBublina(moje, id, druh, rodic)
			bubliny[hrac] = b
		end
		if not b then
			continue
		end
		local g = b.gui
		if g.Adornee ~= hlava then
			g.Adornee = hlava
			local jmeno = hlava and hlava:FindFirstChildOfClass("BillboardGui")
			g.StudsOffsetWorldSpace = Vector3.new(0, if jmeno then jmeno.StudsOffset.Y + 0.6 else 2, 0)
		end
		local kreslit = videt and hlava ~= nil
		if g.Enabled ~= kreslit then
			g.Enabled = kreslit
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Vyzva
---------------------------------------------------------------------------------------------------

-- Hrac chodi po svete: zadne okno, stavba ani scena s vlastni kamerou
local function povoleno(): boolean
	if Stavba.poklada() or Okna.jeOtevrene() or VybehPanel.jeOtevreny() or ja:GetAttribute("OnCourse") == true then
		return false
	end
	local playerGui = ja:FindFirstChildOfClass("PlayerGui")
	local hud = playerGui and playerGui:FindFirstChild("Hud")
	if not hud or not hud:IsA("ScreenGui") or not hud.Enabled then
		return false
	end
	local kamera = workspace.CurrentCamera
	return kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom
end

local function jinaVyzva(): boolean
	for vyzva in ciziVyzvy do
		if vyzva.Enabled and vyzva:IsDescendantOf(game) then
			return true
		end
		ciziVyzvy[vyzva] = nil
	end
	return false
end

local function jmenoDruhu(id: unknown): string
	local druh = if typeof(id) == "string" then Druhy.najit(id) else nil
	return if druh then druh.jmeno else ""
end

local function vybratCil(): Cil?
	local postava = ja.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not clovek or clovek.Health <= 0 or clovek.Sit then
		return nil
	end
	local kde = postava:GetPivot().Position
	local praniId, praniDruh = Pravidla.precist(ja:GetAttribute("Prani"))
	local muj = ja:GetAttribute("PartakId")
	local prosiPartak = praniId ~= nil and praniId == muj
	local akce = if praniDruh == nil then "pohladit" else praniDruh

	local pan, mistoPartaka = Partak.kPohlazeni(kde, Pravidla.DOSAH, prosiPartak)
	local partak: Cil? = nil
	if pan and mistoPartaka then
		local id = pan:GetAttribute("PartakId")
		if typeof(id) == "number" then
			local jmeno = jmenoDruhu(pan:GetAttribute("PartakDruh"))
			partak = {
				majitel = pan, id = id, partak = true, misto = mistoPartaka,
				akce = if pan == ja and prosiPartak then akce else "pohladit",
				jmeno = if pan == ja then jmeno else Texty.PRANI.cizi(pan.DisplayName, jmeno),
			}
			if pan == ja and prosiPartak then
				return partak
			end
		end
	end
	local model = Prochazka.kPohlazeni(kde, Pravidla.DOSAH, if praniId and not prosiPartak then vybehovy(ja, praniId) else nil)
	local ostrov = model and model.Parent and model.Parent.Parent and model.Parent.Parent.Parent
	local vlastnik = ostrov and ostrov:GetAttribute("VlastnikId")
	local majitel = if typeof(vlastnik) == "number" then Players:GetPlayerByUserId(vlastnik) else nil
	local id = model and tonumber(string.sub(model.Name, 6))
	if model and majitel and id then
		local vzhled = model:FindFirstChild("Vzhled")
		local jmeno = jmenoDruhu(vzhled and vzhled:GetAttribute("Druh"))
		return {
			majitel = majitel, id = id, partak = false, misto = model:GetPivot().Position,
			akce = if majitel == ja and praniId == id then akce else "pohladit",
			jmeno = if majitel == ja then jmeno else Texty.PRANI.cizi(majitel.DisplayName, jmeno),
		}
	end
	-- Partak bez prani: jen kdyz nic jineho neni po ruce a hrac ho uz chvili nehladil
	if partak and os.clock() - (hlazen[`{partak.majitel.UserId}:{partak.id}`] or -PARTAK_ZNOVU) >= PARTAK_ZNOVU and not jinaVyzva() then
		return partak
	end
	return nil
end

local function pohladit(c: Cil)
	local ted = os.clock()
	if ted < hladimDo then
		return
	end
	hladimDo = ted + Pravidla.HLADIT_TRVA
	if c.partak then
		hlazen[`{c.majitel.UserId}:{c.id}`] = ted
	end
	Sit.zprava("Prani"):FireServer(c.majitel.UserId, c.id)
	ukazatHlazeni(ja, c.majitel, c.id)
end

local function provest(c: Cil)
	if c.akce == "svacina" then
		hladimDo = os.clock() + 1.8
		if svacin() > 0 then
			Sit.zprava("Prani"):FireServer(ja.UserId, c.id, "svacina")
		else
			local _, hlava = najit(ja, c.id)
			if hlava then
				napis(hlava.Position + Vector3.new(0, 2.4, 0), Texty.PRANI.kdeKoupit, 17)
			end
			Zvuky.hrat("klik")
		end
	elseif c.akce == "trik" then
		Partak.predved()
	elseif c.akce == "vzit" then
		Partak.zvolit(c.id)
	else
		pohladit(c)
	end
end

function Prani.start()
	if not Config.PROTOTYP.PRANI then
		return
	end
	local playerGui = ja:WaitForChild("PlayerGui")
	local kotva = Sceny.kotva(workspace, "PetSpot", Vector3.zero)
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "PetPrompt"
	vyzva.KeyboardKeyCode = Enum.KeyCode.F
	vyzva.GamepadKeyCode = Enum.KeyCode.ButtonY
	vyzva.HoldDuration = 0
	vyzva.MaxActivationDistance = Pravidla.DOSAH + 12 -- dosah hlida vybratCil
	vyzva.RequiresLineOfSight = false
	vyzva.UIOffset = Vector2.new(0, 104) -- pod mazlickem, at nezakryva jeho ani bublinu
	vyzva.Enabled = false
	vyzva.Parent = kotva
	vyzva.Triggered:Connect(function()
		if cil and povoleno() then
			provest(cil)
		end
	end)
	ProximityPromptService.PromptShown:Connect(function(p: ProximityPrompt)
		if p ~= vyzva and p.Name ~= "Trim" then -- sekani porostu ma jinou klavesu a hlazeni neprekazi
			ciziVyzvy[p] = true
		end
	end)
	ProximityPromptService.PromptHidden:Connect(function(p: ProximityPrompt)
		ciziVyzvy[p] = nil
	end)

	-- Klepnuti na vlastniho partaka splni jeho prani; bez prani dela trik jako driv
	Partak.klepnutim(function(): boolean
		local id, druh = Pravidla.precist(ja:GetAttribute("Prani"))
		if not id or id ~= ja:GetAttribute("PartakId") or (druh ~= "pohladit" and druh ~= "svacina") then
			return false
		end
		provest({ majitel = ja, id = id, partak = true, misto = Vector3.zero, akce = druh, jmeno = "" })
		return true
	end)

	Sit.zprava("Prani").OnClientEvent:Connect(function(z: any)
		if typeof(z) ~= "table" then
			return
		end
		local majitel = Players:GetPlayerByUserId(z.majitel)
		if not majitel then
			return
		end
		if z.akce == "koupeno" then
			napis(z.misto + Vector3.new(0, 2.6, 0), Texty.PRANI.koupeno)
			Zvuky.hrat("zlato", 1)
			local koren = ja.Character and ja.Character.PrimaryPart
			if koren then
				task.spawn(hodSusenku, z.misto + Vector3.new(0, 1.8, 0), koren)
			end
		elseif z.akce == "plno" or z.akce == "malo" then
			napis(z.misto + Vector3.new(0, 2.6, 0), if z.akce == "plno" then Texty.PRANI.plno else Texty.PRANI.malo(z.chybi), 9)
			Zvuky.hrat("klik")
		elseif z.akce == "hladi" then
			local kdo = Players:GetPlayerByUserId(z.kdo)
			if kdo and kdo ~= ja then
				ukazatHlazeni(kdo, majitel, z.tvor)
			end
			if z.zlato > 0 and (kdo == ja or majitel == ja) then
				task.delay(0.9, function()
					local _, hlava = najit(majitel, z.tvor)
					if hlava then
						napis(hlava.Position + Vector3.new(0, 1.6, 0), Texty.PRANI.odmena(0, z.zlato))
					end
				end)
			end
		elseif z.akce == "splneno" then
			if z.druh == "svacina" then
				local _, hlava = najit(majitel, z.tvor)
				local ruka = majitel.Character and majitel.Character:GetPivot().Position
				if hlava and ruka then
					task.spawn(hodSusenku, ruka + Vector3.new(0, 1, 0), hlava)
				end
			end
			-- Radost az po pohlazeni nebo po soustu, at se pohyby neprekryji
			task.delay(if z.druh == "svacina" then LET + 0.1 elseif z.druh == "pohladit" then Pravidla.HLADIT_TRVA else 1, function()
				if majitel.Parent then
					oslavit(majitel, z.tvor, Texty.PRANI.odmena(z.jidlo, z.zlato))
				end
			end)
		end
	end)

	Players.PlayerRemoving:Connect(zrusitBublinu)

	while true do
		task.wait(PREHLED)
		local smi = povoleno()
		local kamera = workspace.CurrentCamera
		srovnatBubliny(playerGui, kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom and not Stavba.poklada())
		local novy = if smi and os.clock() >= hladimDo then vybratCil() else nil
		cil = novy
		if novy then
			if (kotva.Position - novy.misto).Magnitude > 0.4 then
				kotva.Position = novy.misto
			end
			local text = Texty.PRANI[if novy.akce == "pohladit" then "hladit" elseif novy.akce == "svacina" then (if svacin() > 0 then "nakrmit" else "shanet") elseif novy.akce == "vzit" then "vzitSebou" else "tancovat"]
			if vyzva.ActionText ~= text then
				vyzva.ActionText = text
			end
			if vyzva.ObjectText ~= novy.jmeno then
				vyzva.ObjectText = novy.jmeno
			end
		end
		if vyzva.Enabled ~= (novy ~= nil) then
			vyzva.Enabled = novy ~= nil
		end
	end
end

return Prani
