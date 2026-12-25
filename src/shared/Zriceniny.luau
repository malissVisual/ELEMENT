--!strict
-- Zriceniny na ostrovech Blossom a Frost: druhy a treti dungeon (Shared.Boj, docs/Dungeony). Stoji na poloostrove
-- vedle ostrova (Obrys.ZRICENINA). Pudorys, kolbiste, stupne a brana jsou stejne jako u Shared.Arena, takze v nich
-- funguji podoby bojovniku, kamera souboje (Controllers/Zapas schovava dily Arena.BRANA) i plameny (ArenaFlame).
-- Blossom: zahradni dvur s cervenou branou torii, zivymi ploty a rozkvetlymi stromy v rozich.
-- Frost: zasnezena pevnost z ledu s modrymi ohni, krystaly a rampouchy.
-- Tady je jen vzhled; stavi je Systems/Pribeh a o soubojich rozhoduje server.
local Arena = require(script.Parent.Arena)
local Obrys = require(script.Parent.Obrys)
local Pozemky = require(script.Parent.Pozemky)
local Studs = require(script.Parent.Studs)

local Zriceniny = {}
local rgb = Color3.fromRGB

type Barvy = {
	podlaha: Color3, kruh: Color3, znak: Color3,
	zed: Color3, zedSvetla: Color3, koruna: Color3, stupen: Color3,
	porost: Color3, porostSvetly: Color3,
	plamen: Color3, zare: Color3,
}
local BARVY: { [number]: Barvy } = {
	[2] = {
		podlaha = rgb(236, 214, 190), kruh = rgb(244, 178, 198), znak = rgb(255, 226, 234),
		zed = rgb(204, 176, 180), zedSvetla = rgb(224, 198, 198), koruna = rgb(140, 92, 110), stupen = rgb(228, 208, 200),
		porost = rgb(92, 150, 84), porostSvetly = rgb(255, 170, 200),
		plamen = rgb(255, 150, 190), zare = rgb(255, 170, 200),
	},
	[3] = {
		podlaha = rgb(206, 232, 246), kruh = rgb(150, 206, 238), znak = rgb(240, 250, 255),
		zed = rgb(104, 140, 178), zedSvetla = rgb(132, 170, 204), koruna = rgb(240, 248, 255), stupen = rgb(170, 206, 230),
		porost = rgb(236, 246, 255), porostSvetly = rgb(250, 253, 255),
		plamen = rgb(110, 214, 255), zare = rgb(130, 210, 255),
	},
}

-- Stred zriceniny na trave poloostrova, brana (-Z) miri k ostrovu. domov = povrch domovskeho ostrova.
function Zriceniny.misto(domov: CFrame, ostrov: number): CFrame
	local z = Obrys.ZRICENINA
	return Pozemky.stred(domov, ostrov) * CFrame.Angles(0, math.rad(z.uhel[ostrov]), 0) * CFrame.new(0, 0, z.dal)
end

-- Poloostrov s pisecnym brehem a lavka pres plaz. Je soucast krajiny ostrova (Shared.Krajina), stoji i v nahledu.
function Zriceniny.poloostrov(rodic: Instance, domov: CFrame, ostrov: number, breh: Color3, zem: Color3)
	local z = Obrys.ZRICENINA
	local misto = Zriceniny.misto(domov, ostrov)
	-- Breh lezi o kousek niz nez plaz ostrova, at se jejich vrchy neperou o stejnou rovinu
	Studs.kruh(rodic, "RuinShore", misto, z.polomer, -20, -1.06, breh)
	Studs.kruh(rodic, "RuinGround", misto, z.trava, -3, 0, zem)
	local b = BARVY[ostrov]
	-- Lavka od okraje travy ostrova az k brane
	local od, po = Obrys.DALSI - 2, z.dal - Arena.STRANA / 2
	Studs.dil(rodic, "RuinPath", misto * CFrame.new(0, -0.55, (od + po) / 2 - z.dal), Vector3.new(7, 1.3, po - od), b.stupen)
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			local kul = Studs.dil(rodic, "RuinPost", misto * CFrame.new(s * 3.9, 0.5, od + 3 + k * 5 - z.dal), Vector3.new(0.8, 3.2, 0.8), b.koruna)
			kul.CanCollide = false
			local hlava = Studs.dil(rodic, "RuinPostTop", kul.CFrame * CFrame.new(0, 1.9, 0), Vector3.new(1.1, 0.6, 1.1), b.kruh)
			hlava.CanCollide = false
		end
	end
end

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

