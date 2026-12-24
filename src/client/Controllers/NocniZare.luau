--!strict
-- Vecer zesili svetla, o ktera se jinak nikdo nestara (24. 12.: lepsi celkova atmosfera): pochodne a balkon veze,
-- lampy na dvore, Dojo a chovna. Ve dne sviti jako driv, v noci dosvitnou dal, takze je z dalky videt, kde je doma.
-- Ostatni svetla maji majitele: lucerny "Lamp" Pohyby, ozdoby Dekorace, pristav PristavZivot, okna VybehyZivot.
-- Zakladni hodnoty si pamatuje a rano je vrati. Jas nasobi Svetla.vaha, viz Controllers/Svetla.
local DenNoc = require(script.Parent.DenNoc)
local Svetla = require(script.Parent.Svetla)

local NocniZare = {}

local KROK = 0.1
local JASNEJI, DAL = 0.45, 0.3 -- o kolik nasobku v noci pribude jas a dosah

-- Jmeno dilu se svetlem, u obecnych jmen i jmeno modelu
local DILY: { [string]: boolean | string } = {
	TorchFlame = true, BalconyDoor = true, YardLamp = true, DoorGlow = true, Glow = "TrainingDojo",
}

type Zaznam = { jas: number, dosah: number }
local svetla: { [PointLight]: Zaznam } = {}

local function pribylo(d: Instance)
	if not d:IsA("PointLight") or svetla[d] then
		return
	end
	local dil = d.Parent
	local druh = dil and DILY[dil.Name]
	if not dil or not druh then
		return
	end
	local model = dil.Parent
	if typeof(druh) == "string" and (not model or model.Name ~= druh) then
		return
	end
	svetla[d] = { jas = d.Brightness, dosah = d.Range }
end

function NocniZare.start()
	workspace.DescendantAdded:Connect(pribylo)
	for _, d in workspace:GetDescendants() do
		pribylo(d)
	end
	while true do
		task.wait(KROK)
		local noc = DenNoc.noc()
		for l, z in svetla do
			if not l:IsDescendantOf(workspace) then
				l.Brightness, l.Range = z.jas, z.dosah -- kdyby se schovany model vratil, zapise se znovu
				svetla[l] = nil
				continue
			end
			local jas = z.jas * (1 + JASNEJI * noc) * Svetla.vaha(l)
			if math.abs(l.Brightness - jas) > 0.004 then
				l.Brightness = jas
			end
			local dosah = z.dosah * (1 + DAL * noc)
			if math.abs(l.Range - dosah) > 0.05 then
				l.Range = dosah
			end
		end
	end
end

return NocniZare
