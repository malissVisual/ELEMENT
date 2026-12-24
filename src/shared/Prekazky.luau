--!strict
-- Prekazky na parcelach (zadani autora 20. 12.): kameny, stromy a zarostla hlina, ktere hrac po koupi
-- pudy odklidi krumpacem, sekerou nebo lopatou. Tady jsou jen modely ve studs stylu a naradi do ruky,
-- o uklidu rozhoduje server (Systems/Uklid), animaci dela klient (Controllers/Naradi).
--
-- Kazda prekazka se vejde do pudorysu Stavby.KUS (6 x 6), koruny stromu smeji presahovat (nekoliduji).
-- Prvni dil modelu se jmenuje "Hlavni" a je PrimaryPart.
local Studs = require(script.Parent.Studs)
local Zelen = require(script.Parent.Zelen)

local Prekazky = {}
local rgb = Color3.fromRGB

export type Nastroj = "krumpac" | "sekera" | "lopata" | "mec" | "kladivo" | "srp"

export type Druh = {
	nastroj: Nastroj,
	jmeno: string, -- anglicky, vidi ho hrac
}

-- Naradi podle druhu je na vsech ostrovech stejne (krumpac, sekera, lopata dokola): sedi podle nej
-- znacky nad prekazkami i poradi v parcele. Ostrov meni jen vzhled a jmeno.
local NASTROJE: { Nastroj } = { "krumpac", "sekera", "lopata" }

-- Poradi je soucast vzhledu ostrova (druh se pocita z cisla zony a kusu), nove druhy pridavej na konec trojic.
-- Radek = ostrov (Farmland, Blossom, Frost), kazdy biom ma vlastni sadu (zadani autora 20. 12.).
local JMENA: { { string } } = {
	{ "Boulders", "Old Tree", "Weeds", "Mossy Rock", "Pine", "Dirt Mound", "Crystal Rock", "Stump", "Brambles", "Stone Slabs", "Fallen Log", "Buried Crate" },
	{ "Mossy Boulders", "Wild Cherry", "Creek", "Ivy Lantern", "Cherry Log", "Petal Pile", "Rose Quartz", "Blossom Stump", "Rosehip Thorns", "Old Ruins", "Vine Trellis", "Lily Creek" },
	{ "Ice Boulders", "Frozen Pine", "Snowdrift", "Icicle Rock", "Snowy Stump", "Snowball Heap", "Frost Crystal", "Frosted Log", "Frozen Creek", "Ice Sheets", "Frozen Bush", "Frozen Brook" },
}
Prekazky.POCET = #JMENA[1]

-- Ktere druhy jsou na kterem ostrove potok (tece k sousednimu kusu potoka, viz Prekazky.postavit)
local POTOKY: { { [number]: boolean } } = {
	{},
	{ [3] = true, [12] = true },
	{ [9] = true, [12] = true },
}

