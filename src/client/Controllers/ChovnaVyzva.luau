--!strict
-- Vyzva u chovny (zadani autora 20. 12.: "budovu na breedovani, kde das mazlicky a musis pockat").
-- Chovna vlastniho ostrova (Obsah.BreedingDen, stavi Systems/Budovy) ma pred dvorkem neviditelny dil
-- DenDoor. Tady k nemu klient prida vyzvu (klavesa E, na telefonu klepnuti, na ovladaci tlacitko).
-- Dokud se nic nekrizi nebo se ceka, vyzva "Breed" otevre okno Breed. Kdyz v hnizde lezi hotove vejce
-- (atribut Vejce na modelu), jmenuje se "Collect egg" a vejce rovnou posle do hnizda veze; kdyz pro nej
-- neni misto, otevre okno, kde je napsano proc. Stejny postup jako vyzva u areny (Controllers/ArenaVyzva).
-- Vyzvu ma jen majitel u sve chovny: vznika mistne, na cizich ostrovech ji nikdo nepridava.
-- O nicem nerozhoduje: krizeni i vyzvednuti povoluje server.
local Players = game:GetService("Players")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Texty = require(ReplicatedStorage.Shared.Texty)
local Hud = require(script.Parent.Hud)
local Sber = require(script.Parent.Sber)

local ChovnaVyzva = {}

local JMENO_DILU = "DenDoor"
local JMENO_VYZVY = "DenPrompt"
local DOSAH = 10 -- jako u veze, areny a stojanu s vejci

local hrac = Players.LocalPlayer

-- Chovna na vlastnim ostrove
local function chovna(): Instance?
	local cislo = hrac:GetAttribute("Ostrov")
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if typeof(cislo) ~= "number" or not ostrovy then
		return nil
	end
	local ostrov = ostrovy:FindFirstChild("Ostrov_" .. cislo)
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	return obsah and obsah:FindFirstChild("BreedingDen")
end

local function obnovit()
	local model = chovna()
	local dil = model and model:FindFirstChild(JMENO_DILU)
	if not model or not dil or not dil:IsA("BasePart") then
		return
	end
	local vyzva = dil:FindFirstChild(JMENO_VYZVY)
	if not vyzva or not vyzva:IsA("ProximityPrompt") then
		local nova = Instance.new("ProximityPrompt")
		nova.Name = JMENO_VYZVY
		nova.ObjectText = Texty.CHOVNA
		nova.HoldDuration = 0
		nova.MaxActivationDistance = DOSAH
		nova.RequiresLineOfSight = false
		nova.Triggered:Connect(function()
			Hud.vyzvaChovny()
		end)
		nova.Parent = dil
		vyzva = nova
	end
	local text = if model:GetAttribute("Vejce") == true then Texty.VYZVEDNOUT else Texty.VYZVA_KRIZIT
	if (vyzva :: ProximityPrompt).ActionText ~= text then
		(vyzva :: ProximityPrompt).ActionText = text
	end
	-- Bliz vyhrava: kdo stoji dal nez 6 studu ode dveri a bliz farme nebo brance vybehu, tomu E patri jim
	local smi = Sber.dvereSmi(dil)
	if (vyzva :: ProximityPrompt).Enabled ~= smi then
		(vyzva :: ProximityPrompt).Enabled = smi
	end
end

function ChovnaVyzva.start()
	while true do
		obnovit()
		task.wait(0.25)
	end
end

return ChovnaVyzva
