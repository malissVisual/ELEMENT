--!strict
-- Prava lista hlavni obrazovky: Harbor (patri Hudu), pod nim ukoly, novinky, pozdravy a plachty jako jeden svisly pruh.
-- Bunky jsou stejne siroke a tesne pod sebou, deli je tenka linka. Kazda ma vlastni vrstvu, protoze ji podle jmena
-- hleda Odemceni a Odemykani. Lista sama pocita, kdo je videt a kde stoji, a navaze na skutecne misto tlacitka Harbor.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Okna = require(script.Parent.Okna)
local Styl = require(script.Parent.Styl)

local PravaLista = {}

local W = 58 -- strana bunky v bodech navrhu
local PRST = 44 -- px, mensi bunka na telefonu byt nesmi
local SKOK = 100 -- px dole vpravo patri na dotyku tlacitku skoku
local KROK = 0.1

export type Bunka = {
	gui: ScreenGui,
	b: Styl.Tlacitko,
	mera: UIScale,
	poradi: number,
	smi: () -> boolean,
	odznak: Frame,
	pocet: TextLabel,
	hlaska: TextButton?,
	mluvi: () -> boolean, -- ma byt hlaska vlevo od bunky videt?
	kyvat: ((t: number) -> number)?, -- naklon obrazku ve stupnich
	barva: Color3?, -- plna barva bunky (vyzva), jinak je bunka pruhledna
	podMysi: boolean,
}
type Sloupec = { ram: Frame, roh: UICorner }

local bunky: { Bunka } = {}
local sloupce: { Sloupec } = {}
local linky: { Frame } = {}
local podklad: ScreenGui? = nil
local harbor: GuiObject? = nil

local function vrstva(jmeno: string, poradi: number): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = jmeno
	gui.ResetOnSpawn = false
	gui.DisplayOrder = poradi
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui
end

-- Tlacitko Harbor / Home, kdyz je videt
local function najitHarbor(): GuiObject?
	local plocha = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local hud = plocha and plocha:FindFirstChild("Hud")
	if not hud or not hud:IsA("ScreenGui") or not hud.Enabled then
		return nil
	end
	local h = harbor
	if not h or not h:IsDescendantOf(hud) then
		local nove = hud:FindFirstChild("Cesta", true)
		h = if nove and nove:IsA("GuiObject") then nove else nil
		harbor = h
	end
	return if h and h.Visible then h else nil
end

-- Misto a velikost bez zvetseni, kdyz tlacitko prave poskakuje (Styl.poskocit)
local function obdelnik(prvek: GuiObject): (Vector2, Vector2)
	local pop = prvek:FindFirstChild("Pop")
	local kolikrat = if pop and pop:IsA("UIScale") then math.max(pop.Scale, 0.01) else 1
	local velikost = prvek.AbsoluteSize / kolikrat
	return prvek.AbsolutePosition + (prvek.AbsoluteSize - velikost) * prvek.AnchorPoint, velikost
end

local function obarvit(u: Bunka)
	local t = u.b.t
	t.BackgroundColor3 = u.barva or Styl.MODRA
	t.BackgroundTransparency = if u.barva then 0 elseif u.podMysi then 0.5 else 1
end

-- Spocita viditelnost a mista vsech bunek
function PravaLista.srovnat()
	local pod = podklad
	if not pod then
		return
	end
	local v = pod.AbsoluteSize
	if v.X < 1 or v.Y < 1 then
		return
	end
	local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
	local sirka = math.max(W * m, PRST)
	local zprava, nahore = 16 * m, 12 * m
	local prvni = nahore -- kde zacina prvni bunka
	local h = najitHarbor()
	if h then
		local kde, velikost = obdelnik(h)
		local roh = kde - pod.AbsolutePosition
		zprava, nahore = v.X - roh.X - velikost.X, roh.Y
		prvni = roh.Y + velikost.Y
		if velikost.X <= velikost.Y * 1.6 then
			sirka = math.max(velikost.X, PRST) -- Harbor je prvni bunka listy
		else
			prvni += 8 * m
			nahore = prvni
		end
	end
	sirka = math.round(sirka)

	-- Na telefonu by se posledni bunky potkaly s tlacitkem skoku: pokracuji v druhem sloupci vedle
	local dno = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then v.Y - SKOK else v.Y
	local mezera = 6 * m
	local sloupec, y = 1, prvni
	local konce = { 0, 0 }
	local linka = 0
	for _, u in bunky do
		local ukazat = u.gui.Enabled and u.smi()
		u.b.t.Visible = ukazat
		if ukazat then
			if sloupec == 1 and y > prvni and y + sirka > dno then
				sloupec, y = 2, nahore
			end
			u.mera.Scale = sirka / W
			u.b.t.Position = UDim2.new(1, -zprava - (sloupec - 1) * (sirka + mezera), 0, y)
			if y > nahore + 1 then
				linka += 1
				local l = linky[linka]
				if not l then
					l = Styl.ram(pod, "Line", 0, 0, 0, 2, Styl.OKRAJ)
					l.BackgroundTransparency = 0.4 -- stejna linka jako v listach client/HudLista a HudMena
					l.AnchorPoint = Vector2.new(1, 0)
					l.ZIndex = 2
					linky[linka] = l
				end
				l.Position = u.b.t.Position
				l.Size = UDim2.fromOffset(sirka, 2)
			end
			y += sirka
			konce[sloupec] = y
		end
	end
	for i, l in linky do
		l.Visible = i <= linka
	end
	for i, s in sloupce do
		s.ram.Visible = konce[i] > 0
		s.ram.Position = UDim2.new(1, -zprava - (i - 1) * (sirka + mezera), 0, nahore)
		s.ram.Size = UDim2.fromOffset(sirka, math.max(konce[i] - nahore, 0))
		s.roh.CornerRadius = UDim.new(0, math.round(Styl.ROH * sirka / W))
	end
	local vlevo = zprava + sloupec * sirka + (sloupec - 1) * mezera + 8
	for _, u in bunky do
		local t = u.hlaska
		if t then
			t.Visible = u.b.t.Visible and u.mluvi()
			t.Position = UDim2.new(1, -vlevo, 0, u.b.t.Position.Y.Offset + sirka / 2)
		end
	end
