--!strict
-- Okno Battle (25. 12., navrh art/navrh-ui/n_battle.png, dily client/Desky): vlevo karty mist (tri dungeony a kral,
-- docs/Dungeony), vpravo scena obou tymu. Pod ni rada mazlicku: klepnuti prida nebo vynda, bily okraj a cislo =
-- v tymu, slovo Strong nebo Weak pod kartou = jeho zivel proti souperum (stejne slovo jako na karte utoku).
-- Vpravo dole odmena a tlacitko Fight, na nem sance nebo duvod, proc to nejde. Klepnuti na mazlicka na scene ho vynda.
-- Tym plati, jak ho potvrdi server: atribut hrace Tym (Systems/Souboje).
-- Samotny souboj se ovlada kartami pres obrazovku (client/PruhSouboje) a hraje v arene (Controllers/Zapas).
-- Rozmery jsou v bodech navrhu 1600 x 900.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local CestaPribehu = require(script.Parent.Controllers.CestaPribehu)
local Desky = require(script.Parent.Desky)
local Gemy = require(script.Parent.Gemy)
local Obrazky = require(script.Parent.Obrazky)
local ObrazkyOken = require(script.Parent.ObrazkyOken)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Pruzina = require(script.Parent.Pruzina)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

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
type Karta = {
	d: Desky.Deska, id: number, portret: Frame, uroven: TextLabel, cislo: TextLabel, slovo: TextLabel,
	vyber: Pruzina.Pruzina, -- 0 = mala karta, 1 = velka karta v tymu
}
type KartaMista = { d: Desky.Deska, stav: TextLabel, znak: Frame, pruh: Desky.Pruh? }

-- Platno a svisly rozsah celeho okna i s nadpisem
local W, H = 1600, 900
local OKNO_X, OKNO_Y, OKNO_W, OKNO_H = 80, 70, 1440, 752
local OD, PO = 28, 843
local SIRE = 1500 -- sirka okna i s nadpisem a krizkem
local NEJVIC = 1.8
local X, Y = 112, 166 -- obsah
-- Scena obou tymu. Sikmy rez jde nahore z REZ_X o REZ_SIKMO doleva.
local SCENA_X, SCENA_W, SCENA_H, ZEM_Y = 464, 1024, 372, 235
local REZ_X, REZ_SIKMO = 560, 120
local UHEL_REZU = math.deg(math.atan(REZ_SIKMO / SCENA_H))
local ROH_SCENY, HRANA = 36, 4.5
-- 3D pohled je o kus vetsi nez scena, aby krajni mazlicci a jejich usi mohli precnivat
local POHLED_X, POHLED_Y = 60, 40
local BODU_NA_STUD, DALKA = 56, 20.9 -- kolik bodu ma stud v miste tlapek a jak daleko stoji kamera
local NEJSIRSI, NEJSIRSI_STRAZCE = 1.9, 2.4 -- polomer mazlicka ve studech
local SAM, PROSTREDNI = 1.15, 1.12 -- kdo stoji sam nebo uprostred trojice, je o kus vetsi
-- Rada mazlicku: mala karta, o kolik je vetsi karta v tymu, a vyrez, ve kterem se rada posouva
local KARTA_W, KARTA_H, VIC_W, VIC_H, MEZERA = 106, 126, 16, 22, 12
local RADA_X, RADA_Y, RADA_W, RADA_H = SCENA_X - 10, Y + 396, 662, 240
local MIST_V_RADE = 5
-- Pravy dolni sloupec
local PRAVO_X, PRAVO_W = SCENA_X + 668, 356

local hex = Color3.fromHex
local BILA, CERNA = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local BARVY = Desky.ZIVLY.Ohen
local BARVY_MIST = { hex("4FA634"), hex("D9609A"), hex("4AA3E0"), Desky.ZLATA }
local MOJE, MOJE_ZEM = Desky.ZIVLY.Voda.tlacitko, Desky.ZIVLY.Voda.spodek
local JEHO, JEHO_ZEM = BARVY.deska, BARVY.spodek
local VYHODA = hex("B9F27C")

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

-- Misto na scene pocitane od stredu. Prvni na rade stoji u stredu. Souperuv hlavni bojovnik nastupuje posledni,
-- ale v trojici stoji uprostred vpredu, aby byl hned videt.
local function misto(strana: number, i: number, n: number): number
	return if strana == -1 and n == 3 and i > 1 then 5 - i else i
end
-- Kolik bodu od stredu sceny a kolik studu dozadu
local function odStredu(kde: number, n: number): number
	return 270 - (n - 1) * 65 + (kde - 1) * (if n == 3 then 135 else 150)
end
local function dozadu(kde: number, n: number): number
	return if n < 3 then (kde - 1) * 0.8 elseif kde == 2 then -1 else 1.5
end
local function mira(kde: number, n: number): number
	return if n == 1 then SAM elseif n == 3 and kde == 2 then PROSTREDNI else 1
end

function OknoBoj.postavit(dejStav: () -> Stav?, stavetArenu: () -> ()): () -> ()
	ctiStav = dejStav
	local kreslit: () -> ()
	local odZacatku: () -> ()
	local nakresleno = false -- okno je otevrene a uz jednou vykreslene
	local p: Desky.Platno
	local okno = Okna.vlastni("Souboj", "Battle", function(gui: ScreenGui): (Frame, (number, number) -> ())
		p = Desky.platno(gui, "BattleWindow", W, H)
		p.f.AnchorPoint = Vector2.new(0.5, 0.5)
		Desky.obarvitObrysy(p, BARVY.obrys)
		return p.f, function(sirka: number, vyska: number)
			local m = math.clamp(math.min((sirka - 8) / SIRE, (vyska - 4) / (PO - OD)), 0.2, NEJVIC)
			p.f.Position = UDim2.fromOffset(sirka / 2, vyska / 2 + (H - OD - PO) / 2 * m)
			if math.abs(m - p.m) > 0.0005 then
				Desky.meritko(p, m)
				if nakresleno then
					kreslit()
				end
			end
		end
	end)
	local f = p.f

	local function klik(d: Desky.Deska, akce: () -> (), najeti: ((nad: boolean) -> ())?)
		Desky.klik(p, d, function()
			if okno.jeOtevrene() then -- behem zavirani uz klepnuti neplati
				akce()
			end
		end, najeti)
	end
	-- Obrazek mazlicka na desce: stred a strana v podilech desky, pod mysi povyroste
	local function portret(d: Desky.Deska, kx: number, ky: number, ks: number): (Frame, (nad: boolean) -> ())
		local r = Desky.ram(d.lic, "Portrait", 0, 0, 1, 1)
		r.ZIndex = 5
		local function umistit(k: number)
			local s = ks * d.w * k
			Desky.dat(r, kx * d.w - s / 2, ky * d.h - s / 2, s, s)
		end
		umistit(1)
		local pruzina = Pruzina.nova(1, umistit)
		return r, function(nad: boolean)
			pruzina.k(if nad then 1.1 else 1, 30, 0.5)
		end
	end

	-- Okno, nadpis, krizek
	Desky.deska(p, f, "Window", OKNO_X, OKNO_Y, OKNO_W, OKNO_H, BARVY.okno, 44, 14, 0.18, 5).t.Active = true -- klepnuti do okna ho nezavre
	local nadpis = Desky.deska(p, f, "Header", OKNO_X - 22, OKNO_Y - 36, 330, 86, BARVY.tlacitko, 24, 10)
	Desky.ikona(nadpis.lic, "Souboj", 16, 7, 70)
	Desky.napis(p, nadpis.lic, "Title", 96, 2, 224, 86, 54, Enum.TextXAlignment.Left).Text = string.upper(Texty.SOUBOJ)
	local krizek = Desky.deska(p, f, "Close", OKNO_X + OKNO_W - 62, OKNO_Y - 26, 84, 76, Desky.CERVENA, 18, 10)
	Desky.napis(p, krizek.lic, "Cross", 0, 0, 84, 76, 42).Text = "X"
	klik(krizek, okno.zavrit)

	-- V hlavicce porazeni strazci a kral, po vyhre nad kralem i koruny z odvet
	local postup = Desky.ram(f, "Bosses", 700, 84, 470, 54)
	postup.ZIndex = 6
	local postupText = Desky.drobny(p, postup, "Text", 0, 0, 320, 54, 26, Enum.TextXAlignment.Right)
	local postupPruh = Desky.pruh(postup, 340, 20, 130, Boj.KRAL)
	local koruny = Desky.ram(f, "Crowns", 1186, 76, 150, 68)
	koruny.ZIndex = 6
	Desky.jamka(p, koruny, "Well", 20, 10, 130, 50, BARVY.jamka, 12)
	Desky.ikona(koruny, "Koruna", 0, 0, 68)
	local korunyText = Desky.napis(p, koruny, "Value", 64, 10, 76, 50, 28)
	local nejlepsi = Desky.deska(p, f, "BestTeam", 410, 80, 220, 62, BARVY.tlacitko, 18, 8)
	Desky.napis(p, nejlepsi.lic, "Label", 8, 0, 204, 62, 32).Text = string.upper(Texty.TYM.nejlepsi)

	-- Vlevo mista: tri dungeony a velky kral
	local mista: { KartaMista } = {}
	local portretyMist: { Frame } = {}
	for i in Boj.DUNGEONY do
		local kral = i == Boj.KRAL
		local d = Desky.deska(p, f, "Place_" .. i, X, Y + (i - 1) * 132, 310, if kral then 232 else 108, BARVY_MIST[i], 24, 10, if kral then 0.55 else nil)
		local obrazek, najeti = portret(d, if kral then 0.5 else 0.18, if kral then 0.37 else 0.39, if kral then 0.95 else 0.53)
		portretyMist[i] = obrazek
		if kral then
			Desky.napis(p, d.lic, "Title", 8, 142, 294, 46, 42).Text = string.upper(Texty.DUNGEON.kral)
			mista[i] = {
				d = d, stav = Desky.drobny(p, d.lic, "Progress", 8, 186, 294, 36, 26, Enum.TextXAlignment.Center),
				znak = Desky.ikona(d.lic, "Zamek", 246, 12, 50), pruh = nil,
			}
		else
			Desky.napis(p, d.lic, "Title", 122, 8, 180, 44, 31, Enum.TextXAlignment.Left).Text = string.upper(Boj.DUNGEONY[i].jmeno)
			mista[i] = {
				d = d, stav = Desky.drobny(p, d.lic, "Progress", 162, 50, 142, 34, 24),
				znak = Desky.ikona(d.lic, "Fajfka", 122, 50, 36), pruh = Desky.pruh(d.lic, 122, 88, 172, Boj.PATER),
			}
		end
		klik(d, function()
			if vybrany ~= i then
				vybrany = i
				odZacatku()
				kreslit()
			end
		end, najeti)
	end

	-- Scena: vlevo modra polovina, vpravo pres ni cervena, mezi nimi sikmy rez
	local scena = Desky.deska(p, f, "Stage", SCENA_X, Y, SCENA_W, SCENA_H, MOJE, ROH_SCENY, 12, 0.3)
	local zem = Desky.dvoubarevna(p, scena, ZEM_Y / SCENA_H)
	local linka = scena.lic:FindFirstChild("Line")
	if linka and linka:IsA("Frame") then
		linka.Visible = false
	end
	type Pulka = { f: ImageLabel, barva: Color3 }
	local pulky: { Pulka } = {}
	-- Prvek ma stred presne na rezu, takze prechod s jedinou ostrou hranou uprostred ho podel rezu usekne
	local function pulka(y: number, h: number, okraj: number, barva: Color3, rohova: boolean)
		local stred = REZ_X - REZ_SIKMO * (y + h / 2) / SCENA_H
		local sirka = 2 * (SCENA_W - okraj - stred)
		local o = Instance.new("ImageLabel")
		o.Name = "RivalHalf"
		o.BorderSizePixel = 0
		o.ZIndex = 5
		if rohova and ObrazkyOken.DESKA ~= "" then
			o.BackgroundTransparency = 1
			o.Image = ObrazkyOken.DESKA
			o.ScaleType = Enum.ScaleType.Slice
			o.SliceCenter = ObrazkyOken.STRED
			table.insert(p.mery, function()
				o.SliceScale = math.max(0.01, (ROH_SCENY - okraj * 0.586) * p.m / ObrazkyOken.REZ)
			end)
		end
		o.Parent = scena.lic
		Desky.dat(o, SCENA_W - okraj - sirka, y, sirka, h)
		local rez = Instance.new("UIGradient")
		rez.Rotation = UHEL_REZU
		rez.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.499, 1), NumberSequenceKeypoint.new(0.501, 0), NumberSequenceKeypoint.new(1, 0),
		})
		rez.Parent = o
		table.insert(pulky, { f = o, barva = barva })
	end
	pulka(HRANA, ZEM_Y - HRANA, 0, JEHO:Lerp(CERNA, 0.16), false)
	pulka(ZEM_Y, SCENA_H - ZEM_Y, 0, JEHO_ZEM:Lerp(CERNA, 0.16), true)
	pulka(HRANA, ZEM_Y - HRANA + 2, HRANA, JEHO, false)
	pulka(ZEM_Y, SCENA_H - ZEM_Y - HRANA, HRANA, JEHO_ZEM, true)
	local hrana = Desky.ram(scena.lic, "Cut", REZ_X - REZ_SIKMO / 2, SCENA_H / 2, 12, SCENA_H + 14, BARVY.obrys)
	hrana.AnchorPoint = Vector2.new(0.5, 0.5)
	hrana.Rotation = UHEL_REZU
	hrana.ZIndex = 6
	local pohled, kamera = Scenka.pohled(scena.lic, 20.4)
	pohled.ZIndex = 7
	Desky.dat(pohled, -POHLED_X, -POHLED_Y, SCENA_W + 2 * POHLED_X, SCENA_H + POHLED_Y)
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 6.8, -20), Vector3.new(0, 2.55, 0))
	local mujNazev = Desky.napis(p, scena.lic, "MyTeam", 26, 14, 400, 50, 36, Enum.TextXAlignment.Left)
	mujNazev.ZIndex = 8
	mujNazev.Text = string.upper(Texty.TYM.muj)
	local jehoNazev = Desky.napis(p, scena.lic, "RivalTeam", SCENA_W - 446, 14, 420, 50, 36, Enum.TextXAlignment.Right)
	jehoNazev.ZIndex = 8
	local bezMazlicka = Desky.ikona(scena.lic, "Hnizdo", 162, 110, 160)
	bezMazlicka.ZIndex = 8

	-- Muj mazlicek na scene je tlacitko pres celou postavu, pod souperem je jeho zivel a uroven
	local moje: { TextButton } = {}
	type Stitek = { f: Frame, znaky: { Frame }, uroven: TextLabel }
	local jeho: { Stitek } = {}
	for i = 1, Boj.TYM do
		local b = Instance.new("TextButton")
		b.Name = "Mine_" .. i
		b.BackgroundTransparency = 1
		b.Text = ""
		b.AutoButtonColor = false
		b.ZIndex = 9
		b.Parent = scena.lic
		moje[i] = b
		local r = Desky.ram(scena.lic, "Rival_" .. i, 0, 0, 150, 36)
		r.ZIndex = 8
		jeho[i] = { f = r, znaky = { Desky.ikona(r, "Ohen", 0, 0, 36), Desky.ikona(r, "Ohen", 0, 0, 36) }, uroven = Desky.napis(p, r, "Level", 0, 0, 90, 36, 28, Enum.TextXAlignment.Left) }
	end

	-- VS lezi na rezu, u zamceneho mista je na jeho miste zamek
	local proti = Desky.deska(p, f, "Versus", SCENA_X + 440, Y + 120, 120, 96, Desky.ZLATA, 24, 10, 0.55)
	local protiText = Desky.napis(p, proti.lic, "Label", 0, 0, 120, 96, 60)
	protiText.Text = Texty.BOJ_PROTI
	local zamek = Desky.ikona(proti.lic, "Zamek", 22, 10, 76)

	-- Rada mazlicku: vodorovny posuvnik, uvnitr obsah v bodech navrhu
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "Fighters"
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarImageColor3 = BARVY.tlacitko
	seznam.ScrollingDirection = Enum.ScrollingDirection.X
	seznam.CanvasSize = UDim2.new()
	seznam.ZIndex = 6
	seznam.Parent = f
	Desky.dat(seznam, RADA_X, RADA_Y, RADA_W, RADA_H)
	local obsah = Desky.ram(seznam, "Row", 0, 0, RADA_W, RADA_H)
	local sirkaRady = 0
	local function zmeritRadu()
		obsah.Size = UDim2.fromOffset(RADA_W * p.m, RADA_H * p.m)
		seznam.CanvasSize = UDim2.fromOffset(if sirkaRady > RADA_W then sirkaRady * p.m else 0, 0)
		seznam.ScrollBarThickness = math.max(4, math.round(8 * p.m))
	end
	table.insert(p.mery, zmeritRadu)
	local volna: { Frame } = {}
	for i = 1, MIST_V_RADE do
		volna[i] = Desky.jamka(p, obsah, "Free_" .. i, 0, 0, KARTA_W, KARTA_H + 10, BARVY.jamka, 20).f
	end
	-- Hnizdo v prvnim volnem poli: sem patri dalsi vylihnuty mazlicek
	local dalsiMazlicek = Desky.ikona(obsah, "Hnizdo", 0, 0, 72)

	-- Arena jeste nestoji: na scene je zarostla ruina, kterou prohledava hracuv mazlicek, misto rady vysvetleni
	local bezAreny = Desky.jamka(p, f, "NoArena", SCENA_X, Y + 410, 640, 196, BARVY.jamka, 22).f
	Desky.ikona(bezAreny, "Arena", 14, 30, 136)
	local popisAreny = Desky.drobny(p, bezAreny, "Info", 168, 10, 456, 176, 28, nil, 4)
	local ruina: { Part } = {}
	local KUSY = {
		{ -6.4, 0.7, 2.4, 2.4, 1.4, 1.6, 12, "8F99AE" }, { -4.7, 0.4, 0.4, 1.4, 0.8, 1.2, -20, "A5AEC0" }, { -7.2, 1.6, 3.4, 1.4, 3.2, 1.4, 6, "838DA3" },
		{ 6.1, 0.6, 1.8, 2.6, 1.2, 1.8, -14, "8F99AE" }, { 7.5, 1.8, 3.2, 1.5, 3.6, 1.5, -5, "A5AEC0" }, { 4.5, 0.35, -0.6, 1.1, 0.7, 1, 30, "838DA3" },
		{ -2.9, 0.5, 4.4, 2.2, 1, 1.6, 8, "5FB548" }, { 2.7, 0.6, 4.8, 2.6, 1.2, 1.8, -10, "4C9E3C" }, { -6.3, 1.6, 2.4, 1.5, 0.5, 1.2, 12, "5FB548" }, { 5.9, 1.4, 1.8, 1.8, 0.5, 1.4, -14, "6CC453" },
	}
	for i, k in KUSY do
		local dil = Scenka.kvadr(pohled, "Rubble", k[1], k[2], k[3], k[4], k[5], k[6], hex(k[8]))
		dil.CFrame *= CFrame.Angles(0, math.rad(k[7]), if i % 3 == 0 then 0.12 else 0)
		table.insert(ruina, dil)
	end

	-- Vpravo dole odmena a hlavni tlacitko
	Desky.jamka(p, f, "Reward", PRAVO_X, Y + 410, PRAVO_W, 62, BARVY.jamka, 16)
	Desky.drobny(p, f, "Win", PRAVO_X + 18, Y + 410, 52, 62, 26).Text = Texty.DUNGEON.odmena
	local veci = Desky.ram(f, "Items", PRAVO_X + 70, Y + 410, PRAVO_W - 74, 62)
	veci.ZIndex = 6
	local zlatoZnak, zlatoText = Desky.ikona(veci, "Zlato", 0, 0, 44), Desky.napis(p, veci, "Gold", 0, 0, 80, 62, 29, Enum.TextXAlignment.Left)
	local gemyZnak, gemyText = Desky.ikona(veci, "Gemy", 0, 0, 42), Desky.napis(p, veci, "Gems", 0, 0, 40, 62, 29, Enum.TextXAlignment.Left)
	local vejce, klic = Desky.ram(veci, "Egg", 0, 0, 40, 40), Desky.ram(veci, "BossKey", 0, 0, 36, 36)
	local koruna1 = Desky.ikona(veci, "Koruna", 0, 0, 44)
	local bojovat = Desky.deska(p, f, "Fight", PRAVO_X, Y + 490, PRAVO_W, 116, Desky.ZLATA, 28, 18, 0.55)
	local bojovatText = Desky.napis(p, bojovat.lic, "Label", 16, 6, PRAVO_W - 32, 68, 62)
	local duvod = Desky.drobny(p, bojovat.lic, "Hint", 12, 73, PRAVO_W - 24, 34, 27, Enum.TextXAlignment.Center)
	local coUdela = "" -- "boj", "stavet", jinak tlacitko jen uhne

	-- Vybrany tym. Klepnuti se ukaze hned, server ho potvrdi atributem Tym.
	local tym: { number } = {}
	local vpredu: { number } = {} -- tym pri otevreni okna: jeho karty stoji v rade prvni a klepnutim neskacou
	local zmenaOd = -10
	local karty: { [number]: Karta } = {}
	local volneKarty: { Karta } = {}
	local poradi: { number } = {} -- id mazlicku, jak jdou v rade za sebou
	local klicOdhadu = ""
	local nejlepsiIds: { number } = {}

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
	local function zmenit(novy: { number })
		tym = novy
		zmenaOd = os.clock()
		Sit.zprava("Tym"):FireServer(novy)
		kreslit()
		task.delay(1, potvrdit)
	end
	function odZacatku()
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
		local podoba = r.druh .. r.faze
		if not pomery[podoba] then
			local zkus = Scenka.tvor(pohled, r.druh, r.faze, r.vyska)
			if not zkus then
				return nil
			end
			pomery[podoba] = zkus.polomer / zkus.vyska
			if zkus.polomer <= r.polomer then
				return zkus
			end
			zkus.model:Destroy()
		end
		return Scenka.tvor(pohled, r.druh, r.faze, math.min(r.vyska, r.polomer / pomery[podoba]))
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

	-- Karty vedle sebe. Karta v tymu je vetsi a roste od spodni hrany, sousedi se plynule odsunou.
	local function rozlozit()
		local x = 10
		for _, id in poradi do
			local k = karty[id]
			if k then
				local v = k.vyber.hodnota
				local w, h, y = KARTA_W + VIC_W * v, KARTA_H + VIC_H * v, 52 - VIC_H * v
				local d = k.d
				if d.w ~= w then
					Desky.velikost(d, x, y, w, h)
					local plocha = d.hit
					if plocha then
						plocha.Size = UDim2.fromOffset(math.max(w * p.m, 44), math.max((h + d.hloubka) * p.m, 44))
					end
				else
					Desky.dat(d.t, x, y, w, h)
				end
				Desky.dat(k.slovo, x + w / 2 - 62, 195, 124, 34)
				x += w + MEZERA
			end
		end
		for i, pole in volna do
			pole.Visible = i > #poradi
			if pole.Visible then
				Desky.dat(pole, x, 52, KARTA_W, KARTA_H + 10)
				if i == #poradi + 1 then
					Desky.dat(dalsiMazlicek, x + (KARTA_W - 72) / 2, 84, 72, 72)
				end
				x += KARTA_W + MEZERA
			end
		end
		dalsiMazlicek.Visible = #poradi > 0 and #poradi < MIST_V_RADE
		if sirkaRady ~= x then
			sirkaRady = x
			zmeritRadu()
		end
	end

	-- Klepnuti na kartu v rade: vynda, prida, nebo v plnem tymu vystrida posledniho
	local function klepnout(k: Karta)
		local novyTym = table.clone(tym)
		local kde = table.find(novyTym, k.id)
		if kde then
			if #novyTym == 1 then
				Desky.cuknout(k.d) -- posledni v tymu zustava
				return
			end
			table.remove(novyTym, kde)
		elseif #novyTym >= Boj.TYM then
			novyTym[Boj.TYM] = k.id
		else
			table.insert(novyTym, k.id)
		end
		zmenit(novyTym)
	end
	local function novaKarta(): Karta
		local d = Desky.deska(p, obsah, "Fighter", 0, 52, KARTA_W, KARTA_H, CERNA, 20, 10)
		local obrazek, najeti = portret(d, 0.5, 0.43, 1.42)
		local k: Karta = {
			d = d, id = 0, portret = obrazek,
			uroven = Desky.napis(p, d.lic, "Level", 4, KARTA_H - 40, KARTA_W - 8, 34, 28),
			cislo = Desky.napis(p, d.lic, "Order", 8, 2, 40, 38, 34, Enum.TextXAlignment.Left),
			slovo = Desky.napis(p, obsah, "Edge", 0, 195, 124, 34, 27),
			vyber = Pruzina.nova(0, function(_: number)
				rozlozit()
			end),
		}
		klik(d, function()
			klepnout(k)
		end, najeti)
		return k
	end

	local function kreslitOdmenu(s: Stav, dungeon: number, patro: number, koruna: number)
		local etapa = Boj.etapa(patro)
		local poprve = not Boj.dohrany(dungeon, s)
		local odveta = if koruna > 0 and (s.kral or 0) < Boj.KORUN then Boj.odveta(koruna) else nil
		local zlato = if odveta then odveta.zlato else Boj.odmena(patro, poprve)
		local gemy = Gemy.kolik(if odveta then odveta.gemy elseif poprve then Boj.gemy(patro) else 0)
		local x = 0
		local function vedle(prvek: GuiObject, videt: boolean, w: number, h: number, mezera: number)
			prvek.Visible = videt
			if videt then
				Desky.dat(prvek, x, (62 - h) / 2, w, h)
				x += w + mezera
			end
		end
		zlatoText.Text, gemyText.Text = Styl.sCarkami(zlato), tostring(gemy)
		vedle(zlatoZnak, true, 44, 44, 4)
		vedle(zlatoText, true, Desky.sirka(zlatoText.Text, 29) + 6, 58, 6)
		vedle(gemyZnak, gemy > 0, 42, 42, 4)
		vedle(gemyText, gemy > 0, Desky.sirka(gemyText.Text, 29) + 6, 58, 6)
		local strazce = odveta == nil and poprve and etapa.strazce
		vedle(vejce, strazce, 40, 40, 4)
		vedle(klic, strazce and not etapa.kral, 36, 36, 0)
		vedle(koruna1, odveta ~= nil, 44, 44, 0)
		if vejce.Visible then
			Obrazky.portret(vejce, etapa.druh, true)
		end
		-- Klic se kresli v px, proto znovu i po zmene velikosti okna
		local podoba = `{dungeon}:{p.m}`
		if klic.Visible and klic:GetAttribute("Podoba") ~= podoba then
			klic:SetAttribute("Podoba", podoba)
			klic:ClearAllChildren()
			CestaPribehu.klic(klic, UDim2.fromScale(0.5, 0.5), math.round(36 * p.m), CestaPribehu.BARVY[dungeon], true)
		end
	end

	-- Karty mist vlevo a pocet porazenych bossu v hlavicce
	local function kreslitMista(s: Stav, dungeon: number)
		local klicu, korun = Boj.klicu(s.dungeony), s.kral or 0
		for i, m in mista do
			local kral = i == Boj.KRAL
			local otevreno = Boj.otevreny(i, s, s.zony) and (s.arena ~= nil or Arena.MODELY[i] ~= "Arena")
			local hotovo = s.dungeony[i] or 0
			Desky.podoba(m.d, if otevreno then BARVY_MIST[i] else BARVY_MIST[i]:Lerp(Desky.VYPNUTA, 0.75), i == dungeon)
			local etapa = Boj.etapa(if kral then Boj.POCET_PATER else i * Boj.PATER)
			Obrazky.portretPozdeji(portretyMist[i], etapa.druh, math.max(3, Druhy.faze(etapa.level)))
			if kral then
				m.znak.Visible = not otevreno
				m.stav.Text = if s.kralPadl then Texty.DUNGEON.korun(korun, Boj.KORUN) else Texty.DUNGEON.klicu(klicu, Boj.KRAL - 1)
				m.stav.TextColor3 = if otevreno then BARVY.obrys else BILA
			else
				local cely = hotovo >= Boj.PATER
				Obrazky.nastav(m.znak, if not otevreno then "Zamek" elseif cely then "Fajfka" else "Souboj")
				m.stav.Text = if not otevreno then Texty.DUNGEON.zamceno
					elseif cely then Texty.DUNGEON.hotovo
					else Texty.DUNGEON.patro(hotovo + 1)
				local pruh = m.pruh
				if pruh then
					pruh.f.Visible = otevreno and not cely
					pruh.nastavit(Boj.PATER, hotovo, BARVY.obrys)
				end
			end
		end
		local porazenych = klicu + (if s.kralPadl then 1 else 0)
		postupText.Text = Texty.DUNGEON.bosu(porazenych, Boj.KRAL)
		postupPruh.nastavit(Boj.KRAL, porazenych, BARVY.obrys)
		koruny.Visible = s.kralPadl
		korunyText.Text = tostring(korun)
		Desky.dat(postup, if s.kralPadl then 700 else 920, 84, 470, 54)
	end

	-- Hlavni tlacitko: zlate, jen kdyz ted neco udela
	local function kreslitTlacitko(co: string, popis: string, proc: string)
		coUdela = co
		Desky.podoba(bojovat, if co ~= "" then Desky.ZLATA else Desky.VYPNUTA)
		bojovatText.Text = string.upper(popis)
		duvod.Text = proc
		duvod.TextColor3 = if co ~= "" then BARVY.obrys else BILA
	end

	-- Bez areny: ruina na scene, vysvetleni misto rady. Do Build vede jen stary profil se stavbou v zasobe.
	local function kreslitRuinu(s: Stav)
		local zdarma = s.arenaZdarma == true
		popisAreny.Text = if zdarma then Texty.ARENA_POPIS else Texty.ARENA_RUINA_POPIS
		kreslitTlacitko(if zdarma then "stavet" else "", if zdarma then Texty.STAVET_ARENU else Texty.DUNGEON.zamceno, if zdarma then Texty.DUNGEON.zdarma else Texty.ARENA_RUINA)
		nejlepsi.t.Visible = false
		Desky.podoba(scena, Desky.ZIVLY.Zeme.deska)
		zem(Desky.ZIVLY.Zeme.spodek)
		for i = 1, Boj.TYM do
			moje[i].Visible, jeho[i].f.Visible = false, false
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
		nakresleno = true
		local dungeon = vybrany or vychozi(s)
		vybrany = dungeon
		local vArene = Arena.MODELY[dungeon] == "Arena"
		local stoji = s.arena ~= nil or not vArene
		local otevreno = stoji and Boj.otevreny(dungeon, s, s.zony)
		local patro = Boj.dalsi(dungeon, s)
		local koruna = if dungeon == Boj.KRAL then Boj.koruna(s.kralPadl, s.kral or 0) else 0
		kreslitMista(s, dungeon)
		kreslitOdmenu(s, dungeon, patro, koruna)
		bezAreny.Visible, seznam.Visible = not stoji, stoji
		hrana.Visible, jehoNazev.Visible, proti.t.Visible = stoji, stoji, stoji
		mujNazev.Visible = stoji and #s.tvorove > 0
		bezMazlicka.Visible = stoji and #s.tvorove == 0
		Desky.podoba(proti, if otevreno then Desky.ZLATA else Desky.VYPNUTA)
		protiText.Visible, zamek.Visible = otevreno, not otevreno
		-- Zamcene misto ma ztmavenou scenu
		local function svetlo(barva: Color3): Color3
			return if otevreno then barva else barva:Lerp(BARVY.obrys, 0.5)
		end
		for _, o in pulky do
			o.f.Visible = stoji
			o.f.ImageColor3, o.f.BackgroundColor3 = svetlo(o.barva), svetlo(o.barva)
		end
		for _, dil in ruina do
			dil.Transparency = if stoji then 1 else 0
		end
		if not stoji then
			kreslitRuinu(s)
			return
		end
		Desky.podoba(scena, svetlo(MOJE))
		zem(svetlo(MOJE_ZEM))

		-- Souperi
		local etapa = Boj.etapa(patro)
		local souperi = Boj.tymSoupere(patro, if koruna > 0 then koruna else nil)
		jehoNazev.Text = string.upper(etapa.jmeno or Texty.DUNGEON.souper(Boj.DUNGEONY[dungeon].jmeno, etapa.patro))
		local jehoRole: { Role } = {}
		for i, m in jeho do
			local o = souperi[i]
			local druh = if o then Druhy.najit(o.druh) else nil
			m.f.Visible = druh ~= nil
			if o and druh then
				local strazce = etapa.strazce and i == #souperi
				local faze = if strazce then math.max(3, Druhy.faze(o.level)) else Druhy.faze(o.level)
				local kde = misto(-1, i, #souperi)
				local velikost = mira(kde, #souperi)
				m.uroven.Text = string.upper(Texty.panelUroven(o.level))
				local text = Desky.sirka(m.uroven.Text, 28) + 6
				local sirka = #druh.elementy * 38 + 2 + text
				Desky.dat(m.f, SCENA_W / 2 + odStredu(kde, #souperi) - sirka / 2, 330, sirka, 36)
				for k, znak in m.znaky do
					local zivel = druh.elementy[k]
					znak.Visible = zivel ~= nil
					if zivel then
						Obrazky.nastav(znak, zivel)
						Desky.dat(znak, (k - 1) * 38, 0, 36, 36)
					end
				end
				Desky.dat(m.uroven, sirka - text, 2, text, 36)
				jehoRole[i] = {
					klic = `{patro}:{koruna}:{i}`, druh = o.druh, faze = faze,
					vyska = if strazce then 4.6 else (2.9 + faze * 0.35) * velikost,
					polomer = if strazce then NEJSIRSI_STRAZCE else NEJSIRSI * velikost,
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
		poradi = {}
		for i, radek in rada do
			poradi[i] = radek.id
		end
		for id, k in karty do
			if not podleId[id] then
				k.d.t.Visible, k.slovo.Visible = false, false
				karty[id] = nil
				table.insert(volneKarty, k)
			end
		end
		for _, radek in rada do
			local kde = table.find(tym, radek.id)
			local cil = if kde then 1 else 0
			local k = karty[radek.id]
			if not k then
				local nova = table.remove(volneKarty) or novaKarta()
				nova.id = radek.id
				nova.d.t.Visible = true
				karty[radek.id] = nova
				nova.vyber.skoc(cil)
				k = nova
			end
			k.vyber.k(cil, 34, 0.55)
			Desky.podoba(k.d, Desky.DLAZDICE_ZIVLU[radek.druh.elementy[1]] or Desky.VYPNUTA, kde ~= nil)
			Obrazky.portretPozdeji(k.portret, radek.druh.id, Druhy.faze(radek.level))
			k.uroven.Text = string.upper(Texty.panelUroven(radek.level))
			k.cislo.Text = tostring(kde or "")
			local prevaha = bilance(radek.druh, souperi)
			k.slovo.Visible = prevaha ~= 0
			k.slovo.Text = string.upper(if prevaha > 0 then Texty.BOJ_VYHODA else Texty.BOJ_NEVYHODA)
			k.slovo.TextColor3 = if prevaha > 0 then VYHODA else Desky.CHYBI
		end
		rozlozit()

		-- Muj tym na scene
		local bojovnici: { Boj.Bojovnik } = {}
		local role: { Role } = {}
		for i, b in moje do
			local radek = podleId[tym[i] or 0]
			b.Visible = radek ~= nil
			if radek then
				local faze = Druhy.faze(radek.level)
				local velikost = mira(i, #tym)
				bojovnici[i] = radek.b
				Desky.dat(b, SCENA_W / 2 - odStredu(i, #tym) - 70, 90, 140, 250)
				role[i] = {
					klic = `{radek.id}:{radek.druh.id}:{faze}:{velikost}`, druh = radek.druh.id, faze = faze,
					vyska = (2.9 + faze * 0.35) * velikost, polomer = NEJSIRSI * velikost,
				}
			end
		end
		obsadit(1, role)

		-- Na tlacitku Fight je duvod, proc to nejde, jinak sance podle hrubeho odhadu (Boj.odhad); s utoky z dojo je
		-- hrac o neco silnejsi. Dokud na arene pracuje stavbar, server v ni souboj nezacne.
		local hotova = not vArene or Stavenist.slouzi(s.arena :: any)
		local jde = otevreno and hotova and #tym > 0
		local odhad = Boj.odhad(bojovnici, souperi)
		local proc = if not otevreno then (if dungeon == Boj.KRAL then Texty.DUNGEON.klice else Texty.DUNGEON.most(Boj.DUNGEONY[dungeon].jmeno))
			elseif not hotova then Texty.DUNGEON.staviSe
			elseif #tym == 0 then Texty.ZADNY_TVOR
			elseif odhad >= 0.1 then Texty.TYM.snadny
			elseif #tym < Boj.TYM and #rada > #tym then Texty.TYM.pridej
			elseif odhad >= -0.2 then Texty.TYM.tesny
			else Texty.TYM.tezky
		-- Dohrane misto opakuje posledniho soupere za mensi odmenu: tlacitko to rekne ("Fight again")
		local znovu = Boj.dohrany(dungeon, s) and (koruna == 0 or (s.kral or 0) >= Boj.KORUN)
		kreslitTlacitko(if jde then "boj" else "", if not otevreno then Texty.DUNGEON.zamceno
			elseif not hotova then Texty.STAVENISTE.stavi
			elseif znovu then Texty.DUNGEON.znovu
			else Texty.DUNGEON.boj, proc)
		nejlepsi.t.Visible = jde and table.concat(tym, ",") ~= table.concat(nejlepsiIds, ",")
		if not nejlepsi.t.Visible and nejlepsi.hit and GuiService.SelectedObject == nejlepsi.hit then
			GuiService.SelectedObject = bojovat.hit -- vyber ovladace nezustane na schovanem tlacitku
		end
	end
	hrac:GetAttributeChangedSignal("Tym"):Connect(potvrdit)

	for i, b in moje do
		b.Activated:Connect(function()
			if okno.jeOtevrene() and tym[i] and #tym > 1 then -- posledni v tymu zustava
				local novyTym = table.clone(tym)
				table.remove(novyTym, i)
				zmenit(novyTym)
			end
		end)
	end
	klik(nejlepsi, function()
		if #nejlepsiIds > 0 then
			tym = table.clone(nejlepsiIds)
			odZacatku()
			zmenit(tym)
		end
	end)
	klik(bojovat, function()
		if coUdela == "stavet" then
			stavetArenu()
		elseif coUdela == "boj" and #tym > 0 and vybrany then
			bojuje = table.clone(tym)
			Sit.zprava("SoubojStart"):FireServer(tym, vybrany)
		else
			Desky.cuknout(bojovat) -- duvod stoji na tlacitku
		end
	end)

	Desky.meritko(p, 1) -- vsechno ma rozmer uz pred prvnim otevrenim
	prepnoutHned = function()
		local s = dejStav()
		if s and okno.jeOtevrene() then
			vybrany = vychozi(s)
			kreslit()
		end
	end

	okno.poZmene(function(otevrene: boolean)
		nakresleno = false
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
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = bojovat.hit
			end
		end
	end)

	-- Prvni dva na sebe stridave rvou, druhy se pritom prikrci. Ostatni stoji kolem nich (i = 2, 3).
	local function postavit(h: Scenka.Herec, strana: number, i: number, od: number, t: number, rve: number, krci: number)
		local u = Scenka.pruzne((t - od) / 0.5)
		local poza = if t - od < 0.5 then Pohyb.nalada("radost", t)
			elseif rve >= 0 and rve < 0.85 then Pohyb.nalada("rev", rve)
			elseif krci >= 0.1 and krci < 0.75 then Pohyb.nalada("bolest", krci)
			else Pohyb.nalada("klid", t + strana + i * 1.7)
		local vypad = if rve >= 0 and rve < 0.85 then math.sin(rve / 0.85 * math.pi) * 0.4 else 0
		local couvne = if krci >= 0.1 and krci < 0.75 then math.sin((krci - 0.1) / 0.65 * math.pi) * 0.3 else 0
		-- Kdo je dal od kamery, toho perspektiva stahne ke stredu
		local n = #obsazeni[strana]
		local kde = misto(strana, i, n)
		local z = dozadu(kde, n)
		local x = odStredu(kde, n) / BODU_NA_STUD * (1 + z / DALKA) + (1 - u) * 5 - vypad + couvne
		local skok = math.sin(math.clamp((t - od) / 0.5, 0, 1) * math.pi) * 0.9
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
