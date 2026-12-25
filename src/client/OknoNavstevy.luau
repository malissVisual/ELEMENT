--!strict
-- Okno Islands: vlevo seznam ostrovu na serveru (prvni je vlastni), vpravo vybrany ostrov se srdickem
-- a nejlepsim mazlickem, kolik srdci mu chybi k dalsimu ramu a jedina hlavni akce: Visit, u vlastniho
-- ostrova Invite friends. Udaje cte z atributu hracu (Systems/Navstevy), plavbu posila zpravou Cestovat.
-- Otevira se pres Okna.otevrit("Ostrovy"): rozcestnik u mola doma a clun v pristavu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Navstevy = require(ReplicatedStorage.Shared.Navstevy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local OknoNavstevy = {}

type Hostitel = { id: number, jmeno: string, srdci: number, druhu: number, druh: string?, level: number }
type Radek = { t: TextButton, obtah: UIStroke, tvar: ImageLabel, znak: Frame, jmeno: TextLabel, srdci: TextLabel, id: number }

local hrac = Players.LocalPlayer
local hex = Color3.fromHex
-- Prahy ramu cedulky u srdicka, stejne jako RAMY v shared/Navstevy
local STRIBRNY, ZLATY = 10, 50
local SEZNAM_W, RADEK_H = 264, 60
local NEJDE = 2.5 -- sekund je videt, ze pozvanku nejde poslat

-- Zkusebni nabidka: vymysleni hraci (zaporna id), dokud se okno nezavre
local ukazka: { Hostitel }? = nil

local function cislo(p: Player, atribut: string): number
	local v = p:GetAttribute(atribut)
	return if typeof(v) == "number" then v else 0
end

local function udaje(p: Player): Hostitel
	local druh, level = p:GetAttribute("NejDruh"), cislo(p, "NejLevel")
	return { id = p.UserId, jmeno = p.DisplayName, srdci = cislo(p, "Srdce"), druhu = cislo(p, "Druhu"), druh = if typeof(druh) == "string" then druh else nil, level = level }
end

-- Na vlastnim ostrove stoji partak, bez nej nejlepsi mazlicek
local function mojeUdaje(): Hostitel
	local ja = udaje(hrac)
	ja.jmeno = Texty.NAVSTEVY.muj
	local partak = hrac:GetAttribute("PartakDruh")
	if typeof(partak) == "string" then
		ja.druh, ja.level = partak, cislo(hrac, "PartakLevel")
	end
	return ja
end

local function hostitele(): { Hostitel }
	local vymysleni = ukazka
	if vymysleni then
		return table.clone(vymysleni) -- okno si do seznamu pridava vlastni ostrov
	end
	local seznam: { Hostitel } = {}
	for _, p in Players:GetPlayers() do
		if p ~= hrac and p:GetAttribute("Ostrov") ~= nil then
			table.insert(seznam, udaje(p))
		end
	end
	table.sort(seznam, function(a: Hostitel, b: Hostitel): boolean
		return if a.srdci ~= b.srdci then a.srdci > b.srdci else a.id < b.id
	end)
	return seznam
end

function OknoNavstevy.ukazat()
	local jmena: { string } = Texty.NAVSTEVY.zkusebni
	ukazka = {
		{ id = -101, jmeno = jmena[1], srdci = 128, druhu = 9, druh = "led", level = 10 },
		{ id = -102, jmeno = jmena[2], srdci = 14, druhu = 5, druh = "lava", level = 6 },
		{ id = -103, jmeno = jmena[3], srdci = 0, druhu = 1, druh = nil, level = 0 },
	}
	Okna.otevrit("Ostrovy")
end

type Scena = { ukazat: (h: Hostitel) -> (), hybat: (ted: number) -> () }

-- Ostrov ve 3D: srdicko na sloupku, zacatek mola, palma a mazlicek (novacek ma jen vejce).
-- Divak ma +X vlevo. Stavi se az s prvnim otevrenim okna.
local function postavitScenu(jeviste: GuiObject): Scena
	local pohled, kamera = Scenka.pohled(jeviste, 24)
	local stred = Vector3.new(0, 3, 0)
	kamera.CFrame = CFrame.lookAt(stred + Vector3.new(0, 4.08, -24.6), stred)
	Scenka.kvadr(pohled, "Sea", 0, -1, 5, 60, 1, 34, hex("3FA3EC"))
	Scenka.kvadr(pohled, "Sand", 0, -0.8, 1.5, 18, 1, 10, hex("FFE0A0"))
	Scenka.kvadr(pohled, "Grass", 0, -0.5, 2, 15, 1, 8, hex("6CC25B"))
	for i = 0, 3 do
		Scenka.kvadr(pohled, "Plank", 6.4, 0.1, -2.6 + i * 1.3, 3.4, 0.3, 1.1, if i % 2 == 0 then hex("A9713F") else hex("96643E"))
	end
	Scenka.kvadr(pohled, "Trunk", -7.2, 2.4, 3.4, 0.7, 4.8, 0.7, hex("9A6B43"))
	for i = 0, 2 do
		Scenka.kvadr(pohled, "Leaf", -7.2, 4.9 + i * 0.25, 3.4, if i == 1 then 1.1 else 4.6 - i, 0.35, if i == 1 then 4.4 else 1.1, hex("3E9E52"))
	end
	local cedule = Navstevy.postavitSrdce(CFrame.identity)
	cedule:PivotTo(CFrame.new(2, 0, 0.6))
	cedule.Parent = pohled
	-- Cislo na prkne se ve scence nekresli, proto je na nem jen srdicko
	Navstevy.srdce(CFrame.new(2, 2.8, -0.2), 0.2).Parent = pohled
	local srdicko = cedule:FindFirstChild("IslandHeart") :: Model?
	local srdickoDoma = if srdicko then srdicko:GetPivot() else CFrame.identity
	local mala: { Model } = {} -- srdicka, ktera stoupaji od sloupku, kdyz uz nejaka jsou
	for i = 1, 3 do
		mala[i] = Navstevy.srdce(CFrame.new(0, -20, 0), 0.13)
	end
	local herec: Scenka.Herec? = nil
	local vejce: Model? = nil
	local klic = ""
	return {
		ukazat = function(h: Hostitel)
			Navstevy.napsatSrdce(cedule, h.srdci) -- podle poctu ma cedule drevo, stribro, nebo zlato
			for i, m in mala do
				m.Parent = if i <= h.srdci then pohled else nil
			end
			local faze = Druhy.faze(math.max(1, h.level))
			local novy = if h.druh then `{h.druh}_{faze}` else "-"
			if novy == klic then
				return
			end
			klic = novy
			if herec then
				herec.model:Destroy()
			end
			if vejce then
				vejce:Destroy()
			end
			herec = if h.druh then Scenka.tvor(pohled, h.druh, faze, 3.2 + faze * 0.45) else nil
			vejce = if h.druh then nil else Scenka.vejce(pohled, "vzdusny", 2.6)
		end,
		hybat = function(ted: number)
			if srdicko then
				srdicko:PivotTo(srdickoDoma * CFrame.new(0, 0.18 * math.sin(ted * 2), 0) * CFrame.Angles(0, 0.35 * math.sin(ted * 1.3), 0))
			end
			for i, m in mala do
				if m.Parent then
					local u = (ted * 0.35 + i / 3) % 1
					m:PivotTo(CFrame.new(2 + 1.9 * math.sin(i * 2.1 + ted * 0.8), 4.2 + 3 * u, -0.8))
				end
			end
			if herec then
				local poza, vyskok, otoceni = Pohyb.predstaveni(ted)
				Scenka.hrej(herec, CFrame.new(-3.4, vyskok * herec.vyska, -0.6) * CFrame.Angles(0, otoceni - 0.25, 0), poza)
			elseif vejce then
				local naklon, skok = Scenka.kyvani(ted, 3)
				vejce:PivotTo(CFrame.new(-3.4, skok, -0.6) * CFrame.Angles(0, 0, naklon))
			end
		end,
	}
end

-- Kolik srdci chybi k dalsimu ramu a kolik jich ten ram stoji (nil = ostrov uz ma nejvyssi)
local function kRamu(h: Hostitel, muj: boolean): (string, number?)
	local T = Texty.NAVSTEVY
	if h.srdci >= ZLATY then
		return if muj then T.ramNejvyssi else T.ramy.zlaty, nil
	elseif h.srdci >= STRIBRNY then
		return T.kRamu(ZLATY - h.srdci, T.ramy.zlaty), ZLATY
	end
	return T.kRamu(STRIBRNY - h.srdci, T.ramy.stribrny), STRIBRNY
end

function OknoNavstevy.postavit()
	local T = Texty.NAVSTEVY
	local okno = Okna.nove("Ostrovy", "IslandsWindow", "Pristav", T.titul, 176)
	local panel = okno.panel
	local vybrany = hrac.UserId
	local nejdeDo = 0
	local prekreslit: () -> ()

	------------------------------------------------------------------------
	-- Vlevo seznam (x 8 az 272), pod nim pristav
	------------------------------------------------------------------------
	local deska = Styl.ram(panel, "Islands", 8, 40, SEZNAM_W, 300, Styl.VNITREK, 10)
	local posuv = Instance.new("ScrollingFrame")
	posuv.Name = "List"
	posuv.Size = UDim2.fromScale(1, 1)
	posuv.BackgroundTransparency = 1
	posuv.BorderSizePixel = 0
	posuv.ScrollBarThickness = 5
	posuv.ScrollBarImageColor3 = Styl.TLUMENA
	posuv.ScrollingDirection = Enum.ScrollingDirection.Y
	posuv.Parent = deska
	-- Kdyz je hrac sam, stoji pod jeho radkem, proc je seznam prazdny
	local prazdno = Styl.ram(deska, "Alone", 0, 0, 240, 104)
	prazdno.AnchorPoint = Vector2.new(0.5, 0.5)
	prazdno.Position = UDim2.new(0.5, 0, 0.5, (RADEK_H + 8) / 2)
	Obrazky.ikona(prazdno, "Pristav", UDim2.fromOffset(120, 24), 48)
	Styl.text(prazdno, "Title", 0, 56, 240, 24, 19, Styl.TEXT).Text = T.sam
	Styl.text(prazdno, "Text", 0, 82, 240, 20, 16, Styl.TLUMENA).Text = T.samPopis

	local radky: { Radek } = {}
	local function novyRadek(i: number): Radek
		local t = Instance.new("TextButton")
		t.Name = "Island" .. i
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.BackgroundColor3 = Styl.KARTA
		t.Position = UDim2.fromOffset(8, 8 + (i - 1) * (RADEK_H + 8))
		t.Size = UDim2.fromOffset(SEZNAM_W - 16, RADEK_H)
		t.Parent = posuv
		Styl.zaoblit(t, 10)
		local misto = Styl.ram(t, "Face", 8, 8, 44, 44, Styl.VNITREK, 8)
		local tvar = Instance.new("ImageLabel")
		tvar.Name = "Photo"
		tvar.BackgroundTransparency = 1
		tvar.Size = UDim2.fromScale(1, 1)
		tvar.Parent = misto
		Styl.zaoblit(tvar, 8)
		Obrazky.ikona(t, "Krizeni", UDim2.fromOffset(71, 43), 20)
		local r: Radek = {
			t = t, obtah = Styl.obtah(t, Styl.OKRAJ, 3, true), tvar = tvar,
			znak = Obrazky.ikona(misto, "Pristav", UDim2.fromScale(0.5, 0.5), 30),
			jmeno = Styl.text(t, "Name", 61, 7, 179, 24, 19, Styl.TEXT, Enum.TextXAlignment.Left),
			srdci = Styl.text(t, "Hearts", 86, 33, 154, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left),
			id = 0,
		}
		okno.prst(t, function()
			vybrany = r.id
			prekreslit()
		end)
		return r
	end

	local pristav = Styl.tlacitko(panel, "Harbor", 8, 352, SEZNAM_W, 40, Styl.MODRA, 19)
	pristav.napis.Text = T.doPristavu
	okno.prst(pristav.t, function()
		okno.zavrit()
		Sit.zprava("Cestovat"):FireServer("pristav")
	end)

	------------------------------------------------------------------------
	-- Vpravo vybrany ostrov (x 284 az 752): jeviste, pod nim srdce k ramu a hlavni akce
	------------------------------------------------------------------------
	local jeviste = Styl.ram(panel, "Stage", 284, 40, 468, 284, Styl.BILA, 10)
	jeviste.ClipsDescendants = true
	Zivly.jeviste(jeviste, "Vzduch", 10)
	local scena: Scena? = nil
	local nadpis = Styl.text(jeviste, "Title", 206, 10, 250, 30, 20, Styl.TEXT, Enum.TextXAlignment.Right)
	nadpis.ZIndex = 3
	local druhu = Styl.cip(jeviste, "Species", 12, 244, 124, 28, Styl.DRAHA, "Kniha", 16)
	local nej = Styl.cip(jeviste, "Best", 302, 244, 154, 28, Styl.DRAHA, "Hnizdo", 16)
	local nejStitek = nej.Parent :: Frame
	nejStitek.ZIndex = 3;
	(druhu.Parent :: Frame).ZIndex = 3
	local nejZnak = nejStitek:FindFirstChild("Art") :: Frame

	local kolik = Styl.text(panel, "Next", 284, 340, 256, 22, 16, Styl.TEXT, Enum.TextXAlignment.Left)
	kolik.TextWrapped = true
	local draha = Styl.ram(panel, "Bar", 284, 373, 196, 10, Styl.KARTA, 5)
	local pocet = Styl.text(panel, "Count", 484, 368, 56, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Right)
	local vypln = Styl.ram(draha, "Fill", 0, 0, 0, 10, Styl.AKCENT.Krizeni, 5)

	local hlavni = Styl.tlacitko(panel, "Visit", 552, 336, 200, 56, Styl.ZELENA, 26)
	local zveSe = false
	local function pozvat()
		if zveSe then
			return
		end
		zveSe = true
		local ok, smi = pcall(function(): boolean
			return SocialService:CanSendGameInviteAsync(hrac)
		end)
		local otevreno = ok and smi and pcall(function()
			SocialService:PromptGameInvite(hrac)
		end)
		zveSe = false
		if not otevreno then
			nejdeDo = os.clock() + NEJDE
			prekreslit()
		end
	end
	okno.prst(hlavni.t, function()
		if vybrany == hrac.UserId then
			pozvat()
			return
		end
		local id, opravdu = vybrany, ukazka == nil
		okno.zavrit()
		if opravdu then
			Sit.zprava("Cestovat"):FireServer("navsteva", id)
		end
	end)

	------------------------------------------------------------------------
	prekreslit = function()
		local seznam = hostitele()
		table.insert(seznam, 1, mojeUdaje())
		-- Vybrany hrac odesel: zustane vlastni ostrov, Visit nikdy sam nepreskoci na nekoho jineho
		local h = seznam[1]
		for _, jeden in seznam do
			if jeden.id == vybrany then
				h = jeden
			end
		end
		vybrany = h.id

		local vPristavu = hrac:GetAttribute("VPristavu") == true
		pristav.t.Visible = not vPristavu
		deska.Size = UDim2.fromOffset(SEZNAM_W, if vPristavu then 352 else 300)
		posuv.CanvasSize = UDim2.fromOffset(0, 8 + #seznam * (RADEK_H + 8))
		prazdno.Visible = #seznam == 1
		for i, jeden in seznam do
			local r = radky[i]
			if not r then
				r = novyRadek(i)
				radky[i] = r
			end
			if r.id ~= jeden.id then
				r.id = jeden.id
				-- Zaporna id ma jen zkouska ve Studiu, tam zadna tvar neni
				r.tvar.Image = if jeden.id > 0 then `rbxthumb://type=AvatarHeadShot&id={jeden.id}&w=150&h=150` else ""
				r.znak.Visible = jeden.id <= 0
			end
			r.jmeno.Text = jeden.jmeno
			r.srdci.Text = Styl.kratce(jeden.srdci)
			local jeVybrany = jeden.id == vybrany
			r.t.BackgroundColor3 = if jeVybrany then Styl.VYBRANA else Styl.KARTA
			r.obtah.Color = if jeVybrany then Styl.VYBER else Styl.OKRAJ
		end
		for i, r in radky do
			r.t.Visible = i <= #seznam
		end

		local muj = h.id == hrac.UserId
		nadpis.Text = if muj then T.muj else Texty.ostrovHrace(h.jmeno)
		druhu.Text = T.druhu(h.druhu, #Druhy.PORADI)
		local druh = if h.druh then Druhy.najit(h.druh) else nil
		nej.Text = if druh then T.nejlepsi(druh.jmeno, h.level) else T.zacina
		Obrazky.nastav(nejZnak, if druh then druh.elementy[1] else "Hnizdo")
		local popis, cil = kRamu(h, muj)
		local nejde = muj and os.clock() < nejdeDo
		kolik.Text = if nejde then T.pozvatNejde else popis
		-- S nejvyssim ramem uz neni co plnit: zustane jen veta uprostred radku
		kolik.Position, kolik.Size = UDim2.fromOffset(284, if cil then 340 else 336), UDim2.fromOffset(256, if cil then 22 else 56)
		draha.Visible, pocet.Visible = cil ~= nil, cil ~= nil
		if cil then
			pocet.Text = `{h.srdci}/{cil}`
			vypln.Visible = h.srdci > 0
			vypln.Size = UDim2.fromScale(math.max(h.srdci / cil, 0.05), 1)
		end
		hlavni.napis.Text = if muj then T.pozvat else T.navstivit
		Styl.zapnout(hlavni, not nejde, Styl.ZELENA)
		if not scena then
			scena = postavitScenu(jeviste)
		end
		if scena then
			scena.ukazat(h)
		end
	end

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			posuv.CanvasPosition = Vector2.zero
			nejdeDo = 0
			local prvni = hostitele()[1]
			vybrany = if prvni then prvni.id else hrac.UserId
			prekreslit()
		else
			ukazka = nil
		end
	end)

	local minule, udajeKdy = 0, 0
	RunService.RenderStepped:Connect(function()
		local ted = os.clock()
		if not okno.jeOtevrene() or ted - minule < 1 / 31 then
			return
		end
		minule = ted
		if ted - udajeKdy > 0.5 then -- nekdo prisel, odesel nebo dostal srdce
			udajeKdy = ted
			prekreslit()
		end
		if scena then
			scena.hybat(ted)
		end
	end)
end

return OknoNavstevy
