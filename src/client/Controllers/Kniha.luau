--!strict
-- Collection (napad autora N5d, 20. 12.: "knizku na collection ... v tom collection book nekde v rohu").
-- Otevira ji tlacitko Book v okne My Pets (Controllers/Mazlicci) a zabere cely jeho vnitrek. Dily (jeviste, karty,
-- seznam) jsou z client/OknoMazlicku, rozmery v bodech navrhu 1600 x 900:
--   vlevo       vybrany druh: zivy mazlicek, kolik jich hrac ma, tri cisla a obrazkovy navod, jak ho ziskat
--               (krizenec = rodic + rodic = vejce, klepnuti na rodice ho vybere)
--   vpravo      kolik druhu je objeveno, karta kazdeho druhu a za nimi cena za celou sbirku (zlata kniha)
-- Neobjeveny druh je tmava silueta. Kdyz ma hrac vsechny, seda koruna zezlatne (jen vzhled, zadna odmena).
-- Druh objeveny od posledniho otevreni ma odznak NEW!, dokud si ho hrac neprohledne.
-- Nic se tu neposila: objevene druhy jsou v profilu (data.objevene) a prijdou se zpravou Stav.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Blackwake = require(ReplicatedStorage.Shared.Blackwake)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Desky = require(script.Parent.Parent.Desky)
local Obrazky = require(script.Parent.Parent.Obrazky)
local OknoMazlicku = require(script.Parent.Parent.OknoMazlicku)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Parent.Scenka)
local Styl = require(script.Parent.Parent.Styl)

local Kniha = {}

export type Stav = {
	habitaty: { { id: number, element: string, uroven: number, o: number } },
	tvorove: { { id: number, druh: string, level: number, xp: number, domov: number } },
	jidlo: number,
	objevene: { [string]: boolean },
}

export type Ovladani = {
	otevrit: () -> (), -- vybere prvni nove objeveny druh, jinak ten, ktery hrac prohlizel naposled
	prekreslit: () -> (), -- po novem stavu ze serveru
	ubrat: (kolik: number) -> (), -- na nizke obrazovce je okno o tolik bodu nizsi
}

-- Co druh po klepnuti predvede (PohybMazlicka.nalada) a jak dlouho
local KOUSKY = { { "mava", 1.5 }, { "rev", 0.75 }, { "radost", 1.6 }, { "hraje", 1.6 } } :: { { any } }

-- Zakladni druh zivlu, tedy rodic do receptu
local function rodicZivlu(zivel: string): Druhy.Druh?
	for _, id in Druhy.PORADI do
		local d = Druhy.najit(id)
		if d and #d.elementy == 1 and d.elementy[1] == zivel then
			return d
		end
	end
	return nil
end

-- Trat Egg Huntu, na ktere se da vejce druhu vyhrat
local function tratDruhu(id: string): string?
	for _, c in Blackwake.COURSES do
		if c.egg == id then
			local text = Texty.BLACKWAKE.courses[c.id]
			return if text then text.title else nil
		end
	end
	return nil
end

-- Neobjeveny mazlicek je na portretu jen silueta
local function zakryt(f: Frame, znamy: boolean)
	local pohled = f:FindFirstChildOfClass("ViewportFrame")
	if pohled then
		pohled.ImageColor3 = if znamy then Color3.new(1, 1, 1) else Scenka.SILUETA
	end
end

local BILA = Color3.new(1, 1, 1)
local B = OknoMazlicku.BARVY
local NEOBJEVENA = Color3.fromHex("4A4560")
local VLEVO = Enum.TextXAlignment.Left
local X, Y, SLOUPEC, G = OknoMazlicku.X, OknoMazlicku.Y, OknoMazlicku.SLOUPEC, OknoMazlicku.G

-- Neobjeveny druh ma barvu sveho zivlu jen naznacenou
local function barvaDruhu(druh: Druhy.Druh, znamy: boolean): Color3
	local barva = Desky.DLAZDICE_ZIVLU[druh.elementy[1]] or B.tlacitko
	return if znamy then barva else barva:Lerp(NEOBJEVENA, 0.7)
end

-- p, rodic = platno a prazdna strana okna My Pets (je videt jen pri otevrene sbirce). stav = posledni Stav ze
-- serveru, zpet = navrat na seznam mazlicku, nove = druhy objevene od posledniho otevreni (sbirka z nej odebira,
-- co hrac videl).
function Kniha.postavit(p: Desky.Platno, rodic: Frame, stav: () -> Stav?, zpet: () -> (), nove: { [string]: boolean }): Ovladani
	local vybrany = Druhy.PORADI[1]
	local razitko: string? = nil -- vybrany druh, ktery ma na jevisti NEW!
	local cela = false -- hrac ma vsechny druhy
	local vybrat: (id: string) -> ()

	local zpatky = OknoMazlicku.tlacitko(p, rodic, "Back", 1140, 80, 240, 62, Texty.KNIHA_ZPET, 32, B.tlacitko, 8, zpet)
	Obrazky.nastav(Desky.ikona(zpatky.lic, "Vlevo", 18, 13, 36), "Vlevo", BILA)

	---------------------------------------------------------------------------------------------
	-- Vlevo: jeviste, pod nim cisla a navod
	local JEVISTE_H = 300
	local kousek, klepnuto, odPrichodu = 1, 0, 0
	local jeviste = OknoMazlicku.jeviste(p, rodic, JEVISTE_H, 54, function()
		klepnuto = os.clock()
		kousek = kousek % #KOUSKY + 1
	end)
	local mam = Desky.napis(p, jeviste.dole, "Owned", 16, 22, SLOUPEC - 60, 40, 30, VLEVO)
	local novyDruh = OknoMazlicku.stitek(p, jeviste.d.lic, "New", SLOUPEC - 116, 18, 98, Texty.KNIHA_NOVY, Desky.CERVENA)

	local pod = Desky.ram(rodic, "Below", X, Y + 326, SLOUPEC, 316)
	local cislaRam = Desky.ram(Desky.jamka(p, pod, "Stats", 0, 0, SLOUPEC, 66, B.jamka, 16).f, "Numbers", 0, 0, SLOUPEC, 66)
	cislaRam.ZIndex = 3
	local sila, zivoty, prijem = OknoMazlicku.cisla(p, cislaRam, 0)

	-- Navod: krizenec ma recept (obrazky rodicu jsou tlacitka), zakladni druh ve stejne rade obchod a cenu
	local navod = Desky.ram(Desky.jamka(p, pod, "HowTo", 0, 78, SLOUPEC, 238, B.jamka, 22).f, "Content", 0, 0, SLOUPEC, 238)
	navod.ZIndex = 3
	Desky.drobny(p, navod, "Title", 22, 8, 300, 36, 27).Text = Texty.KNIHA_JAK
	local function znamenko(kam: Frame, popis: string, x: number)
		Desky.napis(p, kam, "Sign", x, 20, 40, 60, 48).Text = popis
	end
	local recept = Desky.ram(navod, "Recipe", 0, 54, SLOUPEC, 116)
	type Rodic = { d: Desky.Deska, portret: Frame, druh: string? }
	local rodice: { Rodic } = {}
	for i = 1, 2 do
		local r: Rodic
		local d = Desky.deska(p, recept, "Parent" .. i, 18 + (i - 1) * 150, 0, 110, 98, B.tlacitko, 18, 10)
		local portret = Desky.ram(d.lic, "Portrait", -11, -30, 132, 132)
		portret.ZIndex = 5
		r = { d = d, portret = portret, druh = nil }
		rodice[i] = r
		Desky.klik(p, d, function()
			if r.druh then
				vybrat(r.druh)
			end
		end)
	end
	znamenko(recept, "+", 128)
	znamenko(recept, "=", 278)
	local vejceKrizence = Desky.ram(recept, "Egg", 314, -8, 116, 116)
	vejceKrizence.ZIndex = 5
	local sance = Desky.napis(p, recept, "Chance", 418, 28, 72, 44, 32)
	local lov = Desky.ram(navod, "Hunt", 0, 184, SLOUPEC, 44)
	local lovZnak = Desky.ikona(lov, "Pristav", 18, 0, 44)
	local lovText = Desky.drobny(p, lov, "Text", 72, 0, 410, 44, 27)

	local nakup = Desky.ram(navod, "Buy", 0, 54, SLOUPEC, 116)
	local function dlazdice(jmeno: string, x: number, klic: string): TextLabel
		Desky.ikona(nakup, klic, x + 16, -4, 78)
		return Desky.napis(p, nakup, jmeno, x, 74, 110, 38, 29)
	end
	dlazdice("Shop", 18, "Obchod").Text = string.upper(Texty.KNIHA_VEJCE_OBCHOD)
	znamenko(nakup, "+", 128)
	local cenaVejce = dlazdice("Price", 168, "Zlato")
	znamenko(nakup, "=", 278)
	local vejceObchod = Desky.ram(nakup, "Egg", 326, -12, 126, 126)
	vejceObchod.ZIndex = 5

	---------------------------------------------------------------------------------------------
	-- Vpravo: postup sbirky a karty
	local pocitadlo = Desky.napis(p, rodic, "Discovered", G, Y - 4, 500, 40, 32, VLEVO)
	local pruh = Desky.pruh(rodic, G, Y + 42, 836, #Druhy.PORADI)

	local seznam = OknoMazlicku.seznam(p, rodic, "Cards")
	local karty: { { id: string, k: OknoMazlicku.Karta, znamy: boolean } } = {}
	for i, id in Druhy.PORADI do
		local zaklad = OknoMazlicku.karta(p, seznam.obsah, "Card_" .. id, i, Desky.CERVENA, function()
			vybrat(id)
		end)
		zaklad.stitekText.Text = Texty.KNIHA_NOVY
		local k = { id = id, k = zaklad, znamy = false }
		karty[i] = k
		zaklad.portret.ChildAdded:Connect(function()
			zakryt(zaklad.portret, k.znamy) -- portret se stavi az v pridelu davek
		end)
	end

	-- Cena za celou sbirku: deska pres dve pole za poslednim druhem
	local pole = #karty + 1
	if (pole - 1) % OknoMazlicku.SLOUPCU == OknoMazlicku.SLOUPCU - 1 then
		pole += 1
	end
	seznam.poli(pole + 1)
	local cenaX, cenaY = OknoMazlicku.pole(pole)
	local cena = Desky.deska(p, seznam.obsah, "GoldenBook", cenaX, cenaY, OknoMazlicku.KROK_X + OknoMazlicku.KARTA_W, OknoMazlicku.KARTA_H, NEOBJEVENA, 24, 10)
	local koruna = Desky.ikona(cena.lic, "KorunaNe", 22, 16, 120)
	Desky.napis(p, cena.lic, "Title", 158, 32, 240, 48, 34, VLEVO).Text = string.upper(Texty.KNIHA_ZLATA)
	local cenaPopis = Desky.napis(p, cena.lic, "Info", 158, 80, 240, 40, 27, VLEVO)

	---------------------------------------------------------------------------------------------

	local function kreslitDruh(s: Stav)
		local druh = Druhy.najit(vybrany)
		if not druh then
			return
		end
		local znamy = s.objevene[druh.id] == true
		jeviste.ukaz(druh, 3, if znamy then nil else Texty.KNIHA_NEZNAMY)
		novyDruh.Visible = razitko == druh.id
		local kolik = 0
		for _, tvor in s.tvorove do
			if tvor.druh == druh.id then
				kolik += 1
			end
		end
		mam.Text = string.upper(if znamy then Texty.knihaMam(kolik) else Texty.KNIHA_NEOBJEVEN)
		sila.Text = if znamy then tostring(druh.sila) else "?"
		zivoty.Text = if znamy then tostring(druh.zivoty) else "?"
		prijem.Text = if znamy then Texty.petsZaMinutu(tostring(druh.prijem)) else "?"

		local otec = rodicZivlu(druh.elementy[1])
		local matka = if druh.elementy[2] then rodicZivlu(druh.elementy[2]) else nil
		recept.Visible, nakup.Visible = matka ~= nil, matka == nil
		local trat = if matka then tratDruhu(druh.id) else nil
		-- Druhy zpusob, jak ho ziskat: vejce z Egg Huntu, u zakladniho druhu hnizdo v mori
		lov.Visible = trat ~= nil or (matka == nil and Config.PROTOTYP.SKALKY)
		Obrazky.nastav(lovZnak, if trat then "Pristav" else "Hnizdo")
		lovText.Text = if trat then `{Texty.KNIHA_LOV}: {trat}` else Texty.KNIHA_HNIZDO
		local y = if lov.Visible then 54 else 78 -- bez radku dole je rada uprostred
		Desky.dat(recept, 0, y, SLOUPEC, 116)
		Desky.dat(nakup, 0, y, SLOUPEC, 116)
		if otec and matka then
			for i, d in { otec, matka } do
				local r = rodice[i]
				local znamyRodic = s.objevene[d.id] == true
				r.druh = d.id
				Desky.podoba(r.d, barvaDruhu(d, znamyRodic))
				Obrazky.portret(r.portret, d.id, false, 2)
				zakryt(r.portret, znamyRodic)
			end
			Obrazky.portret(vejceKrizence, druh.id, true)
			sance.Text = ""
			for _, v in Krizeni.sance(otec, matka) do
				if v.id == druh.id then
					sance.Text = `{v.procent}%`
				end
			end
		else
			Obrazky.portret(vejceObchod, druh.id, true)
			cenaVejce.Text = Styl.sCarkami(druh.cenaVejce or 0)
		end
	end

	local function prekreslit()
		local s = stav()
		if not s or not rodic.Visible then
			return
		end
		local n = 0
		for _, k in karty do
			local druh = Druhy.najit(k.id)
			local znamy = s.objevene[k.id] == true
			k.znamy = znamy
			if znamy then
				n += 1
			end
			if druh then
				k.k.obarvit(barvaDruhu(druh, znamy), k.id == vybrany)
				k.k.jmeno.Text = if znamy then string.upper(druh.jmeno) else Texty.KNIHA_NEZNAMY
			end
			Obrazky.portretPozdeji(k.k.portret, k.id, 3)
			zakryt(k.k.portret, znamy)
			k.k.stitek.Visible = znamy and nove[k.id] == true
		end
		cela = n >= #karty
		pocitadlo.Text = string.upper(Texty.knihaObjeveno(n, #karty))
		pruh.nastavit(#karty, n, B.obrys)
		Desky.podoba(cena, if cela then Desky.ZLATA else NEOBJEVENA)
		Obrazky.nastav(koruna, if cela then "Koruna" else "KorunaNe")
		cenaPopis.Text = string.upper(if cela then Texty.KNIHA_ZLATA_HOTOVO else Texty.KNIHA_ZLATA_POPIS)
		kreslitDruh(s)
	end

	-- Vybere druh. Novy objev je tim videny: odznak zustane na jevisti, dokud hrac neprejde jinam.
	vybrat = function(id: string)
		vybrany = id
		razitko = nil
		klepnuto, odPrichodu, kousek = 0, os.clock(), 1
		local s = stav()
		if s and nove[id] and s.objevene[id] == true then
			razitko = id
			nove[id] = nil
			task.delay(0.35, function()
				if razitko == id then
					klepnuto = os.clock() -- nove objeveny druh hrace hned pozdravi
				end
			end)
		end
		prekreslit()
	end

	-- Sbirka zije, jen dokud je videt
	RunService.RenderStepped:Connect(function()
		local s = stav()
		if not rodic.Visible or not s then
			return
		end
		local ted = os.clock()
		koruna.Rotation = if cela then 7 * math.sin(ted * 2) else 0
		local od = ted - klepnuto
		local prilet = (Scenka.pruzne((ted - odPrichodu) / 0.45) - 1) * 0.3
		if s.objevene[vybrany] ~= true then
			-- Silueta se po klepnuti jen zatrese
			local tres = if od < 0.4 then math.sin(od * 50) * 0.12 * (1 - od / 0.4) else 0
			jeviste.hrej(Pohyb.nalada(if jeviste.d.nad then "zvedavy" else "klid", ted), prilet, tres)
			return
		end
		local predvadi = KOUSKY[kousek]
		local poza: Pohyb.Poza, skok: number, otoceni: number = Pohyb.predstaveni(ted - odPrichodu)
		if od < predvadi[2] then
			poza, otoceni = Pohyb.nalada(predvadi[1], od), 0
			skok = if predvadi[1] == "rev" then 0 else 0.16 * math.abs(math.sin(od * 6.5)) * (1 - od / predvadi[2])
		end
		jeviste.hrej(poza, skok + prilet, otoceni)
	end)

	return {
		otevrit = function()
			local s = stav()
			local ktery = vybrany
			for _, id in Druhy.PORADI do
				if s and nove[id] and s.objevene[id] == true then
					ktery = id
					break
				end
			end
			seznam.s.CanvasPosition = Vector2.zero
			vybrat(ktery)
			for i, k in karty do
				OknoMazlicku.zhoupnout(k.k.d, i)
			end
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = zpatky.hit
			end
		end,
		prekreslit = prekreslit,
		ubrat = function(kolik: number)
			jeviste.vyska(JEVISTE_H - kolik)
			Desky.dat(pod, X, Y + 326 - kolik, SLOUPEC, 316)
			seznam.ubrat(kolik)
		end,
	}
end

return Kniha
