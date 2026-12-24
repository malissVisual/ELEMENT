--!strict
-- Bloomtail, kvetinovy kralik (voda + zeme): 1 kralicek s poupetem, 2 mlady s vetvickami, 3 dospely s listovym limcem
-- a rozkvetlymi paruzky, 4 lesni kral s vetvenym parozim, plastem z listu a ocasem z kvetu. Pomocnici: PetiStavba.
local P = require(script.Parent.PetiStavba)

local PetiBloomtail = {}

local MATA, BLEDA, STIN, KREM, SMETANA = 0x89E9B8, 0xB9F6D8, 0x5FCB9E, 0xFFF1CF, 0xF3DDB0
local SMRK, TMAVA, LES = 0x168E74, 0x146B57, 0x0F4F45
local LIMETA, LIST, TRAVA, MECH = 0xB3F25A, 0x86D544, 0x55AE3C, 0x2F8341
local DREVO, KURA, VETEV = 0x8A5A38, 0x6E442C, 0xAD7848
local RUZOVA, SVETLA, ZLUTA, SLUNCE = 0xF96086, 0xFF9DB8, 0xFFD34D, 0xFFB733
local ZAR, JISKRA = 0xFF6FC4, 0xC6FF3D

-- List: siroky u stopky, uzka svetlejsi spicka
local function list(d: P.Dily, jmeno: string, x: number, y: number, z: number, uhly: P.Uhly, sirka: number, delka: number, barva: number, spicka: number, sviti: boolean?)
	P.pero(d, jmeno, x, y, z, uhly, sirka, sirka * 0.32, { { delka * 0.62, barva }, { delka * 0.38, spicka, sviti } }, 0.36)
end

-- Vetev: jako pero, vrati konec, na ktery navaze dalsi
local function vetev(d: P.Dily, x: number, y: number, z: number, uhly: P.Uhly, sirka: number, delka: number, barva: number): (number, number, number)
	P.pero(d, "Horn", x, y, z, uhly, sirka, sirka, { { delka, barva } })
	local ox, oy, oz = P.smer(uhly, 0, delka - sirka * 0.35, 0)
	return x + ox, y + oy, z + oz
end

-- Clanky { delka, sirka, tloustka, barva, rx, sviti } navazane za sebou, kazdy s vlastnim sklonem (krk, stonek, vlecka)
type Kus = { any }
local function retez(d: P.Dily, jmeno: string, x: number, y: number, z: number, ry: number, kusy: { Kus }): (number, number, number)
	for i, k in kusy do
		local uhly = { ry, k[5] :: number, 0 }
		local delka = k[1] :: number
		local presah = if i < #kusy then 0.6 else 0
		local ox, oy, oz = P.smer(uhly, 0, (delka + presah) / 2, 0)
		table.insert(d, { jmeno = jmeno, rgb = k[4] :: number, x = x + ox, y = y + oy, z = z + oz,
			sx = k[2] :: number, sy = delka + presah, sz = k[3] :: number, ry = ry, rx = uhly[2], rz = 0, sviti = k[6] :: boolean? })
		local px, py, pz = P.smer(uhly, 0, delka, 0)
		x, y, z = x + px, y + py, z + pz
	end
	return x, y, z
end

-- Posune hotovou cast (hlavu s parozim) od dilu `od` na konec krku
local function posun(d: P.Dily, od: number, dy: number, dz: number)
	for i = od, #d do
		d[i].y += dy
		d[i].z += dz
	end
end

-- Delsi nohy: trup i hlava o kus nahoru, horni cast noh (barva SMRK) se protahne
local function vyssi(d: P.Dily, o: number)
	for _, a in d do
		if a.jmeno == "Paw" and a.rgb == SMRK then
			a.y += o / 2
			a.sy += o
		elseif a.jmeno ~= "Paw" and a.jmeno ~= "Toe" then
			a.y += o
		end
	end
end

-- Kvet: kriz z okvetnich listku a stred, osa Y uhlu je smer, kam se diva. x, y, z = stred
local function kvet(d: P.Dily, jmeno: string, x: number, y: number, z: number, uhly: P.Uhly, r: number, barva: number, stred: number, sviti: boolean?)
	local t = r * 0.42
	P.kvadr(d, jmeno, barva, x, y - t / 2, z, r * 2, t, r * 0.86, uhly, sviti)
	P.kvadr(d, jmeno, barva, x, y - t / 2, z, r * 0.86, t * 0.8, r * 2, uhly, sviti)
	local ox, oy, oz = P.smer(uhly, 0, t * 0.55, 0)
	P.kvadr(d, jmeno, stred, x + ox, y + oy - t / 2, z + oz, r * 0.8, t, r * 0.8, uhly)
end

