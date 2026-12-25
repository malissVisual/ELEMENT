--!strict
-- Zivot v pristavu (24. 12.): kachna a krab u stanku, kostlivec na vyhlidce, racci a snury svetel.
-- Prodavaci zdravi, fandi pri lovu, krci se, kdyz kapitan dupne, a raduji se z prvniho v cili.
-- Vecer se svetla rozsviti (DenNoc.noc) a pri lovu maji barvu vzacnosti jeho vejce.
-- Vsechno je jen u tohoto hrace a jen kdyz je v pristavu. Nic nekoliduje, nic se neprodava ani neposila.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Nabrezi = require(ReplicatedStorage.Shared.Nabrezi)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local DenNoc = require(script.Parent.DenNoc)
local Namornici = require(script.Parent.Parent.Namornici)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)

local Zivot = {}

local hrac = Players.LocalPlayer
local v, cf, rot, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local STRED = Molo.STRED
local TEXT = Texty.BLACKWAKE.folk
local BLIZKO = 110 -- studu od kamery: dal uz se nic nehybe
local RADOST = 7 -- sekund oslavy prvniho v cili
local BILA, SEDA, ORANZ = rgb(250, 250, 255), rgb(120, 134, 158), rgb(255, 148, 40)
local INK, ZARE, SKLO = rgb(28, 29, 53), rgb(255, 208, 110), rgb(238, 226, 196)

local model: Model? = nil
local oslava = 0

-- Postavy -------------------------------------------------------------------------------------------

type Postava = {
	telo: Namornici.Namornik,
	kde: CFrame,
	kdo: string,
	bublina: BillboardGui,
	text: TextLabel,
	mluviDo: number,
	dalsi: number,
	poradi: number,
	zdravil: boolean,
}

local function postavaNova(rodic: Instance, kdo: string, kde: CFrame, meritko: number, vyskaTextu: number): Postava
	local telo = Namornici.novy(kdo, meritko)
	telo.model.Name = "HarborFolk"
	telo.postavit(kde, 0, "klid")
	telo.model.Parent = rodic
	local kotva = Sceny.kotva(rodic, "Speech", kde.Position + v(0, vyskaTextu, 0))
	local bublina = Instance.new("BillboardGui")
	bublina.Name = "Line"
	bublina.Size = UDim2.fromOffset(260, 58) -- v bodech: ve studech pri rybareni zakryla pul obrazovky
	bublina.MaxDistance = 70
	bublina.Enabled = false
	bublina.Parent = kotva
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.FontFace = Styl.PISMO
	text.TextColor3 = Styl.BILA
	text.TextScaled = true
	text.Text = ""
	text.BorderSizePixel = 0
	Styl.podlozka(text)
	text.Parent = bublina
	local okraj = Instance.new("UIPadding")
	okraj.PaddingTop, okraj.PaddingBottom = UDim.new(0.18, 0), UDim.new(0.18, 0)
	okraj.PaddingLeft, okraj.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
	okraj.Parent = text
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(0.16, 0)
	roh.Parent = text
	return { telo = telo, kde = kde, kdo = kdo, bublina = bublina, text = text, mluviDo = 0, dalsi = 0, poradi = 0, zdravil = false }
end

-- Racci --------------------------------------------------------------------------------------------

-- Mista k sezeni: hradba, veze, strecha vyhlidky a bedny u stanku (mistni souradnice mola)
local BIDLA = {
	v(-15.2, 13.2, 24.7), v(19.8, 13.2, 24.7), v(-4.5, 5.3, 35.4), v(9, 5.3, 35.4),
	v(20, 15.8, -20), v(25.4, 15.8, -22.4), v(-17.6, 3.1, -28.2), v(-19.9, 2.2, -28.5),
}
-- Racek z 6 kostek, kouka k -Z, pocatek u nohou
local RACEK: { { any } } = {
	{ "Body", v(0, 0.75, 0), v(0.9, 0.8, 1.8), BILA },
	{ "Head", v(0, 1.4, -0.8), v(0.7, 0.7, 0.7), BILA },
	{ "Beak", v(0, 1.3, -1.35), v(0.3, 0.25, 0.5), ORANZ },
	{ "Tail", v(0, 0.85, 1.1), v(0.6, 0.25, 0.6), SEDA },
	{ "Wing", v(0, 0, 0), v(1.8, 0.2, 1), SEDA },
	{ "Wing", v(0, 0, 0), v(1.8, 0.2, 1), SEDA },
}

