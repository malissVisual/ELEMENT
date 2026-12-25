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
local Zivly = require(script.Parent.Zivly)

local OknoPassy = {}

local hrac = Players.LocalPlayer
local W, H = 178, 196 -- velikost scenky na karte

type Hybat = (t: number) -> ()

-- Kamera stejna pro vsechny mazlicky: tlapky na radku 164, usi pod nalepkou v pravem hornim rohu
local function jeviste(scena: Frame): ViewportFrame
	local stin = Styl.ram(scena, "Shadow", W / 2 - 48, 153, 96, 24, Styl.INK, 12)
	stin.BackgroundTransparency = 0.6
	stin.ZIndex = 0 -- nad obrazkem zivlu, pod scenkou
	local pohled, kamera = Scenka.pohled(scena, 26)
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 2.9, -12.6), Vector3.new(0, 2, 0))
	return pohled
end

-- Radost s otevrenyma ocima a usmevem. Pohyb.nalada("radost") oci zavira a na male karte vypada ospale.
local function vesely(t: number): Pohyb.Poza
	return {
		hlava = Vector3.new(4, 0, 7 * math.sin(t * 3)), kridla = 12 + 14 * math.sin(t * 7), ocas = 20 * math.sin(t * 8),
		tlapkaP = 0.4 * math.max(0, math.sin(t * 3)), tlapkaL = 0.4 * math.max(0, -math.sin(t * 3)),
	}
end

-- Vejce praska pod tikajicimi hodinami
local function rychle(scena: Frame): Hybat
	local pohled = jeviste(scena)
	local vejce = Scenka.vejce(pohled, "blesk", 3.3)
	local herec = Scenka.tvor(pohled, "blesk", 1, 3.2)
	local hodiny = Obrazky.ikona(scena, "Cas", UDim2.fromOffset(30, 164), 46)
	hodiny.ZIndex = 5
	return function(t: number)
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
			Scenka.hrej(herec, CFrame.new(0, if u < 0 then -30 else vyskok, 0) * CFrame.Angles(0, 0.25 * math.sin(t), 0), vesely(t))
		end
	end
end

-- Uroda leti mazlickovi do pusy po dvou, z kazde strany jedna
local function dvojite(scena: Frame): Hybat
	local herec = Scenka.tvor(jeviste(scena), "vodni", 2, 3.3)
	local kusy: { Frame } = {}
	for i, klic in { "bobule", "bobule", "meloun", "meloun" } do
		local k = Obrazky.ikona(scena, klic, UDim2.fromOffset(0, 0), 36)
		k.ZIndex = 5
		kusy[i] = k
	end
	return function(t: number)
		for i, k in kusy do
			local par = (i - 1) // 2
			local u = (t * 0.55 + par * 0.5) % 1
			local strana = if i % 2 == 0 then 1 else -1
			local velky = 36 * math.min(1, u * 6, (1 - u) * 4)
			k.Position = UDim2.fromOffset(W / 2 + strana * (68 - 62 * u * u), 72 + 30 * u - 14 * math.sin(u * math.pi))
			k.Size = UDim2.fromOffset(velky, velky)
			k.Rotation = strana * u * 120
		end
		if herec then
			-- Pusu otevre tesne pred soustem, chvilku zvyka a jinak se usmiva
			local c = (t * 0.55 * 2) % 1
			local poza = vesely(t)
			poza.pusa = if c > 0.75 then math.min(1, (c - 0.75) * 8) elseif c < 0.3 then 0.4 * math.abs(math.sin(c * 21)) else 0
			poza.hlava = Vector3.new(if c > 0.75 then 10 else 3, 0, 5 * math.sin(t * 3))
			Scenka.hrej(herec, CFrame.Angles(0, 0.12 * math.sin(t * 2), 0), poza)
		end
	end
end

-- Vedle prvniho hnizda priskoci druhe. Jen misky s vejci: kamenna rimsa z veze by je na male karte zakryla.
local RIMSA: { [string]: boolean } = { Ledge = true, Merlon = true, Moss = true, Ivy = true }
local function hnizdoNavic(scena: Frame): Hybat
	local pohled, kamera = Scenka.pohled(scena, 28)
	local function hnizdo(id: string): Model
		local m = Hrad.nahledHnizda(Druhy.najit(id), true)
		for _, dil in m:GetChildren() do
			if RIMSA[dil.Name] then
				dil:Destroy()
			end
		end
		m.Parent = pohled
		return m
	end
	local prvni, druhe = hnizdo("vodni"), hnizdo("priroda")
	local stred, rozmer = prvni:GetBoundingBox()
	-- Prvni vlevo vpredu, druhe vpravo o kus vzadu. Obe se vejdou do sirky karty i pod nalepku.
	local krok = rozmer.X * 0.4
	local cil = Vector3.new(0, stred.Position.Y + rozmer.Y * 0.18, 0)
	local dalka = (krok + rozmer.X / 2) * (H / W) * 1.08 / math.tan(math.rad(14))
	kamera.CFrame = CFrame.lookAt(cil + Vector3.new(0, 0.36, -1).Unit * dalka, cil)
	return function(t: number)
		local c = t % 4.5
		local u = Scenka.pruzne(c / 0.45)
		local pryc = if c > 4.2 then (c - 4.2) / 0.3 else 0
		prvni:PivotTo(CFrame.new(krok, 0, -krok * 0.6) * CFrame.Angles(0, 0, math.sin(t * 2) * 0.02))
		druhe:PivotTo(CFrame.new(-krok, (1 - u) * 9 + pryc * 12, krok * 0.6) * CFrame.Angles(0, 0, if c > 0.4 and c < 0.9 then math.sin(c * 40) * 0.06 else 0))
	end
