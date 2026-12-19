--!strict
-- Vstupni bod serveru. Nacte vsechny systemy ze slozky Systems a spusti je ve dvou krocich:
--   1) init()  - pripravi data a postavi svet (u vsech systemu, jeden po druhem)
--   2) start() - pripoji udalosti (az kdyz jsou vsechny systemy pripravene)
-- V init() system nesmi pouzivat jine systemy: nemusi byt jeste pripravene.
-- Kdyz jeden system spadne, vypise se chyba a ostatni bezi dal.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)

type System = {
	init: (() -> ())?,
	start: (() -> ())?,
}
type Polozka = { jmeno: string, system: System }

-- Spusti funkci systemu. Kdyz spadne, vypise chybu cervene i s mistem v kodu.
local function spustit(jmeno: string, krok: string, funkce: () -> ()): boolean
	return xpcall(funkce, function(zprava: any)
		local text = `[Server] {jmeno}.{krok} selhal: {debug.traceback(tostring(zprava), 2)}`
		task.spawn(error, text, 0)
	end)
end

local systemy: { Polozka } = {}
for _, modul in script:WaitForChild("Systems"):GetChildren() do
	if modul:IsA("ModuleScript") then
		local system: System? = nil
		local nacteno = spustit(modul.Name, "require", function()
			-- (require :: any): modul je znamy az za behu, typova kontrola ho dopredu nezna
			system = (require :: any)(modul)
		end)
		if nacteno and system then
			table.insert(systemy, { jmeno = modul.Name, system = system })
		end
	end
end
-- Vzdy stejne poradi (podle jmena), at se chyby daji zopakovat
table.sort(systemy, function(a: Polozka, b: Polozka): boolean
	return a.jmeno < b.jmeno
end)

local pripravene: { Polozka } = {}
for _, polozka in systemy do
	local init = polozka.system.init
	local hotovo = false
	task.delay(10, function()
		if not hotovo then
			warn(`[Server] {polozka.jmeno}.init bezi uz 10 s. Na co ceka? Ostatni systemy cekaji na nej.`)
		end
	end)
	if init == nil or spustit(polozka.jmeno, "init", init) then
		table.insert(pripravene, polozka)
	end
	hotovo = true
end

for _, polozka in pripravene do
	local start = polozka.system.start
	if start then
		task.spawn(spustit, polozka.jmeno, "start", start)
	end
end

print("Hra bezi (server) - verze " .. Config.VERZE)
