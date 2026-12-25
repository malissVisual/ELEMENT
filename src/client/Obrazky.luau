--!strict
-- Hladke ikony a staticke portrety ze stejnych dilu jako na ostrove.
local Shared = game:GetService("ReplicatedStorage").Shared
local StudsPets = require(Shared.StudsPets)
local Pohyb = require(script.Parent.PohybMazlicka)
local Davky = require(script.Parent.Davky)
local Druhy = require(Shared.Druhy)
local Studs = require(Shared.Studs)
local Vajicko = require(Shared.Vajicko)
local IkonyAtlas = require(script.Parent.IkonyAtlas)

local OBRYS = Color3.fromHex("061A3A") -- Styl.OKRAJ (Styl tenhle soubor sam nacita)

local Obrazky = {}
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

-- Vlozi do ramecku hladkou ikonu z atlasu (client/IkonyAtlas). Barvu lze dat jen bilym znakum (krizek, sipky).
function Obrazky.nastav(f: Frame, klic: string, barva: Color3?)
	local bila = IkonyAtlas.BILE[klic] == true
	local stary = f:FindFirstChild("Obrazek")
	if f:GetAttribute("Icon") == klic then
		if bila and barva and stary and stary:IsA("ImageLabel") then
			stary.ImageColor3 = barva
		end
		return
	end
	f:ClearAllChildren()
	f:SetAttribute("Icon", klic)
	local pole = (IkonyAtlas.POLE[klic] or IkonyAtlas.POLE.Zamek) - 1
	local strana = IkonyAtlas.STRANA
	local obrazek = Instance.new("ImageLabel")
	obrazek.Name = "Obrazek"
	obrazek.BackgroundTransparency = 1
	obrazek.Size = UDim2.fromScale(1, 1)
	obrazek.ZIndex = f.ZIndex
	obrazek.Image = IkonyAtlas.OBRAZEK
	obrazek.ImageRectOffset = Vector2.new(pole % IkonyAtlas.SLOUPCU, pole // IkonyAtlas.SLOUPCU) * strana
	obrazek.ImageRectSize = Vector2.new(strana, strana)
	obrazek.ScaleType = Enum.ScaleType.Fit
	if bila and barva then
		obrazek.ImageColor3 = barva
	end
	obrazek.Parent = f
end

-- Bily znak (sipka, krizek) ma porad barvu textu vedle sebe
function Obrazky.podleTextu(znak: Frame, napis: TextLabel)
	local function obarvit()
		local ted = znak:GetAttribute("Icon")
		if typeof(ted) == "string" then
			Obrazky.nastav(znak, ted, napis.TextColor3)
		end
	end
	napis:GetPropertyChangedSignal("TextColor3"):Connect(obarvit)
	znak:GetAttributeChangedSignal("Icon"):Connect(obarvit)
	obarvit()
end

function Obrazky.ikona(rodic: GuiObject, klic: string, pozice: UDim2, velikost: number): Frame
	local f = Obrazky.misto(rodic, pozice, velikost)
	Obrazky.nastav(f, klic)
	return f
end

function Obrazky.limit(t: TextLabel | TextButton, velikost: number): UITextSizeConstraint
	t.TextScaled = true
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = velikost
	limit.Parent = t
	return limit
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
-- Tmavy obrys kolem modelu v ViewportFrame jako u ikon: za modelem stoji jeho o kousek vetsi tmava kopie. Kopie je
-- zvetsena od kamery (oko), takze presne lezi za nim. Model se pak smi jen malo naklanet.
function Obrazky.obrys(model: Model, oko: Vector3, sila: number)
	local dily: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 0.9 then
			table.insert(dily, d)
		end
	end
	local stred, rozmery = model:GetBoundingBox()
	local dalka = (stred.Position - oko).Magnitude
	local k = (dalka + rozmery.Magnitude) / dalka
	local tma = Instance.new("Model")
	tma.Name = "Outline"
	for _, d in dily do
		local c = d:Clone()
		for _, dite in c:GetChildren() do
			if not dite:IsA("DataModelMesh") then
				dite:Destroy()
			end
		end
		if c:IsA("MeshPart") then
			c.TextureID = ""
		end
		c.Anchored = true
		c.Material = Enum.Material.SmoothPlastic
		c.TopSurface, c.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		c.Color = OBRYS
		c.Transparency = 0
		c.Size = (d.Size + Vector3.one * 2 * sila) * k
		c.CFrame = CFrame.new(oko + (d.Position - oko) * k) * d.CFrame.Rotation
		c.Parent = tma
	end
	tma.Parent = model
end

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
	vzdalenost *= 1.05 -- misto na obrys
	kamera.CFrame = CFrame.lookAt(stred.Position + smer * vzdalenost, stred.Position)
	kamera.Parent = pohled
	pohled.CurrentCamera = kamera
	Obrazky.obrys(model, kamera.CFrame.Position, vzdalenost * 0.006)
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
