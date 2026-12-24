--!strict
-- Zephyrl podle predlohy autora (24. 12.): 1 kuratko s velkou hlavou, 2 mlady ptak s chocholkou, 3 dravec s dlouhym
-- krkem a slozenymi kridly, 4 nebesky orel s kridly do V. Kazda podoba ma vlastni stavbu. Pomocnici: PetiStavba.
local P = require(script.Parent.PetiStavba)

local PetiZephyrl = {}

local BILA, LEDOVA, BLEDA = 0xF4F5FB, 0xDDF2FF, 0xB4F2FE
local SVETLA, OBLOHA, MODRA, TMAVA, NAMOR = 0x7ADFFA, 0x45B2F1, 0x2F7FCD, 0x2A56A2, 0x22407F
local ZLATA, JANTAR, ORANZ, AZUR = 0xFFBE22, 0xF7AC17, 0xF09A12, 0x27FCEA

local function kuratko(): P.Dily
	local d: P.Dily = {}
	-- Botky
	P.kvadr(d, "Noha", ZLATA, 2.5, 1, 0.2, 1.7, 3.2, 1.7)
	P.kvadr(d, "Noha", ZLATA, 2.5, 0, -0.6, 2.6, 1.3, 3.2)
	P.kvadr(d, "Noha", ORANZ, 2.5, 0, -2.4, 2, 0.8, 0.6)
	-- Kridelko: tri schudky, dozadu tmavsi
	P.kvadr(d, "Wing", SVETLA, 5.6, 4.2, -0.6, 1.8, 3.4, 4.4)
	P.kvadr(d, "Wing", OBLOHA, 6.1, 3.5, 0.4, 1.8, 2.6, 4)
	P.kvadr(d, "Wing", MODRA, 6.4, 3, 1.6, 1.6, 2, 3.6)
	P.kvadr(d, "Wing", TMAVA, 6.3, 3.4, 3.4, 1.1, 1.4, 1.6)
	-- Tvar zepredu i z boku: bila tvar pres roh hlavy, prachova brada
	P.kvadr(d, "Cheek", BILA, 5.3, 7.6, -2.6, 3.4, 3.4, 7)
	P.kvadr(d, "Cheek", BILA, 6, 8.2, 1.2, 1.7, 1.7, 2.6)
	P.kvadr(d, "Cheek", LEDOVA, 6.1, 11, -4.4, 1.5, 1.4, 2.6)
	P.kvadr(d, "Cheek", BLEDA, 6.3, 12.6, 0.6, 1, 1.2, 2)
	P.zrcadlit(d)

	P.kvadr(d, "Body", OBLOHA, 0, 2.6, 0, 9.6, 5.4, 7.6)
	P.vrstvy(d, "Belly", 0, 0.9, { { OBLOHA, 2.1, 1.6, 0, 8.4, 7.8 }, { SVETLA, 3.4, 3.4, 0, 10.4, 9 } })
	P.kvadr(d, "Belly", SVETLA, 0, 6.6, 0, 9, 1.4, 7.6)
	P.kvadr(d, "Chest", BILA, 0, 3.2, -4.5, 5, 1.4, 0.8)
	P.kvadr(d, "Chest", BILA, 0, 4.4, -4.6, 6.8, 2, 0.8)
	P.kvadr(d, "Chest", LEDOVA, 0, 6.2, -4.4, 4.6, 1.2, 0.8)

	P.kvadr(d, "Head", SVETLA, 0, 7.8, 0, 13, 7.4, 10)
	P.kvadr(d, "Cheek", SVETLA, 0, 8, 0, 11.8, 7, 11.2)
	P.kvadr(d, "Mask", LEDOVA, 0, 10.4, -5.3, 11.4, 2.4, 0.8)
	P.kvadr(d, "Mask", BILA, 0, 7.6, -5.4, 9, 3, 1)
	P.kvadr(d, "Mask", BLEDA, 0, 12.6, -5.3, 4, 1, 0.8)
	P.oci(d, 4, 9, -5.6, 2.9, 3.9, 1.5)
	P.kvadr(d, "Beak", ZLATA, 0, 9.2, -6.8, 2.6, 1.5, 2.6)
	P.kvadr(d, "Beak", ORANZ, 0, 8.4, -6.4, 2, 0.9, 1.9)
	-- Cepicka se schody a chomacek
	P.kvadr(d, "Crown", BLEDA, 0, 14.4, 0, 12.2, 1.8, 10)
	P.kvadr(d, "Tuft", SVETLA, 0.3, 15.6, 0.6, 7, 1.4, 6)
	P.kvadr(d, "Tuft", SVETLA, 0.8, 16.6, 0.8, 3, 2, 3)
	P.kvadr(d, "Tuft", OBLOHA, 1.7, 16.6, 2.4, 2.4, 1.2, 2.6)
	P.kvadr(d, "Tuft", BLEDA, -2.6, 16, -1.4, 2.4, 1.1, 2.4)
	-- Zatylek a ocasek
	P.rada(d, "Nape", OBLOHA, { pocet = 3, y = 11.4, z = 5.5, sirka = 2.6, vyska = 2.6, tloustka = 0.9, zvednuti = 0.9, dozadu = 0, sklon = 0 })
	P.kvadr(d, "Nape", BLEDA, -2.6, 9.2, 5.5, 1.7, 1.4, 0.7)
	P.kvadr(d, "Nape", MODRA, 1.6, 9.4, 5.5, 1.5, 1.3, 0.7)
	P.kvadr(d, "Belly", LEDOVA, -2.8, 4.6, 4.4, 1.5, 1.3, 0.6)
	P.kvadr(d, "Tail", OBLOHA, 0, 4, 4.8, 4.6, 1.8, 2.4)
	P.kvadr(d, "Tail", MODRA, 0, 4.8, 6, 3, 1.6, 2.2)
	P.kvadr(d, "Tail", TMAVA, 0, 5.6, 7, 1.6, 1.4, 1.4)
	-- Telo stoji na nozkach, neni posazene na zemi
	for _, a in d do
		if a.jmeno ~= "Noha" then
			a.y += 1.5
		end
	end
	return P.hotovo(d, 20.1, 14.7)
