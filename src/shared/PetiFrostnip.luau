--!strict
-- Frostnip, ledovy tulen (styl predlohy autora 24. 12.): 1 kulate mlade s jednim krystalkem, 2 tulen na kratkych
-- ploutvich s prvnimi krystaly a zoubky, 3 mroz na dlouhych nohou s hlavou na krku pred hrudi, 4 ledovy vladce
-- s korunou, krystaly z ramen a zdvizenym ocasem. Stoji na ctyrech: dolni casti nohou jsou Paw, ramena a stehna
-- patri k telu (pri spanku klesnou s nim). Pomocnici: PetiStavba.
local P = require(script.Parent.PetiStavba)

local PetiFrostnip = {}

local BILA, BLEDA, LEDOVA = 0xF6FCFF, 0xCDF1FF, 0xA6DDF8
local SVETLA, MODRA, TMAVA, NAMOR = 0x78BDF2, 0x4C92E2, 0x3270C6, 0x25509A
local KREM, PISKOVA, NOS = 0xFFF1CF, 0xEAD7AE, 0x1E2238
local KRYSTAL, HLOUBKA, ZAR = 0x8EE9FF, 0x4FAEF2, 0x35F7F0

-- Ledovy krystal: tmavsi pata, svetly stred, bila nebo svitiva spicka. mezera = spicka odletuje.
local function krystal(d: P.Dily, jmeno: string, x: number, y: number, z: number, uhly: P.Uhly, sirka: number, delka: number, zari: boolean?, mezera: number?)
	P.pero(d, jmeno, x, y, z, uhly, sirka, sirka, {
		{ delka * 0.45, HLOUBKA }, { delka * 0.33, KRYSTAL }, { delka * 0.22, if zari then ZAR else BILA, zari },
	}, 0.2, mezera)
end

