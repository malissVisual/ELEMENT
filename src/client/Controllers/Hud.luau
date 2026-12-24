--!strict
-- HUD: zlato v rohu, vyber vydelku, menu a obchod s vajicky.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Gemy = require(script.Parent.Parent.Gemy)
local HudLista = require(script.Parent.Parent.HudLista)
local HudMena = require(script.Parent.Parent.HudMena)
local HudRada = require(script.Parent.Parent.HudRada)
local Klavesy = require(script.Parent.Parent.Klavesy)
local Odemceni = require(script.Parent.Parent.Odemceni)
local RadyNovinek = require(script.Parent.Parent.RadyNovinek)
local Stavba = require(script.Parent.Parent.Stavba)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local OknoBoj = require(script.Parent.Parent.OknoBoj)
local OknoHnizda = require(script.Parent.Parent.OknoHnizda)
local OknoKrizeni = require(script.Parent.Parent.OknoKrizeni)
local OknoObchod = require(script.Parent.Parent.OknoObchod)
local OknoPassy = require(script.Parent.Parent.OknoPassy)
local PruhSouboje = require(script.Parent.Parent.PruhSouboje)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local Mazlicci = require(script.Parent.Mazlicci)
local Milnik = require(script.Parent.Milnik)

local Hud = {}
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Zony = require(ReplicatedStorage.Shared.Zony)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)

type StavLihne = { druh: string, zbyva: number, cas: number? } -- cas = celkova doba lihnuti (stare vejce ji nema)

