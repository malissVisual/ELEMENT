--!strict
-- Zivot na skalkach s hnizdy v mori (24. 12.: zivejsi souostrovi). Skalky stavi server (Systems/Skalky),
-- tady k nim klient pridava:
--   z dalky  kour ze sopky, bubliny z utesu, vytrusy z muchomurky, vitr u vetrniku a svetelny sloup
--            nad hnizdem, ze ktereho si hrac prave muze vzit vejce,
--   zblizka  hlidace (jiskrik, krabik, zabka, ptacek): spi, kdyz nikdo nejde, pak se probudi, otaci se za
--            hracem, zamava a ukazuje na vejce. Zevy se otviraji, mraky pluji, vetrnik se toci.
--   vejce    kdo si ho vezme, tomu vyleti z hnizda do naruce a hlidac se raduje. Vidi to vsichni okolo:
--            server posle nad hnizdo napis EggTaken s atributy Kdo, Druh a Stesti.
-- O vejci a cekani rozhoduje server, jestli je hnizdo plne, rika vyzva (Controllers/Skalky). Vejce v hnizde
-- kolebe Controllers/Vejce. Hlidaci vznikaji do 95 studu od kamery, dal se hybe jen vetrnik.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Skalky)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Sceny = require(script.Parent.Parent.Sceny)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)
local Zaber = require(script.Parent.Parent.Zaber)
local ZivelMazlicka = require(script.Parent.Parent.ZivelMazlicka)
local Zviratka = require(script.Parent.Parent.Zviratka)
local Zvuky = require(script.Parent.Zvuky)

local SkalkyZivot = {}

local hrac = Players.LocalPlayer
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

local PREHLED = 0.25
local HLIDAC_OD, HLIDAC_DO = 95, 115 -- studu od kamery: kdy hlidac vznikne a kdy zmizi
local DALEKO = 300 -- kour a ostatni castice
local SLOUP_OD, SLOUP_DO = 45, 240 -- sloup nad hnizdem: blizko uz by prekazel
local VZBUDI, POZDRAVI = 42, 26 -- studu hrace od hlidace
local RADOST = 4.5
local ZLATA = rgb(255, 214, 92)

local HLIDACI: { [string]: { druh: string, meritko: number, hlas: number } } = {
	Ohen = { druh = "jiskrik", meritko = 0.6, hlas = 0.8 },
	Voda = { druh = "krabik", meritko = 0.62, hlas = 1.15 },
	Zeme = { druh = "zabka", meritko = 0.7, hlas = 0.65 },
	Vzduch = { druh = "ptacek", meritko = 0.75, hlas = 1.5 },
}

type Kus = { dil: BasePart, cf: CFrame }
type Skala = {
	model: Model,
	zivel: string,
	barva: Color3,
	doma: Vector3, -- kde hlidac stoji
	uhelDoma: number,
	hnizdo: BasePart,
	vyzva: ProximityPrompt?,
	dal: number, -- od kamery, obnovuje prehled
	slozka: Folder,
	castice: ParticleEmitter,
	sloup: Part,
	tvor: Zviratka.Zviratko?,
	uhel: number,
	nalada: string,
	naladaOd: number,
	naladaDo: number,
	zdravil: boolean,
	dalsi: number, -- kdy zase ukaze na vejce
	zzz: number,
	bylaPlna: boolean?,
	lopatky: { BasePart },
	lopatkyOd: { CFrame }, -- vzhledem k naboji
	lopatkyKam: { CFrame },
	naboj: CFrame?,
	viko: BasePart?,
	pant: CFrame?,
	mraky: { Kus },
}

-- Vejce, ktere leti z hnizda do naruce
type Let = { model: Model, meritko: number, od: Vector3, start: number, kdo: Player, barva: Color3, stesti: boolean }

local skaly: { [Instance]: Skala } = {}
local lety: { Let } = {}
local slozka: Folder? = nil

local function kam(): Folder
	local s = slozka
	if s and s.Parent == workspace then
		return s
	end
	local nova = Instance.new("Folder")
	nova.Name = "SeaNests"
	nova.Parent = workspace
	slozka = nova
	return nova
end

---------------------------------------------------------------------------------------------------
-- Co je videt z dalky
---------------------------------------------------------------------------------------------------

