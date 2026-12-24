--!strict
-- Rada na hlavni obrazovce (24. 12.): uzka karta s obrazkem cile a dvema kratkymi radky. Nova rada prijede
-- rozbalena. Kdyz si ji hrac precetl, zacal ji plnit nebo ji uz jednou videl, sbali se na stitek s nadpisem;
-- klepnuti ji rozbali a zase sbali. Splnena rada se odskrtne, vyleti konfety a teprve potom prijde dalsi.
-- Co radit rozhoduje Controllers/Hud, texty jsou v Texty.RADY (nadpis, upresneni, citac splneni).
-- Ramecek se jmenuje "Rada" a jeho velikost nikdy nepruzi: pod nej se radi pruhy (client/Pruhy).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local HudRada = {}

export type Karta = {
	ram: Frame,
	tlacitko: TextButton,
	klepnout: () -> (), -- rozbali nebo sbali
	-- Vola se petkrat za sekundu. text = co ted radit (nil = nic), smi = je rada na ocich.
	-- Vraci text, ktery hrac prave vidi (pri oslave a schovane rade nil).
	obnovit: (text: string?, obrazek: string, smi: boolean) -> string?,
	rozbalena: () -> boolean,
}
type Citace = { [string]: number }

local hex = Color3.fromHex
local SIRKA, VYSKA, VYSKA_PRUHU = 340, 56, 62 -- karta; s pruhem setreni je o kousek vyssi
local STITEK, STITEK_PRUHU = 36, 40
local PRECTENO = 9 -- po kolika sekundach se rada sama sbali
local PLNI = 3.5 -- hrac uz jde nebo neco otevrel: staci tolik
local ODESEL = 22 -- studu od mista, kde se rada ukazala
local STABILNI = 0.35 -- tak dlouho musi nova rada platit, nez vystrida starou (zlato a stav chodi zvlast)
local OSLAVA = 1.25
local PRIPOMENOUT = 45

-- Kostka pod obrazkem ma barvu dlazdice v dolni liste, ktere se rada tyka
local BARVY: { [string]: Color3 } = {
	Build = hex("1CB2B5"), Obchod = hex("24AD69"), Farma = hex("C8963C"), Sbirka = hex("5096EB"), Souboj = hex("EB645A"),
	Hrad = hex("3CAAC8"), Hnizdo = hex("3CAAC8"), Krizeni = hex("C85AC8"), Zlato = hex("B9801F"), Most = hex("9A6B3E"),
	Zamek = hex("6E7F9C"), Pristav = hex("398E89"), Domu = hex("398E89"), Krumpac = hex("B0743A"),
	Mavani = hex("E07A9B"), Fajfka = hex("7D5BD0"),
}
-- Tyhle rady prijdou po splneni klidne znovu se stejnym nadpisem (dalsi parcela, dalsi dil mostu)
local DOKOLA: { [string]: boolean } = { parcel = true, useku = true }
local KONFETY = { Styl.ZLATA, Styl.TYRKYS, hex("FF7AA8"), hex("8BF08B"), Styl.KREM }

local function misto(): Vector3?
	local postava = Players.LocalPlayer.Character
	return if postava then postava:GetPivot().Position else nil
end

