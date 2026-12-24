--!strict
-- Presun postavy serverem (plavba, navsteva, navrat na molo). Kdo sedi, potrebuje dve veci navic:
--   1. svar sedadla musi zmizet pred presunem (Humanoid.Sit = false ho uvolni az v dalsim kroku fyziky)
--   2. po uvolneni prebira postavu klient a jeste posle starou polohu u sedadla, ktera presun prebije.
--      Server proto chvili hlida, jestli ho to nevratilo, a presune ho znovu.
local Presun = {}

local HLIDAT, KROK = 2, 0.1 -- sekund
local U_SEDADLA = 12 -- studu: tak blizko puvodniho mista znamena, ze ho to vratilo

local posledni: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- poradi presunu, novy zrusi hlidani

-- Vraci, jestli postava sedela
function Presun.vstat(postava: Model): boolean
	local clovek = postava:FindFirstChildOfClass("Humanoid")
	if not clovek then
		return false
	end
	local sedadlo = clovek.SeatPart
	if sedadlo then
		for _, d in sedadlo:GetChildren() do
			if d:IsA("Weld") and d.Part1 and d.Part1:IsDescendantOf(postava) then -- SeatWeld
				d:Destroy()
			end
		end
	end
	clovek.Sit = false
	return sedadlo ~= nil
end

function Presun.na(postava: Model, kam: CFrame)
	local odkud = postava:GetPivot().Position
	local sedela = Presun.vstat(postava)
	local poradi = (posledni[postava] or 0) + 1
	posledni[postava] = poradi
	postava:PivotTo(kam)
	if not sedela or (kam.Position - odkud).Magnitude < 2 * U_SEDADLA then
		return
	end
	task.spawn(function()
		for _ = 1, HLIDAT / KROK do
			task.wait(KROK)
			if not postava.Parent or posledni[postava] ~= poradi then
				return
			end
			if (postava:GetPivot().Position - odkud).Magnitude < U_SEDADLA then
				postava:PivotTo(kam)
			end
		end
	end)
end

return Presun
