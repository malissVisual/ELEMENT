--!strict
-- Uvodni obraz (24. 12., vzhled podle zivlu). Zakryje svet, dokud ho klient nema postaveny: ctyri zivly s mazlicky,
-- zlate jmeno hry a dole pruh nacitani. Pak se obraz uprostred rozjede doleva a doprava.
--   init.client          Uvod.ukazat() jako uplne prvni vec, pri nacitani controlleru Uvod.postup()
--   Controllers/Prilet   rozhodne, kdy je svet pripraveny (Uvod.klid), a zavola Uvod.otevrit()
-- Kdyby se na otevreni zapomnelo (chyba v jinem modulu), otevre se zed po POJISTKA sekundach sama.
--
-- Atribut hrace "Prilet" (jen na klientovi, server ho nevidi):
--   "nacita"  obraz je pres celou obrazovku
--   "leti"    kamera leti nad ostrovem nebo se vraci k postave (Controllers/Prilet)
--   nil       hraje se
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Texty = require(ReplicatedStorage.Shared.Texty)
local Davky = require(script.Parent.Davky)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local Uvod = {}

Uvod.ATRIBUT = "Prilet"
Uvod.VRSTVA = "IntroCover" -- jmeno vrstvy: film (client/Sceny) ji neschovava

local POJISTKA = 25
local KROKU = 10 -- dilku v pruhu nacitani
local CAS_KROKU = 0.07 -- nejkratsi doba mezi dvema dilky
local ROZJEZD = 0.75
local W, H = 440, 64 -- karticka s pruhem nacitani

-- Klid: za jak dlouho po poslednim zaseknuti snimku nebo velke davce novych dilu je svet usazeny
local NOVYCH = 25 -- dilu za snimek
local FRONTA = 6 -- tolik obrazku a zvuku se smi stahovat dal
local FRONTA_NEJDELE = 5 -- potom uz se na stahovani neceka

local hrac = Players.LocalPlayer

type Zed = {
	gui: ScreenGui,
	leva: Frame,
	prava: Frame,
	mera: UIScale, -- jmeno hry
	meraPruhu: UIScale,
	vypln: Frame,
	chci: number,
	polozeno: number,
	otevira: boolean,
	spojeni: { RBXScriptConnection },
	od: number,
}
local zed: Zed? = nil
local klidOd = os.clock()

local ZIVLY = { "Ohen", "Voda", "Zeme", "Vzduch" }

-- Polovina obrazu a v ni dva mazlicci. Zrcadli se do scale, takze ctvrtiny sedi na kazde obrazovce.
local function polovina(gui: ScreenGui, jmeno: string, x: number, prvni: number): Frame
	local f = Styl.ram(gui, jmeno, 0, 0, 0, 0, Styl.INK)
	f.Position = UDim2.fromScale(x, 0)
	f.Size = UDim2.new(0.5, 1, 1, 0)
	f.Active = true -- klepnuti neprojde do sveta
	for i = 0, 1 do
		local pole = prvni + i
		-- Plna barva zivlu, dole tmavsi zem a mezi poli tmava cara, stejne jako jeviste v oknech
		local pruh = Styl.ram(f, "Element" .. pole, 0, 0, 0, 0)
		pruh.Position, pruh.Size = UDim2.fromScale(i * 0.5, 0), UDim2.fromScale(0.5, 1)
		Zivly.jeviste(pruh, ZIVLY[pole + 1], 0)
		if pole > 0 then
			local cara = Styl.ram(f, "Line" .. pole, 0, 0, 0, 0, Styl.INK)
			cara.Position, cara.Size = UDim2.new(i * 0.5, -4, 0, 0), UDim2.new(0, 8, 1, 0)
		end
		local m = Instance.new("ImageLabel")
		m.Name = "Pet" .. pole
		m.BackgroundTransparency = 1
		m.AnchorPoint = Vector2.new(0.5, 1)
		m.Position = UDim2.fromScale(0.24 + 0.5 * i, 0.87)
		m.Size = UDim2.fromScale(0.68, 0.47)
		m.ScaleType = Enum.ScaleType.Fit
		m.Image = Zivly.UVOD_PETI
		m.ImageRectOffset = Vector2.new(pole % 2 * 512, 356 + pole // 2 * 334)
		m.ImageRectSize = Vector2.new(512, 330)
		m.ZIndex = 2
		m.Parent = f
	end
	return f
end

local function polozit(z: Zed)
	z.polozeno += 1
	TweenService:Create(z.vypln, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.new(z.polozeno / KROKU, 0, 1, 0),
	}):Play()
end

local function zavrit(z: Zed)
	if zed == z then
		zed = nil
		Davky.zakryto(false)
		if hrac:GetAttribute(Uvod.ATRIBUT) == "nacita" then
			hrac:SetAttribute(Uvod.ATRIBUT, nil)
		end
	end
	for _, s in z.spojeni do
		s:Disconnect()
	end
	table.clear(z.spojeni)
end

-- Postavi zed. Vola se jednou, hned na zacatku klienta.
function Uvod.ukazat()
	if zed then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = Uvod.VRSTVA
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None -- i za vyrez telefonu a pod horni listu
	gui.DisplayOrder = 90 -- nad vsim, i nad filmem
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local leva = polovina(gui, "Left", 0, 0)
	local prava = polovina(gui, "Right", 0.5, 2)

	local nazev = Instance.new("ImageLabel")
	nazev.Name = "Logo"
	nazev.BackgroundTransparency = 1
	nazev.AnchorPoint = Vector2.new(0.5, 0.5)
	nazev.Position = UDim2.fromScale(0.5, 0.25)
	nazev.Size = UDim2.fromScale(0.7, 0.42)
	nazev.ScaleType = Enum.ScaleType.Fit
	nazev.Image = Zivly.UVOD_PETI
	nazev.ImageRectOffset = Vector2.new(142, 2)
	nazev.ImageRectSize = Vector2.new(740, 353)
	nazev.ZIndex = 3
	nazev.Parent = gui
	local mera = Instance.new("UIScale")
	mera.Parent = nazev

	-- Karticka: nahore veta, pod ni pruh
	local pruh = Styl.ram(gui, "Loading", 0, 0, W, H, nil, Styl.ROH)
	Styl.podlozka(pruh)
	Styl.deska(pruh, 12, 5)
	pruh.AnchorPoint = Vector2.new(0.5, 0.5)
	pruh.Position = UDim2.fromScale(0.5, 0.925)
	pruh.ZIndex = 4
	local meraPruhu = Instance.new("UIScale")
	meraPruhu.Parent = pruh
	local popis = Styl.text(pruh, "Hint", 16, 10, W - 32, 24, 19)
	popis.Text = Texty.UVOD.nacita
	local draha = Styl.ram(pruh, "Track", 16, H - 24, W - 32, 10, Styl.DRAHA, 5)
	local vypln = Styl.ram(draha, "Fill", 0, 0, 0, 10, Styl.ZELENA, 5)
	vypln.Size = UDim2.fromScale(0, 1)
	task.spawn(function()
		ContentProvider:PreloadAsync({ nazev })
	end)

	local z: Zed = {
		gui = gui, leva = leva, prava = prava, mera = mera, meraPruhu = meraPruhu, vypln = vypln,
		chci = 1, polozeno = 0, otevira = false, spojeni = {}, od = os.clock(),
	}
	zed = z
	klidOd = os.clock()
	Davky.zakryto(true)
	hrac:SetAttribute(Uvod.ATRIBUT, "nacita")

	local function prizpusobit()
		local v = gui.AbsoluteSize
		local kamera = workspace.CurrentCamera
		if v.X < 2 and kamera then
			v = kamera.ViewportSize
		end
		meraPruhu.Scale = math.clamp(math.min(v.X / 1000, v.Y / 560), 0.8, 1.8) -- na telefonu ma veta 15 px
	end
	prizpusobit()
	table.insert(z.spojeni, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit))

	-- Dilky do pruhu a mereni klidu
	local novych, prumer, posledniDilek = 0, 1 / 60, 0
	table.insert(z.spojeni, workspace.DescendantAdded:Connect(function()
		novych += 1
	end))
	table.insert(z.spojeni, RunService.Heartbeat:Connect(function(dt: number)
		local ted = os.clock()
		if novych > NOVYCH or dt > math.max(0.04, prumer * 1.9) or not Davky.hotovo() then
			klidOd = ted
		end
		novych = 0
		prumer += (math.min(dt, 0.1) - prumer) * 0.1
		if z.polozeno < z.chci and ted - posledniDilek >= CAS_KROKU then
			posledniDilek = ted
			polozit(z)
		end
	end))
	gui.Parent = hrac:WaitForChild("PlayerGui")
	task.delay(POJISTKA, function()
		if zed == z and not z.otevira then
			warn("[Uvod] zed se otevrela az pojistkou")
			Uvod.otevrit()
		end
	end)