-- Vrstva limce: listy kolem krku od predu (180) az k `konec` stupnum na obe strany, jeden je presne vpredu
type Limec = { y: number, z: number, rx: number, rz: number, pocet: number, konec: number, sklon: number, sirka: number, delka: number, barva: number, spicka: number, zvednuti: number, sviti: boolean? }
local function limec(d: P.Dily, l: Limec)
	for i = -l.pocet, l.pocet do
		local u = math.abs(i) / l.pocet
		local smer = 180 + (180 - l.konec) * i / l.pocet
		local a = math.rad(smer)
		local vic = if i % 2 == 0 then 0 else 0.35
		list(d, "Ruff", math.sin(a) * (l.rx + vic), l.y + u * l.zvednuti, l.z + math.cos(a) * (l.rz + vic), { smer, l.sklon - vic * 8, 0 },
			l.sirka, l.delka * (1 - 0.16 * u) * (if i % 2 == 0 then 1 else 0.88), l.barva, l.spicka, l.sviti)
	end
end

-- Rada plaste: listy lezi pres hrbet dozadu, krajni padaji pres bok
type Plast = { z: number, y: number, pocet: number, roztec: number, pad: number, sklon: number, sirka: number, delka: number, barva: number, spicka: number, sviti: boolean? }
local function plast(d: P.Dily, p: Plast)
	for i = 1, p.pocet do
		local o = i - (p.pocet + 1) / 2
		local a = math.abs(o)
		list(d, "Leaf", o * p.roztec, p.y - a * a * p.pad + (i % 2) * 0.3, p.z - a * 0.5, { o * 17, p.sklon + a * 7, 0 }, p.sirka, p.delka * (1 - 0.07 * a), p.barva, p.spicka, p.sviti)
	end
end

-- Velky kvet na ocase: vence platku kolem stredu, `sklon` zaporny = diva se dozadu nahoru
type Venec = { pocet: number, posun: number, r: number, sirka: number, delka: number, barva: number, spicka: number, sviti: boolean?, otoc: number }
local function ocasKvet(d: P.Dily, x: number, y: number, z: number, sklon: number, vence: { Venec })
	local _, ny, nz = P.smer({ 0, sklon, 0 }, 0, 0, 1)
	for _, v in vence do
		for i = 0, v.pocet - 1 do
			local uhly = { 0, sklon, i * 360 / v.pocet + v.otoc }
			local ox, oy, oz = P.smer(uhly, 0, v.r, 0)
			P.pero(d, "Tail", x + ox, y + oy + ny * v.posun, z + oz + nz * v.posun, uhly, v.sirka, v.sirka * 0.4, { { v.delka * 0.62, v.barva }, { v.delka * 0.38, v.spicka, v.sviti } }, 0.26)
		end
	end
end

local function kralicek(): P.Dily
	local d: P.Dily = {}
	P.kvadr(d, "Paw", TMAVA, 2.7, 0.25, -2.4, 2.8, 2.6, 2.8)
	P.kvadr(d, "Toe", MATA, 2.7, 0, -3.8, 2.5, 1.1, 1)
	P.kvadr(d, "Paw", TMAVA, 3, 0.25, 2.6, 3.2, 2.8, 3.8)
	P.kvadr(d, "Belly", STIN, 4.2, 2, 2.4, 1.8, 3, 3.8)
	-- Ousko mirne od sebe, uvnitr svetle
	P.pero(d, "Ear", 2.9, 13.6, 1, { 0, 8, -13 }, 3.3, 1.9, { { 3.6, SMRK }, { 2.2, TMAVA } }, 0.22)
	P.pero(d, "Ear", 2.9, 13.6, 0.1, { 0, 8, -13 }, 1.7, 0.9, { { 3.9, LIMETA } })
	P.kvadr(d, "Cheek", BLEDA, 5.6, 7.4, -2.4, 1.8, 2.8, 5.4)
	P.kvadr(d, "Cheek", RUZOVA, 4.6, 7.2, -5.4, 1.9, 1.1, 0.7)
	P.kvadr(d, "Cheek", STIN, 6.1, 9.4, 1.8, 0.9, 3.2, 3.6)
	-- Prvni listek na boku
	list(d, "Leaf", 4.4, 5.6, 0.4, { 70, 118, 0 }, 2.4, 3.6, TRAVA, LIST)
	P.zrcadlit(d)

	P.kvadr(d, "Body", STIN, 0, 1.8, 0.6, 8.6, 5.6, 8.8)
	P.kvadr(d, "Belly", MATA, 0, 2.6, 0.4, 9.4, 3.8, 7)
	P.kvadr(d, "Chest", KREM, 0, 2.2, -4, 5, 3.6, 0.9)
	P.kvadr(d, "Head", MATA, 0, 6.8, -0.4, 12.4, 7.2, 9.4)
	P.kvadr(d, "Cheek", MATA, 0, 7, -0.4, 11.2, 6.8, 10.4)
	P.kvadr(d, "Crown", BLEDA, 0, 13.4, -0.6, 10.6, 1.1, 8.2)
	P.kvadr(d, "Mask", BLEDA, 0, 11.4, -5.5, 3.6, 2.2, 0.7)
	P.oci(d, 3.6, 8.6, -5.5, 2.7, 3.7, 1.4)
	P.kvadr(d, "Muzzle", KREM, 0, 7, -5.9, 3.8, 2.4, 1.4)
	P.kvadr(d, "Nose", LES, 0, 8.7, -6.4, 1.5, 0.9, 0.9)
	P.kvadr(d, "Smile", LES, 0, 7.8, -6.5, 0.5, 0.9, 0.4)
	-- Poupe na temeni a kvitek u ucha
	P.kvadr(d, "Tuft", TRAVA, 0, 14.4, -1.8, 1, 1.4, 1)
	kvet(d, "Tuft", 0, 16, -1.8, { 0, -8, 0 }, 1.6, RUZOVA, ZLUTA)
	kvet(d, "Petal", -4.7, 13, -5.15, { 0, -90, 0 }, 1.5, ZLUTA, RUZOVA)
	list(d, "Tuft", 0.4, 14.4, -1.6, { 80, 66, 0 }, 1.5, 2.6, TRAVA, LIMETA)
	P.kvadr(d, "Tail", BLEDA, 0, 3.8, 5.6, 3, 2.8, 2.4)
	P.kvadr(d, "Tail", RUZOVA, 0, 4.4, 6.8, 1.6, 1.6, 0.9)
	P.kvadr(d, "Nape", STIN, 0, 8.2, 4.8, 7, 3.4, 0.9)
	P.kvadr(d, "Nape", SMRK, 1.6, 11, 4.6, 2.4, 1.4, 0.9)
	return P.hotovo(d, 20.2, 15.4)
