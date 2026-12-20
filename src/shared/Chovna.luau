--!strict
-- Chovna (zadani autora 20. 12.: "budovu na breedovani postavit nejakou peknou, kde das mazlicky
-- a musis pockat"). Zarostly kamenny domek se srdcem nad dvermi, pred nim dva kameny pro rodice
-- a mezi nimi velke hnizdo, kde se objevi vejce. Tady je jen vzhled a mista pro mazlicky;
-- koupi, stavbu, cas krizeni a vysledek ridi server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Studs = require(ReplicatedStorage.Shared.Studs)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)

local Chovna = {}

Chovna.STRANA = 20 -- strana pudorysu ve studech

-- Kde stoji rodice a kde lezi vejce (vzhledem ke stredu budovy, na povrchu kamene nebo slamy)
Chovna.RODIC = { CFrame.new(-5.6, 0.6, -4.2), CFrame.new(5.6, 0.6, -4.2) }
Chovna.VEJCE = CFrame.new(0, 1.1, -4.6)

local KAMEN = Color3.fromRGB(116, 118, 124)
local KAMEN_SVETLY = Color3.fromRGB(142, 142, 138)
local KAMEN_TMAVY = Color3.fromRGB(76, 80, 90)
local MECH = Color3.fromRGB(88, 134, 74)
local MECH_SVETLY = Color3.fromRGB(118, 160, 88)
local BRECTAN = Color3.fromRGB(56, 102, 58)
local DREVO = Color3.fromRGB(104, 78, 58)
local DREVO_SVETLE = Color3.fromRGB(150, 112, 74)
local STRECHA = Color3.fromRGB(92, 70, 56)
local SLAMA = Color3.fromRGB(226, 190, 96)
local TMA = Color3.fromRGB(30, 34, 44)
local SRDCE = Color3.fromRGB(255, 122, 150)
local KVET = Color3.fromRGB(255, 176, 196)
local KVET_BILY = Color3.fromRGB(250, 246, 236)
local SVETLO = Color3.fromRGB(255, 214, 150)

