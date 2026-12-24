--!strict
-- Vydelek mazlicku (z Tvorove, 24. 12.): kolik zlata pribylo do pokladen habitatu. Pouziva ho hra (Systems/Tvorove)
-- i nacteni profilu (Systems/Data), ktere musi cas mimo hru rozdelit podle toho, kdy se dostavelo vylepseni.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pocasi = require(ReplicatedStorage.Shared.Pocasi)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)

local Vydelek = {}

type Profil = {
	vyberOd: number,
	tvorove: { any }, -- Data.Tvor
	habitaty: { Stavby.Habitat },
}

-- Zlato za sekundu, ktere vydelavaji mazlicci v jednotlivych habitatech (podle id habitatu).
-- Mazlicek bez domova nevydelava a habitat v prestavbe taky ne (autor 24. 12.). vcetneZavrenych = kolik by to bylo,
-- kdyby se na nicem nestavelo.
function Vydelek.prijmy(data: Profil, vcetneZavrenych: boolean?): { [number]: number }
	local podle: { [number]: number } = {}
	local zavrene: { [number]: boolean } = {}
	for _, h in data.habitaty do
		zavrene[h.id] = not vcetneZavrenych and not Stavenist.otevrena(h)
	end
	for _, tvor in data.tvorove do
		local druh = Druhy.najit(tvor.druh)
		if druh and tvor.domov > 0 and not zavrene[tvor.domov] then
			podle[tvor.domov] = (podle[tvor.domov] or 0) + Druhy.prijem(druh, tvor.level, tvor.trenink) / 60
		end
	end
	return podle
end

-- Kolik zlata se vejde do pokladny habitatu pri danem prijmu za sekundu
function Vydelek.strop(prijem: number, uroven: number): number
	return prijem * 60 * Config.HABITATY.MINUT[math.clamp(uroven, 1, #Config.HABITATY.MINUT)]
end

-- Pripocita vydelek od posledniho pocitani do casu `ted` do pokladen habitatu (nejvys po jejich strop).
function Vydelek.usadit(data: Profil, ted: number)
	local sekund = math.clamp(ted - data.vyberOd, 0, Config.TVOROVE.MAX_HODIN_OFFLINE * 3600)
	if sekund > 0 then
		if sekund <= 5 then
			sekund *= Pocasi.nasobekZlata(ted) -- Golden Hour (prototyp); pocita se kazdou vterinu, cas mimo hru bez bonusu
		end
		local podle = Vydelek.prijmy(data)
		for _, h in data.habitaty do
			local prijem = podle[h.id]
			if prijem then
				-- Co uz v pokladne je, nikdy neubude (ani kdyz se mazlicek odstehuje a strop klesne)
				h.zlato = math.max(h.zlato, math.min(Vydelek.strop(prijem, h.uroven), h.zlato + sekund * prijem))
			end
		end
	end
	data.vyberOd = ted
end

return Vydelek
