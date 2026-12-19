--!strict
-- Tvorove (dny 6 az 8): obchod s vajicky, lihen s casovacem,
-- tvorove na ostrove a jejich vydelek (i kdyz hrac neni ve hre).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Texty = require(ReplicatedStorage.Shared.Texty)
local TideKit = require(ReplicatedStorage.Shared.TideKit)
local HomeKit = require(ReplicatedStorage.Shared.HomeKit)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Tvary = require(ReplicatedStorage.Shared.Tvary)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Passy = require(script.Parent.Passy)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Krajina = require(ReplicatedStorage.Shared.Krajina)

local Tvorove = {}

local MIN_MEZI_ZPRAVAMI = 0.15 -- sekund, ochrana proti zahlceni serveru
local posledniZprava: { [Player]: number } = {}

local NA_VYSKU = CFrame.Angles(0, 0, math.rad(90))

-- Zlato za sekundu od vsech tvoru hrace
local function prijemZaSekundu(data: Data.DataHrace): number
	local zaMinutu = 0
	for _, tvor in data.tvorove do
		local druh = Druhy.najit(tvor.druh)
		if druh then
			zaMinutu += Druhy.prijem(druh, tvor.level)
		end
	end
	return zaMinutu / 60
end

-- Pripocita vydelek od posledniho pocitani do "nasbirano".
-- Volat pred kazdou zmenou tvoru a pred vyberem.
local function usadit(data: Data.DataHrace)
	local ted = os.time()
	local sekund = math.clamp(ted - data.vyberOd, 0, Config.TVOROVE.MAX_HODIN_OFFLINE * 3600)
	data.nasbirano += sekund * prijemZaSekundu(data)
	data.vyberOd = ted
end

-- Dalsi systemy (farma) si sem pridaji, co stavi na ostrove
local stavitele: { (data: Data.DataHrace, ostrov: Ostrovy.Ostrov) -> () } = {}

function Tvorove.pridatStavitele(funkce: (data: Data.DataHrace, ostrov: Ostrovy.Ostrov) -> ())
	table.insert(stavitele, funkce)
end

-- Za jak dlouho se vylihne vejce daneho druhu (s passem Rychle lihnuti za polovinu)
local function casLihnuti(hrac: Player, druh: Druhy.Druh): number
	return if Passy.ma(hrac, "RYCHLE_LIHNUTI") then math.ceil(druh.casLihnuti / 2) else druh.casLihnuti
end

-- Cislo volne lihne (1 nebo 2), nebo nil, kdyz jsou plne. Druha lihen je jen s passem.
local function volnaLihen(hrac: Player, data: Data.DataHrace): number?
	if not data.lihenStoji then
		return nil -- lihen si hrac nejdriv postavi (system Budovy)
	end
	if not data.lihen then
		return 1
	end
	if not data.lihen2 and Passy.ma(hrac, "DRUHA_LIHEN") then
		return 2
	end
	return nil
end

-- Smi hrac dostat dalsi vejce? Kazde vejce potrebuje volnou lihen a vlastni volny vybeh.
-- staciTrava = true: staci i misto, kde se vybeh da postavit (odmena z veze).
function Tvorove.muzeVejce(hrac: Player, data: Data.DataHrace, staciTrava: boolean?): boolean
	if not volnaLihen(hrac, data) then
		return false
	end
	local mist = 0
	for pozemek, hodnota in data.pozemky do
		-- Trava se pocita jen v uklizene zone, jinde se vybeh postavit neda
		if hodnota == 0 or (staciTrava and hodnota == -1 and Zony.uklizena(data.zony, Zony.zona(pozemek))) then
			mist += 1
		end
	end
	local vajec = (if data.lihen then 1 else 0) + (if data.lihen2 then 1 else 0)
	return mist > vajec
end

