--!strict
-- Vlastni malickost kazdeho zivlu (24. 12.): vodni mazlicek se otrepe a cakne, ohnivy vyprskne jiskry,
-- zemnimu kolem tlapek vykvetou kyticky a vzdusny se na chvili vznese. Krizenec umi obe a losuje.
-- Jen pohled, vola Controllers/Prochazka (kdyz ma mazlicek chvili pro sebe) a Controllers/Prani (splnene prani).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sceny = require(script.Parent.Sceny)

local ZivelMazlicka = {}

local rgb = Color3.fromRGB
local DOHLED = 60 -- dal od kamery se efekt nekresli
local KYTEK = 5
local NEJVIC_ZAHONU = 3 -- tolik kvetoucich kruhu smi byt najednou
local KVETY = { rgb(255, 255, 255), rgb(255, 214, 96), rgb(255, 150, 186), rgb(176, 140, 255) }

local zahonu = 0

-- Co mazlicek pri tom dela: nalada z PohybMazlicka, jak dlouho a jestli se vznese
type Kousek = { nalada: string, doba: number, vznos: boolean }
local KOUSKY: { [string]: Kousek } = {
	Voda = { nalada = "otrepe", doba = 0.9, vznos = false },
	Ohen = { nalada = "rev", doba = 0.9, vznos = false },
	Zeme = { nalada = "hraje", doba = 1.6, vznos = false },
	Vzduch = { nalada = "leti", doba = 1.8, vznos = true },
}

local function kostka(rodic: Instance, jmeno: string, velikost: Vector3, cf: CFrame, barva: Color3): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = barva
	p.Size = velikost
	p.CFrame = cf
	p.Parent = rodic
	return p
end

-- Dil vyroste ze zeme a za chvili se do ni zase schova
local function vyrust(p: Part, zem: CFrame, vyska: number, za: number, drzi: number)
	local plna = p.Size
	local cil = zem * CFrame.new(0, vyska, 0)
	p.Size = plna * 0.05
	p.CFrame = zem
	TweenService:Create(p, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, za), { Size = plna, CFrame = cil }):Play()
	task.delay(za + drzi, function()
		if p.Parent then
			TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = plna * 0.05, CFrame = zem }):Play()
		end
	end)
end

local function kyticky(pata: CFrame, polomer: number)
	if zahonu >= NEJVIC_ZAHONU then
		return
	end
	zahonu += 1
	local slozka = Instance.new("Folder")
	slozka.Name = "PetFlowers"
	local natoceni = math.random() * math.pi * 2
	for i = 1, KYTEK do
		local uhel = natoceni + i * math.pi * 2 / KYTEK
		local r = polomer + 0.35 + math.random() * 0.4
		local zem = pata * CFrame.new(math.cos(uhel) * r, 0.02, math.sin(uhel) * r)
		local vyska = 0.45 + math.random() * 0.3
		local za = i * 0.07
		vyrust(kostka(slozka, "Stem", Vector3.new(0.1, vyska, 0.1), zem, rgb(84, 168, 78)), zem, vyska / 2, za, 3)
		vyrust(kostka(slozka, "Flower", Vector3.new(0.34, 0.16, 0.34), zem, KVETY[i % #KVETY + 1]), zem * CFrame.Angles(0, uhel, 0), vyska, za + 0.06, 3)
	end
	slozka.Parent = workspace
	task.delay(4.2, function()
		slozka:Destroy()
		zahonu -= 1
	end)
end

local function kruhNaVode(pata: CFrame, polomer: number)
	local k = kostka(workspace, "PetSplash", Vector3.new(0.04, polomer, polomer), pata * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, 0, math.pi / 2), rgb(214, 244, 255))
	k.Shape = Enum.PartType.Cylinder
	k.Transparency = 0.35
	local t = TweenService:Create(k, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.04, polomer * 4, polomer * 4), Transparency = 1 })
	t.Completed:Once(function()
		k:Destroy()
	end)
	t:Play()
end

local function blizko(misto: Vector3): boolean
	local kamera = workspace.CurrentCamera
	return kamera ~= nil and (kamera.CFrame.Position - misto).Magnitude < DOHLED
end

-- Zivel mazlicka podle druhu na modelu Vzhled
function ZivelMazlicka.zivel(model: Model): string?
	local vzhled = model:FindFirstChild("Vzhled")
	local id = vzhled and vzhled:GetAttribute("Druh")
	local druh = if typeof(id) == "string" then Druhy.najit(id) else nil
	return if druh then druh.elementy[math.random(1, #druh.elementy)] else nil
end

-- Jen efekt kolem mazlicka (pivot modelu je na zemi mezi tlapkami)
function ZivelMazlicka.efekt(model: Model, zivel: string)
	local pata = model:GetPivot()
	if not blizko(pata.Position) then
		return
	end
	local vzhled = model:FindFirstChild("Vzhled")
	local hlava = vzhled and vzhled:FindFirstChild("Head")
	local kde, velka = pata.Position + Vector3.new(0, 1, 0), 1
	if hlava and hlava:IsA("BasePart") then
		kde, velka = hlava.Position, hlava.Size.Y
	end
	local polomerAtribut = model:GetAttribute("Polomer")
	local polomer = if typeof(polomerAtribut) == "number" then polomerAtribut else math.max(0.6, velka)
	if zivel == "Voda" then
		Sceny.castice("PetWater", kde, {
			barva = rgb(236, 251, 255), barva2 = rgb(84, 188, 250), pocet = 16, velikost = 0.3,
			rychlost = NumberRange.new(5, 9), zivot = NumberRange.new(0.4, 0.7), rozptyl = 80, tiha = 26,
		})
		kruhNaVode(pata, polomer)
	elseif zivel == "Ohen" then
		-- Jiskry vyleti od tlamy, ne ze stredu hlavy
		Sceny.castice("PetSparks", kde + pata.LookVector * velka * 0.7, {
			barva = rgb(255, 222, 110), barva2 = rgb(255, 78, 36), pocet = 16, velikost = 0.34,
			rychlost = NumberRange.new(3, 7), zivot = NumberRange.new(0.45, 0.9), rozptyl = 45, tiha = -3, brzda = 2,
		})
	elseif zivel == "Zeme" then
		kyticky(pata, polomer)
	else
		Sceny.castice("PetBreeze", pata.Position + Vector3.new(0, 0.3, 0), {
			barva = rgb(255, 255, 255), barva2 = rgb(186, 226, 255), pocet = 18, velikost = 0.4,
			rychlost = NumberRange.new(4, 7), zivot = NumberRange.new(0.5, 0.9), rozptyl = 180, tiha = -2, brzda = 3, kolem = true,
		})
	end
end

-- Mazlicek predvede svou malickost. nil = neni videt nebo nema druh.
function ZivelMazlicka.predvest(model: Model): Kousek?
	local zivel = ZivelMazlicka.zivel(model)
	local kousek = if zivel then KOUSKY[zivel] else nil
	if not zivel or not kousek or not blizko(model:GetPivot().Position) then
		return nil
	end
	ZivelMazlicka.efekt(model, zivel)
	return kousek
end

return ZivelMazlicka
