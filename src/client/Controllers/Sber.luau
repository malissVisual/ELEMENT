--!strict
-- Ikony nad budovami (zadani autora 20. 12.: "nad budovami chci ikonky, kdyz uz pujde neco sebrat;
-- kliknu na ikonku nad farmou, animace, jak se mi prida food; to same nad kazdou budovou").
--   zrala farma     nad domkem poskakuje kostickova plodina; klik, klepnuti nebo E sklidi (Sklidit)
--   prazdna farma   pytlik se sazenici; klik nebo E otevre vylohu (Controllers/Vyloha)
--   farma roste     stitek s plodinou a casem (jen na pohled, za zdi neni videt); klik na farmu otevre
--                   vylohu se zbyvajicim casem
--   chovna          hotove vejce nad chovnou; klik ho posle do veze (Hud.vyzvaChovny)
--   vez             vejce pripravene k lihnuti pred branou; klik otevre okno Nests
--   vybeh           minci stavi server (Tvorove.obnovitMince); tady dostane plochu pro prst a prilet
-- Po kliknuti vyleti obrazky obloukem k pocitadlu Food nebo Gold v horni rade, pocitadlo poskoci a ukaze,
-- o kolik pribylo. O nicem tu nerozhoduje klient: posle zpravu a server sklidi nebo vybere.
-- Ikony zralych farem a mince vidi i host, klikat ale muze jen majitel (zpravy pracuji s profilem toho,
-- kdo je poslal). Pri stavbe, scene, otevrenem okne a vyloze jsou plochy pro prst vypnute.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Farmy = require(script.Parent.Farmy)
local Hud = require(script.Parent.Hud)
local Vyloha = require(script.Parent.Vyloha)
local Zvuky = require(script.Parent.Zvuky)
local Klik = require(script.Parent.Parent.Klik)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local ZivaFarma = require(script.Parent.Parent.ZivaFarma)

local Sber = {}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB
local FONT = Styl.PISMO

local PREHLED = 0.25 -- jak casto se ikony porovnaji se svetem (sekundy)
local PRST = 72 -- plocha pro prst kolem ikony v pixelech
local DOHLED = 260 -- dal od kamery se ikony nehybou
local E_DOSAH = 9 -- od stredu zahonu se stranou 8; u vetsi farmy o to dal, o co je jeji plot dal od stredu
local PLOCHA_DOSAH = 60 -- do jake dalky od postavy plati klepnuti na ikonu nad budovou; ikona sama je videt dal
local KLIK_DOSAH = 32 -- z jake dalky plati klik primo na farmu (domek, zahon, rostliny); ikona nad ni plati dal
-- Vyzvy E jinych veci na ostrove. Roblox z vyzev na stejne klavese ukaze jednu a vybira podle pohledu kamery,
-- ne podle vzdalenosti (nalez z 20. 12.: u dveri areny otocene k farme otevrelo E farmu misto Battle).
-- Proto plati "bliz vyhrava" jako v Controllers/Naradi: vyzva farmy je zapnuta jen tehdy, kdyz je hraci
-- nejbliz ze vsech (dvere veze, areny a chovny, prekazky, branky vybehu, ostatni farmy).
local DVERE = { { "Lihen", "NestDoor" }, { "Arena", "ArenaDoor" }, { "DungeonBlossom", "DungeonDoor" }, { "DungeonFrost", "DungeonDoor" }, { "BreedingDen", "DenDoor" }, { "TrainingDojo", "DojoDoor" } }
local U_DVERI = 6 -- kdo stoji takhle blizko dveri budovy, tomu vyzva farmy nesviti vubec
local KOLIK: { [string]: number } = { bobule = 3, meloun = 4, dyne = 5, kukurice = 6, hvezda = 7 } -- kolik obrazku vyleti po sklizni
local BARVA_PLUS: { [string]: Color3 } = { Zlato = rgb(255, 214, 90), Jidlo = rgb(255, 150, 170) }

type StavLihne = { druh: string, zbyva: number }
type Stav = {
	jidlo: number,
	zahony: { { uroven: number? } },
	farma: { { plodina: string, zbyva: number } },
	krizeni: { zbyva: number, druh: string? }?,
	lihen: StavLihne?,
	lihen2: StavLihne?,
	lihen3: StavLihne?,
}

type Chci = {
	podpis: string, -- druh ikony a co ukazuje; kdyz se zmeni, ikona se postavi znovu
	druh: string, -- "plod" | "seminko" | "cas" | "vejce"
	id: string, -- id plodiny nebo druhu mazlicka
	vzacna: string?, -- "obri" nebo "zlata" uroda (Plodiny.VZACNE)
	misto: Vector3, -- spodek ikony
	moje: boolean,
	akce: (() -> ())?,
	vyzva: string?, -- text vyzvy E
	objekt: string?,
	zem: Vector3?, -- kde vyzva E visi
	dosah: number?, -- z jake dalky od ni plati
	cislo: number?, -- poradi farmy (stitek s casem)
}

type Ikona = {
	chci: Chci,
	model: Model?,
	kotva: Part,
	zaklad: CFrame,
	faze: number,
	gui: BillboardGui?,
	vyzva: ProximityPrompt?,
	cas: TextLabel?,
	bublina: BillboardGui?, -- kostka s obrazkem nad vlastni budovou (host vidi 3D model)
}

local stav: Stav? = nil
local stavPrijat = 0
local ikony: { [string]: Ikona } = {}
local chci: { [string]: Chci } = {}
local skryte: { [string]: { podpis: string, dokdy: number } } = {} -- sklizeno, ceka se na server
local guiMinci: { [Instance]: BillboardGui } = {}
-- Co udela klepnuti na plochu mince (osetritMinci). Zavola ho i ikona farmy, kdyz se s minci na obrazovce
-- prekryva a klepnuti padlo bliz minci.
local klepnoutMinci: { [BillboardGui]: () -> () } = {}
local klikl: { [string]: number } = {} -- cil -> os.clock() posledniho sberu
local doletne: { [string]: number } = {} -- cil -> os.clock(), kdy doleti posledni obrazek
local vysky: { [Instance]: Vector3 } = setmetatable({}, { __mode = "k" }) :: any
local chtelStav = 0
local nahoda = Random.new()

local playerGui: PlayerGui
local slozka: Folder
local plochaLetu: Frame

-- Casti Hud hledane podle jmena (Hud je velky strom, proto se nalezena cast pamatuje)
local casti: { [string]: GuiObject } = {}
local function castHud(jmeno: string): (GuiObject?, ScreenGui?)
	local hud = playerGui:FindFirstChild("Hud")
	if not hud or not hud:IsA("ScreenGui") then
		return nil, nil
	end
	local cast = casti[jmeno]
	if not cast or not cast:IsDescendantOf(hud) then
		local nalezena = hud:FindFirstChild(jmeno, true)
		if not nalezena or not nalezena:IsA("GuiObject") then
			return nil, hud
		end
		cast = nalezena
		casti[jmeno] = cast
	end
	return cast, hud
end

local function sCarkami(cislo: number): string
	local text = tostring(math.floor(cislo))
	local pocet = 1
	while pocet > 0 do
		text, pocet = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

type Let = { ramecek: Frame, od: number, trva: number, start: Vector2, p0: Vector2, p1: Vector2, p2: Vector2, cil: string, velikost: number }
local lety: { Let } = {}

---------------------------------------------------------------------------------------------------
-- Prilet k pocitadlu
---------------------------------------------------------------------------------------------------

-- Stred obrazku na pocitadle v horni rade ("Zlato" nebo "Jidlo") a jeho karta
local function pocitadlo(cil: string): (Vector2?, GuiObject?)
	local karta, hud = castHud(cil)
	if not karta or not hud or not hud.Enabled or karta.AbsoluteSize.Y < 1 then
		return nil, nil
	end
	return karta.AbsolutePosition + Vector2.new(25, 23) * (karta.AbsoluteSize.Y / 46), karta
end

local function poskocit(cil: string)
	local _, karta = pocitadlo(cil)
	if not karta then
		return
	end
	local skok = karta:FindFirstChild("SberSkok")
	if not skok or not skok:IsA("UIScale") then
		local novy = Instance.new("UIScale")
		novy.Name = "SberSkok"
		novy.Parent = karta
		skok = novy
	end
	(skok :: UIScale).Scale = 1.16
	TweenService:Create(skok :: UIScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- Obrazky vyleti z mista ve svete, rozprsknou se a obloukem doleti k pocitadlu
local function prilet(obrazek: string, kolik: number, odkud: Vector3, cil: string)
	local stred = pocitadlo(cil)
	local kamera = workspace.CurrentCamera
	if not stred or not kamera then
		return
	end
	local bod = kamera:WorldToScreenPoint(odkud)
	local plocha = plochaLetu.AbsoluteSize
	local start = if bod.Z > 0 then Vector2.new(math.clamp(bod.X, 0, plocha.X), math.clamp(bod.Y, 0, plocha.Y)) else plocha / 2
	local velikost = math.clamp(plocha.Y / 500, 0.6, 1) * 30
	local ted = os.clock()
	for i = 1, kolik do
		local ramecek = Obrazky.ikona(plochaLetu, obrazek, UDim2.fromOffset(start.X, start.Y), velikost)
		ramecek.Visible = false
		local p0 = start + Vector2.new(nahoda:NextNumber(-36, 36), nahoda:NextNumber(-34, 12)) * (velikost / 30)
		local p1 = Vector2.new((p0.X + stred.X) / 2 + nahoda:NextNumber(-40, 40), math.min(p0.Y, stred.Y) - nahoda:NextNumber(20, 80))
		table.insert(lety, {
			ramecek = ramecek,
			od = ted + (i - 1) * 0.07,
			trva = 0.6 + nahoda:NextNumber(0, 0.12),
			start = start,
			p0 = p0,
			p1 = p1,
			p2 = stred,
			cil = cil,
			velikost = velikost,
		})
	end
	doletne[cil] = math.max(doletne[cil] or 0, ted + (kolik - 1) * 0.07 + 0.66)
end

local function hybatLety(ted: number)
	for i = #lety, 1, -1 do
		local l = lety[i]
		local u = (ted - l.od) / l.trva
		if u >= 1 then
			l.ramecek:Destroy()
			table.remove(lety, i)
			poskocit(l.cil)
		elseif u >= 0 then
			local bod: Vector2
			if u < 0.25 then
				local a = u / 0.25
				bod = l.start:Lerp(l.p0, 1 - (1 - a) * (1 - a))
			else
				local v = (u - 0.25) / 0.75
				v *= v
				bod = l.p0:Lerp(l.p1, v):Lerp(l.p1:Lerp(l.p2, v), v)
			end
			local m = l.velikost * (1.15 - 0.4 * u)
			l.ramecek.Visible = true
			l.ramecek.Position = UDim2.fromOffset(bod.X, bod.Y)
			l.ramecek.Size = UDim2.fromOffset(m, m)
		end
	end
end

-- Stitek u pocitadla ("+N" nebo "Double harvest!"): ukaze se, az obrazky doleti. radek = o kolik stitku niz.
local function stitek(cil: string, popis: string, barva: Color3, radek: number)
	local zpozdeni = math.max(0, (doletne[cil] or 0) - os.clock())
	task.delay(zpozdeni, function()
		local _, karta = pocitadlo(cil)
		if not karta then
			return
		end
		local m = karta.AbsoluteSize.Y / 46
		-- Stitek s vlastnim podkladem: pod pocitadlem Gold lezi tlacitko Collect a cislo by se v nem ztratilo
		local napis = Instance.new("TextLabel")
		napis.Name = "Plus"
		napis.AnchorPoint = Vector2.new(0.5, 0)
		napis.BackgroundColor3 = Styl.PANEL
		napis.AutomaticSize = Enum.AutomaticSize.X
		napis.Size = UDim2.fromOffset(0, 26 * m)
		napis.Position = UDim2.fromOffset(karta.AbsolutePosition.X + karta.AbsoluteSize.X / 2, karta.AbsolutePosition.Y + karta.AbsoluteSize.Y + (radek * 32 - 6) * m)
		napis.FontFace = FONT
		napis.TextSize = math.max(14, 22 * m)
		napis.TextColor3 = barva
		Styl.citelny(napis, 18)
		napis.Text = popis
		napis.ZIndex = 5
		local roh = Instance.new("UICorner")
		roh.CornerRadius = UDim.new(0.5, 0)
		roh.Parent = napis
		local okraj = Instance.new("UIPadding")
		okraj.PaddingLeft = UDim.new(0, 10 * m)
		okraj.PaddingRight = UDim.new(0, 10 * m)
		okraj.Parent = napis
		local cara = Instance.new("UIStroke")
		cara.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		cara.Color = barva
		cara.Thickness = math.max(1, 2 * m)
		cara.Parent = napis
		napis.Parent = plochaLetu
		local dolu = UDim2.fromOffset(napis.Position.X.Offset, napis.Position.Y.Offset + 10 * m)
		TweenService:Create(napis, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = dolu }):Play()
		local zmizet = TweenInfo.new(0.3, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 0.9)
		TweenService:Create(napis, zmizet, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		TweenService:Create(cara, zmizet, { Transparency = 1 }):Play()
		task.delay(1.3, function()
			napis:Destroy()
		end)
	end)
end

local function plus(cil: string, kolik: number)
	stitek(cil, "+" .. sCarkami(kolik), BARVA_PLUS[cil] or Color3.new(1, 1, 1), 0)
end

---------------------------------------------------------------------------------------------------
-- Ikony
---------------------------------------------------------------------------------------------------

-- Smi hrac prave klikat na ikony? Ne pri stavbe (Hud je vypnuty) a tazeni stavby, scene a otevrenem okne.
local function povoleno(): boolean
	if Stavba.poklada() then
		return false
	end
	local okno, hud = castHud("Okno")
	if not hud or not hud.Enabled or Okna.jeOtevrene() or (okno and okno.Visible) then
		return false
	end
	local kamera = workspace.CurrentCamera
	return kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom
end

-- Pytlik se sazenici nad prazdnou farmou
local function seminko(): Model
	local model = Instance.new("Model")
	model.Name = "SeedBag"
	local function kostka(jmeno: string, x: number, y: number, sx: number, sy: number, sz: number, barva: Color3)
		local p = Studs.dil(model, jmeno, CFrame.new(x, y + sy / 2, 0), Vector3.new(sx, sy, sz), barva)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
	end
	kostka("Bag", 0, 0, 1.1, 1.1, 0.8, rgb(206, 170, 118))
	kostka("Band", 0, 0.7, 1.16, 0.22, 0.86, rgb(150, 108, 70))
	kostka("Sprout", 0, 1.1, 0.22, 0.6, 0.22, rgb(96, 170, 80))
	kostka("Leaf", 0.3, 1.55, 0.6, 0.18, 0.4, rgb(76, 160, 70))
	kostka("Leaf", -0.26, 1.34, 0.5, 0.18, 0.4, rgb(110, 190, 90))
	model.WorldPivot = CFrame.new()
	return model
end

local function zrusit(klic: string)
	local ik = ikony[klic]
	if not ik then
		return
	end
	ikony[klic] = nil
	if ik.model then
		ik.model:Destroy()
	end
	if ik.gui then
		ik.gui:Destroy()
	end
	if ik.bublina then
		ik.bublina:Destroy()
	end
	ik.kotva:Destroy()
end

-- Kde hrac naposledy stiskl mys nebo polozil prst (souradnice GUI; nil = ovladac). Klik na farmu ve svete
-- (SberKlik) neplati, kdyz pod tim mistem lezi viditelne GUI, treba i neaktivni rada nahore: hrac mackal ji,
-- ne farmu za ni. Okna, vylohu a stavbu hlida uz povoleno().
local posledniStisk: Vector2? = nil

local function jeVidet(objekt: GuiObject): boolean
	if objekt.BackgroundTransparency < 0.95 then
		return true
	end
	if objekt:IsA("TextLabel") then
		return objekt.Text ~= "" and objekt.TextTransparency < 0.95
	elseif objekt:IsA("TextButton") then
		return objekt.Text ~= "" and objekt.TextTransparency < 0.95
	elseif objekt:IsA("ImageLabel") then
		return objekt.Image ~= "" and objekt.ImageTransparency < 0.95
	elseif objekt:IsA("ImageButton") then
		return objekt.Image ~= "" and objekt.ImageTransparency < 0.95
	end
	return false
end

local function stiskNadGui(): boolean
	local kde = posledniStisk
	local kamera = workspace.CurrentCamera
	if not kde or not kamera then
		return false
	end
	local okno = kamera.ViewportSize
	for _, objekt in playerGui:GetGuiObjectsAtPosition(kde.X, kde.Y) do
		-- Jen GUI na obrazovce (ne ikony nad budovami), ne vlastni prilety a ne celoplosne efekty. Ani krouzek
		-- u ukazatele (Stavba.luau): ukaze se pri kazdem stisku stavby delsim nez 0,08 s
		local celoplosny = objekt.AbsoluteSize.X >= okno.X * 0.9 and objekt.AbsoluteSize.Y >= okno.Y * 0.9
		if not celoplosny and objekt.Name ~= "HoldRing" and objekt:FindFirstAncestorWhichIsA("ScreenGui") and not objekt:IsDescendantOf(plochaLetu) and jeVidet(objekt) then
			return true
		end
	end
	return false
end

-- Sklizena obri nebo zlata uroda: znelka a stitek u pocitadla (kolik jidla da, rozhodl server)
local function oslavitVzacnou(vzacna: string?)
	if vzacna then
		Zvuky.hrat("vzacnaSklizen")
		stitek("Jidlo", Texty.vzacnaSklizen(vzacna, Plodiny.VZACNE[vzacna].NASOBEK), if vzacna == "zlata" then rgb(255, 222, 77) else rgb(170, 255, 140), 2)
	end
end

local function spustit(klic: string)
	local ik = ikony[klic]
	if not ik or not ik.chci.akce or not povoleno() then
		return
	end
	local c = ik.chci
	local akce = c.akce :: () -> ()
	akce()
	if c.druh == "plod" then
		klikl.Jidlo = os.clock()
		-- Plody vyskoci z farmy a doleti k hraci (Controllers/Farmy), od nej kazdy leti dal k pocitadlu.
		-- Kdyz je farma daleko, leti obrazky rovnou od ikony.
		local ostrov, n = string.match(klic, "^(%d+)/farma/(%d+)$")
		local dolet = 0
		if Farmy.sklidit(tonumber(ostrov) or 0, tonumber(n) or 0, nil, function(kde: Vector3)
			dolet += 1
			Zvuky.hrat("plod", 1 + 0.07 * dolet)
			prilet(c.id, 1, kde, "Jidlo")
		end) then
			doletne.Jidlo = os.clock() + Farmy.DOLET + 0.66 -- "+N" pocka na posledni plod
		else
			prilet(c.id, KOLIK[c.id] or 3, ik.zaklad.Position + Vector3.new(0, 1, 0), "Jidlo")
		end
		oslavitVzacnou(c.vzacna)
		-- Ikona zmizi hned; kdyby server sklizen odmitl, za chvili se vrati
		skryte[klic] = { podpis = c.podpis, dokdy = os.clock() + 2.5 }
		zrusit(klic)
	end
end

-- Plochy pro prst sousednich farem se z dalky prekryvaji. Plati ikona, ktera je mistu klepnuti nejbliz.
local function podPrstem(klic: string, vstup: InputObject?): string
	local kamera = workspace.CurrentCamera
	if not vstup or not kamera then
		return klic
	end
	-- Presmerovani plati jen mezi farmami: klepnuti na arenu nebo chovnu nema sklidit sousedni farmu
	local function farma(druh: string): boolean
		return druh == "plod" or druh == "seminko"
	end
	local sama = ikony[klic]
	if not sama or not farma(sama.chci.druh) then
		return klic
	end
	-- Activated na plose nad budovou hlasi polohu uvnitr plochy, ne na obrazovce: misto klepnuti dava posledniStisk
	local kde = posledniStisk
	if not kde then
		return klic
	end
	local nej, nejDal = klic, math.huge
	for jiny, ik in ikony do
		local g = ik.gui
		if g and g.Enabled and farma(ik.chci.druh) then -- stitek s casem plochu pro prst nema
			local bod = kamera:WorldToScreenPoint(ik.kotva.Position)
			local dx, dy = math.abs(bod.X - kde.X), math.abs(bod.Y - kde.Y)
			if bod.Z > 0 and dx <= g.Size.X.Offset / 2 + 2 and dy <= g.Size.Y.Offset / 2 + 2 and dx + dy < nejDal then
				nej, nejDal = jiny, dx + dy
			end
		end
	end
	return nej
end

-- Plocha mince nad vybehem a ikona farmy se na obrazovce mohou prekryvat (vybeh stoji za farmou).
-- Plati cil, jehoz stred je mistu klepnuti bliz. Vraci vzdalenost klepnuti od stredu, nil = mimo plochu.
local function odStredu(misto: Vector3, kde: Vector2, pul: number): number?
	local kamera = workspace.CurrentCamera
	if not kamera then
		return nil
	end
	local bod = kamera:WorldToScreenPoint(misto)
	local dx, dy = math.abs(bod.X - kde.X), math.abs(bod.Y - kde.Y)
	if bod.Z > 0 and dx <= pul + 2 and dy <= pul + 2 then
		return dx + dy
	end
	return nil
end

-- Klepnuti na ikonu `klic`: kdyz je bliz mince, vybere se mince a vraci true
local function minceBliz(klic: string, vstup: InputObject?): boolean
	local ik = ikony[klic]
	if not vstup or not ik then
		return false
	end
	local kde = posledniStisk
	if not kde then
		return false
	end
	local nejDal = odStredu(ik.kotva.Position, kde, PRST / 2) or math.huge
	local nej: (() -> ())? = nil
	for g, akce in klepnoutMinci do
		local kotva = g.Adornee
		if g.Enabled and kotva and kotva:IsA("BasePart") then
			local d = odStredu(kotva.Position, kde, PRST / 2)
			if d and d < nejDal then
				nej, nejDal = akce, d
			end
		end
	end
	if nej then
		nej()
		return true
	end
	return false
end

-- Klepnuti na plochu mince v miste `misto`: klic ikony farmy, ktera je klepnuti bliz (nil = plati mince)
local function ikonaBliz(misto: Vector3, vstup: InputObject?): string?
	if not vstup then
		return nil
	end
	local kde = posledniStisk
	if not kde then
		return nil
	end
	local nejDal = odStredu(misto, kde, PRST / 2) or math.huge
	local nej: string? = nil
	for klic, ik in ikony do
		local g = ik.gui
		if g and g.Enabled and ik.chci.druh ~= "cas" and ik.chci.akce then
			local d = odStredu(ik.kotva.Position, kde, g.Size.X.Offset / 2)
			if d and d < nejDal then
				nej, nejDal = klic, d
			end
		end
	end
	return nej
end

local function plochaProPrst(klic: string, kotva: Part, sirka: number, vyska: number, dohled: number): (BillboardGui, TextButton)
	local g = Instance.new("BillboardGui")
	g.Name = "SberIkona"
	g.Adornee = kotva
	g.Size = UDim2.fromOffset(sirka, vyska)
	g.AlwaysOnTop = true
	g.MaxDistance = dohled
	g.ResetOnSpawn = false
	g.Active = true
	local t = Instance.new("TextButton")
	t.Name = "Tap"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = ""
	t.AutoButtonColor = false
	t.Selectable = false -- neviditelnou plochu nema vybrat ovladac ani klavesa (Activated bez klepnuti)
	t.ZIndex = 2
	t.Parent = g
	t.Activated:Connect(function(vstup: InputObject)
		if Klik.probudil() then
			return
		end
		local cil = podPrstem(klic, vstup)
		if not minceBliz(cil, vstup) then
			spustit(cil)
		end
	end)
	return g, t
end

-- Kostka s obrazkem nad vlastni budovou: co se da sebrat, nebo ze farma ceka na sazenici
local function bublina(c: Chci, kotva: Part): BillboardGui
	local plodina = Plodiny.najit(c.id)
	local barva = if c.vzacna == "zlata" then Styl.ZLATA
		elseif c.druh == "plod" and plodina then plodina.barva
		elseif c.druh == "seminko" then Styl.AKCENT.Farma
		else Styl.AKCENT.Hrad
	local g = Instance.new("BillboardGui")
	g.Name = "SberBublina"
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Adornee = kotva
	g.Size = UDim2.fromOffset(64, 72)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = 170
	g.ResetOnSpawn = false
	g.Enabled = false
	local f = Styl.bublina(g, 7, 10, 50, 48, barva)
	local velikost = if c.vzacna == "obri" then 42 else 36
	Obrazky.ikona(f, if c.druh == "plod" then c.id elseif c.druh == "seminko" then "Farma" else "Hnizdo", UDim2.fromOffset(25, 22), velikost)
	Styl.nastred(f)
	Styl.poskocit(f, 0.3)
	g.Parent = playerGui
	TweenService:Create(g, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { StudsOffset = Vector3.new(0, 0.6, 0) }):Play()
	return g
end

local function postavit(klic: string, c: Chci): Ikona
	local kotva = Instance.new("Part")
	kotva.Name = "Anchor"
	kotva.Anchored = true
	kotva.Transparency = 1
	kotva.CanCollide = false
	kotva.CanTouch = false
	kotva.CanQuery = false
	kotva.Size = Vector3.new(0.4, 0.4, 0.4)
	kotva.CFrame = CFrame.new(c.misto + Vector3.new(0, 1.1, 0))
	kotva.Parent = slozka

	local model: Model? = nil
	local kostka = c.moje and c.akce ~= nil and c.druh ~= "cas"
	if kostka then
		model = nil -- majitel vidi kostku s obrazkem (bublina)
	elseif c.druh == "plod" then
		local plod = ZivaFarma.plod(c.id, false, c.vzacna)
		plod:ScaleTo(if c.vzacna == "obri" then 2.2 else 1.5)
		model = plod
	elseif c.druh == "vejce" then
		local druh = Druhy.najit(c.id)
		if druh then
			model = Vajicko.postavit(druh, CFrame.new(), 0.62)
		end
	elseif c.druh == "seminko" then
		local pytlik = seminko()
		pytlik:ScaleTo(1.35)
		model = pytlik
	end
	if model then
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
			end
		end
		model:PivotTo(CFrame.new(c.misto))
		if c.moje then
			-- Bily obrys: ikona je videt i proti stromum a rika, ze se na ni da kliknout (nejvys 6 na ostrov)
			local obrys = Instance.new("Highlight")
			obrys.FillTransparency = 1
			obrys.OutlineColor = Color3.new(1, 1, 1)
			obrys.OutlineTransparency = 0.05
			obrys.DepthMode = Enum.HighlightDepthMode.Occluded
			obrys.Parent = model
		end
		model.Parent = slozka
	end

	local ik: Ikona = {
		chci = c,
		model = model,
		kotva = kotva,
		zaklad = CFrame.new(c.misto),
		faze = (c.misto.X * 0.37 + c.misto.Z * 0.61) % (2 * math.pi),
	}
	if kostka then
		ik.bublina = bublina(c, kotva)
	end
	if c.moje and c.akce then
		if c.druh == "cas" then
			-- Stitek s plodinou a casem je jen na pohled: neni "vzdy navrchu", takze ho zakryje zed veze
			-- i jina budova, a nema plochu pro prst. Vylohu rostouci farmy otevre klik na farmu (SberKlik).
			local g = Instance.new("BillboardGui")
			g.Name = "SberCas"
			g.Adornee = kotva
			g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			g.Size = UDim2.fromOffset(100, 48)
			g.AlwaysOnTop = false
			g.MaxDistance = 110
			g.ResetOnSpawn = false
			local plodina = Plodiny.najit(c.id)
			local stitek = Styl.bublina(g, 4, 8, 92, 30, if plodina then plodina.barva:Lerp(Styl.PANEL, 0.45) else Styl.PANEL)
			Obrazky.ikona(stitek, c.id, UDim2.fromOffset(17, 13), 22)
			local cas = Instance.new("TextLabel")
			cas.Name = "Time"
			cas.BackgroundTransparency = 1
			cas.Position = UDim2.fromOffset(30, 0)
			cas.Size = UDim2.new(1, -34, 1, -4)
			cas.FontFace = FONT
			cas.TextSize = 18
			cas.TextColor3 = Color3.new(1, 1, 1)
			cas.Text = ""
			cas.ZIndex = 3
			Styl.obrys(cas, 1.8)
			cas.Parent = stitek
			ik.cas = cas
			ik.gui = g
			g.Parent = playerGui
		else
			-- MaxDistance meri od kamery, ta byva az 130 studu za postavou; dosah od postavy hlida prohlednout
			local g = plochaProPrst(klic, kotva, PRST, PRST, PLOCHA_DOSAH + 140)
			ik.gui = g
			g.Parent = playerGui
		end
		if c.vyzva and c.zem then
			local misto = Instance.new("Attachment")
			misto.Name = "PromptSpot"
			misto.Parent = kotva
			misto.WorldPosition = c.zem
			local vyzva = Instance.new("ProximityPrompt")
			vyzva.Name = "SberPrompt"
			vyzva.ActionText = c.vyzva
			vyzva.ObjectText = c.objekt or ""
			vyzva.HoldDuration = 0
			vyzva.MaxActivationDistance = c.dosah or E_DOSAH
			vyzva.RequiresLineOfSight = false
			vyzva.Enabled = false -- zapne ji az prehled, kdyz je hraci nejbliz
			vyzva.Triggered:Connect(function()
				spustit(klic)
			end)
			vyzva.Parent = misto
			ik.vyzva = vyzva
		end
	end
	return ik
end

-- Jak daleko od postavy je nejblizsi cizi zapnuta vyzva E v dosahu (math.huge = zadna, 0 = hrac stoji u dveri)
-- Vsechny vyzvy E pod obsahem ostrova (cedule parcel a mostu, dvere, branky, prekazky). Seznam se sbira
-- nejvys jednou za sekundu a jen kdyz hrac stoji u farmy s vyzvou.
local vyzvyObsahu: { ProximityPrompt } = {}
local vyzvyZ: Instance? = nil
local vyzvyKdy = 0
local function vyzvyPod(obsah: Instance): { ProximityPrompt }
	local ted = os.clock()
	if vyzvyZ ~= obsah or ted - vyzvyKdy > 1 then
		table.clear(vyzvyObsahu)
		for _, d in obsah:GetDescendants() do
			if d:IsA("ProximityPrompt") then
				table.insert(vyzvyObsahu, d)
			end
		end
		vyzvyZ, vyzvyKdy = obsah, ted
	end
	return vyzvyObsahu
end

local function ciziVyzva(obsah: Instance, kde: Vector3): number
	local nejbliz = math.huge
	local function zkusit(vyzva: Instance?, misto: Vector3)
		if vyzva and vyzva:IsA("ProximityPrompt") and vyzva.Enabled then
			local daleko = (misto - kde).Magnitude
			if daleko <= vyzva.MaxActivationDistance then
				nejbliz = math.min(nejbliz, daleko)
			end
		end
	end
	for _, jmena in DVERE do
		local budova = obsah:FindFirstChild(jmena[1])
		local dil = budova and budova:FindFirstChild(jmena[2])
		if dil and dil:IsA("BasePart") then
			local vyzva = dil:FindFirstChildWhichIsA("ProximityPrompt", true) -- u veze visi na kotve v dilu
			if vyzva and vyzva.Enabled and (dil.Position - kde).Magnitude <= U_DVERI then
				return 0
			end
			zkusit(vyzva, dil.Position)
		end
	end
	-- Kazda jina zapnuta vyzva na ostrove: branka vybehu, cedule parcely nebo mostu, hnizdo...
	for _, vyzva in vyzvyPod(obsah) do
		local rodic = vyzva.Parent
		if rodic and rodic:IsA("BasePart") then
			zkusit(vyzva, rodic.Position)
		elseif rodic and rodic:IsA("Attachment") then
			zkusit(vyzva, rodic.WorldPosition)
		end
	end
	for _, dil in CollectionService:GetTagged(Prekazky.STITEK) do
		if dil:IsA("BasePart") and (dil.Position - kde).Magnitude < 30 then
			zkusit(dil:FindFirstChild("Work"), dil.Position)
		end
	end
	return nejbliz
end

-- Opacny smer pravidla "bliz vyhrava" pro dvere areny a chovny (Controllers/ArenaVyzva, ChovnaVyzva):
-- vyzva dveri sviti, kdyz hrac stoji do U_DVERI od dveri, nebo kdyz neni bliz farme se sklizni ci sazenim
-- ani brance vybehu nez dverim. Nezavisi na tom, jestli vyzva farmy zrovna sviti (ta se ridi vyzvou dveri),
-- takze se obe pravidla neprou: nejdriv zhasnou dvere, o prehled pozdeji se rozsviti farma, a naopak.
function Sber.dvereSmi(dil: BasePart): boolean
	local postava = hrac.Character
	if not postava then
		return true
	end
	local kde = postava:GetPivot().Position
	local keDverim = (dil.Position - kde).Magnitude
	if keDverim <= U_DVERI then
		return true
	end
	for klic, ik in ikony do
		local zem = ik.chci.zem
		if ik.vyzva and zem and not skryte[klic] and (zem - kde).Magnitude < math.min(keDverim, (ik.chci.dosah or E_DOSAH) + 0.01) then
			return false
		end
	end
	local obsah = dil.Parent and dil.Parent.Parent
	if obsah then
		for _, cast in obsah:GetChildren() do
			if string.sub(cast.Name, 1, 8) == "Habitat_" then
				local misto = cast:FindFirstChild("PetsSpot")
				local vyzva = if misto then misto:FindFirstChildOfClass("ProximityPrompt") else nil
				if misto and misto:IsA("BasePart") and vyzva and vyzva.Enabled then
					local daleko = (misto.Position - kde).Magnitude
					if daleko < keDverim and daleko <= vyzva.MaxActivationDistance then
						return false
					end
				end
			end
		end
	end
	return true
end

-- Vrch modelu budovy (stred nad strechou). Budova se nehybe, proto se pocita jen jednou.
local function nadBudovou(model: Model): Vector3
	local vrch = vysky[model]
	if not vrch then
		local cf, velikost = model:GetBoundingBox()
		vrch = cf.Position + Vector3.new(0, velikost.Y / 2, 0)
		vysky[model] = vrch
	end
	return vrch
end

---------------------------------------------------------------------------------------------------
-- Mince nad vybehem (stavi ji server)
---------------------------------------------------------------------------------------------------

local function osetritMinci(mince: Model, id: number)
	if guiMinci[mince] then
		return
	end
	local zasah = mince:FindFirstChild("Hit")
	if not zasah or not zasah:IsA("BasePart") then
		return
	end
	local function vyletet()
		local pocet = mince:GetAttribute("Hromadka")
		klikl.Zlato = os.clock()
		prilet("Zlato", 1 + 2 * (if typeof(pocet) == "number" then pocet else 1), zasah.Position, "Zlato")
	end
	local g = Instance.new("BillboardGui")
	g.Name = "SberMince"
	g.Adornee = zasah
	g.Size = UDim2.fromOffset(PRST, PRST)
	g.AlwaysOnTop = true
	g.MaxDistance = 170
	g.ResetOnSpawn = false
	g.Active = true
	local t = Instance.new("TextButton")
	t.Name = "Tap"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = ""
	t.AutoButtonColor = false
	t.Selectable = false
	t.Parent = g
	local naposled = 0
	local function vybrat()
		if povoleno() and os.clock() - naposled > 0.4 then
			naposled = os.clock()
			Sit.zprava("Vybrat"):FireServer(id)
			vyletet()
		end
	end
	klepnoutMinci[g] = vybrat
	t.Activated:Connect(function(vstup: InputObject)
		if Klik.probudil() then
			return
		end
		-- Kdyz se plocha mince kryje s ikonou farmy a klepnuti padlo bliz ikone, plati ikona
		local ikona = ikonaBliz(zasah.Position, vstup)
		if ikona then
			spustit(ikona)
		else
			vybrat()
		end
	end)
	-- Klik primo na minci (mimo plochu pro prst) vybira server pres ClickDetector; tady jen prilet
	local klik = mince:FindFirstChildOfClass("ClickDetector")
	if klik then
		klik.MouseClick:Connect(function()
			if os.clock() - naposled > 0.4 then
				naposled = os.clock()
				vyletet()
			end
		end)
	end
	guiMinci[mince] = g
	g.Parent = playerGui
end

---------------------------------------------------------------------------------------------------
-- Prehled sveta
---------------------------------------------------------------------------------------------------

local function casem(sekund: number): string
	local s = math.max(0, math.ceil(sekund))
	return string.format("%d:%02d", s // 60, s % 60)
end

local function prohlednout()
	table.clear(chci)
	local ted = os.clock()
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local muj = hrac:GetAttribute("Ostrov")
	local s = stav
	local ubehlo = ted - stavPrijat
	local videneMince: { [Instance]: boolean } = {}
	for _, ostrov in if ostrovy then ostrovy:GetChildren() else {} do
		local cislo = tonumber(string.match(ostrov.Name, "^Ostrov_(%d+)$"))
		local obsah = ostrov:FindFirstChild("Obsah")
		if not cislo or not obsah then
			continue
		end
		local moje = cislo == muj
		local farma = obsah:FindFirstChild("Farma")
		for _, dum in if farma then farma:GetChildren() else {} do
			local n = tonumber(string.match(dum.Name, "^Dum_(%d+)$"))
			if not n or not dum:IsA("Model") or not farma then
				continue
			end
			if dum:GetAttribute("Staveni") ~= nil or dum:GetAttribute("Zarostla") == true then
				continue -- na farme pracuje stavebnik (Shared.Staveniste) nebo je zarostla: neni kam sazet
			end
			local klic = `{cislo}/farma/{n}`
			local zahon = farma:FindFirstChild("Zahon_" .. n)
			local zem = if zahon and zahon:IsA("BasePart") then zahon.Position + Vector3.new(0, 1.6, 0) else nil
			local dosah = E_DOSAH + (if zahon and zahon:IsA("BasePart") then math.max(0, zahon.Size.X - 8) / 2 else 0)
			-- Majitel vi stav hned ze zpravy Stav, host z atributu rostlin (server ho meni do 3 sekund)
			local id, zrala = "", false
			local vzacna: string? = nil
			local zbyva = 0
			local pole = if moje and s then s.farma[n] else nil
			if pole then
				id, vzacna = Plodiny.rozlozit(pole.plodina)
				zbyva = pole.zbyva - ubehlo
				zrala = id ~= "" and zbyva <= 0
			else
				local uroda = farma:FindFirstChild("Uroda_" .. n)
				local popis = if uroda then uroda:GetAttribute("Stav") else nil
				if typeof(popis) == "string" then
					local plodina, faze, druh = string.match(popis, "^(%a+):(%d+):?(%a*)$")
					id = plodina or ""
					zrala = faze == "4"
					vzacna = if druh and Plodiny.VZACNE[druh] then druh else nil
				end
			end
			local plodina = Plodiny.najit(id)
			local vrch = nadBudovou(dum)
			if moje then
				-- Klik na farmu samotnou (domek, hlina, rostliny) dela totez co ikona nad ni. Rostliny server
				-- stavi znovu pri kazde fazi rustu, proto se hlidac doplnuje pri kazdem prehledu.
				for _, cast in { dum :: Instance?, zahon, farma:FindFirstChild("Uroda_" .. n) } do
					if cast and not cast:FindFirstChild("SberKlik") then
						local klik = Instance.new("ClickDetector")
						klik.Name = "SberKlik"
						klik.MaxActivationDistance = KLIK_DOSAH
						klik.MouseClick:Connect(function()
							if stiskNadGui() then
								return
							end
							-- Jen kratky klik: podrzena farma se zveda a tahne (Stavba)
							Klik.kratky(function()
								spustit(klic)
							end)
						end)
						klik.Parent = cast
					end
				end
			end
			if plodina and zrala then
				chci[klic] = {
					podpis = `plod:{id}:{vzacna or ""}`,
					druh = "plod",
					id = id,
					vzacna = vzacna,
					misto = vrch + Vector3.new(0, 1.4, 0),
					moje = moje,
					akce = if moje then function()
						Sit.zprava("Sklidit"):FireServer(n)
					end else nil,
					vyzva = Texty.SKLIDIT,
					objekt = plodina.jmeno,
					zem = zem, dosah = dosah,
				}
			elseif moje and plodina then
				chci[klic] = {
					podpis = "cas:" .. id,
					druh = "cas",
					id = id,
					misto = vrch + Vector3.new(0, 0.4, 0),
					moje = true,
					cislo = n,
					akce = function()
						Vyloha.otevrit(n)
					end,
				}
			elseif moje and pole then
				chci[klic] = {
					podpis = "seminko",
					druh = "seminko",
					id = "",
					misto = vrch + Vector3.new(0, 0.9, 0),
					moje = true,
					akce = function()
						Vyloha.otevrit(n)
					end,
					vyzva = Texty.ZASADIT,
					objekt = Texty.FARMA,
					zem = zem, dosah = dosah,
				}
			end
		end
		if not moje then
			continue
		end
		for _, cast in obsah:GetChildren() do
			if string.sub(cast.Name, 1, 8) == "Habitat_" then
				local mince = cast:FindFirstChild("Coin")
				local id = tonumber(string.sub(cast.Name, 9))
				if mince and mince:IsA("Model") and id then
					videneMince[mince] = true
					osetritMinci(mince, id)
				end
			end
		end
		if not s then
			continue
		end
		-- Hotove vejce v chovne
		local k = s.krizeni
		local chovna = obsah:FindFirstChild("BreedingDen")
		if k and chovna and chovna:IsA("Model") and k.zbyva - ubehlo <= 0 then
			if k.druh then
				chci[`{cislo}/chovna`] = {
					podpis = "vejce:" .. k.druh,
					druh = "vejce",
					id = k.druh,
					misto = nadBudovou(chovna) + Vector3.new(0, 0.8, 0),
					moje = true,
					akce = Hud.vyzvaChovny,
				}
			elseif ted - chtelStav > 5 then
				chtelStav = ted -- druh vejce posila server, az kdyz je hotove
				Sit.zprava("ChciStav"):FireServer()
			end
		end
		-- Vejce pripravene k lihnuti ve vezi
		local vez = obsah:FindFirstChild("Lihen")
		local dvere = if vez then vez:FindFirstChild("NestDoor") else nil
		if dvere and dvere:IsA("BasePart") then
			for n = 1, 3 do
				local lihen: StavLihne? = if n == 1 then s.lihen elseif n == 2 then s.lihen2 else s.lihen3
				if lihen and lihen.zbyva - ubehlo <= 0 then
					chci[`{cislo}/vez`] = {
						podpis = "vejce:" .. lihen.druh,
						druh = "vejce",
						id = lihen.druh,
						misto = (dvere.CFrame * CFrame.new(0, 5.5, -1.5)).Position,
						moje = true,
						akce = function()
							Hud.otevrit("Hrad")
						end,
					}
					break
				end
			end
		end
	end

	-- Pri pokladani stavby ikony zmizi: nad zvednutou budovou by jinak zustala viset ve vzduchu
	if Stavba.poklada() then
		table.clear(chci)
	end
	-- Srovnat ikony s tim, co se ma ukazovat
	for klic, ik in ikony do
		local c = chci[klic]
		if not c or c.podpis ~= ik.chci.podpis or c.moje ~= ik.chci.moje or (c.misto - ik.chci.misto).Magnitude > 0.5 then
			zrusit(klic)
		end
	end
	local jde = povoleno()
	-- Ktera vyzva E smi svitit: jen nejblizsi farma v dosahu, a jen kdyz neni bliz jina vyzva (viz DVERE)
	local vyzvaSmi: string? = nil
	local postava = hrac.Character
	local stoji: Vector3? = if postava then postava:GetPivot().Position else nil
	if jde and postava and ostrovy and typeof(muj) == "number" then
		local kde = postava:GetPivot().Position
		local nejbliz = math.huge
		for klic, c in chci do
			local zem = c.zem
			if c.moje and c.vyzva and zem and not skryte[klic] then
				local daleko = (zem - kde).Magnitude
				if daleko < nejbliz and daleko < (c.dosah or E_DOSAH) + 0.01 then
					nejbliz = daleko
					vyzvaSmi = klic
				end
			end
		end
		local ostrov = ostrovy:FindFirstChild("Ostrov_" .. muj)
		local obsah = if vyzvaSmi and ostrov then ostrov:FindFirstChild("Obsah") else nil
		if obsah and ciziVyzva(obsah, kde) < nejbliz then
			vyzvaSmi = nil
		end
	end
	for klic, c in chci do
		local cekam = skryte[klic]
		if cekam then
			if cekam.podpis == c.podpis and ted < cekam.dokdy then
				continue
			end
			skryte[klic] = nil
		end
		local ik = ikony[klic]
		if ik then
			ik.chci = c
		else
			ik = postavit(klic, c)
			ikony[klic] = ik
		end
		if ik.gui then
			-- Plocha pro prst plati jen do PLOCHA_DOSAH od postavy. Stitek s casem plochu nema, ten sviti porad.
			local blizko = c.druh == "cas" or (stoji ~= nil and (ik.kotva.Position - stoji).Magnitude <= PLOCHA_DOSAH)
			ik.gui.Enabled = jde and blizko
		end
		if ik.bublina then
			ik.bublina.Enabled = jde
		end
		if ik.vyzva then
			ik.vyzva.Enabled = klic == vyzvaSmi
		end
		if ik.cas and c.cislo and s then
			local pole = s.farma[c.cislo]
			ik.cas.Text = if pole then casem(pole.zbyva - ubehlo) else ""
		end
	end
	for mince, g in guiMinci do
		if not videneMince[mince] then
			klepnoutMinci[g] = nil
			g:Destroy()
			guiMinci[mince] = nil
		else
			g.Enabled = jde
		end
	end
end

-- Tlacitko Collect s passem Collect All (Hud nastavi atribut SberVse): prilet ze vsech mych ikon
local function sebranoVse()
	local muj = hrac:GetAttribute("Ostrov")
	local letu = 0
	local vzacna: string? = nil
	for klic, ik in ikony do
		if ik.chci.druh == "plod" and ik.chci.moje and letu < 24 then
			klikl.Jidlo = os.clock()
			prilet(ik.chci.id, 3, ik.zaklad.Position + Vector3.new(0, 1, 0), "Jidlo")
			skryte[klic] = { podpis = ik.chci.podpis, dokdy = os.clock() + 2.5 }
			vzacna = if vzacna == "zlata" then vzacna else ik.chci.vzacna or vzacna
			zrusit(klic)
			letu += 3
		end
	end
	oslavitVzacnou(vzacna)
	for mince in guiMinci do
		local zasah = mince:FindFirstChild("Hit")
		if zasah and zasah:IsA("BasePart") and letu < 36 and muj ~= nil then
			klikl.Zlato = os.clock()
			prilet("Zlato", 3, zasah.Position, "Zlato")
			letu += 3
		end
	end
	if letu == 0 then
		klikl.Zlato = os.clock() -- zlato ceka i pod prahem pro minci: aspon cislo u pocitadla
	end
end

function Sber.start()
	playerGui = hrac:WaitForChild("PlayerGui") :: PlayerGui
	slozka = Instance.new("Folder")
	slozka.Name = "SberIkony"
	slozka.Parent = workspace
	local gui = Instance.new("ScreenGui")
	gui.Name = "Sber"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 6
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	plochaLetu = Instance.new("Frame")
	plochaLetu.Name = "Lety"
	plochaLetu.Size = UDim2.fromScale(1, 1)
	plochaLetu.BackgroundTransparency = 1
	plochaLetu.Parent = gui
	gui.Parent = playerGui

	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		local stary = stav
		stav = novy
		stavPrijat = os.clock()
		if stary and novy.jidlo > stary.jidlo and os.clock() - (klikl.Jidlo or 0) < 4 then
			klikl.Jidlo = 0
			plus("Jidlo", novy.jidlo - stary.jidlo)
		end
	end)
	local zlato = hrac:GetAttribute("Zlato")
	hrac:GetAttributeChangedSignal("Zlato"):Connect(function()
		local nove = hrac:GetAttribute("Zlato")
		if typeof(nove) == "number" and typeof(zlato) == "number" and nove > zlato and os.clock() - (klikl.Zlato or 0) < 4 then
			klikl.Zlato = 0
			plus("Zlato", nove - zlato)
		end
		zlato = nove
	end)
	hrac:GetAttributeChangedSignal("SberVse"):Connect(sebranoVse)
	-- Strasak zdvojil sklizen (rozhodl server, Systems/Farma)
	hrac:GetAttributeChangedSignal("DvojitaSklizen"):Connect(function()
		stitek("Jidlo", Texty.DVOJITA_SKLIZEN, rgb(255, 222, 77), 1)
	end)
	UserInputService.InputBegan:Connect(function(vstup: InputObject)
		local typ = vstup.UserInputType
		if typ == Enum.UserInputType.MouseButton1 or typ == Enum.UserInputType.Touch then
			posledniStisk = Vector2.new(vstup.Position.X, vstup.Position.Y)
		elseif typ == Enum.UserInputType.Gamepad1 then
			posledniStisk = nil
		end
	end)

	local odPrehledu = PREHLED
	RunService.RenderStepped:Connect(function(dt: number)
		local ted = os.clock()
		odPrehledu += dt
		if odPrehledu >= PREHLED then
			odPrehledu = 0
			prohlednout()
		end
		local kamera = workspace.CurrentCamera
		local oko = if kamera then kamera.CFrame.Position else Vector3.zero
		for _, ik in ikony do
			local model = ik.model
			if model and (ik.zaklad.Position - oko).Magnitude < DOHLED then
				local t = ted * 2.8 + ik.faze
				-- Co jde sebrat, poskakuje; pytlik nad prazdnou farmou se jen pohupuje
				local zdvih = if ik.chci.druh == "seminko" then 0.16 * math.sin(t * 0.6) else 0.9 * math.abs(math.sin(t))
				model:PivotTo(ik.zaklad * CFrame.new(0, zdvih, 0) * CFrame.Angles(0, ted * 1.1 + ik.faze, 0))
			end
		end
		if #lety > 0 then
			hybatLety(ted)
		end
	end)
end

return Sber
