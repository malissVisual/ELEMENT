--!strict
-- Ovladani stavby. U pokladane stavby visi maly panel: nahore jmeno, cena a cas stavby (nebo proc to tu nejde),
-- pod tim zrusit, otocit a velke zelene Place. Modul jen kresli, o vsem rozhoduje Stavba.luau.
-- Je tu i spolecny inventar stavebniho rezimu: plocha pro prst, radek "cena a cas" a pruh stavby.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Klavesy = require(script.Parent.Klavesy)
local Obrazky = require(script.Parent.Obrazky)
local Pruzina = require(script.Parent.Pruzina)
local Styl = require(script.Parent.Styl)
local Texty = require(ReplicatedStorage.Shared.Texty)

local OvladaniStavby = {}

local PRST = 44 -- px na obrazovce
-- Panel u stavby (body navrhu): okraj 10, radek 24, mezera 10, tlacitka 56, okraj 10
local SIRKA, VYSKA = 300, 110
local OKRAJ, TLACITKO, TLACITKA_Y = 10, 56, 44
local NEJMENSI, NEJVETSI = 0.86, 1.12 -- meritko: na telefonu ma tlacitko porad 48 px

------------------------------------------------------------------------
-- Drobnosti
------------------------------------------------------------------------

-- Klik s plochou aspon 44 px, i kdyz je tlacitko na telefonu mensi (jako prst() v client/Okna).
-- mera = meritko panelu s tlacitkem, smer -1 roste nahoru, 1 dolu. Stisknuty obsah se zamackne o 2 body.
function OvladaniStavby.prst(t: GuiButton, mera: UIScale, akce: () -> (), smer: number?)
	local kam = smer or 0
	local plocha = Instance.new("TextButton")
	plocha.Name = "Hit"
	plocha.BackgroundTransparency = 1
	plocha.Text = ""
	plocha.AutoButtonColor = false
	plocha.Selectable = false
	plocha.ZIndex = 20
	plocha.Parent = t
	local function zmerit()
		local w, h = t.Size.X.Offset, t.Size.Y.Offset
		local nejmin = math.ceil(PRST / math.max(mera.Scale, 0.3))
		local pw, ph = math.max(w, nejmin), math.max(h, nejmin)
		plocha.Size = UDim2.fromOffset(pw, ph)
		plocha.Position = UDim2.fromOffset((w - pw) / 2, if kam < 0 then h - ph elseif kam > 0 then 0 else (h - ph) / 2)
	end
	mera:GetPropertyChangedSignal("Scale"):Connect(zmerit)
	t:GetPropertyChangedSignal("Size"):Connect(zmerit)
	zmerit()
	local obsah = t:FindFirstChild("Content")
	local tlak = Pruzina.nova(0, function(y: number)
		if obsah and obsah:IsA("GuiObject") then
			obsah.Position = UDim2.fromOffset(0, y)
		end
	end)
	local function zamacknout(dolu: boolean)
		if dolu then
			tlak.k(3, 90, 1)
		else
			tlak.k(0, 38, 0.42)
		end
	end
	plocha.MouseButton1Down:Connect(function()
		zamacknout(true)
	end)
	plocha.MouseButton1Up:Connect(function()
		zamacknout(false)
	end)
	plocha.MouseLeave:Connect(function()
		zamacknout(false)
	end)
	plocha.InputEnded:Connect(function(vstup: InputObject)
		if vstup.UserInputType == Enum.UserInputType.Touch then
			zamacknout(false)
		end
	end)
	plocha.Activated:Connect(akce)
	t.Activated:Connect(akce) -- ovladac vybira samotne tlacitko, mys a prst jeho plochu
end

-- Tlacitko, kteremu se za behu meni sirka: obsah zustane uprostred
function OvladaniStavby.pruzne(b: Styl.Tlacitko)
	b.obsah.Size = UDim2.fromScale(1, 1)
end

-- Prvek se kratce zakyve: tohle ted nejde
function OvladaniStavby.zatrast(prvek: GuiObject)
	prvek.Rotation = 2
	TweenService:Create(prvek, TweenInfo.new(0.38, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
end

-- Radek s cenou a casem stavby (na panelu u stavby a nad tlacitkem Upgrade)
export type Radek = { f: Frame, mena: Frame, castka: TextLabel, hodiny: Frame, cas: TextLabel }
export type Cena = {
	cena: number?, -- 0 = zdarma, nil = misto ceny je popis
	gemy: boolean?,
	popis: string?,
	malo: boolean?, -- hrac na to nema
	cas: number?, -- sekundy stavby
}

function OvladaniStavby.radek(rodic: Instance, x: number, y: number, w: number, h: number, velikost: number): Radek
	local f = Styl.ram(rodic, "Cost", x, y, w, h)
	Styl.rada(f, 5, Enum.HorizontalAlignment.Right)
	local mena = Styl.znak(f, "Zlato", h - 3, 1)
	local castka = Styl.volnyText(f, "Price", h, velikost, nil, 2)
	local hodiny = Styl.znak(f, "Cas", h - 3, 3)
	local cas = Styl.volnyText(f, "Time", h, velikost, nil, 4)
	return { f = f, mena = mena, castka = castka, hodiny = hodiny, cas = cas }
end

function OvladaniStavby.nastavRadek(r: Radek, c: Cena)
	local cena = c.cena
	r.mena.Visible = cena ~= nil and cena > 0
	if r.mena.Visible then
		Obrazky.nastav(r.mena, if c.gemy then "Gemy" else "Zlato")
	end
	r.castka.Text = if cena and cena > 0 then Styl.sCarkami(cena) elseif cena then Texty.BUILD_ZDARMA else (c.popis or "")
	r.castka.Visible = r.castka.Text ~= ""
	r.castka.TextColor3 = if c.malo then Styl.CHYBI else Styl.TEXT
	local cas = c.cas or 0
	r.hodiny.Visible = cas > 0
	r.cas.Visible = cas > 0
	r.cas.Text = Texty.STAVBA_UI.cas(cas)
end

-- Pruh stavby se zbyvajicim casem
export type Pruh = { f: Frame, plneni: Frame, napis: TextLabel }

function OvladaniStavby.pruh(rodic: Instance, jmeno: string, x: number, y: number, w: number): Pruh
	local f = Styl.ram(rodic, jmeno, x, y, w, 22, Styl.DRAHA, 6)
	local plneni = Styl.ram(f, "Fill", 0, 0, 0, 22, Styl.VYLEPSENI, 6)
	local napis = Styl.text(f, "Label", 0, 0, w, 22, 15)
	napis.ZIndex = 3
	return { f = f, plneni = plneni, napis = napis }
end

function OvladaniStavby.nastavPruh(p: Pruh, podil: number, popis: string)
	p.plneni.Size = UDim2.fromScale(math.clamp(podil, 0.05, 1), 1)
	p.napis.Text = popis
end

------------------------------------------------------------------------
-- Ovladani u pokladane stavby
------------------------------------------------------------------------

export type Popis = {
	jmeno: string,
	cena: Cena,
	lze: boolean,
	proc: string?, -- duvod, kdyz to tu nejde
	misto: boolean, -- stavba uz nekde lezi (jinak neni co otacet ani potvrdit)
}
export type Ovladani = {
	f: Frame,
	mera: UIScale,
	jmeno: TextLabel,
	duvod: TextLabel,
	radek: Radek,
	ne: Styl.Tlacitko,
	otocit: Styl.Tlacitko,
	ano: Styl.Tlacitko,
	lze: boolean?,
	misto: boolean,
	podoba: string,
}

function OvladaniStavby.postavit(rodic: Instance, akce: { zrusit: () -> (), otocit: () -> (), potvrdit: () -> () }): Ovladani
	local f = Styl.ram(rodic, "Controls", 0, 0, SIRKA, VYSKA, Styl.PANEL, Styl.ROH)
	f.AnchorPoint = Vector2.new(0.5, 0)
	f.Visible = false
	f.ZIndex = 6
	f.Active = true -- klepnuti mezi tlacitka nema propadnout na ostrov
	Styl.podlozka(f)
	Styl.stin(f)
	local mera = Instance.new("UIScale")
	mera.Parent = f

	local jmeno = Styl.text(f, "Title", OKRAJ + 2, OKRAJ, 130, 24, 18, nil, Enum.TextXAlignment.Left)
	local radek = OvladaniStavby.radek(f, 146, OKRAJ, SIRKA - OKRAJ - 2 - 146, 24, 17)
	local duvod = Styl.text(f, "Reason", OKRAJ + 2, OKRAJ, SIRKA - 2 * OKRAJ - 4, 24, 17, Styl.CHYBI)
	duvod.Visible = false

	local function tlacitko(nazev: string, barva: Color3, klic: string?): Styl.Tlacitko
		local b = Styl.tlacitko(f, nazev, OKRAJ, TLACITKA_Y, TLACITKO, TLACITKO, barva, 26, klic, 26)
		OvladaniStavby.pruzne(b)
		return b
	end
	local ne = tlacitko("Cancel", Styl.MODRA, "Krizek")
	local otocit = tlacitko("Rotate", Styl.MODRA, "Otocit")
	local ano = tlacitko("Place", Styl.ZELENA)
	ano.napis.Text = Texty.ZDE
	-- Klavesy hlida Stavba.otevrit. Stitek stoji v rade za obrazkem nebo napisem, na telefonu z ni zmizi.
	Klavesy.stitek(ne.obsah, "Q", UDim2.new()).LayoutOrder = 3
	Klavesy.stitek(otocit.obsah, "R", UDim2.new()).LayoutOrder = 3
	Klavesy.stitek(ano.obsah, "Enter", UDim2.new()).LayoutOrder = 3
	local o: Ovladani = {
		f = f, mera = mera, jmeno = jmeno, duvod = duvod, radek = radek,
		ne = ne, otocit = otocit, ano = ano, lze = nil, misto = false, podoba = "",
	}
	OvladaniStavby.prst(ne.t, mera, akce.zrusit)
	OvladaniStavby.prst(otocit.t, mera, akce.otocit)
	OvladaniStavby.prst(ano.t, mera, function()
		if o.lze then
			akce.potvrdit()
		else
			OvladaniStavby.zatrast(f) -- duvod je na panelu napsany, jen na nej upozorni
		end
	end)
	return o
end

function OvladaniStavby.nastav(o: Ovladani, p: Popis)
	o.misto = p.misto
	o.jmeno.Text = p.jmeno
	OvladaniStavby.nastavRadek(o.radek, p.cena)
	o.jmeno.Visible = p.lze
	o.radek.f.Visible = p.lze
	o.duvod.Visible = not p.lze
	o.duvod.Text = p.proc or ""
	if p.lze == o.lze then
		return
	end
	o.lze = p.lze
	o.ano.t.BackgroundColor3 = if p.lze then Styl.ZELENA else Styl.VYPNUTA
end

function OvladaniStavby.schovat(o: Ovladani)
	o.f.Visible = false
	o.lze = nil
end

-- Tlacitka vyplni vzdy celou sirku panelu
local function rozlozit(o: Ovladani, tahne: boolean)
	local podoba = if not o.misto then "nikde" elseif tahne then "tahne" else "stoji"
	if podoba == o.podoba then
		return
	end
	o.podoba = podoba
	local cela = SIRKA - 2 * OKRAJ
	local function dat(b: Styl.Tlacitko, x: number, w: number)
		b.t.Visible = w > 0
		b.t.Position = UDim2.fromOffset(OKRAJ + x, TLACITKA_Y)
		b.t.Size = UDim2.fromOffset(w, TLACITKO)
	end
	dat(o.ne, 0, if podoba == "nikde" then cela elseif podoba == "stoji" then TLACITKO else 0)
	dat(o.otocit, if podoba == "stoji" then TLACITKO + 8 else 0, if podoba == "tahne" then cela elseif podoba == "stoji" then TLACITKO else 0)
	dat(o.ano, 2 * (TLACITKO + 8), if podoba == "stoji" then cela - 2 * (TLACITKO + 8) else 0)
end

-- x, y = kde ma byt horni hrana (px v rodici), od a po = mezi cim smi byt. tahne = hrac stavbu prave drzi:
-- zustane jmeno a otoceni (druhym prstem).
function OvladaniStavby.umistit(o: Ovladani, x: number, y: number, od: Vector2, po: Vector2, tahne: boolean)
	local m = math.clamp(math.min(po.X - od.X, po.Y - od.Y) * 0.11 / TLACITKO, NEJMENSI, NEJVETSI)
	if math.abs(o.mera.Scale - m) > 0.001 then
		o.mera.Scale = m
		Styl.dorovnat(o.f, m)
	end
	rozlozit(o, tahne)
	local pul = SIRKA * m / 2
	o.f.Position = UDim2.fromOffset(
		math.clamp(x, od.X + 8 + pul, math.max(od.X + 8 + pul, po.X - 8 - pul)),
		math.clamp(y, od.Y + 10, math.max(od.Y + 10, po.Y - 8 - VYSKA * m))
	)
	o.f.Visible = true
end

return OvladaniStavby
