--!strict
-- Stromy, kere a kameny z drobnych kostek (autor 24. 12.: "vice realisticke, studs, drobnejsi pixely").
-- Vystupky Robloxu maji pevnou velikost, jemnejsi vzhled proto delaji mensi kostky v nekolika odstinech: koruna je
-- zakulacene jadro oblepene trsy listi (dole ve stinu, nahore na slunci), kamen ma lomene hrany, svetly vrsek
-- a odlomky u paty. Vsechno se pocita ze semene, takze stejne misto vypada pokazde stejne.
-- Dily dela volajici (poloz): on vi, jestli maji kolizi, stin a jak se jmenuji. Pouziva Svet, Krajina, Prekazky, Porost.
-- Ker, trava a kapradi berou nakonec nepovinny podil (Kvalita.podil: 0,3 az 1, nil = 1): slabsi zarizeni dostane
-- mene a sirsich dilu na stejnem miste. Pod Zelen.HRUBE je z nich jen par velkych kostek.
local Zelen = {}

export type Poloz = (jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3) -> ()
export type Odstiny = { stin: Color3, zaklad: Color3, svetla: Color3, slunce: Color3 }

local BILA, CERNA = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local A = CFrame.Angles
local ZLATY_UHEL = math.pi * (3 - math.sqrt(5))

Zelen.HRUBE = 0.7

function Zelen.odstiny(tmava: Color3, svetla: Color3): Odstiny
	return { stin = tmava:Lerp(CERNA, 0.2), zaklad = tmava, svetla = svetla, slunce = svetla:Lerp(BILA, 0.2) }
end

local function pul(h: number): number
	return math.round(h * 2) / 2
end

-- Trsy listi. Rozmery jsou cele study, at na kazdem sedi cely vystupek.
local TRSY = { Vector3.new(2, 1, 2), Vector3.new(1, 1, 2), Vector3.new(2, 1, 1), Vector3.new(1, 2, 1), Vector3.new(1, 1, 1), Vector3.new(2, 1, 1) }

