--!strict
-- Dominanty dalsich ostrovu (zadani autora 20. 12.: vizualni stranka). Blossom ma na konci cesty
-- u mostu velkou rozkvetlou tresen s lavickou a lampiony, Frost zamrzle jezirko s krystaly a snehulaka.
-- Stoji jen tam, kde se nestavi a kde nelezi prekazky parcel: v pruhu u cesty (|X| <= 4), v pasu
-- travy mezi stavebni plochou a plotem (46 az 50 od stredu, do 13 stupnu od osy, kde nerostou kvetiny)
-- a na plazi za plotem (52 az 59). Vsechno je jen na pohled, koliduje jen kmen tresne.
--
-- Souradnice jsou mistni: stred ostrova 0, +Z od domovskeho ostrova (na Blossomu most na Frost,
-- na Frostu konec cesty), Y nad travou. Plaz ma povrch -1.
--
-- Silueta ostrova (24. 12.: "vice zivota"): za plazi stoji v mori skala, na Blossomu s obri starou tresni,
-- na Frostu s ledovou horou. Vyska pres 40 studu, takze jsou videt uz z Farmlandu nad mostem a lakaji.
-- U prichodu z mostu stoji na plazi brana (torii, ledovy oblouk). Polarni zari nad horou kresli klient
-- (Controllers/Polarka).
local Config = require(script.Parent.Config)
local Obrys = require(script.Parent.Obrys)
local Studs = require(script.Parent.Studs)

local Dominanty = {}
local rgb = Color3.fromRGB

local DREVO = rgb(130, 77, 52)
local TMAVA = rgb(35, 44, 71)
local RUZOVA = rgb(249, 158, 167)
local RUZOVA_SVETLA = rgb(255, 176, 203)
local RUZOVA_BLEDA = rgb(255, 201, 219)
local KVET = rgb(255, 228, 236)
local LAVICKA = rgb(196, 134, 70)
local ZARE = rgb(255, 215, 136)
local LED = rgb(176, 226, 248)
local HLADINA = rgb(92, 172, 232) -- led jezirka: na svetle zemi Frostu musi byt videt
local LESK = rgb(226, 246, 255)
local KRYSTAL = rgb(126, 234, 255)
local KRYSTAL_TMAVY = rgb(150, 214, 248)
local SNIH = rgb(246, 254, 255)
local SNIH_STIN = rgb(226, 240, 250)
local MRKEV = rgb(255, 150, 60)
local SALA = rgb(232, 72, 72)
local KAMEN = rgb(128, 128, 122)
local KAMEN_TMAVY = rgb(104, 106, 104)
local MECH = rgb(128, 178, 88)
local KURA = rgb(112, 64, 50)
local KURA_TMAVA = rgb(88, 50, 44)
local TORII = rgb(226, 74, 62)
local ZLATA = rgb(255, 204, 96)
local HLUBINA = rgb(96, 170, 226) -- spodek ledove hory
local LEDOVEC = rgb(142, 206, 244)

local DNO = -Config.OSTROV.VYSKA_TRAVY - Config.MORE.HLOUBKA - 1 -- az do pisku pod morem

local function jenNaPohled(p: BasePart, koliduje: boolean)
	p.CanCollide = koliduje
	p.CanTouch = false
	p.CanQuery = false
end

-- Kvadr s vystupky. x a z = stred vzhledem k ostrovu, y0 a y1 = spodek a vrch nad travou.
local function kvadr(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3, koliduje: boolean): Part
	local p = Studs.dil(rodic, jmeno, m * CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(sx, y1 - y0, sz), barva)
	jenNaPohled(p, koliduje)
	return p
end

-- Svitici kostka. dosah = dosah svetla ve studech (0 = sviti jen sama).
local function svetlo(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, strana: number, barva: Color3, dosah: number)
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.Size = Vector3.new(strana, y1 - y0, strana)
	p.CFrame = m * CFrame.new(x, (y0 + y1) / 2, z)
	p.Color = barva
	p.Material = Enum.Material.Neon
	p.CastShadow = false
	jenNaPohled(p, false)
	if dosah > 0 then
		local zare = Instance.new("PointLight")
		zare.Color = barva
		zare.Range = dosah
		zare.Brightness = 0.8
		zare.Shadows = false
		zare.Parent = p
	end
	p.Parent = rodic
