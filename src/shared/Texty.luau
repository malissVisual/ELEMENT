--!strict
-- Texty, ktere vidi hrac. Hra je v anglictine (viz docs/Hra.md).
-- Vsechny texty jsou na jednom miste, at se daji snadno upravit.
local Texty = {
	VOLNY_OSTROV = "Free Island",
	SERVER_PLNY = "There is no free island on this server. Please try joining again.",
	DATA_SELHALA = "Your data could not be loaded. Please rejoin in a moment.",

	-- Menu
	OBCHOD = "Shop",
	STAVET = "Build",
	ZPET = "Back",
	VYBEH = "Home",
	ZDE = "Place",
	STAVBA = "Tap + to build a free pet home. Select a home to move it.",
	STAVBA_UKLID = "This land is messy. Go Back, walk to the junk and click it to clear it.",
	STAVBA_KOUPIT = "Buy more land, clear the junk, then build pet homes on it.",
	ZONA_UKLIZENA = "Zone cleared! Open Build to place pet homes.",
	ZNACKA_UKLIDU = "🧹",
	ZONA_NEJDRIV = "Buy the zone before this one first",
	koupitZonu = function(cena: number, zlato: number): string
		return `Buy this land · {cena} gold  (You have {zlato})`
	end,
	uklidZonu = function(zbyva: number): string
		return `Messy land · clear {zbyva} more`
	end,
	zonaNaProdej = function(cena: number): string
		return `Land for sale · {cena} gold\nOpen Build to buy`
	end,
	pomohl = function(jmeno: string, zlato: number): string
		return `{jmeno} helped! +{zlato} gold each`
	end,
	VZIT_VEJCE = "Take",
	vejceDruhu = function(jmeno: string, element: string): string
		return `{jmeno} egg · {element}`
	end,
	vejceNaStojanu = function(jmeno: string, element: string): string
		return `{jmeno} egg\n{element}`
	end,
	RADA_VEZMI_VEJCE = "Welcome to Farmland! Walk up to an egg and take your first pet egg. It is free.",
	RADA_NES_UKLID = "You are carrying your egg! Click the junk around you to clear your land.",
	RADA_NES_LIHEN = "Land is clear! Open Build and build your Hatchery castle. It is free.",
	RADA_NES_DONES = "Carry your egg into the Hatchery castle!",
	RADA_NES_PLNO = "All castle nests are busy. Hatch an egg, then bring yours in.",
	STAVENISTE_LIHNE = "Hatchery goes here\nOpen Build",
	STAVENISTE_ZAHONU = "Farm plot goes here\nOpen Build",
	STAVET_LIHEN = "Build Hatchery\nFree",
	BUDOVA_PO_UKLIDU = "Clear your\nfirst zone",
	stavetZahon = function(cena: number): string
		return if cena == 0 then "Farm plot\nFree" else `Farm plot\n{cena} gold`
	end,
	LIHEN_NESTOJI = "No Hatchery yet. Open Build and build it, it is free.",
	ZAHON_NESTOJI = "Not built yet.\nOpen Build.",
	RADA_LIHEN = "Now open Build and build your Hatchery. It is free!",
	RADA_ZAHON = "Open Build and add a farm plot, then plant Berries to grow food!",
	RADA_LIHNE_SE_ZAHON = "Your egg is hatching. Open Build and add your first farm plot meanwhile!",
	RADA_UKLID = "Your land is messy! Walk to the junk and click it to clear your first zone.",
	UMISTENI = "Pick a home for your pet. Tap + to build one first.",
	PRESUN = "Pick a free spot to move here. Tap the selected home to cancel.",
	ZAMCENO = "More room for pets. Same gold and battle stats.",
	PLNO = "No free homes. Open Build to add one.",
	ZAMCENY_OSTROV = "Locked",
	nejdriv = function(jmeno: string): string
		return `Unlock {jmeno} first`
	end,
	REZERVA = "Save gold for your first egg!",
	RADA_STAVET = "Land is clear! Open Build and tap + to place your first pet home.",
	odemknout = function(cena: number, zlato: number): string
		return `Unlock · {cena} gold  (You have {zlato})`
	end,
	pozice = function(pocet: number, max: number): string
		return `{pocet}/{max} homes`
	end,
	SBIRKA = "Collection",
	SOUBOJ = "Battle",
	BRZY = "Coming soon!",
	ZAVRIT = "X",

	-- Obchod a lihen
	KOUPIT = "Buy",
	VYLIHNOUT = "Hatch!",
	VYBRAT = "Collect",
	LIHEN_PRAZDNA = "Hatchery is empty. Buy an egg!",
	LIHEN_PRAZDNA_KRATCE = "Empty",
	LIHEN_CHCE_VYBEH = "Empty. Build a free home first.",
	LIHEN_PLNA = "Hatchery is busy",
	VYBEHY_PLNE = "Your island is full",
	lihneSe = function(jmeno: string, sekund: number): string
		return `{jmeno} egg hatches in {sekund}s`
	end,
	pripraveno = function(jmeno: string): string
		return `{jmeno} egg is ready!`
	end,
	zaMinutu = function(zlato: number): string
		return `+{zlato} gold/min`
	end,
	level = function(jmeno: string, cislo: number): string
		return `{jmeno}  Lv.{cislo}`
	end,

	-- Farma a krmeni
	FARMA = "Farm",
	ZASADIT = "Plant",
	SKLIDIT = "Harvest",
	MAX = "MAX LEVEL",
	plodina = function(jmeno: string, cena: number, sekund: number, jidlo: number): string
		return `{jmeno}\n{cena} gold · {sekund}s · +{jidlo} food`
	end,
	roste = function(jmeno: string, sekund: number): string
		return `{jmeno}\nready in {sekund}s`
	end,
	zrale = function(jmeno: string, jidlo: number): string
		return `{jmeno}\n+{jidlo} food`
	end,
	nakrmit = function(jidlo: number): string
		return `Feed ({jidlo})`
	end,

	-- Krizeni
	VYBRAT_RODICE = "Pick",
	VYBRANY = "Picked",
	krizit = function(cena: number): string
		return `Breed ({cena})`
	end,
	KRIZENI_NAPOVEDA = "Pick 2 creatures to breed a new egg",

	-- Souboje
	BOJOVAT = "Fight",
	UTOK_ZAKLADNI = "Strike",
	UTOK_ELEMENT = "Element Blast",
	VYHRA = "Victory!",
	PROHRA = "Defeated...",
	RADA_PO_PROHRE_ROST = "Tip: feed your pet in Collection to make it stronger.",
	radaOdolny = function(souper: string): string
		return `Tip: {souper} resists Element Blast. Use Strike instead.`
	end,
	radaSilny = function(souper: string): string
		return `Tip: {souper} is strong against this pet. Try another one.`
	end,
	-- Nahled pred soubojem: co muj mazlicek proti souperi umi
	BOJ_SILNY_UTOK = "Strong attack",
	BOJ_SLABY_UTOK = "Weak attack",
	BOJ_DOSTAVA_VIC = "Takes extra damage",
	BOJ_ODOLAVA = "Resists",
	POKRACOVAT = "Continue",
	ZADNY_TVOR = "Hatch a creature first!",
	VYBER_BOJOVNIKA = "Choose your fighter",
	BOSS = "Tower Boss",
	patro = function(cislo: number): string
		return `Tower Floor {cislo}`
	end,
	zasah = function(kdo: string, kolik: number, nasobek: number): string
		local dodatek = if nasobek > 1 then " Super effective!" elseif nasobek < 1 then " Not very effective." else ""
		return `{kdo} hits for {kolik}.{dodatek}`
	end,
	odmena = function(zlato: number): string
		return `+{zlato} gold`
	end,
	vejceZdarma = function(jmeno: string): string
		return `Free {jmeno} egg in your hatchery!`
	end,

	-- Tutorial: rada nahore na obrazovce
	RADA_KUP_VEJCE = "Open the Shop and buy your first egg!",
	RADA_LIHNE_SE = "Your egg is hatching. Plant some Berries in the Farm meanwhile!",
	RADA_VYLIHNI = "Open Shop, press Hatch! and choose a home for your pet.",
	RADA_BOJUJ = "Your pet is ready. Try the Battle tower!",
	RADA_ZASAD = "Your pet earns gold. Plant Berries in the Farm to grow food for it!",
	RADA_ROSTE = "Your crops are growing. Collect your gold meanwhile!",
	RADA_SKLID = "Your crops are ready. Harvest them in the Farm!",
	RADA_NAKRM = "You have food! Open Collection and feed your pet.",

	-- Pristav
	PRISTAV = "Harbor",
	DOMU = "Home",

	-- Spolecna melodie na mole
	PISEN_HRAT = "Play",
	PISEN_PRIDAT = "Join",
	PISEN_ZNOVU = "Again",
	PISEN_KOLO = "Finish with wheel",
	PISEN_KLID = "Play a song with your steps.",
	PISEN_ZACNI = "Step on two plates to start the song.",
	PISEN_JSI_DRUHY = "You're in! Watch the first two signs.",
	PISEN_ODPOVEZ = "Repeat the signs, then add one of your own.",
	PISEN_KOLO_HRAJE = "The water wheel answers...",
	PISEN_ZAVER = "Now play all three!",
	PISEN_HOTOVO = "Song complete!",
	PISEN_NOVY_VZOR = "New sail pattern!",
	PISEN_ZNAMY_VZOR = "Known pattern.",
	NAVSTIVIT = "Visit",
	PLOUT_DOMU = "Sail home",
	POSLECH = "Listen",
	PLACHTY = "Sails",
	PLACHTY_NAPOVEDA = "Tap a sail you own to fly it. Tap a missing one to make it your goal.",
	PLACHTA_VLAJE = "Flying",
	PLACHTA_CIL = "Goal",
	RADA_PRISTAV = "Nice win! Sail to the Harbor (top right) and play a song to earn your flag.",
	PISEN_BEZ_ZAPISU = "The wheel finished your part. Play it yourself to keep the pattern.",

	-- Hrad, hnizda a gemy
	HRAD = "Castle",
	hnizdoCislo = function(cislo: number): string
		return `Nest {cislo}`
	end,
	HNIZDO_PRAZDNE = "Empty",
	HNIZDO_ZAMCENE = "Locked",
	VYLEPSIT = "Upgrade",
	VYLEPSENI_MAX = "Max",
	VIC_HNIZD = "More nests",
	vicHnizdPopis = function(mam: number, nejvic: number): string
		return `Hatch more eggs at once.\nNests: {mam}/{nejvic}`
	end,
	RYCHLA_HNIZDA = "Faster nests",
	rychlaHnizdaPopis = function(uroven: number, nejvic: number, procent: number): string
		return `Eggs hatch faster.\nLevel {uroven}/{nejvic} · {procent}% of the time`
	end,
	cenaGemy = function(gemy: number): string
		return `{gemy} gems`
	end,
	GEMY_RADA = "Gems are rare. Win new tower floors, hatch new species and clear whole zones.",
	balicekGemu = function(gemy: number, robux: number): string
		return `+{gemy} gems\n{robux} Robux`
	end,
	gemyZaVyhru = function(gemy: number): string
		return `+{gemy} gems`
	end,

	-- Game passy
	PASSY = "Passes",
	PASS_MAM = "Owned",
	PASS_NEDOSTUPNY = "Unavailable",
	PASS_RYCHLE_LIHNUTI = "Fast Hatching",
	PASS_RYCHLE_LIHNUTI_POPIS = "All your eggs hatch twice as fast.",
	PASS_DVOJITE_JIDLO = "Double Food",
	PASS_DVOJITE_JIDLO_POPIS = "Every harvest gives twice as much food.",
	PASS_DRUHA_LIHEN = "Extra Nest",
	PASS_DRUHA_LIHEN_POPIS = "One more castle nest: hatch one more egg at the same time.",
	cenaPassu = function(robux: number): string
		return `{robux} Robux`
	end,

	-- Napis na ceduli nad ostrovem
	ostrovHrace = function(jmeno: string): string
		return `{jmeno}'s Island`
	end,
}

function Texty.pisenZacina(jmeno: string): string
	return jmeno .. " is starting a song."
end

function Texty.navstivit(jmeno: string): string
	return `Visit {jmeno}'s island`
end

function Texty.poslechnout(jmeno: string): string
	return `Listen to {jmeno}'s song`
end

function Texty.ostrovHrace(jmeno: string): string
	return `{jmeno}'s island`
end

function Texty.pisenHrace(jmeno: string): string
	return `{jmeno}'s song`
end

function Texty.navsteva(jmeno: string): string
	return `You are visiting {jmeno}'s island. Click junk to help clean up: you both earn gold!`
end

function Texty.plachty(mam: number, celkem: number): string
	return `Sails {mam}/{celkem}`
end

function Texty.pisenCil(znaky: string): string
	return "Goal: " .. znaky
end

function Texty.pisenHraje(jmeno: string): string
	return jmeno .. " is playing..."
end

return Texty
