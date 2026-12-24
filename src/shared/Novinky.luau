--!strict
-- Update log pro hrace (autor 24. 12.: "update log vzdy a dej ho i do hry"). Nejnovejsi verze je nahore
-- a jeji cislo je stejne jako Config.VERZE. Okno ukazuje Controllers/Novinky, sama se otevre jednou po updatu.
export type Zmena = { ikona: string, nazev: string, popis: string }
export type Vydani = { verze: string, nazev: string, den: string, zmeny: { Zmena } }

local Novinky: { Vydani } = {
	{
		verze = "0.35.0",
		nazev = "Sunset Isles",
		den = "Dec 24",
		zmeny = {
			{ ikona = "Hnizdo", nazev = "Hatching is a show", popis = "Shells fly, lights flash and every rarity has its own entrance." },
			{ ikona = "Passy", nazev = "Sunsets and stars", popis = "Evenings with glowing lanterns and northern lights above Frost." },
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