end

-- Mince a uroda z obou stran leti k mazlickovi. Uhly: po trech na kazde strane, nad hlavou a pod nalepkou nic.
local SBER = {
	{ uhel = -48, klic = "Zlato" }, { uhel = -4, klic = "dyne" }, { uhel = 40, klic = "Zlato" },
	{ uhel = 228, klic = "Zlato" }, { uhel = 184, klic = "bobule" }, { uhel = 140, klic = "Zlato" },
}
local function sberVseho(scena: Frame): Hybat
	local herec = Scenka.tvor(jeviste(scena), "ohnivy", 2, 3.3)
	local kusy: { Frame } = {}
	for i, s in SBER do
		local k = Obrazky.ikona(scena, s.klic, UDim2.fromOffset(0, 0), 34)
		k.ZIndex = 5
		kusy[i] = k
	end
	return function(t: number)
		local c = t % 3.2
		for i, k in kusy do
			local a = math.rad(SBER[i].uhel)
			local u = math.clamp((c - 1.1 - i * 0.06) / 0.5, 0, 1)
			local dal = 1 - u * u
			local houpe = math.sin(t * 3 + i) * 3
			k.Position = UDim2.fromOffset(W / 2 + math.cos(a) * 68 * dal, 108 + (math.sin(a) * 58 + houpe) * dal)
			k.Visible = u < 1
		end
		if herec then
			local skok = if c > 1.5 then math.abs(math.sin((c - 1.5) * 6)) * 0.35 else 0
			Scenka.hrej(herec, CFrame.new(0, skok, 0), vesely(t))
		end
	end
end

function OknoPassy.postavit(): () -> ()
	local okno = Okna.nove("Passy", "Passes", "Passy", Texty.PASSY, 184)
	local passy = {
		{ klic = "RYCHLE_LIHNUTI", znak = "x2", jmeno = Texty.PASS_RYCHLE_LIHNUTI, popis = Texty.PASS_RYCHLE_LIHNUTI_POPIS, zivel = "Vzduch", scena = rychle },
		{ klic = "DVOJITE_JIDLO", znak = "x2", jmeno = Texty.PASS_DVOJITE_JIDLO, popis = Texty.PASS_DVOJITE_JIDLO_POPIS, zivel = "Zeme", scena = dvojite },
		{ klic = "DRUHA_LIHEN", znak = "+1", jmeno = Texty.PASS_DRUHA_LIHEN, popis = Texty.PASS_DRUHA_LIHEN_POPIS, zivel = "Ohen", scena = hnizdoNavic },
		{ klic = "SBER_VSEHO", znak = "ALL", jmeno = Texty.PASS_SBER_VSEHO, popis = Texty.PASS_SBER_VSEHO_POPIS, zivel = "Voda", scena = sberVseho },
	}
	local hybat: { Hybat } = {}
	local obnovit: { () -> () } = {}
	for i, pass in passy do
		local id: number = (Config.PASSY :: { [string]: number })[pass.klic] or 0
		local karta = Styl.ram(okno.panel, pass.klic, 14 + (i - 1) * 184, 60, W, 328, Styl.VNITREK, 16)
		local barva = (Druhy.BARVY_ELEMENTU :: { [string]: Color3 })[pass.zivel]
		Scenka.prechod(karta, Styl.KARTA:Lerp(barva, 0.17), Styl.VNITREK:Lerp(barva, 0.14))
		Styl.obtah(karta, Styl.OKRAJ, 2)
		local scena = Styl.ram(karta, "Scene", 0, 0, W, H, nil, 16)
		scena.BackgroundTransparency = 0
		scena.ClipsDescendants = true
		Zivly.karta(scena, pass.zivel, 16)
		table.insert(hybat, pass.scena(scena))
		Styl.nalepka(karta, W - 60, 8, 52, 22).Text = pass.znak -- co pass pridava
		local jmeno = Styl.text(karta, "Name", 8, 199, W - 16, 29, 22)
		Styl.obrys(jmeno, 2.2)
		jmeno.Text = pass.jmeno
		local popis = Styl.text(karta, "Info", 10, 229, W - 20, 42, 16)
		popis.TextWrapped = true
		popis.Text = pass.popis
		local kup = Styl.tlacitko(karta, "Buy", 12, 275, W - 24, 45, Styl.ZELENA, 20, "Fajfka", 24)

		local cena: number? = nil
		local nacteno = id == 0
		local brzy = id == 0 -- pass neexistuje, nebo se jeste neprodava
		local function kreslit()
			local mam = hrac:GetAttribute("Pass_" .. pass.klic) == true
			local c = cena
			kup.napis.Text = if mam then Texty.PASS_MAM elseif c then Texty.cenaPassu(c) elseif brzy then Texty.PASS_BRZY elseif nacteno then Texty.PASS_NEDOSTUPNY else "..."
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
				elseif ok then
					brzy = true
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
