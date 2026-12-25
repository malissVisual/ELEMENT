--!strict
-- Texty, ktere vidi hrac. Hra je v anglictine (viz docs/Hra.md).
-- Vsechny texty jsou na jednom miste, at se daji snadno upravit.
-- Neurcity clen pred jmenem zivlu: "a Water Habitat", ale "an Earth Habitat"
local function clen(slovo: string): string
	return if string.find(slovo, "^[AEIOU]") then "an" else "a"
end

-- Pocet gemu: "1 gem", ale "2 gems"
local function gemu(pocet: number): string
	return if pocet == 1 then "1 gem" else `{pocet} gems`
end

local Texty = {
	VOLNY_OSTROV = "Free Island",
	SERVER_PLNY = "There is no free island on this server. Please try joining again.",
	DATA_SELHALA = "Your data could not be loaded. Please rejoin in a moment.",
	DATA_JINDE_UKLADA = "Your progress is still saving on another server. Please rejoin in a minute.",
	DATA_JINDE = "Your island was opened on another server.",

	-- Menu
	OBCHOD = "Shop",
	ZLATO = "Gold",
	JIDLO = "Food",
	GEMY = "Gems",
	STAVET = "Build",
	ZPET = "Back",
	VYBEH = "Home",
	ZDE = "Place",
	STAVBA = "Tap + to build a free pet home. Select a home to move it.",
	STAVBA_UKLID = "This land is messy. Go Back, walk to a rock or tree and hit it with E until it breaks.",
	STAVBA_KOUPIT = "Open the Map and buy land first.",
	ZONA_UKLIZENA = "Plot cleared! Open Build to place pet homes.",
	ZNACKA_UKLIDU = "🧹",
	ZONA_NEJDRIV = "Buy the plot before it first.",
	koupitZonu = function(cena: number, zlato: number): string
		return if zlato >= cena then `Buy · {cena} gold` else `{cena} gold · need {cena - zlato} more`
	end,
	uklidZonu = function(zbyva: number): string
		return `Clear {zbyva} more`
	end,
	zonaNaProdej = function(cena: number): string
		return `Land for sale · {cena} gold\nWalk here and buy it`
	end,
	-- Parcela, na ktere stoji neobjevena ruina areny nebo chovny (N8): cedule na ni upozorni
	zonaSRuinou = function(cena: number, naProdej: boolean): string
		return if naProdej then `Land with old ruins · {cena} gold\nWalk here and buy it` else `Plot with old ruins · {cena} gold\nBuy the plot before it first`
	end,
	-- Parcely a naradi (zadani autora 20. 12.): koupe a uklid pres vyzvu u mista (klavesa E, na dotyku klepnuti)
	KOUPIT_PARCELU = "Buy land",
	zonaZamcena = function(cena: number): string
		return `Locked plot · {cena} gold\nBuy the plot before it first`
	end,
	cenaParcely = function(cena: number): string
		return `{cena} gold`
	end,
	-- Mosty z rozcesti (napad autora N2, 20. 12.): usek mostu se zaplati u cedule a postavi se sam
	KOUPIT_USEK = "Build bridge part",
	-- Vyzva u cedule mostu rika, ke kteremu ostrovu usek vede (na rozcesti stoji dve cedule vedle sebe)
	usekVyzva = function(ostrov: string, cena: number): string
		return `{ostrov} · {cena} gold`
	end,
	usekNaProdej = function(cena: number, ostrov: string): string
		return `Bridge to {ostrov} · {cena} gold\nPay and watch it build itself`
	end,
	usekZamceny = function(cena: number): string
		return `Bridge part · {cena} gold\nBuild the part before it first`
	end,
	usekBezTvora = function(cena: number): string
		return `Bridge part · {cena} gold\nHatch your first pet first`
	end,
	usekPoFarmlandu = function(ostrov: string, zbyva: number): string
		return `Bridge to {ostrov}\nUnlock all of Farmland first · {zbyva} {if zbyva == 1 then "plot" else "plots"} to go`
	end,
	USEK_UKLIZEN = "Bridge part built!",
	OSTROV_ODEMCEN = "New island unlocked!", -- pod jmenem ostrova na velkem napisu (Controllers/NovyOstrov)
	-- Zamceny ostrov na mape v Build
	radaMost = function(ostrov: string, stoji: number, celkem: number): string
		return `Bridge {stoji}/{celkem}. Pay for it at the {ostrov} sign on Farmland's hill.`
	end,
	radaMostFarmland = function(ostrov: string, zbyva: number): string
		return `Buy all of Farmland to open {ostrov}. {zbyva} {if zbyva == 1 then "plot" else "plots"} to go.`
	end,
	radaMostHud = function(ostrov: string): string
		return `Climb to the top of Farmland's hill and pay at the {ostrov} sign for the next part of the bridge!`
	end,
	PRACE = { krumpac = "Mine", sekera = "Chop", lopata = "Dig", kladivo = "Build", srp = "Cut" },
	pomohl = function(jmeno: string, zlato: number): string
		return `{jmeno} helped! +{zlato} gold each`
	end,
	-- Hnizda s vejci na skalkach v mori (Shared.Skalky)
	SKALKA_VZIT = "Take egg",
	skalkaHnizdo = function(element: string): string
		return `{element} Egg Nest`
	end,
	SKALKA_HOTOVO = "Swim over and take an egg!",
	skalkaCeka = function(cas: string): string
		return `New egg in {cas}`
	end,
	SKALKA_NESES = "Carry your egg home first",
	SKALKA_ZACATEK = "Hatch your first egg first",
	skalkaVejce = function(jmeno: string): string
		return `{jmeno} egg!`
	end,
	skalkaStesti = function(jmeno: string): string
		return `Lucky find! {jmeno} egg!`
	end,
	vejceDruhu = function(jmeno: string, element: string): string
		return `{jmeno} egg · {element}`
	end,
	RADA_VEZMI_VEJCE = "Welcome to Farmland! Your first pet egg is buried in the chicken yard. Dig it up!",
	RADA_NES_UKLID = "You are carrying your egg! Walk to a rock or tree and hit it with E to clear your land.",
	RADA_NES_LIHEN = "Land is clear! Open Build and build your tower. It is free.",
	RADA_NES_DONES = "Carry your egg to the tower!",
	RADA_NES_PLNO = "All tower nests are busy. Hatch an egg, then bring yours in.",
	STAVENISTE_LIHNE = "Tower goes here\nOpen Build",
	STAVENISTE_ZAHONU = "Farm house goes here\nOpen Build",
	STAVET_LIHEN = "Build tower\nFree",
	BUDOVA_PO_UKLIDU = "Clear your\nfirst zone",
	stavetZahon = function(cena: number): string
		return if cena == 0 then "Farm house\nFree" else `Farm house\n{cena} gold`
	end,
	LIHEN_NESTOJI = "No tower yet. Open Build and build it, it is free.",
	ZAHON_NESTOJI = "Not built yet.\nOpen Build.",
	RADA_LIHEN = "Now open Build and build your tower. It is free!",
	RADA_ZAHON = "Your baby is hungry! Open Build and add a farm house to grow food.",
	RADA_LIHNE_SE_ZAHON = "Your egg is hatching. Open Build and add your first farm house meanwhile!",
	RADA_UKLID = "Tip: walk to a rock or tree and press E until it breaks. You get gold!",
	UMISTENI = "Pick a home for your pet. Tap + to build one first.",
	PRESUN = "Pick a free spot to move here. Tap the selected home to cancel.",
	PLNO = "No free habitat spot. Open Build to add or upgrade one.",
	ZAMCENY_OSTROV = "Locked",
	REZERVA = "Save gold for your first egg!",
	RADA_STAVET = "Land is clear! Open Build and tap + to place your first pet home.",
	odemknout = function(cena: number, zlato: number): string
		return `Unlock · {cena} gold  (You have {zlato})`
	end,
	pozice = function(pocet: number, max: number): string
		return `{pocet}/{max} homes`
	end,
	SBIRKA = "Pets", -- dlazdice; okno se jmenuje MOJI_MAZLICCI (do 20. 12. Collection)
	SOUBOJ = "Battle",
	BRZY = "Coming soon!",
	ZAVRIT = "X",

	-- Obchod a lihen
	KOUPIT = "Buy",
	VYLIHNOUT = "Hatch!",
	VYBRAT = "Collect",
	LIHEN_PRAZDNA = "The tower nests are empty. Buy an egg!",
	LIHEN_PRAZDNA_KRATCE = "Empty",
	LIHEN_CHCE_VYBEH = "Empty. Buy an egg!",
	LIHEN_PLNA = "The tower nests are busy",
	VYBEHY_PLNE = "Your island is full",
	lihneSe = function(jmeno: string, sekund: number): string
		return `{jmeno} egg hatches in {sekund}s`
	end,
	pripraveno = function(jmeno: string): string
		return `{jmeno} egg is ready!`
	end,
	zaMinutu = function(zlato: string): string
		return `+{zlato}/min`
	end,
	level = function(jmeno: string, cislo: number): string
		return `{jmeno}  Lv.{cislo}`
	end,
	-- Faze rustu mazlicka (Druhy.faze): mlade, junior, dospely a posledni podoba na nejvyssi urovni
	FAZE = { "Baby", "Junior", "Adult", "Max" },
	-- Stitek nad mazlickem a radek v Collection: "Baby Cindrake · Lv 2"
	stitekTvora = function(faze: number, jmeno: string, cislo: number): string
		local nazvy = { "Baby", "Junior", "Adult", "Max" }
		return `{nazvy[faze] or ""} {jmeno} · Lv {cislo}`
	end,
	-- "2 levels to Junior"; dospely ma FAZE_HOTOVA
	doFaze = function(urovni: number, faze: number): string
		local nazvy = { "Baby", "Junior", "Adult", "Max" }
		return `{urovni} {if urovni == 1 then "level" else "levels"} to {nazvy[faze] or ""}`
	end,
	FAZE_HOTOVA = "Fully grown",
	-- Karta v HUD, kdyz mazlicka krmeni posune do dalsi faze (Controllers/Krmeni)
	vyrostl = function(jmeno: string, faze: number): string
		return if faze >= 4 then `{jmeno} reached its Max form!` elseif faze == 3 then `{jmeno} grew into an Adult!` else `{jmeno} grew into a Junior!`
	end,
	VYROSTL_SILA = "Power", -- srovnani sil ve filmu a na karte
	VYROSTL_ZLATO = "Gold/min",
	VYROSTL = "Grew up!", -- stitek nad mazlickem ve vybehu, pod nim je jmeno nove faze
	-- Male cislo nad mazlickem po povyseni uvnitr faze
	urovenKratce = function(cislo: number): string
		return `Lv {cislo}`
	end,
	-- Mlade se jeste nekrizi (tlacitko misto Pick)
	dospejeNa = function(cislo: number): string
		return `Grows up\nat Lv {cislo}`
	end,

	-- Farma a krmeni
	FARMA = "Farm",
	ZASADIT = "Plant",
	SKLIDIT = "Harvest",
	MAX = "MAX LEVEL",
	plodina = function(jmeno: string, cena: number, sekund: number, jidlo: number): string
		-- Dva podobne dlouhe radky: jeden dlouhy radek by na telefonu zmensil cely napis
		return `{jmeno} · {cena} gold\n{sekund}s · +{jidlo} food`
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
	RADA_PO_PROHRE_ROST = "Tip: feed your pet to make it stronger. Tap its habitat or open Pets.",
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
	BOJ_VYHODA = "Strong",
	BOJ_NEVYHODA = "Weak",
	BOJ_NASTEJNO = "Even",
	BOJ_PROTI = "VS",
	POKRACOVAT = "Continue",
	SOUBOJ_ZACINA = "Pick an attack!",
	NOVY_DRUH = "New!", -- scena lihnuti: druh, ktery hrac ve sbirce jeste nemel
	PRESKOCIT_KLEP = "Tap to skip",
	PRESKOCIT_KLIK = "Click to skip",
	ZADNY_TVOR = "Hatch a pet first!",
	VYBER_BOJOVNIKA = "Choose your fighter",
	BOSS = "Guardian",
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
	vejceDoRuky = function(jmeno: string): string
		return `{jmeno} egg in your arms! Carry it to the tower.`
	end,
	vejceZdarma = function(jmeno: string): string
		return `Free {jmeno} egg in a tower nest!`
	end,
	VEJCE_NAHRADA = "No room for the egg: bonus gems instead.",

	-- Tutorial: rada nahore na obrazovce
	RADA_KUP_VEJCE = "Open the Shop and buy your first egg!",
	RADA_LIHNE_SE = "Your egg is hatching. Tap the seed bag above your farm and plant Berries meanwhile!",
	RADA_VYLIHNI = "Your egg is ready! Open Nests, press Hatch! and pick a habitat.",
	RADA_BOJUJ = "Your pet is ready to fight! Open Battle and win your first fight.",
	RADA_ZASAD = "Your baby needs food. Tap the seed bag above your farm and plant Berries!",
	RADA_ROSTE = "Your crops are growing. Collect your gold meanwhile!",
	RADA_SKLID = "Your crops are ready. Tap the crop above your farm to harvest!",
	RADA_NAKRM = "You have food! Tap a habitat or open Pets and feed your baby so it grows up.",
	-- Retez rad pro hrace s mazlickem (Hud, radaSMazlickem): vzdy jedna vec, ktera jde prave ted udelat
	RADA_ZASAD_DAL = "Your pets need food to grow. Tap the seed bag above a farm and plant crops!",
	RADA_VYBER_ZLATO = "You are out of gold. Tap Collect (top left) to grab what your pets earned.",
	RADA_CEKEJ = "Your pets are earning gold. Clear junk with your tools for a quick bonus!",
	-- Druhy mazlicek ma byt jineho zivlu (jen tak z krizeni vznikne novy druh): nejdriv habitat, pak vejce
	radaDruhyHabitat = function(zivel: string, cena: number): string
		return `Two different pets can make a new kind. Open Build and add {clen(zivel)} {zivel} Habitat ({cena} gold)!`
	end,
	radaDruheVejce = function(zivel: string): string
		return `Your {zivel} Habitat is waiting. Open the Shop and buy {clen(zivel)} {zivel} egg!`
	end,
	cilHabitat = function(zivel: string): string
		return `{clen(zivel)} {zivel} Habitat`
	end,
	cilVejce = function(zivel: string): string
		return `{clen(zivel)} {zivel} egg`
	end,
	-- Karta vejce v obchode, kdyz ho nejde koupit jen proto, ze nema kde bydlet
	vejceChceHabitat = function(zivel: string): string
		return `Needs a free spot\nin {clen(zivel)} {zivel} Habitat`
	end,
	RADA_KRIZ = "Two of your pets are grown up. Walk to your Breeding Den and breed them!",
	RADA_VEJCE_V_CHOVNE = "Your new egg is ready! Walk to your Breeding Den and collect it.",
	radaChovna = function(cena: number): string
		return if cena > 0 then `Your pets are grown up. Open Build and add a Breeding Den ({cena} gold)!` else "Your pets are grown up. Open Build and place your free Breeding Den!"
	end,
	radaMostUklid = function(ostrov: string): string
		return `Your bridge to {ostrov} is growing. Pay for the next part at the signpost!`
	end,
	-- Cil, na ktery hrac jeste nema zlato: rada rekne, na co setrit a kde zlato vzit
	radaSetri = function(co: string, cena: number): string
		return `Next goal: {co} for {cena} gold. Collect your gold and clear junk to get there!`
	end,
	radaVyber = function(co: string): string
		return `Your pets earned enough for {co}. Tap Collect (top left)!`
	end,
	CIL_ARENA = "an Arena",
	CIL_PARCELA = "more land",
	-- Stavba se na hracovu zem nevejde: uklidit vlastni neporadek, nebo koupit dalsi parcelu
	-- co = "a Water Habitat", "an Arena"... Kusy, ktere prekazi, klient rozsviti (Controllers/Hud, oznacitKusy)
	radaMistoUklid = function(co: string): string
		return `No room for {co} yet. Clear the glowing junk on your land with your tools!`
	end,
	-- uklid = po koupi bude jeste potreba parcelu uklidit, nez se stavba vejde
	radaParcela = function(cena: number, uklid: boolean): string
		return if uklid
			then `Your land is full. Walk to a "Buy land" sign, buy the next parcel ({cena} gold) and clear it!`
			else `Your land is full. Walk to a "Buy land" sign and buy the next parcel ({cena} gold)!`
	end,
	STAVBA_PLNO = "Clear junk or buy land to make room.",
	CIL_MOST = "the first bridge part",
	CIL_CHOVNA = "a Breeding Den",
	CIL_KRIZENI = "breeding",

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
	PLACHTY_NAPOVEDA = "Your next clean Egg Hunt run wins it",
	PLACHTY_VYBER = "Fly it",
	PLACHTY_VLAJE = "Flying!",
	PLACHTY_CIL = "Set as goal",
	PLACHTY_CIL_ZRUSIT = "Clear goal",
	PLACHTY_MAM = "This sail is yours",
	PLACHTY_CHYBI = "Win sails in the Egg Hunt",
	PLACHTY_VLAJKA = "Everybody sees it on your boat",
	RADA_PRISTAV = "Join the next Egg Hunt at the Harbor for a rare or epic egg and a sail!",
	krokPrace = function(jmeno: string, krok: number, kroku: number): string
		return `{jmeno}  {krok}/{kroku}`
	end,
	prekazka = function(jmeno: string, uroven: number): string
		return `{jmeno}  Lv {uroven}`
	end,
	BEDNA = "Buried crate",
	BEDNA_NALEZENA = "You found a buried crate!",
	bednaOtevrena = function(zlato: number): string
		return `Crate!  +{zlato} gold`
	end,
	-- Slepici dvorek s prvnim vejcem (Systems/Start, Controllers/Slepice)
	HROMADKA = "Dirt pile",
	HROMADKA_NIC = "Just worms! Try another pile.",
	KOHOUT = "COCK-A-DOODLE-DOO!",
	kohoutUtec = function(klovnuti: number): string
		return `Run to your tower! {klovnuti} pecks and it is gone!`
	end,
	DVOREK_NADPIS = "The rooster guards the egg!",
	DVOREK_RADA = "Dig it up and run to your tower!",
	SLEPICE_KLOV = "Peck!",
	SLEPICE_VZALY = "He took the egg back!",
	SLEPICE_ZNOVU = "Dig it up and run again.",
	SLEPICE_BEZPECI = "Safe! He gave up.",
	PODRZ_STAVBU = "Hold to move",
	BLACKWAKE = {
		rule = "Stay dry. He is watching!",
		walk = "Walk the plank",
		take = "Walk up to the egg!",
		hold = "Securing your egg...",
		full = "Nests full!",
		fullInfo = "Hatch an egg, then touch the treasure",
		chase = "HE HEARD YOU!",
		death = "YOU DIED",
		lost = "No egg this run. Try again before the gate shuts!",
		checkpoint = "Checkpoint!",
		checkpointInfo = "You restart from here",
		hunt = "EGG HUNT",
		coming = "Captain Blackwake is coming!",
		spreads = function(title: string): string
			return `{title} is rising!`
		end,
		laugh = "HAR HAR HAR!",
		dare = "Come and get it!",
		join = "Join",
		opens = "Gate opens in",
		opensIn = function(time: string): string
			return `Gate opens in {time}`
		end,
		closesIn = function(time: string): string
			return `Gate open, {time} left`
		end,
		open = "GATE OPEN",
		shut = "SHUT",
		-- Slovo pod casem v ukazateli trati (BlackwakeGui)
		under = { lobby = "to open", open = "left", closed = "next hunt" } :: { [string]: string },
		over = "Time's up!",
		overInfo = "The gate is shut",
		busy = "Finish this first!",
		finishers = "FINISHERS",
		nobody = "No one yet. Be the first!",
		noRecord = "No record yet",
		record = function(name: string, time: string): string
			return `Server record  {time}  {name}`
		end,
		first = function(name: string): string
			return `{name} finished first!`
		end,
		egg = function(rarity: string, name: string): string
			return `{rarity} {name} egg`
		end,
		win = function(name: string): string
			return `{name} egg secured!`
		end,
		winSail = function(time: string): string
			return `{time}  New sail!`
		end,
		winEgg = function(time: string): string
			return `Finished in {time}`
		end,
		again = function(time: string): string
			return `Finished in {time}`
		end,
		againInfo = "You already have this egg",
		got = {"Gotcha, landlubber!", "Ye swim like a brick!", "The ducks told me.", "That's MY breakfast!"},
		-- Kapitan krici podle toho, co se deje (Controllers/Blackwake a PiratPrijezd)
		shouts = {
			ahoy = "Ahoy, landlubbers!",
			sink = "Back to the deep with it!",
			bye = "I'll be back for ye!",
			wait = {"Line up, ye sea slugs!", "Smell that? Breakfast egg!", "No pushing on me pier!", "Last one in is fish food!"},
			open = "Gate's open! Run, run, run!",
			lure = {"Scared of a little water?", "The egg is right there!", "Me grandma jumps better!", "Come on, one tiny hop!"},
			slow = {"Sightseeing, are we?", "I'm growing barnacles here!", "Jump already!"},
			hurry = "Gate's closing! Tick tock!",
			win = "Curses! Me best egg!",
			again = "Ye again?! Get off me course!",
		},
		-- Pristav: prodavaci a hlidka (Controllers/PristavZivot), dalekohled (Controllers/Dalekohled)
		folk = {
			kachna = {"Fresh fish! Well, fresh-ish.", "Quack! Welcome to the pier!", "The captain steals all my eggs.", "Watch the runners from up there!"},
			krab = {"Wooden eggs! No refunds!", "Pinch me, a customer!", "I walk sideways. You run straight.", "Heavy, heavy boxes..."},
			kostlivec = {"I see everything. No eyes needed.", "Try the spyglass, friend!", "Nice view. I died for it.", "Sail ho! Oh, just a gull."},
			hunt = {"Run! The gate is open!", "Go go go! Egg at the end!", "My money's on you!"},
			cheer = {"They did it!", "What a run!", "Hooray!"},
		} :: { [string]: { string } },
		spyglass = {
			action = "Look", object = "Spyglass", empty = "Nobody is running yet",
			watching = function(name: string): string
				return `Watching {name}`
			end,
		},
		courses = {
			blackwake = {
				title = "Blackwake Run",
				taunts = {[1] = "I see ye!", [3] = "One splash. That's all.", [5] = "Mind the tentacles!", [8] = "Don't look down!", [10] = "Quack if ye need help!", [13] = "Nice boots. Can I have one?", [15] = "I had two legs once...", [17] = "That's the shark!"},
			},
			lagoon = {
				title = "Jelly Lagoon",
				taunts = {[1] = "Jellyfish! Me old enemies.", [3] = "The turtle works for me!", [4] = "That clam won't hold ye!", [6] = "Come down from there!", [7] = "Bubbles pop, ye know.", [10] = "A flying fish? I need glasses.", [12] = "Boing! Very dignified.", [15] = "Pop! Pop! Pop!", [17] = "Don't ye dare jump!"},
			},
			kraken = {
				title = "Kraken Climb",
				taunts = {[1] = "Don't wake the big one.", [4] = "Is that cannon loaded?", [6] = "That was MY ship!", [7] = "Rotten planks. I never paid for repairs.", [9] = "Ghost planks! Boo!", [11] = "Jump the tentacles!", [14] = "It's a long way down!", [16] = "Me knees hurt just watching.", [17] = "Hands off me egg!"},
			},
		} :: { [string]: { title: string, taunts: { [number]: string } } },
	},
	PISEN_BEZ_ZAPISU = "The wheel finished your part. Play it yourself to keep the pattern.",

	-- Habitaty a volna stavba
	habitat = function(zivel: string, obyvatel: number, kapacita: number): string
		return `{zivel} · {obyvatel}/{kapacita}`
	end,
	habitatZivlu = function(zivel: string): string
		return `{zivel} Habitat`
	end,
	ZAHON = "Farm House",
	-- Urovne farmy: kazda odemkne dalsi plodinu
	urovenFarmy = function(uroven: number): string
		return `Farm Lv {uroven}`
	end,
	farmaOdemkne = function(jmeno: string): string
		return `Unlocks {jmeno}`
	end,
	vylepsitFarmu = function(cena: number, jmeno: string): string
		return `Upgrade · {cena} gold\nUnlocks {jmeno}`
	end,
	plodinaZamcena = function(jmeno: string, uroven: number): string
		return `{jmeno}\nNeeds Farm Lv {uroven}`
	end,
	-- Ruiny (N8): arena a chovna stoji na ostrove jako zarostle ruiny a hrac je objevi (koupi parcelu a odklidi je)
	RUINA = "Old ruins", -- napis nad ruinou
	POROST = "Wild growth", -- trava a kere na parcele (Controllers/Porost)
	porostPosekan = function(zlato: number): string
		return `Plot trimmed! +{zlato} gold`
	end,
	NEOBJEVENO = "Hidden", -- karta v Build, dokud hrac stavbu neobjevil
	ruinaDostavit = function(arena: boolean): string -- odkryta ruina: nadpis a rada na karte
		return `{if arena then "Broken Arena" else "Broken Breeding Den"}  Lv 0\nHit every pile with your hammer!`
	end,
	BUDOVA_LEVEL = "Level up!", -- budova dostavena (Controllers/Objev)
	objeveno = function(arena: boolean): string
		return if arena then "Arena  Level 1" else "Breeding Den  Level 1"
	end,
	OBJEVENO_POPIS = "Move it any time in Build.",
	ARENA_RUINA = "The Arena is still hidden",
	ARENA_RUINA_POPIS = "Old ruins stand on your island. Buy their plot, clear them and rebuild the Arena with your hammer.",
	CHOVNA_RUINA = "The Breeding Den is still hidden",
	CHOVNA_RUINA_POPIS = "Old ruins stand further on your island. Buy their plot, clear them and rebuild the den with your hammer.",
	-- Rada k ruine. hned = ruina stoji uz na parcele, ktera je prave na prodeji.
	radaRuinaParcela = function(arena: boolean, cena: number, hned: boolean): string
		local proc = if arena then "Your pet is ready to fight." else "Your pets are grown up."
		return if hned
			then `{proc} Something old stands on the next plot. Buy the land ({cena} gold) and clear around it!`
			else `{proc} Old ruins wait further on your island. Buy the next plot ({cena} gold) to get closer!`
	end,
	radaRuinaUklid = function(arena: boolean): string
		return if arena then "Clear the glowing junk on the old ruins to wake the Arena!" else "Clear the glowing junk on the old ruins to wake the Breeding Den!"
	end,
	-- Arena: hrac ji objevi jako ruinu (driv si ji kupoval), bez ni se ve vezi nebojuje
	ARENA = "Arena",
	ARENA_STOJI = "Built",
	KARTA_ARENY = "Pick your team at the gate and take on the next floor.",
	ARENA_POPIS = "Your pets face the guardians of the Isles in their own arena. Pick a spot for it on your island.",
	STAVET_ARENU = "Build Arena",
	radaArena = function(cena: number): string
		return if cena > 0 then `Your pet is ready to fight. Open Build and add an Arena ({cena} gold)!` else "Your pet is ready to fight. Open Build and place your free Arena!"
	end,
	VYZVA_BOJ = "Battle",
	ZRICENINY = { [2] = "Blossom Ruins", [3] = "Frost Ruins" } :: { [number]: string },
	-- Chovna: budova na krizeni, kterou si hrac koupi a postavi. Okno Breed se otevira u ni nebo ze sbirky.
	CHOVNA = "Breeding Den",
	KARTA_CHOVNY = "Two pets meet here and leave an egg to collect.",
	chovnaChybi = function(cena: number): string
		return if cena > 0 then `Build a Breeding Den · {cena} gold` else "Your Breeding Den is free!"
	end,
	CHOVNA_POPIS = "Pick a spot for it. Two pets there make an egg of a new kind.",
	STAVET_CHOVNU = "Build Den",
	OKNO_KRIZENI = "Breed",
	VYZVA_KRIZIT = "Breed",
	VYZVEDNOUT = "Collect egg",
	KRIZENI_VYBER = "Pick 2 pets",
	KRIZENI_JESTE_JEDEN = "Pick one more pet",
	krizeniChybi = function(kolik: number): string
		return `Need {kolik} more gold`
	end,
	-- Sance jednoho vysledku: jmeno druhu, procenta a vzacnost (barvu ma podle vzacnosti)
	sanceKrizeni = function(jmeno: string, procent: number, vzacnost: string): string
		return `{jmeno} {procent}%\n{vzacnost}`
	end,
	krizeniBezi = function(cas: string): string
		return `Breeding… {cas}`
	end,
	KRIZENI_BEZI_POPIS = "Rarer eggs take longer, so the wait is a hint!",
	KRIZENI_HOTOVO = "Your egg is ready!",
	KRIZENI_HOTOVO_POPIS = "Collect it to send it to a free tower nest.",
	KRIZENI_BEZ_HNIZDA = "All nests are full. Hatch an egg first.",
	KRIZENI_VE_SBIRCE = "Breed two pets at your Breeding Den to get a new kind.",
	-- Okno Breed (client/OknoKrizeni)
	KRIZENI_NOVY = "New!",
	KRIZENI_MUZE = "Egg can be",
	KRIZENI_UVNITR = "Inside the egg",
	KRIZENI_ZBYVA = "Egg ready in",
	KRIZENI_DO_HNIZD = "Open nests",
	KRIZENI_PRAZDNO = "You need 2 grown pets to breed.",
	KRIZENI_RUINA = "Buy the plot with the old ruins, clear it and rebuild the den.",
	KRIZENI_BEZI_TITUL = "Your pets are busy!",
	krizeniTrva = function(od: string, po: string?): string
		return if po then `Takes {od} to {po}` else `Takes {od}`
	end,
	HABITAT = "Habitat", -- dlazdice v rade staveb, ktera rozbali vyber zivlu
	STAVBA_ZIVEL = "Pick an element.",
	-- Hrac bez mazlicka stavi habitat jen pro vejce, ktere ma: ostatni zivly rikaji proc ne
	stavbaZivelVejce = function(zivel: string): string
		return `Your egg needs {clen(zivel)} {zivel} Habitat.`
	end,
	domovPro = function(jmeno: string): string
		return `{jmeno} has no home`
	end,
	pocetHabitatu = function(pocet: number): string
		return if pocet == 1 then "1 habitat" else `{pocet} habitats`
	end,
	STAVBA_KARTA = "Hold it on your island to move it.",
	STAVBA_NEPORADEK = "Clear the junk for gold and more room.",
	KARTA_ZAHONU = "Grows food for your pets.",
	kartaHabitatu = function(zaMinutu: number): string
		return `+{zaMinutu} gold per minute`
	end,
	pokladna = function(zlato: string, strop: string, plno: boolean): string
		return if plno then "Full!" else `{zlato} / {strop}`
	end,
	STAVBA_VYBER = "Pick a building, or hold one to move it.",
	STAVBA_MISTO = "Drag it to a green spot.",
	-- Proc stavba na tomhle miste stat nesmi: jeden radek na panelu u stavby
	NEJDE_NIKDE = "No free spot here.",
	-- Karty staveb v liste Build (KartaStavby.luau): stitek misto ceny a duvod, proc karta ted nejde
	BUILD_ZDARMA = "Free",
	BUILD_NENI_VEJCE = "No egg yet",
	BUILD_BEZ_VEJCE = "Get an egg first.",
	BUILD_UZ_STOJI = "Already built. Hold it on your island to move it.",
	BUILD_FARMY_MAX = "No more farms. Upgrade yours!",
	BUILD_ZLATO_NA_VEJCE = "Save this gold for your first egg.",
	STAVBA_ZDE = "Build here",
	PRESUNOUT_SEM = "Move here",
	ZRUSIT = "Cancel",
	PRESUNOUT = "Move",
	vylepsitHabitat = function(cena: number, kapacita: number): string
		return `Upgrade · {cena} gold\nBigger, room for {kapacita} pets`
	end,
	HABITAT_MAX = "Max level",
	NEJDE_BREH = "Too close to the shore.",
	NEJDE_CESTA = "Keep the path free.",
	NEJDE_ZONA = "This land is not yours yet.",
	NEJDE_NEPORADEK = "Junk is in the way.",
	NEJDE_RUST = "No room to grow here. Move it first.",
	NEJDE_OBSAZENO = "Something stands here.",
	NEJDE_TERASA = "Too close to the cliff.",
	NEJDE_DVERE = "Door faces the cliff. Rotate it.",
	NEJDE_TESNE = "Too close to a building.",
	NEJDE_RUINA = "Old ruins stand here.",
	NEJDE_ZLATO = "Not enough gold.",
	NEJDE_ZIVEL = "Build a habitat for your egg first.",
	-- druhy = druhy zivel krizence: ten muze bydlet v habitatu kterehokoli ze svych dvou zivlu
	umistitDo = function(zivel: string, druhy: string?): string
		return if druhy
			then `Pick {clen(zivel)} {zivel} or {druhy} habitat with a free spot for your pet.`
			else `Pick {clen(zivel)} {zivel} habitat with a free spot for your pet.`
	end,
	chybiHabitat = function(zivel: string, druhy: string?): string
		return if druhy
			then `No free {zivel} or {druhy} habitat. Build one.`
			else `No free {zivel} habitat. Build one.`
	end,
	PRESADIT = "Pick another habitat for this pet.",
	radaHabitat = function(zivel: string): string
		return `Open Build and place {clen(zivel)} {zivel} Habitat for your pet. The first one is free!`
	end,
	BEZ_DOMOVA = "A pet has no home. Open Build, tap it and pick a habitat.",
	PLNY_HABITAT = "A habitat is full of gold! Tap the coin above it.",

	-- Hrad, hnizda a gemy
	HRAD = "Nests", -- okno hnizd, dlazdice v nabidce i vyzva u veze
	VEZ = "Tower", -- co vyzva u veze otevira (druhy radek vyzvy)
	HNIZDO_KUP_VEJCE = "Empty nest · buy an egg in the Shop",
	HNIZDO_HOTOVE = "Ready!",
	hnizdoOdemknout = function(cislo: number): string
		return `Unlock Nest {cislo}`
	end,
	hnizdoNejdriv = function(cislo: number): string
		return `Unlock Nest {cislo} first`
	end,
	-- Zbyvajici cas lihnuti v pruhu postupu
	casLihnuti = function(sekund: number): string
		if sekund < 60 then
			return `{sekund}s`
		end
		return string.format("%d:%02d", sekund // 60, sekund % 60)
	end,
	hnizdoCislo = function(cislo: number): string
		return `Nest {cislo}`
	end,
	HNIZDO_PRAZDNE = "Empty",
	HNIZDO_DO_OBCHODU = "Get an egg",
	-- Rychlost hnizd ted a po dalsim vylepseni
	hnizdaRychleji = function(kolikrat: number, potom: number?): string
		return if potom then `{kolikrat}x → {potom}x` else `{kolikrat}x`
	end,
	OBCHOD_PLNO = "Nests are full",
	OBCHOD_HNIZDA = "Open nests",
	OBCHOD_DOMOV = "Build home",
	obchodBezDomova = function(zivel: string): string
		return `No free {zivel} home`
	end,
	obchodChybi = function(kolik: string): string
		return `Need {kolik} more`
	end,
	obchodDomov = function(zivel: string): string
		return `Build {zivel} home`
	end,
	HNIZDO_ZAMCENE = "Locked",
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
		return gemu(gemy)
	end,
	-- Dokud je jeskyne zavrena, o gemech se nemluvi (client/Gemy)
	JESKYNE_NEJDRIV = "Open the cave",
	JESKYNE_RADA = "Open the cave in Farmland",
	GEMY_RADA = "Your mine digs gems",
	gemyZaVyhru = function(gemy: number): string
		return `+{gemu(gemy)}`
	end,

	-- Game passy
	PASSY = "Passes",
	PASS_MAM = "Owned",
	PASS_NEDOSTUPNY = "Not available",
	PASS_BRZY = "Coming soon", -- pass jeste neni v prodeji
	PASS_RYCHLE_LIHNUTI = "Fast Hatching",
	PASS_NACITA = "Loading",
	PASS_RYCHLE_LIHNUTI_POPIS = "Eggs hatch 2x faster",
	PASS_DVOJITE_JIDLO = "Double Food",
	PASS_DVOJITE_JIDLO_POPIS = "2x food per harvest",
	PASS_DRUHA_LIHEN = "Extra Nest",
	PASS_DRUHA_LIHEN_POPIS = "Hatch one more egg",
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
	return `Visit {jmeno}`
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
	return `You are visiting {jmeno}'s island. Press E at a rock or tree to help clean up: you both earn gold!`
end

-- Navstevy (24. 12., client/OknoNavstevy a Controllers/Navstevy). Jmena jsou vzdy DisplayName.
Texty.NAVSTEVY = {
	titul = "Islands",
	otevrit = "See all islands",
	ostrovy = "Islands",
	navstivit = "Visit",
	muj = "My island",
	druhu = function(mam: number, celkem: number): string
		return `{mam}/{celkem} pets`
	end,
	nejlepsi = function(jmeno: string, level: number): string
		return `Lv {level} {jmeno}`
	end,
	zacina = "Just started",
	sam = "You have the sea to yourself!",
	samPopis = "New islands show up here.",
	pozvat = "Invite friends",
	pozvatNejde = "Can't invite right now",
	doPristavu = "Harbor",
	domu = "Home",
	srdci = function(kolik: string): string
		return if kolik == "1" then "1 heart" else `{kolik} hearts`
	end,
	datSrdce = function(jmeno: string): string
		return `Give {jmeno}'s island a heart`
	end,
	prisel = function(jmeno: string): string
		return `{jmeno} is visiting you!`
	end,
	priselPopis = "Go say hi at your island!",
	dostal = function(jmeno: string): string
		return `{jmeno} loves your island!`
	end,
	dal = function(jmeno: string): string
		return `{jmeno}'s island got your heart!`
	end,
	odmena = function(zlato: number, srdci: string): string
		return if zlato > 0 then `+{zlato} gold  ·  {srdci}` else srdci
	end,
	plno = function(jmeno: string): string
		return `{jmeno}'s island is full of love!`
	end,
	plnoPopis = "No more hearts today. Come back tomorrow!",
	zavreno = function(jmeno: string): string
		return `{jmeno} left the game`
	end,
	zavrenoPopis = "You sailed back to the harbor.",
	zkusebniHost = "Test Guest",
	zkusebni = { "Test Guest", "Test Captain", "Test Newbie" },
	-- Ram cedulky u srdicka (RAMY v shared/Navstevy)
	ramy = { zlaty = "Golden frame", stribrny = "Silver frame" },
	kRamu = function(chybi: number, ram: string): string
		return `{chybi} more {if chybi == 1 then "heart" else "hearts"} to a {ram}!`
	end,
	ramNejvyssi = "Your island has the best frame!",
} :: any

function Texty.plachty(mam: number, celkem: number): string
	return `Sails {mam}/{celkem}`
end

function Texty.pisenCil(znaky: string): string
	return "Goal: " .. znaky
end

function Texty.pisenHraje(jmeno: string): string
	return jmeno .. " is playing..."
end

-- Sber z budov, vyloha farmy a pass Collect All (zadani autora 20. 12.; Controllers/Sber,
-- Controllers/Vyloha, okno Farm a tlacitko Collect v Hud)
Texty.PASS_SBER_VSEHO = "Collect All"
Texty.PASS_SBER_VSEHO_POPIS = "Collect all in one tap"
Texty.SBER_VEJCE = "Egg ready"
Texty.VYLOHA_CEKA = "Growing..."
Texty.VYLOHA_ZAMCENO = "Locked"
Texty.VYLOHA_MALO = "Need gold"
Texty.FARMA_ZASADIT_VSE = "Plant all"
Texty.FARMA_SKLIDIT_VSE = "Harvest all"

local function minuty(sekund: number): string
	if sekund < 60 then
		return `{sekund}s`
	end
	local zbytek = sekund % 60
	return if zbytek > 0 then `{sekund // 60}m {zbytek}s` else `{sekund // 60}m`
end

function Texty.vylohaNadpis(cislo: number, uroven: number): string
	return `Farm {cislo}  ·  Level {uroven}`
end

function Texty.vylohaCena(cena: number, sekund: number): string
	return `{cena}  ·  {minuty(sekund)}`
end

function Texty.vylohaJidlo(jidlo: number): string
	return `+{jidlo} food`
end

function Texty.vylohaZamek(uroven: number): string
	return `Farm Lv {uroven}`
end

function Texty.vylohaRoste(jmeno: string, cas: string): string
	return `{jmeno}  ·  ready in {cas}`
end

function Texty.vylohaZrala(jmeno: string): string
	return `{jmeno} is ready!`
end

function Texty.vylohaSklidit(jidlo: number): string
	return `Harvest +{jidlo} food`
end

-- Vybava farmy (24. 12.): jmena a ucinek po stupnich, klic = id z Plodiny.VYBAVA ("domek" = uroven domku)
Texty.VYBAVA = {
	domek = "Farm House",
	kropeni = "Sprinkler",
	puda = "Rich Soil",
	strasak = "Scarecrow",
} :: { [string]: string }
Texty.VYBAVA_POPIS = {
	domek = "Unlocks a new crop",
	kropeni = "Crops grow faster",
	puda = "More food per harvest",
	strasak = "Chance to harvest double",
} :: { [string]: string }
Texty.DVOJITA_SKLIZEN = "Double harvest!"
-- Vzacna uroda (Plodiny.VZACNE): napis nad polem, znacka v okne Farm a stitek po sklizni
Texty.VZACNA = { obri = "Giant", zlata = "Golden" } :: { [string]: string }
function Texty.vzacnaPlodina(vzacna: string, jmeno: string): string
	return `{Texty.VZACNA[vzacna]} {jmeno}!`
end
function Texty.vzacnaZnacka(vzacna: string, nasobek: number): string
	return `{Texty.VZACNA[vzacna]} x{nasobek}`
end
function Texty.vzacnaSklizen(vzacna: string, nasobek: number): string
	return `{Texty.VZACNA[vzacna]} harvest x{nasobek}!`
end
Texty.FARMA_CO_SAZET = "What shall we grow?"
Texty.VYBAVA_MAX = "MAX"
-- ucinek = Plodiny.ucinek(id, stupen): nasobek casu, nasobek jidla, nebo sance. Stupen 0 nic neprida.
local function procenta(id: string, ucinek: number): number
	return math.round((if id == "kropeni" then 1 - ucinek elseif id == "puda" then ucinek - 1 else ucinek) * 100)
end
function Texty.ucinekVybavy(id: string, ucinek: number): string
	local p = procenta(id, ucinek)
	if p <= 0 then
		return "No bonus yet"
	elseif id == "kropeni" then
		return `Grows {p}% faster`
	elseif id == "puda" then
		return `{p}% more food`
	end
	return `{p}% double`
end
-- Co zmeni dalsi stupen: "10% > 20% faster"
function Texty.vybavaZmena(id: string, ted: number, potom: number): string
	local slovo = if id == "kropeni" then "faster" elseif id == "puda" then "more food" else "double"
	return `{procenta(id, ted)}% > {procenta(id, potom)}% {slovo}`
end

-- Okno Farm (navrh z Figmy, 24. 12.)
Texty.FARMA_PLODINY = "Crops"
Texty.FARMA_VYBAVA = "Upgrades"
Texty.FARMA_TAHLE = "Growing"
Texty.FARMA_ZRALA = "Ready!"
Texty.FARMA_DUM = "House"
Texty.FARMA_NEJLEPSI = "Best"
Texty.FARMA_VYLEPSIT_DUM = "Upgrade house"
Texty.FARMA_DUM_MAX = "Max level"
Texty.FARMA_VSE_ODEMCENO = "Every crop unlocked"
Texty.FARMA_NESTOJI = "Add another farm to grow more food at once."
Texty.FARMA_PRVNI = "Build your first farm and grow food for your pets."
Texty.FARMA_ZDARMA = "Free"
Texty.FARMA_POSTAVIT = "Build it"
Texty.FARMA_MAX = "Max"
Texty.FARMA_MALO_ZLATA = "You need more gold"
Texty.FARMA_ROSTE = "This farm is already growing"
Texty.PLEVEL = "Weeds"
Texty.FARMA_ZAROSTLA_RADA = "Cut all the weeds on your farm first!"
function Texty.farmaPotrebuje(uroven: number): string
	return `Needs farm Lv {uroven}`
end
function Texty.farmaOdemkne(plodina: string): string
	return `Unlocks {plodina}`
end
function Texty.farmaZisk(jidlo: string): string
	return `+{jidlo} food`
end
function Texty.farmaVsechny(farem: number): string
	return `All farms x{farem}`
end
function Texty.farmaSkliditVsechny(farem: number): string
	return `Harvest all {farem}`
end

-- Hromadne sazeni v okne Farm: kolik farem se osazi a za kolik zlata
function Texty.farmaZasaditVse(jmeno: string, farem: number, cena: number): string
	return if farem > 0 then `Plant {jmeno} x{farem}  ·  {cena} gold` else "Plant all"
end

function Texty.farmaSkliditVse(farem: number): string
	return if farem > 0 then `Harvest all ({farem})` else "Harvest all"
end

-- Okno My Pets (navrh z Figmy, 24. 12.)
Texty.PETS_KRIZIT = "Breed"
Texty.PETS_VSE = "All"
Texty.PETS_VZIT = "Take along"
Texty.PETS_DOMU = "Send home"
-- Pruh na jevisti okna My Pets: co mazlicek da hraci, kdyz s nim jde (cisla jsou v Shared.Partak)
Texty.PETS_SEBOU = {
	kdyby = "As buddy",
	jde = "With you", -- i odznak na karte
}
Texty.PETS_MAX = "Max level"
Texty.PETS_VEJCE = "Hatch an egg"
Texty.PETS_ZADNY = "Your pets will show up here."
Texty.PETS_RAZENI = { "Best earners", "Highest level", "Rarest" }
Texty.PETS_OKNO = { kniha = "Book", lihnout = "Hatch" } -- kratka tlacitka (client/OknoMazlicku)
function Texty.petsKrmit(jidlo: string): string
	return `Feed {jidlo}`
end
function Texty.petsRust(faze: string, uroven: number, mam: string, treba: string?): string
	return `{faze} · level {uroven}{if treba then ` · {mam}/{treba} food` else ""}`
end
function Texty.petsZaMinutu(zlato: string): string
	return `{zlato}/min`
end
function Texty.petsZiskXp(xp: number): string
	return `+{xp} XP`
end
function Texty.petsFaze(faze: string, uroven: number): string
	return `{faze} · Lv {uroven}`
end
-- Co chybi do dalsi urovne (client/PraniMazlicka)
function Texty.petsDavek(davek: number, uroven: number): string
	return `{davek} {if davek == 1 then "throw" else "throws"} to Lv {uroven}`
end
function Texty.petsChybiJidlo(jidlo: string): string
	return `Need {jidlo} food`
end

-- Panel vybehu, okno My Pets a Collection Book (napady autora N5b a N5d, 20. 12.)
Texty.MOJI_MAZLICCI = "My Pets"
Texty.VYZVA_VYBEH = "Pets" -- vyzva na E u branky vybehu
Texty.PANEL_VYLEPSIT = "Upgrade"
Texty.PANEL_MALO_JIDLA = "No food left. Harvest your farms!"
Texty.PANEL_PRAZDNY = "No pets live here yet. Hatch an egg at the tower!"
Texty.MAZLICCI_ZADNI = "No pets yet. Take your first egg to the tower and hatch it!"
Texty.MAZLICCI_BEZ_DOMOVA = "No home"
Texty.KNIHA = "Collection"
Texty.KNIHA_ZPET = "Back"
Texty.KNIHA_NEZNAMY = "???"
Texty.KNIHA_NEOBJEVEN = "Not discovered yet"
Texty.KNIHA_JAK = "How to get"
Texty.KNIHA_NOVY = "NEW!"
-- Navod, jak druh ziskat, a zlata kniha za celou sbirku
Texty.KNIHA_VEJCE_OBCHOD = "Shop"
Texty.KNIHA_HNIZDO = "Sea nest"
Texty.KNIHA_LOV = "Egg Hunt"
Texty.KNIHA_ZLATA = "Golden Book"
Texty.KNIHA_ZLATA_POPIS = "Find every pet!"
Texty.KNIHA_ZLATA_HOTOVO = "All pets found!"
-- Rada, kdyz hrac nema co delat a na skalkach v mori ceka vejce (Systems/Skalky)
Texty.RADA_SKALKY = "Egg nests wait on the rocks in the sea. Swim out and bring an egg home!"

-- Sber zlata bez passu Collect All: tlacitko Collect je zamcene, sbira se kliknutim na mince nad vybehy
Texty.RADA_VYBER_MINCE = "You are out of gold. Tap the coins above your habitats to grab what your pets earned."
Texty.RADA_MINCE_BRZY = "Your pets are earning gold. Coins will pop up above their habitats soon!"
function Texty.radaVyberMince(co: string): string
	return `Your pets earned enough for {co}. Tap the coins above their habitats!`
end

-- Okno Battle po porazeni krale (pruh pribehu je cely zlaty, kral jde vyzvat znovu)
-- Stitek s dalsim milnikem souostrovi (Controllers/Milnik) a rada u cedule mostu
Texty.MILNIK_PARCELY = "Farmland plots"
function Texty.milnikMost(ostrov: string): string
	return `Bridge to {ostrov}`
end
Texty.MILNIK_HOTOVO = "All islands unlocked"
function Texty.radaMostTady(ostrov: string): string
	return `You are at the bridge signs! Step up to the {ostrov} sign and pay: the next part builds itself.`
end

-- Dungeony (docs/Dungeony): okno Battle a panel po vyhre. Duvody (most, klice, staviSe) stoji na tlacitku Fight.
Texty.DUNGEON = {
	boj = "Fight!",
	znovu = "Fight again",
	kral = "The King",
	bosu = function(porazenych: number, celkem: number): string
		return `Bosses beaten {porazenych} of {celkem}`
	end,
	patro = function(patro: number): string
		return `Floor {patro}`
	end,
	klicu = function(mam: number, celkem: number): string
		return `{mam} of {celkem} keys`
	end,
	korun = function(mam: number, celkem: number): string
		return `{mam} of {celkem} crowns`
	end,
	souper = function(misto: string, patro: number): string
		return `{misto} Floor {patro}`
	end,
	hotovo = "Cleared",
	odmena = "Win",
	most = function(ostrov: string): string
		return `Build the bridge to {ostrov}`
	end,
	klice = "Beat all three bosses first",
	staviSe = "The Arena is being built",
	zdarma = "Free to build",
	zamceno = "Locked",
	klic = "Key",
}
-- Odveta krale (T42): radek po vyhre
function Texty.korunaZiskana(koruna: number, celkem: number): string
	return `Crown {koruna} of {celkem} is yours!`
end

-- Radek pod jmenem v panelu vybehu: "Lv 6 · 1 level to Adult"
function Texty.panelUroven(cislo: number): string
	return `Lv {cislo}`
end

function Texty.panelMist(obyvatel: number, kapacita: number): string
	return `Pets {obyvatel}/{kapacita}`
end

-- Hlavicka okna My Pets: "24 pets · 2000 food"
function Texty.mazlickuCelkem(pocet: number, jidlo: number): string
	return `{pocet} {if pocet == 1 then "pet" else "pets"} · {jidlo} food`
end

-- Tlacitko knihy v rohu okna My Pets
function Texty.knihaTlacitko(objeveno: number, celkem: number): string
	return `Book {objeveno}/{celkem}`
end

function Texty.knihaObjeveno(objeveno: number, celkem: number): string
	return `{objeveno} / {celkem} discovered`
end

function Texty.knihaMam(pocet: number): string
	return if pocet == 0 then "You have none right now" else `You have {pocet}`
end

-- T47 (pruchod noveho hrace): rady k setbe, k rozestavenemu mostu a k novemu ostrovu
-- Setba: kdy = "lihne" (vejce se lihne), "mlade" (mlade ma hlad), jinak dorostli mazlicci. plodina = nejlepsi,
-- kterou hrac smi a muze zasadit. farmaNa = jmeno ostrova s farmou, kdyz hrac stoji na jinem svem ostrove
-- (ikona pytliku je nad farmou, okno Farm sazi odkudkoli).
function Texty.radaZasad(kdy: string, plodina: string, farmaNa: string?): string
	local uvod = if kdy == "lihne" then "Your egg is hatching." elseif kdy == "mlade" then "Your baby needs food." else "Your pets need food to grow."
	local konec = if kdy == "lihne" then " meanwhile!" else "!"
	if farmaNa then
		return `{uvod} Your farm is on {farmaNa}: walk back or open Farm and plant {plodina}{konec}`
	end
	return `{uvod} Tap the seed bag above your farm and plant {plodina}{konec}`
end
-- Rozestaveny most, na dalsi dil hrac nema: kolik zlata chybi
function Texty.radaSetriMost(ostrov: string, chybi: number): string
	return `Your bridge to {ostrov} needs {chybi} more gold for its next part. Collect your gold and clear junk!`
end
Texty.CIL_DIL_MOSTU = "the next bridge part"
-- Most je dostaveny, hrac na novem ostrove jeste nebyl
function Texty.radaPrejdiMost(ostrov: string): string
	return `Your bridge is finished! Walk across it to {ostrov}.`
end
-- Prvni prichod na novy ostrov: k cemu ostrov je (vic mista, vlastni prekazky, dominanta)
function Texty.radaNovyOstrov(cislo: number, jmeno: string): string
	if cislo == 2 then
		return `{jmeno} is yours: more room for habitats! Clear its overgrown plots and visit the great cherry tree.`
	elseif cislo == 3 then
		return `{jmeno} is yours: more room for habitats! Clear its ice and snow and visit the frozen pond.`
	end
	return `{jmeno} is yours: more room for habitats! Clear it with your tools and build here.`
end

Texty.NOVINKY_TITUL = "What's new" -- okno s update logem (shared/Novinky)

-- Denni ukoly na kapitanove nastence (prototyp, Config.PROTOTYP.UKOLY)
Texty.UKOLY = {
	nazev = "Captain's Board",
	otevrit = "Daily tasks",
	druhy = {
		coins = "Collect coins from your pets",
		harvest = "Harvest your farm",
		feed = "Feed your pets",
		clear = "Clear junk on your island",
		hatch = "Hatch an egg",
		nest = "Take an egg from a sea nest",
		win = "Win a battle",
		breed = "Start breeding two pets",
		visit = "Visit another player's island",
		help = "Help clear a friend's island",
		hunt = "Finish an Egg Hunt",
	} :: { [string]: string },
	vzit = "Claim",
	hotovo = "Done!",
	otevritTruhlu = "Open",
	truhla = "Finish all 3",
	karta = "Come back every day!",
	den = function(i: number): string
		return `Day {i}`
	end,
	vzacne = "Rare",
	nic = "Finish a task first",
	vse = "All done for today!",
	plno = "Your nests are full. Hatch an egg first!",
	zacatek = "Hatch your first pet to get daily tasks!",
	splneno = "Task done! Claim your reward.",
	novyDen = "New daily tasks!",
}
function Texty.ukolyZa(sekund: number): string
	return `New tasks in {sekund // 3600}h {sekund % 3600 // 60}m`
end
function Texty.ukolyVejce(druh: string): string
	return `You got a {druh} egg!`
end

-- Zakopane poklady (prototyp, Shared.Poklady)
Texty.POKLADY = {
	truhla = "Buried treasure",
	tady = "Dig here!",
	kus = "Map piece found!",
	zbyva = function(kolik: number): string
		return `{kolik} more to go`
	end,
	mapa = function(ostrov: string): string
		return `Treasure on {ostrov}!`
	end,
	kopej = "Dig at the red X",
	vejce = function(jmeno: string): string
		return `{jmeno} egg, now in your nest`
	end,
}

-- Spolecna odmena za Egg Hunt (Systems/Parkour, Controllers/Posadka)
Texty.POSADKA = {
	tabule = "More finishers = gold for all!",
	clen = function(kdo: string, clenu: number): string
		return `Crew of {clenu}! {kdo} made it!`
	end,
	odmena = function(zlato: number, gemy: number): string
		return `Crew reward  +{zlato} gold{if gemy > 0 then "  +1 gem" else ""}`
	end,
	plno = "Your nests are full!",
	naruc = function(jmeno: string): string
		return `{jmeno} egg is in your arms. Bring it home!`
	end,
}

-- Pocasi celeho sveta (prototyp, Shared.Pocasi)
Texty.POCASI = {
	golden = { jmeno = "Golden Hour", popis = "Your pets earn 50% more coins!" },
	rainbow = { jmeno = "Growth Spurt", popis = "Crops grow twice as fast!" },
	stars = { jmeno = "Shooting Stars", popis = "Run to the fallen stars!" },
	hvezda = function(zlato: number, gemy: number, kolik: number, nejvic: number): string
		return `+{zlato} gold{if gemy > 0 then "  +1 gem" else ""}  ({kolik}/{nejvic})`
	end,
}

-- Utoky a Training Dojo (prototyp, Shared.Utoky; jmena a popisy utoku jsou tam)
Texty.UTOK_OMRACEN = "Stunned!"
Texty.UTOK_VYNECHAL = "Dizzy..."
Texty.UTOK_JISTY = "Steady hit"
Texty.UTOK_ZIVLU = "Element hit"
Texty.KARTA_DOJA = "Teach your pets new attacks"
function Texty.utokZasah(kdo: string, utok: string): string
	return `{kdo}: {utok}!`
end
function Texty.utokChysta(kdo: string, utok: string): string
	return `{kdo} gets ready: {utok}!`
end
function Texty.utokCeka(tahu: number): string
	return if tahu == 1 then "1 turn" else `{tahu} turns`
end
-- Pruh souboje (client/PruhSouboje)
Texty.BOJ_SUPER = "Super effective!"
Texty.BOJ_SLABE = "Not very effective"
Texty.BOJ = {
	patro = function(patro: number): string
		return `Floor {patro}`
	end,
	silny = function(zivel: string): string
		return `Strong vs {zivel}`
	end,
	slaby = function(zivel: string): string
		return `Weak vs {zivel}`
	end,
	zivlem = function(zivel: string): string
		return `{zivel} power`
	end,
	nabiji = function(tahu: number): string
		return `Ready in {Texty.utokCeka(tahu)}`
	end,
	hori = "Burning",
	stit = "Shield",
	posila = "Power up",
	vejce = "Egg",
}
-- Tym do areny (client/OknoBoj, PruhSouboje)
Texty.TYM = {
	nejlepsi = "Best team",
	muj = "Your team",
	pridej = "Add a pet",
	snadny = "Looks good!",
	tesny = "Close fight",
	tezky = "Very hard",
	padlKdo = function(kdo: string): string
		return `{kdo} is down!`
	end,
	mujNastup = function(zbyva: number): string
		return if zbyva <= 0 then "Your last pet. Give it all!" else `{zbyva} more waiting behind.`
	end,
	jehoNastup = function(zbyva: number): string
		return if zbyva <= 0 then "The last rival!" else `{zbyva} more behind this one.`
	end,
}
-- Vysledek souboje (client/VysledekSouboje) a rada po prohre (client/RadaSouboje)
Texty.VYSLEDEK = {
	sam = function(kdo: string): string
		return `{kdo} beat the whole team alone!`
	end,
	stoji = function(kolik: number, celkem: number): string
		return if kolik >= celkem then `All {celkem} pets are still standing!` else `{kolik} of {celkem} pets still standing!`
	end,
	zbyvaTym = function(rivalu: number, procent: number): string
		return `{rivalu} {if rivalu == 1 then "rival" else "rivals"} left · {procent}% health`
	end,
	doplnit = function(kdo: string): string
		return `There is a free spot! Add your {kdo} to the team.`
	end,
	vylihnout = "Your team can have 3 pets. Hatch another one!",
	lepsiTym = "Tap Best team in the Battle window!",
	tesne = "So close!",
	-- zbylo = zivoty mazlicka po vyhre, podil 0 az 1
	vyhra = function(zbylo: number, podil: number): string
		return if podil >= 1 then "Not a scratch! Perfect win!" elseif podil < 0.2 then `Phew! Only {zbylo} health left!` else `Your pet still had {zbylo} health!`
	end,
	-- podil zivotu, ktery souperi zbyl
	prohra = function(podil: number): string
		return if podil <= 0.12 then "One more hit would do it!" elseif podil <= 0.35 then "You almost had it!" else "A tough one. Here is a plan:"
	end,
	zbyva = function(procent: number): string
		return `{procent}% health left`
	end,
	vejce = function(jmeno: string): string
		return `{jmeno} egg is in your nest!`
	end,
	vejceNese = function(jmeno: string): string
		return `{jmeno} egg is in your arms. Free up a nest!`
	end,
	vejceNahrada = "No room for an egg: bonus gems!",
	vejceNikam = "No room for an egg this time.",
	dalsi = "Next up",
	odveta = "Try again",
	koruny = function(kolik: number, z: number): string
		return `Crowns {kolik}/{z}`
	end,
	sampion = "Champion of the Isles!",
	zkus = "Try this",
	nebo = " or ",
	krmit = function(kdo: string, level: number, souper: string): string
		return `Feed your {kdo}! At Lv {level} it can beat {souper}.`
	end,
	rust = function(kdo: string): string
		return `Feed your {kdo}! Every level makes it stronger.`
	end,
	jiny = function(kdo: string, level: number, souper: string): string
		return `Bring your {kdo} Lv {level}! It fits {souper} better.`
	end,
	zivel = function(souper: string, zivly: string, kdo: string): string
		return `{souper} fears {zivly}. Hatch a {kdo}!`
	end,
	krizit = function(souper: string, zivly: string, kdo: string): string
		return `{souper} fears {zivly}. Breed a {kdo}!`
	end,
	strike = function(souper: string): string
		return `{souper} resists that element. Use Strike instead!`
	end,
	nauc = function(kdo: string, utok: string): string
		return `Teach your {kdo} {utok} in the Training Dojo!`
	end,
	postavDojo = function(kdo: string, utok: string): string
		return `Build a Training Dojo and teach your {kdo} {utok}!`
	end,
	vylepsi = function(utok: string, uroven: number): string
		return `Upgrade {utok} to level {uroven} in the Training Dojo!`
	end,
	znovu = "So close to the top! Save your best attacks and try again.",
}
Texty.DOJO = {
	jmeno = "Training Dojo",
	kratce = "Dojo",
	vyzva = "Train",
	vrozeny = "Born with it",
	prazdny = "Empty",
	nauc = "Learn",
	vylepsi = "Upgrade",
	pouzij = "Use",
	nejvys = "MAX",
	vyber = "Tap the attack to swap out",
	zrusit = "Cancel",
	zadny = "Hatch a pet first!",
	slotu = "Ready for battle",
	cena = "Cost",
	odLevelu = function(level: number): string
		return `Needs Lv {level}`
	end,
	-- Vlastnosti utoku v panelu ted -> po vylepseni
	rana = "Damage",
	horeni = "Burn / turn",
	leceni = "Heals",
	stit = "Blocks",
	omraceni = "Stun chance",
	posila = "Next hit",
	nabijeni = "Rests",
	hned = "Never",
	hotovo = function(co: string, utok: string, uroven: number): string
		return if co == "vys" then `{utok} is now level {uroven}!` elseif co == "slot" then `{utok} is ready!` else `Learned {utok}!`
	end,
}

-- Hlazeni a prani mazlicku (24. 12., Controllers/Prani). Klice pohladit az trik = napis v bubline.
Texty.PRANI = {
	pohladit = "Pet me!",
	svacina = "Snack?",
	vzit = "Take me along!",
	trik = "Watch this!",
	hladit = "Pet",
	nakrmit = "Give snack",
	shanet = "Find a snack", -- vyzva, kdyz hrac zadnou svacinu nema
	kdeKoupit = "Buy it at the Snack Stand!",
	plno = "Bag is full",
	koupeno = "+1 snack",
	koupit = function(cena: number): string
		return `Buy snack · {cena} gold`
	end,
	stanek = function(mam: number, vejde: number): string
		return `Snacks {mam}/{vejde}`
	end,
	malo = function(chybi: number): string
		return `Need {chybi} more gold`
	end,
	tancovat = "Do a trick",
	vzitSebou = "Take along",
	cizi = function(majitel: string, mazlicek: string): string
		return `{majitel}'s {mazlicek}`
	end,
	odmena = function(jidlo: number, zlato: number): string
		return if jidlo <= 0 then `+{zlato} gold` elseif zlato <= 0 then `+{jidlo} food` else `+{jidlo} food  +{zlato} gold`
	end,
} :: any

-- Kolo pozdravu (24. 12., Controllers/Pozdravy)
Texty.POZDRAVY = {
	mava = "Wave",
	tanec = "Dance",
	jasa = "Cheer",
	sedi = "Sit",
	petka = "High five",
	ukaz = "Show pet",
	placli = "HIGH FIVE!",
	vyzva = function(jmeno: string): string
		return `High five {jmeno}!`
	end,
	bezPartaka = "Pick a buddy in Pets first",
	zkusebni = "Test Friend",
} :: any

-- Rybareni (24. 12., jmena ryb jsou v Shared.Ryby)
Texty.RYBARENI = {
	vyzva = "Fish",
	ceka = "Waiting...",
	zaber = "Pull now!",
	drz = "Hold to reel!",
	velka = "Big one! Hold!",
	brzy = "Too early!",
	utekla = "It got away!",
	spolu = "Fishing together: faster bites!",
	odejit = "Walk away to stop",
	chytil = function(jmeno: string): string
		return `{jmeno} caught`
	end,
	delka = function(cm: number): string
		return `{cm} cm`
	end,
	zlato = function(kolik: number): string
		return `+{kolik} gold`
	end,
	mapa = "A piece of treasure map!",
	bota = "Who lost this?",
	prvni = "First one!",
	rekord = "Your new best!",
	nej = "Biggest catch here!",
	tabule = "BIGGEST CATCH",
	prazdna = "Nobody yet",
	prazdna2 = "Grab a rod!",
	naTabuli = function(ryba: string, cm: number): string
		return `{ryba}, {cm} cm`
	end,
} :: any

-- Ozdoby ostrova (24. 12., Shared.Dekorace; jmena a popisy druhu jsou tam)
Texty.OZDOBY = {
	karta = "Decor",
	vyber = "Pick one and place it anywhere.",
	zasoba = function(kolik: number): string
		return `{kolik} free` -- uz zaplacene, ze zasoby
	end,
	schovat = "Store it",
	stavba = "Store it and place it again for free.",
	plno = "Your island is full. Store some decor first.",
	druhPlny = "You have all of these.",
	malo = "Not enough gems.",
	jeskyne = "Open the cave in Farmland first.",
	zaGemy = function(jmeno: string, gemy: number): string
		return `{jmeno} · {gemy} {if gemy == 1 then "gem" else "gems"}`
	end,
	vchod = "Keep the doorway free.",
	sednout = "Sit",
	houpat = "Swing",
	foukat = "Blow on the fire",
	mince = "Toss a coin",
	stouchnout = "Poke",
} :: any

-- Filmove sceny (24. 12., client/Sceny.film)
Texty.STAVBA_HOTOVA = "New building!"
-- Tabulka nad stavenistem a napis po rekonstrukci (Controllers/Stavebnik)
Texty.STAVENISTE = {
	stavi = "Building",
	uroven = function(uroven: number): string
		return `Building level {uroven}`
	end,
	hotovo = function(uroven: number): string
		return `LEVEL {uroven}!`
	end,
	vybaveno = "READY!",
}
Texty.PRILET_VITEJ = "Welcome to"
Texty.PRILET_CIL = "Find your first egg!"
Texty.CIL_VEZ = "Bring your egg here!"
Texty.PRESKOCIT_OVLADAC = "Press B to skip"

-- Nacitaci obrazovka (client/Uvod)
Texty.UVOD = {
	nacita = "Waking up your islands...",
}
-- Vylihl se druh, ktery uz hrac ma: jen kostka nahore (client/RychleLihnuti). Nejdelsi jmeno ma asi 10 znaku.
function Texty.vylihlSe(jmeno: string): string
	return `{jmeno} hatched!`
end

-- Prvni minuty noveho hrace (24. 12.): karticka u tlacitka, ktere se prave ukazalo (Controllers/Odemykani),
-- a stitek s prvnimi kroky (Controllers/Milnik). Nazev se vejde do 14 a popis asi do 28 znaku.
Texty.ODEMCENO_NOVE = "New!"
Texty.ODEMCENO = {
	Build = { obrazek = "Build", nazev = "Build", popis = "Homes, farms and decorations." },
	Hrad = { obrazek = "Hrad", nazev = "Nests", popis = "Your eggs hatch here." },
	Farma = { obrazek = "Farma", nazev = "Farm", popis = "Grow food for your pets." },
	Sbirka = { obrazek = "Sbirka", nazev = "Pets", popis = "Meet and feed your pets." },
	Obchod = { obrazek = "Obchod", nazev = "Shop", popis = "New eggs, new friends!" },
	Ukoly = { obrazek = "Fajfka", nazev = "Daily tasks", popis = "Small jobs, nice rewards." },
	Souboj = { obrazek = "Souboj", nazev = "Battle", popis = "Wake the Arena to fight!" },
	Pristav = { obrazek = "Pristav", nazev = "Harbor", popis = "Meet players, hunt for eggs." },
	Pozdravy = { obrazek = "Mavani", nazev = "Say hi!", popis = "Wave, dance and high five." },
	Passy = { obrazek = "Passy", nazev = "Passes", popis = "Extra perks for your island." },
	Novinky = { obrazek = "Kniha", nazev = "What's new", popis = "See the latest updates." },
} :: { [string]: { obrazek: string, nazev: string, popis: string } }
Texty.MILNIK_KROKY = "First steps"
Texty.MILNIK_KROKY_HOTOVO = "First steps done!"

-- Kratke rady hlavni obrazovky (client/HudRada, 24. 12.). Prvni radek je nadpis, druhy upresneni a treti neni
-- videt: jmeno citace v Hud (citace), ktery vzroste, kdyz hrac radu splni. "zlato:300" = splneno od 300 zlata.
Texty.RADY = {
	VEZMI_VEJCE = "Find your first egg\nDig in the chicken yard!\nnese",
	UTEC = "Run to your tower!\n3 pecks and it is gone!\nvajec",
	NES_DONES = "Carry the egg home\nBring it to your tower.\nvajec",
	NES_PLNO = "Your nests are full\nHatch an egg to make room.\nmazlicku",
	KUP_VEJCE = "Buy an egg\nOpen the Shop.\nvajec",
	LIHNE_SE_ZAHON = "Build a farm house\nOpen Build to place it.\nfarem",
	PLEVEL = "Clear your old farm\nCut the weeds to open it.\nvypleto",
	LIHNE = "Your egg is hatching\nClear some junk meanwhile.\n",
	VYLIHNI = "Your egg is ready!\nOpen Nests and press Hatch!\nmazlicku",
	BOJUJ = "Win your first fight\nOpen Battle, pick a team.\npatro",
	NAKRM = "Feed your baby\nTap its habitat or Pets.\nvyvoj",
	SKLID = "Harvest your crops\nTap the crop at your farm.\njidlo",
	ROSTE = "Crops are growing\nCollect your gold meanwhile.\n",
	ZAHON = "Build a farm house\nPets need food. Open Build.\nfarem",
	VYBER_ZLATO = "Collect your gold\nTap the gold button (left).\nzlato",
	VYBER_MINCE = "Collect your gold\nTap the coins above habitats.\nzlato",
	PLNY_HABITAT = "A habitat is full!\nTap the coin above it.\nzlato",
	MINCE_BRZY = "Gold is on its way\nCoins will pop up soon.\n",
	CEKEJ = "Earn some gold\nClear junk with your tools.\n",
	SKALKY = "Find a sea nest\nSwim to the rocks for an egg.\nnese",
	KRIZ = "Breed two pets\nWalk to your Breeding Den.\nkrizeni",
	VEJCE_V_CHOVNE = "New egg in the Den!\nWalk there and collect it.\nvajec",
	PRISTAV = "Join the Egg Hunt\nTap Harbor to win a sail!\n",
	HOTOVO = "Done!",
	-- Predstaveni jedne nove veci, kdyz hrac zrovna ceka (client/RadyNovinek)
	PARTAK = "Take a buddy along\nOpen Pets, tap Take along.\npartak",
	OZDOBY = "Decorate your island\nOpen Build and pick one.\nozdob",
	POZDRAVY = "Someone is here!\nTap the hand to wave.\n",
	-- Po prvnim souboji: dalsi cil pribehu a co delat, kdyz je vsechno ostatni hotove
	zkouska = function(misto: string, patro: number, souper: string?): string
		local cil = if souper then `Beat {souper}` else `Win {misto} floor {patro}`
		return `{cil}\nOpen Battle, you are ready!\npatro`
	end,
	pripravit = function(misto: string, patro: number, souper: string?): string
		local cil = if souper then `Beat {souper}` else `Win {misto} floor {patro}`
		return `{cil}\nTrain in the Dojo or breed.\npatro`
	end,
	zriceniny = function(ostrov: string): string
		return `Find the {ostrov} Ruins\nBuild the bridge to {ostrov}.\n`
	end,
	KORUNA = "Win a crown\nFight the Ember King again!\nkral",
	druhy = function(chybi: number): string
		return `Fill your Pet Book\n{chybi} more pets to find.\nobjeveno`
	end,
	navsteva = function(jmeno: string): string
		return `Visiting {jmeno}\nClear junk, you both earn!\n`
	end,
	habitat = function(zivel: string): string
		return `Build {clen(zivel)} {zivel} Habitat\nOpen Build. It is free!\nhabitatu`
	end,
	druhyHabitat = function(zivel: string, cena: number): string
		return `Build {clen(zivel)} {zivel} Habitat\nSo two pets can breed. {cena} gold\nhabitatu`
	end,
	druheVejce = function(zivel: string): string
		return `Buy {clen(zivel)} {zivel} egg\nIts habitat is waiting.\nvajec`
	end,
	chybiDomov = function(zivel: string, druhy: string?): string
		local jaky = if druhy then `{zivel} or {druhy}` else zivel
		return `Make room for a pet\nAdd {clen(zivel)} {jaky} habitat.\nhabitatu`
	end,
	zasad = function(kdy: string, plodina: string, farmaNa: string?): string
		local jak = if farmaNa then `Your farm is on {farmaNa}.`
			elseif kdy == "mlade" then "Baby is hungry! Plant food."
			else "Tap the seed bag on the farm."
		return `Plant {plodina}\n{jak}\nosazeno`
	end,
	vyber = function(co: string): string
		return `Collect your gold\nEnough for {co}!\nzlato`
	end,
	vyberMince = function(co: string): string
		return `Tap your coins\nEnough for {co}!\nzlato`
	end,
	setri = function(co: string, cena: number): string
		return `Save {cena} gold\nFor {co}.\nzlato:{cena}`
	end,
	setriMost = function(ostrov: string, cena: number, chybi: number): string
		return `Save for the bridge\n{chybi} more to reach {ostrov}.\nzlato:{cena}`
	end,
	mistoUklid = function(co: string): string
		return `Clear the glowing junk\nRoom for {co}.\nuklid`
	end,
	parcela = function(cena: number): string
		return `Buy more land\nFind a land sign. {cena} gold\nparcel`
	end,
	ruinaParcela = function(cena: number, hned: boolean): string
		return `Buy the next plot\n{if hned then "Ruins stand there!" else "Ruins lie ahead."} {cena} gold\nparcel`
	end,
	ruinaUklid = function(arena: boolean): string
		return `Clear the {if arena then "Arena" else "Den"} ruins\nClear the glowing junk.\nbudov`
	end,
	ruinaDostavit = function(arena: boolean): string
		return `Rebuild the {if arena then "Arena" else "Den"}\nHit all piles with a hammer!\nbudov`
	end,
	arena = "Place your Arena\nOpen Build. It is free!\nbudov",
	chovna = "Place your Breeding Den\nOpen Build. It is free!\nbudov",
	most = function(ostrov: string): string
		return `Build the bridge\nPay at the {ostrov} sign.\nuseku`
	end,
	mostTady = function(ostrov: string): string
		return `Pay at the {ostrov} sign\nThe next part builds itself.\nuseku`
	end,
	prejdiMost = function(ostrov: string): string
		return `Visit {ostrov}\nCross your new bridge!\n`
	end,
	novyOstrov = function(cislo: number, jmeno: string): string
		return `Welcome to {jmeno}!\n{if cislo == 2 then "Find the great cherry tree!" elseif cislo == 3 then "Find the frozen pond!" else "More room for habitats."}\n`
	end,
}

-- Panel ukolu vlevo (client/HudRada)
Texty.UKOLY_PANEL = {
	nadpis = "Quests",
	pata = "Tap a quest to follow it",
}

-- Prisery na Farmlandu (Systems/Prisery, Controllers/Prisery)
Texty.PRISERY = {
	utok = "Attack",
	vlna = function(pocet: number): string
		return if pocet == 1 then "Something is digging up!" else "Monsters are digging up!"
	end,
	rada = "Hit them, or hide in your tower yard!",
	omdlel = "You are safe in your yard.",
	vzdaly = "Safe! They gave up.",
	odmena = function(zlato: number, jidlo: number): string
		return `+{zlato} gold` .. (if jidlo > 0 then ` and +{jidlo} food` else "")
	end,
}

-- Crystal Mine v jeskyni na konci Farmlandu (Shared.Dul, Shared.Hora)
Texty.DUL = {
	jmeno = "Crystal Mine",
	zavreno = "Something shines inside! Buy this plot of land to open.",
	vybrat = "Collect",
	hotovo = function(davek: number, zasoba: number): string
		return if davek >= zasoba then "Cart is full!" else `Ready: {davek}/{zasoba}`
	end,
	dalsi = function(sekund: number): string
		return `Next gem in {math.floor(sekund / 60)}:{string.format("%02d", sekund % 60)}`
	end,
}

-- Stavebni rezim (OvladaniStavby, VyberDomova, Stavba, KartaStavby)
Texty.STAVBA_UI = {
	cas = function(sekund: number): string
		local s = math.max(0, math.ceil(sekund))
		return `{s // 60}:{string.format("%02d", s % 60)}`
	end,
	stavi = function(sekund: number): string
		return `Building {Texty.STAVBA_UI.cas(math.max(1, sekund))}`
	end,
	vylepsuje = function(sekund: number): string
		return `Upgrading {Texty.STAVBA_UI.cas(math.max(1, sekund))}`
	end,
	pracuje = "Wait until the builder is done.",
	zavreno = "No gold until it is done.",
	ruina = "Clear the old ruins on your island and rebuild it.",
	presun = "Drop it here",
	mapa = "Map",
	mapaRada = "Buy land or tap a building.",
	vylepsit = "Upgrade",
	staveni = "Building",
	malo = function(kolik: number): string
		return `Need {kolik} more gold.`
	end,
	vetsi = function(kapacita: number): string
		return `Upgrade to fit {kapacita} pets.`
	end,
	presadit = "Tap a pet to move it to another home.",
	najitDomov = "Find home",
	domov = function(jmeno: string): string
		return `A home for {jmeno}`
	end,
	nastehovat = "Move in",
	brzy = "Not yet",
} :: any

-- Okno Build (client/OknoStavby)
Texty.STAVBA_OKNO = {
	postavit = "Place",
	kdo = "Who lives here",
	zamceno = "Locked", -- habitat jineho zivlu, nez ma prvni vejce
	domov = function(zivel: string): string
		return `Home for {zivel} pets`
	end,
	farma = "Farm", -- kratke jmeno na dlazdici
	chovna = "Den",
	mazlicku = "Pets",
	uroven = "Level",
	farem = "Farms",
	mam = "Placed",
	cas = "Build time",
}

-- Okno krmeni (client/OknoKrmeni, client/KrmeniCesta)
Texty.KRMENI = {
	titul = "Feeding",
	otevrit = "Feed", -- tlacitko v My Pets a v panelu vybehu
	povysil = function(cislo: number): string
		return `Level {cislo}!`
	end,
	radky = { sila = "Attack", zivoty = "Health", zlato = "Gold/min" },
	hodit = "Throw",
	hodyDo = function(uroven: number): string
		return `Throws to Lv {uroven}`
	end,
	pocet = function(hod: number, celkem: number): string
		return `{hod} / {celkem}`
	end,
	cena = "Cost",
	chybi = function(jidlo: string): string
		return `Need {jidlo} more`
	end,
	rada = "Tap or flick the food!",
	naFarmu = "Go to Farm",
	postavitFarmu = "Build a farm",
	hotovo = "Fully trained!",
	preskocit = "Skip", -- behem promeny
	zpet = "Back",
	krizeni = "Can breed now!",
	-- Popisky dvou podob po promene (client/EvoluceKarta)
	predtim = "Before",
	ted = "Now",
} :: any

-- Krystalove zily a trenink mazlicku v jeskyni (Shared.Jeskyne, Controllers/Jeskyne, Controllers/Trenink)
Texty.JESKYNE = {
	zila = "Crystal Vein",
	zlataZila = "Golden Vein",
	netopyr = "Crystal Bat",
	chytit = "Catch",
	vyletel = "A crystal bat! Catch it!",
	utekl = "The bat got away",
	zisk = function(kolik: number): string
		return `+{kolik} {if kolik == 1 then "crystal" else "crystals"}`
	end,
	doroste = function(sekund: number): string
		return `{math.floor(sekund / 60)}:{string.format("%02d", sekund % 60)}`
	end,
}
Texty.TRENINK = {
	jmeno = "Pet Training",
	vyzva = "Train",
	oltar = "Crystal Altar",
	vlastnosti = { sila = "Attack", zivoty = "Health", zlato = "Gold/min" },
	trenovat = "Train",
	hotovo = "MAX",
	zadny = "Hatch a pet first!",
	rada = "Crystals make a pet stronger forever.",
	chybi = function(kolik: number): string
		return `Need {kolik} more {if kolik == 1 then "crystal" else "crystals"}. Mine them in this cave.`
	end,
	plny = "This pet is fully trained!",
	stoupl = function(vlastnost: string): string
		return `{vlastnost} up!`
	end,
}

return Texty
