--!strict
-- Nakupy za Robuxy (zadani autora 19. 12.): balicky gemu jako developer produkty.
-- ID produktu jsou v Config.GEMY.BALICKY, dokud je id 0, balicek se neprodava.
-- Roblox muze stejnou uctenku poslat vickrat. Gemy proto pripiseme jen jednou (ID nakupu si
-- pamatuje profil) a nakup potvrdime az po ulozeni profilu.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Data = require(script.Parent.Data)
local Tvorove = require(script.Parent.Tvorove)

local Nakupy = {}

local function gemyZaProdukt(id: number, balicky: { any }): number?
	for _, balicek in balicky do
		if balicek.id ~= 0 and balicek.id == id then
			return balicek.gemy
		end
	end
	return nil
end

local function zpracovat(uctenka: { [string]: any }, balicky: { any }): Enum.ProductPurchaseDecision
	local hrac = Players:GetPlayerByUserId(uctenka.PlayerId)
	local data = hrac and Data.data(hrac)
	local gemy = gemyZaProdukt(uctenka.ProductId, balicky)
	local id = tostring(uctenka.PurchaseId)
	if not gemy then
		-- Produkt chybi v Config.GEMY.BALICKY: bez varovani by nakup cekal potichu
		warn(`[Nakupy] Neznamy produkt {uctenka.ProductId}, nakup {id} zustava nepotvrzeny`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if not hrac or not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- hrac odesel nebo data jeste nejsou nactena
	end
	if not table.find(data.nakupy, id) then
		-- ID nakupu se zapise az po pripsani gemu. Kdyby pripsani selhalo a ID uz v profilu bylo,
		-- dalsi pokus by nakup potvrdil bez gemu.
		if not Data.pridatGemy(hrac, gemy) then
			warn(`[Nakupy] Gemy za nakup {id} se nepodarilo pripsat`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		Data.zapsatNakup(data, id)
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
		local ok, vysledek = pcall(zpracovat, uctenka, Config.GEMY.BALICKY)
		if not ok then
			warn(`[Nakupy] Zpracovani nakupu selhalo: {vysledek}`)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return vysledek
	end
end

-- Zkouska ve Studiu bez skutecneho nakupu (prikaz "nakup" v Systems/Test): stejne zpracovani
-- s vymyslenou uctenkou a vlastnim seznamem balicku. Mimo Studio nic nedela.
function Nakupy.zkusebne(uctenka: { [string]: any }, balicky: { any }): string
	if not RunService:IsStudio() then
		return "jen ve Studiu"
	end
	return zpracovat(uctenka, balicky).Name
end

return Nakupy
