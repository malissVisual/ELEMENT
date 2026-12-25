--!strict
-- Stavba sveta: more a ostrovy (a uklid sablony Studia). Vytvari teren a dily, o hracich nic nevi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Dvur = require(ReplicatedStorage.Shared.Dvur)
local Hora = require(ReplicatedStorage.Shared.Hora)
local Krajina = require(ReplicatedStorage.Shared.Krajina)
local Mosty = require(ReplicatedStorage.Shared.Mosty)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Ozdoby = require(ReplicatedStorage.Shared.Ozdoby)
local Ploty = require(ReplicatedStorage.Shared.Ploty)
local Prijezd = require(ReplicatedStorage.Shared.Prijezd)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Zelen = require(ReplicatedStorage.Shared.Zelen)
local Terasy = require(ReplicatedStorage.Shared.Terasy)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Svet = {}

-- Postaveny ostrov ve svete (bez vlastnika)
export type StavbaOstrova = {
	index: number,
	model: Model,
	povrch: CFrame, -- stred travnate plochy (na jejim povrchu), predkem ke stredu sveta
	spawn: SpawnLocation,
	napis: TextLabel, -- jmeno vlastnika na ceduli
}

local BARVY = {
	VODA = Color3.fromRGB(38, 142, 226),
	PISEK = Color3.fromRGB(245, 217, 138),
	TRAVA = Color3.fromRGB(88, 176, 72),
	KMEN = Color3.fromRGB(120, 84, 56),
	LISTI = Color3.fromRGB(70, 148, 60),
	KAMEN = Color3.fromRGB(128, 128, 122),
	LISTI_SVETLE = Color3.fromRGB(104, 184, 80),
	JEHLICI = Color3.fromRGB(44, 120, 70),
	KVET = Color3.fromRGB(255, 176, 203),
	PALMA = Color3.fromRGB(156, 116, 74),
	HVEZDICE = Color3.fromRGB(255, 138, 92),
	MUSLE = Color3.fromRGB(255, 244, 228),
}

local A = CFrame.Angles

-- More se plni po ctvercich teto velikosti a po kazde rade server chvili pocka
local DLAZDICE_MORE = 512

local function novaCast(
	jmeno: string,
	tvar: Enum.PartType,
	velikost: Vector3,
	umisteni: CFrame,
	barva: Color3,
	material: Enum.Material,
	rodic: Instance
): Part
	local cast = Instance.new("Part")
	cast.Name = jmeno
	cast.Shape = tvar
	cast.Size = velikost
	cast.CFrame = umisteni
	cast.Color = barva
	cast.Material = material
	cast.Anchored = true
	cast.TopSurface = Enum.SurfaceType.Smooth
	cast.BottomSurface = Enum.SurfaceType.Smooth
	if tvar == Enum.PartType.Block then
		Studs.povrch(cast) -- studs styl: plast s vystupky
	end
	cast.Parent = rodic
	return cast
end

-- Kus koruny nebo jina ozdoba stromu: nestoji v ceste a neprekazi klikani
local function list(jmeno: string, velikost: Vector3, misto: CFrame, barva: Color3, rodic: Instance): Part
	local cast = novaCast(jmeno, Enum.PartType.Block, velikost, misto, barva, Enum.Material.Plastic, rodic)
	cast.CanCollide = false
	cast.CanTouch = false
	cast.CanQuery = false
	return cast
end

