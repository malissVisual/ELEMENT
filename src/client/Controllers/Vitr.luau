--!strict
-- Vitr (24. 12.: lepsi celkova atmosfera). Pres ostrov jdou poryvy jako vlny: trava, kvitky, kere, vysoky porost
-- a koruny stromu se pred nimi postupne sklani a zase narovnavaji. S poryvem obcas proleti bila caricka vetru.
--   Vitr.sila(x, z, cas)  jak moc na miste fouka (0 az 1,3); smi volat kazdy, kdo neco rozhybava sam
--   Vitr.SMER             kam fouka (vodorovny jednotkovy smer, vsude stejny)
--   workspace.GlobalWind  nastavuje jen tenhle skript, unasi castice s WindAffectsDrag a vysoke mraky
--
-- Hybe se jen s tim, co nikdo jiny nerozhybava: workspace.Meadow (Controllers/Louka), workspace.Overgrowth
-- (Porost) a stromy ze serveru (Dekorace: Koruna, Kvet, List, Kokos; Islands.<jmeno>: Crown). Kvetiny Bloom,
-- vlajky, praporky a lampiony maji vlastni skripty (Pohyby, Drobnosti, Nadvori, ZivotBlossom).
-- Rozpocet: nejvys 150 nejblizsich dilu do 75 studu, tricetkrat za sekundu jednim BulkMoveTo, mimo zaber stoji.
-- Kazdy dil si pamatuje, kde ho kdo postavil; kdyz vypadne z vyberu, vrati se tam.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Kvalita = require(script.Parent.Parent.Kvalita)
local Zaber = require(script.Parent.Parent.Zaber)
local Nalada = require(script.Parent.Nalada)

local Vitr = {}

local SMER = Vector3.new(0.8, 0, 0.6)
local NAPRIC = Vector3.new(-SMER.Z, 0, SMER.X)
local OSA = Vector3.yAxis:Cross(SMER) -- naklon kolem teto osy sklopi vrsek po vetru
local RYCHLOST = 24 -- studu za sekundu, jak rychle poryv postupuje
local DOSAH = 75
local NEJVIC = 150
local PREHLED = 1.5
local KROK = 1 / 30
local KROK_SLABY = 1 / 18

Vitr.SMER = SMER

-- Klidny vanek a pres nej poryvy: pruhy po 140 studech, zesilene delsi vlnou, at nechodi jako hodiny
function Vitr.sila(x: number, z: number, ted: number): number
	local s = x * SMER.X + z * SMER.Z - ted * RYCHLOST
	local n = x * NAPRIC.X + z * NAPRIC.Z
	local vlna = math.sin(s * 0.045 + 0.5 * math.sin(n * 0.03)) + 0.7 * math.sin(s * 0.019 + n * 0.012 + 1.3)
	local poryv = math.clamp((vlna - 0.35) / 1.2, 0, 1)
	return 0.28 + poryv * poryv * (3 - 2 * poryv)
end

type Kus = {
	dil: BasePart,
	cf: CFrame, -- jak ho kdo postavil
	pata: CFrame, -- bod na zemi, kolem ktereho se sklani (jen posun)
	odPaty: CFrame,
	strom: boolean, -- strom se neotaci kolem paty, koruna se jen posune podle vysky
	mira: number, -- trs: radiany, strom: studu
	faze: number,
	prehled: number,
	hnuto: boolean,
}
type Kandidat = { dil: BasePart, dal: number, pataY: number, strom: boolean, mira: number }

local kusy: { [BasePart]: Kus } = {}
local kandidati: { Kandidat } = {}
local cislo = 0
local hybane: { BasePart } = {}
local kam: { CFrame } = {}

-- Trsy a kere: o kolik radianu se v poryvu sklopi
local TRSY: { [string]: number } = { Tuft = 0.34, FrozenTuft = 0.12, Bush = 0.1 }
local KORUNY: { [string]: boolean } = { Koruna = true, Kvet = true, List = true, Kokos = true, Crown = true }
-- Stromy se behem hry nestavi: seznam korun se dela znovu, jen kdyz se zmeni pocet dilu
local stromy: { [Instance]: { pocet: number, dily: { BasePart } } } = setmetatable({}, { __mode = "k" }) :: any

