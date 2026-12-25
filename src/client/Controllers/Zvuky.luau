--!strict
-- Zvuky hlavnich cinnosti. Jen na klientovi: poslouchame stav ze serveru a porovnavame ho s minulym.
-- Zvuky jsou z knihovny Roblox (Pro Sound Effects) a stare zvuky Roblox.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Sit = require(ReplicatedStorage.Shared.Sit)

local hrac = Players.LocalPlayer

type Popis = { zvuk: string, hlasitost: number, rychlost: number }

local ZVUKY: { [string]: Popis } = {
	-- Tlacitka: stisk cvakne hloubeji hned pri zmacknuti, klik vys pri pusteni, dohromady "tik-tak" vypinace
	klik = { zvuk = "rbxassetid://9119717523", hlasitost = 1.1, rychlost = 1.35 },
	stisk = { zvuk = "rbxassetid://9119717529", hlasitost = 0.8, rychlost = 0.95 },
	najeti = { zvuk = "rbxassetid://9119717523", hlasitost = 0.14, rychlost = 1.9 },
	nejde = { zvuk = "rbxassetid://9119717529", hlasitost = 1, rychlost = 0.55 }, -- klepnuti, ktere ted nejde
	tuk = { zvuk = "rbxassetid://12221976", hlasitost = 0.35, rychlost = 1 }, -- drobne tuknuti ve svete (odraz, splasnuti)
	zlato = { zvuk = "rbxassetid://9113849492", hlasitost = 0.5, rychlost = 1.15 },
	lihnuti = { zvuk = "rbxassetid://9116394545", hlasitost = 0.7, rychlost = 1 },
	level = { zvuk = "rbxassetid://9116394876", hlasitost = 0.6, rychlost = 1.3 },
	rust = { zvuk = "rbxassetid://9116394876", hlasitost = 0.8, rychlost = 0.85 }, -- dorostl do dalsi faze: stejny zvuk hloubeji
	stavba = { zvuk = "rbxassetid://9120914507", hlasitost = 0.5, rychlost = 0.8 },
	sklizen = { zvuk = "rbxassetid://9120914507", hlasitost = 0.4, rychlost = 1.5 },
	-- Farma (Controllers/Farmy a Sber): kazdy sebrany plod cinkne o kousek vys, vzacna uroda ma vlastni znelku
	plod = { zvuk = "rbxassetid://12221976", hlasitost = 0.4, rychlost = 1.3 },
	vzacna = { zvuk = "rbxassetid://9116394876", hlasitost = 0.7, rychlost = 1.45 }, -- na poli se objevil obri nebo zlaty plod
	vzacnaSklizen = { zvuk = "rbxassetid://9114898840", hlasitost = 0.6, rychlost = 1.35 },
	vyhra = { zvuk = "rbxassetid://9114898840", hlasitost = 0.6, rychlost = 1 },
	prohra = { zvuk = "rbxassetid://9120914507", hlasitost = 0.5, rychlost = 0.5 },
	-- Nove udalosti z 20. 12.: stejne zvuky v jine vysce, zadny novy asset
	most = { zvuk = "rbxassetid://9120914507", hlasitost = 0.55, rychlost = 1.2 }, -- zaplaceny usek mostu
	ostrov = { zvuk = "rbxassetid://9114898840", hlasitost = 0.65, rychlost = 1.2 }, -- most je volny, dalsi ostrov odemceny
	krizeni = { zvuk = "rbxassetid://9116394545", hlasitost = 0.55, rychlost = 0.75 }, -- rodice odesli do chovny
	vejceHotovo = { zvuk = "rbxassetid://9116394876", hlasitost = 0.7, rychlost = 1.6 }, -- v chovne lezi vejce
	vejceVyzvednuto = { zvuk = "rbxassetid://9113849492", hlasitost = 0.55, rychlost = 0.85 },
	vylepseni = { zvuk = "rbxassetid://9116394876", hlasitost = 0.65, rychlost = 1.05 }, -- farma na dalsi urovni
	dosed = { zvuk = "rbxassetid://9120914507", hlasitost = 0.35, rychlost = 1.35 }, -- presunuta stavba dosedla
	-- Scena lihnuti (Controllers/Lihnuti): praskliny tikaji, pri vybuchu skorapky hraje `lihnuti`
	prasklina = { zvuk = "rbxassetid://12221976", hlasitost = 0.45, rychlost = 1.7 },
	-- Krmeni ve vybehu (Controllers/Krmeni): mazlicek sni bobuli. Zvuky `level` a `rust` hraje tamtez.
	krmeni = { zvuk = "rbxassetid://12221976", hlasitost = 0.5, rychlost = 0.6 },
	-- Souboj v arene (Controllers/Zapas hraje zvuk ve chvili zasahu, ne pri prichodu zpravy)
	uder = { zvuk = "rbxassetid://9120914507", hlasitost = 0.45, rychlost = 1.6 },
	uderSilny = { zvuk = "rbxassetid://9120914507", hlasitost = 0.8, rychlost = 1 }, -- vyhoda zivlu: hlubsi a hlasitejsi
	uderSlaby = { zvuk = "rbxassetid://12221976", hlasitost = 0.4, rychlost = 0.75 }, -- nevyhoda: jen tuknuti
	boss = { zvuk = "rbxassetid://9114898840", hlasitost = 0.6, rychlost = 0.6 }, -- nastup bosse: vitezna znelka o oktavu niz
}

