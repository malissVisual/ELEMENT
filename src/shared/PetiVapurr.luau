--!strict
-- Vapurr, parni kocka: 1 kotatko s oblackem na temeni, 2 kote na dlouhych nohach, 3 stihla kocka, ktere se od krku
-- a ocasu vali para, 4 kralovna pary s oblacnou hrivou vlajici dozadu a vejirem peti ocasu. Pomocnici: PetiStavba.
local P = require(script.Parent.PetiStavba)

local PetiVapurr = {}

local SVETLA, LILA, FIALOVA, SLIVA, TMAVA, NOC = 0xCDB2F7, 0xB994EE, 0x9160D7, 0x7446BC, 0x55358F, 0x38235F
local KREM, PISEK, CUMAK = 0xFFF1CF, 0xF2DDB8, 0x241B38
local BILA, PARA, RUZOVA, STIN = 0xFFFEF8, 0xFCE6FA, 0xF6C9EE, 0xD9B4EA
local ORANZ, OHEN, ZHAVA = 0xFF946E, 0xFF7A2E, 0xFF8A1E

-- Retez clanku { delka, sklon rx, sirka, tloustka, barva }: ocas i krk. Kazdy navazuje na konec predchoziho.
-- Sklon 90 = dozadu, 0 = nahoru, zaporny = dopredu, ry otoci cely retez do strany. Vrati konec.
local function retez(d: P.Dily, jmeno: string, x: number, y: number, z: number, ry: number, clanky: { { number } }): (number, number, number)
	for _, c in clanky do
		local uhly = { ry, c[2], 0 }
		P.pero(d, jmeno, x, y, z, uhly, c[3], c[4], { { c[1] + 0.8, c[5] } })
		local ox, oy, oz = P.smer(uhly, 0, c[1], 0)
		x, y, z = x + ox, y + oy, z + oz
	end
	return x, y, z
end

-- Proud pary z kostek { x stred, y stred, z stred, strana }: ruzova spodni kostka a na ni mensi bila, stridave
-- vlevo a vpravo. Kostky se smerem ven zmensuji. zhavy = posledni kostka sviti oranzove.
local function proud(d: P.Dily, jmeno: string, kostky: { { number } }, zhavy: boolean?)
	for i, k in kostky do
		local v = k[4]
		local s = if i % 2 == 0 then 1 else -1
		if i == #kostky then
			P.kvadr(d, jmeno, if zhavy then ZHAVA else BILA, k[1], k[2] - v / 2, k[3], v, v, v, nil, zhavy)
			break
		end
		P.kvadr(d, jmeno, if i % 2 == 1 then RUZOVA else STIN, k[1], k[2] - v / 2, k[3], v, v * 0.84, v)
		P.kvadr(d, jmeno, if i % 2 == 1 then PARA else BILA, k[1] + s * v * 0.16, k[2] - v * 0.06, k[3] - s * v * 0.14, v * 0.76, v * 0.68, v * 0.8)
	end
end

-- Prameny srsti na pravem boku sikmo dozadu dolu (levy bok da zrcadlit)
local function srst(d: P.Dily, jmeno: string, pocet: number, x: number, y: number, z: number, krok: number, delka: number, sirka: number, a: number, b: number)
	for i = 0, pocet - 1 do
		P.pero(d, jmeno, x + (i % 2) * 0.2, y, z + i * krok, { 4, 126, 0 }, 1.1, sirka, { { delka, if i % 2 == 0 then a else b } })
	end
end

