--!strict
-- Zpravy mezi klientem a serverem. Server je vytvori, klient na ne pocka.
-- Novou zpravu staci pridat do seznamu JMENA.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local JMENA = {
	"Stav", -- server -> klient: aktualni stav hrace (lihen, tvorove, vydelek)
	"ChciStav", -- klient -> server: posli mi stav
	"KoupitVejce", -- klient -> server: (idDruhu)
	"Vylihnout", -- klient -> server: (pozemek, cisloLihne)
	"Postavit", -- klient -> server: (pozemek)
	"Presunout", -- klient -> server: (z, na)
	"Odemknout", -- klient -> server: (cisloOstrova)
	"Zona", -- klient -> server: (cisloZony) koupit zonu. Uklid jde pres ClickDetector na neporadku.
	"Vybrat", -- klient -> server: vybrat nasbirane zlato
	"Cestovat", -- klient -> server: ("pristav" | "domov") nebo ("navsteva", userId hostitele)
	"Pisen", -- klient -> server: ("hrat" | "pridat" | "kolo") spolecna melodie na mole
	"Plachta", -- klient -> server: ("vzor" | "cil", klic melodie) vzor na vlajce a pristi cil
	"Budova", -- klient -> server: ("zahon") postavit budovu na Farmlandu
	"Vylepsit", -- klient -> server: ("hrad" | "hnizdo") vylepseni hradu za gemy
	"Zasadit", -- klient -> server: (cisloPole, idPlodiny)
	"Sklidit", -- klient -> server: (cisloPole)
	"Nakrmit", -- klient -> server: (idTvora)
	"Krizit", -- klient -> server: (idTvoraA, idTvoraB)
	"SoubojStart", -- klient -> server: (idTvora)
	"SoubojUtok", -- klient -> server: ("zakladni" nebo "element")
	"SoubojKonec", -- klient -> server: zavrel jsem souboj
	"Souboj", -- server -> klient: co se v souboji stalo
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
