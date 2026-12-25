--!strict
-- Pozvanka na Egg Hunt pro hrace mimo pristav (zadani autora 24. 12.: parkour celoserverove a jednou za cas).
-- Mezi lovy je nahore jen maly stitek: vejce dalsi trati, slova Egg Hunt a odpocet. Jak se u brany zacnou schazet hraci,
-- prijede karta s vejcem a tlacitkem Join, ktere jede stejnou cestou jako tlacitko Harbor (zprava Cestovat).
-- Karta jde zavrit, pak do dalsiho lovu zustane jen stitek. V pristavu je misto ni ukazatel lobby (BlackwakeGui).
-- Kdy se pozvanka a zprava o vitezi vejdou nahoru k ostatnim pruhum, rozhoduje client/Pruhy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Rozvrh = require(ReplicatedStorage.Shared.Lov)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Gui = require(script.Parent.Parent.BlackwakeGui)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Styl = require(script.Parent.Parent.Styl)
local Odemceni = require(script.Parent.Parent.Odemceni)
local Okna = require(script.Parent.Parent.Okna)
local Pruhy = require(script.Parent.Parent.Pruhy)
local Stavba = require(script.Parent.Parent.Stavba)

local Text = Texty.BLACKWAKE
local Lov = {}
local hrac = Players.LocalPlayer

local STITEK = 212 -- sirka maleho stitku, vejde se do nej vejce, nazev i cas s "left"
local PRST = 62 -- pri nejmensim meritku pruhu 0,72 (client/Pruhy) je to na dotyk 44 px

local function karta(rodic: Instance, jmeno: string, w: number, h: number): Frame
	local f = Styl.ram(rodic, jmeno, 0, 0, w, h, Styl.PANEL, Styl.ROH)
	Styl.podlozka(f)
	Styl.stin(f)
	return f
end

local function klik(t: TextButton, akce: () -> ())
	local w, h = t.Size.X.Offset, t.Size.Y.Offset
	local pw, ph = math.max(w, PRST), math.max(h, PRST)
	local plocha = Instance.new("TextButton")
	plocha.Name = "Hit"
	plocha.BackgroundTransparency = 1
	plocha.Text = ""
	plocha.AutoButtonColor = false
	plocha.Selectable = false
	plocha.ZIndex = 20
	plocha.Position = UDim2.fromOffset((w - pw) / 2, (h - ph) / 2)
	plocha.Size = UDim2.fromOffset(pw, ph)
	plocha.Parent = t
	plocha.Activated:Connect(akce)
	t.Activated:Connect(akce) -- ovladac vybira samotne tlacitko
end

