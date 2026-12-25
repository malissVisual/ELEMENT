--!strict
-- Pocitadla Gold, Food a Gems vlevo nahore (24. 12.: "mena zije"). Pri prirustku vyleti obrazky od hrace
-- k pocitadlu, ikona u kazdeho poskoci, cislo se dopocita a pod nim se ukaze "+N". Utrata bunku kratce
-- zacervena. Kdyz je HUD schovany (film, souboj, okno pres cely telefon), zmena pocka a prehraje se,
-- az je zase na co koukat. Sklizen a sber z ikon kresli Controllers/Sber sam, tady se pak jen dopocita cislo.
-- Vzhled je z navrhu art/navrh-ui/n_hud.png: kazda mena ma svou tmavou desku a ikonu, ktera pres ni precniva.
-- Prirustek se na chvili napise pod cislo, zadna bublina navic. Pod menami lezi zlate tlacitko sberu.
-- Pruhledny ramecek kolem desky se jmenuje podle meny ("Zlato", "Jidlo", "Gemy") a stred ikony ma na 25/46 a 23/46
-- sve vysky od leveho horniho rohu: podle toho k ni miri Sber a rovna se Jeskyne.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Texty = require(game:GetService("ReplicatedStorage").Shared.Texty)
local Desky = require(script.Parent.Desky)
local HudDesky = require(script.Parent.HudDesky)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Styl = require(script.Parent.Styl)

local HudMena = {}