local function zdroj(zivel: string, model: Model, rodic: Instance, stred: CFrame): ParticleEmitter
	local krater = model:FindFirstChild("Crater")
	local misto = if krater and krater:IsA("BasePart") then krater.Position else (stred * cf(-1, 12, 11)).Position
	local kotva = Sceny.kotva(rodic, "Air", misto)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Rotation = NumberRange.new(0, 360)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.25), NumberSequenceKeypoint.new(1, 1) })
	if zivel == "Ohen" then
		-- Obchazky koure, dole jeste zhave od lavy
		kotva.Size = v(3, 1, 2)
		e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 150, 70)), ColorSequenceKeypoint.new(0.18, rgb(120, 104, 112)), ColorSequenceKeypoint.new(1, rgb(190, 184, 194)) })
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.4), NumberSequenceKeypoint.new(1, 8) })
		e.Lifetime, e.Speed, e.Rate = NumberRange.new(4.5, 6.5), NumberRange.new(4, 5.5), 2.4
		e.SpreadAngle = Vector2.new(9, 9)
		e.Acceleration = v(0.7, 0, 0.4)
		e.RotSpeed = NumberRange.new(-20, 20)
		e.LightInfluence = 0.7
	elseif zivel == "Voda" then
		kotva.Size = v(12, 4, 6)
		e.Color = ColorSequence.new(rgb(226, 250, 255), rgb(120, 224, 240))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.9) })
		e.Lifetime, e.Speed, e.Rate = NumberRange.new(2.5, 4), NumberRange.new(1.6, 2.6), 5
		e.SpreadAngle = Vector2.new(14, 14)
		e.LightEmission = 0.4
	elseif zivel == "Zeme" then
		-- Svitici vytrusy se snaseji z klobouku
		kotva.Size = v(15, 1, 14)
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(rgb(236, 255, 150), rgb(150, 230, 110))
		e.Size = NumberSequence.new(0.5)
		e.Lifetime, e.Speed, e.Rate = NumberRange.new(5, 7), NumberRange.new(1, 1.8), 5
		e.EmissionDirection = Enum.NormalId.Bottom
		e.SpreadAngle = Vector2.new(30, 30)
		e.LightEmission, e.LightInfluence = 0.8, 0
	else
		-- Vitr: obloucky pary leti pres utes
		kotva.Size = v(4, 10, 16)
		kotva.CFrame = stred.Rotation + (stred * v(-10, 12, 4))
		e.Color = ColorSequence.new(rgb(255, 255, 255), rgb(206, 234, 255))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.6) })
		e.Squash = NumberSequence.new(-1.2)
		e.Lifetime, e.Speed, e.Rate = NumberRange.new(1.6, 2.4), NumberRange.new(9, 13), 5
		e.EmissionDirection = Enum.NormalId.Right
		e.SpreadAngle = Vector2.new(6, 6)
		e.Rotation, e.RotSpeed = NumberRange.new(90, 90), NumberRange.new(0, 0)
	end
	e.Enabled = false
	e.Parent = kotva
	return e
end

local function sloupNad(rodic: Instance, misto: Vector3, barva: Color3): Part
	local p = Sceny.kotva(rodic, "NestBeam", misto + v(0, 34, 0))
	p.Shape = Enum.PartType.Cylinder
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = barva
	p.Size = v(64, 1.6, 1.6)
	p.CFrame = cf(p.Position) * rot(0, 0, math.pi / 2)
	return p
end

---------------------------------------------------------------------------------------------------
-- Zapis skalky, kterou klient dostal
---------------------------------------------------------------------------------------------------

local function zapomenout(model: Instance)
	local s = skaly[model]
	if s then
		s.slozka:Destroy()
		skaly[model] = nil
	end
end

local function zapsat(model: Instance)
	if skaly[model] or not model:IsA("Model") or not model:IsDescendantOf(workspace) then
		return
	end
	local zivel = model:GetAttribute("Zivel")
	local kde = model:GetAttribute("Hlidac")
	local hnizdo = model:FindFirstChild("Nest")
	if typeof(zivel) ~= "string" or typeof(kde) ~= "CFrame" or not hnizdo or not hnizdo:IsA("BasePart") or not HLIDACI[zivel] then
		return
	end
	local barva: Color3 = Druhy.BARVY_ELEMENTU[zivel :: any]
	local moje = Instance.new("Folder")
	moje.Name = "Nest"
	moje.Parent = kam()
	local _, uhel = kde:ToOrientation()
	local s: Skala = {
		model = model, zivel = zivel, barva = barva, doma = kde.Position, uhelDoma = uhel,
		hnizdo = hnizdo, vyzva = hnizdo:FindFirstChildOfClass("ProximityPrompt"),
		dal = math.huge, slozka = moje,
		castice = zdroj(zivel, model, moje, kde.Rotation + hnizdo.Position * v(1, 0, 1)),
		sloup = sloupNad(moje, hnizdo.Position, barva:Lerp(rgb(255, 255, 255), 0.3)),
		tvor = nil, uhel = uhel, nalada = "spi", naladaOd = os.clock(), naladaDo = 0, zdravil = false, dalsi = 0, zzz = 0,
		bylaPlna = nil,
		lopatky = {}, lopatkyOd = {}, lopatkyKam = {}, naboj = nil, viko = nil, pant = nil, mraky = {},
	}
	local naboj = model:FindFirstChild("WindHub")
	if naboj and naboj:IsA("BasePart") then
		s.naboj = naboj.CFrame
	end
	for _, d in model:GetChildren() do
		if not d:IsA("BasePart") then
			continue
		end
		if d.Name == "WindBlade" and s.naboj then
			table.insert(s.lopatky, d)
			table.insert(s.lopatkyOd, (s.naboj :: CFrame):ToObjectSpace(d.CFrame))
			table.insert(s.lopatkyKam, d.CFrame)
		elseif d.Name == "DriftCloud" then
			table.insert(s.mraky, { dil = d, cf = d.CFrame })
		elseif d.Name == "ClamLid" then
			local pant = d:GetAttribute("Pant")
			if typeof(pant) == "CFrame" then
				s.viko, s.pant = d, pant
			end
		end
	end
	skaly[model] = s
