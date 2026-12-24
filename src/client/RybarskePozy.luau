--!strict
-- Pohyby rybare (Controllers/Rybareni): sedi na okraji mola s nohama nad vodou a drzi prut. Klouby nastavuje
-- client/PozaPostavy, tady jsou jen uhly. Vraci pozu a jak ma prut stat.
local PozaPostavy = require(script.Parent.PozaPostavy)

local RybarskePozy = {}

export type Faze = "hod" | "ceka" | "zaber" | "tah" | "ulovek"

local rad = math.rad

local function uhly(x: number, y: number?, z: number?): CFrame
	return CFrame.Angles(0, rad(y or 0), 0) * CFrame.Angles(rad(x), 0, 0) * CFrame.Angles(0, 0, rad(z or 0))
end

local function mezi(a: number, b: number, u: number): number
	return a + (b - a) * math.clamp(u, 0, 1)
end

-- u = cast faze: u hodu 0 az 1 do dopadu, u ulovku sekundy, u ostatnich nezalezi. skub = 0 az 1 (trhnuti prutem).
-- Vraci pozu, zdvih prutu a jeho ohyb v radianech.
function RybarskePozy.poza(postava: Model, faze: Faze, t: number, u: number, skub: number): (PozaPostavy.Poza, number, number)
	local p = PozaPostavy.poza(postava, "sedi", t, 0)
	-- Nohy pres okraj, stridave se komihaji
	p.pNoha, p.lNoha = uhly(80, -6), uhly(80, 6)
	p.pKoleno, p.lKoleno = uhly(-76 + 9 * math.sin(t * 1.9)), uhly(-76 - 9 * math.sin(t * 1.9))
	local paze, zdvih, ohyb, trup = 42, 34 + 1.5 * math.sin(t * 1.3), 8, 0
	if faze == "hod" then
		-- Naprah pres rameno, svih dopredu a zpatky do klidu
		if u < 0.4 then
			local k = u / 0.4
			paze, zdvih, trup = mezi(42, 118, k), mezi(34, 125, k), mezi(0, 8, k)
		else
			local k = (u - 0.4) / 0.2
			paze, zdvih, trup = mezi(118, 58, k), mezi(125, 18, k), mezi(8, -8, k)
			ohyb = 26 * math.sin(math.pi * math.clamp(k, 0, 1))
			if u > 0.6 then
				local z = (u - 0.6) / 0.4
				paze, zdvih, trup = mezi(58, 42, z), mezi(18, 34, z), mezi(-8, 0, z)
			end
		end
	elseif faze == "zaber" then
		paze, zdvih, ohyb, trup = 46, 24 + 5 * math.sin(t * 31), 34, -5
	elseif faze == "tah" then
		paze, zdvih, ohyb, trup = 66 + 5 * math.sin(t * 9), 62 + 5 * math.sin(t * 9), 46 + 8 * math.sin(t * 17), 9
	elseif faze == "ulovek" then
		-- Obe ruce natazene, na nich lezi ryba
		local k = math.clamp(u / 0.7, 0, 1)
		paze = mezi(60, 84, k)
		p.pas = uhly(mezi(6, -3, k))
		p.krk = uhly(4 * math.sin(t * 6))
		p.pPaze, p.lPaze, p.pLoket, p.lLoket = uhly(paze, 12), uhly(paze, -12), uhly(16), uhly(16)
		return p, rad(10), 0
	end
	zdvih += 26 * skub
	trup += 7 * skub
	p.pas = uhly(trup)
	p.krk = uhly(-trup * 0.5 - 3, 5 * math.sin(t * 0.7))
	p.pPaze, p.pLoket = uhly(paze, 10), uhly(30)
	p.lPaze, p.lLoket = uhly(paze - 4, -30), uhly(44)
	return p, rad(zdvih), rad(ohyb)
end

return RybarskePozy