type Stav = {
	habitaty: { { id: number, element: string, uroven: number, puvodni: boolean?, o: number, x: number, z: number, zlato: number, prijem: number, strop: number } },
	zahony: { { o: number, x: number, z: number, uroven: number?, stavi: Stavenist.Stavi? } }, -- stavi = pracuje na ni stavebnik
	arena: { o: number, x: number, z: number, stavi: Stavenist.Stavi? }?, -- arena na souboje (nil = nestoji, bez ni se nebojuje)
	arenaZdarma: boolean?, -- hrac ma arenu v zasobe a postavi ji za 0
	chovna: { o: number, x: number, z: number, stavi: Stavenist.Stavi? }?, -- chovna na krizeni (nil = nestoji, bez ni se nekrizi)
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

local Rady = Texty.RADY -- kratke rady (client/HudRada)
local hrac = Players.LocalPlayer
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local ZELENA = Styl.ZELENA

local stav: Stav? = nil
local stavPrijat = 0 -- os.clock(), kdy stav prisel
local obnovovace: { () -> () } = {} -- funkce, ktere prekresli casti HUDu
local cekaRadaOstrova = false -- hrac dostal novy ostrov a rada o nem jeste nedobehla: stitek milniku pocka (T47)
local radiDlazdici: string? = nil -- dlazdice, kterou chce otevrit rada nahore (sipka v client/HudLista)
local poStavu: { () -> () } = {} -- funkce, ktere se zavolaji, kdyz prijde novy stav

-- Rada, kterou ma hrac prave na ocich; Controllers/Stopa podle ni ukaze cestu ve svete
export type RadaTed = {
	text: string, citac: string, obrazek: string,
	vede: boolean, -- sipky smi vest (novacek, nebo si hrac ukol vybral)
	kusy: { Stavby.Kus }, -- ktere kusy neporadku ma odklidit
	stav: Stav,
	ubehlo: number, -- sekund od chvile, kdy stav prisel
}
local radaTed: RadaTed? = nil

local function zaoblit(prvek: GuiObject, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = prvek
end

-- Hotovy ramecek z jineho modulu (HudMena, HudRada) predela na kostku: vystupky nahore, plasticka hrana dole.
-- Vystupky drzi podil sirky, protoze karta rady sirku meni. Lesk lezi pod obsahem.
local function kostka(prvek: GuiObject, vyska: number, barva: Color3, kolik: number)
	Styl.vystupky(prvek, barva, 0, kolik)
	Styl.plastika(prvek, vyska, 5)
	local i = 0
	for _, d in prvek:GetChildren() do
		if d:IsA("GuiObject") and d.Name == "Stud" then
			i += 1
			d.Position = UDim2.new((i - 0.5) / kolik, -8, 0, -6)
		elseif d:IsA("GuiObject") and d.Name == "Shine" then
			d.ZIndex = 0
		end
	end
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

-- m = meritko celeho HUDu
local function obnovitDotyky(m: number)
	for i = #dotyky, 1, -1 do
		local d = dotyky[i]
		local t = d.tlacitko
		if t.Parent == nil then
			table.remove(dotyky, i) -- radek seznamu zanikl i s tlacitkem a pruhy
			continue
		end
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

local function postavitZlato(gui: Frame)
	-- Desticky se meni jen, kdyz je na ne videt (client/HudMena): po filmu, souboji nebo okne pres celou
	-- obrazovku se zmena teprve prehraje
	local vrstva = gui.Parent
	local function jeVidet(): boolean
		return gui.Visible and vrstva ~= nil and vrstva:IsA("ScreenGui") and vrstva.Enabled and not Okna.zakryva()
	end
	local mince = HudMena.pocitadlo(gui, { jmeno = "Zlato", obrazek = "Zlato", x = 16, sirka = 150, barva = Styl.ZLATA, zkratit = 1000000 }, jeVidet)
	local jidlo = HudMena.pocitadlo(gui, { jmeno = "Jidlo", obrazek = "bobule", x = 174, sirka = 122, barva = Styl.KREM, zkratit = 100000 }, jeVidet)
	local gemy = HudMena.pocitadlo(gui, { jmeno = "Gemy", obrazek = "Gemy", x = 304, sirka = 104, barva = Styl.TYRKYS, zkratit = 10000 }, jeVidet)
	-- Kazda mena ma pod obrazkem dlazdici ve sve barve a stejne barevne vystupky
	local function ozdobit(jmeno: string, barva: Color3, kolik: number)
		local karta = gui:FindFirstChild(jmeno)
		if not karta or not karta:IsA("Frame") then
			return
		end
		kostka(karta, 46, barva, kolik)
		local dlazdice = Styl.ram(karta, "Tile", 5, 4, 40, 35, Styl.PANEL:Lerp(barva, 0.5), 9)
		dlazdice.ZIndex = 0
		local cislo = karta:FindFirstChild("Cislo")
		if cislo and cislo:IsA("TextLabel") then
			Styl.obrys(cislo, 2)
		end
	end
	ozdobit("Zlato", Styl.AKCENT.Obchod, 4)
	ozdobit("Jidlo", Styl.AKCENT.Farma, 3)
	ozdobit("Gemy", Styl.AKCENT.Pristav, 3)
	local gemyKarta = gui:FindFirstChild("Gemy") :: Frame?
	if gemyKarta then
		gemyKarta.Visible = Gemy.videt()
	end
	local function obnovit()
		-- Nez server nacte profil, atributy nejsou: desticka by jinak od nuly "vydelala" cele jmeni
		if hrac:GetAttribute("Zlato") ~= nil then
			mince.nastavit(zlato())
		end
		-- Gemy az s otevrenou jeskyni. Tehdy desticka naskoci a co hrac nasbiral driv, do ni prileti.
		if gemyKarta and Gemy.videt() then
			if not gemyKarta.Visible then
				gemyKarta.Visible = true
				Styl.poskocit(gemyKarta, 1.6)
			end
			gemy.nastavit(mamGemu())
		elseif gemyKarta and hrac:GetAttribute("Zlato") ~= nil then
			gemyKarta.Visible = false
			gemy.nastavit(0)
		end
	end
	hrac:GetAttributeChangedSignal("Zlato"):Connect(obnovit)
	hrac:GetAttributeChangedSignal("Gemy"):Connect(obnovit)
	obnovit()
	local osazenych = 0
	table.insert(poStavu, function()
		local s = stav
		if s then
			local pocet = 0
			for _, pole in s.farma do
				if pole.plodina ~= "" then
					pocet += 1
				end
			end
			-- Sklizen kliknutim ve svete: plody k desticce posila Controllers/Sber
			jidlo.nastavit(s.jidlo, pocet < osazenych and not Okna.jeOtevrene())
			osazenych = pocet
		end
	end)
	table.insert(obnovovace, function()
		mince.tik()
		jidlo.tik()
		gemy.tik()
	end)

	local vyber = tlacitko(gui, "", ZELENA)
	vyber.Name = "Vybrat"
	vyber.Position = UDim2.fromOffset(16, 68)
	vyber.Size = UDim2.fromOffset(150, 44)
	Styl.nastred(vyber)
	vyber.Visible = false
	Styl.plastika(vyber, 44, 5)
	Styl.obtah(vyber, Styl.INK, 2.5)
	-- Napis je vlastni prvek: prechod tlacitka by obarvil i jeho text. Nizky, aby se castka nezalomila.
	local vyberNapis = Styl.text(vyber, "Caption", 8, 6, 134, 28, 21)
	Styl.obrys(vyberNapis, 1.8)
	-- Vsechno naraz sbira pass Collect All (zadani autora 20. 12.). Dokud pass neni zalozeny (ID 0), plati
	-- vsem. Bez passu ma tlacitko zamek a otevre zalozku Passes; sbira se kliknutim na ikony nad budovami
	-- (Controllers/Sber). Server hromadny sber bez passu odmitne (Tvorove.vybrat).
	local function smimSbiratVse(): boolean
		return (Config.PASSY :: { [string]: number }).SBER_VSEHO == 0 or mamPass("SBER_VSEHO")
	end
	local zamekSberu = Obrazky.ikona(vyber, "Zamek", UDim2.new(0, 22, 0.5, -2), 26)
	zamekSberu.Visible = false
	prst(vyber, function()
		if smimSbiratVse() then
			Sit.zprava("Vybrat"):FireServer()
			hrac:SetAttribute("SberVse", os.clock()) -- Controllers/Sber ukaze prilet k pocitadlum
		else
			Hud.otevrit("Passy")
		end
	end)

	local pobidka = 0 -- kdy Collect naposled poskocil (nektera pokladna je plna)
	table.insert(obnovovace, function()
		local s = stav
		local ceka = if s then cekaZlata(s) else 0
		-- Vysoky panel vybehu vlevo (telefon) by Collect a prijem z pulky zakryl: schovaji se s nim jako stitek milniku
		local panel = hrac:GetAttribute("PanelVybehu")
		local podPanelem = false
		if typeof(panel) == "Rect" then
			local odkud, velikost = vyber.AbsolutePosition, vyber.AbsoluteSize
			podPanelem = odkud.X < panel.Max.X and odkud.X + velikost.X > panel.Min.X and odkud.Y < panel.Max.Y and odkud.Y + velikost.Y > panel.Min.Y
		end
		mince.pod(if s and s.prijem > 0 then Texty.zaMinutu(math.floor(s.prijem * 60 + 0.5)) else "")
		if not s or (s.prijem <= 0 and ceka <= 0) or podPanelem or Okna.jeOtevrene() then
			vyber.Visible = false
			return
		end
		vyber.Visible = true
		local zamceno = not smimSbiratVse()
		zamekSberu.Visible = zamceno
		vyberNapis.Position = UDim2.fromOffset(if zamceno then 38 else 8, 6)
		vyberNapis.Size = UDim2.fromOffset(if zamceno then 106 else 134, 28)
		vyberNapis.Text = `{Texty.VYBRAT} +{if ceka >= 100000 then Styl.kratce(ceka) else Styl.sCarkami(ceka)}`
		vyber.BackgroundColor3 = if zamceno then Styl.KARTA elseif ceka > 0 then ZELENA else Styl.PANEL
		if not zamceno and os.clock() - pobidka > 3 and plnyHabitat(s) then
			pobidka = os.clock()
			Styl.poskocit(vyber, 1.1)
		end
	end)

	-- Stitek s dalsim milnikem souostrovi (Controllers/Milnik): pod prijmem za minutu, nebo na miste Collect,
	-- dokud neni co vybirat. Jen na pohled. Schova se pri scene,
	-- mimo vlastni souostrovi a pod panelem vybehu; v Build je vypnuty cely HUD.
	local cilRam, ukazCil = Milnik.postavit(gui, { text = text, zaoblit = zaoblit })
	table.insert(obnovovace, function()
		local s = stav
		if not s then
			cilRam.Visible = false
			return
		end
		local maCo = ukazCil(s :: any)
		cilRam.Position = UDim2.fromOffset(16, (if vyber.Visible then 126 else 76) + 72) -- pod dlazdici ukolu
		local naOstrove = hrac:GetAttribute("NaOstrove")
		local doma = hrac:GetAttribute("VPristavu") ~= true and (naOstrove == nil or naOstrove == hrac:GetAttribute("Ostrov"))
		local hraciGui = hrac:FindFirstChildOfClass("PlayerGui")
		local scena = hraciGui ~= nil and (hraciGui:FindFirstChild("HatchScene") ~= nil or hraciGui:FindFirstChild("IslandScene") ~= nil)
		local panel = hrac:GetAttribute("PanelVybehu")
		local podPanelem = false
		if typeof(panel) == "Rect" then
			local odkud, velikost = cilRam.AbsolutePosition, cilRam.AbsoluteSize
			podPanelem = odkud.X < panel.Max.X and odkud.X + velikost.X > panel.Min.X and odkud.Y < panel.Max.Y and odkud.Y + velikost.Y > panel.Min.Y
		end
		-- Jedna vec naraz: dokud jsou vlevo ukoly, stitek s dalsim cilem mlci (oslavu splneni ale ukaze)
		local radi = gui:FindFirstChild("Rada")
		local ticho = radi ~= nil and radi:IsA("GuiObject") and radi.Visible and cilRam:GetAttribute("Party") ~= true
		cilRam.Visible = maCo and not ticho and not Okna.jeOtevrene() and doma and not scena and not podPanelem and not cekaRadaOstrova
	end)
end

-- Otevre v okne zalozku podle jmena a necha ji otevrenou (nastavi postavitMenu). Pouziva ho karta
-- prazdneho hnizda (Shop) a vyzva u veze (Controllers/Hnizda pres Hud.otevrit).
local otevritOkno: ((jmeno: string) -> ())? = nil

-- Plati ted klavesove zkratky hlavni obrazovky? Ne ve stavbe (Q tam rusi), v souboji, pri scene ani pri priletu.
local smiZkratky: () -> boolean = function()
	return false
end

local function postavitMenu(gui: Frame)
	local vybratDomov: (hnizdo: number) -> ()
	local stavetArenu: () -> () -- zavre okno a otevre Build s umistovanim areny
	local lista: HudLista.Lista -- dolni dlazdice (client/HudLista), stavi se niz
	-- Panel vybehu (Controllers/VybehPanel) hlasi svuj obdelnik. Se ctyrmi mazlicky je na telefonu vyssi
	-- nez misto nad dlazdicemi a cast z nich by zakryl (T45): dlazdice se pak schovaji jako pod oknem
	-- a vrati se, az hrac panel zavre.
	local function podPanelem(): boolean
		local panel = hrac:GetAttribute("PanelVybehu")
		if typeof(panel) ~= "Rect" or not lista then
			return false
		end
		local odkud, velikost = lista.ram.AbsolutePosition, lista.ram.AbsoluteSize
		return odkud.X < panel.Max.X and odkud.X + velikost.X > panel.Min.X and odkud.Y < panel.Max.Y and odkud.Y + velikost.Y > panel.Min.Y
	end
	local function ukazatListu()
		if lista then -- pri stavbe HUDu jeste neexistuje
			lista.ukazat(not Okna.zakryva() and not podPanelem())
		end
	end
	gui:GetPropertyChangedSignal("Size"):Connect(ukazatListu)

	-- Samostatna okna (client/Okna) maji tady jen dlazdici. Farmu a Sbirku stavi Controllers/Vyloha
	-- a Controllers/Mazlicci, ostatni client/OknoObchod, OknoBoj, OknoPassy, OknoHnizda a OknoKrizeni.
	-- Okno Breed (Krizeni) dlazdici nema: otevira se u chovny a tlacitkem ve sbirce.
	local zalozky: { HudLista.Polozka } = {
		{ jmeno = "Build", text = Texty.STAVET, klavesa = "B" },
		{ jmeno = "Obchod", text = Texty.OBCHOD },
		{ jmeno = "Farma", text = Texty.FARMA },
		{ jmeno = "Sbirka", text = Texty.SBIRKA, klavesa = "P" },
		{ jmeno = "Souboj", text = Texty.SOUBOJ },
		{ jmeno = "Passy", text = Texty.PASSY },
		{ jmeno = "Hrad", text = Texty.HRAD },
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
	function prepnout(jmeno: string?)
		if jmeno == otevrene then jmeno = nil end
		if jmeno then
			Okna.otevrit(jmeno) -- zbytek dokonci poZmene niz
		else
			Okna.zavrit()
		end
	end
	-- Samostatne okno se otevrelo (i klikem na farmu ve svete) nebo zavrelo
	Okna.poZmene(function(jmeno: string?)
		otevrene = jmeno
		if lista then
			lista.otevrena(jmeno)
		end
		ukazatListu() -- schova nebo vrati dolni dlazdice
	end)
	otevritOkno = function(jmeno: string)
		if otevrene ~= jmeno then
			prepnout(jmeno)
		end
	end
	-- Souboj se ovlada pres celou obrazovku (client/PruhSouboje), HUD mezitim zmizi
	PruhSouboje.postavit({
		zacit = function(): boolean
			if otevrene ~= "Souboj" or not Okna.jeOtevrene() then
				return false
			end
			Okna.zavrit()
			return true
		end,
		hud = function(videt: boolean)
			gui.Visible = videt
		end,
		zpet = function()
			Okna.otevrit("Souboj")
		end,
	})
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
		zlato = zlato,
		vybratMisto = vybratDomov,
		obchod = otevriJine("Obchod"),
	})
	local kreslitKrizeni = OknoKrizeni.postavit({
		stav = function(): OknoKrizeni.Stav?
			return stav :: any
		end,
		zbyva = function(): number
			local k = if stav then stav.krizeni else nil
			return if k then math.max(0, k.zbyva - (os.clock() - stavPrijat)) else 0
		end,
		zlato = zlato,
		volneHnizdo = volneHnizdo,
		muzeVejce = muzeVejce,
		stavetChovnu = function()
			prepnout(nil)
			Stavba.otevritStavbu("chovna")
		end,
		stavet = function()
			prepnout(nil)
			Stavba.otevrit(false)
		end,
		hnizda = otevriJine("Hrad"),
	})
	local kreslitBoj = OknoBoj.postavit(function(): OknoBoj.Stav?
		return stav :: any
	end, function()
		stavetArenu()
	end)
	table.insert(obnovovace, kreslitObchod)
	table.insert(obnovovace, kreslitHnizda)
	table.insert(obnovovace, kreslitKrizeni)
	table.insert(poStavu, kreslitKrizeni)
	table.insert(obnovovace, OknoPassy.postavit())
	table.insert(poStavu, kreslitBoj)

	local function klik(jmeno: string)
		if jmeno == "Build" then
			prepnout(nil)
			Stavba.otevrit(false)
		else
			prepnout(jmeno)
		end
	end
	lista = HudLista.postavit(gui, zalozky, prst, klik)
	-- Zkratky: B stavi, P otevre a zavre mazlicky. Plati jako tlacitko, takze jen kdyz je dlazdice videt.
	for klavesa, jmeno in { [Enum.KeyCode.B] = "Build", [Enum.KeyCode.P] = "Sbirka" } :: { [Enum.KeyCode]: string } do
		Klavesy.akce(jmeno, klavesa, function()
			if smiZkratky() and Odemceni.ma(jmeno) and (lista.ram.Visible or otevrene == jmeno) then
				klik(jmeno)
			end
		end)
	end
	hrac:GetAttributeChangedSignal("PanelVybehu"):Connect(ukazatListu)
	-- Novy hrac ma dlazdice postupne (client/Odemceni), kdo uz hraje, hned vsechny
	Odemceni.poZmene(lista.pridat)
	for _, z in zalozky do
		if Odemceni.ma(z.jmeno) then
			lista.pridat(z.jmeno, false)
		end
	end
	-- Odznak rika, proc dlazdici otevrit: zrala plodina a pocet farem, hotova vejce, vejce v chovne, novinka v knize.
	-- Zamek: Battle bez areny a Farm bez farmy. Okno po kliknuti vysvetli, jak budovu ziskat.
	table.insert(obnovovace, function()
		local s = stav
		if not s then return end
		local zralych = 0
		local plodina = "Farma"
		for _, pole in s.farma do
			if pole.plodina ~= "" and pole.zbyva <= os.clock() - stavPrijat then
				zralych += 1
				plodina = string.split(pole.plodina, "+")[1] -- "dyne+zlata" = vzacna uroda
			end
		end
		lista.odznak("Farma", if zralych > 0 then plodina else nil, zralych)
		local hotovych = 0
		for n = 1, MAX_HNIZD do
			if zbyvaV(vHnizde(s, n)) == 0 then
				hotovych += 1
			end
		end
		lista.odznak("Hrad", if hotovych > 0 then "Hnizdo" else nil, hotovych)
		lista.odznak("Sbirka", if zbyvaKrizeni() == 0 then "Krizeni" elseif Mazlicci.novinka() then "Kniha" else nil)
		lista.zamknout("Souboj", not Stavenist.slouzi(s.arena))
		lista.zamknout("Farma", not Stavenist.maFarmu(s.zahony))
		if radiDlazdici then
			Odemceni.potrebuje(radiDlazdici)
		end
		lista.radit(radiDlazdici)
		lista.tik()
	end)
end

-- Otevre okno se zalozkou podle jmena ("Hrad" = hnizda). Kdyz uz otevrena je, necha ji byt.
function Hud.otevrit(jmeno: string)
	if otevritOkno then
		otevritOkno(jmeno)
	end
end

-- Ukol, ktery hrac sleduje (nil = zadny)
function Hud.rada(): RadaTed?
	return radaTed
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
	local zapnuto = 0 -- stisk, ktery stavbu zavrel, nema rovnou otevrit neco dalsiho
	gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		zapnuto = os.clock()
	end)
	smiZkratky = function(): boolean
		return gui.Enabled and os.clock() - zapnuto > 0.3 and plocha.Visible and hrac:GetAttribute("Prilet") == nil and not Sceny.beziFilm()
	end
	postavitMenu(plocha)
	postavitZlato(plocha)
	-- Plochy pro prst kolem malych tlacitek: jen kdyz je HUD zmenseny (telefon), viz prst()
	table.insert(obnovovace, function()
		obnovitDotyky(meritko.Scale)
	end)

	-- Cesta na verejne molo a zpet (vpravo nahore)
	local cesta = tlacitko(plocha, Texty.PRISTAV, Styl.PANEL)
	cesta.Name = "Cesta"
	cesta.AnchorPoint = Vector2.new(1, 0)
	cesta.Position = UDim2.new(1, -16, 0, 12)
	cesta.Size = UDim2.fromOffset(136, 46)
	cesta.TextSize = 21
	local lod = Obrazky.vedle(cesta, "Pristav", 32)
	lod.Position -= UDim2.fromOffset(0, 2) -- stred plochy nad hranou kostky
	Styl.plastika(cesta, 46, 5)
	Styl.obtah(cesta, Styl.INK, 2.5)
	local cestaNapis = cesta:FindFirstChild("Caption")
	if cestaNapis and cestaNapis:IsA("TextLabel") then
		cestaNapis.Position -= UDim2.fromOffset(0, 2)
		Styl.obrys(cestaNapis, 1.8)
	end
	-- Mimo vlastni souostrovi (molo, navsteva) vede tlacitko domu
	local function jsemDoma(): boolean
		local naOstrove = hrac:GetAttribute("NaOstrove")
		return hrac:GetAttribute("VPristavu") ~= true and (naOstrove == nil or naOstrove == hrac:GetAttribute("Ostrov"))
	end
	prst(cesta, function()
		Sit.zprava("Cestovat"):FireServer(if jsemDoma() then "pristav" else "domov")
	end)
	table.insert(obnovovace, function()
		cesta.Visible = not Okna.jeOtevrene() and (Odemceni.ma("Pristav") or not jsemDoma()) -- domu se jde vratit vzdycky
		cesta.Text = if jsemDoma() then Texty.PRISTAV else Texty.DOMU
		Obrazky.nastav(lod, if jsemDoma() then "Pristav" else "Domu")
		cesta.BackgroundColor3 = Styl.PANEL:Lerp(if jsemDoma() then Styl.AKCENT.Pristav else Styl.AKCENT.Fajfka, 0.42)
	end)

	-- Citace splneni: rada (Texty.RADY) jmenuje ten, ktery vzroste, kdyz ji hrac splni
	local function citace(): { [string]: number }
		local s = stav
		if not s then
			return {}
		end
		local habitatu, farem, vypleto, osazeno, vyvoj, parcel, uklid, useku, objeveno = 0, 0, 0, 0, 0, 0, 0, 0, 0
		for _, ano in s.objevene do
			objeveno += if ano then 1 else 0
		end
		for _, h in s.habitaty do
			habitatu += h.uroven
		end
		for _, farma in s.zahony do
			farem += farma.uroven or 1
			vypleto += if farma.plevel then 0 else 1
		end
		for _, pole in s.farma do
			if pole.plodina ~= "" then
				osazeno += 1
			end
		end
		for _, tvor in s.tvorove do
			vyvoj += tvor.level * 100000 + tvor.xp
		end
		for zona, stavZony in s.zony do
			if Zony.koupena(s.zony, zona) then
				parcel += 1
				uklid -= Zony.zbyva(stavZony)
			end
		end
		for _, stavUseku in s.mosty or {} do
			if stavUseku ~= -1 then
				useku += 1
			end
		end
		return {
			nese = if s.nese ~= nil and s.nese ~= "" then 1 else 0,
			vajec = vajec(s), mazlicku = #s.tvorove, habitatu = habitatu, farem = farem, vypleto = vypleto, osazeno = osazeno,
			jidlo = s.jidlo, vyvoj = vyvoj, patro = s.patro, zlato = zlato(), parcel = parcel, uklid = uklid,
			budov = (if s.arena then 1 else 0) + (if s.chovna then 1 else 0),
			useku = useku, krizeni = if s.krizeni then 1 else 0,
			kral = s.kral or 0, objeveno = objeveno,
			partak = if hrac:GetAttribute("PartakId") ~= nil then 1 else 0,
			ukoly = RadyNovinek.otevreno("Ukoly"),
			ozdob = #((s :: any).ozdoby or {}),
		}
	end
	-- Ukoly vlevo pod zlatem: prvni je to, co hrac jeste neudelal
	local karta = HudRada.postavit(plocha, citace)
	local rada = karta.ram
	prst(karta.tlacitko, karta.klepnout)
	Klavesy.akce("Quests", Enum.KeyCode.Q, function()
		if smiZkratky() then
			karta.klepnout()
		end
	end)
	-- Obrazek rady, kdyz ho nevraci rovnou funkce s radou
	local obrazkyRad: {[string]: string} = {
		[Rady.VEZMI_VEJCE] = "Hnizdo",
		[Rady.NES_DONES] = "Hrad",
		[Rady.NES_PLNO] = "Hrad",
		[Rady.KUP_VEJCE] = "Obchod",
		[Rady.LIHNE_SE_ZAHON] = "Build",
		[Rady.PLEVEL] = "Farma",
		[Rady.VYLIHNI] = "Hrad",
	}
	-- Ktera dlazdice radu splni (podle citace). Vejce jen kdyz jde o nakup, ne o noseni k vezi.
	local DLAZDICE_RAD: {[string]: string} = {
		habitatu = "Build", farem = "Build", mazlicku = "Hrad", patro = "Souboj", vyvoj = "Sbirka", osazeno = "Farma", jidlo = "Farma",
		partak = "Sbirka", ozdob = "Build", kral = "Souboj", objeveno = "Sbirka",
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
		-- Pta se petkrat za sekundu: hleda se rovnou ve slozkach vlastnich vybehu, ne po celem ostrove
		local s = stav
		local ostrovy = workspace:FindFirstChild("Ostrovy")
		local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
		local obsah = ostrov and ostrov:FindFirstChild("Obsah")
		if s and obsah then
			for _, h in s.habitaty do
				local slozka = obsah:FindFirstChild("Habitat_" .. h.id)
				if slozka and slozka:FindFirstChild("Coin") then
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
				return Rady.vyber(co), "Zlato"
			elseif jak == "mince" then
				return Rady.vyberMince(co), "Zlato"
			end
			setriSe = true
			return Rady.MINCE_BRZY, "Zlato"
		end
		setriSe = true
		return Rady.setri(co, cena), "Zlato"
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
					if not Stavby.lzePolozit(volne, typ, o, x, z) then
						continue
					end
					local hned = Stavby.lzePolozit(r, typ, o, x, z)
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
	local pametMista: { [string]: { kde: string, kusy: { Stavby.Kus } } } = {}
	local otiskMista = ""
	local function kdeStavet(s: Stav, typ: string): (string, { Stavby.Kus })
		local casti = { table.concat(s.zony, ",") }
		for _, h in s.habitaty do
			table.insert(casti, `h{h.o}:{h.x}:{h.z}:{h.uroven}`)
		end
		for _, m in s.zahony do
			table.insert(casti, `z{m.o}:{m.x}:{m.z}:{(m :: any).s or 0}`)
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
		local znam = pametMista[typ]
		if znam then
			return znam.kde, znam.kusy
		end
		local kde, kusy = hledatMisto(s :: any, typ)
		pametMista[typ] = { kde = kde, kusy = kusy }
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
			return Rady.mistoUklid(co), "Krumpac"
		end
		for zona = 1, #s.zony do
			if Zony.lzeKoupit(s.zony, zona) then
				local cena = Zony.cena(zona) or 0
				if zlato() >= cena then
					return Rady.parcela(cena), "Zamek"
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
						return Rady.ruinaParcela(cena, zona == zonaRuiny), "Zamek"
					end
					return setrit(s, cena, Texty.CIL_PARCELA)
				end
			end
			return nil, nil
		end
		local kusy = Stavby.kusyRuiny(r, typ)
		if #kusy == 0 then
			-- Odkryta ruina ceka na kladivo (Controllers/Dostavba)
			if r.ruiny[typ].stavba then
				return Rady.ruinaDostavit(typ == "arena"), "Krumpac"
			end
			return nil, nil
		end
		kusyRady = kusy
		return Rady.ruinaUklid(typ == "arena"), "Krumpac"
	end
	-- Krizenec smi do habitatu obou svych zivlu, rada jmenuje oba
	local function chybiDomov(druh: Druhy.Druh): string
		local druhy = druh.elementy[2]
		return Rady.chybiDomov(Druhy.JMENA_ELEMENTU[druh.elementy[1]], if druhy then Druhy.JMENA_ELEMENTU[druhy] else nil)
	end
	-- Rada pro hrace, ktery uz ma mazlicka (zadani 20. 12.: v kazde chvili prave jedna dalsi vec a ta jde udelat).
	-- Poradi: 1. co uz ceka hotove (vejce na vezi, vejce v chovne, plna pokladna, zaplaceny usek mostu,
	-- sklizen, krmeni), 2. dalsi cil hry popořadě (arena a prvni souboj od juniora, prvni usek mostu, druhe
	-- vejce, chovna a prvni krizeni se dvema dorostlymi, dalsi useky mostu, pristav), 3. farma.
	-- Na cil, na ktery hrac jeste nema zlato, rada rekne setrit (Rady.setri), at nemiri na neco, co nejde.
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
			if farma and Stavenist.otevrena(farma) and (not pole or pole.plodina == "") then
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
		return Rady.zasad(kdy, nej.jmeno, if popis then popis.jmeno else nil), "Farma"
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
			return Rady.novyOstrov(stojim, Config.OSTROVY[stojim].jmeno), "Build"
		end
		for o, kdy in odemcenV do
			if (videnaRada[o] or 0) < RADA_OSTROVA and ted - kdy < CEKANI_NA_PRICHOD and prazdny(o) then
				cekaRadaOstrova = true
				return Rady.prejdiMost(Config.OSTROVY[o].jmeno), "Most"
			end
		end
		return nil, nil
	end
	-- Cena parcely, kterou jde koupit jako dalsi (nil = vsechny uz hrac ma)
	local function parcelaNaRade(s: Stav): number?
		for zona = 1, #s.zony do
			if Zony.lzeKoupit(s.zony, zona) then
				return Zony.cena(zona) or 0
			end
		end
		return nil
	end
	local function radaSMazlickem(s: Stav, zbyva: number?): (string?, string?)
		local mam = zlato()
		local lihneSe = zbyva ~= nil and zbyva > 0
		local nejvyssi, dorostlych, mladat, naHod = 1, 0, 0, false -- naHod = jidlo staci aspon na jeden hod mladeti
		for _, tvor in s.tvorove do
			nejvyssi = math.max(nejvyssi, tvor.level)
			if tvor.level >= Druhy.LEVEL_KRIZENI then
				dorostlych += 1
			else
				mladat += 1
			end
			if tvor.level < Druhy.LEVEL_KRIZENI then
				naHod = naHod or s.jidlo >= Druhy.davka(tvor.level, tvor.xp)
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
			return Rady.mostTady(ostrov.jmeno), "Most"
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
						return Rady.VYLIHNI, "Hrad"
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
				return Rady.VEJCE_V_CHOVNE, "Krizeni"
			elseif druh and volneHnizdo() then
				return chybiDomov(druh), "Build"
			end
		end
		if plnyHabitat(s) then
			return Rady.PLNY_HABITAT, "Zlato"
		end
		-- Arena stoji, mazlicek je junior a hrac jeste nebojoval: prvni souboj ma prednost pred sklizni a krmenim
		-- (hrac za arenu prave zaplatil a ceka na ni). Mladsi mazlicek jde nejdriv pres farmu.
		-- Kdyz ma hrac zlato na prvni usek mostu, prvni souboj pocka: rada ho nejdriv posle na rozcesti.
		if s.patro == 0 and Stavenist.slouzi(s.arena) and nejvyssi >= Druhy.LEVEL_KRIZENI and not maNaPrvni then
			return Rady.BOJUJ, "Souboj"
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
			return Rady.SKLID, "Farma"
		end
		if naHod and mladat > 0 then
			return Rady.NAKRM, "Sbirka" -- dorostleho uz hrac krmi, jen kdyz sam chce
		end
		if ostrov and maNaPrvni then
			return Rady.most(ostrov.jmeno), "Most"
		end
		-- Dalsi souboj pribehu, kdyz na nej mazlicek nejspis staci
		if Stavenist.slouzi(s.arena) then
			local zkouska, obrazekZkousky = RadyNovinek.zkouska(s :: any)
			if zkouska then
				return zkouska, obrazekZkousky
			end
		end
		if s.patro == 0 then
			-- Prvni souboj: bez areny se nebojuje. Arenu radime az juniorovi (nebo kdyz ji hrac ma v zasobe).
			if s.arena then
				if nejvyssi > 1 and Stavenist.slouzi(s.arena) then
					return Rady.BOJUJ, "Souboj"
				end
			elseif s.arenaZdarma then
				-- Stary profil s arenou v zasobe ji postavi v Build zdarma
				local misto, obrazekMista = radaMisto(s, "arena", Texty.CIL_ARENA)
				if misto then
					return misto, obrazekMista
				end
				return Rady.arena, "Build"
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
						return Rady.druhyHabitat(zivel, cena), "Build"
					end
					if mam >= cenaVejce then
						return Rady.druheVejce(zivel), "Obchod"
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
						return Rady.chovna, "Build"
					end
					-- Chovna se nekupuje: rada vede k parcele s ruinou a potom ke kusum, ktere na ni lezi (N8)
					local kRuine, obrazekRuiny = radaRuina(s, "chovna")
					return kRuine or Rady.ruinaUklid(false), obrazekRuiny or "Krumpac"
				end
				if Stavenist.slouzi(s.chovna) then -- jinak na ni jeste pracuje stavebnik
					if mam >= Boj.CENA_KRIZENI then
						return Rady.KRIZ, "Krizeni"
					end
					return setrit(s, Boj.CENA_KRIZENI, Texty.CIL_KRIZENI)
				end
			end
			-- Dokud hrac ma mlade, vede ho farma niz (vykrmit ho na juniora). Teprve potom dalsi useky mostu a pristav.
			-- Stejne tak dokud se lihne vejce a hrac jeste nema dva dorostle: za par vterin bude mit mlade,
			-- most ani pristav ho nemaji odvest od veze a utratit mu zlato.
		end
		if mladat == 0 and not (lihneSe and dorostlych < 2) then
			-- Dalsi usek mostu, kdyz na nej hrac ma (i pred prvni vyhrou)
			if ostrov and usek and cenaUseku and mam >= cenaUseku then
				return Rady.most(ostrov.jmeno), "Most"
			end
			-- Rozestaveny most, na dalsi dil hrac jeste nema: setrit a rict, kolik chybi (T47, nalez 2)
			if ostrov and usek and cenaUseku and Mosty.uklizeno(mosty, dalsiOstrov) > 0 then
				if mam + cekaZlata(s) >= cenaUseku then
					return setrit(s, cenaUseku, Texty.CIL_DIL_MOSTU)
				end
				setriSe = true
				return Rady.setriMost(ostrov.jmeno, cenaUseku, cenaUseku - mam), "Zlato"
			end
			-- Dalsi parcela Farmlandu: bez nich most nezacne (setri se na ni az niz, farma ma prednost)
			local dalsiParcela = parcelaNaRade(s)
			if dalsiParcela and mam >= dalsiParcela then
				return Rady.parcela(dalsiParcela), "Zamek"
			end
			-- Pozvanka do pristavu po prvni vyhre (jen dokud hrac nema zadnou melodii a jen jednou, POZVANKA sekund)
			if s.patro > 0 and (hrac:GetAttribute("Melodii") or 0) == 0 and pozvankaVidet < POZVANKA then
				return Rady.PRISTAV, "Pristav"
			end
		end
		-- Farma: jidlo na dalsi rust
		if mladat == 0 then
			-- Vsichni uz dorostli: setrit na zem, nebo dlouhy cil (dalsi strazce, koruna, kniha)
			local dalsiParcela = parcelaNaRade(s)
			if dalsiParcela then
				return setrit(s, dalsiParcela, Texty.CIL_PARCELA)
			end
			return RadyNovinek.dlouhyCil(s :: any)
		end
		if roste then
			return Rady.ROSTE, "Zlato"
		end
		if s.zahonu == 0 then
			return Rady.ZAHON, "Build"
		elseif not Stavenist.maFarmu(s.zahony) then
			return Rady.PLEVEL, "Farma"
		end
		local _, _, volnaFarma = RadyNovinek.farma(s :: any, os.clock() - stavPrijat) -- rozestavena farma se nepocita
		if volnaFarma and mam >= Plodiny.SEZNAM[1].cena then
			if lihneSe and mladat == 0 then
				return radaSetby(s, "lihne") -- jidlo pro mlade, ktere se za chvili vylihne
			end
			return radaSetby(s, if mladat > 0 then "mlade" else "dal")
		end
		if cekaZlata(s) >= Plodiny.SEZNAM[1].cena then
			local jak = zpusobSberu()
			if jak ~= "" then
				return if jak == "vse" then Rady.VYBER_ZLATO else Rady.VYBER_MINCE, "Zlato"
			end
		end
		return Rady.CEKEJ, "Krumpac"
	end
	local nenasel = 0 -- od kdy vybrany ukol v seznamu chybi (0 = nechybi)
	local kyvPristavu = 0
	table.insert(obnovovace, function()
		local s = stav
		if not s then
			return
		end
		local zbyva = zbyvaLihnuti()
		local napoveda: string? = nil
		local dalsi: { HudRada.Ukol } = {} -- ostatni ukoly v panelu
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
			napoveda = Rady.navsteva(hostitel.DisplayName)
		elseif nese and s.startHotov ~= false then
			-- Vejce ze skalky v mori (Systems/Skalky) nebo prvni vejce: donest do veze
			napoveda = if volneHnizdo() then Rady.NES_DONES else Rady.NES_PLNO
		elseif #s.tvorove == 0 then
			napoveda = if s.startHotov == false and not nese then Rady.VEZMI_VEJCE
				elseif nese and s.startHotov == false then Rady.UTEC
				elseif nese then (if volneHnizdo() then Rady.NES_DONES else Rady.NES_PLNO)
				elseif #s.habitaty == 0 then Rady.habitat(zivelVejce(s))
				elseif zbyva == nil then Rady.KUP_VEJCE
				elseif zbyva > 0 then (if s.zahonu == 0 then Rady.LIHNE_SE_ZAHON elseif not Stavenist.maFarmu(s.zahony) then Rady.PLEVEL else nil)
				else Rady.VYLIHNI
			if napoveda == nil then -- vejce se lihne a farma stoji: sklidit, zasadit, nebo jen chvili pockat
				local _, zrale, volno = RadyNovinek.farma(s :: any, os.clock() - stavPrijat)
				if zrale then
					napoveda, obrazek = Rady.SKLID, "Farma"
				elseif volno and zlato() >= Plodiny.SEZNAM[1].cena then
					napoveda, obrazek = radaSetby(s, "lihne")
				else
					napoveda, obrazek = Rady.LIHNE, "Hnizdo"
				end
			end
		else
			setriSe = false
			napoveda, obrazek = radaSMazlickem(s, zbyva)
			-- Novy ostrov ma prednost: rada o nem je kratka a jen jednou
			local oOstrove, obrazekOstrova = radaNovehoOstrova(s)
			if oOstrove then
				napoveda, obrazek = oOstrove, obrazekOstrova
			end
			local cekani = napoveda == Rady.CEKEJ or napoveda == Rady.ROSTE or setriSe
			local predstaveni, obrazekVeci = nil :: string?, nil :: string?
			if (napoveda == nil or cekani) and not oOstrove then
				predstaveni, obrazekVeci = RadyNovinek.predstavit(s :: any)
			end
			if predstaveni then
				napoveda, obrazek = predstaveni, obrazekVeci
			end
			-- Ostatni ukoly. Vejce na skalkach v mori jen s prazdnymi hnizdy, kdyz tam opravdu nejake ceka.
			local ceka = false
			if s.skalky and vajec(s) == 0 and volneHnizdo() then
				for _, sekund in s.skalky do
					ceka = ceka or sekund <= os.clock() - stavPrijat
				end
			end
			dalsi = RadyNovinek.dalsi(s :: any, zlato(), ceka)
			if not napoveda and #dalsi > 0 then
				local prvni = table.remove(dalsi, 1) :: HudRada.Ukol
				napoveda, obrazek = prvni.text, prvni.obrazek
			end
			local function titul(t: string?): string
				return if t then string.split(t, "\n")[1] else ""
			end
			for i = #dalsi, 1, -1 do
				if titul(dalsi[i].text) == titul(napoveda) then
					table.remove(dalsi, i)
				end
			end
			-- Hrac si vzal jiny ukol: vede ho ten a hlavni pocka v seznamu
			local chce = karta.sledovany()
			if chce and chce ~= titul(napoveda) then
				local nasel = false
				for i, u in dalsi do
					if titul(u.text) == chce then
						local hlavni = napoveda
						if hlavni then
							dalsi[i] = { text = hlavni, obrazek = obrazek or obrazkyRad[hlavni] or "Build" }
						end
						napoveda, obrazek = u.text, u.obrazek
						kusyRady = {}
						nasel = true
						break
					end
				end
				if nasel then
					nenasel = 0
				elseif nenasel == 0 then
					nenasel = os.clock() -- neco nalehavejsiho ho na chvili vystridalo (zrala uroda, plny vybeh)
				elseif os.clock() - nenasel > 90 then
					nenasel = 0
					karta.pustit()
				end
			else
				nenasel = 0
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
		local smi = hrac:GetAttribute("VPristavu") ~= true and not Okna.jeOtevrene() and not scena and not podPanelem and gui.Enabled and plocha.Visible
		local klic = if hostitel then "Domu" else obrazek or (if napoveda then obrazkyRad[napoveda] else nil) or "Build"
		local vyber = plocha:FindFirstChild("Vybrat")
		rada.Position = UDim2.fromOffset(16, if vyber and vyber:IsA("GuiObject") and vyber.Visible then 126 else 76)
		local naOcich = karta.obnovit(napoveda, klic, smi, dalsi) -- rada, kterou hrac prave vidi (stara jeste muze slavit)
		local citac = if naOcich then string.split(naOcich, "\n")[3] else nil
		-- Sipky vedou novacka a potom jen k ukolu, ktery si hrac vybral v seznamu
		local vede = Odemceni.prvniKroky() or (naOcich ~= nil and karta.sledovany() == string.split(naOcich, "\n")[1])
		if not vede then
			kusyRady = {}
		end
		radiDlazdici = if not citac or naOcich ~= napoveda or not vede then nil
			elseif citac == "vajec" then (if klic == "Obchod" then "Obchod" else nil)
			elseif citac == "budov" then (if klic == "Build" then "Build" else nil)
			else DLAZDICE_RAD[citac]
		-- Rady, ktere se ukazuji jen jednou, pocitaji cas na obrazovce (obnovuje se petkrat za sekundu)
		local ted = os.clock()
		local ubehlo = math.min(ted - radaNaposled, 0.5)
		radaNaposled = ted
		if naOcich then
			RadyNovinek.videt(naOcich, ubehlo)
		end
		radaTed = if naOcich and naOcich == napoveda and citac and not hostitel
			then { text = naOcich, citac = citac, obrazek = klic, vede = vede, kusy = kusyRady, stav = s, ubehlo = ted - stavPrijat }
			else nil
		if naOcich == Rady.PRISTAV then
			pozvankaVidet += ubehlo
			-- Pristav nema dlazdici dole: k vybranemu ukolu poskakuje tlacitko Harbor
			local harbor = plocha:FindFirstChild("Cesta")
			if vede and harbor and harbor:IsA("GuiObject") and ted - kyvPristavu > 1.6 then
				kyvPristavu = ted
				Styl.poskocit(harbor, 1.18)
			end
		end
		local oKterem = ostrovRady
		if oKterem and naOcich == Rady.novyOstrov(oKterem, Config.OSTROVY[oKterem].jmeno) then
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
	-- Vylihl se znamy druh (bez filmu) a v dalsim hnizde ceka hotove vejce: hnizda se nabidnou znovu sama.
	-- Az mlade doskoci (RychleLihnuti), a jen kdyz hrac mezitim nikam nejde a nic neotevrel.
	Sit.zprava("Lihnuti").OnClientEvent:Connect(function(z: { majitel: number, novy: boolean })
		if z.majitel ~= hrac.UserId or z.novy then
			return
		end
		task.delay(1, function()
			local telo = hrac.Character and hrac.Character:FindFirstChildOfClass("Humanoid")
			if zbyvaLihnuti() == 0 and Okna.volno() and not Sceny.beziFilm() and telo and telo.MoveDirection.Magnitude < 0.1 then
				Hud.otevrit("Hrad")
			end
		end)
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
