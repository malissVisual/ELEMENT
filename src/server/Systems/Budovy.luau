--!strict
-- Budovy (zadani autora 19. 12.): hrad lihne stoji od zacatku, habitaty a zahony farmy stavi hrac
-- volne na ostrove v rezimu Build. O miste, cene a vlastnictvi rozhoduje server podle Shared.Stavby.
--   Postavit("habitat", zivel, ostrov, x, z)   Postavit("zahon", nil, ostrov, x, z)
--   Presunout("habitat", id, ostrov, x, z)     Presunout("zahon", poradi, ostrov, x, z)
--   Habitat(id) vylepsi habitat o uroven
--   Farma(poradi) vylepsi farmu o uroven a tim odemkne dalsi plodinu
--   Postavit("arena", nil, ostrov, x, z)       Presunout("arena", 1, ostrov, x, z)
--   Postavit("chovna", nil, ostrov, x, z)      Presunout("chovna", 1, ostrov, x, z)
-- Arena (zadani autora 20. 12.) je jedna na hrace a bez ni se ve vezi nebojuje (Systems/Souboje).
-- Chovna (tehoz dne) je jedna na hrace a bez ni se nekrizi (krizeni samo ridi Systems/Tvorove).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Players = game:GetService("Players")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Chovna = require(ReplicatedStorage.Shared.Chovna)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Budovy = {}

-- Hrac bez mazlicka a bez vejce si musi nechat zlato na prvni vejce.
-- Neplati pro toho, kdo ma prvni vejce zdarma jeste pred sebou nebo v naruci.
local function chybiNaVejce(data: Data.DataHrace, cena: number): boolean
	return #data.tvorove == 0 and Data.vajec(data) == 0 and data.startHotov and data.nese == "" and data.zlato - cena < Druhy.MIN_CENA
end

-- Arena na ostrove: model Arena v obsahu ostrova. Stavi se znovu jen po stavbe nebo presunu
-- (atribut Misto), jinak zustava stat. Pred branou je neviditelny dil ArenaDoor, ke kteremu si
-- klient majitele prida vyzvu Battle (Controllers/Arena).
local function postavitArenu(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local stara = ostrov.obsah:FindFirstChild("Arena")
	local kde = data.arena
	local klic = if kde then `{kde.o}:{kde.x}:{kde.z}` else ""
	if stara and stara:GetAttribute("Misto") == klic then
		return
	end
	if stara then
		stara:Destroy()
	end
	if not kde then
		return
	end
	local misto = Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z)
	local model = Arena.postavit(ostrov.obsah, misto)
	model:SetAttribute("Misto", klic)
	local dvere = Instance.new("Part")
	dvere.Name = "ArenaDoor"
	dvere.Size = Vector3.new(4, 4, 1)
	dvere.CFrame = misto * CFrame.new(0, 2.5, -Arena.STRANA / 2 - 0.5)
	dvere.Transparency = 1
	dvere.Anchored = true
	dvere.CanCollide = false
	dvere.CanTouch = false
	dvere.CanQuery = false
	dvere.Parent = model
end

-- Chovna na ostrove: model BreedingDen v obsahu ostrova (stavi se znovu jen po stavbe nebo presunu)
-- a v nem stav krizeni: rodice se srdci, nebo hotove vejce. Pred dvorkem je neviditelny dil DenDoor,
-- ke kteremu si klient majitele prida vyzvu (Controllers/ChovnaVyzva). Atribut Vejce rika klientovi,
-- ze vejce ceka na vyzvednuti. Vola se pri kazde obnove ostrova a jednou za sekundu (konec cekani).
-- Vraci true, kdyz se stav krizeni v modelu zmenil.
local function postavitChovnu(data: Data.DataHrace, ostrov: Ostrovy.Ostrov): boolean
	local stara = ostrov.obsah:FindFirstChild("BreedingDen")
	local kde = data.chovna
	local klic = if kde then `{kde.o}:{kde.x}:{kde.z}` else ""
	local model: Model? = if stara and stara:IsA("Model") and stara:GetAttribute("Misto") == klic then stara else nil
	if stara and not model then
		stara:Destroy()
	end
	if not kde then
		return false
	end
	if not model then
		local misto = Stavby.svet(ostrov.povrch, kde.o, kde.x, kde.z)
		local nova = Chovna.postavit(ostrov.obsah, misto)
		nova:SetAttribute("Misto", klic)
		local dvere = Instance.new("Part")
		dvere.Name = "DenDoor"
		dvere.Size = Vector3.new(4, 4, 1)
		dvere.CFrame = misto * CFrame.new(0, 2.5, -Chovna.STRANA / 2 - 0.5)
		dvere.Transparency = 1
		dvere.Anchored = true
		dvere.CanCollide = false
		dvere.CanTouch = false
		dvere.CanQuery = false
		dvere.Parent = nova
		model = nova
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

