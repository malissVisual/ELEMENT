--!strict
-- Hrad lihne (zadani autora 19. 12.: "neco jako hrad, kde se ti lihnou vejce", nahore
-- "hnizdo, jako ma cap"). Vlastni navrh ve studs stylu: ctyri vezicky, hradby s branou smerem
-- ke spawnu a uprostred vysoka vez s velkym hnizdem z vetvi. Dalsi hnizda (vylepseni hradu)
-- sedi na dvou prednich vezickach. V okraji hnizda jsou kameny, ktere se rozsveci podle toho,
-- jak blizko je vylihnuti. Kdyz je vejce v hlavnim hnizde hotove, zazari majaky na zadnich vezich.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local HarborKit = require(ReplicatedStorage.Shared.HarborKit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Tvary = require(ReplicatedStorage.Shared.Tvary)

local Hrad = {}

Hrad.PUDORYS = 8 -- strana hradu ve studech (vejde se do krizovatky mezi vybehy)
Hrad.MAX_HNIZD = 3

local KAMEN = Color3.fromRGB(163, 162, 165)
local KAMEN_TMAVY = Color3.fromRGB(120, 120, 128)
local SLAMA = Color3.fromRGB(226, 190, 96)
local STRECHA = Color3.fromRGB(196, 78, 60) -- prazdny hrad ma cervene strechy
local ZHASNUTO = Color3.fromRGB(70, 72, 84)
local ZLATA = Color3.fromRGB(255, 214, 90)
local DREVO = Color3.fromRGB(124, 92, 70)
local VETEV = Color3.fromRGB(104, 74, 52)
local VETEV_SVETLA = Color3.fromRGB(150, 112, 74)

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

-- Vetev trcici z hnizda (jen na ozdobu)
local function vetev(model: Model, misto: CFrame, delka: number, barva: Color3)
	local v = Studs.dil(model, "Twig", misto, Vector3.new(0.35, 0.35, delka), barva)
	v.CanCollide = false
end

-- Capi hnizdo cislo n: miska z vetvi se slamou. Stred dna je v `misto`, pul = polovina strany misky.
-- V okraji je `kamenu` kamenu Crystal_<n>_<i>, ktere ukazuji postup lihnuti. Vraci vysku dna pro vejce.
local function hnizdo(model: Model, misto: CFrame, n: number, pul: number, velke: boolean): number
	local strana = pul * 2
	local dno = Studs.dil(model, "NestBase", misto * CFrame.new(0, 0.5, 0), Vector3.new(strana, 1, strana), VETEV)
	dno.CanCollide = false
	local slama = Studs.dil(model, "Hnizdo", misto * CFrame.new(0, 1.3, 0), Vector3.new(strana - 2, 0.6, strana - 2), SLAMA)
	slama.CanCollide = false
	local okraj = pul - 0.5
	local cislo = 0
	local function kamen(x: number, z: number)
		cislo += 1
		local k = Studs.dil(model, `Crystal_{n}_{cislo}`, misto * CFrame.new(x, 1.5, z), Vector3.new(1, 1, 1), VETEV)
		k.CanCollide = false
	end
	local function klacek(x: number, z: number, i: number)
		local vyska = if i % 2 == 0 then 0.8 else 1.2
		local k = Studs.dil(model, "Rim", misto * CFrame.new(x, 1 + vyska / 2, z), Vector3.new(1, vyska, 1), if i % 2 == 0 then VETEV_SVETLA else VETEV)
		k.CanCollide = false
	end
	if velke then
		-- Obvod 5 x 5: v rozich a uprostred stran kameny, mezi nimi klacky (po smeru hodin od brany)
		local obvod = { { 0, -1 }, { 1, -1 }, { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 } }
		for i, o in obvod do
			kamen(o[1] * okraj, o[2] * okraj)
			local dalsi = obvod[i % #obvod + 1]
			klacek((o[1] + dalsi[1]) / 2 * okraj, (o[2] + dalsi[2]) / 2 * okraj, i)
		end
		for i, uhel in { 20, 95, 160, 215, 290, 340 } do
			local smer = misto * CFrame.Angles(0, math.rad(uhel), 0)
			vetev(model, smer * CFrame.new(0, 1.1 + (i % 3) * 0.25, -(pul + 0.4)) * CFrame.Angles(math.rad(18), math.rad(i * 37), 0), 2.6, if i % 2 == 0 then VETEV_SVETLA else VETEV)
		end
	else
		-- Male hnizdo 3 x 3: ctyri kameny v rozich, klacky mezi nimi
		for i, o in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			kamen(o[1] * okraj, o[2] * okraj)
		end
		for i, o in { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } } do
			klacek(o[1] * okraj, o[2] * okraj, i)
		end
		for i, uhel in { 45, 170, 280 } do
			local smer = misto * CFrame.Angles(0, math.rad(uhel), 0)
			vetev(model, smer * CFrame.new(0, 1.2, -(pul + 0.3)) * CFrame.Angles(math.rad(15), math.rad(i * 50), 0), 1.8, VETEV_SVETLA)
		end
	end
	return 1.4
end

local function vejce(model: Model, n: number, druh: Druhy.Druh, misto: CFrame, meritko: number)
	local vzhled = Tvary.elipsoidy(HarborKit.create("egg_" .. druh.id, misto, meritko))
	if vzhled then
		vzhled.Name = "Vejce_" .. n
		for _, prvek in vzhled:GetDescendants() do
			if prvek:IsA("BasePart") then
				prvek.CanCollide = false
			end
		end
		vzhled.Parent = model
	else
		-- Druh bez modelu dostane hranate vejce v barve druhu
		local nahradni = Studs.dil(model, "Vejce_" .. n, misto * CFrame.new(0, 2 * meritko, 0), Vector3.new(3, 4, 3) * meritko, druh.barva)
		nahradni.CanCollide = false
	end
end

-- Kde lezi dno hnizda n (vzhledem k povrchu) a jak je velke
local HNIZDA = {
	{ misto = CFrame.new(0, 8, 0), pul = 2.5, velke = true, meritko = 0.9 },
	{ misto = CFrame.new(-3, 5, -3), pul = 1.5, velke = false, meritko = 0.55 },
	{ misto = CFrame.new(3, 5, -3), pul = 1.5, velke = false, meritko = 0.55 },
}

-- Postavi hrad s `pocet` hnizdy. druhy[n] je druh vejce v hnizde n (nil = prazdne).
function Hrad.postavit(povrch: CFrame, jmeno: string, pocet: number, druhy: { [number]: Druhy.Druh }): Model
	local model = Instance.new("Model")
	model.Name = jmeno
	local hlavni = druhy[1]
	local barva = if hlavni then Druhy.BARVY_ELEMENTU[hlavni.elementy[1]] else STRECHA

	dil(model, "Base", povrch, 0, 0, 0, 8, 1, 8, KAMEN)
	dil(model, "Step", povrch, 0, 0, -4.5, 4, 0.5, 1, KAMEN_TMAVY)
	-- Vezicky v rozich. Zadni maji strechu s majakem, predni strechu nebo dalsi hnizdo.
	for i, roh in { { -3, -3 }, { 3, -3 }, { -3, 3 }, { 3, 3 } } do
		dil(model, "Tower", povrch, roh[1], 1, roh[2], 2, 4, 2, KAMEN)
		if i > 2 or pocet < i + 1 then
			strecha(model, povrch, roh[1], 5, roh[2], 3, barva)
		end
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
	local dvere = dil(model, "Door", povrch, 0, 1, -2.1, 2, 3, 0.2, DREVO)
	dvere.CanCollide = false

	for n = 1, math.clamp(pocet, 1, Hrad.MAX_HNIZD) do
		local h = HNIZDA[n]
		local misto = povrch * h.misto
		local dno = hnizdo(model, misto, n, h.pul, h.velke)
		local druh = druhy[n]
		if druh then
			vejce(model, n, druh, misto * CFrame.new(0, dno, 0), h.meritko)
		end
		model:SetAttribute("Sviti_" .. n, -1)
	end
	return model
end

-- Rozsviti kameny hnizda n podle postupu lihnuti (podil 0 az 1). Hotove vejce v hlavnim hnizde
-- rozzari i majaky. Meni dily jen tehdy, kdyz se pocet rozsvicenych zmenil.
function Hrad.postup(model: Model, n: number, druh: Druhy.Druh?, podil: number)
	local kamenu = if n == 1 then 8 else 4
	local hotovo = druh ~= nil and podil >= 1
	local sviti = if druh then math.clamp(math.floor(podil * kamenu), 0, kamenu) else 0
	local klic = if hotovo then kamenu + 1 else sviti
	if model:GetAttribute("Sviti_" .. n) == klic then
		return
	end
	model:SetAttribute("Sviti_" .. n, klic)
	local barva = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else ZHASNUTO
	local predpona = `Crystal_{n}_`
	for _, prvek in model:GetChildren() do
		if not prvek:IsA("BasePart") then
			continue
		end
		if string.sub(prvek.Name, 1, #predpona) == predpona then
			local cislo = tonumber(string.sub(prvek.Name, #predpona + 1)) or 0
			local zapnuto = cislo <= sviti
			prvek.Color = if hotovo then ZLATA elseif zapnuto then barva else VETEV
			prvek.Material = if zapnuto then Enum.Material.Neon else Enum.Material.Plastic
		elseif n == 1 and prvek.Name == "Beacon" then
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
