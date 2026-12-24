--!strict
-- Tvorove (dny 6 az 8): obchod s vajicky, lihen s casovacem,
-- tvorove na ostrove a jejich vydelek (i kdyz hrac neni ve hre).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dul = require(ReplicatedStorage.Shared.Dul)
local Dvur = require(ReplicatedStorage.Shared.Dvur)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pocasi = require(ReplicatedStorage.Shared.Pocasi)
local Skalky = require(ReplicatedStorage.Shared.Skalky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Texty = require(ReplicatedStorage.Shared.Texty)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Passy = require(script.Parent.Passy)
local Ukoly = require(script.Parent.Ukoly)
local Vydelek = require(script.Parent.Vydelek)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Staveniste = require(ReplicatedStorage.Shared.Staveniste)
local Krajina = require(ReplicatedStorage.Shared.Krajina)

local Tvorove = {}

local MIN_MEZI_ZPRAVAMI = 0.15 -- sekund, ochrana proti zahlceni serveru: tolik trva, nez se vrati jedna zprava do zasoby
local ZASOBA_ZPRAV = 4 -- tolik zprav smi prijit tesne po sobe (sklizen dvou farem, mince a hned stavba)
local posledniZprava: { [Player]: number } = {}
local zasobaZprav: { [Player]: number } = {}


local prijmy, strop = Vydelek.prijmy, Vydelek.strop

-- Pripocita vydelek do ted. Volat pred kazdou zmenou mazlicku nebo habitatu a pred vyberem.
local function usadit(data: Data.DataHrace)
	Vydelek.usadit(data, os.time())
end
Tvorove.usadit = usadit

local function najitHabitat(data: Data.DataHrace, id: unknown): Stavby.Habitat?
	if typeof(id) ~= "number" then
		return nil
	end
	for _, h in data.habitaty do
		if h.id == id then
			return h
		end
	end
	return nil
end
Tvorove.najitHabitat = najitHabitat

-- Dalsi systemy (farma) si sem pridaji, co stavi na ostrove
local stavitele: { (data: Data.DataHrace, ostrov: Ostrovy.Ostrov) -> () } = {}

function Tvorove.pridatStavitele(funkce: (data: Data.DataHrace, ostrov: Ostrovy.Ostrov) -> ())
	table.insert(stavitele, funkce)
end

-- Kolik hnizd ma hrac na hrade: jedno od zacatku, dalsi za vylepseni hradu a za pass Druha lihen
function Tvorove.pocetHnizd(hrac: Player, data: Data.DataHrace): number
	return math.min(Data.HNIZD, 1 + data.hrad + (if Passy.ma(hrac, "DRUHA_LIHEN") then 1 else 0))
end

-- Za jak dlouho se vylihne vejce daneho druhu. Zrychluje ho uroven hnizd a pass Rychle lihnuti.
local function casLihnuti(hrac: Player, data: Data.DataHrace, druh: Druhy.Druh): number
	local uroven = Config.HRAD.RYCHLOST[data.hnizdo]
	local cas = druh.casLihnuti * (if uroven then uroven.nasobek else 1)
	if Passy.ma(hrac, "RYCHLE_LIHNUTI") then
		cas /= 2
	end
	return math.max(1, math.ceil(cas))
end

-- Cislo volneho hnizda, nebo nil, kdyz jsou vsechna plna
local function volnaLihen(hrac: Player, data: Data.DataHrace): number?
	for n = 1, Tvorove.pocetHnizd(hrac, data) do
		if not Data.hnizdo(data, n) then
			return n
		end
	end
	return nil
end

-- Smi hrac dostat dalsi vejce druhu `druh`? Potrebuje volne hnizdo a misto v habitatu jeho zivlu,
-- ktere uz neceka na jine vejce z hnizd. Hrac bez habitatu smi vzdy: prvni habitat je zdarma.
-- Pocita se i habitat, ktery se teprve stavi: nez se vejce vylihne, byva hotovy (a jinak na nej vejce pocka).
-- staciHnizdo = true: staci volne hnizdo (odmena z veze), habitat si hrac postavi pozdeji.
function Tvorove.muzeVejce(hrac: Player, data: Data.DataHrace, druh: Druhy.Druh, staciHnizdo: boolean?): boolean
	if not volnaLihen(hrac, data) then
		return false
	end
	if staciHnizdo or #data.habitaty == 0 then
		return true
	end
	local volno: { [number]: number } = {}
	for _, h in data.habitaty do
		volno[h.id] = Stavby.kapacita(h.uroven) - Data.obyvatel(data, h.id)
	end
	local function vzit(d: Druhy.Druh): boolean
		for _, h in data.habitaty do
			if volno[h.id] > 0 and Stavby.muzeBydlet(d, h.element) then
				volno[h.id] -= 1
				return true
			end
		end
		return false
	end
	for n = 1, Data.HNIZD do
		local vejce = Data.hnizdo(data, n)
		local d = vejce and Druhy.najit(vejce.druh)
		if d then
			vzit(d)
		end
	end
	return vzit(druh)
end

local function vlozit(hrac: Player, data: Data.DataHrace, druh: Druhy.Druh, n: number)
	local cas = casLihnuti(hrac, data, druh)
	Data.doHnizda(data, n, { druh = druh.id, konec = os.time() + cas, cas = cas })
end

-- Da vejce do volneho hnizda. Vraci false, kdyz pro nej neni misto.
function Tvorove.datVejce(hrac: Player, data: Data.DataHrace, druh: Druhy.Druh, staciHnizdo: boolean?): boolean
	local cislo = volnaLihen(hrac, data)
	if not cislo or not Tvorove.muzeVejce(hrac, data, druh, staciHnizdo) then
		return false
	end
	vlozit(hrac, data, druh, cislo)
	return true
end

-- Prvni vejce zdarma, ktere hrac prinesl v naruci: staci mu volne hnizdo.
-- Domov pro mazlicka si hrac uklidi a postavi, nez se vejce vylihne.
function Tvorove.datPrvniVejce(hrac: Player, data: Data.DataHrace, druh: Druhy.Druh): boolean
	local cislo = volnaLihen(hrac, data)
	if not cislo then
		return false
	end
	vlozit(hrac, data, druh, cislo)
	return true
end

-- Kolik hnizd hrad ukazuje: ta, ktera hrac ma, a k tomu kazde, ve kterem jeste lezi vejce
-- (treba z doby, kdy sel overit pass)
local function viditelnychHnizd(hrac: Player, data: Data.DataHrace): number
	local pocet = Tvorove.pocetHnizd(hrac, data)
	for n = pocet + 1, Data.HNIZD do
		if Data.hnizdo(data, n) then
			pocet = n
		end
	end
	return pocet
end

-- cas = kolik sekund lihnuti trva celkem, jen pro pruh postupu v okne hnizd (stare vejce ho nema)
local function stavLihne(lihen: Data.Lihen?): { druh: string, zbyva: number, cas: number? }?
	return if lihen then { druh = lihen.druh, zbyva = math.max(0, lihen.konec - os.time()), cas = lihen.cas } else nil
end

-- Krizeni pro klienta: kdo se krizi a jak dlouho jeste. Druh vejce se posle, az kdyz je hotove.
local function stavKrizeni(data: Data.DataHrace): { a: number, b: number, zbyva: number, cas: number, druh: string? }?
	local k = data.krizeni
	if not k then
		return nil
	end
	local zbyva = math.max(0, k.konec - os.time())
	return { a = k.a, b = k.b, zbyva = zbyva, cas = k.cas, druh = if zbyva == 0 then k.druh else nil }
end

local function poslatStav(hrac: Player)
	local data = Data.data(hrac)
	if not data then
		return
	end
	usadit(data)
	local podle, plne = prijmy(data), prijmy(data, true) -- pokladna habitatu v prestavbe zustava stejne velka
	local pocasi = Pocasi.nasobekZlata(os.time())
	local celkem = 0
	local habitaty = {}
	for i, h in data.habitaty do
		local prijem = podle[h.id] or 0
		celkem += prijem * pocasi
		habitaty[i] = { id = h.id, element = h.element, uroven = h.uroven, puvodni = h.puvodni, o = h.o, x = h.x, z = h.z, r = h.r, zlato = h.zlato, prijem = prijem * pocasi, strop = strop(plne[h.id] or 0, h.uroven), stavi = h.stavi }
	end
	local farma = {}
	for i, pole in data.farma do
		farma[i] = { plodina = pole.plodina, zbyva = math.max(0, pole.hotovo - os.time()) }
	end
	Sit.zprava("Stav"):FireClient(hrac, {
		tvorove = data.tvorove,
		habitaty = habitaty,
		zahony = data.zahony,
		arena = data.arena,
		arenaZdarma = data.arenaZdarma,
		chovna = data.chovna,
		chovnaZdarma = data.chovnaZdarma,
		dojo = data.dojo,
		ruiny = data.ruiny,
		krizeni = stavKrizeni(data),
		zony = data.zony,
		mosty = data.mosty,
		startHotov = data.startHotov,
		nese = data.nese,
		skalky = if Config.PROTOTYP.SKALKY then Skalky.zbyva(data.skalky, os.time()) else nil,
		lihenStoji = data.lihenStoji,
		zahonu = #data.zahony,
		lihen = stavLihne(data.lihen),
		lihen2 = stavLihne(data.lihen2),
		lihen3 = stavLihne(data.lihen3),
		hnizd = viditelnychHnizd(hrac, data),
		hrad = data.hrad,
		hnizdo = data.hnizdo,
		gemy = data.gemy,
		krystaly = data.krystaly,
		nasbirano = data.nasbirano,
		prijem = celkem,
		jidlo = data.jidlo,
		patro = data.patro,
		kral = data.kral,
		farma = farma,
		objevene = data.objevene,
	})
end

-- Jen cisla do oken, bez prochazeni ostrova. Kdyz se zmenilo i neco, co je videt ve svete, volej obnovit.
Tvorove.poslatStav = poslatStav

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

-- Jmenovka mazlicka: tmava kosticka s nadechem jeho zivlu. Barvy jsou stejne jako v client/Styl (PANEL, INK, KREM),
-- ktery server nacist nemuze. Tabule ma rozmer ve studech, kosticka se drzi textu: zblizka neroste, z dalky
-- nejde pod pismo 11. Polohu tabule (StudsOffset) ctou Controllers/Prochazka a Prani.
local STITEK_PANEL = Color3.fromRGB(28, 37, 52)
local STITEK_INK = Color3.fromRGB(19, 26, 38)
local STITEK_KREM = Color3.fromRGB(241, 244, 248)

local function stitek(text: string, vyska: number, rodic: BasePart, zivel: Color3)
	local znaku = utf8.len(text) or #text
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(7.5, 0.88) -- "Junior Bloomtail · Lv 10" se musi vejit
	tabule.StudsOffset = Vector3.new(0, vyska, 0)
	tabule.MaxDistance = 32
	tabule.ClipsDescendants = false
	local deska = Instance.new("Frame")
	deska.Name = "Plate"
	deska.AnchorPoint = Vector2.new(0.5, 0.5)
	deska.Position = UDim2.fromScale(0.5, 0.5)
	deska.Size = UDim2.fromScale(1, 1)
	deska.BackgroundColor3 = STITEK_PANEL:Lerp(zivel, 0.3)
	deska.BorderSizePixel = 0
	deska.Parent = tabule
	local rozmer = Instance.new("UISizeConstraint")
	rozmer.MinSize = Vector2.new(znaku * 6 + 10, 17)
	rozmer.MaxSize = Vector2.new(znaku * 8.5 + 20, 25)
	rozmer.Parent = deska
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, 7)
	roh.Parent = deska
	local hrana = Instance.new("UIGradient")
	hrana.Rotation = 90
	hrana.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.86, Color3.fromRGB(214, 214, 224)),
		ColorSequenceKeypoint.new(0.862, Color3.fromRGB(142, 142, 160)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(142, 142, 160)),
	})
	hrana.Parent = deska
	local obtah = Instance.new("UIStroke")
	obtah.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	obtah.Thickness = 2
	obtah.Color = STITEK_INK
	obtah.Parent = deska
	local napis = Instance.new("TextLabel")
	napis.Position = UDim2.fromOffset(5, 0)
	napis.Size = UDim2.new(1, -10, 1, -2)
	napis.BackgroundTransparency = 1
	napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	napis.TextScaled = true
	napis.TextColor3 = STITEK_KREM
	napis.ZIndex = 2
	napis.Text = text
	napis.Parent = deska
	local velikostPisma = Instance.new("UITextSizeConstraint")
	velikostPisma.MinTextSize = 11
	velikostPisma.MaxTextSize = 16
	velikostPisma.Parent = napis
	tabule.Parent = rodic