end

-- Ledovy krystal: naklonene hranol. y0 = kde stoji, naklonX zaporny = vrch se klani k ostrovu (-Z).
local function krystal(rodic: Instance, m: CFrame, x: number, z: number, y0: number, vyska: number, strana: number, naklonX: number, naklonZ: number, barva: Color3, neon: boolean)
	local pata = m * CFrame.new(x, y0 - 0.3, z) * CFrame.Angles(naklonX, 0, naklonZ)
	local p = Studs.dil(rodic, "IceCrystal", pata * CFrame.new(0, vyska / 2, 0), Vector3.new(strana, vyska, strana), barva)
	if neon then
		p.Material = Enum.Material.Neon
	end
	jenNaPohled(p, false)
end

-- Blossom (29 dilu): tresen roste z plaze za plotem vpravo od mostu na Frost a koruna se klene
-- nad lavickou v pasu travy. Okvetni listky lezi pod ni, na konci cesty a na plazi.
local function blossom(rodic: Instance, m: CFrame)
	kvadr(rodic, "CherryTrunk", m, 12.5, 53, -1.2, 6, 3.4, 3.4, DREVO, true)
	kvadr(rodic, "CherryTrunk", m, 11.7, 51.6, 6, 9.6, 2.6, 2.6, DREVO, false)
	kvadr(rodic, "CherryBranch", m, 9.2, 49.6, 8.4, 9.6, 4, 1.6, DREVO, false)
	kvadr(rodic, "CherryCrown", m, 10.5, 50.5, 9.6, 13.2, 11, 12, RUZOVA, false)
	kvadr(rodic, "CherryCrown", m, 10.8, 51, 13.2, 16.2, 8, 9, RUZOVA_SVETLA, false)
	kvadr(rodic, "CherryCrown", m, 11, 51.2, 16.2, 18, 5, 5, RUZOVA_BLEDA, false)
	kvadr(rodic, "CherryCrown", m, 16.5, 53.5, 8, 11, 5, 5, RUZOVA_SVETLA, false)
	kvadr(rodic, "CherryCrown", m, 6.5, 54.2, 8.4, 11, 5, 4, RUZOVA_BLEDA, false) -- zadni stena nesmi lezet v rovine velke koruny (blikala)
	kvadr(rodic, "CherryCrown", m, 8.5, 46.8, 8.6, 10.4, 5, 4, RUZOVA, false)
	kvadr(rodic, "CherryBlossom", m, 13.5, 47.5, 12.6, 14.2, 3, 3, KVET, false)
	kvadr(rodic, "CherryBlossom", m, 7, 51.5, 12.8, 14.6, 3, 3, KVET, false)
	-- Lampiony pod korunou. Prvni se jmenuje Lamp a sviti: klient ho nechava blikat jako lucerny u cesty.
	svetlo(rodic, "Lamp", m, 7.5, 46.2, 6.6, 7.8, 1, ZARE, 10)
	kvadr(rodic, "LanternString", m, 7.5, 46.2, 7.8, 8.6, 0.15, 0.15, TMAVA, false)
	svetlo(rodic, "Lantern", m, 9.6, 48.2, 7.2, 8.4, 1, RUZOVA_SVETLA, 0)
	kvadr(rodic, "LanternString", m, 9.6, 48.2, 8.4, 9.6, 0.15, 0.15, TMAVA, false)
	svetlo(rodic, "Lantern", m, 6.2, 48.4, 7, 8.2, 1, KVET, 0)
	kvadr(rodic, "LanternString", m, 6.2, 48.4, 8.2, 8.6, 0.15, 0.15, TMAVA, false)
	-- Lavicka celem k ostrovu
	kvadr(rodic, "BenchSeat", m, 7.5, 46.8, 1.1, 1.4, 3.6, 1.2, LAVICKA, false)
	kvadr(rodic, "BenchBack", m, 7.5, 47.5, 1.4, 2.6, 3.6, 0.3, LAVICKA, false)
	kvadr(rodic, "BenchLeg", m, 6, 46.9, 0, 1.1, 0.4, 1.2, DREVO, false)
	kvadr(rodic, "BenchLeg", m, 9, 46.9, 0, 1.1, 0.4, 1.2, DREVO, false)
	-- Hromadky okvetnich listku: tri v trave u konce cesty, tri na plazi
	kvadr(rodic, "Petals", m, 10, 46.4, 0, 0.15, 1.4, 1.2, RUZOVA_BLEDA, false)
	kvadr(rodic, "Petals", m, -7.2, 46.9, 0, 0.15, 2.2, 1.4, RUZOVA_SVETLA, false)
	kvadr(rodic, "Petals", m, -6.3, 48.3, 0, 0.15, 1.4, 1.2, RUZOVA_BLEDA, false)
	kvadr(rodic, "Petals", m, -9.5, 54, -1, -0.85, 2.4, 1.8, RUZOVA_SVETLA, false)
	kvadr(rodic, "Petals", m, 8.6, 55.2, -1, -0.85, 3, 2, RUZOVA_BLEDA, false)
	kvadr(rodic, "Petals", m, 16.6, 52.2, -1, -0.85, 2, 2.4, RUZOVA_SVETLA, false)
	kvadr(rodic, "Petals", m, 3.4, 45.4, 0, 0.15, 2, 1.6, RUZOVA_BLEDA, false)
	kvadr(rodic, "Petals", m, -2.6, 48.6, 0, 0.15, 2.4, 1.8, RUZOVA_SVETLA, false)
