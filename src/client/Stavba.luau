--!strict
-- Stavi se primo ve hre (zadani autora 24. 12.: "ten mod te nikam neprehodi"). Hrac chodi a kamera zustava jeho.
-- Podrzi mys nebo prst na stavbe, ta se zvedne a jede po mrizce za ukazatelem; po pusteni ma u sebe tri kulata
-- tlacitka: potvrdit, zrusit a otocit o ctvrt kruhu. Build jen prida dole nabidku novych staveb.
-- Shora na cely ostrov se kamera diva, jen kdyz hrac vybira domov pro vejce nebo pro mazlicka.
-- Klient odesila jen typ, cislo ostrova, souradnice a otoceni; o vsem rozhoduje server (Shared.Stavby).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local KartaStavby = require(script.Parent.KartaStavby)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)
local Config = require(ReplicatedStorage.Shared.Config)
local Dekorace = require(ReplicatedStorage.Shared.Dekorace)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Krajina = require(ReplicatedStorage.Shared.Krajina)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)

local Stavba = {}

type Vejce = { druh: string, zbyva: number }
type HabitatStavu = Stavby.Habitat & { prijem: number, strop: number }
-- Cast stavu ze serveru, kterou stavba potrebuje (cely stav drzi Hud)
export type Stav = {
	habitaty: { HabitatStavu },
	zahony: { Stavby.Misto },
	arena: Stavby.Misto?, -- arena na souboje (nil = nestoji)
	arenaZdarma: boolean?, -- hrac ma arenu v zasobe a postavi ji za 0
	chovna: Stavby.Misto?, -- chovna na krizeni (nil = nestoji)
	chovnaZdarma: boolean?, -- hrac ma chovnu v zasobe a postavi ji za 0
	dojo: Stavby.Misto?, -- Training Dojo (nil = nestoji)
	ruiny: { [string]: Stavby.Misto }?, -- neobjevene ruiny areny a chovny (Stavby.RUINY): na jejich miste se nestavi
	ozdoby: { Dekorace.Ozdoba }?, -- ozdoby ostrova (zprava Ozdoba, do stavu je pridava Stavba.stav); o = 0 lezi v zasobe
	zony: { number },
	mosty: { number }?, -- useky zastavenych mostu (Shared.Mosty); nil = stary server
	tvorove: { { id: number, druh: string, level: number, domov: number } },
	lihen: Vejce?,
	lihen2: Vejce?,
	lihen3: Vejce?,
	startHotov: boolean?,
	nese: string?,
}

-- Co prave hrac umistuje: novou stavbu, nebo presouva stavbu `presun` (id habitatu, poradi zahonu, arena ma 1)
-- r = otoceni stavby, 0 az 3 ctvrtotacky (Stavby.svet). U ozdoby je element id druhu (Shared.Dekorace) a presun jeji poradi.
type Umisteni = { typ: string, element: string?, presun: number?, x: number?, z: number?, r: number? }

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local ink = Styl.INK
local list = Styl.ZELENA
local zlata = Styl.ZLATA
local bila = Styl.KREM
local modra = Styl.MODRA
local cervena = Styl.CERVENA
local barvaAreny = rgb(196, 92, 74)
local barvaChovny = rgb(214, 104, 160)
local barvaHabitatu = rgb(74, 128, 196)

local stav: Stav? = nil
local vybrany = 1 -- ostrov, na ktery se hrac diva
local nahled: Model? = nil
local gui: ScreenGui
local hud: ScreenGui

-- Kde na plose IslandBuilder lezi bod sveta. Gui ma ScreenInsets = None, takze na telefonu s vyrezem
-- zacina vlevo od bezpecne oblasti (nalez z iPhonu 16, 20. 12.: tlacitka nad stavbami byla o 59 px vedle).
-- WorldToScreenPoint je ve stejnych souradnicich jako AbsolutePosition, staci tedy odecist pocatek gui.
-- Na PC vyjde totez co drive pres WorldToViewportPoint.
local function bodGui(cam: Camera, bod: Vector3): Vector3
	local naObrazovce = cam:WorldToScreenPoint(bod)
	local pocatek = gui.AbsolutePosition
	return Vector3.new(naObrazovce.X - pocatek.X, naObrazovce.Y - pocatek.Y, naObrazovce.Z)
end
local menu: Frame
local meritkoMenu: UIScale
local rada: TextLabel
local nakup: TextButton
local bezDomova: TextButton
local plocha: TextButton
local karty: { TextButton } = {}
local tlacitkaZon: { TextButton } = {}
local kartyStaveb: { KartaStavby.Karta } = {} -- hlavni rada: Habitat, dojo, farma, arena, chovna
local kartyZivlu: { KartaStavby.Karta } = {} -- vyber zivlu habitatu
local kartaHabitat: KartaStavby.Karta -- karta Habitat v hlavni rade staveb: rozbali vyber zivlu
-- Lista s kartami. Jedna tabulka: soubor je u limitu 200 mistnich promennych.
local lista = {
	karty = false, -- lista prave ukazuje karty staveb
	duvod = "", -- proc nejde karta, na kterou hrac klepl (misto rady nad kartami)
	duvodDo = 0,
	krok = 0, -- cas od posledniho pohybu karet
	titul = nil :: GuiObject?,
	-- Ozdoby: karta Decor v hlavni rade otevre dalsi radu karet se sipkou zpet, po `kusu` kartach
	ozdoby = false,
	kusu = 4,
	stranka = 1,
	kartaOzdob = nil :: KartaStavby.Karta?,
	kartyOzdob = {} :: { KartaStavby.Karta },
	naStrance = {} :: { KartaStavby.Karta },
	dalsi = nil :: TextButton?,
	seznamOzdob = nil :: { Dekorace.Ozdoba }?, -- co naposledy poslal server
}
local kartaNahled: KartaStavby.Nahled -- ziva stavba na karte vybrane stavby
local tlZpetZivly: TextButton -- sipka z vyberu zivlu zpet na hlavni radu
local vyberZivlu = false -- rada staveb ukazuje ctyri zivly habitatu misto hlavni rady
local tlVolba: { TextButton } = {} -- Presunout, Vylepsit, Hotovo
local tlObyvatele: { TextButton } = {}
local tlZrusit: TextButton -- zruseni vyberu noveho domova pro mazlicka
-- Ovladani primo u pokladane stavby: potvrdit, zrusit, otocit a stitek s cenou nebo duvodem
local tlAno: TextButton
local tlNe: TextButton
local tlOtocit: TextButton
local stitekStavby: TextLabel
local bezpecna: Frame -- plocha obrazovky bez vyrezu a horni listy (meri se podle ni, kam smi tlacitka)
local tlStavby: { { t: TextButton, typ: string, id: number, x: number, z: number, strana: number } } = {}
local karta: Frame
local kartaPruh: Frame
local kartaJmeno: TextLabel
local kartaHvezdy: TextLabel
local kartaPopis: TextLabel
local kartaPlneni: Frame
local kartaZlato: TextLabel
local konecStavby: TextButton -- Back v rade ostrovu
-- Mala obrazovka (telefon, male okno): karta vybrane stavby ma jeden radek pres sirku nabidky a nabidka pod ni
-- je bez rady ostrovu. Dohromady zakryvaji asi 110 px misto 190 a ostrov zustane videt (nalez z iPhonu 16, 20. 12.).
local uzkaKarta = false
local posunKamery = 0 -- o kolik studu je kamera v Build posunuta, aby vybrana stavba nebyla pod kartou
local stavPrijat = 0 -- os.clock(), kdy prisel posledni stav

local lihnuti = false
local lihen = 1 -- ze ktereho hnizda se prave vybira domov
local umisteni: Umisteni? = nil
local oznacena: { typ: string, id: number }? = nil
local presazuji: number? = nil -- id mazlicka, kteremu hrac vybira jiny habitat
local zvyrazneni: Model? = nil -- svitici ram a sipka nad mistem, kde stavba bude stat
local duch: Part? = nil -- zeleny nebo cerveny podklad pod pokladanou stavbou
-- Pruhledny nahled stavby v plne podobe. Za mistem na mrizce (nahledCil) dojizdi plynule (nahledJe).
local nahledStavby: Model? = nil
local nahledKlic = ""
local nahledJe: CFrame? = nil
local nahledCil: CFrame? = nil
local sipkaDveri: { Part } = {} -- sipka pred vchodem nahledu: kam stavba po otoceni miri
-- Presouvana stavba na puvodnim miste neni videt (jen u tohoto hrace), dokud se presun nepotvrdi nebo nezrusi
local skryte: { [Instance]: boolean } = {}
local skrytoDo = 0 -- po potvrzeni presunu: nejdele do kdy cekat na novy stav ze serveru
-- Tazeni nahledu: mysi (tazeny = nil) nebo prstem (tazeny = jeho dotyk). Dva prsty kameru oddaluji.
local tahnu = false
local tazeny: InputObject? = nil
local ukazatel: Vector3? = nil -- kde je mys nebo prst, dokud tahne
-- Stisk na stavbe, ktery jeste neni tazeni: po PODRZET sekundach (nebo kdyz se mys rozjede) se stavba zvedne
type Podrzeni = { typ: string, id: number, o: number, od: number, pozice: Vector3, dotyk: InputObject? }
local podrzeni: Podrzeni? = nil
local tuk: { od: number, pozice: Vector3, dotyk: InputObject? }? = nil -- kratky stisk pri pokladani: stavba na to misto skoci
local rychle = false -- stavba se chytla primo ve hre bez Build: po potvrzeni nebo zruseni se vsechno zase schova
local posunUchopu = Vector2.zero -- o kolik je stred stavby vedle bodu, za ktery ji hrac drzi
local tahPohnut = false -- ukazatel se od uchopeni pohnul (teprve pak smi kraj obrazovky posouvat kameru)
local zdvih = 0 -- jak vysoko je tazena stavba nad zemi
local kameraTazeni: CFrame? = nil -- behem tazeni kamera stoji a posouva se jen u kraje obrazovky
local prstenec: Frame -- krouzek u ukazatele, ktery se pri drzeni stahuje
local vyznaceni: Part? = nil -- zlaty podklad pod stavbou vybranou v Build
local uzPresouval = false -- hrac uz stavbu jednou podrzel: napoveda "Hold to move" se vic neukaze
local PODRZET = 0.32
local POHYB_STISKU = 14 -- px: o tolik se prst smi pohnout, aby to jeste bylo drzeni a ne otaceni kamery
local DOSAH_UCHOPU = 150 -- studu od kamery
local VYSKY: { [string]: number } = { habitat = 4, zahon = 8, arena = 12, chovna = 13, dojo = 10 } -- vyska, za kterou jde stavbu chytit
local function vyskaStavby(typ: string, id: string?): number
	local d = if typ == "ozdoba" then Dekorace.najit(id) else nil
	return if d then d.vyska else VYSKY[typ] or 6
end
local kameraCil: Vector3? = nil -- kam se kamera v Build prave diva (plynuly prechod mezi celkem a detailem)
local kameraVyska = 0
local PRUHLEDNOST_NAHLEDU = 0.45

local volnaKamera = false -- kameru prave ovlada hrac (vychozi kamera Robloxu)
local prvniPohled = false
local PRVNI_ODDALENI = 32 -- bliz nez driv: hrad je hned u clunu a na telefonu ma byt postava i napisy videt
local smerVolne: Vector3? = nil -- kam se hrac dival, nez kameru prevzala stavba nebo melodie
local NEJVETSI_ODDALENI = 130
local SIRKA_MENU = 700
local RADA_PISMO = 17 -- pismo rady nad tlacitky; dlouha rada se zalomi na dva radky o 2 body mensi
local RADA_OSTROVU = 124 -- stred rady s kartami ostrovu a tlacitkem Back od vrchu nabidky
local RADA_ZAMCENY = 70 -- totez u ostrova, ktery hrac nema: hned pod radou (tlacitka maji na telefonu az 56 na vysku)
-- Plocha pro prst (nalez z iPhonu 16, 20. 12.): kdyz je nabidka zmensena (telefon), maji tlacitka
-- na obrazovce aspon 40 px. Pri meritku 1 (PC) zustava vsechno, jak bylo.
local PRST = 44
local NEJVYSSI_RADEK = 72 -- strop vysky tlacitek nabidky na zmensene obrazovce: 44 px az po meritko 0,61 (obrazovka vysoka 320 px)
local RADEK_BEZ_POSUNU = 56 -- do teto vysky se dva radky vejdou do puvodniho rozlozeni; vyssi radky nabidku roztahnou
local RADA_STAVEB = 64 -- stred rady tlacitek staveb od vrchu nabidky
local KARTA_OD, KARTA_VYSKA = 38, 100 -- karty staveb pri hre; na mape jsou nizke jako ostatni tlacitka
local SIPKA_ZPET = 72 -- sirka mista pro sipku zpet z vyberu zivlu: i na telefonu ma tlacitko pres 40 px
local navicRadek = 0 -- o kolik bodu jsou radky vyssi nez RADEK_BEZ_POSUNU (jen zmensena nabidka na telefonu)
local NEJMENSI_PISMO = 11 -- stitek parcely na telefonu
local tlMenu: { { t: TextButton, vyska: number, y: number } } = {} -- tlacitka nabidky, jejich navrzena vyska a stred radku
local vyskaPrst = 0 -- nejmensi vyska tlacitek nabidky, ktera je prave nastavena
-- Stredy a sirky viditelnych tlacitek nad stavbami v poslednim snimku (px), pro omezeni plochy pro prst
local videtTl: { TextButton } = {}
local videtX: { number } = {}
local videtY: { number } = {}
local videtSirka: { number } = {}

-- Pohled shora na cely ostrov: jen vyber domova pro vejce nebo stehovaneho mazlicka
local function shora(): boolean
	return (lihnuti or presazuji ~= nil) and umisteni == nil
end

local function zvuk(rychlost: number)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/volume_slider.ogg"
	s.PlaybackSpeed = rychlost
	s.Volume = 0.45
	s.PlayOnRemove = true
	s.Parent = gui
	s:Destroy()
end

local function domov(): CFrame?
	local index = hrac:GetAttribute("Ostrov")
	if typeof(index) ~= "number" then return nil end
	return Rozlozeni.stredOstrova(index) * CFrame.new(0, Config.OSTROV.VYSKA_TRAVY, 0)
end

-- Nahled dalsiho ostrova za zastavenym mostem stavi server (Systems/Uklid, slozka Zones na ostrove hrace)
local function nahledZeServeru(cislo: number): boolean
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local model = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = model and model:FindFirstChild("Obsah")
	local zony = obsah and obsah:FindFirstChild("Zones")
	return zony ~= nil and zony:FindFirstChild("Preview_" .. cislo) ~= nil
end

local function tlacitko(rodic: Instance, napis: string, barva: Color3): TextButton
	local t = Instance.new("TextButton")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	t.Text = napis
	t.TextSize = 18
	t.TextColor3 = bila
	t.BackgroundColor3 = barva
	t.BorderSizePixel = 0
	t.Parent = rodic
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, 12)
	roh.Parent = t
	local obrys = Instance.new("UIStroke")
	obrys.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	obrys.Color = ink
	obrys.Thickness = 2.5
	obrys.Parent = t
	return t
end

-- Tmavsi spodni okraj barvi i vlastni text tlacitka, proto text v liste kresli jeho dite
local function popisek(t: TextButton, vyska: number)
	Styl.okraj(t, vyska, 4)
	local napis = Instance.new("TextLabel")
	napis.Name = "Caption"
	napis.BackgroundTransparency = 1
	napis.Position = UDim2.fromOffset(3, 0)
	napis.Size = UDim2.new(1, -6, 1, -4)
	napis.FontFace = t.FontFace
	napis.TextWrapped = true
	napis.ZIndex = 2
	napis.Parent = t
	local function prevzit()
		napis.Text = t.Text
		napis.TextSize = t.TextSize
		napis.TextColor3 = t.TextColor3
	end
	t.TextTransparency = 1
	for _, vlastnost in { "Text", "TextSize", "TextColor3" } do
		t:GetPropertyChangedSignal(vlastnost):Connect(prevzit)
	end
	prevzit()
end

local function zapnout(t: TextButton, lze: boolean, barva: Color3)
	t.Active = lze
	t.AutoButtonColor = lze
	t.BackgroundColor3 = if lze then barva else Styl.KARTA
	t.TextColor3 = if not lze then Styl.TLUMENA elseif barva == zlata then ink else bila
end

