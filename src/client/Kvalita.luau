--!strict
-- Kolik ozdob si zarizeni muze dovolit: 1 (slaby telefon) az 10. Cte stupen grafiky z nabidky Robloxu;
-- kdyz je na Automatic, odhadne ho podle ovladani (dotyk = stredni). Zmeny plati nejpozdeji za 5 s.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Kvalita = {}

local PLATI = 5
local posledni, kdy = 8, -PLATI

function Kvalita.uroven(): number
	local ted = os.clock()
	if ted - kdy < PLATI then
		return posledni
	end
	kdy = ted
	local stupen = 0 -- Enum.SavedQualitySetting.Automatic
	pcall(function()
		stupen = (UserSettings() :: any):GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	if stupen < 1 then
		stupen = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 5 else 8
	end
	posledni = math.clamp(stupen, 1, 10)
	return posledni
end

-- Nasobek poctu castic a hybajicich se dilu (0,3 az 1)
function Kvalita.podil(): number
	return math.clamp(Kvalita.uroven() / 8, 0.3, 1)
end

-- Hrac si v nastaveni zarizeni preje mene pohybu
function Kvalita.klid(): boolean
	return GuiService.ReducedMotionEnabled
end

-- Pocka, az hrac opravdu hraje: uvodni zed je pryc a prilet doletel (atribut hrace "Prilet", client/Uvod).
-- Ozdoby se stavi az potom, at prilet neni trhany.
function Kvalita.poPriletu()
	local hrac = Players.LocalPlayer
	local volno = 0
	while volno < 1.5 do
		local dt = task.wait(0.25)
		volno = if hrac:GetAttribute("Prilet") == nil and workspace.CurrentCamera ~= nil then volno + dt else 0
	end
end

return Kvalita
