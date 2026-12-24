--!strict
-- Dolni lista hlavni obrazovky (24. 12.): sedm dlazdic, ktere otviraji Build a okna. Pod mysi se dlazdice
-- zvedne, pri stisku zamackne. Odznak vpravo nahore rika proc na ni kliknout (obrazek a pocet: zrala uroda,
-- hotova vejce), zamcena dlazdice ma visaci zamek, dokud hrac nema budovu, ke ktere patri. Sipka ukazuje
-- na dlazdici, kterou prave radi rada nahore. Klik i zamcene dlazdice otevre okno: to rekne, co chybi.
-- Novy hrac ma dlazdice postupne: nova prijede do rady a ostatni ji udelaji misto (client/Odemceni).
-- Vzhled (24. 12.): velke ikony na klidnych tmavych podlozkach, zadna krabice kolem. Dlazdice otevreneho okna je
-- zvednuta, vetsi a ma zlaty okraj.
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
	otevrena: (jmeno: string?) -> (), -- zvednuta dlazdice, jejiz okno je otevrene
	odznak: (jmeno: string, obrazek: string?, pocet: number?) -> (), -- obrazek nil = nic neceka, pocet nil = vykricnik
	zamknout: (jmeno: string, ano: boolean) -> (),
	pridat: (jmeno: string, slavit: boolean) -> (), -- dlazdice se poprve ukaze (do te doby v rade neni)
	radit: (jmeno: string?) -> (), -- kam ukazuje sipka
	tik: () -> (),
}
type Dlazdice = {
	t: TextButton, slot: Frame, dil: Frame, obtah: UIStroke, ikona: Frame, napis: TextLabel, stitek: Frame, otevrena: boolean, barva: Color3,
	odznak: Frame, znak: Frame, pocet: TextLabel, ukazuje: string,
	stin: Frame, zamek: Frame, zamceno: boolean?,
	nad: boolean, dole: boolean,
}

local W, H, MEZERA = 78, 88, 4
local DIL = 64 -- strana podlozky
local DOMA = UDim2.fromOffset(DIL / 2, DIL / 2)
local ZAMEK = UDim2.fromOffset(DIL - 8, DIL - 10)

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
	t.BackgroundTransparency = 1
	t:SetAttribute("NaObrazku", true)
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Parent = slot
	local zaklad = Styl.INK
	local dil = Styl.ram(t, "Tile", (W - DIL) / 2, 1, DIL, DIL, zaklad, 18)
	Styl.podlozka(dil)
	Styl.nastred(dil)
	local obtah = Styl.obtah(dil, Styl.OKRAJ, 3, true)
	local ikona = Obrazky.ikona(dil, p.jmeno, DOMA, 56)
	-- Zamcena dlazdice: zavoj pres obrazek, napis zustava citelny nad nim
	local stin = Styl.ram(dil, "Shade", 0, 0, DIL, DIL, Styl.INK, 18)
	stin.BackgroundTransparency = 0.45
	stin.ZIndex = 3
	stin.Visible = false
	local zamek = Obrazky.ikona(dil, "Zamek", ZAMEK, 24)
	zamek.ZIndex = 4
	zamek.Visible = false
	local stitek = Styl.ram(t, "Label", 0, 66, W, 21)
	stitek.ZIndex = 5
	local napis = Styl.text(stitek, "Caption", 0, 0, W, 21, 19)
	napis.Text = p.text

	if p.klavesa then
		Klavesy.stitek(t, p.klavesa, UDim2.fromOffset(17, 8))
	end

	local odznak = Styl.ram(t, "Ready", W + 2, -12, 28, 28, Styl.ZLATA, 14)
	odznak.AnchorPoint = Vector2.new(1, 0)
	odznak.ZIndex = 6
	odznak.Visible = false
	Styl.stin(odznak, 0.6)
	local znak = Obrazky.misto(odznak, UDim2.fromOffset(16, 14), 20)
	local pocet = Styl.text(odznak, "Count", 28, 3, 18, 22, 19, Styl.INK)
	return {
		t = t, slot = slot, dil = dil, obtah = obtah, ikona = ikona, napis = napis, stitek = stitek, otevrena = false, barva = zaklad,
		odznak = odznak, znak = znak, pocet = pocet, ukazuje = "",
		stin = stin, zamek = zamek, zamceno = nil,
		nad = false, dole = false,
	}
end

function HudLista.postavit(rodic: Frame, polozky: { Polozka }, prst: (t: GuiButton, akce: () -> ()) -> (), klik: (jmeno: string) -> ()): Lista
	local ram = Instance.new("Frame")
	ram.Name = "Menu"
	ram.AnchorPoint = Vector2.new(0.5, 1)
	ram.Position = UDim2.new(0.5, 0, 1, -10)
	ram.Size = UDim2.fromOffset(0, H) -- sirka podle poctu dlazdic, rada je zarovnana na stred
	ram.BackgroundTransparency = 1
	ram.Parent = rodic
	local radaDlazdic = Styl.ram(ram, "Row", 0, 0, 0, 0)
	radaDlazdic.Size = UDim2.fromScale(1, 1)
	Styl.rada(radaDlazdic, MEZERA)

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
		rychle(meritko(d.dil), 0.15, Enum.EasingStyle.Back, { Scale = if d.otevrena then 1.16 else 1 })
		rychle(d.dil, 0.15, Enum.EasingStyle.Quad, {
			BackgroundColor3 = if d.nad and not d.dole then d.barva:Lerp(Styl.BILA, 0.18) else d.barva,
			Position = UDim2.fromOffset(W / 2, 1 + DIL / 2 - (if d.otevrena then 6 else 0)),
		})
	end

	for poradi, p in polozky do
		local d = postavitDlazdici(radaDlazdic, p, poradi)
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
					podrzet(d)
					Styl.poskocit(d.t, 0.8, (i - 1) * 0.025)
				end
			end
			ram.Visible = videt
		end,
		otevrena = function(jmeno: string?)
			for klic, d in podle do
				if d.otevrena ~= (klic == jmeno) then
					d.otevrena = klic == jmeno
					d.obtah.Color = if d.otevrena then Styl.VYBER else Styl.OKRAJ
					podrzet(d)
				end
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
				rychle(d.obtah, 3, Enum.EasingStyle.Quint, { Color = Styl.OKRAJ })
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
			d.zamek.Visible = ano
			d.napis.TextColor3 = if ano then Styl.TLUMENA:Lerp(Styl.VYPNUTA, 0.4) else Styl.TEXT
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
				rychle(d.obtah, 1.4, Enum.EasingStyle.Quad, { Color = Styl.OKRAJ })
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
