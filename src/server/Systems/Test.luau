--!strict
-- Nastroj pro zkouseni ve Studiu. Mimo Studio se nic nevytvori.
-- Prikazy se posilaji ze serverove strany Studia (prikazovy radek nebo MCP), klient k nim nema pristup:
--   game.ServerStorage.Test:Invoke("stav")                 -> data hrace jako JSON
--   game.ServerStorage.Test:Invoke("profil", false)        -> uplne novy hrac
--   game.ServerStorage.Test:Invoke("profil", { zlato = 2500 }) -> soucasna data s prepsanymi udaji
--   game.ServerStorage.Test:Invoke("uklid", { zona = 1, kus = 2 }) -> uklidi kus neporadku jako kliknuti
--   game.ServerStorage.Test:Invoke("uklid", { most = 1 }) -> zaplati usek mostu z rozcesti jako vyzva u cedule (Shared.Mosty)
--   game.ServerStorage.Test:Invoke("dostavba", { typ = "arena", cast = 1 }) -> uder kladivem do casti 1 az 4 odkryte ruiny, at hrac stoji kdekoli
--   game.ServerStorage.Test:Invoke("profil", { porost = false }) -> porost jako u profilu pred nim: koupene parcely posekane, zamcene zarostle
--   game.ServerStorage.Test:Invoke("passy", false)         -> hrac bez passu (true = se vsemi), jen do konce navstevy
--   game.ServerStorage.Test:Invoke("nakup", { ProductId = 111, PurchaseId = "a1", balicky = { { id = 111, gemy = 50 } } })
--                                                          -> zpracuje vymyslenou uctenku, vraci rozhodnuti (zadny skutecny nakup)
-- Po prikazu "profil" je hrac na zkusebnim profilu, ktery se neuklada (viz Data.zkusebniProfil).
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Budovy = require(script.Parent.Budovy)
local Data = require(script.Parent.Data)
local Nakupy = require(script.Parent.Nakupy)
local Passy = require(script.Parent.Passy)
local Pisen = require(script.Parent.Pisen)
local Tvorove = require(script.Parent.Tvorove)
local Uklid = require(script.Parent.Uklid)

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
		Pisen.ukazatHrace(hrac, nova)
		data = nova
	elseif jmeno == "uklid" then
		-- Uklidi kus neporadku jako kliknuti (plati i kontrola vzdalenosti postavy)
		local kde = hodnota :: any
		-- { most = cislo useku } zaplati usek mostu jako vyzva u cedule (od N2 se mosty neuklizi, stavi se samy)
		if typeof(kde) == "table" and typeof(kde.most) == "number" then
			if not Uklid.zkusebneUsek(hrac, kde.most) then
				return "usek mostu se nepodarilo postavit"
			end
		elseif typeof(kde) ~= "table" or typeof(kde.kus) ~= "number" or typeof(kde.zona) ~= "number" then
			return "uklid potrebuje { zona = cislo, kus = cislo } nebo { most = cislo useku }"
		elseif not Uklid.zkusebne(hrac, hrac, kde.zona, kde.kus) then
			return "kus se nepodarilo uklidit"
		end
	elseif jmeno == "dostavba" then
		local kde = hodnota :: any
		if typeof(kde) ~= "table" or typeof(kde.typ) ~= "string" or typeof(kde.cast) ~= "number" then
			return "dostavba potrebuje { typ = \"arena\" nebo \"chovna\", cast = 1 az 4 }"
		elseif not Budovy.zkusebneDostavet(hrac, kde.typ, kde.cast) then
			return "cast se nepodarilo dostavet (ruina neni odkryta nebo cast uz stoji)"
		end
	elseif jmeno == "passy" then
		Passy.zkusebne(hrac, hodnota == true)
		Tvorove.obnovit(hrac)
	elseif jmeno == "nakup" then
		local u = hodnota :: any
		if typeof(u) ~= "table" or typeof(u.balicky) ~= "table" then
			return "nakup potrebuje { ProductId = cislo, PurchaseId = text, balicky = { { id = cislo, gemy = cislo } } }"
		end
		return Nakupy.zkusebne({ PlayerId = hrac.UserId, ProductId = u.ProductId, PurchaseId = u.PurchaseId }, u.balicky)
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
