--!strict
-- Trofeje z pribehu (napad autora N6, 20. 12.). Etapy, strazci a odmeny jsou v Shared.Boj a souboj
-- pocita Systems/Souboje. Tady se postup ukazuje ve svete: na korune zadni zdi areny stoji ctyri
-- podstavce, a za kazdeho porazeneho strazce (a nakonec krale) na jeden pribude zlaty pohar s kamenem
-- v barve strazce a jeho jmenem. Vidi je majitel i navsteva, takze je co ukazat.
-- Trofeje jsou vlastni model vedle modelu Arena: prestavi se jen pri zmene postupu nebo mista areny.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Pribeh = {}

local JMENO = "Trophies"
local KAMEN = Color3.fromRGB(76, 80, 90)
local ZLATA = Color3.fromRGB(255, 214, 90)
local FONT = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
-- Kde na zadni zdi podstavce stoji (x vzhledem ke stredu areny). Koruna zdi ma mezi 1 a 3 mezeru.
local MISTA_X = { -6.5, -3.5, -0.5, 5.5 }
local VRCH_ZDI = 3.1

-- Strazci v poradi, v jakem je hrac potka
local strazci: { { patro: number, etapa: Boj.Etapa } } = {}
for patro = 1, Boj.POCET_PATER do
	local etapa = Boj.etapa(patro)
	if etapa.strazce then
		table.insert(strazci, { patro = patro, etapa = etapa })
	end
end

local function dil(model: Model, jmeno: string, misto: CFrame, y0: number, y1: number, strana: number, barva: Color3): Part
	local p = Studs.dil(model, jmeno, misto * CFrame.new(0, (y0 + y1) / 2, 0), Vector3.new(strana, y1 - y0, strana), barva)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

local function trofej(model: Model, misto: CFrame, etapa: Boj.Etapa, ziskana: boolean, poradi: number, korun: number)
	dil(model, "Base", misto, 0, 0.4, 1.8, KAMEN)
	if not ziskana then
		return -- prazdny podstavec ceka na dalsiho strazce
	end
	local m = if etapa.kral then 1.75 else 1.4 -- pohar ma byt videt od brany areny
	dil(model, "Stem", misto, 0.4, 0.4 + 0.7 * m, 0.45 * m, ZLATA)
	dil(model, "Cup", misto, 0.4 + 0.7 * m, 0.4 + 1.5 * m, 1.2 * m, ZLATA)
	local druh = Druhy.najit(etapa.druh)
	local kamen = dil(model, "Gem", misto, 0.4 + 1.5 * m, 0.4 + 2.1 * m, 0.6 * m, if druh then druh.barva else ZLATA)
	kamen.Material = Enum.Material.Neon
	kamen.CastShadow = false
	kamen.CFrame *= CFrame.Angles(0, math.pi / 4, 0)
	if etapa.kral then
		-- Kral ma na poharu korunku
		for _, uhel in { 0, math.pi / 2 } do
			local hrot = dil(model, "Crown", misto, 0.4 + 2.1 * m, 0.4 + 2.5 * m, 0.3, ZLATA)
			hrot.Size = Vector3.new(1.5, hrot.Size.Y, 0.3)
			hrot.CFrame *= CFrame.Angles(0, uhel, 0)
		end
		-- Koruny z odvet krale (T42): zlate kaminky v rade na predni hrane podstavce, vidi je i navsteva
		for k = 1, korun do
			local kaminek = dil(model, "CrownPip", misto * CFrame.new((k - (korun + 1) / 2) * 0.34, 0, -0.72), 0.4, 0.66, 0.26, ZLATA)
			kaminek.Material = Enum.Material.Neon
			kaminek.CastShadow = false
		end
	end
	local tabule = Instance.new("BillboardGui")
	tabule.Name = "Label"
	-- Pohary stoji 3 study od sebe: jmena jsou uzsi a kazde druhe vys, at se neprekryvaji
	tabule.Size = UDim2.fromScale(4.4, 0.85)
	tabule.StudsOffset = Vector3.new(0, 1.3 * m + (if poradi % 2 == 0 then 1 else 0), 0)
	tabule.MaxDistance = 45
	tabule.Parent = kamen
	local popis = Instance.new("TextLabel")
	popis.Size = UDim2.fromScale(1, 1)
	popis.BackgroundTransparency = 1
	popis.FontFace = FONT
	popis.TextScaled = true
	popis.TextColor3 = ZLATA
	popis.Text = etapa.jmeno or ""
	popis.Parent = tabule
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = Color3.fromRGB(30, 30, 30)
	obrys.Parent = popis
end

local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local stare = ostrov.obsah:FindFirstChild(JMENO)
	local arena = ostrov.obsah:FindFirstChild("Arena")
	if not arena or not arena:IsA("Model") then
		if stare then
			stare:Destroy()
		end
		return
	end
	local misto = arena:GetPivot() -- stred areny na trave, otoceny s arenou
	local p = misto.Position
	local _, uhel = misto:ToOrientation()
	local podpis = `{Boj.porazenychStrazcu(data.patro)}|{data.kral}|{math.round(p.X * 10)},{math.round(p.Y * 10)},{math.round(p.Z * 10)},{math.round(math.deg(uhel))}`
	if stare and stare:GetAttribute("Podpis") == podpis then
		return
	end
	if stare then
		stare:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = JMENO
	model:SetAttribute("Podpis", podpis)
	model:SetAttribute("Ziskano", Boj.porazenychStrazcu(data.patro))
	model:SetAttribute("Korun", data.kral)
	local z = Arena.STRANA / 2 - 0.8
	for i, s in strazci do
		local x = MISTA_X[i]
		if x then
			trofej(model, misto * CFrame.new(x, VRCH_ZDI, z), s.etapa, data.patro >= s.patro, i, if s.etapa.kral then data.kral else 0)
		end
	end
	model.WorldPivot = misto
	model.Parent = ostrov.obsah
end

function Pribeh.start()
	Tvorove.pridatStavitele(postavit)
end

return Pribeh
