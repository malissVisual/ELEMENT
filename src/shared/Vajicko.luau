--!strict
-- Vzhled vejce (zadani autora 20. 12.: stara vejce byla "moc uhlazena a obycejna, bez textury").
-- Vejce je poskladane z vrstev s vystupky jako zbytek sveta: skorapka v barve prvniho zivlu,
-- pruh se zubky v barve druheho, skvrny a znaky zivlu (zhave praskliny, bubliny, mech, pirka).
-- Spodek vejce lezi v `misto`, pri meritku 1 je vejce 4,5 studu vysoke a 3,25 siroke.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Studs = require(ReplicatedStorage.Shared.Studs)

local Vajicko = {}

local VRSTVY = { 1.9, 2.7, 3.15, 3.25, 2.95, 2.35, 1.55 } -- sirka vrstev odspodu
local VYSKA = 0.6 -- vyska jedne vrstvy
local PRUH = 4 -- vrstva s pruhem

Vajicko.VYSKA = #VRSTVY * VYSKA + 0.3
Vajicko.SIRKA = 3.25

local BILA = Color3.new(1, 1, 1)
local CERNA = Color3.new(0, 0, 0)
local ZHAVA = Color3.fromRGB(255, 176, 72)
local BUBLINA = Color3.fromRGB(186, 228, 255)
local MECH = Color3.fromRGB(96, 150, 78)
local KOREN = Color3.fromRGB(92, 70, 52)
local PIRKO = Color3.fromRGB(250, 252, 255)

-- Smery sten: 1 = -Z (predek), 2 = +X, 3 = +Z, 4 = -X
local NORMALY = { Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }
local TECNY = { Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1) }

