--!strict
-- Dolni lista hlavni obrazovky (24. 12.): sedm dlazdic, ktere otviraji Build a okna. Pod mysi se dlazdice
-- zvedne, pri stisku zamackne. Odznak vpravo nahore rika proc na ni kliknout (obrazek a pocet: zrala uroda,
-- hotova vejce), zamcena dlazdice ma visaci zamek, dokud hrac nema budovu, ke ktere patri. Sipka ukazuje
-- na dlazdici, kterou prave radi rada nahore. Klik i zamcene dlazdice otevre okno: to rekne, co chybi.
-- Novy hrac ma dlazdice postupne: nova prijede do rady a ostatni ji udelaji misto (client/Odemceni).
-- Vzhled z navrhu v Canve (24. 12.): syta kostka v barve okna, tri vystupky a jmeno tmave na svetlem stitku.
-- Kdy je lista videt a co se stane po kliknuti, urcuje Controllers/Hud.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Klavesy = require(script.Parent.Klavesy)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)

local HudLista = {}

export type Polozka = { jmeno: string, text: string, klavesa: string? } -- klavesa = stitek zkratky (client/Klavesy)
export type Lista = {
	ram: Frame,
	ukazat: (videt: boolean) -> (),
	otevrena: (jmeno: string?) -> (), -- zlaty okraj dlazdice, jejiz okno je otevrene
	odznak: (jmeno: string, obrazek: string?, pocet: number?) -> (), -- obrazek nil = nic neceka, pocet nil = vykricnik
	zamknout: (jmeno: string, ano: boolean) -> (),
	pridat: (jmeno: string, slavit: boolean) -> (), -- dlazdice se poprve ukaze (do te doby v rade neni)
	radit: (jmeno: string?) -> (), -- kam ukazuje sipka
	tik: () -> (),
}
type Dlazdice = {
	t: TextButton, slot: Frame, obtah: UIStroke, ikona: Frame, napis: TextLabel, stitek: Frame, barva: Color3, zaklad: Color3,
	odznak: Frame, znak: Frame, pocet: TextLabel, ukazuje: string,
	stin: Frame, zamek: Frame, zamceno: boolean?,
	nad: boolean, dole: boolean,
}

local W, H, MEZERA = 82, 80, 7
local DOMA = UDim2.fromOffset(41, 29)
local ZAMEK = UDim2.fromOffset(58, 38)

local function rychle(prvek: Instance, cas: number, styl: Enum.EasingStyle, kam: { [string]: any })
	TweenService:Create(prvek, TweenInfo.new(cas, styl, Enum.EasingDirection.Out), kam):Play()
end

-- Meritko dlazdice. Jmenuje se jako u Styl.poskocit, aby na dlazdici bylo jen jedno.
local function meritko(t: GuiObject): UIScale
	local m = t:FindFirstChild("Pop")
	if m and m:IsA("UIScale") then
		return m
	end
	local nove = Instance.new("UIScale")
	nove.Name = "Pop"
	nove.Parent = t
	return nove
end

local function postavitDlazdici(rodic: Frame, p: Polozka, poradi: number): Dlazdice
	local slot = Styl.ram(rodic, "Slot" .. poradi, 0, 0, W, H)
	slot.LayoutOrder = poradi
	slot.Visible = false
	local t = Instance.new("TextButton")
	t.Name = p.jmeno
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromOffset(W, H)
	local zaklad = Styl.AKCENT[p.jmeno] or Styl.MODRA
	t.BackgroundColor3 = zaklad
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Parent = slot
	Styl.zaoblit(t, 14)
	Styl.vystupky(t, zaklad, W, 3, 18)
	Styl.plastika(t, H, 6)
	local obtah = Styl.obtah(t, Styl.INK, 3)
	local ikona = Obrazky.ikona(t, p.jmeno, DOMA, 42)
	-- Zamcena dlazdice: stin pres obrazek, napis zustava citelny nad nim
	local stin = Styl.ram(t, "Shade", 0, 0, W, H, Styl.INK, 13)
	stin.BackgroundTransparency = 0.45
	stin.ZIndex = 3
	stin.Visible = false
	local zamek = Obrazky.ikona(t, "Zamek", ZAMEK, 24)
	zamek.ZIndex = 4
	for _, dil in zamek:GetChildren() do
		(dil :: Frame).ZIndex = 4
	end
	zamek.Visible = false
	local stitek = Styl.ram(t, "Label", 5, 52, W - 10, 20, Styl.KREM, 9)
	stitek.ZIndex = 5
	Styl.obtah(stitek, Styl.INK, 2)
	local napis = Styl.text(stitek, "Caption", 2, 0, W - 14, 20, 17, Styl.INK)
	napis.Text = p.text

	if p.klavesa then
		Klavesy.stitek(t, p.klavesa, UDim2.fromOffset(14, 12)) -- uvnitr dlazdice: pres okraj by lezel na odznaku sousedni
	end

	local odznak = Styl.ram(t, "Ready", W + 8, -12, 28, 28, Styl.ZLATA, 14)
	odznak.AnchorPoint = Vector2.new(1, 0)
	odznak.ZIndex = 6
	odznak.Visible = false
	Styl.obtah(odznak, Styl.INK, 2.5)
	local znak = Obrazky.misto(odznak, UDim2.fromOffset(16, 14), 20)
	local pocet = Styl.text(odznak, "Count", 28, 3, 18, 22, 19, Styl.INK)
	return {
		t = t, slot = slot, obtah = obtah, ikona = ikona, napis = napis, stitek = stitek, barva = zaklad, zaklad = zaklad,
		odznak = odznak, znak = znak, pocet = pocet, ukazuje = "",
		stin = stin, zamek = zamek, zamceno = nil,
		nad = false, dole = false,
	}
