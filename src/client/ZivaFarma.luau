--!strict
-- Zivot farmy (24. 12.): plynuly rust, vitr v rostlinach, tocici se vetrnik, koure, svetla v oknech a slepice.
-- Stejne pohyby pouziva farma ve svete (Controllers/Farmy) i jeviste okna Farm (Controllers/Vyloha).
-- Vsechno je jen na pohled u tohoto hrace. Modul nic nespousti sam: kdo farmu vlastni, vola krok a potom
-- `provest`, ktery vsechny posuny snimku odesle naraz. Puvodni CFrame a velikosti si pamatujeme.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Uroda = require(ReplicatedStorage.Shared.Uroda)

local ZivaFarma = {}

local rgb = Color3.fromRGB
local BILA = Color3.new(1, 1, 1)
local PI = math.pi
local nahoda = Random.new()

---------------------------------------------------------------------------------------------------
-- Davka posunu
---------------------------------------------------------------------------------------------------

export type Davka = { dily: { BasePart }, cile: { CFrame } }

function ZivaFarma.davka(): Davka
	return { dily = {}, cile = {} }
end

local function posun(d: Davka, dil: BasePart, cil: CFrame)
	table.insert(d.dily, dil)
	table.insert(d.cile, cil)
end

-- veSvete = dily lezi ve workspace (jeden hromadny posun), jinak v ramecku okna
function ZivaFarma.provest(d: Davka, veSvete: boolean)
	if veSvete then
		if #d.dily > 0 then
			workspace:BulkMoveTo(d.dily, d.cile, Enum.BulkMoveMode.FireCFrameChanged)
		end
	else
		for i, dil in d.dily do
			dil.CFrame = d.cile[i]
		end
	end
	table.clear(d.dily)
	table.clear(d.cile)
end

-- Pruzny prichod 0 -> 1 s malym prekmitem
local function pruzne(u: number): number
	local x = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end
ZivaFarma.pruzne = pruzne

---------------------------------------------------------------------------------------------------
-- Skupina dilu, ktera se hybe a zvetsuje kolem jednoho bodu (rostlina, vybava, domek)
---------------------------------------------------------------------------------------------------

export type Skupina = {
	zaklad: CFrame,
	dily: { BasePart },
	mista: { CFrame }, -- vzhledem k zakladu
	velikosti: { Vector3 },
	barvy: { Color3 },
	mera: number,
}

function ZivaFarma.skupina(dily: { BasePart }, zaklad: CFrame): Skupina
	local s: Skupina = { zaklad = zaklad, dily = dily, mista = {}, velikosti = {}, barvy = {}, mera = 1 }
	for i, dil in dily do
		s.mista[i] = zaklad:ToObjectSpace(dil.CFrame)
		s.velikosti[i] = dil.Size
		s.barvy[i] = dil.Color
	end
	return s
end

function ZivaFarma.nastavit(s: Skupina, kde: CFrame, mera: number, d: Davka)
	local m = math.max(mera, 0.02)
	if math.abs(m - s.mera) > 0.004 or (m == 1 and s.mera ~= 1) then
		s.mera = m
		for i, dil in s.dily do
			dil.Size = s.velikosti[i] * m
		end
	end
	for i, dil in s.dily do
		local misto = s.mista[i]
		posun(d, dil, kde * (misto.Rotation + misto.Position * s.mera))
	end
end

-- Vrati dily presne tam, kam je postavil server
function ZivaFarma.vratit(s: Skupina)
	for i, dil in s.dily do
		if dil.Parent then
			dil.Size = s.velikosti[i]
			dil.CFrame = s.zaklad * s.mista[i]
			dil.Color = s.barvy[i]
		end
	end
	s.mera = 1
end

---------------------------------------------------------------------------------------------------
-- Rostliny
---------------------------------------------------------------------------------------------------

export type Rostlina = { s: Skupina, faze: number, plody: { number }, svit: number? }

local PLOD: { [string]: boolean } = { Fruit = true, Glow = true }

-- misto = stred farmy na povrchu travy. Dily rozdeli k nejblizsi rostline.
function ZivaFarma.rostliny(uroda: Instance, misto: CFrame, vzacna: string?, strana: number?): { Rostlina }
	local mista = Uroda.mistaRostlin(vzacna, strana)
	local hromadky: { { BasePart } } = {}
	for i in mista do
		hromadky[i] = {}
	end
	for _, dil in uroda:GetChildren() do
		if dil:IsA("BasePart") then
			local p = misto:PointToObjectSpace(dil.Position)
			local nej, nejDal = 1, math.huge
			for i, kde in mista do
				local dal = (p.X - kde.X) ^ 2 + (p.Z - kde.Z) ^ 2
				if dal < nejDal then
					nej, nejDal = i, dal
				end
			end
			table.insert(hromadky[nej], dil)
		end
	end
	local rostliny: { Rostlina } = {}
	for i, kde in mista do
		if #hromadky[i] > 0 then
			local s = ZivaFarma.skupina(hromadky[i], misto * CFrame.new(kde.X, Uroda.VRCH_ZAHONU + Uroda.HREBEN, kde.Z))
			local plody = {}
			for j, dil in s.dily do
				if PLOD[dil.Name] then
					table.insert(plody, j)
				end
			end
			local p = s.zaklad.Position
			table.insert(rostliny, { s = s, faze = (p.X * 0.7 + p.Z * 0.4) % (2 * PI), plody = plody })
		end
	end
	return rostliny
end

-- Vitr, rust a poskakovani zralych. mera = velikost ve fazi (Uroda.mera), 1 = plna.
function ZivaFarma.krokRostlin(rostliny: { Rostlina }, t: number, mera: number, zrala: boolean, d: Davka)
	for i, r in rostliny do
		local f = r.faze
		local vitr = 0.05 + 0.035 * math.sin(t * 0.6 + f * 0.3)
		local a, b = vitr * math.sin(t * 1.9 + f), vitr * 0.7 * math.sin(t * 1.4 + f * 1.3)
		local skok = 0
		if zrala then
			local c = (t + i * 0.18) % 2.2
			if c < 0.36 then
				skok = 0.55 * math.sin(c / 0.36 * PI)
				b += 0.12 * math.sin(c / 0.36 * 2 * PI)
			end
			-- Zraly plod se pomalu rozsvecuje
			local svit = math.round((0.15 + 0.15 * math.sin(t * 3.6 + i)) * 50) / 50
			if svit ~= r.svit then -- barva se pise, jen kdyz se zmenila
				r.svit = svit
				for _, j in r.plody do
					r.s.dily[j].Color = r.s.barvy[j]:Lerp(BILA, svit)
				end
			end
		end
		ZivaFarma.nastavit(r.s, r.s.zaklad * CFrame.new(0, skok, 0) * CFrame.Angles(a, 0, b), mera, d)
	end
end

---------------------------------------------------------------------------------------------------
-- Plod jako samostatny model: ikona nad farmou, karta v okne, letici uroda
---------------------------------------------------------------------------------------------------

local function sedy(barva: Color3): Color3
	local h, s, v = barva:ToHSV()
	return Color3.fromHSV(h, s * 0.12, 0.35 + v * 0.4)
end