function Lov.start()
	local plocha = hrac:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "EggHunt"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1 -- pod okny HUDu
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = plocha

	local stitek = karta(gui, "Next", STITEK, 34)
	stitek.AnchorPoint = Vector2.new(0.5, 0)
	stitek.Visible = false
	Styl.rada(stitek, 8)
	-- Samotne jmeno trati novemu hraci nic nerekne, proto stoji na stitku, co se odpocitava
	local stitekVejce = Obrazky.misto(stitek, UDim2.fromOffset(0, 0), 26)
	stitekVejce.AnchorPoint = Vector2.zero -- misto mu urcuje rada
	Styl.volnyText(stitek, "Label", 34, 16, Styl.TLUMENA, 1).Text = Texty.KNIHA_LOV
	local stitekCas = Styl.volnyText(stitek, "Clock", 34, 16, nil, 2)
	local stitekMera = Instance.new("UIScale")
	stitekMera.Parent = stitek

	-- 420 x 60: vejce 10-58, texty 68-258, Join 270-358, krizek 370-410
	local pruh = karta(gui, "Invite", 420, 60)
	local pozvanka = Pruhy.novy(gui, pruh, 80)
	local vejce = Obrazky.misto(pruh, UDim2.fromOffset(34, 30), 48)
	local nadpis = Styl.text(pruh, "Title", 68, 8, 190, 24, 20, nil, Enum.TextXAlignment.Left)
	local cas = Styl.text(pruh, "Clock", 68, 32, 190, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local jit = Styl.tlacitko(pruh, "Join", 270, 10, 88, 40, Styl.ZELENA, 19)
	jit.napis.Text = Text.join
	local zavrit = Styl.tlacitko(pruh, "Close", 370, 10, 40, 40, Styl.KRIZEK, 19, "Krizek", 16)

	-- Kratka zprava pro cely server: kdo dobehl prvni
	local zprava = karta(gui, "First", 340, 60)
	local cil = Obrazky.misto(zprava, UDim2.fromOffset(34, 30), 48)
	local kdoPrvni = Styl.text(zprava, "Label", 68, 8, 260, 24, 20, nil, Enum.TextXAlignment.Left)
	local kdePrvni = Styl.text(zprava, "Course", 68, 32, 260, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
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

	klik(jit.t, function()
		if zaneprazdneny() then
			varovaniDo = os.clock() + 2.5
			return
		end
		Sit.zprava("Cestovat"):FireServer("pristav")
	end)
	klik(zavrit.t, function()
		zavreny = Rozvrh.state(workspace:GetServerTimeNow()).nextIndex
	end)
	Sit.zprava("Blackwake").OnClientEvent:Connect(function(akce: string, hodnota: any)
		if akce ~= "first" then return end
		-- Vitez vidi svuj cas v ukazateli trati, druhy pruh s tymz by jen prekazel
		if hodnota.name == hrac.DisplayName then return end
		local trat, vypis = Course.find(hodnota.id), Text.courses[hodnota.id]
		Pruhy.ohlasit(vitez, 6, function()
			if trat then Obrazky.portret(cil, trat.egg, true) end
			kdoPrvni.Text = Text.first(hodnota.name)
			kdePrvni.Text = `{if vypis then vypis.title else ""}  {Rozvrh.time(hodnota.time)}`
		end, 25)
	end)

	local function obnovit()
		local stav = Rozvrh.state(workspace:GetServerTimeNow())
		local trat = Course.find(stav.next)
		local rozmer = gui.AbsoluteSize
		if not trat or rozmer.X < 1 then return end
		local jmeno = Text.courses[trat.id].title
		local meritko = Gui.meritkoHudu(gui)

		local builder = plocha:FindFirstChild("IslandBuilder")
		local stavi = builder ~= nil and builder:IsA("ScreenGui") and builder.Enabled
		local kamera = workspace.CurrentCamera
		local scena = kamera ~= nil and kamera.CameraType == Enum.CameraType.Scriptable
		local ukazat = hrac:GetAttribute("VPristavu") ~= true and not stavi and not scena and not novacek and Odemceni.ma("Pristav")
		local bezi = stav.phase ~= "closed"
		local cisloCasu = Rozvrh.clock(stav.left)

		-- Stitek v mezere horni listy. Na uzke obrazovce (telefon na vysku) by se nevesel, tam zustava jen karta.
		local vlevo, vpravo = Gui.horniMezera(gui)
		local pul = STITEK * meritko / 2
		-- Kdyz se vejde, stoji na stredu obrazovky; jinak uprostred mezery mezi menami a tlacitky
		local stred = rozmer.X / 2
		if stred - pul < vlevo or stred + pul > vpravo then
			stred = (vlevo + vpravo) / 2
		end
		stitekMera.Scale = meritko
		stitek.Position = UDim2.fromOffset(stred, 18 * meritko) -- uprostred vysky men (12 az 58)
		Obrazky.portret(stitekVejce, trat.egg, true)
		stitekCas.Text = if stav.phase == "open" then `{cisloCasu} {Text.under.open}` else cisloCasu
		stitekCas.TextColor3 = if stav.phase == "open" then Styl.ZELENA else Styl.TEXT -- zelena, jen kdyz jde bezet

		Obrazky.portret(vejce, trat.egg, true)
		nadpis.Text = jmeno
		local nejde = os.clock() < varovaniDo
		cas.Text = if nejde then Text.busy elseif stav.phase == "open" then Text.closesIn(cisloCasu) else Text.opensIn(cisloCasu)
		cas.TextColor3 = if nejde then Styl.CHYBI else Styl.TLUMENA

		pozvanka.chci = ukazat and bezi and zavreny ~= stav.nextIndex
		stitek.Visible = ukazat and not Okna.jeOtevrene() and not pozvanka.chci and not Pruhy.nejaky() and vpravo - vlevo >= 2 * pul
	end
	while true do
		obnovit()
		task.wait(0.2)
	end
end

return Lov
