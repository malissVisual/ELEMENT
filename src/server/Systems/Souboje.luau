--!strict
-- Souboje (dny 14 az 18): tahovy souboj proti pocitaci. Od 24. 12. (zadani autora) jde tym az tri mazlicku
-- proti tymu soupere, vzdy jeden na jednoho: kdo padne, toho vystrida dalsi v poradi, vitezi zustanou zivoty
-- i stavy. Prohra je az po padu posledniho. Tym si hrac vybira v okne Battle a je v profilu (data.tym).
-- Bojuje se ve trech dungeonech po deseti patrech a proti krali (Shared.Boj, docs/Dungeony). Kam hrac smi, na kolikatem
-- patre je a co za vyhru dostane, rozhoduje server; klient posila jen cislo dungeonu a tym.
-- Cely souboj pocita server, klient jen posila, jaky utok chce.
-- Souboj je videt v arene (zadani autora 20. 12.): na pisku stoji podoba mazlicka a proti ni souper
-- z pribehu (model Fight v modelu Arena). Vidi je majitel i host. Kazdy tah zapise server do atributu
-- modelu a zvysi Tah; podoby, pohyb, cisla poskozeni a pruhy zivotu z nich dela klient (Controllers/Zapas),
-- takze za snimek nic po siti neleti. Podoby zmizi, az hrac souboj zavre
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

local Souboje = {}