end

local function mlady(): P.Dily
	local d: P.Dily = {}
	P.kvadr(d, "Paw", SMRK, 2.8, 1.6, -3.4, 2.2, 7.4, 2.4, { 0, 0, 3 })
	P.kvadr(d, "Paw", TMAVA, 3, 0.25, -4, 2.8, 1.8, 3.4)
	P.kvadr(d, "Toe", MATA, 3, 0, -5.9, 2.4, 1.2, 1)
	-- Zadni noha s dlouhou slapkou a silnym stehnem
	P.kvadr(d, "Paw", TMAVA, 3.2, 0.25, 6.2, 2.8, 1.8, 5.2)
	P.kvadr(d, "Paw", SMRK, 3.1, 1.4, 7.8, 2.2, 6, 2.6, { 0, -10, 0 })
	P.kvadr(d, "Toe", MATA, 3.2, 0, 3.4, 2.4, 1.2, 1)
	P.kvadr(d, "Belly", MATA, 3, 5.4, 6.4, 2.8, 6.4, 5.4, { 0, -14, 0 })
	P.kvadr(d, "Belly", STIN, 3.8, 6, 6.6, 1.8, 3.8, 3.6, { 0, -14, 0 })
	-- Usi dozadu a od sebe
	P.pero(d, "Ear", 2.6, 24.6, -4, { 6, 26, -14 }, 3.3, 1.9, { { 4.6, SMRK }, { 4, TMAVA }, { 1.8, LES } }, 0.14)
	P.pero(d, "Ear", 2.6, 24.8, -5, { 6, 26, -14 }, 1.7, 0.9, { { 4.2, LIMETA }, { 3, LIST } })
	local x, y, z = vetev(d, 3.4, 24.4, -6.6, { 0, 0, -46 }, 1.1, 3.6, DREVO)
	local kx, ky, kz = vetev(d, x, y, z, { 0, -6, -4 }, 0.9, 3, VETEV)
	P.kvadr(d, "Petal", SVETLA, kx, ky - 0.2, kz, 1.6, 1.3, 1.6)
	P.kvadr(d, "Cheek", BLEDA, 4.6, 17.8, -7.8, 1.8, 3, 4.4)
	P.kvadr(d, "Cheek", RUZOVA, 3.8, 17.8, -10.3, 1.6, 0.9, 0.8)
	P.pero(d, "Cheek", 4.8, 19.6, -5.6, { 60, 100, 0 }, 2.4, 1.1, { { 2.2, MATA }, { 1.6, BLEDA } }, 0.3)
	-- Listovy limec lezi na ramenou, krk nad nim je volny
	list(d, "Ruff", 2.2, 13.8, -4.6, { 140, 128, 0 }, 2.7, 4.6, LIST, LIMETA)
	list(d, "Ruff", 3, 13.8, -2, { 92, 122, 0 }, 2.7, 4.8, TRAVA, LIST)
	list(d, "Leaf", 2.4, 13.6, 1.6, { 50, 112, 0 }, 2.8, 5, MECH, TRAVA)
	P.zrcadlit(d)

	P.kvadr(d, "Body", MATA, 0, 6.8, 1.8, 6.2, 6.6, 12.6)
	P.kvadr(d, "Belly", MATA, 0, 6.4, -2.6, 7, 7.8, 5)
	P.kvadr(d, "Belly", BLEDA, 0, 6.3, 2, 4.4, 1, 8)
	P.kvadr(d, "Chest", KREM, 0, 7, -5.2, 4.4, 5.6, 1)
	list(d, "Ruff", 0, 13.6, -5, { 180, 138, 0 }, 2.8, 4.8, LIST, LIMETA)
	list(d, "Leaf", 0, 13.4, 3.4, { 0, 100, 0 }, 3.2, 6, TRAVA, LIST)
	-- Krk: spodek drzi s telem, vrsek s hlavou
	retez(d, "Belly", 0, 11.6, -3.2, 0, { { 3.6, 5, 4.6, MATA, -24 } })
	retez(d, "Nape", 0, 13.6, -4, 0, { { 5.4, 4.2, 4, STIN, -24 } })

	P.kvadr(d, "Head", MATA, 0, 17, -6.2, 9.6, 7.6, 7.6)
	P.kvadr(d, "Cheek", MATA, 0, 17.2, -6.2, 8.6, 7.2, 8.6)
	P.kvadr(d, "Crown", BLEDA, 0, 24.2, -6.6, 7.6, 1.1, 6.4)
	P.kvadr(d, "Mask", BLEDA, 0, 21, -10.5, 2.2, 3.4, 0.8)
	P.oci(d, 2.9, 18.9, -10.5, 2.1, 3.1, 1.1)
	P.kvadr(d, "Muzzle", KREM, 0, 17.2, -11.2, 4, 2.7, 2.1)
	P.kvadr(d, "Nose", LES, 0, 19.2, -12, 1.5, 0.9, 1)
	P.kvadr(d, "Smile", LES, 0, 18.3, -12.2, 0.5, 1, 0.4)
	P.kvadr(d, "Nape", SMRK, 0, 19.4, -2.2, 5, 3.4, 0.9)
	kvet(d, "Petal", -3.8, 24.4, -9.8, { -14, -76, 0 }, 2, RUZOVA, ZLUTA)
	-- Ocas: poupe na stonku daleko za telem
	local ox, oy, oz = retez(d, "Tail", 0, 11.6, 7.4, 0, { { 3.6, 1.7, 1.7, TRAVA, 66 }, { 3.4, 1.4, 1.4, LIST, 46 } })
	list(d, "Tail", 0.4, 13, 10, { 60, 60, 0 }, 1.9, 3.4, TRAVA, LIMETA)
	kvet(d, "Tail", 0, oy + 0.4, oz + 0.2, { 0, 52, 0 }, 2.7, RUZOVA, ZLUTA)
	kvet(d, "Tail", 0, oy + 0.9, oz + 0.9, { 45, 52, 0 }, 1.6, SVETLA, ZLUTA)
	return P.hotovo(d, 36, 16)
