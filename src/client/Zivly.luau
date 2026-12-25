--!strict
-- Obrazky zivlu: pozadi karet mazlicku a 3D scenek, uvodni obrazovka. Okna sama jsou klidna (docs/Nas styl UI),
-- zlaty ram a medailony z 24. 12. uz se nepouzivaji. Zdroje jsou v art/ui-zivly.
local Zivly = {}

Zivly.UVOD_LEVY = "rbxassetid://108317826152858"
Zivly.UVOD_PRAVY = "rbxassetid://84160166463185"
Zivly.UVOD_PETI = "rbxassetid://137061106324774" -- nahore logo, pod nim 2 x 2 mazlicci

local function zaoblit(o: Instance, polomer: number)
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0, polomer)
	roh.Parent = o
end

local PLNA = { Ohen = Color3.fromHex("E2571F"), Voda = Color3.fromHex("2596E8"), Zeme = Color3.fromHex("4FA634"), Vzduch = Color3.fromHex("8CC4F0") } :: { [string]: Color3 }

-- Jeviste 3D scenky: plna barva zivlu a dole tmavsi zem, jako v oknech My Pets a Battle. Opakovane volani jen
-- vymeni zivel a zatemneni (0 az 1). Pismena primo na nem maji obrys (atribut NaObrazku, viz Styl).
function Zivly.jeviste(prvek: GuiObject, zivel: string, polomer: number, zatemneni: number?): Frame
	local barva = (PLNA[zivel] or PLNA.Voda):Lerp(Color3.fromHex("061A3A"), zatemneni or 0)
	local stara = prvek:FindFirstChild("StageFloor")
	local zem: Frame
	if stara and stara:IsA("Frame") then
		zem = stara
	else
		zem = Instance.new("Frame")
		zem.Name = "StageFloor"
		zem.BorderSizePixel = 0
		zem.Position = UDim2.fromScale(0, 0.64)
		zem.Size = UDim2.fromScale(1, 0.36)
		zem.ZIndex = 0
		zaoblit(zem, math.min(polomer, 5))
		zem.Parent = prvek
	end
	prvek.BackgroundColor3 = barva
	prvek.BackgroundTransparency = 0
	prvek:SetAttribute("NaObrazku", true)
	zem.BackgroundColor3 = barva:Lerp(Color3.new(0, 0, 0), 0.2)
	return zem
end

-- Karta v barve zivlu: jedna plna barva (Desky.DLAZDICE_ZIVLU). Opakovane volani jen vymeni zivel.
function Zivly.karta(prvek: GuiObject, zivel: string, _polomer: number)
	prvek.BackgroundColor3 = PLNA[zivel] or PLNA.Voda
end

-- Karta bez obsahu: jen jedna barva
function Zivly.prazdna(prvek: GuiObject, barva: Color3)
	prvek.BackgroundColor3 = barva
end

return Zivly
