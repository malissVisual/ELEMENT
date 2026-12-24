--!strict
-- Staveniste (24. 12.): co se deje se stavbou, na ktere se pracuje (cisla a casy jsou v Shared.Stavenist).
-- Server jimi oznaci model stavby a na konci stavbu dokonci, klient podle atributu kresli staveniste
-- (Controllers/Stavebnik). Stitek Staveniste a atributy nese:
--   habitat                slozka Habitat_<id>
--   farma                  model Dum_<poradi> v modelu Farma (vsechny farmy sdili jeden model)
--   arena, chovna, dojo    model budovy
-- Staveni = unixovy cas konce, StaveniCas = delka v sekundach, StaveniNova = nova stavba (jinak rekonstrukce),
-- StaveniCo = vybava, ktera se na farme pristavuje.
-- Bez atributu je stavba hotova. Meni se jen na zacatku a na konci, takze se kvuli casu nic nestavi znovu.
local CollectionService = game:GetService("CollectionService")

local Plodiny = require(script.Parent.Plodiny)
local Stavby = require(script.Parent.Stavby)
local Stavenist = require(script.Parent.Stavenist)

local Staveniste = {}

Staveniste.STITEK = "Staveniste"

function Staveniste.oznacit(vec: Instance, stavi: Stavenist.Stavi?)
	if not stavi and not CollectionService:HasTag(vec, Staveniste.STITEK) then
		return -- vetsina staveb je hotova
	end
	vec:SetAttribute("StaveniCas", if stavi then stavi.cas else nil)
	vec:SetAttribute("StaveniNova", if stavi then stavi.nova else nil)
	vec:SetAttribute("StaveniCo", if stavi then stavi.co else nil)
	vec:SetAttribute("Staveni", if stavi then stavi.konec else nil)
	-- Stitek az nakonec: klient ve chvili, kdy prijde, uz cte atributy
	if stavi then
		CollectionService:AddTag(vec, Staveniste.STITEK)
	else
		CollectionService:RemoveTag(vec, Staveniste.STITEK)
	end
end

-- Zaznam z atributu, nil = hotovo
function Staveniste.precist(vec: Instance): Stavenist.Stavi?
	local konec, cas = vec:GetAttribute("Staveni"), vec:GetAttribute("StaveniCas")
	if typeof(konec) ~= "number" or typeof(cas) ~= "number" then
		return nil
	end
	local co = vec:GetAttribute("StaveniCo")
	return { konec = konec, cas = cas, nova = vec:GetAttribute("StaveniNova") == true, co = if typeof(co) == "string" then co else nil }
end

-- Vsechny stavby, na kterych se prave pracuje: f(typ, zaznam)
local function projit(r: any, f: (typ: string, stavba: any) -> ())
	for _, h in r.habitaty do
		if h.stavi then
			f("habitat", h)
		end
	end
	for _, m in r.zahony do
		if m.stavi then
			f("zahon", m)
		end
	end
	for _, typ in { "arena", "chovna", "dojo" } do
		local m = r[typ]
		if m and m.stavi then
			f(typ, m)
		end
	end
end

-- Je neco hotove? hned = dokoncit vsechno (zkouseni ve Studiu)
function Staveniste.jeHotovo(r: any, ted: number, hned: boolean?): boolean
	local hotovo = false
	projit(r, function(_, stavba)
		hotovo = hotovo or hned == true or ted >= stavba.stavi.konec
	end)
	return hotovo
end

-- Dokonci stavby, kterym vyprsel cas: nova se otevre, rekonstruovana ma o uroven vic. Plati i pro cas, kdy
-- hrac nebyl ve hre (vola se po nacteni profilu). Vraci, jestli se neco zmenilo. bezRustu = profil se teprve nacita
-- a ruiny ani ozdoby v nem jeste nejsou: pozemek farmy pak zvetsi Farma, az bude rozlozeni cele.
function Staveniste.dokoncit(r: any, ted: number, hned: boolean?, bezRustu: boolean?): boolean
	local zmena = false
	projit(r, function(typ, stavba)
		if hned ~= true and ted < stavba.stavi.konec then
			return
		end
		if not stavba.stavi.nova then
			if typ == "habitat" then
				stavba.uroven = math.min(stavba.uroven + 1, Stavby.NEJVIC_UROVEN)
				stavba.puvodni = nil
			elseif typ == "zahon" then
				local co = stavba.stavi.co
				if co == nil then
					stavba.uroven = math.min(Plodiny.urovenFarmy(stavba) + 1, Plodiny.NEJVIC_UROVEN)
					if not bezRustu then
						Stavby.rustFarmy(Staveniste.rozlozeni(r), stavba) -- vetsi dum ma i vetsi pozemek, kdyz je kolem misto
					end
				elseif Plodiny.cenaVybavy(stavba, co) then
					stavba[co] = Plodiny.stupen(stavba, co) + 1
				end
			end
		end
		stavba.stavi = nil
		zmena = true
	end)
	return zmena
end

-- Rozlozeni pro Stavby.lze: habitat v rekonstrukci uz zabira misto sve pristi urovne. Jinak by mu hrac mohl
-- behem prace postavit neco do mista, do ktereho vyroste.
function Staveniste.rozlozeni(r: Stavby.Rozlozeni): Stavby.Rozlozeni
	local habitaty: { Stavby.Habitat }? = nil
	for i, h in r.habitaty do
		if h.stavi and not h.stavi.nova then
			local seznam: { Stavby.Habitat } = habitaty or table.clone(r.habitaty)
			habitaty = seznam
			local vetsi = table.clone(h)
			vetsi.uroven = math.min(h.uroven + 1, Stavby.NEJVIC_UROVEN)
			vetsi.puvodni = nil
			seznam[i] = vetsi
		end
	end
	if not habitaty then
		return r
	end
	local kopie = table.clone(r)
	kopie.habitaty = habitaty
	return kopie
end

return Staveniste
