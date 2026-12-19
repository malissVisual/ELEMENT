--!strict
-- Stavba sveta: more a ostrovy (a uklid sablony Studia). Vytvari teren a dily, o hracich nic nevi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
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
	VODA = Color3.fromRGB(32, 140, 178),
	PISEK = Color3.fromRGB(236, 214, 158),
	TRAVA = Color3.fromRGB(110, 178, 74),
	KMEN = Color3.fromRGB(120, 84, 56),
	LISTI = Color3.fromRGB(70, 148, 60),
	KAMEN = Color3.fromRGB(128, 128, 122),
}

-- More se plni po ctvercich teto velikosti a po kazde rade server chvili pocka
local DLAZDICE_MORE = 512

-- Roblox ma osu valce v ose X. Timhle otocenim valec postavime na vysku.
local NA_VYSKU = CFrame.Angles(0, 0, math.rad(90))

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
	cast.Parent = rodic
	return cast
end

-- Svisly valec, jehoz osa prochazi bodem "stred". Spodek a vrch jsou vysky vzhledem k "stred".
local function valec(
	jmeno: string,
	stred: CFrame,
	polomer: number,
	spodek: number,
	vrch: number,
	barva: Color3,
	material: Enum.Material,
	rodic: Instance
): Part
	local vyska = vrch - spodek
	return novaCast(
		jmeno,
		Enum.PartType.Cylinder,
		Vector3.new(vyska, polomer * 2, polomer * 2),
		stred * CFrame.new(0, spodek + vyska / 2, 0) * NA_VYSKU,
		barva,
		material,
		rodic
	)
end

local function strom(misto: CFrame, vyska: number, rodic: Instance)
	valec("Kmen", misto, 0.8, -0.5, vyska, BARVY.KMEN, Enum.Material.Wood, rodic)
	local koruna = novaCast(
		"Koruna",
		Enum.PartType.Ball,
		Vector3.one * (vyska * 0.9),
		misto * CFrame.new(0, vyska * 1.1, 0),
		BARVY.LISTI,
		Enum.Material.Grass,
		rodic
	)
	koruna.CanCollide = false
end

local function kamen(misto: CFrame, velikost: number, otoceni: CFrame, rodic: Instance)
	novaCast(
		"Kamen",
		Enum.PartType.Block,
		Vector3.new(velikost * 1.3, velikost * 0.8, velikost),
		misto * otoceni, -- napul zapichnuty do pisku
		BARVY.KAMEN,
		Enum.Material.Slate,
		rodic
	)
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
	teren.WaterTransparency = 0.5
	teren.WaterReflectance = 0.5
	teren.WaterWaveSize = 0.12
	teren.WaterWaveSpeed = 8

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

-- Jeden ostrov: pisecna plaz, trava, spawn, cedule se jmenem a par stromu.
-- "stred" je stred ostrova na urovni hladiny, predkem ke stredu sveta.
function Svet.postavitOstrov(index: number, stred: CFrame, rodic: Instance): StavbaOstrova
	local O = Config.OSTROV
	local dno = -Config.MORE.HLOUBKA - 1 -- kousek pod pisecnym dnem more

	local model = Instance.new("Model")
	model.Name = "Ostrov_" .. index
	model.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	model:SetAttribute("Index", index)

	-- Plaz jde az ke dnu, at ostrov nevisi ve vode
	valec("Plaz", stred, O.POLOMER_PLAZE, dno, O.VYSKA_PLAZE, BARVY.PISEK, Enum.Material.Sand, model)
	valec("Trava", stred, O.POLOMER_TRAVY, O.VYSKA_PLAZE - 2, O.VYSKA_TRAVY, BARVY.TRAVA, Enum.Material.Grass, model)

	local povrch = stred * CFrame.new(0, O.VYSKA_TRAVY, 0)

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
	napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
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

	-- Stromy po obvodu travy. Vpredu u spawnu (uhel 0) zustava volno.
	local POCET_STROMU = 6
	for i = 1, POCET_STROMU do
		local uhel = math.rad(70 + (i - 1) * 220 / (POCET_STROMU - 1) + nahoda:NextNumber(-8, 8))
		local vzdalenost = O.POLOMER_TRAVY - nahoda:NextNumber(6, 10)
		local misto = povrch * CFrame.new(math.sin(uhel) * vzdalenost, 0, -math.cos(uhel) * vzdalenost)
		strom(misto, nahoda:NextNumber(7, 10), dekorace)
	end

	-- Par kamenu na plazi
	for i = 1, 4 do
		local uhel = math.rad(i * 90 - 45 + nahoda:NextNumber(-20, 20))
		local vzdalenost = (O.POLOMER_TRAVY + O.POLOMER_PLAZE) / 2
		local misto = stred * CFrame.new(math.sin(uhel) * vzdalenost, O.VYSKA_PLAZE, -math.cos(uhel) * vzdalenost)
		local otoceni = CFrame.Angles(nahoda:NextNumber(0, 0.6), nahoda:NextNumber(0, math.pi), nahoda:NextNumber(0, 0.6))
		kamen(misto, nahoda:NextNumber(2, 3.5), otoceni, dekorace)
	end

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