local function kotatko(): P.Dily
	local d: P.Dily = {}
	P.kvadr(d, "Paw", SLIVA, 2.6, 0.8, -2.6, 2.1, 3, 2.1)
	P.kvadr(d, "Toe", SVETLA, 2.6, 0, -3.2, 2.6, 1.2, 2.8)
	P.kvadr(d, "Paw", SLIVA, 2.6, 0.8, 3.4, 2.1, 3, 2.2)
	P.kvadr(d, "Toe", SVETLA, 2.6, 0, 3.1, 2.6, 1.2, 2.6)
	-- Spicata ouska
	P.kvadr(d, "Ear", SLIVA, 4.5, 14.8, -1.8, 4.2, 1.9, 2.4)
	P.kvadr(d, "Ear", SLIVA, 4.8, 16.6, -1.7, 2.9, 1.6, 2.1)
	P.kvadr(d, "Ear", TMAVA, 5.1, 18.1, -1.6, 1.6, 1.4, 1.8)
	P.kvadr(d, "Ear", ORANZ, 4.5, 15, -2.9, 2.2, 1.7, 0.6)
	P.kvadr(d, "Ear", ORANZ, 4.8, 16.5, -2.8, 1.3, 1.1, 0.6)
	P.kvadr(d, "Mane", PARA, 6, 8.6, 1.4, 1.6, 3.4, 3)
	P.kvadr(d, "Mane", BILA, 6.4, 9.8, 0.8, 1.5, 2, 2)
	P.kvadr(d, "Cheek", SVETLA, 5.6, 7.4, -3.4, 1.8, 2.4, 4.6)
	P.pero(d, "Whisker", 2, 8.3, -7.4, { 14, 0, -84 }, 0.5, 0.5, { { 4.8, KREM } })
	P.zrcadlit(d)

	P.kvadr(d, "Body", FIALOVA, 0, 2.6, 0.6, 6.8, 4.6, 8.6)
	P.kvadr(d, "Belly", LILA, 0, 3.4, 0.8, 7.5, 2.8, 6.6)
	P.kvadr(d, "Chest", KREM, 0, 2.9, -3.9, 4, 3.8, 0.9)
	P.kvadr(d, "Head", LILA, 0, 6.8, -2, 12.4, 8, 9.2)
	P.kvadr(d, "Cheek", LILA, 0, 7, -2, 11.2, 7.4, 10.4)
	P.kvadr(d, "Crown", SVETLA, 0, 14.4, -1.8, 10.4, 1.3, 8)
	P.oci(d, 3.9, 8.8, -7.2, 2.9, 4, 1.4)
	P.kvadr(d, "Snout", KREM, 0, 7.2, -7.6, 4.2, 2.2, 1.6)
	P.kvadr(d, "Nose", CUMAK, 0, 8.7, -8.3, 1.6, 1, 0.8)
	P.kvadr(d, "Smile", CUMAK, 0, 7.6, -8.4, 0.5, 1.1, 0.3)
	P.kvadr(d, "Mark", OHEN, 0, 11.8, -7.3, 1.5, 2.4, 0.6)
	-- Oblacek na temeni a na zatylku
	P.kvadr(d, "Tuft", RUZOVA, 0, 15.4, 0, 4.4, 1.6, 4)
	P.kvadr(d, "Tuft", BILA, 0.5, 16.7, -0.4, 2.8, 1.7, 2.6)
	P.kvadr(d, "Nape", RUZOVA, 0, 10, 3.4, 6.6, 3.4, 1.8)
	P.kvadr(d, "Nape", PARA, -1.4, 11.4, 4, 3.4, 2.8, 1.8)
	P.kvadr(d, "Nape", BILA, 2, 10.8, 4, 2.4, 2.2, 1.7)
	-- Ocasek nahoru s kouskem pary
	P.pero(d, "Tail", 0, 5.4, 4.2, { 0, 68, 0 }, 1.8, 1.8, { { 4, FIALOVA } })
	P.pero(d, "Tail", 0, 6.4, 7.6, { 0, 20, 0 }, 1.5, 1.5, { { 2.2, SLIVA } })
	P.kvadr(d, "Tail", RUZOVA, 0, 8, 8.4, 3.2, 2.6, 3)
	P.kvadr(d, "Tail", BILA, 0.3, 9.8, 8.2, 2.1, 1.8, 2.1)
	P.kvadr(d, "Tail", PARA, -1, 9.2, 9, 1.9, 2, 1.9)
	return P.hotovo(d, 19.4, 15.2)
end

