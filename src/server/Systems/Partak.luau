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

local Partak = { XP = Pravidla.XP }
local nahoda = Random.new()
local posledniTrik: { [Player]: number } = {}
local posledniXp: { [Player]: { [string]: number } } = {}
type Chuze = { kde: Vector3?, draha: number, od: number }
local chuze: { [Player]: Chuze } = {}
local ceka: { [Player]: boolean } = {}
local poTriku: { (hrac: Player) -> () } = {}

-- funkce(hrac), kdyz partak predvedl trik (Systems/Prani)
function Partak.poTriku(funkce: (hrac: Player) -> ())
	table.insert(poTriku, funkce)
end

local function zverejnit(hrac: Player, data: Data.DataHrace)
	for _, tvor in data.tvorove do
		if tvor.id == data.partak then
			hrac:SetAttribute("PartakXp", tvor.xp)
			hrac:SetAttribute("PartakDruh", tvor.druh)
			hrac:SetAttribute("PartakLevel", tvor.level)
			hrac:SetAttribute("PartakId", tvor.id)
			return
		end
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
	end
end

-- O kolik sekund kratsi smi byt jeden z `kroku` kroku uklidu (ohen)
function Partak.uspora(hrac: Player, kroku: number): number
	if not Config.PROTOTYP.PARTAK then
		return 0
	end
	return Pravidla.OHEN_SEKUND * Pravidla.sila(hrac:GetAttribute("PartakDruh"), "Ohen") / kroku
end

-- Odklizena prekazka: zemni partak obcas vyhrabe zlato. Vraci napis nad prekazku.
function Partak.vykopat(hrac: Player, zprava: string?): string?
	local sila = if Config.PROTOTYP.PARTAK then Pravidla.sila(hrac:GetAttribute("PartakDruh"), "Zeme") else 0
	if sila > 0 and nahoda:NextNumber() < Pravidla.ZEME_SANCE * sila and Data.pridatZlato(hrac, Pravidla.ZEME_ZLATO) then
		return Pravidla.nalez(Pravidla.ZEME_ZLATO)
	end
	return zprava
end

-- XP partakovi za to, co hrac prave udelal. duvod = klic v Shared.Partak.XP_ODSTUP nebo jen popis.
function Partak.xp(hrac: Player, kolik: number, duvod: string)
	local data = if Config.PROTOTYP.PARTAK then Data.data(hrac) else nil
	if not data or data.partak == 0 then
		return
	end
	for _, tvor in data.tvorove do
		if tvor.id == data.partak and tvor.level < Config.TVOROVE.MAX_LEVEL then
			local odstup = Pravidla.XP_ODSTUP[duvod]
			if odstup then
				local casy = posledniXp[hrac] or {}
				posledniXp[hrac] = casy
				if os.clock() - (casy[duvod] or -odstup) < odstup then
					return
				end
				casy[duvod] = os.clock()
			end
			local zisk = math.floor(kolik * (1 + Pravidla.XP_ZA_UROVEN * (tvor.level - 1)))
			Tvorove.pridatXp(data, tvor, zisk)
			Data.zmeneno(hrac)
			Sit.zprava("Partak"):FireClient(hrac, hrac, "xp", zisk)
			-- Stav a atributy az po dokonceni akce, ktera XP dala (sklizen vsech farem = jednou)
			if not ceka[hrac] then
				ceka[hrac] = true
				task.defer(function()
					ceka[hrac] = nil
					if hrac.Parent then
						Tvorove.obnovit(hrac)
					end
				end)
			end
			return
		end
	end
end

-- Par XP za cestu: pocita se skutecne usla draha postavy, skoky pres mapu (teleport) ne
local KROK_CHUZE = 3
local function pocitatChuzi()
	while true do
		task.wait(KROK_CHUZE)
		for _, hrac in Players:GetPlayers() do
			local postava = hrac.Character
			local c = chuze[hrac]
			if not c then
				c = { kde = nil, draha = 0, od = 0 }
				chuze[hrac] = c
			end
			local kde = if postava and hrac:GetAttribute("PartakId") then postava:GetPivot().Position * Vector3.new(1, 0, 1) else nil
			local minule = c.kde
			c.kde = kde
			if kde and minule then
				local draha = (kde - minule).Magnitude
				if draha < 28 * KROK_CHUZE then
					c.draha = math.min(c.draha + draha, Pravidla.CHUZE_STUDU)
				end
				if c.draha >= Pravidla.CHUZE_STUDU and os.clock() - c.od >= Pravidla.CHUZE_SEKUND then
					c.draha = 0
					c.od = os.clock()
					Partak.xp(hrac, Pravidla.XP.chuze, "chuze")
				end
			end
		end
	end
end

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
		posledniXp[hrac] = nil
		chuze[hrac] = nil
	end)
	task.spawn(pocitatChuzi)
end

return Partak
