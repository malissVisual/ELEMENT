--!strict
-- Hlazeni a prani mazlicku (prototyp, Config.PROTOTYP.PRANI): server rozhoduje, kdy ma ktery mazlicek prani,
-- jestli bylo splnene, a o odmene. Vsechno drzi jen v pameti. Bubliny a pohyb kresli Controllers/Prani.
--   pohladit  zprava Prani od majitele        svacina  bezne krmeni (Tvorove.poNakrmeni)
--   beh       skutecne usla draha u ohradky   trik     trik partaka (Partak.poTriku)
-- Zpravy klientum: { akce = "hladi", kdo, majitel, tvor, zlato? } a
--                  { akce = "splneno", majitel, tvor, druh, xp, zlato }
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Pravidla = require(ReplicatedStorage.Shared.Prani)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Brzda = require(script.Parent.Parent.Brzda)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Partak = require(script.Parent.Partak)
local Tvorove = require(script.Parent.Tvorove)

local Prani = {}

type Prosba = { tvor: number, druh: Pravidla.DruhPrani, konec: number, draha: number, dilek: number, partak: boolean }

local VODOROVNE = Vector3.new(1, 0, 1)
local NEJRYCHLEJI = 34 -- studu za sekundu; vic je teleport, ne beh
local OKOLO = 13 -- jak daleko od plochy vybehu se beh a hlazeni jeste pocita

local nahoda = Random.new()
local smiHladit = Brzda.nova(4, 0.5) -- i pokusy, ktere neprojdou (daleko, cizi id); samotne hlazeni hlida MEZI_HLAZENIM
local prosby: { [Player]: Prosba } = {}
local dalsi: { [Player]: number } = {} -- kdy smi prijit dalsi prani
local kdeByl: { [Player]: Vector3 } = {}
local hladil: { [Player]: number } = {}
local xpKdy: { [Player]: number } = {}
local navstevy: { [string]: number } = {} -- "host:majitel" = kdy naposled dostali zlato

local function najitTvora(data: Data.DataHrace, id: number): Data.Tvor?
	for _, tvor in data.tvorove do
		if tvor.id == id then
			return tvor
		end
	end
	return nil
end

local function jePartak(data: Data.DataHrace, tvor: Data.Tvor): boolean
	return Config.PROTOTYP.PARTAK and tvor.id == data.partak
end

local function poloha(hrac: Player): Vector3?
	local postava = hrac.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	return if postava and clovek and clovek.Health > 0 then postava:GetPivot().Position else nil
end

-- Podlaha vybehu, kde mazlicek bydli, a polovina plochy, po ktere chodi
local function vybeh(majitel: Player, tvor: Data.Tvor): (CFrame?, number)
	local ostrov = Ostrovy.ostrovHrace(majitel)
	local slozka = if ostrov and ostrov.platny then ostrov.obsah:FindFirstChild("Habitat_" .. tvor.domov) else nil
	local podlaha = slozka and slozka:GetAttribute("Podlaha")
	local pul = slozka and slozka:GetAttribute("Vybeh")
	if typeof(podlaha) == "CFrame" and typeof(pul) == "number" then
		return podlaha, pul
	end
	return nil, 0
end

-- Stoji `kdo` u mazlicka? Presnou polohu mazlicka zna jen klient, server proto hlida ohradku nebo majitele.
local function uMazlicka(kdo: Player, majitel: Player, data: Data.DataHrace, tvor: Data.Tvor): boolean
	local kde = poloha(kdo)
	if not kde then
		return false
	end
	if jePartak(data, tvor) then
		local pan = poloha(majitel)
		return pan ~= nil and (pan - kde).Magnitude < Pravidla.DOSAH + 10
	end
	local podlaha, pul = vybeh(majitel, tvor)
	if not podlaha then
		return false
	end
	local m = podlaha:PointToObjectSpace(kde)
	return math.abs(m.X) < pul + OKOLO and math.abs(m.Z) < pul + OKOLO and math.abs(m.Y) < 14
end

local function zverejnit(hrac: Player)
	local p = prosby[hrac]
	hrac:SetAttribute("Prani", if p then Pravidla.zapsat(p.tvor, p.druh, p.dilek) else nil)
end

local function zrusit(hrac: Player)
	if prosby[hrac] then
		prosby[hrac] = nil
		zverejnit(hrac)
	end
	dalsi[hrac] = os.clock() + nahoda:NextNumber(Pravidla.DALSI.Min, Pravidla.DALSI.Max)
end

