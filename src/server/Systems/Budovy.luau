--!strict
-- Budovy (zadani autora 19. 12.): hrad lihne stoji od zacatku, habitaty a zahony farmy stavi hrac
-- volne na ostrove v rezimu Build. O miste, cene a vlastnictvi rozhoduje server podle Shared.Stavby.
--   Postavit("habitat", zivel, ostrov, x, z, r)   Postavit("zahon", nil, ostrov, x, z, r)
--   Presunout("habitat", id, ostrov, x, z, r)     Presunout("zahon", poradi, ostrov, x, z, r)
--   Habitat(id) vylepsi habitat o uroven
--   Farma(poradi) vylepsi farmu o uroven a tim odemkne dalsi plodinu
--   Farma(poradi, "kropeni" | "puda" | "strasak") koupi dalsi stupen vybavy farmy (Plodiny.VYBAVA)
--   Postavit("arena", nil, ostrov, x, z, r)       Presunout("arena", 1, ostrov, x, z, r)
--   Postavit("chovna", nil, ostrov, x, z, r)      Presunout("chovna", 1, ostrov, x, z, r)
--   Postavit("ozdoba", id druhu, ostrov, x, z, r) Presunout("ozdoba", poradi, ostrov, x, z, r)
-- r = otoceni stavby, cele cislo 0 az 3 (Stavby.svet). Bez nej se stavi neotocena a pri presunu
-- zustava otoceni, jake stavba mela. Jina hodnota zpravu zahodi.
-- Arena (zadani autora 20. 12.) je jedna na hrace a bez ni se ve vezi nebojuje (Systems/Souboje).
-- Chovna (tehoz dne) je jedna na hrace a bez ni se nekrizi (krizeni samo ridi Systems/Tvorove).
-- Obe se od napadu N8 (20. 12.) nekupuji: stoji na ostrove jako zarostle ruiny (`data.ruiny`, vzhled
-- Shared.Ruiny) a hrac je odkryje, kdyz koupi jejich parcelu a odklidi, co na nich lezi (Budovy.objevit,
-- pravidla Shared.Stavby). Odkrytou ruinu dostavi ctyrmi udery kladiva a teprve potom je to arena nebo chovna. Postavit("arena" | "chovna") plati uz jen pro stavbu v zasobe stareho profilu.
-- Stavba trva (zadani autora 24. 12., casy v Shared.Stavenist): zaplati se hned, stavebnik ji stavi a hotova je az
-- za chvili. Do te doby je zavrena i rekonstruovana (autor 24. 12.: "v tu chvili se nemuze farmit"): na farme se neseje
-- a rostouci uroda ceka, habitat nevydelava, jen se v nem dal bydli. Dokoncuje je smycka ve start()
-- a nacteni profilu. Behem prace se stavba nepresouva ani nevylepsuje. Darovane budovy a ruina dostavena kladivem
-- stoji hned: na ne si hrac uz pockal nebo je sam postavil.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Chovna = require(ReplicatedStorage.Shared.Chovna)
local Config = require(ReplicatedStorage.Shared.Config)
local Dekorace = require(ReplicatedStorage.Shared.Dekorace)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Dul = require(ReplicatedStorage.Shared.Dul)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Ruiny = require(ReplicatedStorage.Shared.Ruiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Staveniste = require(ReplicatedStorage.Shared.Staveniste)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local Data = require(script.Parent.Data)
local Farma = require(script.Parent.Farma)
local Kopani = require(script.Parent.Kopani)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Budovy = {}

-- Hrac bez mazlicka a bez vejce si musi nechat zlato na prvni vejce.
-- Neplati pro toho, kdo ma prvni vejce zdarma jeste pred sebou nebo v naruci.
local function chybiNaVejce(data: Data.DataHrace, cena: number): boolean
	return #data.tvorove == 0 and Data.vajec(data) == 0 and data.startHotov and data.nese == "" and data.zlato - cena < Druhy.MIN_CENA
end

-- Neviditelny dil pred vchodem hotove budovy, ke kteremu si klient majitele prida vyzvu. Rozestavena budova
-- ho nema, takze se z ni nic neotevre.
local function pridatDvere(model: Instance, jmeno: string, misto: CFrame, strana: number)
	if model:FindFirstChild(jmeno) then
		return
	end
	local dvere = Instance.new("Part")
	dvere.Name = jmeno
	dvere.Size = Vector3.new(4, 4, 1)
	dvere.CFrame = misto * CFrame.new(0, 2.5, -strana / 2 - 0.5)
	dvere.Transparency = 1
	dvere.Anchored = true
	dvere.CanCollide = false
	dvere.CanTouch = false
	dvere.CanQuery = false
	dvere.Parent = model
end

-- Arena na ostrove: model Arena v obsahu ostrova. Stavi se znovu jen po stavbe nebo presunu
-- (atribut Misto), jinak zustava stat. Pred branou hotove areny je neviditelny dil ArenaDoor, ke kteremu si
-- klient majitele prida vyzvu Battle (Controllers/Arena).
local function postavitArenu(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local stara = ostrov.obsah:FindFirstChild("Arena")
	local kde = data.arena
	local klic = if kde then `{kde.o}:{kde.x}:{kde.z}:{Stavby.otoceni(kde.r)}` else ""
	local model: Instance? = if stara and stara:GetAttribute("Misto") == klic then stara else nil
	if stara and not model then
		stara:Destroy()
	end
	if not kde then
		return
	end
	local misto = Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r)
	local stoji: Instance = model or Arena.postavit(ostrov.obsah, misto)
	stoji:SetAttribute("Misto", klic)
	Staveniste.oznacit(stoji, kde.stavi)
	if Stavenist.slouzi(kde) then
		pridatDvere(stoji, "ArenaDoor", misto, Arena.STRANA)
	end
end

-- Chovna na ostrove: model BreedingDen v obsahu ostrova (stavi se znovu jen po stavbe nebo presunu)
-- a v nem stav krizeni: rodice se srdci, nebo hotove vejce. Pred dvorkem je neviditelny dil DenDoor,
-- ke kteremu si klient majitele prida vyzvu (Controllers/ChovnaVyzva). Atribut Vejce rika klientovi,
-- ze vejce ceka na vyzvednuti. Vola se pri kazde obnove ostrova a jednou za sekundu (konec cekani).
-- Vraci true, kdyz se stav krizeni v modelu zmenil.
local function postavitChovnu(data: Data.DataHrace, ostrov: Ostrovy.Ostrov): boolean
	local stara = ostrov.obsah:FindFirstChild("BreedingDen")
	local kde = data.chovna
	local klic = if kde then `{kde.o}:{kde.x}:{kde.z}:{Stavby.otoceni(kde.r)}` else ""
	local model: Model? = if stara and stara:IsA("Model") and stara:GetAttribute("Misto") == klic then stara else nil
	if stara and not model then
		stara:Destroy()
	end
	if not kde then
		return false
	end
	local misto = Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r)
	if not model then
		local nova = Chovna.postavit(ostrov.obsah, misto)
		nova:SetAttribute("Misto", klic)
		model = nova
	end
	Staveniste.oznacit(model :: Model, kde.stavi)
	if Stavenist.slouzi(kde) then
		pridatDvere(model :: Model, "DenDoor", misto, Chovna.STRANA)
	end
	-- Co se v chovne deje: nic, dva rodice (id druhu), nebo hotove vejce
	local k = data.krizeni
	local hotove = k ~= nil and os.time() >= k.konec
	local druhy: { string } = { "", "" }
	local faze: { number } = { 2, 2 } -- podoba rodice podle jeho urovne (Druhy.faze); krmenim behem cekani se zmeni
	if k and not hotove then
		for _, tvor in data.tvorove do
			if tvor.id == k.a then
				druhy[1] = tvor.druh
				faze[1] = Druhy.faze(tvor.level)
			elseif tvor.id == k.b then
				druhy[2] = tvor.druh
				faze[2] = Druhy.faze(tvor.level)
			end
		end
	end
	local stav = if not k then "" elseif hotove then "vejce:" .. k.druh else `rodice:{druhy[1]}:{druhy[2]}:{faze[1]}:{faze[2]}`
	local m = model :: Model
	if m:GetAttribute("Stav") == stav then
		return false
	end
	m:SetAttribute("Stav", stav)
	m:SetAttribute("Vejce", hotove)
	if not k then
		Chovna.obsadit(m, nil, nil, nil)
	elseif hotove then
		Chovna.obsadit(m, nil, nil, Druhy.najit(k.druh))
	else
		Chovna.obsadit(m, druhy[1], druhy[2], nil, faze[1], faze[2])
	end
	return true