-- Jeden zakulaceny lalok listi. m = stred, r = polomery, trsu = kolik trsu na povrchu (dilu je o dva vic).
-- Jadro je mensi nez obrys, at jsou trsy videt jednotlive.
function Zelen.koruna(poloz: Poloz, jmeno: string, m: CFrame, r: Vector3, o: Odstiny, nahoda: Random, trsu: number)
	poloz(jmeno, m, Vector3.new(r.X * 1.25, r.Y * 1.5, r.Z * 1.25), o.zaklad)
	poloz(jmeno, m * CFrame.new(0, -r.Y * 0.1, 0) * A(0, math.pi / 4, 0), Vector3.new(r.X * 1.35, r.Y * 0.95, r.Z * 1.35), o.stin)
	local otoceni = nahoda:NextNumber(0, 6)
	for i = 1, trsu do
		local v = 0.95 - (i - 0.5) / trsu * 1.6 -- odshora dolu
		local okruh = math.sqrt(math.max(0, 1 - v * v))
		local uhel = otoceni + i * ZLATY_UHEL
		local kde = Vector3.new(pul(math.cos(uhel) * okruh * r.X * 0.9), pul(v * r.Y * 0.9), pul(math.sin(uhel) * okruh * r.Z * 0.9))
		local los = nahoda:NextNumber()
		local barva = if v > 0.45 then (if los < 0.6 then o.slunce else o.svetla)
			elseif v > -0.15 then (if los < 0.5 then o.svetla elseif los < 0.8 then o.zaklad else o.slunce)
			else (if los < 0.55 then o.stin else o.zaklad)
		poloz(jmeno, m * CFrame.new(kde), TRSY[nahoda:NextInteger(1, #TRSY)], barva)
	end
end

-- Cela koruna listnateho stromu: velky lalok a tri mensi kolem v ruzne vysce. y = vrsek kmene, r = polomer koruny.
function Zelen.listnaty(poloz: Poloz, jmeno: string, m: CFrame, y: number, r: number, o: Odstiny, nahoda: Random)
	local otoceni = nahoda:NextNumber(0, 6)
	Zelen.koruna(poloz, jmeno, m * CFrame.new(0, y + r * 0.72, 0), Vector3.new(r * 0.84, r * 0.72, r * 0.84), o, nahoda, 15)
	for i = 0, 2 do
		local maly = r * nahoda:NextNumber(0.48, 0.6)
		Zelen.koruna(poloz, jmeno, m * A(0, otoceni + i * 2.09, 0) * CFrame.new(0, y + r * (0.08 + i * 0.2), -r * 0.68), Vector3.new(maly, maly * 0.8, maly), o, nahoda, 8)
	end
end

-- Kmen s koreny a vetvi. m = misto na zemi, h = vyska, w = tloustka. Hlavni dil si stavi volajici, tady je jen kura.
function Zelen.kmen(poloz: Poloz, m: CFrame, h: number, w: number, barva: Color3, nahoda: Random)
	local tmava, svetla = barva:Lerp(CERNA, 0.2), barva:Lerp(BILA, 0.12)
	local otoceni = nahoda:NextNumber(0, 1.5)
	for i = 0, 3 do
		local kor = m * A(0, otoceni + i * math.pi / 2 + nahoda:NextNumber(-0.3, 0.3), 0)
		local delka = nahoda:NextNumber(1, 1.7)
		poloz("Root", kor * CFrame.new(0, 0.35, -w / 2 - delka * 0.3) * A(-0.3, 0, 0), Vector3.new(0.8, 0.8, delka), if i % 2 == 0 then tmava else barva)
	end
	-- Pruhy kury a suk
	poloz("Bark", m * CFrame.new(w * 0.22, h * 0.42, -w / 2), Vector3.new(0.5, h * 0.5, 0.2), tmava)
	poloz("Bark", m * CFrame.new(-w / 2, h * 0.55, w * 0.15), Vector3.new(0.2, h * 0.4, 0.5), svetla)
	poloz("Branch", m * A(0, otoceni * 2, 0) * CFrame.new(w * 0.75, h * 0.74, 0) * A(0, 0, -0.8), Vector3.new(0.7, 2.4, 0.7), tmava)
end

-- Jehlican: patra se zuzuji, kazde ma ctyri splyvave vetve a svetle konce. y = spodek vetvi, r = polomer dole
function Zelen.jehlican(poloz: Poloz, jmeno: string, m: CFrame, y: number, r: number, pater: number, o: Odstiny, nahoda: Random)
	for i = 0, pater - 1 do
		local podil = 1 - i / pater
		local d = math.max(1, r * podil)
		local patro = m * CFrame.new(0, y + i * 1.7, 0) * A(0, i * 0.5 + nahoda:NextNumber(-0.15, 0.15), 0)
		poloz(jmeno, patro, Vector3.new(d * 1.45, 1.5, d * 1.45), if i % 2 == 0 then o.zaklad else o.stin)
		poloz(jmeno, patro * CFrame.new(0, -0.35, 0), Vector3.new(d * 2, 0.8, d * 0.75), if i % 2 == 0 then o.svetla else o.zaklad)
		poloz(jmeno, patro * CFrame.new(0, -0.45, 0), Vector3.new(d * 0.75, 0.8, d * 2), if i % 2 == 0 then o.svetla else o.zaklad)
	end
	poloz("Tip", m * CFrame.new(0, y + pater * 1.7 - 0.2, 0), Vector3.new(0.9, 1.6, 0.9), o.slunce)
end

-- Ker: vetsi a mensi lalok u zeme. s = polomer
function Zelen.ker(poloz: Poloz, jmeno: string, m: CFrame, s: number, o: Odstiny, nahoda: Random, trsu: number, podil: number?)
	local kolik = podil or 1
	if kolik < Zelen.HRUBE then
		poloz(jmeno, m * CFrame.new(0, s * 0.6, 0), Vector3.new(s * 1.7, s * 1.2, s * 1.7), o.zaklad)
		poloz(jmeno, m * CFrame.new(-s * 0.12, s * 1.45, 0), Vector3.new(s * 1.1, s * 0.5, s * 1.1), o.svetla)
		poloz(jmeno, m * A(0, nahoda:NextNumber(0, 6), 0) * CFrame.new(s * 0.95, s * 0.42, 0), Vector3.new(s * 0.9, s * 0.84, s * 0.9), o.stin)
		return
	end
	Zelen.koruna(poloz, jmeno, m * CFrame.new(-s * 0.12, s * 0.7, 0), Vector3.new(s, s * 0.85, s), o, nahoda, math.floor(trsu * kolik))
	Zelen.koruna(poloz, jmeno, m * A(0, nahoda:NextNumber(0, 6), 0) * CFrame.new(s * 0.72, s * 0.42, 0), Vector3.new(s * 0.62, s * 0.5, s * 0.62), o, nahoda, math.floor(3 * kolik))
end

-- Kamen: jadro stavi volajici (velikost v, stred m). Tady pribudou lomene hrany, svetly vrsek, trhlina a odlomky.
-- mech = barva mechu nebo nil
function Zelen.kamen(poloz: Poloz, m: CFrame, v: Vector3, barva: Color3, mech: Color3?, nahoda: Random)
	local tmava, svetla = barva:Lerp(CERNA, 0.2), barva:Lerp(BILA, 0.16)
	poloz("Stone", m * CFrame.new(0, -v.Y * 0.14, 0) * A(0, 0.5, 0), Vector3.new(v.X * 1.06, v.Y * 0.7, v.Z * 0.82), tmava)
	poloz("Stone", m * CFrame.new(v.X * 0.08, v.Y * 0.1, -v.Z * 0.06) * A(0.06, -0.35, 0.05), Vector3.new(v.X * 0.86, v.Y * 0.88, v.Z * 0.9), barva:Lerp(tmava, 0.4))
	poloz("Stone", m * CFrame.new(-v.X * 0.06, v.Y * 0.52, v.Z * 0.04) * A(0, 0.2, 0.04), Vector3.new(v.X * 0.72, v.Y * 0.18, v.Z * 0.72), svetla)
	poloz("Crack", m * CFrame.new(v.X * 0.12, v.Y * 0.06, -v.Z / 2 - 0.02) * A(0, 0, 0.35), Vector3.new(0.22, v.Y * 0.6, 0.16), tmava:Lerp(CERNA, 0.3))
	local otoceni = nahoda:NextNumber(0, 6)
	for i = 1, 3 do
		local k = nahoda:NextNumber(0.7, 1.3)
		local kde = m * CFrame.new(0, -v.Y / 2, 0) * A(0, otoceni + i * 2.1, 0) * CFrame.new(0, k * 0.32, -math.max(v.X, v.Z) * 0.62)
		poloz("Pebble", kde * A(0.15, i, 0.1), Vector3.new(k, k * 0.75, k * 0.85), if i == 1 then svetla elseif i == 2 then barva else tmava)
	end
	if mech then
		poloz("Moss", m * CFrame.new(v.X * 0.16, v.Y * 0.62, -v.Z * 0.12) * A(0, 0.2, 0.04), Vector3.new(v.X * 0.46, 0.3, v.Z * 0.42), mech)
		poloz("Moss", m * CFrame.new(-v.X * 0.5, v.Y * 0.16, v.Z * 0.14) * A(0, 0.1, 0), Vector3.new(0.35, v.Y * 0.5, v.Z * 0.32), mech:Lerp(CERNA, 0.14))
	end
end

-- Trs travy z uzkych stebel, ktera se rozklani od stredu
function Zelen.trava(poloz: Poloz, m: CFrame, vyska: number, o: Odstiny, nahoda: Random, podil: number?)
	local otoceni = nahoda:NextNumber(0, 6)
	local stebel = math.max(3, math.floor(6 * (podil or 1)))
	local sirsi = 6 / stebel
	for i = 1, stebel do
		local h = vyska * nahoda:NextNumber(0.55, 1)
		local steblo = m * A(0, otoceni + i * 1.05 * sirsi, 0) * CFrame.new(0, 0, -0.45) * A(-nahoda:NextNumber(0.08, 0.38), 0, 0)
		poloz("Leaf", steblo * CFrame.new(0, h / 2, 0), Vector3.new(0.5 * sirsi, h, 0.4), if i % 3 == 0 then o.slunce elseif i % 3 == 1 then o.zaklad else o.svetla)
	end
end

-- Kapradi: pet splyvavych listu ze dvou dilu
function Zelen.kapradi(poloz: Poloz, m: CFrame, r: number, o: Odstiny, nahoda: Random, podil: number?)
	local otoceni = nahoda:NextNumber(0, 6)
	local kolik = podil or 1
	local listu = math.max(3, math.floor(5 * kolik))
	local sirsi = 5 / listu
	for i = 1, listu do
		local list = m * A(0, otoceni + i * 1.257 * sirsi, 0) * CFrame.new(0, 0.2, 0) * A(0.85, 0, 0)
		if kolik < Zelen.HRUBE then
			poloz("Leaf", list * CFrame.new(0, 0, -r * 0.55), Vector3.new(0.6 * sirsi, 0.25, r * 1.15), if i % 2 == 0 then o.zaklad else o.svetla)
			continue
		end
		poloz("Leaf", list * CFrame.new(0, 0, -r * 0.35), Vector3.new(0.6 * sirsi, 0.25, r * 0.75), if i % 2 == 0 then o.zaklad else o.svetla)
		poloz("Leaf", list * CFrame.new(0, 0, -r * 0.7) * A(-0.75, 0, 0) * CFrame.new(0, 0, -r * 0.28), Vector3.new(0.45 * sirsi, 0.22, r * 0.6), if i % 2 == 0 then o.svetla else o.slunce)
	end
end

return Zelen