end

-- Frost (28 dilu): zamrzle jezirko na konci cesty, krystaly na jeho vzdalenem brehu a na plazi
-- za plotem, snehulak vlevo a zaveje.
local function frost(rodic: Instance, m: CFrame)
	kvadr(rodic, "Pond", m, 0, 47, -0.1, 0.15, 8, 5.2, HLADINA, false)
	kvadr(rodic, "Pond", m, 5.5, 47.9, -0.1, 0.15, 3, 2.6, HLADINA, false)
	kvadr(rodic, "Pond", m, -5.5, 47.9, -0.1, 0.15, 3, 2.6, HLADINA, false)
	kvadr(rodic, "PondShine", m, 0.8, 46.4, 0.15, 0.2, 4, 0.6, LESK, false)
	kvadr(rodic, "PondShine", m, -1.5, 48.3, 0.15, 0.2, 2.4, 0.5, LESK, false)
	krystal(rodic, m, -2.6, 48.7, 0, 4.2, 1.2, -0.12, -0.2, KRYSTAL, true)
	krystal(rodic, m, -1.2, 48.9, 0, 2.6, 0.9, -0.1, 0.18, KRYSTAL_TMAVY, false)
	krystal(rodic, m, 2.4, 48.7, 0, 3.4, 1.1, -0.1, 0.2, KRYSTAL_TMAVY, false)
	krystal(rodic, m, 3.4, 48.3, 0, 1.8, 0.8, -0.08, -0.15, KRYSTAL, true)
	krystal(rodic, m, 0.6, 49, 0, 1.6, 0.8, -0.05, 0.1, LED, false)
	krystal(rodic, m, -3.8, 54.5, -1, 7.5, 1.6, -0.1, 0.12, KRYSTAL_TMAVY, false)
	krystal(rodic, m, 3.2, 55.2, -1, 6, 1.4, -0.14, -0.15, KRYSTAL, true)
	krystal(rodic, m, 0.2, 56.6, -1, 4.5, 1.2, -0.06, 0.08, LED, false)
	-- Snehulak se diva k ceste
	kvadr(rodic, "Snowman", m, -8.8, 47.4, 0, 2, 2.4, 2.4, SNIH, false)
	kvadr(rodic, "Snowman", m, -8.8, 47.4, 2, 3.5, 1.8, 1.8, SNIH, false)
	kvadr(rodic, "Snowman", m, -8.8, 47.4, 3.5, 4.7, 1.3, 1.3, SNIH, false)
	kvadr(rodic, "SnowmanNose", m, -8.8, 46.45, 4, 4.3, 0.3, 0.7, MRKEV, false)
	kvadr(rodic, "SnowmanScarf", m, -8.8, 47.4, 3.35, 3.7, 1.6, 1.6, SALA, false)
	kvadr(rodic, "SnowmanHat", m, -8.8, 47.4, 4.7, 4.9, 1.7, 1.7, TMAVA, false)
	kvadr(rodic, "SnowmanHat", m, -8.8, 47.4, 4.9, 5.8, 1.1, 1.1, TMAVA, false)
	-- Ruce vychazeji z prostredni koule (siroka 1,8). Mava s nimi klient (ZivotFrost).
	kvadr(rodic, "SnowmanArm", m, -10.4, 47.4, 2.55, 2.85, 1.6, 0.3, DREVO, false)
	kvadr(rodic, "SnowmanArm", m, -7.2, 47.4, 2.55, 2.85, 1.6, 0.3, DREVO, false)
	-- Zaveje: jedna v trave vpravo od jezirka, dve na plazi
	kvadr(rodic, "SnowDrift", m, 8.4, 47.3, 0, 0.9, 2.6, 2.4, SNIH, false)
	kvadr(rodic, "SnowDrift", m, 8.5, 47.3, 0.9, 1.5, 1.6, 1.4, SNIH_STIN, false)
	kvadr(rodic, "SnowDrift", m, -11.5, 54.2, -1, 0.2, 6, 3, SNIH, false)
	kvadr(rodic, "SnowDrift", m, -11.2, 54.2, 0.2, 1.1, 3.5, 1.8, SNIH_STIN, false)
	kvadr(rodic, "SnowDrift", m, 10.5, 54.6, -1, 0.1, 5, 3, SNIH, false)
	kvadr(rodic, "SnowDrift", m, 10.8, 54.6, 0.1, 0.9, 3, 1.6, SNIH_STIN, false)
