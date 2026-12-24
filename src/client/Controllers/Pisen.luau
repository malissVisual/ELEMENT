--!strict
-- Plachty, navstevy, poslech stare i nove vlajky a natoceni kamery po plavbe.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local OknoPlachty = require(script.Parent.Parent.OknoPlachty)
local Styl = require(script.Parent.Parent.Styl)
local Zvuky = require(script.Parent.Zvuky)
local Config = require(ReplicatedStorage.Shared.Config)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Pisen = {}

local hrac = Players.LocalPlayer
local FONT = Styl.PISMO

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
local function plochaVMeritku(gui: ScreenGui): Frame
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
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit)
	prizpusobit()
	return plocha
end

-- Tlacitko Sails. V pristavu stoji pod tlacitkem Home, doma patri do sloupce malych tlacitek vpravo
-- (ukoly, novinky, plachty) a ukaze se s prvni vyhranou plachtou. Okno je v client/OknoPlachty.
local function postavitPlachty(rodic: Instance, plochaHudu: Frame)
	OknoPlachty.postavit()
	local function otevritOkno()
		Okna.otevrit("Plachty")
	end

	local otevrit = Instance.new("TextButton")
	otevrit.Name = "Sails"
	otevrit.AnchorPoint = Vector2.new(1, 0)
	otevrit.Position = UDim2.new(1, -16, 0, 70)
	otevrit.Size = UDim2.fromOffset(150, 36)
	otevrit.BackgroundColor3 = Styl.PANEL
	otevrit.FontFace = FONT
	otevrit.TextSize = 17
	otevrit.TextColor3 = Styl.TEXT
	otevrit.Visible = false
	otevrit.Parent = plochaHudu
	zaoblit(otevrit, 12)
	Styl.citelny(otevrit, 17)
	Styl.podlozka(otevrit)
	Obrazky.vedle(otevrit, "Plachty", 24)
	otevrit.Activated:Connect(otevritOkno)
	proPrst(otevrit, otevritOkno, 0, 28, 0) -- nad nim je tlacitko Home, plocha roste dolu

	local gui = Instance.new("ScreenGui")
	gui.Name = "SailsButton"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = rodic
	local doma = Styl.tlacitko(gui, "Sails", 0, 0, 58, 58, Styl.PANEL, 18, "Plachty", 48)
	Styl.podlozka(doma.t)
	doma.t.AnchorPoint = Vector2.new(1, 0)
	doma.t.Visible = false
	local mera = Instance.new("UIScale")
	mera.Parent = doma.t
	doma.t.Activated:Connect(function()
		Zvuky.hrat("klik")
		otevritOkno()
	end)

	local vsech = #Molo.vsechny()
	task.spawn(function()
		while true do
			local v = gui.AbsoluteSize
			local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
			local mam = #OknoPlachty.mam()
			otevrit.Text = Texty.plachty(mam, vsech)
			local kamera = workspace.CurrentCamera
			-- Pod oknem ani v souboji (vlastni kamera) nema co delat
			otevrit.Visible = hrac:GetAttribute("VPristavu") == true and not Okna.jeOtevrene() and kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom
			-- Treti pod dennimi ukoly a novinkami (Ukoly, Novinky: stejne meritko a rozestup 72)
			mera.Scale = math.max(m, 0.77)
			doma.t.Position = UDim2.new(1, -16 * m, 0, 74 * m + 144 * mera.Scale)
			doma.t.Visible = mam > 0 and Okna.volno()
			task.wait(0.25)
		end
	end)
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
	akce.BackgroundColor3 = Styl.ZELENA
	akce.FontFace = FONT
	akce.TextSize = 21
	akce.TextColor3 = Color3.new(1, 1, 1)
	akce.Visible = false
	akce.Parent = plocha
	zaoblit(akce, 14)

	-- U clunu na mole je vedle vyzvy jeste tlacitko do okna Islands se vsemi ostrovy (Controllers/Navstevy)
	local ostrovy = Instance.new("TextButton")
	ostrovy.Name = "Islands"
	ostrovy.AnchorPoint = Vector2.new(0, 1)
	ostrovy.Position = UDim2.new(0.5, 173, 1, -104)
	ostrovy.Size = UDim2.fromOffset(142, 50)
	ostrovy.BackgroundColor3 = Styl.MODRA
	ostrovy.FontFace = FONT
	ostrovy.TextSize = 21
	ostrovy.TextColor3 = Styl.TEXT
	ostrovy.Text = Texty.NAVSTEVY.ostrovy
	ostrovy.Visible = false
	ostrovy.Parent = plocha
	zaoblit(ostrovy, 14)
	Styl.citelny(ostrovy, 21)
	Styl.lem(ostrovy, 50)
	Obrazky.vedle(ostrovy, "Najit", 28)
	local function otevritOstrovy()
		Okna.otevrit("Ostrovy")
	end
	ostrovy.Activated:Connect(otevritOstrovy)
	proPrst(ostrovy, otevritOstrovy, 12, 0, 0)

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

	-- Na navsteve je nad menu jeste pruh hosta (Controllers/Navstevy): vyzva stoji nad nim
	hrac:GetAttributeChangedSignal("PruhHosta"):Connect(function()
		local pruh = hrac:GetAttribute("PruhHosta")
		akce.Position = UDim2.new(0.5, 0, 1, -104 - (if typeof(pruh) == "number" then pruh else 0))
	end)

	local aktivni: ProximityPrompt? = nil
	-- Pri rybareni je na stejnem miste tlacitko prutu, vyzva pocka
	local function srovnat()
		local ted = if hrac:GetAttribute("Rybari") == true then nil else aktivni
		akce.Visible = ted ~= nil
		ostrovy.Visible = ted ~= nil and Config.PROTOTYP.NAVSTEVY and ted.Name == "Visit"
	end
	hrac:GetAttributeChangedSignal("Rybari"):Connect(srovnat)
	ProximityPromptService.PromptShown:Connect(function(prompt)
		-- Vyzvy z Controllers/Navstevy maji hotovy napis a spousti se samy (Triggered)
		local vlastni = prompt.Name == "GiveHeart" or prompt.Name == "Islands"
		if prompt.Name ~= "Visit" and prompt.Name ~= "PlaySong" and not vlastni then
			return
		end
		if vlastni then
			aktivni = prompt
			akce.Text = prompt.ActionText
			srovnat()
			return
		end
		local kdo = majitel(prompt)
		local jmenoMajitele = if kdo then kdo.DisplayName else "?"
		aktivni = prompt
		akce.Text = if prompt.Name == "PlaySong" then Texty.poslechnout(jmenoMajitele)
			elseif kdo == hrac then Texty.PLOUT_DOMU
			else Texty.navstivit(jmenoMajitele)
		srovnat()
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		if aktivni == prompt then
			aktivni = nil
			srovnat()
		end
	end)
	local function spustit()
		local prompt = aktivni
		if not prompt then
			return
		end
		if prompt.Name == "PlaySong" then
			zahrat(tostring(prompt:GetAttribute("Vzor") or ""))
		elseif prompt.Name == "GiveHeart" or prompt.Name == "Islands" then
			prompt:InputHoldBegin()
			prompt:InputHoldEnd()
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
