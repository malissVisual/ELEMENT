--!strict
-- Training Dojo (napad autora 24. 12., prototyp Config.PROTOTYP.UTOKY): vyzva Train u vchodu, okno na uceni
-- utoku a kratka scena, ve ktere mazlicek novy utok zkusi na panakovi.
-- Okno (client/Okna): vlevo jeviste s mazlickem (nejdriv partak, sipkami dalsi) a jeho ctyri utoky,
-- vpravo karty utoku, ktere se muze naucit. Seznam a ceny jsou v Shared.Utoky, rozhoduje Systems/Dojo.
-- S plnymi sloty se po Learn nejdriv vybere, ktery utok ustoupi. Zapomenuty utok si uroven pamatuje.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Budova = require(ReplicatedStorage.Shared.Dojo)
local Sit = require(ReplicatedStorage.Shared.Sit)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)
local Partak = require(script.Parent.Partak)
local Sber = require(script.Parent.Sber)
local Zvuky = require(script.Parent.Zvuky)

local Dojo = {}

type Tvor = { id: number, druh: string, level: number, xp: number, utoky: { [string]: number }?, sloty: { string }? }
type Stav = { tvorove: { Tvor }, jidlo: number }

local hrac = Players.LocalPlayer
local hex = Color3.fromHex
local CERVENA = hex("C4423E")
local OBECNA = hex("8E68B8") -- utok bez zivlu
local OKNO = "Dojo"
local DOSAH = 10

local stav: Stav? = nil
local vybrany = 0
local vymena: string? = nil -- utok, pro ktery hrac prave vybira slot
local kreslit: (() -> ())? = nil
local poUspechu: ((co: string, utok: string) -> ())? = nil
local bezi = false -- scena

local function cislo(atribut: string): number
	local v = hrac:GetAttribute(atribut)
	return if typeof(v) == "number" then v else 0
end

local function najitTvora(id: number): Tvor?
	for _, tvor in if stav then stav.tvorove else {} do
		if tvor.id == id then
			return tvor
		end
	end
	return nil
end

local function barvaUtoku(u: Utoky.Utok): Color3
	return if u.zivel then Druhy.BARVY_ELEMENTU[u.zivel]:Lerp(Styl.INK, 0.25) else OBECNA
end

-- Dojo na vlastnim ostrove
local function budova(): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. cislo("Ostrov"))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local model = obsah and obsah:FindFirstChild(Budova.JMENO)
	return if model and model:IsA("Model") then model else nil
end

---------------------------------------------------------------------------------------------------
-- Okno
---------------------------------------------------------------------------------------------------

type Pecky = { Frame }
local function pecky(rodic: Instance, x: number, y: number): Pecky
	local seznam: Pecky = {}
	for i = 1, Utoky.NEJVIC_UROVEN do
		local f = Styl.ram(rodic, "Pip" .. i, x + (i - 1) * 15, y, 11, 11, Styl.INK, 4)
		Styl.obtah(f, Styl.INK, 1.5)
		seznam[i] = f
	end
	return seznam
end
local function ukazatPecky(p: Pecky, uroven: number)
	for i, f in p do
		f.BackgroundColor3 = if i <= uroven then Styl.ZLATA else Styl.VYPNUTA
	end
end

type Slot = { b: Styl.Tlacitko, znak: Frame, jmeno: TextLabel, pod: TextLabel, pecky: Pecky, id: string }
type Karta = {
	f: Frame,
	obtah: UIStroke,
	podklad: Frame,
	znak: Frame,
	zivel: Frame,
	jmeno: TextLabel,
	popis: TextLabel,
	nabiji: TextLabel,
	pecky: Pecky,
	b: Styl.Tlacitko,
	ceny: { zlato: TextLabel, jidlo: TextLabel, gemy: TextLabel, znaky: { Frame } },
	id: string,
}

local function postavit()
	local T = Texty.DOJO
	local okno = Okna.nove(OKNO, "TrainingDojo", "Dojo", T.jmeno, CERVENA, 232)
	local prst = okno.prst
	local hlavni = Styl.ram(okno.panel, "Main", 0, 0, 760, 400)
	local zlato = Styl.cip(hlavni, "Gold", 330, 12, 122, 34, Styl.VNITREK, "Zlato", 17)
	local jidlo = Styl.cip(hlavni, "Food", 460, 12, 116, 34, Styl.VNITREK, "bobule", 17)
	local gemy = Styl.cip(hlavni, "Gems", 584, 12, 92, 34, Styl.VNITREK, "Gemy", 17)

	-- Jeviste
	local jeviste = Styl.ram(hlavni, "Stage", 14, 44, 264, 342, Styl.VNITREK, 16)
	local pozadi = Styl.ram(jeviste, "Backdrop", 0, 0, 264, 178, Styl.KARTA, 16)
	Styl.ram(jeviste, "Cover", 0, 158, 264, 26, Styl.VNITREK)
	local plocha = Styl.ram(jeviste, "Pet", 32, 0, 200, 158)
	local scena = Obrazky.scena(plocha, 200 / 158)
	local jmeno = Styl.text(jeviste, "Name", 14, 162, 172, 26, 21, nil, Enum.TextXAlignment.Left)
	local uroven = Styl.text(jeviste, "Level", 186, 162, 64, 26, 16, Styl.TLUMENA, Enum.TextXAlignment.Right)
	local rada = Styl.text(jeviste, "Hint", 14, 188, 236, 18, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local prazdno = Styl.text(jeviste, "Empty", 24, 200, 216, 60, 18, Styl.TLUMENA)
	prazdno.Text = T.zadny
	local uhel, skokOd = 0, 0

	local function posunout(o: number)
		local s = stav
		if not s or #s.tvorove == 0 then
			return
		end
		local kde = 1
		for i, tvor in s.tvorove do
			if tvor.id == vybrany then
				kde = i
			end
		end
		vybrany = s.tvorove[(kde - 1 + o) % #s.tvorove + 1].id
		vymena = nil
		skokOd = os.clock()
		if kreslit then
			kreslit()
		end
	end
	local sipky: { TextButton } = {}
	for i, o in { -1, 1 } do
		local b = Styl.tlacitko(jeviste, if o < 0 then "Previous" else "Next", if o < 0 then 8 else 212, 62, 44, 46, Styl.MODRA, 22)
		b.napis.Text = if o < 0 then "<" else ">"
		b.t.ZIndex = 4
		prst(b.t, function()
			posunout(o)
		end)
		sipky[i] = b.t
	end

	-- Ctyri utoky, se kterymi jde do souboje: dva vrozene a dva naucene
	local sloty: { Slot } = {}
	for i = 1, 4 do
		local b = Styl.tlacitko(jeviste, "Slot" .. i, 10 + (i - 1) % 2 * 124, 210 + (i - 1) // 2 * 65, 120, 60, Styl.KARTA, 15)
		b.obsah.Visible = false
		local sl: Slot = {
			b = b,
			znak = Obrazky.misto(b.t, UDim2.fromOffset(20, 27), 28),
			jmeno = Styl.text(b.t, "Name", 38, 5, 78, 30, 15, nil, Enum.TextXAlignment.Left),
			pod = Styl.text(b.t, "Note", 38, 35, 78, 16, 15, Styl.TLUMENA, Enum.TextXAlignment.Left),
			pecky = pecky(b.t, 39, 38),
			id = "",
		}
		sl.jmeno.TextWrapped = true
		sloty[i] = sl
		if i > 2 then
			prst(b.t, function()
				local novy = vymena
				if novy and sl.id ~= "" then
					vymena = nil
					Sit.zprava("Dojo"):FireServer(vybrany, novy, sl.id)
					if kreslit then
						kreslit()
					end
				end
			end)
		end
	end

	-- Karty utoku
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "Attacks"
	seznam.Position = UDim2.fromOffset(288, 56)
	seznam.Size = UDim2.fromOffset(462, 332)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 6
	seznam.ScrollBarImageColor3 = Styl.TLUMENA
	seznam.ScrollingDirection = Enum.ScrollingDirection.Y
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = hlavni
	local KW, KH = 220, 128
	local karty: { Karta } = {}

	local function klikKarta(id: string)
		local tvor = najitTvora(vybrany)
		if not tvor then
			return
		end
		if vymena == id then
			vymena = nil
		elseif not table.find(tvor.sloty or {}, id) and #(tvor.sloty or {}) >= Utoky.SLOTU then
			vymena = id
		else
			vymena = nil
			Sit.zprava("Dojo"):FireServer(vybrany, id)
		end
		if kreslit then
			kreslit()
		end
	end

	local function novaKarta(i: number): Karta
		local f = Styl.ram(seznam, "Attack" .. i, 6 + (i - 1) % 2 * (KW + 8), 6 + (i - 1) // 2 * (KH + 8), KW, KH, Styl.KARTA, 14)
		Styl.okraj(f, KH, 5)
		local obtah = Styl.obtah(f, Styl.INK, 2.5)
		local podklad = Styl.ram(f, "IconBack", 8, 8, 46, 46, Styl.INK, 10)
		local b = Styl.tlacitko(f, "Buy", 4, 84, KW - 8, 38, Styl.ZELENA, 15)
		-- Uroven 3 stoji zlato, jidlo i gemy: napis a tri ceny se vejdou jen s malymi mezerami
		local mezery = b.obsah:FindFirstChildOfClass("UIListLayout")
		if mezery then
			mezery.Padding = UDim.new(0, 3)
		end
		b.napis.LayoutOrder = 1
		local znaky: { Frame } = {}
		local function castka(klic: string, poradi: number): TextLabel
			local znak = Styl.znak(b.obsah, klic, 16, poradi)
			table.insert(znaky, znak)
			return Styl.volnyText(b.obsah, klic .. "Cost", 32, 15, nil, poradi + 1)
		end
		local k: Karta = {
			f = f,
			obtah = obtah,
			podklad = podklad,
			znak = Obrazky.misto(podklad, UDim2.fromOffset(23, 23), 34),
			zivel = Obrazky.misto(f, UDim2.fromOffset(KW - 18, 18), 22),
			jmeno = Styl.text(f, "Name", 62, 6, 122, 22, 18, nil, Enum.TextXAlignment.Left),
			popis = Styl.text(f, "Info", 62, 45, 150, 36, 15, Styl.KREM, Enum.TextXAlignment.Left),
			nabiji = Styl.text(f, "Rest", 110, 28, 102, 16, 15, Styl.TLUMENA, Enum.TextXAlignment.Right),
			pecky = pecky(f, 63, 31),
			b = b,
			ceny = { zlato = castka("Zlato", 2), jidlo = castka("bobule", 4), gemy = castka("Gemy", 6), znaky = znaky },
			id = "",
		}
		k.popis.TextWrapped = true
		k.popis.TextYAlignment = Enum.TextYAlignment.Top
		prst(b.t, function()
			klikKarta(k.id)
		end)
		return k
	end

	local function kreslitSlot(i: number, tvor: Tvor?, druh: Druhy.Druh?)
		local sl = sloty[i]
		local id = if tvor and i > 2 then (tvor.sloty or {})[i - 2] or "" else ""
		local u = if id ~= "" then Utoky.najit(id) else nil
		sl.id = if u then id else ""
		local meni = vymena ~= nil and u ~= nil
		sl.b.obtah.Color = if meni then Styl.ZLATA else Styl.INK
		sl.b.t.Active = meni
		sl.znak.Visible = tvor ~= nil and (i <= 2 or u ~= nil)
		sl.pod.Visible = u == nil and i <= 2
		for _, p in sl.pecky do
			p.Visible = u ~= nil
		end
		if i <= 2 then
			sl.jmeno.Text = if i == 1 then Texty.UTOK_ZAKLADNI else Texty.UTOK_ELEMENT
			sl.pod.Text = T.vrozeny
			Obrazky.nastav(sl.znak, if i == 1 or not druh then "Souboj" else druh.elementy[1])
			sl.b.t.BackgroundColor3 = Styl.KARTA
		elseif u and tvor then
			sl.jmeno.Text = u.jmeno
			Obrazky.nastav(sl.znak, u.znak)
			ukazatPecky(sl.pecky, (tvor.utoky or {})[id] or 1)
			sl.b.t.BackgroundColor3 = barvaUtoku(u)
		else
			sl.jmeno.Text = T.prazdny
			sl.b.t.BackgroundColor3 = Styl.INK
		end
	end

	local function kreslitKartu(k: Karta, u: Utoky.Utok, tvor: Tvor)
		k.id = u.id
		local ma = (tvor.utoky or {})[u.id] or 0
		local veSlotu = table.find(tvor.sloty or {}, u.id) ~= nil
		k.podklad.BackgroundColor3 = barvaUtoku(u)
		Obrazky.nastav(k.znak, u.znak)
		k.zivel.Visible = u.zivel ~= nil
		if u.zivel then
			Obrazky.nastav(k.zivel, u.zivel)
		end
		k.jmeno.Text = u.jmeno
		k.popis.Text = u.popis
		k.nabiji.Text = T.nabiji(u.ceka)
		ukazatPecky(k.pecky, ma)
		k.obtah.Color = if vymena == u.id or veSlotu then Styl.ZLATA else Styl.INK
		k.f.BackgroundColor3 = if veSlotu then Styl.VYBRANA else Styl.KARTA

		local cena: Utoky.Cena? = if ma == 0 or veSlotu then Utoky.cena(u, ma + 1) else nil
		local chybiLevel = cena ~= nil and tvor.level < cena.level
		local ukazCenu = cena ~= nil and not chybiLevel and vymena ~= u.id
		local c = k.ceny
		local mam = { cislo("Zlato"), if stav then stav.jidlo else 0, cislo("Gemy") }
		local dost = true
		for i, popisek in { c.zlato, c.jidlo, c.gemy } do
			local kolik = if cena then (if i == 1 then cena.zlato elseif i == 2 then cena.jidlo else cena.gemy) else 0
			popisek.Visible = ukazCenu and kolik > 0
			c.znaky[i].Visible = popisek.Visible
			popisek.Text = Styl.sCarkami(kolik)
			popisek.TextColor3 = if mam[i] >= kolik then Styl.KREM else Styl.CHYBI
			dost = dost and mam[i] >= kolik
		end
		if vymena == u.id then
			k.b.napis.Text = T.zrusit
			Styl.zapnout(k.b, true, Styl.CERVENA)
		elseif ma > 0 and not veSlotu then
			k.b.napis.Text = T.pouzij
			Styl.zapnout(k.b, true, Styl.MODRA)
		elseif not cena then
			k.b.napis.Text = T.nejvys
			Styl.zapnout(k.b, false, Styl.ZELENA)
		elseif chybiLevel then
			k.b.napis.Text = T.uroven(cena.level)
			Styl.zapnout(k.b, false, Styl.ZELENA)
		else
			k.b.napis.Text = if ma == 0 then T.nauc else T.vylepsi
			Styl.zapnout(k.b, dost, if ma == 0 then Styl.ZELENA else hex("C8963A"))
		end
	end

	local function prekreslit()
		local s = stav
		if not s then
			return
		end
		local tvor = najitTvora(vybrany)
		if not tvor and #s.tvorove > 0 then
			tvor = s.tvorove[1]
			vybrany = s.tvorove[1].id
			vymena = nil
		end
		zlato.Text = Styl.sCarkami(cislo("Zlato"))
		jidlo.Text = Styl.sCarkami(s.jidlo)
		gemy.Text = Styl.sCarkami(cislo("Gemy"))
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		plocha.Visible = druh ~= nil
		prazdno.Visible = druh == nil
		for _, t in sipky do
			t.Visible = #s.tvorove > 1
		end
		jmeno.Text = if druh then druh.jmeno else ""
		uroven.Text = if tvor then `Lv {tvor.level}` else ""
		rada.Text = if vymena then T.vyber else T.slotu
		rada.TextColor3 = if vymena then Styl.ZLATA else Styl.TLUMENA
		for i = 1, 4 do
			sloty[i].b.t.Visible = druh ~= nil
			kreslitSlot(i, tvor, druh)
		end
		local nabidka: { Utoky.Utok } = {}
		if tvor and druh then
			local barva = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
			pozadi.BackgroundColor3 = barva:Lerp(Styl.INK, 0.4)
			scena.ukaz(druh.id, Druhy.faze(tvor.level), barva)
			nabidka = Utoky.proDruh(druh)
		end
		for i, u in nabidka do
			local k = karty[i]
			if not k then
				k = novaKarta(i)
				karty[i] = k
			end
			k.f.Visible = true
			kreslitKartu(k, u, tvor :: Tvor)
		end
		for i = #nabidka + 1, #karty do
			karty[i].f.Visible = false
		end
		seznam.CanvasSize = UDim2.fromOffset(0, math.ceil(#nabidka / 2) * (KH + 8) + 8)
	end
	kreslit = function()
		if okno.jeOtevrene() then
			prekreslit()
		end
	end
	poUspechu = function(co: string, utok: string)
		if okno.jeOtevrene() then
			skokOd = os.clock()
			local u = Utoky.najit(utok)
			Styl.vyletet(jeviste, 132, 90, Texty.DOJO.hotovo(co, if u then u.jmeno else "", 1), Styl.ZLATA)
			for _, sl in sloty do
				if sl.id == utok then
					Styl.poskocit(sl.znak, 1.5)
				end
			end
		end
	end

	local toceni: RBXScriptConnection? = nil
	okno.poZmene(function(otevrene: boolean)
		if toceni then
			toceni:Disconnect()
			toceni = nil
		end
		vymena = nil
		if not otevrene then
			return
		end
		uhel, skokOd = 0, os.clock()
		seznam.CanvasPosition = Vector2.zero
		prekreslit()
		toceni = RunService.RenderStepped:Connect(function(dt: number)
			local ted = os.clock()
			uhel += dt * 0.6
			local t = (ted - skokOd) / 0.38
			scena.tocit(uhel, if t < 1 then math.sin(t * math.pi) * 0.16 else 0)
			if vymena then
				for i = 3, 4 do
					sloty[i].b.obtah.Color = if sloty[i].id ~= "" and ted * 2 % 1 < 0.6 then Styl.ZLATA else Styl.INK
				end
			end
		end)
	end)
	for _, atribut in { "Zlato", "Gemy" } do
		hrac:GetAttributeChangedSignal(atribut):Connect(function()
			if kreslit then
				kreslit()
			end
		end)
	end
end

local function otevrit()
	if bezi then
		return
	end
	local partak = Partak.zvoleny()
	if partak > 0 and najitTvora(partak) then
		vybrany = partak
	end
	Okna.otevrit(OKNO)
end

---------------------------------------------------------------------------------------------------
-- Scena: mazlicek zkusi novy utok na panakovi
---------------------------------------------------------------------------------------------------

local MERITKO = { 0.13, 0.16, 0.19 }

local function napisSceny(popis: string, uroven: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = "DojoScene"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 41
	local t = Instance.new("TextLabel")
	t.Name = "Title"
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.2)
	t.Size = UDim2.fromScale(0.8, 0.12)
	t.BackgroundTransparency = 1
	t.FontFace = Styl.PISMO
	t.TextColor3 = Styl.ZLATA
	t.TextStrokeColor3 = Styl.INK
	t.TextStrokeTransparency = 0
	t.Text = popis
	Obrazky.limit(t, 52)
	t.Parent = gui
	local hvezdy = Styl.ram(gui, "Stars", 0, 0, 100, 30)
	hvezdy.AnchorPoint = Vector2.new(0.5, 0.5)
	hvezdy.Position = UDim2.fromScale(0.5, 0.29)
	Styl.rada(hvezdy, 6)
	for i = 1, Utoky.NEJVIC_UROVEN do
		Styl.znak(hvezdy, if i <= uroven then "Passy" else "HvezdaNe", 28, i)
	end
	gui.Parent = hrac:WaitForChild("PlayerGui")
	Styl.poskocit(t, 0.4)
	Styl.poskocit(hvezdy, 0.4, 0.12)
	return gui
end

local function zahratScenu(tvor: Tvor, u: Utoky.Utok, uroven: number, co: string)
	local model = budova()
	local kamera = workspace.CurrentCamera
	local panak = model and model:FindFirstChild("Dummy")
	if bezi or not model or not panak or not panak:IsA("Model") or not kamera or kamera.CameraType ~= Enum.CameraType.Custom then
		if poUspechu then
			poUspechu(co, u.id)
		end
		return
	end
	local misto = model:GetPivot()
	local faze = Druhy.faze(tvor.level)
	local stoji = misto * Budova.MAZLICEK
	local mazlicek = StudsPets.create(tvor.druh, stoji, MERITKO[faze] or 0.16, faze)
	if not mazlicek then
		return
	end
	bezi = true
	local vratit = Okna.jeOtevrene()
	Okna.zavrit()
	mazlicek.Name = "DojoPet"
	mazlicek.Parent = workspace
	local panakStoji = misto * Budova.PANAK

	-- Pohled zevnitr zpoza panaka, aby bylo mazlickovi videt do tvare. Kdyz neco stoji v ceste, z druhe strany.
	local kam = (misto * CFrame.new(0, 1.9, -1.2)).Position
	local odkud = (misto * CFrame.new(-5.9, 3.7, 5)).Position
	local filtr = RaycastParams.new()
	filtr.FilterDescendantsInstances = if hrac.Character then { model, hrac.Character } else { model }
	if workspace:Raycast(kam, odkud - kam, filtr) then
		odkud = (misto * CFrame.new(5.9, 3.7, 5)).Position
	end
	-- Lista a rada nahore by prekryvaly napis sceny
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local hud = plocha and plocha:FindFirstChild("Hud")
	local hudBylo = hud ~= nil and hud:IsA("ScreenGui") and hud.Enabled
	if hudBylo then
		(hud :: ScreenGui).Enabled = false
	end
	kamera.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(kamera, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.lookAt(odkud, kam), FieldOfView = 55 }):Play()

	local preskocit = false
	local vrstva = Sceny.preskoceni("DojoSkip", function()
		preskocit = true
	end)
	local figurka = Pohyb.figurka(mazlicek)
	local hotovo = 0 -- os.clock(), kdy se zacal radovat
	local skokMazlicka, uder = -10, -10 -- os.clock() posledniho skoku a zasahu
	local spojeni = RunService.RenderStepped:Connect(function()
		local ted = os.clock()
		local t = (ted - skokMazlicka) / 0.4
		local kde = stoji * (if t < 1 then CFrame.new(0, math.sin(t * math.pi) * 1.1, -math.sin(t * math.pi) * 1.2) else CFrame.new(0, 0.05 + 0.05 * math.sin(ted * 4), 0))
		if figurka then
			Pohyb.poza(figurka, kde, if hotovo > 0 then Pohyb.nalada("radost", ted - hotovo) elseif t < 1.6 then Pohyb.nalada("rev", t * 0.4) else Pohyb.nalada("klid", ted))
		else
			mazlicek:PivotTo(kde)
		end
		if panak.Parent then
			local d = ted - uder
			panak:PivotTo(panakStoji * (if d < 0.9 then CFrame.Angles(0.45 * math.exp(-4 * d) * math.cos(d * 16), 0, 0) else CFrame.identity))
		end
	end)
	local function cekat(jak: number)
		local konec = os.clock() + jak
		while os.clock() < konec and not preskocit do
			task.wait()
		end
	end

	local bublina: Part? = nil
	local napis: ScreenGui? = nil
	-- Chyba uprostred sceny nesmi nechat hrace se zamcenou kamerou
	local vPoradku, chyba = pcall(function()
		local vyska = select(2, mazlicek:GetBoundingBox()).Y
		local stred = (stoji * CFrame.new(0, vyska / 2, 0)).Position
		local cil = (panakStoji * CFrame.new(0, 2.1, 0)).Position
		local barva = if u.zivel then Druhy.BARVY_ELEMENTU[u.zivel]:Lerp(Sceny.BILA, 0.2) else UtokEfekt.OBECNA
		cekat(0.55)
		if not preskocit then
			if u.leceni then
				UtokEfekt.leceni(stred, vyska * 0.6)
				Zvuky.hrat("krmeni")
				cekat(0.6)
			end
			if u.posila then
				UtokEfekt.posila(stoji.Position, vyska * 0.6)
				Zvuky.hrat("level")
				cekat(0.6)
			end
			if u.stit then
				bublina = UtokEfekt.bublina(stred, vyska * 1.4 + 0.8)
				Zvuky.hrat("dosed")
				cekat(0.4)
			end
		end
		for _ = 1, math.max(1, #u.zasahy) do
			if preskocit then
				break
			end
			skokMazlicka = os.clock()
			task.wait(UtokEfekt.strela(u.jak, stred, cil, panakStoji.Position, barva))
			uder = os.clock()
			UtokEfekt.jiskry(cil, barva, 8, 0.45, 10, 20)
			Zvuky.hrat(if u.jak == "silny" or u.posila then "uderSilny" else "uder")
			cekat(0.18)
		end
		if not preskocit then
			cekat(0.25)
		end
		Zvuky.hrat("vylepseni")
		UtokEfekt.jiskry(stred + Vector3.new(0, vyska, 0), Sceny.ZLATA, 24, 0.5, 14, 16)
		skokMazlicka = os.clock()
		preskocit = false
		hotovo = os.clock()
		napis = napisSceny(Texty.DOJO.hotovo(co, u.jmeno, uroven), uroven)
		cekat(1.6)
	end)
	if not vPoradku then
		warn(`[Dojo] scena: {chyba}`)
	end

	spojeni:Disconnect()
	if panak.Parent then
		panak:PivotTo(panakStoji)
	end
	if bublina then
		bublina:Destroy()
	end
	mazlicek:Destroy()
	if napis then
		(napis :: ScreenGui):Destroy()
	end
	if vrstva then
		vrstva:Destroy()
	end
	Sceny.vratitKameru()
	if hudBylo then
		(hud :: ScreenGui).Enabled = true
	end
	bezi = false
	if vratit then
		Okna.otevrit(OKNO)
	end
end

---------------------------------------------------------------------------------------------------

-- Vyzva Train u vchodu vlastniho doja (stejny postup jako Controllers/ChovnaVyzva)
local function obnovitVyzvu()
	local model = budova()
	local dil = model and model:FindFirstChild(Budova.DVERE)
	if not dil or not dil:IsA("BasePart") then
		return
	end
	local vyzva = dil:FindFirstChild("DojoPrompt")
	if not vyzva or not vyzva:IsA("ProximityPrompt") then
		local nova = Instance.new("ProximityPrompt")
		nova.Name = "DojoPrompt"
		nova.ActionText = Texty.DOJO.vyzva
		nova.ObjectText = Texty.DOJO.jmeno
		nova.HoldDuration = 0
		nova.MaxActivationDistance = DOSAH
		nova.RequiresLineOfSight = false
		nova.Triggered:Connect(otevrit)
		nova.Parent = dil
		vyzva = nova
	end
	local smi = not bezi and Sber.dvereSmi(dil)
	if (vyzva :: ProximityPrompt).Enabled ~= smi then
		(vyzva :: ProximityPrompt).Enabled = smi
	end
end

function Dojo.start()
	if not Utoky.zapnuto() then
		return
	end
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		if kreslit then
			kreslit()
		end
	end)
	Sit.zprava("Dojo").OnClientEvent:Connect(function(idTvora: number, idUtoku: string, uroven: number, co: string)
		local tvor, u = najitTvora(idTvora), Utoky.najit(idUtoku)
		if not tvor or not u then
			return
		end
		if co == "slot" then
			Zvuky.hrat("dosed")
			if poUspechu then
				poUspechu(co, idUtoku)
			end
		else
			zahratScenu(tvor, u, uroven, co)
		end
	end)
	postavit()
	while true do
		obnovitVyzvu()
		task.wait(0.25)
	end
end

return Dojo
