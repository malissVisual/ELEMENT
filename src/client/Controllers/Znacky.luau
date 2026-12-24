--!strict
-- Kdyz hrac prijde k prekazce, vyskoci nad ni male naradi, kterym se odklizi (zadani autora 24. 12.: z dalky nic).
-- Rozdelana prekazka ma na zemi zlaty kruh na strane, ze ktere se pokracuje (atribut Misto, posila Systems/Uklid).
-- Po kazdem kroku odletnou ulomky, porazeny strom spadne a po uklidu vyletnou hvezdicky. Vsechno je mistni.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Znacky = {}

local DOHLED = 60 -- na tuhle dalku se prekazky sleduji (hvezdicky po uklidu, kruh rozdelane prace)
local BLIZKO = 11 -- az takhle blizko se ukaze naradi, a jen nad jednou nejblizsi prekazkou
local MERITKO = 0.42 -- naradi nad prekazkou je proti tomu v ruce male
local PREHLED = 0.15 -- jak casto se seznam prekazek prepocita
local KRUH = 26 -- na tuhle dalku je videt kruh dalsi strany
local ZLATA = Color3.fromRGB(255, 222, 77)

type Znacka = {
	model: Model?, -- naradi; je jen u nejblizsi prekazky
	velikost: number, -- 0 az 1, naradi vyskoci a zase se schova
	misto: Vector3, -- kde naradi visi (nad vrskem prekazky)
	zeme: Vector3, -- stred prekazky, odtud leti hvezdicky
	zony: Instance?, -- slozka Zones ostrova: kdyz zmizi i ona, ostrov se uklizel cely a nikdo nic neodklidil
	faze: number,
	kruh: Part?, -- zlaty kruh na strane, ze ktere se pokracuje
	krok: number,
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
	if z.kruh then
		z.kruh:Destroy()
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
		kruh = nil,
		krok = (if prekazka then prekazka:GetAttribute("Krok") :: number? else nil) or 0,
	}
end

-- Kruh na zemi a napis "Now this side!" tam, odkud se kope dal
local function ukazatKruh(z: Znacka, kde: Vector3?)
	local kruh = z.kruh
	if not kde then
		if kruh then
			kruh:Destroy()
			z.kruh = nil
		end
		return
	end
	if not kruh then
		local novy = Instance.new("Part")
		novy.Name = "NextSide"
		novy.Shape = Enum.PartType.Cylinder
		novy.Anchored = true
		novy.CanCollide = false
		novy.CanQuery = false
		novy.CanTouch = false
		novy.CastShadow = false
		novy.Material = Enum.Material.Neon
		novy.Color = ZLATA
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(170, 30)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 1.4, 0)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.MaxDistance = 60
		local napis = Instance.new("TextLabel")
		napis.BackgroundTransparency = 1
		napis.Size = UDim2.fromScale(1, 1)
		napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		napis.TextSize = 18
		napis.TextColor3 = ZLATA
		napis.TextStrokeColor3 = Color3.fromRGB(20, 32, 57)
		napis.TextStrokeTransparency = 0
		napis.Text = Texty.DRUHA_STRANA
		napis.Parent = gui
		gui.Parent = novy
		novy.Parent = workspace
		z.kruh = novy
		kruh = novy
	end
	(kruh :: Part).CFrame = CFrame.new(kde + Vector3.new(0, 0.12, 0)) * CFrame.Angles(0, 0, math.rad(90))
end

local function prehled()
	local ja = kdeJsem()
	if not ja then
		return
	end
	for dil, z in znacky do
		if not dil:IsDescendantOf(workspace) then
			-- Prekazka zmizela (nekdo ji odklidil): hvezdicky a konec znacky
			if (z.zeme - ja).Magnitude <= DOHLED and z.zony and z.zony:IsDescendantOf(workspace) then
				hvezdicky(z.zeme, 26, Color3.fromRGB(255, 226, 120))
			end
			zrusit(dil, z)
		end
	end
	local nej: BasePart? = nil
	local nejD = BLIZKO
	for _, dil in CollectionService:GetTagged(Prekazky.STITEK) do
		if dil:IsA("BasePart") and dil:IsDescendantOf(workspace) then
			local prekazka = dil.Parent
			local stred = if prekazka and prekazka:IsA("Model") then prekazka:GetPivot().Position else dil.Position
			local d = (stred - ja).Magnitude
			local z = znacky[dil]
			if d > DOHLED then
				if z then
					zrusit(dil, z)
				end
				continue
			end
			if not z then
				pridat(dil)
				z = znacky[dil]
			end
			local krok = (if prekazka then prekazka:GetAttribute("Krok") :: number? else nil) or 0
			if krok ~= z.krok then
				z.krok = krok
				z.misto = Vector3.new(z.misto.X, vrsek(dil) + 1.3, z.misto.Z)
				hvezdicky(z.zeme, 12, Color3.fromRGB(214, 190, 150))
			end
			local kde = dil:GetAttribute("Misto")
			ukazatKruh(z, if typeof(kde) == "Vector3" and d <= KRUH then kde else nil)
			if d < nejD then
				nej, nejD = dil, d
			end
		end
	end
	nejblizsi = nej
end

-- Naradi stoji nasadou dolu, hlavou nahoru, pomalu se toci a pohupuje
local NA_VYSKU = CFrame.Angles(math.rad(90), 0, 0)
local NAKLON = CFrame.Angles(0, 0, math.rad(14))

local function kreslit(dt: number)
	local ted = os.clock()
	for dil, z in znacky do
		local cil = if dil == nejblizsi then 1 else 0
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
		local kruh = z.kruh
		if kruh then
			local puls = 0.5 + 0.5 * math.sin(ted * 5)
			local prumer = 3.2 + puls * 0.5
			kruh.Size = Vector3.new(0.16, prumer, prumer)
			kruh.Transparency = 0.35 + puls * 0.25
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
