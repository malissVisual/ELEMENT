--!strict
-- Nastroj pro zkouseni ve Studiu. Mimo Studio se nic nevytvori.
-- Prikazy se posilaji ze serverove strany Studia (prikazovy radek nebo MCP), klient k nim nema pristup:
--   game.ServerStorage.Test:Invoke("stav")                 -> data hrace jako JSON
--   game.ServerStorage.Test:Invoke("profil", false)        -> uplne novy hrac
--   game.ServerStorage.Test:Invoke("profil", { zlato = 2500 }) -> soucasna data s prepsanymi udaji
-- Po prikazu "profil" je hrac na zkusebnim profilu, ktery se neuklada (viz Data.zkusebniProfil).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Data = require(script.Parent.Data)
local Tvorove = require(script.Parent.Tvorove)

local Test = {}

local function prikaz(jmeno: unknown, hodnota: unknown): any
	local hrac = Players:GetPlayers()[1]
	local data = hrac and Data.data(hrac)
	if not hrac or not data then
		return "zadny hrac s nactenymi daty"
	end
	if jmeno == "profil" then
		local zaklad: { [string]: any } = {}
		if typeof(hodnota) == "table" then
			zaklad = HttpService:JSONDecode(HttpService:JSONEncode(data))
			for klic, udaj in hodnota :: { [string]: any } do
				zaklad[klic] = udaj
			end
		end
		local nova = Data.zkusebniProfil(hrac, if hodnota == false then nil else zaklad)
		if not nova then
			return "zkusebni profil se nepodarilo nastavit"
		end
		Tvorove.obnovit(hrac)
		hrac:SetAttribute("Vzor", nova.vzor)
		hrac:SetAttribute("Melodii", #nova.melodie)
		data = nova
	elseif jmeno ~= "stav" then
		return "neznamy prikaz"
	end
	return HttpService:JSONEncode(data)
end

function Test.start()
	if not RunService:IsStudio() then
		return
	end
	local funkce = Instance.new("BindableFunction")
	funkce.Name = "Test"
	funkce.OnInvoke = prikaz
	funkce.Parent = ServerStorage
end

return Test