export type Popis = {
	jmeno: string, obrazek: string, -- jmeno je i klic do MISTA
	barva: Color3, -- cislo a deska pri prirustku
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
local BILA = Color3.new(1, 1, 1)
local STRED = Vector2.new(25, 23) / 46 -- stred ikony v nasobcich vysky ramecku
-- Ramecky v bodech navrhu: levy roh, sirka a vyska (vysku ma ramecek stejnou jako deska)
local MISTA: { [string]: { x: number, y: number, w: number, h: number, deska: number, velka: boolean? } } = {
	Zlato = { x = 18, y = 26, w = 282, h = 72, deska = 12, velka = true },
	Jidlo = { x = 21.7, y = 118, w = 158.3, h = 54, deska = 8.3 },
	Gemy = { x = 187.7, y = 118, w = 148.3, h = 54, deska = 8.3 },
}
HudMena.SBER_Y = 196 -- kde zacina tlacitko sberu
HudMena.POD_SBEREM = 300 -- a kde je pod nim misto pro ukol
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

function HudMena.lista(gui: ScreenGui, rodic: Frame): Desky.Platno
	local p = HudDesky.platno(rodic, "Meny", 336, 278)
	HudDesky.sleduj(gui, function(_: Vector2, m: number)
		Desky.meritko(p, m)
	end)
	return p
end

-- jeVidet = kouka hrac prave na listu?
function HudMena.pocitadlo(lista: Desky.Platno, p: Popis, jeVidet: () -> boolean): Pocitadlo
	local misto = MISTA[p.jmeno]
	local velka = misto.velka == true
	local karta = Desky.ram(lista.f, p.jmeno, misto.x, misto.y, misto.w, misto.h)
	local deska = Desky.deska(lista, karta, "Plate", misto.deska, 0, misto.w - misto.deska, misto.h, HudDesky.TMAVA, if velka then 20 else 16, 8)
	local ikona = HudDesky.ikona(karta, p.obrazek, if velka then -8 else -5.7, if velka then -12 else -10, if velka then 94 else 70)
	local textX = if velka then 88 else 64
	local textW = misto.w - textX - 6
	local vlevo = Enum.TextXAlignment.Left
	local podCislem = Desky.drobny(lista, karta, "Label", textX + 2, if velka then 38 else 31, textW - 2, if velka then 26 else 18, if velka then 19 else 17, vlevo)
	local velikost = if velka then 37 else 30
	local cislo = Desky.napis(lista, karta, "Cislo", textX, 0, textW, misto.h, velikost, vlevo)
	cislo.Text = "0"
	local svetla = p.barva:Lerp(BILA, 0.45) -- pismo v barve meny, na modre desce citelne

	-- Druhy radek: vydelek za minutu, po zmene chvili "+N". Bez nej stoji cislo uprostred vysky.
	local vydelek = ""
	local zmenaPoradi, zmenaVidet = 0, false
	local function druhyRadek(popis: string, barva: Color3)
		podCislem.Text, podCislem.TextColor3 = popis, barva
		local vyska = if popis == "" then misto.h elseif velka then 42 else 34
		Desky.dat(cislo, textX, velikost * 0.06, textW, vyska)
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
			cislo.TextColor3 = BILA
			bezi = false
		end)
	end

	-- Deska kratce chytne barvu meny a cukne, jako by na ni mince dopadla
	local blikPoradi = 0
	local function blik(barva: Color3)
		blikPoradi += 1
		local poradi = blikPoradi
		Desky.podoba(deska, HudDesky.TMAVA:Lerp(barva, 0.55))
		deska.tlak.k(0, 38, 0.42)
		deska.tlak.strc(22)
		task.delay(0.16, function()
			if poradi == blikPoradi then
				Desky.podoba(deska, HudDesky.TMAVA)
			end
		end)
	end

	local function napisZmeny(popis: string, barva: Color3)
		zmenaPoradi += 1
		local poradi = zmenaPoradi
		zmenaVidet = true
		druhyRadek(popis, barva)
		task.delay(ZMENA, function()
			if poradi == zmenaPoradi then
				zmenaVidet = false
				druhyRadek(vydelek, BILA)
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
			dopocitat(Desky.CHYBI)
			blik(Desky.CERVENA)
			napisZmeny("-" .. Styl.kratce(-rozdil), Desky.CHYBI)
			return
		end
		vzduch = true
		local function pristalo()
			vzduch = false
			prehrat() -- co prislo mezitim
		end
		if leti then
			task.delay(LET, function()
				dopocitat(svetla)
				blik(p.barva)
				ikona.skok()
				pristalo()
			end)
			return
		end
		local kolik = math.clamp(math.ceil(math.log10(rozdil + 1) * 2), 1, NEJVYS)
		local vyska = karta.AbsoluteSize.Y
		vyslat(p.obrazek, kolik, karta.AbsolutePosition + STRED * vyska, vyska / 46, function(poradi: number)
			ikona.skok()
			if poradi == 1 then
				dopocitat(svetla)
				blik(p.barva)
				napisZmeny("+" .. Styl.kratce(rozdil), svetla)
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
					druhyRadek(vydelek, BILA)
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

-- Tlacitko, ktere vybere zlato ze vsech habitatu. Co se po klepnuti stane, urcuje Controllers/Hud.
export type Sber = {
	t: Frame,
	nastavit: (zamceno: boolean, ceka: number) -> (), -- bez passu zamek, bez zlata sede, jinak zlate s castkou
	pobidnout: () -> (), -- nektera pokladna je plna
}

function HudMena.sber(lista: Desky.Platno, akce: () -> ()): Sber
	local d = Desky.deska(lista, lista.f, "Vybrat", 30, HudMena.SBER_Y, 250, 70, Desky.ZLATA, 28, 12, 0.55)
	d.t.Visible = false
	local ikona = HudDesky.ikona(d.lic, "Zlato", 8, 0, 70)
	local napis = Desky.napis(lista, d.lic, "Caption", 80, 0, 158, 70, 38)
	Desky.klik(lista, d, akce, ikona.nad)
	return {
		t = d.t,
		nastavit = function(zamceno: boolean, ceka: number)
			Obrazky.nastav(ikona.f, if zamceno then "Zamek" else "Zlato")
			napis.Text = if zamceno or ceka <= 0 then Texty.VYBRAT else "+" .. (if ceka < 100000 then Styl.sCarkami(ceka) else Styl.kratce(ceka))
			Desky.podoba(d, if zamceno then HudDesky.MODRA elseif ceka > 0 then Desky.ZLATA else Desky.VYPNUTA)
		end,
		pobidnout = function()
			ikona.skok()
			d.tlak.strc(-14)
		end,
	}
end

return HudMena
