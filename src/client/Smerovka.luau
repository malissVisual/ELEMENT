--!strict
-- Zlate sipky do sveta: velka sipka dolu nad cilem a male na zem, ktere k nemu bezi. Pouziva je zacatek hry
-- (Controllers/Prilet, cesta s vejcem k vezi) a stopa k dalsimu kroku (Controllers/Stopa).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)
local Sceny = require(script.Parent.Sceny)

local Smerovka = {}

local function dil(rodic: Instance, misto: CFrame, velikost: Vector3, barva: Color3): Part
	local p = Studs.dil(rodic, "Arrow", misto, velikost, barva)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function model(rodic: Instance, jmeno: string): Model
	local m = Instance.new("Model")
	m.Name = jmeno
	m.WorldPivot = CFrame.identity
	m.Parent = rodic
	return m
end

-- Sipka dolu z kostek: drik a tri patra hrotu, spicka je v pivotu. Vysoka 5,8 studu.
function Smerovka.dolu(rodic: Instance): Model
	local sipka = model(rodic, "GoalArrow")
	for i, sirka in { 1, 2.4, 3.8 } do
		dil(sipka, CFrame.new(0, i - 0.5, 0), Vector3.new(sirka, 1, 1.2), if i == 1 then Color3.fromRGB(255, 238, 150) else Sceny.ZLATA)
	end
	dil(sipka, CFrame.new(0, 4.4, 0), Vector3.new(1.6, 2.8, 1.2), Sceny.ZLATA)
	return sipka
end

-- Sipka na zem: dve sikma ramena, spicka miri k -Z modelu
function Smerovka.naZemi(rodic: Instance): Model
	local sipka = model(rodic, "GroundArrow")
	for _, strana in { -1, 1 } do
		local rameno = dil(sipka, CFrame.new(strana * 0.55, 0, 0.45) * CFrame.Angles(0, strana * math.rad(45), 0), Vector3.new(0.5, 0.12, 1.7), Sceny.ZLATA)
		rameno.Material = Enum.Material.Neon
		rameno.TopSurface = Enum.SurfaceType.Smooth
	end
	return sipka
end

function Smerovka.pruhlednost(sipka: Model, kolik: number)
	for _, d in sipka:GetChildren() do
		if d:IsA("BasePart") then
			d.Transparency = kolik
		end
	end
end

return Smerovka
