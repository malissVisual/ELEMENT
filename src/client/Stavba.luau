--!strict
-- Kamera sleduje avatara. Pri stavbe se diva shora na vybrany ostrov.
-- Hrac vybere stavbu, klepnutim na ostrov urci misto (pudorys je zeleny nebo cerveny) a potvrdi.
-- Klient odesila jen typ, cislo ostrova a souradnice; o vsem rozhoduje server (Shared.Stavby).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Obrazky = require(script.Parent.Obrazky)
local Config = require(ReplicatedStorage.Shared.Config)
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
type Umisteni = { typ: string, element: string?, presun: number?, x: number?, z: number? }

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local ink = rgb(29, 42, 59)
local list = rgb(30, 144, 103)
local zlata = rgb(255, 201, 88)
local bila = rgb(255, 252, 240)
local modra = rgb(41, 106, 170)
local cervena = rgb(214, 84, 76)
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
local tlStavet: { { t: TextButton, typ: string, element: string? } } = {}
local tlHabitat: TextButton -- dlazdice Habitat v hlavni rade staveb: rozbali vyber zivlu
local tlZpetZivly: TextButton -- sipka z vyberu zivlu zpet na hlavni radu
local vyberZivlu = false -- rada staveb ukazuje ctyri zivly habitatu misto hlavni rady
local tlVolba: { TextButton } = {} -- Presunout, Vylepsit, Hotovo
local tlObyvatele: { TextButton } = {}
local tlUmistit: TextButton
local tlZrusit: TextButton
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
local duch: Part? = nil

local volnaKamera = false -- kameru prave ovlada hrac (vychozi kamera Robloxu)
local prvniPohled = false
local PRVNI_ODDALENI = 32 -- bliz nez driv: hrad je hned u clunu a na telefonu ma byt postava i napisy videt
local smerVolne: Vector3? = nil -- kam se hrac dival, nez kameru prevzala stavba nebo melodie
local NEJVETSI_ODDALENI = 130
local SIRKA_MENU = 700
-- Plocha pro prst (nalez z iPhonu 16, 20. 12.): kdyz je nabidka zmensena (telefon), maji tlacitka
-- na obrazovce aspon 40 px. Pri meritku 1 (PC) zustava vsechno, jak bylo.
local PRST = 40
local NEJVYSSI_RADEK = 56 -- vys uz by se dva radky nabidky nevesly pod sebe
local NEJMENSI_PISMO = 11 -- stitek parcely na telefonu
local tlMenu: { { t: TextButton, vyska: number } } = {} -- tlacitka nabidky a jejich navrzena vyska
local vyskaPrst = 0 -- nejmensi vyska tlacitek nabidky, ktera je prave nastavena
-- Stredy a sirky viditelnych tlacitek nad stavbami v poslednim snimku (px), pro omezeni plochy pro prst
local videtTl: { TextButton } = {}
local videtX: { number } = {}
local videtY: { number } = {}
local videtSirka: { number } = {}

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
	obrys.Color = bila
	obrys.Thickness = 2
	obrys.Transparency = 0.25
	obrys.Parent = t
	return t
end

local function zapnout(t: TextButton, lze: boolean, barva: Color3)
	t.Active = lze
	t.AutoButtonColor = lze
	t.BackgroundColor3 = if lze then barva else ink
	t.TextColor3 = if lze and barva == zlata then ink else bila
end

