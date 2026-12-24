--!strict
-- HUD: zlato v rohu, vyber vydelku, menu a obchod s vajicky.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Utoky = require(ReplicatedStorage.Shared.Utoky)
local Stavba = require(script.Parent.Parent.Stavba)
local Zapas = require(script.Parent.Zapas)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local OknoBoj = require(script.Parent.Parent.OknoBoj)
local OknoHnizda = require(script.Parent.Parent.OknoHnizda)
local OknoObchod = require(script.Parent.Parent.OknoObchod)
local OknoPassy = require(script.Parent.Parent.OknoPassy)
local Mazlicci = require(script.Parent.Mazlicci)
local Milnik = require(script.Parent.Milnik)

local Hud = {}
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)

type StavLihne = { druh: string, zbyva: number, cas: number? } -- cas = celkova doba lihnuti (stare vejce ji nema)

type Stav = {
	habitaty: { { id: number, element: string, uroven: number, puvodni: boolean?, o: number, x: number, z: number, zlato: number, prijem: number, strop: number } },
	zahony: { { o: number, x: number, z: number, uroven: number? } },
	arena: { o: number, x: number, z: number }?, -- arena na souboje (nil = nestoji, bez ni se nebojuje)
	arenaZdarma: boolean?, -- hrac ma arenu v zasobe a postavi ji za 0
	chovna: { o: number, x: number, z: number }?, -- chovna na krizeni (nil = nestoji, bez ni se nekrizi)
	chovnaZdarma: boolean?, -- hrac ma chovnu v zasobe a postavi ji za 0
	ruiny: { [string]: { o: number, x: number, z: number, r: number? } }?, -- neobjevene ruiny areny a chovny (Stavby.RUINY)
	krizeni: { a: number, b: number, zbyva: number, cas: number, druh: string? }?, -- co bezi v chovne; druh az u hotoveho vejce
	zony: {number},
	mosty: {number}?, -- useky zastavenych mostu (Shared.Mosty); nil = stary server
	lihenStoji: boolean?, -- false = hrac si lihen jeste nepostavil
	startHotov: boolean?, -- false = hrac si jeste nevybral prvni vejce zdarma
	nese: string?, -- id druhu vejce v naruci
	zahonu: number?, -- kolik zahonu farmy stoji
	tvorove: { { id: number, druh: string, level: number, xp: number, domov: number } },
	lihen: StavLihne?,
	lihen2: StavLihne?,
	lihen3: StavLihne?,
	hnizd: number?, -- kolik hnizd hrad ma (nil = stary server)
	hrad: number?, -- kolik hnizd si hrac koupil za gemy
	hnizdo: number?, -- uroven rychlosti hnizd
	gemy: number?,
	nasbirano: number,
	prijem: number, -- zlato za sekundu
	jidlo: number,
	patro: number,
	kral: number?, -- koruny z odvet krale (0 az Boj.KORUN)
	farma: { { plodina: string, zbyva: number } },
	objevene: { [string]: boolean },
	skalky: { [string]: number }?, -- sekundy do noveho vejce na skalkach podle zivlu (Systems/Skalky); nil = stary server
}

local hrac = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local TMAVA = Color3.fromRGB(21, 36, 61)
local SEDA = Color3.fromRGB(39, 62, 92)
local ZELENA = Color3.fromRGB(36, 173, 105)
local VYPNUTA = Color3.fromRGB(110, 116, 130)

local stav: Stav? = nil
local bojuje = false -- okno Battle je pruh u dolniho okraje a kamera se diva do areny
local stavPrijat = 0 -- os.clock(), kdy stav prisel
local obnovovace: { () -> () } = {} -- funkce, ktere prekresli casti HUDu
local cekaRadaOstrova = false -- hrac dostal novy ostrov a rada o nem jeste nedobehla: stitek milniku pocka (T47)
local poStavu: { () -> () } = {} -- funkce, ktere se zavolaji, kdyz prijde novy stav

-- Prekresleni seznamu mazlicku (Collection, Breed, Battle) stoji desitky ms a zprava Stav chodi po kazdem
-- krmeni, vyberu zlata i sklizni. Kdyz obsah neni videt, jen si poznamename, ze je stary, a nakreslime
-- ho, az se ukaze. podpis() rika, z ceho obsah vznikl: se stejnym podpisem se znovu nekresli.
local function liny(rodic: GuiObject, kreslit: () -> (), podpis: (() -> string)?): () -> ()
	local stare = false
	local nakresleno: string? = nil
	local function videt(): boolean
		local p: Instance? = rodic
		while p and p:IsA("GuiObject") do
			if not (p :: GuiObject).Visible then
				return false
			end
			p = p.Parent
		end
		return true
	end
	local function zkusit()
		if not stare or not videt() then
			return
		end
		stare = false
		local novy = if podpis then podpis() else nil
		if novy ~= nil and novy == nakresleno then
			return
		end
		nakresleno = novy
		kreslit()
	end
	-- Okno i jeho zalozka se ukazuji zmenou Visible; v te chvili dokreslime, co mezitim zestaralo
	local p: Instance? = rodic
	while p and p:IsA("GuiObject") do
		(p :: GuiObject):GetPropertyChangedSignal("Visible"):Connect(zkusit)
		p = p.Parent
	end
	return function()
		stare = true
		zkusit()
	end
end

