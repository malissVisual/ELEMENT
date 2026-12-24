--!strict
-- Okno Farm (zadani autora 20. 12.: "kdyz kliknu na farm, ukaze se mi ta farma v pozadi podle levelu
-- a uvidim veci, co muzu farmovat; zasadit rovnou bez menu", 24. 12.: hezci okno a dalsi upgrady,
-- navrh docs/UI-farm.png). Jedno okno pro dlazdici Farm v Hud i pro klik na farmu ve svete
-- (Controllers/Sber): vlevo ziva farma i s vybavou, co na ni roste a dum, vpravo plodiny a vylepseni.
-- Tlacitko All farms zasadi (nebo sklidi) na vsech farmach naraz. O cenach, case i sklizni rozhoduje
-- server (zpravy Zasadit, Sklidit, Farma), okno jen predem ukaze, na co hrac ma.
-- Okno je samostatne (client/Okna). Modul nevyzaduje Hud ani Sber.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Uroda = require(ReplicatedStorage.Shared.Uroda)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)

local Vyloha = {}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local hex = Color3.fromHex
local DOSAH = 60 -- dal od farmy se okno otevrene klikem na ni samo zavre

type Farma = { uroven: number?, o: number, x: number, z: number, kropeni: number?, puda: number?, strasak: number? }
type Stav = {
	zahony: { Farma },
	farma: { { plodina: string, zbyva: number } },
	jidlo: number,
	tvorove: { any },
	startHotov: boolean?,
	nese: string?,
	lihen: any,
	lihen2: any,
	lihen3: any,
}
local stav: Stav? = nil
local stavPrijat = 0

local okno: Okna.Okno? = nil
local vybrana = 1 -- cislo farmy v okne
local zeSveta = false -- otevreno klikem na farmu: po zasazeni nebo odchodu se zavre
local vsechny = false -- sazi se na vsech prazdnych farmach
local cekam = 0 -- os.clock(), kdy hrac klepl na plodinu (server zasazeni jeste nepotvrdil)
local obnovit: (() -> ())? = nil

---------------------------------------------------------------------------------------------------
-- Kostickove modely
---------------------------------------------------------------------------------------------------

local function sedy(barva: Color3): Color3
	local h, s, v = barva:ToHSV()
	return Color3.fromHSV(h, s * 0.12, 0.35 + v * 0.4)
end

-- Zraly plod jako samostatny model (ikona nad farmou, pult vylohy). Spodek lezi v pocatku, plod je
-- asi 2 study vysoky. zamceny = sedy.
function Vyloha.plod(id: string, zamceny: boolean?): Model
	local model = Instance.new("Model")
	model.Name = "Crop"
	local plodina = Plodiny.najit(id)
	local barva = if plodina then plodina.barva else rgb(200, 60, 110)
	local function kostka(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3)
		local p = Studs.dil(model, jmeno, CFrame.new(x, y + sy / 2, z), Vector3.new(sx, sy, sz), if zamceny then sedy(c) else c)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
	end
	local list, stopka = rgb(76, 160, 70), rgb(92, 120, 50)
	if id == "meloun" then
		kostka("Fruit", 0, 0, 0, 2.4, 1.6, 1.8, barva)
		kostka("Stripe", -0.6, 0, 0, 0.4, 1.66, 1.86, rgb(44, 128, 64))
		kostka("Stripe", 0.6, 0, 0, 0.4, 1.66, 1.86, rgb(44, 128, 64))
		kostka("Stalk", 0, 1.66, 0, 0.3, 0.3, 0.3, stopka)
	elseif id == "dyne" then
		local tmava = barva:Lerp(rgb(120, 60, 20), 0.3)
		kostka("Fruit", 0, 0, 0, 2, 1.7, 2, barva)
		kostka("Rib", 0, 0.1, 0, 0.5, 1.5, 2.08, tmava)
		kostka("Rib", 0, 0.14, 0, 2.08, 1.42, 0.5, tmava)
		kostka("Stalk", 0, 1.7, 0, 0.5, 0.6, 0.5, stopka)
	elseif id == "kukurice" then
		kostka("Husk", 0, 0, 0, 1.5, 0.9, 1.3, rgb(120, 180, 80))
		kostka("Fruit", 0, 0.5, 0, 1, 1.9, 1, barva)
		kostka("Kernels", 0, 0.9, 0, 1.06, 0.3, 1.06, barva:Lerp(Color3.new(1, 1, 1), 0.35))
		kostka("Kernels", 0, 1.6, 0, 1.06, 0.3, 1.06, barva:Lerp(Color3.new(1, 1, 1), 0.35))
		kostka("Leaf", -0.8, 0, 0, 0.3, 1.5, 0.8, list)
		kostka("Leaf", 0.8, 0, 0, 0.3, 1.5, 0.8, list)
	elseif id == "hvezda" then
		kostka("Fruit", 0, 0.8, 0, 2.2, 0.7, 0.8, barva)
		kostka("Fruit", 0, 0.5, 0, 1, 1.7, 0.74, barva)
		kostka("Point", -0.55, 0, 0, 0.6, 0.9, 0.7, barva)
		kostka("Point", 0.55, 0, 0, 0.6, 0.9, 0.7, barva)
		kostka("Glow", 0, 0.95, 0, 0.5, 0.5, 0.9, rgb(255, 226, 110))
	else
		kostka("Berry", -0.52, 0, 0.1, 1, 1, 1, barva)
		kostka("Berry", 0.52, 0, -0.14, 1, 1, 1, barva:Lerp(Color3.new(1, 1, 1), 0.14))
		kostka("Berry", 0, 0.92, 0, 1, 1, 1, barva)
		kostka("Leaf", 0.12, 1.92, 0, 0.9, 0.2, 0.6, list)
		kostka("Stem", 0, 1.92, 0, 0.24, 0.5, 0.24, stopka)
	end
	model.WorldPivot = CFrame.new()
	return model