end

-- Napis nad ruinou. Nadpis a radu z nej dela karta (Controllers/Cedule), ta si text precte jen jednou: novy text
-- proto potrebuje novou kotvu.
local function napisRuiny(model: Model, misto: CFrame, text: string)
	local kotva = Instance.new("Part")
	kotva.Name = "RuinSign"
	kotva.Size = Vector3.one
	kotva.CFrame = misto * CFrame.new(0, 7.5, 0)
	kotva.Transparency = 1
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanTouch = false
	kotva.CanQuery = false
	local tabule = Instance.new("BillboardGui")
	tabule.Name = "Label"
	tabule.Size = UDim2.fromScale(9, 1.8)
	tabule.MaxDistance = 120
	local popis = Instance.new("TextLabel")
	popis.Size = UDim2.fromScale(1, 1)
	popis.BackgroundTransparency = 1
	popis.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
	popis.TextScaled = true
	popis.TextColor3 = Color3.fromRGB(226, 232, 214)
	popis.Text = text
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = Color3.fromRGB(30, 30, 30)
	obrys.Parent = popis
	popis.Parent = tabule
	tabule.Parent = kotva
	kotva.Parent = model
end

-- Hotova budova: vsem klientum jde zprava Objeveno, tedy napis nad stavbou a majiteli prulet kamery (Controllers/Objev)
local function oznamitBudovu(majitel: Player, data: Data.DataHrace, ostrov: Ostrovy.Ostrov, typ: string)
	local kde = if typ == "arena" then data.arena else data.chovna
	if kde then
		Sit.zprava("Objeveno"):FireAllClients({
			majitel = majitel.UserId,
			ostrov = majitel:GetAttribute("Ostrov"),
			typ = typ,
			misto = Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r),
		})
	end
