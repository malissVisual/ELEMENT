--!strict
-- Zive 3D scenky v oknech Shop, Battle, Passes a Nests (autor 24. 12.: "vic zivota do toho"). Mazlicci
-- v nich dychaji, rvou a mavaji stejnymi pohyby jako v okne My Pets (client/PohybMazlicka).
-- Kamera stoji na strane -Z, kde maji mazlicci oblicej. Kladne X je proto na obrazovce VLEVO.
-- Scenka nic neaktualizuje sama: okno, ktere ji vlastni, ji hybe jen kdyz je otevrene.
-- Dole jsou spolecne dily oken My Pets a Collection: mrizka karet, jeviste s jednim mazlickem a rada cisel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Obrazky = require(script.Parent.Obrazky)
local Pohyb = require(script.Parent.PohybMazlicka)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local Scenka = {}

export type Herec = {
	model: Model, figurka: Pohyb.Figurka?, vyska: number, polomer: number,
	rozmery: { [BasePart]: Vector3 }?, -- puvodni velikosti dilu, kdyz je zrovna zmackly (Scenka.zmacknout)
}

function Scenka.pohled(rodic: GuiObject, fov: number): (ViewportFrame, Camera)
	local pohled = Instance.new("ViewportFrame")
	pohled.Name = "Scene3D"
	pohled.BackgroundTransparency = 1
	pohled.Size = UDim2.fromScale(1, 1)
	pohled.Active = false
	pohled.Ambient = Color3.fromRGB(178, 185, 204)
	pohled.LightColor = Color3.fromRGB(255, 246, 220)
	pohled.LightDirection = Vector3.new(0.45, -0.75, 0.65)
	pohled.ZIndex = rodic.ZIndex
	-- Zem a kopce by jinak precnivaly pres kulate rohy jeviste
	local roh = rodic:FindFirstChildOfClass("UICorner")
	if roh then
		roh:Clone().Parent = pohled
	end
	pohled.Parent = rodic
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = fov
	kamera.Parent = pohled
	pohled.CurrentCamera = kamera
	return pohled, kamera
end

-- Mazlicek vysoky presne `vyska` studu, tlapkami v pocatku
function Scenka.tvor(rodic: Instance, id: string, faze: number, vyska: number): Herec?
	local model = StudsPets.create(id, CFrame.identity, 0.25, faze)
	if not model then
		return nil
	end
	local stred, rozmery = model:GetBoundingBox()
	local puvodni = stred.Position.Y + rozmery.Y / 2
	model:ScaleTo(model:GetScale() * vyska / math.max(puvodni, 0.1))
	local _, nove = model:GetBoundingBox()
	model.Parent = rodic
	return { model = model, figurka = Pohyb.figurka(model), vyska = vyska, polomer = math.max(nove.X, nove.Z) / 2, rozmery = nil }
end

function Scenka.hrej(h: Herec, kde: CFrame, poza: Pohyb.Poza)
	if h.figurka then
		Pohyb.poza(h.figurka, kde, poza)
	else
		h.model:PivotTo(kde)
	end
end

-- Oci a pusu meni kazdy snimek Pohyb.poza sam, jejich velikosti se zmacknuti nedotyka
local VLASTNI_VELIKOST: { [string]: boolean } = { Eye = true, Mouth = true, Tongue = true, HappyEye = true }

-- Pruzne telo: mira 0.8 = splacnuty a sirsi, 1.2 = natazeny a uzsi, 1 = beze zmeny. Volat hned po Scenka.hrej
-- se stejnym `kde`, dily se posouvaji od pozy, kterou prave dostaly.
function Scenka.zmacknout(h: Herec, kde: CFrame, mira: number)
	local puvodni = h.rozmery
	if math.abs(mira - 1) < 0.005 then
		if puvodni then
			h.rozmery = nil
			for dil, velikost in puvodni do
				dil.Size = velikost
			end
		end
		return
	end
	if not puvodni then
		local nove: { [BasePart]: Vector3 } = {}
		for _, dil in h.model:GetChildren() do
			if dil:IsA("BasePart") and not VLASTNI_VELIKOST[dil.Name] then
				nove[dil] = dil.Size
			end
		end
		h.rozmery = nove
		puvodni = nove
	end
	local boky = 1 / math.sqrt(mira)
	local mera = Vector3.new(boky, mira, boky)
	local rozmery = puvodni :: { [BasePart]: Vector3 }
	for _, dil in h.model:GetChildren() do
		if dil:IsA("BasePart") then
			local misto = kde:ToObjectSpace(dil.CFrame)
			dil.CFrame = kde * (misto.Rotation + misto.Position * mera)
			local velikost = rozmery[dil]
			if velikost then
				dil.Size = velikost * mera
			end
		end
	end
