--!strict
-- Farma (den 9): hrac za zlato zasadi plodinu, ta roste v case a po sklizni da jidlo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Ploty = require(ReplicatedStorage.Shared.Ploty)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Staveniste = require(ReplicatedStorage.Shared.Staveniste)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local Brzda = require(script.Parent.Parent.Brzda)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Passy = require(script.Parent.Passy)
local Tvorove = require(script.Parent.Tvorove)
local Ukoly = require(script.Parent.Ukoly)
local Partak = require(script.Parent.Partak)

local Farma = {}

local smiSebrat = Brzda.nova(4, 0.5)
local nahoda = Random.new() -- dvojita sklizen se strasakem a vzacna uroda

local HLINA = Color3.fromRGB(92, 62, 42) -- tmava hlina v brazdach, radky na ni jsou svetlejsi

local function cisloPole(hodnota: unknown): number?
	if typeof(hodnota) == "number" and hodnota % 1 == 0 and hodnota >= 1 and hodnota <= Plodiny.POCET_POLI then
		return hodnota
	end
	return nil
end

-- Vyroste vzacna uroda? Zkouska ve Studiu: workspace:SetAttribute("VzacnaPlodina", "obri" | "zlata"), nil = los.
local function losVzacne(): string?
	if RunService:IsStudio() then
		local zkouska = workspace:GetAttribute("VzacnaPlodina")
		if typeof(zkouska) == "string" and Plodiny.VZACNE[zkouska] then
			return zkouska
		end
	end
	return Plodiny.vylosovat(nahoda:NextNumber())
end

-- Zasadi plodinu na jednu farmu. Vraci, jestli se to povedlo (stav neposila).
local function zasit(hrac: Player, data: Data.DataHrace, index: number, plodina: Plodiny.Plodina): boolean
	if not Stavenist.slouzi(data.zahony[index]) or data.farma[index].plodina ~= "" then
		return false -- farma jeste nestoji (ani kdyz ji stavebnik teprve stavi), nebo na ni neco roste
	end
	if not Plodiny.odemcena(plodina, Plodiny.urovenFarmy(data.zahony[index])) then
		return false -- plodinu odemkne az vyssi uroven farmy
	end
	if #data.tvorove == 0 and Data.vajec(data) == 0 and data.startHotov and data.nese == "" and data.zlato - plodina.cena < Druhy.MIN_CENA then
		return false
	end
	if not Data.pridatZlato(hrac, -plodina.cena) then
		return false
	end
	data.farma[index] = { plodina = Plodiny.zapsat(plodina.id, losVzacne()), hotovo = os.time() + Plodiny.cas(plodina, data.zahony[index]) }
	return true
end

