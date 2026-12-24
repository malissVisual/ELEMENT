--!strict
-- Svetlo a obloha (zadani autora 20. 12.: hra potrebuje vizualni stranku).
-- Teple odpoledni slunce, lehky opar nad morem, mraky a jemne dobarveni obrazu.
-- Nastavuje se jednou pri startu serveru, klientum se to posle samo. Zapad slunce a vecer z techto hodnot
-- odvozuje klient (Controllers/DenNoc), efekty pozna podle jmen Bloom a Grading.
local Lighting = game:GetService("Lighting")

local Nebe = {}

local rgb = Color3.fromRGB

function Nebe.init()
	Lighting.ClockTime = 14.5
	Lighting.GeographicLatitude = 28
	Lighting.Brightness = 2 -- v Play 20. 12.: s 2,6 byly bile dily (Air habitat, cesta, plot) prepalene bez vystupku
	Lighting.Ambient = rgb(110, 118, 135)
	Lighting.OutdoorAmbient = rgb(140, 148, 160)
	Lighting.ColorShift_Top = rgb(255, 240, 214)
	Lighting.EnvironmentDiffuseScale = 0.7
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3
	Lighting.ExposureCompensation = -0.15

	-- Opar: vzdalene ostrovy blednou do barvy oblohy, more ma hloubku
	local atmosfera = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosfera.Density = 0.28
	atmosfera.Offset = 0.2
	atmosfera.Color = rgb(205, 226, 244)
	atmosfera.Decay = rgb(120, 160, 205)
	atmosfera.Glare = 0.2
	atmosfera.Haze = 1.4
	atmosfera.Parent = Lighting

	-- Zari jen opravdu svitici dily (lucerny, krystaly, mince)
	local zare = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	zare.Name = "Bloom"
	zare.Intensity = 0.3
	zare.Size = 22
	zare.Threshold = 1.7
	zare.Parent = Lighting

	-- Sytejsi barvy plastu a o chlup vic kontrastu
	local barvy = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
	barvy.Name = "Grading"
	barvy.Saturation = 0.14
	barvy.Contrast = 0.07
	barvy.Brightness = 0.01
	barvy.TintColor = rgb(255, 251, 244)
	barvy.Parent = Lighting

	local paprsky = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
	paprsky.Intensity = 0.05
	paprsky.Spread = 0.7
	paprsky.Parent = Lighting

	local teren = workspace.Terrain
	local mraky = teren:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	mraky.Cover = 0.5
	mraky.Density = 0.55
	mraky.Color = rgb(255, 255, 255)
	mraky.Parent = teren
end

return Nebe
