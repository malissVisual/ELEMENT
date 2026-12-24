--!strict
-- Vyber domova pro vylihnuteho nebo stehovaneho mazlicka zblizka (autor 24. 12.: pohled shora na cely ostrov je
-- "too far", ma to byt "more in-game"). Kamera sleti nizko k habitatu s volnym mistem, nad mistem se vznasi
-- skutecny mazlicek ve skutecne velikosti. Dalsi habitaty: sipky u kraju, prejeti prstem, klepnuti na sousedni
-- habitat, klavesy A a D nebo sipky, na ovladaci krizovy ovladac. Dole jedno velke tlacitko.
-- Modul nic neposila serveru: seznam moznosti mu dava Stavba.luau a potvrzeni ji vraci. Vsechno, co tu
-- ve svete vznikne (slozka workspace.HomePicker), vidi jen tento hrac a po zavreni to zmizi.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(script.Parent.IkonyStavby) -- znaky Vlevo a Vpravo
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Studs = require(ReplicatedStorage.Shared.Studs)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local OvladaniStavby = require(script.Parent.OvladaniStavby)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local VyberDomova = {}

export type Moznost = {
	id: number,
	element: string,
	uroven: number,
	obyvatel: number,
	kapacita: number,
	misto: CFrame, -- stred habitatu na zemi i s otocenim
	spot: Vector3, -- kde v nem bude mazlicek stat (od stredu)
	strana: number,
	stavi: Stavenist.Stavi?,
	volny: boolean, -- false = nova stavba, ktera jeste neni hotova
	slozka: Instance?, -- model habitatu ve svete (kamera skrz nej smi)
}
export type Akce = { vybrat: (id: number) -> (), zpet: () -> () }
type Zaber = { oko: Vector3, kam: Vector3 }

local PODLAHA = 0.49 -- vyska podlahy habitatu nad zemi (Krajina.habitat)
local VZNASENI = 1.1 -- jak vysoko nad podlahou mazlicek ceka
local ZORNE_POLE = 50
local SKLONY = { 29, 35 } -- stupne dolu; druhy, kdyz prvni pohled neco zakryva
local UHLY = { 20, -20, 45, -45, 75, -75, 110, -110, 145, -145, 180 } -- odkud se divat, 0 = pred brankou
local PRILET, PRELET = 0.95, 0.7 -- sekundy: prvni prilet a let k dalsimu habitatu
local DOSEDNUTI = 0.32
local CEKAT = 1.5 -- jak dlouho po stisku cekat na odpoved serveru
local SIRKA, VYSKA = 648, 80 -- lista dole (body navrhu)
local TECEK = 6 -- vic habitatu ukaze cislo
local KLAVESY = "HomePicker"

-- Velikost mazlicka ve vybehu podle urovne: stejna cisla ma Tvorove.krokVzhledu na serveru
local MERITKA_VZHLEDU = { 0.12, 0.16, 0.2 }
local RUST_VE_FAZI = 0.03

type Okno = {
	lista: Frame,
	mera: UIScale,
	cedule: Frame,
	komu: TextLabel,
	znak: Frame,
	jmeno: TextLabel,
	mistRadek: Frame,
	mist: TextLabel,
	pruh: OvladaniStavby.Pruh,
	tecky: { Frame },
	cislo: TextLabel,
	ano: Styl.Tlacitko,
	vlevo: Styl.Tlacitko,
	vpravo: Styl.Tlacitko,
	meraVlevo: UIScale,
	meraVpravo: UIScale,
}

local hrac = Players.LocalPlayer
local okno: Okno? = nil
local plocha: GuiObject? = nil -- bezpecna cast obrazovky (bez vyrezu a horni listy)
local akce: Akce? = nil

local otevreno = false
local moznosti: { Moznost } = {}
local vybrana = 0 -- id habitatu
local zabery: { [string]: Zaber } = {}
local svet: Folder? = nil
local herec: Scenka.Herec? = nil
local herecKlic = ""
local krouzky: { [number]: Part } = {} -- svitici misto v kazdem habitatu
local sipka: { Part } = {}