local function zaoblit(prvek: GuiObject, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = prvek
end

local function obrys(prvek: Instance, tloustka: number)
	local cara = Instance.new("UIStroke")
	cara.Color = TMAVA
	cara.Thickness = tloustka
	cara.Parent = prvek
end

local function text(rodic: Instance, velikost: number, zarovnani: Enum.TextXAlignment?): TextLabel
	local napis = Instance.new("TextLabel")
	napis.BackgroundTransparency = 1
	napis.FontFace = FONT
	napis.TextSize = velikost
	napis.TextColor3 = Color3.new(1, 1, 1)
	napis.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
	napis.Text = ""
	napis.Parent = rodic
	return napis
end

local function tlacitko(rodic: Instance, popis: string, barva: Color3): TextButton
	local t = Instance.new("TextButton")
	t.BackgroundColor3 = barva
	t.FontFace = FONT
	t.TextSize = 22
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = popis
	t.AutoButtonColor = true
	t.Parent = rodic
	zaoblit(t, 12)
	return t
end

-- Plocha pro prst (nalez z iPhonu 16, 20. 12.): na telefonu je HUD zmenseny a tlacitka vychazeji
-- mensi nez 40 px. Vzhled ani rozlozeni se nemeni. Tlacitko dostane kolem sebe pruhledne pruhy
-- Dotyk1 az Dotyk4 (nahore, dole, vlevo, vpravo), ktere delaji totez co ono, takze plocha pro prst
-- ma aspon 44 px v obou smerech (T45; do te doby 40). Jeji velikost v pixelech je v atributech DotykX a DotykY.
-- Pri meritku 1 (PC) pruhy vubec nevzniknou.
local PRST = 44
local PRES_RADEK = 3 -- o kolik px navrhu smi pruh nad a pod tlacitkem presahnout ramecek, ve kterem tlacitko lezi
type Dotyk = { tlacitko: GuiButton, akce: () -> (), pruhy: { TextButton }, dole: number?, nejmene: number? }
local dotyky: { Dotyk } = {}

-- nejvicDole = kolik px navrhu smi pruh pod tlacitkem nejvys mit (hned pod tlacitkem lezi jine
-- ovladani, ktere s nim nema spolecny ramecek). Co se nevejde dolu, prida se nahoru.
-- nejmene = nejmensi plocha v pixelech, kdyz ma byt vetsi nez PRST (okno My Pets a kniha maji 44).
local function prst(t: GuiButton, akce: () -> (), nejvicDole: number?, nejmene: number?)
	t.Activated:Connect(akce)
	table.insert(dotyky, { tlacitko = t, akce = akce, pruhy = {}, dole = nejvicDole, nejmene = nejmene })
end

-- okno = okno se zalozkami, celek = meritko celeho HUDu, vOkne = meritko obsahu okna
local function obnovitDotyky(okno: Frame, celek: number, vOkne: number)
	for i = #dotyky, 1, -1 do
		local d = dotyky[i]
		local t = d.tlacitko
		if t.Parent == nil then
			table.remove(dotyky, i) -- radek seznamu zanikl i s tlacitkem a pruhy
			continue
		end
		local m = if t:IsDescendantOf(okno) then vOkne else celek
		local velikost = t.AbsoluteSize
		local navicX, navicY = 0, 0
		if m < 0.999 and t.Visible and velikost.X >= 1 and velikost.Y >= 1 then
			local plocha = d.nejmene or PRST
			navicX = math.max(0, plocha - velikost.X) / m
			navicY = math.max(0, plocha - velikost.Y) / m
		end
		local pruhy = d.pruhy
		if navicX <= 0 and navicY <= 0 then
			for _, p in pruhy do
				p.Visible = false
			end
			continue
		end
		if #pruhy == 0 then
			for cislo = 1, 4 do
				local p = Instance.new("TextButton")
				p.Name = "Dotyk" .. cislo
				p.BackgroundTransparency = 1
				p.Text = ""
				p.AutoButtonColor = false
				p.ZIndex = t.ZIndex
				p.Parent = t
				-- Vypnute tlacitko (Active = false) nereaguje, jeho okraj take ne
				p.Activated:Connect(function()
					if t.Active then
						d.akce()
					end
				end)
				pruhy[cislo] = p
			end
		end
		-- Nahoru na cele body navrhu: UDim bere jen cela cisla a zlomek by odrizl, plocha pak mela 39 px misto 40
		local pulX, pulY = math.ceil(navicX / 2), math.ceil(navicY / 2)
		-- Tlacitko uvnitr vyssiho ramecku (radek seznamu, hnizdo, karta): pruh nad a pod nim presahne
		-- ramecek nejvys o PRES_RADEK, jinak by pruh dalsiho radku prekryl pruh nebo i tlacitko radku
		-- nad sebou (pozdejsi radek lezi vys). Tlacitko, ktere vyplnuje celou vysku rodice (rada plodin,
		-- dlazdice dole), sousedy nad sebou nema a zustava bez omezeni.
		local nahore, dole = pulY, pulY
		local rodic = t.Parent
		if rodic and rodic:IsA("GuiObject") and rodic.AbsoluteSize.Y > velikost.Y + 1 then
			local odVrchu = t.AbsolutePosition.Y - rodic.AbsolutePosition.Y
			local odSpodu = rodic.AbsoluteSize.Y - odVrchu - velikost.Y
			nahore = math.clamp(odVrchu / m + PRES_RADEK, 0, pulY)
			dole = math.clamp(odSpodu / m + PRES_RADEK, 0, pulY)
		end
		local nejvicDole = d.dole
		if nejvicDole and dole > nejvicDole then
			nahore += dole - nejvicDole
			dole = nejvicDole
		elseif nejvicDole and nahore < pulY then
			-- Nahore neni misto (tlacitko lezi u horniho okraje rodice): co chybi, prida se dolu az po povolenou mez
			dole = math.min(nejvicDole, dole + (pulY - nahore))
		end
		-- Vypnute tlacitko nema reagovat ani okrajem (ani kliknutim ve Zvuky)
		for _, p in pruhy do
			p.Active = t.Active
		end
		pruhy[1].Visible = nahore > 0
		pruhy[1].Position = UDim2.new(0, -pulX, 0, -nahore)
		pruhy[1].Size = UDim2.new(1, pulX * 2, 0, nahore)
		pruhy[2].Visible = dole > 0
		pruhy[2].Position = UDim2.new(0, -pulX, 1, 0)
		pruhy[2].Size = UDim2.new(1, pulX * 2, 0, dole)
		pruhy[3].Visible = navicX > 0
		pruhy[3].Position = UDim2.new(0, -pulX, 0, 0)
		pruhy[3].Size = UDim2.new(0, pulX, 1, 0)
		pruhy[4].Visible = navicX > 0
		pruhy[4].Position = UDim2.new(1, 0, 0, 0)
		pruhy[4].Size = UDim2.new(0, pulX, 1, 0)
		t:SetAttribute("DotykX", math.floor(velikost.X + navicX * m + 0.5))
		t:SetAttribute("DotykY", math.floor(velikost.Y + (nahore + dole) * m + 0.5))
	end
end

-- 1234567 -> "1,234,567"
local function sCarkami(cislo: number): string
	local vysledek = tostring(math.floor(cislo))
	while true do
		local novy, pocet = vysledek:gsub("^(%d+)(%d%d%d)", "%1,%2")
		vysledek = novy
		if pocet == 0 then
			return vysledek
		end
	end
end

local BARVA_GEMU = Color3.fromRGB(70, 210, 235)

local function mamGemu(): number
	local hodnota = hrac:GetAttribute("Gemy")
	return if typeof(hodnota) == "number" then hodnota else 0
end

local function zlato(): number
	local hodnota = hrac:GetAttribute("Zlato")
	return if typeof(hodnota) == "number" then hodnota else 0
end

-- Kolik sekund jeste zbyva do vylihnuti (nil = lihen je prazdna)
local function zbyvaV(lihen: StavLihne?): number?
	if not lihen then
		return nil
	end
	return math.max(0, math.ceil(lihen.zbyva - (os.clock() - stavPrijat)))
end

-- Kolik sekund zbyva do konce krizeni v chovne (nil = nic nebezi, 0 = vejce je hotove)
local function zbyvaKrizeni(): number?
	local s = stav
	local k = s and s.krizeni
	if not k then
		return nil
	end
	return math.max(0, math.ceil(k.zbyva - (os.clock() - stavPrijat)))
end

local MAX_HNIZD = 3

-- Vejce v hnizde cislo n
local function vHnizde(s: Stav, n: number): StavLihne?
	return if n == 1 then s.lihen elseif n == 2 then s.lihen2 elseif n == 3 then s.lihen3 else nil
end

-- Za kolik sekund bude hotove nejblizsi vejce (nil = vsechna hnizda jsou prazdna)
local function zbyvaLihnuti(): number?
	local s = stav
	local nejmene: number? = nil
	if s then
		for n = 1, MAX_HNIZD do
			local zbyva = zbyvaV(vHnizde(s, n))
			if zbyva and (not nejmene or zbyva < nejmene) then
				nejmene = zbyva
			end
		end
	end
	return nejmene
end

local function vajec(s: Stav): number
	local pocet = 0
	for n = 1, MAX_HNIZD do
		if vHnizde(s, n) then
			pocet += 1
		end
	end
	return pocet
end

local function mamPass(jmeno: string): boolean
	return hrac:GetAttribute("Pass_" .. jmeno) == true
end

-- Jmeno zivlu prvniho vejce, ktere hrac ma v hnizde (pro radu, jaky habitat postavit)
local function zivelVejce(s: Stav): string
	for n = 1, MAX_HNIZD do
		local vejce = vHnizde(s, n)
		local druh = vejce and Druhy.najit(vejce.druh)
		if druh then
			return Druhy.JMENA_ELEMENTU[druh.elementy[1]]
		end
	end
	return Druhy.JMENA_ELEMENTU.Ohen
end

-- Kolik hnizd hrad ukazuje (pocita server: vylepseni hradu, pass a hnizda, kde jeste lezi vejce)
local function pocetHnizd(): number
	local s = stav
	return if s and s.hnizd then math.clamp(s.hnizd, 1, MAX_HNIZD) else 1
end

-- Je nektere hnizdo volne?
local function volneHnizdo(): boolean
	local s = stav
	if not s then
		return false
	end
	for n = 1, pocetHnizd() do
		if not vHnizde(s, n) then
			return true
		end
	end
	return false
end

-- Vejde se dalsi vejce druhu `druh`? Potrebuje volne hnizdo a misto v habitatu jeho zivlu, ktere uz
-- neceka na jine vejce. Hrac bez habitatu smi vzdy, prvni habitat je zdarma (stejne pravidlo ma server).
-- druh = nil: staci, kdyz by se veslo vejce aspon jednoho zivlu (krizeni, vysledek urci server).
local function muzeVejce(druh: Druhy.Druh?): boolean
	local s = stav
	if not s or not volneHnizdo() then
		return false
	end
	if #s.habitaty == 0 then
		return true
	end
	local volno: { [number]: number } = {}
	for _, h in s.habitaty do
		volno[h.id] = Stavby.kapacita(h.uroven)
	end
	for _, tvor in s.tvorove do
		if volno[tvor.domov] then
			volno[tvor.domov] -= 1
		end
	end
	local function vzit(d: Druhy.Druh): boolean
		for _, h in s.habitaty do
			if volno[h.id] > 0 and Stavby.muzeBydlet(d, h.element) then
				volno[h.id] -= 1
				return true
			end
		end
		return false
	end
	for n = 1, MAX_HNIZD do
		local vejce = vHnizde(s, n)
		local d = vejce and Druhy.najit(vejce.druh)
		if d then
			vzit(d)
		end
	end
	if druh then
		return vzit(druh)
	end
	for _, zbyva in volno do
		if zbyva > 0 then
			return true
		end
	end
	return false
end

-- Zlato, ktere prave ceka v pokladnach habitatu (od posledniho stavu dopocitane podle prijmu a stropu)
local function cekaZlata(s: Stav): number
	local ubehlo = os.clock() - stavPrijat
	local celkem = s.nasbirano
	for _, h in s.habitaty do
		celkem += math.max(h.zlato, math.min(h.strop, h.zlato + ubehlo * h.prijem))
	end
	return math.floor(celkem)
end

-- Ma nektery habitat plnou pokladnu?
local function plnyHabitat(s: Stav): boolean
	local ubehlo = os.clock() - stavPrijat
	for _, h in s.habitaty do
		if h.prijem > 0 and h.zlato + ubehlo * h.prijem >= h.strop - 0.5 then
			return true
		end
	end
	return false
end

local function ramek(objekt: GuiObject, barva: Color3, sila: number): UIStroke
	local okraj = Instance.new("UIStroke")
	okraj.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	okraj.Color = barva
	okraj.Thickness = sila
	okraj.Parent = objekt
	return okraj
end

local function postavitZlato(gui: Frame, okno: Frame)
	local function pocitadlo(jmeno: string, nazev: string, obrazek: string, x: number, sirka: number, barva: Color3)
		local karta = Instance.new("Frame")
		karta.Name = jmeno
		karta.Position = UDim2.fromOffset(x, 12)
		karta.Size = UDim2.fromOffset(sirka, 46)
		karta.BackgroundColor3 = TMAVA
		karta.BackgroundTransparency = 0.06
		karta.Parent = gui
		zaoblit(karta, 13)
		ramek(karta, barva, 2)
		Obrazky.ikona(karta, obrazek, UDim2.fromOffset(25, 23), 36)
		local stitek = text(karta, 18) -- aspon 11 px i na nejmensim telefonu (iPhone SE: meritko 0,63)
		stitek.Size = UDim2.new(1, -56, 0, 18)
		stitek.Position = UDim2.fromOffset(46, 0)
		stitek.Text = nazev
		stitek.TextColor3 = barva
		local cislo = text(karta, 22)
		cislo.Name = "Cislo"
		cislo.Position = UDim2.fromOffset(46, 17)
		cislo.Size = UDim2.new(1, -56, 0, 25)
		cislo.Text = "0"
		Obrazky.limit(cislo, 22)
		return cislo
	end
	local mince = pocitadlo("Zlato", Texty.ZLATO, "Zlato", 16, 172, Color3.fromRGB(255, 202, 67))
	local jidlo = pocitadlo("Jidlo", Texty.JIDLO, "bobule", 198, 140, Color3.fromRGB(255, 112, 134))
	local gemy = pocitadlo("Gemy", Texty.GEMY, "Gemy", 348, 112, BARVA_GEMU)
	local function obnovit()
		mince.Text = sCarkami(zlato())
		gemy.Text = sCarkami(mamGemu())
	end
	hrac:GetAttributeChangedSignal("Zlato"):Connect(obnovit)
	hrac:GetAttributeChangedSignal("Gemy"):Connect(obnovit)
	obnovit()
	table.insert(poStavu, function()
		local s = stav
		if s then jidlo.Text = sCarkami(s.jidlo) end
	end)

	local vyber = tlacitko(gui, Texty.VYBRAT, ZELENA)
	vyber.Name = "Vybrat"
	vyber.Position = UDim2.fromOffset(16, 68)
	vyber.Size = UDim2.fromOffset(172, 44)
	Obrazky.limit(vyber, 21)
	vyber.Visible = false
	obrys(vyber, 2)
	-- Vsechno naraz sbira pass Collect All (zadani autora 20. 12.). Dokud pass neni zalozeny (ID 0), plati
	-- vsem. Bez passu ma tlacitko zamek a otevre zalozku Passes; sbira se kliknutim na ikony nad budovami
	-- (Controllers/Sber). Server hromadny sber bez passu odmitne (Tvorove.vybrat).
	local function smimSbiratVse(): boolean
		return (Config.PASSY :: { [string]: number }).SBER_VSEHO == 0 or mamPass("SBER_VSEHO")
	end
	local zamekSberu = Obrazky.ikona(vyber, "Zamek", UDim2.new(0, 22, 0.5, 0), 26)
	zamekSberu.Visible = false
	prst(vyber, function()
		if smimSbiratVse() then
			Sit.zprava("Vybrat"):FireServer()
			hrac:SetAttribute("SberVse", os.clock()) -- Controllers/Sber ukaze prilet k pocitadlum
		else
			Hud.otevrit("Passy")
		end
	end)

	local prijem = text(gui, 18, Enum.TextXAlignment.Left)
	prijem.Name = "Prijem"
	prijem.Position = UDim2.new(0, 24, 0, 118)
	prijem.Size = UDim2.fromOffset(166, 24)
	Obrazky.limit(prijem, 18)
	obrys(prijem, 2)

	table.insert(obnovovace, function()
		local s = stav
		local ceka = if s then cekaZlata(s) else 0
		-- Vysoky panel vybehu vlevo (telefon) by Collect a prijem z pulky zakryl: schovaji se s nim jako stitek milniku
		local panel = hrac:GetAttribute("PanelVybehu")
		local podPanelem = false
		if typeof(panel) == "Rect" then
			local odkud, velikost = vyber.AbsolutePosition, vyber.AbsoluteSize
			podPanelem = odkud.X < panel.Max.X and odkud.X + velikost.X > panel.Min.X and odkud.Y < panel.Max.Y and odkud.Y + velikost.Y + 34 * (velikost.Y / 44) > panel.Min.Y
		end
		if not s or (s.prijem <= 0 and ceka <= 0) or (okno.Visible and gui.Size.X.Offset < 1120 and gui.Size.Y.Offset < 740) or podPanelem then
			vyber.Visible = false
			prijem.Text = ""
			return
		end
		vyber.Visible = true
		local zamceno = not smimSbiratVse()
		zamekSberu.Visible = zamceno
		vyber.Text = `{if zamceno then "      " else ""}{Texty.VYBRAT} +{sCarkami(ceka)}`
		vyber.BackgroundColor3 = if zamceno then Color3.fromRGB(150, 110, 220) elseif ceka > 0 then ZELENA else VYPNUTA
		prijem.Text = Texty.zaMinutu(math.floor(s.prijem * 60 + 0.5))
	end)

	-- Stitek s dalsim milnikem souostrovi (Controllers/Milnik): pod prijmem za minutu, nebo na miste Collect,
	-- dokud neni co vybirat. Jen na pohled. Schova se s Collect (okno na male obrazovce), pri souboji, scene,
	-- mimo vlastni souostrovi a pod panelem vybehu; v Build je vypnuty cely HUD.
	local cilRam, ukazCil = Milnik.postavit(gui, { text = text, zaoblit = zaoblit })
	table.insert(obnovovace, function()
		local s = stav
		if not s then
			cilRam.Visible = false
			return
		end
		local maCo = ukazCil(s :: any)
		cilRam.Position = UDim2.fromOffset(16, if vyber.Visible then 148 else 68)
		local naOstrove = hrac:GetAttribute("NaOstrove")
		local doma = hrac:GetAttribute("VPristavu") ~= true and (naOstrove == nil or naOstrove == hrac:GetAttribute("Ostrov"))
		local maleOkno = okno.Visible and gui.Size.X.Offset < 1120 and gui.Size.Y.Offset < 740
		local hraciGui = hrac:FindFirstChildOfClass("PlayerGui")
		local scena = hraciGui ~= nil and (hraciGui:FindFirstChild("HatchScene") ~= nil or hraciGui:FindFirstChild("IslandScene") ~= nil)
		local panel = hrac:GetAttribute("PanelVybehu")
		local podPanelem = false
		if typeof(panel) == "Rect" then
			local odkud, velikost = cilRam.AbsolutePosition, cilRam.AbsoluteSize
			podPanelem = odkud.X < panel.Max.X and odkud.X + velikost.X > panel.Min.X and odkud.Y < panel.Max.Y and odkud.Y + velikost.Y > panel.Min.Y
		end
		cilRam.Visible = maCo and doma and not bojuje and not maleOkno and not scena and not podPanelem and not cekaRadaOstrova
	end)
end

local function portretySeznamu(rodic: Frame, seznam: ScrollingFrame, rozlozeni: UIListLayout): () -> ()
	-- Nejvyssi seznam ma 242 px, radek 52 + 6 px. Vejde se nejvyse 6 vcetne okraju.
	local portrety: {[number]: Frame} = {}
	local function prekreslit()
		if not rodic.Visible or not seznam.Visible then return end
		local y = seznam.AbsolutePosition.Y
		local konec = y + seznam.AbsoluteSize.Y
		local videt: {[number]: boolean} = {}
		for _, radek in seznam:GetChildren() do
			if not radek:IsA("Frame") then continue end
			local id = radek:GetAttribute("Druh")
			if typeof(id) ~= "string" then continue end
			local vrch = radek.AbsolutePosition.Y
			if vrch >= konec or vrch + radek.AbsoluteSize.Y <= y then continue end
			-- Staly slot podle poradi zabrani prekresleni vsech tvoru pri posunu o jeden radek.
			local slot = (radek.LayoutOrder - 1) % 6 + 1
			local f = portrety[slot]
			if not f then
				f = Obrazky.misto(radek, UDim2.new(0, 27, 0.5, 0), 52) -- stred vysky radku (radek 52: y 26)
				portrety[slot] = f
			end
			videt[slot] = true
			if f.Parent ~= radek then f.Parent = radek end
			local faze = radek:GetAttribute("Faze")
			Obrazky.portret(f, id, false, if typeof(faze) == "number" then faze else nil)
		end
		for i, f in portrety do
			if not videt[i] then f.Parent = nil end
		end
	end
	-- Pockame na dokonceni vymeny radku, nez portrety vratime do seznamu.
	local ceka = false
	local function naplanovat()
		if ceka then return end
		ceka = true
		task.defer(function()
			ceka = false
			prekreslit()
		end)
	end
	rozlozeni:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(naplanovat)
	seznam:GetPropertyChangedSignal("CanvasPosition"):Connect(naplanovat)
	seznam:GetPropertyChangedSignal("AbsoluteSize"):Connect(naplanovat)
	rodic:GetPropertyChangedSignal("Visible"):Connect(naplanovat)
	return function()
		for _, f in portrety do f.Parent = nil end
		naplanovat()
	end
end

-- Obsah okna Breed (zadani autora 20. 12.: "budovu na breedovani, kde das mazlicky a musis pockat").
-- Bez chovny karta s tlacitkem do Build. S chovnou vyber dvou rodicu a sance na druhy podle vzacnosti
-- (Shared.Krizeni), behem cekani odpocet bez prozrazeni druhu a nakonec tlacitko Collect egg.
-- O vsem rozhoduje server (Systems/Tvorove: krizit a vyzvednout), tady se jen ukazuje stav.
local function postavitKrizeni(rodic: Frame, stavetChovnu: () -> ())
	local FIALOVA = Color3.fromRGB(200, 90, 200)
	local rodice: { number } = {} -- id vybranych mazlicku
	local prekreslit: () -> ()

	local function najitTvora(s: Stav, id: number?): { id: number, druh: string, level: number, xp: number, domov: number }?
		for _, t in s.tvorove do
			if t.id == id then
				return t
			end
		end
		return nil
	end

	-- Karta "postav si chovnu": obrazek, cena a tlacitko do Build
	local bezChovny = Instance.new("Frame")
	bezChovny.Name = "NoDen"
	bezChovny.Size = UDim2.fromScale(1, 1)
	bezChovny.BackgroundColor3 = SEDA
	bezChovny.Visible = false
	bezChovny.Parent = rodic
	zaoblit(bezChovny, 14)
	Obrazky.ikona(bezChovny, "Chovna", UDim2.new(0.5, 0, 0, 78), 96)
	local nadpisChovny = text(bezChovny, 26)
	nadpisChovny.Name = "Title"
	nadpisChovny.Position = UDim2.new(0, 16, 0, 138)
	nadpisChovny.Size = UDim2.new(1, -32, 0, 34)
	Obrazky.limit(nadpisChovny, 26)
	local popisChovny = text(bezChovny, 17)
	popisChovny.Name = "Info"
	popisChovny.Position = UDim2.new(0, 40, 0, 172)
	popisChovny.Size = UDim2.new(1, -80, 0, 44)
	popisChovny.TextWrapped = true
	popisChovny.TextColor3 = Color3.fromRGB(190, 198, 220)
	popisChovny.Text = Texty.CHOVNA_POPIS
	local postavChovnu = tlacitko(bezChovny, Texty.STAVET_CHOVNU, FIALOVA)
	postavChovnu.Name = "BuildDen"
	postavChovnu.AnchorPoint = Vector2.new(0.5, 1)
	postavChovnu.Position = UDim2.new(0.5, 0, 1, -18)
	postavChovnu.Size = UDim2.fromOffset(240, 50)
	postavChovnu.TextSize = 24
	prst(postavChovnu, stavetChovnu)

	-- Horni panel: dva rodice, uprostred text nebo sance, vpravo tlacitko
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size = UDim2.new(1, 0, 0, 104)
	panel.BackgroundColor3 = SEDA
	panel.Parent = rodic
	zaoblit(panel, 14)
	local sloty: { { ramecek: Frame, otaznik: TextLabel, obr: Frame } } = {}
	for i, x in { 46, 142 } do
		local ramecek = Instance.new("Frame")
		ramecek.Name = "Parent" .. i
		ramecek.AnchorPoint = Vector2.new(0.5, 0.5)
		ramecek.Position = UDim2.fromOffset(x, 52)
		ramecek.Size = UDim2.fromOffset(68, 68)
		ramecek.BackgroundColor3 = TMAVA
		ramecek.Parent = panel
		zaoblit(ramecek, 12)
		local otaznik = text(ramecek, 30)
		otaznik.Size = UDim2.fromScale(1, 1)
		otaznik.TextColor3 = Color3.fromRGB(110, 124, 150)
		otaznik.Text = "?"
		local obr = Obrazky.misto(ramecek, UDim2.fromScale(0.5, 0.5), 62)
		sloty[i] = { ramecek = ramecek, otaznik = otaznik, obr = obr }
	end
	local srdce = Obrazky.ikona(panel, "Krizeni", UDim2.fromOffset(94, 52), 22)
	local vejceObr = Obrazky.misto(panel, UDim2.fromOffset(94, 52), 92)
	vejceObr.Name = "Egg"
	vejceObr.Visible = false
	local titulek = text(panel, 24, Enum.TextXAlignment.Left)
	titulek.Name = "Title"
	titulek.Position = UDim2.fromOffset(194, 10)
	titulek.Size = UDim2.new(1, -370, 0, 30)
	Obrazky.limit(titulek, 24)
	local popis = text(panel, 18, Enum.TextXAlignment.Left)
	popis.Name = "Info"
	popis.Position = UDim2.fromOffset(194, 38)
	popis.Size = UDim2.new(1, -370, 0, 44)
	popis.TextWrapped = true
	popis.TextYAlignment = Enum.TextYAlignment.Top
	popis.TextColor3 = Color3.fromRGB(190, 198, 220)
	local pruh = Instance.new("Frame")
	pruh.Name = "Progress"
	pruh.Position = UDim2.fromOffset(194, 82)
	pruh.Size = UDim2.new(1, -370, 0, 12)
	pruh.BackgroundColor3 = TMAVA
	pruh.BorderSizePixel = 0
	pruh.Parent = panel
	zaoblit(pruh, 6)
	local vyplnPruhu = Instance.new("Frame")
	vyplnPruhu.Name = "Fill"
	vyplnPruhu.Size = UDim2.fromScale(0, 1)
	vyplnPruhu.BackgroundColor3 = FIALOVA
	vyplnPruhu.BorderSizePixel = 0
	vyplnPruhu.Parent = pruh
	zaoblit(vyplnPruhu, 6)
	-- Sance: az ctyri druhy ve dvou radcich, barva podle vzacnosti
	local stitky: { TextLabel } = {}
	for i = 1, 4 do
		local stitek = text(panel, 18)
		stitek.Name = "Chance" .. i
		stitek.Position = UDim2.new(if i % 2 == 1 then 0 else 0.5, if i % 2 == 1 then 194 else 12, 0, if i <= 2 then 8 else 54)
		stitek.Size = UDim2.new(0.5, -190, 0, 42)
		stitek.BackgroundTransparency = 0
		stitek.BackgroundColor3 = TMAVA
		stitek.Visible = false
		zaoblit(stitek, 10)
		Obrazky.limit(stitek, 18)
		stitky[i] = stitek
	end
	local akce = tlacitko(panel, "", VYPNUTA)
	akce.Name = "Action"
	akce.AnchorPoint = Vector2.new(1, 0.5)
	akce.Position = UDim2.new(1, -12, 0.5, 0)
	akce.Size = UDim2.fromOffset(152, 60)
	akce.TextSize = 22
	Obrazky.limit(akce, 22)

	-- Seznam mazlicku k vyberu (jen kdyz se nic nekrizi)
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "Pets"
	seznam.Position = UDim2.fromOffset(0, 112)
	seznam.Size = UDim2.new(1, 0, 1, -112)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 6
	seznam.AutomaticCanvasSize = Enum.AutomaticSize.Y
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = rodic
	local radky = Instance.new("UIListLayout")
	radky.SortOrder = Enum.SortOrder.LayoutOrder
	radky.Padding = UDim.new(0, 6)
	radky.Parent = seznam
	local obnovitPortrety = portretySeznamu(rodic, seznam, radky)
	seznam:GetPropertyChangedSignal("Visible"):Connect(obnovitPortrety)
	-- Behem cekani je misto seznamu jen veta, co se deje
	local cekani = text(rodic, 26)
	cekani.Name = "Waiting"
	cekani.Position = UDim2.fromOffset(40, 112)
	cekani.Size = UDim2.new(1, -80, 1, -112)
	cekani.TextWrapped = true
	cekani.TextColor3 = Color3.fromRGB(190, 198, 220)
	cekani.Visible = false

	-- Sance pro vybranou dvojici. Stejne jako server: nejdriv druhy, ktere maji uz ted kde bydlet,
	-- a kdyz se nevejde zadny, vsechny (vejce pak pocka v chovne).
	local function sanceDvojice(s: Stav): { { id: string, procent: number } }
		local a, b = najitTvora(s, rodice[1]), najitTvora(s, rodice[2])
		local druhA = a and Druhy.najit(a.druh)
		local druhB = b and Druhy.najit(b.druh)
		if not druhA or not druhB then
			return {}
		end
		local vejdouSe = Krizeni.sance(druhA, druhB, function(id: string): boolean
			local d = Druhy.najit(id)
			return d ~= nil and muzeVejce(d)
		end)
		return if #vejdouSe > 0 then vejdouSe else Krizeni.sance(druhA, druhB)
	end

	-- Portret rodice ve slotu (nil = prazdny slot s otaznikem)
	local function ukazatRodice(i: number, tvor: { id: number, druh: string, level: number, xp: number, domov: number }?)
		local slot = sloty[i]
		slot.obr.Visible = tvor ~= nil
		slot.otaznik.Visible = tvor == nil
		if tvor then
			Obrazky.portret(slot.obr, tvor.druh, false, Druhy.faze(tvor.level))
		end
	end

	prst(akce, function()
		local s = stav
		if not s or not akce.Active then
			return
		end
		if s.krizeni then
			Sit.zprava("VyzvednoutVejce"):FireServer()
		elseif #rodice == 2 then
			Sit.zprava("Krizit"):FireServer(rodice[1], rodice[2])
			table.clear(rodice)
			prekreslit()
		end
	end)

	prekreslit = function()
		local s = stav
		if not s then
			return
		end
		-- Chovna se nekupuje: hrac ji objevi jako ruinu (N8). Tlacitko do Build ma jen stary profil se stavbou v zasobe.
		nadpisChovny.Text = if s.chovnaZdarma then Texty.chovnaChybi(0) else Texty.CHOVNA_RUINA
		popisChovny.Text = if s.chovnaZdarma then Texty.CHOVNA_POPIS else Texty.CHOVNA_RUINA_POPIS
		postavChovnu.Visible = s.chovnaZdarma == true
		-- Vybrani rodice musi porad existovat a byt dost stari
		for i = #rodice, 1, -1 do
			local t = najitTvora(s, rodice[i])
			if not t or t.level < Druhy.LEVEL_KRIZENI then
				table.remove(rodice, i)
			end
		end
		obnovitPortrety() -- portrety nejdriv pryc z radku, jinak by se znicily s nimi
		for _, stary in seznam:GetChildren() do
			if stary:IsA("Frame") then
				stary:Destroy()
			end
		end
		for poradi, tvor in s.tvorove do
			local druh = Druhy.najit(tvor.druh)
			if not druh then
				continue
			end
			local radek = Instance.new("Frame")
			radek.LayoutOrder = poradi
			-- Radek 68 + mezera 6: na telefonu (okno v meritku 0,56) vyjde plocha Pick pro prst na 40 px
			radek.Size = UDim2.new(1, -10, 0, 68)
			radek.BackgroundColor3 = SEDA
			radek.Parent = seznam
			zaoblit(radek, 12)
			radek:SetAttribute("Druh", druh.id)
			local faze = Druhy.faze(tvor.level)
			radek:SetAttribute("Faze", faze)
			local jmeno = text(radek, 22, Enum.TextXAlignment.Left)
			jmeno.Name = "Jmeno"
			jmeno.Position = UDim2.fromOffset(58, 7)
			jmeno.Size = UDim2.new(1, -210, 0, 28)
			Obrazky.limit(jmeno, 22)
			jmeno.Text = Texty.stitekTvora(faze, druh.jmeno, tvor.level)
			local zivly: { string } = {}
			for _, element in druh.elementy do
				table.insert(zivly, Druhy.JMENA_ELEMENTU[element])
			end
			local info = text(radek, 18, Enum.TextXAlignment.Left)
			info.Name = "Info"
			info.Position = UDim2.fromOffset(58, 37)
			info.Size = UDim2.new(1, -210, 0, 22)
			info.TextColor3 = Krizeni.popis(druh.id).barva
			info.Text = `{table.concat(zivly, " + ")} · {Krizeni.popis(druh.id).jmeno}`
			local vybrany = table.find(rodice, tvor.id)
			local mlade = tvor.level < Druhy.LEVEL_KRIZENI -- krizit se smi az junior, rozhoduje server
			local pick = tlacitko(radek, if mlade then Texty.dospejeNa(Druhy.LEVEL_KRIZENI) elseif vybrany then Texty.VYBRANY else Texty.VYBRAT_RODICE,
				if mlade then VYPNUTA elseif vybrany then FIALOVA else Color3.fromRGB(80, 86, 104))
			pick.Name = "Pick"
			pick.AnchorPoint = Vector2.new(1, 0.5)
			pick.Position = UDim2.new(1, -8, 0.5, 0)
			pick.Size = UDim2.fromOffset(132, 48)
			pick.TextSize = if mlade then 16 else 22
			if mlade then
				-- Sede a bez akce: neni registrovane pres prst, takze nereaguje ani pruh kolem
				pick.Active = false
				pick.AutoButtonColor = false
				pick.TextColor3 = Color3.fromRGB(190, 196, 212)
			else
				prst(pick, function()
					local kde = table.find(rodice, tvor.id)
					if kde then
						table.remove(rodice, kde)
					elseif #rodice < 2 then
						table.insert(rodice, tvor.id)
					end
					prekreslit()
				end)
			end
		end
		-- Sance vybrane dvojice
		local sance = if #rodice == 2 and not s.krizeni then sanceDvojice(s) else {}
		for i, stitek in stitky do
			local moznost = sance[i]
			local druh = if moznost then Druhy.najit(moznost.id) else nil
			stitek.Visible = druh ~= nil
			if moznost and druh then
				local vzacnost = Krizeni.popis(moznost.id)
				stitek.Text = Texty.sanceKrizeni(druh.jmeno, moznost.procent, vzacnost.jmeno)
				stitek.TextColor3 = vzacnost.barva
			end
		end
	end
	table.insert(poStavu, liny(rodic, prekreslit))

	-- Stav panelu se meni i s casem (odpocet), proto se obnovuje par krat za sekundu
	table.insert(obnovovace, function()
		local s = stav
		if not s then
			return
		end
		local maChovnu = s.chovna ~= nil
		local k = s.krizeni
		local zbyva = zbyvaKrizeni()
		bezChovny.Visible = not maChovnu
		panel.Visible = maChovnu
		seznam.Visible = maChovnu and not k
		cekani.Visible = maChovnu and k ~= nil
		if not maChovnu then
			return
		end
		local hotove = k ~= nil and zbyva == 0
		local ukazujeSance = stitky[1].Visible
		titulek.Visible = not ukazujeSance
		popis.Visible = not ukazujeSance
		pruh.Visible = k ~= nil and not hotove
		vejceObr.Visible = hotove
		srdce.Visible = not hotove
		for i, slot in sloty do
			slot.ramecek.Visible = not hotove
		end
		akce.Visible = not k or hotove
		if k and not hotove then
			-- Ceka se: rodice, odpocet a pruh. Druh vejce klient jeste nezna.
			ukazatRodice(1, najitTvora(s, k.a))
			ukazatRodice(2, najitTvora(s, k.b))
			titulek.Text = Texty.krizeniBezi(Texty.casLihnuti(zbyva or 0))
			popis.Text = ""
			vyplnPruhu.Size = UDim2.fromScale(math.clamp(1 - (zbyva or 0) / math.max(1, k.cas), 0, 1), 1)
			cekani.Text = Texty.KRIZENI_BEZI_POPIS
		elseif k then
			-- Hotovo: vejce jde vyzvednout, kdyz ma kam (stejne rozhoduje server)
			local druh = if k.druh then Druhy.najit(k.druh) else nil
			if druh then
				Obrazky.portret(vejceObr, druh.id, true)
			end
			local vejdeSe = druh ~= nil and muzeVejce(druh)
			titulek.Text = Texty.KRIZENI_HOTOVO
			popis.Text = if druh then `{druh.jmeno} · {Krizeni.popis(druh.id).jmeno}` else ""
			popis.TextColor3 = if druh then Krizeni.popis(druh.id).barva else Color3.fromRGB(190, 198, 220)
			cekani.Text = if vejdeSe or not druh then Texty.KRIZENI_HOTOVO_POPIS elseif not volneHnizdo() then Texty.KRIZENI_BEZ_HNIZDA else Texty.PLNO
			akce.Text = Texty.VYZVEDNOUT
			akce.Active = vejdeSe
			akce.BackgroundColor3 = if vejdeSe then ZELENA else VYPNUTA
		else
			-- Vyber: dva sloty s vybranymi, text nebo sance, tlacitko s cenou
			ukazatRodice(1, najitTvora(s, rodice[1]))
			ukazatRodice(2, najitTvora(s, rodice[2]))
			local dostZlata = zlato() >= Boj.CENA_KRIZENI
			titulek.Text = Texty.OKNO_KRIZENI
			popis.TextColor3 = Color3.fromRGB(190, 198, 220)
			popis.Text = if #rodice == 0 then Texty.KRIZENI_VYBER else Texty.KRIZENI_JESTE_JEDEN
			local jde = #rodice == 2 and dostZlata
			akce.Text = if #rodice == 2 and not dostZlata then Texty.KRIZENI_MALO_ZLATA else Texty.krizit(Boj.CENA_KRIZENI)
			akce.Active = jde
			akce.BackgroundColor3 = if jde then FIALOVA else VYPNUTA
		end
	end)
end

type ZpravaSouboje = {
	udalost: string,
	patro: number,
	ja: Utoky.Bojovnik,
	souper: Utoky.Bojovnik,
	dal: number?,
	mujNasobek: number?,
	dostal: number?,
	jehoNasobek: number?,
	mujTyp: string?,
	konec: string?,
	odmena: number?,
	vejce: string?,
	gemy: number?,
	titul: string?, -- veta po prvni vyhre nad strazcem (pribeh)
	vRuce: boolean?, -- vejce strazce se neveslo do hnizd, hrac ho nese
	koruna: number?, -- odveta krale: tahle vyhra dala korunu s timto cislem
	-- Naucene utoky (Shared.Utoky): prubeh kola a zvlastni utok, ktery souper udela priste
	jehoTyp: string?,
	jevy: { vynechal: boolean? }?,
	chysta: string?,
	udalost: string?,
}

-- Obsah okna Battle: vyber bojovnika a samotny souboj. Bez postavene areny (zadani autora 20. 12.)
-- je misto vyberu jedna karta, ktera vede do Build (stavetArenu). O souboji rozhoduje server.
-- Vyber bojovnika je samostatne okno (client/OknoBoj). doPruhu() ho vymeni za pruh souboje (false = hrac
-- okno mezitim zavrel), zpet() ho po souboji zase otevre.
local function postavitSouboj(rodic: Frame, doPruhu: () -> boolean, zpet: () -> ())
	local souboj: ZpravaSouboje? = nil

	-- 2) Souboj. Je videt v arene (Controllers/Zapas: podoby, skoky, cisla poskozeni), okno se proto
	-- zmensi na pruh u dolniho okraje: zivoty obou, posledni tah a dve velka tlacitka utoku.
	-- Kamera se po dobu souboje diva do areny (Zapas.sledovat).
	local arena = Instance.new("Frame")
	arena.Name = "Fight"
	arena.Size = UDim2.fromScale(1, 1)
	arena.BackgroundTransparency = 1
	arena.Visible = false
	arena.Parent = rodic

	local LEVY = 342 -- sirka leveho sloupce (zivoty a zapis); vpravo od nej jsou tlacitka
	local function panel(x: number): (Frame, (b: Boj.Bojovnik) -> ())
		local ramecek = Instance.new("Frame")
		ramecek.Position = UDim2.fromOffset(x, 0)
		ramecek.Size = UDim2.fromOffset(168, 52)
		ramecek.BackgroundColor3 = SEDA
		ramecek.Parent = arena
		zaoblit(ramecek, 12)
		local portret = Obrazky.misto(ramecek, UDim2.fromOffset(27, 26), 44)
		local jmeno = text(ramecek, 16, Enum.TextXAlignment.Left)
		jmeno.Position = UDim2.fromOffset(54, 4)
		jmeno.Size = UDim2.new(1, -60, 0, 20)
		Obrazky.limit(jmeno, 16)
		local pozadi = Instance.new("Frame")
		pozadi.Position = UDim2.fromOffset(54, 27)
		pozadi.Size = UDim2.new(1, -62, 0, 19)
		pozadi.BackgroundColor3 = TMAVA
		pozadi.Parent = ramecek
		zaoblit(pozadi, 8)
		local pruh = Instance.new("Frame")
		pruh.Size = UDim2.fromScale(1, 1)
		pruh.BackgroundColor3 = ZELENA
		pruh.Parent = pozadi
		zaoblit(pruh, 8)
		local cislo = text(pozadi, 16)
		cislo.Size = UDim2.fromScale(1, 1)
		cislo.ZIndex = 2
		-- strazce = jmeno strazce z pribehu (nil = druh a level jako u mazlicka)
		return ramecek, function(b: Boj.Bojovnik, strazce: string?)
			local druh = Druhy.najit(b.druh)
			Obrazky.portret(portret, b.druh, false)
			jmeno.Text = strazce or Texty.level(if druh then druh.jmeno else "?", b.level)
			jmeno.TextColor3 = if strazce then Color3.fromRGB(255, 210, 74) else Color3.new(1, 1, 1)
			local pomer = math.clamp(b.zivoty / b.maxZivoty, 0, 1)
			TweenService:Create(pruh, TweenInfo.new(0.25), { Size = UDim2.fromScale(pomer, 1) }):Play()
			pruh.BackgroundColor3 = if pomer > 0.5 then ZELENA elseif pomer > 0.2 then Color3.fromRGB(240, 180, 50) else Color3.fromRGB(230, 80, 80)
			cislo.Text = `{b.zivoty} / {b.maxZivoty}`
		end
	end
	local panelMuj, ukazMe = panel(0)
	local panelJeho, ukazSoupere = panel(174)

	local zapis = text(arena, 16)
	zapis.Name = "Log"
	zapis.TextWrapped = true
	zapis.TextColor3 = Color3.fromRGB(210, 216, 235)
	zapis.TextScaled = true
	zapis.RichText = true
	local pismoZapisu = Instance.new("UITextSizeConstraint")
	pismoZapisu.MaxTextSize = 16
	pismoZapisu.Parent = zapis

	-- Tlacitko utoku pres celou vysku pruhu: obrazek nahore, napis pod nim. Na telefonu ma i po
	-- zmenseni okna vic nez 40 px v obou smerech.
	local function utok(jmeno: string, x: number, popis: string, barva: Color3, klic: string): (TextButton, Frame)
		local t = tlacitko(arena, "", barva)
		t.Name = jmeno
		t.Position = UDim2.fromOffset(x, 0)
		t.Size = UDim2.new(0, 143, 1, 0)
		local obrazek = Obrazky.ikona(t, klic, UDim2.new(0.5, 0, 0, 44), 56)
		local napis = text(t, 20)
		napis.Name = "Caption"
		napis.Position = UDim2.new(0, 6, 1, -40)
		napis.Size = UDim2.new(1, -12, 0, 30)
		napis.Text = popis
		Obrazky.limit(napis, 20)
		return t, obrazek
	end
	local zakladni = utok("Strike", LEVY + 8, Texty.UTOK_ZAKLADNI, Color3.fromRGB(80, 150, 235), "Souboj")
	local element, zivel = utok("Element", LEVY + 157, Texty.UTOK_ELEMENT, Color3.fromRGB(235, 100, 90), "Ohen")
	-- Naucene utoky (Shared.Utoky): az dve dalsi tlacitka. Maji navic radek s ucinkem nebo poctem tahu,
	-- za ktere se nabiji, a ctyri tlacitka vedle sebe potrebuji sirsi pruh (SIRSI_PRUH). Mazlicek bez
	-- naucenych utoku ma pruh presne jako driv.
	local SIRSI_PRUH = 842
	type TlacitkoUtoku = { t: TextButton, znak: Frame, napis: TextLabel, ucinek: TextLabel, zivel: Frame, id: string, ceka: number, barva: Color3 }
	local tlacitkaUtoku: { TlacitkoUtoku } = {}
	local function pripravitUtok(t: TextButton, znak: Frame, id: string, barva: Color3): TlacitkoUtoku
		local ucinek = text(t, 16)
		ucinek.Name = "Effect"
		ucinek.Position = UDim2.new(0, 4, 1, -25)
		ucinek.Size = UDim2.new(1, -8, 0, 20)
		ucinek.TextColor3 = Color3.fromRGB(255, 246, 200)
		Obrazky.limit(ucinek, 16)
		return { t = t, znak = znak, napis = t:FindFirstChild("Caption") :: TextLabel, ucinek = ucinek, zivel = Obrazky.misto(t, UDim2.new(1, -15, 0, 15), 22), id = id, ceka = 0, barva = barva }
	end
	table.insert(tlacitkaUtoku, pripravitUtok(zakladni, zakladni:FindFirstChild("Art") :: Frame, "zakladni", zakladni.BackgroundColor3))
	table.insert(tlacitkaUtoku, pripravitUtok(element, zivel, "element", element.BackgroundColor3))
	for i = 1, Utoky.SLOTU do
		local t, znak = utok("Learned" .. i, LEVY, "", VYPNUTA, "Kombo")
		local z = pripravitUtok(t, znak, "", VYPNUTA)
		table.insert(tlacitkaUtoku, z)
		prst(t, function()
			if z.ceka <= 0 then
				Sit.zprava("SoubojUtok"):FireServer(z.id)
			end
		end)
	end
	local naucenych = 0
	local function ukazatUtoky(ja: Utoky.Bojovnik, konec: boolean)
		local seznam = ja.utoky or {}
		naucenych = #seznam
		local vic = naucenych > 0
		local krok = (SIRSI_PRUH - 78 - LEVY - 8) / (2 + naucenych)
		for i, z in tlacitkaUtoku do
			local n = seznam[i - 2]
			local u = if n then Utoky.najit(n.id) else nil
			z.t.Visible = not konec and (i <= 2 or u ~= nil)
			z.ucinek.Visible = vic
			z.zivel.Visible = u ~= nil and u.zivel ~= nil
			-- S vice utoky je na tlacitku i ucinek: mensi obrazek a jmeno na dva radky
			z.t.Position = UDim2.fromOffset(if vic then LEVY + 8 + (i - 1) * krok else LEVY + 8 + (i - 1) * 149, 0)
			z.t.Size = UDim2.new(0, if vic then krok - 6 else 143, 1, 0)
			z.znak.Position = UDim2.new(0.5, 0, 0, if vic then 27 else 44)
			z.znak.Size = UDim2.fromOffset(if vic then 40 else 56, if vic then 40 else 56)
			z.napis.TextWrapped = vic
			z.napis.Position = if vic then UDim2.new(0, 4, 0, 50) else UDim2.new(0, 6, 1, -40)
			z.napis.Size = if vic then UDim2.new(1, -8, 1, -76) else UDim2.new(1, -12, 0, 30)
			if n and u then
				z.id, z.ceka = n.id, n.ceka
				z.napis.Text = u.jmeno
				Obrazky.nastav(z.znak, u.znak)
				if u.zivel then
					Obrazky.nastav(z.zivel, u.zivel)
				end
				z.barva = if u.zivel then Druhy.BARVY_ELEMENTU[u.zivel]:Lerp(Color3.new(0, 0, 0), 0.3) else Color3.fromRGB(150, 104, 190)
				z.ucinek.Text = if n.ceka > 0 then Texty.utokCeka(n.ceka) else u.ucinek
			else
				z.ucinek.Text = if i == 1 then Texty.UTOK_JISTY else Texty.UTOK_ZIVLU
			end
			z.t.BackgroundColor3 = if z.ceka > 0 then VYPNUTA else z.barva
			z.t.AutoButtonColor = z.ceka <= 0
		end
	end
	local dal = tlacitko(arena, Texty.POKRACOVAT, ZELENA)
	dal.Name = "Continue"
	dal.AnchorPoint = Vector2.new(0, 0.5)
	dal.Position = UDim2.new(0, LEVY + 8, 0.5, 0)
	dal.Size = UDim2.fromOffset(292, 76)
	dal.TextSize = 26
	dal.Visible = false

	-- Pruh dole: okno si po dobu souboje vypujci jine rozmery a po nem je vrati
	local okno = rodic.Parent :: Frame
	local puvodni: { kotva: Vector2, pozice: UDim2, velikost: UDim2, obsahKde: UDim2, obsahJak: UDim2 }? = nil
	local hlidamListu = false
	local jePruh = false
	local kdePruh = UDim2.new()
	-- Okno si polohu prepocitava samo (zmena velikosti obrazovky): pruh se pak vrati dolu
	okno:GetPropertyChangedSignal("Position"):Connect(function()
		if jePruh and okno.Position ~= kdePruh then
			okno.Position = kdePruh
		end
	end)
	local function pruhDole(zapnout: boolean)
		jePruh = zapnout
		local plocha = okno.Parent
		local lista = plocha and plocha:FindFirstChild("Menu")
		if zapnout then
			if not puvodni then
				puvodni = { kotva = okno.AnchorPoint, pozice = okno.Position, velikost = okno.Size, obsahKde = rodic.Position, obsahJak = rodic.Size }
			end
			-- Nad dolni radou dlazdic; kdyz je schovana (telefon), az u okraje
			local odSpodu = 10
			if lista and lista:IsA("GuiObject") and lista.Visible then
				odSpodu = lista.Size.Y.Offset + 20
				if not hlidamListu then
					hlidamListu = true
					lista:GetPropertyChangedSignal("Visible"):Connect(function()
						if jePruh then
							pruhDole(true)
						end
					end)
				end
			end
			okno.AnchorPoint = Vector2.new(0.5, 1)
			kdePruh = UDim2.new(0.5, 0, 1, -odSpodu)
			okno.Position = kdePruh
			okno.Size = UDim2.fromOffset(if naucenych > 0 then SIRSI_PRUH else (puvodni :: any).velikost.X.Offset, 140)
			-- Vpravo nahore zustava krizek okna (zavrenim souboj konci)
			rodic.Position = UDim2.fromOffset(14, 12)
			rodic.Size = UDim2.new(1, -78, 1, -24)
		else
			local p = puvodni
			if p then
				okno.AnchorPoint = p.kotva
				okno.Position = p.pozice
				okno.Size = p.velikost
				rodic.Position = p.obsahKde
				rodic.Size = p.obsahJak
				puvodni = nil
			end
		end
		for _, jmeno in { "Nadpis", "Art" } do
			local hlavicka = okno:FindFirstChild(jmeno)
			if hlavicka and hlavicka:IsA("GuiObject") then
				hlavicka.Visible = not zapnout
			end
		end
	end

	local vArene = false
	local function doAreny(zapnout: boolean)
		if vArene ~= zapnout then
			vArene = zapnout
			bojuje = zapnout
			pruhDole(zapnout)
			Zapas.sledovat(zapnout)
		end
	end
	local function naVyber()
		souboj = nil
		arena.Visible = false
		doAreny(false)
	end

	prst(zakladni, function()
		Sit.zprava("SoubojUtok"):FireServer("zakladni")
	end)
	prst(element, function()
		Sit.zprava("SoubojUtok"):FireServer("element")
	end)
	prst(dal, function()
		Sit.zprava("SoubojKonec"):FireServer()
		naVyber()
		zpet()
	end)
	-- Zavrene okno nebo jina zalozka uprostred souboje: souboj konci a podoby z areny zmizi
	rodic:GetPropertyChangedSignal("Visible"):Connect(function()
		if not rodic.Visible and arena.Visible then
			Sit.zprava("SoubojKonec"):FireServer()
			naVyber()
		end
	end)

	Sit.zprava("Souboj").OnClientEvent:Connect(function(zprava: ZpravaSouboje)
		if not rodic.Visible and not doPruhu() then
			-- Okno se mezitim zavrelo: souboj nema kdo ridit, at v arene nikdo nezustane stat
			Sit.zprava("SoubojKonec"):FireServer()
			return
		end
		souboj = zprava
		arena.Visible = true
		ukazatUtoky(zprava.ja, zprava.konec ~= nil) -- pred pruhem: jeho sirka zavisi na poctu utoku
		doAreny(true)
		-- Strazce a kral maji v pruhu souboje i v zapisu tahu sve jmeno (nad hlavou v arene ho maji taky)
		local jmenoStrazce = Boj.jmenoSoupere(zprava.patro)
		ukazMe(zprava.ja)
		ukazSoupere(zprava.souper, jmenoStrazce)
		local mujDruh = Druhy.najit(zprava.ja.druh)
		if mujDruh then Obrazky.nastav(zivel, mujDruh.elementy[1]) end
		local jehoDruh = Druhy.najit(zprava.souper.druh)
		local radkyZapisu = {}
		local jevy = zprava.jevy
		if jevy and mujDruh and jehoDruh then
			-- Naucene utoky: radek rekne i jmeno utoku
			local function jmenoUtoku(id: string?): string
				local u = if id then Utoky.najit(id) else nil
				return if u then u.jmeno elseif id == "element" then Texty.UTOK_ELEMENT else Texty.UTOK_ZAKLADNI
			end
			table.insert(radkyZapisu, Texty.utokZasah(mujDruh.jmeno, jmenoUtoku(zprava.mujTyp), zprava.dal or 0, zprava.mujNasobek or 1))
			if jevy.vynechal then
				table.insert(radkyZapisu, `{jmenoStrazce or jehoDruh.jmeno}: {Texty.UTOK_OMRACEN}`)
			elseif zprava.jehoTyp then
				table.insert(radkyZapisu, Texty.utokZasah(jmenoStrazce or jehoDruh.jmeno, jmenoUtoku(zprava.jehoTyp), zprava.dostal or 0, zprava.jehoNasobek or 1))
			end
		elseif zprava.dal and mujDruh then
			table.insert(radkyZapisu, Texty.zasah(mujDruh.jmeno, zprava.dal, zprava.mujNasobek or 1))
		end
		if not jevy and zprava.dostal and jehoDruh then
			table.insert(radkyZapisu, Texty.zasah(jmenoStrazce or jehoDruh.jmeno, zprava.dostal, zprava.jehoNasobek or 1))
		end
		if zprava.udalost == "zacatek" then
			-- Pribeh: jedna veta, proc se tu bojuje
			table.insert(radkyZapisu, Boj.etapa(zprava.patro).uvod)
		end
		if zprava.konec == "vyhra" then
			table.insert(radkyZapisu, `{zprava.titul or Texty.VYHRA}  {Texty.odmena(zprava.odmena or 0)}`)
			if zprava.koruna then
				table.insert(radkyZapisu, Texty.korunaZiskana(zprava.koruna, Boj.KORUN))
			end
			if zprava.vejce then
				table.insert(radkyZapisu, if zprava.vRuce then Texty.vejceDoRuky(zprava.vejce) else Texty.vejceZdarma(zprava.vejce))
			elseif zprava.titul and Boj.etapa(zprava.patro).strazce then
				-- Prvni vyhra nad strazcem bez vejce: plna hnizda i naruc, server dal gemy navic
				table.insert(radkyZapisu, Texty.VEJCE_NAHRADA)
			end
			if zprava.gemy and zprava.gemy > 0 then
				table.insert(radkyZapisu, Texty.gemyZaVyhru(zprava.gemy))
			end
		elseif zprava.konec == "prohra" then
			table.insert(radkyZapisu, Texty.PROHRA)
			-- Jedna rada, co zkusit priste
			if mujDruh and jehoDruh then
				local kdo = jmenoStrazce or jehoDruh.jmeno
				table.insert(radkyZapisu, if zprava.mujTyp == "element" and Boj.nasobekElementu(mujDruh.elementy, jehoDruh.elementy) < 1 then Texty.radaOdolny(kdo)
					elseif Boj.nasobekElementu(jehoDruh.elementy, mujDruh.elementy) > 1 then Texty.radaSilny(kdo)
					else Texty.RADA_PO_PROHRE_ROST)
			end
		end
		local chysta = if zprava.chysta and not zprava.konec then Utoky.najit(zprava.chysta) else nil
		if chysta and jehoDruh then
			-- Souper priste pouzije zvlastni utok: hrac se muze kryt nebo ho omracit
			table.insert(radkyZapisu, `<font color="#FFDF4B">{Texty.utokChysta(jmenoStrazce or jehoDruh.jmeno, chysta.jmeno)}</font>`)
		end
		if #radkyZapisu == 0 then
			table.insert(radkyZapisu, Texty.SOUBOJ_ZACINA)
		end
		zapis.Text = table.concat(radkyZapisu, "\n")
		-- Po konci uz zivoty nejsou potreba (jsou nad bojovniky): vysledek dostane cely levy sloupec
		local konec = zprava.konec ~= nil
		panelMuj.Visible = not konec
		panelJeho.Visible = not konec
		zapis.Position = UDim2.fromOffset(0, if konec then 0 else 58)
		zapis.Size = UDim2.new(0, LEVY, 1, if konec then 0 else -58)
		pismoZapisu.MaxTextSize = if konec then 22 else 16
		-- Continue az po chvili, at je videt, jak souboj v arene dopadl
		dal.Visible = false
		if konec then
			task.delay(1.1, function()
				if souboj == zprava then
					dal.Visible = true
				end
			end)
		end
	end)
