--!strict
-- Pozvanka na Egg Hunt pro hrace mimo pristav (zadani autora 24. 12.: parkour celoserverove a jednou za cas).
-- Mezi lovy je nahore jen maly stitek s dalsi trati a odpoctem. Jak se u brany zacnou schazet hraci,
-- prijede vetsi pruh s vejcem a tlacitkem Join, ktere jede stejnou cestou jako tlacitko Harbor (zprava Cestovat).
-- Pruh jde zavrit, pak do dalsiho lovu zustane jen stitek. V pristavu je misto nej ukazatel lobby (BlackwakeGui).
-- Kdy se pozvanka a zprava o vitezi vejdou nahoru k ostatnim pruhum, rozhoduje client/Pruhy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Rozvrh = require(ReplicatedStorage.Shared.Lov)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Styl = require(script.Parent.Parent.Styl)
local Odemceni = require(script.Parent.Parent.Odemceni)
local Okna = require(script.Parent.Parent.Okna)
local Pruhy = require(script.Parent.Parent.Pruhy)
local Stavba = require(script.Parent.Parent.Stavba)

local Text = Texty.BLACKWAKE
local Lov = {}
local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local TMAVA, KREM, ZLATA, ZELENA = Styl.PANEL, Styl.KREM, Styl.ZLATA, Styl.ZELENA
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

local function tlacitko(rodic: Instance, jmeno: string, obsah: string, barva: Color3, x: number, y: number, w: number, h: number): TextButton
	local b = Styl.tlacitko(rodic, jmeno, x, y, w, h, barva, 24)
	b.napis.Text = obsah
	return b.t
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
	local stitekOkraj = okraj(stitek, Styl.INK)
	local stitekText = napis(stitek, "Label", UDim2.new(0, 10, 0, 4), UDim2.new(1, -20, 1, -8), 21, KREM)
	local stitekMera = Instance.new("UIScale")
	stitekMera.Parent = stitek
	Styl.plastika(stitek, 42, 4)

	-- 420 x 66 jednotek. Pri nejmensim meritku 0,72 maji obe tlacitka na dotyk aspon 44 px.
	local pruh = Instance.new("Frame")
	pruh.Name = "Invite"
	pruh.Size = UDim2.fromOffset(420, 66)
	pruh.BackgroundColor3 = TMAVA
	pruh.Parent = gui
	zaoblit(pruh, 14)
	local pruhOkraj = okraj(pruh, Styl.INK)
	Styl.plastika(pruh, 66, 4)
	Styl.vystupky(pruh, Styl.MODRA, 420, 6)
	local pozvanka = Pruhy.novy(gui, pruh, 80)
	local vejce = Obrazky.misto(pruh, UDim2.fromOffset(34, 33), 58)
	local nadpis = napis(pruh, "Title", UDim2.fromOffset(68, 4), UDim2.fromOffset(182, 24), 22, KREM)
	local popis = napis(pruh, "Egg", UDim2.fromOffset(68, 27), UDim2.fromOffset(182, 19), 17, KREM)
	local cas = napis(pruh, "Clock", UDim2.fromOffset(68, 45), UDim2.fromOffset(182, 18), 17, ZLATA)
	for _, t in { nadpis, popis, cas } do
		t.TextXAlignment = Enum.TextXAlignment.Left
	end
	local jit = tlacitko(pruh, "Join", Text.join, ZELENA, 254, 3, 98, 58)
	local zavrit = tlacitko(pruh, "Close", Text.close, Styl.KRIZEK, 357, 3, 58, 58)

	-- Kratka zprava pro cely server: kdo dobehl prvni
	local zprava = Instance.new("Frame")
	zprava.Name = "First"
	zprava.Size = UDim2.fromOffset(420, 40)
	zprava.BackgroundColor3 = TMAVA
	zprava.Parent = gui
	zaoblit(zprava, 12)
	okraj(zprava, ZLATA)
	Styl.plastika(zprava, 40, 4)
	local zpravaText = napis(zprava, "Label", UDim2.fromOffset(10, 4), UDim2.fromOffset(400, 32), 20, KREM)
	local vitez = Pruhy.novy(gui, zprava, 0)

	local zavreny = -1 -- poradi lovu, jehoz pruh uz hrac zavrel
	local varovaniDo = 0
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
		-- Vitez vidi svuj cas v ukazateli trati, druhy pruh s tymz by jen prekazel
		if hodnota.name == hrac.DisplayName then return end
		local trat = Text.courses[hodnota.id]
		Pruhy.ohlasit(vitez, 6, function()
			zpravaText.Text = Text.first(hodnota.name, if trat then trat.title else "", Rozvrh.time(hodnota.time))
		end, 25)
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

		local builder = plocha:FindFirstChild("IslandBuilder")
		local stavi = builder ~= nil and builder:IsA("ScreenGui") and builder.Enabled
		local kamera = workspace.CurrentCamera
		local scena = kamera ~= nil and kamera.CameraType == Enum.CameraType.Scriptable
		local ukazat = hrac:GetAttribute("VPristavu") ~= true and not stavi and not scena and not novacek and Odemceni.ma("Pristav")
		local bezi = stav.phase ~= "closed"
		local cisloCasu = Rozvrh.clock(stav.left)

		-- Stitek v mezere horni listy. Na uzke obrazovce (telefon na vysku) by se nevesel, tam zustava jen pruh.
		local mezera = rozmer.X / meritko - HUD_VLEVO - HUD_VPRAVO
		local sirka = math.min(mezera, 290)
		stitekMera.Scale = meritko
		stitek.Size = UDim2.fromOffset(sirka, 42)
		-- Kdyz se vejde, stoji na stredu obrazovky nad radou; jinak uprostred mezery mezi pocitadly a tlacitky
		local stred = rozmer.X / meritko / 2
		if stred - sirka / 2 < HUD_VLEVO or stred + sirka / 2 > rozmer.X / meritko - HUD_VPRAVO then
			stred = HUD_VLEVO + mezera / 2
		end
		stitek.Position = UDim2.fromOffset(stred * meritko, 14 * meritko)
		stitekOkraj.Color = if stav.phase == "open" then barva else Styl.INK -- barvu ma, jen kdyz jde bezet
		stitekText.Text = if stav.phase == "open" then `{jmeno}  {Text.open}  {cisloCasu}` else `{jmeno}  {cisloCasu}`

		pruhOkraj.Color = barva
		Obrazky.portret(vejce, trat.egg, true)
		nadpis.Text = jmeno
		popis.Text = Text.egg(vzacnost.jmeno, if druh then druh.jmeno else "")
		popis.TextColor3 = barva:Lerp(KREM, 0.25)
		cas.Text = if os.clock() < varovaniDo then Text.busy elseif stav.phase == "open" then `{Text.open}  {cisloCasu} {Text.left}` else `{Text.opens} {cisloCasu}`

		pozvanka.chci = ukazat and bezi and zavreny ~= stav.nextIndex
		stitek.Visible = ukazat and not Okna.jeOtevrene() and not pozvanka.videt and sirka >= 150
	end
	while true do
		obnovit()
		task.wait(0.2)
	end
end

return Lov