-- Rozmisti karty staveb: pri hre vysoke se stavbou nahore, na mape nizke (vyska radku jako ostatni tlacitka)
local function rozlozitKarty(vTerenu: boolean)
	local h = if vTerenu then KARTA_VYSKA else math.max(52, vyskaPrst)
	local y = if vTerenu then KARTA_OD + KARTA_VYSKA / 2 else RADA_STAVEB + navicRadek / 2
	local function rada(seznam: { KartaStavby.Karta }, od: number, vpravo: number?)
		local dil = (SIRKA_MENU - 6 - od - (vpravo or 0)) / math.max(#seznam, 1)
		for i, k in seznam do
			KartaStavby.rozlozit(k, od + dil * (i - 0.5), y, dil - 8, h, not vTerenu)
		end
	end
	rada(kartyStaveb, 6)
	rada(kartyZivlu, if tlZpetZivly.Visible then 6 + SIPKA_ZPET else 6)
	rada(lista.naStrance, 6 + SIPKA_ZPET, SIPKA_ZPET)
	tlZpetZivly.Position = UDim2.fromOffset(6 + SIPKA_ZPET / 2, y)
	tlZpetZivly.Size = UDim2.fromOffset(SIPKA_ZPET - 8, h)
	local dalsi = lista.dalsi
	if dalsi then
		dalsi.Position = UDim2.fromOffset(SIRKA_MENU - 6 - SIPKA_ZPET / 2, y)
		dalsi.Size = UDim2.fromOffset(SIPKA_ZPET - 8, h)
	end
end

-- Rozmery karty vybrane stavby a nabidky pod ni podle velikosti obrazovky (viz uzkaKarta)
local function rozlozitKartu()
	local uzka = uzkaKarta
	local sKartou = uzka and karta.Visible
	local pokladna = kartaPlneni.Parent :: Frame
	local sPokladnou = pokladna.Visible
	-- Pri pokladani stavby zbyde z nabidky jen radek s radou: ovladani je primo u stavby
	local pokladam = umisteni ~= nil
	-- U ostrova, ktery hrac nema, se nic nestavi: z nabidky zbyde rada (dva radky) a rada ostrovu.
	-- Prazdny pruh po tlacitkach staveb mizi, rada ostrovu se posune pod radu.
	local s = stav
	local zamceny = not pokladam and not sKartou and oznacena == nil and presazuji == nil and s ~= nil and not Stavby.ma(s.zony, vybrany)
	-- Vyssi radky (navicRadek) rostou od sveho horniho okraje dolu: prvni radek ma stred o pulku niz,
	-- druhy o jeden a pul, nabidka je o tolik vyssi, kolik radku ukazuje.
	local vTerenu = not shora() -- pri hre staci jeden radek staveb: ostrov urcuje misto, kde hrac stoji
	local radaOstrovu = UDim.new(0, if zamceny then RADA_ZAMCENY + navicRadek / 2 else RADA_OSTROVU + navicRadek * 1.5)
	menu.Size = UDim2.fromOffset(
		SIRKA_MENU,
		if lista.karty and vTerenu then KARTA_OD + KARTA_VYSKA + 8 elseif pokladam then 36 elseif sKartou or vTerenu then 98 + navicRadek elseif zamceny then RADA_ZAMCENY + 34 + navicRadek else 156 + 2 * navicRadek
	)
	for _, t in karty do
		t.Visible = not sKartou and not pokladam and not vTerenu
		t.Position = UDim2.new(t.Position.X, radaOstrovu)
	end
	konecStavby.Visible = not sKartou and not pokladam
	konecStavby.Position = UDim2.new(konecStavby.Position.X, if vTerenu then UDim.new(0, -28) else radaOstrovu)
	rozlozitKarty(vTerenu)
	if uzka then
		-- Jeden radek: jmeno, hvezdicky, popis a u habitatu pokladna vpravo
		karta.Size = UDim2.fromOffset(SIRKA_MENU, 40)
		kartaPruh.Position = UDim2.fromOffset(5, 4)
		kartaPruh.Size = UDim2.fromOffset(44, 32)
		kartaJmeno.Position = UDim2.fromOffset(56, 8)
		kartaJmeno.Size = UDim2.fromOffset(162, 24)
		kartaHvezdy.Position = UDim2.fromOffset(222, 8)
		kartaHvezdy.Size = UDim2.fromOffset(76, 24)
		kartaHvezdy.TextXAlignment = Enum.TextXAlignment.Left
		kartaPopis.Position = UDim2.fromOffset(306, 8)
		kartaPopis.Size = UDim2.fromOffset(if sPokladnou then 196 else 384, 24)
		pokladna.Position = UDim2.fromOffset(510, 10)
		pokladna.Size = UDim2.fromOffset(180, 20)
	else
		karta.Size = UDim2.fromOffset(510, 88)
		kartaPruh.Position = UDim2.fromOffset(8, 8)
		kartaPruh.Size = UDim2.fromOffset(94, 70)
		kartaJmeno.Position = UDim2.fromOffset(112, 6)
		kartaJmeno.Size = UDim2.fromOffset(260, 24)
		kartaHvezdy.Position = UDim2.fromOffset(380, 6)
		kartaHvezdy.Size = UDim2.fromOffset(118, 24)
		kartaHvezdy.TextXAlignment = Enum.TextXAlignment.Right
		kartaPopis.Position = UDim2.fromOffset(112, 29)
		kartaPopis.Size = UDim2.fromOffset(388, 24)
		pokladna.Position = UDim2.fromOffset(112, 55)
		pokladna.Size = UDim2.fromOffset(388, 20)
	end
end

local function uklidit()
	if nahled then
		nahled:Destroy()
		nahled = nil
	end
end

local function gemy(): number
	local hodnota = hrac:GetAttribute("Gemy")
	return if typeof(hodnota) == "number" then hodnota else 0
end

local function zlato(): number
	local hodnota = hrac:GetAttribute("Zlato")
	return if typeof(hodnota) == "number" then hodnota else 0
end

-- Vejce v hnizde n
local function vHnizde(s: Stav, n: number): Vejce?
	return if n == 1 then s.lihen elseif n == 2 then s.lihen2 elseif n == 3 then s.lihen3 else nil
end

local function obyvatel(s: Stav, habitat: number): number
	local pocet = 0
	for _, tvor in s.tvorove do
		if tvor.domov == habitat then pocet += 1 end
	end
	return pocet
end

local function najitHabitat(s: Stav, id: number): HabitatStavu?
	for _, h in s.habitaty do
		if h.id == id then return h end
	end
	return nil
end

-- Vejde se mazlicek druhu `druh` do habitatu?
local function vejdeSe(s: Stav, h: HabitatStavu, druh: Druhy.Druh): boolean
	return Stavby.muzeBydlet(druh, h.element) and obyvatel(s, h.id) < Stavby.kapacita(h.uroven)
end

-- Hrac bez mazlicka stavi habitat jen pro vejce, ktere ma (stejne pravidlo ma server)
local function pasujeNaVejce(s: Stav, element: string): boolean
	local vejce: { string } = {}
	for n = 1, 3 do
		local v = vHnizde(s, n)
		if v then table.insert(vejce, v.druh) end
	end
	if s.nese and s.nese ~= "" then table.insert(vejce, s.nese) end
	if #vejce == 0 then return s.startHotov ~= false end -- nejdriv prvni vejce (stejne pravidlo ma server)
	for _, id in vejce do
		local druh = Druhy.najit(id)
		if druh and Stavby.muzeBydlet(druh, element) then return true end
	end
	return false
end

-- Zivel prvniho vejce, ktere hrac ma (v hnizde nebo v naruci): jeho habitat stavi hrac bez mazlicka
local function zivelVejce(s: Stav): string?
	local id = if s.nese and s.nese ~= "" then s.nese else nil
	for n = 1, 3 do
		local v = vHnizde(s, n)
		if not id and v then id = v.druh end
	end
	local druh = if id then Druhy.najit(id) else nil
	return if druh then Druhy.JMENA_ELEMENTU[druh.elementy[1]] else nil
end

-- Uroven habitatu, ktery hrac prave stehuje (urcuje velikost). Nova stavba ma uroven 1, ozdoba poradi sveho druhu.
local function urovenUmisteni(s: Stav, u: Umisteni): number
	if u.typ == "habitat" and u.presun then
		local h = najitHabitat(s, u.presun)
		return if h then h.uroven else 1
	end
	return if u.typ == "ozdoba" then Dekorace.index(u.element) or 1 else 1
end

local function textDuvodu(duvod: string?): string?
	return if duvod == "breh" then Texty.NEJDE_BREH elseif duvod == "cesta" then Texty.NEJDE_CESTA
		elseif duvod == "zona" then Texty.NEJDE_ZONA elseif duvod == "neporadek" then Texty.NEJDE_NEPORADEK
		elseif duvod == "obsazeno" then Texty.NEJDE_OBSAZENO elseif duvod == "ruina" then Texty.NEJDE_RUINA
		elseif duvod == "terasa" then Texty.NEJDE_TERASA elseif duvod == "dvere" then Texty.NEJDE_DVERE
		elseif duvod == "vchod" then Texty.OZDOBY.vchod else nil
end

-- Cena toho, co hrac umistuje (presun je zdarma). nil = uz dalsi postavit nejde. Druha hodnota: plati se v gemech.
local function cena(s: Stav, u: Umisteni): (number?, boolean?)
	if u.presun then return 0 end
	if u.typ == "ozdoba" then return Dekorace.cena(s.ozdoby, u.element or "") end
	if u.typ == "zahon" then return Config.BUDOVY.ZAHONY[#s.zahony + 1] end
	if u.typ == "arena" then
		-- Jedna na hrace a nekupuje se: hrac ji objevi jako ruinu (N8). Postavit ji jde jen ze zasoby stareho profilu.
		return if not s.arena and s.arenaZdarma then 0 else nil
	end
	if u.typ == "chovna" then
		return if not s.chovna and s.chovnaZdarma then 0 else nil
	end
	if u.typ == "dojo" then
		return if s.dojo then nil else Config.BUDOVY.DOJO
	end
	return Stavby.cenaHabitatu(#s.habitaty)
end

-- Hrac bez mazlicka a bez vejce si musi nechat zlato na prvni vejce (stejne pravidlo ma server
-- u farmy, jejiho vylepseni a areny). Neplati, dokud ma prvni vejce zdarma pred sebou nebo v naruci.
local function chybiNaVejce(s: Stav, c: number): boolean
	if c <= 0 or #s.tvorove > 0 or s.lihen or s.lihen2 or s.lihen3 then return false end
	if s.startHotov == false or (s.nese ~= nil and s.nese ~= "") then return false end
	return zlato() - c < Druhy.MIN_CENA
end

-- Da se stavba postavit tam, kde ted lezi nahled? Vraci i text, proc ne.
local function lzeZde(s: Stav, u: Umisteni): (boolean, string?)
	if not u.x or not u.z then return false, nil end
	local c, zaGemy = cena(s, u)
	if not c then return false, nil end
	local ok, duvod = Stavby.lze(s :: any, u.typ, vybrany, u.x, u.z, if u.presun then u.typ else nil, u.presun, urovenUmisteni(s, u), nil, Stavby.otoceni(u.r))
	if not ok then
		return false, textDuvodu(duvod)
	end
	if zaGemy then
		return gemy() >= c, if gemy() < c then Texty.OZDOBY.malo else nil
	end
	if zlato() < c then return false, Texty.NEJDE_ZLATO end
	if u.typ ~= "habitat" and chybiNaVejce(s, c) then return false, Texty.NEJDE_ZLATO end
	return true, nil
end

-- Kandidati na misto: body mrizky serazene od mista, kde byva volno (vedle cesty pred hradem)
local kandidati: { Vector3 }? = nil
local function najitMisto(s: Stav, u: Umisteni): (number?, number?)
	if not kandidati then
		local seznam: { Vector3 } = {}
		for x = -70, 70, 2 do
			for z = -70, 70, 2 do
				table.insert(seznam, Vector3.new(x, 0, z))
			end
		end
		kandidati = seznam
	end
	-- Nova stavba se nabidne pred hracem: kousek ve smeru, kam se diva kamera
	local odkud = Vector3.new(-12, 0, -12)
	local zaklad, postava, cam = domov(), hrac.Character, workspace.CurrentCamera
	if zaklad and postava and cam then
		local vpred = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
		local bod = postava:GetPivot().Position + (if vpred.Magnitude > 0.05 then vpred.Unit * 16 else Vector3.zero)
		local mistni = Pozemky.stred(zaklad, vybrany):PointToObjectSpace(bod)
		if math.max(math.abs(mistni.X), math.abs(mistni.Z)) < Obrys.NEJVETSI then
			odkud = Vector3.new(mistni.X, 0, mistni.Z)
		end
	end
	table.sort(kandidati :: { Vector3 }, function(a: Vector3, b: Vector3): boolean
		return (a - odkud).Magnitude < (b - odkud).Magnitude
	end)
	-- Nejdriv misto, ktere necha volno pred dvermi areny a chovny (Stavby.volnoPredDvermi), jinak prvni, kam se vejde
	local zalozni: Vector3? = nil
	for _, bod in kandidati :: { Vector3 } do
		if Stavby.lze(s :: any, u.typ, vybrany, bod.X, bod.Z, if u.presun then u.typ else nil, u.presun, urovenUmisteni(s, u), nil, Stavby.otoceni(u.r)) then
			if Stavby.volnoPredDvermi(s :: any, u.typ, vybrany, bod.X, bod.Z, urovenUmisteni(s, u), u.r) then
				return bod.X, bod.Z
			end
			zalozni = zalozni or bod
		end
	end
	if zalozni then
		return zalozni.X, zalozni.Z
	end
	return nil, nil
end

local function zrusitDucha()
	if zvyrazneni then
		zvyrazneni:Destroy()
		zvyrazneni = nil
	end
	if duch then
		duch:Destroy()
		duch = nil
	end
	if nahledStavby then
		nahledStavby:Destroy()
		nahledStavby = nil
	end
	nahledKlic = ""
	nahledJe = nil
	nahledCil = nil
	table.clear(sipkaDveri)
end

-- Obsah ostrova hrace (stavby, ktere postavil server)
local function obsahOstrova(): Instance?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local model = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	return model and model:FindFirstChild("Obsah")
end

-- Presouvana stavba: na puvodnim miste ji schovame (jen u tohoto hrace, pres LocalTransparencyModifier),
-- jinak by se pruhledny nahled po otoceni na miste prolinal s jejimi stenami.
local function skrytStavbu(typ: string, id: number)
	local obsah = obsahOstrova()
	if not obsah then
		return
	end
	local function skryt(d: Instance)
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
			skryte[d] = true
		elseif d:IsA("Decal") then
			d.LocalTransparencyModifier = 1
			skryte[d] = true
		elseif d:IsA("LayerCollector") and d.Enabled then
			d.Enabled = false
			skryte[d] = true
		end
	end
	local koren: Instance? = if typ == "habitat" then obsah:FindFirstChild("Habitat_" .. id)
		elseif typ == "arena" then obsah:FindFirstChild("Arena")
		elseif typ == "chovna" then obsah:FindFirstChild("BreedingDen")
		elseif typ == "dojo" then obsah:FindFirstChild("TrainingDojo")
		elseif typ == "ozdoba" then obsah:FindFirstChild("Ozdoba_" .. id) else nil
	if koren then
		for _, d in koren:GetDescendants() do
			skryt(d)
		end
	elseif typ == "zahon" then
		-- Farmy sdili jeden model: jedne patri vsechno nad jeji deskou
		local farma = obsah:FindFirstChild("Farma")
		local deska = farma and farma:FindFirstChild("Zahon_" .. id)
		if farma and deska and deska:IsA("BasePart") then
			local pul = deska.Size.X / 2 + 0.6
			for _, d in farma:GetDescendants() do
				if d:IsA("BasePart") then
					local mistne = deska.CFrame:PointToObjectSpace(d.Position)
					if math.abs(mistne.X) <= pul and math.abs(mistne.Z) <= pul then
						skryt(d)
						for _, v in d:GetDescendants() do
							skryt(v)
						end
					end
				end
			end
		end
	end
end

local function odkrytStavbu()
	for d in skryte do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
		elseif d:IsA("Decal") then
			d.LocalTransparencyModifier = 0
		elseif d:IsA("LayerCollector") then
			d.Enabled = true
		end
	end
	table.clear(skryte)
	skrytoDo = 0
end

-- Postavi nahled stejnymi staviteli jako server, takze vypada presne jako stavba, ktera tu vyroste
local function postavitNahled(s: Stav, u: Umisteni, misto: CFrame, uroven: number): Model
	local h = if u.typ == "habitat" and u.presun then najitHabitat(s, u.presun) else nil
	local farma = if u.typ == "zahon" and u.presun then s.zahony[u.presun] else nil
	-- Presouvana stavba je skoro plna: vypada, ze ji hrac opravdu drzi
	local model = KartaStavby.model(u.typ, if h then h.element else u.element, if farma then Plodiny.urovenFarmy(farma) else uroven, misto, if u.presun then 0.08 else PRUHLEDNOST_NAHLEDU)
	-- Sipka pred vchodem: tri stupne od nejsirsiho, miri ven ze stavby
	local pul = Stavby.strana(u.typ, uroven) / 2
	table.clear(sipkaDveri)
	local mensi = if u.typ == "ozdoba" then math.min(1, pul / 6) else 1 -- male ozdobe sipka jen ukazuje, kde ma predek
	for i, sirka in { 4.2 * mensi, 2.8 * mensi, 1.4 * mensi } do
		local dil = Instance.new("Part")
		dil.Name = "Door"
		dil.Anchored = true
		dil.CanCollide = false
		dil.CanQuery = false
		dil.CanTouch = false
		dil.CastShadow = false
		dil.Material = Enum.Material.Neon
		dil.Transparency = 0.15
		dil.Size = Vector3.new(sirka, 0.2, 0.9)
		dil.CFrame = misto * CFrame.new(0, 0.3, -pul - 0.4 - i * 0.95)
		dil.Parent = model
		sipkaDveri[i] = dil
	end
	model.Parent = workspace
	return model
end

-- Ram kolem podkladu a velka sipka shora (autor 24. 12.: po koupi zvyraznit misto pro stavbu).
-- Dily: Edge_1 az 4 a Arrow_1 az 3, polohu a barvu jim kazdy snimek dava pohnoutZvyraznenim.
local function postavitZvyrazneni(): Model
	local m = Instance.new("Model")
	m.Name = "BuildSpot"
	local function dil(jmeno: string, velikost: Vector3)
		local p = Instance.new("Part")
		p.Name = jmeno
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = Enum.Material.Neon
		p.Size = velikost
		p.Parent = m
	end
	for i = 1, 4 do
		dil("Edge_" .. i, Vector3.one)
	end
	for i, sirka in { 1.4, 3.2, 5 } do
		dil("Arrow_" .. i, Vector3.new(sirka, 0.9, sirka))
	end
	dil("Arrow_4", Vector3.new(1.6, 2.6, 1.6))
	m.Parent = workspace
	return m
end

local function pohnoutZvyraznenim()
	local m, podklad = zvyrazneni, duch
	if not m or not podklad then
		return
	end
	local t = os.clock()
	local puls = 0.5 + 0.5 * math.sin(t * 5)
	local barva = podklad.Color:Lerp(Color3.new(1, 1, 1), 0.15 + 0.3 * puls)
	local pul = podklad.Size.X / 2 + 0.5 + 0.3 * puls
	local vyska = 1
	if nahledStavby then
		local cf, velikost = nahledStavby:GetBoundingBox()
		vyska = math.max(1, cf.Position.Y + velikost.Y / 2 - podklad.Position.Y)
	end
	for _, d in m:GetChildren() do
		if d:IsA("BasePart") then
			local cislo = tonumber(string.sub(d.Name, -1)) or 1
			d.Color = barva
			if string.sub(d.Name, 1, 4) == "Edge" then
				d.Size = Vector3.new(2 * pul + 0.5, 0.5, 0.5)
				d.CFrame = podklad.CFrame * CFrame.Angles(0, cislo * math.pi / 2, 0) * CFrame.new(0, 0.2, pul)
			else
				d.Transparency = if tahnu then 1 else 0
				local nad = vyska + 1.6 + 0.9 * math.abs(math.sin(t * 3))
				d.CFrame = podklad.CFrame * CFrame.new(0, nad + (if cislo == 4 then 3.9 else (cislo - 1) * 0.9), 0)
			end
		end
	end
end

local function ukazatDucha(s: Stav, u: Umisteni)
	local zaklad = domov()
	if not zaklad or not u.x or not u.z then
		zrusitDucha()
		return
	end
	local dil = duch
	if not dil then
		local novy = Instance.new("Part")
		novy.Name = "BuildGhost"
		novy.Anchored = true
		novy.CanCollide = false
		novy.CanQuery = false
		novy.CanTouch = false
		novy.CastShadow = false
		novy.Material = Enum.Material.SmoothPlastic
		novy.Transparency = 0.45
		novy.Parent = workspace
		duch = novy
		dil = novy
		if not zvyrazneni then
			zvyrazneni = postavitZvyrazneni()
		end
	end
	local uroven = urovenUmisteni(s, u)
	local strana = Stavby.strana(u.typ, uroven)
	local misto = Stavby.svet(zaklad, vybrany, u.x, u.z, u.r)
	-- Podklad sedi presne na mrizce a hned, nahled stavby za nim plynule dojede (kamera())
	dil.Size = Vector3.new(strana, 0.5, strana)
	dil.CFrame = misto * CFrame.new(0, 0.45, 0)
	dil.Color = if lzeZde(s, u) then rgb(90, 220, 120) else rgb(235, 80, 70)
	local farma = if u.typ == "zahon" and u.presun then s.zahony[u.presun] else nil
	local klic = `{u.typ}:{u.element or ""}:{u.presun or 0}:{uroven}:{if farma then Plodiny.urovenFarmy(farma) else 1}:{vybrany}`
	if not nahledStavby or nahledKlic ~= klic then
		if nahledStavby then
			nahledStavby:Destroy()
		end
		nahledStavby = postavitNahled(s, u, misto, uroven)
		nahledKlic = klic
		nahledJe = misto
	end
	nahledCil = misto
	-- U areny a chovny sipka zoranzovi, kdyz pred dvermi neni volno (stavet se tu smi, jen se ke dverim hur chodi)
	local volno = Stavby.volnoPredDvermi(s :: any, u.typ, vybrany, u.x, u.z, uroven, u.r)
	-- Miri-li dvere do steny terasy, lezela by sipka ve skale: zvedne se na zem, ktera pred dvermi opravdu je.
	-- Dily sipky patri k nahledu a jedou s nim (PivotTo), staci je posadit vuci jeho soucasnemu mistu.
	local xd, zd = Stavby.predDvermi(u.x, u.z, strana, u.r)
	local vys = math.max(0, Obrys.vyska(vybrany, xd, zd) - Obrys.vyska(vybrany, u.x, u.z))
	local pivot = if nahledStavby then nahledStavby:GetPivot() else misto -- vcetne zdvihu pri tazeni
	for i, cast in sipkaDveri do
		cast.Color = if volno then bila else rgb(255, 150, 60)
		cast.CFrame = pivot * CFrame.new(0, 0.3 + vys, -strana / 2 - 0.4 - i * 0.95)
	end
end

local function indexZony(i: number): number
	return (vybrany - 1) * Zony.NA_OSTROV + i
end

-- Stav zony. Dokud server zony neposlal, bereme je jako uklizene.
local function stavZony(zona: number): number
	local s = stav
	return if s then (s.zony[zona] or 0) else 0
end

-- Druh vejce, kteremu hrac prave vybira habitat (lihnuti), nebo druh stehovaneho mazlicka
local function hledanyDruh(s: Stav): Druhy.Druh?
	if presazuji then
		for _, tvor in s.tvorove do
			if tvor.id == presazuji then return Druhy.najit(tvor.druh) end
		end
		return nil
	end
	if lihnuti then
		local vejce = vHnizde(s, lihen)
		return if vejce then Druhy.najit(vejce.druh) else nil
	end
	return nil
end

-- Zlaty podklad pod stavbou, kterou ma hrac v Build vybranou
local function ukazatVyber(s: Stav)
	local oz, zaklad = oznacena, domov()
	local m: any = nil
	if oz and zaklad and not umisteni and not shora() then
		m = if oz.typ == "habitat" then najitHabitat(s, oz.id) elseif oz.typ == "arena" then s.arena
			elseif oz.typ == "chovna" then s.chovna elseif oz.typ == "dojo" then s.dojo
			elseif oz.typ == "ozdoba" then Stavby.ozdoby(s)[oz.id] else s.zahony[oz.id]
	end
	if not m or not oz or not zaklad then
		if vyznaceni then
			vyznaceni:Destroy()
			vyznaceni = nil
		end
		return
	end
	local dil = vyznaceni
	if not dil then
		local novy = Instance.new("Part")
		novy.Name = "BuildSelected"
		novy.Anchored = true
		novy.CanCollide = false
		novy.CanQuery = false
		novy.CanTouch = false
		novy.CastShadow = false
		novy.Material = Enum.Material.Neon
		novy.Color = zlata
		novy.Transparency = 0.35
		novy.Parent = workspace
		vyznaceni = novy
		dil = novy
	end
	local strana = Stavby.strana(oz.typ, if oz.typ == "habitat" then m.uroven elseif oz.typ == "ozdoba" then Dekorace.index(m.id) else 1) + 1.6
	dil.Size = Vector3.new(strana, 0.3, strana)
	dil.CFrame = Stavby.svet(zaklad, m.o, m.x, m.z, m.r) * CFrame.new(0, 0.1, 0)
end

local function novaStavbaTlacitko(): TextButton
	local t = tlacitko(gui, "", ink)
	t.ZIndex = 2
	t.TextWrapped = true
	return t
end

local function obnovit()
	-- Ostatni moduly (panel vybehu, vyloha farmy) podle atributu poznaji, ze hrac prave poklada stavbu
	gui:SetAttribute("Placing", gui.Enabled and umisteni ~= nil)
	if not gui.Enabled then return end
	local zaklad = domov()
	local s = stav
	if not zaklad or not s then return end
	local zamceno = not Stavby.ma(s.zony, vybrany) -- ostrovy nejdou popořadě, hrac muze mit Frost bez Blossomu
	local mam = zlato()
	if not zamceno or nahledZeServeru(vybrany) then
		uklidit() -- nahled dalsiho ostrova stavi server spolu se zastavenym mostem, druhy pres nej nedelame
	elseif not nahled then
		local model = Krajina.ostrov(zaklad, vybrany, true)
		model.Parent = workspace
		nahled = model
	end
	for i, t in karty do
		local info = Config.OSTROVY[i]
		local staveb = 0
		for _, h in s.habitaty do
			if h.o == i then staveb += 1 end
		end
		local detail = if not Stavby.ma(s.zony, i) then Texty.ZAMCENY_OSTROV else Texty.pocetHabitatu(staveb)
		t.Text = info.jmeno .. "\n" .. detail
		t.BackgroundColor3 = if i == vybrany then zlata elseif Stavby.ma(s.zony, i) then list else Styl.KARTA
		t.TextColor3 = if i == vybrany then ink else bila
	end
	nakup.Visible = zamceno and umisteni == nil
	local mamTvora = #s.tvorove > 0
	-- Ostrov se neodemyka tlacitkem: hrac si koupi a uklidi useky zastaveneho mostu (Shared.Mosty).
	-- Tady je jen stav mostu, kupuje se u cedule na moste.
	local uklizeno, useku = Mosty.uklizeno(s.mosty or {}, vybrany)
	nakup.BackgroundColor3 = ink
	nakup.Active = false
	nakup.Text = if not mamTvora then Texty.ZADNY_TVOR else Texty.mostStav(uklizeno, useku)

	local druh = hledanyDruh(s)
	local u = umisteni
	local vybira = druh ~= nil -- hrac vybira habitat pro vejce nebo mazlicka

	-- Zony vybraneho ostrova: na prodej, k uklizeni, nebo hotove
	local neuklizeno, naProdej, uklizeno = false, false, false
	for i, t in tlacitkaZon do
		local zona = indexZony(i)
		local z = stavZony(zona)
		-- Stitek ma jen parcela na prodej. Na vlastni neuklizene by prekryval stitky staveb, prekazky jsou videt samy.
		-- Pri pokladani stavby stitky parcel mizi: lezely by pod prstem, ktery stavbu tahne
		t.Visible = not zamceno and z == -1 and not u and shora()
		if zamceno then continue end
		if z == 0 then
			uklizeno = true
		elseif z == -1 then
			naProdej = true
			local c = Zony.cena(zona) or 0
			local lze = Zony.lzeKoupit(s.zony, zona)
			t.Text = if lze then Texty.koupitZonu(c, mam) else Texty.ZONA_NEJDRIV
			t.Active = lze and mam >= c
			t.BackgroundColor3 = if t.Active then list else ink
			t.BackgroundTransparency = 0.12
		else
			neuklizeno = true
			uklizeno = true -- zona je hrace, stavet se da mezi neporadkem
			t.Text = Texty.uklidZonu(Zony.zbyva(z))
			t.Active = false
			t.BackgroundColor3 = ink
			t.BackgroundTransparency = 0.7
		end
	end

	-- Tlacitka nad stavbami vybraneho ostrova
	local potreba: { { typ: string, id: number, x: number, z: number, strana: number } } = {}
	if not zamceno then
		for _, h in s.habitaty do
			if h.o == vybrany then table.insert(potreba, { typ = "habitat", id = h.id, x = h.x, z = h.z, strana = Stavby.stranaHabitatu(h) }) end
		end
		for i, m in s.zahony do
			if m.o == vybrany then table.insert(potreba, { typ = "zahon", id = i, x = m.x, z = m.z, strana = Stavby.ZAHON }) end
		end
		local a = s.arena
		if a and a.o == vybrany then table.insert(potreba, { typ = "arena", id = 1, x = a.x, z = a.z, strana = Stavby.ARENA }) end
		local ch = s.chovna
		if ch and ch.o == vybrany then table.insert(potreba, { typ = "chovna", id = 1, x = ch.x, z = ch.z, strana = Stavby.CHOVNA }) end
		local dojo = Stavby.dojo(s)
		if dojo and dojo.o == vybrany then table.insert(potreba, { typ = "dojo", id = 1, x = dojo.x, z = dojo.z, strana = Stavby.DOJO }) end
	end
	for i = #tlStavby + 1, #potreba do
		local zaznam = { t = novaStavbaTlacitko(), typ = "", id = 0, x = 0, z = 0, strana = Stavby.ZAHON }
		tlStavby[i] = zaznam
		zaznam.t.Activated:Connect(function()
			Stavba.klikStavba(zaznam.typ, zaznam.id)
		end)
	end
	local volnyCil = false
	for i, zaznam in tlStavby do
		local p = potreba[i]
		local t = zaznam.t
		if not p or u or not shora() then
			t.Visible = false -- pri umistovani musi klepnuti projit az na ostrov
			continue
		end
		zaznam.typ, zaznam.id, zaznam.x, zaznam.z, zaznam.strana = p.typ, p.id, p.x, p.z, p.strana
		local h = if p.typ == "habitat" then najitHabitat(s, p.id) else nil
		local jeOznacena = oznacena ~= nil and oznacena.typ == p.typ and oznacena.id == p.id
		if vybira then
			local cil = h ~= nil and druh ~= nil and vejdeSe(s, h, druh)
			volnyCil = volnyCil or cil
			t.Visible = cil
			t.Text = Texty.ZDE
			t.BackgroundColor3 = modra
			t.BackgroundTransparency = 0.12
			t.TextColor3 = bila
		else
			t.Visible = true
			t.Text = if jeOznacena then "✓"
				elseif h then Texty.habitat(Druhy.JMENA_ELEMENTU[h.element :: Druhy.Element] or h.element, obyvatel(s, h.id), Stavby.kapacita(h.uroven))
				elseif p.typ == "arena" then Texty.ARENA
				elseif p.typ == "chovna" then Texty.CHOVNA
				elseif p.typ == "dojo" then Texty.DOJO.jmeno
				else Texty.ZAHON
			t.BackgroundColor3 = if jeOznacena then zlata else ink
			t.BackgroundTransparency = if jeOznacena then 0.2 else 0.6
			t.TextColor3 = if jeOznacena then ink else bila
		end
	end

	-- Spodni radek: nabidka staveb, akce s oznacenou stavbou, nebo potvrzeni mista
	local oz = oznacena
	local ozHabitat = if oz and oz.typ == "habitat" then najitHabitat(s, oz.id) else nil
	local ozOzdoba = if oz and oz.typ == "ozdoba" then Stavby.ozdoby(s)[oz.id] else nil
	if oz and ((oz.typ == "habitat" and not ozHabitat) or (oz.typ == "zahon" and not s.zahony[oz.id]) or (oz.typ == "arena" and not s.arena) or (oz.typ == "chovna" and not s.chovna) or (oz.typ == "dojo" and not s.dojo) or (oz.typ == "ozdoba" and (not ozOzdoba or ozOzdoba.o == 0))) then
		oznacena = nil
		oz = nil
	end
	local nabidka = not zamceno and not u and not oz and not presazuji
	-- Rada karet ma dve podoby: hlavni (Habitat, dojo, farma, arena, chovna) a vyber zivlu habitatu.
	-- Pri lihnuti a stehovani jde jen o habitat, proto je vyber zivlu videt rovnou a bez sipky zpet.
	-- Na velke obrazovce karty zustavaji i pri pokladani nove stavby: vybrana sviti a jde rovnou prepnout na jinou.
	local novaStavba = u ~= nil and u.presun == nil and not rychle and not uzkaKarta and not zamceno
	lista.karty = nabidka or novaStavba
	local zivly = vyberZivlu or druh ~= nil
	local ozdobne = lista.ozdoby and not zivly
	tlZpetZivly.Visible = lista.karty and (zivly or ozdobne) and druh == nil
	for _, k in kartyStaveb do
		k.t.Visible = lista.karty and not zivly and not ozdobne
		if not k.t.Visible then continue end
		if k == lista.kartaOzdob then
			KartaStavby.nastav(k, { popis = `{#(s.ozdoby or {})}/{Dekorace.STROP}`, muze = uklizeno, duvod = Texty.STAVBA_KOUPIT })
			continue
		end
		if k == kartaHabitat then
			local c = Stavby.cenaHabitatu(#s.habitaty)
			local nektery = #s.tvorove > 0
			for _, element in Stavby.ELEMENTY do
				nektery = nektery or pasujeNaVejce(s, element)
			end
			KartaStavby.nastav(k, {
				cena = c, popis = Texty.BUILD_ZDARMA, malo = mam < c,
				muze = mam >= c and uklizeno and nektery,
				duvod = if not nektery then Texty.BUILD_BEZ_VEJCE elseif not uklizeno then Texty.STAVBA_KOUPIT else Texty.NEJDE_ZLATO,
			})
			continue
		end
		local c = cena(s, { typ = k.typ })
		-- Arena a chovna, ktere hrac jeste neobjevil: karta zustava na miste, ukazuje jen obrys stavby
		local neobjevena = c == nil and ((k.typ == "arena" and not s.arena) or (k.typ == "chovna" and not s.chovna))
		local jedina = k.typ ~= "zahon"
		KartaStavby.nastav(k, {
			cena = c,
			popis = if c then Texty.BUILD_ZDARMA elseif neobjevena then Texty.NEOBJEVENO elseif jedina then Texty.ARENA_STOJI else Texty.VYLEPSENI_MAX,
			znak = if c then nil elseif neobjevena then "Zamek" else "Fajfka",
			malo = c ~= nil and mam < c,
			skryta = neobjevena,
			vybrana = u ~= nil and u.typ == k.typ,
			muze = c ~= nil and mam >= c and uklizeno and not chybiNaVejce(s, c) and (k.typ ~= "dojo" or #s.tvorove > 0),
			duvod = if neobjevena then (if k.typ == "arena" then Texty.ARENA_RUINA_POPIS else Texty.CHOVNA_RUINA_POPIS)
				elseif not c then (if jedina then Texty.BUILD_UZ_STOJI else Texty.BUILD_FARMY_MAX)
				elseif k.typ == "dojo" and #s.tvorove == 0 then Texty.DOJO.zadny
				elseif not uklizeno then Texty.STAVBA_KOUPIT
				elseif mam < c then Texty.NEJDE_ZLATO
				else Texty.BUILD_ZLATO_NA_VEJCE,
		})
	end
	if lista.dalsi then
		lista.dalsi.Visible = lista.karty and ozdobne
	end
	for _, k in lista.kartyOzdob do
		k.t.Visible = lista.karty and ozdobne and table.find(lista.naStrance, k) ~= nil
		if not k.t.Visible then continue end
		local c, zaGemy = cena(s, { typ = "ozdoba", element = k.element })
		local kolik, vZasobe = Dekorace.kolik(s.ozdoby, k.element or "")
		if vZasobe then
			kolik = 0
			for _, m in s.ozdoby or {} do
				if m.id == k.element and m.o == 0 then kolik += 1 end
			end
		end
		local malo = c ~= nil and c > (if zaGemy then gemy() else mam)
		KartaStavby.nastav(k, {
			cena = c,
			popis = if vZasobe then Texty.OZDOBY.zasoba(kolik) else Texty.VYLEPSENI_MAX,
			znak = if not c then "Fajfka" elseif zaGemy then "Gemy" else nil,
			malo = malo,
			vybrana = u ~= nil and u.typ == "ozdoba" and u.element == k.element,
			muze = c ~= nil and not malo and uklizeno and (zaGemy == true or not chybiNaVejce(s, c)),
			duvod = if not c then (if #(s.ozdoby or {}) >= Dekorace.STROP then Texty.OZDOBY.plno else Texty.OZDOBY.druhPlny)
				elseif not uklizeno then Texty.STAVBA_KOUPIT
				elseif malo then (if zaGemy then Texty.OZDOBY.malo else Texty.NEJDE_ZLATO)
				else Texty.BUILD_ZLATO_NA_VEJCE,
		})
	end
	for _, k in kartyZivlu do
		k.t.Visible = lista.karty and zivly
		if not k.t.Visible then continue end
		local element = k.element or "Zeme"
		local c = Stavby.cenaHabitatu(#s.habitaty)
		-- Hrac bez mazlicka stavi jen habitat pro sve vejce: jiny zivel nesmi vypadat jako "Free" a mlcet
		local bezVejce = #s.tvorove == 0 and not pasujeNaVejce(s, element)
		KartaStavby.nastav(k, {
			cena = if bezVejce then nil else c,
			popis = if bezVejce then Texty.BUILD_NENI_VEJCE else Texty.BUILD_ZDARMA,
			malo = not bezVejce and mam < c,
			vybrana = u ~= nil and u.typ == "habitat" and u.element == element,
			doporucena = u == nil and druh ~= nil and Stavby.muzeBydlet(druh, element), -- zivel, ktery vejce potrebuje
			muze = mam >= c and uklizeno and not bezVejce,
			duvod = if bezVejce then (if zivelVejce(s) then Texty.stavbaZivelVejce(zivelVejce(s) :: string) else Texty.BUILD_BEZ_VEJCE)
				elseif not uklizeno then Texty.STAVBA_KOUPIT else Texty.NEJDE_ZLATO,
		})
	end
	local volba = oz ~= nil and not u and not presazuji
	for _, t in tlVolba do
		t.Visible = volba
	end
	for _, t in tlObyvatele do
		t.Visible = false
	end
	if volba and oz then
		local vylepsit = tlVolba[2]
		local ozFarma = if oz.typ == "zahon" then s.zahony[oz.id] else nil
		vylepsit.Visible = ozHabitat ~= nil or ozFarma ~= nil or ozOzdoba ~= nil
		if ozOzdoba then
			vylepsit.Text = Texty.OZDOBY.schovat
			zapnout(vylepsit, true, rgb(124, 92, 170))
		end
		-- Farma nema vedle sebe tlacitka mazlicku, proto je Upgrade sirsi a s vetsim pismem (citelne i na telefonu)
		vylepsit.Size = UDim2.new(0, if ozFarma then 300 else 190, 0, vylepsit.Size.Y.Offset)
		vylepsit.Position = UDim2.fromOffset(if ozFarma then 261 else 206, RADA_STAVEB + navicRadek / 2)
		vylepsit.TextSize = if ozFarma then 17 else 16 -- 16 bodu = 11 px i na nejmensim telefonu (meritko nabidky 0,69)
		if ozFarma then
			-- Farma: vylepseni odemkne dalsi plodinu, pudorys se nemeni. O cene rozhoduje server.
			local uroven = Plodiny.urovenFarmy(ozFarma)
			local c = Plodiny.cenaVylepseni(uroven)
			local dalsi = Plodiny.odemyka(uroven + 1)
			vylepsit.Text = if c and dalsi then Texty.vylepsitFarmu(c, dalsi.jmeno) else Texty.HABITAT_MAX
			zapnout(vylepsit, c ~= nil and mam >= c and not chybiNaVejce(s, c), list)
		end
		if ozHabitat then
			local c = Stavby.cenaVylepseni(ozHabitat.uroven)
			-- Vylepseny habitat je vetsi a musi se na svem miste vejit
			local vejde = c ~= nil and Stavby.lze(s :: any, "habitat", ozHabitat.o, ozHabitat.x, ozHabitat.z, "habitat", ozHabitat.id, ozHabitat.uroven + 1)
			vylepsit.Text = if not c then Texty.HABITAT_MAX elseif not vejde then Texty.NEJDE_RUST else Texty.vylepsitHabitat(c, Stavby.kapacita(ozHabitat.uroven + 1))
			zapnout(vylepsit, c ~= nil and vejde and mam >= c, list)
			local poradi = 0
			for _, tvor in s.tvorove do
				if tvor.domov == ozHabitat.id then
					poradi += 1
					local t = tlObyvatele[poradi]
					local d = Druhy.najit(tvor.druh)
					if t and d then
						t.Visible = true
						t.Text = Texty.stehovat(d.jmeno)
						t:SetAttribute("Tvor", tvor.id)
					end
				end
			end
		end
	end
	-- Karta oznacene stavby nad nabidkou
	karta.Visible = volba
	if volba and oz then
		local rozmer = kartaPruh.Size
		KartaStavby.ukaz(kartaNahled, oz.typ, if ozHabitat then ozHabitat.element elseif ozOzdoba then ozOzdoba.id else nil, if ozHabitat then ozHabitat.uroven elseif oz.typ == "zahon" then Plodiny.urovenFarmy(s.zahony[oz.id]) else 1, rozmer.X.Offset / math.max(rozmer.Y.Offset, 1))
		if ozHabitat then
			local zivel = ozHabitat.element :: Druhy.Element
			kartaPruh.BackgroundColor3 = Druhy.BARVY_ELEMENTU[zivel] or list
			kartaJmeno.Text = Texty.habitatZivlu(Druhy.JMENA_ELEMENTU[zivel] or ozHabitat.element)
			kartaHvezdy.Text = string.rep("★", ozHabitat.uroven) .. string.rep("☆", Stavby.NEJVIC_UROVEN - ozHabitat.uroven)
			kartaPopis.Text = Texty.kartaHabitatu(obyvatel(s, ozHabitat.id), Stavby.kapacita(ozHabitat.uroven), math.floor(ozHabitat.prijem * 60 + 0.5))
		elseif oz.typ == "arena" then
			kartaPruh.BackgroundColor3 = barvaAreny
			kartaJmeno.Text = Texty.ARENA
			kartaHvezdy.Text = ""
			kartaPopis.Text = Texty.KARTA_ARENY
		elseif oz.typ == "chovna" then
			kartaPruh.BackgroundColor3 = barvaChovny
			kartaJmeno.Text = Texty.CHOVNA
			kartaHvezdy.Text = ""
			kartaPopis.Text = Texty.KARTA_CHOVNY
		elseif oz.typ == "dojo" then
			kartaPruh.BackgroundColor3 = rgb(196, 66, 62)
			kartaJmeno.Text = Texty.DOJO.jmeno
			kartaHvezdy.Text = ""
			kartaPopis.Text = Texty.KARTA_DOJA
		elseif ozOzdoba then
			local d = Dekorace.najit(ozOzdoba.id)
			kartaPruh.BackgroundColor3 = if d then d.barva else list
			kartaJmeno.Text = if d then d.jmeno else ""
			kartaHvezdy.Text = ""
			kartaPopis.Text = if d then d.popis else ""
		else
			kartaPruh.BackgroundColor3 = list
			local uroven = Plodiny.urovenFarmy(s.zahony[oz.id])
			local dalsi = Plodiny.odemyka(uroven + 1)
			kartaJmeno.Text = Texty.ZAHON
			kartaHvezdy.Text = string.rep("★", uroven) .. string.rep("☆", Plodiny.NEJVIC_UROVEN - uroven)
			kartaPopis.Text = Texty.kartaFarmy(uroven, if dalsi then dalsi.jmeno else nil)
		end
		kartaPlneni.Parent.Visible = ozHabitat ~= nil
	end
	rozlozitKartu()
	tlZrusit.Visible = u == nil and presazuji ~= nil
	if u then
		-- Stitek u tlacitek: co se stavi a za kolik, nebo proc to tu nejde
		local lze, proc = lzeZde(s, u)
		local c, zaGemy = cena(s, u)
		local ozdoba = if u.typ == "ozdoba" then Dekorace.najit(u.element) else nil
		local jmeno = if ozdoba then ozdoba.jmeno elseif u.typ == "habitat" then Texty.habitatZivlu(Druhy.JMENA_ELEMENTU[(u.element or "Zeme") :: Druhy.Element] or "")
			elseif u.typ == "arena" then Texty.ARENA elseif u.typ == "chovna" then Texty.CHOVNA elseif u.typ == "dojo" then Texty.DOJO.jmeno else Texty.ZAHON
		stitekStavby.Text = if not u.x or not u.z then Texty.NEJDE_NIKDE
			elseif not lze then (proc or Texty.NEJDE_OBSAZENO)
			elseif u.presun then Texty.PRESUNOUT_SEM
			elseif zaGemy then Texty.OZDOBY.zaGemy(jmeno, c or 0)
			else Texty.stavbaZa(jmeno, c or 0)
		stitekStavby.TextColor3 = if lze then bila else rgb(255, 170, 160)
		zapnout(tlAno, lze, list)
		for _, znak in tlAno:GetChildren() do
			if znak:IsA("Frame") then
				znak.BackgroundTransparency = if lze then 0 else 0.6 -- zhasnuta fajfka: tady stavba stat nesmi
			end
		end
		ukazatDucha(s, u)
	else
		zrusitDucha()
	end
	ukazatVyber(s)

	-- Mazlicek bez domova (po prevodu stareho profilu se nemusel nikam vejit)
	local bezdomovec: number? = nil
	for _, tvor in s.tvorove do
		if tvor.domov == 0 then
			bezdomovec = tvor.id
			local d = Druhy.najit(tvor.druh)
			bezDomova.Text = Texty.domovPro(if d then d.jmeno else "?")
			break
		end
	end
	bezDomova.Visible = bezdomovec ~= nil and nabidka and not lihnuti and not zamceno
	bezDomova:SetAttribute("Tvor", bezdomovec)

	local zivel = if druh then Druhy.JMENA_ELEMENTU[druh.elementy[1]] else ""
	-- Krizenec smi do habitatu obou svych zivlu, text jmenuje oba
	local druhyZivel = if druh and druh.elementy[2] then Druhy.JMENA_ELEMENTU[druh.elementy[2]] else nil
	-- Prvni usek mostu jde postavit az s celym koupenym Farmlandem (server: Uklid.coBraniUseku)
	local zbyvaParcel = 0
	if zamceno and Mosty.uklizeno(s.mosty or {}, vybrany) == 0 then
		for zona = 1, Zony.NA_OSTROV do
			if not Zony.koupena(s.zony, zona) then
				zbyvaParcel += 1
			end
		end
	end
	rada.Text = if zamceno then (if zbyvaParcel > 0 then Texty.radaMostFarmland(Config.OSTROVY[vybrany].jmeno, zbyvaParcel) else Texty.radaMost(Config.OSTROVY[vybrany].jmeno))
		elseif u then (if u.x and u.z then Texty.STAVBA_MISTO else Texty.STAVBA_PLNO)
		elseif presazuji then (if volnyCil then Texty.PRESADIT else Texty.chybiHabitat(zivel, druhyZivel))
		elseif lihnuti then (if volnyCil then Texty.umistitDo(zivel, druhyZivel) else Texty.chybiHabitat(zivel, druhyZivel))
		elseif volba then (if oz and oz.typ == "arena" then Texty.STAVBA_ARENA elseif oz and oz.typ == "chovna" then Texty.STAVBA_CHOVNA elseif oz and oz.typ == "dojo" then Texty.STAVBA_DOJO elseif ozOzdoba then Texty.OZDOBY.stavba else Texty.STAVBA_KARTA)
		elseif nabidka and vyberZivlu then (if #s.tvorove == 0 and zivelVejce(s) then Texty.stavbaZivelVejce(zivelVejce(s) :: string) else Texty.STAVBA_ZIVEL)
		elseif nabidka and lista.ozdoby then Texty.OZDOBY.vyber
		elseif not uklizeno and naProdej then Texty.STAVBA_KOUPIT
		elseif neuklizeno then Texty.STAVBA_NEPORADEK
		else Texty.STAVBA_VYBER
	-- Hrac klepl na kartu, ktera ted nejde: misto rady je chvili videt proc
	local odmitnuto = lista.karty and os.clock() < lista.duvodDo
	if odmitnuto then
		rada.Text = lista.duvod
	end
	rada.TextColor3 = if odmitnuto then Styl.ZLATA else bila
	-- Nadpis listy visi vlevo nahore jen pri hre s kartami, rada mu uhne
	local sTitulem = lista.karty and not shora()
	if lista.titul then
		lista.titul.Visible = sTitulem
	end
	local zleva = if sTitulem then 152 else 8
	-- Dlouha rada (most k zamcenemu ostrovu) se na jeden radek do nabidky nevejde a pretekala pres jeji okraj.
	-- Zalomi se na dva radky mensim pismem: dva radky po 15 bodech se vejdou nad tlacitka a na telefonu
	-- (nabidka v meritku 0,75) je to porad 11 px.
	if TextService:GetTextSize(rada.Text, RADA_PISMO, Enum.Font.FredokaOne, Vector2.new(10000, 100)).X > SIRKA_MENU - zleva - 16 then
		rada.TextSize = RADA_PISMO - 1 -- 16 bodu: 11 px i na nejmensim telefonu (meritko nabidky 0,69); dva radky maji 32 bodu z 38
		rada.Size = UDim2.new(1, -8 - zleva, 0, 38)
		rada.Position = UDim2.fromOffset(zleva, 0)
	else
		rada.TextSize = RADA_PISMO
		rada.Size = UDim2.new(1, -8 - zleva, 0, 30)
		rada.Position = UDim2.fromOffset(zleva, 3)
	end
end

-- nechatSkryte = stavba se prave presunula: na starem miste se uz neukaze, nez prijde stav ze serveru
local function zavrit(nechatSkryte: boolean?)
	uklidit()
	zrusitDucha()
	if not nechatSkryte then
		odkrytStavbu()
	end
	if vyznaceni then
		vyznaceni:Destroy()
		vyznaceni = nil
	end
	tahnu = false
	tazeny = nil
	ukazatel = nil
	podrzeni = nil
	tuk = nil
	rychle = false
	umisteni = nil
	oznacena = nil
	presazuji = nil
	lihnuti = false
	vyberZivlu = false
	lista.ozdoby = false
	lista.duvodDo = 0
	gui.Enabled = false
	gui:SetAttribute("Placing", false)
	GuiService.TouchControlsEnabled = true
	-- Hlavni nabidka az za okamzik: Back lezi na stejnem miste jako Castle
	-- a stejne klepnuti by jinak hned otevrelo okno hradu.
	task.delay(0.15, function()
		if not gui.Enabled then
			hud.Enabled = true
		end
	end)
	ContextActionService:UnbindAction("IslandBuild")
end

-- Klepnuti na tlacitko nad stavbou
function Stavba.klikStavba(typ: string, id: number)
	local s = stav
	if not s then return end
	local druh = hledanyDruh(s)
	if druh then
		local h = if typ == "habitat" then najitHabitat(s, id) else nil
		if h and vejdeSe(s, h, druh) then
			if presazuji then
				Sit.zprava("Presadit"):FireServer(presazuji, h.id)
				presazuji = nil
			else
				Sit.zprava("Vylihnout"):FireServer(h.id, lihen)
			end
		end
	elseif oznacena and oznacena.typ == typ and oznacena.id == id then
		oznacena = nil
	else
		oznacena = { typ = typ, id = id }
	end
	obnovit()
end

-- Zacne umistovat: nahled se objevi na prvnim volnem miste (nebo tam, kde stavba stoji)
local function zacitUmisteni(u: Umisteni)
	local s = stav
	if not s then return end
	vyberZivlu = u.typ == "habitat" and u.element ~= nil -- pri pokladani habitatu zustava videt vyber zivlu, potom zase hlavni rada
	lista.ozdoby = lista.ozdoby and u.typ == "ozdoba" -- rada ozdob zustava otevrena i po postaveni: hrac jich stavi vic za sebou
	odkrytStavbu()
	u.r = 0
	if u.presun then
		-- Presun zacina tam, kde stavba stoji, a s jejim otocenim
		if u.typ == "habitat" then
			local h = najitHabitat(s, u.presun)
			if h then u.x, u.z, u.r = h.x, h.z, Stavby.otoceni(h.r) end
		else
			local stoji: Stavby.Misto? = if u.typ == "arena" then s.arena elseif u.typ == "chovna" then s.chovna elseif u.typ == "dojo" then s.dojo else s.zahony[u.presun]
			if u.typ == "ozdoba" then
				local m = Stavby.ozdoby(s)[u.presun]
				if m then
					u.element = m.id
					stoji = m
				end
			end
			if stoji then u.x, u.z, u.r = stoji.x, stoji.z, Stavby.otoceni(stoji.r) end
		end
		skrytStavbu(u.typ, u.presun)
	else
		u.x, u.z = najitMisto(s, u)
	end
	tahnu = false
	tazeny = nil
	ukazatel = nil
	umisteni = u
	oznacena = nil
	obnovit()
end

-- Konec pokladani bez stavby (krizek, jiny ostrov)
local function zrusitUmisteni()
	umisteni = nil
	vyberZivlu = false
	tahnu = false
	ukazatel = nil
	odkrytStavbu()
	if rychle then
		zavrit()
	else
		obnovit()
	end
end

-- Klepnuti na kartu stavby: zacne pokladat, u vybrane karty pokladani zrusi, jinak rekne, proc to ted nejde
local function klikKarty(k: KartaStavby.Karta)
	local u = umisteni
	if u and k.vybrana then
		zrusitUmisteni()
	elseif not k.muze then
		KartaStavby.odmitnout(k)
		zvuk(0.6)
		lista.duvod, lista.duvodDo = k.duvod or "", os.clock() + 3
		obnovit()
		task.delay(3.05, obnovit)
	elseif k == kartaHabitat then
		if u then
			zrusitUmisteni()
		end
		vyberZivlu = true
		lista.duvodDo = 0
		obnovit()
	elseif k == lista.kartaOzdob then
		if u then
			zrusitUmisteni()
		end
		lista.ozdoby = true
		lista.duvodDo = 0
		obnovit()
	else
		lista.duvodDo = 0
		zacitUmisteni({ typ = k.typ, element = k.element })
	end
end

-- Otoci pokladanou stavbu o ctvrt kruhu
local function otocit()
	local u = umisteni
	if not u then
		return
	end
	u.r = (Stavby.otoceni(u.r) + 1) % 4
	zvuk(1.7)
	obnovit()
end

-- Potvrdi misto: server stavbu postavi nebo presune, pokud to podle svych pravidel jde
local function potvrdit()
	local u = umisteni
	local s = stav
	if not u or not s or not lzeZde(s, u) then
		return
	end
	if u.presun then
		Sit.zprava("Presunout"):FireServer(u.typ, u.presun, vybrany, u.x, u.z, Stavby.otoceni(u.r))
		-- Stara podoba zustane schovana, dokud neprijde novy stav (jinak by na okamzik problikla na starem miste)
		skrytoDo = os.clock() + 1.5
	else
		Sit.zprava("Postavit"):FireServer(u.typ, u.element, vybrany, u.x, u.z, Stavby.otoceni(u.r))
	end
	umisteni = nil
	vyberZivlu = false
	tahnu = false
	ukazatel = nil
	zvuk(0.85)
	if rychle then
		zavrit(u.presun ~= nil)
	else
		obnovit()
	end
end

-- Bod ostrova (mistni x, z), na ktery ukazuje mys nebo prst
local function bodNaZemi(pozice: Vector3): Vector3?
	local zaklad = domov()
	local cam = workspace.CurrentCamera
	if not zaklad or not cam then return nil end
	local paprsek = cam:ScreenPointToRay(pozice.X, pozice.Y)
	local stred = Pozemky.stred(zaklad, vybrany)
	if math.abs(paprsek.Direction.Y) < 1e-4 then return nil end
	-- Farmland ma terasy (Obrys.vyska): paprsek se zkusi s rovinou kazde terasy od nejvyssi a plati prvni,
	-- kde zem v miste pruseciku opravdu tak vysoko lezi. Nahled pak lezi na zemi, na kterou hrac ukazuje.
	local mistni: Vector3? = nil
	for _, vyska in Obrys.urovne(vybrany) do
		local t = (stred.Position.Y + vyska - paprsek.Origin.Y) / paprsek.Direction.Y
		if t > 0 then
			local bod = stred:PointToObjectSpace(paprsek.Origin + paprsek.Direction * t)
			if vyska == 0 or Obrys.vyska(vybrany, math.round(bod.X), math.round(bod.Z)) >= vyska then
				mistni = bod
				break
			end
		end
	end
	return mistni
end

-- Mys nebo prst nad ostrovem (klepnuti i tazeni): nahled se presune na to misto mrizky
local function ukazatNa(pozice: Vector3)
	local u = umisteni
	local mistni = bodNaZemi(pozice)
	if not u or not mistni then return end
	-- Dal nez na kraj ostrova nahled nejede: v mori by ho hrac pri posunu kamery ztratil z oci
	local x = math.clamp(math.round(mistni.X + posunUchopu.X), -Obrys.NEJVETSI, Obrys.NEJVETSI)
	local z = math.clamp(math.round(mistni.Z + posunUchopu.Y), -Obrys.NEJVETSI, Obrys.NEJVETSI)
	if x ~= u.x or z ~= u.z then
		u.x, u.z = x, z
		obnovit()
	end
end

-- Napoveda nad nejblizsi vlastni stavbou, dokud hrac zadnou nepodrzel: ze jde presunout, by jinak nepoznal
local function napovedaPresunu()
	local bod = Instance.new("Attachment")
	bod.Name = "HoldHint"
	bod.Parent = workspace.Terrain
	local bublina = Instance.new("BillboardGui")
	bublina.Name = "HoldHint"
	bublina.Size = UDim2.fromOffset(150, 32)
	bublina.AlwaysOnTop = true
	bublina.LightInfluence = 0
	bublina.Enabled = false
	bublina.ResetOnSpawn = false
	bublina.Adornee = bod
	local napis = Instance.new("TextLabel")
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundColor3 = ink
	napis.BackgroundTransparency = 0.05
	napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	napis.TextSize = 17
	napis.TextColor3 = zlata
	napis.Text = Texty.PODRZ_STAVBU
	napis.Parent = bublina
	Instance.new("UICorner", napis).CornerRadius = UDim.new(0, 10)
	bublina.Parent = hrac:WaitForChild("PlayerGui")
	-- Vyzva s klavesou ma prednost: dva stitky pres sebe u jedne stavby se nedaji precist
	local vyzev = 0
	local sluzba = game:GetService("ProximityPromptService")
	local ukazana = sluzba.PromptShown:Connect(function()
		vyzev += 1
	end)
	local schovana = sluzba.PromptHidden:Connect(function()
		vyzev = math.max(0, vyzev - 1)
	end)
	while not uzPresouval do
		task.wait(0.4)
		local s, zaklad, postava = stav, domov(), hrac.Character
		local nej = 16
		local kde: Vector3? = nil
		if s and zaklad and postava and hud.Enabled and not gui.Enabled then
			local ja = postava:GetPivot().Position
			local function zkusit(typ: string, m: any, strana: number)
				local misto = Stavby.svet(zaklad, m.o, m.x, m.z, m.r).Position
				local d = (misto - ja).Magnitude - strana / 2
				if d < nej then
					nej, kde = d, misto + Vector3.new(0, VYSKY[typ] + 1.5, 0)
				end
			end
			for _, h in s.habitaty do zkusit("habitat", h, Stavby.stranaHabitatu(h)) end
			for _, m in s.zahony do zkusit("zahon", m, Stavby.ZAHON) end
		end
		bublina.Enabled = kde ~= nil and vyzev == 0
		if kde then
			bod.WorldPosition = kde
		end
	end
	ukazana:Disconnect()
	schovana:Disconnect()
	bublina:Destroy()
	bod:Destroy()
end

-- Vzdalenost, ve ktere paprsek vstoupi do kvadru nad pudorysem stavby (nil = mine ho)
local function zasahKvadru(paprsek: Ray, misto: CFrame, pul: number, vyska: number): number?
	local o = misto:PointToObjectSpace(paprsek.Origin)
	local d = misto:VectorToObjectSpace(paprsek.Direction.Unit)
	local od, po = 0, math.huge
	for _, osa in { { o.X, d.X, -pul, pul }, { o.Y, d.Y, -0.5, vyska }, { o.Z, d.Z, -pul, pul } } do
		if math.abs(osa[2]) < 1e-6 then
			if osa[1] < osa[3] or osa[1] > osa[4] then return nil end
		else
			local a, b = (osa[3] - osa[1]) / osa[2], (osa[4] - osa[1]) / osa[2]
			od = math.max(od, math.min(a, b))
			po = math.min(po, math.max(a, b))
		end
	end
	return if od <= po then od else nil
end

-- Vlastni stavba pod mysi nebo prstem: typ, cislo a ostrov
local function stavbaPod(pozice: Vector3): (string?, number, number)
	local s, zaklad, cam = stav, domov(), workspace.CurrentCamera
	if not s or not zaklad or not cam then return nil, 0, 0 end
	local paprsek = cam:ScreenPointToRay(pozice.X, pozice.Y)
	local nejbliz = DOSAH_UCHOPU
	local typ: string? = nil
	local id, ostrov = 0, 0
	local function zkusit(jaky: string, cislo: number, m: any, strana: number)
		local d = zasahKvadru(paprsek, Stavby.svet(zaklad, m.o, m.x, m.z, m.r), strana / 2, vyskaStavby(jaky, m.id))
		if d and d < nejbliz then
			nejbliz, typ, id, ostrov = d, jaky, cislo, m.o
		end
	end
	for _, h in s.habitaty do zkusit("habitat", h.id, h, Stavby.stranaHabitatu(h)) end
	for i, m in s.zahony do zkusit("zahon", i, m, Stavby.ZAHON) end
	if s.arena then zkusit("arena", 1, s.arena, Stavby.ARENA) end
	if s.chovna then zkusit("chovna", 1, s.chovna, Stavby.CHOVNA) end
	if Stavby.dojo(s) then zkusit("dojo", 1, s.dojo, Stavby.DOJO) end
	for i, m in Stavby.ozdoby(s) do
		if m.o > 0 then zkusit("ozdoba", i, m, Stavby.strana("ozdoba", Dekorace.index(m.id))) end
	end
	if typ then
		-- Neco pevneho stoji pred stavbou (vez, skala): hrac ukazuje na to
		local vynechat = RaycastParams.new()
		vynechat.FilterDescendantsInstances = if hrac.Character then { hrac.Character } else {}
		local clona = workspace:Raycast(paprsek.Origin, paprsek.Direction.Unit * math.max(0.1, nejbliz - 3), vynechat)
		if clona then return nil, 0, 0 end
	end
	return typ, id, ostrov
end

-- Zacne tahnout pokladanou stavbu za bod, na ktery hrac prave ukazuje
local function zacitTah(pozice: Vector3, dotyk: InputObject?)
	local u = umisteni
	local bod = bodNaZemi(pozice)
	if not u or not u.x or not u.z or not bod then return end
	posunUchopu = Vector2.new(u.x - bod.X, u.z - bod.Z)
	tahnu = true
	tahPohnut = false
	tazeny = dotyk
	ukazatel = pozice
	zvuk(1.25)
end

-- Hrac stavbu podrzel: zvedne se a jde s ni hybat, i kdyz Build neni otevreny
local function uchopit(p: Podrzeni, pozice: Vector3)
	podrzeni = nil
	uzPresouval = true
	if not gui.Enabled then
		Stavba.otevrit(false)
		if not gui.Enabled then return end
		rychle = true
	end
	vybrany = p.o
	zacitUmisteni({ typ = p.typ, presun = p.id })
	zacitTah(pozice, p.dotyk)
end

function Stavba.otevrit(vejce: boolean, ktera: number?)
	local stred = domov()
	local s = stav
	if not stred or not s then return end
	lihnuti = vejce
	lihen = ktera or 1
	vyberZivlu = false
	lista.ozdoby = false
	rychle = false
	umisteni = nil
	oznacena = nil
	presazuji = nil
	vybrany = 1
	local druh = hledanyDruh(s)
	local cil: number? = nil
	if druh then
		for _, h in s.habitaty do
			if vejdeSe(s, h, druh) then
				cil = h.o
				break
			end
		end
	end
	if cil then
		vybrany = cil
	elseif hrac.Character then
		local misto = hrac.Character:GetPivot().Position
		local nejbliz = math.huge
		for i = 1, #Config.OSTROVY do
			local vzdalenost = (Pozemky.stred(stred, i).Position - misto).Magnitude
			if Stavby.ma(s.zony, i) and vzdalenost < nejbliz then
				vybrany = i
				nejbliz = vzdalenost
			end
		end
	end
	hud.Enabled = false
	gui.Enabled = true
	ContextActionService:BindActionAtPriority("IslandBuild", function(_, stavVstupu, vstup)
		if stavVstupu == Enum.UserInputState.Begin and (vstup.KeyCode == Enum.KeyCode.Q or vstup.KeyCode == Enum.KeyCode.ButtonB) then
			zavrit()
		elseif stavVstupu == Enum.UserInputState.Begin and (vstup.KeyCode == Enum.KeyCode.R or vstup.KeyCode == Enum.KeyCode.ButtonX) then
			otocit() -- pokladana stavba se otoci i klavesou
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Q, Enum.KeyCode.ButtonB, Enum.KeyCode.R, Enum.KeyCode.ButtonX)
	obnovit()
end

-- Otevre Build rovnou s umistovanim nove stavby (okno Battle bez areny: typ "arena",
-- okno Breed bez chovny: typ "chovna").
-- Kdyz stavbu postavit nejde (uz stoji), zustane otevrena jen nabidka.
function Stavba.otevritStavbu(typ: string)
	Stavba.otevrit(false)
	local s = stav
	if gui.Enabled and s and cena(s, { typ = typ }) ~= nil then
		zacitUmisteni({ typ = typ })
	end
end

-- Poklada hrac prave stavbu (novou nebo presouvanou)? Kliknuti do sveta pak patri tazeni stavby.
-- Totez rika atribut Placing na PlayerGui.IslandBuilder (true jen behem pokladani).
function Stavba.poklada(): boolean
	return gui ~= nil and gui.Enabled and umisteni ~= nil
end

-- Novy stav ze serveru (posila ho Hud)
function Stavba.stav(novy: Stav)
	novy.ozdoby = lista.seznamOzdob -- server je posila zvlast; ve stavu je potrebuji pravidla mista i napoveda v Hud
	stav = novy
	stavPrijat = os.clock()
	if not umisteni then
		odkrytStavbu() -- presun je hotovy (nebo ho server odmitl): stavba je zase videt
	end
	if gui.Enabled and lihnuti and vHnizde(novy, lihen) == nil then
		zavrit() -- vejce se vylihlo
	else
		obnovit()
	end
end

-- Hraju prave spolecnou melodii na mole? (stav kola je v atributech modelu Harbor)
local function hrajuPisen(): boolean
	local pristav = workspace:FindFirstChild("Harbor")
	if not pristav or pristav:GetAttribute("Faze") == "" then
		return false
	end
	return pristav:GetAttribute("Vedouci") == hrac.UserId or pristav:GetAttribute("Druhy") == hrac.UserId
end

-- Kde na obrazovce konci plocha pro tazeni: kdyz mys nebo prst dojede ke kraji, kamera se tim smerem posouva.
-- Vraci posun po obrazovce (-1 az 1 vodorovne a svisle, 0 = uprostred).
-- Kraj se meri od bezpecne plochy: pod vyrez telefonu prst nedosahne (na simulovanem iPhonu 16 se kamera
-- s krajem cele obrazovky neposouvala vubec).
local function tlakNaKraj(p: Vector3): (number, number)
	local roh, velikost = bezpecna.AbsolutePosition, bezpecna.AbsoluteSize
	local kraj = math.clamp(math.min(velikost.X, velikost.Y) * 0.16, 36, 110)
	local x, y = p.X - roh.X, p.Y - roh.Y
	local dx = if x < kraj then (x - kraj) / kraj elseif x > velikost.X - kraj then (x - (velikost.X - kraj)) / kraj else 0
	local dy = if y < kraj then (y - kraj) / kraj elseif y > velikost.Y - kraj then (y - (velikost.Y - kraj)) / kraj else 0
	return math.clamp(dx, -1, 1), math.clamp(dy, -1, 1)
end

-- Tri kulata tlacitka a stitek primo u pokladane stavby: pod jejim pudorysem, vzdy cela na obrazovce,
-- nad radkem s radou a mimo vyrez telefonu.
-- Dokud hrac stavbu tahne, zustava videt jen otoceni (druhym prstem) a stitek.
local function rozmistitOvladani(cam: Camera, zaklad: CFrame)
	local u, s = umisteni, stav
	local videt = u ~= nil and s ~= nil
	local maMisto = videt and u ~= nil and u.x ~= nil and u.z ~= nil
	tlNe.Visible = videt and not tahnu
	stitekStavby.Visible = videt
	tlAno.Visible = maMisto and not tahnu
	tlOtocit.Visible = maMisto
	if not u or not s then
		return
	end
	local roh = bezpecna.AbsolutePosition - gui.AbsolutePosition
	local velikost = bezpecna.AbsoluteSize
	local prumer = math.clamp(math.min(velikost.X, velikost.Y) * 0.11, 48, 62)
	local mezera = prumer * 0.32
	local sirka = 3 * prumer + 2 * mezera
	local vyskaStitku = 28
	local x = roh.X + velikost.X / 2
	local y = roh.Y + velikost.Y * 0.62
	if u.x and u.z then
		local misto = Stavby.svet(zaklad, vybrany, u.x, u.z)
		local pul = Stavby.strana(u.typ, urovenUmisteni(s, u)) / 2
		local dole = -math.huge
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				dole = math.max(dole, bodGui(cam, (misto * CFrame.new(sx * pul, 0, sz * pul)).Position).Y)
			end
		end
		local stredGui = bodGui(cam, misto.Position)
		if stredGui.Z > 0 then -- hrac se smi otocit zady: tlacitka pak zustanou dole uprostred
			x = stredGui.X
			y = dole + 10 + vyskaStitku + 6 + prumer / 2
		end
	end
	local nejvys = roh.Y + 8 + vyskaStitku + 6 + prumer / 2
	local nejniz = math.min(menu.AbsolutePosition.Y - gui.AbsolutePosition.Y, roh.Y + velikost.Y) - 8 - prumer / 2
	x = math.clamp(x, roh.X + 8 + sirka / 2, math.max(roh.X + 8 + sirka / 2, roh.X + velikost.X - 8 - sirka / 2))
	y = math.clamp(y, nejvys, math.max(nejvys, nejniz))
	local krok = prumer + mezera
	for i, t in { tlNe, tlOtocit, tlAno } do
		t.Size = UDim2.fromOffset(prumer, prumer)
		t.Position = UDim2.fromOffset(x + (i - 2) * krok, y)
		t.TextSize = prumer * 0.56
	end
	stitekStavby.Size = UDim2.fromOffset(math.max(sirka, stitekStavby.TextBounds.X + 26), vyskaStitku)
	stitekStavby.Position = UDim2.fromOffset(x, y - prumer / 2 - 6 - vyskaStitku / 2)
end

-- Prehled Farmlandu (T47, nalez 8): ostrov ma kopec s terasami a vrchol s rozcestnikem, pevna vyska kamery
-- ho nahore orizla. Kamera drzi sklon (diva se dolu, 0,2 vysky zpet) a zorny uhel 54 stupnu; tady se
-- spocita, jak vysoko a kam ma mirit, aby nejvyssi bod (rozcestnik na vrcholu) lezel tesne pod hornim okrajem
-- obrazovky a predni okraj travy tesne nad nabidkou. Plaz u clunu smi pod nabidku, nestavi se na ni.
-- Na vysku (uzky telefon) rozhoduje sirka ostrova: kamera pak couvne po smeru pohledu.
-- pomer = sirka / vyska obrazovky, dole = jak vysoko nad dolnim okrajem obrazovky nabidka konci (podil vysky).
-- Vraci vysku kamery nad travou a mistni z bodu na trave, na ktery miri.
local ZABER_NAHORE = 0.95 -- 1 = horni okraj obrazovky
local ZABER_SIRKA = 0.96 -- 1 = bocni okraj obrazovky
local NAD_VRCHOLEM = 9 -- o tolik precniva rozcestnik nad plosinu vrcholu
local zaberKlic = ""
local zaberVyska, zaberZ = 0, 0
local function zaberFarmlandu(pomer: number, dole: number): (number, number)
	local klic = string.format("%.3f %.3f", pomer, dole)
	if klic == zaberKlic then
		return zaberVyska, zaberZ
	end
	local t = math.tan(math.rad(27)) -- pulka zorneho uhlu kamery v Build
	local dopredu = Vector3.new(0, -1, 0.2).Unit
	local nahoru = Vector3.new(0, 0.2, 1).Unit
	local horni = nahoru - dopredu * (ZABER_NAHORE * t)
	local dolni = nahoru - dopredu * ((2 * dole - 1) * t)
	local nejHorni, nejDolni, nejBocni = -math.huge, math.huge, math.huge
	local function bod(p: Vector3)
		nejHorni = math.max(nejHorni, p:Dot(horni))
		nejDolni = math.min(nejDolni, p:Dot(dolni))
		nejBocni = math.min(nejBocni, p:Dot(dopredu) - math.abs(p.X) / (ZABER_SIRKA * t * pomer))
	end
	for k = 0, 47 do
		local uhel = k / 48 * 2 * math.pi
		local sx, sz = math.sin(uhel), math.cos(uhel)
		local r = Obrys.polomer(1, sx, sz)
		bod(Vector3.new(sx * r, 0, sz * r))
		local terasa = 0
		for _, popis in Obrys.TERASY do
			if sz * r >= popis.z then
				terasa = popis.vyska
			end
		end
		if terasa > 0 then
			bod(Vector3.new(sx * r, terasa, sz * r))
		end
	end
	local vr = Obrys.VRCHOL
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			bod(Vector3.new(sx * vr.polomer, vr.vyska + NAD_VRCHOLEM, vr.z + sz * vr.polomer))
		end
	end
	-- Kamera (0, y, z): nejvyssi bod na horni mezi a nejnizsi na dolni jsou dve rovnice o dvou neznamych
	local det = horni.Y * dolni.Z - horni.Z * dolni.Y
	local misto = Vector3.new(0, (nejHorni * dolni.Z - horni.Z * nejDolni) / det, (horni.Y * nejDolni - nejHorni * dolni.Y) / det)
	local couvnout = misto:Dot(dopredu) - nejBocni
	if couvnout > 0 then
		misto -= dopredu * couvnout
	end
	zaberKlic, zaberVyska, zaberZ = klic, misto.Y, misto.Z + 0.2 * misto.Y
	return zaberVyska, zaberZ
end

local function kamera(dt: number?)
	local cam = workspace.CurrentCamera
	local zaklad = domov()
	if not cam or not zaklad then return end
	local okno = cam.ViewportSize
	local pomer = math.max(0.1, okno.X / math.max(okno.Y, 1))
	local cil: Vector3
	local odkud: Vector3
	if next(skryte) ~= nil and skrytoDo > 0 and os.clock() > skrytoDo then
		odkrytStavbu() -- server presun nepotvrdil vcas: stavba je zase videt tam, kde stoji
	end
	-- Drzeni stavby: krouzek u ukazatele se stahuje a po PODRZET sekundach se stavba zvedne
	local drzim = podrzeni
	if drzim then
		local cast = math.clamp((os.clock() - drzim.od - 0.08) / (PODRZET - 0.08), 0, 1)
		local kraj = (prstenec.Parent :: ScreenGui).AbsolutePosition
		prstenec.Visible = cast > 0
		prstenec.Position = UDim2.fromOffset(drzim.pozice.X - kraj.X, drzim.pozice.Y - kraj.Y)
		prstenec.Size = UDim2.fromOffset(92 - 44 * cast, 92 - 44 * cast)
		if cast >= 1 then
			uchopit(drzim, drzim.pozice)
		end
	elseif prstenec.Visible then
		prstenec.Visible = false
	end
	local pohledShora = gui.Enabled and shora()
	if plocha.Visible ~= pohledShora then
		plocha.Visible = pohledShora
		-- Pri pohledu shora se postava nevodi a joystick by lezel pres nabidku
		GuiService.TouchControlsEnabled = not pohledShora
		if gui.Enabled then
			obnovit()
		end
	end
	if pohledShora then
		hrac:Move(Vector3.zero, false)
		local krok = dt or 0.016
		local stred = Pozemky.stred(zaklad, vybrany)
		-- Ostrov je videt cely nad spodni nabidkou: kamera je vys a miri kus pred hrad
		-- (Cisla jsou pro ostrov ze sveta 1, s vetsim ostrovem kamera stoupa stejnym meritkem.)
		local vyskaCelku = math.max(158, 124 / pomer) * Obrys.MERITKO
		local zCelku = -24 * Obrys.MERITKO
		if vybrany == 1 then
			-- Farmland s kopcem: zaber podle skutecneho tvaru ostrova a vysky nabidky s rady ostrovu
			local nabidka = 12 + (156 + 2 * navicRadek) * meritkoMenu.Scale + 6
			vyskaCelku, zCelku = zaberFarmlandu(pomer, math.clamp(nabidka / math.max(okno.Y, 1), 0, 0.6))
		end
		local chciVysku = vyskaCelku
		local chciCil = (stred * CFrame.new(0, 0, zCelku)).Position
		-- Vybrana stavba pod kartou: kamera se posune po ostrove k ni (na obrazovce stavba vyjede nahoru)
		-- Smery se berou z vybraneho ostrova: dalsi ostrovy jsou natocene k rozcesti (Pozemky.stred)
		chciCil += stred:VectorToWorldSpace(Vector3.new(0, 0, -posunKamery))
		-- Mezi celkem a detailem kamera plynule prejede; pri otevreni Build skoci rovnou
		local minuly = kameraCil
		if minuly and not volnaKamera then
			local a = 1 - math.exp(-krok * 9)
			cil = minuly:Lerp(chciCil, a)
			kameraVyska += (chciVysku - kameraVyska) * a
		else
			cil = chciCil
			kameraVyska = chciVysku
		end
		kameraCil = cil
		odkud = cil + stred:VectorToWorldSpace(Vector3.new(0, kameraVyska, -0.20 * kameraVyska))
	elseif hrac:GetAttribute("VPristavu") == true and hrajuPisen() then
		-- Pri spolecne melodii kamera drzi vsechny desky i spoluhrace
		kameraCil = nil
		cil = Molo.STRED:PointToWorldSpace(Molo.STRED_DESEK + Vector3.new(0, 0, 9))
		odkud = cil + Vector3.new(0, 54, -37)
	else
		-- Prani autora (19. 12.): pri chuzi je kamera volna. Otaceni a priblizeni ridi hrac
		-- vychozim ovladanim Robloxu (mys, dotyk, ovladac). Pevny pohled zustava jen pri stavbe a melodii.
		kameraCil = nil
		local postava = hrac.Character
		if not volnaKamera then
			volnaKamera = true
			local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
			-- Navrat ze stavby: kamera by jinak zustala vysoko a divala se kolmo dolu.
			-- Vratime pohled, ktery mel hrac predtim.
			local zpet = smerVolne
			local telo = postava and postava:FindFirstChild("HumanoidRootPart")
			if zpet and telo and telo:IsA("BasePart") then
				cam.CFrame = CFrame.lookAt(telo.Position - zpet * 24, telo.Position)
			end
			smerVolne = nil
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = 70
			if clovek then
				cam.CameraSubject = clovek
			end
		end
		local koren = postava and postava:FindFirstChild("HumanoidRootPart")
		if not prvniPohled and koren and koren:IsA("BasePart") then
			-- Jednou na zacatku se podivame od brehu na vlastni ostrov a oddalime, at je videt.
			-- Pak si smer i priblizeni urcuje hrac sam.
			prvniPohled = true
			local dovnitr = zaklad:VectorToWorldSpace(Vector3.new(0, 0, 1))
			cam.CFrame = CFrame.lookAt(koren.Position - dovnitr * (PRVNI_ODDALENI - 2) + Vector3.new(0, 11, 0), koren.Position)
			hrac.CameraMinZoomDistance = PRVNI_ODDALENI
			task.delay(0.3, function()
				hrac.CameraMinZoomDistance = 0.5
			end)
		end
		-- Tazeni stavby: kamera stoji, u kraje obrazovky se za stavbou posouva. Po pusteni se vrati k hraci.
		local tady = ukazatel
		if tahnu and tady and gui.Enabled then
			local stoji = kameraTazeni or cam.CFrame
			if tahPohnut and koren and koren:IsA("BasePart") then
				local dx, dy = tlakNaKraj(tady)
				local vodorovne = Vector3.new(1, 0, 1)
				local vpred = stoji.LookVector * vodorovne
				if vpred.Magnitude > 0.05 then
					local dal = stoji + (stoji.RightVector * vodorovne * dx - vpred.Unit * dy) * 46 * (dt or 0.016)
					if (dal.Position - koren.Position).Magnitude < NEJVETSI_ODDALENI + 20 then
						stoji = dal
					end
				end
			end
			kameraTazeni = stoji
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = stoji
			cam.Focus = stoji * CFrame.new(0, 0, -20)
		elseif kameraTazeni then
			kameraTazeni = nil
			cam.CameraType = Enum.CameraType.Custom
		end
		if not gui.Enabled then
			return
		end
		-- Hrac presel na jiny svuj ostrov: stavi se tam, kde stoji
		local s = stav
		if s and not umisteni and postava then
			local tam, daleko = vybrany, math.huge
			for i = 1, #Config.OSTROVY do
				local d = (Pozemky.stred(zaklad, i).Position - postava:GetPivot().Position).Magnitude
				if Stavby.ma(s.zony, i) and d < daleko then
					tam, daleko = i, d
				end
			end
			if tam ~= vybrany then
				vybrany = tam
				oznacena = nil
				obnovit()
			end
		end
	end
	if pohledShora then
		if volnaKamera then
			smerVolne = cam.CFrame.LookVector
		end
		volnaKamera = false
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 54
		cam.CFrame = CFrame.lookAt(odkud, cil)
		cam.Focus = CFrame.new(cil)
	end
	if not gui.Enabled then return end
	-- Kamera se pod tazenou stavbou pohnula: stavba zustava pod mysi nebo prstem
	local tady = ukazatel
	if tahnu and tady and umisteni then
		ukazatNa(tady)
	end
	-- Nahled stavby plynule dojizdi na sve misto na mrizce (posun i otoceni)
	local model, je, chci = nahledStavby, nahledJe, nahledCil
	local chciZdvih = if tahnu then 1.7 else 0
	if model and je and chci and (je ~= chci or math.abs(chciZdvih - zdvih) > 0.01) then
		local novy = je:Lerp(chci, 1 - math.exp(-(dt or 0.016) * 22))
		if (novy.Position - chci.Position).Magnitude < 0.03 and novy.LookVector:Dot(chci.LookVector) > 0.9995 then
			novy = chci
		end
		zdvih += (chciZdvih - zdvih) * (1 - math.exp(-(dt or 0.016) * 16))
		if math.abs(chciZdvih - zdvih) <= 0.01 then
			zdvih = chciZdvih
		end
		-- Zvednuta stavba se pri jizde lehce nakloni po smeru pohybu
		local ujede = je:VectorToObjectSpace(chci.Position - je.Position)
		local naklon = if tahnu then CFrame.Angles(math.clamp(ujede.Z * 0.05, -0.16, 0.16), 0, math.clamp(-ujede.X * 0.05, -0.16, 0.16)) else CFrame.identity
		model:PivotTo(novy * CFrame.new(0, zdvih, 0) * naklon)
		nahledJe = novy
	end
	rozmistitOvladani(cam, zaklad)
	meritkoMenu.Scale = math.clamp(math.min((okno.X - 20) / SIRKA_MENU, okno.Y / 520), 0.1, 1)
	-- Na zmensene nabidce jsou tlacitka vyssi, at maji na obrazovce aspon 40 px
	local zmenseno = meritkoMenu.Scale < 0.999
	if zmenseno ~= uzkaKarta then
		uzkaKarta = zmenseno
		obnovit() -- jina rozmisteni karty i listy (na telefonu lista pri pokladani mizi)
	end
	-- Zive karty: na velke obrazovce se kyvou vsechny, na telefonu jedna po druhe
	lista.krok += dt or 0.016
	if lista.krok > 1 / 31 then
		local krok = lista.krok
		lista.krok = 0
		if lista.karty then
			local videt = if kartaHabitat.t.Visible then kartyStaveb elseif lista.ozdoby and not vyberZivlu then lista.naStrance else kartyZivlu
			local naRade = math.floor(os.clock() / 2.4) % #videt + 1
			local postaveno = false -- nejvys jeden novy model za krok
			for i, k in videt do
				if KartaStavby.hybat(k, krok, not zmenseno or i == naRade, not postaveno) then
					postaveno = true
				end
			end
		end
		if karta.Visible then
			KartaStavby.hybatNahled(kartaNahled, os.clock(), 1)
		end
	end
	-- Stitek vybrane stavby ma zustat cely nad kartou. Kdyz by lezel pod ni, kamera k nemu plynule dojede.
	local chciPosun = 0
	local vybrana = oznacena
	if vybrana and karta.Visible and pohledShora then
		for _, zaznam in tlStavby do
			if zaznam.typ == vybrana.typ and zaznam.id == vybrana.id then
				local misto = Stavby.svet(zaklad, vybrany, zaznam.x, zaznam.z)
				local bod = bodGui(cam, misto.Position)
				local nize = bodGui(cam, (misto * CFrame.new(0, 0, -10)).Position)
				local naStud = math.abs(nize.Y - bod.Y) / 10
				local strop = karta.AbsolutePosition.Y - gui.AbsolutePosition.Y - 30 -- pul stitku a mezera
				if naStud > 0.01 then
					-- bod.Y uz pocita s dnesnim posunem, proto ho pricitame zpet
					chciPosun = math.max(0, (bod.Y + posunKamery * naStud - strop) / naStud)
				end
				break
			end
		end
	end
	posunKamery += (chciPosun - posunKamery) * math.min(1, (dt or 0.016) * 10)
	if math.abs(posunKamery) < 0.01 then
		posunKamery = 0
	end
	local nejmene = if zmenseno then math.min(NEJVYSSI_RADEK, math.ceil(PRST / meritkoMenu.Scale)) else 0
	if nejmene ~= vyskaPrst then
		vyskaPrst = nejmene
		navicRadek = math.max(0, nejmene - RADEK_BEZ_POSUNU)
		for _, zaznam in tlMenu do
			zaznam.t.Size = UDim2.new(zaznam.t.Size.X, UDim.new(0, math.max(zaznam.vyska, nejmene)))
			if zaznam.y == RADA_STAVEB then
				zaznam.t.Position = UDim2.new(zaznam.t.Position.X, UDim.new(0, RADA_STAVEB + navicRadek / 2))
			end
		end
		rozlozitKartu() -- vyska nabidky a rada ostrovu podle navicRadek
	end
	for i, t in tlacitkaZon do
		if not t.Visible then continue end
		local misto = Zony.stred(zaklad, indexZony(i))
		local _, _, sirkaZony, hloubkaZony = Zony.stredMista(indexZony(i))
		local bod = bodGui(cam, misto.Position)
		local okraj = bodGui(cam, (misto * CFrame.new(sirkaZony * 0.42, 0, 0)).Position)
		local dolu = bodGui(cam, (misto * CFrame.new(0, 0, math.min(5.5, hloubkaZony * 0.25))).Position)
		local znaku = math.max(1, utf8.len(t.Text) or 8)
		-- Nejmensi sirka: text se musi vejit i nejmensim pismem (na telefonu je parcela na obrazovce uzka)
		local sirka = math.max(math.abs(okraj.X - bod.X) * 2, znaku * 0.5 * NEJMENSI_PISMO + 8)
		local vyska = math.max(26, math.abs(dolu.Y - bod.Y) * 2)
		t.Position = UDim2.fromOffset(bod.X, bod.Y)
		t.Size = UDim2.fromOffset(sirka, vyska)
		t.TextSize = math.clamp(math.min(vyska * 0.42, sirka / (znaku * 0.5)), NEJMENSI_PISMO, 24)
	end
	-- Pokladna oznaceneho habitatu se plni prubezne
	local oz, s = oznacena, stav
	if karta.Visible and oz and s and oz.typ == "habitat" then
		local h = najitHabitat(s, oz.id)
		if h then
			local ceka = math.max(h.zlato, math.min(h.strop, h.zlato + (os.clock() - stavPrijat) * h.prijem))
			kartaPlneni.Size = UDim2.fromScale(if h.strop > 0 then math.clamp(ceka / h.strop, 0, 1) else 0, 1)
			kartaZlato.Text = Texty.pokladna(math.floor(ceka), math.floor(h.strop))
		end
	end
	local videt = 0
	for _, zaznam in tlStavby do
		local t = zaznam.t
		if not t.Visible then continue end
		local misto = Stavby.svet(zaklad, vybrany, zaznam.x, zaznam.z)
		local pul = zaznam.strana / 2 - 0.4
		local bod = bodGui(cam, misto.Position)
		local okraj = bodGui(cam, (misto * CFrame.new(pul, 0, 0)).Position)
		local sirka = math.abs(okraj.X - bod.X) * 2
		t.Position = UDim2.fromOffset(bod.X, bod.Y)
		t.TextSize = math.clamp(sirka * 0.2, NEJMENSI_PISMO, 20)
		videt += 1
		videtTl[videt] = t
		videtX[videt], videtY[videt], videtSirka[videt] = bod.X, bod.Y, sirka
	end
	for i = 1, videt do
		local sirka = videtSirka[i]
		-- Na telefonu vychazi stavba na obrazovce mala, tlacitko nad ni ma aspon plochu pro prst.
		-- Plati i pro zahony (na iPhonu 16 mely 16 x 13 px): sousedici zahony se o misto podeli podle
		-- pravidla nize, osamely zahon dostane plnych 40 px.
		local prst = 0
		if zmenseno and sirka * 0.83 < PRST then
			prst = PRST
			-- Pri velkem oddaleni jsou stavby na obrazovce bliz nez 40 px: plocha pro prst konci
			-- v pulce cesty k sousednimu tlacitku (nebo u jeho okraje), at klepnuti nevybere souseda.
			for j = 1, videt do
				if j ~= i then
					local d = math.max(math.abs(videtX[j] - videtX[i]), math.abs(videtY[j] - videtY[i]))
					prst = math.min(prst, 2 * d - math.max(d, videtSirka[j]))
				end
			end
		end
		videtTl[i].Size = UDim2.fromOffset(math.max(sirka, prst), math.max(sirka * 0.83, prst))
	end
end

function Stavba.start(hlavni: ScreenGui)
	hud = hlavni
	gui = Instance.new("ScreenGui")
	gui.Name = "IslandBuilder"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Enabled = false
	gui.Parent = hrac:WaitForChild("PlayerGui")

	-- Neviditelna plocha pres celou obrazovku: klepnuti a pohyb mysi nad ostrovem
	plocha = Instance.new("TextButton")
	plocha.Name = "Ground"
	plocha.Size = UDim2.fromScale(1, 1)
	plocha.BackgroundTransparency = 1
	plocha.Text = ""
	plocha.AutoButtonColor = false
	plocha.ZIndex = 0
	plocha.Parent = gui
	plocha.Visible = false -- jen pri pohledu shora (kamera)
	-- Stisk ve svete. Poloha vstupu i AbsolutePosition jsou ve stejnych souradnicich (od okraje pod horni listou).
	-- Vstup, ktery zachytilo tlacitko, okno nebo joystick, sem prijde jako zpracovany.
	UserInputService.InputBegan:Connect(function(vstup: InputObject, zpracovano: boolean)
		local dotyk = vstup.UserInputType == Enum.UserInputType.Touch
		if not dotyk and vstup.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		if zpracovano or tahnu or not stav then
			podrzeni = nil -- druhy prst: hrac otaci nebo priblizuje kameru
			return
		end
		local prst = if dotyk then vstup else nil
		local u = umisteni
		if u and gui.Enabled then
			local zaklad, cam, s = domov(), workspace.CurrentCamera, stav
			if zaklad and cam and s and u.x and u.z then
				local paprsek = cam:ScreenPointToRay(vstup.Position.X, vstup.Position.Y)
				local pul = Stavby.strana(u.typ, urovenUmisteni(s, u)) / 2 + 1.5
				if zasahKvadru(paprsek, Stavby.svet(zaklad, vybrany, u.x, u.z, u.r), pul, vyskaStavby(u.typ, u.element)) then
					zacitTah(vstup.Position, prst)
					return
				end
			end
			tuk = { od = os.clock(), pozice = vstup.Position, dotyk = prst }
			return
		end
		if gui.Enabled and shora() or not gui.Enabled and not hud.Enabled then
			return
		end
		if podrzeni then
			podrzeni = nil
			return
		end
		local typ, id, ostrov = stavbaPod(vstup.Position)
		if typ then
			podrzeni = { typ = typ, id = id, o = ostrov, od = os.clock(), pozice = vstup.Position, dotyk = prst }
		end
	end)
	UserInputService.InputChanged:Connect(function(vstup: InputObject)
		local mys = vstup.UserInputType == Enum.UserInputType.MouseMovement
		if vstup.UserInputType == Enum.UserInputType.MouseWheel then
			if tahnu and not tazeny then
				otocit() -- kamera pri tazeni stoji, kolecko proto otaci stavbu
			end
			return
		elseif not mys and vstup.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		local p = podrzeni
		if p and (if mys then p.dotyk == nil else p.dotyk == vstup) then
			if (vstup.Position - p.pozice).Magnitude > POHYB_STISKU then
				if mys and os.clock() - p.od > 0.06 then
					uchopit(p, p.pozice) -- mysi jde stavbu rovnou odtahnout, leve tlacitko nic jineho nedela
				else
					podrzeni = nil -- prst otaci kameru
				end
			end
		end
		if tahnu and (if mys then tazeny == nil else tazeny == vstup) then
			local tady = ukazatel
			if tady and (vstup.Position - tady).Magnitude > 2 then
				tahPohnut = true
			end
			ukazatel = vstup.Position
			ukazatNa(vstup.Position)
		end
	end)
	UserInputService.InputEnded:Connect(function(vstup: InputObject)
		local dotyk = vstup.UserInputType == Enum.UserInputType.Touch
		if not dotyk and vstup.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		local prst = if dotyk then vstup else nil
		if tahnu and tazeny == prst then
			tahnu = false
			tazeny = nil
			ukazatel = nil
			zvuk(1)
		end
		local p = podrzeni
		if p and p.dotyk == prst then
			podrzeni = nil
			if gui.Enabled then
				Stavba.klikStavba(p.typ, p.id) -- kratky klik v Build: karta stavby (ve hre ho resi panely staveb)
			end
		end
		local t = tuk
		if t and t.dotyk == prst then
			tuk = nil
			if umisteni and os.clock() - t.od < 0.3 and (vstup.Position - t.pozice).Magnitude < POHYB_STISKU then
				posunUchopu = Vector2.zero
				ukazatNa(vstup.Position)
			end
		end
	end)

	task.spawn(napovedaPresunu)

	-- Ovladani u pokladane stavby: krizek, otoceni a fajfka. Polohu a velikost urcuje kamera() kazdy snimek.
	local okraje = Instance.new("ScreenGui")
	okraje.Name = "IslandBuilderSafe"
	okraje.ResetOnSpawn = false
	okraje.Parent = hrac:WaitForChild("PlayerGui")
	bezpecna = Instance.new("Frame")
	bezpecna.Name = "Area"
	bezpecna.Size = UDim2.fromScale(1, 1)
	bezpecna.BackgroundTransparency = 1
	bezpecna.Parent = okraje
	prstenec = Instance.new("Frame")
	prstenec.Name = "HoldRing"
	prstenec.AnchorPoint = Vector2.new(0.5, 0.5)
	prstenec.BackgroundColor3 = zlata
	prstenec.BackgroundTransparency = 0.8
	prstenec.Visible = false
	prstenec.Parent = okraje
	Instance.new("UICorner", prstenec).CornerRadius = UDim.new(1, 0)
	local obrucDrzeni = Instance.new("UIStroke", prstenec)
	obrucDrzeni.Color = zlata
	obrucDrzeni.Thickness = 5
	local function kulate(jmeno: string, barva: Color3): TextButton
		local t = tlacitko(gui, "", barva)
		t.Name = jmeno
		t.ZIndex = 6
		t.Visible = false
		t.Size = UDim2.fromOffset(56, 56)
		local roh = t:FindFirstChildOfClass("UICorner")
		if roh then
			roh.CornerRadius = UDim.new(1, 0)
		end
		return t
	end
	-- Znaky jsou slozene z bilych car: krizek a sipka dokola v pismu hry chybi (v Play se nevykreslily).
	-- Poloha a delka jsou v podilu strany tlacitka, takze se znak zvetsuje s nim.
	local function cara(t: TextButton, x: number, y: number, delka: number, uhel: number): Frame
		local f = Instance.new("Frame")
		f.Name = "Stroke"
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.fromScale(delka, 0.12)
		f.Rotation = uhel
		f.BackgroundColor3 = bila
		f.BorderSizePixel = 0
		f.ZIndex = 8
		f.Parent = t
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		return f
	end
	tlNe = kulate("Cancel", cervena)
	cara(tlNe, 0.5, 0.5, 0.52, 45)
	cara(tlNe, 0.5, 0.5, 0.52, -45)
	tlOtocit = kulate("Rotate", modra)
	tlOtocit.AutoButtonColor = false -- vyrez v krouzku ma barvu tlacitka, ta se proto pri najeti nemeni
	local krouzek = Instance.new("Frame")
	krouzek.Name = "Ring"
	krouzek.AnchorPoint = Vector2.new(0.5, 0.5)
	krouzek.Position = UDim2.fromScale(0.5, 0.52)
	krouzek.Size = UDim2.fromScale(0.44, 0.44)
	krouzek.BackgroundTransparency = 1
	krouzek.ZIndex = 7
	krouzek.Parent = tlOtocit
	Instance.new("UICorner", krouzek).CornerRadius = UDim.new(1, 0)
	local obruc = Instance.new("UIStroke", krouzek)
	obruc.Color = bila
	obruc.Thickness = 5
	local vyrez = Instance.new("Frame") -- zakryje pravou horni ctvrtinu krouzku
	vyrez.Name = "Gap"
	vyrez.Position = UDim2.fromScale(0.52, 0.14)
	vyrez.Size = UDim2.fromScale(0.36, 0.38)
	vyrez.BackgroundColor3 = modra
	vyrez.BorderSizePixel = 0
	vyrez.ZIndex = 7
	vyrez.Parent = tlOtocit
	cara(tlOtocit, 0.57, 0.25, 0.22, 29) -- hrot sipky na hornim konci oblouku miri po smeru hodin
	cara(tlOtocit, 0.57, 0.35, 0.22, -29)
	tlAno = kulate("Place", list)
	cara(tlAno, 0.36, 0.59, 0.24, 45)
	cara(tlAno, 0.58, 0.5, 0.44, -48)
	tlNe.Activated:Connect(zrusitUmisteni)
	tlOtocit.Activated:Connect(otocit)
	tlAno.Activated:Connect(function()
		if tlAno.Active then
			potvrdit()
		end
	end)
	stitekStavby = Instance.new("TextLabel")
	stitekStavby.Name = "PlaceInfo"
	stitekStavby.AnchorPoint = Vector2.new(0.5, 0.5)
	stitekStavby.BackgroundColor3 = ink
	stitekStavby.BackgroundTransparency = 0.1
	stitekStavby.BorderSizePixel = 0
	stitekStavby.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	stitekStavby.TextSize = 16
	stitekStavby.TextColor3 = bila
	stitekStavby.Text = ""
	stitekStavby.Visible = false
	stitekStavby.ZIndex = 6
	stitekStavby.Parent = gui
	Instance.new("UICorner", stitekStavby).CornerRadius = UDim.new(1, 0)

	for i = 1, Zony.NA_OSTROV do
		local t = tlacitko(gui, "", list)
		t.Name = "Zone_" .. i
		t.AutoButtonColor = false
		t.Activated:Connect(function()
			if t.Active and stavZony(indexZony(i)) == -1 then
				Sit.zprava("Zona"):FireServer(indexZony(i))
			end
		end)
		tlacitkaZon[i] = t
	end
	hrac.CameraMaxZoomDistance = NEJVETSI_ODDALENI

	menu = Instance.new("Frame")
	menu.Name = "Menu"
	menu.Size = UDim2.fromOffset(SIRKA_MENU, 156)
	menu.AnchorPoint = Vector2.new(0.5, 1)
	menu.Position = UDim2.new(0.5, 0, 1, -12)
	menu.BackgroundColor3 = Styl.PANEL
	menu.ZIndex = 3
	menu.Active = true -- klepnuti do nabidky mimo tlacitka (nebo na zhasnute) nema propadnout na ostrov pod ni
	menu.Parent = gui
	meritkoMenu = Instance.new("UIScale", menu)
	Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 18)
	local okrajMenu = Instance.new("UIStroke", menu)
	okrajMenu.Thickness = 2
	okrajMenu.Color = ink
	Styl.okraj(menu, 146, 5)
	Styl.titul(menu, "Build", Texty.STAVET, 132, true)
	local titul = menu:FindFirstChild("TitleTile")
	if titul and titul:IsA("GuiObject") then
		titul.ZIndex = 6
		titul.Visible = false
		lista.titul = titul
	end
	rada = Instance.new("TextLabel")
	rada.Name = "Hint"
	rada.Size = UDim2.new(1, -16, 0, 30)
	rada.Position = UDim2.fromOffset(8, 3)
	rada.BackgroundTransparency = 1
	rada.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	rada.TextSize = RADA_PISMO
	rada.TextWrapped = true
	rada.TextColor3 = bila
	rada.ZIndex = 4
	rada.Parent = menu

	local function vMenu(jmeno: string, napis: string, barva: Color3, x: number, y: number, sirka: number, vyska: number): TextButton
		local t = tlacitko(menu, napis, barva)
		t.Name = jmeno
		t.Size = UDim2.fromOffset(sirka, vyska)
		t.Position = UDim2.fromOffset(x, y)
		t.TextSize = 17 -- 11 px i pri meritku nabidky 0,65 (telefon vysoky 338 px)
		t.ZIndex = 4
		popisek(t, vyska)
		table.insert(tlMenu, { t = t, vyska = vyska, y = y })
		return t
	end

	-- Karta oznacene stavby: jmeno, uroven, obyvatele, vydelek a pokladna
	karta = Instance.new("Frame")
	karta.Name = "Card"
	karta.AnchorPoint = Vector2.new(0.5, 1)
	karta.Position = UDim2.new(0.5, 0, 0, -8)
	karta.Size = UDim2.fromOffset(510, 88)
	karta.BackgroundColor3 = Styl.PANEL
	karta.Visible = false
	karta.ZIndex = 3
	karta.Parent = menu
	Instance.new("UICorner", karta).CornerRadius = UDim.new(0, 14)
	local okrajKarty = Instance.new("UIStroke", karta)
	okrajKarty.Color = zlata
	okrajKarty.Thickness = 3
	kartaPruh = Instance.new("Frame")
	kartaPruh.Name = "Element"
	kartaPruh.Position = UDim2.fromOffset(8, 8)
	kartaPruh.Size = UDim2.fromOffset(94, 70)
	kartaPruh.BorderSizePixel = 0
	kartaPruh.ZIndex = 4
	kartaPruh.Parent = karta
	Instance.new("UICorner", kartaPruh).CornerRadius = UDim.new(0, 10)
	kartaNahled = KartaStavby.nahled(kartaPruh)
	local function textKarty(jmeno: string, x: number, y: number, sirka: number, velikost: number, zarovnani: Enum.TextXAlignment): TextLabel
		local t = Instance.new("TextLabel")
		t.Name = jmeno
		t.Position = UDim2.fromOffset(x, y)
		t.Size = UDim2.fromOffset(sirka, 24)
		t.BackgroundTransparency = 1
		t.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		t.TextSize = velikost
		t.TextColor3 = bila
		t.TextXAlignment = zarovnani
		t.ZIndex = 5
		t.Parent = karta
		return t
	end
	kartaJmeno = textKarty("Title", 30, 6, 250, 21, Enum.TextXAlignment.Left)
	kartaHvezdy = textKarty("Stars", 300, 6, 118, 21, Enum.TextXAlignment.Right)
	kartaHvezdy.TextColor3 = zlata
	kartaPopis = textKarty("Info", 30, 29, 388, 15, Enum.TextXAlignment.Left)
	kartaPopis.TextTransparency = 0.15
	Obrazky.limit(kartaPopis, 15) -- delsi popis se zmensi, misto aby pretekl (jednoradkova karta na telefonu)
	local pokladna = Instance.new("Frame")
	pokladna.Name = "Storage"
	pokladna.Position = UDim2.fromOffset(30, 54)
	pokladna.Size = UDim2.fromOffset(388, 20)
	pokladna.BackgroundColor3 = rgb(18, 27, 40)
	pokladna.BorderSizePixel = 0
	pokladna.ZIndex = 4
	pokladna.Parent = karta
	Instance.new("UICorner", pokladna).CornerRadius = UDim.new(0, 8)
	kartaPlneni = Instance.new("Frame")
	kartaPlneni.Name = "Fill"
	kartaPlneni.Size = UDim2.fromScale(0, 1)
	kartaPlneni.BackgroundColor3 = zlata
	kartaPlneni.BorderSizePixel = 0
	kartaPlneni.ZIndex = 5
	kartaPlneni.Parent = pokladna
	Instance.new("UICorner", kartaPlneni).CornerRadius = UDim.new(0, 8)
	kartaZlato = Instance.new("TextLabel")
	kartaZlato.Name = "Gold"
	kartaZlato.Size = UDim2.fromScale(1, 1)
	kartaZlato.BackgroundTransparency = 1
	kartaZlato.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	kartaZlato.TextSize = 16
	kartaZlato.TextColor3 = bila
	kartaZlato.ZIndex = 6
	kartaZlato.Parent = pokladna
	local obrysZlata = Instance.new("UIStroke", kartaZlato)
	obrysZlata.Color = ink
	obrysZlata.Thickness = 1.5

	-- Karty staveb (client/KartaStavby). Hlavni rada ma pet karet, Habitat rozbali druhou podobu teze rady:
	-- sipku zpet a ctyri zivly. O tom, co je videt, rozhoduje obnovit(), o rozmerech rozlozitKarty().
	local function novaKarta(seznam: { KartaStavby.Karta }, jmeno: string, typ: string, element: string?, nazev: string, barva: Color3): KartaStavby.Karta
		local k = KartaStavby.nova(menu, "Build_" .. jmeno, typ, element, nazev, barva)
		k.t.Activated:Connect(function()
			klikKarty(k)
		end)
		table.insert(seznam, k)
		return k
	end
	kartaHabitat = novaKarta(kartyStaveb, "Habitat", "habitat", nil, Texty.HABITAT, barvaHabitatu)
	kartaHabitat.element = "Ohen" -- jen ukazka ve scence, zivel si hrac vybere az v dalsi rade
	if Config.PROTOTYP.UTOKY then
		novaKarta(kartyStaveb, "Dojo", "dojo", nil, Texty.DOJO.kratce, rgb(196, 66, 62))
	end
	novaKarta(kartyStaveb, "Farm", "zahon", nil, Texty.ZAHON, list)
	novaKarta(kartyStaveb, "Arena", "arena", nil, Texty.ARENA, barvaAreny)
	novaKarta(kartyStaveb, "Den", "chovna", nil, Texty.CHOVNA, barvaChovny)
	for _, element in Stavby.ELEMENTY do
		local zivel = element :: Druhy.Element
		novaKarta(kartyZivlu, element, "habitat", element, Druhy.JMENA_ELEMENTU[zivel], Druhy.BARVY_ELEMENTU[zivel])
	end
	tlZpetZivly = vMenu("Build_Elements_Back", Texty.ZPET_NA_STAVBY, Styl.KARTA, 6 + SIPKA_ZPET / 2, 64, SIPKA_ZPET - 8, 52)
	tlZpetZivly.TextSize = 26
	tlZpetZivly.Activated:Connect(function()
		if umisteni then
			zrusitUmisteni()
		end
		vyberZivlu = false
		lista.ozdoby = false
		obnovit()
	end)
	if Config.PROTOTYP.OZDOBY then
		local k = novaKarta(kartyStaveb, "Decor", "ozdoba", "strom", Texty.OZDOBY.karta, rgb(126, 92, 190))
		lista.kartaOzdob = k
		for _, d in Dekorace.SEZNAM do
			novaKarta(lista.kartyOzdob, "Decor_" .. d.id, "ozdoba", d.id, d.jmeno, d.barva)
		end
		local stranek = math.ceil(#lista.kartyOzdob / lista.kusu)
		local dalsi = vMenu("Decor_Next", "", Styl.KARTA, SIRKA_MENU - 6 - SIPKA_ZPET / 2, 64, SIPKA_ZPET - 8, 52)
		dalsi.TextSize = 20
		dalsi.Visible = false
		lista.dalsi = dalsi
		local function otocitStranku(cislo: number)
			lista.stranka = cislo
			lista.naStrance = table.move(lista.kartyOzdob, (cislo - 1) * lista.kusu + 1, math.min(cislo * lista.kusu, #lista.kartyOzdob), 1, {})
			dalsi.Text = `{cislo}/{stranek}\n>`
		end
		otocitStranku(1)
		dalsi.Activated:Connect(function()
			if umisteni then
				zrusitUmisteni()
			end
			otocitStranku(lista.stranka % stranek + 1)
			obnovit()
		end)
		Sit.zprava("Ozdoba").OnClientEvent:Connect(function(seznam: { Dekorace.Ozdoba })
			lista.seznamOzdob = seznam
			if stav then
				stav.ozdoby = seznam -- cely stav prijde hned po teto zprave a lista se prekresli s nim
			end
		end)
		hrac:GetAttributeChangedSignal("Gemy"):Connect(obnovit)
	end

	-- Akce s oznacenou stavbou
	local presunout = vMenu("Move", Texty.PRESUNOUT, modra, 56, 64, 96, 52)
	presunout.Activated:Connect(function()
		local oz = oznacena
		if oz then
			zacitUmisteni({ typ = oz.typ, presun = oz.id })
		end
	end)
	local vylepsit = vMenu("Upgrade", "", list, 206, 64, 190, 52)
	vylepsit.TextWrapped = true
	vylepsit.TextSize = 16
	vylepsit.Activated:Connect(function()
		local oz = oznacena
		if vylepsit.Active and oz and oz.typ == "habitat" then
			Sit.zprava("Habitat"):FireServer(oz.id)
		elseif vylepsit.Active and oz and oz.typ == "zahon" then
			Sit.zprava("Farma"):FireServer(oz.id)
		elseif vylepsit.Active and oz and oz.typ == "ozdoba" then
			Sit.zprava("Ozdoba"):FireServer("schovat", oz.id)
			zvuk(0.7)
		end
	end)
	local hotovo = vMenu("Done", Texty.HOTOVO, Styl.KARTA, SIRKA_MENU - 46, 64, 80, 52)
	hotovo.Activated:Connect(function()
		oznacena = nil
		obnovit()
	end)
	tlVolba = { presunout, vylepsit, hotovo }
	for i = 1, 4 do
		local t = vMenu("Pet_" .. i, "", rgb(124, 92, 170), 343 + (i - 1) * 78, 64, 72, 52)
		t.TextSize = 16 -- nejdelsi jmeno druhu (Mossback) ma v tomto pismu 66 bodu, tlacitko 72
		t.TextWrapped = true
		t.Activated:Connect(function()
			local id = t:GetAttribute("Tvor")
			if typeof(id) == "number" then
				presazuji = id
				oznacena = nil
				obnovit()
			end
		end)
		tlObyvatele[i] = t
	end

	-- Zruseni vyberu noveho domova pro mazlicka (misto stavby se potvrzuje a rusi kulatymi tlacitky u ni)
	tlZrusit = vMenu("CancelMove", Texty.ZRUSIT, cervena, SIRKA_MENU / 2, 64, 160, 52)
	tlZrusit.Activated:Connect(function()
		presazuji = nil
		obnovit()
	end)

	-- Ostrovy a navrat
	for i, info in Config.OSTROVY do
		local sirka = (SIRKA_MENU - 130) / #Config.OSTROVY
		local t = vMenu("Island_" .. i, info.jmeno, list, 6 + sirka * (i - 0.5), RADA_OSTROVU, sirka - 12, 50)
		t.Activated:Connect(function()
			uklidit()
			vybrany = i
			umisteni = nil
			odkrytStavbu()
			oznacena = nil
			obnovit()
		end)
		karty[i] = t
	end
	local konec = vMenu("Back", Texty.ZPET, modra, SIRKA_MENU - 62, RADA_OSTROVU, 106, 50)
	konec.TextSize = 18
	konec.Activated:Connect(function()
		zavrit()
	end)
	konecStavby = konec
	nakup = vMenu("Unlock", "", ink, SIRKA_MENU / 2, -40, 330, 48)
	bezDomova = vMenu("Homeless", "", rgb(124, 92, 170), SIRKA_MENU / 2, -40, 330, 48)
	bezDomova.Visible = false
	bezDomova.Activated:Connect(function()
		local id = bezDomova:GetAttribute("Tvor")
		if typeof(id) == "number" then
			presazuji = id
			obnovit()
		end
	end)

	hrac:GetAttributeChangedSignal("Zlato"):Connect(obnovit)
	hrac.CharacterRemoving:Connect(function()
		if gui.Enabled then zavrit() end
	end)
	RunService.PreRender:Connect(pohnoutZvyraznenim)
	RunService:BindToRenderStep("IslandCamera", Enum.RenderPriority.Camera.Value + 1, kamera)
end

return Stavba
