--!strict
-- Cindrake, ohnivy drak ve stylu predlohy autora (24. 12.): 1 kulate drace s pahylky ruzku, 2 mladik s kridelky a ocaskem,
-- 3 drak na ctyrech s dlouhym krkem a slozenymi blanitymi kridly, 4 ohnivy vladce s kridly do V a plamennou hrivou.
local P = require(script.Parent.PetiStavba)

local PetiCindrake = {}

local KREM, KREM2, KOST = 0xFFF0CF, 0xF3D29A, 0xD9A864
local ZLUTA, SVETLA, ORANZ, OHEN = 0xFFCB3D, 0xFFA938, 0xF9852A, 0xF2622A
local CERVENA, TMAVA, VINOVA, UHEL = 0xE03F27, 0xB62C22, 0x86201F, 0x5A1719
local ZAR, ZLATE = 0xFFE83A, 0xFFBC55

-- Ohnuty retez (roh, ocas) z clanku { delka, barva, ry, rx, rz, sviti }; kazdy navazuje na konec predchoziho.
-- hreben = barva ostnu na hrbetu kazdeho clanku
local function retez(d: P.Dily, jmeno: string, x: number, y: number, z: number, sirka: number, tloustka: number, zuzeni: number, clanky: { { any } }, hreben: number?): (number, number, number)
	for i, c in clanky do
		local delka = c[1] :: number
		local uhly = { c[3] :: number, c[4] :: number, c[5] :: number }
		local uzsi = 1 - zuzeni * (i - 1)
		local presah = if i < #clanky then tloustka * uzsi * 0.22 else 0
		local ox, oy, oz = P.smer(uhly, 0, (delka + presah) / 2, 0)
		table.insert(d, {
			jmeno = jmeno, rgb = c[2] :: number, x = x + ox, y = y + oy, z = z + oz,
			sx = sirka * uzsi, sy = delka + presah, sz = tloustka * uzsi, ry = uhly[1], rx = uhly[2], rz = uhly[3], sviti = c[6] :: boolean?,
		})
		if hreben then
			local v = tloustka * uzsi
			local hx, hy, hz = P.smer(uhly, 0, delka * 0.55, -v * 0.58)
			table.insert(d, {
				jmeno = jmeno, rgb = hreben, x = x + hx, y = y + hy, z = z + hz,
				sx = sirka * uzsi * 0.34, sy = delka * 0.6, sz = v * 0.42, ry = uhly[1], rx = uhly[2] - 22, rz = uhly[3],
			})
		end
		local kx, ky, kz = P.smer(uhly, 0, delka, 0)
		x, y, z = x + kx, y + ky, z + kz
	end
	return x, y, z
end

