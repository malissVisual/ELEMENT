--!strict
-- Zivot ozdob ostrova (Shared.DekoraceModel): houpacka se houpe, vlajky vlaji, lampy vecer sviti, plamen poskakuje,
-- kasna tryska a trpaslik po stouchnuti nadskoci. Server ozdoby jen postavi (Systems/Dekorace), vsechen pohyb je
-- mistni a pocita se z hodin serveru, takze ho vsichni vidi stejne. Co se jak hybe, rika atribut Zije.
--
-- Rozpocet: nejblizsi ozdoby do DOSAH studu, dokud se nenascita NEJVIC dilu, a jedno spojeni (PreRender).
-- Prehled se dela jednou za sekundu. Vzdalena ozdoba se vrati do klidu, svetla ji zhasnou, sklo sviti dal.
-- Ozdoba mimo zaber stoji, plameny a voda meni velikost dvacetkrat za sekundu. Kolik lamp sviti naraz,
-- urcuje Controllers/Svetla.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local DekoraceModel = require(ReplicatedStorage.Shared.DekoraceModel)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Sceny = require(script.Parent.Parent.Sceny)
local Zaber = require(script.Parent.Parent.Zaber)
local DenNoc = require(script.Parent.DenNoc)
local Svetla = require(script.Parent.Svetla)
local Zvuky = require(script.Parent.Zvuky)

local Dekorace = {}

local hrac = Players.LocalPlayer

local DOSAH = 85
local NEJVIC = 170 -- hybajicich se dilu najednou
local PREHLED = 1
local TVAR, SVIT = 1 / 20, 1 / 10 -- jak casto se pise velikost plamenu a vody a jas svetel
local STRED, POLOMER = Vector3.new(0, 6, 0), 11 -- koule kolem nejvetsi ozdoby (balon)
local KLID = 0.6 -- s po objeveni modelu: do te doby Controllers/Vystavba rozhodne, jestli ho necha vyrust
local SLYSET = 32 -- zvuk pouziti slysi jen hrac pobliz
local MINCE = 0.65 -- s letu mince
local ZLATA, BILA = Color3.fromRGB(255, 205, 70), Color3.new(1, 1, 1)
local VODA = Color3.fromRGB(130, 210, 250)

type Skupina = {
	zije: string,
	pivot: CFrame,
	dily: { BasePart },
	mista: { CFrame }, -- vzhledem k pivotu
	sedadlo: Seat?,
	sila: number, -- radiany
	houpe: number, -- radiany, kdyz na sedadle nekdo sedi
	rozkyv: number,
	tempo: number,
	osa: string,
	okruh: number,
	faze: number,
}
type Dilek = { dil: BasePart, zije: string, cf: CFrame, velikost: Vector3, faze: number }
type Lampa = { dil: BasePart, barva: Color3, zar: Color3, svetlo: PointLight?, jas: number }
type Ozdoba = {
	model: Model,
	druh: string,
	misto: Vector3,
	od: number,
	hotova: boolean, -- dily jsou zapsane
	zive: boolean, -- prave se hybe
	skupiny: { Skupina },
	dilky: { Dilek },
	lampy: { Lampa },
	ohne: { { svetlo: PointLight, jas: number } }, -- sviti i ve dne
	zdroje: { ParticleEmitter },
	pohyblivych: number,
	noc: number, -- pro jakou tmu jsou nastavene lampy
	pouzito: number, -- cas serveru
	spojeni: RBXScriptConnection?,
}
type Mince = { dil: BasePart, od: Vector3, kam: Vector3, zacatek: number }

local ozdoby: { [Model]: Ozdoba } = {}
local zive: { Ozdoba } = {}
local mince: { Mince } = {}
-- Pole pro BulkMoveTo, plni se kazdy snimek znovu
local hybane: { BasePart } = {}
local kam: { CFrame } = {}

local function cislo(d: Instance, jmeno: string, jinak: number): number
	local h = d:GetAttribute(jmeno)
	return if typeof(h) == "number" then h else jinak
end

