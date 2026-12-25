--!strict
-- Pozvanka na Egg Hunt pro hrace mimo pristav (zadani autora 24. 12.: parkour celoserverove a jednou za cas).
-- Mezi lovy je nahore jen maly stitek: vejce dalsi trati, slova Egg Hunt a odpocet. Jak se u brany zacnou schazet hraci,
-- prijede karta s vejcem a tlacitkem Join, ktere jede stejnou cestou jako tlacitko Harbor (zprava Cestovat).
-- Karta jde zavrit, pak do dalsiho lovu zustane jen stitek. V pristavu je misto ni ukazatel lobby (BlackwakeGui).
-- Vzhled je z navrhu art/navrh-ui/n_hud.png (client/Desky): fialova deska, zlate Join, obrazek precniva.
-- Kdy se pozvanka a zprava o vitezi vejdou nahoru k ostatnim pruhum, rozhoduje client/Pruhy.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Rozvrh = require(ReplicatedStorage.Shared.Lov)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Gui = require(script.Parent.Parent.BlackwakeGui)
local Desky = require(script.Parent.Parent.Desky)
local HudDesky = require(script.Parent.Parent.HudDesky)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Odemceni = require(script.Parent.Parent.Odemceni)
local Okna = require(script.Parent.Parent.Okna)
local Pruhy = require(script.Parent.Parent.Pruhy)
local Stavba = require(script.Parent.Parent.Stavba)

local Text = Texty.BLACKWAKE
local Lov = {}
local hrac = Players.LocalPlayer

local STITEK = 296 -- sirka maleho stitku v bodech navrhu, vejde se do nej vejce, nazev i cas s "left"
local BOD = 1.1 -- kolik px ma bod navrhu, kdyz ma pruh meritko 1 (client/Pruhy)
local HRANA = 10
local ZELENY_CAS = Color3.fromHex("9CF29C") -- jde bezet
local BILA = Color3.new(1, 1, 1)

-- Ramecek pro client/Pruhy a v nem deska. Pruhy ho zvetsuji pres UIScale (vznikne az v Pruhy.novy), pismo a rohy
-- desek ale chteji znat skutecne px: volajici proto po Pruhy.novy zavola sledovat(mera).
local function karta(rodic: Instance, jmeno: string, w: number, h: number): (Frame, Desky.Platno, Desky.Deska, (mera: UIScale) -> ())
	local ram = Instance.new("Frame")
	ram.Name = jmeno
	ram.BackgroundTransparency = 1
	ram.Size = UDim2.fromOffset(math.round(w * BOD), math.round((h + HRANA) * BOD))
	ram.Parent = rodic
	local p = HudDesky.platno(ram, "Plate", w, h)
	local d = Desky.deska(p, p.f, "Card", 0, 0, w, h, HudDesky.FIALOVA, 22, HRANA)
	return ram, p, d, function(mera: UIScale)
		local zpet = Instance.new("UIScale")
		zpet.Parent = p.f
		local function srovnat()
			local m = math.max(mera.Scale, 0.01)
			zpet.Scale = 1 / m
			Desky.meritko(p, BOD * m)
		end
		mera:GetPropertyChangedSignal("Scale"):Connect(srovnat)
		srovnat()
	end
end