type Habitat = { id: number, uroven: number, zlato: number, prijem: number?, strop: number?, o: number?, x: number?, z: number? }
type Misto = { o: number, x: number, z: number, uroven: number? }
type Stav = {
	habitaty: { Habitat },
	zahony: { Misto }?,
	arena: Misto?,
	chovna: Misto?,
	dojo: Misto?,
	mosty: { number }?,
	krizeni: { druh: string? }?, -- druh je znamy az u hotoveho vejce
	zony: { number }?,
	lihenStoji: boolean?,
	zahonu: number?,
	tvorove: { { id: number, druh: string, level: number, xp: number } },
	nasbirano: number,
	jidlo: number,
}

local Zvuky = {}

local prehravace: { [string]: AudioPlayer } = {}

-- vyska = nasobek rychlosti zvuku (vyssi ton), bez udani zakladni
function Zvuky.hrat(jmeno: string, vyska: number?)
	local prehravac = prehravace[jmeno]
	if prehravac then
		prehravac.PlaybackSpeed = ZVUKY[jmeno].rychlost * (vyska or 1)
		prehravac.TimePosition = 0
		prehravac:Play()
	end
end

-- Tiche tuknuti, kdyz mys prejede na dalsi tlacitko (prst nenajizdi). Pri rychlem prejeti nedrnci.
local posledniNajeti = 0
function Zvuky.najeti()
	local ted = os.clock()
	if ted - posledniNajeti > 0.05 and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		posledniNajeti = ted
		Zvuky.hrat("najeti", 0.95 + math.random() * 0.1)
	end
end

-- Utne zvuk, ktery jeste zni (preskocena nebo zavrena promena, client/Evoluce)
function Zvuky.zastavit(jmeno: string)
	local prehravac = prehravace[jmeno]
	if prehravac then
		prehravac:Stop()
	end
end

-- Soucet urovni habitatu: stoupne po stavbe noveho habitatu i po vylepseni
local function urovni(habitaty: { Habitat }): number
	local n = 0
	for _, h in habitaty do
		n += h.uroven
	end
	return n
end

