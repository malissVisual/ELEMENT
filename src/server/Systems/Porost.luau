--!strict
-- Porost Farmlandu na serveru (zadani autora 24. 12., pravidla a rozmisteni v Shared.Porost).
-- Stav drzi profil majitele. Klientum ho rika nosic Overgrowth v obsahu ostrova (atributy P1 az P8), dily si
-- stavi kazdy klient sam (Controllers/Porost).
-- Klient posle jen "sekl jsem". Kde hrac stoji, co je v dosahu, jestli je parcela koupena a co v trsu bylo,
-- urcuje server. Sekat smi majitel i host, zlato dostane ten, kdo sekl.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pravidla = require(ReplicatedStorage.Shared.Porost)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Porost = {}

local REZERVA = 1.5 -- postava se mezi sekem a zpravou muze kousek pohnout
local posledni: { [Player]: number } = {}
local nahoda = Random.new()

local function zverejnit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local nosic = ostrov.obsah:FindFirstChild(Pravidla.JMENO)
	if not nosic then
		local novy = Instance.new("Configuration")
		novy.Name = Pravidla.JMENO
		novy.Parent = ostrov.obsah
		nosic = novy
	end
	assert(nosic)
	local koupene = 0
	for zona = 1, Pravidla.PARCEL do
		nosic:SetAttribute("P" .. zona, data.porost[zona])
		if Zony.koupena(data.zony, zona) then
			koupene += bit32.lshift(1, zona - 1)
		end
	end
	nosic:SetAttribute("Muze", koupene)
end

-- Ostrov, na jehoz Farmlandu hrac stoji, a jeho misto na nem
local function podNohama(kde: Vector3): (Ostrovy.Ostrov?, Vector3)
	for _, majitel in Players:GetPlayers() do
		local ostrov = Ostrovy.ostrovHrace(majitel)
		if ostrov and ostrov.platny then
			local m = ostrov.povrch:PointToObjectSpace(kde)
			if Obrys.uvnitr(1, m.X, m.Z, 0) then
				return ostrov, m
			end
		end
	end
	return nil, Vector3.zero
end

-- priPraci = klient prave kopl do prekazky: v ruce ma jeji naradi, srp se ostatnim neukazuje
local function seknout(kdo: Player, priPraci: unknown)
	local postava = kdo.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not Data.data(kdo) or not postava or not clovek or clovek.Health <= 0 then
		return
	end
	local ted = os.clock()
	if ted - (posledni[kdo] or -math.huge) < Pravidla.MEZI_SEKY - 0.05 then
		return
	end
	posledni[kdo] = ted
	local ostrov, m = podNohama(postava:GetPivot().Position)
	local data = ostrov and Data.data(ostrov.vlastnik)
	if not ostrov or not data or math.abs(m.Y - Obrys.vyska(1, m.X, m.Z)) > 9 then
		return
	end
	local dosah = Pravidla.DOSAH + REZERVA
	local misto: Vector3? = nil
	local zlato, cela = 0, false
	for zona = 1, Pravidla.PARCEL do
		if data.porost[zona] == 0 or not Zony.koupena(data.zony, zona) then
			continue
		end
		for i, t in Pravidla.trsy(zona) do
			if Pravidla.roste(data.porost[zona], i) and (t.x - m.X) ^ 2 + (t.z - m.Z) ^ 2 <= dosah * dosah
				and math.abs(Obrys.vyska(1, t.x, t.z) - Obrys.vyska(1, m.X, m.Z)) < 2 then
				data.porost[zona] -= bit32.lshift(1, i - 1)
				misto = (ostrov.povrch * CFrame.new(t.x, Obrys.vyska(1, t.x, t.z), t.z)).Position
				if nahoda:NextNumber() < Pravidla.SANCE then
					zlato += Pravidla.ZLATO
				end
				if data.porost[zona] == 0 then
					zlato += Pravidla.ZA_PARCELU
					cela = true
				end
			end
		end
	end
	if not misto then
		return
	end
	-- Ostatni hraci vidi srp v ruce (Controllers/Naradi); vlastni svih zacal hned
	if priPraci ~= true then
		postava:SetAttribute("PraceCil", misto)
		postava:SetAttribute("Nastroj", "srp")
		postava:SetAttribute("Kop", ((postava:GetAttribute("Kop") :: number?) or 0) + 1)
	end
	Data.zmeneno(ostrov.vlastnik)
	zverejnit(data, ostrov)
	if zlato > 0 and Data.pridatZlato(kdo, zlato) then
		Sit.zprava("Porost"):FireClient(kdo, misto, zlato, cela)
		Tvorove.poslatStav(kdo)
	end
end

function Porost.start()
	if not Config.PROTOTYP.POROST then
		return
	end
	Tvorove.pridatStavitele(function(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
		if Pravidla.podStavbami(data.porost, data :: any) then
			Data.zmeneno(ostrov.vlastnik)
		end
		zverejnit(data, ostrov)
	end)
	Sit.zprava("Porost").OnServerEvent:Connect(seknout)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		posledni[hrac] = nil
	end)
	-- Kdo uz ma nactena data i ostrov, dostane porost hned
	for _, hrac in Players:GetPlayers() do
		if Data.data(hrac) then
			Tvorove.obnovit(hrac)
		end
	end
end

return Porost