end

-- Otevre v okne zalozku podle jmena a necha ji otevrenou (nastavi postavitMenu). Pouziva ho karta
-- prazdneho hnizda (Shop) a vyzva u veze (Controllers/Hnizda pres Hud.otevrit).
local otevritOkno: ((jmeno: string) -> ())? = nil

local function postavitMenu(gui: Frame): Frame
	local vybratDomov: (hnizdo: number) -> ()
	local stavetArenu: () -> () -- zavre okno a otevre Build s umistovanim areny
	local stavetChovnu: () -> () -- totez pro chovnu
	local okno = Instance.new("Frame")
	okno.Name = "Okno"
	okno.AnchorPoint = Vector2.new(0.5, 0.5)
	okno.Position = UDim2.new(0.5, 0, 0.5, -16)
	okno.Size = UDim2.fromOffset(720, 400)
	okno.BackgroundColor3 = TMAVA
	okno.Active = true
	okno.ZIndex = 5
	okno.Visible = false
	okno.Parent = gui
	zaoblit(okno, 20)
	local okraj = ramek(okno, SEDA, 4)
	local symbol = Obrazky.misto(okno, UDim2.fromOffset(40, 34), 36)
	local mera = Instance.new("UIScale")
	mera.Parent = okno
	local lista: Frame -- dolni dlazdice, stavi se niz
	-- Na telefonu s nizkou obrazovkou se okno mezi horni pruh a dolni dlazdice veslo jen v meritku 0,84
	-- (na iPhonu 16 je to 0,56 skutecne velikosti a tlacitka i pismo byly drobne). Otevrene okno proto
	-- dlazdice schova a zabere i jejich misto. Zavira se krizkem, dlazdice se pak vrati.
	-- S mysi dlazdice zustavaji: z okna se da kliknout rovnou na jine.
	local function presDlazdice(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch and (gui.Size.Y.Offset - 164) / 400 < 0.95
	end
	-- Panel vybehu (Controllers/VybehPanel) hlasi svuj obdelnik. Se ctyrmi mazlicky je na telefonu vyssi
	-- nez misto nad dlazdicemi a cast z nich by zakryl (T45): dlazdice se pak schovaji jako pod oknem
	-- a vrati se, az hrac panel zavre.
	local function podPanelem(): boolean
		local panel = hrac:GetAttribute("PanelVybehu")
		if typeof(panel) ~= "Rect" or not lista then
			return false
		end
		local odkud, velikost = lista.AbsolutePosition, lista.AbsoluteSize
		return odkud.X < panel.Max.X and odkud.X + velikost.X > panel.Min.X and odkud.Y < panel.Max.Y and odkud.Y + velikost.Y > panel.Min.Y
	end
	local function meritkoOkna(): number
		local uzke = okno.Visible and presDlazdice()
		if lista then -- pri stavbe HUDu jeste neexistuje
			lista.Visible = not uzke and not Okna.zakryva() and not podPanelem()
		end
		okno.Position = UDim2.new(0.5, 0, 0.5, if uzke then 25 else -16)
		-- Pres dlazdice smi okno nepatrne prerust navrzenou velikost (iPhone 16: 1,045, skutecne 0,70)
		return math.clamp((gui.Size.Y.Offset - (if uzke then 82 else 164)) / 400, 0.5, if uzke then 1.05 else 1)
	end
	local animace: Tween? = nil
	gui:GetPropertyChangedSignal("Size"):Connect(function()
		if animace then animace:Cancel() end
		mera.Scale = meritkoOkna()
	end)

	local nadpis = text(okno, 32, Enum.TextXAlignment.Left)
	nadpis.Name = "Nadpis"
	nadpis.Position = UDim2.fromOffset(70, 12)
	nadpis.Size = UDim2.new(1, -96, 0, 44)

	local zavrit = tlacitko(okno, Texty.ZAVRIT, Color3.fromRGB(230, 80, 80))
	zavrit.Name = "Zavrit"
	zavrit.AnchorPoint = Vector2.new(1, 0)
	zavrit.Position = UDim2.new(1, -12, 0, 12)
	zavrit.Size = UDim2.fromOffset(44, 44)

	-- Kazda zalozka ma vlastni obsah
	local function novyObsah(jmeno: string): Frame
		local obsah = Instance.new("Frame")
		obsah.Name = jmeno
		obsah.Position = UDim2.fromOffset(24, 68)
		obsah.Size = UDim2.new(1, -48, 1, -92)
		obsah.BackgroundTransparency = 1
		obsah.Visible = false
		obsah.Parent = okno
		return obsah
	end
	-- Samostatna okna (client/Okna) maji tady jen dlazdici. Farmu a Sbirku stavi Controllers/Vyloha
	-- a Controllers/Mazlicci, ostatni client/OknoObchod, OknoBoj, OknoPassy a OknoHnizda. V Souboji zustal pruh boje.
	local prazdny = Instance.new("Frame")
	local zalozky = {
		{ jmeno = "Obchod", text = Texty.OBCHOD, barva = ZELENA, obsah = prazdny },
		{ jmeno = "Farma", text = Texty.FARMA, barva = Color3.fromRGB(200, 150, 60), obsah = prazdny },
		{ jmeno = "Sbirka", text = Texty.SBIRKA, barva = Color3.fromRGB(80, 150, 235), obsah = prazdny },
		{ jmeno = "Souboj", text = Texty.SOUBOJ, barva = Color3.fromRGB(235, 100, 90), obsah = novyObsah("Souboj") },
		{ jmeno = "Passy", text = Texty.PASSY, barva = Color3.fromRGB(150, 110, 220), obsah = prazdny },
		{ jmeno = "Hrad", text = Texty.HRAD, barva = Color3.fromRGB(60, 170, 200), obsah = prazdny },
		-- Okno Breed nema dlazdici v dolni liste: otevira se u chovny a tlacitkem ve sbirce
		{ jmeno = "Krizeni", text = Texty.OKNO_KRIZENI, barva = Color3.fromRGB(200, 90, 200), obsah = novyObsah("Krizeni") },
	}
	-- Okna My Pets a Farm jsou samostatna (client/Okna), odsud dostanou jen cestu do ostatnich oken
	Mazlicci.nastavit({
		otevrit = function(jmeno: string)
			if otevritOkno then
				otevritOkno(jmeno)
			end
		end,
		vejceVChovne = function(): boolean
			return zbyvaKrizeni() == 0
		end,
	})
	postavitKrizeni(zalozky[7].obsah, function()
		stavetChovnu()
	end)
	local okraje: {[string]: UIStroke} = {}
	local otevrene: string? = nil
	local prepnout: (jmeno: string?) -> ()
	function vybratDomov(hnizdo: number)
		prepnout(nil)
		Stavba.otevrit(true, hnizdo)
	end
	function stavetArenu()
		prepnout(nil)
		Stavba.otevritStavbu("arena")
	end
	function stavetChovnu()
		prepnout(nil)
		Stavba.otevritStavbu("chovna")
	end
	local function oznacit(jmeno: string?)
		for klic, cara in okraje do
			cara.Color = if klic == jmeno then Color3.fromRGB(255, 219, 88) else TMAVA
		end
	end
	-- Zalozka v tomhle okne (nil = zavrit)
	local function ukazat(jmeno: string?)
		local byloOtevrene = okno.Visible
		otevrene = jmeno
		oznacit(jmeno)
		for _, zalozka in zalozky do
			local aktivni = zalozka.jmeno == jmeno
			zalozka.obsah.Visible = aktivni
			if aktivni then
				nadpis.Text = zalozka.text
				okraj.Color = zalozka.barva
				Obrazky.nastav(symbol, zalozka.jmeno)
			end
		end
		okno.Visible = jmeno ~= nil
		local cil = meritkoOkna() -- take schova nebo vrati dolni dlazdice
		if okno.Visible and not byloOtevrene then
			if animace then animace:Cancel() end
			mera.Scale = cil * 0.94
			animace = TweenService:Create(mera, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Scale = cil })
			animace:Play()
		end
	end
	function prepnout(jmeno: string?)
		if jmeno == otevrene then jmeno = nil end
		if jmeno and jmeno ~= "Krizeni" then
			Okna.otevrit(jmeno) -- zbytek dokonci poZmene niz
		else
			Okna.zavrit()
			ukazat(jmeno)
		end
	end
	-- Samostatne okno se otevrelo (i klikem na farmu ve svete) nebo zavrelo
	Okna.poZmene(function(jmeno: string?)
		if jmeno then
			if okno.Visible then
				ukazat(nil)
			end
			otevrene = jmeno
		elseif not okno.Visible then
			otevrene = nil
		end
		oznacit(otevrene)
		meritkoOkna() -- schova nebo vrati dolni dlazdice
	end)
	-- Pruh pod krizkem nejvys 10: obsah okna zacina 12 pod nim a pruh by jinak prekryl horni radu tlacitek
	prst(zavrit, function()
		prepnout(nil)
	end, 10)
	otevritOkno = function(jmeno: string)
		if otevrene ~= jmeno then
			prepnout(jmeno)
		end
	end
	postavitSouboj(zalozky[4].obsah, function(): boolean
		if otevrene ~= "Souboj" or not Okna.jeOtevrene() then
			return false
		end
		Okna.zavrit()
		ukazat("Souboj")
		return true
	end, function()
		ukazat(nil)
		Okna.otevrit("Souboj")
	end)
	local function vejceTed(n: number): (string?, number?)
		local vejce = if stav then vHnizde(stav, n) else nil
		return if vejce then vejce.druh else nil, zbyvaV(vejce)
	end
	local function otevriJine(jmeno: string): () -> ()
		return function()
			if otevritOkno then
				otevritOkno(jmeno)
			end
		end
	end
	local kreslitObchod = OknoObchod.postavit({
		vejceV = vejceTed,
		pocetHnizd = pocetHnizd,
		volneHnizdo = volneHnizdo,
		muzeVejce = muzeVejce,
		zlato = zlato,
		vybratMisto = vybratDomov,
		hnizda = otevriJine("Hrad"),
		stavet = function()
			prepnout(nil)
			Stavba.otevrit(false)
		end,
	})
	local kreslitHnizda = OknoHnizda.postavit({
		vejce = function(n: number): OknoHnizda.Vejce?
			local vejce = if stav then vHnizde(stav, n) else nil
			return if vejce then { druh = vejce.druh, zbyva = math.max(0, vejce.zbyva - (os.clock() - stavPrijat)), cas = vejce.cas } else nil
		end,
		pocetHnizd = pocetHnizd,
		koupenoHnizd = function(): number
			return if stav then stav.hrad or 0 else 0
		end,
		rychlost = function(): number
			return if stav then stav.hnizdo or 0 else 0
		end,
		gemy = mamGemu,
		vybratMisto = vybratDomov,
		obchod = otevriJine("Obchod"),
	})
	local kreslitBoj = OknoBoj.postavit(function(): OknoBoj.Stav?
		return stav :: any
	end, function()
		stavetArenu()
	end)
	table.insert(obnovovace, kreslitObchod)
	table.insert(obnovovace, kreslitHnizda)
	table.insert(obnovovace, OknoPassy.postavit())
	table.insert(poStavu, kreslitBoj)

	lista = Instance.new("Frame")
	lista.Name = "Menu"
	lista.AnchorPoint = Vector2.new(0.5, 1)
	lista.Position = UDim2.new(0.5, 0, 1, -12)
	lista.Size = UDim2.fromOffset(7 * 104 + 6 * 8, 72)
	lista.BackgroundTransparency = 1
	lista.Parent = gui
	hrac:GetAttributeChangedSignal("PanelVybehu"):Connect(function()
		lista.Visible = not (okno.Visible and presDlazdice()) and not Okna.zakryva() and not podPanelem()
	end)
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.SortOrder = Enum.SortOrder.LayoutOrder
	rada.Padding = UDim.new(0, 8)
	rada.Parent = lista

	local function dlazdice(klic: string, nazev: string, barva: Color3, poradi: number): TextButton
		local t = tlacitko(lista, nazev, barva)
		t.Name = klic
		t.LayoutOrder = poradi
		t.Size = UDim2.fromOffset(104, 72)
		t.TextTransparency = 1
		okraje[klic] = ramek(t, TMAVA, 3)
		local prechod = Instance.new("UIGradient")
		prechod.Rotation = 90
		prechod.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.9, Color3.fromRGB(203, 212, 236)),
			ColorSequenceKeypoint.new(0.91, Color3.fromRGB(157, 168, 197)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(157, 168, 197)),
		})
		prechod.Parent = t
		-- Dva studsy po stranach znacky.
		for _, x in { 14, 90 } do
			local stud = Instance.new("Frame")
			stud.Size = UDim2.fromOffset(10, 9)
			stud.Position = UDim2.fromOffset(x - 5, 9)
			stud.BackgroundColor3 = barva:Lerp(Color3.new(1, 1, 1), 0.35)
			stud.Parent = t
			zaoblit(stud, 4)
			ramek(stud, barva:Lerp(TMAVA, 0.25), 1.5)
		end
		Obrazky.ikona(t, klic, UDim2.fromOffset(52, 23), 36)
		local napis = text(t, 18)
		napis.Position = UDim2.fromOffset(4, 42)
		napis.Size = UDim2.fromOffset(96, 22)
		napis.Text = nazev
		Obrazky.limit(napis, 18)
		obrys(napis, 2)
		return t
	end
	local stavet = dlazdice("Build", Texty.STAVET, Color3.fromRGB(28, 178, 181), 0)
	prst(stavet, function()
		prepnout(nil)
		Stavba.otevrit(false)
	end)
	local function oznaceni(t: TextButton): TextLabel
		local odznak = text(t, 20)
		odznak.Name = "Ready"
		odznak.Size = UDim2.fromOffset(26, 26)
		odznak.Position = UDim2.new(1, -26, 0, -9)
		odznak.Text = "!"
		odznak.TextColor3 = TMAVA
		odznak.BackgroundTransparency = 0
		odznak.BackgroundColor3 = Color3.fromRGB(255, 222, 77)
		odznak.ZIndex = 3
		odznak.Visible = false
		zaoblit(odznak, 13)
		ramek(odznak, TMAVA, 2)
		return odznak
	end
	local odznaky: {[string]: TextLabel} = {}
	for poradi, zalozka in zalozky do
		if zalozka.jmeno == "Krizeni" then
			continue
		end
		local t = dlazdice(zalozka.jmeno, zalozka.text, zalozka.barva, poradi)
		if zalozka.jmeno == "Hrad" or zalozka.jmeno == "Farma" or zalozka.jmeno == "Sbirka" then
			odznaky[zalozka.jmeno] = oznaceni(t)
		end
		prst(t, function()
			prepnout(zalozka.jmeno)
		end)
	end
	table.insert(obnovovace, function()
		local s = stav
		if not s then return end
		local sklizen = false
		for _, pole in s.farma do
			if pole.plodina ~= "" and pole.zbyva <= os.clock() - stavPrijat then
				sklizen = true
				break
			end
		end
		odznaky.Farma.Visible = sklizen
		odznaky.Hrad.Visible = zbyvaLihnuti() == 0
		-- V chovne ceka hotove vejce, nebo v knize sbirky pribyl novy druh
		odznaky.Sbirka.Visible = zbyvaKrizeni() == 0 or Mazlicci.novinka()
	end)
	return okno
