--!strict
-- Spolecne veci hlavni obrazovky v novem vzhledu (navrh art/navrh-ui/n_hud.png, 1600 x 900): barvy, meritko,
-- ikona, ktera umi nadskocit, a cerveny odznak. Desky a tlacitka jsou v client/Desky.
local Desky = require(script.Parent.Desky)
local Pruzina = require(script.Parent.Pruzina)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local HudDesky = {}

local hex = Color3.fromHex
HudDesky.OBRYS = hex("101A33")
HudDesky.TMAVA = hex("24406F") -- meny a seznam ukolu
HudDesky.ZELENA = hex("2F8F46")
HudDesky.FIALOVA = hex("7C52D6")
HudDesky.ORANZOVA = hex("E2571F")
HudDesky.RUZOVA = hex("D95591")
HudDesky.MODRA = hex("2596E8")
HudDesky.TYRKYS = hex("1FA39A")

HudDesky.OKRAJ = 30 -- bodu navrhu od kraje obrazovky
HudDesky.NAHORE = 26

-- Kolik px ma bod navrhu. Obrazovka uz je bez horni listy Robloxu, proto 848 misto 900.
-- Na telefonu je HUD o neco vetsi, nez by vyslo, at jdou texty precist.
function HudDesky.meritko(v: Vector2): number
	return math.clamp(math.min(v.X / 1600, v.Y / 848), 0.5, 1.8)
end

-- Zavola f hned a pak pri kazde zmene velikosti obrazovky
function HudDesky.sleduj(gui: ScreenGui, f: (v: Vector2, m: number) -> ())
	local function zmerit()
		local v = gui.AbsoluteSize
		if v.X >= 1 and v.Y >= 1 then
			f(v, HudDesky.meritko(v))
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(zmerit)
	zmerit()
end

function HudDesky.platno(rodic: Instance, jmeno: string, w: number, h: number): Desky.Platno
	local p = Desky.platno(rodic, jmeno, w, h)
	Desky.obarvitObrysy(p, HudDesky.OBRYS)
	return p
end

-- Zvuky tlacitka mimo vrstvu Hud (tu obsluhuje Controllers/Zvuky sam). klik = hrat i cvaknuti pri pusteni.
function HudDesky.zvuk(d: Desky.Deska, klik: boolean)
	local plocha = d.hit
	if plocha then
		plocha.MouseButton1Down:Connect(function()
			Zvuky.hrat("stisk")
		end)
		plocha.MouseEnter:Connect(Zvuky.najeti)
		if klik then
			plocha.Activated:Connect(function()
				Zvuky.hrat("klik")
			end)
		end
	end
end

-- Tlacitko, ktere zmizelo pod mysi nebo prstem, se o pusteni nedozvi: pri navratu zacina v klidu
function HudDesky.uklidnit(d: Desky.Deska)
	if d.nad or d.dole then
		d.nad, d.dole = false, false
		d.srovnat()
		d.tlak.k(0, 38, 0.42)
	end
end

-- Ikona, ktera pod mysi povyskoci a umi nadskocit
export type Ikona = { f: Frame, nad: (ano: boolean) -> (), skok: () -> () }

function HudDesky.ikona(rodic: GuiObject, klic: string, x: number, y: number, velikost: number): Ikona
	local f = Desky.ikona(rodic, klic, x, y, velikost)
	local p = Pruzina.nova(0, function(h: number)
		Desky.dat(f, x, y - velikost * 0.1 * h, velikost, velikost)
	end)
	return {
		f = f,
		nad = function(ano: boolean)
			p.k(if ano then 1 else 0, 26, 0.35)
		end,
		skok = function()
			p.k(p.cil, 26, 0.35)
			p.strc(55)
		end,
	}
end

-- Cerveny odznak s poctem nebo vykricnikem. vpravo = kde konci, siri se doleva. nil ho schova.
export type Odznak = { t: Frame, ukaz: (popis: string?, barva: Color3?) -> (), skok: () -> () }

function HudDesky.odznak(p: Desky.Platno, rodic: Instance, jmeno: string, vpravo: number, y: number): Odznak
	local H = 38
	local w = H
	local d = Desky.deska(p, rodic, jmeno, vpravo - w, y, w, H, Desky.CERVENA, 8, 4)
	d.t.ZIndex = 8
	d.t.Visible = false
	local t = Desky.napis(p, d.lic, "Count", 3, 0, w - 6, H, 26)
	local pruzina = Pruzina.nova(0, function(h: number)
		Desky.dat(d.t, vpravo - w, y - 12 * h, w, H)
	end)
	local function skok()
		pruzina.k(0, 26, 0.35)
		pruzina.strc(60)
	end
	local ukazuje: string? = nil
	return {
		t = d.t,
		skok = skok,
		ukaz = function(popis: string?, barva: Color3?)
			Desky.podoba(d, barva or Desky.CERVENA)
			if popis == ukazuje then
				return
			end
			ukazuje = popis
			d.t.Visible = popis ~= nil
			if popis then
				w = 22 + 16 * #popis
				Desky.velikost(d, vpravo - w, y, w, H)
				Desky.dat(t, 3, 26 * 0.06, w - 6, H)
				t.Text = popis
				skok()
			end
		end,
	}
end

return HudDesky