local DRUHY: { { Druh } } = {}
for ostrov, jmena in JMENA do
	local sada: { Druh } = {}
	for d, jmeno in jmena do
		sada[d] = { nastroj = NASTROJE[(d - 1) % #NASTROJE + 1], jmeno = jmeno }
	end
	DRUHY[ostrov] = sada
end

local function biom(ostrov: number?): number
	return math.clamp(ostrov or 1, 1, #JMENA)
end

-- Kusy 7 a 8 jsou druzky: lezi hned vedle jineho kusu a maji stejne naradi (hromada kamenu, hajek stromu).
-- Vraci kus, ke kteremu druzka patri, nebo nil u samostatneho kusu.
function Prekazky.druzka(zona: number, kus: number): number?
	if kus <= 6 then
		return nil
	end
	for jiny = 1, 6 do
		if (Prekazky.druh(zona, jiny) - 1) % #NASTROJE + 1 == kus - 6 then
			return jiny
		end
	end
	return 1
end

-- Ktery druh lezi na miste (zona, kus). V kazde zone se stridaji vsechny tri nastroje.
function Prekazky.druh(zona: number, kus: number): number
	local vedle = Prekazky.druzka(zona, kus)
	if vedle then
		return (Prekazky.druh(zona, vedle) + 2) % Prekazky.POCET + 1 -- stejne naradi, jiny vzhled
	end
	return (zona * 5 + kus * 7) % Prekazky.POCET + 1
end

-- Uroven prekazky 1 az 3 (zadani autora 24. 12.): vetsi, vic uderu a lepsi odmena. Zavisi jen na miste, takze
-- se nikam neuklada. Prvni parcela ma skoro same jednicky, trojky pribyvaji dal od veze a na dalsich ostrovech.
Prekazky.UDERY = { 2, 3, 5 }
Prekazky.MERITKO = { 0.8, 1, 1.28 }
Prekazky.PAUZA_UDERU = 0.6 -- sekund, nez jde do te same veci kopnout znovu (autor 24. 12.: na miste, bez kroku stranou)
Prekazky.UDERY_BEDNY = 2

function Prekazky.uroven(zona: number, kus: number): number
	local parcela = (zona - 1) % 8 + 1
	local ostrov = math.ceil(zona / 8)
	if zona == 1 then
		return if kus == 3 then 2 else 1
	end
	local daleko = math.min(1, (parcela - 1) / 7 * 0.7 + (ostrov - 1) * 0.35)
	local los = ((zona * 31 + kus * 47) % 100) / 100
	if los < 0.06 + 0.34 * daleko then
		return 3
	elseif los < 0.4 + 0.42 * daleko then
		return 2
	end
	return 1
end

-- Je pod prekazkou zakopana bedna? Asi pod kazdou sestou, na prvni parcele urcite pod jednou.
function Prekazky.skryva(zona: number, kus: number): boolean
	if zona == 1 then
		return kus == 2
	end
	return (zona * 13 + kus * 29) % 6 == 0 and not Prekazky.potok(Prekazky.druh(zona, kus), math.ceil(zona / 8))
end

-- Naradi a jmeno druhu. ostrov = poradi ostrova hrace (bez nej Farmland).
function Prekazky.popis(druh: number, ostrov: number?): Druh
	return DRUHY[biom(ostrov)][(druh - 1) % Prekazky.POCET + 1]
end

-- Je druh na danem ostrove potok?
function Prekazky.potok(druh: number, ostrov: number?): boolean
	return POTOKY[biom(ostrov)][(druh - 1) % Prekazky.POCET + 1] == true
end

local KAMEN = rgb(126, 130, 138)
local KAMEN_TMAVY = rgb(98, 102, 112)
local KAMEN_SVETLY = rgb(152, 156, 164)
local MECH = rgb(92, 150, 70)
local KURA = rgb(112, 84, 58)
local DREVO = rgb(150, 104, 66)
local REZ_DREVA = rgb(214, 176, 120)
local HLINA = rgb(110, 76, 48)
local HLINA_SVETLA = rgb(134, 96, 62)
local PLEVEL = rgb(74, 128, 62)
local KOV = rgb(150, 156, 168)
local KOV_TMAVY = rgb(92, 98, 110)

-- Listi stromu na Farmlandu
local LISTI = { rgb(70, 148, 60), rgb(96, 172, 76) }

-- Blossom: ruzove kvety, tmavy brectan, tresnove drevo, voda potoka
local RUZOVA = rgb(249, 158, 190)
local RUZOVA_SVETLA = rgb(255, 201, 219)
local KVET = rgb(255, 240, 246)
local MECH_SYTY = rgb(70, 142, 72)
local BRECTAN = rgb(48, 116, 66)
local KER = rgb(52, 112, 60)
local SIPEK = rgb(214, 60, 70)
local TRN = rgb(122, 84, 70)
local TRESEN = rgb(120, 70, 62)
local TRESEN_REZ = rgb(222, 170, 146)
local VISTARIE = rgb(190, 150, 232)
local STERK = rgb(164, 152, 136)
local VODA = rgb(64, 164, 226)
local RAKOS = rgb(86, 142, 66)
local DOUTNIK = rgb(110, 72, 48)
local LEKNIN = rgb(56, 150, 84)
local ZDIVO = rgb(170, 166, 158)
local ZARE = rgb(255, 215, 136)
local KREMEN = rgb(255, 140, 190)

-- Frost: led musi byt na svetle zemi videt, proto je modrejsi nez snih
local LED = rgb(126, 190, 236)
local LED_TMAVY = rgb(92, 160, 222)
local LED_SVETLY = rgb(200, 232, 250)
local HLADINA = rgb(92, 172, 232)
local LESK = rgb(232, 248, 255)
local SNIH = rgb(246, 254, 255)
local SNIH_STIN = rgb(190, 218, 242)
local SUCHE_DREVO = rgb(120, 104, 100)
local SLAMA = rgb(206, 194, 150)
local SKALA = rgb(84, 94, 116)
local BOBULE = rgb(226, 70, 76)

local A = CFrame.Angles

local function dil(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, pevny: boolean?): Part
	local p = Studs.dil(rodic, jmeno, cf, velikost, barva)
	if not pevny then
		p.CanCollide = false
	end
	return p
end

-- Kratsi zapis pro nove biomy: poloha a velikost vzhledem k mistu kusu
local function blok(model: Model, m: CFrame, jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3, uhel: CFrame?, pevny: boolean?): Part
	return dil(model, jmeno, m * CFrame.new(x, y, z) * (uhel or CFrame.identity), Vector3.new(sx, sy, sz), barva, pevny)
end

-- Hladky dil bez vystupku: voda, led, rampouch (pruhlednost 0 = plny)
local function hladky(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, pruhlednost: number?): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = pruhlednost or 0
	p.Parent = rodic
	return p
end

local function svitici(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.CanCollide = false
	p.Size = velikost
	p.CFrame = cf
	p.Color = barva
	p.Material = Enum.Material.Neon
	p.Parent = rodic
	return p
end

-- Zarostle okoli kusu: trsy travy, kapradi, kaminky, na Frostu snehove jazyky. Patri k modelu kusu
-- a zmizi s nim. Nekoliduje, nejde zasahnout paprskem a nevrha stin.
type Trs = { jmeno: string, velikost: Vector3, barva: Color3 }
local OKOLI: { { Trs } } = {
	{
		{ jmeno = "Tuft", velikost = Vector3.new(0.8, 1.8, 0.8), barva = rgb(58, 132, 52) },
		{ jmeno = "Tuft", velikost = Vector3.new(1.2, 0.9, 1.2), barva = rgb(118, 192, 84) },
		{ jmeno = "Pebble", velikost = Vector3.new(1, 0.6, 1), barva = KAMEN },
		{ jmeno = "Tuft", velikost = Vector3.new(0.7, 1.3, 0.7), barva = rgb(74, 150, 60) },
	},
	{
		{ jmeno = "Fern", velikost = Vector3.new(1.8, 0.6, 1.8), barva = rgb(56, 128, 72) },
		{ jmeno = "Tuft", velikost = Vector3.new(0.8, 2, 0.8), barva = rgb(104, 168, 84) },
		{ jmeno = "Bloom", velikost = Vector3.new(0.9, 0.7, 0.9), barva = RUZOVA },
		{ jmeno = "Pebble", velikost = Vector3.new(1, 0.6, 1.2), barva = rgb(134, 150, 128) },
		{ jmeno = "Tuft", velikost = Vector3.new(0.7, 1.4, 0.7), barva = rgb(74, 146, 78) },
		{ jmeno = "Bloom", velikost = Vector3.new(0.7, 0.5, 0.7), barva = KVET },
	},
	{
		{ jmeno = "SnowPatch", velikost = Vector3.new(2.4, 0.3, 1.4), barva = SNIH },
		{ jmeno = "Tuft", velikost = Vector3.new(0.6, 1.4, 0.6), barva = SLAMA },
		{ jmeno = "IceChip", velikost = Vector3.new(0.9, 0.7, 0.9), barva = LED },
		{ jmeno = "SnowPatch", velikost = Vector3.new(1.6, 0.5, 1.6), barva = SNIH_STIN },
		{ jmeno = "Tuft", velikost = Vector3.new(0.5, 1, 0.5), barva = rgb(176, 168, 138) },
	},
}
-- Kde okoli lezi: rohy a hrany pudorysu kusu (6 x 6), mimo telo prekazky
local KOLEM = {
	Vector3.new(2.9, 0, 2.7), Vector3.new(-3.1, 0, 0.3), Vector3.new(2.7, 0, -2.9), Vector3.new(0.4, 0, 3.1),
	Vector3.new(-2.9, 0, -2.7), Vector3.new(3.1, 0, -0.5), Vector3.new(-2.8, 0, 2.9), Vector3.new(-0.3, 0, -3.1),
}
-- U potoka jen po stranach koryta, at trsy nestoji ve vode
local PODEL = { Vector3.new(3, 0, 2.2), Vector3.new(-3, 0, -2.4), Vector3.new(3, 0, -1.2), Vector3.new(-3, 0, 1) }

-- Plocha divokeho porostu (na Frostu snehu) pod kusem. Presahuje pudorys kusu, proto ma kazdy druh jinou
-- vysku: v jedne parcele ani pres hranici parcel se nikdy nepotkaji dva stejne druhy, plochy se tedy
-- smeji prekryvat a neproblikavaji. Vrch zustava pod podlahou habitatu (0.24), kdyby stavba stala hned vedle.
-- Na Frostu je plocha stin ve snehu (modrejsi a tmavsi nez zeme) s nizkym ledovym lemem, at je na bile zemi videt.
local POROST = { rgb(64, 146, 56), rgb(98, 164, 80), rgb(184, 212, 240) }
local LEM = rgb(132, 190, 234)
-- Na moste (Shared.Mosty) je plocha uzsi a trsy bliz u kusu, at nic nevisi pres zabradli
local NA_MOSTE = {
	Vector3.new(2.4, 0, 2.9), Vector3.new(-2.4, 0, -2.9), Vector3.new(-2.2, 0, 3), Vector3.new(2.2, 0, -3),
	Vector3.new(0.3, 0, 3.1), Vector3.new(-0.4, 0, -3.1),
}

local function okoli(model: Model, m: CFrame, ostrov: number, d: number, pocet: number, mista: { Vector3 }, strana: number, lem: number)
	local vyska = 0.06 + d * 0.012
	dil(model, "Wild", m * CFrame.new(0, vyska / 2, 0), Vector3.new(strana, vyska, strana), POROST[ostrov]).CastShadow = false
	if ostrov == 3 then
		-- Lem je o 0.03 nizsi nez plocha: s zadnou plochou ani jinym lemem se vyskou nepotka
		dil(model, "Rim", m * CFrame.new(0, (vyska - 0.03) / 2, 0), Vector3.new(strana + lem, vyska - 0.03, strana + lem), LEM).CastShadow = false
	end
	local sada = OKOLI[ostrov]
	-- Kazdy kus ma okoli trochu jine; z polohy, at je pri kazdem postaveni stejne
	local p = m.Position
	local posun = math.floor(math.abs(p.X) * 3 + math.abs(p.Z) * 5)
	for i = 1, pocet do
		local trs = sada[(posun + i * 2) % #sada + 1]
		local kde = mista[(posun + i * 3) % #mista + 1]
		local cast = dil(model, trs.jmeno, m * CFrame.new(kde.X, trs.velikost.Y / 2, kde.Z) * A(0, posun + i, 0), trs.velikost, trs.barva)
		cast.CastShadow = false
	end
end

-- Potok: koryto v pudorysu kusu a hladina. Kdyz v parcele lezi druhy kus potoka (soused = jeho misto),
-- koryto se k nemu natoci a hladina dosahne do pulky cesty, takze oba kusy tvori jeden tok.
-- Bez souseda je to kratky usek s rakosim. zamrzly = led a snih misto vody a kamenu, jiny = druha podoba
-- (lekniny, na ledu kra). Vraci natoceni koryta (pro okoli po stranach).
local function potok(model: Model, misto: CFrame, soused: Vector3?, zamrzly: boolean, jiny: boolean): CFrame
	local m, dosah = misto, 2.6
	if soused then
		local cil = misto:PointToObjectSpace(soused)
		local smer = Vector3.new(cil.X, 0, cil.Z)
		if smer.Magnitude > 6 then
			m = misto * CFrame.lookAt(Vector3.zero, smer) -- mistni -Z miri k sousedovi
			dosah = math.min(smer.Magnitude / 2, 9)
		end
	end
	local dno = if zamrzly then SNIH_STIN else STERK
	dil(model, "Hlavni", m * CFrame.new(0, 0.2, 0), Vector3.new(4.6, 0.4, 6), dno, true)
	if dosah > 3 then
		dil(model, "Bed", m * CFrame.new(0, 0.2, -(3 + dosah) / 2), Vector3.new(3.6, 0.4, dosah - 3), dno)
	end
	local hladina = m * CFrame.new(0, 0.5, (2.6 - dosah) / 2)
	if zamrzly then
		hladky(model, "Ice", hladina, Vector3.new(2.4, 0.2, dosah + 2.6), HLADINA)
		hladky(model, "Shine", m * CFrame.new(0.4, 0.65, 0.2), Vector3.new(0.5, 0.1, 2.4), LESK)
		blok(model, m, "Snow", 1.9, 0.6, 1.2, 1.4, 1.2, 2.4, SNIH)
		blok(model, m, "Snow", -1.9, 0.5, -0.8, 1.4, 1, 2.6, SNIH)
		blok(model, m, "Snow", 1.8, 0.4, -2.1, 1.2, 0.8, 1.4, SNIH_STIN)
		blok(model, m, "Reed", -1.8, 1.4, 2.1, 0.4, 2.2, 0.4, SLAMA)
		blok(model, m, "Reed", -1.4, 1.1, 2.5, 0.4, 1.6, 0.4, SLAMA)
		if jiny then
			hladky(model, "Floe", m * CFrame.new(-0.2, 0.95, -1) * A(0.5, 0.4, 0), Vector3.new(1.4, 0.3, 1.2), LED_SVETLY)
		else
			hladky(model, "Crack", m * CFrame.new(-0.5, 0.63, -0.8) * A(0, 0.6, 0), Vector3.new(0.2, 0.08, 1.6), LED_TMAVY)
		end
	else
		hladky(model, "Water", hladina, Vector3.new(2.4, 0.2, dosah + 2.6), VODA, 0.15)
		blok(model, m, "Stone", 1.9, 0.7, 1.5, 1.2, 1.4, 1.8, KAMEN)
		blok(model, m, "Stone", -1.9, 0.6, -0.4, 1.2, 1.2, 1.4, KAMEN_TMAVY)
		blok(model, m, "Stone", 1.8, 0.5, -1.9, 1.4, 1, 1.2, KAMEN_SVETLY)
		blok(model, m, "Reed", -1.8, 1.5, 2.1, 0.4, 2.6, 0.4, RAKOS)
		blok(model, m, "Reed", -1.4, 1.2, 2.5, 0.4, 2, 0.4, RAKOS)
		blok(model, m, "Cattail", -1.8, 3.2, 2.1, 0.6, 0.9, 0.6, DOUTNIK)
		if jiny then
			hladky(model, "LilyPad", m * CFrame.new(0.4, 0.65, -0.8), Vector3.new(1.2, 0.1, 1.2), LEKNIN)
			blok(model, m, "Lily", 0.4, 0.9, -0.8, 0.5, 0.4, 0.5, RUZOVA_SVETLA)
		else
			blok(model, m, "Step", 0.2, 0.55, 0.6, 1.2, 0.3, 1.2, KAMEN_SVETLY, A(0, 0.4, 0))
			blok(model, m, "Moss", 1.9, 1.5, 1.5, 1.3, 0.2, 1.9, MECH_SYTY)
		end
	end
	return m
end

-- Drobne kostky ze Shared.Zelen patri k modelu prekazky a nekoliduji
local function kladeni(model: Model): Zelen.Poloz
	return function(jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3)
		dil(model, jmeno, cf, velikost, barva)
	end
end

-- Farmland: puvodni sada (kameny, stromy, plevel, hlina)
local ZELENE = Zelen.odstiny(LISTI[1], LISTI[2])
local function farmland(model: Model, misto: CFrame, d: number)
	local listi = LISTI
	local poloz = kladeni(model)
	local nahoda = Random.new(math.floor(math.abs(misto.X) * 11 + math.abs(misto.Z) * 17) + d)
	if d == 1 then -- hromada balvanu
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(3.6, 3, 3.6), KAMEN, true)
		Zelen.kamen(poloz, misto * CFrame.new(0, 1.5, 0), Vector3.new(3.6, 3, 3.6), KAMEN, nil, nahoda)
		dil(model, "Stone", misto * CFrame.new(1.8, 1, 1.6) * A(0, 0.5, 0), Vector3.new(2, 2, 2), KAMEN_TMAVY, true)
		dil(model, "Stone", misto * CFrame.new(-1.8, 0.5, -1.6) * A(0, 0.3, 0), Vector3.new(2, 1, 2), KAMEN_SVETLY)
		dil(model, "Stone", misto * CFrame.new(-0.4, 3.5, 0.2) * A(0, 0.7, 0), Vector3.new(2, 1, 2), KAMEN_SVETLY)
		dil(model, "Pebble", misto * CFrame.new(2.2, 0.5, -1.6), Vector3.new(1, 1, 1), KAMEN_TMAVY)
	elseif d == 2 then -- stary listnaty strom
		dil(model, "Hlavni", misto * CFrame.new(0, 3.5, 0), Vector3.new(2, 7, 2), KURA, true)
		Zelen.kmen(poloz, misto, 7, 2, KURA, nahoda)
		Zelen.listnaty(poloz, "Crown", misto, 7, 3.7, ZELENE, nahoda)
	elseif d == 3 then -- plevel
		dil(model, "Hlavni", misto * CFrame.new(0, 1.2, 0), Vector3.new(2.4, 2.4, 2.4), PLEVEL, true)
		local plevel = Zelen.odstiny(PLEVEL, rgb(104, 160, 76))
		Zelen.ker(poloz, "Weed", misto, 2, plevel, nahoda, 8)
		Zelen.trava(poloz, misto * CFrame.new(2, 0, 1), 4, plevel, nahoda)
		Zelen.trava(poloz, misto * CFrame.new(-2, 0, -1.4), 2.6, plevel, nahoda)
		dil(model, "Flower", misto * CFrame.new(2, 4.25, 1), Vector3.new(1, 0.5, 1), rgb(255, 221, 120))
		dil(model, "Flower", misto * CFrame.new(-0.4, 3.25, 0.2), Vector3.new(1, 0.5, 1), rgb(255, 150, 170))
	elseif d == 4 then -- vysoky kamen s mechem
		dil(model, "Hlavni", misto * CFrame.new(0, 2.5, 0) * A(0, 0.3, 0), Vector3.new(3, 5, 3), KAMEN, true)
		Zelen.kamen(poloz, misto * CFrame.new(0, 2.5, 0) * A(0, 0.3, 0), Vector3.new(3, 5, 3), KAMEN, MECH, nahoda)
		dil(model, "Stone", misto * CFrame.new(1.6, 1, -1.2) * A(0, 0.3, 0), Vector3.new(2, 2, 2), KAMEN_TMAVY, true)
		dil(model, "Moss", misto * CFrame.new(1.6, 2.15, -1.2) * A(0, 0.3, 0), Vector3.new(2.2, 0.4, 2.2), MECH)
	elseif d == 5 then -- jehlican
		dil(model, "Hlavni", misto * CFrame.new(0, 2, 0), Vector3.new(2, 4, 2), KURA, true)
		Zelen.kmen(poloz, misto, 4, 2, KURA, nahoda)
		Zelen.jehlican(poloz, "Crown", misto, 3.4, 3.4, 5, ZELENE, nahoda)
	elseif d == 6 then -- kopec hliny s koreny
		dil(model, "Hlavni", misto * CFrame.new(0, 1, 0), Vector3.new(5, 2, 5), HLINA, true)
		dil(model, "Dirt", misto * CFrame.new(-0.4, 2.5, 0.2), Vector3.new(3, 1, 3), HLINA_SVETLA)
		dil(model, "Dirt", misto * CFrame.new(0.2, 3.25, -0.2), Vector3.new(1, 0.5, 1), HLINA)
		dil(model, "Root", misto * CFrame.new(2.2, 1.6, 1) * A(0, 0.4, 0.5), Vector3.new(0.6, 3, 0.6), KURA)
		dil(model, "Root", misto * CFrame.new(-2, 1.4, -1.4) * A(0.5, 0, -0.4), Vector3.new(0.6, 2.4, 0.6), KURA)
		dil(model, "Grass", misto * CFrame.new(1.4, 2.4, -1.4), Vector3.new(1, 1, 1), PLEVEL)
	elseif d == 7 then -- kamen s krystaly
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(3.8, 3, 3), KAMEN_TMAVY, true)
		Zelen.kamen(poloz, misto * CFrame.new(0, 1.5, 0), Vector3.new(3.8, 3, 3), KAMEN_TMAVY, nil, nahoda)
		dil(model, "Stone", misto * CFrame.new(-1.6, 0.5, 1.6), Vector3.new(2, 1, 2), KAMEN)
		svitici(model, "Crystal", misto * CFrame.new(0.6, 3.8, 0) * A(0.2, 0.4, 0.2), Vector3.new(1, 2.4, 1), rgb(120, 226, 255))
		svitici(model, "Crystal", misto * CFrame.new(-1, 3.4, 0.4) * A(-0.3, 0, 0.3), Vector3.new(0.8, 1.6, 0.8), rgb(150, 240, 255))
		svitici(model, "Crystal", misto * CFrame.new(1.8, 2, 1.4) * A(0.5, 0, -0.5), Vector3.new(0.7, 1.4, 0.7), rgb(120, 226, 255))
	elseif d == 8 then -- parez s vetvi
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(3, 3, 3), KURA, true)
		dil(model, "Cut", misto * CFrame.new(0, 3.1, 0), Vector3.new(2.6, 0.2, 2.6), REZ_DREVA)
		dil(model, "Root", misto * CFrame.new(2, 0.5, 0.6), Vector3.new(1, 1, 2), KURA)
		dil(model, "Root", misto * CFrame.new(-1.8, 0.5, -1), Vector3.new(2, 1, 1), KURA)
		dil(model, "Branch", misto * CFrame.new(-1.8, 3, 0.8) * A(0, 0, 0.8), Vector3.new(0.8, 3, 0.8), KURA)
		dil(model, "Leaf", misto * CFrame.new(-3, 4.2, 0.8), Vector3.new(2, 1, 2), listi[2])
	elseif d == 9 then -- ostruziny
		dil(model, "Hlavni", misto * CFrame.new(0, 0.9, 0), Vector3.new(4.4, 1.8, 3.6), rgb(60, 110, 56), true)
		Zelen.koruna(poloz, "Bush", misto * CFrame.new(0, 1.3, 0), Vector3.new(2.7, 1.5, 2.3), Zelen.odstiny(rgb(60, 110, 56), PLEVEL), nahoda, 13)
		dil(model, "Thorn", misto * CFrame.new(2, 2.4, -1) * A(0.4, 0, -0.5), Vector3.new(0.5, 2.6, 0.5), rgb(96, 70, 56))
		dil(model, "Thorn", misto * CFrame.new(-2.2, 2.2, -1.2) * A(-0.4, 0, 0.5), Vector3.new(0.5, 2.2, 0.5), rgb(96, 70, 56))
		for i, kde in { Vector3.new(1.2, 2.25, 1.2), Vector3.new(-0.6, 3.25, 0.6), Vector3.new(-2, 2.25, 1.4), Vector3.new(0.8, 2.25, -1.6) } do
			dil(model, "Berry", misto * CFrame.new(kde), Vector3.new(0.5, 0.5, 0.5), if i % 2 == 0 then rgb(120, 60, 160) else rgb(214, 60, 90))
		end
	elseif d == 10 then -- kamenne desky
		dil(model, "Hlavni", misto * CFrame.new(0, 0.5, 0), Vector3.new(5, 1, 4), KAMEN, true)
		dil(model, "Slab", misto * CFrame.new(0.4, 1.5, -0.2) * A(0, 0.4, 0), Vector3.new(4, 1, 3), KAMEN_SVETLY, true)
		dil(model, "Slab", misto * CFrame.new(-0.4, 2.5, 0.2) * A(0, -0.3, 0), Vector3.new(3, 1, 2), KAMEN_TMAVY)
		dil(model, "Slab", misto * CFrame.new(2, 1.4, 1.6) * A(0, 0, 0.9), Vector3.new(3, 0.6, 2), KAMEN_TMAVY)
		dil(model, "Moss", misto * CFrame.new(-0.4, 3.1, 0.2) * A(0, -0.3, 0), Vector3.new(1.6, 0.2, 1.2), MECH)
	elseif d == 11 then -- padla klada
		dil(model, "Hlavni", misto * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0), Vector3.new(2.4, 2.4, 6), DREVO, true)
		dil(model, "Cut", misto * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0) * CFrame.new(0, 0, 3.05), Vector3.new(2, 2, 0.2), REZ_DREVA)
		dil(model, "Cut", misto * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0) * CFrame.new(0, 0, -3.05), Vector3.new(2, 2, 0.2), REZ_DREVA)
		dil(model, "Branch", misto * CFrame.new(0.8, 3, -0.8) * A(0, 0.4, -0.5), Vector3.new(0.8, 2.4, 0.8), KURA)
		dil(model, "Leaf", misto * CFrame.new(1.6, 4.2, -0.8), Vector3.new(2, 1, 2), listi[1])
		dil(model, "Moss", misto * CFrame.new(0, 2.5, 0) * A(0, 0.4, 0) * CFrame.new(0, 0, 1), Vector3.new(1.6, 0.2, 2), MECH)
	else -- zakopana bedna
		dil(model, "Hlavni", misto * CFrame.new(0, 0.5, 0), Vector3.new(5, 1, 5), HLINA, true)
		dil(model, "Crate", misto * CFrame.new(0.2, 1.6, 0) * A(0.25, 0.4, 0.15), Vector3.new(3, 3, 3), DREVO, true)
		dil(model, "Plank", misto * CFrame.new(0.2, 1.6, 0) * A(0.25, 0.4, 0.15) * CFrame.new(0, 1.6, 0), Vector3.new(3.2, 0.3, 1), KURA)
		dil(model, "Dirt", misto * CFrame.new(-1.8, 1.5, 1.4), Vector3.new(2, 1, 2), HLINA_SVETLA)
		dil(model, "Dirt", misto * CFrame.new(1.8, 1.25, -1.6), Vector3.new(1, 0.5, 1), HLINA_SVETLA)
		dil(model, "Grass", misto * CFrame.new(-1.8, 2.25, 1.4), Vector3.new(1, 0.5, 1), PLEVEL)
	end
