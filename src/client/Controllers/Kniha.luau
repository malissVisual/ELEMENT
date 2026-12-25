--!strict
-- Collection (napad autora N5d, 20. 12.: "knizku na collection ... v tom collection book nekde v rohu").
-- Otevira ji tlacitko v okne My Pets (Controllers/Mazlicci) a zabere cely jeho vnitrek. Od 25. 12. ma stejne
-- rozvrzeni jako My Pets (dily jsou ve client/Scenka), listovani po stranach uz neni:
--   vlevo       vybrany druh: zivy mazlicek, kolik jich hrac ma, tri cisla a obrazkovy navod, jak ho ziskat
--               (krizenec = rodic + rodic = vejce, klepnuti na rodice ho vybere)
--   vpravo      kolik druhu je objeveno, karta kazdeho druhu a za nimi cena za celou sbirku (zlata kniha)
-- Neobjeveny druh je tmava silueta. Kdyz ma hrac vsechny, seda koruna zezlatne (jen vzhled, zadna odmena).
-- Druh objeveny od posledniho otevreni ma odznak NEW!, dokud si ho hrac neprohledne.
-- Nic se tu neposila: objevene druhy jsou v profilu (data.objevene) a prijdou se zpravou Stav.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Blackwake = require(ReplicatedStorage.Shared.Blackwake)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Parent.Scenka)
local Styl = require(script.Parent.Parent.Styl)
local Zivly = require(script.Parent.Parent.Zivly)
local Zvuky = require(script.Parent.Zvuky)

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
		pohled.ImageColor3 = if znamy then Styl.BILA else Scenka.SILUETA
	end
end

-- Obrazek zivlu pod neobjevenym druhem je ztlumeny
local function ztlumit(o: ImageLabel, znamy: boolean)
	o.ImageColor3 = if znamy then Styl.BILA else Styl.TLUMENA:Lerp(Styl.INK, 0.35)
end

-- rodic = ramecek pres cely panel okna My Pets (760 x 400, je videt jen pri otevrene sbirce). prst = klik okna,
-- stav = posledni Stav ze serveru, zpet = navrat na seznam mazlicku, nove = druhy objevene od posledniho
-- otevreni (sbirka z nej odebira, co hrac videl).
function Kniha.postavit(rodic: Frame, prst: (t: GuiButton, akce: () -> (), smer: number?) -> (), stav: () -> Stav?, zpet: () -> (), nove: { [string]: boolean }): Ovladani
	local vybrany = Druhy.PORADI[1]
	local razitko: string? = nil -- vybrany druh, ktery ma na jevisti NEW!
	local cela = false -- hrac ma vsechny druhy
	local vybrat: (id: string) -> ()

	local zpatky = Styl.tlacitko(rodic, "Back", 608, -16, 88, 40, Styl.MODRA, 19)
	zpatky.napis.Text = Texty.KNIHA_ZPET
	prst(zpatky.t, zpet, -1)

	---------------------------------------------------------------------------------------------
	-- Vlevo: jeviste 36 az 216, cisla 228 az 252, navod 264 az 392
	local jeviste = Instance.new("TextButton")
	jeviste.Name = "Stage"
	jeviste.Text = ""
	jeviste.AutoButtonColor = false
	jeviste.BorderSizePixel = 0
	jeviste.AnchorPoint = Vector2.new(0.5, 0.5) -- silueta se pri klepnuti zatrese kolem stredu
	jeviste.Position = UDim2.fromOffset(152, 126)
	jeviste.Size = UDim2.fromOffset(288, 180)
	jeviste.Parent = rodic
	local scena = Scenka.jeviste(jeviste, 134)
	local pas = Styl.ram(jeviste, "Strip", 8, 142, 272, 30, Styl.DRAHA, 8)
	pas.BackgroundTransparency = 0.15
	pas.ZIndex = 3
	local mam = Scenka.napis(pas, "Owned", 0, 0, 272, 30, 16)
	local novyDruh = Styl.ram(jeviste, "New", 236, 8, 44, 22, Styl.CERVENA, 7)
	novyDruh.ZIndex = 4
	novyDruh.Visible = false
	Styl.nastred(novyDruh)
	Scenka.napis(novyDruh, "Text", 0, 0, 44, 22, 15).Text = Texty.KNIHA_NOVY
	local sila, zivoty, prijem = Scenka.cisla(rodic, 8, 228)

	local najeto, kousek, klepnuto, odPrichodu = false, 1, 0, 0
	jeviste.MouseEnter:Connect(function()
		najeto = true
	end)
	jeviste.MouseLeave:Connect(function()
		najeto = false
	end)
	jeviste.Activated:Connect(function()
		klepnuto = os.clock()
		kousek = kousek % #KOUSKY + 1
		Zvuky.hrat("klik")
	end)

	-- Navod: krizenec ma recept (obrazky rodicu jsou tlacitka), zakladni druh ve stejne rade obchod a cenu
	local navod = Styl.ram(rodic, "HowTo", 8, 264, 288, 128, Styl.KARTA, Styl.ROH)
	Scenka.napis(navod, "Title", 12, 8, 264, 20, 15, Styl.TLUMENA, Enum.TextXAlignment.Left).Text = Texty.KNIHA_JAK
	local recept = Styl.ram(navod, "Recipe", 0, 34, 288, 60)
	local rodice: { { t: TextButton, obrazek: Frame, druh: string? } } = {}
	for i = 1, 2 do
		local t = Instance.new("TextButton")
		t.Name = "Parent" .. i
		t.Text = ""
		t.AutoButtonColor = false
		t.BorderSizePixel = 0
		t.Position = UDim2.fromOffset(12 + (i - 1) * 84, 0)
		t.Size = UDim2.fromOffset(60, 60)
		t.Parent = recept
		Styl.zaoblit(t, Styl.ROH)
		local r = { t = t, obrazek = Obrazky.misto(t, UDim2.fromOffset(30, 30), 58), druh = nil :: string? }
		rodice[i] = r
		prst(t, function()
			if r.druh then
				vybrat(r.druh)
			end
		end)
	end
	Scenka.napis(recept, "Plus", 72, 12, 24, 36, 26, Styl.TLUMENA).Text = "+"
	Scenka.napis(recept, "Equals", 156, 12, 24, 36, 26, Styl.TLUMENA).Text = "="
	local vejceKrizence = Obrazky.misto(recept, UDim2.fromOffset(208, 30), 58)
	local sance = Scenka.napis(recept, "Chance", 234, 18, 42, 24, 19, nil, Enum.TextXAlignment.Right)
	local lov = Styl.ram(navod, "Hunt", 12, 100, 264, 20)
	local lovZnak = Obrazky.ikona(lov, "Pristav", UDim2.fromOffset(10, 10), 20)
	local lovText = Styl.text(lov, "Text", 26, 0, 238, 20, 15, nil, Enum.TextXAlignment.Left)

	local nakup = Styl.ram(navod, "Buy", 0, 46, 288, 60)
	local function dlazdice(jmeno: string, x: number, klic: string): TextLabel
		local f = Styl.ram(nakup, jmeno, x, 0, 68, 60, Styl.VNITREK, Styl.ROH)
		Obrazky.ikona(f, klic, UDim2.fromOffset(34, 22), 32)
		return Styl.text(f, "Text", 4, 38, 60, 20, 15)
	end
	dlazdice("Shop", 12, "Obchod").Text = Texty.KNIHA_VEJCE_OBCHOD
	Scenka.napis(nakup, "Plus", 80, 12, 28, 36, 26, Styl.TLUMENA).Text = "+"
	local cenaVejce = dlazdice("Price", 108, "Zlato")
	Scenka.napis(nakup, "Equals", 176, 12, 28, 36, 26, Styl.TLUMENA).Text = "="
	local vejceObchod = Obrazky.misto(nakup, UDim2.fromOffset(240, 30), 64)

	---------------------------------------------------------------------------------------------
	-- Vpravo: postup sbirky 36 az 68, karty 76 az 392
	local pocitadlo = Scenka.napis(rodic, "Discovered", 308, 34, 444, 22, 16, nil, Enum.TextXAlignment.Left)
	local draha = Styl.ram(rodic, "Progress", 308, 60, 444, 8, Styl.DRAHA, 4)
	local vypln = Styl.ram(draha, "Fill", 0, 0, 0, 8, Styl.ZELENA, 4)

	local seznam = Scenka.mrizka(rodic, "Cards")
	local karty: { { id: string, k: Scenka.Karta, znamy: boolean } } = {}
	for i, id in Druhy.PORADI do
		local zaklad = Scenka.karta(seznam, "Card_" .. id)
		zaklad.b.Position = Scenka.mistoKarty(i)
		zaklad.stitek.BackgroundColor3 = Styl.CERVENA
		zaklad.stitekText.Text = Texty.KNIHA_NOVY
		local k = { id = id, k = zaklad, znamy = false }
		karty[i] = k
		zaklad.portret.ChildAdded:Connect(function()
			zakryt(zaklad.portret, k.znamy) -- portret se stavi az v pridelu davek
		end)
		prst(zaklad.b, function()
			vybrat(id)
		end)
	end

	-- Cena za celou sbirku: karta pres dve pole za poslednim druhem
	local pole = #karty + 1
	if (pole - 1) % Scenka.SLOUPCU == Scenka.SLOUPCU - 1 then
		pole += 1
	end
	seznam.CanvasSize = UDim2.fromOffset(0, Scenka.vyskaMrizky(pole + 1))
	local cena = Styl.ram(seznam, "GoldenBook", 0, 0, Scenka.KROK_X + Scenka.KARTA_W, Scenka.KARTA_H, Styl.KARTA, Styl.ROH)
	cena.AnchorPoint = Vector2.new(0.5, 0.5)
	cena.Position = Scenka.mistoKarty(pole) + UDim2.fromOffset(Scenka.KROK_X / 2, 0)
	local koruna = Obrazky.misto(cena, UDim2.fromOffset(44, 50), 60)
	Scenka.napis(cena, "Title", 84, 26, 130, 24, 19, nil, Enum.TextXAlignment.Left).Text = Texty.KNIHA_ZLATA
	local cenaPopis = Scenka.napis(cena, "Info", 84, 52, 130, 20, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)

	---------------------------------------------------------------------------------------------

	local function kreslitDruh(s: Stav)
		local druh = Druhy.najit(vybrany)
		if not druh then
			return
		end
		local znamy = s.objevene[druh.id] == true
		scena.ukaz(druh, 3, if znamy then nil else Texty.KNIHA_NEZNAMY)
		novyDruh.Visible = razitko == druh.id
		local kolik = 0
		for _, tvor in s.tvorove do
			if tvor.druh == druh.id then
				kolik += 1
			end
		end
		mam.Text = if znamy then Texty.knihaMam(kolik) else Texty.KNIHA_NEOBJEVEN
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
		recept.Position = UDim2.fromOffset(0, if lov.Visible then 34 else 46) -- bez radku dole je rada uprostred
		nakup.Position = recept.Position
		if otec and matka then
			for i, d in { otec, matka } do
				local r = rodice[i]
				local znamyRodic = s.objevene[d.id] == true
				r.druh = d.id
				ztlumit(Zivly.karta(r.t, d.elementy[1], Styl.ROH), znamyRodic)
				Obrazky.portret(r.obrazek, d.id, false, 2)
				zakryt(r.obrazek, znamyRodic)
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
				ztlumit(Scenka.oblectKartu(k.k, druh), znamy)
				k.k.jmeno.Text = if znamy then druh.jmeno else Texty.KNIHA_NEZNAMY
			end
			Obrazky.portretPozdeji(k.k.portret, k.id, 3)
			zakryt(k.k.portret, znamy)
			k.k.obtah.Color = if k.id == vybrany then Styl.VYBER else Styl.OKRAJ
			k.k.stitek.Visible = znamy and nove[k.id] == true
		end
		cela = n >= #karty
		pocitadlo.Text = Texty.knihaObjeveno(n, #karty)
		vypln.Size = UDim2.fromOffset(444 * n / math.max(#karty, 1), 8)
		Obrazky.nastav(koruna, if cela then "Koruna" else "KorunaNe")
		cenaPopis.Text = if cela then Texty.KNIHA_ZLATA_HOTOVO else Texty.KNIHA_ZLATA_POPIS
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
					Styl.poskocit(novyDruh, 2)
				end
			end)
		end
		prekreslit()
	end

	-- Sbirka zije, jen dokud je videt
	RunService.RenderStepped:Connect(function()
		if not rodic.Visible then
			return
		end
		local ted = os.clock()
		koruna.Rotation = if cela then 7 * math.sin(ted * 2) else 0
		local s = stav()
		local od = ted - klepnuto
		local prilet = (Scenka.pruzne((ted - odPrichodu) / 0.45) - 1) * 0.3
		if not s or s.objevene[vybrany] ~= true then
			jeviste.Rotation = if od < 0.4 then math.sin(od * 50) * 2.5 * (1 - od / 0.4) else 0
			scena.hrej(Pohyb.nalada(if najeto then "zvedavy" else "klid", ted), prilet, 0)
			return
		end
		jeviste.Rotation = 0
		local predvadi = KOUSKY[kousek]
		local poza: Pohyb.Poza, skok: number, otoceni: number = Pohyb.predstaveni(ted - odPrichodu)
		if od < predvadi[2] then
			poza, otoceni = Pohyb.nalada(predvadi[1], od), 0
			skok = if predvadi[1] == "rev" then 0 else 0.16 * math.abs(math.sin(od * 6.5)) * (1 - od / predvadi[2])
		end
		scena.hrej(poza, skok + prilet, otoceni)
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
			seznam.CanvasPosition = Vector2.zero
			vybrat(ktery)
			for i, k in karty do
				Styl.poskocit(k.k.b, 0.85, i * 0.02)
			end
		end,
		prekreslit = prekreslit,
	}
end

return Kniha