end

-- Hlava dospeleho: mala, prisne oboci, kremovy cumak, licni chlupy dozadu. y = spodek, z = stred
local function hlavaKrale(d: P.Dily, y: number, z: number)
	local tvar = z - 5
	local od = #d + 1
	P.kvadr(d, "Cheek", BLEDA, 4.2, y - 0.6, z - 1.8, 2.4, 3.6, 5)
	P.kvadr(d, "Brow", LES, 3.3, y + 5.4, tvar - 0.4, 4.8, 1.3, 1.6, { -8, 0, 20 })
	P.kvadr(d, "Brow", BLEDA, 3.6, y + 6.6, tvar + 0.6, 5, 1.6, 2.6, { -8, 0, 20 })
	P.pero(d, "Cheek", 4.4, y + 3.2, z - 0.6, { 40, 82, 0 }, 3, 1.6, { { 3.4, MATA }, { 2.8, BLEDA } }, 0.24)
	P.pero(d, "Cheek", 4.2, y + 0.4, z - 0.4, { 44, 104, 0 }, 2.8, 1.5, { { 2.8, STIN }, { 2.4, MATA } }, 0.24)
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", MATA, 0, y, z, 9.4, 8.2, 9.6)
	P.kvadr(d, "Nape", STIN, 0, y - 0.4, z + 4.6, 6.4, 5.2, 1.2)
	P.kvadr(d, "Nape", SMRK, 0, y + 4, z + 4.7, 4, 3.4, 1.4)
	P.kvadr(d, "Crown", MATA, 0, y + 6.8, z - 1.6, 5, 2.4, 6.6, { 0, 12, 0 })
	P.kvadr(d, "Mask", BLEDA, 0, y + 3.6, tvar - 0.2, 2.2, 5, 1.2, { 0, 6, 0 })
	P.oci(d, 3.1, y + 2.7, tvar - 0.1, 2.2, 2.8, 0.9)
	P.kvadr(d, "Muzzle", KREM, 0, y + 0.1, tvar - 1.2, 5, 3.2, 3.6)
	P.kvadr(d, "Muzzle", KREM, 0, y + 2.6, tvar - 0.8, 3.2, 1.8, 3, { 0, -16, 0 })
	P.kvadr(d, "Muzzle", SMETANA, 0, y - 1, tvar - 0.4, 3.6, 1.6, 3)
	P.kvadr(d, "Nose", LES, 0, y + 2.5, tvar - 3, 2, 1.2, 1)
	P.kvadr(d, "Smile", LES, 0, y + 1.2, tvar - 3.1, 0.5, 1.4, 0.4)
