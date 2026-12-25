--!strict
-- Konec souboje: panel misto karet utoku. Slaviciho nebo sediciho mazlicka je videt v arene a oba tymy nahore
-- v pruhu souboje, panel proto rika jen to ostatni. Vlevo jak to dopadlo a postup, uprostred odmeny (po prohre
-- jedna rada s obrazkem, client/RadaSouboje), vpravo kdo prijde priste a Continue.
-- Cely panel se kresli z jednoho casu, proto ho klepnuti kamkoli rovnou dokonci. O odmenach rozhodl server.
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
local RadaSouboje = require(script.Parent.RadaSouboje)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local VysledekSouboje = {}

VysledekSouboje.SIRKA, VysledekSouboje.VYSKA = 864, 136

export type Konec = {
	vyhra: boolean,
	patro: number,
	ja: Utoky.Bojovnik,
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

local SIRKA, VYSKA = VysledekSouboje.SIRKA, VysledekSouboje.VYSKA
local OKRAJ, OBSAH = 16, VYSKA - 32 -- okraj panelu a vyska obsahu
local STRED_X, STRED_W = 312, 328 -- odmeny nebo rada
local MINCI, GEMU = 12, 6 -- nejvic letajicich kousku
local LET = 0.5 -- jak dlouho mince leti

type Odmena = { celkem: number, popis: string?, letek: { Frame }, kresli: (f: Frame) -> () } -- popis nil = cislo se dopocita
type Dlazdice = { mera: UIScale, popis: TextLabel, od: number, kam: Vector2, celkem: number, pocitat: boolean, letek: { Frame }, videl: number }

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
	local vlevo = Enum.TextXAlignment.Left
	local panel = Styl.ram(rodic, "Result", 0, y, SIRKA, VYSKA, Styl.PANEL, Styl.ROH)
	panel.Visible = false
	Styl.stin(panel, 2.4)

	-- Vlevo: jak to dopadlo a postup (po prohre kolik zivotu jeste zbylo souperum)
	local titul = Styl.text(panel, "Title", OKRAJ, 12, 280, 32, 26, nil, vlevo)
	local info = Styl.text(panel, "Info", OKRAJ, 44, 280, 20, 16, Styl.TLUMENA, vlevo)
	local postupText = Styl.text(panel, "Progress", OKRAJ, 86, 280, 20, 16, nil, vlevo)
	local draha = Styl.ram(panel, "Bar", OKRAJ, 110, 280, 10, Styl.DRAHA, 5)
	local pruh = Styl.ram(draha, "Fill", 0, 0, 0, 0, Styl.ZELENA, 5)

	-- Uprostred: odmeny, nebo rada
	local odmeny = Styl.ram(panel, "Rewards", STRED_X, OKRAJ, STRED_W, OBSAH)
	local tip = Styl.ram(panel, "Tip", STRED_X, OKRAJ, STRED_W, OBSAH, Styl.KARTA, Styl.ROH)
	Styl.nastred(tip)
	local tipMera = mera(tip)
	local tipDlazdice = Styl.ram(tip, "Icon", 16, 16, 72, 72, Styl.VNITREK, 8)
	tipDlazdice.ClipsDescendants = true -- portret ma kolem mazlicka volny okraj, proto je vetsi nez dlazdice
	local tipObrazek = Obrazky.misto(tipDlazdice, UDim2.fromOffset(36, 36), 64)
	local tipNadpis = Styl.text(tip, "Label", 100, 10, 116, 20, 16, Styl.TLUMENA, vlevo)
	tipNadpis.Text = T.zkus
	local tipZnacky = Styl.ram(tip, "Badges", 220, 10, 96, 20)
	Styl.rada(tipZnacky, 4, Enum.HorizontalAlignment.Right)
	local tipText = Styl.text(tip, "Text", 100, 32, 216, 62, 17, nil, vlevo)
	tipText.TextWrapped = true
	tipText.TextYAlignment = Enum.TextYAlignment.Top

	-- Vpravo: kdo prijde priste a jedine tlacitko
	local dalsi = Styl.ram(panel, "Next", 656, OKRAJ, 192, 40)
	local dalsiDlazdice = Styl.ram(dalsi, "Icon", 0, 0, 40, 40, Styl.KARTA, 8)
	dalsiDlazdice.ClipsDescendants = true
	local dalsiPortret = Obrazky.misto(dalsiDlazdice, UDim2.fromOffset(20, 20), 52)
	local dalsiJmeno = Styl.text(dalsi, "Name", 48, 0, 144, 21, 17, nil, vlevo)
	local dalsiPopis = Styl.text(dalsi, "Label", 48, 20, 144, 20, 16, Styl.TLUMENA, vlevo)
	local dal = Styl.tlacitko(panel, "Continue", 656, 64, 192, 56, Styl.ZELENA, 26)
	dal.napis.Text = Texty.POKRACOVAT

	-- Letajici mince a gemy: vzniknou jednou a pouzivaji se porad dokola
	local function letky(pocet: number, klic: string): { Frame }
		local seznam: { Frame } = {}
		for i = 1, pocet do
			local f = Obrazky.misto(panel, UDim2.fromOffset(0, 0), 24)
			f.Name = "Fly" .. i
			f.ZIndex = 9
			f.Visible = false
			Obrazky.nastav(f, klic)
			seznam[i] = f
		end
		return seznam
	end
	local mince, kameny = letky(MINCI, "Zlato"), letky(GEMU, "Gemy")

	local od = 0 -- os.clock(), kdy se panel ukazal
	local hotovo = true -- vsechno uz doletelo
	local delka = 0
	local konec: Konec? = nil
	local dlazdice: { Dlazdice } = {}
	-- Pruh vlevo se z jednoho podilu presune na druhy
	local pruhZ, pruhNa, pruhOd = 0, 0, 0

	local function vycistit(ram: Frame)
		for _, prvek in ram:GetChildren() do
			if prvek:IsA("Frame") then
				prvek:Destroy()
			end
		end
	end
	local function schovatLetky()
		for _, seznam in { mince, kameny } do
			for _, f in seznam do
				f.Visible = false
			end
		end
	end

	-- Odmeny vyplni celou sirku: jedna nebo dve maji cislo vedle obrazku, vic jich ho ma pod nim
	local function kreslitOdmeny(seznam: { Odmena })
		vycistit(odmeny)
		table.clear(dlazdice)
		local pocet = #seznam
		local w = (STRED_W - 8 * (pocet - 1)) // math.max(pocet, 1)
		local vedle = pocet <= 2
		for i, o in seznam do
			local x = (i - 1) * (w + 8)
			local f = Styl.ram(odmeny, "Reward" .. i, x, 0, w, OBSAH, Styl.KARTA, Styl.ROH)
			Styl.nastred(f)
			local stred = if vedle then Vector2.new(w / 2 - 44, OBSAH / 2) else Vector2.new(w / 2, 40)
			o.kresli(Obrazky.misto(f, UDim2.fromOffset(stred.X, stred.Y), 48))
			local t = if vedle then Styl.text(f, "Text", w / 2 - 12, OBSAH / 2 - 16, 88, 32, 26, nil, vlevo) else Styl.text(f, "Text", 4, 70, w - 8, 24, 19)
			t.Text = o.popis or "+0"
			table.insert(dlazdice, {
				mera = mera(f), popis = t, od = 0.25 + (i - 1) * 0.35, kam = Vector2.new(STRED_X + x + stred.X, OKRAJ + stred.Y),
				celkem = o.celkem, pocitat = o.popis == nil, letek = o.letek, videl = 0,
			})
		end
	end

	local function kolikLeti(d: Dlazdice): number
		return math.min(#d.letek, d.celkem)
	end

	-- Kam dal: stejne misto, jinak prvni otevrene, jinak misto za mostem (jen jeho jmeno), nakonec koruny krale.
	-- Po vyhre je vlevo postup mista nebo koruny z odvet.
	local function kreslitPostup(k: Konec)
		local tahle = Boj.etapa(k.patro)
		local stary: Boj.Postup = k.postup or { dungeony = { 0, 0, 0 }, kralPadl = false }
		local ted: Boj.Postup = { dungeony = table.clone(stary.dungeony), kralPadl = stary.kralPadl or (tahle.kral and k.vyhra) }
		if k.vyhra and not tahle.kral then
			ted.dungeony[tahle.dungeon] = math.max(ted.dungeony[tahle.dungeon] or 0, tahle.patro)
		end
		local korun = if not tahle.kral or k.titul then 0 else k.koruna or Boj.KORUN
		if k.vyhra then
			local ma = if tahle.kral then korun else ted.dungeony[tahle.dungeon]
			local celkem = if tahle.kral then Boj.KORUN else Boj.PATER
			postupText.Text = if not tahle.kral then `{Boj.DUNGEONY[tahle.dungeon].jmeno} {ma} / {celkem}`
				elseif ma >= celkem then T.sampion
				else T.koruny(ma, celkem)
			-- Opakovana vyhra nad strazcem postup neposune
			local nove = not tahle.strazce or k.koruna ~= nil or (k.titul ~= nil and not tahle.kral)
			pruhNa = ma / celkem
			pruhZ = if nove then math.max(ma - 1, 0) / celkem else pruhNa
			pruh.BackgroundColor3 = Styl.ZELENA
		end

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
		Zivly.karta(dalsiDlazdice, if druh then druh.elementy[1] else "Voda", 8).ImageColor3 = Styl.TLUMENA:Lerp(Styl.INK, 0.25) -- jako v pruhu souboje
		Obrazky.portret(dalsiPortret, souper.druh, false, if etapa.strazce then math.max(3, Druhy.faze(souper.level)) else Druhy.faze(souper.level))
		dalsiJmeno.Text = if zamcene then Texty.ZRICENINY[etapa.dungeon] else etapa.jmeno or (if druh then druh.jmeno else "?")
		dalsiPopis.Text = if zamcene then `{T.dalsi} · {Texty.DUNGEON.zamceno}` else `{if k.vyhra then T.dalsi else T.odveta} · Lv {souper.level}`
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
		local ikona: string? = if r.co == "tym" then "Hvezda"
			elseif r.co == "vylihnout" then "Hnizdo"
			elseif r.co == "strike" then "Souboj"
			elseif r.co == "utok" and u then u.znak
			else nil
		if ikona then
			Zivly.prazdna(tipDlazdice, Styl.VNITREK)
			tipObrazek.Size = UDim2.fromOffset(52, 52)
			Obrazky.nastav(tipObrazek, ikona)
			if r.co == "utok" then
				Styl.znak(tipZnacky, "Dojo", 20, 1)
			end
			return
		end
		local druh = Druhy.najit(r.druh)
		Zivly.karta(tipDlazdice, if druh then druh.elementy[1] else "Voda", 8)
		tipObrazek.Size = UDim2.fromOffset(90, 90)
		local krmi = r.co == "krmit" or r.co == "rust"
		Obrazky.portret(tipObrazek, r.druh, false, if krmi or r.co == "jiny" or r.co == "doplnit" or r.co == "znovu" then Druhy.faze(r.level) else 3)
		if krmi then
			Styl.znak(tipZnacky, "bobule", 20, 1)
		elseif r.co == "zivel" or r.co == "krizit" then
			for i, zivel in r.zivly do
				Styl.znak(tipZnacky, zivel, 20, i)
			end
		end
	end

	local function snimek()
		local k = konec
		if not k or not panel.Visible then
			return
		end
		local t = if hotovo then 1000 else os.clock() - od
		if not hotovo and t >= delka then
			hotovo = true
			schovatLetky()
			t = 1000
		end
		local p = math.clamp((t - pruhOd) / 0.6, 0, 1)
		pruh.Size = UDim2.fromScale(pruhZ + (pruhNa - pruhZ) * (1 - (1 - p) ^ 3), 1)
		if not k.vyhra then
			tipMera.Scale = math.max(Scenka.pruzne((t - 0.9) / 0.3), 0.01)
			return
		end
		for _, d in dlazdice do
			local leti = kolikLeti(d)
			local prilet = d.od + 0.15 + LET
			local doba = math.max(leti - 1, 0) * 0.05 + 0.12
			local u = math.clamp((t - prilet) / doba, 0, 1)
			d.mera.Scale = math.max(Scenka.pruzne((t - d.od) / 0.28), 0.01)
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
					local z = Vector2.new(SIRKA / 2 + math.cos(i * 2.4) * 34, -150 + math.sin(i * 2.4) * 22)
					local pres = z + Vector2.new(math.cos(i * 2.4) * 120, -70)
					local misto = z:Lerp(pres, v):Lerp(pres:Lerp(d.kam, v), v)
					f.Position = UDim2.fromOffset(misto.X, misto.Y)
				end
			end
		end
	end

	local function vetaVyhry(k: Konec): string
		if k.vejce then
			return if k.vRuce then T.vejceNese(k.vejce) else T.vejce(k.vejce)
		elseif k.titul and Boj.etapa(k.patro).strazce then
			return if Gemy.videt() then T.vejceNahrada else T.vejceNikam -- plna hnizda i naruc, server dal gemy navic
		elseif k.koruna then
			return Texty.korunaZiskana(k.koruna, Boj.KORUN)
		elseif #k.mujTym > 1 and k.muj == 1 and #k.jehoTym > 1 and k.ja.zivoty < k.ja.maxZivoty then
			return T.sam((Druhy.najit(k.ja.druh) :: Druhy.Druh).jmeno)
		elseif #k.mujTym > 1 and k.muj > 1 then
			return T.stoji(#k.mujTym - k.muj + 1, #k.mujTym)
		end
		return T.vyhra(k.ja.zivoty, k.ja.zivoty / math.max(k.ja.maxZivoty, 1))
	end

	local function seznamOdmen(k: Konec): { Odmena }
		local seznam: { Odmena } = {}
		local function ikona(klic: string): (f: Frame) -> ()
			return function(f: Frame)
				Obrazky.nastav(f, klic)
			end
		end
		local etapa = Boj.etapa(k.patro)
		if k.odmena > 0 then
			table.insert(seznam, { celkem = k.odmena, popis = nil, letek = mince, kresli = ikona("Zlato") })
		end
		if k.gemy > 0 then
			table.insert(seznam, { celkem = k.gemy, popis = nil, letek = kameny, kresli = ikona("Gemy") })
		end
		if k.koruna then
			table.insert(seznam, { celkem = 0, popis = `{k.koruna}/{Boj.KORUN}`, letek = {}, kresli = ikona("Koruna") })
		end
		if k.vejce then
			table.insert(seznam, { celkem = 0, popis = Texty.BOJ.vejce, letek = {}, kresli = function(f: Frame)
				Obrazky.portret(f, etapa.druh, true) -- strazce dava vejce sveho druhu
			end })
		end
		if k.klic then
			table.insert(seznam, { celkem = 0, popis = Texty.DUNGEON.klic, letek = {}, kresli = function(f: Frame)
				CestaPribehu.klic(f, UDim2.fromScale(0.5, 0.5), 44, CestaPribehu.BARVY[etapa.dungeon], true)
			end })
		end
		return seznam
	end

	local function ukazat(k: Konec)
		konec = k
		od = os.clock()
		hotovo = GuiService.ReducedMotionEnabled
		schovatLetky()
		kreslitPostup(k)
		odmeny.Visible, tip.Visible = k.vyhra, not k.vyhra
		if k.vyhra then
			titul.Text = k.titul or Texty.VYHRA
			info.Text = vetaVyhry(k)
			kreslitOdmeny(seznamOdmen(k))
			delka = 1.9 + #dlazdice * 0.3
			pruhOd = delka - 0.8
		else
			local zbylo, celkem = 0, 0
			for _, b in k.jehoTym do
				zbylo += math.max(0, b.zivoty)
				celkem += b.maxZivoty
			end
			local podil = math.clamp(zbylo / math.max(celkem, 1), 0, 1)
			titul.Text = if podil <= 0.35 then T.tesne else Texty.PROHRA
			info.Text = T.prohra(podil)
			local procent = math.max(1, math.floor(podil * 100 + 0.5))
			postupText.Text = if #k.jehoTym > 1 then T.zbyvaTym(#k.jehoTym - k.jeho + 1, procent) else T.zbyva(procent)
			pruh.BackgroundColor3 = Styl.CERVENA
			pruhZ, pruhNa, pruhOd = 1, podil, 0.35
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
		end,
		dal = dal,
	}
end

return VysledekSouboje
