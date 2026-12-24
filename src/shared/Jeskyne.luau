--!strict
-- Co se da delat v jeskyni Crystal Mine (zadani autora 24. 12.: "v jeskyni at je co delat"): krystalove zily
-- ve stenach a v podlaze salu, oltar treninku a mista, kam pristava krystalovy netopyr.
-- Tady jsou jen mista a modely. Pravidla a cisla jsou v Shared.Dul, server v Systems/Zily, zive veci
-- (jiskry, kapky, netopyr) v Controllers/Jeskyne.
-- Souradnice jsou stejne jako v Shared.Hora: x + k mostu, z dovnitr hory, y = 0 podlaha jeskyne.
local Dul = require(script.Parent.Dul)
local Hora = require(script.Parent.Hora)
local Studs = require(script.Parent.Studs)

local Jeskyne = {}
local rgb = Color3.fromRGB

local STRANA = Hora.STRANA
local PODLAHA = 0.06
local SKALA, SKALA_TMAVA = rgb(118, 112, 122), rgb(88, 84, 96)
local ZLATO = rgb(255, 206, 74)
local BILA = Color3.new(1, 1, 1)
local OLTAR, OLTAR_SVETLY, OLTAR_LEM = rgb(74, 70, 96), rgb(104, 98, 130), rgb(222, 172, 78)

-- kde = odkud zila roste, smer = kam roste (ze steny ven, z podlahy nahoru)
type Zila = { kde: Vector3, smer: Vector3 }
local ZILY: { Zila } = {
	{ kde = Vector3.new(5.7, 2.4, 13), smer = Vector3.new(-1, 0.45, 0) }, -- stena chodby
	{ kde = Vector3.new(-10, 2.6, 11.4), smer = Vector3.new(0, 0.5, 1) }, -- stena salu
	{ kde = Vector3.new(-20, 0, 14.6), smer = Vector3.new(0.1, 1, 0.25) },
	{ kde = Vector3.new(-4.5, 0, 30), smer = Vector3.new(0.15, 1, -0.2) },
	{ kde = Vector3.new(-28.8, 0.6, 20.8), smer = Vector3.new(1, 1.1, 0) },
	{ kde = Vector3.new(4.9, 0.6, 23), smer = Vector3.new(-1, 1.1, 0.1) },
}
local VYSKA = { 2.2, 3, 4.3 } -- hlavni krystal podle velikosti zily

local KDE_OLTAR = Vector3.new(-20.6, 0, 26.6)
-- Kde se netopyr na chvili zastavi. Vsechna mista jsou z podlahy na dosah.
local HRADY = {
	Vector3.new(-18, 5, 17), Vector3.new(-26, 5.5, 24), Vector3.new(-3, 5, 25.5),
	Vector3.new(-7, 5.2, 15.5), Vector3.new(1.6, 5, 18.5),
}
Jeskyne.HRAD = #HRADY

local function svet(povrch: CFrame, p: Vector3): Vector3
	return (Hora.ram(povrch) * CFrame.new(p.X * STRANA, p.Y, p.Z)).Position
end

function Jeskyne.hrad(povrch: CFrame, i: number): Vector3
	return svet(povrch, HRADY[i])
end

function Jeskyne.oltarStred(povrch: CFrame): Vector3
	return svet(povrch, KDE_OLTAR)
end

-- Klient zna jen pivot modelu Cave, coz je Hora.ram. Misto v jeskyni a otazka, jestli je bod uvnitr:
function Jeskyne.bod(ram: CFrame, p: Vector3): Vector3
	return (ram * CFrame.new(p.X * STRANA, p.Y, p.Z)).Position
end

function Jeskyne.uvnitr(ram: CFrame, kde: Vector3): boolean
	local p = ram:PointToObjectSpace(kde)
	local x, z = p.X * STRANA, p.Z
	return p.Y > -3 and p.Y < 16 and z > 3 and z < 34 and x < 7 and (x > -7 or (z > 10 and x > -30))
end

