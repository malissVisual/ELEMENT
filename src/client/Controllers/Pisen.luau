--!strict
-- Plachty, navstevy, poslech stare i nove vlajky a natoceni kamery po plavbe.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Obrazky = require(script.Parent.Parent.Obrazky)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Pisen = {}

local hrac = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local MODRA = Color3.fromRGB(23, 57, 80)
local KORAL = Color3.fromRGB(237, 101, 75)
local KERAMIKA = Color3.fromRGB(246, 232, 198)
local MED = Color3.fromRGB(57, 142, 137)
local TMAVA_MODRA = Color3.fromRGB(38, 78, 104)

-- Zvuky z knihovny Roblox (Pro Sound Effects). Hlas 1 = vedouci, 2 = druhy hrac, 3 = vodni kolo, 0 = spatna deska.
local HLASY: { [number]: { zvuk: string, hlasitost: number } } = {
	[0] = { zvuk = "rbxassetid://9120914507", hlasitost = 0.25 },
	[1] = { zvuk = "rbxassetid://9120223923", hlasitost = 0.8 },
	[2] = { zvuk = "rbxassetid://9120223935", hlasitost = 0.8 },
	[3] = { zvuk = "rbxassetid://9120914507", hlasitost = 0.7 },
}

local function zaoblit(prvek: GuiObject, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = prvek
end

-- Vetsi plocha pro prst: neviditelne pruhy nad a pod tlacitkem (a po stranach), ktere delaji totez.
-- Na iPhonu 16 ma plocha meritko asi 0,66: tlacitko vysoke 36 meri na obrazovce 23 px, s pruhy 40.
local function proPrst(tlacitko: GuiButton, akce: () -> (), nahore: number, dole: number, strany: number)
	local function pruh(jmeno: string, pozice: UDim2, velikost: UDim2)
		local p = Instance.new("TextButton")
		p.Name = jmeno
		p.Text = ""
		p.BackgroundTransparency = 1
		p.AutoButtonColor = false
		p.Position = pozice
		p.Size = velikost
		p.ZIndex = tlacitko.ZIndex
		p.Parent = tlacitko
		p.Activated:Connect(akce)
	end
	if nahore > 0 then
		pruh("Dotyk1", UDim2.new(0, -strany, 0, -nahore), UDim2.new(1, 2 * strany, 0, nahore))
	end
	if dole > 0 then
		pruh("Dotyk2", UDim2.new(0, -strany, 1, 0), UDim2.new(1, 2 * strany, 0, dole))
	end
	if strany > 0 then
		pruh("Dotyk3", UDim2.new(0, -strany, 0, 0), UDim2.new(0, strany, 1, 0))
		pruh("Dotyk4", UDim2.new(1, 0, 0, 0), UDim2.new(0, strany, 1, 0))
	end
end

-- Plocha pres celou obrazovku se stejnym meritkem, jake ma HUD
local function plochaVMeritku(gui: ScreenGui, poZmene: ((sirka: number) -> ())?): Frame
	local plocha = Instance.new("Frame")
	plocha.BackgroundTransparency = 1
	plocha.Parent = gui
	local meritko = Instance.new("UIScale")
	meritko.Parent = plocha
	local function prizpusobit()
		local velikost = gui.AbsoluteSize
		local pomer = math.clamp(math.min(velikost.X / 790, velikost.Y / 500), 0.25, 1)
		meritko.Scale = pomer
		plocha.Size = UDim2.fromOffset(velikost.X / pomer, velikost.Y / pomer)
		if poZmene then
			poZmene(velikost.X / pomer)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit)
	prizpusobit()
	return plocha
end