local let = 1 -- 0 az 1, let kamery k vybranemu habitatu
local nabeh = 0 -- 0 az 1 od otevreni: sklon a kolebani se pridaji plynule a pri preletu uz zustavaji
local letTrva = PRILET
local zaberOd: Zaber? = nil
local zaberTed: Zaber? = nil
local mazlicekOd: Vector3? = nil
local mazlicekTed: Vector3? = nil
local poleOd = 70
local dosedaOd: number? = nil
local cekaDo = 0
local dalsiText = 0
local rozmery = "" -- pro jakou velikost obrazovky je rozlozeno
local tah: { vstup: InputObject, pozice: Vector3 }? = nil

------------------------------------------------------------------------
-- Pomocne
------------------------------------------------------------------------

local function ted(): number
	return workspace:GetServerTimeNow()
end

local function poradi(): number
	for i, m in moznosti do
		if m.id == vybrana then
			return i
		end
	end
	return 0
end

local function mistoNaPodlaze(m: Moznost): Vector3
	return (m.misto * CFrame.new(m.spot.X, PODLAHA, m.spot.Z)).Position
end

local function krokVzhledu(level: number): (number, number)
	local faze = Druhy.faze(level)
	return MERITKA_VZHLEDU[faze] * (1 + (level - Config.TVOROVE.FAZE[faze]) * RUST_VE_FAZI), faze
end

local function jenNaPohled(dil: BasePart)
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.CastShadow = false
end

-- Kde nejblize po paprsku stoji neco, pres co neni videt (nil = volno)
local function prekazka(od: Vector3, kam: Vector3, vynechat: RaycastParams): number?
	local smer = kam - od
	for _ = 1, 5 do
		local zasah = workspace:Raycast(od, smer, vynechat)
		if not zasah then
			return nil
		elseif zasah.Instance.Transparency < 0.8 then
			return (zasah.Position - od).Magnitude
		end
		vynechat:AddToFilter(zasah.Instance) -- neviditelna zed
	end
	return nil
end

-- Pohled na habitat: nizko, zblizka a ze strany, kde nic nestoji v ceste
local function najitZaber(m: Moznost, pomer: number): Zaber
	local klic = string.format("%d:%d:%.0f:%.0f:%.0f:%.1f", m.id, m.uroven, m.misto.X, m.misto.Y, m.misto.Z, pomer)
	local hotovy = zabery[klic]
	if hotovy then
		return hotovy
	end
	local kam = (m.misto * CFrame.new(m.spot.X * 0.65, 1.8, m.spot.Z * 0.65)).Position
	local tangens = math.tan(math.rad(ZORNE_POLE / 2))
	-- Na vysku (telefon) rozhoduje sirka habitatu, jinak staci 20 az 26 studu (autor: "vic jako ve hre")
	local dalka = math.clamp(math.max(m.strana + 4, m.strana * 0.5 / (tangens * math.max(pomer, 0.3))), 20, 50)
	local vynechat = RaycastParams.new()
	vynechat.FilterType = Enum.RaycastFilterType.Exclude
	local ne: { Instance } = {}
	if hrac.Character then
		table.insert(ne, hrac.Character)
	end
	if m.slozka then
		table.insert(ne, m.slozka)
	end
	vynechat.FilterDescendantsInstances = ne
	local nej: Zaber? = nil
	local nejHorsi = math.huge
	for _, sklon in SKLONY do
		local s = math.rad(sklon)
		for _, uhel in UHLY do
			local smer = (m.misto.Rotation * CFrame.Angles(0, math.rad(uhel), 0)):VectorToWorldSpace(Vector3.new(0, math.sin(s), -math.cos(s)))
			local oko = kam + smer * dalka
			local bok = smer:Cross(Vector3.yAxis).Unit * m.strana * 0.36
			local stred = prekazka(kam, oko, vynechat)
			local horsi = (if stred then 3 else 0) + (if prekazka(kam + bok, oko, vynechat) then 1 else 0) + (if prekazka(kam - bok, oko, vynechat) then 1 else 0)
			if horsi < nejHorsi then
				nejHorsi = horsi
				-- Kdyz je vsude neco v ceste, kamera radsi zustane pred prekazkou
				nej = { oko = if stred then kam + smer * math.max(14, stred - 1.5) else oko, kam = kam }
			end
			if horsi == 0 then
				break
			end
		end
		if nejHorsi == 0 then
			break
		end
	end
	local vysledek = nej or { oko = kam + Vector3.new(0, 14, -dalka), kam = kam }
	zabery[klic] = vysledek
	return vysledek
