--!strict
-- Rady nad ramec prvni cesty (24. 12.): co delat po prvnim vyhranem souboji a kdy predstavit novou vec.
-- Poradi vsech rad drzi Controllers/Hud, tady je jen rozhodnuti o techhle. Texty jsou v Texty.RADY.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Odemceni = require(script.Parent.Odemceni)
local Okna = require(script.Parent.Okna)

local RadyNovinek = {}

type Stav = {
	tvorove: { { id: number, druh: string, level: number, trenink: Trenink.Stupne? } },
	farma: { { plodina: string, zbyva: number } },
	zahony: { any },
	objevene: { [string]: boolean },
	patro: number, -- kolik souperu hrac poprve porazil
	dungeony: { number },
	kralPadl: boolean,
	zony: { number },
	kral: number?,
	ozdoby: { any }?, -- nil = server je jeste neposlal
}

local PREDSTAVENI = 20 -- sekund na ocich, pak se rada v teto navsteve uz nevrati
local ZKOUSKA = 60 -- po tehle dobe rada k souboji pusti ke slovu i ostatni cile
local JISTOTA = 0.1 -- jaky dil zivotu ma tymu po vyhre podle odhadu zbyt, aby ho rada poslala do boje (asi 88 % vyher)
local ZACATECNIK = 7 -- do kolika vyhranych pater se veci predstavuji
local OZDOBA_OD = 40 -- zlata: nejlevnejsi ozdoba (Shared.Dekorace)

local Rady = Texty.RADY
local hrac = Players.LocalPlayer
local videna: { [string]: number } = {} -- text rady -> kolik sekund ji hrac videl
local ozdobaNabidnuta = false
local otevrena: { [string]: number } = {} -- okno -> kolikrat ho hrac otevrel

Okna.poZmene(function(jmeno: string?)
	if jmeno then
		otevrena[jmeno] = (otevrena[jmeno] or 0) + 1
	end
end)

-- Hud hlasi, co ma hrac prave na ocich
function RadyNovinek.videt(text: string, sekund: number)
	videna[text] = (videna[text] or 0) + sekund
end

function RadyNovinek.otevreno(jmeno: string): number
	return otevrena[jmeno] or 0
end

-- Vyhral by nejlepsi tym, ktery hrac muze postavit? Hruby odhad z vrozenych utoku, naucene utoky jen pomuzou.
-- Pocita se znovu, jen kdyz se zmeni etapa nebo mazlicci.
local otiskTymu, vysloTymu = "", false
local function stacina(s: Stav, patro: number): boolean
	local casti = { tostring(patro) }
	for _, tvor in s.tvorove do
		local t = tvor.trenink
		table.insert(casti, `{tvor.id}.{tvor.level}.{Trenink.stupen(t, "sila")}.{Trenink.stupen(t, "zivoty")}`)
	end
	local otisk = table.concat(casti, "|")
	if otisk ~= otiskTymu then
		local _, odhad = Boj.nejlepsiTym(s.tvorove, Boj.tymSoupere(patro))
		otiskTymu, vysloTymu = otisk, odhad >= JISTOTA
	end
	return vysloTymu
end

-- Dalsi patro dungeonu, kdyz na nej hrac nejspis ma
function RadyNovinek.zkouska(s: Stav): (string?, string?)
	local dungeon = if s.patro == 0 then nil else Boj.doporuceny(s, s.zony)
	if not dungeon then
		return nil, nil
	end
	local cislo = Boj.dalsi(dungeon, s)
	if not stacina(s, cislo) then
		return nil, nil
	end
	local text = Rady.zkouska(Boj.DUNGEONY[dungeon].jmeno, Boj.etapa(cislo).patro, Boj.jmenoSoupere(cislo))
	if (videna[text] or 0) > ZKOUSKA then
		return nil, nil
	end
	return text, "Souboj"
end

-- Farma: zraje neco, je neco zrale, je nekde volno?
function RadyNovinek.farma(s: Stav, ubehlo: number): (boolean, boolean, boolean)
	local roste, zrale, volno = false, false, false
	for i = 1, #s.zahony do
		local pole = s.farma[i]
		if not pole or pole.plodina == "" then
			volno = volno or Stavenist.otevrena(s.zahony[i]) -- kde stavebnik pracuje nebo roste plevel, se neseje
		elseif pole.zbyva > ubehlo then
			roste = true
		else
			zrale = true
		end
	end
	return roste, zrale, volno
