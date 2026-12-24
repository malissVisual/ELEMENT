--!strict
-- Okno krmeni (zadani autora 24. 12.: "u krmeni chci, aby kazda uroven byla jako vylepseni a bylo to videt;
-- a abys mu to jidlo hazel v UI, videl, jak ho ji, a ono to s tebou na obrazovce trochu interagovalo").
-- Otevira ho Feed v okne My Pets (Controllers/Mazlicci) a v panelu vybehu (Controllers/VybehPanel).
--   vlevo    jeviste s mazlickem a bednou jidla (client/KrmeniScena): sousto se hazi svihem, klepnutim, drzenim
--            nebo tlacitkem Throw (i ovladac), klepnuti na mazlicka ho pohladi
--   vpravo   jmeno, ctyri dilky hodu do dalsi urovne a tri vlastnosti s dilky treninku z Crystal Mine
--   dole     cesta urovni (client/KrmeniCesta)
-- Uroven jsou vzdy ctyri hody a kazdy stoji i da pevne cislo (Druhy.hod, Druhy.davka). Bez jidla na cely hod se
-- nehazi a okno rekne, kolik chybi. Hody pres hranici urovne pockaji, az se povyseni ukaze.
-- Kazde snezene sousto = jedna zprava Nakrmit. O jidle, XP i urovni rozhoduje server. Okno si odpoved jen
-- predpovida, aby pruh rostl hned: `poslano` jsou sousta, na ktera server jeste neodpovedel. Zprava Krmeni
-- (nebo Partak, kdyz mazlicek chodi s hracem) je oznaci za prijata a nejblizsi Stav je pak uz obsahuje. Na co
-- server do CEKAT neodpovi, to se z predpovedi zahodi a jidlo se v bedne zase objevi.
-- Povyseni se slavi az podle Stavu. Dokud je okno otevrene, promeny ve svete bezi potichu a bez kamery
-- (Krmeni.tise, Evoluce.tise) a novou podobu ukaze jeviste. Nova faze (junior, dospely) ma velkou promenu
-- (client/Evoluce, asi 6,5 s, klepnuti ji preskoci) a po ni odhaleni s porovnanim (client/EvoluceKarta).
-- Modul nesmi vyzadovat Mazlicci ani VybehPanel (oba vyzaduji jeho), proto cestu zpatky dostane jako funkci.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Pravidla = require(ReplicatedStorage.Shared.Prani)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Evoluce = require(script.Parent.Evoluce)
local EvoluceKarta = require(script.Parent.EvoluceKarta)
local KrmeniCesta = require(script.Parent.KrmeniCesta)
local KrmeniScena = require(script.Parent.KrmeniScena)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Scenka = require(script.Parent.Scenka)
local Stavba = require(script.Parent.Stavba)
local Styl = require(script.Parent.Styl)
local Krmeni = require(script.Parent.Controllers.Krmeni)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local OknoKrmeni = {}

local JMENO = "Krmeni"
local TEXTY = Texty.KRMENI
local T = {
	preskocit = "Skip", -- tlacitko behem promeny
}
local NEJVIC = Config.TVOROVE.MAX_LEVEL
local JW, JH = 470, 242 -- jeviste
local PX, PW = 494, 252 -- pravy sloupec
local RYTMUS = 0.3 -- hazeni pri drzeni (musi byt delsi nez ODSTUP)
local PODRZENI = 0.35 -- po teto dobe drzeni zacne hazet samo
local NARAZ = 4 -- kolik soust smi letet najednou
local ODSTUP = 0.22 -- mezi zpravami serveru (ten bere jednu za 0,15 s)
local CEKAT = 2.5
local POCITANI = 0.7 -- jak dlouho cisla po povyseni nabihaji

type Tvor = { id: number, druh: string, level: number, xp: number, domov: number, trenink: Trenink.Stupne? }
type Stav = { tvorove: { Tvor }, jidlo: number, zahony: { { uroven: number? } } }
type Poslano = { tvor: number, od: number?, prijato: boolean } -- od = kdy odeslo serveru, nil = ceka ve fronte
type Stisk = {
	vstup: InputObject,
	druh: string, -- "jidlo" | "tvor"
	od: number,
	x0: number, y0: number,
	x: number, y: number,
	cas: number,
	vx: number, vy: number,
	pohnul: boolean,
}
type Odhad = { level: number, xp: number, jidlo: number }
type Ovladani = {
	stav: () -> (), -- prisel novy Stav
	vybrat: () -> (), -- otevrit s jinym mazlickem
}

local stav: Stav? = nil
local tvorId = 0
local zpet: (() -> ())? = nil
local poslano: { Poslano } = {}
local odesilam = false
local ovladani: Ovladani? = nil
local okno: Okna.Okno? = nil

local function najitTvora(id: number): Tvor?
	local s = stav
	if s then
		for _, t in s.tvorove do
			if t.id == id then
				return t
			end
		end
	end
	return nil
end

-- Snezene sousto. Odesila se postupne, i kdyz hrac okno mezitim zavrel: co mazlicek snedl, to plati.
local function odeslat(id: number)
	table.insert(poslano, { tvor = id, od = nil, prijato = false })
	if odesilam then
		return
	end
	odesilam = true
	task.spawn(function()
		while true do
			local dalsi: Poslano? = nil
			for _, p in poslano do
				if not p.od then
					dalsi = p
					break
				end
			end
			if not dalsi then
				break
			end
			dalsi.od = os.clock()
			Sit.zprava("Nakrmit"):FireServer(dalsi.tvor)
			task.wait(ODSTUP)
		end
		odesilam = false
	end)
end

local function prijato(id: number)
	for _, p in poslano do
		if p.tvor == id and p.od and not p.prijato then
			p.prijato = true
			return
		end
	end
end

-- Jak to bude vypadat, az server zpracuje poslana sousta a `navic` dalsich (stejny vypocet jako Tvorove.nakrmit)
local function odhad(t: Tvor, jidlo: number, navic: number): Odhad
	local o: Odhad = { level = t.level, xp = t.xp, jidlo = jidlo }
	local kolik = navic
	for _, p in poslano do
		if p.tvor == t.id then
			kolik += 1
		end
	end
	for _ = 1, kolik do
		if o.level >= NEJVIC then
			break
		end
		local davka = Druhy.davka(o.level, o.xp)
		if o.jidlo < davka then
			break
		end
		o.jidlo -= davka
		if Druhy.zbyvaHodu(o.level, o.xp) == 1 then
			o.level += 1
			o.xp = 0
		else
			o.xp += davka
		end
	end
	return o
end

-- Plodiny, ktere hrac na svych farmach umi pestovat: z nich je hromada v bedne
local function mojePlodiny(s: Stav): { Plodiny.Plodina }
	local uroven = 1
	for _, z in s.zahony or {} do
		uroven = math.max(uroven, Plodiny.urovenFarmy(z))
	end
	local seznam: { Plodiny.Plodina } = {}
	for _, p in Plodiny.SEZNAM do
		if p.uroven <= uroven then
			table.insert(seznam, p)
		end
	end
	return seznam
end

---------------------------------------------------------------------------------------------------
-- Okno
---------------------------------------------------------------------------------------------------

type Radek = { hodnota: TextLabel, dilky: { Frame }, pridano: TextLabel }

-- Dilek jednoho hodu. stav: -1 jeste nic, 0 prazdny, 1 sousto leti, 2 snezeno
type Dilek = { ram: Frame, obtah: UIStroke, vypln: Frame, text: TextLabel, fajfka: Frame, stav: number, pohyb: Tween? }
local DILEK, DILEK_H, DILEK_MEZERA = 59, 28, 5

-- Plni se s pohybem, vyprazdni se hned (nova uroven, sousto minulo)
local function nastavitDilek(d: Dilek, novy: number)
	if novy == d.stav then
		return
	end
	local pred = d.stav
	d.stav = novy
	local stary = d.pohyb
	if stary then
		stary:Cancel() -- jinak by dobihajici pohyb znovu naplnil prave vyprazdneny dilek
		d.pohyb = nil
	end
	d.fajfka.Visible = novy == 2
	d.text.Visible = novy ~= 2
	d.vypln.BackgroundColor3 = if novy == 2 then Styl.ZELENA else Styl.ZALOZKA
	local cil = UDim2.fromOffset(if novy == 0 then 0 else DILEK, DILEK_H)
	if pred < 0 or novy < pred then
		d.vypln.Size = cil
	else
		local pohyb = TweenService:Create(d.vypln, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = cil })
		d.pohyb = pohyb
		pohyb:Play()
		if novy == 2 then
			Styl.poskocit(d.ram, 1.18)
		end
	end
end

-- Pravy sloupec: jmeno, dilky hodu a tri vlastnosti s dilky treninku
local function postavitUdaje(panel: Frame)
	local jmeno = Styl.text(panel, "PetName", PX, 40, 196, 28, 23, nil, Enum.TextXAlignment.Left)
	Styl.obrys(jmeno, 2.2)
	local zivly = { Obrazky.misto(panel, UDim2.fromOffset(PX + PW - 14, 54), 26), Obrazky.misto(panel, UDim2.fromOffset(PX + PW - 42, 54), 26) }
	local popis = Styl.text(panel, "Phase", PX, 67, 122, 19, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local kolikaty = Styl.text(panel, "ThrowCount", PX + 124, 67, PW - 126, 19, 16, Styl.KREM, Enum.TextXAlignment.Right)
	local hody: { Dilek } = {}
	for i = 1, Druhy.HODU do
		local ram = Styl.ram(panel, "Throw" .. i, PX + (i - 1) * (DILEK + DILEK_MEZERA), 90, DILEK, DILEK_H, Styl.INK, 9)
		Styl.nastred(ram)
		local vypln = Styl.ram(ram, "Fill", 0, 0, 0, DILEK_H, Styl.ZELENA, 9)
		Styl.okraj(vypln, DILEK_H, 5)
		local text = Styl.text(ram, "Xp", 3, 1, DILEK - 6, DILEK_H - 3, 15)
		text.ZIndex = 2
		Styl.obrys(text, 1.6)
		local fajfka = Obrazky.ikona(ram, "Fajfka", UDim2.fromOffset(DILEK / 2, DILEK_H / 2 - 1), 22)
		fajfka.ZIndex = 3
		fajfka.Visible = false
		hody[i] = { ram = ram, obtah = Styl.obtah(ram, Styl.INK, 2), vypln = vypln, text = text, fajfka = fajfka, stav = -1, pohyb = nil }
	end
	local radky: { Radek } = {}
	for i, radek in KrmeniCesta.RADKY do
		local f = Styl.ram(panel, "Stat" .. i, PX, 125 + (i - 1) * 31, PW, 28, Styl.VNITREK, 8)
		Obrazky.ikona(f, radek.ikona, UDim2.fromOffset(16, 14), 21)
		local t = Styl.text(f, "Label", 31, 4, 68, 20, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
		t.Text = TEXTY.radky[radek.klic]
		local dilky: { Frame } = {}
		for d = 1, Trenink.STUPNU do
			-- Stupne z Crystal Mine
			local dilek = Styl.ram(f, "Training" .. d, 100 + (d - 1) * 11, 10, 8, 8, Styl.INK, 2)
			dilky[d] = dilek
		end
		local hodnota = Styl.text(f, "Value", 158, 2, 86, 24, 19, nil, Enum.TextXAlignment.Right)
		Styl.obrys(hodnota, 1.6)
		local pridano = Styl.text(f, "Gained", 158, 2, 44, 24, 16, Styl.ZELENA:Lerp(Color3.new(1, 1, 1), 0.45), Enum.TextXAlignment.Left)
		pridano.Visible = false
		radky[i] = { hodnota = hodnota, dilky = dilky, pridano = pridano }
	end
	return jmeno, zivly, popis, kolikaty, hody, radky
end

local function postavit(): (Okna.Okno, Ovladani)
	local o = Okna.nove(JMENO, "Feeding", "bobule", TEXTY.titul, 178)
	local panel = o.panel
	-- Jmeno neni "Food": Okna takove cipy v okne schovavaji, kdyz jsou videt pocitadla Hud, a tady ma byt vzdy
	local zasoba = Styl.cip(panel, "Larder", 396, -12, 112, 32, Styl.VNITREK, "bobule", 18)
	local zpetB = Styl.tlacitko(panel, "Back", 584, -13, 112, 34, Styl.MODRA, 17)
	zpetB.napis.Text = TEXTY.zpet

	local ramec = Styl.ram(panel, "Stage", 14, 40, JW, JH, nil, 14)
	ramec.BackgroundTransparency = 0
	ramec.ClipsDescendants = true
	local ramecObtah = Styl.obtah(ramec, Styl.INK, 3)
	local jmeno, zivly, popis, kolikaty, hody, radky = postavitUdaje(panel)
	local hodit = Styl.tlacitko(panel, "Throw", PX, 222, PW, 58, Styl.ZELENA, 23, "bobule", 30)
	-- Throw [jidlo] -45: cena stoji za obrazkem
	local cena = Styl.volnyText(hodit.obsah, "Cost", 54, 23, Styl.KREM, 4)
	cena.FontFace = Styl.PISMO
	Styl.obrys(cena, 1.8)
	local cesta = KrmeniCesta.postavit(panel, 14, 290, 732)

	-- Rada na jevisti a cedule povyseni
	local rada = Styl.text(ramec, "Hint", 60, 6, JW - 120, 24, 16)
	rada.BackgroundTransparency = 0.35
	rada.BackgroundColor3 = Styl.INK
	rada.ZIndex = 4
	Styl.zaoblit(rada, 8)
	local cedule = Styl.ram(ramec, "LevelUp", JW / 2, 62, 236, 56, Styl.ZALOZKA, 12)
	cedule.AnchorPoint = Vector2.new(0.5, 0.5)
	cedule.Rotation = -2
	cedule.ZIndex = 6
	cedule.Visible = false
	Styl.vystupky(cedule, Styl.ZALOZKA, 236, 5)
	Styl.plastika(cedule, 56, 6)
	Styl.obtah(cedule, Styl.INK, 3)
	local ceduleText = Styl.text(cedule, "Text", 8, 2, 220, 30, 27)
	Styl.obrys(ceduleText, 2.4)
	local cedulePod = Styl.text(cedule, "Reward", 8, 30, 220, 20, 16)
	Styl.obrys(cedulePod, 1.6)

	local srdce = 0
	local hlidka: RBXScriptConnection? = nil
	local stisk: Stisk? = nil
	local drzi: {}? = nil -- znacka prave bezici smycky hazeni drzenim
	local ukazLevel = 0 -- uroven, kterou okno prave ukazuje (behem promeny jeste ta stara)
	local videnyLevel = 0 -- posledni potvrzena uroven
	local videnyDruh = ""
	local promenuje = false
	local poPromene = 0 -- do kdy klepnuti patri jeste preskakovani promeny, ne hazeni
	local odhaleni: Frame? = nil -- jmeno nove faze a srovnani po promene
	local poradiCedule = 0
	local radaDo = 0
	local pohladil = -10
	local cas = 0
	local cislaOd: KrmeniCesta.Vlastnosti = { sila = 0, zivoty = 0, zlato = 0 }
	local cislaDo: KrmeniCesta.Vlastnosti = cislaOd
	local cislaStart = -10
	local bezJidla = false
	local novyStav: () -> () = function() end
	local kreslit: () -> () = function() end

	local jeviste: KrmeniScena.Scena
	jeviste = KrmeniScena.postavit(ramec, JW / JH, {
		snedl = function(barva: Color3, x: number, y: number)
			local t, s = najitTvora(tvorId), stav
			if not t or not s then
				return
			end
			local pred = odhad(t, s.jidlo, 0)
			odeslat(tvorId)
			local zisk = pred.jidlo - odhad(t, s.jidlo, 0).jidlo
			if zisk > 0 then
				Styl.vyletet(ramec, x * JW + math.random(-24, 24), y * JH - 20, Texty.petsZiskXp(zisk), barva:Lerp(Color3.new(1, 1, 1), 0.55))
			end
			kreslit()
		end,
		srdce = function(x: number, y: number)
			srdce += 1
			local znak = Obrazky.ikona(ramec, "Krizeni", UDim2.fromOffset(x * JW + (srdce % 3 - 1) * 26, y * JH + 14), 26)
			znak.Name = "Heart"
			znak.ZIndex = 5
			TweenService:Create(znak, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = znak.Position + UDim2.fromOffset((srdce % 2 * 2 - 1) * 14, -46),
				Size = UDim2.fromOffset(8, 8),
			}):Play()
			task.delay(0.8, function()
				znak:Destroy()
			end)
		end,
	})

	-- Smi z bedny vyletet dalsi sousto?
	local function muzeHodit(): boolean
		local t, s = najitTvora(tvorId), stav
		if not t or not s or promenuje or t.level >= NEJVIC then
			return false
		end
		local leti = jeviste.letiKusu()
		if leti >= NARAZ then
			return false
		end
		-- Ctyri hody a dost: dalsi uroven se hazi, az je povyseni videt
		local po = odhad(t, s.jidlo, leti)
		return po.level == ukazLevel and po.jidlo >= Druhy.davka(po.level, po.xp)
	end
	local function hoditJedno(): boolean
		if not muzeHodit() then
			return false
		end
		jeviste.hodit()
		radaDo = 0
		kreslit()
		return true
	end
	-- Drzeni tlacitka: hazi v rytmu, dokud je co a hrac nepusti. Sousto chycene z bedny jen ceka v ruce.
	local function zacitDrzet()
		local znacka = {}
		drzi = znacka
		task.spawn(function()
			while drzi == znacka and o.jeOtevrene() do
				hoditJedno()
				task.wait(RYTMUS)
			end
		end)
	end

	local function ukazatCeduli(level: number, novaFaze: boolean)
		poradiCedule += 1
		local moje = poradiCedule
		ceduleText.Text = TEXTY.povysil(level)
		cedulePod.Text = if level == Druhy.LEVEL_KRIZENI
			then `{Texty.FAZE[Druhy.faze(level)]} · {TEXTY.krizeni}`
			elseif novaFaze then Texty.FAZE[Druhy.faze(level)] .. "!"
			elseif level >= NEJVIC then Texty.PETS_MAX
			else ""
		ceduleText.Position = UDim2.fromOffset(8, if cedulePod.Text == "" then 10 else 2)
		cedule.Visible = true
		Styl.poskocit(cedule, 0.3)
		task.delay(1.9, function()
			if moje == poradiCedule then
				cedule.Visible = false
			end
		end)
	end

	local function schovatOdhaleni()
		if odhaleni then
			odhaleni:Destroy()
			odhaleni = nil
		end
	end
	-- Nova podoba stoji na zemi: velke jmeno faze a obe podoby vedle sebe
	local function ukazatOdhaleni(druh: Druhy.Druh, pred: number)
		schovatOdhaleni()
		local fazePred, faze = Druhy.faze(pred), Druhy.faze(ukazLevel)
		if faze <= fazePred then
			return -- mazlicek mezitim zmizel ze Stavu
		end
		odhaleni = EvoluceKarta.odhaleni(ramec, JW, JH, druh, fazePred, faze, jeviste.pomer(druh, fazePred, faze),
			if fazePred < 2 and faze >= 2 then TEXTY.krizeni else "")
	end

	-- Potvrzena nova uroven je videt: kostka praskne, cisla nabehnou
	local function oslavit(t: Tvor, druh: Druhy.Druh, pred: number, promenou: boolean)
		local klidne = GuiService.ReducedMotionEnabled
		ukazLevel = t.level
		cislaOd = KrmeniCesta.vlastnosti(druh, pred, t.trenink)
		cislaDo = KrmeniCesta.vlastnosti(druh, t.level, t.trenink)
		cislaStart = cas
		for i, radek in KrmeniCesta.RADKY do
			local rozdil = ((cislaDo :: any)[radek.klic] :: number) - ((cislaOd :: any)[radek.klic] :: number)
			radky[i].pridano.Text = "+" .. Styl.kratce(rozdil)
			radky[i].pridano.Visible = rozdil > 0
			Styl.poskocit(radky[i].pridano, 0.3, i * 0.08)
		end
		kreslit()
		for uroven = pred + 1, t.level do
			cesta.rozbit(uroven, klidne)
		end
		if not promenou then
			ukazatCeduli(t.level, Druhy.faze(t.level) > Druhy.faze(pred)) -- po promene je misto ni odhaleni
		end
		Styl.poskocit(popis, 1.25)
	end

	local function povyseni(t: Tvor, druh: Druhy.Druh, pred: number)
		if Druhy.faze(t.level) > Druhy.faze(pred) then
			stisk = nil
			drzi = nil
			promenuje = jeviste.promena(druh, pred, t.level, function()
				-- Mezitim mohl prijit dalsi Stav, proto se bere mazlicek z posledniho
				local ted = najitTvora(tvorId)
				if ted then
					oslavit(ted, druh, pred, true)
				end
			end, function()
				ukazatOdhaleni(druh, pred)
			end, function()
				promenuje = false
				poPromene = os.clock() + 0.3
				schovatOdhaleni()
				videnyLevel = ukazLevel
				novyStav() -- behem promeny mohla prijit dalsi uroven
			end)
			if promenuje then
				cedule.Visible = false
				return
			end
			jeviste.tvor(druh, Druhy.faze(t.level))
		end
		oslavit(t, druh, pred, false)
		jeviste.povysil()
		Zvuky.hrat("level")
		Zvuky.hrat("uder", 0.8)
	end

	kreslit = function()
		local t, s = najitTvora(tvorId), stav
		local druh = if t then Druhy.najit(t.druh) else nil
		if not t or not s or not druh or not o.jeOtevrene() then
			return
		end
		local leti = jeviste.letiKusu()
		local jist = odhad(t, s.jidlo, 0)
		local vse = odhad(t, s.jidlo, leti)
		local naMaximu = ukazLevel >= NEJVIC
		zasoba.Text = Styl.kratce(vse.jidlo)
		-- Cekani na nove cislo urovne: cena dalsi urovne se ukaze az s ni
		local prechod = vse.level > ukazLevel
		-- Hod, ktery ho promeni, uz leti nebo se ceka na server
		jeviste.predzvest(prechod and not naMaximu and Druhy.faze(vse.level) > Druhy.faze(ukazLevel))
		local davka = if prechod then Druhy.hod(ukazLevel) else Druhy.davka(vse.level, vse.xp)
		bezJidla = not naMaximu and not prechod and leti == 0 and vse.jidlo < davka
		zasoba.TextColor3 = if bezJidla then Styl.CHYBI else Styl.KREM
		local kusu = vse.jidlo // davka
		jeviste.zasoba(if t.level >= NEJVIC then 0 else kusu, mojePlodiny(s), naMaximu)

		jmeno.Text = druh.jmeno
		for i, znak in zivly do
			local zivel = druh.elementy[#druh.elementy + 1 - i]
			znak.Visible = zivel ~= nil
			if zivel then
				Obrazky.nastav(znak, zivel)
			end
		end
		popis.Text = Texty.petsFaze(Texty.FAZE[Druhy.faze(ukazLevel)] or "", ukazLevel)
		-- Dokud server novou uroven nepotvrdi (a nez se ukaze), zustanou vsechny ctyri dilky plne
		local celkem = Druhy.HODU
		local snezeno = if naMaximu or jist.level > ukazLevel then celkem else celkem - Druhy.zbyvaHodu(ukazLevel, jist.xp)
		local hozeno = if naMaximu or prechod then celkem else celkem - Druhy.zbyvaHodu(ukazLevel, vse.xp)
		local xpHodu = if jist.level > ukazLevel then 0 else jist.xp
		for i, d in hody do
			nastavitDilek(d, if i <= snezeno then 2 elseif i <= hozeno then 1 else 0)
			if i > snezeno then
				local da = Druhy.davka(ukazLevel, xpHodu)
				xpHodu += da
				d.text.Text = TEXTY.dilek(da)
				d.text.TextColor3 = if i <= hozeno + 1 then Styl.KREM else Styl.TLUMENA
			end
			d.obtah.Color = if i == hozeno + 1 then Styl.ZLATA else Styl.INK
		end
		kolikaty.Text = if naMaximu then Texty.PETS_MAX
			elseif bezJidla then Texty.petsChybiJidlo(Styl.sCarkami(davka - vse.jidlo))
			else TEXTY.kolikaty(math.min(hozeno + 1, celkem), celkem)
		kolikaty.TextColor3 = if naMaximu then Styl.ZLATA elseif bezJidla then Styl.CHYBI else Styl.KREM
		cesta.ukazat(druh, t.trenink, ukazLevel, snezeno / celkem)
		for i, radek in KrmeniCesta.RADKY do
			local stupen = Trenink.stupen(t.trenink, radek.klic)
			for d, dilek in radky[i].dilky do
				dilek.BackgroundColor3 = if d <= stupen then Styl.TYRKYS else Styl.INK
			end
		end

		-- Hlavni tlacitko: hazet, nebo cesta k jidlu
		local farem = #(s.zahony or {})
		if naMaximu then
			hodit.napis.Text = Texty.PETS_MAX
		elseif bezJidla then
			hodit.napis.Text = if farem > 0 then TEXTY.naFarmu else TEXTY.postavitFarmu
		else
			hodit.napis.Text = TEXTY.hodit
		end
		local hazi = not naMaximu and not bezJidla and not promenuje
		cena.Visible = hazi
		cena.Text = "-" .. Styl.sCarkami(davka);
		(hodit.znak :: Frame).LayoutOrder = if hazi then 3 else 1
		Obrazky.nastav(hodit.znak :: Frame, if naMaximu then "Koruna" elseif bezJidla then "Farma" else "bobule")
		Styl.zapnout(hodit, not naMaximu, if bezJidla then Styl.VYLEPSENI else Styl.ZELENA)
		if promenuje then
			hodit.napis.Text = T.preskocit
			Styl.zapnout(hodit, true, Styl.MODRA)
		end
		(hodit.znak :: Frame).Visible = not promenuje
		rada.Text = if naMaximu then TEXTY.hotovo
			elseif bezJidla then (if farem > 0 then TEXTY.dojedl else TEXTY.bezFarmy)(Styl.sCarkami(davka - vse.jidlo))
			else TEXTY.rada
		rada.Visible = not promenuje and (naMaximu or bezJidla or cas < radaDo)
	end

	-- Prepne okno na mazlicka tvorId bez oslav a dobihani
	local function vybrat()
		local t = najitTvora(tvorId)
		local druh = if t then Druhy.najit(t.druh) else nil
		if not t or not druh then
			return
		end
		ukazLevel, videnyLevel, videnyDruh, promenuje = t.level, t.level, druh.id, false
		stisk, drzi = nil, nil
		cedule.Visible = false
		schovatOdhaleni()
		jeviste.uklidit()
		jeviste.tvor(druh, Druhy.faze(t.level))
		cislaDo = KrmeniCesta.vlastnosti(druh, t.level, t.trenink)
		cislaOd, cislaStart = cislaDo, -10
		for _, r in radky do
			r.pridano.Visible = false
		end
		local prvni = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
		local druha = Druhy.BARVY_ELEMENTU[druh.elementy[2] or druh.elementy[1]]
		Scenka.prechod(ramec, prvni:Lerp(Color3.new(1, 1, 1), 0.5), druha:Lerp(Styl.INK, 0.3))
		ramecObtah.Color = prvni:Lerp(Styl.PANEL, 0.3)
		for _, d in hody do
			d.stav = -1 -- bez pohybu, je to jiny mazlicek
		end
		radaDo = cas + 7
		zpetB.t.Visible = zpet ~= nil
		kreslit()
	end

	novyStav = function()
		local t = najitTvora(tvorId)
		if not o.jeOtevrene() then
			return
		end
		local druh = if t then Druhy.najit(t.druh) else nil
		if not t or not druh then
			o.zavrit() -- mazlicek uz neni (jiny profil)
			return
		elseif druh.id ~= videnyDruh then
			vybrat() -- jiny profil se stejnym cislem mazlicka
			return
		end
		if promenuje then
			kreslit() -- uroven se srovna, az promena dobehne
			return
		end
		if t.level > videnyLevel then
			local pred = videnyLevel
			videnyLevel = t.level
			povyseni(t, druh, pred)
		elseif t.level < videnyLevel then
			vybrat()
		else
			local nove = KrmeniCesta.vlastnosti(druh, t.level, t.trenink)
			if nove.sila ~= cislaDo.sila or nove.zivoty ~= cislaDo.zivoty or nove.zlato ~= cislaDo.zlato then
				cislaOd, cislaDo, cislaStart = cislaDo, nove, cas
			end
		end
		kreslit()
	end

	-----------------------------------------------------------------------------------------------
	-- Ovladani
	-----------------------------------------------------------------------------------------------

	o.prst(zpetB.t, function()
		local f = zpet
		if f then
			f()
		end
	end, -1)

	local function naFarmu()
		local s = stav
		if s and #(s.zahony or {}) > 0 then
			Okna.otevrit("Farma")
		else
			o.zavrit()
			Stavba.otevritStavbu("zahon")
		end
	end
	-- Klepnuti hodi jedno sousto, drzeni hazi dal. Klik po drzeni uz nic nepridava.
	local drzelTlacitko = false
	local stiskZPromeny = false -- stisk zacal behem promeny: smi ji jen preskocit, nikdy hodit jidlo
	local stiskTlacitka: { vstup: InputObject }? = nil
	o.prst(hodit.t, function()
		if drzelTlacitko then
			drzelTlacitko = false
		elseif promenuje then
			jeviste.preskocit()
		elseif stiskZPromeny or os.clock() < poPromene then
			stiskZPromeny = false
		elseif bezJidla then
			naFarmu()
		else
			hoditJedno()
		end
	end, 0)
	local function stiskHodit(vstup: InputObject)
		local typ = vstup.UserInputType
		if typ ~= Enum.UserInputType.MouseButton1 and typ ~= Enum.UserInputType.Touch and vstup.KeyCode ~= Enum.KeyCode.ButtonA then
			return
		end
		local minuly = stiskTlacitka
		if minuly and minuly.vstup == vstup then
			return -- tentyz stisk ohlasilo tlacitko i jeho plocha pro prst
		end
		drzelTlacitko = false
		stiskZPromeny = promenuje or os.clock() < poPromene
		local novy = { vstup = vstup }
		stiskTlacitka = novy
		task.delay(PODRZENI, function()
			if stiskTlacitka == novy and o.jeOtevrene() and not bezJidla and not promenuje and os.clock() >= poPromene and hodit.t.Active then
				drzelTlacitko = true
				zacitDrzet()
			end
		end)
	end
	hodit.t.InputBegan:Connect(stiskHodit)
	local plochaHodit = hodit.t:FindFirstChild("Hit")
	if plochaHodit and plochaHodit:IsA("GuiObject") then
		plochaHodit.InputBegan:Connect(stiskHodit)
	end

	local chytac = Instance.new("TextButton")
	chytac.Name = "Touch"
	chytac.BackgroundTransparency = 1
	chytac.Size = UDim2.fromScale(1, 1)
	chytac.Text = ""
	chytac.AutoButtonColor = false
	chytac.Selectable = false -- ovladac hazi tlacitkem Throw
	chytac.ZIndex = 8
	chytac.Parent = ramec
	local function misto(vstup: InputObject): (number, number)
		local kde, velikost = ramec.AbsolutePosition, ramec.AbsoluteSize
		return (vstup.Position.X - kde.X) / math.max(1, velikost.X), (vstup.Position.Y - kde.Y) / math.max(1, velikost.Y)
	end
	chytac.InputBegan:Connect(function(vstup: InputObject)
		local typ = vstup.UserInputType
		if (typ ~= Enum.UserInputType.MouseButton1 and typ ~= Enum.UserInputType.Touch) or stisk then
			return
		elseif promenuje then
			jeviste.preskocit()
			return
		elseif os.clock() < poPromene then
			return
		end
		local x, y = misto(vstup)
		local ted = os.clock()
		local druh = ""
		if jeviste.naBedne(x, y) then
			if muzeHodit() then
				druh = "jidlo"
				jeviste.vzit(x, y)
				kreslit()
			elseif bezJidla then
				Styl.poskocit(hodit.t, 1.08) -- jidlo dosla: ukaze, kde ho vzit
				Styl.poskocit(rada, 1.12)
			end
		elseif jeviste.naTvorovi(x, y) then
			druh = "tvor"
			jeviste.hladit(true)
			if ted - pohladil > Pravidla.MEZI_HLAZENIM + 0.2 then
				-- Pohlazeni ve svete uz zpravu ma. Kdyz hrac u mazlicka nestoji, server ji necha byt.
				pohladil = ted
				if Config.PROTOTYP.PRANI then
					Sit.zprava("Prani"):FireServer(Players.LocalPlayer.UserId, tvorId)
				end
			end
		elseif muzeHodit() then
			jeviste.hoditNa(x, y)
			radaDo = 0
			kreslit()
		end
		if druh ~= "" then
			stisk = { vstup = vstup, druh = druh, od = ted, x0 = x, y0 = y, x = x, y = y, cas = ted, vx = 0, vy = 0, pohnul = false }
		end
	end)
	local function posunout(k: Stisk, vstup: InputObject)
		local x, y = misto(vstup)
		local ted = os.clock()
		local dt = ted - k.cas
		if dt > 0.001 then
			-- Rychlost v podilech vysky jeviste za sekundu, vyhlazena pres posledni snimky
			local u = 1 - math.exp(-dt / 0.045)
			k.vx += ((x - k.x) * JW / JH / dt - k.vx) * u
			k.vy += (-(y - k.y) / dt - k.vy) * u
			k.x, k.y, k.cas = x, y, ted
		end
		if math.abs(x - k.x0) * JW + math.abs(y - k.y0) * JH > 14 then
			k.pohnul = true
		end
		if k.druh == "jidlo" then
			jeviste.tahnout(x, y)
		end
	end
	UserInputService.InputChanged:Connect(function(vstup: InputObject)
		if not o.jeOtevrene() then
			return
		end
		local typ = vstup.UserInputType
		local k = stisk
		if k and (vstup == k.vstup or (typ == Enum.UserInputType.MouseMovement and k.vstup.UserInputType == Enum.UserInputType.MouseButton1)) then
			posunout(k, vstup)
		end
		if typ == Enum.UserInputType.MouseMovement or typ == Enum.UserInputType.Touch then
			local x, y = misto(vstup)
			if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
				jeviste.divatSe(x, y)
			else
				jeviste.divatSe(nil, nil)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(vstup: InputObject)
		local s = stiskTlacitka
		if s and (vstup == s.vstup or (vstup.UserInputType == s.vstup.UserInputType and vstup.UserInputType == Enum.UserInputType.MouseButton1)) then
			stiskTlacitka = nil
			drzi = nil
			-- Pustene mimo tlacitko: klik neprijde a dalsi stisk nema byt spolknuty
			task.delay(0.15, function()
				if not stiskTlacitka then
					drzelTlacitko = false
				end
			end)
		end
		local k = stisk
		if not k or (vstup ~= k.vstup and vstup.UserInputType ~= k.vstup.UserInputType) or (k.vstup.UserInputType == Enum.UserInputType.Touch and vstup ~= k.vstup) then
			return
		end
		stisk = nil
		drzi = nil
		if k.druh == "tvor" then
			-- Kratke klepnuti: pohlazeni jeste chvili dozni
			task.delay(math.max(0, 0.7 - (os.clock() - k.od)), function()
				if not stisk or stisk.druh ~= "tvor" then
					jeviste.hladit(false)
				end
			end)
		elseif jeviste.drzi() then
			local stoji = os.clock() - k.cas > 0.09 -- prst se pred pustenim zastavil
			jeviste.pustit(if stoji then 0 else k.vx, if stoji then 0 else k.vy, not k.pohnul)
			radaDo = 0
			kreslit()
		end
	end)

	-----------------------------------------------------------------------------------------------
	-- Pohyb, jen pri otevrenem okne
	-----------------------------------------------------------------------------------------------

	local function krok(dt: number)
		cas += dt
		local ted = os.clock()
		jeviste.krok(dt)
		cesta.krok(cas)
		if radaDo > 0 and cas >= radaDo then
			radaDo = 0
			kreslit()
		end
		-- Na co server neodpovedel, to neplati
		for i = #poslano, 1, -1 do
			local od = poslano[i].od
			if od and ted - od > CEKAT then
				table.remove(poslano, i)
				kreslit()
			end
		end
		-- Vlastnosti po povyseni nabihaji ze stare hodnoty na novou
		local u = math.clamp((cas - cislaStart) / POCITANI, 0, 1)
		local v = 1 - (1 - u) * (1 - u)
		for i, radek in KrmeniCesta.RADKY do
			local a, b = (cislaOd :: any)[radek.klic] :: number, (cislaDo :: any)[radek.klic] :: number
			local text = Styl.sCarkami(math.floor(a + (b - a) * v + 0.5))
			if radky[i].hodnota.Text ~= text then
				radky[i].hodnota.Text = text
			end
			if radky[i].pridano.Visible and cas - cislaStart > 3 then
				radky[i].pridano.Visible = false
			end
		end
	end

	o.poZmene(function(otevrene: boolean)
		Krmeni.tise(otevrene)
		Evoluce.tise(otevrene)
		if hlidka then
			hlidka:Disconnect()
			hlidka = nil
		end
		stisk, drzi, stiskTlacitka = nil, nil, nil
		if not otevrene then
			-- Sousta ve vzduchu server nezna: jidlo hraci zustalo
			promenuje = false
			cedule.Visible = false
			schovatOdhaleni()
			jeviste.uklidit()
			local vybrane = GuiService.SelectedObject
			if vybrane and vybrane:IsDescendantOf(panel) then
				GuiService.SelectedObject = nil
			end
			return
		end
		vybrat()
		if string.find(UserInputService:GetLastInputType().Name, "Gamepad", 1, true) then
			GuiService.SelectedObject = hodit.t
		end
		hlidka = RunService.RenderStepped:Connect(krok)
	end)
	return o, { stav = novyStav, vybrat = vybrat }
end

function OknoKrmeni.jeOtevrene(): boolean
	local o = okno
	return o ~= nil and o.jeOtevrene()
end

-- Otevre okno s mazlickem `id`. kamZpet = co udela tlacitko Back (nil = tlacitko neni).
function OknoKrmeni.otevrit(id: number, kamZpet: (() -> ())?)
	if not najitTvora(id) then
		return
	end
	if not okno then
		local o, ovl = postavit() -- az pri prvnim otevreni: 3D jeviste nikdo nemusi platit pri startu
		okno, ovladani = o, ovl
	end
	tvorId = id
	zpet = kamZpet
	if OknoKrmeni.jeOtevrene() then
		if ovladani then
			ovladani.vybrat()
		end
	else
		Okna.otevrit(JMENO)
	end
end

local spusteno = false
-- Vola Controllers/Mazlicci.start. Posloucha od zacatku, at pri prvnim otevreni zna stav.
function OknoKrmeni.start()
	if spusteno then
		return
	end
	spusteno = true
	Sit.zprava("Krmeni").OnClientEvent:Connect(function(z: any)
		if typeof(z) == "table" and z.majitel == Players.LocalPlayer.UserId and typeof(z.tvor) == "number" then
			prijato(z.tvor)
		end
	end)
	Sit.zprava("Partak").OnClientEvent:Connect(function(kdo: Player, co: string)
		if kdo == Players.LocalPlayer and co == "krmeni" then
			prijato(Players.LocalPlayer:GetAttribute("PartakId") :: number)
		end
	end)
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		for i = #poslano, 1, -1 do
			if poslano[i].prijato then
				table.remove(poslano, i)
			end
		end
		if ovladani then
			ovladani.stav()
		end
	end)
end

return OknoKrmeni
