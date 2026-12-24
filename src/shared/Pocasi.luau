--!strict
-- Pocasi celeho sveta (prototyp, autor 24. 12.): kazdych 20 minut tri minuty jedna udalost.
-- Rozvrh se pocita jen z casu, takze je na vsech serverech stejny. Posun 420 s: udalost skonci presne ve chvili,
-- kdy se zacina schazet dalsi Egg Hunt (Shared.Lov), takze se nikdy neprekryvaji.
-- Vypinac: Config.PROTOTYP.POCASI. Zkouska ve Studiu: workspace:SetAttribute("PocasiTed", "golden" | "rainbow" | "stars" | "").
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)

local Pocasi = {}
Pocasi.PERIODA = 1200
Pocasi.POSUN = 420
Pocasi.TRVA = 180
Pocasi.ZLATO = 1.5 -- Golden Hour: nasobek vydelku mazlicku
Pocasi.RUST = 2 -- Growth Spurt (klic "rainbow"): kolikrat rychleji rostou plodiny
Pocasi.HVEZD = 10 -- Shooting Stars: kolik hvezd za jednu udalost dostane jeden hrac
Pocasi.DOSAH_HVEZDY = 6 -- jak blizko k hvezde musi postava dojit (vodorovne)
Pocasi.SLOZKA = "FallenStars"

export type Druh = "golden" | "rainbow" | "stars"
export type Stav = { druh: Druh, index: number, zbyva: number }

-- Kazda hodina ma vsechny tri druhy v nahodnem poradi. Licha hodina se vybira tak, aby se
-- na rozhrani hodin neopakoval stejny druh.
local PORADI: { { Druh } } = {
	{ "golden", "rainbow", "stars" }, { "golden", "stars", "rainbow" }, { "rainbow", "golden", "stars" },
	{ "rainbow", "stars", "golden" }, { "stars", "golden", "rainbow" }, { "stars", "rainbow", "golden" },
}

local function los(blok: number, z: number): number
	local x = (blok % 1000003) * 48271 % 2147483647
	x = bit32.bxor(x, bit32.rshift(x, 11))
	return x * 16807 % 2147483647 % z + 1
end

local function poradi(blok: number): { Druh }
	if blok % 2 == 0 then
		return PORADI[los(blok, #PORADI)]
	end
	local pred, po = poradi(blok - 1), poradi(blok + 1)
	local smi: { { Druh } } = {}
	for _, p in PORADI do
		if p[1] ~= pred[3] and p[3] ~= po[1] then
			table.insert(smi, p)
		end
	end
	return smi[los(blok, #smi)]
end

function Pocasi.druh(index: number): Druh
	return poradi(index // 3)[index % 3 + 1]
end

-- Co je prave ted (nil = obycejne pocasi). ted = os.time() nebo workspace:GetServerTimeNow().
function Pocasi.stav(ted: number): Stav?
	if not Config.PROTOTYP.POCASI then
		return nil
	end
	if RunService:IsStudio() then
		local druh = workspace:GetAttribute("PocasiTed")
		if druh == "" then
			return nil
		elseif druh == "golden" or druh == "rainbow" or druh == "stars" then
			return { druh = druh :: Druh, index = -(ted // Pocasi.TRVA), zbyva = Pocasi.TRVA - ted % Pocasi.TRVA }
		end
	end
	local index = (ted - Pocasi.POSUN) // Pocasi.PERIODA
	local u = ted - Pocasi.POSUN - index * Pocasi.PERIODA
	if u >= Pocasi.TRVA then
		return nil
	end
	return { druh = Pocasi.druh(index), index = index, zbyva = Pocasi.TRVA - u }
end

-- Nasobek vydelku mazlicku prave ted
function Pocasi.nasobekZlata(ted: number): number
	local s = Pocasi.stav(ted)
	return if s and s.druh == "golden" then Pocasi.ZLATO else 1
end

return Pocasi
