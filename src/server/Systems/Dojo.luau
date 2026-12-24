--!strict
-- Training Dojo (napad autora 24. 12., prototyp Config.PROTOTYP.UTOKY): postavi budovu na ostrove hrace
-- a uci mazlicky utoky. Koupi a presun dela Systems/Budovy (typ "dojo"), seznam a ceny jsou v Shared.Utoky.
--   Dojo(idMazlicka, idUtoku, idVymeneneho?)
--     neumi ho               -> nauci uroven 1 a da do slotu (s plnymi sloty misto idVymeneneho)
--     umi ho, neni ve slotu  -> da ho do slotu zdarma, uroven zustala
--     umi ho a je ve slotu   -> vylepsi o uroven
-- Zpatky posila (idMazlicka, idUtoku, uroven, "novy" | "slot" | "vys"), klient podle toho prehraje scenu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Dul = require(ReplicatedStorage.Shared.Dul)
local Model = require(ReplicatedStorage.Shared.Dojo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Staveniste = require(ReplicatedStorage.Shared.Staveniste)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Dojo = {}

-- Dil v brane, ke kteremu si klient majitele prida vyzvu Train. Je tu az v hotovem doju: na stavenisti se neuci.
local function dvere(model: Instance, misto: CFrame)
	if model:FindFirstChild(Model.DVERE) then
		return
	end
	local dil = Instance.new("Part")
	dil.Name = Model.DVERE
	dil.Size = Vector3.new(4, 4, 1)
	dil.CFrame = misto * CFrame.new(0, 2.5, -Model.STRANA / 2 + 1.5) -- v brane: vyzva plati i uvnitr na zinence
	dil.Transparency = 1
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanTouch = false
	dil.CanQuery = false
	dil.Parent = model
end

-- Model v obsahu ostrova. Stavi se znovu jen po stavbe nebo presunu (atribut Misto), stejne jako arena.
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local stare = ostrov.obsah:FindFirstChild(Model.JMENO)
	local kde = data.dojo
	local klic = if kde then `{kde.o}:{kde.x}:{kde.z}:{Stavby.otoceni(kde.r)}` else ""
	local model: Instance? = if stare and stare:GetAttribute("Misto") == klic then stare else nil
	if stare and not model then
		stare:Destroy()
	end
	if not kde then
		return
	end
	local misto = Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r)
	local stoji: Instance = model or Model.postavit(ostrov.obsah, misto)
	stoji:SetAttribute("Misto", klic)
	Staveniste.oznacit(stoji, kde.stavi)
	if Stavenist.slouzi(kde) then
		dvere(stoji, misto)
	end
end

local function uceni(hrac: Player, idTvora: unknown, idUtoku: unknown, vymenit: unknown)
	local data = Tvorove.prijmout(hrac)
	local utok = Utoky.kNauceni(idUtoku)
	if not data or not Stavenist.slouzi(data.dojo) or not utok or typeof(idTvora) ~= "number" then
		return
	end
	local tvor: Data.Tvor? = nil
	for _, t in data.tvorove do
		if t.id == idTvora then
			tvor = t
			break
		end
	end
	local druh = if tvor then Druhy.najit(tvor.druh) else nil
	if not tvor or not druh or not Utoky.umiSeNaucit(utok, druh) then
		return
	end
	local umi: { [string]: number } = tvor.utoky or {}
	local sloty: { string } = tvor.sloty or {}
	local uroven = umi[utok.id] or 0
	local veSlotu = table.find(sloty, utok.id) ~= nil

	-- Kam utok prijde: volny slot, nebo misto vymeneneho. Zkontroluje se driv, nez hrac zaplati.
	local misto = #sloty + 1
	if not veSlotu and misto > Utoky.SLOTU then
		local vybrany = if typeof(vymenit) == "string" then table.find(sloty, vymenit) else nil
		if not vybrany then
			return
		end
		misto = vybrany
	end

	local co = "slot"
	if uroven == 0 or veSlotu then
		local cena = Utoky.cena(utok, uroven + 1)
		if not cena or tvor.level < cena.level or data.zlato < cena.zlato or data.jidlo < cena.jidlo or data.gemy < cena.gemy then
			return
		end
		if cena.gemy > 0 and not Dul.otevreno(data.zony) then
			return
		end
		if not Data.pridatZlato(hrac, -cena.zlato) then
			return
		end
		data.jidlo -= cena.jidlo
		if cena.gemy > 0 then
			Data.pridatGemy(hrac, -cena.gemy)
		end
		co = if uroven == 0 then "novy" else "vys"
		uroven += 1
		umi[utok.id] = uroven
	end
	if not veSlotu then
		sloty[misto] = utok.id
	end
	tvor.utoky = umi
	tvor.sloty = sloty
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
	Sit.zprava("Dojo"):FireClient(hrac, tvor.id, utok.id, uroven, co)
end

-- Jen Studio (zkusebni nabidka): dojo na volnem miste a zlato, jidlo a gemy na uceni
function Dojo.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	if not RunService:IsStudio() or not Utoky.zapnuto() or not data then
		return
	end
	if not data.dojo then
		data.dojo = Stavby.mistoBudovy(data :: any, "dojo")
		if data.dojo then
			Stavby.uvolnitZony(data :: any)
		else
			warn("[Dojo] na ostrove neni volne misto")
		end
	elseif data.dojo.stavi then
		data.dojo.stavi = nil -- zkouska doja na nic neceka
	end
	Data.pridatZlato(hrac, 5000)
	Data.pridatGemy(hrac, 20)
	data.jidlo += 3000
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

function Dojo.start()
	assert(Stavby.DOJO == Model.STRANA, "Stavby.DOJO musi byt stejne jako Dojo.STRANA")
	assert(Config.BUDOVY.DOJO >= 0, "Config.BUDOVY.DOJO musi byt cena")
	if not Utoky.zapnuto() then
		return
	end
	Tvorove.pridatStavitele(postavit)
	Sit.zprava("Dojo").OnServerEvent:Connect(uceni)
end

return Dojo
