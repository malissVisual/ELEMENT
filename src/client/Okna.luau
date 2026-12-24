--!strict
-- Samostatna okna My Pets (Controllers/Mazlicci) a Farm (Controllers/Vyloha), 24. 12. Kazde ma vlastni
-- ScreenGui a vlastni meritko, takze na telefonu vyuzije celou plochu pod hornim pruhem Robloxu.
-- Otevrene je nejvys jedno. Dlazdice v Hud je otevira podle jmena ("Sbirka", "Farma") a pres poZmene
-- se dozvi, kdyz se okno zavre samo. Kdo ceka na klik ve svete, pta se Okna.jeOtevrene().
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Gemy = require(script.Parent.Gemy)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local Okna = {}

local SIRKA, VYSKA = 760, 400
local PRESAH_X, HLAVA, PATA = 8, 34, 8 -- o kolik plocha okna precniva pres panel (vlevo a vpravo, nahore, dole)
local CELKEM = 474 -- vyska vcetne hlavicky nad horni hranou a zlateho ramu (bez medailonu v rozich)
local PRST = 44 -- px na obrazovce
local NAHORE, DOLE = 78, 112 -- misto pro pocitadla a dlazdice Hud, kdyz se tam okno vejde

type Dotyk = { t: GuiButton, plocha: TextButton, smer: number }
export type Okno = {
	panel: Frame,
	prst: (t: GuiButton, akce: () -> (), smer: number?) -> (), -- klik s plochou 44 px, smer -1 roste nahoru, 1 dolu
	poZmene: (f: (otevrene: boolean) -> ()) -> (),
	jeOtevrene: () -> boolean,
	zavrit: () -> (),
}
type Zaznam = { gui: ScreenGui, panel: Frame, mera: UIScale, dotyky: { Dotyk }, posluchaci: { (boolean) -> () } }

local okna: { [string]: Zaznam } = {}
local otevrene: string? = nil
local pres = false -- okno zabira i misto pocitadel a dlazdic
local animace: Tween? = nil
local posluchaci: { (jmeno: string?) -> () } = {}

local function velikostDotyku(d: Dotyk, m: number)
	local w, h = d.t.Size.X.Offset, d.t.Size.Y.Offset
	local pw, ph = math.max(w, math.ceil(PRST / m)), math.max(h, math.ceil(PRST / m))
	d.plocha.Size = UDim2.fromOffset(pw, ph)
	d.plocha.Position = UDim2.fromOffset((w - pw) / 2, if d.smer < 0 then h - ph elseif d.smer > 0 then 0 else (h - ph) / 2)
end

-- Pod oknem svet ztmavne, aby oko melo jedine misto, kam koukat. Vrstva lezi pod Hud: pocitadla
-- a dolni dlazdice zustanou videt a jde jimi okno prepnout. Klepnuti vedle okna ho zavre.
-- Kdyz okno zabira i misto Hud (telefon), lezi vrstva i nad nim a nad joystickem: jinak by klepnuti vlevo spolkl.
local STIN_POD, STIN_NAD = -2, 2
local prepnout: (jmeno: string?) -> ()
local stin: TextButton? = nil
local stinPohyb: Tween? = nil

local function ztmavit(ano: boolean)
	local s = stin
	if not s then
		if not ano then
			return
		end
		local gui = Instance.new("ScreenGui")
		gui.Name = "WindowShade"
		gui.ResetOnSpawn = false
		gui.ScreenInsets = Enum.ScreenInsets.None -- i pod vyrezem telefonu
		gui.DisplayOrder = if pres then STIN_NAD else STIN_POD
		local novy = Instance.new("TextButton")
		novy.Name = "Shade"
		novy.Size = UDim2.fromScale(1, 1)
		novy.BackgroundColor3 = Styl.INK
		novy.BackgroundTransparency = 1
		novy.BorderSizePixel = 0
		novy.Text = ""
		novy.AutoButtonColor = false
		novy.Selectable = false
		novy.Parent = gui
		novy.Activated:Connect(function()
			prepnout(nil)
		end)
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		stin = novy
		s = novy
	end
	local plocha = s :: TextButton
	if stinPohyb then
		stinPohyb:Cancel()
	end
	plocha.Visible = ano
	plocha.BackgroundTransparency = 1
	if ano then
		local t = TweenService:Create(plocha, TweenInfo.new(0.18), { BackgroundTransparency = 0.38 })
		stinPohyb = t
		t:Play()
	end
end

