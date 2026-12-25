--!strict
-- Vnitrek vybehu podle zivlu (zadani 20. 12.: osobity vzhled, mazlicci nemaji stat na hladkem taliri).
-- Krajina.habitat stavi plot, podlahu a kulisy u zadniho plotu. Tenhle modul prida vzor na podlahu,
-- drobnosti u bocnich plotu a na urovni 3 jednu dominantu v zadnim pruhu:
--   Ohen    popraskana kura se zhavymi sparami, cedic u plotu, sopka
--   Voda    melke jezirko s lekniny, kameny a rakosi na brehu, vodopad
--   Zeme    mech, vyslapana pesina, koreny, houby a parez, obri muchomurka
--   Vzduch  dlazdena vetrna ruzice, oblacky a vetrniky, horkovzdusny balon
-- Vyska podlahy se nemeni: mazlicci, bobule pri krmeni i sceny dal pocitaji s atributem Podlaha.
-- Tam, kde mazlicci chodi (ctverec +-Stavby.vybeh kolem stredu), jsou dily ploche (nejvys 0,1 studu nad
-- podlahou, koreny 0,2). Vyssi veci stoji tesne u bocnich plotu nebo v zadnim pruhu. Nic nekoliduje
-- a nezachyti dotyk ani klik. Dilu navic je nejvys 40 na urovni 1 a 80 na urovni 3.
-- Hybe se jen par dilu: ty jsou prime deti modelu Home a maji jmeno, ktere zna Controllers/Pohyby
-- (Lily, Blade, Hub, Flame, Cloud). Vsechno ostatni je v modelu Inside a stoji.
--
-- Vybaveni podle urovne (24. 12.), u kazdeho zivlu jine: 1 = miska u branky, 2 = hracka, 3 = domecek v rohu
-- a brana nad vchodem. Model Home nese atributy pro klienta: Zivel, Kruh (polomer) a mista, kam muze mazlicek
-- dojit: Misto_Miska, Misto_Hracka, Misto_Domecek = Vector3(x, natoceni, z) vzhledem k atributu Podlaha.
-- Lava, vlnky, bourku a hracky rozhybe Controllers/VybehyZivot.
local Studs = require(script.Parent.Studs)

local Vybehy = {}
local rgb = Color3.fromRGB

local PODLAHA = 0.49 -- vrch kruhu ze sady HomeKit, na kterem mazlicci stoji (vyska nad travou)
local PUDA = 0.46 -- vrch ctvercove podlahy kolem kruhu
local DVE_PI = math.pi * 2

-- Barva kruhu, po kterem mazlicci chodi (sada HomeKit ho ma hladky a jasny)
local KRUH: { [string]: Color3 } = {
	Ohen = rgb(58, 42, 48),
	Voda = rgb(46, 138, 186),
	Zeme = rgb(98, 158, 74),
	Vzduch = rgb(238, 245, 252),
}
local PORADI: { [string]: number } = { Ohen = 1, Voda = 2, Zeme = 3, Vzduch = 4 }

type Kde = {
	uvnitr: Model, -- nehybne dily
	domov: Model, -- model Home: jeho prime deti se jmeny z Pohyby se hybou
	misto: CFrame, -- stred vybehu na povrchu travy
	s: number, -- strana pudorysu
	uroven: number,
	R: number, -- polomer kruhu
	v: number, -- kam az dojdou stredy mazlicku
	nahoda: Random,
	dom: CFrame, -- pata dominanty na podlaze (jen uroven 3)
	kd: number, -- meritko dominanty
}

