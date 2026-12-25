--!strict
-- Training Dojo (napad autora 24. 12., prototyp Config.PROTOTYP.UTOKY): vyzva Train u vchodu, okno na uceni
-- utoku a kratka scena, ve ktere mazlicek novy utok zkusi na panakovi.
-- Okno (client/Okna): vlevo vsechny utoky, ktere se mazlicek muze naucit, a pod nimi ctyri, se kterymi jde do
-- areny. Vpravo vybrany utok bezi nazivo na panakovi (client/UkazkaUtoku), pod nim jeho cisla ted a po vylepseni,
-- cena a jedno tlacitko. Mazlicek je nejdriv partak, sipkami dalsi. Seznam a ceny jsou v Shared.Utoky, rozhoduje Systems/Dojo.
-- S plnymi sloty se po Learn nejdriv vybere, ktery utok ustoupi. Zapomenuty utok si uroven pamatuje.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Budova = require(ReplicatedStorage.Shared.Dojo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Gemy = require(script.Parent.Parent.Gemy)
local KartaUtoku = require(script.Parent.Parent.KartaUtoku)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local Zivly = require(script.Parent.Parent.Zivly)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local UkazkaUtoku = require(script.Parent.Parent.UkazkaUtoku)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)
local UtokShow = require(script.Parent.Parent.UtokShow)
local Partak = require(script.Parent.Partak)
local Sber = require(script.Parent.Sber)
local Zvuky = require(script.Parent.Zvuky)

local Dojo = {}

type Tvor = { id: number, druh: string, level: number, xp: number, utoky: { [string]: number }?, sloty: { string }?, trenink: Trenink.Stupne? }
type Stav = { tvorove: { Tvor }, jidlo: number }

local hrac = Players.LocalPlayer
local OKNO = "Dojo"
local DOSAH = 10

local stav: Stav? = nil
local vybrany = 0
local vybranyUtok = "" -- karta, ktera se predvadi
local vymena: string? = nil -- utok, pro ktery hrac prave vybira slot
local kreslit: (() -> ())? = nil
local poUspechu: ((co: string, utok: string, uroven: number) -> ())? = nil
local bezi = false -- scena

local function cislo(atribut: string): number
	local v = hrac:GetAttribute(atribut)
	return if typeof(v) == "number" then v else 0
end

-- Zivel utoku, nil = obecny utok
local function zivelUtoku(id: string, druh: Druhy.Druh): Druhy.Element?
	local u = Utoky.najit(id)
	return if u then u.zivel elseif id == "element" then druh.elementy[1] else nil
end

local function najitTvora(id: number): Tvor?
	for _, tvor in if stav then stav.tvorove else {} do
		if tvor.id == id then
			return tvor
		end
	end
	return nil
end

-- Dojo na vlastnim ostrove
local function budova(): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. cislo("Ostrov"))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local model = obsah and obsah:FindFirstChild(Budova.JMENO)
	return if model and model:IsA("Model") then model else nil
end

---------------------------------------------------------------------------------------------------
-- Okno
---------------------------------------------------------------------------------------------------

-- Rozvrzeni v bodech navrhu: vlevo utoky a sloty, vpravo ukazka, cisla a hlavni tlacitko
local LEVY, HORE, DOLE = 8, 36, 392
local KARTA_W, KARTY_H = 202, 264 -- sirka karty utoku (dva sloupce) a vyska cele mrizky
local SLOT_W, SLOT_H = 97, 56
local PRAVY_X, PRAVY_W, JEVISTE_H = 432, 320, 160