-- Da vejce do volne lihne. Vraci false, kdyz pro nej neni misto.
function Tvorove.datVejce(hrac: Player, data: Data.DataHrace, druh: Druhy.Druh, staciTrava: boolean?): boolean
	local cislo = volnaLihen(hrac, data)
	if not cislo or not Tvorove.muzeVejce(hrac, data, staciTrava) then
		return false
	end
	local vejce: Data.Lihen = { druh = druh.id, konec = os.time() + casLihnuti(hrac, druh) }
	if cislo == 1 then
		data.lihen = vejce
	else
		data.lihen2 = vejce
	end
	return true
end

local function stavLihne(lihen: Data.Lihen?): { druh: string, zbyva: number }?
	return if lihen then { druh = lihen.druh, zbyva = math.max(0, lihen.konec - os.time()) } else nil
end

local function poslatStav(hrac: Player)
	local data = Data.data(hrac)
	if not data then
		return
	end
	usadit(data)
	local farma = {}
	for i, pole in data.farma do
		farma[i] = { plodina = pole.plodina, zbyva = math.max(0, pole.hotovo - os.time()) }
	end
	Sit.zprava("Stav"):FireClient(hrac, {
		tvorove = data.tvorove,
		pozemky = data.pozemky,
		zony = data.zony,
		startHotov = data.startHotov,
		nese = data.nese,
		lihenStoji = data.lihenStoji,
		zahonu = data.zahonu,
		lihen = stavLihne(data.lihen),
		lihen2 = stavLihne(data.lihen2),
		nasbirano = data.nasbirano,
		prijem = prijemZaSekundu(data),
		jidlo = data.jidlo,
		patro = data.patro,
		farma = farma,
		objevene = data.objevene,
	})
end

------------------------------------------------------------------------
-- Vzhled na ostrove
------------------------------------------------------------------------

local function cast(tvar: Enum.PartType, velikost: Vector3, umisteni: CFrame, barva: Color3, material: Enum.Material, rodic: Instance): Part
	local dil = Instance.new("Part")
	dil.Shape = tvar
	dil.Size = velikost
	dil.CFrame = umisteni
	dil.Color = barva
	dil.Material = material
	dil.Anchored = true
	dil.CanCollide = false
	dil.TopSurface = Enum.SurfaceType.Smooth
	dil.BottomSurface = Enum.SurfaceType.Smooth
	dil.Parent = rodic
	return dil
end

local function stitek(text: string, vyska: number, rodic: BasePart)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(10, 1.6)
	tabule.StudsOffset = Vector3.new(0, vyska, 0)
	tabule.MaxDistance = 120
	tabule.Parent = rodic
	local napis = Instance.new("TextLabel")
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	napis.TextScaled = true
	napis.TextColor3 = Color3.new(1, 1, 1)
	napis.Text = text
	napis.Parent = tabule
	local velikostPisma = Instance.new("UITextSizeConstraint")
	velikostPisma.MinTextSize = 8
	velikostPisma.MaxTextSize = 21
	velikostPisma.Parent = napis
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = Color3.fromRGB(30, 30, 30)
	obrys.Parent = napis
end

-- Pri 1,22 (navrh sady) byl tvor z herni kamery vysoky jen asi 40 px, proto je vetsi.
local MERITKO_VZHLEDU = 1.9

