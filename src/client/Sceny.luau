--!strict
-- Spolecne kousky kratkych scen na klientovi (lihnuti u veze, krmeni a dorustani ve vybehu, prulet
-- nad novym ostrovem): prubehy pohybu, castice na kotve, ktera sama zmizi, vraceni kamery k postave
-- a pruhledne tlacitko pres celou obrazovku, kterym hrac scenu preskoci. Nic neposila serveru.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Texty = require(game:GetService("ReplicatedStorage").Shared.Texty)

local Sceny = {}

local hrac = Players.LocalPlayer
local STUDIO = RunService:IsStudio()

Sceny.BILA = Color3.fromRGB(255, 255, 255)
Sceny.ZLATA = Color3.fromRGB(255, 214, 92)
Sceny.TMAVA = Color3.fromRGB(21, 36, 61)
Sceny.FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")

-- Rychle na zacatku, pomalu ke konci
function Sceny.ven(u: number): number
	local v = 1 - math.clamp(u, 0, 1)
	return 1 - v * v * v
end

-- Pomalu, rychle, pomalu (jizda kamery)
function Sceny.hladce(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Prestreli cil a vrati se
function Sceny.pruzne(u: number): number
	u = math.clamp(u, 0, 1)
	local c = 1.70158
	return 1 + (c + 1) * (u - 1) ^ 3 + c * (u - 1) ^ 2
end

-- Jen ve Studiu: workspace:SetAttribute(atribut, 0.1) scenu zpomali (0 ji zastavi), at jdou jednotlive
-- faze prohlednout a vyfotit. Ve hre plyne cas vzdy normalne.
function Sceny.rychlost(atribut: string): number
	local rychlost = if STUDIO then workspace:GetAttribute(atribut) else nil
	return if typeof(rychlost) == "number" then math.clamp(rychlost, 0, 4) else 1
end

-- Neviditelny dil na miste. Se zivotem sam zmizi.
function Sceny.kotva(rodic: Instance, jmeno: string, misto: Vector3, zivot: number?): Part
	local dil = Instance.new("Part")
	dil.Name = jmeno
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.Transparency = 1
	dil.Size = Vector3.one
	dil.Position = misto
	dil.Parent = rodic
	if zivot then
		Debris:AddItem(dil, zivot)
	end
	return dil
end

export type Castice = {
	barva: Color3,
	barva2: Color3?,
	pocet: number,
	velikost: number,
	rychlost: NumberRange,
	zivot: NumberRange,
	rozptyl: number, -- stupne od smeru nahoru, 180 = do vsech stran
	tiha: number,
	brzda: number?,
	kolem: boolean?, -- prstenec: castice leti vodorovne do vsech stran
}

-- Jednorazovy vybuch castic. Castice ziji dele nez scena (dopad na konci, preskoceni), proto ma
-- kotva vlastni zivot a lezi primo ve workspace pod jmenem `jmeno`.
function Sceny.castice(jmeno: string, misto: Vector3, c: Castice)
	local dil = Sceny.kotva(workspace, jmeno, misto, c.zivot.Max + 0.5)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Color = ColorSequence.new(c.barva, c.barva2 or Sceny.BILA)
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, c.velikost), NumberSequenceKeypoint.new(1, 0) })
	zdroj.Lifetime = c.zivot
	zdroj.Speed = c.rychlost
	zdroj.EmissionDirection = Enum.NormalId.Top
	if c.kolem then
		-- Dil lezi na boku: vejir castic kolem jeho osy X je pak vodorovny kruh
		dil.CFrame = CFrame.new(misto) * CFrame.Angles(0, 0, math.pi / 2)
		zdroj.SpreadAngle = Vector2.new(180, 0)
	else
		zdroj.SpreadAngle = Vector2.new(c.rozptyl, c.rozptyl)
	end
	zdroj.Acceleration = Vector3.new(0, -c.tiha, 0)
	zdroj.Drag = c.brzda or 0
	zdroj.RotSpeed = NumberRange.new(-220, 220)
	zdroj.Rotation = NumberRange.new(0, 360)
	zdroj.LightEmission = 0.6
	zdroj.Rate = 0
	zdroj.Parent = dil
	zdroj:Emit(c.pocet)
