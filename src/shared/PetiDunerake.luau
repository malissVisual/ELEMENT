--!strict
-- Dunerake, poustni fenek (zeme + vzduch): 1 liscatko s obrima usima, 2 mlada liska, 3 stihla liska s vrstvenou hrivou
-- a hunatym ocasem, 4 poustni vladce s vejirem ocasu, zlatem a tyrkysem. Pomocnici: PetiStavba.
local P = require(script.Parent.PetiStavba)

local PetiDunerake = {}

local PISEK, SVETLY, ORANZ, RUDA = 0xF5B34C, 0xFFCF7A, 0xDB822C, 0xBD652D
local CIHLA, HNEDA, TMAVA, NOS = 0xAC5229, 0x8D4833, 0x633024, 0x2A1A22
local KREM, SMETANA, BILA = 0xFFF1CF, 0xFFE29C, 0xFFFAEC
local ZLATA, JANTAR, TYRKYS, DRAHOKAM, ZAR = 0xFFC531, 0xD98F14, 0x7CCBDD, 0x38B8E8, 0x35F5E6

-- Clanky { delka, sirka, tloustka, barva, uhel rx, uhel rz, sviti } navazane za sebou: ucho i ohnuty ocas.
-- ry je spolecne, kazdy clanek ma vlastni sklon, takze se rada muze ohybat.
type Kus = { any }
local function retez(d: P.Dily, jmeno: string, x: number, y: number, z: number, ry: number, kusy: { Kus }): (number, number, number)
	for i, k in kusy do
		local uhly = { ry, k[5] :: number, k[6] :: number }
		local delka = k[1] :: number
		local presah = if i < #kusy then 0.5 else 0
		local ox, oy, oz = P.smer(uhly, 0, (delka + presah) / 2, 0)
		table.insert(d, { jmeno = jmeno, rgb = k[4] :: number, x = x + ox, y = y + oy, z = z + oz,
			sx = k[2] :: number, sy = delka + presah, sz = k[3] :: number, ry = uhly[1], rx = uhly[2], rz = uhly[3], sviti = k[7] :: boolean? })
		local px, py, pz = P.smer(uhly, 0, delka, 0)
		x, y, z = x + px, y + py, z + pz
	end
	return x, y, z
end

-- Ucho feneka: uzky koren, siroky stred, tmava spicka; uvnitr svetle schudky. m = meritko
local function ucho(d: P.Dily, x: number, y: number, z: number, ry: number, rx: number, rz: number, m: number, sviti: boolean?)
	retez(d, "Ear", x, y, z, ry, {
		{ 3 * m, 4.8 * m, 1.7 * m, RUDA, rx, rz }, { 4.4 * m, 6.4 * m, 1.8 * m, CIHLA, rx, rz }, { 3 * m, 4.8 * m, 1.6 * m, HNEDA, rx, rz },
		{ 2 * m, 2.6 * m, 1.4 * m, if sviti then ZAR else TMAVA, rx, rz, sviti },
	})
	local ox, oy, oz = P.smer({ ry, rx, rz }, 0, 0.6 * m, -0.8 * m)
	retez(d, "Ear", x + ox, y + oy, z + oz, ry, {
		{ 2.8 * m, 2.8 * m, 0.9 * m, KREM, rx, rz }, { 3.8 * m, 4 * m, 0.9 * m, SMETANA, rx, rz }, { 2 * m, 2 * m, 0.9 * m, SVETLY, rx, rz },
	})
end

-- Posune hotovou cast (hlavu s usima) od dilu `od` na konec krku
local function posun(d: P.Dily, od: number, dy: number, dz: number)
	for i = od, #d do
		d[i].y += dy
		d[i].z += dz
	end
end

-- Chomac srsti: dva clanky, spicka uzsi
local function chomac(d: P.Dily, jmeno: string, x: number, y: number, z: number, uhly: P.Uhly, sirka: number, delka: number, barva: number, spicka: number, sviti: boolean?)
	P.pero(d, jmeno, x, y, z, uhly, sirka, sirka * 0.5, { { delka * 0.6, barva }, { delka * 0.4, spicka, sviti } }, 0.3)