end

-- Blossom: vsechno obrostle mechem, brectanem a kvety
local function blossom(model: Model, m: CFrame, d: number)
	if d == 1 then -- mechove balvany s kvitky
		blok(model, m, "Hlavni", 0, 1.5, 0, 4, 3, 4, KAMEN, nil, true)
		blok(model, m, "Stone", 1.8, 1, 1.6, 2, 2, 2, KAMEN_TMAVY, A(0, 0.5, 0), true)
		blok(model, m, "Stone", -1.8, 0.5, -1.6, 2, 1, 2, KAMEN_SVETLY, A(0, 0.3, 0))
		blok(model, m, "Moss", 0, 3.2, 0, 4.2, 0.4, 4.2, MECH_SYTY)
		blok(model, m, "Moss", 1.8, 2.15, 1.6, 2.2, 0.3, 2.2, MECH, A(0, 0.5, 0))
		blok(model, m, "Moss", -2.15, 1.8, 0.4, 0.3, 2, 1.6, MECH)
		blok(model, m, "Flower", -0.8, 3.65, 0.6, 1, 0.5, 1, RUZOVA)
		blok(model, m, "Flower", 1, 3.6, -1, 0.6, 0.4, 0.6, KVET)
	elseif d == 2 then -- plana tresen s popinavkou
		blok(model, m, "Hlavni", 0, 3, 0, 2, 6, 2, TRESEN, nil, true)
		blok(model, m, "Root", 1.4, 0.5, 0.4, 1, 1, 2, TRESEN)
		blok(model, m, "Branch", 1.6, 4.6, 0, 1, 3, 1, TRESEN, A(0, 0, -0.7))
		local kvety = Zelen.odstiny(RUZOVA, RUZOVA_SVETLA)
		local nahoda = Random.new(math.floor(math.abs(m.X) * 11 + math.abs(m.Z) * 17))
		Zelen.listnaty(kladeni(model), "Crown", m, 6, 3.7, kvety, nahoda)
		blok(model, m, "Vine", -2.6, 4.6, 2.4, 0.5, 2.8, 0.5, BRECTAN)
		blok(model, m, "Vine", 2.2, 4.9, -2.6, 0.5, 2.2, 0.5, BRECTAN)
	elseif d == 4 then -- stara kamenna lucerna obrostla brectanem
		blok(model, m, "Hlavni", 0, 0.5, 0, 3, 1, 3, ZDIVO, nil, true)
		blok(model, m, "Post", 0, 2.5, 0, 1.4, 3, 1.4, ZDIVO, nil, true)
		svitici(model, "Lamp", m * CFrame.new(0, 4.7, 0), Vector3.new(1.8, 1.4, 1.8), ZARE)
		blok(model, m, "Roof", 0, 5.7, 0, 3.2, 0.6, 3.2, KAMEN_TMAVY)
		blok(model, m, "Cap", 0, 6.3, 0, 1.4, 0.6, 1.4, ZDIVO)
		blok(model, m, "Ivy", 0, 2.4, 0.8, 1.6, 2.6, 0.4, BRECTAN)
		blok(model, m, "Ivy", 1.45, 4.6, 1.45, 0.5, 1.8, 0.5, BRECTAN)
		blok(model, m, "Ivy", -0.6, 6.1, -0.9, 1.6, 0.3, 1.2, MECH_SYTY)
	elseif d == 5 then -- padly tresnovy kmen
		local kmen = m * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0)
		dil(model, "Hlavni", kmen, Vector3.new(2.4, 2.4, 6), TRESEN, true)
		dil(model, "Cut", kmen * CFrame.new(0, 0, 3.05), Vector3.new(2, 2, 0.2), TRESEN_REZ)
		dil(model, "Cut", kmen * CFrame.new(0, 0, -3.05), Vector3.new(2, 2, 0.2), TRESEN_REZ)
		blok(model, m, "Branch", 0.8, 3, -0.8, 0.8, 2.4, 0.8, TRESEN, A(0, 0.4, -0.5))
		blok(model, m, "Blossom", 1.6, 4.2, -0.8, 2, 1, 2, RUZOVA)
		dil(model, "Moss", kmen * CFrame.new(0, 1.3, 1), Vector3.new(1.6, 0.2, 2), MECH_SYTY)
		blok(model, m, "Petals", -2.2, 0.1, 1.6, 1.6, 0.2, 1.2, RUZOVA_SVETLA)
	elseif d == 6 then -- hromada okvetnich listku
		blok(model, m, "Hlavni", 0, 0.7, 0, 5, 1.4, 5, RUZOVA, nil, true)
		blok(model, m, "Petals", -0.4, 1.9, 0.2, 3.4, 1, 3.4, RUZOVA_SVETLA)
		blok(model, m, "Petals", 0.2, 2.8, -0.2, 1.6, 0.8, 1.6, KVET)
		blok(model, m, "Twig", 2, 1.8, 1, 0.4, 2.4, 0.4, TRESEN, A(0.4, 0, -0.6))
		blok(model, m, "Petals", 2.9, 0.1, -1.8, 1.4, 0.2, 1, KVET)
		blok(model, m, "Petals", -2.8, 0.1, 2.2, 1, 0.2, 1.4, RUZOVA)
	elseif d == 7 then -- ruzenin
		blok(model, m, "Hlavni", 0, 1.5, 0, 4, 3, 3, KAMEN_TMAVY, nil, true)
		blok(model, m, "Stone", -1.6, 0.5, 1.6, 2, 1, 2, KAMEN)
		svitici(model, "Crystal", m * CFrame.new(0.6, 3.8, 0) * A(0.2, 0.4, 0.2), Vector3.new(1, 2.4, 1), KREMEN)
		svitici(model, "Crystal", m * CFrame.new(-1, 3.4, 0.4) * A(-0.3, 0, 0.3), Vector3.new(0.8, 1.6, 0.8), RUZOVA_SVETLA)
		svitici(model, "Crystal", m * CFrame.new(1.8, 2, 1.4) * A(0.5, 0, -0.5), Vector3.new(0.7, 1.4, 0.7), KREMEN)
		blok(model, m, "Moss", -1.6, 1.1, 1.6, 2.2, 0.2, 2.2, MECH_SYTY)
	elseif d == 8 then -- parez, ze ktereho rasi kvetouci vyhon
		blok(model, m, "Hlavni", 0, 1.5, 0, 3, 3, 3, TRESEN, nil, true)
		blok(model, m, "Cut", 0, 3.1, 0, 2.6, 0.2, 2.6, TRESEN_REZ)
		blok(model, m, "Root", 2, 0.5, 0.6, 1, 1, 2, TRESEN)
		blok(model, m, "Sprout", -1.2, 4, 0.6, 0.6, 2.4, 0.6, TRESEN, A(0, 0, 0.5))
		blok(model, m, "Blossom", -1.9, 5.3, 0.6, 1.6, 1, 1.6, RUZOVA)
		blok(model, m, "Mushroom", 1.8, 1.8, -0.4, 0.6, 0.3, 1, KVET)
		blok(model, m, "Ivy", -1.65, 1.2, -0.6, 0.3, 2.2, 1.4, BRECTAN)
	elseif d == 9 then -- sipkove trni
		blok(model, m, "Hlavni", 0, 1, 0, 5, 2, 4, KER, nil, true)
		blok(model, m, "Bush", -1, 2.5, 0.4, 3, 1, 2, rgb(74, 140, 70))
		blok(model, m, "Thorn", 2, 2.4, -1, 0.5, 2.6, 0.5, TRN, A(0.4, 0, -0.5))
		blok(model, m, "Thorn", -2.2, 2.2, -1.2, 0.5, 2.2, 0.5, TRN, A(-0.4, 0, 0.5))
		blok(model, m, "Hip", 1.2, 2.3, 1.2, 0.6, 0.6, 0.6, SIPEK)
		blok(model, m, "Hip", -2, 2.3, 1.4, 0.6, 0.6, 0.6, SIPEK)
		blok(model, m, "Hip", 0.8, 2.3, -1.6, 0.6, 0.6, 0.6, SIPEK)
		blok(model, m, "Flower", -0.6, 3.2, 0.6, 0.8, 0.4, 0.8, RUZOVA_SVETLA)
	elseif d == 10 then -- zbytek stare zdi
		blok(model, m, "Hlavni", 0, 1, 0, 5, 2, 2, ZDIVO, nil, true)
		blok(model, m, "Block", -1.5, 3, 0, 2, 2, 2, KAMEN, nil, true)
		blok(model, m, "Block", 1.4, 2.5, 0, 1.6, 1, 1.6, KAMEN_SVETLY)
		blok(model, m, "Block", 1.6, 0.5, 2, 2, 1, 2, KAMEN_TMAVY, A(0, 0.5, 0))
		blok(model, m, "Ivy", 0.4, 1.4, 1.15, 2.6, 2.4, 0.3, BRECTAN)
		blok(model, m, "Moss", -1.5, 4.15, 0, 2.2, 0.3, 2.2, MECH_SYTY)
		blok(model, m, "Flower", -2, 4.55, 0.4, 0.6, 0.5, 0.6, RUZOVA)
	else -- d == 11: stara pergola s vistarii
		blok(model, m, "Hlavni", 0, 3, 0, 1.4, 6, 1.4, DREVO, nil, true)
		blok(model, m, "Beam", 0, 6.3, 0, 5.6, 0.6, 1, DREVO)
		blok(model, m, "Vine", -2.2, 4.6, 0, 1, 2.8, 1, VISTARIE)
		blok(model, m, "Vine", 2.3, 5.1, 0, 1, 1.8, 1, RUZOVA)
		blok(model, m, "Vine", 1, 4.8, 0.2, 0.8, 2.4, 0.8, rgb(214, 176, 240))
		blok(model, m, "Ivy", 0, 1.6, 0, 1.8, 2.2, 1.8, BRECTAN)
		blok(model, m, "Leaf", 0, 6.75, 0, 3.4, 0.3, 1.4, MECH_SYTY)
	end
