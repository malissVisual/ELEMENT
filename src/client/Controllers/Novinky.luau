--!strict
-- Okno What's new s update logem (shared/Novinky). Vlevo nahore se listuje verzemi a pod tim je seznam jejich
-- novinek, vpravo hraje ukazka vybrane novinky (client/ScenyNovinek) a pod ni je jeji popis. Ukazky se samy
-- stridaji, dokud si hrac nejakou nevybere. Okno se otevre samo jednou po updatu, jinak knihou v prave liste.
local RunService = game:GetService("RunService")

local Klient = script.Parent.Parent
local Obrazky = require(Klient.Obrazky)
local Odemceni = require(Klient.Odemceni)
local Okna = require(Klient.Okna)
local PravaLista = require(Klient.PravaLista)
local ScenyNovinek = require(Klient.ScenyNovinek)
local Styl = require(Klient.Styl)
local Seznam = require(game:GetService("ReplicatedStorage").Shared.Novinky)
local Sit = require(game:GetService("ReplicatedStorage").Shared.Sit)
local Texty = require(game:GetService("ReplicatedStorage").Shared.Texty)
local Zvuky = require(script.Parent.Zvuky)

local Novinky = {}

local SIRKA, RADEK, MEZERA = 292, 60, 8 -- radek seznamu: s mezerou 68 bodu, na telefonu 44 px
local RADEK_NEJVIC = 70 -- kratky seznam radky zvetsi, ctyri novinky vyplni celou vysku
local OKRAJ = 3 -- okraj vybraneho radku se musi vejit do posuvneho seznamu
local VYSKA = 304 + 2 * OKRAJ -- posuvny seznam
local STRIDAT = 7 -- po kolika sekundach prijde dalsi ukazka

type Radek = { t: TextButton, okraj: UIStroke, znak: Frame, nazev: TextLabel }

function Novinky.start()
	local okno = Okna.nove("Novinky", "WhatsNew", "Kniha", Texty.NOVINKY_TITUL, 230)
	local verze = 1 -- poradi v Seznam, 1 = nejnovejsi
	local vybrana = 1 -- novinka na jevisti
	local sam = true -- ukazky se stridaji samy
	local odkdy = 0
	local hybat: ((t: number) -> ())? = nil

	-- Vlevo verze (y 40 az 80) a jeji novinky (y 88 az 392)
	local starsi = Styl.tlacitko(okno.panel, "Older", 8, 40, 40, 40, Styl.MODRA, 19, "Vlevo", 20)
	local novejsi = Styl.tlacitko(okno.panel, "Newer", 260, 40, 40, 40, Styl.MODRA, 19, "Vpravo", 20)
	local jmenoVerze = Styl.text(okno.panel, "Name", 56, 38, 196, 24, 19, Styl.TEXT)
	local cisloVerze = Styl.text(okno.panel, "Number", 56, 62, 196, 19, 15, Styl.TLUMENA)
	local posuv = Instance.new("ScrollingFrame")
	posuv.Name = "List"
	posuv.Position = UDim2.fromOffset(8 - OKRAJ, 88 - OKRAJ)
	posuv.Size = UDim2.fromOffset(SIRKA + 2 * OKRAJ, VYSKA)
	posuv.BackgroundTransparency = 1
	posuv.BorderSizePixel = 0
	posuv.ScrollBarThickness = 6
	posuv.ScrollBarImageColor3 = Styl.TLUMENA
	posuv.ScrollingDirection = Enum.ScrollingDirection.Y
	posuv.Parent = okno.panel

	-- Vpravo ukazka 440 x 284 a popis
	local scena = Styl.ram(okno.panel, "Stage", 312, 40, 440, 284, Styl.VNITREK, 10)
	scena.ClipsDescendants = true
	local popis = Styl.text(okno.panel, "Text", 312, 336, 440, 56, 19, Styl.TEXT, Enum.TextXAlignment.Left)
	popis.TextWrapped = true
	popis.TextYAlignment = Enum.TextYAlignment.Top

	local radky: { Radek } = {}
	local vyber: (i: number) -> ()
	local nejvic = 0
	for _, vydani in Seznam do
		nejvic = math.max(nejvic, #vydani.zmeny)
	end
	for i = 1, nejvic do
		local t = Instance.new("TextButton")
		t.Name = "Change" .. i
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.BackgroundColor3 = Styl.KARTA
		t.Position = UDim2.fromOffset(OKRAJ, OKRAJ + (i - 1) * (RADEK + MEZERA))
		t.Size = UDim2.fromOffset(SIRKA, RADEK)
		t.Parent = posuv
		Styl.zaoblit(t, 10)
		local nazev = Styl.text(t, "Title", 58, 6, SIRKA - 68, RADEK - 12, 18, Styl.TEXT, Enum.TextXAlignment.Left)
		nazev.TextWrapped = true
		radky[i] = { t = t, okraj = Styl.obtah(t, Styl.OKRAJ, OKRAJ, true), znak = Obrazky.misto(t, UDim2.fromOffset(30, RADEK / 2), 36), nazev = nazev }
		okno.prst(t, function()
			sam = false
			vyber(i)
		end)
	end

	-- Kdyz hrac seznamem posune, ukazky se prestanou stridat a seznam mu neutika
	local kamPosunuto = 0
	posuv:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if math.abs(posuv.CanvasPosition.Y - kamPosunuto) > 3 then
			sam = false
		end
	end)

	vyber = function(i: number)
		local zmena = Seznam[verze].zmeny[i]
		if not zmena then
			return
		end
		vybrana, odkdy = i, os.clock()
		hybat = ScenyNovinek.postavit(scena, zmena.ikona)
		popis.Text = zmena.popis
		for k, radek in radky do
			radek.okraj.Color = if k == i then Styl.VYBER else Styl.OKRAJ
		end
		if sam then
			-- Vybrany radek zustane videt i v dlouhem seznamu
			local celkem = posuv.AbsoluteCanvasSize.Y
			local kousek = celkem / math.max(posuv.CanvasSize.Y.Offset, 1)
			kamPosunuto = math.clamp((i - 2) * (RADEK + MEZERA) * kousek, 0, math.max(celkem - posuv.AbsoluteWindowSize.Y, 0))
			posuv.CanvasPosition = Vector2.new(0, kamPosunuto)
		end
	end

	local function ukazatVerzi(ktera: number)
		verze = math.clamp(ktera, 1, #Seznam)
		local vydani = Seznam[verze]
		jmenoVerze.Text = vydani.nazev
		cisloVerze.Text = `{vydani.verze}  ·  {vydani.den}`
		local radek = math.clamp(math.floor((VYSKA - 2 * OKRAJ + MEZERA) / #vydani.zmeny) - MEZERA, RADEK, RADEK_NEJVIC)
		local vyska = #vydani.zmeny * (radek + MEZERA) - MEZERA + 2 * OKRAJ
		local sirka = if vyska > VYSKA then SIRKA - 10 else SIRKA -- vedle dlouheho seznamu je posuvnik
		for i, r in radky do
			local zmena = vydani.zmeny[i]
			r.t.Visible = zmena ~= nil
			if zmena then
				Obrazky.nastav(r.znak, zmena.ikona)
				r.znak.Position = UDim2.fromOffset(30, radek / 2)
				r.nazev.Text = zmena.nazev
				r.nazev.Size = UDim2.fromOffset(sirka - 68, radek - 12)
				r.t.Position = UDim2.fromOffset(OKRAJ, OKRAJ + (i - 1) * (radek + MEZERA))
				r.t.Size = UDim2.fromOffset(sirka, radek)
			end
		end
		posuv.CanvasSize = UDim2.fromOffset(0, vyska)
		kamPosunuto = 0
		posuv.CanvasPosition = Vector2.zero
		Styl.zapnout(starsi, verze < #Seznam, Styl.MODRA)
		Styl.zapnout(novejsi, verze > 1, Styl.MODRA)
		sam = true
		vyber(1)
	end
	okno.prst(starsi.t, function()
		ukazatVerzi(verze + 1)
	end, -1)
	okno.prst(novejsi.t, function()
		ukazatVerzi(verze - 1)
	end, -1)

	local minule = 0
	RunService.RenderStepped:Connect(function()
		local ted = os.clock()
		local f = hybat
		if not f or not okno.jeOtevrene() or ted - minule < 1 / 31 then
			return
		end
		minule = ted
		if sam and ted - odkdy > STRIDAT then
			vyber(vybrana % #Seznam[verze].zmeny + 1)
			return
		end
		f(ted - odkdy)
	end)

	PravaLista.bunka(2, "WhatsNewButton", "News", "Kniha", Okna.volno, function()
		Zvuky.hrat("klik")
		Okna.otevrit("Novinky")
	end)

	local zprava = Sit.zprava("Novinky")
	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			ukazatVerzi(1)
			zprava:FireServer("videl")
		end
	end)
	local nove, ptalSe = false, false
	zprava.OnClientEvent:Connect(function(ma: boolean)
		nove = ma
	end)
	Sit.zprava("Stav").OnClientEvent:Connect(function()
		if not ptalSe then
			ptalSe = true
			zprava:FireServer("mam")
		end
	end)

	while true do
		if nove and Okna.volno() and Odemceni.ma("Novinky") then -- novy hrac je dostane az po prvnim souboji
			nove = false
			Okna.otevrit("Novinky")
		end
		task.wait(0.25)
	end
end

return Novinky
