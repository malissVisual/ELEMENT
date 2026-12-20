--!strict
-- Vyzva "Battle" u brany areny (zadani autora 20. 12.: "na utoceni vytvor budovu arena, kterou si
-- musim koupit a postavit"). Arena vlastniho ostrova (Obsah.Arena, stavi Systems/Budovy) ma pred
-- branou neviditelny dil ArenaDoor. Tady k nemu klient prida vyzvu (klavesa E, na telefonu klepnuti,
-- na ovladaci tlacitko), ktera otevre okno Battle. Stejny postup jako vyzva u veze (Controllers/Hnizda).
-- Vyzvu ma jen majitel u sve areny: vznika mistne, na cizich ostrovech ji nikdo nepridava.
-- Server stavi arenu po presunu znovu, proto se vyzva dvakrat za sekundu obnovuje.
-- O nicem nerozhoduje: okno jde otevrit i dlazdici v nabidce a souboj povoluje server.
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Texty = require(ReplicatedStorage.Shared.Texty)
local Hud = require(script.Parent.Hud)
local Sber = require(script.Parent.Sber)

local ArenaVyzva = {}

local JMENO_DILU = "ArenaDoor"
local JMENO_VYZVY = "ArenaPrompt"
local DOSAH = 10 -- jako u veze a stojanu s vejci

local hrac = Players.LocalPlayer

-- Dil pred branou areny na vlastnim ostrove
local function dvere(): BasePart?
	local cislo = hrac:GetAttribute("Ostrov")
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if typeof(cislo) ~= "number" or not ostrovy then
		return nil
	end
	local ostrov = ostrovy:FindFirstChild("Ostrov_" .. cislo)
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local arena = obsah and obsah:FindFirstChild("Arena")
	local dil = arena and arena:FindFirstChild(JMENO_DILU)
	return if dil and dil:IsA("BasePart") then dil else nil
end

local function obnovit()
	local dil = dvere()
	if not dil then
		return
	end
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
	nova.ObjectText = Texty.ARENA
	nova.HoldDuration = 0
	nova.MaxActivationDistance = DOSAH
	nova.RequiresLineOfSight = false
	nova.Triggered:Connect(function()
		Hud.otevrit("Souboj")
	end)
	nova.Parent = dil
end

function ArenaVyzva.start()
	while true do
		obnovit()
		task.wait(0.25)
	end
end

return ArenaVyzva
