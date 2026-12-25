--!strict
-- Arena (zadani autora 20. 12.: "na utoceni vytvor budovu arena, kterou si musim koupit a postavit").
-- Stara kamenna arena ve stejnem duchu jako vez lihne: nizke zarostle zdi kolem piskoveho kolbiste,
-- brana se zkrizenymi meci, ctyri rohove pilire (dva s ohnistem, dva s praporcem), stojan s kopimi
-- a cvicny panak. Tady je jen vzhled; koupi, stavbu a souboje ridi server.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Studs = require(ReplicatedStorage.Shared.Studs)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)

local Arena = {}

Arena.STRANA = 22 -- strana pudorysu ve studech
-- Kde pri souboji stoji bojovnici (vzhledem ke stredu areny, na pisku): pri pohledu od brany (-Z)
-- je mazlicek hrace vlevo (+X) a souper z veze vpravo, stejne jako v pruhu okna Battle. Divaji se
-- na sebe pres kamenny znak, od brany jsou oba videt z boku.
Arena.BOJOVNIK = {
	CFrame.new(3.2, 0.37, 0) * CFrame.Angles(0, math.pi / 2, 0),
	CFrame.new(-3.2, 0.37, 0) * CFrame.Angles(0, -math.pi / 2, 0),
}
-- Podoby jsou ruzne velke (mlade asi 1 stud, kral pres 5). Arena.postavitBojovnika proto kazdou posune po jeji
-- ose tak, aby mela nos NOS od stredu: mali stoji bliz u sebe, velci si nelezou do tela.
Arena.NOS = 1.5
Arena.NEJDAL = 6.3 -- dal od stredu podoba nestoji, za ni uz je kamenny stupen pro divaky
Arena.JMENO_SOUBOJE = "Fight" -- model s podobami bojovniku uvnitr modelu Arena
Arena.STITEK_SOUBOJE = "ArenaFight" -- stitek modelu Fight, podle ktereho ho klient najde (Controllers/Zapas)
-- Majitel se na souboj diva kamerou uvnitr areny za branou (Controllers/Zapas): bojovnici jsou z boku
-- a za nimi zadni zed s praporci. Dal nez POHLED_NEJDAL od stredu uz je zed s branou.
Arena.POHLED_NEJDAL = 9
-- Podoby Max by se odsud nevesly: kamera poodstoupi pred branu a klient ji divakovi schova
Arena.POHLED_MAX = 13
Arena.VYSKA_MAX = 6 -- od teto vysky bojovnika
Arena.BRANA = { GatePost = true, Lintel = true, LintelCap = true, Sword = true, SwordHilt = true, GateDecor = true }
-- Kde se ktery dungeon (Boj.DUNGEONY) bojuje: model v obsahu ostrova. Zriceniny (Shared.Zriceniny) maji stejny pudorys
-- i branu jako arena, takze bojovnici, kamera i kontroly nize plati pro vsechny. Kral bojuje v arene.
Arena.MODELY = { "Arena", "DungeonBlossom", "DungeonFrost", "Arena" }
Arena.JMENA_BOJOVNIKU = { "Mine", "Foe" }

-- Podoba jednoho bojovnika: druh, krok mrizky (velikost), faze rustu a jestli je to boss veze
export type Podoba = { druh: string, krok: number, faze: number, boss: boolean? }

local KAMEN = Color3.fromRGB(116, 118, 124)
local KAMEN_SVETLY = Color3.fromRGB(142, 142, 138)
local KAMEN_TMAVY = Color3.fromRGB(76, 80, 90)
local PISEK = Color3.fromRGB(214, 190, 140)
local PISEK_TMAVY = Color3.fromRGB(194, 166, 116)
local MECH = Color3.fromRGB(88, 134, 74)
local MECH_SVETLY = Color3.fromRGB(118, 160, 88)
local BRECTAN = Color3.fromRGB(56, 102, 58)
local DREVO = Color3.fromRGB(104, 78, 58)
local OCEL = Color3.fromRGB(176, 182, 192)
local LATKA = Color3.fromRGB(168, 62, 58)
local SLAMA = Color3.fromRGB(226, 190, 96)
local ZLATA = Color3.fromRGB(255, 214, 90)

local function dil(model: Model, jmeno: string, misto: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	return Studs.dil(model, jmeno, misto * CFrame.new(x, spodek + vyska / 2, z), Vector3.new(sx, vyska, sz), barva)
end

-- Dil jen na pohled: nekoliduje a nejde zasahnout mysi ani paprskem
local function ozdoba(model: Model, jmeno: string, misto: CFrame, x: number, spodek: number, z: number, sx: number, vyska: number, sz: number, barva: Color3): Part
	local p = dil(model, jmeno, misto, x, spodek, z, sx, vyska, sz, barva)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

-- Plamen v ohnisti se svetlem
local function ohen(model: Model, misto: CFrame, x: number, y: number, z: number)
	ozdoba(model, "Brazier", misto, x, y, z, 1.6, 0.4, 1.6, KAMEN_TMAVY)
	local plamen = ozdoba(model, "ArenaFlame", misto, x, y + 0.4, z, 0.9, 1.1, 0.9, Color3.fromRGB(255, 170, 70))
	plamen.Material = Enum.Material.Neon
	plamen.CastShadow = false
	local zare = Instance.new("PointLight")
	zare.Color = Color3.fromRGB(255, 190, 110)
	zare.Range = 14
	zare.Brightness = 1.1
	zare.Shadows = false
	zare.Parent = plamen
end

-- Postavi arenu se stredem v `misto` (povrch travy, brana miri k -Z). Vraci model.
function Arena.postavit(rodic: Instance, misto: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Arena"
	local pul = Arena.STRANA / 2

	-- Kolbiste: pisek, tmavsi kruh ze dvou ctvercu a kamenny znak uprostred
	dil(model, "Sand", misto, 0, 0, 0, 18, 0.3, 18, PISEK)
	ozdoba(model, "Ring", misto, 0, 0.3, 0, 11, 0.06, 11, PISEK_TMAVY)
	local kosy = ozdoba(model, "Ring", misto, 0, 0.3, 0, 11, 0.07, 11, PISEK_TMAVY)
	kosy.CFrame *= CFrame.Angles(0, math.pi / 4, 0)
	local znak = ozdoba(model, "Emblem", misto, 0, 0.36, 0, 2.6, 0.08, 2.6, KAMEN_SVETLY)
	znak.CFrame *= CFrame.Angles(0, math.pi / 4, 0)

	-- Zdi: vzadu a po stranach cele, vpredu dve kratke vedle brany. Jeden kus koruny chybi (stara arena).
	local stred = pul - 0.8
	dil(model, "Wall", misto, 0, 0, stred, 17, 2.4, 1.6, KAMEN)
	dil(model, "WallTop", misto, -3.5, 2.4, stred, 9, 0.7, 1.8, KAMEN_TMAVY)
	dil(model, "WallTop", misto, 5.5, 2.4, stred, 5, 0.7, 1.8, KAMEN_TMAVY)
	for _, s in { -1, 1 } do
		dil(model, "Wall", misto, s * stred, 0, 0, 1.6, 2.4, 17, if s < 0 then KAMEN else KAMEN:Lerp(KAMEN_SVETLY, 0.4))
		dil(model, "WallTop", misto, s * stred, 2.4, 0, 1.8, 0.7, 17, KAMEN_TMAVY)
		dil(model, "Wall", misto, s * 6.6, 0, -stred, 4.2, 2.4, 1.6, KAMEN)
		dil(model, "WallTop", misto, s * 6.6, 2.4, -stred, 4.2, 0.7, 1.8, KAMEN_TMAVY)
		-- Kamenny stupen pro divaky uvnitr podel bocni zdi
		dil(model, "Step", misto, s * (stred - 1.5), 0.3, 0.5, 1.4, 0.9, 13, KAMEN_SVETLY)
	end
	dil(model, "Step", misto, 0, 0.3, stred - 1.5, 13, 0.9, 1.4, KAMEN_SVETLY)

	-- Rohove pilire: predni nesou ohniste, zadni praporce
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = sx * stred, sz * stred
			dil(model, "Pillar", misto, x, 0, z, 2.4, 5.6, 2.4, KAMEN:Lerp(KAMEN_TMAVY, 0.25))
			dil(model, "PillarCap", misto, x, 5.6, z, 3, 0.6, 3, KAMEN_TMAVY)
			if sz < 0 then
				ohen(model, misto, x, 6.2, z)
			else
				ozdoba(model, "Moss", misto, x + sx * 0.3, 6.2, z, 1.8, 0.2, 2, MECH)
				ozdoba(model, "BannerRod", misto, x - sx * 1.25, 4.9, z - 1.3, 0.2, 0.2, 1.4, DREVO)
				ozdoba(model, "Banner", misto, x - sx * 1.25, 2.3, z - 1.9, 0.14, 2.7, 1.3, LATKA)
				ozdoba(model, "BannerTip", misto, x - sx * 1.25, 1.8, z - 2.2, 0.14, 0.5, 0.5, LATKA)
			end
		end
	end

	-- Brana: dva sloupy, preklad a zkrizene mece
	for _, s in { -1, 1 } do
		dil(model, "GatePost", misto, s * 3.6, 0, -stred, 1.4, 5.4, 1.8, KAMEN_SVETLY)
		ozdoba(model, "Ivy", misto, s * 3.6, 0.4, -stred - 0.96, 1, 2.6 + s * 0.6, 0.18, BRECTAN)
	end
	dil(model, "Lintel", misto, 0, 5.4, -stred, 9, 1.3, 1.8, KAMEN)
	ozdoba(model, "LintelCap", misto, 0, 6.7, -stred, 9.6, 0.4, 2.1, KAMEN_TMAVY)
	for _, s in { -1, 1 } do
		local mec = ozdoba(model, "Sword", misto, 0, 5.15, -stred - 1, 0.28, 2.4, 0.14, OCEL)
		mec.CFrame *= CFrame.Angles(0, 0, s * math.rad(40))
		local jilec = ozdoba(model, "SwordHilt", misto, 0, 5.95, -stred - 1.04, 0.9, 0.22, 0.16, ZLATA)
		jilec.CFrame = mec.CFrame * CFrame.new(0, -0.8, -0.03)
	end

	-- Stojan s kopimi u zadni zdi
	for _, x in { -1.3, 1.3 } do
		ozdoba(model, "RackPost", misto, 4.6 + x, 1.2, stred - 2.6, 0.3, 2.6, 0.3, DREVO)
	end
	ozdoba(model, "RackBar", misto, 4.6, 3.3, stred - 2.6, 3.2, 0.26, 0.3, DREVO)
	for i, x in { -0.8, 0, 0.8 } do
		ozdoba(model, "Spear", misto, 4.6 + x, 1.2, stred - 2.9, 0.16, 4.2 - i * 0.3, 0.16, DREVO)
		ozdoba(model, "SpearTip", misto, 4.6 + x, 5.4 - i * 0.3, stred - 2.9, 0.34, 0.6, 0.16, OCEL)
	end

	-- Cvicny panak v zadnim levem rohu kolbiste
	dil(model, "DummyPost", misto, -5.2, 0.3, 5, 0.5, 3.2, 0.5, DREVO)
	ozdoba(model, "DummyArms", misto, -5.2, 2.4, 5, 2.6, 0.4, 0.4, DREVO)
	ozdoba(model, "DummyBody", misto, -5.2, 1.5, 5, 1.3, 1.7, 0.9, SLAMA)
	ozdoba(model, "DummyHead", misto, -5.2, 3.5, 5, 1, 1, 1, SLAMA)
	ozdoba(model, "DummyMark", misto, -5.2, 2, 4.52, 0.6, 0.6, 0.08, LATKA)

	-- Porost: brectan na zdech, mech na korune, kapradi u vnejsich rohu
	for _, k in {
		{ -5, 0.3, stred + 0.86, 2.4, 2.2, 0.18, BRECTAN },
		{ 2.4, 1, stred + 0.86, 1.6, 2.1, 0.18, MECH },
		{ stred + 0.86, 0.2, -3, 0.18, 2.6, 3, BRECTAN },
		{ -stred - 0.86, 0.6, 4, 0.18, 1.9, 2.2, MECH },
		{ -stred - 0.86, 0.2, -4.5, 0.18, 2.9, 1.6, BRECTAN },
		{ 2.5, 3.1, stred, 2.2, 0.18, 1.2, MECH_SVETLY },
		{ stred, 3.1, 3, 1.2, 0.18, 3, MECH },
		{ -6.6, 3.1, -stred, 2, 0.18, 1.2, MECH_SVETLY },
	} :: { { any } } do
		ozdoba(model, "Ivy", misto, k[1], k[2], k[3], k[4], k[5], k[6], k[7])
	end
	for i, k in { { -pul + 0.5, pul - 0.4 }, { pul - 0.6, pul - 0.5 }, { pul - 0.4, -4 }, { -pul + 0.4, 1.5 } } do
		ozdoba(model, "Fern", misto, k[1], 0, k[2], 0.9, 0.5 + (i % 3) * 0.25, 0.9, if i % 2 == 0 then MECH else MECH_SVETLY)
	end

	model.WorldPivot = misto
	model.Parent = rodic
	return model
end

-- Zlata korunka s rubinem na hlave bosse (6 dilu). U modelu z kostek stoji na nejvyssim dilu nad hlavou.
local function korunka(tvor: Model)
	local hlava = tvor:FindFirstChild("Head")
	if not hlava or not hlava:IsA("BasePart") then
		return
	end
	local vrch = -math.huge
	local dosah = math.max(hlava.Size.X, hlava.Size.Z) / 2 -- podoba je otocena, sirka a delka hlavy se ve svete prohodi
	for _, d in tvor:GetChildren() do
		if d:IsA("BasePart") and math.abs(d.Position.X - hlava.Position.X) < dosah and math.abs(d.Position.Z - hlava.Position.Z) < dosah then
			vrch = math.max(vrch, d.Position.Y + d.Size.Y / 2)
		end
	end
	local s = math.max(hlava.Size.X, hlava.Size.Z) * 0.62
	local otoceni = tvor:GetPivot().Rotation
	local stred = otoceni + Vector3.new(hlava.Position.X, vrch, hlava.Position.Z)
	if tvor:GetAttribute("Hladky") == true then
		-- Hladka hlava ma v sobe i usi a rohy: lebka se pozna podle oci, korunka sedi hned za nimi
		local oci: { BasePart } = {}
		for _, d in tvor:GetChildren() do
			if d.Name == "Eye" and d:IsA("BasePart") then
				table.insert(oci, d)
			end
		end
		if #oci == 2 then
			local mezi = (oci[1].Position - oci[2].Position).Magnitude
			s = mezi * 1.25
			stred = otoceni + ((oci[1].Position + oci[2].Position) / 2 + Vector3.new(0, oci[1].Size.Y * 0.75, 0) - otoceni.LookVector * mezi * 0.45)
		end
	end
	local function kus(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3): Part
		local p = Studs.dil(tvor, jmeno, stred * CFrame.new(x * s, (y + sy / 2) * s, z * s), Vector3.new(sx, sy, sz) * s, barva)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		return p
	end
	kus("BossCrown", 0, 0, 0, 1, 0.26, 1, ZLATA)
	for _, k in { { -0.38, -0.38 }, { 0.38, -0.38 }, { -0.38, 0.38 }, { 0.38, 0.38 } } do
		kus("BossCrown", k[1], 0.26, k[2], 0.24, 0.34, 0.24, ZLATA)
	end
	local rubin = kus("BossGem", 0, 0.04, -0.53, 0.3, 0.2, 0.08, Color3.fromRGB(235, 64, 72))
	rubin.Material = Enum.Material.Neon
end

-- Prazdny model Fight pro novy souboj. Stary smaze. Podoby do nej stavi kazdy klient sam (Controllers/Zapas,
-- Arena.postavitBojovnika), protoze se za souboje stridaji. Volajici nastavi atributy a teprve potom Parent.
function Arena.kolbiste(model: Model): Model
	local stary = model:FindFirstChild(Arena.JMENO_SOUBOJE)
	if stary then
		stary:Destroy()
	end
	local souboj = Instance.new("Model")
	souboj.Name = Arena.JMENO_SOUBOJE
	souboj.WorldPivot = model:GetPivot()
	CollectionService:AddTag(souboj, Arena.STITEK_SOUBOJE)
	return souboj
end

-- Bezi na tomhle ostrove souboj? obsah = slozka Obsah ostrova
function Arena.bojuje(obsah: Instance?): boolean
	if obsah then
		for _, jmeno in Arena.MODELY do
			local model = obsah:FindFirstChild(jmeno)
			if model and model:FindFirstChild(Arena.JMENO_SOUBOJE) then
				return true
			end
		end
	end
	return false
end

-- Postavi podobu jednoho bojovnika na jeho misto: i = 1 mazlicek hrace (vlevo od brany), 2 souper (vpravo)
function Arena.postavitBojovnika(souboj: Model, i: number, podoba: Podoba): Model?
	local kde = souboj.WorldPivot * Arena.BOJOVNIK[i]
	local tvor = StudsPets.create(podoba.druh, kde, podoba.krok, podoba.faze)
	if not tvor then
		return nil
	end
	tvor.Name = Arena.JMENA_BOJOVNIKU[i]
	-- Nos podoby (predek je -Z) ma byt NOS od stredu areny
	local nos = 0
	for _, d in tvor:GetChildren() do
		if d:IsA("BasePart") then
			nos = math.max(nos, -kde:PointToObjectSpace(d.Position).Z + d.Size.Z / 2)
		end
	end
	local odStredu = math.abs(Arena.BOJOVNIK[i].X)
	tvor:PivotTo(kde * CFrame.new(0, 0, math.min(Arena.NOS + nos, Arena.NEJDAL) - odStredu))
	if podoba.boss then
		korunka(tvor)
	end
	tvor.Parent = souboj
	return tvor
end

return Arena
