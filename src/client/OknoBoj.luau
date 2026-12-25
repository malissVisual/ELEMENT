--!strict
-- Okno Battle (prestavene 25. 12. podle navrhu 1, docs/Nas styl UI): vlevo karty mist (tri dungeony a kral,
-- docs/Dungeony), nahore cesta pater, pod ni scena obou tymu. Dole vlevo rada mazlicku: klepnuti prida nebo vynda,
-- zluty okraj a cislo = v tymu, stitek Strong nebo Weak = jeho zivel proti souperum (stejne slovo jako na karte utoku).
-- Vpravo dole odmena, duvod nebo sance, a Fight. Kazdy mazlicek je na scene jednou, klepnuti na nej ho vynda.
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
type Karta = { b: TextButton, obtah: UIStroke, uroven: TextLabel, portret: Frame, poradi: Frame, cislo: TextLabel, vyhoda: Frame, slovo: TextLabel }
type KartaMista = { b: TextButton, obtah: UIStroke, obrazek: ImageLabel, stav: TextLabel, zamek: Frame, draha: Frame, pruh: Frame, klice: Frame }
type Stitek = { f: GuiObject, stitek: Frame, klic: string }

local SIRKA = 960
-- Pravy sloupec okna: scena a pod ni rada karet s odmenou. Okraj okna 16, mezi bloky 12, mezi kartami 8.
local X, W = 216, 736
local SCENA_Y, SCENA_H = 36, 220
local DOLE_Y, DOLE_H = 268, 124
local PRAVO_X, PRAVO_W = 728, 224
local KARTA_W, KARTA_H, KROK = 88, 124, 96
local MIST_V_RADE = 5
local ZIVEL_MISTA = { "Zeme", "Voda", "Vzduch", "Ohen" }
-- Scena: kolik bodu ma jeden stud v miste tlapek a jak daleko stoji kamera
local BODU_NA_STUD, DALKA = 28.08, 20.15
local NEJSIRSI, NEJSIRSI_STRAZCE, SAM = 2.2, 2.6, 1.15 -- polomer mazlicka ve studech; kdo stoji sam, je o kus vetsi

local hex = Color3.fromHex
local ctiStav: (() -> Stav?)? = nil
local bojuje: { number } = {}
local hrac = Players.LocalPlayer
local vybrany: number? = nil -- misto z Boj.DUNGEONY, ktere okno ukazuje
local chtene: number? = nil -- misto, u jehoz brany hrac okno prave otevira
local prepnoutHned: (() -> ())? = nil -- otevrene okno prejde na `chtene` hned

-- Okno se priste otevre na tomhle miste (vyzva u brany, Controllers/ArenaVyzva)
function OknoBoj.vybrat(dungeon: number)
	chtene = dungeon
	if prepnoutHned then
		prepnoutHned()
	end
end

-- Ktere misto se ma ukazat po otevreni okna. Kral bojuje v arene, takze jeji brana po klici z Farmlandu vede k nemu.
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

local function vycistit(ram: Frame)
	for _, prvek in ram:GetChildren() do
		if prvek:IsA("Frame") then
			prvek:Destroy()
		end
	end
end

-- Prevaha zivlu nad vetsinou souperu: kladna = vyhoda, zaporna = nevyhoda, 0 = vyrovnane
local function bilance(druh: Druhy.Druh, souperi: { Boj.Bojovnik }): number
	local soucet = 0
	for _, o in souperi do
		local jehoDruh = Druhy.najit(o.druh)
		if jehoDruh then
			soucet += math.sign(Boj.nasobekElementu(druh.elementy, jehoDruh.elementy) - Boj.nasobekElementu(jehoDruh.elementy, druh.elementy))
		end
	end
	return soucet
end

-- Jak daleko od stredu sceny stoji i-ty z n mazlicku. Prvni na rade je u stredu, skupina je uprostred sve poloviny.
local function odStredu(i: number, n: number): number
	return 188 - (n - 1) * 55 + (i - 1) * 110
end