-- Zapise dily ozdoby v klidove poloze. Vola se az kdyz model doroste.
local function zapsat(o: Ozdoba)
	o.hotova = true
	local zaklad = (o.misto.X * 0.7 + o.misto.Z * 1.3) % 6.28 -- stejne ozdoby vedle sebe se nehybou naraz
	for i, d in o.model:GetDescendants() do
		local zije = d:GetAttribute("Zije")
		if d:IsA("ParticleEmitter") then
			table.insert(o.zdroje, d)
		elseif typeof(zije) ~= "string" then
			continue
		elseif d:IsA("Model") then
			local pivot = d:GetPivot()
			local s: Skupina = {
				zije = zije, pivot = pivot, dily = {}, mista = {}, sedadlo = nil,
				sila = math.rad(cislo(d, "Sila", 5)), houpe = math.rad(cislo(d, "Houpe", 0)), rozkyv = 0,
				tempo = cislo(d, "Tempo", 1.4), osa = "x", okruh = cislo(d, "Okruh", 1), faze = zaklad + i * 0.37,
			}
			local osa = d:GetAttribute("Osa")
			if typeof(osa) == "string" then
				s.osa = osa
			end
			for _, p in d:GetDescendants() do
				if p:IsA("BasePart") then
					table.insert(s.dily, p)
					table.insert(s.mista, pivot:ToObjectSpace(p.CFrame))
					if p:IsA("Seat") then
						s.sedadlo = p
					end
				end
			end
			o.pohyblivych += #s.dily
			table.insert(o.skupiny, s)
		elseif d:IsA("BasePart") then
			if zije == "svetlo" then
				local zar = d:GetAttribute("Zar")
				local svetlo = d:FindFirstChildOfClass("PointLight")
				table.insert(o.lampy, { dil = d, barva = d.Color, zar = if typeof(zar) == "Color3" then zar else ZLATA, svetlo = svetlo, jas = if svetlo then svetlo.Brightness else 0 })
				if svetlo then
					svetlo.Brightness = 0
					svetlo.Enabled = true -- dal ho prepina jen Controllers/Svetla
				end
			else
				o.pohyblivych += 1
				table.insert(o.dilky, { dil = d, zije = zije, cf = d.CFrame, velikost = d.Size, faze = zaklad + i })
				local ohen = d:FindFirstChildOfClass("PointLight")
				if ohen then
					table.insert(o.ohne, { svetlo = ohen, jas = ohen.Brightness })
				end
			end
		end
	end
end

-- Jas svetel. Hori jen u ozdob, ktere se prave hybou (jsou pobliz).
local function svitit(o: Ozdoba)
	local noc = DenNoc.noc()
	for _, l in o.lampy do
		local svetlo = l.svetlo
		if svetlo then
			local jas = if o.zive and noc > 0.05 then l.jas * noc * Svetla.vaha(svetlo) else 0
			if math.abs(svetlo.Brightness - jas) > 0.01 or (jas == 0 and svetlo.Brightness > 0) then
				svetlo.Brightness = jas
			end
		end
	end
	for _, l in o.ohne do
		local jas = l.jas * Svetla.vaha(l.svetlo)
		if math.abs(l.svetlo.Brightness - jas) > 0.01 then
			l.svetlo.Brightness = jas
		end
	end
end

-- Skla lamp podle denni doby
local function rozsvitit(o: Ozdoba)
	local noc = DenNoc.noc()
	if math.abs(noc - o.noc) > 0.02 or (noc ~= o.noc and (noc == 0 or noc == 1)) then
		o.noc = noc
		for _, l in o.lampy do
			l.dil.Color = l.barva:Lerp(l.zar, noc)
			l.dil.Material = if noc > 0.4 then Enum.Material.Neon else Enum.Material.Plastic
		end
	end
	svitit(o)
end

local function zastavit(o: Ozdoba)
	o.zive = false
	for _, s in o.skupiny do
		for i, p in s.dily do
			p.CFrame = s.pivot * s.mista[i]
		end
	end
	for _, d in o.dilky do
		d.dil.Size = d.velikost
		d.dil.CFrame = d.cf
	end
	for _, z in o.zdroje do
		z.Enabled = false
	end
end

------------------------------------------------------------------------
-- Pouziti
------------------------------------------------------------------------

