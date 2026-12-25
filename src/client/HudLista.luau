--!strict
-- Dolni lista hlavni obrazovky (navrh art/navrh-ui/n_hud.png): sedm barevnych kostek, ktere otviraji Build a okna.
-- Pets a Battle jsou vetsi. Ikona precniva nad kostku, pod ni je nazev. Cerveny odznak rika, kolik veci uvnitr ceka.
-- Zamcena kostka je seda s malym zamkem, dokud hrac nema budovu, ke ktere patri; klik i na ni otevre okno,
-- to rekne, co chybi. Sipka ukazuje na kostku, kterou prave radi ukol vlevo.
-- Novy hrac ma kostky postupne: ostatni se rozestoupi a nova mezi ne vyskoci zdola (client/Odemceni).
-- Kdy je lista videt a co se stane po kliknuti, urcuje Controllers/Hud.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Desky = require(script.Parent.Desky)
local HudDesky = require(script.Parent.HudDesky)
local Klavesy = require(script.Parent.Klavesy)
local Pruzina = require(script.Parent.Pruzina)

local HudLista = {}

export type Polozka = { jmeno: string, text: string, klavesa: string? } -- klavesa = stitek zkratky (client/Klavesy)
export type Lista = {
	ram: Frame,
	ukazat: (videt: boolean) -> (),
	otevrena: (jmeno: string?) -> (), -- bily obrys kostky, jejiz okno je otevrene
	odznak: (jmeno: string, popis: string?) -> (), -- pocet nebo vykricnik, nil = nic neceka
	zamknout: (jmeno: string, ano: boolean) -> (),
	pridat: (jmeno: string, slavit: boolean) -> (), -- kostka se poprve ukaze (do te doby v liste neni)
	radit: (jmeno: string?) -> (), -- kam ukazuje sipka
	tik: () -> (),
}
type Bunka = {
	d: Desky.Deska, ikona: HudDesky.Ikona, odznak: HudDesky.Odznak, zamek: Frame,
	x: Pruzina.Pruzina, y: Pruzina.Pruzina, -- misto v liste a o kolik je kostka pod nim
	barva: Color3,
	zamceno: boolean?, otevrena: boolean,
	sviti: number, -- poradi zvyrazneni, 0 = nesviti
}

local hex = Color3.fromHex
local VZHLED: { [string]: { ikona: string, barva: Color3, velka: boolean? } } = {
	Build = { ikona = "Build", barva = hex("E2892A") },
	Obchod = { ikona = "Obchod", barva = hex("D9A11E") },
	Farma = { ikona = "Farma", barva = hex("4FA634") },
	Sbirka = { ikona = "Sbirka", barva = HudDesky.MODRA, velka = true },
	Souboj = { ikona = "Souboj", barva = Desky.CERVENA, velka = true },
	Hrad = { ikona = "Hnizdo", barva = HudDesky.FIALOVA },
	Passy = { ikona = "Listek", barva = HudDesky.RUZOVA },
}

-- Body navrhu
local W, H = 1020, 136 -- vsech sedm kostek i se spodni hranou
local LIC = 124 -- vyska velke kostky bez spodni hrany
local MEZERA = 12
local ODSPODU = 24 -- pod listou
local PRECNIVA = 36 -- o kolik jsou ikony nad kostkami
local ZAMEK = 42

-- Na telefonu nesmi lista dosahnout ke skoku vpravo dole, na vysku se musi vejit cela
function HudLista.meritko(v: Vector2): number
	return math.min(math.clamp(math.min(v.X / 1600, v.Y / 848), 0.44, 1.8), v.X / 1060)
end

-- Kde lista i s ikonami zacina (px od horniho kraje obrazovky)
function HudLista.nahore(v: Vector2): number
	return v.Y - (ODSPODU + H + PRECNIVA) * HudLista.meritko(v)
end

local function postavitBunku(p: Desky.Platno, z: Polozka, klik: (jmeno: string) -> ()): Bunka
	local vzhled = VZHLED[z.jmeno]
	local velka = vzhled.velka == true
	local w, h = if velka then 164 else 124, if velka then LIC else 92
	local d = Desky.deska(p, p.f, z.jmeno, 0, LIC - h, w, h, vzhled.barva, 22, 12)
	d.t.Visible = false
	local strana = if velka then 128 else 98
	local ikona = HudDesky.ikona(d.lic, vzhled.ikona, (w - strana) / 2, if velka then -PRECNIVA else -30, strana)
	Desky.napis(p, d.lic, "Caption", 4, h - 42, w - 8, 38, if velka then 37 else 27).Text = string.upper(z.text)
	if z.klavesa then
		Klavesy.stitek(d.lic, z.klavesa, UDim2.fromScale(20 / w, 24 / h))
	end
	local zamek = Desky.ikona(d.lic, "Zamek", w - ZAMEK - 8, 6, ZAMEK)
	zamek.ZIndex = 7
	zamek.Visible = false
	local x: Pruzina.Pruzina
	local y: Pruzina.Pruzina
	local function umistit()
		Desky.dat(d.t, x.hodnota, LIC - h + y.hodnota, w, h)
	end
	x, y = Pruzina.nova(0, umistit), Pruzina.nova(0, umistit)
	local u: Bunka = {
		d = d, ikona = ikona, odznak = HudDesky.odznak(p, d.lic, "Ready", w + 8, -20), zamek = zamek,
		x = x, y = y, barva = vzhled.barva, zamceno = nil, otevrena = false, sviti = 0,
	}
	Desky.klik(p, d, function()
		if u.zamceno then
			zamek.Rotation = 24
			TweenService:Create(zamek, TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
		else
			ikona.skok()
		end
		klik(z.jmeno)
	end, ikona.nad)
	return u
end

function HudLista.postavit(gui: ScreenGui, rodic: Frame, polozky: { Polozka }, klik: (jmeno: string) -> ()): Lista
	local ram = Desky.ram(rodic, "Menu", 0, 0, 0, 0) -- sirka podle poctu kostek
	ram.AnchorPoint = Vector2.new(0.5, 1)
	ram.Visible = false
	local p = HudDesky.platno(ram, "Row", W, H)
	p.f.AnchorPoint = Vector2.new(0.5, 1)
	p.f.Position = UDim2.fromScale(0.5, 1)

	local maBytVidet = true
	local sirka = 0 -- vsech viditelnych kostek
	local bunky: { Bunka } = {}
	local podle: { [string]: Bunka } = {}
	for i, z in polozky do
		local u = postavitBunku(p, z, klik)
		bunky[i], podle[z.jmeno] = u, u
	end

	local function rozmer()
		ram.Size = UDim2.fromOffset(sirka * p.m, H * p.m)
	end
	HudDesky.sleduj(gui, function(v: Vector2)
		Desky.meritko(p, HudLista.meritko(v))
		ram.Position = UDim2.new(0.5, 0, 1, -ODSPODU * p.m)
		rozmer()
	end)

	-- Rozmisti viditelne kostky od stredu. nova = kostka, ktera na sve misto neprijizdi ze strany.
	local function rozlozit(plynule: boolean, nova: Bunka)
		sirka = -MEZERA
		for _, u in bunky do
			if u.d.t.Visible then
				sirka += u.d.w + MEZERA
			end
		end
		rozmer()
		local x = (W - sirka) / 2
		for _, u in bunky do
			if u.d.t.Visible then
				if plynule and u ~= nova then
					u.x.k(x, 22, 0.75)
				else
					u.x.skoc(x)
				end
				x += u.d.w + MEZERA
			end
		end
	end

	local function obarvit(u: Bunka)
		Desky.podoba(u.d, if u.zamceno then Desky.VYPNUTA else u.barva, u.otevrena or u.sviti > 0)
	end
	local poradi = 0
	local function zvyraznit(u: Bunka, sekund: number)
		poradi += 1
		local moje = poradi
		u.sviti = moje
		obarvit(u)
		task.delay(sekund, function()
			if u.sviti == moje then
				u.sviti = 0
				obarvit(u)
			end
		end)
	end
	-- Kostka vyskoci zdola na sve misto
	local function vyskocit(u: Bunka, odkud: number, zpozdeni: number)
		if GuiService.ReducedMotionEnabled then
			return
		end
		u.y.skoc(odkud)
		task.delay(zpozdeni, function()
			u.y.k(0, 28, 0.55)
		end)
	end

	-- Sipka nad kostkou, kterou chce rada otevrit. Pohupuje se sama.
	local sipka = Desky.ikona(p.f, "Sipka", 0, 0, 52)
	sipka.ZIndex = 10
	sipka.Visible = false
	local houpani: Tween? = nil
	local sipkaKde: string? = nil

	local kyv = 0
	return {
		ram = ram,
		ukazat = function(videt: boolean)
			maBytVidet = videt
			local ted = videt and sirka > 0
			if ted and not ram.Visible then
				for i, u in bunky do
					HudDesky.uklidnit(u.d)
					u.ikona.nad(false)
					vyskocit(u, 50, (i - 1) * 0.015)
				end
			end
			ram.Visible = ted
		end,
		otevrena = function(jmeno: string?)
			for klic, u in podle do
				if u.otevrena ~= (klic == jmeno) then
					u.otevrena = klic == jmeno
					obarvit(u)
				end
			end
		end,
		odznak = function(jmeno: string, popis: string?)
			local u = podle[jmeno]
			if u then
				local byl = u.odznak.t.Visible
				u.odznak.ukaz(popis)
				if popis and not byl then
					u.ikona.skok()
				end
			end
		end,
		pridat = function(jmeno: string, slavit: boolean)
			local u = podle[jmeno]
			if not u or u.d.t.Visible then
				return
			end
			u.d.t.Visible = true
			rozlozit(slavit, u)
			ram.Visible = maBytVidet
			if slavit then
				vyskocit(u, 190, 0.12)
				zvyraznit(u, 3)
			end
		end,
		zamknout = function(jmeno: string, ano: boolean)
			local u = podle[jmeno]
			if not u or u.zamceno == ano then
				return
			end
			local odemceno = u.zamceno == true
			u.zamceno = ano
			u.zamek.Visible = ano
			obarvit(u)
			local obrazek = u.ikona.f:FindFirstChild("Obrazek")
			if obrazek and obrazek:IsA("ImageLabel") then
				obrazek.ImageTransparency = if ano then 0.5 else 0
			end
			if odemceno then
				-- Hrac prave ziskal budovu: zamek spadne a kostka ozije
				local zamek = u.zamek
				local doma = zamek.Position
				zamek.Visible = true
				TweenService:Create(zamek, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = doma + UDim2.fromScale(0, 1.2), Rotation = 130 }):Play()
				task.delay(0.5, function()
					zamek.Visible = u.zamceno == true
					zamek.Position, zamek.Rotation = doma, 0
				end)
				u.ikona.skok()
				zvyraznit(u, 1.4)
			end
		end,
		radit = function(jmeno: string?)
			if jmeno == sipkaKde then
				return
			end
			sipkaKde = jmeno
			if houpani then
				houpani:Cancel()
				houpani = nil
			end
			local u = if jmeno then podle[jmeno] else nil
			sipka.Visible = u ~= nil
			if u then
				sipka.Parent = u.d.t
				Desky.dat(sipka, (u.d.w - 52) / 2, -96, 52, 52)
				local t = TweenService:Create(sipka, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = sipka.Position + UDim2.fromScale(0, 16 / u.d.h) })
				houpani = t
				t:Play()
			end
		end,
		tik = function()
			-- Kostka s odznakem se obcas ozve
			if os.clock() - kyv > 5 then
				kyv = os.clock()
				for _, u in bunky do
					if u.odznak.t.Visible and not u.d.nad then
						u.ikona.skok()
						u.odznak.skok()
					end
				end
			end
		end,
	}
end

return HudLista