end

-- Drahokam v zlatem ramu na cele. Kosoctverec, r = polovina uhlopricky
local function drahokam(d: P.Dily, jmeno: string, y: number, z: number, r: number, sklon: number, sviti: boolean?)
	P.kvadr(d, jmeno, ZLATA, 0, y - r * 0.8, z, r * 1.6, r * 1.6, r * 0.6, { 0, sklon, 45 })
	P.kvadr(d, jmeno, if sviti then ZAR else DRAHOKAM, 0, y - r * 0.52, z - r * 0.3, r * 1.04, r * 1.04, r * 0.6, { 0, sklon, 45 }, sviti)
end

local function liscatko(): P.Dily
	local d: P.Dily = {}
	P.kvadr(d, "Paw", HNEDA, 2.5, 0.25, -2.4, 2.5, 2.7, 2.6)
	P.kvadr(d, "Toe", SVETLY, 2.5, 0, -3.7, 2.2, 1.1, 1)
	P.kvadr(d, "Paw", HNEDA, 2.6, 0.25, 2.6, 2.7, 2.7, 3)
	P.kvadr(d, "Belly", ORANZ, 3.8, 2.2, 2.2, 1.6, 2.8, 3.4)
	-- Usi vetsi nez cela hlava
	ucho(d, 3.6, 11.8, 0.4, -6, 4, -24, 0.72)
	P.kvadr(d, "Cheek", KREM, 5.5, 6.2, -2.4, 1.9, 2.8, 5.2)
	P.kvadr(d, "Cheek", BILA, 6.2, 5.8, -0.4, 1.7, 2, 3)
	P.kvadr(d, "Cheek", RUDA, 5.9, 9.4, 1.4, 0.9, 1.4, 3.4)
	P.kvadr(d, "Brow", CIHLA, 3.6, 11.5, -5.3, 1.7, 0.9, 0.8)
	P.zrcadlit(d)

	P.kvadr(d, "Body", ORANZ, 0, 1.9, 0.6, 7.8, 5.2, 8.6)
	P.kvadr(d, "Belly", PISEK, 0, 2.7, 0.4, 8.6, 3.4, 6.6)
	P.kvadr(d, "Chest", KREM, 0, 2.3, -3.9, 4.6, 3.4, 0.9)
	P.kvadr(d, "Chest", BILA, 0, 4.4, -4.2, 5.8, 1.6, 1)
	P.kvadr(d, "Head", PISEK, 0, 5.8, -0.4, 12, 6.8, 9)
	P.kvadr(d, "Cheek", PISEK, 0, 6, -0.4, 10.8, 6.4, 10)
	P.kvadr(d, "Crown", SVETLY, 0, 12.1, -0.6, 9.6, 1, 7.6)
	P.kvadr(d, "Tuft", RUDA, 0.4, 13, 0.4, 2.8, 1, 3)
	P.kvadr(d, "Tuft", SMETANA, 0, 13.8, 0.2, 1.4, 0.9, 1.6)
	P.oci(d, 3.5, 7.6, -5.3, 2.6, 3.6, 1.4)
	P.kvadr(d, "Muzzle", KREM, 0, 6, -5.8, 3.8, 2.2, 1.6)
	P.kvadr(d, "Muzzle", KREM, 0, 6.2, -6.9, 2.4, 1.6, 1.2)
	P.kvadr(d, "Nose", NOS, 0, 7.4, -7.2, 1.4, 0.9, 0.9)
	P.kvadr(d, "Smile", NOS, 0, 6.5, -7.4, 0.5, 0.9, 0.4)
	drahokam(d, "Gem", 11.2, -5.4, 1.1, 0)
	-- Ocasek
	P.kvadr(d, "Tail", ORANZ, 0, 3.2, 5.6, 2.4, 2.4, 2.4)
	P.kvadr(d, "Tail", PISEK, 0, 3.6, 7.2, 3.4, 3.4, 2.6)
	P.kvadr(d, "Tail", BILA, 0, 4.8, 8.8, 2.4, 2.4, 1.8)
	P.kvadr(d, "Nape", ORANZ, 0, 6.8, 4.6, 7, 3.2, 0.9)
	P.kvadr(d, "Stripe", HNEDA, 0, 6.6, 2.8, 2.4, 1, 2.6)
	return P.hotovo(d, 19.6, 15)
end

local function mlada(): P.Dily
	local d: P.Dily = {}
	P.kvadr(d, "Paw", HNEDA, 2.6, 1.6, -3.6, 2, 8, 2.2, { 0, 0, 3 })
	P.kvadr(d, "Paw", TMAVA, 2.8, 0.25, -4.1, 2.5, 1.8, 3)
	P.kvadr(d, "Toe", SVETLY, 2.8, 0, -5.8, 2.1, 1.1, 1)
	P.kvadr(d, "Paw", TMAVA, 2.9, 0.25, 6.6, 2.5, 1.8, 3.6)
	P.kvadr(d, "Paw", HNEDA, 2.8, 1.5, 7.6, 2, 5, 2.2, { 0, 8, 0 })
	P.kvadr(d, "Paw", RUDA, 2.7, 5, 6.8, 2.7, 5.2, 3, { 0, -28, 0 })
	P.kvadr(d, "Toe", SVETLY, 2.9, 0, 4.5, 2.1, 1.1, 1)
	P.kvadr(d, "Belly", ORANZ, 2.5, 7.4, 5.6, 2.4, 5.8, 4.8, { 0, -14, 0 })
	ucho(d, 3, 23.8, -5, -8, 10, -27, 1)
	P.kvadr(d, "Cheek", KREM, 4.3, 17.4, -8, 1.7, 2.8, 4)
	chomac(d, "Cheek", 4.2, 19.4, -6.4, { 52, 92, 0 }, 2.6, 4.8, KREM, BILA)
	chomac(d, "Cheek", 4, 17.8, -6, { 50, 110, 0 }, 2.4, 3.8, SMETANA, KREM)
	P.kvadr(d, "Brow", CIHLA, 3, 22.8, -10.2, 1.8, 0.9, 1, { 0, 0, 10 })
	-- Prvni hriva na ramenou, konce dozadu
	chomac(d, "Ruff", 2.2, 14.4, -4, { 112, 120, 0 }, 2.6, 4.4, KREM, BILA)
	chomac(d, "Ruff", 2.2, 14.8, -2, { 54, 104, 0 }, 2.6, 5, SMETANA, KREM)
	P.zrcadlit(d)

	P.kvadr(d, "Body", PISEK, 0, 8.4, 1.6, 5.4, 5.8, 13)
	P.kvadr(d, "Belly", PISEK, 0, 7.8, -2.8, 6.2, 7, 4.8)
	P.kvadr(d, "Belly", KREM, 0, 8, 2, 3.8, 0.9, 8)
	P.kvadr(d, "Chest", KREM, 0, 8.6, -5.2, 3.8, 5, 1)
	chomac(d, "Chest", 0, 14.2, -4.6, { 180, 146, 0 }, 3, 4.8, BILA, KREM)
	for i = 0, 2 do
		P.kvadr(d, "Stripe", CIHLA, 0, 13.6, 0.6 + i * 2.5, 4 - i * 0.5, 0.9, 1.2)
	end
	retez(d, "Belly", 0, 12.4, -3.2, 0, { { 3.4, 4.6, 4.2, PISEK, -26, 0 } })
	retez(d, "Nape", 0, 14, -4, 0, { { 5, 3.8, 3.6, ORANZ, -26, 0 } })

	P.kvadr(d, "Head", PISEK, 0, 17, -6.4, 9, 6.8, 7)
	P.kvadr(d, "Cheek", PISEK, 0, 17.2, -6.4, 8, 6.4, 8)
	P.kvadr(d, "Crown", SVETLY, 0, 23.4, -6.8, 6.8, 1, 5.8)
	P.kvadr(d, "Tuft", RUDA, 0, 24.2, -5.8, 2.2, 1.3, 2.6)
	P.oci(d, 2.7, 18.9, -10.4, 2, 2.9, 1.1)
	P.kvadr(d, "Muzzle", KREM, 0, 17.2, -11.2, 3.8, 2.4, 2.4)
	P.kvadr(d, "Muzzle", KREM, 0, 17.3, -12.8, 2.5, 1.8, 1.8)
	P.kvadr(d, "Nose", NOS, 0, 18.6, -13.4, 1.4, 0.9, 1)
	P.kvadr(d, "Smile", NOS, 0, 17.7, -13.6, 0.5, 0.9, 0.4)
	drahokam(d, "Gem", 22.4, -10.4, 1.2, 0)
	-- Hunaty ocas dozadu a obloukem nahoru
	retez(d, "Tail", 0, 12.4, 7.4, 0, {
		{ 3.4, 2.2, 2.2, ORANZ, 84, 0 }, { 3.6, 3.4, 3.4, PISEK, 70, 0 }, { 3.8, 4.6, 4.2, SVETLY, 50, 0 }, { 3, 3.8, 3.4, KREM, 32, 0 }, { 1.8, 2.2, 2, BILA, 18, 0 },
	})
	return P.hotovo(d, 36, 16)
