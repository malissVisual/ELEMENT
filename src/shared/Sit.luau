--!strict
-- Zpravy mezi klientem a serverem. Server je vytvori, klient na ne pocka.
-- Novou zpravu staci pridat do seznamu JMENA.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local JMENA = {
	"Stav", -- server -> klient: aktualni stav hrace (lihen, tvorove, vydelek)
	"ChciStav", -- klient -> server: posli mi stav
	"KoupitVejce", -- klient -> server: (idDruhu)
	"Vylihnout", -- klient -> server
	"Vybrat", -- klient -> server: vybrat nasbirane zlato
	"Zasadit", -- klient -> server: (cisloPole, idPlodiny)
	"Sklidit", -- klient -> server: (cisloPole)
	"Nakrmit", -- klient -> server: (idTvora)
}

local Sit = {}

local slozka: Instance
if RunService:IsServer() then
	local nova = Instance.new("Folder")
	nova.Name = "Zpravy"
	for _, jmeno in JMENA do
		local zprava = Instance.new("RemoteEvent")
		zprava.Name = jmeno
		zprava.Parent = nova
	end
	nova.Parent = ReplicatedStorage
	slozka = nova
else
	slozka = ReplicatedStorage:WaitForChild("Zpravy")
end

function Sit.zprava(jmeno: string): RemoteEvent
	return slozka:WaitForChild(jmeno) :: RemoteEvent
end

return Sit