-- pole = cislo farmy, nebo "vse": vsechny prazdne farmy, ktere plodinu umi a na ktere zlato staci
-- (hromadne sazeni v okne Farm, jedna zprava misto ctyr).
local function zasadit(hrac: Player, pole: unknown, idPlodiny: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(idPlodiny) ~= "string" then
		return
	end
	local plodina = Plodiny.najit(idPlodiny)
	if not plodina then
		return
	end
	local zasazeno = false
	if pole == "vse" then
		for i = 1, math.min(#data.zahony, Plodiny.POCET_POLI) do
			zasazeno = zasit(hrac, data, i, plodina) or zasazeno
		end
	else
		local index = cisloPole(pole)
		zasazeno = index ~= nil and zasit(hrac, data, index, plodina)
	end
	if zasazeno then
		Data.zmeneno(hrac)
		Tvorove.obnovit(hrac)
	end
end

-- Sklidi jednu farmu. Vraci, jestli na ni bylo co sklidit (stav neposila).
local function sklizet(hrac: Player, data: Data.DataHrace, index: number): boolean
	local zasazeno = data.farma[index]
	local plodina = Plodiny.najit(zasazeno.plodina)
	if not plodina or os.time() < zasazeno.hotovo then
		return false
	end
	local farma = data.zahony[index]
	local _, vzacna = Plodiny.rozlozit(zasazeno.plodina)
	local jidlo = Plodiny.sklizen(plodina, farma, vzacna) * (if Passy.ma(hrac, "DVOJITE_JIDLO") then 2 else 1)
	-- Strasak: obcas je sklizen dvojita. Atribut je jen pro oslavu u pocitadla (Controllers/Sber).
	local sance = Plodiny.sanceDvojite(farma)
	if sance > 0 and nahoda:NextNumber() < sance then
		jidlo *= 2
		local pocet = hrac:GetAttribute("DvojitaSklizen")
		hrac:SetAttribute("DvojitaSklizen", (if typeof(pocet) == "number" then pocet else 0) + 1)
	end
	data.jidlo += jidlo
	data.farma[index] = { plodina = "", hotovo = 0 }
	Ukoly.pripsat(hrac, "harvest")
	Partak.xp(hrac, Partak.XP.sklizen, "sklizen")
	return true
end

local function sklizetVse(hrac: Player, data: Data.DataHrace)
	local sklizeno = false
	for i = 1, Plodiny.POCET_POLI do
		sklizeno = sklizet(hrac, data, i) or sklizeno
	end
	if sklizeno then
		Data.zmeneno(hrac)
		Tvorove.obnovit(hrac)
	end
end

-- pole = cislo farmy, nebo "vse": vsechny zrale farmy (hromadna sklizen v okne Farm je zdarma)
local function sklidit(hrac: Player, pole: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data then
		return
	end
	if pole == "vse" then
		sklizetVse(hrac, data)
		return
	end
	local index = cisloPole(pole)
	if index and sklizet(hrac, data, index) then
		Data.zmeneno(hrac)
		Tvorove.obnovit(hrac)
	end
end

-- Tlacitko Collect (zprava Vybrat bez id habitatu) s passem Collect All sebere i hotovou urodu.
-- Zlato vybira Tvorove a tam se take pocita spolecna zasoba zprav; sklizen ma vlastni brzdu, at z ni nebere podruhe.
-- Bez passu se nestane nic.
local function sebratVse(hrac: Player, habitat: unknown)
	if habitat ~= nil or not smiSebrat(hrac) then
		return -- klepnuti na jednu minci
	end
	local data = Data.data(hrac)
	if data and Passy.smi(hrac, "SBER_VSEHO") then
		sklizetVse(hrac, data)
	end
end

-- Co na zahonu prave roste a v jake fazi ("dyne:3", vzacna "dyne:3:zlata"). Podle toho se pozna, ze je cas
-- rostliny vymenit. Vzacna uroda se prozradi az s prvnim plodem.
local function stavPole(pole: Data.Pole, farma: any, ted: number): (Plodiny.Plodina?, number, string, string?)
	local plodina = Plodiny.najit(pole.plodina)
	if not plodina then
		return nil, 0, "", nil
	end
	local faze = Uroda.faze(Plodiny.cas(plodina, farma), pole.hotovo, ted)
	local _, vzacna = Plodiny.rozlozit(pole.plodina)
	if vzacna and faze >= Uroda.ROSTE then
		return plodina, faze, `{plodina.id}:{faze}:{vzacna}`, vzacna
	end
	return plodina, faze, `{plodina.id}:{faze}`, nil
end

-- Vybava farmy. Pod obri plodinou se postrikovac a kompost nekresli.
local function vybavit(vybava: Instance, misto: CFrame, farma: any, obri: boolean)
	vybava:SetAttribute("Obri", obri)
	Uroda.vybava(vybava, misto, farma, obri)
end

-- Postavi rostliny do slozky zahonu a poznaci si, v jakem stavu jsou
local function osadit(uroda: Instance, misto: CFrame, pole: Data.Pole, farma: any, ted: number)
	local plodina, faze, stav, vzacna = stavPole(pole, farma, ted)
	uroda:SetAttribute("Stav", stav)
	if plodina then
		Uroda.osadit(uroda, misto, plodina, faze, vzacna)
	end
end

-- Kdy plodina dozraje a jak dlouho roste: klient podle toho kresli rust plynule (Controllers/Farmy)
local function casRustu(uroda: Instance, pole: Data.Pole, farma: any)
	local plodina = Plodiny.najit(pole.plodina)
	uroda:SetAttribute("Do", if plodina then pole.hotovo else nil)
	uroda:SetAttribute("Cas", if plodina then Plodiny.cas(plodina, farma) else nil)
end

-- Farmy stoji tam, kam je hrac postavil. Kazda ma vzadu domecek podle urovne (Dum_i s atributem
-- Uroven), vpredu zoranou hlinu s radky, cedulku v barve plodiny a rostliny podle faze rustu
-- (seminko, vyhonek, nezraly plod, zrala).
-- Vybava (kropeni, kompost, strasak) je ve Vybava_i a lezi cela nad deskou farmy.
-- Model se stavi znovu jen tehdy, kdyz se zmenil jeho podpis (kde ktera farma stoji, uroven a vybava).
-- Pri zasazeni a sklizni se vymeni jen rostliny a cedulka (Cedule_i), pri krmeni ani to: cely ostrov se
-- obnovuje po kazde zmene stavu a farma by jinak pokazde zmizela a vznikla znovu.
-- Controllers/Vystavba pozna novou nebo vylepsenou farmu prave podle toho, ze model pribyl znovu.
local function podpisFarmy(data: Data.DataHrace): string
	local casti: { string } = {}
	for i in data.farma do
		local kde = data.zahony[i]
		if kde then
			table.insert(casti, `{i}:{kde.o},{kde.x},{kde.z},{Plodiny.urovenFarmy(kde)},{Stavby.otoceni(kde.r)},{Plodiny.stupen(kde, "kropeni")}{Plodiny.stupen(kde, "puda")}{Plodiny.stupen(kde, "strasak")}`)
		end
	end
	return table.concat(casti, ";")
end

local prerust: (data: Data.DataHrace, ostrov: Ostrovy.Ostrov) -> ()

local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local podpis = podpisFarmy(data)
	local stary = ostrov.obsah:FindFirstChild("Farma")
	if stary and stary:GetAttribute("Podpis") == podpis then
		prerust(data, ostrov)
		return
	end
	if stary then
		stary:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "Farma"
	model:SetAttribute("Podpis", podpis)
	local ted = os.time()
	for i, pole in data.farma do
		local kde = data.zahony[i]
		if not kde then
			continue -- zahon si hrac jeste nepostavil
		end
		local misto = Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r)
		local zahon = Instance.new("Part")
		zahon.Name = "Zahon_" .. i
		-- O kousek uzsi nez ohradka, at stena desky nelezi ve stejne rovine jako kuly
		zahon.Size = Vector3.new(Stavby.ZAHON - 0.2, Uroda.VRCH_ZAHONU, Stavby.ZAHON - 0.2)
		zahon.CFrame = misto * CFrame.new(0, Uroda.VRCH_ZAHONU / 2, 0)
		zahon.Color = HLINA
		zahon.Anchored = true
		Studs.povrch(zahon) -- studs styl
		zahon.Parent = model
		Ploty.ohrada(model, misto, Stavby.ZAHON, 3, Ploty.ZAHON) -- nizka ohradka s brankou
		Uroda.radky(model, misto, Plodiny.stupen(kde, "puda"))
		local cedule = Instance.new("Model")
		cedule.Name = "Cedule_" .. i
		cedule:SetAttribute("Plodina", (Plodiny.rozlozit(pole.plodina)))
		Uroda.cedule(cedule, misto, Plodiny.najit(pole.plodina))
		cedule.Parent = model

		local dum = Instance.new("Model")
		dum.Name = "Dum_" .. i
		local uroven = Plodiny.urovenFarmy(kde)
		dum:SetAttribute("Uroven", uroven)
		Staveniste.oznacit(dum, kde.stavi) -- farmy sdili model, staveniste proto nese domecek
		Uroda.domek(dum, misto, uroven)
		dum.Parent = model

		local vybava = Instance.new("Model")
		vybava.Name = "Vybava_" .. i
		local _, _, _, vzacna = stavPole(pole, kde, ted)
		vybavit(vybava, misto, kde, vzacna == "obri")
		vybava.Parent = model

		local uroda = Instance.new("Model")
		uroda.Name = "Uroda_" .. i
		casRustu(uroda, pole, kde)
		osadit(uroda, misto, pole, kde, ted)
		uroda.Parent = model
	end
	model.Parent = ostrov.obsah
end

-- Vymeni rostliny jen na zahonech, kde se zmenila faze rustu, a cedulku tam, kde se zmenila plodina.
-- Zbytek ostrova zustava stat.
function prerust(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local model = ostrov.obsah:FindFirstChild("Farma")
	if not model then
		return
	end
	local ted = os.time()
	for i, pole in data.farma do
		local kde = data.zahony[i]
		local dum = model:FindFirstChild("Dum_" .. i)
		if kde and dum then
			Staveniste.oznacit(dum, kde.stavi)
		end
		local cedule = model:FindFirstChild("Cedule_" .. i)
		if kde and cedule and cedule:GetAttribute("Plodina") ~= (Plodiny.rozlozit(pole.plodina)) then
			cedule:ClearAllChildren()
			cedule:SetAttribute("Plodina", (Plodiny.rozlozit(pole.plodina)))
			Uroda.cedule(cedule, Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r), Plodiny.najit(pole.plodina))
		end
		local uroda = model:FindFirstChild("Uroda_" .. i)
		if kde and uroda then
			local _, _, stav, vzacna = stavPole(pole, kde, ted)
			casRustu(uroda, pole, kde)
			local vybava = model:FindFirstChild("Vybava_" .. i)
			if vybava and vybava:GetAttribute("Obri") ~= (vzacna == "obri") then
				vybava:ClearAllChildren()
				vybavit(vybava, Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r), kde, vzacna == "obri")
			end
			if uroda:GetAttribute("Stav") ~= stav then
				uroda:ClearAllChildren()
				osadit(uroda, Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r), pole, kde, ted)
			end
		end
	end