end

-- Vejce vysoke `vyska` studu, spodkem v pocatku
function Scenka.vejce(rodic: Instance, id: string, vyska: number): Model?
	local druh = Druhy.najit(id)
	if not druh then
		return nil
	end
	local model = Vajicko.postavit(druh, CFrame.identity, vyska / Vajicko.VYSKA)
	model.Parent = rodic
	return model
end

function Scenka.kvadr(rodic: Instance, jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3): Part
	return Studs.dil(rodic, jmeno, CFrame.new(x, y, z), Vector3.new(sx, sy, sz), barva)
end

-- Vejce se kyva; jednou za `perioda` sekund se rozklepe. Vraci naklon (radiany) a poskok (0 az 1).
function Scenka.kyvani(t: number, perioda: number): (number, number)
	local c = t % perioda
	if c < 0.7 then
		local sila = 1 - c / 0.7
		return math.sin(c * 38) * 0.17 * sila, math.abs(math.sin(c * 9)) * 0.5 * sila
	end
	return math.sin(t * 1.4) * 0.035, 0
end

-- Pruzny prichod 0 -> 1 s malym prekmitem
function Scenka.pruzne(u: number): number
	local x = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

function Scenka.prechod(prvek: GuiObject, nahore: Color3, dole: Color3)
	prvek.BackgroundColor3 = Color3.new(1, 1, 1)
	local stary = prvek:FindFirstChild("Sky")
	local g = if stary and stary:IsA("UIGradient") then stary else Instance.new("UIGradient")
	g.Name = "Sky"
	g.Rotation = 90
	g.Color = ColorSequence.new(nahore, dole)
	g.Parent = prvek
	Styl.podkladSeZmenil(prvek) -- text na nem si znovu vybere svetlou nebo tmavou
end

---------------------------------------------------------------------------------------------------
-- Dily oken My Pets a Collection (body navrhu 760 x 400: vlevo detail x 8 az 296, vpravo mrizka x 308 az 752)
---------------------------------------------------------------------------------------------------

-- Text v pevnem ramecku, ktery roste s meritkem okna. Styl.text ma strop pisma v pixelech obrazovky, na velkem
-- monitoru by proto vedle ostatnich napisu zustal drobny. Nezmensuje se: delku hlida ten, kdo ho pise.
function Scenka.napis(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, velikost: number, barva: Color3?, zarovnani: Enum.TextXAlignment?): TextLabel
	local t = Styl.volnyText(rodic, jmeno, h, velikost, barva)
	t.AutomaticSize = Enum.AutomaticSize.None
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	t.TextXAlignment = zarovnani or Enum.TextXAlignment.Center
	return t
end

Scenka.SLOUPCU = 4
Scenka.KARTA_W, Scenka.KARTA_H = 105, 100 -- tri cele rady po ctyrech
Scenka.KROK_X, Scenka.KROK_Y = 113, 108
Scenka.OKRAJ = 3 -- okraj vybrane karty je vne, mrizka by ho orizla

function Scenka.mrizka(rodic: Instance, jmeno: string): ScrollingFrame
	local s = Instance.new("ScrollingFrame")
	s.Name = jmeno
	s.Position = UDim2.fromOffset(308 - Scenka.OKRAJ, 76 - Scenka.OKRAJ)
	s.Size = UDim2.fromOffset(455, 316 + 2 * Scenka.OKRAJ) -- posuvnik lezi az za kartami, v okraji okna
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 5
	s.ScrollBarImageColor3 = Styl.TLUMENA
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.CanvasSize = UDim2.new()
	s.Parent = rodic
	return s
end

-- Stred karty s poradim i a vyska platna, kdyz je karet n
function Scenka.mistoKarty(i: number): UDim2
	local radek, sloupec = (i - 1) // Scenka.SLOUPCU, (i - 1) % Scenka.SLOUPCU
	return UDim2.fromOffset(Scenka.OKRAJ + sloupec * Scenka.KROK_X + Scenka.KARTA_W / 2, Scenka.OKRAJ + radek * Scenka.KROK_Y + Scenka.KARTA_H / 2)
