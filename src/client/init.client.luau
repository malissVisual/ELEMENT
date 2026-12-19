--!strict
-- Vstupni bod klienta. Nacte vsechny moduly ze slozky Controllers a spusti jejich start().
for _, modul in script:WaitForChild("Controllers"):GetChildren() do
	if modul:IsA("ModuleScript") then
		task.spawn(function()
			local controller = (require :: any)(modul)
			if typeof(controller.start) == "function" then
				controller.start()
			end
		end)
	end
end

print("Hra bezi (klient)")
