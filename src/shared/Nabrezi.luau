--!strict
-- Vzhled verejneho pristavu kolem mola (20. 12.: pristav ma ladit s dnesnim svetem ostrovu).
-- Tri celky ve stejnem stylu jako domovske ostrovy:
--   1) kuly kolem okraje s lucernami a snurou praporku (jako cesty a ploty parcel),
--   2) kamenna hradba se dvema vezemi za varhanami (jako vez s hnizdy) s praporci,
--   3) tmave podium pod ctyrmi deskami, podpera vodniho kola a naklad u okraju,
--   4) dva stanky, kotva s lany a vyhlidka s dalekohledem (24. 12.), odkud je videt na trate lovu vajec.
-- Vsechno je jen na pohled. Veze, hradba, bedny, pulty a vyhlidka koliduji, zbytek ne. Prodavace, racky a
-- vecerni svetla dela klient (Controllers/PristavZivot), dalekohled Controllers/Dalekohled. O nicem nerozhoduje.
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
-- Stanky: kde stoji prodavac (za pultem, celem k -Z) a kdo to je. Cte to Controllers/PristavZivot.
Nabrezi.STANKY = {
	{ kdo = "kachna", misto = CFrame.lookAt(Vector3.new(-23, 0, -20), Vector3.new(0, 0, -6)) },
	{ kdo = "krab", misto = CFrame.lookAt(Vector3.new(-26, 0, 9.5), Vector3.new(-4, 0, -8)) },
}
-- Vyhlidka vpravo vpredu: stred podlahy a jeji vyska. Od schodu vede cesta mimo mista, kde hraci vystupuji.
Nabrezi.VYHLIDKA = Vector3.new(22.5, 7, -20.75)
Nabrezi.DALEKOHLED = Vector3.new(25.6, 7, -18.2)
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
local FOSNY = rgb(186, 138, 86)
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

-- 4) Stanek (27 dilu). m = stred na prknech, pult je na strane -Z. ryby = pult s rybami, jinak s vejci.
local function stanek(rodic: Instance, m: CFrame, barva: Color3, ryby: boolean)
	kvadr(rodic, "Counter", m, 0, -1.6, 0, 2.5, 7.2, 1.3, DREVO)
	kvadr(rodic, "CounterTop", m, 0, -1.7, 2.5, 2.8, 7.8, 2.1, DREVO_SVETLE)
	kvadr(rodic, "Shelf", m, 0, 3.2, 0, 3.4, 7, 0.9, DREVO_TMAVE)
	for _, sx in { -1, 1 } do
		ozdoba(kvadr(rodic, "StallPost", m, sx * 3.7, -2.3, 0, 6.4, 0.5, 0.5, DREVO_TMAVE))
		ozdoba(kvadr(rodic, "StallPost", m, sx * 3.7, 2.6, 0, 7.4, 0.5, 0.5, DREVO_TMAVE))
	end
	-- Prouzkovana strecha se svazuje k zakaznikum a vpredu visi zoubky
	for i = -3, 2 do
		local x = (i + 0.5) * 1.5
		local pruh = if i % 2 == 0 then barva else KREM
		ozdoba(Studs.dil(rodic, "Awning", m * CFrame.new(x, 7.05, -0.1) * CFrame.Angles(-0.17, 0, 0), Vector3.new(1.5, 0.3, 6.6), pruh))
		ozdoba(kvadr(rodic, "AwningFlap", m, x, -3.3, if i % 2 == 0 then 5.6 else 5.8, 6.5, 1.5, 0.25, pruh)).CastShadow = false
	end
	if ryby then
		for i = -1, 1 do
			local ryba = m * CFrame.new(i * 2.1, 3.05, -1.8) * CFrame.Angles(0, 0.5 + i * 0.2, 0)
			ozdoba(Studs.dil(rodic, "Fish", ryba, Vector3.new(0.8, 0.5, 1.6), if i == 0 then ZLUTA else MED)).CastShadow = false
			ozdoba(Studs.dil(rodic, "FishTail", ryba * CFrame.new(0, 0, 1.05), Vector3.new(1.1, 0.4, 0.5), CERVENA)).CastShadow = false
		end
	else
		for i = -1, 1 do
			local barvaVejce = if i == -1 then CERVENA elseif i == 0 then ZLUTA else MED
			ozdoba(kvadr(rodic, "ToyEgg", m, i * 2.1, -1.8, 2.8, 4, 1.1, 1.1, barvaVejce)).CastShadow = false
			ozdoba(kvadr(rodic, "ToyEggTip", m, i * 2.1, -1.8, 4, 4.5, 0.7, 0.7, KREM)).CastShadow = false
		end
	end
	ozdoba(kvadr(rodic, "ShelfBox", m, -1.8, 3.2, 3.4, 4.6, 1.6, 0.9, ZLUTA)).CastShadow = false
	ozdoba(kvadr(rodic, "ShelfBox", m, 1.6, 3.2, 3.4, 4.9, 1.3, 0.9, MED)).CastShadow = false
