--!strict
-- Pravy sloupec hlavni obrazovky (navrh art/navrh-ui/n_hud.png): Harbor (patri Hudu) a pod nim mensi barevne kostky
-- ukolu, novinek, pozdravu a plachet. Kazda ma vlastni vrstvu, protoze ji podle jmena hleda Odemceni a Odemykani.
-- Modul sam pocita, kdo je videt a kde stoji. Rozmery jsou v bodech navrhu, meritko ma stejne jako zbytek HUDu.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Desky = require(script.Parent.Desky)
local HudDesky = require(script.Parent.HudDesky)
local Okna = require(script.Parent.Okna)
local Pruzina = require(script.Parent.Pruzina)
local Styl = require(script.Parent.Styl)

local PravaLista = {}

local W, HRANA = 84, 10 -- strana kostky a jeji spodni hrana
local ROZTEC = 106
local POD_HARBOREM = 170
local PRST = 44 -- px, vyska hlasky vedle kostky
local SKOK = 100 -- px dole vpravo patri na dotyku tlacitku skoku
local KROK = 0.1

-- Barva a obrazek podle navrhu; co tu neni, ma obrazek od volajiciho
local VZHLED: { [string]: { barva: Color3, ikona: string? } } = {
	Tasks = { barva = HudDesky.ORANZOVA, ikona = "Ukol" },
	News = { barva = HudDesky.FIALOVA },
	Greet = { barva = HudDesky.RUZOVA },
	Sails = { barva = HudDesky.MODRA },
}

export type Bunka = {
	gui: ScreenGui,
	b: { t: Frame, znak: Frame },
	platno: Desky.Platno,
	deska: Desky.Deska,
	poradi: number,
	smi: () -> boolean,
	odznak: Frame,
	napsat: (popis: string?) -> (), -- do odznaku
	hlaska: TextButton?,
	mluvi: () -> boolean, -- ma byt hlaska vlevo od kostky videt?
	kyvat: ((t: number) -> number)?, -- naklon obrazku ve stupnich
	barva: Color3,
	kde: UDim2,
	prijezd: Pruzina.Pruzina, -- o kolik px je kostka jeste vpravo od sveho mista
}

local bunky: { Bunka } = {}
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

-- Je videt tlacitko Harbor / Home?
function PravaLista.maHarbor(): boolean
	local plocha = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local hud = plocha and plocha:FindFirstChild("Hud")
	if not hud or not hud:IsA("ScreenGui") or not hud.Enabled then
		return false
	end
	local h = harbor
	if not h or not h:IsDescendantOf(hud) then
		local nove = hud:FindFirstChild("Cesta", true)
		h = if nove and nove:IsA("GuiObject") then nove else nil
		harbor = h
	end
	return h ~= nil and h.Visible
end

-- Spocita viditelnost a mista vsech kostek
function PravaLista.srovnat()
	local pod = podklad
	if not pod then
		return
	end
	local v = pod.AbsoluteSize
	if v.X < 1 or v.Y < 1 then
		return
	end
	local m = HudDesky.meritko(v)
	local okraj, roztec = HudDesky.OKRAJ * m, ROZTEC * m
	local prvni = (if PravaLista.maHarbor() then POD_HARBOREM else HudDesky.NAHORE) * m

	-- Na telefonu by se posledni kostky potkaly s tlacitkem skoku: pokracuji v druhem sloupci vedle
	local dno = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then v.Y - SKOK else v.Y
	local sloupec, y = 1, prvni
	for _, u in bunky do
		local ukazat = u.gui.Enabled and u.smi()
		local nova = ukazat and not u.platno.f.Visible
		u.platno.f.Visible = ukazat
		if ukazat then
			if sloupec == 1 and y > prvni and y + (W + HRANA) * m > dno then
				sloupec, y = 2, prvni
			end
			if math.abs(u.platno.m - m) > 0.0005 then
				Desky.meritko(u.platno, m)
			end
			u.kde = UDim2.new(1, -okraj - (sloupec - 1) * roztec, 0, y)
			if nova then
				HudDesky.uklidnit(u.deska)
				u.prijezd.skoc((W + HudDesky.OKRAJ) * m)
				u.prijezd.k(0, 26, 0.6)
			end
			u.platno.f.Position = u.kde + UDim2.fromOffset(u.prijezd.hodnota, 0)
			y += roztec
		end
	end
	local vlevo = okraj + sloupec * roztec
	for _, u in bunky do
		local t = u.hlaska
		if t then
			t.Visible = u.platno.f.Visible and u.mluvi()
			t.Position = UDim2.new(1, -vlevo, 0, u.kde.Y.Offset + (W + HRANA) / 2 * m)
		end
	end