end

-- Hlava dospele lisky: uzka, dlouhy cenich, tmava linka od oka jako liceni, dlouhe licni chomace. y = spodek, z = stred
local function hlavaLisky(d: P.Dily, y: number, z: number, vladce: boolean)
	local tvar = z - 4.6
	local od = #d + 1
	P.kvadr(d, "Cheek", KREM, 4, y - 0.4, z - 2, 2, 3.2, 4.4)
	P.kvadr(d, "Brow", TMAVA, 3.1, y + 5, tvar - 0.4, 4.4, 1.1, 1.5, { -10, 0, 22 })
	P.kvadr(d, "Brow", SVETLY, 3.3, y + 6, tvar + 0.6, 4.8, 1.5, 2.6, { -10, 0, 22 })
	P.kvadr(d, "Mask", CIHLA, 4.3, y + 1.4, tvar - 0.05, 0.9, 1.7, 0.9, { 0, 0, 18 })
	chomac(d, "Cheek", 4, y + 3.4, z - 1, { 50, 88, 0 }, 3, 6.6, KREM, BILA)
	chomac(d, "Cheek", 4, y + 1.2, z - 1, { 54, 106, 0 }, 2.9, 5.6, SMETANA, BILA)
	chomac(d, "Cheek", 3.4, y - 0.4, z - 1.4, { 66, 128, 0 }, 2.6, 4, SVETLY, KREM)
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", PISEK, 0, y, z, 8.8, 7.4, 9)
	P.kvadr(d, "Crown", SVETLY, 0, y + 6.2, z - 1.4, 5, 2, 6.2, { 0, 12, 0 })
	P.kvadr(d, "Mask", ORANZ, 0, y + 2.8, tvar - 0.3, 2, 4.4, 1.2, { 0, 8, 0 })
	P.oci(d, 2.9, y + 2.4, tvar - 0.1, 2, 2.6, 0.9)
	-- Dlouhy cenich ve trech schodech
	P.kvadr(d, "Muzzle", KREM, 0, y, tvar - 1.4, 4.6, 2.6, 3.6)
	P.kvadr(d, "Muzzle", PISEK, 0, y + 2.1, tvar - 1.6, 2.8, 1.3, 4, { 0, -12, 0 })
	P.kvadr(d, "Muzzle", BILA, 0, y + 0.1, tvar - 3.8, 3, 2, 2.6)
	P.kvadr(d, "Nose", NOS, 0, y + 1.6, tvar - 4.9, 1.6, 1.1, 1.1)
	P.kvadr(d, "Smile", NOS, 0, y + 0.6, tvar - 5.1, 0.5, 1, 0.4)
	P.kvadr(d, "Nape", ORANZ, 0, y - 0.2, z + 4.3, 6, 5, 1.2)
	P.kvadr(d, "Nape", RUDA, 0, y + 4, z + 4.4, 4, 3, 1.4)
	drahokam(d, "Gem", y + 6.6, tvar + 0.1, if vladce then 1.7 else 1.4, 12, vladce)
end

-- Hriva: rady chomacu po strane krku, od hrudi dozadu; kazda vyssi rada je svetlejsi, jako navate duny
type Hriva = { od: number, y: number, z: number, x: number, krok: number, pocet: number, sklon: number, sirka: number, delka: number, barva: number, spicka: number, sviti: boolean? }
local function hriva(d: P.Dily, h: Hriva)
	for i = 0, h.pocet - 1 do
		local u = i / (h.pocet - 1)
		local bok = math.sin(math.rad(176 - h.od + (h.od - 36) * u))
		chomac(d, "Ruff", h.x * bok, h.y + (i % 2) * 0.35, h.z + i * h.krok, { h.od - (h.od - 30) * u, h.sklon - 14 * u, 0 }, h.sirka, h.delka * (0.86 + 0.24 * u), h.barva, h.spicka, h.sviti)
	end
end

local function liska(): P.Dily
	local d: P.Dily = {}
	-- Dlouhe stihle nohy s tmavymi ponozkami
	P.kvadr(d, "Paw", TMAVA, 5, 0.25, -8.9, 3, 2.1, 4)
	P.kvadr(d, "Paw", HNEDA, 4.8, 1.6, -7.6, 2.2, 10.4, 2.5, { 0, 0, 3 })
	P.kvadr(d, "Paw", ORANZ, 4.2, 11, -7.4, 2.7, 9, 3.4, { 0, 0, 5 })
	P.kvadr(d, "Belly", PISEK, 3.8, 17, -6.6, 3, 8.4, 5.4, { 0, 10, 5 })
	P.kvadr(d, "Paw", TMAVA, 4.8, 0.25, 13, 3, 2.1, 4.4)
	P.kvadr(d, "Paw", HNEDA, 4.7, 1.6, 14.4, 2.2, 8.6, 2.5, { 0, 12, 3 })
	P.kvadr(d, "Paw", ORANZ, 4.4, 8.6, 13, 2.6, 9.4, 3.6, { 0, -34, 3 })
	for i = -1, 1, 2 do
		P.kvadr(d, "Toe", SVETLY, 5 + i * 0.75, 0, -10.8, 1.25, 1.4, 1.4)
		P.kvadr(d, "Toe", SVETLY, 4.8 + i * 0.75, 0, 10.6, 1.25, 1.4, 1.4)
	end
	P.kvadr(d, "Body", ORANZ, 4, 11, 11, 3.5, 8, 5.2, { 0, -20, 3 })
	P.kvadr(d, "Belly", PISEK, 3.4, 16.4, 9.8, 3.6, 9, 7.6, { 0, -12, 0 })
	-- Hriva: dve vlny na ramenou, konce miri dozadu od tela
	hriva(d, { od = 140, y = 23, z = -8, x = 4, krok = 2.6, pocet = 4, sklon = 130, sirka = 3.6, delka = 8, barva = CIHLA, spicka = ORANZ })
	hriva(d, { od = 136, y = 26, z = -8.8, x = 3.2, krok = 2.3, pocet = 4, sklon = 114, sirka = 3.4, delka = 7.8, barva = PISEK, spicka = KREM })
	-- Hreben po siji
	for i = 0, 2 do
		chomac(d, if i == 2 then "Ruff" else "Nape", 1, 36.6 - i * 4, -12 + i * 1.7, { 20, 74 + i * 9, 0 }, 2.8, 6.4 + i, if i % 2 == 0 then RUDA else CIHLA, if i % 2 == 0 then SVETLY else PISEK)
	end
	P.zrcadlit(d)

	-- Protahly trup s uzkym pasem
	P.kvadr(d, "Body", ORANZ, 0, 18, 2.6, 5.8, 8.2, 23)
	P.kvadr(d, "Belly", PISEK, 0, 20.4, 2.4, 6.6, 4.8, 17)
	P.kvadr(d, "Belly", PISEK, 0, 16.8, -6.2, 8, 10.6, 7.6)
	P.kvadr(d, "Chest", SMETANA, 0, 15.8, -9.6, 2.4, 3.4, 1.6, { 0, 6, 0 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 18, z = -10.4, sirka = 2.2, vyska = 4.2, tloustka = 1.7, zvednuti = 0.9, dozadu = 0.4, sklon = 8 })
	P.rada(d, "Chest", BILA, { pocet = 3, y = 21.4, z = -10.9, sirka = 2.4, vyska = 4.4, tloustka = 1.9, zvednuti = 0.9, dozadu = 0.4, sklon = 6 })
	retez(d, "Belly", 0, 24.4, -6.4, 0, { { 7, 5.4, 5.6, PISEK, -26, 0 } })
	retez(d, "Nape", 0, 28, -8, 0, { { 10.4, 4.2, 4.6, PISEK, -26, 0 } })
	for i = 0, 3 do
		chomac(d, "Spine", 0, 26 - i * 0.2, -1 + i * 3.4, { 0, 98, 0 }, 4.6 - i * 0.4, 5.4, if i % 2 == 0 then CIHLA else RUDA, HNEDA)
	end
	-- Hunaty ocas daleko dozadu, konec se zveda
	local tx, ty, tz = retez(d, "Tail", 0, 24, 13, 0, {
		{ 5, 2.8, 2.8, ORANZ, 96, 0 }, { 5.4, 4.4, 4.2, ORANZ, 86, 0 }, { 6, 6, 5.6, PISEK, 72, 0 }, { 6, 6.8, 6, SVETLY, 56, 0 }, { 5, 5.4, 4.8, KREM, 40, 0 }, { 3.6, 3.4, 3.2, BILA, 26, 0 },
	})
	for _, s in { -1, 1 } do
		chomac(d, "Tail", s * 1.6, 23.6, 20, { s * 20, 92, 0 }, 3, 7, RUDA, ORANZ)
		chomac(d, "Tail", s * 2.2, 25, 25, { s * 26, 74, 0 }, 3.2, 7.4, ORANZ, PISEK)
		chomac(d, "Tail", tx + s * 2.4, ty - 8.4, tz - 7, { s * 30, 56, 0 }, 3, 7, SVETLY, KREM)
	end

	local hlava = #d + 1
	ucho(d, 3.2, 33.4, -6.6, -10, 10, -27, 1.26)
	P.zrcadlit(d, hlava)
	hlavaLisky(d, 27, -8, false)
	posun(d, hlava, 10, -7)
	return P.hotovo(d, 60, 19.4)
end

local function vladce(): P.Dily
	local d: P.Dily = {}
	-- Dlouhe rozkrocene nohy se zlatymi naramky
	P.kvadr(d, "Paw", TMAVA, 10.6, 0.25, -13.6, 5, 3.4, 6.8)
	P.kvadr(d, "Paw", HNEDA, 10.2, 2.6, -12.4, 3.7, 19, 4.2, { 0, 0, 4 })
	P.kvadr(d, "Paw", ZLATA, 10.2, 8, -12.4, 5, 2.2, 5.6, { 0, 0, 4 })
	P.kvadr(d, "Paw", ZLATA, 9.7, 16.4, -12.2, 5, 1.4, 5.6, { 0, 0, 4 })
	P.kvadr(d, "Paw", PISEK, 8.6, 20, -11.6, 4.8, 16, 6, { 0, 0, 7 })
	P.kvadr(d, "Belly", PISEK, 7.4, 31, -10.6, 5.4, 16, 9.6, { 0, 10, 8 })
	P.kvadr(d, "Paw", TMAVA, 10.2, 0.25, 26, 5, 3.4, 7.4)
	P.kvadr(d, "Paw", HNEDA, 10, 2.6, 28.4, 3.7, 15, 4.2, { 0, 10, 4 })
	P.kvadr(d, "Paw", ZLATA, 10, 8, 28.2, 5, 2.2, 5.6, { 0, 10, 4 })
	P.kvadr(d, "Paw", PISEK, 9.2, 14.6, 25.6, 4.6, 17, 6, { 0, -34, 4 })
	for i = -1, 1, 2 do
		P.kvadr(d, "Toe", SVETLY, 10.6 + i * 1.25, 0, -17.2, 2.1, 2.3, 2.4)
		P.kvadr(d, "Toe", SVETLY, 10.2 + i * 1.25, 0, 22, 2.1, 2.3, 2.4)
	end
	P.kvadr(d, "Body", ORANZ, 8.2, 19.6, 21.8, 5.4, 15, 9, { 0, -20, 4 })
	P.kvadr(d, "Belly", PISEK, 6.6, 30, 19, 6.4, 17, 14, { 0, -12, 0 })
	-- Znaky na stehnech, lopatkach a rubu usi, at zblizka nejsou hole plochy
	P.kvadr(d, "Belly", SVETLY, 7.4, 39, 18, 6, 5, 8, { 0, -12, 0 })
	P.kvadr(d, "Belly", ORANZ, 7.6, 31, 21, 6, 6, 7, { 0, -12, 0 })
	P.kvadr(d, "Paw", ORANZ, 9.6, 18.4, 26.4, 4.8, 7, 4.4, { 0, -34, 4 })
	P.kvadr(d, "Paw", ORANZ, 9, 23, -11.8, 4.8, 6, 4.4, { 0, 0, 7 })
	-- Chomace na bocich
	chomac(d, "Spine", 8.6, 44, 14, { 50, 124, 0 }, 5.4, 12, CIHLA, SVETLY)
	chomac(d, "Spine", 9, 38, 17, { 44, 130, 0 }, 5, 11, ORANZ, KREM)
	-- Hriva: tri vlny dun na ramenou, spicky miri dozadu a do stran
	hriva(d, { od = 134, y = 41, z = -15.4, x = 8.4, krok = 5, pocet = 4, sklon = 136, sirka = 6.8, delka = 15, barva = HNEDA, spicka = CIHLA })
	hriva(d, { od = 130, y = 45.6, z = -16.4, x = 7.6, krok = 4.6, pocet = 4, sklon = 120, sirka = 6.6, delka = 16, barva = CIHLA, spicka = PISEK })
	hriva(d, { od = 124, y = 50, z = -17, x = 6, krok = 4, pocet = 4, sklon = 106, sirka = 6, delka = 15.4, barva = ORANZ, spicka = BILA })
	-- Hreben po siji jako prevejena duna
	for i = 0, 3 do
		chomac(d, if i > 1 then "Ruff" else "Nape", 1.6, 72 - i * 5.4, -22 + i * 2.7, { 18 + i * 3, 66 + i * 10, 0 }, 5, 13 + i * 1.6, if i % 2 == 0 then CIHLA else HNEDA, if i % 2 == 0 then SVETLY else ORANZ)
	end
	P.zrcadlit(d)

	-- Mohutny hrudnik, uzky pas
	P.kvadr(d, "Body", ORANZ, 0, 33, 5, 10, 15.4, 42)
	P.kvadr(d, "Belly", PISEK, 0, 38, 4, 11.2, 8.4, 30)
	P.kvadr(d, "Belly", PISEK, 0, 29.4, -10, 16, 20, 15)
	P.kvadr(d, "Chest", SMETANA, 0, 27.6, -17, 4, 6, 2.4, { 0, 8, 0 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 32, z = -18.2, sirka = 4, vyska = 7, tloustka = 2.8, zvednuti = 1.4, dozadu = 0.6, sklon = 8 })
	P.rada(d, "Chest", BILA, { pocet = 3, y = 38, z = -18.8, sirka = 4.4, vyska = 7.4, tloustka = 3, zvednuti = 1.4, dozadu = 0.6, sklon = 6 })
	retez(d, "Belly", 0, 45, -10.6, 0, { { 13, 10.6, 11, PISEK, -26, 0 } })
	retez(d, "Nape", 0, 52, -13.6, 0, { { 20, 7.8, 8.6, PISEK, -26, 0 } })
	P.kvadr(d, "Nape", SMETANA, 0, 57.8, -22, 5, 4.6, 1.4, { 0, -26, 0 })
	P.kvadr(d, "Nape", KREM, 0, 62, -24.2, 3.8, 4.8, 1.8, { 0, -26, 0 })
	-- Zlaty nakrcnik a nahrdelnik s tyrkysem
	retez(d, "Ruff", 0, 57.4, -16.4, 0, { { 3, 9.4, 10.2, ZLATA, -26, 0 } })
	P.rada(d, "Ruff", ZLATA, { pocet = 3, y = 44.4, z = -20, sirka = 4, vyska = 4, tloustka = 2.6, zvednuti = 1.4, dozadu = 0.5, sklon = 0 })
	drahokam(d, "Glow", 43.4, -21.8, 3, 0, true)
	for i = 0, 4 do
		chomac(d, "Spine", 0, 48 - i * 0.4, 1 + i * 5, { 0, 98, 0 }, 8 - i * 0.6, 9, if i % 2 == 0 then CIHLA else RUDA, HNEDA)
	end

	-- Pet ocasu: vyrazi dozadu a teprve daleko za telem se rozeviraji a zvedaji do vejire
	for i = -2, 2 do
		local a = math.abs(i)
		local r = -i * 13
		local x, y, z = retez(d, "Tail", i * 1.6, 44 - a * 1.2, 24 + (i % 2) * 1.4, 0, {
			{ 18, 4, 4, HNEDA, 83 + a * 3, r }, { 14, 6.8, 5, ORANZ, 66 + a * 7, r * 1.3 }, { 8, 8.6, 5.2, PISEK, 54 + a * 8, r * 1.6 },
		})
		for _, strana in { -1, 1 } do
			chomac(d, "Tail", x - strana * 2.2, y - 1.4, z - 5, { 0, 58 + a * 7, r * 1.6 + strana * 24 }, 4.6, 12, RUDA, ORANZ)
		end
		x, y, z = retez(d, "Tail", x, y, z, 0, { { 8, 9.4, 5, PISEK, 46 + a * 9, r * 1.8 }, { 8, 8.6, 4.6, SVETLY, 40 + a * 9, r * 2 }, { 6, 6.6, 4, KREM, 34 + a * 10, r * 2.1 }, { 5, 4.6, 3, ZAR, 30 + a * 10, r * 2.2, true } })
		local jx, jy, jz = P.smer({ 0, 30 + a * 10, r * 2.2 }, 0, 3, 0)
		P.kvadr(d, "Tail", ZAR, x + jx, y + jy, z + jz, 1.9, 1.9, 1.9, { 0, 20, r + 20 }, true)
	end

	local hlava = #d + 1
	ucho(d, 3.2, 57.2, -11.6, -14, 12, -30, 1.72, true)
	local rx, ry, rz = P.smer({ -14, 12, -30 }, 0, 8.4, 1.4)
	P.kvadr(d, "Ear", HNEDA, 3.2 + rx, 57.2 + ry - 4, -11.6 + rz, 5, 8, 1.4, { -14, 12, -30 })
	-- Zlaty prsten na uchu, celenka a privesky podel tvari
	local ux, uy, uz = P.smer({ -14, 12, -30 }, 0, 13.4, 0)
	P.kvadr(d, "Ear", ZLATA, 3.2 + ux, 57.2 + uy - 0.8, -11.6 + uz, 9.2, 1.6, 3.8, { -14, 12, -30 })
	P.kvadr(d, "Crown", ZLATA, 2.9, 58, -16.6, 4.6, 1.2, 1.6, { -10, 0, 22 })
	P.kvadr(d, "Crown", ZLATA, 5, 56.4, -14.4, 1.2, 4.4, 1.8)
	P.kvadr(d, "Crown", ZAR, 5.3, 54.8, -14.4, 1.2, 1.4, 1.2, nil, true)
	P.zrcadlit(d, hlava)
	hlavaLisky(d, 51, -13, true)
	P.zvetsit(d, hlava, 0, 51, -11, 1.42)
	posun(d, hlava, 18.4, -14)
	return P.hotovo(d, 109, 20)
end

local PODOBY = { liscatko, mlada, liska, vladce }

function PetiDunerake.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiDunerake
