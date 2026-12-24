--!strict
-- Pruh cesty pribehem v okne Battle (napad autora N6, 20. 12.: "aby byl videt postup a cil").
-- Trinact znacek v rade podle Boj.etapa: zkousky jsou male tecky, strazci a kral medailony s portretem
-- druhu. Vyhrane jsou zlate s fajfkou, dalsi etapa pulzuje, zbytek je tmave vinovy (strazce jako tmava silueta
-- se zamkem). Kdyz hrac vyhraje novou etapu, znacka se pri pristim pohledu na pruh rozsviti; u strazce
-- s vetsim efektem (prstenec a jiskry). Pruh nic nerozhoduje, jen kresli cislo `patro` ze zpravy Stav.
-- Kdyz se znacky do sirky nevejdou, zmensuji se tecky a mezery, texty pod pruhem zustavaji.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Obrazky = require(script.Parent.Parent.Obrazky)

local CestaPribehu = {}

local rgb = Color3.fromRGB
local ZLATA = rgb(255, 200, 40)
local ZLATA_TMAVA = rgb(196, 132, 20)
local SEDA = rgb(96, 62, 108)
local SEDA_CARA = rgb(66, 34, 74)
local CEKA_OKRAJ = rgb(138, 98, 62)
local STIN = rgb(26, 12, 32) -- silueta strazce, ktery jeste ceka
local TMAVA = rgb(21, 36, 61)
local ZELENA = rgb(36, 173, 105)
local BILA = Color3.new(1, 1, 1)
-- Barva kapitoly: Farmland, Blossom, Frost, The Old Tower
local KAPITOLY = { rgb(96, 190, 104), rgb(240, 138, 186), rgb(112, 200, 240), rgb(245, 132, 62) }

CestaPribehu.VYSKA = 40 -- vyska pruhu v bodech navrhu

type Znacka = {
	ram: Frame,
	mera: UIScale,
	obrys: UIStroke,
	portret: Frame?,
	odznak: Frame?, -- kolecko s fajfkou nebo zamkem u medailonu
	odznakZnak: Frame?,
	koruny: TextLabel?, -- pocet korun z odvet v odznaku krale
	fajfka: Frame?, -- fajfka v tecce
	strazce: boolean,
	kapitola: number,
	stred: number, -- stred znacky od leveho okraje pruhu (body navrhu)
}

-- Velikosti znacek pro danou sirku: nejdriv se zmensuji mezery, potom tecky, nakonec medailony
local function rozmery(sirka: number): (number, number, number, number)
	local tecek, strazcu = 0, 0
	for i = 1, Boj.POCET_PATER do
		local e = Boj.etapa(i)
		if e.kral then
			continue
		elseif e.strazce then
			strazcu += 1
		else
			tecek += 1
		end
	end
	local tecka, medailon, kral = 16, 36, 40
	local function mezera(): number
		return (sirka - 8 - tecek * tecka - strazcu * medailon - kral) / (Boj.POCET_PATER - 1)
	end
	while mezera() < 5 and tecka > 7 do
		tecka -= 1
	end
	while mezera() < 5 and medailon > 22 do
		medailon -= 2
		kral -= 2
	end
	return tecka, medailon, kral, math.max(mezera(), 1)
end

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

-- Portret jako silueta (cekajici strazce) nebo v barvach
local function obarvitPortret(portret: Frame, silueta: boolean)
	local pohled = portret:FindFirstChildOfClass("ViewportFrame")
	if pohled then
		pohled.ImageColor3 = if silueta then STIN else BILA
	end
end

