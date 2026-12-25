--!strict
-- Efekty ve svete (zadani autora 20. 12.: vizualni stranka). Jen na klientovi a jen na pohled:
-- poslouchame stav ze serveru, porovname ho s minulym a na miste udalosti vypustime castice.
--   vybrane zlato z habitatu  -> zlate jiskry a karticka "+N", ktera vystoupa nad habitat
--   novy nebo vylepseny habitat -> prstenec jisker po obvodu
-- Novy mazlicek ma scenu lihnuti u veze (Controllers/Lihnuti), krmeni, povyseni a dorustani do dalsi
-- faze se hraje ve vybehu podle zpravy Krmeni (Controllers/Krmeni).
-- O nicem nerozhoduje a nic neposila serveru. Zvuk k temto udalostem hraje Controllers/Zvuky.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Sit = require(ReplicatedStorage.Shared.Sit)
local Styl = require(script.Parent.Parent.Styl)

local hrac = Players.LocalPlayer

type Habitat = { id: number, uroven: number, zlato: number, prijem: number?, strop: number?, stavi: { nova: boolean }? }
type Stav = { habitaty: { Habitat } }

local Efekty = {}

local ZLATA = Styl.ZLATA
local BILA = Color3.fromRGB(255, 255, 255)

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

-- Karticka ve svete: tmava plocha, vlevo obrazek, vedle jedna veta; sirku urci text. Stejne vypadaji odmeny
-- a hlasky (cislo), prani mazlicka (Controllers/Prani) i cil novacka (Controllers/Prilet). Rozmery jsou v pixelech,
-- zblizka proto neni obri. Lezi uprostred tabule, ktera musi byt sirsi nez text.
local KARTICKA = 36
function Efekty.karticka(tabule: Instance, text: string, obrazek: string?): Frame
	local f = Styl.ram(tabule, "Plate", 0, 0, 0, KARTICKA, nil, Styl.ROH)
	Styl.podlozka(f)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.AutomaticSize = Enum.AutomaticSize.X
	local okraj = Instance.new("UIPadding")
	okraj.PaddingLeft = UDim.new(0, if text == "" then 5 elseif obrazek then 8 else 12)
	okraj.PaddingRight = UDim.new(0, if text == "" then 5 else 12)
	okraj.Parent = f
	Styl.rada(f, 8)
	if obrazek then
		Styl.znak(f, obrazek, 26, 1)
	end
	if text ~= "" then
		Styl.volnyText(f, "Value", KARTICKA, 19, nil, 2).Text = text
	end
	return f
end

-- Karticka, ktera vystoupa nad misto a smrskne se. trva = jak dlouho je videt, obrazek = ikona vlevo. Barvu
-- a sirku (_barva, _sirka) posila uz jen Controllers/Farmy. Jmeno Float nechava videt i Controllers/Zapas.
function Efekty.cislo(misto: Vector3, text: string, trva: number?, obrazek: string?)
	local doba = trva or 1.6
	local dil = kotva(misto, doba)
	local stitek = Instance.new("BillboardGui")
	stitek.Name = "Float"
	stitek.Size = UDim2.fromOffset(480, KARTICKA + 8)
	stitek.StudsOffsetWorldSpace = Vector3.zero
	stitek.AlwaysOnTop = true
	stitek.LightInfluence = 0
	stitek.MaxDistance = 140
	stitek.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	stitek.Adornee = dil
	local f = Efekty.karticka(stitek, text, obrazek)
	Styl.poskocit(f, 0.5)
	stitek.Parent = dil
	TweenService:Create(stitek, TweenInfo.new(doba - 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { StudsOffsetWorldSpace = Vector3.new(0, 5, 0) }):Play()
	task.delay(doba - 0.22, function()
		local mera = f:FindFirstChild("Pop")
		if mera then
			TweenService:Create(mera, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
		end
	end)
end

-- Jednorazove castice pouziva i Controllers/Farmy
function Efekty.castice(misto: Vector3, c: Castice)
	vypustit(kotva(misto, 2), c)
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
	Efekty.cislo(nad + Vector3.new(0, 1.5, 0), `+{Styl.kratce(kolik)}`, nil, "Zlato")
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

		local driv: { [number]: Habitat } = {}
		for _, h in stary.habitaty do
			driv[h.id] = h
		end
		for _, h in novy.habitaty do
			local predtim = driv[h.id]
			-- Nova stavba je hotova, az kdyz stavebnik odejde (Shared.Stavenist)
			local dostaveno = predtim ~= nil and predtim.stavi ~= nil and predtim.stavi.nova and h.stavi == nil
			if (predtim == nil and h.stavi == nil) or (predtim ~= nil and h.uroven > predtim.uroven) or dostaveno then
				habitatHotov(h.id, h.uroven)
			elseif predtim then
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
