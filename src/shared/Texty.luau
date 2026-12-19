--!strict
-- Texty, ktere vidi hrac. Hra je v anglictine (viz docs/Hra.md).
-- Vsechny texty jsou na jednom miste, at se daji snadno upravit.
local Texty = {
	VOLNY_OSTROV = "Free Island",
	SERVER_PLNY = "There is no free island on this server. Please try joining again.",
	DATA_SELHALA = "Your data could not be loaded. Please rejoin in a moment.",

	-- Menu
	OBCHOD = "Shop",
	SBIRKA = "Collection",
	SOUBOJ = "Battle",
	BRZY = "Coming soon!",
	ZAVRIT = "X",

	-- Obchod a lihen
	KOUPIT = "Buy",
	VYLIHNOUT = "Hatch!",
	VYBRAT = "Collect",
	LIHEN_PRAZDNA = "Hatchery is empty. Buy an egg!",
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

	-- Napis na ceduli nad ostrovem
	ostrovHrace = function(jmeno: string): string
		return `{jmeno}'s Island`
	end,
}

return Texty