end

-- Frost: led, snih a holy zmrzly porost
local function frost(model: Model, m: CFrame, d: number)
	if d == 1 then -- ledove balvany
		blok(model, m, "Hlavni", 0, 1.5, 0, 4, 3, 4, LED, nil, true)
		blok(model, m, "Ice", 1.8, 1, 1.6, 2, 2, 2, LED_TMAVY, A(0, 0.5, 0), true)
		blok(model, m, "Ice", -1.8, 0.5, -1.6, 2, 1, 2, LED_SVETLY, A(0, 0.3, 0))
		blok(model, m, "Ice", -0.4, 3.6, 0.2, 2, 1.2, 2, LED_SVETLY, A(0, 0.7, 0))
		blok(model, m, "Snow", -0.4, 4.35, 0.2, 2.2, 0.3, 2.2, SNIH, A(0, 0.7, 0))
		blok(model, m, "Snow", 1.8, 2.15, 1.6, 2.2, 0.3, 2.2, SNIH, A(0, 0.5, 0))
	elseif d == 2 then -- zmrzla sucha borovice
		blok(model, m, "Hlavni", 0, 4, 0, 1.6, 8, 1.6, SUCHE_DREVO, nil, true)
		blok(model, m, "Branch", 1.5, 3.4, 0, 0.6, 3, 0.6, SUCHE_DREVO, A(0, 0, -1.1))
		blok(model, m, "Branch", -1.4, 5, 0.2, 0.6, 2.6, 0.6, SUCHE_DREVO, A(0, 0, 1))
		blok(model, m, "Branch", 0.2, 6.2, 1.2, 0.6, 2.2, 0.6, SUCHE_DREVO, A(1, 0, 0))
		blok(model, m, "Branch", 0, 7, -1, 0.5, 1.8, 0.5, SUCHE_DREVO, A(-0.9, 0, 0))
		blok(model, m, "Snow", 0, 8.2, 0, 2, 0.4, 2, SNIH)
		blok(model, m, "Snow", 2.2, 4.35, 0, 1.6, 0.3, 0.9, SNIH)
		hladky(model, "Icicle", m * CFrame.new(-2.3, 4.9, 0.2), Vector3.new(0.3, 1.2, 0.3), LED_SVETLY)
	elseif d == 3 then -- snehova zavej
		blok(model, m, "Hlavni", 0, 0.8, 0, 5, 1.6, 5, SNIH, nil, true)
		blok(model, m, "Snow", -0.4, 2.1, 0.2, 3.6, 1, 3.4, SNIH_STIN)
		blok(model, m, "Snow", -0.8, 3, 0.2, 2, 0.8, 1.6, SNIH)
		blok(model, m, "Snow", 2.9, 0.4, 1, 1.6, 0.8, 2.6, SNIH_STIN)
		blok(model, m, "Grass", 1.6, 2, -1.4, 0.4, 1.2, 0.4, SLAMA)
		blok(model, m, "Grass", 1.9, 1.9, -0.9, 0.4, 1, 0.4, SLAMA)
	elseif d == 4 then -- skala s rampouchy pod previsem
		blok(model, m, "Hlavni", 0, 1.5, 0, 3, 3, 3, SKALA, nil, true)
		blok(model, m, "Slab", 0.2, 3.5, 0, 5.4, 1, 3.4, KAMEN_TMAVY)
		blok(model, m, "Snow", 0.2, 4.2, 0, 5.6, 0.4, 3.6, SNIH)
		hladky(model, "Icicle", m * CFrame.new(2.3, 2.2, 0.8), Vector3.new(0.5, 1.6, 0.5), LED_SVETLY)
		hladky(model, "Icicle", m * CFrame.new(2.5, 2.5, -0.6), Vector3.new(0.4, 1, 0.4), LED)
		hladky(model, "Icicle", m * CFrame.new(-2.1, 2, 0.2), Vector3.new(0.6, 2, 0.6), LED_SVETLY)
		hladky(model, "Icicle", m * CFrame.new(-2.2, 2.5, -1), Vector3.new(0.4, 1, 0.4), LED)
	elseif d == 5 then -- zasnezeny parez
		blok(model, m, "Hlavni", 0, 1.3, 0, 3, 2.6, 3, KURA, nil, true)
		blok(model, m, "Snow", 0, 2.9, 0, 3.4, 0.6, 3.4, SNIH)
		blok(model, m, "Root", 2, 0.5, 0.6, 1, 1, 2, KURA)
		blok(model, m, "Root", -1.8, 0.5, -1, 2, 1, 1, KURA)
		blok(model, m, "Snow", -2.4, 0.3, 1.8, 2, 0.6, 1.6, SNIH_STIN)
		blok(model, m, "Twig", 0.9, 3.8, 0.3, 0.4, 1.4, 0.4, SUCHE_DREVO, A(0, 0, -0.4))
	elseif d == 6 then -- hromada snehovych kouli (nedostaveny snehulak)
		blok(model, m, "Hlavni", -0.8, 1.5, 0, 3, 3, 3, SNIH, nil, true)
		blok(model, m, "Snow", 1.7, 1.2, 0.8, 2.4, 2.4, 2.4, SNIH_STIN, A(0, 0.3, 0), true)
		blok(model, m, "Snow", -0.6, 3.9, 0.2, 2, 2, 2, SNIH, A(0, 0.4, 0))
		blok(model, m, "Snow", 0.6, 0.8, -2, 1.6, 1.6, 1.6, SNIH_STIN)
		blok(model, m, "Twig", 0.9, 4.3, 0.2, 0.3, 2, 0.3, SUCHE_DREVO, A(0, 0, -0.9))
		blok(model, m, "Twig", -2.1, 4.3, 0.2, 0.3, 2, 0.3, SUCHE_DREVO, A(0, 0, 0.9))
	elseif d == 7 then -- skala s ledovymi krystaly
		blok(model, m, "Hlavni", 0, 1.5, 0, 4, 3, 3, SKALA, nil, true)
		blok(model, m, "Stone", -1.6, 0.5, 1.6, 2, 1, 2, KAMEN_TMAVY)
		svitici(model, "Crystal", m * CFrame.new(0.6, 3.8, 0) * A(0.2, 0.4, 0.2), Vector3.new(1, 2.4, 1), rgb(120, 226, 255))
		svitici(model, "Crystal", m * CFrame.new(-1, 3.4, 0.4) * A(-0.3, 0, 0.3), Vector3.new(0.8, 1.6, 0.8), rgb(150, 240, 255))
		svitici(model, "Crystal", m * CFrame.new(1.8, 2, 1.4) * A(0.5, 0, -0.5), Vector3.new(0.7, 1.4, 0.7), rgb(120, 226, 255))
		blok(model, m, "Snow", -1.6, 1.15, 1.6, 2.2, 0.3, 2.2, SNIH)
	elseif d == 8 then -- ojinena klada
		local kmen = m * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0)
		dil(model, "Hlavni", kmen, Vector3.new(2.4, 2.4, 6), rgb(132, 110, 98), true)
		dil(model, "Cut", kmen * CFrame.new(0, 0, 3.05), Vector3.new(2, 2, 0.2), rgb(206, 186, 160))
		dil(model, "Cut", kmen * CFrame.new(0, 0, -3.05), Vector3.new(2, 2, 0.2), rgb(206, 186, 160))
		dil(model, "Snow", kmen * CFrame.new(0, 1.35, 0), Vector3.new(2, 0.3, 5.4), SNIH)
		blok(model, m, "Branch", 0.8, 3, -0.8, 0.6, 2.2, 0.6, SUCHE_DREVO, A(0, 0.4, -0.5))
		blok(model, m, "Snow", 2.4, 0.3, -1.6, 1.6, 0.6, 2, SNIH_STIN)
	elseif d == 10 then -- ledove kry na sobe
		blok(model, m, "Hlavni", 0, 0.5, 0, 5, 1, 4, LED, nil, true)
		blok(model, m, "Sheet", 0.4, 1.5, -0.2, 4, 1, 3, LED_SVETLY, A(0, 0.4, 0), true)
		blok(model, m, "Sheet", -0.4, 2.5, 0.2, 3, 1, 2, LED_TMAVY, A(0, -0.3, 0))
		blok(model, m, "Sheet", 2, 1.9, 1.6, 3, 0.6, 2, LED_SVETLY, A(0, 0, 0.9))
		blok(model, m, "Snow", -0.4, 3.1, 0.2, 1.8, 0.2, 1.4, SNIH, A(0, -0.3, 0))
	else -- d == 11: zmrzly holy ker s bobulemi
		blok(model, m, "Hlavni", 0, 1, 0, 2.4, 2, 2.4, rgb(104, 92, 96), nil, true)
		blok(model, m, "Branch", 1.2, 2.8, 0.4, 0.5, 3, 0.5, SUCHE_DREVO, A(0, 0, -0.6))
		blok(model, m, "Branch", -1.2, 2.6, -0.4, 0.5, 2.6, 0.5, SUCHE_DREVO, A(0, 0, 0.6))
		blok(model, m, "Branch", 0.2, 2.8, 1.2, 0.5, 2.6, 0.5, SUCHE_DREVO, A(0.6, 0, 0))
		blok(model, m, "Branch", -0.2, 2.7, -1.2, 0.5, 2.4, 0.5, SUCHE_DREVO, A(-0.6, 0, 0))
		blok(model, m, "Berry", 2.1, 4, 0.4, 0.6, 0.6, 0.6, BOBULE)
		blok(model, m, "Berry", -1.9, 3.7, -0.4, 0.6, 0.6, 0.6, BOBULE)
		blok(model, m, "Snow", 0, 2.15, 0, 2.6, 0.3, 2.6, SNIH)
	end
end

-- Drobnosti navic, at kusy nejsou jen hranoly (24. 12.): pootoceny sokl rozbije rovne hrany balvanu, parez ma
-- letokruhy, bedna kovani, hromada kouli oblicej. Nic z toho nekoliduje, pevne dily zustavaji, jak byly.
local OSMINA = math.pi / 4
local KLOBOUK = rgb(222, 74, 66)
local TRESENKA = rgb(226, 62, 58)

local function houba(model: Model, m: CFrame, x: number, y: number, z: number, barva: Color3)
	blok(model, m, "Mushroom", x, y + 0.35, z, 0.35, 0.7, 0.35, REZ_DREVA)
	blok(model, m, "Mushroom", x, y + 0.8, z, 0.95, 0.35, 0.95, barva)
end

local function sokl(model: Model, m: CFrame, strana: number, vyska: number, barva: Color3, uhel: number?)
	blok(model, m, "Base", 0, vyska / 2, 0, strana, vyska, strana, barva, A(0, 0.35 + (uhel or 0), 0))
end

local function drobnosti(model: Model, m: CFrame, o: number, d: number, nahoda: Random)
	local kmen = m * CFrame.new(0, 1.2, 0) * A(0, 0.4, 0)
	if o == 1 then
		if d == 1 then
			sokl(model, m, 4.1, 1.5, KAMEN_TMAVY)
			blok(model, m, "Moss", 1, 3.1, -1.1, 1.6, 0.3, 1.5, MECH)
		elseif d == 2 then
			if nahoda:NextNumber() < 0.5 then
				blok(model, m, "Apple", -2.1, 5.7, -2, 0.7, 0.7, 0.7, TRESENKA)
				blok(model, m, "Apple", 1.2, 5.7, 2.3, 0.7, 0.7, 0.7, TRESENKA)
			else
				blok(model, m, "Hollow", 0, 3.6, -0.98, 0.9, 1.2, 0.2, rgb(62, 44, 34))
			end
		elseif d == 3 then
			blok(model, m, "Weed", -1.3, 1.9, 1.8, 0.4, 3.8, 0.4, rgb(104, 160, 76))
			blok(model, m, "Flower", -1.3, 4, 1.8, 1, 0.6, 1, rgb(255, 221, 120))
		elseif d == 4 then
			sokl(model, m, 3.3, 2.1, KAMEN_TMAVY, 0.3)
			houba(model, m, -2.1, 0, -1.2, KLOBOUK)
		elseif d == 5 then
			houba(model, m, 1.9, 0, -1.4, KLOBOUK)
		elseif d == 6 then
			sokl(model, m, 4.7, 1.3, HLINA_SVETLA)
			blok(model, m, "Pebble", -1.3, 2.2, -1.7, 0.9, 0.6, 0.8, KAMEN, A(0, 0.5, 0))
		elseif d == 7 then
			sokl(model, m, 3.9, 1.3, KAMEN)
			svitici(model, "Crystal", m * CFrame.new(-2, 1.3, -1.2) * A(0.3, 0.3, 0.5), Vector3.new(0.5, 1.4, 0.5), rgb(150, 240, 255))
		elseif d == 8 then
			blok(model, m, "Ring", 0, 3.2, 0, 1.4, 0.1, 1.4, DREVO)
			houba(model, m, 1.9, 0, -1.3, KLOBOUK)
		elseif d == 9 then
			sokl(model, m, 4.6, 1.5, PLEVEL)
		elseif d == 10 then
			blok(model, m, "Grass", 2.1, 1.4, -1.5, 0.6, 0.9, 0.6, MECH)
			blok(model, m, "Grass", -2.2, 1.3, 1.6, 0.8, 0.6, 0.8, PLEVEL)
		elseif d == 11 then
			dil(model, "Ring", kmen * CFrame.new(0, 0, 0), Vector3.new(1.1, 1.1, 6.4), DREVO)
			houba(model, kmen, -0.5, 1.2, -1.6, KLOBOUK)
		else
			local bedna = m * CFrame.new(0.2, 1.6, 0) * A(0.25, 0.4, 0.15)
			dil(model, "Band", bedna * CFrame.new(0, 0.7, 0), Vector3.new(3.14, 0.4, 3.14), KOV_TMAVY)
			dil(model, "Lock", bedna * CFrame.new(0, 0.5, -1.6), Vector3.new(0.7, 0.8, 0.2), rgb(255, 205, 70))
		end
	elseif o == 2 then
		if d == 1 then
			sokl(model, m, 4.1, 1.5, KAMEN_TMAVY)
		elseif d == 2 then
			blok(model, m, "Petals", -1.7, 0.14, 1.4, 1.8, 0.28, 1.2, RUZOVA_SVETLA)
		elseif d == 4 then
			blok(model, m, "Step", 0, 1.2, 0, 2.2, 0.4, 2.2, KAMEN_SVETLY)
		elseif d == 5 then
			dil(model, "Ring", kmen, Vector3.new(1.1, 1.1, 6.4), TRESEN)
			houba(model, kmen, 0.3, 1.2, -1.6, KVET)
		elseif d == 6 then
			sokl(model, m, 4.7, 1, RUZOVA_SVETLA)
		elseif d == 7 then
			sokl(model, m, 3.9, 1.3, KAMEN)
			svitici(model, "Crystal", m * CFrame.new(-2, 1.3, -1.2) * A(0.3, 0.3, 0.5), Vector3.new(0.5, 1.4, 0.5), KREMEN)
		elseif d == 8 then
			blok(model, m, "Ring", 0, 3.2, 0, 1.4, 0.1, 1.4, TRESEN)
		elseif d == 9 then
			sokl(model, m, 4.6, 1.5, MECH_SYTY)
		elseif d == 10 then
			houba(model, m, -2.2, 0, -1.7, RUZOVA)
		end
	elseif d == 1 then
		sokl(model, m, 4.1, 1.5, LED_TMAVY)
	elseif d == 2 then
		sokl(model, m, 2.4, 0.7, SNIH)
	elseif d == 3 then
		sokl(model, m, 4.7, 1.2, SNIH_STIN)
	elseif d == 4 then
		sokl(model, m, 3.3, 1.2, KAMEN_TMAVY)
	elseif d == 6 then
		-- Horni koule ma oblicej: z hromady je nedodelany snehulak
		local hlava = m * CFrame.new(-0.6, 3.9, 0.2) * A(0, 0.4, 0)
		dil(model, "Carrot", hlava * CFrame.new(0, -0.05, -1.35), Vector3.new(0.35, 0.35, 0.9), rgb(255, 150, 60))
		for _, s in { -1, 1 } do
			hladky(model, "Eye", hlava * CFrame.new(s * 0.45, 0.35, -1), Vector3.new(0.26, 0.26, 0.12), rgb(35, 44, 71))
		end
	elseif d == 7 then
		sokl(model, m, 3.9, 1.3, KAMEN_TMAVY)
		svitici(model, "Crystal", m * CFrame.new(-2, 1.3, -1.2) * A(0.3, 0.3, 0.5), Vector3.new(0.5, 1.4, 0.5), rgb(150, 240, 255))
	elseif d == 10 then
		hladky(model, "Icicle", m * CFrame.new(-2.2, 1.5, -1.5) * A(0.2, 0.3, -0.25), Vector3.new(0.5, 1.8, 0.5), LED_SVETLY)
	end
