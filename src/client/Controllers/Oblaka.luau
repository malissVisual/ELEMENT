--!strict
-- Kostkove mraky (24. 12.: lepsi celkova atmosfera). Par mraku slozenych z bilych kostek pluje po vetru nad
-- ostrovy a na lepsi grafice po trave tahne jejich mekky stin. Barvu berou z nalady (Controllers/Nalada), takze
-- rano ruzovi, pri zapadu zlatnou a v noci zmodraji. Jsou jen u tohoto hrace a drzi se kolem kamery.
-- Kdyz kamera vyleti vysoko (stavba, prilet), mraky zpruhledni, at nestoji mezi hracem a ostrovem.
-- Rozpocet: 9 mraku po 4 az 5 dilech (slaba grafika 5), posun desetkrat za sekundu jednim BulkMoveTo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)
local Kvalita = require(script.Parent.Parent.Kvalita)
local Nalada = require(script.Parent.Nalada)
local Vitr = require(script.Parent.Vitr)

local Oblaka = {}

local MRAKU, MRAKU_MALO = 9, 5
local KROK = 0.1
local BARVENI = 0.6 -- sekund mezi upravami barvy
local POLE = 460 -- pul strany ctverce kolem kamery, ve kterem mraky pluji
local OKRAJ = 90 -- na kraji pole mrak zmizi a na protejsim se vynori
local RYCHLOST = 1.7
local VYSKA_OD, VYSKA_DO = 105, 160
local KAMERA_OD, KAMERA_DO = 50, 85 -- v teto vysce kamery mraky mizi

-- x, y, z, sirka, vyska, hloubka: ploche dno, nahore schody z kostek
local TVARY: { { { number } } } = {
	{ { 0, 0, 0, 34, 6, 20 }, { -4, 6, 1, 20, 6, 14 }, { 11, 5, -2, 10, 4, 10 }, { -20, -1, 2, 10, 4, 12 } },
	{ { 0, 0, 0, 26, 6, 16 }, { 5, 6, 0, 14, 6, 12 }, { -9, 5, 1, 10, 4, 10 }, { 17, -1, -1, 12, 4, 10 }, { 4, 11, 0, 8, 4, 8 } },
	{ { 0, 0, 0, 40, 4, 18 }, { -8, 4, 0, 18, 6, 14 }, { 9, 4, 1, 14, 4, 12 }, { 24, -1, 0, 10, 2, 10 } },
}

type Mrak = {
	dily: { Part },
	odsazeni: { CFrame },
	x: number, -- misto v poli, bez posunu vetrem
	z: number,
	vyska: number,
	natoceni: CFrame,
	rychlost: number,
	pruhlednost: number,
}

local mraky: { Mrak } = {}

local function novy(slozka: Folder, i: number, celkem: number, nahoda: Random): Mrak
	local tvar = TVARY[(i - 1) % #TVARY + 1]
	local mira = nahoda:NextNumber(0.8, 1.35)
	local dily: { Part } = {}
	local odsazeni: { CFrame } = {}
	for k, d in tvar do
		local p = Studs.dil(slozka, "BrickCloud", CFrame.new(0, 400, 0), Vector3.new(d[4], d[5], d[6]) * mira, Color3.new(1, 1, 1))
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Transparency = 1
		dily[k] = p
		odsazeni[k] = CFrame.new(Vector3.new(d[1], d[2], d[3]) * mira)
	end
	-- Rovnomerne po poli: rada po vetru, stridave na obe strany
	return {
		dily = dily,
		odsazeni = odsazeni,
		x = (i / celkem * 2 - 1) * POLE + nahoda:NextNumber(-30, 30),
		z = ((i * 0.618) % 1 * 2 - 1) * POLE,
		vyska = nahoda:NextNumber(VYSKA_OD, VYSKA_DO),
		natoceni = CFrame.Angles(0, nahoda:NextInteger(0, 3) * math.pi / 2, 0),
		rychlost = nahoda:NextNumber(0.8, 1.2),
		pruhlednost = 1,
	}
end

local function doPole(x: number): number
	return (x + POLE) % (2 * POLE) - POLE
end

function Oblaka.start()
	Kvalita.poPriletu()
	local slozka = Instance.new("Folder")
	slozka.Name = "BrickClouds"
	slozka.Parent = workspace
	local nahoda = Random.new(24) -- stejne mraky u vsech
	local celkem = if Kvalita.uroven() > 4 then MRAKU else MRAKU_MALO
	for i = 1, celkem do
		mraky[i] = novy(slozka, i, celkem, nahoda)
		task.wait() -- jeden za snimek
	end

	local dily: { BasePart } = {}
	local kam: { CFrame } = {}
	local odBarvy = BARVENI
	local barva = Color3.new(1, 1, 1)
	local stin = false
	while true do
		odBarvy += task.wait(KROK)
		local kamera = workspace.CurrentCamera
		if not kamera then
			continue
		end
		local oko = kamera.CFrame.Position
		local ted = workspace:GetServerTimeNow() % 100000
		local vysoko = math.clamp((oko.Y - KAMERA_OD) / (KAMERA_DO - KAMERA_OD), 0, 1)
		local skryte = math.max(vysoko, Nalada.misto("jeskyne"))
		table.clear(dily)
		table.clear(kam)
		for _, m in mraky do
			local posun = Vitr.SMER * (ted * RYCHLOST * m.rychlost)
			local dx, dz = doPole(m.x + posun.X - oko.X), doPole(m.z + posun.Z - oko.Z)
			local kraj = math.max(math.abs(dx), math.abs(dz))
			local pruhlednost = math.max(skryte, math.clamp((kraj - (POLE - OKRAJ)) / OKRAJ, 0, 1))
			pruhlednost = if pruhlednost > 0.99 then 1 else math.floor(pruhlednost * 20 + 0.5) / 20
			if pruhlednost ~= m.pruhlednost then
				m.pruhlednost = pruhlednost
				for _, p in m.dily do
					p.Transparency = pruhlednost
				end
			end
			if pruhlednost < 1 then
				local stred = CFrame.new(oko.X + dx, m.vyska, oko.Z + dz) * m.natoceni
				for k, p in m.dily do
					table.insert(dily, p)
					table.insert(kam, stred * m.odsazeni[k])
				end
			end
		end
		if #dily > 0 then
			workspace:BulkMoveTo(dily, kam, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if odBarvy >= BARVENI then
			odBarvy = 0
			local nova = Nalada.vzhled().barvy.kostky
			local rozdil = math.abs(nova.R - barva.R) + math.abs(nova.G - barva.G) + math.abs(nova.B - barva.B)
			local chceStin = Kvalita.uroven() >= 7
			if rozdil > 0.012 or chceStin ~= stin then
				barva, stin = nova, chceStin
				for _, m in mraky do
					for k, p in m.dily do
						p.Color = nova
						p.CastShadow = stin and k <= 2 -- dva nejvetsi dily staci
					end
				end
			end
		end
	end
end

return Oblaka