-- Rozmery karty vybrane stavby a nabidky pod ni podle velikosti obrazovky (viz uzkaKarta)
local function rozlozitKartu()
	local uzka = uzkaKarta
	local sKartou = uzka and karta.Visible
	local pokladna = kartaPlneni.Parent :: Frame
	local sPokladnou = pokladna.Visible
	menu.Size = UDim2.fromOffset(SIRKA_MENU, if sKartou then 98 else 156)
	for _, t in karty do
		t.Visible = not sKartou
	end
	konecStavby.Visible = not sKartou
	if uzka then
		-- Jeden radek: jmeno, hvezdicky, popis a u habitatu pokladna vpravo
		karta.Size = UDim2.fromOffset(SIRKA_MENU, 40)
		kartaPruh.Position = UDim2.fromOffset(8, 6)
		kartaPruh.Size = UDim2.fromOffset(12, 28)
		kartaJmeno.Position = UDim2.fromOffset(30, 8)
		kartaJmeno.Size = UDim2.fromOffset(190, 24)
		kartaHvezdy.Position = UDim2.fromOffset(222, 8)
		kartaHvezdy.Size = UDim2.fromOffset(76, 24)
		kartaHvezdy.TextXAlignment = Enum.TextXAlignment.Left
		kartaPopis.Position = UDim2.fromOffset(306, 8)
		kartaPopis.Size = UDim2.fromOffset(if sPokladnou then 196 else 384, 24)
		pokladna.Position = UDim2.fromOffset(510, 10)
		pokladna.Size = UDim2.fromOffset(180, 20)
	else
		karta.Size = UDim2.fromOffset(430, 84)
		kartaPruh.Position = UDim2.fromOffset(8, 8)
		kartaPruh.Size = UDim2.fromOffset(12, 68)
		kartaJmeno.Position = UDim2.fromOffset(30, 6)
		kartaJmeno.Size = UDim2.fromOffset(250, 24)
		kartaHvezdy.Position = UDim2.fromOffset(300, 6)
		kartaHvezdy.Size = UDim2.fromOffset(118, 24)
		kartaHvezdy.TextXAlignment = Enum.TextXAlignment.Right
		kartaPopis.Position = UDim2.fromOffset(30, 29)
		kartaPopis.Size = UDim2.fromOffset(388, 24)
		pokladna.Position = UDim2.fromOffset(30, 54)
		pokladna.Size = UDim2.fromOffset(388, 20)
	end
end

local function uklidit()
	if nahled then
		nahled:Destroy()
		nahled = nil
	end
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

-- Uroven habitatu, ktery hrac prave stehuje (urcuje velikost). Nova stavba ma uroven 1.
local function urovenUmisteni(s: Stav, u: Umisteni): number
	if u.typ == "habitat" and u.presun then
		local h = najitHabitat(s, u.presun)
		return if h then h.uroven else 1
	end
	return 1
end

local function textDuvodu(duvod: string?): string?
	return if duvod == "breh" then Texty.NEJDE_BREH elseif duvod == "cesta" then Texty.NEJDE_CESTA
		elseif duvod == "zona" then Texty.NEJDE_ZONA elseif duvod == "neporadek" then Texty.NEJDE_NEPORADEK
		elseif duvod == "obsazeno" then Texty.NEJDE_OBSAZENO else nil
end