local function vratit(k: Kus)
	-- I dil, ktery Louka zrovna schovala (Parent = nil), se musi vratit rovny
	if k.hnuto then
		k.dil.CFrame = k.cf
	end
end

local function pridat(dil: BasePart, oko: Vector3, pataY: number, strom: boolean, mira: number)
	local dal = (dil.Position - oko).Magnitude
	if dal < DOSAH + (if strom then 25 else 0) then
		table.insert(kandidati, { dil = dil, dal = dal, pataY = pataY, strom = strom, mira = mira })
	end
end

-- Puvodni misto: dil v pohybu uz stoji jinde
local function klid(dil: BasePart): CFrame
	local k = kusy[dil]
	return if k then k.cf else dil.CFrame
end

local function louka(oko: Vector3)
	local slozka = workspace:FindFirstChild("Meadow")
	if not slozka then
		return
	end
	-- Kvet nese stonek: oba maji stejnou patu, hledaji se podle mista
	local stonky: { [string]: number } = {}
	local kvitky: { [string]: BasePart } = {}
	for _, d in slozka:GetChildren() do
		if not d:IsA("BasePart") then
			continue
		end
		local mira = TRSY[d.Name]
		if mira then
			local p = klid(d).Position
			-- Vrsek kere lezi na spodku: pata je u obou zem (spodek je vysoky 1,4, viz Louka.hromadka)
			local pata = p.Y - d.Size.Y / 2 - (if d.Name == "Bush" and d.Size.Y < 1 then 1.4 else 0)
			pridat(d, oko, pata, false, mira)
		elseif d.Name == "Stalk" or d.Name == "Petal" then
			local p = klid(d).Position
			local klic = `{math.round(p.X * 4)}_{math.round(p.Z * 4)}`
			if d.Name == "Stalk" then
				local pata = p.Y - d.Size.Y / 2
				stonky[klic] = pata
				pridat(d, oko, pata, false, 0.3)
			else
				kvitky[klic] = d
			end
		end
	end
	for klic, kvet in kvitky do
		local pata = stonky[klic]
		if pata then
			pridat(kvet, oko, pata, false, 0.3)
		end
	end
end

local function porost(oko: Vector3)
	local slozka = workspace:FindFirstChild("Overgrowth")
	for _, trs in if slozka then slozka:GetChildren() else {} do
		if trs:IsA("Model") and (trs.WorldPivot.Position - oko).Magnitude < DOSAH then
			for _, d in trs:GetChildren() do
				if d:IsA("BasePart") then
					-- Siroke kusy (ker, parez) jen dychaji, vysoka trava se sklani
					pridat(d, oko, trs.WorldPivot.Y, false, if d.Size.X > 1.3 then 0.04 else 0.2)
				end
			end
		end
	end
end

local function koruny(oko: Vector3)
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	for _, model in if ostrovy then ostrovy:GetChildren() else {} do
		if not model:IsA("Model") then
			continue
		end
		local povrch = model:GetPivot()
		if (povrch.Position - oko).Magnitude > Pozemky.NEJDAL + Obrys.S_PLAZI + DOSAH then
			continue
		end
		local dalsi = model:FindFirstChild("Islands")
		for i, popis in Config.OSTROVY do
			local zdroj = if i == 1 then model:FindFirstChild("Dekorace") else dalsi and dalsi:FindFirstChild(popis.jmeno)
			if not zdroj or (Pozemky.stred(povrch, i).Position - oko).Magnitude > Obrys.S_PLAZI + DOSAH then
				continue
			end
			local deti = zdroj:GetChildren()
			local seznam = stromy[zdroj]
			if not seznam or seznam.pocet ~= #deti then
				local dily: { BasePart } = {}
				for _, d in deti do
					if KORUNY[d.Name] and d:IsA("BasePart") then
						table.insert(dily, d)
					end
				end
				seznam = { pocet = #deti, dily = dily }
				stromy[zdroj] = seznam
			end
			for _, d in seznam.dily do
				if d.Parent and (d.Position - oko).Magnitude < DOSAH + 25 then
					-- Strom na terase stoji vys nez trava dole
					local m = povrch:PointToObjectSpace(d.Position)
					pridat(d, oko, povrch.Y + (if i == 1 then Obrys.vyska(1, m.X, m.Z) else 0), true, 0.4)
				end
			end
		end
	end
end

local function prehled(oko: Vector3)
	cislo += 1
	table.clear(kandidati)
	louka(oko)
	porost(oko)
	if Kvalita.uroven() >= 5 then
		koruny(oko) -- koruny vrhaji stin a jejich pohyb ho nuti prepocitat
	end
	table.sort(kandidati, function(a: Kandidat, b: Kandidat): boolean
		return a.dal < b.dal
	end)
	for i = 1, math.min(#kandidati, math.floor(NEJVIC * Kvalita.podil())) do
		local n = kandidati[i]
		local k = kusy[n.dil]
		if k then
			k.prehled = cislo
			continue
		end
		local cf = n.dil.CFrame
		local pata = CFrame.new(cf.X, n.pataY, cf.Z)
		kusy[n.dil] = {
			dil = n.dil,
			cf = cf,
			pata = pata,
			odPaty = pata:Inverse() * cf,
			strom = n.strom,
			-- Koruna: cim vys nad zemi, tim dal se posune (spicka jehlicanu nejvic)
			mira = if n.strom then n.mira * math.clamp((cf.Y - n.pataY) / 10, 0.2, 1.4) ^ 1.4 else n.mira,
			-- Strom se musi hybat cely spolu, trsy kazdy trochu jinak
			faze = if n.strom then (math.floor(cf.X / 14) + math.floor(cf.Z / 14)) * 0.9 else (cf.X * 1.7 + cf.Z * 2.3) % 6.28,
			prehled = cislo,
			hnuto = false,
		}
	end
	table.clear(kandidati)
	for dil, k in kusy do
		if k.prehled ~= cislo then
			vratit(k)
			kusy[dil] = nil
		end
	end
end

local function uklid()
	for dil, k in kusy do
		vratit(k)
		kusy[dil] = nil
	end
end

local function hybat(ted: number, kamera: Camera, mira: number)
	table.clear(hybane)
	table.clear(kam)
	for dil, k in kusy do
		if not dil.Parent then
			vratit(k)
			kusy[dil] = nil
			continue
		end
		local p = k.pata.Position
		if not Zaber.vidi(kamera, k.cf.Position, 5) then
			continue
		end
		local s = Vitr.sila(p.X, p.Z, ted) * mira
		local cil: CFrame
		if k.strom then
			-- Koruna po vetru uhne a pomalu se kolem toho mista houpe
			local o = k.mira * (0.75 * s + 0.35 * math.sin(ted * 1.5 + k.faze) * (0.3 + s))
			cil = k.cf + SMER * o + NAPRIC * (0.25 * k.mira * s * math.sin(ted * 1.1 + k.faze * 1.7))
		else
			local uhel = k.mira * (0.75 * s + 0.3 * math.sin(ted * 4.6 + k.faze) * (0.25 + s))
			cil = k.pata * CFrame.fromAxisAngle(OSA, uhel) * k.odPaty
		end
		k.hnuto = true
		table.insert(hybane, dil)
		table.insert(kam, cil)
	end
	if #hybane > 0 then
		workspace:BulkMoveTo(hybane, kam, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

---------------------------------------------------------------------------------------------------
-- Caricky vetru: tenka bila stopa, ktera s poryvem preleti pred hracem a udela smycku
---------------------------------------------------------------------------------------------------

local CARA_TRVA = 2.6
local CARA_DELKA = 52
type Cara = { dil: Part, stopa: Trail, od: Vector3, start: number, vlna: number, smycka: number }
local cara: Cara? = nil
local dalsiCara = 0
local nahoda = Random.new()

local function novaCara(): Cara
	local dil = Instance.new("Part")
	dil.Name = "WindLine"
	dil.Anchored, dil.CanCollide, dil.CanTouch, dil.CanQuery, dil.CastShadow = true, false, false, false, false
	dil.Transparency = 1
	dil.Size = Vector3.one * 0.2
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 0.11, 0), Vector3.new(0, -0.11, 0)
	a.Parent, b.Parent = dil, dil
	local stopa = Instance.new("Trail")
	stopa.Attachment0, stopa.Attachment1 = a, b
	stopa.FaceCamera = true
	stopa.Lifetime = 0.85
	stopa.MinLength = 0.15
	stopa.LightInfluence = 0.4
	stopa.LightEmission = 0.3
	stopa.Color = ColorSequence.new(Color3.new(1, 1, 1))
	stopa.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.3, 0.45), NumberSequenceKeypoint.new(1, 1) })
	stopa.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(1, 0) })
	stopa.Enabled = false
	stopa.Parent = dil
	dil.Parent = workspace
	return { dil = dil, stopa = stopa, od = Vector3.zero, start = -100, vlna = 0, smycka = 0 }
