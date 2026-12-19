--!strict
-- Texty, ktere vidi hrac. Hra je v anglictine (viz docs/Hra.md).
-- Vsechny texty jsou na jednom miste, at se daji snadno upravit.
local Texty = {
	VOLNY_OSTROV = "Free Island",
	SERVER_PLNY = "There is no free island on this server. Please try joining again.",

	-- Napis na ceduli nad ostrovem
	ostrovHrace = function(jmeno: string): string
		return `{jmeno}'s Island`
	end,
}

return Texty
