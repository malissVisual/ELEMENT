--!strict
-- Okno Build (25. 12., navrh builds/navrh-ui/n_build.png): vlevo druhy staveb, uprostred velka stavba a pod ni
-- zivly (nebo ozdoby), vpravo co stavba umi a tlacitko Place. Barva okna je podle zivlu.
-- Modul jen kresli a hlasi klepnuti. Co jde postavit, za kolik a proc ne, pocita client/Stavba.luau, plati server.
-- Rozmery jsou v bodech navrhu 1600 x 900.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Desky = require(script.Parent.Desky)
local KartaStavby = require(script.Parent.KartaStavby)
local Obrazky = require(script.Parent.Obrazky)
local ObrazkyOken = require(script.Parent.ObrazkyOken)
local Pruzina = require(script.Parent.Pruzina)
local Styl = require(script.Parent.Styl)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)

local OknoStavby = {}

OknoStavby.OZDOB_NA_STRANU = 4

-- Jedna vec v nabidce. cena: cislo = zlato (0 = Free), nil = misto ceny je popis. znak = obrazek u ceny.
export type Podoba = {
	cena: number?,
	popis: string?,
	znak: string?,
	cas: number?, -- sekundy, nez bude nova stavba hotova (nil nebo 0 = stoji hned)
	malo: boolean?, -- hrac na ni nema
	muze: boolean,
	duvod: string?, -- proc to ted nejde
	doporucena: boolean?, -- zivel, ktery potrebuje vejce nebo mazlicek bez domova
	skryta: boolean?, -- hrac stavbu jeste neobjevil: jen tmavy obrys
}
export type Radek = { znak: string, popis: string, hodnota: string, dilku: number?, plnych: number? }
export type Data = {
	typ: string, -- vybrany druh stavby
	klic: string, -- u habitatu zivel, u ozdoby jeji id, jinak typ
	zivel: string, -- barva okna
	nazev: string,
	popis: string,
	radky: { Radek }, -- nejvys tri
	obyvatele: { string | boolean }?, -- kdo v habitatu bydli: id druhu, false = hrac ho jeste nezna
	vybrana: Podoba, -- co udela velke tlacitko
	stavby: { [string]: Podoba },
	zivly: { [string]: Podoba },
	ozdoby: { { id: string, podoba: Podoba } }, -- jedna strana
	strana: string, -- "1/3"
	zlato: string,
	gemy: string?,
	zprava: string,
	chyba: boolean, -- zprava rika, proc to nejde
	bezDomova: string?,
}
type Akce = {
	zavrit: () -> (),
	mapa: () -> (),
	typ: (typ: string) -> (),
	klic: (klic: string) -> (), -- zivel nebo ozdoba
	strana: () -> (),
	postavit: () -> (),
	bezDomova: () -> (),
}

-- Sloupce a radky navrhu
local W, H = 1600, 900
local OKNO_X, OKNO_Y, OKNO_W = 80, 70, 1440
local X, Y = 112, 166 -- obsah
local STRED_X, STRED_W = 498, 560
local PRAVY_X, PRAVY_W = 1096, 392
-- Vyska okna a svisly rozsah celeho okna i s nadpisem. Nizky telefon nema prazdny pas dole.
local BEZNE = { vyska = 752, od = 15, po = 855 }
local NIZKE = { vyska = 716, od = 30, po = 805 }
local SIRE = 1500 -- sirka okna i s nadpisem a krizkem
local NEJVIC = 1.8
local BARVY_STAVEB: { [string]: Color3 } = {
	habitat = Desky.ZLATA, dojo = Color3.fromHex("C9362F"), zahon = Color3.fromHex("4FA634"), arena = Color3.fromHex("C9822C"),
	chovna = Color3.fromHex("8A5AA8"), ozdoba = Color3.fromHex("7C52D6"),
}
local NEOBJEVENA = Color3.fromHex("4A4560")
local BILA = Color3.new(1, 1, 1)
local CERNA = Color3.new(0, 0, 0)

