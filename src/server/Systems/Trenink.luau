--!strict
-- Trenink mazlicku u oltare v jeskyni Crystal Mine (zadani autora 24. 12.: "vylepseni zivotu, zlata a sily").
-- Klient posila jen mazlicka a vlastnost: Trenink(idTvora, "sila" | "zivoty" | "zlato"). Cenu, vlastnictvi, otevreny
-- dul a to, ze hrac stoji u sveho oltare, overi server. Vzorce a ceny jsou v Shared.Trenink, okno v Controllers/Trenink.
-- Zpatky posila (idTvora, vlastnost, novy stupen).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Dul = require(ReplicatedStorage.Shared.Dul)
local Jeskyne = require(ReplicatedStorage.Shared.Jeskyne)
local Pravidla = require(ReplicatedStorage.Shared.Trenink)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Trenink = {}
local DOSAH = 22 -- studu od oltare, klient okno zavira driv (Controllers/Trenink)

local function trenovat(hrac: Player, idTvora: unknown, vlastnost: unknown)
	local data = Tvorove.prijmout(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local postava = hrac.Character
	if not data or not ostrov or not postava or typeof(idTvora) ~= "number" or typeof(vlastnost) ~= "string" or not Pravidla.jeVlastnost(vlastnost) then
		return
	end
	if not Dul.otevreno(data.zony) or (postava:GetPivot().Position - Jeskyne.oltarStred(ostrov.povrch)).Magnitude > DOSAH then
		return
	end
	for _, tvor in data.tvorove do
		if tvor.id == idTvora then
			local cena = Pravidla.cena(tvor.trenink, vlastnost)
			if not cena or data.krystaly < cena then
				return
			end
			Tvorove.usadit(data) -- dosavadni vydelek se zapise jeste podle stareho prijmu
			data.krystaly -= cena
			local stupen = Pravidla.stupen(tvor.trenink, vlastnost) + 1
			local stupne: any = tvor.trenink or {}
			stupne[vlastnost] = stupen
			tvor.trenink = stupne
			Data.zmeneno(hrac)
			Tvorove.obnovit(hrac)
			Sit.zprava("Trenink"):FireClient(hrac, tvor.id, vlastnost, stupen)
			return
		end
	end
end

function Trenink.start()
	Sit.zprava("Trenink").OnServerEvent:Connect(trenovat)
end

return Trenink