local function nejblizsiHrac(misto: Vector3): Vector3?
	local nejbliz, kde = 16, nil :: Vector3?
	for _, h in Players:GetPlayers() do
		local postava = h.Character
		local p = if postava then postava:GetPivot().Position else nil
		if p and (p - misto).Magnitude < nejbliz then
			nejbliz, kde = (p - misto).Magnitude, p
		end
	end
	return kde
end

local function pouzita(o: Ozdoba)
	o.pouzito = cislo(o.model, "Pouzito", 0)
	-- Hosta, ktery prisel az potom, stare pouziti nezajima
	if not o.zive or workspace:GetServerTimeNow() - o.pouzito > 2 then
		return
	end
	local kamera = workspace.CurrentCamera
	local slysi = kamera ~= nil and (kamera.CFrame.Position - o.misto).Magnitude < SLYSET
	if o.druh == "ohniste" then
		for _, z in o.zdroje do
			z:Emit(22)
		end
		if slysi then
			Zvuky.hrat("uderSlaby", 0.8)
		end
	elseif o.druh == "trpaslik" then
		Sceny.castice("GnomeStars", o.misto + Vector3.new(0, 3.5, 0), {
			barva = ZLATA, pocet = 12, velikost = 0.6, rychlost = NumberRange.new(5, 9), zivot = NumberRange.new(0.5, 0.8), rozptyl = 60, tiha = 14,
		})
		if slysi then
			Zvuky.hrat("plod", 1.2)
		end
	elseif o.druh == "kasna" then
		local od = nejblizsiHrac(o.misto) or o.misto + Vector3.new(0, 3, 6)
		local smer = (od - o.misto) * Vector3.new(1, 0, 1)
		local kamDopadne = o.misto + (if smer.Magnitude > 0.1 then smer.Unit * 2.1 else Vector3.zero) + Vector3.new(0, 1.2, 0)
		local dil = Studs.dil(workspace, "WishCoin", CFrame.new(od), Vector3.new(0.7, 0.7, 0.18), ZLATA)
		dil.CanCollide, dil.CanQuery, dil.CanTouch, dil.CastShadow = false, false, false, false
		Studs.povrch(dil, true)
		table.insert(mince, { dil = dil, od = od + Vector3.new(0, 1, 0), kam = kamDopadne, zacatek = os.clock() })
		if slysi then
			Zvuky.hrat("klik", 1.4)
		end
	end
end

local function hybatMince()
	for i = #mince, 1, -1 do
		local m = mince[i]
		local u = (os.clock() - m.zacatek) / MINCE
		if u < 1 then
			local kde = m.od:Lerp(m.kam, u) + Vector3.new(0, 4.5 * 4 * u * (1 - u), 0)
			m.dil.CFrame = CFrame.new(kde) * CFrame.Angles(u * 19, 0.6, 0)
		else
			m.dil:Destroy()
			table.remove(mince, i)
			Sceny.castice("WishSplash", m.kam, {
				barva = BILA, barva2 = VODA, pocet = 14, velikost = 0.5, rychlost = NumberRange.new(6, 11), zivot = NumberRange.new(0.4, 0.7), rozptyl = 28, tiha = 30,
			})
			local kamera = workspace.CurrentCamera
			if kamera and (kamera.CFrame.Position - m.kam).Magnitude < SLYSET then
				Zvuky.hrat("zlato", 1.3)
			end
		end
	end
end

------------------------------------------------------------------------
-- Pohyb
------------------------------------------------------------------------

local function pridat(s: Skupina, posun: CFrame)
	local cf = s.pivot * posun
	for i, p in s.dily do
		if p == s.sedadlo then
			p.CFrame = cf * s.mista[i] -- se sedadlem se veze i postava
		else
			table.insert(hybane, p)
			table.insert(kam, cf * s.mista[i])
		end
	end
end

