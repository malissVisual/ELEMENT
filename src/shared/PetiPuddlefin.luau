--!strict
-- Puddlefin, vodni selmicka: 1 kulatoucke mlade s ploutvickami, 2 stene s rybim ocasem, 3 dospela selma se supinami
-- a ploutevnim limcem, 4 morsky vladce s hrebenovou plachtou a zvednutym ocasem. Pomocnici: PetiStavba.
local P = require(script.Parent.PetiStavba)

local PetiPuddlefin = {}

local SVETLA, MODRA, KRAL, TMAVA, NAMOR = 0x5FB4F8, 0x449FED, 0x2F6FD0, 0x274CAA, 0x1F3079
local KREM, PISEK, TYRKYS, PENA, MORE, ZARE, CUMAK = 0xFFF1CF, 0xEFDDB4, 0x4FE0DC, 0x89FFF1, 0x2BB5CF, 0x27FCEA, 0x1B1F3A

-- Retez clanku { delka, sklon rx, sirka, tloustka, barva }: ocas i krk. Kazdy navazuje na konec predchoziho.
-- Sklon 90 = dozadu, 0 = nahoru, zaporny = dopredu. Vrati konec retezu.
local function retez(d: P.Dily, jmeno: string, x: number, y: number, z: number, clanky: { { number } }): (number, number, number)
	for _, c in clanky do
		local uhly = { 0, c[2], 0 }
		P.pero(d, jmeno, x, y, z, uhly, c[3], c[4], { { c[1] + 1, c[5] } })
		local ox, oy, oz = P.smer(uhly, 0, c[1], 0)
		x, y, z = x + ox, y + oy, z + oz
	end
	return x, y, z
end

-- Rada supin na pravem boku (levy da zrcadlit). Spodek supiny odstava, sude jsou o kousek vys nad telem.
type Bok = { pocet: number, x: number, y: number, z: number, krok: number, vyska: number, zvednuti: number?, prohnuti: number? }
local function bok(d: P.Dily, jmeno: string, rgb: number, druha: number, r: Bok)
	for i = 0, r.pocet - 1 do
		local o = i - (r.pocet - 1) / 2
		P.kvadr(d, jmeno, if i % 2 == 0 then rgb else druha, r.x + (i % 2) * 0.22 - o * o * (r.prohnuti or 0), r.y + i * (r.zvednuti or 0),
			r.z + i * r.krok, 1.3, r.vyska, r.krok + 0.5, { 0, 0, 9 })
	end
end

-- Paprsek ploutve: koren, ke kraji sirsi blana a uzsi spicka. Vedle sebe se blany prekryji do jedne ploutve
-- se zubatym okrajem. sirka lezi v ose X, u hrebenu (svisla) v ose Z. ostruha = tenka svetla kost pres blanu.
type Paprsek = { delka: number, sirka: number, tloustka: number, koren: number, blana: number, spicka: number, sviti: boolean?, svisla: boolean?, ostruha: number?, mezera: number? }
local function paprsek(d: P.Dily, jmeno: string, x: number, y: number, z: number, uhly: P.Uhly, p: Paprsek)
	local function kus(od: number, po: number, sirka: number, tloustka: number, rgb: number, sviti: boolean?)
		local ox, oy, oz = P.smer(uhly, 0, p.delka * od, 0)
		local w, t = p.sirka * sirka, p.tloustka + tloustka
		P.pero(d, jmeno, x + ox, y + oy, z + oz, uhly, if p.svisla then t else w, if p.svisla then w else t, { { p.delka * (po - od), rgb, sviti } })
	end
	kus(0, 0.46, 0.86, 0.3, p.koren)
	kus(0.42, 0.8, 1.1, 0, p.blana)
	local dal = (p.mezera or 0) / p.delka
	kus(0.78 + dal, 1 + dal, 0.72, 0.3, p.spicka, p.sviti)
	if p.ostruha then
		kus(0.1, 0.74, 0.2, 0.9, p.ostruha)
	end
end