-- Vrati cilove meritko a posune panel na jeho misto
local function prizpusobit(z: Zaznam): number
	local v = z.gui.AbsoluteSize
	if v.X < 1 or v.Y < 1 then
		return 1
	end
	local m = math.min((v.X - 24) / SIRKA, (v.Y - NAHORE - DOLE) / CELKEM, 1.35)
	local stred = (NAHORE + v.Y - DOLE) / 2
	pres = m < 0.9
	if pres then
		m = math.clamp(math.min((v.X - 8) / (SIRKA + 60), (v.Y - 4) / (CELKEM + 8)), 0.3, 1.35)
		stred = v.Y / 2
	end
	z.panel.Position = UDim2.new(0.5, 0, 0, stred + (HLAVA - PATA) / 2 * m)
	Styl.dorovnat(z.panel, m)
	local vrstva = stin and stin.Parent
	if vrstva and vrstva:IsA("ScreenGui") then
		vrstva.DisplayOrder = if pres then STIN_NAD else STIN_POD
	end
	for _, d in z.dotyky do
		velikostDotyku(d, m)
	end
	-- Zlato, jidlo a gemy v okne jen tehdy, kdyz zakryva pocitadla nahore. Dvakrat totez je sum navic.
	for _, rodic in { z.panel, z.panel:FindFirstChild("Main") or z.panel } do
		for _, jmeno in { "Gold", "Food", "Gems" } do
			local cip = rodic:FindFirstChild(jmeno)
			if cip and cip:IsA("GuiObject") then
				cip.Visible = pres and (jmeno ~= "Gems" or Gemy.videt())
			end
		end
	end
	return m
end

function Okna.jeOtevrene(): boolean
	return otevrene ~= nil
end

-- Zakryva otevrene okno pocitadla a dlazdice Hud?
function Okna.zakryva(): boolean
	return otevrene ~= nil and pres
end

-- Smi byt u praveho okraje male tlacitko (ukoly, novinky) a muze se samo otevrit okno? Ne pri stavbe,
-- scenach s vlastni kamerou, v pristavu, na parkouru a s jinym oknem.
function Okna.volno(): boolean
	local hrac = Players.LocalPlayer
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local hud = plocha and plocha:FindFirstChild("Hud")
	local builder = plocha and plocha:FindFirstChild("IslandBuilder")
	local kamera = workspace.CurrentCamera
	if not hud or not hud:IsA("ScreenGui") or not hud.Enabled or (builder and builder:IsA("ScreenGui") and builder.Enabled) then
		return false
	end
	local oknoHud = hud:FindFirstChild("Okno", true)
	return not (oknoHud and oknoHud:IsA("GuiObject") and oknoHud.Visible)
		and otevrene == nil
		and kamera ~= nil and kamera.CameraType == Enum.CameraType.Custom
		and hrac:GetAttribute("VPristavu") ~= true and hrac:GetAttribute("OnCourse") ~= true
		and typeof(hrac:GetAttribute("PanelVybehu")) ~= "Rect"
		and hrac:GetAttribute("Prilet") == nil -- uvodni zed a prilet (client/Uvod)
end

function Okna.poZmene(f: (jmeno: string?) -> ())
	table.insert(posluchaci, f)
end

function prepnout(jmeno: string?)
	if jmeno == otevrene then
		return
	end
	local bylo = otevrene ~= nil
	local stare = if otevrene then okna[otevrene] else nil
	local nove = if jmeno then okna[jmeno] else nil
	otevrene = if nove then jmeno else nil
	if animace then
		animace:Cancel()
		animace = nil
	end
	if stare then
		stare.gui.Enabled = false
		for _, f in stare.posluchaci do
			f(false)
		end
	end
	if nove then
		nove.gui.Enabled = true
		local cil = prizpusobit(nove)
		nove.mera.Scale = cil * 0.86
		local t = TweenService:Create(nove.mera, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = cil })
		animace = t
		t:Play()
		for _, f in nove.posluchaci do
			f(true)
		end
	end
	if bylo ~= (otevrene ~= nil) then
		ztmavit(otevrene ~= nil)
	end
	for _, f in posluchaci do
		f(otevrene)
	end
end

function Okna.otevrit(jmeno: string)
	prepnout(jmeno)
end

function Okna.zavrit()
	prepnout(nil)
end

-- Hrac odplul do pristavu nebo domu: okno z minuleho mista nezustane viset
Players.LocalPlayer:GetAttributeChangedSignal("VPristavu"):Connect(Okna.zavrit)

