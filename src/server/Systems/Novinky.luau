--!strict
-- Kterou verzi update logu uz hrac videl (data.novinky). Okno se po updatu otevre samo jednou.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Brzda = require(script.Parent.Parent.Brzda)
local Data = require(script.Parent.Data)

local Novinky = {}
local smi = Brzda.nova(4, 1)

function Novinky.start()
	local zprava = Sit.zprava("Novinky")
	-- "mam": je pro me neco noveho? "videl": okno jsem otevrel
	zprava.OnServerEvent:Connect(function(hrac: Player, co: unknown)
		local data = if smi(hrac) then Data.data(hrac) else nil
		if not data then
			return
		end
		if co == "mam" then
			-- Novacek nema co srovnavat: update log ho pri zacatku nerusi
			local novacek = #data.tvorove == 0
			if novacek and data.novinky ~= Config.VERZE then
				data.novinky = Config.VERZE
				Data.zmeneno(hrac)
			end
			zprava:FireClient(hrac, data.novinky ~= Config.VERZE)
		elseif co == "videl" and data.novinky ~= Config.VERZE then
			data.novinky = Config.VERZE
			Data.zmeneno(hrac)
		end
	end)
end

return Novinky