local function mlade(): P.Dily
	local d: P.Dily = {}
	P.kvadr(d, "Paw", TMAVA, 2.7, 0.8, -2.6, 2.3, 3, 2.3)
	P.kvadr(d, "Toe", SVETLA, 2.7, 0, -3.3, 2.8, 1.2, 3)
	P.kvadr(d, "Paw", TMAVA, 2.7, 0.8, 3.6, 2.3, 3, 2.4)
	P.kvadr(d, "Toe", SVETLA, 2.7, 0, 3.3, 2.8, 1.2, 2.8)
	-- Boky: ploutvicka
	P.pero(d, "Wing", 3.6, 5.4, 1.2, { -30, 0, -108 }, 2.4, 0.9, { { 2, KRAL }, { 1.7, TYRKYS } })
	-- Ploutvove ousko
	P.pero(d, "Ear", 5.4, 14.2, -0.2, { -12, 0, -36 }, 3, 1.8, { { 2.6, KRAL }, { 1.6, TMAVA } })
	P.pero(d, "Ear", 5.4, 14.4, -1.3, { -12, 0, -36 }, 1.7, 0.7, { { 2.6, TYRKYS } })
	P.pero(d, "Ear", 6, 12, 0.4, { -14, 0, -80 }, 2.2, 1.4, { { 2, KRAL }, { 1.6, TYRKYS } })
	P.kvadr(d, "Cheek", SVETLA, 5.8, 7.6, -3.4, 1.9, 2.6, 5)
	P.pero(d, "Whisker", 2.2, 8.5, -7.6, { 14, 0, -84 }, 0.5, 0.5, { { 5, KREM } })
	P.zrcadlit(d)

	P.kvadr(d, "Body", KRAL, 0, 2.6, 0.8, 7.4, 4.6, 9)
	P.kvadr(d, "Belly", MODRA, 0, 3.4, 1, 8.2, 2.8, 7)
	P.kvadr(d, "Chest", KREM, 0, 2.9, -4, 4.6, 3.8, 0.9)
	P.kvadr(d, "Head", MODRA, 0, 6.8, -2, 13, 8, 9.6)
	P.kvadr(d, "Cheek", MODRA, 0, 7, -2, 11.8, 7.4, 10.8)
	P.kvadr(d, "Crown", SVETLA, 0, 14.4, -1.8, 11, 1.4, 8.4)
	P.oci(d, 4.1, 8.8, -7.4, 3.1, 4.2, 1.5)
	P.kvadr(d, "Snout", KREM, 0, 7.2, -7.9, 5, 2.4, 1.8)
	P.kvadr(d, "Nose", CUMAK, 0, 8.9, -8.7, 1.9, 1.1, 0.9)
	P.kvadr(d, "Smile", CUMAK, 0, 7.7, -8.8, 0.5, 1.2, 0.3)
	P.kvadr(d, "Mark", PENA, 0, 11.8, -7.5, 1.4, 2.3, 0.6)
	P.kvadr(d, "Mark", TYRKYS, 0, 12.3, -7.4, 3.2, 1, 0.5)
	-- Hrebinek
	P.pero(d, "Tuft", 0, 15.2, -3, { 0, 22, 0 }, 1.5, 2.6, { { 2.2, KRAL }, { 1.8, TYRKYS } })
	P.pero(d, "Tuft", 0, 15, -0.4, { 0, 48, 0 }, 1.3, 2.4, { { 2, KRAL }, { 1.6, TYRKYS } })
	-- Zatylek
	P.rada(d, "Nape", SVETLA, { pocet = 3, y = 11.4, z = 3.6, sirka = 2.8, vyska = 2.4, tloustka = 0.9, zvednuti = 0.8, dozadu = 0, sklon = 6 })
	-- Rybi ocasek trci dozadu
	P.pero(d, "Tail", 0, 4.6, 4.6, { 0, 74, 0 }, 2.8, 2.6, { { 3.6, KRAL } })
	P.pero(d, "Tail", 0.5, 5.2, 7.8, { 0, 40, -46 }, 2.4, 1.2, { { 2.4, MORE }, { 2, TYRKYS } })
	P.pero(d, "Tail", -0.5, 5.2, 7.8, { 0, 40, 46 }, 2.4, 1.2, { { 2.4, MORE }, { 2, TYRKYS } })
	return P.hotovo(d, 18.4, 14.8)
end

