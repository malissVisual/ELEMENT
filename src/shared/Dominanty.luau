--!strict
-- Dominanty dalsich ostrovu (zadani autora 20. 12.: vizualni stranka). Blossom ma na konci cesty
-- u mostu velkou rozkvetlou tresen s lavickou a lampiony, Frost zamrzle jezirko s krystaly a snehulaka.
-- Stoji jen tam, kde se nestavi a kde nelezi prekazky parcel: v pruhu u cesty (|X| <= 4), v pasu
-- travy mezi stavebni plochou a plotem (46 az 50 od stredu, do 13 stupnu od osy, kde nerostou kvetiny)
-- a na plazi za plotem (52 az 59). Vsechno je jen na pohled, koliduje jen kmen tresne.
--
-- Souradnice jsou mistni: stred ostrova 0, +Z od domovskeho ostrova (na Blossomu most na Frost,
-- na Frostu konec cesty), Y nad travou. Plaz ma povrch -1.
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

-- Blossom (27 dilu): tresen roste z plaze za plotem vpravo od mostu na Frost a koruna se klene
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
	-- Ruce vychazeji z prostredni koule (siroka 1,8): drive visely 0,3 studu vedle tela
	kvadr(rodic, "SnowmanArm", m, -10.1, 47.4, 2.6, 2.85, 1, 0.25, DREVO, false)
	kvadr(rodic, "SnowmanArm", m, -7.5, 47.4, 2.6, 2.85, 1, 0.25, DREVO, false)
	-- Zaveje: jedna v trave vpravo od jezirka, dve na plazi
	kvadr(rodic, "SnowDrift", m, 8.4, 47.3, 0, 0.9, 2.6, 2.4, SNIH, false)
	kvadr(rodic, "SnowDrift", m, 8.5, 47.3, 0.9, 1.5, 1.6, 1.4, SNIH_STIN, false)
	kvadr(rodic, "SnowDrift", m, -11.5, 54.2, -1, 0.2, 6, 3, SNIH, false)
	kvadr(rodic, "SnowDrift", m, -11.2, 54.2, 0.2, 1.1, 3.5, 1.8, SNIH_STIN, false)
	kvadr(rodic, "SnowDrift", m, 10.5, 54.6, -1, 0.1, 5, 3, SNIH, false)
	kvadr(rodic, "SnowDrift", m, 10.8, 54.6, 0.1, 0.9, 3, 1.6, SNIH_STIN, false)
end

-- Postavi dominantu ostrova cislo index do jeho modelu. stred = stred ostrova na povrchu travy.
-- Domovsky ostrov (1) zadnou nema.
-- Souradnice vyse jsou psane pro ostrov o polomeru 52 (svet 1). Dominanta stoji u vzdaleneho brehu,
-- proto se s vetsim ostrovem jen posune po ose Z k novemu brehu; jeji velikost se nemeni.
function Dominanty.postavit(rodic: Instance, stred: CFrame, index: number)
	local uBrehu = stred * CFrame.new(0, 0, Obrys.DALSI - 52)
	if index == 2 then
		blossom(rodic, uBrehu)
	elseif index == 3 then
		frost(rodic, uBrehu)
	end
end

return Dominanty