local function kote(): P.Dily
	local d: P.Dily = {}
	-- Dlouhe stihle nohy
	P.kvadr(d, "Paw", FIALOVA, 2.5, 1.8, -3.4, 2, 7.6, 2.3)
	P.kvadr(d, "Paw", SVETLA, 2.5, 0, -3.9, 2.6, 1.8, 3.4)
	P.kvadr(d, "Toe", KREM, 1.9, 0.2, -5.7, 0.8, 0.8, 0.5)
	P.kvadr(d, "Toe", KREM, 3.1, 0.2, -5.7, 0.8, 0.8, 0.5)
	P.kvadr(d, "Paw", SLIVA, 2.6, 5, 5.8, 2.4, 5.4, 4, { 0, -10, 0 })
	P.kvadr(d, "Paw", TMAVA, 2.6, 1.4, 7, 1.9, 4.6, 2)
	P.kvadr(d, "Paw", SVETLA, 2.6, 0, 6.4, 2.5, 1.7, 3.2)
	-- Vysoke usi
	P.pero(d, "Ear", 3.5, 22.8, -5.2, { -10, 4, -12 }, 4.2, 1.9, { { 2.3, SLIVA }, { 2, SLIVA }, { 1.7, TMAVA } }, 0.28)
	P.pero(d, "Ear", 3.5, 23, -6.3, { -10, 4, -12 }, 2.2, 0.7, { { 1.9, ORANZ }, { 1.7, ORANZ } }, 0.4)
	P.kvadr(d, "Cheek", SVETLA, 4.3, 15.8, -6.8, 1.8, 2.4, 4)
	-- Limecek z pary na ramenou, kousek odletuje dozadu
	P.kvadr(d, "Ruff", PARA, 2.8, 11.6, -5, 2.8, 2.6, 3)
	P.kvadr(d, "Ruff", RUZOVA, 3.4, 12, -2.4, 2.8, 2.8, 3)
	P.kvadr(d, "Ruff", BILA, 4.4, 13.4, -0.4, 2.4, 2.2, 2.4)
	P.kvadr(d, "Ruff", PARA, 5.4, 14.8, 1.6, 1.5, 1.5, 1.6)
	srst(d, "Belly", 3, 2.7, 12.6, 0.4, 2.2, 3, 2, LILA, SVETLA)
	P.kvadr(d, "Paw", RUZOVA, 2.5, 1.7, -3.4, 2.7, 1, 2.9)
	P.pero(d, "Whisker", 1.7, 17, -11, { 12, 0, -80 }, 0.4, 0.4, { { 4.8, KREM } })
	P.pero(d, "Whisker", 1.7, 16.3, -10.8, { 10, 0, -96 }, 0.36, 0.36, { { 4, KREM } })
	P.zrcadlit(d)

	P.kvadr(d, "Body", FIALOVA, 0, 7.6, 1.4, 5.4, 5.2, 12)
	P.kvadr(d, "Belly", LILA, 0, 7.4, -2.8, 6.2, 5.8, 4.4)
	P.kvadr(d, "Belly", LILA, 0, 8.6, 5.4, 5.8, 3.8, 3.4)
	P.kvadr(d, "Spine", LILA, 0, 12.4, 2.2, 3.2, 0.9, 8)
	P.kvadr(d, "Chest", KREM, 0, 8, -5.2, 3.2, 3.4, 0.8)
	P.kvadr(d, "Chest", BILA, 0, 10.8, -6, 3.2, 2.4, 1.8)
	-- Krk
	P.kvadr(d, "Ruff", LILA, 0, 11.4, -4.6, 3.8, 5.8, 3.8, { 0, -20, 0 })
	P.kvadr(d, "Head", LILA, 0, 15.2, -6.2, 9.8, 7.2, 7.4)
	P.kvadr(d, "Cheek", LILA, 0, 15.4, -6.2, 8.8, 6.6, 8.4)
	P.kvadr(d, "Crown", SVETLA, 0, 22, -6.2, 7.8, 1.2, 6.2)
	P.oci(d, 2.9, 17.2, -10.3, 2.2, 3.2, 1)
	P.kvadr(d, "Snout", KREM, 0, 15.4, -10.9, 3.8, 2.2, 1.9)
	P.kvadr(d, "Nose", CUMAK, 0, 17, -11.8, 1.5, 1, 0.8)
	P.kvadr(d, "Smile", CUMAK, 0, 15.8, -11.9, 0.45, 1.2, 0.3)
	P.kvadr(d, "Mark", OHEN, 0, 19.7, -10.5, 1.3, 2.6, 0.6)
	P.kvadr(d, "Mark", ORANZ, 0, 20.6, -10.4, 2.6, 0.9, 0.5)
	-- Para z temene a zatylku vlaje dozadu
	P.kvadr(d, "Mane", RUZOVA, 0, 22.8, -3.8, 3.8, 1.9, 3.8)
	P.kvadr(d, "Mane", BILA, 0.4, 24.2, -3.4, 2.4, 1.8, 2.6)
	P.kvadr(d, "Mane", PARA, 0, 19.4, -1.8, 5.6, 3.4, 2.6)
	P.kvadr(d, "Mane", RUZOVA, 0.4, 16.6, -1.6, 5, 3.2, 2.6)
	P.kvadr(d, "Mane", BILA, -0.8, 19, 0.2, 3, 2.8, 2.4)
	-- Dlouhy ocas nahoru, na konci oblacek
	local x, y, z = retez(d, "Tail", 0, 11.6, 6.6, 0, { { 4, 88, 1.9, 1.9, FIALOVA }, { 3.8, 58, 1.8, 1.8, SLIVA }, { 3.6, 22, 1.7, 1.7, FIALOVA } })
	P.kvadr(d, "Tail", RUZOVA, x, y - 0.6, z, 3.6, 3, 3.6)
	P.kvadr(d, "Tail", PARA, x - 1, y + 1.6, z + 0.6, 2.9, 2.7, 2.9)
	P.kvadr(d, "Tail", BILA, x + 0.6, y + 2.2, z - 0.1, 2.7, 3, 2.7)
	P.kvadr(d, "Tail", BILA, x + 0.2, y + 5, z + 0.8, 1.6, 1.6, 1.6)
	return P.hotovo(d, 28.4, 15.8)
