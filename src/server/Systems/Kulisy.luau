--!strict
-- Kulisy na mori (zadani autora 20. 12.: vizualni stranka). More mezi ostrovy bylo prazdne, tak na
-- nem stoji tri skalnate ostruvky s majakem, dve kotvici plachetnice, boje podel tras clunu a skaly.
-- Stavi se jednou pri startu serveru, bez cekani. O nicem nerozhoduje: nic se tu nekupuje ani nesbira.
-- Od 24. 12. visi nad obzorem devet letajicich ostrovu s vodopadem: od mola je kazdy hrac vidi po obou
-- stranach veze (asi 38 stupnu vlevo a vpravo), takze svet ma hloubku i nahore.
-- Polohy se pocitaji z Rozlozeni, takze lezi mimo ostrovy, mosty, pristav i trasy clunu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Studs = require(ReplicatedStorage.Shared.Studs)

local Kulisy = {}
local rgb = Color3.fromRGB

-- Kde kulisa lezi. mezi = mezi kterymi dvema ostrovy v kruhu (1 = mezi prvnim a druhym, muze byt
-- i necele cislo). kruh = 0: od je vzdalenost od stredu sveta (more mezi pristavem a ostrovy).
-- kruh = 1: od je vzdalenost za kruhem domovskych ostrovu (more mezi misty dalsich ostrovu).
type Misto = { mezi: number, kruh: number, od: number }

local MAJAKY: { Misto } = {
	{ mezi = 3, kruh = 0, od = 165 },
	{ mezi = 7, kruh = 0, od = 165 },
	{ mezi = 9, kruh = 0, od = 165 },
}
local LODE: { Misto } = {
	{ mezi = 1, kruh = 1, od = 111 },
	{ mezi = 5, kruh = 1, od = 111 },
}
local SKALY: { Misto } = {
	{ mezi = 1.05, kruh = 0, od = 190 },
	{ mezi = 1.95, kruh = 0, od = 178 },
	{ mezi = 4.1, kruh = 0, od = 196 },
	{ mezi = 4.9, kruh = 0, od = 182 },
	{ mezi = 6.05, kruh = 0, od = 174 },
	{ mezi = 8, kruh = 0, od = 192 },
	-- Za kruhem lezi od N2 ostrovy sikmo od rozcesti (Config.OSTROVY x, z): skaly stoji uprostred mezery
	-- mezi dvema hraci, aspon 25 studu od plazi (vypocet v deniku 20. 12.)
	{ mezi = 2, kruh = 1, od = 124 },
	{ mezi = 3, kruh = 1, od = 132 },
	{ mezi = 4, kruh = 1, od = 134 },
	{ mezi = 6, kruh = 1, od = 126 },
	{ mezi = 7.05, kruh = 1, od = 98 },
	{ mezi = 8, kruh = 1, od = 118 },
	{ mezi = 9, kruh = 1, od = 110 },
}
-- Letajici ostrovy: stred v rovine mezi dvema hraci, daleko za ostrovy Blossom a Frost
local LETAJICI_OD = 269 -- za kruhem domovskych ostrovu
local LETAJICI_VYSKA = { 96, 116, 104 }
-- Boje u trasy clunu z pristavu na kazdy domovsky ostrov: od = vzdalenost od stredu sveta,
-- stranou = o kolik lezi vedle trasy (zaporne vlevo pri pohledu z ostrova, tam je cervena)
local BOJE = {
	{ od = 130, stranou = -10 },
	{ od = 205, stranou = 10 },
}

local DNO = -(Config.MORE.HLOUBKA + 1) -- skaly sahaji az do pisku na dne, at nevisi ve vode

local KAMEN = rgb(128, 128, 122)
local KAMEN_TMAVY = rgb(104, 106, 104)
local KAMEN_SVETLY = rgb(152, 152, 146)
local PISEK = rgb(245, 217, 138)
local KER = rgb(70, 148, 60)
local BILA = rgb(244, 236, 214)
local CERVENA = rgb(232, 72, 72)
local MODRA = rgb(23, 57, 80)
local MED = rgb(57, 142, 137)
local DREVO = rgb(130, 77, 52)
local FOSNY = rgb(196, 134, 70)
local PLACHTA = rgb(246, 232, 198)
local ZARE = rgb(255, 215, 136)
local TRAVA = rgb(104, 196, 84)
local HLINA = rgb(150, 104, 70)
local HLINA_TMAVA = rgb(116, 80, 60)
local SNIH = rgb(240, 250, 255)
local VODOPAD = rgb(150, 226, 255)
local PENA = rgb(236, 250, 255)
local RUZOVA = rgb(255, 150, 200)

-- Stred kulisy na hladine, predkem (-Z) ke stredu sveta
local function poloha(m: Misto): CFrame
	local uhel = (m.mezi - 0.5) / Rozlozeni.POCET_OSTROVU * 2 * math.pi
	local r = m.kruh * Rozlozeni.POLOMER_KRUHU + m.od
	local hladina = Config.MORE.HLADINA
	return CFrame.lookAt(Vector3.new(math.cos(uhel) * r, hladina, math.sin(uhel) * r), Vector3.new(0, hladina, 0))
end

local function jenNaPohled(p: BasePart, koliduje: boolean)
	p.CanCollide = koliduje
	p.CanTouch = false
	p.CanQuery = koliduje -- po skale se da chodit, paprsek pod nohama ji musi najit
end

-- Kvadr s vystupky. x a z = stred vzhledem k mistu, y0 a y1 = spodek a vrch nad hladinou.
local function kvadr(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3, koliduje: boolean): Part
	local p = Studs.dil(rodic, jmeno, m * CFrame.new(x, (y0 + y1) / 2, z), Vector3.new(sx, y1 - y0, sz), barva)
	jenNaPohled(p, koliduje)
	return p
end

-- Svitici kostka. dosah = dosah svetla ve studech (0 = jen sviti sama, okoli neosvetluje).
local function svetlo(rodic: Instance, jmeno: string, m: CFrame, x: number, z: number, y0: number, y1: number, strana: number, dosah: number): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.Size = Vector3.new(strana, y1 - y0, strana)
	p.CFrame = m * CFrame.new(x, (y0 + y1) / 2, z)
	p.Color = ZARE
	p.Material = Enum.Material.Neon
	p.CastShadow = false
	jenNaPohled(p, false)
	if dosah > 0 then
		local zare = Instance.new("PointLight")
		zare.Color = ZARE
		zare.Range = dosah
		zare.Brightness = 2
		zare.Shadows = false
		zare.Parent = p
	end
	p.Parent = rodic
	return p
end

-- Skalnaty ostruvek s majakem (14 dilu). Dvere miri k pristavu. Po skale i kolem veze se da chodit.
local function majak(rodic: Instance, m: CFrame)
	kvadr(rodic, "Islet", m, 0, 0, DNO, 1.6, 28, 24, KAMEN, true)
	kvadr(rodic, "Ledge", m, -3, 2, 1.6, 3.6, 18, 16, KAMEN_TMAVY, true)
	kvadr(rodic, "Sand", m, 9, -6, 1.6, 2.2, 8, 10, PISEK, true)
	kvadr(rodic, "Boulder", m, 10, 7, 1.6, 5.6, 6, 5, KAMEN_SVETLY, true)
	kvadr(rodic, "Bush", m, 3, 7, 3.6, 5.6, 4, 4, KER, false)
	kvadr(rodic, "Tower", m, -3, 2, 3.6, 10.6, 8, 8, BILA, true)
	kvadr(rodic, "Tower", m, -3, 2, 10.6, 16.6, 7, 7, CERVENA, true)
	kvadr(rodic, "Tower", m, -3, 2, 16.6, 22.6, 6, 6, BILA, true)
	kvadr(rodic, "Tower", m, -3, 2, 22.6, 27.6, 5, 5, CERVENA, true)
	kvadr(rodic, "Gallery", m, -3, 2, 27.6, 28.6, 8, 8, MODRA, false)
	svetlo(rodic, "Lantern", m, -3, 2, 28.6, 32.6, 4, 60)
	kvadr(rodic, "Roof", m, -3, 2, 32.6, 34.2, 6, 6, MODRA, false)
	kvadr(rodic, "Cap", m, -3, 2, 34.2, 35.8, 2, 2, CERVENA, false)
	kvadr(rodic, "Door", m, -3, -2.1, 3.6, 7.2, 2, 0.4, DREVO, false)
end

-- Kotvici plachetnice (16 dilu). Prid miri dopredu (-Z). Jen na pohled, nekoliduje.
local function lod(rodic: Instance, m: CFrame)
	kvadr(rodic, "Hull", m, 0, 0, -1.6, 2.4, 7, 18, DREVO, false)
	kvadr(rodic, "Bow", m, 0, -11, -1.2, 2.8, 5, 4, DREVO, false)
	kvadr(rodic, "BowTip", m, 0, -14, 0.4, 3.4, 3, 2, DREVO, false)
	kvadr(rodic, "Stern", m, 0, 10.5, -1.6, 4.6, 7, 3, DREVO, false)
	kvadr(rodic, "Deck", m, 0, 0, 2.4, 2.8, 6, 18, FOSNY, false)
	kvadr(rodic, "Band", m, 0, 0, 1.2, 2, 7.4, 18.4, MED, false)
	kvadr(rodic, "Cabin", m, 0, 6.5, 2.8, 5.6, 5, 5, BILA, false)
	kvadr(rodic, "Mast", m, 0, -2, 2.8, 24, 1, 1, DREVO, false)
	kvadr(rodic, "Sail", m, 0, -2.7, 7, 17, 12, 0.4, PLACHTA, false)
	kvadr(rodic, "Sail", m, 0, -2.7, 18, 22.5, 8, 0.4, PLACHTA, false)
	kvadr(rodic, "Yard", m, 0, -2, 17.2, 17.8, 13, 0.6, DREVO, false)
	kvadr(rodic, "Flag", m, 1.7, -2, 22.8, 24, 2.4, 0.2, CERVENA, false)
	kvadr(rodic, "Mast", m, 0, -8, 2.8, 16, 0.8, 0.8, DREVO, false)
	kvadr(rodic, "Sail", m, 0, -8.6, 6, 14, 8, 0.4, PLACHTA, false)
	kvadr(rodic, "Bowsprit", m, 0, -17, 3, 3.6, 0.6, 5, DREVO, false)
	svetlo(rodic, "Lantern", m, 0, 11.5, 4.6, 5.6, 1, 14)
end

-- Tri skaly trcici z vody (3 dily). Tvar je podle semene, takze je pri kazdem startu stejny.
local function skaly(rodic: Instance, m: CFrame, semeno: number)
	local nahoda = Random.new(semeno * 17 + 3)
	local stred = m * CFrame.Angles(0, nahoda:NextNumber(0, 2 * math.pi), 0)
	local function kus(x: number, z: number, vrchOd: number, vrchDo: number, stranaOd: number, stranaDo: number, barva: Color3)
		local vrch = nahoda:NextInteger(vrchOd, vrchDo)
		local sx, sz = nahoda:NextInteger(stranaOd, stranaDo), nahoda:NextInteger(stranaOd, stranaDo)
		local naklon = CFrame.Angles(nahoda:NextNumber(-0.1, 0.1), 0, nahoda:NextNumber(-0.1, 0.1))
		local p = Studs.dil(rodic, "Rock", stred * CFrame.new(x, (DNO + vrch) / 2, z) * naklon, Vector3.new(sx, vrch - DNO, sz), barva)
		jenNaPohled(p, true)
	end
	kus(0, 0, 5, 9, 5, 7, KAMEN)
	kus(4.5, 1.5, 3, 5, 4, 5, KAMEN_TMAVY)
	kus(-4, -2.5, 1, 2, 5, 6, KAMEN_SVETLY)
end

-- Boje (2 dily): plovak a svetylko
local function boje(rodic: Instance, m: CFrame, barva: Color3)
	kvadr(rodic, "Buoy", m, 0, 0, -1, 1.6, 3, 3, barva, false)
	svetlo(rodic, "BuoyLight", m, 0, 0, 1.6, 2.8, 1.2, 0)
end

-- Barvy korun letajicich ostrovu (druh 1 = les, 2 = tresne, 3 = snih s krystaly)
local LISTI = {
	{ rgb(70, 160, 66), rgb(112, 198, 84) },
	{ rgb(249, 146, 176), rgb(255, 196, 216) },
	{ rgb(44, 128, 124), rgb(240, 250, 255) },
}
local NEBE = 1.5 -- meritko letajicich ostrovu (rozmery nize jsou pred zvetsenim)

-- Dil letajiciho ostrova: vysky y0 a y1 jsou od jeho travy (y nad hladinou)
local function vNebi(rodic: Instance, jmeno: string, m: CFrame, y: number, x: number, z: number, y0: number, y1: number, sx: number, sz: number, barva: Color3, neon: boolean): Part
	local p = kvadr(rodic, jmeno, m, x * NEBE, z * NEBE, y + y0 * NEBE, y + y1 * NEBE, sx * NEBE, sz * NEBE, barva, false)
	if neon then
		p.Material = Enum.Material.Neon
	end
	p.CastShadow = false -- stin by lezel na mori daleko od nej a jen by stal vykon
	return p
end

