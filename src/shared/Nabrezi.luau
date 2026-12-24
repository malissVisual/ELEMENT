--!strict
-- Vzhled verejneho pristavu kolem mola (20. 12.: pristav ma ladit s dnesnim svetem ostrovu).
-- Tri celky ve stejnem stylu jako domovske ostrovy:
--   1) kuly kolem okraje s lucernami a snurou praporku (jako cesty a ploty parcel),
--   2) kamenna hradba se dvema vezemi za varhanami (jako vez s hnizdy) s praporci,
--   3) tmave podium pod ctyrmi deskami, podpera vodniho kola a naklad u okraju.
-- Vsechno je jen na pohled. Veze, hradba a bedny koliduji, zbytek ne. O nicem nerozhoduje.
--
-- Souradnice jsou mistni vzhledem k Molo.STRED: y = 0 je vrch prken, +Z miri k varhanam,
-- -Z k mistum, kde hraci vystupuji (polomer 28) a kde kotvi jejich cluny (polomer 46).
local Blackwake = require(script.Parent.Blackwake)
local Molo = require(script.Parent.Molo)
local Studs = require(script.Parent.Studs)

local Nabrezi = {}
local rgb = Color3.fromRGB

-- Osa vodniho kola. Lopatky jsou siroke 3,4: o 4,5 studu za okrajem prken uz nezasahuji do lemu mola.
Nabrezi.KOLO = Vector3.new(-(Molo.POLOMER + 4.5), 2.5, 6)
-- Vrch podia. Desky se znaky lezi na nem (Pristav je o tolik zveda).
Nabrezi.VRCH_PODIA = 0.14

local POLOMER_KULU = Molo.POLOMER + 1 -- kuly stoji v lemu mola
local POCET_KULU = 16
local VRCH_KULU = 5
local VYSKA_SNURY = 4.6

local DREVO = rgb(120, 84, 56)
local DREVO_TMAVE = rgb(96, 66, 46)
local DREVO_SVETLE = rgb(214, 170, 110)
local PODIUM = rgb(150, 100, 62)
local STRISKA = rgb(96, 60, 44)
local PROVAZ = rgb(232, 208, 150)
local ZARE = rgb(255, 215, 136)
local MODRA = rgb(23, 57, 80)
local MED = rgb(57, 142, 137)
local KREM = rgb(246, 232, 198)
local CERVENA = rgb(232, 72, 72)
local ZLUTA = rgb(255, 192, 74)
local KAMEN = rgb(116, 118, 124)
local KAMEN_SVETLY = rgb(142, 142, 138)
local KAMEN_TMAVY = rgb(76, 80, 90)
local MECH = rgb(88, 134, 74)
local OKNO = rgb(30, 34, 44)
local PRAPORKY = { CERVENA, ZLUTA, MED, KREM }

local function ozdoba(p: Part): Part
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- Kvadr s vystupky. x a z = stred vzhledem k mistu, y0 a y1 = spodek a vrch nad nim.
local function kvadr(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3): Part
	local p = Studs.dil(rodic, jmeno, m * CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(sx, y1 - y0, sz), barva)
	p.CanTouch = false
	return p
end

