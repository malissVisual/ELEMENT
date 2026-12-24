--!strict
-- Pojistky pro zpravy od klienta. Lezi mimo slozku Systems, takze ho nacitac (init.server) nespousti.
-- Zpravy, ktere meni profil, hlida spolecna zasoba Tvorove.prijmout. Tady jsou brzdy pro ty, ktere ji
-- ubirat nemaji (dotaz na stav po startu, hlazeni), a kontrola cisla hrace.
local Players = game:GetService("Players")

local Brzda = {}

type Zasoba = { zbyva: number, kdy: number }
local vsechny: { { [Player]: Zasoba } } = {}

-- Vrati funkci, ktera rekne, jestli smi dalsi zprava hrace projit: `zasoba` zprav tesne po sobe, dlouhodobe
-- jedna za `sekund`. Kazda brzda pocita zvlast.
function Brzda.nova(zasoba: number, sekund: number): (hrac: Player) -> boolean
	local stavy: { [Player]: Zasoba } = {}
	table.insert(vsechny, stavy)
	return function(hrac: Player): boolean
		if hrac.Parent ~= Players then
			return false -- opozdena zprava po odchodu by zalozila zaznam, ktery uz nikdo nesmaze
		end
		local ted = os.clock()
		local s = stavy[hrac]
		if not s then
			s = { zbyva = zasoba, kdy = ted }
			stavy[hrac] = s
		end
		s.zbyva = math.min(zasoba, s.zbyva + (ted - s.kdy) / sekund)
		s.kdy = ted
		if s.zbyva < 1 then
			return false
		end
		s.zbyva -= 1
		return true
	end
end

-- Hrac podle UserId ze zpravy. Zlomek, NaN, nekonecno ani obri cislo do GetPlayerByUserId nepustime.
-- Zaporna cisla maji hraci v mistnim testu ve Studiu.
function Brzda.hrac(id: unknown): Player?
	if typeof(id) ~= "number" or id % 1 ~= 0 or math.abs(id) > 2 ^ 53 then
		return nil
	end
	return Players:GetPlayerByUserId(id)
end

Players.PlayerRemoving:Connect(function(hrac: Player)
	for _, stavy in vsechny do
		stavy[hrac] = nil
	end
end)

return Brzda