end

-- Hlava dospeleho dravce: mala, bile tvare a oboci, tmave sikme linky nad ocima, velky zahnuty zobak.
-- y, z = stred spodku hlavy, zobak = kolikrat je zobak vetsi
local function hlavaDravce(d: P.Dily, y: number, z: number, zobak: number)
	local tvar = z - 5
	local od = #d + 1
	P.kvadr(d, "Cheek", BILA, 3.9, y - 1.2, z - 2, 2.6, 4, 5)
	P.kvadr(d, "Cheek", BILA, 4.7, y + 0.6, z + 0.8, 1.6, 3, 3.6)
	P.kvadr(d, "Cheek", LEDOVA, 4.56, y - 2, z - 0.4, 1.6, 2, 3)
	-- Linka nad okem klesa k zobaku, nad ni bile oboci do pera
	P.kvadr(d, "Brow", NAMOR, 3.2, y + 4.7, tvar - 0.5, 5.4, 1.5, 1.8, { -8, 0, 24 })
	P.kvadr(d, "Brow", BILA, 3.7, y + 6.2, tvar + 0.5, 5.8, 1.8, 2.6, { -10, 0, 26 })
	P.zrcadlit(d, od)
	P.kvadr(d, "Head", SVETLA, 0, y, z, 9, 7.6, 9.4)
	P.kvadr(d, "Mask", BILA, 0, y - 0.8, tvar + 0.5, 6.4, 3.2, 1.6)
	P.oci(d, 3, y + 2, tvar - 0.1, 2.3, 2.7, 0.9)
	P.kvadr(d, "Crown", SVETLA, 0, y + 5.6, z - 3, 3.4, 2.6, 5.4, { 0, 20, 0 })
	local spicka = #d + 1
	P.kvadr(d, "Beak", ZLATA, 0, y + 0.4, tvar - 2, 3.8, 3.4, 5, { 0, -12, 0 })
	P.kvadr(d, "Beak", ZLATA, 0, y - 1.6, tvar - 4.8, 3.2, 4, 2.2, { 0, -6, 0 })
	P.kvadr(d, "Beak", 0xFFD251, 0, y + 3.5, tvar - 1.2, 2.6, 0.9, 3.4, { 0, -14, 0 })
	P.kvadr(d, "Beak", ORANZ, 0, y - 0.9, tvar - 1.6, 2.8, 1.4, 3.6)
	P.zvetsit(d, spicka, 0, y + 2.4, tvar, zobak)