end

function HudLista.postavit(rodic: Frame, polozky: { Polozka }, prst: (t: GuiButton, akce: () -> ()) -> (), klik: (jmeno: string) -> ()): Lista
	local ram = Instance.new("Frame")
	ram.Name = "Menu"
	ram.AnchorPoint = Vector2.new(0.5, 1)
	ram.Position = UDim2.new(0.5, 0, 1, -8)
	ram.Size = UDim2.fromOffset(0, H) -- sirka podle poctu dlazdic, rada je zarovnana na stred
	ram.BackgroundTransparency = 1
	ram.Parent = rodic
	Styl.rada(ram, MEZERA)

	local vRade = 0
	local dlazdice: { Dlazdice } = {}
	local podle: { [string]: Dlazdice } = {}

	local function poskokIkony(d: Dlazdice)
		d.ikona.Position = DOMA - UDim2.fromOffset(0, 7)
		d.ikona.Rotation = -12
		rychle(d.ikona, 0.4, Enum.EasingStyle.Bounce, { Position = DOMA, Rotation = 0 })
	end

	local function podrzet(d: Dlazdice)
		rychle(meritko(d.t), 0.12, Enum.EasingStyle.Quad, { Scale = if d.dole then 0.92 elseif d.nad then 1.07 else 1 })
		rychle(d.t, 0.12, Enum.EasingStyle.Quad, { BackgroundColor3 = if d.nad and not d.dole then d.barva:Lerp(Color3.new(1, 1, 1), 0.14) else d.barva })
	end

	for poradi, p in polozky do
		local d = postavitDlazdici(ram, p, poradi)
		dlazdice[poradi] = d
		podle[p.jmeno] = d
		d.t.MouseEnter:Connect(function()
			-- Prst dlazdici nenajizdi, jen ji mackne
			if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch and not d.nad then
				d.nad = true
				d.slot.ZIndex = 2 -- zvednuta dlazdice i s odznakem lezi nad sousedy
				podrzet(d)
				poskokIkony(d)
			end
		end)
		local function pryc()
			if d.nad or d.dole then
				d.nad, d.dole = false, false
				d.slot.ZIndex = 1
				podrzet(d)
			end
		end
		d.t.MouseLeave:Connect(pryc)
		d.t.MouseButton1Down:Connect(function()
			d.dole = true
			podrzet(d)
		end)
		local function pustit()
			if d.dole then
				d.dole = false
				podrzet(d)
			end
		end
		d.t.MouseButton1Up:Connect(pustit)
		d.t.InputEnded:Connect(function(vstup: InputObject)
			if vstup.UserInputType == Enum.UserInputType.Touch or vstup.UserInputType == Enum.UserInputType.MouseButton1 then
				pustit()
			end
		end)
		prst(d.t, function()
			if d.zamceno then
				d.zamek.Rotation = 24
				rychle(d.zamek, 0.45, Enum.EasingStyle.Elastic, { Rotation = 0 })
			else
				poskokIkony(d)
			end
			klik(p.jmeno)
		end)
	end

	-- Sipka nad dlazdici, kterou chce rada otevrit. Pohupuje se sama.
	local sipka = Obrazky.ikona(ram, "Sipka", UDim2.fromOffset(0, -26), 32)
	sipka.Parent = nil
	local houpani = TweenService:Create(sipka, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0, -22) })
	local sipkaKde: string? = nil

	local kyv = 0
	return {
		ram = ram,
		ukazat = function(videt: boolean)
			if videt and not ram.Visible then
				for i, d in dlazdice do
					d.nad, d.dole = false, false
					d.t.BackgroundColor3 = d.barva
					Styl.poskocit(d.t, 0.8, (i - 1) * 0.025)
				end
			end
			ram.Visible = videt
		end,
		otevrena = function(jmeno: string?)
			for klic, d in podle do
				d.barva = if klic == jmeno then d.zaklad:Lerp(Color3.new(1, 1, 1), 0.2) else d.zaklad
				d.t.BackgroundColor3 = d.barva
				d.obtah.Color = if klic == jmeno then Styl.ZLATA else Styl.INK
			end
		end,
		odznak = function(jmeno: string, obrazek: string?, pocet: number?)
			local d = podle[jmeno]
			local popis = if obrazek then `{obrazek}:{pocet or "!"}` else ""
			if not d or d.ukazuje == popis then
				return
			end
			d.ukazuje = popis
			d.odznak.Visible = obrazek ~= nil
			if obrazek then
				Obrazky.nastav(d.znak, obrazek)
				local cislo = if pocet then tostring(pocet) else "!"
				d.pocet.Text = cislo
				d.odznak.Size = UDim2.fromOffset(32 + 10 * #cislo + 6, 28)
				d.pocet.Size = UDim2.fromOffset(10 * #cislo + 4, 22)
				Styl.poskocit(d.odznak, 1.6)
				poskokIkony(d)
			end
		end,
		pridat = function(jmeno: string, slavit: boolean)
			local d = podle[jmeno]
			if not d or d.slot.Visible then
				return
			end
			vRade += 1
			ram.Size = UDim2.fromOffset(vRade * (W + MEZERA) - MEZERA, H)
			d.slot.Visible = true
			if slavit then
				-- Sousedi se rozestoupi a dlazdice vyskoci mezi ne
				d.slot.Size = UDim2.fromOffset(0, H)
				rychle(d.slot, 0.35, Enum.EasingStyle.Quad, { Size = UDim2.fromOffset(W, H) })
				local m = meritko(d.t)
				m.Scale = 0
				TweenService:Create(m, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12), { Scale = 1 }):Play()
				d.obtah.Color = Styl.ZLATA
				rychle(d.obtah, 3, Enum.EasingStyle.Quint, { Color = Styl.INK })
				poskokIkony(d)
			end
		end,
		zamknout = function(jmeno: string, ano: boolean)
			local d = podle[jmeno]
			if not d or d.zamceno == ano then
				return
			end
			local odemceno = d.zamceno == true
			d.zamceno = ano
			d.stin.Visible = ano
			-- Vystupky lezi nad hranou, stin na ne nedosahne
			local vystupek = d.zaklad:Lerp(Color3.new(1, 1, 1), 0.28)
			for _, v in d.t:GetChildren() do
				if v.Name == "Stud" and v:IsA("Frame") then
					v.BackgroundColor3 = if ano then vystupek:Lerp(Styl.INK, 0.55) else vystupek
				end
			end
			d.zamek.Visible = ano
			d.stitek.BackgroundColor3 = if ano then Styl.TLUMENA else Styl.KREM
			if odemceno then
				-- Hrac prave ziskal budovu: zamek spadne a dlazdice ozije
				d.zamek.Visible = true
				rychle(d.zamek, 0.5, Enum.EasingStyle.Quad, { Position = UDim2.fromOffset(74, 96), Rotation = 130 })
				task.delay(0.5, function()
					d.zamek.Visible = d.zamceno == true
					d.zamek.Position, d.zamek.Rotation = ZAMEK, 0
				end)
				Styl.poskocit(d.t, 1.22)
				poskokIkony(d)
				d.obtah.Color = Styl.ZLATA
				rychle(d.obtah, 1.4, Enum.EasingStyle.Quad, { Color = Styl.INK })
			end
		end,
		radit = function(jmeno: string?)
			if jmeno == sipkaKde then
				return
			end
			sipkaKde = jmeno
			local d = if jmeno then podle[jmeno] else nil
			houpani:Cancel()
			sipka.Parent = if d then d.slot else nil
			if d then
				sipka.Position = UDim2.new(0.5, 0, 0, -32)
				houpani:Play()
			end
		end,
		tik = function()
			-- Dlazdice s odznakem se obcas ozve
			if os.clock() - kyv > 5 then
				kyv = os.clock()
				for _, d in dlazdice do
					if d.odznak.Visible and not d.nad then
						poskokIkony(d)
					end
				end
			end
		end,
	}
end

return HudLista