local function postavit()
	local T = Texty.DOJO
	local okno = Okna.nove(OKNO, "TrainingDojo", "Dojo", T.jmeno, 232)
	local prst = okno.prst
	local hlavni = Styl.ram(okno.panel, "Main", 0, 0, 760, 400)
	local gemy = Styl.cip(hlavni, "Gems", 350, -13, 92, 34, Styl.VNITREK, "Gemy", 17)
	local zlato = Styl.cip(hlavni, "Gold", 450, -13, 122, 34, Styl.VNITREK, "Zlato", 17)
	local jidlo = Styl.cip(hlavni, "Food", 580, -13, 116, 34, Styl.VNITREK, "bobule", 17)

	-- Bez mazlicka neni co ucit: jedna karta pres cele okno
	local prazdno = Styl.ram(hlavni, "Empty", LEVY, HORE, 744, DOLE - HORE, Styl.KARTA, Styl.ROH)
	Obrazky.ikona(prazdno, "Hnizdo", UDim2.fromOffset(372, 146), 96)
	Styl.text(prazdno, "Text", 40, 206, 664, 34, 22).Text = T.zadny

	-- Vpravo nahore: vybrany utok bezi na panakovi porad dokola
	local vpravo = Styl.ram(hlavni, "Detail", PRAVY_X, HORE, PRAVY_W, DOLE - HORE)
	local jeviste = Styl.ram(vpravo, "Stage", 0, 0, PRAVY_W, JEVISTE_H, Styl.VNITREK, Styl.ROH)
	jeviste.ClipsDescendants = true
	local ukazka = UkazkaUtoku.nova(Styl.ram(jeviste, "Demo", 0, 0, PRAVY_W, JEVISTE_H, nil, Styl.ROH)) -- kulate rohy si prevezme i 3D obraz
	local stitek = Styl.ram(jeviste, "Pet", 70, JEVISTE_H - 36, PRAVY_W - 140, 28, Styl.DRAHA, 8)
	stitek.BackgroundTransparency = 0.15
	stitek.ZIndex = 4
	local jmeno = Styl.text(stitek, "Name", 6, 3, PRAVY_W - 152, 22, 17)

	-- Jmeno, co dela, cisla ted a po vylepseni
	local utokJmeno = Styl.text(vpravo, "Name", 0, 168, PRAVY_W - 32, 28, 22, nil, Enum.TextXAlignment.Left)
	local utokZivel = Obrazky.misto(vpravo, UDim2.fromOffset(PRAVY_W - 12, 182), 24)
	local popis = Styl.text(vpravo, "Info", 0, 196, PRAVY_W, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local vlastnosti: { { f: Frame, jmeno: TextLabel, cislo: TextLabel } } = {}
	for i = 1, 3 do
		local f = Styl.ram(vpravo, "Stat" .. i, 0, 222, 101, 44, Styl.KARTA, 8)
		vlastnosti[i] = {
			f = f,
			jmeno = Styl.text(f, "Label", 4, 3, 93, 18, 15, Styl.TLUMENA),
			cislo = Styl.text(f, "Value", 4, 20, 93, 22, 18),
		}
	end

	-- Cena nebo duvod, proc to nejde, a pod tim jedine velke tlacitko
	local duvod = Styl.text(vpravo, "Hint", 0, 270, 110, 24, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local cenaRam = Styl.ram(vpravo, "Price", 112, 270, PRAVY_W - 112, 24)
	Styl.rada(cenaRam, 14, Enum.HorizontalAlignment.Right)
	type Castka = { f: Frame, text: TextLabel }
	local ceny: { Castka } = {}
	for i, klic in { "Zlato", "bobule", "Gemy" } do
		local f = Styl.ram(cenaRam, klic, 0, 0, 0, 24)
		f.AutomaticSize = Enum.AutomaticSize.X
		f.LayoutOrder = i
		Styl.rada(f, 4)
		Styl.znak(f, klic, 22, 1)
		ceny[i] = { f = f, text = Styl.volnyText(f, "Cost", 24, 18, nil, 2) }
	end
	local koupit = Styl.tlacitko(vpravo, "Buy", 0, 300, PRAVY_W, 56, Styl.ZELENA, 26)

	-- Karty utoku, ktere se mazlicek muze naucit (nejvys osm: dva zivly po dvou a ctyri obecne)
	type Polozka = {
		t: TextButton, obtah: UIStroke, dlazdice: Frame, znak: Frame, jmeno: TextLabel, ucinek: TextLabel,
		zamek: Frame, uroven: TextLabel, pecky: { Frame }, id: string,
	}
	local karty: { Polozka } = {}
	-- Ctyri utoky, se kterymi jde do souboje: dva vrozene a dva naucene
	type Slot = { b: Styl.Tlacitko, znak: Frame, jmeno: TextLabel, prazdny: TextLabel, id: string }
	local sloty: { Slot } = {}
	local rada = Styl.text(hlavni, "Hint", LEVY, 310, 412, 22, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)

	local predvadi = "" -- co prave bezi v okenku

	local function vybratUtok(id: string)
		vybranyUtok = id
		if kreslit then
			kreslit()
		end
	end
	local function posunout(o: number)
		local s = stav
		if not s or #s.tvorove == 0 then
			return
		end
		local kde = 1
		for i, tvor in s.tvorove do
			if tvor.id == vybrany then
				kde = i
			end
		end
		vybrany = s.tvorove[(kde - 1 + o) % #s.tvorove + 1].id
		vymena = nil
		vybratUtok("")
	end
	local sipky: { TextButton } = {}
	for i, o in { -1, 1 } do
		local b = Styl.tlacitko(jeviste, if o < 0 then "Previous" else "Next", if o < 0 then 8 else PRAVY_W - 48, JEVISTE_H - 48, 40, 40, Styl.MODRA, 19, if o < 0 then "Vlevo" else "Vpravo", 18)
		b.t.ZIndex = 5
		prst(b.t, function()
			posunout(o)
		end)
		sipky[i] = b.t
	end

	prst(koupit.t, function()
		local tvor, id = najitTvora(vybrany), vybranyUtok
		if not tvor or not Utoky.kNauceni(id) then
			return
		end
		if vymena == id then
			vymena = nil
		elseif not table.find(tvor.sloty or {}, id) and #(tvor.sloty or {}) >= Utoky.SLOTU then
			vymena = id
		else
			vymena = nil
			Sit.zprava("Dojo"):FireServer(vybrany, id)
		end
		if kreslit then
			kreslit()
		end
	end)

	for i = 1, 2 + Utoky.SLOTU do
		local b = Styl.tlacitko(hlavni, "Slot" .. i, LEVY + (i - 1) * (SLOT_W + 8), DOLE - SLOT_H, SLOT_W, SLOT_H, Styl.KARTA, 15)
		b.obsah.Visible = false
		local sl: Slot = {
			b = b,
			znak = Obrazky.misto(b.t, UDim2.fromOffset(18, SLOT_H / 2), 24),
			jmeno = Styl.text(b.t, "Name", 33, 8, SLOT_W - 36, 40, 15, nil, Enum.TextXAlignment.Left),
			prazdny = Styl.text(b.t, "Empty", 6, 8, SLOT_W - 12, 40, 15, Styl.TLUMENA),
			id = "",
		}
		sl.jmeno.TextWrapped = true
		sl.prazdny.Text = T.prazdny
		sloty[i] = sl
		prst(b.t, function()
			local novy = vymena
			if novy and i > 2 and sl.id ~= "" then
				vymena = nil
				Sit.zprava("Dojo"):FireServer(vybrany, novy, sl.id)
				if kreslit then
					kreslit()
				end
			elseif not novy and sl.id ~= "" then
				vybratUtok(sl.id)
			end
		end)
	end

	local function novaKarta(i: number, vyska: number): Polozka
		local t = Instance.new("TextButton")
		t.Name = "Attack" .. i
		t.Size = UDim2.fromOffset(KARTA_W, vyska)
		t.BackgroundColor3 = Styl.KARTA
		t.BorderSizePixel = 0
		t.Text = ""
		t.AutoButtonColor = false
		t.Parent = hlavni
		Styl.zaoblit(t, Styl.ROH)
		-- Obsah ma stalou vysku a drzi se uprostred karty, at jsou rady tri nebo ctyri
		local obsah = Styl.ram(t, "Content", 0, 0, KARTA_W, 44)
		obsah.AnchorPoint = Vector2.new(0, 0.5)
		obsah.Position = UDim2.fromScale(0, 0.5)
		local dlazdice = Styl.ram(obsah, "Tile", 8, 0, 44, 44, Styl.VNITREK, 8)
		local pecky: { Frame } = {}
		for j = 1, Utoky.NEJVIC_UROVEN do
			pecky[j] = Styl.ram(obsah, "Pip" .. j, KARTA_W - 46 + (j - 1) * 13, 29, 10, 10, Styl.DRAHA, 5)
		end
		local p: Polozka = {
			t = t, obtah = Styl.obtah(t, Styl.OKRAJ, 3, true), dlazdice = dlazdice,
			znak = Obrazky.misto(dlazdice, UDim2.fromScale(0.5, 0.5), 36),
			jmeno = Styl.text(obsah, "Title", 60, 0, 112, 23, 17, nil, Enum.TextXAlignment.Left),
			ucinek = Styl.text(obsah, "Effect", 60, 23, 94, 20, 15, Styl.TLUMENA, Enum.TextXAlignment.Left),
			zamek = Obrazky.ikona(obsah, "Zamek", UDim2.fromOffset(KARTA_W - 18, 12), 20),
			uroven = Styl.text(obsah, "Needs", KARTA_W - 48, 23, 40, 20, 15, Styl.TLUMENA, Enum.TextXAlignment.Right),
			pecky = pecky, id = "",
		}
		prst(t, function()
			if vymena and vymena ~= p.id then
				vymena = nil
			end
			vybratUtok(p.id)
		end)
		return p
	end

	local function kreslitKartu(p: Polozka, u: Utoky.Utok, tvor: Tvor, druh: Druhy.Druh)
		p.id = u.id
		local ma = (tvor.utoky or {})[u.id] or 0
		local zamceny = ma == 0 and tvor.level < u.od
		p.jmeno.Text, p.ucinek.Text = u.jmeno, u.ucinek
		p.jmeno.TextColor3 = if zamceny then Styl.TLUMENA else Styl.TEXT
		-- Utok zivlu stoji pred jeho obrazkem, obecny na tmave plose
		if u.zivel then
			Zivly.karta(p.dlazdice, u.zivel, 8)
			if zamceny then
				p.dlazdice.BackgroundColor3 = p.dlazdice.BackgroundColor3:Lerp(Styl.VYPNUTA, 0.7)
			end
		else
			Zivly.prazdna(p.dlazdice, Styl.VNITREK)
		end
		Obrazky.nastav(p.znak, KartaUtoku.znak(u.id, druh))
		local obrazek = p.znak:FindFirstChild("Obrazek")
		if obrazek and obrazek:IsA("ImageLabel") then
			obrazek.ImageTransparency = if zamceny then 0.5 else 0
		end
		p.t.BackgroundColor3 = if zamceny then Styl.VNITREK else Styl.KARTA
		p.zamek.Visible, p.uroven.Visible = zamceny, zamceny
		p.uroven.Text = Texty.urovenKratce(u.od)
		for i, f in p.pecky do
			f.Visible = ma > 0
			f.BackgroundColor3 = if i <= ma then Styl.ZELENA else Styl.DRAHA
		end
		p.obtah.Color = if u.id == vybranyUtok then Styl.VYBER else Styl.OKRAJ
	end

	local function kreslitSlot(i: number, tvor: Tvor, druh: Druhy.Druh)
		local sl = sloty[i]
		sl.id = if i == 1 then "zakladni" elseif i == 2 then "element" else (tvor.sloty or {})[i - 2] or ""
		local plny = sl.id ~= ""
		sl.znak.Visible, sl.jmeno.Visible, sl.prazdny.Visible = plny, plny, not plny
		-- Pri vymene jdou zmacknout jen naucene utoky
		Styl.zapnout(sl.b, plny and (vymena == nil or i > 2), Styl.KARTA)
		if not plny then
			sl.b.t.BackgroundColor3 = Styl.VNITREK -- prazdne misto je prohluben, ne tlacitko
		end
		if plny then
			sl.jmeno.Text = KartaUtoku.jmeno(sl.id)
			Obrazky.nastav(sl.znak, KartaUtoku.znak(sl.id, druh))
		end
		sl.b.obtah.Color = if plny and vymena == nil and sl.id == vybranyUtok then Styl.VYBER else Styl.OKRAJ
	end

	-- Cisla utoku: ted, a kdyz ho hrac umi a jde vylepsit, i po vylepseni
	local function kreslitCisla(id: string, u: Utoky.Utok?, tvor: Tvor, druh: Druhy.Druh, ma: number, dalsi: boolean)
		local ted = UkazkaUtoku.cisla(id, druh, tvor.level, math.max(ma, 1), tvor.trenink)
		local pak = if dalsi then UkazkaUtoku.cisla(id, druh, tvor.level, ma + 1, tvor.trenink) else nil
		local pouzito = 0
		local function radek(nazev: string, a: number, b: number?, format: (n: number) -> string)
			pouzito += 1
			local v = vlastnosti[pouzito]
			if not v then
				return
			end
			v.jmeno.Text = nazev
			local prvni, druhe = format(a), if b then format(b) else nil
			local lepsi = druhe ~= nil and druhe ~= prvni
			v.cislo.Text = if lepsi then `{prvni} → {druhe}` else prvni
		end
		local function cele(n: number): string
			return tostring(math.max(1, math.floor(n)))
		end
		local function procenta(n: number): string
			return `{math.floor(n * 100 + 0.5)}%`
		end
		if ted.rana > 0 then
			radek(T.rana, ted.rana, if pak then pak.rana else nil, cele)
		end
		if ted.horeni > 0 then
			radek(T.horeni, ted.horeni, if pak then pak.horeni else nil, cele)
		end
		if ted.leceni > 0 then
			radek(T.leceni, ted.leceni, if pak then pak.leceni else nil, function(n: number): string
				return "+" .. cele(n)
			end)
		end
		if ted.stit > 0 then
			radek(T.stit, ted.stit, if pak then pak.stit else nil, procenta)
		end
		if ted.omraceni > 0 then
			radek(T.omraceni, ted.omraceni, if pak then pak.omraceni else nil, procenta)
		end
		if ted.posila > 0 then
			radek(T.posila, ted.posila, if pak then pak.posila else nil, function(n: number): string
				return `x{math.floor(n * 10 + 0.5) / 10}`
			end)
		end
		radek(T.nabijeni, if u then u.ceka else 0, nil, function(n: number): string
			return if n <= 0 then T.hned else Texty.utokCeka(n)
		end)
		-- Jen pouzite dilky, pres celou sirku
		local pocet = math.min(pouzito, #vlastnosti)
		local w = math.floor((PRAVY_W - (pocet - 1) * 8) / pocet)
		for i, v in vlastnosti do
			v.f.Visible = i <= pocet
			v.f.Position = UDim2.fromOffset((i - 1) * (w + 8), 222)
			v.f.Size = UDim2.fromOffset(w, 44)
			v.jmeno.Size = UDim2.fromOffset(w - 8, 18)
			v.cislo.Size = UDim2.fromOffset(w - 8, 22)
		end
	end

	local function kreslitDetail(tvor: Tvor, druh: Druhy.Druh)
		local id = vybranyUtok
		local u = Utoky.najit(id)
		local ma = (tvor.utoky or {})[id] or 0
		local veSlotu = table.find(tvor.sloty or {}, id) ~= nil
		utokJmeno.Text = KartaUtoku.jmeno(id)
		local zivel = zivelUtoku(id, druh)
		utokZivel.Visible = zivel ~= nil
		if zivel then
			Obrazky.nastav(utokZivel, zivel)
		end
		popis.Text = if u then u.popis elseif zivel then Texty.BOJ.zivlem(Druhy.JMENA_ELEMENTU[zivel]) else Texty.UTOK_JISTY

		local cena: Utoky.Cena? = if u and (ma == 0 or veSlotu) then Utoky.cena(u, ma + 1) else nil
		kreslitCisla(id, u, tvor, druh, ma, ma > 0 and veSlotu and cena ~= nil)
		local chybiLevel = cena ~= nil and tvor.level < cena.level
		local zaJeskyni = cena ~= nil and cena.gemy > 0 and not Gemy.videt() -- treti uroven stoji gemy
		local mam = { cislo("Zlato"), if stav then stav.jidlo else 0, cislo("Gemy") }
		local dost = true
		for i, c in ceny do
			local kolik = if cena then (if i == 1 then cena.zlato elseif i == 2 then cena.jidlo else cena.gemy) else 0
			c.f.Visible = kolik > 0 and not zaJeskyni and vymena ~= id
			c.text.Text = Styl.sCarkami(kolik)
			c.text.TextColor3 = if mam[i] >= kolik then Styl.TEXT else Styl.CHYBI
			dost = dost and mam[i] >= kolik
		end
		duvod.Text = ""
		if not u then
			koupit.napis.Text = T.vrozeny
			Styl.zapnout(koupit, false, Styl.ZELENA)
		elseif vymena == id then
			koupit.napis.Text = T.zrusit
			Styl.zapnout(koupit, true, Styl.MODRA)
		elseif ma > 0 and not veSlotu then
			koupit.napis.Text = T.pouzij
			Styl.zapnout(koupit, true, Styl.ZELENA)
		elseif not cena then
			koupit.napis.Text = T.nejvys
			Styl.zapnout(koupit, false, Styl.ZELENA)
		else
			koupit.napis.Text = if ma == 0 then T.nauc else T.vylepsi
			duvod.Text = if zaJeskyni then Texty.JESKYNE_NEJDRIV elseif chybiLevel then T.odLevelu(cena.level) else T.cena
			Styl.zapnout(koupit, dost and not chybiLevel and not zaJeskyni, Styl.ZELENA)
		end
	end

	local function prekreslit()
		local s = stav
		if not s then
			return
		end
		local tvor = najitTvora(vybrany)
		if not tvor and #s.tvorove > 0 then
			tvor = s.tvorove[1]
			vybrany = s.tvorove[1].id
			vymena = nil
		end
		zlato.Text = Styl.zasoba(cislo("Zlato"))
		jidlo.Text = Styl.zasoba(s.jidlo)
		gemy.Text = Styl.zasoba(cislo("Gemy"))
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		local je = tvor ~= nil and druh ~= nil
		prazdno.Visible = not je
		vpravo.Visible, rada.Visible = je, je
		for _, sl in sloty do
			sl.b.t.Visible = je
		end
		for _, t in sipky do
			t.Visible = #s.tvorove > 1
		end
		if not tvor or not druh then
			for _, p in karty do
				p.t.Visible = false
			end
			if predvadi ~= "" then
				predvadi = ""
				ukazka.zastavit()
			end
			return
		end
		local nabidka = Utoky.proDruh(druh)
		-- Vyber musi patrit tomuhle mazlickovi. Jinak prvni utok, ktery se jeste muze naucit.
		local platny = vybranyUtok == "zakladni" or vybranyUtok == "element"
		local prvni = nabidka[1].id
		for i = #nabidka, 1, -1 do
			local u = nabidka[i]
			platny = platny or u.id == vybranyUtok
			if tvor.level >= u.od and not (tvor.utoky or {})[u.id] then
				prvni = u.id
			end
		end
		if not platny then
			vybranyUtok = prvni
		end
		jmeno.Text = `{druh.jmeno}  {Texty.urovenKratce(tvor.level)}`
		kreslitDetail(tvor, druh)
		local uroven = math.max((tvor.utoky or {})[vybranyUtok] or 1, 1)
		local klic = `{tvor.id}:{tvor.druh}:{tvor.level}:{vybranyUtok}:{uroven}:{Trenink.stupen(tvor.trenink, "sila")}:{Trenink.stupen(tvor.trenink, "zivoty")}`
		if klic ~= predvadi then
			predvadi = klic
			Zivly.jeviste(jeviste, druh.elementy[1], Styl.ROH)
			ukazka.ukaz(tvor.druh, Druhy.faze(tvor.level), tvor.level, vybranyUtok, uroven, tvor.trenink)
		end
		rada.Text = if vymena then T.vyber else T.slotu
		rada.TextColor3 = if vymena then Styl.TEXT else Styl.TLUMENA
		for i = 1, #sloty do
			kreslitSlot(i, tvor, druh)
		end
		-- Tri nebo ctyri rady vyplni stejnou vysku
		local rad = math.ceil(#nabidka / 2)
		local vyska = math.floor((KARTY_H - (rad - 1) * 8) / rad)
		for i = 1, math.max(#nabidka, #karty) do
			local u = nabidka[i]
			local p = karty[i]
			if not u then
				p.t.Visible = false
				continue
			end
			if not p then
				p = novaKarta(i, vyska)
				karty[i] = p
			end
			p.t.Visible = true
			p.t.Size = UDim2.fromOffset(KARTA_W, vyska)
			p.t.Position = UDim2.fromOffset(LEVY + (i - 1) % 2 * (KARTA_W + 8), HORE + (i - 1) // 2 * (vyska + 8))
			kreslitKartu(p, u, tvor, druh)
		end
	end
	kreslit = function()
		if okno.jeOtevrene() then
			prekreslit()
		end
	end
	poUspechu = function(co: string, utok: string, uroven: number)
		if okno.jeOtevrene() then
			local u = Utoky.najit(utok)
			Styl.vyletet(jeviste, PRAVY_W / 2, 56, T.hotovo(co, if u then u.jmeno else "", uroven), Styl.BILA)
			for _, sl in sloty do
				if sl.id == utok then
					Styl.poskocit(sl.znak, 1.5)
				end
			end
		end
	end

	local bezeni: RBXScriptConnection? = nil
	okno.poZmene(function(otevrene: boolean)
		if bezeni then
			bezeni:Disconnect()
			bezeni = nil
		end
		vymena = nil
		predvadi = ""
		if not otevrene then
			ukazka.zastavit()
			return
		end
		prekreslit()
		bezeni = RunService.RenderStepped:Connect(function(dt: number)
			ukazka.krok(dt)
			if vymena then
				for i = 3, #sloty do
					sloty[i].b.obtah.Color = if sloty[i].id ~= "" and os.clock() * 2 % 1 < 0.6 then Styl.VYBER else Styl.OKRAJ
				end
			end
		end)
	end)
	for _, atribut in { "Zlato", "Gemy" } do
		hrac:GetAttributeChangedSignal(atribut):Connect(function()
			if kreslit then
				kreslit()
			end
		end)
	end
end

local function otevrit()
	if bezi then
		return
	end
	local partak = Partak.zvoleny()
	if partak > 0 and najitTvora(partak) then
		vybrany = partak
	end
	Okna.otevrit(OKNO)
end

---------------------------------------------------------------------------------------------------
-- Scena: mazlicek zkusi novy utok na panakovi
---------------------------------------------------------------------------------------------------

local function napisSceny(popis: string, uroven: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "DojoScene"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 41
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.2)
	t.Size = UDim2.fromScale(0.8, 0.12)
	t.BackgroundTransparency = 1
	t.FontFace = Styl.PISMO
	t.TextColor3 = Styl.BILA
	t.TextStrokeColor3 = Styl.INK
	t.TextStrokeTransparency = 0
	t.Text = popis
	Obrazky.limit(t, 52)
	t.Parent = gui
	local hvezdy = Styl.ram(gui, "Stars", 0, 0, 100, 30)
	hvezdy.AnchorPoint = Vector2.new(0.5, 0.5)
	hvezdy.Position = UDim2.fromScale(0.5, 0.29)
	Styl.rada(hvezdy, 6)
	for i = 1, Utoky.NEJVIC_UROVEN do
		Styl.znak(hvezdy, if i <= uroven then "Hvezda" else "HvezdaNe", 28, i)
	end
	gui.Parent = hrac:WaitForChild("PlayerGui")
	Styl.poskocit(t, 0.4)
	Styl.poskocit(hvezdy, 0.4, 0.12)
	return gui
end

local function zahratScenu(tvor: Tvor, u: Utoky.Utok, uroven: number, co: string)
	local model = budova()
	local kamera = workspace.CurrentCamera
	local panak = model and model:FindFirstChild("Dummy")
	local druhTvora = Druhy.najit(tvor.druh)
	if bezi or not druhTvora or not model or not panak or not panak:IsA("Model") or not kamera or kamera.CameraType ~= Enum.CameraType.Custom then
		if poUspechu then
			poUspechu(co, u.id, uroven)
		end
		return
	end
	local misto = model:GetPivot()
	local faze = Druhy.faze(tvor.level)
	local stoji = misto * Budova.MAZLICEK
	local mazlicek = StudsPets.create(tvor.druh, stoji, StudsPets.KROK_V_BUDOVE[faze], faze)
	if not mazlicek then
		return
	end
	bezi = true
	local vratit = Okna.jeOtevrene()
	Okna.zavrit()
	mazlicek.Name = "DojoPet"
	mazlicek.Parent = workspace
	local panakStoji = misto * Budova.PANAK

	-- Pohled zevnitr zpoza panaka, aby bylo mazlickovi videt do tvare. Kdyz neco stoji v ceste, z druhe strany.
	local kam = (misto * CFrame.new(0, 1.9, -1.2)).Position
	local odkud = (misto * CFrame.new(-5.9, 3.7, 5)).Position
	local filtr = RaycastParams.new()
	filtr.FilterDescendantsInstances = if hrac.Character then { model, hrac.Character } else { model }
	if workspace:Raycast(kam, odkud - kam, filtr) then
		odkud = (misto * CFrame.new(5.9, 3.7, 5)).Position
	end
	-- Lista a rada nahore by prekryvaly napis sceny
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local hud = plocha and plocha:FindFirstChild("Hud")
	local hudBylo = hud ~= nil and hud:IsA("ScreenGui") and hud.Enabled
	if hudBylo then
		(hud :: ScreenGui).Enabled = false
	end
	kamera.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(kamera, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(odkud, kam), FieldOfView = 55 }):Play()

	local preskocit = false
	local h: UtokShow.Hodiny = { cas = 0, tempo = 1, pospech = 1, stop = 0, konec = false }
	local pohyby: { { od: number, trva: number, jak: (t: number) -> CFrame } } = {}
	local nalada, naladaOd, naladaTrva = "klid", 0, 0
	local vrstva = Sceny.preskoceni("DojoSkip", function()
		preskocit = true
		h.konec = true
	end)
	local figurka = Pohyb.figurka(mazlicek)
	local hotovo = 0 -- os.clock(), kdy se zacal radovat
	local skokMazlicka, uder = -10, -10 -- os.clock() posledniho skoku a zasahu
	local spojeni = RunService.RenderStepped:Connect(function(dt: number)
		h.cas += math.min(dt, 0.1)
		local ted = os.clock()
		local t = (ted - skokMazlicka) / 0.4
		local kde = stoji * (if t < 1 then CFrame.new(0, math.sin(t * math.pi) * 1.1, -math.sin(t * math.pi) * 1.2) else CFrame.new(0, 0.05 + 0.05 * math.sin(ted * 4), 0))
		for i = #pohyby, 1, -1 do
			local p = pohyby[i]
			local u2 = (h.cas - p.od) / p.trva
			if u2 >= 1 or hotovo > 0 then
				table.remove(pohyby, i)
			elseif u2 >= 0 then
				kde *= p.jak(u2)
			end
		end
		local vyraz = h.cas - naladaOd
		if figurka then
			Pohyb.poza(figurka, kde, if hotovo > 0 then Pohyb.nalada("radost", ted - hotovo) elseif vyraz < naladaTrva then Pohyb.nalada(nalada, vyraz) else Pohyb.nalada("klid", ted))
		else
			mazlicek:PivotTo(kde)
		end
		if panak.Parent then
			local d = ted - uder
			panak:PivotTo(panakStoji * (if d < 0.9 then CFrame.Angles(0.45 * math.exp(-4 * d) * math.cos(d * 16), 0, 0) else CFrame.identity))
		end
	end)
	local function cekat(jak: number)
		local konec = os.clock() + jak
		while os.clock() < konec and not preskocit do
			task.wait()
		end
	end

	local bublina: Part? = nil
	local napis: ScreenGui? = nil
	-- Chyba uprostred sceny nesmi nechat hrace se zamcenou kamerou
	local vPoradku, chyba = pcall(function()
		local _, rozmery = mazlicek:GetBoundingBox()
		local vyska, polomer = rozmery.Y, math.max(rozmery.X, rozmery.Z) / 2
		local stred = (stoji * CFrame.new(0, vyska / 2, 0)).Position
		local cil = UkazkaUtoku.panak(panakStoji)
		local barva, zivel = UkazkaUtoku.barva(u.id, druhTvora)
		cekat(0.55)
		-- Stejny utok jako v arene a v okne (client/UkazkaUtoku)
		local k: UtokShow.Kontext = {
			h = h,
			od = { zem = stoji.Position, stred = stred, vyska = vyska, polomer = polomer },
			kam = cil,
			barva = barva,
			zivel = zivel,
			skok = math.max(0.8, (stoji.Position - panakStoji.Position).Magnitude - polomer - cil.polomer + 0.25),
			pohyb = function(trva: number, jak: (t: number) -> CFrame)
				table.insert(pohyby, { od = h.cas, trva = trva, jak = jak })
			end,
			nalada = function(druh: string, trva: number)
				nalada, naladaOd, naladaTrva = druh, h.cas, trva
			end,
			otres = function() end,
		}
		UkazkaUtoku.predvest(u.id, k, {
			zasah = function()
				uder = os.clock()
				UtokEfekt.jiskry(cil.stred, barva, 8, 0.45, 10, 20)
				Zvuky.hrat(if u.jak == "silny" then "uderSilny" else "uder")
			end,
			horeni = function()
				uder = os.clock()
				UtokEfekt.jiskry(cil.stred, UtokEfekt.POSILA, 14, 0.6, 7, -12)
				Zvuky.hrat("uder")
			end,
			omraceni = function()
				UtokEfekt.jiskry(cil.stred + Vector3.new(0, 1.6, 0), Sceny.ZLATA, 14, 0.5, 6, 6)
			end,
			leceni = function()
				UtokEfekt.leceni(stred, vyska * 0.6)
				Zvuky.hrat("krmeni")
			end,
			stit = function()
				bublina = UtokEfekt.bublina(stred, vyska * 1.4 + 0.8)
				Zvuky.hrat("dosed")
			end,
			posila = function()
				UtokEfekt.posila(stoji.Position, vyska * 0.6)
				Zvuky.hrat("level")
			end,
		})
		cekat(0.6)
		h.konec = true
		Zvuky.hrat("vylepseni")
		UtokEfekt.jiskry(stred + Vector3.new(0, vyska, 0), Sceny.ZLATA, 24, 0.5, 14, 16)
		skokMazlicka = os.clock()
		preskocit = false
		hotovo = os.clock()
		napis = napisSceny(Texty.DOJO.hotovo(co, u.jmeno, uroven), uroven)
		cekat(1.6)
	end)
	if not vPoradku then
		warn(`[Dojo] scena: {chyba}`)
	end

	h.konec = true
	spojeni:Disconnect()
	if panak.Parent then
		panak:PivotTo(panakStoji)
	end
	if bublina then
		bublina:Destroy()
	end
	mazlicek:Destroy()
	if napis then
		(napis :: ScreenGui):Destroy()
	end
	if vrstva then
		vrstva:Destroy()
	end
	Sceny.vratitKameru()
	if hudBylo then
		(hud :: ScreenGui).Enabled = true
	end
	bezi = false
	if vratit then
		Okna.otevrit(OKNO)
	end
end

---------------------------------------------------------------------------------------------------

-- Vyzva Train u vchodu vlastniho doja (stejny postup jako Controllers/ChovnaVyzva)
local function obnovitVyzvu()
	local model = budova()
	local dil = model and model:FindFirstChild(Budova.DVERE)
	if not dil or not dil:IsA("BasePart") then
		return
	end
	local vyzva = dil:FindFirstChild("DojoPrompt")
	if not vyzva or not vyzva:IsA("ProximityPrompt") then
		local nova = Instance.new("ProximityPrompt")
		nova.Name = "DojoPrompt"
		nova.ActionText = Texty.DOJO.vyzva
		nova.ObjectText = Texty.DOJO.jmeno
		nova.HoldDuration = 0
		nova.MaxActivationDistance = DOSAH
		nova.RequiresLineOfSight = false
		nova.Triggered:Connect(otevrit)
		nova.Parent = dil
		vyzva = nova
	end
	local smi = not bezi and Sber.dvereSmi(dil)
	if (vyzva :: ProximityPrompt).Enabled ~= smi then
		(vyzva :: ProximityPrompt).Enabled = smi
	end
end

function Dojo.start()
	if not Utoky.zapnuto() then
		return
	end
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		if kreslit then
			kreslit()
		end
	end)
	Sit.zprava("Dojo").OnClientEvent:Connect(function(idTvora: number, idUtoku: string, uroven: number, co: string)
		local tvor, u = najitTvora(idTvora), Utoky.najit(idUtoku)
		if not tvor or not u then
			return
		end
		if co ~= "novy" then
			-- Scena patri jen nove naucenemu utoku; vylepseni se opakuje a okno zustava otevrene
			Zvuky.hrat(if co == "vys" then "level" else "dosed")
			if poUspechu then
				poUspechu(co, idUtoku, uroven)
			end
		else
			zahratScenu(tvor, u, uroven, co)
		end
	end)
	postavit()
	while true do
		obnovitVyzvu()
		task.wait(0.25)
	end
end

return Dojo
