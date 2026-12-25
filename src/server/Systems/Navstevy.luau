--!strict
-- Navstevy (prototyp, Config.PROTOTYP.NAVSTEVY). Server vi, kdo je u koho na navsteve, prijima srdce ostrova
-- a hlida jejich denni stropy. Plavbu samotnou dela Systems/Pristav (zprava Cestovat).
-- Atributy hrace pro okno Islands:  Srdce, Druhu, NejDruh, NejLevel
-- Atributy hosta:                   Hostitel (userId majitele ostrova, na kterem stoji), MuzeSrdce
-- Zpravy klientum (Navsteva):
--   { akce = "prisel", jmeno }                                       majiteli: prisel host
--   { akce = "srdce", kdo, komu, jmenoHosta, jmenoMajitele, srdci, zlatoHosta, zlatoMajitele }  vsem
--   { akce = "plno", jmeno }                                         hostovi: ostrov uz dnes vic srdci nedostane
--   { akce = "zavreno", jmeno }                                      hostovi: majitel odesel, host je v pristavu
--   { akce = "okno" }                                                jen zkusebni nabidka
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Blackwake = require(ReplicatedStorage.Shared.Blackwake)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Pravidla = require(ReplicatedStorage.Shared.Navstevy)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Brzda = require(script.Parent.Parent.Brzda)
local Presun = require(script.Parent.Parent.Presun)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Parkour = require(script.Parent.Parkour)
local Tvorove = require(script.Parent.Tvorove)

local Navstevy = {}

local KROK = 0.5
local NA_ZEMI = Config.OSTROV.POLOMER_PLAZE + 13 -- jeste i hlava mola; dal uz host jen plave kolem

-- "host:majitel" = den, kdy host srdce dal nebo se dozvedel, ze je ostrov plny. Trvaly zaznam ma profil hosta
-- (srdceDen.komu, plati i na jinych serverech).
local dali: { [string]: number } = {}
local ohlaseno: { [string]: number } = {} -- "host:majitel" = kdy se o prichodu dozvedel majitel
local naposled: { [Player]: number } = {}

local function dvojice(host: Player, majitel: Player): string
	return `{host.UserId}:{majitel.UserId}`
end

local function poloha(hrac: Player): Vector3?
	local postava = hrac.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	return if postava and clovek and clovek.Health > 0 then postava:GetPivot().Position else nil
end

-- Stoji bod na nekterem z ostrovu souostrovi, jehoz domovsky ostrov ma povrch `povrch`?
local function naZemi(povrch: CFrame, bod: Vector3): boolean
	for o = 1, #Config.OSTROVY do
		local d = Pozemky.stred(povrch, o):PointToObjectSpace(bod)
		if d.X * d.X + d.Z * d.Z < NA_ZEMI * NA_ZEMI or Obrys.kPoloostrovu(o, d.X, d.Z) < Obrys.ZRICENINA.polomer then
			return true
		end
	end
	return false
end

local function dnesek(data: Data.DataHrace): Pravidla.Den
	local dnes = Pravidla.den(os.time())
	local d = data.srdceDen
	if d and d.den == dnes then
		return d
	end
	local novy: Pravidla.Den = { den = dnes, dano = 0, prijato = 0 }
	data.srdceDen = novy
	return novy
end

local function nastavit(hrac: Player, atribut: string, hodnota: any)
	if hrac:GetAttribute(atribut) ~= hodnota then
		hrac:SetAttribute(atribut, hodnota)
	end
end

-- Co o sobe hrac ukazuje na karte v okne Islands
local function zverejnit(hrac: Player, data: Data.DataHrace)
	local druhu = 0
	for _ in data.objevene do
		druhu += 1
	end
	local nej: Data.Tvor? = nil
	for _, tvor in data.tvorove do
		if not nej or tvor.level > nej.level
			or (tvor.level == nej.level and (table.find(Druhy.PORADI, tvor.druh) or 0) > (table.find(Druhy.PORADI, nej.druh) or 0)) then
			nej = tvor
		end
	end
	nastavit(hrac, "Srdce", data.srdce or 0)
	nastavit(hrac, "Druhu", druhu)
	nastavit(hrac, "NejDruh", if nej then nej.druh else nil)
	nastavit(hrac, "NejLevel", if nej then nej.level else nil)
end