end

-- Hlava dospele kocky: uzka, vysoke licni kosti, tmave linky protazene k usim. y, z = stred spodku hlavy
local function hlavaKocky(d: P.Dily, y: number, z: number, zari: boolean)
	local tvar = z - 4.4
	local od = #d + 1
	P.kvadr(d, "Cheek", SVETLA, 4.2, y - 0.2, z - 1.6, 2.2, 3.4, 4.8, { -8, 0, -8 })
	P.kvadr(d, "Cheek", FIALOVA, 4.3, y + 0.4, z + 2, 1.6, 4.4, 3.4, { -8, 0, 0 })
	P.kvadr(d, "Brow", NOC, 3, y + 4.7, tvar - 0.3, 4.4, 1.1, 1.4, { -10, 0, 22 })
	P.kvadr(d, "Brow", SVETLA, 3.1, y + 5.7, tvar + 0.4, 4.4, 1.4, 2, { -10, 0, 25 })
	P.kvadr(d, "Brow", NOC, 4.6, y + 2.8, tvar + 1.6, 0.7, 0.9, 3.2, { 0, 14, 0 })
	P.pero(d, "Whisker", 1.6, y + 0.9, tvar - 2, { -10, 0, -72 }, 0.45, 0.45, { { 5, KREM }, { 4.4, KREM } })
	P.pero(d, "Whisker", 1.6, y + 0.2, tvar - 1.8, { -14, 0, -94 }, 0.4, 0.4, { { 4.8, KREM }, { 3.6, KREM } })
	-- Vysoke usi s oranzovym vnitrkem, u kralovny zhavi hrot
	P.pero(d, "Ear", 3.2, y + 6.2, z - 0.4, { -14, 20, -16 }, 5, 2, { { 2.8, SLIVA }, { 2.5, SLIVA }, { 2.1, TMAVA }, { 1.7, if zari then ZHAVA else NOC, zari } }, 0.24)
	P.pero(d, "Ear", 3.3, y + 6.4, z - 1.6, { -14, 20, -16 }, 2.8, 0.7, { { 2.6, ORANZ }, { 2.4, ORANZ } }, 0.4)
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", LILA, 0, y, z, 8.8, 7.2, 8.4)
	P.kvadr(d, "Mask", LILA, 0, y + 0.3, tvar + 0.4, 7.2, 5.8, 1)
	P.oci(d, 2.7, y + 2.3, tvar - 0.1, 2.1, 2.4, 0.8)
	P.kvadr(d, "Iris", ORANZ, 2.7, y + 2.5, tvar - 0.45, 1.7, 0.55, 0.3)
	P.kvadr(d, "Iris", ORANZ, -2.7, y + 2.5, tvar - 0.45, 1.7, 0.55, 0.3)
	P.kvadr(d, "Snout", KREM, 0, y + 0.2, tvar - 1.1, 4, 2.4, 3)
	P.kvadr(d, "Snout", SVETLA, 0, y + 2.3, tvar - 0.7, 2.2, 1.1, 3, { 0, -14, 0 })
	P.kvadr(d, "Chin", PISEK, 0, y - 0.8, tvar - 0.6, 2.8, 1.2, 2.2)
	P.kvadr(d, "Nose", CUMAK, 0, y + 1.7, tvar - 2.5, 1.6, 1, 0.8)
	P.kvadr(d, "Smile", CUMAK, 0, y + 0.5, tvar - 2.65, 0.45, 1.3, 0.3)
	P.kvadr(d, "Crown", SVETLA, 0, y + 6.6, z - 1, 5, 1.3, 6, { 0, 8, 0 })
	P.kvadr(d, "Mark", if zari then ZHAVA else OHEN, 0, y + 4.6, tvar - 0.2, 1.2, 3.4, 0.8, nil, zari)
