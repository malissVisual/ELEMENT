--!strict
-- Efekty ve svete (zadani autora 20. 12.: vizualni stranka). Jen na klientovi a jen na pohled:
-- poslouchame stav ze serveru, porovname ho s minulym a na miste udalosti vypustime castice.
--   vybrane zlato z habitatu  -> zlate jiskry a cislo "+N", ktere vystoupa nad habitat
--   novy mazlicek             -> barevny vybuch jisker u mazlicka
--   mazlicek povysil          -> sloup hvezdicek nad mazlickem
--   novy nebo vylepseny habitat -> prstenec jisker po obvodu
-- O nicem nerozhoduje a nic neposila serveru. Zvuk k temto udalostem hraje Controllers/Zvuky.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Sit = require(ReplicatedStorage.Shared.Sit)

local hrac = Players.LocalPlayer

type Tvor = { id: number, level: number, domov: number? }
type Habitat = { id: number, uroven: number, zlato: number, prijem: number?, strop: number? }
type Stav = { tvorove: { Tvor }, habitaty: { Habitat } }

local Efekty = {}

local ZLATA = Color3.fromRGB(255, 214, 92)
local BILA = Color3.fromRGB(255, 255, 255)
local RUZOVA = Color3.fromRGB(255, 150, 200)
local TYRKYS = Color3.fromRGB(120, 232, 255)
local ZELENA = Color3.fromRGB(150, 236, 130)

-- Jak dlouho cekat, nez server postavi model, ke kteremu efekt patri (habitat se stavi po zprave Stav)
local CEKAT = 2

-- Neviditelna kotva, ktera po chvili zmizi i s casticemi
local function kotva(misto: Vector3, zivot: number): Part
	local dil = Instance.new("Part")
	dil.Name = "Effect"
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.Transparency = 1
	dil.Size = Vector3.one
	dil.Position = misto
	dil.Parent = workspace
	Debris:AddItem(dil, zivot)
	return dil
end

type Castice = {
	barva: Color3,
	barva2: Color3?,
	pocet: number,
	velikost: number,
	rychlost: NumberRange,
	zivot: NumberRange,
	rozptyl: number, -- stupne od smeru nahoru, 180 = do vsech stran
	tiha: number,
}

local function vypustit(dil: BasePart, c: Castice)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Color = ColorSequence.new(c.barva, c.barva2 or BILA)
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, c.velikost), NumberSequenceKeypoint.new(1, 0) })
	zdroj.Lifetime = c.zivot
	zdroj.Speed = c.rychlost
	zdroj.EmissionDirection = Enum.NormalId.Top
	zdroj.SpreadAngle = Vector2.new(c.rozptyl, c.rozptyl)
	zdroj.Acceleration = Vector3.new(0, -c.tiha, 0)
	zdroj.RotSpeed = NumberRange.new(-200, 200)
	zdroj.Rotation = NumberRange.new(0, 360)
	zdroj.LightEmission = 0.6
	zdroj.Rate = 0
	zdroj.Parent = dil
	zdroj:Emit(c.pocet)
end

-- Cislo, ktere vystoupa nad misto a zmizi
local function cislo(misto: Vector3, text: string, barva: Color3)
	local dil = kotva(misto, 1.6)
	local stitek = Instance.new("BillboardGui")
	stitek.Name = "Float"
	stitek.Size = UDim2.fromScale(7, 2.2)
	stitek.StudsOffsetWorldSpace = Vector3.zero
	stitek.AlwaysOnTop = true
	stitek.LightInfluence = 0
	stitek.MaxDistance = 140
	stitek.Adornee = dil
	local napis = Instance.new("TextLabel")
	napis.BackgroundTransparency = 1
	napis.Size = UDim2.fromScale(1, 1)
	napis.Font = Enum.Font.FredokaOne
	napis.TextScaled = true
	napis.Text = text
	napis.TextColor3 = barva
	napis.TextStrokeColor3 = Color3.fromRGB(92, 60, 18)
	napis.TextStrokeTransparency = 0
	napis.Parent = stitek
	stitek.Parent = dil
	local jak = TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(stitek, jak, { StudsOffsetWorldSpace = Vector3.new(0, 5, 0) }):Play()
	local mizet = TweenInfo.new(0.5, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.8)
	TweenService:Create(napis, mizet, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

-- Obsah ostrova mistniho hrace (habitaty a mazlicci), nebo nil, kdyz jeste neni videt
local function mujObsah(): Instance?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if not ostrovy then
		return nil
	end
	for _, ostrov in ostrovy:GetChildren() do
		if ostrov:GetAttribute("VlastnikId") == hrac.UserId then
			return ostrov:FindFirstChild("Obsah")
		end
	end
	return nil
end

local function slozkaHabitatu(id: number): Instance?
	local obsah = mujObsah()
	return if obsah then obsah:FindFirstChild("Habitat_" .. id) else nil
end

-- Stred podlahy habitatu ve svete
local function podlaha(id: number): CFrame?
	local slozka = slozkaHabitatu(id)
	local misto = if slozka then slozka:GetAttribute("Podlaha") else nil
	return if typeof(misto) == "CFrame" then misto else nil
end

-- Pocka, az bude hledana vec ve svete, a pak spusti efekt. Kdyz se neobjevi, nic se nestane.
local function az<T>(najit: () -> T?, pak: (T) -> ())
	task.spawn(function()
		local konec = os.clock() + CEKAT
		while true do
			local nalez = najit()
			if nalez ~= nil then
				pak(nalez)
				return
			end
			if os.clock() >= konec then
				return
			end
			task.wait(0.15)
		end
	end)
end

local function mistoTvora(tvor: Tvor): Vector3?
	local slozka = if tvor.domov and tvor.domov > 0 then slozkaHabitatu(tvor.domov) else nil
	local model = if slozka then slozka:FindFirstChild("Tvor_" .. tvor.id) else nil
	return if model and model:IsA("Model") then model:GetPivot().Position else nil
end

local function zlatoVybrano(id: number, kolik: number)
	local misto = podlaha(id)
	if not misto then
		return
	end
	local nad = misto.Position + Vector3.new(0, 3, 0)
	vypustit(kotva(nad, 2), {
		barva = ZLATA,
		pocet = math.clamp(8 + math.floor(kolik / 5), 8, 30),
		velikost = 0.9,
		rychlost = NumberRange.new(9, 16),
		zivot = NumberRange.new(0.5, 0.9),
		rozptyl = 50,
		tiha = 30,
	})
	cislo(nad + Vector3.new(0, 1.5, 0), `+{kolik}`, ZLATA)
end

local function novyTvor(tvor: Tvor)
	az(function()
		return mistoTvora(tvor)
	end, function(misto: Vector3)
		local dil = kotva(misto + Vector3.new(0, 1, 0), 2.5)
		for _, barva in { ZLATA, RUZOVA, TYRKYS, ZELENA } do
			vypustit(dil, {
				barva = barva,
				pocet = 10,
				velikost = 1,
				rychlost = NumberRange.new(10, 20),
				zivot = NumberRange.new(0.7, 1.3),
				rozptyl = 180,
				tiha = 22,
			})
		end
	end)
end

local function povyseni(tvor: Tvor)
	az(function()
		return mistoTvora(tvor)
	end, function(misto: Vector3)
		vypustit(kotva(misto + Vector3.new(0, 0.5, 0), 2.5), {
			barva = ZLATA,
			pocet = 18,
			velikost = 0.8,
			rychlost = NumberRange.new(7, 12),
			zivot = NumberRange.new(0.8, 1.3),
			rozptyl = 12,
			tiha = -2, -- hvezdicky stoupaji
		})
		cislo(misto + Vector3.new(0, 3, 0), `Lv {tvor.level}`, BILA)
	end)
end

-- Prstenec jisker po obvodu habitatu. Ceka, az server postavi habitat v nove urovni.
local function habitatHotov(id: number, uroven: number)
	az(function(): CFrame?
		local slozka = slozkaHabitatu(id)
		local podpis = if slozka then slozka:GetAttribute("Podpis") else nil
		-- Podpis zacina "zivel,uroven,": pockame na stavbu, ktera uz ma novou uroven
		if typeof(podpis) ~= "string" or string.match(podpis, "^[^,]*,(%d+),") ~= tostring(uroven) then
			return nil
		end
		return podlaha(id)
	end, function(misto: CFrame)
		local slozka = slozkaHabitatu(id)
		local vybeh = if slozka then slozka:GetAttribute("Vybeh") else nil
		-- Vybeh je polovina plochy pro mazlicky (strana / 2 - 2,8): plot stoji o 2,8 dal
		local pul = if typeof(vybeh) == "number" then vybeh + 2.8 else 9
		for i = 0, 7 do
			local uhel = i * math.pi / 4
			local bod = misto * CFrame.new(math.cos(uhel) * pul, 0.6, math.sin(uhel) * pul)
			vypustit(kotva(bod.Position, 2), {
				barva = BILA,
				barva2 = ZLATA,
				pocet = 5,
				velikost = 0.8,
				rychlost = NumberRange.new(8, 13),
				zivot = NumberRange.new(0.6, 1),
				rozptyl = 20,
				tiha = 16,
			})
		end
	end)
end

function Efekty.start()
	local minuly: Stav? = nil
	local minulyCas = os.clock()
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		local stary = minuly
		-- Stav chodi jen po udalostech. Mezi nimi zlato v pokladne roste, proto ho dopocitame
		-- stejne jako Hud (prijem za sekundu, nejvys do stropu), at cislo sedi s tim, co pribylo.
		local ubehlo = os.clock() - minulyCas
		minuly = novy
		minulyCas = os.clock()
		if not stary then
			return -- prvni stav po prichodu: nic se nestalo, jen se nacetl profil
		end

		local levely: { [number]: number } = {}
		for _, tvor in stary.tvorove do
			levely[tvor.id] = tvor.level
		end
		for _, tvor in novy.tvorove do
			local predtim = levely[tvor.id]
			if predtim == nil then
				novyTvor(tvor)
			elseif tvor.level > predtim then
				povyseni(tvor)
			end
		end

		local driv: { [number]: Habitat } = {}
		for _, h in stary.habitaty do
			driv[h.id] = h
		end
		for _, h in novy.habitaty do
			local predtim = driv[h.id]
			if predtim == nil or h.uroven > predtim.uroven then
				habitatHotov(h.id, h.uroven)
			else
				local bylo = predtim.zlato
				if predtim.prijem and predtim.strop then
					bylo = math.max(bylo, math.min(predtim.strop, bylo + ubehlo * predtim.prijem))
				end
				-- Vyber pokladnu vynuluje. Mensi pokles (zaokrouhleni odhadu) neni vyber.
				if h.zlato < 1 and bylo - h.zlato >= 1 then
					zlatoVybrano(h.id, math.floor(bylo - h.zlato))
				end
			end
		end
	end)
end

return Efekty
