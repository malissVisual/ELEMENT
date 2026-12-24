--!strict
-- Plachty a jejich melodie zustavaji soucasti profilu. Vzory se ted ziskavaji v pristavu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Molo = require(ReplicatedStorage.Shared.Molo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Data = require(script.Parent.Data)
local Tvorove = require(script.Parent.Tvorove)

local Pisen = {}

local PAUZA_VLAJKY = 1
local zmenaVlajky: {[Player]: number} = {}
local vzory = Molo.vsechny()

-- Co o melodiich hrace vidi klient (vlajka, okno Sails, panel na mole)
local function ukazatHrace(hrac: Player, data: Data.DataHrace)
	hrac:SetAttribute("Vzor", data.vzor)
	hrac:SetAttribute("Cil", data.cil)
	hrac:SetAttribute("Melodie", table.concat(data.melodie, ";"))
	hrac:SetAttribute("Melodii", #data.melodie)
end
Pisen.ukazatHrace = ukazatHrace

-- Zapise dokoncenou melodii hraci. Vraci true, kdyz ji jeste nemel.
local function zapsat(hrac: Player, klic: string): boolean
	local data = Data.data(hrac)
	if not data or hrac.Parent ~= Players then
		return false
	end
	local nova = table.find(data.melodie, klic) == nil
	if nova then
		table.insert(data.melodie, klic)
		if data.vzor == "" then
			data.vzor = klic
		end
		if data.cil == klic then
			data.cil = ""
		end
		Data.zmeneno(hrac)
	end
	ukazatHrace(hrac, data)
	return nova
end

-- Vyber vzoru na vlajku (jen z dohranych melodii) a pristiho cile (jen z chybejicich)
local function plachta(hrac: Player, co: unknown, klic: unknown)
	local data = Tvorove.prijmout(hrac)
	-- Nejdelsi klic melodie ma 20 znaku; delsi text se ani nezacne delit
	if not data or typeof(klic) ~= "string" or #klic > 32 or not Molo.rada(klic) then
		return
	end
	local mam = table.find(data.melodie, klic) ~= nil
	if co == "vzor" and mam and data.vzor ~= klic then
		local ted = os.clock()
		if ted - (zmenaVlajky[hrac] or 0) < PAUZA_VLAJKY then
			return
		end
		zmenaVlajky[hrac] = ted
		data.vzor = klic
	elseif co == "cil" and not mam then
		data.cil = if data.cil == klic then "" else klic
	else
		return
	end
	Data.zmeneno(hrac)
	ukazatHrace(hrac, data)
end

-- Dokoncena trat zachovava i puvodni sber plachet. Prednost ma zvoleny cil.
function Pisen.odemknout(hrac: Player, data: Data.DataHrace): boolean
	if data.cil ~= "" and Molo.rada(data.cil) and not table.find(data.melodie, data.cil) then
		return zapsat(hrac, data.cil)
	end
	for _, klic in vzory do
		if not table.find(data.melodie, klic) then
			return zapsat(hrac, klic)
		end
	end
	return false
end

function Pisen.init()
	Data.poNacteni(ukazatHrace)
end

function Pisen.start()
	Players.PlayerRemoving:Connect(function(hrac)
		zmenaVlajky[hrac] = nil
	end)
	Sit.zprava("Plachta").OnServerEvent:Connect(plachta)
end

return Pisen
