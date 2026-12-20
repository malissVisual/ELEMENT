--!strict
-- HUD: zlato v rohu, vyber vydelku, menu a obchod s vajicky.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Stavba = require(script.Parent.Parent.Stavba)
local Obrazky = require(script.Parent.Parent.Obrazky)

local Hud = {}
local Stavby = require(ReplicatedStorage.Shared.Stavby)

type StavLihne = { druh: string, zbyva: number }

type Stav = {
	habitaty: { { id: number, element: string, uroven: number, puvodni: boolean?, o: number, x: number, z: number, zlato: number, prijem: number, strop: number } },
	zahony: { { o: number, x: number, z: number } },
	zony: {number},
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
	farma: { { plodina: string, zbyva: number } },
	objevene: { [string]: boolean },
}

local hrac = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local TMAVA = Color3.fromRGB(21, 36, 61)
local SEDA = Color3.fromRGB(39, 62, 92)
local ZELENA = Color3.fromRGB(36, 173, 105)
local VYPNUTA = Color3.fromRGB(110, 116, 130)

local stav: Stav? = nil
local stavPrijat = 0 -- os.clock(), kdy stav prisel
local obnovovace: { () -> () } = {} -- funkce, ktere prekresli casti HUDu
local poStavu: { () -> () } = {} -- funkce, ktere se zavolaji, kdyz prijde novy stav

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
-- ma aspon 40 px v obou smerech. Jeji velikost v pixelech je v atributech DotykX a DotykY.
-- Pri meritku 1 (PC) pruhy vubec nevzniknou.
local PRST = 40
local PRES_RADEK = 3 -- o kolik px navrhu smi pruh nad a pod tlacitkem presahnout ramecek, ve kterem tlacitko lezi
type Dotyk = { tlacitko: GuiButton, akce: () -> (), pruhy: { TextButton }, dole: number? }
local dotyky: { Dotyk } = {}

-- nejvicDole = kolik px navrhu smi pruh pod tlacitkem nejvys mit (hned pod tlacitkem lezi jine
-- ovladani, ktere s nim nema spolecny ramecek). Co se nevejde dolu, prida se nahoru.
local function prst(t: GuiButton, akce: () -> (), nejvicDole: number?)
	t.Activated:Connect(akce)
	table.insert(dotyky, { tlacitko = t, akce = akce, pruhy = {}, dole = nejvicDole })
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
			navicX = math.max(0, PRST - velikost.X) / m
			navicY = math.max(0, PRST - velikost.Y) / m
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
		local pulX, pulY = navicX / 2, navicY / 2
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
		end
		-- Vypnute tlacitko nema reagovat ani okrajem (ani kliknutim ve Zvuky)
		for _, p in pruhy do
			p.Active = t.Active
		end
		pruhy[1].Visible = nahore > 0
		pruhy[1].Position = UDim2.new(0, -pulX, 0, -nahore)
		pruhy[1].Size = UDim2.new(1, navicX, 0, nahore)
		pruhy[2].Visible = dole > 0
		pruhy[2].Position = UDim2.new(0, -pulX, 1, 0)
		pruhy[2].Size = UDim2.new(1, navicX, 0, dole)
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
		local stitek = text(karta, 14)
		stitek.Size = UDim2.new(1, -56, 0, 16)
		stitek.Position = UDim2.fromOffset(46, 2)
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
	prst(vyber, function()
		Sit.zprava("Vybrat"):FireServer()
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
		if not s or (s.prijem <= 0 and ceka <= 0) or (okno.Visible and gui.Size.X.Offset < 1120 and gui.Size.Y.Offset < 740) then
			vyber.Visible = false
			prijem.Text = ""
			return
		end
		vyber.Visible = true
		vyber.Text = `{Texty.VYBRAT} +{sCarkami(ceka)}`
		vyber.BackgroundColor3 = if ceka > 0 then ZELENA else VYPNUTA
		prijem.Text = Texty.zaMinutu(math.floor(s.prijem * 60 + 0.5))
	end)
end

