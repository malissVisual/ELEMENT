--!strict
-- Ukoly u leveho okraje (autor 24. 12.: rada nema byt uprostred, ale v rozbalovacim panelu vlevo). Je to dlazdice
-- se svitkem a cervenym poctem ukolu; klepnuti nebo klavesa Q vysune seznam. Prvni radek je ukol, ktery hrac
-- sleduje (vede k nemu cesta ve svete), pod nim jsou dalsi, ktere si klepnutim muze vzit misto nej.
-- Novackovi se novy ukol na chvili sam vysune. Potom (Odemceni.prvniKroky) panel mlci a sipky vedou jen
-- k ukolu, na ktery hrac v seznamu klepne; druhe klepnuti vedeni zrusi. Splneny se odskrtne a vyleti konfety.
-- Denni ukoly sem nepatri, maji vlastni nastenku vpravo (Controllers/Ukoly).
-- Co je ukol, rozhoduje Controllers/Hud a client/RadyNovinek, texty jsou v Texty.RADY (nadpis, upresneni, citac).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Texty = require(ReplicatedStorage.Shared.Texty)
local Klavesy = require(script.Parent.Klavesy)
local Obrazky = require(script.Parent.Obrazky)
local Odemceni = require(script.Parent.Odemceni)
local Styl = require(script.Parent.Styl)
local Zvuky = require(script.Parent.Controllers.Zvuky)

require(script.Parent.IkonyStavby) -- obrazek "Ukol" (svitek)

local HudRada = {}

export type Ukol = { text: string, obrazek: string }
export type Karta = {
	ram: Frame,
	tlacitko: TextButton,
	klepnout: () -> (), -- vysune nebo schova seznam
	-- Vola se petkrat za sekundu. text = sledovany ukol (nil = zadny), dalsi = ostatni, smi = panel smi byt videt.
	-- Vraci text sledovaneho ukolu, kdyz je panel na obrazovce (pri oslave a schovanem panelu nil).
	obnovit: (text: string?, obrazek: string, smi: boolean, dalsi: { Ukol }) -> string?,
	sledovany: () -> string?, -- nadpis ukolu, ktery si hrac vybral ze seznamu
	pustit: () -> (), -- vybrany ukol uz neplati, vede zase hlavni
}
type Citace = { [string]: number }
type Radek = { t: TextButton, obtah: UIStroke, kostka: Frame, obrazek: Frame, nadpis: TextLabel, detail: TextLabel, zlab: Frame, pruh: Frame, titul: string }

local hex = Color3.fromHex
local DLAZDICE = 58
local PANEL_X, PANEL_W = 72, 316
local HLAVA, RADEK, MEZERA, PATA = 38, 50, 6, 24
local RADKU = 4
local PRECTENO = 6 -- po kolika sekundach se novy ukol sam schova
local PRECTENO_NOVACEK = 9
local PLNI = 3.5 -- hrac uz jde nebo neco otevrel: staci tolik
local ODESEL = 22 -- studu od mista, kde se ukol ukazal
local STABILNI = 0.35 -- tak dlouho musi novy ukol platit, nez vystrida stary (zlato a stav chodi zvlast)
local OSLAVA = 1.5
local PRIPOMENOUT = 45

-- Tyhle ukoly prijdou po splneni klidne znovu se stejnym nadpisem (dalsi parcela, dalsi dil mostu)
local DOKOLA: { [string]: boolean } = { parcel = true, useku = true }
local KONFETY = { Styl.ZLATA, Styl.TYRKYS, hex("FF7AA8"), hex("8BF08B"), Styl.KREM }
local T = Texty.UKOLY_PANEL

local function misto(): Vector3?
	local postava = Players.LocalPlayer.Character
	return if postava then postava:GetPivot().Position else nil
end

local function rozdelit(text: string): (string, string, string)
	local casti = string.split(text, "\n")
	return casti[1], casti[2] or "", casti[3] or ""
end

local function cilZlata(podle: string): number?
	local cil = string.match(podle, "^zlato:(%d+)$")
	return if cil then tonumber(cil) else nil
end

local function postavitRadek(panel: Frame, i: number, klik: (titul: string) -> ()): Radek
	local t = Instance.new("TextButton")
	t.Name = "Quest" .. i
	t.Position = UDim2.fromOffset(8, HLAVA + (i - 1) * (RADEK + MEZERA))
	t.Size = UDim2.fromOffset(PANEL_W - 16, RADEK)
	t.BackgroundColor3 = Styl.KARTA
	t.BorderSizePixel = 0
	t.Text = ""
	t.Visible = false
	t.Parent = panel
	Styl.zaoblit(t, 11)
	local obtah = Styl.obtah(t, Styl.INK, 2)
	local kostka = Styl.ram(t, "Tile", 5, 5, 40, 40, Styl.PANEL, 9)
	local obrazek = Obrazky.misto(kostka, UDim2.fromScale(0.5, 0.5), 32)
	local nadpis = Styl.text(t, "Title", 53, 3, PANEL_W - 78, 23, 20, Styl.KREM, Enum.TextXAlignment.Left)
	local detail = Styl.text(t, "Detail", 53, 25, PANEL_W - 78, 19, 17, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local zlab = Styl.ram(t, "Track", 53, 43, PANEL_W - 82, 4, Styl.INK, 2)
	local pruh = Styl.ram(zlab, "Fill", 0, 0, 0, 4, Styl.ZLATA, 2)
	pruh.Size = UDim2.fromScale(0, 1)
	local r: Radek = { t = t, obtah = obtah, kostka = kostka, obrazek = obrazek, nadpis = nadpis, detail = detail, zlab = zlab, pruh = pruh, titul = "" }
	t.Activated:Connect(function()
		if r.titul ~= "" then
			klik(r.titul)
		end
	end)
	return r
end

function HudRada.postavit(rodic: Frame, citace: () -> Citace): Karta
	local ram = Instance.new("Frame")
	ram.Name = "Rada"
	ram.Position = UDim2.fromOffset(16, 76)
	ram.Size = UDim2.fromOffset(DLAZDICE, DLAZDICE)
	ram.BackgroundTransparency = 1
	ram.Visible = false
	ram.ZIndex = 3
	ram.Parent = rodic

	local barva = Styl.PANEL:Lerp(Styl.AKCENT.Obchod, 0.42)
	local tl = Styl.tlacitko(ram, "Quests", 0, 0, DLAZDICE, DLAZDICE, barva, 18, "Ukol", 40)
	Styl.vystupky(tl.t, barva, DLAZDICE, 2)
	Styl.nastred(tl.t)
	local tecka = Styl.ram(tl.t, "Dot", DLAZDICE - 18, -10, 28, 26, Styl.CERVENA, 13)
	tecka.ZIndex = 6
	Styl.obtah(tecka, Styl.INK, 2.5)
	local pocet = Styl.text(tecka, "Count", 2, 2, 24, 22, 18, Styl.KREM)
	Klavesy.stitek(tl.t, "Q", UDim2.new(0, 2, 1, -4))

	local panel = Styl.ram(ram, "Drawer", PANEL_X, 0, PANEL_W, HLAVA, Styl.PANEL, 14)
	panel.Active = true -- klepnuti do seznamu nema propadnout na ostrov
	panel.Visible = false
	Styl.vystupky(panel, barva, PANEL_W, 5)
	local obtahPanelu = Styl.obtah(panel, Styl.INK, 3)
	local hlava = Styl.text(panel, "Header", 14, 5, PANEL_W - 28, 28, 22, Styl.ZLATA, Enum.TextXAlignment.Left)
	Styl.obrys(hlava, 2)
	local pata = Styl.text(panel, "Hint", 10, 0, PANEL_W - 20, 20, 16, Styl.TLUMENA)
	pata.Text = T.pata

	local sledovany: string? = nil
	local ukazana, celyText, citac, obrazekTed = "", "", "", "" -- sledovany ukol, "" = zadny
	local vedlejsi: { Ukol } = {}
	local naZacatku: Citace = {}
	local kandidat, kandidatOd = "", 0
	local otevreno = false -- hrac si seznam vysunul
	local nahled = false -- novy ukol se vysunul sam
	local videnaS = 0 -- kolik sekund uz je nahled na ocich
	local kde: Vector3? = nil -- odkud hrac vysel
	local bylaSchovana = false -- od ukazani hrac neco otevrel nebo bezela scena
	local slaviDo = 0
	local hotovy: Ukol? = nil -- prave splneny ukol
	local pripomenuto, kyv = 0, 0
	local neprecteno = false
	local minule = os.clock()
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
			local podil = if typeof(zlato) == "number" then math.clamp(zlato / cil, 0, 1) else 0
			radky[1].pruh.Size = UDim2.fromScale(podil, 1)
		end
	end

	-- Prekresli dlazdici a seznam, kdyz se neco zmenilo
	local function kreslit()
		local slavi = hotovy
		local seznam: { Ukol } = {}
		if slavi then
			table.insert(seznam, slavi)
		elseif otevreno or nahled then
			table.insert(seznam, { text = celyText, obrazek = obrazekTed })
			for _, u in if otevreno then vedlejsi else {} do
				if #seznam < RADKU then
					table.insert(seznam, u)
				end
			end
		end
		local popis = `{slavi ~= nil}|{otevreno}|{nahled}|{#vedlejsi}|{ukazana}|{sledovany}`
		for _, u in seznam do
			popis ..= "|" .. u.text .. u.obrazek
		end
		if popis == nakresleno then
			return
		end
		nakresleno = popis
		local ukolu = (if ukazana ~= "" then 1 else 0) + #vedlejsi
		tecka.Visible = ukolu > 0
		pocet.Text = tostring(ukolu)
		local bylVidet = panel.Visible
		panel.Visible = #seznam > 0
		if #seznam == 0 then
			ram.Size = UDim2.fromOffset(DLAZDICE, DLAZDICE)
			return
		end
		hlava.Text = if slavi then T.splneno elseif otevreno then T.nadpis else T.novy
		local radi = otevreno and slavi == nil
		pata.Visible = radi
		local vyska = HLAVA + #seznam * (RADEK + MEZERA) + (if radi then PATA else 2)
		pata.Position = UDim2.fromOffset(10, vyska - PATA)
		panel.Size = UDim2.fromOffset(PANEL_W, vyska)
		ram.Size = UDim2.fromOffset(PANEL_X + PANEL_W, math.max(DLAZDICE, vyska))
		for i, r in radky do
			local u = seznam[i]
			r.t.Visible = u ~= nil
			if u then
				local titul, detail, podle = rozdelit(u.text)
				r.titul = titul
				r.nadpis.RichText = slavi ~= nil
				r.nadpis.Text = if slavi then `<s>{titul}</s>` else titul
				r.nadpis.TextColor3 = if slavi then hex("9BF0B4") else Styl.KREM
				r.detail.Text = if slavi then Texty.RADY.HOTOVO else detail
				r.t.BackgroundColor3 = if i == 1 then Styl.KARTA else Styl.VNITREK
				r.obtah.Color = if slavi then Styl.ZELENA elseif titul == sledovany then Styl.ZLATA else Styl.INK
				r.kostka.BackgroundColor3 = if slavi then Styl.ZELENA else Styl.PANEL
				r.zlab.Visible = i == 1 and slavi == nil and cilZlata(podle) ~= nil
				Obrazky.nastav(r.obrazek, if slavi then "Fajfka" else u.obrazek)
			end
		end
		naplnitPruh()
		if not bylVidet then
			Styl.poskocit(panel, 0.8)
		end
	end

	local function zablesknout(b: Color3)
		obtahPanelu.Color = b
		TweenService:Create(obtahPanelu, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Color = Styl.INK }):Play()
	end

	local function odpocet()
		videnaS, kde, bylaSchovana = 0, misto(), false
		pripomenuto = os.clock()
	end

	local function ukazat(text: string, obrazek: string)
		local titul, _, podle = rozdelit(text)
		ukazana, celyText, citac, obrazekTed = titul, text, podle, obrazek
		naZacatku = citace()
		nahled = Odemceni.prvniKroky() and not otevreno and not videne[titul]
		videne[titul] = true
		odpocet()
		if nahled then
			zablesknout(Styl.ZLATA)
			Styl.poskocit(tl.t, 1.2)
		end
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
		zablesknout(Styl.ZELENA)
		Styl.poskocit(tl.t, 1.3)
		Styl.poskocit(radky[1].kostka, 1.6, 0.06)
		Zvuky.hrat("plod", 1.5)
		local stred = Vector2.new(DLAZDICE / 2, DLAZDICE / 2)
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

	-- Ostatni ukoly: novy rozsviti tecku, splneny se oslavi. Vraci splneny ukol.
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
		tlacitko = tl.t,
		klepnout = function()
			if not ram.Visible or os.clock() < slaviDo then
				return
			end
			Zvuky.hrat("klik")
			Styl.poskocit(tl.t, 0.88)
			otevreno = not (otevreno or nahled)
			nahled = false
			if otevreno then
				neprecteno = false
			end
			odpocet()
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
			local dt = math.min(ted - minule, 0.5)
			minule = ted
			if not smi then
				-- Splneni i dalsi ukol pockaji, az se bude na co divat
				ram.Visible = false
				bylaSchovana = true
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
			local novacek = Odemceni.prvniKroky()
			if nahled then
				videnaS += dt
				local tady, odkud = misto(), kde
				local jde = bylaSchovana or (tady ~= nil and odkud ~= nil and (tady - odkud).Magnitude > ODESEL)
				if videnaS > (if novacek then PRECTENO_NOVACEK else PRECTENO) or (jde and videnaS > PLNI) then
					nahled = false
					pripomenuto = ted
				end
			elseif novacek and not otevreno and ted - pripomenuto > PRIPOMENOUT then
				odpocet()
				nahled = true -- novemu hraci se ukol pripomene cely
				Styl.poskocit(tl.t, 1.15)
			end
			if neprecteno and not otevreno and ted - kyv > 4 then
				kyv = ted
				Styl.poskocit(tecka, 1.5)
			end
			kreslit()
			naplnitPruh()
			return celyText
		end,
	}
end

return HudRada
