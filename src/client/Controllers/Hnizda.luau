--!strict
-- Vyzva "Nests" u veze (zadani autora 20. 12.: "otevres nejake menu a nechas ho hatchovat").
-- Vez vlastniho ostrova (Obsah.Lihen) ma pred prujezdem neviditelny dil NestDoor. Tady k nemu
-- klient prida vyzvu (klavesa E, na telefonu klepnuti, na ovladaci tlacitko), ktera otevre okno hnizd.
-- Vyzvu ma jen majitel u sve veze: vznika mistne, na cizich ostrovech ji nikdo nepridava.
-- Hrac, ktery si prvni vejce jeste nevzal nebo ho nese, ji nevidi, aby se nepletla s vyzvou
-- u stojanu a s odevzdanim vejce v brane.
-- Server stavi vez pri zmene vejce celou znovu, proto se vyzva dvakrat za sekundu obnovuje.
-- O nicem nerozhoduje: okno jde otevrit i dlazdici v nabidce.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Hud = require(script.Parent.Hud)

local Hnizda = {}

local JMENO_DILU = "NestDoor"
local JMENO_VYZVY = "NestPrompt"
local DOSAH = 10 -- jako u stojanu s vejci; misto prichodu je od veze 11,5 studu, tam se jeste neukaze

local hrac = Players.LocalPlayer
local skryta = true -- hrac si prvni vejce jeste nevzal nebo ho nese

-- Dil pred prujezdem veze na vlastnim ostrove
local function dvere(): BasePart?
	local cislo = hrac:GetAttribute("Ostrov")
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if typeof(cislo) ~= "number" or not ostrovy then
		return nil
	end
	local ostrov = ostrovy:FindFirstChild("Ostrov_" .. cislo)
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local vez = obsah and obsah:FindFirstChild("Lihen")
	local dil = vez and vez:FindFirstChild(JMENO_DILU)
	return if dil and dil:IsA("BasePart") then dil else nil
end

local function obnovit()
	local dil = dvere()
	if not dil then
		return
	end
	local vyzva = dil:FindFirstChild(JMENO_VYZVY)
	if not (vyzva and vyzva:IsA("ProximityPrompt")) then
		local nova = Instance.new("ProximityPrompt")
		nova.Name = JMENO_VYZVY
		nova.ActionText = Texty.HRAD
		nova.ObjectText = Texty.VEZ
		nova.HoldDuration = 0
		nova.MaxActivationDistance = DOSAH
		nova.RequiresLineOfSight = false
		nova.Enabled = not skryta
		nova.Triggered:Connect(function()
			Hud.otevrit("Hrad")
		end)
		nova.Parent = dil
		vyzva = nova
	end
	if vyzva:IsA("ProximityPrompt") and vyzva.Enabled == skryta then
		vyzva.Enabled = not skryta
	end
end

function Hnizda.start()
	Sit.zprava("Stav").OnClientEvent:Connect(function(stav: { nese: string?, startHotov: boolean? })
		skryta = stav.startHotov == false or (stav.nese ~= nil and stav.nese ~= "")
		obnovit()
	end)
	while true do
		obnovit()
		task.wait(0.5)
	end
end

return Hnizda
