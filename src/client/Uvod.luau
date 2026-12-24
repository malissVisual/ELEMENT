--!strict
-- Uvodni zed z kostek (24. 12., autor: "prilet na zacatku se seka"). Zakryje svet, dokud ho klient nema postaveny:
-- jmeno hry z kostek a pod nim rada, do ktere pribyvaji zlate kostky. Pak se zed ve spare rozjede nahoru a dolu.
--   init.client          Uvod.ukazat() jako uplne prvni vec, pri nacitani controlleru Uvod.postup()
--   Controllers/Prilet   rozhodne, kdy je svet pripraveny (Uvod.klid), a zavola Uvod.otevrit()
-- Kdyby se na otevreni zapomnelo (chyba v jinem modulu), otevre se zed po POJISTKA sekundach sama.
--
-- Atribut hrace "Prilet" (jen na klientovi, server ho nevidi):
--   "nacita"  zed je pres celou obrazovku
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

local Uvod = {}

Uvod.ATRIBUT = "Prilet"
Uvod.VRSTVA = "IntroCover" -- jmeno vrstvy: film (client/Sceny) ji neschovava

local POJISTKA = 25
local SPARA = 0.64 -- kde se zed deli (dil vysky obrazovky)
local KOSTEK = 10 -- v rade nacitani
local KROK_KOSTKY = 0.07 -- nejkratsi doba mezi dvema polozenymi kostkami
local ROZJEZD = 0.75
local PISMENO = 62
local MEZERA = 7
local W, H = 7 * (PISMENO + MEZERA), 2 * (PISMENO + 14)

-- Klid: za jak dlouho po poslednim zaseknuti snimku nebo velke davce novych dilu je svet usazeny
local NOVYCH = 25 -- dilu za snimek
local FRONTA = 6 -- tolik obrazku a zvuku se smi stahovat dal
local FRONTA_NEJDELE = 5 -- potom uz se na stahovani neceka

local hrac = Players.LocalPlayer

type Zed = {
	gui: ScreenGui,
	horni: Frame,
	dolni: Frame,
	nazev: Frame,
	mera: UIScale, -- nazev
	meraRady: UIScale,
	mista: { Frame },
	chci: number,
	polozeno: number,
	otevira: boolean,
	spojeni: { RBXScriptConnection },
	od: number,
}
local zed: Zed? = nil
local klidOd = os.clock()

-- Spary mezi velkymi kostkami, ze kterych zed je
local function spary(pul: Frame, rad: number, posun: number)
	for i = 1, rad do
		local y = i / rad
		if i < rad then
			local c = Styl.ram(pul, "Joint", 0, 0, 0, 0, Styl.VNITREK)
			c.Position = UDim2.fromScale(0, y)
			c.Size = UDim2.new(1, 0, 0, 3)
		end
		for k = 0, 4 do
			local c = Styl.ram(pul, "Joint", 0, 0, 0, 0, Styl.VNITREK)
			c.Position = UDim2.fromScale((k + (if (i + posun) % 2 == 0 then 0.5 else 0.05)) / 4.4, y - 1 / rad)
			c.Size = UDim2.new(0, 3, 1 / rad, 0)
		end
	end
end

local function pismena(rodic: Frame)
	for r, slovo in Texty.UVOD.nazev do
		local barva = if r == 1 then Styl.VYLEPSENI else Styl.ZELENA
		local sirka = #slovo * (PISMENO + MEZERA) - MEZERA
		for i = 1, #slovo do
			local k = Styl.ram(rodic, "Letter", (W - sirka) / 2 + (i - 1) * (PISMENO + MEZERA), (r - 1) * (PISMENO + 14) + 8, PISMENO, PISMENO, barva, 11)
			k.Rotation = if (i + r) % 2 == 0 then 1.5 else -1.5
			Styl.vystupky(k, barva, PISMENO, 2)
			Styl.plastika(k, PISMENO, 7)
			Styl.obtah(k, Styl.INK, 2)
			local t = Styl.text(k, "Text", 4, 0, PISMENO - 8, PISMENO - 7, 44)
			Styl.obrys(t, 2.5)
			t.Text = string.sub(slovo, i, i)
		end
	end
end