-- Karta jednoho mista: obrazek zivlu, jmeno, postup. Vlevo ztmavena, aby byl text citelny.
local function kartaMista(rodic: GuiObject, i: number): KartaMista
	local b = Instance.new("TextButton")
	b.Name = "Place" .. i
	b.Position = UDim2.fromOffset(8, 40 + (i - 1) * 90)
	b.Size = UDim2.fromOffset(184, 82)
	b.BorderSizePixel = 0
	b.Text = ""
	b.AutoButtonColor = false
	b.Parent = rodic
	Styl.zaoblit(b, 10)
	local obtah = Styl.obtah(b, Styl.OKRAJ, 3, true)
	local obrazek = Zivly.karta(b, ZIVEL_MISTA[i], 10)
	local stin = Styl.ram(b, "Dim", 0, 0, 184, 82, Styl.INK, 10)
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = stin
	local jmeno = Styl.text(b, "Title", 12, 8, 134, 26, 20, nil, Enum.TextXAlignment.Left)
	jmeno.Text = if i == Boj.KRAL then Texty.DUNGEON.kral else Boj.DUNGEONY[i].jmeno
	jmeno.ZIndex = 2
	local stav = Styl.text(b, "Progress", 12, 42, 160, 20, 16, nil, Enum.TextXAlignment.Left)
	stav.ZIndex = 2
	local zamek = Obrazky.ikona(b, "Zamek", UDim2.fromOffset(160, 21), 24)
	local draha = Styl.ram(b, "Track", 12, 66, 160, 6, Styl.DRAHA, 3)
	draha.ZIndex = 2
	local pruh = Styl.ram(draha, "Fill", 0, 0, 0, 6, Styl.ZELENA, 3)
	local klice = Styl.ram(b, "Keys", 90, 44, 82, 26)
	klice.ZIndex = 2
	return { b = b, obtah = obtah, obrazek = obrazek, stav = stav, zamek = zamek, draha = draha, pruh = pruh, klice = klice }
end

function OknoBoj.postavit(dejStav: () -> Stav?, stavetArenu: () -> ()): () -> ()
	ctiStav = dejStav
	local okno = Okna.nove("Souboj", "Battle", "Souboj", Texty.SOUBOJ, 184, SIRKA)
	local panel, prst = okno.panel, okno.prst

	-- Levy sloupec je zapusteny pres celou vysku okna: vlevo ma rohy okna, vpravo rovnou hranu
	local bok = Styl.ram(panel, "Side", -8, -34, 212, 442, Styl.VNITREK, Styl.ROH_OKNA)
	bok.ZIndex = 0
	local rohBoku = bok:FindFirstChildOfClass("UICorner")
	if rohBoku then
		rohBoku.CornerRadius = UDim.new(0, Styl.ROH_OKNA)
	end
	Styl.ram(bok, "Edge", 196, 0, 16, 442, Styl.VNITREK)
	local mista: { KartaMista } = {}
	for i in Boj.DUNGEONY do
		mista[i] = kartaMista(panel, i)
	end

	local cesta = Styl.ram(panel, "Path", X, -19, 676, 42)
	local ukazCestu = CestaPribehu.postavit(cesta, 676)

	-- Scena: vlevo zivel hracova prvniho mazlicka, vpravo zivel soupere, mezi nimi sikmy rez
	local scena = Styl.ram(panel, "Stage", X, SCENA_Y, W, SCENA_H, nil, 10)
	scena:SetAttribute("NaObrazku", true)
	scena.ClipsDescendants = true
	local levyZivel = Zivly.pozadi(scena, "Zeme", 10, 0, -2)
	local pravyZivel = Zivly.pozadi(scena, "Zeme", 10, 0, -1)
	local rez = Instance.new("UIGradient")
	rez.Rotation = 25
	rez.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.499, 1), NumberSequenceKeypoint.new(0.501, 0), NumberSequenceKeypoint.new(1, 0),
	})
	rez.Parent = pravyZivel
	local hrana = Styl.ram(scena, "Edge", W / 2, SCENA_H / 2, 4, 240, Styl.PANEL) -- otoceny prvek se neorizne, proto presna delka
	hrana.AnchorPoint = Vector2.new(0.5, 0.5)
	hrana.Rotation = 25
	hrana.ZIndex = 0
	local pohled, kamera = Scenka.pohled(scena, 22)
	pohled.ZIndex = 1
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 3.4, -20), Vector3.new(0, 2.35, 0))
	local mujNazev = Styl.text(scena, "MyTeam", 14, 8, 240, 26, 20, nil, Enum.TextXAlignment.Left)
	mujNazev.ZIndex = 4
	mujNazev.Text = Texty.TYM.muj
	local jehoNazev = Styl.text(scena, "RivalTeam", W - 254, 8, 240, 26, 20, nil, Enum.TextXAlignment.Right)
	jehoNazev.ZIndex = 4
	-- VS lezi na rezu, u zamceneho mista je na jeho miste zamek
	local proti = Styl.text(scena, "Versus", 355, 6, 100, 48, 44)
	proti.ZIndex = 4
	proti.Text = Texty.BOJ_PROTI
	local zamek = Obrazky.ikona(scena, "Zamek", UDim2.fromOffset(405, 34), 52)
	zamek.ZIndex = 4
	local bezMazlicka = Obrazky.ikona(scena, "Hnizdo", UDim2.fromOffset(180, 116), 96)
	bezMazlicka.ZIndex = 4

	-- Pod kazdym mazlickem jeden stitek se zivlem a urovni. Muj je tlacitko pres celeho mazlicka.
	local function misto(f: GuiObject): Stitek
		f.AnchorPoint = Vector2.new(0.5, 0)
		f.Size = UDim2.fromOffset(108, 176)
		f.BackgroundTransparency = 1
		f.ZIndex = 3
		f.Visible = false
		f.Parent = scena
		local stitek = Styl.ram(f, "Level", 12, 150, 84, 26, Styl.DRAHA, 8)
		Styl.rada(stitek, 4)
		return { f = f, stitek = stitek, klic = "" }
	end
	local moje: { Stitek } = {}
	local jeho: { Stitek } = {}
	for i = 1, Boj.TYM do
		local b = Instance.new("TextButton")
		b.Name = "Mine" .. i
		b.Text = ""
		b.AutoButtonColor = false
		moje[i] = misto(b)
		local f = Instance.new("Frame")
		f.Name = "Rival" .. i
		jeho[i] = misto(f)
	end
	local function popsat(m: Stitek, druh: Druhy.Druh, level: number)
		local klic = `{druh.id}:{level}`
		if m.klic == klic then
			return
		end
		m.klic = klic
		for _, prvek in m.stitek:GetChildren() do
			if prvek:IsA("GuiObject") then
				prvek:Destroy()
			end
		end
		local sirka = if #druh.elementy > 1 then 98 else 84
		m.stitek.Position, m.stitek.Size = UDim2.fromOffset((108 - sirka) / 2, 150), UDim2.fromOffset(sirka, 26)
		for k, zivel in druh.elementy do
			Styl.znak(m.stitek, zivel, 18, k)
		end
		Styl.volnyText(m.stitek, "Text", 26, 16, nil, 9).Text = Texty.panelUroven(level)
	end

	-- Rada mazlicku. Ram je o 3 body vetsi kvuli okraji vybrane karty, posuvnik lezi pod kartami.
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "Fighters"
	seznam.Position = UDim2.fromOffset(X - 3, DOLE_Y - 3)
	seznam.Size = UDim2.fromOffset(503, 137)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 4
	seznam.ScrollBarImageColor3 = Styl.TLUMENA
	seznam.ScrollingDirection = Enum.ScrollingDirection.X
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = panel
	local volna: { Frame } = {}
	for i = 1, MIST_V_RADE do
		volna[i] = Styl.ram(seznam, "Free" .. i, 3 + (i - 1) * KROK, 3, KARTA_W, KARTA_H, Styl.VNITREK, 10)
	end
	-- Hnizdo v prvnim volnem poli: sem patri dalsi vylihnuty mazlicek
	local dalsiMazlicek = Obrazky.ikona(seznam, "Hnizdo", UDim2.new(), 44)
	local obrazekHnizda = dalsiMazlicek:FindFirstChildOfClass("ImageLabel")
	if obrazekHnizda then
		obrazekHnizda.ImageTransparency = 0.55
	end

	-- Arena jeste nestoji: na scene je zarostla ruina, kterou prohledava hracuv mazlicek, misto rady vysvetleni
	local bezAreny = Styl.ram(panel, "NoArena", X, DOLE_Y, 500, DOLE_H, Styl.KARTA, 10)
	Obrazky.ikona(bezAreny, "Arena", UDim2.fromOffset(60, DOLE_H / 2), 80)
	local popisAreny = Styl.text(bezAreny, "Info", 116, 12, 368, DOLE_H - 24, 18, nil, Enum.TextXAlignment.Left)
	popisAreny.TextWrapped = true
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

	-- Vpravo dole: odmena, pod ni sance (nebo duvod, proc to nejde) s malym Best team, a Fight
	local odmena = Styl.ram(panel, "Reward", PRAVO_X, DOLE_Y, PRAVO_W, 24)
	Styl.text(odmena, "Title", 0, 0, 36, 24, 16, Styl.TLUMENA, Enum.TextXAlignment.Left).Text = Texty.DUNGEON.odmena
	local veci = Styl.ram(odmena, "Items", 36, 0, PRAVO_W - 36, 24)
	Styl.rada(veci, 10, Enum.HorizontalAlignment.Right)
	local duvod = Styl.text(panel, "Hint", PRAVO_X, 296, 104, 32, 16, nil, Enum.TextXAlignment.Left)
	local nejlepsi = Styl.tlacitko(panel, "BestTeam", PRAVO_X + PRAVO_W - 112, 296, 112, 32, Styl.MODRA, 16)
	nejlepsi.napis.Text = Texty.TYM.nejlepsi
	local bojovat = Styl.tlacitko(panel, "Fight", PRAVO_X, 336, PRAVO_W, 56, Styl.ZELENA, 26)
	local postavArenu = Styl.tlacitko(panel, "BuildArena", PRAVO_X, 336, PRAVO_W, 56, Styl.ZELENA, 26)
	postavArenu.napis.Text = Texty.STAVET_ARENU
	prst(postavArenu.t, stavetArenu, 1)

	-- Vybrany tym. Klepnuti se ukaze hned, server ho potvrdi atributem Tym.
	local tym: { number } = {}
	local vpredu: { number } = {} -- tym pri otevreni okna: jeho karty stoji v rade prvni a klepnutim neskacou
	local zmenaOd = -10
	local karty: { [number]: Karta } = {}
	local klicOdmeny = ""
	local klicKlicu = ""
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
	local function odZacatku()
		vpredu = table.clone(tym)
		seznam.CanvasPosition = Vector2.zero
	end

	-- Herci na scene. strana 1 = ja. Kladne X je na obrazovce vlevo.
	type Herec = { h: Scenka.Herec, klic: string, od: number }
	type Role = { klic: string, druh: string, faze: number, vyska: number, polomer: number }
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
	-- Siroke podoby (kridla) se zmensi, aby nezakryly souseda. Pomer sirky k vysce se u kazde podoby zmeri jednou.
	local pomery: { [string]: number } = {}
	local function postavitHerce(r: Role): Scenka.Herec?
		local klic = r.druh .. r.faze
		if not pomery[klic] then
			local zkus = Scenka.tvor(pohled, r.druh, r.faze, r.vyska)
			if not zkus then
				return nil
			end
			pomery[klic] = zkus.polomer / zkus.vyska
			if zkus.polomer <= r.polomer then
				return zkus
			end
			zkus.model:Destroy()
		end
		return Scenka.tvor(pohled, r.druh, r.faze, math.min(r.vyska, r.polomer / pomery[klic]))
	end
	-- Chybejici postavu postavi po jedne na snimek: sest modelu naraz by zaseklo otevreni okna
	local function dostavit()
		for i = 1, Boj.TYM do
			for strana, role in obsazeni do
				local chce = role[i]
				if chce and not herci[strana][i] then
					local h = postavitHerce(chce)
					if h then
						herci[strana][i] = { h = h, klic = chce.klic, od = os.clock() + (i - 1) * 0.08 }
						return
					end
				end
			end
		end
	end

	-- Klepnuti na kartu v rade: vynda, prida, nebo v plnem tymu vystrida posledniho
	local function klepnout(id: number, b: TextButton)
		local novyTym = table.clone(tym)
		local kde = table.find(novyTym, id)
		if kde then
			if #novyTym == 1 then
				Styl.poskocit(b, 0.9) -- posledni v tymu zustava
				return
			end
			table.remove(novyTym, kde)
		elseif #novyTym >= Boj.TYM then
			novyTym[Boj.TYM] = id
		else
			table.insert(novyTym, id)
		end
		Styl.poskocit(b, 1.08)
		zmenit(novyTym)
	end
	local function novaKarta(id: number, druh: Druhy.Druh): Karta
		local b = Instance.new("TextButton")
		b.Name = "Fighter" .. id
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Size = UDim2.fromOffset(KARTA_W, KARTA_H)
		b.BorderSizePixel = 0
		b.Text = ""
		b.AutoButtonColor = false
		b.Parent = seznam
		Styl.zaoblit(b, 10)
		local obtah = Styl.obtah(b, Styl.OKRAJ, 3, true)
		Zivly.karta(b, druh.elementy[1], 10)
		-- Portret ma kolem mazlicka volny okraj, proto smi byt o kus sirsi nez karta
		local portret = Obrazky.misto(b, UDim2.fromOffset(KARTA_W / 2, 61), 100)
		local dole = Styl.ram(b, "Level", 0, 98, KARTA_W, 22)
		dole.ZIndex = 3
		Styl.rada(dole, 2)
		for k, zivel in druh.elementy do
			Styl.znak(dole, zivel, if #druh.elementy > 1 then 16 else 20, k)
		end
		local uroven = Styl.volnyText(dole, "Text", 22, 16, nil, 9)
		local poradi = Styl.ram(b, "Order", 0, 0, 26, 26, Styl.VYBER, 10)
		poradi.ZIndex = 4
		local cislo = Styl.text(poradi, "Text", 0, 0, 26, 26, 18)
		local vyhoda = Styl.ram(b, "Edge", KARTA_W - 56, 4, 52, 20, Styl.ZELENA, 6)
		vyhoda.ZIndex = 4
		local slovo = Styl.text(vyhoda, "Text", 3, 0, 46, 20, 15)
		prst(b, function()
			klepnout(id, b)
		end)
		return { b = b, obtah = obtah, uroven = uroven, portret = portret, poradi = poradi, cislo = cislo, vyhoda = vyhoda, slovo = slovo }
	end

	-- Jedna vec v odmene: obrazek a pripadne cislo
	local function vec(poradi: number, popis: string, malovat: (Frame) -> ())
		local f = Styl.ram(veci, "Item" .. poradi, 0, 0, 22, 24)
		f.LayoutOrder = poradi
		f.AutomaticSize = Enum.AutomaticSize.X
		Styl.rada(f, 3)
		local obrazek = Styl.ram(f, "Art", 0, 0, 22, 22)
		malovat(obrazek)
		if popis ~= "" then
			Styl.volnyText(f, "Value", 24, 19, nil, 2).Text = popis
		end
	end
	local function kreslitOdmenu(s: Stav, dungeon: number, patro: number, koruna: number)
		local etapa = Boj.etapa(patro)
		local poprve = not Boj.dohrany(dungeon, s)
		local odveta = if koruna > 0 and (s.kral or 0) < Boj.KORUN then Boj.odveta(koruna) else nil
		local zlato = if odveta then odveta.zlato else Boj.odmena(patro, poprve)
		local gemy = Gemy.kolik(if odveta then odveta.gemy elseif poprve then Boj.gemy(patro) else 0)
		local novy = `{patro}:{zlato}:{gemy}:{poprve}`
		if novy == klicOdmeny then
			return
		end
		klicOdmeny = novy
		vycistit(veci)
		vec(1, Styl.sCarkami(zlato), function(f: Frame)
			Obrazky.nastav(f, "Zlato")
		end)
		if gemy > 0 then
			vec(2, tostring(gemy), function(f: Frame)
				Obrazky.nastav(f, "Gemy")
			end)
		end
		if odveta then
			vec(3, "", function(f: Frame)
				Obrazky.nastav(f, "Koruna")
			end)
		elseif poprve and etapa.strazce then
			vec(3, "", function(f: Frame)
				Obrazky.portret(f, etapa.druh, true)
			end)
			if not etapa.kral then
				vec(4, "", function(f: Frame)
					CestaPribehu.klic(f, UDim2.fromScale(0.5, 0.5), 22, CestaPribehu.BARVY[dungeon], true)
				end)
			end
		end
	end

	-- Karty mist vlevo
	local function kreslitMista(s: Stav, dungeon: number)
		local klicu, korun = Boj.klicu(s.dungeony), s.kral or 0
		for i, m in mista do
			local kral = i == Boj.KRAL
			local otevreno = Boj.otevreny(i, s, s.zony) and (s.arena ~= nil or Arena.MODELY[i] ~= "Arena")
			local hotovo, celkem = s.dungeony[i] or 0, Boj.PATER
			if kral then
				hotovo, celkem = korun, Boj.KORUN
			end
			m.obtah.Color = if i == dungeon then Styl.VYBER else Styl.OKRAJ
			m.obrazek.ImageColor3 = if otevreno then Styl.BILA else hex("6A6F80")
			m.zamek.Visible = not otevreno
			m.klice.Visible = kral and not s.kralPadl
			m.draha.Visible = not m.klice.Visible
			m.pruh.Visible = hotovo > 0
			m.pruh.Size = UDim2.fromOffset(160 * math.clamp(hotovo / celkem, 0, 1), 6)
			m.stav.Position = UDim2.fromOffset(12, if m.klice.Visible then 47 else 42)
			m.stav.Size = UDim2.fromOffset(if m.klice.Visible then 76 else 160, 20)
			m.stav.TextColor3 = if otevreno then Styl.TEXT else Styl.TLUMENA
			m.stav.Text = if m.klice.Visible then Texty.DUNGEON.klicu(klicu, Boj.KRAL - 1)
				elseif not otevreno then Texty.DUNGEON.zamceno
				elseif kral then Texty.DUNGEON.korun(korun, Boj.KORUN)
				elseif hotovo >= celkem then Texty.DUNGEON.hotovo
				else Texty.DUNGEON.patro(hotovo + 1, celkem)
		end
		local novy = ""
		for i = 1, Boj.KRAL - 1 do
			novy ..= if Boj.dohrany(i, s) then "1" else "0"
		end
		if novy ~= klicKlicu then
			klicKlicu = novy
			local kde = mista[Boj.KRAL].klice
			vycistit(kde)
			for i = 1, Boj.KRAL - 1 do
				CestaPribehu.klic(kde, UDim2.fromOffset(13 + (i - 1) * 28, 13), 26, CestaPribehu.BARVY[i], string.sub(novy, i, i) == "1")
			end
		end
	end

	-- Cesta: patra dungeonu, u krale strazci s klici, po jeho porazce koruny z odvet
	local function kreslitCestu(s: Stav, dungeon: number, otevreno: boolean)
		local uzly: { CestaPribehu.Uzel } = {}
		local function stavUzlu(hotove: boolean, ted: boolean): string
			return if hotove then "hotove" elseif ted and otevreno then "ted" else "ceka"
		end
		if dungeon == Boj.KRAL and s.kralPadl then
			local korun = s.kral or 0
			for i = 1, Boj.KORUN do
				uzly[i] = { stav = stavUzlu(i <= korun, i == korun + 1), ikona = if i <= korun then "Koruna" else "KorunaNe", znovu = korun >= Boj.KORUN and i == Boj.KORUN }
			end
			ukazCestu("koruny", uzly)
		elseif dungeon == Boj.KRAL then
			for i = 1, Boj.KRAL - 1 do
				uzly[i] = { stav = stavUzlu(Boj.dohrany(i, s), false), druh = Boj.etapa(i * Boj.PATER).druh }
			end
			uzly[Boj.KRAL] = { stav = stavUzlu(false, true), ikona = "Koruna" }
			ukazCestu("kral", uzly)
		else
			local vyhrano = s.dungeony[dungeon] or 0
			for i = 1, Boj.PATER do
				local posledni = i == Boj.PATER
				uzly[i] = { stav = stavUzlu(i <= vyhrano, i == vyhrano + 1), cislo = if posledni then nil else i, ikona = if posledni then "Koruna" else nil, znovu = posledni and otevreno and vyhrano >= Boj.PATER }
			end
			ukazCestu("misto" .. dungeon, uzly)
		end
	end

	-- Bez areny: ruina na scene, vysvetleni misto rady. Do Build vede jen stary profil se stavbou v zasobe.
	local function kreslitRuinu(s: Stav)
		popisAreny.Text = if s.arenaZdarma then Texty.ARENA_POPIS else Texty.ARENA_RUINA_POPIS
		duvod.Text = if s.arenaZdarma then Texty.DUNGEON.zdarma else Texty.ARENA_RUINA
		duvod.TextColor3 = Styl.TEXT
		duvod.Size = UDim2.fromOffset(PRAVO_W, 32)
		nejlepsi.t.Visible = false
		bojovat.napis.Text = Texty.DUNGEON.zamceno
		Styl.zapnout(bojovat, false, Styl.ZELENA)
		Zivly.nastavPozadi(levyZivel, "Zeme")
		levyZivel.ImageColor3 = Styl.BILA
		for i = 1, Boj.TYM do
			moje[i].f.Visible, jeho[i].f.Visible = false, false
		end
		obsadit(-1, {})
		local hledac = s.tvorove[1]
		for _, tvor in s.tvorove do
			if tvor.level > hledac.level then
				hledac = tvor
			end
		end
		local faze = if hledac then Druhy.faze(hledac.level) else 1
		obsadit(1, if hledac then { { klic = `{hledac.id}:{hledac.druh}:{faze}`, druh = hledac.druh, faze = faze, vyska = 2.7 + faze * 0.3, polomer = NEJSIRSI } } else {})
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
		local otevreno = stoji and Boj.otevreny(dungeon, s, s.zony)
		local patro = Boj.dalsi(dungeon, s)
		local koruna = if dungeon == Boj.KRAL then Boj.koruna(s.kralPadl, s.kral or 0) else 0
		kreslitMista(s, dungeon)
		kreslitCestu(s, dungeon, otevreno)
		kreslitOdmenu(s, dungeon, patro, koruna)
		bezAreny.Visible, seznam.Visible = not stoji, stoji
		postavArenu.t.Visible = not stoji and s.arenaZdarma == true
		bojovat.t.Visible = not postavArenu.t.Visible
		hrana.Visible, pravyZivel.Visible, jehoNazev.Visible = stoji, stoji, stoji
		mujNazev.Visible = stoji and #s.tvorove > 0
		bezMazlicka.Visible = stoji and #s.tvorove == 0
		proti.Visible = otevreno
		zamek.Visible = stoji and not otevreno
		for _, dil in ruina do
			dil.Transparency = if stoji then 1 else 0
		end
		if not stoji then
			kreslitRuinu(s)
			return
		end

		-- Souperi
		local etapa = Boj.etapa(patro)
		local souperi = Boj.tymSoupere(patro, if koruna > 0 then koruna else nil)
		local svetlo = if otevreno then Styl.BILA else hex("6A6F80")
		levyZivel.ImageColor3, pravyZivel.ImageColor3 = svetlo, svetlo
		jehoNazev.Text = etapa.jmeno or Texty.DUNGEON.souper(Boj.DUNGEONY[dungeon].jmeno, etapa.patro)
		local druhHlavniho = Druhy.najit(souperi[#souperi].druh)
		if druhHlavniho then
			Zivly.nastavPozadi(pravyZivel, druhHlavniho.elementy[1])
		end
		local jehoRole: { Role } = {}
		for i, m in jeho do
			local o = souperi[i]
			local druh = if o then Druhy.najit(o.druh) else nil
			m.f.Visible = druh ~= nil
			if o and druh then
				local strazce = etapa.strazce and i == #souperi
				local faze = if strazce then math.max(3, Druhy.faze(o.level)) else Druhy.faze(o.level)
				m.f.Position = UDim2.fromOffset(W / 2 + odStredu(i, #souperi), 36)
				popsat(m, druh, o.level)
				local mira = if #souperi == 1 then SAM else 1
				jehoRole[i] = {
					klic = `{patro}:{koruna}:{i}`, druh = o.druh, faze = faze,
					vyska = if strazce then 4.6 else (2.9 + faze * 0.35) * mira,
					polomer = if strazce then NEJSIRSI_STRAZCE else NEJSIRSI * mira,
				}
			end
		end
		obsadit(-1, jehoRole)

		-- Rada mazlicku: napred tym, potom kdo ma sam nejlepsi sanci
		type Radek = { id: number, druh: Druhy.Druh, level: number, b: Boj.Bojovnik, sam: number, vpredu: number }
		local rada: { Radek } = {}
		local podleId: { [number]: Radek } = {}
		local casti = { `{patro}:{koruna}` }
		for _, tvor in s.tvorove do
			local druh = Druhy.najit(tvor.druh)
			if druh then
				local b = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink)
				local radek = { id = tvor.id, druh = druh, level = tvor.level, b = b, sam = Boj.odhad({ b }, souperi), vpredu = table.find(vpredu, tvor.id) or 99 }
				table.insert(rada, radek)
				podleId[tvor.id] = radek
				table.insert(casti, `{tvor.id}.{tvor.level}.{b.sila}.{b.maxZivoty}`)
			end
		end
		table.sort(rada, function(a: Radek, b: Radek): boolean
			if a.vpredu ~= b.vpredu then
				return a.vpredu < b.vpredu
			end
			return if a.sam ~= b.sam then a.sam > b.sam else a.id < b.id
		end)
		tym = Boj.platnyTym(tym, s.tvorove)
		local novy = table.concat(casti, "|")
		if novy ~= klicOdhadu then
			klicOdhadu = novy
			nejlepsiIds = Boj.nejlepsiTym(s.tvorove, souperi)
		end
		for id, k in karty do
			if not podleId[id] then
				k.b:Destroy()
				karty[id] = nil
			end
		end
		for i, radek in rada do
			local k = karty[radek.id] or novaKarta(radek.id, radek.druh)
			karty[radek.id] = k
			k.b.Position = UDim2.fromOffset(3 + (i - 1) * KROK + KARTA_W / 2, 3 + KARTA_H / 2)
			Obrazky.portretPozdeji(k.portret, radek.druh.id, Druhy.faze(radek.level))
			k.uroven.Text = Texty.panelUroven(radek.level)
			local kde = table.find(tym, radek.id)
			k.obtah.Color = if kde then Styl.VYBER else Styl.OKRAJ
			k.poradi.Visible = kde ~= nil
			k.cislo.Text = tostring(kde or "")
			local prevaha = bilance(radek.druh, souperi)
			k.vyhoda.Visible = prevaha ~= 0
			k.vyhoda.BackgroundColor3 = if prevaha > 0 then Styl.ZELENA else Styl.CERVENA
			k.slovo.Text = if prevaha > 0 then Texty.BOJ_VYHODA else Texty.BOJ_NEVYHODA
		end
		for i, f in volna do
			f.Visible = i > #rada
		end
		dalsiMazlicek.Visible = #rada > 0 and #rada < MIST_V_RADE
		dalsiMazlicek.Position = UDim2.fromOffset(3 + #rada * KROK + KARTA_W / 2, 3 + KARTA_H / 2)
		seznam.CanvasSize = UDim2.fromOffset(if #rada > MIST_V_RADE then 6 + #rada * KROK - (KROK - KARTA_W) else 0, 0)

		-- Muj tym na scene
		local bojovnici: { Boj.Bojovnik } = {}
		local role: { Role } = {}
		for i, m in moje do
			local radek = podleId[tym[i] or 0]
			m.f.Visible = radek ~= nil
			if radek then
				local faze = Druhy.faze(radek.level)
				bojovnici[i] = radek.b
				m.f.Position = UDim2.fromOffset(W / 2 - odStredu(i, #tym), 36)
				popsat(m, radek.druh, radek.level)
				local mira = if #tym == 1 then SAM else 1
				role[i] = {
					klic = `{radek.id}:{radek.druh.id}:{faze}:{mira}`, druh = radek.druh.id, faze = faze,
					vyska = (2.9 + faze * 0.35) * mira, polomer = NEJSIRSI * mira,
				}
			end
		end
		local prvni = podleId[tym[1] or 0]
		Zivly.nastavPozadi(levyZivel, if prvni then prvni.druh.elementy[1] else "Vzduch")
		obsadit(1, role)

		-- Nad Fight je duvod, proc to nejde, jinak sance podle hrubeho odhadu (Boj.odhad); s utoky z dojo je hrac
		-- o neco silnejsi. Dokud na arene pracuje stavbar, server v ni souboj nezacne.
		local hotova = not vArene or Stavenist.slouzi(s.arena :: any)
		local jde = otevreno and hotova and #tym > 0
		local odhad = Boj.odhad(bojovnici, souperi)
		duvod.Text = if not otevreno then (if dungeon == Boj.KRAL then Texty.DUNGEON.klice else Texty.DUNGEON.most(Boj.DUNGEONY[dungeon].jmeno))
			elseif not hotova then Texty.DUNGEON.staviSe
			elseif #tym == 0 then Texty.ZADNY_TVOR
			elseif odhad >= 0.1 then Texty.TYM.snadny
			elseif #tym < Boj.TYM and #rada > #tym then Texty.TYM.pridej
			elseif odhad >= -0.2 then Texty.TYM.tesny
			else Texty.TYM.tezky
		duvod.TextColor3 = if not jde then Styl.TEXT elseif odhad >= 0.1 then Styl.ZELENA elseif odhad >= -0.2 or duvod.Text == Texty.TYM.pridej then Styl.TEXT else Styl.CHYBI
		duvod.Size = UDim2.fromOffset(if jde then 104 else PRAVO_W, 32)
		nejlepsi.t.Visible = jde and table.concat(tym, ",") ~= table.concat(nejlepsiIds, ",")
		-- Dohrane misto opakuje posledniho soupere za mensi odmenu: tlacitko to rekne ("Fight again")
		local znovu = Boj.dohrany(dungeon, s) and (koruna == 0 or (s.kral or 0) >= Boj.KORUN)
		bojovat.napis.Text = if not otevreno then Texty.DUNGEON.zamceno
			elseif not hotova then Texty.STAVENISTE.stavi
			elseif znovu then Texty.DUNGEON.znovu
			else Texty.BOJOVAT
		Styl.zapnout(bojovat, jde, Styl.ZELENA)
	end

	for i, m in moje do
		prst(m.f :: GuiButton, function()
			if tym[i] and #tym > 1 then -- posledni v tymu zustava
				local novyTym = table.clone(tym)
				table.remove(novyTym, i)
				zmenit(novyTym)
			end
		end)
	end
	prst(nejlepsi.t, function()
		if #nejlepsiIds > 0 then
			tym = table.clone(nejlepsiIds)
			odZacatku()
			zmenit(tym)
			for i, id in tym do
				local k = karty[id]
				if k then
					Styl.poskocit(k.b, 0.85, (i - 1) * 0.08)
				end
			end
		end
	end, -1)
	prst(bojovat.t, function()
		local s = dejStav()
		if #tym > 0 and s and vybrany and bojovat.t.Active then
			bojuje = table.clone(tym)
			Sit.zprava("SoubojStart"):FireServer(tym, vybrany)
		end
	end, 1)
	for i, m in mista do
		prst(m.b, function()
			vybrany = i
			odZacatku()
			kreslit()
		end)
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
			odZacatku()
			kreslit()
		end
	end)

	-- Prvni dva na sebe stridave rvou, druhy se pritom prikrci. Ostatni stoji za nimi (i = 2, 3).
	local function postavit(h: Scenka.Herec, strana: number, i: number, od: number, t: number, rve: number, krci: number)
		local u = Scenka.pruzne((t - od) / 0.5)
		local poza = if t - od < 0.5 then Pohyb.nalada("radost", t)
			elseif rve >= 0 and rve < 0.85 then Pohyb.nalada("rev", rve)
			elseif krci >= 0.1 and krci < 0.75 then Pohyb.nalada("bolest", krci)
			else Pohyb.nalada("klid", t + strana + i * 1.7)
		local vypad = if rve >= 0 and rve < 0.85 then math.sin(rve / 0.85 * math.pi) * 0.5 else 0
		local couvne = if krci >= 0.1 and krci < 0.75 then math.sin((krci - 0.1) / 0.65 * math.pi) * 0.4 else 0
		-- Stoji presne nad svym stitkem; kdo je dal od kamery, toho perspektiva stahne ke stredu
		local z = (i - 1) * 0.8
		local x = odStredu(i, #obsazeni[strana]) / BODU_NA_STUD * (1 + z / DALKA) + (1 - u) * 9 - vypad + couvne
		local skok = math.sin(math.clamp((t - od) / 0.5, 0, 1) * math.pi) * 1.2
		Scenka.hrej(h, CFrame.new(strana * x, skok, z) * CFrame.Angles(0, strana * 0.85, 0), poza)
	end
	RunService.RenderStepped:Connect(function()
		if not okno.jeOtevrene() then
			return
		end
		local t = os.clock()
		dostavit()
		if bezAreny.Visible then
			-- Prochazi ruinu od kraje ke kraji, na koncich se rozhledne a zaraduje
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
	end)
	return kreslit
end

return OknoBoj
