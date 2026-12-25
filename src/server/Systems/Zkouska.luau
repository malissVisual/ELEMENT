--!strict
-- Zkusebni nabidka prototypu (jen ve Studiu): spusti kteroukoli novinku hned, bez cekani na rozvrh.
-- Mimo Studio se nic nevytvori. Po rozhodnuti autora, co zustane, se smaze i s Controllers/Zkouska.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Boj = require(game:GetService("ReplicatedStorage").Shared.Boj)
local Pozemky = require(game:GetService("ReplicatedStorage").Shared.Pozemky)
local Sit = require(game:GetService("ReplicatedStorage").Shared.Sit)
local Zony = require(game:GetService("ReplicatedStorage").Shared.Zony)
local Presun = require(script.Parent.Parent.Presun)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Pisen = require(script.Parent.Pisen)
local Tvorove = require(script.Parent.Tvorove)

local Zkouska = {}

local TRATE = { "blackwake", "lagoon", "kraken" }
local prijezdu = 0
-- Kdo uz je na zkusebni kopii profilu (jen cloudova hra otevrena ve Studiu)
local naKopii: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Hotovy ostrov se vsemi druhy (stejny jako v tools/studio_test.py --pets)
local function ukazkovyOstrov(): any
	return {
		verze = 3, startHotov = true, zony = { 0, 0, 0 }, hrad = 2, zahony = {}, jidlo = 5000, zlato = 20000, gemy = 50,
		lihen = { druh = "zemni", konec = os.time(), cas = 45 },
		habitaty = {
			{ id = 1, element = "Ohen", uroven = 2, o = 1, x = -16, z = -19 },
			{ id = 2, element = "Voda", uroven = 2, o = 1, x = 16, z = -19 },
			{ id = 3, element = "Zeme", uroven = 3, o = 1, x = 18, z = 20 },
			{ id = 4, element = "Vzduch", uroven = 1, o = 1, x = -15, z = 17 },
		},
		tvorove = {
			{ id = 1, druh = "ohnivy", level = 1, domov = 1 },
			{ id = 2, druh = "ohnivy", level = 10, domov = 1 },
			{ id = 3, druh = "para", level = 5, domov = 1 },
			{ id = 4, druh = "vodni", level = 1, domov = 2 },
			{ id = 5, druh = "priroda", level = 6, domov = 2 },
			{ id = 6, druh = "led", level = 10, domov = 2 },
			{ id = 7, druh = "zemni", level = 4, domov = 3 },
			{ id = 8, druh = "lava", level = 7, domov = 3 },
			{ id = 9, druh = "pisek", level = 10, domov = 3 },
			{ id = 10, druh = "vzdusny", level = 2, domov = 4 },
			{ id = 11, druh = "blesk", level = 8, domov = 4 },
		},
	}
end

-- Novinky jsou volitelne: system, ktery ve hre neni nebo je vypnuty, se preskoci
local function zavolat(system: string, hrac: Player)
	local modul = script.Parent:FindFirstChild(system)
	local funkce = if modul then (require :: any)(modul).zkusebne else nil
	if funkce then
		funkce(hrac)
	else
		warn(`[Zkouska] {system} zkusebni funkci nema`)
	end
end

-- Odemkne Blossom i Frost (uklizene, s mosty) na zkusebnim profilu a postavi hrace k brane jednoho z nich
local function naOstrov(hrac: Player, data: Data.DataHrace, index: number)
	local kopie = HttpService:JSONDecode(HttpService:JSONEncode(data))
	for zona, stav in kopie.zony do
		if stav == Zony.BEZ_OSTROVA then
			kopie.zony[zona] = 0
		end
	end
	for usek in kopie.mosty do
		kopie.mosty[usek] = 0
	end
	local nova = Data.zkusebniProfil(hrac, kopie)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if not nova or not ostrov then
		return
	end
	Tvorove.obnovit(hrac)
	Pisen.ukazatHrace(hrac, nova)
	local postava = hrac.Character
	if postava then
		Presun.na(postava, Pozemky.stred(ostrov.povrch, index) * CFrame.new(0, 4, -50) * CFrame.Angles(0, math.pi, 0))
	end
end