-- Postavi vejce druhu. Dily jsou ukotvene a nekoliduji; pivot modelu je spodek vejce.
function Vajicko.postavit(druh: Druhy.Druh, misto: CFrame, meritko: number): Model
	local model = Instance.new("Model")
	model.Name = "Egg"
	local m = meritko
	local prvni = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
	local druhyZivel = druh.elementy[2]
	local druha = if druhyZivel then Druhy.BARVY_ELEMENTU[druhyZivel] else prvni:Lerp(CERNA, 0.3)

	local function kus(jmeno: string, stred: Vector3, velikost: Vector3, barva: Color3): Part
		local p = Studs.dil(model, jmeno, misto * CFrame.new(stred * m), velikost * m, barva)
		p.CanCollide = false
		return p
	end

	-- Skorapka: kazda vrstva je kriz ze dvou kvadru, at ma vejce zaoblene rohy
	for i, sirka in VRSTVY do
		local barva = if i == PRUH then druha else prvni:Lerp(BILA, 0.06 + i * 0.045)
		local y = (i - 0.5) * VYSKA
		kus("Shell", Vector3.new(0, y, 0), Vector3.new(sirka, VYSKA, sirka * 0.7), barva)
		kus("Shell", Vector3.new(0, y, 0), Vector3.new(sirka * 0.7, VYSKA, sirka), barva)
	end
	kus("Tip", Vector3.new(0, #VRSTVY * VYSKA + 0.15, 0), Vector3.new(0.9, 0.3, 0.9), prvni:Lerp(BILA, 0.45))

	-- Dil prilozeny na stenu vrstvy: t = posun podel steny, sx = sirka podel steny, tl = jak moc vystupuje
	local function naStenu(jmeno: string, vrstva: number, strana: number, t: number, sx: number, sy: number, tl: number, barva: Color3): Part
		local n, u = NORMALY[strana], TECNY[strana]
		local stred = n * (VRSTVY[vrstva] / 2 + tl / 2 - 0.03) + u * t + Vector3.new(0, (vrstva - 0.5) * VYSKA, 0)
		local velikost = if strana % 2 == 1 then Vector3.new(sx, sy, tl) else Vector3.new(tl, sy, sx)
		return kus(jmeno, stred, velikost, barva)
	end

	-- Zubky nad a pod pruhem a skvrny, na kazde stene trochu jinde (podle jmena druhu, vzdy stejne)
	local hash = 0
	for i = 1, #druh.id do
		hash += string.byte(druh.id, i) * i
	end
	local skvrna = prvni:Lerp(BILA, 0.62)
	for strana = 1, 4 do
		naStenu("Tooth", PRUH - 1, strana, 0, 0.5, VYSKA, 0.14, druha)
		naStenu("Tooth", PRUH + 1, strana, -0.6, 0.5, VYSKA, 0.14, druha)
		naStenu("Tooth", PRUH + 1, strana, 0.6, 0.5, VYSKA, 0.14, druha)
		naStenu("Spot", 2, strana, -0.5 + ((hash + strana) % 3) * 0.08, 0.5, 0.4, 0.12, skvrna)
		if strana % 2 == 1 then
			naStenu("Spot", 6, strana, -0.4 + ((hash + strana * 2) % 3) * 0.1, 0.45, 0.4, 0.12, skvrna)
		end
	end

	-- Znaky zivlu
	local hotove: { [string]: boolean } = {}
	for _, zivel in druh.elementy do
		if hotove[zivel] then
			continue
		end
		hotove[zivel] = true
		if zivel == "Ohen" then
			-- Zhava prasklina stoupajici po bocich
			for _, strana in { 2, 4 } do
				for i, t in { 0.1, 0.38, 0.66 } do
					local p = naStenu("Ember", i, strana, t, 0.18, VYSKA, 0.12, ZHAVA)
					p.Material = Enum.Material.Neon
				end
			end
		elseif zivel == "Voda" then
			for _, strana in { 1, 3 } do
				naStenu("Bubble", 6, strana, 0.45, 0.42, 0.42, 0.16, BUBLINA)
				naStenu("Bubble", 7, strana, 0.12, 0.3, 0.3, 0.14, BUBLINA)
				naStenu("Bubble", 2, strana, 0.5, 0.34, 0.34, 0.14, BUBLINA)
			end
		elseif zivel == "Zeme" then
			kus("Moss", Vector3.new(0.1, #VRSTVY * VYSKA + 0.36, -0.05), Vector3.new(1.15, 0.16, 1.05), MECH)
			naStenu("Moss", 7, 2, 0, 0.7, 0.45, 0.14, MECH)
			naStenu("Moss", 7, 3, 0.2, 0.6, 0.5, 0.14, MECH)
			naStenu("Moss", 6, 4, 0.2, 0.8, 0.4, 0.14, MECH)
			naStenu("Root", 1, 1, 0.25, 0.5, 0.45, 0.14, KOREN)
			naStenu("Root", 1, 3, -0.3, 0.6, 0.4, 0.14, KOREN)
		elseif zivel == "Vzduch" then
			for _, strana in { 2, 4 } do
				local kridlo = naStenu("Feather", 6, strana, 0, 1.25, 0.85, 0.14, PIRKO)
				kridlo.CFrame *= CFrame.Angles(0, 0, (if strana == 2 then -1 else 1) * math.rad(24))
				local spicka = naStenu("Feather", 5, strana, 0.1, 0.8, 0.5, 0.12, PIRKO)
				spicka.CFrame *= CFrame.Angles(0, 0, (if strana == 2 then -1 else 1) * math.rad(24))
			end
			kus("Puff", Vector3.new(0, #VRSTVY * VYSKA + 0.42, 0), Vector3.new(0.55, 0.3, 0.55), PIRKO)
		end
	end

	model.WorldPivot = misto
	return model
end

-- Svetle praskliny pro scenu lihnuti (Controllers/Lihnuti): klikata cara ze svitivych dilku na vsech
-- ctyrech stenach vejce postaveneho v `misto` s meritkem `meritko`. stupen 1 = jen kolem pruhu,
-- 2 = pres pet vrstev, 3 = od spodku po spicku. Vraci jen dily, ktere ve stupni pribyly.
local KLIKATA = { 0.22, -0.16, 0.2, -0.24, 0.12, -0.2, 0.1 } -- posun podel steny pro vrstvy 1 az 7
local PRASKLINA = Color3.fromRGB(255, 250, 214)
local VE_STUPNI = { { 3, 4, 5 }, { 2, 6 }, { 1, 7 } }

function Vajicko.praskliny(rodic: Instance, misto: CFrame, meritko: number, stupen: number): { Part }
	local dily: { Part } = {}
	for strana = 1, 4 do
		local n, u = NORMALY[strana], TECNY[strana]
		for _, vrstva in VE_STUPNI[math.clamp(stupen, 1, #VE_STUPNI)] do
			local sirka = VRSTVY[vrstva]
			-- Kazda stena ma caru posunutou jinam, at vejce nepraska soumerne
			local t = (KLIKATA[vrstva] + (strana - 2.5) * 0.06) * sirka * 0.5
			local dalsi = KLIKATA[vrstva % #KLIKATA + 1] * sirka * 0.5
			local stred = n * (sirka / 2 + 0.04) + u * t + Vector3.new(0, (vrstva - 0.5) * VYSKA, 0)
			local velikost = if strana % 2 == 1 then Vector3.new(0.14, VYSKA * 1.12, 0.08) else Vector3.new(0.08, VYSKA * 1.12, 0.14)
			local p = Instance.new("Part")
			p.Name = "Crack"
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Material = Enum.Material.Neon
			p.Color = PRASKLINA
			p.Size = velikost * meritko
			-- Naklon k sousedni vrstve dela z dilku klikatou caru
			local naklon = math.clamp((dalsi - t) * 0.9, -0.6, 0.6) * (if vrstva % 2 == 0 then 1 else -1)
			p.CFrame = misto * CFrame.new(stred * meritko) * CFrame.fromAxisAngle(n, naklon)
			p.Parent = rodic
			table.insert(dily, p)
		end
	end
	return dily
end

return Vajicko