end

-- Krok mrizky a faze podoby mazlicka na dane urovni: stejna velikost jako ve vybehu.
-- Pouziva ji i arena (Systems/Souboje), at bojovnik vypada jako mazlicek, ktereho hrac zna.
function Tvorove.krokVzhledu(level: number): (number, number)
	local faze = Druhy.faze(level)
	return StudsPets.krok(faze, level - Config.TVOROVE.FAZE[faze]), faze
end

-- Pocet dilu modelu do atributu Dilu: klient podle nej pozna, ze model dorazil cely (prenos ho nekdy
-- rozdeli do dvou snimku), a teprve potom ho usadi a rozhybe (Controllers/Prochazka.uplny).
local function spocitatDily(model: Model)
	local dilu = 0
	for _, prvek in model:GetDescendants() do
		if prvek:IsA("BasePart") then
			dilu += 1
		end
	end
	model:SetAttribute("Dilu", dilu)
end

-- Druh bez modelu dostane zalozni vzhled. Pocet sousedu nema vliv na velikost.
-- `strana` vybehu: do starych malych vybehu (12 a 16 studu) je Max mensi, jinak by dva stali v sobe.
local STRANA_MAX = 18 -- od tehle strany ma Max plnou velikost
local VYSKA_PLOTU = 3
local MAVNUTI = 0.5 -- o kolik klesne ocas, kdyz jim mazlicek mava
local function postavitTvora(tvor: Data.Tvor, druh: Druhy.Druh, misto: CFrame, rodic: Instance, strana: number)
	local model = Instance.new("Model")
	model.Name = "Tvor_" .. tvor.id
	local krok, faze = Tvorove.krokVzhledu(tvor.level)
	if faze == StudsPets.NEJVYSSI then
		krok *= math.min(1, strana / STRANA_MAX)
	end
	local s = 1.04 * krok / StudsPets.KROK[1] -- zalozni koule
	local napis = Texty.stitekTvora(faze, druh.jmeno, tvor.level)
	local zivel = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
	-- Podle techto udaju klient pozna vymeneny model (Controllers/Efekty)
	model:SetAttribute("Level", tvor.level)
	model:SetAttribute("Faze", faze)

	local vzhled = StudsPets.create(druh.id, misto, krok, faze)
	local hlavaVzhledu = vzhled and vzhled:FindFirstChild("Head")
	if vzhled and hlavaVzhledu and hlavaVzhledu:IsA("BasePart") then
		vzhled.Name = "Vzhled"
		vzhled.Parent = model
		model.WorldPivot = misto
		-- Stitek nad nejvyssim dilem (nekdo ma hlavu nizko pod krunyrem nebo hrebenem)
		local stred, rozmery = vzhled:GetBoundingBox()
		local vrch = stred.Position.Y + rozmery.Y / 2
		stitek(napis, vrch - hlavaVzhledu.Position.Y + 0.74, hlavaVzhledu, zivel)
		-- Polovina pudorysu: podle ni si mazlicci pri prochazce drzi odstup (Controllers/Prochazka)
		model:SetAttribute("Polomer", math.max(rozmery.X, rozmery.Z) / 2)
		-- Kam az telo saha od sveho stredu (x = do stran, y = dopredu, z = dozadu s ocasem): podle toho ho
		-- Controllers/Prochazka drzi uvnitr plotu, at je natoceny jakkoli. Do stran a dozadu se dily vys nez
		-- plot (kridla) nepocitaji, dozadu s rezervou na mavani. Dopredu ano: kdyz si lehne nebo ji, hlava a tlapky jdou dolu.
		local bok, vpred, vzad = 0, 0, 0
		for _, p in vzhled:GetDescendants() do
			if p:IsA("BasePart") then
				local c, pul = misto:ToObjectSpace(p.CFrame), p.Size / 2
				local x = math.abs(c.XVector.X) * pul.X + math.abs(c.YVector.X) * pul.Y + math.abs(c.ZVector.X) * pul.Z
				local z = math.abs(c.XVector.Z) * pul.X + math.abs(c.YVector.Z) * pul.Y + math.abs(c.ZVector.Z) * pul.Z
				local y = math.abs(c.XVector.Y) * pul.X + math.abs(c.YVector.Y) * pul.Y + math.abs(c.ZVector.Y) * pul.Z
				vpred = math.max(vpred, z - c.Z)
				if c.Y - y <= VYSKA_PLOTU then
					bok = math.max(bok, math.abs(c.X) + x)
				end
				if c.Y - y <= VYSKA_PLOTU + MAVNUTI then
					vzad = math.max(vzad, z + c.Z)
				end
			end
		end
		model:SetAttribute("Dosah", Vector3.new(bok, vpred, vzad))
		spocitatDily(model)
		model.Parent = rodic
		return
	end

	local telo = cast(Enum.PartType.Ball, Vector3.one * s, misto * CFrame.new(0, s / 2, 0), druh.barva, Enum.Material.SmoothPlastic, model)
	telo.Name = "Telo"
	local hlava = cast(Enum.PartType.Ball, Vector3.one * s * 0.7, misto * CFrame.new(0, s * 1.05, -s * 0.35), druh.barva, Enum.Material.SmoothPlastic, model)
	hlava.Name = "Hlava"
	for _, strana in { -1, 1 } do
		local oko = cast(Enum.PartType.Ball, Vector3.one * s * 0.16, hlava.CFrame * CFrame.new(strana * s * 0.16, s * 0.08, -s * 0.3), Color3.fromRGB(20, 20, 30), Enum.Material.SmoothPlastic, model)
		oko.Name = "Oko"
		local barvaRohu = Druhy.BARVY_ELEMENTU[druh.elementy[#druh.elementy]]
		local roh = cast(Enum.PartType.Block, Vector3.new(s * 0.12, s * 0.35, s * 0.12), hlava.CFrame * CFrame.new(strana * s * 0.2, s * 0.38, 0) * CFrame.Angles(0, 0, -strana * 0.4), barvaRohu, Enum.Material.Neon, model)
		roh.Name = "Roh"
	end

	stitek(napis, s * 0.9, hlava, zivel)
	model.WorldPivot = misto
	spocitatDily(model)
	model.Parent = rodic
end

-- Druh vejce v lihni a podil lihnuti (0 = prave snesene, 1 a vic = hotove)
local function postupLihne(lihen: Data.Lihen?): (Druhy.Druh?, number)
	local druh = lihen and Druhy.najit(lihen.druh)
	if not lihen or not druh then
		return nil, 0
	end
	return druh, 1 - math.max(0, lihen.konec - os.time()) / math.max(1, lihen.cas or druh.casLihnuti)
end

-- Lihen je hrad (shared/Hrad.luau) s jednim az tremi hnizdy. Stavime ho znovu jen tehdy,
-- kdyz se zmeni pocet hnizd nebo druh vejce v nekterem z nich. Kameny v hnizdech obnovuje smycka ve start().
local function postavitHrad(hrac: Player, data: Data.DataHrace, povrch: CFrame, rodic: Instance)
	local pocet = viditelnychHnizd(hrac, data)
	local druhy: { [number]: Druhy.Druh } = {}
	local pruchod = Stavby.podHradbami(data.habitaty, data.zahony)
	local podpis = tostring(pocet) .. tostring(pruchod)
	for n = 1, pocet do
		local druh = postupLihne(Data.hnizdo(data, n))
		if druh then
			druhy[n] = druh
		end
		podpis ..= "," .. (if druh then druh.id else "")
	end
	local stary = rodic:FindFirstChild("Lihen")
	local model: Model
	if stary and stary:IsA("Model") and stary:GetAttribute("Podpis") == podpis then
		model = stary
	else
		if stary then
			stary:Destroy()
		end
		model = Hrad.postavit(povrch, "Lihen", pocet, druhy, pruchod)
		model:SetAttribute("Podpis", podpis)
		model.Parent = rodic
	end
	for n = 1, pocet do
		local druh, podil = postupLihne(Data.hnizdo(data, n))
		Hrad.postup(model, n, druh, podil)
	end
end

-- Kde mazlicci ve vybehu zacinaji. Dva dospeli vedle sebe by si v malem vybehu zajeli kridly do sebe,
-- proto stoji sikmo: jeden bliz k brance, druhy dal.
local function mistaDoma(pocet: number, h: Stavby.Habitat): { Vector3 }
	local mista = Stavby.mistaTvoru(pocet, h)
	if pocet == 2 then
		local posun = Vector3.new(0, 0, 0.5 * Stavby.vybeh(h))
		mista[1] -= posun
		mista[2] += posun
	end
	return mista
end

local vybrat: (hrac: Player, habitat: unknown) -> ()

-- Kolik minci ukazat nad habitatem (0 = zadnou). Mince se objevi, jakmile se vyplati vybrat: po dvou
-- minutach vydelku (nejmene 10 zlata). Dve mince znamenaji 40 % pokladny, tri plnou pokladnu.
-- Zlato, ktere zbylo po odstehovanych mazlicich, ma minci vzdy, at se k nemu hrac dostane i bez Collect.
local MINUT_NA_MINCI = 2
local MIN_ZLATA_NA_MINCI = 10
-- Mince visi nad stitky: dospely konci pod 6 studu, podoba Max asi 10,5 (mince ma polomer 1,5)
local VYSKA_MINCE, VYSKA_MINCE_MAX = 8, 12.6
local function hromadka(zlato: number, prijem: number, uroven: number): number
	if prijem <= 0 then
		return if zlato >= 1 then 1 else 0
	end
	local plno = strop(prijem, uroven)
	if zlato >= plno - 0.5 then
		return 3
	elseif zlato < math.max(MIN_ZLATA_NA_MINCI, prijem * 60 * MINUT_NA_MINCI) then
		return 0
	end
	return if zlato >= plno * 0.4 then 2 else 1
end

-- Mince nad habitatem (zadani autora 19. a 20. 12.). Kliknuti na ni zlato vybere. Atribut Hromadka rika,
-- kolik minci model ma; klient podle nej ukaze prilet minci k pocitadlu (Controllers/Sber).
local function obnovitMince(hrac: Player, data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local podle = prijmy(data)
	for _, h in data.habitaty do
		local slozka = ostrov.obsah:FindFirstChild("Habitat_" .. h.id)
		if not slozka then
			continue
		end
		local prijem = podle[h.id] or 0
		local minci = hromadka(h.zlato, prijem, h.uroven)
		local vyska = VYSKA_MINCE
		for _, tvor in data.tvorove do
			if tvor.domov == h.id and Druhy.faze(tvor.level) == StudsPets.NEJVYSSI then
				vyska = VYSKA_MINCE_MAX
			end
		end
		local mince = slozka:FindFirstChild("Coin")
		if mince and (mince:GetAttribute("Hromadka") ~= minci or mince:GetAttribute("Vyska") ~= vyska) then
			mince:Destroy()
			mince = nil
		end
		if minci > 0 and not mince then
			local misto = Stavby.svet(ostrov.povrch, h.o, h.x, h.z, h.r)
			local nova = Krajina.mince(slozka, misto * CFrame.new(0, vyska, 0), minci)
			nova:SetAttribute("Vyska", vyska)
			nova:SetAttribute("Hromadka", minci)
			local id = h.id
			local klik = Instance.new("ClickDetector")
			klik.MaxActivationDistance = 80
			klik.Parent = nova
			klik.MouseClick:Connect(function(kdo: Player)
				if kdo == hrac then
					vybrat(hrac, id)
				end
			end)
		end
	end
end

-- Znovu postavi vsechno, co ma hrac na ostrove. Potrebuje nactena data i prideleny ostrov.
local function obnovitOstrov(hrac: Player)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if not data or not ostrov or not ostrov.platny then
		return
	end
	-- Vybehy nemenime pri kazde sklizni. Model prestavime jen po presunu,
	-- vylihnuti nebo zvyseni levelu. Farma (Systems/Farma, podle podpisu) a lihen maji vlastni obnovu.
	postavitHrad(hrac, data, Dvur.hrad(ostrov.povrch), ostrov.obsah)
	for i = 2, #Config.OSTROVY do
		-- Krajina jen pro ostrovy, ktere hrac ma (nemusi jit popořadě); ostatni jsou nahled (Systems/Uklid)
		local krajina = ostrov.rozsireni:FindFirstChild(Config.OSTROVY[i].jmeno)
		if Stavby.ma(data.zony, i) then
			if not krajina then
				Krajina.ostrov(ostrov.povrch, i, false).Parent = ostrov.rozsireni
			end
		elseif krajina then
			krajina:Destroy() -- zkusebni profil, ktery ostrov uz nema
		end
	end
	-- Habitaty. Model prestavime jen tehdy, kdyz se zmenil (misto, uroven, obyvatele nebo jejich level).
	local obyvatele: { [number]: { Data.Tvor } } = {}
	for _, tvor in data.tvorove do
		if tvor.domov > 0 then
			local seznam = obyvatele[tvor.domov] or {}
			obyvatele[tvor.domov] = seznam
			table.insert(seznam, tvor)
		end
	end
	local stoji: { [string]: boolean } = {}
	for _, h in data.habitaty do
		local doma = obyvatele[h.id] or {}
		local jmeno = "Habitat_" .. h.id
		stoji[jmeno] = true
		-- Podpis stavby: co a kde stoji a kdo v ni bydli. Uroven mazlicka v nem neni: po krmeni se
		-- vymeni jen jeho model (atribut Level), vybeh ani sousede se nestavi znovu a neprobliknou.
		-- Sedmy udaj je otoceni stavby (Stavby.svet); podle nej Controllers/Vystavba pozna i otoceni na miste.
		local podpis = `{h.element},{h.uroven},{h.o},{h.x},{h.z},{Stavby.stranaHabitatu(h)},{Stavby.otoceni(h.r)}`
		for _, tvor in doma do
			podpis ..= `;{tvor.id}:{tvor.druh}`
		end
		local minuly = ostrov.obsah:FindFirstChild(jmeno)
		if minuly then
			local stara = minuly:GetAttribute("Podlaha")
			if minuly:GetAttribute("Podpis") == podpis and typeof(stara) == "CFrame" then
				local mista = mistaDoma(#doma, h)
				for i, tvor in doma do
					local stary = minuly:FindFirstChild("Tvor_" .. tvor.id)
					if Config.PROTOTYP.PARTAK and tvor.id == data.partak then
						if stary then stary:Destroy() end -- je s hracem (Systems/Partak), doma jen bydli a vydelava
						continue
					end
					if stary and stary:GetAttribute("Level") == tvor.level then
						continue
					end
					local druh = Druhy.najit(tvor.druh)
					if stary then
						stary:Destroy()
					end
					if druh then
						postavitTvora(tvor, druh, stara * CFrame.new(mista[i] or Vector3.zero), minuly, Stavby.stranaHabitatu(h))
					end
				end
				Staveniste.oznacit(minuly, h.stavi) -- zacatek rekonstrukce a konec stavby: model zustava
				continue
			end
			minuly:Destroy()
		end
		local slozka = Instance.new("Folder")
		slozka.Name = jmeno
		slozka:SetAttribute("Podpis", podpis)
		slozka:SetAttribute("Id", h.id)
		Staveniste.oznacit(slozka, h.stavi)
		local misto = Stavby.svet(ostrov.povrch, h.o, h.x, h.z, h.r)
		local podlaha = Krajina.habitat(slozka, misto, h, Texty.habitat(Druhy.JMENA_ELEMENTU[h.element :: Druhy.Element], #doma, Stavby.kapacita(h.uroven)))
		local mista = mistaDoma(#doma, h)
		-- Podle techto udaju klient mazlicky vodi po vybehu (Controllers/Prochazka)
		slozka:SetAttribute("Podlaha", podlaha)
		slozka:SetAttribute("Vybeh", Stavby.vybeh(h))
		for i, tvor in doma do
			local druh = Druhy.najit(tvor.druh)
			if druh and not (Config.PROTOTYP.PARTAK and tvor.id == data.partak) then
				postavitTvora(tvor, druh, podlaha * CFrame.new(mista[i] or Vector3.zero), slozka, Stavby.stranaHabitatu(h))
			end
		end
		slozka.Parent = ostrov.obsah
	end
	for _, prvek in ostrov.obsah:GetChildren() do
		if string.sub(prvek.Name, 1, 8) == "Habitat_" and not stoji[prvek.Name] then
			prvek:Destroy()
		end
	end
	obnovitMince(hrac, data, ostrov)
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
	-- Zasoba misto jednoho casu pro vsechny zpravy: dve poctive zpravy tesne po sobe uz druhou nezahodi,
	-- dlouhodobe ale hrac neposle vic nez jednu za MIN_MEZI_ZPRAVAMI.
	local ted = os.clock()
	local minule = posledniZprava[hrac]
	local zbyva = ZASOBA_ZPRAV
	if minule then
		zbyva = math.min(ZASOBA_ZPRAV, (zasobaZprav[hrac] or 0) + (ted - minule) / MIN_MEZI_ZPRAVAMI)
	end
	posledniZprava[hrac] = ted
	if zbyva < 1 then
		zasobaZprav[hrac] = zbyva
		return nil
	end
	zasobaZprav[hrac] = zbyva - 1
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
	if not druh or not cena or not Tvorove.muzeVejce(hrac, data, druh) then
		return
	end
	if not Data.pridatZlato(hrac, -cena) then
		return
	end
	Tvorove.datVejce(hrac, data, druh)
	Data.zmeneno(hrac)
	obnovit(hrac)
end

-- cislo = id habitatu, kam mazlicek pujde. ktera = cislo hnizda (1 az 3, bez udani prvni).
local function vylihnout(hrac: Player, cislo: unknown, ktera: unknown)
	local data = prijmout(hrac)
	local hnizdo = if typeof(ktera) == "number" and ktera % 1 == 0 and ktera >= 1 and ktera <= Data.HNIZD then ktera else 1
	local lihen = data and Data.hnizdo(data, hnizdo)
	if not data or not lihen or os.time() < lihen.konec then
		return
	end
	local h = najitHabitat(data, cislo)
	local druh = Druhy.najit(lihen.druh)
	if not h or not druh or not Stavenist.slouzi(h) or not Stavby.muzeBydlet(druh, h.element) or Data.obyvatel(data, h.id) >= Stavby.kapacita(h.uroven) then
		return
	end
	usadit(data)
	local idTvora = data.dalsiId
	table.insert(data.tvorove, { id = idTvora, druh = lihen.druh, level = 1, xp = 0, domov = h.id })
	data.dalsiId += 1
	local novyDruh = not data.objevene[lihen.druh]
	if novyDruh then
		data.objevene[lihen.druh] = true
		Data.pridatGemy(hrac, Config.GEMY.ZA_NOVY_DRUH) -- novy druh ve sbirce
	end
	Data.doHnizda(data, hnizdo, nil)
	Data.zmeneno(hrac)
	Ukoly.pripsat(hrac, "hatch")
	-- Jen na pohled: klienti podle toho prehraji scenu u veze (Controllers/Lihnuti). Posila se pred
	-- prestavbou veze, at scena zacne drive, nez vejce z hnizda zmizi.
	Sit.zprava("Lihnuti"):FireAllClients({
		majitel = hrac.UserId,
		ostrov = hrac:GetAttribute("Ostrov"),
		hnizdo = hnizdo,
		druh = lihen.druh,
		habitat = h.id,
		tvor = idTvora,
		novy = novyDruh,
	})
	obnovit(hrac)
end

-- Vybere zlato z pokladen. habitat = id jednoho habitatu (kliknuti na minci), jinak ze vsech.
function vybrat(hrac: Player, habitat: unknown)
	local data = prijmout(hrac)
	if not data then
		return
	end
	local jen = if typeof(habitat) == "number" then habitat else nil
	if not jen and not Passy.smi(hrac, "SBER_VSEHO") then
		return -- vsechno naraz sbira jen pass Collect All; bez nej se klika na mince nad vybehy
	end
	usadit(data)
	-- Jeden vybeh jde vybrat jen tehdy, kdyz nad nim stoji mince (stejny prah jako v obnovitMince).
	-- Jinak by klient bez passu smyckou Vybrat(1..N) vybiral vsechno kdykoli a pass by nemel smysl.
	local podle = if jen then prijmy(data) else nil
	local celkem = 0
	for _, h in data.habitaty do
		if not jen or (h.id == jen and podle and hromadka(h.zlato, podle[h.id] or 0, h.uroven) > 0) then
			local zlato = math.floor(h.zlato)
			h.zlato -= zlato
			celkem += zlato
		end
	end
	-- Zbytek ze starsich verzi se pricte k jakemukoli vyberu (bez passu by se k nemu hrac nedostal)
	local zbytek = math.floor(data.nasbirano)
	data.nasbirano -= zbytek
	celkem += zbytek
	if celkem > 0 then
		Data.pridatZlato(hrac, celkem)
		Ukoly.pripsat(hrac, "coins")
	end
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if ostrov and ostrov.platny then
		obnovitMince(hrac, data, ostrov)
	end
	poslatStav(hrac)
end

-- Prestehuje mazlicka do jineho habitatu jeho zivlu, kde je misto
local function presadit(hrac: Player, idTvora: unknown, idHabitatu: unknown)
	local data = prijmout(hrac)
	local h = data and najitHabitat(data, idHabitatu)
	if not data or not h or not Stavenist.slouzi(h) or typeof(idTvora) ~= "number" then
		return
	end
	for _, tvor in data.tvorove do
		if tvor.id == idTvora then
			local druh = Druhy.najit(tvor.druh)
			if tvor.domov == h.id or not druh or not Stavby.muzeBydlet(druh, h.element) or Data.obyvatel(data, h.id) >= Stavby.kapacita(h.uroven) then
				return
			end
			usadit(data) -- vydelek do ted patri jeste staremu habitatu
			tvor.domov = h.id
			Data.zmeneno(hrac)
			Tvorove.obnovit(hrac)
			return
		end
	end
end

-- Prida mazlickovi XP a zvedne uroven, kdyz jich ma dost (krmeni i Systems/Partak)
function Tvorove.pridatXp(data: Data.DataHrace, tvor: Data.Tvor, kolik: number)
	usadit(data) -- vydelek do ted se pocita jeste se starym levelem
	tvor.xp += kolik
	while tvor.level < Config.TVOROVE.MAX_LEVEL and tvor.xp >= Druhy.xpNaDalsi(tvor.level) do
		tvor.xp -= Druhy.xpNaDalsi(tvor.level)
		tvor.level += 1
	end
	if tvor.level >= Config.TVOROVE.MAX_LEVEL then
		tvor.xp = 0
	end
end

-- Vydelek vsech mazlicku s domovem za minutu (velikost odmeny za prani, Systems/Prani)
function Tvorove.prijemZaMinutu(data: Data.DataHrace): number
	local celkem = 0
	for _, prijem in prijmy(data, true) do
		celkem += prijem * 60
	end
	return celkem
end

-- Jen na pohled: klienti podle toho ve vybehu prehraji krmeni, povyseni a dorustani (Controllers/Krmeni).
-- mera = kolikrat mensi byl model pred krmenim (po zmene urovne ho server stavi znovu a vetsi).
-- Volat pred obnovit().
function Tvorove.ukazatKrmeni(hrac: Player, tvor: Data.Tvor, pred: number)
	Sit.zprava("Krmeni"):FireAllClients({
		majitel = hrac.UserId,
		ostrov = hrac:GetAttribute("Ostrov"),
		habitat = tvor.domov,
		tvor = tvor.id,
		druh = tvor.druh,
		pred = pred,
		level = tvor.level,
		mera = Tvorove.krokVzhledu(pred) / Tvorove.krokVzhledu(tvor.level),
	})
end

-- Nakrmi tvora jednim hodem (Druhy.davka): jidlo se zmeni na XP, ctvrty hod zvedne level. Bez cele davky nic.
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
	local davka = Druhy.davka(tvor.level, tvor.xp)
	if data.jidlo < davka then
		return
	end
	local pred = tvor.level
	data.jidlo -= davka
	-- Stary profil muze mit vic XP, nez uroven ted chce: nova uroven i tak zacne od nuly
	tvor.xp = math.min(tvor.xp, Druhy.xpNaDalsi(pred) - davka)
	Tvorove.pridatXp(data, tvor, davka)
	Data.zmeneno(hrac)
	Ukoly.pripsat(hrac, "feed")
	if Config.PROTOTYP.PARTAK and tvor.id == data.partak then
		-- Partak neni ve vybehu: radost z jidla ukaze Controllers/Partak u hrace
		Sit.zprava("Partak"):FireAllClients(hrac, "krmeni", davka)
	else
		Tvorove.ukazatKrmeni(hrac, tvor, pred)
	end
	obnovit(hrac)
end

-- Krizeni (den 12, od 20. 12. v chovne): dva ruzni tvorove zacnou v chovne krizeni. Vysledek se
-- vylosuje hned podle vzacnosti (Shared.Krizeni) a ulozi do `data.krizeni`; hrac ceka podle vzacnosti
-- vysledku a hotove vejce si vyzvedne (`vyzvednout`). Rodice zustavaji ve svych habitatech.
local nahodaKrizeni = Random.new()
local function krizit(hrac: Player, idA: unknown, idB: unknown)
	local data = prijmout(hrac)
	if not data or typeof(idA) ~= "number" or typeof(idB) ~= "number" or idA == idB then
		return
	end
	local druhA: Druhy.Druh? = nil
	local druhB: Druhy.Druh? = nil
	local nejmensi = math.huge -- nizsi uroven z obou rodicu
	for _, t in data.tvorove do
		if t.id == idA then
			druhA = Druhy.najit(t.druh)
			nejmensi = math.min(nejmensi, t.level)
		elseif t.id == idB then
			druhB = Druhy.najit(t.druh)
			nejmensi = math.min(nejmensi, t.level)
		end
	end
	-- Mlade se jeste nekrizi (zadani autora 20. 12.): oba rodice musi byt aspon junior. Zlato zustava.
	if not druhA or not druhB or nejmensi < Druhy.LEVEL_KRIZENI then
		return
	end
	-- Bez (dostavene) chovny se nekrizi a v chovne bezi nejvys jedno krizeni (i hotove vejce, ktere ceka na vyzvednuti).
	if not Stavenist.slouzi(data.chovna) or data.krizeni then
		return
	end
	-- Losuje se z krizencu, kteri maji uz ted kde bydlet (nalez z dotyku 20. 12.). Kdyz se zrovna nevejde
	-- zadny (plna hnizda), losuje se ze vsech: vejce pak v chovne pocka, az pro nej hrac misto udela.
	local function vejdeSe(id: string): boolean
		local d = Druhy.najit(id)
		return d ~= nil and Tvorove.muzeVejce(hrac, data, d)
	end
	local vysledek = Krizeni.vyber(druhA, druhB, nahodaKrizeni, vejdeSe) or Krizeni.vyber(druhA, druhB, nahodaKrizeni)
	if not vysledek or not Druhy.najit(vysledek) or not Data.pridatZlato(hrac, -Boj.CENA_KRIZENI) then
		return
	end
	local cas = Krizeni.cas(vysledek)
	data.krizeni = { a = idA :: number, b = idB :: number, druh = vysledek, konec = os.time() + cas, cas = cas }
	Data.zmeneno(hrac)
	Ukoly.pripsat(hrac, "breed")
	obnovit(hrac)
end

-- Hotove vejce z chovny do volneho hnizda veze. Kdyz pro nej neni hnizdo nebo misto v habitatu, pocka v chovne.
local function vyzvednout(hrac: Player)
	local data = prijmout(hrac)
	local k = data and data.krizeni
	if not data or not k or os.time() < k.konec then
		return
	end
	local druh = Druhy.najit(k.druh)
	if not druh or not Tvorove.datVejce(hrac, data, druh) then
		return
	end
	data.krizeni = nil
	Data.zmeneno(hrac)
	obnovit(hrac)
end

-- Vylepseni hradu za gemy (bez otevrene jeskyne jen druhe hnizdo za zlato): "hrad" prida dalsi hnizdo, "hnizdo" zrychli lihnuti ve vsech hnizdech
local function vylepsit(hrac: Player, co: unknown)
	local data = prijmout(hrac)
	if not data then
		return
	end
	if co == "hrad" then
		local cena = Config.HRAD.CENA_HNIZDA[data.hrad + 1]
		-- S passem Druha lihen uz dalsi hnizdo nad strop nepridame
		if not cena or Tvorove.pocetHnizd(hrac, data) >= Data.HNIZD then
			return
		end
		if Dul.otevreno(data.zony) then
			if not Data.pridatGemy(hrac, -cena) then
				return
			end
		elseif data.hrad > 0 or not Data.pridatZlato(hrac, -Config.HRAD.HNIZDO_ZLATO) then
			return -- bez jeskyne jde koupit jen prvni dalsi hnizdo, a to za zlato
		end
		data.hrad += 1
	elseif co == "hnizdo" then
		local dalsi = Config.HRAD.RYCHLOST[data.hnizdo + 1]
		if not dalsi or not Dul.otevreno(data.zony) or not Data.pridatGemy(hrac, -dalsi.gemy) then
			return
		end
		data.hnizdo += 1
	else
		return
	end
	Data.zmeneno(hrac)
	obnovit(hrac)
end

-- Dalsi ostrov se uz nekupuje jednim tlacitkem: hrac si koupi a uklidi useky zastaveneho mostu
-- a ostrov se odemkne po poslednim z nich (Systems/Uklid, pravidla v Shared.Mosty).
-- Zprava "Odemknout" proto uz neni (Shared.Sit).

function Tvorove.start()
	-- Kameny v hnizdech hradu se rozsveci podle casu a nad plnym habitatem se objevi mince; staci jednou za sekundu
	task.spawn(function()
		while true do
			task.wait(1)
			for _, hrac in Players:GetPlayers() do
				local data = Data.data(hrac)
				local ostrov = Ostrovy.ostrovHrace(hrac)
				if data and ostrov and ostrov.platny then
					usadit(data)
					obnovitMince(hrac, data, ostrov)
					local model = ostrov.obsah:FindFirstChild("Lihen")
					if model and model:IsA("Model") then
						for n = 1, Data.HNIZD do
							if model:GetAttribute("Sviti_" .. n) ~= nil then
								local druh, podil = postupLihne(Data.hnizdo(data, n))
								Hrad.postup(model, n, druh, podil)
							end
						end
					end
				end
			end
		end
	end)
	Sit.zprava("Vylepsit").OnServerEvent:Connect(vylepsit)
	Sit.zprava("Presadit").OnServerEvent:Connect(presadit)
	Sit.zprava("Krizit").OnServerEvent:Connect(krizit)
	Sit.zprava("VyzvednoutVejce").OnServerEvent:Connect(vyzvednout)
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
		zasobaZprav[hrac] = nil
	end)
end

return Tvorove
