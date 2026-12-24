--!strict
-- Kdyz hrac prijde k prekazce, vyskoci nad ni male naradi, kterym se odklizi (zadani autora 24. 12.: z dalky nic).
-- Nad ni jsou zbyvajici udery. Po uderu je potreba popojit (Systems/Kopani), pripomene to kratky napis.
-- Po kazdem kroku odletnou ulomky, porazeny strom spadne a po uklidu vyletnou hvezdicky. Vsechno je mistni.
-- Na rozdelane prekazce zustavaji stopy prace: praskliny v kameni, zasek ve kmeni, vykopana hlina. Krystaly
-- a kusy parcely, jejiz uklid prinese gem, se obcas zalesknou.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Zony = require(ReplicatedStorage.Shared.Zony)

local Znacky = {}

local DOHLED = 60 -- na tuhle dalku se prekazky sleduji (hvezdicky po uklidu, stopy rozdelane prace)
local BLIZKO = 11 -- az takhle blizko se ukaze naradi, a jen nad jednou nejblizsi prekazkou
local MERITKO = 0.42 -- naradi nad prekazkou je proti tomu v ruce male
local PREHLED = 0.15 -- jak casto se prepocitaji prekazky v dohledu
local CELY_PREHLED = 1 -- vsechny prekazky na serveru (az 1152) staci projit jednou za sekundu
local SKOK = 25 -- po presunu o tolik studu se cely seznam projde hned
local LESK = 36 -- na tuhle dalku se leskne prekazka s gemem
local ZLATA = Color3.fromRGB(255, 222, 77)

type Znacka = {
	model: Model?, -- naradi; je jen u nejblizsi prekazky
	velikost: number, -- 0 az 1, naradi vyskoci a zase se schova
	misto: Vector3, -- kde naradi visi (nad vrskem prekazky)
	zeme: Vector3, -- stred prekazky, odtud leti hvezdicky
	zony: Instance?, -- slozka Zones ostrova: kdyz zmizi i ona, ostrov se uklizel cely a nikdo nic neodklidil
	faze: number,
	krok: number,
	stopy: Folder?, -- praskliny, zaseky a hlina kolem rozdelane prekazky
	stopyCF: CFrame?, -- pro jakou polohu a velikost hlavniho dilu stopy plati (po kroku se zmensi nebo nakloni)
	stopyV: Vector3?,
	lesk: Part?,
}

local znacky: { [BasePart]: Znacka } = {}
local nejblizsi: BasePart? = nil
local hrac = Players.LocalPlayer

-- Kde hrac je: postava, jinak kamera
local function kdeJsem(): Vector3?
	local postava = hrac.Character
	if postava then
		return postava:GetPivot().Position
	end
	local kamera = workspace.CurrentCamera
	return if kamera then kamera.Focus.Position else nil
end

local function hvezdicky(misto: Vector3, kolik: number, barva: Color3)
	local kotva = Instance.new("Part")
	kotva.Name = "ClearBurst"
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.Position = misto
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Color = ColorSequence.new(barva, Color3.fromRGB(255, 255, 255))
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) })
	zdroj.Lifetime = NumberRange.new(0.5, 0.9)
	zdroj.Speed = NumberRange.new(10, 18)
	zdroj.SpreadAngle = Vector2.new(180, 180)
	zdroj.Acceleration = Vector3.new(0, -28, 0)
	zdroj.RotSpeed = NumberRange.new(-180, 180)
	zdroj.LightEmission = 0.6
	zdroj.Rate = 0
	zdroj.Parent = kotva
	kotva.Parent = workspace
	zdroj:Emit(kolik)
	Debris:AddItem(kotva, 1.5)
end

local function zrusit(dil: BasePart, z: Znacka)
	if z.model then
		z.model:Destroy()
	end
	if z.stopy then
		z.stopy:Destroy()
	end
	if z.lesk then
		z.lesk:Destroy()
	end
	znacky[dil] = nil
end

-- Vrsek prekazky: po kazdem kroku je nizsi, naradi klesne s ni
local function vrsek(dil: BasePart): number
	local prekazka = dil.Parent
	if prekazka and prekazka:IsA("Model") then
		local vrch = prekazka:GetPivot().Position.Y + 1.5
		for _, d in prekazka:GetDescendants() do
			if d:IsA("BasePart") and d ~= dil and d.CanCollide then
				vrch = math.max(vrch, d.Position.Y + d.Size.Y / 2)
			end
		end
		return math.min(vrch, prekazka:GetPivot().Position.Y + 6) -- nad vysokym stromem by naradi nebylo videt
	end
	return dil.Position.Y + 3
