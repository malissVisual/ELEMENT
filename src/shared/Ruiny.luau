--!strict
-- Ruiny (napad autora N8, 20. 12.): arena a chovna stoji na Farmlandu od zacatku jako zarostle ruiny
-- a hrac je objevi postupem (koupi parcelu a odklidi, co na ruine lezi; pravidla v Shared.Stavby).
-- Tady je jen vzhled: ruina vznikne z hotove stavby (Arena.postavit, Chovna.postavit), takze je to
-- na prvni pohled tataz budova, jen pobourana, sediva, bez svetel a praporu a zarostla.
--   zdi a pilire jsou ruzne vysoke, koruny zdi, preklad brany a strecha chybi nebo lezi na zemi
--   barvy jdou do sedozelene, drevo ztmavlo, okna jsou tmava
--   kolem lezi sut, na zdech mech a brectan, mezi kameny roste trava
-- Vzhled je pokazde stejny (pevne semeno), at ruinu vidi majitel i host stejne.
--
-- Odkryta ruina se dostavuje (zadani autora 24. 12., pravidla Stavby.DOSTAVBA): Ruiny.rozestavet ji rozdeli na
-- ctyri ctvrtiny. Kazda stoji bud jako stara (model Old_<i>), nebo uz jako nova (Built_<i>, dily z hotove stavby).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Chovna = require(ReplicatedStorage.Shared.Chovna)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Studs = require(ReplicatedStorage.Shared.Studs)

local Ruiny = {}

-- Jmeno modelu ruiny v obsahu ostrova podle typu stavby
Ruiny.JMENA = { arena = "ArenaRuin", chovna = "DenRuin" } :: { [string]: string }
Ruiny.STITEK_CASTI = "RebuiltPart" -- prave dostavena ctvrtina (atribut Stavi = cas), klient ji sklada (Controllers/Dostavba)
Ruiny.STITEK_ODKRYTI = "ClearedRuin" -- ruina, ze ktere prave zmizel porost (atribut Odkryto = cas)

local STARY_KAMEN = Color3.fromRGB(104, 112, 104)
local STARE_DREVO = Color3.fromRGB(72, 62, 54)
local SUT = Color3.fromRGB(92, 96, 100)
local SUT_SVETLA = Color3.fromRGB(130, 132, 126)
local HLINA = Color3.fromRGB(122, 122, 96)
local MECH = Color3.fromRGB(88, 134, 74)
local MECH_SVETLY = Color3.fromRGB(118, 160, 88)
local BRECTAN = Color3.fromRGB(56, 102, 58)
local TMA = Color3.fromRGB(30, 34, 44)

-- Co z hotove stavby v ruine neni vubec
local PRYC: { [string]: boolean } = {
	-- arena
	Ring = true, Emblem = true, Brazier = true, ArenaFlame = true, BannerRod = true, Banner = true, BannerTip = true,
	Sword = true, SwordHilt = true, RackPost = true, RackBar = true, Spear = true, SpearTip = true,
	DummyArms = true, DummyBody = true, DummyHead = true, DummyMark = true, Lintel = true, LintelCap = true,
	WallTop = true, PillarCap = true,
	-- chovna
	Heart = true, WindowBar = true, Petal = true, Stem = true, DoorGlow = true, LampArm = true, NestStraw = true,
	SpotMark = true, ChimneyCap = true, DoorArch = true,
}
local KAMENNE: { [string]: boolean } = {
	Wall = true, Pillar = true, GatePost = true, Step = true, Base = true, ParentSpot1 = true, ParentSpot2 = true,
	Chimney = true, DoorPost = true,
}
local DREVENE: { [string]: boolean } = {
	DummyPost = true, FencePost = true, FenceRail = true, LampPost = true, NestBase = true, NestRim = true,
	Beam = true, WindowSill = true, Roof = true,
}

local function jenNaPohled(dil: BasePart)
	dil.CanCollide = false
	dil.CanTouch = false
	dil.CanQuery = false
end

-- Zmeni vysku dilu a spodek necha, kde byl
local function zkratit(dil: BasePart, vyska: number)
	local spodek = dil.CFrame * CFrame.new(0, -dil.Size.Y / 2, 0)
	dil.Size = Vector3.new(dil.Size.X, vyska, dil.Size.Z)
	dil.CFrame = spodek * CFrame.new(0, vyska / 2, 0)
