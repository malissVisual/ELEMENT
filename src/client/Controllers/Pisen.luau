--!strict
-- Panel spolecne melodie na mole, tony desek a otaceni vodniho kola.
-- Stav kola cte z atributu modelu Harbor (zapisuje ho server v Systems/Pisen).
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

local function jmeno(userId: number): string
	local kdo = Players:GetPlayerByUserId(userId)
	return if kdo then kdo.DisplayName else "Someone"
end

function Pisen.start()
	local pristav = workspace:WaitForChild("Harbor") :: Model

	local gui = Instance.new("ScreenGui")
	gui.Name = "Harbor"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1 -- pod okny HUDu
	gui.Parent = hrac:WaitForChild("PlayerGui")
	local sirka = 790 -- sirka plochy po prepoctu meritkem
	local plocha = plochaVMeritku(gui, function(nova)
		sirka = nova
	end)
	postavitPlachty(gui.Parent :: Instance, plocha)

	local panel = Instance.new("Frame")
	panel.Name = "Song"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 12, 0, 68)
	panel.Size = UDim2.fromOffset(540, 56)
	panel.BackgroundColor3 = MODRA
	panel.BackgroundTransparency = 0.1
	panel.Visible = false
	panel.Parent = plocha
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, 14)
	roh.Parent = panel

	local stav = Instance.new("TextLabel")
	stav.Name = "Status"
	stav.BackgroundTransparency = 1
	stav.Position = UDim2.fromOffset(116, 4)
	stav.Size = UDim2.new(1, -116 - 150, 1, -8)
	stav.FontFace = FONT
	stav.TextScaled = true
	stav.TextWrapped = true
	stav.TextColor3 = Color3.new(1, 1, 1)
	stav.Parent = panel
	local nejvic = Instance.new("UITextSizeConstraint")
	nejvic.MaxTextSize = 18
	nejvic.MinTextSize = 9
	nejvic.Parent = stav

	local rada = Instance.new("TextLabel")
	rada.Name = "Signs"
	rada.BackgroundTransparency = 1
	rada.Position = UDim2.fromOffset(12, 0)
	rada.Size = UDim2.new(0, 100, 1, 0)
	rada.FontFace = FONT
	rada.TextSize = 22
	rada.TextColor3 = KERAMIKA
	rada.TextXAlignment = Enum.TextXAlignment.Left
	rada.Parent = panel

	local akce = Instance.new("TextButton")
	akce.Name = "Action"
	akce.AnchorPoint = Vector2.new(1, 0.5)
	akce.Position = UDim2.new(1, -8, 0.5, 0)
	akce.Size = UDim2.fromOffset(134, 42)
	akce.BackgroundColor3 = KORAL
	akce.FontFace = FONT
	akce.TextSize = 17
	akce.TextColor3 = Color3.new(1, 1, 1)
	akce.Parent = panel
	local rohAkce = Instance.new("UICorner")
	rohAkce.CornerRadius = UDim.new(0, 12)
	rohAkce.Parent = akce

	local prikaz: string? = nil
	local function poslat()
		if prikaz then
			Sit.zprava("Pisen"):FireServer(prikaz)
		end
	end
	akce.Activated:Connect(poslat)
	proPrst(akce, poslat, 10, 10, 0)

	-- Souboj spusteny z pristavu ukazuje kameru v arene doma: panel melodie by tam prekryval jmenovky
	local kameraJinde = false
	local function prekreslit()
		local naMole = hrac:GetAttribute("VPristavu") == true and not kameraJinde
		panel.Visible = naMole
		if not naMole then
			return
		end
		-- Druhy radek mezi Collect a Sails, po vstupu nahrazuje tutorial.
		panel.Size = UDim2.fromOffset(math.clamp(sirka - 400, 360, 540), 56)
		local ja = hrac.UserId
		local faze = pristav:GetAttribute("Faze")
		local vedouci = pristav:GetAttribute("Vedouci")
		local druhy = pristav:GetAttribute("Druhy")
		local hraje = pristav:GetAttribute("Hraje")
		local znaky = string.split(tostring(pristav:GetAttribute("Rada") or ""), ",")
		if znaky[1] == "" then
			znaky = {}
		end
		local ucastnik = vedouci == ja or druhy == ja
		-- Cil: v klidu muj vlastni, behem kola cil vedouciho (vidi ho i spoluhrac, ktery vybira konec)
		local cil = Molo.rada(tostring((if faze == "" then hrac:GetAttribute("Cil") else pristav:GetAttribute("Cil")) or ""))
		local napis = Texty.PISEN_KLID
		local tlacitko: string? = Texty.PISEN_HRAT
		prikaz = "hrat"
		if faze == "volba" then
			tlacitko, prikaz = nil, nil
			if vedouci == ja then
				napis = Texty.PISEN_ZACNI
			elseif druhy == ja then
				napis = Texty.PISEN_JSI_DRUHY
			else
				napis = Texty.pisenZacina(jmeno(vedouci))
				if druhy == 0 then
					tlacitko, prikaz = Texty.PISEN_PRIDAT, "pridat"
				end
			end
		elseif faze == "odpoved" or faze == "zaver" then
			tlacitko, prikaz = nil, nil
			if hraje == ja then
				napis = if faze == "odpoved" then Texty.PISEN_ODPOVEZ else Texty.PISEN_ZAVER
			elseif hraje == -1 then
				napis = Texty.PISEN_KOLO_HRAJE
			else
				napis = Texty.pisenHraje(jmeno(hraje))
				if ucastnik and pristav:GetAttribute("Ceka") == true then
					tlacitko, prikaz = Texty.PISEN_KOLO, "kolo"
				end
			end
		elseif faze == "hotovo" then
			napis = Texty.PISEN_HOTOVO
			if ucastnik then
				-- Zapis dostane jen ten, kdo svou cast zahral vlastnimi kroky
				local novi = string.split(tostring(pristav:GetAttribute("NovyVzor") or ""), ",")
				local dohrali = string.split(tostring(pristav:GetAttribute("Dohral") or ""), ",")
				if not table.find(dohrali, tostring(ja)) then
					napis = Texty.PISEN_BEZ_ZAPISU
				elseif table.find(novi, tostring(ja)) then
					napis ..= " " .. Texty.PISEN_NOVY_VZOR
				else
					napis ..= " " .. Texty.PISEN_ZNAMY_VZOR
				end
				tlacitko = Texty.PISEN_ZNOVU
			end
		end
		if cil and faze ~= "hotovo" and faze ~= "zaver" then
			napis ..= " " .. Texty.pisenCil(Molo.znaky(cil))
		end
		stav.Text = napis
		rada.Text = Molo.znaky(znaky)
		akce.Visible = tlacitko ~= nil
		akce.Text = tlacitko or ""
		stav.Size = UDim2.new(1, -116 - (if tlacitko then 150 else 12), 1, -8)
	end
	plocha:GetPropertyChangedSignal("Size"):Connect(function()
		task.defer(prekreslit)
	end)
	pristav.AttributeChanged:Connect(prekreslit)
	hrac:GetAttributeChangedSignal("VPristavu"):Connect(prekreslit)
	hrac:GetAttributeChangedSignal("Cil"):Connect(prekreslit)
	prekreslit()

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
	local roztoceni = 0 -- os.clock(), do kdy se kolo toci rychle
	pristav:GetAttributeChangedSignal("Ton"):Connect(function()
		local casti = string.split(tostring(pristav:GetAttribute("Ton") or ""), "|")
		local deska = casti[2] and Molo.deska(casti[2])
		local hlas = tonumber(casti[3])
		local prehravac = hlas and prehravace[hlas]
		if hlas == 3 then
			roztoceni = os.clock() + 1.2
		end
		if not deska or not prehravac or hrac:GetAttribute("VPristavu") ~= true then
			return
		end
		prehravac.PlaybackSpeed = deska.ton
		prehravac.TimePosition = 0
		prehravac:Play()
	end)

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
	-- celem k varhanam nebo do ostrova, ale kamera drzela smer z mista, odkud hrac odplul: z krajniho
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

	-- Vodni kolo se pomalu toci porad, pri vlastnim tahu rychleji
	local kolo = pristav:WaitForChild("Wheel") :: Model
	local osa = kolo:GetPivot()
	local uhel = 0
	RunService.RenderStepped:Connect(function(dt)
		if hrac:GetAttribute("VPristavu") ~= true then
			return
		end
		local kamera = workspace.CurrentCamera
		local jinde = kamera ~= nil and (kamera.CFrame.Position - Molo.STRED.Position).Magnitude > 180
		if jinde ~= kameraJinde then
			kameraJinde = jinde
			prekreslit()
		end
		uhel += dt * (if os.clock() < roztoceni then 2.6 else 0.35)
		kolo:PivotTo(osa * CFrame.Angles(uhel, 0, 0))
	end)
end

return Pisen