-- Strom z drobnych kostek (Shared.Zelen). druh 1 = listnaty, 2 = jehlican, 3 = kvetouci.
local LISTNATY = Zelen.odstiny(BARVY.LISTI, BARVY.LISTI_SVETLE)
local JEHLICE = Zelen.odstiny(BARVY.JEHLICI, Color3.fromRGB(68, 150, 88))
local function strom(misto: CFrame, vyska: number, rodic: Instance, druh: number)
	local h = math.round(vyska)
	local nahoda = Random.new(math.floor(math.abs(misto.X) * 7 + math.abs(misto.Z) * 13) + druh)
	local function poloz(jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3)
		list(if jmeno == "Tip" then "Koruna" else jmeno, velikost, cf, barva, rodic)
	end
	local kmen = if druh == 2 then 5 else h
	novaCast("Kmen", Enum.PartType.Block, Vector3.new(2, kmen + 1, 2), misto * CFrame.new(0, (kmen - 1) / 2, 0), BARVY.KMEN, Enum.Material.Plastic, rodic)
	Zelen.kmen(poloz, misto, kmen, 2, BARVY.KMEN, nahoda)
	if druh == 2 then
		Zelen.jehlican(poloz, "Koruna", misto, 3.8, 3.8, 5, JEHLICE, nahoda)
		return
	end
	local r = h * 0.44
	Zelen.listnaty(poloz, "Koruna", misto, h, r, LISTNATY, nahoda)
	if druh == 3 then
		for i = 1, 6 do
			local kde = A(0, i * 1.05, 0) * CFrame.new(0, h + 2 + i % 3, -r * (1 - (i % 3) * 0.14))
			list("Kvet", Vector3.new(0.9, 0.9, 0.9), misto * kde, BARVY.KVET, rodic)
		end
	end
end

-- Palma na plazi: naklonene kmen ze tri dilu, ctyri listy a dva kokosy
local function palma(misto: CFrame, rodic: Instance)
	local posun = 0
	for i = 1, 3 do
		novaCast("Kmen", Enum.PartType.Block, Vector3.new(2, 3, 2), misto * CFrame.new(posun, i * 3 - 1.5, 0), BARVY.PALMA, Enum.Material.Plastic, rodic)
		posun += 0.6
	end
	local vrch = misto * CFrame.new(posun - 0.6, 9.3, 0)
	for k = 0, 3 do
		local smer = vrch * CFrame.Angles(0, k * math.pi / 2 + 0.4, 0) * CFrame.Angles(-0.35, 0, 0) * CFrame.new(0, 0, -3.2)
		list("List", Vector3.new(2, 0.6, 6), smer, if k % 2 == 0 then BARVY.LISTI_SVETLE else BARVY.LISTI, rodic).CanQuery = false
	end
	list("Kokos", Vector3.new(1, 1, 1), vrch * CFrame.new(1, -0.9, 0.6), BARVY.KMEN, rodic).CanQuery = false
	list("Kokos", Vector3.new(1, 1, 1), vrch * CFrame.new(-0.8, -0.9, -0.8), BARVY.KMEN, rodic).CanQuery = false
end

local function kamen(misto: CFrame, velikost: number, otoceni: CFrame, rodic: Instance)
	local v = Vector3.new(velikost * 1.3, velikost * 0.8, velikost)
	local cf = misto * otoceni -- napul zapichnuty do pisku
	novaCast("Kamen", Enum.PartType.Block, v, cf, BARVY.KAMEN, Enum.Material.Plastic, rodic)
	Zelen.kamen(function(jmeno: string, kde: CFrame, rozmer: Vector3, barva: Color3)
		list(jmeno, rozmer, kde, barva, rodic)
	end, cf, v, BARVY.KAMEN, nil, Random.new(math.floor(velikost * 100)))
end

-- Sablona "Baseplate" ze Studia ma sedou desku a spawn, ktere by staly uprostred more.
-- Ve hre je nechceme, proto je pri startu serveru smazeme (v editoru zustanou).
function Svet.odstranitSablonuStudia()
	local deska = workspace:FindFirstChild("Baseplate")
	if deska and deska:IsA("BasePart") then
		deska:Destroy()
		print("[Svet] Odstranena Baseplate ze sablony Studia")
	end
	local sablonovySpawn = workspace:FindFirstChild("SpawnLocation")
	if sablonovySpawn and sablonovySpawn:IsA("SpawnLocation") then
		sablonovySpawn:Destroy()
		print("[Svet] Odstranen SpawnLocation ze sablony Studia")
	end
end