-- Srdicko a rozcestnik na domovskem ostrove. Vola se i pri kazde obnove ostrova.
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	-- Novy hrac si nejdriv vezme vejce ze stojanu: srdicko by mu v prvnim pohledu zakrylo jmenovku
	if not ostrov.platny or data.startHotov == false then
		return
	end
	local model = ostrov.obsah:FindFirstChild("HeartPost")
	if not model then
		local novy = Pravidla.postavitSrdce(ostrov.povrch)
		novy.Parent = ostrov.obsah
		Pravidla.postavitRozcestnik(ostrov.povrch).Parent = ostrov.obsah
		model = novy
	end
	if model then
		Pravidla.napsatSrdce(model, data.srdce or 0)
	end
end

local function pridatSrdce(majitel: Player, data: Data.DataHrace)
	data.srdce = math.min(Pravidla.NEJVIC, (data.srdce or 0) + 1)
	Data.zmeneno(majitel)
	zverejnit(majitel, data)
	local ostrov = Ostrovy.ostrovHrace(majitel)
	if ostrov then
		postavit(data, ostrov)
	end
end

local function muzeSrdce(host: Player, majitel: Player): boolean
	local dnes = Pravidla.den(os.time())
	local data = Data.data(host)
	return dali[dvojice(host, majitel)] ~= dnes and not (data ~= nil and Pravidla.dal(data.srdceDen, dnes, majitel.UserId))
end

local function datSrdce(host: Player, majitelId: unknown)
	local ted = os.clock()
	if ted - (naposled[host] or -1) < 0.5 then
		return
	end
	naposled[host] = ted
	local majitel = Brzda.hrac(majitelId)
	local ostrov = majitel and Ostrovy.ostrovHrace(majitel)
	local dataMajitele = majitel and Data.data(majitel)
	local dataHosta = Data.data(host)
	local kde = poloha(host)
	if not majitel or majitel == host or not ostrov or not ostrov.platny or not dataMajitele or not dataMajitele.startHotov or not dataHosta or not kde
		or (Pravidla.mistoSrdce(ostrov.povrch).Position - kde).Magnitude > Pravidla.DOSAH or not muzeSrdce(host, majitel) then
		return
	end
	local denMajitele, denHosta = dnesek(dataMajitele), dnesek(dataHosta)
	if denMajitele.prijato >= Pravidla.SRDCI_ZA_DEN then
		dali[dvojice(host, majitel)] = denMajitele.den -- vyzva u srdicka mu dnes uz zmizi
		Sit.zprava("Navsteva"):FireClient(host, { akce = "plno", jmeno = majitel.DisplayName })
		return
	end
	dali[dvojice(host, majitel)] = denMajitele.den
	denMajitele.prijato += 1
	denHosta.dano += 1
	Pravidla.zapsatKomu(denHosta, majitel.UserId)
	-- Ucet bez jedineho mazlicka srdce da, ale zlato za nej neni (falesne ucty)
	local plati = #dataHosta.tvorove > 0
	local zlatoMajitele = if plati and denMajitele.prijato <= Pravidla.ODMEN_ZA_DEN then Pravidla.ZLATO else 0
	local zlatoHosta = if plati and denHosta.dano <= Pravidla.ODMEN_ZA_DEN then Pravidla.ZLATO else 0
	if zlatoMajitele > 0 then
		Data.pridatZlato(majitel, zlatoMajitele)
	end
	if zlatoHosta > 0 then
		Data.pridatZlato(host, zlatoHosta)
	end
	Data.zmeneno(host)
	pridatSrdce(majitel, dataMajitele)
	nastavit(host, "MuzeSrdce", nil)
	Sit.zprava("Navsteva"):FireAllClients({
		akce = "srdce",
		kdo = host.UserId,
		komu = majitel.UserId,
		jmenoHosta = host.DisplayName,
		jmenoMajitele = majitel.DisplayName,
		srdci = dataMajitele.srdce,
		zlatoHosta = zlatoHosta,
		zlatoMajitele = zlatoMajitele,
	})
end

-- Majitel odchazi: hosty z jeho ostrova odveze server do pristavu, drive nez pod nimi zmizi stavby.
-- Tahle funkce nesmi cekat (Ostrovy.predUvolnenim).
local function odvezt(majitel: Player, ostrov: Ostrovy.Ostrov)
	for _, host in Players:GetPlayers() do
		local kde = poloha(host)
		local postava = host.Character
		local domov = Ostrovy.ostrovHrace(host)
		if host == majitel or not kde or not postava or not domov or Parkour.lovi(host)
			or Rozlozeni.ostrovNa(kde) ~= ostrov.index or not naZemi(ostrov.povrch, kde) then
			continue
		end
		Presun.na(postava, Blackwake.arrival(domov.index))
		nastavit(host, "Hostitel", nil)
		nastavit(host, "MuzeSrdce", nil)
		Sit.zprava("Navsteva"):FireClient(host, { akce = "zavreno", jmeno = majitel.DisplayName })
	end