-- Vybral hrac zlato z nektere pokladny? Stav chodi jen po udalostech a mezi nimi zlato roste, proto
-- starou pokladnu dopocitame stejne jako Controllers/Efekty (prijem za sekundu, nejvys do stropu).
-- Vyber pokladnu vynuluje, mensi pokles (zaokrouhleni odhadu) vyber neni.
local function vybrano(stary: Stav, novy: Stav, ubehlo: number): boolean
	if stary.nasbirano - novy.nasbirano >= 1 then
		return true -- zlato mimo habitaty (stare profily)
	end
	local driv: { [number]: Habitat } = {}
	for _, h in stary.habitaty do
		driv[h.id] = h
	end
	for _, h in novy.habitaty do
		local predtim = driv[h.id]
		if predtim then
			local bylo = predtim.zlato
			if predtim.prijem and predtim.strop then
				bylo = math.max(bylo, math.min(predtim.strop, bylo + ubehlo * predtim.prijem))
			end
			if h.zlato < 1 and bylo - h.zlato >= 1 then
				return true
			end
		end
	end
	return false
end

-- Kolik parcel lezi na ostrovech, ktere hrac ma (-2 = ostrov nema, Zony.BEZ_OSTROVA). Pole zon ma od
-- mnoziny ostrovu vzdy stejnou delku, novy ostrov se proto nepozna podle delky.
local function parcelHrace(zony: { number }?): number
	local pocet = 0
	for _, stav in zony or {} do
		if stav ~= -2 then
			pocet += 1
		end
	end
	return pocet
end

-- Soucet stavu zon: po uklizeni kusu klesne, po koupi zony stoupne
local function soucet(seznam: { number }?): number
	local n = 0
	for _, polozka in seznam or {} do
		n += polozka
	end
	return n
end

-- Koupil hrac usek mostu? (-1 = nekoupeny, viz Shared.Mosty)
local function koupenUsek(stary: Stav, novy: Stav): boolean
	local driv = stary.mosty or {}
	for i, stavUseku in novy.mosty or {} do
		if driv[i] == -1 and stavUseku ~= -1 then
			return true
		end
	end
	return false
end

-- Ubyl kus zavalu na koupenem useku mostu? (cislo useku jsou bity zbylych kusu, 0 = cisty)
local function uklizenKusMostu(stary: Stav, novy: Stav): boolean
	local driv = stary.mosty or {}
	for i, stavUseku in novy.mosty or {} do
		local predtim = driv[i]
		if predtim and predtim > 0 and stavUseku >= 0 and stavUseku < predtim then
			return true
		end
	end
	return false
end

-- Soucet urovni farem: stoupne po vylepseni (nova farma zvysi i pocet, ta ma zvuk stavby)
local function urovniFarem(zahony: { Misto }?): number
	local n = 0
	for _, z in zahony or {} do
		n += z.uroven or 1
	end
	return n
end

local function jinde(a: Misto?, b: Misto?): boolean
	return a ~= nil and b ~= nil and (a.o ~= b.o or a.x ~= b.x or a.z ~= b.z)
end

-- Presunul hrac nekterou stavbu?
local function presunuto(stary: Stav, novy: Stav): boolean
	if jinde(stary.arena, novy.arena) or jinde(stary.chovna, novy.chovna) or jinde(stary.dojo, novy.dojo) then
		return true
	end
	local farmy = stary.zahony or {}
	for i, z in novy.zahony or {} do
		if jinde(farmy[i], z) then
			return true
		end
	end
	local driv: { [number]: Habitat } = {}
	for _, h in stary.habitaty do
		driv[h.id] = h
	end
	for _, h in novy.habitaty do
		local predtim = driv[h.id]
		if predtim and predtim.x ~= nil and (predtim.o ~= h.o or predtim.x ~= h.x or predtim.z ~= h.z) then
			return true
		end
	end
	return false
end