end

local function dospely(): P.Dily
	local d: P.Dily = {}
	-- Predni noha: dlouha a stihla, chodidla dal od sebe nez ramena
	P.kvadr(d, "Paw", TMAVA, 5.8, 0.25, -8, 3.6, 2.2, 4.6)
	P.kvadr(d, "Paw", TMAVA, 5.6, 1.6, -7.4, 2.6, 9, 2.8, { 0, 0, 3 })
	P.kvadr(d, "Paw", LIST, 5.4, 9.6, -7.2, 3.4, 1.3, 3.6)
	P.kvadr(d, "Paw", SMRK, 5, 10, -7, 3.2, 9.4, 3.8, { 0, 0, 5 })
	P.kvadr(d, "Belly", MATA, 4.6, 16.4, -6.4, 3.6, 9, 6, { 0, 10, 6 })
	-- Zadni noha: stehno, holen dozadu k patnimu kloubu, dlouha slapka
	P.kvadr(d, "Paw", TMAVA, 5.6, 0.25, 12.4, 3.6, 2.2, 6.8)
	P.kvadr(d, "Paw", TMAVA, 5.6, 1.6, 14.6, 2.6, 7.6, 2.8, { 0, 10, 3 })
	P.kvadr(d, "Paw", SMRK, 5.4, 7, 13.2, 3, 8.6, 3.8, { 0, -34, 3 })
	for i = -1, 1, 2 do
		P.kvadr(d, "Toe", MATA, 5.8 + i * 0.95, 0, -10.6, 1.6, 1.6, 1.5)
		P.kvadr(d, "Toe", MATA, 5.6 + i * 0.95, 0, 8.7, 1.6, 1.6, 1.5)
	end
	P.kvadr(d, "Body", STIN, 5, 9.6, 11.4, 4.1, 9.4, 5.8, { 0, -20, 3 })
	P.kvadr(d, "Belly", MATA, 4.4, 15.4, 10, 4, 10.4, 8.6, { 0, -12, 0 })
	P.kvadr(d, "Belly", BLEDA, 5.4, 19.8, 9.8, 2.6, 3, 4.6, { 0, -12, 0 })
	P.zrcadlit(d)

	-- Trup: hluboky hrudnik, uzky pas
	P.kvadr(d, "Body", STIN, 0, 17, 2.8, 7.4, 9.8, 23)
	P.kvadr(d, "Belly", MATA, 0, 20, 2.4, 8.2, 6, 17)
	P.kvadr(d, "Belly", MATA, 0, 15.8, -6, 10, 12, 8)
	P.kvadr(d, "Chest", KREM, 0, 16.4, -10.2, 6, 9, 1.8)
	P.kvadr(d, "Chest", KREM, 0, 14.8, -9.4, 3.6, 2.4, 1.8)
	-- Krk nese hlavu pred hrudnikem
	retez(d, "Belly", 0, 24.4, -6, 0, { { 8, 6.6, 6.6, MATA, -22 } })
	retez(d, "Nape", 0, 29, -8, 0, { { 11.4, 5.2, 5.4, MATA, -22 } })
	for i = 0, 2 do
		list(d, if i == 2 then "Ruff" else "Nape", 0, 38 - i * 4.2, -11 + i * 1.8, { 0, 82 + i * 9, 0 }, 4.4, 7, if i % 2 == 0 then TRAVA else MECH, LIMETA)
	end
	-- Listovy limec ve dvou vrstvach na ramenou
	limec(d, { y = 25.4, z = -5.8, rx = 5, rz = 4.4, pocet = 4, konec = 40, sklon = 136, sirka = 4.4, delka = 8.6, barva = SMRK, spicka = MECH, zvednuti = 0.6 })
	limec(d, { y = 27.2, z = -6.4, rx = 3.8, rz = 3.6, pocet = 3, konec = 34, sklon = 122, sirka = 4.2, delka = 7.6, barva = LIST, spicka = LIMETA, zvednuti = 0.6 })
	-- Listy lezi na hrbete a za zadi konci volne
	plast(d, { z = 11, y = 26.8, pocet = 3, roztec = 3.4, pad = 0.6, sklon = 104, sirka = 4.6, delka = 11, barva = SMRK, spicka = MECH })
	plast(d, { z = 5.6, y = 27.8, pocet = 3, roztec = 3.4, pad = 0.6, sklon = 101, sirka = 4.6, delka = 9.6, barva = MECH, spicka = TRAVA })
	plast(d, { z = 0.6, y = 28.4, pocet = 3, roztec = 3.4, pad = 0.6, sklon = 101, sirka = 4.4, delka = 8.6, barva = TRAVA, spicka = LIMETA })

	local hlava = #d + 1
	-- Dlouhe usi scesane dozadu
	P.pero(d, "Ear", 2.6, 36.4, -3.6, { 14, 52, -12 }, 3.8, 2, { { 6, SMRK }, { 6, TMAVA }, { 3.6, LES } }, 0.12)
	P.pero(d, "Ear", 2.6, 37, -4.4, { 14, 52, -12 }, 2, 1.2, { { 6, LIMETA }, { 4.4, LIST } })
	-- Rozkvetle paruzky
	local x1, y1, z1 = vetev(d, 3.6, 37, -7.4, { 0, 6, -42 }, 1.9, 5.4, KURA)
	local x2, y2, z2 = vetev(d, x1, y1, z1, { 0, 4, -8 }, 1.7, 5.4, DREVO)
	local x3, y3, z3 = vetev(d, x2, y2, z2, { 0, 4, -34 }, 1.4, 4.4, VETEV)
	local x4, y4, z4 = vetev(d, x2, y2, z2, { 0, -10, 24 }, 1.3, 4, VETEV)
	local x5, y5, z5 = vetev(d, x1, y1, z1, { 0, -30, -66 }, 1.3, 3.8, DREVO)
	kvet(d, "Petal", x3, y3 + 0.5, z3, { 0, -28, -30 }, 2, RUZOVA, ZLUTA)
	kvet(d, "Petal", x4, y4 + 0.5, z4, { 0, -34, 14 }, 1.6, SVETLA, RUZOVA)
	P.kvadr(d, "Petal", ZLUTA, x5, y5 - 0.4, z5, 1.9, 1.6, 1.9, { 0, 0, -20 })
	P.zrcadlit(d, hlava)
	hlavaKrale(d, 29, -7)
	kvet(d, "Petal", -4.6, 36.8, -10.4, { -24, -64, 0 }, 2, RUZOVA, ZLUTA)
	posun(d, hlava, 9.6, -7.4)

	-- Kvet na dlouhem stonku daleko za telem
	local _, oy, oz = retez(d, "Tail", 0, 24.6, 13, 0, { { 6, 2.4, 2.4, MECH, 76 }, { 6, 2, 2, TRAVA, 58 }, { 4.4, 1.7, 1.7, LIST, 44 } })
	list(d, "Tail", 0.6, 26.6, 18.6, { 50, 62, 0 }, 2.8, 5, TRAVA, LIMETA)
	list(d, "Tail", -0.6, 28.4, 22, { -56, 66, 0 }, 2.8, 5, MECH, LIST)
	ocasKvet(d, 0, oy, oz, -34, {
		{ pocet = 6, posun = 0, r = 0.6, sirka = 3.4, delka = 5.2, barva = RUZOVA, spicka = SVETLA, otoc = 0 },
	})
	P.kvadr(d, "Tail", ZLUTA, 0, oy - 0.8, oz + 1, 2.4, 2.4, 1.8, { 0, -34, 0 })
	vyssi(d, 2.6)
	return P.hotovo(d, 65.6, 19.6)
