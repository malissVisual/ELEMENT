--!strict
-- Pocitadla Gold, Food a Gems vlevo nahore (24. 12.: "mena zije"). Pri prirustku vyleti obrazky od hrace
-- k pocitadlu, ikona u kazdeho poskoci, cislo se dopocita a pod nim se ukaze "+N". Utrata bunku kratce
-- zacervena. Kdyz je HUD schovany (film, souboj, okno pres cely telefon), zmena pocka a prehraje se,
-- az je zase na co koukat. Sklizen a sber z ikon kresli Controllers/Sber sam, tady se pak jen dopocita cislo.
-- Meny jsou jedna lista s delicimi linkami. Prirustek se na chvili napise pod cislo, zadna bublina navic.
-- Bunka se jmenuje podle meny ("Zlato", "Jidlo", "Gemy"), je vysoka 46 a stred ikony ma na 25, 23:
-- podle toho k ni miri Sber a rovna se Jeskyne.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Styl = require(script.Parent.Styl)

local HudMena = {}

export type Popis = {
	jmeno: string, obrazek: string,
	x: number, sirka: number, barva: Color3, -- misto v liste
	zkratit: number, -- od teto castky se cislo pise zkracene (12.3k), jinak by se neveslo
}
export type Pocitadlo = {
	pod: (popis: string) -> (), -- drobny radek pod cislem (vydelek za minutu)
	nastavit: (hodnota: number, leti: boolean?) -> (), -- leti = obrazky k pocitadlu uz posila nekdo jiny
	tik: () -> (), -- prehraje, co cekalo na schovany HUD
}
type Let = { f: Frame, od: number, trva: number, p0: Vector2, p1: Vector2, p2: Vector2, velikost: number, dolet: () -> () }

local hrac = Players.LocalPlayer
local nahoda = Random.new()
local VYSKA = 46
local ZMENA = 1.3 -- sekund je pod cislem videt "+N"
local LET = 0.55 -- jak dlouho leti jeden obrazek
local ROZESTUP = 0.07
local NEJVYS = 6 -- obrazku na jeden prirustek

---------------------------------------------------------------------------------------------------
-- Let obrazku. Kazdy obrazek je par desitek ramecku, proto se po doletu schova a pouzije znovu.
---------------------------------------------------------------------------------------------------

local vrstva: ScreenGui? = nil
local lety: { Let } = {}
local volne: { [string]: { Frame } } = {}
local spojeni: RBXScriptConnection? = nil

local function platno(): ScreenGui
	local g = vrstva
	if g then
		return g
	end
	local nove = Instance.new("ScreenGui")
	nove.Name = "HudLety"
	nove.ResetOnSpawn = false
	nove.DisplayOrder = 5 -- nad okny: odmena vyletne i z otevreneho okna
	nove.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	nove.Parent = hrac:WaitForChild("PlayerGui")
	vrstva = nove
	return nove
end

local function hybat()
	local ted = os.clock()
	for i = #lety, 1, -1 do
		local l = lety[i]
		local u = (ted - l.od) / l.trva
		if u >= 1 then
			table.remove(lety, i)
			l.f.Visible = false
			local klic = l.f:GetAttribute("Icon")
			if typeof(klic) == "string" then
				table.insert(volne[klic], l.f)
			end
			l.dolet()
		elseif u >= 0 then
			local v = u * u * (1.6 - 0.6 * u)
			local bod = l.p0:Lerp(l.p1, v):Lerp(l.p1:Lerp(l.p2, v), v)
			-- Vyskoci, chvili je nejvetsi a k desticce se zmensi
			local m = l.velikost * (if u < 0.2 then 0.4 + 4 * u else 1.2 - 0.5 * (u - 0.2))
			l.f.Position = UDim2.fromOffset(bod.X, bod.Y)
			l.f.Size = UDim2.fromOffset(m, m)
			l.f.Rotation = 40 * math.sin(u * 7 + i)
			l.f.Visible = true
		end
	end
	if #lety == 0 and spojeni then
		spojeni:Disconnect()
		spojeni = nil
	end
end

