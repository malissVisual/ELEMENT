--!strict
-- Zvuky okoli (24. 12.): more u brehu a na vode, ptaci na louce, v jeskyni tichy vzduch a kapky. Hraji potichu pod
-- hrou a plynule se prolinaji podle toho, kde je kamera. Nahravky jsou z knihovny Roblox (Pro Sound Effects).
-- Zvuky cinnosti hraje Controllers/Zvuky, bourku na trati Controllers/TrateNalada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local DenNoc = require(script.Parent.DenNoc)
local Nalada = require(script.Parent.Nalada)

local Okoli = {}

local KROK = 0.1 -- jak casto se hlasitost posune
local PROLNUTI = 1.6 -- sekund z ticha do plne hlasitosti

-- Nahravky jsou ruzne hlasite, proto ma kazda svou hlasitost (zmereno AudioAnalyzerem, vsechny vyjdou stejne tiche)
type Smycka = { zvuk: string, hlasitost: number, rychlost: number }
local SMYCKY: { [string]: Smycka } = {
	more = { zvuk = "rbxassetid://9119676058", hlasitost = 0.16, rychlost = 0.9 },
	louka = { zvuk = "rbxassetid://9112835068", hlasitost = 1.8, rychlost = 1 },
	jeskyne = { zvuk = "rbxassetid://9119676058", hlasitost = 0.1, rychlost = 0.35 }, -- zpomaleny priboj zni jako vzduch v chodbe
}
local KAPKY = { "rbxassetid://9112900663", "rbxassetid://9112894246", "rbxassetid://9112896089" }
local HLASITOST_KAPKY = 0.9

-- More je slyset nejvic na plazi a za ni, smerem do ostrova slabne, ale nezmizi
local DOSAH_MORE = 45
local MORE_UVNITR = 0.12

local function uBrehu(oko: Vector3): number
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	for _, model in if ostrovy then ostrovy:GetChildren() else {} do
		if model:IsA("Model") then
			local povrch = model:GetPivot()
			for i in Config.OSTROVY do
				local m = (if i == 1 then povrch else Pozemky.stred(povrch, i)):PointToObjectSpace(oko)
				local dovnitr = math.max(
					Obrys.breh(i, m.X, m.Z) - math.sqrt(m.X * m.X + m.Z * m.Z),
					Obrys.ZRICENINA.polomer - Obrys.kPoloostrovu(i, m.X, m.Z)
				)
				if dovnitr > 0 then
					return math.max(MORE_UVNITR, 1 - dovnitr / DOSAH_MORE)
				end
			end
		end
	end
	return 1
end

function Okoli.start()
	local slozka = Instance.new("Folder")
	slozka.Name = "Ambience"
	slozka.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local vystup = Instance.new("AudioDeviceOutput")
	vystup.Parent = slozka

	local function spojit(odkud: Instance, kam: Instance)
		local drat = Instance.new("Wire")
		drat.SourceInstance, drat.TargetInstance = odkud, kam
		drat.Parent = odkud
	end
	local function prehravac(jmeno: string, zvuk: string, kam: Instance): AudioPlayer
		local p = Instance.new("AudioPlayer")
		p.Name, p.Asset, p.Volume = jmeno, zvuk, 0
		p.Parent = slozka
		spojit(p, kam)
		return p
	end

	local smycky: { [string]: AudioPlayer } = {}
	local vahy: { [string]: number } = {}
	for jmeno, s in SMYCKY do
		local p = prehravac(jmeno, s.zvuk, vystup)
		p.Looping, p.PlaybackSpeed = true, s.rychlost
		smycky[jmeno], vahy[jmeno] = p, 0
	end
	local ozvena = Instance.new("AudioReverb")
	ozvena.Parent = slozka
	spojit(ozvena, vystup)
	local kapky: { AudioPlayer } = {}
	for i, zvuk in KAPKY do
		kapky[i] = prehravac("kapka" .. i, zvuk, ozvena)
	end

	local nahoda = Random.new()
	local dalsiKapka = 0
	task.spawn(function()
		while true do
			local kamera = workspace.CurrentCamera
			if kamera then
				local jeskyne = Nalada.misto("jeskyne")
				local venku, breh = 1 - jeskyne, uBrehu(kamera.CFrame.Position)
				local noc = DenNoc.tma(Lighting.ClockTime)
				local cile: { [string]: number } = {
					more = venku * breh,
					-- V noci ptaci spi; na Frostu a na vode nejsou
					louka = venku * (Nalada.misto("farma") + 0.7 * Nalada.misto("blossom")) * (1 - 0.6 * breh) * (1 - 0.85 * noc),
					jeskyne = jeskyne,
				}
				for jmeno, p in smycky do
					local vaha = vahy[jmeno]
					vaha += math.clamp(cile[jmeno] - vaha, -KROK / PROLNUTI, KROK / PROLNUTI)
					vahy[jmeno] = vaha
					p.Volume = vaha * SMYCKY[jmeno].hlasitost
					if vaha > 0.01 and not p.IsPlaying and p.IsReady then
						p:Play()
					elseif vaha <= 0.01 and p.IsPlaying then
						p:Stop()
					end
				end
				if jeskyne > 0.4 and os.clock() > dalsiKapka then
					dalsiKapka = os.clock() + nahoda:NextNumber(0.9, 3.4)
					local p = kapky[nahoda:NextInteger(1, #kapky)]
					p.PlaybackSpeed = nahoda:NextNumber(0.65, 1.05)
					p.Volume = jeskyne * HLASITOST_KAPKY * nahoda:NextNumber(0.5, 1)
					p.TimePosition = 0
					p:Play()
				end
			end
			task.wait(KROK)
		end
	end)
end

return Okoli
