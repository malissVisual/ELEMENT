--!strict
-- Smi hrac videt gemy? (autor 24. 12.: gemy jsou schovane, dokud si neotevre jeskyni na konci Farmlandu.)
-- Server posila atribut "Gemy" az s otevrenou jeskyni (Systems/Data, ukazat). Co hrac nasbiral driv, ma v profilu
-- a pri otevreni to najednou pribude do pocitadla.
local hrac = game:GetService("Players").LocalPlayer

local Gemy = {}

function Gemy.videt(): boolean
	return hrac:GetAttribute("Gemy") ~= nil
end

-- Kolik gemu z odmeny hraci ukazat
function Gemy.kolik(pocet: number?): number
	return if Gemy.videt() then pocet or 0 else 0
end

return Gemy