end

-- Obri tresen na skale v mori za Blossomem (46 dilu): kmen v ose cesty, koruna siroka 50 studu.
local function obriTresen(rodic: Instance, m: CFrame)
	kvadr(rodic, "Islet", m, 0, 72, DNO, 0.6, 28, 20, KAMEN, true)
	kvadr(rodic, "Islet", m, -2, 71, 0.6, 3, 20, 14, KAMEN_TMAVY, true)
	kvadr(rodic, "Islet", m, 10.4, 74, 0.6, 2, 6, 9, MECH, true)
	kvadr(rodic, "IsletMoss", m, -2, 71, 3, 3.6, 18, 12.4, MECH, true)
	-- Koreny a kmen, ktery se nahoru zuzuje a trochu se vlni
	kvadr(rodic, "OldRoot", m, -5.6, 69.4, 3, 6, 5, 3, KURA_TMAVA, false)
	kvadr(rodic, "OldRoot", m, 4.8, 70, 2.4, 5.4, 5, 3.4, KURA_TMAVA, false)
	kvadr(rodic, "OldRoot", m, -1.4, 66, 3, 5.6, 3.4, 5, KURA_TMAVA, false)
	kvadr(rodic, "OldTrunk", m, -0.6, 71, 3.6, 13, 8, 7, KURA, true)
	kvadr(rodic, "OldTrunk", m, 0.4, 70.6, 13, 22, 6.4, 6, KURA, false)
	kvadr(rodic, "OldTrunk", m, -0.4, 70, 22, 31, 5, 5, KURA_TMAVA, false)
	kvadr(rodic, "OldBranch", m, -9, 69.6, 20, 22.6, 14, 2.6, KURA, false)
	kvadr(rodic, "OldBranch", m, -15.4, 69.2, 22, 26, 2.8, 3, KURA_TMAVA, false)
	kvadr(rodic, "OldBranch", m, 9.6, 71.4, 22.6, 25, 14, 2.4, KURA, false)
	kvadr(rodic, "OldBranch", m, 0.6, 62, 23.4, 25.6, 2.6, 12, KURA_TMAVA, false)
	-- Koruna: velky stred, ctyri nizsi trsy na vetvich a svetla cepicka
	kvadr(rodic, "OldCrown", m, 0, 70, 29, 38, 32, 24, RUZOVA, false)
	kvadr(rodic, "OldCrown", m, 1.4, 70.6, 38, 45, 24, 18, RUZOVA_SVETLA, false)
	kvadr(rodic, "OldCrown", m, -1, 70, 45, 50, 15, 12, RUZOVA_BLEDA, false)
	kvadr(rodic, "OldCrown", m, 0.6, 69.4, 50, 52.6, 7, 6, KVET, false)
	kvadr(rodic, "OldCrown", m, -18.6, 69, 24.4, 32, 14, 13, RUZOVA_SVETLA, false)
	kvadr(rodic, "OldCrown", m, -19.6, 68.4, 32, 35.4, 8, 8, RUZOVA_BLEDA, false)
	kvadr(rodic, "OldCrown", m, 18.4, 72, 25.6, 33, 15, 14, RUZOVA, false)
	kvadr(rodic, "OldCrown", m, 19.4, 71.4, 33, 36.6, 9, 9, RUZOVA_SVETLA, false)
	kvadr(rodic, "OldCrown", m, 1.6, 56.4, 24.6, 30.6, 15, 10, RUZOVA_BLEDA, false)
	kvadr(rodic, "OldCrown", m, -7.6, 83, 27.4, 34, 14, 9, RUZOVA_SVETLA, false)
	-- Svetle trsy kvetu vystupuji z koruny, at neni z dalky jednolita
	kvadr(rodic, "OldBlossom", m, -11, 57.6, 32, 36, 5, 5, KVET, false)
	kvadr(rodic, "OldBlossom", m, 12.4, 58.4, 34.6, 39.6, 6, 5, RUZOVA_BLEDA, false)
	kvadr(rodic, "OldBlossom", m, -12, 62.4, 40, 44, 5, 5, RUZOVA, false)
	kvadr(rodic, "OldBlossom", m, 9, 61.4, 43, 47, 5, 4, KVET, false)
	kvadr(rodic, "OldBlossom", m, -24.6, 64.4, 27.6, 31, 4, 4, KVET, false)
	kvadr(rodic, "OldBlossom", m, 24, 65.6, 28.4, 32, 5, 4, KVET, false)
	-- Velke lampiony visi z vetvi. Sviti jen samy (Neon), v noci je z nich hvezdokupa nad ostrovem.
	for i, l in { { -20, 64.4, 24.4 }, { -13.6, 65.6, 20.4 }, { 5.4, 53.6, 24.6 }, { -3.4, 54.4, 24.6 }, { 15, 66.8, 25.6 }, { 21.6, 67.4, 25.6 } } do
		local dole = l[3] - 3 - (i % 3) * 1.4
		svetlo(rodic, "OldLantern", m, l[1], l[2], dole - 2.6, dole, 2.2, if i % 2 == 0 then ZARE else RUZOVA_SVETLA, 0)
		kvadr(rodic, "LanternString", m, l[1], l[2], dole, l[3] + 0.2, 0.3, 0.3, TMAVA, false)
	end
	-- Okvetni listky padaji z cele koruny
	local koruna = rodic:FindFirstChild("OldCrown")
	if koruna then
		local listky = Instance.new("ParticleEmitter")
		listky.Name = "Petals"
		listky.Texture = "rbxasset://textures/particles/smoke_main.dds"
		listky.Color = ColorSequence.new(RUZOVA_SVETLA, KVET)
		listky.Size = NumberSequence.new(1)
		listky.Squash = NumberSequence.new(0.45)
		listky.Lifetime = NumberRange.new(8, 11)
		listky.Rate = 7
		listky.Speed = NumberRange.new(2.5, 3.6)
		listky.EmissionDirection = Enum.NormalId.Bottom
		listky.SpreadAngle = Vector2.new(20, 20)
		listky.Rotation = NumberRange.new(0, 360)
		listky.RotSpeed = NumberRange.new(-60, 60)
		listky.Acceleration = Vector3.new(0.5, 0, 0.3)
		listky.LightInfluence = 0.8
		listky.Parent = koruna
	end