end

------------------------------------------------------------------------
-- Svet: mazlicek, misto pod nim a sipka
------------------------------------------------------------------------

local function uklidit()
	if svet then
		svet:Destroy()
		svet = nil
	end
	herec = nil
	herecKlic = ""
	table.clear(krouzky)
	table.clear(sipka)
end

local function postavitSvet(): Folder
	if svet then
		return svet
	end
	local f = Instance.new("Folder")
	f.Name = "HomePicker"
	-- Kostkova sipka nad mazlickem: mlade je male, z dalky by se v habitatu ztratilo
	for i, sirka in { 0.45, 1, 1.55 } do
		sipka[i] = Studs.dil(f, "Arrow", CFrame.identity, Vector3.new(sirka, 0.36, sirka), Styl.ZLATA)
	end
	sipka[4] = Studs.dil(f, "Arrow", CFrame.identity, Vector3.new(0.6, 0.9, 0.6), Styl.ZLATA)
	for _, d in sipka do
		jenNaPohled(d)
	end
	f.Parent = workspace
	svet = f
	return f
end

local function postavitMazlicka(rodic: Instance, druh: Druhy.Druh, level: number)
	local klic = `{druh.id}:{level}`
	if klic == herecKlic then
		return
	end
	herecKlic = klic
	if herec then
		herec.model:Destroy()
		herec = nil
	end
	local krok, faze = krokVzhledu(level)
	local model = StudsPets.create(druh.id, CFrame.identity, krok, faze)
	if not model then
		return
	end
	model.Name = "Pet"
	local _, velikost = model:GetBoundingBox()
	herec = { model = model, figurka = Pohyb.figurka(model), vyska = velikost.Y, polomer = math.max(velikost.X, velikost.Z) / 2 }
	model:PivotTo(CFrame.new(0, -500, 0)) -- misto dostane v prvnim kroku
	model.Parent = rodic
end

