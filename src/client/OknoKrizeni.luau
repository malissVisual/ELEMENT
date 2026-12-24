--!strict
-- Okno Breed podle navrhu z Figmy (24. 12.): dvorek chovny (stejny model jako na ostrove). Rodice na nem
-- stoji proti sobe, po vyberu obou mezi nimi stoupaji srdicka a v hnizde se klepe tajemne vejce. Dole jsou
-- mazlicci na vyber a vpravo druhy, ktere muzou vyjit; co hrac jeste nema, je jen silueta. Behem cekani
-- ma vejce pruh s casem, hotove si hrac odnese velkym tlacitkem. Bez chovny je tu jeji ruina.
-- O krizeni, case i vysledku rozhoduje server, okno jen posila zpravy Krizit a VyzvednoutVejce.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Chovna = require(ReplicatedStorage.Shared.Chovna)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Ruiny = require(ReplicatedStorage.Shared.Ruiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local OknoKrizeni = {}

type Tvor = { id: number, druh: string, level: number }
export type Stav = {
	chovna: unknown,
	chovnaZdarma: boolean?,
	krizeni: { a: number, b: number, zbyva: number, cas: number, druh: string? }?,
	tvorove: { Tvor },
	objevene: { [string]: boolean }?,
}
export type Sluzby = {
	stav: () -> Stav?,
	zbyva: () -> number, -- sekundy do konce krizeni prave ted (i zlomky)
	zlato: () -> number,
	volneHnizdo: () -> boolean,
	muzeVejce: (druh: Druhy.Druh) -> boolean,
	stavetChovnu: () -> (),
	stavet: () -> (), -- otevre Build
	hnizda: () -> (), -- otevre okno Nests
}

type Karta = {
	b: TextButton, obtah: UIStroke, portret: Frame, uroven: TextLabel, popis: TextLabel,
	zivel1: Frame, zivel2: Frame, srdce: Frame, nove: TextLabel, tvor: number, mlade: boolean,
}
type Dite = { f: Frame, portret: Frame, otaznik: TextLabel, sance: Frame, procenta: TextLabel, jmeno: TextLabel, vzacnost: TextLabel }
type Postava = { h: Scenka.Herec?, klic: string, prisla: number, x: number }
type Jmenovka = { ram: Frame, jmeno: TextLabel, zivel1: Frame, zivel2: Frame }

local hex = Color3.fromHex
local BILA = Color3.new(1, 1, 1)
local BARVA = Styl.AKCENT.Krizeni
local STIN = Color3.fromRGB(10, 16, 30) -- silueta neobjeveneho druhu jako v knize sbirky
local W, H = 732, 214
local FOV = 22
local HNIZDO = Chovna.VEJCE.Position
local SRDCI = 6

-- Karta v barve zivlu. Krizenec prechazi z prvniho zivlu do druheho.
local function obarvitZivlem(prvek: GuiObject, druh: Druhy.Druh, nahore: number, dole: number)
	local prvni = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
	local druha = Druhy.BARVY_ELEMENTU[druh.elementy[2] or druh.elementy[1]]
	Scenka.prechod(prvek, Styl.KARTA:Lerp(prvni, nahore), Styl.VNITREK:Lerp(druha, dole))
end

-- Klidna karta s nadechem barvy (rada, cekani, sance)
local function podbarvit(prvek: GuiObject, barva: Color3)
	Scenka.prechod(prvek, Styl.KARTA:Lerp(barva, 0.45), Styl.VNITREK:Lerp(barva, 0.14))
end

function OknoKrizeni.postavit(sluzby: Sluzby): () -> ()
	local okno = Okna.nove("Krizeni", "Breed", "Krizeni", Texty.OKNO_KRIZENI, 176)
	local panel, prst = okno.panel, okno.prst
	local rada = Styl.text(panel, "Hint", 206, 7, 340, 44, 18, nil, Enum.TextXAlignment.Left)
	rada.TextWrapped = true
	Styl.obrys(rada, 1.8)
	local penize = Styl.cip(panel, "Gold", 556, 10, 138, 40, Styl.VNITREK, "Zlato", 19)
	local penizeRam = penize.Parent :: Frame

	-- Jeviste: dvorek pred chovnou za soumraku
	local jeviste = Styl.ram(panel, "Den", 14, 56, W, H, nil, 16)
	jeviste.BackgroundTransparency = 0
	jeviste.ClipsDescendants = true
	Styl.obtah(jeviste, BARVA:Lerp(Styl.PANEL, 0.25), 3)
	Scenka.prechod(jeviste, hex("7458B0"), hex("EDB49E"))
	local pohled, kamera = Scenka.pohled(jeviste, FOV)
	pohled.ZIndex = 1
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 3.6, -24.6), Vector3.new(0, 2, -4.4))
	local ohnisko = H / 2 / math.tan(math.rad(FOV / 2))
	-- Bod sceny -> body navrhu v jevisti (na nej se vesi otaznik a srdicka)
	local function naPlatno(p: Vector3): (number, number)
		local m = kamera.CFrame:PointToObjectSpace(p)
		return W / 2 + m.X / -m.Z * ohnisko, H / 2 - m.Y / -m.Z * ohnisko
	end

	-- Chovna i ruina maji pres sto dilu, proto vzniknou az pri prvnim otevreni
	local chovna: Model? = nil
	local ruina: Model? = nil
	local krajinaHotova = false
	local function krajina(stoji: boolean)
		if not krajinaHotova then
			krajinaHotova = true
			Scenka.kvadr(pohled, "Grass", 0, -0.5, 4, 70, 1, 40, hex("63B84C"))
			Scenka.kvadr(pohled, "Hill", -14, 1.2, 19, 22, 3.6, 6, hex("4C9E3C"))
			Scenka.kvadr(pohled, "Hill", 15, 0.8, 18, 18, 2.8, 6, hex("57AA45"))
			for i, x in { -14.4, -11.6, 11.8, 14.6 } do
				local z = if i % 2 == 0 then 3 else 7
				Scenka.kvadr(pohled, "Trunk", x, 1.2, z, 0.8, 2.4, 0.8, hex("7A5236"))
				Scenka.kvadr(pohled, "Crown", x, 3.2, z, 3, 2.2, 3, if i % 2 == 0 then hex("3F8F4A") else hex("5FB548"))
				Scenka.kvadr(pohled, "Crown", x, 4.8, z, 1.8, 1.2, 1.8, hex("6CC453"))
			end
		end
		-- Plutek a lucerna vpredu by staly mezi kamerou a mazlicky
		local function bezPlutku(m: Model): Model
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d.Position.Z < -8 then
					d:Destroy()
				end
			end
			return m
		end
		if stoji and not chovna then
			chovna = bezPlutku(Chovna.postavit(pohled, CFrame.identity))
		elseif not stoji and not ruina then
			ruina = bezPlutku(Ruiny.postavit(pohled, CFrame.identity, "chovna"))
		end
		if chovna then
			chovna.Parent = if stoji then pohled else nil
		end
		if ruina then
			ruina.Parent = if stoji then nil else pohled
		end
	end

	-- Svetylka, ktera krouzi kolem hotoveho vejce
	local jiskry: { Part } = {}
	for i = 1, 6 do
		local p = Scenka.kvadr(pohled, "Sparkle", 0, -60, 0, 0.26, 0.26, 0.26, if i % 2 == 0 then hex("FFF1B0") else hex("FFB6D2"))
		p.Material = Enum.Material.Neon
		jiskry[i] = p
	end

	local srdce: { Frame } = {}
	for i = 1, SRDCI do
		local f = Obrazky.ikona(jeviste, "Krizeni", UDim2.new(), 20 + i % 3 * 6)
		f.Name = "Heart"
		f.ZIndex = 2
		f.Visible = false
		srdce[i] = f
	end
	local otaznik = Styl.text(jeviste, "Secret", 0, 0, 50, 50, 42)
	Styl.obrys(otaznik, 3)
	otaznik.AnchorPoint = Vector2.new(0.5, 0.5)
	otaznik.ZIndex = 3
	otaznik.Text = "?"

	-- Jmenovky rodicu, mezi nimi tlacitko nebo pruh cekani
	local function jmenovka(jmenoRamu: string, x: number): (Frame, Jmenovka)
		local f = Styl.ram(jeviste, jmenoRamu, x, 162, 218, 42, Styl.KARTA, 12)
		f.ZIndex = 4
		Styl.obtah(f, Styl.INK, 2)
		local jmeno = Styl.text(f, "Name", 12, 6, 140, 30, 20, nil, Enum.TextXAlignment.Left)
		Styl.obrys(jmeno, 2)
		return f, { ram = f, jmeno = jmeno, zivel1 = Obrazky.misto(f, UDim2.fromOffset(198, 21), 26), zivel2 = Obrazky.misto(f, UDim2.fromOffset(168, 21), 26) }
	end
	local ramA, jmenoA = jmenovka("ParentA", 12)
	local ramB, jmenoB = jmenovka("ParentB", W - 230)
	local jmenovky = { jmenoA, jmenoB }
	local akce = Styl.tlacitko(jeviste, "Action", 252, 148, 228, 58, Styl.ZELENA, 24, "Zlato", 30)
	akce.t.ZIndex = 5
	Styl.nastred(akce.t)
	local pruh = Styl.ram(jeviste, "Progress", 246, 160, 240, 44, Styl.INK, 13)
	pruh.ZIndex = 5
	Styl.nastred(pruh)
	Styl.obtah(pruh, Styl.INK, 3)
	local vypln = Styl.ram(pruh, "Fill", 0, 0, 0, 44, BARVA, 13)
	Styl.okraj(vypln, 44, 8)
	local casRada = Styl.ram(pruh, "Row", 0, 0, 240, 44)
	casRada.ZIndex = 2
	Styl.rada(casRada, 8)
	local hodiny = Styl.znak(casRada, "Cas", 28, 1)
	local cas = Styl.volnyText(casRada, "Time", 44, 24, nil, 2)
	Styl.obrys(cas, 2.2)
	local zablesk = Styl.ram(jeviste, "Flash", 0, 0, W, H, BILA, 16)
	zablesk.BackgroundTransparency = 1
	zablesk.ZIndex = 6

	-- Dole vlevo: mazlicci na vyber
	local pas = Styl.ram(panel, "Pets", 14, 278, 372, 112) -- bez podkladu: karty lezi primo v okne
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "List"
	seznam.Position = UDim2.fromOffset(6, 3)
	seznam.Size = UDim2.fromOffset(360, 106)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 5
	seznam.ScrollBarImageColor3 = Styl.TLUMENA
	seznam.ScrollingDirection = Enum.ScrollingDirection.X
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = pas
	local zadny = Styl.text(pas, "Empty", 16, 26, 340, 60, 19)
	zadny.TextWrapped = true
	zadny.Text = Texty.ZADNY_TVOR

	-- Na stejnem miste behem cekani: co se deje, a u hotoveho vejce proc (ne)jde vyzvednout
	local zprava = Styl.ram(panel, "Message", 14, 278, 372, 112, Styl.KARTA, 14)
	Styl.obtah(zprava, Styl.INK, 2)
	local zpravaObr = Obrazky.misto(zprava, UDim2.fromOffset(48, 56), 72)
	local zpravaTitul = Styl.text(zprava, "Title", 94, 7, 268, 28, 23, Styl.ZLATA, Enum.TextXAlignment.Left)
	Styl.obrys(zpravaTitul, 2.2)
	local zpravaDruh = Styl.text(zprava, "Kind", 94, 35, 268, 23, 19, nil, Enum.TextXAlignment.Left)
	Styl.obrys(zpravaDruh, 2)
	local zpravaText = Styl.text(zprava, "Info", 94, 58, 268, 48, 16, nil, Enum.TextXAlignment.Left)
	zpravaText.TextWrapped = true

	-- Dole vpravo: co muze z dvojice vyjit
	local deti = Styl.ram(panel, "Chances", 396, 278, 350, 112, Styl.KARTA, 14)
	podbarvit(deti, BARVA)
	Styl.obtah(deti, Styl.INK, 2)
	local dilky: { Dite } = {}
	for i = 1, 4 do
		local f = Styl.ram(deti, "Chance" .. i, 9 + (i - 1) * 84, 9, 78, 94, Styl.KARTA, 12)
		Styl.obtah(f, Styl.INK, 2)
		local portret = Obrazky.misto(f, UDim2.fromOffset(39, 30), 56)
		local q = Styl.text(f, "Unknown", 0, 24, 78, 44, 38, Styl.TLUMENA)
		Styl.obrys(q, 2.5)
		q.Text = "?"
		local sance = Styl.ram(f, "Percent", -4, -5, 48, 24, Styl.INK, 8)
		sance.ZIndex = 4
		local procenta = Styl.text(sance, "Text", 2, 1, 44, 22, 18)
		procenta.ZIndex = 5
		local jmeno = Styl.text(f, "Name", 2, 54, 74, 21, 17)
		jmeno.ZIndex = 3
		Styl.obrys(jmeno, 2)
		local vzacnost = Styl.text(f, "Rarity", 2, 74, 74, 18, 16)
		Styl.obrys(vzacnost, 1.5)
		dilky[i] = {
			f = f, portret = portret, otaznik = q, sance = sance, procenta = procenta,
			jmeno = jmeno, vzacnost = vzacnost,
		}
	end
	local vysvetleni = Styl.text(deti, "NewInfo", 0, 16, 10, 80, 16, nil, Enum.TextXAlignment.Left)
	vysvetleni.TextWrapped = true
	vysvetleni.Text = Texty.KRIZENI_NOVE

	-- Bez chovny: rada pres celou sirku, na jevisti prohledava ruinu hracuv mazlicek
	local bezChovny = Styl.ram(panel, "NoDen", 14, 278, W, 112, Styl.KARTA, 14)
	podbarvit(bezChovny, BARVA)
	Styl.obtah(bezChovny, Styl.INK, 2)
	local znakChovny = Obrazky.ikona(bezChovny, "Chovna", UDim2.fromOffset(58, 56), 76)
	local titulChovny = Styl.text(bezChovny, "Title", 112, 14, 600, 32, 25, Styl.ZLATA, Enum.TextXAlignment.Left)
	Styl.obrys(titulChovny, 2.4)
	local popisChovny = Styl.text(bezChovny, "Info", 112, 48, 600, 48, 17, nil, Enum.TextXAlignment.Left)
	popisChovny.TextWrapped = true
	local postavChovnu = Styl.tlacitko(bezChovny, "BuildDen", 496, 28, 220, 54, Styl.ZELENA, 21, "Build", 28)
	postavChovnu.napis.Text = Texty.STAVET_CHOVNU
	prst(postavChovnu.t, sluzby.stavetChovnu)

	local rezim = "" -- "ruina", "vyber", "ceka" nebo "hotovo"; "" = okno se prave otevrelo
	local vybrani = { 0, 0 } -- id rodicu vlevo a vpravo, 0 = volne misto
	local minuli = { 0, 0 } -- posledni dvojice: po vyzvednuti vejce je znovu vybrana, staci klepnout na Breed
	local naposled = 2 -- kam prisel posledni vyber (treti mazlicek vymeni toho druheho)
	local karty: { Karta } = {}
	local minulyStav: Stav? = nil
	local zmena = true -- hrac zmenil vyber
	local postavy: { Postava } = { { h = nil, klic = "", prisla = 0, x = 5.6 }, { h = nil, klic = "", prisla = 0, x = 5.6 } }
	local hledac: Postava = { h = nil, klic = "", prisla = 0, x = 0 }
	local vejce: Model? = nil
	local vejceKlic = ""
	local vejceOd = 0 -- kdy se vejce v hnizde vymenilo
	local pruhledne = false
	local davka = 0 -- kdy krizeni zacalo: srdicka se rozleti
	local poslano = 0
	local duvod = "" -- co udela tlacitko u hotoveho vejce: "vyzvednout", "hnizda" nebo "stavet"
	local kreslit: () -> ()

	local function najit(s: Stav, id: number): Tvor?
		for _, t in s.tvorove do
			if t.id == id then
				return t
			end
		end
		return nil
	end
	local function objeveny(s: Stav, id: string): boolean
		local o = s.objevene
		return o ~= nil and o[id] == true
	end

	-- Sance dvojice stejne jako na serveru: nejdriv druhy, ktere maji uz ted kde bydlet, a kdyz se nevejde
	-- zadny, vsechny (vejce pak pocka v chovne)
	local function sanceDvojice(a: Tvor?, b: Tvor?): { { id: string, procent: number } }
		local druhA = if a then Druhy.najit(a.druh) else nil
		local druhB = if b then Druhy.najit(b.druh) else nil
		if not druhA or not druhB then
			return {}
		end
		local vejdouSe = Krizeni.sance(druhA, druhB, function(id: string): boolean
			local d = Druhy.najit(id)
			return d ~= nil and sluzby.muzeVejce(d)
		end)
		return if #vejdouSe > 0 then vejdouSe else Krizeni.sance(druhA, druhB)
	end

	local function obarvit(portret: Frame, barva: Color3)
		local p = portret:FindFirstChildOfClass("ViewportFrame")
		if p then
			p.ImageColor3 = barva
		end
	end

	local function obsad(p: Postava, tvor: Tvor?, vyska: number)
		local faze = if tvor then Druhy.faze(tvor.level) else 1
		local klic = if tvor then `{tvor.id}:{tvor.druh}:{faze}` else ""
		if klic == p.klic then
			return
		end
		p.klic = klic
		p.prisla = os.clock()
		if p.h then
			p.h.model:Destroy()
			p.h = nil
		end
		if tvor then
			p.h = Scenka.tvor(pohled, tvor.druh, faze, vyska + faze * 0.25)
		end
	end

	-- klic: "" nic, "?" tajemne vejce (druh klient jeste nezna), jinak id druhu
	local function polozVejce(klic: string)
		if klic == vejceKlic then
			return
		end
		vejceKlic = klic
		vejceOd = os.clock()
		pruhledne = false
		if vejce then
			vejce:Destroy()
			vejce = nil
		end
		if klic == "" then
			return
		end
		local model = Scenka.vejce(pohled, if klic == "?" then "ohnivy" else klic, 2.7)
		vejce = model
		if model and klic == "?" then
			-- Prebarvi vejce na fialove, at neprozradi zadny zivel
			for _, d in model:GetChildren() do
				if d.Name == "Ember" then
					d:Destroy()
				elseif d:IsA("BasePart") then
					local u = d.Position.Y / 2.7
					local vPruhu = d.Name == "Tooth" or (d.Name == "Shell" and u > 0.42 and u < 0.51)
					d.Color = if vPruhu then hex("9A5FE0") elseif d.Name == "Spot" then hex("F7E9FF") else hex("BE97F0"):Lerp(BILA, u * 0.45)
				end
			end
		end
	end

	local function popisJmenovky(j: Jmenovka, tvor: Tvor?)
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		j.jmeno.Text = if tvor and druh then Texty.level(druh.jmeno, tvor.level) else Texty.KRIZENI_MISTO
		j.jmeno.TextColor3 = if druh then Styl.KREM else Styl.TLUMENA
		if druh then
			obarvitZivlem(j.ram, druh, 0.85, 0.4)
		else
			Scenka.prechod(j.ram, Styl.KARTA, Styl.VNITREK)
		end
		for i, znak in { j.zivel1, j.zivel2 } do
			local zivel = if druh then druh.elementy[i] else nil
			znak.Visible = zivel ~= nil
			if zivel then
				Obrazky.nastav(znak, zivel)
			end
		end
	end

	-- moznosti = druhy s procenty; bezProcent = vejce uz je na ceste a sance by jen matly
	local function ukazDeti(s: Stav, moznosti: { { id: string, procent: number } }, bezProcent: boolean)
		local neco = #moznosti > 0
		local nove = false
		for i, d in dilky do
			local m = moznosti[i]
			local druh = if m then Druhy.najit(m.id) else nil
			d.f.Visible = druh ~= nil or not neco
			d.portret.Visible = druh ~= nil
			d.otaznik.Visible = druh == nil
			d.sance.Visible = druh ~= nil and not bezProcent
			d.jmeno.Text, d.vzacnost.Text = "", ""
			if not druh then
				Scenka.prechod(d.f, Styl.KARTA, Styl.VNITREK)
			end
			if m and druh then
				local mam = objeveny(s, druh.id)
				local stupen = Krizeni.popis(druh.id)
				nove = nove or not mam
				Obrazky.portret(d.portret, druh.id, false)
				obarvit(d.portret, if mam then BILA else STIN)
				d.procenta.Text = `{m.procent}%`
				d.jmeno.Text = if mam then druh.jmeno else Texty.KRIZENI_NOVY
				d.jmeno.TextColor3 = if mam then Styl.KREM else Styl.ZLATA
				d.vzacnost.Text = stupen.jmeno
				-- Dilek ma barvu vzacnosti
				Scenka.prechod(d.f, stupen.barva:Lerp(Styl.INK, 0.12), stupen.barva:Lerp(Styl.INK, 0.62))
			end
		end
		vysvetleni.Visible = nove and #moznosti <= 2
		vysvetleni.Position = UDim2.fromOffset(9 + #moznosti * 84 + 6, 16)
		vysvetleni.Size = UDim2.fromOffset(350 - 9 - #moznosti * 84 - 18, 80)
	end

	local function vybrat(id: number)
		for i = 1, 2 do
			if vybrani[i] == id then
				vybrani[i] = 0
				return
			end
		end
		local kam = if vybrani[1] == 0 then 1 elseif vybrani[2] == 0 then 2 else 3 - naposled
		vybrani[kam] = id
		naposled = kam
	end

	local function novaKarta(i: number): Karta
		local b = Instance.new("TextButton")
		b.Name = "Pet" .. i
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromOffset(4 + (i - 1) * 90 + 42, 50)
		b.Size = UDim2.fromOffset(84, 92)
		b.BorderSizePixel = 0
		b.Text = ""
		b.AutoButtonColor = false
		b.Parent = seznam
		Styl.zaoblit(b, 12)
		local obtah = Styl.obtah(b, Styl.INK, 2)
		local portret = Obrazky.misto(b, UDim2.fromOffset(40, 36), 62)
		local uroven = Styl.ram(b, "Level", 3, 3, 28, 22, Styl.INK, 7)
		uroven.ZIndex = 4
		local cislo = Styl.text(uroven, "Text", 1, 0, 26, 22, 17)
		cislo.ZIndex = 5
		local zivel1 = Obrazky.misto(b, UDim2.fromOffset(71, 14), 19)
		local zivel2 = Obrazky.misto(b, UDim2.fromOffset(71, 35), 19)
		local popis = Styl.text(b, "Name", 3, 67, 78, 21, 17)
		popis.TextWrapped = true
		popis.ZIndex = 3
		Styl.obrys(popis, 2)
		local znak = Obrazky.ikona(b, "Krizeni", UDim2.fromOffset(69, 58), 24)
		znak.ZIndex = 5
		local nove = Styl.nalepka(b, 14, 43, 56, 20) -- s vybranym rodicem vyjde druh, ktery hrac jeste nema
		nove.Text = Texty.KRIZENI_NOVY
		local k: Karta = {
			b = b, obtah = obtah, portret = portret, uroven = cislo, popis = popis, zivel1 = zivel1, zivel2 = zivel2,
			srdce = znak, nove = nove, tvor = 0, mlade = false,
		}
		prst(b, function()
			if k.mlade then
				Styl.poskocit(b, 0.92) -- mlade se jeste nekrizi, karta jen uhne
				return
			end
			vybrat(k.tvor)
			zmena = true
			Styl.poskocit(b, 1.12)
			kreslit()
		end)
		return k
	end

	local function kreslitKarty(s: Stav)
		-- Dorostli prvni, mladata (jeste se nekrizi) za nimi
		local poradi: { Tvor } = {}
		for _, dorostly in { true, false } do
			for _, t in s.tvorove do
				if (t.level >= Druhy.LEVEL_KRIZENI) == dorostly and Druhy.najit(t.druh) then
					table.insert(poradi, t)
				end
			end
		end
		zadny.Visible = #poradi == 0
		-- S jednim vybranym ukaze stitek New!, s kym vyjde druh, ktery hrac jeste nema
		local jediny = if vybrani[1] ~= 0 and vybrani[2] == 0 then najit(s, vybrani[1]) elseif vybrani[2] ~= 0 and vybrani[1] == 0 then najit(s, vybrani[2]) else nil
		local druhJediny = if jediny then Druhy.najit(jediny.druh) else nil
		for i, t in poradi do
			local druh = Druhy.najit(t.druh) :: Druhy.Druh
			local k = karty[i]
			if not k then
				k = novaKarta(i)
				karty[i] = k
			end
			local vybrany = vybrani[1] == t.id or vybrani[2] == t.id
			k.tvor = t.id
			k.mlade = t.level < Druhy.LEVEL_KRIZENI
			k.b.Visible = true
			if k.mlade then
				obarvitZivlem(k.b, druh, 0.25, 0.08)
			else
				obarvitZivlem(k.b, druh, if vybrany then 0.95 else 0.7, if vybrany then 0.5 else 0.28)
			end
			k.obtah.Color = if vybrany then Styl.ZLATA else Styl.INK
			k.obtah.Thickness = if vybrany then 3 else 2
			k.uroven.Text = tostring(t.level)
			Obrazky.portret(k.portret, druh.id, false, Druhy.faze(t.level))
			obarvit(k.portret, if k.mlade then Color3.fromRGB(110, 118, 140) else BILA)
			for j, znak in { k.zivel1, k.zivel2 } do
				local zivel = druh.elementy[j]
				znak.Visible = zivel ~= nil
				if zivel then
					Obrazky.nastav(znak, zivel)
				end
			end
			k.popis.Text = if k.mlade then Texty.dospejeNa(Druhy.LEVEL_KRIZENI) else druh.jmeno
			k.popis.TextColor3 = if k.mlade then Styl.TLUMENA else Styl.KREM
			k.popis.Position = UDim2.fromOffset(3, if k.mlade then 49 else 67)
			k.popis.Size = UDim2.fromOffset(78, if k.mlade then 40 else 21)
			k.srdce.Visible = vybrany
			local novinka = false
			if druhJediny and jediny and t.id ~= jediny.id and not k.mlade then
				for _, id in Boj.moznosti(druhJediny, druh) do
					novinka = novinka or not objeveny(s, id)
				end
			end
			k.nove.Visible = novinka
		end
		for i = #poradi + 1, #karty do
			karty[i].b.Visible = false
			karty[i].tvor = 0
		end
		seznam.CanvasSize = UDim2.fromOffset(4 + #poradi * 90, 0)
	end

	-- Vyzvednute vejce odleti z hnizda nahoru
	local function odletet(id: string)
		local x, y = naPlatno(HNIZDO + Vector3.new(0, 1.3, 0))
		local f = Obrazky.misto(panel, UDim2.fromOffset(14 + x, 56 + y), 90)
		f.ZIndex = 12
		Obrazky.portret(f, id, true)
		TweenService:Create(f, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = UDim2.fromOffset(14 + x, -90), Rotation = 360 }):Play()
		task.delay(0.62, function()
			f:Destroy()
		end)
	end

	local function prejit(novy: string, s: Stav)
		local stary = rezim
		rezim = novy
		local stoji = novy ~= "ruina"
		krajina(stoji)
		bezChovny.Visible = not stoji
		ramA.Visible, ramB.Visible = stoji, stoji
		pas.Visible = novy == "vyber"
		zprava.Visible = novy == "ceka" or novy == "hotovo"
		deti.Visible = stoji
		pruh.Visible = novy == "ceka"
		akce.t.Visible = novy == "vyber" or novy == "hotovo"
		penizeRam.Visible = stoji and Okna.zakryva() -- jinak je zlato videt nahore v Hud
		if novy == "ceka" then
			vybrani[1], vybrani[2] = 0, 0
			if stary == "vyber" then
				davka = os.clock()
				Styl.poskocit(pruh, 1.25)
			end
		elseif novy == "hotovo" and stary == "ceka" then
			zablesk.BackgroundTransparency = 0.1
			TweenService:Create(zablesk, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
			Styl.poskocit(akce.t, 1.35)
		elseif novy == "vyber" and stary == "hotovo" and vejceKlic ~= "" and vejceKlic ~= "?" then
			odletet(vejceKlic)
		end
		if novy == "vyber" and vybrani[1] == 0 and vybrani[2] == 0 then
			vybrani[1], vybrani[2] = minuli[1], minuli[2]
		end
		if not stoji then
			obsad(postavy[1], nil, 0)
			obsad(postavy[2], nil, 0)
			polozVejce("")
			-- Ruinu prohledava nejstarsi mazlicek
			local kdo: Tvor? = nil
			for _, t in s.tvorove do
				if not kdo or t.level > kdo.level then
					kdo = t
				end
			end
			obsad(hledac, kdo, 2.4)
		else
			obsad(hledac, nil, 0)
		end
	end

	function kreslit()
		local s = sluzby.stav()
		if not okno.jeOtevrene() or not s then
			return
		end
		local k = s.krizeni
		if k then
			minuli[1], minuli[2] = k.a, k.b
		end
		local druhVejce = if k and k.druh then Druhy.najit(k.druh) else nil
		local novyRezim = if s.chovna == nil then "ruina" elseif not k then "vyber" elseif druhVejce and sluzby.zbyva() <= 0 then "hotovo" else "ceka"
		-- Seznam a sance se meni jen s novym stavem nebo vyberem, zbytek (zlato, cas) par krat za sekundu
		local cele = zmena or s ~= minulyStav or novyRezim ~= rezim
		minulyStav, zmena = s, false
		if novyRezim ~= rezim then
			prejit(novyRezim, s)
		end
		rada.Text = ""
		if rezim == "ruina" then
			-- Chovna se nekupuje: hrac ji objevi jako ruinu. Tlacitko do Build ma jen stary profil se stavbou v zasobe.
			titulChovny.Text = if s.chovnaZdarma then Texty.chovnaChybi(0) else Texty.CHOVNA_RUINA
			popisChovny.Text = if s.chovnaZdarma then Texty.CHOVNA_POPIS else Texty.CHOVNA_RUINA_POPIS
			popisChovny.Size = UDim2.fromOffset(if s.chovnaZdarma then 370 else 600, 48)
			titulChovny.Size = UDim2.fromOffset(if s.chovnaZdarma then 370 else 600, 32) -- vpravo je tlacitko
			postavChovnu.t.Visible = s.chovnaZdarma == true
			return
		end
		local mam = sluzby.zlato()
		penize.Text = Styl.kratce(mam)

		if rezim == "vyber" then
			-- Vybrani rodice musi porad existovat a byt dost stari
			for i = 1, 2 do
				local t = najit(s, vybrani[i])
				if not t or t.level < Druhy.LEVEL_KRIZENI then
					vybrani[i] = 0
				end
			end
		end
		local a = najit(s, if k then k.a else vybrani[1])
		local b = najit(s, if k then k.b else vybrani[2])
		if cele then
			for i = 1, 2 do
				local tvor = if i == 1 then a else b
				obsad(postavy[i], tvor, 2.3)
				popisJmenovky(jmenovky[i], tvor)
			end
		end

		if rezim == "vyber" then
			local oba = a ~= nil and b ~= nil
			local moznosti = sanceDvojice(a, b)
			if cele then
				kreslitKarty(s)
				ukazDeti(s, moznosti, false)
				polozVejce("?")
			end
			local dost = mam >= Boj.CENA_KRIZENI
			local chovna = s.chovna :: any
			local hotova = Stavenist.slouzi(chovna) -- dokud na chovne pracuje stavebnik, server krizeni nezacne
			if not hotova then
				rada.Text = Texty.STAVBA_UI.stavi(Stavenist.zbyva(chovna.stavi, workspace:GetServerTimeNow()))
			elseif oba and not dost then
				rada.Text = Texty.KRIZENI_MALO_ZLATA
			elseif oba and #moznosti > 0 then
				local od, po = math.huge, 0
				for _, m in moznosti do
					od, po = math.min(od, Krizeni.cas(m.id)), math.max(po, Krizeni.cas(m.id))
				end
				rada.Text = Texty.krizeniTrva(Texty.casLihnuti(od), if po > od then Texty.casLihnuti(po) else nil)
			else
				rada.Text = if a or b then Texty.KRIZENI_JESTE_JEDEN else Texty.KRIZENI_VYBER
			end
			rada.TextColor3 = if hotova and oba and not dost then Styl.CHYBI else Styl.KREM;
			(akce.znak :: Frame).Visible = true
			Obrazky.nastav(akce.znak :: Frame, "Zlato")
			akce.napis.Text = `{Texty.OKNO_KRIZENI}  {Boj.CENA_KRIZENI}`
			akce.napis.TextSize = 24
			Styl.zapnout(akce, oba and dost and hotova, Styl.ZELENA)
		elseif rezim == "ceka" then
			if cele then
				polozVejce("?")
				ukazDeti(s, sanceDvojice(a, b), true)
				podbarvit(zprava, BARVA)
				Obrazky.nastav(zpravaObr, "Krizeni")
				zpravaTitul.Text = Texty.KRIZENI_BEZI_TITUL
				zpravaDruh.Text = ""
				zpravaText.Text = Texty.KRIZENI_BEZI_POPIS
				zpravaText.Position = UDim2.fromOffset(94, 38)
				zpravaText.Size = UDim2.fromOffset(268, 66)
			end
		elseif druhVejce then
			-- Vejce jde vyzvednout, kdyz ma kam (stejne rozhoduje server). Jinak tlacitko vede tam, kde to jde napravit.
			local stupen = Krizeni.popis(druhVejce.id)
			if cele then
				polozVejce(druhVejce.id)
				ukazDeti(s, { { id = druhVejce.id, procent = 100 } }, true)
				podbarvit(zprava, stupen.barva)
				Obrazky.portret(zpravaObr, druhVejce.id, true)
				zpravaTitul.Text = Texty.KRIZENI_HOTOVO
				zpravaDruh.Text = `{druhVejce.jmeno} · {stupen.jmeno}`
				zpravaDruh.TextColor3 = stupen.barva:Lerp(BILA, 0.45)
				zpravaText.Position = UDim2.fromOffset(94, 58)
				zpravaText.Size = UDim2.fromOffset(268, 48)
				local znak = akce.znak :: Frame
				if sluzby.muzeVejce(druhVejce) then
					duvod = "vyzvednout"
					zpravaText.Text = Texty.KRIZENI_HOTOVO_POPIS
					akce.napis.Text = Texty.VYZVEDNOUT
					Obrazky.nastav(znak, "Hnizdo")
				elseif not sluzby.volneHnizdo() then
					duvod = "hnizda"
					zpravaText.Text = Texty.KRIZENI_BEZ_HNIZDA
					akce.napis.Text = Texty.OBCHOD_PLNO
					Obrazky.nastav(znak, "Hrad")
				else
					duvod = "stavet"
					zpravaText.Text = Texty.PLNO
					akce.napis.Text = Texty.obchodDomov(Druhy.JMENA_ELEMENTU[druhVejce.elementy[1]])
					Obrazky.nastav(znak, "Build")
				end
				akce.napis.TextSize = if duvod == "vyzvednout" then 23 else 18
				Styl.zapnout(akce, true, if duvod == "vyzvednout" then Styl.ZELENA else Styl.VYLEPSENI)
			end
		end
	end

	prst(akce.t, function()
		if rezim == "hotovo" then
			if duvod == "hnizda" then
				sluzby.hnizda()
			elseif duvod == "stavet" then
				sluzby.stavet()
			else
				poslano = os.clock() -- na stejnem miste se hned objevi Breed: dvojklik nesmi utratit zlato
				Sit.zprava("VyzvednoutVejce"):FireServer()
			end
		elseif rezim == "vyber" and vybrani[1] ~= 0 and vybrani[2] ~= 0 and os.clock() - poslano > 1 then
			-- Vyber zustane, dokud server krizeni nepotvrdi novym stavem
			poslano = os.clock()
			Sit.zprava("Krizit"):FireServer(vybrani[1], vybrani[2])
		end
	end, 1)

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			rezim = ""
			zmena = true
			postavy[1].prisla, postavy[2].prisla, hledac.prisla = os.clock(), os.clock() + 0.12, os.clock()
			kreslit()
		end
	end)

	local function hrajRodice(i: number, t: number, dt: number, oba: boolean)
		local p = postavy[i]
		local h = p.h
		local strana = if i == 1 then 1 else -1 -- +X je na obrazovce vlevo
		local cil = if rezim == "ceka" or rezim == "hotovo" then 4.4 elseif oba then 4.9 else 5.6
		p.x += (cil - p.x) * math.min(1, dt * 5)
		if not h then
			p.x = 5.6
			return
		end
		local v = t - p.prisla
		if v < 0.55 then
			-- Pribehne z kraje obrazu na svuj kamen
			local u = math.clamp(v / 0.55, 0, 1)
			local x = p.x + (1 - u) * (1 - u) * 11
			local skok = if u > 0.55 then math.sin((u - 0.55) / 0.45 * math.pi) * 0.8 else 0
			Scenka.hrej(h, CFrame.new(strana * x, 0.66 + skok, -4.2) * CFrame.Angles(0, strana * 1.35, 0), { krok = t * 24, pusa = 0.6, oci = "stesti", kridla = 14, ocas = 18 * math.sin(t * 14) })
			return
		end
		local c = (t + (if i == 1 then 0 else 1.4)) % 6
		local poza = Pohyb.nalada("klid", t + i)
		local dopredu, skok = 0, 0
		if v < 1.4 then
			poza = Pohyb.nalada("radost", v)
		elseif rezim == "hotovo" then
			poza = Pohyb.nalada("radost", t + i)
			skok = math.abs(math.sin(t * 5 + i)) * 0.45
		elseif oba or rezim == "ceka" then
			if c < 1.4 then
				poza = Pohyb.nalada("mava", c)
			elseif t % 6 > 3.4 and t % 6 < 5 then
				-- Oba zaroven: nakloni se k sobe pres hnizdo
				local u = (t % 6 - 3.4) / 1.6
				dopredu = math.sin(u * math.pi) * 0.8
				poza = Pohyb.nalada("radost", u * 1.6)
			end
		elseif c < 1.4 then
			poza = Pohyb.nalada("mava", c) -- sam na dvorku mava na dalsiho
		end
		local otoceni = if dopredu > 0 then 1.2 else 0.95
		Scenka.hrej(h, CFrame.new(strana * (p.x - dopredu), 0.66 + skok, -4.2) * CFrame.Angles(0, strana * otoceni, 0), poza)
	end

	RunService.RenderStepped:Connect(function(dt: number)
		if not okno.jeOtevrene() or rezim == "" then
			return
		end
		local t = os.clock()
		if rezim == "ruina" then
			-- Prochazi se pred ruinou od kraje ke kraji, na koncich se rozhledne a zaraduje
			znakChovny.Rotation = math.sin(t * 1.6) * 5
			otaznik.Visible = false
			for _, f in srdce do
				f.Visible = false
			end
			for _, j in jiskry do
				j.CFrame = CFrame.new(0, -60, 0)
			end
			local h = hledac.h
			if h then
				local c = t % 9
				local u = math.clamp((c % 4.5) / 3, 0, 1)
				local tam = c < 4.5
				local jde = u < 1
				local otoc = if jde then (if tam then 1.25 else -1.25) else math.sin(t * 2) * 0.5
				local poza: Pohyb.Poza = if jde then { krok = t * 13, hlava = Vector3.new(-8, 10 * math.sin(t * 3), 0), ocas = 12 * math.sin(t * 8) } else Pohyb.nalada("radost", t)
				Scenka.hrej(h, CFrame.new(if tam then 5 - 10 * u else -5 + 10 * u, 0, -9.4) * CFrame.Angles(0, otoc, 0), poza)
			end
			return
		end
		local oba = postavy[1].h ~= nil and postavy[2].h ~= nil
		hrajRodice(1, t, dt, oba)
		hrajRodice(2, t, dt, oba)

		-- Cas a pruh bezi plynule, sam stav prijde ze serveru
		local zbyva = if rezim == "ceka" then sluzby.zbyva() else 0
		if rezim == "ceka" then
			local s = sluzby.stav()
			local k = if s then s.krizeni else nil
			local podil = if k then math.clamp(1 - zbyva / math.max(1, k.cas), 0, 1) else 0
			vypln.Size = UDim2.fromOffset(math.max(26, 240 * podil), 44)
			cas.Text = Texty.casLihnuti(math.ceil(zbyva))
			hodiny.Rotation = if t % 3 > 2.5 then (t % 3 - 2.5) / 0.5 * 180 else 0
		end

		-- Vejce v hnizde
		local model = vejce
		local tajne = vejceKlic == "?"
		otaznik.Visible = model ~= nil and tajne
		if model then
			local naklon, skok = Scenka.kyvani(t, if rezim == "vyber" and not oba then 5.5 else 2.6)
			skok *= 0.4
			if rezim == "hotovo" then
				local faze = t * 1.1 % 1
				skok = if faze < 0.4 then math.sin(faze / 0.4 * math.pi) * 0.7 else 0
				naklon = math.sin(t * 9) * 0.08
			elseif rezim == "ceka" and zbyva <= 10 then
				naklon = math.sin(t * 14) * 0.15
				skok = math.abs(math.sin(t * 7)) * 0.2
			end
			local prilet = if rezim == "hotovo" then 0 else (1 - Scenka.pruzne((t - vejceOd) / 0.4)) * 2.5
			model:PivotTo(CFrame.new(HNIZDO + Vector3.new(0, skok + prilet, 0)) * CFrame.Angles(0, 0, naklon))
			-- Dokud nejsou vybrani oba, je vejce jen naznacene
			local duch = tajne and rezim == "vyber" and not oba
			if duch ~= pruhledne then
				pruhledne = duch
				for _, d in model:GetChildren() do
					if d:IsA("BasePart") then
						d.Transparency = if duch then 0.55 else 0
					end
				end
			end
			if tajne then
				local x, y = naPlatno(HNIZDO + Vector3.new(0, 1.3 + skok + prilet, -1))
				otaznik.Position = UDim2.fromOffset(x, y)
				otaznik.Rotation = math.deg(naklon)
			end
		end
		for i, j in jiskry do
			if rezim == "hotovo" then
				local u = t * 1.8 + i / #jiskry * math.pi * 2
				j.CFrame = CFrame.new(HNIZDO + Vector3.new(math.cos(u) * 2, 1.4 + math.sin(t * 2.3 + i) * 1.1, math.sin(u) * 2)) * CFrame.Angles(t * 2, t * 3, 0)
			else
				j.CFrame = CFrame.new(0, -60, 0)
			end
		end

		-- Srdicka stoupaji mezi rodici; kdyz krizeni zacne, rozleti se do stran
		local vybuch = (t - davka) / 0.9
		for i, f in srdce do
			if vybuch < 1 then
				local uhel = i / SRDCI * math.pi * 2 + 0.4
				local x, y = naPlatno(HNIZDO + Vector3.new(0, 1.4, -1))
				local daleko = 1 - (1 - vybuch) * (1 - vybuch)
				f.Visible = true
				f.Position = UDim2.fromOffset(x + math.cos(uhel) * 190 * daleko, y + math.sin(uhel) * 90 * daleko)
				f.Rotation = vybuch * 180 * (if i % 2 == 0 then 1 else -1)
			elseif oba and rezim ~= "hotovo" and t - math.max(postavy[1].prisla, postavy[2].prisla) > 0.5 then
				local u = (t / 2.6 + i / SRDCI) % 1
				local x, y = naPlatno(HNIZDO + Vector3.new(math.sin(i * 2.4) * 2.4 * (0.6 + u) + math.sin(t * 2 + i) * 0.25, 1.6 + u * 4.6, 0))
				f.Visible = true
				f.Position = UDim2.fromOffset(x, y)
				f.Rotation = math.sin(t * 2.4 + i) * 14
			else
				f.Visible = false
			end
		end
		akce.t.Rotation = if akce.t.Active and t % 3 < 0.4 then math.sin(t % 3 * 45) * 2 else 0
	end)
	return kreslit
end

return OknoKrizeni
