--!strict
-- Konec souboje (24. 12.): panel misto karet utoku. Vyhra = mince a gemy vyleti z areny a dopocitaji se do
-- dlazdic, mazlicek se raduje a vpravo je postup kampane s dalsim souperem (po kralovi koruny z odvet).
-- V rohu jeviste jsou znaky tymu: kdo stoji a kdo padl (krizek).
-- Prohra = kolik souperu a zivotu jeste zbylo a jedna rada s obrazkem (client/RadaSouboje). Cely panel se kresli
-- z jednoho casu, proto ho klepnuti kamkoli rovnou dokonci. O odmenach rozhodl server, tady se jen ukazuji.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Gemy = require(script.Parent.Gemy)
local CestaPribehu = require(script.Parent.Controllers.CestaPribehu)
local Obrazky = require(script.Parent.Obrazky)
local Pohyb = require(script.Parent.PohybMazlicka)
local RadaSouboje = require(script.Parent.RadaSouboje)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local VysledekSouboje = {}

VysledekSouboje.VYSKA = 126

export type Konec = {
	vyhra: boolean,
	patro: number,
	ja: Utoky.Bojovnik,
	souper: Utoky.Bojovnik,
	mujTym: { Utoky.Bojovnik },
	jehoTym: { Utoky.Bojovnik },
	muj: number, -- kdo z tymu bojoval posledni
	jeho: number,
	jmenoSoupere: string,
	odmena: number,
	gemy: number,
	vejce: string?,
	vRuce: boolean?,
	titul: string?,
	koruna: number?,
	rada: RadaSouboje.Rada?,
	dojo: boolean, -- hrac ma Training Dojo
	klic: boolean, -- prvni vyhra nad strazcem dungeonu dala klic
	postup: Boj.Postup?, -- posledni zprava Stav; vyhra z tohoto souboje v ni jeste byt nemusi
	zony: { number },
}
export type Panel = {
	ukazat: (k: Konec) -> (),
	snimek: () -> (),
	bezi: () -> boolean, -- jeste neco prilita nebo se pocita
	dokoncit: () -> (), -- hrac nechce cekat
	skryt: () -> (),
	dal: Styl.Tlacitko,
}

local hex = Color3.fromHex
local SIRKA, VYSKA = 760, VysledekSouboje.VYSKA
local MINCI, GEMU = 12, 6 -- nejvic letajicich kousku
local LET = 0.5 -- jak dlouho mince leti

type Dlazdice = { f: Frame, mera: UIScale, popis: TextLabel, od: number, x: number, celkem: number, pocitat: boolean, letek: { Frame }, videl: number }

local function mera(prvek: GuiObject): UIScale
	local m = Instance.new("UIScale")
	m.Parent = prvek
	return m
end

-- Zivly slovy: "Water or Air"
local function zivlySlovy(zivly: { Druhy.Element }): string
	local jmena: { string } = {}
	for _, zivel in zivly do
		table.insert(jmena, Druhy.JMENA_ELEMENTU[zivel])
	end
	return table.concat(jmena, Texty.VYSLEDEK.nebo)
end

local function textRady(r: RadaSouboje.Rada, souper: string, dojo: boolean): string
	local T = Texty.VYSLEDEK
	local druh = Druhy.najit(r.druh)
	local kdo = if druh then druh.jmeno else "pet"
	local u = if r.utok then Utoky.najit(r.utok) else nil
	if r.co == "krmit" then
		return T.krmit(kdo, r.level, souper)
	elseif r.co == "rust" then
		return T.rust(kdo)
	elseif r.co == "jiny" then
		return T.jiny(kdo, r.level, souper)
	elseif r.co == "doplnit" then
		return T.doplnit(kdo)
	elseif r.co == "vylihnout" then
		return T.vylihnout
	elseif r.co == "tym" then
		return T.lepsiTym
	elseif r.co == "zivel" then
		return T.zivel(souper, zivlySlovy(r.zivly), kdo)
	elseif r.co == "krizit" then
		return T.krizit(souper, zivlySlovy(r.zivly), kdo)
	elseif r.co == "strike" then
		return T.strike(souper)
	elseif r.co == "utok" and u then
		return if not dojo then T.postavDojo(kdo, u.jmeno) elseif r.uroven > 1 then T.vylepsi(u.jmeno, r.uroven) else T.nauc(kdo, u.jmeno)
	end
	return T.znovu
end

-- rodic = spodni cast pruhu souboje, y = horni hrana panelu v ni
function VysledekSouboje.postavit(rodic: Frame, y: number): Panel
	local T = Texty.VYSLEDEK
	local panel = Styl.ram(rodic, "Result", 0, y, SIRKA, VYSKA, Styl.PANEL, 18)
	panel.Visible = false
	Styl.stin(panel, 2.4)
	local obtah = Styl.obtah(panel, Styl.ZLATA, 4)

	-- Vlevo mazlicek a jeho nalada
	local jeviste = Styl.ram(panel, "Pet", 8, 8, 108, 106, Color3.new(1, 1, 1), 14)
	jeviste.ClipsDescendants = true
	local pohled, kamera = Scenka.pohled(jeviste, 24)
	local levelRam = Styl.ram(jeviste, "Level", 4, 84, 42, 19, Styl.DRAHA, 7)
	levelRam.ZIndex = 3
	local levelText = Styl.text(levelRam, "Text", 2, 0, 38, 19, 15, Styl.ZLATA)
	levelText.ZIndex = 4
	local herec: Scenka.Herec? = nil
	-- Znaky tymu u praveho kraje jeviste: kdo zustal stat a kdo padl
	local znaky: { { f: Frame, portret: Frame, krizek: TextLabel } } = {}
	for i = 1, Boj.TYM do
		local f = Styl.ram(jeviste, "Team" .. i, 77, 4 + (i - 1) * 33, 28, 28, Styl.KARTA, 8)
		f.ZIndex = 3
		Styl.obtah(f, Styl.OKRAJ, 2)
		local portret = Obrazky.misto(f, UDim2.fromOffset(14, 14), 26)
		local krizek = Styl.text(f, "Down", 0, 0, 28, 28, 23, Styl.CERVENA)
		krizek.ZIndex = 6
		krizek.Text = "X"
		Styl.obrys(krizek, 2)
		znaky[i] = { f = f, portret = portret, krizek = krizek }
	end

	local titul = Styl.text(panel, "Title", 124, 3, 306, 32, 27, Styl.ZLATA, Enum.TextXAlignment.Left)
	local info = Styl.text(panel, "Info", 124, 34, 306, 20, 15, Styl.TEXT, Enum.TextXAlignment.Left)

	-- Vyhra: odmeny a dalsi souper
	local odmeny = Styl.ram(panel, "Rewards", 124, 55, 306, 62)
	local dalsi = Styl.ram(panel, "Next", 438, 8, 176, 108, Styl.VNITREK, 14)
	Styl.nastred(dalsi)
	Styl.obtah(dalsi, Styl.OKRAJ, 2.5)
	local dalsiMera = mera(dalsi)
	local postupText = Styl.text(dalsi, "Chapter", 8, 3, 160, 19, 15, Styl.ZLATA)
	local postup = Styl.ram(dalsi, "Progress", 0, 23, 176, 17)
	Styl.rada(postup, 4)
	local dalsiPortret = Obrazky.misto(dalsi, UDim2.fromOffset(36, 74), 60)
	local dalsiNapis = Styl.text(dalsi, "Label", 70, 42, 98, 17, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
	dalsiNapis.Text = T.dalsi
	local dalsiJmeno = Styl.text(dalsi, "Name", 70, 58, 100, 28, 16, nil, Enum.TextXAlignment.Left)
	local dalsiRada = Styl.ram(dalsi, "Stats", 70, 86, 100, 19)
	Styl.rada(dalsiRada, 4, Enum.HorizontalAlignment.Left)
	local dalsiLevel = Styl.volnyText(dalsiRada, "Level", 19, 15, nil, 1)
	local dalsiZivel1 = Styl.znak(dalsiRada, "Ohen", 18, 2)
	local dalsiZivel2 = Styl.znak(dalsiRada, "Ohen", 18, 3)

	-- Prohra: zbyle zivoty soupere a rada
	local zbytek = Styl.ram(panel, "Rival", 124, 55, 236, 62)
	local zbytekPortret = Obrazky.misto(zbytek, UDim2.fromOffset(26, 30), 54)
	local zbytekJmeno = Styl.text(zbytek, "Name", 58, 0, 176, 19, 15, hex("FFB3A8"), Enum.TextXAlignment.Left)
	local pozadi = Styl.ram(zbytek, "Bar", 58, 19, 176, 22, Styl.DRAHA, 8)
	local pruh = Styl.ram(pozadi, "Fill", 0, 0, 0, 0, Styl.CERVENA, 8)
	pruh.Size = UDim2.fromScale(1, 1)
	local pruhText = Styl.text(pozadi, "Value", 4, 0, 168, 22, 15)
	pruhText.ZIndex = 3
	pruhText.TextStrokeColor3 = Styl.INK
	pruhText.TextStrokeTransparency = 0.3
	local zbytekText = Styl.text(zbytek, "Left", 58, 42, 176, 19, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)

	local tip = Styl.ram(panel, "Tip", 368, 8, 246, 108, Styl.VNITREK, 14)
	Styl.nastred(tip)
	Styl.obtah(tip, Styl.ZLATA, 2.5)
	local tipMera = mera(tip)
	local tipNadpis = Styl.text(tip, "Label", 10, 3, 226, 19, 15, Styl.ZLATA, Enum.TextXAlignment.Left)
	tipNadpis.Text = T.zkus
	local tipObrazek = Obrazky.misto(tip, UDim2.fromOffset(40, 56), 62)
	local tipZnacky = Styl.ram(tip, "Badges", 4, 82, 72, 24)
	tipZnacky.ZIndex = 3
	Styl.rada(tipZnacky, 3)
	local tipText = Styl.text(tip, "Text", 80, 22, 160, 82, 16, nil, Enum.TextXAlignment.Left)
	tipText.TextWrapped = true

	local dal = Styl.tlacitko(panel, "Continue", 622, 23, 130, 74, Styl.ZELENA, 24)
	dal.napis.Text = Texty.POKRACOVAT

	-- Letajici mince (kolecka) a gemy (kosoctverce): vzniknou jednou a pouzivaji se porad dokola
	local function letky(pocet: number, velikost: number, barva: Color3, okraj: Color3, kulate: boolean): { Frame }
		local seznam: { Frame } = {}
		for i = 1, pocet do
			local f = Styl.ram(panel, "Fly" .. i, 0, 0, velikost, velikost, barva, if kulate then velikost / 2 else 4)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.ZIndex = 9
			f.Visible = false
			Styl.obtah(f, okraj, 2.5)
			seznam[i] = f
		end
		return seznam
	end
	local mince = letky(MINCI, 20, Styl.ZLATA, hex("B9791A"), true)
	local kameny = letky(GEMU, 16, Styl.TYRKYS, hex("2B6FB8"), false)

	local od = 0 -- os.clock(), kdy se panel ukazal
	local zbylo, celkem = 0, 1 -- zivoty celeho tymu soupere po prohre
	local hotovo = true -- vsechno uz doletelo
	local delka = 0
	local konec: Konec? = nil
	local dlazdice: { Dlazdice } = {}
	local novyDilek: GuiObject? = nil -- prave ziskany kus postupu
	local novyDilekMera: UIScale? = nil

	local function vycistit(ram: Frame)
		for _, prvek in ram:GetChildren() do
			if prvek:IsA("Frame") then
				prvek:Destroy()
			end
		end
	end
	local function schovatLetky()
		for _, f in mince do
			f.Visible = false
		end
		for _, f in kameny do
			f.Visible = false
		end
	end

	local function pridat(celkem: number, popis: string?, letek: { Frame }, kresli: (f: Frame) -> ())
		local i = #dlazdice
		local f = Styl.ram(odmeny, "Reward" .. i + 1, i * 78, 0, 72, 61, Styl.KARTA, 11)
		Styl.nastred(f)
		Styl.obtah(f, Styl.OKRAJ, 2.5)
		kresli(Obrazky.misto(f, UDim2.fromOffset(36, 21), 34))
		local t = Styl.text(f, "Text", 2, 38, 68, 19, 17)
		t.Text = popis or "+0"
		table.insert(dlazdice, { f = f, mera = mera(f), popis = t, od = 0.25 + i * 0.35, x = 124 + i * 78 + 36, celkem = celkem, pocitat = popis == nil, letek = letek, videl = 0 })
	end

	local function kolikLeti(d: Dlazdice): number
		return math.min(#d.letek, d.celkem)
	end

	-- Dilky kapitoly (posledni je koruna strazce) nebo koruny z odvet
	local function kreslitPostup(k: Konec)
		vycistit(postup)
		novyDilek, novyDilekMera = nil, nil
		local tahle = Boj.etapa(k.patro)
		local stary: Boj.Postup = k.postup or { dungeony = { 0, 0, 0 }, kralPadl = false }
		local ted: Boj.Postup = { dungeony = table.clone(stary.dungeony), kralPadl = stary.kralPadl or tahle.kral }
		if not tahle.kral then
			ted.dungeony[tahle.dungeon] = math.max(ted.dungeony[tahle.dungeon] or 0, tahle.patro)
		end
		local korun = if not tahle.kral or k.titul then 0 else k.koruna or Boj.KORUN
		local ma, celkem = 0, 0
		if tahle.kral then
			ma, celkem = korun, Boj.KORUN
			postupText.Text = T.koruny(ma, celkem)
		else
			ma, celkem = ted.dungeony[tahle.dungeon], Boj.PATER
			postupText.Text = `{Boj.DUNGEONY[tahle.dungeon].jmeno} {ma}/{celkem}`
		end
		for i = 1, celkem do
			local prvek: Frame
			if tahle.kral or i == celkem then
				prvek = Styl.znak(postup, if i <= ma then "Koruna" else "KorunaNe", 18, i)
			else
				prvek = Styl.ram(postup, "Step" .. i, 0, 0, 10, 9, if i <= ma then Styl.ZLATA else Styl.VYPNUTA, 4)
				prvek.LayoutOrder = i
				Styl.obtah(prvek, Styl.OKRAJ, 1.5)
			end
			if i == ma then
				novyDilek, novyDilekMera = prvek, mera(prvek)
			end
		end

		-- Kam dal: stejne misto, jinak prvni otevrene, jinak misto za mostem (jen jeho jmeno), nakonec koruny krale
		local kam: number? = if Boj.dohrany(tahle.dungeon, ted) then Boj.doporuceny(ted, k.zony) else tahle.dungeon
		local zamcene = false
		if not kam and not ted.kralPadl then
			for i = 2, Boj.KRAL - 1 do
				if not kam and not Boj.dohrany(i, ted) then
					kam, zamcene = i, true
				end
			end
		end
		local dalsiPatro = Boj.dalsi(kam or Boj.KRAL, ted)
		-- O korunu se hraje dal jen po souboji s kralem (odjinud neni jiste, kolik jich hrac ma)
		local koruna = if tahle.kral and not kam then Boj.koruna(true, korun) else 0
		local souper = Boj.souper(dalsiPatro, if koruna > 0 then koruna else nil)
		local etapa, druh = Boj.etapa(dalsiPatro), Druhy.najit(souper.druh)
		local sampion = tahle.kral and not kam and korun >= Boj.KORUN
		Obrazky.portret(dalsiPortret, souper.druh, false, if etapa.strazce then math.max(3, Druhy.faze(souper.level)) else Druhy.faze(souper.level))
		dalsiNapis.Visible = not sampion
		dalsiJmeno.Text = if sampion then T.sampion elseif zamcene then Texty.ZRICENINY[etapa.dungeon] else etapa.jmeno or (if druh then druh.jmeno else "?")
		dalsiJmeno.TextColor3 = if etapa.strazce then Styl.ZLATA else Styl.TEXT
		dalsiRada.Visible = not sampion and not zamcene
		dalsiLevel.Text = `Lv {souper.level}`
		if druh then
			Obrazky.nastav(dalsiZivel1, druh.elementy[1])
			dalsiZivel2.Visible = druh.elementy[2] ~= nil
			if druh.elementy[2] then
				Obrazky.nastav(dalsiZivel2, druh.elementy[2])
			end
		end
	end

	local function kreslitRadu(k: Konec)
		vycistit(tipZnacky)
		local r = k.rada
		tip.Visible = r ~= nil
		if not r then
			return
		end
		tipText.Text = textRady(r, k.jmenoSoupere, k.dojo)
		local u = if r.utok then Utoky.najit(r.utok) else nil
		if r.co == "tym" or r.co == "vylihnout" then
			Obrazky.nastav(tipObrazek, if r.co == "tym" then "Hvezda" else "Hnizdo")
		elseif r.co == "utok" and u then
			Obrazky.nastav(tipObrazek, u.znak)
			Styl.znak(tipZnacky, "Dojo", 22, 1)
		elseif r.co == "strike" then
			Obrazky.nastav(tipObrazek, "Souboj")
		else
			local krmi = r.co == "krmit" or r.co == "rust"
			Obrazky.portret(tipObrazek, r.druh, false, if krmi or r.co == "jiny" or r.co == "doplnit" or r.co == "znovu" then Druhy.faze(r.level) else 3)
			if krmi then
				Styl.znak(tipZnacky, "bobule", 22, 1)
			elseif r.co == "zivel" or r.co == "krizit" then
				for i, zivel in r.zivly do
					Styl.znak(tipZnacky, zivel, 22, i)
				end
			end
		end
	end

	local function snimek()
		local k = konec
		if not k or not panel.Visible then
			return
		end
		local ted = os.clock()
		local t = if hotovo then 1000 else ted - od
		if not hotovo and t >= delka then
			hotovo = true
			schovatLetky()
			t = 1000
		end
		if herec then
			local c = ted - od
			local poza: Pohyb.Poza
			local skok = 0
			if k.vyhra then
				poza = Pohyb.nalada("radost", c)
				skok = math.abs(math.sin(c * 5)) * 0.35
			elseif c < 2.4 then
				-- Smutne sedi, potom se otrepe a je pripraveny to zkusit znovu
				poza = { sed = 1, hlava = Vector3.new(-13, 5 * math.sin(c * 1.6), 4 * math.sin(c * 1.1)), oci = if c % 1.7 > 1.35 then "mrk" else nil, ocas = 5 * math.sin(c * 2) }
			elseif c < 3.15 then
				poza = Pohyb.nalada("otrepe", c - 2.4)
			elseif c < 3.95 then
				poza = Pohyb.nalada("rev", c - 3.15)
			else
				poza = Pohyb.nalada("zvedavy", c)
			end
			Scenka.hrej(herec, CFrame.new(0, skok, 0) * CFrame.Angles(0, -0.35 + 0.12 * math.sin(c * 0.9), 0), poza)
		end
		if k.vyhra then
			for _, d in dlazdice do
				local leti = kolikLeti(d)
				local prilet = d.od + 0.15 + LET
				local doba = math.max(leti - 1, 0) * 0.05 + 0.12
				local u = math.clamp((t - prilet) / doba, 0, 1)
				local tluce = if u > 0 and u < 1 then 0.1 * math.abs(math.sin(t * 30)) else 0
				d.mera.Scale = math.max(Scenka.pruzne((t - d.od) / 0.28), 0.01) + tluce
				if d.pocitat then
					local kolik = math.floor(d.celkem * u + 0.5)
					if kolik ~= d.videl then
						d.videl = kolik
						d.popis.Text = "+" .. Styl.kratce(kolik)
					end
				end
				for i, f in d.letek do
					local v = (t - d.od - 0.15 - (i - 1) * 0.05) / LET
					local videt = i <= leti and v > 0 and v < 1
					if f.Visible and not videt and v >= 1 and i % 3 == 1 then
						Zvuky.hrat("zlato", 1 + i * 0.04)
					end
					f.Visible = videt
					if videt then
						-- Z areny nad panelem obloukem do dlazdice
						local z = Vector2.new(380 + math.cos(i * 2.4) * 34, -150 + math.sin(i * 2.4) * 22)
						local pres = z + Vector2.new(math.cos(i * 2.4) * 120, -70)
						local kam = Vector2.new(d.x, 76)
						local p = z:Lerp(pres, v):Lerp(pres:Lerp(kam, v), v)
						f.Position = UDim2.fromOffset(p.X, p.Y)
						f.Rotation = if d.letek == kameny then 45 + 200 * v else 0
					end
				end
			end
			dalsiMera.Scale = math.max(Scenka.pruzne((t - delka + 0.75) / 0.3), 0.01)
			local v = math.clamp((t - delka + 0.4) / 0.35, 0, 1)
			if novyDilek and novyDilekMera then
				novyDilekMera.Scale = 1 + 0.9 * math.sin(v * math.pi)
				if novyDilek.Name:sub(1, 4) == "Step" then
					novyDilek.BackgroundColor3 = if v > 0.3 then Styl.ZLATA else Styl.VYPNUTA
				end
			end
		else
			local podil = math.clamp(zbylo / celkem, 0, 1)
			local u = math.clamp((t - 0.35) / 0.7, 0, 1)
			local ukaz = 1 + (podil - 1) * (1 - (1 - u) ^ 3)
			pruh.Size = UDim2.fromScale(ukaz, 1)
			pruhText.Text = `{Styl.sCarkami(if u >= 1 then zbylo else celkem * ukaz)} / {Styl.sCarkami(celkem)}`
			tipMera.Scale = math.max(Scenka.pruzne((t - 1.1) / 0.3), 0.01)
		end
	end

	local function ukazat(k: Konec)
		konec = k
		od = os.clock()
		hotovo = GuiService.ReducedMotionEnabled
		schovatLetky()
		vycistit(odmeny)
		table.clear(dlazdice)
		if herec then
			herec.model:Destroy()
		end
		local h = Scenka.tvor(pohled, k.ja.druh, Druhy.faze(k.ja.level), 2.4)
		herec = h
		if h then
			local dalka = math.max(3.3, h.polomer * 2.2) / (2 * math.tan(math.rad(12))) + h.polomer
			kamera.CFrame = CFrame.lookAt(Vector3.new(0, 1.9, -dalka), Vector3.new(0, 1.35, 0))
		end
		levelText.Text = `Lv {k.ja.level}`
		for i, znak in znaky do
			local b = k.mujTym[i]
			znak.f.Visible = b ~= nil and #k.mujTym > 1
			if b then
				Obrazky.portret(znak.portret, b.druh, false, Druhy.faze(b.level))
				znak.krizek.Visible = b.zivoty <= 0
				znak.f.BackgroundColor3 = if b.zivoty <= 0 then Styl.VYPNUTA else Styl.VYBRANA
			end
		end
		zbylo, celkem = 0, 0
		for _, b in k.jehoTym do
			zbylo += math.max(0, b.zivoty)
			celkem += b.maxZivoty
		end
		celkem = math.max(celkem, 1)
		local mujDruh = Druhy.najit(k.ja.druh)
		Zivly.jeviste(jeviste, if mujDruh then mujDruh.elementy[1] else "Vzduch", 14, if k.vyhra then 0 else 0.5)
		obtah.Color = if k.vyhra then Styl.VYBER else Styl.OKRAJ
		titul.TextColor3 = if k.vyhra then Styl.ZLATA else Styl.TEXT
		titul.Size = UDim2.fromOffset(if k.vyhra then 306 else 236, 32)
		info.Size = UDim2.fromOffset(if k.vyhra then 306 else 236, 20)
		odmeny.Visible, dalsi.Visible = k.vyhra, k.vyhra
		zbytek.Visible, tip.Visible = not k.vyhra, not k.vyhra
		if k.vyhra then
			titul.Text = k.titul or Texty.VYHRA
			info.Text = if k.vejce then (if k.vRuce then T.vejceNese(k.vejce) else T.vejce(k.vejce))
				elseif k.titul and Boj.etapa(k.patro).strazce then (if Gemy.videt() then T.vejceNahrada else T.vejceNikam) -- plna hnizda i naruc, server dal gemy navic
				elseif k.koruna then Texty.korunaZiskana(k.koruna, Boj.KORUN)
				elseif #k.mujTym > 1 and k.muj == 1 and #k.jehoTym > 1 and k.ja.zivoty < k.ja.maxZivoty then T.sam((Druhy.najit(k.ja.druh) :: Druhy.Druh).jmeno)
				elseif #k.mujTym > 1 and k.muj > 1 then T.stoji(#k.mujTym - k.muj + 1, #k.mujTym)
				else T.vyhra(k.ja.zivoty, k.ja.zivoty / math.max(k.ja.maxZivoty, 1))
			if k.odmena > 0 then
				pridat(k.odmena, nil, mince, function(f: Frame)
					Obrazky.nastav(f, "Zlato")
				end)
			end
			if k.gemy > 0 then
				pridat(k.gemy, nil, kameny, function(f: Frame)
					Obrazky.nastav(f, "Gemy")
				end)
			end
			if k.koruna then
				pridat(0, `{k.koruna}/{Boj.KORUN}`, {}, function(f: Frame)
					Obrazky.nastav(f, "Koruna")
				end)
			end
			if k.vejce then
				local druhVejce = Boj.etapa(k.patro).druh -- strazce dava vejce sveho druhu
				pridat(0, Texty.BOJ.vejce, {}, function(f: Frame)
					Obrazky.portret(f, druhVejce, true)
				end)
			end
			if k.klic then
				pridat(0, Texty.DUNGEON.klic, {}, function(f: Frame)
					CestaPribehu.klic(f, UDim2.fromScale(0.5, 0.5), 34, CestaPribehu.BARVY[Boj.etapa(k.patro).dungeon], true)
				end)
			end
			kreslitPostup(k)
			delka = 1.9 + #dlazdice * 0.3
		else
			local podil = math.clamp(zbylo / celkem, 0, 1)
			local strazce = Boj.etapa(k.patro).strazce and k.jeho == #k.jehoTym
			titul.Text = if podil <= 0.35 then T.tesne else Texty.PROHRA
			info.Text = T.prohra(podil)
			Obrazky.portret(zbytekPortret, k.souper.druh, false, if strazce then math.max(3, Druhy.faze(k.souper.level)) else Druhy.faze(k.souper.level))
			zbytekJmeno.Text = k.jmenoSoupere
			local procent = math.max(1, math.floor(podil * 100 + 0.5))
			zbytekText.Text = if #k.jehoTym > 1 then T.zbyvaTym(#k.jehoTym - k.jeho + 1, procent) else T.zbyva(procent)
			kreslitRadu(k)
			delka = 1.5
		end
		panel.Visible = true
		panel.Position = UDim2.fromOffset(0, y + VYSKA + 20)
		TweenService:Create(panel, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, y) }):Play()
		snimek()
	end

	return {
		ukazat = ukazat,
		snimek = snimek,
		bezi = function(): boolean
			return konec ~= nil and not hotovo
		end,
		dokoncit = function()
			if not hotovo then
				hotovo = true
				schovatLetky()
				snimek()
			end
		end,
		skryt = function()
			panel.Visible = false
			konec = nil
			hotovo = true
			schovatLetky()
			if herec then
				herec.model:Destroy()
				herec = nil
			end
		end,
		dal = dal,
	}
end

return VysledekSouboje
