--!strict
-- Lihnuti druhu, ktery uz hrac v kolekci ma (24. 12., autor: "scena jen u novych mazlicku"). Zadna kamera ani
-- pruhy, hrac dal bezi a stavi. Asi vterina ve svete: vejce v hnizde se zatrese a praskne, jiskra v barve zivlu
-- preleti do vybehu, tam v oblacku vyskoci mlade a nahore se na chvili ukaze pruh "Puddlefin hatched!".
-- Vola Controllers/Lihnuti, a jen u majitele. Bezet jich muze vic naraz, kazde ma svou slozku.
-- Vsechno je jen na pohled. Skutecny mazlicek je do vyskoku mistne pruhledny a vzdycky se zase ukaze.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Prochazka = require(script.Parent.Controllers.Prochazka)
local Zvuky = require(script.Parent.Controllers.Zvuky)
local Obrazky = require(script.Parent.Obrazky)
local Pruhy = require(script.Parent.Pruhy)
local Sceny = require(script.Parent.Sceny)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local RychleLihnuti = {}

local PRASKNE = 0.32 -- sekundy od zpravy
local DOLETI = 0.8
local NEJDELE = 3.5 -- tak dlouho se ceka na mazlicka ze serveru
local STREPU = 12
local STREPY = 0.7 -- jak dlouho leti skorapka
local TIHA = 58
local DALEKO = 220 -- k vybehu na dalsim ostrove jiskra neleta
local TOAST = 2.6
local VYDRZI = 12 -- kdyz je otevrene okno nebo Build, kostka pocka nejvys takhle dlouho

export type Zprava = { hnizdo: number, habitat: number, tvor: number }
type Strep = { dil: BasePart, odkud: CFrame, v: Vector3, toceni: number, velikost: Vector3 }

local nahoda = Random.new()

type Toast = { pruh: Pruhy.Pruh, dlazdice: Frame, obrazek: Frame, nadpis: TextLabel }
local toast: Toast? = nil

local function postavitToast(): Toast?
	local plocha = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not plocha then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "HatchToast"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local ram = Styl.ram(gui, "Toast", 0, 0, 264, 56, Styl.PANEL, 10)
	Styl.podlozka(ram)
	local dlazdice = Styl.ram(ram, "Tile", 6, 6, 44, 44, Styl.VNITREK, 8)
	local t: Toast = {
		pruh = Pruhy.novy(gui, ram, 0),
		dlazdice = dlazdice,
		obrazek = Obrazky.misto(dlazdice, UDim2.fromOffset(22, 22), 42),
		nadpis = Styl.text(ram, "Title", 62, 12, 190, 32, 20, nil, Enum.TextXAlignment.Left),
	}
	gui.Parent = plocha
	toast = t
	return t
end

-- Pruh nahore. Vic vylihnuti po sobe se seradi do fronty (client/Pruhy).
function RychleLihnuti.ohlasit(druh: Druhy.Druh)
	local t = toast or postavitToast()
	if not t then
		return
	end
	Pruhy.ohlasit(t.pruh, TOAST, function()
		t.nadpis.Text = Texty.vylihlSe(druh.jmeno)
		Zivly.karta(t.dlazdice, druh.elementy[1], 8)
		Obrazky.portret(t.obrazek, druh.id, false, 1)
		Styl.poskocit(t.obrazek, 1.5, 0.1)
	end, VYDRZI)
end

local function hvezdy(druh: Druhy.Druh, misto: Vector3, pocet: number, velikost: number)
	for _, zivel in druh.elementy do
		Sceny.castice("HatchEffect", misto, {
			barva = Druhy.BARVY_ELEMENTU[zivel],
			barva2 = Sceny.BILA,
			pocet = pocet,
			velikost = velikost,
			rychlost = NumberRange.new(8, 17),
			zivot = NumberRange.new(0.5, 1),
			rozptyl = 180,
			tiha = 18,
		})
	end
end

