--!strict
-- Samostatna okna My Pets (Controllers/Mazlicci) a Farm (Controllers/Vyloha), 24. 12. Kazde ma vlastni
-- ScreenGui a vlastni meritko, takze na telefonu vyuzije celou plochu pod hornim pruhem Robloxu.
-- Otevrene je nejvys jedno. Dlazdice v Hud je otevira podle jmena ("Sbirka", "Farma") a pres poZmene
-- se dozvi, kdyz se okno zavre samo. Kdo ceka na klik ve svete, pta se Okna.jeOtevrene().
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Gemy = require(script.Parent.Gemy)
local Pruzina = require(script.Parent.Pruzina)
local Styl = require(script.Parent.Styl)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local Okna = {}

local SIRKA, VYSKA = 760, 400 -- sirku si okno muze zvolit vetsi (Okna.nove)
local PRESAH_X, HLAVA, PATA = 10, 30, 12 -- o kolik plocha okna precniva pres panel (vlevo a vpravo, nahore, dole)
local CELKEM = VYSKA + HLAVA + PATA
local PRECNIVA = 16 -- o kolik nadpis a krizek precnivaji pres horni kraj okna
local PRST = 44 -- px na obrazovce
local OKRAJ_X, OKRAJ_Y, NEJVIC = 24, 20, 1.6 -- volne misto kolem okna a nejvetsi meritko

type Dotyk = { t: GuiButton, plocha: TextButton, smer: number }
export type Okno = {
	panel: Frame,
	prst: (t: GuiButton, akce: () -> (), smer: number?) -> (), -- klik s plochou 44 px, smer -1 roste nahoru, 1 dolu
	poZmene: (f: (otevrene: boolean) -> ()) -> (),
	jeOtevrene: () -> boolean,
	zavrit: () -> (),
}
export type Vlastni = { poZmene: (f: (otevrene: boolean) -> ()) -> (), jeOtevrene: () -> boolean, zavrit: () -> () }
type Zaznam = {
	gui: ScreenGui, sirka: number, panel: Frame, mera: UIScale, dotyky: { Dotyk }, posluchaci: { (boolean) -> () },
	umistit: ((sirka: number, vyska: number) -> ())?, -- okno s vlastnim platnem (Okna.vlastni)
}

local okna: { [string]: Zaznam } = {}
local otevrene: string? = nil
local animace: Tween? = nil
local posluchaci: { (jmeno: string?) -> () } = {}

local function velikostDotyku(d: Dotyk, m: number)
	local w, h = d.t.Size.X.Offset, d.t.Size.Y.Offset
	local pw, ph = math.max(w, math.ceil(PRST / m)), math.max(h, math.ceil(PRST / m))
	d.plocha.Size = UDim2.fromOffset(pw, ph)
	d.plocha.Position = UDim2.fromOffset((w - pw) / 2, if d.smer < 0 then h - ph elseif d.smer > 0 then 0 else (h - ph) / 2)
end

-- Pod oknem svet i hlavni obrazovka ztmavnou, aby oko melo jedine misto, kam koukat. Klepnuti vedle okna
-- ho zavre. Vrstva lezi nad Hud a nad joystickem, jinak by klepnuti vlevo spolkl.
local STIN_NAD = 2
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
		gui.DisplayOrder = STIN_NAD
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
	plocha.Visible = true
	plocha.Active = ano
	local t = TweenService:Create(plocha, TweenInfo.new(if ano then 0.18 else 0.1), { BackgroundTransparency = if ano then 0.25 else 1 })
	stinPohyb = t
	t:Play()
	if not ano then
		task.delay(0.1, function()
			if stinPohyb == t then
				plocha.Visible = false
			end
		end)
	end
end

-- Vrati cilove meritko a posune panel na jeho misto
local function prizpusobit(z: Zaznam): number
	local v = z.gui.AbsoluteSize
	if v.X < 1 or v.Y < 1 then
		return 1
	end
	if z.umistit then
		z.umistit(v.X, v.Y)
		return 1
	end
	local m = math.clamp(math.min((v.X - OKRAJ_X) / (z.sirka + 2 * PRESAH_X), (v.Y - OKRAJ_Y) / (CELKEM + PRECNIVA)), 0.3, NEJVIC)
	z.panel.Position = UDim2.new(0.5, 0, 0, v.Y / 2 + (HLAVA + PRECNIVA - PATA) / 2 * m)
	Styl.dorovnat(z.panel, m)
	for _, d in z.dotyky do
		velikostDotyku(d, m)
	end
	-- Okno zakryva pocitadla nahore, proto ma zlato, jidlo a gemy vlastni
	for _, rodic in { z.panel, z.panel:FindFirstChild("Main") or z.panel } do
		for _, jmeno in { "Gold", "Food", "Gems" } do
			local cip = rodic:FindFirstChild(jmeno)
			if cip and cip:IsA("GuiObject") then
				cip.Visible = jmeno ~= "Gems" or Gemy.videt()
			end
		end
	end
	return m
end

-- Okno s vlastnim platnem se pri zavreni jeste kousek smrskne, ostatni zmizi hned
local function schovat(z: Zaznam, hned: boolean)
	local vybrane = GuiService.SelectedObject
	if z.umistit and vybrane and vybrane:IsDescendantOf(z.gui) then
		GuiService.SelectedObject = nil
	end
	if not z.umistit or hned or GuiService.ReducedMotionEnabled then
		z.gui.Enabled = false
		return
	end
	local t = TweenService:Create(z.mera, TweenInfo.new(0.08, Enum.EasingStyle.Quad), { Scale = 0.94 })
	animace = t
	t:Play()
	task.delay(0.08, function()
		if not otevrene or okna[otevrene] ~= z then
			z.gui.Enabled = false
		end
	end)
end

function Okna.jeOtevrene(): boolean
	return otevrene ~= nil
end

-- Zakryva otevrene okno pocitadla a dlazdice Hud?
function Okna.zakryva(): boolean
	return otevrene ~= nil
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
		schovat(stare, nove ~= nil)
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

-- Okno s vlastnim platnem (client/Desky): bez panelu, nadpisu a krizku ze Styl. Tady se jen otevira, zavira,
-- dostane misto na obrazovce a zvuky tlacitek. platno = postavi obsah do gui a vrati jeho ram (kotva uprostred)
-- a funkci, ktera ho umisti do volne plochy v px.
function Okna.vlastni(jmeno: string, nazevGui: string, platno: (gui: ScreenGui) -> (Frame, (sirka: number, vyska: number) -> ())): Vlastni
	local gui = Instance.new("ScreenGui")
	gui.Name = nazevGui
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 4
	gui.Enabled = false
	gui.DescendantAdded:Connect(function(prvek: Instance)
		if prvek:IsA("GuiButton") then
			prvek.MouseEnter:Connect(Zvuky.najeti)
			prvek.MouseButton1Down:Connect(function()
				Zvuky.hrat("stisk")
			end)
			prvek.Activated:Connect(function()
				Zvuky.hrat("klik")
			end)
		end
	end)
	local f, umistit = platno(gui)
	local mera = Instance.new("UIScale")
	mera.Name = "Open"
	mera.Parent = f
	local z: Zaznam = { gui = gui, sirka = SIRKA, panel = f, mera = mera, dotyky = {}, posluchaci = {}, umistit = umistit }
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if otevrene == jmeno then
			prizpusobit(z)
		end
	end)
	okna[jmeno] = z
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return {
		poZmene = function(f_: (boolean) -> ())
			table.insert(z.posluchaci, f_)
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

-- Postavi prazdne okno: panel s nadpisem a krizkem. klic = obrazek nadpisu (Obrazky.vzory).
-- sirka v bodech navrhu 640 az 960 (sirsi okno je na telefonu mensi, proto jen kdyz ji obsah vyuzije).
function Okna.nove(jmeno: string, nazevGui: string, klic: string, popis: string, sirkaTitulu: number, sirka: number?): Okno
	local w = sirka or SIRKA
	local gui = Instance.new("ScreenGui")
	gui.Name = nazevGui
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 4 -- nad Hud, pod kartou rustu (Krmeni)
	gui.Enabled = false
	local panel = Styl.ram(gui, "Panel", 0, 0, w, VYSKA)
	panel.BackgroundColor3 = Styl.PANEL
	panel:SetAttribute("Podklad", Styl.PANEL) -- pruhledny, barvu pod textem ma od desky okna
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Active = true -- klik do panelu neprojde do sveta
	-- Plocha okna presahuje panel, nahore lezi nadpis a krizek
	local plochaOkna = Styl.ram(panel, "Plocha", -PRESAH_X, -HLAVA, w + 2 * PRESAH_X, CELKEM, Styl.PANEL)
	plochaOkna.ZIndex = -1
	Styl.stin(plochaOkna, 2.4)
	local mera = Instance.new("UIScale")
	mera.Parent = panel
	Styl.hlavicka(panel, w, klic, popis, sirkaTitulu)
	local z: Zaznam = { gui = gui, sirka = w, panel = panel, mera = mera, dotyky = {}, posluchaci = {} }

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
		t:GetPropertyChangedSignal("Size"):Connect(function()
			velikostDotyku(d, math.max(mera.Scale, 0.3))
		end)
		-- Stisknute tlacitko se hned zamackne o 3 body a po pusteni vyskoci s prekmitem
		local dole, posunuto = false, 0
		local tlak = Pruzina.nova(0, function(y: number)
			t.Position += UDim2.fromOffset(0, y - posunuto)
			posunuto = y
		end)
		local function zamacknout(ma: boolean)
			if ma ~= dole then
				dole = ma
				if ma then
					Zvuky.hrat("stisk")
					tlak.k(3, 90, 1)
				else
					tlak.k(0, 38, 0.42)
				end
			end
		end
		plocha.MouseEnter:Connect(function()
			if t.Active then
				Zvuky.najeti()
			end
		end)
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

	local krizek = Styl.tlacitko(panel, "Close", w - 40, -44, 54, 54, Styl.KRIZEK, 23, "Krizek", 24)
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
