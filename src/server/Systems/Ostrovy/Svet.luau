--!strict
-- Stavba sveta: more a ostrovy (a uklid sablony Studia). Vytvari teren a dily, o hracich nic nevi.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Ozdoby = require(ReplicatedStorage.Shared.Ozdoby)
local Ploty = require(ReplicatedStorage.Shared.Ploty)
local Rozlozeni = require(ReplicatedStorage.Shared.Rozlozeni)
local Studs = require(ReplicatedStorage.Shared.Studs)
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
}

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

-- Strom ve studs stylu: hranaty kmen a koruna ze dvou kostek
local function strom(misto: CFrame, vyska: number, rodic: Instance)
	local h = math.round(vyska)
	novaCast("Kmen", Enum.PartType.Block, Vector3.new(2, h + 1, 2), misto * CFrame.new(0, (h - 1) / 2, 0), BARVY.KMEN, Enum.Material.Plastic, rodic)
	local sirka = math.round(h * 0.8 / 2) * 2
	for patro, velikost in { sirka, sirka - 2 } do
		local koruna = novaCast(
			"Koruna",
			Enum.PartType.Block,
			Vector3.new(velikost, if patro == 1 then 4 else 2, velikost),
			misto * CFrame.new(0, h + (if patro == 1 then 2 else 5), 0),
			BARVY.LISTI,
			Enum.Material.Plastic,
			rodic
		)
		koruna.CanCollide = false
	end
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

	-- Stromy v pruhu u brehu, kde se nestavi. Vpredu u spawnu (uhel 0) a u mostu (uhel 180) zustava volno.
	local POCET_STROMU = 9
	for i = 1, POCET_STROMU do
		local uhel = math.rad(40 + (i - 1) * 280 / (POCET_STROMU - 1) + nahoda:NextNumber(-7, 7))
		if math.abs(math.deg(uhel) - 180) < 14 then
			continue -- tudy vede most na dalsi ostrov
		end
		local sx, sz = math.sin(uhel), -math.cos(uhel)
		local vzdalenost = Obrys.polomer(1, sx, sz) - nahoda:NextNumber(3, 5.5)
		local misto = povrch * CFrame.new(sx * vzdalenost, 0, sz * vzdalenost)
		strom(misto, nahoda:NextNumber(7, 10), dekorace)
	end

	-- Plot kolem ostrova (zadani autora 20. 12.) s brankou u mostu (uhel 0) a u clunu (uhel 180)
	Ploty.obvod(dekorace, povrch, 1, Ploty.OSTROVY[1], { 0, 180 })

	-- Dlazdena cesta od clunu k hradu a za hradem dal k mostu, lucerny podel ni a kvetiny u plotu
	local vzhled = Ozdoby.OSTROVY[1]
	local predHradem = Config.HRAD.Z - Config.HRAD.PUL_HLOUBKY - 1
	local zaHradem = Config.HRAD.Z + Config.HRAD.PUL_HLOUBKY + 1
	Ozdoby.cesta(dekorace, povrch, -(O.SPAWN_OD_STREDU + 4), predHradem, vzhled)
	Ozdoby.cesta(dekorace, povrch, zaHradem, 50, vzhled) -- od 51 uz lezi prkna mostu
	for i, z in { -18, 15, 34 } do -- mezi cedulemi parcel, at je nezakryvaji
		Ozdoby.lucerna(dekorace, povrch * CFrame.new(if i % 2 == 1 then -3.6 else 3.6, 0, z))
	end
	Ozdoby.kvetiny(dekorace, povrch, function(sx: number, sz: number): number
		return Obrys.polomer(1, sx, sz)
	end, { 0, 180 }, vzhled, index)

	-- Par kamenu na plazi
	for i = 1, 4 do
		local uhel = math.rad(i * 90 - 45 + nahoda:NextNumber(-20, 20))
		local kx, kz = math.sin(uhel), -math.cos(uhel)
		local vzdalenost = Obrys.polomer(1, kx, kz) + Obrys.PLAZ / 2
		local misto = stred * CFrame.new(kx * vzdalenost, O.VYSKA_PLAZE, kz * vzdalenost)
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
