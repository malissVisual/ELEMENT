--!strict
-- Voltail, bleskovy tvor (ohen + vzduch) ve stylu predlohy autora (24. 12.): 1 usate kote s jiskrou, 2 mlade s ocasem
-- ve tvaru blesku, 3 stihla rychla selma, 4 vladce bourky s klikatymi kridly a obrim ocasem. Znak druhu je klikaty blesk.
local P = require(script.Parent.PetiStavba)

local PetiVoltail = {}

local KREM, KREM2 = 0xFFF4D6, 0xF6DDA0
local SVETLA, ZLUTA, MED, ORANZ, OHEN = 0xFFE578, 0xFFD02E, 0xFFB422, 0xFF9620, 0xEC7414
local FIALOVA, TMAVA, NOC = 0x523091, 0x38205F, 0x251342
local ZAR = 0xFFF64A

-- Klikaty blesk v jedne rovine z clanku { delka, odchylka, barva, sviti, mezera }. Rovinu urcuje ry (0 = do stran,
-- -90 = dozadu), smer rz (0 nahoru, -90 do strany nebo dozadu). Odchylka clanku se pricte k rz.
-- okraj = barva obrysu: tenci a sirsi blesk uvnitr, z obou stran vykukuje kolem hran (krome svitici spicky)
-- lesk = barva svetleho pruhu na dlouhych clancich
local function klikatka(d: P.Dily, jmeno: string, x: number, y: number, z: number, ry: number, rz: number, sirka: number, tloustka: number, zuzeni: number, clanky: { { any } }, okraj: number?, lesk: number?)
	for i, c in clanky do
		local delka = c[1] :: number
		local uhly = { ry, 0, rz + (c[2] :: number) }
		local w = sirka * (1 - zuzeni * (i - 1))
		local presah = if i < #clanky then w * 0.36 else 0
		if c[5] then -- odletujici jiskra
			local mx, my, mz = P.smer(uhly, 0, c[5] :: number, 0)
			x, y, z = x + mx, y + my, z + mz
		elseif clanky[i + 1] and clanky[i + 1][5] then
			presah = 0
		end
		local ox, oy, oz = P.smer(uhly, 0, (delka + presah) / 2, 0)
		table.insert(d, {
			jmeno = jmeno, rgb = c[3] :: number, x = x + ox, y = y + oy, z = z + oz,
			sx = w, sy = delka + presah, sz = tloustka * (1 - zuzeni * (i - 1)) + (i % 2) * 0.55 + (if c[4] then 1.3 else 0), ry = ry, rx = 0, rz = uhly[3], sviti = c[4] :: boolean?,
		})
		if okraj and not c[4] then
			local ven = sirka * 0.3
			table.insert(d, {
				jmeno = jmeno, rgb = okraj, x = x + ox, y = y + oy, z = z + oz,
				sx = w + ven, sy = delka + presah + ven, sz = tloustka * 0.4 + (i % 2) * 0.3, ry = ry, rx = 0, rz = uhly[3],
			})
		end
		if lesk and i <= 3 and i % 2 == 1 then
			local lx, ly, lz = P.smer(uhly, w * 0.12, delka * 0.46, 0)
			table.insert(d, {
				jmeno = jmeno, rgb = lesk, x = x + lx, y = y + ly, z = z + lz,
				sx = w * 0.42, sy = delka * 0.62, sz = tloustka * (1 - zuzeni * (i - 1)) + 1.3, ry = ry, rx = 0, rz = uhly[3],
			})
		end
		local kx, ky, kz = P.smer(uhly, 0, delka, 0)
		x, y, z = x + kx, y + ky, z + kz
	end
end

-- Dlouhe ucho: siroky koren, telo a tmava spicka, vpredu fialova dutina. Jen prava strana.
local function ucho(d: P.Dily, x: number, y: number, z: number, uhly: P.Uhly, sirka: number, delka: number)
	P.pero(d, "Ear", x, y, z, uhly, sirka, sirka * 0.6, { { delka * 0.4, ZLUTA }, { delka * 0.32, MED }, { delka * 0.28, TMAVA } }, 0.24)
	local ox, oy, oz = P.smer(uhly, 0, delka * 0.06, -sirka * 0.32)
	P.pero(d, "Ear", x + ox, y + oy, z + oz, uhly, sirka * 0.5, sirka * 0.2, { { delka * 0.56, FIALOVA } })
end