local function postavit(hrac: Player, typ: unknown, zivel: unknown, o: unknown, x: unknown, z: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data then
		return
	end
	if typ == "habitat" then
		if not Stavby.jeElement(zivel) or not Stavby.lze(data :: any, "habitat", o, x, z) then
			return
		end
		local element = zivel :: string
		if #data.tvorove == 0 and not pasujeNaVejce(data, element) then
			return
		end
		if not Data.pridatZlato(hrac, -Stavby.cenaHabitatu(#data.habitaty)) then
			return
		end
		table.insert(data.habitaty, { id = data.dalsiHabitat, element = element, uroven = 1, o = o :: number, x = x :: number, z = z :: number, zlato = 0 })
		data.dalsiHabitat += 1
	elseif typ == "zahon" then
		local cena = Config.BUDOVY.ZAHONY[#data.zahony + 1]
		if not cena or #data.zahony >= Plodiny.POCET_POLI or not Stavby.lze(data :: any, "zahon", o, x, z) then
			return
		end
		if chybiNaVejce(data, cena) then
			return
		end
		if not Data.pridatZlato(hrac, -cena) then
			return
		end
		table.insert(data.zahony, { o = o :: number, x = x :: number, z = z :: number, uroven = 1 })
	elseif typ == "arena" then
		-- Jedna na hrace. Stary profil ji muze mit v zasobe (arenaZdarma), pak je za 0.
		if data.arena or not Stavby.lze(data :: any, "arena", o, x, z) then
			return
		end
		local cena = if data.arenaZdarma then 0 else Config.BUDOVY.ARENA
		if cena > 0 and chybiNaVejce(data, cena) then
			return
		end
		if not Data.pridatZlato(hrac, -cena) then
			return
		end
		data.arena = { o = o :: number, x = x :: number, z = z :: number }
		data.arenaZdarma = false
	elseif typ == "chovna" then
		-- Jedna na hrace. Stary profil ji muze mit v zasobe (chovnaZdarma), pak je za 0.
		if data.chovna or not Stavby.lze(data :: any, "chovna", o, x, z) then
			return
		end
		local cena = if data.chovnaZdarma then 0 else Config.BUDOVY.CHOVNA
		if cena > 0 and chybiNaVejce(data, cena) then
			return
		end
		if not Data.pridatZlato(hrac, -cena) then
			return
		end
		data.chovna = { o = o :: number, x = x :: number, z = z :: number }
		data.chovnaZdarma = false
	else
		return
	end
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function presunout(hrac: Player, typ: unknown, ktery: unknown, o: unknown, x: unknown, z: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(ktery) ~= "number" then
		return
	end
	if typ == "habitat" then
		local h = Tvorove.najitHabitat(data, ktery)
		if not h or not Stavby.lze(data :: any, "habitat", o, x, z, "habitat", h.id, h.uroven) then
			return
		end
		h.o, h.x, h.z = o :: number, x :: number, z :: number
		h.puvodni = nil
	elseif typ == "zahon" then
		local misto = data.zahony[ktery]
		if not misto or not Stavby.lze(data :: any, "zahon", o, x, z, "zahon", ktery) then
			return
		end
		misto.o, misto.x, misto.z = o :: number, x :: number, z :: number
	elseif typ == "arena" then
		local arena = data.arena
		if not arena or not Stavby.lze(data :: any, "arena", o, x, z, "arena") then
			return
		end
		arena.o, arena.x, arena.z = o :: number, x :: number, z :: number
	elseif typ == "chovna" then
		local chovna = data.chovna
		if not chovna or not Stavby.lze(data :: any, "chovna", o, x, z, "chovna") then
			return
		end
		chovna.o, chovna.x, chovna.z = o :: number, x :: number, z :: number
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
	if not data or not h or not cena then
		return
	end
	-- Vylepseny habitat je vetsi: musi se na svem miste vejit
	if not Stavby.lze(data :: any, "habitat", h.o, h.x, h.z, "habitat", h.id, h.uroven + 1) then
		return
	end
	Tvorove.usadit(data) -- vydelek do ted se pocita jeste se starym stropem
	if not Data.pridatZlato(hrac, -cena) then
		return
	end
	h.uroven += 1
	h.puvodni = nil
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Vylepseni farmy: domecek o uroven vyssi odemkne dalsi plodinu. Pudorys se nemeni
-- a to, co na poli prave roste, zustava (pole `farma` se nemeni).
local function vylepsitFarmu(hrac: Player, poradi: unknown)
	local data = Tvorove.prijmout(hrac)
	if not data or typeof(poradi) ~= "number" or poradi % 1 ~= 0 then
		return
	end
	local farma = data.zahony[poradi]
	if not farma then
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
	farma.uroven = uroven + 1
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

function Budovy.start()
	assert(#Config.BUDOVY.ZAHONY == Plodiny.POCET_POLI, "Config.BUDOVY.ZAHONY musi mit cenu pro kazdy zahon")
	assert(#Config.HABITATY.VYLEPSENI == Stavby.NEJVIC_UROVEN - 1, "Config.HABITATY.VYLEPSENI musi mit cenu pro kazdou dalsi uroven")
	assert(#Config.HABITATY.STRANA == Stavby.NEJVIC_UROVEN, "Config.HABITATY.STRANA musi mit hodnotu pro kazdou uroven")
	assert(#Config.HABITATY.MINUT == Stavby.NEJVIC_UROVEN, "Config.HABITATY.MINUT musi mit hodnotu pro kazdou uroven")
	for _, plodina in Plodiny.SEZNAM do
		assert(plodina.uroven >= 1 and plodina.uroven <= Plodiny.NEJVIC_UROVEN, "Plodina musi jit zasadit na nektere urovni farmy")
	end
	assert(Stavby.ARENA == Arena.STRANA, "Stavby.ARENA musi byt stejna jako Arena.STRANA")
	assert(Stavby.CHOVNA == Chovna.STRANA, "Stavby.CHOVNA musi byt stejna jako Chovna.STRANA")
	Tvorove.pridatStavitele(postavitArenu)
	Tvorove.pridatStavitele(function(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
		postavitChovnu(data, ostrov)
	end)
	-- Konec cekani v chovne: jednou za sekundu se podiva, jestli uz nema v hnizde lezet vejce.
	-- Kdyz ano, postavi ho a posle hraci novy stav (teprve ted se dozvi druh).
	task.spawn(function()
		while true do
			task.wait(1)
			for _, hrac in Players:GetPlayers() do
				local data = Data.data(hrac)
				local ostrov = Ostrovy.ostrovHrace(hrac)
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
