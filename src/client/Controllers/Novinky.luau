--!strict
-- Okno What's new s update logem (shared/Novinky). Vlevo hraje ukazka vybrane novinky (client/ScenyNovinek)
-- a listuje se verzemi, vpravo jsou karty novinek dane verze. Ukazky se samy stridaji, dokud si hrac nejakou
-- nevybere. Okno se otevre samo jednou po updatu, jinak tlacitkem s knihou vpravo pod dennimi ukoly.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Klient = script.Parent.Parent
local Obrazky = require(Klient.Obrazky)
local Odemceni = require(Klient.Odemceni)
local Okna = require(Klient.Okna)
local ScenyNovinek = require(Klient.ScenyNovinek)
local Styl = require(Klient.Styl)
local Seznam = require(game:GetService("ReplicatedStorage").Shared.Novinky)
local Sit = require(game:GetService("ReplicatedStorage").Shared.Sit)
local Texty = require(game:GetService("ReplicatedStorage").Shared.Texty)
local Zvuky = require(script.Parent.Zvuky)

local Novinky = {}

local BARVA = Color3.fromHex("E0703A")
local KARTA_W, KARTA_H, MEZERA = 376, 76, 9
local STRIDAT = 7 -- po kolika sekundach prijde dalsi ukazka

type Karta = { t: TextButton, okraj: UIStroke, znak: Frame, nazev: TextLabel, popis: TextLabel }

function Novinky.start()
	local okno = Okna.nove("Novinky", "WhatsNew", "Kniha", Texty.NOVINKY_TITUL, BARVA, 230)
	local verze = 1 -- poradi v Seznam, 1 = nejnovejsi
	local vybrana = 1 -- novinka na jevisti
	local sam = true -- ukazky se stridaji samy
	local odkdy = 0
	local hybat: ((t: number) -> ())? = nil

	-- Jeviste s nazvem verze, pod nim listovani
	local scena = Styl.ram(okno.panel, "Stage", 16, 60, 330, 268, Color3.new(1, 1, 1), 12)
	scena.ClipsDescendants = true
	Styl.obtah(scena, Styl.INK, 4)
	local stitek = Styl.ram(scena, "Caption", 10, 224, 310, 34, Styl.INK, 11)
	stitek.BackgroundTransparency = 0.15
	stitek.ZIndex = 5
	local stitekText = Styl.text(stitek, "Text", 8, 3, 294, 28, 19, Styl.ZLATA)
	local starsi = Styl.tlacitko(okno.panel, "Older", 16, 340, 50, 46, Styl.MODRA, 24)
	starsi.napis.Text = "<"
	local novejsi = Styl.tlacitko(okno.panel, "Newer", 296, 340, 50, 46, Styl.MODRA, 24)
	novejsi.napis.Text = ">"
	local listovani = Styl.ram(okno.panel, "Version", 74, 340, 214, 46, Styl.VNITREK, 12)
	local jmenoVerze = Styl.text(listovani, "Name", 6, 3, 202, 24, 19, Styl.ZLATA)
	local cisloVerze = Styl.text(listovani, "Number", 6, 25, 202, 18, 15, Styl.TLUMENA)

	local posuv = Instance.new("ScrollingFrame")
	posuv.Name = "List"
	posuv.Position = UDim2.fromOffset(356, 56)
	posuv.Size = UDim2.fromOffset(392, 334)
	posuv.BackgroundTransparency = 1
	posuv.BorderSizePixel = 0
	posuv.ScrollBarThickness = 6
	posuv.ScrollBarImageColor3 = Styl.TLUMENA
	posuv.ScrollingDirection = Enum.ScrollingDirection.Y
	posuv.Parent = okno.panel

	local karty: { Karta } = {}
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
		t.Position = UDim2.fromOffset(4, 4 + (i - 1) * (KARTA_H + MEZERA))
		t.Size = UDim2.fromOffset(KARTA_W, KARTA_H)
		t.Parent = posuv
		Styl.zaoblit(t, 13)
		Styl.okraj(t, KARTA_H, 4)
		local okraj = Styl.obtah(t, Styl.INK, 2.5)
		local kostka = Styl.ram(t, "Tile", 9, 9, 54, 54, Styl.PANEL, 12)
		local popis = Styl.text(t, "Text", 74, 31, 294, 38, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
		popis.TextWrapped = true
		popis.TextYAlignment = Enum.TextYAlignment.Top
		karty[i] = {
			t = t, okraj = okraj,
			znak = Obrazky.misto(kostka, UDim2.fromOffset(27, 27), 44),
			nazev = Styl.text(t, "Title", 74, 5, 294, 26, 20, Styl.KREM, Enum.TextXAlignment.Left),
			popis = popis,
		}
		okno.prst(t, function()
			sam = false
			vyber(i)
		end)
	end

	vyber = function(i: number)
		local vydani = Seznam[verze]
		local zmena = vydani.zmeny[i]
		if not zmena then
			return
		end
		vybrana, odkdy = i, os.clock()
		hybat = ScenyNovinek.postavit(scena, zmena.ikona)
		stitekText.Text = zmena.nazev
		Styl.poskocit(stitek, 1.12)
		for k, karta in karty do
			karta.okraj.Color = if k == i then Styl.ZLATA else Styl.INK
			karta.t.BackgroundColor3 = if k == i then Styl.VYBRANA else Styl.KARTA
		end
	end

	local function ukazatVerzi(ktera: number)
		verze = math.clamp(ktera, 1, #Seznam)
		local vydani = Seznam[verze]
		jmenoVerze.Text = vydani.nazev
		cisloVerze.Text = `{vydani.verze}  ·  {vydani.den}`
		for i, karta in karty do
			local zmena = vydani.zmeny[i]
			karta.t.Visible = zmena ~= nil
			if zmena then
				Obrazky.nastav(karta.znak, zmena.ikona)
				karta.nazev.Text = zmena.nazev
				karta.popis.Text = zmena.popis
			end
		end
		posuv.CanvasSize = UDim2.fromOffset(0, 8 + #vydani.zmeny * (KARTA_H + MEZERA))
		posuv.CanvasPosition = Vector2.zero
		Styl.zapnout(starsi, verze < #Seznam, Styl.MODRA)
		Styl.zapnout(novejsi, verze > 1, Styl.MODRA)
		sam = true
		vyber(1)
	end
	okno.prst(starsi.t, function()
		ukazatVerzi(verze + 1)
	end, 1)
	okno.prst(novejsi.t, function()
		ukazatVerzi(verze - 1)
	end, 1)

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

	-- Tlacitko pod dennimi ukoly
	local gui = Instance.new("ScreenGui")
	gui.Name = "WhatsNewButton"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local tl = Styl.tlacitko(gui, "News", 0, 0, 58, 58, BARVA, 18, "Kniha", 38)
	tl.t.AnchorPoint = Vector2.new(1, 0)
	tl.t.Visible = false
	local mera = Instance.new("UIScale")
	mera.Parent = tl.t
	tl.t.Activated:Connect(function()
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
		local v = gui.AbsoluteSize
		local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
		mera.Scale = math.max(m, 0.77)
		tl.t.Position = UDim2.new(1, -16 * m, 0, 74 * m + 66 * mera.Scale)
		local volno = Okna.volno()
		tl.t.Visible = volno
		if nove and volno and Odemceni.ma("Novinky") then -- novy hrac je dostane az po prvnim souboji
			nove = false
			Okna.otevrit("Novinky")
		end
		task.wait(0.25)
	end
end

return Novinky