end

-- Podoby od juniora vys se kresli ve stovkach: 100 kosticek = vyska mazlicka, cisla se daji cist jako procenta.
local function mlady(): P.Dily
	local d: P.Dily = {}
	-- Nohy: zlata holen, dva prsty, kousek modreho stehna
	P.kvadr(d, "Noha", ZLATA, 8, 3, 1, 5, 12, 5)
	P.kvadr(d, "Noha", ZLATA, 8, 0, -1.4, 10, 4.6, 10)
	P.kvadr(d, "Noha", ZLATA, 5.2, 0, -8, 4, 3.6, 5)
	P.kvadr(d, "Noha", ZLATA, 10.8, 0, -8, 4, 3.6, 5)
	P.kvadr(d, "Noha", ORANZ, 8, 0, 5.4, 4, 3.2, 4)
	P.kvadr(d, "Noha", OBLOHA, 8, 14, 1, 8, 7, 9)
	-- Kridla odstavaji od tela: ramena a tri vrstvy per ven a dozadu
	P.kvadr(d, "Wing", SVETLA, 15.6, 32, -3, 7, 13, 13, { 14, 0, 6 })
	P.pero(d, "Wing", 18, 44, -1, { 30, 122, 0 }, 5.4, 10, { { 15, SVETLA }, { 9, OBLOHA } })
	P.pero(d, "Wing", 18.6, 37.6, -1.6, { 34, 118, 0 }, 5.2, 9.6, { { 14, OBLOHA }, { 13, MODRA } })
	P.pero(d, "Wing", 18.8, 31, -1, { 38, 114, 0 }, 5, 9, { { 13, MODRA }, { 14, NAMOR } })
	P.zrcadlit(d)

	-- Telo je uzsi nez hlava a je pod ni videt cele
	P.kvadr(d, "Body", SVETLA, 0, 19, 0, 23, 30, 20)
	P.kvadr(d, "Belly", OBLOHA, 0, 16.4, 0.6, 18, 6, 16)
	P.kvadr(d, "Belly", SVETLA, 0, 21, 0, 26, 17, 17)
	P.kvadr(d, "Belly", OBLOHA, 0, 21.6, 5.6, 21, 20, 13)
	P.rada(d, "Belly", MODRA, { pocet = 3, y = 34, z = 12.4, sirka = 7, vyska = 8, tloustka = 2.6, zvednuti = 2, dozadu = 0.2, sklon = 8 })
	P.kvadr(d, "Chest", BILA, 0, 28, -10.2, 17, 15, 2.6)
	P.kvadr(d, "Chest", BILA, 0, 22.4, -10.5, 9, 7, 2.6)
	P.kvadr(d, "Chest", LEDOVA, 0, 41, -9.8, 12, 5, 2.4)
	P.kvadr(d, "Nape", SVETLA, 0, 46, 0, 17, 9, 15)
	-- Rozevreny ocasek
	for i = -1, 1 do
		local a = math.abs(i)
		P.pero(d, "Tail", i * 4.2, 24 - a, 9.4, { i * 24, 104 + a * 4, 0 }, 7.6, 3.6, { { 13 - a * 2, if i == 0 then MODRA else OBLOHA }, { 8, if i == 0 then NAMOR else TMAVA } })
	end

	-- Hlava (kresli se mala a pak se zvetsi)
	local hlava = #d + 1
	P.kvadr(d, "Cheek", BILA, 5.2, 14.2, -2.8, 3, 3.6, 6)
	P.kvadr(d, "Cheek", BILA, 5.9, 14.8, 0.8, 1.6, 1.8, 2.4)
	P.kvadr(d, "Cheek", OBLOHA, 6, 17.2, 1.6, 1.2, 3.4, 5)
	P.kvadr(d, "Cheek", BLEDA, 5.9, 21, -2.8, 1, 1.3, 3)
	P.zrcadlit(d, hlava)
	P.kvadr(d, "Head", SVETLA, 0, 14.4, -0.4, 12, 8.6, 8.8)
	P.kvadr(d, "Cheek", SVETLA, 0, 14.6, -0.4, 10.8, 8.2, 9.9)
	P.kvadr(d, "Mask", BILA, 0, 14, -5, 9.6, 2.8, 1)
	P.kvadr(d, "Mask", LEDOVA, 0, 16.6, -5.14, 3, 2.6, 0.8)
	P.kvadr(d, "Crown", OBLOHA, 0, 22.4, 0, 9.8, 1.5, 7.8)
	P.oci(d, 3.5, 16, -5.2, 2.5, 3.7, 1.2)
	P.kvadr(d, "Beak", ZLATA, 0, 15.4, -6.8, 2.8, 1.8, 3.4)
	P.kvadr(d, "Beak", 0xFFD251, 0, 16.9, -6.2, 1.8, 0.7, 2)
	P.kvadr(d, "Beak", ORANZ, 0, 14.6, -6, 2.1, 1, 2)
	-- Chocholka ze stupnu, ktere jdou dozadu
	P.kvadr(d, "Crest", SVETLA, -0.5, 23.4, -2.6, 3.6, 1.9, 3.2)
	P.kvadr(d, "Crest", OBLOHA, 0, 23.4, 0.8, 4.2, 3, 3.6)
	P.pero(d, "Crest", 0.2, 24.6, 1, { 0, 46, 0 }, 3, 2.8, { { 3.8, OBLOHA }, { 3, MODRA } })
	P.pero(d, "Crest", 1.8, 22.6, 2.4, { 24, 62, 0 }, 2.6, 2.4, { { 3.8, MODRA }, { 2.6, TMAVA } })
	P.pero(d, "Crest", -1.8, 22.6, 2.4, { -24, 62, 0 }, 2.6, 2.4, { { 3.8, OBLOHA }, { 2.4, MODRA } })
	P.rada(d, "Nape", OBLOHA, { pocet = 5, y = 17.8, z = 4.8, sirka = 2.1, vyska = 3.4, tloustka = 1, zvednuti = 0.8, dozadu = 0.05, sklon = 8 })
	P.rada(d, "Nape", MODRA, { pocet = 3, y = 15, z = 4.8, sirka = 2.4, vyska = 3.4, tloustka = 1, zvednuti = 0.8, dozadu = 0.05, sklon = 8 })
	P.zvetsit(d, hlava, 0, -4.6, 0, 3.1)
	return P.hotovo(d, 100, 15.4)