-- Obsah okna Shop: stav lihne a 4 vajicka
local function postavitObchod(rodic: Frame, vybratMisto: (lihen: number) -> ())
	-- Radek jedne lihne: co se v ni lihne a tlacitko Hatch
	local function radekLihne(cislo: number)
		local ramecek = Instance.new("Frame")
		ramecek.Name = if cislo == 1 then "Lihen" else "Lihen" .. cislo
		ramecek.Size = UDim2.new(1, 0, 0, 56)
		ramecek.Visible = cislo == 1
		ramecek.BackgroundColor3 = SEDA
		ramecek.Parent = rodic
		zaoblit(ramecek, 14)

		local popis = text(ramecek, 22, Enum.TextXAlignment.Left)
		popis.TextWrapped = true
		local obrazek = Obrazky.misto(ramecek, UDim2.fromOffset(28, 28), 48)
		popis.Position = UDim2.fromOffset(54, 4)
		Obrazky.limit(popis, 20)

		local lihnout = tlacitko(ramecek, Texty.VYLIHNOUT, ZELENA)
		lihnout.Name = "Vylihnout"
		lihnout.AnchorPoint = Vector2.new(1, 0.5)
		lihnout.Position = UDim2.new(1, -8, 0.5, 0)
		lihnout.Size = UDim2.fromOffset(110, 40)
		lihnout.Visible = false
		prst(lihnout, function()
			local s = stav
			if s and zbyvaV(vHnizde(s, cislo)) == 0 then
				vybratMisto(cislo)
			end
		end)
		return { ramecek = ramecek, popis = popis, lihnout = lihnout, obrazek = obrazek }
	end
	local radky = { radekLihne(1), radekLihne(2), radekLihne(3) }

	local mrizka = Instance.new("Frame")
	mrizka.Name = "Vejce"
	mrizka.Position = UDim2.fromOffset(0, 68)
	mrizka.Size = UDim2.new(1, 0, 1, -68)
	mrizka.BackgroundTransparency = 1
	mrizka.Parent = rodic
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.SortOrder = Enum.SortOrder.LayoutOrder
	rada.Padding = UDim.new(0, 10)
	rada.Parent = mrizka

	local koupit: { { tlacitko: TextButton, cena: number, druh: Druhy.Druh } } = {}
	local poradi = 0
	for _, id in Druhy.PORADI do
		local druh = Druhy.najit(id)
		local cena = druh and druh.cenaVejce
		if druh and cena then
			poradi += 1
			local karta = Instance.new("Frame")
			karta.Name = druh.id
			karta.LayoutOrder = poradi
			karta.Size = UDim2.new(0.25, -8, 1, 0)
			karta.BackgroundColor3 = SEDA
			karta.Parent = mrizka
			zaoblit(karta, 14)

			local vejce = Obrazky.misto(karta, UDim2.new(0.5, 0, 0, 54), 104)
			Obrazky.portret(vejce, druh.id, true)
			Obrazky.ikona(karta, druh.elementy[1], UDim2.fromOffset(22, 22), 24)

			local jmeno = text(karta, 22)
			jmeno.Position = UDim2.fromOffset(0, 104)
			jmeno.Size = UDim2.new(1, 0, 0, 26)
			jmeno.Text = druh.jmeno

			local info = text(karta, 16)
			info.Position = UDim2.fromOffset(0, 130)
			info.Size = UDim2.new(1, 0, 0, 40)
			info.TextColor3 = Color3.fromRGB(170, 178, 200)
			info.Text = `{Druhy.JMENA_ELEMENTU[druh.elementy[1]]} · {druh.casLihnuti}s\n{Texty.zaMinutu(druh.prijem)}`

			local kup = tlacitko(karta, `{Texty.KOUPIT} {cena}`, ZELENA)
			kup.Name = "Koupit"
			kup.AnchorPoint = Vector2.new(0.5, 1)
			kup.Position = UDim2.new(0.5, 0, 1, -10)
			kup.Size = UDim2.new(1, -20, 0, 40)
			Obrazky.vedle(kup, "Zlato", 24)
			prst(kup, function()
				Sit.zprava("KoupitVejce"):FireServer(druh.id)
			end)
			table.insert(koupit, { tlacitko = kup, cena = cena, druh = druh })
		end
	end

	table.insert(obnovovace, function()
		local s = stav
		local hnizd = pocetHnizd()
		local dve = hnizd > 1
		-- Vic hnizd je vedle sebe, kazde na svuj dil sirky
		for cislo, radek in radky do
			radek.ramecek.Visible = cislo <= hnizd
			radek.ramecek.Position = UDim2.new((cislo - 1) / hnizd, if cislo > 1 then 4 else 0, 0, 0)
			radek.ramecek.Size = UDim2.new(1 / hnizd, if hnizd > 1 then -4 else 0, 0, 56)
			radek.lihnout.Size = if hnizd > 2 then UDim2.fromOffset(84, 36) else UDim2.fromOffset(110, 40)
		end
		for cislo, radek in radky do
			local lihen = if s then vHnizde(s, cislo) else nil
			local zbyva = zbyvaV(lihen)
			local vLihni = lihen and Druhy.najit(lihen.druh)
			local hotovo = vLihni ~= nil and zbyva == 0
			local rezerva = if hotovo then (if hnizd > 2 then 98 else 128) else 8
			radek.popis.Size = UDim2.new(1, -54 - rezerva, 1, -8)
			if vLihni then
				Obrazky.portret(radek.obrazek, vLihni.id, true)
			else
				Obrazky.nastav(radek.obrazek, "Hnizdo")
			end
			if vLihni and zbyva then
				if zbyva > 0 then
					radek.popis.Text = Texty.lihneSe(vLihni.jmeno, zbyva)
					radek.lihnout.Visible = false
				else
					radek.popis.Text = if dve then vLihni.jmeno else Texty.pripraveno(vLihni.jmeno)
					radek.lihnout.Visible = true
				end
			else
				radek.popis.Text = if not dve then Texty.LIHEN_PRAZDNA
					else Texty.LIHEN_PRAZDNA_KRATCE
				radek.lihnout.Visible = false
			end
		end
		local mam = zlato()
		for _, polozka in koupit do
			-- Vejce jde koupit, kdyz ma volne hnizdo a misto v habitatu sveho zivlu
			local jde = muzeVejce(polozka.druh) and mam >= polozka.cena
			polozka.tlacitko.Active = jde
			polozka.tlacitko.AutoButtonColor = jde
			polozka.tlacitko.BackgroundColor3 = if jde then ZELENA else VYPNUTA
		end
	end)
end