type Souboj = {
	patro: number, -- cislo soupere (Boj.etapa)
	koruna: number, -- odveta krale: o kterou korunu se hraje (0 = nehraje se o korunu)
	mujTym: { Utoky.Bojovnik },
	jehoTym: { Utoky.Bojovnik },
	muj: number, -- kolikaty z tymu prave bojuje
	jeho: number,
	ja: Utoky.Bojovnik, -- = mujTym[muj]
	souper: Utoky.Bojovnik, -- = jehoTym[jeho]
	tahu: number,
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
-- Souper je o neco vetsi nez stejne stary mazlicek hrace a s kazdym patrem roste. Strazce a kral jsou vzdy vetsi.
local SOUPER_ZA_PATRO = 0.005
local MERITKO_STRAZCE = 1.14
local MERITKO_KRALE = 1.18
local GEMY_MISTO_VEJCE = 5 -- kdyz vejce strazce neni kam dat (plna hnizda i naruc)

local function uklidit(hrac: Player)
	local zaznam = podoby[hrac]
	podoby[hrac] = nil
	if zaznam and zaznam.model then
		zaznam.model:Destroy()
	end
end

-- Kdo je v tymech, pro klienty (Controllers/Zapas): podoba, zivoty a jmeno nad hlavou
local function zapisTymu(tym: { Utoky.Bojovnik }, etapa: Boj.Etapa?): string
	local clenove: { { [string]: any } } = {}
	for i, b in tym do
		local krok, faze = Tvorove.krokVzhledu(b.level)
		local hlavni = etapa ~= nil and i == #tym and etapa.strazce
		if etapa then
			krok *= if hlavni then (if etapa.kral then MERITKO_KRALE else MERITKO_STRAZCE) else 1 + SOUPER_ZA_PATRO * etapa.patro
		end
		clenove[i] = { druh = b.druh, level = b.level, max = b.maxZivoty, krok = krok, faze = faze, boss = hlavni, jmeno = if hlavni and etapa then etapa.jmeno else nil }
	end
	return HttpService:JSONEncode(clenove)
end

-- Stav zivotu a posledni tah do atributu modelu. Tah se zvysuje az nakonec: klient ceka na nej.
local function zapsat(model: Model, souboj: Souboj, zprava: { [string]: any }?)
	-- Kdo v tomhle tahu padl a uz ho vystridal dalsi, je v tahu jeste videt: zivoty patri tem, kdo bojovali
	model:SetAttribute("ZivotyJa", (if zprava then zprava.ja or souboj.ja else souboj.ja).zivoty)
	model:SetAttribute("ZivotySouper", (if zprava then zprava.souper or souboj.souper else souboj.souper).zivoty)
	model:SetAttribute("KdoJa", souboj.muj)
	model:SetAttribute("KdoSouper", souboj.jeho)
	model:SetAttribute("Padl", if zprava then zprava.padl or "" else "")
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
	local etapa = Boj.etapa(souboj.patro)
	local arena = ostrov and ostrov.obsah:FindFirstChild(Arena.MODELY[etapa.dungeon])
	if not arena or not arena:IsA("Model") then
		return
	end
	local model = Arena.kolbiste(arena)
	model:SetAttribute("Majitel", hrac.UserId)
	model:SetAttribute("Patro", souboj.patro)
	model:SetAttribute("TymJa", zapisTymu(souboj.mujTym, nil))
	model:SetAttribute("TymSouper", zapisTymu(souboj.jehoTym, etapa))
	model:SetAttribute("Zacatek", souboj.tahu == 0) -- nastup jen na zacatku, ne po presunu areny
	model:SetAttribute("Tah", 0)
	model:SetAttribute("Konec", zaznam.konec) -- po presunu areny uz muze byt dobojovano: klient porazeneho neukaze
	zapsat(model, souboj, nil)
	model.Parent = arena -- az s atributy: klient podle nich hned stavi podoby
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

-- Co souper udela pristi tah: jeho zvlastni utok, kdyz je nabity a padne, jinak jeden ze dvou beznych
local function vybratPristi(souboj: Souboj)
	-- Zvlastni utok etapy umi jen hlavni souper, ktery nastupuje posledni
	local zvlastni = if souboj.jeho == #souboj.jehoTym then Utoky.soupere(souboj.patro) else nil
	if zvlastni and souboj.nabiji <= 0 and nahoda:NextNumber() < Utoky.SANCE_SOUPERE then
		souboj.priste = zvlastni
	else
		souboj.priste = if nahoda:NextNumber() < 0.5 then "zakladni" else "element"
	end
end

local function poslat(hrac: Player, souboj: Souboj, zprava: { [string]: any })
	zprava.patro = souboj.patro
	zprava.ja = zprava.ja or souboj.ja
	zprava.souper = zprava.souper or souboj.souper
	zprava.mujTym = souboj.mujTym
	zprava.jehoTym = souboj.jehoTym
	zprava.muj = souboj.muj
	zprava.jeho = souboj.jeho
	Sit.zprava("Souboj"):FireClient(hrac, zprava)
end

-- Kdo bojoval, padl. Kdyz ma tym dalsiho, nastoupi hned; vraci false, kdyz uz zadny neni.
-- Kolo tim konci: novy bojovnik nedostane ranu, driv nez hrac zase vybere utok.
local function vystridat(souboj: Souboj, zprava: { [string]: any }, muj: boolean): boolean
	local tym, kolikaty = if muj then souboj.mujTym else souboj.jehoTym, if muj then souboj.muj else souboj.jeho
	local dalsi = tym[kolikaty + 1]
	if not dalsi then
		return false
	end
	zprava.ja, zprava.souper = souboj.ja, souboj.souper
	zprava.padl = if muj then "ja" else "souper"
	if muj then
		souboj.muj += 1
		souboj.ja = dalsi
	else
		souboj.jeho += 1
		souboj.souper = dalsi
		souboj.nabiji = 0
		if Utoky.zapnuto() then
			vybratPristi(souboj)
		end
	end
	return true
end

---------------------------------------------------------------------------------------------------
-- Tym hrace
---------------------------------------------------------------------------------------------------

-- id pristiho mazlicka, kdyz jsme tym naposledy videli: kdo ma vyssi, vylihl se od te doby
local znamyDo: { [Player]: number } = {}

local function zverejnitTym(hrac: Player, data: Data.DataHrace)
	hrac:SetAttribute("Tym", table.concat(data.tym, ","))
end

-- Prazdny tym se vyplni sam a nove vylihnuty mazlicek zaujme volne misto. Koho hrac z tymu vyndal, zustane venku.
local function doplnitTym(hrac: Player, data: Data.DataHrace)
	local tym = Boj.platnyTym(data.tym, data.tvorove)
	if #tym == 0 then
		tym = Boj.nejsilnejsi(data.tvorove)
	else
		local od = znamyDo[hrac] or data.dalsiId
		for _, tvor in data.tvorove do
			if tvor.id >= od and #tym < Boj.TYM and not table.find(tym, tvor.id) then
				table.insert(tym, tvor.id)
			end
		end
	end
	znamyDo[hrac] = data.dalsiId
	if table.concat(tym, ",") ~= table.concat(data.tym, ",") then
		data.tym = tym
		Data.zmeneno(hrac)
	end
	zverejnitTym(hrac, data)
end

-- Vyber z okna Battle. Neplatny seznam nic nezmeni, okno se vrati k tomu, co plati.
local function vybratTym(hrac: Player, ids: unknown): Data.DataHrace?
	local data = Tvorove.prijmout(hrac)
	if not data then
		return nil
	end
	local tym = Boj.platnyTym(ids, data.tvorove)
	if #tym > 0 and table.concat(tym, ",") ~= table.concat(data.tym, ",") then
		data.tym = tym
		Data.zmeneno(hrac)
	end
	doplnitTym(hrac, data)
	return data
end

local function zacit(hrac: Player, ids: unknown, dungeon: unknown)
	if souboje[hrac] or typeof(dungeon) ~= "number" or not Boj.DUNGEONY[dungeon] then
		return
	end
	local data = vybratTym(hrac, ids)
	if not data or not Boj.otevreny(dungeon, data, data.zony) then
		return -- zricenina chce svuj ostrov, kral tri klice
	end
	if Arena.MODELY[dungeon] == "Arena" and not Stavenist.slouzi(data.arena) then
		return -- bez postavene areny se v ni nebojuje (zadani autora 20. 12.), ani dokud na ni stavi stavbar
	end
	local utoky = Utoky.zapnuto()
	local mujTym: { Utoky.Bojovnik } = {}
	for _, id in data.tym do
		for _, tvor in data.tvorove do
			local druh = if tvor.id == id then Druhy.najit(tvor.druh) else nil
			if druh then
				local b = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink) :: Utoky.Bojovnik
				if utoky then
					b.utoky = Utoky.doSouboje(tvor.utoky, tvor.sloty)
				end
				table.insert(mujTym, b)
			end
		end
	end
	if #mujTym == 0 then
		return
	end
	local patro = Boj.dalsi(dungeon, data)
	local koruna = if dungeon == Boj.KRAL then Boj.koruna(data.kralPadl, data.kral) else 0
	local jehoTym = Boj.tymSoupere(patro, if koruna > 0 then koruna else nil) :: any
	local souboj: Souboj = {
		patro = patro,
		koruna = koruna,
		mujTym = mujTym,
		jehoTym = jehoTym,
		muj = 1,
		jeho = 1,
		ja = mujTym[1],
		souper = jehoTym[1],
		tahu = 0,
		priste = "zakladni",
		nabiji = 0,
	}
	if utoky then
		vybratPristi(souboj)
	end
	souboje[hrac] = souboj
	uklidit(hrac) -- podoby z minuleho souboje, ktery hrac nezavrel
	local zaznam: Podoby = { model = nil, souboj = souboj, konec = "" }
	podoby[hrac] = zaznam
	ukazat(hrac, zaznam)
	poslat(hrac, souboj, { udalost = "zacatek", chysta = if Utoky.najit(souboj.priste) then souboj.priste else nil })