local function kote(): P.Dily
	local d: P.Dily = {}
	for _, z in { -2.6, 3.4 } do
		P.kvadr(d, "Paw", FIALOVA, 2.8, 0.6, z, 2.6, 4, 2.6)
		P.kvadr(d, "Paw", TMAVA, 2.8, 0, z - 0.4, 3.1, 1.4, 3.4)
		P.kvadr(d, "Toe", KREM, 2.8, 0.1, z - 2.1, 1.9, 0.8, 0.6)
	end
	-- Pahylky kridel s tmavym koncem
	P.pero(d, "Wing", 4.2, 6.2, 1.4, { 30, 58, 0 }, 1.4, 2.8, { { 2.6, MED }, { 1.8, TMAVA } })
	-- Tvare: krem u cumaku, oranzova chmyri pres roh
	P.kvadr(d, "Cheek", KREM, 5.1, 7.8, -3.8, 3, 2, 4.4)
	P.kvadr(d, "Cheek", ORANZ, 6.4, 8.6, -0.6, 1.4, 2.6, 2.8)
	P.kvadr(d, "Cheek", OHEN, 6.8, 8.2, 1.6, 1.2, 1.8, 2)
	ucho(d, 4.2, 14.4, -0.2, { 0, 0, -18 }, 3.8, 6)
	P.zrcadlit(d)

	P.kvadr(d, "Body", ZLUTA, 0, 2.8, 0.6, 8, 5.6, 9.4)
	P.kvadr(d, "Belly", MED, 0, 3.4, 0.8, 8.8, 3.6, 7.8)
	P.kvadr(d, "Chest", KREM, 0, 5, -4.4, 5.4, 2.4, 0.9)
	P.kvadr(d, "Chest", KREM2, 0, 3.5, -4.3, 3.4, 1.8, 0.9)
	P.kvadr(d, "Head", ZLUTA, 0, 7.6, -1.2, 13, 7, 9.4)
	P.kvadr(d, "Cheek", ZLUTA, 0, 7.9, -1.2, 11.8, 6.5, 10.6)
	P.kvadr(d, "Crown", SVETLA, 0, 13.8, -1.2, 11.4, 1.5, 9)
	P.oci(d, 4.1, 9.2, -6.7, 2.9, 3.9, 1.5)
	P.kvadr(d, "Snout", KREM, 0, 8, -7, 3.8, 1.8, 1.8)
	P.kvadr(d, "Nose", NOC, 0, 9.3, -7.6, 1.5, 1, 1)
	P.kvadr(d, "Beak", KREM2, 0, 7.4, -6.6, 2.6, 0.9, 1.4)
	-- Blesk na temeni (Tuft, na Crown sedi skorapka pri lihnuti)
	klikatka(d, "Tuft", -0.6, 14.6, -2.6, 0, 0, 2.2, 2, 0.12, { { 2.2, -30, ORANZ }, { 1.5, 62, ORANZ }, { 2.6, -30, ZLUTA } })
	P.kvadr(d, "Tuft", OHEN, 0, 14.4, 1.4, 2.4, 1.6, 2.4)
	P.kvadr(d, "Nape", ORANZ, 0, 10.4, 4, 2.6, 3, 1.4)
	P.kvadr(d, "Spine", OHEN, 0, 7.6, 4.4, 2.2, 1.6, 2.4)
	-- Klikaty ocasek vykukuje do strany
	klikatka(d, "Tail", -1, 4.6, 5.4, -168, -62, 2.6, 2, 0.07, { { 4, -16, MED }, { 1.8, 66, ORANZ }, { 3.8, -16, ORANZ }, { 1.6, 66, FIALOVA }, { 2.6, -4, TMAVA } })
	return P.hotovo(d, 20.4, 14.7)
end