end

local function pridat(dil: BasePart)
	local prekazka = dil.Parent
	local stred = if prekazka and prekazka:IsA("Model") then prekazka:GetPivot().Position else dil.Position
	znacky[dil] = {
		model = nil,
		velikost = 0,
		misto = Vector3.new(stred.X, vrsek(dil) + 1.3, stred.Z),
		zeme = stred + Vector3.new(0, 2, 0),
		zony = dil:FindFirstAncestor("Zones"),
		faze = (stred.X * 0.37 + stred.Z * 0.53) % (2 * math.pi),
		krok = (if prekazka then prekazka:GetAttribute("Krok") :: number? else nil) or 0,
		stopy = nil,
		stopyCF = nil,
		stopyV = nil,
		lesk = nil,
	}
end

---------------------------------------------------------------------------------------------------
-- Stopy prace
---------------------------------------------------------------------------------------------------

local CERNA = Color3.new(0, 0, 0)
local REZ = Color3.fromRGB(232, 196, 138)
local JAMA = Color3.fromRGB(84, 58, 40)
-- Lomena prasklina na stene kamene (podil sirky a vysky od stredu) a jeji odbocka
local PRASKLINA = { Vector2.new(-0.1, 0.5), Vector2.new(0.08, 0.2), Vector2.new(-0.06, -0.06), Vector2.new(0.14, -0.32) }
local ODBOCKA = { Vector2.new(0.08, 0.2), Vector2.new(0.32, 0.04) }

local function stopa(slozka: Folder, cf: CFrame, velikost: Vector3, barva: Color3)
	local p = Instance.new("Part")
	p.Name = "Mark"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = barva
	p.Size = velikost
	p.CFrame = cf
	p.Parent = slozka
end

local function lomena(slozka: Folder, stena: CFrame, sirka: number, vyska: number, body: { Vector2 }, strana: number, barva: Color3)
	for i = 2, #body do
		local a = Vector2.new(body[i - 1].X * sirka * strana, body[i - 1].Y * vyska)
		local b = Vector2.new(body[i].X * sirka * strana, body[i].Y * vyska)
		local stred, rozdil = (a + b) / 2, b - a
		stopa(slozka, stena * CFrame.new(stred.X, stred.Y, 0) * CFrame.Angles(0, 0, math.atan2(rozdil.Y, rozdil.X)), Vector3.new(rozdil.Magnitude + 0.08, 0.22 - i * 0.03, 0.12), barva)
	end
end

-- Ulomky, trisky nebo hlina na zemi kolem prekazky
local function drobky(slozka: Folder, zem: CFrame, pocet: number, polomer: number, velikost: number, barva: Color3)
	for i = 1, pocet do
		local uhel = i * 2.4 + zem.Position.X
		local v = velikost * (0.7 + (i % 3) * 0.25)
		stopa(slozka, zem * CFrame.Angles(0, uhel, 0) * CFrame.new(0, v * 0.3, -polomer - (i % 2) * 0.5) * CFrame.Angles(0, i, 0), Vector3.new(v, v * 0.6, v * 0.8), barva:Lerp(CERNA, (i % 2) * 0.12))
	end
end

