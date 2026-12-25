--!strict
-- Klavesove zkratky vybranych tlacitek (autor 24. 12.). Na tlacitkach napsane nejsou (autor 25. 12.). Zkratky hlavni obrazovky zapina Controllers/Hud, ve stavbe je hlida Stavba.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Klavesy = {}

local vstupy: InputContext? = nil

-- Stisk klavesy (Input Action System). Pri psani do chatu nedela nic.
function Klavesy.akce(jmeno: string, klavesa: Enum.KeyCode, funkce: () -> ())
	local kam = vstupy
	if not kam then
		local novy = Instance.new("InputContext")
		novy.Name = "HudShortcuts"
		novy.Parent = ReplicatedStorage
		vstupy = novy
		kam = novy
	end
	local a = Instance.new("InputAction")
	a.Name = jmeno
	a.Type = Enum.InputActionType.Bool
	local vazba = Instance.new("InputBinding")
	vazba.KeyCode = klavesa
	vazba.Parent = a
	a.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() then
			funkce()
		end
	end)
	a.Parent = kam
end

return Klavesy