end

-- cas = cas vetru, spolecny pro vsechny hrace. Let samotne caricky bezi podle hodin klienta.
local function hybatCarou(cas: number, kamera: Camera, povoleno: boolean)
	local ted = os.clock()
	local c = cara
	if not c or not c.dil.Parent then
		c = novaCara()
		cara = c
	end
	local t = (ted - c.start) / CARA_TRVA
	if t > 1 then
		if c.stopa.Enabled then
			c.stopa.Enabled = false
			dalsiCara = ted + nahoda:NextNumber(3.5, 8)
		end
		local ohnisko = kamera.Focus.Position
		if not povoleno or ted < dalsiCara or Vitr.sila(ohnisko.X, ohnisko.Z, cas) < 0.75 then
			return
		end
		local vpred = kamera.CFrame.LookVector * Vector3.new(1, 0, 1)
		local kolem = if vpred.Magnitude > 0.05 then vpred.Unit * nahoda:NextNumber(8, 24) else Vector3.zero
		c.od = ohnisko + kolem - SMER * (CARA_DELKA * 0.5) + NAPRIC * nahoda:NextNumber(-8, 8) + Vector3.new(0, nahoda:NextNumber(3, 9), 0)
		c.start = ted
		c.vlna = nahoda:NextNumber(0, 6)
		c.smycka = nahoda:NextNumber(1.6, 2.8)
		c.dil.CFrame = CFrame.new(c.od)
		c.stopa:Clear()
		c.stopa.Enabled = true
		return
	end
	-- Rovny let, uprostred jedna smycka (kruh ve svisle rovine po vetru)
	local u = t * t * (3 - 2 * t)
	local v = math.clamp((t - 0.38) / 0.3, 0, 1)
	local a = v * v * (3 - 2 * v) * 2 * math.pi
	local misto = c.od + SMER * (u * CARA_DELKA + c.smycka * math.sin(a))
		+ Vector3.new(0, 0.9 * math.sin(t * 7 + c.vlna) + c.smycka * (1 - math.cos(a)), 0)
		+ NAPRIC * (1.2 * math.sin(t * 4 + c.vlna))
	c.dil.CFrame = CFrame.new(misto)
end

---------------------------------------------------------------------------------------------------

function Vitr.start()
	Kvalita.poPriletu()
	local odPrehledu, odKroku, odVetru = PREHLED, 0, 1
	RunService.PreRender:Connect(function(dt: number)
		local kamera = workspace.CurrentCamera
		if not kamera then
			return
		end
		dt = math.min(dt, 0.1)
		local ted = workspace:GetServerTimeNow() % 10000 -- poryv jde pres ostrov u vsech hracu zaroven
		local klidne = Kvalita.klid()
		local vJeskyni = Nalada.misto("jeskyne") > 0.5
		odPrehledu += dt
		if odPrehledu >= PREHLED then
			odPrehledu = 0
			if vJeskyni then
				uklid()
			else
				-- Stred je u postavy, ne u kamery: shora ze stavby se tak hybe to, na co se hrac diva
				prehled(kamera.Focus.Position)
			end
		end
		odVetru += dt
		if odVetru >= 0.25 then
			odVetru = 0
			local f = kamera.Focus.Position
			workspace.GlobalWind = if vJeskyni then Vector3.zero else SMER * (3 + 11 * Vitr.sila(f.X, f.Z, ted))
		end
		odKroku += dt
		if odKroku >= (if Kvalita.uroven() > 4 then KROK else KROK_SLABY) then
			odKroku = 0
			hybat(ted, kamera, if klidne then 0.35 else 1)
		end
		hybatCarou(ted, kamera, not klidne and not vJeskyni)
	end)
end

return Vitr