end

local function kocka(): P.Dily
	local d: P.Dily = {}
	-- Dlouhe stihle nohy v botickach z pary
	P.kvadr(d, "Paw", SLIVA, 3.8, 1.8, -6.4, 2.4, 10.6, 2.7)
	P.kvadr(d, "Paw", FIALOVA, 3.7, 11.6, -6.2, 3.2, 8.4, 4.2)
	P.kvadr(d, "Paw", LILA, 3.9, 14.4, -7.1, 3.2, 3.6, 3, { 0, 8, 0 })
	P.kvadr(d, "Paw", SVETLA, 3.8, 0, -7.1, 3.2, 2, 4.4)
	P.kvadr(d, "Paw", PARA, 3.8, 1.9, -6.4, 3.3, 1.5, 3.6)
	P.kvadr(d, "Paw", FIALOVA, 3.7, 12.6, 9, 3.3, 9, 7, { 0, -16, 0 })
	P.kvadr(d, "Paw", SLIVA, 3.7, 7, 11.4, 2.5, 7.6, 3.6, { 0, 26, 0 })
	P.kvadr(d, "Paw", TMAVA, 3.8, 1.6, 12.8, 2.1, 7, 2.3)
	P.kvadr(d, "Paw", SVETLA, 3.8, 0, 12, 3, 1.9, 4.2)
	P.kvadr(d, "Paw", PARA, 3.8, 1.8, 12.8, 2.9, 1.4, 3.1)
	for _, i in { -1, 1 } do
		P.kvadr(d, "Toe", KREM, 3.8 + i * 0.8, 0.2, -9.4, 0.9, 0.9, 0.6)
		P.kvadr(d, "Toe", KREM, 3.8 + i * 0.75, 0.2, 9.8, 0.8, 0.9, 0.6)
	end
	srst(d, "Paw", 2, 5.4, 20.4, 7.2, 2.6, 4.6, 2.6, LILA, FIALOVA)
	srst(d, "Paw", 2, 5.3, 17.4, 8.2, 2.4, 4.2, 2.4, SLIVA, TMAVA)
	P.kvadr(d, "Paw", FIALOVA, 3.8, 6.4, -7.7, 1.7, 3.6, 0.8)
	-- Ramena a prameny srsti na bocich
	P.kvadr(d, "Belly", LILA, 3.4, 17.6, -5.4, 2.2, 8, 5.6, { 0, -10, 5 })
	srst(d, "Belly", 2, 4.7, 24.4, -7.6, 2.5, 5, 2.6, SVETLA, LILA)
	srst(d, "Belly", 4, 3.1, 25, -1.6, 2.9, 4.6, 2.6, LILA, SVETLA)
	srst(d, "Belly", 3, 3, 21.8, -1.6, 2.9, 4.2, 2.6, SLIVA, FIALOVA)
	-- Limec z pary u korene krku
	P.kvadr(d, "Ruff", RUZOVA, 2.8, 21.6, -9.4, 3.8, 3.2, 3.6)
	P.kvadr(d, "Ruff", BILA, 3.6, 23.4, -10.2, 2.8, 2.8, 2.8)
	-- Pary od ramen dozadu a do stran
	proud(d, "Ruff", { { 4, 25, -6, 5 }, { 7, 26.8, -2.8, 4.9 }, { 10.2, 29, 0.6, 4.2 }, { 13, 31.4, 4, 3.2 }, { 15.4, 33.6, 7, 1.9 } })
	P.zrcadlit(d)

	P.kvadr(d, "Body", FIALOVA, 0, 17.8, 2.4, 5.8, 7.4, 20)
	P.kvadr(d, "Belly", LILA, 0, 17, -5.6, 7.2, 10, 7.2)
	P.kvadr(d, "Belly", LILA, 0, 18.4, 9.4, 6.5, 6.6, 5.8)
	P.kvadr(d, "Belly", SLIVA, 0, 17, 3, 4.4, 1.4, 10)
	P.kvadr(d, "Spine", SVETLA, 0, 24.8, 3, 3.4, 1.1, 15)
	for i = 0, 2 do
		P.kvadr(d, "Stripe", TMAVA, 0, 25.1, 0.6 + i * 3.6, 4.6 - i * 0.4, 1, 1.4)
	end
	P.kvadr(d, "Chest", KREM, 0, 16.4, -9.2, 3.8, 5, 1.2)
	P.kvadr(d, "Ruff", BILA, 0, 18.6, -9.9, 2.8, 3.2, 2)
	P.kvadr(d, "Ruff", PARA, 0, 20.8, -10.8, 4.4, 3.4, 2.8)
	P.kvadr(d, "Ruff", BILA, 0.4, 23.2, -11.8, 3.6, 3, 2.8)

	-- Dlouhy krk
	local kx, ky, kz = retez(d, "Ruff", 0, 23, -6.4, 0, { { 5, -36, 5, 5.2, LILA }, { 5, -24, 4.2, 4.6, FIALOVA }, { 5, -14, 3.9, 4.4, LILA } })
	proud(d, "Ruff", { { 0, 29, -6.4, 4.6 }, { 0, 32, -3.6, 4.4 }, { 0.4, 34.8, -0.4, 3.6 }, { 0.2, 37.2, 2.8, 2.8 }, { 0, 39.4, 5.6, 1.7 } })
	local hlava = #d + 1
	hlavaKocky(d, ky - 0.6, kz - 1.8, false)
	-- Oblacek mezi usima
	P.kvadr(d, "Mane", RUZOVA, 0, ky + 6.4, kz, 3.8, 2.4, 3.8)
	P.kvadr(d, "Mane", BILA, 0.3, ky + 7.8, kz + 0.6, 2.6, 2.2, 2.8)
	P.kvadr(d, "Mane", PARA, 0, ky + 3.6, kz + 2.6, 5, 4, 2.6)
	P.kvadr(d, "Mane", BILA, -0.6, ky + 5.4, kz + 4.2, 3, 2.8, 2.4)
	P.zvetsit(d, hlava, kx, ky, kz, 1.28)

	-- Dlouhy ocas do S a na nem chochol pary
	local x, y, z = retez(d, "Tail", 0, 23, 11.4, 0, { { 5.4, 102, 3.2, 3.2, FIALOVA }, { 5.4, 90, 3, 3, SLIVA }, { 5.4, 66, 2.8, 2.8, FIALOVA }, { 5, 36, 2.6, 2.6, SLIVA }, { 4.4, 10, 2.4, 2.4, FIALOVA } })
	proud(d, "Tail", { { x, y + 0.6, z, 5.4 }, { x - 0.4, y + 4.6, z + 1.2, 7 }, { x + 0.6, y + 9, z + 3, 6.2 }, { x, y + 12.8, z + 5.4, 4.6 }, { x + 0.6, y + 16, z + 8, 2.4 } })
	P.kvadr(d, "Tail", BILA, x + 3.4, y + 4, z + 2, 3.2, 3.2, 3.2)
	P.kvadr(d, "Tail", PARA, x - 3.4, y + 6.4, z + 3, 3.4, 3.4, 3.4)
	P.kvadr(d, "Tail", RUZOVA, x + 0.4, y + 3.4, z - 2.8, 3.2, 3.2, 3)
	return P.hotovo(d, 54, 19.6)
