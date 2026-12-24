--!strict
-- Zivot na Blossomu (24. 12.). Ostrov stavi server (Shared.Krajina, Shared.Dominanty), tady ozije:
--   vazky     tri lataji nad travou; kdyz hrac chvili stoji, jedna se mu usadi nad hlavou,
--   lampiony  houpou se ve vetru; pod kterym hrac projde, ten zacinka a rozhoupe se,
--   listky    krouzi kolem obri tresne a hromadky na zemi se pod nohama rozleti (za 20 s narostou),
--   vecer     z more kolem tresne stoupaji papirove lampiony.
-- Vodi ho Controllers/OstrovyZivot, jen na nejblizsim ostrove. zrusit() vrati dily tak, jak je postavil server.
local Sceny = require(script.Parent.Sceny)
local Zaber = require(script.Parent.Zaber)
local Zviratka = require(script.Parent.Zviratka)
local DenNoc = require(script.Parent.Controllers.DenNoc)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local ZivotBlossom = {}

export type Zivot = {
	krok: (dt: number, ted: number, hrac: Vector3?, skace: boolean) -> (),
	zrusit: () -> (),
}

local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local VODOROVNE = v(1, 0, 1)
local RUZOVA, KVET, ZLATA = rgb(255, 176, 203), rgb(255, 228, 236), rgb(255, 215, 136)
local LAMPIONY = { Lamp = true, Lantern = true, OldLantern = true, ToriiLantern = true }
local TRESEN = v(0, 0, 80) -- stred obri tresne (Dominanty.obriTresen), Y nad travou
local TONY = { 1, 9 / 8, 5 / 4, 3 / 2, 5 / 3 }
local NOVY_KUPKA = 20 -- sekund, nez hromadka listku zase naroste
local PALETY = {
	{ telo = rgb(64, 170, 220), sala = rgb(110, 214, 240), kridlo = rgb(222, 246, 255) },
	{ telo = rgb(226, 84, 120), sala = rgb(255, 150, 170), kridlo = rgb(255, 236, 244) },
	{ telo = rgb(120, 176, 74), sala = rgb(190, 224, 110), kridlo = rgb(244, 255, 226) },
}

type Lampion = { dily: { BasePart }, cf: { CFrame }, odZavesu: { CFrame }, zaves: CFrame, faze: number, ton: number, sila: number, blizko: boolean }
type Kupka = { dil: BasePart, velikost: Vector3, cf: CFrame, pryc: number? }
type Vazka = { tvor: Zviratka.Zviratko, kde: Vector3, cil: Vector3, uhel: number, dalsi: number }
type Papirovy = { dil: BasePart, od: Vector3, start: number, faze: number }

