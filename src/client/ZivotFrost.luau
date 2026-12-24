--!strict
-- Zivot na Frostu (24. 12.). Ostrov stavi server (Shared.Krajina, Shared.Dominanty), tady ozije:
--   tucnaci   rodina ctyr chodi po plazi vedle ledoveho oblouku. Hrace pozdravi, skoci, kdyz skoci on,
--             a kdyz prijde moc blizko, odklouzou po brise,
--   snehulak  mava a smeka klobouk,
--   krystaly  cinknou a zasviti, kdyz hrac projde kolem. Pet ruznych za sebou rozezni cely ostrov
--             a tucnaci tanci. Je to jen hracka: nic se nepocita ani neuklada.
--   zaveje    prasi pod nohama.
-- Vodi ho Controllers/OstrovyZivot, jen na nejblizsim ostrove. zrusit() vrati dily tak, jak je postavil server.
local Sceny = require(script.Parent.Sceny)
local UtokEfekt = require(script.Parent.UtokEfekt)
local ZivotBlossom = require(script.Parent.ZivotBlossom)
local Zviratka = require(script.Parent.Zviratka)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local ZivotFrost = {}

local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local VODOROVNE = v(1, 0, 1)
local SNIH, KRYSTAL = rgb(246, 254, 255), rgb(126, 234, 255)
local TONY = { 1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2 }

-- Tucnaci: kruh plaze, uhel od osy +Z. Mezi iglu (Dominanty) a ledovym obloukem u mostu.
local PLAZ_R, PLAZ_Y = 65.6, -1
local UHEL_OD, UHEL_DO = 2.52, 2.76
local ROZESTUP = 3.5 / PLAZ_R
local VIDI, UTIKA = 24, 5.5
local TVRDE = 12 -- sekund na pet ruznych krystalu
local RODINA = {
	{ meritko = 0.85, telo = rgb(44, 58, 92), sala = rgb(232, 72, 72), bok = 0 },
	{ meritko = 0.5, telo = rgb(142, 154, 176), sala = rgb(255, 204, 96), bok = -0.9 },
	{ meritko = 0.46, telo = rgb(156, 166, 186), sala = rgb(126, 214, 150), bok = 0.8 },
	{ meritko = 0.78, telo = rgb(38, 50, 82), sala = rgb(96, 170, 240), bok = 0 },
}

type Tucnak = { tvor: Zviratka.Zviratko, u: number, bok: number, uhel: number, skokOd: number }
type Krystal = { dil: BasePart, cf: CFrame, barva: Color3, pata: Vector3, ton: number, od: number, blizko: boolean, hybe: boolean }
type Kus = { dil: BasePart, cf: CFrame }

local function kUhlu(ma: number, chce: number, krok: number): number
	local rozdil = (chce - ma + math.pi) % (2 * math.pi) - math.pi
	return ma + math.clamp(rozdil, -krok, krok)
end

