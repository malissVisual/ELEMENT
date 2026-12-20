--!strict
-- Verejny pristav (pokus S1): provizorni molo uprostred more, tri pistaly, ctyri desky
-- a cestovani mezi domovem a molem na stejnem serveru.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HarborKit = require(ReplicatedStorage.Shared.HarborKit)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Nabrezi = require(ReplicatedStorage.Shared.Nabrezi)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Tvary = require(ReplicatedStorage.Shared.Tvary)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Pristav = {}

local rgb = Color3.fromRGB
local FOSNY = rgb(196, 134, 70)
local KERAMIKA = rgb(246, 232, 198)
local MED = rgb(57, 142, 137)
local MODRA = rgb(23, 57, 80)
local OTOCENI_NAPISU = 270 -- at jsou napisy na deskach citelne pro hrace, ktery prichazi zepredu

local function dil(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, material: Enum.Material, tvar: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Shape = tvar or Enum.PartType.Block
	p.Anchored = true
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = rodic
	return p
end

local function postavit()
	local model = Instance.new("Model")
	model.Name = "Harbor"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- vsichni ho maji nacteny, i z domova
	local stred = Molo.STRED

	-- Drevena plocha: horni strana ve vysce travy ostrovu, spodek pod hladinou
	-- Studs styl: kruh je slozeny z rovnych pruhu s vystupky
	-- Prkna lezi na lemu a nesahaji pod jeho vrch: bocni steny pruhu prken a lemu jsou ve stejnych
	-- rovinach (x po 4 studech) a pri spolecne vysce se na schodech okraje prekryvaly a blikaly.
	Studs.kruh(model, "Deck", stred, Molo.POLOMER, -0.4, 0, FOSNY)
	Studs.kruh(model, "Rim", stred, Molo.POLOMER + 2, -3.4, -0.4, MODRA)

	-- Varhany u zadniho okraje (sada HarborKit). Dekorace neblokuji, pruchod hlida neviditelny blok.
	local varhany = Tvary.elipsoidy(HarborKit.create("organ", stred * CFrame.new(0, 0, 25), 1.65))
	if varhany then
		varhany.Name = "Organ"
		varhany.Parent = model
	end
	local zabrana = dil(model, "OrganBlock", stred * CFrame.new(0, 3, 25.5), Vector3.new(21, 6, 17), MODRA, Enum.Material.SmoothPlastic)
	zabrana.Transparency = 1

	-- Ctyri desky se znakem. Znak ma vlastni tvar i jmeno, at jde poznat bez barev.
	local velikost = Molo.VELIKOST_DESKY
	for _, deska in Molo.DESKY do
		local misto = stred * CFrame.new(deska.misto) * CFrame.new(0, Nabrezi.VRCH_PODIA, 0) -- lezi na podiu
		local plocha = dil(model, "Plate_" .. deska.id, misto * CFrame.new(0, 0.12, 0), Vector3.new(velikost, 0.24, velikost), KERAMIKA, Enum.Material.SmoothPlastic)
		dil(model, "Edge_" .. deska.id, misto * CFrame.new(0, 0.05, 0), Vector3.new(velikost + 1, 0.1, velikost + 1), MED, Enum.Material.Metal)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Top
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.Parent = plocha
		local obsah = Instance.new("Frame")
		obsah.Size = UDim2.fromScale(1, 1)
		obsah.BackgroundTransparency = 1
		obsah.Rotation = OTOCENI_NAPISU
		obsah.Parent = gui
		local znak = Instance.new("TextLabel")
		znak.Position = UDim2.fromScale(0.15, 0.06)
		znak.Size = UDim2.fromScale(0.7, 0.62)
		znak.BackgroundTransparency = 1
		znak.Text = deska.znak
		znak.TextScaled = true
		znak.TextColor3 = MODRA
		znak.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		znak.Parent = obsah
		local jmeno = Instance.new("TextLabel")
		jmeno.Position = UDim2.fromScale(0, 0.7)
		jmeno.Size = UDim2.fromScale(1, 0.24)
		jmeno.BackgroundTransparency = 1
		jmeno.Text = deska.jmeno
		jmeno.TextScaled = true
		jmeno.TextColor3 = MED
		jmeno.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		jmeno.Parent = obsah
	end

	-- Rada znaku prave hrane melodie: tabulka nad klavesami varhan, vzdy celem ke kamere
	local tabule = dil(model, "Board", stred * CFrame.new(0, 9, 17), Vector3.one, MODRA, Enum.Material.SmoothPlastic)
	tabule.Transparency = 1
	tabule.CanCollide = false
	local guiTabule = Instance.new("BillboardGui")
	guiTabule.Name = "Gui"
	guiTabule.Size = UDim2.fromScale(12, 3.4)
	guiTabule.MaxDistance = 220
	guiTabule.Parent = tabule
	local pozadi = Instance.new("Frame")
	pozadi.Size = UDim2.fromScale(1, 1)
	pozadi.BackgroundColor3 = MODRA
	pozadi.BackgroundTransparency = 0.15
	pozadi.Parent = guiTabule
	local rohPozadi = Instance.new("UICorner")
	rohPozadi.CornerRadius = UDim.new(0.3, 0)
	rohPozadi.Parent = pozadi
	local rada = Instance.new("TextLabel")
	rada.Name = "Rada"
	rada.Position = UDim2.fromScale(0.06, 0.1)
	rada.Size = UDim2.fromScale(0.88, 0.8)
	rada.BackgroundTransparency = 1
	rada.Text = Molo.znaky({})
	rada.TextScaled = true
	rada.TextColor3 = KERAMIKA
	rada.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	rada.Parent = pozadi

	-- Vodni kolo na kraji mola (hraje za chybejiciho spoluhrace). Toci s nim klient.
	local kolo = Instance.new("Model")
	kolo.Name = "Wheel"
	local osa = stred * CFrame.new(Nabrezi.KOLO)
	local naboj = dil(kolo, "Hub", osa, Vector3.new(4, 3, 3), MODRA, Enum.Material.Wood, Enum.PartType.Cylinder)
	kolo.PrimaryPart = naboj
	for i = 1, 8 do
		local uhel = (i - 1) / 8 * 2 * math.pi
		local lopatka = dil(kolo, "Paddle", osa * CFrame.Angles(uhel, 0, 0) * CFrame.new(0, 5, 0), Vector3.new(3.4, 10, 0.5), if i % 2 == 0 then FOSNY else MED, Enum.Material.Wood)
		lopatka.CanCollide = false
	end
	kolo.Parent = model

	-- Kuly s lucernami a praporky, kamenna hradba za varhanami, podium a naklad
	Nabrezi.postavit(model, stred)

	model.Parent = workspace
end

-- Presune postavu na molo nebo zpet domu. Kam hrac smi, rozhoduje server.
local function cestovat(hrac: Player, kam: unknown, koho: unknown)
	if not Tvorove.prijmout(hrac) then
		return
	end
	if kam == "navsteva" then
		local hostitel = if typeof(koho) == "number" then Players:GetPlayerByUserId(koho) else nil
		if hostitel then
			Pristav.navstivit(hrac, hostitel)
		end
		return
	end
	local postava = hrac.Character
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not ostrov or not ostrov.platny or not clovek or clovek.Health <= 0 then
		return
	end
	local cil: CFrame
	if kam == "pristav" then
		cil = Molo.vystup(ostrov.index, Rozlozeni.POCET_OSTROVU)
	elseif kam == "domov" then
		cil = ostrov.spawn.CFrame
	else
		return
	end
	clovek.Sit = false
	postava:PivotTo(cil * CFrame.new(0, 4, 0))
end

-- Navsteva: hrac odpluje na ostrov jineho hrace (nebo domu, kdyz jde o jeho vlastni clun).
-- Na cizim ostrove nic menit nemuze: vsechny zpravy pracuji jen s jeho vlastnim profilem.
function Pristav.navstivit(hrac: Player, hostitel: Player)
	local postava = hrac.Character
	local ostrov = Ostrovy.ostrovHrace(hostitel)
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not ostrov or not ostrov.platny or not clovek or clovek.Health <= 0 then
		return
	end
	if not Molo.jeNaMole(postava:GetPivot().Position) then
		return -- nastupuje se jen z mola
	end
	clovek.Sit = false
	postava:PivotTo(ostrov.spawn.CFrame * CFrame.new(0, 4, 0))
end

function Pristav.init()
	postavit()
end

function Pristav.start()
	Sit.zprava("Cestovat").OnServerEvent:Connect(cestovat)
	-- Kdo stoji na mole, ma atribut VPristavu (klient podle nej otoci kameru a prepne tlacitko)
	task.spawn(function()
		while true do
			task.wait(0.25)
			for _, hrac in Players:GetPlayers() do
				local postava = hrac.Character
				local naMole = postava ~= nil and Molo.jeNaMole(postava:GetPivot().Position)
				if hrac:GetAttribute("VPristavu") ~= naMole then
					hrac:SetAttribute("VPristavu", naMole)
				end
				-- Na cim souostrovi hrac stoji (klient podle toho otoci kameru a nabidne cestu domu)
				local naOstrove = if postava then Rozlozeni.ostrovNa(postava:GetPivot().Position) else 0
				if hrac:GetAttribute("NaOstrove") ~= naOstrove then
					hrac:SetAttribute("NaOstrove", naOstrove)
				end
			end
		end
	end)
end

return Pristav
