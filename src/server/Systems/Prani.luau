--!strict
-- Hlazeni a prani mazlicku (prototyp, Config.PROTOTYP.PRANI): server rozhoduje, kdy ma ktery mazlicek prani,
-- jestli bylo splnene, a o odmene. Vsechno drzi jen v pameti. Bubliny a pohyb kresli Controllers/Prani.
--   pohladit  zprava Prani od majitele        svacina  zprava Prani, ubere svacinu ze stanku u mola
--   vzit      hrac si ho vzal s sebou (Partak.poVolbe)   trik   trik partaka (Partak.poTriku)
-- Zpravy klientum: { akce = "hladi", kdo, majitel, tvor, zlato? } a
--                  { akce = "splneno", majitel, tvor, druh, jidlo, zlato }
-- Jen kupujicimu:  { akce = "koupeno" | "plno" | "malo", majitel, misto, chybi? } stanek (Shared.Stanek)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Pravidla = require(ReplicatedStorage.Shared.Prani)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stanek = require(ReplicatedStorage.Shared.Stanek)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Brzda = require(script.Parent.Parent.Brzda)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Partak = require(script.Parent.Partak)
local Tvorove = require(script.Parent.Tvorove)

local Prani = {}

type Prosba = { tvor: number, druh: Pravidla.DruhPrani, konec: number, partak: boolean }

local OKOLO = 13 -- jak daleko od plochy vybehu se hlazeni jeste pocita

local nahoda = Random.new()
local smiHladit = Brzda.nova(4, 0.5) -- i pokusy, ktere neprojdou (daleko, cizi id); samotne hlazeni hlida MEZI_HLAZENIM
local prosby: { [Player]: Prosba } = {}
local dalsi: { [Player]: number } = {} -- kdy smi prijit dalsi prani
local hladil: { [Player]: number } = {}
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
	hrac:SetAttribute("Prani", if p then Pravidla.zapsat(p.tvor, p.druh) else nil)
end

local function zrusit(hrac: Player)
	if prosby[hrac] then
		prosby[hrac] = nil
		zverejnit(hrac)
	end
	dalsi[hrac] = os.clock() + nahoda:NextNumber(Pravidla.DALSI.Min, Pravidla.DALSI.Max)
end

local function splnit(hrac: Player, druh: Pravidla.DruhPrani, id: number): boolean
	local p = prosby[hrac]
	local data = Data.data(hrac)
	local tvor = data and najitTvora(data, id)
	if not p or p.druh ~= druh or p.tvor ~= id or not data or not tvor then
		return false
	end
	zrusit(hrac)
	local zlato = Pravidla.odmena(druh, Tvorove.prijemZaMinutu(data))
	Data.pridatZlato(hrac, zlato)
	data.jidlo += Pravidla.JIDLO
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
	Sit.zprava("Prani"):FireAllClients({ akce = "splneno", majitel = hrac.UserId, tvor = id, druh = druh, jidlo = Pravidla.JIDLO, zlato = zlato })
	return true
end

local function muze(data: Data.DataHrace, tvor: Data.Tvor, druh: Pravidla.DruhPrani): boolean
	if druh == "svacina" then
		-- Bez svaciny a bez zlata na ni by prani neslo splnit
		return data.svaciny > 0 or data.zlato >= Pravidla.cenaSvaciny(Tvorove.prijemZaMinutu(data))
	elseif druh == "trik" then
		return jePartak(data, tvor)
	elseif druh == "vzit" then
		return Config.PROTOTYP.PARTAK and not jePartak(data, tvor)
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
		tvor = tvor.id, druh = druh, konec = os.clock() + (if druh == "svacina" then Pravidla.TRVA_SVACINA else Pravidla.TRVA), partak = jePartak(data, tvor),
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

local function tik(hrac: Player)
	local ted = os.clock()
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
	if kdo == majitel then
		splnit(kdo, "pohladit", id)
	end
end

-- Hrac dal mazlickovi svacinu, o kterou si rekl. Bez prani se svacina neubere.
local function datSvacinu(hrac: Player, id: unknown)
	local data = Data.data(hrac)
	local p = prosby[hrac]
	if typeof(id) ~= "number" or not smiHladit(hrac) or not data or not p or p.druh ~= "svacina" or p.tvor ~= id then
		return
	end
	local tvor = najitTvora(data, id)
	if tvor and uMazlicka(hrac, hrac, data, tvor) and Data.pridatSvaciny(hrac, -1) then
		splnit(hrac, "svacina", id)
	end
end

-- Stanek: vyzva ukazuje cenu a zasobu. Plati se cena, kterou hrac na vyzve prave vidi (atribut Cena).
local function popsatStanek(model: Instance, data: Data.DataHrace)
	local vyzva = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if vyzva then
		local cena = Pravidla.cenaSvaciny(Tvorove.prijemZaMinutu(data))
		model:SetAttribute("Cena", cena)
		vyzva.ActionText = if data.svaciny >= Pravidla.SVACIN then Texty.PRANI.plno else Texty.PRANI.koupit(cena)
		vyzva.ObjectText = Texty.PRANI.stanek(data.svaciny, Pravidla.SVACIN)
	end
end

local function koupit(hrac: Player, model: Model, ostrov: Ostrovy.Ostrov)
	local data = Data.data(hrac)
	local cena = model:GetAttribute("Cena")
	if not data or typeof(cena) ~= "number" then
		return
	end
	local z: { [string]: any } = { akce = "koupeno", majitel = hrac.UserId, misto = (Stanek.misto(ostrov.povrch) * CFrame.new(0, 2.6, -2.6)).Position }
	if data.svaciny >= Pravidla.SVACIN then
		z.akce = "plno"
	elseif Data.pridatZlato(hrac, -cena) then
		Data.pridatSvaciny(hrac, 1)
	else
		z.akce, z.chybi = "malo", cena - data.zlato
	end
	popsatStanek(model, data)
	Sit.zprava("Prani"):FireClient(hrac, z)
end

local function postavitStanek(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local stary = ostrov.obsah:FindFirstChild("SnackStand")
	if stary then
		popsatStanek(stary, data)
		return
	end
	local hrac = ostrov.vlastnik
	local model = Stanek.postavit(Stanek.misto(ostrov.povrch))
	popsatStanek(model, data)
	local vyzva = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if vyzva then
		vyzva:SetAttribute("Majitel", hrac.UserId)
		vyzva:AddTag("OwnerPrompt") -- hostovi se vyzva schova (Controllers/Naradi)
		vyzva.Triggered:Connect(function(kdo: Player)
			if kdo == hrac then
				koupit(hrac, model, ostrov)
			end
		end)
	end
	model.Parent = ostrov.obsah
end

-- Zkusebni nabidka (Systems/Zkouska): kazde stisknuti da dalsi druh prani nejblizsim mazlickum
local zkousek = 0
function Prani.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	local kde = poloha(hrac)
	if not data or not kde or not Config.PROTOTYP.PRANI then
		return
	end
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
	Sit.zprava("Prani").OnServerEvent:Connect(function(kdo: Player, majitelId: unknown, id: unknown, co: unknown)
		if co == "svacina" then
			datSvacinu(kdo, id)
		else
			pohladit(kdo, majitelId, id)
		end
	end)
	Tvorove.pridatStavitele(postavitStanek)
	Partak.poVolbe(function(hrac: Player, id: number)
		splnit(hrac, "vzit", id)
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
		hladil[hrac] = nil
		local ted = os.clock()
		for dvojice, kdy in navstevy do
			if ted - kdy >= Pravidla.NAVSTEVA_ODSTUP then
				navstevy[dvojice] = nil
			end
		end
	end)
	while true do
		task.wait(1)
		for _, hrac in Players:GetPlayers() do
			tik(hrac)
		end
	end
end

return Prani