function ZivotFrost.nova(model: Model, stred: CFrame): ZivotBlossom.Zivot
	local slozka = Instance.new("Folder")
	slozka.Name = "FrostLife"
	slozka.Parent = workspace

	local krystaly: { Krystal } = {}
	local zaveje: { { dil: BasePart, dalsi: number } } = {}
	local ruce: { Kus }, klobouk: { Kus } = {}, {}
	local telo: BasePart? = nil
	for _, d in model:GetChildren() do
		if not d:IsA("BasePart") then
			continue
		end
		if d.Name == "IceCrystal" or d.Name == "Accent" then
			local poradi = #krystaly
			table.insert(krystaly, {
				dil = d, cf = d.CFrame, barva = d.Color, pata = d.CFrame * v(0, -d.Size.Y / 2, 0),
				ton = TONY[poradi % #TONY + 1], od = -10, blizko = false, hybe = false,
			})
		elseif d.Name == "SnowDrift" then
			table.insert(zaveje, { dil = d, dalsi = 0 })
		elseif d.Name == "SnowmanArm" then
			table.insert(ruce, { dil = d, cf = d.CFrame })
		elseif d.Name == "SnowmanHat" then
			table.insert(klobouk, { dil = d, cf = d.CFrame })
		elseif d.Name == "Snowman" and (not telo or d.Position.Y < telo.Position.Y) then
			telo = d
		end
	end
	table.sort(klobouk, function(a: Kus, b: Kus): boolean
		return a.cf.Position.Y < b.cf.Position.Y
	end)

	local tucnaci: { Tucnak } = {}
	for i, r in RODINA do
		local tvor = Zviratka.nove("tucnak", r.meritko, { telo = r.telo, sala = r.sala })
		tvor.model.Name = "Penguin"
		tvor.model.Parent = slozka
		table.insert(tucnaci, { tvor = tvor, u = UHEL_OD + (i - 2.5) * ROZESTUP, bok = r.bok, uhel = 0, skokOd = -10 })
	end
	local rodina = { u = UHEL_OD, smer = 1, stojiDo = 0, mavaDo = 0, vitan = false, klouzeDo = 0, tanciDo = 0 }
	local skakal = false
	local mavani, smekOd = 0, -10
	local stoji = false -- snehulak je v klidu, dily uz lezi na svem miste
	local rada: { [Krystal]: number } = {} -- krystal -> kdy naposled cinkl

	local function misto(u: number, bok: number): Vector3
		return stred * v(math.sin(u) * (PLAZ_R + bok), PLAZ_Y, math.cos(u) * (PLAZ_R + bok))
	end

	local function pohnoutTucnaky(dt: number, ted: number, hrac: Vector3?, skace: boolean)
		local r = rodina
		local nejbliz = math.huge
		local uHrace = 0
		if hrac then
			for _, t in tucnaci do
				nejbliz = math.min(nejbliz, ((misto(t.u, t.bok) - hrac) * VODOROVNE).Magnitude)
			end
			local m = stred:PointToObjectSpace(hrac)
			uHrace = math.atan2(m.X, m.Z)
		end
		local tanci = ted < r.tanciDo
		if nejbliz < UTIKA and not tanci and ted >= r.klouzeDo then
			-- Odklouzou od hrace; v rohu plaze ho podklouznou na druhou stranu
			r.smer = if r.u > uHrace then 1 else -1
			if (r.smer > 0 and r.u > UHEL_DO - 0.05) or (r.smer < 0 and r.u < UHEL_OD + 0.05) then
				r.smer = -r.smer
			end
			r.klouzeDo = ted + 1
			Sceny.castice("PenguinSlide", misto(r.u, 0) + v(0, 0.4, 0), {
				barva = SNIH, pocet = 22, velikost = 0.6, rychlost = NumberRange.new(4, 9), zivot = NumberRange.new(0.4, 0.8), rozptyl = 65, tiha = 14,
			})
		end
		local klouze = ted < r.klouzeDo
		local vidi = nejbliz < VIDI
		if vidi and not r.vitan and not klouze then
			r.vitan = true
			r.mavaDo = ted + 2.8
		elseif nejbliz > VIDI + 14 then
			r.vitan = false
		end
		if skace and not skakal and vidi then
			for i, t in tucnaci do
				t.skokOd = ted + 0.1 * i
			end
		end
		skakal = skace
		local jde = klouze or (not vidi and not tanci and ted >= r.stojiDo)
		if jde then
			r.u += r.smer * (if klouze then 13 else 2.1) / PLAZ_R * dt
			if r.u > UHEL_DO or r.u < UHEL_OD then
				r.u = math.clamp(r.u, UHEL_OD, UHEL_DO)
				r.smer = -r.smer
				if not klouze then
					r.stojiDo = ted + 4 -- na konci se rozhlednou po mori
				end
			end
		end
		for i, t in tucnaci do
			t.u = r.u + (i - 2.5) * ROZESTUP
			local kde = misto(t.u, t.bok)
			local po = (misto(t.u + r.smer * 0.02, t.bok) - kde) * VODOROVNE
			local kam = po
			if not jde then
				kam = if vidi and hrac then (hrac - kde) * VODOROVNE else (kde - stred.Position) * VODOROVNE
			end
			if kam.Magnitude > 0.05 then
				t.uhel = kUhlu(t.uhel, math.atan2(-kam.X, -kam.Z), (if klouze then 16 else 5) * dt)
			end
			local skok = (ted - t.skokOd) / 0.55
			local nalada = if klouze then "klouze" elseif tanci then "radost" elseif jde then "chuze" elseif ted < r.mavaDo then "mava" else "klid"
			if skok > 0 and skok < 1 and not klouze then
				nalada = "skok"
				kde += v(0, 2.2 * math.sin(math.pi * skok), 0)
			end
			t.tvor.postavit(cf(kde) * rot(0, t.uhel, 0), ted + i * 0.23, nalada)
		end
	end

	local function snehulak(dt: number, ted: number, hrac: Vector3?)
		local t = telo
		if not t then
			return
		end
		local blizko = hrac ~= nil and (hrac - t.Position).Magnitude < 16
		if blizko and mavani < 0.05 then
			smekOd = ted + 0.5
		elseif blizko and ted - smekOd > 6 then
			smekOd = ted
		end
		mavani += ((if blizko then 1 else 0) - mavani) * math.min(1, dt * 6)
		local klid = not blizko and mavani < 0.002 and ted - smekOd > 1.3
		if klid then
			if stoji then
				return
			end
			mavani = 0
		end
		stoji = klid
		for _, r in ruce do
			local delka = r.dil.Size.X / 2
			local strana = if t.CFrame:PointToObjectSpace(r.cf.Position).X > 0 then 1 else -1
			local zdvih = if strana > 0 then mavani * (0.95 + 0.5 * math.sin(ted * 9)) else 0.2 * mavani
			r.dil.CFrame = r.cf * cf(-strana * delka, 0, 0) * rot(0, 0, strana * zdvih) * cf(strana * delka, 0, 0)
		end
		local krempa = klobouk[1]
		if krempa then
			local u = math.clamp((ted - smekOd) / 1.3, 0, 1)
			local zdvih = math.sin(math.pi * u)
			local pata = krempa.cf * cf(0, -krempa.dil.Size.Y / 2, 0)
			local novy = pata * cf(0, 0.9 * zdvih, -0.3 * zdvih) * rot(-0.5 * zdvih, 0, 0)
			for _, k in klobouk do
				k.dil.CFrame = novy * pata:ToObjectSpace(k.cf)
			end
		end
	end

	local function zacinkat(k: Krystal, ted: number)
		k.od = ted
		Zvuky.hrat("plod", 1.05 * k.ton)
		UtokEfekt.jiskry(k.cf.Position, KRYSTAL, 12, 0.35, 7, 4)
		rada[k] = ted
		local ruznych = 0
		for j, kdy in rada do
			if ted - kdy < TVRDE then
				ruznych += 1
			else
				rada[j] = nil
			end
		end
		if ruznych < 5 then
			return
		end
		-- Pet za sebou: rozsviti se vsechny, od nejblizsiho k nejvzdalenejsimu, a tucnaci tanci
		table.clear(rada)
		rodina.tanciDo = ted + 5
		Zvuky.hrat("vzacnaSklizen")
		Sceny.sloup(slozka, k.pata, 5, 34, KRYSTAL, 1.4)
		UtokEfekt.vlna(k.pata + v(0, 0.3, 0), KRYSTAL, 14)
		for _, d in krystaly do
			d.od = ted + math.min(2.5, (d.pata - k.pata).Magnitude / 45)
		end
	end

	local function krok(dt: number, ted: number, hrac: Vector3?, skace: boolean)
		pohnoutTucnaky(dt, ted, hrac, skace)
		snehulak(dt, ted, hrac)
		for _, k in krystaly do
			if hrac then
				local dal = ((hrac - k.pata) * VODOROVNE).Magnitude
				local vyska = hrac.Y - k.pata.Y
				if not k.blizko and dal < 3.8 and vyska > -1 and vyska < 10 then
					k.blizko = true
					zacinkat(k, ted)
				elseif dal > 5.5 then
					k.blizko = false
				end
			end
			local t = ted - k.od
			if t >= 0 and t < 1.1 then
				k.hybe = true
				local u = 1 - t / 1.1
				local pata = k.cf * cf(0, -k.dil.Size.Y / 2, 0)
				k.dil.CFrame = pata * rot(0.1 * u * math.sin(t * 26), 0, 0.1 * u * math.cos(t * 22)) * cf(0, k.dil.Size.Y / 2, 0)
				k.dil.Color = k.barva:Lerp(SNIH, u)
			elseif k.hybe then
				k.hybe = false
				k.dil.CFrame, k.dil.Color = k.cf, k.barva
			end
		end
		if hrac then
			for _, z in zaveje do
				local m = z.dil.CFrame:PointToObjectSpace(hrac)
				if ted >= z.dalsi and math.abs(m.X) < z.dil.Size.X / 2 + 0.6 and math.abs(m.Z) < z.dil.Size.Z / 2 + 0.6 and math.abs(m.Y) < 5 then
					z.dalsi = ted + 2.5
					Sceny.castice("SnowPuff", v(hrac.X, z.dil.Position.Y + z.dil.Size.Y / 2, hrac.Z), {
						barva = SNIH, pocet = 18, velikost = 0.7, rychlost = NumberRange.new(4, 8), zivot = NumberRange.new(0.5, 0.9), rozptyl = 60, tiha = 16,
					})
				end
			end
		end
	end

	local function zrusit()
		slozka:Destroy()
		for _, k in krystaly do
			k.dil.CFrame, k.dil.Color = k.cf, k.barva
		end
		for _, seznam in { ruce, klobouk } do
			for _, r in seznam do
				r.dil.CFrame = r.cf
			end
		end
	end
	return { krok = krok, zrusit = zrusit }
end

return ZivotFrost
