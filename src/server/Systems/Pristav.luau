--!strict
-- Verejny pristav (lobby Egg Huntu s branami tri parkouru) a cesty k ostatnim hracum.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local HarborKit = require(ReplicatedStorage.Shared.HarborKit)
local Blackwake = require(ReplicatedStorage.Shared.Blackwake)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Nabrezi = require(ReplicatedStorage.Shared.Nabrezi)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Parkour = require(script.Parent.Parkour)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Tvary = require(ReplicatedStorage.Shared.Tvary)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Pristav = {}

local rgb = Color3.fromRGB
local FOSNY = rgb(196, 134, 70)
local MED = rgb(57, 142, 137)
local MODRA = rgb(23, 57, 80)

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

	-- Vodni kolo zustava jako soucast mola.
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

	-- Kuly s lucernami a praporky, kamenna hradba za varhanami a naklad
	Nabrezi.postavit(model, stred)

	model.Parent = workspace
end

-- Presune postavu na molo nebo zpet domu. Kam hrac smi, rozhoduje server.
local function cestovat(hrac: Player, kam: unknown, koho: unknown)
	if Parkour.lovi(hrac) or not Tvorove.prijmout(hrac) then
		return
	end
	if kam == "navsteva" then
		local hostitel = if typeof(koho) == "number" and koho % 1 == 0 then Players:GetPlayerByUserId(koho) else nil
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
		cil = Blackwake.arrival(ostrov.index)
	elseif kam == "domov" then
		cil = ostrov.spawn.CFrame * CFrame.new(0, 4, 0)
	else
		return
	end
	clovek.Sit = false
	postava:PivotTo(cil)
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
	if Parkour.lovi(hrac) then
		return
	end
	-- Z okna Islands se pluje odkudkoli, bez nej se nastupuje jen z mola
	if not Config.PROTOTYP.NAVSTEVY and not Molo.jeNaMole(postava:GetPivot().Position) then
		return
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
				local naMole = postava ~= nil and (Molo.jeNaMole(postava:GetPivot().Position)
					or hrac:GetAttribute("OnCourse") == true)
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