-- Rada chlupu pres hrbet a boky jako stresni tasky. Osa rady je v bode y, z, sklon = o kolik stupnu klesa
-- dozadu, rx a ry = polomery trupu, rozsah = krajni uhel od hrbetu. barvy jdou od hrbetu k bokum.
type Tasky = { pocet: number, y: number, z: number, sklon: number, rx: number, ry: number, rozsah: number, sirka: number, delka: number, tloustka: number, barvy: { number } }
local function tasky(d: P.Dily, t: Tasky)
	for i = 1, t.pocet do
		local o = (i - 1) / (t.pocet - 1) * 2 - 1
		local a = o * t.rozsah
		local ven = if i % 2 == 0 then 0.35 else 0
		local ox, oy, oz = P.smer({ 0, t.sklon, 0 }, (t.rx + ven) * math.sin(math.rad(a)), (t.ry + ven) * math.cos(math.rad(a)), 0)
		local barva = t.barvy[math.min(#t.barvy, 1 + math.floor(math.abs(o) * #t.barvy))]
		P.kvadr(d, "Shell", barva, ox, t.y + oy - t.tloustka / 2, t.z + oz, t.sirka, t.tloustka, t.delka, { 0, t.sklon - 7, -a })
	end
end

-- Ploutev z prstu do vejire po zemi. prsty = { ry, delka }: rx = -90 dopredu, ry zaporne ven doprava
local function ploutev(d: P.Dily, x: number, y: number, z: number, prsty: { { number } }, sirka: number, tloustka: number, zari: boolean?)
	for i, prst in prsty do
		local k = prst[2]
		local clanky: { P.Clanek } = { { k * 0.7, if i % 2 == 0 then MODRA else TMAVA }, { k * 0.3, KRYSTAL } }
		if zari then
			clanky = { { k * 0.48, if i % 2 == 0 then MODRA else TMAVA }, { k * 0.32, SVETLA }, { k * 0.2, ZAR, true } }
		end
		P.pero(d, "Paw", x, y + (i % 2) * 0.4, z, { prst[1], -91, 0 }, sirka, tloustka, clanky, 0.08)
	end
end

-- Rada chlupu na hrudi, barvy jdou od stredu ke krajum
local function hrud(d: P.Dily, barvy: { number }, r: P.Rada)
	local od = #d
	P.rada(d, "Chest", barvy[1], r)
	for i = 1, r.pocet do
		d[od + i].rgb = barvy[math.min(#barvy, 1 + math.floor(math.abs(i - (r.pocet + 1) / 2)))]
	end
end

-- Noha od lokte k zemi a ploutev misto tlapy. uhel = rozkroceni ve stupnich, x a vrch = horni konec
type Koncetina = { x: number, vrch: number, z: number, uhel: number, sirka: number, hloubka: number, prsty: { { number } }, prst: number, zari: boolean? }
local function noha(d: P.Dily, n: Koncetina)
	local smer = { 0, 0, n.uhel - 180 }
	local delka = (n.vrch - n.sirka * 0.3) / math.cos(math.rad(n.uhel))
	P.pero(d, "Paw", n.x, n.vrch, n.z, smer, n.sirka, n.hloubka, { { delka * 0.52, MODRA }, { delka * 0.48, TMAVA } }, 0.14)
	-- Svetla srst pres vnejsi stranu
	P.pero(d, "Paw", n.x + n.sirka * 0.46, n.vrch - n.sirka * 0.1, n.z - n.hloubka * 0.2, smer, n.sirka * 0.32, n.hloubka * 0.56, { { delka * 0.4, SVETLA } })
	if n.zari then
		P.pero(d, "Paw", n.x + math.sin(math.rad(n.uhel)) * n.vrch * 0.4 + n.sirka * 0.42, n.vrch * 0.6, n.z - n.hloubka * 0.04, smer, n.sirka * 0.26, n.hloubka * 0.6, { { delka * 0.3, MODRA } })
	end
	-- Ploutvovity lem vzadu: listy pod sebou, dolu kratsi
	for i, vys in { 0.7, 0.52, 0.34 } do
		local k = n.vrch * (0.44 - i * 0.05)
		local konec: { P.Clanek } = if n.zari and n.z < 0 then { { k * 0.7, if i == 2 then MODRA else SVETLA }, { k * 0.3, ZAR, true } } else { { k, if i == 2 then MODRA else SVETLA } }
		P.pero(d, "Paw", n.x + math.sin(math.rad(n.uhel)) * n.vrch * (1 - vys) + n.sirka * (0.2 + i * 0.04), n.vrch * vys, n.z + n.hloubka * 0.2, { 30 + i * 5, 122 - i * 4, 0 }, n.sirka * 0.3, n.hloubka * 0.62, konec)
	end
	local pata = n.x + math.sin(math.rad(n.uhel)) * delka
	P.kvadr(d, "Paw", TMAVA, pata, n.prst * 0.12, n.z, n.sirka * 1.12, n.prst * 0.72, n.hloubka * 1.06, { -7, 0, 0 })
	ploutev(d, pata, n.prst * 0.28, n.z, n.prsty, n.prst, n.prst * 0.44, n.zari)
end

local function mlade(): P.Dily
	local d: P.Dily = {}
	-- Ploutvicky misto nozek
	P.kvadr(d, "Paw", MODRA, 3.9, 0.9, -2.2, 3, 2.2, 3.2)
	P.kvadr(d, "Paw", SVETLA, 4.7, 0, -3.4, 3.8, 1.3, 3.8, { -24, 0, 0 })
	P.kvadr(d, "Paw", KRYSTAL, 5.5, 0, -5.2, 3.2, 1, 1.4, { -24, 0, 0 })
	P.kvadr(d, "Paw", MODRA, 3.6, 0, 6.2, 3.2, 1.8, 3.4, { -30, 0, 0 })
	-- Tvare pres roh
	P.kvadr(d, "Cheek", BILA, 5.2, 5, -4.4, 3, 3.4, 6)
	P.kvadr(d, "Cheek", LEDOVA, 5.7, 7, -0.8, 1.6, 4, 3.4)
	P.kvadr(d, "Cheek", BILA, 5.8, 11, -4.6, 1.2, 1.4, 2.8)
	P.kvadr(d, "Belly", MODRA, 4.2, 2.2, 3, 1.8, 3, 6)
	P.kvadr(d, "Belly", SVETLA, 4.2, 4.8, 2.4, 1.5, 1.6, 4)
	-- Zadni ploutvicky
	P.kvadr(d, "Tail", MODRA, 1.5, 3, 9.2, 2.4, 1.3, 3.4, { 24, -22, 0 })
	P.kvadr(d, "Tail", KRYSTAL, 2.4, 4, 11.4, 2.4, 1.1, 2.2, { 24, -22, 0 })
	P.kvadr(d, "Snout", KREM, 1.35, 5.6, -9, 2.6, 2.2, 1.6)
	P.zrcadlit(d)

	P.kvadr(d, "Body", LEDOVA, 0, 1.3, 1.6, 9, 6, 12.4)
	P.kvadr(d, "Belly", BLEDA, 0, 6.2, 3.8, 6.8, 1.7, 7)
	P.kvadr(d, "Chest", KREM, 0, 1.5, -4.8, 5.8, 3.4, 1.2)
	P.kvadr(d, "Shell", SVETLA, 1.5, 7.4, 5, 2, 0.9, 2)
	P.kvadr(d, "Shell", SVETLA, -1.6, 7.4, 3.8, 1.6, 0.8, 1.6)

	P.kvadr(d, "Head", BLEDA, 0, 4.9, -3.4, 12, 8.8, 9.2)
	P.kvadr(d, "Cheek", BLEDA, 0, 5.2, -3.4, 10.8, 8.2, 10.4)
	P.kvadr(d, "Mask", BILA, 0, 4.8, -8.3, 8.8, 2.6, 1)
	P.kvadr(d, "Mask", BILA, 0, 11.2, -8.5, 3.4, 1.4, 0.8)
	P.oci(d, 3.8, 6.4, -8.5, 2.8, 3.9, 1.5)
	P.kvadr(d, "Snout", KREM, 0, 5, -8.7, 2.6, 1.4, 1.4)
	P.kvadr(d, "Nose", NOS, 0, 7.3, -9.7, 1.9, 1.2, 1)
	P.kvadr(d, "Smile", TMAVA, 0, 5.9, -9.75, 0.6, 1.4, 0.5)
	-- Crown je jediny a uprostred: pri lihnuti na nem sedi skorapka
	P.kvadr(d, "Crown", BILA, 0, 13.6, -3.4, 9.8, 1.4, 7.8)
	P.kvadr(d, "Tuft", BLEDA, -0.8, 14.8, -2.8, 5.4, 0.9, 5)
	-- Jediny krystalek
	P.pero(d, "Crystal", 0.4, 15.2, -3.2, { 0, 8, -6 }, 2.6, 2.6, { { 2.3, HLOUBKA }, { 1.8, KRYSTAL }, { 1.3, BILA } }, 0.22)
	P.kvadr(d, "Crystal", HLOUBKA, -1.6, 15.2, -2.2, 1.5, 1.7, 1.5)
	P.kvadr(d, "Nape", LEDOVA, 0, 9.4, 1.5, 8, 3, 0.9)
	P.kvadr(d, "Nape", SVETLA, 2.4, 9, 1.8, 1.8, 1.6, 0.7)
	return P.hotovo(d, 20.5, 15)
end

local function mlady(): P.Dily
	local d: P.Dily = {}
	-- Kratke nohy s ploutvemi
	P.pero(d, "Paw", 3.7, 6.2, -2.4, { 0, 0, -168 }, 3, 3.4, { { 3, SVETLA }, { 2.8, MODRA } }, 0.06)
	P.pero(d, "Paw", 3.4, 5.6, 8, { 0, 0, -170 }, 2.8, 3.2, { { 2.6, MODRA }, { 2.6, TMAVA } }, 0.06)
	for i, k in { { -14, -2.4 }, { -52, -2.4 }, { -30, 8 }, { -68, 8 } } do
		P.pero(d, "Paw", 4.8, 0.95 + (i % 2) * 0.35, k[2], { k[1], -91, 0 }, 2.5, 1.6, { { 2.8, if i > 2 then TMAVA else MODRA }, { 2, KRYSTAL } }, 0.06)
	end
	-- Tvare a boky
	P.kvadr(d, "Cheek", BILA, 4.7, 13.2, -7.2, 2.8, 3.8, 5.2)
	P.kvadr(d, "Cheek", LEDOVA, 5.3, 14.8, -3.8, 1.6, 4.4, 3.8)
	P.kvadr(d, "Belly", MODRA, 3.8, 5.2, 2.8, 1.6, 4, 5, { 3, 0, 4 })
	P.kvadr(d, "Belly", TMAVA, 3.4, 5.4, 7.8, 1.6, 3.6, 5, { 7, 0, 4 })
	-- Ocasni ploutev do V
	P.pero(d, "Tail", 0.8, 9.6, 14.6, { 34, 46, 0 }, 3, 1.5, { { 3.4, MODRA }, { 2.4, SVETLA }, { 1.6, KRYSTAL } })
	P.pero(d, "Tail", 1.2, 9, 14.4, { 66, 62, 0 }, 2.6, 1.4, { { 3.2, TMAVA }, { 2.4, SVETLA } })
	P.kvadr(d, "Snout", KREM, 1.5, 14, -10.8, 2.9, 2.7, 2.8)
	P.kvadr(d, "Fang", BILA, 1.7, 12.3, -11.4, 0.9, 2, 0.9)
	P.zrcadlit(d)

	P.kvadr(d, "Body", SVETLA, 0, 4.6, 3, 7.4, 6.2, 14)
	P.vrstvy(d, "Belly", 0, 0.7, { { LEDOVA, 4.4, 4, -1.8, 8.6, 6.4 }, { BLEDA, 8.2, 3.2, -2.2, 8, 6 } })
	P.kvadr(d, "Chest", KREM, 0, 4.6, -5, 4.6, 3.6, 0.9)
	P.kvadr(d, "Chest", BILA, 0, 7.8, -5.3, 6.4, 2.8, 1.1)
	-- Krk dopredu a nahoru
	P.pero(d, "Ruff", 0, 9, -1.6, { 0, -34, 0 }, 6, 5.6, { { 7, BLEDA } })
	tasky(d, { pocet = 5, y = 7.4, z = 1, sklon = 16, rx = 4, ry = 3.4, rozsah = 88, sirka = 3, delka = 5.4, tloustka = 1.1, barvy = { LEDOVA, SVETLA, MODRA } })
	tasky(d, { pocet = 5, y = 7, z = 5.6, sklon = 8, rx = 3.8, ry = 3.4, rozsah = 88, sirka = 2.9, delka = 5.4, tloustka = 1.1, barvy = { SVETLA, MODRA, TMAVA } })
	P.pero(d, "Tail", 0, 7.6, 8.8, { 0, 72, 0 }, 4.4, 3.6, { { 4, MODRA }, { 3.4, TMAVA } }, 0.16)
	krystal(d, "Spine", 0, 10.4, 1.8, { 0, 36, 0 }, 2.2, 5)
	krystal(d, "Spine", 0, 10, 5.8, { 0, 40, 0 }, 1.8, 3.8)

	P.kvadr(d, "Head", BLEDA, 0, 13.2, -5.6, 10.8, 8.2, 8)
	P.kvadr(d, "Cheek", BLEDA, 0, 13.5, -5.6, 9.6, 7.7, 9.1)
	P.kvadr(d, "Mask", BILA, 0, 13, -9.8, 8, 2.8, 1)
	P.kvadr(d, "Mask", BILA, 0, 19, -9.9, 3.2, 1.6, 0.8)
	P.oci(d, 3.3, 15.4, -10, 2.4, 3.4, 1.2)
	P.kvadr(d, "Snout", BLEDA, 0, 16, -10.6, 2.4, 1.3, 2.2)
	P.kvadr(d, "Nose", NOS, 0, 16.1, -12, 2.1, 1.2, 1.1)
	P.kvadr(d, "Smile", TMAVA, 0, 14.2, -12.15, 0.6, 1.7, 0.5)
	P.kvadr(d, "Beak", PISKOVA, 0, 13, -10.4, 2.6, 1.3, 2)
	P.kvadr(d, "Crown", BILA, 0, 21.2, -5.6, 8.6, 1.3, 6.8)
	P.kvadr(d, "Nape", SVETLA, 0, 15.2, -1.2, 7.2, 4.6, 1)
	krystal(d, "Crystal", 0, 21.9, -5.4, { 0, 22, 0 }, 2.6, 7)
	krystal(d, "Crystal", 2.6, 21.7, -4.8, { 0, 26, -26 }, 2, 4.6)
	krystal(d, "Crystal", -2.6, 21.7, -4.8, { 0, 26, 26 }, 2, 4.6)
	return P.hotovo(d, 28.4, 15.4)
end

-- Hlava dospeleho mroze: mala, zamracena, siroky kremovy cumak a kly. y, z = stred spodku hlavy
local function hlavaMroze(d: P.Dily, y: number, z: number, kel: number, zari: boolean)
	local tvar = z - 5.3
	local od = #d + 1
	P.kvadr(d, "Cheek", BILA, 5, y - 1, z - 2, 2.6, 4.6, 5.6)
	P.kvadr(d, "Cheek", LEDOVA, 5.5, y + 2, z + 1.8, 1.8, 5, 5.4)
	P.pero(d, "Ear", 5.4, y + 6, z - 2, { 24, 74, 0 }, 2.2, 2.4, { { 5, BILA }, { 3, BLEDA } })
	P.pero(d, "Ear", 5.6, y + 2.8, z - 1, { 28, 92, 0 }, 2, 2.8, { { 5, BILA }, { 3, LEDOVA } })
	P.kvadr(d, "Brow", NAMOR, 3.4, y + 6.4, tvar - 0.3, 5.4, 1.4, 1.8, { -8, 0, 22 })
	P.kvadr(d, "Brow", BILA, 3.9, y + 7.8, tvar + 0.6, 5.8, 1.8, 2.8, { -10, 0, 24 })
	-- Cumak ze dvou polstaru, fousky a kly
	P.kvadr(d, "Snout", KREM, 2.45, y - 0.8, tvar - 2.4, 5, 4.6, 6, { -9, 0, 0 })
	P.kvadr(d, "Whisker", NAMOR, 3, y + 1.6, tvar - 5.3, 0.7, 0.7, 0.6)
	P.pero(d, "Whisker", 4.4, y + 1.8, tvar - 4, { 14, 0, -104 }, 0.7, 0.7, { { 4.4, BILA } })
	P.pero(d, "Fang", 2.7, y + 0.2, tvar - 3.6, { 0, 184, 5 }, 1.9, 1.9, {
		{ kel * 0.42, BILA }, { kel * 0.34, BLEDA }, { kel * 0.24, if zari then ZAR else KRYSTAL, zari },
	}, 0.16)
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", BLEDA, 0, y, z, 10.6, 9, 10.4)
	P.kvadr(d, "Nape", LEDOVA, 0, y + 0.8, z + 5, 7, 6.6, 1.6, { 0, -9, 0 })
	P.kvadr(d, "Crown", BILA, 0, y + 7.8, z - 1.4, 6, 2.4, 7.4, { 0, 8, 0 })
	P.oci(d, 3.4, y + 3.9, tvar - 0.1, 2.4, 2.7, 0.9)
	P.kvadr(d, "Snout", BLEDA, 0, y + 2.9, tvar - 1.7, 4, 2.6, 5, { 0, -14, 0 })
	P.kvadr(d, "Nose", NOS, 0, y + 2.6, tvar - 5, 3.2, 1.9, 1.6)
	P.kvadr(d, "Smile", TMAVA, 0, y - 0.6, tvar - 5.3, 0.7, 3, 0.7)
	P.kvadr(d, "Beak", PISKOVA, 0, y - 2, tvar - 1.6, 4, 2, 4)
end

-- Telo o kousek vys nad zem, nohy zustanou
local function zvednout(d: P.Dily, kolik: number)
	for _, a in d do
		if a.jmeno ~= "Paw" then
			a.y += kolik
		end
	end
end

local function samec(): P.Dily
	local d: P.Dily = {}
	noha(d, { x = 8.6, vrch = 18, z = -6.6, uhel = 9, sirka = 5.4, hloubka = 6, prsty = { { 0, 11 }, { -34, 12 }, { -70, 10 } }, prst = 5 })
	noha(d, { x = 6.4, vrch = 17.4, z = 14.6, uhel = 9, sirka = 4.8, hloubka = 5.4, prsty = { { -10, 9 }, { -42, 9.6 }, { -76, 8.2 } }, prst = 4.2 })
	-- Rameno a stehno
	P.kvadr(d, "Ruff", LEDOVA, 8.8, 15.6, -6.6, 5, 11, 8.6, { 0, 6, 10 })
	P.kvadr(d, "Ruff", BLEDA, 9.2, 21.6, -7, 4.6, 6, 6.6, { 0, 10, 16 })
	P.kvadr(d, "Shell", MODRA, 6.6, 14.8, 14.4, 4.4, 9.4, 8, { 0, -8, 8 })
	P.kvadr(d, "Shell", SVETLA, 7.2, 18.6, 13.8, 4, 6, 6, { 0, -14, 12 })
	-- Krystal z ramene a rozevreny ocas
	krystal(d, "Ruff", 10, 25.6, -5, { 0, 30, -48 }, 2.8, 8)
	P.pero(d, "Tail", 1, 23.6, 32.4, { 22, 34, 0 }, 4.6, 2.2, { { 5, MODRA }, { 4, SVETLA }, { 3, KRYSTAL } })
	P.pero(d, "Tail", 1.6, 22.8, 32.4, { 52, 50, 0 }, 4.4, 2, { { 5.6, TMAVA }, { 4.4, SVETLA }, { 3, KRYSTAL } })
	P.pero(d, "Tail", 1.8, 22, 31.6, { 78, 68, 0 }, 4, 1.8, { { 9.8, MODRA } })
	P.zrcadlit(d)

	-- Trup: mohutna hrud, uzky pas, boky. Body je i spodek hrudi, podle nej si lehne.
	P.kvadr(d, "Body", MODRA, 0, 16.6, 4.5, 11, 9.6, 29)
	P.kvadr(d, "Body", LEDOVA, 0, 14.2, -5, 14, 4, 12)
	P.vrstvy(d, "Belly", 0, 1.3, { { LEDOVA, 16.6, 8, -5.2, 17, 14 }, { BLEDA, 24.2, 3.6, -5.2, 13.6, 12 } })
	P.kvadr(d, "Belly", TMAVA, 0, 15.4, 14.6, 12.4, 9.6, 9)
	tasky(d, { pocet = 7, y = 20.4, z = -3.4, sklon = 14, rx = 8.8, ry = 7.8, rozsah = 88, sirka = 5, delka = 8.6, tloustka = 1.6, barvy = { BLEDA, LEDOVA, LEDOVA } })
	tasky(d, { pocet = 5, y = 20.4, z = 3, sklon = 16, rx = 7, ry = 6.6, rozsah = 96, sirka = 5.4, delka = 8.6, tloustka = 1.5, barvy = { LEDOVA, SVETLA, MODRA } })
	tasky(d, { pocet = 5, y = 20, z = 9.4, sklon = 6, rx = 6, ry = 5.8, rozsah = 96, sirka = 4.8, delka = 8.2, tloustka = 1.5, barvy = { SVETLA, MODRA, TMAVA } })
	tasky(d, { pocet = 5, y = 19.6, z = 16.4, sklon = 10, rx = 6.6, ry = 6.2, rozsah = 76, sirka = 4.8, delka = 8, tloustka = 1.5, barvy = { SVETLA, MODRA, TMAVA } })
	-- Ocas daleko za telem
	P.pero(d, "Tail", 0, 20.4, 17, { 0, 88, 0 }, 7.6, 7, { { 6, TMAVA }, { 5.4, MODRA } }, 0.18)
	P.pero(d, "Tail", 0, 20.4, 27, { 0, 66, 0 }, 5, 4.2, { { 7, TMAVA } })
	-- Hrud
	hrud(d, { KREM, KREM, LEDOVA }, { pocet = 4, y = 13.8, z = -11.6, sirka = 3.4, vyska = 4.8, tloustka = 1.6, zvednuti = 0.8, dozadu = 0.35, sklon = 10 })
	hrud(d, { KREM, LEDOVA, LEDOVA }, { pocet = 5, y = 17.4, z = -12.4, sirka = 3.4, vyska = 5, tloustka = 1.7, zvednuti = 0.9, dozadu = 0.35, sklon = 8 })
	hrud(d, { BLEDA }, { pocet = 3, y = 21.4, z = -12.6, sirka = 4.5, vyska = 5, tloustka = 1.8, zvednuti = 0.8, dozadu = 0.35, sklon = 4 })
	-- Krk nese hlavu pred hrudi
	P.pero(d, "Ruff", 0, 23, -8, { 0, -36, 0 }, 8, 8.6, { { 9, LEDOVA }, { 8, BLEDA } }, 0.08)
	tasky(d, { pocet = 5, y = 30.4, z = -12.4, sklon = 56, rx = 4.6, ry = 4.6, rozsah = 100, sirka = 4.4, delka = 6.4, tloustka = 1.4, barvy = { LEDOVA, BLEDA, BILA } })
	tasky(d, { pocet = 5, y = 26.8, z = -9.4, sklon = 48, rx = 5.4, ry = 5.2, rozsah = 100, sirka = 4.8, delka = 6.4, tloustka = 1.4, barvy = { SVETLA, LEDOVA, BLEDA } })
	P.kvadr(d, "Chest", BILA, 0, 25, -15, 5.6, 6, 1.8, { 0, -30, 0 })
	P.kvadr(d, "Chest", BILA, 0, 28.8, -17.6, 5, 5, 1.6, { 0, -34, 0 })
	-- Ledovy hreben, dozadu se sklani
	for _, k in { { 28.3, -2.4, 36, 4, 10.4 }, { 26.6, 4.8, 42, 3.8, 9.6 }, { 25.2, 11.4, 46, 3.4, 8 }, { 24.8, 18, 50, 2.9, 6.4 } } do
		krystal(d, "Spine", 0, k[1], k[2], { 0, k[3], 0 }, k[4], k[5])
	end

	local hlava = #d + 1
	hlavaMroze(d, 35.6, -20.4, 9, false)
	krystal(d, "Crystal", 0, 44, -20.4, { 0, 34, 0 }, 3.2, 10.4)
	for _, s in { -1, 1 } do
		krystal(d, "Crystal", s * 3, 43.4, -19.6, { 0, 38, -s * 26 }, 2.6, 7.6)
	end
	P.pero(d, "Crystal", 0, 42.4, -16, { 0, 60, 0 }, 2.8, 2.8, { { 4.4, HLOUBKA }, { 3.4, KRYSTAL } }, 0.2)
	zvednout(d, 1)
	return P.hotovo(d, 55, 19.8)
end

local function vladce(): P.Dily
	local d: P.Dily = {}
	noha(d, { x = 16.6, vrch = 31, z = -12, uhel = 12, sirka = 9, hloubka = 10, prsty = { { 4, 17.6 }, { -26, 20 }, { -56, 19 }, { -86, 14.6 } }, prst = 7.6, zari = true })
	noha(d, { x = 11.4, vrch = 30.6, z = 24, uhel = 12, sirka = 7.6, hloubka = 8.6, prsty = { { -6, 14 }, { -36, 16 }, { -66, 14.4 } }, prst = 6.8, zari = true })
	P.pero(d, "Paw", 18.4, 22.6, -16.8, { 0, 0, -168 }, 6.4, 1.6, { { 9.4, SVETLA } })
	-- Ramena a stehna
	P.kvadr(d, "Ruff", LEDOVA, 16.2, 26, -12, 8.6, 19, 14.6, { 0, 6, 12 })
	P.kvadr(d, "Ruff", BLEDA, 16.4, 37, -12.6, 8, 10.4, 11.6, { 0, 10, 20 })
	P.kvadr(d, "Shell", MODRA, 11.4, 26, 23.6, 7.4, 16, 14, { 0, -8, 9 })
	P.kvadr(d, "Shell", SVETLA, 12.4, 32.6, 22.4, 6.6, 10, 10.6, { 0, -14, 14 })
	P.kvadr(d, "Ruff", SVETLA, 20.8, 25.4, -15.4, 2.6, 9.6, 6.6, { 0, 6, 14 })
	P.kvadr(d, "Ruff", BILA, 20, 32.4, -8.6, 2.6, 9, 6.6, { 0, 6, 14 })
	P.kvadr(d, "Shell", TMAVA, 15.4, 26.4, 26.4, 2.2, 8.4, 7, { 0, -8, 11 })
	-- Krystaly z ramen miri od tela
	krystal(d, "Ruff", 17, 44, -12, { 0, 14, -48 }, 7, 33, true)
	krystal(d, "Ruff", 18.6, 40, -8, { 0, 28, -74 }, 6, 25, true)
	krystal(d, "Ruff", 13.6, 45.4, -6, { 0, 40, -32 }, 5.4, 21, true)
	P.zrcadlit(d)

	P.kvadr(d, "Body", MODRA, 0, 29.4, 7, 15, 15, 48)
	P.kvadr(d, "Body", LEDOVA, 0, 24.4, -10, 22, 7, 20)
	P.vrstvy(d, "Belly", 0, 2, { { LEDOVA, 29, 12, -10.4, 29, 24 }, { BLEDA, 40.6, 7, -10.4, 23, 20 } })
	P.kvadr(d, "Belly", TMAVA, 0, 27, 24, 19, 15.4, 14)
	tasky(d, { pocet = 7, y = 35, z = -7.6, sklon = 14, rx = 14.6, ry = 13, rozsah = 88, sirka = 8.2, delka = 14, tloustka = 2.4, barvy = { BLEDA, LEDOVA, LEDOVA } })
	tasky(d, { pocet = 7, y = 35.4, z = 3, sklon = 20, rx = 10.6, ry = 10.4, rozsah = 100, sirka = 7, delka = 13.6, tloustka = 2.3, barvy = { LEDOVA, SVETLA, MODRA } })
	tasky(d, { pocet = 7, y = 35.4, z = 13.6, sklon = 4, rx = 8.4, ry = 8.6, rozsah = 100, sirka = 6, delka = 13, tloustka = 2.3, barvy = { SVETLA, MODRA, TMAVA } })
	tasky(d, { pocet = 5, y = 34.4, z = 25.4, sklon = 9, rx = 10, ry = 9.4, rozsah = 76, sirka = 7.4, delka = 12.6, tloustka = 2.3, barvy = { SVETLA, MODRA, TMAVA } })
	-- Dlouhy ocas daleko za telem, na konci dva siroke laloky; drzi pod hlavou, at zepredu nesplyvaji
	P.pero(d, "Tail", 0, 35, 25, { 0, 84, 0 }, 11.6, 10.6, { { 13, TMAVA }, { 11, MODRA } }, 0.18)
	P.pero(d, "Tail", 0, 35, 47, { 0, 70, 0 }, 8, 6.4, { { 9, SVETLA } })
	for _, s in { -1, 1 } do
		for i, k in { { 42, 19 }, { 60, 29 }, { 79, 34 }, { 98, 25 } } do
			P.pero(d, "Tail", s * (0.6 + i * 0.6), 38.6 + (i % 2) * 1.2, 54.4 - i * 0.8, { 0, 62, -s * k[1] }, 7.6, 2.8, {
				{ k[2] * 0.44, if i % 2 == 0 then MODRA else TMAVA }, { k[2] * 0.34, SVETLA }, { k[2] * 0.22, ZAR, true },
			}, 0.06)
		end
	end
	-- Hrud
	hrud(d, { KREM, KREM, LEDOVA }, { pocet = 4, y = 23.8, z = -20.8, sirka = 5.4, vyska = 7.6, tloustka = 2.4, zvednuti = 1.3, dozadu = 0.5, sklon = 10 })
	hrud(d, { KREM, KREM, LEDOVA }, { pocet = 5, y = 29.6, z = -22.5, sirka = 5.4, vyska = 7.8, tloustka = 2.6, zvednuti = 1.4, dozadu = 0.5, sklon = 8 })
	hrud(d, { KREM, LEDOVA, BLEDA }, { pocet = 5, y = 35, z = -22.8, sirka = 5.4, vyska = 7.8, tloustka = 2.8, zvednuti = 1.3, dozadu = 0.5, sklon = 5 })
	hrud(d, { BILA, BILA, BLEDA }, { pocet = 4, y = 40.6, z = -21.8, sirka = 5.4, vyska = 7.6, tloustka = 3, zvednuti = 1.1, dozadu = 0.5, sklon = 0 })
	-- Dlouhy krk
	P.pero(d, "Ruff", 0, 40, -14, { 0, -33, 0 }, 14, 14.4, { { 14, LEDOVA }, { 14, BLEDA } }, 0.12)
	tasky(d, { pocet = 5, y = 57, z = -22.6, sklon = 58, rx = 7.4, ry = 7, rozsah = 104, sirka = 7, delka = 9, tloustka = 2, barvy = { LEDOVA, BLEDA, BILA } })
	tasky(d, { pocet = 5, y = 51.4, z = -18.6, sklon = 54, rx = 8.6, ry = 8, rozsah = 104, sirka = 8, delka = 9.4, tloustka = 2, barvy = { SVETLA, LEDOVA, BLEDA } })
	tasky(d, { pocet = 5, y = 46, z = -14, sklon = 46, rx = 10.4, ry = 9, rozsah = 100, sirka = 9, delka = 9.6, tloustka = 2, barvy = { SVETLA, LEDOVA, BLEDA } })
	P.kvadr(d, "Chest", BILA, 0, 46, -25.4, 8.6, 9, 2.6, { 0, -28, 0 })
	P.kvadr(d, "Chest", BILA, 0, 52.4, -29, 7.6, 8, 2.4, { 0, -32, 0 })
	-- Hreben po celych zadech, spicky odletuji
	for i, k in { { 48, -4, 34, 6, 20 }, { 45.4, 5, 40, 5.8, 20 }, { 43.4, 14, 44, 5.2, 17 }, { 43, 23, 48, 4.6, 13 } } do
		krystal(d, "Spine", 0, k[1], k[2], { 0, k[3], 0 }, k[4], k[5], true, if i < 4 then 1.6 else nil)
	end

	local hlava = #d + 1
	hlavaMroze(d, 46, -7, 14, true)
	-- Ledova koruna sklonena dozadu, prostredni hrot nejdelsi
	P.kvadr(d, "Crown", HLOUBKA, 0, 54.9, -8, 8.6, 1.9, 8.4, { 0, 4, 0 })
	krystal(d, "Crystal", 0, 55.4, -9.4, { 0, 22, 0 }, 3.6, 11.4, true, 1)
	for _, s in { -1, 1 } do
		krystal(d, "Crystal", s * 3.2, 55, -8.4, { 0, 28, -s * 20 }, 3, 9, true)
		krystal(d, "Crystal", s * 4.8, 54, -5.6, { 0, 42, -s * 42 }, 2.6, 8, true)
	end
	P.zvetsit(d, hlava, 0, 46, -7, 1.38)
	for i = hlava, #d do
		d[i].y += 17.6
		d[i].z -= 24.4
	end
	zvednout(d, 2)
	return P.hotovo(d, 93, 20)
end

local PODOBY = { mlade, mlady, samec, vladce }

function PetiFrostnip.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiFrostnip
