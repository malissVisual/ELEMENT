--!strict
-- Souboje (dny 14 az 18): tahovy souboj 1 na 1 proti pocitaci. Od 20. 12. (napad autora N6) jde
-- o pribeh: tri kapitoly se zkouskami a strazcem ostrova, na konci kral (etapy v Shared.Boj).
-- Cely souboj pocita server, klient jen posila, jaky utok chce.
-- Souboj je videt v arene (zadani autora 20. 12.): na pisku stoji podoba mazlicka a proti ni souper
-- z veze (model Fight v modelu Arena, stavi Shared.Arena.obsadit). Vidi je majitel i host. Kazdy tah
-- zapise server do atributu modelu a zvysi Tah; pohyb, cisla poskozeni a pruhy zivotu z nich dela
-- klient (Controllers/Zapas), takze za snimek nic po siti neleti. Podoby zmizi, az hrac souboj zavre
-- (SoubojKonec), zacne dalsi, nebo odejde. Skutecny mazlicek zustava ve svem vybehu.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)
local Ukoly = require(script.Parent.Ukoly)
local Partak = require(script.Parent.Partak)

local Souboje = {}

type Souboj = {
	patro: number,
	koruna: number, -- odveta krale: o kterou korunu se hraje (0 = bezny pribeh)
	ja: Utoky.Bojovnik,
	souper: Utoky.Bojovnik,
	-- Naucene utoky (Config.PROTOTYP.UTOKY): co souper udela pristi tah (hrac se na zvlastni utok muze
	-- pripravit) a za kolik jeho tahu bude zvlastni utok zase nabity
	priste: string,
	nabiji: number,
}

local souboje: { [Player]: Souboj } = {}
local nahoda = Random.new()

-- Podoby v arene. Zustavaji i po poslednim tahu (vyhra, prohra), dokud hrac souboj nezavre.
-- souboj a konec si pamatujeme, at jdou podoby postavit znovu, kdyz hrac arenu behem souboje presune.
type Podoby = { model: Model?, souboj: Souboj, konec: string }
local podoby: { [Player]: Podoby } = {}
-- Souper je o neco vetsi nez stejne stary mazlicek hrace a s kazdym patrem roste, boss je obr
-- Souper zkousky roste s etapou nejvys na 1,165 (etapa 11): strazce a kral musi byt vzdy vetsi nez zkouska pred nimi
local SOUPER_ZA_PATRO = 0.015
local MERITKO_STRAZCE = 1.22
local MERITKO_KRALE = 1.3
local GEMY_ZA_STRAZCE = 3
local GEMY_MISTO_VEJCE = 5 -- kdyz vejce strazce neni kam dat (plna hnizda i naruc)

local function uklidit(hrac: Player)
	local zaznam = podoby[hrac]
	podoby[hrac] = nil
	if zaznam and zaznam.model then
		zaznam.model:Destroy()
	end
end

-- Stav zivotu a posledni tah do atributu modelu. Tah se zvysuje az nakonec: klient ceka na nej.
local function zapsat(model: Model, souboj: Souboj, zprava: { [string]: any }?)
	model:SetAttribute("ZivotyJa", souboj.ja.zivoty)
	model:SetAttribute("ZivotySouper", souboj.souper.zivoty)
	if zprava then
		model:SetAttribute("Dal", zprava.dal or 0)
		model:SetAttribute("MujNasobek", zprava.mujNasobek or 1)
		model:SetAttribute("MujTyp", zprava.mujTyp or "")
		model:SetAttribute("Dostal", zprava.dostal or 0)
		model:SetAttribute("JehoNasobek", zprava.jehoNasobek or 1)
		model:SetAttribute("JehoTyp", zprava.jehoTyp or "")
		model:SetAttribute("Konec", zprava.konec or "")
		-- Prubeh tahu s naucenymi utoky (co kdo udelal, leceni, stity, horeni); bez nich zustava prazdny
		model:SetAttribute("Jevy", if zprava.jevy then HttpService:JSONEncode(zprava.jevy) else "")
		model:SetAttribute("Tah", ((model:GetAttribute("Tah") :: number?) or 0) + 1)
	end
end

