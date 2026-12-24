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
	tvorove: { { druh: string, level: number, trenink: Trenink.Stupne? } },
	farma: { { plodina: string, zbyva: number } },
	zahony: { any },
	objevene: { [string]: boolean },
	patro: number,
	kral: number?,
	ozdoby: { any }?, -- nil = server je jeste neposlal
}

local PREDSTAVENI = 20 -- sekund na ocich, pak se rada v teto navsteve uz nevrati
local ZKOUSKA = 60 -- po tehle dobe rada k souboji pusti ke slovu i ostatni cile
local JISTOTA = 1.15 -- kolikrat dele ma mazlicek vydrzet nez souper, aby ho rada poslala do boje
local ZACATECNIK = 3 -- do ktere etapy pribehu se veci predstavuji
local OZDOBA_OD = 40 -- zlata: nejlevnejsi ozdoba (Shared.Dekorace)

local Rady = Texty.RADY
local hrac = Players.LocalPlayer
local videna: { [string]: number } = {} -- text rady -> kolik sekund ji hrac videl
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

-- Vydrzi nektery mazlicek dele nez souper? Hruby odhad z vrozenych utoku, naucene utoky jen pomuzou.
local function stacina(s: Stav, patro: number): boolean
	local souper = Boj.souper(patro)
	local jeho = Druhy.najit(souper.druh)
	if not jeho then
		return false
	end
	for _, tvor in s.tvorove do
		local muj = Druhy.najit(tvor.druh)
		if muj then
			local ja = Boj.bojovnik(muj, tvor.level, nil, tvor.trenink)
			local dam = ja.sila * math.max(1, 1.25 * Boj.nasobekElementu(muj.elementy, jeho.elementy))
			local dostanu = souper.sila * (1 + 1.25 * Boj.nasobekElementu(jeho.elementy, muj.elementy)) / 2
			if ja.maxZivoty * dam >= souper.maxZivoty * dostanu * JISTOTA then
				return true
			end
		end
	end
	return false
end

-- Dalsi zkouska pribehu, kdyz na ni hrac nejspis ma
function RadyNovinek.zkouska(s: Stav): (string?, string?)
	local patro = s.patro + 1
	if s.patro == 0 or patro > Boj.POCET_PATER or not stacina(s, patro) then
		return nil, nil
	end
	local text = Rady.zkouska((Boj.vKapitole(patro)), Boj.jmenoSoupere(patro))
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
			volno = volno or Stavenist.slouzi(s.zahony[i]) -- na farmu, kterou stavbar teprve stavi, se neseje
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

-- Hrac prave ceka a neni pokrocily: ukaze mu jednu vec, kterou jeste nezkusil. Kazdou jen jednou.
function RadyNovinek.predstavit(s: Stav, zlato: number): (string?, string?)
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
	local nejvyssi = 0
	for _, tvor in s.tvorove do
		nejvyssi = math.max(nejvyssi, tvor.level)
	end
	if proto.PARTAK and nejvyssi >= 2 and hrac:GetAttribute("PartakId") == nil and nova(Rady.PARTAK) then
		return Rady.PARTAK, "Sbirka"
	end
	if proto.UKOLY and Odemceni.ma("Ukoly") and RadyNovinek.otevreno("Ukoly") == 0 and nova(Rady.UKOLY) then
		return Rady.UKOLY, "Fajfka"
	end
	local ozdoby = s.ozdoby
	if proto.OZDOBY and s.patro > 0 and ozdoby and #ozdoby == 0 and zlato >= OZDOBA_OD and nova(Rady.OZDOBY) then
		return Rady.OZDOBY, "Build"
	end
	return nil, nil
end

-- Vsichni mazlicci jsou dospeli a nic jineho neceka: dlouhy cil, at rada nikdy nezmizi bez nahrady
function RadyNovinek.dlouhyCil(s: Stav): (string?, string?)
	if s.patro < Boj.POCET_PATER then
		local patro = s.patro + 1
		return Rady.pripravit((Boj.vKapitole(patro)), Boj.jmenoSoupere(patro)), "Souboj"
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
