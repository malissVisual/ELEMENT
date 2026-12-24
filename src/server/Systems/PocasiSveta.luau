--!strict
-- Pocasi celeho sveta (prototyp, rozvrh v Shared.Pocasi). Server pocita ucinky:
--   Golden Hour    nasobek vydelku je primo v Tvorove (Pocasi.nasobekZlata), tady se jen posle novy stav
--   Growth Spurt   rostoucim plodinam ubyva cas navic
--   Shooting Stars hvezdy padaji na ostrovy hracu, kazdy hrac si kazdou smi vzit jednou
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pocasi = require(ReplicatedStorage.Shared.Pocasi)
local Poklady = require(ReplicatedStorage.Shared.Poklady)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local PocasiSveta = {}
local nahoda = Random.new()

local VLNA = 9 -- sekund mezi hvezdami na jednom ostrove
local PAD = 2.2 -- jak dlouho hvezda leti (kresli klient)
local LEZI = 50 -- sekund lezi na zemi
local ZALIT = 3 -- jak casto se plodinam ubira cas
-- Rust ve svete ukazuje Farma sama (prerust po 3 s), odpocet v okne se proto srovna jen jednou za tolik sekund
-- a staci na to poslat stav (Tvorove.poslatStav). Cely ostrov se obnovi, jen kdyz neco dozraje.
local STAV_PO = 12

type Hvezda = { dil: Part, dopad: number, vzali: { [number]: boolean } }
type Sbirka = { kolik: number, gem: boolean }
local hvezdy: { [number]: Hvezda } = {}
-- Podle UserId, ne podle Player: kdo se behem udalosti vrati na server, nesmi stejne hvezdy sebrat znovu.
-- Vsechno se maze se zmenou udalosti.
local sbirky: { [number]: Sbirka } = {}
local dalsiId = 0

local dluzi: { [Player]: number } = {} -- komu ubyl cas a od kdy o tom jeho klient nevi

local function srovnat(hrac: Player, dozralo: boolean)
	dluzi[hrac] = nil
	if hrac.Parent ~= Players or not Data.data(hrac) then
		return
	elseif dozralo then
		Tvorove.obnovit(hrac)
	else
		Tvorove.poslatStav(hrac)
	end
end

-- Zmena udalosti: Golden Hour meni vydelek (jen tomu, komu nejaky mazlicek vydelava), po desti se srovna zbytek dluhu
local function poZmene(zlato: boolean)
	for _, hrac in Players:GetPlayers() do
		local data = Data.data(hrac)
		if dluzi[hrac] or (zlato and data and Poklady.prijem(data.tvorove) > 0) then
			srovnat(hrac, false)
		end
	end
	table.clear(dluzi)
end

local function zalit(sekund: number)
	local ted, hodiny = os.time(), os.clock()
	for _, hrac in Players:GetPlayers() do
		local data = Data.data(hrac)
		local zmena, dozralo = false, false
		if data then
			for i, pole in data.farma do
				-- Na farme, kde pracuje stavebnik, plodina ceka (Budovy.zavritFarmu)
				if pole.plodina ~= "" and pole.hotovo > ted and Stavenist.otevrena(data.zahony[i]) then
					pole.hotovo = math.max(ted, pole.hotovo - sekund * (Pocasi.RUST - 1))
					zmena = true
					dozralo = dozralo or pole.hotovo <= ted
				end
			end
		end
		if zmena then
			Data.zmeneno(hrac)
			dluzi[hrac] = dluzi[hrac] or hodiny
		end
		local od = dluzi[hrac]
		if od and (dozralo or not zmena or hodiny - od >= STAV_PO) then
			srovnat(hrac, dozralo)
		end
	end
end

-- Volne misto na trave vlastni zeme nebo na plazi domovskeho ostrova
-- Pudorys budov (arena, chovna, dojo) vynecha i s okrajem: sloup svetla by jinak stal v zaberu souboje.
local OD_BUDOVY = 4
local function uBudovy(data: Data.DataHrace, x: number, z: number): boolean
	for typ, m in { arena = data.arena, chovna = data.chovna, dojo = Stavby.dojo(data :: any) } :: { [string]: Stavby.Misto } do
		local pul = Stavby.strana(typ) / 2 + OD_BUDOVY
		if m.o == 1 and math.abs(x - m.x) < pul and math.abs(z - m.z) < pul then
			return true
		end
	end
	return false
end

local function mistoHvezdy(ostrov: Ostrovy.Ostrov, data: Data.DataHrace): Vector3?
	local paprsek = RaycastParams.new()
	paprsek.RespectCanCollide = true
	local telo = OverlapParams.new()
	telo.RespectCanCollide = true
	for _ = 1, 14 do
		local uhel, r = nahoda:NextNumber(0, 2 * math.pi), math.sqrt(nahoda:NextNumber()) * Obrys.S_PLAZI
		local x, z = math.sin(uhel) * r, math.cos(uhel) * r
		local trava = Obrys.uvnitr(1, x, z, 1)
		if (trava and not Zony.koupena(data.zony, Zony.zonaMista(1, x, z))) or uBudovy(data, x, z) or r > Obrys.breh(1, x, z) - 2 then
			continue
		end
		local ceka = (ostrov.povrch * CFrame.new(x, if trava then Obrys.vyska(1, x, z) else -1, z)).Position
		local zem = workspace:Raycast(ceka + Vector3.new(0, 40, 0), Vector3.new(0, -45, 0), paprsek)
		-- Strecha, koruna stromu nebo voda lezi v jine vysce nez zem, ktera tu ma byt
		if zem and zem.Material ~= Enum.Material.Water and math.abs(zem.Position.Y - ceka.Y) < 0.8 and #workspace:GetPartBoundsInBox(CFrame.new(zem.Position + Vector3.new(0, 3.5, 0)), Vector3.new(4, 5, 4), telo) == 0 then
			return zem.Position
		end
	end
	return nil
end

local function shodit(slozka: Folder)
	for _, hrac in Players:GetPlayers() do
		local data, ostrov = Data.data(hrac), Ostrovy.ostrovHrace(hrac)
		local misto = if data and ostrov and ostrov.platny then mistoHvezdy(ostrov, data) else nil
		if misto then
			dalsiId += 1
			local dopad = workspace:GetServerTimeNow() + PAD
			local dil = Instance.new("Part")
			dil.Name = tostring(dalsiId)
			dil.Anchored, dil.CanCollide, dil.CanQuery, dil.CanTouch = true, false, false, false
			dil.Transparency = 1
			dil.Size = Vector3.one
			dil.Position = misto
			dil:SetAttribute("Dopad", dopad)
			dil.Parent = slozka
			hvezdy[dalsiId] = { dil = dil, dopad = dopad, vzali = {} }
		end
	end
end

local function sebrat()
	local ted = workspace:GetServerTimeNow()
	for id, h in hvezdy do
		if ted > h.dopad + LEZI then
			h.dil:Destroy()
			hvezdy[id] = nil
			continue
		elseif ted < h.dopad then
			continue
		end
		for _, hrac in Players:GetPlayers() do
			local data, postava = Data.data(hrac), hrac.Character
			local s = sbirky[hrac.UserId] or { kolik = 0, gem = false }
			if not data or not postava or h.vzali[hrac.UserId] or s.kolik >= Pocasi.HVEZD then
				continue
			end
			local od = postava:GetPivot().Position - h.dil.Position
			if math.abs(od.Y) > 9 or (od * Vector3.new(1, 0, 1)).Magnitude > Pocasi.DOSAH_HVEZDY then
				continue
			end
			h.vzali[hrac.UserId] = true
			s.kolik += 1
			sbirky[hrac.UserId] = s
			local zlato = math.clamp(math.floor(5 + Poklady.prijem(data.tvorove) * 0.2), 5, 400)
			-- Nejvys jeden gem za udalost
			local gem = not s.gem and nahoda:NextNumber() < 0.15
			Data.pridatZlato(hrac, zlato)
			if gem then
				s.gem = true
				Data.pridatGemy(hrac, 1)
				Tvorove.obnovit(hrac)
			end
			Sit.zprava("Hvezda"):FireClient(hrac, { id = id, misto = h.dil.Position, zlato = zlato, gemy = if gem then 1 else 0, kolik = s.kolik })
		end
	end
end

function PocasiSveta.start()
	if not Config.PROTOTYP.POCASI then
		return
	end
	local slozka = Instance.new("Folder")
	slozka.Name = Pocasi.SLOZKA
	slozka.Parent = workspace
	local minule = ""
	local odVlny, odZaliti = 0, os.clock()
	while true do
		local s = Pocasi.stav(os.time())
		local klic = if s then `{s.druh}{s.index}` else ""
		if klic ~= minule then
			local zlato = string.sub(minule, 1, 6) == "golden" or string.sub(klic, 1, 6) == "golden"
			minule = klic
			slozka:ClearAllChildren()
			table.clear(hvezdy)
			table.clear(sbirky)
			odVlny, odZaliti = 0, os.clock()
			poZmene(zlato)
		end
		local ted = os.clock()
		if s and s.druh == "rainbow" and ted - odZaliti >= ZALIT then
			odZaliti += ZALIT
			zalit(ZALIT)
		elseif s and s.druh == "stars" then
			if ted - odVlny >= VLNA and s.zbyva > 12 then
				odVlny = ted
				shodit(slozka)
			end
			sebrat()
		end
		task.wait(if s and s.druh == "stars" then 0.2 else 1)
	end
end

return PocasiSveta