local function novy(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, neon: boolean?, tvar: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Shape = tvar or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if neon then
		p.Material = Enum.Material.Neon
	elseif p.Shape == Enum.PartType.Block then
		Studs.povrch(p) -- studs styl jako zbytek sveta
	else
		p.Material = Enum.Material.SmoothPlastic
	end
	p.CastShadow = not neon and velikost.Y >= 0.8
	p.Parent = rodic
	return p
end

-- Plochy dil na podlaze: vrch = o kolik vycniva nad kruh. Dily, ktere se prekryvaji, maji ruzny vrch.
local function plocha(k: Kde, jmeno: string, x: number, z: number, sx: number, sz: number, barva: Color3, uhel: number, vrch: number, neon: boolean?): Part
	local cf = k.misto * CFrame.new(x, PODLAHA + vrch - 0.05, z) * CFrame.Angles(0, uhel, 0)
	return novy(k.uvnitr, jmeno, cf, Vector3.new(sx, 0.1, sz), barva, neon)
end

-- Plochy pruh mezi dvema body (spara, vlnka, pesina)
local function usek(k: Kde, jmeno: string, x0: number, z0: number, x1: number, z1: number, sirka: number, barva: Color3, vrch: number, neon: boolean?): Part
	local dx, dz = x1 - x0, z1 - z0
	local delka = math.sqrt(dx * dx + dz * dz)
	return plocha(k, jmeno, (x0 + x1) / 2, (z0 + z1) / 2, delka + sirka * 0.7, sirka, barva, math.atan2(-dz, dx), vrch, neon)
end

-- Kvadr stojici na podlaze: dno = vyska spodku nad ctvercovou podlahou
local function kvadr(k: Kde, jmeno: string, x: number, dno: number, z: number, sx: number, sy: number, sz: number, barva: Color3, uhel: number?, neon: boolean?, rodic: Instance?): Part
	local cf = k.misto * CFrame.new(x, PUDA + dno + sy / 2, z) * CFrame.Angles(0, uhel or 0, 0)
	return novy(rodic or k.uvnitr, jmeno, cf, Vector3.new(sx, sy, sz), barva, neon)
end

-- Lezaty kotouc: vrch = vyska horni plochy nad kruhem
local function kolo(k: Kde, jmeno: string, x: number, z: number, prumer: number, vyska: number, vrch: number, barva: Color3, rodic: Instance?): Part
	local cf = k.misto * CFrame.new(x, PODLAHA + vrch - vyska / 2, z) * CFrame.Angles(0, 0, math.pi / 2)
	return novy(rodic or k.uvnitr, jmeno, cf, Vector3.new(vyska, prumer, prumer), barva, false, Enum.PartType.Cylinder)
end

-- Dil dominanty: poloha stredu a velikost v meritku kd od paty dominanty (x doprava, y nahoru, -z k brance)
local function dom(k: Kde, jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3, neon: boolean?, otoceni: CFrame?, rodic: Instance?): Part
	local m = k.kd
	local cf = k.dom * CFrame.new(x * m, y * m, z * m) * (otoceni or CFrame.identity)
	return novy(rodic or k.uvnitr, jmeno, cf, Vector3.new(sx, sy, sz) * m, barva, neon)
end

local function mezi(k: Kde, a: number, b: number): number
	return k.nahoda:NextNumber(a, b)
end

-- Mista tesne u bocnich plotu, odpredu dozadu. Vraci x, z a stranu (-1 vlevo, 1 vpravo).
-- Zadni rohy patri kulisam sady HomeKit, proto rada konci pred nimi.
local function uPlotu(k: Kde, naStranu: number, odstup: number): { { x: number, z: number, strana: number } }
	local mista = {}
	local zacatek, konec = -(k.s / 2 - 2.2), k.s / 2 - 5.4
	for _, strana in { -1, 1 } do
		for i = 1, naStranu do
			local krok = (konec - zacatek) / naStranu
			local z = zacatek + (i - 0.5) * krok + mezi(k, -0.22, 0.22) * krok
			table.insert(mista, { x = strana * (k.s / 2 - odstup), z = z, strana = strana })
		end
	end
	return mista
end

local function ohen(k: Kde)
	local R = k.R
	local kura, kura2, cedic = rgb(80, 56, 60), rgb(42, 31, 38), rgb(62, 46, 50)
	-- Tlumene: svitici plocha se v noci rozzari a svetlejsi oranzova by presvitila i mazlicky
	local lava, zar, ruda = rgb(196, 58, 18), rgb(222, 104, 28), rgb(255, 78, 40)
	-- Kruh je kra na lave: kolem nej sviti uzky pruh
	kolo(k, "LavaRing", 0, 0, 2 * R + 0.6, 0.1, -0.012, lava).Material = Enum.Material.Neon
	local spar = 2 + k.uroven
	local start = mezi(k, 0, DVE_PI)
	for i = 1, spar do
		local uhel = start + (i - 1) * DVE_PI / spar + mezi(k, -0.2, 0.2)
		-- Kra mezi dvema sparami
		local vedle = uhel + math.pi / spar
		local r = R * mezi(k, 0.46, 0.68)
		plocha(k, "Crust", math.cos(vedle) * r, math.sin(vedle) * r, R * mezi(k, 0.3, 0.42), R * mezi(k, 0.24, 0.34),
			if i % 2 == 0 then kura else kura2, mezi(k, 0, math.pi), 0.016 + i * 0.001)
		-- Spara: tri useky od stredu k okraji, z druheho odbocuje kratka vetev
		local x0, z0 = math.cos(uhel) * R * 0.14, math.sin(uhel) * R * 0.14
		for j = 1, 3 do
			local smer = uhel + mezi(k, -0.4, 0.4)
			local delka = R * 0.3
			local x1, z1 = x0 + math.cos(smer) * delka, z0 + math.sin(smer) * delka
			usek(k, "LavaCrack", x0, z0, x1, z1, 0.34 - j * 0.06, if j == 1 then zar else lava, 0.04 + j * 0.002, true)
			if j == 2 then
				local vetev = smer + (if i % 2 == 0 then 0.85 else -0.85)
				usek(k, "LavaCrack", x1, z1, x1 + math.cos(vetev) * R * 0.2, z1 + math.sin(vetev) * R * 0.2, 0.15, ruda, 0.036, true)
			end
			x0, z0 = x1, z1
		end
	end
	-- Zhave oko uprostred, kde se spary schazeji
	plocha(k, "LavaPool", 0, 0, R * 0.3, R * 0.3, zar, math.pi / 4 + start, 0.052, true)
	if k.uroven >= 2 then
		plocha(k, "LavaPool", R * 0.1, -R * 0.06, R * 0.2, R * 0.24, lava, start, 0.056, true)
	end
	-- Cedic u bocnich plotu, na kazdem druhem zhavy ulomek
	for i, m in uPlotu(k, 1 + k.uroven, 1.05) do
		local a = mezi(k, 0.55, 0.9)
		local vyska = a * mezi(k, 0.6, 0.95)
		kvadr(k, "Basalt", m.x, 0, m.z, a, vyska, a * mezi(k, 0.9, 1.3), if i % 2 == 0 then cedic else kura2, mezi(k, 0, math.pi))
		if i % 2 == 1 then
			kvadr(k, "Ember", m.x - m.strana * 0.1, vyska, m.z, 0.3, 0.16, 0.3, zar, mezi(k, 0, math.pi), true)
		end
	end
	if k.uroven < 3 then
		return
	end
	-- Sopka: tri patra, zhavy krater, proud lavy po predni stene a dym
	dom(k, "Volcano", 0, 0.75, 0.1, 4.3, 1.5, 2.9, cedic)
	dom(k, "Volcano", 0.1, 2.05, 0.2, 3.1, 1.1, 2.3, kura2)
	dom(k, "Volcano", 0.15, 3.1, 0.25, 2.1, 1, 1.8, cedic)
	dom(k, "Crater", 0.15, 3.75, 0.25, 1.5, 0.3, 1.3, kura2)
	dom(k, "CraterGlow", 0.15, 3.86, 0.25, 1.05, 0.14, 0.85, zar, true)
	dom(k, "LavaFlow", 0, 3.2, -0.68, 0.5, 1.2, 0.12, lava, true)
	dom(k, "LavaFlow", -0.12, 2.63, -0.82, 0.55, 0.08, 0.5, zar, true)
	dom(k, "LavaFlow", -0.25, 2.05, -0.98, 0.55, 1.15, 0.12, lava, true)
	dom(k, "LavaFlow", -0.38, 1.53, -1.17, 0.6, 0.08, 0.6, zar, true)
	dom(k, "LavaFlow", -0.5, 0.75, -1.38, 0.65, 1.5, 0.12, lava, true)
	dom(k, "LavaFlow", -0.6, 0.06, -1.9, 1.6, 0.1, 1, ruda, true)
	dom(k, "Basalt", -2.05, 0.45, -0.5, 1.1, 0.9, 1.2, kura2, false, CFrame.Angles(0, 0.4, 0))
	dom(k, "Basalt", 2.1, 0.35, -0.35, 0.9, 0.7, 1, cedic, false, CFrame.Angles(0, -0.3, 0))
	dom(k, "Flame", 0.15, 4.2, 0.25, 0.6, 0.6, 0.6, lava, true, nil, k.domov)
	local dym = rgb(126, 116, 122)
	dom(k, "Cloud", 0.35, 5.1, 0.3, 1.1, 0.8, 1, dym, false, nil, k.domov).Transparency = 0.25
	dom(k, "Cloud", -0.15, 6.05, 0.4, 0.8, 0.6, 0.7, dym, false, nil, k.domov).Transparency = 0.45
end

local function voda(k: Kde)
	local R = k.R
	local hladina, pena, vlnka = rgb(128, 216, 255), rgb(240, 250, 252), rgb(214, 246, 255)
	local kamen, kamen2 = rgb(156, 166, 178), rgb(122, 134, 150)
	local list, list2, kvet, stred = rgb(84, 176, 96), rgb(120, 198, 110), rgb(255, 158, 202), rgb(255, 226, 120)
	local stonek, palice = rgb(72, 150, 84), rgb(124, 82, 54)
	-- Pena na brehu a mela voda nad dnem: mazlicci se v ni brodi
	kolo(k, "Foam", 0, 0, 2 * R + 0.7, 0.1, -0.012, pena)
	local tun = kolo(k, "Water", 0, 0, 2 * R - 0.5, 0.1, 0.07, hladina)
	tun.Transparency = 0.5
	tun.CastShadow = false
	-- Lekniny: prvni dva se pohupuji (Pohyby), na ostatnich muze byt kvet
	local leknin = 1 + 2 * k.uroven
	local start = mezi(k, 0, DVE_PI)
	for i = 1, leknin do
		local uhel = start + (i - 1) * DVE_PI / leknin + mezi(k, -0.25, 0.25)
		local r = R * mezi(k, 0.42, 0.8)
		local x, z = math.cos(uhel) * r, math.sin(uhel) * r
		local prumer = mezi(k, 0.95, 1.5)
		local hybeSe = i <= 2
		kolo(k, if hybeSe then "Lily" else "Pad", x, z, prumer, 0.06, 0.092, if i % 2 == 0 then list else list2, if hybeSe then k.domov else nil)
		if not hybeSe and i % 2 == 1 then
			kvadr(k, "LilyBloom", x, PODLAHA - PUDA + 0.092, z, 0.42, 0.26, 0.42, kvet, math.pi / 4)
			kvadr(k, "LilyBloom", x, PODLAHA - PUDA + 0.352, z, 0.2, 0.12, 0.2, stred, 0)
		end
	end
	-- Vlnky na hladine a ploche kameny, ktere z ni vycnivaji
	for i = 1, 2 + k.uroven do
		local uhel = start + 0.6 + (i - 1) * DVE_PI / (2 + k.uroven)
		local r = R * mezi(k, 0.2, 0.62)
		local x, z = math.cos(uhel) * r, math.sin(uhel) * r
		local delka = mezi(k, 0.8, 1.5)
		usek(k, "Ripple", x - delka / 2, z, x + delka / 2, z + mezi(k, -0.15, 0.15), 0.12, vlnka, 0.076 + i * 0.001, true)
	end
	for i = 1, 1 + k.uroven do
		local uhel = start + 1.9 + (i - 1) * DVE_PI / (1 + k.uroven)
		local r = R * mezi(k, 0.6, 0.86)
		plocha(k, "Pebble", math.cos(uhel) * r, math.sin(uhel) * r, mezi(k, 0.6, 1), mezi(k, 0.5, 0.8), if i % 2 == 0 then kamen else kamen2, mezi(k, 0, math.pi), 0.1 + i * 0.002)
	end
	-- Breh: kameny u plotu, u nekterych rakos; v prednich rozich musle a hvezdice
	for i, m in uPlotu(k, 1 + k.uroven, 1.05) do
		local a = mezi(k, 0.55, 0.9)
		kvadr(k, "Stone", m.x, 0, m.z, a, a * mezi(k, 0.5, 0.75), a * mezi(k, 0.9, 1.4), if i % 2 == 0 then kamen else kamen2, mezi(k, 0, math.pi))
		if i % 2 == 1 or k.uroven >= 3 then
			local vyska = mezi(k, 1.5, 2.3)
			local zr = m.z + a * 0.9
			kvadr(k, "Reed", m.x + m.strana * 0.1, 0, zr, 0.2, vyska, 0.2, stonek)
			kvadr(k, "ReedTop", m.x + m.strana * 0.1, vyska, zr, 0.34, 0.6, 0.34, palice)
		end
	end
	local rohy = { { -1, -1 }, { 1, -1 }, { -1, -0.55 }, { 1, -0.6 } }
	for i = 1, 1 + k.uroven do
		local roh = rohy[i]
		local x, z = roh[1] * (k.s / 2 - 1.9 - mezi(k, 0, 0.5)), roh[2] * (k.s / 2 - 1.9)
		if i % 2 == 1 then
			plocha(k, "Starfish", x, z, 0.7, 0.24, rgb(255, 150, 96), 0.4, -0.01)
			plocha(k, "Starfish", x, z, 0.24, 0.7, rgb(255, 150, 96), 0.4, -0.012)
		else
			kvadr(k, "Shell", x, 0, z, 0.5, 0.22, 0.4, rgb(255, 240, 226), 0.6)
		end
	end
	if k.uroven < 3 then
		return
	end
	-- Vodopad: skala se tremi stupni, voda pada do tunky a tece k jezirku
	local proud, mech = rgb(130, 226, 255), rgb(96, 170, 96)
	dom(k, "Rock", 0, 0.8, 0.2, 4.2, 1.6, 2.6, kamen)
	dom(k, "Rock", 0.2, 2.15, 0.4, 3.2, 1.1, 2, kamen2)
	dom(k, "Rock", -0.2, 3.25, 0.5, 2.2, 1.1, 1.6, kamen)
	dom(k, "Rock", 0.95, 4.2, 0.6, 1, 0.8, 1, kamen2, false, CFrame.Angles(0, 0.3, 0))
	dom(k, "Moss", -0.95, 3.84, 0.6, 0.6, 0.1, 1.2, mech)
	dom(k, "Spring", 0, 3.83, 0.15, 1, 0.1, 0.9, hladina, true)
	dom(k, "Fall", 0, 3.25, -0.36, 1, 1.15, 0.14, proud, true)
	dom(k, "Fall", 0.05, 2.73, -0.45, 1.05, 0.1, 0.5, hladina, true)
	dom(k, "Fall", 0.1, 2.15, -0.66, 1.1, 1.15, 0.14, proud, true)
	dom(k, "Fall", 0.15, 1.63, -0.85, 1.15, 0.1, 0.6, hladina, true)
	dom(k, "Fall", 0.2, 0.8, -1.16, 1.2, 1.6, 0.14, proud, true)
	dom(k, "Splash", 0.2, 0.2, -1.5, 1.8, 0.4, 0.7, pena)
	dom(k, "Splash", -0.35, 0.5, -1.45, 0.5, 0.4, 0.4, pena)
	dom(k, "Stone", -2.1, 0.4, -0.6, 1, 0.8, 1.1, kamen2, false, CFrame.Angles(0, 0.5, 0))
	dom(k, "Stone", 2.2, 0.3, -0.4, 0.8, 0.6, 0.9, kamen, false, CFrame.Angles(0, -0.4, 0))
	dom(k, "Reed", 1.95, 1.3, 0.5, 0.22, 2.6, 0.22, stonek)
	dom(k, "ReedTop", 1.95, 2.9, 0.5, 0.38, 0.7, 0.38, palice)
	-- Potucek od tunky k jezirku
	local pata = k.misto:PointToObjectSpace((k.dom * CFrame.new(0.2 * k.kd, 0, -1.7 * k.kd)).Position)
	local smer = Vector3.new(-pata.X, 0, -pata.Z)
	if smer.Magnitude > R + 0.4 then
		local konec = pata + smer.Unit * (smer.Magnitude - R + 0.3)
		usek(k, "Stream", pata.X, pata.Z, konec.X, konec.Z, 0.9, hladina, -0.004)
	end
end

local function zeme(k: Kde)
	local R = k.R
	local mech, mech2, hlina = rgb(66, 124, 60), rgb(130, 190, 92), rgb(142, 110, 72)
	local koren, kura, leta = rgb(104, 74, 50), rgb(112, 84, 58), rgb(206, 170, 116)
	local noha, cervena, okrova = rgb(240, 228, 204), rgb(226, 66, 58), rgb(232, 168, 80)
	kolo(k, "MossRing", 0, 0, 2 * R + 0.7, 0.1, -0.012, mech)
	-- Polstare mechu ve dvou odstinech
	local polstar = 3 + 2 * k.uroven
	local start = mezi(k, 0, DVE_PI)
	for i = 1, polstar do
		local uhel = start + (i - 1) * DVE_PI / polstar + mezi(k, -0.25, 0.25)
		local r = R * mezi(k, 0.35, 0.9)
		plocha(k, "Moss", math.cos(uhel) * r, math.sin(uhel) * r, R * mezi(k, 0.24, 0.4), R * mezi(k, 0.2, 0.32),
			if i % 2 == 0 then mech else mech2, mezi(k, 0, math.pi), 0.014 + i * 0.001)
	end
	-- Vyslapana pesina od branky ke stredu
	local kroku = if k.uroven == 1 then 2 else 3
	for i = 1, kroku do
		local z = -(k.s / 2 - 1.9) + (i - 1) * (k.s / 2 - 1.9) * 0.72 / kroku + 0.5
		plocha(k, "Path", mezi(k, -0.4, 0.4), z, mezi(k, 1.7, 2.3), (k.s / 2) * 0.26, hlina, mezi(k, -0.2, 0.2), 0.03 + i * 0.001)
	end
	-- Koreny: od plotu dovnitr, cim dal, tim tenci a nizsi
	local mista = uPlotu(k, 1 + k.uroven, 0.85)
	local korenu = 1 + k.uroven
	for i = 1, korenu do
		local m = mista[if i % 2 == 1 then (i + 1) // 2 else #mista // 2 + i // 2]
		local x0, z0 = m.x, m.z
		local smer = if m.strana < 0 then 0 else math.pi
		for j = 1, 3 do
			smer += mezi(k, -0.55, 0.55)
			local delka = k.s * 0.085
			local x1, z1 = x0 + math.cos(smer) * delka, z0 + math.sin(smer) * delka
			local sirka = 0.46 - j * 0.1
			local vyska = 0.46 - j * 0.11 -- nad podlahou; posledni usek lezi skoro naplocho i na kruhu
			local dx, dz = x1 - x0, z1 - z0
			novy(k.uvnitr, "Root", k.misto * CFrame.new((x0 + x1) / 2, PUDA + vyska / 2 - 0.05, (z0 + z1) / 2) * CFrame.Angles(0, math.atan2(-dz, dx), 0),
				Vector3.new(delka + sirka * 0.7, vyska + 0.1, sirka), koren)
			x0, z0 = x1, z1
		end
	end
	-- Houby u plotu a kviti
	for i, m in mista do
		if i % 2 == 0 or k.uroven >= 2 then
			local a = mezi(k, 0.75, 1.2)
			local z = m.z + 1
			kvadr(k, "Stem", m.x, 0, z, 0.3 * a, 0.55 * a, 0.3 * a, noha)
			kvadr(k, "Cap", m.x, 0.55 * a, z, 0.85 * a, 0.36 * a, 0.85 * a, if i % 2 == 0 then cervena else okrova, mezi(k, 0, 0.6))
		end
	end
	local kviti = { rgb(255, 255, 255), rgb(255, 214, 96), rgb(255, 160, 190) }
	for i = 1, 2 + k.uroven do
		local uhel = start + 0.9 + (i - 1) * DVE_PI / (2 + k.uroven)
		local r = R * mezi(k, 0.9, 1.08)
		kvadr(k, "Clover", math.cos(uhel) * r, 0, math.sin(uhel) * r, 0.28, 0.2, 0.28, kviti[(i - 1) % 3 + 1], mezi(k, 0, math.pi))
	end
	if k.uroven < 3 then
		-- Parez v pravem prednim rohu (na urovni 3 tam stoji domecek)
		local px, pz = k.s / 2 - 1.75, -(k.s / 2 - 1.95)
		kvadr(k, "Stump", px, 0, pz, 1.25, 0.9, 1.25, kura, 0.3)
		kvadr(k, "StumpTop", px, 0.9, pz, 0.95, 0.06, 0.95, leta, 0.3)
		kvadr(k, "Root", px - 0.75, 0, pz + 0.25, 0.7, 0.3, 0.4, kura, 0.5)
		kvadr(k, "Root", px + 0.1, 0, pz + 0.8, 0.4, 0.26, 0.7, kura, 0.2)
		return
	end
	-- Obri muchomurka
	local cervena2, bila, lupeny = rgb(240, 86, 68), rgb(255, 250, 240), rgb(226, 206, 170)
	dom(k, "GiantStem", 0, 1, 0.2, 1.5, 2, 1.5, noha)
	dom(k, "GiantStem", 0.05, 2.7, 0.2, 1.15, 1.4, 1.15, rgb(250, 240, 220))
	dom(k, "Skirt", 0.05, 2.5, 0.2, 1.9, 0.2, 1.9, bila)
	dom(k, "Gills", 0.05, 3.5, 0.2, 4, 0.25, 3.2, lupeny)
	dom(k, "GiantCap", 0.05, 4.05, 0.2, 4.6, 0.9, 3.6, cervena)
	dom(k, "GiantCap", 0.05, 4.85, 0.2, 3.5, 0.75, 2.7, cervena2)
	dom(k, "GiantCap", 0.05, 5.5, 0.2, 2.1, 0.55, 1.7, cervena)
	dom(k, "Spot", -2, 4.52, -0.3, 0.6, 0.08, 0.6, bila)
	dom(k, "Spot", 1.95, 4.52, -0.75, 0.5, 0.08, 0.5, bila)
	dom(k, "Spot", -1.35, 5.25, -0.45, 0.5, 0.08, 0.5, bila)
	dom(k, "Spot", 1.3, 5.25, 0.5, 0.45, 0.08, 0.45, bila)
	dom(k, "Spot", 0.2, 5.8, -0.1, 0.55, 0.08, 0.55, bila)
	dom(k, "Spot", 0.9, 4.05, -1.62, 0.6, 0.5, 0.08, bila)
	dom(k, "Spot", -1.1, 4.1, -1.62, 0.5, 0.4, 0.08, bila)
	dom(k, "Stem", -1.9, 0.35, -0.7, 0.36, 0.7, 0.36, noha)
	dom(k, "Cap", -1.9, 0.9, -0.7, 1, 0.42, 1, okrova)
	dom(k, "Stem", 1.85, 0.25, -0.9, 0.3, 0.5, 0.3, noha)
	dom(k, "Cap", 1.85, 0.66, -0.9, 0.8, 0.34, 0.8, cervena2)
end

local function vzduch(k: Kde)
	local R = k.R
	local bila, modra, zlata = rgb(252, 252, 255), rgb(170, 208, 244), rgb(255, 208, 110)
	local oblak, tyc = rgb(250, 252, 255), rgb(238, 228, 208)
	kolo(k, "GoldRing", 0, 0, 2 * R + 0.5, 0.1, -0.012, zlata)
	-- Dlazba: ctyri dlazdice kolem stredu a osm v kruhu, uprostred vetrna ruzice
	for i = 1, 4 do
		local uhel = math.pi / 4 + (i - 1) * math.pi / 2
		plocha(k, "Tile", math.cos(uhel) * R * 0.38, math.sin(uhel) * R * 0.38, R * 0.3, R * 0.3, if i % 2 == 0 then modra else bila, -uhel, 0.02)
	end
	for i = 1, 8 do
		local uhel = (i - 1) * math.pi / 4 + math.pi / 8
		plocha(k, "Tile", math.cos(uhel) * R * 0.74, math.sin(uhel) * R * 0.74, R * 0.3, R * 0.34, if i % 2 == 0 then bila else modra, -uhel, 0.02)
	end
	plocha(k, "Compass", 0, 0, R * 1.1, R * 0.11, zlata, 0, 0.03)
	plocha(k, "Compass", 0, 0, R * 0.11, R * 1.1, zlata, 0, 0.032)
	plocha(k, "Compass", 0, 0, R * 0.2, R * 0.2, rgb(255, 232, 150), math.pi / 4, 0.036)
	if k.uroven >= 2 then
		for i = 1, 8 do
			local uhel = (i - 1) * math.pi / 4
			plocha(k, "Stud", math.cos(uhel) * R * 0.9, math.sin(uhel) * R * 0.9, R * 0.1, R * 0.1, zlata, -uhel + math.pi / 4, 0.02)
		end
	end
	if k.uroven >= 3 then
		for i = 1, 8 do
			local uhel = (i - 1) * math.pi / 4 + math.pi / 8
			plocha(k, "Tile", math.cos(uhel) * R * 1.12, math.sin(uhel) * R * 1.12, R * 0.13, R * 0.18, modra, -uhel, 0.02)
		end
	end
	-- Stopy vetru v rozich a po stranach
	local stopy = { { -0.8, -0.84, 0.5 }, { 0.8, -0.84, -0.5 }, { -0.86, 0.12, 0.2 }, { 0.86, -0.2, -0.2 }, { 0.5, -0.9, 0 } }
	local a = k.s / 2 - 1.2
	for i = 1, 2 + k.uroven do
		local st = stopy[i]
		local x, z = st[1] * a, st[2] * a
		local delka = R * 0.2
		local cs, sn = math.cos(st[3]), math.sin(st[3])
		usek(k, "Breeze", x - cs * delka, z - sn * delka, x + cs * delka, z + sn * delka, 0.14, bila, -0.016)
		usek(k, "Breeze", x - cs * delka * 0.6 + sn * 0.34, z - sn * delka * 0.6 - cs * 0.34, x + cs * delka * 0.6 + sn * 0.34, z + sn * delka * 0.6 - cs * 0.34, 0.1, bila, -0.019)
	end
	-- Oblacky u plotu
	local mista = uPlotu(k, 2, 1.1)
	for i = 1, 1 + k.uroven do
		local m = mista[if i % 2 == 1 then (i + 1) // 2 else 2 + i // 2]
		local z = m.z + 0.9
		kvadr(k, "Puff", m.x, 0, z, 1.1, 0.55, 1.5, oblak).CastShadow = false
		kvadr(k, "Puff", m.x + m.strana * 0.08, 0.55, z + 0.15, 0.75, 0.38, 0.9, oblak).CastShadow = false
	end
	-- Vetrniky na tyckach u bocniho plotu (lopatky a stred toci Pohyby)
	local barvy = { rgb(255, 120, 110), rgb(120, 190, 240) }
	for i = 1, math.min(k.uroven, 2) do
		local strana = if i == 1 then -1 else 1
		local x, z = strana * (k.s / 2 - 1.05), -(k.s / 2) * 0.3 + (i - 1) * 1.4
		kvadr(k, "Stick", x, 0, z, 0.18, 2.5, 0.18, tyc)
		local osa = k.misto * CFrame.new(x, PUDA + 2.4, z - 0.2)
		novy(k.domov, "Blade", osa * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(1.5, 0.3, 0.1), bila)
		novy(k.domov, "Blade", osa * CFrame.Angles(0, 0, -math.pi / 4), Vector3.new(1.5, 0.3, 0.16), barvy[i])
		novy(k.domov, "Hub", osa * CFrame.new(0, 0, -0.1), Vector3.new(0.28, 0.28, 0.12), zlata, true)
	end
	if k.uroven < 3 then
		return
	end
	-- Horkovzdusny balon uvazany ke koliku
	local kos, kos2, nebe, cervena = rgb(176, 122, 70), rgb(132, 88, 52), rgb(120, 190, 240), rgb(255, 110, 100)
	dom(k, "Peg", 0, 0.15, -0.6, 0.4, 0.3, 0.4, kos2)
	dom(k, "Tether", 0, 1.75, -0.25, 0.1, 2.98, 0.1, tyc, false, CFrame.Angles(0.237, 0, 0))
	dom(k, "Basket", 0, 3.7, 0.1, 1.3, 1, 1.3, kos)
	dom(k, "Basket", 0, 4.27, 0.1, 1.5, 0.16, 1.5, kos2)
	dom(k, "Rope", -0.55, 4.85, 0.1, 0.1, 1, 0.1, tyc)
	dom(k, "Rope", 0.55, 4.85, 0.1, 0.1, 1, 0.1, tyc)
	dom(k, "Flame", 0, 4.7, 0.1, 0.42, 0.42, 0.42, rgb(255, 150, 60), true, nil, k.domov)
	dom(k, "Balloon", 0, 5.75, 0.1, 1.8, 0.8, 1.8, zlata)
	dom(k, "Balloon", 0, 6.65, 0.1, 3, 1, 3, bila)
	dom(k, "Balloon", 0, 7.75, 0.1, 3.8, 1.2, 3.8, nebe)
	dom(k, "Balloon", 0, 8.85, 0.1, 3.4, 1, 3.4, bila)
	dom(k, "Balloon", 0, 9.65, 0.1, 2.2, 0.6, 2.2, zlata)
	dom(k, "Balloon", 0, 10.1, 0.1, 0.7, 0.3, 0.7, cervena)
end

---------------------------------------------------------------------------------------------------
-- Vybaveni podle urovne: miska, hracka, domecek a brana
---------------------------------------------------------------------------------------------------

type Barvy = { zed: Color3, ram: Color3, strecha: Color3, znak: Color3, napln: Color3, sousto: Color3 }
local VYBAVA: { [string]: Barvy } = {
	Ohen = { zed = rgb(92, 66, 68), ram = rgb(46, 36, 42), strecha = rgb(222, 82, 46), znak = rgb(255, 160, 52), napln = rgb(255, 118, 36), sousto = rgb(62, 46, 50) },
	Voda = { zed = rgb(240, 248, 252), ram = rgb(58, 140, 200), strecha = rgb(46, 138, 186), znak = rgb(120, 228, 255), napln = rgb(92, 196, 250), sousto = rgb(255, 150, 96) },
	Zeme = { zed = rgb(168, 118, 74), ram = rgb(104, 74, 50), strecha = rgb(226, 66, 58), znak = rgb(255, 196, 84), napln = rgb(120, 190, 92), sousto = rgb(214, 60, 90) },
	Vzduch = { zed = rgb(250, 252, 255), ram = rgb(150, 190, 232), strecha = rgb(255, 208, 110), znak = rgb(255, 236, 150), napln = rgb(206, 236, 255), sousto = rgb(255, 222, 120) },
}

-- Postavicka nebo hracka z vic dilu: m = jeji stred, dily jsou deti vlastniho modelu, at jdou hybat najednou
local function hracka(k: Kde, m: CFrame, pohyb: string): (jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3, neon: boolean?, otoceni: CFrame?, tvar: Enum.PartType?) -> ()
	local model = Instance.new("Model")
	model.Name = "Toy"
	model.WorldPivot = m
	model:SetAttribute("Pohyb", pohyb)
	model.Parent = k.uvnitr
	return function(jmeno, x, y, z, sx, sy, sz, barva, neon, otoceni, tvar)
		novy(model, jmeno, m * CFrame.new(x, y, z) * (otoceni or CFrame.identity), Vector3.new(sx, sy, sz), barva, neon, tvar)
	end
end

local otocit = CFrame.Angles

local HRACKY: { [string]: (k: Kde, x: number, z: number) -> () } = {
	-- Mic ze zhaveho kamene ve dvou obroucich
	Ohen = function(k, x, z)
		kvadr(k, "ToyRing", x, 0, z, 1.3, 0.16, 1.3, rgb(46, 36, 42), 0.4)
		local d = hracka(k, k.misto * CFrame.new(x, PUDA + 0.85, z), "mic")
		d("Ball", 0, 0, 0, 1.4, 1.4, 1.4, rgb(196, 62, 40), false, nil, Enum.PartType.Ball)
		d("Band", 0, 0, 0, 0.24, 1.46, 1.46, rgb(255, 184, 72), false, nil, Enum.PartType.Cylinder)
		d("Band", 0, 0, 0, 0.22, 1.45, 1.45, rgb(255, 118, 36), false, otocit(0, math.pi / 2, 0), Enum.PartType.Cylinder)
	end,
	-- Gumova kachnicka v kaluzi
	Voda = function(k, x, z)
		kolo(k, "ToyRing", x, z, 2.2, 0.1, 0.03, rgb(92, 196, 250))
		local zluta = rgb(255, 214, 74)
		local d = hracka(k, k.misto * CFrame.new(x, PUDA + 0.5, z) * otocit(0, -0.7, 0), "kachna")
		d("Duck", 0, 0, 0.1, 1, 0.65, 1.4, zluta)
		d("Duck", 0, 0.42, 0.75, 0.6, 0.35, 0.4, zluta)
		d("Duck", 0, 0.7, -0.35, 0.75, 0.75, 0.7, zluta)
		d("Beak", 0, 0.6, -0.82, 0.42, 0.2, 0.34, rgb(255, 130, 52))
		d("Eye", -0.39, 0.82, -0.5, 0.06, 0.18, 0.18, rgb(35, 44, 71))
		d("Eye", 0.39, 0.82, -0.5, 0.06, 0.18, 0.18, rgb(35, 44, 71))
	end,
	-- Houpacka z klady
	Zeme = function(k, x, z)
		novy(k.uvnitr, "ToyLog", k.misto * CFrame.new(x, PUDA + 0.4, z) * otocit(0, math.pi / 2, 0), Vector3.new(1.1, 0.8, 0.8), rgb(112, 84, 58), false, Enum.PartType.Cylinder)
		local d = hracka(k, k.misto * CFrame.new(x, PUDA + 0.9, z), "houpacka")
		d("Plank", 0, 0, 0, 3, 0.2, 0.9, rgb(206, 154, 96))
		d("Seat", -1.2, 0.16, 0, 0.5, 0.14, 0.96, rgb(226, 66, 58))
		d("Seat", 1.2, 0.16, 0, 0.5, 0.14, 0.96, rgb(255, 196, 84))
	end,
	-- Drak na provazku
	Vzduch = function(k, x, z)
		kvadr(k, "Peg", x, 0, z, 0.4, 0.4, 0.4, rgb(176, 122, 70))
		novy(k.uvnitr, "String", k.misto * CFrame.new(x, PUDA + 1.6, z), Vector3.new(0.07, 2.5, 0.07), rgb(238, 228, 208))
		local d = hracka(k, k.misto * CFrame.new(x, PUDA + 3.3, z), "drak")
		d("Kite", 0, 0, 0, 1.2, 1.2, 0.14, rgb(255, 120, 110), false, otocit(0, 0, math.pi / 4))
		d("Kite", 0, 0, 0, 0.16, 1.7, 0.2, rgb(252, 252, 255))
		d("Kite", 0, 0, 0, 1.7, 0.16, 0.22, rgb(252, 252, 255))
		d("Tail", 0.1, -1.1, 0.1, 0.5, 0.2, 0.1, rgb(255, 208, 110), false, otocit(0, 0, 0.4))
		d("Tail", -0.1, -1.5, 0.2, 0.4, 0.18, 0.1, rgb(120, 190, 240), false, otocit(0, 0, -0.4))
	end,
}

local function domecek(k: Kde, element: string, b: Barvy)
	local a = math.clamp(k.s / 24, 0.75, 1.05)
	local x, z = k.s / 2 - 1.95, -(k.s / 2 - 1.95)
	local m = k.misto * CFrame.lookAt(Vector3.new(x, PUDA, z), Vector3.new(0, PUDA, 0)) -- dvere miri doprostred
	local function dil(jmeno: string, dx: number, dy: number, dz: number, sx: number, sy: number, sz: number, barva: Color3, neon: boolean?, otoceni: CFrame?)
		novy(k.uvnitr, jmeno, m * CFrame.new(dx * a, dy * a, dz * a) * (otoceni or CFrame.identity), Vector3.new(sx, sy, sz) * a, barva, neon)
	end
	dil("House", 0, 0.85, 0, 1.9, 1.7, 1.8, b.zed)
	dil("Door", 0, 0.6, -0.9, 0.95, 1.2, 0.12, rgb(48, 38, 44))
	dil("Doorway", 0, 1.26, -0.94, 1.2, 0.2, 0.16, b.ram)
	dil("Roof", 0, 1.9, -0.05, 2.5, 0.45, 2.4, b.strecha)
	dil("Roof", 0, 2.32, -0.05, 1.7, 0.42, 1.8, b.strecha)
	dil("Crest", 0, 2.75, -0.05, 0.5, 0.5, 0.5, b.znak, true, otocit(math.pi / 4, 0, math.pi / 4))
	if element == "Zeme" then -- strecha je klobouk muchomurky
		dil("Spot", -0.8, 2.15, -1.02, 0.4, 0.08, 0.3, rgb(255, 250, 240))
		dil("Spot", 0.6, 2.55, -0.5, 0.4, 0.08, 0.4, rgb(255, 250, 240))
	end
end

-- Brana nad vchodem: stoji na sloupcich branky, pruchod zustava vysoky pres 5 studu
local function brana(k: Kde, element: string, b: Barvy)
	local z = -(k.s / 2 - 0.5)
	local function dil(jmeno: string, x: number, y: number, sx: number, sy: number, sz: number, barva: Color3, neon: boolean?, otoceni: CFrame?)
		novy(k.uvnitr, jmeno, k.misto * CFrame.new(x, y, z) * (otoceni or CFrame.identity), Vector3.new(sx, sy, sz), barva, neon)
	end
	for _, strana in { -1, 1 } do
		dil("ArchPost", strana * 2.75, 4.05, 0.55, 4.2, 0.6, b.ram)
	end
	dil("ArchBeam", 0, 6.4, 6.6, 0.5, 0.8, b.ram)
	dil("Emblem", 0, 5.8, 0.75, 0.75, 0.3, b.znak, true, otocit(0, 0, math.pi / 4))
	if element == "Ohen" then
		dil("ArchTop", 0, 6.85, 2.6, 0.4, 0.9, b.strecha)
	elseif element == "Voda" then
		for i = -1, 1 do
			dil("Wave", i * 1.9, 6.85 + (i % 2) * 0.12, 1.5, 0.6, 1, if i == 0 then b.znak else b.zed)
		end
	elseif element == "Zeme" then
		dil("Leaves", -1.8, 6.95, 2.4, 0.9, 1.3, rgb(98, 170, 80))
		dil("Leaves", 1.7, 6.85, 2.1, 0.7, 1.2, rgb(66, 134, 62))
		dil("Blossom", 0.2, 6.85, 0.6, 0.4, 0.6, rgb(255, 160, 190))
	else
		dil("Puff", -1.9, 6.95, 2.3, 0.8, 1.3, b.zed)
		dil("Puff", 1.9, 6.95, 2.3, 0.8, 1.3, b.zed)
		dil("Puff", 0, 7, 1.7, 0.9, 1.1, rgb(226, 240, 250))
	end
end

local function vybaveni(k: Kde, element: string)
	local b = VYBAVA[element]
	local postavitHracku = HRACKY[element]
	if not b or not postavitHracku then
		return
	end
	local x, z = math.max(k.s / 2 - 4.6, 3.6), -(k.s / 2 - 1.75)
	local stat = -(k.s / 2 - 3.3) -- mazlicek stoji kousek pred veci, jeste na plose, po ktere chodi
	k.domov:SetAttribute("Zivel", element)
	k.domov:SetAttribute("Kruh", k.R)

	kvadr(k, "Bowl", -x, 0, z, 1.6, 0.42, 1.2, b.strecha)
	kvadr(k, "BowlFood", -x, 0.4, z, 1.3, 0.08, 0.9, b.napln, 0, element == "Ohen")
	kvadr(k, "Morsel", -x - 0.3, 0.46, z + 0.1, 0.36, 0.26, 0.36, b.sousto, 0.5)
	kvadr(k, "Morsel", -x + 0.32, 0.46, z - 0.08, 0.32, 0.22, 0.32, b.sousto, 1.1)
	k.domov:SetAttribute("Misto_Miska", Vector3.new(-x, 0, stat))
	if k.uroven < 2 then
		return
	end
	postavitHracku(k, x, z)
	k.domov:SetAttribute("Misto_Hracka", Vector3.new(x, 0, stat))
	if k.uroven < 3 then
		return
	end
	domecek(k, element, b)
	brana(k, element, b)
	-- Pred dvermi, zady k domecku (tvar mazlicku miri k -Z)
	local d = k.s / 2 - 3.6
	k.domov:SetAttribute("Misto_Domecek", Vector3.new(d, math.pi * 0.75, -d))
end

local STAVITELE: { [string]: (k: Kde) -> () } = { Ohen = ohen, Voda = voda, Zeme = zeme, Vzduch = vzduch }

-- Rozvrh zadniho pruhu na urovni 3: kulisa (siroka 6,6 k) se posune doleva a vpravo vedle ni stoji dominanta.
-- Vraci posun kulisy, stred dominanty a jeji meritko. Na nizsich urovnich je vsechno 0.
function Vybehy.rozvrh(s: number, k: number, uroven: number): (number, number, number)
	if uroven < 3 then
		return 0, 0, 0
	end
	local pul = s / 2 - 3.9 -- volna polovina zadniho pruhu mezi zahonky sady HomeKit
	local kulisa = 3.3 * k
	local kd = math.clamp((pul - kulisa - 0.2) / 2.2, 0.6, 1.15)
	local dominanta = 2.2 * kd
	local mezera = math.max((2 * pul - 2 * kulisa - 2 * dominanta) / 3, 0)
	return -pul + mezera + kulisa, pul - mezera - dominanta, kd
end

-- Prebarvi kruh sady HomeKit, po kterem mazlicci chodi
function Vybehy.kruh(kulisy: Model, element: string)
	local barva = KRUH[element]
	local kruh = kulisy:FindFirstChild("Vybeh")
	if barva and kruh and kruh:IsA("BasePart") then
		kruh.Color = barva
	end
end

-- Postavi vnitrek. model = Home, misto = stred na povrchu travy, s = strana pudorysu, meritko = meritko sady
-- HomeKit (z nej plyne polomer kruhu), k = meritko kulisy u zadniho plotu, id = cislo vybehu (dva stejne
-- vybehy vedle sebe nemaji stejny vzor, tentyz vybeh ho ma po kazde prestavbe stejny).
function Vybehy.postavit(model: Model, misto: CFrame, element: string, uroven: number, s: number, meritko: number, k: number, id: number)
	local stavitel = STAVITELE[element]
	if not stavitel then
		return
	end
	local uvnitr = Instance.new("Model")
	uvnitr.Name = "Inside"
	local _, stred, kd = Vybehy.rozvrh(s, k, uroven)
	local kde: Kde = {
		uvnitr = uvnitr,
		domov = model,
		misto = misto,
		s = s,
		uroven = uroven,
		R = 4.018 * meritko,
		v = s / 2 - 2.8,
		nahoda = Random.new(id * 7919 + uroven * 131 + (PORADI[element] or 0)),
		dom = misto * CFrame.new(stred, PUDA, s / 2 - 2.4),
		kd = kd,
	}
	stavitel(kde)
	vybaveni(kde, element)
	uvnitr.Parent = model
end

return Vybehy