local function hybatSkupinou(s: Skupina, t: number, dt: number, odPouziti: number)
	if s.zije == "kyve" then
		local sedadlo = s.sedadlo
		local cil = if sedadlo and sedadlo.Occupant then s.houpe else s.sila
		if s.rozkyv ~= cil then
			s.rozkyv += (cil - s.rozkyv) * (1 - math.exp(-dt * 0.9)) -- hrac se rozhoupe postupne
		end
		local a = s.rozkyv * math.sin(t * s.tempo + s.faze)
		if s.osa == "xz" then
			pridat(s, CFrame.Angles(a, 0, s.rozkyv * math.sin(t * s.tempo * 0.73 + s.faze * 1.7)))
		elseif s.osa == "z" then
			pridat(s, CFrame.Angles(0, 0, a))
		elseif s.osa == "y" then
			pridat(s, CFrame.Angles(0, a, 0))
		else
			pridat(s, CFrame.Angles(a, 0, 0))
		end
	elseif s.zije == "skok" then
		if odPouziti < 0.75 then
			local u = odPouziti / 0.75
			pridat(s, CFrame.new(0, 2.2 * 4 * u * (1 - u), 0) * CFrame.Angles(0, Sceny.hladce(u) * math.pi * 2, 0))
		else
			pridat(s, CFrame.Angles(0, 0, math.rad(2) * math.sin(t * 1.6 + s.faze)))
		end
	elseif s.zije == "ptak" then
		local c = (t + s.faze) % 5.2
		local skok = if c < 0.35 then c / 0.35 elseif c > 0.45 and c < 0.8 then (c - 0.45) / 0.35 else 0
		local klov = if c > 2.4 and c < 3 then math.abs(math.sin((c - 2.4) / 0.6 * math.pi * 2)) else 0
		pridat(s, CFrame.new(0, 0.55 * 4 * skok * (1 - skok), 0) * CFrame.Angles(-0.6 * klov, if c > 0.4 and c < 2 then 0.5 else 0, 0))
	elseif s.zije == "motyl" then
		local a = t * 0.8 + s.faze
		local r = s.okruh * (0.8 + 0.2 * math.sin(a * 2.3))
		local kde = Vector3.new(math.cos(a) * r, 0.45 * math.sin(a * 1.7), math.sin(a) * r)
		local telo = s.pivot * CFrame.lookAt(kde, kde + Vector3.new(-math.sin(a), 0.1, math.cos(a)))
		local mavnuti = 0.15 + 0.85 * math.abs(math.sin(t * 9 + s.faze))
		for i, p in s.dily do
			local strana = if s.mista[i].X < 0 then -1 else 1
			table.insert(hybane, p)
			table.insert(kam, telo * CFrame.Angles(0, 0, strana * mavnuti) * s.mista[i])
		end
	end
end

local function hybatDilkem(d: Dilek, t: number, odPouziti: number)
	local vyska, sirka = 1, 1
	if d.zije == "plamen" then
		local vzplanuti = if odPouziti < 3 then 1.3 * math.min(odPouziti / 0.15, 1) * math.exp(-math.max(odPouziti - 0.4, 0) * 1.8) else 0
		vyska = (1 + 0.2 * math.sin(t * 9 + d.faze) + 0.1 * math.sin(t * 15.7 + d.faze * 2)) * (1 + vzplanuti)
		sirka = 1 + 0.08 * math.sin(t * 7 + d.faze) + vzplanuti * 0.25
	elseif d.zije == "voda" then
		vyska = 1 + 0.12 * math.sin(t * 5 + d.faze)
		sirka = 1 + 0.06 * math.sin(t * 8 + d.faze)
	end
	local v = d.velikost
	d.dil.Size = Vector3.new(v.X * sirka, v.Y * vyska, v.Z * sirka)
	table.insert(hybane, d.dil)
	table.insert(kam, d.cf * CFrame.new(0, v.Y * (vyska - 1) / 2, 0))
end

local function vZaberu(o: Ozdoba, kamera: Camera?): boolean
	if not kamera or Zaber.vidi(kamera, o.misto + STRED, POLOMER) then
		return true
	end
	-- Houpacka s hracem se houpe vzdycky, veze jeho postavu
	for _, s in o.skupiny do
		if s.sedadlo and s.sedadlo.Occupant then
			return true
		end
	end
	return false
end

local odTvaru, odSvitu = 0, 0