end

function Farma.start()
	Tvorove.pridatStavitele(postavit)
	Sit.zprava("Zasadit").OnServerEvent:Connect(zasadit)
	Sit.zprava("Sklidit").OnServerEvent:Connect(sklidit)
	Sit.zprava("Vybrat").OnServerEvent:Connect(sebratVse)

	-- Jednou za par sekund: kde prave neco dozralo, prekreslit ostrov a poslat stav.
	-- Kde se jen zmenila faze rustu, vymenit rostliny na tom zahonu.
	task.spawn(function()
		local videnoZrale: { [Player]: number } = {}
		while true do
			task.wait(3)
			for _, hrac in game:GetService("Players"):GetPlayers() do
				local data = Data.data(hrac)
				if data then
					local zralych = 0
					for _, pole in data.farma do
						if pole.plodina ~= "" and os.time() >= pole.hotovo then
							zralych += 1
						end
					end
					if videnoZrale[hrac] ~= zralych then
						videnoZrale[hrac] = zralych
						Tvorove.obnovit(hrac)
					else
						local ostrov = Ostrovy.ostrovHrace(hrac)
						if ostrov and ostrov.platny then
							prerust(data, ostrov)
						end
					end
				end
			end
			for hrac in videnoZrale do
				if hrac.Parent == nil then
					videnoZrale[hrac] = nil
				end
			end
		end
	end)
end

return Farma