end

-- Otevre okno se zalozkou podle jmena ("Hrad" = hnizda). Kdyz uz otevrena je, necha ji byt.
function Hud.otevrit(jmeno: string)
	if otevritOkno then
		otevritOkno(jmeno)
	end
end

-- Vyzva u chovny (Controllers/ChovnaVyzva): hotove vejce, ktere ma kam jit, rovnou posle do hnizda
-- (rozhoduje server), jinak otevre okno Breed.
function Hud.vyzvaChovny()
	local s = stav
	local k = s and s.krizeni
	local druh = if k and k.druh then Druhy.najit(k.druh) else nil
	if druh and zbyvaKrizeni() == 0 and muzeVejce(druh) then
		Sit.zprava("VyzvednoutVejce"):FireServer()
	else
		Hud.otevrit("Krizeni")
	end
end

function Hud.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.ResetOnSpawn = false
	gui.Parent = hrac:WaitForChild("PlayerGui")

	Stavba.start(gui)
	local plocha = Instance.new("Frame")
	plocha.BackgroundTransparency = 1
	plocha.Parent = gui
	local meritko = Instance.new("UIScale")
	meritko.Parent = plocha
	local function prizpusobit()
		local velikost = gui.AbsoluteSize
		local pomer = math.clamp(math.min(velikost.X / 790, velikost.Y / 500), 0.25, 1)
		meritko.Scale = pomer
		plocha.Size = UDim2.fromOffset(velikost.X / pomer, velikost.Y / pomer)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit)
	prizpusobit()
	local okno = postavitMenu(plocha)
	postavitZlato(plocha, okno)
	-- Plochy pro prst kolem malych tlacitek: jen kdyz je HUD zmenseny (telefon), viz prst()
	local meraOkna = okno:FindFirstChildOfClass("UIScale")
	table.insert(obnovovace, function()
		local celek = meritko.Scale
		obnovitDotyky(okno, celek, celek * (if meraOkna then meraOkna.Scale else 1))
	end)

	-- Cesta na verejne molo a zpet (vpravo nahore)
	local cesta = tlacitko(plocha, Texty.PRISTAV, Color3.fromRGB(57, 142, 137))
	cesta.Name = "Cesta"
	cesta.AnchorPoint = Vector2.new(1, 0)
	cesta.Position = UDim2.new(1, -16, 0, 12)
	cesta.Size = UDim2.fromOffset(150, 46)
	cesta.TextSize = 24
	local lod = Obrazky.vedle(cesta, "Pristav", 36)
	ramek(cesta, TMAVA, 2)
	-- Mimo vlastni souostrovi (molo, navsteva) vede tlacitko domu
	local function jsemDoma(): boolean
		local naOstrove = hrac:GetAttribute("NaOstrove")
		return hrac:GetAttribute("VPristavu") ~= true and (naOstrove == nil or naOstrove == hrac:GetAttribute("Ostrov"))
	end
	prst(cesta, function()
		Sit.zprava("Cestovat"):FireServer(if jsemDoma() then "pristav" else "domov")
	end)
	table.insert(obnovovace, function()
		cesta.Text = if jsemDoma() then Texty.PRISTAV else Texty.DOMU
		Obrazky.nastav(lod, if jsemDoma() then "Pristav" else "Domu")
	end)

	-- Tutorial: jedna rada podle toho, co hrac jeste neudelal
	local rada = Instance.new("Frame")
	rada.Name = "Rada"
	rada.Parent = plocha
	local obrazekRady = Obrazky.misto(rada, UDim2.fromOffset(28, 28), 36)
	local pokyn = text(rada, 19)
	pokyn.Size = UDim2.new(1, -68, 1, -6)
	pokyn.Position = UDim2.fromOffset(52, 3)
	rada.AnchorPoint = Vector2.new(0.5, 0)
	pokyn.TextWrapped = true
	rada.Position = UDim2.new(0.5, 12, 0, 68)
	local function sirkaRady()
		rada.Size = UDim2.fromOffset(math.clamp(plocha.Size.X.Offset - 400, 360, 540), 56)
	end
	plocha:GetPropertyChangedSignal("Size"):Connect(sirkaRady)
	sirkaRady()
	Obrazky.limit(pokyn, 19)
	rada.BackgroundTransparency = 0 -- plny podklad: cedule parcel a jmenovky ze sveta skrz radu neprosvitaji
	rada.BackgroundColor3 = TMAVA
	rada.Visible = false
	zaoblit(rada, 14)
	-- Stejna znacka v napovede i na tlacitku, ktere hrac hleda.
	local obrazkyRad: {[string]: string} = {
		[Texty.RADA_VEZMI_VEJCE] = "Hnizdo",
		[Texty.RADA_NES_DONES] = "Hrad",
		[Texty.RADA_NES_PLNO] = "Hrad",
		[Texty.RADA_KUP_VEJCE] = "Obchod",
		[Texty.RADA_LIHNE_SE_ZAHON] = "Build",
		[Texty.RADA_LIHNE_SE] = "Farma",
		[Texty.RADA_VYLIHNI] = "Hrad",
		[Texty.RADA_BOJUJ] = "Souboj",
		[Texty.RADA_NAKRM] = "Sbirka",
		[Texty.RADA_SKALKY] = "Hnizdo",
		[Texty.RADA_SKLID] = "Farma",
		[Texty.RADA_ROSTE] = "Zlato",
		[Texty.RADA_ZAHON] = "Build",
		[Texty.RADA_ZASAD] = "Farma",
		[Texty.PLNY_HABITAT] = "Zlato",
		[Texty.RADA_PRISTAV] = "Pristav",
	}
	-- Ma mazlicek druhu `druh` volne misto v habitatu sveho zivlu? (Vejce v ostatnich hnizdech se nepocitaji.)
	local function maDomov(s: Stav, druh: Druhy.Druh): boolean
		local volno: { [number]: number } = {}
		for _, h in s.habitaty do
			volno[h.id] = Stavby.kapacita(h.uroven)
		end
		for _, tvor in s.tvorove do
			if volno[tvor.domov] then
				volno[tvor.domov] -= 1
			end
		end
		for _, h in s.habitaty do
			if volno[h.id] > 0 and Stavby.muzeBydlet(druh, h.element) then
				return true
			end
		end
		return false
	end
	-- Jak jde zlato z pokladen vybrat: "vse" tlacitkem Collect (pass Collect All, nebo dokud pass neexistuje),
	-- "mince" kliknutim na minci nad vybehem, "" kdyz bez passu zadna mince jeste nestoji (server ji postavi
	-- az od prahu, Tvorove.hromadka). Rada pak neposila na zamcene tlacitko.
	local function zpusobSberu(): string
		if (Config.PASSY :: { [string]: number }).SBER_VSEHO == 0 or mamPass("SBER_VSEHO") then
			return "vse"
		end
		local ostrovy = workspace:FindFirstChild("Ostrovy")
		local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
		if ostrov then
			for _, slozka in ostrov:GetDescendants() do
				if slozka.Name == "Coin" and slozka.Parent and string.sub(slozka.Parent.Name, 1, 8) == "Habitat_" then
					return "mince"
				end
			end
		end
		return ""
	end
	-- Cil, na ktery hrac nema dost zlata v penezence: kdyz uz ho ma v pokladnach, staci vybrat, jinak setrit
	local setriSe = false -- posledni rada jen rika "setri na ...": hrac ceka na zlato a nema co delat
	local function setrit(s: Stav, cena: number, co: string): (string?, string?)
		if zlato() + cekaZlata(s) >= cena then
			local jak = zpusobSberu()
			if jak == "vse" then
				return Texty.radaVyber(co), "Zlato"
			elseif jak == "mince" then
				return Texty.radaVyberMince(co), "Zlato"
			end
			setriSe = true
			return Texty.RADA_MINCE_BRZY, "Zlato"
		end
		setriSe = true
		return Texty.radaSetri(co, cena), "Zlato"
	end
	-- Vejde se stavba `typ` nekam na zem v rozlozeni `r`? Prochazi stejnou mrizku jako nahled ve Stavbe (najitMisto)
	-- a jako on chce misto, ktere necha volno pred dvermi areny a chovny (Stavby.volnoPredDvermi).
	-- "ano" = misto je hned, "uklid" = bylo by po odklizeni neporadku na vlastni zemi, "zeme" = je potreba dalsi parcela.
	-- U "uklid" vraci i kusy, ktere prekazi na miste, kde jich je nejmin (pri shode bliz hradu): ty rada rozsviti.
	-- Kdyz volno u dveri nejde zaridit ani uklidem a stavba se pritom nekam vejde, je to "ano" (hrac nesmi uviznout).
	local STRED_HLEDANI = Vector2.new(-12, -12) -- odtud radi mista i nahled ve Stavbe
	local function hledatMisto(r: any, typ: string): (string, { Stavby.Kus })
		local volne = table.clone(r) :: any
		volne.zony = table.clone(r.zony)
		for i, stavZony in volne.zony do
			if stavZony > 0 then
				volne.zony[i] = 0
			end
		end
		local nouzove = false
		local uDveri: { Stavby.Kus }? = nil -- nejlepsi misto, kde po uklidu zustane volno u dveri
		local uDveriDaleko = math.huge
		local jakekoli: { Stavby.Kus }? = nil -- nejlepsi misto, kam se stavba po uklidu aspon vejde
		local jakekoliDaleko = math.huge
		for o = 1, #Config.OSTROVY do -- na ostrove, ktery hrac nema, `lze` nic nepovoli
			for x = -70, 70, 2 do
				for z = -70, 70, 2 do
					if not Stavby.lze(volne, typ, o, x, z) then
						continue
					end
					local hned = Stavby.lze(r, typ, o, x, z)
					if hned and Stavby.volnoPredDvermi(r, typ, o, x, z) then
						return "ano", {}
					end
					nouzove = nouzove or hned
					local dvere = Stavby.volnoPredDvermi(volne, typ, o, x, z)
					if dvere or not hned then
						local kusy = Stavby.kusyVCeste(r, typ, o, x, z)
						local daleko = (o - 1) * 1000 + (Vector2.new(x, z) - STRED_HLEDANI).Magnitude
						if dvere then
							if not uDveri or #kusy < #uDveri or (#kusy == #uDveri and daleko < uDveriDaleko) then
								uDveri, uDveriDaleko = kusy, daleko
							end
						elseif not jakekoli or #kusy < #jakekoli or (#kusy == #jakekoli and daleko < jakekoliDaleko) then
							jakekoli, jakekoliDaleko = kusy, daleko
						end
					end
				end
			end
		end
		if uDveri then
			return "uklid", uDveri
		elseif nouzove then
			return "ano", {}
		elseif jakekoli then
			return "uklid", jakekoli
		end
		return "zeme", {}
	end
	-- Hledani projde tisice mist a rada se obnovuje casto, proto si vysledek pamatuje, dokud se rozlozeni nezmeni.
	-- koupena = parcela, kterou si hrac teprve koupi: jak by to dopadlo s ni (plna neporadku).
	local pametMista: { [string]: { kde: string, kusy: { Stavby.Kus } } } = {}
	local otiskMista = ""
	local function kdeStavet(s: Stav, typ: string, koupena: number?): (string, { Stavby.Kus })
		local casti = { table.concat(s.zony, ",") }
		for _, h in s.habitaty do
			table.insert(casti, `h{h.o}:{h.x}:{h.z}:{h.uroven}`)
		end
		for _, m in s.zahony do
			table.insert(casti, `z{m.o}:{m.x}:{m.z}`)
		end
		local arena, chovna = s.arena, s.chovna
		table.insert(casti, if arena then `a{arena.o}:{arena.x}:{arena.z}` else "a")
		table.insert(casti, if chovna then `c{chovna.o}:{chovna.x}:{chovna.z}` else "c")
		table.insert(casti, tostring(s.startHotov))
		local otisk = table.concat(casti, "|")
		if otisk ~= otiskMista then
			otiskMista = otisk
			table.clear(pametMista)
		end
		local klic = if koupena then `{typ}+{koupena}` else typ
		local znam = pametMista[klic]
		if znam then
			return znam.kde, znam.kusy
		end
		local r = s :: any
		if koupena then
			r = table.clone(s) :: any
			r.zony = table.clone(s.zony)
			r.zony[koupena] = Zony.PLNA
		end
		local kde, kusy = hledatMisto(r, typ)
		pametMista[klic] = { kde = kde, kusy = kusy }
		return kde, kusy
	end
	-- Kusy neporadku, ktere rada prave chce odklidit, sviti (jen u tohoto hrace). Ostatni kusy nechava byt.
	local svitici: { [Instance]: Highlight } = {}
	local kusyRady: { Stavby.Kus } = {}
	local function oznacitKusy()
		local chci: { [Instance]: boolean } = {}
		if #kusyRady > 0 then
			local cislo = hrac:GetAttribute("Ostrov")
			local ostrovy = workspace:FindFirstChild("Ostrovy")
			local model = if ostrovy and typeof(cislo) == "number" then ostrovy:FindFirstChild("Ostrov_" .. cislo) else nil
			local obsah = model and model:FindFirstChild("Obsah")
			local zonyVeSvete = obsah and obsah:FindFirstChild("Zones")
			if zonyVeSvete then
				for _, k in kusyRady do
					local zona = zonyVeSvete:FindFirstChild("Zone_" .. k.zona)
					local vec = zona and zona:FindFirstChild("Junk_" .. k.kus)
					if vec then
						chci[vec] = true
					end
				end
			end
		end
		for vec, svetlo in svitici do
			if not chci[vec] or svetlo.Parent == nil then
				svetlo:Destroy()
				svitici[vec] = nil
			end
		end
		for vec in chci do
			if not svitici[vec] then
				local svetlo = Instance.new("Highlight")
				svetlo.Name = "Needed"
				svetlo.Adornee = vec
				svetlo.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				svetlo.FillColor = Color3.fromRGB(255, 214, 92)
				svetlo.FillTransparency = 0.5
				svetlo.OutlineColor = Color3.fromRGB(255, 244, 190)
				svetlo.OutlineTransparency = 0
				svetlo.Parent = vec
				TweenService:Create(svetlo, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { FillTransparency = 0.85 }):Play()
				svitici[vec] = svetlo
			end
		end
	end
	-- Rada, kdyz se stavba nevejde: uklidit vlastni zem, nebo koupit dalsi parcelu (nil = misto je).
	-- co = jak stavbu jmenuje rada ("a Water Habitat").
	local function radaMisto(s: Stav, typ: string, co: string): (string?, string?)
		local kde, kusy = kdeStavet(s, typ)
		if kde == "ano" then
			return nil, nil
		elseif kde == "uklid" then
			kusyRady = kusy
			return Texty.radaMistoUklid(co), "Build"
		end
		for zona = 1, #s.zony do
			if Zony.lzeKoupit(s.zony, zona) then
				local cena = Zony.cena(zona) or 0
				if zlato() >= cena then
					return Texty.radaParcela(cena, kdeStavet(s, typ, zona) ~= "ano"), "Zamek"
				end
				return setrit(s, cena, Texty.CIL_PARCELA)
			end
		end
		return nil, nil
	end
	-- Rada k neobjevene ruine areny nebo chovny (N8): koupit parcely az k ni (kupuji se popořadě), potom
	-- odklidit kusy, ktere na ni a pred jejimi dvermi lezi (ty rada rozsviti). nil = ruina nestoji.
	local function radaRuina(s: Stav, typ: string): (string?, string?)
		local r = s :: any
		if not (s.ruiny and s.ruiny[typ]) then
			return nil, nil
		end
		local zonaRuiny = Stavby.zonaRuiny(r, typ)
		if zonaRuiny then
			for zona = 1, #s.zony do
				if Zony.lzeKoupit(s.zony, zona) then
					local cena = Zony.cena(zona) or 0
					if zlato() >= cena then
						return Texty.radaRuinaParcela(typ == "arena", cena, zona == zonaRuiny), "Zamek"
					end
					return setrit(s, cena, Texty.CIL_PARCELA)
				end
			end
			return nil, nil
		end
		local kusy = Stavby.kusyRuiny(r, typ)
		if #kusy == 0 then
			return nil, nil
		end
		kusyRady = kusy
		return Texty.radaRuinaUklid(typ == "arena"), "Build"
	end
	-- Krizenec smi do habitatu obou svych zivlu, rada jmenuje oba
	local function chybiDomov(druh: Druhy.Druh): string
		local druhy = druh.elementy[2]
		return Texty.chybiHabitat(Druhy.JMENA_ELEMENTU[druh.elementy[1]], if druhy then Druhy.JMENA_ELEMENTU[druhy] else nil)
	end
	-- Rada pro hrace, ktery uz ma mazlicka (zadani 20. 12.: v kazde chvili prave jedna dalsi vec a ta jde udelat).
	-- Poradi: 1. co uz ceka hotove (vejce na vezi, vejce v chovne, plna pokladna, zaplaceny usek mostu,
	-- sklizen, krmeni), 2. dalsi cil hry popořadě (arena a prvni souboj od juniora, prvni usek mostu, druhe
	-- vejce, chovna a prvni krizeni se dvema dorostlymi, dalsi useky mostu, pristav), 3. farma.
	-- Na cil, na ktery hrac jeste nema zlato, rada rekne setrit (Texty.radaSetri), at nemiri na neco, co nejde.
	-- Vraci text a obrazek rady.
	-- Cedule dalsiho useku mostu ve svete: model Bridge_<usek> stavi Uklid.postavitMosty. Atribut Kupovat
	-- rika, jestli server usek proda (Uklid.coBraniUseku), ploska Pad lezi u cedule. Kdyz model u klienta
	-- neni (hrac je daleko), plati jen pravidla ze stavu.
	local function modelUseku(usek: number): Instance?
		local cislo = hrac:GetAttribute("Ostrov")
		local ostrovy = workspace:FindFirstChild("Ostrovy")
		local model = if ostrovy and typeof(cislo) == "number" then ostrovy:FindFirstChild("Ostrov_" .. cislo) else nil
		local obsah = model and model:FindFirstChild("Obsah")
		local zonyVeSvete = obsah and obsah:FindFirstChild("Zones")
		return if zonyVeSvete then zonyVeSvete:FindFirstChild("Bridge_" .. usek) else nil
	end
	local U_CEDULE = 34 -- do kolika studu od plosky u cedule hrac "stoji u rozcesti" (po koupi useku je dalsi cedule o usek dal)
	local function stojimU(cedule: Instance): boolean
		local ploska = cedule:FindFirstChild("Pad")
		local postava = hrac.Character
		if not (ploska and ploska:IsA("BasePart") and postava) then
			return false
		end
		return (postava:GetPivot().Position - ploska.Position).Magnitude < U_CEDULE
	end
	-- Na kterem ostrove vlastniho souostrovi hrac stoji (1 = Farmland). nil = na moste, v mori nebo jinde.
	local function stojimNaOstrove(): number?
		local postava = hrac.Character
		local ostrovy = workspace:FindFirstChild("Ostrovy")
		local model = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
		if not (postava and model and model:IsA("Model")) then
			return nil
		end
		local kde = postava:GetPivot().Position
		local povrch = model:GetPivot()
		for o = 1, #Config.OSTROVY do
			local mistni = Pozemky.stred(povrch, o):PointToObjectSpace(kde)
			if Vector2.new(mistni.X, mistni.Z).Magnitude <= Obrys.breh(o, mistni.X, mistni.Z) then
				return o
			end
		end
		return nil
	end
	-- Rada k setbe (T47, nalez 4): jmenuje nejlepsi plodinu, kterou hrac muze hned zasadit (volne pole, uroven
	-- farmy, zlato), a kdyz stoji na jinem svem ostrove nez farma s volnym polem, rekne, kde farma je.
	local function radaSetby(s: Stav, kdy: string): (string, string)
		local mam = zlato()
		local stojim = stojimNaOstrove()
		local nej: Plodiny.Plodina = Plodiny.SEZNAM[1]
		local naFarme: number? = nil -- ostrov farmy, pro kterou rada plati
		local tady = false -- farma s volnym polem stoji na ostrove, kde je hrac
		for i = 1, math.min(s.zahonu or #s.zahony, #s.zahony, Plodiny.POCET_POLI) do
			local pole = s.farma[i]
			local farma = s.zahony[i]
			if farma and (not pole or pole.plodina == "") then
				local uTeto = farma.o == stojim
				if naFarme == nil or (uTeto and not tady) then
					nej, naFarme, tady = Plodiny.SEZNAM[1], farma.o, uTeto
				end
				if uTeto == tady then
					local uroven = Plodiny.urovenFarmy(farma)
					for _, plodina in Plodiny.SEZNAM do
						if Plodiny.odemcena(plodina, uroven) and plodina.cena <= mam and plodina.jidlo > nej.jidlo then
							nej, naFarme = plodina, farma.o
						end
					end
				end
			end
		end
		local jinde = stojim ~= nil and naFarme ~= nil and naFarme ~= stojim
		local popis = if jinde and naFarme then Config.OSTROVY[naFarme] else nil
		return Texty.radaZasad(kdy, nej.jmeno, if popis then popis.jmeno else nil), "Farma"
	end
	-- Pozvanka do pristavu (T47, nalez 2): jen jednou za relaci, POZVANKA sekund na obrazovce, a ne po ceste lodi
	local POZVANKA = 30
	local pozvankaVidet = 0
	-- Novy ostrov (T47, nalez 5): po dostavbe mostu rada posle pres most, po prichodu jednou rekne, k cemu ostrov
	-- je. Stitek milniku s dalsim mostem zatim ceka (cekaRadaOstrova). Plati pro ostrov, na kterem hrac jeste
	-- nic nepostavil; odemceny v teto relaci ceka na prichod nejdele CEKANI_NA_PRICHOD sekund.
	local RADA_OSTROVA = 20 -- sekund na obrazovce
	local radaNaposled = os.clock()
	local CEKANI_NA_PRICHOD = 120
	local videnaRada: { [number]: number } = {} -- ostrov -> kolik sekund uz jeho rada byla videt
	local odemcenV: { [number]: number } = {} -- ostrov odemceny v teto relaci -> kdy
	local melOstrovy: { [number]: boolean }? = nil
	local ostrovRady: number? = nil -- ostrov, o kterem rada prave mluvi
	local function radaNovehoOstrova(s: Stav): (string?, string?)
		local ted = os.clock()
		local ma: { [number]: boolean } = {}
		for o = 2, #Config.OSTROVY do
			ma[o] = Stavby.ma(s.zony, o)
			if melOstrovy and ma[o] and not melOstrovy[o] then
				odemcenV[o] = ted
			end
		end
		melOstrovy = ma
		local function prazdny(o: number): boolean
			for _, h in s.habitaty do
				if h.o == o then
					return false
				end
			end
			for _, farma in s.zahony do
				if farma.o == o then
					return false
				end
			end
			return true
		end
		local stojim = stojimNaOstrove()
		cekaRadaOstrova = false
		ostrovRady = nil
		if stojim and stojim > 1 and ma[stojim] and (videnaRada[stojim] or 0) < RADA_OSTROVA and prazdny(stojim) then
			cekaRadaOstrova = true
			ostrovRady = stojim
			return Texty.radaNovyOstrov(stojim, Config.OSTROVY[stojim].jmeno), "Build"
		end
		for o, kdy in odemcenV do
			if (videnaRada[o] or 0) < RADA_OSTROVA and ted - kdy < CEKANI_NA_PRICHOD and prazdny(o) then
				cekaRadaOstrova = true
				return Texty.radaPrejdiMost(Config.OSTROVY[o].jmeno), "Most"
			end
		end
		return nil, nil
	end
	local function radaSMazlickem(s: Stav, zbyva: number?): (string?, string?)
		local mam = zlato()
		local lihneSe = zbyva ~= nil and zbyva > 0
		local nejvyssi, dorostlych, mladat, jdeKrmit = 1, 0, 0, false
		for _, tvor in s.tvorove do
			nejvyssi = math.max(nejvyssi, tvor.level)
			if tvor.level >= Druhy.LEVEL_KRIZENI then
				dorostlych += 1
			else
				mladat += 1
			end
			if tvor.level < Config.TVOROVE.MAX_LEVEL then
				jdeKrmit = true
			end
		end
		-- Most k dalsimu ostrovu vede z rozcesti na konci Farmlandu a stavi se po usecich (Shared.Mosty)
		-- Ostrovy nejdou popořadě: rady vedou k mostu, ktery hrac uz stavi, jinak k nejlevnejsimu (Mosty.cil)
		local mosty = s.mosty or {}
		local dalsiOstrov = Mosty.cil(mosty, s.zony)
		local ostrov = Config.OSTROVY[dalsiOstrov]
		local jenDomov = Stavby.pocetOstrovu(s.zony) == 1 -- hrac jeste zadny dalsi ostrov nema
		local usek = if ostrov then Mosty.dalsi(mosty, dalsiOstrov) else nil
		if usek and Mosty.poradi(usek) == 1 then
			-- Prvni usek jde postavit az s celym koupenym Farmlandem (server: Uklid.coBraniUseku).
			-- Do te doby rada k mostu mlci a hrace vedou parcely.
			for zona = 1, Zony.NA_OSTROV do
				if not Zony.koupena(s.zony, zona) then
					usek = nil
					break
				end
			end
		end
		-- Server chce cely Farmland u kazdeho mostu, na kterem jeste nic nestoji (stary profil muze mit
		-- dalsi ostrov bez vsech parcel Farmlandu): ani tam rada k ceduli neposila
		if usek and Mosty.uklizeno(mosty, dalsiOstrov) == 0 and Milnik.parcel(s.zony) < Zony.NA_OSTROV then
			usek = nil
		end
		-- Cedule ve svete vi nejlip, jestli usek proda (atribut Kupovat). Kdyz odmita, rada k mostu mlci.
		local uCedule = false
		local cedule = if usek then modelUseku(usek) else nil
		if cedule then
			if cedule:GetAttribute("Kupovat") ~= true then
				usek = nil
			else
				uCedule = stojimU(cedule)
			end
		end
		local cenaUseku = if usek then Mosty.cena(usek) else nil
		-- Hrac stoji u cedule se zlatem na usek: rada ho neposila jinam (ani k vejci nebo na farmu)
		if ostrov and cenaUseku and uCedule and mam >= cenaUseku then
			return Texty.radaMostTady(ostrov.jmeno), "Most"
		end
		-- Prvni usek mostu na druhy ostrov: cedule ho proda s mazlickem a celym koupenym Farmlandem,
		-- i kdyz hrac jeste nevyhral prvni zkousku (Uklid.coBraniUseku). Do N2 cekal na prvni vyhru.
		-- naPrvni = jeho cena, dokud je na rade.
		local prvniUsek = if ostrov then Mosty.useky(dalsiOstrov) else nil
		local naPrvni: number? = nil
		if ostrov and usek and cenaUseku and jenDomov and usek == prvniUsek then
			naPrvni = cenaUseku
		end
		local maNaPrvni = naPrvni ~= nil and mam >= naPrvni
		-- Hotove vejce na vezi: vylihnout, nebo mu nejdriv postavit domov
		if zbyva == 0 then
			for n = 1, MAX_HNIZD do
				local vejce = vHnizde(s, n)
				local druh = if vejce and zbyvaV(vejce) == 0 then Druhy.najit(vejce.druh) else nil
				if druh then
					if maDomov(s, druh) then
						return Texty.RADA_VYLIHNI, "Hrad"
					end
					return chybiDomov(druh), "Build"
				end
			end
		end
		-- Hotove vejce v chovne: vyzvednout, kdyz ma kam
		local k = s.krizeni
		if k and zbyvaKrizeni() == 0 then
			local druh = if k.druh then Druhy.najit(k.druh) else nil
			if druh and muzeVejce(druh) then
				return Texty.RADA_VEJCE_V_CHOVNE, "Krizeni"
			elseif druh and volneHnizdo() then
				return chybiDomov(druh), "Build"
			end
		end
		if plnyHabitat(s) then
			return Texty.PLNY_HABITAT, "Zlato"
		end
		-- Arena stoji, mazlicek je junior a hrac jeste nebojoval: prvni souboj ma prednost pred sklizni a krmenim
		-- (hrac za arenu prave zaplatil a ceka na ni). Mladsi mazlicek jde nejdriv pres farmu.
		-- Kdyz ma hrac zlato na prvni usek mostu, prvni souboj pocka: rada ho nejdriv posle na rozcesti.
		if s.patro == 0 and s.arena and nejvyssi >= Druhy.LEVEL_KRIZENI and not maNaPrvni then
			return Texty.RADA_BOJUJ, "Souboj"
		end
		-- Farma: sklidit a nakrmit jde hned
		local roste, zrale = false, false
		for _, pole in s.farma do
			if pole.plodina ~= "" then
				if pole.zbyva - (os.clock() - stavPrijat) > 0 then
					roste = true
				else
					zrale = true
				end
			end
		end
		if zrale then
			return Texty.RADA_SKLID, "Farma"
		end
		if jdeKrmit and s.jidlo >= Config.TVOROVE.JIDLA_NA_KRMENI then
			return if mladat > 0 then Texty.RADA_NAKRM else Texty.RADA_NAKRM_DAL, "Sbirka"
		end
		if ostrov and maNaPrvni then
			return Texty.radaMostHud(ostrov.jmeno), "Most"
		end
		if s.patro == 0 then
			-- Prvni souboj: bez areny se nebojuje. Arenu radime az juniorovi (nebo kdyz ji hrac ma v zasobe).
			if s.arena then
				if nejvyssi > 1 then
					return Texty.RADA_BOJUJ, "Souboj"
				end
			elseif s.arenaZdarma then
				-- Stary profil s arenou v zasobe ji postavi v Build zdarma
				local misto, obrazekMista = radaMisto(s, "arena", Texty.CIL_ARENA)
				if misto then
					return misto, obrazekMista
				end
				return Texty.radaArena(0), "Build"
			elseif nejvyssi >= Druhy.LEVEL_KRIZENI then
				-- Arena se nekupuje: rada vede k parcele s ruinou a potom ke kusum, ktere na ni lezi (N8)
				local kRuine, obrazekRuiny = radaRuina(s, "arena")
				if kRuine then
					return kRuine, obrazekRuiny
				end
			end
		end
		-- Na prvni usek mostu hrac jeste nema: setrit radime az po prvni vyhre nebo dorostlemu,
		-- mlade jde nejdriv pres farmu
		if naPrvni and (s.patro > 0 or mladat == 0) then
			return setrit(s, naPrvni, Texty.CIL_MOST)
		end
		if s.patro > 0 then
			-- Druhy mazlicek, at je s kym krizit. Novy druh vznikne jen ze dvou ruznych zivlu, proto radime
			-- nejlevnejsi vejce jineho zivlu, nez ma prvni mazlicek. Obchod ho proda, az ma kde bydlet:
			-- nejdriv habitat jeho zivlu, potom vejce.
			if #s.tvorove == 1 and vajec(s) == 0 and not k then
				local prvni = Druhy.najit(s.tvorove[1].druh)
				local druhe: Druhy.Druh? = nil
				for _, id in Druhy.PORADI do
					local druh = Druhy.najit(id)
					local cena = druh and druh.cenaVejce
					if druh and cena and not (prvni and table.find(prvni.elementy, druh.elementy[1])) then
						local nejlepsi = druhe and druhe.cenaVejce
						if not nejlepsi or cena < nejlepsi then
							druhe = druh
						end
					end
				end
				local cenaVejce = druhe and druhe.cenaVejce
				if druhe and cenaVejce and volneHnizdo() then
					local zivel = Druhy.JMENA_ELEMENTU[druhe.elementy[1]]
					if not maDomov(s, druhe) then
						local cena = Stavby.cenaHabitatu(#s.habitaty)
						if mam < cena then
							return setrit(s, cena, Texty.cilHabitat(zivel))
						end
						local misto, obrazekMista = radaMisto(s, "habitat", Texty.cilHabitat(zivel))
						if misto then
							return misto, obrazekMista
						end
						return Texty.radaDruhyHabitat(zivel, cena), "Build"
					end
					if mam >= cenaVejce then
						return Texty.radaDruheVejce(zivel), "Obchod"
					end
					return setrit(s, cenaVejce, Texty.cilVejce(zivel))
				end
			end
			-- Chovna a prvni krizeni: az jsou dva mazlicci aspon junior a hrac jeste nema tretiho
			if dorostlych >= 2 and not k and #s.tvorove + vajec(s) <= 2 then
				if not s.chovna then
					if s.chovnaZdarma then
						-- Stary profil s chovnou v zasobe ji postavi v Build zdarma
						local misto, obrazekMista = radaMisto(s, "chovna", Texty.CIL_CHOVNA)
						if misto then
							return misto, obrazekMista
						end
						return Texty.radaChovna(0), "Build"
					end
					-- Chovna se nekupuje: rada vede k parcele s ruinou a potom ke kusum, ktere na ni lezi (N8)
					local kRuine, obrazekRuiny = radaRuina(s, "chovna")
					return kRuine or Texty.radaRuinaUklid(false), obrazekRuiny or "Build"
				end
				if mam >= Boj.CENA_KRIZENI then
					return Texty.RADA_KRIZ, "Krizeni"
				end
				return setrit(s, Boj.CENA_KRIZENI, Texty.CIL_KRIZENI)
			end
			-- Dokud hrac ma mlade, vede ho farma niz (vykrmit ho na juniora). Teprve potom dalsi useky mostu a pristav.
			-- Stejne tak dokud se lihne vejce a hrac jeste nema dva dorostle: za par vterin bude mit mlade,
			-- most ani pristav ho nemaji odvest od veze a utratit mu zlato.
		end
		if mladat == 0 and not (lihneSe and dorostlych < 2) then
			-- Dalsi usek mostu, kdyz na nej hrac ma (i pred prvni vyhrou)
			if ostrov and usek and cenaUseku and mam >= cenaUseku then
				return Texty.radaMostHud(ostrov.jmeno), "Most"
			end
			-- Rozestaveny most, na dalsi dil hrac jeste nema: setrit a rict, kolik chybi (T47, nalez 2)
			if ostrov and usek and cenaUseku and Mosty.uklizeno(mosty, dalsiOstrov) > 0 then
				if mam + cekaZlata(s) >= cenaUseku then
					return setrit(s, cenaUseku, Texty.CIL_DIL_MOSTU)
				end
				setriSe = true
				return Texty.radaSetriMost(ostrov.jmeno, cenaUseku - mam), "Zlato"
			end
			-- Pozvanka do pristavu po prvni vyhre (jen dokud hrac nema zadnou melodii a jen jednou, POZVANKA sekund)
			if s.patro > 0 and (hrac:GetAttribute("Melodii") or 0) == 0 and pozvankaVidet < POZVANKA then
				return Texty.RADA_PRISTAV, "Pristav"
			end
		end
		-- Farma: jidlo na dalsi rust
		if not jdeKrmit then
			return nil, nil
		end
		if roste then
			return Texty.RADA_ROSTE, "Zlato"
		end
		if s.zahonu == 0 then
			return Texty.RADA_ZAHON, "Build"
		end
		if mam >= Plodiny.SEZNAM[1].cena then
			if lihneSe and mladat == 0 then
				return radaSetby(s, "lihne") -- jidlo pro mlade, ktere se za chvili vylihne
			end
			return radaSetby(s, if mladat > 0 then "mlade" else "dal")
		end
		if cekaZlata(s) >= Plodiny.SEZNAM[1].cena then
			local jak = zpusobSberu()
			if jak ~= "" then
				return if jak == "vse" then Texty.RADA_VYBER_ZLATO else Texty.RADA_VYBER_MINCE, "Zlato"
			end
		end
		return Texty.RADA_CEKEJ, "Zlato"
	end
	table.insert(obnovovace, function()
		local s = stav
		if not s then
			return
		end
		local zbyva = zbyvaLihnuti()
		local napoveda: string? = nil
		local obrazek: string? = nil -- obrazek rady, kdyz ho neurcuje tabulka obrazkyRad
		kusyRady = {}
		-- Na navsteve: cizi ostrov pozname podle atributu VlastnikId na jeho modelu
		local naOstrove = hrac:GetAttribute("NaOstrove")
		local hostitel: Player? = nil
		if typeof(naOstrove) == "number" and naOstrove > 0 and naOstrove ~= hrac:GetAttribute("Ostrov") then
			local ostrovy = workspace:FindFirstChild("Ostrovy")
			local model = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. naOstrove)
			local vlastnik = model and model:GetAttribute("VlastnikId")
			hostitel = if typeof(vlastnik) == "number" then Players:GetPlayerByUserId(vlastnik) else nil
		end
		local nese = s.nese ~= nil and s.nese ~= ""
		if hostitel then
			napoveda = Texty.navsteva(hostitel.DisplayName)
		elseif nese and s.startHotov ~= false then
			-- Vejce ze skalky v mori (Systems/Skalky) nebo prvni vejce: donest do veze
			napoveda = if volneHnizdo() then Texty.RADA_NES_DONES else Texty.RADA_NES_PLNO
		elseif #s.tvorove == 0 then
			napoveda = if s.startHotov == false and not nese then Texty.RADA_VEZMI_VEJCE
				elseif nese then (if volneHnizdo() then Texty.RADA_NES_DONES else Texty.RADA_NES_PLNO)
				elseif #s.habitaty == 0 then Texty.radaHabitat(zivelVejce(s))
				elseif zbyva == nil then Texty.RADA_KUP_VEJCE
				elseif zbyva > 0 then (if s.zahonu == 0 then Texty.RADA_LIHNE_SE_ZAHON else Texty.RADA_LIHNE_SE)
				else Texty.RADA_VYLIHNI
			if napoveda == Texty.RADA_LIHNE_SE then
				napoveda, obrazek = radaSetby(s, "lihne")
			end
		else
			setriSe = false
			napoveda, obrazek = radaSMazlickem(s, zbyva)
			-- Novy ostrov ma prednost: rada o nem je kratka a jen jednou
			local oOstrove, obrazekOstrova = radaNovehoOstrova(s)
			if oOstrove then
				napoveda, obrazek = oOstrove, obrazekOstrova
			end
			-- Hrac nema co delat (nic, nebo jen ceka na zlato ci urodu): obcas ho rada posle pro vejce na skalky
			-- v mori. Az po prvnim juniorovi, s prazdnymi hnizdy a jen kdyz na nektere skalce vejce ceka.
			local cekani = napoveda == Texty.RADA_CEKEJ or napoveda == Texty.RADA_ROSTE or setriSe
			local necinny = napoveda == nil or (cekani and os.clock() % 45 < 15)
			if necinny and s.skalky and vajec(s) == 0 and volneHnizdo() then
				local junior, ceka = false, false
				for _, tvor in s.tvorove do
					if tvor.level >= Druhy.LEVEL_KRIZENI then
						junior = true
						break
					end
				end
				for _, sekund in s.skalky do
					if sekund <= os.clock() - stavPrijat then
						ceka = true
						break
					end
				end
				if junior and ceka then
					napoveda, obrazek = Texty.RADA_SKALKY, "Hnizdo"
				end
			end
		end
		-- Behem kratke sceny (lihnuti, prulet nad novym ostrovem; vrstvy z Sceny.preskoceni) rada mizi:
		-- na telefonu by zakryla stitek "New!" a hlavu vyskakujiciho mladete
		local hraciGui = gui.Parent
		local scena = hraciGui ~= nil and (hraciGui:FindFirstChild("HatchScene") ~= nil or hraciGui:FindFirstChild("IslandScene") ~= nil)
		-- Panel vybehu (Controllers/VybehPanel) hlasi svuj obdelnik na obrazovce: radu, kterou by prekryl, schova
		local panel = hrac:GetAttribute("PanelVybehu")
		local podPanelem = false
		if typeof(panel) == "Rect" then
			local odkud, velikost = rada.AbsolutePosition, rada.AbsoluteSize
			podPanelem = odkud.X < panel.Max.X and odkud.X + velikost.X > panel.Min.X and odkud.Y < panel.Max.Y and odkud.Y + velikost.Y > panel.Min.Y
		end
		rada.Visible = napoveda ~= nil and hrac:GetAttribute("VPristavu") ~= true and not okno.Visible and not Okna.jeOtevrene() and not scena and not podPanelem
		if napoveda and rada.Visible then
			pokyn.Text = napoveda
			Obrazky.nastav(obrazekRady, if hostitel then "Domu" else obrazek or obrazkyRad[napoveda] or "Build")
		end
		-- Rady, ktere se ukazuji jen jednou, pocitaji cas na obrazovce (obnovuje se petkrat za sekundu)
		local ted = os.clock()
		local ubehlo = math.min(ted - radaNaposled, 0.5)
		radaNaposled = ted
		if rada.Visible and napoveda == Texty.RADA_PRISTAV then
			pozvankaVidet += ubehlo
		end
		local oKterem = ostrovRady
		if rada.Visible and oKterem and napoveda == Texty.radaNovyOstrov(oKterem, Config.OSTROVY[oKterem].jmeno) then
			videnaRada[oKterem] = (videnaRada[oKterem] or 0) + ubehlo
		end
		if hrac:GetAttribute("VPristavu") == true then
			pozvankaVidet = POZVANKA -- hrac do pristavu vyplul sam
		end
		if hostitel or hrac:GetAttribute("VPristavu") == true then
			kusyRady = {}
		end
		oznacitKusy()
	end)

	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		Stavba.stav(novy)
		stavPrijat = os.clock()
		for _, funkce in poStavu do
			funkce()
		end
	end)
	Sit.zprava("ChciStav"):FireServer()

	-- Casovace a tlacitka staci prekreslit par krat za sekundu
	local naposled = 0
	RunService.Heartbeat:Connect(function()
		local ted = os.clock()
		if ted - naposled < 0.2 then
			return
		end
		naposled = ted
		for _, obnovit in obnovovace do
			obnovit()
		end
	end)
end

return Hud