end

---------------------------------------------------------------------------------------------------
-- Hlidac
---------------------------------------------------------------------------------------------------

local function naladit(s: Skala, nalada: string, ted: number, doba: number)
	s.nalada, s.naladaOd, s.naladaDo = nalada, ted, ted + doba
end

local function hlidat(s: Skala, tvor: Zviratka.Zviratko, dt: number, ted: number, uHrace: Vector3?)
	local dal = if uHrace then (uHrace - s.doma).Magnitude else math.huge
	local plna = s.vyzva ~= nil and s.vyzva.Enabled
	if ted >= s.naladaDo then
		if dal > VZBUDI then
			s.zdravil = false
			if s.nalada ~= "spi" then naladit(s, "spi", ted, 0) end
		elseif dal < POZDRAVI and not s.zdravil then
			-- Vita hrace, kazdy zivel po svem (cakne, vyprskne jiskry, vykvetou kyticky, zavane)
			s.zdravil = true
			naladit(s, "mava", ted, 2.6)
			s.dalsi = ted + 3.4
			tvor.model.WorldPivot = cf(s.doma) * rot(0, s.uhel, 0)
			ZivelMazlicka.efekt(tvor.model, s.zivel)
			Zvuky.hrat("krmeni", HLIDACI[s.zivel].hlas * 1.6)
		elseif dal < POZDRAVI and plna and ted >= s.dalsi then
			-- Ptacek oblete hnizdo, ostatni k nemu skacou a ukazuji
			local doba = if s.zivel == "Vzduch" then 3.8 else 1.8
			naladit(s, if s.zivel == "Vzduch" then "leti" else "ukazuje", ted, doba)
			s.dalsi = ted + doba + 4
		elseif s.nalada ~= "klid" then
			naladit(s, "klid", ted, 0)
		end
	end
	local t = ted - s.naladaOd
	local nalada, misto = s.nalada, s.doma
	local cil = s.uhelDoma
	local kamKouka = if nalada == "ukazuje" then s.hnizdo.Position elseif nalada ~= "spi" then uHrace else nil
	if kamKouka then
		local d = kamKouka - s.doma
		cil = math.atan2(-d.X, -d.Z)
	end
	if nalada == "leti" then
		local doba = s.naladaDo - s.naladaOd
		local u = Sceny.hladce(math.min(1, t / 0.7, (doba - t) / 0.7))
		local stred = s.hnizdo.Position
		local od = s.doma - stred
		local a = math.atan2(od.Z, od.X) + 2 * math.pi * Sceny.hladce(t / doba)
		local kruh = stred + v(math.cos(a) * 4.6, 2.2, math.sin(a) * 4.6)
		misto = s.doma:Lerp(kruh, u)
		cil = math.atan2(math.sin(a), -math.cos(a)) -- po smeru letu
	elseif s.zivel == "Zeme" and nalada == "klid" then
		-- Zabka si obcas poskoci na miste
		local u = (t % 4.2) / 0.55
		if u < 1 and t > 4 then
			nalada = "skok"
			misto += v(0, 1.8 * math.sin(math.pi * u), 0)
		end
	end
	local rozdil = (cil - s.uhel + math.pi) % (2 * math.pi) - math.pi
	s.uhel += math.clamp(rozdil, -7 * dt, 7 * dt)
	tvor.postavit(cf(misto) * rot(0, s.uhel, 0), ted, nalada)
	if nalada == "spi" and s.dal < 60 and ted >= s.zzz then
		s.zzz = ted + 2.6
		Sceny.zzz(s.doma + v(0, 2.6, 0), 1.2)
	end