-- Odkud prirustek vyleti: od postavy, kdyz ji je videt, jinak od stredu obrazovky
local function odkud(): Vector2
	local plocha = platno().AbsoluteSize
	local stred = plocha * Vector2.new(0.5, 0.55)
	local kamera = workspace.CurrentCamera
	local postava = hrac.Character
	if Okna.jeOtevrene() or not kamera or not postava then
		return stred
	end
	local bod, videt = kamera:WorldToScreenPoint(postava:GetPivot().Position + Vector3.new(0, 2, 0))
	return if videt then Vector2.new(bod.X, bod.Y) else stred
end

local function vyslat(obrazek: string, kolik: number, kam: Vector2, meritko: number, dolet: (poradi: number) -> ())
	local rodic = platno()
	local start = odkud()
	local velikost = 30 * math.max(meritko, 0.6)
	local ted = os.clock()
	volne[obrazek] = volne[obrazek] or {}
	for i = 1, kolik do
		local f = table.remove(volne[obrazek])
		if not f then
			f = Instance.new("Frame")
			f.Name = "Coin"
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.BackgroundTransparency = 1
			f.Visible = false
			Obrazky.nastav(f, obrazek)
			f.Parent = rodic
		end
		local p0 = start + Vector2.new(nahoda:NextNumber(-40, 40), nahoda:NextNumber(-30, 24)) * meritko
		table.insert(lety, {
			f = f,
			od = ted + (i - 1) * ROZESTUP,
			trva = LET,
			p0 = p0,
			p1 = Vector2.new(p0.X + (kam.X - p0.X) * 0.3 + nahoda:NextNumber(-50, 50) * meritko, math.min(p0.Y, kam.Y + 90 * meritko) - nahoda:NextNumber(10, 60) * meritko),
			p2 = kam,
			velikost = velikost,
			dolet = function()
				dolet(i)
			end,
		})
	end
	if not spojeni then
		spojeni = RunService.RenderStepped:Connect(hybat)
	end
end

-- Leti uz obrazky teto meny z ikon nad budovami (Controllers/Sber)? Zlato ma vlastni obrazek, ostatni je jidlo.
local function letiSber(obrazek: string): boolean
	local plocha = hrac:FindFirstChildOfClass("PlayerGui")
	local sber = plocha and plocha:FindFirstChild("Sber")
	local jeho = sber and sber:FindFirstChild("Lety")
	if not jeho or obrazek == "Gemy" then
		return false
	end
	for _, f in jeho:GetChildren() do
		local klic = f:GetAttribute("Icon")
		if klic ~= nil and (klic == "Zlato") == (obrazek == "Zlato") then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------------------------------
-- Lista a jeji bunky
---------------------------------------------------------------------------------------------------

function HudMena.lista(rodic: Frame, x: number, y: number): Frame
	local lista = Styl.ram(rodic, "Meny", x, y, 0, VYSKA, Styl.PANEL, Styl.ROH)
	Styl.podlozka(lista)
	Styl.stin(lista)
	return lista
end