end

-- Tah do areny: atributy modelu Fight, ze kterych klient udela pohyb a cisla
local function zapsatTah(hrac: Player, souboj: Souboj, zprava: { [string]: any })
	local zaznam = podoby[hrac]
	if not zaznam or zaznam.souboj ~= souboj then
		return
	end
	zaznam.konec = zprava.konec or ""
	souboj.tahu += 1
	ukazat(hrac, zaznam)
	local model = zaznam.model
	if model then
		zapsat(model, souboj, zprava)
	end
end

-- Souper padl: odmeny, zaznam postupu a posledni tah pro klienty
local function vyhrat(hrac: Player, data: Data.DataHrace, souboj: Souboj, zprava: { [string]: any })
	souboje[hrac] = nil
	local etapa = Boj.etapa(souboj.patro)
	local poprve = if etapa.kral then not data.kralPadl else etapa.patro > (data.dungeony[etapa.dungeon] or 0)
	local odmena = Boj.odmena(souboj.patro, poprve)
	-- Odveta krale: korunu a plnou odmenu da jen prvni vyhra v dane odvete
	local odveta = if not poprve and souboj.koruna == data.kral + 1 then Boj.odveta(souboj.koruna) else nil
	if odveta then
		odmena = odveta.zlato
	end
	Data.pridatZlato(hrac, odmena)
	zprava.konec = "vyhra"
	zprava.odmena = odmena
	if poprve then
		if etapa.kral then
			data.kralPadl = true
		else
			data.dungeony[etapa.dungeon] = etapa.patro
			zprava.klic = etapa.strazce
		end
		data.patro = Boj.vyhranych(data)
		local gemy = Boj.gemy(souboj.patro) -- gemy jsou vzacne: jen poprve
		if gemy > 0 then
			Data.pridatGemy(hrac, gemy)
			zprava.gemy = gemy
		end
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
	poslat(hrac, souboj, zprava)
	Tvorove.obnovit(hrac)
	zapsatTah(hrac, souboj, zprava)
