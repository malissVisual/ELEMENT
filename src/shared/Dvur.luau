--!strict
-- Vez v pravem rohu ostrova a jeji dvur (zadani autora 24. 12.: "hrad na zacatku ostrova na pravy roh, zezadu
-- k nemu nebude pristup a u nej bude ctverec ohraniceni, kde jsem v safe zone").
-- Vez stoji zady k brehu a vraty (mistni -Z veze) k ceste. Kolem ni je od 0.43.0 hradba, ktera se do stran
-- snizuje, az z ni zbydou jednotlive kameny. Ctverec pred vraty je jen vyznaceny na zemi (autor 24. 12.:
-- "safe zona tak tu jenom ohranic bez hradeb") a da se do nej vejit odkudkoli. Uvnitr ctverce a pod vezi hrace
-- nic nehoni: ptaji se na to slepice (Controllers/Slepice) i prisery (Systems/Prisery).
-- Souradnice jsou mistni souradnice Farmlandu (Obrys): -Z k clunu. Hrac od mola hledi k +Z, takze vpravo ma -X.
local Config = require(script.Parent.Config)
local Studs = require(script.Parent.Studs)

local Dvur = {}
local rgb = Color3.fromRGB

-- Vnitrek dvora
Dvur.X0, Dvur.X1 = -7, -24 -- u cesty a u vrat veze
Dvur.Z0, Dvur.Z1 = -52, -32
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

-- Nejblizsi misto za otevrenou hranou dvora, `o` studu od ni (slepice tam cekaji a dovnitr nesmi).
-- Bod, ktery uz venku je, se nezmeni.
function Dvur.venku(m: Vector3, o: number): Vector3
	local x0, z0, z1 = Dvur.X0 + o, Dvur.Z0 - o, Dvur.Z1 + o
	if m.X >= x0 or m.X < Dvur.X1 - 2 or m.Z <= z0 or m.Z >= z1 then
		return m
	end
	local kCeste, dopredu, dozadu = x0 - m.X, m.Z - z0, z1 - m.Z
	if kCeste <= dopredu and kCeste <= dozadu then
		return Vector3.new(x0, m.Y, m.Z)
	end
	return Vector3.new(m.X, m.Y, if dopredu < dozadu then z0 else z1)
end

-- Kam ma hrac utikat: stred hrany dvora u cesty
function Dvur.vchod(): Vector3
	return Vector3.new(Dvur.X0, 0, STRED_Z)
end

local KAMEN, KAMEN_SVETLY, KAMEN_TMAVY = rgb(142, 142, 138), rgb(156, 154, 148), rgb(92, 96, 106)
local DLAZBA, DLAZBA_2 = rgb(164, 154, 132), rgb(148, 138, 118)
local MECH = rgb(88, 134, 74)
local MODRA, ZLATA = rgb(58, 120, 214), rgb(255, 205, 70)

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
	-- Bezpecna zona: jen lem z modrych a zlatych kostek na zemi, v rozich nizka lucerna, uprostred stit
	local x0, z0, z1 = U_CESTY, Dvur.Z0, Dvur.Z1
	local function lem(ax: number, az: number, bx: number, bz: number)
		local delka = math.abs(bx - ax) + math.abs(bz - az)
		local kusu = math.max(1, math.round(delka / 2.2))
		for i = 1, kusu do
			local t = (i - 0.5) / kusu
			local podel = delka / kusu
			local p = dil("YardEdge", ax + (bx - ax) * t, 0, az + (bz - az) * t, if ax ~= bx then podel else 1.1, 0.45, if az ~= bz then podel else 1.1, if i % 3 == 0 then ZLATA else MODRA)
			p.CastShadow = false
		end
	end
	lem(x0, z0, x0, z1)
	lem(x0 + 0.55, z0, U_VRAT + 1, z0)
	lem(x0 + 0.55, z1, U_VRAT + 1, z1)
	for _, z in { z0, z1 } do
		dil("YardPost", x0, 0, z, 1.5, 1.6, 1.5, KAMEN_TMAVY)
		dil("YardPostTop", x0, 1.6, z, 1.9, 0.35, 1.9, KAMEN_SVETLY)
		local lampa = dil("YardLamp", x0, 1.95, z, 0.9, 0.9, 0.9, rgb(226, 170, 84))
		lampa.Material = Enum.Material.Neon
		lampa.CastShadow = false
		local zare = Instance.new("PointLight")
		zare.Color = rgb(255, 214, 150)
		zare.Range = 11
		zare.Brightness = 0.35
		zare.Shadows = false
		zare.Parent = lampa
	end
	-- Stit na dlazbe, spickou k ceste: tady je bezpecno
	for _, s in { { 0, 0.2, 6.4, 5.6, ZLATA }, { -3.5, 0.2, 1.4, 3.4, ZLATA }, { -4.6, 0.2, 1.2, 1.4, ZLATA }, { 0.1, 0.32, 5, 4.2, MODRA }, { -2.9, 0.32, 1.2, 2.2, MODRA } } :: { { any } } do
		local p = dil("YardShield", 13.5 + s[1], 0, STRED_Z, s[3], s[2] + 0.06, s[4], s[5])
		p.CastShadow = false
	end

	-- Hradba. Vyska jde plynule od `v0` k `v1`: u veze je plna s ochozem a zuby, na konci jen zarostle kameny.
	local function hradba(ax: number, az: number, bx: number, bz: number, v0: number, v1: number)
		local podelX = ax ~= bx
		local delka = math.abs(bx - ax) + math.abs(bz - az)
		local kusu = math.max(1, math.round(delka / 3.6))
		local podel = delka / kusu
		for i = 1, kusu do
			local t = (i - 0.5) / kusu
			local x, z = ax + (bx - ax) * t, az + (bz - az) * t
			local v = math.floor((v0 + (v1 - v0) * t) * 2 + 0.5) / 2
			local barva = if i % 2 == 0 then KAMEN else KAMEN:Lerp(KAMEN_TMAVY, 0.28)
			local function kus(jmeno: string, spodek: number, vyska: number, dal: number, tloustka: number, posun: number, b: Color3, pevny: boolean?): Part
				return dil(jmeno, if podelX then x + posun else x, spodek, if podelX then z else z + posun, if podelX then dal else tloustka, vyska, if podelX then tloustka else dal, b, pevny)
			end
			kus("RampartWall", -1.5, v + 1.5, podel, 2, 0, barva, true)
			if v >= 3 then
				kus("RampartBase", -1.5, 2.6, podel, 2.5, 0, KAMEN_TMAVY, true)
				kus("RampartTop", v, 0.5, podel, 2.6, 0, KAMEN_SVETLY, true)
				kus("RampartMerlon", v + 0.5, 1.1, podel * 0.45, 1.4, -podel * 0.22, barva, true)
			else
				kus("RampartMoss", v, 0.2, podel * 0.7, 1.5, 0, MECH)
			end
			if i % 3 == 1 and v >= 2 then
				kus("RampartIvy", 0.6, v * 0.55, podel * 0.4, 2.16, podel * 0.2, MECH)
			end
		end
	end
	-- Narozni vezicka hradby s modrym praporem
	local function naroz(x: number, z: number, v: number)
		dil("RampartTower", x, -1.5, z, 5, 3, 5, KAMEN_TMAVY, true)
		dil("RampartTower", x, 1.5, z, 4.4, v - 1.5, 4.4, KAMEN, true)
		dil("RampartTowerTop", x, v, z, 5.4, 0.7, 5.4, KAMEN_SVETLY, true)
		for _, r in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
			dil("RampartMerlon", x + r[1] * 1.95, v + 0.7, z + r[2] * 1.95, 1.4, 1.2, 1.4, KAMEN, true)
		end
		dil("YardBanner", x - 2.3, v - 5, z, 0.2, 4, 1.8, MODRA)
		dil("YardBanner", x - 2.4, v - 3.4, z, 0.2, 1, 1, ZLATA)
	end
	local ZADNI, LEVA, PRAVA = 40, -28.3, -57.6 -- hradba za vezi a po jejich bocich, tesne za rezervou hradu
	hradba(27, LEVA, ZADNI - 2.2, LEVA, 7, 8)
	hradba(ZADNI, LEVA - 2.4, ZADNI, PRAVA + 2.2, 8, 8)
	hradba(ZADNI - 2.2, PRAVA, 28.2, PRAVA, 8, 7)
	naroz(ZADNI, LEVA - 1.6, 10.5)
	naroz(ZADNI, PRAVA, 10.5)
	naroz(26, PRAVA, 9)
	-- Do stran se snizuje, az zmizi v trave
	hradba(ZADNI + 2.2, LEVA, 53.5, LEVA, 7, 0.8)
	hradba(26, PRAVA - 2.2, 26, -73, 6.5, 0.6)
	for i, b in { { 55.4, LEVA - 0.4, 1.7, 0.9 }, { 57.4, LEVA + 0.3, 1.2, 0.5 }, { 25.4, -74.6, 1.6, 0.8 }, { 26.6, -76.4, 1.1, 0.45 } } do
		local p = Studs.dil(model, "RampartRubble", povrch * CFrame.new(-b[1], b[4] / 2 - 0.6, b[2]) * CFrame.Angles(0, i * 0.7, 0), Vector3.new(b[3], b[4] + 1.2, b[3]), if i % 2 == 0 then KAMEN else KAMEN_TMAVY)
		p.CanCollide = false
	end
	model.Parent = rodic
end

return Dvur
