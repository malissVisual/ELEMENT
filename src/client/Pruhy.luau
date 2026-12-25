--!strict
-- Pruhy nahore uprostred (zadani 24. 12.: "vrsi se az 5 pruhu naraz"). Pravidlo: videt jsou nejvys dva.
-- Pocitaji se i pruhy, ktere kresli nekdo jiny: ukazatel trati v pristavu, karta dorusteni
-- a prijezd kapitana. Zbyle misto rozdeli tenhle modul:
--   hlaska   objevi se na par sekund (odmena posadky, kus mapy). Ceka ve fronte, cas ji bezi, jen kdyz je videt.
--   trvaly   chce byt videt, dokud ma `chci` (pozvanka na lov, odpocet pocasi). Hlasce misto na chvili uvolni.
-- Pri stavbe, scene s vlastni kamerou a otevrenem okne se vsechno schova a cas stoji.
-- Pruhy vypnute vrstvy (novy hrac na ne jeste nema narok, client/Odemceni) misto nezabiraji.
-- Vlastnik pruhu meni jen jeho obsah a velikost. Misto, meritko a viditelnost ridi tenhle modul.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BlackwakeGui = require(script.Parent.BlackwakeGui)
local Okna = require(script.Parent.Okna)

local Pruhy = {}

local NEJVYS = 2
local MEZERA = 6 -- px mezi pruhy
local RADA, POD_RADOU = 12, 66 -- pruh stoji vedle men, kdyz se tam vejde, jinak pod nimi (body navrhu)
local KROK = 0.1 -- jak casto se rozhoduje (sekundy)

export type Pruh = {
	ram: GuiObject,
	gui: ScreenGui,
	mera: UIScale,
	priorita: number, -- jen trvale: od 50 stoji pruh nad hlaskami, pod 50 az pod nimi
	chci: boolean,
	hlaska: boolean, -- prave v nem bezi hlaska
	videt: boolean,
	x: number, -- posun od stredu obrazovky
	y: number,
	pohyb: Tween?,
}
type Hlaska = { pruh: Pruh, zbyva: number, vyprsi: number, bezi: boolean, priprav: () -> () }
type Zajemce = { pruh: Pruh, hlaska: Hlaska?, vaha: number, poradi: number }

local hrac = Players.LocalPlayer
local pruhy: { Pruh } = {}
local fronta: { Hlaska } = {}

-- ram je ukotveny za stred horni hrany, velikost ma v bodech navrhu
function Pruhy.novy(gui: ScreenGui, ram: GuiObject, priorita: number): Pruh
	ram.AnchorPoint = Vector2.new(0.5, 0)
	ram.Visible = false
	local mera = Instance.new("UIScale")
	mera.Parent = ram
	local p: Pruh = { ram = ram, gui = gui, mera = mera, priorita = priorita, chci = false, hlaska = false, videt = false, x = 0, y = 0, pohyb = nil }
	table.insert(pruhy, p)
	return p
end

local function vyradit(i: number)
	local h = fronta[i]
	if h.bezi then
		h.pruh.hlaska = false
	end
	table.remove(fronta, i)
end

-- priprav() naplni pruh az ve chvili, kdy na nej prijde rada. vydrzi = po kolika sekundach cekani uz nema
-- zprava smysl. nahradit = zahodi starsi hlasky tehoz pruhu (novy kus mapy misto stareho).
function Pruhy.ohlasit(p: Pruh, sekund: number, priprav: () -> (), vydrzi: number?, nahradit: boolean?)
	if nahradit then
		for i = #fronta, 1, -1 do
			if fronta[i].pruh == p then
				vyradit(i)
			end
		end
	end
	table.insert(fronta, { pruh = p, zbyva = sekund, vyprsi = os.clock() + (vydrzi or 90), bezi = false, priprav = priprav })
end

-- Je prave videt nejaky pruh? Stitek lovu (Controllers/Lov) mu uvolni misto v horni rade.
function Pruhy.nejaky(): boolean
	for _, p in pruhy do
		if p.videt and p.gui.Enabled then
			return true
		end
	end
	return false
end

function Pruhy.meritko(gui: ScreenGui): number
	return math.clamp(math.min(gui.AbsoluteSize.X / 790, gui.AbsoluteSize.Y / 500), 0.72, 1)