end

-- Cervena brana torii na plazi u konce mostu (16 dilu). m = stred ostrova na povrchu travy, tramy lezi
-- nad hlavou i nad kamerou hrace a sloupy stoji vne mostu (ten je siroky 10).
local function torii(rodic: Instance, m: CFrame)
	local z = -63.8
	for _, s in { -1, 1 } do
		kvadr(rodic, "ToriiBase", m, s * 7.8, z, -3, 0.8, 2.6, 2.6, TMAVA, false)
		kvadr(rodic, "ToriiPost", m, s * 7.8, z, 0.8, 13, 1.7, 1.7, TORII, false)
		kvadr(rodic, "ToriiTip", m, s * 12.2, z, 15, 16.2, 2, 2.5, TMAVA, false)
		kvadr(rodic, "ToriiRope", m, s * 3.4, z - 0.1, 8.6, 9.8, 0.7, 0.4, KVET, false)
		svetlo(rodic, "ToriiLantern", m, s * 9.9, z, 8, 9.6, 1.4, ZARE, 0)
		kvadr(rodic, "LanternString", m, s * 9.9, z, 9.6, 10, 0.2, 0.2, TMAVA, false)
	end
	kvadr(rodic, "ToriiBeam", m, 0, z, 9.8, 10.9, 21, 1.1, TORII, false)
	kvadr(rodic, "ToriiBeam", m, 0, z, 13, 14.2, 22, 2, TORII, false)
	kvadr(rodic, "ToriiRoof", m, 0, z, 14.2, 15, 25.4, 2.6, TMAVA, false)
	kvadr(rodic, "ToriiPlate", m, 0, z - 0.1, 10.7, 13.2, 2.4, 1.3, ZLATA, false)
