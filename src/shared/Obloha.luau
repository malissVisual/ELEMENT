--!strict
-- Vzhled oblohy a svetla podle hodiny (24. 12.: lepsi celkova atmosfera). Jen cisla a michani, zadny zapis:
--   server   Systems/Nebe nastavi pri startu denni vzhled, aby prvni snimek hry vypadal spravne,
--   klient   Controllers/Nalada z toho kazdou chvili sklada: hodina -> pocasi -> misto -> scena.
-- Teple klicove svetlo, chladne barevne stiny, jemny opar mezi ostrovy. Barvy zivlu a UI musi zustat citelne:
-- sytost ani kontrast proto nikde neprekroci 0,2 a svetlo z okoli v noci neklesne pod modrou, ve ktere je videt na cestu.
local Obloha = {}

local rgb = Color3.fromRGB

-- barvy: okoli = Lighting.Ambient, venku = OutdoorAmbient, slunce = ColorShift_Top, stin = ColorShift_Bottom,
--        opar = Atmosphere.Color, dalka = Atmosphere.Decay, nadech = Grading.TintColor, mraky = Clouds.Color,
--        voda = Terrain.WaterColor, kostky = barva kostkovych mraku (client/Controllers/Oblaka)
-- cisla: jas = Brightness, expozice = ExposureCompensation, difuze a odlesk = EnvironmentDiffuse/SpecularScale,
--        mekkost = ShadowSoftness, hustota, odsazeni, zakal, oslneni = Atmosphere.Density, Offset, Haze, Glare,
--        sytost, kontrast, svetlost = Grading, zare, prah = Bloom.Intensity, Threshold, paprsky = SunRays,
--        pokryti, plnost = Clouds.Cover, Density
export type Vzhled = { barvy: { [string]: Color3 }, cisla: { [string]: number } }

-- Uprava zakladu pocasim, mistem nebo scenou. Nejdriv se nasobi a pricita, potom se jde k pevnym hodnotam.
export type Uprava = {
	krat: { [string]: Vector3 }?, -- nasobek barvy po slozkach (muze byt i nad 1)
	plus: { [string]: number }?,
	barvy: { [string]: Color3 }?,
	cisla: { [string]: number }?,
}

local NOC: Vzhled = {
	barvy = {
		okoli = rgb(84, 92, 148), venku = rgb(104, 116, 180), slunce = rgb(176, 196, 255), stin = rgb(20, 18, 48),
		opar = rgb(104, 122, 196), dalka = rgb(62, 70, 140), nadech = rgb(236, 240, 255), mraky = rgb(120, 132, 196),
		voda = rgb(38, 96, 184), kostky = rgb(96, 108, 172),
	},
	cisla = {
		jas = 1.6, expozice = 0.02, difuze = 0.65, odlesk = 0.45, mekkost = 0.35, hustota = 0.31, odsazeni = 0.2,
		zakal = 1.5, oslneni = 0, sytost = 0.14, kontrast = 0.06, svetlost = 0.01, zare = 0.42, prah = 1.5, paprsky = 0,
		pokryti = 0.4, plnost = 0.45,
	},
}

local USVIT: Vzhled = {
	barvy = {
		okoli = rgb(104, 94, 138), venku = rgb(142, 126, 170), slunce = rgb(255, 204, 186), stin = rgb(30, 20, 52),
		opar = rgb(226, 178, 204), dalka = rgb(160, 108, 164), nadech = rgb(252, 240, 246), mraky = rgb(236, 178, 200),
		voda = rgb(74, 124, 196), kostky = rgb(238, 178, 202),
	},
	cisla = {
		jas = 1.7, expozice = 0, difuze = 0.65, odlesk = 0.45, mekkost = 0.4, hustota = 0.37, odsazeni = 0.15,
		zakal = 2.2, oslneni = 0.25, sytost = 0.12, kontrast = 0.06, svetlost = 0.01, zare = 0.36, prah = 1.6, paprsky = 0.05,
		pokryti = 0.46, plnost = 0.5,
	},
}

local VYCHOD: Vzhled = {
	barvy = {
		okoli = rgb(118, 104, 126), venku = rgb(156, 134, 152), slunce = rgb(255, 212, 158), stin = rgb(30, 22, 48),
		opar = rgb(255, 212, 176), dalka = rgb(240, 146, 124), nadech = rgb(255, 245, 232), mraky = rgb(255, 218, 198),
		voda = rgb(64, 146, 204), kostky = rgb(255, 222, 198),
	},
	cisla = {
		jas = 2, expozice = -0.05, difuze = 0.65, odlesk = 0.45, mekkost = 0.35, hustota = 0.35, odsazeni = 0.15,
		zakal = 2, oslneni = 0.45, sytost = 0.12, kontrast = 0.07, svetlost = 0.01, zare = 0.32, prah = 1.7, paprsky = 0.09,
		pokryti = 0.42, plnost = 0.5,
	},
}

local RANO: Vzhled = {
	barvy = {
		okoli = rgb(108, 110, 134), venku = rgb(138, 142, 164), slunce = rgb(255, 234, 200), stin = rgb(22, 20, 42),
		opar = rgb(216, 230, 238), dalka = rgb(150, 178, 212), nadech = rgb(255, 251, 243), mraky = rgb(255, 251, 246),
		voda = rgb(40, 152, 222), kostky = rgb(255, 252, 246),
	},
	cisla = {
		jas = 1.95, expozice = -0.13, difuze = 0.68, odlesk = 0.4, mekkost = 0.3, hustota = 0.32, odsazeni = 0.18,
		zakal = 1.6, oslneni = 0.2, sytost = 0.11, kontrast = 0.08, svetlost = 0.01, zare = 0.28, prah = 1.75, paprsky = 0.06,
		pokryti = 0.42, plnost = 0.5,
	},
}

-- Brightness nad 2 prepaluje bile dily (cesta, plot): v Play 20. 12. na nich zmizely vystupky
local DEN: Vzhled = {
	barvy = {
		okoli = rgb(106, 108, 132), venku = rgb(134, 138, 162), slunce = rgb(255, 236, 204), stin = rgb(20, 18, 40),
		opar = rgb(212, 228, 240), dalka = rgb(134, 166, 206), nadech = rgb(255, 250, 241), mraky = rgb(255, 255, 255),
		voda = rgb(36, 146, 224), kostky = rgb(255, 255, 252),
	},
	cisla = {
		jas = 1.95, expozice = -0.15, difuze = 0.68, odlesk = 0.4, mekkost = 0.3, hustota = 0.32, odsazeni = 0.2,
		zakal = 1.5, oslneni = 0.2, sytost = 0.11, kontrast = 0.09, svetlost = 0.01, zare = 0.28, prah = 1.75, paprsky = 0.05,
		pokryti = 0.42, plnost = 0.5,
	},
}

local ODPOLEDNE: Vzhled = {
	barvy = {
		okoli = rgb(114, 106, 126), venku = rgb(148, 136, 150), slunce = rgb(255, 222, 168), stin = rgb(28, 20, 44),
		opar = rgb(246, 220, 190), dalka = rgb(206, 156, 150), nadech = rgb(255, 246, 230), mraky = rgb(255, 238, 214),
		voda = rgb(48, 142, 210), kostky = rgb(255, 240, 214),
	},
	cisla = {
		jas = 2, expozice = -0.12, difuze = 0.66, odlesk = 0.42, mekkost = 0.32, hustota = 0.33, odsazeni = 0.18,
		zakal = 1.8, oslneni = 0.4, sytost = 0.13, kontrast = 0.08, svetlost = 0.01, zare = 0.3, prah = 1.7, paprsky = 0.09,
		pokryti = 0.44, plnost = 0.5,
	},
}

local ZAPAD: Vzhled = {
	barvy = {
		okoli = rgb(124, 100, 126), venku = rgb(164, 130, 150), slunce = rgb(255, 200, 142), stin = rgb(36, 20, 54),
		opar = rgb(255, 188, 148), dalka = rgb(236, 112, 108), nadech = rgb(255, 238, 222), mraky = rgb(255, 184, 164),
		voda = rgb(86, 126, 190), kostky = rgb(255, 188, 160),
	},
	cisla = {
		jas = 2.05, expozice = -0.07, difuze = 0.65, odlesk = 0.5, mekkost = 0.4, hustota = 0.36, odsazeni = 0.12,
		zakal = 2.3, oslneni = 0.55, sytost = 0.14, kontrast = 0.07, svetlost = 0.01, zare = 0.34, prah = 1.65, paprsky = 0.12,
		pokryti = 0.48, plnost = 0.52,
	},
}