-- Rada supin na boku (x > 0, druhou stranu da zrcadlit); sklon = spodek odstava od tela
local function bok(d: P.Dily, jmeno: string, barvy: { number }, x: number, y: number, z: number, krok: number, pocet: number, vyska: number, sklon: number)
	for i = 1, pocet do
		P.kvadr(d, jmeno, barvy[(i - 1) % #barvy + 1], x + (i % 2) * 0.22, y + (i % 2) * 0.5, z + (i - 1) * krok, 1.4, vyska, krok + 0.3, { 0, 0, sklon })
	end
end

local function drace(): P.Dily
	local d: P.Dily = {}
	for _, z in { -2.6, 3.6 } do
		P.kvadr(d, "Paw", CERVENA, 2.9, 0.6, z, 2.8, 4, 2.8)
		P.kvadr(d, "Paw", ORANZ, 2.9, 0, z - 0.5, 3.3, 1.4, 3.6)
		P.kvadr(d, "Toe", KREM, 2.9, 0.1, z - 2.4, 2.2, 0.8, 0.7)
	end
	-- Pahylky kridel
	P.kvadr(d, "Wing", CERVENA, 5.2, 5.2, 2.2, 1.6, 2.8, 3)
	P.pero(d, "Wing", 5.6, 6.6, 3, { 24, 50, 0 }, 1.4, 2.4, { { 2.2, TMAVA }, { 1.6, ORANZ } })
	-- Tvare a ruzky
	P.kvadr(d, "Cheek", KREM, 5.2, 7.7, -3.6, 3, 2.4, 4.6)
	P.kvadr(d, "Cheek", OHEN, 6.3, 10.6, 0.2, 0.9, 2.2, 3)
	P.kvadr(d, "Cheek", ORANZ, 6.2, 12.6, -2.6, 0.9, 1.3, 2.4)
	P.kvadr(d, "Horn", KREM2, 4, 14.8, 0.2, 2.6, 1.9, 2.6)
	P.kvadr(d, "Horn", KREM, 4.3, 16.4, 0.5, 1.7, 1.6, 1.7)
	P.zrcadlit(d)

	P.kvadr(d, "Body", ORANZ, 0, 2.8, 0.6, 8.4, 5.6, 9.8)
	P.kvadr(d, "Belly", OHEN, 0, 3.6, 0.8, 9.2, 3.8, 8.4)
	P.kvadr(d, "Chest", KREM, 0, 3.2, -4.4, 5, 2.2, 0.9)
	P.kvadr(d, "Chest", KREM2, 0, 4.8, -4.5, 6, 2.6, 0.9)
	-- Hlava
	P.kvadr(d, "Head", SVETLA, 0, 7.6, -1.2, 13, 7.2, 9.6)
	P.kvadr(d, "Cheek", SVETLA, 0, 7.9, -1.2, 11.8, 6.7, 10.8)
	P.kvadr(d, "Crown", ZLATE, 0, 14, -1.2, 11.6, 1.5, 9.2)
	P.oci(d, 4.1, 9.2, -6.8, 2.9, 3.9, 1.5)
	P.kvadr(d, "Snout", KREM, 0, 8.2, -7.3, 5, 2.2, 2.4)
	P.kvadr(d, "Snout", ORANZ, 0, 10, -7, 3.4, 1, 2)
	P.kvadr(d, "Snout", VINOVA, 1.3, 9.4, -8.5, 0.7, 0.6, 0.4)
	P.kvadr(d, "Snout", VINOVA, -1.3, 9.4, -8.5, 0.7, 0.6, 0.4)
	P.kvadr(d, "Beak", KREM2, 0, 7.4, -7, 4, 1, 1.8)
	-- Plaminek na temeni (Tuft, na Crown sedi skorapka pri lihnuti) a hreben po zatylku
	P.kvadr(d, "Tuft", CERVENA, 0, 15.2, -1.8, 3.4, 1.8, 3.6)
	P.kvadr(d, "Tuft", OHEN, 0.4, 16.8, -1.2, 2.4, 1.8, 2.6)
	P.kvadr(d, "Tuft", ZLUTA, 0.7, 18.4, -0.6, 1.4, 1.4, 1.5)
	P.kvadr(d, "Tuft", TMAVA, 0, 14.6, 2.4, 2.4, 1.8, 2.6)
	P.kvadr(d, "Nape", CERVENA, 0, 10.6, 4.2, 2.4, 3.2, 1.6)
	P.kvadr(d, "Spine", CERVENA, 0, 7.8, 5, 2, 1.8, 2.4)
	-- Ocasek s plamenem
	P.kvadr(d, "Tail", ORANZ, 0, 3, 6.4, 4, 3, 3)
	P.kvadr(d, "Tail", OHEN, 0, 4.2, 8.2, 2.8, 2.8, 2.4)
	P.kvadr(d, "Tail", CERVENA, 0, 6.2, 9.2, 2.2, 2, 2.2)
	P.kvadr(d, "Tail", ZLUTA, 0, 7.8, 9.6, 1.3, 1.5, 1.4)
	return P.hotovo(d, 19.8, 14.7)
end

local function mlady(): P.Dily
	local d: P.Dily = {}
	for _, z in { -3, 7 } do
		local zad = z > 0
		P.kvadr(d, "Paw", if zad then OHEN else CERVENA, 3.4, 4.8, z + (if zad then -0.4 else 0), 2.8, if zad then 6.4 else 5.6, if zad then 5 else 3.6)
		P.kvadr(d, "Paw", CERVENA, 3.4, 1, z, 2.5, 5, 2.7)
		P.kvadr(d, "Paw", ORANZ, 3.4, 0, z - 0.6, 3, 1.6, 4)
		P.kvadr(d, "Toe", KREM, 2.7, 0.12, z - 2.7, 1, 1, 0.9)
		P.kvadr(d, "Toe", KREM, 4.1, 0.12, z - 2.7, 1, 1, 0.9)
	end
	-- Mala blanita kridla odtazena od tela: kost a dva dily blany
	P.pero(d, "Wing", 3.2, 12.6, 3, { 24, 10, -56 }, 1.9, 1.9, { { 5, TMAVA }, { 4.4, CERVENA }, { 1.8, KREM2 } })
	P.pero(d, "Wing", 5, 13.4, 3.6, { 24, 30, -76 }, 3.6, 0.9, { { 3.6, CERVENA }, { 3.2, ORANZ } })
	P.pero(d, "Wing", 4.4, 12.2, 4.1, { 24, 44, -100 }, 3.4, 0.9, { { 3.6, OHEN }, { 3, SVETLA } })
	-- Tvare, usni ploutvicky, ruzky
	P.kvadr(d, "Cheek", KREM, 4.1, 16.8, -9.6, 2.6, 2.4, 4.4)
	P.kvadr(d, "Cheek", OHEN, 4.9, 19.4, -6.2, 1, 3, 3.2)
	P.pero(d, "Ear", 4.6, 18.8, -5.6, { 40, 72, 0 }, 1.2, 2.6, { { 3.2, CERVENA }, { 2, TMAVA } })
	retez(d, "Horn", 3, 23.6, -6.4, 2.2, 2.2, 0.2, { { 2.6, KOST, 20, 44, 0 }, { 2.4, KREM2, 18, 30, 0 }, { 2, KREM, 14, 10, 0 } })
	P.zrcadlit(d)

	-- Telo uzsi nez hlava, za hrudi se zuzuje
	P.kvadr(d, "Body", ORANZ, 0, 6.2, 2, 6.4, 6.6, 12.6)
	P.kvadr(d, "Belly", ORANZ, 0, 6, -2.4, 7.8, 7.4, 5.4)
	P.kvadr(d, "Belly", OHEN, 0, 7, 6.6, 7.4, 5, 4.6)
	for i, v in { { 6.2, 4.4 }, { 8, 5.4 }, { 9.8, 5 } } do
		P.kvadr(d, "Chest", if i % 2 == 0 then KREM else KREM2, 0, v[1], -4.9 - i * 0.2, v[2], 2, 1.2)
	end
	-- Krk
	P.pero(d, "Nape", 0, 11, -2.6, { 0, -30, 0 }, 4.8, 5, { { 7.4, OHEN } })
	P.kvadr(d, "Nape", KREM, 0, 11.6, -5.9, 3.6, 2.4, 1.2, { 0, -30, 0 })
	P.kvadr(d, "Nape", KREM2, 0, 13.6, -7, 3.4, 2.6, 1.2, { 0, -30, 0 })
	-- Hlava
	P.kvadr(d, "Head", SVETLA, 0, 16.8, -7.8, 10, 7, 7.8)
	P.kvadr(d, "Cheek", SVETLA, 0, 17.1, -7.8, 9.1, 6.4, 8.8)
	P.kvadr(d, "Crown", ORANZ, 0, 23.2, -7.4, 7.8, 1.2, 6.4)
	P.oci(d, 3.3, 18.6, -12.3, 2.2, 3.3, 1.1)
	P.kvadr(d, "Snout", ZLATE, 0, 17.8, -13.4, 4.6, 2.3, 3.4)
	P.kvadr(d, "Snout", ORANZ, 0, 19.7, -13.2, 3, 1, 2.8)
	P.kvadr(d, "Snout", VINOVA, 1.3, 18.9, -15.1, 0.8, 0.7, 0.4)
	P.kvadr(d, "Snout", VINOVA, -1.3, 18.9, -15.1, 0.8, 0.7, 0.4)
	P.kvadr(d, "Beak", KREM, 0, 16.6, -13.2, 4, 1.4, 2.8)
	-- Plamenny hreben: od cela pres zatylek po zada
	P.pero(d, "Crest", 0, 23.4, -9.4, { 0, 24, 0 }, 2.4, 2.8, { { 2.6, CERVENA }, { 2.2, OHEN }, { 1.6, ZLUTA } }, 0.2)
	P.pero(d, "Crest", 0, 22.8, -6, { 0, 46, 0 }, 2.6, 2.8, { { 3.4, CERVENA }, { 2.8, OHEN }, { 2, ZLUTA } }, 0.2)
	P.pero(d, "Nape", 0, 19.4, -4.6, { 0, 64, 0 }, 2.2, 2.6, { { 2.6, TMAVA }, { 2, OHEN } }, 0.2)
	P.pero(d, "Spine", 0, 12.2, 1.2, { 0, 50, 0 }, 2, 2.4, { { 2.2, CERVENA }, { 1.6, ORANZ } }, 0.2)
	P.pero(d, "Spine", 0, 12, 5, { 0, 54, 0 }, 1.9, 2.2, { { 2, TMAVA }, { 1.4, ORANZ } }, 0.2)
	-- Ocas daleko od tela, na konci plamen
	local x, y, z = retez(d, "Tail", 0, 10, 7.4, 3.8, 3.8, 0.12, { { 4.6, ORANZ, -14, 108, 0 }, { 4.4, OHEN, -28, 98, 0 }, { 4, CERVENA, -40, 66, 0 } })
	P.pero(d, "Tail", x, y - 0.6, z, { -40, 14, 0 }, 3, 3, { { 2.4, OHEN }, { 2.2, SVETLA }, { 1.6, ZLUTA } }, 0.24)
	P.pero(d, "Tail", x, y - 0.8, z, { -40, 66, 0 }, 2, 2.2, { { 2, CERVENA }, { 1.6, ORANZ } }, 0.2)
	return P.hotovo(d, 29, 15.6)
end

-- Hlava dospeleho draka: hranata lebka, dlouhy cumak, tmave sikme oboci. y, z = stred spodku lebky
local function hlavaDraka(d: P.Dily, y: number, z: number)
	local tvar = z - 4.6
	local od = #d + 1
	P.kvadr(d, "Cheek", ORANZ, 4.6, y - 0.6, z - 0.4, 1.8, 4.4, 6)
	P.kvadr(d, "Cheek", KREM, 3.8, y - 1.2, z - 2.4, 2.6, 2.6, 4.6)
	-- Ostny za celisti
	P.pero(d, "Ear", 4.8, y + 0.8, z + 1.8, { 32, 82, 0 }, 1.5, 2.4, { { 3.6, CERVENA }, { 2.4, TMAVA } })
	P.pero(d, "Ear", 4.8, y + 3.8, z + 1.8, { 34, 66, 0 }, 1.5, 2.4, { { 4.4, OHEN }, { 2.8, CERVENA } })
	P.kvadr(d, "Brow", UHEL, 3.4, y + 4.9, tvar - 0.6, 5, 1.4, 1.8, { -8, 0, 23 })
	P.kvadr(d, "Brow", OHEN, 3.7, y + 6.1, tvar + 0.7, 5.4, 1.9, 3.2, { -10, 0, 25 })
	P.kvadr(d, "Snout", UHEL, 1.5, y + 2.7, tvar - 6.05, 0.9, 0.8, 0.6, { 0, 8, 0 })
	P.kvadr(d, "Snout", KREM, 1.8, y - 0.2, tvar - 5.4, 0.8, 1.4, 0.8)
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", SVETLA, 0, y, z, 9.4, 7.4, 9)
	P.kvadr(d, "Crown", SVETLA, 0, y + 6, z - 1.4, 5, 1.9, 7.4, { 0, 6, 0 })
	P.oci(d, 3.4, y + 2.2, tvar - 0.1, 2.3, 2.7, 0.9)
	P.rada(d, "Nape", ORANZ, { pocet = 3, y = y + 3, z = z + 4.6, sirka = 2.9, vyska = 3.8, tloustka = 1.2, zvednuti = 0.7, dozadu = 0.1, sklon = 9 })
	P.rada(d, "Nape", CERVENA, { pocet = 3, y = y - 0.4, z = z + 4.4, sirka = 2.7, vyska = 4.2, tloustka = 1.2, zvednuti = 0.7, dozadu = 0.1, sklon = 9 })
	P.kvadr(d, "Snout", ZLATE, 0, y + 0.9, tvar - 2.8, 5, 2.8, 6.4, { 0, 8, 0 })
	P.kvadr(d, "Snout", ORANZ, 0, y + 3.2, tvar - 1.6, 3, 1.2, 5, { 0, 12, 0 })
	P.kvadr(d, "Beak", KREM, 0, y - 1.2, tvar - 2.2, 4.4, 1.6, 5.4, { 0, 4, 0 })
end

-- Krk z clanku: jadro, kremove platy vpredu, supina po stranach
local function krkDraka(d: P.Dily, y: number, z: number, sirka: number, clanky: { { number } })
	for i, c in clanky do
		local delka, rx = c[1], c[2]
		local uhly = { 0, rx, 0 }
		local w = sirka * (1 - 0.09 * (i - 1))
		local function kus(jmeno: string, rgb: number, x: number, nahoru: number, vpred: number, sx: number, sy: number, sz: number, naklon: number)
			local ox, oy, oz = P.smer(uhly, x, nahoru, vpred)
			table.insert(d, { jmeno = jmeno, rgb = rgb, x = ox, y = y + oy, z = z + oz, sx = sx, sy = sy, sz = sz, ry = 0, rx = rx + naklon, rz = 0 })
		end
		kus("Nape", if i % 2 == 0 then ORANZ else OHEN, 0, delka / 2, 0, w, delka + 1.6, w, 0)
		kus("Nape", KREM, 0, delka * 0.24, -w * 0.52, w * 0.66, delka * 0.56, 1.5, -7)
		kus("Nape", KREM2, 0, delka * 0.72, -w * 0.5, w * 0.6, delka * 0.56, 1.5, -7)
		for _, s in { -1, 1 } do
			kus("Nape", if i % 2 == 0 then CERVENA else ORANZ, s * w * 0.5, delka * 0.5, w * 0.12, 1.1, delka * 0.72, w * 0.56, 6)
		end
		local _, oy, oz = P.smer(uhly, 0, delka, 0)
		y, z = y + oy, z + oz
	end
end

-- Noha draka: stehno po boku trupu, dlouha holen, chodidlo a tri drapy. s = tloustka, v = vyska bricha nad zemi,
-- supiny = misto jednoho platu na stehne tri rady (velky Max je videt zblizka)
local function noha(d: P.Dily, x: number, z: number, s: number, v: number, zadni: boolean, supiny: boolean?)
	local plat, hloubka, sklon = 3.6 * s, (if zadni then 4.8 else 4) * s, if zadni then -18 else 10
	if supiny then
		for i = 0, 2 do
			P.kvadr(d, "Paw", if i == 1 then ORANZ else CERVENA, x + (0.5 + i * 0.12) * s, v * (0.86 + i * 0.16), z + (if zadni then 0.7 - i * 0.7 else i * 0.35 - 0.5) * s,
				plat, v * 0.21, hloubka * (0.86 + i * 0.12), { 0, sklon, 7 })
		end
	else
		P.kvadr(d, "Paw", CERVENA, x + 0.6 * s, v * 0.93, z - (if zadni then 0.8 * s else 0), plat, v * 0.42, hloubka, { 0, sklon, 0 })
	end
	if zadni then
		P.kvadr(d, "Paw", OHEN, x, v * 0.8, z - 0.6 * s, 4 * s, v * 0.7, 7 * s, { 0, -18, 0 })
		P.kvadr(d, "Paw", CERVENA, x, v * 0.42, z + 0.6 * s, 3.3 * s, v * 0.56, 4 * s, { 0, 26, 0 })
		P.kvadr(d, "Paw", TMAVA, x, v * 0.05, z + 1.5 * s, 2.8 * s, v * 0.52, 2.9 * s, { 0, -10, 0 })
		z += 1.4 * s
	else
		P.kvadr(d, "Paw", OHEN, x, v * 0.8, z, 4 * s, v * 0.62, 5.6 * s, { 0, 10, 0 })
		P.kvadr(d, "Paw", CERVENA, x, v * 0.42, z + 0.3 * s, 3.2 * s, v * 0.5, 3.6 * s, { 0, 8, 0 })
		P.kvadr(d, "Paw", TMAVA, x, v * 0.05, z + 0.2 * s, 2.8 * s, v * 0.5, 2.9 * s, { 0, -4, 0 })
	end
	P.kvadr(d, "Paw", CERVENA, x, 0, z - 0.6 * s, 3.7 * s, 1.8 * s, 4.6 * s)
	P.kvadr(d, "Paw", OHEN, x, 0.16, z - 2.9 * s, 3.3 * s, 1.3 * s, 2 * s)
	for i = -1, 1 do
		P.kvadr(d, "Toe", KREM, x + i * 1.3 * s, 0.08, z - (4.2 - math.abs(i) * 0.4) * s, 0.95 * s, s, 1.7 * s, { -i * 8, 0, 0 })
	end
end

local function drak(): P.Dily
	local d: P.Dily = {}
	noha(d, 5, -7.4, 1, 14.6, false)
	noha(d, 4.8, 10, 1, 14.6, true)
	-- Napul slozene kridlo odtazene od tela: kost k zapesti a vejir blany dozadu
	retez(d, "Wing", 3.6, 22, -4, 2.6, 3, 0.05, { { 8, TMAVA, 0, 26, -44 }, { 8, VINOVA, 0, -12, -26 } })
	P.pero(d, "Wing", 12.4, 33.6, -2.2, { 0, -20, -8 }, 1.4, 1.6, { { 3, KREM } })
	for i = 0, 4 do
		local delka = 22 - i * 1.9
		P.pero(d, "Wing", 12.4 - i * 0.7, 33.4 - i * 0.9, -1.6, { 8 - i * 3, 82 + i * 12, 0 }, 1, 4.6, {
			{ delka * 0.42, TMAVA }, { delka * 0.36, if i % 2 == 0 then CERVENA else OHEN }, { delka * 0.22 - (i % 2) * 1.4, if i % 2 == 0 then ORANZ else SVETLA },
		}, 0.02)
	end
	for i = 0, 2 do
		P.pero(d, "Wing", 12.9 - i * 0.7, 33.6, -1.8, { 9.6 - i * 5, 76 + i * 22, 0 }, 1.5, 1.4, { { 22 - i * 3, VINOVA }, { 2.6, KREM2 } }, 0.12)
	end
	-- Supiny na boku
	bok(d, "Belly", { OHEN, ORANZ }, 3.8, 18, -1.4, 2.9, 4, 4.2, 8)
	P.kvadr(d, "Ruff", ORANZ, 4.3, 20, -8.4, 2.8, 4.4, 5.4, { 8, -10, 14 })
	P.zrcadlit(d)

	-- Dlouhe telo: hluboka hrud, uzky pas
	P.kvadr(d, "Body", OHEN, 0, 15.6, 1.4, 6.6, 7.6, 23)
	P.kvadr(d, "Belly", ORANZ, 0, 14.6, -7.4, 8, 9.6, 8)
	P.kvadr(d, "Belly", ORANZ, 0, 15.6, 9.6, 7, 7.8, 7)
	P.kvadr(d, "Belly", KREM2, 0, 14.8, 1.4, 4.4, 1.6, 13)
	for i, v in { { 14.2, 4.2 }, { 16.2, 5.4 }, { 18.4, 5.8 }, { 20.8, 5.2 } } do
		P.kvadr(d, "Chest", if i % 2 == 0 then KREM else KREM2, 0, v[1], -11 - i * 0.6, v[2], 3, 1.8, { 0, -8, 0 })
	end
	krkDraka(d, 20.6, -9, 6.2, { { 6.6, -44 }, { 6.4, -28 }, { 5.8, -8 } })
	-- Hreben po krku a zadech
	for _, v in { { 24.6, -9.6, 46 }, { 30, -13.4, 58 }, { 35, -14.8, 66 } } do
		P.pero(d, "Crest", 0, v[1], v[2], { 0, v[3], 0 }, 1.9, 2.6, { { 2.8, TMAVA }, { 2.2, OHEN }, { 1.4, SVETLA } }, 0.18)
	end
	P.rada(d, "Spine", CERVENA, { pocet = 2, y = 16.6, z = 13.2, sirka = 3, vyska = 4.4, tloustka = 1.4, zvednuti = 0.8, dozadu = 0.2, sklon = 10 })
	for i, z in { 0, 4.2, 8.4 } do
		P.pero(d, "Spine", 0, 22.4, z, { 0, 56, 0 }, 1.9, 2.6, { { 2.8 - i * 0.2, TMAVA }, { 2.2 - i * 0.2, ORANZ } }, 0.2)
	end
	-- Hlava s rohy sklonenymi dozadu
	local hlava = #d + 1
	retez(d, "Horn", 3.2, 44, -18.2, 2.5, 2.5, 0.13, { { 4, KOST, 22, 74, 0 }, { 3.8, KREM2, 20, 62, 0 }, { 3.4, KREM, 16, 46, 0 }, { 2.6, 0xFFF9E8, 10, 26, 0 } })
	P.zrcadlit(d, hlava)
	hlavaDraka(d, 37.4, -20.4)
	P.pero(d, "Crest", 0, 44.2, -21, { 0, 54, 0 }, 2.4, 2.6, { { 3.4, CERVENA }, { 2.8, OHEN }, { 2, ZLUTA } }, 0.18)
	P.pero(d, "Crest", 0, 43, -17.6, { 0, 66, 0 }, 2.4, 2.6, { { 3.4, TMAVA }, { 2.8, OHEN }, { 2, SVETLA } }, 0.18)
	-- Dlouhy ocas daleko za telem
	local x, y, z = retez(d, "Tail", 0, 19.6, 11.6, 5.4, 5.2, 0.11, { { 6.4, OHEN, -10, 108, 0 }, { 6.4, ORANZ, -20, 110, 0 }, { 6, OHEN, -32, 100, 0 }, { 5.4, CERVENA, -44, 80, 0 }, { 4.6, TMAVA, -52, 54, 0 } }, TMAVA)
	P.pero(d, "Tail", x, y - 0.6, z, { -52, 16, 0 }, 3.4, 3.4, { { 3.2, OHEN }, { 3, ORANZ }, { 2.2, ZLUTA } }, 0.22)
	P.pero(d, "Tail", x, y - 1, z, { -52, 68, 0 }, 2.4, 2.6, { { 3, OHEN }, { 2.4, SVETLA } }, 0.2)
	return P.hotovo(d, 52, 20)
end

local function vladce(): P.Dily
	local d: P.Dily = {}
	noha(d, 10.4, -13, 1.75, 28, false, true)
	noha(d, 9.4, 19, 1.7, 28, true, true)

	-- Kridlo v rovine: pazni kosti do strany, pet prstu ze zapesti, blana mezi nimi je vykrojena a na koncich zari.
	-- Cele se pak natoci dozadu.
	local kridlo = #d + 1
	local zx, zy = retez(d, "Wing", 5, 42, -4, 6, 5.2, 0.07, { { 12.4, TMAVA, 0, 0, -76 }, { 12.4, VINOVA, 0, 0, -58 } })
	local prsty = { { -46, 33 }, { -72, 29 }, { -98, 28 }, { -125, 26 }, { -152, 24 } }
	for i, v in prsty do
		local rz, delka = v[1], v[2]
		-- Blana pod prstem dosahne skoro na jeho konec, mezi prsty je kratsi a sirsi
		P.pero(d, "Wing", zx, zy, -3 + i * 0.5, { 0, 0, rz - 4 }, 7, 0.9, { { delka * 0.42, TMAVA }, { delka * 0.3, CERVENA }, { delka * 0.18, OHEN } }, -0.05)
		if i < 5 then
			local stred = delka * 0.69
			P.pero(d, "Wing", zx, zy, -2.75 + i * 0.5, { 0, 0, rz - 16 }, 8.4, 0.9, { { stred * 0.48, VINOVA }, { stred * 0.3, TMAVA }, { stred * 0.22, ORANZ } }, -0.08)
		end
		if i == 1 then
			retez(d, "Wing", zx, zy, -4.2, 5.2, 4.4, 0.12, { { 9, VINOVA, 0, 0, rz + 12 }, { 8.6, TMAVA, 0, 0, rz - 10 }, { 8, VINOVA, 0, 0, rz + 10 }, { 6, TMAVA, 0, 0, rz - 10 }, { 4.6, ZAR, 0, 0, rz, true } })
		else
			P.pero(d, "Wing", zx, zy, -3.8 + i * 0.3, { 0, 0, rz }, 1.9, 2.2, { { delka - 4, VINOVA }, { 5, ZAR, true } }, 0.06)
		end
	end
	P.pero(d, "Wing", zx - 0.6, zy, -5, { 0, 0, 6 }, 3.2, 3.2, { { 7.4, KREM } })
	-- Blana u tela
	for i = 0, 2 do
		P.pero(d, "Wing", 9.4 + i * 6, 43 + i * 3.4, i * 0.4, { 0, 0, -178 + i * 5 }, 7.8, 0.9, { { 7 + i * 4, TMAVA }, { 4 + i, if i == 1 then ORANZ else OHEN } }, 0.02)
	end
	P.pootocit(d, kridlo, 5, -4, -20)

	bok(d, "Belly", { OHEN, ORANZ }, 6.4, 33, 0, 4.8, 3, 7, 8)
	-- Ramena: platy pres sebe
	P.kvadr(d, "Ruff", OHEN, 8.8, 35, -13.4, 4.6, 6, 9.4, { 6, 0, 12 })
	P.kvadr(d, "Ruff", ORANZ, 7.4, 39, -12.8, 5, 4.6, 9, { 6, 0, -12 })
	P.kvadr(d, "Ruff", ORANZ, 6.4, 28.4, -21, 4.4, 6, 3, { -14, -6, 4 })
	P.kvadr(d, "Ruff", OHEN, 6.4, 33.6, -21.9, 4.8, 6.4, 3, { -17, -4, 4 })
	P.zrcadlit(d)

	-- Dlouhe telo: mohutna hrud, uzky pas, silny zad
	P.kvadr(d, "Body", OHEN, 0, 30.6, 4, 11.4, 12.4, 38)
	P.kvadr(d, "Belly", ORANZ, 0, 27.4, -13, 16, 16.6, 14)
	P.kvadr(d, "Belly", OHEN, 0, 29, -13.4, 14, 17, 13)
	P.kvadr(d, "Belly", ORANZ, 0, 30, 18.4, 12.6, 12.6, 11)
	P.kvadr(d, "Belly", KREM2, 0, 29.4, 4, 7, 2.4, 20)
	for i, v in { { 26.6, 7 }, { 29.4, 9 }, { 33.4, 10.4 }, { 37.6, 9.6 } } do
		P.kvadr(d, "Chest", if i % 2 == 0 then KREM else KREM2, 0, v[1], -19 - i * 0.95, v[2], 5.4, 3, { 0, -8, 0 })
	end
	-- Krk vztyceny dopredu
	krkDraka(d, 41, -16.6, 10, { { 10, -46 }, { 10, -28 }, { 9, -6 } })
	-- Plamenna hriva vlaje po krku dozadu
	for i, v in { { 47.6, -18.4, 58 }, { 55.6, -23.6, 68 }, { 63, -26, 74 } } do
		P.pero(d, "Crest", 0, v[1], v[2], { 0, v[3], 0 }, 3.6, 4.4, { { 5.4, CERVENA }, { 4.6, OHEN }, { 3.4, SVETLA }, { 2.4, ZAR, true } }, 0.16, if i == 2 then 1.3 else nil)
		for _, s in { -1, 1 } do
			P.pero(d, "Crest", s * 2.4, v[1] - 1, v[2], { s * 22, v[3] + 12, 0 }, 3, 3.8, { { 5.6, TMAVA }, { 4, if i == 2 then ORANZ else CERVENA } }, 0.2)
		end
	end
	for i, z in { 1, 8, 15 } do
		P.pero(d, "Spine", 0, 42.4 - i * 0.4, z, { 0, 56, 0 }, 3.4, 4.6, { { 5.4 - i * 0.4, TMAVA }, { 4.4 - i * 0.4, ORANZ } }, 0.24)
	end
	local hlava = #d + 1
	-- Velke rohy dozadu, u spicky zari
	retez(d, "Horn", 3.4, 73.6, -33.4, 3.4, 3.4, 0.13, { { 5, KOST, 32, 78, 0 }, { 5.4, KREM2, 30, 68, 0 }, { 5, KREM, 24, 54, 0 }, { 4, 0xFFF9E8, 16, 46, 0 }, { 2.6, ZAR, 8, 32, 0, true } })
	P.zrcadlit(d, hlava)
	hlavaDraka(d, 67, -35.6)
	P.pero(d, "Crest", 0, 73.8, -36, { 0, 52, 0 }, 3, 3.2, { { 4, CERVENA }, { 3.8, OHEN }, { 3, SVETLA }, { 2, ZAR, true } }, 0.15, 1)
	P.pero(d, "Crest", 1.8, 73, -32.6, { 10, 66, 0 }, 2.6, 2.8, { { 4.4, TMAVA }, { 3.6, OHEN } }, 0.2)
	P.pero(d, "Crest", -1.8, 73, -32.6, { -10, 66, 0 }, 2.6, 2.8, { { 4.4, TMAVA }, { 3.6, OHEN } }, 0.2)
	P.zvetsit(d, hlava, 0, 67, -33, 1.45)
	-- Mohutny ocas daleko za telem, s hrebenem a plamenem
	local x, y, z = retez(d, "Tail", 0, 37.4, 21, 9, 8.6, 0.1, { { 10, OHEN, -10, 112, 0 }, { 9.8, ORANZ, -22, 114, 0 }, { 8.6, OHEN, -36, 104, 0 }, { 8, CERVENA, -52, 84, 0 }, { 7, TMAVA, -64, 52, 0 } }, TMAVA)
	P.pero(d, "Tail", x, y - 1, z, { -60, 12, 0 }, 5.4, 5.4, { { 5, OHEN }, { 4.6, ORANZ }, { 3.6, ZLUTA }, { 2.6, ZAR, true } }, 0.17, 1.4)
	P.pero(d, "Tail", x, y - 1.6, z, { -60, 62, 0 }, 4, 4.2, { { 5, OHEN }, { 4, SVETLA }, { 2.4, ZAR, true } }, 0.18)
	return P.hotovo(d, 88, 19.3)
end

local PODOBY = { drace, mlady, drak, vladce }

function PetiCindrake.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiCindrake
