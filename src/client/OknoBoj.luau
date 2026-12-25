--!strict
-- Okno Battle (24. 12.): vyber mista a tymu. V hlavicce jsou zalozky dungeonu a krale (docs/Dungeony), v pruhu cesta
-- deseti pater vybraneho mista. Pod nim arena, kde proti sobe stoji hracuv tym a tym dalsiho soupere,
-- prvni dva na sebe rvou, ostatni cekaji za nimi. Pod nimi jsou tri mista tymu 1, 2, 3 (klepnuti mazlicka
-- vynda) a stejne karty soupere. Dole tlacitko Best team a rada mazlicku od nejlepsi sance (klepnuti prida).
-- Male kostky na karte: cislo soupere, zelena s + = vyhoda zivlu, cervena s - = nevyhoda (vypocet serveru).
-- Tym plati, jak ho potvrdi server: atribut hrace Tym (Systems/Souboje).
-- Samotny souboj se ovlada kartami pres obrazovku (client/PruhSouboje) a hraje v arene (Controllers/Zapas).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Zony = require(ReplicatedStorage.Shared.Zony)
local CestaPribehu = require(script.Parent.Controllers.CestaPribehu)
local Gemy = require(script.Parent.Gemy)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local OknoBoj = {}

export type Stav = {
	arena: unknown,
	arenaZdarma: boolean?,
	patro: number,
	dungeony: { number },
	kralPadl: boolean,
	zony: { number },
	kral: number?,
	tvorove: { { id: number, druh: string, level: number, utoky: { [string]: number }?, sloty: { string }?, trenink: Trenink.Stupne? } },
	dojo: unknown, -- Training Dojo (nil = nestoji)
}
type Karta = { b: TextButton, obtah: UIStroke, tvor: number, poradi: Frame, cislo: TextLabel }
type Misto = { f: GuiObject, obtah: UIStroke, portret: Frame, uroven: Frame, urovenText: TextLabel, spodek: Frame, prazdne: TextLabel }

local hex = Color3.fromHex
local W, H = 732, 214
local ctiStav: (() -> Stav?)? = nil
local bojuje: { number } = {}
local hrac = Players.LocalPlayer
local vybrany: number? = nil -- misto z Boj.DUNGEONY v otevrene zalozce
local chtene: number? = nil -- misto, u jehoz brany hrac okno prave otevira
local prepnoutHned: (() -> ())? = nil -- otevrene okno prejde na `chtene` hned

-- Okno se priste otevre na tomhle miste (vyzva u brany, Controllers/ArenaVyzva)
function OknoBoj.vybrat(dungeon: number)
	chtene = dungeon
	if prepnoutHned then
		prepnoutHned()
	end
end

-- Ktera zalozka se ma ukazat po otevreni okna. Kral bojuje v arene, takze jeji brana po klici z Farmlandu vede k nemu.
local function vychozi(s: Stav): number
	local brana = chtene
	chtene = nil
	if brana then
		return if brana == 1 and Boj.dohrany(1, s) and Boj.otevreny(Boj.KRAL, s, s.zony) then Boj.KRAL else brana
	end
	local ted = vybrany
	if ted and not Boj.dohrany(ted, s) and Boj.otevreny(ted, s, s.zony) then
		return ted
	end
	return Boj.doporuceny(s, s.zony) or (if s.kralPadl then Boj.KRAL else ted or 1)
end

-- Pro radu po souboji (client/PruhSouboje): posledni stav hrace a id mazlicku, se kterymi sel do areny
function OknoBoj.souboj(): (Stav?, { number })
	return if ctiStav then ctiStav() else nil, bojuje
end

-- Karta mazlicka ma pozadi jeho prvniho zivlu, prazdne misto je jen tmave
local function vybarvit(karta: GuiObject, druh: Druhy.Druh?)
	if druh then
		Zivly.karta(karta, druh.elementy[1], 11)
	else
		Zivly.prazdna(karta, Styl.VNITREK)
	end
end

function OknoBoj.postavit(dejStav: () -> Stav?, stavetArenu: () -> ()): () -> ()
	ctiStav = dejStav
	local okno = Okna.nove("Souboj", "Battle", "Souboj", Texty.SOUBOJ, 184)
	local panel, prst = okno.panel, okno.prst

	local arena = Styl.ram(panel, "Arena", 14, 56, W, H, nil, 16)
	arena:SetAttribute("NaObrazku", true)
	arena.ClipsDescendants = true
	-- Vlevo zivel hracova prvniho mazlicka, vpravo zivel soupere, mezi nimi sikma zlata hrana
	local levyZivel = Zivly.pozadi(arena, "Zeme", 16, 0, -2)
	local pravyZivel = Zivly.pozadi(arena, "Zeme", 16, 0, -1)
	local rez = Instance.new("UIGradient")
	rez.Rotation = 25
	rez.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.499, 1), NumberSequenceKeypoint.new(0.501, 0), NumberSequenceKeypoint.new(1, 0),
	})
	rez.Parent = pravyZivel
	local hrana = Styl.ram(arena, "Edge", W / 2, H / 2, 6, 226, Styl.ZLATA)
	hrana.AnchorPoint = Vector2.new(0.5, 0.5)
	hrana.Rotation = 25
	hrana.ZIndex = 0
	Styl.obtah(hrana, hex("6B3410"), 2)
	Zivly.ramJeviste(arena)
	local pohled, kamera = Scenka.pohled(arena, 22)
	pohled.ZIndex = 1
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 3.2, -20), Vector3.new(0, 1.55, 0))

	-- Zalozky mist v hlavicce okna: podobenka strazce, nebo zamek
	local cesta = Styl.ram(panel, "Places", 200, -16, 490, 44)
	cesta.ZIndex = 3
	type Zalozka = { b: Styl.Tlacitko, portret: Frame }
	local zalozky: { Zalozka } = {}
	for i, d in Boj.DUNGEONY do
		local b = Styl.tlacitko(cesta, "Place" .. i, (i - 1) * 124, 0, 118, 44, Styl.KARTA, 16)
		b.t.ZIndex = 3
		b.napis.Text = d.jmeno
		local portret = Obrazky.misto(b.obsah, UDim2.new(), 28)
		portret.AnchorPoint = Vector2.zero
		portret.LayoutOrder = 1
		zalozky[i] = { b = b, portret = portret }
	end
	-- Pruh nad arenou: vlevo cesta deseti pater, vpravo jedna kratka veta. U krale klice nebo koruny a veta pres zbytek.
	local nahore = Styl.ram(arena, "StageBar", 0, 0, W, 36, Styl.INK)
	nahore.BackgroundTransparency = 0.25
	nahore.ZIndex = 3
	local patra = Styl.ram(nahore, "Path", 12, 0, 400, 36)
	patra.ZIndex = 3
	local ukazCestu = CestaPribehu.postavit(patra, 400)
	local odznaky = Styl.ram(nahore, "Badges", 12, 0, 160, 36)
	odznaky.ZIndex = 3
	local pribeh = Styl.text(nahore, "Story", 424, 5, W - 436, 28, 21, Styl.TEXT)

	-- Mista obou tymu: poradi nastupu, podoba, uroven a dole kostky se zivly
	local function misto(prvek: GuiObject, i: number): Misto
		prvek.Size = UDim2.fromOffset(74, 62)
		prvek.BorderSizePixel = 0
		prvek.ZIndex = 4
		prvek.Parent = arena
		Styl.zaoblit(prvek, 11)
		local obtah = Styl.obtah(prvek, Styl.OKRAJ, 3, true)
		local portret = Obrazky.misto(prvek, UDim2.fromOffset(38, 24), 48)
		portret.ZIndex = 4
		local poradi = Styl.ram(prvek, "Order", 3, 3, 19, 19, Styl.DRAHA, 9)
		poradi.ZIndex = 5
		local cislo = Styl.text(poradi, "Text", 0, 0, 19, 19, 15, Styl.ZLATA)
		cislo.ZIndex = 5
		cislo.Text = tostring(i)
		local uroven = Styl.ram(prvek, "Level", 47, 3, 24, 19, Styl.DRAHA, 6)
		uroven.ZIndex = 5
		local urovenText = Styl.text(uroven, "Text", 0, 0, 24, 19, 15)
		urovenText.ZIndex = 5
		local spodek = Styl.ram(prvek, "Edges", 1, 43, 72, 18)
		spodek.ZIndex = 5
		Styl.rada(spodek, 2)
		local prazdne = Styl.text(prvek, "Empty", 4, 20, 66, 38, 15, Styl.TLUMENA)
		prazdne.TextWrapped = true
		prazdne.ZIndex = 5
		return { f = prvek, obtah = obtah, portret = portret, uroven = uroven, urovenText = urovenText, spodek = spodek, prazdne = prazdne }
	end
	local moje: { Misto } = {}
	local jeho: { Misto } = {}
	for i = 1, Boj.TYM do
		local b = Instance.new("TextButton")
		b.Name = "Mine" .. i
		b.Text = ""
		b.AutoButtonColor = false
		b.Position = UDim2.fromOffset(10 + (i - 1) * 78, 147)
		moje[i] = misto(b, i)
		local f = Instance.new("Frame")
		f.Name = "Rival" .. i
		jeho[i] = misto(f, i)
	end
	local strazceNalepka = Styl.nalepka(arena, W - 92, 119, 84, 17)
	strazceNalepka.TextColor3 = hex("FF8A7A")
	strazceNalepka.Text = Texty.BOJ_STRAZCE
	local proti = Styl.text(arena, "Versus", 306, 42, 120, 70, 62, hex("FFE27A"))
	proti.FontFace = Font.fromEnum(Enum.Font.LuckiestGuy)
	Styl.obrys(proti, 2, hex("6B1A10")).Thickness = 4
	proti.Rotation = -8
	proti.ZIndex = 4
	proti.Text = Texty.BOJ_PROTI
	local sance = Styl.ram(arena, "Odds", 290, 116, 152, 24, Styl.DRAHA, 9)
	sance.ZIndex = 4
	Styl.obtah(sance, Styl.OKRAJ, 2)
	local sanceText = Styl.text(sance, "Text", 4, 1, 144, 22, 17)
	sanceText.ZIndex = 5
	Styl.obrys(sanceText, 1.5)
	local bojovat = Styl.tlacitko(arena, "Fight", 268, 147, 196, 60, Styl.ZELENA, 27, "Souboj", 32)
	bojovat.t.ZIndex = 5
	bojovat.napis.Text = Texty.BOJOVAT

	-- Rada mazlicku
	local pas = Styl.ram(panel, "Fighters", 14, 278, W, 112, Styl.VNITREK, 14)
	Styl.obtah(pas, Styl.OKRAJ, 2)
	local nejlepsi = Styl.tlacitko(pas, "BestTeam", 8, 27, 128, 56, Styl.VYLEPSENI, 17, "Hvezda", 24)
	nejlepsi.napis.Text = Texty.TYM.nejlepsi
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "List"
	seznam.Position = UDim2.fromOffset(142, 4)
	seznam.Size = UDim2.fromOffset(W - 148, 104)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 5
	seznam.ScrollBarImageColor3 = Styl.TLUMENA
	seznam.ScrollingDirection = Enum.ScrollingDirection.X
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = pas
	local zadny = Styl.text(pas, "Empty", 20, 30, W - 40, 50, 22, Styl.TLUMENA)
	zadny.Text = Texty.ZADNY_TVOR

	-- Arena jeste nestoji: na jevisti je zarostla ruina, kterou prohledava hracuv mazlicek, dole rada
	local bezAreny = Styl.ram(panel, "NoArena", 14, 278, W, 112, Styl.VNITREK, 14)
	Scenka.prechod(bezAreny, Styl.KARTA:Lerp(hex("C98A4B"), 0.21), Styl.VNITREK:Lerp(hex("C98A4B"), 0.18))
	Styl.obtah(bezAreny, Styl.OKRAJ, 2)
	local znakAreny = Obrazky.ikona(bezAreny, "Arena", UDim2.fromOffset(58, 56), 76)
	local titulAreny = Styl.text(bezAreny, "Title", 112, 14, 600, 32, 24, Styl.ZLATA, Enum.TextXAlignment.Left)
	local popisAreny = Styl.text(bezAreny, "Info", 112, 48, 600, 48, 17, nil, Enum.TextXAlignment.Left)
	Styl.obrys(titulAreny, 2)
	popisAreny.TextWrapped = true
	Styl.obrys(popisAreny, 1.5)
	local postavArenu = Styl.tlacitko(bezAreny, "BuildArena", 496, 28, 220, 54, Styl.ZELENA, 20, "Build", 28)
	postavArenu.napis.Text = Texty.STAVET_ARENU
	local ruina: { Part } = { Scenka.kvadr(pohled, "Ground", 0, -0.5, 6, 44, 1, 20, hex("5C8A3A")) }
	local KUSY = {
		{ -7.6, 0.7, 2.4, 2.4, 1.4, 1.6, 12, "8F99AE" }, { -5.6, 0.4, 0.4, 1.4, 0.8, 1.2, -20, "A5AEC0" }, { -8.6, 1.6, 3.4, 1.4, 3.2, 1.4, 6, "838DA3" },
		{ 7.2, 0.6, 1.8, 2.6, 1.2, 1.8, -14, "8F99AE" }, { 9, 1.8, 3.2, 1.5, 3.6, 1.5, -5, "A5AEC0" }, { 5.3, 0.35, -0.6, 1.1, 0.7, 1, 30, "838DA3" },
		{ -3.4, 0.5, 4.4, 2.2, 1, 1.6, 8, "5FB548" }, { 3.2, 0.6, 4.8, 2.6, 1.2, 1.8, -10, "4C9E3C" }, { -7.4, 1.6, 2.4, 1.5, 0.5, 1.2, 12, "5FB548" }, { 7, 1.4, 1.8, 1.8, 0.5, 1.4, -14, "6CC453" },
	}
	for i, k in KUSY do
		local dil = Scenka.kvadr(pohled, "Rubble", k[1], k[2], k[3], k[4], k[5], k[6], hex(k[8]))
		dil.CFrame *= CFrame.Angles(0, math.rad(k[7]), if i % 3 == 0 then 0.12 else 0)
		table.insert(ruina, dil)
	end
	prst(postavArenu.t, stavetArenu)

	-- Vybrany tym. Klepnuti se ukaze hned, server ho potvrdi atributem Tym.
	local tym: { number } = {}
	local zmenaOd = -10
	local karty: { Karta } = {}
	local otisk = ""
	local klicOdznaku = ""
	local klicSoupere = ""
	local klicOdhadu = ""
	local nejlepsiIds: { number } = {}
	local kreslit: () -> ()

	local function tymServeru()
		tym = {}
		local zapis = hrac:GetAttribute("Tym")
		if typeof(zapis) == "string" then
			for id in string.gmatch(zapis, "%d+") do
				table.insert(tym, tonumber(id) :: number)
			end
		end
	end
	local function potvrdit()
		if os.clock() - zmenaOd >= 0.9 then
			tymServeru()
			kreslit()
		end
	end
	hrac:GetAttributeChangedSignal("Tym"):Connect(potvrdit)
	local function zmenit(novy: { number })
		tym = novy
		zmenaOd = os.clock()
		Sit.zprava("Tym"):FireServer(novy)
		kreslit()
		task.delay(1, potvrdit)
	end

	-- Jeviste: prvni z tymu vepredu, ostatni sikmo za nim. Kladne X je na obrazovce vlevo.
	type Herec = { h: Scenka.Herec, klic: string, od: number }
	type Role = { klic: string, druh: string, faze: number, vyska: number }
	local herci: { [number]: { [number]: Herec } } = { [1] = {}, [-1] = {} }
	local obsazeni: { [number]: { Role } } = { [1] = {}, [-1] = {} }
	local function obsadit(strana: number, role: { Role })
		obsazeni[strana] = role
		local na = herci[strana]
		for i = 1, Boj.TYM do
			local chce = role[i]
			local ma = na[i]
			if ma and (not chce or ma.klic ~= chce.klic) then
				ma.h.model:Destroy()
				na[i] = nil
			end
		end
	end
	-- Chybejici postavu postavi po jedne na snimek: sest modelu naraz by zaseklo otevreni okna
	local function dostavit()
		for i = 1, Boj.TYM do
			for strana, role in obsazeni do
				local chce = role[i]
				if chce and not herci[strana][i] then
					local h = Scenka.tvor(pohled, chce.druh, chce.faze, chce.vyska)
					if h then
						herci[strana][i] = { h = h, klic = chce.klic, od = os.clock() + (i - 1) * 0.08 }
						return
					end
				end
			end
		end
	end

	local function vycistit(ram: Frame)
		for _, prvek in ram:GetChildren() do
			if prvek:IsA("Frame") then
				prvek:Destroy()
			end
		end
	end

	-- Znaky zivlu dole na karte v arene
	local function zivlyKarty(ram: Frame, druh: Druhy.Druh)
		vycistit(ram)
		for k, zivel in druh.elementy do
			Styl.znak(ram, zivel, 18, k).ZIndex = 5
		end
	end

	-- Jedno slovo pod mazlickem: zivel ma prevahu nad vetsinou souperu, nebo naopak. Vyrovnany nema nic.
	local function vyhoda(ram: Frame, druh: Druhy.Druh, souperi: { Boj.Bojovnik })
		local bilance = 0
		for _, o in souperi do
			local jehoDruh = Druhy.najit(o.druh)
			if jehoDruh then
				bilance += math.sign(Boj.nasobekElementu(druh.elementy, jehoDruh.elementy) - Boj.nasobekElementu(jehoDruh.elementy, druh.elementy))
			end
		end
		if bilance ~= 0 then
			local f = Styl.ram(ram, "Edge", 0, 0, 66, 19, if bilance > 0 then Styl.ZELENA else Styl.CERVENA, 7)
			f.ZIndex = 5
			local t = Styl.text(f, "Mark", 0, 0, 66, 19, 16)
			t.ZIndex = 5
			t.Text = if bilance > 0 then Texty.TYM.silny else Texty.TYM.slaby
		end
	end

	function kreslit()
		local s = dejStav()
		if not okno.jeOtevrene() or not s then
			return
		end
		local dungeon = vybrany or vychozi(s)
		vybrany = dungeon
		local vArene = Arena.MODELY[dungeon] == "Arena"
		local stoji = s.arena ~= nil or not vArene
		bezAreny.Visible = not stoji
		pas.Visible = stoji
		nahore.Visible, hrana.Visible, pravyZivel.Visible = stoji, stoji, stoji
		-- Kdo jeste nema arenu ani dalsi ostrov, vidi jen ruinu areny bez zalozek
		cesta.Visible = s.arena ~= nil or Zony.ostrovu(s.zony) > 1
		for i, z in zalozky do
			local otevreno = Boj.otevreny(i, s, s.zony)
			z.b.t.BackgroundColor3 = if i == dungeon then Styl.VYBRANA else Styl.KARTA
			z.b.obtah.Color = if i == dungeon then Styl.VYBER else Styl.OKRAJ
			if otevreno then
				Obrazky.portretPozdeji(z.portret, Boj.etapa(math.min(i * Boj.PATER, Boj.POCET_PATER)).druh, 3)
			else
				Obrazky.nastav(z.portret, "Zamek")
			end
		end
		bojovat.t.Visible = stoji
		sance.Visible = stoji and #s.tvorove > 0
		for i = 1, Boj.TYM do
			moje[i].f.Visible = stoji and #s.tvorove > 0
			jeho[i].f.Visible = stoji
		end
		strazceNalepka.Visible = false
		for _, dil in ruina do
			dil.Transparency = if stoji then 1 else 0
		end
		proti.Visible = stoji and #s.tvorove > 0
		if not stoji then
			-- Arena se nekupuje: hrac ji objevi jako ruinu. Tlacitko do Build ma jen stary profil se stavbou v zasobe.
			titulAreny.Text = if s.arenaZdarma then Texty.arenaChybi(0) else Texty.ARENA_RUINA
			popisAreny.Text = if s.arenaZdarma then Texty.ARENA_POPIS else Texty.ARENA_RUINA_POPIS
			postavArenu.t.Visible = s.arenaZdarma == true
			local sirka = if s.arenaZdarma then 370 else 600
			titulAreny.Size, popisAreny.Size = UDim2.fromOffset(sirka, 32), UDim2.fromOffset(sirka, 48)
			Zivly.nastavPozadi(levyZivel, "Zeme")
			klicSoupere = ""
			obsadit(-1, {})
			local hledac = s.tvorove[1]
			for _, tvor in s.tvorove do
				if tvor.level > hledac.level then
					hledac = tvor
				end
			end
			local faze = if hledac then Druhy.faze(hledac.level) else 1
			obsadit(1, if hledac then { { klic = `{hledac.id}:{hledac.druh}:{faze}`, druh = hledac.druh, faze = faze, vyska = 2.7 + faze * 0.3 } } else {})
			return
		end
		local otevreno = Boj.otevreny(dungeon, s, s.zony)
		local patro = Boj.dalsi(dungeon, s)
		local korun = s.kral or 0
		local koruna = if dungeon == Boj.KRAL then Boj.koruna(s.kralPadl, korun) else 0
		local odveta = if koruna > 0 and korun < Boj.KORUN then Boj.odveta(koruna) else nil
		local souperi = Boj.tymSoupere(patro, if koruna > 0 then koruna else nil)
		local hlavni = souperi[#souperi]
		local etapa = Boj.etapa(patro)
		patra.Visible, odznaky.Visible = dungeon ~= Boj.KRAL, dungeon == Boj.KRAL
		if dungeon == Boj.KRAL then
			-- Tri klicove dirky, po vyhre nad kralem koruny z odvet
			local klice: { string } = {}
			for i = 1, Boj.KRAL - 1 do
				klice[i] = if Boj.dohrany(i, s) then "1" else "0"
			end
			local novyKlic = if s.kralPadl then `k{korun}` else table.concat(klice)
			if novyKlic ~= klicOdznaku then
				klicOdznaku = novyKlic
				vycistit(odznaky)
				for i = 1, if s.kralPadl then Boj.KORUN else Boj.KRAL - 1 do
					if s.kralPadl then
						Styl.znak(odznaky, if i <= korun then "Koruna" else "KorunaNe", 26, i).Position = UDim2.fromOffset((i - 1) * 31, 5)
					else
						CestaPribehu.klic(odznaky, UDim2.fromOffset(18 + (i - 1) * 46, 18), 34, CestaPribehu.BARVY[i], klice[i] == "1")
					end
				end
				for _, prvek in odznaky:GetDescendants() do
					if prvek:IsA("GuiObject") then
						prvek.ZIndex += 3
					end
				end
			end
			pribeh.Position, pribeh.Size = UDim2.fromOffset(176, 5), UDim2.fromOffset(W - 188, 28)
			pribeh.Text = if not otevreno then Texty.DUNGEON.klice
				elseif koruna == 0 then etapa.uvod
				elseif odveta then Texty.odvetaUvod(koruna, odveta.zlato, Gemy.kolik(odveta.gemy))
				else Texty.ODVETA_HOTOVO
		else
			ukazCestu(dungeon, s.dungeony[dungeon])
			pribeh.Position, pribeh.Size = UDim2.fromOffset(424, 5), UDim2.fromOffset(W - 436, 28)
			pribeh.Text = if not otevreno then Texty.DUNGEON.most(Boj.DUNGEONY[dungeon].jmeno)
				elseif Boj.dohrany(dungeon, s) then Texty.DUNGEON.hotovo
				else etapa.jmeno or Texty.DUNGEON.patro(etapa.patro, Boj.PATER)
		end
		strazceNalepka.Visible = etapa.strazce
		local klic = `{patro}:{koruna}`
		if klic ~= klicSoupere then
			klicSoupere = klic
			local druhHlavniho = Druhy.najit(hlavni.druh)
			if druhHlavniho then
				Zivly.nastavPozadi(pravyZivel, druhHlavniho.elementy[1])
			end
			local role: { Role } = {}
			for i, m in jeho do
				local o = souperi[i]
				local druh = if o then Druhy.najit(o.druh) else nil
				m.f.Visible = druh ~= nil
				if o and druh then
					local strazce = etapa.strazce and i == #souperi
					local faze = if strazce then math.max(3, Druhy.faze(o.level)) else Druhy.faze(o.level)
					-- Karty soupere drzi u praveho kraje, poradi jde zleva
					m.f.Position = UDim2.fromOffset(W - 84 - (#souperi - i) * 78, 147)
					Obrazky.portretPozdeji(m.portret, o.druh, faze)
					m.urovenText.Text = tostring(o.level)
					m.prazdne.Text = ""
					m.obtah.Color = if strazce then Styl.ZLATA else Styl.OKRAJ
					zivlyKarty(m.spodek, druh)
					vybarvit(m.f, druh)
					role[i] = { klic = `{klic}:{i}`, druh = o.druh, faze = faze, vyska = if strazce then 4.2 else 3 }
				end
			end
			obsadit(-1, role)
		else
			for i, m in jeho do
				m.f.Visible = souperi[i] ~= nil
			end
		end

		-- Kdo ma sam nejlepsi sanci, stoji v rade prvni
		type Radek = { id: number, druh: Druhy.Druh, level: number, b: Boj.Bojovnik, sam: number }
		local rada: { Radek } = {}
		local podleId: { [number]: Radek } = {}
		local casti = { klic }
		for _, tvor in s.tvorove do
			local druh = Druhy.najit(tvor.druh)
			if druh then
				local b = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink)
				local radek = { id = tvor.id, druh = druh, level = tvor.level, b = b, sam = Boj.odhad({ b }, souperi) }
				table.insert(rada, radek)
				podleId[tvor.id] = radek
				table.insert(casti, `{tvor.id}.{tvor.level}.{b.sila}.{b.maxZivoty}`)
			end
		end
		table.sort(rada, function(a: Radek, b: Radek): boolean
			return if a.sam ~= b.sam then a.sam > b.sam else a.id < b.id
		end)
		zadny.Visible = #rada == 0
		nejlepsi.t.Visible = #rada > 0
		tym = Boj.platnyTym(tym, s.tvorove)
		local novy = table.concat(casti, "|")
		if novy ~= klicOdhadu then
			klicOdhadu = novy
			nejlepsiIds = Boj.nejlepsiTym(s.tvorove, souperi)
		end

		if novy ~= otisk then
			otisk = novy
			for _, k in karty do
				k.b:Destroy()
			end
			table.clear(karty)
			for i, radek in rada do
				local b = Instance.new("TextButton")
				b.Name = "Fighter" .. i
				b.AnchorPoint = Vector2.new(0.5, 0.5)
				b.Position = UDim2.fromOffset(6 + (i - 1) * 102 + 47, 49)
				b.Size = UDim2.fromOffset(94, 88)
				b.BorderSizePixel = 0
				b.Text = ""
				b.AutoButtonColor = false
				b.Parent = seznam
				Styl.zaoblit(b, 12)
				local obtah = Styl.obtah(b, Styl.OKRAJ, 3, true)
				vybarvit(b, radek.druh)
				Obrazky.portretPozdeji(Obrazky.misto(b, UDim2.fromOffset(47, 35), 68), radek.druh.id, Druhy.faze(radek.level))
				local uroven = Styl.ram(b, "Level", 64, 3, 27, 21, Styl.DRAHA, 7)
				uroven.ZIndex = 4
				local urovenText = Styl.text(uroven, "Text", 0, 1, 27, 19, 15)
				urovenText.ZIndex = 5
				urovenText.Text = tostring(radek.level)
				local poradi = Styl.ram(b, "Order", 3, 3, 22, 22, Styl.ZLATA, 11)
				poradi.ZIndex = 4
				Styl.obtah(poradi, Styl.OKRAJ, 2)
				local cislo = Styl.text(poradi, "Text", 0, 1, 22, 20, 17, Styl.INK)
				cislo.ZIndex = 5
				local spodek = Styl.ram(b, "Edges", 1, 65, 92, 19)
				spodek.ZIndex = 4
				Styl.rada(spodek, 3)
				vyhoda(spodek, radek.druh, souperi)
				local id = radek.id
				prst(b, function()
					local novyTym = table.clone(tym)
					local kde = table.find(novyTym, id)
					if kde then
						if #novyTym == 1 then
							Styl.poskocit(b, 0.9) -- posledni v tymu zustava
							return
						end
						table.remove(novyTym, kde)
					elseif #novyTym >= Boj.TYM then
						novyTym[Boj.TYM] = id -- plny tym: vystrida posledniho
					else
						table.insert(novyTym, id)
					end
					Styl.poskocit(b, 1.12)
					zmenit(novyTym)
				end)
				table.insert(karty, { b = b, obtah = obtah, tvor = id, poradi = poradi, cislo = cislo })
			end
			seznam.CanvasSize = UDim2.fromOffset(12 + #rada * 102, 0)
		end
		for _, k in karty do
			local kde = table.find(tym, k.tvor)
			k.obtah.Color = if kde then Styl.VYBER else Styl.OKRAJ
			k.obtah.Thickness = if kde then 3 else 2
			k.poradi.Visible = kde ~= nil
			k.cislo.Text = tostring(kde or "")
		end

		-- Muj tym na mistech a na jevisti
		local bojovnici: { Boj.Bojovnik } = {}
		local role: { Role } = {}
		for i, m in moje do
			local radek = podleId[tym[i] or 0]
			m.portret.Visible, m.uroven.Visible, m.spodek.Visible = radek ~= nil, radek ~= nil, radek ~= nil
			m.obtah.Color = if radek then Styl.VYBER else Styl.OKRAJ
			if radek then
				local faze = Druhy.faze(radek.level)
				bojovnici[i] = radek.b
				Obrazky.portretPozdeji(m.portret, radek.druh.id, faze)
				m.urovenText.Text = tostring(radek.level)
				m.prazdne.Text = ""
				zivlyKarty(m.spodek, radek.druh)
				vybarvit(m.f, radek.druh)
				if i == 1 then
					Zivly.nastavPozadi(levyZivel, radek.druh.elementy[1])
				end
				role[i] = { klic = `{radek.id}:{radek.druh.id}:{faze}`, druh = radek.druh.id, faze = faze, vyska = 2.7 + faze * 0.3 }
			else
				m.prazdne.Text = if #rada > #tym then Texty.TYM.pridej else Texty.TYM.vylihni
				vybarvit(m.f, nil)
			end
		end
		obsadit(1, role)

		-- Sance podle hrubeho odhadu (Boj.odhad); s utoky z dojo je hrac o neco silnejsi
		local odhad = Boj.odhad(bojovnici, souperi)
		sanceText.Text = if odhad >= 0.1 then Texty.TYM.snadny elseif odhad >= -0.2 then Texty.TYM.tesny else Texty.TYM.tezky
		sance.BackgroundColor3 = if odhad >= 0.1 then Styl.ZELENA elseif odhad >= -0.2 then Styl.ZALOZKA else Styl.CERVENA
		Styl.zapnout(nejlepsi, table.concat(tym, ",") ~= table.concat(nejlepsiIds, ","), Styl.VYLEPSENI)

		-- Dokud na arene pracuje stavbar, server v ni souboj nezacne; zamcene misto odmitne vzdy
		local hotova = not vArene or Stavenist.slouzi(s.arena :: any)
		bojovat.napis.Text = if not otevreno then Texty.DUNGEON.zamceno elseif hotova then Texty.BOJOVAT else Texty.STAVENISTE.stavi
		Styl.zapnout(bojovat, #tym > 0 and hotova and otevreno, Styl.ZELENA)
	end

	for i, m in moje do
		prst(m.f :: GuiButton, function()
			if not tym[i] or #tym <= 1 then
				-- Prazdne misto ukaze na radu mazlicku, posledni v tymu zustava
				for _, k in karty do
					if not table.find(tym, k.tvor) then
						Styl.poskocit(k.b, 1.12)
					end
				end
				return
			end
			local novyTym = table.clone(tym)
			table.remove(novyTym, i)
			zmenit(novyTym)
		end)
	end
	prst(nejlepsi.t, function()
		if #nejlepsiIds > 0 then
			zmenit(table.clone(nejlepsiIds))
			for i, m in moje do
				if tym[i] then
					Styl.poskocit(m.portret, 0.7, (i - 1) * 0.08)
				end
			end
		end
	end)
	prst(bojovat.t, function()
		local s = dejStav()
		if #tym > 0 and s and vybrany and bojovat.t.Active then
			bojuje = table.clone(tym)
			Sit.zprava("SoubojStart"):FireServer(tym, vybrany)
		end
	end, 1)

	for i, z in zalozky do
		prst(z.b.t, function()
			vybrany = i
			Styl.poskocit(z.portret, 1.15)
			kreslit()
		end, -1)
	end

	prepnoutHned = function()
		local s = dejStav()
		if s and okno.jeOtevrene() then
			vybrany = vychozi(s)
			kreslit()
		end
	end

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			local s = dejStav()
			vybrany = if s then vychozi(s) else nil
			for _, na in herci do
				for i, herec in na do
					herec.od = os.clock() + (i - 1) * 0.12
				end
			end
			if os.clock() - zmenaOd >= 0.9 then
				tymServeru()
			end
			kreslit()
		end
	end)

	-- Prvni dva na sebe stridave rvou, druhy se pritom prikrci. Ostatni cekaji sikmo za nimi (i = 2, 3).
	local function postavit(h: Scenka.Herec, strana: number, i: number, od: number, t: number, rve: number, krci: number)
		local u = Scenka.pruzne((t - od) / 0.5)
		local poza = if t - od < 0.5 then Pohyb.nalada("radost", t)
			elseif rve >= 0 and rve < 0.85 then Pohyb.nalada("rev", rve)
			elseif krci >= 0.1 and krci < 0.75 then Pohyb.nalada("bolest", krci)
			else Pohyb.nalada("klid", t + strana + i * 1.7)
		local vypad = if rve >= 0 and rve < 0.85 then math.sin(rve / 0.85 * math.pi) * 0.9 else 0
		local couvne = if krci >= 0.1 and krci < 0.75 then math.sin((krci - 0.1) / 0.65 * math.pi) * 0.5 else 0
		-- Mohutne podoby (kridla, ocasy) si drzi vetsi rozestup, at se tym neslije
		local x = 5.2 + (i - 1) * math.clamp(h.polomer * 1.8, 2.8, 4.2) + (1 - u) * 9 - vypad + couvne
		local skok = math.sin(math.clamp((t - od) / 0.5, 0, 1) * math.pi) * 1.2
		Scenka.hrej(h, CFrame.new(strana * x, 0.1 + skok, (i - 1) * 2.4) * CFrame.Angles(0, strana * 0.85, 0), poza)
	end
	RunService.RenderStepped:Connect(function()
		if not okno.jeOtevrene() then
			return
		end
		local t = os.clock()
		dostavit()
		if bezAreny.Visible then
			-- Prochazi ruinu od kraje ke kraji, na koncich se rozhledne a zaraduje
			znakAreny.Rotation = math.sin(t * 1.6) * 5
			local ja = herci[1][1]
			if ja then
				local c = t % 9
				local tam = c < 4.5
				local u = math.clamp((c % 4.5) / 3, 0, 1)
				local x = if tam then 4 - 8 * u else -4 + 8 * u
				local jde = u < 1
				local krok = if jde then math.abs(math.sin(t * 9)) * 0.28 else 0
				local otoc = if jde then (if tam then 1.25 else -1.25) else math.sin(t * 2) * 0.5
				Scenka.hrej(ja.h, CFrame.new(x, krok, -0.5) * CFrame.Angles(0, otoc, 0), Pohyb.nalada(if jde then "klid" else "radost", t))
			end
			return
		end
		local c = t % 7
		for strana, na in herci do
			for i, herec in na do
				-- Rvou jen prvni dva
				local rve = if i > 1 then -1 elseif strana == 1 then c - 1.5 else c - 4.8
				local krci = if i > 1 then -1 elseif strana == 1 then c - 4.8 else c - 1.5
				postavit(herec.h, strana, i, herec.od, t, rve, krci)
			end
		end
		bojovat.t.Rotation = if t % 3 < 0.4 and bojovat.t.Active then math.sin(t % 3 * 45) * 2.2 else 0
	end)
	return kreslit
end

return OknoBoj