-- Stred salu a jeho rozmery (prach ve vzduchu) a konce krapniku (odtud kape, Shared.Hora)
Jeskyne.STRED = Vector3.new(-12, 5, 21.5)
Jeskyne.ROZMER = Vector3.new(28, 9, 17)
Jeskyne.KRAPNIKY = { Vector3.new(-22, 9, 27), Vector3.new(-18.5, 9.8, 14.5), Vector3.new(-5, 9.4, 28.6), Vector3.new(2.6, 10, 21.6) }

-- Misto na podlaze pred zilou: sem miri naradi a tady hrac stoji
function Jeskyne.pata(povrch: CFrame, i: number): Vector3
	local z = ZILY[i]
	local ven = Vector3.new(z.smer.X, 0, z.smer.Z)
	local posun = if z.kde.Y > 0 then ven.Unit * (1 + Dul.ZILY[i] * 0.4) else Vector3.zero
	return svet(povrch, Vector3.new(z.kde.X, PODLAHA, z.kde.Z) + posun)
end

local function ozdoba(p: Part)
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.CastShadow = false
end

-- Zila. stav = "plna" | "vzacna" | "prazdna", krok = kolik uderu uz schytala (za kazdy ji chybi dva male krystaly).
-- Dily: Rock (skala), Crystal (velky krystal, leskne se diky Controllers/Znacky), Shard_1... a Stub (pahyly).
function Jeskyne.zila(rodic: Instance, povrch: CFrame, i: number, stav: string, krok: number): Model
	local z, velikost = ZILY[i], Dul.ZILY[i]
	local nahoru = Vector3.new(z.smer.X * STRANA, z.smer.Y, z.smer.Z).Unit
	local vpravo = nahoru:Cross(Vector3.zAxis).Unit
	local f = Hora.ram(povrch) * CFrame.fromMatrix(Vector3.new(z.kde.X * STRANA, z.kde.Y, z.kde.Z), vpravo, nahoru)
	local barva = if stav == "vzacna" then ZLATO else Hora.KRYSTALY[(i - 1) % #Hora.KRYSTALY + 1]
	local model = Instance.new("Model")
	model.Name = "Vein_" .. i

	-- Skala, ze ktere krystaly rostou: spodni dil je zapusteny do steny nebo podlahy
	local sirka = 2 + velikost * 0.7
	Studs.dil(model, "Rock", f * CFrame.new(0, -0.1, 0), Vector3.new(sirka, 1.2, sirka * 0.9), SKALA)
	Studs.dil(model, "Rock", f * CFrame.new(0, -1.3, 0), Vector3.new(sirka * 1.25, 1.8, sirka * 1.15), SKALA_TMAVA)

	if stav == "prazdna" then
		for k = 0, 2 do
			local uhel = k * 2.1 + i
			local p = Studs.dil(model, "Stub", f * CFrame.new(math.cos(uhel) * sirka * 0.24, 0.6, math.sin(uhel) * sirka * 0.22), Vector3.new(0.6, 0.5 + k * 0.12, 0.6), barva:Lerp(SKALA_TMAVA, 0.55))
			ozdoba(p)
		end
	else
		local h = VYSKA[velikost] * (if stav == "vzacna" then 1.12 else 1)
		local hlavni = Studs.dil(model, "Crystal", f * CFrame.new(0, h / 2 + 0.3, 0), Vector3.new(h * 0.27, h, h * 0.27), barva)
		hlavni.Material = Enum.Material.Neon
		ozdoba(hlavni)
		if velikost > 1 or stav == "vzacna" then
			local svetlo = Instance.new("PointLight")
			svetlo.Color = barva
			svetlo.Range = 8 + velikost * 2
			svetlo.Brightness = if stav == "vzacna" then 1.6 else 0.8
			svetlo.Shadows = false
			svetlo.Parent = hlavni
		end
		local kolik = 2 * (Dul.zila(i).uderu - 1)
		for k = krok * 2 + 1, kolik do
			local uhel = k / kolik * 2 * math.pi + i
			local v = h * (0.48 + (k % 3) * 0.1)
			local p = Studs.dil(
				model,
				"Shard_" .. k,
				f * CFrame.Angles(0, uhel, 0) * CFrame.new(0, 0.3, sirka * 0.27) * CFrame.Angles(0.42, 0.4, 0) * CFrame.new(0, v / 2, 0),
				Vector3.new(h * 0.19, v, h * 0.19),
				barva:Lerp(BILA, if k % 2 == 0 then 0.12 else 0.32)
			)
			ozdoba(p)
		end
	end
	model.WorldPivot = CFrame.new(Jeskyne.pata(povrch, i))
	model.Parent = rodic
	return model
end

-- Oltar, u ktereho se mazlicci trenuji. AltarCrystal se vznasi (Controllers/Jeskyne, atribut Doma = klidova poloha),
-- k dilu AltarSpot si klient majitele prida vyzvu Train (Controllers/Trenink).
function Jeskyne.oltar(rodic: Instance, povrch: CFrame, napis: string): Model
	local a = CFrame.new(Jeskyne.oltarStred(povrch)) * Hora.ram(povrch).Rotation
	local model = Instance.new("Model")
	model.Name = "Altar"
	Studs.dil(model, "AltarStep", a * CFrame.new(0, 0.25, 0), Vector3.new(6.4, 0.5, 5), OLTAR)
	Studs.dil(model, "AltarStep", a * CFrame.new(0, 0.7, 0.3), Vector3.new(4.8, 0.5, 3.8), OLTAR_SVETLY)
	local pruh = Studs.dil(model, "AltarRune", a * CFrame.new(0, 0.28, -2.52), Vector3.new(3.6, 0.2, 0.12), Hora.KRYSTALY[2])
	pruh.Material = Enum.Material.Neon
	ozdoba(pruh)
	Studs.dil(model, "AltarStand", a * CFrame.new(0, 1.7, 0.4), Vector3.new(1.8, 1.5, 1.8), OLTAR)
	Studs.dil(model, "AltarStand", a * CFrame.new(0, 2.65, 0.4), Vector3.new(2.6, 0.4, 2.6), OLTAR_LEM)
	local krystal = Studs.dil(model, "AltarCrystal", a * CFrame.new(0, 4.6, 0.4) * CFrame.Angles(0, math.pi / 4, 0), Vector3.new(1.1, 2.3, 1.1), Hora.KRYSTALY[2])
	krystal.Material = Enum.Material.Neon
	krystal:SetAttribute("Doma", krystal.CFrame)
	ozdoba(krystal)
	local svetlo = Instance.new("PointLight")
	svetlo.Color = Hora.KRYSTALY[2]
	svetlo.Range, svetlo.Brightness, svetlo.Shadows = 15, 1.2, false
	svetlo.Parent = krystal
	for _, s in { -1, 1 } do
		Studs.dil(model, "AltarPillar", a * CFrame.new(s * 3, 3.2, 1.7), Vector3.new(1, 6.4, 1), OLTAR_SVETLY)
		ozdoba(Studs.dil(model, "AltarBand", a * CFrame.new(s * 3, 4.4, 1.7), Vector3.new(1.16, 0.5, 1.16), OLTAR_LEM))
		Hora.krystaly(model, a, s * 3.1, 0, -1.4, 1.5, Hora.KRYSTALY[1], s * 0.6)
	end
	local deska = Studs.dil(model, "AltarSign", a * CFrame.new(0, 7.1, 1.7), Vector3.new(7.4, 1.5, 0.8), OLTAR)
	Hora.napis(deska, Enum.NormalId.Front, napis, rgb(255, 236, 190))
	local misto = Instance.new("Part")
	misto.Name = "AltarSpot"
	misto.Anchored, misto.CanCollide, misto.CanTouch, misto.CanQuery = true, false, false, false
	misto.Transparency = 1
	misto.Size = Vector3.one
	misto.CFrame = a * CFrame.new(0, 2.6, -1.4)
	misto.Parent = model
	model.WorldPivot = a
	model.Parent = rodic
	return model
end

return Jeskyne