local function vyrobitStopy(prekazka: Model, hlavni: BasePart, nastroj: any, krok: number): Folder
	local slozka = Instance.new("Folder")
	slozka.Name = "WorkMarks"
	local zem = CFrame.new(prekazka:GetPivot().Position)
	local v, cf = hlavni.Size, hlavni.CFrame
	local kraj = math.max(v.X, v.Z) / 2
	if nastroj == "krumpac" then
		local barva = hlavni.Color:Lerp(CERNA, 0.6)
		for i = 1, math.min(4, krok * 2) do
			local napric = i % 2 == 0
			local sirka = if napric then v.Z else v.X
			local stena = cf * CFrame.Angles(0, (i - 1) * math.pi / 2, 0) * CFrame.new(0, 0, -(if napric then v.X else v.Z) / 2 - 0.01)
			local strana = if i > 2 then -1 else 1
			lomena(slozka, stena, sirka, v.Y, PRASKLINA, strana, barva)
			lomena(slozka, stena, sirka, v.Y, ODBOCKA, strana, barva)
		end
		drobky(slozka, zem, krok * 3, kraj + 0.6, 0.7, hlavni.Color)
	elseif nastroj == "sekera" then
		local lezi = v.Z > v.Y * 1.6 -- padla klada se zasekava shora, kmen ze strany
		for i = 1, math.min(2, krok) do
			if lezi then
				local z = if i == 1 then 0.5 else -1.1
				stopa(slozka, cf * CFrame.new(0, v.Y * 0.2 + 0.04, z), Vector3.new(v.X + 0.08, v.Y * 0.6, 0.6), REZ)
				stopa(slozka, cf * CFrame.new(0, v.Y * 0.2 + 0.07, z), Vector3.new(v.X + 0.14, v.Y * 0.6, 0.14), JAMA)
			else
				local y = -v.Y / 2 + math.min(1.4, v.Y * 0.45)
				local stena = cf * CFrame.Angles(0, (i - 1) * math.pi, 0) * CFrame.new(0, y, -v.Z / 2 + 0.3)
				stopa(slozka, stena, Vector3.new(v.X + 0.08, 0.7, 0.68), REZ)
				stopa(slozka, stena, Vector3.new(v.X + 0.14, 0.16, 0.74), JAMA)
			end
		end
		drobky(slozka, zem, krok * 4, kraj + 0.8, 0.45, REZ)
	else
		if v.Y > 0.6 then -- u potoka se jama nekresli
			stopa(slozka, zem * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0.3, 0), Vector3.new(5.2, 0.22, 5.2), JAMA)
		end
		drobky(slozka, zem, krok * 3, 3, 1.1, hlavni.Color)
	end
	slozka.Parent = workspace
	return slozka
end

local function srovnatStopy(dil: BasePart, z: Znacka, videt: boolean)
	local prekazka = dil.Parent
	local hlavni = prekazka and prekazka:FindFirstChild("Hlavni")
	local stopy = z.stopy
	if not videt or z.krok <= 0 or not prekazka or not prekazka:IsA("Model") or not hlavni or not hlavni:IsA("BasePart") then
		if stopy then
			stopy:Destroy()
			z.stopy = nil
		end
		return
	end
	if stopy and z.stopyCF == hlavni.CFrame and z.stopyV == hlavni.Size then
		return
	end
	if stopy then
		stopy:Destroy()
	end
	z.stopyCF, z.stopyV = hlavni.CFrame, hlavni.Size
	z.stopy = vyrobitStopy(prekazka, hlavni, dil:GetAttribute("Nastroj"), z.krok)
end

---------------------------------------------------------------------------------------------------
-- Odlesky
---------------------------------------------------------------------------------------------------

local GEM = Color3.fromRGB(122, 244, 255)
local gemPristi = false -- uklid dalsi moji parcely prinese gem (stejne pravidlo jako Systems/Uklid)

local function barvaLesku(dil: BasePart, z: Znacka): Color3?
	local prekazka = dil.Parent
	local krystal = prekazka and prekazka:FindFirstChild("Crystal")
	if krystal and krystal:IsA("BasePart") then
		return krystal.Color
	end
	local parcela = prekazka and prekazka.Parent
	local stav = parcela and parcela:GetAttribute("Stav")
	if gemPristi and z.zony and typeof(stav) == "number" and stav > 0 then
		local ostrov = z.zony:FindFirstAncestor("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
		return if ostrov then GEM else nil
	end
	return nil
end

local function srovnatLesk(dil: BasePart, z: Znacka, videt: boolean)
	local barva = if videt then barvaLesku(dil, z) else nil
	local lesk = z.lesk
	if not barva then
		if lesk then
			lesk:Destroy()
			z.lesk = nil
		end
		return
	end
	if lesk then
		return
	end
	local kotva = Instance.new("Part")
	kotva.Name = "GemGlint"
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.new(4.8, 3.6, 4.8)
	kotva.Position = z.zeme + Vector3.new(0, 0.2, 0)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Shape = Enum.ParticleEmitterShape.Box
	zdroj.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	zdroj.Color = ColorSequence.new(Color3.new(1, 1, 1), barva)
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) })
	zdroj.Lifetime = NumberRange.new(0.5, 0.9)
	zdroj.Speed = NumberRange.new(0.1, 0.4)
	zdroj.RotSpeed = NumberRange.new(-90, 90)
	zdroj.LightEmission = 0.9
	zdroj.LightInfluence = 0
	zdroj.Rate = 2.5
	zdroj.Parent = kotva
	kotva.Parent = workspace
	z.lesk = kotva
end

-- Zbyvajici udery nejblizsi prekazky (zluta = jeste, tmava = hotovo) a po uderu napis "Step, then hit!"
local ukazatel: { gui: BillboardGui, napis: TextLabel, rada: Frame, body: { Frame }, klic: string }? = nil

