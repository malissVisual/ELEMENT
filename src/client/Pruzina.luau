--!strict
-- Pruzina pro tlacitka a okna: hodnota dojede k cili, trochu ho prekmitne a stoji. Bezi jen, kdyz se hybe.
-- Oproti TweenService jde cil kdykoli zmenit uprostred pohybu, takze rychle klepani nikdy necuka.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Pruzina = {}

export type Pruzina = {
	hodnota: number,
	cil: number,
	rychlost: number,
	k: (cil: number, tuhost: number?, tlumeni: number?) -> (), -- jed k cili (tuhost v radianech za sekundu, tlumeni 1 = bez prekmitu)
	strc: (rychlost: number) -> (), -- postrceni, vrati se samo
	skoc: (hodnota: number) -> (), -- hned, bez pohybu
}

local KROK = 1 / 240

function Pruzina.nova(zacatek: number, nakresli: (hodnota: number) -> ()): Pruzina
	local spojeni: RBXScriptConnection? = nil
	local w, z = 40, 0.6
	local p: Pruzina
	local function dojet()
		if spojeni then
			spojeni:Disconnect()
			spojeni = nil
		end
		p.rychlost = 0
		if p.hodnota ~= p.cil then
			p.hodnota = p.cil
			nakresli(p.cil)
		end
	end
	local function rozjet()
		if GuiService.ReducedMotionEnabled then
			dojet()
		elseif not spojeni then
			spojeni = RunService.PreRender:Connect(function(dt: number)
				-- Mala pevna cast snimku, at je pohyb stejny pri 30 i 240 snimcich a nikdy neuleti
				local zbyva = math.min(dt, 0.05)
				while zbyva > 0 do
					local h = math.min(zbyva, KROK)
					p.rychlost += (w * w * (p.cil - p.hodnota) - 2 * z * w * p.rychlost) * h
					p.hodnota += p.rychlost * h
					zbyva -= h
				end
				if math.abs(p.cil - p.hodnota) < 0.002 and math.abs(p.rychlost) < 0.05 then
					dojet()
				else
					nakresli(p.hodnota)
				end
			end)
		end
	end
	p = {
		hodnota = zacatek, cil = zacatek, rychlost = 0,
		k = function(cil: number, tuhost: number?, tlumeni: number?)
			w, z = tuhost or 40, tlumeni or 0.6
			if cil ~= p.cil or p.hodnota ~= cil then
				p.cil = cil
				rozjet()
			end
		end,
		strc = function(rychlost: number)
			if not GuiService.ReducedMotionEnabled then
				p.rychlost += rychlost
				rozjet()
			end
		end,
		skoc = function(hodnota: number)
			p.cil = hodnota
			dojet()
		end,
	}
	return p
end

return Pruzina
