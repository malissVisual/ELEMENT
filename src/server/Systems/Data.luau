--!strict
-- Data hrace (den 3): zlato a jeho ukladani do DataStore.
-- Zlato je videt u hrace jako atribut "Zlato" (nastavuje ho jen server).
--
-- Ostatni systemy pouzivaji:
--   Data.data(hrac)              - ulozena data hrace, nebo nil, kdyz jeste nejsou nactena
--   Data.pridatZlato(hrac, n)    - prida (nebo ubere) zlato, vraci false, kdyz na to hrac nema
--   Data.poNacteni(funkce)       - zavola se, kdyz jsou data hrace nactena
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Texty = require(ReplicatedStorage.Shared.Texty)

export type Tvor = {
	id: number, -- jedinecne cislo tvora u hrace
	druh: string, -- id z Shared.Druhy
	level: number,
	xp: number,
}

export type Lihen = {
	druh: string,
	konec: number, -- os.time(), kdy se vejce vylihne
}

-- Jedno pole na farme. plodina = "" znamena prazdne pole.
export type Pole = {
	plodina: string,
	hotovo: number, -- os.time(), kdy plodina dozraje
}

export type DataHrace = {
	verze: number,
	zlato: number,
	tvorove: { Tvor },
	pozemky: { number },
	zony: { number }, -- stav zon (viz Shared.Zony): -1 nekoupena, 0 uklizena, jinak bity lezicich kusu
	dalsiId: number,
	startHotov: boolean, -- hrac uz dostal prvni vejce zdarma (stary profil zacatek preskoci)
	nese: string, -- id druhu vejce, ktere postava nese v naruci ("" = nic)
	lihenStoji: boolean, -- hrac si lihen postavil (stary profil ji ma)
	zahonu: number, -- kolik zahonu farmy ma postavenych (0 az Plodiny.POCET_POLI)
	lihen: Lihen?,
	lihen2: Lihen?, -- druha lihen (pass). Ulozene vejce zustava, i kdyz pass zrovna nejde overit.
	nasbirano: number, -- zlato od tvoru, ktere ceka na vybrani
	vyberOd: number, -- os.time(), odkdy se pocita dalsi vydelek
	patro: number, -- nejvyssi porazene patro veze (0 = zadne)
	jidlo: number,
	farma: { Pole }, -- vzdy Plodiny.POCET_POLI poli
	objevene: { [string]: boolean }, -- druhy, ktere hrac uz nekdy mel
	melodie: { string }, -- dokoncene melodie z pristavu ("slunce-vlna-musle")
	vzor: string, -- melodie vybrana jako vzor plachty ("" = zadna)
	cil: string, -- melodie, kterou chce hrac priste zahrat ("" = zadna)
}

type Profil = {
	data: DataHrace,
	zmeneno: boolean, -- je co ukladat
	zkusebni: boolean?, -- zkusebni profil ze Studia se nikdy neuklada
	uklada: boolean?, -- prave bezi SetAsync tohoto profilu
}

local JMENO_ULOZISTE = "Hraci_v1"
local POKUSU = 4

local Data = {}

local uloziste: DataStore? = nil
local bezUkladani = false -- jen Studio s neulozenou hrou: hraje se bez ukladani
local profily: { [Player]: Profil } = {}
local ukladaSe = 0 -- kolik ulozeni prave bezi (server se nesmi vypnout, dokud nedobehnou)
local poNacteni: { (hrac: Player, data: DataHrace) -> () } = {}

local function prazdnaFarma(): { Pole }
	local farma = {}
	for i = 1, Plodiny.POCET_POLI do
		farma[i] = { plodina = "", hotovo = 0 }
	end
	return farma
end

