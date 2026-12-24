--!strict
-- Podoba naucenych utoku (Shared.Utoky, pole `jak`): strela, padajici kamen, vlna po zemi, bublina stitu,
-- stoupajici krizky leceni a zare posily. Pouziva ji souboj (Controllers/Zapas) i cviceni v doju
-- (Controllers/Dojo). Vsechno je jen na tomto klientovi a samo zmizi.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local UtokEfekt = {}

local BILA = Color3.new(1, 1, 1)
UtokEfekt.OBECNA = Color3.fromRGB(255, 226, 150) -- utok bez zivlu
UtokEfekt.LECENI = Color3.fromRGB(110, 232, 140)
UtokEfekt.STIT = Color3.fromRGB(122, 214, 255)
UtokEfekt.POSILA = Color3.fromRGB(255, 170, 60)

local function dil(misto: Vector3, velikost: Vector3, barva: Color3, tvar: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = "AttackEffect"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = tvar or Enum.PartType.Block
	p.Material = Enum.Material.Neon
	p.Color = barva
	p.Size = velikost
	p.Position = misto
	p.Parent = workspace
	return p
end

local function posunout(p: Part, trva: number, cil: { [string]: any }, styl: Enum.EasingStyle?, smer: Enum.EasingDirection?)
	TweenService:Create(p, TweenInfo.new(trva, styl or Enum.EasingStyle.Quad, smer or Enum.EasingDirection.Out), cil):Play()
	Debris:AddItem(p, trva + 0.05)
end

-- Vyletne castice z jednoho mista
function UtokEfekt.jiskry(misto: Vector3, barva: Color3, pocet: number, velikost: number, rychlost: number, tiha: number)
	local p = dil(misto, Vector3.one * 0.2, barva)
	p.Transparency = 1
	Debris:AddItem(p, 1.4)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Color = ColorSequence.new(barva, barva:Lerp(BILA, 0.5))
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, velikost), NumberSequenceKeypoint.new(1, 0) })
	zdroj.Lifetime = NumberRange.new(0.35, 0.8)
	zdroj.Speed = NumberRange.new(rychlost * 0.5, rychlost)
	zdroj.EmissionDirection = Enum.NormalId.Top
	zdroj.SpreadAngle = Vector2.new(180, 180)
	zdroj.Acceleration = Vector3.new(0, -tiha, 0)
	zdroj.LightEmission = 0.6
	zdroj.Rate = 0
	zdroj.Parent = p
	zdroj:Emit(pocet)
end

-- Kruh, ktery se rozbehne po zemi
function UtokEfekt.vlna(zem: Vector3, barva: Color3, polomer: number)
	local p = dil(zem + Vector3.new(0, 0.12, 0), Vector3.new(0.2, 1, 1), barva, Enum.PartType.Cylinder)
	p.CFrame = CFrame.new(p.Position) * CFrame.Angles(0, 0, math.pi / 2)
	p.Transparency = 0.25
	posunout(p, 0.45, { Size = Vector3.new(0.2, polomer * 2, polomer * 2), Transparency = 1 })
end

-- Utok na dalku. od, kam = stred tela utocnika a cile, zem = zem pod cilem. Vraci, za kolik sekund dopadne.
function UtokEfekt.strela(jak: string, od: Vector3, kam: Vector3, zem: Vector3, barva: Color3): number
	if jak == "silny" then
		-- Velky kamen spadne shora
		local p = dil(kam + Vector3.new(0, 7, 0), Vector3.one * 0.6, barva)
		p.CFrame *= CFrame.Angles(0.5, 0.4, 0.2)
		TweenService:Create(p, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.one * 2.2 }):Play()
		task.delay(0.24, function()
			posunout(p, 0.2, { CFrame = CFrame.new(kam) * CFrame.Angles(2, 1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
		task.delay(0.44, function()
			UtokEfekt.vlna(zem, barva, 4.5)
			UtokEfekt.jiskry(kam, barva, 26, 0.7, 18, 30)
		end)
		return 0.44
	elseif jak == "omraceni" then
		-- Vlny bezi po zemi k cili
		local start = Vector3.new(od.X, zem.Y, od.Z)
		for i = 0, 2 do
			task.delay(i * 0.1, function()
				UtokEfekt.vlna(start:Lerp(zem, i / 2), barva, 1.4 + i)
			end)
		end
		task.delay(0.3, function()
			UtokEfekt.jiskry(kam, barva, 16, 0.5, 14, 6)
		end)
		return 0.3
	elseif jak == "vic" then
		-- Rychly sikmy sek
		local p = dil(kam, Vector3.new(0.18, 0.18, 0.4), barva:Lerp(BILA, 0.4))
		local sklon = math.random() * math.pi
		p.CFrame = CFrame.lookAt(kam, od) * CFrame.Angles(0, 0, sklon)
		posunout(p, 0.16, { Size = Vector3.new(0.12, 4, 0.4), Transparency = 0.6 })
		return 0.06
	end
	-- "horeni", "stit" a ostatni: koule leti od utocnika k cili
	local p = dil(od, Vector3.one * 0.9, barva, Enum.PartType.Ball)
	posunout(p, 0.26, { Position = kam, Size = Vector3.one * 1.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.26, function()
		UtokEfekt.jiskry(kam, barva, if jak == "horeni" then 24 else 10, 0.6, 10, -8)
	end)
	return 0.26
end

-- Leceni: zelene krizky stoupaji kolem tela
function UtokEfekt.leceni(stred: Vector3, polomer: number)
	for i = 1, 6 do
		local uhel = i / 6 * math.pi * 2
		local kde = stred + Vector3.new(math.cos(uhel) * polomer, -polomer * 0.5, math.sin(uhel) * polomer)
		for k = 0, 1 do
			local p = dil(kde, if k == 0 then Vector3.new(0.55, 0.18, 0.12) else Vector3.new(0.18, 0.55, 0.12), UtokEfekt.LECENI)
			posunout(p, 0.6 + i * 0.05, { Position = kde + Vector3.new(0, polomer * 1.6 + 1, 0), Transparency = 1 })
		end
	end
	UtokEfekt.jiskry(stred, UtokEfekt.LECENI, 14, 0.45, 5, -6)
end

-- Posila: oranzovy sloup a jiskry nahoru
function UtokEfekt.posila(zem: Vector3, polomer: number)
	local p = dil(zem + Vector3.new(0, polomer, 0), Vector3.new(polomer * 2.4, polomer * 2, polomer * 2.4), UtokEfekt.POSILA)
	p.Material = Enum.Material.ForceField
	posunout(p, 0.6, { Size = Vector3.new(polomer * 1.4, polomer * 4, polomer * 1.4), Position = zem + Vector3.new(0, polomer * 2, 0), Transparency = 1 })
	UtokEfekt.vlna(zem, UtokEfekt.POSILA, polomer * 1.8)
	UtokEfekt.jiskry(zem + Vector3.new(0, polomer, 0), UtokEfekt.POSILA, 18, 0.5, 9, -14)
end

-- Bublina stitu. Zustava, dokud ji volajici nesmaze pres UtokEfekt.prasknout.
function UtokEfekt.bublina(stred: Vector3, prumer: number): Part
	local p = dil(stred, Vector3.one * 0.5, UtokEfekt.STIT, Enum.PartType.Ball)
	p.Name = "AttackShield"
	p.Material = Enum.Material.ForceField
	TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.one * prumer }):Play()
	return p
end

function UtokEfekt.prasknout(p: Part)
	UtokEfekt.jiskry(p.Position, UtokEfekt.STIT, 16, 0.5, 12, 10)
	posunout(p, 0.15, { Size = p.Size * 1.3, Transparency = 1 })
end

return UtokEfekt