function Zkouska.start()
	if not RunService:IsStudio() then
		return
	end
	Sit.zprava("Zkouska").OnServerEvent:Connect(function(hrac: Player, co: unknown, hodnota: unknown)
		local data = Data.data(hrac)
		if not data or typeof(co) ~= "string" then
			return
		end
		-- Cloudova hra otevrena ve Studiu uklada do skutecneho profilu. Nez cokoli rozdame, prejde hrac na jeho
		-- kopii, ktera se do konce navstevy neulozi (jako Systems/Test). Mistni soubor (PlaceId 0) neuklada nic.
		if game.PlaceId ~= 0 and not naKopii[hrac] then
			local kopie = Data.zkusebniProfil(hrac, HttpService:JSONDecode(HttpService:JSONEncode(data)))
			if not kopie then
				return
			end
			naKopii[hrac] = true
			data = kopie
			Tvorove.obnovit(hrac)
			Pisen.ukazatHrace(hrac, kopie)
		end
		if co == "bohatstvi" then
			Data.pridatZlato(hrac, 10000) -- prepise i pocitadlo nahore (primy zapis do profilu ho nechal stat)
			data.jidlo += 5000
			Data.pridatGemy(hrac, 50)
			Tvorove.obnovit(hrac)
		elseif co == "ostrov" then
			local nova = Data.zkusebniProfil(hrac, ukazkovyOstrov())
			if nova then
				Tvorove.obnovit(hrac)
				Pisen.ukazatHrace(hrac, nova)
			end
		elseif co == "pirat" then
			-- Cely lov od pripluti lodi. Kazde stisknuti priveze dalsi trat.
			prijezdu += 1
			workspace:SetAttribute("LovFaze", nil)
			workspace:SetAttribute("LovTrat", TRATE[(prijezdu - 1) % #TRATE + 1])
			workspace:SetAttribute("LovPrijezd", workspace:GetServerTimeNow())
		elseif co == "lov" and typeof(hodnota) == "string" then
			workspace:SetAttribute("LovPrijezd", nil)
			if hodnota == "" then
				workspace:SetAttribute("LovFaze", nil)
				workspace:SetAttribute("LovTrat", nil)
			else
				workspace:SetAttribute("LovTrat", hodnota)
				workspace:SetAttribute("LovFaze", "open")
			end
		elseif co == "pocasi" and typeof(hodnota) == "string" then
			workspace:SetAttribute("PocasiTed", hodnota)
		elseif co == "poklad" then
			zavolat("Poklady", hrac)
		elseif co == "ukoly" then
			zavolat("Ukoly", hrac)
		elseif co == "prani" then
			zavolat("Prani", hrac)
		elseif co == "pozdravy" then
			zavolat("Pozdravy", hrac)
		elseif co == "ozdoby" then
			zavolat("Dekorace", hrac)
		elseif co == "navsteva" then
			zavolat("Navstevy", hrac)
		elseif co == "dojo" then
			zavolat("Dojo", hrac)
		elseif co == "stavby" then
			zavolat("Budovy", hrac)
		elseif co == "dul" then
			zavolat("Dul", hrac)
		elseif co == "krystaly" then
			zavolat("Zily", hrac)
		elseif co == "prisery" then
			zavolat("Prisery", hrac)
		elseif co == "ryba" then
			zavolat("Rybareni", hrac)
		elseif co == "more" then
			workspace:SetAttribute("MoreTed", workspace:GetServerTimeNow())
		elseif co == "nalada" then
			-- Dokola: svitani, den, zapad, vecer a zpatky k casu serveru (cte client/Controllers/DenNoc)
			local dalsi: { [string]: string } = { [""] = "svitani", svitani = "den", den = "zapad", zapad = "vecer", vecer = "" }
			workspace:SetAttribute("DobaTed", dalsi[tostring(workspace:GetAttribute("DobaTed") or "")] or "")
		elseif co == "ostrovy" and (hodnota == "2" or hodnota == "3") then
			naOstrov(hrac, data, if hodnota == "2" then 2 else 3)
		elseif co == "dungeony" then
			-- Farmland pred bossem, tri klice, nebo porazeny kral se dvema korunami
			data.dungeony = if hodnota == "boss" then { 9, 4, 0 } else { 10, 10, 10 }
			data.kralPadl = hodnota == "kral"
			data.kral = if hodnota == "kral" then 2 else 0
			data.patro = Boj.vyhranych(data)
			Data.zmeneno(hrac)
			Tvorove.obnovit(hrac)
		elseif co == "novinky" then
			data.novinky = nil
			Sit.zprava("Novinky"):FireClient(hrac, true)
		end
	end)
end

return Zkouska
