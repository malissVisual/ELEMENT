--!strict
-- Pozvanka na Egg Hunt pro hrace mimo pristav (zadani autora 24. 12.: parkour celoserverove a jednou za cas).
-- Mezi lovy je nahore jen maly stitek s dalsi trati a odpoctem. Jak se u brany zacnou schazet hraci,
-- prijede vetsi pruh s vejcem a tlacitkem Join, ktere jede stejnou cestou jako tlacitko Harbor (zprava Cestovat).
-- Pruh jde zavrit, pak do dalsiho lovu zustane jen stitek. V pristavu je misto nej ukazatel lobby (BlackwakeGui).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Rozvrh = require(ReplicatedStorage.Shared.Lov)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Stavba = require(script.Parent.Parent.Stavba)

local Text = Texty.BLACKWAKE
local Lov = {}
local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local TMAVA, KREM, ZLATA, ZELENA = rgb(20, 33, 54), rgb(255, 247, 217), rgb(255, 193, 62), rgb(58, 184, 96)
local PISMO = Font.fromEnum(Enum.Font.FredokaOne)

-- Volne misto v horni liste HUDu: mezi pocitadlem gemu (konci na 460) a tlacitkem Harbor (zacina 166 od kraje)
local HUD_VLEVO, HUD_VPRAVO = 470, 176