-- Slozka "Obsah" na ostrove: sem davaji dalsi systemy veci hrace (lihen, vybehy, farma...).
-- Kazdy vlastnik dostane novou (vytvori ji Ostrovy pri prirazeni), volny ostrov zadnou nema.
function Svet.novaSlozkaObsahu(model: Model): Folder
	local obsah = Instance.new("Folder")
	obsah.Name = "Obsah"
	obsah.Parent = model
	return obsah
end

-- Velke more z terenu (voda + pisecne dno). Pokryje vsechny ostrovy.
function Svet.postavitMore()
	local teren = workspace.Terrain
	teren.WaterColor = BARVY.VODA
	teren.WaterTransparency = 0.25
	teren.WaterReflectance = 0.05
	teren.WaterWaveSize = 0 -- studs styl: klidna hladina jako deska stavebnice
	teren.WaterWaveSpeed = 0

	local hladina = Config.MORE.HLADINA
	local hloubka = Config.MORE.HLOUBKA
	local pocetDlazdic = math.ceil(2 * Rozlozeni.polovinaMore() / DLAZDICE_MORE)
	local zacatek = -pocetDlazdic * DLAZDICE_MORE / 2

	for ix = 0, pocetDlazdic - 1 do
		for iz = 0, pocetDlazdic - 1 do
			local x = zacatek + (ix + 0.5) * DLAZDICE_MORE
			local z = zacatek + (iz + 0.5) * DLAZDICE_MORE
			teren:FillBlock(
				CFrame.new(x, hladina - hloubka / 2, z),
				Vector3.new(DLAZDICE_MORE, hloubka, DLAZDICE_MORE),
				Enum.Material.Water
			)
			teren:FillBlock(
				CFrame.new(x, hladina - hloubka - 2, z),
				Vector3.new(DLAZDICE_MORE, 4, DLAZDICE_MORE),
				Enum.Material.Sand
			)
		end
		task.wait() -- po kazde rade kratka pauza, at server nezamrzne
	end
end

local bodPlotu = Ploty.bod

-- Od kolika do kolika stupnu stoji na care plotu hora
local function uhlyHory(): (number, number)
	local od, po = math.huge, -math.huge
	for k = -360, 360 do
		local b = bodPlotu(k / 2)
		if Obrys.vHore(b.X, b.Y, 0.4) then
			od, po = math.min(od, k / 2), math.max(po, k / 2)
		end
	end
	return od, po
end

-- Plot kolem Farmlandu (zadani autora 20. 12.). Mezery: branka u mostu, branka u clunu,
-- hradba za vezi (Dvur.breh, zadani autora 24. 12.: "vymen plot za kamen hradu") a skala hory, ke ktere
-- plot z obou stran dobehne. Ploty.obvod umi jen stejne siroke branky, proto se useky skladaji tady.
local function oplotit(rodic: Instance, povrch: CFrame, horaOd: number, horaPo: number)
	local model = Instance.new("Model")
	model.Name = "Fence"
	local vzhled = Ploty.OSTROVY[1]
	local function branka(stupne: number, pul: number): { number }
		local d = math.deg(pul / bodPlotu(stupne).Magnitude)
		return { stupne - d, stupne + d }
	end
	local posun = if horaOd < 0 then 360 else 0
	local mezery = {
		branka(0, math.max(Ploty.PUL_BRANKY, Obrys.VRCHOL.pul + 1.5)), -- plot konci vedle skaly vrcholu, na vrchol neleze
		branka(180, Ploty.PUL_BRANKY),
		{ horaOd + posun, horaPo + posun },
		{ Dvur.breh() }, -- konce plotu zapadnou do bast hradby
	}
	table.sort(mezery, function(a: { number }, b: { number }): boolean
		return a[1] < b[1]
	end)
	for i, m in mezery do
		local od = m[2]
		local po = if i == #mezery then mezery[1][1] + 360 else mezery[i + 1][1]
		local delka, minuly = 0, bodPlotu(od)
		for k = 1, 64 do
			local b = bodPlotu(od + (po - od) * k / 64)
			delka += (b - minuly).Magnitude
			minuly = b
		end
		local n = math.max(1, math.ceil(delka / vzhled.roztec))
		local body: { Vector2 } = {}
		for k = 0, n do
			table.insert(body, bodPlotu(od + (po - od) * k / n))
		end
		Ploty.cara(model, povrch, body, vzhled, false, true, nil, true, function(x: number, z: number): number
			return Obrys.vyska(1, x, z)
		end)
	end
	model.WorldPivot = povrch
	model.Parent = rodic