-- Spodek lezi v pocatku, plod je asi 2 study vysoky. zamceny = sedy, vzacna "zlata" = zlaty.
function ZivaFarma.plod(id: string, zamceny: boolean?, vzacna: string?): Model
	local model = Instance.new("Model")
	model.Name = "Crop"
	local plodina = Plodiny.najit(id)
	local zlaty = vzacna == "zlata"
	local barva = if zlaty then rgb(255, 200, 44) elseif plodina then plodina.barva else rgb(200, 60, 110)
	local function kostka(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, c: Color3)
		local p = Studs.dil(model, jmeno, CFrame.new(x, y + sy / 2, z), Vector3.new(sx, sy, sz), if zamceny then sedy(c) elseif zlaty then c:Lerp(rgb(255, 214, 92), 0.35) else c)
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
	end
	local list, stopka = rgb(76, 160, 70), rgb(92, 120, 50)
	if id == "meloun" then
		local pruh = if zlaty then rgb(214, 140, 30) else rgb(44, 128, 64)
		kostka("Fruit", 0, 0, 0, 2.4, 1.6, 1.8, barva)
		kostka("Stripe", -0.6, 0, 0, 0.4, 1.66, 1.86, pruh)
		kostka("Stripe", 0.6, 0, 0, 0.4, 1.66, 1.86, pruh)
		kostka("Stalk", 0, 1.66, 0, 0.3, 0.3, 0.3, stopka)
	elseif id == "dyne" then
		local tmava = barva:Lerp(rgb(120, 60, 20), 0.3)
		kostka("Fruit", 0, 0, 0, 2, 1.7, 2, barva)
		kostka("Rib", 0, 0.1, 0, 0.5, 1.5, 2.08, tmava)
		kostka("Rib", 0, 0.14, 0, 2.08, 1.42, 0.5, tmava)
		kostka("Stalk", 0, 1.7, 0, 0.5, 0.6, 0.5, stopka)
	elseif id == "kukurice" then
		kostka("Husk", 0, 0, 0, 1.5, 0.9, 1.3, rgb(120, 180, 80))
		kostka("Fruit", 0, 0.5, 0, 1, 1.9, 1, barva)
		kostka("Kernels", 0, 0.9, 0, 1.06, 0.3, 1.06, barva:Lerp(BILA, 0.35))
		kostka("Kernels", 0, 1.6, 0, 1.06, 0.3, 1.06, barva:Lerp(BILA, 0.35))
		kostka("Leaf", -0.8, 0, 0, 0.3, 1.5, 0.8, list)
		kostka("Leaf", 0.8, 0, 0, 0.3, 1.5, 0.8, list)
	elseif id == "hvezda" then
		kostka("Fruit", 0, 0.8, 0, 2.2, 0.7, 0.8, barva)
		kostka("Fruit", 0, 0.5, 0, 1, 1.7, 0.74, barva)
		kostka("Point", -0.55, 0, 0, 0.6, 0.9, 0.7, barva)
		kostka("Point", 0.55, 0, 0, 0.6, 0.9, 0.7, barva)
		kostka("Glow", 0, 0.95, 0, 0.5, 0.5, 0.9, rgb(255, 226, 110))
	else
		kostka("Berry", -0.52, 0, 0.1, 1, 1, 1, barva)
		kostka("Berry", 0.52, 0, -0.14, 1, 1, 1, barva:Lerp(BILA, 0.14))
		kostka("Berry", 0, 0.92, 0, 1, 1, 1, barva)
		kostka("Leaf", 0.12, 1.92, 0, 0.9, 0.2, 0.6, list)
		kostka("Stem", 0, 1.92, 0, 0.24, 0.5, 0.24, stopka)
	end
	model.WorldPivot = CFrame.new()
	return model
end

---------------------------------------------------------------------------------------------------
-- Slepice
---------------------------------------------------------------------------------------------------

type Slepice = {
	dily: { BasePart },
	mista: { CFrame },
	hlava: { boolean }, -- dil patri k hlave (zobe)
	kure: boolean,
	x: number,
	y: number,
	z: number,
	uhel: number,
	bod: number, -- kde stoji
	cil: number, -- kam jde (stejne cislo = stoji)
	doKdy: number,
	zobe: boolean,
	faze: number,
}