end

-- Uder kladivem do casti `cast` (vzdalenost a tempo uz overil Systems/Kopani). Je zdarma a stavi jen majitel.
local function dostavet(kdo: Player, ostrov: Ostrovy.Ostrov, typ: string, cast: number)
	local data = Data.data(kdo)
	if not data or not ostrov.platny or ostrov.vlastnik ~= kdo then
		return
	end
	local zmena, hotovo = Stavby.dostavet(data :: any, typ, cast)
	if not zmena then
		return
	end
	Data.zmeneno(kdo)
	if hotovo then
		oznamitBudovu(kdo, data, ostrov, typ)
	end
	Tvorove.obnovit(kdo)
end

-- Srovna rozestavenou budovu s profilem: hotove ctvrtiny vymeni za nove a u ostatnich necha hromadku s vyzvou
local function srovnatDostavbu(model: Model, misto: CFrame, ostrov: Ostrovy.Ostrov, typ: string, stavba: number)
	local hotovych = Stavby.hotovychCasti(stavba)
	for i, bod in Stavby.DOSTAVBA[typ] do
		local hromadka = model:FindFirstChild("Spot_" .. i)
		if Stavby.castHotova(stavba, i) then
			if hromadka then
				hromadka:Destroy()
			end
			if model:FindFirstChild("Old_" .. i) then
				Ruiny.dostavet(model, misto, typ, i)
			end
			continue
		end
		if not hromadka then
			local zeme = misto * CFrame.new(bod.X, 0, bod.Y)
			local nova = Ruiny.hromadka(zeme)
			nova.Name = "Spot_" .. i
			nova:SetAttribute("Kroku", Stavby.CASTI)
			local zasah = Instance.new("Part")
			zasah.Name = "Hit"
			zasah.Anchored = true
			zasah.CanCollide = false
			zasah.CanTouch = false
			zasah.CanQuery = false
			zasah.Transparency = 1
			zasah.Size = Vector3.one * 2
			zasah.CFrame = zeme * CFrame.new(0, 2.5, 0)
			zasah:SetAttribute("Nastroj", "kladivo")
			zasah:AddTag(Prekazky.STITEK)
			local vyzva = Kopani.vyzva(zasah, {
				akce = Texty.PRACE.kladivo,
				predmet = if typ == "arena" then Texty.ARENA else Texty.CHOVNA,
				dosah = Stavby.DOSAH_DOSTAVBY,
				stred = zeme.Position,
				nastroj = function(): string
					return "kladivo"
				end,
				smi = function(kdo: Player): boolean
					return kdo == ostrov.vlastnik
				end,
				uder = function(kdo: Player)
					dostavet(kdo, ostrov, typ, i)
				end,
			})
			vyzva:SetAttribute("Majitel", ostrov.vlastnik.UserId)
			vyzva:AddTag("OwnerPrompt") -- hostovi se vyzva schova (Controllers/Naradi)
			zasah.Parent = nova
			nova.Parent = model
			hromadka = nova
		end
		if hromadka then
			hromadka:SetAttribute("Krok", hotovych)
		end
	end
