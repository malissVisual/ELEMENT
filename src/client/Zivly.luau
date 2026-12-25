--!strict
-- Obrazky zivlu: pozadi karet mazlicku a 3D scenek, uvodni obrazovka. Okna sama jsou klidna (docs/Nas styl UI),
-- zlaty ram a medailony z 24. 12. uz se nepouzivaji. Zdroje jsou v art/ui-zivly.
local ContentProvider = game:GetService("ContentProvider")

local Zivly = {}

local DILY = "rbxassetid://95711851372714"
local KARTY = "rbxassetid://94928520355632"
local POZADI: { [string]: string } = {
	Ohen = "rbxassetid://137544330659051",
	Voda = "rbxassetid://118867880898042",
	Zeme = "rbxassetid://75807595539672",
	Vzduch = "rbxassetid://111088469222905",
}
Zivly.UVOD_LEVY = "rbxassetid://108317826152858"
Zivly.UVOD_PRAVY = "rbxassetid://84160166463185"
Zivly.UVOD_PETI = "rbxassetid://137061106324774" -- nahore logo, pod nim 2 x 2 mazlicci

type Vyrez = { x: number, y: number, w: number, h: number, roh: number }
local VYREZY: { [string]: Vyrez } = {
	mena = { x = 0, y = 520, w = 384, h = 128, roh = 62 },
}
local KDE_KARTA = { Ohen = Vector2.new(0, 0), Voda = Vector2.new(512, 0), Zeme = Vector2.new(0, 512), Vzduch = Vector2.new(512, 512) } :: { [string]: Vector2 }
-- Temna barva pod kartou: podle ni si text na karte vybere bilou (Styl.citelny)
local TEMNA = { Ohen = Color3.fromHex("4A1A12"), Voda = Color3.fromHex("123A6B"), Zeme = Color3.fromHex("1F4220"), Vzduch = Color3.fromHex("23508C") } :: { [string]: Color3 }

local function obrazek(rodic: GuiObject, jmeno: string, zdroj: string, presah: number, vrstva: number): ImageLabel
	local o = Instance.new("ImageLabel")
	o.Name = jmeno
	o.BackgroundTransparency = 1
	o.Active = false
	o.Position = UDim2.fromOffset(-presah, -presah)
	o.Size = UDim2.new(1, 2 * presah, 1, 2 * presah)
	o.Image = zdroj
	o.ZIndex = vrstva
	o.Parent = rodic
	return o
end

-- Natahovaci dil. meritko = kolik bodu navrhu ma bod obrazku, presah = o kolik precniva pres prvek.
function Zivly.dil(rodic: GuiObject, druh: string, meritko: number, presah: number, vrstva: number): ImageLabel
	local v = VYREZY[druh]
	local o = obrazek(rodic, "Skin", DILY, presah, vrstva)
	o.ImageRectOffset = Vector2.new(v.x, v.y)
	o.ImageRectSize = Vector2.new(v.w, v.h)
	o.ScaleType = Enum.ScaleType.Slice
	o.SliceCenter = Rect.new(v.roh, v.roh, v.w - v.roh, v.h - v.roh)
	o.SliceScale = meritko
	return o
end

local function zaoblit(o: Instance, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = o
end

-- Siroke pozadi (okno, jeviste). zatemneni 0 az 1.
function Zivly.pozadi(rodic: GuiObject, zivel: string, polomer: number, zatemneni: number, vrstva: number): ImageLabel
	local o = obrazek(rodic, "ElementArt", POZADI[zivel] or POZADI.Voda, 0, vrstva)
	o.ScaleType = Enum.ScaleType.Crop
	o.ImageColor3 = Color3.new(1, 1, 1):Lerp(Color3.new(0.05, 0.06, 0.12), zatemneni)
	zaoblit(o, math.min(polomer, 10))
	return o
end

function Zivly.nastavPozadi(o: ImageLabel, zivel: string)
	o.Image = POZADI[zivel] or POZADI.Voda
end

-- Jeviste 3D scenky: siroky obrazek zivlu misto prazdne oblohy. Opakovane volani jen vymeni zivel a zatemneni.
-- Pismena primo na nem maji obrys (atribut NaObrazku, viz Styl).
function Zivly.jeviste(prvek: GuiObject, zivel: string, polomer: number, zatemneni: number?): ImageLabel
	local stare = prvek:FindFirstChild("ElementArt")
	local o = if stare and stare:IsA("ImageLabel") then stare else Zivly.pozadi(prvek, zivel, polomer, 0, 0)
	prvek.BackgroundColor3 = TEMNA[zivel] or TEMNA.Voda
	prvek.BackgroundTransparency = 0
	prvek:SetAttribute("NaObrazku", true)
	Zivly.nastavPozadi(o, zivel)
	o.ImageColor3 = Color3.new(1, 1, 1):Lerp(Color3.new(0.05, 0.06, 0.12), zatemneni or 0)
	return o
end

-- Karta v barve zivlu: obrazek, dole ztmaveny pod jmeno, bez ramecku (vybranou kartu oznaci Styl.obtah). Opakovane volani jen vymeni zivel.
function Zivly.karta(prvek: GuiObject, zivel: string, polomer: number): ImageLabel
	local prechod = prvek:FindFirstChild("Sky")
	if prechod then
		prechod:Destroy() -- Scenka.prechod by obrazek obarvil
	end
	prvek.BackgroundColor3 = TEMNA[zivel] or TEMNA.Voda
	local stary = prvek:FindFirstChild("ElementArt")
	local o: ImageLabel
	if stary and stary:IsA("ImageLabel") then
		o = stary
	else
		o = obrazek(prvek, "ElementArt", KARTY, 0, 0)
		o.ImageRectSize = Vector2.new(512, 512)
		o.ScaleType = Enum.ScaleType.Crop
		zaoblit(o, math.min(polomer, 10))
		local stin = Instance.new("UIGradient")
		stin.Rotation = 90
		stin.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.6, Color3.new(0.92, 0.92, 0.92)),
			ColorSequenceKeypoint.new(1, Color3.new(0.3, 0.3, 0.38)),
		})
		stin.Parent = o
	end
	o.ImageRectOffset = KDE_KARTA[zivel] or KDE_KARTA.Voda
	o.Visible = true
	return o
end

-- Karta bez obsahu: jen jedna barva
function Zivly.prazdna(prvek: GuiObject, barva: Color3)
	prvek.BackgroundColor3 = barva
	local obrazek = prvek:FindFirstChild("ElementArt")
	if obrazek and obrazek:IsA("ImageLabel") then
		obrazek.Visible = false
	end
end

-- Nacte obrazky dopredu, aby okna pri prvnim otevreni neblikla prazdna. Vola client/Uvod.
function Zivly.nacist()
	local vsechny = { DILY, KARTY }
	for _, zdroj in POZADI do
		table.insert(vsechny, zdroj)
	end
	local prvky: { Instance } = {}
	for i, zdroj in vsechny do
		local o = Instance.new("ImageLabel")
		o.Image = zdroj
		prvky[i] = o
	end
	ContentProvider:PreloadAsync(prvky)
end

return Zivly
