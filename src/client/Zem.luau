--!strict
-- Kde na ostrove lezi bod ve svete a jak vysoko je pod nim zem. Farmland ma terasy, proto nestaci vyska travy.
-- povrch = pivot modelu Ostrov_<n> (stred travnate plochy Farmlandu).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)

local Zem = {}

-- Ostrov hrace (1 az 3), na kterem bod lezi, a jeho mistni souradnice
function Zem.kde(povrch: CFrame, bod: Vector3): (number, number, number)
	local ostrov, x, z, nejbliz = 1, 0, 0, math.huge
	for i = 1, #Config.OSTROVY do
		local p = Pozemky.stred(povrch, i):PointToObjectSpace(bod)
		local dal = p.X * p.X + p.Z * p.Z
		if dal < nejbliz then
			ostrov, x, z, nejbliz = i, p.X, p.Z, dal
		end
	end
	return ostrov, x, z
end

-- Vyska zeme ve svete pod mistnimi souradnicemi ostrova
function Zem.vyska(povrch: CFrame, ostrov: number, x: number, z: number): number
	return Pozemky.stred(povrch, ostrov).Position.Y + Obrys.vyska(ostrov, x, z)
end

function Zem.pod(povrch: CFrame, bod: Vector3): number
	local ostrov, x, z = Zem.kde(povrch, bod)
	return Zem.vyska(povrch, ostrov, x, z)
end

return Zem
