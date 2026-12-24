--!strict
-- Ozdoby ostrova (prototyp, Config.PROTOTYP.OZDOBY). Koupi, stavbu a presun ridi Systems/Budovy (typ "ozdoba"),
-- tady se stavi modely, schovava do zasoby a obsluhuji vyzvy. Hybe a sviti s nimi klient (Controllers/Dekorace).
--   Ozdoba("schovat", poradi)   ozdoba zmizi z ostrova a zustane hraci v zasobe
--   Ozdoba(seznam)              server -> majitel: jeho ozdoby, posila se jen pri zmene
-- Model Ozdoba_<poradi> v obsahu ostrova ma atributy Misto (cte ho i Controllers/Vystavba) a Druh.
-- Pouzito = cas serveru, kdy ozdobu nekdo naposled pouzil (fouknuti, mince, stouchnuti). Pouzit ji smi i host.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Dekorace)
local Model = require(ReplicatedStorage.Shared.DekoraceModel)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Dekorace = {}

local DOSAH_VYZVY = 7
local DOSAH = 14 -- odkud server pouziti jeste prijme
local ZNOVU = 1.2 -- sekund mezi dvema pouzitimi teze ozdoby

local poslano: { [Player]: string } = {} -- podpis seznamu, ktery hrac uz ma
-- Obsazena sedadla a jejich spravne misto
local obsazena: { [Seat]: CFrame } = {}

local function clovekU(kdo: Player, bod: Vector3): Humanoid?
	local postava = kdo.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not clovek or clovek.Health <= 0 or (postava:GetPivot().Position - bod).Magnitude > DOSAH then
		return nil
	end
	return clovek
end

local function pustit(sedadlo: Seat)
	for _, d in sedadlo:GetChildren() do
		if d:IsA("Weld") then -- SeatWeld
			d:Destroy()
		end
	end
end

local function pridatVyzvu(model: Model, dil: BasePart, akce: string)
	local v = Instance.new("ProximityPrompt")
	v.Name = "DecorPrompt"
	v.ActionText = Texty.OZDOBY[akce]
	v.ObjectText = ""
	v.HoldDuration = 0
	v.MaxActivationDistance = DOSAH_VYZVY
	v.RequiresLineOfSight = false
	v.Parent = dil
	if dil:IsA("Seat") then
		local misto = dil.CFrame
		v.Triggered:Connect(function(kdo: Player)
			local clovek = clovekU(kdo, dil.Position)
			if clovek and not dil.Occupant and not clovek.Sit and kdo:GetAttribute("OnCourse") ~= true then
				dil:Sit(clovek)
			end
		end)
		dil:GetPropertyChangedSignal("Occupant"):Connect(function()
			v.Enabled = dil.Occupant == nil
			if dil.Occupant then
				obsazena[dil] = misto
			else
				obsazena[dil] = nil
				dil.CFrame = misto
			end
		end)
	else
		local naposled = 0
		v.Triggered:Connect(function(kdo: Player)
			local ted = os.clock()
			if ted - naposled >= ZNOVU and clovekU(kdo, dil.Position) then
				naposled = ted
				model:SetAttribute("Pouzito", workspace:GetServerTimeNow())
			end
		end)
	end
end

local function postavit(ostrov: Ostrovy.Ostrov, jmeno: string, m: Druhy.Ozdoba, klic: string, podoba: string, socha: Model.Socha?)
	local model = Model.postavit(nil, Stavby.svet(ostrov.povrch, m.o, m.x, m.z, m.r), m.id, socha)
	if not model then
		return
	end
	model.Name = jmeno
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Misto", klic)
	model:SetAttribute("Podoba", podoba)
	model:SetAttribute("Druh", m.id)
	model:AddTag(Model.STITEK)
	for _, d in model:GetDescendants() do
		local akce = d:GetAttribute("Vyzva")
		if typeof(akce) == "string" and d:IsA("BasePart") then
			pridatVyzvu(model, d, akce)
		end
	end
	model.Parent = ostrov.obsah
end

