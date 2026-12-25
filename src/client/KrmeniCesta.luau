--!strict
-- Cesta urovni v okne krmeni (client/OknoKrmeni): policka urovni 1 az 10 spojena linkou. Hotova jsou zelena,
-- soucasna zlata, dalsi se plni odspodu, jak mazlicek ji, a kdyz je plna, okno ji necha rozbit (rozbit).
-- Urovne, kde mazlicek vyroste, jsou velke karty s jeho novou podobou. Co dalsi uroven prida, ukazuji cisla
-- vpravo v okne. Vsechna cisla jsou ze stejnych vzorcu jako na serveru.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Obrazky = require(script.Parent.Obrazky)
local Styl = require(script.Parent.Styl)
local Zivly = require(script.Parent.Zivly)

local KrmeniCesta = {}

local NEJVIC = Config.TVOROVE.MAX_LEVEL
KrmeniCesta.VYSKA = 80
local MEZERA = 6
local POLE = 32 -- policko bezne urovne
local POLE_TED = 36 -- a te soucasne
local KARTA = 70 -- sirka karty s novou podobou

export type Vlastnosti = { sila: number, zivoty: number, zlato: number }
-- Poradi radku v okne: klic, obrazek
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
	portret: Frame?, -- jen karta s novou podobou
	jmeno: TextLabel?,
	clona: Frame?,
	x: number,
}

export type Cesta = {
	ukazat: (druh: Druhy.Druh, level: number, podil: number) -> (), -- podil (0 az 1) = naplneni dalsi urovne
	rozbit: (level: number, klidne: boolean) -> (), -- policko teto urovne praskne a zezlatne
	krok: (cas: number) -> (), -- dalsi policko se jemne hlasi
}

-- Uroven, na ktere mazlicek dostane novou podobu
local function faze(level: number): number?
	return if level > 1 and Druhy.faze(level) > Druhy.faze(level - 1) then Druhy.faze(level) else nil
end

-- Sirka cesty: 7 policek, 3 karty a 9 mezer = 488 bodu
function KrmeniCesta.postavit(rodic: GuiObject, x: number, y: number, sirka: number): Cesta
	local H = KrmeniCesta.VYSKA
	local plocha = Styl.ram(rodic, "LevelPath", x, y, sirka, H)
	Styl.ram(plocha, "Track", POLE / 2, H / 2 - 2, sirka - POLE / 2 - KARTA / 2, 4, Styl.VYBRANA)
	local ujeto = Styl.ram(plocha, "Done", POLE / 2, H / 2 - 2, 0, 4, Styl.ZELENA)
	local kostky: { Kostka } = {}
	local kde = 0
	for i = 1, NEJVIC do
		local f = faze(i)
		local w, h = if f then KARTA else POLE, if f then H else POLE
		local ram = Styl.ram(plocha, "Level" .. i, kde, (H - h) / 2, w, h, Styl.KARTA)
		Styl.vyrez(ram)
		Styl.nastred(ram)
		local obtah = Styl.obtah(ram, Styl.OKRAJ, 3)
		local napln = Styl.ram(ram, "Fill", 0, 0, w, h, Styl.ZELENA)
		napln.AnchorPoint = Vector2.new(0, 1)
		napln.Position = UDim2.fromScale(0, 1)
		napln.Size = UDim2.fromScale(1, 0)
		local titul: TextLabel
		local fajfka: Frame
		local portret: Frame? = nil
		local jmeno: TextLabel? = nil
		local clona: Frame? = nil
		if f then
			napln.BackgroundTransparency = 0.3 -- pod ni je obrazek zivlu
			portret = Obrazky.misto(ram, UDim2.fromOffset(w / 2, 36), 46);
			(portret :: Frame).ZIndex = 3
			local tma = Styl.ram(ram, "Locked", 0, 0, w, h, Styl.INK)
			tma.BackgroundTransparency = 0.5
			tma.ZIndex = 4
			clona = tma
			-- Text lezi na desce jako jeji dite: vlastni text prvku s deskou by zustal pod ni
			local deska = Styl.ram(ram, "TitleBox", 5, 5, 24, 20, Styl.DRAHA, 6)
			deska.ZIndex = 5
			titul = Styl.text(deska, "Title", 0, 0, 24, 20, 15)
			fajfka = Obrazky.ikona(ram, "Fajfka", UDim2.fromOffset(w - 15, 15), 20)
			local popis = Styl.text(ram, "Phase", 4, h - 22, w - 8, 18, 15)
			popis.ZIndex = 5
			popis.Text = Texty.FAZE[f] or ""
			jmeno = popis
		else
			titul = Styl.text(ram, "Title", 0, 0, w, h, 18)
			titul.Size = UDim2.fromScale(1, 1)
			titul.ZIndex = 3
			fajfka = Obrazky.ikona(ram, "Fajfka", UDim2.fromScale(0.5, 0.5), 22)
		end
		titul.Text = tostring(i)
		fajfka.ZIndex = 5
		fajfka.Visible = false
		kostky[i] = { ram = ram, obtah = obtah, napln = napln, titul = titul, fajfka = fajfka, portret = portret, jmeno = jmeno, clona = clona, x = kde + w / 2 }
		kde += w + MEZERA
	end

	local ukazano = 0 -- uroven, kterou cesta prave ukazuje
	local ukazanyDruh = ""
	local naplneno = -1
	local plneni: Tween? = nil

	local function ukazat(druh: Druhy.Druh, level: number, podil: number)
		if druh.id ~= ukazanyDruh then
			ukazanyDruh = druh.id
			ukazano = 0
			for i, k in kostky do
				if k.portret then
					Zivly.karta(k.ram, druh.elementy[1], 10)
					Obrazky.portret(k.portret, druh.id, false, Druhy.faze(i))
				end
			end
		end
		if level ~= ukazano then
			ukazano = level
			naplneno = -1
			ujeto.Size = UDim2.fromOffset(math.max(0, kostky[level].x - POLE / 2), 4)
			for i, k in kostky do
				local hotova, ted, dalsi = i < level, i == level, i == level + 1
				k.fajfka.Visible = hotova
				k.napln.Visible = dalsi
				k.napln.Size = UDim2.fromScale(1, 0)
				local barva = if i <= level + 1 then Styl.TEXT else Styl.TLUMENA
				k.titul.TextColor3 = barva
				k.obtah.Color = if ted then Styl.VYBER elseif dalsi then Styl.BILA else Styl.OKRAJ
				k.obtah.Transparency = 0
				if k.portret then
					k.obtah.Enabled = ted or dalsi
					if k.clona then
						k.clona.Visible = i > level + 1
					end
					if k.jmeno then
						k.jmeno.TextColor3 = barva
					end
				else
					k.titul.Visible = not hotova
					k.ram.BackgroundColor3 = if ted then Styl.ZLATA elseif hotova then Styl.VNITREK elseif dalsi then Styl.VYBRANA else Styl.KARTA
					k.ram.Size = if ted then UDim2.fromOffset(POLE_TED, POLE_TED) else UDim2.fromOffset(POLE, POLE)
					k.obtah.Enabled = dalsi
				end
			end
		end
		local k = kostky[level + 1]
		if k and podil ~= naplneno then
			if plneni then
				plneni:Cancel()
				plneni = nil
			end
			local cil = UDim2.fromScale(1, math.clamp(podil, 0, 1))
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
		Styl.poskocit(k.ram, 1.25)
		if klidne then
			return
		end
		-- Strepy puvodniho policka odleti a spadnou
		for i = 1, 10 do
			local velikost = 9 + i % 3 * 4
			local barva = if i % 3 == 0 then Styl.ZLATA elseif i % 3 == 1 then Styl.ZELENA else Styl.VYBRANA
			local s = Styl.ram(plocha, "Shard", k.x, H / 2, velikost, velikost, barva, 3)
			s.AnchorPoint = Vector2.new(0.5, 0.5)
			s.ZIndex = 7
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
			k.obtah.Transparency = 0.5 + 0.3 * math.sin(cas * 3)
		end
	end

	return { ukazat = ukazat, rozbit = rozbit, krok = krok }
end

return KrmeniCesta