function ZivotBlossom.nova(model: Model, stred: CFrame): Zivot
	local nahoda = Random.new()
	local slozka = Instance.new("Folder")
	slozka.Name = "BlossomLife"
	slozka.Parent = workspace

	-- Lampion a jeho provazek se houpou spolu kolem horniho konce provazku
	local lampiony: { Lampion } = {}
	local kupky: { Kupka } = {}
	local provazky: { BasePart } = {}
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d.Name == "LanternString" then
			table.insert(provazky, d)
		end
	end
	for _, d in model:GetChildren() do
		if not d:IsA("BasePart") then
			continue
		end
		if d.Name == "Petals" then
			table.insert(kupky, { dil = d, velikost = d.Size, cf = d.CFrame, pryc = nil })
		elseif LAMPIONY[d.Name] then
			for _, p in provazky do
				-- Lampy u cesty provazek nemaji, ty zustavaji stat
				if ((p.Position - d.Position) * VODOROVNE).Magnitude < 0.4 and p.Position.Y > d.Position.Y and p.Position.Y - d.Position.Y < 14 then
					local zaves = p.CFrame * cf(0, p.Size.Y / 2, 0)
					table.insert(lampiony, {
						dily = { d, p }, cf = { d.CFrame, p.CFrame },
						odZavesu = { zaves:ToObjectSpace(d.CFrame), zaves:ToObjectSpace(p.CFrame) },
						zaves = zaves,
						faze = d.Position.X * 0.7 + d.Position.Z * 0.3,
						ton = TONY[#lampiony % #TONY + 1], sila = 0, blizko = false,
					})
					break
				end
			end
		end
	end

	-- Dva zdroje listku krouzi proti sobe kolem koruny
	local viry: { Part } = {}
	for _ = 1, 2 do
		local kotva = Sceny.kotva(slozka, "PetalWhirl", (stred * cf(TRESEN)).Position)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(RUZOVA, KVET)
		e.Size = NumberSequence.new(0.95)
		e.Squash = NumberSequence.new(0.45)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(4, 6)
		e.Rate = 8
		e.Speed = NumberRange.new(0.6, 1.6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = v(0, -0.7, 0)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-90, 90)
		e.LightInfluence = 0.8
		e.Parent = kotva
		table.insert(viry, kotva)
	end

	local vazky: { Vazka } = {}
	for i, paleta in PALETY do
		local tvor = Zviratka.nove("vazka", 0.75, paleta)
		tvor.model.Name = "Dragonfly"
		local a = i * 2.1
		local kde = (stred * cf(math.cos(a) * 9, 3.4, -44 + math.sin(a) * 9)).Position
		tvor.postavit(cf(kde), 0, "leti")
		tvor.model.Parent = slozka
		table.insert(vazky, { tvor = tvor, kde = kde, cil = kde, uhel = 0, dalsi = 0 })
	end

	-- Pole pro BulkMoveTo, plni se kazdy snimek znovu
	local hybane: { BasePart }, polohy: { CFrame } = {}, {}
	local papirove: { Papirovy } = {}
	local dalsiPapirovy = 0
	local minule: Vector3? = nil
	local stojiOd = os.clock()

	local function vazka(z: Vazka, i: number, dt: number, ted: number, hrac: Vector3?)
		local usazena = i == 1 and hrac ~= nil and ted - stojiOd > 2.5
		if usazena and hrac then
			z.cil = hrac + v(0, 3.2 + 0.12 * math.sin(ted * 2), 0)
			z.dalsi = ted + 1
		else
			local plasi = hrac ~= nil and (hrac - z.kde).Magnitude < 3.6 and (hrac - z.cil).Magnitude < 5
			if ted >= z.dalsi or plasi then
				-- Vazka leta trhane: prudce popoleti a chvili visi. Drzi se v dohledu hrace a nad ostrovem.
				z.dalsi = ted + nahoda:NextNumber(0.9, 2.4)
				local okolo = if hrac and (hrac - z.kde).Magnitude > 22 then hrac else z.kde
				local a = nahoda:NextNumber(0, 2 * math.pi)
				local dal = nahoda:NextNumber(5, 10)
				local m = stred:PointToObjectSpace(okolo + v(math.cos(a) * dal, 0, math.sin(a) * dal))
				local r = math.sqrt(m.X * m.X + m.Z * m.Z)
				local u = if r > 58 then 58 / r else 1
				z.cil = stred * v(m.X * u, nahoda:NextNumber(2.4, 5.5), m.Z * u)
			end
		end
		local posun = (z.cil - z.kde) * (1 - math.exp(-3.4 * dt))
		if posun.Magnitude > 24 * dt then
			posun = posun.Unit * 24 * dt
		end
		z.kde += posun
		local vodorovne = posun * VODOROVNE
		if vodorovne.Magnitude > 1.5 * dt then
			local rozdil = (math.atan2(-vodorovne.X, -vodorovne.Z) - z.uhel + math.pi) % (2 * math.pi) - math.pi
			z.uhel += rozdil * math.min(1, dt * 12)
		end
		z.tvor.postavit(cf(z.kde + v(0, 0.1 * math.sin(ted * 5 + i), 0)) * rot(0, z.uhel, 0), ted + i, "leti")
	end

	local function krok(dt: number, ted: number, hrac: Vector3?, _skace: boolean)
		local posledni = minule
		if not hrac or not posledni or (hrac - posledni).Magnitude > 1.5 * dt then
			stojiOd = ted
		end
		minule = hrac
		for i, z in vazky do
			vazka(z, i, dt, ted, hrac)
		end

		local kamera = workspace.CurrentCamera
		table.clear(hybane)
		table.clear(polohy)
		for _, l in lampiony do
			local dole = l.cf[1].Position
			if hrac then
				local dal = ((hrac - dole) * VODOROVNE).Magnitude
				if not l.blizko and dal < 3.8 and math.abs(hrac.Y - dole.Y) < 11 then
					l.blizko = true
					l.sila = 1
					Zvuky.hrat("plod", 1.1 * l.ton)
					Sceny.castice("LanternGlow", dole, {
						barva = ZLATA, barva2 = KVET, pocet = 14, velikost = 0.4, rychlost = NumberRange.new(2, 5),
						zivot = NumberRange.new(0.7, 1.3), rozptyl = 180, tiha = -1,
					})
				elseif dal > 7 then
					l.blizko = false
				end
			end
			l.sila *= math.exp(-0.7 * dt)
			if kamera and not Zaber.vidi(kamera, dole, 9) then
				continue
			end
			local a = 0.05 * math.sin(ted * 1.3 + l.faze) + 0.38 * l.sila * math.sin(ted * 5.2)
			local houpani = l.zaves * rot(a, 0, 0.7 * a)
			for i, dil in l.dily do
				table.insert(hybane, dil)
				table.insert(polohy, houpani * l.odZavesu[i])
			end
		end
		if #hybane > 0 then
			workspace:BulkMoveTo(hybane, polohy, Enum.BulkMoveMode.FireCFrameChanged)
		end

		for _, k in kupky do
			local pryc = k.pryc
			if pryc then
				local u = (ted - pryc - NOVY_KUPKA) / 2
				if u >= 1 then
					k.pryc = nil
				end
				if u > 0 then -- do te doby je schovana
					local s = math.clamp(u, 0.02, 1)
					k.dil.Size = v(k.velikost.X * s, k.velikost.Y, k.velikost.Z * s)
					k.dil.LocalTransparencyModifier = 0
				end
			elseif hrac then
				local m = k.cf:PointToObjectSpace(hrac)
				if math.abs(m.X) < k.velikost.X / 2 + 0.9 and math.abs(m.Z) < k.velikost.Z / 2 + 0.9 and m.Y > 0 and m.Y < 4.5 then
					k.pryc = ted
					k.dil.LocalTransparencyModifier = 1
					Zvuky.hrat("plod", 0.7)
					Sceny.castice("PetalBurst", k.cf.Position + v(0, 0.4, 0), {
						barva = RUZOVA, barva2 = KVET, pocet = 34, velikost = 0.55, rychlost = NumberRange.new(5, 12),
						zivot = NumberRange.new(1.2, 2.2), rozptyl = 60, tiha = 6,
					})
				end
			end
		end

		for i, kotva in viry do
			local a = ted * 0.32 * (if i == 1 then 1 else -1) + i * math.pi
			kotva.CFrame = stred * cf(TRESEN + v(math.cos(a) * 25, 24 + 7 * math.sin(ted * 0.4 + i * 2), math.sin(a) * 20))
		end

		if DenNoc.noc() > 0.5 and ted >= dalsiPapirovy and #papirove < 7 then
			dalsiPapirovy = ted + nahoda:NextNumber(2, 4)
			local strana = if nahoda:NextNumber() < 0.5 then -1 else 1
			local od = (stred * cf(strana * nahoda:NextNumber(20, 46), -1, nahoda:NextNumber(66, 100))).Position
			local dil = Sceny.kotva(slozka, "PaperLantern", od)
			dil.Material = Enum.Material.Neon
			dil.Color = if nahoda:NextNumber() < 0.6 then ZLATA else RUZOVA
			dil.CastShadow = false
			dil.Size = v(1.7, 2.2, 1.7)
			table.insert(papirove, { dil = dil, od = od, start = ted, faze = nahoda:NextNumber(0, 6) })
		end
		for i = #papirove, 1, -1 do
			local p = papirove[i]
			local t = ted - p.start
			if t > 22 then
				p.dil:Destroy()
				table.remove(papirove, i)
				continue
			end
			p.dil.Transparency = math.max(1 - t / 2, (t - 17) / 5, 0.12)
			p.dil.CFrame = cf(p.od + v(1.6 * math.sin(t * 0.5 + p.faze), 2.6 * t, 1.6 * math.cos(t * 0.4 + p.faze))) * rot(0.06 * math.sin(t), p.faze + t * 0.2, 0)
		end
	end

	local function zrusit()
		slozka:Destroy()
		for _, l in lampiony do
			for i, dil in l.dily do
				dil.CFrame = l.cf[i]
			end
		end
		for _, k in kupky do
			k.dil.Size = k.velikost
			k.dil.LocalTransparencyModifier = 0
		end
	end
	return { krok = krok, zrusit = zrusit }
end

return ZivotBlossom
