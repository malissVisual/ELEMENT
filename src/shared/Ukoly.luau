--!strict
-- Denni ukoly na kapitanove nastence (prototyp 24. 12., vypinac Config.PROTOTYP.UKOLY).
-- Tri ukoly na den: lehky, stredni a jeden, ktery hrace posle k ostatnim. Seznam, cisla a odmeny
-- jsou jen tady. Rozhoduje server (Systems/Ukoly), okno (Controllers/Ukoly) z toho jen cte.
local Ukoly = {}

Ukoly.DEN = 86400
Ukoly.STITEK = "CaptainsBoard"
Ukoly.RAZITEK = 7

export type Predloha = { druh: string, trida: number, cil: number }
export type Ukol = { druh: string, cil: number, ma: number, vzato: boolean }
export type Zaznam = {
	den: number, -- UTC den, ke kteremu ukoly patri
	prijem: number, -- zlato za minutu, kdyz se ukoly losovaly: podle nej jsou odmeny
	seznam: { Ukol }, -- vzdy tri: lehky, stredni, spolecny
	truhla: boolean, -- bonusova truhla uz je otevrena
	razitko: number, -- kolik razitek ma karta (1 az 7)
	darek: boolean, -- dnesni darek za razitko ceka na vyzvednuti
}
export type Odmena = { zlato: number, jidlo: number, gemy: number, vejce: boolean? }

-- trida 1 = lehky, 2 = stredni, 3 = k ostatnim hracum
Ukoly.SEZNAM = {
	{ druh = "coins", trida = 1, cil = 3 },
	{ druh = "harvest", trida = 1, cil = 2 },
	{ druh = "feed", trida = 1, cil = 2 },
	{ druh = "clear", trida = 1, cil = 2 },
	{ druh = "harvest", trida = 2, cil = 6 },
	{ druh = "feed", trida = 2, cil = 4 }, -- jedna cela uroven
	{ druh = "clear", trida = 2, cil = 5 },
	{ druh = "hatch", trida = 2, cil = 1 },
	{ druh = "nest", trida = 2, cil = 1 },
	{ druh = "win", trida = 2, cil = 1 },
	{ druh = "breed", trida = 2, cil = 1 },
	{ druh = "visit", trida = 3, cil = 1 },
	{ druh = "help", trida = 3, cil = 2 },
	{ druh = "hunt", trida = 3, cil = 1 },
} :: { Predloha }

-- Obrazek ukolu (client/Obrazky)
Ukoly.OBRAZKY = {
	coins = "Zlato", harvest = "Farma", feed = "bobule", clear = "Krumpac", hatch = "Sbirka", nest = "Hnizdo",
	win = "Souboj", breed = "Krizeni", visit = "Domu", help = "Krumpac", hunt = "Pristav",
} :: { [string]: string }

-- Vylosuje trojici. Stejny den, hrac a moznosti daji vzdy stejny vysledek; `jde` rika, co hrac dnes zvladne.
function Ukoly.vylosovat(den: number, userId: number, jde: (p: Predloha) -> boolean): { Ukol }
	local nahoda = Random.new(den * 7919 + userId % 1000003)
	local vysledek: { Ukol } = {}
	local pouzite: { [string]: boolean } = {}
	for trida = 1, 3 do
		local moznosti: { Predloha } = {}
		for _, p in Ukoly.SEZNAM do
			if p.trida == trida and not pouzite[p.druh] and jde(p) then
				table.insert(moznosti, p)
			end
		end
		local p = if #moznosti > 0 then moznosti[nahoda:NextInteger(1, #moznosti)]
			else ({ { druh = "coins", trida = 1, cil = 1 }, { druh = "feed", trida = 2, cil = 4 }, { druh = "hunt", trida = 3, cil = 1 } } :: { Predloha })[trida]
		pouzite[p.druh] = true
		table.insert(vysledek, { druh = p.druh, cil = p.cil, ma = 0, vzato = false })
	end
	return vysledek
end

local function zlato(prijem: number, minut: number, nejmene: number): number
	return math.max(nejmene, math.floor(prijem * minut / 10) * 10)
end

function Ukoly.odmena(trida: number, prijem: number): Odmena
	if trida == 1 then
		return { zlato = zlato(prijem, 4, 40), jidlo = 20, gemy = 0 }
	elseif trida == 2 then
		return { zlato = zlato(prijem, 8, 100), jidlo = 40, gemy = 0 }
	end
	return { zlato = zlato(prijem, 10, 150), jidlo = 0, gemy = 1 }
end

function Ukoly.truhla(prijem: number): Odmena
	return { zlato = zlato(prijem, 20, 300), jidlo = 100, gemy = 2 }
end

-- Darek za razitko: 7. den je vejce nahodneho druhu Uncommon nebo lepsiho.
-- gemy = ma hrac otevrenou jeskyni? Bez ni je i za 4. a 6. razitko zlato.
function Ukoly.darek(razitko: number, prijem: number, gemy: boolean): Odmena
	if razitko >= 7 then
		return { zlato = 0, jidlo = 0, gemy = 0, vejce = true }
	elseif gemy and (razitko == 4 or razitko == 6) then
		return { zlato = 0, jidlo = 0, gemy = razitko // 2 - 1 }
	elseif razitko == 2 then
		return { zlato = 0, jidlo = 60, gemy = 0 }
	end
	return { zlato = zlato(prijem, 5 * razitko, 50 * razitko), jidlo = 0, gemy = 0 }
end

-- Je neco k vyzvednuti? (tecka na tlacitku, lucerna na nastence)
function Ukoly.ceka(z: Zaznam): boolean
	local vzato = 0
	for _, u in z.seznam do
		if u.vzato then
			vzato += 1
		elseif u.ma >= u.cil then
			return true
		end
	end
	return z.darek or (vzato == #z.seznam and not z.truhla)
end

function Ukoly.truhlaJde(z: Zaznam): boolean
	for _, u in z.seznam do
		if not u.vzato then
			return false
		end
	end
	return not z.truhla
end

-- Zaznam z profilu: poskozeny se zahodi a hrac dostane nove ukoly
function Ukoly.platny(z: any): boolean
	if typeof(z) ~= "table" or typeof(z.den) ~= "number" or typeof(z.razitko) ~= "number" or typeof(z.prijem) ~= "number"
		or typeof(z.seznam) ~= "table" or #z.seznam ~= 3 then
		return false
	end
	for _, u in z.seznam do
		if typeof(u) ~= "table" or typeof(u.druh) ~= "string" or typeof(u.cil) ~= "number" or typeof(u.ma) ~= "number" then
			return false
		end
	end
	return true
end

return Ukoly