local function stene(): P.Dily
	local d: P.Dily = {}
	-- Nohy od sebe, pod brichem je videt skrz
	P.kvadr(d, "Paw", KRAL, 2.9, 2, -3.4, 2.4, 6, 2.8)
	P.kvadr(d, "Paw", SVETLA, 2.9, 0, -4, 3, 2.1, 3.9)
	P.kvadr(d, "Toe", KREM, 2.2, 0.2, -6, 0.9, 0.9, 0.6)
	P.kvadr(d, "Toe", KREM, 3.6, 0.2, -6, 0.9, 0.9, 0.6)
	P.kvadr(d, "Paw", TMAVA, 3, 4.4, 6.2, 2.8, 5, 4.2)
	P.kvadr(d, "Paw", TMAVA, 3, 1.8, 7, 2.2, 3.4, 2.4)
	P.kvadr(d, "Paw", MODRA, 3, 0, 6.2, 3, 2, 3.8)
	-- Bocni ploutev do strany
	P.pero(d, "Wing", 3.6, 10.6, -0.4, { -26, 0, -84 }, 2.8, 1, { { 3, KRAL }, { 2.4, MORE }, { 1.8, TYRKYS } })
	P.pero(d, "Wing", 3.6, 9.4, 0.4, { -32, 0, -112 }, 2.4, 0.9, { { 2.6, TMAVA }, { 2.4, MORE } })
	-- Ploutvove usi
	P.pero(d, "Ear", 4.4, 22, -4, { -16, 0, -30 }, 2.8, 1.5, { { 3.8, KRAL }, { 2.6, TMAVA } })
	P.pero(d, "Ear", 4.4, 22.2, -5, { -16, 0, -30 }, 1.6, 0.8, { { 4, TYRKYS } })
	P.pero(d, "Ear", 5, 19.6, -3.2, { -22, 0, -72 }, 2.6, 1.3, { { 3, KRAL }, { 2.4, TYRKYS } })
	P.kvadr(d, "Cheek", SVETLA, 4.6, 14.8, -7, 1.9, 2.8, 4.4)
	P.pero(d, "Whisker", 2, 16, -11.6, { 12, 0, -80 }, 0.45, 0.45, { { 5, KREM } })
	P.pero(d, "Whisker", 2, 15.2, -11.4, { 10, 0, -96 }, 0.4, 0.4, { { 4.2, KREM } })
	P.zrcadlit(d)

	P.kvadr(d, "Body", KRAL, 0, 6.2, 1.8, 6.4, 5.8, 13)
	P.kvadr(d, "Belly", MODRA, 0, 6, -2.8, 7.4, 6.6, 5)
	P.kvadr(d, "Belly", MODRA, 0, 7.4, 6, 6.9, 4.2, 3.6)
	P.kvadr(d, "Spine", SVETLA, 0, 11.6, 2.4, 3.8, 1, 9)
	P.rada(d, "Chest", KREM, { pocet = 3, y = 6.8, z = -5.4, sirka = 1.7, vyska = 3.6, tloustka = 0.9, zvednuti = 0.8, dozadu = 0.05, sklon = 6 })
	-- Krk
	P.kvadr(d, "Ruff", MODRA, 0, 10.4, -4.4, 4.8, 5.4, 4.6, { 0, -22, 0 })
	P.kvadr(d, "Chest", KREM, 0, 10.4, -6.4, 3.4, 3.8, 1, { 0, -22, 0 })
	P.kvadr(d, "Head", MODRA, 0, 14, -6.2, 10.6, 7.8, 8)
	P.kvadr(d, "Cheek", MODRA, 0, 14.2, -6.2, 9.6, 7.2, 9)
	P.kvadr(d, "Crown", SVETLA, 0, 21.4, -6.2, 8.4, 1.4, 6.8)
	P.oci(d, 3.1, 16, -10.6, 2.3, 3.4, 1.1)
	P.kvadr(d, "Snout", KREM, 0, 14.2, -11.4, 4.6, 2.6, 2.4)
	P.kvadr(d, "Nose", CUMAK, 0, 16, -12.5, 1.9, 1.2, 0.9)
	P.kvadr(d, "Smile", CUMAK, 0, 14.7, -12.6, 0.5, 1.4, 0.4)
	P.kvadr(d, "Mark", PENA, 0, 18.6, -10.8, 1.3, 3, 0.7)
	P.kvadr(d, "Mark", TYRKYS, 0, 19.7, -10.7, 3.5, 1, 0.6)
	P.rada(d, "Nape", KRAL, { pocet = 3, y = 17, z = -1.4, sirka = 2.6, vyska = 3, tloustka = 1, zvednuti = 0.8, dozadu = 0.05, sklon = 8 })
	-- Hreben na hlave a na zadech
	for i = 0, 2 do
		P.pero(d, "Crest", 0, 22.2 - i * 0.6, -7.4 + i * 2.5, { 0, 20 + i * 24, 0 }, 1.5 - i * 0.12, 2.8, { { 3 - i * 0.3, KRAL }, { 2.4, if i == 1 then MORE else TYRKYS } })
	end
	for i = 0, 1 do
		P.pero(d, "Spine", 0, 12, 0.8 + i * 3.8, { 0, 40 + i * 8, 0 }, 1.4 - i * 0.12, 2.8, { { 2.2, KRAL }, { 1.8, TYRKYS } })
	end
	-- Dlouhy ocas s ploutvi
	local x, y, z = retez(d, "Tail", 0, 10.4, 7.4, { { 4, 94, 3.4, 3.4, KRAL }, { 4, 78, 2.8, 2.8, MODRA }, { 3.4, 52, 2.2, 2.2, KRAL } })
	for _, s in { -1, 1 } do
		P.pero(d, "Tail", x + s * 0.4, y - 0.6, z, { 0, 24, -s * 36 }, 2.8, 1.1, { { 3.2, MORE }, { 3, TYRKYS } })
		P.pero(d, "Tail", x + s * 0.6, y - 1, z + 0.5, { 0, 24, -s * 76 }, 2.3, 1, { { 2.8, KRAL }, { 1.8, MORE } })
	end
	return P.hotovo(d, 27.6, 15.6)
