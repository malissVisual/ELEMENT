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
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Passy = require(script.Parent.Passy)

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

local function poslatStav(hrac: Player)
	local data = Data.data(hrac)
	if not data then
		return
	end
	usadit(data)
	local lihen = data.lihen
	local farma = {}
	for i, pole in data.farma do
		farma[i] = { plodina = pole.plodina, zbyva = math.max(0, pole.hotovo - os.time()) }
	end
	Sit.zprava("Stav"):FireClient(hrac, {
		tvorove = data.tvorove,
		lihen = if lihen then { druh = lihen.druh, zbyva = math.max(0, lihen.konec - os.time()) } else nil,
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
	local obrys = Instance.new("UIStroke")
	obrys.Thickness = 2
	obrys.Color = Color3.fromRGB(30, 30, 30)
	obrys.Parent = napis
end

-- Jednoduchy tvor z dilu: telo, hlava, oci a rohy v barve druheho elementu
local function postavitTvora(tvor: Data.Tvor, druh: Druhy.Druh, misto: CFrame, rodic: Instance)
	local model = Instance.new("Model")
	model.Name = "Tvor_" .. tvor.id
	local velikost = 1 + (tvor.level - 1) * 0.06
	local s = 3.2 * velikost

	-- Podstavec vybehu
	local podstavec = cast(Enum.PartType.Cylinder, Vector3.new(0.3, 8, 8), misto * CFrame.new(0, 0.15, 0) * NA_VYSKU, Druhy.BARVY_ELEMENTU[druh.elementy[1]], Enum.Material.SmoothPlastic, model)
	podstavec.Name = "Vybeh"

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

local function postavitLihen(data: Data.DataHrace, povrch: CFrame, rodic: Instance)
	local model = Instance.new("Model")
	model.Name = "Lihen"
	local hnizdo = cast(Enum.PartType.Cylinder, Vector3.new(1.2, 10, 10), povrch * CFrame.new(0, 0.6, 0) * NA_VYSKU, Color3.fromRGB(150, 110, 70), Enum.Material.Wood, model)
	hnizdo.Name = "Hnizdo"
	hnizdo.CanCollide = true
	local lihen = data.lihen
	if lihen then
		local druh = Druhy.najit(lihen.druh)
		if druh then
			local vejce = cast(Enum.PartType.Ball, Vector3.new(4, 5.2, 4), povrch * CFrame.new(0, 3.6, 0), druh.barva, Enum.Material.SmoothPlastic, model)
			vejce.Name = "Vejce"
			for i = 1, 3 do
				local skvrna = cast(Enum.PartType.Ball, Vector3.one * 1.1, vejce.CFrame * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(0, (i - 2) * 1.1, -1.75), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, model)
				skvrna.Name = "Skvrna"
			end
		end
	end
	model.Parent = rodic
end

-- Mista pro tvory: pulkruh za lihni (vpredu u spawnu je volno)
local function mistoTvora(povrch: CFrame, poradi: number): CFrame
	local pocet = Config.TVOROVE.MAX_NA_OSTROVE
	local uhel = math.rad(75 + (poradi - 1) * 210 / (pocet - 1))
	local r = 36
	local pozice = povrch * CFrame.new(math.sin(uhel) * r, 0, -math.cos(uhel) * r)
	return CFrame.lookAt(pozice.Position, povrch.Position)
end

-- Znovu postavi vsechno, co ma hrac na ostrove. Potrebuje nactena data i prideleny ostrov.
local function obnovitOstrov(hrac: Player)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if not data or not ostrov or not ostrov.platny then
		return
	end
	ostrov.obsah:ClearAllChildren()
	postavitLihen(data, ostrov.povrch, ostrov.obsah)
	for poradi, tvor in data.tvorove do
		local druh = Druhy.najit(tvor.druh)
		if druh and poradi <= Config.TVOROVE.MAX_NA_OSTROVE then
			postavitTvora(tvor, druh, mistoTvora(ostrov.povrch, poradi), ostrov.obsah)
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
	if not druh or not cena or data.lihen then
		return
	end
	if not Data.pridatZlato(hrac, -cena) then
		return
	end
	data.lihen = { druh = druh.id, konec = os.time() + casLihnuti(hrac, druh) }
	Data.zmeneno(hrac)
	obnovit(hrac)
end

local function vylihnout(hrac: Player)
	local data = prijmout(hrac)
	local lihen = data and data.lihen
	if not data or not lihen or os.time() < lihen.konec then
		return
	end
	if #data.tvorove >= Config.TVOROVE.MAX_NA_OSTROVE then
		return
	end
	usadit(data)
	table.insert(data.tvorove, { id = data.dalsiId, druh = lihen.druh, level = 1, xp = 0 })
	data.dalsiId += 1
	data.objevene[lihen.druh] = true
	data.lihen = nil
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
	if not data or typeof(idA) ~= "number" or typeof(idB) ~= "number" or idA == idB or data.lihen then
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
	data.lihen = { druh = vysledek.id, konec = os.time() + casLihnuti(hrac, vysledek) }
	Data.zmeneno(hrac)
	obnovit(hrac)
end

function Tvorove.start()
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
	Ostrovy.poPrirazeni(function(hrac: Player)
		obnovit(hrac)
	end)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		posledniZprava[hrac] = nil
	end)
end

return Tvorove