end

local function orel(): P.Dily
	local d: P.Dily = {}
	-- Vysoke nohy dal od sebe: zlata holen, modry prechod, stehno
	P.pazour(d, { x = 11, z = 0, prst = 6.4, sirka = 4, rozevreni = 34, barva = ZLATA, spicka = JANTAR, vzadu = true })
	P.kvadr(d, "Noha", ZLATA, 11, 5, 0, 4.8, 11, 4.8)
	P.vrstvy(d, "Noha", 11, 1, { { OBLOHA, 14, 6, 0, 7, 7.4 }, { SVETLA, 19, 13, 0.4, 9.6, 11 } })
	-- Slozene kridlo: visi z ramene a odstava od boku, tri rady dlouhych per dolu dozadu
	P.kvadr(d, "Wing", SVETLA, 19.4, 36, -5, 6, 14, 12, { 8, 0, 8 })
	P.kvadr(d, "Wing", OBLOHA, 20.6, 31, -5, 5.4, 7, 9.4, { 8, 0, 6 })
	for i = 0, 3 do
		P.pero(d, "Wing", 23 + i * 0.6, 50 - i * 1.6, -3 + i * 5, { 19, 140 - i * 6, 0 }, 3.8, 8.4, { { 14, SVETLA }, { 8, if i % 2 == 0 then OBLOHA else SVETLA } })
	end
	for i = 0, 3 do
		P.pero(d, "Wing", 22 + i * 0.55, 43 - i * 1.4, -4 + i * 5, { 19, 143 - i * 6, 0 }, 3.6, 8.2, { { 16, MODRA }, { 10, TMAVA } })
	end
	for i = 0, 4 do
		P.pero(d, "Wing", 21 + i * 0.5, 37 - i * 0.8, -3 + i * 4.4, { 19, 145 - i * 7, 0 }, 3.4, 7.6, { { 16, NAMOR }, { 12 + i * 1.6, if i % 2 == 0 then NAMOR else TMAVA } })
	end
	-- Bily limec pres ramena
	P.kvadr(d, "Ruff", BILA, 13.6, 46, -7, 10, 6, 9, { 10, 0, -14 })
	P.kvadr(d, "Ruff", BILA, 17, 44.6, 2, 8, 6, 10, { 0, 0, -16 })
	P.kvadr(d, "Ruff", LEDOVA, 13.6, 46, 9, 9, 5, 8, { -8, 0, -12 })
	P.zrcadlit(d)

	-- Trup: siroka hrud, dolu se zuzuje do spicky mezi nohama
	P.kvadr(d, "Body", NAMOR, 0, 25, 1, 20, 25, 18)
	P.kvadr(d, "Body", NAMOR, 0, 19, 2, 8, 8, 9)
	P.vrstvy(d, "Belly", 0, 2, { { NAMOR, 22, 6, 1.6, 13, 14 }, { TMAVA, 26.6, 8, 0.4, 21, 20 }, { NAMOR, 33.6, 14, 0, 27, 24 } })
	P.rada(d, "Belly", NAMOR, { pocet = 3, y = 24, z = -8.4, sirka = 6, vyska = 7.4, tloustka = 3, zvednuti = 2, dozadu = 1, sklon = 9 })
	P.rada(d, "Belly", TMAVA, { pocet = 5, y = 29, z = -11.4, sirka = 5.6, vyska = 7.4, tloustka = 3, zvednuti = 1.6, dozadu = 0.7, sklon = 9 })
	P.kvadr(d, "Chest", BILA, 0, 31, -13.4, 5.4, 8, 3, { 0, 7, 0 })
	P.rada(d, "Chest", BILA, { pocet = 3, y = 35.6, z = -13.8, sirka = 6, vyska = 8, tloustka = 3.4, zvednuti = 1.8, dozadu = 0.6, sklon = 7 })
	P.rada(d, "Ruff", BILA, { pocet = 5, y = 41, z = -13.2, sirka = 6, vyska = 8, tloustka = 4, zvednuti = 1.5, dozadu = 0.7, sklon = 3 })
	P.kvadr(d, "Spine", OBLOHA, 0, 43, 5, 21, 5.4, 13)
	P.rada(d, "Spine", TMAVA, { pocet = 3, y = 25.4, z = 12.4, sirka = 6, vyska = 9, tloustka = 2.6, zvednuti = 1.8, dozadu = 0.4, sklon = 8 })
	P.rada(d, "Spine", MODRA, { pocet = 4, y = 32, z = 12.8, sirka = 5.8, vyska = 9, tloustka = 2.6, zvednuti = 1.6, dozadu = 0.4, sklon = 8 })
	P.rada(d, "Spine", OBLOHA, { pocet = 5, y = 39, z = 12.4, sirka = 5.2, vyska = 8.6, tloustka = 2.6, zvednuti = 1.2, dozadu = 0.4, sklon = 8 })
	for i = -1, 1 do
		local a = math.abs(i)
		P.pero(d, "Tail", i * 4, 26 + a, 9, { i * 11, 120 - a * 3, 0 }, 7, 3, { { 17, TMAVA }, { 11, MODRA }, { 7, if i == 0 then SVETLA else OBLOHA } })
	end

	-- Dlouhy krk: modry sloup, zepredu bile kraje
	P.kvadr(d, "Nape", SVETLA, 0, 44, -3, 12.6, 25, 12)
	P.kvadr(d, "Nape", OBLOHA, 0, 46, 3.4, 9.4, 23, 5)
	for _, strana in { -1, 1 } do
		P.kvadr(d, "Nape", BILA, strana * 6, 44, -6.6, 3, 21, 6)
		P.kvadr(d, "Nape", OBLOHA, strana * 5.6, 44, 1.4, 3, 22, 7)
	end
	P.rada(d, "Nape", MODRA, { pocet = 3, y = 51, z = 6.4, sirka = 4, vyska = 7, tloustka = 2, zvednuti = 1.6, dozadu = 0.2, sklon = 9 })
	P.rada(d, "Nape", OBLOHA, { pocet = 3, y = 57, z = 6.4, sirka = 4, vyska = 7, tloustka = 2, zvednuti = 1.6, dozadu = 0.2, sklon = 9 })

	local hlava = #d + 1
	P.pero(d, "Ear", 4.2, 74.6, -5, { 22, 56, 0 }, 2, 2.2, { { 4, BILA }, { 2.8, BILA } })
	P.pero(d, "Ear", 4.8, 71.4, -2.4, { 26, 70, 0 }, 1.8, 2.6, { { 4, BILA }, { 2.4, LEDOVA } })
	P.pero(d, "Crest", 1.8, 74.8, -1.8, { 8, 72, 0 }, 2.6, 2.6, { { 7, SVETLA }, { 4.6, OBLOHA } })
	P.pero(d, "Crest", 3.2, 72.8, 0, { 16, 80, 0 }, 2.4, 2.6, { { 6, OBLOHA }, { 4, MODRA } })
	P.pero(d, "Crest", 3, 69.6, 0.2, { 14, 92, 0 }, 2.4, 2.6, { { 4, MODRA }, { 2.6, TMAVA } })
	P.zrcadlit(d, hlava)
	hlavaDravce(d, 68, -4, 1.05)
	P.pero(d, "Crest", 0, 75.2, -4.4, { 0, 70, 0 }, 3, 2.8, { { 6, SVETLA }, { 5, SVETLA }, { 3, OBLOHA } })
	P.pero(d, "Crest", 0, 75.4, -1.6, { 0, 61, 0 }, 2.5, 2.6, { { 6, OBLOHA }, { 4, SVETLA } })
	P.pero(d, "Crest", 0, 73, 1, { 0, 80, 0 }, 3, 2.8, { { 6, MODRA }, { 3.4, TMAVA } })
	P.zvetsit(d, hlava, 0, 68, -4, 2.15)
	return P.hotovo(d, 97, 19)