-- Postavi podoby obou bojovniku v arene hrace. Kdyz uz stoji (a arena se mezitim neprestavela), nic nedela.
local function ukazat(hrac: Player, zaznam: Podoby)
	local stary = zaznam.model
	if stary and stary:IsDescendantOf(workspace) then
		return
	end
	zaznam.model = nil
	local souboj = zaznam.souboj
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local arena = ostrov and ostrov.obsah:FindFirstChild("Arena")
	if not arena or not arena:IsA("Model") then
		return
	end
	local etapa = Boj.etapa(souboj.patro)
	local boss = etapa.strazce
	local krok, faze = Tvorove.krokVzhledu(souboj.ja.level)
	local jehoKrok, jehoFaze = Tvorove.krokVzhledu(souboj.souper.level)
	jehoKrok *= if etapa.kral then MERITKO_KRALE elseif boss then MERITKO_STRAZCE else 1 + SOUPER_ZA_PATRO * souboj.patro
	local model = Arena.obsadit(
		arena,
		{ druh = souboj.ja.druh, krok = krok, faze = faze },
		{ druh = souboj.souper.druh, krok = jehoKrok, faze = jehoFaze, boss = boss }
	)
	if not model then
		return
	end
	model:SetAttribute("Majitel", hrac.UserId)
	model:SetAttribute("Patro", souboj.patro)
	model:SetAttribute("Boss", boss)
	model:SetAttribute("Jmeno", etapa.jmeno or "") -- strazce ma nad hlavou jmeno, zkouska druh a level
	model:SetAttribute("DruhJa", souboj.ja.druh)
	model:SetAttribute("LevelJa", souboj.ja.level)
	model:SetAttribute("MaxJa", souboj.ja.maxZivoty)
	model:SetAttribute("DruhSouper", souboj.souper.druh)
	model:SetAttribute("LevelSouper", souboj.souper.level)
	model:SetAttribute("MaxSouper", souboj.souper.maxZivoty)
	model:SetAttribute("Tah", 0)
	model:SetAttribute("Konec", zaznam.konec) -- po presunu areny uz muze byt dobojovano: klient porazeneho neukaze
	zapsat(model, souboj, nil)
	zaznam.model = model
	-- Presun areny v Build smaze starou arenu i s podobami: hned je postavime v nove
	model.Destroying:Connect(function()
		task.defer(function()
			if podoby[hrac] == zaznam and zaznam.model == model and hrac.Parent then
				ukazat(hrac, zaznam)
			end
		end)
	end)
end

-- Patro, na ktere hrac prave utoci (po bossovi se boss opakuje)
local function dalsiPatro(data: Data.DataHrace): number
	return math.min(data.patro + 1, Boj.POCET_PATER)
end

-- Co souper udela pristi tah: jeho zvlastni utok, kdyz je nabity a padne, jinak jeden ze dvou beznych
local function vybratPristi(souboj: Souboj)
	local zvlastni = Utoky.soupere(souboj.patro)
	if zvlastni and souboj.nabiji <= 0 and nahoda:NextNumber() < Utoky.SANCE_SOUPERE then
		souboj.priste = zvlastni
	else
		souboj.priste = if nahoda:NextNumber() < 0.5 then "zakladni" else "element"
	end
end

local function poslat(hrac: Player, souboj: Souboj, zprava: { [string]: any })
	zprava.patro = souboj.patro
	zprava.ja = souboj.ja
	zprava.souper = souboj.souper
	Sit.zprava("Souboj"):FireClient(hrac, zprava)
end

local function zacit(hrac: Player, idTvora: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(idTvora) ~= "number" or souboje[hrac] then
		return
	end
	if not Stavenist.slouzi(data.arena) then
		return -- bez postavene areny se nebojuje (zadani autora 20. 12.), ani dokud na ni stavi stavbar
	end
	for _, tvor in data.tvorove do
		if tvor.id == idTvora then
			local druh = Druhy.najit(tvor.druh)
			if druh then
				local patro = dalsiPatro(data)
				local koruna = Boj.koruna(data.patro, data.kral)
				local souboj: Souboj = {
					patro = patro,
					koruna = koruna,
					ja = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink),
					souper = Boj.souper(patro, if koruna > 0 then koruna else nil),
					priste = "zakladni",
					nabiji = 0,
				}
				if Utoky.zapnuto() then
					souboj.ja.utoky = Utoky.doSouboje(tvor.utoky, tvor.sloty)
					vybratPristi(souboj)
				end
				souboje[hrac] = souboj
				uklidit(hrac) -- podoby z minuleho souboje, ktery hrac nezavrel
				local zaznam: Podoby = { model = nil, souboj = souboj, konec = "" }
				podoby[hrac] = zaznam
				ukazat(hrac, zaznam)
				poslat(hrac, souboj, { udalost = "zacatek", chysta = if Utoky.najit(souboj.priste) then souboj.priste else nil })
			end
			return
		end
	end
end

-- Tah do areny: atributy modelu Fight, ze kterych klient udela pohyb a cisla
local function zapsatTah(hrac: Player, souboj: Souboj, zprava: { [string]: any })
	local zaznam = podoby[hrac]
	if not zaznam or zaznam.souboj ~= souboj then
		return
	end
	zaznam.konec = zprava.konec or ""
	ukazat(hrac, zaznam)
	local model = zaznam.model
	if model then
		zapsat(model, souboj, zprava)
	end
end

-- Souper padl: odmeny, zaznam postupu a posledni tah pro klienty
local function vyhrat(hrac: Player, data: Data.DataHrace, souboj: Souboj, zprava: { [string]: any })
	souboje[hrac] = nil
	local odmena = Boj.odmena(souboj.patro)
	local poprve = souboj.patro > data.patro
	-- Odveta krale: korunu a plnou odmenu da jen prvni vyhra v dane odvete
	local odveta = if not poprve and souboj.koruna == data.kral + 1 then Boj.odveta(souboj.koruna) else nil
	if odveta then
		odmena = odveta.zlato
	elseif not poprve then
		odmena = math.floor(odmena / 4) -- opakovana vyhra dava min
	end
	Data.pridatZlato(hrac, odmena)
	zprava.konec = "vyhra"
	zprava.odmena = odmena
	if poprve then
		data.patro = souboj.patro
		-- Gemy jsou vzacne: jen za etapu vyhranou poprve
		local etapa = Boj.etapa(souboj.patro)
		local gemy = if etapa.kral then Config.GEMY.ZA_BOSSE elseif etapa.strazce then GEMY_ZA_STRAZCE else Config.GEMY.ZA_PATRO
		Data.pridatGemy(hrac, gemy)
		zprava.gemy = gemy
		zprava.titul = etapa.porazen
		-- Porazeny strazce da vejce sveho druhu. Odmena nesmi propadnout: s plnymi hnizdy ho hrac dostane
		-- do naruce (data.nese, do veze ho polozi Systems/Start, az bude misto) a s plnou naruci gemy navic.
		if etapa.strazce then
			local druh = Druhy.najit(etapa.druh)
			if druh and Tvorove.datVejce(hrac, data, druh, true) then
				zprava.vejce = druh.jmeno
			elseif druh and data.startHotov and data.nese == "" then
				data.nese = druh.id
				zprava.vejce = druh.jmeno
				zprava.vRuce = true
			else
				Data.pridatGemy(hrac, GEMY_MISTO_VEJCE)
				zprava.gemy = gemy + GEMY_MISTO_VEJCE
			end
		end
	elseif odveta then
		data.kral = souboj.koruna
		Data.pridatGemy(hrac, odveta.gemy)
		zprava.gemy = odveta.gemy
		zprava.koruna = souboj.koruna
	end
	Data.zmeneno(hrac)
	Ukoly.pripsat(hrac, "win")
	Partak.xp(hrac, Partak.XP.vyhra, "vyhra")
	poslat(hrac, souboj, zprava)
	Tvorove.obnovit(hrac)
	zapsatTah(hrac, souboj, zprava)
end

