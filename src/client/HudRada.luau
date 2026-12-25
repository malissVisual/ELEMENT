--!strict
-- Ukoly vlevo pod menami. Karta ukazuje ukol, ktery hrac sleduje (vede k nemu cesta ve svete): obrazek, nadpis,
-- jedna veta a u setreni pruh postupu. Klepnuti nebo klavesa Q pod ni rozbali seznam, ve kterem si hrac muze
-- vzit jiny ukol; druhe klepnuti na stejny vedeni zrusi. Vpravo pod Q je, kolik dalsich ukolu ceka ("+3"), u noveho
-- to zcervena.
-- Novackovi (Odemceni.prvniKroky) se novy ukol ozve a jednou za cas pripomene. Potom karta mlci a sipky vedou
-- jen k ukolu, na ktery hrac v seznamu klepne. Splneny se odskrtne a vyleti konfety.
-- Denni ukoly sem nepatri, maji vlastni nastenku vpravo (Controllers/Ukoly).
-- Co je ukol, rozhoduje Controllers/Hud a client/RadyNovinek, texty jsou v Texty.RADY (nadpis, upresneni, citac).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Texty = require(ReplicatedStorage.Shared.Texty)
local HudLista = require(script.Parent.HudLista)
local Klavesy = require(script.Parent.Klavesy)
local Obrazky = require(script.Parent.Obrazky)
local Odemceni = require(script.Parent.Odemceni)
local Styl = require(script.Parent.Styl)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local HudRada = {}

export type Ukol = { text: string, obrazek: string }
export type Karta = {
	ram: Frame,
	tlacitko: TextButton,
	klepnout: () -> (), -- rozbali nebo sbali seznam
	-- Vola se petkrat za sekundu. text = sledovany ukol (nil = zadny), dalsi = ostatni, smi = karta smi byt videt.
	-- Vraci text sledovaneho ukolu, kdyz je karta na obrazovce (pri oslave a schovane karte nil).
	obnovit: (text: string?, obrazek: string, smi: boolean, dalsi: { Ukol }) -> string?,
	sledovany: () -> string?, -- nadpis ukolu, ktery si hrac vybral ze seznamu
	pustit: () -> (), -- vybrany ukol uz neplati, vede zase hlavni
}
type Citace = { [string]: number }
type Radek = { t: TextButton, obrazek: Frame, nadpis: TextLabel, detail: TextLabel, znacka: Frame, titul: string }

local hex = Color3.fromHex
HudRada.SIRKA = 276 -- konci na delici lince pred gemy
local W = HudRada.SIRKA
local HLAVA, HLAVA_PRUH = 58, 68 -- vyska karty bez pruhu a s pruhem postupu
local RADEK, PRST = 50, 44 -- vyska radku seznamu; na telefonu vyroste, aby mel aspon 44 px
local TEXT_X = 54
local TEXT_W = W - TEXT_X - 10
local ODZNAK_W = 28 -- stitek s poctem dalsich ukolu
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

local function plochaTlacitka(rodic: Frame, jmeno: string, vyska: number): TextButton
	local t = Instance.new("TextButton")
	t.Name = jmeno
	t.Size = UDim2.fromOffset(W, vyska)
	t.BackgroundColor3 = Styl.VYBRANA
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Parent = rodic
	return t
end

local function postavitRadek(panel: Frame, i: number, klik: (titul: string) -> ()): Radek
	local t = plochaTlacitka(panel, "Quest" .. i, RADEK)
	t.Visible = false
	Styl.zaoblit(t, Styl.ROH) -- vybrany radek ma plochu, posledni lezi v rohu karty
	local linka = Styl.ram(t, "Line", 0, -1, W, 2, Styl.OKRAJ)
	linka.BackgroundTransparency = 0.4
	local obrazek = Obrazky.misto(t, UDim2.new(0, 26, 0.5, 0), 32)
	local nadpis = Styl.text(t, "Title", TEXT_X, 0, TEXT_W, 22, 18, Styl.TEXT, Enum.TextXAlignment.Left)
	nadpis.Position = UDim2.new(0, TEXT_X, 0.5, -21)
	local detail = Styl.text(t, "Detail", TEXT_X, 0, TEXT_W, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	detail.Position = UDim2.new(0, TEXT_X, 0.5, 1)
	-- Stejna sipka, jaka hrace vede ve svete
	local znacka = Obrazky.ikona(t, "Sipka", UDim2.new(1, -20, 0.5, 0), 22)
	znacka.Visible = false
	local r: Radek = { t = t, obrazek = obrazek, nadpis = nadpis, detail = detail, znacka = znacka, titul = "" }
	t.Activated:Connect(function()
		if r.titul ~= "" then
			klik(r.titul)
		end
	end)
	return r
end

function HudRada.postavit(rodic: Frame, citace: () -> Citace): Karta
	local ram = Styl.ram(rodic, "Rada", 0, 0, W, HLAVA)
	ram.Visible = false
	ram.ZIndex = 3

	local panel = Styl.ram(ram, "Drawer", 0, 0, W, HLAVA, Styl.PANEL, Styl.ROH)
	panel.Active = true -- klepnuti do karty nema propadnout na ostrov
	Styl.podlozka(panel)
	Styl.stin(panel)
	local obtahKarty = Styl.obtah(panel, Styl.OKRAJ, 3, true)

	-- Tlacitko lezi v ram, aby jeho plocha pro prst smela presahnout kartu
	local hlava = plochaTlacitka(ram, "Quests", HLAVA)
	local ikona = Obrazky.misto(hlava, UDim2.fromOffset(26, HLAVA / 2), 38)
	local nadpis = Styl.text(panel, "Title", TEXT_X, 6, TEXT_W - 24, 25, 19, Styl.TEXT, Enum.TextXAlignment.Left)
	local detail = Styl.text(panel, "Detail", TEXT_X, 30, TEXT_W, 21, 17, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local zlab = Styl.ram(panel, "Track", TEXT_X, 54, TEXT_W, 6, Styl.DRAHA, 3)
	local pruh = Styl.ram(zlab, "Fill", 0, 0, 0, 6, Styl.ZELENA, 3)
	-- Stoji stranou od obrazku: u hnizda s vejci by cislo vypadalo jako pocet vajec
	local odznak = Styl.ram(hlava, "Dot", W - 10, 41, ODZNAK_W, 20, Styl.VYBRANA, 5)
	odznak.AnchorPoint = Vector2.new(1, 0.5)
	odznak.ZIndex = 6
	local pocet = Styl.text(odznak, "Count", 0, 0, ODZNAK_W, 20, 16)
	Klavesy.stitek(hlava, "Q", UDim2.fromOffset(W - 19, 18))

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

	local radky: { Radek } = {}
	for i = 1, RADKU do
		radky[i] = postavitRadek(panel, i, function(titul: string)
			Zvuky.hrat("klik")
			sledovany = if sledovany == titul then nil else titul
			videne[titul] = true
			nakresleno = ""
		end)
	end
	local konfety: { Frame } = {}
	for i = 1, 10 do
		local k = Styl.ram(ram, "Confetti", 0, 0, 9, 9, KONFETY[(i - 1) % #KONFETY + 1], 2)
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

	-- Vyska radku a kolik se jich vejde nad dolni listu
	local function misto(): (number, number)
		local mera = rodic:FindFirstChildOfClass("UIScale")
		local vyska = math.max(RADEK, math.ceil(PRST / math.max(if mera then mera.Scale else 1, 0.25)))
		local dole = rodic.Size.Y.Offset - HudLista.VYSKA - HudLista.ODSPODU - 8
		return vyska, math.clamp((dole - ram.Position.Y.Offset - HLAVA) // vyska, 1, RADKU)
	end

	-- Prekresli kartu a seznam, kdyz se neco zmenilo
	local function kreslit()
		local slavi = hotovy
		local rozbaleno = otevreno and slavi == nil
		local radek, vejdeSe = misto()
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
		local popis = `{slavi ~= nil}|{rozbaleno}|{ukolu}|{neprecteno}|{sledovany}|{radek}|{ted.text}{ted.obrazek}`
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
		nadpis.TextColor3 = if slavi then Styl.ZELENA else Styl.TEXT
		detail.Text = if slavi then Texty.RADY.HOTOVO elseif rozbaleno then T.pata else veta
		Obrazky.nastav(ikona, if slavi then "Fajfka" elseif rozbaleno then "Ukol" else ted.obrazek)
		odznak.Visible = slavi == nil and not rozbaleno and ukolu > 1
		odznak.BackgroundColor3 = if neprecteno then Styl.CERVENA else Styl.VYBRANA
		pocet.Text = `+{ukolu - 1}`
		detail.Size = UDim2.fromOffset(if odznak.Visible then TEXT_W - ODZNAK_W - 8 else TEXT_W, 21)
		zlab.Visible = maPruh

		local vyskaHlavy = if maPruh then HLAVA_PRUH else HLAVA
		local vyska = vyskaHlavy + #seznam * radek
		hlava.Size = UDim2.fromOffset(W, vyskaHlavy)
		panel.Size = UDim2.fromOffset(W, vyska)
		ram.Size = UDim2.fromOffset(W, vyska)
		for i, r in radky do
			local u = seznam[i]
			r.t.Visible = u ~= nil
			if u then
				local jmeno, popisUkolu = rozdelit(u.text)
				local vybrany = jmeno == sledovany
				r.titul = jmeno
				r.nadpis.Text = jmeno
				r.detail.Text = popisUkolu
				r.t.Position = UDim2.fromOffset(0, vyskaHlavy + (i - 1) * radek)
				r.t.Size = UDim2.fromOffset(W, radek)
				r.t.BackgroundTransparency = if vybrany then 0 else 1
				r.znacka.Visible = vybrany
				local sirka = if vybrany then TEXT_W - 24 else TEXT_W
				r.nadpis.Size = UDim2.fromOffset(sirka, 22)
				r.detail.Size = UDim2.fromOffset(sirka, 20)
				Obrazky.nastav(r.obrazek, u.obrazek)
			end
		end
		naplnitPruh()
	end

	-- Karta se ozve: obrazek poskoci a okraj na chvili zesvetli
	local function ozvatSe(barva: Color3, skok: number)
		obtahKarty.Color = barva
		HudLista.zhasnout(obtahKarty, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In))
		Styl.poskocit(ikona, skok)
	end

	local function ukazat(text: string, obrazek: string)
		local titul, _, podle = rozdelit(text)
		ukazana, celyText, citac, obrazekTed = titul, text, podle, obrazek
		naZacatku = citace()
		pripomenuto = os.clock()
		if Odemceni.prvniKroky() and not otevreno and not videne[titul] then
			ozvatSe(Styl.BILA, 1.4)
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
		ozvatSe(Styl.ZELENA, 1.6)
		Zvuky.hrat("plod", 1.5)
		local stred = Vector2.new(26, HLAVA / 2)
		for i, k in konfety do
			local uhel = i / #konfety * 2 * math.pi
			local kam = stred + Vector2.new(math.cos(uhel) * (46 + i % 3 * 14), math.sin(uhel) * 40)
			k.Position = UDim2.fromOffset(stred.X, stred.Y)
			k.Rotation, k.BackgroundTransparency, k.Visible = 0, 0, true
			TweenService:Create(k, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(kam.X, kam.Y), Rotation = 180 }):Play()
			TweenService:Create(k, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4), { Position = UDim2.fromOffset(kam.X, kam.Y + 26), BackgroundTransparency = 1 }):Play()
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

	return {
		ram = ram,
		tlacitko = hlava,
		klepnout = function()
			if not ram.Visible or os.clock() < slaviDo then
				return
			end
			Zvuky.hrat("klik")
			otevreno = not otevreno
			neprecteno = false
			pripomenuto = os.clock()
			kreslit()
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
				ozvatSe(Styl.BILA, 1.4)
			end
			if neprecteno and not otevreno and ted - kyv > 4 then
				kyv = ted
				Styl.poskocit(odznak, 1.4)
			end
			kreslit()
			naplnitPruh()
			return celyText
		end,
	}
end

return HudRada
