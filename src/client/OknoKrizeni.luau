--!strict
-- Okno Breed: dvorek chovny (stejny model jako na ostrove). Rodice na nem stoji proti sobe, po vyberu obou
-- mezi nimi stoupaji srdicka a v hnizde se klepe tajemne vejce. Pod nim jsou mazlicci na vyber (vybrani maji
-- cislo 1 a 2), vpravo sloupec: co muze vyjit, cena a hlavni tlacitko. Co hrac jeste nema, je jen silueta.
-- Behem cekani je na miste tlacitka pruh s casem. Bez chovny je tu jeji ruina.
-- O krizeni, case i vysledku rozhoduje server, okno jen posila zpravy Krizit a VyzvednoutVejce.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Chovna = require(ReplicatedStorage.Shared.Chovna)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Ruiny = require(ReplicatedStorage.Shared.Ruiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local OknoKrizeni = {}

type Tvor = { id: number, druh: string, level: number }
export type Stav = {
	chovna: unknown,
	chovnaZdarma: boolean?,
	krizeni: { a: number, b: number, zbyva: number, cas: number, druh: string? }?,
	tvorove: { Tvor },
	objevene: { [string]: boolean }?,
}
export type Sluzby = {
	stav: () -> Stav?,
	zbyva: () -> number, -- sekundy do konce krizeni prave ted (i zlomky)
	zlato: () -> number,
	volneHnizdo: () -> boolean,
	muzeVejce: (druh: Druhy.Druh) -> boolean,
	stavetChovnu: () -> (),
	stavet: (zivel: string) -> (), -- otevre Build rovnou s habitatem tohoto zivlu
	hnizda: () -> (), -- otevre okno Nests
}

type Karta = {
	b: TextButton, obtah: UIStroke, portret: Frame, popis: TextLabel, cislo: Frame, cisloText: TextLabel,
	zivel1: Frame, zivel2: Frame, clona: Frame, nove: Frame, tvor: number, mlade: boolean,
}
type Dite = { f: Frame, dlazdice: Frame, portret: Frame, procenta: TextLabel, jmeno: TextLabel, vzacnost: TextLabel }
type Postava = { h: Scenka.Herec?, klic: string, prisla: number, x: number }
type Jmenovka = { ram: Frame, jmeno: TextLabel, zivel1: Frame, zivel2: Frame }

local hex = Color3.fromHex
local BILA = Color3.new(1, 1, 1)
local STIN = Color3.fromRGB(10, 16, 30) -- silueta neobjeveneho druhu jako v knize sbirky
local FOV = 19
local MISKA = 0.62 -- hnizdo na dvorku je v okne mensi: zblizka by zabralo pulku sceny a zakrylo vejce
local HNIZDO = Chovna.VEJCE.Position * Vector3.new(1, MISKA, 1)
local DILY_HNIZDA: { [string]: boolean } = { NestBase = true, NestStraw = true, NestRim = true }
local SRDCI = 6

-- Rozvrzeni v bodech navrhu. Vlevo jeviste a pod nim karty, vpravo sloupec s vysledkem a tlacitkem.
local LEVY, HORE, DOLE = 8, 36, 392
local W, H = 512, 224 -- jeviste
local SIROKE = 744 -- jeviste a zprava pres cele okno, dokud chovna nestoji
local KARTY_Y, KARTY_H = 272, 120
local KARTA_W, ROZTEC, NAJEDNOU = 77, 87, 6 -- karet vedle sebe bez posouvani
local PRAVY_X, PRAVY_W = 532, 220
local DETI_Y, DETI_H = 60, 232

function OknoKrizeni.postavit(sluzby: Sluzby): () -> ()
	local okno = Okna.nove("Krizeni", "Breed", "Krizeni", Texty.OKNO_KRIZENI, 176)
	local panel, prst = okno.panel, okno.prst
	local penize = Styl.cip(panel, "Gold", 574, -16, 122, 40, Styl.VNITREK, "Zlato", 19)
	local penizeRam = penize.Parent :: Frame

	-- Jeviste: dvorek pred chovnou
	local jeviste = Styl.ram(panel, "Den", LEVY, HORE, W, H, nil)
	Styl.vyrez(jeviste)
	Zivly.jeviste(jeviste, "Vzduch", Styl.ROH)
	local pohled, kamera = Scenka.pohled(jeviste, FOV)
	pohled.ZIndex = 1
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 4.6, -28), Vector3.new(0, 2.95, -4.4))
	local ohnisko = H / 2 / math.tan(math.rad(FOV / 2))
	-- Bod sceny -> body navrhu v jevisti (na nej se vesi otaznik a srdicka)
	local function naPlatno(p: Vector3): (number, number)
		local m = kamera.CFrame:PointToObjectSpace(p)
		return W / 2 + m.X / -m.Z * ohnisko, H / 2 - m.Y / -m.Z * ohnisko
	end

	-- Chovna i ruina maji pres sto dilu, proto vzniknou az pri prvnim otevreni
	local chovna: Model? = nil
	local ruina: Model? = nil
	local krajinaHotova = false
	local function krajina(stoji: boolean)
		if not krajinaHotova then
			krajinaHotova = true
			Scenka.kvadr(pohled, "Grass", 0, -0.5, 4, 70, 1, 40, hex("63B84C"))
			Scenka.kvadr(pohled, "Hill", -14, 1.2, 19, 22, 3.6, 6, hex("4C9E3C"))
			Scenka.kvadr(pohled, "Hill", 15, 0.8, 18, 18, 2.8, 6, hex("57AA45"))
			for i, x in { -14.4, -11.6, 11.8, 14.6 } do
				local z = if i % 2 == 0 then 3 else 7
				Scenka.kvadr(pohled, "Trunk", x, 1.2, z, 0.8, 2.4, 0.8, hex("7A5236"))
				Scenka.kvadr(pohled, "Crown", x, 3.2, z, 3, 2.2, 3, if i % 2 == 0 then hex("3F8F4A") else hex("5FB548"))
				Scenka.kvadr(pohled, "Crown", x, 4.8, z, 1.8, 1.2, 1.8, hex("6CC453"))
			end
		end
		-- Plutek a lucerna vpredu by staly mezi kamerou a mazlicky
		local function bezPlutku(m: Model): Model
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d.Position.Z < -8 then
					d:Destroy()
				end
			end
			return m
		end
		if stoji and not chovna then
			local nova = bezPlutku(Chovna.postavit(pohled, CFrame.identity))
			local zem = Vector3.new(HNIZDO.X, 0, HNIZDO.Z)
			for _, d in nova:GetDescendants() do
				if not d:IsA("BasePart") then
					continue
				elseif DILY_HNIZDA[d.Name] then
					d.Size *= MISKA
					d.Position = zem + (d.Position - zem) * MISKA
				elseif d.Name == "Window" then
					-- Neon je v ViewportFrame jen bily flek, teple svetlo v okne udela obycejna barva
					d.Material = Enum.Material.SmoothPlastic
					d.Color = hex("E0A850")
				end
			end
			chovna = nova
		elseif not stoji and not ruina then
			ruina = bezPlutku(Ruiny.postavit(pohled, CFrame.identity, "chovna"))
		end
		if chovna then
			chovna.Parent = if stoji then pohled else nil
		end
		if ruina then
			ruina.Parent = if stoji then nil else pohled
		end
	end

	-- Svetylka, ktera krouzi kolem hotoveho vejce
	local jiskry: { Part } = {}
	for i = 1, 6 do
		local p = Scenka.kvadr(pohled, "Sparkle", 0, -60, 0, 0.26, 0.26, 0.26, if i % 2 == 0 then hex("FFF1B0") else hex("FFB6D2"))
		p.Material = Enum.Material.Neon
		jiskry[i] = p
	end

	local srdce: { Frame } = {}
	for i = 1, SRDCI do
		local f = Obrazky.ikona(jeviste, "Krizeni", UDim2.new(), 20 + i % 3 * 6)
		f.Name = "Heart"
		f.ZIndex = 2
		f.Visible = false
		srdce[i] = f
	end
	local otaznik = Styl.text(jeviste, "Secret", 0, 0, 50, 50, 42)
	Styl.obrys(otaznik, 2)
	otaznik.AnchorPoint = Vector2.new(0.5, 0.5)
	otaznik.ZIndex = 3
	otaznik.Text = "?"

	-- Jmenovky pod rodici
	local function jmenovka(jmenoRamu: string, x: number): Jmenovka
		local f = Styl.ram(jeviste, jmenoRamu, x, H - 40, 158, 28, Styl.DRAHA, 8)
		f.BackgroundTransparency = 0.15
		f.ZIndex = 4
		Styl.rada(f, 5)
		local zivel1, zivel2 = Styl.znak(f, "Ohen", 20, 1), Styl.znak(f, "Voda", 20, 2)
		return { ram = f, jmeno = Styl.volnyText(f, "Name", 28, 16, nil, 3), zivel1 = zivel1, zivel2 = zivel2 }
	end
	local jmenovky = { jmenovka("ParentA", 28), jmenovka("ParentB", W - 186) }
	local zablesk = Styl.ram(jeviste, "Flash", 0, 0, W, H, BILA) -- bez desky: ta by se nerozplynula (Styl.deska)
	zablesk.BackgroundTransparency = 1
	zablesk.ZIndex = 6

	-- Dole vlevo: mazlicci na vyber. Seznam je o 3 body vetsi nez karty, aby neorizl okraj vybrane.
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "Pets"
	seznam.Position = UDim2.fromOffset(LEVY - 3, KARTY_Y - 3)
	seznam.Size = UDim2.fromOffset(W + 6, KARTY_H + 6)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 5
	seznam.ScrollBarImageColor3 = Styl.TLUMENA
	seznam.ScrollingDirection = Enum.ScrollingDirection.X
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = panel
	-- Na stejnem miste: co se deje behem cekani, proc (ne)jde vyzvednout vejce, prazdna sbirka a ruina
	local zprava = Styl.ram(panel, "Message", LEVY, KARTY_Y, W, KARTY_H, Styl.KARTA, Styl.ROH)
	local zpravaObr = Obrazky.misto(zprava, UDim2.fromOffset(60, 60), 80)
	local zpravaTitul = Styl.text(zprava, "Title", 116, 24, W - 128, 30, 22, nil, Enum.TextXAlignment.Left)
	local zpravaText = Styl.text(zprava, "Info", 116, 58, W - 128, 42, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	zpravaText.TextYAlignment = Enum.TextYAlignment.Top
	zpravaText.TextWrapped = true

	-- Vpravo: co muze z dvojice vyjit (nejvys ctyri druhy, radky vyplni celou vysku)
	local detiNadpis = Styl.text(panel, "ChancesTitle", PRAVY_X, HORE, PRAVY_W, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local prazdneDeti = Styl.ram(panel, "NoChances", PRAVY_X, DETI_Y, PRAVY_W, DETI_H, Styl.VNITREK, Styl.ROH)
	local neznamo = Styl.text(prazdneDeti, "Unknown", 0, DETI_H / 2 - 40, PRAVY_W, 80, 64, Styl.TLUMENA)
	neznamo.Text = "?"
	-- Dokud dvojice neni vybrana, je tu misto sanci navod: dve mista, vybrane ma fajfku, a co udelat ted
	local navod = Styl.ram(prazdneDeti, "Guide", 0, 60, PRAVY_W, 136)
	Obrazky.ikona(navod, "Krizeni", UDim2.fromOffset(PRAVY_W / 2, 36), 32)
	local mista: { { cislo: TextLabel, fajfka: Frame } } = {}
	for i = 1, 2 do
		local f = Styl.ram(navod, "Slot" .. i, if i == 1 then 18 else PRAVY_W - 90, 0, 72, 72, Styl.KARTA, Styl.ROH)
		local cislo = Styl.text(f, "Number", 0, 16, 72, 40, 26, Styl.TLUMENA)
		cislo.Text = tostring(i)
		mista[i] = { cislo = cislo, fajfka = Obrazky.ikona(f, "Fajfka", UDim2.fromOffset(36, 36), 44) }
	end
	local navodText = Styl.text(navod, "Todo", 12, 88, PRAVY_W - 24, 48, 20)
	navodText.TextWrapped = true
	local dilky: { Dite } = {}
	for i = 1, 4 do
		local f = Styl.ram(panel, "Chance" .. i, PRAVY_X, DETI_Y, PRAVY_W, 52, Styl.KARTA, Styl.ROH)
		local dlazdice = Styl.ram(f, "Tile", 4, 4, 44, 44, Styl.DRAHA, 8)
		dilky[i] = {
			f = f, dlazdice = dlazdice, portret = Obrazky.misto(dlazdice, UDim2.fromScale(0.5, 0.5), 44),
			procenta = Styl.text(f, "Percent", PRAVY_W - 60, 13, 50, 26, 19, nil, Enum.TextXAlignment.Right),
			jmeno = Styl.text(f, "Name", 58, 5, 100, 22, 18, nil, Enum.TextXAlignment.Left),
			vzacnost = Styl.text(f, "Rarity", 58, 27, 100, 19, 15, nil, Enum.TextXAlignment.Left),
		}
	end

	-- Vpravo dole: proc to (ne)jde a cena, pod tim hlavni tlacitko nebo pruh cekani
	local rada = Styl.text(panel, "Hint", PRAVY_X, 302, 146, 24, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local cenaRam = Styl.ram(panel, "Price", PRAVY_X + 150, 302, PRAVY_W - 150, 24)
	Styl.rada(cenaRam, 5, Enum.HorizontalAlignment.Right)
	Styl.znak(cenaRam, "Zlato", 22, 1)
	local cena = Styl.volnyText(cenaRam, "Value", 24, 19, nil, 2)
	cena.Text = Styl.sCarkami(Boj.CENA_KRIZENI)
	local akce = Styl.tlacitko(panel, "Action", PRAVY_X, DOLE - 56, PRAVY_W, 56, Styl.ZELENA, 26)
	Styl.nastred(akce.t)
	local akceMisto = akce.t.Position
	local pruh = Styl.ram(panel, "Progress", PRAVY_X, DOLE - 56, PRAVY_W, 56, Styl.DRAHA, Styl.ROH)
	local vypln = Styl.ram(pruh, "Fill", 0, 0, 0, 56, Styl.ZALOZKA, Styl.ROH)
	local casRada = Styl.ram(pruh, "Row", 0, 0, PRAVY_W, 56)
	casRada.ZIndex = 2
	Styl.rada(casRada, 8)
	Styl.znak(casRada, "Cas", 28, 1)
	local cas = Styl.volnyText(casRada, "Time", 56, 26, nil, 2)

	local rezim = "" -- "ruina", "vyber", "ceka" nebo "hotovo"; "" = okno se prave otevrelo
	local vybrani = { 0, 0 } -- id rodicu vlevo a vpravo, 0 = volne misto
	local minuli = { 0, 0 } -- posledni dvojice: po vyzvednuti vejce je znovu vybrana, staci klepnout na Breed
	local naposled = 2 -- kam prisel posledni vyber (treti mazlicek vymeni toho druheho)
	local karty: { Karta } = {}
	local minulyStav: Stav? = nil
	local zmena = true -- hrac zmenil vyber
	local postavy: { Postava } = { { h = nil, klic = "", prisla = 0, x = 5.6 }, { h = nil, klic = "", prisla = 0, x = 5.6 } }
	local hledac: Postava = { h = nil, klic = "", prisla = 0, x = 0 }
	local vejce: Model? = nil
	local vejceKlic = ""
	local vejceOd = 0 -- kdy se vejce v hnizde vymenilo
	local pruhledne = false
	local davka = 0 -- kdy krizeni zacalo: srdicka se rozleti
	local poslano = 0
	local zivelDomova = "Zeme" -- pro ktery zivel chybi habitat
	local duvod = "" -- co udela tlacitko u hotoveho vejce: "vyzvednout", "hnizda" nebo "stavet"
	local kreslit: () -> ()

	local function najit(s: Stav, id: number): Tvor?
		for _, t in s.tvorove do
			if t.id == id then
				return t
			end
		end
		return nil
	end
	local function objeveny(s: Stav, id: string): boolean
		local o = s.objevene
		return o ~= nil and o[id] == true
	end

	-- Sance dvojice stejne jako na serveru: nejdriv druhy, ktere maji uz ted kde bydlet, a kdyz se nevejde
	-- zadny, vsechny (vejce pak pocka v chovne)
	local function sanceDvojice(a: Tvor?, b: Tvor?): { { id: string, procent: number } }
		local druhA = if a then Druhy.najit(a.druh) else nil
		local druhB = if b then Druhy.najit(b.druh) else nil
		if not druhA or not druhB then
			return {}
		end
		local vejdouSe = Krizeni.sance(druhA, druhB, function(id: string): boolean
			local d = Druhy.najit(id)
			return d ~= nil and sluzby.muzeVejce(d)
		end)
		return if #vejdouSe > 0 then vejdouSe else Krizeni.sance(druhA, druhB)
	end

	local function obarvit(portret: Frame, barva: Color3)
		local p = portret:FindFirstChildOfClass("ViewportFrame")
		if p then
			p.ImageColor3 = barva
		end
	end

	local function obsad(p: Postava, tvor: Tvor?, vyska: number)
		local faze = if tvor then Druhy.faze(tvor.level) else 1
		local klic = if tvor then `{tvor.id}:{tvor.druh}:{faze}` else ""
		if klic == p.klic then
			return
		end
		p.klic = klic
		p.prisla = os.clock()
		if p.h then
			p.h.model:Destroy()
			p.h = nil
		end
		if tvor then
			p.h = Scenka.tvor(pohled, tvor.druh, faze, vyska + faze * 0.25)
		end
	end

	-- klic: "" nic, "?" tajemne vejce (druh klient jeste nezna), jinak id druhu
	local function polozVejce(klic: string)
		if klic == vejceKlic then
			return
		end
		vejceKlic = klic
		vejceOd = os.clock()
		pruhledne = false
		if vejce then
			vejce:Destroy()
			vejce = nil
		end
		if klic == "" then
			return
		end
		local model = Scenka.vejce(pohled, if klic == "?" then "ohnivy" else klic, 2.7)
		vejce = model
		if model and klic == "?" then
			-- Prebarvi vejce na fialove, at neprozradi zadny zivel
			for _, d in model:GetChildren() do
				if d.Name == "Ember" then
					d:Destroy()
				elseif d:IsA("BasePart") then
					local u = d.Position.Y / 2.7
					local vPruhu = d.Name == "Tooth" or (d.Name == "Shell" and u > 0.42 and u < 0.51)
					d.Color = if vPruhu then hex("9A5FE0") elseif d.Name == "Spot" then hex("F7E9FF") else hex("BE97F0"):Lerp(BILA, u * 0.45)
				end
			end
		end
	end

	local function popisJmenovky(j: Jmenovka, tvor: Tvor?)
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		j.ram.Visible = druh ~= nil -- co s prazdnym mistem, rika navod vpravo
		j.jmeno.Text = if druh then druh.jmeno else ""
		for i, znak in { j.zivel1, j.zivel2 } do
			local zivel = if druh then druh.elementy[i] else nil
			znak.Visible = zivel ~= nil
			if zivel then
				Obrazky.nastav(znak, zivel)
			end
		end
	end

	local function rozmer(prvek: GuiObject, x: number, y: number, w: number, h: number)
		prvek.Position = UDim2.fromOffset(x, y)
		prvek.Size = UDim2.fromOffset(w, h)
	end

	-- moznosti = druhy s procenty; bezProcent = vejce uz je na ceste a sance by jen matly.
	-- Jediny druh ma velkou kartu, vic druhu jsou radky pod sebou.
	local function ukazDeti(s: Stav, moznosti: { { id: string, procent: number } }, bezProcent: boolean)
		local pocet = #moznosti
		prazdneDeti.Visible = pocet == 0
		local vybira = pocet == 0 and rezim == "vyber"
		detiNadpis.Visible, navod.Visible, neznamo.Visible = not vybira, vybira, not vybira
		if vybira then
			rozmer(prazdneDeti, PRAVY_X, HORE, PRAVY_W, DETI_Y + DETI_H - HORE)
		else
			rozmer(prazdneDeti, PRAVY_X, DETI_Y, PRAVY_W, DETI_H)
		end
		local h = math.floor((DETI_H - (pocet - 1) * 8) / math.max(pocet, 1))
		for i, d in dilky do
			local m = moznosti[i]
			local druh = if m then Druhy.najit(m.id) else nil
			d.f.Visible = druh ~= nil
			if not m or not druh then
				continue
			end
			local mam = objeveny(s, druh.id)
			local stupen = Krizeni.popis(druh.id)
			rozmer(d.f, PRAVY_X, DETI_Y + (i - 1) * (h + 8), PRAVY_W, h)
			local velka = pocet == 1
			if velka then
				local popisky = if bezProcent then 58 else 84
				rozmer(d.dlazdice, 8, 8, PRAVY_W - 16, h - 16 - popisky)
				d.portret.Size = UDim2.fromOffset(h - 24 - popisky, h - 24 - popisky)
				rozmer(d.jmeno, 8, h - popisky, PRAVY_W - 16, 26)
				rozmer(d.vzacnost, 8, h - popisky + 26, PRAVY_W - 16, 20)
				rozmer(d.procenta, 8, h - 34, PRAVY_W - 16, 26)
			else
				local strana = math.min(h - 8, 60)
				local x = math.min((h - strana) / 2, 12)
				local textX = x + strana + 10
				local textW = PRAVY_W - textX - (if bezProcent then 10 else 64)
				rozmer(d.dlazdice, x, (h - strana) / 2, strana, strana)
				d.portret.Size = UDim2.fromOffset(strana, strana)
				rozmer(d.jmeno, textX, h / 2 - 21, textW, 22)
				rozmer(d.vzacnost, textX, h / 2 + 1, textW, 19)
				rozmer(d.procenta, PRAVY_W - 60, h / 2 - 13, 50, 26)
			end
			local zarovnani = if velka then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			d.jmeno.TextXAlignment, d.vzacnost.TextXAlignment = zarovnani, zarovnani
			d.procenta.TextXAlignment = if velka then Enum.TextXAlignment.Center else Enum.TextXAlignment.Right
			Zivly.karta(d.dlazdice, druh.elementy[1], 8)
			Obrazky.portret(d.portret, druh.id, false)
			obarvit(d.portret, if mam then BILA else STIN)
			d.procenta.Visible = not bezProcent
			d.procenta.Text = `{m.procent}%`
			d.jmeno.Text = if mam then druh.jmeno else Texty.KRIZENI_NOVY
			d.vzacnost.Text = stupen.jmeno
			d.vzacnost.TextColor3 = stupen.barva
		end
	end

	local function vybrat(id: number)
		for i = 1, 2 do
			if vybrani[i] == id then
				vybrani[i] = 0
				return
			end
		end
		local kam = if vybrani[1] == 0 then 1 elseif vybrani[2] == 0 then 2 else 3 - naposled
		vybrani[kam] = id
		naposled = kam
	end

	local function novaKarta(i: number): Karta
		local b = Instance.new("TextButton")
		b.Name = "Pet" .. i
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(KARTA_W, KARTY_H)
		b.BorderSizePixel = 0
		b.Text = ""
		b.AutoButtonColor = false
		b.Parent = seznam
		Styl.zaoblit(b, Styl.ROH)
		local obtah = Styl.obtah(b, Styl.OKRAJ, 3, true)
		local portret = Obrazky.misto(b, UDim2.fromOffset(KARTA_W / 2, 53), 80)
		local zivel1 = Obrazky.misto(b, UDim2.fromOffset(KARTA_W - 14, 14), 20)
		local zivel2 = Obrazky.misto(b, UDim2.fromOffset(KARTA_W - 14, 36), 20)
		-- Mlade se jeste nekrizi: karta je ztmavena a rekne, od jake urovne to pujde
		local clona = Styl.ram(b, "Young", 0, 0, KARTA_W, KARTY_H, Styl.INK, Styl.ROH)
		clona.Size = UDim2.fromScale(1, 1)
		clona.BackgroundTransparency = 0.45
		clona.ZIndex = 3
		local popis = Styl.text(b, "Level", 3, 0, KARTA_W - 6, 22, 16)
		popis.AnchorPoint = Vector2.new(0, 1)
		popis.Position = UDim2.new(0, 3, 1, -5)
		popis.TextWrapped = true
		popis.ZIndex = 4
		local cislo = Styl.ram(b, "Order", 5, 5, 24, 24, Styl.ZLATA, 7)
		cislo.ZIndex = 5
		local cisloText = Styl.text(cislo, "Text", 0, 1, 24, 22, 17)
		-- S vybranym rodicem vyjde druh, ktery hrac jeste nema
		local nove = Styl.ram(b, "New", (KARTA_W - 48) / 2, 0, 48, 20, Styl.ZALOZKA, 7)
		nove.AnchorPoint = Vector2.new(0, 1)
		nove.Position = UDim2.new(0, (KARTA_W - 48) / 2, 1, -28)
		nove.ZIndex = 5
		Styl.text(nove, "Text", 3, 0, 42, 20, 15).Text = Texty.KRIZENI_NOVY
		local k: Karta = {
			b = b, obtah = obtah, portret = portret, popis = popis, cislo = cislo, cisloText = cisloText,
			zivel1 = zivel1, zivel2 = zivel2, clona = clona, nove = nove, tvor = 0, mlade = false,
		}
		prst(b, function()
			if k.mlade then
				Styl.poskocit(b, 0.92) -- mlade se jeste nekrizi, karta jen uhne
				return
			end
			vybrat(k.tvor)
			zmena = true
			Styl.poskocit(b, 1.06)
			kreslit()
		end)
		return k
	end

	-- Vraci, kolik je mazlicku a kolik z nich uz se muze krizit
	local function kreslitKarty(s: Stav): (number, number)
		-- Dorostli prvni, mladata (jeste se nekrizi) za nimi
		local poradi: { Tvor } = {}
		local dorostlych = 0
		for _, dorostly in { true, false } do
			for _, t in s.tvorove do
				if (t.level >= Druhy.LEVEL_KRIZENI) == dorostly and Druhy.najit(t.druh) then
					table.insert(poradi, t)
					dorostlych += if dorostly then 1 else 0
				end
			end
		end
		-- S jednim vybranym ukaze stitek New!, s kym vyjde druh, ktery hrac jeste nema
		local jediny = if vybrani[1] ~= 0 and vybrani[2] == 0 then najit(s, vybrani[1]) elseif vybrani[2] ~= 0 and vybrani[1] == 0 then najit(s, vybrani[2]) else nil
		local druhJediny = if jediny then Druhy.najit(jediny.druh) else nil
		local vyska = if #poradi > NAJEDNOU then KARTY_H - 9 else KARTY_H -- pod kartami je posuvnik
		for i, t in poradi do
			local druh = Druhy.najit(t.druh) :: Druhy.Druh
			local k = karty[i]
			if not k then
				k = novaKarta(i)
				karty[i] = k
			end
			local misto = if vybrani[1] == t.id then 1 elseif vybrani[2] == t.id then 2 else 0
			k.tvor = t.id
			k.mlade = t.level < Druhy.LEVEL_KRIZENI
			k.b.Visible = true
			k.b.Size = UDim2.fromOffset(KARTA_W, vyska)
			k.b.Position = UDim2.fromOffset(3 + (i - 1) * ROZTEC + KARTA_W / 2, 3 + vyska / 2)
			Zivly.karta(k.b, druh.elementy[1], Styl.ROH)
			k.obtah.Color = if misto > 0 then Styl.VYBER else Styl.OKRAJ
			Obrazky.portretPozdeji(k.portret, druh.id, Druhy.faze(t.level))
			for j, znak in { k.zivel1, k.zivel2 } do
				local zivel = druh.elementy[j]
				znak.Visible = zivel ~= nil
				if zivel then
					Obrazky.nastav(znak, zivel)
				end
			end
			k.clona.Visible = k.mlade
			k.popis.Text = if k.mlade then Texty.dospejeNa(Druhy.LEVEL_KRIZENI) else Texty.urovenKratce(t.level)
			k.popis.Size = UDim2.fromOffset(KARTA_W - 6, if k.mlade then 40 else 22)
			k.cislo.Visible = misto > 0
			k.cisloText.Text = tostring(misto)
			local novinka = false
			if druhJediny and jediny and t.id ~= jediny.id and not k.mlade then
				for _, id in Boj.moznosti(druhJediny, druh) do
					novinka = novinka or not objeveny(s, id)
				end
			end
			k.nove.Visible = novinka
		end
		for i = #poradi + 1, #karty do
			karty[i].b.Visible = false
			karty[i].tvor = 0
		end
		seznam.CanvasSize = UDim2.fromOffset(if #poradi > NAJEDNOU then 6 + #poradi * ROZTEC - (ROZTEC - KARTA_W) else 0, 0)
		return #poradi, dorostlych
	end

	-- Vyzvednute vejce odleti z hnizda nahoru
	local function odletet(id: string)
		local x, y = naPlatno(HNIZDO + Vector3.new(0, 1.3, 0))
		local f = Obrazky.misto(panel, UDim2.fromOffset(LEVY + x, HORE + y), 90)
		f.ZIndex = 12
		Obrazky.portret(f, id, true)
		TweenService:Create(f, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = UDim2.fromOffset(LEVY + x, -90), Rotation = 360 }):Play()
		task.delay(0.62, function()
			f:Destroy()
		end)
	end

	local function prejit(novy: string, s: Stav)
		local stary = rezim
		rezim = novy
		local stoji = novy ~= "ruina"
		krajina(stoji)
		local sirka = if stoji then W else SIROKE
		jeviste.Size = UDim2.fromOffset(sirka, H)
		zablesk.Size = UDim2.fromOffset(sirka, H)
		zprava.Size = UDim2.fromOffset(sirka, KARTY_H)
		if not stoji then
			for _, j in jmenovky do
				j.ram.Visible = false
			end
		end
		seznam.Visible = novy == "vyber"
		zprava.Visible = novy ~= "vyber"
		detiNadpis.Visible = stoji
		rada.Visible = novy == "vyber" or novy == "ceka"
		cenaRam.Visible = novy == "vyber"
		pruh.Visible = novy == "ceka"
		akce.t.Visible = novy == "vyber" or novy == "hotovo"
		-- Bez chovny lezi tlacitko uvnitr karty se zpravou
		akce.t.Position = if stoji then akceMisto else UDim2.fromOffset(LEVY + SIROKE - 12 - PRAVY_W / 2, KARTY_Y + KARTY_H / 2)
		penizeRam.Visible = stoji
		if novy == "ceka" then
			vybrani[1], vybrani[2] = 0, 0
			if stary == "vyber" then
				davka = os.clock()
			end
		elseif novy == "hotovo" and stary == "ceka" then
			zablesk.BackgroundTransparency = 0.1
			TweenService:Create(zablesk, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
			Styl.poskocit(akce.t, 1.12)
		elseif novy == "vyber" and stary == "hotovo" and vejceKlic ~= "" and vejceKlic ~= "?" then
			odletet(vejceKlic)
		end
		if novy == "vyber" and vybrani[1] == 0 and vybrani[2] == 0 then
			vybrani[1], vybrani[2] = minuli[1], minuli[2]
		end
		if not stoji then
			prazdneDeti.Visible = false
			for _, d in dilky do
				d.f.Visible = false
			end
			obsad(postavy[1], nil, 0)
			obsad(postavy[2], nil, 0)
			polozVejce("")
			-- Ruinu prohledava nejstarsi mazlicek
			local kdo: Tvor? = nil
			for _, t in s.tvorove do
				if not kdo or t.level > kdo.level then
					kdo = t
				end
			end
			obsad(hledac, kdo, 2.4)
		else
			obsad(hledac, nil, 0)
		end
	end

	-- sirka = misto pro text (bez obrazku vlevo)
	local function ukazZpravu(titul: string, popis: string, sirka: number)
		zpravaTitul.Text, zpravaText.Text = titul, popis
		zpravaTitul.Size = UDim2.fromOffset(sirka, 30)
		zpravaText.Size = UDim2.fromOffset(sirka, 42)
	end

	function kreslit()
		local s = sluzby.stav()
		if not okno.jeOtevrene() or not s then
			return
		end
		local k = s.krizeni
		if k then
			minuli[1], minuli[2] = k.a, k.b
		end
		local druhVejce = if k and k.druh then Druhy.najit(k.druh) else nil
		local novyRezim = if s.chovna == nil then "ruina" elseif not k then "vyber" elseif druhVejce and sluzby.zbyva() <= 0 then "hotovo" else "ceka"
		-- Seznam a sance se meni jen s novym stavem nebo vyberem, zbytek (zlato, cas) par krat za sekundu
		local cele = zmena or s ~= minulyStav or novyRezim ~= rezim
		minulyStav, zmena = s, false
		if novyRezim ~= rezim then
			prejit(novyRezim, s)
		end
		if rezim == "ruina" then
			-- Chovna se nekupuje: hrac ji objevi jako ruinu. Tlacitko do Build ma jen stary profil se stavbou v zasobe.
			local zdarma = s.chovnaZdarma == true
			Obrazky.nastav(zpravaObr, "Chovna")
			if zdarma then
				ukazZpravu(Texty.chovnaChybi(0), Texty.CHOVNA_POPIS, SIROKE - 140 - PRAVY_W)
			else
				ukazZpravu(Texty.CHOVNA_RUINA, Texty.KRIZENI_RUINA, SIROKE - 128)
			end
			akce.t.Visible = zdarma
			akce.napis.Text = Texty.STAVET_CHOVNU
			akce.napis.TextSize = 26
			Styl.zapnout(akce, true, Styl.ZELENA)
			return
		end
		local mam = sluzby.zlato()
		penize.Text = Styl.zasoba(mam)

		if rezim == "vyber" then
			-- Vybrani rodice musi porad existovat a byt dost stari
			for i = 1, 2 do
				local t = najit(s, vybrani[i])
				if not t or t.level < Druhy.LEVEL_KRIZENI then
					vybrani[i] = 0
				end
			end
		end
		local a = najit(s, if k then k.a else vybrani[1])
		local b = najit(s, if k then k.b else vybrani[2])
		if cele then
			for i = 1, 2 do
				local tvor = if i == 1 then a else b
				obsad(postavy[i], tvor, 2.3)
				popisJmenovky(jmenovky[i], tvor)
			end
			detiNadpis.Text = if rezim == "hotovo" then Texty.KRIZENI_UVNITR else Texty.KRIZENI_MUZE
		end

		if rezim == "vyber" then
			local oba = a ~= nil and b ~= nil
			local moznosti = sanceDvojice(a, b)
			if cele then
				local mazlicku, dorostlych = kreslitKarty(s)
				local jsou = mazlicku > 0
				seznam.Visible, zprava.Visible = jsou, not jsou
				for i, m in mista do
					local plne = vybrani[i] ~= 0
					m.cislo.Visible, m.fajfka.Visible = not plne, plne
				end
				-- Bez mazlicku mluvi zprava vlevo. S jednim dorostlym by "Pick 2 pets" neslo splnit.
				navodText.Text = if not jsou then "" elseif dorostlych < 2 then Texty.KRIZENI_PRAZDNO
					elseif a or b then Texty.KRIZENI_JESTE_JEDEN else Texty.KRIZENI_VYBER
				if not jsou then
					Obrazky.nastav(zpravaObr, "Hnizdo")
					ukazZpravu(Texty.ZADNY_TVOR, Texty.KRIZENI_PRAZDNO, W - 128)
				end
				ukazDeti(s, moznosti, false)
				polozVejce("?")
			end
			local dost = mam >= Boj.CENA_KRIZENI
			local chovna = s.chovna :: any
			local hotova = Stavenist.slouzi(chovna) -- dokud na chovne pracuje stavebnik, server krizeni nezacne
			if not hotova then
				rada.Text = Texty.STAVBA_UI.stavi(Stavenist.zbyva(chovna.stavi, workspace:GetServerTimeNow()))
			elseif oba and not dost then
				rada.Text = Texty.krizeniChybi(Boj.CENA_KRIZENI - mam)
			elseif oba and #moznosti > 0 then
				local od, po = math.huge, 0
				for _, m in moznosti do
					od, po = math.min(od, Krizeni.cas(m.id)), math.max(po, Krizeni.cas(m.id))
				end
				rada.Text = Texty.krizeniTrva(Texty.casLihnuti(od), if po > od then Texty.casLihnuti(po) else nil)
			else
				rada.Text = "" -- co chybi, rika navod nad cenou
			end
			local malo = hotova and oba and not dost
			rada.TextColor3 = if malo then Styl.CHYBI else Styl.TLUMENA
			cena.TextColor3 = if dost then Styl.TEXT else Styl.CHYBI
			akce.napis.Text = Texty.OKNO_KRIZENI
			akce.napis.TextSize = 26
			Styl.zapnout(akce, oba and dost and hotova, Styl.ZELENA)
		elseif rezim == "ceka" then
			if cele then
				polozVejce("?")
				ukazDeti(s, sanceDvojice(a, b), true)
				Obrazky.nastav(zpravaObr, "Krizeni")
				ukazZpravu(Texty.KRIZENI_BEZI_TITUL, Texty.KRIZENI_BEZI_POPIS, W - 128)
				rada.Text = Texty.KRIZENI_ZBYVA
				rada.TextColor3 = Styl.TLUMENA
			end
		elseif druhVejce then
			-- Vejce jde vyzvednout, kdyz ma kam (stejne rozhoduje server). Jinak tlacitko vede tam, kde to jde napravit.
			if cele then
				polozVejce(druhVejce.id)
				ukazDeti(s, { { id = druhVejce.id, procent = 100 } }, true)
				Obrazky.portret(zpravaObr, druhVejce.id, true)
			end
			local popis: string
			if sluzby.muzeVejce(druhVejce) then
				duvod, popis = "vyzvednout", Texty.KRIZENI_HOTOVO_POPIS
				akce.napis.Text = Texty.VYZVEDNOUT
			elseif not sluzby.volneHnizdo() then
				duvod, popis = "hnizda", Texty.KRIZENI_BEZ_HNIZDA
				akce.napis.Text = Texty.KRIZENI_DO_HNIZD
			else
				duvod, popis = "stavet", Texty.PLNO
				zivelDomova = druhVejce.elementy[1]
				akce.napis.Text = Texty.obchodDomov(Druhy.JMENA_ELEMENTU[druhVejce.elementy[1]])
			end
			ukazZpravu(Texty.KRIZENI_HOTOVO, popis, W - 128)
			akce.napis.TextSize = if duvod == "stavet" then 20 else 26
			Styl.zapnout(akce, true, Styl.ZELENA)
		end
	end

	prst(akce.t, function()
		if rezim == "ruina" then
			sluzby.stavetChovnu()
		elseif rezim == "hotovo" then
			if duvod == "hnizda" then
				sluzby.hnizda()
			elseif duvod == "stavet" then
				sluzby.stavet(zivelDomova)
			else
				poslano = os.clock() -- na stejnem miste se hned objevi Breed: dvojklik nesmi utratit zlato
				Sit.zprava("VyzvednoutVejce"):FireServer()
			end
		elseif rezim == "vyber" and vybrani[1] ~= 0 and vybrani[2] ~= 0 and os.clock() - poslano > 1 then
			-- Vyber zustane, dokud server krizeni nepotvrdi novym stavem
			poslano = os.clock()
			Sit.zprava("Krizit"):FireServer(vybrani[1], vybrani[2])
		end
	end, 1)

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			rezim = ""
			zmena = true
			postavy[1].prisla, postavy[2].prisla, hledac.prisla = os.clock(), os.clock() + 0.12, os.clock()
			kreslit()
		end
	end)

	local function hrajRodice(i: number, t: number, dt: number, oba: boolean)
		local p = postavy[i]
		local h = p.h
		local strana = if i == 1 then 1 else -1 -- +X je na obrazovce vlevo
		local cil = if rezim == "ceka" or rezim == "hotovo" then 4.4 elseif oba then 4.9 else 5.6
		p.x += (cil - p.x) * math.min(1, dt * 5)
		if not h then
			p.x = 5.6
			return
		end
		local v = t - p.prisla
		if v < 0.55 then
			-- Pribehne z kraje obrazu na svuj kamen
			local u = math.clamp(v / 0.55, 0, 1)
			local x = p.x + (1 - u) * (1 - u) * 11
			local skok = if u > 0.55 then math.sin((u - 0.55) / 0.45 * math.pi) * 0.8 else 0
			Scenka.hrej(h, CFrame.new(strana * x, 0.66 + skok, -4.2) * CFrame.Angles(0, strana * 1.35, 0), { krok = t * 24, pusa = 0.6, oci = "stesti", kridla = 14, ocas = 18 * math.sin(t * 14) })
			return
		end
		local c = (t + (if i == 1 then 0 else 1.4)) % 6
		local poza = Pohyb.nalada("klid", t + i)
		local dopredu, skok = 0, 0
		if v < 1.4 then
			poza = Pohyb.nalada("radost", v)
		elseif rezim == "hotovo" then
			poza = Pohyb.nalada("radost", t + i)
			skok = math.abs(math.sin(t * 5 + i)) * 0.45
		elseif oba or rezim == "ceka" then
			if c < 1.4 then
				poza = Pohyb.nalada("mava", c)
			elseif t % 6 > 3.4 and t % 6 < 5 then
				-- Oba zaroven: nakloni se k sobe pres hnizdo
				local u = (t % 6 - 3.4) / 1.6
				dopredu = math.sin(u * math.pi) * 0.8
				poza = Pohyb.nalada("radost", u * 1.6)
			end
		elseif c < 1.4 then
			poza = Pohyb.nalada("mava", c) -- sam na dvorku mava na dalsiho
		end
		local otoceni = if dopredu > 0 then 1.2 else 0.95
		Scenka.hrej(h, CFrame.new(strana * (p.x - dopredu), 0.66 + skok, -4.2) * CFrame.Angles(0, strana * otoceni, 0), poza)
	end

	RunService.RenderStepped:Connect(function(dt: number)
		if not okno.jeOtevrene() or rezim == "" then
			return
		end
		local t = os.clock()
		if rezim == "ruina" then
			-- Prochazi se pred ruinou od kraje ke kraji, na koncich se rozhledne a zaraduje
			otaznik.Visible = false
			for _, f in srdce do
				f.Visible = false
			end
			for _, j in jiskry do
				j.CFrame = CFrame.new(0, -60, 0)
			end
			local h = hledac.h
			if h then
				local c = t % 9
				local u = math.clamp((c % 4.5) / 3, 0, 1)
				local tam = c < 4.5
				local jde = u < 1
				local otoc = if jde then (if tam then 1.25 else -1.25) else math.sin(t * 2) * 0.5
				local poza: Pohyb.Poza = if jde then { krok = t * 13, hlava = Vector3.new(-8, 10 * math.sin(t * 3), 0), ocas = 12 * math.sin(t * 8) } else Pohyb.nalada("radost", t)
				Scenka.hrej(h, CFrame.new(if tam then 5 - 10 * u else -5 + 10 * u, 0, -9.4) * CFrame.Angles(0, otoc, 0), poza)
			end
			return
		end
		local oba = postavy[1].h ~= nil and postavy[2].h ~= nil
		hrajRodice(1, t, dt, oba)
		hrajRodice(2, t, dt, oba)

		-- Cas a pruh bezi plynule, sam stav prijde ze serveru
		local zbyva = if rezim == "ceka" then sluzby.zbyva() else 0
		if rezim == "ceka" then
			local s = sluzby.stav()
			local k = if s then s.krizeni else nil
			local podil = if k then math.clamp(1 - zbyva / math.max(1, k.cas), 0, 1) else 0
			vypln.Size = UDim2.fromOffset(math.max(2 * Styl.ROH, PRAVY_W * podil), 56)
			cas.Text = Texty.casLihnuti(math.ceil(zbyva))
		end

		-- Vejce v hnizde
		local model = vejce
		local tajne = vejceKlic == "?"
		otaznik.Visible = model ~= nil and tajne
		if model then
			local naklon, skok = Scenka.kyvani(t, if rezim == "vyber" and not oba then 5.5 else 2.6)
			skok *= 0.4
			if rezim == "hotovo" then
				local faze = t * 1.1 % 1
				skok = if faze < 0.4 then math.sin(faze / 0.4 * math.pi) * 0.7 else 0
				naklon = math.sin(t * 9) * 0.08
			elseif rezim == "ceka" and zbyva <= 10 then
				naklon = math.sin(t * 14) * 0.15
				skok = math.abs(math.sin(t * 7)) * 0.2
			end
			local prilet = if rezim == "hotovo" then 0 else (1 - Scenka.pruzne((t - vejceOd) / 0.4)) * 2.5
			model:PivotTo(CFrame.new(HNIZDO + Vector3.new(0, skok + prilet, 0)) * CFrame.Angles(0, 0, naklon))
			-- Dokud nejsou vybrani oba, je vejce jen naznacene
			local duch = tajne and rezim == "vyber" and not oba
			if duch ~= pruhledne then
				pruhledne = duch
				for _, d in model:GetChildren() do
					if d:IsA("BasePart") then
						d.Transparency = if duch then 0.55 else 0
					end
				end
			end
			if tajne then
				local x, y = naPlatno(HNIZDO + Vector3.new(0, 1.3 + skok + prilet, -1))
				otaznik.Position = UDim2.fromOffset(x, y)
				otaznik.Rotation = math.deg(naklon)
			end
		end
		for i, j in jiskry do
			if rezim == "hotovo" then
				local u = t * 1.8 + i / #jiskry * math.pi * 2
				j.CFrame = CFrame.new(HNIZDO + Vector3.new(math.cos(u) * 2, 1.4 + math.sin(t * 2.3 + i) * 1.1, math.sin(u) * 2)) * CFrame.Angles(t * 2, t * 3, 0)
			else
				j.CFrame = CFrame.new(0, -60, 0)
			end
		end

		-- Srdicka stoupaji mezi rodici; kdyz krizeni zacne, rozleti se do stran
		local vybuch = (t - davka) / 0.9
		for i, f in srdce do
			if vybuch < 1 then
				local uhel = i / SRDCI * math.pi * 2 + 0.4
				local x, y = naPlatno(HNIZDO + Vector3.new(0, 1.4, -1))
				local daleko = 1 - (1 - vybuch) * (1 - vybuch)
				f.Visible = true
				f.Position = UDim2.fromOffset(x + math.cos(uhel) * 150 * daleko, y + math.sin(uhel) * 90 * daleko)
				f.Rotation = vybuch * 180 * (if i % 2 == 0 then 1 else -1)
			elseif oba and rezim ~= "hotovo" and t - math.max(postavy[1].prisla, postavy[2].prisla) > 0.5 then
				local u = (t / 2.6 + i / SRDCI) % 1
				local x, y = naPlatno(HNIZDO + Vector3.new(math.sin(i * 2.4) * 2.4 * (0.6 + u) + math.sin(t * 2 + i) * 0.25, 1.6 + u * 4.6, 0))
				f.Visible = true
				f.Position = UDim2.fromOffset(x, y)
				f.Rotation = math.sin(t * 2.4 + i) * 14
			else
				f.Visible = false
			end
		end
	end)
	return kreslit
end

return OknoKrizeni