end

-- Stavi se, bezi scena s vlastni kamerou, stoji uvodni zed nebo je otevrene okno: zadne pruhy navic
function Pruhy.ruseno(): boolean
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	if not plocha or Okna.jeOtevrene() or hrac:GetAttribute("Prilet") ~= nil then
		return true
	end
	local builder = plocha:FindFirstChild("IslandBuilder")
	local kamera = workspace.CurrentCamera
	if (builder and builder:IsA("ScreenGui") and builder.Enabled) or not kamera or kamera.CameraType == Enum.CameraType.Scriptable then
		return true
	end
	local hud = plocha:FindFirstChild("Hud")
	local okno = hud and hud:FindFirstChild("Okno", true)
	return okno ~= nil and okno:IsA("GuiObject") and okno.Visible
end

-- Kolik pruhu nahore kresli nekdo jiny a kde pod nimi je volno (y v bodech obrazovky vuci `gui`)
local function cizi(gui: ScreenGui): (number, number)
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local pocet = 0
	local dole = RADA * BlackwakeGui.meritkoHudu(gui)
	local function pridat(jmenoGui: string, jmeno: string, posouva: boolean)
		local g = plocha and plocha:FindFirstChild(jmenoGui)
		local o = g and g:FindFirstChild(jmeno, true)
		if g and g:IsA("ScreenGui") and g.Enabled and o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.Y > 0 then
			pocet += 1
			if posouva then
				dole = math.max(dole, o.AbsolutePosition.Y - gui.AbsolutePosition.Y + o.AbsoluteSize.Y + MEZERA)
			end
		end
	end
	pridat("BlackwakeHUD", "Run", true)
	pridat("GrowCard", "Card", true)
	pridat("CaptainArrives", "Banner", false) -- stoji niz a pozvance na lov se vyhyba sam
	return pocet, dole
end

-- Panel vybehu nebo jine okno pres stred obrazovky: pruh by pod nim jen prekazel
local function zakryto(gui: ScreenGui, stred: number, sirka: number, vyska: number, y: number): boolean
	local panel = hrac:GetAttribute("PanelVybehu")
	if typeof(panel) ~= "Rect" then
		return false
	end
	local vlevo = gui.AbsolutePosition.X + stred - sirka / 2
	local nahore = gui.AbsolutePosition.Y + y
	return vlevo < panel.Max.X and vlevo + sirka > panel.Min.X and nahore < panel.Max.Y and nahore + vyska > panel.Min.Y
end

-- Kde v dane vysce konci levy sloupec pod menami (Collect, ukol, milnik), 0 = nic tam nestoji
local function levySloupec(gui: ScreenGui, y: number, vyska: number): number
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local hud = plocha and plocha:FindFirstChild("Hud")
	if not hud or not hud:IsA("ScreenGui") or not hud.Enabled then
		return 0
	end
	local kraj = 0
	for _, jmeno in { "Vybrat", "Rada", "Goal" } do
		local o = hud:FindFirstChild(jmeno, true)
		if o and o:IsA("GuiObject") and o.Visible then
			local roh = o.AbsolutePosition - gui.AbsolutePosition
			if roh.Y < y + vyska and roh.Y + o.AbsoluteSize.Y > y then
				kraj = math.max(kraj, roh.X + o.AbsoluteSize.X)
			end
		end
	end
	return kraj
end

local function posunout(p: Pruh, x: number, y: number)
	local cil = UDim2.new(0.5, x, 0, y)
	local popis: TweenInfo
	if not p.videt then
		p.videt = true
		p.ram.Position = cil - UDim2.fromOffset(0, 28)
		p.ram.Visible = true
		popis = TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	elseif math.abs(p.y - y) > 1 or math.abs(p.x - x) > 1 then
		popis = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	else
		return
	end
	p.x, p.y = x, y
	if p.pohyb then
		p.pohyb:Cancel()
	end
	local t = TweenService:Create(p.ram, popis, { Position = cil })
	p.pohyb = t
	t:Play()
end