function Lov.start()
	local plocha = hrac:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "EggHunt"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1 -- pod okny HUDu
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = plocha

	-- Samotne jmeno trati novemu hraci nic nerekne, proto stoji na stitku, co se odpocitava
	local vlevoText = Enum.TextXAlignment.Left
	local stitek = HudDesky.platno(gui, "Next", STITEK, 46)
	stitek.f.AnchorPoint = Vector2.new(0.5, 0)
	stitek.f.Visible = false
	local stitekDeska = Desky.deska(stitek, stitek.f, "Card", 0, 0, STITEK, 46, HudDesky.TMAVA, 14, 8)
	local stitekVejce = Desky.ram(stitekDeska.lic, "Egg", 4, -5, 54, 54)
	stitekVejce.ZIndex = 6
	Desky.napis(stitek, stitekDeska.lic, "Label", 64, 0, 116, 46, 24, vlevoText).Text = string.upper(Texty.KNIHA_LOV)
	local stitekCas = Desky.napis(stitek, stitekDeska.lic, "Clock", 188, 0, 98, 46, 24, vlevoText)

	local pruh, pruhPlatno, pruhDeska, pruhMera = karta(gui, "Invite", 436, 82)
	local pozvanka = Pruhy.novy(gui, pruh, 80)
	pruhMera(pozvanka.mera)
	local vejce = Desky.ram(pruhDeska.lic, "Egg", -8, -10, 98, 98)
	vejce.ZIndex = 6
	local nadpis = Desky.napis(pruhPlatno, pruhDeska.lic, "Title", 98, 4, 180, 42, 27, vlevoText)
	local cas = Desky.drobny(pruhPlatno, pruhDeska.lic, "Clock", 99, 42, 180, 32, 22, vlevoText)
	local jit = Desky.deska(pruhPlatno, pruhPlatno.f, "Join", 290, 10, 118, 56, Desky.ZLATA, 16, 8, 0.55)
	Desky.napis(pruhPlatno, jit.lic, "Caption", 6, 0, 106, 56, 31).Text = string.upper(Text.join)
	-- Krizek sedi v rohu desky, aby jeho plocha pro prst nelezla na Join
	local zavrit = Desky.deska(pruhPlatno, pruhPlatno.f, "Close", 420, -14, 36, 34, Desky.CERVENA, 8, 5)
	local krizek = Desky.ikona(zavrit.lic, "Krizek", 8, 7, 20)
	krizek.ZIndex = 6

	-- Kratka zprava pro cely server: kdo dobehl prvni
	local zprava, zpravaPlatno, zpravaDeska, zpravaMera = karta(gui, "First", 360, 72)
	local vitez = Pruhy.novy(gui, zprava, 0)
	zpravaMera(vitez.mera)
	local cil = Desky.ram(zpravaDeska.lic, "Egg", -6, -8, 86, 86)
	cil.ZIndex = 6
	local kdoPrvni = Desky.napis(zpravaPlatno, zpravaDeska.lic, "Label", 88, 4, 256, 36, 24, vlevoText)
	local kdePrvni = Desky.drobny(zpravaPlatno, zpravaDeska.lic, "Course", 89, 36, 256, 30, 20, vlevoText)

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

	Desky.klik(pruhPlatno, jit, function()
		if zaneprazdneny() then
			varovaniDo = os.clock() + 2.5
			return
		end
		Sit.zprava("Cestovat"):FireServer("pristav")
	end)
	Desky.klik(pruhPlatno, zavrit, function()
		zavreny = Rozvrh.state(workspace:GetServerTimeNow()).nextIndex
	end)
	HudDesky.zvuk(jit, true)
	HudDesky.zvuk(zavrit, true)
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
		local m = HudDesky.meritko(rozmer)
		local meritko = math.max(m * 0.9, 0.62)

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
		if math.abs(stitek.m - meritko) > 0.0005 then
			Desky.meritko(stitek, meritko)
		end
		stitek.f.Position = UDim2.fromOffset(stred, HudDesky.NAHORE * m) -- stejne vysoko jako meny a Harbor
		Obrazky.portret(stitekVejce, trat.egg, true)
		stitekCas.Text = if stav.phase == "open" then `{cisloCasu} {Text.under.open}` else cisloCasu
		stitekCas.TextColor3 = if stav.phase == "open" then ZELENY_CAS else BILA -- zelena, jen kdyz jde bezet

		Obrazky.portret(vejce, trat.egg, true)
		nadpis.Text = jmeno
		local nejde = os.clock() < varovaniDo
		cas.Text = if nejde then Text.busy elseif stav.phase == "open" then Text.closesIn(cisloCasu) else Text.opensIn(cisloCasu)
		cas.TextColor3 = if nejde then Desky.CHYBI else BILA

		pozvanka.chci = ukazat and bezi and zavreny ~= stav.nextIndex
		stitek.f.Visible = ukazat and not Okna.jeOtevrene() and not pozvanka.chci and not Pruhy.nejaky() and vpravo - vlevo >= 2 * pul
	end
	while true do
		obnovit()
		task.wait(0.2)
	end
end

return Lov
