--!strict
-- Mossback, zemni zelva: 1 zelvicka s listkem, 2 mlada s kerikem na krunyri, 3 dospela s mechovym kopcem a stromkem,
-- 4 prastary obr s lesem, skalami a svitivymi krystaly na zadech. Hlava, nohy, krunyr a les jsou v kazde fazi jine.
local P = require(script.Parent.PetiStavba)

local PetiMossback = {}

local LIMETA, SVETLA, HLAVA, TRAVA = 0xC9F08A, 0xB2E46E, 0x9CD65D, 0x74B648
local TELO, LISTI, NOHA, TMAVA, STIN = 0x498D59, 0x3B7F55, 0x307050, 0x245A43, 0x1B4536
local HNEDA, KASTAN, KURA, HLINA = 0x865334, 0x6B4029, 0x502E20, 0xA66C43
local BEZOVA, PISKOVA, OKR = 0xEFB765, 0xF9D795, 0xCF9348
local MECH, LIST, JASNY, BOROVICE = 0x55AD36, 0x6EC13D, 0xA0E748, 0x2F7D3A
local JEHLICI, JEDLE = 0x1F6B52, 0x35946A
local SKALA, KAMEN, BRIDLICE = 0x9AA5A6, 0x76838A, 0x566169
local KVET, ZAR = 0xFF85A0, 0xD8FF3C