-- Postavi prazdne okno: panel s nadpisem a krizkem. klic = obrazek nadpisu (Obrazky.vzory).
function Okna.nove(jmeno: string, nazevGui: string, klic: string, popis: string, sirkaTitulu: number): Okno
	local gui = Instance.new("ScreenGui")
	gui.Name = nazevGui
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 4 -- nad Hud, pod kartou rustu (Krmeni)
	gui.Enabled = false
	local panel = Styl.ram(gui, "Panel", 0, 0, SIRKA, VYSKA, Styl.PANEL, 28)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Active = true -- klik do panelu neprojde do sveta
	-- Plocha okna presahuje panel, nahore lezi nadpis a krizek
	local plochaOkna = Styl.ram(panel, "Plocha", -PRESAH_X, -HLAVA, SIRKA + 2 * PRESAH_X, VYSKA + HLAVA + PATA, Styl.PANEL, 28)
	plochaOkna.ZIndex = -1
	Styl.stin(plochaOkna, 2.4)
	panel:SetAttribute("NaObrazku", true)
	panel.BackgroundTransparency = 1
	Zivly.pozadi(plochaOkna, Zivly.OKNA[klic] or "Voda", 28, 0.25, 0)
	-- Obrazek zivlu je videt v zahlavi a kolem okraje. Obsah lezi na klidne tmave plose, aby byl prehledny.
	local klid = Styl.ram(plochaOkna, "Calm", PRESAH_X, HLAVA + 34, SIRKA, VYSKA - 34, Styl.INK, 18)
	klid.BackgroundTransparency = 0.22
	Zivly.ram(plochaOkna, 0.23, 1)
	local mera = Instance.new("UIScale")
	mera.Parent = panel
	Styl.hlavicka(panel, SIRKA, klic, popis, sirkaTitulu)
	local z: Zaznam = { gui = gui, panel = panel, mera = mera, dotyky = {}, posluchaci = {} }

	local function prst(t: GuiButton, akce: () -> (), smer: number?)
		local plocha = Instance.new("TextButton")
		plocha.Name = "Hit"
		plocha.BackgroundTransparency = 1
		plocha.Text = ""
		plocha.AutoButtonColor = false
		plocha.Selectable = false
		plocha.ZIndex = 20
		plocha.Parent = t
		local d: Dotyk = { t = t, plocha = plocha, smer = smer or 0 }
		table.insert(z.dotyky, d)
		velikostDotyku(d, math.max(mera.Scale, 0.3))
		-- Stisknute tlacitko se zamackne o 2 body
		local dole = false
		local function zamacknout(ma: boolean)
			if ma ~= dole then
				dole = ma
				t.Position += UDim2.fromOffset(0, if ma then 2 else -2)
			end
		end
		plocha.MouseButton1Down:Connect(function()
			if t.Active then
				zamacknout(true)
			end
		end)
		plocha.MouseButton1Up:Connect(function()
			zamacknout(false)
		end)
		plocha.MouseLeave:Connect(function()
			zamacknout(false)
		end)
		plocha.InputEnded:Connect(function(vstup: InputObject)
			if vstup.UserInputType == Enum.UserInputType.Touch or vstup.UserInputType == Enum.UserInputType.MouseButton1 then
				zamacknout(false)
			end
		end)
		local function klik()
			if t.Active then
				Zvuky.hrat("klik")
				akce()
			end
		end
		plocha.Activated:Connect(klik)
		t.Activated:Connect(klik) -- ovladac vybira samotne tlacitko, mys a prst jeho plochu
	end

	local krizek = Styl.tlacitko(panel, "Close", 704, -16, 40, 40, Styl.KRIZEK, 23, "Krizek", 20)
	krizek.t.ZIndex = 6
	prst(krizek.t, Okna.zavrit, -1)

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if otevrene == jmeno then
			if animace then
				animace:Cancel()
				animace = nil
			end
			mera.Scale = prizpusobit(z)
		end
	end)
	okna[jmeno] = z
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return {
		panel = panel,
		prst = prst,
		poZmene = function(f: (boolean) -> ())
			table.insert(z.posluchaci, f)
		end,
		jeOtevrene = function(): boolean
			return otevrene == jmeno
		end,
		zavrit = function()
			if otevrene == jmeno then
				prepnout(nil)
			end
		end,
	}
end

-- Stavba (Hud je vypnuty) a sceny s vlastni kamerou otevrene okno zavrou
local odMinule = 0
RunService.Heartbeat:Connect(function(dt: number)
	if not otevrene then
		return
	end
	odMinule += dt
	if odMinule < 0.2 then
		return
	end
	odMinule = 0
	local playerGui = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local hud = playerGui and playerGui:FindFirstChild("Hud")
	local kamera = workspace.CurrentCamera
	if (hud and hud:IsA("ScreenGui") and not hud.Enabled) or (kamera and kamera.CameraType ~= Enum.CameraType.Custom) then
		prepnout(nil)
	end
end)

return Okna
