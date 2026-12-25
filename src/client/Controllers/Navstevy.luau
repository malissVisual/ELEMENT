--!strict
-- Navstevy na klientovi (prototyp 24. 12., Config.PROTOTYP.NAVSTEVY). O vsem rozhoduje Systems/Navstevy.
--   host      nad menu ma pruh se srdci ostrova a tlacitky Harbor a Home, u srdicka vyzvu "Give a heart",
--             mazlicci ostrova mu po prijezdu zamavaji a poskoci
--   majitel   vidi nahore pruh, kdo prisel a kdo mu dal srdce, a jeho mazlicci hosta taky vitaji
--   doma      rozcestnik u hlavy mola otevira okno Islands (client/OknoNavstevy)
-- Vyzvy GiveHeart a Islands existuji jen u tohoto hrace, tlacitko k nim kresli Controllers/Pisen.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Pravidla = require(ReplicatedStorage.Shared.Navstevy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local HudLista = require(script.Parent.Parent.HudLista)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local OknoNavstevy = require(script.Parent.Parent.OknoNavstevy)
local Pruhy = require(script.Parent.Parent.Pruhy)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local Pozdrav = require(script.Parent.Pozdrav)
local Prochazka = require(script.Parent.Prochazka)
local Zvuky = require(script.Parent.Zvuky)

local Navstevy = {}

local hrac = Players.LocalPlayer
local T = Texty.NAVSTEVY
local RUZOVA, RUZOVA_SVETLA = Color3.fromHex("FF5C84"), Color3.fromHex("FFD0DC")
local PRUH_W, PRUH_H = 480, 56 -- vejde se i ostrov hrace s nejdelsim jmenem (20 znaku)
local VYDRZI = 5 -- sekund jeden pruh nahore
local DOHLED = 260 -- dal od kamery se srdce nestavi
local LETI, SRDCI = 1.7, 6

-- Model ostrova podle vlastnika (atribut VlastnikId)
local function ostrovHrace(userId: number): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if ostrovy then
		for _, model in ostrovy:GetChildren() do
			if model:IsA("Model") and model:GetAttribute("VlastnikId") == userId then
				return model
			end
		end
	end
	return nil
end

local function privitat(userId: number)
	local ostrov = ostrovHrace(userId)
	if ostrov then
		Pozdrav.vitat(ostrov)
		task.delay(2.5, Prochazka.oslava, ostrov:GetPivot().Position, 230, 1.6)
	end
end

-- Srdce vyleti nad srdickem ostrova a rozplynou se
local function vyletSrdci(userId: number)
	local ostrov = ostrovHrace(userId)
	local kamera = workspace.CurrentCamera
	if not ostrov or not kamera then
		return
	end
	local misto = Pravidla.mistoSrdce(ostrov:GetPivot()) * CFrame.new(0, 6, 0)
	if (misto.Position - kamera.CFrame.Position).Magnitude > DOHLED then
		return
	end
	Sceny.castice("IslandHeartBurst", misto.Position, {
		barva = RUZOVA, barva2 = RUZOVA_SVETLA, pocet = 26, velikost = 0.9, rychlost = NumberRange.new(8, 15),
		zivot = NumberRange.new(0.8, 1.4), rozptyl = 80, tiha = 12, brzda = 1,
	})
	local srdce: { Model } = {}
	for i = 1, SRDCI do
		local m = Pravidla.srdce(misto, 0.2)
		m.Name = "FlyingHeart"
		for _, d in m:GetChildren() do
			(d :: BasePart).CastShadow = false
		end
		m.Parent = workspace
		srdce[i] = m
	end
	local od = os.clock()
	local spojeni: RBXScriptConnection
	spojeni = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - od) / LETI
		if t >= 1 then
			spojeni:Disconnect()
			for _, m in srdce do
				m:Destroy()
			end
			return
		end
		for i, m in srdce do
			local uhel = i / SRDCI * 2 * math.pi
			local ven = (1 - (1 - t) * (1 - t)) * 2.6
			m:PivotTo(misto * CFrame.new(math.cos(uhel) * ven + 0.3 * math.sin(t * 9 + i), t * (5 + i % 3 * 1.4), math.sin(uhel) * ven * 0.5)
				* CFrame.Angles(0, 0.5 * math.sin(t * 7 + i), 0))
			local pruhlednost = math.clamp((t - 0.6) / 0.4, 0, 1)
			for _, d in m:GetChildren() do
				(d :: BasePart).Transparency = pruhlednost
			end
		end
	end)
	Prochazka.oslava(misto.Position, 120, 1.6)
end

-- Vyzva jen pro tohoto hrace. Lezi v neviditelnem dilu, ktery se premistuje.
local function vyzva(jmeno: string, dosah: number, akce: () -> ()): (Part, ProximityPrompt)
	local dil = Sceny.kotva(workspace, jmeno .. "Spot", Vector3.new(0, -500, 0))
	local v = Instance.new("ProximityPrompt")
	v.Name = jmeno
	v.HoldDuration = 0
	v.MaxActivationDistance = dosah
	v.RequiresLineOfSight = false
	v.Style = Enum.ProximityPromptStyle.Custom
	v.Enabled = false
	v.Parent = dil
	v.Triggered:Connect(akce)
	return dil, v