local function mlade(): P.Dily
	local d: P.Dily = {}
	for _, z in { -3.4, 6.8 } do
		local zad = z > 0
		P.kvadr(d, "Paw", if zad then MED else ZLUTA, 2.9, 6, z - (if zad then 0.4 else 0), 2.6, 5.4, if zad then 4.8 else 3.4)
		P.kvadr(d, "Paw", FIALOVA, 2.9, 1, z, 2.2, 6, 2.4)
		P.kvadr(d, "Paw", TMAVA, 2.9, 0, z - 0.5, 2.7, 1.5, 3.6)
		P.kvadr(d, "Toe", KREM, 2.3, 0.12, z - 2.4, 0.8, 0.8, 0.8)
		P.kvadr(d, "Toe", KREM, 3.5, 0.12, z - 2.4, 0.8, 0.8, 0.8)
	end
	-- Kridelka od tela, konce tmave
	P.pero(d, "Wing", 2.8, 13, 0.6, { 30, 34, -52 }, 3, 1.4, { { 4.6, ZLUTA }, { 3, MED }, { 2.6, TMAVA } }, 0.14)
	P.pero(d, "Wing", 2.8, 12.2, 1.6, { 30, 56, -72 }, 2.8, 1.3, { { 4, MED }, { 2.4, ORANZ }, { 2.2, FIALOVA } }, 0.14)
	-- Hlava: chmyri na tvarich a usi
	P.kvadr(d, "Cheek", KREM, 3.9, 17.4, -9.6, 2.4, 2, 3.6)
	P.pero(d, "Cheek", 4.3, 18.6, -7.4, { 46, 82, 0 }, 1.6, 2.4, { { 3, ORANZ }, { 2, OHEN } }, 0.2)
	ucho(d, 3, 23.4, -6.6, { -6, 12, -20 }, 3.3, 8)
	P.zrcadlit(d)

	P.kvadr(d, "Body", ZLUTA, 0, 7.4, 1.6, 5.4, 5.8, 12.6)
	P.kvadr(d, "Belly", ZLUTA, 0, 7, -2.8, 6.6, 6.8, 5)
	P.kvadr(d, "Belly", MED, 0, 8, 6.2, 6.2, 4.8, 4.6)
	P.pero(d, "Nape", 0, 11.6, -2.8, { 0, -32, 0 }, 4.6, 4.8, { { 7.4, MED } })
	-- Naprsenka do spicky
	P.kvadr(d, "Chest", KREM2, 0, 7.6, -5.4, 2.2, 2.4, 1.2)
	P.rada(d, "Chest", KREM, { pocet = 3, y = 9.2, z = -5.9, sirka = 1.8, vyska = 2.8, tloustka = 1.2, zvednuti = 0.7, dozadu = 0.25, sklon = 6 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 11.6, z = -6.6, sirka = 1.7, vyska = 3, tloustka = 1.2, zvednuti = 0.5, dozadu = 0.2, sklon = 0 })
	P.kvadr(d, "Head", ZLUTA, 0, 17, -7.8, 9.6, 6.6, 7.2)
	P.kvadr(d, "Cheek", ZLUTA, 0, 17.3, -7.8, 8.7, 6, 8.2)
	P.kvadr(d, "Crown", SVETLA, 0, 23, -7.4, 7.4, 1.2, 6)
	P.oci(d, 3.1, 18.6, -12, 2.2, 3.2, 1.1)
	P.kvadr(d, "Snout", KREM, 0, 17.5, -12.8, 3.4, 1.8, 2.4)
	P.kvadr(d, "Nose", NOC, 0, 18.8, -13.7, 1.5, 1, 1)
	P.kvadr(d, "Beak", KREM2, 0, 16.8, -12.4, 2.5, 1, 1.8)
	-- Blesk na hlave a hreben dozadu
	klikatka(d, "Crest", -0.6, 23.4, -9.2, 0, 0, 2.3, 2, 0.1, { { 2.6, -28, ORANZ }, { 1.6, 64, ORANZ }, { 3, -28, MED }, { 1.4, 40, SVETLA } })
	P.pero(d, "Crest", 0, 22.4, -5.6, { 0, 56, 0 }, 2.2, 2.6, { { 2.8, OHEN }, { 2.2, ORANZ } }, 0.24)
	P.pero(d, "Nape", 0, 18.6, -5, { 0, 66, 0 }, 2.2, 2.6, { { 2.6, ORANZ }, { 2, TMAVA } }, 0.24)
	P.pero(d, "Spine", 0, 12.6, 0.8, { 0, 58, 0 }, 1.9, 2.4, { { 2.4, OHEN }, { 1.6, TMAVA } }, 0.24)
	P.pero(d, "Spine", 0, 12.4, 4.6, { 0, 62, 0 }, 1.8, 2.2, { { 2.2, OHEN }, { 1.4, TMAVA } }, 0.24)
	-- Ocas: velky klikaty blesk dozadu a do strany
	klikatka(d, "Tail", -0.6, 10.6, 8, -150, -54, 3.6, 2.2, 0.09, { { 5.6, -20, MED }, { 2.6, 66, ORANZ }, { 5.6, -20, ZLUTA }, { 2.4, 66, FIALOVA }, { 4.6, -12, TMAVA } })
	return P.hotovo(d, 31, 15.6)