local function ukazatUdery(dil: BasePart?, z: Znacka?)
	local prekazka = dil and dil.Parent
	local kroku = prekazka and prekazka:GetAttribute("Kroku")
	local u = ukazatel
	if not dil or not z or typeof(kroku) ~= "number" then
		if u then
			u.gui.Enabled = false
		end
		return
	end
	if not u then
		local gui = Instance.new("BillboardGui")
		gui.Name = "HitsLeft"
		gui.Size = UDim2.fromOffset(190, 46)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		local napis = Instance.new("TextLabel")
		napis.BackgroundTransparency = 1
		napis.Size = UDim2.new(1, 0, 0, 24)
		napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		napis.TextSize = 20
		napis.TextColor3 = ZLATA
		napis.TextStrokeColor3 = Color3.fromRGB(20, 32, 57)
		napis.TextStrokeTransparency = 0
		napis.Text = Texty.KROK_STRANOU
		napis.Parent = gui
		local rada = Instance.new("Frame")
		rada.BackgroundTransparency = 1
		rada.Position = UDim2.fromOffset(0, 28)
		rada.Size = UDim2.new(1, 0, 0, 14)
		rada.Parent = gui
		local usporadani = Instance.new("UIListLayout")
		usporadani.FillDirection = Enum.FillDirection.Horizontal
		usporadani.HorizontalAlignment = Enum.HorizontalAlignment.Center
		usporadani.Padding = UDim.new(0, 4)
		usporadani.Parent = rada
		gui.Parent = hrac:WaitForChild("PlayerGui")
		u = { gui = gui, napis = napis, rada = rada, body = {}, klic = "" }
		ukazatel = u
	end
	assert(u)
	u.gui.Enabled = true
	u.gui.Adornee = dil
	u.gui.StudsOffsetWorldSpace = Vector3.new(0, z.misto.Y - dil.Position.Y + 1.4, 0)
	u.napis.Visible = dil:GetAttribute("Cekej") == true
	local klic = `{kroku}|{z.krok}`
	if klic ~= u.klic then
		u.klic = klic
		for i = 1, math.max(kroku, #u.body) do
			local bod = u.body[i]
			if not bod then
				bod = Instance.new("Frame")
				bod.Size = UDim2.fromOffset(18, 12)
				bod.LayoutOrder = i
				bod.BorderSizePixel = 0
				local obrys = Instance.new("UIStroke")
				obrys.Color = Color3.fromRGB(19, 26, 38)
				obrys.Thickness = 2
				obrys.Parent = bod
				bod.Parent = u.rada
				u.body[i] = bod
			end
			bod.Visible = i <= kroku
			bod.BackgroundColor3 = if i <= kroku - z.krok then ZLATA else Color3.fromRGB(58, 69, 88)
		end
	end
end

local function stredPrekazky(dil: BasePart): Vector3
	local prekazka = dil.Parent
	return if prekazka and prekazka:IsA("Model") then prekazka:GetPivot().Position else dil.Position
end

local posledniCely = -math.huge
local posledniMisto = Vector3.zero

-- Cely seznam: komu zacit davat znacku. Ostatni prehledy uz chodi jen po znackach v dohledu.
local function najitNove(ja: Vector3)
	local ted = os.clock()
	if ted - posledniCely < CELY_PREHLED and (ja - posledniMisto).Magnitude < SKOK then
		return
	end
	posledniCely, posledniMisto = ted, ja
	for _, dil in CollectionService:GetTagged(Prekazky.STITEK) do
		if dil:IsA("BasePart") and not znacky[dil] and (dil.Position - ja).Magnitude <= DOHLED and dil:IsDescendantOf(workspace) then
			pridat(dil)
		end
	end
end

local function prehled()
	local ja = kdeJsem()
	if not ja then
		return
	end
	najitNove(ja)
	local nej: BasePart? = nil
	local nejD = BLIZKO
	for dil, z in znacky do
		if not dil:IsDescendantOf(workspace) then
			-- Prekazka zmizela (nekdo ji odklidil): hvezdicky a konec znacky
			if (z.zeme - ja).Magnitude <= DOHLED and z.zony and z.zony:IsDescendantOf(workspace) then
				hvezdicky(z.zeme, 26, Color3.fromRGB(255, 226, 120))
			end
			zrusit(dil, z)
			continue
		end
		local d = (stredPrekazky(dil) - ja).Magnitude
		if d > DOHLED + 4 then -- o kousek dal, nez kde vznika, at na hranici neblika
			zrusit(dil, z)
			continue
		end
		local prekazka = dil.Parent
		local krok = (if prekazka then prekazka:GetAttribute("Krok") :: number? else nil) or 0
		if krok ~= z.krok then
			z.krok = krok
			z.misto = Vector3.new(z.misto.X, vrsek(dil) + 1.3, z.misto.Z)
			hvezdicky(z.zeme, 12, Color3.fromRGB(214, 190, 150))
			z.stopyV = nil
		end
		srovnatStopy(dil, z, d <= DOHLED)
		srovnatLesk(dil, z, d <= LESK)
		if d < nejD then
			nej, nejD = dil, d
		end
	end
	nejblizsi = nej
	ukazatUdery(nej, if nej then znacky[nej] else nil)
end

-- Naradi stoji nasadou dolu, hlavou nahoru, pomalu se toci a pohupuje
local NA_VYSKU = CFrame.Angles(math.rad(90), 0, 0)
local NAKLON = CFrame.Angles(0, 0, math.rad(14))

local function kreslit(dt: number)
	local ted = os.clock()
	for dil, z in znacky do
		local cil = if dil == nejblizsi and dil:GetAttribute("Cekej") ~= true then 1 else 0
		if cil == 1 and not z.model then
			local nastroj = dil:GetAttribute("Nastroj")
			if nastroj == "krumpac" or nastroj == "sekera" or nastroj == "lopata" then
				local model = Prekazky.naradi(nastroj)
				model.Name = "ToolMarker"
				model:ScaleTo(0.05)
				model.Parent = workspace
				z.model = model
			end
		end
		local model = z.model
		if model then
			if z.velikost ~= cil then
				z.velikost += (cil - z.velikost) * (1 - math.exp(-dt * 14))
				if math.abs(cil - z.velikost) < 0.02 then
					z.velikost = cil
				end
				if z.velikost == 0 then
					model:Destroy()
					z.model = nil
					continue
				end
				model:ScaleTo(math.max(0.03, z.velikost * MERITKO))
			end
			local vyska = math.sin(ted * 2.2 + z.faze) * 0.15
			model:PivotTo(CFrame.new(z.misto + Vector3.new(0, vyska, 0)) * CFrame.Angles(0, ted * 1.6 + z.faze, 0) * NAKLON * NA_VYSKU)
		end
	end
end

-- Porazeny strom: server da do sveta kopii se smerem, kam pada, tady se polozi a rozplyne
local function spadnout(strom: Instance)
	task.wait() -- dily modelu mohou dorazit o snimek pozdeji nez model
	if not strom:IsA("Model") then
		return
	end
	local smer = strom:GetAttribute("Smer")
	if typeof(smer) ~= "Vector3" then
		return
	end
	local puvodni = strom:GetPivot()
	local pata = CFrame.new(puvodni.Position)
	local mistni = pata:ToObjectSpace(puvodni)
	local osa = Vector3.yAxis:Cross(smer)
	local dily: { [BasePart]: number } = {}
	for _, d in strom:GetDescendants() do
		if d:IsA("BasePart") then
			dily[d] = d.Transparency
		end
	end
	local t = 0
	local dopadl = false
	while t < 1.7 and strom.Parent do
		t += RunService.PreRender:Wait()
		local pad = math.min(1, t / 0.85)
		strom:PivotTo(pata * CFrame.fromAxisAngle(osa, math.rad(88) * pad * pad) * mistni)
		if pad >= 1 and not dopadl then
			dopadl = true
			hvezdicky(puvodni.Position + smer * 5 + Vector3.new(0, 1, 0), 22, Color3.fromRGB(150, 210, 110))
		end
		if t > 1.15 then
			local mizi = math.min(1, (t - 1.15) / 0.5)
			for d, zaklad in dily do
				d.LocalTransparencyModifier = mizi * (1 - zaklad)
				if mizi >= 1 then
					d.Transparency = 1
				end
			end
		end
	end
end

function Znacky.start()
	CollectionService:GetInstanceAddedSignal("FallingTree"):Connect(function(strom)
		task.spawn(spadnout, strom)
	end)
	Sit.zprava("Stav").OnClientEvent:Connect(function(stav: { zony: { number }? })
		local zony = stav.zony
		gemPristi = zony ~= nil and (Zony.uklizenych(zony) + 1) % Config.ZONY.GEM_ZA == 0
	end)
	local odPrehledu = PREHLED
	RunService.PreRender:Connect(function(dt: number)
		odPrehledu += dt
		if odPrehledu >= PREHLED then
			odPrehledu = 0
			prehled()
		end
		kreslit(dt)
	end)
end

return Znacky
