--!strict
-- Co si preje muj mazlicek a co mu chybi do dalsi urovne (24. 12.). Prani prideluje server a posila ho
-- v atributu hrace Prani (shared/Prani); bublinu ve svete kresli Controllers/Prani, stejne obrazky a pocty
-- pouzivaji okno My Pets a panel vybehu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Prani)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Styl = require(script.Parent.Styl)

local PraniMazlicka = {}

PraniMazlicka.IKONY = { pohladit = "Krizeni", svacina = "susenka", vzit = "Sbirka", trik = "Tanec" } :: { [string]: string }
PraniMazlicka.RUZOVA = Color3.fromRGB(255, 158, 196) -- napis prani v tmavem radku

-- Prani tohoto mazlicka, nil = zrovna nic nechce
function PraniMazlicka.ceho(idTvora: number): Pravidla.DruhPrani?
	local id, druh = Pravidla.precist(Players.LocalPlayer:GetAttribute("Prani"))
	return if id == idTvora then druh else nil
end

-- Kolik hodu zbyva do dalsi urovne, nebo kolik jidla chybi na pristi hod, a barva vety (cisla: Druhy.davka).
function PraniMazlicka.doUrovne(level: number, xp: number, jidlo: number): (string, Color3)
	if level >= Config.TVOROVE.MAX_LEVEL then
		return Texty.PETS_MAX, Styl.ZLATA
	end
	local davka = Druhy.davka(level, xp)
	if jidlo < davka then
		return Texty.petsChybiJidlo(Styl.kratce(davka - jidlo)), Styl.TLUMENA
	end
	local hodu = Druhy.zbyvaHodu(level, xp)
	return Texty.petsDavek(hodu, level + 1), if hodu == 1 then Styl.ZLATA else Styl.BILA
end

return PraniMazlicka