local function noveData(): DataHrace
	return {
		verze = 2,
		pozemky = Pozemky.nacist(nil, {}, 0),
		zony = Zony.nove(),
		zlato = Config.ZLATO.NA_ZACATKU,
		tvorove = {},
		dalsiId = 1,
		startHotov = false,
		nese = "",
		lihenStoji = false,
		zahonu = 0,
		lihen = nil,
		nasbirano = 0,
		vyberOd = os.time(),
		patro = 0,
		jidlo = 0,
		farma = prazdnaFarma(),
		objevene = {},
		melodie = {},
		vzor = "",
		cil = "",
	}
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
		local id: {[number]: number} = {}
		if typeof(ulozene.tvorove) == "table" then
			for _, t in ulozene.tvorove do
				if typeof(t) == "table" and typeof(t.druh) == "string" and Druhy.najit(t.druh) then
					if typeof(t.id) == "number" and t.id > 0 then
						id[t.id] = #data.tvorove + 1
					end
					table.insert(data.tvorove, {
						id = #data.tvorove + 1,
						druh = t.druh,
						level = if typeof(t.level) == "number" then math.clamp(math.floor(t.level), 1, Config.TVOROVE.MAX_LEVEL) else 1,
						xp = if typeof(t.xp) == "number" then math.max(0, math.floor(t.xp)) else 0,
					})
				end
			end
		end
		data.dalsiId = #data.tvorove + 1
		data.pozemky = Pozemky.nacist(ulozene.pozemky, id, #data.tvorove)
		data.zony = Zony.nacist(ulozene.zony, data.pozemky)
		local l = ulozene.lihen
		if typeof(l) == "table" and typeof(l.druh) == "string" and typeof(l.konec) == "number" and Druhy.najit(l.druh) then
			data.lihen = { druh = l.druh, konec = l.konec }
		end
		local l2 = ulozene.lihen2
		if typeof(l2) == "table" and typeof(l2.druh) == "string" and typeof(l2.konec) == "number" and Druhy.najit(l2.druh) then
			data.lihen2 = { druh = l2.druh, konec = l2.konec }
		end
		-- Zacatek s prvnim vejcem: profil ulozeny pred nim ho preskoci. Nesene vejce zustava.
		local nese = ulozene.nese
		data.nese = if typeof(nese) == "string" and table.find(Config.START.VEJCE, nese) ~= nil then nese else ""
		data.startHotov = if typeof(ulozene.startHotov) == "boolean" then ulozene.startHotov else true
		if data.nese == "" and (#data.tvorove > 0 or data.lihen ~= nil or data.lihen2 ~= nil) then
			data.startHotov = true
		end
		-- Budovy: profil ulozeny pred nimi (bez techto poli) ma lihen i vsechny zahony postavene
		data.lihenStoji = if typeof(ulozene.lihenStoji) == "boolean" then ulozene.lihenStoji else true
		if #data.tvorove > 0 or data.lihen or data.lihen2 then
			data.lihenStoji = true
		end
		local zahonu = ulozene.zahonu
		data.zahonu = if typeof(zahonu) == "number" and zahonu % 1 == 0 and zahonu >= 0 and zahonu <= Plodiny.POCET_POLI then zahonu else Plodiny.POCET_POLI
		if #data.tvorove == 0 and not data.lihen and not data.lihen2 and data.startHotov and data.nese == "" then
			data.zlato = math.max(data.zlato, Druhy.MIN_CENA)
		end
		if typeof(ulozene.nasbirano) == "number" then
			data.nasbirano = math.max(0, ulozene.nasbirano)
		end
		if typeof(ulozene.patro) == "number" then
			data.patro = math.clamp(math.floor(ulozene.patro), 0, 11)
		end
		if typeof(ulozene.jidlo) == "number" then
			data.jidlo = math.max(0, math.floor(ulozene.jidlo))
		end
		if typeof(ulozene.farma) == "table" then
			for i = 1, Plodiny.POCET_POLI do
				local pole = ulozene.farma[i]
				if typeof(pole) == "table" and typeof(pole.plodina) == "string" and typeof(pole.hotovo) == "number" and Plodiny.najit(pole.plodina) then
					data.farma[i] = { plodina = pole.plodina, hotovo = pole.hotovo }
					data.zahonu = math.max(data.zahonu, i) -- osazeny zahon je vzdy postaveny
				end
			end
		end
		if typeof(ulozene.objevene) == "table" then
			for druh, ano in ulozene.objevene do
				if typeof(druh) == "string" and ano == true and Druhy.najit(druh) then
					data.objevene[druh] = true
				end
			end
		end
		for _, tvor in data.tvorove do
			data.objevene[tvor.druh] = true
		end
		if typeof(ulozene.vyberOd) == "number" then
			data.vyberOd = math.min(ulozene.vyberOd, os.time())
		end
		if typeof(ulozene.melodie) == "table" then
			for _, klic in ulozene.melodie do
				if typeof(klic) == "string" and Molo.rada(klic) and not table.find(data.melodie, klic) then
					table.insert(data.melodie, klic)
				end
			end
		end
		if typeof(ulozene.vzor) == "string" and table.find(data.melodie, ulozene.vzor) then
			data.vzor = ulozene.vzor
		end
		if typeof(ulozene.cil) == "string" and Molo.rada(ulozene.cil) and not table.find(data.melodie, ulozene.cil) then
			data.cil = ulozene.cil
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

-- Zavolej po kazde zmene dat (krome zlata, to hlida pridatZlato), at se ulozi
function Data.zmeneno(hrac: Player)
	local profil = profily[hrac]
	if profil then
		profil.zmeneno = true
	end
end

-- Jen pro zkouseni ve Studiu (system Test): nahradi data hrace zkusebnim profilem.
-- Projde stejnou kontrolou jako ulozena data a do konce navstevy se uz nic neulozi,
-- takze skutecny profil hrace zustane, jak byl.
function Data.zkusebniProfil(hrac: Player, ulozene: any): DataHrace?
	local profil = profily[hrac]
	if not profil or not RunService:IsStudio() then
		return nil
	end
	profil.zkusebni = true
	profil.zmeneno = false
	profil.data = opravit(ulozene)
	ukazat(hrac, profil.data)
	return profil.data
end

local function ulozit(hrac: Player)
	local profil = profily[hrac]
	local sklad = uloziste
	if not profil or not profil.zmeneno or profil.zkusebni or profil.uklada or not sklad then
		return
	end
	profil.zmeneno = false
	profil.uklada = true
	ukladaSe += 1
	local kopie = HttpService:JSONDecode(HttpService:JSONEncode(profil.data)) -- hluboka kopie
	local ok, chyba = opakovat(function()
		sklad:SetAsync(klic(hrac), kopie, { hrac.UserId })
		return true
	end)
	ukladaSe -= 1
	profil.uklada = false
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
	elseif bezUkladani then
		data = noveData()
	else
		-- Zivy server bez uloziste: hrac by hral a o vsechno prisel
		warn(`[Data] Uloziste neni dostupne, {hrac.Name} nemuze hrat`)
		hrac:Kick(Texty.DATA_SELHALA)
		return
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

-- Ulozeni pri odchodu a pri vypnuti serveru. Prubezne ukladani muze prave bezet:
-- pockame na nej a ulozime znovu, co se mezitim zmenilo nebo co selhalo.
local function ulozitNaKonec(hrac: Player)
	local profil = profily[hrac]
	if not profil then
		return
	end
	ukladaSe += 1 -- at server pri vypinani pocka i na tohle cekani
	while profil.uklada do
		task.wait(0.1)
	end
	ukladaSe -= 1
	ulozit(hrac)
end

local function odejit(hrac: Player)
	local profil = profily[hrac]
	ulozitNaKonec(hrac)
	if profil and profily[hrac] == profil then
		profily[hrac] = nil
	end
end

function Data.init()
	-- V neulozene hre (soubor ve Studiu) DataStore nefunguje. Pak se hraje bez ukladani.
	-- Zkusebni cteni jen ve Studiu. Na zivem serveru by jediny vypadek pri startu vypnul ukladani
	-- vsem hracum az do konce serveru; tam se spolehame na kontrolu pri nacitani kazdeho hrace.
	local veStudiu = RunService:IsStudio()
	local ok, vysledek = pcall(function()
		local sklad = DataStoreService:GetDataStore(JMENO_ULOZISTE)
		if veStudiu then
			sklad:GetAsync("test")
		end
		return sklad
	end)
	if ok then
		uloziste = vysledek
	elseif veStudiu then
		bezUkladani = true
		warn(`[Data] Ukladani je vypnute (hra neni publikovana nebo nema povoleny pristup k API): {vysledek}`)
	else
		warn(`[Data] Uloziste se nepodarilo otevrit, hraci nebudou vpusteni: {vysledek}`)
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
		for hrac in profily do
			task.spawn(ulozitNaKonec, hrac)
		end
		-- Pockat i na ulozeni, ktera zacala uz pri odchodu hrace
		local konec = os.clock() + 25
		while ukladaSe > 0 and os.clock() < konec do
			task.wait()
		end
	end)
end

return Data