-- Prstenec desek kolem krunyre: elipsa rx, rz se stredem v z. Deska je sklonena vrskem dovnitr o `sklon`,
-- barvy se stridaji soumerne podle osy zvirete. vlozka = mensi svetlejsi deska navrchu (letokruhy stitku).
type Prstenec = {
	pocet: number, posun: number?, y: number, z: number, rx: number, rz: number, sirka: number, vyska: number, tloustka: number,
	sklon: number, barvy: { number }, schod: number?, vlozka: number?, bez: ((uhel: number) -> boolean)?,
}
local function prstenec(d: P.Dily, jmeno: string, r: Prstenec)
	local posun = r.posun or 0
	for i = 1, r.pocet do
		local uhel = (i - 1 + posun) * 360 / r.pocet
		if r.bez and r.bez(uhel) then
			continue
		end
		local k = if posun == 0 then math.min(i - 1, r.pocet + 1 - i) else math.min(i, r.pocet + 1 - i)
		local s, c = math.sin(math.rad(uhel)), math.cos(math.rad(uhel))
		local uhly = { math.atan2(s / r.rx, c / r.rz) * 180 / math.pi, -r.sklon, 0 }
		local x, y, z = r.rx * s, r.y + (k % 2) * (r.schod or 0), r.z + r.rz * c
		P.kvadr(d, jmeno, r.barvy[k % #r.barvy + 1], x, y, z, r.sirka, r.vyska, r.tloustka, uhly)
		if r.vlozka then
			local ox, oy, oz = P.smer(uhly, 0, -r.vyska * 0.04, r.tloustka / 2)
			P.kvadr(d, jmeno, r.vlozka, x + ox, y + r.vyska * 0.21 + oy, z + oz, r.sirka * 0.56, r.vyska * 0.58, 1, uhly)
		end
	end
end

-- Listnaty strom: kmen ze dvou kusu a koruna z polstaru { x, y, z, sirka, vyska, barva }
local function strom(d: P.Dily, x: number, y: number, z: number, k: number, kmen: number, koruna: { { number } })
	P.pero(d, "Leaf", x, y, z, { 0, 0, 0 }, 3 * k, 3 * k, { { kmen * 0.55, KASTAN }, { kmen * 0.45, HNEDA } }, 0.16)
	for i, c in koruna do
		local w, h = c[4] * k, c[5] * k
		P.kvadr(d, "Leaf", c[6], x + c[1] * k, y + kmen + c[2] * k, z + c[3] * k, w, h, w * 0.92, { i * 9 - 18, 0, 0 })
	end
end

-- Jehlicnan: patra se zuzuji, kazde trochu pootocene
local function smrk(d: P.Dily, x: number, y: number, z: number, sirka: number, patro: number, barvy: { number })
	P.kvadr(d, "Leaf", KURA, x, y, z, sirka * 0.24, patro, sirka * 0.24)
	for i, barva in barvy do
		local w = sirka * (1 - (i - 1) / (#barvy + 0.35))
		P.kvadr(d, "Leaf", barva, x, y + patro * (i * 0.86 - 0.3), z, w, patro, w, { (i % 2) * 24 + x, 0, 0 })
	end
end

-- Krystal: tmavsi pata, svitiva spicka
local function krystal(d: P.Dily, jmeno: string, x: number, y: number, z: number, uhly: P.Uhly, sirka: number, delka: number)
	-- Maly krystal ma jen dva clanky
	P.pero(d, jmeno, x, y, z, uhly, sirka, sirka, if sirka < 4 and jmeno == "Glow" then { { delka * 0.55, ZAR, true }, { delka * 0.45, 0xEEFF9A, true } }
		else { { delka * 0.3, 0x86B82E }, { delka * 0.44, ZAR, true }, { delka * 0.26, 0xEEFF9A, true } }, 0.26)
end

local function zelvicka(): P.Dily
	local d: P.Dily = {}
	P.kvadr(d, "Paw", NOHA, 3.9, 0, -2.6, 3, 3.2, 3)
	P.kvadr(d, "Toe", HLAVA, 3.9, 0.2, -4.2, 2.6, 1.1, 0.8)
	P.kvadr(d, "Paw", NOHA, 4.1, 0, 6, 3, 3.2, 3)
	P.kvadr(d, "Paw", TMAVA, 4.2, 1.9, 6, 3.3, 1.1, 3.3)
	-- Tvare pres roh hlavy
	P.kvadr(d, "Cheek", SVETLA, 4.8, 3.6, -5.6, 3.3, 3, 5.4)
	P.kvadr(d, "Cheek", LIMETA, 5.6, 4.2, -2.6, 1.6, 1.6, 2)
	P.kvadr(d, "Cheek", TRAVA, 5.7, 8.6, -2.2, 1, 1.6, 2.6)
	P.kvadr(d, "Cheek", TRAVA, 5.6, 3.6, -1.4, 0.9, 2.4, 1.6)
	P.kvadr(d, "Shell", HLINA, 5.3, 6.6, 4, 1, 1.9, 3)
	P.zrcadlit(d)
	P.kvadr(d, "Body", TELO, 0, 1.7, 1.4, 8.6, 4.6, 11.6)
	P.kvadr(d, "Belly", PISKOVA, 0, 1.4, 0.6, 6.6, 1.4, 9)
	-- Krunyrek: bezovy lem, tri hnede schody, mech
	P.vrstvy(d, "Shell", 0, 1.1, { { BEZOVA, 4.2, 1.6, 4, 12, 10.8 }, { HNEDA, 5.7, 2.8, 4, 10.8, 9.6 }, { KASTAN, 8.3, 1.8, 4, 8.8, 7.6 } })
	P.kvadr(d, "Shell", MECH, 0, 9.9, 4, 6.4, 1.6, 5.6)
	P.kvadr(d, "Shell", LIST, -1.2, 11, 4.3, 3.2, 1, 3.4)
	P.kvadr(d, "Shell", HLINA, 0, 6.6, 8.7, 3.2, 1.9, 1)
	P.kvadr(d, "Tail", HLAVA, 0, 2.6, 9.6, 2.2, 1.8, 2.6)
	P.kvadr(d, "Tail", TRAVA, 0, 2.6, 11, 1.4, 1.2, 1.4)

	P.kvadr(d, "Head", HLAVA, 0, 3.2, -4.6, 11.6, 8, 8.6)
	P.kvadr(d, "Cheek", HLAVA, 0, 3.6, -4.6, 10.4, 7.2, 9.7)
	P.kvadr(d, "Mask", SVETLA, 0, 3.4, -9.3, 8.6, 2.6, 0.9)
	P.kvadr(d, "Mask", LIMETA, 0, 9.4, -9.2, 3.4, 1, 0.8)
	P.oci(d, 3.6, 4.9, -9.4, 2.8, 3.8, 1.4)
	P.kvadr(d, "Beak", BEZOVA, 0, 4.9, -10.1, 2.4, 1.3, 1.8)
	P.kvadr(d, "Beak", OKR, 0, 4.1, -9.9, 1.8, 0.9, 1.4)
	-- Na temeni sedi pri lihnuti skorapka
	P.kvadr(d, "Crown", SVETLA, 0, 10.8, -4.6, 9.8, 1.3, 7.6)
	P.kvadr(d, "Tuft", TRAVA, 1.6, 11.8, -3.4, 3, 0.8, 2.6)
	P.kvadr(d, "Tuft", TRAVA, -2, 11.8, -5.4, 2, 0.7, 2)
	-- Listek roste z krunyre
	P.pero(d, "Leaf", 0.4, 11.6, 4, { 0, 0, -4 }, 1.1, 1.1, { { 2, MECH }, { 1.8, MECH } })
	P.pero(d, "Leaf", 0.6, 14.6, 4, { 0, 0, -58 }, 2.8, 2, { { 2.6, LIST }, { 2, JASNY } }, 0.3)
	P.pero(d, "Leaf", 0.6, 15, 4, { 0, 0, 44 }, 2.8, 2, { { 2.8, JASNY }, { 2, LIMETA } }, 0.3)
	return P.hotovo(d, 18.6, 14.7)
end

local function mlada(): P.Dily
	local d: P.Dily = {}
	for _, z in { -3.4, 7.4 } do
		P.kvadr(d, "Paw", NOHA, 5, 0.6, z, 3, 8.4, 3)
		P.kvadr(d, "Paw", TMAVA, 5.2, 6, z, 3.8, 3, 4)
		P.kvadr(d, "Paw", TELO, 5, 0, z - 0.3, 3.8, 1.7, 4)
	end
	P.kvadr(d, "Toe", HLAVA, 4, 0.2, -5.8, 1.5, 1.2, 1)
	P.kvadr(d, "Toe", HLAVA, 6, 0.2, -5.8, 1.5, 1.2, 1)
	local tvare = #d + 1
	P.kvadr(d, "Cheek", SVETLA, 4.3, 7.4, -13, 2.8, 3, 5)
	P.kvadr(d, "Cheek", LIMETA, 5, 8, -10, 1.5, 1.7, 2)
	P.kvadr(d, "Cheek", TRAVA, 5, 12, -9.6, 1, 2, 3.2)
	P.kvadr(d, "Brow", TRAVA, 3.2, 13.7, -15.4, 3.2, 0.9, 1)
	for i = tvare, #d do
		d[i].y += 3
		d[i].z -= 3.4
	end
	P.zrcadlit(d)
	P.kvadr(d, "Body", TELO, 0, 5.6, 1.6, 8.6, 5.4, 14)
	P.kvadr(d, "Belly", PISKOVA, 0, 5.1, 1.4, 6.6, 1.4, 13)
	P.kvadr(d, "Chest", PISKOVA, 0, 6.4, -5.5, 5.6, 3.4, 0.9)
	P.kvadr(d, "Chest", BEZOVA, 0, 6, -5.7, 3.4, 1.4, 0.9)
	local krunyr = #d + 1
	-- Krunyr: lem, dve rady stitku, mech
	P.vrstvy(d, "Shell", 0, 2.8, { { OKR, 7, 1.6, 2.4, 13.4, 16 }, { KURA, 8.4, 6, 2.4, 10.6, 12.8 } })
	P.kvadr(d, "Shell", KASTAN, 0, 14, 2.4, 7.4, 2.4, 8.8)
	prstenec(d, "Shell", { pocet = 10, posun = 0.5, y = 7.4, z = 2.4, rx = 7.6, rz = 9, sirka = 5.8, vyska = 2.6, tloustka = 1.8, sklon = 24, barvy = { BEZOVA, PISKOVA } })
	prstenec(d, "Shell", { pocet = 8, y = 9.6, z = 2.4, rx = 6.4, rz = 7.6, sirka = 5.8, vyska = 5.6, tloustka = 1.6, sklon = 30, barvy = { HNEDA, HLINA } })
	P.kvadr(d, "Shell", MECH, 0, 15.8, 2.6, 8, 2, 9)
	P.kvadr(d, "Shell", LIST, 3, 14.2, 0.4, 4, 2.6, 4, { 12, 0, -14 })
	P.kvadr(d, "Shell", MECH, -3.8, 13.4, 4.6, 3, 3, 4.4, { 0, 0, 16 })
	-- Kerik
	P.kvadr(d, "Leaf", BOROVICE, 0, 17.4, 3, 6.6, 2.6, 6, { 14, 0, 0 })
	P.kvadr(d, "Leaf", LIST, -2.2, 18.8, 2, 4.6, 3.4, 4.4, { -10, 0, 0 })
	P.kvadr(d, "Leaf", MECH, 2, 18.8, 3.8, 4.8, 4, 4.6, { 18, 0, 0 })
	P.kvadr(d, "Leaf", JASNY, 0.4, 21.8, 2.6, 4, 2.4, 3.8, { 6, 0, 0 })
	P.kvadr(d, "Leaf", LIMETA, 0.8, 23.8, 2.4, 2, 1.2, 2, { 20, 0, 0 })
	P.kvadr(d, "Leaf", KVET, -2.8, 21, 0.1, 1.5, 1.5, 1.2, { -10, 0, 0 })
	P.kvadr(d, "Leaf", KVET, 3, 20.6, 1.6, 1.3, 1.3, 1.2, { 18, 0, 0 })
	P.zvetsit(d, krunyr, 0, 25, 2, 0.87)
	-- Hlava na krku pred krunyrem
	P.kvadr(d, "Nape", HLAVA, 0, 8.4, -8.4, 4.6, 4.6, 8, { 0, 24, 0 })
	P.kvadr(d, "Nape", TRAVA, 0, 11.4, -8, 3, 2, 6, { 0, 24, 0 })
	local hlava = #d + 1
	P.kvadr(d, "Head", HLAVA, 0, 7, -11.8, 9.8, 7.8, 8)
	P.kvadr(d, "Cheek", HLAVA, 0, 7.2, -11.8, 8.8, 7.4, 9)
	P.kvadr(d, "Mask", SVETLA, 0, 7.2, -16.1, 7.4, 2.6, 0.9)
	P.kvadr(d, "Mask", LIMETA, 0, 12.4, -16, 2.6, 1.6, 0.8)
	P.oci(d, 3, 9, -16, 2.2, 3.4, 1.1)
	P.kvadr(d, "Beak", BEZOVA, 0, 8.4, -17.3, 3, 1.7, 2.6)
	P.kvadr(d, "Beak", OKR, 0, 7.4, -16.8, 2.4, 1.1, 1.8)
	P.kvadr(d, "Crown", SVETLA, 0, 14.6, -11.8, 8, 1.2, 6.8)
	P.kvadr(d, "Crest", TRAVA, 0, 15.4, -12.4, 2.8, 1, 3)
	P.kvadr(d, "Crest", TRAVA, 0, 14.8, -8.6, 3.4, 1.6, 2.6)
	for i = hlava, #d do
		d[i].y += 3
		d[i].z -= 3.4
	end
	P.pero(d, "Tail", 0, 8, 7.6, { 0, 104, 0 }, 3, 2.6, { { 3.6, NOHA }, { 3, HLAVA }, { 2.2, TRAVA } }, 0.24)
	return P.hotovo(d, 25, 15.6)
end

-- Hlava dospele zelvy: mohutny zahnuty zobak, tmave sikme oboci, supiny na temeni. y, z = stred spodku hlavy
local function hlavaZelvy(d: P.Dily, y: number, z: number)
	local tvar = z - 5.4
	local od = #d + 1
	P.kvadr(d, "Cheek", SVETLA, 4, y - 0.6, z - 2.4, 2.8, 3.6, 5.4)
	P.kvadr(d, "Cheek", LIMETA, 4.9, y + 0.4, z + 1, 1.6, 2.6, 3.4)
	P.kvadr(d, "Cheek", TRAVA, 4.8, y + 3.4, z + 1.4, 1.4, 3, 4)
	P.kvadr(d, "Brow", STIN, 3.2, y + 5.1, tvar - 0.4, 5, 1.4, 1.8, { -8, 0, 20 })
	P.kvadr(d, "Brow", TRAVA, 3.6, y + 6.4, tvar + 1, 5.4, 1.7, 3.6, { -8, 0, 18 })
	-- Supiny za tvari
	P.pero(d, "Ear", 4.6, y + 5.8, z + 1.6, { 24, 72, 0 }, 2.4, 2, { { 3.6, TRAVA }, { 2.4, NOHA } }, 0.2)
	P.pero(d, "Ear", 4.8, y + 2.6, z + 2.4, { 28, 88, 0 }, 2.2, 2, { { 3, HLAVA }, { 2, TRAVA } }, 0.2)
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", HLAVA, 0, y, z, 9.4, 7.8, 10)
	P.kvadr(d, "Mask", SVETLA, 0, y - 0.6, tvar + 0.5, 6.8, 3, 1.4)
	P.oci(d, 3.1, y + 2.3, tvar + 0.1, 2.2, 2.7, 0.9)
	P.kvadr(d, "Crown", SVETLA, 0, y + 6.6, z - 2, 4.4, 2, 7, { 0, 12, 0 })
	P.kvadr(d, "Crest", TRAVA, 0, y + 7.6, z + 2, 5.2, 1.6, 4.4, { 0, -10, 0 })
	P.kvadr(d, "Beak", BEZOVA, 0, y + 0.9, tvar - 1.6, 4.6, 3, 4.4, { 0, -10, 0 })
	P.kvadr(d, "Beak", BEZOVA, 0, y - 0.6, tvar - 3.7, 3.4, 3.6, 1.7, { 0, -6, 0 })
	P.kvadr(d, "Beak", PISKOVA, 0, y + 3.7, tvar - 0.9, 2.8, 0.9, 3, { 0, -12, 0 })
	P.kvadr(d, "Beak", OKR, 0, y - 0.7, tvar - 1.1, 3.6, 1.4, 3.2)
end

-- Sloupova noha se tremi drapy a prekryvajicimi se supinami vpredu. vyska = kam saha do krunyre
local function sloup(d: P.Dily, x: number, z: number, w: number, vyska: number)
	P.kvadr(d, "Paw", NOHA, x, w * 0.3, z, w * 0.84, vyska - w * 0.4, w * 0.84)
	P.kvadr(d, "Paw", TMAVA, x + w * 0.05, vyska * 0.66, z, w * 1.16, vyska * 0.34, w * 1.2)
	P.kvadr(d, "Paw", NOHA, x + w * 0.02, vyska * 0.56, z, w, vyska * 0.14, w * 1.02)
	P.kvadr(d, "Paw", TELO, x, 0, z - w * 0.08, w * 1.14, w * 0.42, w * 1.22)
	P.kvadr(d, "Paw", TELO, x, vyska * 0.52, z - w * 0.5, w * 0.66, vyska * 0.2, w * 0.22, { 0, 8, 0 })
	P.kvadr(d, "Paw", TRAVA, x, vyska * 0.34, z - w * 0.44, w * 0.5, vyska * 0.17, w * 0.2, { 0, 8, 0 })
	-- Supiny: stehno zvenku ve dvou radach, vzadu a vpredu, holen zvenku
	P.kvadr(d, "Paw", TELO, x + w * 0.62, vyska * 0.76, z - w * 0.05, w * 0.18, vyska * 0.16, w * 0.86, { 0, 0, 5 })
	P.kvadr(d, "Paw", LISTI, x + w * 0.66, vyska * 0.63, z + w * 0.08, w * 0.2, vyska * 0.16, w * 0.56, { 0, 0, 8 })
	P.kvadr(d, "Paw", TELO, x + w * 0.08, vyska * 0.67, z + w * 0.6, w * 0.7, vyska * 0.2, w * 0.18, { 0, -6, 0 })
	P.kvadr(d, "Paw", TELO, x + w * 0.05, vyska * 0.72, z - w * 0.6, w * 0.8, vyska * 0.18, w * 0.18, { 0, 6, 0 })
	P.kvadr(d, "Paw", TELO, x + w * 0.42, vyska * 0.28, z, w * 0.18, vyska * 0.2, w * 0.56, { 0, 0, 6 })
	for i = -1, 1 do
		P.kvadr(d, "Toe", if z < 0 then PISKOVA else BEZOVA, x + i * w * 0.36, w * 0.045, z - w * 0.72 + math.abs(i) * w * 0.05, w * 0.27, w * 0.27, w * 0.3, { -i * 10, 0, 0 })
	end
end

local function dospela(): P.Dily
	local d: P.Dily = {}
	sloup(d, 8.6, -6.4, 5.4, 19)
	sloup(d, 8.4, 10.4, 5.4, 19)
	P.zrcadlit(d)
	P.kvadr(d, "Body", TELO, 0, 14.4, 2, 13.4, 8.6, 21)
	P.kvadr(d, "Belly", PISKOVA, 0, 13.6, 1.8, 10.4, 1.6, 19)
	P.rada(d, "Chest", BEZOVA, { pocet = 3, y = 14.4, z = -8.8, sirka = 3, vyska = 3.4, tloustka = 1.4, zvednuti = 0.6, dozadu = 0.2, sklon = 6 })
	P.rada(d, "Chest", PISKOVA, { pocet = 3, y = 17, z = -8.6, sirka = 3.3, vyska = 3.4, tloustka = 1.6, zvednuti = 0.6, dozadu = 0.2, sklon = 6 })
	local krunyr = #d + 1
	-- Jadro krunyre a tri patra sklonenych stitku
	P.vrstvy(d, "Shell", 0, 4.6, { { KURA, 12, 3, 3, 22, 26 }, { KURA, 14.8, 5.4, 3, 19, 23 } })
	P.vrstvy(d, "Shell", 0, 3, { { KURA, 20, 4, 3, 13, 16.4 } })
	prstenec(d, "Shell", { pocet = 14, posun = 0.5, y = 11.6, z = 3, rx = 13.4, rz = 15.6, sirka = 7, vyska = 4, tloustka = 2.6, sklon = 20, barvy = { BEZOVA, PISKOVA }, schod = 0.5 })
	prstenec(d, "Shell", { pocet = 12, y = 14.4, z = 3, rx = 12, rz = 14, sirka = 7.2, vyska = 7, tloustka = 2, sklon = 32, barvy = { HNEDA, KASTAN }, schod = 0.4, vlozka = HLINA })
	prstenec(d, "Shell", { pocet = 9, posun = 0.5, y = 19.8, z = 3, rx = 8.6, rz = 10.4, sirka = 7, vyska = 6.4, tloustka = 1.8, sklon = 50, barvy = { KASTAN, HNEDA }, schod = 0.4 })
	-- Mechovy kopec, ktery steka pres stitky
	P.kvadr(d, "Spine", MECH, 0, 24, 3, 14, 3, 16, { 6, 0, 0 })
	P.kvadr(d, "Spine", LIST, 0.6, 26.4, 3.4, 10.4, 2.2, 12, { -8, 0, 0 })
	P.kvadr(d, "Spine", MECH, 8, 20, -1, 6, 4, 7, { 10, 0, -44 })
	P.kvadr(d, "Spine", LIST, 10.6, 17.2, -0.4, 4, 3.4, 4.6, { 6, 0, -58 })
	P.kvadr(d, "Spine", LIST, -8, 20.2, 6, 6, 4, 8, { 0, 0, 44 })
	P.kvadr(d, "Spine", MECH, -10.6, 17, 7, 4, 3.6, 5, { 0, 0, 58 })
	P.kvadr(d, "Spine", JASNY, -5, 22, -4.6, 6, 4, 6, { 34, -34, 0 })
	P.kvadr(d, "Spine", MECH, 2, 19.6, 12.4, 7, 4, 6, { 8, 46, 0 })
	P.kvadr(d, "Spine", KAMEN, 5, 25, 6.6, 3.4, 3, 3.4, { 20, 0, 0 })
	P.kvadr(d, "Spine", SKALA, 5.4, 27.2, 6.4, 2.2, 1.6, 2.2, { 34, 0, 0 })
	-- Stromek
	strom(d, -0.4, 27.6, 3.4, 1, 7, {
		{ 0, 0, 0, 14, 3.4, BOROVICE }, { 3.4, 2.4, -1.6, 8.6, 4, MECH }, { -3.6, 2, 1, 8.8, 4.4, LIST }, { 0.6, 5.6, 0.4, 9, 3.6, MECH }, { -0.6, 8.4, -0.4, 6.4, 3, JASNY }, { 0.4, 11, 0, 3.4, 2, LIMETA },
	})
	for _, k in { { 6, 37.6, -1.6 }, { -5, 38, 0.4 }, { 2.2, 41, -0.6 }, { -7.4, 37.4, 4.4 }, { 4, 41, 7.4 }, { 7.4, 34.8, 6 } } do
		P.kvadr(d, "Leaf", KVET, k[1], k[2], k[3], 1.9, 1.9, 1.9, { 12, 0, 0 })
	end
	P.zvetsit(d, krunyr, 0, 48, -1, 0.8)
	-- Krk nese hlavu daleko pred krunyr
	P.kvadr(d, "Chest", HLAVA, 0, 17.4, -11, 6.6, 6, 8, { 0, 34, 0 })
	P.kvadr(d, "Nape", HLAVA, 0, 20.2, -15.4, 5.6, 5.6, 8, { 0, 34, 0 })
	P.kvadr(d, "Nape", TRAVA, 0, 24, -13.4, 4, 2, 9, { 0, 34, 0 })
	P.kvadr(d, "Chest", SVETLA, 0, 17, -14, 4.6, 2.2, 8, { 0, 34, 0 })
	hlavaZelvy(d, 23.4, -21.6)
	P.pero(d, "Tail", 0, 19, 11, { 0, 106, 0 }, 5, 4, { { 6, NOHA }, { 5, TELO }, { 4.4, TRAVA }, { 3, HLAVA } }, 0.2)
	return P.hotovo(d, 48, 19)
end

-- Skalnaty hrot z hranatych bloku, smerem nahoru uzsi a pokazde trochu pootoceny
local function skala(d: P.Dily, x: number, y: number, z: number, w: number, natoceni: number, sklon: number)
	P.kvadr(d, "Spine", BRIDLICE, x, y, z, w, w * 1.1, w, { natoceni, sklon, 0 })
	P.kvadr(d, "Spine", KAMEN, x, y + w * 0.95, z + sklon * w * 0.012, w * 0.74, w * 0.9, w * 0.74, { natoceni + 16, sklon, 0 })
	P.kvadr(d, "Spine", SKALA, x, y + w * 1.7, z + sklon * w * 0.024, w * 0.46, w * 0.7, w * 0.46, { natoceni - 8, sklon, 0 })
	P.kvadr(d, "Spine", KAMEN, x + w * 0.5, y + w * 0.1, z - w * 0.4, w * 0.5, w * 0.8, w * 0.5, { natoceni + 30, 0, -10 })
end

local function prastara(): P.Dily
	local d: P.Dily = {}
	sloup(d, 18, -11.4, 9.6, 33)
	sloup(d, 17.6, 18.4, 9.6, 33)
	-- Kamenne chranice kolen
	P.kvadr(d, "Paw", BEZOVA, 18, 17.4, -17.2, 6.6, 6, 2.6, { 0, 10, 0 })
	P.kvadr(d, "Paw", PISKOVA, 18, 20.6, -18.4, 3.4, 4, 2.8, { 0, -30, 0 })
	P.kvadr(d, "Paw", BEZOVA, 23.4, 18, 18.4, 2.6, 6, 6, { 0, 0, -8 })
	P.zrcadlit(d)
	local krunyr = #d + 1
	-- Trny na lemu krunyre
	for _, uhel in { 42, 90, 138 } do
		local s, c = math.sin(math.rad(uhel)), math.cos(math.rad(uhel))
		P.pero(d, "Shell", 23.6 * s, 23, 8 - 25.4 * c, { 180 - uhel, 68, 0 }, 6.4, 5.4, { { 7.6, OKR }, { 6, PISKOVA } }, 0.24)
	end
	-- Trsy krystalu na bocich krunyre
	krystal(d, "Glow", 19.4, 31, -3, { 14, 0, -42 }, 5, 19)
	krystal(d, "Glow", 20, 30, 3, { -10, 0, -62 }, 3.8, 14)
	krystal(d, "Glow", 18.6, 30, -7, { 30, 0, -58 }, 3.4, 13)
	krystal(d, "Glow", 16, 32, 21, { -34, 0, -40 }, 4.4, 17)
	krystal(d, "Glow", 17.4, 31, 17, { -20, 0, -62 }, 3.4, 12)
	P.zrcadlit(d, krunyr)

	-- Krunyr
	P.vrstvy(d, "Shell", 0, 9, { { KURA, 20, 6, 8, 41, 45 }, { KURA, 25.6, 8, 8, 35, 40 } })
	P.vrstvy(d, "Shell", 0, 5, { { KURA, 33.4, 7, 8, 25, 29 } })
	prstenec(d, "Shell", { pocet = 16, posun = 0.5, y = 19.4, z = 8, rx = 24, rz = 26, sirka = 11, vyska = 7, tloustka = 4.6, sklon = 18, barvy = { BEZOVA, PISKOVA }, schod = 1.2 })
	prstenec(d, "Shell", { pocet = 12, y = 24.6, z = 8, rx = 21.6, rz = 23.6, sirka = 13, vyska = 12, tloustka = 3.6, sklon = 30, barvy = { HNEDA, KASTAN }, schod = 0.8, vlozka = HLINA })
	prstenec(d, "Shell", { pocet = 10, posun = 0.5, y = 33, z = 8, rx = 16, rz = 17.6, sirka = 11.6, vyska = 10.6, tloustka = 3.2, sklon = 46, barvy = { KASTAN, HNEDA }, schod = 0.8 })
	-- Mech steka pres stitky
	P.kvadr(d, "Spine", MECH, 0, 41, 8, 25, 4, 28, { 6, 0, 0 })
	P.kvadr(d, "Spine", LIST, 1, 44, 8, 19, 3.4, 21, { -8, 0, 0 })
	P.kvadr(d, "Spine", LIST, -14.4, 35.6, 1, 9, 5, 12, { 12, 0, 40 })
	P.kvadr(d, "Spine", MECH, -18.6, 30.6, 3, 6, 4, 8, { 12, 0, 56 })
	P.kvadr(d, "Spine", MECH, 14.4, 35.4, 13, 9, 5, 13, { 0, 0, -40 })
	P.kvadr(d, "Spine", JASNY, 18.4, 31, 11, 6, 4, 7, { 0, 0, -56 })
	P.kvadr(d, "Spine", MECH, 6, 37, -10, 11, 5, 8, { -14, -36, 0 })
	P.kvadr(d, "Spine", JASNY, -4, 40.4, -7, 8, 3.4, 7, { 8, -24, 0 })
	P.kvadr(d, "Spine", MECH, -4, 37, 25, 12, 5, 8, { 0, 36, 0 })
	-- Skaly
	skala(d, 11.4, 40, -1.6, 9, 16, -6)
	skala(d, -11.4, 39, 19, 8.4, -20, 8)
	-- Pradavny strom: koreny, rozdvojeny kmen a tri polstare koruny
	P.kvadr(d, "Leaf", KURA, 0, 45, 10, 9, 3.6, 8, { 20, 0, 0 })
	P.pero(d, "Leaf", 0, 46, 10, { 0, 0, 4 }, 6, 6, { { 8, KASTAN }, { 7, HNEDA } }, 0.12)
	P.pero(d, "Leaf", -1, 55, 9, { 0, 0, 52 }, 3.6, 3.6, { { 10, HNEDA } })
	P.pero(d, "Leaf", 0, 53, 9, { 12, 0, -56 }, 3.4, 3.4, { { 12, KASTAN } })
	for i, k in {
		{ -1, 60, 10, 22, 6, BOROVICE }, { -9.6, 60, 14, 13, 5, BOROVICE }, { -9.4, 63.6, 14, 10, 5, LIST }, { 11, 56, 8, 13, 5, BOROVICE }, { 11.6, 59.6, 7.6, 10, 5, MECH },
		{ 3.4, 64.6, 7.6, 15, 6, MECH }, { -4, 65.4, 11.6, 13, 6.4, LIST }, { -0.6, 70.4, 9, 11, 4.6, JASNY }, { 0.6, 74.4, 9, 6, 3.4, LIMETA },
	} do
		P.kvadr(d, "Leaf", k[6], k[1], k[2], k[3], k[4], k[5], k[4] * 0.9, { i * 13 % 40 - 18, 0, 0 })
	end
	for _, k in { { 7, 66.6, -0.4 }, { -9, 66, 8 }, { 14, 60.6, 2.4 }, { -5, 71, 5.4 }, { -8, 68, 17.6 }, { 9, 65, 15 } } do
		P.kvadr(d, "Leaf", KVET, k[1], k[2], k[3], 2.8, 2.8, 2.8, { 14, 0, 0 })
	end
	-- Odletujici listky a jiskry zivota
	for i, k in { { 20, 67, 5, 2.4 }, { 17, 73, 9, 1.8 }, { -21, 69, 8, 2.4 }, { -16, 75, 10, 1.7 }, { 19, 53, 20, 2 }, { -20, 54, 2, 2 } } do
		P.kvadr(d, "Glow", if i % 2 == 1 then ZAR else JASNY, k[1], k[2], k[3], k[4], k[4], k[4], { i * 25, 20, 0 }, i % 2 == 1)
	end
	smrk(d, -14.4, 38, -1, 12, 5.6, { JEHLICI, JEDLE, JEHLICI, JEDLE })
	smrk(d, 13, 38, 21, 12, 6, { JEHLICI, JEDLE, JEHLICI, JEDLE })
	P.zvetsit(d, krunyr, 0, 77.4, -17, 0.8)

	P.kvadr(d, "Body", TELO, 0, 25, 3, 26, 14, 36)
	P.kvadr(d, "Belly", OKR, 0, 24, 3, 18, 2.4, 33)
	P.rada(d, "Chest", BEZOVA, { pocet = 5, y = 25, z = -15.6, sirka = 3.8, vyska = 5.4, tloustka = 2.4, zvednuti = 1, dozadu = 0.3, sklon = 8 })
	P.rada(d, "Chest", PISKOVA, { pocet = 5, y = 29.4, z = -15.2, sirka = 4, vyska = 5.4, tloustka = 2.6, zvednuti = 1, dozadu = 0.3, sklon = 8 })
	-- Dlouhy krk vpred a nahoru
	P.kvadr(d, "Chest", HLAVA, 0, 29.6, -17, 12, 11, 11, { 0, 40, 0 })
	P.kvadr(d, "Nape", HLAVA, 0, 34, -23.4, 10, 11, 10, { 0, 34, 0 })
	P.kvadr(d, "Nape", HLAVA, 0, 39.6, -28.4, 9, 10, 9, { 0, 26, 0 })
	P.kvadr(d, "Nape", TRAVA, 0, 39.4, -19.4, 6.6, 4, 9, { 0, 44, 0 })
	P.kvadr(d, "Nape", MECH, 0, 44.6, -24, 6, 4, 8, { 0, 44, 0 })
	P.rada(d, "Chest", SVETLA, { pocet = 3, y = 30, z = -25.4, sirka = 3.4, vyska = 6, tloustka = 2.6, zvednuti = 1.2, dozadu = 0.6, sklon = -40 })
	P.rada(d, "Nape", LIMETA, { pocet = 3, y = 35, z = -29.6, sirka = 3.2, vyska = 6, tloustka = 2.6, zvednuti = 1.2, dozadu = 0.6, sklon = -34 })
	local hlava = #d + 1
	hlavaZelvy(d, 46, -34)
	-- Koruna z krystalu
	for _, x in { -1, 1 } do
		krystal(d, "Horn", x * 3.6, 52.6, -32.4, { x * 24, 22, 0 }, 2, 8)
	end
	krystal(d, "Horn", 0, 53, -33, { 0, 14, 0 }, 2.6, 9.4)
	P.zvetsit(d, hlava, 0, 46, -31, 1.44)
	P.pero(d, "Tail", 0, 32, 19, { 0, 104, 0 }, 9, 8, { { 7, NOHA }, { 6.4, TELO }, { 5.6, NOHA }, { 4.6, TRAVA }, { 3.6, HLAVA } }, 0.15)
	for i, k in { { 35.4, 23 }, { 33.6, 29.4 }, { 31.6, 35.4 } } do
		P.pero(d, "Tail", 0, k[1] - 1, k[2], { 0, 26, 0 }, 3.8 - i * 0.4, 3.8 - i * 0.4, { { 3.4, OKR }, { 2.8, PISKOVA } }, 0.3)
	end
	return P.hotovo(d, 78, 20)
end

local PODOBY = { zelvicka, mlada, dospela, prastara }

function PetiMossback.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiMossback
