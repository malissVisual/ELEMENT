--!strict
-- Cesta urovni v okne krmeni (client/OknoKrmeni, autor 24. 12.: "kazda uroven at je jako vylepseni").
-- Rada kostek pro urovne 1 az 10. Kazda ukazuje, co prida: utok, zivoty a zlato za minutu. Siroke kostky jsou
-- rust: nova podoba mazlicka, u Junior navic krizeni. Dalsi uroven se plni odspodu, jak mazlicek ji, a kdyz je
-- plna, okno ji necha rozbit (rozbit). Vsechna cisla jsou ze stejnych vzorcu jako na serveru.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)

local KrmeniCesta = {}

local NEJVIC = Config.TVOROVE.MAX_LEVEL
local MEZERA = 4
local SIROKA = 38 -- o kolik je kostka rustu sirsi
KrmeniCesta.VYSKA = 96

export type Vlastnosti = { sila: number, zivoty: number, zlato: number }
-- Poradi radku v kostce i v okne: klic, obrazek
KrmeniCesta.RADKY = { { klic = "sila", ikona = "Souboj" }, { klic = "zivoty", ikona = "Krizeni" }, { klic = "zlato", ikona = "Zlato" } }

function KrmeniCesta.vlastnosti(druh: Druhy.Druh, level: number, trenink: Trenink.Stupne?): Vlastnosti
	local b = Boj.bojovnik(druh, level, nil, trenink)
	return { sila = b.sila, zivoty = b.maxZivoty, zlato = Druhy.prijem(druh, level, trenink) }
end

type Kostka = {
	ram: Frame,
	obtah: UIStroke,
	napln: Frame,
	titul: TextLabel,
	fajfka: Frame,
	radky: { TextLabel },
	portret: Frame?,
	x: number,
	w: number,
}

export type Cesta = {
	-- druh a trenink urcuji cisla, podil (0 az 1) naplneni dalsi urovne
	ukazat: (druh: Druhy.Druh, trenink: Trenink.Stupne?, level: number, podil: number) -> (),
	rozbit: (level: number, klidne: boolean) -> (), -- kostka teto urovne praskne a zezlatne
	krok: (cas: number) -> (), -- dalsi kostka se jemne hlasi
}

-- Uroven, na ktere mazlicek dostane novou podobu
local function faze(level: number): number?
	return if level > 1 and Druhy.faze(level) > Druhy.faze(level - 1) then Druhy.faze(level) else nil
end

function KrmeniCesta.postavit(rodic: GuiObject, x: number, y: number, sirka: number): Cesta
	local sirokych = 0
	for i = 1, NEJVIC do
		if faze(i) then
			sirokych += 1
		end
	end
	local zaklad = math.floor((sirka - (NEJVIC - 1) * MEZERA - sirokych * SIROKA) / NEJVIC)
	local H = KrmeniCesta.VYSKA
	local plocha = Styl.ram(rodic, "LevelPath", x, y, sirka, H)
	local kostky: { Kostka } = {}
	local kde = 0
	for i = 1, NEJVIC do
		local f = faze(i)
		local w = zaklad + (if f then SIROKA else 0)
		local ram = Styl.ram(plocha, "Level" .. i, kde, 0, w, H, Styl.KARTA, 10)
		Styl.nastred(ram)
		ram.ClipsDescendants = false
		local obtah = Styl.obtah(ram, Styl.INK, 2)
		local napln = Styl.ram(ram, "Fill", 0, 0, w, 0, Styl.ZELENA, 10)
		napln.AnchorPoint = Vector2.new(0, 1)
		napln.Position = UDim2.new(0, 0, 1, 0)
		Styl.plastika(ram, H, 5)
		local titul = Styl.text(ram, "Title", 4, 3, w - 8, 22, 18)
		titul.ZIndex = 3
		Styl.obrys(titul, 2)
		titul.Text = if f then Texty.KRMENI.uroven(i) else tostring(i)
		local fajfka = Obrazky.ikona(ram, "Fajfka", UDim2.fromOffset(w - 7, 7), 20)
		fajfka.ZIndex = 4
		fajfka.Visible = false
		local radky: { TextLabel } = {}
		local vlevo = if f then w - 53 else 4
		for r, radek in KrmeniCesta.RADKY do
			local rada = Styl.ram(ram, "Gain" .. r, vlevo, 25 + (r - 1) * 21, if f then 50 else w - 8, 20)
			rada.ZIndex = 3
			Styl.rada(rada, 2, if f then Enum.HorizontalAlignment.Left else nil)
			Styl.znak(rada, radek.ikona, 16, 1)
			local t = Styl.volnyText(rada, "Value", 20, 15, Styl.KREM, 2)
			Styl.obrys(t, 1.4)
			radky[r] = t
		end
		local portret: Frame? = nil
		if f then
			local misto = Obrazky.misto(ram, UDim2.fromOffset(25, 47), 44)
			misto.ZIndex = 3
			portret = misto
			local jmeno = Styl.text(ram, "Phase", 1, 69, 50, 19, 15, Styl.ZLATA)
			jmeno.ZIndex = 3
			Styl.obrys(jmeno, 1.4)
			jmeno.Text = Texty.FAZE[f] or ""
			if i == Druhy.LEVEL_KRIZENI then
				-- Od teto urovne smi do chovne
				local chovna = Obrazky.ikona(ram, "Chovna", UDim2.fromOffset(13, 14), 20)
				chovna.Name = "Breeding"
				chovna.ZIndex = 4
			end
		end
		kostky[i] = { ram = ram, obtah = obtah, napln = napln, titul = titul, fajfka = fajfka, radky = radky, portret = portret, x = kde + w / 2, w = w }
		kde += w + MEZERA
	end

	local ukazano = 0 -- uroven, kterou cesta prave ukazuje
	local klic = ""
	local naplneno = -1
	local plneni: Tween? = nil

	local function ukazat(druh: Druhy.Druh, trenink: Trenink.Stupne?, level: number, podil: number)
		local novy = `{druh.id}:{Trenink.stupen(trenink, "sila")}:{Trenink.stupen(trenink, "zivoty")}:{Trenink.stupen(trenink, "zlato")}`
		if novy ~= klic then
			klic = novy
			ukazano = 0
			local pred: Vlastnosti? = nil
			for i, k in kostky do
				local v = KrmeniCesta.vlastnosti(druh, i, trenink)
				for r, radek in KrmeniCesta.RADKY do
					local ted = (v :: any)[radek.klic] :: number
					local driv = if pred then (pred :: any)[radek.klic] :: number else 0
					k.radky[r].Text = if pred then "+" .. Styl.kratce(ted - driv) else Styl.kratce(ted)
				end
				pred = v
				if k.portret then
					Obrazky.portret(k.portret, druh.id, false, Druhy.faze(i))
				end
			end
		end
		if level ~= ukazano then
			ukazano = level
			naplneno = -1
			local barva = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
			for i, k in kostky do
				local hotova, dalsi = i < level, i == level + 1
				k.ram.BackgroundColor3 = if i == level then Styl.ZALOZKA elseif hotova then Styl.KARTA:Lerp(barva, 0.6) elseif dalsi then Styl.VYBRANA else Styl.VNITREK
				k.obtah.Color = if i == level then Styl.ZLATA elseif dalsi then Styl.KREM else Styl.INK
				k.obtah.Thickness = if i == level then 3 else 2
				k.obtah.Transparency = 0
				k.fajfka.Visible = hotova
				k.napln.Visible = dalsi
				k.titul.TextColor3 = if i <= level + 1 then Styl.KREM else Styl.TLUMENA
				for _, t in k.radky do
					t.TextColor3 = if i <= level + 1 then Styl.KREM else Styl.TLUMENA
				end
			end
		end
		local k = kostky[level + 1]
		if k and podil ~= naplneno then
			if plneni then
				plneni:Cancel()
				plneni = nil
			end
			local cil = UDim2.fromOffset(k.w, math.floor(H * math.clamp(podil, 0, 1)))
			if naplneno < 0 or podil < naplneno then
				k.napln.Size = cil
			else
				local pohyb = TweenService:Create(k.napln, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = cil })
				plneni = pohyb
				pohyb:Play()
			end
			naplneno = podil
		end
	end

	local function rozbit(level: number, klidne: boolean)
		local k = kostky[level]
		if not k then
			return
		end
		Styl.poskocit(k.ram, 1.3)
		if klidne then
			return
		end
		-- Strepy puvodni kostky odleti a spadnou
		for i = 1, 10 do
			local velikost = 9 + i % 3 * 4
			local barva = if i % 3 == 0 then Styl.ZLATA elseif i % 3 == 1 then Styl.ZELENA else Styl.VYBRANA
			local s = Styl.ram(plocha, "Shard", k.x, H / 2, velikost, velikost, barva, 3)
			s.AnchorPoint = Vector2.new(0.5, 0.5)
			s.ZIndex = 7
			Styl.obtah(s, Styl.INK, 2)
			local uhel = i / 10 * 2 * math.pi
			local sx, sy = k.x + math.cos(uhel) * (40 + i % 4 * 12), H / 2 + math.sin(uhel) * 46 - 26
			TweenService:Create(s, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(sx, sy), Rotation = i * 47 }):Play()
			TweenService:Create(s, TweenInfo.new(0.34, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.24), {
				Position = UDim2.fromOffset(sx + math.cos(uhel) * 14, sy + 90),
				Size = UDim2.fromOffset(2, 2),
				Rotation = i * 90,
			}):Play()
			task.delay(0.6, function()
				s:Destroy()
			end)
		end
	end

	local function krok(cas: number)
		local k = kostky[ukazano + 1]
		if k then
			k.obtah.Transparency = 0.35 + 0.35 * math.sin(cas * 3)
		end
		local ted = kostky[ukazano]
		if ted and ted.obtah.Transparency ~= 0 then
			ted.obtah.Transparency = 0
		end
	end

	return { ukazat = ukazat, rozbit = rozbit, krok = krok }
end

return KrmeniCesta