-- Letajici ostrov s vodopadem (23 dilu). m = stred na hladine, y = vyska travy.
-- Vodopad pada na strane k hracum (-Z) az do more.
local function letajici(rodic: Instance, m: CFrame, y: number, druh: number)
	local trava = if druh == 3 then SNIH else TRAVA
	local barvy = LISTI[druh]
	vNebi(rodic, "SkyGrass", m, y, 0, 0, -3, 0, 34, 24, trava, false)
	vNebi(rodic, "SkyGrass", m, y, 1, 0, -2.8, 0.2, 24, 32, trava, false)
	vNebi(rodic, "SkyHill", m, y, 6, 6, 0.2, 5, 16, 12, trava, false)
	vNebi(rodic, "SkyRock", m, y, 0, 0, -10, -2.9, 28, 23, HLINA, false)
	vNebi(rodic, "SkyRock", m, y, 2, 1, -17, -10, 20, 17, HLINA_TMAVA, false)
	vNebi(rodic, "SkyRock", m, y, 1, 2, -24, -17, 12, 11, HLINA, false)
	vNebi(rodic, "SkyRock", m, y, 2, 2, -31, -24, 6, 5, HLINA_TMAVA, false)
	vNebi(rodic, "SkyRock", m, y, -13, 3, -15, -10, 7, 8, HLINA_TMAVA, false)
	vNebi(rodic, "SkyCrystal", m, y, 2, 2, -35, -31, 2.4, 2.4, if druh == 2 then RUZOVA else VODOPAD, true)
	-- Potok a vodopad: spodni kusy jsou sirsi a pruhlednejsi, dole se tristi o hladinu
	vNebi(rodic, "SkyStream", m, y, -6, -6, 0.1, 0.5, 7, 21, VODOPAD, false)
	local dole = -y / NEBE
	vNebi(rodic, "Waterfall", m, y, -6, -17.2, dole * 0.35, 0.4, 7, 1.2, VODOPAD, false).Transparency = 0.1
	vNebi(rodic, "Waterfall", m, y, -6, -17.4, dole * 0.7, dole * 0.35, 8, 1.4, VODOPAD, false).Transparency = 0.22
	vNebi(rodic, "Waterfall", m, y, -6, -17.6, dole, dole * 0.7, 9.4, 1.6, VODOPAD, false).Transparency = 0.36
	vNebi(rodic, "Foam", m, y, -6, -18, dole - 0.7, dole + 1, 15, 8, PENA, false)
	vNebi(rodic, "Foam", m, y, -7, -18.4, dole + 1, dole + 2.6, 9, 5, PENA, false)
	-- Velky strom na kopci je poznat i z dalky, maly stoji u kraje
	vNebi(rodic, "SkyTrunk", m, y, 7, 6, 5, 14, 3, 3, DREVO, false)
	vNebi(rodic, "SkyCrown", m, y, 7, 6, 12, 20, 14, 14, barvy[1], false)
	vNebi(rodic, "SkyCrown", m, y, 7.6, 6, 20, 25, 9, 9, barvy[2], false)
	vNebi(rodic, "SkyTrunk", m, y, 9, -10, 0.2, 5, 1.8, 1.8, DREVO, false)
	vNebi(rodic, "SkyCrown", m, y, 9, -10, 4, 9, 8, 8, barvy[2], false)
	if druh == 3 then
		vNebi(rodic, "SkyIce", m, y, -11, 7, -1, 11, 3, 3, VODOPAD, true)
		vNebi(rodic, "SkyIce", m, y, -7.4, 9, -1, 6, 2, 2, PENA, true)
	else
		vNebi(rodic, "SkyBush", m, y, -11, 7, 0, 3, 5, 5, barvy[2], false)
	end
end

function Kulisy.init()
	local model = Instance.new("Model")
	model.Name = "Scenery"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- obzor ma byt videt odevsad

	for _, m in MAJAKY do
		majak(model, poloha(m))
	end
	for _, m in LODE do
		-- Bokem ke kruhu ostrovu: ze dvou nejblizsich ostrovu je videt trup i plachty
		lod(model, poloha(m) * CFrame.Angles(0, math.pi / 2, 0))
	end
	for i, m in SKALY do
		skaly(model, poloha(m), i)
	end
	for i = 1, Rozlozeni.POCET_OSTROVU do
		letajici(model, poloha({ mezi = i, kruh = 1, od = LETAJICI_OD }), LETAJICI_VYSKA[(i - 1) % 3 + 1], (i - 1) % 3 + 1)
	end
	for index = 1, Rozlozeni.POCET_OSTROVU do
		local ostrov = Rozlozeni.stredOstrova(index)
		for _, b in BOJE do
			-- Ostrov se diva ke stredu sveta, trasa clunu vede po jeho mistni ose -Z
			local kde = ostrov * CFrame.new(b.stranou, 0, -(Rozlozeni.POLOMER_KRUHU - b.od))
			boje(model, kde, if b.stranou < 0 then CERVENA else MED)
		end
	end

	local dilu = 0
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			dilu += 1
		end
	end
	model.Parent = workspace
	print(`[Kulisy] Postaveno {dilu} dilu na mori`)
end

return Kulisy