end

-- Hlava dospele selmy: uzsi, s cumakem, vaznymi tmavymi linkami nad ocima a znakem trojzubce na cele.
-- y, z = stred spodku hlavy
local function hlavaSelmy(d: P.Dily, y: number, z: number, zari: boolean)
	local tvar = z - 4.8
	local od = #d + 1
	P.kvadr(d, "Cheek", SVETLA, 4.7, y - 0.6, z - 1.6, 2.6, 4.6, 5.2, { -8, 0, -6 })
	P.kvadr(d, "Cheek", KRAL, 5.2, y + 0.4, z + 2, 2, 5, 4, { -8, 0, 0 })
	P.kvadr(d, "Brow", NAMOR, 3.2, y + 4.7, tvar - 0.3, 5, 1.4, 1.6, { -8, 0, 22 })
	P.kvadr(d, "Brow", SVETLA, 3.5, y + 6, tvar + 0.6, 5.4, 1.7, 2.6, { -10, 0, 24 })
	P.pero(d, "Whisker", 2.6, y + 0.9, tvar - 2.6, { -14, 0, -74 }, 0.55, 0.55, { { 5, KREM }, { 4, KREM } })
	P.pero(d, "Whisker", 2.6, y - 0.1, tvar - 2.4, { -18, 0, -98 }, 0.5, 0.5, { { 4.6, KREM }, { 3, KREM } })
	P.kvadr(d, "Mark", if zari then ZARE else TYRKYS, 1.6, y + 7, tvar - 0.2, 0.9, 2, 0.9, { 0, 0, -14 }, zari)
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", MODRA, 0, y, z, 9.8, 7.8, 9.2)
	P.kvadr(d, "Mask", MODRA, 0, y + 0.3, tvar + 0.4, 8.2, 6.4, 1)
	P.oci(d, 3, y + 2.2, tvar - 0.1, 2.3, 2.5, 0.9)
	-- Cumak: krem, modry hrbet nosu, brada
	P.kvadr(d, "Snout", KREM, 0, y + 0.1, tvar - 1.7, 5.4, 3, 4.4)
	P.kvadr(d, "Snout", SVETLA, 0, y + 2.7, tvar - 1.3, 3.2, 1.3, 4.4, { 0, -12, 0 })
	P.kvadr(d, "Chin", PISEK, 0, y - 1.3, tvar - 1, 4, 1.6, 3.2)
	P.kvadr(d, "Nose", CUMAK, 0, y + 1.9, tvar - 3.8, 2.4, 1.4, 0.9)
	P.kvadr(d, "Smile", CUMAK, 0, y + 0.3, tvar - 3.95, 0.6, 1.7, 0.4)
	P.kvadr(d, "Crown", MODRA, 0, y + 6.8, z - 1.2, 7, 1.8, 7, { 0, 8, 0 })
	P.kvadr(d, "Mark", if zari then ZARE else PENA, 0, y + 5.4, tvar - 0.25, 1.3, 3.8, 0.9, nil, zari)
end