-- rodic = vyber bojovnika v okne Battle, sirka = jeho sirka v bodech navrhu.
-- Vraci ramecek pruhu a funkci, ktera prekresli pruh podle posledni vyhrane etapy.
-- korun = koruny z odvet krale (Boj.KORUN): cislo v odznaku krale, medailon se po nove korune rozsviti.
function CestaPribehu.postavit(rodic: Frame, sirka: number): (Frame, (vyhrano: number, korun: number?) -> ())
	local pruh = Instance.new("Frame")
	pruh.Name = "StoryPath"
	pruh.Size = UDim2.new(1, 0, 0, CestaPribehu.VYSKA)
	pruh.BackgroundTransparency = 1
	pruh.Parent = rodic

	local tecka, medailon, kral, mezera = rozmery(sirka)
	pruh:SetAttribute("Dot", tecka)
	pruh:SetAttribute("Medallion", medailon)
	local cara = Instance.new("Frame")
	cara.Name = "Line"
	cara.AnchorPoint = Vector2.new(0, 0.5)
	cara.BackgroundColor3 = SEDA_CARA
	cara.BorderSizePixel = 0
	cara.Parent = pruh
	local zlataCara = Instance.new("Frame")
	zlataCara.Name = "Done"
	zlataCara.AnchorPoint = Vector2.new(0, 0.5)
	zlataCara.BackgroundColor3 = ZLATA
	zlataCara.BorderSizePixel = 0
	zlataCara.ZIndex = 2
	zlataCara.Parent = pruh

	local znacky: { Znacka } = {}
	local x = 4
	for i = 1, Boj.POCET_PATER do
		local e = Boj.etapa(i)
		local prumer = if e.kral then kral elseif e.strazce then medailon else tecka
		local ram = kruh(pruh, prumer, SEDA)
		ram.Name = "Stage" .. i
		ram.Position = UDim2.new(0, x + prumer / 2, 0.5, 0)
		ram.ZIndex = 3
		local mera = Instance.new("UIScale")
		mera.Parent = ram
		local obrys = Instance.new("UIStroke")
		obrys.Thickness = 0
		obrys.Color = ZLATA_TMAVA
		obrys.Parent = ram
		local z: Znacka = { ram = ram, mera = mera, obrys = obrys, strazce = e.strazce, kapitola = e.kapitola, stred = x + prumer / 2 }
		if e.strazce then
			local portret = Obrazky.misto(ram, UDim2.fromScale(0.5, 0.5), math.floor(prumer * 0.82))
			portret.ZIndex = 4
			Obrazky.portret(portret, e.druh, false)
			z.portret = portret
			local velikostOdznaku = math.max(13, math.floor(prumer * 0.44))
			local odznak = kruh(ram, velikostOdznaku, Color3.new(1, 1, 1))
			odznak.Name = "Badge"
			odznak.Position = UDim2.new(1, -4, 1, -4)
			odznak.ZIndex = 6
			z.odznak = odznak
			local znak = Obrazky.misto(odznak, UDim2.fromScale(0.5, 0.5), velikostOdznaku - 4)
			znak.ZIndex = 7
			z.odznakZnak = znak
			if e.kral then
				local koruna = Obrazky.ikona(ram, "Koruna", UDim2.new(0.5, 0, 0, 1), math.floor(prumer * 0.5))
				koruna.Name = "Crown"
				koruna.ZIndex = 6
				local pocet = Instance.new("TextLabel")
				pocet.Name = "Crowns"
				pocet.Size = UDim2.fromScale(1, 1)
				pocet.BackgroundTransparency = 1
				pocet.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
				pocet.TextScaled = true
				pocet.TextColor3 = TMAVA
				pocet.Text = ""
				pocet.Visible = false
				pocet.ZIndex = 8
				pocet.Parent = odznak
				z.koruny = pocet
			end
		else
			local fajfka = Obrazky.ikona(ram, "Fajfka", UDim2.fromScale(0.5, 0.5), math.max(6, tecka - 4))
			fajfka.Name = "Check"
			fajfka.ZIndex = 4
			fajfka.Visible = false
			z.fajfka = fajfka
		end
		znacky[i] = z
		x += prumer + mezera
	end
	cara.Position = UDim2.new(0, znacky[1].stred, 0.5, 0)
	cara.Size = UDim2.fromOffset(znacky[#znacky].stred - znacky[1].stred, 4)
	zlataCara.Position = cara.Position
	zlataCara.Size = UDim2.fromOffset(0, 4)

	local cil = 0 -- posledni vyhrana etapa podle serveru
	local videl: number? = nil -- posledni vyhrana etapa, kterou pruh uz ukazal
	local korun = 0 -- koruny z odvet krale podle serveru
	local videlKorun: number? = nil -- kolik korun pruh uz ukazal
	local pulzuje: Znacka? = nil

	local function nakreslit(i: number, vyhrano: number)
		local z = znacky[i]
		local barva = KAPITOLY[z.kapitola] or SEDA
		local stav = if i <= vyhrano then "vyhrano" elseif i == vyhrano + 1 then "dalsi" else "ceka"
		z.ram:SetAttribute("State", stav)
		if stav == "vyhrano" then
			z.ram.BackgroundColor3 = if z.strazce then barva else ZLATA
			z.obrys.Color = if z.strazce then ZLATA else ZLATA_TMAVA
			z.obrys.Thickness = if z.strazce then 3 else 1.5
		elseif stav == "dalsi" then
			z.ram.BackgroundColor3 = barva
			z.obrys.Color = BILA
			z.obrys.Thickness = 2
		else
			-- Cekajici etapa je vinova s nadechem barvy sve kapitoly, at je videt, kde zacina dalsi ostrov
			z.ram.BackgroundColor3 = SEDA:Lerp(barva, 0.22)
			z.obrys.Color = CEKA_OKRAJ
			z.obrys.Thickness = 1.5
		end
		if z.portret then
			obarvitPortret(z.portret, stav == "ceka")
		end
		if z.odznak and z.odznakZnak then
			z.odznak.Visible = stav ~= "dalsi"
			z.odznak.BackgroundColor3 = if stav == "vyhrano" then ZELENA else Color3.new(1, 1, 1)
			Obrazky.nastav(z.odznakZnak, if stav == "vyhrano" then "Fajfka" else "Zamek")
			-- Kral s korunami z odvet: misto fajfky zlaty odznak s jejich poctem
			local pocet = z.koruny
			if pocet then
				local sKorunami = stav == "vyhrano" and korun > 0
				pocet.Visible = sKorunami
				pocet.Text = tostring(korun)
				z.odznakZnak.Visible = not sKorunami
				if sKorunami then
					z.odznak.BackgroundColor3 = ZLATA
				end
			end
		end
		if z.fajfka then
			z.fajfka.Visible = stav == "vyhrano"
		end
		if stav ~= "dalsi" then
			z.mera.Scale = 1
		end
	end

	local function vsechno(vyhrano: number)
		for i = 1, #znacky do
			nakreslit(i, vyhrano)
		end
		pulzuje = znacky[vyhrano + 1]
		-- Po dohrani pribehu dycha kral, dokud ma hrac o jakou korunu hrat
		local kral = znacky[#znacky]
		local odveta = vyhrano >= #znacky and korun < Boj.KORUN
		kral.ram:SetAttribute("Rematch", odveta)
		if odveta then
			pulzuje = kral
		end
		zlataCara.Size = UDim2.fromOffset(if vyhrano >= 1 then znacky[math.min(vyhrano, #znacky)].stred - znacky[1].stred else 0, 4)
	end

	-- Znacka poskoci; u strazce se k tomu rozbehne prstenec a rozleti se jiskry
	local function rozsvitit(z: Znacka)
		z.mera.Scale = 0.6
		TweenService:Create(z.mera, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if not z.strazce then
			return
		end
		local prumer = z.ram.Size.X.Offset
		local prstenec = kruh(pruh, prumer, rgb(255, 240, 170))
		prstenec.Name = "Flash"
		prstenec.Position = z.ram.Position
		prstenec.BackgroundTransparency = 0.15
		prstenec.ZIndex = 2
		local dobaPrstence = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(prstenec, dobaPrstence, { Size = UDim2.fromOffset(prumer * 2.8, prumer * 2.8), BackgroundTransparency = 1 }):Play()
		task.delay(0.85, prstenec.Destroy, prstenec)
		for k = 1, 8 do
			local uhel = (k / 8) * math.pi * 2
			local jiskra = kruh(pruh, 9, ZLATA)
			jiskra.Name = "Spark"
			jiskra.Position = z.ram.Position
			jiskra.ZIndex = 8
			local kam = UDim2.new(0, z.stred + math.cos(uhel) * prumer * 1.3, 0.5, math.sin(uhel) * prumer)
			TweenService:Create(jiskra, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = kam,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(4, 4),
			}):Play()
			task.delay(0.8, jiskra.Destroy, jiskra)
		end
	end

	local function ukazat()
		local minule = videl
		local minuleKorun = videlKorun
		videlKorun = korun
		pruh:SetAttribute("Crowns", korun)
		if minule == nil or cil <= minule then
			videl = cil
			vsechno(cil)
			-- Nova koruna z odvety: medailon krale se rozsviti jako po vyhre nad strazcem
			if minule ~= nil and minuleKorun ~= nil and korun > minuleKorun then
				rozsvitit(znacky[#znacky])
				pruh:SetAttribute("Crowned", korun) -- pro kontrolu v Play
			end
			return
		end
		-- Postup od minuleho pohledu: nove vyhrane znacky se rozsviti jedna po druhe
		local od = minule + 1
		videl = cil
		vsechno(cil)
		for i = od, math.min(cil, #znacky) do
			local z = znacky[i]
			task.delay((i - od) * 0.18, function()
				if z.ram.Parent then
					rozsvitit(z)
				end
			end)
		end
		pruh:SetAttribute("Lit", cil) -- pro kontrolu v Play: ktera etapa se naposledy rozsvitila
	end

	local function jeVidet(): boolean
		local prvek: Instance? = pruh
		while prvek and prvek:IsA("GuiObject") do
			if not prvek.Visible then
				return false
			end
			prvek = prvek.Parent
		end
		return true
	end

	-- Dalsi etapa dycha, at je videt, kam hrac miri
	RunService.Heartbeat:Connect(function()
		local z = pulzuje
		if z and pruh.Visible and rodic.Visible then
			local vlna = (math.sin(os.clock() * 4.5) + 1) / 2
			if z.ram:GetAttribute("State") == "dalsi" then
				z.mera.Scale = 1 + vlna * (if z.strazce then 0.1 else 0.3)
				z.obrys.Thickness = 2 + vlna * 1.5
			elseif z.ram:GetAttribute("Rematch") == true then
				z.mera.Scale = 1 + vlna * 0.08
				z.obrys.Thickness = 3 + vlna * 1.5
			end
		end
	end)

	-- Souboj vyber schova: postup se ukaze, az se hrac po Continue vrati na vyber
	rodic:GetPropertyChangedSignal("Visible"):Connect(function()
		if rodic.Visible and (cil ~= videl or korun ~= videlKorun) then
			ukazat()
		end
	end)

	return pruh, function(vyhrano: number, korunHrace: number?)
		cil = math.clamp(vyhrano, 0, Boj.POCET_PATER)
		korun = math.clamp(korunHrace or 0, 0, Boj.KORUN)
		if videl == nil or jeVidet() then
			ukazat()
		end
	end
end

return CestaPribehu