end

-- Ruiny na ostrove: modely ArenaRuin a DenRuin v obsahu ostrova, dokud hrac budovu nema hotovou.
-- Znovu se stavi jen pri zmene mista nebo kdyz se zarostla ruina odkryje (atribut Misto). Rozestavena budova
-- se jen srovnava: kazdy uder vymeni jednu ctvrtinu. Nad ruinou je maly napis, at si ji hrac vsimne.
local function postavitRuiny(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	for _, typ in Stavby.TYPY_RUIN do
		local jmeno = Ruiny.JMENA[typ]
		local stara = ostrov.obsah:FindFirstChild(jmeno)
		local kde = data.ruiny[typ]
		local stavba = kde and kde.stavba
		local klic = if kde then `{kde.o}:{kde.x}:{kde.z}:{Stavby.otoceni(kde.r)}{if stavba then ":dostavba" else ""}` else ""
		local misto = if kde then Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z, kde.r) else nil
		-- Zkusebni profil muze hotovou cast zase vratit: potom se stavi znovu cela
		local pred = if stara then stara:GetAttribute("Stavba") else nil
		local zpet = typeof(pred) == "number" and stavba ~= nil and bit32.band(pred, stavba) ~= pred
		if stara and stara:IsA("Model") and misto and stara:GetAttribute("Misto") == klic and not zpet then
			if stavba then
				stara:SetAttribute("Stavba", stavba)
				srovnatDostavbu(stara, misto, ostrov, typ, stavba)
			end
			continue
		end
		if stara then
			stara:Destroy()
		end
		if not misto then
			continue
		end
		local model: Model
		if stavba then
			model = Ruiny.rozestavet(ostrov.obsah, misto, typ, stavba)
			model:SetAttribute("Stavba", stavba)
			srovnatDostavbu(model, misto, ostrov, typ, stavba)
			napisRuiny(model, misto, Texty.ruinaDostavit(typ == "arena"))
			if stara and pred == nil then -- porost prave zmizel
				model:SetAttribute("Odkryto", workspace:GetServerTimeNow())
				model:AddTag(Ruiny.STITEK_ODKRYTI)
			end
		else
			model = Ruiny.postavit(ostrov.obsah, misto, typ)
			napisRuiny(model, misto, Texty.RUINA)
		end
		model:SetAttribute("Misto", klic)
	end
end

-- Odkryti (N8, zmena 24. 12.): kdyz ma majitel parcelu ruiny a nic uz na ni ani pred jejimi dvermi nelezi, porost
-- z ni zmizi a hrac ji dostavi kladivem (srovnatDostavbu). Vola Systems/Uklid po koupi parcely a po kazdem
-- uklizenem kusu (uklidit muze i host). Volajici potom ostrov obnovi (Tvorove.obnovit).
function Budovy.objevit(majitel: Player): boolean
	local data = Data.data(majitel)
	if not data or #Stavby.odkryt(data :: any) == 0 then
		return false
	end
	Data.zmeneno(majitel)
	return true
end

-- Jen pro zkouseni ve Studiu (Systems/Test): uder kladivem bez ohledu na to, kde hrac stoji
function Budovy.zkusebneDostavet(hrac: Player, typ: string, cast: number): boolean
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local ruina = data and data.ruiny[typ]
	if not RunService:IsStudio() or not ruina or not ruina.stavba or not ostrov then
		return false
	end
	local pred = ruina.stavba
	dostavet(hrac, ostrov, typ, cast)
	return ruina.stavba ~= pred
end