end

-- Hlava dospele selmy: uzka, kratky cumak, tmave sikme linky, chmyri na licich dozadu. y, z = stred spodku lebky
local function hlavaSelmy(d: P.Dily, y: number, z: number)
	local tvar = z - 4.2
	local od = #d + 1
	P.kvadr(d, "Cheek", KREM, 3.4, y - 0.6, z - 2, 2.8, 2.8, 4.8)
	P.pero(d, "Cheek", 4.2, y + 0.6, z - 0.6, { 26, 88, 0 }, 1.6, 2.8, { { 4.4, ORANZ }, { 2.6, TMAVA } }, 0.22)
	P.pero(d, "Cheek", 4.4, y + 3.2, z - 0.2, { 28, 78, 0 }, 1.6, 2.6, { { 4.4, MED }, { 2.6, ORANZ } }, 0.22)
	-- Linka nad okem a svetle oboci
	P.kvadr(d, "Brow", NOC, 3, y + 4.5, tvar - 0.5, 4.8, 1.3, 1.6, { -8, 0, 24 })
	P.kvadr(d, "Brow", SVETLA, 3.4, y + 5.7, tvar + 0.5, 5, 1.6, 2.6, { -10, 0, 26 })
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", ZLUTA, 0, y, z, 8.8, 7, 8.2)
	P.kvadr(d, "Crown", ZLUTA, 0, y + 5.8, z - 1, 4.6, 1.8, 6.4, { 0, 8, 0 })
	P.oci(d, 3, y + 2, tvar - 0.1, 2.3, 2.5, 0.8)
	P.kvadr(d, "Snout", KREM, 0, y + 0.2, tvar - 1.4, 4, 2.4, 3.6)
	P.kvadr(d, "Snout", MED, 0, y + 2.4, tvar - 1, 2.4, 1.2, 3.4, { 0, 12, 0 })
	P.kvadr(d, "Nose", NOC, 0, y + 1.9, tvar - 3, 1.9, 1.2, 1)
	P.kvadr(d, "Beak", KREM2, 0, y - 0.9, tvar - 0.8, 3.2, 1.4, 3)
	P.rada(d, "Nape", MED, { pocet = 3, y = y + 2.6, z = z + 4.2, sirka = 2.7, vyska = 3.8, tloustka = 1.2, zvednuti = 0.7, dozadu = 0.1, sklon = 9 })
end

-- Krk: jadro, kremove hrdlo ve dvou platech na clanek, po stranach srst cesana dozadu
local function krk(d: P.Dily, y: number, z: number, sirka: number, clanky: { { number } })
	for i, c in clanky do
		local delka, rx = c[1], c[2]
		local uhly = { 0, rx, 0 }
		local w = sirka * (1 - 0.08 * (i - 1))
		local function kus(rgb: number, nahoru: number, vpred: number, sx: number, sy: number, sz: number, naklon: number)
			local ox, oy, oz = P.smer(uhly, 0, nahoru, vpred)
			table.insert(d, { jmeno = "Nape", rgb = rgb, x = ox, y = y + oy, z = z + oz, sx = sx, sy = sy, sz = sz, ry = 0, rx = rx + naklon, rz = 0 })
		end
		kus(if i % 2 == 0 then MED else ZLUTA, delka / 2, 0, w, delka + 1.4, w * 1.05, 0)
		kus(KREM, delka * 0.26, -w * 0.55, w * 0.7, delka * 0.56, 1.5, -8)
		kus(KREM2, delka * 0.74, -w * 0.53, w * 0.62, delka * 0.56, 1.5, -8)
		for _, s in { -1, 1 } do
			for j = 0, 1 do
				local ox, oy, oz = P.smer(uhly, s * w * 0.46, delka * (0.95 - 0.5 * j), -w * 0.34)
				P.pero(d, "Nape", ox, y + oy, z + oz, { s * (12 + i * 2.4), 122 + j * 6, 0 }, w * 0.24, delka * 0.44, { { w * 0.5, if j == 0 then SVETLA else MED }, { w * 0.42, if j == 0 then MED else ORANZ } }, 0.2)
			end
		end
		local _, oy, oz = P.smer(uhly, 0, delka, 0)
		y, z = y + oy, z + oz
	end
