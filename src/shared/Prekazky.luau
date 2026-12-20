--!strict
-- Prekazky na parcelach (zadani autora 20. 12.): kameny, stromy a zarostla hlina, ktere hrac po koupi
-- pudy odklidi krumpacem, sekerou nebo lopatou. Tady jsou jen modely ve studs stylu a naradi do ruky,
-- o uklidu rozhoduje server (Systems/Uklid), animaci dela klient (Controllers/Naradi).
--
-- Kazda prekazka se vejde do pudorysu Stavby.KUS (6 x 6), koruny stromu smeji presahovat (nekoliduji).
-- Prvni dil modelu se jmenuje "Hlavni" a je PrimaryPart.
local Studs = require(script.Parent.Studs)

local Prekazky = {}
local rgb = Color3.fromRGB

export type Nastroj = "krumpac" | "sekera" | "lopata"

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

-- Ktery druh lezi na miste (zona, kus). V kazde zone se stridaji vsechny tri nastroje.
function Prekazky.druh(zona: number, kus: number): number
	return (zona * 5 + kus * 7) % Prekazky.POCET + 1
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

-- Farmland: puvodni sada (kameny, stromy, plevel, hlina)
local function farmland(model: Model, misto: CFrame, d: number)
	local listi = LISTI
	if d == 1 then -- hromada balvanu
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(4, 3, 4), KAMEN, true)
		dil(model, "Stone", misto * CFrame.new(1.8, 1, 1.6) * A(0, 0.5, 0), Vector3.new(2, 2, 2), KAMEN_TMAVY, true)
		dil(model, "Stone", misto * CFrame.new(-1.8, 0.5, -1.6) * A(0, 0.3, 0), Vector3.new(2, 1, 2), KAMEN_SVETLY)
		dil(model, "Stone", misto * CFrame.new(-0.4, 3.5, 0.2) * A(0, 0.7, 0), Vector3.new(2, 1, 2), KAMEN_SVETLY)
		dil(model, "Pebble", misto * CFrame.new(2.2, 0.5, -1.6), Vector3.new(1, 1, 1), KAMEN_TMAVY)
	elseif d == 2 then -- stary listnaty strom
		dil(model, "Hlavni", misto * CFrame.new(0, 3.5, 0), Vector3.new(2, 7, 2), KURA, true)
		dil(model, "Root", misto * CFrame.new(1.4, 0.5, 0.4), Vector3.new(1, 1, 2), KURA)
		dil(model, "Root", misto * CFrame.new(-1.2, 0.5, -0.8), Vector3.new(2, 1, 1), KURA)
		dil(model, "Branch", misto * CFrame.new(1.6, 5, 0) * A(0, 0, -0.7), Vector3.new(1, 3, 1), KURA)
		dil(model, "Crown", misto * CFrame.new(0, 8, 0), Vector3.new(6, 4, 6), listi[1])
		dil(model, "Crown", misto * CFrame.new(0.6, 11, -0.4), Vector3.new(4, 2, 4), listi[2])
		dil(model, "Crown", misto * CFrame.new(2.8, 6.4, 0.6), Vector3.new(2, 2, 2), listi[2])
	elseif d == 3 then -- plevel
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(3, 3, 3), PLEVEL, true)
		dil(model, "Weed", misto * CFrame.new(2, 2, 1), Vector3.new(2, 4, 2), rgb(92, 150, 70))
		dil(model, "Weed", misto * CFrame.new(-2, 1, -1.4), Vector3.new(2, 2, 2), rgb(60, 110, 56))
		dil(model, "Weed", misto * CFrame.new(0.6, 1, -2.4), Vector3.new(2, 2, 2), rgb(104, 160, 76))
		dil(model, "Flower", misto * CFrame.new(2, 4.25, 1), Vector3.new(1, 0.5, 1), rgb(255, 221, 120))
		dil(model, "Flower", misto * CFrame.new(-0.4, 3.25, 0.2), Vector3.new(1, 0.5, 1), rgb(255, 150, 170))
	elseif d == 4 then -- vysoky kamen s mechem
		dil(model, "Hlavni", misto * CFrame.new(0, 2.5, 0) * A(0, 0.3, 0), Vector3.new(3, 5, 3), KAMEN, true)
		dil(model, "Stone", misto * CFrame.new(1.6, 1, -1.2) * A(0, 0.3, 0), Vector3.new(2, 2, 2), KAMEN_TMAVY, true)
		dil(model, "Moss", misto * CFrame.new(0, 5.15, 0) * A(0, 0.3, 0), Vector3.new(3.2, 0.4, 3.2), MECH)
		dil(model, "Moss", misto * CFrame.new(-1.2, 3.4, 1.2) * A(0, 0.3, 0), Vector3.new(1, 2, 1), MECH)
		dil(model, "Moss", misto * CFrame.new(1.6, 2.15, -1.2) * A(0, 0.3, 0), Vector3.new(2.2, 0.4, 2.2), MECH)
	elseif d == 5 then -- jehlican
		dil(model, "Hlavni", misto * CFrame.new(0, 2, 0), Vector3.new(2, 4, 2), KURA, true)
		for patro, strana in { 6, 4, 2 } do
			dil(model, "Crown", misto * CFrame.new(0, 3 + patro * 2, 0), Vector3.new(strana, 2, strana), listi[if patro == 3 then 2 else 1])
		end
		dil(model, "Tip", misto * CFrame.new(0, 10.5, 0), Vector3.new(1, 1, 1), listi[2])
	elseif d == 6 then -- kopec hliny s koreny
		dil(model, "Hlavni", misto * CFrame.new(0, 1, 0), Vector3.new(5, 2, 5), HLINA, true)
		dil(model, "Dirt", misto * CFrame.new(-0.4, 2.5, 0.2), Vector3.new(3, 1, 3), HLINA_SVETLA)
		dil(model, "Dirt", misto * CFrame.new(0.2, 3.25, -0.2), Vector3.new(1, 0.5, 1), HLINA)
		dil(model, "Root", misto * CFrame.new(2.2, 1.6, 1) * A(0, 0.4, 0.5), Vector3.new(0.6, 3, 0.6), KURA)
		dil(model, "Root", misto * CFrame.new(-2, 1.4, -1.4) * A(0.5, 0, -0.4), Vector3.new(0.6, 2.4, 0.6), KURA)
		dil(model, "Grass", misto * CFrame.new(1.4, 2.4, -1.4), Vector3.new(1, 1, 1), PLEVEL)
	elseif d == 7 then -- kamen s krystaly
		dil(model, "Hlavni", misto * CFrame.new(0, 1.5, 0), Vector3.new(4, 3, 3), KAMEN_TMAVY, true)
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
		dil(model, "Hlavni", misto * CFrame.new(0, 1, 0), Vector3.new(5, 2, 4), rgb(60, 110, 56), true)
		dil(model, "Bush", misto * CFrame.new(-1, 2.5, 0.4), Vector3.new(3, 1, 2), PLEVEL)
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
		blok(model, m, "Crown", 0, 7.5, 0, 6, 3, 6, RUZOVA)
		blok(model, m, "Crown", 0.6, 10, -0.4, 4, 2, 4, RUZOVA_SVETLA)
		blok(model, m, "Crown", 2.8, 5.8, 0.6, 2, 2, 2, RUZOVA_SVETLA)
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

