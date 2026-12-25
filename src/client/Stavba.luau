--!strict
-- Stavi se primo ve hre (zadani autora 24. 12.: "ten mod te nikam neprehodi"). Hrac chodi a kamera zustava jeho.
-- Podrzi mys nebo prst na stavbe, ta se zvedne a jede po mrizce za ukazatelem; po pusteni ma u sebe maly panel
-- (client/OvladaniStavby): potvrdit, zrusit a otocit o ctvrt kruhu. Build jen prida dole listu novych staveb.
-- Domov pro vejce nebo mazlicka se vybira zblizka (client/VyberDomova). Shora na cely ostrov se kamera diva,
-- jen kdyz si hrac v Build otevre mapu: koupe tam parcely a prohlizi ostrovy.
-- Stavba trva (Shared.Stavenist): dokud ma zaznam `stavi`, nejde presouvat ani vylepsovat a karta ukazuje postup.
-- Klient odesila jen typ, cislo ostrova, souradnice a otoceni; o vsem rozhoduje server (Shared.Stavby).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Gemy = require(script.Parent.Gemy)
local KartaStavby = require(script.Parent.KartaStavby)
local Obrazky = require(script.Parent.Obrazky)
local OvladaniStavby = require(script.Parent.OvladaniStavby)
local Styl = require(script.Parent.Styl)
local VyberDomova = require(script.Parent.VyberDomova)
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
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Staveniste = require(ReplicatedStorage.Shared.Staveniste)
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
local zlata = Styl.ZLATA
local bila = Styl.BILA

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
local plocha: TextButton -- pres celou obrazovku, jen na mape a pri vyberu domova
local meritkoMenu: UIScale
-- Lista Build dole (body navrhu, vysku urcuje rozlozit). Hlavicka: zpet nebo ikona, nadpis, rada, zlato, Map nebo
-- strana ozdob a krizek. Pod ni karty staveb, na mape ostrovy. Vybrana stavba ma misto toho svou kartu.
type Casti = {
	hlava: Frame,
	zpet: Styl.Tlacitko,
	znak: Frame,
	titul: TextLabel,
	penize: Frame,
	zlato: TextLabel,
	gemy: TextLabel,
	mapa: Styl.Tlacitko,
	dalsi: Styl.Tlacitko, -- strana ozdob
	rada: TextLabel,
	ostrovy: { Styl.Tlacitko },
	bezDomova: Frame, -- pruh nad listou: mazlicek bez domova
	bezDomovaText: TextLabel,
	karta: Frame, -- vybrana stavba
	nahled: Frame,
	jmeno: TextLabel,
	hvezdy: Frame, -- plne = uroven
	popis: TextLabel,
	pokladna: Frame,
	plneni: Frame,
	vPokladne: TextLabel,
	mista: { Frame }, -- mista pro mazlicky v habitatu
	mazlicci: { { b: Styl.Tlacitko, portret: Frame } },
	plodiny: { Frame }, -- co farma pestuje, zamcene jsou tmave
	presun: Styl.Tlacitko,
	vylepsit: Styl.Tlacitko,
	cena: OvladaniStavby.Radek,
	pruh: OvladaniStavby.Pruh,
}
local ui: Casti
type TlStavby = { t: TextButton, dil: Frame, znak: Frame, mista: TextLabel, obtah: UIStroke, typ: string, id: number, x: number, z: number, strana: number }
local tlStavby: { TlStavby } = {} -- tlacitka nad stavbami na mape
local tlacitkaZon: { Styl.Tlacitko } = {}
local kartyStaveb: { KartaStavby.Karta } = {} -- hlavni rada: Habitat, dojo, farma, arena, chovna
local kartyZivlu: { KartaStavby.Karta } = {} -- vyber zivlu habitatu
local kartaHabitat: KartaStavby.Karta -- karta Habitat v hlavni rade staveb: rozbali vyber zivlu
-- Lista s kartami. Jedna tabulka: soubor je u limitu 200 mistnich promennych.
local lista = {
	karty = false, -- lista prave ukazuje karty staveb
	duvod = "", -- proc nejde karta, na kterou hrac klepl (misto rady nad kartami)
	duvodDo = 0,
	krok = 0, -- cas od posledniho pohybu karet
	-- Ozdoby: karta Decor v hlavni rade otevre dalsi radu karet, po `kusu` na stranu
	ozdoby = false,
	kusu = 6,
	otoceni = { id = "", r = 0 }, -- jak hrac otocil posledni ozdobu: dalsi stejna zacne stejne
	stranka = 1,
	kartaOzdob = nil :: KartaStavby.Karta?,
	kartyOzdob = {} :: { KartaStavby.Karta },
	naStrance = {} :: { KartaStavby.Karta },
	seznamOzdob = nil :: { Dekorace.Ozdoba }?, -- co naposledy poslal server
	-- Mapa: pohled shora na ostrov, otevira ji tlacitko v Build
	mapa = false,
	-- Stavba trva: zaznam vybrane stavby (postup na karte) a kdy se maji prekreslit casy na kartach
	stavi = nil :: Stavenist.Stavi?,
	proc = "", -- proc vybranou stavbu ted nejde vylepsit
	pracuje = false, -- nekde se prave stavi
	sekunda = 0,
	otevreno = 0, -- os.clock(), kdy se Build otevrel
	ovladani = nil :: OvladaniStavby.Ovladani?, -- panel u pokladane stavby
}
local kartaNahled: KartaStavby.Nahled -- ziva stavba na karte vybrane stavby
local vyberZivlu = false -- rada staveb ukazuje ctyri zivly habitatu misto hlavni rady
local bezpecna: Frame -- plocha obrazovky bez vyrezu a horni listy (meri se podle ni, kam smi tlacitka)
-- Mala obrazovka (telefon, male okno): lista je zmensena a pri pokladani z ni zbyde jen rada, at je ostrov videt
local telefon = false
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
type Podrzeni = { typ: string, id: number, o: number, od: number, pozice: Vector3, dotyk: InputObject?, stoji: boolean } -- stoji = prave se na ni pracuje, nezvedne se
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
local VYSKY: { [string]: number } = { habitat = 4, zahon = 8, arena = 12, chovna = 13, dojo = 10 } -- vyska, za kterou jde stavbu chytit
local function vyskaStavby(typ: string, id: string?): number
	local d = if typ == "ozdoba" then Dekorace.najit(id) else nil
	return if d then d.vyska else VYSKY[typ] or 6
end
local kameraCil: Vector3? = nil -- kam se kamera v Build prave diva (plynuly prechod mezi celkem a detailem)
local kameraVyska = 0

local volnaKamera = false -- kameru prave ovlada hrac (vychozi kamera Robloxu)
local prvniPohled = false
local PRVNI_ODDALENI = 32 -- bliz nez driv: hrad je hned u clunu a na telefonu ma byt postava i napisy videt
local smerVolne: Vector3? = nil -- kam se hrac dival, nez kameru prevzala stavba nebo melodie
local NEJVETSI_ODDALENI = 130
-- Lista (body navrhu): okraj 16, hlavicka 40, mezera 8, karty 112
local SIRKA_MENU, OKRAJ_MENU = 756, 16
local HLAVA_Y, HLAVA = 8, 40
local KARTA_OD, KARTA_VYSKA = 56, 112
local VYSKA_MAPY = 112 -- hlavicka a rada ostrovu
local VYSKA_KARTY = { roste = 156, stoji = 132 } -- vybrana stavba s vylepsenim a bez nej
local PRST = 44 -- px, nejmensi plocha pro prst
-- Stredy a sirky viditelnych tlacitek nad stavbami v poslednim snimku (px), pro omezeni plochy pro prst
local videtTl: { TextButton } = {}
local videtX: { number } = {}
local videtY: { number } = {}
local videtSirka: { number } = {}

-- Pohled shora na cely ostrov: mapa otevrena z Build
local function shora(): boolean
	return lista.mapa and umisteni == nil and not VyberDomova.jeOtevreny()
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