-- Hrac bez mazlicka stavi habitat jen pro vejce, ktere ma (v hnizde nebo v naruci).
-- Jinak by si prvni habitat zdarma postavil pro jiny zivel a vejce by nemel kam vylihnout.
local function pasujeNaVejce(data: Data.DataHrace, element: string): boolean
	local vejce: { string } = {}
	for n = 1, Data.HNIZD do
		local v = Data.hnizdo(data, n)
		if v then
			table.insert(vejce, v.druh)
		end
	end
	if data.nese ~= "" then
		table.insert(vejce, data.nese)
	end
	if #vejce == 0 then
		-- Novy hrac si nejdriv vezme prvni vejce: jinak by habitat zdarma dostal jiny zivel
		-- a na habitat pro vejce by mu uz nemuselo zbyt zlato.
		return data.startHotov
	end
	for _, id in vejce do
		local druh = Druhy.najit(id)
		if druh and Stavby.muzeBydlet(druh, element) then
			return true
		end
	end
	return false
end

-- Smi hrac stavbu polozit na tohle misto? Habitat v rekonstrukci uz zabira misto sve pristi urovne (Staveniste.rozlozeni).
local function lze(data: Data.DataHrace, ...: any): boolean
	return (Stavby.lzePolozit(Staveniste.rozlozeni(data :: any), ...))
end

-- Zacatek stavby. kolikata = kolik staveb tohoto druhu hrac uz ma (prvni habitat a farma jsou skoro hned).
local function zacitStavbu(typ: string, kolikata: number): Stavenist.Stavi?
	return Stavenist.zacit(Stavenist.casNove(typ, kolikata), true, os.time())
end

