--!strict
-- Update log pro hrace (autor 24. 12.: "update log vzdy a dej ho i do hry"). Nejnovejsi verze je nahore
-- a jeji cislo je stejne jako Config.VERZE. Okno ukazuje Controllers/Novinky, sama se otevre jednou po updatu.
export type Zmena = { ikona: string, nazev: string, popis: string }
export type Vydani = { verze: string, nazev: string, den: string, zmeny: { Zmena } }

local Novinky: { Vydani } = {
	{
		verze = "0.44.1",
		nazev = "Castle by the Sea",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Hvezda", nazev = "All-new pets, 4 forms", popis = "Baby, Junior, Adult and a giant glowing Max at level 10. Every evolution is a show!" },
			{ ikona = "Souboj", nazev = "Bring a team of three", popis = "Pick up to 3 pets for the arena. When one falls, the next one jumps in." },
			{ ikona = "Stit", nazev = "Your buddy fights with you", popis = "The pet at your side attacks monsters and makes your sword and hearts stronger." },
			{ ikona = "Sbirka", nazev = "4 throws, 1 level", popis = "Every throw has a fixed price. Pets now grow from food only." },
			{ ikona = "Gemy", nazev = "Your own gem mine", popis = "Open the cave at the end of Farmland to discover gems. Its cart digs them for you!" },
			{ ikona = "Hrad", nazev = "Stone walls to the shore", popis = "A real castle wall guards your tower yard. Run inside and monsters give up." },
			{ ikona = "susenka", nazev = "Calmer pets, real snacks", popis = "Pets ask for things less often. Buy them cookies at the new Snack Stand!" },
			{ ikona = "Kniha", nazev = "Play your own way", popis = "Arrows only guide your first steps. Later, press Q and pick a quest to follow." },
			{ ikona = "Build", nazev = "Tidy building", popis = "Press B to build and P for pets. Buildings keep a small gap between them." },
			{ ikona = "Farma", nazev = "Leafier islands", popis = "Trees, bushes and rocks are made of smaller bricks, and gold coins shine." },
			{ ikona = "Voda", nazev = "Hear your island", popis = "Waves on the beach, birds in the meadow and dripping water in the cave." },
		},
	},
	{
		verze = "0.44.0",
		nazev = "The Builder Moves In",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Build", nazev = "Meet your builder", popis = "He puts up scaffolding and builds from the ground up. Upgrades take a moment too!" },
			{ ikona = "Gemy", nazev = "Dig in the Crystal Mine", popis = "The mountain moved onto your island. Mine crystals inside and catch the crystal bat!" },
			{ ikona = "Souboj", nazev = "Pet Training", popis = "Trade crystals at the altar for more Attack, Health or Gold. It lasts forever." },
			{ ikona = "Sbirka", nazev = "Throw the food!", popis = "Your pet jumps and catches it. See what every new level brings before you get there." },
			{ ikona = "Hnizdo", nazev = "Move in up close", popis = "Pick a home for your new pet right at the habitat, not from the sky." },
			{ ikona = "Hvezda", nazev = "A world that breathes", popis = "Sunrises, gusts of wind, drifting clouds and lanterns that glow at night." },
		},
	},
	{
		verze = "0.43.0",
		nazev = "Brick by Brick",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Build", nazev = "Rebuild the ruins", popis = "Clear a ruin, then hammer it back together piece by piece until it levels up!" },
			{ ikona = "Zeme", nazev = "Wild growth", popis = "Your plots start overgrown. Press C to cut the bushes, some of them hide gold." },
			{ ikona = "Stit", nazev = "Castle walls", popis = "A crumbling wall guards your tower. The painted line marks the safe yard." },
			{ ikona = "Hvezda", nazev = "Pets grow up in style", popis = "Your buddy gets its own scene when it reaches a new age." },
			{ ikona = "Kniha", nazev = "A brand new look", popis = "Windows, pop-ups and buttons are all made of bricks now. Buildings snap together too!" },
			{ ikona = "Farma", nazev = "Growth Spurt", popis = "Rainbow Rain is gone. The bonus stays: crops still grow twice as fast." },
		},
	},
	{
		verze = "0.42.0",
		nazev = "Wild Farmland",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Hnizdo", nazev = "Dig up your first egg", popis = "It is buried in the chicken yard. Grab it and run, the rooster is watching!" },
			{ ikona = "Souboj", nazev = "Monsters attack!", popis = "They crawl out of the dirt. Fight with your sword and your buddy, or hide in the yard by your tower." },
			{ ikona = "Hvezda", nazev = "A new way to dig", popis = "Hit, step, hit again. Rocks and trees come in three levels, and some hide a crate." },
			{ ikona = "Gemy", nazev = "Crystal Mine", popis = "Farmland has its own mountain. Buy the plot next to it to open the cave." },
			{ ikona = "Kniha", nazev = "Clearer icons", popis = "Redrawn so you can tell them apart at a glance." },
		},
	},
	{
		verze = "0.41.0",
		nazev = "Easy on the Eyes",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Zeme", nazev = "Calmer screen", popis = "One quiet color for every button. Green means go, gold means selected." },
			{ ikona = "Kniha", nazev = "Focus on the window", popis = "The world dims behind an open window. Tap outside to close it." },
			{ ikona = "Farma", nazev = "New Farm window", popis = "Crops and upgrades have their own tabs, and only the next locked crop is shown." },
			{ ikona = "Zlato", nazev = "Less on screen", popis = "Gold per minute sits right under your gold, and there is one hint at a time." },
		},
	},
	{
		verze = "0.40.0",
		nazev = "Gone Fishing",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Ryba", nazev = "Go fishing!", popis = "Sit by the water, wait for a bite and reel it in. Friends make fish bite faster!" },
			{ ikona = "Kniha", nazev = "11 kinds of fish", popis = "Rare ones bite too. The harbor board shows the biggest catch." },
			{ ikona = "Most", nazev = "Islands worth the trip", popis = "Blossom and Frost are bigger goals now. Your finished bridges stay yours." },
			{ ikona = "Souboj", nazev = "A longer adventure", popis = "Pets grow slower after level 3 and late bosses are tougher. Train at the Dojo!" },
			{ ikona = "Farma", nazev = "Fairer farms", popis = "Bigger crops cost less, give less food and save you clicks." },
		},
	},
	{
		verze = "0.39.0",
		nazev = "First Steps",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Hrad", nazev = "A smoother start", popis = "Buttons unlock one by one, right when you need them." },
			{ ikona = "Zeme", nazev = "Golden trail", popis = "Follow the arrows on the ground to your next step." },
			{ ikona = "Souboj", nazev = "Better hints", popis = "The hint on top now knows what to do after your first win." },
			{ ikona = "Pristav", nazev = "Sail from anywhere", popis = "You can sail away even while sitting on a swing." },
			{ ikona = "Build", nazev = "Lighter evenings", popis = "Islands full of lamps do less work, so they should run smoother." },
		},
	},
	{
		verze = "0.38.0",
		nazev = "Say Hi!",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Mavani", nazev = "Greetings", popis = "Press G to wave, dance, sit or cheer. Your buddy copies you!" },
			{ ikona = "Petka", nazev = "High five!", popis = "Raise your hand next to a friend. Your buddies love it and earn XP." },
			{ ikona = "Build", nazev = "Decorate your island", popis = "12 decorations in Build: a swing, a fountain, a campfire and a statue of your best pet." },
			{ ikona = "Hnizdo", nazev = "Nest guardians", popis = "A volcano, a giant coral, a huge mushroom and a windmill now guard the sea eggs." },
			{ ikona = "Voda", nazev = "The sea is alive", popis = "Swim with a turtle and look out for dolphins and a whale." },
			{ ikona = "Zeme", nazev = "Blossom and Frost", popis = "Lanterns and dragonflies in Blossom, a penguin family on Frost." },
		},
	},
	{
		verze = "0.37.0",
		nazev = "Friendly Isles",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Pristav", nazev = "Visit friends", popis = "See every island, sail over and leave a heart. Pets wave hello!" },
			{ ikona = "Krizeni", nazev = "Pets at home", popis = "They eat from the bowl, play with toys and nap in their little house." },
			{ ikona = "Zeme", nazev = "Your island lives", popis = "Bubbling lava, storm clouds, a castle fountain and cleaner signs." },
			{ ikona = "Plachty", nazev = "Wild Egg Hunts", popis = "Shipwrecks, giant jellyfish, a stormy Kraken and a spyglass to watch friends run." },
			{ ikona = "Zlato", nazev = "A livelier screen", popis = "Coins fly to your wallet and your own pet acts out the daily tasks!" },
			{ ikona = "Souboj", nazev = "Victory party", popis = "Rewards fly in after a win, and the Dojo shows every attack live before you buy it." },
		},
	},
	{
		verze = "0.36.0",
		nazev = "Pet Party",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Souboj", nazev = "Battles are a show", popis = "Big entrances, unique moves, new attack cards and a slow-motion final hit!" },
			{ ikona = "Krizeni", nazev = "Pet your pets", popis = "Press F to cuddle. Pets make wishes too: grant them for XP and gold." },
			{ ikona = "Farma", nazev = "Living farms", popis = "Crops sway, chickens roam and rare Giant or Golden crops can grow!" },
			{ ikona = "Sbirka", nazev = "Movie moments", popis = "Hatching, growing up and new islands are now little movies." },
			{ ikona = "Kniha", nazev = "Collection Book", popis = "Turn the pages, meet every pet at home and see how to get it." },
			{ ikona = "Plachty", nazev = "Fly your sail", popis = "Try every sail on your own ship before you pick one." },
		},
	},
	{
		verze = "0.35.0",
		nazev = "Sunset Isles",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Hnizdo", nazev = "Hatching is a show", popis = "Shells fly, lights flash and every rarity has its own entrance." },
			{ ikona = "Hvezda", nazev = "Sunsets and stars", popis = "Evenings with glowing lanterns and northern lights above Frost." },
			{ ikona = "Zeme", nazev = "Giant landmarks", popis = "A huge cherry tree, an ice mountain and islands floating in the sky." },
			{ ikona = "Krizeni", nazev = "Love at the Den", popis = "Pick two pets, watch them meet and see which new kinds can hatch!" },
			{ ikona = "Pristav", nazev = "Hunt crews", popis = "Finish the same Egg Hunt together and everybody earns gold!" },
			{ ikona = "Sbirka", nazev = "Livelier pets", popis = "They greet you, play tag and sleep at night. Your buddy jumps with you." },
			{ ikona = "Build", nazev = "3D build cards", popis = "See every building before you place it." },
		},
	},
	{
		verze = "0.34.0",
		nazev = "Captain's Tide",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Plachty", nazev = "The captain arrives", popis = "Captain Blackwake sails to the Harbor and pulls a parkour out of the sea!" },
			{ ikona = "Koruna", nazev = "Rare or Epic course", popis = "The colour of the lights shows how rare the egg is. Every hunt is different." },
			{ ikona = "Cas", nazev = "Gone with the tide", popis = "When the hunt ends, the whole course sinks back into the sea." },
			{ ikona = "Sbirka", nazev = "Pets come alive", popis = "Your pets smile, blink, wave, roar and jump for joy everywhere." },
			{ ikona = "Obchod", nazev = "4 living windows", popis = "Shop, Battle, Passes and Nests are little stages now. Meet your rival before the fight!" },
		},
	},
	{
		verze = "0.33.0",
		nazev = "The Adventure Update",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Hnizdo", nazev = "Egg Hunt", popis = "Every 10 minutes a gate opens at the Harbor. Finish the parkour, win the egg!" },
			{ ikona = "Koruna", nazev = "2 new parkours", popis = "Jelly Lagoon and Kraken Climb hide Epic eggs." },
			{ ikona = "Sbirka", nazev = "Take a pet along", popis = "Your buddy walks with you, helps you and earns bonus XP." },
			{ ikona = "Dojo", nazev = "Training Dojo", popis = "12 new attacks to learn. Your pet brings up to 4 into battle." },
			{ ikona = "Build", nazev = "Move buildings anywhere", popis = "Hold a building, drag it, turn it and confirm. No menu needed." },
			{ ikona = "Farma", nazev = "Bigger farms", popis = "Houses up to level 5, Corn, Starfruit and 3 farm upgrades." },
			{ ikona = "Najit", nazev = "Buried treasure", popis = "Dig up 3 map pieces, find the X and open the chest." },
			{ ikona = "Cas", nazev = "World weather", popis = "Golden Hour, Rainbow Rain and Shooting Stars for everybody." },
			{ ikona = "Fajfka", nazev = "Captain's Board", popis = "3 tasks every day and a rare egg on day 7." },
			{ ikona = "Kniha", nazev = "New My Pets window", popis = "See every pet up close, sort them and feed them faster." },
			{ ikona = "Zeme", nazev = "Better digging", popis = "Work around rocks and trees until they break or fall." },
		},
	},
}

return Novinky