-- Hladky dil bez vystupku (latka, provaz, svetlo, sud)
local function hladky(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, material: Enum.Material?, tvar: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Shape = tvar or Enum.PartType.Block
	p.Anchored = true
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CastShadow = false
	ozdoba(p)
	p.Parent = rodic
	return p
end

-- Tram s vystupky mezi dvema body
local function tram(rodic: Instance, jmeno: string, a: Vector3, b: Vector3, sirka: number, vyska: number, barva: Color3): Part
	local p = Studs.dil(rodic, jmeno, CFrame.lookAt(a:Lerp(b, 0.5), b), Vector3.new(sirka, vyska, (b - a).Magnitude), barva)
	p.CanTouch = false
	return p
end

-- Lucerna na vrchu kulu (stejna jako u cest na ostrovech)
local function lucerna(rodic: Instance, m: CFrame, vrch: number)
	local svetlo = hladky(rodic, "Lamp", m * CFrame.new(0, vrch + 0.6, 0), Vector3.new(1.2, 1.2, 1.2), ZARE, Enum.Material.Neon)
	local zare = Instance.new("PointLight")
	zare.Color = rgb(255, 214, 150)
	zare.Range = 14
	zare.Brightness = 0.9
	zare.Shadows = false
	zare.Parent = svetlo
	ozdoba(kvadr(rodic, "LampRoof", m, 0, 0, vrch + 1.2, vrch + 1.6, 2, 2, STRISKA)).CastShadow = false
end

-- Prekazi usecka a-b (nebo bod, kdyz a = b) v nektere z bran na trate? Pocita se jen v pudorysu.
local function uBrany(a: Vector3, b: Vector3, dosah: number): boolean
	local plocha = Vector3.new(1, 0, 1)
	for _, trat in Blackwake.COURSES do
		local start = trat.pads[1].top * plocha
		local od, smer = a * plocha, (b - a) * plocha
		local podil = if smer.Magnitude > 0 then math.clamp((start - od):Dot(smer) / smer:Dot(smer), 0, 1) else 0
		if (od + smer * podil - start).Magnitude < dosah then
			return true
		end
	end
	return false
end

-- 1) Kuly kolem mola (16), na kazdem druhem lucerna, mezi nimi snura se tremi praporky.
-- Dva kuly stoji po stranach vodniho kola: misto snury je spojuje tram, ktery nese jeho osu.
local function kuly(rodic: Instance, stred: CFrame)
	local uhelKola = math.atan2(Nabrezi.KOLO.X, Nabrezi.KOLO.Z)
	local krok = 2 * math.pi / POCET_KULU
	local mista: { CFrame } = {}
	for k = 1, POCET_KULU do
		local uhel = uhelKola + (k - 0.5) * krok
		local m = stred * CFrame.new(math.sin(uhel) * POLOMER_KULU, 0, math.cos(uhel) * POLOMER_KULU) * CFrame.Angles(0, uhel, 0)
		mista[k] = m
		-- Volny pruchod z mola na zacatek kazde trate.
		if uBrany(m.Position, m.Position, 6) then continue end
		ozdoba(kvadr(rodic, "Pile", m, 0, 0, -5.5, VRCH_KULU, 1.4, 1.4, DREVO_TMAVE))
		if k % 2 == 1 then
			lucerna(rodic, m, VRCH_KULU)
		else
			ozdoba(kvadr(rodic, "PileCap", m, 0, 0, VRCH_KULU, VRCH_KULU + 0.4, 1.8, 1.8, DREVO_SVETLE)).CastShadow = false
		end
	end
	local barva = 0
	for k = 1, POCET_KULU - 1 do
		if uBrany(mista[k].Position, mista[k + 1].Position, 7) then continue end
		local a = (mista[k] * CFrame.new(0, VYSKA_SNURY, 0)).Position
		local b = (mista[k + 1] * CFrame.new(0, VYSKA_SNURY, 0)).Position
		hladky(rodic, "Bunting", CFrame.lookAt(a:Lerp(b, 0.5), b), Vector3.new(0.2, 0.2, (b - a).Magnitude), PROVAZ)
		for i = 1, 3 do
			barva += 1
			local bod = a:Lerp(b, i / 4) - Vector3.new(0, 0.65, 0)
			hladky(rodic, "Pennant", CFrame.lookAt(bod, bod + (b - a)), Vector3.new(0.14, 1.1, 0.9), PRAPORKY[(barva - 1) % #PRAPORKY + 1])
		end
	end
	-- Podpera kola: tram mezi kuly po jeho stranach a osa od tramu k naboji
	local vyska = Nabrezi.KOLO.Y
	local a = (mista[POCET_KULU] * CFrame.new(0, vyska, 0)).Position
	local b = (mista[1] * CFrame.new(0, vyska, 0)).Position
	ozdoba(tram(rodic, "WheelBeam", a, b, 0.8, 0.8, DREVO))
	local uTramu = math.sin(uhelKola) * POLOMER_KULU * math.cos(krok / 2) + 0.5
	local uNaboje = Nabrezi.KOLO.X + 1.9
	ozdoba(kvadr(rodic, "WheelAxle", stred, (uTramu + uNaboje) / 2, Nabrezi.KOLO.Z, vyska - 0.35, vyska + 0.35, uTramu - uNaboje, 0.7, DREVO_TMAVE))
end

-- Kamenna vez (15 dilu). m = stred paty na prknech, celem k prichazejicim (-Z). strana = kam vlaje praporek.
local function vez(rodic: Instance, m: CFrame, strana: number)
	kvadr(rodic, "TowerFoot", m, 0, 0, -0.4, 1, 6, 6, KAMEN_TMAVY)
	kvadr(rodic, "TowerShaft", m, 0, 0, 1, 11, 5, 5, KAMEN)
	ozdoba(kvadr(rodic, "TowerBand", m, 0, 0, 6, 6.6, 5.4, 5.4, KAMEN_SVETLY))
	kvadr(rodic, "TowerTop", m, 0, 0, 11, 12, 6.2, 6.2, KAMEN_SVETLY)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			ozdoba(kvadr(rodic, "TowerMerlon", m, sx * 2.3, sz * 2.3, 12, 13.2, 1.6, 1.6, KAMEN))
		end
	end
	-- Okno se svetlem a praporec na celni stene
	ozdoba(kvadr(rodic, "TowerWindow", m, 0, -2.55, 7.6, 9.8, 1.4, 0.2, OKNO)).CastShadow = false
	hladky(rodic, "TowerGlow", m * CFrame.new(0, 8.7, -2.68), Vector3.new(0.8, 1.4, 0.1), ZARE, Enum.Material.Neon)
	hladky(rodic, "Banner", m * CFrame.new(0, 3.7, -2.6), Vector3.new(1.8, 3.8, 0.16), MED)
	hladky(rodic, "BannerHem", m * CFrame.new(0, 2.05, -2.61), Vector3.new(1.9, 0.5, 0.2), KREM)
	hladky(rodic, "BannerMark", m * CFrame.new(0, 4.2, -2.61) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.9, 0.9, 0.2), ZLUTA)
	-- Zerd s praporkem a mech u paty
	ozdoba(kvadr(rodic, "TowerPole", m, 0, 0, 12, 16.4, 0.3, 0.3, DREVO)).CastShadow = false
	ozdoba(kvadr(rodic, "TowerFlag", m, strana * 1.15, 0, 15.1, 16.3, 2, 0.16, CERVENA)).CastShadow = false
	ozdoba(kvadr(rodic, "TowerMoss", m, -strana * 2.1, -2.2, 1, 1.7, 1.6, 1.4, MECH)).CastShadow = false
end

-- 2) Hradba za varhanami se dvema vezemi (42 dilu). Cluny kotvi jen vpredu, zadni okraj nikdo nepotrebuje.
local function hradba(rodic: Instance, stred: CFrame)
	local ZED = 35.4 -- osa zadni zdi (varhany konci na z = 34)
	local PUL = 11
	kvadr(rodic, "Wall", stred, 0, ZED, -0.4, 4.2, 2 * PUL, 1.6, KAMEN)
	for i = -2, 2 do
		ozdoba(kvadr(rodic, "WallMerlon", stred, i * 4.5, ZED, 4.2, 5.3, 2.2, 1.6, KAMEN_SVETLY))
	end
	for _, strana in { -1, 1 } do
		local uVeze = Vector3.new(strana * 17.5, 0, 27)
		local uZdi = Vector3.new(strana * PUL, 0, ZED)
		uZdi += (uZdi - uVeze).Unit * 0.8 -- kousek pres roh, at v nem nezustane zarez
		-- Kridlo je o 0,2 nizsi nez zadni zed: jejich vrchy se v rohu prekryvaji a nesmi lezet v jedne rovine
		local a = stred:PointToWorldSpace(uVeze + Vector3.new(0, 1.8, 0))
		local b = stred:PointToWorldSpace(uZdi + Vector3.new(0, 1.8, 0))
		tram(rodic, "Wall", a, b, 1.6, 4.4, KAMEN)
		for _, podil in { 0.36, 0.7 } do
			local bod = a:Lerp(b, podil) + Vector3.new(0, 2.7, 0)
			ozdoba(Studs.dil(rodic, "WallMerlon", CFrame.lookAt(bod, bod + (b - a)), Vector3.new(1.6, 1, 2), KAMEN_SVETLY))
		end
		vez(rodic, stred * CFrame.new(uVeze), strana)
	end
end

-- 3) Podium pod deskami (2 dily) a naklad u okraju (8 dilu), mimo mista vystupu
local function podium(rodic: Instance, stred: CFrame)
	local z = Molo.STRED_DESEK.Z
	local lem = ozdoba(kvadr(rodic, "StageRim", stred, 0, z, 0, 0.06, 30, 30, MODRA))
	lem.CastShadow = false
	local plocha = ozdoba(kvadr(rodic, "Stage", stred, 0, z, 0, Nabrezi.VRCH_PODIA, 28, 28, PODIUM))
	plocha.CastShadow = false
end

local function naklad(rodic: Instance, stred: CFrame)
	-- Bedny u vodniho kola
	local vlevo = stred * CFrame.new(-29, 0, 17) * CFrame.Angles(0, math.rad(12), 0)
	kvadr(rodic, "Crate", vlevo, 0, 0, 0, 3, 3, 3, DREVO_SVETLE)
	kvadr(rodic, "Crate", vlevo * CFrame.Angles(0, math.rad(24), 0), 0.2, 0, 3, 5.4, 2.4, 2.4, PODIUM)
	kvadr(rodic, "Crate", vlevo, 3.4, 1.6, 0, 2.4, 2.4, 2.4, PODIUM)
	-- Sudy a bedna na druhe strane, mezi branami Blackwake Run a Kraken Climb
	local vpravo = stred * CFrame.new(33.5, 0, 10.5) * CFrame.Angles(0, math.rad(-18), 0)
	kvadr(rodic, "Crate", vpravo, 0, 0, 0, 2.8, 2.8, 2.8, DREVO_SVETLE)
	for i, misto in { Vector3.new(-3.2, 0, 0.6), Vector3.new(-1.4, 0, 3) } do
		local nastojato = vpravo * CFrame.new(misto) * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.pi / 2)
		hladky(rodic, "Barrel", nastojato, Vector3.new(3, 2.4, 2.4), if i == 1 then DREVO else PODIUM, nil, Enum.PartType.Cylinder).CastShadow = true
		hladky(rodic, "BarrelHoop", nastojato, Vector3.new(0.4, 2.56, 2.56), MODRA, nil, Enum.PartType.Cylinder)
	end
end

-- Postavi vsechno do modelu Decor uvnitr pristavu. stred = Molo.STRED.
function Nabrezi.postavit(pristav: Instance, stred: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Decor"
	kuly(model, stred)
	hradba(model, stred)
	-- Stred mola zustava volny pro cestu na start.
	naklad(model, stred)
	model.WorldPivot = stred
	model.Parent = pristav
	return model
end

return Nabrezi