end

-- Jedno kolo s naucenymi utoky (Shared.Utoky): hrac, souper, nakonec horeni obou
local function koloUtoku(hrac: Player, data: Data.DataHrace, souboj: Souboj, typ: string)
	local ja, souper = souboj.ja, souboj.souper -- kdo bojuje v tomhle kole; stridani meni jen souboj.ja a souboj.souper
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
	-- Znacky nad bojovniky po konci kola a zprava pro klienty
	local function konecKola()
		jevy.stavJa = { hori = souboj.ja.hori, stit = souboj.ja.stit, posila = souboj.ja.posila }
		jevy.stavSouper = { hori = souboj.souper.hori, stit = souboj.souper.stit, posila = souboj.souper.posila }
		zprava.chysta = if Utoky.najit(souboj.priste) then souboj.priste else nil
		poslat(hrac, souboj, zprava)
		zapsatTah(hrac, souboj, zprava)
	end
	-- Padl nekdo? Nastoupi dalsi a kolo konci, bez dalsiho je konec souboje
	local function padl(muj: boolean): boolean
		if (if muj then ja else souper).zivoty > 0 then
			return false
		end
		if not vystridat(souboj, zprava, muj) then
			if not muj then
				vyhrat(hrac, data, souboj, zprava)
				return true
			end
			souboje[hrac] = nil
			zprava.konec = "prohra"
		end
		konecKola()
		return true
	end
	if padl(false) then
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
		if padl(true) then
			return
		end
	end

	jevy.horiSouper = Utoky.horet(souper)
	if padl(false) then
		return
	end
	jevy.horiJa = Utoky.horet(ja)
	if not padl(true) then
		konecKola()
	end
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
		if vystridat(souboj, zprava, false) then
			poslat(hrac, souboj, zprava)
			zapsatTah(hrac, souboj, zprava)
		else
			vyhrat(hrac, data, souboj, zprava)
		end
		return
	end

	-- Souper vraci uder
	local jehoTyp = if nahoda:NextNumber() < 0.5 then "zakladni" else "element"
	local dostal, jehoNasobek = Boj.poskozeni(souboj.souper, souboj.ja, jehoTyp, nahoda:NextNumber(0.9, 1.1))
	souboj.ja.zivoty = math.max(0, souboj.ja.zivoty - dostal)
	zprava.dostal = dostal
	zprava.jehoTyp = jehoTyp
	zprava.jehoNasobek = jehoNasobek
	if souboj.ja.zivoty <= 0 and not vystridat(souboj, zprava, true) then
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
	Sit.zprava("Tym").OnServerEvent:Connect(vybratTym)
	Data.poNacteni(doplnitTym)
	Tvorove.pridatStavitele(function(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
		doplnitTym(ostrov.vlastnik, data)
	end)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		vzdat(hrac)
		znamyDo[hrac] = nil
	end)
end

return Souboje