-- Obsah okna Farm: vyber plodiny a 4 pole
local function postavitFarmu(rodic: Frame)
	local vybrana = Plodiny.SEZNAM[1]
	local vyber = Instance.new("Frame")
	vyber.Size = UDim2.new(1, 0, 0, 56)
	vyber.BackgroundTransparency = 1
	vyber.Parent = rodic
	local radaVyberu = Instance.new("UIListLayout")
	radaVyberu.FillDirection = Enum.FillDirection.Horizontal
	radaVyberu.SortOrder = Enum.SortOrder.LayoutOrder
	radaVyberu.Padding = UDim.new(0, 10)
	radaVyberu.Parent = vyber

	local tlacitkaPlodin: { [string]: TextButton } = {}
	for poradi, plodina in Plodiny.SEZNAM do
		local t = tlacitko(vyber, Texty.plodina(plodina.jmeno, plodina.cena, plodina.cas, plodina.jidlo), SEDA)
		t.LayoutOrder = poradi
		t.Size = UDim2.new(1 / #Plodiny.SEZNAM, -7, 1, 0)
		t.TextSize = 16
		prst(t, function()
			vybrana = plodina
		end)
		Obrazky.vedle(t, plodina.id, 36)
		tlacitkaPlodin[plodina.id] = t
	end

	local mrizka = Instance.new("Frame")
	mrizka.Position = UDim2.fromOffset(0, 68)
	mrizka.Size = UDim2.new(1, 0, 1, -68)
	mrizka.BackgroundTransparency = 1
	mrizka.Parent = rodic
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.SortOrder = Enum.SortOrder.LayoutOrder
	rada.Padding = UDim.new(0, 10)
	rada.Parent = mrizka

	local pole: { { plod: Frame, popis: TextLabel, akce: TextButton } } = {}
	for i = 1, Plodiny.POCET_POLI do
		local karta = Instance.new("Frame")
		karta.LayoutOrder = i
		karta.Size = UDim2.new(1 / Plodiny.POCET_POLI, -8, 1, 0)
		karta.BackgroundColor3 = Color3.fromRGB(110, 76, 48)
		karta.Parent = mrizka
		zaoblit(karta, 14)

		local plod = Obrazky.ikona(karta, "Farma", UDim2.new(0.5, 0, 0, 56), 72)

		local popis = text(karta, 18)
		popis.TextWrapped = true
		popis.Position = UDim2.fromOffset(0, 100)
		popis.Size = UDim2.new(1, 0, 0, 44)

		local akce = tlacitko(karta, Texty.ZASADIT, ZELENA)
		akce.AnchorPoint = Vector2.new(0.5, 1)
		akce.Position = UDim2.new(0.5, 0, 1, -10)
		akce.Size = UDim2.new(1, -20, 0, 40)
		prst(akce, function()
			local s = stav
			local zasazeno = s and s.farma[i]
			if zasazeno and zasazeno.plodina ~= "" then
				Sit.zprava("Sklidit"):FireServer(i)
			else
				Sit.zprava("Zasadit"):FireServer(i, vybrana.id)
			end
		end)
		pole[i] = { plod = plod, popis = popis, akce = akce }
	end

	table.insert(obnovovace, function()
		for id, t in tlacitkaPlodin do
			t.BackgroundColor3 = if id == vybrana.id then Color3.fromRGB(80, 150, 235) else SEDA
		end
		local s = stav
		if not s then
			return
		end
		local ubehlo = os.clock() - stavPrijat
		for i, prvky in pole do
			local zasazeno = s.farma[i]
			local plodina = zasazeno and Plodiny.najit(zasazeno.plodina)
			if i > (s.zahonu or Plodiny.POCET_POLI) then
				-- Zahon si hrac jeste nepostavil
				Obrazky.nastav(prvky.plod, "Zamek")
				prvky.popis.Text = Texty.ZAHON_NESTOJI
				prvky.akce.Visible = false
			elseif zasazeno and plodina then
				local zbyva = math.max(0, math.ceil(zasazeno.zbyva - ubehlo))
				Obrazky.nastav(prvky.plod, plodina.id)
				prvky.akce.BackgroundColor3 = ZELENA
				prvky.popis.Text = if zbyva > 0 then Texty.roste(plodina.jmeno, zbyva) else Texty.zrale(plodina.jmeno, plodina.jidlo)
				prvky.akce.Text = Texty.SKLIDIT
				prvky.akce.Visible = zbyva == 0
			else
				Obrazky.nastav(prvky.plod, "Farma")
				local maVejceZdarma = s.startHotov == false or (s.nese ~= nil and s.nese ~= "")
				local rezerva = #s.tvorove == 0 and vajec(s) == 0 and not maVejceZdarma and zlato() - vybrana.cena < Druhy.MIN_CENA
				prvky.popis.Text = if rezerva then Texty.REZERVA else vybrana.jmeno
				prvky.akce.Text = Texty.ZASADIT
				prvky.akce.Visible = true
				prvky.akce.BackgroundColor3 = if not rezerva and zlato() >= vybrana.cena then ZELENA else VYPNUTA
			end
		end
	end)
end

-- V dlouhem seznamu staci nekolik portretu. Pri posunu se pouziji znovu.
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
				f = Obrazky.misto(radek, UDim2.fromOffset(27, 26), 52)
				portrety[slot] = f
			end
			videt[slot] = true
			if f.Parent ~= radek then f.Parent = radek end
			Obrazky.portret(f, id, false)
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

-- Obsah okna Collection: 10 druhu (objevene barevne) a seznam mych tvoru s krmenim
local function postavitSbirku(rodic: Frame)
	local druhy = Instance.new("Frame")
	druhy.Size = UDim2.new(1, 0, 0, 70)
	druhy.BackgroundColor3 = SEDA
	druhy.Parent = rodic
	zaoblit(druhy, 14)
	local radaDruhu = Instance.new("UIListLayout")
	radaDruhu.FillDirection = Enum.FillDirection.Horizontal
	radaDruhu.SortOrder = Enum.SortOrder.LayoutOrder
	radaDruhu.HorizontalAlignment = Enum.HorizontalAlignment.Center
	radaDruhu.VerticalAlignment = Enum.VerticalAlignment.Center
	radaDruhu.Padding = UDim.new(0, 6)
	radaDruhu.Parent = druhy

	local znacky: { [string]: { portret: Frame, jmeno: TextLabel, druh: Druhy.Druh } } = {}
	for poradi, id in Druhy.PORADI do
		local druh = Druhy.najit(id)
		if druh then
			local bunka = Instance.new("Frame")
			bunka.LayoutOrder = poradi
			bunka.Size = UDim2.fromOffset(60, 60)
			bunka.BackgroundTransparency = 1
			bunka.Parent = druhy
			local portret = Obrazky.misto(bunka, UDim2.new(0.5, 0, 0, 20), 48)
			local jmeno = text(bunka, 11)
			jmeno.Position = UDim2.fromOffset(-4, 40)
			jmeno.Size = UDim2.new(1, 8, 0, 18)
			znacky[id] = { portret = portret, jmeno = jmeno, druh = druh }
		end
	end

	-- Krizeni: vyber dvou rodicu
	local rodice: { number } = {}
	local prekreslit: () -> ()
	local napoveda = text(rodic, 16, Enum.TextXAlignment.Left)
	napoveda.Position = UDim2.fromOffset(8, 76)
	napoveda.Size = UDim2.new(1, -180, 0, 40)
	napoveda.TextColor3 = Color3.fromRGB(170, 178, 200)
	napoveda.Text = Texty.KRIZENI_NAPOVEDA
	local krizit = tlacitko(rodic, Texty.krizit(Boj.CENA_KRIZENI), VYPNUTA)
	krizit.AnchorPoint = Vector2.new(1, 0)
	krizit.Position = UDim2.new(1, 0, 0, 78)
	krizit.Size = UDim2.fromOffset(160, 36)
	krizit.TextSize = 18
	prst(krizit, function()
		if #rodice == 2 then
			Sit.zprava("Krizit"):FireServer(rodice[1], rodice[2])
			table.clear(rodice)
			prekreslit()
		end
	end, 4) -- seznam mazlicku zacina 8 px pod tlacitkem (nalez z dotyku 20. 12.: pruh prekryval Feed prvniho radku)
	table.insert(obnovovace, function()
		local s = stav
		local misto = muzeVejce(nil)
		-- Vybrana dvojice: aspon jeden z jejich moznych krizencu musi mit kde bydlet (stejne rozhoduje server)
		if misto and s and #rodice == 2 then
			local druhA: Druhy.Druh?, druhB: Druhy.Druh? = nil, nil
			for _, t in s.tvorove do
				if t.id == rodice[1] then
					druhA = Druhy.najit(t.druh)
				elseif t.id == rodice[2] then
					druhB = Druhy.najit(t.druh)
				end
			end
			misto = false
			if druhA and druhB then
				for _, id in Boj.moznosti(druhA, druhB) do
					local d = Druhy.najit(id)
					if d and muzeVejce(d) then
						misto = true
						break
					end
				end
			end
		end
		napoveda.Text = if s ~= nil and volneHnizdo() and not misto then Texty.PLNO else Texty.KRIZENI_NAPOVEDA
		local jde = #rodice == 2 and misto and zlato() >= Boj.CENA_KRIZENI
		krizit.Active = jde
		krizit.BackgroundColor3 = if jde then Color3.fromRGB(200, 90, 200) else VYPNUTA
	end)

	local seznam = Instance.new("ScrollingFrame")
	seznam.Position = UDim2.fromOffset(0, 122)
	seznam.Size = UDim2.new(1, 0, 1, -122)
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

	prekreslit = function()
		local s = stav
		if not s then
			return
		end
		for id, znacka in znacky do
			local mam = s.objevene[id] == true
			if mam then
				Obrazky.portret(znacka.portret, id, false)
			else
				Obrazky.nastav(znacka.portret, "Zamek")
			end
			znacka.jmeno.Text = if mam then znacka.druh.jmeno else "???"
		end
		obnovitPortrety()
		for _, stary in seznam:GetChildren() do
			if stary:IsA("Frame") then
				stary:Destroy()
			end
		end
		for poradi, tvor in s.tvorove do
			local druh = Druhy.najit(tvor.druh)
			if druh then
				local radek = Instance.new("Frame")
				radek.LayoutOrder = poradi
				radek.Size = UDim2.new(1, -10, 0, 52)
				radek.BackgroundColor3 = SEDA
				radek.Parent = seznam
				zaoblit(radek, 12)
				radek:SetAttribute("Druh", druh.id)
				local jmeno = text(radek, 20, Enum.TextXAlignment.Left)
				jmeno.Position = UDim2.fromOffset(54, 0)
				jmeno.Size = UDim2.new(0.36, -54, 1, 0)
				Obrazky.limit(jmeno, 20)
				jmeno.Text = Texty.level(druh.jmeno, tvor.level)
				local info = text(radek, 16, Enum.TextXAlignment.Left)
				info.Position = UDim2.new(0.36, 0, 0, 0)
				info.Size = UDim2.new(0.3, 0, 1, 0)
				info.TextColor3 = Color3.fromRGB(170, 178, 200)
				Obrazky.limit(info, 16)
				local naMaximu = tvor.level >= Config.TVOROVE.MAX_LEVEL
				info.Text = if naMaximu
					then Texty.zaMinutu(Druhy.prijem(druh, tvor.level))
					else `XP {tvor.xp}/{Druhy.xpNaDalsi(tvor.level)} · {Texty.zaMinutu(Druhy.prijem(druh, tvor.level))}`
				if not naMaximu then
					local davka = math.min(s.jidlo, Config.TVOROVE.JIDLA_NA_KRMENI * tvor.level)
					local krmit = tlacitko(radek, Texty.nakrmit(if davka > 0 then davka else Config.TVOROVE.JIDLA_NA_KRMENI * tvor.level), if davka > 0 then ZELENA else VYPNUTA)
					krmit.AnchorPoint = Vector2.new(1, 0.5)
					krmit.Position = UDim2.new(1, -8, 0.5, 0)
					krmit.Size = UDim2.fromOffset(130, 38)
					krmit.TextSize = 18
					Obrazky.vedle(krmit, "bobule", 24)
					prst(krmit, function()
						Sit.zprava("Nakrmit"):FireServer(tvor.id)
					end)
				else
					local max = text(radek, 20)
					max.AnchorPoint = Vector2.new(1, 0.5)
					max.Position = UDim2.new(1, -8, 0.5, 0)
					max.Size = UDim2.fromOffset(130, 38)
					max.TextColor3 = Color3.fromRGB(255, 200, 40)
					max.Text = Texty.MAX
				end
				local vybrany = table.find(rodice, tvor.id)
				local pick = tlacitko(radek, if vybrany then Texty.VYBRANY else Texty.VYBRAT_RODICE, if vybrany then Color3.fromRGB(200, 90, 200) else Color3.fromRGB(80, 86, 104))
				pick.AnchorPoint = Vector2.new(1, 0.5)
				pick.Position = UDim2.new(1, -146, 0.5, 0)
				pick.Size = UDim2.fromOffset(76, 38)
				pick.TextSize = 16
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
	end
	table.insert(poStavu, prekreslit)
end

type ZpravaSouboje = {
	udalost: string,
	patro: number,
	ja: Boj.Bojovnik,
	souper: Boj.Bojovnik,
	dal: number?,
	mujNasobek: number?,
	dostal: number?,
	jehoNasobek: number?,
	mujTyp: string?,
	konec: string?,
	odmena: number?,
	vejce: string?,
	gemy: number?,
}

-- Obsah okna Battle: vyber bojovnika a samotny souboj
local function postavitSouboj(rodic: Frame)
	local souboj: ZpravaSouboje? = nil

	-- 1) Vyber bojovnika
	local vyber = Instance.new("Frame")
	vyber.Size = UDim2.fromScale(1, 1)
	vyber.BackgroundTransparency = 1
	vyber.Parent = rodic
	local cil = text(vyber, 22, Enum.TextXAlignment.Left)
	cil.Size = UDim2.new(1, 0, 0, 56)
	cil.BackgroundTransparency = 0
	cil.BackgroundColor3 = SEDA
	zaoblit(cil, 14)
	Obrazky.limit(cil, 22)
	local protivnik = Obrazky.misto(vyber, UDim2.fromOffset(32, 28), 56)
	local odsazeni = Instance.new("UIPadding")
	odsazeni.PaddingLeft = UDim.new(0, 66)
	odsazeni.Parent = cil
	local seznam = Instance.new("ScrollingFrame")
	seznam.Position = UDim2.fromOffset(0, 66)
	seznam.Size = UDim2.new(1, 0, 1, -66)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 6
	seznam.AutomaticCanvasSize = Enum.AutomaticSize.Y
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = vyber
	local radky = Instance.new("UIListLayout")
	radky.SortOrder = Enum.SortOrder.LayoutOrder
	radky.Padding = UDim.new(0, 6)
	radky.Parent = seznam
	local obnovitPortrety = portretySeznamu(rodic, seznam, radky)
	vyber:GetPropertyChangedSignal("Visible"):Connect(obnovitPortrety)

	table.insert(poStavu, function()
		local s = stav
		if not s then
			return
		end
		local patro = math.min(s.patro + 1, Boj.POCET_PATER)
		local souper = Boj.souper(patro)
		local druhSoupere = Druhy.najit(souper.druh)
		Obrazky.portret(protivnik, souper.druh, false)
		local nazev = if patro >= Boj.POCET_PATER then Texty.BOSS else Texty.patro(patro)
		local elementySoupere = {}
		for _, element in if druhSoupere then druhSoupere.elementy else {} do
			table.insert(elementySoupere, Druhy.JMENA_ELEMENTU[element])
		end
		cil.Text = `{nazev}:  {Texty.level(if druhSoupere then druhSoupere.jmeno else "?", souper.level)}  ·  {table.concat(elementySoupere, " + ")}  ·  HP {souper.maxZivoty}`
		obnovitPortrety()
		for _, stary in seznam:GetChildren() do
			if stary:IsA("GuiObject") then
				stary:Destroy()
			end
		end
		if #s.tvorove == 0 then
			local nic = text(seznam, 22)
			nic.Size = UDim2.new(1, 0, 0, 60)
			nic.TextColor3 = Color3.fromRGB(170, 178, 200)
			nic.Text = Texty.ZADNY_TVOR
		end
		for poradi, tvor in s.tvorove do
			local druh = Druhy.najit(tvor.druh)
			if druh then
				local ja = Boj.bojovnik(druh, tvor.level)
				local radek = Instance.new("Frame")
				radek.LayoutOrder = poradi
				radek.Size = UDim2.new(1, -10, 0, 52)
				radek.BackgroundColor3 = SEDA
				radek.Parent = seznam
				zaoblit(radek, 12)
				radek:SetAttribute("Druh", druh.id)
				local jmeno = text(radek, 20, Enum.TextXAlignment.Left)
				jmeno.Position = UDim2.fromOffset(54, 0)
				jmeno.Size = UDim2.new(0.45, -54, 1, 0)
				jmeno.Text = Texty.level(druh.jmeno, tvor.level)
				local info = text(radek, 16, Enum.TextXAlignment.Left)
				info.Position = UDim2.new(0.45, 0, 0, 0)
				info.Size = UDim2.new(0.3, 0, 1, 0)
				info.TextColor3 = Color3.fromRGB(170, 178, 200)
				-- Druhy radek: vyhoda a nevyhoda proti dnesnimu souperi (stejny vypocet jako na serveru)
				local znamky = {}
				if druhSoupere then
					local muj = Boj.nasobekElementu(druh.elementy, druhSoupere.elementy)
					local jeho = Boj.nasobekElementu(druhSoupere.elementy, druh.elementy)
					if muj > 1 then
						table.insert(znamky, `<font color="#7CE08A">{Texty.BOJ_SILNY_UTOK}</font>`)
					elseif muj < 1 then
						table.insert(znamky, `<font color="#FF8A7A">{Texty.BOJ_SLABY_UTOK}</font>`)
					end
					if jeho > 1 then
						table.insert(znamky, `<font color="#FF8A7A">{Texty.BOJ_DOSTAVA_VIC}</font>`)
					elseif jeho < 1 then
						table.insert(znamky, `<font color="#7CE08A">{Texty.BOJ_ODOLAVA}</font>`)
					end
				end
				info.RichText = true
				info.TextSize = if #znamky > 0 then 14 else 16
				info.Size = UDim2.new(0.55, -126, 1, 0)
				info.Text = `HP {ja.maxZivoty} · ATK {ja.sila}` .. (if #znamky > 0 then "\n" .. table.concat(znamky, " · ") else "")
				local bojovat = tlacitko(radek, Texty.BOJOVAT, Color3.fromRGB(235, 100, 90))
				bojovat.AnchorPoint = Vector2.new(1, 0.5)
				bojovat.Position = UDim2.new(1, -8, 0.5, 0)
				bojovat.Size = UDim2.fromOffset(110, 38)
				prst(bojovat, function()
					Sit.zprava("SoubojStart"):FireServer(tvor.id)
				end)
			end
		end
	end)

	-- 2) Souboj
	local arena = Instance.new("Frame")
	arena.Size = UDim2.fromScale(1, 1)
	arena.BackgroundTransparency = 1
	arena.Visible = false
	arena.Parent = rodic

	local function panel(vpravo: boolean)
		local ramecek = Instance.new("Frame")
		ramecek.Position = if vpravo then UDim2.new(0.5, 6, 0, 0) else UDim2.new(0, 0, 0, 0)
		ramecek.Size = UDim2.new(0.5, -6, 0, 130)
		ramecek.BackgroundColor3 = SEDA
		ramecek.Parent = arena
		zaoblit(ramecek, 14)
		local portret = Obrazky.misto(ramecek, UDim2.fromOffset(43, 42), 76)
		local jmeno = text(ramecek, 22, Enum.TextXAlignment.Left)
		jmeno.Position = UDim2.fromOffset(82, 14)
		jmeno.Size = UDim2.new(1, -92, 0, 56)
		local pozadi = Instance.new("Frame")
		pozadi.Position = UDim2.new(0, 14, 1, -44)
		pozadi.Size = UDim2.new(1, -28, 0, 28)
		pozadi.BackgroundColor3 = TMAVA
		pozadi.Parent = ramecek
		zaoblit(pozadi, 10)
		local pruh = Instance.new("Frame")
		pruh.Size = UDim2.fromScale(1, 1)
		pruh.BackgroundColor3 = ZELENA
		pruh.Parent = pozadi
		zaoblit(pruh, 10)
		local cislo = text(pozadi, 16)
		cislo.Size = UDim2.fromScale(1, 1)
		cislo.ZIndex = 2
		return function(b: Boj.Bojovnik)
			local druh = Druhy.najit(b.druh)
			Obrazky.portret(portret, b.druh, false)
			jmeno.Text = Texty.level(if druh then druh.jmeno else "?", b.level)
			local pomer = math.clamp(b.zivoty / b.maxZivoty, 0, 1)
			TweenService:Create(pruh, TweenInfo.new(0.25), { Size = UDim2.fromScale(pomer, 1) }):Play()
			pruh.BackgroundColor3 = if pomer > 0.5 then ZELENA elseif pomer > 0.2 then Color3.fromRGB(240, 180, 50) else Color3.fromRGB(230, 80, 80)
			cislo.Text = `{b.zivoty} / {b.maxZivoty}`
		end
	end
	local ukazMe = panel(false)
	local ukazSoupere = panel(true)

	local zapis = text(arena, 18)
	zapis.Position = UDim2.fromOffset(0, 138)
	zapis.Size = UDim2.new(1, 0, 1, -200)
	zapis.TextWrapped = true
	zapis.TextColor3 = Color3.fromRGB(210, 216, 235)

	local zakladni = tlacitko(arena, Texty.UTOK_ZAKLADNI, Color3.fromRGB(80, 150, 235))
	zakladni.AnchorPoint = Vector2.new(0, 1)
	zakladni.Position = UDim2.new(0, 0, 1, 0)
	zakladni.Size = UDim2.new(0.5, -6, 0, 52)
	Obrazky.vedle(zakladni, "Souboj", 36)
	local element = tlacitko(arena, Texty.UTOK_ELEMENT, Color3.fromRGB(235, 100, 90))
	element.AnchorPoint = Vector2.new(1, 1)
	element.Position = UDim2.new(1, 0, 1, 0)
	element.Size = UDim2.new(0.5, -6, 0, 52)
	local zivel = Obrazky.vedle(element, "Ohen", 36)
	local dal = tlacitko(arena, Texty.POKRACOVAT, ZELENA)
	dal.AnchorPoint = Vector2.new(0.5, 1)
	dal.Position = UDim2.new(0.5, 0, 1, 0)
	dal.Size = UDim2.new(0.5, 0, 0, 52)
	dal.Visible = false

	prst(zakladni, function()
		Sit.zprava("SoubojUtok"):FireServer("zakladni")
	end)
	prst(element, function()
		Sit.zprava("SoubojUtok"):FireServer("element")
	end)
	prst(dal, function()
		souboj = nil
		Sit.zprava("SoubojKonec"):FireServer()
		arena.Visible = false
		vyber.Visible = true
	end)

	Sit.zprava("Souboj").OnClientEvent:Connect(function(zprava: ZpravaSouboje)
		souboj = zprava
		vyber.Visible = false
		arena.Visible = true
		ukazMe(zprava.ja)
		ukazSoupere(zprava.souper)
		local mujDruh = Druhy.najit(zprava.ja.druh)
		if mujDruh then Obrazky.nastav(zivel, mujDruh.elementy[1]) end
		local jehoDruh = Druhy.najit(zprava.souper.druh)
		local radkyZapisu = {}
		if zprava.dal and mujDruh then
			table.insert(radkyZapisu, Texty.zasah(mujDruh.jmeno, zprava.dal, zprava.mujNasobek or 1))
		end
		if zprava.dostal and jehoDruh then
			table.insert(radkyZapisu, Texty.zasah(jehoDruh.jmeno, zprava.dostal, zprava.jehoNasobek or 1))
		end
		if zprava.konec == "vyhra" then
			table.insert(radkyZapisu, `{Texty.VYHRA}  {Texty.odmena(zprava.odmena or 0)}`)
			if zprava.vejce then
				table.insert(radkyZapisu, Texty.vejceZdarma(zprava.vejce))
			end
			if zprava.gemy and zprava.gemy > 0 then
				table.insert(radkyZapisu, Texty.gemyZaVyhru(zprava.gemy))
			end
		elseif zprava.konec == "prohra" then
			table.insert(radkyZapisu, Texty.PROHRA)
			-- Jedna rada, co zkusit priste
			if mujDruh and jehoDruh then
				table.insert(radkyZapisu, if zprava.mujTyp == "element" and Boj.nasobekElementu(mujDruh.elementy, jehoDruh.elementy) < 1 then Texty.radaOdolny(jehoDruh.jmeno)
					elseif Boj.nasobekElementu(jehoDruh.elementy, mujDruh.elementy) > 1 then Texty.radaSilny(jehoDruh.jmeno)
					else Texty.RADA_PO_PROHRE_ROST)
			end
		end
		zapis.Text = table.concat(radkyZapisu, "\n")
		local konec = zprava.konec ~= nil
		zakladni.Visible = not konec
		element.Visible = not konec
		dal.Visible = konec
	end)