end
function Scenka.vyskaMrizky(n: number): number
	return 2 * Scenka.OKRAJ + (math.max(n, 1) - 1) // Scenka.SLOUPCU * Scenka.KROK_Y + Scenka.KARTA_H
end

export type Karta = { b: TextButton, obtah: UIStroke, portret: Frame, stitek: Frame, stitekText: TextLabel, jmeno: TextLabel, zivly: { Frame } }

-- Karta mazlicka: obrazek zivlu pres celou kartu, vlevo nahore stitek, vpravo zivly, dole jmeno
function Scenka.karta(rodic: Instance, jmeno: string): Karta
	local b = Instance.new("TextButton")
	b.Name = jmeno
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = UDim2.fromOffset(Scenka.KARTA_W, Scenka.KARTA_H)
	b.BackgroundColor3 = Styl.KARTA
	b.BorderSizePixel = 0
	b.Text = ""
	b.AutoButtonColor = false
	b.Parent = rodic
	Styl.zaoblit(b, Styl.ROH)
	local obtah = Styl.obtah(b, Styl.OKRAJ, 3, true)
	local portret = Obrazky.misto(b, UDim2.fromOffset(52, 43), 100)
	local zivly: { Frame } = {}
	for i = 1, 2 do
		local znak = Obrazky.misto(b, UDim2.fromOffset(90 - (i - 1) * 20, 15), 20)
		znak.ZIndex = 4
		zivly[i] = znak
	end
	local stitek = Styl.ram(b, "Tag", 5, 5, 44, 20, Styl.DRAHA, 6)
	stitek.ZIndex = 4
	local stitekText = Scenka.napis(stitek, "Text", 0, 0, 44, 20, 15)
	local nazev = Scenka.napis(b, "Name", 4, 77, 97, 20, 16)
	nazev.ZIndex = 4
	return { b = b, obtah = obtah, portret = portret, stitek = stitek, stitekText = stitekText, jmeno = nazev, zivly = zivly }
end

