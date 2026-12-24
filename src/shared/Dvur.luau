--!strict
-- Vez v pravem rohu ostrova a jeji dvur (zadani autora 24. 12.: "hrad na zacatku ostrova na pravy roh, zezadu
-- k nemu nebude pristup a u nej bude ctverec ohraniceni, kde jsem v safe zone").
-- Vez stoji zady k brehu a vraty (mistni -Z veze) k ceste. Pred vraty je ctverec s kamennou zidkou a jednim
-- vchodem od cesty. Uvnitr ctverce a pod vezi hrace nic nehoni: ptaji se na to slepice (Systems/Start,
-- Controllers/Slepice) i prisery (Systems/Prisery). Za vezi zavira cestu k brehu skala.
-- Souradnice jsou mistni souradnice Farmlandu (Obrys): -Z k clunu. Hrac od mola hledi k +Z, takze vpravo ma -X.
local Config = require(script.Parent.Config)
local Studs = require(script.Parent.Studs)

local Dvur = {}
local rgb = Color3.fromRGB

-- Vnitrek dvora
Dvur.X0, Dvur.X1 = -7, -24 -- u cesty a u vrat veze
Dvur.Z0, Dvur.Z1 = -52, -32
Dvur.VCHOD = 7 -- sirka vchodu od cesty
local STRED_Z = (Dvur.Z0 + Dvur.Z1) / 2

-- Pata veze na povrchu Farmlandu, -Z miri z vrat ven
function Dvur.hrad(povrch: CFrame): CFrame
	return povrch * CFrame.new(Config.HRAD.X, 0, Config.HRAD.Z) * CFrame.Angles(0, -math.pi / 2, 0)
end

-- Je bod (mistni souradnice Farmlandu) v bezpeci? Cely ctverec dvora a pruchod vezi.
function Dvur.bezpeci(m: Vector3): boolean
	if m.Y < -3 or m.Y > 40 then
		return false
	end
	local dvur = m.X < Dvur.X0 + 0.5 and m.X > Dvur.X1 - 1 and m.Z > Dvur.Z0 - 0.5 and m.Z < Dvur.Z1 + 0.5
	return dvur or (m.X <= Dvur.X1 and m.X > Config.HRAD.X - Config.HRAD.PUL_HLOUBKY and math.abs(m.Z - Config.HRAD.Z) < Config.HRAD.PUL_SIRKY)
end

-- Kam ma hrac utikat: stred vchodu do dvora
function Dvur.vchod(): Vector3
	return Vector3.new(Dvur.X0, 0, STRED_Z)
end

local KAMEN, KAMEN_SVETLY, KAMEN_TMAVY = rgb(142, 142, 138), rgb(156, 154, 148), rgb(92, 96, 106)
local DLAZBA, DLAZBA_2 = rgb(164, 154, 132), rgb(148, 138, 118)
local SKALA, SKALA_TMAVA, MECH = rgb(100, 102, 110), rgb(76, 80, 90), rgb(88, 134, 74)
local MODRA, ZLATA, DREVO = rgb(58, 120, 214), rgb(255, 205, 70), rgb(104, 78, 58)

function Dvur.postavit(rodic: Instance, povrch: CFrame)
	local model = Instance.new("Model")
	model.Name = "SafeYard"
	local U_CESTY, U_VRAT = -Dvur.X0, -Dvur.X1 -- stavi se s kladnym x smerem od cesty, zrcadli to `dil`
	local function dil(jmeno: string, x: number, spodek: number, z: number, sx: number, sy: number, sz: number, barva: Color3, pevny: boolean?): Part
		local p = Studs.dil(model, jmeno, povrch * CFrame.new(-x, spodek + sy / 2, z), Vector3.new(sx, sy, sz), barva)
		if not pevny then
			p.CanCollide = false
			p.CanTouch = false
			p.CanQuery = false
		end
		return p
	end
	-- Dlazba ve ctvercich, od cesty az k vratum
	local n = 4
	local dx, dz = (U_VRAT - 3) / n, (Dvur.Z1 - Dvur.Z0) / n
	for i = 1, n do
		for j = 1, n do
			local p = dil("YardFloor", 3 + (i - 0.5) * dx, 0, Dvur.Z0 + (j - 0.5) * dz, dx, 0.2, dz, if (i + j) % 2 == 0 then DLAZBA else DLAZBA_2)
			p.CastShadow = false
		end
	end
	-- Zidka: spodek, svetly vrsek a zuby
	local function zed(x0: number, z0: number, x1: number, z1: number)
		local sx, sz = math.max(1.6, x1 - x0), math.max(1.6, z1 - z0)
		local x, z = (x0 + x1) / 2, (z0 + z1) / 2
		dil("YardWall", x, 0, z, sx, 2.6, sz, KAMEN, true)
		dil("YardWallTop", x, 2.6, z, sx + 0.4, 0.5, sz + 0.4, KAMEN_SVETLY, true)
		local delka = math.max(sx, sz)
		for i = 1, math.floor(delka / 2.6) do
			local t = (i - 0.5) / math.floor(delka / 2.6) - 0.5
			dil("YardMerlon", if sx > sz then x + t * sx else x, 3.1, if sx > sz then z else z + t * sz, 1.2, 0.9, 1.2, if i % 2 == 0 then KAMEN else KAMEN_TMAVY)
		end
	end
	local x0, z0, z1 = U_CESTY, Dvur.Z0, Dvur.Z1
	zed(x0, z0, U_VRAT + 2, z0)
	zed(x0, z1, U_VRAT + 2, z1)
	zed(x0, z0 + 0.8, x0, STRED_Z - Dvur.VCHOD / 2 - 0.8)
	zed(x0, STRED_Z + Dvur.VCHOD / 2 + 0.8, x0, z1 - 0.8)
	-- Vchod: dva sloupy s lucernou a modrymi prapory, pres ne stit
	for _, s in { -1, 1 } do
		local z = STRED_Z + s * (Dvur.VCHOD / 2 + 0.6)
		dil("YardPost", x0, 0, z, 2.2, 6.6, 2.2, KAMEN_TMAVY, true)
		dil("YardPostTop", x0, 6.6, z, 2.8, 0.6, 2.8, KAMEN_SVETLY, true)
		local lampa = dil("YardLamp", x0, 7.2, z, 1.1, 1.1, 1.1, rgb(226, 170, 84))
		lampa.Material = Enum.Material.Neon
		lampa.CastShadow = false
		local zare = Instance.new("PointLight")
		zare.Color = rgb(255, 214, 150)
		zare.Range = 13
		zare.Brightness = 0.4
		zare.Shadows = false
		zare.Parent = lampa
		dil("YardBanner", x0 - 1.2, 2.2, z, 0.16, 3.8, 1.5, MODRA)
		dil("YardBanner", x0 - 1.3, 3.8, z, 0.16, 0.8, 0.8, ZLATA)
	end
	dil("YardBeam", x0, 7.4, STRED_Z, 0.9, 1, Dvur.VCHOD + 1, DREVO)
	-- Stit nad vchodem: tady je bezpecno
	dil("YardShield", x0 - 0.6, 7, STRED_Z, 0.3, 2.2, 2.6, ZLATA)
	dil("YardShield", x0 - 0.6, 6.2, STRED_Z, 0.3, 0.8, 1.6, ZLATA)
	dil("YardShield", x0 - 0.75, 7.2, STRED_Z, 0.3, 1.7, 1.9, MODRA)
	dil("YardShield", x0 - 0.75, 6.6, STRED_Z, 0.3, 0.6, 1, MODRA)

	-- Skaly za vezi: od jejich kridel az k brehu, aby se zezadu nedalo prijit
	for i, b in {
		{ 28, -30.5, 6, 5, 5 }, { 33.5, -30, 6.5, 7.5, 5.5 }, { 39.5, -29.5, 7, 9.5, 6 }, { 45.5, -29.5, 6.5, 7, 6 }, { 51, -29, 6, 5, 6 }, { 56, -28.5, 5.5, 3.5, 6 },
		{ 40, -36, 5, 6, 7 }, { 40.5, -43, 4.5, 8, 7 }, { 39, -50, 5, 6, 7 },
		{ 27, -56.5, 6, 4.5, 5 }, { 26, -61, 6, 4, 6 },
	} do
		local otoceni = CFrame.Angles(0, math.rad((i * 37) % 24 - 12), 0)
		Studs.dil(model, "YardRock", povrch * CFrame.new(-b[1], b[4] / 2 - 1, b[2]) * otoceni, Vector3.new(b[3], b[4] + 2, b[5]), if i % 2 == 0 then SKALA else SKALA_TMAVA)
		local mech = Studs.dil(model, "YardMoss", povrch * CFrame.new(-b[1], b[4] + 0.1, b[2]) * otoceni, Vector3.new(b[3] * 0.7, 0.3, b[5] * 0.7), MECH)
		mech.CanCollide = false
	end
	model.Parent = rodic
end

return Dvur