local SOUMRAK: Vzhled = {
	barvy = {
		okoli = rgb(100, 92, 144), venku = rgb(132, 118, 176), slunce = rgb(224, 186, 226), stin = rgb(28, 18, 56),
		opar = rgb(214, 160, 226), dalka = rgb(150, 110, 214), nadech = rgb(246, 238, 252), mraky = rgb(196, 144, 192),
		voda = rgb(60, 104, 186), kostky = rgb(200, 146, 194),
	},
	cisla = {
		jas = 1.75, expozice = 0, difuze = 0.65, odlesk = 0.48, mekkost = 0.4, hustota = 0.36, odsazeni = 0.1,
		zakal = 2.2, oslneni = 0.2, sytost = 0.14, kontrast = 0.06, svetlost = 0.01, zare = 0.4, prah = 1.55, paprsky = 0.03,
		pokryti = 0.46, plnost = 0.5,
	},
}

Obloha.DEN = DEN

-- { hodina, vzhled }: mezi sousedy se prechazi plynule
local ROZVRH: { { h: number, v: Vzhled } } = {
	{ h = 0, v = NOC }, { h = 5, v = NOC }, { h = 5.9, v = USVIT }, { h = 6.8, v = VYCHOD }, { h = 8.6, v = RANO },
	{ h = 10.5, v = DEN }, { h = 15, v = DEN }, { h = 16.4, v = ODPOLEDNE }, { h = 17.35, v = ZAPAD },
	{ h = 17.6, v = SOUMRAK }, { h = 17.7, v = SOUMRAK }, { h = 18.6, v = NOC }, { h = 24, v = NOC },
}

local function hladce(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

local function slozka(x: number): number
	return math.clamp(x, 0, 1)
end

-- Nove tabulky, do kterych pak opakovane pise Obloha.podle
function Obloha.novy(): Vzhled
	return { barvy = table.clone(DEN.barvy), cisla = table.clone(DEN.cisla) }
end

-- Zakladni vzhled v dane hodine (0 az 24), zapise ho do `kam`
function Obloha.podle(hodina: number, kam: Vzhled)
	local h = hodina % 24
	local a, b = ROZVRH[1], ROZVRH[2]
	for i = 2, #ROZVRH do
		a, b = ROZVRH[i - 1], ROZVRH[i]
		if h <= b.h then
			break
		end
	end
	local u = hladce((h - a.h) / (b.h - a.h))
	for klic, barva in a.v.barvy do
		kam.barvy[klic] = barva:Lerp(b.v.barvy[klic], u)
	end
	for klic, cislo in a.v.cisla do
		kam.cisla[klic] = cislo + (b.v.cisla[klic] - cislo) * u
	end
end

-- Prida k vzhledu upravu s vahou 0 az 1
function Obloha.upravit(kam: Vzhled, u: Uprava, vaha: number)
	if vaha <= 0 then
		return
	end
	for klic, n in u.krat or {} :: { [string]: Vector3 } do
		local b = kam.barvy[klic]
		kam.barvy[klic] = Color3.new(
			slozka(b.R * (1 + (n.X - 1) * vaha)),
			slozka(b.G * (1 + (n.Y - 1) * vaha)),
			slozka(b.B * (1 + (n.Z - 1) * vaha))
		)
	end
	for klic, n in u.plus or {} :: { [string]: number } do
		kam.cisla[klic] += n * vaha
	end
	for klic, barva in u.barvy or {} :: { [string]: Color3 } do
		kam.barvy[klic] = kam.barvy[klic]:Lerp(barva, vaha)
	end
	for klic, n in u.cisla or {} :: { [string]: number } do
		kam.cisla[klic] += (n - kam.cisla[klic]) * vaha
	end
end

return Obloha