function Zvuky.start()
	local gui = hrac:WaitForChild("PlayerGui")
	local slozka = Instance.new("Folder")
	slozka.Name = "Sounds"
	slozka.Parent = gui
	local vystup = Instance.new("AudioDeviceOutput")
	vystup.Parent = slozka
	for jmeno, popis in ZVUKY do
		local prehravac = Instance.new("AudioPlayer")
		prehravac.Name = jmeno
		prehravac.Asset = popis.zvuk
		prehravac.Volume = popis.hlasitost
		prehravac.PlaybackSpeed = popis.rychlost
		prehravac.Parent = slozka
		local drat = Instance.new("Wire")
		drat.SourceInstance = prehravac
		drat.TargetInstance = vystup
		drat.Parent = prehravac
		prehravace[jmeno] = prehravac
	end

	-- Klik na kazde tlacitko v rozhrani hry
	local function pripojit(prvek: Instance)
		if prvek:IsA("GuiButton") then
			prvek.Activated:Connect(function()
				Zvuky.hrat("klik")
			end)
			if prvek.Name ~= "Shade" then -- ztmaveny svet kolem okna neni tlacitko
				prvek.MouseButton1Down:Connect(function()
					Zvuky.hrat("stisk")
				end)
				prvek.MouseEnter:Connect(Zvuky.najeti)
			end
		end
	end
	for _, jmeno in { "Hud", "Harbor", "Sails", "IslandBuilder" } do
		task.spawn(function()
			local okno = gui:WaitForChild(jmeno, 30)
			if okno then
				for _, prvek in okno:GetDescendants() do
					pripojit(prvek)
				end
				okno.DescendantAdded:Connect(pripojit)
			end
		end)
	end

	-- Zmeny stavu: nejvyraznejsi udalost vyhrava, at nehraje vic zvuku pres sebe
	local minuly: Stav? = nil
	local minulyCas = os.clock()
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		local stary = minuly
		local ubehlo = os.clock() - minulyCas
		minuly = novy
		minulyCas = os.clock()
		if not stary then
			return
		end
		local levely: { [number]: number } = {}
		for _, tvor in stary.tvorove do
			levely[tvor.id] = tvor.level
		end
		local povyseni = false
		for _, tvor in novy.tvorove do
			local predtim = levely[tvor.id]
			if predtim and tvor.level > predtim then
				povyseni = true
			end
		end
		local kPred, kPo = stary.krizeni, novy.krizeni
		-- Novy mazlicek nema zvuk tady: `lihnuti` hraje scena u veze ve chvili, kdy pukne skorapka (Controllers/Lihnuti)
		-- Povyseni a dorustani take ne: `level` a `rust` hraje Controllers/Krmeni ve chvili, kdy je to ve vybehu videt
		if #novy.tvorove > #stary.tvorove or povyseni then
			return
		elseif parcelHrace(novy.zony) > parcelHrace(stary.zony) then
			Zvuky.hrat("ostrov") -- posledni usek mostu je volny
		elseif koupenUsek(stary, novy) then
			Zvuky.hrat("most")
		elseif kPred and kPo and kPred.druh == nil and kPo.druh ~= nil then
			Zvuky.hrat("vejceHotovo")
		elseif kPo and not kPred then
			Zvuky.hrat("krizeni")
		elseif kPred and not kPo then
			Zvuky.hrat("vejceVyzvednuto")
		elseif urovni(novy.habitaty) > urovni(stary.habitaty)
			or (novy.zahonu or 0) > (stary.zahonu or 0)
			or (novy.lihenStoji == true and stary.lihenStoji == false)
			or (novy.arena ~= nil and stary.arena == nil)
			or (novy.chovna ~= nil and stary.chovna == nil)
			or (novy.dojo ~= nil and stary.dojo == nil)
		then
			Zvuky.hrat("stavba")
		elseif (novy.zahonu or 0) == (stary.zahonu or 0) and urovniFarem(novy.zahony) > urovniFarem(stary.zahony) then
			Zvuky.hrat("vylepseni")
		elseif presunuto(stary, novy) then
			Zvuky.hrat("dosed")
		elseif soucet(novy.zony) < soucet(stary.zony) or uklizenKusMostu(stary, novy) then
			Zvuky.hrat("sklizen") -- uklizeny kus neporadku (i kdyz ho uklidil host)
		elseif novy.jidlo > stary.jidlo then
			Zvuky.hrat("sklizen")
		elseif vybrano(stary, novy, ubehlo) then
			Zvuky.hrat("zlato")
		end
	end)

	-- Vyhru, prohru a udery souboje hraje Controllers/Zapas spolu s pohybem v arene
end

return Zvuky
