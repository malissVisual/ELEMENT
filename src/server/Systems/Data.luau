--!strict
-- Data hrace (den 3): zlato a jeho ukladani do DataStore.
-- Zlato je videt u hrace jako atribut "Zlato" (nastavuje ho jen server).
--
-- Ostatni systemy pouzivaji:
--   Data.data(hrac)              - ulozena data hrace, nebo nil, kdyz jeste nejsou nactena
--   Data.pridatZlato(hrac, n)    - prida (nebo ubere) zlato, vraci false, kdyz na to hrac nema
--   Data.poNacteni(funkce)       - zavola se, kdyz jsou data hrace nactena
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Texty = require(ReplicatedStorage.Shared.Texty)

export type DataHrace = {
	verze: number,
	zlato: number,
}

type Profil = {
	data: DataHrace,
	zmeneno: boolean, -- je co ukladat
}

local JMENO_ULOZISTE = "Hraci_v1"
local POKUSU = 4

local Data = {}

local uloziste: DataStore? = nil
local profily: { [Player]: Profil } = {}
local poNacteni: { (hrac: Player, data: DataHrace) -> () } = {}

local function noveData(): DataHrace
	return { verze = 1, zlato = Config.ZLATO.NA_ZACATKU }
end

local function klic(hrac: Player): string
	return "hrac_" .. hrac.UserId
end

-- Zkusi funkci nekolikrat, mezi pokusy ceka cim dal dele
local function opakovat<T>(funkce: () -> T): (boolean, T | string)
	local chyba: any = "?"
	for pokus = 1, POKUSU do
		local ok, vysledek = pcall(funkce)
		if ok then
			return true, vysledek
		end
		chyba = vysledek
		if pokus < POKUSU then
			task.wait(2 ^ pokus)
		end
	end
	return false, tostring(chyba)
end

-- Doplni chybejici polozky (kdyz v dalsich dnech pribudou nove)
local function opravit(ulozene: any): DataHrace
	local data = noveData()
	if typeof(ulozene) == "table" then
		if typeof(ulozene.zlato) == "number" then
			data.zlato = math.max(0, math.floor(ulozene.zlato))
		end
	end
	return data
end

local function ukazat(hrac: Player, data: DataHrace)
	hrac:SetAttribute("Zlato", data.zlato)
end

function Data.data(hrac: Player): DataHrace?
	local profil = profily[hrac]
	return if profil then profil.data else nil
end

function Data.poNacteni(funkce: (hrac: Player, data: DataHrace) -> ())
	table.insert(poNacteni, funkce)
	for hrac, profil in profily do
		task.spawn(funkce, hrac, profil.data)
	end
end

-- Prida zlato (zaporne cislo ubere). Vraci false, kdyz data nejsou nactena nebo hrac nema dost.
function Data.pridatZlato(hrac: Player, kolik: number): boolean
	local profil = profily[hrac]
	if not profil or kolik ~= kolik then
		return false
	end
	local nove = profil.data.zlato + math.floor(kolik)
	if nove < 0 then
		return false
	end
	profil.data.zlato = nove
	profil.zmeneno = true
	ukazat(hrac, profil.data)
	return true
end

local function ulozit(hrac: Player)
	local profil = profily[hrac]
	local sklad = uloziste
	if not profil or not profil.zmeneno or not sklad then
		return
	end
	profil.zmeneno = false
	local kopie = table.clone(profil.data)
	local ok, chyba = opakovat(function()
		sklad:SetAsync(klic(hrac), kopie, { hrac.UserId })
		return true
	end)
	if not ok then
		profil.zmeneno = true
		warn(`[Data] Ulozeni {hrac.Name} selhalo: {chyba}`)
	end
end

local function nacist(hrac: Player)
	if profily[hrac] then
		return
	end
	local data: DataHrace
	local sklad = uloziste
	if sklad then
		local ok, vysledek = opakovat(function(): any
			return sklad:GetAsync(klic(hrac))
		end)
		if not ok then
			-- Radsi hrace nepustit, nez mu prepsat ulozena data prazdnymi
			warn(`[Data] Nacteni {hrac.Name} selhalo: {vysledek}`)
			hrac:Kick(Texty.DATA_SELHALA)
			return
		end
		data = opravit(vysledek)
	else
		data = noveData()
	end
	if hrac.Parent ~= Players then
		return -- odesel behem nacitani
	end
	profily[hrac] = { data = data, zmeneno = false }
	ukazat(hrac, data)
	for _, funkce in poNacteni do
		task.spawn(funkce, hrac, data)
	end
end

local function odejit(hrac: Player)
	ulozit(hrac)
	profily[hrac] = nil
end

function Data.init()
	-- V neulozene hre (soubor ve Studiu) DataStore nefunguje. Pak se hraje bez ukladani.
	local ok, vysledek = pcall(function()
		local sklad = DataStoreService:GetDataStore(JMENO_ULOZISTE)
		sklad:GetAsync("test")
		return sklad
	end)
	if ok then
		uloziste = vysledek
	else
		warn(`[Data] Ukladani je vypnute (hra neni publikovana nebo nema povoleny pristup k API): {vysledek}`)
	end
end

function Data.start()
	Players.PlayerAdded:Connect(nacist)
	Players.PlayerRemoving:Connect(odejit)
	for _, hrac in Players:GetPlayers() do
		task.spawn(nacist, hrac)
	end

	-- Prubezne ukladani
	task.spawn(function()
		while true do
			task.wait(Config.ZLATO.UKLADAT_KAZDYCH)
			for hrac in profily do
				task.spawn(ulozit, hrac)
			end
		end
	end)

	-- Pri vypnuti serveru ulozit vsechny
	game:BindToClose(function()
		local zbyva = 0
		for hrac in profily do
			zbyva += 1
			task.spawn(function()
				ulozit(hrac)
				zbyva -= 1
			end)
		end
		local konec = os.clock() + 25
		while zbyva > 0 and os.clock() < konec do
			task.wait()
		end
	end)
end

return Data