local function postavitKrouzky(rodic: Instance)
	local plati: { [number]: boolean } = {}
	for _, m in moznosti do
		plati[m.id] = true
		local k = krouzky[m.id]
		if not k then
			local novy = Instance.new("Part")
			novy.Name = "Spot"
			novy.Shape = Enum.PartType.Cylinder
			novy.Material = Enum.Material.Neon
			novy.Size = Vector3.new(0.08, 3, 3)
			jenNaPohled(novy)
			novy.Parent = rodic
			krouzky[m.id] = novy
			k = novy
		end
		k.CFrame = CFrame.new(mistoNaPodlaze(m) + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
	for id, k in krouzky do
		if not plati[id] then
			k:Destroy()
			krouzky[id] = nil
		end
	end
end

------------------------------------------------------------------------
-- Lista dole a sipky po stranach
------------------------------------------------------------------------

local function obnovitListu()
	local o, i = okno, poradi()
	local m = moznosti[i]
	if not o or not m then
		return
	end
	local zivel = Druhy.BARVY_ELEMENTU[m.element :: Druhy.Element] or Styl.MODRA
	local barva = zivel:Lerp(Styl.INK, 0.18) -- krem na svetlem vzduchu by nebyl citelny
	if o.cedule.BackgroundColor3 ~= barva then
		o.cedule.BackgroundColor3 = barva
		for _, v in o.cedule:GetChildren() do
			if v.Name == "Stud" and v:IsA("Frame") then
				v.BackgroundColor3 = barva:Lerp(Color3.new(1, 1, 1), 0.28)
			end
		end
	end
	Obrazky.nastav(o.znak, m.element)
	o.jmeno.Text = Texty.habitatZivlu(Druhy.JMENA_ELEMENTU[m.element :: Druhy.Element] or m.element)
	o.mist.Text = `{m.obyvatel}/{m.kapacita}`
	local stavi = if m.volny then nil else m.stavi
	o.mistRadek.Visible = m.volny
	o.pruh.f.Visible = not m.volny
	if stavi then
		OvladaniStavby.nastavPruh(o.pruh, Stavenist.podil(stavi, ted()), Texty.STAVBA_UI.stavi(Stavenist.zbyva(stavi, ted())))
	end
	local ceka = os.clock() < cekaDo or dosedaOd ~= nil
	o.ano.t.BackgroundColor3 = if m.volny and not ceka then Styl.ZELENA else Styl.VYPNUTA
	if o.ano.znak then
		Obrazky.nastav(o.ano.znak, if m.volny then "Domu" else "Cas")
	end
	o.ano.napis.Text = if m.volny then Texty.STAVBA_UI.nastehovat else Texty.STAVBA_UI.brzy
	local vic = #moznosti > 1
	o.vlevo.t.Visible = vic
	o.vpravo.t.Visible = vic
	local cislem = #moznosti > TECEK
	o.cislo.Visible = vic and cislem
	o.cislo.Text = `{i}/{#moznosti}`
	for n, t in o.tecky do
		t.Visible = vic and not cislem and n <= #moznosti
		t.Position = UDim2.fromOffset(276 - (#moznosti - n + 1) * 16, 51)
		t.BackgroundColor3 = if n == i then Styl.ZLATA else Styl.VYBRANA
	end
end

local function rozlozit(bezpecna: GuiObject)
	local o = okno
	if not o then
		return
	end
	local kraj = (o.lista.Parent :: ScreenGui).AbsolutePosition
	local roh, v = bezpecna.AbsolutePosition - kraj, bezpecna.AbsoluteSize
	local klic = `{roh.X}:{roh.Y}:{v.X}:{v.Y}`
	if klic == rozmery then
		return
	end
	rozmery = klic
	local m = math.clamp(math.min((v.X - 16) / SIRKA, v.Y / 470), 0.56, 1.1)
	o.mera.Scale = m
	o.lista.Position = UDim2.fromOffset(roh.X + v.X / 2, roh.Y + v.Y - 12)
	-- Sipky maji i na uzkem telefonu pres 44 px
	local ms = math.max(m, 0.72)
	o.meraVlevo.Scale, o.meraVpravo.Scale = ms, ms
	local y = roh.Y + v.Y * 0.46
	o.vlevo.t.Position = UDim2.fromOffset(roh.X + 14 + 35 * ms, y)
	o.vpravo.t.Position = UDim2.fromOffset(roh.X + v.X - 14 - 35 * ms, y)
end

------------------------------------------------------------------------
-- Ovladani
------------------------------------------------------------------------

local function letet(trva: number)
	local cam = workspace.CurrentCamera
	if cam then
		poleOd = cam.FieldOfView
	end
	zaberOd = zaberTed
	mazlicekOd = mazlicekTed
	letTrva = trva
	let = if GuiService.ReducedMotionEnabled then 1 else 0
end

local function vybrat(id: number)
	if id == vybrana or dosedaOd then
		return
	end
	vybrana = id
	letet(PRELET)
	obnovitListu()
	local o = okno
	if o then
		Styl.poskocit(o.znak, 0.6)
	end
end

local function posunout(smer: number)
	local i = poradi()
	if #moznosti > 1 and i > 0 then
		vybrat(moznosti[(i - 1 + smer) % #moznosti + 1].id)
	end
end

local function potvrdit()
	local m, a, o = moznosti[poradi()], akce, okno
	if not otevreno or not m or not a or not o or dosedaOd or os.clock() < cekaDo then
		return
	end
	if not m.volny then
		OvladaniStavby.zatrast(o.pruh.f)
		return
	end
	cekaDo = os.clock() + CEKAT -- druhe klepnuti behem cesty na server nic neposle
	a.vybrat(m.id)
	obnovitListu()
end

local function klavesa(_: string, stav: Enum.UserInputState, vstup: InputObject): Enum.ContextActionResult
	local k = vstup.KeyCode
	if k == Enum.KeyCode.ButtonA and GuiService.SelectedObject then
		return Enum.ContextActionResult.Pass -- hrac si tlacitko vybral ovladacem
	end
	if stav == Enum.UserInputState.Begin then
		if k == Enum.KeyCode.Left or k == Enum.KeyCode.A or k == Enum.KeyCode.DPadLeft or k == Enum.KeyCode.ButtonL1 then
			posunout(-1)
		elseif k == Enum.KeyCode.Right or k == Enum.KeyCode.D or k == Enum.KeyCode.DPadRight or k == Enum.KeyCode.ButtonR1 then
			posunout(1)
		else
			potvrdit()
		end
	end
	return Enum.ContextActionResult.Sink
end

-- Klepnuti do sveta: habitat, na ktery hrac ukazuje
local function klepnuti(pozice: Vector3)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local paprsek = cam:ScreenPointToRay(pozice.X, pozice.Y)
	if math.abs(paprsek.Direction.Y) < 1e-4 then
		return
	end
	local nejbliz = math.huge
	local kdo: number? = nil
	for _, m in moznosti do
		local t = (m.misto.Position.Y + 1 - paprsek.Origin.Y) / paprsek.Direction.Y
		local bod = m.misto:PointToObjectSpace(paprsek.Origin + paprsek.Direction * t)
		if t > 0 and t < nejbliz and math.max(math.abs(bod.X), math.abs(bod.Z)) <= m.strana / 2 + 1 then
			nejbliz, kdo = t, m.id
		end
	end
	if kdo then
		vybrat(kdo)
	end
end

function VyberDomova.start(gui: ScreenGui, svetPlocha: GuiButton, bezpecna: GuiObject, noveAkce: Akce)
	akce = noveAkce
	plocha = bezpecna
	local lista = Styl.ram(gui, "HomePicker", 0, 0, SIRKA, VYSKA)
	lista.AnchorPoint = Vector2.new(0.5, 1)
	lista.ZIndex = 5
	lista.Visible = false
	local mera = Instance.new("UIScale")
	mera.Parent = lista

	local zpet = Styl.tlacitko(lista, "Back", 0, 0, 118, VYSKA, Styl.MODRA, 20, "Vlevo", 30)
	zpet.napis.Text = Texty.ZPET
	Styl.nastred(zpet.t)
	OvladaniStavby.stisk(zpet.t)
	zpet.t.Activated:Connect(function()
		if not dosedaOd then
			noveAkce.zpet()
		end
	end)

	local karta = Styl.ram(lista, "Info", 128, 0, 290, VYSKA, Styl.PANEL, 14)
	karta.Active = true
	Styl.okraj(karta, VYSKA, 5)
	Styl.obtah(karta, Styl.INK, 2)
	local znak = Obrazky.ikona(karta, "Ohen", UDim2.fromOffset(34, 45), 42)
	local jmeno = Styl.text(karta, "Habitat", 64, 13, 216, 26, 21, nil, Enum.TextXAlignment.Left)
	local mistRadek = Styl.ram(karta, "Pets", 64, 43, 100, 26)
	Styl.rada(mistRadek, 6, Enum.HorizontalAlignment.Left)
	Styl.znak(mistRadek, "Sbirka", 22, 1)
	local mist = Styl.volnyText(mistRadek, "Count", 26, 19, Styl.TLUMENA, 2)
	local pruh = OvladaniStavby.pruh(karta, "Progress")
	pruh.f.Position = UDim2.fromOffset(62, 44)
	pruh.f.Size = UDim2.fromOffset(136, 24)
	local tecky: { Frame } = {}
	for i = 1, TECEK do
		local t = Styl.ram(karta, "Dot", 0, 51, 12, 12, Styl.VYBRANA, 3)
		Styl.obtah(t, Styl.INK, 1.5)
		tecky[i] = t
	end
	local cislo = Styl.text(karta, "Number", 206, 43, 72, 26, 19, Styl.ZLATA, Enum.TextXAlignment.Right)
	local cedule = Styl.ram(lista, "TitleTile", 138, -31, 270, 38, Styl.MODRA, 10)
	cedule.Rotation = -1.5
	cedule.ZIndex = 3
	Styl.vystupky(cedule, Styl.MODRA, 270, 7)
	Styl.plastika(cedule, 38, 5)
	Styl.obtah(cedule, Styl.INK, 2)
	local komu = Styl.text(cedule, "Title", 10, 0, 250, 33, 20)
	Styl.obrys(komu, 2.2)

	local ano = Styl.tlacitko(lista, "MoveIn", 428, 0, 220, VYSKA, Styl.ZELENA, 27, "Domu", 44)
	Styl.nastred(ano.t)
	OvladaniStavby.stisk(ano.t)
	ano.t.Activated:Connect(potvrdit)

	-- Sipka uz ma meritko podle obrazovky (druhe by se nepouzilo), stisk proto ukaze barvou
	local function sipkaKraje(nazev: string, klic: string, smer: number): (Styl.Tlacitko, UIScale)
		local b = Styl.tlacitko(gui, nazev, 0, 0, 70, 86, Styl.MODRA, 20, klic, 44)
		b.napis.Visible = false
		b.t.AnchorPoint = Vector2.new(0.5, 0.5)
		b.t.ZIndex = 5
		b.t.Visible = false
		Styl.vystupky(b.t, Styl.MODRA, 70, 2)
		local meritko = Instance.new("UIScale")
		meritko.Name = "Size"
		meritko.Parent = b.t
		b.t.MouseButton1Down:Connect(function()
			b.t.BackgroundColor3 = Styl.VYBRANA
		end)
		local function pustit()
			b.t.BackgroundColor3 = Styl.MODRA
		end
		b.t.MouseButton1Up:Connect(pustit)
		b.t.MouseLeave:Connect(pustit)
		b.t.Activated:Connect(function()
			pustit()
			posunout(smer)
		end)
		return b, meritko
	end
	local vlevo, meraVlevo = sipkaKraje("PrevHome", "Vlevo", -1)
	local vpravo, meraVpravo = sipkaKraje("NextHome", "Vpravo", 1)

	okno = {
		lista = lista, mera = mera, cedule = cedule, komu = komu, znak = znak, jmeno = jmeno, mistRadek = mistRadek, mist = mist,
		pruh = pruh, tecky = tecky, cislo = cislo, ano = ano, vlevo = vlevo, vpravo = vpravo, meraVlevo = meraVlevo, meraVpravo = meraVpravo,
	}

	svetPlocha.InputBegan:Connect(function(vstup: InputObject)
		if otevreno and (vstup.UserInputType == Enum.UserInputType.Touch or vstup.UserInputType == Enum.UserInputType.MouseButton1) then
			tah = { vstup = vstup, pozice = vstup.Position }
		end
	end)
	svetPlocha.InputEnded:Connect(function(vstup: InputObject)
		local t = tah
		if not t or vstup.UserInputType ~= t.vstup.UserInputType or (vstup.UserInputType == Enum.UserInputType.Touch and vstup ~= t.vstup) then
			return
		end
		tah = nil
		if not otevreno then
			return
		end
		local posun = vstup.Position - t.pozice
		if math.abs(posun.X) > 46 and math.abs(posun.X) > math.abs(posun.Y) then
			posunout(if posun.X < 0 then 1 else -1) -- svet jede za prstem
		elseif posun.Magnitude < 16 then
			klepnuti(vstup.Position)
		end
	end)
end

function VyberDomova.jeOtevreny(): boolean
	return otevreno
end

-- Mazlicek prave doseda na vybrane misto: seznam se nemeni a okno zavre Stavba, az dosedne
function VyberDomova.doseda(): boolean
	return dosedaOd ~= nil
end

function VyberDomova.usadit()
	dosedaOd = os.clock()
	obnovitListu()
end

-- Otevre vyber nebo prevezme novy stav. Prvni je hotovy habitat nejbliz hraci, vyber hrace zustava.
function VyberDomova.ukaz(druh: Druhy.Druh, level: number, seznam: { Moznost })
	local o = okno
	if not o or #seznam == 0 or dosedaOd then
		return
	end
	moznosti = seznam
	local drive = vybrana
	if poradi() == 0 then
		local postava = hrac.Character
		local ja = if postava then postava:GetPivot().Position else seznam[1].misto.Position
		local nejbliz = math.huge
		for _, m in seznam do
			local d = (m.misto.Position - ja).Magnitude + (if m.volny then 0 else 100000)
			if d < nejbliz then
				nejbliz = d
				vybrana = m.id
			end
		end
	end
	local rodic = postavitSvet()
	postavitMazlicka(rodic, druh, level)
	postavitKrouzky(rodic)
	o.komu.Text = Texty.STAVBA_UI.domov(druh.jmeno)
	if not otevreno then
		otevreno = true
		cekaDo = 0
		rozmery = ""
		nabeh = 0
		zaberTed = nil
		mazlicekTed = nil
		letet(PRILET)
		o.lista.Visible = true
		Styl.poskocit(o.ano.t, 0.7, 0.1)
		ContextActionService:BindActionAtPriority(KLAVESY, klavesa, false, 3001,
			Enum.KeyCode.Left, Enum.KeyCode.Right, Enum.KeyCode.A, Enum.KeyCode.D, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight,
			Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1, Enum.KeyCode.Return, Enum.KeyCode.Space, Enum.KeyCode.ButtonA)
	elseif drive ~= vybrana then
		letet(PRELET) -- vybrany habitat zmizel nebo se zaplnil
	end
	obnovitListu()
end

function VyberDomova.schovat()
	if not otevreno then
		return
	end
	otevreno = false
	ContextActionService:UnbindAction(KLAVESY)
	uklidit()
	table.clear(zabery)
	moznosti = {}
	vybrana = 0
	dosedaOd = nil
	tah = nil
	local o = okno
	if o then
		o.lista.Visible = false
		o.vlevo.t.Visible = false
		o.vpravo.t.Visible = false
	end
end

------------------------------------------------------------------------
-- Kazdy snimek (vola kamera() ve Stavba.luau, jen kdyz je vyber otevreny)
------------------------------------------------------------------------

function VyberDomova.krok(cam: Camera, dt: number)
	local m, o, bezpecna = moznosti[poradi()], okno, plocha
	if not otevreno or not m or not o or not bezpecna then
		return
	end
	rozlozit(bezpecna)
	local t = os.clock()
	if t >= dalsiText then
		dalsiText = t + 0.25
		obnovitListu()
	end
	local obrazovka = cam.ViewportSize
	local cil = najitZaber(m, obrazovka.X / math.max(obrazovka.Y, 1))
	local od = zaberOd
	if not zaberTed then
		-- Prvni snimek: vyleti odtud, kde kamera prave je
		local z: Zaber = { oko = cam.CFrame.Position, kam = cam.CFrame.Position + cam.CFrame.LookVector * 24 }
		od = z
		zaberOd = z
		poleOd = cam.FieldOfView
	end
	let = math.min(1, let + dt / letTrva)
	local u = let * let * (3 - 2 * let)
	local oko, kam = cil.oko, cil.kam
	if od and u < 1 then
		local oblouk = math.min(9, (cil.oko - od.oko).Magnitude * 0.12) * math.sin(math.pi * u)
		oko = od.oko:Lerp(cil.oko, u) + Vector3.new(0, oblouk, 0)
		kam = od.kam:Lerp(cil.kam, u)
	end
	zaberTed = { oko = oko, kam = kam }
	local bezPohybu = GuiService.ReducedMotionEnabled
	nabeh = if bezPohybu then 1 else math.min(1, nabeh + dt / PRILET)
	local plne = nabeh * nabeh * (3 - 2 * nabeh)
	if not bezPohybu then
		-- Pohled se nepatrne kolebe, at obraz nestoji jako fotka
		oko = kam + CFrame.Angles(0, math.sin(t * 0.45) * 0.045 * plne, 0):VectorToWorldSpace(oko - kam)
	end
	-- Habitat ma byt uprostred plochy nad listou, ne uprostred obrazovky
	local zakryto = math.clamp(VYSKA * o.mera.Scale / math.max(obrazovka.Y, 1), 0, 0.4)
	local dolu = math.atan(zakryto * math.tan(math.rad(ZORNE_POLE / 2)))
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = poleOd + (ZORNE_POLE - poleOd) * u
	cam.CFrame = CFrame.lookAt(oko, kam) * CFrame.Angles(-dolu * plne, 0, 0)
	cam.Focus = CFrame.new(kam)

	-- Mazlicek
	local h = herec
	local zem = mistoNaPodlaze(m)
	local dosednuti = if dosedaOd then math.clamp((t - dosedaOd) / DOSEDNUTI, 0, 1) else 0
	local vznasi = VZNASENI + 0.22 * math.sin(t * 2.2)
	local kde = zem + Vector3.new(0, vznasi * (1 - dosednuti * dosednuti), 0)
	if u < 1 then
		local odkud = mazlicekOd or (zem + Vector3.new(0, 9, 0)) -- poprve se snese shora
		kde = odkud:Lerp(kde, u) + Vector3.new(0, 4 * math.sin(math.pi * u) * (if mazlicekOd then 1 else 0), 0)
	end
	mazlicekTed = kde
	if h then
		local kPohledu = Vector3.new(oko.X - kde.X, 0, oko.Z - kde.Z)
		local natoceni = if kPohledu.Magnitude > 0.1 then CFrame.lookAt(kde, kde + kPohledu) else CFrame.new(kde)
		if dosedaOd then
			Scenka.hrej(h, natoceni, Pohyb.nalada("radost", t))
		elseif u < 1 and mazlicekOd then
			Scenka.hrej(h, natoceni, Pohyb.nalada("leti", t))
		else
			local poza, _, otoceni = Pohyb.predstaveni(t)
			Scenka.hrej(h, natoceni * CFrame.Angles(0, otoceni, 0), poza)
		end
	end
	local puls = 0.5 + 0.5 * math.sin(t * 4)
	for _, x in moznosti do
		local k = krouzky[x.id]
		if k then
			local tenhle = x.id == m.id
			local prumer = if tenhle then 3 + 0.5 * puls else 2.4
			k.Size = Vector3.new(0.08, prumer, prumer)
			k.Color = if not x.volny then Styl.TLUMENA elseif tenhle then Styl.ZLATA else Styl.ZELENA
			k.Transparency = if tenhle then 0.25 + 0.2 * puls else 0.45
		end
	end
	local nad = kde + Vector3.new(0, (if h then h.vyska else 1.5) + 0.7 + 0.3 * math.abs(math.sin(t * 3)), 0)
	for i, d in sipka do
		d.CFrame = CFrame.new(nad + Vector3.new(0, if i == 4 then 1.7 else (i - 1) * 0.36 + 0.18, 0))
		d.Transparency = if dosedaOd then 1 else 0
	end
end

return VyberDomova
