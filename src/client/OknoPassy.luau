--!strict
-- Okno Passes podle navrhu z Figmy (24. 12.): kazdy pass predvadi, co dela. Vejce s hodinami se lihne
-- dvakrat rychleji, mazlicek chyta dvojitou urodu, druhe hnizdo priskoci vedle prvniho a Collect All
-- stahne mince ze vsech stran. Cenu urcuje Roblox, nakup resi MarketplaceService.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Hrad = require(ReplicatedStorage.Shared.Hrad)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local OknoPassy = {}

local hrac = Players.LocalPlayer
local hex = Color3.fromHex
local W, H = 178, 196 -- velikost scenky na karte

type Hybat = (t: number) -> ()

-- Paprsky z kostek za scenkou, pomalu se toci. dalka = jak daleko za nimi je kamera.
local function paprsky(pohled: ViewportFrame, kamera: Camera, dalka: number, barva: Color3): Hybat
	Styl.zaoblit(pohled, 16) -- paprsky by jinak precnivaly pres kulate rohy karty
	local m = Instance.new("Model")
	m.Name = "Rays"
	for i = 0, 5 do
		local p = Scenka.kvadr(m, "Ray", 0, 0, 0, dalka * 0.045, dalka * 0.8, 0.1, barva)
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = CFrame.Angles(0, 0, i * math.pi / 6)
	end
	m.WorldPivot = CFrame.identity
	m.Parent = pohled
	return function(t: number)
		m:PivotTo(kamera.CFrame * CFrame.new(0, 0, -dalka) * CFrame.Angles(0, 0, t * 0.2))
	end
end

-- Vejce praska pod tikajicimi hodinami
local function rychle(scena: Frame, zare: Color3): Hybat
	local pohled, kamera = Scenka.pohled(scena, 26)
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 3, -13.5), Vector3.new(0, 1.7, 0))
	local svetlo = paprsky(pohled, kamera, 24, zare)
	Scenka.kvadr(pohled, "Base", 0, -0.35, 0, 4.2, 0.7, 3.4, hex("B5632C"))
	local vejce = Scenka.vejce(pohled, "blesk", 3.1)
	local herec = Scenka.tvor(pohled, "blesk", 1, 2.9)
	local hodiny = Obrazky.ikona(scena, "Cas", UDim2.fromOffset(34, 160), 48)
	hodiny.ZIndex = 5
	return function(t: number)
		svetlo(t)
		local c = t % 5
		hodiny.Rotation = (t * 2 % 1) * 360
		if vejce then
			-- Klepe se cim dal vic, pak z nej vyskoci mazlicek
			local sila = math.clamp(c / 2.2, 0, 1)
			local videt = c < 2.2
			vejce:PivotTo(CFrame.new(0, if videt then math.abs(math.sin(c * 9)) * 0.35 * sila else -30, 0) * CFrame.Angles(0, 0, math.sin(c * 26) * 0.16 * sila))
		end
		if herec then
			local u = c - 2.2
			local vyskok = if u < 0.6 then math.sin(math.clamp(u / 0.6, 0, 1) * math.pi) * 0.8 else 0
			Scenka.hrej(herec, CFrame.new(0, if u < 0 then -30 else vyskok, 0) * CFrame.Angles(0, 0.25 * math.sin(t), 0), Pohyb.nalada("radost", math.max(u, 0)))
		end
	end
end