-- Obrazek a znaky zivlu na karte. Prvni zivel krizence stoji vlevo, u jednoho zustane jen pravy znak.
function Scenka.oblectKartu(k: Karta, druh: Druhy.Druh): ImageLabel
	for i, znak in k.zivly do
		local zivel = druh.elementy[#druh.elementy + 1 - i]
		znak.Visible = zivel ~= nil
		if zivel then
			Obrazky.nastav(znak, zivel)
		end
	end
	return Zivly.karta(k.b, druh.elementy[1], Styl.ROH)
end

Scenka.SILUETA = Color3.fromHex("0A101E") -- mazlicek, ktereho hrac jeste nema

export type Jeviste = {
	-- neznamy = napis misto jmena; mazlicek je pak jen silueta
	ukaz: (druh: Druhy.Druh, faze: number, neznamy: string?) -> (),
	prazdne: () -> (),
	hrej: (poza: Pohyb.Poza, skok: number, otoceni: number) -> (), -- skok v nasobku vysky mazlicka
}

-- Jeden velky mazlicek pred obrazkem sveho zivlu, vlevo nahore jmeno, zivly a vzacnost.
-- spodek = kolik bodu od horni hrany stoji tlapky (pod nimi ma okno misto na pruh).
local VYSKA, FOV = 3, 22
function Scenka.jeviste(plocha: GuiObject, spodek: number): Jeviste
	local w, h = plocha.Size.X.Offset, plocha.Size.Y.Offset
	Styl.zaoblit(plocha, Styl.ROH)
	local pohled, kamera = Scenka.pohled(plocha, FOV)
	local jmeno = Scenka.napis(plocha, "Name", 12, 8, 212, 28, 24, nil, Enum.TextXAlignment.Left)
	jmeno.ZIndex = 3
	-- Vzacnost ma tmavy stitek: primo na obrazku zivlu se jeji barva spatne cetla
	local rada = Styl.ram(plocha, "Kind", 12, 38, 0, 24, Styl.DRAHA, 6)
	rada.AutomaticSize = Enum.AutomaticSize.X
	rada.BackgroundTransparency = 0.15
	local okraj = Instance.new("UIPadding")
	okraj.PaddingLeft, okraj.PaddingRight = UDim.new(0, 6), UDim.new(0, 8)
	okraj.Parent = rada
	rada.ZIndex = 3
	Styl.rada(rada, 6, Enum.HorizontalAlignment.Left)
	local znaky = { Styl.znak(rada, "Ohen", 20, 1), Styl.znak(rada, "Voda", 20, 2) }
	local vzacnost = Styl.volnyText(rada, "Rarity", 22, 16, nil, 3)

	local stin = Instance.new("Part")
	stin.Name = "Shadow"
	stin.Shape = Enum.PartType.Cylinder
	stin.Anchored = true
	stin.Material = Enum.Material.SmoothPlastic
	stin.Color = Styl.INK
	stin.Transparency = 0.55
	stin.CFrame = CFrame.Angles(0, 0, math.pi / 2)
	stin.Parent = pohled

	local klic = ""
	local herec: Herec? = nil
	local function uklidit()
		if herec then
			herec.model:Destroy()
			herec = nil
		end
	end

	return {
		ukaz = function(druh: Druhy.Druh, faze: number, neznamy: string?)
			local obraz = Zivly.jeviste(plocha, druh.elementy[1], Styl.ROH, if neznamy then 0.6 else 0)
			obraz.Visible = true
			pohled.Visible, jmeno.Visible, rada.Visible = true, true, true
			jmeno.Text = neznamy or druh.jmeno
			local stupen = Krizeni.popis(druh.id)
			vzacnost.Text = stupen.jmeno
			vzacnost.TextColor3 = stupen.barva
			for i, znak in znaky do
				local zivel = druh.elementy[i]
				znak.Visible = zivel ~= nil
				if zivel then
					Obrazky.nastav(znak, zivel)
				end
			end
			local novy = `{druh.id}:{faze}:{neznamy ~= nil}`
			if novy == klic then
				return
			end
			klic = novy
			uklidit()
			pohled.ImageColor3 = if neznamy then Scenka.SILUETA else Styl.BILA
			local t = Scenka.tvor(pohled, druh.id, faze, VYSKA)
			herec = t
			if not t then
				return
			end
			-- Kolik studu na vysku ma byt videt, aby se vesla vyska nad tlapkami i rozpeti kridel
			local videt = math.max(VYSKA * h / (spodek - 30), t.polomer * 2.3 * h / w)
			local dalka = videt / 2 / math.tan(math.rad(FOV / 2)) + t.polomer * 0.6
			local stred = Vector3.new(0, (spodek / h - 0.5) * videt, 0)
			kamera.CFrame = CFrame.lookAt(stred + Vector3.new(-0.16, 0.14, -1).Unit * dalka, stred)
			local prumer = math.min(t.polomer, VYSKA * 0.6) * 1.5
			stin.Size = Vector3.new(0.04, prumer, prumer)
		end,
		prazdne = function()
			klic = ""
			uklidit()
			pohled.Visible, jmeno.Visible, rada.Visible = false, false, false
			plocha:SetAttribute("NaObrazku", nil)
			Zivly.prazdna(plocha, Styl.KARTA)
		end,
		hrej = function(poza: Pohyb.Poza, skok: number, otoceni: number)
			if herec then
				Scenka.hrej(herec, CFrame.new(0, skok * VYSKA, 0) * CFrame.Angles(0, otoceni, 0), poza)
			end
		end,
	}
end

-- Utok, zivoty a zlato za minutu v jedne rade pod jevistem (288 x 24)
function Scenka.cisla(rodic: Instance, x: number, y: number): (TextLabel, TextLabel, TextLabel)
	local function cislo(i: number, jmeno: string, klic: string, zarovnani: Enum.HorizontalAlignment): TextLabel
		local f = Styl.ram(rodic, jmeno, x + (i - 1) * 96, y, 96, 24)
		Styl.rada(f, 6, zarovnani)
		Styl.znak(f, klic, 22, 1)
		return Styl.volnyText(f, "Value", 24, 19, nil, 2)
	end
	return cislo(1, "Attack", "Souboj", Enum.HorizontalAlignment.Left),
		cislo(2, "Health", "Krizeni", Enum.HorizontalAlignment.Center),
		cislo(3, "Income", "Zlato", Enum.HorizontalAlignment.Right)
end

return Scenka