-- Da mazlickovi XP a majiteli zlato. Vraci skutecne XP (na nejvyssi urovni zadne).
local function odmenit(hrac: Player, data: Data.DataHrace, tvor: Data.Tvor, xp: number, zlato: number): number
	local pred = tvor.level
	local zisk = if pred < Config.TVOROVE.MAX_LEVEL then Pravidla.xp(xp, pred) else 0
	if zlato > 0 then
		Data.pridatZlato(hrac, zlato)
	end
	if zisk > 0 then
		Tvorove.pridatXp(data, tvor, zisk)
		if tvor.level > pred and not jePartak(data, tvor) then
			Tvorove.ukazatKrmeni(hrac, tvor, pred) -- povyseni a dorustani ve vybehu ma svou scenu
		end
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
	return zisk
end

local function splnit(hrac: Player, druh: Pravidla.DruhPrani, id: number): boolean
	local p = prosby[hrac]
	local data = Data.data(hrac)
	local tvor = data and najitTvora(data, id)
	if not p or p.druh ~= druh or p.tvor ~= id or not data or not tvor then
		return false
	end
	zrusit(hrac)
	local zlato = Pravidla.zlato(Tvorove.prijemZaMinutu(data))
	local xp = odmenit(hrac, data, tvor, Pravidla.XP, zlato)
	Sit.zprava("Prani"):FireAllClients({ akce = "splneno", majitel = hrac.UserId, tvor = id, druh = druh, xp = xp, zlato = zlato })
	return true
end

local function muze(data: Data.DataHrace, tvor: Data.Tvor, druh: Pravidla.DruhPrani): boolean
	if druh == "svacina" then
		return tvor.level < Config.TVOROVE.MAX_LEVEL and data.jidlo > 0
	elseif druh == "trik" then
		return jePartak(data, tvor)
	end
	return true
end

-- Mazlicci, ktere ma hrac pobliz. Partak je v seznamu trikrat: je s hracem porad, at ma prani casteji.
local function pobliz(hrac: Player, data: Data.DataHrace, dohled: number): { Data.Tvor }
	local seznam: { Data.Tvor } = {}
	local kde = poloha(hrac)
	if not kde then
		return seznam
	end
	for _, tvor in data.tvorove do
		if jePartak(data, tvor) then
			for _ = 1, 3 do
				table.insert(seznam, tvor)
			end
		elseif tvor.domov > 0 then
			local podlaha = vybeh(hrac, tvor)
			if podlaha and (podlaha.Position - kde).Magnitude < dohled then
				table.insert(seznam, tvor)
			end
		end
	end
	return seznam
end

local function poprosit(hrac: Player, data: Data.DataHrace, tvor: Data.Tvor, druh: Pravidla.DruhPrani)
	prosby[hrac] = {
		tvor = tvor.id, druh = druh, konec = os.clock() + Pravidla.TRVA, draha = 0, dilek = 0, partak = jePartak(data, tvor),
	}
	zverejnit(hrac)
end

