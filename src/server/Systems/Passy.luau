--!strict
-- Game passy (den 19). ID passu jsou v Config.PASSY.
-- Dokud je ID 0, pass nikdo nema.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Passy = {}

local POKUSU = 4

local vlastni: { [Player]: { [string]: boolean } } = {}
local poZiskani: { (hrac: Player, jmeno: string) -> () } = {}

-- Funkce se zavola, kdyz se zjisti, ze hrac pass ma (po prichodu nebo po koupi)
function Passy.poZiskani(funkce: (hrac: Player, jmeno: string) -> ())
	table.insert(poZiskani, funkce)
end

local function ziskal(hrac: Player, jmeno: string)
	local seznam = vlastni[hrac]
	if not seznam or seznam[jmeno] then
		return
	end
	seznam[jmeno] = true
	hrac:SetAttribute("Pass_" .. jmeno, true)
	for _, funkce in poZiskani do
		task.spawn(funkce, hrac, jmeno)
	end
end

-- Ma hrac dany pass? jmeno je klic z Config.PASSY (napr. "RYCHLE_LIHNUTI")
function Passy.ma(hrac: Player, jmeno: string): boolean
	local seznam = vlastni[hrac]
	return seznam ~= nil and seznam[jmeno] == true
end

local function nacist(hrac: Player)
	local seznam: { [string]: boolean } = {}
	vlastni[hrac] = seznam
	for jmeno, id in Config.PASSY :: { [string]: number } do
		if id ~= 0 then
			task.spawn(function()
				-- Kdyz kontrola selze (vypadek Robloxu), zkusime to znovu, at platici hrac nezustane bez passu
				for pokus = 1, POKUSU do
					local ok, ma = pcall(function()
						return MarketplaceService:UserOwnsGamePassAsync(hrac.UserId, id)
					end)
					if ok then
						if ma then
							ziskal(hrac, jmeno)
						end
						return
					end
					task.wait(2 * pokus)
					if vlastni[hrac] ~= seznam then
						return -- hrac mezitim odesel
					end
				end
			end)
		end
	end
end

function Passy.start()
	Players.PlayerAdded:Connect(nacist)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		vlastni[hrac] = nil
	end)
	for _, hrac in Players:GetPlayers() do
		nacist(hrac)
	end
	-- Pass koupeny primo ve hre plati hned
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(hrac: Player, id: number, koupeno: boolean)
		if not koupeno then
			return
		end
		for jmeno, idPassu in Config.PASSY :: { [string]: number } do
			if idPassu == id then
				-- Udalost pri zavreni okna aktualizuje i odpoved UserOwnsGamePassAsync, proto se ptame jeste Robloxu.
				-- Kdyz dotaz selze, verime udalosti (na serveru nese konecny vysledek nakupu).
				task.spawn(function()
					local ok, ma = pcall(function()
						return MarketplaceService:UserOwnsGamePassAsync(hrac.UserId, id)
					end)
					if not ok or ma then
						ziskal(hrac, jmeno)
					else
						warn(`[Passy] {hrac.Name}: nakup passu {jmeno} se nepotvrdil`)
					end
				end)
			end
		end
	end)
end

return Passy