end

-- Jeden ostrov: pisecna plaz, trava, spawn, cedule se jmenem a par stromu.
-- "stred" je stred ostrova na urovni hladiny, predkem ke stredu sveta.
function Svet.postavitOstrov(index: number, stred: CFrame, rodic: Instance): StavbaOstrova
	local O = Config.OSTROV
	local dno = -Config.MORE.HLOUBKA - 1 -- kousek pod pisecnym dnem more

	local model = Instance.new("Model")
	model.Name = "Ostrov_" .. index
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	model:SetAttribute("Index", index)

	-- Nepravidelny obrys (Shared.Obrys). Plaz jde az ke dnu, at ostrov nevisi ve vode.
	local dosah = Obrys.NEJVETSI + Obrys.PLAZ + 2
	Studs.obrys(model, "Plaz", stred, function(x: number, z: number): boolean
		return Obrys.uvnitr(1, x, z, -Obrys.PLAZ)
	end, dosah, dno, O.VYSKA_PLAZE, BARVY.PISEK)
	Studs.obrys(model, "Trava", stred, function(x: number, z: number): boolean
		return Obrys.uvnitr(1, x, z, 0)
	end, dosah, O.VYSKA_PLAZE - 2, O.VYSKA_TRAVY, BARVY.TRAVA)

	local povrch = stred * CFrame.new(0, O.VYSKA_TRAVY, 0)

	-- Kopec na konci ostrova (N3): dve terasy, schody v ceste a vrchol. Vysky urcuje Obrys.vyska.
	Terasy.postavit(model, povrch, index)
	-- Vzadu naproti vezi vyrusta z horni terasy hora s jeskyni. Zavoru nebo dul do ni stavi Systems/Dul.
	Hora.postavit(model, povrch, Texty.DUL.jmeno)

	-- Spawn je zapusteny v trave (horni strana v urovni travy) a neviditelny.
	-- Je otoceny celem ke stredu ostrova, takze hrac po objeveni vidi svuj ostrov.
	local bodSpawnu = Instance.new("SpawnLocation")
	bodSpawnu.Name = "Spawn"
	bodSpawnu.Size = Vector3.new(6, 1, 6)
	bodSpawnu.CFrame = povrch * CFrame.new(0, -0.5, -O.SPAWN_OD_STREDU) * CFrame.Angles(0, math.pi, 0)
	bodSpawnu.Anchored = true
	bodSpawnu.CanCollide = false
	bodSpawnu.CanTouch = false
	bodSpawnu.CanQuery = false
	bodSpawnu.Transparency = 1
	bodSpawnu.Neutral = true
	bodSpawnu.Duration = 0 -- bez ochranne bubliny po objeveni
	bodSpawnu.Parent = model

	-- Cedule se jmenem vlastnika, visi nad ostrovem a je videt zdaleka
	local cedule = Instance.new("Part")
	cedule.Name = "Cedule"
	cedule.Size = Vector3.one
	cedule.CFrame = povrch * CFrame.new(0, O.VYSKA_CEDULE, 0)
	cedule.Anchored = true
	cedule.CanCollide = false
	cedule.CanTouch = false
	cedule.CanQuery = false
	cedule.Transparency = 1
	cedule.Parent = model

	local tabule = Instance.new("BillboardGui")
	tabule.Name = "Tabule"
	tabule.MaxDistance = 150
	tabule.Size = UDim2.fromScale(44, 9) -- ve studech
	tabule.LightInfluence = 0
	tabule.Parent = cedule

	local napis = Instance.new("TextLabel")
	napis.Name = "Napis"
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
	napis.TextScaled = true
	napis.TextColor3 = Color3.new(1, 1, 1)
	napis.Text = Texty.VOLNY_OSTROV
	napis.Parent = tabule

	local obrys = Instance.new("UIStroke")
	obrys.Color = Color3.fromRGB(30, 30, 30)
	obrys.Thickness = 2
	obrys.Parent = napis

	-- Dekorace. Nahoda je podle cisla ostrova, takze kazdy ostrov vypada pokazde stejne.
	local dekorace = Instance.new("Model")
	dekorace.Name = "Dekorace"
	dekorace.Parent = model
	local nahoda = Random.new(index)
	Hora.stezka(dekorace, povrch) -- od cesty ke vchodu do jeskyne

	-- Stromy v pruhu u brehu, kde se nestavi. Vpredu u spawnu (uhel 0) a u mostu (uhel 180) zustava volno.
	local hradOd, hradPo = Dvur.breh()
	local POCET_STROMU = 9
	for i = 1, POCET_STROMU do
		local uhel = math.rad(40 + (i - 1) * 280 / (POCET_STROMU - 1) + nahoda:NextNumber(-7, 7))
		if math.abs(math.deg(uhel) - 180) < 14 then
			continue -- tudy vede most na dalsi ostrov
		end
		local sx, sz = math.sin(uhel), -math.cos(uhel)
		local vzdalenost = Obrys.polomer(1, sx, sz) - nahoda:NextNumber(4.4, 5) -- kvetiny u plotu rostou 2,7 az 2,8 od okraje, kmen je mine
		local tx, tz = sx * vzdalenost, sz * vzdalenost
		-- Strom tesne u hrany terasy by stal napul ve stene: uhne o kus dal od hrany
		for _, t in Obrys.TERASY do
			if math.abs(tz - t.z) < 2.5 then
				tz = if tz < t.z then t.z - 2.5 else t.z + 2.5
			end
		end
		local misto = povrch * CFrame.new(tx, Obrys.vyska(1, tx, tz), tz)
		local stupneStromu = math.deg(math.atan2(tx, tz)) % 360
		local vyskaStromu = nahoda:NextNumber(7, 10)
		local uHradby = stupneStromu > hradOd - 5 and stupneStromu < hradPo + 5 -- v hradbe strom neroste, koruna by prorostla basty
		if not uHradby and not Obrys.vHore(tx, tz, 4) then -- u hory rostou borovice na skale (Shared.Hora)
			strom(misto, vyskaStromu, dekorace, (i - 1) % 3 + 1)
		end
	end

	-- Plot kolem ostrova s brankou u mostu (uhel 0) a u clunu (uhel 180). Kvetiny u plotu nejsou u branek ani v hore.
	local horaOd, horaPo = uhlyHory()
	oplotit(dekorace, povrch, horaOd, horaPo)
	local branky = { 0, 180 }
	for stupne = horaOd, horaPo, 8 do
		table.insert(branky, stupne)
	end
	for stupne = hradOd + 8, hradPo - 8, 8 do
		table.insert(branky, stupne)
	end

	-- Vez stoji v pravem rohu za svym dvorem (Dvur), cesta od clunu vede kolem jeho vchodu rovnou k mostu
	Dvur.postavit(dekorace, povrch)
	local vzhled = Ozdoby.OSTROVY[1]
	-- Cesta stoupa po terasach: dlazba lezi na kazde rovine zvlast, mezi nimi jsou schody (Terasy)
	local odkud, vyska = -(O.SPAWN_OD_STREDU + 4), 0
	for _, t in Obrys.TERASY do
		Ozdoby.cesta(dekorace, povrch * CFrame.new(0, vyska, 0), odkud, t.z, vzhled)
		odkud, vyska = t.z + Obrys.SCHODY.delka, t.vyska
	end
	Ozdoby.cesta(dekorace, povrch * CFrame.new(0, vyska, 0), odkud, Obrys.VRCHOL.schody, vzhled) -- dal jsou schody na vrchol
	Krajina.rozcesti(povrch, dekorace) -- basta s plosinou a rozcestnikem na vrcholu
	-- Lucerny: prvni naproti vchodu do dvora, dalsi nahore na stene vedle schodu kazde terasy
	Ozdoby.lucerna(dekorace, povrch * CFrame.new(4.6, 0, Config.HRAD.Z))
	for i, t in Obrys.TERASY do
		local lx, lz = (if i % 2 == 1 then 1 else -1) * (Obrys.SCHODY.pul + 1.6), t.z + 1.5
		Ozdoby.lucerna(dekorace, povrch * CFrame.new(lx, Obrys.vyska(1, lx, lz), lz))
	end
	Ozdoby.kvetiny(dekorace, povrch, function(sx: number, sz: number): number
		return Obrys.polomer(1, sx, sz)
	end, branky, vzhled, index, function(x: number, z: number): number
		return Obrys.vyska(1, x, z)
	end)

	-- Par kamenu na plazi
	for i = 1, 4 do
		local uhel = math.rad(i * 90 - 45 + nahoda:NextNumber(-20, 20))
		local kx, kz = math.sin(uhel), -math.cos(uhel)
		local vzdalenost = Obrys.polomer(1, kx, kz) + Obrys.PLAZ / 2
		local misto = stred * CFrame.new(kx * vzdalenost, O.VYSKA_PLAZE, kz * vzdalenost)
		local otoceni = CFrame.Angles(nahoda:NextNumber(0, 0.6), nahoda:NextNumber(0, math.pi), nahoda:NextNumber(0, 0.6))
		local velikost = nahoda:NextNumber(2, 3.5)
		if not Obrys.vHore(kx * vzdalenost, kz * vzdalenost, 3) then
			kamen(misto, velikost, otoceni, dekorace)
		end
	end

	-- Plaz: dve palmy po stranach a par hvezdic a musli v pisku. Uhly lezi mimo kameny (45, 135, 225
	-- a 315 +- 20), mimo clun (0) i most (180), at se nic neprekryva.
	-- Palmy stoji pred kopcem (z < 0): u uhlu 105 a 255 rostl kmen rohem terasy a listy lezely na jeji trave
	for _, stupne in { 80, 280 } do
		local uhel = math.rad(stupne + nahoda:NextNumber(-5, 5))
		local px, pz = math.sin(uhel), -math.cos(uhel)
		-- Skala teras presahuje travu az o 4,7 studu: palmy stoji dal na plazi, at kmen nestoji ve skale
		local vzdalenost = Obrys.polomer(1, px, pz) + Obrys.PLAZ * 0.72
		palma(stred * CFrame.new(px * vzdalenost, O.VYSKA_PLAZE, pz * vzdalenost) * CFrame.Angles(0, uhel + math.pi / 2, 0), dekorace)
	end
	for i, stupne in { 72, 88, 162, 198, 272, 288 } do
		local uhel = math.rad(stupne + nahoda:NextNumber(-5, 5))
		local hx, hz = math.sin(uhel), -math.cos(uhel)
		local vzdalenost = Obrys.polomer(1, hx, hz) + nahoda:NextNumber(2.5, Obrys.PLAZ - 3)
		local misto = stred * CFrame.new(hx * vzdalenost, O.VYSKA_PLAZE, hz * vzdalenost) * CFrame.Angles(0, nahoda:NextNumber(0, math.pi), 0)
		if i % 2 == 1 then
			list("Hvezdice", Vector3.new(1.4, 0.3, 1.4), misto * CFrame.new(0, 0.15, 0), BARVY.HVEZDICE, dekorace).CanQuery = false
		else
			list("Musle", Vector3.new(1, 0.6, 1), misto * CFrame.new(0, 0.3, 0), BARVY.MUSLE, dekorace).CanQuery = false
		end
	end

	-- Molo s lodkou u mista prijezdu a vitaci brana nad brankou v plotu
	Prijezd.postavit(dekorace, povrch)

	model.WorldPivot = povrch
	model.Parent = rodic

	return {
		index = index,
		model = model,
		povrch = povrch,
		spawn = bodSpawnu,
		napis = napis,
	}
end

return Svet
