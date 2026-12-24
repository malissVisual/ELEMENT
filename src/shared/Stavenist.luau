--!strict
-- Stavba trva (zadani autora 24. 12.): stavebnik prijde, stavba roste od zeme a hotova je az za chvili. Vylepseni
-- je rekonstrukce a stavba je po tu dobu zavrena: na farme se neseje, mazlicci v habitatu nevydelavaji. Ciste vypocty bez instanci, stejne pro server i klienta. O case rozhoduje server.
--
-- Rozestavena stavba ma v profilu pole `stavi` (Stavby.Habitat i Stavby.Misto). nil = hotova, tak jsou i vsechny
-- stavby ze starych profilu. `uroven` je po celou dobu rekonstrukce ta stara a zvedne se az na konci. V habitatu se
-- pri ni dal bydli (vejce se nesmi zaseknout), jen nevydelava. Nova stavba ma uroven 1 hned, ale dokud `stavi` nezmizi, nejde pouzivat.
-- Cas bezi i kdyz hrac neni ve hre (konec je unixovy cas).
local Stavenist = {}

export type Stavi = {
	konec: number, -- unixovy cas, kdy bude hotovo
	cas: number, -- kolik sekund to trva celkem (ukazatel postupu a rust stavby)
	nova: boolean, -- true = nova stavba, false = rekonstrukce na uroven o jednu vyssi
	co: string?, -- jen farma: pristavuje se tahle vybava (Plodiny.VYBAVA), uroven domku se nemeni
}

-- Prvni stavba sveho druhu je hned: novy hrac nema v prvni minute na co cekat
local PRVNI = 6
local NOVA: { [string]: number } = { habitat = 20, zahon = 15, arena = 40, chovna = 40, dojo = 45 }
-- Rekonstrukce na uroven 2, 3, 4, 5
local VYLEPSENI: { [string]: { number } } = {
	habitat = { 30, 75, 150, 240 },
	zahon = { 25, 60, 120, 200 },
}
local VYBAVA = { 10, 20, 30 } -- pristavba vybavy farmy na stupen 1, 2 a 3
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

-- Kolik sekund trva pristavba vybavy farmy ze stupne `stupen` na dalsi
function Stavenist.casVybavy(stupen: number): number
	return VYBAVA[math.clamp(stupen + 1, 1, #VYBAVA)]
end

-- Zapis do profilu, nil kdyz stavba stoji hned
function Stavenist.zacit(cas: number, nova: boolean, ted: number, co: string?): Stavi?
	return if cas > 0 then { konec = ted + cas, cas = cas, nova = nova, co = co } else nil
end

-- Pracuje se na stavbe? (Hotovo potvrzuje server tim, ze `stavi` smaze; do te doby je zavrena.)
function Stavenist.bezi(stavba: { stavi: Stavi? }?): boolean
	return stavba ~= nil and stavba.stavi ~= nil
end

-- Je stavba hotova a otevrena? Farma se pouziva jen takova (ani zarostla plevelem ne), habitat jen takovy vydelava.
function Stavenist.otevrena(stavba: { stavi: Stavi?, plevel: number? }?): boolean
	return stavba ~= nil and stavba.stavi == nil and stavba.plevel == nil
end

-- Ma hrac aspon jednu farmu, ktera neni zarostla? (Prvni na ostrove ceka pod plevelem.)
function Stavenist.maFarmu(zahony: { any }): boolean
	for _, m in zahony do
		if m.plevel == nil then
			return true
		end
	end
	return false
end

-- Stoji uz stavba? Rekonstruovana ano (bydli se v ni na stare urovni), nova ne.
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
	local co = (u :: any).co
	return { konec = math.min(konec, ted + delka), cas = delka, nova = (u :: any).nova == true, co = if typeof(co) == "string" then co else nil }
end

return Stavenist
