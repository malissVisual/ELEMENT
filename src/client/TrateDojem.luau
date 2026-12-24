--!strict
-- Pocit z pohybu na trati lovu vajec (24. 12.): prach pri doskoku, vystrel z dela s kourem a stopou, odraz
-- od meduzy, cakanec pri padu, bublina pri navratu na molo nebo na palubu a jemne chveni kamery.
-- Jen obraz u tohoto hrace: rychlost postavy, kroky ani odmena se tu nemeni. Vola to Controllers/Blackwake,
-- chveni kamery i TrateNalada a PiratPrijezd.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")

local Sceny = require(script.Parent.Sceny)
local UtokEfekt = require(script.Parent.UtokEfekt)

local Dojem = {}
local v, cf, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local PENA, VODA, KOUR = rgb(224, 246, 255), rgb(98, 236, 255), rgb(214, 206, 200)
local OHEN, ZLATA, BILA = rgb(255, 150, 50), rgb(255, 209, 44), rgb(255, 255, 255)

local otres = 0

-- Zachveje kamerou. 1 = vystrel z dela pod nohama. Slabsi otres nezrusi silnejsi.
function Dojem.otres(sila: number)
	if GuiService.ReducedMotionEnabled then return end
	otres = math.max(otres, math.min(sila, 1))
end

-- Vola se kazdy snimek az po kamere hry. Meni jen polohu, smer pohledu patri hraci.
function Dojem.kamera(kamera: Camera, dt: number)
	if otres < 0.01 then
		otres = 0
		return
	end
	if kamera.CameraType == Enum.CameraType.Custom then
		local t = os.clock()
		kamera.CFrame *= cf(0.55 * otres * math.sin(t * 57), 0.5 * otres * math.cos(t * 71), 0)
	end
	otres *= math.exp(-6 * dt)
end

-- Doskok: cim vetsi pad, tim vic prachu
function Dojem.doskok(zem: Vector3, barva: Color3, pad: number)
	local sila = math.clamp((pad - 14) / 60, 0, 1)
	Sceny.castice("LandingDust", zem + v(0, 0.25, 0), {
		barva = barva:Lerp(BILA, 0.55), barva2 = BILA, pocet = 8 + math.floor(14 * sila), velikost = 0.8 + 0.8 * sila,
		rychlost = NumberRange.new(7, 12 + 9 * sila), zivot = NumberRange.new(0.25, 0.5), rozptyl = 0, tiha = -4, brzda = 4, kolem = true,
	})
	if sila > 0.35 then
		UtokEfekt.vlna(zem, barva, 4 + 4 * sila)
		Dojem.otres(0.22 * sila)
	end
end

-- Nova plosina: kruh a jiskry v barve trati
function Dojem.krok(zem: Vector3, barva: Color3)
	UtokEfekt.vlna(zem + v(0, 0.1, 0), barva, 6)
	UtokEfekt.jiskry(zem + v(0, 0.6, 0), barva, 7, 0.4, 13, 22)
end

-- Svetelna stopa za letici postavou
local function stopa(koren: BasePart, barva: Color3, trva: number)
	local nahore, dole = Instance.new("Attachment"), Instance.new("Attachment")
	nahore.Name, dole.Name = "LeapTop", "LeapBottom"
	nahore.Position, dole.Position = v(0, 1.2, 0), v(0, -1.6, 0)
	nahore.Parent, dole.Parent = koren, koren
	local s = Instance.new("Trail")
	s.Name = "LeapTrail"
	s.Attachment0, s.Attachment1 = nahore, dole
	s.FaceCamera = true
	s.Color = ColorSequence.new(barva, BILA)
	s.Transparency = NumberSequence.new(0.25, 1)
	s.WidthScale = NumberSequence.new(1, 0.1)
	s.LightEmission, s.LightInfluence = 0.7, 0
	s.Lifetime = 0.45
	s.Parent = koren
	task.delay(trva, function() s.Enabled = false end)
	for _, x in { nahore, dole, s } :: { Instance } do Debris:AddItem(x, trva + 0.6) end