end

local function nebesky(): P.Dily
	local d: P.Dily = {}
	-- Rozkroceny postoj: velke party, zlata holen, modry prechod, mohutne stehno
	P.pazour(d, { x = 15, z = 0, prst = 8, sirka = 5, rozevreni = 36, barva = ZLATA, spicka = JANTAR, vzadu = true })
	P.kvadr(d, "Noha", ZLATA, 15, 6, 0, 6, 11.4, 6)
	P.vrstvy(d, "Noha", 15, 1.3, { { OBLOHA, 16, 6, 0.4, 8.6, 9 }, { SVETLA, 21, 4, 0, 9.8, 11 }, { SVETLA, 24.4, 9, -0.4, 12, 14.4 }, { SVETLA, 33, 5, 0, 10, 12 } })

	-- Kridlo: od ramene do strany a teprve pak vzhuru. Kresli se v rovine a cele se pak natoci dozadu.
	local kridlo = #d + 1
	local kroky = { { 13, 47.4, 3 }, { 24, 48, 10 }, { 34, 50.6, 35 }, { 42, 58.4, 42 }, { 49, 67.6, 46 }, { 53.8, 77.2, 57.5 } }
	for i, k in kroky do
		-- Kosticky jsou polozenejsi nez cela hrana, proto tvori schody. Posledni je dlouha a dela hrot
		P.pero(d, "Wing", k[1], k[2], -1 + (i % 2) * 0.4, { 0, 0, k[3] - 90 }, 8.6 - i * 0.2, 6 - i * 0.2, { { if i == #kroky then 15.4 else 12.4, BILA } })
	end
	-- Letky { koren x, y, uhel, delka }: dlouhe a daleko od sebe, u tela dolu, na konci do strany
	local LETKY = { { 18, 46, -170, 20 }, { 25, 47, -149, 26 }, { 32, 49, -130, 34 }, { 39, 55, -113, 31.6 }, { 45, 63, -98, 24.6 }, { 49.6, 71, -84, 19 }, { 51.6, 79, -64, 14.6 } }
	for i, l in LETKY do
		local lichy = i % 2 == 1
		-- Kratke tmave pero pod hranou, za nim svetlejsi do pulky letky a vzadu sama letka
		P.pero(d, "Wing", l[1], l[2], 1.6 + (i % 2) * 0.5, { 0, 0, l[3] }, 8.6, 2.2, { { 7.6, if lichy then NAMOR else 0x274A8F } })
		local dalsi = LETKY[i + 1]
		if dalsi then
			P.pero(d, "Wing", (l[1] + dalsi[1]) / 2, (l[2] + dalsi[2]) / 2, 3.8 + (i % 2) * 0.5, { 0, 0, (l[3] + dalsi[3]) / 2 }, 8, 2, { { (l[4] + dalsi[4]) * 0.2, if lichy then TMAVA else NAMOR } })
		end
		P.pero(d, "Wing", l[1], l[2], 6 + (i % 2) * 0.6, { 0, 0, l[3] }, 9.8, 2.2, { { math.max(l[4] - 17, 2), NAMOR }, { 9.6, if lichy then MODRA else OBLOHA }, { 7.4, AZUR, true } }, 0.02)
	end
	-- Svitiva spicka zabiha po jedne hrane letky dovnitr: pixelovy prechod do L
	for i = kridlo, #d do
		local a = d[i]
		if a.sviti then
			local ox, oy, oz = P.smer({ a.ry, a.rx, a.rz }, -a.sx / 4 - 0.16, -a.sy / 2 - 1.4, -0.16)
			table.insert(d, { jmeno = "Wing", rgb = AZUR, x = a.x + ox, y = a.y + oy, z = a.z + oz, sx = a.sx / 2, sy = 3.4, sz = a.sz, ry = a.ry, rx = a.rx, rz = a.rz, sviti = true })
		end
	end
	P.pootocit(d, kridlo, 14, 1, -30)

	-- Bily limec pres ramena
	P.kvadr(d, "Ruff", BILA, 16.6, 41, -5, 9, 11.4, 11, { 10, 0, -8 })
	P.kvadr(d, "Ruff", BILA, 12, 46, 4, 13, 6, 10, { 0, 0, -12 })
	P.kvadr(d, "Ruff", LEDOVA, 11, 45, 12, 10, 6, 8, { -10, 0, -12 })
	P.kvadr(d, "Belly", SVETLA, 14, 35, -7, 4.4, 7, 8, { 0, 0, 9 })
	P.zrcadlit(d)

	-- Mohutna hrud, uzky pas a spicka mezi nohama
	P.kvadr(d, "Body", NAMOR, 0, 23, 1.4, 13, 27, 15)
	P.kvadr(d, "Body", NAMOR, 0, 18.6, 2, 7, 7, 8)
	P.vrstvy(d, "Belly", 0, 2.4, { { TMAVA, 24, 7, 1.4, 11.6, 14 }, { NAMOR, 30, 7, 0, 18, 20 }, { NAMOR, 36, 13, 0, 30, 24 } })
	P.kvadr(d, "Belly", NAMOR, 0, 33, -5, 17, 15, 24)
	P.kvadr(d, "Belly", NAMOR, 0, 20.4, -4.6, 5, 7.4, 3, { 0, 13, 0 })
	P.rada(d, "Belly", TMAVA, { pocet = 3, y = 24.6, z = -9.6, sirka = 5, vyska = 7.6, tloustka = 3, zvednuti = 2.4, dozadu = 1.4, sklon = 16 })
	P.rada(d, "Belly", NAMOR, { pocet = 5, y = 29.4, z = -14, sirka = 5.2, vyska = 7.6, tloustka = 3, zvednuti = 2.6, dozadu = 1.2, sklon = 14 })
	P.kvadr(d, "Chest", BILA, 0, 28.6, -17.8, 5, 8.4, 3, { 0, 12, 0 })
	P.rada(d, "Chest", BILA, { pocet = 3, y = 33, z = -19.5, sirka = 5.8, vyska = 8, tloustka = 3.4, zvednuti = 3, dozadu = 1.3, sklon = 10 })
	P.rada(d, "Chest", 0xEAF4FF, { pocet = 5, y = 37.6, z = -18.5, sirka = 5.8, vyska = 8, tloustka = 3.6, zvednuti = 2.4, dozadu = 1.2, sklon = 5 })
	P.rada(d, "Ruff", BILA, { pocet = 5, y = 42.4, z = -16.8, sirka = 6, vyska = 7.4, tloustka = 5, zvednuti = 1, dozadu = 1, sklon = -6 })
	P.kvadr(d, "Spine", OBLOHA, 0, 43, 8, 20, 6, 10)
	P.rada(d, "Spine", TMAVA, { pocet = 3, y = 27, z = 12.6, sirka = 6, vyska = 9, tloustka = 2.8, zvednuti = 1.6, dozadu = 0.4, sklon = 8 })
	P.rada(d, "Spine", MODRA, { pocet = 4, y = 32.4, z = 13.6, sirka = 6, vyska = 9, tloustka = 2.8, zvednuti = 1.5, dozadu = 0.4, sklon = 8 })
	P.rada(d, "Spine", OBLOHA, { pocet = 5, y = 38, z = 13.6, sirka = 5.6, vyska = 9, tloustka = 2.8, zvednuti = 1.3, dozadu = 0.4, sklon = 8 })

	-- Krk: samostatny modry sloup mezi limcem a hlavou
	P.kvadr(d, "Nape", SVETLA, 0, 44, -4, 11.6, 24, 11.6)
	P.kvadr(d, "Nape", OBLOHA, 0, 46, 2.6, 8.4, 22, 5)
	for _, strana in { -1, 1 } do
		P.kvadr(d, "Nape", BILA, strana * 5.6, 44, -7.4, 3, 20, 5.6)
		P.kvadr(d, "Nape", OBLOHA, strana * 5.2, 44, 0.6, 3, 21, 6.6)
	end
	P.rada(d, "Nape", MODRA, { pocet = 3, y = 52, z = 5.4, sirka = 3.8, vyska = 7, tloustka = 2, zvednuti = 1.6, dozadu = 0.2, sklon = 9 })

	-- Hlava s dlouhou chocholkou, ktera vlaje dozadu
	local hlava = #d + 1
	P.pero(d, "Ear", 4.4, 74.4, -7, { 24, 54, 0 }, 2.2, 2.6, { { 4, BILA }, { 3.2, BILA } })
	P.pero(d, "Ear", 5, 71, -4, { 28, 70, 0 }, 2, 2.8, { { 4.2, BILA }, { 3, BILA } })
	P.pero(d, "Ear", 4.8, 68, -3.4, { 26, 82, 0 }, 1.8, 2.6, { { 3.6, BILA }, { 2.4, LEDOVA } })
	P.pero(d, "Crest", 2.2, 73.4, -4, { 13, 80, 0 }, 2.8, 2.6, { { 8, SVETLA }, { 7, OBLOHA }, { 4.4, NAMOR }, { 2, NAMOR } }, 0.06, 1.4)
	P.pero(d, "Crest", 3.6, 71.8, -2.4, { 24, 85, 0 }, 2.6, 2.6, { { 7, OBLOHA }, { 5.4, MODRA }, { 4, NAMOR }, { 2, NAMOR } }, 0.06, 1.6)
	P.pero(d, "Crest", 3.6, 69, -1.8, { 22, 97, 0 }, 2.4, 2.6, { { 5.4, MODRA }, { 4.4, TMAVA }, { 2.8, NAMOR } }, 0.08)
	P.zrcadlit(d, hlava)
	hlavaDravce(d, 67, -7, 1.12)
	P.pero(d, "Crest", 0, 73.6, -8.4, { 0, 82, 0 }, 3.6, 3, { { 9, SVETLA }, { 7, BLEDA }, { 7, SVETLA }, { 6, OBLOHA }, { 3.4, NAMOR } }, 0.04)
	P.pero(d, "Crest", 0, 71.2, -4, { 0, 91, 0 }, 3, 2.8, { { 9, OBLOHA }, { 8, MODRA }, { 6, NAMOR } }, 0.06)
	P.zvetsit(d, hlava, 0, 67, -7, 1.85)

	-- Dlouhy vrstveny ocas daleko za telem: bila navrchu, tmava, modra a svetle spicky
	for i = -1, 1 do
		local a = math.abs(i)
		P.pero(d, "Tail", i * 4.4, 32 - a * 0.6, 9, { i * 23, 108, 0 }, 7, 3.6, { { 14, BILA }, { 12 - a * 2, LEDOVA } })
		P.pero(d, "Tail", i * 4.2, 28 - a * 0.4, 9, { i * 26, 106 + a, 0 }, 7.6, 3.4, { { 26, NAMOR }, { 16 - a * 2, if i == 0 then NAMOR else TMAVA } })
		P.pero(d, "Tail", i * 4, 24 + a * 0.6, 8.6, { i * 30, 103 + a, 0 }, 8, 3.2, { { 28, TMAVA }, { 18, MODRA }, { 14, if i == 0 then SVETLA else OBLOHA } })
	end
	return P.hotovo(d, 98.6, 20)
end

local PODOBY = { kuratko, mlady, orel, nebesky }

function PetiZephyrl.dily(faze: number): P.Dily
	return PODOBY[faze]()
end

return PetiZephyrl