end

function Navstevy.start()
	if not Config.PROTOTYP.NAVSTEVY then
		return
	end
	OknoNavstevy.postavit()

	local gui = Instance.new("ScreenGui")
	gui.Name = "Visits"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = hrac:WaitForChild("PlayerGui")

	------------------------------------------------------------------------
	-- Hlasky nahore
	------------------------------------------------------------------------
	local ram = Styl.ram(gui, "Toast", 0, 0, 360, 60, Styl.PANEL, 10)
	Styl.podlozka(ram)
	Styl.stin(ram)
	local pruh = Pruhy.novy(gui, ram, 0)
	local obrazek = Obrazky.misto(ram, UDim2.fromOffset(31, 30), 38)
	local nadpis = Styl.text(ram, "Title", 60, 8, 288, 24, 20, Styl.TEXT, Enum.TextXAlignment.Left)
	local popis = Styl.text(ram, "Text", 60, 32, 288, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local function ohlasit(titul: string, radek: string, znak: string, zvuk: string?, pri: (() -> ())?)
		Pruhy.ohlasit(pruh, VYDRZI, function()
			nadpis.Text, popis.Text = titul, radek
			Obrazky.nastav(obrazek, znak)
			Styl.poskocit(obrazek, 1.7, 0.15)
			if zvuk then
				Zvuky.hrat(zvuk)
			end
			if pri then
				pri()
			end
		end, 60)
	end

	------------------------------------------------------------------------
	-- Pruh hosta nad menu
	------------------------------------------------------------------------
	local lista = Styl.ram(gui, "GuestBar", 0, 0, PRUH_W, PRUH_H, Styl.PANEL, 10)
	Styl.podlozka(lista)
	lista.AnchorPoint = Vector2.new(0.5, 1)
	lista.Visible = false
	lista.Active = true
	Styl.stin(lista)
	local mera = Instance.new("UIScale")
	mera.Parent = lista
	local srdicko = Obrazky.ikona(lista, "Krizeni", UDim2.fromOffset(30, 28), 36)
	local jmenoOstrova = Styl.text(lista, "Island", 58, 6, 218, 24, 19, Styl.TEXT, Enum.TextXAlignment.Left)
	local pocet = Styl.text(lista, "Hearts", 58, 30, 218, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local function tlacitkoCesty(jmeno: string, x: number, w: number, barva: Color3, napis: string, kam: string)
		local tl = Styl.tlacitko(lista, jmeno, x, 8, w, 40, barva, 19)
		tl.napis.Text = napis
		local function plout()
			Zvuky.hrat("klik")
			Sit.zprava("Cestovat"):FireServer(kam)
		end
		tl.t.Activated:Connect(plout)
		-- Prst ma na telefonu celou vysku pruhu: 58 bodu je i v meritku 0,77 aspon 44 px
		local plocha = Instance.new("TextButton")
		plocha.Name = "Hit"
		plocha.BackgroundTransparency = 1
		plocha.Text = ""
		plocha.AutoButtonColor = false
		plocha.Selectable = false
		plocha.Position = UDim2.fromOffset(0, -9)
		plocha.Size = UDim2.new(1, 0, 0, 58)
		plocha.ZIndex = 5
		plocha.Parent = tl.t
		plocha.Activated:Connect(plout)
	end
	tlacitkoCesty("Harbor", 288, 92, Styl.MODRA, T.doPristavu, "pristav")
	tlacitkoCesty("Home", 388, 84, Styl.ZELENA, T.domu, "domov")

	------------------------------------------------------------------------
	-- Vyzvy
	------------------------------------------------------------------------
	local function hostitel(): Player?
		local id = hrac:GetAttribute("Hostitel")
		return if typeof(id) == "number" then Players:GetPlayerByUserId(id) else nil
	end
	local mistoSrdce, vyzvaSrdce = vyzva("GiveHeart", Pravidla.DOSAH_VYZVY, function()
		local kdo = hostitel()
		if kdo then
			Sit.zprava("Navsteva"):FireServer("srdce", kdo.UserId)
		end
	end)
	local mistoOstrovu, vyzvaOstrovu = vyzva("Islands", 10, function()
		Okna.otevrit("Ostrovy")
	end)
	vyzvaOstrovu.ActionText = T.otevrit

	------------------------------------------------------------------------
	-- Zpravy ze serveru
	------------------------------------------------------------------------
	Sit.zprava("Navsteva").OnClientEvent:Connect(function(z: any)
		if z.akce == "okno" then
			OknoNavstevy.ukazat()
		elseif z.akce == "prisel" then
			ohlasit(T.prisel(z.jmeno), T.priselPopis, "Pristav", "level", function()
				privitat(hrac.UserId)
			end)
		elseif z.akce == "plno" then
			ohlasit(T.plno(z.jmeno), T.plnoPopis, "Krizeni")
		elseif z.akce == "zavreno" then
			ohlasit(T.zavreno(z.jmeno), T.zavrenoPopis, "Pristav")
		elseif z.akce == "srdce" then
			local srdci = T.srdci(Styl.kratce(z.srdci))
			if z.komu == hrac.UserId then
				-- Majitel srdce uvidi, az kdyz na nej ma cas (muze mit otevrene okno)
				ohlasit(T.dostal(z.jmenoHosta), T.odmena(z.zlatoMajitele, srdci), "Krizeni", "vyhra", function()
					vyletSrdci(z.komu)
				end)
				return
			end
			vyletSrdci(z.komu)
			if z.kdo == hrac.UserId then
				Zvuky.hrat("krmeni")
				Styl.poskocit(srdicko, 1.8)
				ohlasit(T.dal(z.jmenoMajitele), T.odmena(z.zlatoHosta, srdci), "Krizeni", "zlato")
			end
		end
	end)

	------------------------------------------------------------------------
	-- Kde hrac je: pruh hosta, vyzvy a uvitani
	------------------------------------------------------------------------
	local houpaSe: Model? = nil -- srdicko, ktere ceka na hosta
	local zaklad = CFrame.identity
	local function houpat(model: Model?)
		if model == houpaSe then
			return
		end
		local stare = houpaSe
		if stare and stare.Parent then
			stare:PivotTo(zaklad)
		end
		houpaSe = model
		if model then
			zaklad = model:GetPivot()
		end
	end
	local minule = 0
	RunService.Heartbeat:Connect(function()
		local model = houpaSe
		local t = os.clock()
		if model and model.Parent and t - minule >= 1 / 31 then
			minule = t
			model:PivotTo(zaklad * CFrame.new(0, 0.3 + 0.3 * math.sin(t * 3), 0) * CFrame.Angles(0, 0.45 * math.sin(t * 1.7), 0))
		end
	end)

	local bylU: number? = nil
	while true do
		local kdo = hostitel()
		local ostrov = if kdo then ostrovHrace(kdo.UserId) else nil
		local v = gui.AbsoluteSize
		local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
		mera.Scale = math.max(m, 0.77) -- tlacitka maji i na telefonu 44 px
		lista.Position = UDim2.new(0.5, 0, 0, HudLista.nahore(v) - 8) -- nad dolni listou
		if kdo then
			local srdci = kdo:GetAttribute("Srdce")
			jmenoOstrova.Text = Texty.ostrovHrace(kdo.DisplayName)
			pocet.Text = T.srdci(Styl.kratce(if typeof(srdci) == "number" then srdci else 0))
		end
		lista.Visible = kdo ~= nil and Okna.volno()
		-- Pisen podle toho zvedne tlacitko vyzvy (v bodech sveho meritka)
		local zvednout = if kdo then math.ceil((PRUH_H * mera.Scale + 8) / m) else nil
		if hrac:GetAttribute("PruhHosta") ~= zvednout then
			hrac:SetAttribute("PruhHosta", zvednout)
		end

		-- Srdicko
		local muze = false
		if kdo and ostrov and hrac:GetAttribute("MuzeSrdce") == true then
			mistoSrdce.CFrame = Pravidla.mistoSrdce(ostrov:GetPivot()) * CFrame.new(0, 3, 0)
			vyzvaSrdce.ActionText = T.datSrdce(kdo.DisplayName)
			local obsah = ostrov:FindFirstChild("Obsah")
			local sloupek = obsah and obsah:FindFirstChild("HeartPost")
			muze = sloupek ~= nil -- u novacka, ktery jeste nema vejce, srdicko nestoji
			local srdce = sloupek and sloupek:FindFirstChild("IslandHeart")
			houpat(if srdce and srdce:IsA("Model") then srdce else nil)
		else
			houpat(nil)
		end
		vyzvaSrdce.Enabled = muze

		-- Rozcestnik doma
		local doma = kdo == nil and hrac:GetAttribute("VPristavu") ~= true and hrac:GetAttribute("NaOstrove") == hrac:GetAttribute("Ostrov")
		local muj = if doma then ostrovHrace(hrac.UserId) else nil
		if muj then
			mistoOstrovu.CFrame = Pravidla.mistoRozcestniku(muj:GetPivot()) * CFrame.new(0, 1.5, 0)
		end
		local mujObsah = muj and muj:FindFirstChild("Obsah")
		vyzvaOstrovu.Enabled = mujObsah ~= nil and mujObsah:FindFirstChild("IslandSign") ~= nil

		-- Uvitani: chvili pocka, nez dorazi stavby ostrova
		local id = if kdo then kdo.UserId else nil
		if id ~= bylU then
			bylU = id
			if id then
				task.delay(1, function()
					if hrac:GetAttribute("Hostitel") == id then
						privitat(id)
					end
				end)
			end
		end
		task.wait(0.25)
	end
end

return Navstevy