local function selma(): P.Dily
	local d: P.Dily = {}
	-- Predni nohy
	P.kvadr(d, "Paw", TMAVA, 4.8, 1.8, -6, 3, 8.6, 3.2)
	P.kvadr(d, "Paw", KRAL, 4.8, 9.6, -5.8, 4, 8, 4.8)
	P.kvadr(d, "Paw", MODRA, 5, 11.4, -6.9, 3.9, 3.4, 3.4, { 0, 8, 0 })
	P.kvadr(d, "Paw", KRAL, 4.8, 3.6, -7.5, 2.3, 4, 1)
	P.kvadr(d, "Paw", SVETLA, 4.8, 0, -6.9, 4.2, 2.3, 5.2)
	P.pero(d, "Paw", 5.4, 9.6, -4.4, { -24, 62, 0 }, 1, 2.4, { { 2.8, MORE }, { 2.4, TYRKYS } })
	for i = -1, 1 do
		P.kvadr(d, "Toe", KREM, 4.8 + i * 1.35, 0.2, -9.7, 0.9, 1.1, 0.8)
	end
	-- Zadni nohy: stehno, zalomene berce, tlapa
	P.kvadr(d, "Paw", KRAL, 4.8, 10.4, 9, 4, 9, 7.4, { 0, -14, 0 })
	P.kvadr(d, "Paw", TMAVA, 4.7, 5.6, 11.2, 3, 6.4, 4, { 0, 24, 0 })
	P.kvadr(d, "Paw", TMAVA, 4.7, 1.6, 12.4, 2.6, 5.6, 2.8)
	P.kvadr(d, "Paw", SVETLA, 4.7, 0, 11.2, 3.9, 2.1, 5.2)
	for i = -1, 1 do
		P.kvadr(d, "Toe", KREM, 4.7 + i * 1.25, 0.2, 8.4, 0.8, 1, 0.8)
	end
	bok(d, "Paw", MODRA, KRAL, { pocet = 2, x = 6.6, y = 14, z = 7.8, krok = 2.8, vyska = 3.8, zvednuti = -0.5 })
	-- Ramena a boky ze supin
	P.kvadr(d, "Belly", MODRA, 4.6, 15.4, -5.4, 3, 8.6, 6.8, { 0, -8, 5 })
	bok(d, "Belly", SVETLA, MODRA, { pocet = 3, x = 6.2, y = 20, z = -7.6, krok = 2.3, vyska = 3.7, prohnuti = 0.1 })
	bok(d, "Belly", MODRA, KRAL, { pocet = 3, x = 6.2, y = 17, z = -7.4, krok = 2.3, vyska = 3.7, prohnuti = 0.1 })
	bok(d, "Belly", MODRA, SVETLA, { pocet = 4, x = 4.2, y = 20.4, z = 0.2, krok = 2.9, vyska = 3.4 })
	bok(d, "Belly", KRAL, TMAVA, { pocet = 3, x = 4.6, y = 17.4, z = 0, krok = 2.9, vyska = 3.6 })
	-- Prsni ploutve daleko do stran
	for i = 0, 2 do
		paprsek(d, "Wing", 5.6, 21 - i * 1.4, -2.6 + i * 0.7, { -26 - i * 5, 0, -72 - i * 22 }, { delka = 14.6 - i * 2.6, sirka = 4.6, tloustka = 1, koren = KRAL, blana = if i == 1 then 0x3CC8D8 else MORE, spicka = PENA })
	end
	-- Ploutevni limec u korene krku, sklopeny dozadu
	for i = 0, 1 do
		paprsek(d, "Ruff", 3, 26.4 + i * 1.8, -7.6 - i * 0.6, { -50, 0, -92 + i * 40 }, { delka = 7.4, sirka = 3.6, tloustka = 0.9, koren = TMAVA, blana = if i == 0 then MORE else 0x3CC8D8, spicka = PENA })
	end
	P.zrcadlit(d)

	P.kvadr(d, "Body", KRAL, 0, 14.8, 2.4, 7.4, 9, 20)
	P.kvadr(d, "Belly", MODRA, 0, 13.8, -5.6, 9.4, 12, 8)
	P.kvadr(d, "Belly", MODRA, 0, 16, 9.4, 8.2, 7.6, 6)
	P.kvadr(d, "Spine", TMAVA, 0, 23.2, 2.4, 4.4, 1.6, 17)
	-- Kremova naprsenka ve stupnich, dole do spice
	P.kvadr(d, "Chest", PISEK, 0, 12.8, -9.8, 2.6, 3.8, 1.2, { 0, 8, 0 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 15.2, z = -10.1, sirka = 2.4, vyska = 4.2, tloustka = 1.4, zvednuti = 0.8, dozadu = 0.2, sklon = 8 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 18.6, z = -10.4, sirka = 2.4, vyska = 4.4, tloustka = 1.6, zvednuti = 0.8, dozadu = 0.2, sklon = 5 })

	-- Krk sikmo vpred (patri k telu, hlava se otaci nahore)
	retez(d, "Ruff", 0, 21.6, -6.4, { { 5, -42, 7, 7.4, MODRA }, { 5, -32, 5.8, 6.4, KRAL }, { 5, -22, 5, 5.6, MODRA } })
	retez(d, "Chest", 0, 21, -9, { { 5, -42, 4.8, 3.4, KREM }, { 4.6, -32, 4.2, 3.2, PISEK }, { 3.4, -22, 3.6, 3, KREM } })
	local hlava = #d + 1
	paprsek(d, "Ear", 3.8, 39.6, -13, { -30, 0, -46 }, { delka = 8.6, sirka = 3.6, tloustka = 1.1, koren = KRAL, blana = TYRKYS, spicka = TMAVA })
	paprsek(d, "Ear", 4.4, 37.2, -12.4, { -38, 0, -78 }, { delka = 7, sirka = 3.2, tloustka = 1, koren = KRAL, blana = MORE, spicka = PENA })
	P.zrcadlit(d, hlava)
	hlavaSelmy(d, 33.4, -15.6, false)
	P.zvetsit(d, hlava, 0, 33.4, -13.6, 1.16)
	-- Hreben: na temeni, na krku a na zadech, vsechno sklopene dozadu
	for i = 0, 2 do
		paprsek(d, "Crest", 0, 41 - i * 1.6, -16 + i * 2.8, { 0, 34 + i * 20, 0 }, { delka = 11 - i * 1.4, sirka = 4, tloustka = 1.1 - (i % 2) * 0.2, koren = KRAL, blana = if i == 1 then 0x3CC8D8 else MORE, spicka = PENA, svisla = true })
	end
	for i = 0, 1 do
		P.pero(d, "Spine", 0, 31.4 - i * 4.6, -10.8 + i * 2.6, { 0, 56 - i * 6, 0 }, 1.3 - i * 0.2, 3.6, { { 3, KRAL }, { 2.4, MORE } })
	end
	for i = 0, 2 do
		P.pero(d, "Spine", 0, 24, -1 + i * 4.4, { 0, 44 + i * 6, 0 }, 1.7 - i * 0.32, 3.8, { { 3.2 - i * 0.3, KRAL }, { 2.6, MORE } }, 0.1)
	end

	-- Dlouhy ocas daleko za telo, na konci ploutev
	local x, y, z = retez(d, "Tail", 0, 20.6, 11, { { 6, 104, 5.4, 5.4, KRAL }, { 6, 98, 4.6, 4.6, MODRA }, { 6, 84, 4, 4, KRAL }, { 6, 62, 3.4, 3.4, MODRA }, { 5, 38, 2.8, 2.8, KRAL } })
	for i = 0, 1 do
		P.pero(d, "Tail", 0, 21.4 - i * 1, 15.4 + i * 7, { 0, 62 - i * 6, 0 }, 1.3 - i * 0.2, 3.2, { { 2.4, TMAVA }, { 2, MORE } })
	end
	for _, s in { -1, 1 } do
		for i = 0, 1 do
			paprsek(d, "Tail", x + s * (0.4 + i * 0.4), y - 0.8 - i * 0.6, z + i * 0.7, { 0, 26, -s * (28 + i * 40) }, { delka = 11.6 - i * 3, sirka = 4.4, tloustka = 1.1, koren = TMAVA, blana = if i == 0 then MORE else 0x3CC8D8, spicka = PENA })
		end
	end
	return P.hotovo(d, 50.6, 19.2)