end

-- Vyhlidka na kulech se schody, zabradlim, lavickou, prouzkovanou strechou a dalekohledem (asi 45 dilu)
local function vyhlidka(rodic: Instance, stred: CFrame)
	local VRCH = Nabrezi.VYHLIDKA.Y
	local m = stred * CFrame.new(Nabrezi.VYHLIDKA.X, 0, Nabrezi.VYHLIDKA.Z)
	kvadr(rodic, "LookoutFloor", m, 0, 0, VRCH - 0.6, VRCH, 10, 8.5, FOSNY)
	ozdoba(kvadr(rodic, "LookoutRim", m, 0, 0, VRCH - 1.1, VRCH - 0.6, 10.6, 9.1, MODRA))
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			ozdoba(kvadr(rodic, "LookoutLeg", m, sx * 4.4, sz * 3.6, 0, VRCH - 1.1, 1, 1, DREVO_TMAVE))
			ozdoba(kvadr(rodic, "RoofPost", m, sx * 4.7, sz * 3.95, VRCH, VRCH + 7.6, 0.6, 0.6, DREVO_TMAVE))
		end
	end
	-- Schody vedou podel okraje mola k -X, kazdy o jeden stud vys
	local SCHODU = VRCH - 1
	for i = 1, SCHODU do
		kvadr(rodic, "LookoutStep", m, -5 - (SCHODU - i + 0.5) * 1.5, -2, i - 0.5, i, 1.7, 4, if i % 2 == 0 then FOSNY else DREVO_SVETLE)
	end
	for _, sz in { -1, 1 } do
		local dole = (m * CFrame.new(-5 - SCHODU * 1.5, -0.3, -2 + sz * 1.7)).Position
		local nahore = (m * CFrame.new(-5, VRCH - 0.7, -2 + sz * 1.7)).Position
		ozdoba(tram(rodic, "StepBeam", dole, nahore, 0.5, 0.7, DREVO_TMAVE))
	end
	-- Zabradli drzi divaky nahore, otevrene je jen ke schodum
	kvadr(rodic, "LookoutRail", m, 4.8, 0, VRCH + 2, VRCH + 2.5, 0.5, 8.4, DREVO_SVETLE)
	kvadr(rodic, "LookoutRail", m, 0, -4.05, VRCH + 2, VRCH + 2.5, 9.2, 0.5, DREVO_SVETLE)
	kvadr(rodic, "LookoutRail", m, 0, 4.05, VRCH + 2, VRCH + 2.5, 9.2, 0.5, DREVO_SVETLE)
	kvadr(rodic, "LookoutRail", m, -4.8, 2.1, VRCH + 2, VRCH + 2.5, 0.5, 3.6, DREVO_SVETLE)
	for _, p in { Vector2.new(0, -4.05), Vector2.new(0, 4.05), Vector2.new(4.8, 0), Vector2.new(-4.8, 0.3) } do
		ozdoba(kvadr(rodic, "RailPost", m, p.X, p.Y, VRCH, VRCH + 2, 0.5, 0.5, DREVO_TMAVE))
	end
	kvadr(rodic, "Bench", m, 1.2, -3, VRCH + 1, VRCH + 1.4, 5.6, 1.3, PODIUM)
	for _, sx in { -1, 1 } do
		ozdoba(kvadr(rodic, "BenchLeg", m, 1.2 + sx * 2.2, -3, VRCH, VRCH + 1, 0.5, 1, DREVO_TMAVE))
	end
	for i = -2, 2 do
		ozdoba(kvadr(rodic, "LookoutRoof", m, i * 2.3, 0, VRCH + 7.6, VRCH + 8.1, 2.3, 10, if i % 2 == 0 then MED else KREM))
	end
	ozdoba(kvadr(rodic, "LookoutRoofTop", m, 0, 0, VRCH + 8.1, VRCH + 8.8, 6.9, 5.6, MED))
	lucerna(rodic, m * CFrame.new(-4.7, 0, 3.95), VRCH + 2.6)
	-- Dalekohled na trojnozce miri mezi dve trate na strane +X
	local dal = Instance.new("Model")
	dal.Name = "Spyglass"
	local pata = stred * CFrame.new(Nabrezi.DALEKOHLED)
	local mireni = CFrame.lookAt(pata.Position + Vector3.new(0, 3.2, 0), pata.Position + Vector3.new(8, 4.6, 5))
	for i = 0, 2 do
		local uhel = i * 2 * math.pi / 3
		local noha = pata.Position + Vector3.new(math.cos(uhel) * 1, 0, math.sin(uhel) * 1)
		ozdoba(tram(dal, "Leg", noha, pata.Position + Vector3.new(0, 3, 0), 0.3, 0.3, DREVO_TMAVE))
	end
	ozdoba(Studs.dil(dal, "Tube", mireni, Vector3.new(0.9, 0.9, 2.4), ZLUTA))
	ozdoba(Studs.dil(dal, "TubeFront", mireni * CFrame.new(0, 0, -1.9), Vector3.new(1.25, 1.25, 1.6), MODRA))
	hladky(dal, "Lens", mireni * CFrame.new(0, 0, -2.74), Vector3.new(0.9, 0.9, 0.1), rgb(150, 226, 255), Enum.Material.Neon)
	dal.Parent = rodic
