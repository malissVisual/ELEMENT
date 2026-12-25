--!strict
-- Denni ukoly a karta s razitky (prototyp 24. 12.). Vypina se v Config.PROTOTYP.UKOLY: pak se nic nespusti
-- a Ukoly.pripsat() nic nedela. O postupu i odmenach rozhoduje jen server; stav je v profilu (data.ukoly).
-- Ostatni systemy volaji Ukoly.pripsat(hrac, "druh", kolik) tam, kde se jim neco povedlo.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Dul = require(ReplicatedStorage.Shared.Dul)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Nastenka = require(ReplicatedStorage.Shared.Nastenka)
local Pravidla = require(ReplicatedStorage.Shared.Ukoly)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Brzda = require(script.Parent.Parent.Brzda)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)

local Ukoly = {}

local ZAPNUTO = Config.PROTOTYP.UKOLY
local NAVSTEVA = 5 -- sekund na cizim ostrove, nez se navsteva pocita
local nahoda = Random.new()
local smiStav = Brzda.nova(4, 1) -- dotaz na stav nebere ze zasoby zprav (Tvorove.prijmout), ma vlastni brzdu
-- Tvorove tento modul samy volaji (Ukoly.pripsat), proto se nacitaji az ve start()
local Tvorove: any = nil

local function prijem(data: Data.DataHrace): number
	local celkem = 0
	for _, tvor in data.tvorove do
		local druh = Druhy.najit(tvor.druh)
		if druh and tvor.domov > 0 then
			celkem += Druhy.prijem(druh, tvor.level, tvor.trenink)
		end
	end
	return celkem
end

-- Kolik mazlicku ma aspon tento level
local function odLevelu(data: Data.DataHrace, level: number): number
	local pocet = 0
	for _, tvor in data.tvorove do
		if tvor.level >= level then
			pocet += 1
		end
	end
	return pocet
end

-- Zvladne hrac dnes tento ukol s tim, co ma?
local function jde(data: Data.DataHrace, p: Pravidla.Predloha): boolean
	local druh = p.druh
	if druh == "coins" then
		return prijem(data) > 0
	elseif druh == "harvest" then
		return Stavenist.maFarmu(data.zahony)
	elseif druh == "feed" then
		for _, tvor in data.tvorove do
			if tvor.level < Config.TVOROVE.MAX_LEVEL then
				return Stavenist.maFarmu(data.zahony)
			end
		end
		return false
	elseif druh == "clear" then
		local lezi = 0
		for _, stav in data.zony do
			if stav > 0 then
				lezi += Zony.zbyva(stav)
			end
		end
		return lezi >= p.cil
	elseif druh == "hatch" then
		if Data.vajec(data) > 0 then
			return true
		end
		for _, h in data.habitaty do
			if Data.obyvatel(data, h.id) < Stavby.kapacita(h.uroven) then
				return true
			end
		end
		return false
	elseif druh == "nest" then
		return Config.PROTOTYP.SKALKY and data.startHotov and data.nese == ""
	elseif druh == "win" then
		-- Vyhra jen s mazlickem, ktery na dalsiho soupere dorostl (jinak by ukol zavrel cestu k truhle dne)
		local dungeon = Boj.doporuceny(data, data.zony)
		return data.arena ~= nil and dungeon ~= nil and odLevelu(data, Boj.etapa(Boj.dalsi(dungeon, data)).level) >= 1
	elseif druh == "breed" then
		return data.chovna ~= nil and odLevelu(data, Druhy.LEVEL_KRIZENI) >= 2
	elseif druh == "hunt" then
		return Config.PROTOTYP.LOV
	end
	return #Players:GetPlayers() > 1 -- visit a help: na serveru musi nekdo byt
end