end

-- Stihla noha: zlute stehno po boku trupu s bleskem, dlouha fialova puncocha se zubatym okrajem, tlapa.
-- s = tloustka, v = vyska bricha nad zemi
local function noha(d: P.Dily, x: number, z: number, s: number, v: number, zadni: boolean)
	if zadni then
		P.kvadr(d, "Paw", ZLUTA, x, v * 0.8, z - 0.6 * s, 3.6 * s, v * 0.62, 6.6 * s, { 0, -20, 0 })
		klikatka(d, "Paw", x + 1.8 * s, v * 1.34, z - 0.4 * s, -90, 180, 1.5 * s, 0.7 * s, 0.08, { { 2.6 * s, -28, OHEN }, { 1.7 * s, 58, OHEN }, { 3 * s, -28, OHEN } })
		P.kvadr(d, "Paw", FIALOVA, x, v * 0.42, z + 0.9 * s, 2.8 * s, v * 0.54, 3.4 * s, { 0, 32, 0 })
		P.kvadr(d, "Paw", FIALOVA, x + 0.3 * s, v * 0.82, z - 1.7 * s, 3.5 * s, v * 0.13, 1.7 * s, { 0, -20, 0 })
		P.kvadr(d, "Paw", TMAVA, x, v * 0.04, z + 2.1 * s, 2.3 * s, v * 0.54, 2.4 * s, { 0, -10, 0 })
		z += 1.9 * s
	else
		P.kvadr(d, "Paw", ZLUTA, x, v * 0.8, z, 3.4 * s, v * 0.56, 5 * s, { 0, 12, 0 })
		klikatka(d, "Paw", x + 1.7 * s, v * 1.28, z - 0.4 * s, -90, 180, 1.4 * s, 0.7 * s, 0.08, { { 2.2 * s, -28, OHEN }, { 1.5 * s, 58, OHEN }, { 2.6 * s, -28, OHEN } })
		P.kvadr(d, "Paw", FIALOVA, x, v * 0.42, z + 0.3 * s, 2.7 * s, v * 0.48, 3.1 * s, { 0, 8, 0 })
		P.kvadr(d, "Paw", FIALOVA, x + 0.2 * s, v * 0.76, z - 1.2 * s, 3.4 * s, v * 0.15, 1.5 * s, { 0, 12, 0 })
		P.kvadr(d, "Paw", TMAVA, x, v * 0.04, z + 0.2 * s, 2.3 * s, v * 0.5, 2.4 * s, { 0, -4, 0 })
	end
	P.kvadr(d, "Paw", FIALOVA, x, 0, z - 0.8 * s, 3.1 * s, 1.6 * s, 4.2 * s)
	for i = -1, 1 do
		P.kvadr(d, "Toe", KREM, x + i * s, 0.1, z - (3 - math.abs(i) * 0.3) * s, 0.7 * s, 0.8 * s, 1.2 * s, { -i * 6, 0, 0 })
	end
end

