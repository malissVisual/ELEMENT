--!strict
-- Hrad lihne (zadani autora 19. 12.: "neco jako hrad, kde se ti lihnou vejce").
-- Vlastni navrh ve studs stylu: ctyri vezicky, hradby s branou smerem ke spawnu a uprostred
-- vysoka vez s hnizdem a vejcem. Strechy a vlajky maji barvu zivlu vejce. Kolem hnizda je osm krystalu,
-- ktere se rozsveci podle toho, jak blizko je vylihnuti. Kdyz je vejce hotove, zazari majaky.
-- Druha lihen (pass) je mensi basta se stejnym hnizdem.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local HarborKit = require(ReplicatedStorage.Shared.HarborKit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Tvary = require(ReplicatedStorage.Shared.Tvary)

local Hrad = {}

Hrad.KRYSTALU = 8
Hrad.PUDORYS = 8 -- strana hradu ve studech (stoji uprostred ostrova mezi vybehy)

local KAMEN = Color3.fromRGB(163, 162, 165)
local KAMEN_TMAVY = Color3.fromRGB(120, 120, 128)
local SLAMA = Color3.fromRGB(226, 190, 96)
local STRECHA = Color3.fromRGB(196, 78, 60) -- prazdny hrad ma cervene strechy
local ZHASNUTO = Color3.fromRGB(70, 72, 84)
local ZLATA = Color3.fromRGB(255, 214, 90)
local DREVO = Color3.fromRGB(124, 92, 70)

local function dil(model: Model, jmeno: string, povrch: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	return Studs.dil(model, jmeno, povrch * CFrame.new(x, spodek + vyska / 2, z), Vector3.new(sx, vyska, sz), barva)
end

-- Stupnovita strecha (vystupky jsou jen na kvadrech) a na spici majak
local function strecha(model: Model, povrch: CFrame, x: number, spodek: number, z: number, strana: number, barva: Color3)
	local y = spodek
	for s = strana, 2, -1 do
		dil(model, "Roof", povrch, x, y, z, s, 1, s, barva)
		y += 1
	end
	local majak = dil(model, "Beacon", povrch, x, y, z, 1, 1, 1, ZHASNUTO)
	majak.CanCollide = false
end

local function vlajka(model: Model, povrch: CFrame, x: number, spodek: number, z: number, barva: Color3)
	local zerd = dil(model, "Pole", povrch, x, spodek, z, 0.4, 4, 0.4, DREVO)
	zerd.CanCollide = false
	local latka = dil(model, "Flag", povrch, x + 1.2, spodek + 2.4, z, 2, 1.4, 0.2, barva)
	latka.CanCollide = false
end

-- Hnizdo s osmi krystaly. Vraci vysku, ve ktere lezi vejce.
local function hnizdo(model: Model, povrch: CFrame, spodek: number): number
	dil(model, "Dais", povrch, 0, spodek, 0, 6, 2, 6, KAMEN_TMAVY)
	local slama = dil(model, "Hnizdo", povrch, 0, spodek + 2, 0, 4, 1, 4, SLAMA)
	slama.Material = Enum.Material.Plastic
	-- Krystaly po obvodu stupne, poradi po smeru hodinovych rucicek od brany
	local mista = { { 0, -2.5 }, { 2.5, -2.5 }, { 2.5, 0 }, { 2.5, 2.5 }, { 0, 2.5 }, { -2.5, 2.5 }, { -2.5, 0 }, { -2.5, -2.5 } }
	for i, m in mista do
		local krystal = dil(model, "Crystal_" .. i, povrch, m[1], spodek + 2, m[2], 1, 1, 1, ZHASNUTO)
		krystal.CanCollide = false
	end
	return spodek + 3
end

-- Postavi hrad (nebo mensi bastu) s vejcem daneho druhu. druh = nil je prazdna lihen.
function Hrad.postavit(povrch: CFrame, jmeno: string, druh: Druhy.Druh?, basta: boolean?): Model
	local model = Instance.new("Model")
	model.Name = jmeno
	model:SetAttribute("Druh", if druh then druh.id else "")
	model:SetAttribute("Sviti", -1)
	local barva = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else STRECHA

	local vyskaVejce: number
	if basta then
		dil(model, "Base", povrch, 0, 0, 0, 8, 1, 8, KAMEN)
		for _, roh in { { -3.5, -3.5 }, { 3.5, -3.5 }, { -3.5, 3.5 }, { 3.5, 3.5 } } do
			dil(model, "Post", povrch, roh[1], 1, roh[2], 1, 3, 1, KAMEN)
			strecha(model, povrch, roh[1], 4, roh[2], 2, barva)
		end
		vyskaVejce = hnizdo(model, povrch, 1)
	else
		-- Pudorys 8 x 8 se vejde do krizovatky mezi vybehy (ty zacinaji 4,25 studu od stredu).
		-- Hrad proto roste do vysky: vejce lezi na vrcholu stredni veze.
		dil(model, "Base", povrch, 0, 0, 0, 8, 1, 8, KAMEN)
		dil(model, "Step", povrch, 0, 0, -4.5, 4, 0.5, 1, KAMEN_TMAVY)
		-- Vezicky v rozich
		for _, roh in { { -3, -3 }, { 3, -3 }, { -3, 3 }, { 3, 3 } } do
			dil(model, "Tower", povrch, roh[1], 1, roh[2], 2, 4, 2, KAMEN)
			strecha(model, povrch, roh[1], 5, roh[2], 3, barva)
		end
		-- Hradby s cimburim vzadu a po stranach, vpredu (smerem ke spawnu) brana
		dil(model, "Wall", povrch, 0, 1, 3.5, 4, 3, 1, KAMEN)
		dil(model, "Wall", povrch, -3.5, 1, 0, 1, 3, 4, KAMEN)
		dil(model, "Wall", povrch, 3.5, 1, 0, 1, 3, 4, KAMEN)
		for _, posun in { -1.5, 1.5 } do
			dil(model, "Merlon", povrch, posun, 4, 3.5, 1, 1, 1, KAMEN)
			dil(model, "Merlon", povrch, -3.5, 4, posun, 1, 1, 1, KAMEN)
			dil(model, "Merlon", povrch, 3.5, 4, posun, 1, 1, 1, KAMEN)
		end
		dil(model, "Arch", povrch, 0, 4, -3.5, 4, 1, 1, KAMEN_TMAVY)
		vlajka(model, povrch, 0, 5, -3.5, barva)
		-- Stredni vez s dvermi; hnizdo je nahore, aby bylo vejce videt odevsad
		dil(model, "Keep", povrch, 0, 1, 0, 4, 7, 4, KAMEN)
		dil(model, "Corbel", povrch, 0, 8, 0, 5, 1, 5, KAMEN_TMAVY)
		local dvere = dil(model, "Door", povrch, 0, 1, -2.1, 2, 3, 0.2, DREVO)
		dvere.CanCollide = false
		vyskaVejce = hnizdo(model, povrch, 9)
	end

	if druh then
		-- Vejce ze sady HarborKit; druh bez modelu dostane hranate vejce v barve druhu
		local vejce = Tvary.elipsoidy(HarborKit.create("egg_" .. druh.id, povrch * CFrame.new(0, vyskaVejce - 0.2, 0), 1))
		if vejce then
			vejce.Name = "Vejce"
			vejce.Parent = model
		else
			local nahradni = dil(model, "Vejce", povrch, 0, vyskaVejce, 0, 3, 4, 3, druh.barva)
			nahradni.CanCollide = false
		end
	end
	return model
end

-- Rozsviti krystaly podle postupu lihnuti (podil 0 az 1). Hotove vejce rozzari i majaky.
-- Meni dily jen tehdy, kdyz se pocet rozsvicenych zmenil.
function Hrad.postup(model: Model, druh: Druhy.Druh?, podil: number)
	local hotovo = druh ~= nil and podil >= 1
	local sviti = if druh then math.clamp(math.floor(podil * Hrad.KRYSTALU), 0, Hrad.KRYSTALU) else 0
	local klic = if hotovo then Hrad.KRYSTALU + 1 else sviti
	if model:GetAttribute("Sviti") == klic then
		return
	end
	model:SetAttribute("Sviti", klic)
	local barva = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else ZHASNUTO
	for _, prvek in model:GetChildren() do
		if not prvek:IsA("BasePart") then
			continue
		end
		local cislo = tonumber(prvek.Name:match("^Crystal_(%d+)$"))
		if cislo then
			local zapnuto = cislo <= sviti
			prvek.Color = if hotovo then ZLATA elseif zapnuto then barva else ZHASNUTO
			prvek.Material = if zapnuto then Enum.Material.Neon else Enum.Material.Plastic
		elseif prvek.Name == "Beacon" then
			prvek.Color = if hotovo then ZLATA else ZHASNUTO
			prvek.Material = if hotovo then Enum.Material.Neon else Enum.Material.Plastic
			local svetlo = prvek:FindFirstChildOfClass("PointLight")
			if hotovo and not svetlo then
				local nove = Instance.new("PointLight")
				nove.Color = ZLATA
				nove.Range = 9
				nove.Brightness = 0.5
				nove.Parent = prvek
			elseif svetlo and not hotovo then
				svetlo:Destroy()
			end
		end
	end
end

return Hrad
