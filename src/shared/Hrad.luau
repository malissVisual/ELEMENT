--!strict
-- Hrad lihne. Zadani autora 20. 12.: misto pohadkoveho hradu stara kamenna vez jako z hor, o neco
-- mensi, zarostla, se skalami a stromky okolo, starsi, ale ne znicena. Jedno hnizdo je nahore na
-- vezi, dalsi dve si hrac prikoupi a vyrostou jako bocni vezicky po stranach. Vez stoji pres cestu
-- a prujezd pod ni zustal stejne siroky a vysoky jako driv. V okraji hnizda jsou kameny, ktere se
-- rozsveci podle toho, jak blizko je vylihnuti; kdyz je vejce v hlavnim hnizde hotove, zazari ohniste
-- (dily Beacon) na prednich rozich ochozu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)

local Hrad = {}

Hrad.MAX_HNIZD = 3

local KAMEN = Color3.fromRGB(116, 118, 124)
local KAMEN_SVETLY = Color3.fromRGB(142, 142, 138)
local KAMEN_TMAVY = Color3.fromRGB(76, 80, 90)
local SKALA = Color3.fromRGB(100, 102, 110)
local SKALA_TMAVA = Color3.fromRGB(72, 76, 86)
local MECH = Color3.fromRGB(88, 134, 74)
local MECH_SVETLY = Color3.fromRGB(118, 160, 88)
local BRECTAN = Color3.fromRGB(56, 102, 58)
local JEHLICI = Color3.fromRGB(44, 96, 64)
local JEHLICI_SVETLE = Color3.fromRGB(60, 118, 76)
local OKNO = Color3.fromRGB(30, 34, 44)
local SLAMA = Color3.fromRGB(226, 190, 96)
local LATKA = Color3.fromRGB(150, 98, 78) -- vybledla latka, dokud v hnizde neni vejce
local ZHASNUTO = Color3.fromRGB(70, 72, 84)
local ZLATA = Color3.fromRGB(255, 214, 90)
local DREVO = Color3.fromRGB(104, 78, 58)
local VETEV = Color3.fromRGB(104, 74, 52)
local VETEV_SVETLA = Color3.fromRGB(150, 112, 74)
local PRKNO = Color3.fromRGB(176, 118, 70)
local TEPLO = Color3.fromRGB(214, 146, 70) -- svetlo za dvermi na balkon
local KVETY = { Color3.fromRGB(255, 120, 150), Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 244, 236) }

local function dil(model: Model, jmeno: string, povrch: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	return Studs.dil(model, jmeno, povrch * CFrame.new(x, spodek + vyska / 2, z), Vector3.new(sx, vyska, sz), barva)
end

-- Dil jen na pohled: nekoliduje a nejde zasahnout mysi ani paprskem
local function ozdoba(model: Model, jmeno: string, povrch: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	local p = dil(model, jmeno, povrch, x, spodek, z, sx, vyska, sz, barva)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- Uzka strilna s teplym svetlem uvnitr. cf = stena, do ktere se diva -Z.
local function strilna(m: Model, cf: CFrame, x: number, y: number, z: number)
	ozdoba(m, "Slit", cf, x, y, z, 0.7, 2.6, 0.2, OKNO)
	local sklo = ozdoba(m, "Glass", cf, x, y + 0.5, z - 0.05, 0.3, 1.5, 0.14, ZLATA)
	sklo.Material = Enum.Material.Neon
end

-- Vlajka na zerdi. smer = na kterou stranu (osa X) vlaje. Jmena Flag a FlagTip rozhybava Controllers/Drobnosti.
local function vlajka(m: Model, cf: CFrame, x: number, y: number, z: number, smer: number, barva: Color3)
	ozdoba(m, "Pole", cf, x, y, z, 0.32, 4.6, 0.32, DREVO)
	ozdoba(m, "Finial", cf, x, y + 4.6, z, 0.56, 0.56, 0.56, KAMEN_SVETLY)
	-- Drobnosti ohybaji latku od mistniho konce -X: vlajka na levou stranu proto stoji otocena, at vlaje od zerdi
	local otoceni = if smer < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity
	ozdoba(m, "Flag", cf, x + smer * 1.65, y + 2.3, z, 3.3, 2, 0.24, barva).CFrame *= otoceni
	for _, h in { 2.3, 3.6 } do
		ozdoba(m, "FlagTip", cf, x + smer * 3.88, y + h, z, 1.16, 0.7, 0.24, barva).CFrame *= otoceni
	end
end

-- Balvan pootoceny kolem svisle osy, volitelne s mechem navrchu. Da se po nem lezt.
local function balvan(m: Model, povrch: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, uhel: number, barva: Color3, mech: boolean)
	local otoceni = CFrame.Angles(0, math.rad(uhel), 0)
	Studs.dil(m, "Rock", povrch * CFrame.new(x, spodek + vyska / 2, z) * otoceni, Vector3.new(sx, vyska, sz), barva)
	if mech then
		local polstar = Studs.dil(m, "Moss", povrch * CFrame.new(x, spodek + vyska + 0.12, z) * otoceni, Vector3.new(sx * 0.7, 0.24, sz * 0.7), MECH)
		polstar.CanCollide = false
		polstar.CanTouch = false
		polstar.CanQuery = false
	end
end

-- Horsky smrcek: kmen a ctyri patra jehlici
local function smrcek(m: Model, povrch: CFrame, x: number, spodek: number, z: number, vyska: number)
	local k = vyska / 7
	dil(m, "PineTrunk", povrch, x, spodek, z, 0.9 * k, 2 * k, 0.9 * k, DREVO)
	for i, s in { 3.4, 2.6, 1.8, 1 } do
		ozdoba(m, "Pine", povrch, x, spodek + (2 + (i - 1) * 1.25) * k, z, s * k, 1.25 * k, s * k, if i % 2 == 1 then JEHLICI else JEHLICI_SVETLE)
	end
end

-- Vetev trcici z hnizda (jen na ozdobu)
local function vetev(model: Model, misto: CFrame, delka: number, barva: Color3)
	local v = Studs.dil(model, "Twig", misto, Vector3.new(0.35, 0.35, delka), barva)
	v.CanCollide = false
end

-- Capi hnizdo cislo n: miska z vetvi se slamou. Stred dna je v `misto`, pul = polovina strany misky.
-- V okraji je `kamenu` kamenu Crystal_<n>_<i>, ktere ukazuji postup lihnuti. Vraci vysku dna pro vejce.
local function hnizdo(model: Model, misto: CFrame, n: number, pul: number, velke: boolean): number
	local strana = pul * 2
	local dno = Studs.dil(model, "NestBase", misto * CFrame.new(0, 0.5, 0), Vector3.new(strana, 1, strana), VETEV)
	dno.CanCollide = false
	local slama = Studs.dil(model, "Hnizdo", misto * CFrame.new(0, 1.3, 0), Vector3.new(strana - 2, 0.6, strana - 2), SLAMA)
	slama.CanCollide = false
	local okraj = pul - 0.5
	local cislo = 0
	local function kamen(x: number, z: number)
		cislo += 1
		local k = Studs.dil(model, `Crystal_{n}_{cislo}`, misto * CFrame.new(x, 1.5, z), Vector3.new(1, 1, 1), VETEV)
		k.CanCollide = false
	end
	local function klacek(x: number, z: number, i: number)
		local vyska = if i % 2 == 0 then 0.8 else 1.2
		local k = Studs.dil(model, "Rim", misto * CFrame.new(x, 1 + vyska / 2, z), Vector3.new(1, vyska, 1), if i % 2 == 0 then VETEV_SVETLA else VETEV)
		k.CanCollide = false
	end
	if velke then
		-- Obvod 5 x 5: v rozich a uprostred stran kameny, mezi nimi klacky (po smeru hodin od brany)
		local obvod = { { 0, -1 }, { 1, -1 }, { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { -1, -1 } }
		for i, o in obvod do
			kamen(o[1] * okraj, o[2] * okraj)
			local dalsi = obvod[i % #obvod + 1]
			klacek((o[1] + dalsi[1]) / 2 * okraj, (o[2] + dalsi[2]) / 2 * okraj, i)
		end
		for i, uhel in { 20, 95, 160, 215, 290, 340 } do
			local smer = misto * CFrame.Angles(0, math.rad(uhel), 0)
			vetev(model, smer * CFrame.new(0, 1.1 + (i % 3) * 0.25, -(pul + 0.4)) * CFrame.Angles(math.rad(18), math.rad(i * 37), 0), 2.6, if i % 2 == 0 then VETEV_SVETLA else VETEV)
		end
	else
		-- Male hnizdo 3 x 3: ctyri kameny v rozich, klacky mezi nimi
		for i, o in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
			kamen(o[1] * okraj, o[2] * okraj)
		end
		for i, o in { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } } do
			klacek(o[1] * okraj, o[2] * okraj, i)
		end
		for i, uhel in { 45, 170, 280 } do
			local smer = misto * CFrame.Angles(0, math.rad(uhel), 0)
			vetev(model, smer * CFrame.new(0, 1.2, -(pul + 0.3)) * CFrame.Angles(math.rad(15), math.rad(i * 50), 0), 1.8, VETEV_SVETLA)
		end
	end
	return 1.4
end

local function vejce(model: Model, n: number, druh: Druhy.Druh, misto: CFrame, meritko: number)
	local vzhled = Vajicko.postavit(druh, misto, meritko)
	vzhled.Name = "Vejce_" .. n
	vzhled.Parent = model
end

-- Kde lezi dno hnizda n (vzhledem k povrchu), jak je velke a kolikrat se zvetsuje model misky
local HNIZDA = {
	{ misto = CFrame.new(0, 21, 0), pul = 2.5, velke = true, meritko = 1.8, zvetseni = 1.8 },
	{ misto = CFrame.new(-9.5, 9.4, -1), pul = 1.5, velke = false, meritko = 1.1, zvetseni = 2 },
	{ misto = CFrame.new(9.5, 9.4, -1), pul = 1.5, velke = false, meritko = 1.1, zvetseni = 2 },
}

-- Balkon nad branou (24. 12.: prvni, co novy hrac u mola vidi, ma vypadat obydlene). Osvetlene dvere,
-- drevena ohradka, truhliky s kvety a kvetouci brectan na cele veze. Lezi nad prujezdem, jen na pohled.
local function balkon(m: Model, povrch: CFrame)
	ozdoba(m, "BalconyFrame", povrch, 0, 12.2, -4.32, 2.8, 5.2, 0.3, DREVO)
	local dvere = ozdoba(m, "BalconyDoor", povrch, 0, 12.2, -4.42, 1.8, 4.5, 0.3, TEPLO)
	dvere.Material = Enum.Material.Neon
	dvere.CastShadow = false
	ozdoba(m, "BalconyBar", povrch, 0, 12.2, -4.52, 0.25, 4.5, 0.3, DREVO)
	ozdoba(m, "BalconyBar", povrch, 0, 14.4, -4.52, 1.8, 0.25, 0.28, DREVO)
	local zare = Instance.new("PointLight")
	zare.Color = TEPLO
	zare.Range = 10
	zare.Brightness = 0.4
	zare.Shadows = false
	zare.Parent = dvere
	ozdoba(m, "Balcony", povrch, 0, 11.7, -5.7, 8.6, 0.5, 3.4, PRKNO)
	ozdoba(m, "BalconyRail", povrch, 0, 13.7, -7.2, 8.6, 0.35, 0.45, PRKNO)
	for _, s in { -1, 1 } do
		-- Sikme vzpery pod podlahou, sloupky, bocni zabradli a truhlik s kvety
		Studs.dil(m, "BalconyBrace", povrch * CFrame.new(s * 3.5, 10.7, -5.9) * CFrame.Angles(math.rad(45), 0, 0), Vector3.new(0.6, 0.6, 2.6), DREVO).CanCollide = false
		ozdoba(m, "BalconyPost", povrch, s * 4, 12.2, -7.2, 0.6, 2.1, 0.6, DREVO)
		ozdoba(m, "BalconyPost", povrch, s * 1.4, 12.2, -7.2, 0.4, 1.5, 0.4, DREVO)
		ozdoba(m, "BalconyRail", povrch, s * 4.05, 13.7, -5.6, 0.4, 0.35, 2.7, PRKNO)
		ozdoba(m, "FlowerBox", povrch, s * 2.7, 12.5, -7.62, 2.3, 0.8, 0.6, VETEV)
		ozdoba(m, "BoxLeaves", povrch, s * 2.7, 13.3, -7.66, 2.1, 0.4, 0.7, MECH_SVETLY)
		for i, x in { -0.75, 0, 0.75 } do
			ozdoba(m, "BoxBloom", povrch, s * 2.7 + x, 13.55 + (i % 2) * 0.2, -7.8, 0.6, 0.55, 0.6, KVETY[(i + (if s > 0 then 1 else 0)) % #KVETY + 1])
		end
	end
	-- Kvety v brectanu: { x, y }
	for i, k in { { 3.2, 18.6 }, { 4, 17.5 }, { 3.5, 16.9 }, { 4.4, 15.6 } } do
		ozdoba(m, "IvyBloom", povrch, k[1], k[2], -4.52, 0.55, 0.55, 0.22, KVETY[i % #KVETY + 1])
	end
end

-- Hlavni vez pres cestu. Prujezd je 6 studu siroky, u kraju 7,4 a uprostred 9 studu vysoky.
-- pruchod = pod vezi stoji starsi stavba hrace: spodek veze se zuzi na dva pilire u cesty.
local function vez(model: Model, povrch: CFrame, barva: Color3, pruchod: boolean)
	dil(model, "Paving", povrch, 0, 0, 0, 6, 0.22, 11, KAMEN_TMAVY)
	for _, s in { -1, 1 } do
		if pruchod then
			dil(model, "Pier", povrch, s * 3.6, 0, 0, 1.2, 9, 10, KAMEN)
		else
			dil(model, "Plinth", povrch, s * 4.75, 0, 0, 3.5, 1.5, 10.6, KAMEN_TMAVY)
			dil(model, "Wall", povrch, s * 4.5, 1.5, 0, 3, 4, 10, KAMEN)
			dil(model, "Wall", povrch, s * 4.5, 5.5, 0, 3, 3.5, 10, KAMEN:Lerp(KAMEN_SVETLY, 0.5))
		end
		dil(model, "Corbel", povrch, s * 2.7, 7.4, 0, 0.6, 1.6, 10, KAMEN_TMAVY)
		dil(model, "Corbel", povrch, s * 2, 8.2, 0, 0.8, 0.8, 10, KAMEN)
		-- Pochoden na cele veze vedle prujezdu
		local tx = if pruchod then s * 3.6 else s * 4.5
		ozdoba(model, "Torch", povrch, tx, 4.4, -5.25, 0.4, 1.6, 0.4, DREVO)
		ozdoba(model, "TorchCup", povrch, tx, 6, -5.25, 0.7, 0.25, 0.7, KAMEN_TMAVY)
		local plamen = ozdoba(model, "TorchFlame", povrch, tx, 6.25, -5.25, 0.6, 0.9, 0.6, Color3.fromRGB(232, 138, 52))
		plamen.Material = Enum.Material.Neon
		plamen.CastShadow = false
		local zare = Instance.new("PointLight")
		zare.Color = Color3.fromRGB(255, 190, 110)
		zare.Range = 10
		zare.Brightness = 0.5
		zare.Shadows = false
		zare.Parent = plamen
	end
	dil(model, "Arch", povrch, 0, 9, 0, 12, 1.5, 10, KAMEN_SVETLY)
	dil(model, "Keystone", povrch, 0, 8.4, -5.1, 1.6, 2.1, 0.5, KAMEN_SVETLY:Lerp(Color3.new(1, 1, 1), 0.15))
	dil(model, "Belt", povrch, 0, 10.5, 0, 12.6, 0.6, 10.6, KAMEN_TMAVY)
	dil(model, "Step", povrch, 0, 11.1, 0, 10.6, 0.8, 9.4, KAMEN_TMAVY:Lerp(KAMEN, 0.5))
	dil(model, "Keep", povrch, 0, 11.9, 0, 9.5, 4, 8.5, KAMEN)
	dil(model, "Keep", povrch, 0, 15.9, 0, 9.5, 3.6, 8.5, KAMEN:Lerp(KAMEN_SVETLY, 0.45))
	dil(model, "CorbelRing", povrch, 0, 19.5, 0, 10.8, 0.7, 9.8, KAMEN_TMAVY)
	dil(model, "Crown", povrch, 0, 20.2, 0, 12.5, 0.8, 11.5, KAMEN)
	-- Cimburi ochozu. Stara vez: jeden zub chybi, jeden je ulomeny.
	local zuby = {
		{ -5.65, -5.15, 1.4 }, { -3.39, -5.15, 1.4 }, { -1.13, -5.15, 1.4 }, { 3.39, -5.15, 1.4 }, { 5.65, -5.15, 1.4 },
		{ -5.65, 5.15, 1.4 }, { -3.39, 5.15, 0.6 }, { -1.13, 5.15, 1.4 }, { 1.13, 5.15, 1.4 }, { 3.39, 5.15, 1.4 }, { 5.65, 5.15, 1.4 },
		{ -5.65, -1.7, 1.4 }, { -5.65, 1.7, 1.4 }, { 5.65, -1.7, 1.4 },
	}
	for i, zub in zuby do
		dil(model, "Merlon", povrch, zub[1], 21, zub[2], 1.2, zub[3], 1.2, if i % 3 == 0 then KAMEN_SVETLY elseif i % 3 == 1 then KAMEN else KAMEN_TMAVY:Lerp(KAMEN, 0.6))
	end
	-- Ohniste na prednich rozich: rozzari se, kdyz je vejce v hlavnim hnizde hotove (Hrad.postup)
	for _, s in { -1, 1 } do
		ozdoba(model, "Brazier", povrch, s * 5.65, 22.4, -5.15, 1.5, 0.4, 1.5, KAMEN_TMAVY)
		ozdoba(model, "Beacon", povrch, s * 5.65, 22.8, -5.15, 0.9, 0.8, 0.9, ZHASNUTO)
	end
	-- Vlajka na zadnim levem rohu vlaje ven z veze, at nezasahuje do hnizda
	vlajka(model, povrch, -5.65, 22.4, 5.15, -1, barva)
	-- Strilny do vsech ctyr stran
	balkon(model, povrch) -- vpredu misto strilny
	strilna(model, povrch * CFrame.Angles(0, math.pi, 0), 0, 14.4, -4.3)
	for _, s in { -1, 1 } do
		strilna(model, povrch * CFrame.Angles(0, s * math.pi / 2, 0), 0, 15.4, -4.8)
	end
	-- Roztrepeny praporec v barve prvniho vejce
	ozdoba(model, "BannerRod", povrch, -2.9, 17.2, -4.4, 2.1, 0.2, 0.2, DREVO)
	ozdoba(model, "Banner", povrch, -2.9, 13.8, -4.34, 1.7, 3.4, 0.16, barva)
	ozdoba(model, "BannerTip", povrch, -3.35, 13.3, -4.34, 0.6, 0.5, 0.16, barva)
	ozdoba(model, "BannerTip", povrch, -2.45, 13, -4.34, 0.6, 0.8, 0.16, barva)
	-- Brectan, mech a vystouple kameny: { x, spodek, z, sirka, vyska, hloubka, barva }
	local porost: { { any } } = {
		{ 3.6, 16.6, -4.36, 1.6, 2.9, 0.2, BRECTAN },
		{ 4.3, 15, -4.36, 0.8, 1.6, 0.2, MECH_SVETLY },
		{ 4.86, 11.9, -1.5, 0.22, 3.6, 2.4, BRECTAN },
		-- Zadni stena (z = 4,36): porost jen u rohu, |x| >= 3,45. Za vezi se o tuhle stenu opira kamera
		-- hrace na ceste (|x| <= 3) a porost uprostred ji zakryval ctvrtinu obrazu (T47).
		{ -4.1, 11.9, 4.36, 1.3, 3.2, 0.2, MECH },
		{ -4.86, 14.4, 1.2, 0.22, 3.1, 2, BRECTAN },
		{ 4.9, 11.9, 2, 0.7, 0.2, 3, MECH },
		{ -5.9, 21, 3.4, 0.5, 0.2, 2, MECH },
		{ -4.86, 16.9, -2.2, 0.22, 2.6, 1.6, MECH_SVETLY },
		{ 4.1, 17, 4.36, 1.3, 2.5, 0.2, BRECTAN },
		{ 2.6, 14.4, -4.33, 1.4, 0.8, 0.2, KAMEN_TMAVY },
		{ -1.4, 18.2, -4.33, 1.4, 0.7, 0.2, KAMEN_SVETLY },
		{ -4, 15.6, 4.33, 1.4, 0.8, 0.2, KAMEN_TMAVY },
	}
	if not pruchod then
		for _, kus in {
			{ -5.1, 1.5, -5.1, 1.8, 4.2, 0.22, BRECTAN },
			{ -4.4, 5.6, -5.13, 1, 2.2, 0.28, MECH }, -- o kousek pred brectanem pod nim, at plochy neblikaji
			{ -6.1, 2, 2, 0.22, 5.5, 3, BRECTAN },
			{ -6.13, 6.5, 0.6, 0.28, 2.6, 1.6, MECH }, -- o kousek pred brectanem pod nim, at plochy neblikaji
			{ 2.5, 1.5, 5.1, 3, 6, 0.22, BRECTAN },
			{ 6.1, 1.5, -2.6, 0.22, 3.2, 2.2, MECH },
			{ 4.2, 3, -5.08, 1.4, 0.8, 0.2, KAMEN_SVETLY },
			{ 4.9, 6.6, -5.08, 1.2, 0.7, 0.2, KAMEN_TMAVY },
			{ -4.6, 1.5, 5.08, 1.6, 0.8, 0.2, KAMEN_TMAVY },
		} do
			table.insert(porost, kus)
		end
	end
	for _, kus in porost do
		ozdoba(model, if kus[7] == KAMEN_TMAVY or kus[7] == KAMEN_SVETLY then "Stone" else "Ivy", povrch, kus[1], kus[2], kus[3], kus[4], kus[5], kus[6], kus[7])
	end
end

-- Bocni vezicka s mistem na dalsi hnizdo (s = -1 vlevo pro druhe hnizdo, 1 vpravo pro treti).
-- Dokud ji hrac nema koupenou, lezi na jejim miste jen stary zaklad zarostly mechem.
local function vezicka(model: Model, povrch: CFrame, s: number, koupena: boolean, pruchod: boolean)
	local x = s * 9.5
	local z = -1
	if not koupena then
		if not pruchod then
			dil(model, "Ruin", povrch, x, 0, z, 5.6, 0.7, 5.6, KAMEN_TMAVY)
			dil(model, "Ruin", povrch, x - 2.2, 0.7, z - 2.2, 1.2, 1.6, 1.2, KAMEN)
			dil(model, "Ruin", povrch, x + 2.2, 0.7, z + 2.2, 1.2, 0.9, 1.2, KAMEN_SVETLY)
			dil(model, "Ruin", povrch, x + 2.2, 0.7, z - 2.2, 1.2, 0.5, 1.2, KAMEN)
			ozdoba(model, "Moss", povrch, x - 0.3, 0.7, z + 0.4, 3, 0.2, 2.6, MECH)
		end
		return
	end
	if pruchod then
		-- Visuta vezicka na krakorci, zem pod ni zustava volna
		dil(model, "Bracket", povrch, s * 7.25, 5, z, 2.5, 1, 4, KAMEN_TMAVY)
		dil(model, "Link", povrch, s * 6.5, 6, z, 1, 2.6, 3, KAMEN)
		dil(model, "Turret", povrch, x, 6, z, 5, 2.6, 5, KAMEN)
	else
		dil(model, "TurretBase", povrch, x, 0, z, 5.6, 1.2, 5.6, KAMEN_TMAVY)
		dil(model, "Turret", povrch, x, 1.2, z, 5, 4, 5, KAMEN)
		dil(model, "Turret", povrch, x, 5.2, z, 5, 3.4, 5, KAMEN:Lerp(KAMEN_SVETLY, 0.45))
		dil(model, "Link", povrch, s * 6.6, 0, z, 1.2, 5, 3, KAMEN)
		strilna(model, povrch, x, 3.6, z - 2.55)
		ozdoba(model, "Ivy", povrch, x + s * 1.2, 1.2, z - 2.6, 1.6, 3, 0.2, BRECTAN)
		ozdoba(model, "Ivy", povrch, x + s * 2.6, 2.4, z + 0.8, 0.2, 4.4, 2, MECH)
	end
	dil(model, "TurretCap", povrch, x, 8.6, z, 6, 0.8, 6, KAMEN_TMAVY)
end

-- Skaly, smrcky a kapradi kolem veze, vsechno uvnitr pudorysu hradu (Config.HRAD) a mimo cestu
-- Nadvori pred vezi (24. 12.): vlevo kasna, vpravo zlata socha prvniho mazlicka mezi zahonky. Stoji v pruhu
-- mezi vezickami a okrajem rezervy hradu, kde se nestavi, cesta i prujezd zustavaji volne.
-- Vodu, odlesky a rybku v kasne rozhybe Controllers/Nadvori podle jmen dilu.
local VODA = Color3.fromRGB(86, 190, 246)
local PROUD = Color3.fromRGB(176, 238, 255)
local ZLATO = Color3.fromRGB(255, 200, 66)
local ZLATO_TMAVE = Color3.fromRGB(226, 160, 44)
local HLINA = Color3.fromRGB(110, 76, 48)

local function nadvori(model: Model, povrch: CFrame)
	-- Kasna u leve vezicky
	local x, z = -9.5, -4.9
	dil(model, "Basin", povrch, x, 0, z, 5, 0.8, 2, KAMEN_SVETLY)
	ozdoba(model, "FountainWater", povrch, x, 0.7, z - 0.05, 4.3, 0.16, 1.4, VODA)
	for _, s in { -1, 1 } do
		ozdoba(model, "Merlon", povrch, x + s * 2.25, 0.8, z - 0.72, 0.6, 0.5, 0.6, KAMEN)
	end
	ozdoba(model, "FountainWall", povrch, x, 0.8, -4.1, 3.4, 2.6, 0.5, KAMEN)
	ozdoba(model, "FountainWall", povrch, x, 3.4, -4.15, 4, 0.4, 0.9, KAMEN_SVETLY)
	ozdoba(model, "Moss", povrch, x + 1.2, 3.8, -4.15, 1.2, 0.16, 0.7, MECH_SVETLY)
	-- Zlata hlavicka, ze ktere tece voda
	ozdoba(model, "Spout", povrch, x, 2.2, -4.5, 1, 0.85, 0.5, ZLATO)
	for _, s in { -1, 1 } do
		ozdoba(model, "Spout", povrch, x + s * 0.4, 3, -4.45, 0.28, 0.36, 0.28, ZLATO_TMAVE)
	end
	local proud = ozdoba(model, "FountainJet", povrch, x, 0.8, -4.85, 0.5, 1.6, 0.16, PROUD)
	proud.Material = Enum.Material.Neon
	proud.CastShadow = false

	-- Socha: male dracatko s rozevrenymi kridly
	x = 9.8
	dil(model, "Pedestal", povrch, x, 0, z, 3, 0.5, 2, KAMEN)
	dil(model, "Pedestal", povrch, x, 0.5, z + 0.05, 2.1, 1.1, 1.6, KAMEN_SVETLY)
	ozdoba(model, "Plaque", povrch, x, 0.75, z - 0.78, 1.2, 0.5, 0.1, ZLATO)
	ozdoba(model, "Statue", povrch, x, 1.6, z + 0.1, 1, 1.2, 1.1, ZLATO)
	ozdoba(model, "Statue", povrch, x, 2.6, z - 0.2, 1.1, 1, 1, ZLATO)
	ozdoba(model, "Statue", povrch, x, 2.65, z - 0.85, 0.7, 0.4, 0.4, ZLATO_TMAVE)
	for _, s in { -1, 1 } do
		ozdoba(model, "Statue", povrch, x + s * 0.35, 3.55, z, 0.25, 0.55, 0.25, ZLATO_TMAVE)
		ozdoba(model, "StatueWing", povrch, x + s * 1.05, 2, z + 0.4, 1.3, 0.9, 0.18, ZLATO).CFrame *= CFrame.Angles(0, 0, s * 0.5)
		ozdoba(model, "Statue", povrch, x + s * 0.35, 1.6, z - 0.5, 0.35, 0.3, 0.45, ZLATO_TMAVE)
	end
	-- Zahonky vedle sochy
	for i, s in { -1, 1 } do
		ozdoba(model, "Planter", povrch, x + s * 2.35, 0, z, 1.5, 0.4, 1.9, HLINA)
		for j = 1, 3 do
			local vyska = 0.5 + ((i + j) % 3) * 0.25
			ozdoba(model, "Flower", povrch, x + s * 2.35 + (j - 2) * 0.44, 0.4, z + (j % 2) * 0.8 - 0.45, 0.6, vyska, 0.6, KVETY[(i + j) % #KVETY + 1])
		end
	end
end

local function okoli(model: Model, povrch: CFrame)
	nadvori(model, povrch)
	-- { x, spodek, z, sirka, vyska, hloubka, otoceni, tmava, mech }
	for _, b in {
		-- Leva skala za vezi, tri patra
		{ -9.2, 0, 3.6, 5, 4.5, 4.4, 8, false, false },
		{ -8.6, 4.5, 4, 3.2, 3, 3, -18, true, true },
		{ -8.2, 7.5, 4.2, 1.8, 1.8, 1.8, 20, false, true },
		{ -12.4, 0, 4.4, 2.2, 1.6, 2.6, 30, true, true },
		{ -13, 0, -0.5, 1.6, 2.4, 3.4, 8, false, false },
		{ -13, 0, -4.7, 1.5, 1.1, 1.6, -15, false, true },
		-- Prava skala za vezi
		{ 9.4, 0, 3.8, 5.4, 5.2, 4.2, -10, false, false },
		{ 8.8, 5.2, 4.2, 3, 2.6, 2.8, 22, true, true },
		{ 8.4, 7.8, 4.4, 1.6, 1.4, 1.6, -15, false, true },
		{ 13, 0, -1.5, 1.6, 1.4, 2.6, 5, false, true },
	} :: { { any } } do
		balvan(model, povrch, b[1], b[2], b[3], b[4], b[5], b[6], b[7], if b[8] then SKALA_TMAVA else SKALA, b[9])
	end
	-- Mech na vrsku velkych skal, kde z nich rostou smrcky
	ozdoba(model, "Moss", povrch, -10.6, 4.5, 4.4, 2, 0.22, 2.4, MECH)
	ozdoba(model, "Moss", povrch, 11, 5.2, 3.2, 2, 0.22, 2.6, MECH_SVETLY)
	smrcek(model, povrch, -13.1, 0, 2.4, 6.2)
	smrcek(model, povrch, -10.8, 4.5, 4.9, 4)
	smrcek(model, povrch, 13.2, 0, 4.4, 5.6)
	smrcek(model, povrch, 11.1, 5.2, 3.2, 3.6)
	for i, k in { { -6.4, 5.6 }, { -13.2, -2.8 }, { -6.9, -5.6 }, { 6.6, 5.6 }, { 13.3, 1.2 }, { 13.4, -3.4 } } do
		ozdoba(model, "Fern", povrch, k[1], 0, k[2], 0.9, 0.5 + (i % 3) * 0.25, 0.9, if i % 2 == 0 then MECH else MECH_SVETLY)
	end
end

-- Kde lezi spodek vejce v hnizde n vzhledem k povrchu veze (atribut Povrch modelu) a jeho meritko.
-- Klient podle toho stavi vejce pro scenu lihnuti (Controllers/Lihnuti).
function Hrad.vejce(n: number): (CFrame, number)
	local h = HNIZDA[math.clamp(n, 1, Hrad.MAX_HNIZD)]
	return h.misto * CFrame.new(0, 1.4 * h.zvetseni, 0), h.meritko
end

function Hrad.postavit(povrch: CFrame, jmeno: string, pocet: number, druhy: { [number]: Druhy.Druh }, pruchod: boolean?): Model
	local model = Instance.new("Model")
	model.Name = jmeno
	model:SetAttribute("Povrch", povrch)
	local hlavni = druhy[1]
	-- Latka ma barvu prvniho vejce, ztlumenou do kamene, at vez nepusobi pohadkove
	local barva = (if hlavni then Druhy.BARVY_ELEMENTU[hlavni.elementy[1]] else LATKA):Lerp(KAMEN, 0.2)
	local zuzeny = pruchod == true
	vez(model, povrch, barva, zuzeny)
	vezicka(model, povrch, -1, pocet >= 2, zuzeny)
	vezicka(model, povrch, 1, pocet >= 3, zuzeny)
	if not zuzeny then
		okoli(model, povrch)
	end
	-- Neviditelny dil pred prujezdem: klient k nemu vesi vyzvu, ktera otevre okno hnizd
	local dvere = ozdoba(model, "NestDoor", povrch, 0, 1, -7.5, 6, 5, 1, KAMEN)
	dvere.Transparency = 1

	for n = 1, math.clamp(pocet, 1, Hrad.MAX_HNIZD) do
		local h = HNIZDA[n]
		local misto = povrch * h.misto
		-- Zachovat nazvy krystalu primo v modelu pro Hrad.postup.
		local kos = Instance.new("Model")
		kos.WorldPivot = misto
		local dno = hnizdo(kos, misto, n, h.pul, h.velke) * h.zvetseni
		kos:ScaleTo(h.zvetseni)
		for _, cast in kos:GetChildren() do cast.Parent = model end
		kos:Destroy()
		local druh = druhy[n]
		if druh then
			vejce(model, n, druh, misto * CFrame.new(0, dno, 0), h.meritko)
		end
		model:SetAttribute("Sviti_" .. n, -1)
	end
	return model
end

-- Hnizdo na kamenne rimse s vejcem (pokud je druh) pro obrazek v okne hnizd. Stoji kolem pocatku,
-- pivot je dno hnizda. Pomery misky a vejce jsou stejne jako na vezi.
function Hrad.nahledHnizda(druh: Druhy.Druh?, velke: boolean): Model
	local model = Instance.new("Model")
	model.Name = "NestPreview"
	local stred = CFrame.new()
	local h = HNIZDA[if velke then 1 else 2]
	local strana = h.pul * 2 + 2.4
	dil(model, "Ledge", stred, 0, -1, 0, strana, 1, strana, KAMEN_TMAVY)
	dil(model, "Ledge", stred, 0, -2.4, 0, strana - 1.4, 1.4, strana - 1.4, KAMEN)
	local roh = strana / 2 - 0.5
	dil(model, "Merlon", stred, -roh, 0, roh, 1, 1.1, 1, KAMEN_SVETLY)
	dil(model, "Merlon", stred, roh, 0, roh, 1, 0.6, 1, KAMEN)
	ozdoba(model, "Moss", stred, roh - 0.4, 0, -roh, 1.8, 0.16, 1, MECH)
	ozdoba(model, "Ivy", stred, -roh + 0.6, -1.9, -strana / 2 - 0.06, 1.4, 1.9, 0.14, BRECTAN)
	local dno = hnizdo(model, stred, 1, h.pul, h.velke)
	if druh then
		vejce(model, 1, druh, stred * CFrame.new(0, dno, 0), h.meritko / h.zvetseni)
	end
	model.WorldPivot = stred
	return model
end

-- Rozsviti kameny hnizda n podle postupu lihnuti (podil 0 az 1). Hotove vejce v hlavnim hnizde
-- rozzari i majaky. Meni dily jen tehdy, kdyz se pocet rozsvicenych zmenil.
function Hrad.postup(model: Model, n: number, druh: Druhy.Druh?, podil: number)
	local kamenu = if n == 1 then 8 else 4
	local hotovo = druh ~= nil and podil >= 1
	local sviti = if druh then math.clamp(math.floor(podil * kamenu), 0, kamenu) else 0
	local klic = if hotovo then kamenu + 1 else sviti
	if model:GetAttribute("Sviti_" .. n) == klic then
		return
	end
	model:SetAttribute("Sviti_" .. n, klic)
	local barva = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else ZHASNUTO
	local predpona = `Crystal_{n}_`
	for _, prvek in model:GetChildren() do
		if not prvek:IsA("BasePart") then
			continue
		end
		if string.sub(prvek.Name, 1, #predpona) == predpona then
			local cislo = tonumber(string.sub(prvek.Name, #predpona + 1)) or 0
			local zapnuto = cislo <= sviti
			prvek.Color = if hotovo then ZLATA elseif zapnuto then barva else VETEV
			prvek.Material = if zapnuto then Enum.Material.Neon else Enum.Material.Plastic
		elseif n == 1 and prvek.Name == "Beacon" then
			prvek.Color = if hotovo then ZLATA else ZHASNUTO
			prvek.Material = if hotovo then Enum.Material.Neon else Enum.Material.Plastic
			local svetlo = prvek:FindFirstChildOfClass("PointLight")
			if hotovo and not svetlo then
				local nove = Instance.new("PointLight")
				nove.Color = ZLATA
				nove.Range = 9
				nove.Brightness = 0.5
				nove.Parent = prvek
			elseif svetlo and not hotovo then
				svetlo:Destroy()
			end
		end
	end
end

return Hrad