local function selma(): P.Dily
	local d: P.Dily = {}
	noha(d, 4, -8.6, 1, 16.4, false)
	noha(d, 4, 10.4, 1, 16.4, true)
	-- Kridla napul slozena, mirici dozadu od tela: dva klikate blesky s tmavym obrysem a koncem
	for i, v in { { -48, 0.92 }, { -80, 0.76 } } do
		local k = v[2]
		klikatka(d, "Wing", 3, 25 - i * 0.9, -6.6 + i * 1.9, -48 - i * 9, v[1], 4.8, 1.7, 0.09, {
			{ 9.4 * k, -20, if i == 2 then MED else ZLUTA }, { 4.8 * k, 70, ORANZ }, { 9 * k, -20, if i == 2 then ORANZ else MED }, { 4 * k, 70, FIALOVA }, { 7 * k, -16, TMAVA },
		}, TMAVA)
	end
	P.kvadr(d, "Ruff", MED, 3.9, 21, -9.2, 2.4, 4.4, 4.8, { 8, -8, 12 })
	P.zrcadlit(d)

	-- Dlouhe stihle telo: hluboka hrud, vtazeny pas
	P.kvadr(d, "Body", ZLUTA, 0, 18.4, 1, 5.6, 6.8, 22)
	P.kvadr(d, "Belly", ZLUTA, 0, 16.4, -7.6, 7, 9.8, 8)
	P.kvadr(d, "Belly", MED, 0, 18.6, 9.6, 6.2, 7, 6.6)
	P.kvadr(d, "Belly", TMAVA, 0, 17.6, 2.6, 3.8, 1.4, 11)
	P.kvadr(d, "Chest", KREM2, 0, 15.4, -11.2, 2.4, 3.6, 1.6, { 0, 8, 0 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 17.4, z = -11.9, sirka = 2.1, vyska = 3.8, tloustka = 1.6, zvednuti = 0.9, dozadu = 0.35, sklon = 9 })
	P.rada(d, "Chest", KREM2, { pocet = 3, y = 20.4, z = -13, sirka = 2.4, vyska = 4, tloustka = 1.6, zvednuti = 0.8, dozadu = 0.35, sklon = 4 })
	-- Dlouhy krk sikmo vpred
	krk(d, 22.4, -9, 5.4, { { 8, -42 }, { 8, -30 } })
	-- Hreben z ostrych per po krku a zadech
	for i, v in { { 34.4, -14.6, 60 }, { 30, -11.2, 56 }, { 25.8, -7, 54 } } do
		P.pero(d, "Crest", 0, v[1], v[2], { 0, v[3], 0 }, 2.2, 3, { { 3.8, OHEN }, { 2.8, ORANZ }, { 2.2, TMAVA } }, 0.22)
		if i < 3 then
			for _, s in { -1, 1 } do
				P.pero(d, "Crest", s * 1.8, v[1] - 1.4, v[2], { s * 24, v[3] + 14, 0 }, 1.9, 2.6, { { 3.4, MED }, { 2.4, OHEN } }, 0.24)
			end
		end
	end
	for i, z in { 0.6, 5, 9.4 } do
		P.pero(d, "Spine", 0, 24.8, z, { 0, 62, 0 }, 1.9, 2.6, { { 3 - i * 0.2, OHEN }, { 2.4 - i * 0.2, TMAVA } }, 0.24)
	end
	local hlava = #d + 1
	ucho(d, 2.8, 41.4, -19.4, { -10, 34, -22 }, 3.4, 11)
	P.zrcadlit(d, hlava)
	hlavaSelmy(d, 35, -21)
	klikatka(d, "Crest", -0.6, 41.2, -22.4, 0, 0, 2.4, 2, 0.1, { { 3, -26, ORANZ }, { 1.8, 62, ORANZ }, { 3.6, -26, MED }, { 1.6, 40, SVETLA } })
	-- Ocas: velky klikaty blesk dozadu a nahoru
	klikatka(d, "Tail", 0, 22.6, 11.4, -98, -52, 5, 2.8, 0.07, {
		{ 8, -34, MED }, { 5, 62, ORANZ }, { 10, -24, ZLUTA }, { 5, 66, ORANZ }, { 8.6, -22, MED }, { 4, 66, FIALOVA }, { 7, -18, TMAVA },
	}, TMAVA)
	return P.hotovo(d, 50, 19)
end

