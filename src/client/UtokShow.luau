--!strict
-- Choreografie utoku v arene (autor 24. 12.: souboj ma vypadat jako show). Kazdy utok ze Shared.Utoky ma
-- vlastni predstaveni z hranatych kostek: naraz() ho odehraje az do okamziku zasahu, dopad() ukaze, co udelal
-- s cilem, podpora() a zdi() jsou pro leceni, posilu a stit. Jen kresli, o nicem nerozhoduje a vsechno po sobe
-- uklidi. Cas bere z hodin souboje (Controllers/Zapas), takze zpomaleny posledni uder zpomali i letici strely.
local RunService = game:GetService("RunService")

local UtokEfekt = require(script.Parent.UtokEfekt)

local UtokShow = {}

-- cas = sekundy souboje (bezi pomaleji nebo rychleji nez skutecne), konec = souboj zmizel
-- rodic = kam se kostky kresli; bez nej do sveta, ukazka v doju (client/UkazkaUtoku) dava svoje okenko
export type Hodiny = { cas: number, tempo: number, pospech: number, stop: number, konec: boolean, rodic: Instance? }
export type Strana = { zem: Vector3, stred: Vector3, vyska: number, polomer: number }
export type Kontext = {
	h: Hodiny,
	od: Strana,
	kam: Strana,
	barva: Color3,
	zivel: string?,
	skok: number, -- jak daleko musi utocnik doskocit, aby narazil do cile
	pohyb: (trva: number, jak: (t: number) -> CFrame) -> (), -- pohyb utocnika od teto chvile (predek je -Z)
	nalada: (druh: string, trva: number) -> (), -- vyraz utocnika
	otres: (sila: number) -> (), -- kamera majitele se zatrese
}

local rgb = Color3.fromRGB
local BILA = Color3.new(1, 1, 1)
local PLAMEN = { rgb(255, 92, 40), rgb(255, 150, 48), rgb(255, 214, 92) }
local VODA = { rgb(64, 148, 240), rgb(110, 196, 255), rgb(206, 240, 255) }
local KAMEN = { rgb(126, 100, 70), rgb(154, 126, 90), rgb(104, 92, 84) }
local VITR = { rgb(206, 240, 250), rgb(255, 255, 255), rgb(160, 214, 236) }
local TRNY = { rgb(74, 150, 62), rgb(110, 184, 80), rgb(48, 110, 54) }
local KVETY = { rgb(255, 150, 196), rgb(255, 196, 222), rgb(255, 236, 244) }
local LED = { rgb(150, 220, 250), rgb(206, 244, 255), rgb(108, 184, 236) }
local ZLATO = { rgb(255, 214, 92), rgb(255, 186, 54), rgb(255, 238, 160) }
local HVEZDY = { rgb(255, 226, 110), rgb(255, 255, 255), rgb(255, 196, 70) }
UtokShow.ZLATO = ZLATO

---------------------------------------------------------------------------------------------------
-- Kostky a jejich pohyb
---------------------------------------------------------------------------------------------------

type Let = { h: Hodiny, dil: Part, od: number, trva: number, jak: (t: number, dil: Part) -> () }
local lety: { Let } = {}
local spojeni: RBXScriptConnection? = nil
local slozka: Folder? = nil

local function kostka(h: Hodiny, velikost: Vector3, barva: Color3, sviti: boolean?): Part
	local kam = h.rodic
	if not kam then
		local s = slozka
		if not s or not s.Parent then
			s = Instance.new("Folder")
			s.Name = "FightShow"
			s.Parent = workspace
			slozka = s
		end
		kam = s
	end
	local p = Instance.new("Part")
	p.Name = "ShowPiece"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = if sviti then Enum.Material.Neon else Enum.Material.Plastic
	if not sviti then
		p.TopSurface = Enum.SurfaceType.Studs
	end
	p.Color = barva
	p.Size = velikost
	p.CFrame = CFrame.new(0, -300, 0)
	p.Parent = kam
	return p
end

local function krok()
	for i = #lety, 1, -1 do
		local l = lety[i]
		local t = (l.h.cas - l.od) / l.trva
		if l.h.konec or t >= 1 or not l.dil.Parent then
			l.dil:Destroy()
			table.remove(lety, i)
		elseif t >= 0 then
			l.jak(t, l.dil)
		end
	end
	if #lety == 0 and spojeni then
		spojeni:Disconnect()
		spojeni = nil
	end
end

-- Kostka po `zaJak` sekundach souboje zacne pohyb jak(t 0 az 1) a po nem zmizi
local function hybat(h: Hodiny, dil: Part, zaJak: number, trva: number, jak: (t: number, dil: Part) -> ())
	table.insert(lety, { h = h, dil = dil, od = h.cas + zaJak, trva = trva, jak = jak })
	if not spojeni then
		spojeni = RunService.Heartbeat:Connect(krok)
	end