local function ohen(model: Model, misto: CFrame, x: number, y: number, z: number, b: Barvy)
	ozdoba(model, "Brazier", misto, x, y, z, 1.6, 0.4, 1.6, b.koruna:Lerp(rgb(40, 40, 60), 0.4))
	local plamen = ozdoba(model, "ArenaFlame", misto, x, y + 0.4, z, 0.9, 1.1, 0.9, b.plamen)
	plamen.Material = Enum.Material.Neon
	plamen.CastShadow = false
	local zare = Instance.new("PointLight")
	zare.Color = b.zare
	zare.Range = 14
	zare.Brightness = 1.1
	zare.Shadows = false
	zare.Parent = plamen
end

local STRED = Arena.STRANA / 2 - 0.8 -- osa zdi

-- Podlaha, nizke zdi a stupne pro divaky: rozmery jako Arena.postavit
local function dvur(model: Model, misto: CFrame, b: Barvy)
	dil(model, "Sand", misto, 0, 0, 0, 18, 0.3, 18, b.podlaha)
	ozdoba(model, "Ring", misto, 0, 0.3, 0, 11, 0.06, 11, b.kruh)
	ozdoba(model, "Ring", misto, 0, 0.3, 0, 11, 0.07, 11, b.kruh).CFrame *= CFrame.Angles(0, math.pi / 4, 0)
	ozdoba(model, "Emblem", misto, 0, 0.36, 0, 2.6, 0.08, 2.6, b.znak).CFrame *= CFrame.Angles(0, math.pi / 4, 0)
	dil(model, "Wall", misto, 0, 0, STRED, 17, 2.4, 1.6, b.zed)
	for _, s in { -1, 1 } do
		dil(model, "Wall", misto, s * STRED, 0, 0, 1.6, 2.4, 17, if s < 0 then b.zed else b.zedSvetla)
		dil(model, "Wall", misto, s * 6.6, 0, -STRED, 4.2, 2.4, 1.6, b.zed)
		dil(model, "WallTop", misto, s * 6.6, 2.4, -STRED, 4.2, 0.7, 1.8, b.koruna)
		dil(model, "Step", misto, s * (STRED - 1.5), 0.3, 0.5, 1.4, 0.9, 13, b.stupen)
	end
	dil(model, "Step", misto, 0, 0.3, STRED - 1.5, 13, 0.9, 1.4, b.stupen)
end