end

---------------------------------------------------------------------------------------------------
-- Zive jeviste: farma na sve urovni i s koupenou vybavou a s tim, co na ni prave roste
---------------------------------------------------------------------------------------------------

type Jeviste = { ukaz: (kde: Farma?, plodina: Plodiny.Plodina?, faze: number) -> (), tocit: (t: number) -> () }

local function postavitJeviste(rodic: Frame, w: number, h: number): Jeviste
	local pohled = Instance.new("ViewportFrame")
	pohled.Name = "Scene"
	pohled.Size = UDim2.fromOffset(w, h)
	pohled.BackgroundColor3 = hex("8FD6F0")
	pohled.BorderSizePixel = 0
	pohled.Ambient = rgb(170, 176, 186)
	pohled.LightColor = rgb(255, 248, 232)
	pohled.LightDirection = Vector3.new(0.4, -1, 0.7)
	Styl.zaoblit(pohled, 16)
	pohled.Parent = rodic
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = 28
	kamera.Parent = pohled
	pohled.CurrentCamera = kamera
	local trava = Instance.new("Model")
	Studs.dil(trava, "Grass", CFrame.new(0, -0.5, -20), Vector3.new(160, 1, 70), rgb(118, 196, 104))
	trava.Parent = pohled

	local klic = ""
	local farma: Model? = nil
	local stred, dalka = Vector3.zero, 30
	local smer = Vector3.new(-0.3, 0.32, -1).Unit
	return {
		ukaz = function(kde: Farma?, plodina: Plodiny.Plodina?, faze: number)
			local novy = if kde
				then `{Plodiny.urovenFarmy(kde)}:{Plodiny.stupen(kde, "kropeni")}:{Plodiny.stupen(kde, "puda")}:{Plodiny.stupen(kde, "strasak")}:{if plodina then plodina.id else ""}:{faze}`
				else "prazdna"
			if novy == klic then
				return
			end
			klic = novy
			if farma then
				farma:Destroy()
			end
			local m = Instance.new("Model")
			m.Name = "Farm"
			local misto = CFrame.new()
			Studs.dil(m, "Bed", CFrame.new(0, Uroda.VRCH_ZAHONU / 2, 0), Vector3.new(7.8, Uroda.VRCH_ZAHONU, 7.8), rgb(92, 62, 42))
			if kde then
				Uroda.radky(m, misto, Plodiny.stupen(kde, "puda"))
				Uroda.domek(m, misto, Plodiny.urovenFarmy(kde))
				Uroda.vybava(m, misto, kde)
				if plodina then
					Uroda.osadit(m, misto, plodina, faze)
				end
			end
			m.Parent = pohled
			farma = m
			-- Kamera ustoupi tak, aby se veslo vsech osm rohu
			local obal, rozmery = m:GetBoundingBox()
			local osy = CFrame.lookAt(Vector3.zero, -smer)
			local tangens = math.tan(math.rad(kamera.FieldOfView / 2))
			stred, dalka = obal.Position, 0
			for x = -1, 1, 2 do
				for y = -1, 1, 2 do
					for z = -1, 1, 2 do
						local roh = osy:VectorToObjectSpace(obal:VectorToWorldSpace(rozmery * Vector3.new(x, y, z) / 2))
						dalka = math.max(dalka, roh.Z + math.max(math.abs(roh.X) / (w / h), math.abs(roh.Y)) / tangens)
					end
				end
			end
			dalka = math.max(dalka * 1.04, 18)
			kamera.CFrame = CFrame.lookAt(stred + smer * dalka, stred)
		end,
		tocit = function(t: number)
			local s = CFrame.Angles(0, math.sin(t * 0.5) * 0.16, 0) * smer
			kamera.CFrame = CFrame.lookAt(stred + s * dalka, stred)
		end,
	}