-- Okno Sails: vsech 36 melodii po strankach podle prvniho znaku.
-- Dohranou melodii jde dat na vlajku, chybejici oznacit jako pristi cil.
local function postavitPlachty(rodic: Instance, plochaHudu: Frame)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Sails"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.Parent = rodic
	local plocha = plochaVMeritku(gui)

	local otevrit = Instance.new("TextButton")
	otevrit.Name = "Sails"
	otevrit.AnchorPoint = Vector2.new(1, 0)
	otevrit.Position = UDim2.new(1, -16, 0, 70)
	otevrit.Size = UDim2.fromOffset(150, 36)
	otevrit.BackgroundColor3 = MODRA
	otevrit.FontFace = FONT
	otevrit.TextSize = 17
	otevrit.TextColor3 = KERAMIKA
	otevrit.Parent = plochaHudu
	zaoblit(otevrit, 12)
	Obrazky.vedle(otevrit, "Plachty", 24)

	local okno = Instance.new("Frame")
	okno.Name = "Window"
	okno.AnchorPoint = Vector2.new(0.5, 0.5)
	okno.Position = UDim2.fromScale(0.5, 0.5)
	okno.Size = UDim2.fromOffset(548, 372)
	okno.BackgroundColor3 = MODRA
	okno.Visible = false
	okno.Parent = plocha
	zaoblit(okno, 18)

	local nadpis = Instance.new("TextLabel")
	nadpis.BackgroundTransparency = 1
	nadpis.Position = UDim2.fromOffset(20, 10)
	nadpis.Size = UDim2.fromOffset(300, 36)
	nadpis.FontFace = FONT
	nadpis.TextSize = 26
	nadpis.TextColor3 = KERAMIKA
	nadpis.TextXAlignment = Enum.TextXAlignment.Left
	nadpis.Parent = okno

	local zavrit = Instance.new("TextButton")
	zavrit.Name = "Close"
	zavrit.AnchorPoint = Vector2.new(1, 0)
	zavrit.Position = UDim2.new(1, -12, 0, 10)
	zavrit.Size = UDim2.fromOffset(44, 40)
	zavrit.BackgroundColor3 = KORAL
	zavrit.FontFace = FONT
	zavrit.TextSize = 22
	zavrit.TextColor3 = Color3.new(1, 1, 1)
	zavrit.Text = "X"
	zavrit.Parent = okno
	zaoblit(zavrit, 12)

	local rada = Instance.new("TextLabel")
	rada.BackgroundTransparency = 1
	rada.Position = UDim2.new(0, 20, 1, -40)
	rada.Size = UDim2.new(1, -40, 0, 32)
	rada.FontFace = FONT
	rada.TextSize = 14
	rada.TextWrapped = true
	rada.TextColor3 = KERAMIKA
	rada.Text = Texty.PLACHTY_NAPOVEDA
	rada.Parent = okno

	local vsechny = Molo.vsechny()
	local stranka = Molo.DESKY[1].id
	local zalozky: { [string]: TextButton } = {}
	local bunky: { TextButton } = {}
	local stitky: { TextLabel } = {}
	local obrysy: { UIStroke } = {}
	local klice: { string } = {}
	local prekreslit: () -> ()

	for i, deska in Molo.DESKY do
		local zalozka = Instance.new("TextButton")
		zalozka.Name = "Tab_" .. deska.id
		zalozka.Position = UDim2.fromOffset(20 + (i - 1) * 128, 56)
		zalozka.Size = UDim2.fromOffset(120, 40)
		zalozka.FontFace = FONT
		zalozka.TextSize = 18
		zalozka.TextColor3 = Color3.new(1, 1, 1)
		zalozka.Parent = okno
		zaoblit(zalozka, 10)
		zalozka.Activated:Connect(function()
			stranka = deska.id
			prekreslit()
		end)
		zalozky[deska.id] = zalozka
	end
	for i = 1, 9 do
		local bunka = Instance.new("TextButton")
		bunka.Name = "Cell_" .. i
		bunka.Position = UDim2.fromOffset(20 + ((i - 1) % 3) * 172, 108 + math.floor((i - 1) / 3) * 72)
		bunka.Size = UDim2.fromOffset(164, 64)
		bunka.FontFace = FONT
		bunka.TextSize = 26
		bunka.TextColor3 = MODRA
		bunka.Parent = okno
		zaoblit(bunka, 12)
		local obrys = Instance.new("UIStroke")
		obrys.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		obrys.Thickness = 4
		obrys.Parent = bunka
		local stitek = Instance.new("TextLabel")
		stitek.BackgroundTransparency = 1
		stitek.AnchorPoint = Vector2.new(1, 1)
		stitek.Position = UDim2.new(1, -6, 1, -1)
		stitek.Size = UDim2.fromOffset(80, 16)
		stitek.FontFace = FONT
		stitek.TextSize = 12
		stitek.TextXAlignment = Enum.TextXAlignment.Right
		stitek.Parent = bunka
		bunka.Activated:Connect(function()
			local klic = klice[i]
			if not klic then
				return
			end
			local mam = string.split(tostring(hrac:GetAttribute("Melodie") or ""), ";")
			Sit.zprava("Plachta"):FireServer(if table.find(mam, klic) then "vzor" else "cil", klic)
		end)
		bunky[i], stitky[i], obrysy[i] = bunka, stitek, obrys
	end

	prekreslit = function()
		local mam = string.split(tostring(hrac:GetAttribute("Melodie") or ""), ";")
		if mam[1] == "" then
			mam = {}
		end
		local vzor = hrac:GetAttribute("Vzor")
		local cil = hrac:GetAttribute("Cil")
		otevrit.Text = Texty.plachty(#mam, #vsechny)
		otevrit.Visible = #mam > 0 or hrac:GetAttribute("VPristavu") == true
		nadpis.Text = Texty.plachty(#mam, #vsechny)
		for _, deska in Molo.DESKY do
			local pocet = 0
			for _, klic in mam do
				if string.split(klic, "-")[1] == deska.id then
					pocet += 1
				end
			end
			local zalozka = zalozky[deska.id]
			zalozka.Text = `{deska.znak} {pocet}/9`
			zalozka.BackgroundColor3 = if deska.id == stranka then MED else TMAVA_MODRA
		end
		local i = 0
		for _, klic in vsechny do
			local znaky = Molo.rada(klic)
			if not znaky or znaky[1] ~= stranka then
				continue
			end
			i += 1
			local bunka = bunky[i]
			if not bunka then
				break
			end
			local moje = table.find(mam, klic) ~= nil
			klice[i] = klic
			bunka.Text = Molo.znaky(znaky)
			bunka.BackgroundColor3 = if moje then KERAMIKA else TMAVA_MODRA
			bunka.TextTransparency = if moje then 0 else 0.6
			obrysy[i].Enabled = klic == vzor or klic == cil
			obrysy[i].Color = if klic == vzor then KORAL else MED
			stitky[i].Text = if klic == vzor then Texty.PLACHTA_VLAJE elseif klic == cil then Texty.PLACHTA_CIL else ""
			stitky[i].TextColor3 = if klic == vzor then KORAL else KERAMIKA
		end
	end

	local function prepnout()
		okno.Visible = not okno.Visible
		prekreslit()
	end
	local function schovat()
		okno.Visible = false
	end
	otevrit.Activated:Connect(prepnout)
	zavrit.Activated:Connect(schovat)
	proPrst(otevrit, prepnout, 0, 28, 0) -- nad nim je tlacitko Harbor, plocha roste dolu
	proPrst(zavrit, schovat, 10, 0, 10) -- pod krizkem zacinaji zalozky
	for _, atribut in { "Melodie", "Vzor", "Cil", "VPristavu" } do
		hrac:GetAttributeChangedSignal(atribut):Connect(prekreslit)
	end
	prekreslit()
end

function Pisen.start()
	local pristav = workspace:WaitForChild("Harbor") :: Model

	local gui = Instance.new("ScreenGui")
	gui.Name = "Harbor"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1 -- pod okny HUDu
	gui.Parent = hrac:WaitForChild("PlayerGui")
	local plocha = plochaVMeritku(gui)
	postavitPlachty(gui.Parent :: Instance, plocha)

	-- Tony: jeden prehravac na hlas, vyska podle desky
	local vystup = Instance.new("AudioDeviceOutput")
	vystup.Parent = gui
	local prehravace: { [number]: AudioPlayer } = {}
	for hlas, popis in HLASY do
		local prehravac = Instance.new("AudioPlayer")
		prehravac.Asset = popis.zvuk
		prehravac.Volume = popis.hlasitost
		prehravac.Parent = gui
		local drat = Instance.new("Wire")
		drat.SourceInstance = prehravac
		drat.TargetInstance = vystup
		drat.Parent = prehravac
		prehravace[hlas] = prehravac
	end
	-- Vyzvy u clunu (navsteva) a u vlajky (poslech): jedno tlacitko nad menu ve stylu hry.
	-- Klavesa nebo ovladac spusti stejnou vyzvu pres ProximityPrompt (styl Custom, kreslime ji sami).
	local akce = Instance.new("TextButton")
	akce.Name = "Prompt"
	akce.AnchorPoint = Vector2.new(0.5, 1)
	akce.Position = UDim2.new(0.5, 0, 1, -104)
	akce.Size = UDim2.fromOffset(330, 50)
	akce.BackgroundColor3 = KORAL
	akce.FontFace = FONT
	akce.TextSize = 21
	akce.TextColor3 = Color3.new(1, 1, 1)
	akce.Visible = false
	akce.Parent = plocha
	zaoblit(akce, 14)

	-- Prehrat melodii majitele vlajky (jen mne, server o tom nevi)
	local hrajeUkazka = false
	local function zahrat(klic: string)
		local znaky = Molo.rada(klic)
		local prehravac = prehravace[1]
		if not znaky or not prehravac or hrajeUkazka then
			return
		end
		hrajeUkazka = true
		for _, id in znaky do
			local deska = Molo.deska(id)
			if deska then
				prehravac.PlaybackSpeed = deska.ton
				prehravac.TimePosition = 0
				prehravac:Play()
			end
			task.wait(0.55)
		end
		hrajeUkazka = false
	end

	-- Majitel clunu nebo vlajky podle modelu, ve kterem vyzva je
	local function majitel(prompt: ProximityPrompt): Player?
		local model = prompt.Parent and prompt.Parent.Parent
		if not model then
			return nil
		end
		-- Zaporne id maji hraci v mistnim testu Studia se dvema klienty (-1, -2): bez nej vyzva psala
		-- "Visit ?'s island" i u vlastniho clunu a navsteva tlacitkem neodesla zpravu
		local id = tonumber(string.match(model.Name, "^Boat_(%-?%d+)$"))
		if not id then
			-- vlajka doma: Ostrov_<n>.Obsah.Dock, vlastnik je v atributu modelu ostrova
			local ostrov = model.Parent and model.Parent.Parent
			local vlastnik = ostrov and ostrov:GetAttribute("VlastnikId")
			id = if typeof(vlastnik) == "number" then vlastnik else nil
		end
		return if id then Players:GetPlayerByUserId(id) else nil
	end

	local aktivni: ProximityPrompt? = nil
	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.Name ~= "Visit" and prompt.Name ~= "PlaySong" then
			return
		end
		local kdo = majitel(prompt)
		local jmenoMajitele = if kdo then kdo.DisplayName else "?"
		aktivni = prompt
		akce.Text = if prompt.Name == "PlaySong" then Texty.poslechnout(jmenoMajitele)
			elseif kdo == hrac then Texty.PLOUT_DOMU
			else Texty.navstivit(jmenoMajitele)
		akce.Visible = true
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if aktivni == prompt then
			aktivni = nil
			akce.Visible = false
		end
	end)
	local function spustit()
		local prompt = aktivni
		if not prompt then
			return
		end
		if prompt.Name == "PlaySong" then
			zahrat(tostring(prompt:GetAttribute("Vzor") or ""))
		else
			local kdo = majitel(prompt)
			if kdo then
				Sit.zprava("Cestovat"):FireServer("navsteva", kdo.UserId)
			end
		end
	end
	akce.Activated:Connect(spustit)
	proPrst(akce, spustit, 12, 0, 0) -- pod vyzvou jsou dlazdice menu
	ProximityPromptService.PromptTriggered:Connect(function(prompt, kdo)
		if prompt.Name == "PlaySong" and kdo == hrac then
			zahrat(tostring(prompt:GetAttribute("Vzor") or ""))
		end
	end)

	-- Po plavbe (pristav, domov, navsteva) se volna kamera postavi za postavu. Server postavu natoci
	-- celem k trati nebo do ostrova, ale kamera drzela smer z mista, odkud hrac odplul: z krajniho
	-- vystupu na mole pak mirila pres vodni kolo a desky se znaky byly bokem (Play 20. 12.).
	-- Totez po souboji spustenem z pristavu: kamera se z areny doma vraci k postave na mole a drzela
	-- by smer zaberu areny.
	-- Na dotyku ma vychozi kamera Robloxu rezim Follow: po skoku postavy zustane na strane, odkud
	-- hrac priplul, a otoci se za postavou (hrac prijel celem od varhan). Pouhe nastaveni CFrame hned
	-- v dalsim snimku prepise. Kamera se proto na jeden snimek prepne na Scriptable: po navratu na
	-- Custom zacne vychozi ovladani z naseho pohledu a necha priblizeni hrace (Play, iPhone 16).
	local SKOK_PLAVBY = 60 -- o tolik studu se postava mezi dvema snimky pesky nepresune
	local minule: Vector3? = nil
	local bylaVolna = true
	local bylaDaleko = false
	local vratit = false
	local pohled = CFrame.identity
	RunService.RenderStepped:Connect(function()
		local postava = hrac.Character
		local koren = postava and postava:FindFirstChild("HumanoidRootPart")
		local kamera = workspace.CurrentCamera
		if not koren or not koren:IsA("BasePart") or not kamera then
			minule = nil
			return
		end
		local ted = koren.Position
		local pred = minule
		minule = ted
		if vratit then
			vratit = false
			if kamera.CameraType == Enum.CameraType.Scriptable then
				kamera.CFrame = pohled
				kamera.CameraType = Enum.CameraType.Custom
			end
			bylaVolna = true -- vlastni prepnuti neni navrat ze sceny
			bylaDaleko = false
			return
		end
		local volna = kamera.CameraType == Enum.CameraType.Custom
		local navrat = volna and not bylaVolna and bylaDaleko and hrac:GetAttribute("VPristavu") == true
		bylaVolna = volna
		bylaDaleko = (kamera.CFrame.Position - ted).Magnitude > 100
		local plavba = pred ~= nil and (ted - pred).Magnitude >= SKOK_PLAVBY
		if not volna or not (plavba or navrat) then
			return -- stavba, melodie a sceny si kameru ridi samy
		end
		local smer = koren.CFrame.LookVector * Vector3.new(1, 0, 1)
		if smer.Magnitude < 0.1 then
			return
		end
		smer = smer.Unit
		pohled = CFrame.lookAt(ted - smer * 24 + Vector3.new(0, 13, 0), ted + smer * 8 + Vector3.new(0, 2, 0))
		kamera.CameraType = Enum.CameraType.Scriptable
		kamera.CFrame = pohled
		vratit = true
	end)

	-- Vodni kolo se pomalu toci.
	local kolo = pristav:WaitForChild("Wheel") :: Model
	local osa = kolo:GetPivot()
	local uhel = 0
	RunService.RenderStepped:Connect(function(dt)
		if hrac:GetAttribute("VPristavu") ~= true then
			return
		end
		uhel += dt * 0.35
		kolo:PivotTo(osa * CFrame.Angles(uhel, 0, 0))
	end)
end

return Pisen
