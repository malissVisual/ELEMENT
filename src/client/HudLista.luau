--!strict
-- Dolni lista hlavni obrazovky: jeden tmavy pruh a v nem stejne siroke bunky, ktere otviraji Build a okna. Ikona
-- a pod ni nazev lezi uvnitr bunky, bunky deli tenka linka. Cerveny odznak rika, kolik veci uvnitr ceka.
-- Zamcena bunka je ztlumena s malym zamkem, dokud hrac nema budovu, ke ktere patri; klik i na ni otevre okno,
-- to rekne, co chybi. Sipka ukazuje na bunku, kterou prave radi ukol vlevo.
-- Novy hrac ma bunky postupne: lista se roztahne a nova do ni vyskoci (client/Odemceni).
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
	otevrena: (jmeno: string?) -> (), -- zluta bunka, jejiz okno je otevrene
	odznak: (jmeno: string, popis: string?) -> (), -- pocet nebo vykricnik, nil = nic neceka
	zamknout: (jmeno: string, ano: boolean) -> (),
	pridat: (jmeno: string, slavit: boolean) -> (), -- bunka se poprve ukaze (do te doby v liste neni)
	radit: (jmeno: string?) -> (), -- kam ukazuje sipka
	tik: () -> (),
}
type Bunka = {
	t: TextButton, slot: Frame, plocha: Frame, obtah: UIStroke, linka: Frame, ikona: Frame, napis: TextLabel,
	odznak: Frame, pocet: TextLabel, ukazuje: string,
	zamek: Frame, zamceno: boolean?,
	otevrena: boolean, nad: boolean, dole: boolean,
}

local W, H = 92, 80
HudLista.ODSPODU = 10 -- mezera pod listou
HudLista.VYSKA = H
local DOMA = UDim2.fromOffset(W / 2, 31)
local ZAMEK = UDim2.fromOffset(W - 18, 16)

local function rychle(prvek: Instance, cas: number, styl: Enum.EasingStyle, kam: { [string]: any })
	TweenService:Create(prvek, TweenInfo.new(cas, styl, Enum.EasingDirection.Out), kam):Play()
end

-- Zvyrazneny okraj dohasne. Tween konci jen priblizne na barve Styl.OKRAJ, Styl.obtah by v ni klid nepoznal
-- a silny okraj by zustal svitit. Styl.INK je taky klid a od konce tweenu se lisi, okraj tedy vzdy zmizi.
function HudLista.zhasnout(cara: UIStroke, popis: TweenInfo)
	local t = TweenService:Create(cara, popis, { Color = Styl.OKRAJ })
	t.Completed:Connect(function(stav: Enum.PlaybackState)
		if stav == Enum.PlaybackState.Completed then
			cara.Color = Styl.INK
		end
	end)
	t:Play()
end

-- Meritko bunky. Jmenuje se jako u Styl.poskocit, aby na bunce bylo jen jedno.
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

local function postavitBunku(rodic: Frame, p: Polozka, poradi: number): Bunka
	local slot = Styl.ram(rodic, "Slot" .. poradi, 0, 0, W, H)
	slot.LayoutOrder = poradi
	slot.Visible = false
	local linka = Styl.ram(slot, "Line", -1, 0, 2, H, Styl.OKRAJ)
	linka.BackgroundTransparency = 0.4
	local t = Instance.new("TextButton")
	t.Name = p.jmeno
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromOffset(W, H)
	t.BackgroundTransparency = 1
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Parent = slot
	-- Plocha pod mysi a zluty okraj otevrene bunky
	local plocha = Styl.ram(t, "Tile", 4, 4, W - 8, H - 8, Styl.VYBRANA, 8)
	plocha.BackgroundTransparency = 1
	local obtah = Styl.obtah(plocha, Styl.OKRAJ, 3, true)
	local ikona = Obrazky.ikona(t, p.jmeno, DOMA, 46)
	local napis = Styl.text(t, "Caption", 4, 54, W - 8, 22, 18)
	napis.Text = p.text
	if p.klavesa then
		Klavesy.stitek(t, p.klavesa, UDim2.fromOffset(14, 14))
	end
	local zamek = Obrazky.ikona(t, "Zamek", ZAMEK, 22)
	zamek.ZIndex = 4
	zamek.Visible = false
	local odznak = Styl.ram(t, "Ready", W - 8, 6, 22, 22, Styl.CERVENA, 11)
	odznak.AnchorPoint = Vector2.new(1, 0)
	odznak.ZIndex = 5
	odznak.Visible = false
	local pocet = Styl.text(odznak, "Count", 0, 0, 22, 22, 17)
	pocet.Size = UDim2.fromScale(1, 1)
	return {
		t = t, slot = slot, plocha = plocha, obtah = obtah, linka = linka, ikona = ikona, napis = napis,
		odznak = odznak, pocet = pocet, ukazuje = "",
		zamek = zamek, zamceno = nil,
		otevrena = false, nad = false, dole = false,
	}
end

function HudLista.postavit(rodic: Frame, polozky: { Polozka }, prst: (t: GuiButton, akce: () -> ()) -> (), klik: (jmeno: string) -> ()): Lista
	local ram = Styl.ram(rodic, "Menu", 0, 0, 0, H, Styl.PANEL, Styl.ROH) -- sirka podle poctu bunek
	ram.AnchorPoint = Vector2.new(0.5, 1)
	ram.Position = UDim2.new(0.5, 0, 1, -HudLista.ODSPODU)
	ram.Visible = false
	Styl.podlozka(ram)
	Styl.stin(ram)
	local rada = Styl.ram(ram, "Row", 0, 0, 0, 0)
	rada.Size = UDim2.fromScale(1, 1)
	Styl.rada(rada, 0)

	local vListe = 0
	local maBytVidet = true
	local bunky: { Bunka } = {}
	local podle: { [string]: Bunka } = {}

	local function poskokIkony(d: Bunka)
		d.ikona.Position = DOMA - UDim2.fromOffset(0, 6)
		d.ikona.Rotation = -12
		rychle(d.ikona, 0.4, Enum.EasingStyle.Bounce, { Position = DOMA, Rotation = 0 })
	end

	local function podrzet(d: Bunka)
		rychle(meritko(d.t), 0.12, Enum.EasingStyle.Quad, { Scale = if d.dole then 0.94 else 1 })
		rychle(d.plocha, 0.12, Enum.EasingStyle.Quad, { BackgroundTransparency = if d.nad or d.dole or d.otevrena then 0.35 else 1 })
	end

	local function barvaNapisu(d: Bunka)
		d.napis.TextColor3 = if d.otevrena then Styl.VYBER elseif d.zamceno then Styl.TLUMENA else Styl.TEXT
	end

	for poradi, p in polozky do
		local d = postavitBunku(rada, p, poradi)
		bunky[poradi] = d
		podle[p.jmeno] = d
		d.t.MouseEnter:Connect(function()
			-- Prst na bunku nenajizdi, jen ji mackne
			if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch and not d.nad then
				d.nad = true
				podrzet(d)
				poskokIkony(d)
			end
		end)
		d.t.MouseLeave:Connect(function()
			if d.nad or d.dole then
				d.nad, d.dole = false, false
				podrzet(d)
			end
		end)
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

	-- Prvni bunka v liste linku vlevo nema
	local function srovnatLinky()
		local prvni = true
		for _, d in bunky do
			if d.slot.Visible then
				d.linka.Visible = not prvni
				prvni = false
			end
		end
	end

	-- Sipka nad bunkou, kterou chce rada otevrit. Pohupuje se sama.
	local sipka = Obrazky.ikona(ram, "Sipka", UDim2.fromOffset(0, -26), 32)
	sipka.Parent = nil
	local houpani = TweenService:Create(sipka, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = UDim2.new(0.5, 0, 0, -22) })
	local sipkaKde: string? = nil

	local kyv = 0
	return {
		ram = ram,
		ukazat = function(videt: boolean)
			maBytVidet = videt
			local ted = videt and vListe > 0
			if ted and not ram.Visible then
				for i, d in bunky do
					d.nad, d.dole = false, false
					podrzet(d)
					Styl.poskocit(d.t, 0.85, (i - 1) * 0.02)
				end
			end
			ram.Visible = ted
		end,
		otevrena = function(jmeno: string?)
			for klic, d in podle do
				if d.otevrena ~= (klic == jmeno) then
					d.otevrena = klic == jmeno
					d.obtah.Color = if d.otevrena then Styl.VYBER else Styl.OKRAJ
					barvaNapisu(d)
					podrzet(d)
				end
			end
		end,
		odznak = function(jmeno: string, popis: string?)
			local d = podle[jmeno]
			if not d or d.ukazuje == (popis or "") then
				return
			end
			d.ukazuje = popis or ""
			d.odznak.Visible = popis ~= nil
			if popis then
				d.pocet.Text = popis
				d.odznak.Size = UDim2.fromOffset(12 + 10 * #popis, 22)
				Styl.poskocit(d.odznak, 1.4)
				poskokIkony(d)
			end
		end,
		pridat = function(jmeno: string, slavit: boolean)
			local d = podle[jmeno]
			if not d or d.slot.Visible then
				return
			end
			vListe += 1
			d.slot.Visible = true
			srovnatLinky()
			local sirka = UDim2.fromOffset(vListe * W, H)
			ram.Visible = maBytVidet
			if not slavit then
				ram.Size = sirka
				return
			end
			-- Lista se roztahne a bunka vyskoci mezi ostatni
			rychle(ram, 0.35, Enum.EasingStyle.Quad, { Size = sirka })
			d.slot.Size = UDim2.fromOffset(0, H)
			rychle(d.slot, 0.35, Enum.EasingStyle.Quad, { Size = UDim2.fromOffset(W, H) })
			local m = meritko(d.t)
			m.Scale = 0
			TweenService:Create(m, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.12), { Scale = 1 }):Play()
			d.obtah.Color = Styl.VYBER
			HudLista.zhasnout(d.obtah, TweenInfo.new(3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out))
			poskokIkony(d)
		end,
		zamknout = function(jmeno: string, ano: boolean)
			local d = podle[jmeno]
			if not d or d.zamceno == ano then
				return
			end
			local odemceno = d.zamceno == true
			d.zamceno = ano
			d.zamek.Visible = ano
			barvaNapisu(d)
			local obrazek = d.ikona:FindFirstChild("Obrazek")
			if obrazek and obrazek:IsA("ImageLabel") then
				obrazek.ImageTransparency = if ano then 0.6 else 0
			end
			if odemceno then
				-- Hrac prave ziskal budovu: zamek spadne a bunka ozije
				d.zamek.Visible = true
				rychle(d.zamek, 0.5, Enum.EasingStyle.Quad, { Position = ZAMEK + UDim2.fromOffset(0, 48), Rotation = 130 })
				task.delay(0.5, function()
					d.zamek.Visible = d.zamceno == true
					d.zamek.Position, d.zamek.Rotation = ZAMEK, 0
				end)
				Styl.poskocit(d.t, 1.15)
				poskokIkony(d)
				d.obtah.Color = Styl.VYBER
				HudLista.zhasnout(d.obtah, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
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
			-- Bunka s odznakem se obcas ozve
			if os.clock() - kyv > 5 then
				kyv = os.clock()
				for _, d in bunky do
					if d.odznak.Visible and not d.nad then
						poskokIkony(d)
					end
				end
			end
		end,
	}
end

return HudLista