-- Cena toho, co hrac umistuje (presun je zdarma). nil = uz dalsi postavit nejde.
local function cena(s: Stav, u: Umisteni): number?
	if u.presun then return 0 end
	if u.typ == "zahon" then return Config.BUDOVY.ZAHONY[#s.zahony + 1] end
	if u.typ == "arena" then
		-- Jedna na hrace. Stary profil ji muze mit v zasobe, pak je zdarma.
		return if s.arena then nil elseif s.arenaZdarma then 0 else Config.BUDOVY.ARENA
	end
	if u.typ == "chovna" then
		return if s.chovna then nil elseif s.chovnaZdarma then 0 else Config.BUDOVY.CHOVNA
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
	local c = cena(s, u)
	if not c then return false, nil end
	local ok, duvod = Stavby.lze(s :: any, u.typ, vybrany, u.x, u.z, if u.presun then u.typ else nil, u.presun, urovenUmisteni(s, u))
	if not ok then
		return false, textDuvodu(duvod)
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
		local odkud = Vector3.new(-12, 0, -12)
		table.sort(seznam, function(a: Vector3, b: Vector3): boolean
			return (a - odkud).Magnitude < (b - odkud).Magnitude
		end)
		kandidati = seznam
	end
	-- Nejdriv misto, ktere necha volno pred dvermi areny a chovny (Stavby.volnoPredDvermi), jinak prvni, kam se vejde
	local zalozni: Vector3? = nil
	for _, bod in kandidati :: { Vector3 } do
		if Stavby.lze(s :: any, u.typ, vybrany, bod.X, bod.Z, if u.presun then u.typ else nil, u.presun, urovenUmisteni(s, u)) then
			if Stavby.volnoPredDvermi(s :: any, u.typ, vybrany, bod.X, bod.Z, urovenUmisteni(s, u)) then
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
	if duch then
		duch:Destroy()
		duch = nil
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
		novy.Material = Enum.Material.SmoothPlastic
		novy.Transparency = 0.4
		novy.Parent = workspace
		duch = novy
		dil = novy
	end
	local strana = Stavby.strana(u.typ, urovenUmisteni(s, u))
	dil.Size = Vector3.new(strana, 1.2, strana)
	dil.CFrame = Stavby.svet(zaklad, vybrany, u.x, u.z) * CFrame.new(0, 0.7, 0)
	dil.Color = if lzeZde(s, u) then rgb(90, 220, 120) else rgb(235, 80, 70)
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

local function novaStavbaTlacitko(): TextButton
	local t = tlacitko(gui, "", ink)
	t.ZIndex = 2
	t.TextWrapped = true
	return t
end

local function obnovit()
	if not gui.Enabled then return end
	local zaklad = domov()
	local s = stav
	if not zaklad or not s then return end
	local pocet = Stavby.ostrovu(s.zony)
	local zamceno = vybrany > pocet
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
		local detail = if i > pocet then Texty.ZAMCENY_OSTROV else Texty.pocetHabitatu(staveb)
		t.Text = info.jmeno .. "\n" .. detail
		t.BackgroundColor3 = if i == vybrany then zlata elseif i <= pocet then list else ink
		t.TextColor3 = if i == vybrany then ink else bila
	end
	nakup.Visible = zamceno
	local mamTvora = #s.tvorove > 0
	-- Ostrov se neodemyka tlacitkem: hrac si koupi a uklidi useky zastaveneho mostu (Shared.Mosty).
	-- Tady je jen stav mostu, kupuje se u cedule na moste.
	local uklizeno, useku = Mosty.uklizeno(s.mosty or {}, vybrany)
	nakup.BackgroundColor3 = ink
	nakup.Active = false
	nakup.Text = if vybrany > pocet + 1 then Texty.nejdriv(Config.OSTROVY[vybrany - 1].jmeno)
		elseif not mamTvora then Texty.ZADNY_TVOR else Texty.mostStav(uklizeno, useku)

	local druh = hledanyDruh(s)
	local u = umisteni
	local vybira = druh ~= nil -- hrac vybira habitat pro vejce nebo mazlicka

	-- Zony vybraneho ostrova: na prodej, k uklizeni, nebo hotove
	local neuklizeno, naProdej, uklizeno = false, false, false
	for i, t in tlacitkaZon do
		local zona = indexZony(i)
		local z = stavZony(zona)
		-- Stitek ma jen parcela na prodej. Na vlastni neuklizene by prekryval stitky staveb, prekazky jsou videt samy.
		t.Visible = not zamceno and z == -1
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
		if not p or u then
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
				else Texty.ZAHON
			t.BackgroundColor3 = if jeOznacena then zlata else ink
			t.BackgroundTransparency = if jeOznacena then 0.2 else 0.6
			t.TextColor3 = if jeOznacena then ink else bila
		end
	end

	-- Spodni radek: nabidka staveb, akce s oznacenou stavbou, nebo potvrzeni mista
	local oz = oznacena
	local ozHabitat = if oz and oz.typ == "habitat" then najitHabitat(s, oz.id) else nil
	if oz and ((oz.typ == "habitat" and not ozHabitat) or (oz.typ == "zahon" and not s.zahony[oz.id]) or (oz.typ == "arena" and not s.arena) or (oz.typ == "chovna" and not s.chovna)) then
		oznacena = nil
		oz = nil
	end
	local nabidka = not zamceno and not u and not oz and not presazuji
	-- Rada staveb ma dve podoby: hlavni (Habitat, farma, arena, chovna) a vyber zivlu habitatu.
	-- Pri lihnuti a stehovani jde jen o habitat, proto je vyber zivlu videt rovnou a bez sipky zpet.
	local zivly = vyberZivlu or druh ~= nil
	tlHabitat.Visible = nabidka and not zivly
	if tlHabitat.Visible then
		local c = Stavby.cenaHabitatu(#s.habitaty)
		local nektery = #s.tvorove > 0
		for _, element in Stavby.ELEMENTY do
			nektery = nektery or pasujeNaVejce(s, element)
		end
		tlHabitat.Text = Texty.cenaStavby(Texty.HABITAT, c)
		zapnout(tlHabitat, mam >= c and uklizeno and nektery, barvaHabitatu)
	end
	tlZpetZivly.Visible = nabidka and zivly and druh == nil
	for _, zaznam in tlStavet do
		local t = zaznam.t
		t.Visible = nabidka and (zaznam.element ~= nil) == zivly
		if not t.Visible then continue end
		local novy: Umisteni = { typ = zaznam.typ, element = zaznam.element }
		local c = cena(s, novy)
		-- Ve vyberu zivlu staci jmeno zivlu: ze jde o habitat, rika rada nad tlacitky (kratky text je na telefonu citelny)
		local jmeno = if zaznam.element then Druhy.JMENA_ELEMENTU[zaznam.element :: Druhy.Element]
			elseif zaznam.typ == "arena" then Texty.ARENA elseif zaznam.typ == "chovna" then Texty.CHOVNA else Texty.ZAHON
		-- Hrac bez mazlicka stavi jen habitat pro sve vejce: jiny zivel nesmi vypadat jako "Free" a mlcet
		local bezVejce = zaznam.element ~= nil and #s.tvorove == 0 and not pasujeNaVejce(s, zaznam.element)
		t.Text = if bezVejce then Texty.zivelBezVejce(jmeno)
			elseif c then Texty.cenaStavby(jmeno, c)
			else `{jmeno}\n{if zaznam.typ == "arena" or zaznam.typ == "chovna" then Texty.ARENA_STOJI else Texty.VYLEPSENI_MAX}`
		local lze = c ~= nil and mam >= c and uklizeno and (zaznam.typ == "habitat" or not chybiNaVejce(s, c))
		if bezVejce then
			lze = false
		end
		-- Pri lihnuti zvyraznime habitat zivlu, ktery vejce potrebuje
		local hodiSe = druh ~= nil and zaznam.element ~= nil and Stavby.muzeBydlet(druh, zaznam.element)
		zapnout(t, lze, if hodiSe then zlata elseif zaznam.element then (Druhy.BARVY_ELEMENTU[zaznam.element :: Druhy.Element] :: Color3)
			elseif zaznam.typ == "arena" then barvaAreny elseif zaznam.typ == "chovna" then barvaChovny else list)
		if lze and zaznam.element and not hodiSe then
			t.TextColor3 = if zaznam.element == "Vzduch" then ink else bila
		end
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
		vylepsit.Visible = ozHabitat ~= nil or ozFarma ~= nil
		-- Farma nema vedle sebe tlacitka mazlicku, proto je Upgrade sirsi a s vetsim pismem (citelne i na telefonu)
		vylepsit.Size = UDim2.new(0, if ozFarma then 300 else 190, 0, vylepsit.Size.Y.Offset)
		vylepsit.Position = UDim2.fromOffset(if ozFarma then 261 else 206, 64)
		vylepsit.TextSize = if ozFarma then 17 else 14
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
	tlUmistit.Visible = u ~= nil
	tlZrusit.Visible = u ~= nil or presazuji ~= nil
	local duvod: string? = nil
	if u then
		local lze, proc = lzeZde(s, u)
		duvod = proc
		tlUmistit.Text = if u.presun then Texty.PRESUNOUT_SEM else Texty.STAVBA_ZDE
		zapnout(tlUmistit, lze, list)
		ukazatDucha(s, u)
	else
		zrusitDucha()
	end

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
	rada.Text = if zamceno then (if vybrany == pocet + 1 then Texty.radaMost(Config.OSTROVY[vybrany].jmeno) else Texty.ZAMCENO)
		elseif u then (duvod or (if u.x and u.z then Texty.STAVBA_MISTO else Texty.STAVBA_PLNO))
		elseif presazuji then (if volnyCil then Texty.PRESADIT else Texty.chybiHabitat(zivel, druhyZivel))
		elseif lihnuti then (if volnyCil then Texty.umistitDo(zivel, druhyZivel) else Texty.chybiHabitat(zivel, druhyZivel))
		elseif volba then (if oz and oz.typ == "arena" then Texty.STAVBA_ARENA elseif oz and oz.typ == "chovna" then Texty.STAVBA_CHOVNA else Texty.STAVBA_KARTA)
		elseif nabidka and vyberZivlu then (if #s.tvorove == 0 and zivelVejce(s) then Texty.stavbaZivelVejce(zivelVejce(s) :: string) else Texty.STAVBA_ZIVEL)
		elseif not uklizeno and naProdej then Texty.STAVBA_KOUPIT
		elseif neuklizeno then Texty.STAVBA_NEPORADEK
		else Texty.STAVBA_VYBER
end

local function zavrit()
	uklidit()
	zrusitDucha()
	umisteni = nil
	oznacena = nil
	presazuji = nil
	lihnuti = false
	vyberZivlu = false
	gui.Enabled = false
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
	vyberZivlu = false -- po umisteni nebo zruseni se rada staveb vrati do hlavni podoby
	if u.presun then
		if u.typ == "habitat" then
			local h = najitHabitat(s, u.presun)
			if h then u.x, u.z = h.x, h.z end
		elseif u.typ == "arena" then
			local a = s.arena
			if a then u.x, u.z = a.x, a.z end
		elseif u.typ == "chovna" then
			local ch = s.chovna
			if ch then u.x, u.z = ch.x, ch.z end
		else
			local m = s.zahony[u.presun]
			if m then u.x, u.z = m.x, m.z end
		end
	else
		u.x, u.z = najitMisto(s, u)
	end
	umisteni = u
	oznacena = nil
	obnovit()
end

-- Klepnuti nebo pohyb mysi nad ostrovem: nahled se presune na to misto
local function ukazatNa(pozice: Vector3)
	local u = umisteni
	local s = stav
	local zaklad = domov()
	local cam = workspace.CurrentCamera
	if not u or not s or not zaklad or not cam then return end
	local paprsek = cam:ScreenPointToRay(pozice.X, pozice.Y)
	local stred = Pozemky.stred(zaklad, vybrany)
	if math.abs(paprsek.Direction.Y) < 1e-4 then return end
	local t = (stred.Position.Y - paprsek.Origin.Y) / paprsek.Direction.Y
	if t <= 0 then return end
	local mistni = stred:PointToObjectSpace(paprsek.Origin + paprsek.Direction * t)
	local x, z = math.round(mistni.X), math.round(mistni.Z)
	if x ~= u.x or z ~= u.z then
		u.x, u.z = x, z
		obnovit()
	end
end

function Stavba.otevrit(vejce: boolean, ktera: number?)
	local stred = domov()
	local s = stav
	if not stred or not s then return end
	lihnuti = vejce
	lihen = ktera or 1
	vyberZivlu = false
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
		for i = 1, Stavby.ostrovu(s.zony) do
			local vzdalenost = (Pozemky.stred(stred, i).Position - misto).Magnitude
			if vzdalenost < nejbliz then
				vybrany = i
				nejbliz = vzdalenost
			end
		end
	end
	hud.Enabled = false
	gui.Enabled = true
	-- Na telefonu lezel joystick a tlacitko skoku pres kraje nabidky (nalez z iPhonu 16, 20. 12.).
	-- Pri stavbe se shora jen klepe, postava se nevodi, takze dotykove ovladani tu neni potreba.
	GuiService.TouchControlsEnabled = false
	ContextActionService:BindActionAtPriority("IslandBuild", function(_, stavVstupu, vstup)
		if stavVstupu == Enum.UserInputState.Begin and (vstup.KeyCode == Enum.KeyCode.Q or vstup.KeyCode == Enum.KeyCode.ButtonB) then
			zavrit()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.Q, Enum.KeyCode.ButtonB)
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

-- Novy stav ze serveru (posila ho Hud)
function Stavba.stav(novy: Stav)
	stav = novy
	stavPrijat = os.clock()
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

local function kamera(dt: number?)
	local cam = workspace.CurrentCamera
	local zaklad = domov()
	if not cam or not zaklad then return end
	local okno = cam.ViewportSize
	local pomer = math.max(0.1, okno.X / math.max(okno.Y, 1))
	local cil: Vector3
	local odkud: Vector3
	if gui.Enabled then
		hrac:Move(Vector3.zero, false)
		local stred = Pozemky.stred(zaklad, vybrany)
		-- Ostrov je videt cely nad spodni nabidkou: kamera je vys a miri kus pred hrad
		-- (Cisla jsou pro ostrov ze sveta 1, s vetsim ostrovem kamera stoupa stejnym meritkem.)
		local vyska = math.max(158, 124 / pomer) * Obrys.MERITKO
		cil = (stred * CFrame.new(0, 0, -24 * Obrys.MERITKO)).Position
		-- Vybrana stavba pod kartou: kamera se posune po ostrove k ni (na obrazovce stavba vyjede nahoru)
		cil += zaklad:VectorToWorldSpace(Vector3.new(0, 0, -posunKamery))
		odkud = cil + zaklad:VectorToWorldSpace(Vector3.new(0, vyska, -0.20 * vyska))
	elseif hrac:GetAttribute("VPristavu") == true and hrajuPisen() then
		-- Pri spolecne melodii kamera drzi vsechny desky i spoluhrace
		cil = Molo.STRED:PointToWorldSpace(Molo.STRED_DESEK + Vector3.new(0, 0, 9))
		odkud = cil + Vector3.new(0, 54, -37)
	else
		-- Prani autora (19. 12.): pri chuzi je kamera volna. Otaceni a priblizeni ridi hrac
		-- vychozim ovladanim Robloxu (mys, dotyk, ovladac). Pevny pohled zustava jen pri stavbe a melodii.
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
		return
	end
	if volnaKamera then
		smerVolne = cam.CFrame.LookVector
	end
	volnaKamera = false
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 54
	cam.CFrame = CFrame.lookAt(odkud, cil)
	cam.Focus = CFrame.new(cil)
	if not gui.Enabled then return end
	meritkoMenu.Scale = math.clamp(math.min((okno.X - 20) / SIRKA_MENU, okno.Y / 520), 0.1, 1)
	-- Na zmensene nabidce jsou tlacitka vyssi, at maji na obrazovce aspon 40 px
	local zmenseno = meritkoMenu.Scale < 0.999
	if zmenseno ~= uzkaKarta then
		uzkaKarta = zmenseno
		rozlozitKartu()
	end
	-- Stitek vybrane stavby ma zustat cely nad kartou. Kdyz by lezel pod ni, kamera k nemu plynule dojede.
	local chciPosun = 0
	local vybrana = oznacena
	if vybrana and karta.Visible then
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
		for _, zaznam in tlMenu do
			zaznam.t.Size = UDim2.new(zaznam.t.Size.X, UDim.new(0, math.max(zaznam.vyska, nejmene)))
		end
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
		t.TextSize = math.clamp(sirka * 0.2, 9, 20)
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
	local zamknuto = false -- po klepnuti nahled uz nenasleduje mys, dokud hrac neklepne jinam
	-- Nad nabidkou nahled za mysi ani za prstem nejde: cestou k tlacitku Build here by ujel z mista,
	-- ktere mu hra sama nasla, pod nabidku a tlacitko by zhaslo (nalez z 20. 12. u areny). Totez delalo
	-- klepnuti na zhasnute Build here: propadlo na plochu a nahled skocil pod nabidku (nalez z iPhonu 16).
	-- Poloha vstupu i AbsolutePosition jsou ve stejnych souradnicich (od okraje pod horni listou).
	local function nadNabidkou(pozice: Vector3): boolean
		local roh, velikost = menu.AbsolutePosition, menu.AbsoluteSize
		return pozice.X >= roh.X and pozice.X <= roh.X + velikost.X and pozice.Y >= roh.Y
	end
	plocha.InputBegan:Connect(function(vstup: InputObject)
		if vstup.UserInputType == Enum.UserInputType.MouseButton1 or vstup.UserInputType == Enum.UserInputType.Touch then
			if nadNabidkou(vstup.Position) then
				return
			end
			zamknuto = true
			ukazatNa(vstup.Position)
		end
	end)
	plocha.InputChanged:Connect(function(vstup: InputObject)
		if vstup.UserInputType == Enum.UserInputType.MouseMovement and not zamknuto then
			if nadNabidkou(vstup.Position) then
				return
			end
			ukazatNa(vstup.Position)
		end
	end)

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
	menu.BackgroundColor3 = ink
	menu.ZIndex = 3
	menu.Active = true -- klepnuti do nabidky mimo tlacitka (nebo na zhasnute) nema propadnout na ostrov pod ni
	menu.Parent = gui
	meritkoMenu = Instance.new("UIScale", menu)
	Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 18)
	local okrajMenu = Instance.new("UIStroke", menu)
	okrajMenu.Thickness = 3
	okrajMenu.Color = modra
	rada = Instance.new("TextLabel")
	rada.Name = "Hint"
	rada.Size = UDim2.new(1, -16, 0, 30)
	rada.Position = UDim2.fromOffset(8, 3)
	rada.BackgroundTransparency = 1
	rada.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	rada.TextSize = 17
	rada.TextColor3 = bila
	rada.ZIndex = 4
	rada.Parent = menu

	local function vMenu(jmeno: string, napis: string, barva: Color3, x: number, y: number, sirka: number, vyska: number): TextButton
		local t = tlacitko(menu, napis, barva)
		t.Name = jmeno
		t.Size = UDim2.fromOffset(sirka, vyska)
		t.Position = UDim2.fromOffset(x, y)
		t.TextSize = 16
		t.ZIndex = 4
		table.insert(tlMenu, { t = t, vyska = vyska })
		return t
	end

	-- Karta oznacene stavby: jmeno, uroven, obyvatele, vydelek a pokladna
	karta = Instance.new("Frame")
	karta.Name = "Card"
	karta.AnchorPoint = Vector2.new(0.5, 1)
	karta.Position = UDim2.new(0.5, 0, 0, -8)
	karta.Size = UDim2.fromOffset(430, 84)
	karta.BackgroundColor3 = ink
	karta.Visible = false
	karta.ZIndex = 3
	karta.Parent = menu
	Instance.new("UICorner", karta).CornerRadius = UDim.new(0, 14)
	local okrajKarty = Instance.new("UIStroke", karta)
	okrajKarty.Color = bila
	okrajKarty.Thickness = 2
	okrajKarty.Transparency = 0.4
	kartaPruh = Instance.new("Frame")
	kartaPruh.Name = "Element"
	kartaPruh.Position = UDim2.fromOffset(8, 8)
	kartaPruh.Size = UDim2.fromOffset(12, 68)
	kartaPruh.BorderSizePixel = 0
	kartaPruh.ZIndex = 4
	kartaPruh.Parent = karta
	Instance.new("UICorner", kartaPruh).CornerRadius = UDim.new(0, 6)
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
	kartaZlato.TextSize = 14
	kartaZlato.TextColor3 = bila
	kartaZlato.ZIndex = 6
	kartaZlato.Parent = pokladna
	local obrysZlata = Instance.new("UIStroke", kartaZlato)
	obrysZlata.Color = ink
	obrysZlata.Thickness = 1.5

	-- Rada staveb. Sedm tlacitek vedle sebe melo na telefonu necitelny text (nalez z 20. 12.), proto ma
	-- hlavni rada ctyri siroke dlazdice: Habitat (rozbali vyber zivlu), farma, arena a chovna.
	-- Vyber zivlu je druha podoba teze rady: sipka zpet a ctyri zivly. O tom, ktera je videt, rozhoduje obnovit().
	local function dlazdice(jmeno: string, ikona: string?, x: number, sirka: number, typ: string, element: string?): TextButton
		local t = vMenu(jmeno, "", list, x, 64, sirka, 52)
		t.TextSize = 17
		if ikona then
			Obrazky.vedle(t, ikona, 34)
		end
		t.Activated:Connect(function()
			if t.Active then
				zamknuto = false
				zacitUmisteni({ typ = typ, element = element })
			end
		end)
		table.insert(tlStavet, { t = t, typ = typ, element = element })
		return t
	end
	-- Sirky podle delky nazvu (soucet 4 dily): Breeding Den je nejdelsi, at ma stejne velke pismo jako ostatni
	local hlavni = {
		{ typ = "zahon", jmeno = "Farm", ikona = "Farma", dilu = 1.0 },
		{ typ = "arena", jmeno = "Arena", ikona = "Arena", dilu = 0.9 },
		{ typ = "chovna", jmeno = "Den", ikona = "Chovna", dilu = 1.2 },
	}
	local dil = (SIRKA_MENU - 12) / 4
	local DILU_HABITAT = 0.9
	tlHabitat = vMenu("Build_Habitat", "", barvaHabitatu, 6 + dil * DILU_HABITAT / 2, 64, dil * DILU_HABITAT - 8, 52)
	tlHabitat.TextSize = 17
	-- Obrazek dlazdice Habitat: ctyri zivly ve ctverci 2 x 2
	local ctverec = Obrazky.vedle(tlHabitat, "Ohen", 34)
	ctverec:ClearAllChildren()
	for i, element in Stavby.ELEMENTY do
		Obrazky.ikona(ctverec, element, UDim2.fromScale(0.25 + 0.5 * ((i - 1) % 2), 0.25 + 0.5 * math.floor((i - 1) / 2)), 16)
	end
	tlHabitat.Activated:Connect(function()
		if tlHabitat.Active then
			vyberZivlu = true
			obnovit()
		end
	end)
	local zleva = 6 + dil * DILU_HABITAT
	for _, polozka in hlavni do
		dlazdice("Build_" .. polozka.jmeno, polozka.ikona, zleva + dil * polozka.dilu / 2, dil * polozka.dilu - 8, polozka.typ, nil)
		zleva += dil * polozka.dilu
	end
	local ZPET = 72 -- sirka mista pro sipku zpet: i na telefonu ma tlacitko pres 40 px
	tlZpetZivly = vMenu("Build_Elements_Back", Texty.ZPET_NA_STAVBY, ink, 6 + ZPET / 2, 64, ZPET - 8, 52)
	tlZpetZivly.TextSize = 26
	tlZpetZivly.Activated:Connect(function()
		vyberZivlu = false
		obnovit()
	end)
	local dilZivlu = (SIRKA_MENU - 12 - ZPET) / #Stavby.ELEMENTY
	for i, element in Stavby.ELEMENTY do
		dlazdice("Build_" .. element, element, 6 + ZPET + dilZivlu * (i - 0.5), dilZivlu - 8, "habitat", element)
	end

	-- Akce s oznacenou stavbou
	local presunout = vMenu("Move", Texty.PRESUNOUT, modra, 56, 64, 96, 52)
	presunout.Activated:Connect(function()
		local oz = oznacena
		if oz then
			zamknuto = true -- stavba zustane na miste, dokud hrac neklepne jinam
			zacitUmisteni({ typ = oz.typ, presun = oz.id })
		end
	end)
	local vylepsit = vMenu("Upgrade", "", list, 206, 64, 190, 52)
	vylepsit.TextWrapped = true
	vylepsit.TextSize = 14
	vylepsit.Activated:Connect(function()
		local oz = oznacena
		if vylepsit.Active and oz and oz.typ == "habitat" then
			Sit.zprava("Habitat"):FireServer(oz.id)
		elseif vylepsit.Active and oz and oz.typ == "zahon" then
			Sit.zprava("Farma"):FireServer(oz.id)
		end
	end)
	local hotovo = vMenu("Done", Texty.HOTOVO, ink, SIRKA_MENU - 46, 64, 80, 52)
	hotovo.Activated:Connect(function()
		oznacena = nil
		obnovit()
	end)
	tlVolba = { presunout, vylepsit, hotovo }
	for i = 1, 4 do
		local t = vMenu("Pet_" .. i, "", rgb(124, 92, 170), 343 + (i - 1) * 78, 64, 72, 52)
		t.TextSize = 13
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

	-- Potvrzeni mista
	tlUmistit = vMenu("Place", Texty.STAVBA_ZDE, list, SIRKA_MENU / 2 - 90, 64, 190, 52)
	tlUmistit.TextSize = 19
	tlUmistit.Activated:Connect(function()
		local u = umisteni
		local s = stav
		if not tlUmistit.Active or not u or not s or not lzeZde(s, u) then return end
		if u.presun then
			Sit.zprava("Presunout"):FireServer(u.typ, u.presun, vybrany, u.x, u.z)
		else
			Sit.zprava("Postavit"):FireServer(u.typ, u.element, vybrany, u.x, u.z)
		end
		umisteni = nil
		obnovit()
	end)
	tlZrusit = vMenu("Cancel", Texty.ZRUSIT, cervena, SIRKA_MENU / 2 + 80, 64, 130, 52)
	tlZrusit.Activated:Connect(function()
		umisteni = nil
		presazuji = nil
		obnovit()
	end)

	-- Ostrovy a navrat
	for i, info in Config.OSTROVY do
		local sirka = (SIRKA_MENU - 130) / #Config.OSTROVY
		local t = vMenu("Island_" .. i, info.jmeno, list, 6 + sirka * (i - 0.5), 124, sirka - 12, 50)
		t.Activated:Connect(function()
			uklidit()
			vybrany = i
			umisteni = nil
			oznacena = nil
			obnovit()
		end)
		karty[i] = t
	end
	local konec = vMenu("Back", Texty.ZPET, modra, SIRKA_MENU - 62, 124, 106, 50)
	konec.TextSize = 18
	konec.Activated:Connect(zavrit)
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
	RunService:BindToRenderStep("IslandCamera", Enum.RenderPriority.Camera.Value + 1, kamera)
end

return Stavba
