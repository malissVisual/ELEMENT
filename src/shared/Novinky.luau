--!strict
-- Update log pro hrace (autor 24. 12.: "update log vzdy a dej ho i do hry"). Nejnovejsi verze je nahore
-- a jeji cislo je stejne jako Config.VERZE. Okno ukazuje Controllers/Novinky, sama se otevre jednou po updatu.
export type Zmena = { ikona: string, nazev: string, popis: string }
export type Vydani = { verze: string, nazev: string, den: string, zmeny: { Zmena } }

local Novinky: { Vydani } = {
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