local function novePrani(hrac: Player, data: Data.DataHrace)
	local seznam = pobliz(hrac, data, Pravidla.DOHLED)
	if #seznam == 0 then
		dalsi[hrac] = os.clock() + 5 -- zatim u zadneho neni
		return
	end
	local tvor = seznam[nahoda:NextInteger(1, #seznam)]
	local druhy: { Pravidla.DruhPrani } = {}
	for _, druh in Pravidla.DRUHY do
		if muze(data, tvor, druh) then
			table.insert(druhy, druh)
		end
	end
	poprosit(hrac, data, tvor, druhy[nahoda:NextInteger(1, #druhy)])
end

-- Beh: pocita se draha, kterou hrac opravdu usel vedle ohradky (nebo kdekoli, kdyz je s nim partak)
local function pribehnout(hrac: Player, p: Prosba, data: Data.DataHrace, tvor: Data.Tvor, draha: number)
	if not p.partak and not uMazlicka(hrac, hrac, data, tvor) then
		return
	end
	local cil = if p.partak then Pravidla.BEH_PARTAK else Pravidla.BEH_VYBEH
	p.draha += draha
	if p.draha >= cil then
		splnit(hrac, "beh", tvor.id)
		return
	end
	local dilek = math.floor(p.draha / cil * Pravidla.DILKU)
	if dilek ~= p.dilek then
		p.dilek = dilek
		zverejnit(hrac)
	end
end

local function tik(hrac: Player, dt: number)
	local ted = os.clock()
	local kde = poloha(hrac)
	local minule = kdeByl[hrac]
	kdeByl[hrac] = kde :: any
	local data = Data.data(hrac)
	if not data or not data.startHotov or #data.tvorove == 0 then
		if prosby[hrac] then
			zrusit(hrac)
		end
		return
	end
	local p = prosby[hrac]
	if p then
		local tvor = najitTvora(data, p.tvor)
		if not tvor or ted > p.konec or p.partak ~= jePartak(data, tvor) or not muze(data, tvor, p.druh) then
			zrusit(hrac)
		elseif p.druh == "beh" and kde and minule then
			local draha = ((kde - minule) * VODOROVNE).Magnitude
			if draha > 1 and draha < NEJRYCHLEJI * dt then
				pribehnout(hrac, p, data, tvor, draha)
			end
		end
		return
	end
	local kdy = dalsi[hrac]
	if not kdy then
		dalsi[hrac] = ted + nahoda:NextNumber(Pravidla.PRVNI.Min, Pravidla.PRVNI.Max)
	elseif ted >= kdy and hrac:GetAttribute("OnCourse") ~= true then
		novePrani(hrac, data)
	end
end

local function pohladit(kdo: Player, majitelId: unknown, id: unknown)
	if typeof(id) ~= "number" or not smiHladit(kdo) then
		return
	end
	local ted = os.clock()
	if ted - (hladil[kdo] or 0) < Pravidla.MEZI_HLAZENIM - 0.2 then
		return
	end
	local majitel = Brzda.hrac(majitelId)
	local data = majitel and Data.data(majitel)
	local tvor = data and najitTvora(data, id)
	if not majitel or not data or not tvor or not uMazlicka(kdo, majitel, data, tvor) then
		return
	end
	hladil[kdo] = ted
	local zlato = 0
	if kdo ~= majitel then
		local dvojice = `{kdo.UserId}:{majitel.UserId}`
		if Data.data(kdo) and ted - (navstevy[dvojice] or -Pravidla.NAVSTEVA_ODSTUP) >= Pravidla.NAVSTEVA_ODSTUP then
			navstevy[dvojice] = ted
			zlato = Pravidla.ZLATO_NAVSTEVA
			for _, komu in { kdo, majitel } do
				Data.pridatZlato(komu, zlato)
				Data.zmeneno(komu)
			end
		end
	end
	Sit.zprava("Prani"):FireAllClients({ akce = "hladi", kdo = kdo.UserId, majitel = majitel.UserId, tvor = id, zlato = zlato })
	if kdo == majitel and not splnit(kdo, "pohladit", id) and ted - (xpKdy[kdo] or -Pravidla.XP_ODSTUP) >= Pravidla.XP_ODSTUP
		and tvor.level < Config.TVOROVE.MAX_LEVEL then
		xpKdy[kdo] = ted
		odmenit(kdo, data, tvor, Pravidla.XP_HLAZENI, 0)
	end
end

-- Zkusebni nabidka (Systems/Zkouska): kazde stisknuti da dalsi druh prani nejblizsim mazlickum
local zkousek = 0
function Prani.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	local kde = poloha(hrac)
	if not data or not kde or not Config.PROTOTYP.PRANI then
		return
	end
	data.jidlo = math.max(data.jidlo, 200)
	for _ = 1, #Pravidla.DRUHY do
		zkousek += 1
		local druh = Pravidla.DRUHY[(zkousek - 1) % #Pravidla.DRUHY + 1]
		local nej: Data.Tvor? = nil
		local nejdal = math.huge
		for _, tvor in pobliz(hrac, data, 400) do
			if muze(data, tvor, druh) then
				local podlaha = if jePartak(data, tvor) then nil else vybeh(hrac, tvor)
				local dal = if podlaha then (podlaha.Position - kde).Magnitude else 12
				if dal < nejdal then
					nej, nejdal = tvor, dal
				end
			end
		end
		if nej then
			poprosit(hrac, data, nej, druh)
			return
		end
	end
	warn("[Prani] Hrac nema zadneho mazlicka s domovem")
end

function Prani.start()
	if not Config.PROTOTYP.PRANI then
		return
	end
	Sit.zprava("Prani").OnServerEvent:Connect(pohladit)
	Tvorove.poNakrmeni(function(hrac: Player, id: number)
		splnit(hrac, "svacina", id)
	end)
	Partak.poTriku(function(hrac: Player)
		local data = Data.data(hrac)
		if data then
			splnit(hrac, "trik", data.partak)
		end
	end)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		prosby[hrac] = nil
		dalsi[hrac] = nil
		kdeByl[hrac] = nil
		hladil[hrac] = nil
		xpKdy[hrac] = nil
		local ted = os.clock()
		for dvojice, kdy in navstevy do
			if ted - kdy >= Pravidla.NAVSTEVA_ODSTUP then
				navstevy[dvojice] = nil
			end
		end
	end)
	local minule = os.clock()
	while true do
		task.wait(1)
		local ted = os.clock()
		for _, hrac in Players:GetPlayers() do
			tik(hrac, ted - minule)
		end
		minule = ted
	end
end

return Prani