end

---------------------------------------------------------------------------------------------------
-- Vejce leti do naruce
---------------------------------------------------------------------------------------------------

-- Vejce v rukou ukaze server hned, na cas letu se proto u tohoto klienta schova
local function nesene(kdo: Player, videt: boolean)
	local postava = kdo.Character
	local vejce = postava and postava:FindFirstChild("CarriedEgg")
	if vejce then
		for _, p in vejce:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = if videt then 0 else 1
			end
		end
	end
end

local function oslavit(napis: Instance)
	if not napis:IsA("BasePart") then
		return
	end
	local misto = napis.Position
	local kamera = workspace.CurrentCamera
	if not kamera or (kamera.CFrame.Position - misto).Magnitude > 140 then
		return
	end
	local ktera: Skala? = nil
	for _, s in skaly do
		if ((s.hnizdo.Position - misto) * v(1, 0, 1)).Magnitude < 4 then
			ktera = s
		end
	end
	local s = ktera
	local id, kdoId = napis:GetAttribute("Druh"), napis:GetAttribute("Kdo")
	local stesti = napis:GetAttribute("Stesti") == true
	if not s or typeof(id) ~= "string" or typeof(kdoId) ~= "number" then
		return
	end
	local ted = os.clock()
	naladit(s, "radost", ted, RADOST)
	s.dalsi = ted + RADOST + 3
	local zem = s.hnizdo.Position - v(0, 1.8, 0)
	local barva = if stesti then ZLATA else s.barva
	Sceny.sloup(kam(), zem, if stesti then 6 else 3.4, 30, barva, if stesti then 1.3 else 0.8)
	UtokEfekt.vlna(zem, barva, if stesti then 11 else 7)
	Sceny.castice("NestBurst", zem + v(0, 2, 0), {
		barva = barva, barva2 = rgb(255, 255, 255), pocet = if stesti then 46 else 26, velikost = 0.7,
		rychlost = NumberRange.new(9, 17), zivot = NumberRange.new(0.6, 1.2), rozptyl = 70, tiha = 20,
	})
	local kdo = Players:GetPlayerByUserId(kdoId)
	local druh = Druhy.najit(id)
	if kdo == hrac then
		Zvuky.hrat(if stesti then "vzacna" else "vejceHotovo")
	end
	if kdo and druh then
		local model = Vajicko.postavit(druh, cf(zem), 0.8)
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanQuery, p.CanTouch, p.CastShadow = false, false, false
			end
		end
		model.Parent = kam()
		table.insert(lety, { model = model, meritko = 0, od = zem, start = ted, kdo = kdo, barva = barva, stesti = stesti })
	end
end

local function letetVejce(ted: number)
	for i = #lety, 1, -1 do
		local l = lety[i]
		-- Vzacne vejce se nad hnizdem chvili ukazuje
		local ukazka = if l.stesti then 1.3 else 0.6
		local t = ted - l.start
		local postava = l.kdo.Character
		if t >= ukazka + 0.4 or not postava or not l.model.Parent then
			l.model:Destroy()
			table.remove(lety, i)
			nesene(l.kdo, true)
			if postava then
				Sceny.castice("NestCatch", (postava:GetPivot() * cf(0, 0.6, -1.4)).Position, {
					barva = l.barva, pocet = 12, velikost = 0.45, rychlost = NumberRange.new(4, 8),
					zivot = NumberRange.new(0.3, 0.6), rozptyl = 180, tiha = 6,
				})
				if l.kdo == hrac then
					Zvuky.hrat("vejceVyzvednuto")
				end
			end
			continue
		end
		nesene(l.kdo, false)
		local nahore = l.od + v(0, 4.2 * Sceny.pruzne(math.min(1, t / 0.5)), 0)
		local misto, meritko = nahore, 1.1
		if t > ukazka then
			local u = Sceny.hladce((t - ukazka) / 0.4)
			misto = nahore:Lerp((postava:GetPivot() * cf(0, -0.4, -1.4)).Position, u)
			meritko = 1.1 - 0.4 * u
		end
		if meritko ~= l.meritko then
			l.meritko = meritko
			l.model:ScaleTo(meritko)
		end
		l.model:PivotTo(cf(misto) * rot(0, t * 9, 0))
	end
end

---------------------------------------------------------------------------------------------------