end

---------------------------------------------------------------------------------------------------
-- Okno (navrh z Figmy 24. 12.: docs/UI-farm.png). Rozmery jsou v bodech navrhu 760 x 400.
---------------------------------------------------------------------------------------------------

local function casem(sekund: number): string
	local s = math.max(0, math.ceil(sekund))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function zlato(): number
	local z = hrac:GetAttribute("Zlato")
	return if typeof(z) == "number" then z else 0
end

-- Hrac bez mazlicka a bez vejce si musi nechat zlato na prvni vejce (stejne pravidlo ma server)
local function rezerva(s: Stav, cena: number): boolean
	local maVejce = s.startHotov == false or (s.nese ~= nil and s.nese ~= "")
	for _, vejce in { s.lihen, s.lihen2, s.lihen3 } :: { any } do
		if vejce and vejce.druh and vejce.druh ~= "" then
			maVejce = true
		end
	end
	return #s.tvorove == 0 and not maVejce and zlato() - cena < Druhy.MIN_CENA
end

local function nasobekJidla(): number
	return if hrac:GetAttribute("Pass_DVOJITE_JIDLO") == true then 2 else 1
end

function Vyloha.jeOtevrena(): boolean
	return okno ~= nil and okno.jeOtevrene()
end

function Vyloha.zavrit()
	if okno then
		okno.zavrit()
	end
end

-- Kde farma stoji (stred zahonu), kvuli zavreni pri odchodu
local function mistoFarmy(cislo: number): Vector3?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local farma = obsah and obsah:FindFirstChild("Farma")
	local zahon = farma and farma:FindFirstChild("Zahon_" .. cislo)
	return if zahon and zahon:IsA("BasePart") then zahon.Position else nil
end

type KartaPlodiny = { b: TextButton, obtah: UIStroke, stin: Frame, udaje: Frame, zamek: Frame, jidlo: TextLabel, cas: TextLabel, cena: TextLabel }
type KartaVybavy = { ram: Frame, dilky: { Frame }, ucinek: TextLabel, dalsi: TextLabel, koupit: Styl.Tlacitko, znak: Frame }

