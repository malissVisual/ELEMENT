--!strict
-- Vez v pravem rohu ostrova a jeji dvur (zadani autora 24. 12.: "hrad na zacatku ostrova na pravy roh, zezadu
-- k nemu nebude pristup a u nej bude ctverec ohraniceni, kde jsem v safe zone").
-- Vez stoji zady k brehu a vraty (mistni -Z veze) k ceste. Kolem ni je hradba, jeji bocni zdi vedou
-- az ke brehu a tam je spojuje nizsi pobrezni hradba misto bileho plotu (autor 24. 12.). Ctverec pred vraty je jen vyznaceny na zemi (autor 24. 12.:
-- "safe zona tak tu jenom ohranic bez hradeb") a da se do nej vejit odkudkoli. Uvnitr ctverce a pod vezi hrace
-- nic nehoni: ptaji se na to slepice (Controllers/Slepice) i prisery (Systems/Prisery).
-- Souradnice jsou mistni souradnice Farmlandu (Obrys): -Z k clunu. Hrac od mola hledi k +Z, takze vpravo ma -X.
local Config = require(script.Parent.Config)
local Ploty = require(script.Parent.Ploty)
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

-- Je bod (mistni souradnice Farmlandu) v bezpeci? Cely ctverec dvora i s lemem a pruchod vezi.
function Dvur.bezpeci(m: Vector3): boolean
	if m.Y < -3 or m.Y > 40 then
		return false
	end
	local dvur = m.X < Dvur.X0 + 1.5 and m.X > Dvur.X1 - 1 and m.Z > Dvur.Z0 - 1 and m.Z < Dvur.Z1 + 1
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

-- Bocni zdi hradby (mistni souradnice Farmlandu): jedna jde ke clunu po x = KRIDLO_X, druha k brehu po z = KRIDLO_Z
local KRIDLO_X, KRIDLO_Z = -26, -28.3

-- Od kolika do kolika stupnu (jako Ploty.bod) stoji na care plotu pobrezni hradba. Konce jsou tam, kde caru
-- protnou bocni zdi, stoji v nich narozni vezicky.
function Dvur.breh(): (number, number)
	local od, po = 180, 270
	while Ploty.bod(od).X > KRIDLO_X do
		od += 0.25
	end
	while Ploty.bod(po).Y > KRIDLO_Z do
		po -= 0.25
	end
	return od, po
end

local KAMEN, KAMEN_SVETLY, KAMEN_TMAVY = rgb(142, 142, 138), rgb(156, 154, 148), rgb(92, 96, 106)
local DLAZBA, DLAZBA_2 = rgb(164, 154, 132), rgb(148, 138, 118)
local MECH = rgb(88, 134, 74)
local TRAVA, TRAVA_TMAVA, PISEK = rgb(88, 176, 72), rgb(70, 150, 62), rgb(245, 217, 138) -- jako Svet.BARVY
local SKALA = { rgb(112, 112, 116), rgb(128, 124, 118), rgb(98, 100, 110) }
local PLAZ_Y = Config.OSTROV.VYSKA_PLAZE - Config.OSTROV.VYSKA_TRAVY -- pisek vzhledem k trave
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

	-- Jeden kus hradby. stred = na zemi uprostred kusu, osa X vede podel zdi. hloubka = jak hluboko saha pod travu.
	local function kusHradby(stred: CFrame, podel: number, v: number, i: number, hloubka: number)
		local barva = if i % 2 == 0 then KAMEN else KAMEN:Lerp(KAMEN_TMAVY, 0.28)
		local function kus(jmeno: string, spodek: number, vyska: number, dal: number, tloustka: number, posun: number, b: Color3, pevny: boolean?)
			local p = Studs.dil(model, jmeno, povrch * stred * CFrame.new(posun, spodek + vyska / 2, 0), Vector3.new(dal, vyska, tloustka), b)
			if not pevny then
				p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			end
		end
		kus("RampartWall", -hloubka, v + hloubka, podel, 2, 0, barva, true)
		kus("RampartBase", -hloubka, hloubka + 1.1, podel, 2.5, 0, KAMEN_TMAVY, true)
		kus("RampartTop", v, 0.5, podel, 2.6, 0, KAMEN_SVETLY, true)
		kus("RampartMerlon", v + 0.5, 1.1, podel * 0.45, 1.4, -podel * 0.22, barva, true)
		if i % 3 == 1 then
			kus("RampartIvy", 0.6, v * 0.55, podel * 0.4, 2.16, podel * 0.2, MECH)
		end
	end
	-- Rovna zed z bodu do bodu. Vyska jde plynule od `v0` k `v1`.
	local function hradba(ax: number, az: number, bx: number, bz: number, v0: number, v1: number)
		local podelX = ax ~= bx
		local delka = math.abs(bx - ax) + math.abs(bz - az)
		local kusu = math.max(1, math.round(delka / 3.6))
		local podel = delka / kusu
		for i = 1, kusu do
			local t = (i - 0.5) / kusu
			local x, z = ax + (bx - ax) * t, az + (bz - az) * t
			local v = math.floor((v0 + (v1 - v0) * t) * 2 + 0.5) / 2
			kusHradby(CFrame.new(-x, 0, z) * CFrame.Angles(0, if podelX then math.pi else -math.pi / 2, 0), podel, v, i, 1.5)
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
	local ZADNI, LEVA, PRAVA = 40, KRIDLO_Z, -57.6 -- hradba za vezi a po jejich bocich, tesne za rezervou hradu
	local KRIDLO = -KRIDLO_X
	hradba(27, LEVA, ZADNI - 2.2, LEVA, 7, 8)
	hradba(ZADNI, LEVA - 2.4, ZADNI, PRAVA + 2.2, 8, 8)
	hradba(ZADNI - 2.2, PRAVA, KRIDLO + 2.2, PRAVA, 8, 7)
	naroz(ZADNI, LEVA - 1.6, 10.5)
	naroz(ZADNI, PRAVA, 10.5)
	naroz(KRIDLO, PRAVA, 9)
	-- Pobrezni hradba na care plotu: nizsi nez hradba u veze, at je pres ni videt more a da se preskocit
	local od, po = Dvur.breh()
	local V_BREH, V_ROH, V_PROSTRED = 4, 7, 6
	local a, b, prostred = Ploty.bod(od), Ploty.bod(po), Ploty.bod((od + po) / 2)
	hradba(-b.X, LEVA, ZADNI + 2.2, LEVA, 5, 7)
	hradba(KRIDLO, PRAVA - 2.2, KRIDLO, a.Y, 6.5, 5)
	naroz(KRIDLO, a.Y + 0.6, V_ROH)
	naroz(-b.X - 0.6, LEVA, V_ROH)
	naroz(-prostred.X - 0.6, prostred.Y + 0.6, V_PROSTRED)
	local delka, minuly = 0, a
	for k = 1, 64 do
		local bod = Ploty.bod(od + (po - od) * k / 64)
		delka += (bod - minuly).Magnitude
		minuly = bod
	end
	local kusu = math.round(delka / 4.2)
	minuly = a
	for i = 1, kusu do
		local bod = Ploty.bod(od + (po - od) * i / kusu)
		local stred, smer = (minuly + bod) / 2, bod - minuly
		-- Kusy se v ohybu prekryvaji, proto je kazdy druhy o chlup vyssi (jinak by vrsky blikaly)
		kusHradby(CFrame.new(stred.X, 0, stred.Y) * CFrame.Angles(0, math.atan2(-smer.Y, smer.X), 0), smer.Magnitude + 0.7, V_BREH + i % 2 * 0.06, i, 3)
		minuly = bod
	end

	-- Hrad srostly s ostrovem (autor 24. 12.): hradba vyrusta ze skaly, ta klesa do pisku a porusta travou.
	-- Jen vzhled, nahoda ma pevne seminko, takze vsechny ostrovy vypadaji stejne.
	local nahoda = Random.new(2412)
	local function kvadr(jmeno: string, misto: CFrame, spodek: number, velikost: Vector3, barva: Color3, pevny: boolean?)
		local p = Studs.dil(model, jmeno, povrch * misto * CFrame.new(0, spodek + velikost.Y / 2, 0), velikost, barva)
		if not pevny then
			p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		end
	end
	local function mezi(a_: number, b_: number): number
		return math.round(nahoda:NextNumber(a_, b_) * 2) / 2
	end
	-- Skala pod pobrezni hradbou: velky kus u zdi, mensi pred nim, nakonec oblazek v pisku
	local kroku = math.round(delka / 3.2)
	for i = 0, kroku do
		local bod = Ploty.bod(od + (po - od) * i / kroku)
		local ven = bod.Unit
		local zaklad = CFrame.lookAt(Vector3.new(bod.X, 0, bod.Y), Vector3.new(bod.X + ven.X, 0, bod.Y + ven.Y)) -- -Z miri k mori
		local vlna = 0.5 + 0.5 * math.sin(i * 1.15) -- misty skala vybiha, misty ustupuje trave
		local barva = SKALA[i % #SKALA + 1]
		local vrch = 0.4 + math.round(vlna * 4) / 2
		local hloubka = 3 + math.round(vlna * 3) / 2
		local sirka = mezi(3.5, 4.5)
		local natoceni = CFrame.Angles(0, nahoda:NextNumber(-0.16, 0.16), 0)
		kvadr("CastleRock", zaklad * CFrame.new(0, 0, -hloubka / 2 - 0.4) * natoceni, PLAZ_Y - 0.6, Vector3.new(sirka, vrch - PLAZ_Y + 0.6, hloubka), barva, true)
		if vlna < 0.55 then
			kvadr("CastleGrass", zaklad * CFrame.new(0, 0, -hloubka / 2 - 0.4) * natoceni, vrch, Vector3.new(sirka + 0.3, 0.45, hloubka + 0.3), if i % 2 == 0 then TRAVA else TRAVA_TMAVA)
		else
			kvadr("CastleGrass", zaklad * CFrame.new(mezi(-0.5, 0.5), 0, -1.2) * natoceni, vrch, Vector3.new(sirka * 0.6, 0.35, 1.6), MECH)
		end
		-- Druhy stupen a prisypany pisek
		if i % 2 == 0 then
			local dal = hloubka + mezi(0.5, 1.5)
			kvadr("CastleRock", zaklad * CFrame.new(mezi(-1, 1), 0, -dal) * CFrame.Angles(0, nahoda:NextNumber(-0.4, 0.4), 0), PLAZ_Y - 0.6, Vector3.new(mezi(2, 3), mezi(1.2, 1.9), mezi(2, 3)), SKALA[(i // 2) % #SKALA + 1], true)
		else
			kvadr("CastleSand", zaklad * CFrame.new(0, 0, -hloubka - 0.8), PLAZ_Y - 0.2, Vector3.new(mezi(3, 5), 0.6, 2.5), PISEK)
		end
		if i % 4 == 1 then
			kvadr("CastlePebble", zaklad * CFrame.new(mezi(-1.5, 1.5), 0, -hloubka - mezi(3, 4.5)) * CFrame.Angles(0, nahoda:NextNumber(0, 1.5), 0), PLAZ_Y - 0.3, Vector3.new(1.2, 0.9, 1), KAMEN)
		end
		-- Brectan splyva z hradby ven i dovnitr
		if i % 3 == 1 then
			local dolu = mezi(2, 3.5)
			kvadr("CastleIvy", zaklad * CFrame.new(0, 0, -1.12), V_BREH + 0.3 - dolu, Vector3.new(mezi(1.5, 2.5), dolu, 0.5), if i % 2 == 0 then MECH else TRAVA_TMAVA)
			kvadr("CastleIvy", zaklad * CFrame.new(1.2, 0, 1.12), V_BREH - 1.9, Vector3.new(1.5, 2, 0.5), MECH)
		end
	end
	-- Travnaty nasep s drny a kameny podel rovne zdi. strana = na kterou stranu od zdi (+1 / -1).
	local function nasep(ax: number, az: number, bx: number, bz: number, strana: number)
		local podelX = ax ~= bx
		local dlouha = math.abs(bx - ax) + math.abs(bz - az)
		local kusu_ = math.max(1, math.round(dlouha / 2.6))
		for i = 1, kusu_ do
			local t = (i - 0.5) / kusu_
			local x, z = ax + (bx - ax) * t, az + (bz - az) * t
			local siroky, vysoky = mezi(1, 2), mezi(0.5, 1.5)
			local posun = strana * (1.2 + siroky / 2 - 0.2)
			local misto = if podelX then CFrame.new(-x, 0, z + posun) else CFrame.new(-x - posun, 0, z)
			local dal = dlouha / kusu_ + 0.2
			local kamenny = i % 4 == 2
			kvadr(if kamenny then "CastleRock" else "CastleGrass", misto, -0.2, if podelX then Vector3.new(dal, vysoky + 0.2, siroky) else Vector3.new(siroky, vysoky + 0.2, dal), if kamenny then SKALA[i % #SKALA + 1] elseif i % 2 == 0 then TRAVA else TRAVA_TMAVA)
		end
	end
	nasep(27, LEVA, -b.X - 3, LEVA, 1) -- ven k arene
	nasep(ZADNI + 3, LEVA, -b.X - 3, LEVA, -1)
	nasep(KRIDLO, PRAVA - 3, KRIDLO, a.Y + 3, -1) -- ven k molu
	nasep(KRIDLO, PRAVA - 3, KRIDLO, a.Y + 3, 1)
	nasep(ZADNI, LEVA - 5, ZADNI, PRAVA + 3, 1)
	nasep(ZADNI - 3, PRAVA, KRIDLO + 3, PRAVA, -1)
	-- Osslapana dlazba v nadvorich mezi hradbami: u zdi husta, ke stredu ridne do travy
	for i = 1, 26 do
		local uKridla = i % 2 == 0
		local x = if uKridla then nahoda:NextNumber(KRIDLO + 3, ZADNI - 1) else nahoda:NextNumber(ZADNI + 3, ZADNI + 12)
		local z = if uKridla then nahoda:NextNumber(PRAVA - 9, PRAVA - 3) else nahoda:NextNumber(PRAVA + 4, LEVA - 4)
		local r = math.sqrt(x * x + z * z)
		if r < Ploty.bod(math.deg(math.atan2(-x, z))).Magnitude - 2.5 then
			kvadr("CastlePaving", CFrame.new(-x, 0, z), -0.1, Vector3.new(mezi(1.5, 3), 0.2 + i % 3 * 0.03, mezi(1.5, 3)), if i % 3 == 0 then DLAZBA_2 else DLAZBA)
		end
	end
	model.Parent = rodic
end

return Dvur