-- Par kousku skorapky odleti, zbytek vejce zmizi
local function rozbit(vejce: Model, slozka: Folder, stred: Vector3, meritko: number): { Strep }
	local dily: { BasePart } = {}
	for _, d in vejce:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.5 then
			table.insert(dily, d)
		end
	end
	local strepy: { Strep } = {}
	local krok = math.max(1, math.floor(#dily / STREPU))
	local sila = math.sqrt(meritko)
	for i = 1, #dily, krok do
		local dil = dily[i]
		local od = dil.Position - stred
		local smer = if od.Magnitude > 0.05 then od.Unit else Vector3.yAxis
		dil.Parent = slozka
		table.insert(strepy, {
			dil = dil,
			odkud = dil.CFrame,
			v = smer * nahoda:NextNumber(8, 14) * sila + Vector3.new(0, nahoda:NextNumber(8, 14) * sila, 0),
			toceni = nahoda:NextNumber(4, 10),
			velikost = dil.Size,
		})
	end
	vejce:Destroy()
	return strepy
end

local function jiskra(slozka: Folder, barva: Color3, misto: Vector3): Part
	local p = Sceny.kotva(slozka, "Spark", misto)
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = barva
	p.Transparency = 0
	p.Size = Vector3.one * 0.9
	local dole, nahore = Instance.new("Attachment"), Instance.new("Attachment")
	dole.Position, nahore.Position = Vector3.new(0, -0.4, 0), Vector3.new(0, 0.4, 0)
	dole.Parent, nahore.Parent = p, p
	local stopa = Instance.new("Trail")
	stopa.Attachment0, stopa.Attachment1 = dole, nahore
	stopa.FaceCamera = true
	stopa.LightEmission, stopa.LightInfluence = 0.8, 0
	stopa.Lifetime = 0.35
	stopa.Color = ColorSequence.new(barva)
	stopa.Transparency = NumberSequence.new(0.15, 1)
	stopa.Parent = p
	return p
end

-- Mazlicek ze serveru, dokud nevyskoci. Server ho muze behem cekani vymenit za novy model.
type Skryty = { model: Model?, dily: { BasePart }, stitky: { BillboardGui } }

local function ukazat(s: Skryty)
	for _, dil in s.dily do
		dil.LocalTransparencyModifier = 0
	end
	for _, stitek in s.stitky do
		stitek.Enabled = true
	end
	s.model, s.dily, s.stitky = nil, {}, {}
end

local function skryt(s: Skryty, model: Model)
	if s.model == model then
		return
	end
	ukazat(s)
	s.model = model
	for _, prvek in model:GetDescendants() do
		if prvek:IsA("BasePart") then
			prvek.LocalTransparencyModifier = 1
			table.insert(s.dily, prvek)
		elseif prvek:IsA("BillboardGui") and prvek.Enabled then
			prvek.Enabled = false
			table.insert(s.stitky, prvek)
		end
	end
end

local function mazlicek(obsah: Instance, z: Zprava): Model?
	local vybeh = obsah:FindFirstChild("Habitat_" .. z.habitat)
	local model = vybeh and vybeh:FindFirstChild("Tvor_" .. z.tvor)
	return if model and model:IsA("Model") and Prochazka.uplny(model) then model else nil
end

local function kamLeti(obsah: Instance, z: Zprava, model: Model?): Vector3?
	if model then
		return model:GetPivot().Position
	end
	local vybeh = obsah:FindFirstChild("Habitat_" .. z.habitat)
	local podlaha = vybeh and vybeh:GetAttribute("Podlaha")
	return if typeof(podlaha) == "CFrame" then podlaha.Position else nil
end

local function prehrat(z: Zprava, druh: Druhy.Druh, obsah: Instance, vez: Instance, povrch: CFrame, slozka: Folder, s: Skryty)
	local mistoVejce, meritko = Hrad.vejce(z.hnizdo)
	local misto = povrch * mistoVejce
	local stred = misto.Position + Vector3.new(0, Vajicko.VYSKA * meritko * 0.5, 0)
	-- Vejce ze serveru zmizi az s prestavbou veze, do te doby ho zastoupi nase kopie
	local stare = vez:FindFirstChild("Vejce_" .. z.hnizdo)
	if stare then
		for _, dil in stare:GetDescendants() do
			if dil:IsA("BasePart") then
				dil.LocalTransparencyModifier = 1
			end
		end
	end
	local vejce = Vajicko.postavit(druh, misto, meritko)
	vejce.Parent = slozka
	local zaklad = vejce:GetPivot()
	local klidne = GuiService.ReducedMotionEnabled
	Zvuky.hrat("prasklina", 1.1)

	local t = 0
	local strepy: { Strep }? = nil
	local svetlo: Part? = nil
	local vyskocil = false
	while t < NEJDELE + STREPY and slozka.Parent do
		t += math.min(RunService.PreRender:Wait(), 0.1)
		local model = if vyskocil then nil else mazlicek(obsah, z)
		if model then
			skryt(s, model)
		end
		if not strepy then
			if t < PRASKNE then
				if not klidne then
					local sila = 0.05 + 0.13 * t / PRASKNE
					-- Kolebe se kolem spodku, jinak by se skorapka zanorila do hnizda
					vejce:PivotTo(misto * CFrame.Angles(0, 0, math.sin(t * 46) * sila) * misto:ToObjectSpace(zaklad))
				end
				continue
			end
			strepy = rozbit(vejce, slozka, stred, meritko)
			hvezdy(druh, stred, 10, 1)
			Zvuky.hrat("lihnuti")
		end
		if strepy then
			local ts = t - PRASKNE
			local zbyva = 1 - ts / STREPY
			for _, k in strepy do
				if zbyva > 0 then
					k.dil.Size = k.velikost * math.max(zbyva, 0.05)
					k.dil.CFrame = (k.odkud + k.v * ts - Vector3.new(0, TIHA * ts * ts / 2, 0)) * CFrame.Angles(k.toceni * ts, k.toceni * ts * 0.7, 0)
				else
					k.dil.Transparency = 1
				end
			end
		end
		if not vyskocil then
			local kam = kamLeti(obsah, z, model)
			local u = (t - PRASKNE) / (DOLETI - PRASKNE)
			if kam and not klidne and (kam - stred).Magnitude < DALEKO then
				local p = svetlo or jiskra(slozka, Druhy.BARVY_ELEMENTU[druh.elementy[1]], stred)
				svetlo = p
				local v = Sceny.hladce(u)
				p.Position = stred:Lerp(kam + Vector3.new(0, 1, 0), v) + Vector3.new(0, 7 * math.sin(math.pi * v), 0)
				if u >= 1 then
					p.Transparency = 1 -- na mazlicka se jeste ceka
				end
			end
			if t >= DOLETI and (model or t >= NEJDELE) then
				vyskocil = true
				ukazat(s)
				if kam then
					hvezdy(druh, kam + Vector3.new(0, 1, 0), 9, 0.9)
					Prochazka.oslava(kam, 14, 1.6) -- novy i jeho sousede
				end
			end
		end
		if vyskocil and t > PRASKNE + STREPY and t > DOLETI + 0.4 then
			return
		end
	end
end

-- obsah a vez = slozka Obsah ostrova a model Lihen, povrch = zem pod vezi
function RychleLihnuti.spustit(z: Zprava, druh: Druhy.Druh, obsah: Instance, vez: Instance, povrch: CFrame)
	RychleLihnuti.ohlasit(druh)
	task.spawn(function()
		local slozka = Instance.new("Folder")
		slozka.Name = "QuickHatch"
		slozka.Parent = workspace
		local s: Skryty = { model = nil, dily = {}, stitky = {} }
		local ok, chyba = pcall(prehrat, z, druh, obsah, vez, povrch, slozka, s)
		if not ok then
			warn("[RychleLihnuti]", chyba)
		end
		ukazat(s)
		slozka:Destroy()
	end)
end

return RychleLihnuti
