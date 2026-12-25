--!strict
-- Sdilene nastaveni hry (cisla, ceny, casy)
local Config = {
	VERZE = "0.46.0",

	-- Prototyp (autor 24. 12.: "nejdriv prototyp a pak hardenovat"). Vypinace novinek: false = novinka se vubec nespusti.
	-- Co si autor necha, to se zpevni. Zbytek se smaze i s vypinacem.
	PROTOTYP = {
		PARTAK = true, -- mazlicek chodi s hracem
		UKOLY = true, -- denni ukoly na nastence
		POKLADY = true, -- kousky mapy z prekazek a zakopana truhla
		POCASI = true, -- pocasi celeho sveta
		LOV = true, -- Egg Hunt: casovany parkour
		PIRAT = true, -- kapitan trat pokazde priveze a po lovu potopi (false = vsechny tri stoji porad)
		UTOKY = true, -- naucene utoky mazlicku a Training Dojo
		PRANI = true, -- hlazeni mazlicku a jejich prani v bubline (Systems/Prani)
		NAVSTEVY = true, -- okno s ostrovy hracu, srdce ostrova a uvitani hosta (Systems/Navstevy)
		OZDOBY = true, -- ozdoby ostrova v Build (Shared.Dekorace, Systems/Dekorace)
		POZDRAVY = true, -- kolo pozdravu a placnuti dvou hracu (Systems/Pozdravy)
		PRISERY = true, -- prisery na Farmlandu, v dvore u veze je bezpecno (Shared.Dvur, Systems/Prisery)
		POROST = true, -- trava, kere a parezy na parcelach Farmlandu, sekaji se srpem (Shared.Porost, Systems/Porost)
		SKALKY = false, -- vejce na skalkach v mori: autor 24. 12. je chce az s vodnim svetem (docs/Vodni svet)
		RYBARENI = true, -- rybareni v pristavu a na mole u clunu doma (Shared.Ryby, Systems/Rybareni)
	},

	ZLATO = {
		NA_ZACATKU = 100, -- kolik zlata dostane novy hrac
		UKLADAT_KAZDYCH = 120, -- sekund mezi prubeznym ukladanim
	},

	-- ID game passu z Robloxu (Creator Dashboard > Passes). 0 = pass jeste neexistuje.
	PASSY = {
		RYCHLE_LIHNUTI = 2128689668, -- "Fast Hatching": vejce se lihnou 2x rychleji
		DVOJITE_JIDLO = 2129611633, -- "Double Food": sklizen da 2x vic jidla
		DRUHA_LIHEN = 2128233885, -- "Second Hatchery": dve vejce najednou
		-- "Collect All" (zadani autora 20. 12.): tlacitko Collect sebere zlato ze vsech vybehu a hotovou urodu
		-- naraz. Bez passu hrac sbira kliknutim na ikony nad budovami. Dokud je ID 0 (pass jeste neni zalozeny),
		-- funguje tlacitko vsem jako driv (Passy.smi).
		SBER_VSEHO = 0,
	},

	TVOROVE = {
		MAX_LEVEL = 10,
		MAX_HODIN_OFFLINE = 8, -- dele nez tolik hodin se vydelek nehromadi
		-- Faze rustu (zadani autora 20. 12.): od ktere urovne je mazlicek mlade, junior, dospely
		-- a (zadani 24. 12.) nejvyssi podoba Max.
		-- Fazi pocita Druhy.faze z urovne, do profilu se neuklada. Krizit se smi az od junioru.
		FAZE = { 1, 4, 7, 10 },
	},

	-- Kazdy dalsi ostrov pridava pouze dalsi pozemky.
	OSTROVY = {
		-- x, z = stred ostrova v mistnich souradnicich domovskeho (+Z od stredu sveta, +X vpravo od clunu).
		-- Dalsi ostrovy lezi sikmo vlevo a vpravo za rozcestim na konci Farmlandu (napad autora N2, 20. 12.)
		-- a jsou k nemu natocene (Pozemky.stred). Kazdy most z rozcesti meri asi 59 studu (Mosty.delka).
		-- Do 20. 12. lezely v rade za sebou, 165 a 321 studu od domovskeho.
		{ jmeno = "Farmland", cena = 0, x = 0, z = 0 },
		{ jmeno = "Blossom", cena = 18000, x = -85, z = 153 },
		{ jmeno = "Frost", cena = 40000, x = 85, z = 153 },
	},

	-- Zony (zadani autora 19. 12.): ctyri mista vedle sebe plna neporadku.
	-- Zonu hrac koupi, uklidi a teprve pak v ni stavi. Ceny jsou pracovni navrh.
	ZONY = {
		NA_OSTROV = 8, -- parcel na ostrove (rozlozeni je v Shared.Zony); profil pred 20. 12. mel tri pruhy
		-- Parcely prvniho ostrova; zony dalsich ostrovu jsou v cene ostrova. Pracovni ceny, ceka na autora.
		CENY = { 0, 50, 100, 150, 200, 250, 350, 450 },
		GEM_ZA = 3, -- gem je za kazdou treti uklizenou parcelu (drive za kazdy ze tri pruhu)
		KUSU = 8, -- kusu neporadku v jedne zone (polohy jsou v Zony.kus; 7 a 8 lezi hned vedle jineho kusu)
		ODMENA = { 5, 10, 20 }, -- zlato za uklizeny kus podle urovne. Pomocnik na navsteve i majitel dostanou kazdy tolik.
		BEDNA = { ZLATO = 25, ZA_PARCELU = 5, SANCE_GEMU = 0.25 }, -- zakopana bedna: zlato, pridavek za kazdou dalsi parcelu a sance na gem
		DOSAH = 18, -- z jake vzdalenosti jde kus uklidit (study)
	},

	-- Mosty z rozcesti (napad autora N2, 20. 12.): hrac si useky kupuje popořadě u cedule a kazdy se po
	-- zaplaceni postavi sam; po poslednim useku se ostrov odemkne.
	-- Soucet cen useku je cena ostrova (OSTROVY[i].cena). Pravidla jsou v Shared.Mosty.
	MOSTY = {
		CENY = { {}, { 3000, 6000, 9000 }, { 5000, 8000, 11000, 16000 } }, -- radek = ostrov, ke kteremu most vede
	},

	-- Zacatek: novy hrac si u brehu vybere jedno z techto vajec zdarma a donese ho do hradu lihne
	START = { VEJCE = { "ohnivy", "vodni" } },

	-- Hrad lihne (zadani autora 19. 12.): stoji od zacatku a nahore ma capi hnizdo.
	-- Dalsi hnizda a rychlejsi lihnuti se kupuji za gemy. Ceny jsou pracovni navrh.
	HRAD = {
		-- Vez stoji v pravem rohu ostrova zady k brehu, pred ni je bezpecny dvur (Shared.Dvur, 24. 12.)
		X = -30, -- hrac od mola hledi k +Z, vpravo ma -X
		Z = -42,
		OD_CESTY = 5, -- roh veze: vpravo od cesty (x pod -OD_CESTY) a pred touhle hranici (z) se nestavi
		KONEC = -27,
		PUL_SIRKY = 14, -- pudorys veze od jejiho stredu
		PUL_HLOUBKY = 6,
		CENA_HNIZDA = { 10, 30 }, -- gemy za druhe a treti hnizdo (vic lihnuti naraz)
		HNIZDO_ZLATO = 500, -- prvni koupene hnizdo, dokud hrac nema otevrenou jeskyni a gemy nevidi
		RYCHLOST = { -- vylepseni hnizd popořadě: cena v gemech a nasobek casu lihnuti
			{ gemy = 5, nasobek = 0.85 },
			{ gemy = 15, nasobek = 0.7 },
			{ gemy = 40, nasobek = 0.5 },
		},
	},

	-- Gemy: vzacna mena na vylepseni hradu. Ve hre jich je malo, hlavni zdroj maji byt Robuxy.
	GEMY = {
		ZA_PATRO = 1, -- za kazde treti patro dungeonu porazene poprve (Boj.gemy)
		ZA_STRAZCE = 3, -- za prvni vyhru nad strazcem dungeonu
		ZA_BOSSE = 5, -- za prvni vyhru nad bossem
		ZA_NOVY_DRUH = 1, -- za prvni vylihnuti noveho druhu
		ZA_ZONU = 1, -- za dokonceny uklid zony
		-- Developer produkty z Robloxu (Creator Dashboard > Monetization > Developer Products).
		-- id 0 = balicek se zatim neprodava.
		BALICKY = {
			{ id = 0, gemy = 20 },
			{ id = 0, gemy = 60 },
			{ id = 0, gemy = 150 },
		},
	},

	-- Habitaty (zadani autora 19. 12.): domov pro vic mazlicku jednoho zivlu. Hrac je stavi volne na ostrove.
	-- Kdyz je pokladna habitatu plna, objevi se nad nim mince. Cisla jsou pracovni navrh.
	HABITATY = {
		KAPACITA = { 2, 3, 4 }, -- kolik mazlicku se vejde podle urovne
		STRANA = { 18, 22, 26 }, -- strana pudorysu podle urovne v jednotkach stud
		CENY = { 0, 60, 150, 300, 500, 800, 1200 }, -- zlato za prvni, druhy... habitat (dalsi stoji jako posledni)
		VYLEPSENI = { 250, 900 }, -- zlato za uroven 2 a 3
		MINUT = { 20, 60, 240 }, -- na kolik minut vydelku svych mazlicku ma habitat misto
	},

	-- Budovy, ktere si hrac po uklidu prvni zony postavi (zadani autora 19. 12.). Ceny jsou pracovni navrh.
	BUDOVY = {
		LIHEN = 0, -- hrad lihne stoji od zacatku (0.28.0), cena se uz nepouziva
		ZAHONY = { 0, 40, 800, 6000 }, -- cena prvni az ctvrte farmy
		ARENA = 300, -- arena (zadani autora 20. 12.): jedna na hrace, bez ni se ve vezi nebojuje
		CHOVNA = 300, -- chovna (zadani autora 20. 12.): jedna na hrace, bez ni se nekrizi
		DOJO = 200, -- Training Dojo (24. 12.): jedno na hrace, jde postavit s prvnim mazlickem
	},

	-- Farma je domecek s polem (zadani autora 20. 12.). Od 24. 12. ma pet urovni a kazda odemkne dalsi plodinu
	-- (pole `uroven` v Plodiny.SEZNAM). Nova farma ma uroven 1.
	FARMA = {
		VYLEPSENI = { 150, 1500, 8000, 30000 }, -- zlato za uroven 2, 3, 4 a 5
		STARA_UROVEN = 3, -- farma ulozena pred urovnemi: umi vsechno, co se na ni tehdy dalo sazet
		-- Vybava jedne farmy (24. 12.). Kazda ma tri stupne a stupen n potrebuje domek aspon urovne n.
		-- CENY = zlato za stupen 1, 2 a 3, dalsi seznam je ucinek po stupnich.
		KROPENI = { CENY = { 400, 1800, 6000 }, CAS = { 0.9, 0.8, 0.7 } }, -- kolik casu rustu zbyde
		PUDA = { CENY = { 500, 2000, 7000 }, JIDLO = { 1.15, 1.3, 1.5 } }, -- nasobek jidla ze sklizne
		STRASAK = { CENY = { 600, 2400, 8000 }, SANCE = { 0.08, 0.14, 0.2 } }, -- sance na dvojitou sklizen
		-- Vzacna uroda (24. 12.): server ji vylosuje pri zasazeni. V prumeru +10 % jidla (0,03 x 2 + 0,01 x 4).
		VZACNE = { obri = { SANCE = 0.03, NASOBEK = 3 }, zlata = { SANCE = 0.01, NASOBEK = 5 } },
	},

	-- Ostrov hrace (velikosti jsou ve studech)
	OSTROV = {
		-- Kolik hracu se vejde na server. Stejne cislo musi byt v Game Settings > Places > Server Size.
		-- (Players.MaxPlayers se na to pouzit neda: ve Studiu a v prvni chvili na serveru ukazuje nesmysl.)
		MAX_HRACU = 8,
		-- Presny tvar domovskeho ostrova je v Shared.Obrys (nepravidelny, trava 59 az 86 studu od stredu).
		-- Od 20. 12. jsou ostrovy 1,2x vetsi: POLOMER_PLAZE byl 66 a SPAWN_OD_STREDU 53.
		POLOMER_PLAZE = 77, -- priblizny polomer ostrova s plazi: rozestup ostrovu a clun u brehu
		VYSKA_TRAVY = 2, -- povrch travy nad hladinou
		VYSKA_PLAZE = 1, -- povrch plaze nad hladinou
		SPAWN_OD_STREDU = 64, -- hrac se objevi na kraji ostrova u clunu, pred branou hradu
		VYSKA_CEDULE = 22, -- jmeno vlastnika visi nad ostrovem
		MEZERA = 100, -- more mezi dvema sousednimi ostrovy
		MIN_POLOMER_KRUHU = 240, -- ostrovy lezi v kruhu kolem stredu sveta
	},

	MORE = {
		HLADINA = 0, -- vyska hladiny
		HLOUBKA = 16, -- musi byt delitelne 4 (velikost bunky terenu)
		OKRAJ = 700, -- kolik more je jeste za ostrovy
	},
}

return Config