-- Rozmisti karty staveb v liste: rada je pres celou sirku, mezera 8
local function rozlozitKarty()
	local function rada(seznam: { KartaStavby.Karta }, mist: number)
		local w = (SIRKA_MENU - 2 * OKRAJ_MENU - 8 * (mist - 1)) / math.max(mist, 1)
		for i, k in seznam do
			KartaStavby.rozlozit(k, OKRAJ_MENU + (w + 8) * (i - 1) + w / 2, KARTA_OD + KARTA_VYSKA / 2, w, KARTA_VYSKA)
		end
	end
	rada(kartyStaveb, #kartyStaveb)
	rada(kartyZivlu, #kartyZivlu)
	rada(lista.naStrance, lista.kusu)
end

-- Podoba listy: karta vybrane stavby, hlavicka s kartami nebo s ostrovy, nebo pri pokladani jen rada
local function rozlozit(vyskaKarty: number)
	local sKartou = ui.karta.Visible
	local sHlavou = not sKartou and (umisteni == nil or lista.karty)
	local naMape = sHlavou and shora()
	ui.hlava.Visible = sHlavou
	for _, b in ui.ostrovy do
		b.t.Visible = naMape
	end
	local rada = ui.rada
	rada.TextXAlignment = if sHlavou or sKartou then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	local limit = rada:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = if telefon then 19 else math.round(17 * meritkoMenu.Scale) -- roste s listou jako Styl.dorovnat
	end
	if sKartou then
		menu.Size = UDim2.fromOffset(SIRKA_MENU, vyskaKarty)
		ui.karta.Size = menu.Size
		rada.Position = UDim2.fromOffset(484, 12)
		rada.Size = UDim2.fromOffset(204, 44)
	elseif not sHlavou then
		menu.Size = UDim2.fromOffset(480, 44)
		rada.Position = UDim2.fromOffset(OKRAJ_MENU, 4)
		rada.Size = UDim2.fromOffset(448, 36)
	else
		menu.Size = UDim2.fromOffset(SIRKA_MENU, if naMape then VYSKA_MAPY else KARTA_OD + KARTA_VYSKA + OKRAJ_MENU)
		-- Vpravo je krizek (700), pred nim Map nebo strana ozdob (616), pred nimi zlato a u ozdob i gemy
		local gemy = lista.ozdoby and Gemy.videt()
		local dalsi = ui.mapa.t.Visible or ui.dalsi.t.Visible
		local penizeKonci = if dalsi then 604 else 688
		local sipka = ui.zpet.t.Visible
		ui.znak.Visible = not sipka
		ui.titul.Position = UDim2.fromOffset(if sipka then 68 else 56, HLAVA_Y)
		ui.penize.Position = UDim2.fromOffset(penizeKonci - 200, HLAVA_Y)
		local od = if sipka then 168 else 156
		rada.Position = UDim2.fromOffset(od, HLAVA_Y)
		rada.Size = UDim2.fromOffset(penizeKonci - (if gemy then 180 else 100) - 12 - od, HLAVA)
	end
	rozlozitKarty()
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

-- Zaznam stavby hrace (nil = uz nestoji). U ozdoby je to polozka ze seznamu ozdob.
local function zaznamStavby(s: Stav, typ: string, id: number): any
	return if typ == "habitat" then najitHabitat(s, id) elseif typ == "zahon" then s.zahony[id]
		elseif typ == "arena" then s.arena elseif typ == "chovna" then s.chovna
		elseif typ == "dojo" then Stavby.dojo(s) elseif typ == "ozdoba" then Stavby.ozdoby(s)[id] else nil
end

-- Prave se na stavbe pracuje? (nil = hotova)
local function staviSe(s: Stav, typ: string, id: number): Stavenist.Stavi?
	local z = zaznamStavby(s, typ, id)
	return if z then z.stavi else nil
end

-- Za jak dlouho bude nova stavba hotova. Prvni habitat a farma jsou skoro hned (stejne pocita server v Budovy).
local function casNove(s: Stav, typ: string): number
	return Stavenist.casNove(typ, if typ == "habitat" then #s.habitaty elseif typ == "zahon" then #s.zahony else 1)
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
	if u.typ == "zahon" and u.presun and s.zahony[u.presun] then
		return Stavby.velikostFarmy(s.zahony[u.presun] :: any) -- farma zabira tolik, kolik uz vyrostla
	end
	return if u.typ == "ozdoba" then Dekorace.index(u.element) or 1 else 1
end

local function textDuvodu(duvod: string?): string?
	return if duvod == "breh" then Texty.NEJDE_BREH elseif duvod == "cesta" then Texty.NEJDE_CESTA
		elseif duvod == "zona" then Texty.NEJDE_ZONA elseif duvod == "neporadek" then Texty.NEJDE_NEPORADEK
		elseif duvod == "obsazeno" then Texty.NEJDE_OBSAZENO elseif duvod == "ruina" then Texty.NEJDE_RUINA
		elseif duvod == "tesne" then Texty.NEJDE_TESNE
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
	if u.presun and u.typ == "habitat" then
		for _, h in s.habitaty do
			if h.id == u.presun and h.puvodni and h.o == vybrany and h.x == u.x and h.z == u.z then
				return true, nil -- stary tesny vybeh se jen otaci na svem miste (server: Budovy.presunout)
			end
		end
	end
	local ok, duvod = Stavby.lzePolozit(Staveniste.rozlozeni(s :: any), u.typ, vybrany, u.x, u.z, if u.presun then u.typ else nil, u.presun, urovenUmisteni(s, u), nil, Stavby.otoceni(u.r))
	if not ok then
		return false, textDuvodu(duvod)
	end
	if zaGemy and hrac:GetAttribute("Gemy") == nil then
		return false, Texty.OZDOBY.jeskyne
	elseif zaGemy then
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
	local rozlozeni = Staveniste.rozlozeni(s :: any)
	for _, bod in kandidati :: { Vector3 } do
		if Stavby.lzePolozit(rozlozeni, u.typ, vybrany, bod.X, bod.Z, if u.presun then u.typ else nil, u.presun, urovenUmisteni(s, u), nil, Stavby.otoceni(u.r)) then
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
	local PRUHLEDNOST_NAHLEDU = 0.45
	local h = if u.typ == "habitat" and u.presun then najitHabitat(s, u.presun) else nil
	local farma = if u.typ == "zahon" and u.presun then s.zahony[u.presun] else nil
	-- Presouvana stavba je skoro plna: vypada, ze ji hrac opravdu drzi
	local model = KartaStavby.model(u.typ, if h then h.element else u.element, if farma then Plodiny.urovenFarmy(farma) else uroven, misto, if u.presun then 0.08 else PRUHLEDNOST_NAHLEDU, if farma then Stavby.stranaFarmy(farma :: any) else nil)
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
		m = zaznamStavby(s, oz.typ, oz.id)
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

-- Stavba na mape: tmavy dilek s obrazkem (u habitatu i obsazena mista). Klepnout jde na cely pudorys.
local function novaStavbaTlacitko(): TlStavby
	local t = Instance.new("TextButton")
	t.Name = "MapBuilding"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.BackgroundTransparency = 1
	t.Text = ""
	t.ZIndex = 2
	t.Parent = gui
	local dil = Styl.ram(t, "Tile", 0, 0, 40, 40, Styl.PANEL, Styl.ROH)
	dil.AnchorPoint = Vector2.new(0.5, 0.5)
	dil.Position = UDim2.fromScale(0.5, 0.5)
	Styl.podlozka(dil)
	Styl.rada(dil, 4)
	local obtah = Styl.obtah(dil, Styl.OKRAJ, 3, true)
	local znak = Styl.znak(dil, "Build", 28, 1)
	local mista = Styl.volnyText(dil, "Pets", 28, 17, nil, 2)
	return { t = t, dil = dil, znak = znak, mista = mista, obtah = obtah, typ = "", id = 0, x = 0, z = 0, strana = Stavby.ZAHON }
end

-- Habitaty, do kterych se mazlicek vejde (Shared.Stavby), pro vyber zblizka. Novy habitat, ktery se jeste stavi,
-- je v seznamu taky, ale nastehovat se do nej jeste neda.
local function moznostiDomova(s: Stav, druh: Druhy.Druh): { VyberDomova.Moznost }
	local seznam: { VyberDomova.Moznost } = {}
	local zaklad, obsah = domov(), obsahOstrova()
	if not zaklad then
		return seznam
	end
	local doma = 0 -- z habitatu, kde mazlicek uz bydli, se do nej nestehuje
	for _, tvor in s.tvorove do
		if tvor.id == presazuji then
			doma = tvor.domov
		end
	end
	for _, h in s.habitaty do
		if h.id ~= doma and vejdeSe(s, h, druh) then
			local uz = obyvatel(s, h.id)
			local mista = Stavby.mistaTvoru(uz + 1, h)
			table.insert(seznam, {
				id = h.id, element = h.element, uroven = h.uroven, obyvatel = uz, kapacita = Stavby.kapacita(h.uroven),
				misto = Stavby.svet(zaklad, h.o, h.x, h.z, h.r),
				spot = mista[math.min(uz + 1, #mista)],
				strana = Stavby.stranaHabitatu(h),
				stavi = h.stavi, volny = Stavenist.slouzi(h),
				slozka = if obsah then obsah:FindFirstChild("Habitat_" .. h.id) else nil,
			})
		end
	end
	-- Poradi podle polohy: sipky chodi od habitatu k sousednimu
	local o: { [number]: HabitatStavu } = {}
	for _, h in s.habitaty do
		o[h.id] = h
	end
	table.sort(seznam, function(a: VyberDomova.Moznost, b: VyberDomova.Moznost): boolean
		local ha, hb = o[a.id], o[b.id]
		if ha.o ~= hb.o then
			return ha.o < hb.o
		elseif ha.z ~= hb.z then
			return ha.z < hb.z
		end
		return if ha.x ~= hb.x then ha.x < hb.x else ha.id < hb.id
	end)
	return seznam
end
local obnovit: () -> ()

-- Tohle ted nejde: misto rady je chvili videt proc
local function odmitnout(proc: string)
	zvuk(0.6)
	lista.duvod, lista.duvodDo = proc, os.clock() + 3
	obnovit()
	task.delay(3.05, obnovit)
end

-- Karta vybrane stavby: vlevo jak vypada, uprostred co je a co umi, vpravo dole co s ni jde udelat.
-- Vraci vysku karty, radu a jestli rada rika, proc to nejde.
local function obnovitKartu(s: Stav, oz: { typ: string, id: number }): (number, string, boolean)
	local habitat = if oz.typ == "habitat" then najitHabitat(s, oz.id) else nil
	local farma = if oz.typ == "zahon" then s.zahony[oz.id] else nil
	local ozdoba = if oz.typ == "ozdoba" then Stavby.ozdoby(s)[oz.id] else nil
	local prace = lista.stavi -- na stavbe se prave pracuje: nejde presunout ani vylepsit
	local roste = habitat ~= nil or farma ~= nil
	local uroven = if habitat then habitat.uroven elseif farma then Plodiny.urovenFarmy(farma) else 1
	local vyska = if roste then VYSKA_KARTY.roste else VYSKA_KARTY.stoji
	local rada, chyba = Texty.STAVBA_KARTA, false

	ui.nahled.Size = UDim2.fromOffset(150, vyska - 2 * OKRAJ_MENU)
	KartaStavby.ukaz(kartaNahled, oz.typ, if habitat then habitat.element elseif ozdoba then ozdoba.id else nil, uroven, 150 / (vyska - 2 * OKRAJ_MENU))

	local jmeno, popis, hvezd = Texty.ARENA, Texty.KARTA_ARENY, 0
	if habitat then
		jmeno = Texty.habitatZivlu(Druhy.JMENA_ELEMENTU[habitat.element :: Druhy.Element] or habitat.element)
		popis = if prace and not prace.nova then Texty.STAVBA_UI.zavreno else Texty.kartaHabitatu(math.floor(habitat.prijem * 60 + 0.5))
		hvezd = Stavby.NEJVIC_UROVEN
	elseif farma then
		jmeno, popis, hvezd = Texty.ZAHON, Texty.KARTA_ZAHONU, Plodiny.NEJVIC_UROVEN
	elseif ozdoba then
		local d = Dekorace.najit(ozdoba.id)
		jmeno, popis = if d then d.jmeno else "", if d then d.popis else ""
		rada = Texty.OZDOBY.stavba
	elseif oz.typ == "chovna" then
		jmeno, popis = Texty.CHOVNA, Texty.KARTA_CHOVNY
	elseif oz.typ == "dojo" then
		jmeno, popis = Texty.DOJO.jmeno, Texty.KARTA_DOJA
	end
	ui.jmeno.Text = jmeno
	ui.jmeno.Size = UDim2.fromOffset(if hvezd > 0 then 184 else 292, 28)
	for _, znak in ui.hvezdy:GetChildren() do
		if znak:IsA("Frame") then
			znak.Visible = znak.LayoutOrder <= hvezd
			Obrazky.nastav(znak, if znak.LayoutOrder <= uroven then "Hvezda" else "HvezdaNe")
		end
	end

	-- Uprostred: popis, u habitatu pokladna a bydlici, u farmy plodiny. Behem stavby pruh se zbyvajicim casem.
	ui.popis.Text = popis
	ui.popis.Visible = habitat ~= nil or prace == nil
	ui.popis.Size = UDim2.fromOffset(292, if roste then 20 else 44)
	ui.pokladna.Visible = habitat ~= nil and prace == nil
	ui.pruh.f.Visible = prace ~= nil
	ui.pruh.f.Position = UDim2.fromOffset(178, if habitat then 71 else 50)
	local bydli: { any } = {}
	if habitat then
		for _, tvor in s.tvorove do
			if tvor.domov == habitat.id then
				table.insert(bydli, tvor)
			end
		end
	end
	for i, misto in ui.mista do
		misto.Visible = habitat ~= nil and i <= Stavby.kapacita(uroven)
		local tvor, m = bydli[i], ui.mazlicci[i]
		m.b.t.Visible = tvor ~= nil
		if tvor then
			m.b.t:SetAttribute("Tvor", tvor.id)
			Obrazky.portretPozdeji(m.portret, tvor.druh, Druhy.faze(tvor.level))
		end
	end
	for i, misto in ui.plodiny do
		misto.Visible = farma ~= nil
		local obrazek = misto:FindFirstChild("Obrazek", true)
		if obrazek and obrazek:IsA("ImageLabel") then
			obrazek.ImageColor3 = if Plodiny.SEZNAM[i].uroven <= uroven then bila else Styl.VYPNUTA
		end
	end

	-- Vpravo dole: Move a Upgrade (u ozdoby Store it)
	local presun, vylepsit = ui.presun, ui.vylepsit
	local druhe = roste or ozdoba ~= nil
	local y = vyska - OKRAJ_MENU - 56
	presun.t.Visible = true
	presun.t.Position = UDim2.fromOffset(484, y)
	presun.t.Size = UDim2.fromOffset(if druhe then 84 else 256, 56)
	presun.t.BackgroundColor3 = if prace then Styl.VYPNUTA else Styl.MODRA
	vylepsit.t.Visible = druhe
	vylepsit.t.Position = UDim2.fromOffset(576, y)
	vylepsit.t.Size = UDim2.fromOffset(164, 56)
	lista.proc = ""
	ui.cena.f.Visible = false
	if ozdoba then
		vylepsit.napis.Text = Texty.OZDOBY.schovat
		vylepsit.t.BackgroundColor3 = Styl.MODRA
	elseif roste then
		-- Farme vylepseni odemkne dalsi plodinu, habitat vyroste. O cene i case rozhoduje server.
		local mam = zlato()
		local c = if farma then Plodiny.cenaVylepseni(uroven) else Stavby.cenaVylepseni(uroven)
		-- Vylepseny habitat je vetsi a musi se na svem miste vejit
		local vejde = habitat == nil or (c ~= nil and Stavby.lze(Staveniste.rozlozeni(s :: any), "habitat", habitat.o, habitat.x, habitat.z, "habitat", habitat.id, uroven + 1))
		vylepsit.napis.Text = if c then Texty.STAVBA_UI.vylepsit else Texty.HABITAT_MAX
		if c and not prace then
			ui.cena.f.Visible = true
			OvladaniStavby.nastavRadek(ui.cena, { cena = c, malo = mam < c, cas = Stavenist.casVylepseni(oz.typ, uroven) })
			local dalsi = if farma then Plodiny.odemyka(uroven + 1) else nil
			rada = if habitat then Texty.STAVBA_UI.vetsi(Stavby.kapacita(uroven + 1)) elseif dalsi then Texty.farmaOdemkne(dalsi.jmeno) else rada
			-- Kdyz chybi jen zlato, rika to cervena cena. Kolik presne, se hrac dozvi po klepnuti.
			if not vejde then
				lista.proc = Texty.NEJDE_RUST
				rada, chyba = lista.proc, true
			elseif mam < c then
				lista.proc = Texty.STAVBA_UI.malo(c - mam)
			elseif farma and chybiNaVejce(s, c) then
				lista.proc = Texty.BUILD_ZLATO_NA_VEJCE
				rada, chyba = lista.proc, true
			end
		elseif c == nil then
			rada = if #bydli > 0 then Texty.STAVBA_UI.presadit else Texty.STAVBA_KARTA
		end
		vylepsit.t.BackgroundColor3 = if c and not prace and lista.proc == "" then Styl.VYLEPSENI else Styl.VYPNUTA
	end
	if prace then
		lista.proc = Texty.STAVBA_UI.pracuje
		rada = lista.proc
	end
	return vyska, rada, chyba
end

function obnovit()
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

	local druh = hledanyDruh(s)
	if presazuji and not druh then
		presazuji = nil -- mazlicek mezitim odesel
		druh = hledanyDruh(s)
	end
	local u = umisteni
	-- Vyber domova zblizka: otevre se, jakmile je kam se nastehovat. Jinak zustava nabidka, kde se habitat postavi.
	local moznosti = if druh and not u then moznostiDomova(s, druh) else {}
	local vyber = druh ~= nil and not u and (#moznosti > 0 or VyberDomova.doseda())
	if vyber and druh then
		oznacena = nil
		local level = 1
		for _, tvor in s.tvorove do
			if tvor.id == presazuji then
				level = tvor.level
			end
		end
		VyberDomova.ukaz(druh, level, moznosti)
	else
		VyberDomova.schovat()
	end
	menu.Visible = not vyber

	-- Ostrovy na mape: vlastni rikaji, kolik je na nich habitatu, cizi maji zamek
	for i, b in ui.ostrovy do
		local hracuv = Stavby.ma(s.zony, i)
		local staveb = 0
		for _, h in s.habitaty do
			if h.o == i then staveb += 1 end
		end
		b.napis.Text = if hracuv then `{Config.OSTROVY[i].jmeno} · {Texty.pocetHabitatu(staveb)}` else Config.OSTROVY[i].jmeno
		b.t.BackgroundColor3 = if i == vybrany then Styl.ZALOZKA elseif hracuv then Styl.MODRA else Styl.VYPNUTA
		if b.znak then
			b.znak.Visible = not hracuv
		end
	end

	-- Zony vybraneho ostrova: na prodej, k uklizeni, nebo hotove
	local neuklizeno, naProdej, uklizeno = false, false, false
	for i, b in tlacitkaZon do
		local zona = indexZony(i)
		local z = stavZony(zona)
		-- Cenu ma jen parcela na prodej. Na vlastni neuklizene by prekryvala stavby, prekazky jsou videt samy.
		b.t.Visible = not zamceno and z == -1 and not u and shora()
		if zamceno then continue end
		if z == 0 then
			uklizeno = true
		elseif z == -1 then
			naProdej = true
			local c = Zony.cena(zona) or 0
			local lze = Zony.lzeKoupit(s.zony, zona)
			b.napis.Text = if lze then Styl.sCarkami(c) else ""
			b.napis.TextColor3 = if mam >= c then Styl.TEXT else Styl.CHYBI
			b.t.BackgroundColor3 = if lze and mam >= c then Styl.ZELENA else Styl.VYPNUTA
			b.t.Size = UDim2.fromOffset(if lze then 108 else PRST, PRST)
			if b.znak then
				Obrazky.nastav(b.znak, if lze then "Zlato" else "Zamek")
			end
		else
			neuklizeno = true
			uklizeno = true -- zona je hrace, stavet se da mezi neporadkem
		end
	end

	-- Tlacitka nad stavbami vybraneho ostrova (jen na mape: pri pokladani musi klepnuti projit az na ostrov)
	local potreba: { { typ: string, id: number, x: number, z: number, strana: number } } = {}
	if not zamceno and shora() then
		for _, h in s.habitaty do
			if h.o == vybrany then table.insert(potreba, { typ = "habitat", id = h.id, x = h.x, z = h.z, strana = Stavby.stranaHabitatu(h) }) end
		end
		for i, m in s.zahony do
			if m.o == vybrany and not (m :: any).plevel then table.insert(potreba, { typ = "zahon", id = i, x = m.x, z = m.z, strana = Stavby.stranaFarmy(m :: any) }) end
		end
		local a = s.arena
		if a and a.o == vybrany then table.insert(potreba, { typ = "arena", id = 1, x = a.x, z = a.z, strana = Stavby.ARENA }) end
		local ch = s.chovna
		if ch and ch.o == vybrany then table.insert(potreba, { typ = "chovna", id = 1, x = ch.x, z = ch.z, strana = Stavby.CHOVNA }) end
		local dojo = Stavby.dojo(s)
		if dojo and dojo.o == vybrany then table.insert(potreba, { typ = "dojo", id = 1, x = dojo.x, z = dojo.z, strana = Stavby.DOJO }) end
	end
	for i = #tlStavby + 1, #potreba do
		local zaznam = novaStavbaTlacitko()
		tlStavby[i] = zaznam
		zaznam.t.Activated:Connect(function()
			Stavba.klikStavba(zaznam.typ, zaznam.id)
		end)
	end
	for i, zaznam in tlStavby do
		local p = potreba[i]
		zaznam.t.Visible = p ~= nil
		if not p then
			continue
		end
		zaznam.typ, zaznam.id, zaznam.x, zaznam.z, zaznam.strana = p.typ, p.id, p.x, p.z, p.strana
		local h = if p.typ == "habitat" then najitHabitat(s, p.id) else nil
		Obrazky.nastav(zaznam.znak, if h then h.element elseif p.typ == "arena" then "Arena" elseif p.typ == "chovna" then "Chovna" elseif p.typ == "dojo" then "Dojo" else "Farma")
		zaznam.mista.Text = if h then `{obyvatel(s, h.id)}/{Stavby.kapacita(h.uroven)}` else ""
		zaznam.obtah.Color = if oznacena ~= nil and oznacena.typ == p.typ and oznacena.id == p.id then Styl.VYBER else Styl.OKRAJ
	end

	local oz = oznacena
	if oz then
		local z = zaznamStavby(s, oz.typ, oz.id)
		if not z or (oz.typ == "ozdoba" and z.o == 0) then
			oznacena = nil -- stavba uz nestoji nebo lezi v zasobe
			oz = nil
		end
	end
	-- Prave se nekde stavi? Casy na kartach se pak prekresli kazdou sekundu (kamera)
	lista.stavi = if oz then staviSe(s, oz.typ, oz.id) else nil
	lista.pracuje = false
	for _, h in s.habitaty do
		lista.pracuje = lista.pracuje or h.stavi ~= nil
	end
	for _, m in s.zahony do
		lista.pracuje = lista.pracuje or m.stavi ~= nil
	end
	for _, typ in { "arena", "chovna", "dojo" } do
		lista.pracuje = lista.pracuje or staviSe(s, typ, 1) ~= nil
	end
	local nabidka = not zamceno and not u and not oz and not vyber
	-- Rada karet ma tri podoby: hlavni (Habitat, dojo, farma, arena, chovna, ozdoby), vyber zivlu habitatu a ozdoby.
	-- Mazlicek nebo vejce bez volneho habitatu: jde jen o habitat, proto je vyber zivlu videt rovnou.
	-- Na velke obrazovce karty zustavaji i pri pokladani nove stavby: vybrana sviti a jde rovnou prepnout na jinou.
	local novaStavba = u ~= nil and u.presun == nil and not rychle and not telefon and not zamceno
	lista.karty = nabidka and not shora() or novaStavba -- na mape se nestavi, jen kupuji parcely
	local zivly = vyberZivlu or druh ~= nil
	local ozdobne = lista.ozdoby and not zivly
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
				cena = c, popis = Texty.BUILD_ZDARMA, malo = mam < c, cas = casNove(s, "habitat"),
				muze = mam >= c and uklizeno and nektery,
				duvod = if not nektery then Texty.BUILD_BEZ_VEJCE elseif not uklizeno then Texty.STAVBA_KOUPIT else Texty.NEJDE_ZLATO,
			})
			continue
		end
		local c = cena(s, { typ = k.typ })
		-- Arena a chovna, ktere hrac jeste neobjevil: karta zustava na miste, ukazuje jen obrys stavby
		local neobjevena = c == nil and ((k.typ == "arena" and not s.arena) or (k.typ == "chovna" and not s.chovna))
		local jedina = k.typ ~= "zahon"
		local prace = if jedina then staviSe(s, k.typ, 1) else nil -- jedina budova sveho druhu se prave stavi
		KartaStavby.nastav(k, {
			cena = c,
			popis = if c then Texty.BUILD_ZDARMA elseif neobjevena then Texty.NEOBJEVENO elseif prace then Texty.STAVBA_UI.cas(math.max(1, Stavenist.zbyva(prace, workspace:GetServerTimeNow())))
				elseif jedina then Texty.ARENA_STOJI else Texty.VYLEPSENI_MAX,
			znak = if c then nil elseif neobjevena then "Zamek" elseif prace then "Cas" else "Fajfka",
			cas = if c then casNove(s, k.typ) else nil,
			malo = c ~= nil and mam < c,
			skryta = neobjevena,
			vybrana = u ~= nil and u.typ == k.typ,
			muze = c ~= nil and mam >= c and uklizeno and not chybiNaVejce(s, c) and (k.typ ~= "dojo" or #s.tvorove > 0),
			duvod = if neobjevena then Texty.STAVBA_UI.ruina
				elseif prace then Texty.STAVBA_UI.pracuje
				elseif not c then (if jedina then Texty.BUILD_UZ_STOJI else Texty.BUILD_FARMY_MAX)
				elseif k.typ == "dojo" and #s.tvorove == 0 then Texty.DOJO.zadny
				elseif not uklizeno then Texty.STAVBA_KOUPIT
				elseif mam < c then Texty.NEJDE_ZLATO
				else Texty.BUILD_ZLATO_NA_VEJCE,
		})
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
		local zaJeskyni = c ~= nil and zaGemy == true and hrac:GetAttribute("Gemy") == nil -- o gemech hrac jeste nevi
		if zaJeskyni then c = nil end
		local malo = c ~= nil and c > (if zaGemy then gemy() else mam)
		KartaStavby.nastav(k, {
			cena = c,
			popis = if vZasobe then Texty.OZDOBY.zasoba(kolik) elseif zaJeskyni then Texty.NEOBJEVENO else Texty.VYLEPSENI_MAX,
			skryta = zaJeskyni,
			znak = if zaJeskyni then "Zamek" elseif not c then "Fajfka" elseif zaGemy then "Gemy" else nil,
			malo = malo,
			vybrana = u ~= nil and u.typ == "ozdoba" and u.element == k.element,
			muze = c ~= nil and not malo and uklizeno and (zaGemy == true or not chybiNaVejce(s, c)),
			duvod = if zaJeskyni then Texty.OZDOBY.jeskyne elseif not c then (if #(s.ozdoby or {}) >= Dekorace.STROP then Texty.OZDOBY.plno else Texty.OZDOBY.druhPlny)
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
			cas = if bezVejce then nil else casNove(s, "habitat"),
			vybrana = u ~= nil and u.typ == "habitat" and u.element == element,
			doporucena = u == nil and druh ~= nil and Stavby.muzeBydlet(druh, element), -- zivel, ktery vejce potrebuje
			muze = mam >= c and uklizeno and not bezVejce,
			duvod = if bezVejce then (if zivelVejce(s) then Texty.stavbaZivelVejce(zivelVejce(s) :: string) else Texty.BUILD_BEZ_VEJCE)
				elseif not uklizeno then Texty.STAVBA_KOUPIT else Texty.NEJDE_ZLATO,
		})
	end

	-- Hlavicka listy
	local podrada = lista.karty and (zivly or ozdobne)
	ui.zpet.t.Visible = shora() or presazuji ~= nil or (podrada and druh == nil)
	ui.titul.Text = if shora() then Texty.STAVBA_UI.mapa elseif podrada and zivly then Texty.HABITAT elseif podrada then Texty.OZDOBY.karta else Texty.STAVET
	ui.mapa.t.Visible = lista.karty and not podrada and not u
	ui.dalsi.t.Visible = lista.karty and ozdobne
	ui.zlato.Text = Styl.kratce(mam)
	ui.gemy.Text = Styl.kratce(gemy())
	local gemyVPasu = ui.gemy.Parent :: Frame
	gemyVPasu.Visible = ozdobne and Gemy.videt()

	-- Rada: nejvys dva kratke radky. U vybrane stavby ji pise jeji karta.
	local vyskaKarty, text, chyba = VYSKA_KARTY.stoji, "", false
	local volba = oz ~= nil and not u and not vyber
	ui.karta.Visible = volba
	if volba and oz then
		vyskaKarty, text, chyba = obnovitKartu(s, oz)
	elseif zamceno then
		-- Ostrov se odemyka u cedule na moste (Shared.Mosty). Prvni dil jde koupit az s celym Farmlandem (server: Uklid.coBraniUseku).
		local jmeno = Config.OSTROVY[vybrany].jmeno
		local stoji, dilu = Mosty.uklizeno(s.mosty or {}, vybrany)
		local zbyvaParcel = 0
		for zona = 1, Zony.NA_OSTROV do
			if stoji == 0 and not Zony.koupena(s.zony, zona) then
				zbyvaParcel += 1
			end
		end
		text = if #s.tvorove == 0 then Texty.ZADNY_TVOR elseif zbyvaParcel > 0 then Texty.radaMostFarmland(jmeno, zbyvaParcel) else Texty.radaMost(jmeno, stoji, dilu)
	elseif u then
		text = if u.x and u.z then Texty.STAVBA_MISTO else Texty.STAVBA_PLNO
	elseif druh then
		-- Krizenec smi do habitatu obou svych zivlu, text jmenuje oba
		text = Texty.chybiHabitat(Druhy.JMENA_ELEMENTU[druh.elementy[1]], if druh.elementy[2] then Druhy.JMENA_ELEMENTU[druh.elementy[2]] else nil)
	elseif shora() then
		text = if neuklizeno and not naProdej then Texty.STAVBA_NEPORADEK else Texty.STAVBA_UI.mapaRada
	elseif vyberZivlu then
		text = if #s.tvorove == 0 and zivelVejce(s) then Texty.stavbaZivelVejce(zivelVejce(s) :: string) else Texty.STAVBA_ZIVEL
	elseif lista.ozdoby then
		text = Texty.OZDOBY.vyber
	else
		text = if not uklizeno and naProdej then Texty.STAVBA_KOUPIT elseif neuklizeno then Texty.STAVBA_NEPORADEK else Texty.STAVBA_VYBER
	end
	-- Hrac klepl na neco, co ted nejde: misto rady je chvili videt proc
	if os.clock() < lista.duvodDo and (lista.karty or volba or shora()) then
		text, chyba = lista.duvod, true
	end
	ui.rada.Text = text
	ui.rada.TextColor3 = if chyba then Styl.CHYBI elseif lista.karty or shora() then Styl.TLUMENA else Styl.TEXT
	rozlozit(vyskaKarty)

	if u then
		-- Panel u stavby: co se stavi, za kolik a jak dlouho, nebo proc to tu nejde
		local lze, proc = lzeZde(s, u)
		local c, zaGemy = cena(s, u)
		local ozdoba = if u.typ == "ozdoba" then Dekorace.najit(u.element) else nil
		local presouvany = if u.typ == "habitat" and u.presun then najitHabitat(s, u.presun) else nil
		local jmeno = if ozdoba then ozdoba.jmeno elseif u.typ == "habitat" then Texty.habitatZivlu(Druhy.JMENA_ELEMENTU[(u.element or (if presouvany then presouvany.element else "Zeme")) :: Druhy.Element] or "")
			elseif u.typ == "arena" then Texty.ARENA elseif u.typ == "chovna" then Texty.CHOVNA elseif u.typ == "dojo" then Texty.DOJO.jmeno else Texty.ZAHON
		local ovladani = lista.ovladani
		if ovladani then
			OvladaniStavby.nastav(ovladani, {
				jmeno = jmeno,
				cena = if u.presun then { popis = Texty.STAVBA_UI.presun } else { cena = c or 0, gemy = zaGemy, cas = casNove(s, u.typ) },
				lze = lze, proc = if not u.x or not u.z then Texty.NEJDE_NIKDE else (proc or Texty.NEJDE_OBSAZENO),
				misto = u.x ~= nil and u.z ~= nil,
			})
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
			ui.bezDomovaText.Text = Texty.domovPro(if d then d.jmeno else "?")
			break
		end
	end
	ui.bezDomova.Visible = bezdomovec ~= nil and nabidka and druh == nil and not lihnuti and not shora()
	ui.bezDomova:SetAttribute("Tvor", bezdomovec)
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
	lista.mapa = false
	lista.stavi = nil
	VyberDomova.schovat()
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

-- Klepnuti na stavbu: vybere ji, druhe klepnuti vyber zrusi
function Stavba.klikStavba(typ: string, id: number)
	if not stav or VyberDomova.jeOtevreny() then
		return -- domov pro mazlicka si hrac vybira v client/VyberDomova
	end
	if oznacena and oznacena.typ == typ and oznacena.id == id then
		oznacena = nil
	else
		oznacena = { typ = typ, id = id }
	end
	obnovit()
end

-- Hrac ve vyberu zblizka potvrdil habitat
local function nastehovat(id: number)
	local s = stav
	local druh = if s then hledanyDruh(s) else nil
	local h = if s then najitHabitat(s, id) else nil
	if not s or not druh or not h or not Stavenist.slouzi(h) or not vejdeSe(s, h, druh) then
		return
	end
	local kdo = presazuji
	if not kdo then
		Sit.zprava("Vylihnout"):FireServer(h.id, lihen) -- zavre se to, az prijde stav bez vejce
		return
	end
	Sit.zprava("Presadit"):FireServer(kdo, h.id)
	VyberDomova.usadit()
	zvuk(0.85)
	task.delay(0.4, function() -- dyl nez DOSEDNUTI ve VyberDomova
		if presazuji == kdo then
			presazuji = nil
			VyberDomova.schovat()
			obnovit()
		end
	end)
end

-- Zacne umistovat: nahled se objevi na prvnim volnem miste (nebo tam, kde stavba stoji)
local function zacitUmisteni(u: Umisteni)
	local s = stav
	if not s then return end
	if u.presun and staviSe(s, u.typ, u.presun) then
		odmitnout(Texty.STAVBA_UI.pracuje)
		return
	end
	lista.mapa = false -- stavba se poklada zblizka
	vyberZivlu = u.typ == "habitat" and u.element ~= nil -- pri pokladani habitatu zustava videt vyber zivlu, potom zase hlavni rada
	lista.ozdoby = lista.ozdoby and u.typ == "ozdoba" -- rada ozdob zustava otevrena i po postaveni: hrac jich stavi vic za sebou
	odkrytStavbu()
	u.r = if u.typ == "ozdoba" and u.element == lista.otoceni.id then lista.otoceni.r else 0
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

-- O krok zpet: z vyberu domova, z mapy, z rady zivlu nebo ozdob, jinak konec Build (sipka v hlavicce, Q a B)
local function zpet()
	if VyberDomova.doseda() then
		return
	elseif presazuji then
		presazuji = nil
		obnovit()
	elseif lista.mapa and not umisteni then
		lista.mapa = false
		oznacena = nil
		obnovit()
	elseif umisteni then
		zrusitUmisteni() -- stejne jako Cancel u stavby, lista zustane
	elseif vyberZivlu or lista.ozdoby then
		vyberZivlu = false
		lista.ozdoby = false
		obnovit()
	else
		zavrit()
	end
end

-- Klepnuti na kartu stavby: zacne pokladat, u vybrane karty pokladani zrusi, jinak rekne, proc to ted nejde
local function klikKarty(k: KartaStavby.Karta)
	local u = umisteni
	if u and k.vybrana then
		zrusitUmisteni()
	elseif not k.muze then
		KartaStavby.odmitnout(k)
		odmitnout(k.duvod or "")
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
		if u.typ == "ozdoba" then
			lista.otoceni = { id = u.element or "", r = Stavby.otoceni(u.r) }
		end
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
	-- Nahled natlaceny na jinou stavbu nebo ruinu uskoci na nejblizsi volne misto vedle ni
	local s = stav
	if s then
		x, z = Stavby.prichytit(Staveniste.rozlozeni(s :: any), u.typ, vybrany, x, z, if u.presun then u.typ else nil, u.presun, urovenUmisteni(s, u), Stavby.otoceni(u.r))
	end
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
	bublina.Size = UDim2.fromOffset(140, 36)
	bublina.AlwaysOnTop = true
	bublina.LightInfluence = 0
	bublina.Enabled = false
	bublina.ResetOnSpawn = false
	bublina.Adornee = bod
	local dil = Styl.ram(bublina, "Tile", 4, 2, 132, 32, Styl.PANEL, Styl.ROH)
	Styl.podlozka(dil)
	local napis = Styl.text(dil, "Label", 8, 0, 116, 32, 17)
	napis.Text = Texty.PODRZ_STAVBU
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
			for _, h in s.habitaty do
				if not h.stavi then zkusit("habitat", h, Stavby.stranaHabitatu(h)) end
			end
			for i, m in s.zahony do
				if not staviSe(s, "zahon", i) and not (m :: any).plevel then zkusit("zahon", m, Stavby.stranaFarmy(m :: any)) end
			end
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
	local DOSAH_UCHOPU = 150 -- studu od kamery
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
	for i, m in s.zahony do if not (m :: any).plevel then zkusit("zahon", i, m, Stavby.stranaFarmy(m :: any)) end end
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
	if p.stoji then
		if gui.Enabled then
			odmitnout(Texty.STAVBA_UI.pracuje) -- mimo Build to je videt na stavenisti samem
		end
		return
	end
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
	lista.mapa = false
	VyberDomova.schovat()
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
	lista.otevreno = os.clock()
	ContextActionService:BindActionAtPriority("IslandBuild", function(_, stavVstupu, vstup)
		local k = vstup.KeyCode
		if k == Enum.KeyCode.B then
			-- Klavesa, ktera Build otevrela (Controllers/Hud), ho i zavre. Tentyz stisk ne, a pri pokladani nedela nic.
			if stavVstupu == Enum.UserInputState.Begin and not umisteni and not VyberDomova.doseda() and os.clock() - lista.otevreno > 0.3 then
				zavrit()
			end
			return Enum.ContextActionResult.Sink
		elseif (k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonY) and not umisteni then
			return Enum.ContextActionResult.Pass
		elseif stavVstupu == Enum.UserInputState.Begin then
			if k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonB then
				zpet()
			elseif k == Enum.KeyCode.R or k == Enum.KeyCode.ButtonX then
				otocit() -- pokladana stavba se otoci i klavesou
			else
				potvrdit()
			end
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Q, Enum.KeyCode.ButtonB, Enum.KeyCode.R, Enum.KeyCode.ButtonX, Enum.KeyCode.Return, Enum.KeyCode.ButtonY, Enum.KeyCode.B)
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

-- Otevre Build rovnou s habitatem daneho zivlu (okna Breed a Shop, kdyz vejci chybi domov). Kdyz na nej hrac
-- nema zlato, zustane otevreny vyber zivlu s jeho cenou.
function Stavba.otevritHabitat(zivel: string)
	Stavba.otevrit(false)
	local s = stav
	if not gui.Enabled or not s then
		return
	end
	local c = cena(s, { typ = "habitat", element = zivel })
	if c and zlato() >= c then
		zacitUmisteni({ typ = "habitat", element = zivel })
	else
		vyberZivlu = true
		obnovit()
	end
end

-- Poklada hrac prave stavbu (novou nebo presouvanou)? Kliknuti do sveta pak patri tazeni stavby.
-- Totez rika atribut Placing na PlayerGui.IslandBuilder (true jen behem pokladani).
-- Kde lezi nahled pokladane stavby (0 = nic se nepoklada): ostrov, stred a strana pudorysu
function Stavba.nahled(): (number, number, number, number)
	local u, s = umisteni, stav
	if not gui or not gui.Enabled or not u or not s or not u.x or not u.z then
		return 0, 0, 0, 0
	end
	return vybrany, u.x, u.z, Stavby.strana(u.typ, urovenUmisteni(s, u))
end

function Stavba.poklada(): boolean
	return gui ~= nil and gui.Enabled and umisteni ~= nil
end

-- Novy stav ze serveru (posila ho Hud)
function Stavba.stav(novy: Stav)
	novy.ozdoby = lista.seznamOzdob -- server je posila zvlast; ve stavu je potrebuji pravidla mista i napoveda v Hud
	stav = novy
	stavPrijat = os.clock()
	local u = umisteni
	if u and u.presun and staviSe(novy, u.typ, u.presun) then
		zrusitUmisteni() -- na presouvane stavbe se zacalo pracovat
	end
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

-- Panel primo u pokladane stavby (OvladaniStavby): pod jejim pudorysem, vzdy cele na obrazovce,
-- nad radkem s radou a mimo vyrez telefonu.
local function rozmistitOvladani(cam: Camera, zaklad: CFrame)
	local u, s, o = umisteni, stav, lista.ovladani
	if not o then
		return
	elseif not u or not s then
		if o.f.Visible then
			OvladaniStavby.schovat(o)
		end
		return
	end
	local roh = bezpecna.AbsolutePosition - gui.AbsolutePosition
	local velikost = bezpecna.AbsoluteSize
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
			y = dole + 10
		end
	end
	local nejniz = math.min(menu.AbsolutePosition.Y - gui.AbsolutePosition.Y, roh.Y + velikost.Y)
	OvladaniStavby.umistit(o, x, y, roh, Vector2.new(roh.X + velikost.X, nejniz), tahnu)
end

-- Prehled Farmlandu (T47, nalez 8): ostrov ma kopec s terasami a vrchol s rozcestnikem, pevna vyska kamery
-- ho nahore orizla. Kamera drzi sklon (diva se dolu, 0,2 vysky zpet) a zorny uhel 54 stupnu; tady se
-- spocita, jak vysoko a kam ma mirit, aby nejvyssi bod (rozcestnik na vrcholu) lezel tesne pod hornim okrajem
-- obrazovky a predni okraj travy tesne nad nabidkou. Plaz u clunu smi pod nabidku, nestavi se na ni.
-- Na vysku (uzky telefon) rozhoduje sirka ostrova: kamera pak couvne po smeru pohledu.
-- pomer = sirka / vyska obrazovky, dole = jak vysoko nad dolnim okrajem obrazovky nabidka konci (podil vysky).
-- Vraci vysku kamery nad travou a mistni z bodu na trave, na ktery miri.
local zaberFarmlandu: (pomer: number, dole: number) -> (number, number)
do
	local ZABER_NAHORE = 0.95 -- 1 = horni okraj obrazovky
	local ZABER_SIRKA = 0.96 -- 1 = bocni okraj obrazovky
	local NAD_VRCHOLEM = 9 -- o tolik precniva rozcestnik nad plosinu vrcholu
	local zaberKlic = ""
	local zaberVyska, zaberZ = 0, 0
	function zaberFarmlandu(pomer: number, dole: number): (number, number)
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
		prstenec.Visible = cast > 0 and not drzim.stoji
		prstenec.Position = UDim2.fromOffset(drzim.pozice.X - kraj.X, drzim.pozice.Y - kraj.Y)
		prstenec.Size = UDim2.fromOffset(92 - 44 * cast, 92 - 44 * cast)
		if cast >= 1 then
			uchopit(drzim, drzim.pozice)
		end
	elseif prstenec.Visible then
		prstenec.Visible = false
	end
	local pohledShora = gui.Enabled and shora()
	local vybira = gui.Enabled and VyberDomova.jeOtevreny() -- domov pro mazlicka zblizka
	local pevny = pohledShora or vybira
	if plocha.Visible ~= pevny then
		plocha.Visible = pevny
		-- Pri mape i vyberu domova se postava nevodi a joystick by lezel pres tlacitka
		GuiService.TouchControlsEnabled = not pevny
		if gui.Enabled then
			obnovit()
			vybira = VyberDomova.jeOtevreny()
			pohledShora = shora()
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
			local nabidka = 12 + VYSKA_MAPY * meritkoMenu.Scale + 6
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
	elseif vybira then
		hrac:Move(Vector3.zero, false)
		kameraCil = nil
		if volnaKamera then
			smerVolne = cam.CFrame.LookVector -- po zavreni se kamera vrati za hrace timhle smerem
			volnaKamera = false
		end
		VyberDomova.krok(cam, dt or 0.016)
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
	-- Na nizkem telefonu se lista zmensi, na velkem monitoru o ctvrtinu vyroste
	local podleVysky = if okno.Y < 520 then okno.Y / 520 else math.clamp(okno.Y / 720, 1, 1.25)
	local meritko = math.clamp(math.min((okno.X - 20) / SIRKA_MENU, podleVysky), 0.1, 1.25)
	if math.abs(meritkoMenu.Scale - meritko) > 0.001 then
		meritkoMenu.Scale = meritko
		Styl.dorovnat(menu, meritko)
	end
	if (meritko < 0.999) ~= telefon then
		telefon = not telefon
		obnovit()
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
				if KartaStavby.hybat(k, krok, not telefon or i == naRade, not postaveno) then
					postaveno = true
				end
			end
		end
		if ui.karta.Visible then
			KartaStavby.hybatNahled(kartaNahled, os.clock(), 1)
			local stavi, pruh = lista.stavi, ui.pruh
			if stavi then
				local ted = workspace:GetServerTimeNow()
				local zbyva = Stavenist.zbyva(stavi, ted)
				OvladaniStavby.nastavPruh(pruh, Stavenist.podil(stavi, ted), if stavi.nova then Texty.STAVBA_UI.stavi(zbyva) else Texty.STAVBA_UI.vylepsuje(zbyva))
			end
		end
		if lista.pracuje and os.clock() >= lista.sekunda then
			lista.sekunda = os.clock() + 1
			obnovit() -- casy na kartach a na tlacitku Upgrade
		end
	end
	-- Stitek vybrane stavby ma zustat cely nad kartou. Kdyz by lezel pod ni, kamera k nemu plynule dojede.
	local chciPosun = 0
	local vybrana = oznacena
	if vybrana and ui.karta.Visible and pohledShora then
		for _, zaznam in tlStavby do
			if zaznam.typ == vybrana.typ and zaznam.id == vybrana.id then
				local misto = Stavby.svet(zaklad, vybrany, zaznam.x, zaznam.z)
				local bod = bodGui(cam, misto.Position)
				local nize = bodGui(cam, (misto * CFrame.new(0, 0, -10)).Position)
				local naStud = math.abs(nize.Y - bod.Y) / 10
				local strop = menu.AbsolutePosition.Y - gui.AbsolutePosition.Y - 30 -- pul stitku a mezera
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
	for i, b in tlacitkaZon do
		if b.t.Visible then
			local bod = bodGui(cam, Zony.stred(zaklad, indexZony(i)).Position)
			b.t.Position = UDim2.fromOffset(bod.X, bod.Y)
		end
	end
	-- Pokladna oznaceneho habitatu se plni prubezne
	local oz, s = oznacena, stav
	if ui.pokladna.Visible and oz and s and oz.typ == "habitat" then
		local h = najitHabitat(s, oz.id)
		if h then
			local ceka = math.max(h.zlato, math.min(h.strop, h.zlato + (os.clock() - stavPrijat) * h.prijem))
			ui.plneni.Size = UDim2.fromScale(if h.strop > 0 then math.clamp(ceka / h.strop, 0, 1) else 0, 1)
			ui.vPokladne.Text = Texty.pokladna(Styl.kratce(ceka), Styl.kratce(h.strop), h.strop > 0 and ceka >= h.strop)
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
		videt += 1
		videtTl[videt] = t
		videtX[videt], videtY[videt], videtSirka[videt] = bod.X, bod.Y, sirka
		-- Obsazena mista jen tam, kde se vedle obrazku vejdou
		local sMisty = zaznam.typ == "habitat" and sirka >= 84
		zaznam.mista.Visible = sMisty
		local v = if telefon then 32 else 40 -- na telefonu jsou stavby tak blizko, ze by se vetsi dilky prekryvaly
		zaznam.dil.Size = UDim2.fromOffset(if sMisty then 78 else v, v)
	end
	for i = 1, videt do
		local sirka = videtSirka[i]
		-- Na telefonu vychazi stavba na obrazovce mala, tlacitko nad ni ma aspon plochu pro prst.
		-- Plati i pro zahony (na iPhonu 16 mely 16 x 13 px): sousedici zahony se o misto podeli podle
		-- pravidla nize, osamely zahon dostane plnych 40 px.
		local prst = 0
		if telefon and sirka * 0.83 < PRST then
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
	plocha.Visible = false -- jen na mape a pri vyberu domova (kamera)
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
		if gui.Enabled and (shora() or VyberDomova.jeOtevreny()) or not gui.Enabled and not hud.Enabled then
			return
		end
		if podrzeni then
			podrzeni = nil
			return
		end
		local typ, id, ostrov = stavbaPod(vstup.Position)
		if typ then
			podrzeni = { typ = typ, id = id, o = ostrov, od = os.clock(), pozice = vstup.Position, dotyk = prst, stoji = stav ~= nil and staviSe(stav, typ, id) ~= nil }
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
	-- Ovladani u pokladane stavby. Polohu a velikost urcuje kamera() kazdy snimek.
	lista.ovladani = OvladaniStavby.postavit(gui, { zrusit = zrusitUmisteni, otocit = otocit, potvrdit = potvrdit })
	VyberDomova.start(gui, plocha, bezpecna, { vybrat = nastehovat, zpet = zpet })

	-- Cena parcely primo na ni
	for i = 1, Zony.NA_OSTROV do
		local b = Styl.tlacitko(gui, "Zone_" .. i, 0, 0, 108, PRST, Styl.ZELENA, 19, "Zlato", 24)
		b.t.AnchorPoint = Vector2.new(0.5, 0.5)
		b.t.Visible = false
		OvladaniStavby.pruzne(b)
		b.t.Activated:Connect(function()
			local s = stav
			local zona = indexZony(i)
			if not s or stavZony(zona) ~= -1 then
				return
			elseif not Zony.lzeKoupit(s.zony, zona) then
				odmitnout(Texty.ZONA_NEJDRIV)
			elseif zlato() < (Zony.cena(zona) or 0) then
				odmitnout(Texty.NEJDE_ZLATO)
			else
				Sit.zprava("Zona"):FireServer(zona)
			end
		end)
		tlacitkaZon[i] = b
	end
	hrac.CameraMaxZoomDistance = NEJVETSI_ODDALENI

	menu = Styl.ram(gui, "Menu", 0, 0, SIRKA_MENU, 184, Styl.PANEL, Styl.ROH_OKNA)
	menu.AnchorPoint = Vector2.new(0.5, 1)
	menu.Position = UDim2.new(0.5, 0, 1, -12)
	menu.ZIndex = 3
	menu.Active = true -- klepnuti do listy mimo tlacitka (nebo na zhasnute) nema propadnout na ostrov pod ni
	Styl.podlozka(menu)
	Styl.stin(menu, 2.4)
	meritkoMenu = Instance.new("UIScale", menu)
	-- Vsechna tlacitka listy: klik s plochou pro prst, obsah uprostred i po zmene sirky
	local function tlacitko(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3, velikost: number, klic: string?, znakVelky: number?, smer: number?, akce: () -> ()): Styl.Tlacitko
		local b = Styl.tlacitko(rodic, jmeno, x, y, w, h, barva, velikost, klic, znakVelky)
		OvladaniStavby.pruzne(b)
		OvladaniStavby.prst(b.t, meritkoMenu, akce, smer)
		return b
	end

	-- Hlavicka
	local hlava = Styl.ram(menu, "Header", 0, 0, SIRKA_MENU, KARTA_OD)
	local znak = Obrazky.ikona(hlava, "Build", UDim2.fromOffset(OKRAJ_MENU + 16, HLAVA_Y + HLAVA / 2), 32)
	local titul = Styl.text(hlava, "Title", 56, HLAVA_Y, 96, HLAVA, 26, nil, Enum.TextXAlignment.Left)
	local zpetTl = tlacitko(hlava, "StepBack", OKRAJ_MENU, HLAVA_Y, HLAVA, HLAVA, Styl.MODRA, 19, "Vlevo", 20, -1, function()
		if umisteni then
			zrusitUmisteni()
			vyberZivlu = false
			lista.ozdoby = false
			obnovit()
		else
			zpet()
		end
	end)
	local penize = Styl.ram(hlava, "Money", 0, HLAVA_Y, 200, HLAVA)
	Styl.rada(penize, 14, Enum.HorizontalAlignment.Right)
	local function castka(jmeno: string, klic: string, poradi: number): TextLabel
		local f = Styl.ram(penize, jmeno, 0, 0, 0, HLAVA)
		f.AutomaticSize = Enum.AutomaticSize.X
		f.LayoutOrder = poradi
		Styl.rada(f, 5)
		Styl.znak(f, klic, 24, 1)
		return Styl.volnyText(f, "Value", HLAVA, 19, nil, 2)
	end
	local zlatoText, gemyText = castka("Gold", "Zlato", 1), castka("Gems", "Gemy", 2)
	local mapaTl = tlacitko(hlava, "Map", 616, HLAVA_Y, 72, HLAVA, Styl.MODRA, 19, nil, nil, -1, function()
		oznacena = nil
		vyberZivlu = false
		lista.ozdoby = false
		lista.duvodDo = 0
		lista.mapa = true
		obnovit()
	end)
	mapaTl.napis.Text = Texty.STAVBA_UI.mapa
	-- Krizek zavre celou stavbu. Samotne pokladani rusi krizek u pokladane stavby.
	tlacitko(hlava, "Back", 700, HLAVA_Y, HLAVA, HLAVA, Styl.KRIZEK, 19, "Krizek", 18, -1, function()
		zavrit()
	end)
	local rada = Styl.text(menu, "Hint", 156, HLAVA_Y, 336, HLAVA, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	rada.TextWrapped = true
	rada.ZIndex = 4

	-- Karty staveb (client/KartaStavby). O tom, co je videt, rozhoduje obnovit(), o rozmerech rozlozitKarty().
	local function novaKarta(seznam: { KartaStavby.Karta }, jmeno: string, typ: string, element: string?, nazev: string): KartaStavby.Karta
		local k = KartaStavby.nova(menu, "Build_" .. jmeno, typ, element, nazev)
		k.t.Activated:Connect(function()
			klikKarty(k)
		end)
		table.insert(seznam, k)
		return k
	end
	kartaHabitat = novaKarta(kartyStaveb, "Habitat", "habitat", nil, Texty.HABITAT)
	kartaHabitat.element = "Ohen" -- jen ukazka ve scence, zivel si hrac vybere az v dalsi rade
	if Config.PROTOTYP.UTOKY then
		novaKarta(kartyStaveb, "Dojo", "dojo", nil, Texty.DOJO.kratce)
	end
	novaKarta(kartyStaveb, "Farm", "zahon", nil, Texty.ZAHON)
	novaKarta(kartyStaveb, "Arena", "arena", nil, Texty.ARENA)
	novaKarta(kartyStaveb, "Den", "chovna", nil, Texty.CHOVNA)
	for _, element in Stavby.ELEMENTY do
		novaKarta(kartyZivlu, element, "habitat", element, Druhy.JMENA_ELEMENTU[element :: Druhy.Element])
	end
	if Config.PROTOTYP.OZDOBY then
		lista.kartaOzdob = novaKarta(kartyStaveb, "Decor", "ozdoba", "strom", Texty.OZDOBY.karta)
		for _, d in Dekorace.SEZNAM do
			novaKarta(lista.kartyOzdob, "Decor_" .. d.id, "ozdoba", d.id, d.jmeno)
		end
		Sit.zprava("Ozdoba").OnClientEvent:Connect(function(seznam: { Dekorace.Ozdoba })
			lista.seznamOzdob = seznam
			if stav then
				stav.ozdoby = seznam -- cely stav prijde hned po teto zprave a lista se prekresli s nim
			end
		end)
		hrac:GetAttributeChangedSignal("Gemy"):Connect(obnovit)
	end
	-- Ozdoby po stranach: dalsi strana, za posledni zase prvni
	local stranek = math.max(1, math.ceil(#lista.kartyOzdob / lista.kusu))
	local function otocitStranku(cislo: number)
		lista.stranka = cislo
		lista.naStrance = table.move(lista.kartyOzdob, (cislo - 1) * lista.kusu + 1, math.min(cislo * lista.kusu, #lista.kartyOzdob), 1, {})
	end
	otocitStranku(1)
	local dalsiTl: Styl.Tlacitko
	dalsiTl = tlacitko(hlava, "Decor_Next", 616, HLAVA_Y, 72, HLAVA, Styl.MODRA, 19, "Vpravo", 18, -1, function()
		if umisteni then
			zrusitUmisteni()
		end
		otocitStranku(lista.stranka % stranek + 1)
		dalsiTl.napis.Text = `{lista.stranka}/{stranek}`
		obnovit()
	end)
	dalsiTl.napis.Text = `1/{stranek}`
	if dalsiTl.znak then
		dalsiTl.znak.LayoutOrder = 3 -- sipka az za cislem
	end

	-- Ostrovy na mape: tri stejne siroke zalozky
	local ostrovy: { Styl.Tlacitko } = {}
	local sirkaOstrova = (SIRKA_MENU - 2 * OKRAJ_MENU - 8 * (#Config.OSTROVY - 1)) / #Config.OSTROVY
	for i in Config.OSTROVY do
		ostrovy[i] = tlacitko(menu, "Island_" .. i, OKRAJ_MENU + (sirkaOstrova + 8) * (i - 1), KARTA_OD, sirkaOstrova, 40, Styl.MODRA, 17, "Zamek", 20, 1, function()
			uklidit()
			vybrany = i
			umisteni = nil
			odkrytStavbu()
			oznacena = nil
			obnovit()
		end)
	end

	-- Karta vybrane stavby: nahled 150, uprostred 292 (x 178 az 470), vpravo 256 (x 484 az 740)
	local karta = Styl.ram(menu, "Card", 0, 0, SIRKA_MENU, VYSKA_KARTY.roste)
	karta.Visible = false
	local obrazek = Styl.ram(karta, "Preview", OKRAJ_MENU, OKRAJ_MENU, 150, 124, Styl.VNITREK, Styl.ROH)
	kartaNahled = KartaStavby.nahled(obrazek)
	local jmeno = Styl.text(karta, "Title", 178, 14, 184, 28, 22, nil, Enum.TextXAlignment.Left)
	local hvezdy = Styl.ram(karta, "Stars", 366, 14, 104, 28)
	Styl.rada(hvezdy, 2, Enum.HorizontalAlignment.Right)
	for i = 1, math.max(Stavby.NEJVIC_UROVEN, Plodiny.NEJVIC_UROVEN) do
		Styl.znak(hvezdy, "HvezdaNe", 18, i)
	end
	local popis = Styl.text(karta, "Info", 178, 46, 292, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	popis.TextWrapped = true
	popis.TextYAlignment = Enum.TextYAlignment.Top
	local pokladna = Styl.ram(karta, "Storage", 178, 72, 292, 20)
	Obrazky.ikona(pokladna, "Zlato", UDim2.fromOffset(10, 10), 20)
	local draha = Styl.ram(pokladna, "Track", 26, 6, 150, 8, Styl.DRAHA, 4)
	local plneni = Styl.ram(draha, "Fill", 0, 0, 0, 8, Styl.ZLATA, 4)
	local vPokladne = Styl.text(pokladna, "Gold", 184, 0, 108, 20, 15, nil, Enum.TextXAlignment.Right)
	local pruh = OvladaniStavby.pruh(karta, "BuildProgress", 178, 71, 292)
	-- Mista v habitatu: obsazene je tlacitko, ktere mazlicka prestehuje jinam
	local mista: { Frame } = {}
	local mazlicci: { { b: Styl.Tlacitko, portret: Frame } } = {}
	for i = 1, Stavby.kapacita(Stavby.NEJVIC_UROVEN) do
		local x = 178 + (i - 1) * 75
		mista[i] = Styl.ram(karta, "Spot_" .. i, x, 100, 67, 40, Styl.VNITREK, 8)
		local b: Styl.Tlacitko
		b = tlacitko(karta, "Pet_" .. i, x, 100, 67, 40, Styl.MODRA, 16, "Domu", 20, 1, function()
			local id = b.t:GetAttribute("Tvor")
			if typeof(id) == "number" then
				presazuji = id
				oznacena = nil
				obnovit()
			end
		end)
		local portret = Styl.ram(b.obsah, "Portrait", 0, 0, 36, 36)
		portret.LayoutOrder = 0
		mazlicci[i] = { b = b, portret = portret }
	end
	local plodiny: { Frame } = {}
	for i, plodina in Plodiny.SEZNAM do
		plodiny[i] = Styl.ram(karta, "Crop_" .. i, 178 + (i - 1) * 60, 92, 52, 48, Styl.VNITREK, 8)
		Obrazky.ikona(plodiny[i], plodina.id, UDim2.fromOffset(26, 24), 36)
	end
	tlacitko(karta, "Done", 700, OKRAJ_MENU, HLAVA, HLAVA, Styl.KRIZEK, 19, "Krizek", 18, -1, function()
		oznacena = nil
		obnovit()
	end)
	local cenaRust = OvladaniStavby.radek(karta, 484, 58, 256, 22, 19)
	local presun = tlacitko(karta, "Move", 484, 84, 84, 56, Styl.MODRA, 19, nil, nil, 1, function()
		local oz = oznacena
		if oz then
			zacitUmisteni({ typ = oz.typ, presun = oz.id })
		end
	end)
	presun.napis.Text = Texty.PRESUNOUT
	local vylepsit: Styl.Tlacitko
	vylepsit = tlacitko(karta, "Upgrade", 576, 84, 164, 56, Styl.VYLEPSENI, 26, nil, nil, 1, function()
		local oz = oznacena
		if not oz then
			return
		elseif oz.typ == "ozdoba" then
			Sit.zprava("Ozdoba"):FireServer("schovat", oz.id)
			zvuk(0.7)
		elseif lista.proc ~= "" then
			odmitnout(lista.proc)
		elseif vylepsit.t.BackgroundColor3 == Styl.VYPNUTA then
			return -- nejvyssi uroven
		elseif oz.typ == "habitat" then
			Sit.zprava("Habitat"):FireServer(oz.id)
		elseif oz.typ == "zahon" then
			Sit.zprava("Farma"):FireServer(oz.id)
		end
	end)

	-- Mazlicek bez domova: pruh nad listou s jednim tlacitkem
	local bezDomova = Styl.ram(menu, "Homeless", 0, 0, 420, 56, Styl.PANEL, Styl.ROH)
	bezDomova.AnchorPoint = Vector2.new(0.5, 1)
	bezDomova.Position = UDim2.new(0.5, 0, 0, -8)
	bezDomova.Active = true
	bezDomova.Visible = false
	Styl.podlozka(bezDomova)
	Styl.stin(bezDomova)
	Obrazky.ikona(bezDomova, "Domu", UDim2.fromOffset(28, 28), 32)
	local bezDomovaText = Styl.text(bezDomova, "Text", 54, 8, 228, 40, 18, nil, Enum.TextXAlignment.Left)
	tlacitko(bezDomova, "FindHome", 292, 8, 120, 40, Styl.ZELENA, 19, nil, nil, -1, function()
		local id = bezDomova:GetAttribute("Tvor")
		if typeof(id) == "number" then
			presazuji = id
			obnovit()
		end
	end).napis.Text = Texty.STAVBA_UI.najitDomov

	ui = {
		hlava = hlava, zpet = zpetTl, znak = znak, titul = titul, penize = penize, zlato = zlatoText, gemy = gemyText,
		mapa = mapaTl, dalsi = dalsiTl, rada = rada, ostrovy = ostrovy, bezDomova = bezDomova, bezDomovaText = bezDomovaText,
		karta = karta, nahled = obrazek, jmeno = jmeno, hvezdy = hvezdy, popis = popis, pokladna = pokladna, plneni = plneni, vPokladne = vPokladne,
		mista = mista, mazlicci = mazlicci, plodiny = plodiny, presun = presun, vylepsit = vylepsit, cena = cenaRust, pruh = pruh,
	}

	hrac:GetAttributeChangedSignal("Zlato"):Connect(obnovit)
	hrac.CharacterRemoving:Connect(function()
		if gui.Enabled then zavrit() end
	end)
	RunService.PreRender:Connect(pohnoutZvyraznenim)
	RunService:BindToRenderStep("IslandCamera", Enum.RenderPriority.Camera.Value + 1, kamera)
end

return Stavba