end

local function vladce(): P.Dily
	local d: P.Dily = {}
	-- Predni nohy rozkrocene
	P.kvadr(d, "Paw", TMAVA, 10.4, 3.6, -9.6, 5.2, 13, 5.6)
	P.kvadr(d, "Paw", KRAL, 10.2, 15.4, -9.4, 7, 13, 8.2)
	P.kvadr(d, "Paw", MODRA, 10.6, 19, -11.2, 6.6, 5, 5.6, { 0, 8, 0 })
	P.kvadr(d, "Paw", MODRA, 10.6, 15, -11.3, 5.8, 4.6, 5, { 0, 9, 0 })
	P.kvadr(d, "Paw", KRAL, 10.4, 6, -12.2, 4, 7, 1.6)
	P.kvadr(d, "Paw", SVETLA, 10.6, 0, -11.4, 7.8, 4.2, 9.4)
	for i = 0, 1 do
		P.pero(d, "Paw", 11.4, 17 - i * 5, -7, { -22, 58 + i * 12, 0 }, 1.4, 3.8, { { 5, MORE }, { 3.6, ZARE, true } })
	end
	for i = -1, 1 do
		P.kvadr(d, "Toe", KREM, 10.6 + i * 2.5, 0.3, -16.4, 1.7, 2, 1.4)
	end
	-- Zadni nohy: stehno, zalomene berce, tlapa
	P.kvadr(d, "Paw", KRAL, 9, 16, 13, 6.8, 15, 12, { 0, -14, 0 })
	P.kvadr(d, "Paw", TMAVA, 9.2, 8.6, 17, 5, 10.6, 6.4, { 0, 24, 0 })
	P.kvadr(d, "Paw", TMAVA, 9.4, 2.6, 19, 4.6, 9.2, 4.8)
	P.kvadr(d, "Paw", KRAL, 9.4, 5.2, 16.6, 3.6, 5, 1.4)
	P.kvadr(d, "Paw", SVETLA, 9.4, 0, 17, 7.2, 3.8, 9)
	for i = -1, 1 do
		P.kvadr(d, "Toe", KREM, 9.4 + i * 2.3, 0.3, 12.2, 1.6, 1.8, 1.4)
	end
	bok(d, "Paw", SVETLA, MODRA, { pocet = 2, x = 12.2, y = 23, z = 10.6, krok = 4.4, vyska = 6, zvednuti = -0.8 })
	bok(d, "Paw", MODRA, KRAL, { pocet = 2, x = 12, y = 18.4, z = 12, krok = 4.4, vyska = 6, zvednuti = -0.8 })
	bok(d, "Paw", TMAVA, KRAL, { pocet = 2, x = 11.7, y = 14.6, z = 14.4, krok = 4, vyska = 5.2, zvednuti = -0.8 })
	bok(d, "Paw", KRAL, MODRA, { pocet = 2, x = 13.7, y = 22.4, z = -11.4, krok = 3.8, vyska = 5.4 })
	bok(d, "Paw", TMAVA, KRAL, { pocet = 2, x = 13.5, y = 17.6, z = -11, krok = 3.8, vyska = 5.6 })
	-- Mohutna ramena, uzsi pas
	P.kvadr(d, "Belly", MODRA, 9, 25.6, -8.8, 5.6, 15, 11.4, { 0, -8, 6 })
	bok(d, "Belly", SVETLA, MODRA, { pocet = 3, x = 11.9, y = 33.4, z = -12.4, krok = 3.8, vyska = 6, prohnuti = 0.2 })
	bok(d, "Belly", MODRA, KRAL, { pocet = 3, x = 12.1, y = 28.6, z = -12, krok = 3.8, vyska = 6, prohnuti = 0.2 })
	bok(d, "Belly", MODRA, SVETLA, { pocet = 4, x = 6.8, y = 34, z = 1, krok = 4.4, vyska = 5.4 })
	bok(d, "Belly", KRAL, MODRA, { pocet = 4, x = 7.1, y = 29.6, z = 0.4, krok = 4.4, vyska = 5.6 })
	-- Obri prsni ploutve jako kridla rejnoka
	for i = 0, 2 do
		paprsek(d, "Wing", 9.6, 37 - i * 2.4, -5 + i * 1.6, { -20 - i * 6, 0, -65 - i * 16 }, { delka = 41 - i * 7.4, sirka = 9.8 - i * 0.6, tloustka = 1.6, ostruha = MODRA, koren = TMAVA, blana = if i % 2 == 0 then MORE else 0x3CC8D8, spicka = ZARE, sviti = true })
	end
	-- Limec u korene krku, sklopeny dozadu
	for i = 0, 1 do
		paprsek(d, "Ruff", 5.4, 42.4 + i * 3, -13 - i * 1.4, { -56, 0, -96 + i * 34 }, { delka = 13, sirka = 6.2, tloustka = 1.5, koren = KRAL, blana = if i == 1 then 0x3CC8D8 else MORE, spicka = PENA })
	end
	P.zrcadlit(d)

	P.kvadr(d, "Body", KRAL, 0, 24.6, 3, 12, 14, 33)
	P.kvadr(d, "Belly", MODRA, 0, 22.8, -9, 17.4, 20, 12.6)
	P.kvadr(d, "Belly", MODRA, 0, 26, 14.6, 13.6, 12.4, 10)
	P.kvadr(d, "Spine", TMAVA, 0, 38, 4, 7, 2.8, 26.4)
	P.kvadr(d, "Chest", PISEK, 0, 21, -15.6, 4, 6, 2, { 0, 9, 0 })
	P.rada(d, "Chest", PISEK, { pocet = 3, y = 24.6, z = -16, sirka = 3.7, vyska = 6.4, tloustka = 2.2, zvednuti = 1.2, dozadu = 0.3, sklon = 9 })
	P.rada(d, "Chest", KREM, { pocet = 5, y = 29.4, z = -16.4, sirka = 3.4, vyska = 6.6, tloustka = 2.4, zvednuti = 1.1, dozadu = 0.35, sklon = 7 })
	P.rada(d, "Chest", KREM, { pocet = 3, y = 34.4, z = -16.6, sirka = 4, vyska = 6.6, tloustka = 2.6, zvednuti = 1, dozadu = 0.4, sklon = 3 })
	-- Plachta na zadech, sklopena dozadu
	for i = 0, 3 do
		P.pero(d, "Spine", 0, 38.6, -1 + i * 6, { 0, 36 + i * 8, 0 }, 2.2 - (i % 2) * 0.5, 6.6, { { 7 - i * 0.8, KRAL }, { 5 - i * 0.5, MORE }, { 3.2, ZARE, true } }, 0.12)
	end

	-- Dlouhy krk sikmo vpred
	retez(d, "Ruff", 0, 37, -10, { { 8.4, -42, 12, 12.6, MODRA }, { 8.4, -32, 10, 11, KRAL }, { 8.4, -22, 8.6, 9.6, MODRA } })
	retez(d, "Chest", 0, 36.6, -14.6, { { 8, -42, 8, 5.4, KREM }, { 7.6, -32, 7, 5.2, PISEK }, { 5.6, -22, 6, 5, KREM } })
	for i = 0, 2 do
		P.pero(d, "Spine", 0, 56 - i * 6.4, -17.4 + i * 4.4, { 0, 60 - i * 6, 0 }, 1.72 - i * 0.3, 5.6, { { 5, KRAL }, { 4.4, MORE } })
	end
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			P.kvadr(d, "Tail", if i == 1 then KRAL else SVETLA, s * (4.3 - i * 0.55), 30.6 - i * 1.6, 21 + i * 7.6, 1.2, 5.4 - i * 0.7, 5.4, { 0, 14 - i * 8, s * 8 })
			P.kvadr(d, "Ruff", if i == 1 then SVETLA else KRAL, s * (6 - i * 0.9), 39.4 + i * 6, -14 - i * 4.2, 1.2, 5.6 - i * 0.6, 5.4 - i * 0.5, { 0, -36 + i * 7, s * 6 })
		end
	end
	local hlava = #d + 1
	paprsek(d, "Ear", 3.8, 62.2, -22.4, { -34, 0, -48 }, { delka = 13, sirka = 4, tloustka = 1.2, koren = KRAL, blana = TYRKYS, spicka = ZARE, sviti = true })
	paprsek(d, "Ear", 4.4, 59.8, -21.8, { -42, 0, -80 }, { delka = 9, sirka = 3.4, tloustka = 1.1, koren = KRAL, blana = MORE, spicka = ZARE, sviti = true })
	P.zrcadlit(d, hlava)
	hlavaSelmy(d, 56, -25, true)
	-- Hrebenova koruna
	for i = 0, 3 do
		paprsek(d, "Crest", 0, 63.6 - i * 1.5, -26 + i * 2.5, { 0, 56 + i * 12, 0 },
			{ delka = 15.4 - i * 1.2, sirka = 4.6, tloustka = 1.5 - i * 0.17, ostruha = KRAL, koren = TMAVA, blana = if i % 2 == 0 then MORE else 0x3CC8D8, spicka = ZARE, sviti = true, svisla = true, mezera = if i % 2 == 1 then 1.2 else nil })
	end
	P.zvetsit(d, hlava, 0, 56, -22.6, 1.56)

	-- Dlouhy ocas dozadu a obloukem vzhuru, velka ocasni ploutev
	local x, y, z = retez(d, "Tail", 0, 34, 17, { { 8, 106, 9, 9, KRAL }, { 8, 101, 7.8, 7.8, MODRA }, { 8, 86, 6.8, 6.8, KRAL }, { 7.4, 64, 5.8, 5.8, MODRA }, { 7.6, 44, 5, 5, KRAL }, { 6.6, 22, 4.2, 4.2, MODRA } })
	for i = 0, 2 do
		P.pero(d, "Tail", 0, 35 - i * 1.8 + math.max(0, i - 1) * 1.6, 22.4 + i * 7.4, { 0, 64 - i * 10, 0 }, 1.9 - (i % 2) * 0.4, 4.6, { { 4.4, TMAVA }, { 3.6, MORE } })
	end
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			paprsek(d, "Tail", x + s * (0.6 + i * 0.4), y - 1 - i, z + i * 0.9, { 0, 6, -s * (30 + i * 27) }, { delka = 22 - i * 4.4, sirka = 7.4, tloustka = 1.7, ostruha = KRAL, koren = TMAVA, blana = if i == 1 then 0x3CC8D8 else MORE, spicka = ZARE, sviti = true, mezera = if i == 1 then 1.6 else nil })
		end
	end
	return P.hotovo(d, 82, 20.2)
end

local PODOBY = { mlade, stene, selma, vladce }

function PetiPuddlefin.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiPuddlefin
