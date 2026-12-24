--!strict
-- Denni doba (24. 12.: vice zivota). Vetsinu casu je odpoledne, jak ho nastavil server (Systems/Nebe).
-- Jednou za 20 minut slunce zapadne, je par minut vecer se svitilnami, hvezdami a svetluskami a potom
-- se nebe rychle pretoci do rana. Vsechno je jen vzhled u tohoto hrace, na server se nic neposila.
--
-- Cas se pocita z hodin serveru, takze vecer maji vsichni zaroven. Cyklus ma 1200 s jako pocasi sveta
-- (Shared.Pocasi) a vecer lezi v jeho druhe pulce mezi dvema lovy vajec (Shared.Lov: lov bezi 600 az 976):
-- nepotka se s udalosti pocasi (420 az 600) ani s parkourem, kde je potreba videt.
-- Kdyz pocasi prece jen bezi (ve Studiu pres PocasiTed), nebe patri jemu a tady se ceka, az ho vrati.
--
-- Zkouska ve Studiu: workspace:SetAttribute("DobaTed", "den" | "zapad" | "vecer"), nil = podle casu.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DenNoc = {}

local ZAPNUTO = true
local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB

local PERIODA = 1200
-- { sekunda cyklu, hodiny }: mezi body se jde plynule. 38,5 = 14,5 dalsiho dne.
local ROZVRH = { { 0, 14.5 }, { 975, 14.5 }, { 1005, 17.45 }, { 1070, 17.6 }, { 1090, 19.4 }, { 1170, 20.2 }, { 1200, 38.5 } }
local ZKOUSKA: { [string]: number } = { den = 14.5, zapad = 17.5, vecer = 19.6 }
local NEJRYCHLEJI = 1.6 -- hodin za sekundu, kdyz se nebe dohani (pozdni prichod, konec pocasi)
local PO_POCASI = 4.6 -- PocasiSveta vraci hodiny 4 s, do te doby se do nich nesaha

-- Vzhled nebe. Den se nacte z toho, co nastavil server.
type Vzhled = {
	okoli: Color3, -- Ambient
	venku: Color3, -- OutdoorAmbient
	slunce: Color3, -- ColorShift_Top
	jas: number,
	expozice: number,
	opar: Color3,
	dalka: Color3, -- Atmosphere.Decay
	oslneni: number,
	nadech: Color3, -- ColorCorrection.TintColor
	zare: number, -- Bloom.Intensity
	mraky: Color3,
}
local ZAPAD: Vzhled = {
	okoli = rgb(126, 104, 122),
	venku = rgb(164, 132, 142),
	slunce = rgb(255, 206, 150),
	jas = 2.1,
	expozice = -0.08,
	opar = rgb(255, 196, 160),
	dalka = rgb(236, 120, 110),
	oslneni = 0.5,
	nadech = rgb(255, 238, 222),
	zare = 0.42,
	mraky = rgb(255, 190, 176),
}
-- Vecer je modry, ale porad je videt, kam hrac slape (svetlo z okoli zustava silne)
local VECER: Vzhled = {
	okoli = rgb(88, 96, 146),
	venku = rgb(108, 120, 180),
	slunce = rgb(176, 196, 255),
	jas = 1.6,
	expozice = 0.12,
	opar = rgb(110, 128, 196),
	dalka = rgb(66, 74, 140),
	oslneni = 0,
	nadech = rgb(236, 240, 255),
	zare = 0.62,
	mraky = rgb(128, 140, 200),
}

local noc = 0 -- 0 = den, 1 = tma (lucerny, svetlusky, polarni zare)

-- Jak moc je vecer (0 az 1). Ctou to lucerny (Pohyby) a polarni zare (Polarka).
function DenNoc.noc(): number
	return noc
end

local function hladce(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Ktera hodina ma byt podle casu serveru (0 az 24)
local function hodiny(ted: number): number
	if RunService:IsStudio() then
		local zkouska = workspace:GetAttribute("DobaTed")
		local h = if typeof(zkouska) == "string" then ZKOUSKA[zkouska] else nil
		if h then
			return h
		end
	end
	local t = ted % PERIODA
	for i = 2, #ROZVRH do
		local a, b = ROZVRH[i - 1], ROZVRH[i]
		if t <= b[1] then
			return (a[2] + (b[2] - a[2]) * hladce((t - a[1]) / (b[1] - a[1]))) % 24
		end
	end
	return ROZVRH[1][2]
end

-- Vahy podle vysky slunce: zapad (i vychod) a vecer
local function vahy(h: number): (number, number)
	local tma = if h > 12 then hladce((h - 17.7) / 0.9) else 1 - hladce((h - 5.4) / 0.9)
	local nizko = if h > 12 then hladce((h - 15.8) / 1.4) else 1 - hladce((h - 6.6) / 1.6)
	return nizko, tma
end

local function svetlusky(): ParticleEmitter
	local prostor = Instance.new("Part")
	prostor.Name = "Fireflies"
	prostor.Anchored, prostor.CanCollide, prostor.CanTouch, prostor.CanQuery, prostor.CastShadow = true, false, false, false, false
	prostor.Transparency = 1
	prostor.Size = Vector3.new(70, 5, 70)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(rgb(232, 255, 120), rgb(255, 224, 110))
	e.Size = NumberSequence.new(0.4)
	-- Kazda svetluska za zivot dvakrat pohasne
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0),
		NumberSequenceKeypoint.new(0.35, 0.85),
		NumberSequenceKeypoint.new(0.55, 0),
		NumberSequenceKeypoint.new(0.75, 0.85),
		NumberSequenceKeypoint.new(0.88, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Lifetime = NumberRange.new(4, 7)
	e.Speed = NumberRange.new(0.4, 1.3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 0
	e.Enabled = false
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Parent = prostor
	prostor.Parent = workspace
	return e
end

function DenNoc.start()
	if not ZAPNUTO then
		return
	end
	local opar = Lighting:WaitForChild("Atmosphere", 20)
	local barvy = Lighting:WaitForChild("Grading", 20)
	local zare = Lighting:WaitForChild("Bloom", 20)
	if not (opar and opar:IsA("Atmosphere") and barvy and barvy:IsA("ColorCorrectionEffect") and zare and zare:IsA("BloomEffect")) then
		return -- nebe jeste neni nebo ho nekdo zmenil: zustane, jak je
	end
	local mraky = workspace.Terrain:FindFirstChildOfClass("Clouds")
	local den: Vzhled = {
		okoli = Lighting.Ambient,
		venku = Lighting.OutdoorAmbient,
		slunce = Lighting.ColorShift_Top,
		jas = Lighting.Brightness,
		expozice = Lighting.ExposureCompensation,
		opar = opar.Color,
		dalka = opar.Decay,
		oslneni = opar.Glare,
		nadech = barvy.TintColor,
		zare = zare.Intensity,
		mraky = if mraky then mraky.Color else rgb(255, 255, 255),
	}

	local function obarvit(z: number, n: number)
		local function barva(a: Color3, b: Color3, c: Color3): Color3
			return a:Lerp(b, z):Lerp(c, n)
		end
		local function cislo(a: number, b: number, c: number): number
			local x = a + (b - a) * z
			return x + (c - x) * n
		end
		Lighting.Ambient = barva(den.okoli, ZAPAD.okoli, VECER.okoli)
		Lighting.OutdoorAmbient = barva(den.venku, ZAPAD.venku, VECER.venku)
		Lighting.ColorShift_Top = barva(den.slunce, ZAPAD.slunce, VECER.slunce)
		Lighting.Brightness = cislo(den.jas, ZAPAD.jas, VECER.jas)
		Lighting.ExposureCompensation = cislo(den.expozice, ZAPAD.expozice, VECER.expozice)
		-- Hustotu a zakal oparu meni pocasi sveta (duha), tady jen barvy
		opar.Color = barva(den.opar, ZAPAD.opar, VECER.opar)
		opar.Decay = barva(den.dalka, ZAPAD.dalka, VECER.dalka)
		opar.Glare = cislo(den.oslneni, ZAPAD.oslneni, VECER.oslneni)
		barvy.TintColor = barva(den.nadech, ZAPAD.nadech, VECER.nadech)
		zare.Intensity = cislo(den.zare, ZAPAD.zare, VECER.zare)
		if mraky then
			mraky.Color = barva(den.mraky, ZAPAD.mraky, VECER.mraky)
		end
	end

	local roj: ParticleEmitter? = nil
	local volnoOd = 0
	local minuleZ, minuleN = 0, 0
	local hybeSe = false -- obloha se prave meni: kazdy snimek, jinak staci desetkrat za sekundu
	local vahaNebe = 1 -- 0 = nebe drzi pocasi sveta, to ma vlastni barvy
	while true do
		local dt = task.wait(if hybeSe then 0 else 0.1)
		hybeSe = false
		local pocasi = workspace:FindFirstChild("WorldWeather") ~= nil
		if pocasi then
			volnoOd = os.clock() + PO_POCASI
		elseif os.clock() >= volnoOd then
			local nyni = Lighting.ClockTime
			local rozdil = (hodiny(workspace:GetServerTimeNow()) - nyni + 12) % 24 - 12
			if math.abs(rozdil) > 0.002 then
				hybeSe = true
				local krok = NEJRYCHLEJI * math.min(dt, 0.2)
				Lighting.ClockTime = (nyni + math.clamp(rozdil, -krok, krok)) % 24
			end
		end
		vahaNebe = math.clamp(vahaNebe + (if pocasi then -1 else 1) * dt / 4, 0, 1)
		local z, n = vahy(Lighting.ClockTime)
		noc = n
		z *= vahaNebe
		n *= vahaNebe
		if math.abs(z - minuleZ) > 0.002 or math.abs(n - minuleN) > 0.002 or ((z == 0) ~= (minuleZ == 0)) or ((n == 0) ~= (minuleN == 0)) then
			minuleZ, minuleN = z, n
			hybeSe = true
			obarvit(z, n)
		end

		-- Svetlusky vzniknou az s prvnim vecerem a mimo nej jsou vypnute
		local postava = hrac.Character
		local letaji = noc > 0.5 and postava ~= nil and hrac:GetAttribute("VPristavu") ~= true
		if letaji and not roj then
			roj = svetlusky()
		end
		if roj then
			roj.Enabled = letaji
			local prostor = roj.Parent
			if letaji and postava and prostor and prostor:IsA("BasePart") then
				roj.Rate = 16 * noc
				prostor.CFrame = CFrame.new(postava:GetPivot().Position + Vector3.new(0, 0.5, 0))
			end
		end
	end
end

return DenNoc