end

function Dojem.doutnak(koren: BasePart)
	UtokEfekt.jiskry(koren.Position - v(0, 2.4, 0), OHEN, 12, 0.35, 9, 12)
end

function Dojem.vystrel(koren: BasePart)
	local zem = koren.Position - v(0, 2.6, 0)
	Dojem.otres(0.9)
	UtokEfekt.vlna(zem, OHEN, 13)
	UtokEfekt.jiskry(zem, OHEN, 26, 0.9, 34, 40)
	Sceny.castice("CannonSmoke", zem, {
		barva = KOUR, barva2 = BILA, pocet = 26, velikost = 4.2,
		rychlost = NumberRange.new(8, 22), zivot = NumberRange.new(0.6, 1.3), rozptyl = 75, tiha = -6, brzda = 3,
	})
	stopa(koren, OHEN, 0.95)
end

function Dojem.odraz(koren: BasePart)
	local zem = koren.Position - v(0, 2.6, 0)
	Dojem.otres(0.14)
	UtokEfekt.vlna(zem, VODA, 9)
	Sceny.castice("JellyBounce", zem, {
		barva = VODA, barva2 = rgb(255, 122, 204), pocet = 16, velikost = 0.9,
		rychlost = NumberRange.new(12, 24), zivot = NumberRange.new(0.4, 0.8), rozptyl = 60, tiha = 40,
	})
	stopa(koren, VODA, 0.6)
end

-- Uder chapadla na palube
function Dojem.uder(koren: BasePart)
	Dojem.otres(0.5)
	UtokEfekt.jiskry(koren.Position, rgb(255, 154, 144), 14, 0.7, 20, 30)
end

-- Pad do more: sloup vody a kruhy
function Dojem.cakanec(misto: Vector3, hladina: number)
	local kde = v(misto.X, hladina + 0.2, misto.Z)
	Dojem.otres(0.4)
	for i = 0, 2 do
		task.delay(i * 0.14, UtokEfekt.vlna, kde, if i == 1 then VODA else PENA, 7 + i * 5)
	end
	Sceny.castice("FallSplash", kde, {
		barva = PENA, barva2 = VODA, pocet = 38, velikost = 2.6,
		rychlost = NumberRange.new(18, 38), zivot = NumberRange.new(0.6, 1.2), rozptyl = 22, tiha = 54,
	})
end

-- Navrat: hrac pristane v bubline, ktera za chvili praskne. Na palube s ohnem je zlata, na mole modra.
function Dojem.navrat(postava: Model, paluba: boolean)
	local koren = postava:FindFirstChild("HumanoidRootPart")
	if not koren or not koren:IsA("BasePart") then return end
	local barva = if paluba then ZLATA else VODA
	local zem = koren.Position - v(0, 2.8, 0)
	Sceny.sloup(workspace, zem, 5, 34, barva, 0.8)
	UtokEfekt.vlna(zem, barva, 9)
	local bublina = UtokEfekt.bublina(koren.Position, 8)
	Debris:AddItem(bublina, 3) -- pojistka, kdyby postava mezitim zmizela
	task.spawn(function()
		local konec = os.clock() + 0.95
		while os.clock() < konec and koren.Parent and bublina.Parent do
			bublina.Position = koren.Position
			task.wait()
		end
		if bublina.Parent then
			UtokEfekt.prasknout(bublina)
			UtokEfekt.jiskry(koren.Position, barva, 16, 0.5, 15, 14)
		end
	end)
end

-- Paluba s ohnem: odtud se po padu pokracuje
function Dojem.kontrolniBod(zem: Vector3)
	Sceny.sloup(workspace, zem, 8, 26, ZLATA, 1.1)
	for i = 0, 2 do
		task.delay(i * 0.16, UtokEfekt.vlna, zem, ZLATA, 7 + i * 4)
	end
	UtokEfekt.jiskry(zem + v(0, 1.5, 0), ZLATA, 34, 0.8, 26, 26)
end

return Dojem