end

-- Ledovy stit: siroky spodek, uzsi vrsek a snih na ramenou i na spicce (4 dily, vsechny naklonene spolu)
local function stit(rodic: Instance, m: CFrame, x: number, z: number, vyska: number, strana: number, naklonX: number, naklonZ: number, barva: Color3)
	local pata = m * CFrame.new(x, -1, z) * CFrame.Angles(naklonX, 0, naklonZ)
	local rameno = math.round(vyska * 0.62)
	local uzsi = strana * 0.62
	local function kus(jmeno: string, y0: number, y1: number, s: number, b: Color3)
		jenNaPohled(Studs.dil(rodic, jmeno, pata * CFrame.new(0, (y0 + y1) / 2, 0), Vector3.new(s, y1 - y0, s), b), false)
	end
	kus("IcePeak", 0, rameno, strana, barva)
	kus("IceSnow", rameno, rameno + 1.2, strana + 0.7, SNIH)
	kus("IcePeak", rameno + 1.2, vyska, uzsi, barva:Lerp(SNIH, 0.3))
	kus("IceSnow", vyska, vyska + 2, uzsi + 0.6, SNIH)
end

-- Ledova hora na kre za Frostem (39 dilu): sest stitu, zarici jeskyne a svitici krystaly
local function ledovaHora(rodic: Instance, m: CFrame)
	kvadr(rodic, "IceFloe", m, 0, 74, DNO, 0.4, 36, 24, HLUBINA, true)
	kvadr(rodic, "IceFloe", m, -1, 74, 0.4, 1.6, 33, 21, SNIH, true)
	kvadr(rodic, "IceFloe", m, 0, 75, 1.6, 9, 24, 14, LEDOVEC, true)
	kvadr(rodic, "IceSnow", m, 0, 75, 9, 10, 25, 15, SNIH, false)
	stit(rodic, m, 1, 75, 46, 11, -0.03, 0.04, LEDOVEC)
	stit(rodic, m, -9, 74, 34, 9, -0.05, 0.13, HLUBINA)
	stit(rodic, m, 10.4, 76, 38, 9, 0.02, -0.12, HLUBINA)
	stit(rodic, m, -14.6, 77, 22, 6.6, 0, 0.22, LEDOVEC)
	stit(rodic, m, 15.6, 72, 20, 6, -0.08, -0.24, LEDOVEC)
	stit(rodic, m, 6, 68.6, 19, 5.4, -0.16, -0.08, LED)
	-- Jeskyne v cele hory miri k ostrovu
	kvadr(rodic, "IceCave", m, -3.4, 67.7, 1.6, 8, 7, 1, TMAVA, false)
	svetlo(rodic, "IceCaveGlow", m, -3.4, 67.3, 1.6, 5.4, 1.6, KRYSTAL, 0)
	svetlo(rodic, "IceCaveGlow", m, -5.2, 67.2, 1.6, 3.6, 1, LESK, 0)
	svetlo(rodic, "IceCaveGlow", m, -1.6, 67.2, 1.6, 4.2, 1.1, KRYSTAL, 0)
	krystal(rodic, m, -12.6, 66.4, 1.6, 9, 2, -0.12, 0.3, KRYSTAL, true)
	krystal(rodic, m, -10.6, 65.6, 1.6, 5.4, 1.5, -0.2, -0.16, KRYSTAL_TMAVY, false)
	krystal(rodic, m, 12, 65.8, 1.6, 7.4, 1.8, -0.16, -0.22, KRYSTAL, true)
	krystal(rodic, m, 14, 66.6, 1.6, 4.6, 1.4, -0.1, 0.2, KRYSTAL_TMAVY, false)
	kvadr(rodic, "SnowDrift", m, 3, 65.4, 1.6, 2.8, 9, 3, SNIH_STIN, false)
	-- Kry plavou kolem hory
	kvadr(rodic, "IceFloe", m, -23, 68, -2.8, -1.4, 7, 6, SNIH_STIN, false)
	kvadr(rodic, "IceFloe", m, 23.4, 71, -2.8, -1.2, 6, 8, SNIH_STIN, false)
