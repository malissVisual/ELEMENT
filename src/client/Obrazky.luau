--!strict
-- Male pixelove znacky a staticke portrety ze stejnych dilu jako na ostrove.
local Shared = game:GetService("ReplicatedStorage").Shared
local StudsPets = require(Shared.StudsPets)
local Pohyb = require(script.Parent.PohybMazlicka)
local Davky = require(script.Parent.Davky)
local Druhy = require(Shared.Druhy)
local Studs = require(Shared.Studs)
local Vajicko = require(Shared.Vajicko)
local Vzory = require(script.Parent.IkonyVzory)

local Obrazky = {}
-- Barvy znaku v IkonyVzory: vzdy svetly a tmavy ton teze barvy
local barvy: {[string]: Color3} = {
	["#"] = Color3.fromHex("131A26"), w = Color3.fromHex("FFF9E6"), s = Color3.fromHex("A9C0DC"), k = Color3.fromHex("6F83AC"),
	c = Color3.fromHex("7AF0FF"), b = Color3.fromHex("359AFF"), j = Color3.fromHex("2264C8"),
	r = Color3.fromHex("FF5961"), p = Color3.fromHex("C23560"), y = Color3.fromHex("FFDF4B"), o = Color3.fromHex("FF9A2E"),
	t = Color3.fromHex("E3A866"), a = Color3.fromHex("A55A30"),
	l = Color3.fromHex("B4F455"), g = Color3.fromHex("45BF64"), d = Color3.fromHex("167754"),
	u = Color3.fromHex("B983FF"), v = Color3.fromHex("7A4AD0"), n = Color3.fromHex("62718B"), m = Color3.fromHex("4A5870"),
}
local N = 16 -- strana mrizky
type Dilek = { barva: Color3, x: number, y: number, w: number, h: number }
local hotove: {[string]: { Dilek }} = {}