-- Uroda pada mazlickovi do pusy po dvou
local function dvojite(scena: Frame, zare: Color3): Hybat
	local pohled, kamera = Scenka.pohled(scena, 26)
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 3, -13.5), Vector3.new(0, 2.1, 0))
	local svetlo = paprsky(pohled, kamera, 24, zare)
	Scenka.kvadr(pohled, "Base", 0, -0.35, 0, 5, 0.7, 3.4, hex("9C2F56"))
	local herec = Scenka.tvor(pohled, "priroda", 2, 3.2)
	local kusy: { Frame } = {}
	for i, klic in { "bobule", "bobule", "meloun", "meloun" } do
		local k = Obrazky.ikona(scena, klic, UDim2.fromOffset(0, 0), 34)
		k.ZIndex = 5
		kusy[i] = k
	end
	return function(t: number)
		svetlo(t)
		for i, k in kusy do
			local par = (i - 1) // 2
			local u = (t * 0.55 + par * 0.5) % 1
			local strana = if i % 2 == 0 then 1 else -1
			k.Position = UDim2.fromOffset(W / 2 + strana * (72 - 12 * u), 18 + 150 * u)
			k.Rotation = strana * u * 200
			k.Visible = u < 0.94
		end
		if herec then
			local zveka = (t * 0.55 * 2) % 1
			local poza = Pohyb.nalada("radost", t)
			poza.pusa = if zveka > 0.6 then 1 else 0.25 + 0.4 * math.abs(math.sin(t * 16))
			poza.hlava = Vector3.new(if zveka > 0.6 then 16 else 4, 0, 0)
			Scenka.hrej(herec, CFrame.new(0, 0, 0) * CFrame.Angles(0, 0.12 * math.sin(t * 2), 0), poza)
		end
	end
end

-- Vedle prvniho hnizda priskoci druhe
local function hnizdoNavic(scena: Frame, zare: Color3): Hybat
	local pohled, kamera = Scenka.pohled(scena, 28)
	local prvni = Hrad.nahledHnizda(Druhy.najit("ohnivy"), true)
	local druhe = Hrad.nahledHnizda(Druhy.najit("vodni"), true)
	local _, rozmer = prvni:GetBoundingBox()
	local krok = rozmer.X * 0.52
	prvni.Parent = pohled
	druhe.Parent = pohled
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, krok * 5.2, -krok * 8.6), Vector3.new(0, rozmer.Y * 0.12, 0))
	local svetlo = paprsky(pohled, kamera, krok * 16, zare)
	return function(t: number)
		svetlo(t)
		local c = t % 4.5
		local u = Scenka.pruzne(c / 0.45)
		local pryc = if c > 4.2 then (c - 4.2) / 0.3 else 0
		prvni:PivotTo(CFrame.new(krok, 0, 0) * CFrame.Angles(0, 0, math.sin(t * 2) * 0.02))
		druhe:PivotTo(CFrame.new(-krok, (1 - u) * 9 + pryc * 12, 0) * CFrame.Angles(0, 0, if c > 0.4 and c < 0.9 then math.sin(c * 40) * 0.06 else 0))
	end
end

-- Mince a uroda leti ze vsech stran k mazlickovi
local function sberVseho(scena: Frame, zare: Color3): Hybat
	local pohled, kamera = Scenka.pohled(scena, 26)
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 3, -13.5), Vector3.new(0, 1.9, 0))
	local svetlo = paprsky(pohled, kamera, 24, zare)
	Scenka.kvadr(pohled, "Base", 0, -0.35, 0, 5, 0.7, 3.4, hex("1C7A4B"))
	local herec = Scenka.tvor(pohled, "vzdusny", 2, 2.9)
	local kusy: { Frame } = {}
	for i = 1, 8 do
		local k = Obrazky.ikona(scena, if i % 4 == 0 then "dyne" else "Zlato", UDim2.fromOffset(0, 0), if i % 4 == 0 then 34 else 30)
		k.ZIndex = 5
		kusy[i] = k
	end
	return function(t: number)
		svetlo(t)
		local c = t % 3.2
		for i, k in kusy do
			local a = i / #kusy * math.pi * 2 + 0.3
			local u = math.clamp((c - 1.1 - i * 0.06) / 0.5, 0, 1)
			local dal = 1 - u * u
			local houpe = math.sin(t * 3 + i) * 3
			k.Position = UDim2.fromOffset(W / 2 + math.cos(a) * 74 * dal, 104 + math.sin(a) * 78 * dal + houpe * dal)
			k.Visible = u < 1
		end
		if herec then
			local radost = c > 1.5
			Scenka.hrej(herec, CFrame.new(0, if radost then math.abs(math.sin((c - 1.5) * 6)) * 0.45 else 0, 0), Pohyb.nalada(if radost then "radost" else "mava", c))
		end
	end
end