end

local function zalozit()
	if podklad then
		return
	end
	podklad = vrstva("SideRail", -2) -- prazdna, jen meri obrazovku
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
			local kyvat = u.kyvat
			if kyvat and u.platno.f.Visible then
				u.b.znak.Rotation = kyvat(ted)
			end
		end
	end)
end

-- Prida kostku. poradi = misto shora, smi = ma byt prave videt?
function PravaLista.bunka(poradi: number, nazevGui: string, jmeno: string, klic: string, smi: () -> boolean, klik: () -> ()): Bunka
	zalozit()
	local gui = vrstva(nazevGui, -1)
	local vzhled = VZHLED[jmeno] or { barva = HudDesky.MODRA }
	local p = HudDesky.platno(gui, "Cell", W, W)
	p.f.AnchorPoint = Vector2.new(1, 0)
	p.f.Visible = false
	local d = Desky.deska(p, p.f, jmeno, 0, 0, W, W, vzhled.barva, 18, HRANA)
	local ikona = HudDesky.ikona(d.lic, vzhled.ikona or klic, 5, -4, 74)
	local odznak = HudDesky.odznak(p, d.lic, "Dot", W + 12, -12)
	Desky.klik(p, d, klik, ikona.nad)
	HudDesky.zvuk(d, false) -- cvaknuti pri pusteni hraje volajici
	local u: Bunka
	u = {
		gui = gui, b = { t = d.t, znak = ikona.f }, platno = p, deska = d, poradi = poradi, smi = smi,
		odznak = odznak.t, napsat = odznak.ukaz,
		hlaska = nil,
		mluvi = function(): boolean
			return false
		end,
		kyvat = nil, barva = vzhled.barva, kde = UDim2.new(),
		prijezd = Pruzina.nova(0, function(x: number)
			p.f.Position = u.kde + UDim2.fromOffset(x, 0)
		end),
	}
	table.insert(bunky, u)
	table.sort(bunky, function(x: Bunka, z: Bunka): boolean
		return x.poradi < z.poradi
	end)
	PravaLista.srovnat()
	return u
end

-- Cerveny odznak s poctem, 0 ho schova
function PravaLista.odznak(u: Bunka, kolik: number)
	u.napsat(if kolik > 0 then tostring(kolik) else nil)
end

-- Vyzva: kostka zmeni barvu a dostane bily obrys. nil ji vrati.
function PravaLista.podbarvit(u: Bunka, barva: Color3?)
	Desky.podoba(u.deska, barva or u.barva, barva ~= nil)
end

-- Kratka zprava vlevo od kostky. Klepnuti dela totez co kostka.
function PravaLista.hlaska(u: Bunka, mluvi: () -> boolean, klik: () -> ()): TextButton
	local t = Instance.new("TextButton")
	t.Name = "Toast"
	t.AnchorPoint = Vector2.new(1, 0.5)
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, PRST)
	t.BackgroundColor3 = HudDesky.TMAVA
	t.BorderSizePixel = 0
	t.AutoButtonColor = false
	t.FontFace = Styl.PISMO
	t.TextSize = 18
	t.TextColor3 = Styl.TEXT
	t.Text = ""
	t.Visible = false
	local obrys = Instance.new("UIStroke")
	obrys.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	obrys.LineJoinMode = Enum.LineJoinMode.Miter
	obrys.Color = HudDesky.OBRYS
	obrys.Thickness = 4
	obrys.Parent = t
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