local function polozit(z: Zed)
	z.polozeno += 1
	local misto = z.mista[z.polozeno]
	if not misto then
		return
	end
	local k = Styl.ram(misto, "Brick", 0, -26, 30, 24, Styl.ZLATA, 6)
	Styl.vystupky(k, Styl.ZLATA, 30, 1)
	Styl.plastika(k, 24, 5)
	Styl.obtah(k, Styl.INK, 2)
	TweenService:Create(k, TweenInfo.new(0.24, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(0, 0) }):Play()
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
	local function pulka(jmeno: string, y: number, vyska: number): Frame
		local f = Styl.ram(gui, jmeno, 0, 0, 0, 0, Styl.PANEL)
		f.Position = UDim2.fromScale(0, y)
		f.Size = UDim2.fromScale(1, vyska)
		f.Active = true -- klepnuti neprojde do sveta
		return f
	end
	local horni = pulka("Top", 0, SPARA)
	local dolni = pulka("Bottom", SPARA, 1 - SPARA + 0.01)
	dolni.ZIndex = 2
	spary(horni, 4, 0)
	spary(dolni, 2, 1)
	-- Horni hrana spodni kostky s vystupky
	local hrana = Styl.ram(dolni, "Edge", 0, 0, 0, 0, Styl.KARTA)
	hrana.Size = UDim2.new(1, 0, 0, 7)
	hrana.ZIndex = 2
	for i = 0, 15 do
		local v = Styl.ram(dolni, "Stud", 0, 0, 0, 0, Styl.KARTA, 5)
		v.AnchorPoint = Vector2.new(0.5, 1)
		v.Position = UDim2.new((i + 0.5) / 16, 0, 0, 5)
		v.Size = UDim2.new(0.03, 0, 0, 16)
	end

	local nazev = Styl.ram(horni, "Name", 0, 0, W, H)
	nazev.AnchorPoint = Vector2.new(0.5, 0.5)
	nazev.Position = UDim2.fromScale(0.5, 0.56)
	nazev.ZIndex = 3
	local mera = Instance.new("UIScale")
	mera.Parent = nazev
	pismena(nazev)

	-- Rada nacitani lezi na spodni kostce
	local rada = Styl.ram(dolni, "Loading", 0, 0, KOSTEK * 36 + 10, 96)
	rada.AnchorPoint = Vector2.new(0.5, 0)
	rada.Position = UDim2.new(0.5, 0, 0.16, 0)
	rada.ZIndex = 3
	local meraRady = Instance.new("UIScale")
	meraRady.Parent = rada
	local zlab = Styl.ram(rada, "Track", 0, 14, KOSTEK * 36 + 10, 38, Styl.INK, 10)
	local mista: { Frame } = {}
	for i = 1, KOSTEK do
		local m = Styl.ram(zlab, "Slot", 8 + (i - 1) * 36, 8, 30, 24)
		m.ZIndex = 2
		mista[i] = m
	end
	local popis = Styl.text(rada, "Hint", 0, 62, KOSTEK * 36 + 10, 28, 22, Styl.TLUMENA)
	popis.Text = Texty.UVOD.nacita

	local z: Zed = {
		gui = gui, horni = horni, dolni = dolni, nazev = nazev, mera = mera, meraRady = meraRady, mista = mista,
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
		local m = math.clamp(math.min(v.X / 640, v.Y / 470), 0.5, 1.8)
		mera.Scale = m
		meraRady.Scale = math.clamp(math.min(v.X / 420, v.Y / 520), 0.7, 1.4)
	end
	prizpusobit()
	table.insert(z.spojeni, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(prizpusobit))

	-- Kostky do rady a mereni klidu
	local novych, prumer, posledniKostka = 0, 1 / 60, 0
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
		if z.polozeno < z.chci and ted - posledniKostka >= KROK_KOSTKY then
			posledniKostka = ted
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

-- Kolik je hotovo (0 az 1). Rada nikdy neubyva a posledni kostka pocka na otevreni.
function Uvod.postup(podil: number)
	local z = zed
	if z then
		z.chci = math.max(z.chci, math.clamp(math.floor(podil * KOSTEK), 1, KOSTEK - 1))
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
	z.chci = KOSTEK
	task.spawn(function()
		local konec = os.clock() + KOSTEK * KROK_KOSTKY + 0.3
		while z.polozeno < KOSTEK and os.clock() < konec do
			task.wait()
		end
		task.wait(0.28) -- posledni kostka dosedne
		zavrit(z)
		if naOdkryti then
			task.spawn(naOdkryti)
		end
		if GuiService.ReducedMotionEnabled then
			-- Bez pohybu: zed jen zmizi
			z.gui:Destroy()
			return
		end
		TweenService:Create(z.mera, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.02 }):Play()
		local popis = TweenInfo.new(ROZJEZD, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut)
		TweenService:Create(z.horni, popis, { Position = UDim2.fromScale(0, -SPARA - 0.02) }):Play()
		TweenService:Create(z.dolni, popis, { Position = UDim2.new(0, 0, 1, 24) }):Play()
		z.horni.Active = false
		z.dolni.Active = false
		task.wait(ROZJEZD + 0.05)
		z.gui:Destroy()
	end)
end

return Uvod