local function blossom(model: Model, misto: CFrame, b: Barvy)
	local CERVENA, CERVENA_TMAVA, DREVO = rgb(206, 62, 66), rgb(92, 40, 52), rgb(112, 74, 62)
	local KVET, KVET_SVETLY = rgb(250, 150, 186), rgb(255, 196, 216)
	-- Brana torii: sikmo zuzene sloupy, dvojity preklad s presahem a zvednutymi konci
	for _, s in { -1, 1 } do
		dil(model, "GatePost", misto, s * 3.7, 0, -STRED, 1.2, 7, 1.2, CERVENA)
		dil(model, "GatePost", misto, s * 3.7, 0, -STRED, 1.7, 0.8, 1.7, CERVENA_TMAVA)
		ozdoba(model, "GateDecor", misto, s * 6.1, 8.3, -STRED, 1.6, 0.7, 1.9, CERVENA_TMAVA).CFrame *= CFrame.Angles(0, 0, s * 0.3)
	end
	dil(model, "Lintel", misto, 0, 5.3, -STRED, 9.4, 0.7, 0.9, CERVENA)
	dil(model, "Lintel", misto, 0, 7, -STRED, 11, 0.8, 1.4, CERVENA)
	ozdoba(model, "LintelCap", misto, 0, 7.8, -STRED, 11.4, 0.5, 1.9, CERVENA_TMAVA)
	ozdoba(model, "GateDecor", misto, 0, 5.9, -STRED - 0.1, 1.3, 1.2, 1, b.znak)
	-- Na zdech rostou zive ploty s kvety, kus je vylomeny
	for _, k in { { -5, 7 }, { 4.2, 8.4 } } do
		ozdoba(model, "Hedge", misto, k[1], 2.4, STRED, k[2], 1, 1.9, b.porost)
	end
	for _, s in { -1, 1 } do
		ozdoba(model, "Hedge", misto, s * STRED, 2.4, -3.6, 1.9, 1, 9, b.porost)
		ozdoba(model, "Hedge", misto, s * STRED, 2.4, 5.6, 1.9, 0.8, 5, b.porost:Lerp(rgb(140, 190, 100), 0.4))
		for i, z in { -6.6, -3.4, -0.6, 4.4, 7 } do
			ozdoba(model, "Bloom", misto, s * (STRED + (i % 2) * 0.4 - 0.2), 3.3, z, 1, 0.6, 1, if i % 2 == 0 then KVET else KVET_SVETLY)
		end
	end
	for i, x in { -7.4, -5, -2.6, 1.4, 4, 7 } do
		ozdoba(model, "Bloom", misto, x, 3.3, STRED - (i % 2) * 0.4, 1.1, 0.6, 1, if i % 2 == 0 then KVET_SVETLY else KVET)
	end
	-- Predni rohy: kamenne lucerny s ohnem. Zadni rohy: rozkvetle stromy nad dvorem.
	for _, s in { -1, 1 } do
		local x = s * STRED
		dil(model, "Pillar", misto, x, 0, -STRED, 2.2, 3.8, 2.2, b.zedSvetla)
		dil(model, "PillarCap", misto, x, 3.8, -STRED, 3, 0.6, 3, b.koruna)
		ohen(model, misto, x, 4.4, -STRED, b)
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				ozdoba(model, "LanternPost", misto, x + sx * 1.05, 4.4, -STRED + sz * 1.05, 0.3, 1.9, 0.3, b.zed)
			end
		end
		ozdoba(model, "LanternRoof", misto, x, 6.3, -STRED, 3.4, 0.5, 3.4, b.koruna)
		ozdoba(model, "LanternRoof", misto, x, 6.8, -STRED, 2, 0.5, 2, b.koruna)
		dil(model, "Trunk", misto, x, 0, STRED, 1.8, 7.4, 1.8, DREVO)
		ozdoba(model, "Branch", misto, x - s * 1.8, 6.2, STRED - 0.6, 3.6, 0.7, 0.7, DREVO).CFrame *= CFrame.Angles(0, 0, -s * 0.35)
		for i, k in { { 0, 6.8, 0, 6.4, 2, 5.6 }, { -1.2, 8.8, -0.4, 4.8, 1.6, 4.4 }, { 0.6, 10.4, 0.4, 2.8, 1.2, 2.8 }, { -3.6, 6.4, -1.2, 2.8, 1.4, 2.6 } } do
			ozdoba(model, "Canopy", misto, x + s * k[1], k[2], STRED + k[3], k[4], k[5], k[6], if i % 2 == 0 then KVET_SVETLY else KVET)
		end
		-- Zlomeny sloup vedle dvora
		dil(model, "Column", misto, s * 13.2, 0, 1.5 * s, 1.6, 3 + s, 1.6, b.zedSvetla)
		ozdoba(model, "Moss", misto, s * 13.2, 3 + s, 1.5 * s, 1.2, 0.25, 1.4, b.porost)
	end
	dil(model, "Column", misto, 13, 0, 5.4, 1.5, 1.5, 3.4, b.zed).CFrame *= CFrame.Angles(0, 0.5, 0)
	-- Spadane okvetni platky u zdi (kolbiste zustava volne)
	for i, k in { { -7.2, -6.8 }, { 7.4, -5.6 }, { -6.4, 6.6 }, { 6.2, 7 }, { -7.6, -1.6 }, { 7.6, 2.2 }, { 3, 7.4 }, { -2.8, -7.8 } } do
		ozdoba(model, "Petal", misto, k[1], 0.3, k[2], 0.9, 0.08, 0.7, if i % 2 == 0 then KVET else KVET_SVETLY).CFrame *= CFrame.Angles(0, i * 1.1, 0)
	end
end