local function dil(model: Model, jmeno: string, misto: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	return Studs.dil(model, jmeno, misto * CFrame.new(x, spodek + vyska / 2, z), Vector3.new(sx, vyska, sz), barva)
end

-- Dil jen na pohled: nekoliduje a nejde zasahnout mysi ani paprskem
local function ozdoba(model: Model, jmeno: string, misto: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	local p = dil(model, jmeno, misto, x, spodek, z, sx, vyska, sz, barva)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- Srdce ze tri dilu na stene, ktera se diva k -Z
local function srdce(model: Model, misto: CFrame, x: number, y: number, z: number, k: number, sviti: boolean)
	local dily = {
		ozdoba(model, "Heart", misto, x - 0.42 * k, y + 0.5 * k, z, 0.8 * k, 0.8 * k, 0.2, SRDCE),
		ozdoba(model, "Heart", misto, x + 0.42 * k, y + 0.5 * k, z, 0.8 * k, 0.8 * k, 0.2, SRDCE),
	}
	local spicka = ozdoba(model, "Heart", misto, x, y, z, 0.92 * k, 0.92 * k, 0.2, SRDCE)
	spicka.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
	table.insert(dily, spicka)
	if sviti then
		for _, d in dily do
			d.Material = Enum.Material.Neon
		end
	end
end

-- Kvetina: stonek a kvet
local function kvetina(model: Model, misto: CFrame, x: number, z: number, barva: Color3)
	ozdoba(model, "Stem", misto, x, 0, z, 0.2, 0.9, 0.2, MECH)
	ozdoba(model, "Petal", misto, x, 0.9, z, 0.6, 0.4, 0.6, barva)
end

-- Postavi chovnu se stredem v `misto` (povrch travy, dvere a dvorek miri k -Z). Vraci model.
function Chovna.postavit(rodic: Instance, misto: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "BreedingDen"
	local pul = Chovna.STRANA / 2

	-- Domek vzadu: kamenny sokl, zdi s tramy, sedlova strecha ze stupnu, komin
	dil(model, "Base", misto, 0, 0, 4.4, 11.6, 0.8, 8.6, KAMEN_TMAVY)
	dil(model, "Wall", misto, 0, 0.8, 4.4, 11, 2.6, 8, KAMEN)
	dil(model, "Wall", misto, 0, 3.4, 4.4, 11, 2, 8, KAMEN:Lerp(KAMEN_SVETLY, 0.5))
	for _, x in { -5.3, 5.3 } do
		ozdoba(model, "Beam", misto, x, 0.8, 0.36, 0.5, 4.6, 0.3, DREVO)
	end
	ozdoba(model, "Beam", misto, 0, 5.1, 0.36, 11.2, 0.4, 0.3, DREVO)
	for i = 0, 3 do
		dil(model, "Roof", misto, 0, 5.4 + i * 0.9, 4.4, 12.4 - i * 2.8, 0.9, 9.4, if i % 2 == 0 then STRECHA else STRECHA:Lerp(MECH, 0.35))
	end
	ozdoba(model, "RoofMoss", misto, -3.2, 6.3, 3, 2.6, 0.2, 3, MECH)
	ozdoba(model, "RoofMoss", misto, 2.6, 7.2, 6, 2, 0.2, 2.4, MECH_SVETLY)
	dil(model, "Chimney", misto, 3.8, 6, 6.4, 1.6, 3.6, 1.6, KAMEN_TMAVY)
	ozdoba(model, "ChimneyCap", misto, 3.8, 9.6, 6.4, 2, 0.4, 2, KAMEN_SVETLY)

	-- Dvere, okna s teplym svetlem a srdce nad dvermi
	ozdoba(model, "Door", misto, 0, 0.8, 0.34, 3, 3.6, 0.3, TMA)
	ozdoba(model, "DoorArch", misto, 0, 4.4, 0.3, 3.8, 0.5, 0.4, KAMEN_SVETLY)
	for _, s in { -1, 1 } do
		ozdoba(model, "DoorPost", misto, s * 1.75, 0.8, 0.3, 0.5, 3.6, 0.4, KAMEN_SVETLY)
		local okno = ozdoba(model, "Window", misto, s * 3.7, 2.2, 0.36, 1.4, 1.5, 0.2, SVETLO)
		okno.Material = Enum.Material.Neon
		ozdoba(model, "WindowBar", misto, s * 3.7, 2.2, 0.3, 0.2, 1.5, 0.24, DREVO)
		ozdoba(model, "WindowSill", misto, s * 3.7, 1.9, 0.16, 1.9, 0.3, 0.5, DREVO_SVETLE)
		ozdoba(model, "Petal", misto, s * 3.7 - 0.5, 2.2, 0.06, 0.5, 0.4, 0.4, KVET)
		ozdoba(model, "Petal", misto, s * 3.7 + 0.4, 2.2, 0.06, 0.5, 0.35, 0.4, KVET_BILY)
	end
	srdce(model, misto, 0, 5.5, 0.22, 1.3, false)
	local svetlo = Instance.new("PointLight")
	svetlo.Color = SVETLO
	svetlo.Range = 12
	svetlo.Brightness = 0.8
	svetlo.Shadows = false
	local zare = ozdoba(model, "DoorGlow", misto, 0, 2, -0.4, 0.4, 0.4, 0.4, SVETLO)
	zare.Transparency = 1
	svetlo.Parent = zare

	-- Dvorek: velke hnizdo uprostred a dva kameny pro rodice
	local hx, hz = Chovna.VEJCE.Position.X, Chovna.VEJCE.Position.Z
	ozdoba(model, "NestBase", misto, hx, 0, hz, 5, 0.6, 5, DREVO)
	ozdoba(model, "NestStraw", misto, hx, 0.6, hz, 3.8, 0.5, 3.8, SLAMA)
	for i, o in { { 0, -1 }, { 1, -1 }, { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 } } do
		ozdoba(model, "NestRim", misto, hx + o[1] * 2.1, 0.5, hz + o[2] * 2.1, 1, if i % 2 == 0 then 0.9 else 1.3, 1, if i % 2 == 0 then DREVO_SVETLE else DREVO)
	end
	for i, kam in Chovna.RODIC do
		local p = kam.Position
		dil(model, "ParentSpot" .. i, misto, p.X, 0, p.Z, 4.4, 0.6, 4.4, KAMEN_SVETLY)
		ozdoba(model, "Moss", misto, p.X + (if i == 1 then -1.4 else 1.4), 0.6, p.Z + 1.4, 1.4, 0.14, 1.2, MECH)
		ozdoba(model, "SpotMark", misto, p.X, 0.6, p.Z, 1.6, 0.06, 1.6, SRDCE:Lerp(KAMEN_SVETLY, 0.55))
	end

	-- Nizky plutek z vetvi kolem dvorku, vpredu otevreny
	for _, s in { -1, 1 } do
		for z = -8.6, -0.6, 2 do
			ozdoba(model, "FencePost", misto, s * (pul - 0.6), 0, z, 0.4, 1.4, 0.4, DREVO)
		end
		ozdoba(model, "FenceRail", misto, s * (pul - 0.6), 0.8, -4.6, 0.24, 0.24, 8.4, DREVO_SVETLE)
		for x = 4, 8, 2 do
			ozdoba(model, "FencePost", misto, s * x, 0, -pul + 0.6, 0.4, 1.4, 0.4, DREVO)
		end
		ozdoba(model, "FenceRail", misto, s * 6.4, 0.8, -pul + 0.6, 5.6, 0.24, 0.24, DREVO_SVETLE)
	end

	-- Lucerna se srdcem u vchodu na dvorek
	dil(model, "LampPost", misto, -3.2, 0, -pul + 0.6, 0.5, 4, 0.5, DREVO)
	ozdoba(model, "LampArm", misto, -2.5, 3.7, -pul + 0.6, 1.6, 0.3, 0.3, DREVO)
	srdce(model, misto, -1.9, 2.6, -pul + 0.6, 0.7, true)

	-- Porost: brectan na zdech, kere, kvetiny a kapradi
	for _, k in {
		{ -5.56, 0.8, 5, 0.18, 3.6, 2.6, BRECTAN },
		{ 5.56, 0.8, 2.4, 0.18, 2.8, 2, MECH },
		{ -2.6, 0.8, 0.32, 1.4, 3.2, 0.18, BRECTAN },
		{ 4.9, 3.2, 0.32, 1, 2, 0.18, MECH_SVETLY },
		{ 1, 0.8, 8.46, 3, 3, 0.18, BRECTAN },
	} :: { { any } } do
		ozdoba(model, "Ivy", misto, k[1], k[2], k[3], k[4], k[5], k[6], k[7])
	end
	for i, k in { { -7.6, 1.2 }, { 7.4, 0.8 }, { -8.2, 6.4 }, { 8, 7 } } do
		ozdoba(model, "Bush", misto, k[1], 0, k[2], 2.2, 1.4 + (i % 2) * 0.5, 2, if i % 2 == 0 then MECH else MECH_SVETLY)
	end
	for i, k in { { -7.8, -1 }, { -6.6, 2.6 }, { 7.6, -1.2 }, { 6.4, 2.8 }, { -2.4, -8.4 }, { 3, -8.6 }, { 8.4, -6 }, { -8.6, -6.6 } } do
		kvetina(model, misto, k[1], k[2], if i % 2 == 0 then KVET else KVET_BILY)
	end

	model.WorldPivot = misto
	model.Parent = rodic
	return model
end

local KROK_RODICE = 0.16 -- velikost juniora na kameni
-- Dospely rodic je na kameni vetsi nez junior (faze z Druhy.faze). Mlade se nekrizi, ale kdyby prislo,
-- je mensi. O neco min nez ve vybehu (tam 0,12 / 0,16 / 0,2), at se dva dospeli vejdou na dvorek.
local KROK_FAZE = { 0.125, KROK_RODICE, 0.19 }
local MERITKO_VEJCE = 0.85

-- Ukaze v chovne, co se v ni deje: rodice (id druhu) sedi na kamenech a divaji se na sebe,
-- nad hnizdem se vznasi srdce. Kdyz je `vejce`, lezi v hnizde hotove vejce a sviti.
-- Bez rodicu i vejce je dvorek prazdny. Stary stav se vzdy smaze; vraci model State.
-- `fazeA` a `fazeB` (1 az 3, Druhy.faze) urci podobu a velikost rodice; bez nich je to junior.
function Chovna.obsadit(model: Model, rodicA: string?, rodicB: string?, vejce: Druhy.Druh?, fazeA: number?, fazeB: number?): Model
	local stary = model:FindFirstChild("State")
	if stary then
		stary:Destroy()
	end
	local stav = Instance.new("Model")
	stav.Name = "State"
	local misto = model:GetPivot()
	for i, id in { rodicA or "", rodicB or "" } do
		if id == "" then
			continue
		end
		local kde = misto * Chovna.RODIC[i] * CFrame.Angles(0, if i == 1 then -math.pi / 2 else math.pi / 2, 0)
		local faze = if i == 1 then fazeA else fazeB
		local tvor = StudsPets.create(id, kde, if faze then KROK_FAZE[faze] or KROK_RODICE else KROK_RODICE, faze)
		if tvor then
			tvor.Name = "Parent" .. i
			tvor.Parent = stav
		end
	end
	local hx, hz = Chovna.VEJCE.Position.X, Chovna.VEJCE.Position.Z
	if vejce then
		local v = Vajicko.postavit(vejce, misto * Chovna.VEJCE, MERITKO_VEJCE)
		v.Name = "Egg"
		v.Parent = stav
		local zare = ozdoba(stav, "EggGlow", misto, hx, Chovna.VEJCE.Position.Y + 1.6, hz, 0.4, 0.4, 0.4, SVETLO)
		zare.Transparency = 1
		local svetlo = Instance.new("PointLight")
		svetlo.Color = SVETLO
		svetlo.Brightness = 1.6
		svetlo.Range = 12
		svetlo.Shadows = false
		svetlo.Parent = zare
		for i, o in { { -1.7, -1.7 }, { 1.7, -1.7 }, { 1.7, 1.7 }, { -1.7, 1.7 } } do
			local jiskra = ozdoba(stav, "Sparkle", misto, hx + o[1], 1.5 + (i % 2) * 0.5, hz + o[2], 0.3, 0.3, 0.3, SVETLO)
			jiskra.Material = Enum.Material.Neon
		end
	elseif rodicA and rodicB then
		-- Srdce nad hnizdem, dokud se ceka (klient je muze nechat stoupat)
		srdce(stav, misto, hx, 3.2, hz, 0.9, true)
		srdce(stav, misto, hx - 1.5, 4.4, hz, 0.5, true)
		srdce(stav, misto, hx + 1.4, 4.9, hz, 0.4, true)
	end
	stav.WorldPivot = misto
	stav.Parent = model
	return stav
end

return Chovna