-- Obrazek stavby: vyrez z atlasu, nebo zivy 3D model, kdyz atlas (jeste) neni
type Obraz = {
	ukaz: (typ: string, klic: string, stin: boolean) -> (),
	hybat: (stavet: boolean) -> boolean,
	zvetsit: (nad: boolean) -> (), -- pod mysi povyroste
}

local function obrazStavby(rodic: GuiObject, atlas: { [string]: ObrazkyOken.Vyrez }, umistit: (typ: string) -> (number, number, number)): Obraz
	local obrazek, vyriznout = Desky.vyrez(rodic, "Building")
	local ram = Desky.ram(rodic, "Building3D", 0, 0, 10, 10)
	ram.ZIndex = 5
	local nahled: KartaStavby.Nahled? = nil
	local typ, klic = "", ""
	local zivy, stinem = false, false
	-- Velikost stavby: pri vymene nadskoci, pod mysi povyroste. Roste od zeme, ne od stredu.
	local pruzina = Pruzina.nova(1, function(k: number)
		if typ == "" then
			return
		end
		local x, y, s = umistit(typ)
		x, y, s = x + s * (1 - k) / 2, y + s * (1 - k) * 0.85, s * k
		local v = atlas[if atlas[klic] then klic else typ]
		if v and not zivy then
			vyriznout(v, x, y, s)
		else
			Desky.dat(ram, x + s * 0.06, y + s * 0.16, s * 0.88, s * 0.7)
		end
	end)
	local function obarvit()
		if nahled then
			nahled.pohled.ImageColor3 = if stinem then CERNA else BILA
			nahled.pohled.ImageTransparency = if stinem then 0.5 else 0
		end
	end
	return {
		ukaz = function(novyTyp: string, novyKlic: string, stin: boolean)
			local jina = typ ~= "" and (typ ~= novyTyp or klic ~= novyKlic)
			typ, klic, stinem = novyTyp, novyKlic, stin
			local v = atlas[if atlas[klic] then klic else typ]
			local x, y, s = umistit(typ)
			zivy = v == nil or v.id == ""
			obrazek.Visible = not zivy
			ram.Visible = zivy
			if v and not zivy then
				vyriznout(v, x, y, s)
				obrazek.ImageColor3 = if stin then CERNA else BILA
				obrazek.ImageTransparency = if stin then 0.5 else 0
			else
				Desky.dat(ram, x + s * 0.06, y + s * 0.16, s * 0.88, s * 0.7)
				obarvit()
			end
			if jina then
				pruzina.hodnota = 0.86
				pruzina.k(1, 26, 0.45)
			end
		end,
		zvetsit = function(nad: boolean)
			pruzina.k(if nad then 1.09 else 1, 30, 0.5)
		end,
		-- Vraci true, kdyz se stavel novy model (staci jeden za snimek)
		hybat = function(stavet: boolean): boolean
			if not zivy or typ == "" then
				return false
			end
			local element = if typ == "habitat" or typ == "ozdoba" then klic else nil
			local n = nahled
			if not n then
				if not stavet then
					return false
				end
				n = KartaStavby.nahled(ram)
				n.holy = true -- deska ma vlastni barvu, obrazek zivlu za stavbu nepatri
				nahled = n
				obarvit()
			end
			local postaveno = false
			local novy = n :: KartaStavby.Nahled
			if stavet or novy.model ~= nil and novy.klic == KartaStavby.klic(typ, element, 1) then
				postaveno = KartaStavby.ukaz(novy, typ, element, 1, 0.88 / 0.7)
			end
			KartaStavby.hybatNahled(novy, os.clock(), 1)
			return postaveno
		end,
	}
end