type Racek = { dily: { BasePart }, ramy: { CFrame }, bidlo: number, od: Vector3, kam: Vector3, start: number, doba: number, sediDo: number, smer: number }

local function racekNovy(rodic: Instance, bidlo: number, nahoda: Random): Racek
	local m = Instance.new("Model")
	m.Name = "Gull"
	local r: Racek = { dily = {}, ramy = {}, bidlo = bidlo, od = BIDLA[bidlo], kam = BIDLA[bidlo], start = 0, doba = 0, sediDo = os.clock() + nahoda:NextNumber(2, 12), smer = nahoda:NextNumber(0, 6) }
	for i, k in RACEK do
		local p = Studs.dil(m, k[1], STRED * cf(BIDLA[bidlo]), k[3], k[4])
		p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
		r.dily[i], r.ramy[i] = p, p.CFrame
	end
	m.Parent = rodic
	return r
end

local function racekPosunout(r: Racek, vsichni: { Racek }, ted: number, uHrace: Vector3, nahoda: Random, poradi: number)
	local leti = ted < r.start + r.doba
	if not leti and (ted >= r.sediDo or (STRED * BIDLA[r.bidlo] - uHrace).Magnitude < 8) then
		-- Odleti na jine volne bidlo. Kdyz k nemu nekdo prijde blizko, tak hned.
		local volna: { number } = {}
		for i in BIDLA do
			local obsazeno = false
			for _, x in vsichni do obsazeno = obsazeno or x.bidlo == i end
			if not obsazeno then table.insert(volna, i) end
		end
		if #volna > 0 then
			r.od = BIDLA[r.bidlo]
			r.bidlo = volna[nahoda:NextInteger(1, #volna)]
			r.kam = BIDLA[r.bidlo]
			r.start, r.doba = ted, 3.4 + (r.kam - r.od).Magnitude / 16
			r.sediDo = ted + r.doba + nahoda:NextNumber(8, 22)
			leti = true
		else
			r.sediDo = ted + 5
		end
	end
	local kde: CFrame, mavnuti: number, slozit: number
	if leti then
		-- Oblouk pres okraj mola, na konci zpomali
		local function bod(u: number): Vector3
			local w = u * u * (3 - 2 * u)
			local stred = r.od:Lerp(r.kam, w)
			local bok = v(r.kam.Z - r.od.Z, 0, r.od.X - r.kam.X)
			bok = if bok.Magnitude > 0.1 then bok.Unit else Vector3.xAxis
			local vlna = math.sin(math.pi * w)
			return stred + bok * (11 * vlna) + v(0, 9 * vlna, 0)
		end
		local u = (ted - r.start) / r.doba
		local a, b = bod(u), bod(math.min(1, u + 0.02))
		local kam = (b - a) * v(1, 0, 1)
		if kam.Magnitude > 0.01 then r.smer = math.atan2(-kam.X, -kam.Z) end
		kde = cf(a) * rot(0, r.smer, 0) * rot(math.clamp((b.Y - a.Y) * 0.6, -0.5, 0.5), 0, 0)
		mavnuti, slozit = 0.7 * math.sin(ted * 13 + poradi), 0
	else
		local kouka = math.sin(ted * 0.7 + poradi * 2)
		kde = cf(BIDLA[r.bidlo]) * rot(0, r.smer + 0.5 * math.floor(kouka * 1.5), 0)
		mavnuti, slozit = 0, 1
	end
	local svet = STRED * kde
	for i, k in RACEK do
		if i <= 4 then
			local kyv = if slozit == 1 and i ~= 1 and i < 4 then rot(0.12 * math.max(0, math.sin(ted * 2.3 + poradi)), 0, 0) else CFrame.identity
			r.ramy[i] = svet * kyv * cf(k[2])
		else
			local s = if i == 5 then -1 else 1
			r.ramy[i] = svet * cf(s * 0.45, 0.95, 0) * (if slozit == 1 then rot(0, 0, -s * 1.35) * cf(s * 0.35, 0, 0.3) * rot(0, s * 1.2, 0) else rot(0, 0, s * mavnuti) * cf(s * 0.9, 0, 0))
		end
	end
	workspace:BulkMoveTo(r.dily, r.ramy, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Svetla -------------------------------------------------------------------------------------------

-- Odkud kam visi snura a jak moc se prohyba. Stred mola a vystup z clunu nechavaji volne.
local SNURY = {
	{ v(-15.4, 11, 24.4), v(-21.9, 6.6, 11), 1.6 },
	{ v(-26.5, 6.6, 5.2), v(-23, 6.6, -15.7), 1 },
	{ v(-19.1, 6.6, -22), v(17.8, 14.4, -24.7), 2.6 },
	{ v(17.8, 14.4, -16.8), v(15.4, 11, 24.4), 2.4 },
}

type Zarovka = { dil: BasePart, svetlo: PointLight?, poradi: number }

local function snury(rodic: Instance): { Zarovka }
	local seznam: { Zarovka } = {}
	for _, s in SNURY do
		local a, b, pruves = s[1] :: Vector3, s[2] :: Vector3, s[3] :: number
		local POCET = math.floor((b - a).Magnitude / 3.6)
		local minuly = STRED * a
		for i = 1, POCET do
			local u = i / POCET
			local bod = STRED * (a:Lerp(b, u) - v(0, 4 * pruves * u * (1 - u), 0))
			local lano = Instance.new("Part")
			lano.Name = "LightRope"
			lano.Color = INK
			lano.Material = Enum.Material.SmoothPlastic
			lano.Size = v(0.14, 0.14, (bod - minuly).Magnitude)
			lano.CFrame = CFrame.lookAt(minuly:Lerp(bod, 0.5), bod)
			local dily = { lano }
			minuly = bod
			if i < POCET then
				local z = Instance.new("Part")
				z.Name = "Bulb"
				z.Shape = Enum.PartType.Ball
				z.Size = Vector3.one * 0.9
				z.Position = bod - v(0, 0.55, 0)
				z.Color = SKLO
				z.Material = Enum.Material.SmoothPlastic
				local svetlo: PointLight? = nil
				if i % 3 == 2 then
					local l = Instance.new("PointLight")
					l.Range, l.Brightness, l.Shadows, l.Enabled = 15, 0, false, false
					l.Parent = z
					svetlo = l
				end
				table.insert(dily, z)
				table.insert(seznam, { dil = z, svetlo = svetlo, poradi = #seznam + 1 })
			end
			for _, p in dily do
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
				p.Parent = rodic
			end
		end
	end
	return seznam
end

function Zivot.start()
	local pristav = workspace:WaitForChild("Harbor")
	local vyzdoba = pristav:WaitForChild("Decor")
	local nahoda = Random.new()

	local lucerny: { PointLight } = {}
	local lide: { Postava } = {}
	local racci: { Racek } = {}
	local zarovky: { Zarovka } = {}
	local function postavit(): Model
		local m = Instance.new("Model")
		m.Name = "HarborLife"
		-- Lucerny na kulech uz stoji, vecer jen zesili
		for _, d in vyzdoba:GetChildren() do
			local svetlo = if d.Name == "Lamp" then d:FindFirstChildOfClass("PointLight") else nil
			if svetlo then table.insert(lucerny, svetlo) end
		end
		for _, s in Nabrezi.STANKY do
			table.insert(lide, postavaNova(m, s.kdo, STRED * s.misto * cf(0, 0, 0.9), 0.95, 9.4))
		end
		local hlidka = Nabrezi.VYHLIDKA + v(-2.6, 0, 2.4)
		table.insert(lide, postavaNova(m, "kostlivec", STRED * CFrame.lookAt(hlidka, hlidka + v(1, 0, 0.7)), 0.95, 6.4))
		for i = 1, 5 do racci[i] = racekNovy(m, i, nahoda) end
		zarovky = snury(m)
		model = m
		return m
	end

	-- Prvni v cili: cely pristav slavi
	Sit.zprava("Blackwake").OnClientEvent:Connect(function(akce: string)
		local m = model
		if akce ~= "first" or not m or not m.Parent then return end
		oslava = os.clock() + RADOST
		for i, p in lide do
			p.dalsi = os.clock() + (i - 1) * 0.9
			UtokEfekt.jiskry(p.kde.Position + v(0, 6, 0), if i % 2 == 0 then rgb(255, 122, 204) else ZARE, 18, 0.5, 20, 24)
		end
	end)

	local function rekni(p: Postava, ted: number, seznam: { string })
		p.poradi = p.poradi % #seznam + 1
		p.text.Text = seznam[p.poradi]
		p.mluviDo = ted + 3.2
		p.dalsi = ted + nahoda:NextNumber(9, 14)
	end

	local function rozsvitit(lov: Lov.State, ted: number)
		local noc = DenNoc.noc()
		local slavnost = lov.phase ~= "closed"
		local c = Course.find(lov.id)
		local barva = if slavnost and c then Krizeni.popis(c.egg).barva else ZARE
		local svit = slavnost or noc > 0.35
		for _, z in zarovky do
			-- Pri lovu svetla po snure bezi, jinak sviti klidne
			local jas = if slavnost then (if (z.poradi + math.floor(ted * 2)) % 3 == 0 then 0.25 else 1) else 1
			z.dil.Material = if svit then Enum.Material.Neon else Enum.Material.SmoothPlastic
			z.dil.Color = if svit then (if slavnost and z.poradi % 2 == 0 then ZARE else barva):Lerp(INK, 0.55 * (1 - jas)) else SKLO
			local l = z.svetlo
			if l then
				l.Enabled = noc > 0.15
				l.Color = z.dil.Color
				l.Brightness = 0.5 * noc
			end
		end
		for _, l in lucerny do
			l.Range, l.Brightness = 14 + 8 * noc, 0.9 + 0.1 * noc
		end
	end

	local dalsiSvetla = 0
	RunService.PreRender:Connect(function()
		local kamera = workspace.CurrentCamera
		local m = model
		if hrac:GetAttribute("VPristavu") ~= true or not kamera then
			if m and m.Parent then m.Parent = nil end
			return
		end
		local zivy = m or postavit()
		if not zivy.Parent then zivy.Parent = workspace end
		local ted = os.clock()
		local lov = Lov.state(workspace:GetServerTimeNow())
		if ted >= dalsiSvetla then
			dalsiSvetla = ted + 0.5
			rozsvitit(lov, ted)
		end
		if (kamera.CFrame.Position - STRED.Position).Magnitude > BLIZKO then return end

		local telo = hrac.Character
		local uHrace = if telo then telo:GetPivot().Position else kamera.CFrame.Position
		local u = Lov.show(workspace:GetServerTimeNow()).u
		local boji = Lov.PIRATE and u >= Lov.SLAM - 0.2 and u < Lov.SLAM + 2.4
		for i, p in lide do
			local blizko = (p.kde.Position - uHrace).Magnitude < 17
			if ted < oslava then
				if ted >= p.dalsi then rekni(p, ted, TEXT.cheer) end
			elseif blizko and ted >= p.dalsi then
				rekni(p, ted, if lov.phase == "open" and p.kdo ~= "krab" then TEXT.hunt else TEXT[p.kdo])
			end
			if blizko and not p.zdravil then
				p.zdravil = true
				p.mluviDo = math.max(p.mluviDo, ted + 1.6)
				if p.text.Text == "" then rekni(p, ted, TEXT[p.kdo]) end
			elseif not blizko and ted > p.mluviDo + 4 then
				p.zdravil = false
			end
			local mluvi = ted < p.mluviDo and hrac:GetAttribute("Rybari") == nil -- pri rybareni by lezela pres prut
			if p.bublina.Enabled ~= mluvi then p.bublina.Enabled = mluvi end
			local nalada = if boji then "strach" elseif ted < oslava then "radost" elseif blizko and mluvi then "mava"
				elseif p.kdo == "kostlivec" and lov.phase == "open" then "mava" elseif p.kdo == "krab" and (ted + i * 5) % 14 < 5 then "maka" else "klid"
			p.telo.postavit(p.kde, ted % 10000 + i * 1.7, nalada)
		end
		for i, r in racci do racekPosunout(r, racci, ted, uHrace, nahoda, i) end
	end)
end

return Zivot
