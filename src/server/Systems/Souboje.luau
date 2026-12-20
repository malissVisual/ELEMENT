--!strict
-- Souboje (dny 14 az 18): vez s 10 patry a bossem, tahovy souboj 1 na 1 proti pocitaci.
-- Cely souboj pocita server, klient jen posila, jaky utok chce.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Data = require(script.Parent.Data)
local Tvorove = require(script.Parent.Tvorove)

local Souboje = {}

type Souboj = {
	patro: number,
	ja: Boj.Bojovnik,
	souper: Boj.Bojovnik,
}

local souboje: { [Player]: Souboj } = {}
local nahoda = Random.new()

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
				local souboj: Souboj = {
					patro = patro,
					ja = Boj.bojovnik(druh, tvor.level),
					souper = Boj.souper(patro),
				}
				souboje[hrac] = souboj
				poslat(hrac, souboj, { udalost = "zacatek" })
			end
			return
		end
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
		if not poprve then
			odmena = math.floor(odmena / 4) -- opakovana vyhra dava min
		end
		Data.pridatZlato(hrac, odmena)
		zprava.konec = "vyhra"
		zprava.odmena = odmena
		if poprve then
			data.patro = souboj.patro
			-- Gemy jsou vzacne: jen za patro porazene poprve
			local gemy = if souboj.patro == Boj.POCET_PATER then Config.GEMY.ZA_BOSSE else Config.GEMY.ZA_PATRO
			Data.pridatGemy(hrac, gemy)
			zprava.gemy = gemy
			-- Za kazde treti patro a za bosse vajicko zdarma (kdyz je v lihni misto)
			if souboj.patro % 3 == 0 or souboj.patro == Boj.POCET_PATER then
				local zakladni = { "ohnivy", "vodni", "zemni", "vzdusny" }
				local druh = Druhy.najit(zakladni[nahoda:NextInteger(1, #zakladni)]) :: Druhy.Druh
				if Tvorove.datVejce(hrac, data, druh, true) then
					zprava.vejce = druh.jmeno
				end
			end
		end
		Data.zmeneno(hrac)
		poslat(hrac, souboj, zprava)
		Tvorove.obnovit(hrac)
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
end

local function vzdat(hrac: Player)
	souboje[hrac] = nil
end

function Souboje.start()
	Sit.zprava("SoubojStart").OnServerEvent:Connect(zacit)
	Sit.zprava("SoubojUtok").OnServerEvent:Connect(utok)
	Sit.zprava("SoubojKonec").OnServerEvent:Connect(vzdat)
	Players.PlayerRemoving:Connect(vzdat)
end

return Souboje
