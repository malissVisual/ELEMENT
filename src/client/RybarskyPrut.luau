--!strict
-- Prut, vlasec a splavek jednoho rybare (Controllers/Rybareni). Vsechno jsou ukotvene dily jen u tohoto hrace:
-- drzadlo lezi v dlani postavy, tri clanky prutu se ohybaji k vode a vlasec je Beam ze spicky ke splavku.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)

local RybarskyPrut = {}

export type Prut = {
	slozka: Folder,
	dily: { BasePart },
	ramy: { CFrame },
	spicka: Attachment,
	uvaz: Attachment,
	vlasec: Beam,
	konec: Vector3, -- kde je spicka prutu
}

local rgb = Color3.fromRGB
local DOLU = CFrame.fromMatrix(Vector3.zero, -Vector3.yAxis, Vector3.xAxis) -- osa X dolu: tim smerem se vlasec prohne
local CLANEK = 1.75
-- 1 drzadlo, 2 navijak, 3 az 5 clanky, 6 az 8 splavek
local DILY: { { v: Vector3, barva: Color3 } } = {
	{ v = Vector3.new(0.28, 0.28, 1.3), barva = rgb(96, 60, 44) },
	{ v = Vector3.new(0.34, 0.42, 0.42), barva = rgb(64, 148, 240) },
	{ v = Vector3.new(0.18, 0.18, CLANEK), barva = rgb(224, 150, 72) },
	{ v = Vector3.new(0.13, 0.13, CLANEK), barva = rgb(240, 182, 96) },
	{ v = Vector3.new(0.09, 0.09, CLANEK), barva = rgb(255, 249, 223) },
	{ v = Vector3.new(0.56, 0.3, 0.56), barva = rgb(234, 73, 65) },
	{ v = Vector3.new(0.56, 0.26, 0.56), barva = rgb(255, 249, 223) },
	{ v = Vector3.new(0.12, 0.5, 0.12), barva = rgb(20, 32, 57) },
}

function RybarskyPrut.novy(rodic: Instance, misto: Vector3): Prut
	local slozka = Instance.new("Folder")
	slozka.Name = "FishingRod"
	local dily: { BasePart }, ramy: { CFrame } = {}, {}
	for i, d in DILY do
		local p = Studs.dil(slozka, "Rod", CFrame.new(misto), d.v, d.barva)
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		if i > 2 then
			p.Material = Enum.Material.SmoothPlastic
		end
		dily[i], ramy[i] = p, p.CFrame
	end
	local kotva = Instance.new("Part")
	kotva.Name = "Line"
	kotva.Anchored, kotva.CanCollide, kotva.CanTouch, kotva.CanQuery = true, false, false, false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.CFrame = CFrame.new(misto)
	kotva.Parent = slozka
	local spicka, uvaz, vlasec = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	spicka.Parent, uvaz.Parent = kotva, kotva
	vlasec.Attachment0, vlasec.Attachment1 = spicka, uvaz
	vlasec.FaceCamera = true
	vlasec.Segments = 10
	vlasec.Width0, vlasec.Width1 = 0.06, 0.06
	vlasec.Color = ColorSequence.new(rgb(244, 250, 255))
	vlasec.Transparency = NumberSequence.new(0.15)
	vlasec.LightInfluence = 0.4
	vlasec.Parent = kotva
	slozka.Parent = rodic
	return { slozka = slozka, dily = dily, ramy = ramy, spicka = spicka, uvaz = uvaz, vlasec = vlasec, konec = misto }
end

-- dlan = kde se drzi, smer = vodorovne k vode, zdvih = uhel nad vodorovnou rovinou, ohyb = o kolik se spicka skloni.
-- Vraci polohu spicky.
function RybarskyPrut.drzet(p: Prut, dlan: Vector3, smer: Vector3, zdvih: number, ohyb: number): Vector3
	local zaklad = CFrame.lookAt(dlan, dlan + smer)
	local osa = zaklad * CFrame.Angles(zdvih, 0, 0)
	p.ramy[1] = osa * CFrame.new(0, 0, 0.1)
	p.ramy[2] = osa * CFrame.new(0, -0.3, -0.35)
	local bod = (osa * CFrame.new(0, 0, -0.5)).Position
	for i = 1, 3 do
		local clanek = zaklad.Rotation * CFrame.Angles(zdvih - ohyb * i / 3, 0, 0)
		local dal = bod + clanek.LookVector * CLANEK
		p.ramy[2 + i] = clanek + (bod + dal) / 2
		bod = dal
	end
	p.konec = bod
	return bod
end

function RybarskyPrut.splavek(p: Prut, misto: Vector3, naklon: CFrame)
	local m = CFrame.new(misto) * naklon
	p.ramy[6] = m * CFrame.new(0, 0.22, 0)
	p.ramy[7] = m * CFrame.new(0, -0.06, 0)
	p.ramy[8] = m * CFrame.new(0, 0.56, 0)
end

-- prohnuti = o kolik studu se vlasec prohne (0 = napnuty)
function RybarskyPrut.kreslit(p: Prut, videtVlasec: boolean, prohnuti: number)
	workspace:BulkMoveTo(p.dily, p.ramy, Enum.BulkMoveMode.FireCFrameChanged)
	p.spicka.WorldCFrame = DOLU + p.konec
	p.uvaz.WorldCFrame = DOLU + p.ramy[8].Position
	p.vlasec.CurveSize0 = prohnuti
	p.vlasec.Enabled = videtVlasec
end

return RybarskyPrut