end

-- Ledovy oblouk na plazi u konce mostu (15 dilu): dva naklonene krystaly, preklad a rampouchy
local function ledovyOblouk(rodic: Instance, m: CFrame)
	local z = -63.8
	for _, s in { -1, 1 } do
		kvadr(rodic, "SnowDrift", m, s * 9, z, -1, 0.6, 5, 4, SNIH, false)
		krystal(rodic, m, s * 8.8, z, -1, 17, 2.6, 0, s * 0.22, LEDOVEC, false)
		krystal(rodic, m, s * 10.8, z - 0.4, -1, 9, 1.7, 0, s * -0.16, KRYSTAL, true)
		krystal(rodic, m, s * 9.6, z + 1.6, -1, 5.4, 1.3, 0.2, s * -0.3, LED, false)
	end
	kvadr(rodic, "IceBeam", m, 0, z, 11.6, 13.4, 13.4, 2.1, HLUBINA, false)
	kvadr(rodic, "IceSnow", m, 0, z, 13.4, 14.2, 12, 2.5, SNIH, false)
	for i, x in { -3.6, -1.4, 1, 3.4 } do
		kvadr(rodic, "Icicle", m, x, z, 11.6 - 1 - (i % 3) * 0.7, 11.6, 0.6, 0.6, LESK, false)
	end
	svetlo(rodic, "IceHeart", m, 0, z, 14.2, 16, 1.8, KRYSTAL, 0)
end

-- Iglu tucnaku na plazi vpravo od prichodu (5 dilu). Uhel od osy +Z; vchod miri podel plaze k mostu,
-- kde chodi tucnaci (klient, ZivotFrost).
local function iglu(rodic: Instance, stred: CFrame)
	local m = stred * CFrame.Angles(0, 2.27, 0) * CFrame.new(0, 0, 65.4)
	kvadr(rodic, "Igloo", m, 0, 0, -1.2, 1.4, 6, 6, SNIH, false)
	kvadr(rodic, "Igloo", m, 0, 0, 1.4, 2.7, 4.6, 4.6, SNIH_STIN, false)
	kvadr(rodic, "Igloo", m, 0, 0, 2.7, 3.4, 2.8, 2.8, SNIH, false)
	kvadr(rodic, "Igloo", m, 3.7, 0, -1.2, 1.2, 1.8, 3.2, SNIH_STIN, false)
	kvadr(rodic, "IglooDoor", m, 4.6, 0, -1.1, 0.7, 0.2, 2, TMAVA, false)
end

-- Postavi dominantu ostrova cislo index do jeho modelu. stred = stred ostrova na povrchu travy.
-- Domovsky ostrov (1) zadnou nema.
-- Souradnice vyse jsou psane pro ostrov o polomeru 52 (svet 1). Dominanta stoji u vzdaleneho brehu,
-- proto se s vetsim ostrovem jen posune po ose Z k novemu brehu; jeji velikost se nemeni.
function Dominanty.postavit(rodic: Instance, stred: CFrame, index: number)
	local uBrehu = stred * CFrame.new(0, 0, Obrys.DALSI - 52)
	if index == 2 then
		blossom(rodic, uBrehu)
		obriTresen(rodic, uBrehu)
		torii(rodic, stred)
	elseif index == 3 then
		frost(rodic, uBrehu)
		ledovaHora(rodic, uBrehu)
		ledovyOblouk(rodic, stred)
		iglu(rodic, stred)
	end
end

return Dominanty