local function zaoblit(o: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local function okraj(o: GuiObject, barva: Color3): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color, s.Thickness = barva, 2
	s.Parent = o
	return s
end

local function napis(rodic: Instance, jmeno: string, pozice: UDim2, velikost: UDim2, nejvic: number, barva: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.Name, t.Position, t.Size = jmeno, pozice, velikost
	t.BackgroundTransparency = 1
	t.FontFace, t.TextScaled, t.TextColor3, t.Text = PISMO, true, barva, ""
	local mez = Instance.new("UITextSizeConstraint")
	mez.MaxTextSize = nejvic
	mez.Parent = t
	t.Parent = rodic
	return t
end

local function tlacitko(rodic: Instance, jmeno: string, obsah: string, barva: Color3, pozice: UDim2, velikost: UDim2): TextButton
	local t = Instance.new("TextButton")
	t.Name, t.Text, t.BackgroundColor3 = jmeno, obsah, barva
	t.Position, t.Size = pozice, velikost
	t.FontFace, t.TextColor3, t.TextSize = PISMO, KREM, 26
	t.BorderSizePixel = 0
	zaoblit(t, 12)
	t.Parent = rodic
	return t
end

function Lov.start()
	local plocha = hrac:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "EggHunt"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1 -- pod okny HUDu
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = plocha

	local stitek = Instance.new("Frame")
	stitek.Name = "Next"
	stitek.AnchorPoint = Vector2.new(0.5, 0)
	stitek.BackgroundColor3 = TMAVA
	stitek.BackgroundTransparency = 0.06
	stitek.Visible = false
	stitek.Parent = gui
	zaoblit(stitek, 13)
	local stitekOkraj = okraj(stitek, ZLATA)
	local stitekText = napis(stitek, "Label", UDim2.new(0, 10, 0, 4), UDim2.new(1, -20, 1, -8), 21, KREM)
	local stitekMera = Instance.new("UIScale")
	stitekMera.Parent = stitek

	-- 420 x 66 jednotek. Pri nejmensim meritku 0,72 maji obe tlacitka na dotyk aspon 44 px.
	local pruh = Instance.new("Frame")
	pruh.Name = "Invite"
	pruh.AnchorPoint = Vector2.new(0.5, 0)
	pruh.Size = UDim2.fromOffset(420, 66)
	pruh.BackgroundColor3 = TMAVA
	pruh.Visible = false
	pruh.Parent = gui
	zaoblit(pruh, 14)
	local pruhOkraj = okraj(pruh, ZLATA)
	local pruhMera = Instance.new("UIScale")
	pruhMera.Parent = pruh
	local vejce = Obrazky.misto(pruh, UDim2.fromOffset(34, 33), 58)
	local nadpis = napis(pruh, "Title", UDim2.fromOffset(68, 4), UDim2.fromOffset(182, 24), 22, KREM)
	local popis = napis(pruh, "Egg", UDim2.fromOffset(68, 27), UDim2.fromOffset(182, 19), 17, KREM)
	local cas = napis(pruh, "Clock", UDim2.fromOffset(68, 45), UDim2.fromOffset(182, 18), 17, ZLATA)
	for _, t in { nadpis, popis, cas } do
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	local jit = tlacitko(pruh, "Join", Text.join, ZELENA, UDim2.fromOffset(254, 2), UDim2.fromOffset(98, 62))
	local zavrit = tlacitko(pruh, "Close", Text.close, rgb(61, 77, 95), UDim2.fromOffset(356, 2), UDim2.fromOffset(62, 62))

	-- Kratka zprava pro cely server: kdo dobehl prvni
	local zprava = Instance.new("Frame")
	zprava.Name = "First"
	zprava.AnchorPoint = Vector2.new(0.5, 0)
	zprava.Size = UDim2.fromOffset(420, 40)
	zprava.BackgroundColor3 = TMAVA
	zprava.Visible = false
	zprava.Parent = gui
	zaoblit(zprava, 12)
	okraj(zprava, ZLATA)
	local zpravaText = napis(zprava, "Label", UDim2.fromOffset(10, 4), UDim2.fromOffset(400, 32), 20, KREM)
	local zpravaMera = Instance.new("UIScale")
	zpravaMera.Parent = zprava

	local zavreny = -1 -- poradi lovu, jehoz pruh uz hrac zavrel
	local varovaniDo, zpravaDo = 0, 0
	local venku = false -- pruh je vysunuty
	local animace: Tween? = nil
	-- Novacek ma nejdriv vylihnout prvniho mazlicka, pozvanka na lov by ho odvedla od zacatku
	local novacek = true
	Sit.zprava("Stav").OnClientEvent:Connect(function(stav: { startHotov: boolean?, tvorove: { any }? })
		novacek = stav.startHotov == false or stav.tvorove == nil or #stav.tvorove == 0
	end)

	-- Neco, pri cem hrac nechce nic navic na obrazovce ani cestovat: souboj a sceny maji vlastni kameru
	local function zaneprazdneny(): boolean
		local kamera = workspace.CurrentCamera
		return Stavba.poklada() or (kamera ~= nil and kamera.CameraType == Enum.CameraType.Scriptable)
	end

	-- Spodek HUDu uprostred nahore: rada (Hud) nebo jen horni lista. Cte se, nic se v ni nemeni.
	local function podHudem(meritko: number): number
		local dole = 66 * meritko
		local hud = plocha:FindFirstChild("Hud")
		local rada = hud and hud:FindFirstChild("Rada", true)
		if rada and rada:IsA("GuiObject") and rada.Visible then
			dole = math.max(dole, rada.AbsolutePosition.Y - gui.AbsolutePosition.Y + rada.AbsoluteSize.Y + 6)
		end
		return dole
	end

	-- Vysoky panel vybehu nebo jine okno pres stred obrazovky: pruh by pod nim jen prekazel
	local function zakryto(ram: GuiObject): boolean
		local panel = hrac:GetAttribute("PanelVybehu")
		if typeof(panel) ~= "Rect" then return false end
		local od, velikost = ram.AbsolutePosition, ram.AbsoluteSize
		return od.X < panel.Max.X and od.X + velikost.X > panel.Min.X and od.Y < panel.Max.Y and od.Y + velikost.Y > panel.Min.Y
	end

	jit.Activated:Connect(function()
		if zaneprazdneny() then
			varovaniDo = os.clock() + 2.5
			return
		end
		Sit.zprava("Cestovat"):FireServer("pristav")
	end)
	zavrit.Activated:Connect(function()
		zavreny = Rozvrh.state(workspace:GetServerTimeNow()).nextIndex
	end)
	Sit.zprava("Blackwake").OnClientEvent:Connect(function(akce: string, hodnota: any)
		if akce ~= "first" then return end
		local trat = Text.courses[hodnota.id]
		zpravaText.Text = Text.first(hodnota.name, if trat then trat.title else "", Rozvrh.time(hodnota.time))
		zpravaDo = os.clock() + 6
	end)

	local function obnovit()
		local stav = Rozvrh.state(workspace:GetServerTimeNow())
		local trat = Course.find(stav.next)
		local rozmer = gui.AbsoluteSize
		if not trat or rozmer.X < 1 then return end
		local druh, vzacnost = Druhy.najit(trat.egg), Krizeni.popis(trat.egg)
		local jmeno = Text.courses[trat.id].title
		local barva = vzacnost.barva
		local meritko = math.clamp(math.min(rozmer.X / 790, rozmer.Y / 500), 0.25, 1) -- stejne jako Hud
		local velke = math.clamp(meritko, 0.72, 1)

		local builder = plocha:FindFirstChild("IslandBuilder")
		local stavi = builder ~= nil and builder:IsA("ScreenGui") and builder.Enabled
		local kamera = workspace.CurrentCamera
		local scena = kamera ~= nil and kamera.CameraType == Enum.CameraType.Scriptable
		local ukazat = hrac:GetAttribute("VPristavu") ~= true and not stavi and not scena and not novacek
		local bezi = stav.phase ~= "closed"
		local cisloCasu = Rozvrh.clock(stav.left)

		-- Stitek v mezere horni listy. Na uzke obrazovce (telefon na vysku) by se nevesel, tam zustava jen pruh.
		local mezera = rozmer.X / meritko - HUD_VLEVO - HUD_VPRAVO
		local sirka = math.min(mezera, 290)
		stitekMera.Scale = meritko
		stitek.Size = UDim2.fromOffset(sirka, 42)
		stitek.Position = UDim2.fromOffset((HUD_VLEVO + mezera / 2) * meritko, 14 * meritko)
		stitekOkraj.Color = barva
		stitekText.Text = if stav.phase == "open" then `{jmeno}  {Text.open}  {cisloCasu}` else `{jmeno}  {cisloCasu}`

		local dole = podHudem(meritko)
		pruhMera.Scale, zpravaMera.Scale = velke, velke
		pruhOkraj.Color = barva
		Obrazky.portret(vejce, trat.egg, true)
		nadpis.Text = jmeno
		popis.Text = Text.egg(vzacnost.jmeno, if druh then druh.jmeno else "")
		popis.TextColor3 = barva:Lerp(KREM, 0.25)
		cas.Text = if os.clock() < varovaniDo then Text.busy elseif stav.phase == "open" then `{Text.open}  {cisloCasu} {Text.left}` else `{Text.opens} {cisloCasu}`

		local kde = UDim2.new(0.5, 0, 0, dole)
		local chci = ukazat and bezi and zavreny ~= stav.nextIndex and not Okna.jeOtevrene() and not zakryto(pruh)
		if chci and not venku then
			venku = true
			pruh.Position = UDim2.new(0.5, 0, 0, -90)
			pruh.Visible = true
			animace = TweenService:Create(pruh, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = kde })
			if animace then animace:Play() end
		elseif not chci and venku then
			venku = false
			if animace then animace:Cancel() end
			pruh.Visible = false
		elseif venku and (not animace or animace.PlaybackState ~= Enum.PlaybackState.Playing) then
			pruh.Position = kde
		end
		stitek.Visible = ukazat and not venku and sirka >= 150

		-- V pristavu lezi zprava pod ukazatelem lobby (BlackwakeGui: 56 vysoky, zacina na 69)
		local pod = if hrac:GetAttribute("VPristavu") == true then 130 * math.max(meritko, 0.72) elseif venku then dole + 72 * velke else dole
		zprava.Position = UDim2.new(0.5, 0, 0, pod)
		zprava.Visible = os.clock() < zpravaDo and not stavi and not scena
	end
	while true do
		obnovit()
		task.wait(0.2)
	end
end

return Lov
