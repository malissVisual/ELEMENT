--!strict
-- Sdilene nastaveni hry (cisla, ceny, casy)
local Config = {
	VERZE = "0.28.0",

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
		NA_OSTROV = 3,
		CENY = { 0, 150, 350 }, -- zony prvniho ostrova; zony dalsich ostrovu jsou v cene ostrova
		KUSU = 6, -- kusu neporadku v jedne zone (nejvys 6, polohy jsou v Zony.kus)
		ODMENA = 5, -- zlato za uklizeny kus. Pomocnik na navsteve i majitel dostanou kazdy tolik.
		DOSAH = 18, -- z jake vzdalenosti jde kus uklidit (study)
	},

	-- Zacatek: novy hrac si u brehu vybere jedno z techto vajec zdarma a donese ho do hradu lihne
	START = { VEJCE = { "ohnivy", "vodni" } },

	-- Hrad lihne (zadani autora 19. 12.): stoji od zacatku a nahore ma capi hnizdo.
	-- Dalsi hnizda a rychlejsi lihnuti se kupuji za gemy. Ceny jsou pracovni navrh.
	HRAD = {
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
		POLOMER_TRAVY = 56, -- travnata plocha
		POLOMER_STAVENI = 40, -- dalsi systemy stavi jen uvnitr (dal jsou stromy). Pozor na spawn vpredu.
		POLOMER_PLAZE = 66, -- pisecna plaz kolem travy
		VYSKA_TRAVY = 2, -- povrch travy nad hladinou
		VYSKA_PLAZE = 1, -- povrch plaze nad hladinou
		SPAWN_OD_STREDU = 24, -- hrac se objevi kousek pred stredem ostrova (smerem ke stredu sveta)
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
