--!strict
-- Souboje (dny 14 az 18): tahovy souboj 1 na 1 proti pocitaci. Od 20. 12. (napad autora N6) jde
-- o pribeh: tri kapitoly se zkouskami a strazcem ostrova, na konci kral (etapy v Shared.Boj).
-- Cely souboj pocita server, klient jen posila, jaky utok chce.
-- Souboj je videt v arene (zadani autora 20. 12.): na pisku stoji podoba mazlicka a proti ni souper
-- z veze (model Fight v modelu Arena, stavi Shared.Arena.obsadit). Vidi je majitel i host. Kazdy tah
-- zapise server do atributu modelu a zvysi Tah; pohyb, cisla poskozeni a pruhy zivotu z nich dela
-- klient (Controllers/Zapas), takze za snimek nic po siti neleti. Podoby zmizi, az hrac souboj zavre
-- (SoubojKonec), zacne dalsi, nebo odejde. Skutecny mazlicek zustava ve svem vybehu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Souboje = {}

type Souboj = {
	patro: number,
	koruna: number, -- odveta krale: o kterou korunu se hraje (0 = bezny pribeh)
	ja: Boj.Bojovnik,
	souper: Boj.Bojovnik,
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
	if not data.arena then
		return -- bez postavene areny se nebojuje (zadani autora 20. 12., stavi se v Build)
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
					ja = Boj.bojovnik(druh, tvor.level),
					souper = Boj.souper(patro, if koruna > 0 then koruna else nil),
				}
				souboje[hrac] = souboj
				uklidit(hrac) -- podoby z minuleho souboje, ktery hrac nezavrel
				local zaznam: Podoby = { model = nil, souboj = souboj, konec = "" }
				podoby[hrac] = zaznam
				ukazat(hrac, zaznam)
				poslat(hrac, souboj, { udalost = "zacatek" })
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

local function utok(hrac: Player, typ: unknown)
	local data = Tvorove.prijmout(hrac)
	local souboj = souboje[hrac]
	if not data or not souboj or (typ ~= "zakladni" and typ ~= "element") then
		return
	end
	local zprava: { [string]: any } = { udalost = "tah", mujTyp = typ }

	local dal, nasobek = Boj.poskozeni(souboj.ja, souboj.souper, typ :: string, nahoda:NextNumber(0.9, 1.1))
	souboj.souper.zivoty = math.max(0, souboj.souper.zivoty - dal)
	zprava.dal = dal
	zprava.mujNasobek = nasobek

	if souboj.souper.zivoty <= 0 then
		-- Vyhra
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
		poslat(hrac, souboj, zprava)
		Tvorove.obnovit(hrac)
		zapsatTah(hrac, souboj, zprava)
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