end

local function lesniKral(): P.Dily
	local d: P.Dily = {}
	-- Vysoke rozkrocene nohy
	P.kvadr(d, "Paw", LES, 11.6, 0.25, -13, 6.2, 3.4, 7.6)
	P.kvadr(d, "Paw", TMAVA, 11.2, 2.4, -11.8, 4.2, 15, 4.6, { 0, 0, 4 })
	P.kvadr(d, "Paw", LIST, 10.6, 15.6, -11.6, 5.6, 2, 6, { 0, 0, 4 })
	P.kvadr(d, "Paw", SMRK, 9.6, 16.6, -11, 5.2, 16, 6, { 0, 0, 7 })
	P.kvadr(d, "Belly", MATA, 8.4, 28, -10.4, 6, 16, 10, { 0, 10, 8 })
	P.kvadr(d, "Paw", LES, 11, 0.25, 24, 6, 3.4, 11)
	P.kvadr(d, "Paw", TMAVA, 10.8, 2.4, 27.6, 4.2, 13, 4.6, { 0, 10, 4 })
	P.kvadr(d, "Paw", SMRK, 10.2, 12, 25, 4.8, 15, 6, { 0, -34, 4 })
	P.kvadr(d, "Paw", LIST, 10.8, 12.4, 28.8, 5.6, 2, 6.2, { 0, 10, 4 })
	for i = -1, 1 do
		P.kvadr(d, "Toe", MATA, 11.6 + i * 2, 0, -17.2 + math.abs(i) * 0.6, 1.8, 2.4, 2.4)
		P.kvadr(d, "Toe", MATA, 11 + i * 1.9, 0, 18.2 + math.abs(i) * 0.6, 1.7, 2.4, 2.2)
	end
	P.kvadr(d, "Body", STIN, 9, 15.6, 21.6, 5.6, 17, 10, { 0, -20, 4 })
	P.kvadr(d, "Belly", MATA, 7.4, 27, 19, 7, 18, 15, { 0, -12, 0 })
	-- Zaves z listu pres bok
	list(d, "Leaf", 8.6, 45, 14, { 66, 146, 0 }, 7, 16, SMRK, TRAVA)
	list(d, "Leaf", 8.4, 44, 21, { 46, 136, 0 }, 7, 17, TMAVA, MECH)
	list(d, "Leaf", 7.4, 46, 4, { 78, 140, 0 }, 6.6, 12, MECH, LIST)
	P.zrcadlit(d)

	P.kvadr(d, "Body", STIN, 0, 30, 5, 12, 17.8, 42)
	P.kvadr(d, "Belly", MATA, 0, 36, 4, 13.2, 10, 30)
	P.kvadr(d, "Belly", MATA, 0, 27, -10, 19, 22, 16)
	P.kvadr(d, "Chest", KREM, 0, 28.6, -18.4, 11, 16, 2.8)
	P.kvadr(d, "Chest", KREM, 0, 25, -17, 6.6, 4.6, 2.8)
	-- Dlouhy krk: spodek drzi s trupem, vrsek s hlavou
	retez(d, "Belly", 0, 43, -10, 0, { { 14, 12.4, 12.4, MATA, -24 } })
	retez(d, "Nape", 0, 51, -13.6, 0, { { 18, 9.2, 10, MATA, -24 } })
	-- Svetle hrdlo ve dvou schodech
	P.kvadr(d, "Nape", BLEDA, 0, 54.6, -21.4, 5.4, 5.4, 1.4, { 0, -24, 0 })
	P.kvadr(d, "Nape", KREM, 0, 59.6, -23.6, 4, 4.6, 1.8, { 0, -24, 0 })
	-- Listova hriva vlaje od sije dozadu, hrdlo zustava volne
	for i = 0, 3 do
		local jmeno = if i > 1 then "Ruff" else "Nape"
		list(d, jmeno, 0, 67 - i * 5.6, -18.6 + i * 2.5, { 0, 68 + i * 10, 0 }, 7, 16, if i % 2 == 0 then TRAVA else MECH, LIMETA)
		for _, strana in { -1, 1 } do
			list(d, jmeno, strana * 3, 64 - i * 5.4, -18.4 + i * 2.5, { strana * 34, 82 + i * 11, 0 }, 6.2, 14, if i % 2 == 0 then MECH else SMRK, LIST)
		end
	end
	-- Listovy limec na ramenou
	limec(d, { y = 44.6, z = -9.6, rx = 9.4, rz = 9, pocet = 4, konec = 40, sklon = 136, sirka = 7.8, delka = 16.4, barva = SMRK, spicka = MECH, zvednuti = 1 })
	limec(d, { y = 47.6, z = -10.6, rx = 7, rz = 7, pocet = 4, konec = 34, sklon = 120, sirka = 7.2, delka = 15, barva = LIST, spicka = LIMETA, zvednuti = 1 })
	-- Plast pres hrbet
	plast(d, { z = 11, y = 47.4, pocet = 5, roztec = 4.2, pad = 0.6, sklon = 104, sirka = 7, delka = 17, barva = MECH, spicka = TRAVA })
	plast(d, { z = 1.6, y = 49, pocet = 5, roztec = 4.2, pad = 0.6, sklon = 102, sirka = 7, delka = 15, barva = TRAVA, spicka = LIMETA })
	-- Vlecka z dlouhych listu se vznasi daleko za telem, konce sviti
	for i = -2, 2 do
		local a = math.abs(i)
		retez(d, "Leaf", i * 3.8, 45.4 - a * 1.6, 21 - a, i * 9, {
			{ 25, 7.8, 2.4, TMAVA, 99 + a * 2 }, { 24 - a, 7.4, 2.2, SMRK, 106 + a }, { 20 - a * 2, 6.4, 2, MECH, 103 }, { 13 - a, 5.2, 1.9, LIST, 94 }, { 10, 3.8, 1.8, JISKRA, 84, true },
		})
	end

	local hlava = #d + 1
	P.pero(d, "Ear", 2.2, 53.4, -5.6, { 14, 56, -9 }, 4.2, 2.2, { { 7, SMRK }, { 8, TMAVA }, { 4, LES }, { 2.4, JISKRA, true } }, 0.1)
	P.pero(d, "Ear", 2.2, 54, -6.6, { 14, 56, -9 }, 2.2, 1.2, { { 13, LIMETA } })
	-- Vetvene parozi: kmen jde do stran a pak vzhuru, z nej vyhony, na kazdem konci kvet
	local parozi = #d + 1
	local x1, y1, z1 = vetev(d, 3, 53.6, -9.4, { 0, 14, -66 }, 3, 7, KURA)
	local x2, y2, z2 = vetev(d, x1, y1, z1, { 0, 14, -56 }, 2.7, 8, KURA)
	local x3, y3, z3 = vetev(d, x2, y2, z2, { 0, 0, -24 }, 2.4, 8, DREVO)
	local x4, y4, z4 = vetev(d, x3, y3, z3, { 0, -12, 6 }, 2, 8, VETEV)
	local x5, y5, z5 = vetev(d, x3, y3, z3, { 0, -14, -52 }, 1.8, 6, VETEV)
	local x6, y6, z6 = vetev(d, x2, y2, z2, { 0, 6, -92 }, 2, 6, DREVO)
	local x7, y7, z7 = vetev(d, x6, y6, z6, { 0, -10, -34 }, 1.7, 5, VETEV)
	local x8, y8, z8 = vetev(d, x1, y1, z1, { 0, -30, -8 }, 1.9, 7, DREVO)
	local x9, y9, z9 = vetev(d, x2, y2, z2, { 0, -16, 12 }, 1.8, 8, VETEV)
	kvet(d, "Petal", x4, y4 + 0.5, z4, { 0, -34, 6 }, 2.8, ZAR, ZLUTA, true)
	kvet(d, "Petal", x5, y5 + 0.4, z5, { 0, -40, -40 }, 2.4, RUZOVA, ZLUTA)
	kvet(d, "Petal", x7, y7 + 0.4, z7, { 0, -40, -30 }, 2.6, ZAR, ZLUTA, true)
	kvet(d, "Petal", x8, y8 + 0.4, z8, { 0, -50, 0 }, 2.2, SVETLA, RUZOVA)
	kvet(d, "Petal", x9, y9 + 0.4, z9, { 0, -44, 10 }, 2.2, RUZOVA, ZLUTA)
	P.pero(d, "Petal", x2, y2 - 0.6, z2 - 0.8, { 120, 150, 0 }, 2.4, 0.9, { { 4, LIST } })
	P.kvadr(d, "Petal", ZAR, x4 + 1.6, y4 + 3, z4 + 0.6, 1.1, 1.1, 1.1, { 20, 0, 30 }, true)
	P.zvetsit(d, parozi, 3, 53.6, -9.4, 1.2)
	P.zrcadlit(d, hlava)
	hlavaKrale(d, 46, -11)
	kvet(d, "Petal", 0, 54.4, -16, { 0, -66, 0 }, 1.9, ZLUTA, ZAR)
	P.zvetsit(d, hlava, 0, 46, -9, 1.42)
	posun(d, hlava, 20.6, -11.6)

	-- Ocas: obri kvet na stonku vysoko nad vleckou
	local _, oy, oz = retez(d, "Tail", 0, 45, 24, 0, { { 17, 4, 4, MECH, 70 }, { 15, 3.2, 3.2, TRAVA, 50 } })
	ocasKvet(d, 0, oy, oz, -40, {
		{ pocet = 8, posun = 0, r = 1.6, sirka = 5.4, delka = 10, barva = RUZOVA, spicka = ZAR, sviti = true, otoc = 0 },
		{ pocet = 4, posun = 2, r = 0.6, sirka = 4.4, delka = 5.6, barva = SVETLA, spicka = RUZOVA, otoc = 22 },
	})
	P.kvadr(d, "Tail", ZLUTA, 0, oy, oz + 2, 4, 4, 3.6, { 0, -40, 0 })
	vyssi(d, 5)
	-- Vlecka je dlouha: cely kral o kus dopredu, at je stred blizko tela
	for _, a in d do
		a.z -= 8
	end
	return P.hotovo(d, 118, 19.2)
end

local PODOBY = { kralicek, mlady, dospely, lesniKral }

function PetiBloomtail.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiBloomtail
