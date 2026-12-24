--!strict
-- Kolo pozdravu na serveru (prototyp, Config.PROTOTYP.POZDRAVY): preposle pozdrav hracum okolo a spoji dva,
-- kteri dali High five. Vzdalenost, cas i odmenu urcuje server, klient posila jen jmeno pozdravu.
-- Stropy odmeny drzi jen pamet serveru podle UserId (odpojeni je nevynuluje), do profilu se nic nepise.
-- Zpravy klientum (Pozdravy):
--   { akce = "pozdrav", postava, hrac, co }           hracum okolo krome toho, kdo zdravi (hrac nil = zkusebni postava)
--   { akce = "placnuti", a, b, hracA, hracB }         vsem okolo vcetne obou
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Pravidla = require(ReplicatedStorage.Shared.Pozdravy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Brzda = require(script.Parent.Parent.Brzda)
local Data = require(script.Parent.Data)

local Pozdravy = {}

type Ruka = { od: number, hrac: Player? }
local ruce: { [Model]: Ruka } = {} -- zvednute ruce, ktere cekaji na placnuti
local odmeneno: { [string]: number } = {} -- dvojice = kdy naposled dostala odmenu
local hodina: { [number]: { od: number, kolik: number } } = {}
local smi = Brzda.nova(3, Pravidla.MEZI * 0.8)

local ZKUSEBNI = "GreetingTestFriend"

local function poloha(postava: Model?): Vector3?
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	return if postava and postava.Parent and clovek and clovek.Health > 0 then postava:GetPivot().Position else nil
end

local function poslat(kde: Vector3, zprava: { [string]: any }, krome: Player?)
	for _, hrac in Players:GetPlayers() do
		local jeho = poloha(hrac.Character)
		if hrac ~= krome and jeho and (jeho - kde).Magnitude < Pravidla.DOHLED then
			Sit.zprava("Pozdravy"):FireClient(hrac, zprava)
		end
	end
end

local function podStropem(hrac: Player, ted: number): boolean
	local h = hodina[hrac.UserId]
	if not h or ted - h.od >= 3600 then
		h = { od = ted, kolik = 0 }
		hodina[hrac.UserId] = h
	end
	if h.kolik >= Pravidla.ZA_HODINU then
		return false
	end
	h.kolik += 1
	return true
end

local function odmenit(a: Player, b: Player, ted: number)
	local klic = `{math.min(a.UserId, b.UserId)}:{math.max(a.UserId, b.UserId)}`
	if ted - (odmeneno[klic] or -Pravidla.DVOJICE) < Pravidla.DVOJICE then
		return
	end
	odmeneno[klic] = ted
	for _, hrac in { a, b } do
		-- Bez nacteneho profilu neni komu odmenu dat, strop proto neubyva
		if Data.data(hrac) and podStropem(hrac, ted) then
			Data.pridatZlato(hrac, Pravidla.ZLATO)
			Data.zmeneno(hrac)
		end
	end
end

-- Zvedne ruku. Kdyz uz nekdo blizko drzi svoji nahore, placnou si. Vraci, jestli se to povedlo.
local function zvednout(postava: Model, hrac: Player?): boolean
	local ted = os.clock()
	local kde = poloha(postava)
	if not kde then
		return false
	end
	local druha: Model? = nil
	local nejbliz = math.huge
	for jina, r in ruce do
		local jeji = poloha(jina)
		if not jeji or ted - r.od > Pravidla.OKNO + 0.5 then
			ruce[jina] = nil
		elseif jina ~= postava and Pravidla.uSebe(kde, jeji, 1) and (kde - jeji).Magnitude < nejbliz then
			druha, nejbliz = jina, (kde - jeji).Magnitude
		end
	end
	if not druha then
		ruce[postava] = { od = ted, hrac = hrac }
		return false
	end
	local druhy = ruce[druha].hrac
	ruce[druha], ruce[postava] = nil, nil
	poslat(kde, { akce = "placnuti", a = postava, b = druha, hracA = hrac, hracB = druhy })
	if hrac and druhy then
		odmenit(hrac, druhy, ted)
	end
	return true
end

local function pozdravit(hrac: Player, co: unknown)
	local pozdrav = Pravidla.najit(co)
	local postava = hrac.Character
	local kde = poloha(postava)
	if not pozdrav or not postava or not kde or not smi(hrac) then
		return
	end
	if pozdrav.id == "ukaz" and hrac:GetAttribute("PartakId") == nil then
		return
	end
	if pozdrav.id == "petka" then
		if zvednout(postava, hrac) then
			return
		end
	else
		ruce[postava] = nil
	end
	poslat(kde, { akce = "pozdrav", postava = postava, hrac = hrac, co = pozdrav.id }, hrac)
end

-- Zkusebni nabidka: kopie hracovy postavy prijde pred nej, zamava a drzi ruku nahore, dokud si hrac neplacne
function Pozdravy.zkusebne(hrac: Player)
	local postava = hrac.Character
	if not Config.PROTOTYP.POZDRAVY or not postava or not poloha(postava) then
		return
	end
	local stary = workspace:FindFirstChild(ZKUSEBNI)
	if stary then
		stary:Destroy()
	end
	local slo = postava.Archivable
	postava.Archivable = true
	local kopie = postava:Clone()
	postava.Archivable = slo
	kopie.Name = ZKUSEBNI
	local clovek = kopie:FindFirstChildOfClass("Humanoid")
	if clovek then
		clovek.DisplayName = Texty.POZDRAVY.zkusebni
	end
	local stoji = postava:GetPivot()
	kopie:PivotTo(stoji * CFrame.new(0, 0.5, -6) * CFrame.Angles(0, math.pi, 0))
	kopie.Parent = workspace
	local function ukazat(co: string, trva: number)
		local kde = poloha(kopie)
		if kde then
			poslat(kde, { akce = "pozdrav", postava = kopie, co = co })
		end
		task.wait(trva)
	end
	task.wait(0.6)
	ukazat("mava", 2.4)
	for _ = 1, 6 do
		if not kopie.Parent then
			return
		end
		local placli = zvednout(kopie, nil) -- hrac uz mohl mit ruku nahore
		if not placli then
			ukazat("petka", 0)
			local do_ = os.clock() + Pravidla.OKNO
			repeat
				task.wait(0.1)
			until ruce[kopie] == nil or os.clock() > do_
			placli = ruce[kopie] == nil
		end
		if placli then
			task.wait(Pravidla.PLACNUTI_TRVA + 0.2)
			ukazat("jasa", 2.6)
			ukazat("tanec", 6)
			ukazat("sedi", 6)
			break
		end
	end
	ruce[kopie] = nil
	kopie:Destroy()
end

function Pozdravy.start()
	if not Config.PROTOTYP.POZDRAVY then
		return
	end
	Sit.zprava("Pozdravy").OnServerEvent:Connect(pozdravit)
	Players.PlayerRemoving:Connect(function()
		-- Prosle zaznamy pryc. Platne zustanou i po hraci, at strop neobejde novym pripojenim.
		local ted = os.clock()
		for klic, kdy in odmeneno do
			if ted - kdy >= Pravidla.DVOJICE then
				odmeneno[klic] = nil
			end
		end
		for id, h in hodina do
			if ted - h.od >= 3600 then
				hodina[id] = nil
			end
		end
		for postava in ruce do
			if not poloha(postava) then
				ruce[postava] = nil
			end
		end
	end)
end

return Pozdravy
