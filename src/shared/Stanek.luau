--!strict
-- Stanek se svacinami v levem rohu u mola, naproti vezi (zadani autora 24. 12.: "davas snacky jine nez food,
-- ktere kupujes na rohu na ostrove"). Tady je jen misto a vzhled. Cenu a nakup urcuje Systems/Prani.
-- Stoji v pruhu u plotu, kde se nestavi (Obrys.OKRAJ), takze nevadi zadne stavbe ani starym profilum.
local Hora = require(script.Parent.Hora)
local Studs = require(script.Parent.Studs)

local Stanek = {}
local rgb = Color3.fromRGB

local DREVO, TRAM, DESKA = rgb(96, 66, 46), rgb(150, 100, 62), rgb(214, 156, 92)
local CERVENA, KREM, RUZOVA = rgb(230, 78, 84), rgb(255, 243, 214), rgb(255, 150, 186)
local TESTO, TESTO_TMAVE, COKOLADA = rgb(232, 168, 92), rgb(196, 126, 62), rgb(98, 58, 38)

-- Pulty miri do ostrova k ceste
function Stanek.misto(povrch: CFrame): CFrame
	return povrch * CFrame.lookAt(Vector3.new(24, 0, -60.2), Vector3.new(12, 0, -44))
end

-- Kostkova susenka s cokoladou, lici k mistni -Z. velikost = prumer ve studech.
function Stanek.susenka(rodic: Instance, m: CFrame, velikost: number): { Part }
	local v = velikost / 6
	local dily: { Part } = {}
	local function dil(x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3)
		local p = Studs.dil(rodic, "Cookie", m * CFrame.new(x * v, y * v, z * v), Vector3.new(sx, sy, sz) * v, barva)
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		table.insert(dily, p)
	end
	dil(0, 0, 0, 6, 4, 1.4, TESTO)
	dil(0, 0, 0.02, 4, 6, 1.36, TESTO)
	dil(0, -2.5, -0.05, 4, 1, 1.4, TESTO_TMAVE)
	for _, k in { { -1.6, 1.2 }, { 1, 1.8 }, { 0.2, -0.2 }, { 2, -0.6 }, { -1.8, -1.3 } } do
		dil(k[1], k[2], -0.75, 1, 1, 0.5, COKOLADA)
	end
	return dily
end

-- m = zem pod stankem, pult miri k mistni -Z
function Stanek.postavit(m: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "SnackStand"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local function dil(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3): Part
		return Studs.dil(model, jmeno, m * CFrame.new(x, y, z), Vector3.new(sx, sy, sz), barva)
	end
	dil("Floor", 0, 0.15, 0, 8, 0.3, 4.6, TRAM)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			dil("Post", sx * 3.7, 3.4, sz * 2, 0.6, 6.4, 0.6, DREVO)
		end
	end
	-- Pult
	model.PrimaryPart = dil("Counter", 0, 1.4, -1.6, 7.4, 2.2, 1.2, DESKA)
	dil("CounterTop", 0, 2.65, -1.7, 8, 0.3, 1.8, TRAM)
	for i = -1, 1 do
		dil("Panel", i * 2.3, 1.4, -2.25, 1.7, 1.5, 0.14, if i == 0 then RUZOVA else CERVENA)
	end
	-- Zadni stena a police se svacinami
	dil("Back", 0, 3.2, 2.05, 6.8, 5.8, 0.4, DESKA)
	dil("Shelf", 0, 3.6, 1.5, 6.6, 0.25, 0.9, DREVO)
	for i = 1, 4 do
		local x = -3.6 + i * 1.45
		dil("Jar", x, 4.15, 1.5, 0.9, 0.9, 0.7, if i % 2 == 0 then RUZOVA else KREM)
		dil("Lid", x, 4.7, 1.5, 1, 0.25, 0.8, CERVENA)
	end
	-- Pruhovana markyza ve dvou schodech
	for i = 1, 8 do
		local x, barva = -4.5 + i, if i % 2 == 0 then KREM else CERVENA
		dil("Awning", x, 6.95, 0.6, 1, 0.5, 3.6, barva)
		dil("Awning", x, 6.5, -1.7, 1, 0.5, 2, barva)
		dil("Awning", x, 6.05, -2.85, 1, 0.8, 0.5, barva)
	end
	-- Na pultu talir se susenkami, nad stresnim napisem velka susenka: je videt uz od mola
	dil("Plate", -2.2, 2.9, -1.8, 1.8, 0.2, 1.3, KREM)
	for i = 0, 1 do
		Stanek.susenka(model, m * CFrame.new(-2.5 + i * 0.6, 3.15 + i * 0.25, -1.8) * CFrame.Angles(math.pi / 2, 0, 0), 1.1)
	end
	local cedule = dil("Sign", 0, 8.1, -0.6, 5.6, 1.7, 0.5, DREVO)
	Hora.napis(cedule, Enum.NormalId.Front, "SNACKS", rgb(255, 224, 150))
	Stanek.susenka(model, m * CFrame.new(0, 10.4, -0.6), 3)

	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "Buy"
	vyzva.MaxActivationDistance = 9
	vyzva.RequiresLineOfSight = false
	vyzva.Parent = model.PrimaryPart
	return model
end

return Stanek