-- Stitek (CollectionService) na dilu "Hit" prekazky, kterou jde odklidit. Dil ma atribut Nastroj.
-- Klient podle nej nad prekazkou toci naradi (Controllers/Znacky).
Prekazky.STITEK = "Prekazka"

-- Model prekazky. misto = stred na povrchu travy, ostrov urcuje biom (vzhled). soused = misto druheho
-- kusu potoka v teze parcele (jen u potoku, viz Prekazky.potok): koryto se k nemu natoci.
-- naMoste = kus lezi na mostovce (Shared.Mosty): okoli se drzi mezi zabradlim.
function Prekazky.postavit(rodic: Instance, misto: CFrame, druh: number, ostrov: number, soused: Vector3?, naMoste: boolean?): Model
	local model = Instance.new("Model")
	model.Name = "Junk"
	local o = biom(ostrov)
	local d = (druh - 1) % Prekazky.POCET + 1
	if POTOKY[o][d] then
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
		if naMoste then
			okoli(model, misto, o, d, 3, NA_MOSTE, 6, 0.4)
		else
			okoli(model, misto, o, d, if o == 1 then 3 else 4, KOLEM, 7, 0.8)
		end
	end
	-- Pivot modelu je misto na zemi (podle nej klient pozna, na ktere prekazce se pracuje)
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
	local nasada = if nastroj == "lopata" then 4.6 else 4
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
