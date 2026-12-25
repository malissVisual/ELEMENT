--!strict
-- Ukoly vlevo pod menami. Karta ukazuje ukol, ktery hrac sleduje (vede k nemu cesta ve svete): obrazek, nadpis,
-- jedna veta a u setreni pruh postupu. Klepnuti nebo klavesa Q vedle ni vysune seznam, ve kterem si hrac muze
-- vzit jiny ukol; druhe klepnuti na stejny vedeni zrusi. V rohu karty je, kolik dalsich ukolu ceka ("+3"), u noveho
-- to zcervena. Karta i radky jsou desky z client/Desky, rozmery v bodech navrhu (art/navrh-ui/n_hud.png).
-- Novackovi (Odemceni.prvniKroky) se novy ukol ozve a jednou za cas pripomene. Potom karta mlci a sipky vedou
-- jen k ukolu, na ktery hrac v seznamu klepne. Splneny se odskrtne a vyleti konfety.
-- Denni ukoly sem nepatri, maji vlastni nastenku vpravo (Controllers/Ukoly).
-- Co je ukol, rozhoduje Controllers/Hud a client/RadyNovinek, texty jsou v Texty.RADY (nadpis, upresneni, citac).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Texty = require(ReplicatedStorage.Shared.Texty)
local Desky = require(script.Parent.Desky)
local HudDesky = require(script.Parent.HudDesky)
local HudLista = require(script.Parent.HudLista)
local Klavesy = require(script.Parent.Klavesy)
local Obrazky = require(script.Parent.Obrazky)
local Odemceni = require(script.Parent.Odemceni)
local Pruzina = require(script.Parent.Pruzina)
local Styl = require(script.Parent.Styl)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local HudRada = {}

export type Ukol = { text: string, obrazek: string }
export type Karta = {
	ram: Frame,
	klepnout: () -> (), -- rozbali nebo sbali seznam
	-- Vola se petkrat za sekundu. text = sledovany ukol (nil = zadny), dalsi = ostatni, smi = karta smi byt videt.
	-- Vraci text sledovaneho ukolu, kdyz je karta na obrazovce (pri oslave a schovane karte nil).
	obnovit: (text: string?, obrazek: string, smi: boolean, dalsi: { Ukol }) -> string?,
	sledovany: () -> string?, -- nadpis ukolu, ktery si hrac vybral ze seznamu
	pustit: () -> (), -- vybrany ukol uz neplati, vede zase hlavni
}
type Citace = { [string]: number }
type Radek = { d: Desky.Deska, obsah: Frame, obrazek: Frame, nadpis: TextLabel, detail: TextLabel, znacka: Frame, posun: Pruzina.Pruzina, y: number, titul: string }

local hex = Color3.fromHex
local W, H, HRANA = 330, 104, 10 -- karta a jeji spodni hrana
local TEXT_X, TEXT_W = 88, 232
local RADEK_X, RADEK_H, RADEK_HRANA = W + 16, 62, 8 -- seznam lezi vpravo vedle karty
local KROK, PRST = 76, 44 -- vyska radku i s mezerou; na telefonu vyroste, aby mel aspon 44 px
local RADKU = 4
local STABILNI = 0.35 -- tak dlouho musi novy ukol platit, nez vystrida stary (zlato a stav chodi zvlast)
local OSLAVA = 1.5
local PRIPOMENOUT = 45

-- Tyhle ukoly prijdou po splneni klidne znovu se stejnym nadpisem (dalsi parcela, dalsi dil mostu)
local DOKOLA: { [string]: boolean } = { parcel = true, useku = true }
local KONFETY = { Styl.ZLATA, Styl.TYRKYS, hex("FF7AA8"), hex("8BF08B"), Styl.BILA }
local T = Texty.UKOLY_PANEL

local function rozdelit(text: string): (string, string, string)
	local casti = string.split(text, "\n")
	return casti[1], casti[2] or "", casti[3] or ""
end

local function cilZlata(podle: string): number?
	local cil = string.match(podle, "^zlato:(%d+)$")
	return if cil then tonumber(cil) else nil
end

local function postavitRadek(p: Desky.Platno, i: number, klik: (titul: string) -> ()): Radek
	local d = Desky.deska(p, p.f, "Quest" .. i, RADEK_X, 0, W, RADEK_H, HudDesky.TMAVA, 16, RADEK_HRANA)
	d.t.Visible = false
	local obsah = Desky.ram(d.lic, "Row", 0, 0, W, RADEK_H)
	obsah.ZIndex = 6
	local vlevo = Enum.TextXAlignment.Left
	-- Stejna sipka, jaka hrace vede ve svete
	local znacka = Desky.ikona(obsah, "Sipka", W - 44, 2, 30)
	znacka.Visible = false
	local r: Radek
	r = {
		d = d, obsah = obsah, obrazek = Desky.ikona(obsah, "Ukol", 10, 4, 54),
		nadpis = Desky.napis(p, obsah, "Title", 74, 3, W - 86, 30, 24, vlevo),
		detail = Desky.drobny(p, obsah, "Detail", 75, 32, W - 86, 26, 19, vlevo),
		znacka = znacka, y = 0, titul = "",
		posun = Pruzina.nova(0, function(x: number)
			Desky.dat(d.t, RADEK_X + x, r.y, d.w, d.h)
		end),
	}
	Desky.klik(p, d, function()
		if r.titul ~= "" then
			klik(r.titul)
		end
	end)
	return r
end

function HudRada.postavit(gui: ScreenGui, rodic: Frame, citace: () -> Citace): Karta
	local ram = Desky.ram(rodic, "Rada", 0, 0, 0, 0) -- velikost v px, misto urcuje Hud
	ram.Visible = false
	ram.ZIndex = 3
	local p = HudDesky.platno(ram, "Card", W, H)
	HudDesky.sleduj(gui, function(_: Vector2, m: number)
		Desky.meritko(p, m)
		ram.Size = UDim2.fromOffset(W * m, (H + HRANA) * m)
	end)

	local hlava = Desky.deska(p, p.f, "Quests", 0, 0, W, H, HudDesky.ZELENA, 22, HRANA)
	hlava.t.ZIndex = 2 -- radky seznamu vyjizdeji zpod karty
	local vlevo = Enum.TextXAlignment.Left
	local ikona = HudDesky.ikona(hlava.lic, "Ukol", -12, 0, 96)
	local nadpis = Desky.napis(p, hlava.lic, "Title", TEXT_X, 4, TEXT_W, 36, 27, vlevo)
	local detail = Desky.drobny(p, hlava.lic, "Detail", TEXT_X + 1, 40, TEXT_W - 4, 56, 19, vlevo, 2)
	local zlab = Desky.ram(hlava.lic, "Track", TEXT_X, 92, 210, 7, HudDesky.OBRYS)
	zlab.ZIndex = 6
	local pruh = Desky.ram(zlab, "Fill", 0, 0, 0, 7, Desky.ZLATA)
	local odznak = HudDesky.odznak(p, hlava.lic, "Dot", W + 8, -20)
	Klavesy.stitek(hlava.lic, "Q", UDim2.fromScale(18 / W, 86 / H))

	local sledovany: string? = nil
	local ukazana, celyText, citac, obrazekTed = "", "", "", "" -- sledovany ukol, "" = zadny
	local vedlejsi: { Ukol } = {}
	local naZacatku: Citace = {}
	local kandidat, kandidatOd = "", 0
	local otevreno = false -- hrac si seznam rozbalil
	local slaviDo = 0
	local hotovy: Ukol? = nil -- prave splneny ukol
	local pripomenuto, kyv = 0, 0
	local neprecteno = false
	local videne: { [string]: boolean } = {}
	local znamy: { [string]: { citac: string, od: number } } = {} -- ostatni ukoly a stav citace, kdyz prisly
	local nakresleno = ""

	local kreslit: () -> ()
	local radky: { Radek } = {}
	for i = 1, RADKU do
		radky[i] = postavitRadek(p, i, function(titul: string)
			sledovany = if sledovany == titul then nil else titul
			videne[titul] = true
			kreslit()
		end)
	end
	local konfety: { Frame } = {}
	for i = 1, 10 do
		local k = Desky.ram(p.f, "Confetti", 0, 0, 13, 13, KONFETY[(i - 1) % #KONFETY + 1])
		k.ZIndex = 9
		k.Visible = false
		konfety[i] = k
	end

	local function naplnitPruh()
		local cil = cilZlata(citac)
		if cil then
			local zlato = Players.LocalPlayer:GetAttribute("Zlato")
			local podil = if typeof(zlato) == "number" then math.clamp(zlato / math.max(cil, 1), 0, 1) else 0
			pruh.Size = UDim2.fromScale(podil, 1)
		end
	end

	-- Vyska radku a o kolik nad hornim krajem karty (nejvys 0) zacina seznam, aby skoncil nad dolni listou
	local function misto(): (number, number)
		return math.max(KROK, math.ceil(PRST / p.m)), (HudLista.nahore(gui.AbsoluteSize) - ram.Position.Y.Offset) / p.m
	end

	local svitiDo = 0 -- bily obrys karty
	local function obarvit()
		Desky.podoba(hlava, if hotovy then Desky.ZLATA else HudDesky.ZELENA, os.clock() < svitiDo)
	end

	-- Prekresli kartu a seznam, kdyz se neco zmenilo
	function kreslit()
		local slavi = hotovy
		local rozbaleno = otevreno and slavi == nil
		local krok, dole = misto()
		local vejdeSe = math.clamp((dole + ram.Position.Y.Offset / p.m - HudDesky.NAHORE) // krok, 1, RADKU)
		local seznam: { Ukol } = {}
		if rozbaleno then
			if ukazana ~= "" then
				table.insert(seznam, { text = celyText, obrazek = obrazekTed })
			end
			for _, u in vedlejsi do
				if #seznam < vejdeSe then
					table.insert(seznam, u)
				end
			end
		end
		local ted: Ukol = slavi or { text = celyText, obrazek = obrazekTed }
		local ukolu = (if ukazana ~= "" then 1 else 0) + #vedlejsi
		local od = math.floor(math.min(0, dole - #seznam * krok))
		local popis = `{slavi ~= nil}|{rozbaleno}|{ukolu}|{neprecteno}|{sledovany}|{krok}|{od}|{ted.text}{ted.obrazek}`
		for _, u in seznam do
			popis ..= "|" .. u.text .. u.obrazek
		end
		if popis == nakresleno then
			return
		end
		nakresleno = popis

		local titul, veta, podle = rozdelit(ted.text)
		local maPruh = slavi == nil and not rozbaleno and cilZlata(podle) ~= nil
		nadpis.RichText = slavi ~= nil
		nadpis.Text = if slavi then `<s>{titul}</s>` elseif rozbaleno then T.nadpis else titul
		detail.Text = if slavi then Texty.RADY.HOTOVO elseif rozbaleno then T.pata else veta
		Obrazky.nastav(ikona.f, if slavi then "Fajfka" elseif rozbaleno then "Ukol" else ted.obrazek)
		odznak.ukaz(if slavi == nil and not rozbaleno and ukolu > 1 then `+{ukolu - 1}` else nil, if neprecteno then Desky.CERVENA else HudDesky.MODRA)
		zlab.Visible = maPruh
		obarvit()

		for i, r in radky do
			local u = seznam[i]
			local novy = u ~= nil and not r.d.t.Visible
			r.d.t.Visible = u ~= nil
			if u then
				local jmeno, popisUkolu = rozdelit(u.text)
				local vybrany = jmeno == sledovany
				r.titul = jmeno
				r.nadpis.Text = jmeno
				r.detail.Text = popisUkolu
				r.znacka.Visible = vybrany
				Desky.dat(r.nadpis, 74, 4.4, if vybrany then W - 122 else W - 86, 30)
				Obrazky.nastav(r.obrazek, u.obrazek)
				r.y = od + (i - 1) * krok
				local vyska = krok - RADEK_HRANA - 6
				if r.d.h ~= vyska then
					Desky.velikost(r.d, RADEK_X, r.y, W, vyska)
					Desky.dat(r.obsah, 0, (vyska - RADEK_H) / 2, W, RADEK_H)
					Desky.meritko(p, p.m) -- plocha pro prst podle nove vysky
				end
				Desky.podoba(r.d, if vybrany then HudDesky.MODRA else HudDesky.TMAVA, vybrany)
				if novy then
					-- Radek vyjede zpoza karty
					HudDesky.uklidnit(r.d)
					r.posun.skoc(-60 - 20 * i)
					r.posun.k(0, 30, 0.6)
				else
					Desky.dat(r.d.t, RADEK_X + r.posun.hodnota, r.y, W, vyska)
				end
			end
		end
		naplnitPruh()
	end

	-- Karta se ozve: povyskoci i s obrazkem a na chvili dostane bily obrys
	local function ozvatSe()
		svitiDo = os.clock() + 1.2
		obarvit()
		ikona.skok()
		task.delay(1.25, obarvit)
	end

	local function ukazat(text: string, obrazek: string)
		local titul, _, podle = rozdelit(text)
		ukazana, celyText, citac, obrazekTed = titul, text, podle, obrazek
		naZacatku = citace()
		pripomenuto = os.clock()
		if Odemceni.prvniKroky() and not otevreno and not videne[titul] then
			ozvatSe()
		end
		videne[titul] = true
	end

	local function vzrostl(podle: string, od: number): boolean
		return podle ~= "" and (citace()[podle] or 0) > od
	end

	-- Splnil hrac ukol, ktery sleduje?
	local function splnena(): boolean
		local cil = cilZlata(citac)
		if cil then
			return (citace().zlato or 0) >= cil
		end
		return vzrostl(citac, naZacatku[citac] or 0)
	end

	local function oslavit(u: Ukol)
		slaviDo = os.clock() + OSLAVA
		hotovy = u
		if (rozdelit(u.text)) == sledovany then
			sledovany = nil -- splneny ukol uz nikam nevede, ani kdyby prisel znovu
		end
		videne[(rozdelit(u.text))] = nil -- az prijde priste, zase se predstavi
		kreslit()
		ozvatSe()
		Zvuky.hrat("plod", 1.5)
		local stred = Vector2.new(30, H / 2)
		for i, k in konfety do
			local uhel = i / #konfety * 2 * math.pi
			local kam = stred + Vector2.new(math.cos(uhel) * (74 + i % 3 * 22), math.sin(uhel) * 66)
			Desky.dat(k, stred.X, stred.Y, 13, 13)
			k.Rotation, k.BackgroundTransparency, k.Visible = 0, 0, true
			TweenService:Create(k, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromScale(kam.X / W, kam.Y / H), Rotation = 180 }):Play()
			TweenService:Create(k, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4), { Position = UDim2.fromScale(kam.X / W, (kam.Y + 42) / H), BackgroundTransparency = 1 }):Play()
		end
		task.delay(0.85, function()
			for _, k in konfety do
				k.Visible = false
			end
		end)
	end

	-- Ostatni ukoly: novy zacerveni pocet, splneny se oslavi. Vraci splneny ukol.
	local minulyDalsi: { [string]: Ukol } = {}
	local function srovnatVedlejsi(dalsi: { Ukol }, hlavni: string): Ukol?
		local ted: { [string]: Ukol } = {}
		for _, u in dalsi do
			local titul, _, podle = rozdelit(u.text)
			ted[titul] = u
			if not znamy[titul] then
				znamy[titul] = { citac = podle, od = citace()[podle] or 0 }
				neprecteno = Odemceni.prvniKroky()
			end
		end
		local splneny: Ukol? = nil
		for titul, u in minulyDalsi do
			if not ted[titul] and titul ~= hlavni then
				local z = znamy[titul]
				if z and vzrostl(z.citac, z.od) then
					splneny = u
				end
				znamy[titul] = nil
			end
		end
		minulyDalsi = ted
		vedlejsi = dalsi
		return splneny
	end

	local function klepnout()
		if not ram.Visible or os.clock() < slaviDo then
			return
		end
		otevreno = not otevreno
		neprecteno = false
		pripomenuto = os.clock()
		kreslit()
	end
	Desky.klik(p, hlava, klepnout, ikona.nad)

	return {
		ram = ram,
		klepnout = function()
			Zvuky.hrat("klik") -- klavesa Q; tlacitku ho hraje Controllers/Zvuky
			klepnout()
		end,
		sledovany = function(): string?
			return sledovany
		end,
		pustit = function()
			sledovany = nil
		end,
		obnovit = function(text: string?, obrazek: string, smi: boolean, dalsi: { Ukol }): string?
			local ted = os.clock()
			if not smi then
				-- Splneni i dalsi ukol pockaji, az se bude na co divat
				ram.Visible = false
				return nil
			end
			if ted < slaviDo then
				ram.Visible = true
				return nil
			end
			if hotovy then
				hotovy = nil
				ukazana, celyText, citac = "", "", "" -- oslava dobehla
			end
			local novy = if text then (rozdelit(text)) else ""
			local splneny = srovnatVedlejsi(dalsi, novy)
			if splneny then
				ram.Visible = true
				oslavit(splneny)
				return nil
			end
			if novy ~= ukazana then
				if novy ~= kandidat then
					kandidat, kandidatOd = novy, ted
				end
				if ukazana ~= "" then
					if ted - kandidatOd < STABILNI and sledovany ~= novy then
						ram.Visible = true
						return celyText
					end
					if splnena() then
						ram.Visible = true
						oslavit({ text = celyText, obrazek = obrazekTed })
						return nil
					end
				end
				if text and novy ~= "" then
					ukazat(text, obrazek)
				else
					ukazana, celyText, citac = "", "", ""
				end
			else
				kandidat = novy
				if DOKOLA[citac] and splnena() then
					ram.Visible = true
					oslavit({ text = celyText, obrazek = obrazekTed })
					return nil
				end
				if text then
					celyText, obrazekTed = text, obrazek -- stejny ukol s jinym cislem (kolik zlata jeste chybi)
				end
			end
			ram.Visible = ukazana ~= ""
			if ukazana == "" then
				return nil
			end
			if not otevreno and Odemceni.prvniKroky() and ted - pripomenuto > PRIPOMENOUT then
				pripomenuto = ted
				ozvatSe()
			end
			if neprecteno and not otevreno and ted - kyv > 4 then
				kyv = ted
				odznak.skok()
			end
			kreslit()
			naplnitPruh()
			return celyText
		end,
	}
end

return HudRada
