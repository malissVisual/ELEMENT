--!strict
-- Farma (den 9): hrac za zlato zasadi plodinu, ta roste v case a po sklizni da jidlo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Ploty = require(ReplicatedStorage.Shared.Ploty)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Passy = require(script.Parent.Passy)
local Tvorove = require(script.Parent.Tvorove)

local Farma = {}

local HLINA = Color3.fromRGB(110, 76, 48)

local function cisloPole(hodnota: unknown): number?
	if typeof(hodnota) == "number" and hodnota % 1 == 0 and hodnota >= 1 and hodnota <= Plodiny.POCET_POLI then
		return hodnota
	end
	return nil
end

local function zasadit(hrac: Player, pole: unknown, idPlodiny: unknown)
	local data = Tvorove.prijmout(hrac)
	local index = cisloPole(pole)
	if not data or not index or typeof(idPlodiny) ~= "string" then
		return
	end
	local plodina = Plodiny.najit(idPlodiny)
	if not plodina or index > #data.zahony or data.farma[index].plodina ~= "" then
		return -- zahon jeste nestoji, nebo na nem neco roste
	end
	if #data.tvorove == 0 and Data.vajec(data) == 0 and data.startHotov and data.nese == "" and data.zlato - plodina.cena < Druhy.MIN_CENA then
		return
	end
	if not Data.pridatZlato(hrac, -plodina.cena) then
		return
	end
	data.farma[index] = { plodina = plodina.id, hotovo = os.time() + plodina.cas }
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function sklidit(hrac: Player, pole: unknown)
	local data = Tvorove.prijmout(hrac)
	local index = cisloPole(pole)
	if not data or not index then
		return
	end
	local zasazeno = data.farma[index]
	local plodina = Plodiny.najit(zasazeno.plodina)
	if not plodina or os.time() < zasazeno.hotovo then
		return
	end
	data.jidlo += plodina.jidlo * (if Passy.ma(hrac, "DVOJITE_JIDLO") then 2 else 1)
	data.farma[index] = { plodina = "", hotovo = 0 }
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Zahony stoji tam, kam je hrac postavil. Na osazenem zahonu je plodina (zrala je vetsi).
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local model = Instance.new("Model")
	model.Name = "Farma"
	for i, pole in data.farma do
		local kde = data.zahony[i]
		if not kde then
			continue -- zahon si hrac jeste nepostavil
		end
		local misto = Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z)
		local zahon = Instance.new("Part")
		zahon.Name = "Zahon_" .. i
		zahon.Size = Vector3.new(Stavby.ZAHON, 0.4, Stavby.ZAHON)
		zahon.CFrame = misto * CFrame.new(0, 0.2, 0)
		zahon.Color = HLINA
		zahon.Anchored = true
		Studs.povrch(zahon) -- studs styl
		zahon.Parent = model
		Ploty.ohrada(model, misto, Stavby.ZAHON, 3, Ploty.ZAHON) -- nizka ohradka s brankou

		local plodina = Plodiny.najit(pole.plodina)
		if plodina then
			local zrala = os.time() >= pole.hotovo
			local velikost = if zrala then 2.2 else 0.9
			for x = -1, 1, 2 do
				for z = -1, 1, 2 do
					local plod = Instance.new("Part")
					plod.Name = "Plod"
					plod.Shape = Enum.PartType.Ball
					plod.Size = Vector3.one * velikost
					plod.CFrame = misto * CFrame.new(x * 2, 0.4 + velikost / 2, z * 2)
					plod.Color = if zrala then plodina.barva else Color3.fromRGB(90, 160, 70)
					plod.Material = Enum.Material.SmoothPlastic
					plod.Anchored = true
					plod.CanCollide = false
					plod.Parent = model
				end
			end
		end
	end
	model.Parent = ostrov.obsah
end

function Farma.start()
	Tvorove.pridatStavitele(postavit)
	Sit.zprava("Zasadit").OnServerEvent:Connect(zasadit)
	Sit.zprava("Sklidit").OnServerEvent:Connect(sklidit)

	-- Jednou za par sekund prekreslit ostrovy, kde prave neco dozralo
	task.spawn(function()
		local videnoZrale: { [Player]: number } = {}
		while true do
			task.wait(3)
			for _, hrac in game:GetService("Players"):GetPlayers() do
				local data = Data.data(hrac)
				if data then
					local zralych = 0
					for _, pole in data.farma do
						if pole.plodina ~= "" and os.time() >= pole.hotovo then
							zralych += 1
						end
					end
					if videnoZrale[hrac] ~= zralych then
						videnoZrale[hrac] = zralych
						Tvorove.obnovit(hrac)
					end
				end
			end
			for hrac in videnoZrale do
				if hrac.Parent == nil then
					videnoZrale[hrac] = nil
				end
			end
		end
	end)
end

return Farma