end

-- Obsah okna Castle: hnizda (co se v nich lihne), vylepseni hradu za gemy a balicky gemu za Robuxy
local function postavitHrad(rodic: Frame, vybratMisto: (hnizdo: number) -> ())
	local SIRKA_HNIZD = 0.42
	-- Vlevo hnizda pod sebou
	local radky = {}
	for n = 1, MAX_HNIZD do
		local ramecek = Instance.new("Frame")
		ramecek.Name = "Hnizdo" .. n
		ramecek.Position = UDim2.new(0, 0, 0, (n - 1) * 66)
		ramecek.Size = UDim2.new(SIRKA_HNIZD, -6, 0, 58)
		ramecek.BackgroundColor3 = SEDA
		ramecek.Parent = rodic
		zaoblit(ramecek, 14)
		local jmeno = text(ramecek, 18, Enum.TextXAlignment.Left)
		local obrazek = Obrazky.misto(ramecek, UDim2.fromOffset(28, 29), 48)
		jmeno.Position = UDim2.fromOffset(56, 4)
		jmeno.Size = UDim2.new(1, -110, 0, 24)
		jmeno.Text = Texty.hnizdoCislo(n)
		local popis = text(ramecek, 16, Enum.TextXAlignment.Left)
		popis.Position = UDim2.fromOffset(56, 28)
		popis.Size = UDim2.new(1, -110, 0, 24)
		popis.TextColor3 = Color3.fromRGB(170, 178, 200)
		Obrazky.limit(popis, 16)
		local lihnout = tlacitko(ramecek, Texty.VYLIHNOUT, ZELENA)
		lihnout.Name = "Vylihnout"
		lihnout.AnchorPoint = Vector2.new(1, 0.5)
		lihnout.Position = UDim2.new(1, -8, 0.5, 0)
		lihnout.Size = UDim2.fromOffset(88, 38)
		lihnout.TextSize = 19
		lihnout.Visible = false
		prst(lihnout, function()
			local s = stav
			if s and zbyvaV(vHnizde(s, n)) == 0 then
				vybratMisto(n)
			end
		end)
		radky[n] = { obrazek = obrazek, ramecek = ramecek, popis = popis, lihnout = lihnout }
	end
	local rada = text(rodic, 15, Enum.TextXAlignment.Left)
	rada.Position = UDim2.new(0, 4, 0, MAX_HNIZD * 66 + 2)
	rada.Size = UDim2.new(SIRKA_HNIZD, -14, 1, -(MAX_HNIZD * 66 + 2))
	rada.TextWrapped = true
	rada.TextYAlignment = Enum.TextYAlignment.Top
	rada.TextColor3 = Color3.fromRGB(170, 178, 200)
	rada.Text = Texty.GEMY_RADA

	-- Vpravo dve vylepseni a pod nimi balicky gemu
	local function karta(jmeno: string, nadpis: string, poradi: number, co: string)
		local ramecek = Instance.new("Frame")
		ramecek.Name = jmeno
		ramecek.Position = UDim2.new(SIRKA_HNIZD, 6, 0, (poradi - 1) * 100)
		ramecek.Size = UDim2.new(1 - SIRKA_HNIZD, -6, 0, 92)
		ramecek.BackgroundColor3 = SEDA
		ramecek.Parent = rodic
		zaoblit(ramecek, 14)
		local titul = text(ramecek, 20, Enum.TextXAlignment.Left)
		Obrazky.ikona(ramecek, if co == "hrad" then "Hnizdo" else "Cas", UDim2.fromOffset(25, 20), 24)
		titul.Position = UDim2.fromOffset(44, 6)
		titul.Size = UDim2.new(1, -180, 0, 26)
		titul.Text = nadpis
		local popis = text(ramecek, 15, Enum.TextXAlignment.Left)
		popis.Position = UDim2.fromOffset(14, 34)
		popis.Size = UDim2.new(1, -150, 0, 50)
		popis.TextWrapped = true
		popis.TextYAlignment = Enum.TextYAlignment.Top
		popis.TextColor3 = Color3.fromRGB(170, 178, 200)
		local kup = tlacitko(ramecek, Texty.VYLEPSIT, ZELENA)
		kup.Name = "Vylepsit"
		kup.AnchorPoint = Vector2.new(1, 0.5)
		kup.Position = UDim2.new(1, -10, 0.5, 0)
		kup.Size = UDim2.fromOffset(120, 56)
		kup.TextSize = 18
		Obrazky.vedle(kup, "Gemy", 24)
		prst(kup, function()
			if kup.Active then
				Sit.zprava("Vylepsit"):FireServer(co)
			end
		end)
		return { popis = popis, kup = kup }
	end
	local vicHnizd = karta("VicHnizd", Texty.VIC_HNIZD, 1, "hrad")
	local rychlost = karta("Rychlost", Texty.RYCHLA_HNIZDA, 2, "hnizdo")

	-- Balicky gemu za Robuxy. Cenu urcuje Roblox; balicek s id 0 se neukaze.
	local balicky = Instance.new("Frame")
	balicky.Name = "Balicky"
	balicky.Position = UDim2.new(SIRKA_HNIZD, 6, 0, 200)
	balicky.Size = UDim2.new(1 - SIRKA_HNIZD, -6, 1, -200)
	balicky.BackgroundTransparency = 1
	balicky.Parent = rodic
	local radaBalicku = Instance.new("UIListLayout")
	radaBalicku.FillDirection = Enum.FillDirection.Horizontal
	radaBalicku.SortOrder = Enum.SortOrder.LayoutOrder
	radaBalicku.Padding = UDim.new(0, 8)
	radaBalicku.Parent = balicky
	for poradi, balicek in Config.GEMY.BALICKY do
		if balicek.id ~= 0 then
			local kup = tlacitko(balicky, "...", VYPNUTA)
			kup.Name = "Balicek" .. poradi
			kup.LayoutOrder = poradi
			kup.Size = UDim2.new(1 / #Config.GEMY.BALICKY, -6, 1, 0)
			kup.TextSize = 17
			kup.Active = false
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(balicek.id, Enum.InfoType.Product)
				end)
				if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
					kup.Text = Texty.balicekGemu(balicek.gemy, info.PriceInRobux)
					kup.BackgroundColor3 = BARVA_GEMU
					kup.TextColor3 = TMAVA
					kup.Active = true
				else
					kup.Text = Texty.PASS_NEDOSTUPNY
				end
			end)
			prst(kup, function()
				if kup.Active then
					MarketplaceService:PromptProductPurchase(hrac, balicek.id)
				end
			end)
		end
	end

	local function nastavit(prvky: { popis: TextLabel, kup: TextButton }, popis: string, cena: number?, zamceno: boolean)
		prvky.popis.Text = popis
		local lze = cena ~= nil and not zamceno and mamGemu() >= cena
		prvky.kup.Text = if cena and not zamceno then `{Texty.VYLEPSIT}\n{Texty.cenaGemy(cena)}` else Texty.VYLEPSENI_MAX
		prvky.kup.Active = lze
		prvky.kup.AutoButtonColor = lze
		prvky.kup.BackgroundColor3 = if lze then ZELENA else VYPNUTA
	end
	table.insert(obnovovace, function()
		local s = stav
		if not s or not rodic.Visible then
			return
		end
		local hnizd = pocetHnizd()
		for n, radek in radky do
			local lihen = vHnizde(s, n)
			local zbyva = zbyvaV(lihen)
			local druh = lihen and Druhy.najit(lihen.druh)
			radek.ramecek.BackgroundTransparency = if n <= hnizd then 0 else 0.5
			radek.lihnout.Visible = druh ~= nil and zbyva == 0
			radek.popis.Size = UDim2.new(1, if radek.lihnout.Visible then -156 else -64, 0, 24)
			if druh and n <= hnizd then
				Obrazky.portret(radek.obrazek, druh.id, true)
			else
				Obrazky.nastav(radek.obrazek, if n > hnizd then "Zamek" else "Hnizdo")
			end
			radek.popis.Text = if n > hnizd then Texty.HNIZDO_ZAMCENE
				elseif druh and zbyva and zbyva > 0 then Texty.lihneSe(druh.jmeno, zbyva)
				elseif druh then druh.jmeno
				else Texty.HNIZDO_PRAZDNE
		end
		local koupeno = s.hrad or 0
		nastavit(vicHnizd, Texty.vicHnizdPopis(hnizd, MAX_HNIZD), Config.HRAD.CENA_HNIZDA[koupeno + 1], hnizd >= MAX_HNIZD)
		local uroven = s.hnizdo or 0
		local ted = Config.HRAD.RYCHLOST[uroven]
		local dalsi = Config.HRAD.RYCHLOST[uroven + 1]
		local procent = math.floor((if ted then ted.nasobek else 1) * 100 + 0.5)
		nastavit(rychlost, Texty.rychlaHnizdaPopis(uroven, #Config.HRAD.RYCHLOST, procent), if dalsi then dalsi.gemy else nil, false)
	end)
end

-- Obsah okna Passes: tri game passy, kazdy s tlacitkem na koupi
local function postavitPassy(rodic: Frame)
	local rada = Instance.new("UIListLayout")
	rada.FillDirection = Enum.FillDirection.Horizontal
	rada.SortOrder = Enum.SortOrder.LayoutOrder
	rada.Padding = UDim.new(0, 10)
	rada.Parent = rodic

	local passy = {
		{ klic = "RYCHLE_LIHNUTI", znak = "x2", jmeno = Texty.PASS_RYCHLE_LIHNUTI, popis = Texty.PASS_RYCHLE_LIHNUTI_POPIS, barva = Color3.fromRGB(240, 150, 40) },
		{ klic = "DVOJITE_JIDLO", znak = "x2", jmeno = Texty.PASS_DVOJITE_JIDLO, popis = Texty.PASS_DVOJITE_JIDLO_POPIS, barva = Color3.fromRGB(200, 60, 110) },
		{ klic = "DRUHA_LIHEN", znak = "+1", jmeno = Texty.PASS_DRUHA_LIHEN, popis = Texty.PASS_DRUHA_LIHEN_POPIS, barva = Color3.fromRGB(150, 110, 220) },
	}
	for poradi, pass in passy do
		local id: number = (Config.PASSY :: { [string]: number })[pass.klic] or 0

		local karta = Instance.new("Frame")
		karta.Name = pass.klic
		karta.LayoutOrder = poradi
		karta.Size = UDim2.new(1 / #passy, -7, 1, 0)
		karta.BackgroundColor3 = SEDA
		karta.Parent = rodic
		zaoblit(karta, 14)

		local klic = if pass.klic == "DVOJITE_JIDLO" then "bobule" elseif pass.klic == "DRUHA_LIHEN" then "Hnizdo" else "Cas"
		local ikona = Obrazky.ikona(karta, klic, UDim2.new(0.5, -12, 0, 54), 72)
		local znak = text(karta, 23)
		znak.Position = UDim2.new(0.5, 6, 0, 58)
		znak.Size = UDim2.fromOffset(50, 32)
		znak.BackgroundTransparency = 0
		znak.BackgroundColor3 = pass.barva
		znak.ZIndex = ikona.ZIndex + 1
		zaoblit(znak, 10)
		obrys(znak, 2)
		znak.Text = pass.znak

		local jmeno = text(karta, 22)
		jmeno.Position = UDim2.fromOffset(0, 100)
		jmeno.Size = UDim2.new(1, 0, 0, 28)
		jmeno.Text = pass.jmeno

		local popis = text(karta, 16)
		popis.Position = UDim2.fromOffset(12, 130)
		popis.Size = UDim2.new(1, -24, 0, 60)
		popis.TextWrapped = true
		popis.TextYAlignment = Enum.TextYAlignment.Top
		popis.TextColor3 = Color3.fromRGB(170, 178, 200)
		popis.Text = pass.popis

		local kup = tlacitko(karta, "...", VYPNUTA)
		kup.Name = "Koupit"
		kup.AnchorPoint = Vector2.new(0.5, 1)
		kup.Position = UDim2.new(0.5, 0, 1, -10)
		kup.Size = UDim2.new(1, -20, 0, 44)

		-- Cenu urcuje Roblox, ne hra
		local cena: number? = nil
		local nacteno = id == 0
		if id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.GamePass)
				end)
				if ok and typeof(info) == "table" and info.IsForSale and typeof(info.PriceInRobux) == "number" then
					cena = info.PriceInRobux
				end
				nacteno = true
			end)
		end

		prst(kup, function()
			if id ~= 0 and cena and not mamPass(pass.klic) then
				MarketplaceService:PromptGamePassPurchase(hrac, id)
			end
		end)
		table.insert(obnovovace, function()
			local c = cena
			if mamPass(pass.klic) then
				kup.Text = Texty.PASS_MAM
				kup.BackgroundColor3 = VYPNUTA
			elseif c then
				kup.Text = Texty.cenaPassu(c)
				kup.BackgroundColor3 = ZELENA
			else
				kup.Text = if nacteno then Texty.PASS_NEDOSTUPNY else "..."
				kup.BackgroundColor3 = VYPNUTA
			end
		end)
	end