end

-- Spici mazlicek: "z" vyleti sikmo nahoru, roste a zmizi
function Sceny.zzz(misto: Vector3, velikost: number)
	local dil = Sceny.kotva(workspace, "SleepText", misto, 1.9)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(velikost * 0.5, velikost * 0.5)
	tabule.MaxDistance = 60
	tabule.Parent = dil
	local napis = Instance.new("TextLabel")
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.FontFace = Sceny.FONT
	napis.TextScaled = true
	napis.Text = "z"
	napis.TextColor3 = Color3.fromRGB(206, 226, 255)
	napis.TextStrokeColor3 = Sceny.TMAVA
	napis.TextStrokeTransparency = 0.2
	napis.Parent = tabule
	TweenService:Create(tabule, TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(velikost, velikost),
		StudsOffset = Vector3.new(0.9, 1.7, 0) * velikost,
	}):Play()
	TweenService:Create(napis, TweenInfo.new(1.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

-- Svetelny sloup od zeme: vyslehne a zuzi se do ztracena
function Sceny.sloup(rodic: Instance, misto: Vector3, sirka: number, vyska: number, barva: Color3, doba: number)
	local dil = Sceny.kotva(rodic, "Beam", misto, doba + 0.1)
	dil.Shape = Enum.PartType.Cylinder
	dil.CastShadow = false
	dil.Material = Enum.Material.Neon
	dil.Color = barva
	dil.Transparency = 0.45
	dil.Size = Vector3.new(vyska, sirka, sirka)
	dil.CFrame = CFrame.new(misto + Vector3.new(0, vyska / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	TweenService:Create(dil, TweenInfo.new(doba, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(vyska, sirka * 0.12, sirka * 0.12),
		Transparency = 1,
	}):Play()
end

-- Kamera zpatky k postave (jen kdyz ji scena drzi)
function Sceny.vratitKameru()
	local kamera = workspace.CurrentCamera
	if kamera and kamera.CameraType == Enum.CameraType.Scriptable then
		kamera.CameraType = Enum.CameraType.Custom
		kamera.FieldOfView = 70
		local postava = hrac.Character
		local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
		if clovek then
			kamera.CameraSubject = clovek
		end
	end
end

-- Pruhledne tlacitko pres celou obrazovku s radou "Tap to skip": klepnuti zavola `naKlik`.
-- Vraci vrstvu, kterou scena po sobe smaze.
function Sceny.preskoceni(jmeno: string, naKlik: () -> ()): ScreenGui?
	local rodic = hrac:FindFirstChildOfClass("PlayerGui")
	if not rodic then
		return nil
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = jmeno
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	local plocha = Instance.new("TextButton")
	plocha.Name = "Skip"
	plocha.BackgroundTransparency = 1
	plocha.Size = UDim2.fromScale(1, 1)
	plocha.Text = ""
	plocha.AutoButtonColor = false
	plocha.Parent = gui
	local rada = Instance.new("TextLabel")
	rada.Name = "Hint"
	rada.BackgroundTransparency = 1
	rada.AnchorPoint = Vector2.new(0.5, 1)
	rada.Position = UDim2.fromScale(0.5, 0.86)
	rada.Size = UDim2.new(0.6, 0, 0, 26)
	rada.FontFace = Sceny.FONT
	rada.TextScaled = true
	rada.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then Texty.PRESKOCIT_KLEP else Texty.PRESKOCIT_KLIK
	rada.TextColor3 = Sceny.BILA
	rada.TextTransparency = 0.15
	rada.TextStrokeColor3 = Sceny.TMAVA
	rada.TextStrokeTransparency = 0.3
	rada.Parent = plocha
	plocha.Activated:Connect(naKlik)
	gui.Parent = rodic
	return gui
end

return Sceny
