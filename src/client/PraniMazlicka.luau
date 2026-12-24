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

PraniMazlicka.IKONY = { pohladit = "Krizeni", svacina = "bobule", beh = "Beh", trik = "Tanec" } :: { [string]: string }
PraniMazlicka.RUZOVA = Color3.fromRGB(255, 158, 196) -- napis prani v tmavem radku

-- Prani tohoto mazlicka, nil = zrovna nic nechce
function PraniMazlicka.ceho(idTvora: number): Pravidla.DruhPrani?
	local id, druh = Pravidla.precist(Players.LocalPlayer:GetAttribute("Prani"))
	return if id == idTvora then druh else nil
end

-- Kratka veta, co chybi do dalsi urovne, a jeji barva. Jedna XP stoji jedno jidlo (server: Tvorove.nakrmit).
function PraniMazlicka.doUrovne(level: number, xp: number, jidlo: number): (string, Color3)
	if level >= Config.TVOROVE.MAX_LEVEL then
		return Texty.PETS_MAX, Styl.ZLATA
	end
	local chybi = math.max(1, Druhy.xpNaDalsi(level) - xp)
	if jidlo < chybi then
		return Texty.petsChybiJidlo(Styl.kratce(chybi - jidlo)), Styl.TLUMENA
	end
	local davek = math.ceil(chybi / (Config.TVOROVE.JIDLA_NA_KRMENI * level))
	return Texty.petsDavek(davek, level + 1), if davek == 1 then Styl.ZLATA else Styl.KREM
end

return PraniMazlicka
