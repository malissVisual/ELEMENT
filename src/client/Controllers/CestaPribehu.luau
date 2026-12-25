--!strict
-- Cesta deseti pater v pruhu okna Battle (docs/Dungeony): devet tecek a na konci medailon strazce. Vyhrana patra jsou
-- zlata s fajfkou, dalsi pulzuje, zbytek je tmavy (strazce jako silueta). Nove vyhrane patro se pri pristim pohledu
-- rozsviti, strazce s prstencem a jiskrami. Nic nerozhoduje, jen kresli postup ze zpravy Stav.
-- CestaPribehu.klic je klic od strazce poskladany z dilu (zadny obrazek): zalozka krale a vysledek souboje.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Styl = require(script.Parent.Parent.Styl)

local CestaPribehu = {}

local rgb = Color3.fromRGB
local ZLATA_TMAVA = rgb(196, 132, 20)
local STIN = rgb(26, 12, 32) -- silueta strazce, ktery jeste ceka
local BILA = Color3.new(1, 1, 1)
-- Barva mista: Farmland, Blossom, Frost, kral
CestaPribehu.BARVY = { rgb(96, 190, 104), rgb(240, 138, 186), rgb(112, 200, 240), rgb(245, 132, 62) }

local TECKA, MEDAILON = 18, 32

type Znacka = { ram: Frame, mera: UIScale, obrys: UIStroke, fajfka: Frame, stred: number, prumer: number }

local function kruh(rodic: Instance, prumer: number, barva: Color3): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = UDim2.fromOffset(prumer, prumer)
	f.BackgroundColor3 = barva
	f.BorderSizePixel = 0
	f.Parent = rodic
	local roh = Instance.new("UICorner")
	roh.CornerRadius = UDim.new(1, 0)
	roh.Parent = f
	return f
end

-- Klic ve ctverci o strane `velikost`. mam = false je jen tmava klicova dirka stejneho tvaru.
function CestaPribehu.klic(rodic: GuiObject, stred: UDim2, velikost: number, barva: Color3, mam: boolean): Frame
	local f = Instance.new("Frame")
	f.Name = "Key"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = stred
	f.Size = UDim2.fromOffset(velikost, velikost)
	f.BackgroundTransparency = 1
	f.ZIndex = rodic.ZIndex
	f.Parent = rodic
	local kov = if mam then Styl.ZLATA else Styl.INK
	local function kus(x: number, y: number, w: number, h: number)
		local d = Instance.new("Frame")
		d.BackgroundColor3 = kov
		d.BorderSizePixel = 0
		d.Position = UDim2.fromScale(x, y)
		d.Size = UDim2.fromScale(w, h)
		d.ZIndex = f.ZIndex
		d.Parent = f
		Styl.zaoblit(d, 2)
	end
	kus(0.42, 0.42, 0.56, 0.16)
	kus(0.68, 0.5, 0.11, 0.28)
	kus(0.87, 0.5, 0.11, 0.22)
	local hlava = kruh(f, math.floor(velikost * 0.52), kov)
	hlava.Position = UDim2.fromScale(0.27, 0.5)
	hlava.ZIndex = f.ZIndex + 1
	local kamen = kruh(hlava, math.floor(velikost * 0.24), if mam then barva else barva:Lerp(Styl.INK, 0.55))
	kamen.Position = UDim2.fromScale(0.5, 0.5)
	kamen.ZIndex = f.ZIndex + 2
	return f
end

-- Vraci funkci, ktera prekresli cestu daneho mista podle posledniho vyhraneho patra.
function CestaPribehu.postavit(pruh: Frame, sirka: number): (dungeon: number, vyhrano: number) -> ()
	local vyska = pruh.Size.Y.Offset
	local vrstva = pruh.ZIndex + 1
	local mezera = (sirka - 8 - (Boj.PATER - 1) * TECKA - MEDAILON) / (Boj.PATER - 1)
	local function pas(jmeno: string, barva: Color3, z: number): Frame
		local f = Styl.ram(pruh, jmeno, 4 + TECKA / 2, vyska / 2 - 2, 0, 4, barva, 2)
		f.ZIndex = z
		return f
	end
	local cara = pas("Line", Styl.VYPNUTA, vrstva)
	local zlataCara = pas("Done", Styl.ZLATA, vrstva + 1)

	local znacky: { Znacka } = {}
	local x = 4
	for i = 1, Boj.PATER do
		local prumer = if i == Boj.PATER then MEDAILON else TECKA
		local ram = kruh(pruh, prumer, Styl.VNITREK)
		ram.Name = "Floor" .. i
		ram.Position = UDim2.fromOffset(x + prumer / 2, vyska / 2)
		ram.ZIndex = vrstva + 2
		local mera = Instance.new("UIScale")
		mera.Parent = ram
		local obrys = Instance.new("UIStroke")
		obrys.Parent = ram
		local fajfka = Obrazky.ikona(ram, "Fajfka", if i == Boj.PATER then UDim2.new(1, -5, 1, -5) else UDim2.fromScale(0.5, 0.5), 14)
		fajfka.ZIndex = vrstva + 5
		znacky[i] = { ram = ram, mera = mera, obrys = obrys, fajfka = fajfka, stred = x + prumer / 2, prumer = prumer }
		x += prumer + mezera
	end
	local strazce = znacky[Boj.PATER]
	local portret = Obrazky.misto(strazce.ram, UDim2.fromScale(0.5, 0.5), 28)
	portret.ZIndex = vrstva + 3
	cara.Size = UDim2.fromOffset(strazce.stred - znacky[1].stred, 4)

	local videl: { [number]: number } = {} -- misto -> patro, ktere uz cesta ukazala
	local ukazane = 0
	local pulzuje: Znacka? = nil

	local function rozsvitit(z: Znacka)
		z.mera.Scale = 0.6
		TweenService:Create(z.mera, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if z ~= strazce then
			return
		end
		local prstenec = kruh(pruh, z.prumer, rgb(255, 240, 170))
		prstenec.Position = z.ram.Position
		prstenec.BackgroundTransparency = 0.15
		prstenec.ZIndex = vrstva + 1
		TweenService:Create(prstenec, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(z.prumer * 2.8, z.prumer * 2.8), BackgroundTransparency = 1,
		}):Play()
		task.delay(0.85, prstenec.Destroy, prstenec)
		for k = 1, 8 do
			local uhel = (k / 8) * math.pi * 2
			local jiskra = kruh(pruh, 9, Styl.ZLATA)
			jiskra.Position = z.ram.Position
			jiskra.ZIndex = vrstva + 6
			TweenService:Create(jiskra, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = z.ram.Position + UDim2.fromOffset(math.cos(uhel) * z.prumer * 1.3, math.sin(uhel) * z.prumer),
				BackgroundTransparency = 1, Size = UDim2.fromOffset(4, 4),
			}):Play()
			task.delay(0.8, jiskra.Destroy, jiskra)
		end
	end

	-- Dalsi patro dycha, at je videt, kam hrac miri
	RunService.Heartbeat:Connect(function()
		local z = pulzuje
		if z and pruh.Visible then
			local vlna = (math.sin(os.clock() * 4.5) + 1) / 2
			z.mera.Scale = 1 + vlna * (if z == strazce then 0.1 else 0.25)
			z.obrys.Thickness = 2 + vlna * 1.5
		end
	end)

	return function(dungeon: number, vyhrano: number)
		local minule = videl[dungeon]
		if ukazane == dungeon and minule == vyhrano then
			return
		end
		local barva = CestaPribehu.BARVY[dungeon]
		if ukazane ~= dungeon then
			Obrazky.portret(portret, Boj.etapa(Boj.PATER * dungeon).druh, false, 3)
		end
		ukazane, videl[dungeon] = dungeon, vyhrano
		pulzuje = znacky[vyhrano + 1]
		for i, z in znacky do
			local ma, dalsi = i <= vyhrano, i == vyhrano + 1
			z.mera.Scale = 1
			z.fajfka.Visible = ma
			z.ram.BackgroundColor3 = if dalsi or (ma and z == strazce) then barva elseif ma then Styl.ZLATA else Styl.VNITREK:Lerp(barva, 0.22)
			z.obrys.Color = if dalsi then BILA elseif ma then (if z == strazce then Styl.ZLATA else ZLATA_TMAVA) else Styl.OKRAJ
			z.obrys.Thickness = if dalsi then 2 else 1.5
		end
		local pohled = portret:FindFirstChildOfClass("ViewportFrame")
		if pohled then
			pohled.ImageColor3 = if vyhrano >= Boj.PATER - 1 then BILA else STIN
		end
		zlataCara.Size = UDim2.fromOffset(if vyhrano >= 1 then znacky[vyhrano].stred - znacky[1].stred else 0, 4)
		if minule then
			for i = minule + 1, vyhrano do
				task.delay((i - minule - 1) * 0.18, rozsvitit, znacky[i])
			end
		end
	end
end

return CestaPribehu
