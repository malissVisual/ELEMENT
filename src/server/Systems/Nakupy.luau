--!strict
-- Nakupy za Robuxy (zadani autora 19. 12.): balicky gemu jako developer produkty.
-- ID produktu jsou v Config.GEMY.BALICKY, dokud je id 0, balicek se neprodava.
-- Roblox muze stejnou uctenku poslat vickrat. Gemy proto pripiseme jen jednou (ID nakupu si
-- pamatuje profil) a nakup potvrdime az po ulozeni profilu.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Tvorove = require(script.Parent.Tvorove)

local Nakupy = {}

local function gemyZaProdukt(id: number): number?
	for _, balicek in Config.GEMY.BALICKY do
		if balicek.id ~= 0 and balicek.id == id then
			return balicek.gemy
		end
	end
	return nil
end

local function zpracovat(uctenka: { [string]: any }): Enum.ProductPurchaseDecision
	local hrac = Players:GetPlayerByUserId(uctenka.PlayerId)
	local data = hrac and Data.data(hrac)
	local gemy = gemyZaProdukt(uctenka.ProductId)
	local id = tostring(uctenka.PurchaseId)
	if not hrac or not data or not gemy then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- hrac odesel nebo data jeste nejsou nactena
	end
	if not table.find(data.nakupy, id) then
		Data.zapsatNakup(data, id)
		Data.pridatGemy(hrac, gemy)
		Tvorove.obnovit(hrac)
	end
	-- Potvrdime az ulozeny nakup. Kdyz ulozeni selze, Roblox uctenku posle znovu a gemy se podruhe nepripisou.
	if Data.ulozitHned(hrac) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function Nakupy.start()
	MarketplaceService.ProcessReceipt = function(uctenka: any): Enum.ProductPurchaseDecision
		local ok, vysledek = pcall(zpracovat, uctenka)
		if not ok then
			warn(`[Nakupy] Zpracovani nakupu selhalo: {vysledek}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return vysledek
	end
end

return Nakupy