-- Ozdoby podle profilu. Model se stavi znovu jen po presunu, u sochy i kdyz ma hrac jineho nejlepsiho mazlicka.
local function obnovit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local seznam = Stavby.ozdoby(data)
	local maji: { [string]: boolean } = {}
	local podpis = ""
	for i, m in seznam do
		local klic = `{m.o}:{m.x}:{m.z}:{Stavby.otoceni(m.r)}`
		podpis ..= `{m.id}:{klic};`
		if m.o == 0 then
			continue
		end
		local jmeno = Model.PREDPONA .. i
		maji[jmeno] = true
		local socha = if m.id == "socha" then Model.nejlepsi(data.tvorove) else nil
		local podoba = if socha then `{m.id}:{socha.druh}:{socha.faze}:{socha.zlata}` else m.id
		local stara = ostrov.obsah:FindFirstChild(jmeno)
		if stara and stara:GetAttribute("Misto") == klic and stara:GetAttribute("Podoba") == podoba then
			continue
		end
		if stara then
			stara:Destroy()
		end
		postavit(ostrov, jmeno, m, klic, podoba, socha)
	end
	for _, d in ostrov.obsah:GetChildren() do
		if string.sub(d.Name, 1, #Model.PREDPONA) == Model.PREDPONA and not maji[d.Name] then
			d:Destroy()
		end
	end
	local majitel = ostrov.vlastnik
	if (poslano[majitel] or "") ~= podpis then
		poslano[majitel] = podpis
		Sit.zprava("Ozdoba"):FireClient(majitel, seznam)
	end
end

local function schovat(hrac: Player, poradi: unknown)
	local data = Tvorove.prijmout(hrac)
	local m = if data and typeof(poradi) == "number" then Stavby.ozdoby(data)[poradi] else nil
	if not m or m.o == 0 then
		return
	end
	m.o, m.x, m.z, m.r = 0, 0, 0, 0
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Zkusebni nabidka (Systems/Zkouska): od kazdeho druhu jedna ozdoba zadarmo kolem hrace
function Dekorace.zkusebne(hrac: Player)
	local data, ostrov, postava = Data.data(hrac), Ostrovy.ostrovHrace(hrac), hrac.Character
	if not Config.PROTOTYP.OZDOBY or not data or not ostrov then
		return
	end
	local ozdoby: { Druhy.Ozdoba } = data.ozdoby or {}
	data.ozdoby = ozdoby
	local kde = if postava then Pozemky.stred(ostrov.povrch, 1):PointToObjectSpace(postava:GetPivot().Position) else Vector3.zero
	local mista: { Vector3 } = {}
	for x = -70, 70, 2 do
		for z = -70, 70, 2 do
			table.insert(mista, Vector3.new(x, 0, z))
		end
	end
	local odkud = Vector3.new(math.clamp(kde.X, -60, 60), 0, math.clamp(kde.Z, -60, 60))
	table.sort(mista, function(a: Vector3, b: Vector3): boolean
		return (a - odkud).Magnitude < (b - odkud).Magnitude
	end)
	for index, d in Druhy.SEZNAM do
		local pocet, vZasobe = Druhy.kolik(ozdoby, d.id)
		if #ozdoby >= Druhy.STROP or (pocet >= d.nejvic and not vZasobe) then
			continue
		end
		for _, bod in mista do
			-- O dva study sirsi pudorys: kolem ozdoby zustane ulicka
			if Stavby.lze(data :: any, "ozdoba", 1, bod.X, bod.Z, nil, nil, index, d.strana + 2) then
				-- Predkem k ceste stredem ostrova
				local nova: Druhy.Ozdoba = { id = d.id, o = 1, x = bod.X, z = bod.Z, r = if bod.X < 0 then 3 else 1 }
				ozdoby[vZasobe or #ozdoby + 1] = nova
				break
			end
		end
	end
	if #ozdoby == 0 then
		data.ozdoby = nil
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

function Dekorace.start()
	if not Config.PROTOTYP.OZDOBY then
		return
	end
	Tvorove.pridatStavitele(obnovit)
	Sit.zprava("Ozdoba").OnServerEvent:Connect(function(hrac: Player, akce: unknown, poradi: unknown)
		if akce == "schovat" then
			schovat(hrac, poradi)
		end
	end)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		poslano[hrac] = nil
	end)
	-- Sediciho hrace nekdo odvezl (plavba, lov, padla do vody): premisteni postavy s sebou vezme i sedadlo.
	-- Hrace pustime a sedadlo vratime na misto.
	RunService.Heartbeat:Connect(function()
		for sedadlo, misto in obsazena do
			if not sedadlo:IsDescendantOf(workspace) then
				obsazena[sedadlo] = nil
			elseif (sedadlo.Position - misto.Position).Magnitude > 1 then
				pustit(sedadlo)
				sedadlo.CFrame = misto
				obsazena[sedadlo] = nil
			end
		end
	end)
	for _, hrac in Players:GetPlayers() do -- ostrov postaveny driv, nez se stavitel prihlasil
		local data, ostrov = Data.data(hrac), Ostrovy.ostrovHrace(hrac)
		if data and ostrov and ostrov.platny then
			obnovit(data, ostrov)
		end
	end
end

return Dekorace