-- Kdo by chtel byt videt, nejdulezitejsi prvni
local function zajemci(): { Zajemce }
	local seznam: { Zajemce } = {}
	local obsazene: { [Pruh]: boolean } = {}
	local prvni = true
	for i, h in fronta do
		if not h.pruh.gui.Enabled then
			obsazene[h.pruh] = true
		elseif h.bezi then
			obsazene[h.pruh] = true
			prvni = false
			table.insert(seznam, { pruh = h.pruh, hlaska = h, vaha = 100, poradi = i })
		end
	end
	for i, h in fronta do
		if not h.bezi and not obsazene[h.pruh] then
			obsazene[h.pruh] = true
			-- Druha hlaska naraz jen tehdy, kdyz o misto nestoji pozvanka
			table.insert(seznam, { pruh = h.pruh, hlaska = h, vaha = if prvni then 90 else 50, poradi = i })
			prvni = false
		end
	end
	for i, p in pruhy do
		if p.chci and p.gui.Enabled and not obsazene[p] then
			table.insert(seznam, { pruh = p, hlaska = nil, vaha = p.priorita, poradi = 1000 + i })
		end
	end
	table.sort(seznam, function(a: Zajemce, b: Zajemce): boolean
		return if a.vaha ~= b.vaha then a.vaha > b.vaha else a.poradi < b.poradi
	end)
	return seznam
end

local function rozhodnout(dt: number)
	local ted = os.clock()
	for i = #fronta, 1, -1 do
		local h = fronta[i]
		if (h.bezi and h.zbyva <= 0) or (not h.bezi and ted > h.vyprsi) then
			vyradit(i)
		end
	end
	local videt: { [Pruh]: boolean } = {}
	-- Rozmery obrazovky z vrstvy, ktera je zapnuta
	local prvniPruh: Pruh? = nil
	for _, p in pruhy do
		if p.gui.Enabled then
			prvniPruh = p
			break
		end
	end
	if prvniPruh and not Pruhy.ruseno() then
		local gui = prvniPruh.gui
		local pocet, y = cizi(gui)
		local m = Pruhy.meritko(gui)
		local vlevo, vpravo = BlackwakeGui.horniMezera(gui)
		local stred = gui.AbsoluteSize.X / 2
		local vybrani: { Zajemce } = {}
		for _, z in zajemci() do
			if #vybrani < NEJVYS - pocet then
				table.insert(vybrani, z)
			end
		end
		-- Pozvanka s tlacitky drzi misto nahore, hlasky prijizdeji pod ni
		table.sort(vybrani, function(a: Zajemce, b: Zajemce): boolean
			local hornA, hornB = a.pruh.priorita >= 50, b.pruh.priorita >= 50
			if hornA ~= hornB then
				return hornA
			end
			return if a.vaha ~= b.vaha then a.vaha > b.vaha else a.poradi < b.poradi
		end)
		for _, z in vybrani do
			local p, h = z.pruh, z.hlaska
			local pul = p.ram.Size.X.Offset * m / 2
			if stred - pul < vlevo or stred + pul > vpravo then
				y = math.max(y, POD_RADOU * BlackwakeGui.meritkoHudu(gui))
			end
			-- Na uzke obrazovce (tablet, male okno) by pruh pod menami prekryl ukol vlevo: uhne doprava
			local function kam(): number
				local kraj = levySloupec(gui, y, p.ram.Size.Y.Offset * m)
				return if kraj > 0 then math.max(stred, math.min(kraj + 8 + pul, vpravo - pul)) else stred
			end
			if h and not h.bezi then
				if zakryto(gui, kam(), 2 * pul, p.ram.Size.Y.Offset * m, y) then
					continue
				end
				h.bezi = true
				p.hlaska = true
				h.priprav()
			end
			local vyska = p.ram.Size.Y.Offset * m
			local x = kam()
			if zakryto(gui, x, p.ram.Size.X.Offset * m, vyska, y) then
				continue
			end
			if h then
				h.zbyva -= dt
			end
			p.mera.Scale = m
			posunout(p, x - stred, y)
			videt[p] = true
			y += vyska + MEZERA
		end
	end
	for _, p in pruhy do
		if p.videt and not videt[p] then
			p.videt = false
			p.ram.Visible = false
		end
	end
end

local od = 0
RunService.Heartbeat:Connect(function(dt: number)
	od += dt
	if od >= KROK then
		local ubehlo = od
		od = 0
		rozhodnout(ubehlo)
	end
end)

return Pruhy