-- Kudy se da po farme chodit: pruh pred radky a dve mezery mezi nimi
local function body(plan: Uroda.Plan): { Vector2 }
	local kraj, vlevo, vpravo = plan.radky[#plan.radky] + 0.2, plan.mezery[1], plan.mezery[#plan.mezery]
	local pruh, vmezere = plan.predek - 0.2, plan.predek + 1.2 + (plan.delka - 4.2) * 0.5
	return { Vector2.new(-kraj, pruh), Vector2.new(vlevo, pruh), Vector2.new(vpravo, pruh), Vector2.new(kraj, pruh), Vector2.new(vlevo, vmezere), Vector2.new(vpravo, vmezere) }
end
local SOUSEDE = { { 2 }, { 1, 3, 5 }, { 2, 4, 6 }, { 3 }, { 2 }, { 3 } }
local KRK = CFrame.new(0, 0.8, -0.2)
-- Hejno podle urovne domku: "kure", nebo barva slepice
local HEJNO: { { Color3 | string } } = {
	{ "kure" },
	{ rgb(196, 120, 66) },
	{ rgb(248, 244, 234), "kure" },
	{ rgb(248, 244, 234), "kure", "kure" },
	{ rgb(255, 206, 84), "kure", "kure" },
}

local function slepice(rodic: Instance, druh: Color3 | string, bod: number, kde: Vector2): Slepice
	local kure = typeof(druh) == "string"
	local telo = if typeof(druh) == "Color3" then druh else rgb(255, 224, 96)
	local s: Slepice = {
		dily = {}, mista = {}, hlava = {}, kure = kure,
		x = kde.X, y = 0.4, z = kde.Y, uhel = 0, bod = bod, cil = bod, doKdy = 0, zobe = false, faze = nahoda:NextNumber(0, 6),
	}
	local m = if kure then 0.55 else 1
	local function dil(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3, hlava: boolean)
		local p = Studs.dil(rodic, jmeno, CFrame.identity, Vector3.new(sx, sy, sz) * m, barva)
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		table.insert(s.dily, p)
		table.insert(s.mista, CFrame.new(Vector3.new(x, y, z) * m))
		table.insert(s.hlava, hlava)
	end
	local ORANZ, OKO = rgb(248, 150, 50), rgb(36, 34, 48)
	dil("HenBody", 0, 0.55, 0.05, 0.74, 0.62, 0.95, telo, false)
	dil("HenHead", 0, 1.1, -0.38, 0.46, 0.56, 0.44, telo, true)
	dil("HenBeak", 0, 1.05, -0.68, 0.22, 0.16, 0.22, ORANZ, true)
	dil("HenEye", 0.24, 1.18, -0.46, 0.06, 0.14, 0.12, OKO, true)
	dil("HenEye", -0.24, 1.18, -0.46, 0.06, 0.14, 0.12, OKO, true)
	dil("HenLegs", 0, 0.13, 0.05, 0.4, 0.26, 0.14, ORANZ, false)
	if not kure then
		dil("HenTail", 0, 0.92, 0.52, 0.42, 0.56, 0.26, telo:Lerp(rgb(90, 50, 40), 0.25), false)
		dil("HenWing", 0.41, 0.6, 0.08, 0.12, 0.4, 0.6, telo:Lerp(rgb(90, 50, 40), 0.18), false)
		dil("HenWing", -0.41, 0.6, 0.08, 0.12, 0.4, 0.6, telo:Lerp(rgb(90, 50, 40), 0.18), false)
		dil("HenComb", 0, 1.46, -0.36, 0.14, 0.22, 0.34, rgb(222, 58, 62), true)
	end
	return s
end

-- vrchObra = vyska vrsku obri plodiny nad travou: slepice si na ni sedne, kurata zustanou v rohu
local function krokSlepice(s: Slepice, plan: Uroda.Plan, mista: { Vector2 }, misto: CFrame, t: number, dt: number, spi: boolean, raduje: boolean, vrchObra: number?, d: Davka)
	local cx: number, cz: number, cy: number
	local chuze = false
	if vrchObra and not s.kure then
		cx, cz, cy = plan.obr.X, plan.obr.Z, vrchObra
		s.x += (cx - s.x) * math.min(1, dt * 5)
		s.z += (cz - s.z) * math.min(1, dt * 5)
		s.uhel += (0 - s.uhel) * math.min(1, dt * 4)
		s.zobe = (t + s.faze) % 3 < 1.2
	else
		if vrchObra then
			s.cil = 4
		elseif t >= s.doKdy and s.cil == s.bod and not spi then
			-- Dozobala: jde na sousedni misto
			local volby = SOUSEDE[s.bod]
			s.cil = volby[nahoda:NextInteger(1, #volby)]
			s.zobe = false
		end
		cx, cz = mista[s.cil].X, mista[s.cil].Y
		local dx, dz = cx - s.x, cz - s.z
		local dal = math.sqrt(dx * dx + dz * dz)
		if dal > 0.05 then
			chuze = true
			local krok = math.min(dal, dt * (if s.kure then 1.9 else 1.3))
			s.x += dx / dal * krok
			s.z += dz / dal * krok
			local rozdil = (math.atan2(-dx, -dz) - s.uhel + PI) % (2 * PI) - PI
			s.uhel += rozdil * math.min(1, dt * 9)
		elseif s.bod ~= s.cil then
			s.bod = s.cil
			s.doKdy = t + nahoda:NextNumber(1.2, 4)
			s.zobe = nahoda:NextNumber() < 0.75
		end
		cy = if s.z > plan.predek + 0.1 then Uroda.VRCH_ZAHONU + Uroda.HREBEN else Uroda.VRCH_ZAHONU
	end
	s.y += (cy - s.y) * math.min(1, dt * 10)
	local skok, klop, zob = 0, 0, 0
	if raduje then
		skok = math.abs(math.sin(t * 11 + s.faze)) * 0.7
		s.uhel += dt * 7
	elseif chuze then
		skok = math.abs(math.sin(t * 12 + s.faze)) * 0.1
		klop = math.sin(t * 12 + s.faze) * 0.08
	elseif spi then
		skok = if s.kure then -0.1 else -0.2 -- sedi, hlavu ma sklopenou
		zob = 0.5
	elseif s.zobe then
		zob = math.max(0, math.sin(t * 7 + s.faze)) * 1.05
	end
	local kde = misto * CFrame.new(s.x, s.y + skok, s.z) * CFrame.Angles(0, s.uhel, klop)
	local m = if s.kure then 0.55 else 1
	local krk = CFrame.new(KRK.Position * m)
	local hlava = kde * krk * CFrame.Angles(-zob, 0, 0) * krk:Inverse()
	for i, dil in s.dily do
		posun(d, dil, (if s.hlava[i] then hlava else kde) * s.mista[i])
	end
end

---------------------------------------------------------------------------------------------------
-- Domek
---------------------------------------------------------------------------------------------------

type Tocna = { dil: BasePart, osa: CFrame, misto: CFrame, druh: string }
type Okno = { dil: BasePart, barva: Color3, material: Enum.Material, prah: number, sviti: boolean }

export type Domek = {
	misto: CFrame,
	uroven: number,
	plan: Uroda.Plan,
	body: { Vector2 }, -- kudy chodi slepice
	dily: { BasePart }, -- nehybne dily, posunou se jen pri radostnem poskoku
	cile: { CFrame },
	tocne: { Tocna },
	okna: { Okno },
	komin: CFrame?,
	koure: { Part },
	slepice: { Slepice },
	skokOd: number,
	raduje: number, -- do kdy se slepice raduji
	skace: boolean,
	skryto: boolean, -- koure a slepice jsou schovane
}

-- Lopatky se toci kolem naboje, korouhev kolem tyce
local OSY: { [string]: { string } } = { MillSail = { "MillAxle", "mlyn" }, PumpSail = { "PumpHub", "cerpadlo" }, Vane = { "VanePole", "korouhev" } }
local SVIT = rgb(255, 214, 120)
local KOURE = 4

function ZivaFarma.domek(dum: Instance, misto: CFrame, uroven: number, strana: number?): Domek
	local plan = Uroda.plan(strana)
	local dm: Domek = {
		misto = misto, uroven = uroven, plan = plan, body = body(plan), dily = {}, cile = {}, tocne = {}, okna = {}, komin = nil, koure = {}, slepice = {},
		skokOd = -10, raduje = 0, skace = false, skryto = false,
	}
	for _, dil in dum:GetChildren() do
		if not dil:IsA("BasePart") then
			continue
		end
		local osa = OSY[dil.Name]
		local naboj = if osa then dum:FindFirstChild(osa[1]) else nil
		if osa and naboj and naboj:IsA("BasePart") then
			table.insert(dm.tocne, { dil = dil, osa = naboj.CFrame, misto = naboj.CFrame:ToObjectSpace(dil.CFrame), druh = osa[2] })
		elseif dil.Name == "Flag" then
			local hrana = dil.CFrame * CFrame.new(-dil.Size.X / 2, 0, 0)
			table.insert(dm.tocne, { dil = dil, osa = hrana, misto = hrana:ToObjectSpace(dil.CFrame), druh = "vlajka" })
		else
			table.insert(dm.dily, dil)
			table.insert(dm.cile, dil.CFrame)
		end
		if string.sub(dil.Name, -6) == "Window" then
			table.insert(dm.okna, { dil = dil, barva = dil.Color, material = dil.Material, prah = 0.25 + (#dm.okna * 0.17) % 0.5, sviti = false })
		elseif dil.Name == "ChimneyCap" then
			dm.komin = dil.CFrame * CFrame.new(0, dil.Size.Y / 2, 0)
		end
	end
	return dm
end

-- Koure a slepice jsou nove dily, proto je ma jen farma blizko hrace a farma v okne
function ZivaFarma.podrobne(dm: Domek, rodic: Instance)
	if #dm.slepice == 0 then
		dm.skryto = false -- nove dily jsou videt
	end
	if #dm.slepice == 0 then
		for i, druh in HEJNO[math.clamp(dm.uroven, 1, #HEJNO)] do
			local bod = ({ 2, 4, 1 })[i] or 1
			table.insert(dm.slepice, slepice(rodic, druh, bod, dm.body[bod]))
		end
	end
	local komin = dm.komin
	if komin and #dm.koure == 0 then
		for i = 1, KOURE do
			local p = Studs.dil(rodic, "Smoke", komin, Vector3.one * 0.3, rgb(236, 238, 244))
			p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
			dm.koure[i] = p
		end
	end
end

function ZivaFarma.zjednodusit(dm: Domek)
	for _, s in dm.slepice do
		for _, dil in s.dily do
			dil:Destroy()
		end
	end
	for _, p in dm.koure do
		p:Destroy()
	end
	table.clear(dm.slepice)
	table.clear(dm.koure)
end

-- Schova koure a slepice, kdyz hrac farmu prave prenasi
function ZivaFarma.skryt(dm: Domek, ano: boolean)
	if ano == dm.skryto then
		return
	end
	dm.skryto = ano
	local kolik = if ano then 1 else 0
	for _, s in dm.slepice do
		for _, dil in s.dily do
			dil.LocalTransparencyModifier = kolik
		end
	end
	for _, p in dm.koure do
		p.LocalTransparencyModifier = kolik
	end
end

-- Domek poskoci a slepice se raduji (sklizen, vylepseni)
function ZivaFarma.radost(dm: Domek, t: number, doba: number)
	dm.skokOd = t
	dm.raduje = t + doba
end

-- hybat = smi se hybat s dily domku (ne, dokud ho stavi Controllers/Vystavba)
function ZivaFarma.krokDomku(dm: Domek, t: number, dt: number, noc: number, hybat: boolean, vrchObra: number?, d: Davka)
	if hybat then
		local u = (t - dm.skokOd) / 0.5
		local zdvih = CFrame.identity
		if u >= 0 and u < 1 then
			zdvih = CFrame.new(0, 0.7 * math.abs(math.sin(u * 2 * PI)) * (1 - u), 0)
			dm.skace = true
		end
		if dm.skace then
			for i, dil in dm.dily do
				posun(d, dil, zdvih * dm.cile[i])
			end
			if u >= 1 then
				dm.skace = false
			end
		end
		for _, k in dm.tocne do
			local uhel: CFrame
			if k.druh == "mlyn" then
				uhel = CFrame.Angles(0, 0, t * 0.9 % (2 * PI))
			elseif k.druh == "cerpadlo" then
				uhel = CFrame.Angles(0, 0, t * 2.4 % (2 * PI))
			elseif k.druh == "korouhev" then
				uhel = CFrame.Angles(0, 0.6 * math.sin(t * 0.7) + 0.2 * math.sin(t * 2.1), 0)
			else
				uhel = CFrame.Angles(0, 0.22 * math.sin(t * 5) + 0.12 * math.sin(t * 8.3), 0)
			end
			posun(d, k.dil, zdvih * k.osa * uhel * k.misto)
		end
	end
	-- Okna se vecer rozsveci jedno po druhem
	for _, o in dm.okna do
		local ma = noc > o.prah
		if ma ~= o.sviti then
			o.sviti = ma
			o.dil.Material = if ma then Enum.Material.Neon else o.material
			o.dil.Color = if ma then SVIT else o.barva
		end
	end
	local komin = dm.komin
	if komin then
		for i, p in dm.koure do
			local u = (t * 0.26 + (i - 1) / KOURE) % 1
			local strana = 0.35 + 0.65 * u
			p.Size = Vector3.one * (0.3 + 0.75 * u)
			p.Transparency = 0.1 + 0.9 * u * u
			posun(d, p, komin * CFrame.new(math.sin(t * 0.8 + i) * 0.25 * strana + 0.9 * u, 0.1 + 3.1 * u, 0) * CFrame.Angles(u * 1.4, u * 2 + i, 0))
		end
	end
	for _, s in dm.slepice do
		krokSlepice(s, dm.plan, dm.body, dm.misto, t, dt, noc > 0.6, t < dm.raduje, vrchObra, d)
	end
end

-- Vrati domek do stavu ze serveru a uklidi pridane dily
function ZivaFarma.zrusit(dm: Domek)
	ZivaFarma.zjednodusit(dm)
	for i, dil in dm.dily do
		if dm.skace and dil.Parent then
			dil.CFrame = dm.cile[i]
		end
	end
	for _, k in dm.tocne do
		if k.dil.Parent then
			k.dil.CFrame = k.osa * k.misto
		end
	end
	for _, o in dm.okna do
		if o.sviti and o.dil.Parent then
			o.dil.Material = o.material
			o.dil.Color = o.barva
		end
	end
end

return ZivaFarma
