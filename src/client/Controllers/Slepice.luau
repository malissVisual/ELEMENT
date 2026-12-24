--!strict
-- Slepice a kohout na dvorku s prvnim vejcem (zadani autora 24. 12.: "budou ho hlidat slepice a kohout, kterym musis
-- utect"). Zobou kolem hromadek. Jakmile hrac vejce vykope, kohout zakokrha a cele hejno ho honi. Ve dvore u veze
-- (Shared.Dvur) je hrac v bezpeci a hejno zustane za vchodem. Tri klovnuti = slepice si vejce vezmou zpatky (zprava
-- Slepice), po kazdem neuspechu jsou o neco pomalejsi. Jen na klientovi majitele, nic nekoliduje.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Dvur = require(ReplicatedStorage.Shared.Dvur)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local Zvuky = require(script.Parent.Zvuky)

local Slepice = {}

local rgb = Color3.fromRGB
local VODOROVNE = Vector3.new(1, 0, 1)
local KLOVNUTI = 3 -- kolik klovnuti hrac vydrzi
local PAUZA = 1.7 -- sekund mezi klovnutimi cele smecky
local ROZHLEDNOUT = 2 -- kohout zakokrha a hrac cte, co se stane; teprve potom se bezi
local RYCHLOST = 13.4 -- hrac bezi 16
local VYPAD = 19 -- kohout obcas vyrazi
local DOSAH = 3.1
local ZTRATA = 75 -- studu od dvorku, dal hejno hrace nehoni

type Ptak = {
	model: Model,
	kridla: { { dil: BasePart, posun: CFrame, strana: number } },
	kohout: boolean,
	kde: Vector3, -- mistni souradnice Farmlandu
	smer: number,
	cil: Vector3,
	cekat: number,
	faze: number,
	rychlost: number,
}

local hrac = Players.LocalPlayer
local slozka: Folder? = nil
local cedule: BillboardGui? = nil
local ptaci: { Ptak } = {}
local povrch = CFrame.identity
local startHotov: boolean? = nil
local pokus = 0
local honi: { od: number, klovnuti: number, dalsi: number, vypad: number }? = nil
local bezpecne = false
local vraceno: number? = nil -- kdy hejno vejce vzalo; z rukou zmizi az s odpovedi serveru
local nahoda = Random.new()

local function ptak(kohout: boolean, barva: Color3): (Model, { { dil: BasePart, posun: CFrame, strana: number } })
	local m = Instance.new("Model")
	m.Name = if kohout then "Rooster" else "Hen"
	m.WorldPivot = CFrame.identity
	local kridla = {}
	local function d(jmeno: string, x: number, y: number, z: number, sx: number, sy: number, sz: number, b: Color3): Part
		local p = Studs.dil(m, jmeno, CFrame.new(x, y, z), Vector3.new(sx, sy, sz), b)
		p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		return p
	end
	local tmava = barva:Lerp(Color3.new(0, 0, 0), 0.18)
	local cervena, zluta = rgb(224, 52, 48), rgb(255, 176, 48)
	for _, s in { -1, 1 } do
		d("Leg", s * 0.4, 0.35, 0.1, 0.22, 0.7, 0.22, zluta)
		d("Foot", s * 0.4, 0.08, -0.12, 0.5, 0.16, 0.6, zluta)
	end
	d("Body", 0, 1.3, 0.1, 1.7, 1.3, 2, barva)
	d("Chest", 0, 1.35, -0.85, 1.4, 1, 0.5, barva:Lerp(Color3.new(1, 1, 1), 0.25))
	d("Tail", 0, 2, 1.2, 1, 0.9, 0.5, tmava)
	d("Neck", 0, 2.2, -0.75, 0.9, 0.9, 0.8, barva)
	d("Head", 0, 2.85, -0.85, 1.1, 0.9, 1, barva)
	d("Beak", 0, 2.75, -1.5, 0.45, 0.35, 0.5, zluta)
	d("Wattle", 0, 2.35, -1.4, 0.3, 0.45, 0.2, cervena)
	for _, s in { -1, 1 } do
		d("Eye", s * 0.5, 2.95, -1.1, 0.16, 0.3, 0.3, rgb(24, 24, 32))
		local k = d("Wing", s * 0.95, 1.45, 0.15, 0.3, 0.9, 1.4, tmava)
		table.insert(kridla, { dil = k, posun = CFrame.new(s * 0.85, 1.85, 0.15), strana = s })
	end
	if kohout then
		for i, b in { rgb(30, 120, 96), rgb(24, 80, 130), rgb(196, 60, 40) } do
			d("TailFeather", (i - 2) * 0.4, 2.7 + (i % 2) * 0.4, 1.5 + i * 0.12, 0.35, 1.7, 0.6, b)
		end
		d("Comb", 0, 3.6, -0.85, 0.35, 0.7, 1, cervena)
		d("Comb", 0, 4, -0.6, 0.35, 0.4, 0.35, cervena)
		-- Nastvane oboci
		for _, s in { -1, 1 } do
			local o = d("Brow", s * 0.52, 3.2, -1.15, 0.2, 0.18, 0.6, rgb(24, 24, 32))
			o.CFrame *= CFrame.Angles(0.5, 0, 0)
		end
		m:ScaleTo(1.35)
		for _, k in kridla do
			k.posun = CFrame.new(k.posun.Position * 1.35)
		end
	else
		d("Comb", 0, 3.4, -0.85, 0.3, 0.4, 0.6, cervena)
	end
	return m, kridla
end

local function napsat(misto: Vector3, text: string, barva: Color3, doba: number)
	local kotva = Sceny.kotva(workspace, "ChickenWords", misto, doba)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromOffset(460, 44)
	tabule.AlwaysOnTop = true
	tabule.LightInfluence = 0
	local napis = Instance.new("TextLabel")
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.FontFace = Sceny.FONT
	napis.TextSize = 28
	napis.TextColor3 = barva
	napis.TextStrokeColor3 = Sceny.TMAVA
	napis.TextStrokeTransparency = 0
	napis.Text = text
	napis.Parent = tabule
	tabule.Parent = kotva
end

local function peri(misto: Vector3, barva: Color3)
	Sceny.castice("Feathers", misto, {
		barva = barva, pocet = 10, velikost = 0.6, rychlost = NumberRange.new(5, 11),
		zivot = NumberRange.new(0.5, 1), rozptyl = 70, tiha = 14, brzda = 1.5,
	})
end

local function svet(k: Vector3): Vector3
	return (povrch * CFrame.new(k)).Position
end

local function uklidit()
	for _, p in ptaci do
		peri(svet(p.kde + Vector3.new(0, 1.5, 0)), Color3.new(1, 1, 1))
	end
	if slozka then
		slozka:Destroy()
		slozka = nil
	end
	table.clear(ptaci)
	honi = nil
	cedule = nil
end

local function naDvorku(): Vector3
	local uhel, r = nahoda:NextNumber(0, 2 * math.pi), nahoda:NextNumber(2, Stavby.DVOREK.polomer - 2)
	return Vector3.new(Stavby.DVOREK.x + math.cos(uhel) * r, 0, Stavby.DVOREK.z + math.sin(uhel) * r)
end

local function postavit(m: CFrame)
	povrch = m
	local nova = Instance.new("Folder")
	nova.Name = "Chickens"
	for i, barva in { rgb(178, 74, 40), rgb(250, 246, 236), rgb(226, 168, 96), rgb(250, 246, 236), rgb(120, 84, 66) } do
		local model, kridla = ptak(i == 1, barva)
		model.Parent = nova
		local kde = naDvorku()
		table.insert(ptaci, { model = model, kridla = kridla, kohout = i == 1, kde = kde, smer = nahoda:NextNumber(0, 6), cil = kde, cekat = nahoda:NextNumber(0, 2), faze = i * 1.3, rychlost = 0 })
	end
	-- Cedule nad dvorkem: pravidla honicky zna hrac driv, nez vejce vykope
	local kotva = Instance.new("Part")
	kotva.Name = "YardRules"
	kotva.Anchored, kotva.CanCollide, kotva.CanQuery, kotva.CanTouch = true, false, false, false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.CFrame = m * CFrame.new(Stavby.DVOREK.x, 9, Stavby.DVOREK.z)
	kotva.Parent = nova
	local tabule = Instance.new("BillboardGui")
	tabule.Name = "Rules"
	tabule.Size = UDim2.fromOffset(300, 84)
	tabule.MaxDistance = 60
	tabule.LightInfluence = 0
	tabule.AlwaysOnTop = true
	local ram = Styl.ram(tabule, "Card", 0, 0, 300, 84, Styl.PANEL, 12)
	Styl.obtah(ram, Styl.INK, 2)
	local nadpis = Styl.text(ram, "Title", 10, 6, 280, 24, 19, Styl.ZLATA)
	nadpis.Text = Texty.DVOREK_NADPIS
	local popis = Styl.text(ram, "Rule", 10, 30, 280, 48, 16, Styl.KREM)
	popis.TextWrapped = true
	popis.Text = Texty.dvorekPravidla(KLOVNUTI)
	tabule.Parent = kotva
	cedule = tabule
	nova.Parent = workspace
	slozka = nova
end

local function mujOstrov(): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local model = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	return if model and model:IsA("Model") then model else nil
end

-- Kam ma ptak bezet, aby hrace dostal. Do vyznaceneho dvora nesmi: kdyz je v nem hrac, ceka u nejblizsi hrany.
local function honCil(p: Ptak, ja: Vector3): Vector3
	local cil = ja * VODOROVNE
	if Dvur.bezpeci(ja) then
		-- Pred vraty veze (za vnitrni hranou dvora) se ceka jako ve dvore
		local uHrany = Dvur.venku(Vector3.new(math.max(cil.X, Dvur.X1), 0, math.clamp(cil.Z, Dvur.Z0, Dvur.Z1)), 3 + p.faze % 3)
		local podel = (p.faze % 5) * 1.6 - 3.2
		return uHrany + (if uHrany.X > Dvur.X0 then Vector3.new(0, 0, podel) else Vector3.new(podel, 0, 0))
	end
	return cil
end

local function klovnout(p: Ptak, h: { od: number, klovnuti: number, dalsi: number, vypad: number }, ted: number)
	h.klovnuti += 1
	h.dalsi = ted + PAUZA
	local kde = svet(p.kde + Vector3.new(0, 2, 0))
	peri(kde, Color3.new(1, 1, 1))
	Zvuky.hrat("uder", 1.5)
	-- Ptak po klovnuti odskoci, at ma hrac cas utect
	for _, d in ptaci do
		local od = (d.kde - p.kde) * VODOROVNE
		d.cekat = if d == p then 0.9 else 0.45
		if od.Magnitude > 0.1 then
			d.kde += od.Unit * 0.8
		end
	end
	if h.klovnuti >= KLOVNUTI then
		pokus += 1
		honi = nil
		vraceno = ted
		napsat(kde + Vector3.new(0, 4, 0), Texty.SLEPICE_VZALY, rgb(255, 120, 110), 2.4)
		task.delay(0.9, napsat, kde + Vector3.new(0, 6.5, 0), Texty.SLEPICE_ZNOVU, Color3.new(1, 1, 1), 2.6)
		Zvuky.hrat("prohra")
		Sit.zprava("Slepice"):FireServer()
	else
		napsat(kde + Vector3.new(0, 3, 0), `{Texty.SLEPICE_KLOV} {h.klovnuti}/{KLOVNUTI}`, rgb(255, 220, 90), 1)
	end
end

local function krok(dt: number)
	local ted = os.clock()
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	if #ptaci == 0 or not koren or not koren:IsA("BasePart") then
		return
	end
	local ja = povrch:PointToObjectSpace(koren.Position)
	local nese = postava ~= nil and postava:FindFirstChild("CarriedEgg") ~= nil
	local dvorek = Vector3.new(Stavby.DVOREK.x, 0, Stavby.DVOREK.z)
	local dosah = ((ja - dvorek) * VODOROVNE).Magnitude < ZTRATA
	local vBezpeci = Dvur.bezpeci(ja)
	-- Dokud server vejce nevezme, nova honicka nezacne (kohout by zakokrhal podruhe). Kdyz neodpovi, po 2 s ano.
	if vraceno and (not nese or ted - vraceno > 2) then
		vraceno = nil
	end
	local h = honi
	if nese and dosah and not h and not vBezpeci and not vraceno then
		h = { od = ted, klovnuti = 0, dalsi = 0, vypad = ted + 3 }
		honi = h
		bezpecne = false
		local kohout = ptaci[1]
		napsat(svet(kohout.kde + Vector3.new(0, 7, 0)), Texty.KOHOUT, rgb(255, 110, 90), 1.8)
		task.delay(0.8, napsat, koren.Position + Vector3.new(0, 5, 0), Texty.kohoutUtec(KLOVNUTI), Sceny.ZLATA, 2.6)
		Zvuky.hrat("boss", 2.1)
	elseif h and (not nese or not dosah) then
		honi, h = nil, nil
	end
	if h and vBezpeci and not bezpecne then
		bezpecne = true
		napsat(koren.Position + Vector3.new(0, 5, 0), Texty.SLEPICE_BEZPECI, rgb(140, 240, 130), 1.6)
		Zvuky.hrat("vylepseni")
	elseif h and not vBezpeci then
		bezpecne = false
	end
	if cedule then
		cedule.Enabled = h == nil and not nese
	end
	local pomaleji = 0.88 ^ math.min(pokus, 4)
	local bezi = h ~= nil and ted - h.od > ROZHLEDNOUT
	for i, p in ptaci do
		p.cekat -= dt
		local rychlost = 0
		local cil = p.cil
		if h and bezi then
			cil = honCil(p, ja)
			rychlost = RYCHLOST * pomaleji * (1 - (i % 3) * 0.05)
			if p.kohout and ted > h.vypad then
				rychlost = VYPAD * pomaleji
				if ted > h.vypad + 0.7 then
					h.vypad = ted + nahoda:NextNumber(2.4, 3.6)
				end
			end
			if p.cekat > 0 then
				rychlost = 0
			end
			if not vBezpeci and ted > h.dalsi and p.cekat <= 0 and ((ja - p.kde) * VODOROVNE).Magnitude < DOSAH and math.abs(ja.Y - 3) < 5 then
				klovnout(p, h, ted)
				if not honi then
					return
				end
			end
		elseif not h then
			if ((p.kde - dvorek) * VODOROVNE).Magnitude > Stavby.DVOREK.polomer then
				cil = dvorek -- zpatky na dvorek
				rychlost = 8
				p.cil = cil
			elseif (p.cil - p.kde).Magnitude < 0.4 then
				if p.cekat <= 0 then
					p.cil = naDvorku()
					p.cekat = nahoda:NextNumber(1.5, 4)
				end
				cil = p.kde
			else
				rychlost = 2.6
			end
		end
		local smer = (cil - p.kde) * VODOROVNE
		-- Ptaci se neslepi do jednoho
		for _, d in ptaci do
			local od = (p.kde - d.kde) * VODOROVNE
			if d ~= p and od.Magnitude < 2.2 and od.Magnitude > 0.01 then
				smer += od.Unit * (2.2 - od.Magnitude) * 2
			end
		end
		if rychlost > 0 and smer.Magnitude > 0.3 then
			p.kde = Dvur.venku(p.kde + smer.Unit * math.min(rychlost * dt, smer.Magnitude), 1.2)
			local uhel = math.atan2(-smer.X, -smer.Z)
			p.smer += ((uhel - p.smer + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 10)
		elseif h then
			local kam = ja - p.kde
			local uhel = math.atan2(-kam.X, -kam.Z)
			p.smer += ((uhel - p.smer + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 8)
		end
		p.rychlost += (rychlost - p.rychlost) * math.min(1, dt * 8)
		p.faze += dt * (3 + p.rychlost * 1.1)
		local beh = math.clamp(p.rychlost / 10, 0, 1)
		local skok = math.abs(math.sin(p.faze)) * (0.12 + beh * 0.7)
		-- V klidu obcas zobne do zeme, pri kokrhani se vypne
		local zobat = if not h and p.rychlost < 0.5 and p.cekat > 0.6 then math.max(0, math.sin(ted * 7 + i)) * 0.55 else 0
		local kokrha = if h and not bezi and p.kohout then 0.45 else 0
		local y = Obrys.vyska(1, p.kde.X, p.kde.Z)
		local m = povrch * CFrame.new(p.kde.X, y + skok, p.kde.Z) * CFrame.Angles(0, p.smer, 0) * CFrame.Angles(kokrha - zobat - beh * 0.15, 0, math.sin(p.faze) * 0.09 * (0.4 + beh))
		p.model:PivotTo(m)
		local mava = if h then 0.5 + math.abs(math.sin(ted * 22 + i)) * 0.9 else 0
		if mava > 0 then
			for _, k in p.kridla do
				k.dil.CFrame = m * k.posun * CFrame.Angles(0, 0, k.strana * mava) * CFrame.new(k.strana * 0.12, -k.dil.Size.Y / 2, 0)
			end
		end
	end
end

-- "Just worms!" nad hromadkou, ve ktere vejce nebylo
local function hlidatHromadky(obsah: Instance)
	local start = obsah:FindFirstChild("StartEggs")
	if not start then
		return
	end
	for _, m in start:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("Zizaly") and not m:GetAttribute("Ukazano") then
			m:SetAttribute("Ukazano", true)
			napsat(m:GetPivot().Position + Vector3.new(0, 4, 0), Texty.HROMADKA_NIC, rgb(255, 170, 190), 2.6)
			for i = 1, 3 do
				local zizala = Studs.dil(workspace, "Worm", m:GetPivot() * CFrame.new(i - 2, 0.6, 0) * CFrame.Angles(0, i, 0.5), Vector3.new(0.3, 1.1, 0.3), rgb(240, 140, 160))
				zizala.CanCollide, zizala.CanQuery, zizala.CanTouch = false, false, false
				Debris:AddItem(zizala, 1.5)
			end
		end
	end
end

function Slepice.start()
	Sit.zprava("Stav").OnClientEvent:Connect(function(stav: { startHotov: boolean? })
		if typeof(stav) == "table" then
			startHotov = stav.startHotov
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.15)
			local model = mujOstrov()
			local obsah = model and model:FindFirstChild("Obsah")
			if startHotov == false and model and obsah and obsah:FindFirstChild("StartEggs") then
				if not slozka then
					postavit(model:GetPivot())
				end
				hlidatHromadky(obsah)
			elseif startHotov == true and slozka then
				uklidit()
			end
			if startHotov == true then
				break
			end
		end
	end)
	RunService.PreRender:Connect(function(dt: number)
		krok(math.min(dt, 0.1))
	end)
end

return Slepice
