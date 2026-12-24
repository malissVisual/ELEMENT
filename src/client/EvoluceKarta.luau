--!strict
-- Co hrac po promene vidi vedle mazlicka (client/Evoluce ve filmu, client/OknoKrmeni na jevisti): podoby
-- predtim a potom ve spravnem pomeru velikosti a velke jmeno faze na kostkove ceduli.
-- Barvy podle zivlu, podklad tmavy (docs/Nas styl UI). Karta se nehybe sama a zmizi s Destroy().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local EvoluceKostky = require(script.Parent.EvoluceKostky)
local Obrazky = require(script.Parent.Obrazky)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local EvoluceKarta = {}

local VYSOKY = 3.2 -- nova podoba v nahledu (studu)
local POLE = 24

-- Tmava karta s barevnym obrysem. ZIndex u kazdeho prvku zvlast: vrstva filmu radi globalne.
local function podklad(rodic: GuiObject, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3): Frame
	local f = Styl.ram(rodic, jmeno, x, y, w, h, Styl.PANEL, 12)
	f.BackgroundTransparency = 0.12
	f.ZIndex = 5
	Styl.obtah(f, barva:Lerp(Styl.PANEL, 0.3), 2.5)
	Styl.nastred(f)
	return f
end

-- Karta s obema podobami. pomer = vyska predtim / vyska potom, zmerena na modelech
function EvoluceKarta.podoby(rodic: GuiObject, x: number, y: number, w: number, h: number, druh: Druhy.Druh, fazePred: number, faze: number, pomer: number): Frame
	local paleta = EvoluceKostky.PALETA[druh.elementy[1]]
	local karta = podklad(rodic, "Growth", x, y, w, h, paleta.hlavni)
	local plocha = Styl.ram(karta, "Shapes", 5, 5, w - 10, h - 32)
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
		local obraz = math.max(VYSOKY * 1.12, sirka * 1.02 * (h - 32) / (w - 10))
		local dal = obraz / (2 * math.tan(math.rad(POLE / 2))) + velky.polomer
		kamera.CFrame = CFrame.lookAt(Vector3.new(0, obraz / 2 - 0.1, -dal), Vector3.new(0, obraz / 2 - 0.1, 0))
	end
	local function popis(jmeno: string, text: string, px: number, sirka: number, barva: Color3)
		local t = Styl.text(karta, jmeno, px, h - 26, sirka, 20, 15, barva)
		t.ZIndex = 7
		t.Text = text
		Styl.obrys(t, 1.5)
	end
	local pul = (w - 26) / 2
	popis("Before", Texty.FAZE[fazePred] or "", 4, pul, Styl.TLUMENA)
	popis("Arrow", "→", w / 2 - 9, 18, Styl.KREM)
	popis("After", Texty.FAZE[faze] or "", w - 4 - pul, pul, paleta.svetla)
	Styl.poskocit(karta, 0.3)
	return karta
end

-- Odhaleni na jevisti okna W x H: obe podoby v levem hornim rohu, jmeno faze dole. Stred patri mazlickovi,
-- rust vlastnosti ukazuje pravy sloupec okna.
function EvoluceKarta.odhaleni(rodic: GuiObject, W: number, H: number, druh: Druhy.Druh, fazePred: number, faze: number, pomer: number, pod: string): Frame
	local paleta = EvoluceKostky.PALETA[druh.elementy[1]]
	local cele = Styl.ram(rodic, "Evolved", 0, 0, W, H)
	cele.ZIndex = 6
	EvoluceKarta.podoby(cele, 8, 8, 112, 104, druh, fazePred, faze, pomer)

	-- Cedule jako nadpis okna, jen v barve zivlu
	local barva = paleta.hlavni:Lerp(Styl.INK, 0.22)
	local sirka = 190
	local vyska = if pod == "" then 38 else 52
	local cedule = Styl.ram(cele, "PhaseName", (W - sirka) / 2, H - vyska - 4, sirka, vyska, barva, 12)
	cedule.Rotation = -1.5
	cedule.ZIndex = 7
	Styl.nastred(cedule)
	Styl.vystupky(cedule, barva, sirka, 6)
	Styl.plastika(cedule, vyska, 6)
	Styl.obtah(cedule, Styl.INK, 3)
	local jmeno = Styl.text(cedule, "Phase", 8, 0, sirka - 16, 34, 30)
	jmeno.ZIndex = 8
	Styl.obrys(jmeno, 3)
	jmeno.Text = string.upper(Texty.FAZE[faze] or "") .. "!"
	if pod ~= "" then
		local t = Styl.text(cedule, "Below", 8, 31, sirka - 16, 18, 15)
		t.ZIndex = 8
		Styl.obrys(t, 1.6)
		t.Text = pod
	end
	Styl.poskocit(cedule, 0.2)
	return cele
end

return EvoluceKarta