end

-- Kolik je hotovo (0 az 1). Rada nikdy neubyva a posledni dilek pocka na otevreni.
function Uvod.postup(podil: number)
	local z = zed
	if z then
		z.chci = math.max(z.chci, math.clamp(math.floor(podil * KROKU), 1, KROKU - 1))
	end
end

-- Zakryva zed jeste svet?
function Uvod.bezi(): boolean
	return zed ~= nil
end

-- Jak dlouho uz se nic nestavi, nenacita a snimky jdou pravidelne (sekundy)
function Uvod.klid(): number
	local z = zed
	local ted = os.clock()
	if z and ted - z.od < FRONTA_NEJDELE and ContentProvider.RequestQueueSize > FRONTA then
		return 0
	end
	return ted - klidOd
end

-- Od zacatku pocitat klid znovu (kamera pod zdi prave skocila jinam)
function Uvod.odZnovu()
	klidOd = os.clock()
end

-- Dolozi radu a rozjede zed. naOdkryti se zavola prave jednou, kdyz se zacne rozjizdet (nebo hned, kdyz zed nestoji).
function Uvod.otevrit(naOdkryti: (() -> ())?)
	local z = zed
	if not z or z.otevira then
		if naOdkryti then
			naOdkryti()
		end
		return
	end
	z.otevira = true
	z.chci = KROKU
	-- Mazlicci bez textury jsou sedi, proto se nactou driv, nez hrac otevre prvni okno. Az ted: pri nacitani
	-- by plna fronta obrazku drzela uvodni obrazovku zavrenou (Uvod.klid).
	task.spawn(function()
		local modely = ReplicatedStorage.Shared:FindFirstChild("PetiModely")
		if modely then
			ContentProvider:PreloadAsync({ modely })
		end
	end)
	task.spawn(function()
		local konec = os.clock() + KROKU * CAS_KROKU + 0.3
		while z.polozeno < KROKU and os.clock() < konec do
			task.wait()
		end
		task.wait(0.28) -- posledni dilek dojede
		zavrit(z)
		if naOdkryti then
			task.spawn(naOdkryti)
		end
		if GuiService.ReducedMotionEnabled then
			-- Bez pohybu: zed jen zmizi
			z.gui:Destroy()
			return
		end
		for _, m in { z.mera, z.meraPruhu } do
			TweenService:Create(m, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.02 }):Play()
		end
		local popis = TweenInfo.new(ROZJEZD, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
		TweenService:Create(z.leva, popis, { Position = UDim2.fromScale(-0.52, 0) }):Play()
		TweenService:Create(z.prava, popis, { Position = UDim2.fromScale(1.02, 0) }):Play()
		z.leva.Active = false
		z.prava.Active = false
		task.wait(ROZJEZD + 0.05)
		z.gui:Destroy()
	end)
end

return Uvod