-- jeVidet = kouka hrac prave na listu?
function HudMena.pocitadlo(lista: Frame, p: Popis, jeVidet: () -> boolean): Pocitadlo
	local karta = Styl.ram(lista, p.jmeno, p.x, 0, p.sirka, VYSKA)
	-- Zabarveni pri zmene, jinak neni videt
	local zablesk = Styl.ram(karta, "Flash", 4, 4, p.sirka - 8, VYSKA - 8, p.barva, 8)
	zablesk.BackgroundTransparency = 1
	if p.x > 0 then
		local linka = Styl.ram(karta, "Line", -1, 0, 2, VYSKA, Styl.OKRAJ)
		linka.BackgroundTransparency = 0.4
	end
	local DOMA = UDim2.fromOffset(25, 23)
	local ikona = Obrazky.ikona(karta, p.obrazek, DOMA, 34)
	local podCislem = Styl.text(karta, "Label", 48, 24, p.sirka - 54, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local cislo = Styl.text(karta, "Cislo", 48, 10, p.sirka - 54, 26, 22, Styl.TEXT, Enum.TextXAlignment.Left)
	cislo.Text = "0"

	-- Druhy radek: vydelek za minutu, po zmene chvili "+N". Bez nej stoji cislo uprostred vysky.
	local vydelek = ""
	local zmenaPoradi, zmenaVidet = 0, false
	local function druhyRadek(popis: string, barva: Color3)
		podCislem.Text, podCislem.TextColor3 = popis, barva
		cislo.Position = UDim2.fromOffset(48, if popis == "" then 10 else 2)
	end

	local cil: number? = nil -- posledni hodnota ze serveru
	local prehrano = 0 -- hodnota, ke ktere uz cislo jde
	local videt = 0 -- co je prave napsane
	local od, doKam, zacatek = 0, 0, 0
	local bezi, vzduch, cizi = false, false, false

	local function napsat()
		cislo.Text = if videt >= p.zkratit then Styl.kratce(videt) else Styl.sCarkami(videt)
	end

	local function dopocitat(barva: Color3)
		od, doKam, zacatek = videt, prehrano, os.clock()
		cislo.TextColor3 = barva
		if bezi then
			return
		end
		bezi = true
		task.spawn(function()
			local u = 0
			while u < 1 do
				RunService.RenderStepped:Wait()
				u = math.min(1, (os.clock() - zacatek) / 0.5)
				videt = if u >= 1 then doKam else math.floor(od + (doKam - od) * (1 - (1 - u) * (1 - u)))
				napsat()
			end
			cislo.TextColor3 = Styl.TEXT
			bezi = false
		end)
	end

	local function poskok()
		ikona.Position = DOMA - UDim2.fromOffset(0, 8)
		ikona.Rotation = -14
		TweenService:Create(ikona, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = DOMA, Rotation = 0 }):Play()
	end

	local function blik(barva: Color3)
		zablesk.BackgroundColor3, zablesk.BackgroundTransparency = barva, 0.65
		TweenService:Create(zablesk, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
	end

	local function napisZmeny(popis: string, barva: Color3)
		zmenaPoradi += 1
		local poradi = zmenaPoradi
		zmenaVidet = true
		druhyRadek(popis, barva)
		task.delay(ZMENA, function()
			if poradi == zmenaPoradi then
				zmenaVidet = false
				druhyRadek(vydelek, Styl.TLUMENA)
			end
		end)
	end

	local prehrat: () -> ()
	function prehrat()
		local kam = cil
		if kam == nil or kam == prehrano or vzduch or not jeVidet() then
			return
		end
		local rozdil = kam - prehrano
		prehrano = kam
		local leti = cizi or letiSber(p.obrazek)
		cizi = false
		if rozdil < 0 then
			dopocitat(Styl.CHYBI)
			blik(Styl.CERVENA)
			napisZmeny("-" .. Styl.kratce(-rozdil), Styl.CHYBI)
			return
		end
		vzduch = true
		local function pristalo()
			vzduch = false
			prehrat() -- co prislo mezitim
		end
		if leti then
			task.delay(LET, function()
				dopocitat(p.barva)
				blik(p.barva)
				poskok()
				pristalo()
			end)
			return
		end
		local kolik = math.clamp(math.ceil(math.log10(rozdil + 1) * 2), 1, NEJVYS)
		local meritko = karta.AbsoluteSize.Y / VYSKA
		vyslat(p.obrazek, kolik, karta.AbsolutePosition + Vector2.new(25, 23) * meritko, meritko, function(poradi: number)
			poskok()
			if poradi == 1 then
				dopocitat(p.barva)
				blik(p.barva)
				napisZmeny("+" .. Styl.kratce(rozdil), p.barva)
			end
			if poradi == kolik then
				pristalo()
			end
		end)
	end

	return {
		pod = function(popis: string)
			if popis ~= vydelek then
				vydelek = popis
				if not zmenaVidet then
					druhyRadek(vydelek, Styl.TLUMENA)
				end
			end
		end,
		nastavit = function(hodnota: number, leti: boolean?)
			if cil == nil then
				-- Prvni stav po vstupu do hry: jen napsat
				cil, prehrano, videt = hodnota, hodnota, hodnota
				napsat()
				return
			end
			if cil == hodnota then
				return
			end
			cil = hodnota
			cizi = leti == true
			prehrat()
		end,
		tik = prehrat,
	}
end

return HudMena
