--!strict
-- Clun a vlajka hrace (pokus S3): doma u vnitrniho brehu a u verejneho mola.
-- Vzor vlajky je melodie, kterou hrac dohral v pristavu (data.vzor). Bez melodie ma clun holou zerd.
-- Vzhled je ze sad HarborKit a FlagKit (art/TideKit).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local FlagKit = require(ReplicatedStorage.Shared.FlagKit)
local HarborKit = require(ReplicatedStorage.Shared.HarborKit)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Tvary = require(ReplicatedStorage.Shared.Tvary)
local Data = require(script.Parent.Data)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Ostrovy = require(script.Parent.Ostrovy)
local Pristav = require(script.Parent.Pristav)

local Vlajky = {}

local MERITKO_VLAJKY = 1.8
-- Kousek pred mistem, kde se hrac doma objevi (latka miri od farmy, pod ni zustava volna trava)
local MISTO_VLAJKY = CFrame.new(0, 0, -(Config.OSTROV.SPAWN_OD_STREDU + 13))
local uMola: { [Player]: Model } = {}

-- Neviditelny dil s vyzvou (ProximityPrompt). Hrac ji spusti klavesou, klepnutim nebo ovladacem.
local function vyzva(rodic: Instance, jmeno: string, misto: CFrame, akce: string, predmet: string, drzet: number): ProximityPrompt
	local dil = Instance.new("Part")
	dil.Name = jmeno .. "Spot"
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.Transparency = 1
	dil.Size = Vector3.one
	dil.CFrame = misto
	dil.Parent = rodic
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = jmeno
	prompt.ActionText = akce
	prompt.ObjectText = predmet
	prompt.HoldDuration = drzet
	prompt.MaxActivationDistance = 13
	prompt.RequiresLineOfSight = false
	prompt.Style = Enum.ProximityPromptStyle.Custom -- tlacitko kresli klient ve stylu hry (Controllers/Pisen)
	prompt.Parent = dil
	return prompt
end

-- Clun na hladine a vlajka se vzorem hrace. Bez vzoru vlajka chybi.
local function postavit(jmeno: string, hladina: CFrame, zerd: CFrame, vzor: string): Model
	local model = Instance.new("Model")
	model.Name = jmeno
	local clun = Tvary.elipsoidy(HarborKit.create("skiff", hladina * CFrame.new(0, -0.7, 0), 1))
	if clun then
		clun.Name = "Skiff"
		clun.Parent = model
	end
	local vlajka = if vzor ~= "" then Tvary.elipsoidy(FlagKit.create(vzor, zerd, MERITKO_VLAJKY)) else nil
	if vlajka then
		vlajka.Name = "Flag"
		vlajka.Parent = model
	end
	model.WorldPivot = hladina
	return model
end

local function obnovit(hrac: Player)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local data = Data.data(hrac)
	if not ostrov or not ostrov.platny or not data then
		return
	end
	local vzor = data.vzor
	-- Doma: u vnitrniho brehu (smerem k pristavu)
	local stary = ostrov.obsah:FindFirstChild("Dock")
	if stary then
		stary:Destroy()
	end
	-- Clun kotvi u brehu, vlajka stoji hned u mista, kde se hrac doma objevi (je videt z herni kamery)
	local doma = ostrov.povrch * CFrame.new(0, -Config.OSTROV.VYSKA_TRAVY, -(Config.OSTROV.POLOMER_PLAZE + 7))
	local domaModel = postavit("Dock", doma, ostrov.povrch * MISTO_VLAJKY, vzor)
	if vzor ~= "" then
		-- Kdokoli u vlajky si muze prehrat melodii majitele (zahraje ji klient jen tomu, kdo vyzvu spustil)
		local poslech = vyzva(domaModel, "PlaySong", ostrov.povrch * MISTO_VLAJKY * CFrame.new(0, 3, 0), Texty.POSLECH, Texty.pisenHrace(hrac.DisplayName), 0)
		poslech:SetAttribute("Vzor", vzor)
	end
	domaModel.Parent = ostrov.obsah
	-- U mola: za mistem, kde hrac vystupuje
	local minuly = uMola[hrac]
	if minuly then
		minuly:Destroy()
	end
	local pristav = workspace:FindFirstChild("Harbor")
	if pristav then
		local vystup = Molo.vystup(ostrov.index, Rozlozeni.POCET_OSTROVU).Position
		local odStredu = (vystup - Molo.STRED.Position) * Vector3.new(1, 0, 1)
		local bod = Molo.STRED.Position + odStredu.Unit * (Molo.POLOMER + 8)
		local hladina = CFrame.new(bod.X, Config.MORE.HLADINA, bod.Z)
		local uMolaModel = postavit("Boat_" .. hrac.UserId, hladina, hladina * CFrame.new(3.6, 0.5, 0), vzor)
		-- U clunu na mole: ostatni odplouvaji na navstevu, majitel domu
		local kMolu = Molo.STRED.Position + odStredu.Unit * (Molo.POLOMER - 2) + Vector3.new(0, 3, 0)
		local nastup = vyzva(uMolaModel, "Visit", CFrame.new(kMolu), Texty.NAVSTIVIT, Texty.ostrovHrace(hrac.DisplayName), 0.4)
		nastup.Triggered:Connect(function(navstevnik)
			if hrac.Parent == Players then
				Pristav.navstivit(navstevnik, hrac)
			end
		end)
		uMolaModel.Parent = pristav
		uMola[hrac] = uMolaModel
	end
end

function Vlajky.init()
	Ostrovy.poPrirazeni(function(hrac)
		task.defer(obnovit, hrac)
	end)
	Data.poNacteni(function(hrac)
		task.defer(obnovit, hrac)
	end)
	Ostrovy.predUvolnenim(function(hrac)
		local model = uMola[hrac]
		uMola[hrac] = nil
		if model then
			model:Destroy()
		end
	end)
end

function Vlajky.start()
	local function sledovat(hrac: Player)
		hrac:GetAttributeChangedSignal("Vzor"):Connect(function()
			obnovit(hrac)
		end)
	end
	Players.PlayerAdded:Connect(sledovat)
	for _, hrac in Players:GetPlayers() do
		sledovat(hrac)
	end
	Players.PlayerRemoving:Connect(function(hrac)
		local model = uMola[hrac]
		uMola[hrac] = nil
		if model then
			model:Destroy()
		end
	end)
end

return Vlajky
