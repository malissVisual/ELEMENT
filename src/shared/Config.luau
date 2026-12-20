--!strict
-- Sdilene nastaveni hry (cisla, ceny, casy)
local Config = {
	VERZE = "0.32.0",

	ZLATO = {
		NA_ZACATKU = 100, -- kolik zlata dostane novy hrac
		UKLADAT_KAZDYCH = 120, -- sekund mezi prubeznym ukladanim
	},

	-- ID game passu z Robloxu (Creator Dashboard > Passes). 0 = pass jeste neexistuje.
	PASSY = {
		RYCHLE_LIHNUTI = 2128689668, -- "Fast Hatching": vejce se lihnou 2x rychleji
		DVOJITE_JIDLO = 2129611633, -- "Double Food": sklizen da 2x vic jidla
		DRUHA_LIHEN = 2128233885, -- "Second Hatchery": dve vejce najednou
	},

	TVOROVE = {
		MAX_LEVEL = 10,
		JIDLA_NA_KRMENI = 20, -- kolik jidla (a XP) da jedno nakrmeni
		MAX_HODIN_OFFLINE = 8, -- dele nez tolik hodin se vydelek nehromadi
	},

	-- Kazdy dalsi ostrov pridava pouze dalsi pozemky.
	OSTROVY = {
		{ jmeno = "Farmland", cena = 0, vzdalenost = 0 },
		{ jmeno = "Blossom", cena = 500, vzdalenost = 144 },
		{ jmeno = "Frost", cena = 2000, vzdalenost = 280 },
	},

	-- Zony (zadani autora 19. 12.): ctyri mista vedle sebe plna neporadku.
	-- Zonu hrac koupi, uklidi a teprve pak v ni stavi. Ceny jsou pracovni navrh.
	ZONY = {
		NA_OSTROV = 8, -- parcel na ostrove (rozlozeni je v Shared.Zony); profil pred 20. 12. mel tri pruhy
		-- Parcely prvniho ostrova; zony dalsich ostrovu jsou v cene ostrova. Pracovni ceny, ceka na autora.
		CENY = { 0, 50, 100, 150, 200, 250, 350, 450 },
		GEM_ZA = 3, -- gem je za kazdou treti uklizenou parcelu (drive za kazdy ze tri pruhu)
		KUSU = 6, -- kusu neporadku v jedne zone (nejvys 6, polohy jsou v Zony.kus)
		ODMENA = 5, -- zlato za uklizeny kus. Pomocnik na navsteve i majitel dostanou kazdy tolik.
		DOSAH = 18, -- z jake vzdalenosti jde kus uklidit (study)
	},

	-- Zacatek: novy hrac si u brehu vybere jedno z techto vajec zdarma a donese ho do hradu lihne
	START = { VEJCE = { "ohnivy", "vodni" } },

	-- Hrad lihne (zadani autora 19. 12.): stoji od zacatku a nahore ma capi hnizdo.
	-- Dalsi hnizda a rychlejsi lihnuti se kupuji za gemy. Ceny jsou pracovni navrh.
	HRAD = {
		Z = -34, -- hrad stoji na kraji ostrova u clunu jako brana (mistni z domovskeho ostrova)
		PUL_SIRKY = 14, -- rezervovana plocha na Farmlandu, od stredu hradu
		PUL_HLOUBKY = 6,
		CENA_HNIZDA = { 10, 30 }, -- gemy za druhe a treti hnizdo (vic lihnuti naraz)
		RYCHLOST = { -- vylepseni hnizd popořadě: cena v gemech a nasobek casu lihnuti
			{ gemy = 5, nasobek = 0.85 },
			{ gemy = 15, nasobek = 0.7 },
			{ gemy = 40, nasobek = 0.5 },
		},
	},

	-- Gemy: vzacna mena na vylepseni hradu. Ve hre jich je malo, hlavni zdroj maji byt Robuxy.
	GEMY = {
		ZA_PATRO = 1, -- za kazde poprve porazene patro veze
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
		ZAHONY = { 0, 40, 120, 300 }, -- cena prvniho az ctvrteho zahonu farmy
	},

	-- Ostrov hrace (velikosti jsou ve studech)
	OSTROV = {
		-- Kolik hracu se vejde na server. Stejne cislo musi byt v Game Settings > Places > Server Size.
		-- (Players.MaxPlayers se na to pouzit neda: ve Studiu a v prvni chvili na serveru ukazuje nesmysl.)
		MAX_HRACU = 8,
		-- Presny tvar domovskeho ostrova je v Shared.Obrys (nepravidelny, trava 51 az 70 studu od stredu).
		POLOMER_PLAZE = 66, -- priblizny polomer ostrova s plazi: rozestup ostrovu a clun u brehu
		VYSKA_TRAVY = 2, -- povrch travy nad hladinou
		VYSKA_PLAZE = 1, -- povrch plaze nad hladinou
		SPAWN_OD_STREDU = 53, -- hrac se objevi na kraji ostrova u clunu, pred branou hradu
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
