--!strict
-- Partak (prototyp, Config.PROTOTYP.PARTAK): server hlida, ktereho mazlicka ma hrac s sebou, zverejni ho
-- v atributech hrace a rozhoduje o odmenach. Model a chuzi dela kazdy klient sam (Controllers/Partak).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Pravidla = require(ReplicatedStorage.Shared.Partak)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Data = require(script.Parent.Data)
local Tvorove = require(script.Parent.Tvorove)

local Partak = {}
local nahoda = Random.new()
local posledniTrik: { [Player]: number } = {}
local poTriku: { (hrac: Player) -> () } = {}

-- funkce(hrac), kdyz partak predvedl trik (Systems/Prani)
function Partak.poTriku(funkce: (hrac: Player) -> ())
	table.insert(poTriku, funkce)
end

-- funkce(hrac, id mazlicka), kdyz si hrac nekoho vzal s sebou (Systems/Prani)
local poVolbe: { (hrac: Player, id: number) -> () } = {}
function Partak.poVolbe(funkce: (hrac: Player, id: number) -> ())
	table.insert(poVolbe, funkce)
end

local function vybrany(data: Data.DataHrace): Data.Tvor?
	for _, tvor in data.tvorove do
		if tvor.id == data.partak then
			return tvor
		end
	end
	return nil
end

-- Co hraci dava partak, ktereho ma prave s sebou. nil = nikoho nema.
function Partak.staty(hrac: Player): Pravidla.Staty?
	local data = if Config.PROTOTYP.PARTAK then Data.data(hrac) else nil
	local tvor = data and vybrany(data)
	return if tvor then Pravidla.staty(tvor.druh, tvor.level, tvor.trenink) else nil
end

local function zverejnit(hrac: Player, data: Data.DataHrace)
	local tvor = vybrany(data)
	if tvor then
		hrac:SetAttribute("PartakXp", tvor.xp)
		hrac:SetAttribute("PartakDruh", tvor.druh)
		hrac:SetAttribute("PartakLevel", tvor.level)
		hrac:SetAttribute("PartakId", tvor.id)
		return
	end
	hrac:SetAttribute("PartakId", nil)
	hrac:SetAttribute("PartakDruh", nil)
	hrac:SetAttribute("PartakLevel", nil)
	hrac:SetAttribute("PartakXp", nil)
end

local function zvolit(hrac: Player, id: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(id) ~= "number" then
		return
	end
	local mam = id == 0
	for _, tvor in data.tvorove do
		mam = mam or tvor.id == id
	end
	if mam and data.partak ~= id then
		data.partak = id
		Data.zmeneno(hrac)
		Tvorove.obnovit(hrac) -- doma zmizi (nebo se vrati) a atributy se zverejni
		local tvor = vybrany(data)
		if tvor then
			Sit.zprava("Partak"):FireClient(hrac, hrac, "vzal", Pravidla.staty(tvor.druh, tvor.level, tvor.trenink))
			for _, funkce in poVolbe do
				funkce(hrac, tvor.id)
			end
		end
	end
end

-- Ohnivy partak obcas pomuze: uder naradim plati za dva
function Partak.silnyUder(hrac: Player): boolean
	if not Config.PROTOTYP.PARTAK then
		return false
	end
	return nahoda:NextNumber() < Pravidla.OHEN_UDER * Pravidla.sila(hrac:GetAttribute("PartakDruh"), "Ohen")
end

-- Odklizena prekazka: zemni partak obcas vyhrabe zlato. Vraci napis nad prekazku.
function Partak.vykopat(hrac: Player, zprava: string?): string?
	local sila = if Config.PROTOTYP.PARTAK then Pravidla.sila(hrac:GetAttribute("PartakDruh"), "Zeme") else 0
	if sila > 0 and nahoda:NextNumber() < Pravidla.ZEME_SANCE * sila and Data.pridatZlato(hrac, Pravidla.ZEME_ZLATO) then
		return Pravidla.nalez(Pravidla.ZEME_ZLATO)
	end
	return zprava
end

-- Docasne: Souboje.luau jeste vola Partak.xp. Nic nedava (XP je jen z jidla), smaze se s tim volanim.
Partak.XP = { vyhra = 0 }
function Partak.xp(_hrac: Player, _zaklad: number, _duvod: string) end

function Partak.start()
	if not Config.PROTOTYP.PARTAK then
		return
	end
	Tvorove.pridatStavitele(function(data, ostrov)
		zverejnit(ostrov.vlastnik, data)
	end)
	Data.poNacteni(zverejnit)
	local zprava = Sit.zprava("Partak")
	zprava.OnServerEvent:Connect(function(hrac: Player, co: unknown, cislo: unknown)
		if co == "volba" then
			zvolit(hrac, cislo)
		elseif co == "trik" and typeof(cislo) == "number" and cislo % 1 == 0 and cislo >= 1 and cislo <= Pravidla.TRIKU then
			local ted = os.clock()
			if hrac:GetAttribute("PartakId") and ted - (posledniTrik[hrac] or 0) >= Pravidla.MEZI_TRIKY - 0.2 then
				posledniTrik[hrac] = ted
				zprava:FireAllClients(hrac, "trik", cislo)
				for _, funkce in poTriku do
					funkce(hrac)
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		posledniTrik[hrac] = nil
	end)
end

return Partak
