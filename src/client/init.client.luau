--!strict
-- Vstupni bod klienta. Nejdriv zakryje svet uvodni zdi (client/Uvod), pak nacte vsechny moduly ze slozky
-- Controllers a spusti jejich start(). Dela to po davkach, at snimky jdou dal a rada na zdi pribyva.
-- Zed otevira Controllers/Prilet.
--
-- Hud jde schvalne posledni: jeho start() si rekne serveru o Stav (ChciStav) a odpoved musi dostat i ti, kdo se
-- na zpravu Stav teprve pripojuji. Zprava, ktera prijde driv, by dosla jen prvnimu pripojenemu.
local Davky = require(script.Davky)
local Uvod = require(script.Uvod)

local POSLEDNI = "Hud"

local moduly: { ModuleScript } = {}
local posledni: ModuleScript? = nil
for _, modul in script:WaitForChild("Controllers"):GetChildren() do
	if modul:IsA("ModuleScript") then
		if modul.Name == POSLEDNI then
			posledni = modul
		else
			table.insert(moduly, modul)
		end
	end
end
if posledni then
	table.insert(moduly, posledni)
end

local function spustit(modul: ModuleScript)
	local controller = (require :: any)(modul)
	if typeof(controller.start) == "function" then
		controller.start()
	end
end

-- Kdyby zed nesla postavit, hra musi bezet i bez ni
local zakryto, chyba = pcall(Uvod.ukazat)
if not zakryto then
	warn("[Klient]", chyba)
end

Davky.postavit(function(dech)
	for i, modul in moduly do
		task.spawn(spustit, modul)
		Uvod.postup(i / #moduly * 0.6)
		dech()
	end
end)

print("Hra bezi (klient)")