end

-- Stara kotva, smotana lana a bedny u stanku (15 dilu)
local function vybaveni(rodic: Instance, stred: CFrame)
	local kotva = stred * CFrame.new(8, 0, -33.5) * CFrame.Angles(0, 0.5, 0.2)
	ozdoba(kvadr(rodic, "Anchor", kotva, 0, 0, 0.4, 5.6, 0.9, 0.9, KAMEN_TMAVY))
	ozdoba(kvadr(rodic, "Anchor", kotva, 0, 0, 4.4, 5.1, 3.4, 0.8, KAMEN_TMAVY))
	ozdoba(kvadr(rodic, "Anchor", kotva, 0, 0, 0, 0.9, 4.4, 0.9, KAMEN_TMAVY))
	for _, sx in { -1, 1 } do
		ozdoba(kvadr(rodic, "Anchor", kotva, sx * 2.3, 0, 0.6, 2, 0.9, 0.9, KAMEN_TMAVY))
	end
	for i, misto in { Vector3.new(-9, 0, -33), Vector3.new(30, 0, -10.5) } do
		for k = 0, 2 do
			local prumer = 3 - k * 0.5
			hladky(rodic, "RopeCoil", stred * CFrame.new(misto + Vector3.new(0, 0.25 + k * 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.5, prumer, prumer), if (k + i) % 2 == 0 then PROVAZ else DREVO_SVETLE, nil, Enum.PartType.Cylinder)
		end
	end
	local bedny = stred * CFrame.new(-17, 0, -28) * CFrame.Angles(0, math.rad(-20), 0)
	kvadr(rodic, "Crate", bedny, 0, 0, 0, 2.6, 2.6, 2.6, DREVO_SVETLE)
	kvadr(rodic, "Crate", bedny, -3, 0.4, 0, 2.2, 2.2, 2.2, PODIUM)
	ozdoba(kvadr(rodic, "CrateFish", bedny, 0, 0, 2.6, 3.1, 1.8, 0.9, MED)).CastShadow = false
end

-- Postavi vsechno do modelu Decor uvnitr pristavu. stred = Molo.STRED.
function Nabrezi.postavit(pristav: Instance, stred: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Decor"
	kuly(model, stred)
	hradba(model, stred)
	-- Stred mola zustava volny pro cestu na start.
	naklad(model, stred)
	stanek(model, stred * Nabrezi.STANKY[1].misto, CERVENA, true)
	stanek(model, stred * Nabrezi.STANKY[2].misto, MED, false)
	vyhlidka(model, stred)
	vybaveni(model, stred)
	model.WorldPivot = stred
	model.Parent = pristav
	return model
end

return Nabrezi