end

local function sledovatHosta(host: Player, majitele: { [number]: Player })
	local kde = poloha(host)
	local majitel = if kde and host:GetAttribute("OnCourse") ~= true then majitele[Rozlozeni.ostrovNa(kde)] else nil
	local ostrov = if majitel and majitel ~= host then Ostrovy.ostrovHrace(majitel) else nil
	if not majitel or not kde or not ostrov or not ostrov.platny or not naZemi(ostrov.povrch, kde) then
		nastavit(host, "Hostitel", nil)
		nastavit(host, "MuzeSrdce", nil)
		return
	end
	nastavit(host, "MuzeSrdce", if muzeSrdce(host, majitel) then true else nil)
	if host:GetAttribute("Hostitel") == majitel.UserId then
		return
	end
	host:SetAttribute("Hostitel", majitel.UserId)
	local klic = dvojice(host, majitel)
	local ted = os.clock()
	if ted - (ohlaseno[klic] or -Pravidla.OHLASIT_ZNOVU) >= Pravidla.OHLASIT_ZNOVU then
		ohlaseno[klic] = ted
		Sit.zprava("Navsteva"):FireClient(majitel, { akce = "prisel", jmeno = host.DisplayName })
	end
end

-- Zkusebni nabidka (Systems/Zkouska): okno, potom prichod hosta a jeho srdce, vsechno s vymyslenym hostem
function Navstevy.zkusebne(hrac: Player)
	if not Config.PROTOTYP.NAVSTEVY then
		return
	end
	local zprava = Sit.zprava("Navsteva")
	local host = Texty.NAVSTEVY.zkusebniHost
	zprava:FireClient(hrac, { akce = "okno" })
	zprava:FireClient(hrac, { akce = "prisel", jmeno = host })
	task.wait(1)
	local data = Data.data(hrac)
	if not data then
		return
	end
	Data.pridatZlato(hrac, Pravidla.ZLATO)
	pridatSrdce(hrac, data)
	zprava:FireClient(hrac, {
		akce = "srdce", kdo = 0, komu = hrac.UserId, jmenoHosta = host, jmenoMajitele = hrac.DisplayName,
		srdci = data.srdce, zlatoHosta = 0, zlatoMajitele = Pravidla.ZLATO,
	})
end

function Navstevy.start()
	if not Config.PROTOTYP.NAVSTEVY then
		return
	end
	Tvorove.pridatStavitele(postavit)
	Ostrovy.predUvolnenim(odvezt)
	Sit.zprava("Navsteva").OnServerEvent:Connect(function(hrac: Player, akce: unknown, komu: unknown)
		if akce == "srdce" then
			datSrdce(hrac, komu)
		end
	end)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		naposled[hrac] = nil
		local dnes, ted = Pravidla.den(os.time()), os.clock()
		for klic, den in dali do
			if den ~= dnes then
				dali[klic] = nil
			end
		end
		for klic, kdy in ohlaseno do
			if ted - kdy >= Pravidla.OHLASIT_ZNOVU then
				ohlaseno[klic] = nil
			end
		end
	end)
	for _, hrac in Players:GetPlayers() do -- ostrov postaveny driv, nez se stavitel prihlasil
		local data, ostrov = Data.data(hrac), Ostrovy.ostrovHrace(hrac)
		if data and ostrov then
			postavit(data, ostrov)
		end
	end
	local krok = 0
	while true do
		task.wait(KROK)
		krok += 1
		local majitele: { [number]: Player } = {}
		for _, hrac in Players:GetPlayers() do
			local ostrov = Ostrovy.ostrovHrace(hrac)
			if ostrov and ostrov.platny then
				majitele[ostrov.index] = hrac
			end
		end
		for _, hrac in Players:GetPlayers() do
			sledovatHosta(hrac, majitele)
			local data = if krok % 4 == 1 then Data.data(hrac) else nil
			if data then
				zverejnit(hrac, data)
			end
		end
	end
end

return Navstevy