-- Jedno kolo s naucenymi utoky (Shared.Utoky): hrac, souper, nakonec horeni obou
local function koloUtoku(hrac: Player, data: Data.DataHrace, souboj: Souboj, typ: string)
	local ja, souper = souboj.ja, souboj.souper
	local uroven = 1
	local nabite = ja.utoky or {}
	if typ ~= "zakladni" and typ ~= "element" then
		local naucene: Utoky.Naucene? = nil
		for _, n in nabite do
			if n.id == typ then
				naucene = n
			end
		end
		if not naucene or naucene.ceka > 0 then
			return
		end
		uroven = naucene.uroven
	end
	local popis = Utoky.najit(typ)
	for _, n in nabite do
		n.ceka = if n.id == typ and popis then popis.ceka else math.max(0, n.ceka - 1)
	end

	local function celkem(v: Utoky.Vysledek): number
		local soucet = 0
		for _, z in v.zasahy do
			soucet += z
		end
		return soucet
	end
	local muj = Utoky.provest(ja, souper, typ, uroven, nahoda, false)
	local jevy: { [string]: any } = { ja = muj }
	local zprava: { [string]: any } = { udalost = "tah", mujTyp = typ, dal = celkem(muj), mujNasobek = muj.nasobek, jevy = jevy }
	if souper.zivoty <= 0 then
		vyhrat(hrac, data, souboj, zprava)
		return
	end

	if souper.omracen then
		souper.omracen = nil
		jevy.vynechal = true
	else
		local jeho = Utoky.provest(souper, ja, souboj.priste, 1, nahoda, true)
		jevy.souper = jeho
		zprava.dostal = celkem(jeho)
		zprava.jehoTyp = souboj.priste
		zprava.jehoNasobek = jeho.nasobek
		local jehoPopis = Utoky.najit(souboj.priste)
		souboj.nabiji = if jehoPopis then jehoPopis.ceka else math.max(0, souboj.nabiji - 1)
		vybratPristi(souboj)
		if ja.zivoty <= 0 then
			souboje[hrac] = nil
			zprava.konec = "prohra"
			poslat(hrac, souboj, zprava)
			zapsatTah(hrac, souboj, zprava)
			return
		end
	end

	jevy.horiSouper = Utoky.horet(souper)
	if souper.zivoty <= 0 then
		vyhrat(hrac, data, souboj, zprava)
		return
	end
	jevy.horiJa = Utoky.horet(ja)
	if ja.zivoty <= 0 then
		souboje[hrac] = nil
		zprava.konec = "prohra"
	end
	-- Znacky nad bojovniky po konci kola
	jevy.stavJa = { hori = ja.hori, stit = ja.stit, posila = ja.posila }
	jevy.stavSouper = { hori = souper.hori, stit = souper.stit, posila = souper.posila }
	zprava.chysta = if Utoky.najit(souboj.priste) then souboj.priste else nil
	poslat(hrac, souboj, zprava)
	zapsatTah(hrac, souboj, zprava)
end

local function utok(hrac: Player, typ: unknown)
	local data = Tvorove.prijmout(hrac)
	local souboj = souboje[hrac]
	if not data or not souboj or typeof(typ) ~= "string" then
		return
	end
	if Utoky.zapnuto() then
		koloUtoku(hrac, data, souboj, typ)
		return
	end
	if typ ~= "zakladni" and typ ~= "element" then
		return
	end
	local zprava: { [string]: any } = { udalost = "tah", mujTyp = typ }

	local dal, nasobek = Boj.poskozeni(souboj.ja, souboj.souper, typ, nahoda:NextNumber(0.9, 1.1))
	souboj.souper.zivoty = math.max(0, souboj.souper.zivoty - dal)
	zprava.dal = dal
	zprava.mujNasobek = nasobek

	if souboj.souper.zivoty <= 0 then
		vyhrat(hrac, data, souboj, zprava)
		return
	end

	-- Souper vraci uder
	local jehoTyp = if nahoda:NextNumber() < 0.5 then "zakladni" else "element"
	local dostal, jehoNasobek = Boj.poskozeni(souboj.souper, souboj.ja, jehoTyp, nahoda:NextNumber(0.9, 1.1))
	souboj.ja.zivoty = math.max(0, souboj.ja.zivoty - dostal)
	zprava.dostal = dostal
	zprava.jehoTyp = jehoTyp
	zprava.jehoNasobek = jehoNasobek
	if souboj.ja.zivoty <= 0 then
		souboje[hrac] = nil
		zprava.konec = "prohra"
	end
	poslat(hrac, souboj, zprava)
	zapsatTah(hrac, souboj, zprava)
end

-- Hrac souboj zavrel (tlacitko Continue, krizek okna, jina zalozka) nebo odesel: kolbiste je zase prazdne
local function vzdat(hrac: Player)
	souboje[hrac] = nil
	uklidit(hrac)
end

function Souboje.start()
	Sit.zprava("SoubojStart").OnServerEvent:Connect(zacit)
	Sit.zprava("SoubojUtok").OnServerEvent:Connect(utok)
	Sit.zprava("SoubojKonec").OnServerEvent:Connect(vzdat)
	Players.PlayerRemoving:Connect(vzdat)
end

return Souboje
