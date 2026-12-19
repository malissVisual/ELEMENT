--!strict
-- Panel spolecne melodie na mole, tony desek a otaceni vodniho kola.
-- Stav kola cte z atributu modelu Harbor (zapisuje ho server v Systems/Pisen).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Molo = require(ReplicatedStorage.Shared.Molo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Pisen = {}

local hrac = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local MODRA = Color3.fromRGB(23, 57, 80)
local KORAL = Color3.fromRGB(237, 101, 75)
local KERAMIKA = Color3.fromRGB(246, 232, 198)

-- Zvuky z knihovny Roblox (Pro Sound Effects). Hlas 1 = vedouci, 2 = druhy hrac, 3 = vodni kolo, 0 = spatna deska.
local HLASY: { [number]: { zvuk: string, hlasitost: number } } = {
	[0] = { zvuk = "rbxassetid://9120914507", hlasitost = 0.25 },
	[1] = { zvuk = "rbxassetid://9120223923", hlasitost = 0.8 },
	[2] = { zvuk = "rbxassetid://9120223935", hlasitost = 0.8 },
	[3] = { zvuk = "rbxassetid://9120914507", hlasitost = 0.7 },
}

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
	local plocha = Instance.new("Frame")
	plocha.BackgroundTransparency = 1
	plocha.Parent = gui
	local sirka = 790 -- sirka plochy po prepoctu meritkem
	local meritko = Instance.new("UIScale")
	meritko.Parent = plocha
	local function prizpusobit()
		local velikost = gui.AbsoluteSize
		local pomer = math.clamp(math.min(velikost.X / 790, velikost.Y / 500), 0.25, 1)
		meritko.Scale = pomer
		plocha.Size = UDim2.fromOffset(velikost.X / pomer, velikost.Y / pomer)
		sirka = velikost.X / pomer
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit)
	prizpusobit()

	local panel = Instance.new("Frame")
	panel.Name = "Song"
	panel.AnchorPoint = Vector2.new(0.5, 0)
	panel.Position = UDim2.new(0.5, 0, 0, 10)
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
	akce.Activated:Connect(function()
		if prikaz then
			Sit.zprava("Pisen"):FireServer(prikaz)
		end
	end)

	local function prekreslit()
		local naMole = hrac:GetAttribute("VPristavu") == true
		panel.Visible = naMole
		if not naMole then
			return
		end
		-- Mezi pocitadlem zlata vlevo a tlacitkem Home vpravo
		panel.Size = UDim2.fromOffset(math.clamp(sirka - 470, 320, 540), 56)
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
		stav.Text = napis
		rada.Text = Molo.znaky(znaky)
		akce.Visible = tlacitko ~= nil
		akce.Text = tlacitko or ""
		stav.Size = UDim2.new(1, -116 - (if tlacitko then 150 else 12), 1, -8)
	end
	pristav.AttributeChanged:Connect(prekreslit)
	hrac:GetAttributeChangedSignal("VPristavu"):Connect(prekreslit)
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

	-- Vodni kolo se pomalu toci porad, pri vlastnim tahu rychleji
	local kolo = pristav:WaitForChild("Wheel") :: Model
	local osa = kolo:GetPivot()
	local uhel = 0
	RunService.RenderStepped:Connect(function(dt)
		if hrac:GetAttribute("VPristavu") ~= true then
			return
		end
		uhel += dt * (if os.clock() < roztoceni then 2.6 else 0.35)
		kolo:PivotTo(osa * CFrame.Angles(uhel, 0, 0))
	end)
end

return Pisen