end

local function cekat(h: Hodiny, kolik: number): boolean
	local cil = h.cas + kolik
	while not h.konec and h.cas < cil do
		RunService.Heartbeat:Wait()
	end
	return not h.konec
end
UtokShow.cekat = cekat

-- Neco se stane po case souboje (kdyz mezitim neskoncil)
local function potom(h: Hodiny, zaJak: number, co: () -> ())
	task.spawn(function()
		if cekat(h, zaJak) then
			co()
		end
	end)
end

local function z(barvy: { Color3 }, i: number): Color3
	return barvy[(i - 1) % #barvy + 1]
end

local function otoceni(): CFrame
	return CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
end

-- Kostky vyleti z mista, spadnou a zmizi
function UtokShow.strepy(h: Hodiny, misto: Vector3, zem: number, barvy: { Color3 }, pocet: number, velikost: number, sila: number, sviti: boolean?)
	for i = 1, pocet do
		local s = velikost * (0.65 + 0.7 * math.random())
		local dil = kostka(h, Vector3.one * s, z(barvy, i), sviti)
		local uhel = i / pocet * math.pi * 2 + math.random() * 0.6
		local ven = sila * (0.5 + 0.6 * math.random())
		local nahoru = sila * (0.9 + 0.7 * math.random())
		local rychlost = Vector3.new(math.cos(uhel) * ven, nahoru, math.sin(uhel) * ven)
		local toceni = otoceni()
		local trva = 0.7 + 0.3 * math.random()
		hybat(h, dil, 0, trva, function(t: number, d: Part)
			local c = t * trva
			local kde = misto + rychlost * c - Vector3.new(0, 14 * c * c, 0)
			if kde.Y < zem + s / 2 then
				kde = Vector3.new(kde.X, zem + s / 2, kde.Z)
			end
			d.CFrame = CFrame.new(kde) * CFrame.identity:Lerp(toceni, math.min(1, t * 1.6))
			d.Size = Vector3.one * s * (1 - math.max(0, t - 0.7) / 0.3)
		end)
	end
end

-- Kostky vystreli ze zeme, chvili stoji a zajedou zpatky (trny, kamenne desky, plameny)
local function zeZeme(h: Hodiny, zem: Vector3, naklon: CFrame, velikost: Vector3, barva: Color3, zaJak: number, stoji: number, sviti: boolean?)
	local dil = kostka(h, velikost, barva, sviti)
	hybat(h, dil, zaJak, stoji + 0.3, function(t: number, d: Part)
		local c = t * (stoji + 0.3)
		local ven = if c < 0.09 then c / 0.09 elseif c > stoji then 1 - (c - stoji) / 0.3 else 1
		d.CFrame = CFrame.new(zem) * naklon * CFrame.new(0, velikost.Y * (ven - 0.55), 0)
	end)
end

-- Kostka leti obloukem a cestou se toci
local function hod(h: Hodiny, dil: Part, zaJak: number, trva: number, od: Vector3, kam: Vector3, oblouk: number, toceni: number)
	local smer = CFrame.lookAt(od, kam + Vector3.new(0, 0.001, 0)).Rotation
	hybat(h, dil, zaJak, trva, function(t: number, d: Part)
		d.CFrame = CFrame.new(od:Lerp(kam, t) + Vector3.new(0, math.sin(t * math.pi) * oblouk, 0)) * smer * CFrame.Angles(-toceni * t, 0, 0)
	end)
end

-- Za letici strelou zustavaji mizejici kostky
local function stopa(h: Hodiny, trva: number, od: Vector3, kam: Vector3, oblouk: number, barvy: { Color3 }, pocet: number, velikost: number, sviti: boolean?)
	for i = 1, pocet do
		local u = (i - 0.5) / pocet
		local kde = od:Lerp(kam, u) + Vector3.new((math.random() - 0.5) * 0.4, math.sin(u * math.pi) * oblouk, (math.random() - 0.5) * 0.4)
		local toceni = otoceni()
		hybat(h, kostka(h, Vector3.one * velikost, z(barvy, i), sviti), u * trva, 0.32, function(t: number, d: Part)
			d.Size = Vector3.one * velikost * (1 - t)
			d.CFrame = CFrame.new(kde + Vector3.new(0, t * 0.6, 0)) * toceni
		end)
	end
end

-- Kruh po zemi. Okenko nekresli dily ze sveta, proto v nem bezi vlastni kruh.
local function vlna(h: Hodiny, zem: Vector3, barva: Color3, polomer: number)
	if not h.rodic then
		UtokEfekt.vlna(zem, barva, polomer)
		return
	end
	local p = kostka(h, Vector3.one, barva, true)
	p.Shape = Enum.PartType.Cylinder
	hybat(h, p, 0, 0.45, function(t: number, d: Part)
		local r = polomer * (1 - (1 - t) ^ 2)
		d.Size = Vector3.new(0.1, r * 2 + 0.2, r * 2 + 0.2)
		d.Transparency = 0.3 + 0.7 * t
		d.CFrame = CFrame.new(zem + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end)
end
UtokShow.vlna = vlna

local function hvezdice(h: Hodiny, misto: Vector3, barvy: { Color3 }, pocet: number, delka: number)
	for i = 1, pocet do
		local smer = CFrame.new(misto) * CFrame.Angles(math.random() * 0.8 - 0.4, 0, i / pocet * math.pi * 2)
		hybat(h, kostka(h, Vector3.one * 0.2, z(barvy, i), true), 0, 0.2, function(t: number, d: Part)
			d.Size = Vector3.new(0.2 * (1 - t), delka * (0.4 + 0.6 * t), 0.2 * (1 - t))
			d.CFrame = smer * CFrame.new(0, delka * (0.3 + 0.8 * t), 0)
		end)
	end
end

---------------------------------------------------------------------------------------------------
-- Pohyby utocnika
---------------------------------------------------------------------------------------------------

-- Nabere rozbeh, narazi a vrati se. Naraz prijde za 0,38 z `trva`.
local function rozbeh(k: Kontext, trva: number, vyskok: number, bokem: number?)
	local skok, stranou = k.skok, bokem or 0
	k.pohyb(trva, function(t: number): CFrame
		local u: number
		if t < 0.18 then
			u = -0.14 * math.sin(t / 0.18 * math.pi / 2) -- prikrci se dozadu
		elseif t < 0.38 then
			local v = (t - 0.18) / 0.2
			u = -0.14 + 1.14 * v * v
		elseif t < 0.5 then
			u = 1
		else
			u = 1 - ((t - 0.5) / 0.5) ^ 0.7
		end
		local vzduch = math.sin(math.clamp((t - 0.18) / 0.32, 0, 1) * math.pi) * vyskok + math.sin(math.clamp((t - 0.5) / 0.5, 0, 1) * math.pi) * 0.35
		return CFrame.new(stranou * math.max(u, 0), vzduch, -skok * u) * CFrame.Angles(-0.3 * u, 0, stranou * 0.12)
	end)
end

-- Vzepre se dozadu a svihne predkem dopredu, strela vyleti v polovine
local function vrh(k: Kontext, trva: number)
	k.pohyb(trva, function(t: number): CFrame
		local v = if t < 0.45 then math.sin(t / 0.45 * math.pi / 2) else math.cos((t - 0.45) / 0.55 * math.pi / 2)
		local vpred = math.sin(math.clamp((t - 0.45) / 0.4, 0, 1) * math.pi)
		return CFrame.new(0, 0.25 * v, 0.45 * v - 0.7 * vpred) * CFrame.Angles(0.26 * v - 0.3 * vpred, 0, 0)
	end)
end

---------------------------------------------------------------------------------------------------
-- Jednotlive utoky. Vraci, za kolik sekund souboje prijde zasah.
---------------------------------------------------------------------------------------------------

type Predvede = (k: Kontext, i: number, celkem: number) -> number

local function ohniva(k: Kontext): number
	vrh(k, 0.6)
	local od = k.od.stred + Vector3.new(0, k.od.vyska * 0.2, 0)
	local koule = kostka(k.h, Vector3.one * 1.1, PLAMEN[2], true)
	hod(k.h, koule, 0.24, 0.3, od, k.kam.stred, 1.1, 7)
	hod(k.h, kostka(k.h, Vector3.one * 1.35, PLAMEN[1]), 0.24, 0.3, od, k.kam.stred, 1.1, -6)
	potom(k.h, 0.24, function()
		stopa(k.h, 0.3, od, k.kam.stred, 1.1, PLAMEN, 8, 0.6, true)
	end)
	return 0.54
end

local function vodni(k: Kontext): number
	vrh(k, 0.75)
	local od = k.od.stred + Vector3.new(0, k.od.vyska * 0.15, 0)
	for i = 1, 9 do
		local s = 0.5 + (i % 3) * 0.2
		hod(k.h, kostka(k.h, Vector3.new(s, s, s * 1.6), z(VODA, i)), 0.22 + i * 0.035, 0.28, od, k.kam.stred + Vector3.new(0, (i % 3 - 1) * 0.35, (i % 2) * 0.4 - 0.2), 0.8, 3)
	end
	return 0.54
end

local function zemni(k: Kontext): number
	vrh(k, 0.8)
	local vpred = (k.kam.zem - k.od.zem).Unit
	local start = k.od.zem + vpred * (k.od.polomer + 0.7)
	local nahore = k.od.stred + vpred * 0.9 + Vector3.new(0, k.od.vyska * 0.55, 0)
	local balvan = kostka(k.h, Vector3.new(1.5, 1.3, 1.4), KAMEN[1])
	UtokShow.strepy(k.h, start, k.od.zem.Y, KAMEN, 4, 0.3, 3)
	hybat(k.h, balvan, 0, 0.62, function(t: number, d: Part)
		local c = t * 0.62
		if c < 0.28 then
			d.CFrame = CFrame.new(start:Lerp(nahore, math.sin(c / 0.28 * math.pi / 2))) * CFrame.Angles(c * 4, c * 3, 0)
		else
			local u = (c - 0.28) / 0.34
			d.CFrame = CFrame.new(nahore:Lerp(k.kam.stred, u) + Vector3.new(0, math.sin(u * math.pi) * 0.8, 0)) * CFrame.Angles(1.1 + u * 7, 0.8, 0)
		end
	end)
	return 0.62
end

local function vetrna(k: Kontext): number
	k.pohyb(0.7, function(t: number): CFrame
		-- Zatoci se na miste a rozfouka vitr
		return CFrame.new(0, 0.6 * math.sin(t * math.pi), 0) * CFrame.Angles(0, math.min(t / 0.6, 1) * math.pi * 2, 0)
	end)
	for i = 1, 5 do
		local sirka = 0.7 + i * 0.32
		local dil = kostka(k.h, Vector3.new(sirka, 0.24, sirka), z(VITR, i))
		dil.Transparency = 0.15
		hybat(k.h, dil, 0.16, 0.44, function(t: number, d: Part)
			local kde = k.od.zem:Lerp(k.kam.zem, t) + Vector3.new(math.sin(t * 9 + i) * 0.25, 0.25 + i * 0.5, math.cos(t * 8 + i) * 0.35)
			d.CFrame = CFrame.new(kde) * CFrame.Angles(0, t * 20 + i, 0.12)
		end)
	end
	return 0.56
end

local PREDVEDE: { [string]: Predvede } = {
	zakladni = function(k)
		rozbeh(k, 0.62, 0.8)
		return 0.236
	end,
	element = function(k)
		if k.zivel == "Voda" then
			return vodni(k)
		elseif k.zivel == "Zeme" then
			return zemni(k)
		elseif k.zivel == "Vzduch" then
			return vetrna(k)
		end
		return ohniva(k)
	end,
	-- Probehne arenou a na zemi za nim hori stopa
	ember_rush = function(k)
		rozbeh(k, 0.8, 0.3)
		for i = 1, 7 do
			local kde = k.od.zem:Lerp(k.kam.zem, i / 8)
			local vyska = 0.8 + (i % 3) * 0.35
			zeZeme(k.h, kde + Vector3.new(0, 0, (i % 2) * 0.6 - 0.3), CFrame.Angles(0, i, 0), Vector3.new(0.55, vyska, 0.55), z(PLAMEN, i), 0.13 + i * 0.025, 0.35, true)
		end
		return 0.304
	end,
	-- Stin na pisku roste, z oblohy padne horici balvan
	meteor_drop = function(k)
		k.pohyb(0.7, function(t: number): CFrame
			return CFrame.new(0, 0.5 * math.sin(math.min(t * 1.6, 1) * math.pi), 0) * CFrame.Angles(0.24 * math.sin(t * math.pi), 0, 0)
		end)
		local odkud = k.kam.stred + (k.od.zem - k.kam.zem).Unit * 4 + Vector3.new(0, 11, 1)
		local stin = kostka(k.h, Vector3.one * 0.1, rgb(60, 40, 40))
		stin.Transparency = 0.45
		hybat(k.h, stin, 0, 0.72, function(t: number, d: Part)
			d.Size = Vector3.new(0.4 + 2.8 * t, 0.06, 0.4 + 2.8 * t)
			d.CFrame = CFrame.new(k.kam.zem + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, t * 2, 0)
		end)
		hod(k.h, kostka(k.h, Vector3.one * 2.3, KAMEN[3]), 0.3, 0.42, odkud, k.kam.stred, 0, 5)
		hod(k.h, kostka(k.h, Vector3.one * 1.9, PLAMEN[1], true), 0.3, 0.42, odkud + Vector3.new(0, 0.5, 0), k.kam.stred, 0, -7)
		potom(k.h, 0.3, function()
			stopa(k.h, 0.42, odkud, k.kam.stred, 0, PLAMEN, 9, 1, true)
		end)
		return 0.72
	end,
	-- Hejno bublin se houpe k souperi
	bubble_shield = function(k)
		vrh(k, 0.7)
		for i = 1, 7 do
			local dil = kostka(k.h, Vector3.one, z(VODA, i + 1))
			dil.Shape = Enum.PartType.Ball
			dil.Transparency = 0.35
			dil.Material = Enum.Material.Glass
			local velky = 0.45 + (i % 3) * 0.25
			hybat(k.h, dil, 0.16 + i * 0.03, 0.42, function(t: number, d: Part)
				d.Size = Vector3.one * velky * math.min(1, t * 4)
				d.CFrame = CFrame.new(k.od.stred:Lerp(k.kam.stred, t) + Vector3.new(0, math.sin(t * 8 + i) * 0.45, math.cos(t * 6 + i * 2) * 0.5))
			end)
		end
		return 0.66
	end,
	stone_guard = function(k, i)
		if i == 1 then
			vrh(k, 0.55)
		end
		local od = k.od.stred + Vector3.new(0, 0.2, 0)
		hod(k.h, kostka(k.h, Vector3.one * 0.7, z(KAMEN, i)), if i == 1 then 0.2 else 0, 0.2, od, k.kam.stred, 0.6, 6)
		return if i == 1 then 0.4 else 0.2
	end,
	-- Vyskoci, dupne a zeme se vlni az k souperi
	quake_slam = function(k)
		k.pohyb(0.85, function(t: number): CFrame
			local v = if t < 0.42 then math.sin(t / 0.42 * math.pi) else 0
			local dup = if t >= 0.42 and t < 0.6 then math.sin((t - 0.42) / 0.18 * math.pi) else 0
			return CFrame.new(0, 3.1 * v, 0) * CFrame.Angles(0.3 * v - 0.16 * dup, 0, 0)
		end)
		for i = 1, 5 do
			local kde = k.od.zem:Lerp(k.kam.zem, i / 5.2)
			local smer = CFrame.lookAt(k.od.zem, k.kam.zem).Rotation
			zeZeme(k.h, kde, smer * CFrame.Angles(-0.35, 0, (i % 2) * 0.24 - 0.12), Vector3.new(2 + i * 0.12, 0.8 + i * 0.2, 0.7), z(KAMEN, i), 0.36 + i * 0.045, 0.4)
		end
		potom(k.h, 0.36, function()
			k.otres(0.9)
			vlna(k.h, k.od.zem, KAMEN[2], 3)
		end)
		return 0.6
	end,
	-- Ctyri seky z ruznych stran
	gale_flurry = function(k, i, celkem)
		if i == 1 then
			local skok, delka = k.skok * 0.8, 0.24 + celkem * 0.14 + 0.35
			k.pohyb(delka, function(t: number): CFrame
				local c = t * delka
				local u = if c < 0.2 then (c / 0.2) ^ 2 elseif c > delka - 0.3 then (delka - c) / 0.3 else 1
				return CFrame.new(math.sin(c * 22) * 0.55 * u, 0.4 + 0.3 * math.sin(c * 30) * u - 0.4 * (1 - u), -skok * u) * CFrame.Angles(-0.15 * u, 0, math.sin(c * 22) * 0.25 * u)
			end)
		end
		local za = if i == 1 then 0.2 else 0.08
		local sklon = CFrame.Angles(0, 0, if i % 2 == 0 then 0.9 else -0.9)
		local pohled = CFrame.lookAt(k.kam.stred, k.od.stred)
		for j = -1, 1 do
			hybat(k.h, kostka(k.h, Vector3.new(0.2, 1.2, 0.3), z(VITR, i + j + 1), true), za - 0.05, 0.2, function(t: number, d: Part)
				d.Size = Vector3.new(0.18 * (1 - t), 1.1 + 2 * t, 0.3)
				d.CFrame = pohled * sklon * CFrame.new(j * 0.34, (t - 0.5) * 1.6, -0.6 - math.abs(j) * 0.2)
			end)
		end
		return za
	end,
	-- Tleskne kridly a z nebe slehne blesk
	thunder_clap = function(k)
		k.nalada("radost", 0.3)
		k.pohyb(0.6, function(t: number): CFrame
			return CFrame.new(0, 1.3 * math.sin(t * math.pi), 0) * CFrame.Angles(0.34 * math.sin(math.min(t * 2, 1) * math.pi), 0, 0)
		end)
		potom(k.h, 0.28, function()
			local bod = k.kam.zem + Vector3.new(0, 12, 0)
			for i = 1, 7 do
				local dalsi = k.kam.zem + Vector3.new(0, 12 - i * 12 / 7, 0)
				if i < 7 then
					dalsi += Vector3.new((math.random() - 0.5) * 2.4, 0, (math.random() - 0.5) * 1.6)
				end
				local delka = (dalsi - bod).Magnitude
				local cf = CFrame.lookAt(bod:Lerp(dalsi, 0.5), dalsi)
				hybat(k.h, kostka(k.h, Vector3.new(0.42, 0.42, delka), if i % 2 == 0 then BILA else ZLATO[1], true), 0, 0.26, function(t: number, d: Part)
					local tlustost = if t > 0.35 and t < 0.5 then 0.08 else 0.42 * (1 - t * 0.6)
					d.Size = Vector3.new(tlustost, tlustost, delka)
					d.CFrame = cf
				end)
				bod = dalsi
			end
		end)
		return 0.32
	end,
	double_tap = function(k, i)
		rozbeh(k, 0.44, 0.45, if i % 2 == 0 then 0.6 else -0.6)
		return 0.167 + (if i > 1 then 0.02 else 0)
	end,
	-- Velky oblouk a hlavou dolu
	head_bonk = function(k)
		local skok = k.skok + 0.5
		local vys = 2.2 + k.kam.vyska * 0.5
		k.pohyb(1, function(t: number): CFrame
			if t < 0.14 then
				return CFrame.new(0, 0, 0.5 * t / 0.14)
			elseif t < 0.5 then
				local v = (t - 0.14) / 0.36
				return CFrame.new(0, math.sin(v * math.pi * 0.82) * vys, 0.5 - (skok + 0.5) * v) * CFrame.Angles(0.35 - 1.1 * v, 0, 0)
			end
			local v = (t - 0.5) / 0.5
			return CFrame.new(0, math.sin((0.82 + 0.18 * v) * math.pi) * vys + math.sin(v * math.pi) * 1.1, -skok * (1 - v)) * CFrame.Angles(-0.75 * (1 - v), 0, 0)
		end)
		return 0.5
	end,
	-- Old Thornback: trny vyrazi ze zeme az pod mazlicka
	thorn_crash = function(k)
		vrh(k, 0.8)
		local smer = CFrame.lookAt(k.od.zem, k.kam.zem).Rotation
		for i = 1, 8 do
			local kde = k.od.zem:Lerp(k.kam.zem, 0.25 + i * 0.1) + Vector3.new(0, 0, (i % 3 - 1) * 0.5)
			zeZeme(k.h, kde, smer * CFrame.Angles(-0.45, 0, (i % 3 - 1) * 0.4), Vector3.new(0.5, 1.3 + i * 0.17, 0.5), z(TRNY, i), 0.24 + i * 0.035, 0.45)
		end
		return 0.5
	end,
	-- Lady Petalwing: okvetni listky obletaji mazlicka a vrati se s jeho silou
	petal_drain = function(k)
		vrh(k, 0.9)
		for i = 1, 12 do
			hybat(k.h, kostka(k.h, Vector3.new(0.5, 0.12, 0.36), z(KVETY, i)), i * 0.02, 1.15, function(t: number, d: Part)
				local kam = if t < 0.42 then k.od.stred:Lerp(k.kam.stred, t / 0.42) elseif t < 0.62 then k.kam.stred else k.kam.stred:Lerp(k.od.stred, (t - 0.62) / 0.38)
				local r = k.kam.polomer * 0.8 + 0.4
				local uhel = i * 0.52 + t * 13
				d.CFrame = CFrame.new(kam + Vector3.new(math.cos(uhel) * r, math.sin(uhel * 0.7) * 0.8, math.sin(uhel) * r)) * CFrame.Angles(uhel, uhel * 0.6, 0)
			end)
		end
		return 0.6
	end,
	frost_barrage = function(k, i)
		if i == 1 then
			vrh(k, 0.8)
		end
		local nad = k.od.stred + Vector3.new(0, k.od.vyska * 0.7, (i - 2) * 0.9)
		local smer = CFrame.lookAt(nad, k.kam.stred)
		local za = if i == 1 then 0.26 else 0.02
		hybat(k.h, kostka(k.h, Vector3.new(0.45, 0.45, 1.9), z(LED, i)), 0, za + 0.18, function(t: number, d: Part)
			local c = t * (za + 0.18)
			local u = math.clamp((c - za) / 0.18, 0, 1)
			d.Size = Vector3.new(0.45, 0.45, 1.9) * math.min(1, c / math.min(za + 0.01, 0.15) + 0.1)
			d.CFrame = smer.Rotation + nad:Lerp(k.kam.stred, u * u)
		end)
		return za + 0.18
	end,
	-- Ember King: kolem mazlicka vyslehne ohnivy kruh
	royal_inferno = function(k)
		k.pohyb(0.9, function(t: number): CFrame
			return CFrame.new(0, 0.9 * math.sin(math.min(t * 1.8, 1) * math.pi), 0) * CFrame.Angles(0.3 * math.sin(t * math.pi), 0, 0)
		end)
		local r = k.kam.polomer + 0.9
		for i = 1, 12 do
			local uhel = i / 12 * math.pi * 2
			local kde = k.kam.zem + Vector3.new(math.cos(uhel) * r, 0, math.sin(uhel) * r)
			zeZeme(k.h, kde, CFrame.Angles(0, uhel, 0), Vector3.new(0.7, 1.6 + (i % 3) * 0.7, 0.7), z(PLAMEN, i), 0.22 + i * 0.03, 0.5, true)
		end
		return 0.6
	end,
}

-- Odehraje utok az k zasahu cislo i. Vraci false, kdyz souboj mezitim zmizel.
function UtokShow.naraz(id: string, k: Kontext, i: number, celkem: number): boolean
	local predvede = PREDVEDE[id] or PREDVEDE.zakladni
	return cekat(k.h, predvede(k, i, celkem))
end

local BARVY: { [string]: { Color3 } } = {
	ember_rush = PLAMEN, meteor_drop = PLAMEN, royal_inferno = PLAMEN, bubble_shield = VODA, stone_guard = KAMEN,
	quake_slam = KAMEN, gale_flurry = VITR, thunder_clap = ZLATO, thorn_crash = TRNY, petal_drain = KVETY, frost_barrage = LED,
}
local BARVY_ZIVLU: { [string]: { Color3 } } = { Ohen = PLAMEN, Voda = VODA, Zeme = KAMEN, Vzduch = VITR }
local TEZKE: { [string]: number } = { meteor_drop = 1.5, quake_slam = 1, head_bonk = 1.1, royal_inferno = 1, thorn_crash = 0.8, thunder_clap = 0.8 }
local LEHKE: { [string]: boolean } = { gale_flurry = true, stone_guard = true, double_tap = true, frost_barrage = true }

-- Co zasah udela kolem cile. nasobek = vyhoda zivlu (silny zasah je videt vic).
function UtokShow.dopad(id: string, k: Kontext, nasobek: number)
	local barvy = BARVY[id] or (if id == "element" and k.zivel then BARVY_ZIVLU[k.zivel] else nil) or HVEZDY
	local tezky = TEZKE[id] or 0
	local mnoho = if nasobek > 1 then 1.5 elseif nasobek < 1 then 0.6 else 1
	local lehky = LEHKE[id] == true
	local sviti = barvy == PLAMEN or barvy == ZLATO or barvy == HVEZDY
	UtokShow.strepy(k.h, k.kam.stred, k.kam.zem.Y, barvy, math.floor((if lehky then 5 elseif tezky > 0 then 13 else 9) * mnoho), 0.38 + 0.12 * tezky, 5 + 2 * tezky, sviti)
	hvezdice(k.h, k.kam.stred, if sviti then HVEZDY else barvy, if lehky then 5 else 8, (1 + 0.5 * tezky) * mnoho)
	if not lehky then
		vlna(k.h, k.kam.zem, barvy[2], (2.2 + 1.8 * tezky) * mnoho)
	end
	k.otres((if lehky then 0.22 else 0.4 + 0.5 * tezky) * mnoho)
end

-- Kamenne desky kolem obrance (Stone Guard), nez se rozsviti stit
function UtokShow.zdi(h: Hodiny, kdo: Strana)
	local r = kdo.polomer + 0.7
	for i = 1, 6 do
		local smer = CFrame.Angles(0, i / 6 * math.pi * 2, 0)
		zeZeme(h, kdo.zem + (smer * CFrame.new(0, 0, -r)).Position, smer * CFrame.Angles(-0.1, 0, 0), Vector3.new(1.3, kdo.vyska * 0.75 + (i % 2) * 0.4, 0.45), z(KAMEN, i), i * 0.04, 0.7)
	end
end

-- Utoky, ktere pomahaji utocnikovi (leceni, posila). Vraci false, kdyz souboj mezitim zmizel.
function UtokShow.podpora(id: string, k: Kontext): boolean
	local kdo = k.od
	local hlava = kdo.zem + Vector3.new(0, kdo.vyska, 0)
	if id == "healing_rain" then
		-- Mracek nad hlavou a teply dest
		k.nalada("radost", 1.3)
		for i, m in { { 0, 0, 1.5 }, { 0.9, -0.1, 1.1 }, { -0.9, -0.1, 1.2 }, { 0.35, 0.35, 1 }, { -0.4, 0.3, 0.9 } } do
			local kde = hlava + Vector3.new(m[1], 1.7 + m[2], 0)
			hybat(k.h, kostka(k.h, Vector3.one, if i % 2 == 0 then rgb(226, 240, 250) else BILA), 0, 1.2, function(t: number, d: Part)
				local s = m[3] * math.min(1, t * 6, (1 - t) * 6)
				d.Size = Vector3.new(s * 1.2, s * 0.7, s)
				d.CFrame = CFrame.new(kde + Vector3.new(math.sin(t * 5 + i) * 0.1, 0, 0))
			end)
		end
		for i = 1, 14 do
			local kde = hlava + Vector3.new((math.random() - 0.5) * 2.6, 1.3, (math.random() - 0.5) * 1.8)
			local dolu = kde.Y - kdo.zem.Y
			hybat(k.h, kostka(k.h, Vector3.new(0.14, 0.5, 0.14), z(VODA, i), true), 0.18 + i * 0.045, 0.34, function(t: number, d: Part)
				d.CFrame = CFrame.new(kde - Vector3.new(0, dolu * t, 0))
			end)
		end
		return cekat(k.h, 0.6)
	elseif id == "snack_break" then
		-- Obri bobule spadne k puse a po soustech zmizi
		k.nalada("ceka", 0.35)
		local vpred = (k.kam.zem - kdo.zem).Unit
		local usta = kdo.zem + vpred * (kdo.polomer + 0.35) + Vector3.new(0, kdo.vyska * 0.55, 0)
		for i, m in { { 0, 1, 0 }, { 0.55, 0.5, 1 } } do
			local barva = if i == 1 then rgb(255, 92, 116) else rgb(88, 190, 84)
			hybat(k.h, kostka(k.h, Vector3.one, barva), 0, 1.15, function(t: number, d: Part)
				local c = t * 1.15
				local pad = math.clamp(c / 0.3, 0, 1)
				local zbyva = if c < 0.45 then 1 elseif c < 0.65 then 0.72 elseif c < 0.85 then 0.45 else 0.2
				local s = 1.15 * zbyva
				d.Size = if i == 1 then Vector3.one * s else Vector3.new(s * 0.5, s * 0.25, s * 0.5)
				d.CFrame = CFrame.new(usta + Vector3.new(0, 3 * (1 - pad * pad) + m[1] * s * 1.1, 0)) * CFrame.Angles(0, c * 2, 0)
			end)
		end
		if not cekat(k.h, 0.35) then
			return false
		end
		k.nalada("zvyka", 0.8)
		return cekat(k.h, 0.65)
	end
	-- Focus: svetlo se sbiha do tela
	k.nalada("premena", 0.7)
	k.pohyb(0.75, function(t: number): CFrame
		return CFrame.new(math.sin(t * 60) * 0.05 * t, -0.1 * math.sin(t * math.pi), 0)
	end)
	for i = 1, 14 do
		local uhel, naklon = i * 2.4, (i % 5 - 2) * 0.35
		local r = kdo.polomer + 2.6
		local start = kdo.stred + Vector3.new(math.cos(uhel) * r, naklon * r * 0.6 + 0.5, math.sin(uhel) * r)
		hybat(k.h, kostka(k.h, Vector3.one * 0.35, z(ZLATO, i), true), i * 0.02, 0.4, function(t: number, d: Part)
			d.Size = Vector3.one * (0.42 - 0.25 * t)
			d.CFrame = CFrame.new(start:Lerp(kdo.stred, t * t)) * CFrame.Angles(t * 6, t * 5, 0)
		end)
	end
	return cekat(k.h, 0.6)
end

-- Zlate mince vystriknou kolem viteze
function UtokShow.mince(h: Hodiny, misto: Vector3, zem: number, pocet: number)
	for i = 1, pocet do
		local dil = kostka(h, Vector3.new(0.14, 0.7, 0.7), z(ZLATO, i))
		dil.Shape = Enum.PartType.Cylinder
		dil.Material = Enum.Material.Metal
		local uhel = math.random() * math.pi * 2
		local ven = 1.4 + math.random() * 2.2
		local vyska = 7 + math.random() * 4
		hybat(h, dil, i * 0.05, 1.5, function(t: number, d: Part)
			local c = t * 1.5
			local y = misto.Y + vyska * c - 11 * c * c
			d.CFrame = CFrame.new(misto.X + math.cos(uhel) * ven * c, math.max(y, zem + 0.35), misto.Z + math.sin(uhel) * ven * c) * CFrame.Angles(0, c * 12 + i, 0)
			d.Transparency = math.max(0, t - 0.85) / 0.15
		end)
	end
end

-- Zelene krizky stoupaji kolem tela (leceni v okenku; ve svete je kresli UtokEfekt.leceni)
function UtokShow.krizky(h: Hodiny, kdo: Strana)
	for i = 1, 6 do
		local uhel = i / 6 * math.pi * 2
		local r = kdo.polomer + 0.4
		local kde = kdo.zem + Vector3.new(math.cos(uhel) * r, kdo.vyska * 0.2, math.sin(uhel) * r)
		for j = 0, 1 do
			local velikost = if j == 0 then Vector3.new(0.6, 0.2, 0.2) else Vector3.new(0.2, 0.6, 0.2)
			hybat(h, kostka(h, velikost, UtokEfekt.LECENI, true), i * 0.05, 0.75, function(t: number, d: Part)
				d.Size = velikost * (1 - math.max(0, t - 0.6) / 0.4)
				d.CFrame = CFrame.new(kde + Vector3.new(0, t * (kdo.vyska + 0.6), 0)) * CFrame.Angles(0, math.pi / 2, 0)
			end)
		end
	end
end

return UtokShow