end

local function kralovna(): P.Dily
	local d: P.Dily = {}
	-- Dlouhe rozkrocene nohy, u tlap para, zhave drapky
	P.kvadr(d, "Paw", SLIVA, 8.4, 3, -10, 4, 17, 4.6)
	P.kvadr(d, "Paw", FIALOVA, 7.9, 18.6, -9.6, 5.6, 13.4, 7.4)
	P.kvadr(d, "Paw", LILA, 8.3, 23, -11.2, 5, 5.4, 5, { 0, 8, 0 })
	P.kvadr(d, "Paw", LILA, 8.4, 18.8, -11, 4.4, 4.8, 4.2, { 0, 9, 0 })
	P.kvadr(d, "Paw", FIALOVA, 8.4, 9.4, -12.2, 2.8, 7.4, 1.4)
	P.kvadr(d, "Paw", SVETLA, 8.6, 0, -11.2, 5.6, 3.4, 7.6)
	P.kvadr(d, "Paw", RUZOVA, 8.5, 3, -10, 5.8, 2.6, 6.4)
	P.kvadr(d, "Paw", BILA, 9.4, 4.8, -8.8, 4.2, 2.6, 4.6)
	P.kvadr(d, "Paw", FIALOVA, 7.6, 20, 14, 6, 15, 12, { 0, -16, 0 })
	P.kvadr(d, "Paw", SLIVA, 7.8, 11, 18, 4.4, 12.6, 6.2, { 0, 26, 0 })
	P.kvadr(d, "Paw", TMAVA, 8, 2.6, 20.4, 3.6, 11.6, 4)
	P.kvadr(d, "Paw", SLIVA, 8, 6.4, 18.4, 2.5, 5.6, 1.2)
	P.kvadr(d, "Paw", SVETLA, 8, 0, 19, 5.2, 3.2, 7.2)
	P.kvadr(d, "Paw", RUZOVA, 8, 2.9, 20.4, 5.2, 2.4, 5.6)
	P.kvadr(d, "Paw", BILA, 8.9, 4.5, 21.4, 3.8, 2.4, 4.2)
	for i = -1, 1 do
		P.kvadr(d, "Toe", ZHAVA, 8.6 + i * 1.75, 0.35, -15.2, 1.2, 1.4, 1.2, nil, true)
	end
	srst(d, "Paw", 3, 10.6, 34, 9.4, 4, 7.6, 4.2, LILA, SVETLA)
	srst(d, "Paw", 3, 10.3, 28.8, 9.8, 3.8, 7, 4, SLIVA, LILA)
	srst(d, "Paw", 2, 10.1, 23.8, 12.6, 3.6, 6, 3.6, TMAVA, SLIVA)
	srst(d, "Paw", 2, 10.5, 31, -11.4, 3.4, 6, 3.6, SVETLA, LILA)
	-- Ramena a srst na bocich
	P.kvadr(d, "Belly", LILA, 6.6, 29, -8.6, 4.6, 14, 10, { 0, -10, 6 })
	srst(d, "Belly", 3, 9.4, 42, -13, 3.8, 8.4, 4, SVETLA, LILA)
	srst(d, "Belly", 2, 9.6, 36.4, -12, 3.8, 7, 4, LILA, FIALOVA)
	srst(d, "Belly", 4, 5.4, 42.4, -1, 4.6, 7.4, 4.2, LILA, SVETLA)
	srst(d, "Belly", 4, 5.3, 37, -1.6, 4.6, 6.8, 4.2, SLIVA, FIALOVA)
	-- Oblacna hriva: limec na ramenou a dva mohutne proudy dozadu do stran
	P.kvadr(d, "Ruff", RUZOVA, 5, 36, -15.4, 6.8, 6, 6)
	P.kvadr(d, "Ruff", BILA, 6.4, 39.6, -16.4, 5, 5, 4.8)
	proud(d, "Ruff", { { 8, 42.6, -8.6, 8.8 }, { 14.4, 43.4, -4, 10 }, { 21.8, 45, 1, 9.4 }, { 28.8, 47.4, 6.2, 8 }, { 34.6, 50.4, 11, 5.8 }, { 39.2, 53.6, 15, 3.6 }, { 42.8, 56.6, 18.2, 2.4 } }, true)
	proud(d, "Ruff", { { 10, 36.4, -4, 7 }, { 15.4, 35.4, 2, 7.2 }, { 20.4, 35.8, 8, 6.2 }, { 24.6, 36.8, 13.2, 4.6 }, { 27.8, 38, 17.6, 2.8 } }, true)
	P.zrcadlit(d)

	P.kvadr(d, "Body", FIALOVA, 0, 29.6, 4, 10.4, 12.6, 33)
	P.kvadr(d, "Belly", LILA, 0, 28, -9, 13.6, 17.4, 12)
	P.kvadr(d, "Belly", LILA, 0, 30.6, 15, 11.6, 11, 10)
	P.kvadr(d, "Belly", SLIVA, 0, 28.4, 4.6, 7.6, 2.2, 17)
	P.kvadr(d, "Spine", SVETLA, 0, 41.6, 5, 6, 1.9, 25)
	for i = 0, 3 do
		P.kvadr(d, "Stripe", TMAVA, 0, 42, 1.4 + i * 5, 8 - i * 0.6, 1.8, 2.2)
	end
	P.kvadr(d, "Chest", KREM, 0, 27, -15.2, 6.6, 8.6, 2)
	P.kvadr(d, "Ruff", BILA, 0, 31, -16, 4.6, 5, 3.2)
	P.kvadr(d, "Ruff", PARA, 0, 34.6, -17.4, 7.6, 5.4, 4.6)
	P.kvadr(d, "Ruff", BILA, 0.6, 38.6, -18.8, 6.2, 5, 4.6)

	-- Dlouhy krk a proud pary z nej dozadu
	local kx, ky, kz = retez(d, "Ruff", 0, 40, -10.4, 0, { { 7.4, -42, 8.8, 9, LILA }, { 7.4, -30, 7.9, 8.2, FIALOVA }, { 7.4, -17, 6.9, 7.4, LILA } })
	-- Svetla naprsenka na hrdle ve dvou stupnich
	P.kvadr(d, "Ruff", LILA, 0, 44.6, -21.8, 5.6, 7, 1.8, { 0, -30, 0 })
	P.kvadr(d, "Ruff", SVETLA, 0, 50.4, -25.4, 4.4, 6.4, 1.8, { 0, -20, 0 })
	proud(d, "Ruff", { { 0, 51, -11, 7.6 }, { 0.4, 54.2, -5.6, 7 }, { 0, 57.2, 0, 5.6 }, { 0.6, 60, 5, 4 }, { 0, 62.6, 9.2, 2.4 } }, true)
	local hlava = #d + 1
	hlavaKocky(d, ky - 0.6, kz - 1.8, true)
	P.kvadr(d, "Mane", RUZOVA, 0, ky + 6.4, kz, 3.8, 2.4, 3.8)
	P.kvadr(d, "Mane", BILA, 0.3, ky + 7.8, kz + 0.8, 2.6, 2.2, 3)
	P.kvadr(d, "Mane", PARA, 0, ky + 3.6, kz + 2.6, 5, 4, 2.6)
	P.kvadr(d, "Mane", BILA, -0.6, ky + 5.4, kz + 4.2, 3.2, 3, 2.6)
	P.zvetsit(d, hlava, kx, ky, kz, 1.84)

	-- Vejir peti ocasu: fialovy koren, chochol pary a zhavy konec
	for i = -2, 2 do
		local a = math.abs(i)
		local ry = i * 31
		local x, y, z = retez(d, "Tail", i * 1.6, 39 - a * 0.8, 18.4 - a * 0.5, ry, { { 9, 100 - a * 2, 4.8, 4.8, FIALOVA }, { 9, 84 + a * 2, 4.4, 4.4, SLIVA }, { 7.4, 60 + a * 7, 4, 4, TMAVA } })
		local uhly = { ry, 36 + a * 14, 0 }
		local kostky: { { number } } = {}
		for j, k in { { 1.5, 7.2 }, { 7.4, 8.8 }, { 14, 7.4 }, { 20, 5 }, { 25, 3 } } do
			local ox, oy, oz = P.smer(uhly, if j % 2 == 0 then 0.7 else -0.7, k[1], 0)
			table.insert(kostky, { x + ox, y + oy, z + oz, k[2] })
		end
		proud(d, "Tail", kostky, true)
		-- Bocni chomace na nejsirsim miste chocholu
		for _, strana in { -1, 1 } do
			local ox, oy, oz = P.smer(uhly, strana * 4.6, 9 + strana * 2, 0)
			P.kvadr(d, "Tail", if strana < 0 then BILA else PARA, x + ox, y + oy - 2, z + oz, 4, 4, 4)
		end
	end
	return P.hotovo(d, 82, 20.2)
end

local PODOBY = { kotatko, kote, kocka, kralovna }

function PetiVapurr.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiVapurr
