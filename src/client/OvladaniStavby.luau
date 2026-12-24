--!strict
-- Kostkove ovladani stavby (autor 24. 12.: stara kulata tlacitka jsou "old and ugly"). U pokladane stavby visi
-- cedule se jmenem, cenou a casem stavby a pod ni tri kostky: zrusit, otocit a postavit. Kdyz stavba na miste
-- stat nesmi, cedule zcervena a napise proc. Modul jen kresli, o vsem rozhoduje Stavba.luau.
-- Je tu i maly spolecny inventar stavebniho rezimu: stisk kostky, radek "cena a cas" a pruh stavby z kostek.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

require(script.Parent.IkonyStavby) -- prida kreslene znaky (Krizek, Otocit, Potvrdit...) mezi vzory
local Klavesy = require(script.Parent.Klavesy)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)
local Texty = require(ReplicatedStorage.Shared.Texty)

local OvladaniStavby = {}

local SIRKA, VYSKA = 264, 128 -- cedule a pod ni rada kostek (body navrhu)
local KOSTKA = 58 -- vyska tlacitek
local NEJMENSI, NEJVETSI = 0.86, 1.12 -- meritko: na telefonu ma kostka porad 50 px

------------------------------------------------------------------------
-- Drobnosti
------------------------------------------------------------------------

local function meritkoPrvku(prvek: GuiObject): UIScale
	local stare = prvek:FindFirstChild("Pop") -- stejne meritko pouziva Styl.poskocit
	if stare and stare:IsA("UIScale") then
		return stare
	end
	local nove = Instance.new("UIScale")
	nove.Name = "Pop"
	nove.Parent = prvek
	return nove
end

-- Kostka se pod prstem zamackne a po pusteni vyskoci. Prvek ma mit kotvu uprostred, jinak roste od rohu.
function OvladaniStavby.stisk(t: GuiButton)
	local dole = false
	local function pustit()
		if dole then
			dole = false
			Styl.poskocit(t, 0.9)
		end
	end
	t.MouseButton1Down:Connect(function()
		dole = true
		meritkoPrvku(t).Scale = 0.9
	end)
	t.MouseButton1Up:Connect(pustit)
	t.MouseLeave:Connect(pustit)
	t.InputEnded:Connect(function(vstup: InputObject)
		if vstup.UserInputType == Enum.UserInputType.Touch or vstup.UserInputType == Enum.UserInputType.MouseButton1 then
			pustit()
		end
	end)
	t.Activated:Connect(function(vstup: InputObject)
		if vstup.UserInputType == Enum.UserInputType.Gamepad1 then
			Styl.poskocit(t, 0.9)
		end
	end)
end

-- Zatrese prvkem: tohle ted nejde
-- Tlacitko stavby na mape: kde se nazev nevejde (telefon), ukaze misto nej obrazek stavby (atribut Znak)
local NAZEV_OD = 84 -- od teto sirky se nazev cte cely
function OvladaniStavby.naMape(t: TextButton, sirka: number, vyska: number)
	local napis, klic = t:FindFirstChild("Caption"), t:GetAttribute("Znak")
	if not napis or not napis:IsA("TextLabel") or type(klic) ~= "string" then
		return
	end
	local maly = sirka < NAZEV_OD
	napis.Visible = not maly
	local znak = t:FindFirstChild("MapIcon")
	if maly and not znak then
		local novy = Obrazky.ikona(t, klic, UDim2.new(0.5, 0, 0.5, -2), 24)
		novy.Name = "MapIcon"
		znak = novy
	end
	if znak and znak:IsA("Frame") then
		znak.Visible = maly
		if maly then
			local strana = math.clamp(math.min(sirka, vyska) - 12, 14, 30)
			znak.Size = UDim2.fromOffset(strana, strana)
			Obrazky.nastav(znak, klic)
		end
	end
end

function OvladaniStavby.zatrast(prvek: GuiObject)
	prvek.Rotation = 4
	TweenService:Create(prvek, TweenInfo.new(0.38, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Rotation = 0 }):Play()
end

-- Radek s cenou a casem stavby (na ceduli i na tlacitku Upgrade)
export type Radek = { f: Frame, mena: Frame, castka: TextLabel, hodiny: Frame, cas: TextLabel }
export type Cena = {
	cena: number?, -- 0 = zdarma, nil = misto ceny je popis
	gemy: boolean?,
	popis: string?,
	malo: boolean?, -- hrac na to nema
	cas: number?, -- sekundy stavby
}

function OvladaniStavby.radek(rodic: Instance, jmeno: string, vyska: number, velikost: number): Radek
	local f = Styl.ram(rodic, jmeno, 0, 0, 100, vyska)
	Styl.rada(f, 5)
	local mena = Styl.znak(f, "Zlato", vyska - 3, 1)
	local castka = Styl.volnyText(f, "Price", vyska, velikost, nil, 2)
	local hodiny = Styl.znak(f, "Cas", vyska - 3, 3)
	local cas = Styl.volnyText(f, "Time", vyska, velikost, nil, 4)
	for _, t in { castka, cas } do
		t.FontFace = Styl.PISMO
		Styl.obrys(t, 1.6)
	end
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
	r.castka.TextColor3 = if c.malo then Styl.CHYBI else Styl.KREM
	local cas = c.cas or 0
	r.hodiny.Visible = cas > 0
	r.cas.Visible = cas > 0
	r.cas.Text = Texty.STAVBA_UI.cas(cas)
end

-- Pruh stavby: rada kostek, ktere se jedna po druhe rozsveci
export type Pruh = { f: Frame, kostky: { Frame }, napis: TextLabel }
local KOSTEK = 10

function OvladaniStavby.pruh(rodic: Instance, jmeno: string): Pruh
	local f = Styl.ram(rodic, jmeno, 0, 0, 100, 22, Styl.INK, 6)
	local kostky: { Frame } = {}
	for i = 1, KOSTEK do
		local k = Styl.ram(f, "Brick", 0, 0, 0, 0, Styl.VNITREK, 3)
		k.Position = UDim2.new((i - 1) / KOSTEK, 2, 0, 2)
		k.Size = UDim2.new(1 / KOSTEK, -3, 1, -4)
		local lesk = Styl.ram(k, "Shine", 2, 2, 0, 0, Color3.new(1, 1, 1), 1)
		lesk.Size = UDim2.new(1, -4, 0, 2)
		lesk.BackgroundTransparency = 0.7
		kostky[i] = k
	end
	local napis = Styl.text(f, "Label", 0, 0, 0, 0, 16)
	napis.Size = UDim2.fromScale(1, 1)
	napis.FontFace = Styl.PISMO
	napis.ZIndex = 3
	Styl.obrys(napis, 2)
	return { f = f, kostky = kostky, napis = napis }
end

function OvladaniStavby.nastavPruh(p: Pruh, podil: number, popis: string)
	local plno = Styl.AKCENT.Build
	for i, k in p.kostky do
		k.BackgroundColor3 = Styl.VNITREK:Lerp(plno, math.clamp(podil * KOSTEK - i + 1, 0, 1))
	end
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
	cedule: Frame,
	jmeno: TextLabel,
	duvod: TextLabel,
	radek: Radek,
	podklad: Frame,
	ne: Styl.Tlacitko,
	otocit: Styl.Tlacitko,
	ano: Styl.Tlacitko,
	lze: boolean?,
	misto: boolean,
}

function OvladaniStavby.postavit(rodic: Instance, akce: { zrusit: () -> (), otocit: () -> (), potvrdit: () -> () }): Ovladani
	local f = Styl.ram(rodic, "Controls", 0, 0, SIRKA, VYSKA)
	f.AnchorPoint = Vector2.new(0.5, 0)
	f.Visible = false
	f.ZIndex = 6
	local mera = Instance.new("UIScale")
	mera.Parent = f

	local cedule = Styl.ram(f, "PlaceInfo", SIRKA / 2, 32, SIRKA, 52, Styl.AKCENT.Build, 11)
	cedule.AnchorPoint = Vector2.new(0.5, 0.5)
	cedule.Active = true -- klepnuti na ceduli nema propadnout na ostrov
	Styl.vystupky(cedule, Styl.AKCENT.Build, SIRKA, 6)
	Styl.plastika(cedule, 52, 6)
	Styl.obtah(cedule, Styl.INK, 2)
	local jmeno = Styl.text(cedule, "Title", 8, 2, SIRKA - 16, 23, 20)
	Styl.obrys(jmeno, 2)
	local podklad = Styl.ram(cedule, "PriceTag", 0, 0, 150, 21, Styl.INK, 7)
	podklad.AnchorPoint = Vector2.new(0.5, 0)
	podklad.Position = UDim2.new(0.5, 0, 0, 24)
	podklad.AutomaticSize = Enum.AutomaticSize.X
	podklad.Size = UDim2.fromOffset(0, 21)
	podklad.BackgroundTransparency = 0.25
	local okraj = Instance.new("UIPadding")
	okraj.PaddingLeft, okraj.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	okraj.Parent = podklad
	local radek = OvladaniStavby.radek(podklad, "Row", 21, 17)
	radek.f.AutomaticSize = Enum.AutomaticSize.X
	radek.f.Size = UDim2.fromOffset(0, 21)
	local duvod = Styl.text(cedule, "Reason", 10, 2, SIRKA - 20, 43, 17)
	duvod.TextWrapped = true
	duvod.FontFace = Styl.PISMO
	duvod.Visible = false
	Styl.obrys(duvod, 1.8)

	local function kostka(klic: string, nazev: string, x: number, w: number, barva: Color3, velikost: number): Styl.Tlacitko
		local b = Styl.tlacitko(f, nazev, x, VYSKA - KOSTKA, w, KOSTKA, barva, 20, klic, velikost)
		b.napis.Visible = false
		b.t.ZIndex = 2
		Styl.vystupky(b.t, barva, w, if w > 80 then 3 else 2)
		Styl.nastred(b.t)
		OvladaniStavby.stisk(b.t)
		return b
	end
	local ne = kostka("Krizek", "Cancel", 4, 68, Styl.CERVENA, 34)
	local otocit = kostka("Otocit", "Rotate", 82, 68, Styl.MODRA, 38)
	local ano = kostka("Potvrdit", "Place", 160, 100, Styl.ZELENA, 40)
	-- Klavesy hlida Stavba.otevrit
	Klavesy.stitek(ne.t, "Q", UDim2.new(0.5, 0, 1, 2))
	Klavesy.stitek(otocit.t, "R", UDim2.new(0.5, 0, 1, 2))
	Klavesy.stitek(ano.t, "Enter", UDim2.new(0.5, 0, 1, 2))
	local o: Ovladani = {
		f = f, mera = mera, cedule = cedule, jmeno = jmeno, duvod = duvod, radek = radek, podklad = podklad,
		ne = ne, otocit = otocit, ano = ano, lze = nil, misto = false,
	}
	ne.t.Activated:Connect(akce.zrusit)
	otocit.t.Activated:Connect(akce.otocit)
	ano.t.Activated:Connect(function()
		if o.lze then
			akce.potvrdit()
		else
			OvladaniStavby.zatrast(cedule) -- duvod je na ceduli napsany, jen na nej upozorni
		end
	end)
	return o
end

local function obarvitVystupky(prvek: GuiObject, barva: Color3)
	for _, v in prvek:GetChildren() do
		if v.Name == "Stud" and v:IsA("Frame") then
			v.BackgroundColor3 = barva:Lerp(Color3.new(1, 1, 1), 0.28)
		end
	end
end

function OvladaniStavby.nastav(o: Ovladani, p: Popis)
	o.misto = p.misto
	o.jmeno.Text = p.jmeno
	OvladaniStavby.nastavRadek(o.radek, p.cena)
	o.jmeno.Visible = p.lze
	o.podklad.Visible = p.lze
	o.duvod.Visible = not p.lze
	o.duvod.Text = p.proc or ""
	if p.lze == o.lze then
		return
	end
	local poprve = o.lze == nil
	o.lze = p.lze
	local barva = if p.lze then Styl.AKCENT.Build else Styl.CERVENA
	o.cedule.BackgroundColor3 = barva
	obarvitVystupky(o.cedule, barva)
	local barvaAno = if p.lze then Styl.ZELENA else Styl.VYPNUTA
	o.ano.t.BackgroundColor3 = barvaAno
	obarvitVystupky(o.ano.t, barvaAno)
	if p.lze and not poprve then
		Styl.poskocit(o.ano.t, 0.85) -- tady uz stat muze
	end
end

function OvladaniStavby.schovat(o: Ovladani)
	o.f.Visible = false
	o.lze = nil
end

-- x, y = kde ma byt horni hrana (px v rodici), od a po = mezi cim smi byt. tahne = hrac stavbu prave drzi:
-- zustane cedule a otoceni (druhym prstem), ostatni by prekazelo.
function OvladaniStavby.umistit(o: Ovladani, x: number, y: number, od: Vector2, po: Vector2, tahne: boolean)
	local m = math.clamp(math.min(po.X - od.X, po.Y - od.Y) * 0.11 / KOSTKA, NEJMENSI, NEJVETSI)
	if math.abs(o.mera.Scale - m) > 0.001 then
		o.mera.Scale = m
	end
	local pul, vyska = SIRKA * m / 2, VYSKA * m
	o.f.Position = UDim2.fromOffset(
		math.clamp(x, od.X + 8 + pul, math.max(od.X + 8 + pul, po.X - 8 - pul)),
		math.clamp(y, od.Y + 10, math.max(od.Y + 10, po.Y - 8 - vyska))
	)
	o.ne.t.Visible = not tahne
	o.otocit.t.Visible = o.misto
	o.ano.t.Visible = o.misto and not tahne
	o.f.Visible = true
end

return OvladaniStavby