local function krok(dt: number)
	if #mince > 0 then
		hybatMince()
	end
	if #zive == 0 then
		return
	end
	local t = workspace:GetServerTimeNow()
	table.clear(hybane)
	table.clear(kam)
	odTvaru += dt
	odSvitu += dt
	local tvar, svit = odTvaru >= TVAR, odSvitu >= SVIT
	odTvaru = if tvar then 0 else odTvaru
	odSvitu = if svit then 0 else odSvitu
	local kamera = workspace.CurrentCamera
	for _, o in zive do
		if o.model.Parent == nil then
			continue
		end
		if svit then
			svitit(o)
		end
		if not vZaberu(o, kamera) then
			continue
		end
		local odPouziti = math.max(t - o.pouzito, 0)
		for _, s in o.skupiny do
			hybatSkupinou(s, t, dt, odPouziti)
		end
		if tvar then
			for _, d in o.dilky do
				hybatDilkem(d, t, odPouziti)
			end
		end
	end
	if #hybane > 0 then
		workspace:BulkMoveTo(hybane, kam, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- Ktere ozdoby se maji hybat: nejblizsi hraci, dokud staci rozpocet dilu
local function prehled()
	local postava = hrac.Character
	local kamera = workspace.CurrentCamera
	local odkud = if postava then postava:GetPivot().Position elseif kamera then kamera.CFrame.Position else nil
	local blizke: { { o: Ozdoba, dalka: number } } = {}
	for _, o in ozdoby do
		if not o.hotova then
			-- Model prave vyrusta nebo doseda (Controllers/Vystavba): dily jeste nejsou na svem miste
			if os.clock() - o.od < KLID or (o.model:GetAttribute("Efekt") ~= nil and o.model:GetAttribute("EfektHotov") ~= true) then
				continue
			end
			zapsat(o)
		end
		local dalka = if odkud then (o.misto - odkud).Magnitude else math.huge
		if dalka < DOSAH then
			table.insert(blizke, { o = o, dalka = dalka })
		elseif o.zive then
			zastavit(o)
		end
	end
	table.sort(blizke, function(a, b)
		return a.dalka < b.dalka
	end)
	table.clear(zive)
	local dilu = 0
	for _, b in blizke do
		local o = b.o
		dilu += o.pohyblivych
		if dilu <= NEJVIC then
			if not o.zive then
				o.zive = true
				for _, z in o.zdroje do
					z.Enabled = true
				end
			end
			table.insert(zive, o)
		elseif o.zive then
			zastavit(o)
		end
	end
	for _, o in ozdoby do
		if o.hotova then
			rozsvitit(o)
		end
	end
end

local function pribyla(d: Instance)
	if not d:IsA("Model") or ozdoby[d] or not d:IsDescendantOf(workspace) then
		return
	end
	local druh = d:GetAttribute("Druh")
	local o: Ozdoba = {
		model = d, druh = if typeof(druh) == "string" then druh else "", misto = d:GetPivot().Position, od = os.clock(),
		hotova = false, zive = false, skupiny = {}, dilky = {}, lampy = {}, ohne = {}, zdroje = {}, pohyblivych = 0,
		noc = 0, pouzito = cislo(d, "Pouzito", 0), spojeni = nil,
	}
	ozdoby[d] = o
	o.spojeni = d:GetAttributeChangedSignal("Pouzito"):Connect(function()
		pouzita(o)
	end)
end

local function zmizela(d: Instance)
	local o = ozdoby[d :: Model]
	if not o then
		return
	end
	ozdoby[d :: Model] = nil
	if o.spojeni then
		o.spojeni:Disconnect()
	end
	local i = table.find(zive, o)
	if i then
		table.remove(zive, i)
	end
end

function Dekorace.start()
	if not Config.PROTOTYP.OZDOBY then
		return
	end
	CollectionService:GetInstanceAddedSignal(DekoraceModel.STITEK):Connect(pribyla)
	CollectionService:GetInstanceRemovedSignal(DekoraceModel.STITEK):Connect(zmizela)
	for _, d in CollectionService:GetTagged(DekoraceModel.STITEK) do
		pribyla(d)
	end
	RunService.PreRender:Connect(krok)
	while true do
		task.wait(PREHLED)
		prehled()
	end
end

return Dekorace
