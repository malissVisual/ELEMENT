--!strict
-- Stavba trva (zadani autora 24. 12.): stavebnik prijde, stavba roste od zeme a hotova je az za chvili. Vylepseni
-- je rekonstrukce. Ciste vypocty bez instanci, stejne pro server i klienta. O case rozhoduje server.
--
-- Rozestavena stavba ma v profilu pole `stavi` (Stavby.Habitat i Stavby.Misto). nil = hotova, tak jsou i vsechny
-- stavby ze starych profilu. `uroven` je po celou dobu rekonstrukce ta stara a zvedne se az na konci: dum pri ni dal
-- vydelava a bydli se v nem. Nova stavba ma uroven 1 hned, ale dokud `stavi` nezmizi, nejde pouzivat.
-- Cas bezi i kdyz hrac neni ve hre (konec je unixovy cas).
local Stavenist = {}

export type Stavi = {
	konec: number, -- unixovy cas, kdy bude hotovo
	cas: number, -- kolik sekund to trva celkem (ukazatel postupu a rust stavby)
	nova: boolean, -- true = nova stavba, false = rekonstrukce na uroven o jednu vyssi
}

-- Prvni stavba sveho druhu je hned: novy hrac nema v prvni minute na co cekat
local PRVNI = 6
local NOVA: { [string]: number } = { habitat = 20, zahon = 15, arena = 40, chovna = 40, dojo = 45 }
-- Rekonstrukce na uroven 2, 3, 4, 5
local VYLEPSENI: { [string]: { number } } = {
	habitat = { 30, 75, 150, 240 },
	zahon = { 25, 60, 120, 200 },
}
local NEJDELE = 600 -- vic z ulozeneho profilu nikdy nebereme

-- Kolik sekund trva nova stavba. kolikata = kolik staveb tohoto druhu uz hrac ma. Ozdoba stoji hned (0).
function Stavenist.casNove(typ: string, kolikata: number): number
	local cas = NOVA[typ] or 0
	return if cas > 0 and kolikata <= 0 then math.min(PRVNI, cas) else cas
end

-- Kolik sekund trva rekonstrukce z teto urovne na dalsi
function Stavenist.casVylepseni(typ: string, uroven: number): number
	local casy = VYLEPSENI[typ]
	return if casy then casy[math.clamp(uroven, 1, #casy)] else 0
end

-- Zapis do profilu, nil kdyz stavba stoji hned
function Stavenist.zacit(cas: number, nova: boolean, ted: number): Stavi?
	return if cas > 0 then { konec = ted + cas, cas = cas, nova = nova } else nil
end

-- Pracuje se na stavbe? (Hotovo potvrzuje server tim, ze `stavi` smaze; do te doby je zavrena.)
function Stavenist.bezi(stavba: { stavi: Stavi? }?): boolean
	return stavba ~= nil and stavba.stavi ~= nil
end

-- Da se stavba pouzivat? Rekonstruovana ano (na stare urovni), nova ne.
function Stavenist.slouzi(stavba: { stavi: Stavi? }?): boolean
	local s = if stavba then stavba.stavi else nil
	return stavba ~= nil and (s == nil or not s.nova)
end

-- ted: na serveru os.time(), na klientovi workspace:GetServerTimeNow()
function Stavenist.zbyva(stavi: Stavi, ted: number): number
	return math.clamp(stavi.konec - ted, 0, stavi.cas)
end

-- Hotova cast 0 az 1
function Stavenist.podil(stavi: Stavi, ted: number): number
	return 1 - Stavenist.zbyva(stavi, ted) / math.max(1, stavi.cas)
end

-- Ulozeny zaznam. Poskozeny nebo z budoucnosti (posunute hodiny) nesmi stavbu zavrit navzdy.
function Stavenist.nacist(u: unknown, ted: number): Stavi?
	if typeof(u) ~= "table" then
		return nil
	end
	local konec, cas = (u :: any).konec, (u :: any).cas
	if typeof(konec) ~= "number" or typeof(cas) ~= "number" or konec ~= konec or cas ~= cas or cas <= 0 then
		return nil
	end
	local delka = math.min(cas, NEJDELE)
	return { konec = math.min(konec, ted + delka), cas = delka, nova = (u :: any).nova == true }
end

return Stavenist