-- Dnesni zaznam hrace. S novym dnem vylosuje ukoly a prida razitko. nil = hrac jeste nema mazlicka.
-- Druhy vysledek rika, ze se prave zacal novy den.
local function dnes(hrac: Player, data: Data.DataHrace): (Pravidla.Zaznam?, boolean)
	if #data.tvorove == 0 then
		return nil, false
	end
	local den = os.time() // Pravidla.DEN
	local u = data.ukoly
	if u and (typeof(u.den) ~= "number" or typeof(u.razitko) ~= "number" or typeof(u.seznam) ~= "table" or #u.seznam ~= 3 or u.den > den + 1) then
		u = nil
	end
	if u and u.den >= den then
		return u, false
	end
	local razitko = 1
	if u then
		if u.razitko < Pravidla.RAZITEK then
			-- Kazdy vynechany den vrati kartu o jedno razitko, nikdy na nulu
			razitko = math.max(1, u.razitko - (den - u.den - 1)) + 1
		elseif u.darek then
			razitko = Pravidla.RAZITEK -- vejce za plnou kartu jeste ceka
		end
	end
	local novy: Pravidla.Zaznam = {
		den = den,
		prijem = prijem(data),
		seznam = Pravidla.vylosovat(den, hrac.UserId, function(p)
			return jde(data, p)
		end),
		truhla = false,
		razitko = razitko,
		darek = true,
	}
	data.ukoly = novy
	Data.zmeneno(hrac)
	return novy, true
end

-- Stav do nastenky na ostrove: listky a truhla jako atributy (cte je klient), razitka a lucerna primo
local function doNastenky(hrac: Player, z: Pravidla.Zaznam?)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local model = if ostrov and ostrov.platny then ostrov.obsah:FindFirstChild("CaptainsBoard") else nil
	if not model then
		return
	end
	for i = 1, 3 do
		local u = if z then z.seznam[i] else nil
		model:SetAttribute("Note" .. i, if u then `{u.druh}:{u.ma}:{u.cil}:{if u.vzato then 1 else 0}` else "")
	end
	model:SetAttribute("Open", z ~= nil and z.truhla)
	Nastenka.stav(model, if z then z.razitko else 0, z ~= nil and Pravidla.ceka(z))
end

local function poslat(hrac: Player, z: Pravidla.Zaznam?, udalost: { [string]: any }?)
	doNastenky(hrac, z)
	Sit.zprava("Ukoly"):FireClient(hrac, z, udalost)
end

-- Pripise postup. Kdyz se tu neco pokazi, volajici system o tom nevi a pokracuje.
function Ukoly.pripsat(hrac: Player, druh: string, kolik: number?)
	if not ZAPNUTO then
		return
	end
	local ok, chyba = pcall(function()
		local data = Data.data(hrac)
		if not data then
			return
		end
		local z, novy = dnes(hrac, data)
		if not z then
			return
		end
		if novy then
			-- Novy den (nebo prvni mazlicek) prisel driv, nez si ho vsimla smycka: bez teto zpravy by o ukolech hrac nevedel
			poslat(hrac, z, { typ = "den" })
		end
		for i, u in z.seznam do
			-- Dobehnuty Egg Hunt splni i ukol u ostatnich hracu: na prazdnem serveru neni koho navstivit
			local plati = u.druh == druh or (druh == "hunt" and i == 3)
			if plati and u.ma < u.cil then
				u.ma = if druh == "hunt" then u.cil else math.min(u.cil, u.ma + (kolik or 1))
				Data.zmeneno(hrac)
				poslat(hrac, z, { typ = "postup", index = i, hotovo = u.ma >= u.cil })
			end
		end
	end)
	if not ok then
		warn(`[Ukoly] {druh}: {chyba}`)
	end
end

local function vyplatit(hrac: Player, data: Data.DataHrace, o: Pravidla.Odmena)
	if o.zlato > 0 then
		Data.pridatZlato(hrac, o.zlato)
	end
	if o.gemy > 0 then
		Data.pridatGemy(hrac, o.gemy)
	end
	data.jidlo += o.jidlo
	Data.zmeneno(hrac)
end

local function vzit(hrac: Player, co: unknown, index: unknown)
	local data: Data.DataHrace? = nil
	if co ~= "stav" then
		data = Tvorove.prijmout(hrac)
	elseif smiStav(hrac) then
		data = Data.data(hrac)
	end
	if not data then
		return
	end
	local z, novy = dnes(hrac, data)
	if not z or novy or co == "stav" then
		poslat(hrac, z, if novy then { typ = "den" } else nil) -- s novym dnem uz klik patril ke vcerejsim ukolum
		return
	end
	local odmena: Pravidla.Odmena
	local udalost: { [string]: any } = { typ = co }
	if co == "ukol" then
		local u = if typeof(index) == "number" then z.seznam[index] else nil
		if not u or u.vzato or u.ma < u.cil then
			return
		end
		u.vzato = true
		udalost.index = index
		odmena = Pravidla.odmena(index :: number, z.prijem)
	elseif co == "truhla" then
		if not Pravidla.truhlaJde(z) then
			return
		end
		z.truhla = true
		odmena = Pravidla.truhla(z.prijem)
	elseif co == "razitko" then
		if not z.darek then
			return
		end
		odmena = Pravidla.darek(z.razitko, z.prijem, Dul.otevreno(data.zony))
		if odmena.vejce then
			local moznosti: { string } = {}
			for _, id in Druhy.PORADI do
				if Krizeni.stupen(id) >= 2 then
					table.insert(moznosti, id)
				end
			end
			local druh = Druhy.najit(moznosti[nahoda:NextInteger(1, #moznosti)])
			-- Stejne pravidlo jako u vejce za vyhru: staci volne hnizdo. Jinak darek pocka.
			if not druh or not Tvorove.datVejce(hrac, data, druh, true) then
				poslat(hrac, z, { typ = "plno" })
				return
			end
			udalost.vejce = druh.id
		end
		z.darek = false
	else
		return
	end
	vyplatit(hrac, data, odmena)
	udalost.odmena = odmena
	poslat(hrac, z, udalost)
	Tvorove.obnovit(hrac)
end

-- Jen ve Studiu (zkusebni nabidka): dnesni ukoly jsou hotove a cekaji na vyzvednuti
function Ukoly.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	if not RunService:IsStudio() or not ZAPNUTO or not data then
		return
	end
	local z = dnes(hrac, data)
	if not z then
		poslat(hrac, nil)
		return
	end
	for _, u in z.seznam do
		u.ma = u.cil
	end
	poslat(hrac, z, { typ = "postup", index = 1, hotovo = true })
end

local function postavit(_data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	if ostrov.obsah:FindFirstChild("CaptainsBoard") then
		return
	end
	local model = Nastenka.postavit(Nastenka.misto(ostrov.povrch))
	model:SetAttribute("Majitel", ostrov.vlastnik.UserId)
	local vyzva = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if vyzva then
		vyzva.ActionText = Texty.UKOLY.otevrit
		vyzva.ObjectText = Texty.UKOLY.nazev
	end
	CollectionService:AddTag(model, Pravidla.STITEK)
	model.Parent = ostrov.obsah
	local data = Data.data(ostrov.vlastnik)
	local z, novy = nil :: Pravidla.Zaznam?, false
	if data then
		z, novy = dnes(ostrov.vlastnik, data)
	end
	if novy then
		poslat(ostrov.vlastnik, z, { typ = "den" })
	else
		doNastenky(ostrov.vlastnik, z)
	end
end

function Ukoly.start()
	if not ZAPNUTO then
		return
	end
	Tvorove = (require :: any)(script.Parent.Tvorove)
	Tvorove.pridatStavitele(postavit)
	Sit.zprava("Ukoly").OnServerEvent:Connect(vzit)
	-- Klient se pta hned po startu. Kdyz profil jeste nebyl nacteny, odpoved mu prijde odtud.
	Data.poNacteni(function(hrac: Player, data: Data.DataHrace)
		local z, novy = dnes(hrac, data)
		poslat(hrac, z, if novy then { typ = "den" } else nil)
	end)
	for _, hrac in Players:GetPlayers() do
		Tvorove.obnovit(hrac) -- ostrov postaveny driv, nez se nastenka prihlasila
	end

	-- Jednou za sekundu: novy den behem hry a navsteva ciziho ostrova
	local naCizim: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(hrac: Player)
		naCizim[hrac] = nil
	end)
	while true do
		task.wait(1)
		local obydlene: { [number]: boolean } = {}
		for _, hrac in Players:GetPlayers() do
			local doma = hrac:GetAttribute("Ostrov")
			if typeof(doma) == "number" then
				obydlene[doma] = true
			end
		end
		for _, hrac in Players:GetPlayers() do
			local data = Data.data(hrac)
			if not data then
				continue
			end
			local z, novy = dnes(hrac, data)
			if novy then
				poslat(hrac, z, { typ = "den" })
			end
			local kde = hrac:GetAttribute("NaOstrove")
			if typeof(kde) == "number" and kde ~= hrac:GetAttribute("Ostrov") and obydlene[kde] then
				naCizim[hrac] = (naCizim[hrac] or 0) + 1
				if naCizim[hrac] == NAVSTEVA then
					Ukoly.pripsat(hrac, "visit", 1)
				end
			else
				naCizim[hrac] = 0
			end
		end
	end
end

return Ukoly