local function frost(model: Model, misto: CFrame, b: Barvy)
	local LED, LED_TMAVY, SNIH = rgb(150, 226, 252), rgb(84, 158, 214), rgb(246, 251, 255)
	local function krystal(jmeno: string, x: number, spodek: number, z: number, sirka: number, vyska: number, naklonX: number, naklonZ: number, barva: Color3)
		local p = ozdoba(model, jmeno, misto, x, spodek, z, sirka, vyska, sirka, barva)
		p.CFrame *= CFrame.Angles(naklonX, 0.6, naklonZ)
		p.Transparency = 0.12
	end
	-- Koruna zdi: snehova cepice a ledove zuby
	ozdoba(model, "SnowCap", misto, -3.5, 2.4, STRED, 9.4, 0.7, 2.1, SNIH)
	ozdoba(model, "SnowCap", misto, 5.5, 2.4, STRED, 5.4, 0.5, 2.1, SNIH)
	for i, x in { -7, -4.4, -1.8, 4.4, 7 } do
		krystal("IceSpike", x, 2.6, STRED + 0.2, 1, 2 + (i % 3) * 0.9, 0.08, (i % 2 - 0.5) * 0.3, if i % 2 == 0 then LED else LED_TMAVY)
	end
	for _, s in { -1, 1 } do
		ozdoba(model, "SnowCap", misto, s * STRED, 2.4, 0, 2.1, 0.6, 17, SNIH)
		for i, z in { -5.6, -1.4, 3, 6.8 } do
			ozdoba(model, "Merlon", misto, s * STRED, 3, z, 1.6, 1.3, 2, if i % 2 == 0 then b.zed else b.zedSvetla)
			ozdoba(model, "SnowCap", misto, s * STRED, 4.3, z, 1.9, 0.35, 2.3, SNIH)
		end
	end
	-- Brana: ledove veze a hrotity stit s rampouchy
	for _, s in { -1, 1 } do
		dil(model, "GatePost", misto, s * 3.8, 0, -STRED, 1.8, 6.4, 1.9, b.zedSvetla)
		local spice = ozdoba(model, "GateDecor", misto, s * 3.8, 6.4, -STRED, 1.3, 2.4, 1.3, LED)
		spice.CFrame *= CFrame.Angles(0, math.pi / 4, 0)
		local stit = ozdoba(model, "GateDecor", misto, s * 1.7, 6.9, -STRED, 4, 0.8, 1.5, SNIH)
		stit.CFrame *= CFrame.Angles(0, 0, -s * 0.42)
	end
	dil(model, "Lintel", misto, 0, 5.4, -STRED, 6, 1.1, 1.7, b.zed)
	ozdoba(model, "GateDecor", misto, 0, 6.5, -STRED - 0.2, 1.3, 1.3, 1.2, LED_TMAVY).CFrame *= CFrame.Angles(0, 0, math.pi / 4)
	for i, x in { -2.3, -1.2, 0, 1.1, 2.2 } do
		local h = 0.6 + (i % 3) * 0.35
		ozdoba(model, "GateDecor", misto, x, 5.4 - h, -STRED - 0.5, 0.35, h, 0.35, LED)
	end
	-- Vpredu hranate strazni veze s modrym ohnem, vzadu shluky vysokych krystalu
	for _, s in { -1, 1 } do
		local x = s * STRED
		dil(model, "Pillar", misto, x, 0, -STRED, 2.8, 5, 2.8, b.zed)
		dil(model, "PillarCap", misto, x, 5, -STRED, 3.4, 0.6, 3.4, SNIH)
		ohen(model, misto, x, 5.6, -STRED, b)
		dil(model, "Pillar", misto, x, 0, STRED, 2.6, 4.2, 2.6, b.zed)
		krystal("Crystal", x, 2.6, STRED, 2.2, 8.6, 0, -s * 0.08, LED)
		krystal("Crystal", x + s * 1.5, 0.4, STRED + 0.6, 1.5, 7, 0.1, -s * 0.28, LED_TMAVY)
		krystal("Crystal", x - s * 1.6, 1.2, STRED + 0.9, 1.4, 6, 0.16, s * 0.2, LED)
		krystal("Crystal", x + s * 0.4, 0.6, STRED - 1.7, 1.1, 5, -0.22, 0, rgb(206, 244, 255))
		-- Zaveje a krystaly vedle dvora
		ozdoba(model, "Snowdrift", misto, s * 12.4, 0, -3 * s, 2.2, 1.1, 5, SNIH)
		ozdoba(model, "Snowdrift", misto, s * 13, 0, -3 * s + 0.6, 2.2, 0.6, 7, SNIH)
		krystal("Crystal", s * 13.4, -0.3, 3.4 * s, 1.3, 3.6, 0.12, -s * 0.24, LED)
		krystal("Crystal", s * 12.7, -0.3, 4.7 * s, 0.9, 2.2, -0.2, s * 0.2, LED_TMAVY)
		ozdoba(model, "Snowdrift", misto, s * 7.4, 0.3, -7.6, 2, 0.35, 1.8, SNIH)
	end
	ozdoba(model, "Snowdrift", misto, -4, 0, STRED + 1.7, 7, 1.2, 1.8, SNIH)
end

-- Postavi zriceninu ostrova 2 nebo 3 do obsahu ostrova hrace. Jmeno a pivot modelu jsou stejne jako u areny.
function Zriceniny.postavit(rodic: Instance, domov: CFrame, ostrov: number): Model
	local misto = Zriceniny.misto(domov, ostrov)
	local b = BARVY[ostrov]
	local model = Instance.new("Model")
	model.Name = Arena.MODELY[ostrov]
	dvur(model, misto, b)
	if ostrov == 2 then
		blossom(model, misto, b)
	else
		frost(model, misto, b)
	end
	-- Neviditelny dil pred branou: klient majitele k nemu prida vyzvu Battle (Controllers/ArenaVyzva)
	local dvere = Instance.new("Part")
	dvere.Name = "DungeonDoor"
	dvere.Size = Vector3.new(4, 4, 1)
	dvere.CFrame = misto * CFrame.new(0, 2.5, -Arena.STRANA / 2 - 0.5)
	dvere.Transparency = 1
	dvere.Anchored = true
	dvere.CanCollide = false
	dvere.CanTouch = false
	dvere.CanQuery = false
	dvere.Parent = model
	model.WorldPivot = misto
	model.Parent = rodic
	return model
end

return Zriceniny
