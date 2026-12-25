--!strict
-- Co hrac po promene vidi vedle mazlicka (client/Evoluce ve filmu, client/OknoKrmeni na jevisti): podoby
-- predtim a potom ve spravnem pomeru velikosti a velke jmeno faze v barve zivlu (docs/Nas styl UI).
-- Karta se nehybe sama a zmizi s Destroy().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local EvoluceKostky = require(script.Parent.EvoluceKostky)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local EvoluceKarta = {}

local VYSOKY = 3.2 -- nova podoba v nahledu (studu)
local POLE = 24

-- Tmava karta nad obrazem. ZIndex u kazdeho prvku zvlast: vrstva filmu radi globalne.
local function podklad(rodic: GuiObject, jmeno: string, x: number, y: number, w: number, h: number): Frame
	local f = Styl.ram(rodic, jmeno, x, y, w, h, Styl.PANEL, 10)
	Styl.podlozka(f)
	f.ZIndex = 5
	Styl.nastred(f)
	return f
end

-- Karta s obema podobami. pomer = vyska predtim / vyska potom, zmerena na modelech
function EvoluceKarta.podoby(rodic: GuiObject, x: number, y: number, w: number, h: number, druh: Druhy.Druh, fazePred: number, faze: number, pomer: number): Frame
	local karta = podklad(rodic, "Growth", x, y, w, h)
	local plocha = Styl.ram(karta, "Shapes", 6, 6, w - 12, h - 34)
	plocha.ZIndex = 5
	local pohled, kamera = Scenka.pohled(plocha, POLE)
	pohled.ZIndex = 6
	local maly = Scenka.tvor(pohled, druh.id, fazePred, VYSOKY * math.clamp(pomer, 0.2, 1))
	local velky = Scenka.tvor(pohled, druh.id, faze, VYSOKY)
	if maly and velky then
		-- Kladne X je v nahledu vlevo: vlevo predtim, vpravo potom
		local mezera = 0.35
		local sirka = 2 * maly.polomer + mezera + 2 * velky.polomer
		Scenka.hrej(maly, CFrame.new(sirka / 2 - maly.polomer, 0, 0) * CFrame.Angles(0, -0.5, 0), {})
		Scenka.hrej(velky, CFrame.new(-sirka / 2 + velky.polomer, 0, 0) * CFrame.Angles(0, 0.5, 0), {})
		local obraz = math.max(VYSOKY * 1.12, sirka * 1.02 * (h - 34) / (w - 12))
		local dal = obraz / (2 * math.tan(math.rad(POLE / 2))) + velky.polomer
		kamera.CFrame = CFrame.lookAt(Vector3.new(0, obraz / 2 - 0.1, -dal), Vector3.new(0, obraz / 2 - 0.1, 0))
	end
	local function popis(jmeno: string, text: string, px: number, sirka: number, barva: Color3)
		local t = Styl.text(karta, jmeno, px, h - 26, sirka, 20, 15, barva)
		t.ZIndex = 7
		t.Text = text
	end
	local pul = (w - 32) / 2
	popis("Before", Texty.KRMENI.predtim, 6, pul, Styl.TLUMENA)
	popis("Arrow", "→", w / 2 - 10, 20, Styl.TLUMENA)
	popis("After", Texty.KRMENI.ted, w - 6 - pul, pul, Styl.TEXT)
	Styl.poskocit(karta, 0.3)
	return karta
end

-- Odhaleni na jevisti okna W x H: obe podoby v levem hornim rohu, jmeno faze dole. Stred patri mazlickovi,
-- rust vlastnosti ukazuje pravy sloupec okna.
function EvoluceKarta.odhaleni(rodic: GuiObject, W: number, H: number, druh: Druhy.Druh, fazePred: number, faze: number, pomer: number, pod: string): Frame
	local paleta = EvoluceKostky.PALETA[druh.elementy[1]]
	local cele = Styl.ram(rodic, "Evolved", 0, 0, W, H)
	cele.ZIndex = 6
	EvoluceKarta.podoby(cele, 12, 12, 136, 116, druh, fazePred, faze, pomer)

	local sirka = 220
	local vyska = if pod == "" then 48 else 70
	local cedule = podklad(cele, "PhaseName", (W - sirka) / 2, H - vyska - 12, sirka, vyska)
	local jmeno = Styl.text(cedule, "Phase", 12, 6, sirka - 24, 36, 32, paleta.svetla)
	jmeno.ZIndex = 8
	jmeno.Text = (Texty.FAZE[faze] or "") .. "!"
	if pod ~= "" then
		local t = Styl.text(cedule, "Below", 12, 43, sirka - 24, 20, 16)
		t.ZIndex = 8
		t.Text = pod
	end
	Styl.poskocit(cedule, 0.2)
	return cele
end

return EvoluceKarta