-- Tvor ve vybehu. Vzhled je ze sady TideKit (art/TideKit), druh bez modelu dostane kouli s rohy.
local function postavitTvora(tvor: Data.Tvor, druh: Druhy.Druh, misto: CFrame, rodic: Instance)
	local model = Instance.new("Model")
	model.Name = "Tvor_" .. tvor.id
	local velikost = 1 + (tvor.level - 1) * 0.06
	local s = 3.2 * velikost

	-- Okoli podle prvniho zivlu. Horni plocha je pro vsechny druhy ve vysce 0.3.
	local domov = HomeKit.create(druh.elementy[1], misto, 1)
	if domov then
		domov.Parent = model
	else
		local podstavec = cast(Enum.PartType.Cylinder, Vector3.new(0.3, 8, 8), misto * CFrame.new(0, 0.15, 0) * NA_VYSKU, Druhy.BARVY_ELEMENTU[druh.elementy[1]], Enum.Material.SmoothPlastic, model)
		podstavec.Name = "Vybeh"
	end

	local vzhled = Tvary.elipsoidy(TideKit.create(druh.id, misto * CFrame.new(0, 0.3, 0), MERITKO_VZHLEDU * velikost))
	local hlavaVzhledu = vzhled and vzhled:FindFirstChild("Head")
	if vzhled and hlavaVzhledu and hlavaVzhledu:IsA("BasePart") then
		vzhled.Name = "Vzhled"
		vzhled.Parent = model
		-- Stitek nad nejvyssim dilem (nekdo ma hlavu nizko pod krunyrem nebo hrebenem)
		local stred, rozmery = vzhled:GetBoundingBox()
		local vrch = stred.Position.Y + rozmery.Y / 2
		stitek(Texty.level(druh.jmeno, tvor.level), vrch - hlavaVzhledu.Position.Y + 1.3, hlavaVzhledu)
		model.Parent = rodic
		return
	end

	local telo = cast(Enum.PartType.Ball, Vector3.one * s, misto * CFrame.new(0, 0.3 + s / 2, 0), druh.barva, Enum.Material.SmoothPlastic, model)
	telo.Name = "Telo"
	local hlava = cast(Enum.PartType.Ball, Vector3.one * s * 0.7, misto * CFrame.new(0, 0.3 + s * 1.05, -s * 0.35), druh.barva, Enum.Material.SmoothPlastic, model)
	hlava.Name = "Hlava"
	for _, strana in { -1, 1 } do
		local oko = cast(Enum.PartType.Ball, Vector3.one * s * 0.16, hlava.CFrame * CFrame.new(strana * s * 0.16, s * 0.08, -s * 0.3), Color3.fromRGB(20, 20, 30), Enum.Material.SmoothPlastic, model)
		oko.Name = "Oko"
		local barvaRohu = Druhy.BARVY_ELEMENTU[druh.elementy[#druh.elementy]]
		local roh = cast(Enum.PartType.Block, Vector3.new(s * 0.12, s * 0.35, s * 0.12), hlava.CFrame * CFrame.new(strana * s * 0.2, s * 0.38, 0) * CFrame.Angles(0, 0, -strana * 0.4), barvaRohu, Enum.Material.Neon, model)
		roh.Name = "Roh"
	end

	stitek(Texty.level(druh.jmeno, tvor.level), s * 0.9, hlava)
	model.Parent = rodic
end

-- Druha lihen stoji vlevo od farmy (mimo vybehy i cestu k mostu)
local MISTO_DRUHE_LIHNE = CFrame.new(-16, 0, -30)

-- Druh vejce v lihni a podil lihnuti (0 = prave snesene, 1 a vic = hotove)
local function postupLihne(lihen: Data.Lihen?): (Druhy.Druh?, number)
	local druh = lihen and Druhy.najit(lihen.druh)
	if not lihen or not druh then
		return nil, 0
	end
	return druh, 1 - math.max(0, lihen.konec - os.time()) / math.max(1, druh.casLihnuti)
end

-- Lihen je hrad (shared/Hrad.luau), druha lihen mensi basta. Stavime ho znovu jen pri zmene vejce,
-- krystaly kolem hnizda obnovuje smycka ve start().
local function postavitLihen(lihen: Data.Lihen?, povrch: CFrame, jmeno: string, rodic: Instance)
	local druh, podil = postupLihne(lihen)
	local stary = rodic:FindFirstChild(jmeno)
	local model: Model
	if stary and stary:IsA("Model") and stary:GetAttribute("Druh") == (if druh then druh.id else "") then
		model = stary
	else
		if stary then
			stary:Destroy()
		end
		model = Hrad.postavit(povrch, jmeno, druh, jmeno == "Lihen2")
		model.Parent = rodic
	end
	Hrad.postup(model, druh, podil)
end

-- Znovu postavi vsechno, co ma hrac na ostrove. Potrebuje nactena data i prideleny ostrov.
local function obnovitOstrov(hrac: Player)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if not data or not ostrov or not ostrov.platny then
		return
	end
	-- Vybehy nemenime pri kazde sklizni. Model prestavime jen po presunu,
	-- vylihnuti nebo zvyseni levelu. Farma a lihen maji vlastni obnovu.
	local stoji: { [string]: boolean } = { Lihen = data.lihenStoji, Lihen2 = data.lihen2 ~= nil or (data.lihenStoji and Passy.ma(hrac, "DRUHA_LIHEN")) }
	for _, prvek in ostrov.obsah:GetChildren() do
		if prvek.Name == "Farma" or stoji[prvek.Name] == false then prvek:Destroy() end
	end
	if stoji.Lihen then
		postavitLihen(data.lihen, ostrov.povrch, "Lihen", ostrov.obsah)
	end
	if stoji.Lihen2 then
		postavitLihen(data.lihen2, ostrov.povrch * MISTO_DRUHE_LIHNE, "Lihen2", ostrov.obsah)
	end
	for i = 2, #data.pozemky / Pozemky.POCET do
		if not ostrov.rozsireni:FindFirstChild(Config.OSTROVY[i].jmeno) then
			Krajina.ostrov(ostrov.povrch, i, false).Parent = ostrov.rozsireni
		end
	end
	local podleId: {[number]: Data.Tvor} = {}
	for _, tvor in data.tvorove do
		podleId[tvor.id] = tvor
	end
	for index, id in data.pozemky do
		local tvor = podleId[id]
		local level = if tvor then tvor.level else 0
		local jmeno = "Plot_" .. index
		local minuly = ostrov.obsah:FindFirstChild(jmeno)
		if minuly then
			if minuly:GetAttribute("Pet") == id and minuly:GetAttribute("Level") == level then
				continue
			end
			minuly:Destroy()
		end
		if id >= 0 then
			local pozemek = Instance.new("Folder")
			pozemek.Name = jmeno
			pozemek:SetAttribute("Pet", id)
			pozemek:SetAttribute("Level", level)
			local misto = Pozemky.poloha(ostrov.povrch, index)
			Krajina.vybeh(pozemek, misto, index, id > 0)
			local druh = tvor and Druhy.najit(tvor.druh)
			if tvor and druh then
				postavitTvora(tvor, druh, misto * CFrame.new(0, 0.39, 0), pozemek)
			end
			pozemek.Parent = ostrov.obsah
		end
	end
	for _, funkce in stavitele do
		funkce(data, ostrov)
	end
end

-- Prekresli ostrov hrace a posle mu novy stav. Volat po kazde zmene dat.
function Tvorove.obnovit(hrac: Player)
	obnovitOstrov(hrac)
	poslatStav(hrac)
end
local obnovit = Tvorove.obnovit

-- Vrati data hrace, kdyz smi poslat dalsi zpravu (ochrana proti zahlceni)
function Tvorove.prijmout(hrac: Player): Data.DataHrace?
	local ted = os.clock()
	local minule = posledniZprava[hrac]
	if minule and ted - minule < MIN_MEZI_ZPRAVAMI then
		return nil
	end
	posledniZprava[hrac] = ted
	return Data.data(hrac)
end
local prijmout = Tvorove.prijmout

------------------------------------------------------------------------
-- Zpravy od hrace (vsechno se kontroluje na serveru)
------------------------------------------------------------------------


local function koupitVejce(hrac: Player, idDruhu: unknown)
	local data = prijmout(hrac)
	if not data or typeof(idDruhu) ~= "string" then
		return
	end
	local druh = Druhy.najit(idDruhu)
	local cena = druh and druh.cenaVejce
	if not druh or not cena or not Tvorove.muzeVejce(hrac, data) then
		return
	end
	if not Data.pridatZlato(hrac, -cena) then
		return
	end
	Tvorove.datVejce(hrac, data, druh)
	Data.zmeneno(hrac)
	obnovit(hrac)
end

-- cislo = pozemek, kam mazlicek pujde. ktera = lihen 1 nebo 2.
local function vylihnout(hrac: Player, cislo: unknown, ktera: unknown)
	local data = prijmout(hrac)
	local druha = ktera == 2
	local lihen = data and (if druha then data.lihen2 else data.lihen)
	if not data or not lihen or os.time() < lihen.konec then
		return
	end
	local index = Pozemky.index(data.pozemky, cislo)
	if not index or data.pozemky[index] ~= 0 then
		return
	end
	usadit(data)
	data.pozemky[index] = data.dalsiId
	table.insert(data.tvorove, { id = data.dalsiId, druh = lihen.druh, level = 1, xp = 0 })
	data.dalsiId += 1
	data.objevene[lihen.druh] = true
	if druha then
		data.lihen2 = nil
	else
		data.lihen = nil
	end
	Data.zmeneno(hrac)
	obnovit(hrac)
end

local function vybrat(hrac: Player)
	local data = prijmout(hrac)
	if not data then
		return
	end
	usadit(data)
	local zlato = math.floor(data.nasbirano)
	if zlato > 0 then
		data.nasbirano -= zlato
		Data.pridatZlato(hrac, zlato)
	end
	poslatStav(hrac)
end

-- Nakrmi tvora: jidlo se zmeni na XP, dost XP zvedne level
local function nakrmit(hrac: Player, idTvora: unknown)
	local data = prijmout(hrac)
	if not data or typeof(idTvora) ~= "number" then
		return
	end
	local tvor: Data.Tvor? = nil
	for _, t in data.tvorove do
		if t.id == idTvora then
			tvor = t
			break
		end
	end
	if not tvor or tvor.level >= Config.TVOROVE.MAX_LEVEL then
		return
	end
	local davka = math.min(data.jidlo, Config.TVOROVE.JIDLA_NA_KRMENI * tvor.level)
	if davka <= 0 then
		return
	end
	usadit(data) -- vydelek do ted se pocita jeste se starym levelem
	data.jidlo -= davka
	tvor.xp += davka
	while tvor.level < Config.TVOROVE.MAX_LEVEL and tvor.xp >= Druhy.xpNaDalsi(tvor.level) do
		tvor.xp -= Druhy.xpNaDalsi(tvor.level)
		tvor.level += 1
	end
	if tvor.level >= Config.TVOROVE.MAX_LEVEL then
		tvor.xp = 0
	end
	Data.zmeneno(hrac)
	obnovit(hrac)
end

-- Krizeni (den 12): dva ruzni tvorove daji do lihne vejce krizence. Rodice zustavaji.
local nahodaKrizeni = Random.new()
local function krizit(hrac: Player, idA: unknown, idB: unknown)
	local data = prijmout(hrac)
	if not data or typeof(idA) ~= "number" or typeof(idB) ~= "number" or idA == idB or not Tvorove.muzeVejce(hrac, data) then
		return
	end
	local druhA: Druhy.Druh? = nil
	local druhB: Druhy.Druh? = nil
	for _, t in data.tvorove do
		if t.id == idA then
			druhA = Druhy.najit(t.druh)
		elseif t.id == idB then
			druhB = Druhy.najit(t.druh)
		end
	end
	if not druhA or not druhB then
		return
	end
	if not Data.pridatZlato(hrac, -Boj.CENA_KRIZENI) then
		return
	end
	local vysledek = Druhy.najit(Boj.krizenec(druhA, druhB, nahodaKrizeni)) :: Druhy.Druh
	Tvorove.datVejce(hrac, data, vysledek)
	Data.zmeneno(hrac)
	obnovit(hrac)
end

local function postavit(hrac: Player, cislo: unknown)
	local data = prijmout(hrac)
	if not data then return end
	local i = Pozemky.index(data.pozemky, cislo)
	if not i or data.pozemky[i] ~= -1 or not Zony.uklizena(data.zony, Zony.zona(i)) then return end
	data.pozemky[i] = 0
	Data.zmeneno(hrac)
	obnovit(hrac)
end

local function presunout(hrac: Player, z: unknown, na: unknown)
	local data = prijmout(hrac)
	if not data then return end
	local a = Pozemky.index(data.pozemky, z)
	local b = Pozemky.index(data.pozemky, na)
	if not a or not b or a == b or data.pozemky[a] < 0 or data.pozemky[b] > 0 then return end
	if data.pozemky[a] == data.pozemky[b] then return end -- dva prazdne vybehy: neni co menit
	if not Zony.uklizena(data.zony, Zony.zona(b)) then return end -- do neuklizene zony se stehovat neda
	data.pozemky[a], data.pozemky[b] = data.pozemky[b], data.pozemky[a]
	Data.zmeneno(hrac)
	obnovit(hrac)
end

local function odemknout(hrac: Player, cislo: unknown)
	local data = prijmout(hrac)
	if not data or typeof(cislo) ~= "number" or cislo ~= #data.pozemky / Pozemky.POCET + 1 then return end
	local ostrov = Config.OSTROVY[cislo]
	if not ostrov or #data.tvorove == 0 or not Data.pridatZlato(hrac, -ostrov.cena) then return end
	Pozemky.pridatOstrov(data.pozemky)
	Zony.pridatOstrov(data.zony)
	Data.zmeneno(hrac)
	obnovit(hrac)
end

function Tvorove.start()
	-- Krystaly na hradech lihni se rozsveci podle casu; staci jednou za sekundu
	task.spawn(function()
		while true do
			task.wait(1)
			for _, hrac in Players:GetPlayers() do
				local data = Data.data(hrac)
				local ostrov = Ostrovy.ostrovHrace(hrac)
				if data and ostrov and ostrov.platny then
					for jmeno, lihen in { Lihen = data.lihen, Lihen2 = data.lihen2 } do
						local model = ostrov.obsah:FindFirstChild(jmeno)
						if model and model:IsA("Model") then
							Hrad.postup(model, postupLihne(lihen))
						end
					end
				end
			end
		end
	end)
	Sit.zprava("Postavit").OnServerEvent:Connect(postavit)
	Sit.zprava("Presunout").OnServerEvent:Connect(presunout)
	Sit.zprava("Odemknout").OnServerEvent:Connect(odemknout)
	Sit.zprava("Krizit").OnServerEvent:Connect(krizit)
	Sit.zprava("Nakrmit").OnServerEvent:Connect(nakrmit)
	Sit.zprava("KoupitVejce").OnServerEvent:Connect(koupitVejce)
	Sit.zprava("Vylihnout").OnServerEvent:Connect(vylihnout)
	Sit.zprava("Vybrat").OnServerEvent:Connect(vybrat)
	Sit.zprava("ChciStav").OnServerEvent:Connect(function(hrac: Player)
		if prijmout(hrac) then
			poslatStav(hrac)
		end
	end)

	Data.poNacteni(function(hrac: Player)
		obnovit(hrac)
	end)
	-- Po zjisteni nebo koupi passu (druha lihen) hned prekreslit ostrov
	Passy.poZiskani(function(hrac: Player)
		obnovit(hrac)
	end)
	Ostrovy.poPrirazeni(function(hrac: Player)
		obnovit(hrac)
	end)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		posledniZprava[hrac] = nil
	end)
end

return Tvorove
