--!strict
-- Pravidla krizeni v chovne (zadani autora 20. 12.: "musis pockat podle toho, jestli ti padne
-- vzacnejsi kombinace elementu, tak podle toho trva breedovani a lihnuti vajec").
-- Vzacnost druhu urcuje, jak casto z dvojice vyjde, jak dlouho se v chovne ceka a jak dlouho
-- se pak vejce lihne (cas lihnuti je u druhu v Druhy.casLihnuti a roste stejnym smerem).
-- Cista pravidla bez sveta: pouziva je server (vyber a cas) i okno (sance a popis).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)

local Krizeni = {}

export type Stupen = {
	jmeno: string, -- anglicky, vidi ho hrac
	barva: Color3,
	vaha: number, -- s jakou vahou se druh losuje mezi moznostmi dvojice
	cas: number, -- sekundy cekani v chovne
}

Krizeni.STUPNE = {
	{ jmeno = "Common", barva = Color3.fromRGB(176, 186, 198), vaha = 8, cas = 20 },
	{ jmeno = "Uncommon", barva = Color3.fromRGB(110, 204, 120), vaha = 5, cas = 60 },
	{ jmeno = "Rare", barva = Color3.fromRGB(92, 160, 255), vaha = 3, cas = 150 },
	{ jmeno = "Epic", barva = Color3.fromRGB(190, 120, 255), vaha = 2, cas = 300 },
} :: { Stupen }

-- Zakladni druhy jsou bezne, krizenci podle toho, jak daleko od sebe jejich zivly maji.
local STUPEN_DRUHU: { [string]: number } = {
	ohnivy = 1, vodni = 1, zemni = 1, vzdusny = 1,
	para = 2, priroda = 2,
	lava = 3, pisek = 3,
	blesk = 4, led = 4,
}

-- Cislo stupne vzacnosti druhu (1 = Common). Neznamy druh je bezny.
function Krizeni.stupen(id: string): number
	return STUPEN_DRUHU[id] or 1
end

function Krizeni.popis(id: string): Stupen
	return Krizeni.STUPNE[Krizeni.stupen(id)]
end

-- Kolik sekund se v chovne ceka na vejce tohoto druhu
function Krizeni.cas(id: string): number
	return Krizeni.popis(id).cas
end

-- Co muze z dvojice vyjit: kazdy druh jednou, s vahou podle vzacnosti a poctu kombinaci zivlu,
-- ktere k nemu vedou. `smi` muze nektere druhy vyradit (hrac pro ne nema misto).
function Krizeni.vahy(rodicA: Druhy.Druh, rodicB: Druhy.Druh, smi: ((id: string) -> boolean)?): ({ string }, { [string]: number })
	local poradi: { string } = {}
	local vahy: { [string]: number } = {}
	for _, id in Boj.moznosti(rodicA, rodicB) do
		if smi and not smi(id) then
			continue
		end
		if not vahy[id] then
			vahy[id] = 0
			table.insert(poradi, id)
		end
		vahy[id] += Krizeni.popis(id).vaha
	end
	return poradi, vahy
end

-- Sance v procentech pro okno (soucet je 100, poradi jako Krizeni.vahy)
function Krizeni.sance(rodicA: Druhy.Druh, rodicB: Druhy.Druh, smi: ((id: string) -> boolean)?): { { id: string, procent: number } }
	local poradi, vahy = Krizeni.vahy(rodicA, rodicB, smi)
	local soucet = 0
	for _, id in poradi do
		soucet += vahy[id]
	end
	local vysledek: { { id: string, procent: number } } = {}
	local zbyva = 100
	for i, id in poradi do
		local procent = if i == #poradi then zbyva else math.floor(vahy[id] / soucet * 100 + 0.5)
		zbyva -= procent
		table.insert(vysledek, { id = id, procent = procent })
	end
	return vysledek
end

-- Vylosuje vysledek dvojice. Vraci nil, kdyz zadny druh neprosel pres `smi`.
function Krizeni.vyber(rodicA: Druhy.Druh, rodicB: Druhy.Druh, nahoda: Random, smi: ((id: string) -> boolean)?): string?
	local poradi, vahy = Krizeni.vahy(rodicA, rodicB, smi)
	local soucet = 0
	for _, id in poradi do
		soucet += vahy[id]
	end
	if soucet <= 0 then
		return nil
	end
	local los = nahoda:NextNumber() * soucet
	for _, id in poradi do
		los -= vahy[id]
		if los < 0 then
			return id
		end
	end
	return poradi[#poradi]
end

return Krizeni