local function vladce(): P.Dily
	local d: P.Dily = {}
	noha(d, 9, -14, 1.75, 30, false)
	noha(d, 8, 18, 1.7, 30, true)
	-- Kridlo: tri velke blesky do strany s tmavym obrysem, konce zari. Kresli se v rovine a natoci dozadu.
	local kridlo = #d + 1
	for i, v in { { -48, 60 }, { -78, 54 }, { -112, 40 } } do
		local rz, l = v[1], v[2]
		klikatka(d, "Wing", 5, 45 - i * 2, -7 + i * 1.6, 0, rz, 9.4 - i * 0.5, 3, 0.1, {
			{ l * 0.3, -20, if i == 2 then MED else ZLUTA }, { l * 0.17, 70, ORANZ }, { l * 0.28, -20, if i == 2 then ORANZ else MED },
			{ l * 0.13, 70, OHEN }, { l * 0.19, -18, TMAVA }, { l * 0.12, -12, ZAR, true }, if i == 1 then { 3, -8, ZAR, true, 2 } else nil,
		}, TMAVA, if i == 2 then ZLUTA else SVETLA)
	end
	P.pootocit(d, kridlo, 5, -7, -24)
	-- Srst pres ramena a kycle
	for _, v in { { 10.4, 35.6, -13 }, { 9.4, 36, 15.4 } } do
		P.kvadr(d, "Paw", MED, v[1], v[2], v[3], 5.2, 6.4, 6.4, { 0, -6, 9 })
	end
	P.kvadr(d, "Ruff", MED, 7.4, 37, -14.6, 4.4, 7.4, 8.4, { 8, 0, 12 })
	P.kvadr(d, "Ruff", ZLUTA, 6.4, 42, -13, 5, 5, 8.6, { 6, 0, -14 })
	klikatka(d, "Stripe", 5.6, 38, 0, -90, -90, 3, 1.2, 0, { { 5.4, -34, OHEN }, { 5.4, 34, OHEN } })
	P.zrcadlit(d)

	-- Dlouhy hrbet, mohutna hrud, uzky pas
	P.kvadr(d, "Body", ZLUTA, 0, 34, 3, 9.8, 11, 38)
	P.kvadr(d, "Belly", ZLUTA, 0, 30, -13, 13.4, 17, 14)
	P.kvadr(d, "Belly", MED, 0, 33.6, 17.6, 11, 11.6, 11)
	P.kvadr(d, "Belly", TMAVA, 0, 32.8, 4.6, 6.6, 2.2, 19)
	P.kvadr(d, "Chest", KREM2, 0, 28.6, -19.4, 4, 6, 2.6, { 0, 8, 0 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 31.6, z = -20.6, sirka = 3.8, vyska = 6, tloustka = 2.8, zvednuti = 1.4, dozadu = 0.6, sklon = 9 })
	P.rada(d, "Chest", KREM2, { pocet = 5, y = 36, z = -21.8, sirka = 3.15, vyska = 6.2, tloustka = 2.8, zvednuti = 1.1, dozadu = 0.45, sklon = 6 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 41, z = -22.8, sirka = 3.4, vyska = 6, tloustka = 2.8, zvednuti = 1.1, dozadu = 0.45, sklon = 0 })
	-- Dlouhy krk vzhuru a vpred
	krk(d, 41.6, -14, 9.4, { { 9.4, -44 }, { 9.4, -34 }, { 9, -20 } })
	-- Bourkova hriva vlaje dozadu
	for i, v in { { 61.6, -22.4, 74 }, { 54.6, -18, 66 }, { 47.6, -12.4, 60 } } do
		P.pero(d, "Crest", 0, v[1], v[2], { 0, v[3], 0 }, 3.8, 4.8, { { 6, OHEN }, { 5, ORANZ }, { 4, TMAVA }, { 2.4, ZAR, true } }, 0.17, if i == 1 then 1.3 else nil)
		for _, s in { -1, 1 } do
			P.pero(d, "Crest", s * 3, v[1] - 2, v[2], { s * 26, v[3] + 12, 0 }, 3.2, 4.4, { { 6, if i == 2 then ZLUTA else MED }, { 5, OHEN }, { 3, TMAVA } }, 0.22)
		end
	end
	for i, z in { 1, 8, 15 } do
		P.pero(d, "Spine", 0, 44.2, z, { 0, 60, 0 }, 3.2, 4.4, { { 5.4 - i * 0.4, OHEN }, { 4.4 - i * 0.4, TMAVA } }, 0.24)
	end
	local hlava = #d + 1
	ucho(d, 2.8, 71.2, -31.2, { -12, 46, -26 }, 3.6, 13)
	P.zrcadlit(d, hlava)
	hlavaSelmy(d, 65, -33)
	-- Blesk na hlave
	klikatka(d, "Crest", -0.6, 71, -34.4, 0, 0, 2.8, 2.2, 0.1, { { 3.4, -26, ORANZ }, { 2, 62, ORANZ }, { 4, -26, MED }, { 1.8, 60, SVETLA }, { 2.8, -20, ZAR, true } })
	P.zvetsit(d, hlava, 0, 65, -31, 1.45)
	-- Obri ocas od tela dozadu
	klikatka(d, "Tail", 0, 40, 21, -98, -40, 9.4, 4.6, 0.07, {
		{ 12, -40, MED }, { 8.6, 60, ORANZ }, { 15, -24, ZLUTA }, { 8, 66, ORANZ }, { 13, -22, MED }, { 6.6, 68, OHEN }, { 10, -20, TMAVA }, { 5.4, -14, ZAR, true }, { 3, -10, ZAR, true, 2 },
	}, TMAVA, SVETLA)
	return P.hotovo(d, 90, 19.4)
end

local PODOBY = { kote, mlade, selma, vladce }

function PetiVoltail.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiVoltail
