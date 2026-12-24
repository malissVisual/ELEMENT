--!strict
-- Magmaw, lavovy krab: 1 krabik s malou sopkou, 2 mlady s klepety na pazich, 3 dospely v kamennem panciri na vysokych
-- nohach, 4 sopecny titan s obrimi klepety daleko od tela a soptici horou. Pod cedicem je svitive jadro, spary zhnou.
local P = require(script.Parent.PetiStavba)

local PetiMagmaw = {}

local SVETLA, ORANZ, POMERANC = 0xFFB764, 0xFF9037, 0xF47521
local CERVENA, RUDA, TMAVA, VINNA = 0xF24920, 0xD03B20, 0x8A3426, 0x5E2226
local ZLUTA, SLONOVA = 0xFFB733, 0xFFDD70
local POPEL, CEDIC, UHEL = 0x67526A, 0x463345, 0x2E2233
local LAVA, ZAR = 0xFF5E13, 0xFFC22E
local USTA, ZUB = 0x2B1524, 0xFFF6E0

-- Prstenec desek kolem sopky: elipsa rx, rz se stredem v z. Deska je sklonena vrskem dovnitr o `sklon` (zaporny ven),
-- barvy se stridaji soumerne podle osy zvirete, `schod` zveda kazdou druhou.
type Prstenec = {
	pocet: number, posun: number?, y: number, z: number, rx: number, rz: number, sirka: number, vyska: number, tloustka: number,
	sklon: number, barvy: { number }, schod: number?,
}
local function prstenec(d: P.Dily, jmeno: string, r: Prstenec)
	local posun = r.posun or 0
	for i = 1, r.pocet do
		local uhel = (i - 1 + posun) * 360 / r.pocet
		local k = if posun == 0 then math.min(i - 1, r.pocet + 1 - i) else math.min(i, r.pocet + 1 - i)
		local s, c = math.sin(math.rad(uhel)), math.cos(math.rad(uhel))
		P.kvadr(d, jmeno, r.barvy[k % #r.barvy + 1], r.rx * s, r.y + (k % 2) * (r.schod or 0), r.z + r.rz * c, r.sirka, r.vyska, r.tloustka,
			{ math.atan2(s / r.rx, c / r.rz) * 180 / math.pi, -r.sklon, 0 })
	end
end

-- Lavovy potok po svahu sopky: kousky { polomer, spodek, vyska, sklon, sirka, barva } leza presne na deskach patra
local function potok(d: P.Dily, uhel: number, z: number, kousky: { { number } })
	local s, c = math.sin(math.rad(uhel)), math.cos(math.rad(uhel))
	for _, k in kousky do
		P.kvadr(d, "Glow", k[6], k[1] * s, k[2], z + k[1] * c, k[5], k[3], 1.8, { uhel, -k[4], 0 }, true)
	end
end

-- Hranol mezi dvema body { x, y, z }; na koncich presahuje o `presah`, at v kloubu neni skvira
local function spoj(d: P.Dily, jmeno: string, barva: number, a: { number }, b: { number }, sirka: number, tloustka: number, presah: number)
	local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local delka = math.sqrt(dx * dx + dy * dy + dz * dz)
	table.insert(d, {
		jmeno = jmeno, rgb = barva, x = (a[1] + b[1]) / 2, y = (a[2] + b[2]) / 2, z = (a[3] + b[3]) / 2,
		sx = sirka, sy = delka + 2 * presah, sz = tloustka,
		ry = 0, rx = math.atan2(dz, dy) * 180 / math.pi, rz = math.atan2(-dx, math.sqrt(dy * dy + dz * dz)) * 180 / math.pi,
	})
end

-- Klepeto roste od zapesti x, y, z ve smeru sve osy Y; +X je vnejsi strana, k = velikost. Prsty se ohybaji
-- v rovine klepeta: vnejsi (pevny) je mohutny, vnitrni kratsi, spicky zlute.
local function klepeto(d: P.Dily, x: number, y: number, z: number, uhly: P.Uhly, k: number, podrobne: boolean, sviti: boolean)
	local function kus(barva: number, lx: number, ly: number, lz: number, sx: number, sy: number, sz: number, ohyb: number, zhne: boolean?)
		local ox, oy, oz = P.smer(uhly, lx * k, ly * k, lz * k)
		table.insert(d, { jmeno = "Wing", rgb = barva, x = x + ox, y = y + oy, z = z + oz, sx = sx * k, sy = sy * k, sz = sz * k,
			ry = uhly[1], rx = uhly[2], rz = uhly[3] + ohyb, sviti = zhne })
	end
	local function prst(lx: number, ly: number, sirka: number, tl: number, clanky: { { any } })
		for i, c in clanky do
			local ohyb, delka = c[1] :: number, c[2] :: number
			local a = math.rad(ohyb)
			local sx, sy = -math.sin(a), math.cos(a)
			kus(c[3], lx + sx * delka / 2, ly + sy * delka / 2, 0, sirka * (1 - 0.19 * (i - 1)), delka + 0.9, tl * (1 - 0.16 * (i - 1)), ohyb, c[4])
			lx += sx * delka
			ly += sy * delka
		end
	end
	kus(VINNA, 0, 0.6, 0, 4.4, 2.6, 4.4, 0)
	kus(RUDA, 0, 3, 0, 7.6, 3.4, 6.2, 0)
	kus(CERVENA, 0.5, 6.2, 0, 9.6, 5.4, 7.4, 0)
	kus(POMERANC, 1.8, 6.8, 0, 5.6, 3.6, 8.2, 0)
	local spicka = if sviti then ZAR else ZLUTA
	prst(2.8, 8.4, 4.8, 6.2, { { -16, 4, CERVENA }, { 6, 4, ORANZ }, { 34, 3.8, spicka, sviti } })
	prst(-2.8, 8.2, 3.8, 5.4, { { 26, 3, RUDA }, { -4, 3, ORANZ }, { -30, 2.4, spicka, sviti } })
	if podrobne then
		-- Cedicove chranice a zoubky
		kus(CEDIC, 5, 4.4, 0, 1.8, 5, 6.6, 10)
		kus(UHEL, 5.6, 8, 0, 1.8, 4.2, 5.4, -10)
		kus(CEDIC, 0.4, 4, -3.9, 5.4, 3.2, 1.2, 0)
		kus(SLONOVA, 1.4, 9.8, 0, 1.4, 1.6, 2.4, 20)
		kus(SLONOVA, -0.9, 9.4, 0, 1.3, 1.5, 2.2, -20)
	end
	if sviti then
		-- Lavove pukliny a trny na vnejsi hrane
		kus(LAVA, -0.6, 7, -3.8, 0.9, 4, 0.8, 30, true)
		kus(ZAR, -2.4, 5.4, -3.6, 0.8, 2.6, 0.8, -24, true)
		kus(LAVA, 5.6, 6.4, 0, 1.2, 0.9, 7, 0, true)
		kus(UHEL, 7, 11, 0, 3, 1.8, 2.6, 24)
		kus(CEDIC, 6.6, 6.4, -1, 3.4, 1.8, 2.4, 14)
		kus(SLONOVA, 1.6, 12.6, 0, 1.4, 1.5, 2, 10)
	end
end

-- Krabi noha do oblouku: kycel a koleno { x, y }, kotnik { x, y }, od nej kolmo cerny hrot. natoc = kam cela noha smeruje
type Noha = { kycel: { number }, koleno: { number }, kotnik: { number }, z: number, w: number, natoc: number, pancir: boolean }
local function noha(d: P.Dily, n: Noha)
	local od = #d + 1
	local w, z = n.w, n.z
	local k, h = n.koleno, n.kotnik
	spoj(d, "Paw", TMAVA, { n.kycel[1], n.kycel[2], z }, { k[1], k[2], z }, w, w * 1.05, w * 0.1)
	P.kvadr(d, "Paw", RUDA, k[1], k[2] - w * 0.66, z, w * 1.25, w * 1.3, w * 1.25, { 0, 0, -20 })
	spoj(d, "Paw", TMAVA, { k[1], k[2], z }, { h[1], h[2], z }, w * 0.86, w * 0.9, w * 0.1)
	P.kvadr(d, "Paw", UHEL, h[1] + w * 0.05, 0, z, w * 0.66, h[2] + w * 0.3, w * 0.7)
	if n.pancir then
		P.kvadr(d, "Paw", CEDIC, k[1] + w * 0.15, k[2] + w * 0.4, z, w * 1.1, w * 0.6, w * 1.5, { 0, 0, -16 })
		spoj(d, "Paw", CEDIC, { k[1] + w * 0.75, k[2] - w * 0.6, z }, { h[1] + w * 0.4, h[2] + w * 0.8, z }, w * 0.4, w * 0.76, 0)
		P.kvadr(d, "Paw", RUDA, h[1], h[2] - w * 0.1, z, w * 0.94, w * 0.6, w * 0.96)
	end
	if w > 5 then
		-- Obrovi zhnou klouby
		P.kvadr(d, "Paw", LAVA, h[1] - w * 0.16, h[2] + w * 0.62, z, w * 1.03, w * 0.17, w * 1.12, { 0, 0, 12 }, true)
	end
	P.pootocit(d, od, n.kycel[1], z, n.natoc)
end

local function krabik(): P.Dily
	local d: P.Dily = {}
	for i, z in { -1.8, 3, 5.8 } do
		P.kvadr(d, "Paw", TMAVA, 5.4, 0, z, 2.2, 3.4, 2.2)
		if i ~= 2 then
			P.kvadr(d, "Paw", RUDA, 5.3, 2.2, z, 2.6, 1.3, 2.6)
		end
	end
	-- Klepitka
	P.kvadr(d, "Wing", RUDA, 7, 3.6, -4.4, 3.4, 2.2, 3)
	P.kvadr(d, "Wing", CERVENA, 9, 3.6, -6.4, 3.8, 3.8, 3.6)
	P.kvadr(d, "Wing", ZLUTA, 10.2, 7, -6.6, 1.5, 2, 2.4)
	P.kvadr(d, "Wing", ORANZ, 8, 7, -6.6, 1.4, 1.5, 2.2)
	-- Tvare pres roh
	P.kvadr(d, "Cheek", SVETLA, 5, 4.2, -3.2, 2.8, 2.6, 5.4)
	P.kvadr(d, "Cheek", CERVENA, 5.7, 8.6, -0.6, 1, 1.8, 3)
	P.zrcadlit(d)
	P.kvadr(d, "Body", RUDA, 0, 2.4, 2, 9.6, 5.6, 9.6)
	P.kvadr(d, "Belly", TMAVA, 0, 2, 1.6, 7.4, 1.4, 9)
	P.kvadr(d, "Shell", CERVENA, 0, 6.6, 3.4, 10.4, 2.4, 7.6)
	-- Sopka s lavovym prouzkem
	P.vrstvy(d, "Shell", 0, 1, { { CEDIC, 8.8, 2.4, 3.8, 9, 7.4 }, { LAVA, 11.1, 0.8, 3.8, 7.6, 6.2 }, { UHEL, 11.8, 2.2, 3.8, 6.4, 5.4 } })
	P.kvadr(d, "Shell", LAVA, 1.4, 11.8, 1, 1.4, 1.6, 0.8)
	P.kvadr(d, "Shell", LAVA, -1, 12, 6.6, 1.4, 1.4, 0.7)
	P.kvadr(d, "Flame", ORANZ, 0, 13.8, 3.8, 3.8, 1.5, 3.4)
	P.kvadr(d, "Flame", ZLUTA, 0.4, 15.2, 3.8, 2.2, 2, 2.2, { 12, 0, 0 })
	P.kvadr(d, "Flame", SLONOVA, -0.3, 17.1, 4, 1.3, 1.4, 1.3, { 30, 0, 0 })

	P.kvadr(d, "Head", ORANZ, 0, 3.2, -2.8, 11.2, 8, 7.4)
	P.kvadr(d, "Cheek", ORANZ, 0, 3.6, -2.8, 10, 7.2, 8.5)
	P.kvadr(d, "Mask", SVETLA, 0, 3.4, -6.9, 7.8, 2.4, 0.9)
	P.kvadr(d, "Mask", CERVENA, 0, 9.6, -6.8, 3, 1, 0.8)
	P.oci(d, 3.4, 5.1, -7, 2.8, 3.8, 1.4)
	P.kvadr(d, "Smile", USTA, 0, 4.8, -7.2, 1.9, 0.7, 0.9)
	P.kvadr(d, "Fang", ZUB, 0.9, 4.2, -7.3, 0.7, 0.8, 0.7)
	-- Na temeni sedi pri lihnuti skorapka
	P.kvadr(d, "Crown", SVETLA, 0, 10.8, -2.8, 9.4, 1.3, 6)
	P.kvadr(d, "Tuft", CERVENA, 2, 11.8, -3.6, 2.6, 0.8, 2.2)
	P.kvadr(d, "Tuft", CERVENA, -2.4, 11.8, -2, 1.9, 0.7, 1.9)
	return P.hotovo(d, 18.6, 14.7)
end

local function mlady(): P.Dily
	local d: P.Dily = {}
	noha(d, { kycel = { 3.6, 8 }, koleno = { 8, 9.4 }, kotnik = { 10, 3.4 }, z = -1.6, w = 2, natoc = 14, pancir = false })
	noha(d, { kycel = { 3.6, 8 }, koleno = { 8.6, 9.6 }, kotnik = { 10.6, 3.4 }, z = 2.6, w = 2, natoc = -4, pancir = false })
	noha(d, { kycel = { 3.4, 8 }, koleno = { 7.8, 9.4 }, kotnik = { 9.8, 3.4 }, z = 5.6, w = 2, natoc = -28, pancir = false })
	-- Paze daleko od tvare
	spoj(d, "Wing", RUDA, { 4, 9.4, -2 }, { 10.6, 8, -5 }, 2.4, 2.4, 0.4)
	spoj(d, "Wing", TMAVA, { 10.6, 8, -5 }, { 12.8, 11, -8 }, 2.2, 2.2, 0.6)
	klepeto(d, 13, 11, -8.2, { -8, -14, -14 }, 0.64, false, false)
	P.kvadr(d, "Cheek", SVETLA, 4.6, 8.2, -8.8, 2.6, 2.8, 5)
	P.kvadr(d, "Cheek", CERVENA, 5.2, 12.4, -6.8, 1.1, 2.4, 4)
	P.kvadr(d, "Brow", TMAVA, 3.1, 13.9, -11.8, 3.2, 1, 1, { 0, 0, 8 })
	P.pero(d, "Horn", 3.6, 15.2, -8.4, { 0, 0, -14 }, 2, 2, { { 2.6, CEDIC } })
	P.zrcadlit(d)
	P.kvadr(d, "Body", RUDA, 0, 6, 2, 8.6, 6, 11)
	P.vrstvy(d, "Shell", 0, 1.6, { { CERVENA, 9.8, 2.6, 2.4, 12, 13 } })
	-- Sopka: lavove jadro a dve rady desek
	P.vrstvy(d, "Shell", 0, 2.4, { { LAVA, 12, 4.4, 2.6, 9, 9 }, { LAVA, 16.4, 3.8, 2.6, 5.8, 5.8 } })
	prstenec(d, "Shell", { pocet = 8, y = 12, z = 2.6, rx = 5.2, rz = 5.2, sirka = 4.2, vyska = 4.4, tloustka = 1.6, sklon = 24, barvy = { CEDIC, UHEL } })
	prstenec(d, "Shell", { pocet = 7, posun = 0.5, y = 16.6, z = 2.6, rx = 3.4, rz = 3.4, sirka = 3, vyska = 3.8, tloustka = 1.4, sklon = 18, barvy = { UHEL, CEDIC } })
	P.kvadr(d, "Flame", ORANZ, 0, 19.8, 2.6, 3.6, 1.6, 3.6)
	P.kvadr(d, "Flame", ZLUTA, 0.3, 21, 2.4, 2.4, 2.4, 2.4, { 14, 0, 0 })
	P.kvadr(d, "Flame", SLONOVA, 0.2, 23.4, 2.6, 1.4, 1.6, 1.4, { 34, 0, 0 })

	P.kvadr(d, "Nape", TMAVA, 0, 8, -4.6, 5, 4.4, 4)
	P.kvadr(d, "Head", ORANZ, 0, 7.6, -8.4, 10, 8, 7)
	P.kvadr(d, "Cheek", ORANZ, 0, 8, -8.4, 8.8, 7.4, 8)
	P.kvadr(d, "Mask", SVETLA, 0, 7.8, -12.2, 7.2, 2.4, 0.9)
	P.kvadr(d, "Mask", CERVENA, 0, 13.2, -12.2, 2.4, 1.8, 0.8)
	P.oci(d, 3.1, 9.5, -12.2, 2.3, 3.5, 1.1)
	P.kvadr(d, "Smile", USTA, 0, 9, -12.5, 2.2, 0.8, 0.9)
	P.kvadr(d, "Fang", ZUB, 0.9, 8.3, -12.6, 0.8, 0.9, 0.7)
	P.kvadr(d, "Fang", ZUB, -0.9, 8.3, -12.6, 0.8, 0.9, 0.7)
	P.kvadr(d, "Crown", CERVENA, 0, 15.2, -8.4, 8.2, 1.3, 5.8)
	P.kvadr(d, "Crest", CEDIC, 0, 16, -8.2, 2.8, 1.4, 3)
	return P.hotovo(d, 25, 15.6)
end

-- Hlava dospeleho kraba: cedicova prilba s rohy, prisne oboci, kusadla. y, z = stred spodku hlavy
local function hlavaKraba(d: P.Dily, y: number, z: number, sviti: boolean)
	local tvar = z - 4.6
	local spicka = if sviti then ZAR else ZLUTA
	local od = #d + 1
	P.kvadr(d, "Cheek", CERVENA, 5.6, y - 0.4, z - 1, 3, 4.4, 6.4)
	P.kvadr(d, "Cheek", RUDA, 6.2, y + 2.6, z + 1, 2, 4.4, 5)
	P.kvadr(d, "Cheek", SVETLA, 4.9, y - 0.8, z - 3.4, 2.8, 2.6, 3)
	P.kvadr(d, "Brow", UHEL, 3.6, y + 6.3, tvar - 0.1, 5.6, 1.5, 1.6, { -8, 0, 20 })
	P.kvadr(d, "Brow", CEDIC, 4, y + 7.7, tvar + 1.8, 6, 1.8, 3.6, { -8, 0, 18 })
	-- Rohy z prilby ven a nahoru
	P.pero(d, "Horn", 5.2, y + 8, z - 0.6, { 0, 10, -44 }, 2.8, 2.8, { { 3.4, UHEL }, { 2, CEDIC } }, 0.14)
	P.pero(d, "Horn", 8.6, y + 11, z - 0.2, { 0, 6, -8 }, 2.2, 2.2, { { 3, CEDIC }, { 2.6, spicka, sviti } }, 0.24)
	if sviti then
		-- Druhy par rohu dozadu, jen obr
		P.pero(d, "Horn", 6.2, y + 7, z + 2.4, { 40, 62, 0 }, 2.6, 2.6, { { 4, UHEL }, { 3, CEDIC }, { 2.4, ZAR, true } }, 0.2)
	end
	-- Kusadla
	P.kvadr(d, "Fang", ZLUTA, 2.6, y - 1.6, tvar - 1, 1.6, 3.4, 1.8, { 0, -12, 14 })
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", ORANZ, 0, y, z, 11.4, 8.6, 9)
	P.kvadr(d, "Mask", SVETLA, 0, y - 0.4, tvar + 0.3, 7, 3, 1.4)
	P.kvadr(d, "Mask", CERVENA, 0, y + 5.6, tvar + 0.1, 2.2, 3, 1.4, { 0, 6, 0 })
	P.oci(d, 3.3, y + 2.8, tvar - 0.1, 2.7, 3.5, 1.1)
	P.kvadr(d, "Smile", USTA, 0, y + 0.9, tvar - 0.3, 4, 1.1, 1.2)
	P.kvadr(d, "Fang", ZUB, 1.2, y + 0.3, tvar - 0.5, 0.9, 1.2, 0.9)
	P.kvadr(d, "Fang", ZUB, -1.2, y + 0.3, tvar - 0.5, 0.9, 1.2, 0.9)
	P.kvadr(d, "Crown", CEDIC, 0, y + 7.6, z, 7, 2.4, 7.6, { 0, 10, 0 })
	P.kvadr(d, "Crest", UHEL, 0, y + 9.6, z + 1, 4, 1.8, 5, { 0, -8, 0 })
end

local function dospely(): P.Dily
	local d: P.Dily = {}
	noha(d, { kycel = { 6, 14.6 }, koleno = { 14, 18.4 }, kotnik = { 18.4, 6 }, z = -1.6, w = 3.1, natoc = 24, pancir = true })
	noha(d, { kycel = { 6, 14.6 }, koleno = { 14.6, 18.8 }, kotnik = { 19.4, 6 }, z = 5, w = 3.1, natoc = -3, pancir = true })
	noha(d, { kycel = { 5.6, 14.6 }, koleno = { 13.6, 18.4 }, kotnik = { 18, 6 }, z = 9.6, w = 3.1, natoc = -32, pancir = true })
	-- Dlouhe paze: rameno do strany, loket v cedici, predlokti vpred a nahoru
	spoj(d, "Wing", TMAVA, { 6.6, 16.6, -4 }, { 16, 14.6, -9 }, 4, 4, 0.5)
	P.kvadr(d, "Wing", CEDIC, 16, 12.4, -9, 4.8, 4.6, 4.8, { -24, 0, -16 })
	spoj(d, "Wing", RUDA, { 16, 14.6, -9 }, { 18.6, 20, -13 }, 3.8, 3.8, 0.5)
	klepeto(d, 18.8, 20, -13.2, { -12, -14, -13 }, 1.02, true, false)
	P.zrcadlit(d)

	P.kvadr(d, "Body", RUDA, 0, 11.6, 4, 14, 8.4, 20)
	P.kvadr(d, "Belly", TMAVA, 0, 10.8, 4, 10.6, 1.8, 18)
	P.rada(d, "Chest", ORANZ, { pocet = 3, y = 11.8, z = -6.4, sirka = 3.2, vyska = 3.4, tloustka = 1.4, zvednuti = 0.6, dozadu = 0.3, sklon = 8 })
	local hora = #d + 1
	-- Zhnouci jadro pod pancirem
	P.vrstvy(d, "Glow", 0, 5, { { LAVA, 14, 4.6, 4, 21, 21 } })
	P.vrstvy(d, "Glow", 0, 3.6, { { LAVA, 18.4, 6, 4, 14.4, 14.4 } })
	prstenec(d, "Shell", { pocet = 12, y = 11.6, z = 3.6, rx = 12, rz = 12.4, sirka = 7, vyska = 5.4, tloustka = 2.4, sklon = 18, barvy = { CERVENA, RUDA }, schod = 0.5 })
	prstenec(d, "Shell", { pocet = 11, posun = 0.5, y = 14.8, z = 4, rx = 10.8, rz = 11, sirka = 6.2, vyska = 5.8, tloustka = 2.2, sklon = 34, barvy = { CEDIC, POPEL }, schod = 0.5 })
	-- Sopka
	prstenec(d, "Spine", { pocet = 9, y = 19, z = 4, rx = 7.8, rz = 7.8, sirka = 5.6, vyska = 7, tloustka = 2, sklon = 24, barvy = { UHEL, CEDIC }, schod = 0.5 })
	prstenec(d, "Spine", { pocet = 8, posun = 0.5, y = 24.4, z = 4, rx = 6.4, rz = 6.4, sirka = 5, vyska = 3.6, tloustka = 2, sklon = -10, barvy = { POPEL, CEDIC }, schod = 0.8 })
	P.kvadr(d, "Glow", ZAR, 0, 24.8, 4, 9.4, 1.8, 9.4, nil, true)
	-- Struzky lavy
	for i, uhel in { 166, 57, 249 } do
		potok(d, uhel, 4, { { 9.35, 18.15 + i * 0.7, 7.4 - i * 0.7, 24, 2.2, LAVA }, { 7.45, 23.4, 4.4, -10, 2.6, ZAR } })
	end
	-- Ohen v krateru
	P.pero(d, "Flame", 0, 26, 4, { 10, 0, 0 }, 5, 5, { { 3.6, LAVA }, { 3.2, ZLUTA }, { 2.6, SLONOVA } }, 0.24)
	P.pero(d, "Flame", 2.4, 26, 3, { 30, 0, -20 }, 3, 3, { { 3.2, CERVENA }, { 2.4, ORANZ } }, 0.24)
	P.pero(d, "Flame", -2.4, 26, 5, { -20, 0, 22 }, 3, 3, { { 3.4, LAVA }, { 2.2, ZLUTA } }, 0.24)
	P.zvetsit(d, hora, 0, 45, 4, 0.86)
	-- Hlava na kratkem krku pred krunyrem
	P.kvadr(d, "Nape", TMAVA, 0, 13, -7.6, 7, 6, 7)
	P.kvadr(d, "Nape", CEDIC, 0, 17.6, -7.4, 5.6, 2, 6, { 0, 8, 0 })
	local hlava = #d + 1
	hlavaKraba(d, 14, -15.4, false)
	P.zvetsit(d, hlava, 0, 14, -15.4, 0.96)
	return P.hotovo(d, 41, 19)
end

local function titan(): P.Dily
	local d: P.Dily = {}
	noha(d, { kycel = { 12, 28 }, koleno = { 27, 36 }, kotnik = { 34.4, 12 }, z = -4, w = 6.2, natoc = 24, pancir = true })
	noha(d, { kycel = { 12, 28 }, koleno = { 28, 37 }, kotnik = { 36, 12 }, z = 8, w = 6.2, natoc = -3, pancir = true })
	noha(d, { kycel = { 11, 28 }, koleno = { 26, 36 }, kotnik = { 33.4, 12 }, z = 15, w = 6.2, natoc = -34, pancir = true })
	spoj(d, "Wing", TMAVA, { 13, 33, -7 }, { 29, 28.6, -17 }, 8, 8, 1)
	P.kvadr(d, "Wing", CEDIC, 29, 24.2, -17, 9.6, 9, 9.6, { -24, 0, -16 })
	spoj(d, "Wing", RUDA, { 29, 28.6, -17 }, { 29.2, 35, -25 }, 7.4, 7.4, 1)
	klepeto(d, 29.4, 35, -25.4, { -8, -24, -4 }, 1.84, true, true)
	-- Cedicove hroty kolem krunyre: do stran a dozadu, spicky zhnou
	for _, h in { { 80, 0, 48, 20, 6 }, { 110, -1, 58, 27, 7 }, { 142, 1, 54, 30, 7.6 }, { 168, 5, 42, 24, 6 } } do
		local s, c = math.sin(math.rad(h[1])), math.cos(math.rad(h[1]))
		P.pero(d, "Shell", 14 * s, 40 + h[2], 4 - 14 * c, { 180 - h[1], h[3], 0 }, h[5], h[5], { { h[4] * 0.45, CEDIC }, { h[4] * 0.33, UHEL }, { h[4] * 0.22, ZAR, true } }, 0.26)
	end
	P.zrcadlit(d)

	P.kvadr(d, "Body", RUDA, 0, 23, 5, 26, 14, 34)
	P.kvadr(d, "Belly", TMAVA, 0, 21.8, 5, 20, 3, 31)
	P.rada(d, "Chest", ORANZ, { pocet = 5, y = 23.4, z = -12.6, sirka = 4.2, vyska = 6, tloustka = 2.6, zvednuti = 1, dozadu = 0.4, sklon = 8 })
	P.rada(d, "Belly", TMAVA, { pocet = 4, y = 23.6, z = 22.4, sirka = 5.4, vyska = 5, tloustka = 2.4, zvednuti = 0.8, dozadu = 0.3, sklon = 8 })
	P.rada(d, "Belly", CERVENA, { pocet = 3, y = 27.4, z = 22.8, sirka = 5.8, vyska = 5, tloustka = 2.4, zvednuti = 0.8, dozadu = 0.3, sklon = 8 })
	local hora = #d + 1
	P.vrstvy(d, "Glow", 0, 10, { { LAVA, 27, 9, 8, 40, 40 } })
	P.vrstvy(d, "Glow", 0, 7, { { LAVA, 34, 10, 8, 28, 28 } })
	P.vrstvy(d, "Glow", 0, 5, { { LAVA, 43, 10, 8, 21, 21 } })
	P.vrstvy(d, "Glow", 0, 4, { { LAVA, 52, 8, 8, 16, 16 } })
	prstenec(d, "Shell", { pocet = 14, y = 21.6, z = 7, rx = 23, rz = 24, sirka = 11.4, vyska = 10.4, tloustka = 4.4, sklon = 18, barvy = { CERVENA, RUDA }, schod = 1 })
	prstenec(d, "Shell", { pocet = 12, posun = 0.5, y = 28, z = 8, rx = 20, rz = 20.6, sirka = 10.6, vyska = 10.6, tloustka = 4, sklon = 34, barvy = { CEDIC, POPEL }, schod = 1 })
	prstenec(d, "Spine", { pocet = 10, y = 34.6, z = 8, rx = 16.4, rz = 16.4, sirka = 10, vyska = 12, tloustka = 3.6, sklon = 24, barvy = { UHEL, CEDIC }, schod = 1 })
	prstenec(d, "Spine", { pocet = 9, posun = 0.5, y = 44, z = 8, rx = 12.4, rz = 12.4, sirka = 8.4, vyska = 11.6, tloustka = 3.2, sklon = 18, barvy = { CEDIC, UHEL }, schod = 1 })
	prstenec(d, "Spine", { pocet = 8, y = 53.6, z = 8, rx = 9.8, rz = 9.8, sirka = 7.6, vyska = 9, tloustka = 3, sklon = 8, barvy = { UHEL, CEDIC }, schod = 1.8 })
	P.kvadr(d, "Glow", ZAR, 0, 59.6, 8, 15, 2.4, 15, nil, true)
	-- Lava pretika a steka po svahu
	for i, uhel in { 162, 214, 98, 280, 20 } do
		local dole = (i % 2) * 4
		potok(d, uhel, 8, { { 18.6, 35.4 + dole, 11.4 - dole, 24, 3.2, LAVA }, { 14.2, 44.6, 11.4, 18, 3.8, if i % 2 == 0 then ZAR else LAVA }, { 11.6, 54, 9.4, 8, 4.4, ZAR } })
	end
	-- Vybuch a odletujici zhave kostky
	P.pero(d, "Flame", 0, 60, 8, { 12, 0, 0 }, 9, 9, { { 6, LAVA, true }, { 5, ZAR, true }, { 4, SLONOVA, true } }, 0.24)
	for _, k in { { 3, 8, -26, 40 }, { -3.4, 8, 24, -30 }, { 0.6, 10.6, -16, 130 }, { -1, 5, 20, 210 } } do
		P.pero(d, "Flame", k[1], 60, k[2], { k[4], 0, k[3] }, 5.4, 5.4, { { 5, CERVENA }, { 4, LAVA, true }, { 2.4, ZAR, true } }, 0.24, 1.8)
	end
	for i, k in { { 10, 70, 2, 2.6 }, { -11, 68, 5, 2.8 }, { 7, 75, 11, 2 }, { -6, 76, 3, 2.2 }, { 14, 62, 13, 2 }, { -14, 60, 14, 2.2 } } do
		P.kvadr(d, "Flame", if i % 2 == 0 then ZAR else LAVA, k[1], k[2], k[3], k[4], k[4], k[4], { i * 25, 20, 0 }, true)
	end
	P.zvetsit(d, hora, 0, 78, -10.75, 0.84)
	P.kvadr(d, "Nape", TMAVA, 0, 27, -16, 12, 11, 15, { 0, 8, 0 })
	P.kvadr(d, "Nape", CEDIC, 0, 36, -16, 9, 4, 12, { 0, 14, 0 })
	local hlava = #d + 1
	hlavaKraba(d, 29, -28, true)
	P.zvetsit(d, hlava, 0, 29, -28, 1.6)
	return P.hotovo(d, 78, 20)
end

local PODOBY = { krabik, mlady, dospely, titan }

function PetiMagmaw.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiMagmaw
