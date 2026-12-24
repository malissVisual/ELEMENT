--!strict
-- Stupne treninku mych mazlicku (Crystal Mine, shared/Trenink) podle posledniho Stavu. Zpravy o krmeni a
-- povyseni je nenesou, srovnani sily a zlata ve filmech (Controllers/Krmeni, client/Evoluce) je ale potrebuje.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sit = require(ReplicatedStorage.Shared.Sit)
local Trenink = require(ReplicatedStorage.Shared.Trenink)

local TreninkMazlicka = {}

local podleId: { [number]: Trenink.Stupne } = {}

function TreninkMazlicka.stupne(id: number): Trenink.Stupne?
	return podleId[id]
end

-- Vola Controllers/Krmeni.start. Ne uz pri nacteni modulu: predcasny posluchac by ostatnim sebral prvni Stav.
function TreninkMazlicka.start()
	Sit.zprava("Stav").OnClientEvent:Connect(function(s: any)
		if typeof(s) ~= "table" or typeof(s.tvorove) ~= "table" then
			return
		end
		table.clear(podleId)
		for _, tvor in s.tvorove do
			if tvor.trenink then
				podleId[tvor.id] = tvor.trenink
			end
		end
	end)
end

return TreninkMazlicka
