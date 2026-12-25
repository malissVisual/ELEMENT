--!strict
-- Vyzva "Battle" u brany areny (zadani autora 20. 12.: "na utoceni vytvor budovu arena, kterou si
-- musim koupit a postavit"). Arena vlastniho ostrova (Obsah.Arena, stavi Systems/Budovy) ma pred
-- branou neviditelny dil ArenaDoor, zriceniny na dalsich ostrovech DungeonDoor. Tady k nim klient prida vyzvu (klavesa E, na telefonu klepnuti,
-- na ovladaci tlacitko), ktera otevre okno Battle. Stejny postup jako vyzva u veze (Controllers/Hnizda).
-- Vyzvu ma jen majitel u sve areny: vznika mistne, na cizich ostrovech ji nikdo nepridava.
-- Server stavi arenu po presunu znovu, proto se vyzva dvakrat za sekundu obnovuje.
-- O nicem nerozhoduje: okno jde otevrit i dlazdici v nabidce a souboj povoluje server.
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Texty = require(ReplicatedStorage.Shared.Texty)
local OknoBoj = require(script.Parent.Parent.OknoBoj)
local Hud = require(script.Parent.Hud)
local Sber = require(script.Parent.Sber)

local ArenaVyzva = {}

local JMENO_VYZVY = "ArenaPrompt"
local DOSAH = 10 -- jako u veze a stojanu s vejci

local hrac = Players.LocalPlayer

-- Dil pred branou areny (1) nebo zriceniny (2, 3) na vlastnim ostrove
local function dvere(obsah: Instance, dungeon: number): BasePart?
	local model = obsah:FindFirstChild(Arena.MODELY[dungeon])
	local dil = model and model:FindFirstChild(if dungeon == 1 then "ArenaDoor" else "DungeonDoor")
	return if dil and dil:IsA("BasePart") then dil else nil
end

local function obnovitDvere(dil: BasePart, dungeon: number)
	local stara = dil:FindFirstChild(JMENO_VYZVY)
	if stara then
		-- Bliz vyhrava: kdo stoji dal nez 6 studu ode dveri a bliz farme nebo brance vybehu, tomu E patri jim
		local smi = Sber.dvereSmi(dil)
		if stara:IsA("ProximityPrompt") and stara.Enabled ~= smi then
			stara.Enabled = smi
		end
		return
	end
	local nova = Instance.new("ProximityPrompt")
	nova.Name = JMENO_VYZVY
	nova.ActionText = Texty.VYZVA_BOJ
	nova.ObjectText = Texty.ZRICENINY[dungeon] or Texty.ARENA
	nova.HoldDuration = 0
	nova.MaxActivationDistance = DOSAH
	nova.RequiresLineOfSight = false
	nova.Triggered:Connect(function()
		OknoBoj.vybrat(dungeon)
		Hud.otevrit("Souboj")
	end)
	nova.Parent = dil
end

local function obnovit()
	local cislo = hrac:GetAttribute("Ostrov")
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if typeof(cislo) ~= "number" or not ostrovy then
		return
	end
	local ostrov = ostrovy:FindFirstChild("Ostrov_" .. cislo)
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	if not obsah then
		return
	end
	for dungeon = 1, Boj.KRAL - 1 do
		local dil = dvere(obsah, dungeon)
		if dil then
			obnovitDvere(dil, dungeon)
		end
	end
end

function ArenaVyzva.start()
	while true do
		obnovit()
		task.wait(0.25)
	end
end

return ArenaVyzva