local function postavit()
	local o = Okna.nove("Farma", "FarmWindow", "Farma", Texty.FARMA, hex("C8963A"), 146)
	okno = o
	local prst = o.prst
	local panel = o.panel

	local hlaskaDo = 0
	local jidloPred: number? = nil -- jidlo pred sklizni, ktera se ceka od serveru
	local minule: { cislo: number, stupne: { [string]: number } }? = nil

	-- Hlavicka: zlato, hromadna akce a ctyri farmy
	local penize = Styl.cip(panel, "Gold", 172, 7, 108, 32, Styl.VNITREK, "Zlato", 17)
	local hromadne = Styl.tlacitko(panel, "AllFarms", 292, 10, 144, 40, Styl.KARTA, 16)
	local zalozky: { { b: Styl.Tlacitko, zamek: Frame, tecka: Frame } } = {}
	for i = 1, Plodiny.POCET_POLI do
		local b = Styl.tlacitko(panel, "Farm" .. i, 448 + (i - 1) * 62, 10, 50, 40, Styl.KARTA, 20)
		b.napis.Text = tostring(i)
		local zamek = Obrazky.ikona(b.t, "Zamek", UDim2.fromOffset(25, 18), 24)
		local tecka = Styl.ram(b.t, "Ready", 40, -6, 16, 16, Styl.ZELENA, 8)
		tecka.ZIndex = 5
		Styl.obtah(tecka, Styl.INK, 2.5)
		zalozky[i] = { b = b, zamek = zamek, tecka = tecka }
	end

	-- Vlevo farma, co na ni roste, a dum
	local levy = Styl.ram(panel, "Stage", 14, 44, 264, 342, Styl.VNITREK, 16)
	local jeviste = postavitJeviste(levy, 264, 200)
	Styl.ram(levy, "Cover", 0, 184, 264, 40, Styl.VNITREK)
	local dole = Styl.ram(levy, "House", 0, 184, 264, 158)
	local roste = Styl.ram(dole, "Growing", 10, 10, 244, 46, Styl.KARTA, 11)
	local rosteZnak = Obrazky.misto(roste, UDim2.fromOffset(24, 23), 34)
	local rosteJmeno = Styl.text(roste, "Crop", 48, 4, 120, 22, 17, nil, Enum.TextXAlignment.Left)
	local rosteCas = Styl.text(roste, "Time", 168, 4, 66, 22, 17, Styl.ZLATA, Enum.TextXAlignment.Right)
	local draha = Styl.ram(roste, "Bar", 48, 30, 186, 9, Styl.INK, 5)
	local vypln = Styl.ram(draha, "Fill", 0, 0, 0, 9, Styl.ZELENA, 5)
	local sklidit = Styl.tlacitko(dole, "Harvest", 10, 10, 244, 46, Styl.ZELENA, 19, "bobule", 28)
	local dumText = Styl.text(dole, "Label", 14, 62, 56, 22, 17, nil, Enum.TextXAlignment.Left)
	dumText.Text = Texty.FARMA_DUM
	local hvezdy: { Frame } = {}
	for i = 1, Plodiny.NEJVIC_UROVEN do
		hvezdy[i] = Obrazky.misto(dole, UDim2.fromOffset(84 + (i - 1) * 25, 73), 21)
	end
	local dalsi = Styl.text(dole, "Next", 14, 86, 236, 19, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local dum = Styl.tlacitko(dole, "UpgradeHouse", 10, 109, 244, 42, Styl.ZLATA, 17)
	local dumZnak = Styl.znak(dum.obsah, "Zlato", 24, 3)
	local dumCena = Styl.volnyText(dum.obsah, "Price", 38, 18, Styl.INK, 4)

	-- Vpravo plodiny a vylepseni
	local pravy = Styl.ram(panel, "Right", 0, 0, 760, 400)
	Styl.text(pravy, "Plant", 292, 55, 90, 26, 19, nil, Enum.TextXAlignment.Left).Text = Texty.FARMA_PLODINY
	local hlaska = Styl.text(pravy, "Hint", 384, 57, 360, 22, 16, Styl.CHYBI, Enum.TextXAlignment.Right)
	Styl.text(pravy, "Upgrades", 292, 218, 300, 24, 19, nil, Enum.TextXAlignment.Left).Text = Texty.FARMA_VYBAVA
	local function rekni(popis: string)
		hlaska.Text = popis
		hlaskaDo = os.clock() + 2.2
	end

	-- Kolik farem vezme plodinu naraz: prazdne farmy, ktere ji umi
	local function prazdnych(s: Stav, plodina: Plodiny.Plodina?): number
		local n = 0
		for i, kde in s.zahony do
			local pole = s.farma[i]
			if i <= Plodiny.POCET_POLI and pole and pole.plodina == "" and (not plodina or Plodiny.odemcena(plodina, Plodiny.urovenFarmy(kde))) then
				n += 1
			end
		end
		return n
	end
	local function zralych(s: Stav): number
		local n = 0
		for i = 1, #s.zahony do
			local pole = s.farma[i]
			if pole and pole.plodina ~= "" and pole.zbyva <= os.clock() - stavPrijat then
				n += 1
			end
		end
		return n
	end

	local plodiny: { [string]: KartaPlodiny } = {}
	for i, plodina in Plodiny.SEZNAM do
		local b = Instance.new("TextButton")
		b.Name = plodina.id
		b.Position = UDim2.fromOffset(292 + (i - 1) * 92, 84)
		b.Size = UDim2.fromOffset(84, 130)
		b.BackgroundColor3 = Styl.KARTA
		b.BorderSizePixel = 0
		b.Text = ""
		b.AutoButtonColor = false
		b.Parent = pravy
		Styl.nastred(b)
		Styl.zaoblit(b, 13)
		Styl.okraj(b, 130, 5)
		local obtah = Styl.obtah(b, Styl.INK, 2.5)
		Obrazky.ikona(b, plodina.id, UDim2.fromOffset(42, 27), 42)
		Styl.text(b, "Name", 3, 49, 78, 20, 16).Text = plodina.jmeno
		local udaje = Styl.ram(b, "Numbers", 0, 0, 84, 130)
		local function radek(y: number, klic: string, barva: Color3): TextLabel
			local r = Styl.ram(udaje, "Row", 0, y, 84, 18)
			Styl.rada(r, 4)
			Styl.znak(r, klic, 16, 1)
			return Styl.volnyText(r, "Value", 18, 15, barva, 2)
		end
		local jidlo = radek(69, "bobule", Styl.KREM)
		local cas = radek(87, "Cas", Styl.TLUMENA)
		local cena = radek(105, "Zlato", Styl.ZLATA)
		local stin = Styl.ram(b, "Shade", 0, 0, 84, 130, Styl.PANEL, 13)
		stin.BackgroundTransparency = 0.45
		stin.ZIndex = 4
		local zamek = Styl.ram(b, "Lock", 0, 70, 84, 54)
		zamek.ZIndex = 5
		Obrazky.ikona(zamek, "Zamek", UDim2.fromOffset(42, 14), 26)
		Styl.text(zamek, "Needs", 2, 30, 80, 20, 15, Styl.TLUMENA).Text = Texty.farmaPotrebaDum(plodina.uroven)
		plodiny[plodina.id] = { b = b, obtah = obtah, stin = stin, udaje = udaje, zamek = zamek, jidlo = jidlo, cas = cas, cena = cena }
		prst(b, function()
			local s = stav
			local kde = if s then s.zahony[vybrana] else nil
			local pole = if s then s.farma[vybrana] else nil
			if not s or not kde or not pole then
				return
			end
			if vsechny then
				if prazdnych(s, plodina) == 0 then
					rekni(if prazdnych(s, nil) == 0 then Texty.FARMA_ROSTE else Texty.farmaPotrebuje(plodina.uroven))
					return
				end
			elseif not Plodiny.odemcena(plodina, Plodiny.urovenFarmy(kde)) then
				rekni(Texty.farmaPotrebuje(plodina.uroven))
				return
			elseif pole.plodina ~= "" then
				rekni(Texty.FARMA_ROSTE)
				return
			end
			if zlato() < plodina.cena then
				rekni(Texty.FARMA_MALO_ZLATA)
			elseif rezerva(s, plodina.cena) then
				rekni(Texty.REZERVA)
			else
				cekam = os.clock()
				Sit.zprava("Zasadit"):FireServer(if vsechny then "vse" else vybrana, plodina.id)
			end
		end)
	end

	local function koupit(co: string, cena: number?)
		local s = stav
		if not s or not cena then
			return
		end
		if zlato() < cena then
			rekni(Texty.FARMA_MALO_ZLATA)
		elseif rezerva(s, cena) then
			rekni(Texty.REZERVA)
		else
			Sit.zprava("Farma"):FireServer(vybrana, co)
		end
	end

	local BARVY = { kropeni = Styl.MODRA, puda = hex("8A5A34"), strasak = hex("C8963A") } :: { [string]: Color3 }
	local ZNAKY = { kropeni = "Kropeni", puda = "Puda", strasak = "Strasak" } :: { [string]: string }
	local vybava: { [string]: KartaVybavy } = {}
	for i, vec in Plodiny.VYBAVA do
		local ram = Styl.ram(pravy, vec.id, 292 + math.floor((i - 1) * 153.5), 246, 145, 138, Styl.KARTA, 13)
		Styl.nastred(ram)
		Styl.okraj(ram, 138, 5)
		Styl.obtah(ram, Styl.INK, 2.5)
		local dlazdice = Styl.ram(ram, "Tile", 8, 8, 44, 44, BARVY[vec.id], 11)
		Styl.okraj(dlazdice, 44, 4)
		Styl.obtah(dlazdice, Styl.INK, 2)
		Obrazky.ikona(dlazdice, ZNAKY[vec.id], UDim2.fromOffset(22, 21), 34)
		Styl.text(ram, "Name", 58, 8, 83, 20, 16, nil, Enum.TextXAlignment.Left).Text = Texty.VYBAVA[vec.id]
		local dilky = {}
		for d = 1, 3 do
			dilky[d] = Styl.ram(ram, "Pip" .. d, 58 + (d - 1) * 26, 35, 21, 9, Styl.INK, 4)
		end
		local ucinek = Styl.text(ram, "Effect", 4, 56, 137, 19, 15)
		local dalsiUcinek = Styl.text(ram, "Next", 4, 75, 137, 18, 15, Styl.TLUMENA)
		local b = Styl.tlacitko(ram, "Buy", 8, 95, 129, 35, Styl.ZELENA, 17, "Zlato", 22)
		vybava[vec.id] = { ram = ram, dilky = dilky, ucinek = ucinek, dalsi = dalsiUcinek, koupit = b, znak = b.znak :: Frame }
		prst(b.t, function()
			local s = stav
			local kde = if s then s.zahony[vybrana] else nil
			if kde then
				koupit(vec.id, Plodiny.cenaVybavy(kde, vec.id))
			end
		end, -1)
	end

	-- Farma, ktera jeste nestoji
	local nestoji = Styl.ram(panel, "NotBuilt", 292, 84, 452, 300, Styl.VNITREK, 16)
	Obrazky.ikona(nestoji, "Farma", UDim2.fromOffset(226, 78), 84)
	local nestojiText = Styl.text(nestoji, "Text", 40, 130, 372, 56, 19)
	nestojiText.TextWrapped = true
	nestojiText.Text = Texty.FARMA_NESTOJI
	local postavitB = Styl.tlacitko(nestoji, "Build", 116, 206, 220, 52, Styl.ZLATA, 20)
	postavitB.napis.Text = Texty.FARMA_POSTAVIT
	postavitB.napis.TextColor3 = Styl.INK
	Styl.znak(postavitB.obsah, "Zlato", 28, 3)
	local postavitCena = Styl.volnyText(postavitB.obsah, "Price", 48, 20, Styl.INK, 4)

	local prekreslit: () -> ()
	prst(postavitB.t, function()
		o.zavrit()
		Stavba.otevritStavbu("zahon")
	end)
	prst(sklidit.t, function()
		local s = stav
		if s then
			jidloPred = s.jidlo
			Sit.zprava("Sklidit"):FireServer(vybrana)
		end
	end)
	prst(dum.t, function()
		local s = stav
		local kde = if s then s.zahony[vybrana] else nil
		if kde then
			koupit("domek", Plodiny.cenaVylepseni(Plodiny.urovenFarmy(kde)))
		end
	end, 1)
	prst(hromadne.t, function()
		local s = stav
		if not s then
			return
		end
		if zralych(s) >= 2 then
			jidloPred = s.jidlo
			Sit.zprava("Sklidit"):FireServer("vse")
		else
			vsechny = not vsechny
			prekreslit()
		end
	end, -1)
	for i, z in zalozky do
		prst(z.b.t, function()
			vybrana = i
			zeSveta = false -- hrac prochazi farmy, odchod od te puvodni uz okno nezavre
			minule = nil
			prekreslit()
		end, -1)
	end

	local function kreslitVybavu(s: Stav, kde: Farma, uroven: number)
		local stupne: { [string]: number } = { domek = uroven }
		local predtim = minule
		local stejna = predtim ~= nil and predtim.cislo == vybrana
		for _, vec in Plodiny.VYBAVA do
			local k = vybava[vec.id]
			local stupen = Plodiny.stupen(kde, vec.id)
			stupne[vec.id] = stupen
			for d, dilek in k.dilky do
				dilek.BackgroundColor3 = if d <= stupen then Styl.ZLATA else Styl.INK
			end
			if stejna and predtim and stupen > predtim.stupne[vec.id] then
				Styl.poskocit(k.ram, 1.1)
			end
			k.ucinek.Text = Texty.ucinekVybavy(vec.id, Plodiny.ucinek(vec.id, stupen))
			local cena = Plodiny.cenaVybavy(kde, vec.id)
			local potreba = Plodiny.urovenProVybavu(kde, vec.id)
			k.dalsi.Text = if cena then Texty.dalsiUcinek(vec.id, Plodiny.ucinek(vec.id, stupen + 1)) else ""
			k.znak.Visible = cena ~= nil and uroven >= potreba
			if not cena then
				k.koupit.napis.Text = Texty.FARMA_MAX
				Styl.zapnout(k.koupit, false, Styl.ZELENA)
			elseif uroven < potreba then
				k.koupit.napis.Text = Texty.farmaPotrebuje(potreba)
				Styl.zapnout(k.koupit, false, Styl.ZELENA)
			else
				-- Na co zlato nestaci, je sede, ale klepnuti rekne proc
				k.koupit.napis.Text = Styl.sCarkami(cena)
				k.koupit.t.Active = true
				k.koupit.t.BackgroundColor3 = if zlato() >= cena and not rezerva(s, cena) then Styl.ZELENA else Styl.VYPNUTA
			end
		end
		if stejna and predtim and uroven > predtim.stupne.domek then
			Styl.poskocit(hvezdy[uroven], 1.8)
		end
		minule = { cislo = vybrana, stupne = stupne }
	end

	function prekreslit()
		local s = stav
		if not s then
			return
		end
		local stoji = math.min(#s.zahony, Plodiny.POCET_POLI)
		local ubehlo = os.clock() - stavPrijat
		penize.Text = Styl.sCarkami(zlato())
		for i, z in zalozky do
			local pole = s.farma[i]
			local ma = i <= stoji
			z.b.t.BackgroundColor3 = if i == vybrana then Styl.ZLATA else Styl.KARTA
			z.b.napis.TextColor3 = if i == vybrana then Styl.INK else Styl.KREM
			z.b.napis.Visible = ma
			z.zamek.Visible = not ma
			z.tecka.Visible = ma and pole ~= nil and pole.plodina ~= "" and pole.zbyva <= ubehlo
		end
		local zrale = zralych(s)
		local volnych = prazdnych(s, nil)
		hromadne.t.Visible = stoji >= 2
		if stoji < 2 then
			vsechny = false
		end
		if zrale >= 2 then
			hromadne.napis.Text = Texty.farmaSkliditVsechny(zrale)
			hromadne.t.BackgroundColor3 = Styl.ZELENA
			hromadne.napis.TextColor3 = Styl.KREM
		else
			hromadne.napis.Text = Texty.farmaVsechny(volnych)
			hromadne.t.BackgroundColor3 = if vsechny then Styl.ZLATA else Styl.KARTA
			hromadne.napis.TextColor3 = if vsechny then Styl.INK else Styl.KREM
		end
		if os.clock() > hlaskaDo then
			hlaska.Text = ""
		end

		local kde, pole = s.zahony[vybrana], s.farma[vybrana]
		pravy.Visible = kde ~= nil
		dole.Visible = kde ~= nil
		nestoji.Visible = kde == nil
		if not kde or not pole then
			local cena = Config.BUDOVY.ZAHONY[#s.zahony + 1] or 0
			postavitCena.Text = if cena == 0 then Texty.FARMA_ZDARMA else Styl.sCarkami(cena)
			nestojiText.Text = if #s.zahony == 0 then Texty.FARMA_PRVNI else Texty.FARMA_NESTOJI
			postavitB.t.BackgroundColor3 = if zlato() >= cena then Styl.ZLATA else Styl.VYPNUTA
			postavitB.t.Active = zlato() >= cena
			jeviste.ukaz({ o = 1, x = 0, z = 0, uroven = 1 }, nil, 0) -- nahled nove farmy
			return
		end

		local uroven = Plodiny.urovenFarmy(kde)
		local roste_ = Plodiny.najit(pole.plodina)
		local zbyva = pole.zbyva - ubehlo
		local zrala = roste_ ~= nil and zbyva <= 0
		jeviste.ukaz(kde, roste_, if roste_ then Uroda.faze(Plodiny.cas(roste_, kde), zbyva, 0) else 0)
		sklidit.t.Visible = zrala
		roste.Visible = not zrala
		if roste_ and zrala then
			Obrazky.nastav(sklidit.znak :: Frame, roste_.id)
			sklidit.napis.Text = Texty.farmaSklidit(Styl.sCarkami(Plodiny.sklizen(roste_, kde) * nasobekJidla()))
		else
			Obrazky.nastav(rosteZnak, if roste_ then roste_.id else "Farma")
			rosteJmeno.Text = if roste_ then roste_.jmeno else Texty.FARMA_VYBER
			rosteCas.Text = if roste_ then casem(zbyva) else ""
			vypln.Size = UDim2.fromOffset(if roste_ then 186 * math.clamp(1 - zbyva / Plodiny.cas(roste_, kde), 0, 1) else 0, 9)
		end

		for i, h in hvezdy do
			Obrazky.nastav(h, if i <= uroven then "Passy" else "HvezdaNe")
		end
		local odemkne = Plodiny.odemyka(uroven + 1)
		dalsi.Text = if odemkne then Texty.farmaDalsi(odemkne.jmeno) else Texty.FARMA_VSE_ODEMCENO
		local cenaDomu = Plodiny.cenaVylepseni(uroven)
		dumZnak.Visible = cenaDomu ~= nil
		dumCena.Visible = cenaDomu ~= nil
		dum.t.Active = cenaDomu ~= nil
		dum.napis.Text = if cenaDomu then Texty.FARMA_VYLEPSIT_DUM else Texty.FARMA_DUM_MAX
		local naDum = cenaDomu ~= nil and zlato() >= cenaDomu and not rezerva(s, cenaDomu)
		dum.t.BackgroundColor3 = if naDum then Styl.ZLATA else Styl.VYPNUTA
		dum.napis.TextColor3 = if naDum then Styl.INK else Styl.KREM
		dumCena.TextColor3 = dum.napis.TextColor3
		dumCena.Text = if cenaDomu then Styl.sCarkami(cenaDomu) else ""

		for _, p in Plodiny.SEZNAM do
			local k = plodiny[p.id]
			local odemcena = Plodiny.odemcena(p, uroven)
			local farem = if vsechny then math.max(1, prazdnych(s, p)) else 1
			local tahle = not vsechny and roste_ ~= nil and roste_.id == p.id
			local jde = if vsechny then prazdnych(s, p) > 0 else odemcena and roste_ == nil
			k.udaje.Visible = odemcena
			k.zamek.Visible = not odemcena
			k.stin.Visible = not jde and not tahle
			k.b.BackgroundColor3 = if tahle then Styl.VYBRANA else Styl.KARTA
			k.obtah.Color = if tahle then Styl.ZLATA else Styl.INK
			k.obtah.Thickness = if tahle then 4 else 2.5
			k.jidlo.Text = Styl.sCarkami(Plodiny.sklizen(p, kde) * nasobekJidla())
			k.cas.Text = casem(Plodiny.cas(p, kde))
			k.cena.Text = if farem > 1 then `{Styl.sCarkami(p.cena)} x{farem}` else Styl.sCarkami(p.cena)
			k.cena.TextColor3 = if zlato() >= p.cena then Styl.ZLATA else Styl.CHYBI
		end
		kreslitVybavu(s, kde, uroven)
	end

	obnovit = function()
		local s = stav
		if not s then
			return
		end
		-- Sklizen dorazila: kolik jidla opravdu pribylo (i dvojita od strasaka)
		local pred = jidloPred
		if pred and s.jidlo > pred then
			jidloPred = nil
			Styl.vyletet(levy, 132, 178, Texty.farmaZisk(Styl.sCarkami(s.jidlo - pred)), Styl.ZLATA)
		end
		prekreslit()
	end

	local toceni: RBXScriptConnection? = nil
	o.poZmene(function(otevrene: boolean)
		if toceni then
			toceni:Disconnect()
			toceni = nil
		end
		cekam, jidloPred, minule, hlaskaDo = 0, nil, nil, 0
		if not otevrene then
			zeSveta, vsechny = false, false
			return
		end
		-- Z dlazdice: kdyz vybrana farma neni zrala a jina ano, ukaze se rovnou ta
		local s = stav
		if s and not zeSveta then
			local prvni: number? = nil
			for i = 1, math.min(#s.zahony, Plodiny.POCET_POLI) do
				local pole = s.farma[i]
				if pole and pole.plodina ~= "" and pole.zbyva <= os.clock() - stavPrijat and (not prvni or i == vybrana) then
					prvni = i
				end
			end
			vybrana = prvni or math.clamp(vybrana, 1, math.max(1, #s.zahony))
		end
		prekreslit()
		local n = 0
		for _, p in Plodiny.SEZNAM do
			Styl.poskocit(plodiny[p.id].b, 0.7, n * 0.02)
			n += 1
		end
		for _, vec in Plodiny.VYBAVA do
			Styl.poskocit(vybava[vec.id].ram, 0.7, n * 0.02)
			n += 1
		end
		toceni = RunService.RenderStepped:Connect(function()
			jeviste.tocit(os.clock())
		end)
	end)
end

-- Otevre okno na farme s poradim `cislo` (klik na vlastni farmu ve svete, Controllers/Sber)
function Vyloha.otevrit(cislo: number)
	local s = stav
	if Stavba.poklada() then
		return -- hrac prave tahne stavbu
	end
	if not s or not s.zahony[cislo] or not s.farma[cislo] or Okna.jeOtevrene() then
		return
	end
	vybrana = cislo
	zeSveta = true
	Okna.otevrit("Farma")
end

function Vyloha.start()
	-- Nejdriv poslouchat, pak stavet: prvni stav nesmi utect
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		stavPrijat = os.clock()
		if not Vyloha.jeOtevrena() then
			return
		end
		local pole = novy.farma[vybrana]
		if zeSveta and cekam > 0 and pole and pole.plodina ~= "" then
			Vyloha.zavrit() -- hrac prisel zasadit k farme a server zasazeni potvrdil
		elseif obnovit then
			obnovit()
		end
	end)
	postavit()
	local odMinule = 0
	RunService.Heartbeat:Connect(function(dt: number)
		if not Vyloha.jeOtevrena() then
			return
		end
		odMinule += dt
		if odMinule < 0.2 then
			return
		end
		odMinule = 0
		-- Okno otevrene klikem na farmu se zavre, kdyz od ni hrac odejde
		local postava = hrac.Character
		local misto = if zeSveta then mistoFarmy(vybrana) else nil
		if misto and postava and (postava:GetPivot().Position - misto).Magnitude > DOSAH then
			Vyloha.zavrit()
		elseif obnovit then
			obnovit()
		end
	end)
end

return Vyloha