end

local function zalozit()
	if podklad then
		return
	end
	local gui = vrstva("SideRail", -2) -- pod bunkami i pod Hudem
	podklad = gui
	for i = 1, 2 do
		local ram = Styl.ram(gui, "Column" .. i, 0, 0, W, W, Styl.PANEL, Styl.ROH)
		Styl.podlozka(ram)
		ram.AnchorPoint = Vector2.new(1, 0)
		ram.Visible = false
		Styl.stin(ram)
		sloupce[i] = { ram = ram, roh = ram:FindFirstChildOfClass("UICorner") :: UICorner }
	end
	Okna.poZmene(function()
		PravaLista.srovnat()
	end)
	local od = 0
	RunService.Heartbeat:Connect(function(dt: number)
		od += dt
		if od >= KROK then
			od = 0
			PravaLista.srovnat()
		end
		local ted = os.clock()
		for _, u in bunky do
			local znak, kyvat = u.b.znak, u.kyvat
			if znak and kyvat and u.b.t.Visible then
				znak.Rotation = kyvat(ted)
			end
		end
	end)
end

-- Prida bunku. poradi = misto shora, smi = ma byt prave videt?
function PravaLista.bunka(poradi: number, nazevGui: string, jmeno: string, klic: string, smi: () -> boolean, klik: () -> ()): Bunka
	zalozit()
	local gui = vrstva(nazevGui, -1)
	local b = Styl.tlacitko(gui, jmeno, 0, 0, W, W, Styl.PANEL, 18, klic, 40)
	b.t.AnchorPoint = Vector2.new(1, 0)
	b.t.Visible = false
	local mera = Instance.new("UIScale")
	mera.Parent = b.t
	local odznak = Styl.ram(b.t, "Dot", W - 26, 4, 22, 22, Styl.CERVENA, 11)
	odznak.ZIndex = 5
	odznak.Visible = false
	local u: Bunka = {
		gui = gui, b = b, mera = mera, poradi = poradi, smi = smi, odznak = odznak,
		pocet = Styl.text(odznak, "Count", 1, 1, 20, 20, 16, Styl.TEXT),
		hlaska = nil,
		mluvi = function(): boolean
			return false
		end,
		kyvat = nil, barva = nil, podMysi = false,
	}
	obarvit(u)
	b.t.MouseEnter:Connect(function()
		u.podMysi = UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
		obarvit(u)
	end)
	b.t.MouseLeave:Connect(function()
		u.podMysi = false
		obarvit(u)
	end)
	b.t.Activated:Connect(klik)
	table.insert(bunky, u)
	table.sort(bunky, function(x: Bunka, z: Bunka): boolean
		return x.poradi < z.poradi
	end)
	PravaLista.srovnat()
	return u
end

-- Cerveny odznak s poctem, 0 ho schova
function PravaLista.odznak(u: Bunka, kolik: number)
	u.odznak.Visible = kolik > 0
	if u.pocet.Text ~= tostring(kolik) then
		u.pocet.Text = tostring(kolik)
		Styl.poskocit(u.odznak, 1.4)
	end
end

function PravaLista.podbarvit(u: Bunka, barva: Color3?)
	if u.barva ~= barva then
		u.barva = barva
		obarvit(u)
	end
end

-- Kratka zprava vlevo od bunky. Klepnuti dela totez co bunka.
function PravaLista.hlaska(u: Bunka, mluvi: () -> boolean, klik: () -> ()): TextButton
	local t = Instance.new("TextButton")
	t.Name = "Toast"
	t.AnchorPoint = Vector2.new(1, 0.5)
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, PRST)
	t.BorderSizePixel = 0
	t.AutoButtonColor = false
	t.FontFace = Styl.PISMO
	t.TextSize = 18
	t.TextColor3 = Styl.TEXT
	t.Text = ""
	t.Visible = false
	Styl.podlozka(t)
	Styl.zaoblit(t, Styl.ROH)
	Styl.stin(t)
	Styl.citelny(t, 18)
	local okraj = Instance.new("UIPadding")
	okraj.PaddingLeft, okraj.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
	okraj.Parent = t
	t.Parent = u.gui
	t.Activated:Connect(klik)
	u.hlaska, u.mluvi = t, mluvi
	return t
end

return PravaLista