end

-- Stejny druh nevypada na kazdem miste stejne: kus je o trochu svetlejsi nebo tmavsi, strom ma jinak natocenou,
-- siroku a barevnou korunu, plevel jine kvety. Pocita se z polohy, po kazdem postaveni tedy vyjde stejne.
local STROMY: { { [number]: boolean } } = { { [2] = true, [5] = true }, { [2] = true }, { [2] = true } }
local KORUNY: { { Color3 } } = {
	LISTI,
	{ rgb(126, 172, 62), rgb(160, 196, 82) },
	{ rgb(226, 142, 62), rgb(244, 178, 82) },
	{ rgb(52, 126, 82), rgb(76, 156, 102) },
}
local KVITKY = { rgb(255, 221, 120), rgb(255, 150, 170), rgb(186, 150, 246), rgb(255, 250, 236) }

local function obmenit(model: Model, m: CFrame, o: number, d: number, nahoda: Random)
	local odstin = nahoda:NextNumber(-0.09, 0.09)
	local k = if odstin > 0 then Color3.new(1, 1, 1) else Color3.new(0, 0, 0)
	local strom = STROMY[o][d] == true
	local natoceni = A(0, nahoda:NextInteger(0, 3) * math.pi / 2, 0)
	local sirka = nahoda:NextNumber(0.9, 1.12)
	local koruna = KORUNY[nahoda:NextInteger(1, #KORUNY)]
	local kvitek = KVITKY[nahoda:NextInteger(1, #KVITKY)]
	for _, p in model:GetChildren() do
		if not p:IsA("BasePart") or p.Material == Enum.Material.Neon then
			continue
		end
		if o == 1 and p.Name == "Flower" then
			p.Color = kvitek
		elseif o == 1 and strom and (p.Name == "Crown" or p.Name == "Tip") then
			-- Ctyri odstiny koruny (Zelen.odstiny) dostanou stejne poradi v nove barve
			local g, nove = p.Color.G, Zelen.odstiny(koruna[1], koruna[2])
			p.Color = if g < 0.53 then nove.stin elseif g < 0.63 then nove.zaklad elseif g < 0.7 then nove.svetla else nove.slunce
		end
		p.Color = p.Color:Lerp(k, math.abs(odstin))
		if strom and p.Name ~= "Hlavni" then
			local mistni = natoceni * m:ToObjectSpace(p.CFrame)
			if p.Position.Y - m.Position.Y > 4.5 and p.Name ~= "Hollow" and p.Name ~= "Branch" and p.Name ~= "Bark" then
				mistni = CFrame.new(mistni.X * sirka, mistni.Y, mistni.Z * sirka) * mistni.Rotation
				p.Size = Vector3.new(p.Size.X * sirka, p.Size.Y, p.Size.Z * sirka)
			end
			p.CFrame = m * mistni
		end
	end
end

-- Stitek (CollectionService) na dilu "Hit" prekazky, kterou jde odklidit. Dil ma atribut Nastroj.
-- Klient podle nej nad prekazkou toci naradi (Controllers/Znacky).
Prekazky.STITEK = "Prekazka"

-- Stitek celeho modelu prekazky: klient mu zblizka prida jemne pixely (Controllers/Pixely)
Prekazky.STITEK_MODELU = "PixelJunk"

-- Uroven je videt i bez napisu: v kameni je ruda, na stromech visi ovoce, v hline a krovi sviti mince.
-- Dvojka je stribrna nebo cervena, trojka zlata.
local STRIBRO, ZLATO, JABLKO = rgb(222, 232, 242), rgb(255, 204, 64), rgb(226, 62, 58)

local function ozdobitUroven(model: Model, m: CFrame, uroven: number, nastroj: Nastroj, nahoda: Random)
	if uroven < 2 then
		return
	end
	local pocet = if uroven == 3 then 7 else 4
	local koruny: { Part } = {}
	for _, p in model:GetChildren() do
		if p:IsA("Part") and (p.Name == "Crown" or p.Name == "Vine") and p.Size.X >= 2 then
			table.insert(koruny, p)
		end
	end
	local hlavni = model:FindFirstChild("Hlavni") :: Part
	for i = 1, pocet do
		local na = if #koruny > 0 then koruny[(i - 1) % #koruny + 1] else hlavni
		local v = na.Size
		local steny = CFrame.Angles(0, (i + nahoda:NextInteger(0, 1) * 2) * math.pi / 2, 0)
		local napric = i % 2 == 1
		local sirka, hloubka = if napric then v.Z else v.X, if napric then v.X else v.Z
		-- Na mrizce po pul studu, at ruda sedi na vystupcich
		local x = math.round(nahoda:NextNumber(-0.36, 0.36) * sirka * 2) / 2
		local strana = 0.75 + (i % 3) * 0.25
		if #koruny > 0 then
			local cf = na.CFrame * steny * CFrame.new(x, -v.Y / 2 + 0.1, -hloubka / 2 + 0.1)
			dil(model, "Fruit", cf, Vector3.one * strana, if uroven == 3 then ZLATO else JABLKO)
		elseif nastroj == "lopata" then
			local cf = na.CFrame * steny * CFrame.new(x, v.Y / 2 + 0.2, -hloubka / 2 + 0.7) * A(0.5, i, 0.3)
			dil(model, "Coin", cf, Vector3.new(1, 0.3, 1), if uroven == 3 then ZLATO else STRIBRO)
		else
			local y = math.round(nahoda:NextNumber(-0.3, 0.36) * v.Y * 2) / 2
			local cf = na.CFrame * steny * CFrame.new(x, y, -hloubka / 2)
			dil(model, "Ore", cf, Vector3.new(strana, strana, 0.5), if uroven == 3 then ZLATO else STRIBRO)
		end
	end
	if uroven == 3 then
		svitici(model, "Glow", m * CFrame.new(-2.4, 0.5, -2.2) * A(0.4, 0.6, 0), Vector3.new(0.6, 1.2, 0.6), ZLATO)
		svitici(model, "Glow", m * CFrame.new(2.5, 0.4, -1.8) * A(-0.3, 0.2, 0.3), Vector3.new(0.5, 0.9, 0.5), ZLATO)
	end
end

-- Pivot modelu je misto na zemi (podle nej klient pozna, na ktere prekazce se pracuje)
local function usadit(model: Model, misto: CFrame)
	local hlavni = model:FindFirstChild("Hlavni") :: BasePart
	hlavni.PivotOffset = hlavni.CFrame:ToObjectSpace(misto)
	model.PrimaryPart = hlavni
	-- Na dotyk tu nic neceka; kolizi si nechava jen hlavni cast prekazky (stoji hraci v ceste)
	for _, cast in model:GetDescendants() do
		if cast:IsA("BasePart") then
			cast.CanTouch = false
			if not cast.CanCollide then
				cast.CanQuery = false -- koruna stromu nesmi zakryt klik na minci za ni
			end
		end
	end
end

-- Drevena bedna s kovanim. m = stred dna.
local function bedna(model: Model, m: CFrame, s: number)
	dil(model, "Crate", m * CFrame.new(0, s * 0.42, 0), Vector3.new(s, s * 0.84, s), DREVO, true)
	dil(model, "Lid", m * CFrame.new(0, s * 0.94, 0), Vector3.new(s * 1.1, s * 0.2, s * 1.1), REZ_DREVA)
	for _, x in { -1, 1 } do
		dil(model, "Band", m * CFrame.new(x * s * 0.36, s * 0.53, 0), Vector3.new(s * 0.14, s * 1.08, s * 1.16), KOV_TMAVY)
	end
	dil(model, "Lock", m * CFrame.new(0, s * 0.78, -s * 0.58), Vector3.new(s * 0.26, s * 0.3, s * 0.12), ZLATO)
end

-- Prekazka je pryc a pod ni se objevila zakopana bedna. Model zustava stejny (i s vyzvou v dilu Hit), meni se
-- jen jeho dily. krok = kolikrat uz do ni hrac kopl: bedna je pokazde vic venku.
function Prekazky.odkrytBednu(model: Model, misto: CFrame, krok: number)
	model:ScaleTo(1)
	for _, cast in model:GetChildren() do
		if cast:IsA("BasePart") and cast.Name ~= "Hit" then
			cast:Destroy()
		end
	end
	dil(model, "Hlavni", misto * CFrame.new(0, 0.2, 0), Vector3.new(6, 0.4, 6), HLINA, true)
	dil(model, "Hole", misto * CFrame.new(0, 0.32, 0), Vector3.new(4.4, 0.3, 4.4), rgb(70, 47, 32))
	bedna(model, misto * CFrame.new(0, if krok > 0 then 0.3 else -1.1, 0) * A(0.16, 0.5, 0.12), 3)
	for i = 0, 5 do
		local h = 0.6 + (i % 3) * 0.4 + krok * 0.3
		dil(model, "Dirt", misto * A(0, i * 1.05, 0) * CFrame.new(0, h / 2, 2.8), Vector3.new(1.6, h, 1.2), if i % 2 == 0 then HLINA_SVETLA else HLINA)
	end
	usadit(model, misto)
end

-- Model prekazky. misto = stred na povrchu travy, ostrov urcuje biom (vzhled). soused = misto druheho
-- kusu potoka v teze parcele (jen u potoku, viz Prekazky.potok): koryto se k nemu natoci.
-- uroven 1 az 3 meni velikost a ozdoby, skryva = z hliny vykukuje roh zakopane bedny.
function Prekazky.postavit(rodic: Instance, misto: CFrame, druh: number, ostrov: number, soused: Vector3?, uroven: number?, skryva: boolean?): Model
	local model = Instance.new("Model")
	model.Name = "Junk"
	local o = biom(ostrov)
	local d = (druh - 1) % Prekazky.POCET + 1
	local u = math.clamp(uroven or 1, 1, 3)
	local jePotok = POTOKY[o][d] == true
	if jePotok then
		local koryto = potok(model, misto, soused, o == 3, d == 12)
		okoli(model, koryto, o, d, 2, PODEL, 7, 0.8)
	else
		if o == 2 then
			blossom(model, misto, d)
		elseif o == 3 then
			frost(model, misto, d)
		else
			farmland(model, misto, d)
		end
		local nahoda = Random.new(math.floor(math.abs(misto.X) * 7 + math.abs(misto.Z) * 13) + d)
		drobnosti(model, misto, o, d, nahoda)
		obmenit(model, misto, o, d, nahoda)
		ozdobitUroven(model, misto, u, DRUHY[o][d].nastroj, nahoda)
		okoli(model, misto, o, d, if o == 1 then 3 else 4, KOLEM, 7, 0.8)
		if skryva then
			dil(model, "Dirt", misto * CFrame.new(2.7, 0.16, 2.6), Vector3.new(3, 0.32, 3), HLINA)
			bedna(model, misto * CFrame.new(2.7, -0.5, 2.6) * A(0.5, 0.7, 0.35), 1.6)
		end
	end
	usadit(model, misto)
	if not jePotok then
		model:ScaleTo(Prekazky.MERITKO[u])
	end
	model:SetAttribute("Uroven", u)
	model:AddTag(Prekazky.STITEK_MODELU)
	model.Parent = rodic
	return model
end

-- Naradi do ruky. Model ma pivot v miste, kde ho postava drzi, a nasada miri po mistni ose -Z
-- (hlava nastroje je na konci -Z, pracovni strana dolu po -Y). Dily jsou ukotvene a nekoliduji:
-- klient je kazdy snimek posouva k ruce (Controllers/Naradi).
function Prekazky.naradi(nastroj: Nastroj): Model
	local model = Instance.new("Model")
	model.Name = "Tool"
	local function kus(jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3)
		local p = Instance.new("Part")
		p.Name = jmeno
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Size = velikost
		p.CFrame = cf
		p.Color = barva
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = model
	end
	if nastroj == "mec" then -- na prisery (Controllers/Prisery): kratky jilec, siroka cepel
		kus("Handle", CFrame.new(0, 0, 0.1), Vector3.new(0.34, 0.34, 1.3), DREVO)
		kus("Pommel", CFrame.new(0, 0, 0.85), Vector3.new(0.55, 0.55, 0.35), rgb(245, 203, 98))
		kus("Guard", CFrame.new(0, 0, -0.7), Vector3.new(0.45, 1.7, 0.4), rgb(245, 203, 98))
		kus("Blade", CFrame.new(0, 0, -2.5), Vector3.new(0.24, 0.85, 3.3), KOV)
		kus("Edge", CFrame.new(0, -0.45, -2.5), Vector3.new(0.12, 0.2, 3.3), rgb(214, 220, 230))
		kus("Tip", CFrame.new(0, 0, -4.35), Vector3.new(0.2, 0.5, 0.5), rgb(214, 220, 230))
		model.WorldPivot = CFrame.identity
		return model
	end
	if nastroj == "srp" then -- na porost (Shared.Porost): kratka rukojet a zahnuta cepel
		kus("Handle", CFrame.new(0, 0, -0.2), Vector3.new(0.36, 0.36, 1.6), DREVO)
		kus("Blade", CFrame.new(0, -0.3, -1.4) * CFrame.Angles(0.5, 0, 0), Vector3.new(0.2, 0.5, 1.3), KOV)
		kus("Blade", CFrame.new(0, -1.1, -2.1) * CFrame.Angles(1.2, 0, 0), Vector3.new(0.2, 0.5, 1.3), KOV)
		kus("Tip", CFrame.new(0, -1.95, -2.1) * CFrame.Angles(2, 0, 0), Vector3.new(0.16, 0.34, 0.9), rgb(214, 220, 230))
		model.WorldPivot = CFrame.identity
		return model
	end
	local nasada = if nastroj == "lopata" then 4.6 elseif nastroj == "kladivo" then 2.8 else 4
	kus("Handle", CFrame.new(0, 0, -nasada / 2 + 0.7), Vector3.new(0.34, 0.34, nasada), DREVO)
	local konec = -nasada + 0.7
	if nastroj == "krumpac" then
		kus("Head", CFrame.new(0, 0, konec), Vector3.new(0.5, 0.6, 0.6), KOV_TMAVY)
		kus("Pick", CFrame.new(0, -0.9, konec) * CFrame.Angles(0.25, 0, 0), Vector3.new(0.36, 1.5, 0.4), KOV)
		kus("Pick", CFrame.new(0, 0.9, konec) * CFrame.Angles(-0.25, 0, 0), Vector3.new(0.36, 1.5, 0.4), KOV)
		kus("Tip", CFrame.new(0, -1.75, konec + 0.22), Vector3.new(0.24, 0.5, 0.26), KOV)
		kus("Tip", CFrame.new(0, 1.75, konec + 0.22), Vector3.new(0.24, 0.5, 0.26), KOV)
	elseif nastroj == "sekera" then
		kus("Head", CFrame.new(0, 0, konec), Vector3.new(0.5, 0.6, 0.7), KOV_TMAVY)
		kus("Blade", CFrame.new(0, -0.8, konec), Vector3.new(0.3, 1.1, 1), KOV)
		kus("Edge", CFrame.new(0, -1.45, konec), Vector3.new(0.14, 0.3, 1.3), rgb(214, 220, 230))
	elseif nastroj == "kladivo" then -- na dostavbu ruin (Systems/Budovy)
		kus("Head", CFrame.new(0, 0, konec), Vector3.new(0.7, 1.7, 0.8), KOV_TMAVY)
		kus("Face", CFrame.new(0, -0.95, konec), Vector3.new(0.85, 0.3, 0.95), KOV)
		kus("Face", CFrame.new(0, 0.95, konec), Vector3.new(0.85, 0.3, 0.95), KOV)
	else
		kus("Neck", CFrame.new(0, 0, konec - 0.2), Vector3.new(0.46, 0.46, 0.6), KOV_TMAVY)
		kus("Blade", CFrame.new(0, -0.1, konec - 1.2), Vector3.new(1.4, 0.2, 1.7), KOV)
		kus("Edge", CFrame.new(0, -0.1, konec - 2.15), Vector3.new(1, 0.16, 0.3), rgb(214, 220, 230))
		kus("Grip", CFrame.new(0, 0, 0.75), Vector3.new(0.9, 0.34, 0.3), DREVO)
	end
	model.WorldPivot = CFrame.identity
	return model
end

return Prekazky