end

-- Dlouhou zed nahradi kusy ruzne vysky (zadna mezera: zdi drzi tvar stavby). Na plne vysokych kusech
-- nekdy zustane tmava koruna, na nizkych mech.
local VYSKY = { 0.42, 1, 0.66, 1, 0.5, 0.8 }
local function rozbit(model: Model, dil: BasePart, nahoda: Random, sKorunou: boolean)
	local podelX = dil.Size.X >= dil.Size.Z
	local delka = if podelX then dil.Size.X else dil.Size.Z
	local kusu = math.max(2, math.round(delka / 3.4))
	local krok = delka / kusu
	local posun = nahoda:NextInteger(1, #VYSKY)
	for i = 1, kusu do
		local podil = VYSKY[(i + posun) % #VYSKY + 1]
		local vyska = dil.Size.Y * podil
		local kde = (i - 0.5) * krok - delka / 2
		local stred = dil.CFrame * (if podelX then CFrame.new(kde, 0, 0) else CFrame.new(0, 0, kde)) * CFrame.new(0, (vyska - dil.Size.Y) / 2, 0)
		local velikost = if podelX then Vector3.new(krok, vyska, dil.Size.Z) else Vector3.new(dil.Size.X, vyska, krok)
		local kus = Studs.dil(model, dil.Name, stred, velikost, dil.Color:Lerp(SUT, nahoda:NextNumber(0, 0.3)))
		kus.CanCollide = dil.CanCollide
		kus.CanTouch = false
		kus.CanQuery = dil.CanQuery
		local navrchu = stred * CFrame.new(0, vyska / 2, 0)
		local sirka = if podelX then Vector3.new(krok, 0, dil.Size.Z) else Vector3.new(dil.Size.X, 0, krok)
		if sKorunou and podil == 1 and nahoda:NextNumber() < 0.5 then
			jenNaPohled(Studs.dil(model, "RuinCap", navrchu * CFrame.new(0, 0.3, 0), sirka + Vector3.new(0.2, 0.6, 0.2), SUT))
		elseif podil < 1 and nahoda:NextNumber() < 0.7 then
			jenNaPohled(Studs.dil(model, "RuinMoss", navrchu * CFrame.new(0, 0.1, 0), sirka * 0.82 + Vector3.new(0, 0.2, 0), if i % 2 == 0 then MECH else MECH_SVETLY))
		end
	end
	dil:Destroy()
end

-- Sut, trava a brectan kolem cele ruiny. pul = polovina pudorysu. zarostla = i se vsim, co na ni vyrostlo.
local function zarust(model: Model, misto: CFrame, pul: number, nahoda: Random, zarostla: boolean, volno: (x: number, z: number) -> boolean)
	local function kde(okraj: number): (number, number)
		for _ = 1, 12 do
			local x, z = nahoda:NextNumber(-pul + okraj, pul - okraj), nahoda:NextNumber(-pul + okraj, pul - okraj)
			if volno(x, z) then
				return x, z
			end
		end
		return pul - okraj, pul - okraj
	end
	for i = 1, 16 do
		local x, z = kde(0.8)
		local s = nahoda:NextNumber(0.7, 1.7)
		local kamen = Studs.dil(model, "Rubble", misto * CFrame.new(x, s * 0.35, z) * CFrame.Angles(0, nahoda:NextNumber(0, math.pi), 0), Vector3.new(s, s * 0.7, s * nahoda:NextNumber(0.7, 1.2)), if i % 3 == 0 then SUT_SVETLA else SUT)
		jenNaPohled(kamen)
	end
	if not zarostla then
		return
	end
	for i = 1, 26 do
		local x, z = kde(0.5)
		local v = nahoda:NextNumber(0.7, 1.9)
		jenNaPohled(Studs.dil(model, "Weed", misto * CFrame.new(x, v / 2, z), Vector3.new(0.5, v, 0.5), if i % 2 == 0 then MECH else MECH_SVETLY))
	end
	for i = 1, 11 do
		local x, z = kde(1.2)
		local s = nahoda:NextNumber(1.6, 2.8)
		jenNaPohled(Studs.dil(model, "Thicket", misto * CFrame.new(x, s * 0.3, z), Vector3.new(s, s * 0.6, s * 0.9), if i % 2 == 0 then BRECTAN else MECH))
	end
	-- Liany se plazi pres zdi a po zemi
	for i = 1, 7 do
		local x, z = kde(2)
		local delka = nahoda:NextNumber(4, 6.5)
		local liana = misto * CFrame.new(x, 0.25, z) * CFrame.Angles(0, nahoda:NextNumber(0, math.pi), 0)
		jenNaPohled(Studs.dil(model, "Vine", liana, Vector3.new(0.5, 0.4, delka), if i % 2 == 0 then BRECTAN else MECH))
	end
end

local function arena(model: Model, misto: CFrame, nahoda: Random, zarostla: boolean)
	local pul = Arena.STRANA / 2
	local stred = pul - 0.8
	local pilir, sloup = 0, 0
	local VYSKY_PILIRU = { 1, 0.42, 0.68, 0.3 }
	for _, dil in model:GetChildren() do
		if not dil:IsA("BasePart") then
			continue
		end
		local mistni = misto:ToObjectSpace(dil.CFrame).Position
		if dil.Name == "Sand" then
			dil.Color = HLINA
		elseif dil.Name == "Wall" or dil.Name == "Step" then
			rozbit(model, dil, nahoda, dil.Name == "Wall")
		elseif dil.Name == "Pillar" then
			pilir += 1
			local podil = VYSKY_PILIRU[pilir] or 0.5
			zkratit(dil, dil.Size.Y * podil)
			if podil == 1 then
				jenNaPohled(Studs.dil(model, "RuinCap", dil.CFrame * CFrame.new(0, dil.Size.Y / 2 + 0.3, 0), Vector3.new(3, 0.6, 3), SUT))
			else
				jenNaPohled(Studs.dil(model, "RuinMoss", dil.CFrame * CFrame.new(0.2, dil.Size.Y / 2 + 0.1, -0.1), Vector3.new(2, 0.2, 2.1), MECH))
			end
			jenNaPohled(Studs.dil(model, "RuinIvy", dil.CFrame * CFrame.new(0, -dil.Size.Y / 2 + dil.Size.Y * 0.35, -1.29), Vector3.new(1.5, dil.Size.Y * 0.7, 0.18), BRECTAN))
		elseif dil.Name == "GatePost" then
			sloup += 1
			if sloup == 2 then
				zkratit(dil, dil.Size.Y * 0.55)
			end
		elseif (dil.Name == "Moss" or dil.Name == "Ivy") and mistni.Y > 2.9 then
			dil:Destroy() -- lezely na korune zdi nebo na piliri, ktere uz nestoji
		end
	end
	-- Preklad brany spadl pred branu a rozlomil se
	jenNaPohled(Studs.dil(model, "FallenLintel", misto * CFrame.new(1.8, 0.6, -stred - 2.7) * CFrame.Angles(0, math.rad(22), math.rad(5)), Vector3.new(5, 1.3, 1.8), STARY_KAMEN))
	jenNaPohled(Studs.dil(model, "FallenLintel", misto * CFrame.new(-2.6, 0.5, -stred - 1.9) * CFrame.Angles(0, math.rad(-34), math.rad(-8)), Vector3.new(3, 1.3, 1.8), STARY_KAMEN:Lerp(SUT, 0.4)))
	-- Hlava spadleho pilire uvnitr
	jenNaPohled(Studs.dil(model, "FallenCap", misto * CFrame.new(5.6, 0.5, 5.4) * CFrame.Angles(math.rad(14), math.rad(30), 0), Vector3.new(3, 0.6, 3), SUT))
	zarust(model, misto, pul, nahoda, zarostla, function(x: number, z: number): boolean
		-- Ne ve zdech a pilirich
		return math.abs(x) < stred - 1.2 and math.abs(z) < stred - 1.2 or math.abs(x) > stred + 0.9 or math.abs(z) > stred + 0.9
	end)
end

local function chovna(model: Model, misto: CFrame, nahoda: Random, zarostla: boolean)
	local pul = Chovna.STRANA / 2
	local plot, pricka, okraj = 0, 0, 0
	for _, dil in model:GetChildren() do
		if not dil:IsA("BasePart") then
			continue
		end
		local mistni = misto:ToObjectSpace(dil.CFrame).Position
		local jmeno = dil.Name
		if jmeno == "Wall" then
			if mistni.Y > 3.5 then
				-- Z patra zbyl roh vlevo vzadu
				dil.Size = Vector3.new(5, dil.Size.Y, 5)
				dil.CFrame = misto * CFrame.new(-3, mistni.Y, 5.9)
				jenNaPohled(Studs.dil(model, "RuinMoss", dil.CFrame * CFrame.new(0, dil.Size.Y / 2 + 0.1, 0), Vector3.new(4.2, 0.2, 4.2), MECH))
			end
		elseif jmeno == "Roof" then
			if mistni.Y > 6.2 then
				dil:Destroy()
			else
				-- Kus strechy drzi na zbytku patra, zbytek spadl
				dil.Size = Vector3.new(5.8, dil.Size.Y, 5.8)
				dil.CFrame = misto * CFrame.new(-3.2, mistni.Y + 0.1, 5.6) * CFrame.Angles(0, 0, math.rad(5))
			end
		elseif jmeno == "RoofMoss" then
			if mistni.X > 0 then
				dil:Destroy()
			else
				dil.CFrame = misto * CFrame.new(-3.4, 6.55, 5.4)
			end
		elseif jmeno == "Chimney" then
			-- Komin stoji sam od zdi nahoru
			dil.Size = Vector3.new(1.6, 3.2, 1.6)
			dil.CFrame = misto * CFrame.new(3.8, 3.4 + 1.6, 6.4)
		elseif jmeno == "Beam" then
			if mistni.Y > 4.8 then
				dil:Destroy() -- vodorovny tram pod strechou
			elseif mistni.X > 0 then
				zkratit(dil, 2.6)
			end
		elseif jmeno == "Door" or jmeno == "DoorPost" then
			zkratit(dil, 2.6)
		elseif jmeno == "Window" then
			zkratit(dil, 1.1)
			dil.Material = Enum.Material.Plastic
			dil.Color = TMA
		elseif jmeno == "NestRim" then
			okraj += 1
			if okraj % 2 == 0 then
				dil:Destroy()
			end
		elseif jmeno == "FencePost" then
			plot += 1
			if plot % 3 == 0 then
				dil:Destroy()
			else
				dil.CFrame *= CFrame.Angles(math.rad(nahoda:NextNumber(-14, 14)), 0, math.rad(nahoda:NextNumber(-14, 14)))
			end
		elseif jmeno == "FenceRail" then
			pricka += 1
			if pricka % 2 == 0 then
				dil:Destroy()
			else
				dil.CFrame *= CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, math.rad(8))
			end
		elseif jmeno == "LampPost" then
			dil.CFrame *= CFrame.Angles(math.rad(-9), 0, math.rad(13))
		elseif jmeno == "Ivy" and mistni.Y > 3.6 then
			dil:Destroy()
		end
	end
	-- Spadle kusy strechy a zdi na dvorku a vedle domku
	jenNaPohled(Studs.dil(model, "FallenRoof", misto * CFrame.new(5.2, 0.5, -1.2) * CFrame.Angles(math.rad(8), math.rad(28), 0), Vector3.new(4.4, 0.9, 3.2), STARE_DREVO))
	jenNaPohled(Studs.dil(model, "FallenRoof", misto * CFrame.new(2.6, 3.75, 4.6) * CFrame.Angles(0, math.rad(-12), math.rad(-7)), Vector3.new(3.6, 0.7, 4.4), STARE_DREVO:Lerp(MECH, 0.3)))
	jenNaPohled(Studs.dil(model, "FallenWall", misto * CFrame.new(7.4, 0.6, 4.8) * CFrame.Angles(0, math.rad(-18), math.rad(6)), Vector3.new(2.6, 1.2, 3.4), STARY_KAMEN))
	jenNaPohled(Studs.dil(model, "RuinIvy", misto * CFrame.new(3.4, 2.1, 0.32), Vector3.new(2.4, 2.6, 0.18), BRECTAN))
	jenNaPohled(Studs.dil(model, "RuinIvy", misto * CFrame.new(5.58, 2, 6), Vector3.new(0.18, 2.4, 3), MECH))
	zarust(model, misto, pul, nahoda, zarostla, function(x: number, z: number): boolean
		-- Ne v domku (vzadu uprostred)
		return not (math.abs(x) < 6.6 and z > -0.4 and z < 9.4)
	end)
end

-- Hotova stavba mimo svet: klient by jinak videl rust nove areny (Controllers/Vystavba)
local function hotova(misto: CFrame, typ: string): Model
	local docasna = Instance.new("Folder")
	local model = if typ == "arena" then Arena.postavit(docasna, misto) else Chovna.postavit(docasna, misto)
	model.Parent = nil
	return model
end

local function vyrobit(misto: CFrame, typ: string, zarostla: boolean): Model
	local model = hotova(misto, typ)
	model.Name = Ruiny.JMENA[typ] or "Ruin"
	for _, d in model:GetDescendants() do
		if d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	for _, dil in model:GetChildren() do
		if dil:IsA("BasePart") then
			if PRYC[dil.Name] then
				dil:Destroy()
				continue
			end
			if dil.Material == Enum.Material.Neon then
				dil.Material = Enum.Material.Plastic
			end
			if KAMENNE[dil.Name] then
				dil.Color = dil.Color:Lerp(STARY_KAMEN, 0.65)
			elseif DREVENE[dil.Name] then
				dil.Color = dil.Color:Lerp(STARE_DREVO, 0.6)
			end
		end
	end
	local nahoda = Random.new(if typ == "arena" then 2012 else 2013)
	if typ == "arena" then
		arena(model, misto, nahoda, zarostla)
	else
		chovna(model, misto, nahoda, zarostla)
	end
	model:SetAttribute("Ruina", typ)
	model.WorldPivot = misto
	return model
end

-- Postavi zarostlou ruinu stavby `typ` ("arena" nebo "chovna") se stredem v `misto` (povrch travy, i s otocenim).
function Ruiny.postavit(rodic: Instance, misto: CFrame, typ: string): Model
	local model = vyrobit(misto, typ, true)
	model.Parent = rodic
	return model
end

---------------------------------------------------------------------------------------------------
-- Dostavba
---------------------------------------------------------------------------------------------------

local NAJEDNOU = 6 -- delsi dil, ktery lezi pres stred budovy, se rozdeli mezi obe ctvrtiny
-- Co se objevi az s hotovou budovou (Arena.postavit): otoceny ctverec v pisku rozdelit nejde
local AZ_NAKONEC: { [string]: boolean } = { Ring = true, Emblem = true }

-- Dil rovnobezny s budovou rozdeli podle osy na dve casti, jinak ho necha cely
local function rozpulit(dil: BasePart, misto: CFrame, podelX: boolean): { BasePart }
	local m = misto:ToObjectSpace(dil.CFrame)
	local delka = if podelX then dil.Size.X else dil.Size.Z
	local stred = if podelX then m.X else m.Z
	if delka <= NAJEDNOU or m.RightVector.X < 0.999 or m.UpVector.Y < 0.999 or math.abs(stred) > delka / 2 - 1 then
		return { dil }
	end
	local kusy: { BasePart } = {}
	for _, s in { -1, 1 } do
		local od = if s < 0 then stred - delka / 2 else 0
		local po = if s < 0 then 0 else stred + delka / 2
		local kus = if s < 0 then dil else dil:Clone()
		if podelX then
			kus.Size = Vector3.new(po - od, dil.Size.Y, dil.Size.Z)
			kus.CFrame = misto * CFrame.new((od + po) / 2, m.Y, m.Z)
		else
			kus.Size = Vector3.new(dil.Size.X, dil.Size.Y, po - od)
			kus.CFrame = misto * CFrame.new(m.X, m.Y, (od + po) / 2)
		end
		table.insert(kusy, kus)
	end
	return kusy
end

-- Ctvrtina budovy, do ktere dil patri (cislovani jako Stavby.DOSTAVBA). Hnizdo chovny a srdce nad jejimi
-- dvermi lezi na delici care a zustanou vcelku.
local function ctvrtina(dil: BasePart, misto: CFrame, typ: string): number
	local m = misto:ToObjectSpace(dil.CFrame)
	if typ == "chovna" and string.sub(dil.Name, 1, 4) == "Nest" then
		return 2
	elseif typ == "chovna" and dil.Name == "Heart" and m.Z > -2 then
		return 4
	end
	return (if m.X >= 0 then 2 else 1) + (if m.Z >= 0 then 2 else 0)
end

-- Dily modelu rozdeli do ctvrtin a vrati ty, ktere `chci`
local function rozdelit(zdroj: Model, misto: CFrame, typ: string, jmeno: string, chci: (i: number) -> boolean): { [number]: Model }
	local casti: { [number]: Model } = {}
	for i = 1, Stavby.CASTI do
		if chci(i) then
			local cast = Instance.new("Model")
			cast.Name = `{jmeno}_{i}`
			cast.WorldPivot = misto
			casti[i] = cast
		end
	end
	for _, dil in zdroj:GetChildren() do
		if not dil:IsA("BasePart") or AZ_NAKONEC[dil.Name] then
			continue
		end
		for _, pul in rozpulit(dil, misto, true) do
			for _, kus in rozpulit(pul, misto, false) do
				local cast = casti[ctvrtina(kus, misto, typ)]
				kus.Parent = cast -- nil = tuhle ctvrtinu nikdo nechce
			end
		end
	end
	zdroj:Destroy()
	return casti
end

-- Odkryta ruina: bez porostu, rozdelena na ctvrtiny. `stavba` = bity uz dostavenych casti.
function Ruiny.rozestavet(rodic: Instance, misto: CFrame, typ: string, stavba: number): Model
	local model = Instance.new("Model")
	model.Name = Ruiny.JMENA[typ] or "Ruin"
	model:SetAttribute("Ruina", typ)
	model.WorldPivot = misto
	for _, cast in rozdelit(vyrobit(misto, typ, false), misto, typ, "Old", function(i)
		return not Stavby.castHotova(stavba, i)
	end) do
		cast.Parent = model
	end
	if stavba > 0 then
		for _, cast in rozdelit(hotova(misto, typ), misto, typ, "Built", function(i)
			return Stavby.castHotova(stavba, i)
		end) do
			cast.Parent = model
		end
	end
	model.Parent = rodic
	return model
end

-- Starou ctvrtinu `i` vymeni za novou. Klient ji slozi po kostkach (stitek a cas).
function Ruiny.dostavet(model: Model, misto: CFrame, typ: string, i: number)
	local stara = model:FindFirstChild("Old_" .. i)
	if stara then
		stara:Destroy()
	end
	local cast = rozdelit(hotova(misto, typ), misto, typ, "Built", function(n)
		return n == i
	end)[i]
	cast:SetAttribute("Stavi", workspace:GetServerTimeNow())
	cast:AddTag(Ruiny.STITEK_CASTI)
	cast.Parent = model
end

local PRKNO = Color3.fromRGB(176, 132, 84)
local PRKNO_TMAVE = Color3.fromRGB(146, 106, 66)
local KAMEN_NOVY = Color3.fromRGB(150, 152, 150)
local OCEL = Color3.fromRGB(92, 100, 114)

-- Hromadka materialu s kladivem na miste, kam se tluce. `misto` = na zemi, prostredek hromadky.
function Ruiny.hromadka(misto: CFrame): Model
	local model = Instance.new("Model")
	model.WorldPivot = misto
	local function kus(jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3)
		jenNaPohled(Studs.dil(model, jmeno, misto * cf, velikost, barva))
	end
	kus("Plank", CFrame.new(-0.4, 0.55, 0), Vector3.new(3, 0.4, 0.9), PRKNO)
	kus("Plank", CFrame.new(-0.3, 0.55, 1), Vector3.new(3, 0.4, 0.9), PRKNO_TMAVE)
	kus("Plank", CFrame.new(-0.4, 0.95, 0.5) * CFrame.Angles(0, 0.35, 0), Vector3.new(3, 0.4, 0.9), PRKNO)
	kus("Stone", CFrame.new(1.8, 0.7, 0.7), Vector3.new(1.1, 0.9, 1.1), KAMEN_NOVY)
	-- Kladivo zapichnute hlavou nahoru vedle prken
	kus("Handle", CFrame.new(0.9, 1.3, -0.9) * CFrame.Angles(0, 0, 0.2), Vector3.new(0.3, 2, 0.3), PRKNO_TMAVE)
	kus("Head", CFrame.new(0.68, 2.35, -0.9) * CFrame.Angles(0, 0, 0.2), Vector3.new(1.4, 0.7, 0.7), OCEL)
	return model
end

return Ruiny
