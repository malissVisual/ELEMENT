--!strict
-- Training Dojo (napad autora 24. 12., prototyp Config.PROTOTYP.UTOKY): vyzva Train u vchodu, okno na uceni
-- utoku a kratka scena, ve ktere mazlicek novy utok zkusi na panakovi.
-- Okno (client/Okna): vlevo vybrany utok bezi nazivo na panakovi (client/UkazkaUtoku) a pod nim jsou jeho
-- cisla ted a po vylepseni, vpravo stejne karty utoku jako v souboji (client/KartaUtoku) a ctyri utoky,
-- se kterymi mazlicek (nejdriv partak, sipkami dalsi) jde do areny. Seznam a ceny jsou v Shared.Utoky, rozhoduje Systems/Dojo.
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
local Scenka = require(script.Parent.Parent.Scenka)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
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
local hex = Color3.fromHex
local BILA = Color3.new(1, 1, 1)
local OBECNA = hex("7A6AA8")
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

-- Barva utoku v okne: zivel naplno, obecny utok sedofialova (zadny zivel ji nema)
local function barvaUtoku(id: string, druh: Druhy.Druh): Color3
	local u = Utoky.najit(id)
	local zivel: Druhy.Element? = if u then u.zivel elseif id == "element" then druh.elementy[1] else nil
	return if zivel then Druhy.BARVY_ELEMENTU[zivel] else OBECNA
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

local function postavit()
	local T = Texty.DOJO
	local okno = Okna.nove(OKNO, "TrainingDojo", "Dojo", T.jmeno, 232)
	local prst = okno.prst
	local hlavni = Styl.ram(okno.panel, "Main", 0, 0, 760, 400)
	local zlato = Styl.cip(hlavni, "Gold", 330, -13, 122, 34, Styl.VNITREK, "Zlato", 17)
	local jidlo = Styl.cip(hlavni, "Food", 460, -13, 116, 34, Styl.VNITREK, "bobule", 17)
	local gemy = Styl.cip(hlavni, "Gems", 584, -13, 92, 34, Styl.VNITREK, "Gemy", 17)

	-- Jeviste: vybrany utok bezi na panakovi porad dokola
	local jeviste = Styl.ram(hlavni, "Stage", 14, 44, 324, 200, Color3.new(1, 1, 1), 16)
	jeviste.ClipsDescendants = true
	Styl.obtah(jeviste, Styl.OKRAJ, 2)
	local plocha = Styl.ram(jeviste, "Demo", 0, 0, 324, 200)
	local ukazka = UkazkaUtoku.nova(plocha)
	local stitek = Styl.ram(jeviste, "Pet", 62, 168, 200, 26, Styl.DRAHA, 9)
	stitek.BackgroundTransparency = 0.25
	stitek.ZIndex = 4
	local jmeno = Styl.text(stitek, "Name", 6, 1, 188, 24, 19)
	Styl.obrys(jmeno, 2)
	local prazdno = Styl.text(jeviste, "Empty", 40, 70, 244, 60, 20)
	prazdno.Text = T.zadny
	Styl.obrys(prazdno, 2.5)

	-- Popis vybraneho utoku, jeho cisla ted a po vylepseni a jedno velke tlacitko
	local detail = Styl.ram(hlavni, "Detail", 14, 250, 324, 138, Styl.VNITREK, 14)
	Styl.obtah(detail, Styl.OKRAJ, 2)
	local utokJmeno = Styl.text(detail, "Name", 12, 2, 210, 26, 22, Styl.ZLATA, Enum.TextXAlignment.Left)
	Styl.obrys(utokJmeno, 2)
	local utokZivel = Obrazky.misto(detail, UDim2.fromOffset(302, 16), 24)
	local obecny = Styl.text(detail, "Any", 226, 5, 88, 20, 15, Styl.TEXT, Enum.TextXAlignment.Right)
	obecny.Text = T.obecny
	local popis = Styl.text(detail, "Info", 12, 27, 300, 19, 15, nil, Enum.TextXAlignment.Left)
	Styl.obrys(popis, 1.4)
	local vlastnosti: { { f: Frame, jmeno: TextLabel, cislo: TextLabel } } = {}
	for i = 1, 3 do
		local f = Styl.ram(detail, "Stat" .. i, 10 + (i - 1) * 103, 48, 98, 38, Styl.DRAHA, 8)
		vlastnosti[i] = {
			f = f,
			jmeno = Styl.text(f, "Label", 3, 0, 92, 19, 15, Styl.TLUMENA),
			cislo = Styl.text(f, "Value", 3, 17, 92, 21, 18),
		}
	end
	local koupit = Styl.tlacitko(detail, "Buy", 10, 91, 304, 42, Styl.ZELENA, 19)
	koupit.napis.LayoutOrder = 1
	type Castka = { znak: Frame, text: TextLabel }
	local ceny: { Castka } = {}
	for i, klic in { "Zlato", "bobule", "Gemy" } do
		ceny[i] = { znak = Styl.znak(koupit.obsah, klic, 20, i * 2), text = Styl.volnyText(koupit.obsah, klic .. "Cost", 38, 18, nil, i * 2 + 1) }
		Styl.obrys(ceny[i].text, 1.8)
	end

	-- Karty utoku, ktere se mazlicek muze naucit (nejvys osm: dva zivly po dvou a ctyri obecne)
	type Pecky = { Frame }
	type Polozka = { k: KartaUtoku.Karta, pecky: Pecky, id: string }
	local karty: { Polozka } = {}
	local SLOUPCU = 3
	-- Ctyri utoky, se kterymi jde do souboje: dva vrozene a dva naucene
	type Slot = { b: Styl.Tlacitko, znak: Frame, jmeno: TextLabel, id: string }
	local sloty: { Slot } = {}
	local rada = Styl.text(hlavni, "Hint", 350, 319, 396, 19, 17, Styl.TLUMENA, Enum.TextXAlignment.Left)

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
		local b = Styl.tlacitko(jeviste, if o < 0 then "Previous" else "Next", if o < 0 then 8 else 272, 148, 44, 44, Styl.MODRA, 22)
		b.napis.Text = if o < 0 then "<" else ">"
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
		local b = Styl.tlacitko(hlavni, "Slot" .. i, 348 + (i - 1) * 102, 340, 94, 48, Styl.KARTA, 15)
		b.obsah.Visible = false
		local sl: Slot = {
			b = b,
			znak = Obrazky.misto(b.t, UDim2.fromOffset(17, 22), 26),
			jmeno = Styl.text(b.t, "Name", 32, 3, 59, 38, 15, nil, Enum.TextXAlignment.Left),
			id = "",
		}
		sl.jmeno.TextWrapped = true
		Styl.obrys(sl.jmeno, 1.5)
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

	local function novaKarta(i: number): Polozka
		local w, vyska = KartaUtoku.MALA_W, KartaUtoku.MALA_H
		local k = KartaUtoku.nova(hlavni, "Attack" .. i, true)
		k.t.Position = UDim2.fromOffset(348 + (i - 1) % SLOUPCU * (w + 8) + w / 2, 54 + (i - 1) // SLOUPCU * (vyska + 7) + vyska / 2)
		-- Karta v souboji je klidna, v doju ma plnou barvu zivlu, proto text potrebuje obrys
		for _, t in { k.jmeno, k.ucinek } do
			if not t:FindFirstChildOfClass("UIStroke") then
				Styl.obrys(t, 1.6)
			end
		end
		local seznam: Pecky = {}
		for j = 1, Utoky.NEJVIC_UROVEN do
			seznam[j] = Styl.ram(k.stitek, "Pip" .. j, w - 54 + (j - 1) * 13, 5, 10, 10, Styl.DRAHA, 4)
		end
		local p: Polozka = { k = k, pecky = seznam, id = "" }
		prst(k.t, function()
			if vymena and vymena ~= p.id then
				vymena = nil
			end
			vybratUtok(p.id)
		end)
		return p
	end

	local function kreslitKartu(p: Polozka, u: Utoky.Utok, tvor: Tvor, druh: Druhy.Druh)
		local k = p.k
		p.id = u.id
		KartaUtoku.vzhled(k, u.id, druh)
		local ma = (tvor.utoky or {})[u.id] or 0
		local veSlotu = table.find(tvor.sloty or {}, u.id) ~= nil
		local slaby = ma == 0 and tvor.level < u.od
		local vybrana = u.id == vybranyUtok
		local barva = Styl.KARTA:Lerp(barvaUtoku(u.id, druh), if vybrana then 0.3 else 0.21)
		k.t.BackgroundColor3 = if slaby then barva:Lerp(Styl.VYPNUTA, 0.6) else barva
		k.stitek.BackgroundColor3 = if veSlotu then Styl.ZELENA elseif ma > 0 then Styl.VYLEPSENI else Styl.DRAHA
		k.stitekText.Text = if veSlotu then T.vSouboji elseif ma > 0 then T.umi elseif slaby then T.uroven(u.od) else T.nauc
		k.stitekText.Size = UDim2.fromOffset(if ma > 0 then KartaUtoku.MALA_W - 62 else KartaUtoku.MALA_W - 16, 18)
		for i, f in p.pecky do
			f.Visible = ma > 0
			f.BackgroundColor3 = if i <= ma then Styl.ZLATA else Styl.DRAHA
		end
		k.obtah.Color = if vybrana then Styl.VYBER else Styl.OKRAJ
		k.obtah.Thickness = if vybrana then 3 else 2
	end

	local function kreslitSlot(i: number, tvor: Tvor?, druh: Druhy.Druh?)
		local sl = sloty[i]
		sl.b.t.Visible = druh ~= nil
		if not tvor or not druh then
			sl.id = ""
			return
		end
		sl.id = if i == 1 then "zakladni" elseif i == 2 then "element" else (tvor.sloty or {})[i - 2] or ""
		local plny = sl.id ~= ""
		sl.znak.Visible = plny
		sl.b.t.Active = plny and (vymena == nil or i > 2)
		sl.jmeno.Text = if plny then KartaUtoku.jmeno(sl.id) else T.prazdny
		sl.b.t.BackgroundColor3 = if plny then Styl.KARTA:Lerp(barvaUtoku(sl.id, druh), 0.21) else Styl.VYPNUTA
		if plny then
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
			v.f.Visible = true
			v.jmeno.Text = nazev
			local prvni, druhe = format(a), if b then format(b) else nil
			local lepsi = druhe ~= nil and druhe ~= prvni
			v.cislo.Text = if lepsi then `{prvni} → {druhe}` else prvni
			v.cislo.TextColor3 = if lepsi then hex("9BF0B4") else Styl.TEXT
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
		for i = pouzito + 1, #vlastnosti do
			vlastnosti[i].f.Visible = false
		end
	end

	local function kreslitDetail(tvor: Tvor, druh: Druhy.Druh)
		local id = vybranyUtok
		local u = Utoky.najit(id)
		local ma = (tvor.utoky or {})[id] or 0
		local veSlotu = table.find(tvor.sloty or {}, id) ~= nil
		utokJmeno.Text = KartaUtoku.jmeno(id)
		local barva = barvaUtoku(id, druh)
		Scenka.prechod(detail, Styl.KARTA:Lerp(barva, 0.17), Styl.VNITREK:Lerp(barva, 0.14))
		local zivel: Druhy.Element? = if u then u.zivel elseif id == "element" then druh.elementy[1] else nil
		utokZivel.Visible = zivel ~= nil
		obecny.Visible = u ~= nil and zivel == nil
		if zivel then
			Obrazky.nastav(utokZivel, zivel)
		end
		popis.Text = if u then u.popis elseif id == "element" then Texty.BOJ.zivlem(Druhy.JMENA_ELEMENTU[druh.elementy[1]]) else Texty.UTOK_JISTY

		local cena: Utoky.Cena? = if u and (ma == 0 or veSlotu) then Utoky.cena(u, ma + 1) else nil
		local chybiLevel = cena ~= nil and tvor.level < cena.level
		kreslitCisla(id, u, tvor, druh, ma, ma > 0 and veSlotu and cena ~= nil)
		local mam = { cislo("Zlato"), if stav then stav.jidlo else 0, cislo("Gemy") }
		local dost = true
		local zaJeskyni = cena ~= nil and cena.gemy > 0 and not Gemy.videt() -- treti uroven stoji gemy
		for i, c in ceny do
			local kolik = if cena then (if i == 1 then cena.zlato elseif i == 2 then cena.jidlo else cena.gemy) else 0
			local videt = kolik > 0 and not chybiLevel and not zaJeskyni and vymena ~= id
			c.znak.Visible, c.text.Visible = videt, videt
			c.text.Text = Styl.sCarkami(kolik)
			c.text.TextColor3 = if mam[i] >= kolik then Styl.TEXT else Styl.CHYBI
			dost = dost and mam[i] >= kolik
		end
		if not u then
			koupit.napis.Text = T.vrozeny
			Styl.zapnout(koupit, false, Styl.ZELENA)
		elseif vymena == id then
			koupit.napis.Text = T.zrusit
			Styl.zapnout(koupit, true, Styl.CERVENA)
		elseif ma > 0 and not veSlotu then
			koupit.napis.Text = T.pouzij
			Styl.zapnout(koupit, true, Styl.MODRA)
		elseif not cena then
			koupit.napis.Text = T.nejvys
			Styl.zapnout(koupit, false, Styl.ZELENA)
		elseif chybiLevel then
			koupit.napis.Text = T.odLevelu(cena.level)
			Styl.zapnout(koupit, false, Styl.ZELENA)
		elseif zaJeskyni then
			koupit.napis.Text = Texty.JESKYNE_NEJDRIV
			Styl.zapnout(koupit, false, Styl.ZELENA)
		else
			koupit.napis.Text = if ma == 0 then T.nauc else T.vylepsi
			Styl.zapnout(koupit, dost, Styl.ZELENA)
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
		zlato.Text = Styl.sCarkami(cislo("Zlato"))
		jidlo.Text = Styl.sCarkami(s.jidlo)
		gemy.Text = Styl.sCarkami(cislo("Gemy"))
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		local je = tvor ~= nil and druh ~= nil
		plocha.Visible, stitek.Visible, detail.Visible, rada.Visible = je, je, je, je
		prazdno.Visible = not je
		for _, t in sipky do
			t.Visible = #s.tvorove > 1
		end
		local nabidka: { Utoky.Utok } = {}
		if tvor and druh then
			nabidka = Utoky.proDruh(druh)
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
			jmeno.Text = `{druh.jmeno}  Lv {tvor.level}`
			kreslitDetail(tvor, druh)
			local uroven = math.max((tvor.utoky or {})[vybranyUtok] or 1, 1)
			local klic = `{tvor.id}:{tvor.druh}:{tvor.level}:{vybranyUtok}:{uroven}:{Trenink.stupen(tvor.trenink, "sila")}:{Trenink.stupen(tvor.trenink, "zivoty")}`
			if klic ~= predvadi then
				predvadi = klic
				local barva = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
				Scenka.prechod(jeviste, barva:Lerp(BILA, 0.75), barva:Lerp(BILA, 0.35))
				ukazka.ukaz(tvor.druh, Druhy.faze(tvor.level), tvor.level, vybranyUtok, uroven, tvor.trenink)
			end
		elseif predvadi ~= "" then
			predvadi = ""
			ukazka.zastavit()
		end
		rada.Text = if vymena then T.vyber else T.slotu
		rada.TextColor3 = if vymena then Styl.ZLATA else Styl.TLUMENA
		for i = 1, #sloty do
			kreslitSlot(i, tvor, druh)
		end
		for i = 1, math.max(#nabidka, #karty) do
			local u = nabidka[i]
			if u and tvor and druh then
				local p = karty[i] or novaKarta(i)
				karty[i] = p
				p.k.t.Visible = true
				kreslitKartu(p, u, tvor, druh)
			elseif karty[i] then
				karty[i].k.t.Visible = false
			end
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
			Styl.vyletet(jeviste, 162, 60, T.hotovo(co, if u then u.jmeno else "", uroven), Styl.ZLATA)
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
					sloty[i].b.obtah.Color = if sloty[i].id ~= "" and os.clock() * 2 % 1 < 0.6 then Styl.ZLATA else Styl.OKRAJ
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
	t.TextColor3 = Styl.ZLATA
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