export type Okno = {
	ukaz: (d: Data) -> (),
	schovat: () -> (),
	umistit: (x: number, y: number, sirka: number, vyska: number) -> (), -- volna plocha obrazovky v px
	krok: () -> (), -- zive modely, vola se jen u otevreneho okna
	odmitnout: () -> (),
}

local function cenaText(q: Podoba): (string?, string)
	local cena = q.cena
	if cena and cena > 0 then
		return q.znak or "Zlato", Styl.sCarkami(cena)
	end
	return q.znak, string.upper(q.popis or "")
end

function OknoStavby.postavit(rodic: ScreenGui, akceStavby: Akce): Okno
	-- Okno se zavira 0,08 s, klepnuti behem toho uz neplati
	local videt = false
	local function kdyzVidet(f: () -> ()): () -> ()
		return function()
			if videt then
				f()
			end
		end
	end
	local akce: Akce = {
		zavrit = kdyzVidet(akceStavby.zavrit), mapa = kdyzVidet(akceStavby.mapa), strana = kdyzVidet(akceStavby.strana),
		postavit = kdyzVidet(akceStavby.postavit), bezDomova = kdyzVidet(akceStavby.bezDomova),
		typ = function(typ: string)
			if videt then
				akceStavby.typ(typ)
			end
		end,
		klic = function(klic: string)
			if videt then
				akceStavby.klic(klic)
			end
		end,
	}
	-- Svet pod oknem ztmavne, klepnuti vedle okna ho zavre (stejne jako client/Okna)
	local stin = Instance.new("TextButton")
	stin.Name = "Shade"
	stin.Size = UDim2.fromScale(1, 1)
	stin.BackgroundColor3 = CERNA
	stin.BackgroundTransparency = 1
	stin.BorderSizePixel = 0
	stin.Text = ""
	stin.AutoButtonColor = false
	stin.Selectable = false
	stin.Visible = false
	stin.ZIndex = 8
	stin.Parent = rodic
	stin.Activated:Connect(akce.zavrit)

	local p = Desky.platno(rodic, "BuildWindow", W, H)
	p.f.Visible = false
	p.f.ZIndex = 9
	p.f.AnchorPoint = Vector2.new(0.5, 0.5) -- otevira se od stredu
	local f = p.f
	local otevreni = Instance.new("UIScale")
	otevreni.Name = "Open"
	otevreni.Parent = f

	-- Okno, nadpis, krizek, mapa a zasoby
	local okno = Desky.deska(p, f, "Window", OKNO_X, OKNO_Y, OKNO_W, BEZNE.vyska, CERNA, 44, 14, 0.18, 5)
	okno.t.Active = true -- klepnuti do okna ho nezavre a nepropadne do sveta
	local nadpis = Desky.deska(p, f, "Header", OKNO_X - 22, OKNO_Y - 36, 300, 86, CERNA, 24, 10)
	Desky.ikona(nadpis.lic, "Build", 16, 7, 70)
	Desky.napis(p, nadpis.lic, "Title", 96, 2, 194, 86, 54, Enum.TextXAlignment.Left).Text = string.upper(Texty.STAVET)
	local krizek = Desky.deska(p, f, "Close", OKNO_X + OKNO_W - 62, OKNO_Y - 26, 84, 76, Desky.CERVENA, 18, 10)
	Desky.napis(p, krizek.lic, "Cross", 0, 0, 84, 76, 42).Text = "X"
	Desky.klik(p, krizek, akce.zavrit)
	local mapa = Desky.deska(p, f, "Map", 1262, 80, 150, 62, CERNA, 18, 8)
	Desky.napis(p, mapa.lic, "Label", 0, 0, 150, 62, 32).Text = string.upper(Texty.STAVBA_UI.mapa)
	Desky.klik(p, mapa, akce.mapa)
	local function zasoba(jmeno: string, klic: string, x: number): (Desky.Jamka, TextLabel, Frame)
		local j = Desky.jamka(p, f, jmeno, x, 86, 180, 50, CERNA, 12)
		local ikona = Desky.ikona(f, klic, x - 20, 76, 68)
		return j, Desky.napis(p, f, jmeno .. "Value", x + 44, 86, 126, 50, 28), ikona
	end
	local zlatoJamka, zlato = zasoba("Gold", "Zlato", 1050)
	local gemyJamka, gemy, gemyZnak = zasoba("Gems", "Gemy", 820)

	-- Pruh mezi nadpisem a penezi: zprava, nebo mazlicek bez domova
	local zprava = Desky.drobny(p, f, "Message", 382, 84, 400, 60, 26, nil, 2)
	local bezDomova = Desky.deska(p, f, "Homeless", 382, 80, 410, 62, Desky.DLAZDICE_ZIVLU.Zeme, 16, 8)
	Desky.ikona(bezDomova.lic, "Domu", 6, -2, 64)
	local bezDomovaText = Desky.napis(p, bezDomova.lic, "Text", 78, 0, 320, 62, 26, Enum.TextXAlignment.Left)
	Desky.klik(p, bezDomova, akce.bezDomova)

	-- Vlevo druhy staveb: velky Habitat, ctyri male, siroky Decor
	type Dilek = { d: Desky.Deska, typ: string, obraz: Obraz, castka: Desky.Castka?, pocet: TextLabel? }
	local dilky: { Dilek } = {}
	local function dilek(typ: string, d: Desky.Deska, kde: { number }, castka: Desky.Castka?, pocet: TextLabel?)
		local obraz = obrazStavby(d.lic, ObrazkyOken.MALE, function(): (number, number, number)
			return kde[1], kde[2], kde[3]
		end)
		Desky.klik(p, d, function()
			akce.typ(typ)
		end, obraz.zvetsit)
		table.insert(dilky, { d = d, typ = typ, obraz = obraz, castka = castka, pocet = pocet })
	end
	do
		local d = Desky.deska(p, f, "Build_Habitat", X, Y, 344, 150, Desky.ZLATA, 26, 10)
		Desky.napis(p, d.lic, "Label", 176, 30, 160, 44, 33, Enum.TextXAlignment.Left).Text = string.upper(Texty.HABITAT)
		dilek("habitat", d, { -16, -32, 212 }, Desky.castka(p, d.lic, 176, 76, 160, 42, 30, true))
	end
	local maleX = { X, X + 178, X, X + 178 }
	for i, co in { { "dojo", Texty.DOJO.kratce }, { "zahon", Texty.STAVBA_OKNO.farma }, { "arena", Texty.ARENA }, { "chovna", Texty.STAVBA_OKNO.chovna } } do
		local d = Desky.deska(p, f, "Build_" .. co[1], maleX[i], Y + 178 + (i - 1) // 2 * 170, 166, 142, BARVY_STAVEB[co[1]], 22, 10)
		Desky.napis(p, d.lic, "Label", 4, 76, 158, 34, 28).Text = string.upper(co[2])
		dilek(co[1], d, { 8, -26, 150 }, Desky.castka(p, d.lic, 6, 104, 154, 34, 24))
	end
	do
		local d = Desky.deska(p, f, "Build_Decor", X, Y + 518, 344, 82, BARVY_STAVEB.ozdoba, 20, 10)
		Desky.napis(p, d.lic, "Label", 136, 0, 130, 82, 32, Enum.TextXAlignment.Left).Text = string.upper(Texty.OZDOBY.karta)
		dilek("ozdoba", d, { 14, -30, 110 }, nil, Desky.drobny(p, d.lic, "Count", 262, 2, 70, 82, 25, Enum.TextXAlignment.Right))
	end

	-- Uprostred velka stavba na dvoubarevne desce
	local VYSKA_S_RADOU, VYSKA_SAMA = 470, 586
	local hrdina = Desky.deska(p, f, "Hero", STRED_X, Y, STRED_W, VYSKA_S_RADOU, CERNA, 36, 12, 0.3)
	local spodek = Desky.dvoubarevna(p, hrdina, 0.606)
	local hrdinaObraz = obrazStavby(hrdina.lic, ObrazkyOken.VELKE, function(typ: string): (number, number, number)
		if typ == "habitat" then
			return -44, -34, 648
		elseif typ == "ozdoba" then
			return 50, 34, 460
		end
		return 25, 62, 510
	end)
	local nazev = Desky.napis(p, hrdina.lic, "Title", 16, 18, STRED_W - 32, 60, 50)

	-- Pod ni zivly habitatu, nebo ozdoby po stranach
	local radaY = Y + 506
	local zivly: { [string]: { d: Desky.Deska, zamek: Frame, vejce: Frame } } = {}
	for i, element in { "Ohen", "Voda", "Zeme", "Vzduch" } do
		local d = Desky.deska(p, f, "Element_" .. element, STRED_X + (i - 1) * 143, radaY, 131, 92, Desky.DLAZDICE_ZIVLU[element], 20, 12)
		Desky.ikona(d.lic, element, 30, 10, 72)
		zivly[element] = { d = d, zamek = Desky.ikona(d.lic, "Zamek", 88, 48, 40), vejce = Desky.ikona(d.lic, "Hnizdo", 80, -14, 54) }
		Desky.klik(p, d, function()
			akce.klic(element)
		end)
	end
	local ozdoby: { { d: Desky.Deska, obraz: Obraz, id: string, castka: Desky.Castka } } = {}
	for i = 1, OknoStavby.OZDOB_NA_STRANU do
		local d = Desky.deska(p, f, "Decor_" .. i, STRED_X + (i - 1) * 114, radaY, 104, 92, BARVY_STAVEB.ozdoba, 18, 12)
		local obraz = obrazStavby(d.lic, {}, function(): (number, number, number)
			return -2, -28, 108
		end)
		ozdoby[i] = { d = d, obraz = obraz, id = "", castka = Desky.castka(p, d.lic, 3, 58, 98, 30, 26) }
		Desky.klik(p, d, function()
			akce.klic(ozdoby[i].id)
		end, obraz.zvetsit)
	end
	local dalsi = Desky.deska(p, f, "Decor_Next", STRED_X + 4 * 114, radaY, 104, 92, CERNA, 18, 12)
	local dalsiText = Desky.napis(p, dalsi.lic, "Page", 8, 0, 50, 92, 26)
	Desky.ikona(dalsi.lic, "Vpravo", 60, 30, 32)
	Desky.klik(p, dalsi, akce.strana)

	-- Vpravo co stavba umi
	local udaje = Desky.jamka(p, f, "Info", PRAVY_X, Y, PRAVY_W, 238, CERNA, 22)
	local doma = Desky.drobny(p, f, "Home", PRAVY_X + 24, Y + 12, 350, 44, 28)
	local popis = Desky.drobny(p, f, "About", PRAVY_X + 24, Y + 16, 344, 120, 28, nil, 3)
	popis.TextYAlignment = Enum.TextYAlignment.Top
	type RadekUdaju = { f: Frame, znak: Frame, popis: TextLabel, hodnota: TextLabel, pruh: Desky.Pruh }
	local radky: { RadekUdaju } = {}
	for i = 1, 3 do
		local r = Desky.ram(f, "Row_" .. i, PRAVY_X, Y, PRAVY_W, 60)
		r.ZIndex = 6
		radky[i] = {
			f = r, znak = Desky.ikona(r, "Cas", 16, 0, 50), popis = Desky.drobny(p, r, "Label", 78, 0, 200, 34, 25),
			hodnota = Desky.napis(p, r, "Value", 200, -2, PRAVY_W - 222, 34, 30, Enum.TextXAlignment.Right),
			pruh = Desky.pruh(r, 78, 35, PRAVY_W - 100, 5),
		}
	end

	-- Kdo v habitatu bydli, nebo proc to ted nejde
	local kdo = Desky.drobny(p, f, "WhoLives", PRAVY_X + 4, Y + 252, 300, 36, 26)
	kdo.Text = Texty.STAVBA_OKNO.kdo
	local mista: { { d: Desky.Deska, portret: Frame, jamka: Desky.Jamka, otaznik: TextLabel } } = {}
	for i = 1, 3 do
		local x = PRAVY_X + (i - 1) * 134
		local d = Desky.deska(p, f, "Pet_" .. i, x, Y + 296, 124, 112, CERNA, 18, 8)
		local portret = Desky.ram(d.lic, "Portrait", -23, -48, 170, 170) -- zivy model ma kolem sebe volno
		portret.ZIndex = 6
		local jamka = Desky.jamka(p, f, "Unknown_" .. i, x, Y + 296, 124, 118, CERNA, 18)
		local otaznik = Desky.napis(p, jamka.f, "Mark", 0, 0, 124, 118, 50)
		otaznik.Text = "?"
		otaznik.TextTransparency = 0.55
		mista[i] = { d = d, portret = portret, jamka = jamka, otaznik = otaznik }
	end
	local duvodJamka = Desky.jamka(p, f, "Reason", PRAVY_X, Y + 270, PRAVY_W, 146, CERNA, 22)
	local duvodZnak = Desky.ikona(f, "Zamek", PRAVY_X + 16, Y + 307, 72)
	local duvod = Desky.drobny(p, f, "ReasonText", PRAVY_X + 104, Y + 283, PRAVY_W - 124, 120, 26, nil, 3)

	-- Hlavni tlacitko
	local hlavni = Desky.deska(p, f, "Place", PRAVY_X, Y + 446, PRAVY_W, 140, Desky.ZLATA, 28, 18, 0.55)
	local hlavniText = Desky.napis(p, hlavni.lic, "Label", 16, 8, PRAVY_W - 32, 70, 62)
	local hlavniCena = Desky.castka(p, hlavni.lic, 16, 74, PRAVY_W - 32, 54, 40)
	Desky.klik(p, hlavni, akce.postavit)

	local posledni: Data? = nil
	local pohyb: Tween? = nil
	local function rozhybat(cil: number, sekund: number, styl: Enum.EasingStyle, pruhlednost: number)
		if pohyb then
			pohyb:Cancel()
		end
		local t = TweenService:Create(otevreni, TweenInfo.new(sekund, styl), { Scale = cil })
		pohyb = t
		t:Play()
		TweenService:Create(stin, TweenInfo.new(sekund), { BackgroundTransparency = pruhlednost }):Play()
	end
	local rozmer = BEZNE

	local function ukaz(d: Data)
		posledni = d
		local b = Desky.ZIVLY[d.zivel] or Desky.ZIVLY.Ohen
		Desky.obarvitObrysy(p, b.obrys)
		Desky.podoba(okno, b.okno)
		Desky.podoba(nadpis, b.tlacitko)
		Desky.podoba(mapa, b.tlacitko)
		Desky.podoba(dalsi, b.tlacitko)
		zlatoJamka.nastavit(1050, 86, 180, 50, b.jamka)
		gemyJamka.nastavit(820, 86, 180, 50, b.jamka)
		zlato.Text = d.zlato
		gemy.Text = d.gemy or ""
		gemyJamka.f.Visible = d.gemy ~= nil
		gemy.Visible = d.gemy ~= nil
		gemyZnak.Visible = d.gemy ~= nil
		bezDomova.t.Visible = d.bezDomova ~= nil and not d.chyba
		bezDomovaText.Text = string.upper(d.bezDomova or "")
		zprava.Visible = not bezDomova.t.Visible
		zprava.Text = d.zprava
		zprava.TextColor3 = if d.chyba then Desky.CHYBI else BILA

		for _, k in dilky do
			local q = d.stavby[k.typ]
			k.d.t.Visible = q ~= nil
			if not q then
				continue
			end
			local skryta = q.skryta == true
			Desky.podoba(k.d, if skryta then NEOBJEVENA else BARVY_STAVEB[k.typ], k.typ == d.typ)
			k.obraz.ukaz(k.typ, if k.typ == "habitat" then d.zivel elseif k.typ == "ozdoba" then "strom" else k.typ, skryta)
			if k.castka then
				local znak, cena = cenaText(q)
				k.castka.nastavit(znak, if skryta or (znak == "Fajfka" and q.cena == nil) then "" else cena, q.malo)
			end
			if k.pocet then
				k.pocet.Text = q.popis or ""
			end
		end

		-- Velka stavba. Bez rady pod sebou zabere i jeji misto.
		local jeHabitat, jeOzdoba = d.typ == "habitat", d.typ == "ozdoba"
		local sRadou = jeHabitat or jeOzdoba
		local vyska = if sRadou then VYSKA_S_RADOU else VYSKA_SAMA
		if hrdina.h ~= vyska then
			Desky.velikost(hrdina, STRED_X, Y, STRED_W, vyska)
			Desky.dat(nazev, 16, 21, STRED_W - 32, 60)
		end
		Desky.podoba(hrdina, b.deska)
		spodek(b.spodek)
		nazev.Text = string.upper(d.nazev)
		hrdinaObraz.ukaz(d.typ, d.klic, d.vybrana.skryta == true)

		for element, z in zivly do
			local q = d.zivly[element]
			z.d.t.Visible = jeHabitat and q ~= nil
			if q then
				local barva = Desky.DLAZDICE_ZIVLU[element]
				local zavrena = not q.muze and not q.malo
				Desky.podoba(z.d, if zavrena then barva:Lerp(b.obrys, 0.45) else barva, element == d.klic, element == d.klic)
				z.zamek.Visible = zavrena
				z.vejce.Visible = q.doporucena == true
			end
		end
		for i, o in ozdoby do
			local co = d.ozdoby[i]
			o.d.t.Visible = jeOzdoba and co ~= nil
			o.id = if co then co.id else ""
			if co and jeOzdoba then
				local q = co.podoba
				Desky.podoba(o.d, if q.muze or q.malo then BARVY_STAVEB.ozdoba else NEOBJEVENA, co.id == d.klic, co.id == d.klic)
				o.obraz.ukaz("ozdoba", co.id, q.skryta == true)
				local znak, cena = cenaText(q)
				o.castka.nastavit(znak, if q.skryta or (znak == "Fajfka" and q.cena == nil) then "" else cena, q.malo)
			end
		end
		dalsi.t.Visible = jeOzdoba
		dalsiText.Text = d.strana

		-- Udaje: u habitatu nadpis a tri radky, jinde delsi popis a radky dole
		local q = d.vybrana
		local proc = if not q.muze and not q.malo then q.duvod else nil
		local vyskaUdaju = if jeHabitat then 238 elseif proc then 254 else 416
		udaje.nastavit(PRAVY_X, Y, PRAVY_W, vyskaUdaju, b.jamka)
		doma.Visible = jeHabitat
		doma.Text = d.popis
		popis.Visible = not jeHabitat
		popis.Text = d.popis
		for i, r in radky do
			local u = d.radky[i]
			r.f.Visible = u ~= nil
			if u then
				local ry = if jeHabitat then 58 + (i - 1) * 60 else vyskaUdaju - 10 - (#d.radky - i + 1) * 60
				Desky.dat(r.f, PRAVY_X, Y + ry, PRAVY_W, 60)
				Obrazky.nastav(r.znak, u.znak)
				r.popis.Text = u.popis
				r.hodnota.Text = u.hodnota
				local dilku = u.dilku
				r.pruh.f.Visible = dilku ~= nil
				if dilku then
					r.pruh.nastavit(dilku, u.plnych or 0, b.obrys)
				end
			end
		end

		local obyvatele = if proc then nil else d.obyvatele
		kdo.Visible = obyvatele ~= nil
		for i, m in mista do
			local id = if obyvatele then obyvatele[i] else nil
			m.d.t.Visible = typeof(id) == "string"
			m.jamka.f.Visible = id == false
			m.jamka.nastavit(PRAVY_X + (i - 1) * 134, Y + 296, 124, 118, b.jamka)
			if typeof(id) == "string" then
				Desky.podoba(m.d, b.deska)
				if Druhy.najit(id) then
					Obrazky.portretPozdeji(m.portret, id, 3)
				end
			end
		end
		duvodJamka.f.Visible = proc ~= nil
		duvodJamka.nastavit(PRAVY_X, Y + 270, PRAVY_W, 146, b.jamka)
		duvodZnak.Visible = proc ~= nil
		duvod.Visible = proc ~= nil
		if proc then
			Obrazky.nastav(duvodZnak, q.znak or "Zamek")
			duvod.Text = proc
		end

		-- Tlacitko: zlate jen kdyz to ted jde. Kdyz chybi jen zlato, je cena cervena.
		Desky.podoba(hlavni, if q.muze then Desky.ZLATA else Desky.VYPNUTA)
		local znak, cena = cenaText(q)
		if q.cena or q.muze then
			hlavniText.Text = string.upper(Texty.STAVBA_OKNO.postavit)
			hlavniCena.nastavit(znak, cena, q.malo)
		else
			hlavniText.Text = cena
			hlavniCena.nastavit(znak or "Zamek", "")
		end

		if not videt then
			videt = true
			stin.Visible = true
			f.Visible = true
			otevreni.Scale = if GuiService.ReducedMotionEnabled then 1 else 0.9
			rozhybat(1, 0.2, Enum.EasingStyle.Back, 0.5)
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = hlavni.hit
			end
		end
	end

	return {
		ukaz = ukaz,
		schovat = function()
			if videt then
				videt = false
				rozhybat(if GuiService.ReducedMotionEnabled then 1 else 0.94, 0.08, Enum.EasingStyle.Quad, 1)
				task.delay(0.08, function()
					if not videt then
						stin.Visible = false
						f.Visible = false
					end
				end)
				local vybrane = GuiService.SelectedObject
				if vybrane and vybrane:IsDescendantOf(f) then
					GuiService.SelectedObject = nil
				end
			end
		end,
		umistit = function(x: number, y: number, sirka: number, vyska: number)
			local r = if vyska < 520 then NIZKE else BEZNE
			if r ~= rozmer then
				rozmer = r
				Desky.velikost(okno, OKNO_X, OKNO_Y, OKNO_W, r.vyska)
			end
			local m = math.clamp(math.min((sirka - 8) / SIRE, (vyska - 4) / (r.po - r.od)), 0.2, NEJVIC)
			if math.abs(m - p.m) > 0.0005 then
				Desky.meritko(p, m)
				if posledni and videt then
					ukaz(posledni)
				end
			end
			f.Position = UDim2.fromOffset(x + sirka / 2, y + vyska / 2 + (H - r.od - r.po) / 2 * m)
		end,
		krok = function()
			local postaveno = hrdinaObraz.hybat(true)
			for _, k in dilky do
				if k.d.t.Visible then
					postaveno = k.obraz.hybat(not postaveno) or postaveno
				end
			end
			for _, o in ozdoby do
				if o.d.t.Visible then
					postaveno = o.obraz.hybat(not postaveno) or postaveno
				end
			end
		end,
		-- Hrac klepl na sede tlacitko: duvod je na okne, tlacitko jen uhne
		odmitnout = function()
			Desky.cuknout(hlavni)
		end,
	}
end

return OknoStavby
