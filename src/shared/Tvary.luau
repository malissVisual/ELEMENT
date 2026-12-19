--!strict
-- Uprava modelu ze sad v art/TideKit (TideKit, HarborKit, FlagKit).
-- Dil se Shape = Ball vykresli Roblox jako kouli o prumeru nejmensiho rozmeru, i kdyz ma Size ruzne osy.
-- Protahle dily (kridla, trup clunu, oci) proto prevedeme na kvadr se SpecialMesh typu Sphere,
-- ktery se roztahne presne na Size.
local Tvary = {}

function Tvary.elipsoidy(model: Model?): Model?
	if not model then
		return nil
	end
	for _, dil in model:GetDescendants() do
		if dil:IsA("Part") and dil.Shape == Enum.PartType.Ball then
			local v = dil.Size
			if math.abs(v.X - v.Y) > 0.01 or math.abs(v.Y - v.Z) > 0.01 then
				dil.Shape = Enum.PartType.Block
				dil.Size = v
				local sit = Instance.new("SpecialMesh")
				sit.MeshType = Enum.MeshType.Sphere
				sit.Parent = dil
			end
		end
	end
	return model
end

return Tvary