function HudRada.postavit(rodic: Frame, y: number, citace: () -> Citace): Karta
	local ram = Instance.new("Frame")
	ram.Name = "Rada"
	ram.AnchorPoint = Vector2.new(0.5, 0)
	ram.Position = UDim2.new(0.5, 12, 0, y)
	ram.Size = UDim2.fromOffset(SIRKA, VYSKA)
	ram.BackgroundTransparency = 1
	ram.Visible = false
	ram.Parent = rodic

	local t = Instance.new("TextButton")
	t.Name = "Card"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromOffset(SIRKA, VYSKA)
	t.BackgroundColor3 = Styl.PANEL -- plny podklad: cedule a jmenovky ze sveta skrz radu neprosvitaji
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Parent = ram
	Styl.zaoblit(t, 14)
	Styl.okraj(t, VYSKA, 4)
	local obtah = Styl.obtah(t, Styl.INK, 3)
	local kostka = Styl.ram(t, "Tile", 6, 6, 44, 42, BARVY.Build, 11)
	Styl.obtah(kostka, Styl.INK, 2)
	local obrazekRady = Obrazky.misto(kostka, UDim2.fromScale(0.5, 0.5), 36)
	obrazekRady.Size = UDim2.fromScale(0.84, 0.88)
	local nadpis = Styl.text(t, "Title", 60, 4, SIRKA - 72, 25, 21, Styl.KREM, Enum.TextXAlignment.Left)
	local upresneni = Styl.text(t, "Detail", 60, 28, SIRKA - 72, 20, 17, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local zlab = Styl.ram(t, "Track", 60, 50, SIRKA - 72, 6, Styl.INK, 3)
	local pruh = Styl.ram(zlab, "Fill", 0, 0, 0, 6, Styl.ZLATA, 3)
	pruh.Size = UDim2.fromScale(0, 1)
	local konfety: { Frame } = {}
	for i = 1, 10 do
		local k = Styl.ram(ram, "Confetti", 0, 0, 9, 9, KONFETY[(i - 1) % #KONFETY + 1], 2)
		k.ZIndex = 5
		k.Visible = false
		konfety[i] = k
	end

	local ukazana = "" -- nadpis rady na karte, "" = nic
	local celyText = ""
	local citac = "" -- treti radek rady: podle ceho se pozna splneni
	local cilZlata: number? = nil
	local naZacatku: Citace = {}
	local kandidat, kandidatOd = "", 0
	local rozbalena = true
	local videnaS = 0 -- kolik sekund uz je rozbalena na ocich
	local kde: Vector3? = nil -- odkud hrac vysel
	local bylaSchovana = false -- od ukazani rady hrac neco otevrel nebo bezela scena
	local slaviDo = 0
	local pripomenuto = 0
	local minule = os.clock()
	local videne: { [string]: boolean } = {}
	local pohyby: { Tween } = {}

	local function rozdelit(text: string): (string, string, string)
		local casti = string.split(text, "\n")
		return casti[1], casti[2] or "", casti[3] or ""
	end

	-- Rozlozeni karty nebo stitku. hned = bez pohybu.
	local function rozlozit(hned: boolean)
		local maPruh = cilZlata ~= nil
		local w, h: number
		if rozbalena then
			w, h = SIRKA, if maPruh then VYSKA_PRUHU else VYSKA
		else
			w, h = math.clamp((utf8.len(nadpis.Text) or #nadpis.Text) * 10.5 + 56, 130, 290), if maPruh then STITEK_PRUHU else STITEK
		end
		ram.Size = UDim2.fromOffset(w, h)
		upresneni.Visible = rozbalena
		upresneni.TextTransparency = 0
		zlab.Visible = maPruh
		zlab.Position = UDim2.fromOffset(if rozbalena then 60 else 42, if rozbalena then 49 else 29)
		zlab.Size = UDim2.fromOffset(w - (if rozbalena then 74 else 54), if rozbalena then 6 else 4)
		local cile: { { prvek: GuiObject, kam: UDim2, velky: UDim2 } } = {
			{ prvek = t, kam = UDim2.fromScale(0.5, 0.5), velky = UDim2.fromOffset(w, h) },
			{ prvek = kostka, kam = if rozbalena then UDim2.fromOffset(6, 6) else UDim2.fromOffset(5, 4), velky = if rozbalena then UDim2.fromOffset(44, h - 14) else UDim2.fromOffset(29, h - 10) },
			{ prvek = nadpis, kam = if rozbalena then UDim2.fromOffset(60, 4) else UDim2.fromOffset(43, 3), velky = if rozbalena then UDim2.fromOffset(w - 72, 25) else UDim2.fromOffset(w - 53, 25) },
		}
		for _, p in pohyby do
			p:Cancel() -- nedobehla zmena by novou velikost prepsala
		end
		table.clear(pohyby)
		for _, c in cile do
			if hned then
				c.prvek.Position, c.prvek.Size = c.kam, c.velky
			else
				local p = TweenService:Create(c.prvek, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = c.kam, Size = c.velky })
				table.insert(pohyby, p)
				p:Play()
			end
		end
		if rozbalena and not hned then
			upresneni.TextTransparency = 1
			TweenService:Create(upresneni, TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.1), { TextTransparency = 0 }):Play()
		end
	end

	local function sbalit(ano: boolean)
		if rozbalena == not ano then
			return
		end
		rozbalena = not ano
		videnaS, kde, bylaSchovana = 0, misto(), false
		pripomenuto = os.clock()
		if ano then
			videne[ukazana] = true
		end
		rozlozit(false)
	end

	local function zablesknout(barva: Color3)
		obtah.Color = barva
		TweenService:Create(obtah, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Color = Styl.INK }):Play()
	end

	local function naplnitPruh(hned: boolean)
		local cil = cilZlata
		if not cil then
			return
		end
		local zlato = Players.LocalPlayer:GetAttribute("Zlato")
		local podil = if typeof(zlato) == "number" then math.clamp(zlato / cil, 0, 1) else 0
		if hned then
			pruh.Size = UDim2.fromScale(podil, 1)
		elseif math.abs(pruh.Size.X.Scale - podil) > 0.002 then
			TweenService:Create(pruh, TweenInfo.new(0.18), { Size = UDim2.fromScale(podil, 1) }):Play()
		end
	end

	local function ukazat(text: string, obrazek: string)
		local titul, detail, podle = rozdelit(text)
		ukazana, celyText = titul, text
		local cil = string.match(podle, "^zlato:(%d+)$")
		cilZlata = if cil then tonumber(cil) else nil
		citac = podle
		naZacatku = citace()
		nadpis.RichText = false
		nadpis.Text, nadpis.TextColor3 = titul, Styl.KREM
		upresneni.Text = detail
		kostka.BackgroundColor3 = BARVY[obrazek] or BARVY.Build
		Obrazky.nastav(obrazekRady, obrazek)
		rozbalena = not videne[titul]
		videnaS, kde, bylaSchovana = 0, misto(), false
		pripomenuto = os.clock()
		naplnitPruh(true)
		rozlozit(true)
		Styl.poskocit(t, if rozbalena then 0.7 else 0.85)
		Styl.poskocit(kostka, 1.35, 0.08)
		if rozbalena then
			zablesknout(Styl.ZLATA)
		end
	end

	-- Splnil hrac radu, kterou ma na karte?
	local function splnena(): boolean
		if citac == "" then
			return false
		end
		local ted = citace()
		local cil = cilZlata
		if cil then
			return (ted.zlato or 0) >= cil
		end
		return (ted[citac] or 0) > (naZacatku[citac] or 0)
	end

	local function oslavit()
		slaviDo = os.clock() + OSLAVA
		videne[ukazana] = nil -- az prijde priste, zase se predstavi cela
		Obrazky.nastav(obrazekRady, "Fajfka")
		kostka.BackgroundColor3 = Styl.ZELENA
		nadpis.RichText = true
		nadpis.Text = `<s>{ukazana}</s>`
		nadpis.TextColor3 = hex("9BF0B4")
		upresneni.Text = Texty.RADY.HOTOVO
		if cilZlata then
			pruh.Size = UDim2.fromScale(1, 1)
		end
		Styl.poskocit(t, 1.14)
		Styl.poskocit(kostka, 1.7, 0.06)
		zablesknout(Styl.ZELENA)
		Zvuky.hrat("plod", 1.5)
		local stred = Vector2.new(if rozbalena then 28 else 20, ram.Size.Y.Offset / 2)
		for i, k in konfety do
			local uhel = i / #konfety * 2 * math.pi
			local kam = stred + Vector2.new(math.cos(uhel) * (46 + i % 3 * 14), math.sin(uhel) * 34)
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

	return {
		ram = ram,
		tlacitko = t,
		klepnout = function()
			if ukazana ~= "" and os.clock() >= slaviDo then
				sbalit(rozbalena)
			end
		end,
		rozbalena = function(): boolean
			return ram.Visible and rozbalena and os.clock() >= slaviDo
		end,
		obnovit = function(text: string?, obrazek: string, smi: boolean): string?
			local ted = os.clock()
			local dt = math.min(ted - minule, 0.5)
			minule = ted
			if not smi then
				-- Splneni i dalsi rada pockaji, az se bude na co divat
				ram.Visible = false
				bylaSchovana = true
				return nil
			end
			if ted < slaviDo then
				ram.Visible = true
				return nil
			end
			if slaviDo > 0 then
				slaviDo, ukazana, celyText = 0, "", "" -- oslava dobehla, karta je volna
			end
			local novy = if text then (rozdelit(text)) else ""
			if novy ~= ukazana then
				if novy ~= kandidat then
					kandidat, kandidatOd = novy, ted
				end
				if ukazana ~= "" then
					if ted - kandidatOd < STABILNI then
						ram.Visible = true
						return celyText
					end
					if splnena() then
						ram.Visible = true
						oslavit()
						return nil
					end
				end
				if text and novy ~= "" then
					ukazat(text, obrazek)
				else
					ukazana, celyText = "", ""
				end
			else
				kandidat = novy
				if DOKOLA[citac] and splnena() then
					ram.Visible = true
					oslavit()
					return nil
				end
				if text and text ~= celyText then
					-- Stejna rada s jinym cislem (kolik zlata jeste chybi)
					celyText = text
					local _, detail = rozdelit(text)
					upresneni.Text = detail
				end
			end
			ram.Visible = ukazana ~= ""
			if ukazana == "" then
				return nil
			end
			naplnitPruh(false)
			if rozbalena then
				videnaS += dt
				local tady, odkud = misto(), kde
				local jde = bylaSchovana or (tady ~= nil and odkud ~= nil and (tady - odkud).Magnitude > ODESEL)
				if videnaS > PRECTENO or (jde and videnaS > PLNI) then
					sbalit(true)
				end
			elseif ted - pripomenuto > PRIPOMENOUT then
				pripomenuto = ted
				Styl.poskocit(t, 1.12)
				zablesknout(Styl.ZLATA)
			end
			return celyText
		end,
	}
end

return HudRada