function OknoPassy.postavit(): () -> ()
	local okno = Okna.nove("Passy", "Passes", "Passy", Texty.PASSY, 184)
	local passy = {
		{ klic = "RYCHLE_LIHNUTI", znak = "x2", jmeno = Texty.PASS_RYCHLE_LIHNUTI, popis = Texty.PASS_RYCHLE_LIHNUTI_POPIS, nahore = hex("FFB347"), dole = hex("E06A2C"), scena = rychle },
		{ klic = "DVOJITE_JIDLO", znak = "x2", jmeno = Texty.PASS_DVOJITE_JIDLO, popis = Texty.PASS_DVOJITE_JIDLO_POPIS, nahore = hex("FF9DBB"), dole = hex("D9446F"), scena = dvojite },
		{ klic = "DRUHA_LIHEN", znak = "+1", jmeno = Texty.PASS_DRUHA_LIHEN, popis = Texty.PASS_DRUHA_LIHEN_POPIS, nahore = hex("C5ADFF"), dole = hex("7A55D0"), scena = hnizdoNavic },
		{ klic = "SBER_VSEHO", znak = "ALL", jmeno = Texty.PASS_SBER_VSEHO, popis = Texty.PASS_SBER_VSEHO_POPIS, nahore = hex("7DEBB3"), dole = hex("2FA468"), scena = sberVseho },
	}
	local hybat: { Hybat } = {}
	local obnovit: { () -> () } = {}
	for i, pass in passy do
		local id: number = (Config.PASSY :: { [string]: number })[pass.klic] or 0
		local karta = Styl.ram(okno.panel, pass.klic, 14 + (i - 1) * 184, 60, W, 328, Styl.VNITREK, 16)
		Scenka.prechod(karta, pass.dole:Lerp(Styl.KARTA, 0.15), pass.dole:Lerp(Styl.INK, 0.68))
		Styl.obtah(karta, Styl.INK, 2)
		local scena = Styl.ram(karta, "Scene", 0, 0, W, H, nil, 16)
		scena.BackgroundTransparency = 0
		scena.ClipsDescendants = true
		Scenka.prechod(scena, pass.nahore:Lerp(Styl.KARTA, 0.2), pass.dole:Lerp(Styl.INK, 0.35))
		table.insert(hybat, pass.scena(scena, pass.nahore:Lerp(pass.dole, 0.55)))
		Styl.nalepka(karta, W - 70, -9, 74, 29).Text = pass.znak -- co pass pridava
		local jmeno = Styl.text(karta, "Name", 8, 199, W - 16, 29, 22)
		Styl.obrys(jmeno, 2.2)
		jmeno.Text = pass.jmeno
		local popis = Styl.text(karta, "Info", 10, 229, W - 20, 42, 16)
		popis.TextWrapped = true
		popis.Text = pass.popis
		local kup = Styl.tlacitko(karta, "Buy", 12, 275, W - 24, 45, Styl.ZELENA, 20, "Fajfka", 24)

		local cena: number? = nil
		local nacteno = id == 0
		local function kreslit()
			local mam = hrac:GetAttribute("Pass_" .. pass.klic) == true
			local c = cena
			kup.napis.Text = if mam then Texty.PASS_MAM elseif c then Texty.cenaPassu(c) elseif nacteno then Texty.PASS_NEDOSTUPNY else "..."
			Styl.zapnout(kup, not mam and c ~= nil, Styl.ZELENA)
			local fajfka = kup.znak
			if fajfka then
				fajfka.Visible = mam
			end
			if mam then
				kup.t.BackgroundColor3 = Styl.MODRA
			end
		end
		table.insert(obnovit, kreslit)
		if id ~= 0 then
			task.spawn(function()
				local ok, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(id, Enum.InfoType.GamePass)
				end)
				if ok and typeof(info) == "table" and info.IsForSale and typeof(info.PriceInRobux) == "number" then
					cena = info.PriceInRobux
				end
				nacteno = true
				kreslit()
			end)
		end
		okno.prst(kup.t, function()
			if id ~= 0 and cena then
				MarketplaceService:PromptGamePassPurchase(hrac, id)
			end
		end, 1)
	end
	local function kreslitVse()
		for _, f in obnovit do
			f()
		end
	end
	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			kreslitVse()
		end
	end)
	RunService.RenderStepped:Connect(function()
		if okno.jeOtevrene() then
			local t = os.clock()
			for i, f in hybat do
				f(t + i * 0.8)
			end
		end
	end)
	return kreslitVse
end

return OknoPassy