local function postavit(hrac: Player, typ: unknown, zivel: unknown, o: unknown, x: unknown, z: unknown, r: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or (r ~= nil and not Stavby.jeOtoceni(r)) then
		return
	end
	local otoceni = Stavby.otoceni(r)
	if typ == "habitat" then
		if not Stavby.jeElement(zivel) or not lze(data, "habitat", o, x, z) then
			return
		end
		local element = zivel :: string
		if #data.tvorove == 0 and not pasujeNaVejce(data, element) then
			return
		end
		if not Data.pridatZlato(hrac, -Stavby.cenaHabitatu(#data.habitaty)) then
			return
		end
		table.insert(data.habitaty, { id = data.dalsiHabitat, element = element, uroven = 1, o = o :: number, x = x :: number, z = z :: number, r = otoceni, zlato = 0, stavi = zacitStavbu("habitat", #data.habitaty) })
		data.dalsiHabitat += 1
	elseif typ == "zahon" then
		local cena = Config.BUDOVY.ZAHONY[#data.zahony + 1]
		if not cena or #data.zahony >= Plodiny.POCET_POLI or not lze(data, "zahon", o, x, z) then
			return
		end
		if chybiNaVejce(data, cena) then
			return
		end
		if not Data.pridatZlato(hrac, -cena) then
			return
		end
		table.insert(data.zahony, { o = o :: number, x = x :: number, z = z :: number, r = otoceni, uroven = 1, stavi = zacitStavbu("zahon", #data.zahony) })
	elseif typ == "arena" then
		-- Jedna na hrace a nekupuje se (objevi se jako ruina). Postavit ji smi jen stary profil,
		-- ktery ji ma v zasobe (arenaZdarma); cena Config.BUDOVY.ARENA se uz nepouziva.
		if data.arena or not data.arenaZdarma or not lze(data, "arena", o, x, z, nil, nil, nil, nil, otoceni) then
			return
		end
		data.arena = { o = o :: number, x = x :: number, z = z :: number, r = otoceni, stavi = zacitStavbu("arena", 1) }
		data.arenaZdarma = false
	elseif typ == "chovna" then
		-- Stejne jako arena: jen ze zasoby stareho profilu (chovnaZdarma)
		if data.chovna or not data.chovnaZdarma or not lze(data, "chovna", o, x, z, nil, nil, nil, nil, otoceni) then
			return
		end
		data.chovna = { o = o :: number, x = x :: number, z = z :: number, r = otoceni, stavi = zacitStavbu("chovna", 1) }
		data.chovnaZdarma = false
	elseif typ == "dojo" then
		-- Training Dojo (24. 12.): jedno na hrace, kupuje se za zlato, jakmile ma hrac prvniho mazlicka
		if not Config.PROTOTYP.UTOKY or data.dojo or #data.tvorove == 0 or not lze(data, "dojo", o, x, z, nil, nil, nil, nil, otoceni) then
			return
		end
		if not Data.pridatZlato(hrac, -Config.BUDOVY.DOJO) then
			return
		end
		data.dojo = { o = o :: number, x = x :: number, z = z :: number, r = otoceni, stavi = zacitStavbu("dojo", 1) }
	elseif typ == "ozdoba" and Config.PROTOTYP.OZDOBY then
		-- Ozdoba (Shared.Dekorace): nejdriv se stavi ta ze zasoby, jinak se kupuje za zlato nebo gemy
		local index = Dekorace.index(zivel)
		if not index or not lze(data, "ozdoba", o, x, z, nil, nil, index) then
			return
		end
		local id = zivel :: string
		local cena, gemy = Dekorace.cena(data.ozdoby, id)
		if not cena or (not gemy and cena > 0 and chybiNaVejce(data, cena)) then
			return
		end
		if gemy and not Dul.otevreno(data.zony) then
			return
		end
		if cena > 0 and not (if gemy then Data.pridatGemy(hrac, -cena) else Data.pridatZlato(hrac, -cena)) then
			return
		end
		local ozdoby: { Dekorace.Ozdoba } = data.ozdoby or {}
		data.ozdoby = ozdoby
		local _, vZasobe = Dekorace.kolik(ozdoby, id)
		local nova: Dekorace.Ozdoba = { id = id, o = o :: number, x = x :: number, z = z :: number, r = otoceni }
		if vZasobe then
			ozdoby[vZasobe] = nova
		else
			table.insert(ozdoby, nova)
		end
	else
		return
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function presunout(hrac: Player, typ: unknown, ktery: unknown, o: unknown, x: unknown, z: unknown, r: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(ktery) ~= "number" or (r ~= nil and not Stavby.jeOtoceni(r)) then
		return
	end
	local otoceni: number? = if r == nil then nil else Stavby.otoceni(r) -- nil = otoceni zustava
	if typ == "habitat" then
		local h = Tvorove.najitHabitat(data, ktery)
		if not h or Stavenist.bezi(h) then
			return
		end
		if h.puvodni and h.o == o and h.x == x and h.z == z then
			h.r = otoceni or h.r -- stary tesny vybeh se jen otaci, puvodni rozmer mu zustane
			Data.zmeneno(hrac)
			Tvorove.obnovit(hrac)
			return
		end
		if not lze(data, "habitat", o, x, z, "habitat", h.id, h.uroven) then
			return
		end
		h.o, h.x, h.z = o :: number, x :: number, z :: number
		h.r = otoceni or h.r
		h.puvodni = nil
	elseif typ == "zahon" then
		local misto = data.zahony[ktery]
		if not misto or not Stavenist.otevrena(misto) or not lze(data, "zahon", o, x, z, "zahon", ktery, Stavby.velikostFarmy(misto)) then
			return
		end
		misto.o, misto.x, misto.z = o :: number, x :: number, z :: number
		misto.r = otoceni or misto.r
	elseif typ == "arena" then
		local arena = data.arena
		if not arena or Stavenist.bezi(arena) or not lze(data, "arena", o, x, z, "arena", nil, nil, nil, otoceni or Stavby.otoceni(arena.r)) then
			return
		end
		arena.o, arena.x, arena.z = o :: number, x :: number, z :: number
		arena.r = otoceni or arena.r
	elseif typ == "chovna" then
		local chovna = data.chovna
		if not chovna or Stavenist.bezi(chovna) or not lze(data, "chovna", o, x, z, "chovna", nil, nil, nil, otoceni or Stavby.otoceni(chovna.r)) then
			return
		end
		chovna.o, chovna.x, chovna.z = o :: number, x :: number, z :: number
		chovna.r = otoceni or chovna.r
	elseif typ == "dojo" and Config.PROTOTYP.UTOKY then
		local dojo = data.dojo
		if not dojo or Stavenist.bezi(dojo) or not lze(data, "dojo", o, x, z, "dojo", nil, nil, nil, otoceni or Stavby.otoceni(dojo.r)) then
			return
		end
		dojo.o, dojo.x, dojo.z = o :: number, x :: number, z :: number
		dojo.r = otoceni or dojo.r
	elseif typ == "ozdoba" then
		local m = Stavby.ozdoby(data)[ktery]
		if not m or m.o == 0 or not lze(data, "ozdoba", o, x, z, "ozdoba", ktery, Dekorace.index(m.id)) then
			return
		end
		m.o, m.x, m.z = o :: number, x :: number, z :: number
		m.r = otoceni or m.r
	else
		return
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function vylepsit(hrac: Player, id: unknown)
	local data = Tvorove.prijmout(hrac)
	local h = data and Tvorove.najitHabitat(data, id)
	local cena = h and Stavby.cenaVylepseni(h.uroven)
	if not data or not h or not cena or Stavenist.bezi(h) then
		return
	end
	-- Vylepseny habitat je vetsi: musi se na svem miste vejit
	-- Rust stojici stavby pruchod k sousedum nepotrebuje
	if not Stavby.lze(Staveniste.rozlozeni(data :: any), "habitat", h.o, h.x, h.z, "habitat", h.id, h.uroven + 1) then
		return
	end
	Tvorove.usadit(data) -- vydelek do ted se pocita jeste se starym stropem
	if not Data.pridatZlato(hrac, -cena) then
		return
	end
	-- Uroven i velikost se zvednou az na konci (Staveniste.dokoncit), do te doby se v nem jen bydli a nevydelava
	h.stavi = Stavenist.zacit(Stavenist.casVylepseni("habitat", h.uroven), false, os.time())
	if not h.stavi then
		h.uroven += 1
		h.puvodni = nil
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Na farme se zacne pracovat: zrala uroda se predtim sama sklidi a rostouci po dobu stavby pocka
local function zavritFarmu(hrac: Player, data: Data.DataHrace, poradi: number, cas: number, co: string?)
	Farma.sklizet(hrac, data, poradi)
	local pole = data.farma[poradi]
	if pole and pole.plodina ~= "" then
		pole.hotovo += cas
	end
	data.zahony[poradi].stavi = Stavenist.zacit(cas, false, os.time(), co)
end

-- Dalsi stupen vybavy farmy (Plodiny.VYBAVA). Stupen n potrebuje domek aspon urovne n.
local function vybavitFarmu(hrac: Player, data: Data.DataHrace, poradi: number, id: string)
	local farma = data.zahony[poradi]
	local cena = Plodiny.cenaVybavy(farma, id)
	if not cena then
		return -- neznama vybava, nebo uz je nejvyssi stupen
	end
	if Plodiny.urovenFarmy(farma) < Plodiny.urovenProVybavu(farma, id) then
		return
	end
	if chybiNaVejce(data, cena) then
		return
	end
	if not Data.pridatZlato(hrac, -cena) then
		return
	end
	local stary = Plodiny.stupen(farma, id)
	local novy = stary + 1 -- zapise se, az ho stavebnik postavi (Staveniste.dokoncit)
	-- Kropeni zrychli i to, co na farme prave roste: zbyvajici cas se zkrati stejnym pomerem
	local pole = data.farma[poradi]
	if id == "kropeni" and pole and pole.plodina ~= "" then
		local ted = os.time()
		local zbyva = pole.hotovo - ted
		if zbyva > 0 then
			pole.hotovo = ted + math.ceil(zbyva * Plodiny.ucinek(id, novy) / Plodiny.ucinek(id, stary))
		end
	end
	zavritFarmu(hrac, data, poradi, Stavenist.casVybavy(stary), id)
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Vylepseni farmy: domecek o uroven vyssi odemkne dalsi plodinu a pozemek se zvetsi
-- (Stavby.rustFarmy). Co na poli roste, pocka na konec prestavby (zavritFarmu).
-- co = nil nebo "domek" vylepsi domek, "kropeni", "puda" a "strasak" koupi dalsi stupen vybavy farmy.
local function vylepsitFarmu(hrac: Player, poradi: unknown, co: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(poradi) ~= "number" or poradi % 1 ~= 0 then
		return
	end
	local farma = data.zahony[poradi]
	if not farma or not Stavenist.otevrena(farma) then
		return -- nestoji, je zarostla, nebo na ni stavebnik zrovna pracuje
	end
	if co ~= nil and co ~= "domek" then
		if typeof(co) == "string" then
			vybavitFarmu(hrac, data, poradi, co)
		end
		return
	end
	local uroven = Plodiny.urovenFarmy(farma)
	local cena = Plodiny.cenaVylepseni(uroven)
	if not cena then
		return -- uz je na nejvyssi urovni
	end
	if chybiNaVejce(data, cena) then
		return
	end
	if not Data.pridatZlato(hrac, -cena) then
		return
	end
	zavritFarmu(hrac, data, poradi, Stavenist.casVylepseni("zahon", uroven)) -- uroven zvedne az Staveniste.dokoncit
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Hotove stavby hrace: nove se otevrou, rekonstruovane dostanou dalsi uroven. hned = vsechny bez cekani (jen zkouseni).
local function dokoncit(hrac: Player, data: Data.DataHrace, hned: boolean?)
	local ted = os.time()
	if not Staveniste.jeHotovo(data, ted, hned) then
		return
	end
	Tvorove.usadit(data) -- vydelek do ted patri jeste stare urovni
	Staveniste.dokoncit(data, ted, hned)
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Jen Studio (zkusebni nabidka): vsechny stavby jsou hned hotove
function Budovy.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	if RunService:IsStudio() and data then
		dokoncit(hrac, data, true)
	end
end

function Budovy.start()
	assert(#Config.BUDOVY.ZAHONY == Plodiny.POCET_POLI, "Config.BUDOVY.ZAHONY musi mit cenu pro kazdy zahon")
	assert(#Config.HABITATY.VYLEPSENI == Stavby.NEJVIC_UROVEN - 1, "Config.HABITATY.VYLEPSENI musi mit cenu pro kazdou dalsi uroven")
	assert(#Config.HABITATY.STRANA == Stavby.NEJVIC_UROVEN, "Config.HABITATY.STRANA musi mit hodnotu pro kazdou uroven")
	assert(#Config.HABITATY.MINUT == Stavby.NEJVIC_UROVEN, "Config.HABITATY.MINUT musi mit hodnotu pro kazdou uroven")
	assert(Uroda.UROVNI == Plodiny.NEJVIC_UROVEN, "Uroda musi mit domek pro kazdou uroven farmy")
	assert(Config.FARMA.STARA_UROVEN <= Plodiny.NEJVIC_UROVEN, "Config.FARMA.STARA_UROVEN musi byt uroven, kterou farma ma")
	for _, v in Plodiny.VYBAVA do
		assert(#v.ceny == #v.ucinek and #v.ceny <= Plodiny.NEJVIC_UROVEN, "Vybava farmy musi mit cenu i ucinek pro kazdy stupen")
	end
	for _, plodina in Plodiny.SEZNAM do
		assert(plodina.uroven >= 1 and plodina.uroven <= Plodiny.NEJVIC_UROVEN, "Plodina musi jit zasadit na nektere urovni farmy")
	end
	assert(Stavby.ARENA == Arena.STRANA, "Stavby.ARENA musi byt stejna jako Arena.STRANA")
	assert(Stavby.CHOVNA == Chovna.STRANA, "Stavby.CHOVNA musi byt stejna jako Chovna.STRANA")
	Tvorove.pridatStavitele(postavitRuiny)
	Tvorove.pridatStavitele(postavitArenu)
	Tvorove.pridatStavitele(function(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
		postavitChovnu(data, ostrov)
	end)
	-- Jednou za sekundu: stavby, kterym vyprsel cas, a konec cekani v chovne (jestli uz nema v hnizde lezet vejce).
	-- Kdyz ano, postavi ho a posle hraci novy stav (teprve ted se dozvi druh).
	task.spawn(function()
		while true do
			task.wait(1)
			for _, hrac in Players:GetPlayers() do
				local data = Data.data(hrac)
				local ostrov = Ostrovy.ostrovHrace(hrac)
				if data then
					dokoncit(hrac, data)
				end
				if data and data.krizeni and data.chovna and ostrov and ostrov.platny and postavitChovnu(data, ostrov) then
					Tvorove.obnovit(hrac)
				end
			end
		end
	end)
	Sit.zprava("Postavit").OnServerEvent:Connect(postavit)
	Sit.zprava("Presunout").OnServerEvent:Connect(presunout)
	Sit.zprava("Habitat").OnServerEvent:Connect(vylepsit)
	Sit.zprava("Farma").OnServerEvent:Connect(vylepsitFarmu)
end

return Budovy