end

local function postavitMenu(gui: Frame): Frame
	local vybratDomov: (hnizdo: number) -> ()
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
	local function meritkoOkna(): number
		return math.clamp((gui.Size.Y.Offset - 164) / 400, 0.5, 1)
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
	local zalozky = {
		{ jmeno = "Obchod", text = Texty.OBCHOD, barva = ZELENA, obsah = novyObsah("Obchod") },
		{ jmeno = "Farma", text = Texty.FARMA, barva = Color3.fromRGB(200, 150, 60), obsah = novyObsah("Farma") },
		{ jmeno = "Sbirka", text = Texty.SBIRKA, barva = Color3.fromRGB(80, 150, 235), obsah = novyObsah("Sbirka") },
		{ jmeno = "Souboj", text = Texty.SOUBOJ, barva = Color3.fromRGB(235, 100, 90), obsah = novyObsah("Souboj") },
		{ jmeno = "Passy", text = Texty.PASSY, barva = Color3.fromRGB(150, 110, 220), obsah = novyObsah("Passy") },
		{ jmeno = "Hrad", text = Texty.HRAD, barva = Color3.fromRGB(60, 170, 200), obsah = novyObsah("Hrad") },
	}
	postavitFarmu(zalozky[2].obsah)
	postavitSbirku(zalozky[3].obsah)
	postavitSouboj(zalozky[4].obsah)
	postavitPassy(zalozky[5].obsah)
	postavitHrad(zalozky[6].obsah, function(hnizdo: number)
		vybratDomov(hnizdo)
	end)

	local okraje: {[string]: UIStroke} = {}
	local otevrene: string? = nil
	local prepnout: (jmeno: string?) -> ()
	function vybratDomov(hnizdo: number)
		prepnout(nil)
		Stavba.otevrit(true, hnizdo)
	end
	function prepnout(jmeno: string?)
		if jmeno == otevrene then jmeno = nil end
		local byloOtevrene = okno.Visible
		otevrene = jmeno
		for _, zalozka in zalozky do
			local aktivni = zalozka.jmeno == jmeno
			zalozka.obsah.Visible = aktivni
			okraje[zalozka.jmeno].Color = if aktivni then Color3.fromRGB(255, 219, 88) else TMAVA
			if aktivni then
				nadpis.Text = zalozka.text
				okraj.Color = zalozka.barva
				Obrazky.nastav(symbol, zalozka.jmeno)
			end
		end
		okno.Visible = jmeno ~= nil
		if okno.Visible and not byloOtevrene then
			if animace then animace:Cancel() end
			local cil = meritkoOkna()
			mera.Scale = cil * 0.94
			animace = TweenService:Create(mera, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Scale = cil })
			animace:Play()
		end
	end
	prst(zavrit, function()
		prepnout(nil)
	end)
	postavitObchod(zalozky[1].obsah, vybratDomov)

	local lista = Instance.new("Frame")
	lista.Name = "Menu"
	lista.AnchorPoint = Vector2.new(0.5, 1)
	lista.Position = UDim2.new(0.5, 0, 1, -12)
	lista.Size = UDim2.fromOffset(7 * 104 + 6 * 8, 72)
	lista.BackgroundTransparency = 1
	lista.Parent = gui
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
		local t = dlazdice(zalozka.jmeno, zalozka.text, zalozka.barva, poradi)
		if zalozka.jmeno == "Hrad" or zalozka.jmeno == "Farma" then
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
	end)
	return okno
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
	rada.BackgroundTransparency = 0.2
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
		[Texty.RADA_SKLID] = "Farma",
		[Texty.RADA_ROSTE] = "Zlato",
		[Texty.RADA_ZAHON] = "Build",
		[Texty.RADA_ZASAD] = "Farma",
		[Texty.PLNY_HABITAT] = "Zlato",
		[Texty.RADA_PRISTAV] = "Pristav",
	}
	table.insert(obnovovace, function()
		local s = stav
		if not s then
			return
		end
		local zbyva = zbyvaLihnuti()
		local napoveda: string? = nil
		-- Na navsteve: cizi ostrov pozname podle atributu VlastnikId na jeho modelu
		local naOstrove = hrac:GetAttribute("NaOstrove")
		local hostitel: Player? = nil
		if typeof(naOstrove) == "number" and naOstrove > 0 and naOstrove ~= hrac:GetAttribute("Ostrov") then
			local ostrovy = workspace:FindFirstChild("Ostrovy")
			local model = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. naOstrove)
			local vlastnik = model and model:GetAttribute("VlastnikId")
			hostitel = if typeof(vlastnik) == "number" then Players:GetPlayerByUserId(vlastnik) else nil
		end
		if hostitel then
			napoveda = Texty.navsteva(hostitel.DisplayName)
		elseif #s.tvorove == 0 then
			local nese = s.nese ~= nil and s.nese ~= ""
			napoveda = if s.startHotov == false and not nese then Texty.RADA_VEZMI_VEJCE
				elseif nese then (if volneHnizdo() then Texty.RADA_NES_DONES else Texty.RADA_NES_PLNO)
				elseif #s.habitaty == 0 then Texty.radaHabitat(zivelVejce(s))
				elseif zbyva == nil then Texty.RADA_KUP_VEJCE
				elseif zbyva > 0 then (if s.zahonu == 0 then Texty.RADA_LIHNE_SE_ZAHON else Texty.RADA_LIHNE_SE)
				else Texty.RADA_VYLIHNI
		elseif s.patro == 0 then
			-- Po vylihnuti vede rada podle toho, co hrac zrovna muze udelat
			local nejvyssi = 1
			for _, tvor in s.tvorove do
				nejvyssi = math.max(nejvyssi, tvor.level)
			end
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
			napoveda = if nejvyssi > 1 then Texty.RADA_BOJUJ
				elseif s.jidlo >= Config.TVOROVE.JIDLA_NA_KRMENI then Texty.RADA_NAKRM
				elseif zrale then Texty.RADA_SKLID
				elseif roste then Texty.RADA_ROSTE
				elseif s.zahonu == 0 then Texty.RADA_ZAHON
				else Texty.RADA_ZASAD
		elseif plnyHabitat(s) then
			napoveda = Texty.PLNY_HABITAT
		elseif (hrac:GetAttribute("Melodii") or 0) == 0 and hrac:GetAttribute("VPristavu") ~= true then
			-- Po prvni vyhre ve vezi pozveme hrace do pristavu (jen dokud nema zadnou melodii)
			napoveda = Texty.RADA_PRISTAV
		end
		rada.Visible = napoveda ~= nil and hrac:GetAttribute("VPristavu") ~= true and not okno.Visible
		if napoveda and rada.Visible then
			pokyn.Text = napoveda
			Obrazky.nastav(obrazekRady, if hostitel then "Domu" else obrazkyRad[napoveda] or "Build")
		end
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