local odPrehledu = PREHLED
local POLOMER = 32 -- cela skalka i s vetrnikem
-- Pole pro BulkMoveTo, plni se kazdy snimek znovu
local hybane: { BasePart } = {}
local polohy: { CFrame } = {}

local function prehled(oko: Vector3, ted: number)
	for model, s in skaly do
		if not model:IsDescendantOf(workspace) then
			zapomenout(model)
			continue
		end
		s.dal = (s.hnizdo.Position - oko).Magnitude
		s.castice.Enabled = s.dal < DALEKO
		local plna = s.vyzva ~= nil and s.vyzva.Enabled
		-- Sloup: k hnizdu se plave za svetlem, u nej uz zhasne
		local videt = if plna then math.clamp((s.dal - SLOUP_OD) / 30, 0, 1) * math.clamp((SLOUP_DO - s.dal) / 40, 0, 1) else 0
		s.sloup.Transparency = 1 - 0.32 * videt
		-- Hnizdo se hraci prave naplnilo
		if s.bylaPlna == false and plna and s.dal < HLIDAC_OD then
			UtokEfekt.jiskry(s.hnizdo.Position, s.barva, 20, 0.5, 12, 14)
			naladit(s, "radost", ted, 1.7)
		end
		s.bylaPlna = plna
		local tvor = s.tvor
		if not tvor and s.dal < HLIDAC_OD then
			local h = HLIDACI[s.zivel]
			local novy = Zviratka.nove(h.druh, h.meritko)
			novy.postavit(cf(s.doma) * rot(0, s.uhel, 0), ted, s.nalada)
			novy.model.Parent = s.slozka
			s.tvor = novy
		elseif tvor and s.dal > HLIDAC_DO then
			tvor.model:Destroy()
			s.tvor = nil
		end
	end
end

local function krok(dt: number)
	local kamera = workspace.CurrentCamera
	if not kamera then
		return
	end
	local ted = os.clock()
	dt = math.min(dt, 0.1)
	odPrehledu += dt
	if odPrehledu >= PREHLED then
		odPrehledu = 0
		prehled(kamera.CFrame.Position, ted)
	end
	letetVejce(ted)
	table.clear(hybane)
	table.clear(polohy)
	local postava = hrac.Character
	local uHrace = if postava then postava:GetPivot().Position else nil
	for _, s in skaly do
		local tvor = s.tvor
		if tvor then
			hlidat(s, tvor, dt, ted, uHrace)
		end
		if not Zaber.vidi(kamera, s.hnizdo.Position, POLOMER) then
			continue
		end
		local naboj = s.naboj
		if naboj and s.dal < DALEKO then
			-- Vitr zesiluje a slabne
			local otoceni = naboj * rot(0, 0, ted * 0.9 + 0.5 * math.sin(ted * 0.5))
			for i, od in s.lopatkyOd do
				s.lopatkyKam[i] = otoceni * od
			end
			workspace:BulkMoveTo(s.lopatky, s.lopatkyKam, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if s.dal < HLIDAC_DO then
			for i, m in s.mraky do
				-- Mrak je ze dvou dilu za sebou, oba se hybou spolu
				local f = math.ceil(i / 2) * 1.9
				table.insert(hybane, m.dil)
				table.insert(polohy, m.cf + v(0.9 * math.sin(ted * 0.35 + f), 0.45 * math.sin(ted * 0.7 + f), 0))
			end
			local viko, pant = s.viko, s.pant
			if viko and pant then
				-- Zeva se pomalu otevre, chvili ukazuje perlu a sklapne
				local u = ted % 6 / 6
				local otevreni = if u < 0.3 then Sceny.hladce(u / 0.3) elseif u < 0.82 then 1 + 0.06 * math.sin(ted * 3) else 1 - Sceny.hladce((u - 0.82) / 0.05)
				table.insert(hybane, viko)
				table.insert(polohy, pant * rot(0.42 + 0.62 * math.max(0, otevreni), 0, 0) * cf(0, 0.35, -1.3))
			end
		end
	end
	if #hybane > 0 then
		workspace:BulkMoveTo(hybane, polohy, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function SkalkyZivot.start()
	for _, m in CollectionService:GetTagged(Pravidla.STITEK) do
		zapsat(m)
	end
	CollectionService:GetInstanceAddedSignal(Pravidla.STITEK):Connect(function(m: Instance)
		task.defer(zapsat, m)
	end)
	CollectionService:GetInstanceRemovedSignal(Pravidla.STITEK):Connect(zapomenout)
	workspace.ChildAdded:Connect(function(d: Instance)
		if d.Name == "EggTaken" then
			task.defer(oslavit, d)
		end
	end)
	RunService.PreRender:Connect(krok)
end

return SkalkyZivot