function Obrazky.misto(rodic: GuiObject, pozice: UDim2, velikost: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Art"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = pozice
	f.Size = UDim2.fromOffset(velikost, velikost)
	f.BackgroundTransparency = 1
	f.ZIndex = rodic.ZIndex + 1
	f.Parent = rodic
	return f
end

-- Rozlozi vzor na malo obdelniku. Kresli se po vrstvach: dole tmavy obrys pod celou siluetou, pak barvy od
-- nejvetsi plochy. Obdelnik smi zajet pod barvu, ktera prijde az po nem, proto zalezi na poradi dilku.
local function rozlozit(vzor: string): { Dilek }
	local mapa: { string } = {} -- znak na (y - 1) * N + x
	local plocha: {[string]: number} = {}
	for y, radek in string.split(vzor, "\n") do
		for x = 1, N do
			local znak = string.sub(radek, x, x)
			mapa[(y - 1) * N + x] = znak
			if barvy[znak] then
				plocha[znak] = (plocha[znak] or 0) + 1
			end
		end
	end
	plocha["#"] = N * N + 1 -- obrys je vzdy vespod
	local poradi: { string } = {}
	for znak in plocha do
		table.insert(poradi, znak)
	end
	table.sort(poradi, function(a, b)
		return if plocha[a] == plocha[b] then a < b else plocha[a] > plocha[b]
	end)
	local vrstva: {[string]: number} = {}
	for i, znak in poradi do
		vrstva[znak] = i
	end

	local dilky: { Dilek } = {}
	for i, barva in poradi do
		local pokryto: {[number]: boolean} = {}
		local function jde(x1: number, x2: number, y1: number, y2: number): boolean
			if x1 < 1 or y1 < 1 or x2 > N or y2 > N then
				return false
			end
			for y = y1, y2 do
				for x = x1, x2 do
					if (vrstva[mapa[(y - 1) * N + x]] or 0) < i then
						return false
					end
				end
			end
			return true
		end
		-- Pixel roste do obdelniku nejdriv jednim, potom druhym smerem. Vraci i pocet nove pokrytych pixelu.
		local function rust(x: number, y: number, sirkaPrvni: boolean): (number, number, number, number, number)
			local x1, x2, y1, y2 = x, x, y, y
			for krok = 1, 2 do
				if (krok == 1) == sirkaPrvni then
					while jde(x1 - 1, x1 - 1, y1, y2) do x1 -= 1 end
					while jde(x2 + 1, x2 + 1, y1, y2) do x2 += 1 end
				else
					while jde(x1, x2, y1 - 1, y1 - 1) do y1 -= 1 end
					while jde(x1, x2, y2 + 1, y2 + 1) do y2 += 1 end
				end
			end
			local novych = 0
			for b = y1, y2 do
				for a = x1, x2 do
					local kde = (b - 1) * N + a
					if mapa[kde] == barva and not pokryto[kde] then
						novych += 1
					end
				end
			end
			return novych, x1, x2, y1, y2
		end
		for y = 1, N do
			for x = 1, N do
				local kde = (y - 1) * N + x
				if mapa[kde] == barva and not pokryto[kde] then
					local novych, x1, x2, y1, y2 = rust(x, y, true)
					local novychB, a1, a2, b1, b2 = rust(x, y, false)
					if novychB > novych then
						x1, x2, y1, y2 = a1, a2, b1, b2
					end
					for b = y1, y2 do
						for a = x1, x2 do
							pokryto[(b - 1) * N + a] = true
						end
					end
					table.insert(dilky, { barva = barvy[barva], x = x1 - 1, y = y1 - 1, w = x2 - x1 + 1, h = y2 - y1 + 1 })
				end
			end
		end
	end
	return dilky
end

function Obrazky.nastav(f: Frame, klic: string)
	if f:GetAttribute("Icon") == klic then return end
	f:ClearAllChildren()
	f:SetAttribute("Icon", klic)
	local dilky = hotove[klic]
	if not dilky then
		dilky = rozlozit(Vzory[klic] or Vzory.Zamek)
		hotove[klic] = dilky
	end
	for _, d in dilky do
		local dil = Instance.new("Frame")
		dil.BorderSizePixel = 0
		dil.BackgroundColor3 = d.barva
		dil.Position = UDim2.fromScale(d.x / N, d.y / N)
		dil.Size = UDim2.fromScale(d.w / N, d.h / N)
		dil.ZIndex = f.ZIndex -- stejny ZIndex, vrstvi se podle poradi vlozeni
		dil.Parent = f
	end
end

function Obrazky.ikona(rodic: GuiObject, klic: string, pozice: UDim2, velikost: number): Frame
	local f = Obrazky.misto(rodic, pozice, velikost)
	Obrazky.nastav(f, klic)
	return f
end

function Obrazky.limit(t: TextLabel | TextButton, velikost: number)
	t.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = velikost
	limit.Parent = t
end

-- Text zustava na tlacitku, vcetne zmen cen a dostupnosti.
function Obrazky.vedle(t: TextButton, klic: string, velikost: number): Frame
	local f = Obrazky.ikona(t, klic, UDim2.new(0, 7 + velikost/2, 0.5, 0), velikost)
	local napis = Instance.new("TextLabel")
	napis.Name = "Caption"
	napis.BackgroundTransparency = 1
	napis.Position = UDim2.fromOffset(velikost + 10, 4)
	napis.Size = UDim2.new(1, -velikost - 16, 1, -8)
	napis.FontFace = t.FontFace
	napis.ZIndex = t.ZIndex + 1
	Obrazky.limit(napis, t.TextSize)
	napis.Parent = t
	local function aktualizuj()
		napis.Text = t.Text
		napis.TextColor3 = t.TextColor3
	end
	t.TextTransparency = 1
	t:GetPropertyChangedSignal("Text"):Connect(aktualizuj)
	t:GetPropertyChangedSignal("TextColor3"):Connect(aktualizuj)
	aktualizuj()
	return f
end

-- Kamera je u -Z, kde maji tvorove oblicej. Do ctverce se musi vejit
-- vsech osm rohu obalky, vcetne ocasu a vysokych usi.
-- faze (jen u mazlicka): 1 mlade, 2 junior, 3 dospely, 4 Max. Bez udani junior.
function Obrazky.portret(f: Frame, id: string, vejce: boolean, faze: number?)
	local klic = if vejce then "egg_" .. id elseif faze and faze ~= StudsPets.JUNIOR then id .. "_" .. faze else id
	if f:GetAttribute("Icon") == klic then return end
	local druhVejce = if vejce then Druhy.najit(id) else nil
	local model: Model? = if vejce then (if druhVejce then Vajicko.postavit(druhVejce, CFrame.identity, 1) else nil)
		else StudsPets.create(id, CFrame.identity, 0.25, faze)
	if not model then
		Obrazky.nastav(f, "Zamek")
		return
	end
	if not vejce then
		local figurka = Pohyb.figurka(model)
		if figurka then
			local cislo = faze or 2
			for i = 1, #id do
				cislo += string.byte(id, i)
			end
			Pohyb.poza(figurka, CFrame.identity, Pohyb.kartickova(cislo))
		end
	end
	f:ClearAllChildren()
	f:SetAttribute("Icon", klic)
	local pohled = Instance.new("ViewportFrame")
	pohled.BackgroundTransparency = 1
	pohled.Size = UDim2.fromScale(1, 1)
	pohled.Active = false
	pohled.Ambient = Color3.fromRGB(178, 185, 204)
	pohled.LightColor = Color3.fromRGB(255, 246, 220)
	pohled.LightDirection = Vector3.new(0.45, -0.75, 0.65)
	pohled.ZIndex = f.ZIndex
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = 24
	local stred, rozmery = model:GetBoundingBox()
	local smer = Vector3.new(-0.31, 0.22, -1).Unit
	local osy = CFrame.lookAt(Vector3.zero, -smer)
	local vzdalenost = 0
	local tangens = math.tan(math.rad(kamera.FieldOfView / 2))
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				local roh = osy:VectorToObjectSpace(stred:VectorToWorldSpace(rozmery * Vector3.new(x, y, z) / 2))
				vzdalenost = math.max(vzdalenost, roh.Z + math.max(math.abs(roh.X), math.abs(roh.Y)) / tangens)
			end
		end
	end
	kamera.CFrame = CFrame.lookAt(stred.Position + smer * vzdalenost, stred.Position)
	kamera.Parent = pohled
	pohled.CurrentCamera = kamera
	model.Parent = pohled
	pohled.Parent = f
end

-- Portrety do seznamu: kazdy je maly 3D model a tucet naraz by zasekl otevreni okna. Postavi se po jednom
-- v pridelu davek (client/Davky), prazdne misto se zaplni behem par snimku.
local cekaji: { [Frame]: { id: string, faze: number } } = {}
local rada: { Frame } = {}
local kresliSe = false
function Obrazky.portretPozdeji(f: Frame, id: string, faze: number)
	if f:GetAttribute("Icon") == (if faze ~= StudsPets.JUNIOR then id .. "_" .. faze else id) then
		cekaji[f] = nil
		return
	end
	f:ClearAllChildren()
	f:SetAttribute("Icon", nil)
	cekaji[f] = { id = id, faze = faze }
	table.insert(rada, f)
	if kresliSe then
		return
	end
	kresliSe = true
	task.defer(function()
		local ok, chyba = pcall(Davky.postavit, function(dech: () -> ())
			while #rada > 0 do
				local dalsi = table.remove(rada, 1) :: Frame
				local co = cekaji[dalsi]
				cekaji[dalsi] = nil
				if co and dalsi:IsDescendantOf(game) then
					Obrazky.portret(dalsi, co.id, false, co.faze)
				end
				dech()
			end
		end)
		kresliSe = false
		if not ok then
			warn("[Obrazky]", chyba)
		end
	end)
end

export type Scena = {
	ukaz: (id: string, faze: number, barva: Color3) -> (),
	tocit: (uhel: number, skok: number) -> (), -- uhel = 0.6 za sekundu od otevreni, skok = vyskok v nasobku vysky mazlicka
}

-- Mazlicek na podstavci s vystupky (jeviste okna My Pets). Vyplni cely ramecek f, pomer = jeho sirka / vyska.
-- Otaci se model, ne kamera, takze svetlo zustava zepredu. Kdo scenu vlastni, vola tocit jen pri otevrenem okne.
function Obrazky.scena(f: GuiObject, pomer: number): Scena
	local pohled = Instance.new("ViewportFrame")
	pohled.Name = "Stage3D"
	pohled.BackgroundTransparency = 1
	pohled.Size = UDim2.fromScale(1, 1)
	pohled.Active = false
	pohled.Ambient = Color3.fromRGB(178, 185, 204)
	pohled.LightColor = Color3.fromRGB(255, 246, 220)
	pohled.LightDirection = Vector3.new(0.45, -0.75, 0.65)
	pohled.ZIndex = f.ZIndex
	pohled.Parent = f
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = 26
	kamera.Parent = pohled
	pohled.CurrentCamera = kamera

	local klic = ""
	local model: Model? = nil
	local podstavec: Model? = nil
	local figurka: Pohyb.Figurka? = nil
	local vyska = 1

	local function ukaz(id: string, faze: number, barva: Color3)
		local novy = `{id}:{faze}`
		if novy == klic then
			return
		end
		klic = novy
		if model then
			model:Destroy()
			model = nil
		end
		if podstavec then
			podstavec:Destroy()
			podstavec = nil
		end
		local zvire = StudsPets.create(id, CFrame.identity, 0.25, faze)
		if not zvire then
			return
		end
		model = zvire
		figurka = Pohyb.figurka(zvire)
		-- Mazlicek se toci kolem pocatku: zajima nas nejvzdalenejsi roh, ne jen sirka
		local stred, rozmery = zvire:GetBoundingBox()
		local r = 0
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				local roh = stred:PointToWorldSpace(Vector3.new(rozmery.X * x / 2, 0, rozmery.Z * z / 2))
				r = math.max(r, math.sqrt(roh.X * roh.X + roh.Z * roh.Z))
			end
		end
		vyska = stred.Position.Y + rozmery.Y / 2
		local sokl = vyska * 0.2
		local p = Instance.new("Model")
		p.Name = "Pedestal"
		local sirka, hloubka = r * 1.9, r * 1.6
		Studs.dil(p, "Top", CFrame.new(0, -sokl * 0.35, 0), Vector3.new(sirka, sokl * 0.7, hloubka), barva)
		Studs.dil(p, "Base", CFrame.new(0, -sokl * 0.85, 0), Vector3.new(sirka * 1.08, sokl * 0.3, hloubka * 1.08), barva:Lerp(Color3.new(0, 0, 0), 0.45))
		local vystupek = sirka / 9
		for i = -1.5, 1.5 do
			Studs.dil(p, "Stud", CFrame.new(i * sirka / 4.3, vystupek * 0.2, -hloubka / 2 + vystupek * 0.7), Vector3.new(vystupek, vystupek * 0.4, vystupek), barva:Lerp(Color3.new(1, 1, 1), 0.3))
		end
		p.Parent = pohled
		podstavec = p
		zvire.Parent = pohled

		local tangens = math.tan(math.rad(kamera.FieldOfView / 2))
		local dalka = math.max((vyska + sokl) / 2 * 1.2 / tangens, r * 1.1 / (tangens * pomer)) + r
		local kam = Vector3.new(0, (vyska - sokl) / 2 + vyska * 0.04, 0)
		kamera.CFrame = CFrame.lookAt(kam + Vector3.new(-0.16, 0.2, -1).Unit * dalka, kam)
	end

	return {
		ukaz = ukaz,
		tocit = function(uhel: number, skok: number)
			if model then
				if figurka then
					local p, vyskok, otoceni = Pohyb.predstaveni(uhel / 0.6)
					Pohyb.poza(figurka, CFrame.new(0, (skok + vyskok) * vyska, 0) * CFrame.Angles(0, otoceni, 0), p)
				else
					model:PivotTo(CFrame.new(0, skok * vyska, 0) * CFrame.Angles(0, uhel, 0))
				end
			end
		end,
	}
end

return Obrazky