end

local function nekdoBlizko(): boolean
	local ja = hrac.Character
	if not ja then
		return false
	end
	local kde = ja:GetPivot().Position
	for _, jiny in Players:GetPlayers() do
		local postava = if jiny ~= hrac then jiny.Character else nil
		if postava and (postava:GetPivot().Position - kde).Magnitude < 45 then
			return true
		end
	end
	return false
end

-- Hrac prave ceka, neni pokrocily a nekdo prisel bliz: ukaze mu, jak pozdravit. Jen jednou.
function RadyNovinek.predstavit(s: Stav): (string?, string?)
	if s.patro > ZACATECNIK then
		return nil, nil
	end
	local function nova(text: string): boolean
		return (videna[text] or 0) < PREDSTAVENI
	end
	local proto = Config.PROTOTYP
	if proto.POZDRAVY and Odemceni.ma("Pozdravy") and nova(Rady.POZDRAVY) and nekdoBlizko() then
		return Rady.POZDRAVY, "Mavani"
	end
	return nil, nil
end

-- Dalsi ukoly v panelu vlevo (client/HudRada), hrac si z nich muze vybrat. Zmizi, kdyz je splni nebo prestanou
-- platit. Denni ukoly mezi ne nepatri (autor 24. 12.). moreVolne = nekde na skalkach ceka vejce a je pro nej hnizdo.
function RadyNovinek.dalsi(s: Stav, zlato: number, moreVolne: boolean): { { text: string, obrazek: string } }
	local seznam: { { text: string, obrazek: string } } = {}
	local function pridat(text: string?, obrazek: string?)
		if text and obrazek then
			table.insert(seznam, { text = text, obrazek = obrazek })
		end
	end
	local proto = Config.PROTOTYP
	local nejvyssi = 0
	for _, tvor in s.tvorove do
		nejvyssi = math.max(nejvyssi, tvor.level)
	end
	if proto.PARTAK and nejvyssi >= 2 and hrac:GetAttribute("PartakId") == nil then
		pridat(Rady.PARTAK, "Sbirka")
	end
	if moreVolne and nejvyssi >= Druhy.LEVEL_KRIZENI then
		pridat(Rady.SKALKY, "Hnizdo")
	end
	if s.patro > 0 and (hrac:GetAttribute("Melodii") or 0) == 0 then
		pridat(Rady.PRISTAV, "Pristav")
	end
	local ozdoby = s.ozdoby
	if proto.OZDOBY and s.patro > 0 and ozdoby and #ozdoby == 0 and (ozdobaNabidnuta or zlato >= OZDOBA_OD) then
		ozdobaNabidnuta = true -- ukol pri utraceni zlata zase nezmizi
		pridat(Rady.OZDOBY, "Build")
	end
	if s.patro > 0 then
		pridat(RadyNovinek.dlouhyCil(s))
	end
	return seznam
end

-- Vsichni mazlicci jsou dospeli a nic jineho neceka: dlouhy cil, at rada nikdy nezmizi bez nahrady
function RadyNovinek.dlouhyCil(s: Stav): (string?, string?)
	local dungeon = Boj.doporuceny(s, s.zony)
	if dungeon then
		local cislo = Boj.dalsi(dungeon, s)
		return Rady.pripravit(Boj.DUNGEONY[dungeon].jmeno, Boj.etapa(cislo).patro, Boj.jmenoSoupere(cislo)), "Souboj"
	end
	for i = 2, Boj.KRAL - 1 do
		if not Boj.dohrany(i, s) then
			return Rady.zriceniny(Boj.DUNGEONY[i].jmeno), "Souboj" -- vsechno otevrene je vyhrane, dal vede jen most
		end
	end
	if (s.kral or 0) < Boj.KORUN then
		return Rady.KORUNA, "Souboj"
	end
	local chybi = 0
	for _, id in Druhy.PORADI do
		if not s.objevene[id] then
			chybi += 1
		end
	end
	if chybi > 0 then
		return Rady.druhy(chybi), "Sbirka"
	end
	return nil, nil
end

return RadyNovinek
