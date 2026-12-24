--!strict
-- Svetlo a obloha pri startu serveru (zadani autora 20. 12.: hra potrebuje vizualni stranku).
-- Zalozi opar, zari, dobarveni, slunecni paprsky a mraky a nastavi je na denni vzhled z Shared.Obloha.
-- Klientum se to posle samo. Od te chvile vsechno ridi u kazdeho hrace jediny Controllers/Nalada (denni doba,
-- pocasi, misto, scena); efekty pozna podle jmen Atmosphere, Bloom, Grading a SunRays.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Obloha = require(ReplicatedStorage.Shared.Obloha)

local Nebe = {}

function Nebe.init()
	local b, c = Obloha.DEN.barvy, Obloha.DEN.cisla
	Lighting.ClockTime = 14.5
	Lighting.GeographicLatitude = 28
	Lighting.GlobalShadows = true
	Lighting.Brightness = c.jas
	Lighting.ExposureCompensation = c.expozice
	Lighting.Ambient, Lighting.OutdoorAmbient = b.okoli, b.venku
	Lighting.ColorShift_Top, Lighting.ColorShift_Bottom = b.slunce, b.stin
	Lighting.EnvironmentDiffuseScale, Lighting.EnvironmentSpecularScale = c.difuze, c.odlesk
	Lighting.ShadowSoftness = c.mekkost

	-- Opar: vzdalene ostrovy blednou do barvy oblohy, more ma hloubku
	local opar = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	opar.Name = "Atmosphere"
	opar.Density, opar.Offset, opar.Haze, opar.Glare = c.hustota, c.odsazeni, c.zakal, c.oslneni
	opar.Color, opar.Decay = b.opar, b.dalka
	opar.Parent = Lighting

	-- Zari jen opravdu svitici dily (lucerny, krystaly, mince)
	local zare = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	zare.Name = "Bloom"
	zare.Size = 22
	zare.Intensity, zare.Threshold = c.zare, c.prah
	zare.Parent = Lighting

	local barvy = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	barvy.Name = "Grading"
	barvy.Saturation, barvy.Contrast, barvy.Brightness = c.sytost, c.kontrast, c.svetlost
	barvy.TintColor = b.nadech
	barvy.Parent = Lighting

	local paprsky = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	paprsky.Name = "SunRays"
	paprsky.Intensity = c.paprsky
	paprsky.Spread = 0.7
	paprsky.Parent = Lighting

	-- Vysoke rozfoukane mraky. Hlavni jsou kostkove, ty stavi klient (Controllers/Oblaka).
	local teren = workspace.Terrain
	local mraky = teren:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	mraky.Cover, mraky.Density = c.pokryti, c.plnost
	mraky.Color = b.mraky
	mraky.Parent = teren
end

return Nebe
