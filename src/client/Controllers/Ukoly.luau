--!strict
-- Kapitanova nastenka (prototyp 24. 12., vypinac Config.PROTOTYP.UKOLY): okno s dennimi ukoly, bonusovou
-- truhlou a kartou s razitky, tlacitko s teckou u praveho okraje a listky s vikem truhly na nastence ve svete.
-- Na karte ukolu ho predvadi hracuv vlastni mazlicek (client/ScenyUkolu). Truhla v okne je 3D a klepe se,
-- kdyz jde otevrit. Splneny ukol a vyzvednuty den dostanou razitko.
-- O nicem nerozhoduje: co je hotove a kolik za to je, posila server (Systems/Ukoly).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Ukoly)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Gemy = require(script.Parent.Parent.Gemy)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Scenka = require(script.Parent.Parent.Scenka)
local ScenyUkolu = require(script.Parent.Parent.ScenyUkolu)
local Styl = require(script.Parent.Parent.Styl)
local Zvuky = require(script.Parent.Zvuky)

local Ukoly = {}

local Text = Texty.UKOLY
local hrac = Players.LocalPlayer
-- Karta ukolu ma barvu toho, s cim ukol pracuje
local BARVY = {
	coins = Styl.AKCENT.Obchod, harvest = Styl.AKCENT.Farma, feed = Styl.AKCENT.Krizeni, clear = Color3.fromHex("A8693C"),
	hatch = Styl.AKCENT.Sbirka, nest = Styl.AKCENT.Pristav, win = Styl.AKCENT.Souboj, breed = Styl.AKCENT.Passy,
	visit = Styl.AKCENT.Hrad, help = Color3.fromHex("C98A4B"), hunt = Styl.AKCENT.Plachty,
} :: { [string]: Color3 }
local BARVY_DARKU = { Zlato = Styl.AKCENT.Obchod, bobule = Styl.AKCENT.Farma, Gemy = Styl.AKCENT.Pristav, Hnizdo = Styl.AKCENT.Sbirka } :: { [string]: Color3 }
local DREVO, DREVO_TMAVE = Color3.fromHex("9F4F2A"), Color3.fromHex("6B3A22")

type Karta = { ram: Frame, scena: Frame, scenka: string, hybat: ScenyUkolu.Hybat?, kostka: Frame, znak: Frame, text: TextLabel, pruh: Frame, podil: number, pocet: TextLabel, odmena: Frame, vzit: Styl.Tlacitko, obtah: UIStroke, razitko: Frame, ceka: boolean }

-- Obrazek a cislo za kazdou cast odmeny
local function ukazOdmenu(rada: Frame, o: Pravidla.Odmena, znak: number, pismo: number)
	local gemy = Gemy.kolik(o.gemy)
	local klic = `{o.zlato},{o.jidlo},{gemy},{o.vejce}`
	if rada:GetAttribute("Odmena") == klic then
		return
	end
	rada:SetAttribute("Odmena", klic)
	rada:ClearAllChildren()
	Styl.rada(rada, 4)
	local poradi = 0
	for _, cast in { { "Zlato", o.zlato }, { "bobule", o.jidlo }, { "Gemy", gemy } } :: { { any } } do
		if cast[2] > 0 then
			poradi += 2
			Styl.znak(rada, cast[1], znak, poradi)
			local t = Styl.volnyText(rada, "Value", znak, pismo, Styl.KREM, poradi + 1)
			Styl.obrys(t, 1.8)
			t.Text = Styl.kratce(cast[2])
		end
	end
	if o.vejce then
		Styl.znak(rada, "Hnizdo", znak, 1)
	end
end

type Truhla = { nastavit: (otevrena: boolean, ceka: boolean, hned: boolean) -> (), hybat: (t: number) -> () }

-- Truhla ve 3D scence. Ceka-li odmena, poskakuje a viko nadskakuje; otevrena ma viko dozadu a plno zlata.
local function truhla(rodic: GuiObject): Truhla
	local pohled, kamera = Scenka.pohled(rodic, 22)
	local stred = Vector3.new(0, 2.7, 0)
	kamera.CFrame = CFrame.lookAt(stred + Vector3.new(-0.42, 0.5, -1).Unit * 23, stred)
	local telo, viko, zlato = Instance.new("Model"), Instance.new("Model"), Instance.new("Model")
	Scenka.kvadr(telo, "Body", 0, 1.3, 0, 6, 2.6, 4, DREVO)
	Scenka.kvadr(telo, "Foot", 0, 0.2, 0, 6.4, 0.4, 4.4, DREVO_TMAVE)
	Scenka.kvadr(viko, "Lid", 0, 3.3, 0, 6.2, 1.4, 4.2, DREVO_TMAVE)
	for _, x in { -2.1, 2.1 } do
		Scenka.kvadr(telo, "Band", x, 1.32, 0, 0.7, 2.62, 4.2, Styl.ZLATA)
		Scenka.kvadr(viko, "Band", x, 3.32, 0, 0.7, 1.5, 4.4, Styl.ZLATA)
	end
	Scenka.kvadr(viko, "Lock", 0, 2.8, -2.2, 1.1, 1.3, 0.4, Styl.ZLATA)
	Scenka.kvadr(viko, "Keyhole", 0, 2.7, -2.42, 0.3, 0.5, 0.1, Styl.INK)
	for i, bod in { Vector3.new(-1.7, 2.7, -0.6), Vector3.new(0, 2.9, 0.3), Vector3.new(1.7, 2.7, -0.4), Vector3.new(-0.7, 2.7, -1.2), Vector3.new(0.9, 2.75, 1) } do
		Scenka.kvadr(zlato, "Gold", bod.X, bod.Y, bod.Z, 1.9, 0.8, 1.5, if i % 2 == 0 then Color3.fromHex("FFF0A0") else Styl.ZLATA)
	end
	telo.WorldPivot, zlato.WorldPivot = CFrame.identity, CFrame.identity
	local pant = CFrame.new(0, 2.6, 2) -- viko se otaci kolem zadni hrany
	viko.WorldPivot = pant
	telo.Parent, viko.Parent = pohled, pohled
	local otevrena, ceka, zmena = false, false, 0
	local klid = false -- v klidu se nic neprepocitava
	return {
		nastavit = function(jeOtevrena: boolean, jeCeka: boolean, hned: boolean)
			if jeOtevrena ~= otevrena then
				zmena = os.clock()
				klid = false
			end
			if hned then
				zmena = 0
				klid = false
			end
			if jeCeka ~= ceka then
				klid = false
			end
			otevrena, ceka = jeOtevrena, jeCeka
			zlato.Parent = if jeOtevrena then pohled else nil
		end,
		hybat = function(t: number)
			if klid then
				return
			end
			local u = math.clamp((t - zmena) / 0.45, 0, 1)
			local kolik = Scenka.pruzne(u)
			local uhel = 1.85 * (if otevrena then kolik else 1 - u)
			local naklon, skok = 0, 0
			if ceka and not otevrena then
				naklon, skok = Scenka.kyvani(t, 1.7)
				uhel += skok * 0.5
			elseif u >= 1 then
				klid = true
			end
			local koren = CFrame.new(0, skok * 1.2, 0) * CFrame.Angles(0, 0, naklon)
			telo:PivotTo(koren)
			viko:PivotTo(koren * pant * CFrame.Angles(uhel, 0, 0))
			if otevrena then
				zlato:PivotTo(koren)
			end
		end,
	}
end

-- Krive otisknute razitko s fajfkou
local function razitko(rodic: GuiObject, x: number, y: number, velikost: number): Frame
	local f = Styl.ram(rodic, "Stamp", x, y, velikost, velikost, Styl.KREM, velikost // 2)
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Rotation = -14
	f.ZIndex = 4
	f.Visible = false
	Styl.obtah(f, Styl.ZELENA, 3)
	Obrazky.ikona(f, "Fajfka", UDim2.fromScale(0.5, 0.5), velikost - 8)
	return f
end

-- Razitko dopadne shora, kdyz se odmena prave vzala. Pri otevreni okna uz tam jen je.
local function otisknout(f: Frame, ma: boolean, dopad: boolean)
	if ma and not f.Visible and dopad then
		Styl.poskocit(f, 2.6)
	end
	f.Visible = ma
end

-- Mince vyskoci z truhly do vsech stran
local function vysypat(rodic: Instance, x: number, y: number)
	for i = 1, 7 do
		local mince = Obrazky.ikona(rodic :: GuiObject, "Zlato", UDim2.fromOffset(x, y), 26)
		mince.ZIndex = 8
		local uhel = math.pi * (0.12 + 0.76 * (i - 1) / 6)
		local kam = UDim2.fromOffset(x + math.cos(uhel) * 120, y - math.sin(uhel) * 90)
		TweenService:Create(mince, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = kam, Rotation = i * 50 }):Play()
		TweenService:Create(mince, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.4), { Position = kam + UDim2.fromOffset(0, 80), Size = UDim2.fromOffset(4, 4) }):Play()
		task.delay(0.78, function()
			mince:Destroy()
		end)
	end
end

------------------------------------------------------------------------
-- Nastenka ve svete
------------------------------------------------------------------------

local function listek(dil: BasePart): (string) -> ()
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.CanvasSize = Vector2.new(180, 230)
	gui.MaxDistance = 70
	gui.Parent = dil
	local plocha = Styl.ram(gui, "Paper", 0, 0, 180, 230)
	return function(hodnota: string)
		plocha:ClearAllChildren()
		local cast = string.split(hodnota, ":")
		if #cast < 4 then
			return
		end
		Obrazky.ikona(plocha, Pravidla.OBRAZKY[cast[1]] or "Hvezda", UDim2.fromOffset(90, 100), 100)
		local t = Styl.text(plocha, "Count", 10, 168, 160, 50, 44, Styl.INK)
		t.Text = `{cast[2]}/{cast[3]}`
		if cast[4] == "1" then
			t.Visible = false
			Obrazky.ikona(plocha, "Fajfka", UDim2.fromOffset(90, 192), 60)
		end
	end
end

local function nastenka(model: Instance)
	if not model:IsA("Model") then
		return
	end
	for i = 1, 3 do
		local dil = model:WaitForChild("Note" .. i, 10)
		if dil and dil:IsA("BasePart") then
			local ukaz = listek(dil)
			local function obnovit()
				local h = model:GetAttribute("Note" .. i)
				ukaz(if typeof(h) == "string" then h else "")
			end
			model:GetAttributeChangedSignal("Note" .. i):Connect(obnovit)
			obnovit()
		end
	end
	local viko = model:WaitForChild("Lid", 10)
	local zavrene = viko and viko:GetAttribute("Closed")
	if viko and viko:IsA("Model") and typeof(zavrene) == "CFrame" then
		local uhel = 0
		local function otocit()
			local cil = if model:GetAttribute("Open") == true then 1.9 else 0
			local od = uhel
			for krok = 1, 14 do
				uhel = od + (cil - od) * math.sin(krok / 14 * math.pi / 2)
				viko:PivotTo(zavrene * CFrame.Angles(uhel, 0, 0))
				task.wait()
			end
		end
		model:GetAttributeChangedSignal("Open"):Connect(otocit)
		if model:GetAttribute("Open") == true then
			task.spawn(otocit)
		end
	end
	local vyzva = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if vyzva then
		if model:GetAttribute("Majitel") == hrac.UserId then
			vyzva.Triggered:Connect(function()
				Okna.otevrit("Ukoly")
			end)
		else
			vyzva.Enabled = false -- cizi nastenka je jen na podivanou
		end
	end
end

------------------------------------------------------------------------
-- Okno a tlacitko
------------------------------------------------------------------------

function Ukoly.start()
	if not Config.PROTOTYP.UKOLY then
		return
	end
	local zprava = Sit.zprava("Ukoly")
	local stav: Pravidla.Zaznam? = nil
	-- Kdo ukoly predvadi: nejlepsi hracuv mazlicek a k nemu druhy (kdyz ho nema, kamarad jineho druhu)
	local hrdina: ScenyUkolu.Tvor = { druh = "ohnivy", faze = 1 }
	local kamarad: ScenyUkolu.Tvor = { druh = "vodni", faze = 1 }

	local okno = Okna.nove("Ukoly", "DailyTasks", "Fajfka", Text.nazev, 262)
	local panel = okno.panel
	local zbyva = Styl.text(panel, "Reset", 292, -10, 404, 28, 18, Styl.KREM, Enum.TextXAlignment.Right)
	Styl.obrys(zbyva, 1.8)

	local karty: { Karta } = {}
	for i = 1, 3 do
		local ram = Styl.ram(panel, "Task" .. i, 16 + (i - 1) * 246, 58, 236, 182, Styl.KARTA, 16)
		local obtah = Styl.obtah(ram, Styl.INK, 2)
		-- Nahore jeviste s mazlickem, na jeho hrane obrazek a zadani, dole postup, odmena a tlacitko
		local scena = Styl.ram(ram, "Stage", 5, 5, 226, 68, Color3.new(1, 1, 1), 12)
		scena.ClipsDescendants = true
		local kostka = Styl.ram(ram, "Tile", 8, 72, 38, 38, Styl.PANEL, 10)
		kostka.ZIndex = 3
		Styl.plastika(kostka, 38, 4)
		Styl.obtah(kostka, Styl.INK, 2)
		local znak = Obrazky.misto(kostka, UDim2.fromOffset(19, 18), 28)
		-- Delsi zadani se zalomi do dvou radku, at pismo zustane citelne
		local text = Styl.text(ram, "Name", 52, 74, 178, 40, 17, Styl.KREM, Enum.TextXAlignment.Left)
		text.TextWrapped = true
		Styl.obrys(text, 2)
		local zlab = Styl.ram(ram, "Track", 10, 117, 216, 18, Styl.INK, 9)
		local pruh = Styl.ram(zlab, "Fill", 0, 0, 0, 18, Styl.TYRKYS, 9)
		local pocet = Styl.text(zlab, "Count", 0, 0, 216, 18, 17, Styl.KREM)
		pocet.ZIndex = 3
		Styl.obrys(pocet, 1.8)
		local odmena = Styl.ram(ram, "Reward", 6, 140, 124, 34)
		local vzit = Styl.tlacitko(ram, "Claim", 134, 138, 94, 36, Styl.ZELENA, 19)
		okno.prst(vzit.t, function()
			zprava:FireServer("ukol", i)
		end, 1)
		karty[i] = {
			ram = ram, scena = scena, scenka = "", hybat = nil, kostka = kostka, znak = znak, text = text, pruh = pruh, podil = 0,
			pocet = pocet, odmena = odmena, vzit = vzit, obtah = obtah, razitko = razitko(ram, 202, 32, 46), ceka = false,
		}
		Styl.nastred(ram) -- poskakuje kolem stredu
	end

	-- Karta s razitky
	local karta = Styl.ram(panel, "Stamps", 16, 252, 482, 132, Styl.VNITREK, 16)
	Scenka.prechod(karta, Styl.KARTA:Lerp(Styl.AKCENT.Sbirka, 0.4), Styl.VNITREK:Lerp(Styl.AKCENT.Sbirka, 0.1))
	Styl.obtah(karta, Styl.INK, 2)
	local kartaNadpis = Styl.text(karta, "Title", 14, 5, 250, 26, 21, Styl.KREM, Enum.TextXAlignment.Left)
	Styl.obrys(kartaNadpis, 2)
	kartaNadpis.Text = Text.karta
	local kartaVejce = Styl.text(karta, "Egg", 268, 6, 200, 24, 17, Styl.ZLATA, Enum.TextXAlignment.Right)
	Styl.obrys(kartaVejce, 1.8)
	kartaVejce.Text = Text.kartaVejce
	Styl.nastred(karta)
	local function obrazekDarku(i: number): string
		local o = Pravidla.darek(i, 0, Gemy.videt())
		return if o.vejce then "Hnizdo" elseif o.gemy > 0 then "Gemy" elseif o.jidlo > 0 then "bobule" else "Zlato"
	end
	local dny: { { ram: Frame, obtah: UIStroke, znak: Frame, razitko: Frame, barva: Color3 } } = {}
	for i = 1, 7 do
		local ram = Styl.ram(karta, "Day" .. i, 14 + (i - 1) * 65, 34, 60, 50, Styl.KARTA, 12)
		Styl.okraj(ram, 50, 5)
		local den = Styl.text(ram, "Day", 3, 1, 15, 20, 17, Styl.KREM)
		Styl.obrys(den, 1.8)
		den.Text = tostring(i)
		den.ZIndex = 3
		local klic = obrazekDarku(i)
		local znak = Obrazky.ikona(ram, klic, UDim2.fromOffset(34, 26), 34)
		dny[i] = { ram = ram, obtah = Styl.obtah(ram, Styl.INK, 2), znak = znak, razitko = razitko(ram, 34, 27, 38), barva = BARVY_DARKU[klic] }
	end
	local darekRada = Styl.ram(karta, "Gift", 14, 92, 220, 34)
	local darek = Styl.tlacitko(karta, "Claim", 308, 90, 160, 36, Styl.ZELENA, 20)
	okno.prst(darek.t, function()
		zprava:FireServer("razitko")
	end, 1)

	-- Bonusova truhla
	local bonus = Styl.ram(panel, "Bonus", 508, 252, 236, 132, Styl.VNITREK, 16)
	Styl.nastred(bonus)
	Scenka.prechod(bonus, Styl.KARTA:Lerp(Styl.AKCENT.Obchod, 0.55), Styl.VNITREK:Lerp(Styl.AKCENT.Obchod, 0.14))
	local bonusObtah = Styl.obtah(bonus, Styl.INK, 2)
	local bonusNadpis = Styl.text(bonus, "Title", 98, 5, 132, 26, 20, Styl.KREM)
	Styl.obrys(bonusNadpis, 2)
	bonusNadpis.Text = Text.truhla
	local jeviste = Styl.ram(bonus, "Chest", 0, 6, 88, 84)
	local bedna = truhla(jeviste)
	local bonusRada = Styl.ram(bonus, "Reward", 86, 32, 148, 50)
	local otevrit = Styl.tlacitko(bonus, "Open", 38, 92, 160, 36, Styl.ZELENA, 20)
	okno.prst(otevrit.t, function()
		zprava:FireServer("truhla")
	end, 1)

	-- Hrac jeste nema mazlicka, nebo kratka zprava po vyzvednuti
	local hlaska = Styl.text(panel, "Message", 120, 150, 520, 60, 24, Styl.ZLATA)
	hlaska.ZIndex = 9
	Styl.obrys(hlaska, 3)
	local hlaskaDo = 0

	-- Tlacitko u praveho okraje pod tlacitkem Harbor
	local gui = Instance.new("ScreenGui")
	gui.Name = "DailyButton"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = hrac:WaitForChild("PlayerGui")
	local tl = Styl.tlacitko(gui, "Tasks", 0, 0, 58, 58, Styl.PANEL:Lerp(Styl.AKCENT.Fajfka, 0.9), 18, "Fajfka", 38)
	tl.t.AnchorPoint = Vector2.new(1, 0)
	tl.t.Visible = false
	local tlMera = Instance.new("UIScale")
	tlMera.Parent = tl.t
	local tecka = Styl.ram(tl.t, "Dot", 38, -8, 28, 26, Styl.CERVENA, 13) -- kolik odmen ceka
	tecka.ZIndex = 5
	local teckaPocet = Styl.text(tecka, "Count", 2, 2, 24, 22, 18, Styl.KREM)
	Styl.obtah(tecka, Styl.INK, 2)
	local bublina = Styl.text(gui, "Toast", 0, 0, 300, 30, 20, Styl.ZLATA, Enum.TextXAlignment.Right)
	bublina.AnchorPoint = Vector2.new(1, 0.5)
	Styl.obrys(bublina, 2.5)
	local bublinaDo = 0
	tl.t.Activated:Connect(function()
		Zvuky.hrat("klik")
		Okna.otevrit("Ukoly")
	end)

	-- Kolik odmen jde ted vyzvednout
	local function cekaOdmen(z: Pravidla.Zaznam): number
		local n = (if z.darek then 1 else 0) + (if Pravidla.truhlaJde(z) then 1 else 0)
		for _, u in z.seznam do
			if not u.vzato and u.ma >= u.cil then
				n += 1
			end
		end
		return n
	end

	-- Scenky se stavi az v otevrenem okne a znovu jen pri jinem ukolu nebo mazlickovi
	local function postavitScenky()
		local z = stav
		if not z or not okno.jeOtevrene() then
			return
		end
		for i, k in karty do
			local u = z.seznam[i]
			local klic = if u then `{u.druh}:{hrdina.druh}:{hrdina.faze}:{kamarad.druh}:{kamarad.faze}` else ""
			if u and klic ~= k.scenka then
				k.scenka = klic
				k.hybat = ScenyUkolu.postavit(k.scena, u.druh, hrdina, kamarad)
			end
		end
	end

	-- otevira = okno se prave otevrelo: razitka i truhla uz jsou na svem miste, nic nedopada
	local function prekreslit(otevira: boolean?)
		local z = stav
		local dopad = okno.jeOtevrene() and not otevira
		for i, k in karty do
			local u = if z then z.seznam[i] else nil
			k.ram.Visible = u ~= nil
			if z and u then
				local hotovo = u.ma >= u.cil
				Obrazky.nastav(k.znak, Pravidla.OBRAZKY[u.druh] or "Hvezda")
				k.text.Text = Text.druhy[u.druh] or u.druh
				k.pocet.Text = `{u.ma}/{u.cil}`
				local podil = math.clamp(u.ma / u.cil, 0, 1)
				if otevira then
					-- Pruh se pri otevreni okna nalije od nuly
					k.pruh.Size = UDim2.fromScale(0, 1)
					k.podil = 0
				end
				if podil ~= k.podil then
					k.podil = podil
					TweenService:Create(k.pruh, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, if otevira then 0.15 * i else 0), { Size = UDim2.fromScale(podil, 1) }):Play()
				end
				k.pruh.BackgroundColor3 = if hotovo then Styl.ZELENA else Styl.VYLEPSENI
				ukazOdmenu(k.odmena, Pravidla.odmena(i, z.prijem), 24, 18)
				k.vzit.napis.Text = if u.vzato then Text.hotovo else Text.vzit
				Styl.zapnout(k.vzit, hotovo and not u.vzato, Styl.ZELENA)
				k.ceka = hotovo and not u.vzato
				k.obtah.Color = if k.ceka then Styl.ZLATA else Styl.INK
				k.obtah.Thickness = if k.ceka then 3 else 2
				-- Hotova odmena sviti, vyzvednuty ukol zesedne
				local barva = BARVY[u.druh] or Styl.MODRA
				local sila = if k.ceka then 0.85 elseif u.vzato then 0.2 else 0.6
				Scenka.prechod(k.ram, Styl.KARTA:Lerp(barva, sila), Styl.VNITREK:Lerp(barva, sila * 0.35))
				k.kostka.BackgroundColor3 = barva
				otisknout(k.razitko, u.vzato, dopad)
			end
		end
		karta.Visible = z ~= nil
		bonus.Visible = z ~= nil
		local kolik = if z then cekaOdmen(z) else 0
		tecka.Visible = kolik > 0
		if teckaPocet.Text ~= tostring(kolik) then
			teckaPocet.Text = tostring(kolik)
			Styl.poskocit(tecka, 1.5)
		end
		if not z then
			hlaska.Text = Text.zacatek
			return
		end
		for i, d in dny do
			local klic = obrazekDarku(i) -- s otevrenou jeskyni se cast darku zmeni na gemy
			Obrazky.nastav(d.znak, klic)
			d.barva = BARVY_DARKU[klic]
			local dnesni = i == z.razitko and z.darek
			local ma = i <= z.razitko and not dnesni
			d.ram.BackgroundColor3 = if dnesni then d.barva elseif ma then Styl.ZELENA:Lerp(Styl.INK, 0.35) else Styl.KARTA:Lerp(d.barva, 0.3)
			otisknout(d.razitko, ma, dopad)
			d.obtah.Color = if i == z.razitko then Styl.ZLATA else Styl.INK
			d.obtah.Thickness = if i == z.razitko then 3 else 2
		end
		ukazOdmenu(darekRada, Pravidla.darek(z.razitko, z.prijem, Gemy.videt()), 28, 20)
		darek.napis.Text = if z.darek then Text.vzit else Text.hotovo
		Styl.zapnout(darek, z.darek, Styl.ZELENA)
		bedna.nastavit(z.truhla, Pravidla.truhlaJde(z), not dopad)
		bonusObtah.Color = if Pravidla.truhlaJde(z) then Styl.ZLATA else Styl.INK
		bonusObtah.Thickness = if Pravidla.truhlaJde(z) then 3 else 2
		ukazOdmenu(bonusRada, Pravidla.truhla(z.prijem), 17, 15)
		otevrit.napis.Text = if z.truhla then Text.hotovo else Text.otevritTruhlu
		Styl.zapnout(otevrit, Pravidla.truhlaJde(z), Styl.ZELENA)
	end

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			prekreslit(true)
			postavitScenky()
			-- Karty prijdou jedna po druhe
			for i, k in karty do
				Styl.poskocit(k.ram, 0.86, 0.05 * i)
			end
			Styl.poskocit(karta, 0.92, 0.2)
			Styl.poskocit(bonus, 0.86, 0.25)
		end
	end)
	-- V otevrenem okne se vrti, co jde vyzvednout: obrazek hotoveho ukolu, dnesni den a truhla
	local odKresleni = 0
	RunService.RenderStepped:Connect(function(dt: number)
		if not okno.jeOtevrene() then
			return
		end
		odKresleni += dt
		if odKresleni < 1 / 31 then
			return
		end
		odKresleni = 0
		local t = os.clock()
		bedna.hybat(t)
		local houpani = math.sin(t * 9) * (if t % 1.7 < 0.8 then 9 else 0)
		for i, k in karty do
			k.kostka.Rotation = if k.ceka then houpani else 0
			local hrat = k.hybat
			if hrat and k.ram.Visible then
				hrat(t + i * 0.8, k.ceka)
			end
		end
		local z = stav
		for i, d in dny do
			d.ram.Rotation = if z and z.darek and i == z.razitko then houpani * 0.7 else 0
		end
	end)

	local function rict(text: string)
		if okno.jeOtevrene() then
			hlaska.Text = text
			hlaskaDo = os.clock() + 2.5
			Styl.poskocit(hlaska, 0.6)
		else
			bublina.Text = text
			bublinaDo = os.clock() + 4
		end
	end

	zprava.OnClientEvent:Connect(function(z: Pravidla.Zaznam?, udalost: { [string]: any }?)
		stav = z
		prekreslit()
		postavitScenky()
		if not udalost then
			return
		end
		local typ = udalost.typ
		if typ == "postup" then
			if udalost.hotovo then
				Zvuky.hrat("level")
				rict(Text.splneno)
			end
		elseif typ == "den" then
			rict(Text.novyDen)
		elseif typ == "plno" then
			rict(Text.plno)
		else
			Zvuky.hrat(if typ == "truhla" then "vyhra" else "zlato")
			local prvek: GuiObject = if typ == "truhla" then bonus elseif typ == "razitko" then karta else karty[udalost.index].ram
			Styl.poskocit(prvek, 0.92)
			if typ == "truhla" and okno.jeOtevrene() then
				vysypat(panel, bonus.Position.X.Offset - 64, bonus.Position.Y.Offset - 26)
			end
			local o: Pravidla.Odmena = udalost.odmena
			local druh = if udalost.vejce then Druhy.najit(udalost.vejce) else nil
			if druh then
				rict(Texty.ukolyVejce(druh.jmeno))
			else
				Styl.vyletet(panel, prvek.Position.X.Offset, prvek.Position.Y.Offset - 30, `+{Styl.sCarkami(math.max(o.zlato, o.jidlo, Gemy.kolik(o.gemy)))}`, Styl.ZLATA)
			end
		end
	end)

	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: { tvorove: { { druh: string, level: number } } })
		local prvni: { druh: string, level: number }? = nil
		local druhy: { druh: string, level: number }? = nil
		for _, tvor in novy.tvorove do
			if not prvni or tvor.level > prvni.level then
				prvni, druhy = tvor, prvni
			elseif not druhy or tvor.level > druhy.level then
				druhy = tvor
			end
		end
		if prvni then
			hrdina = { druh = prvni.druh, faze = Druhy.faze(prvni.level) }
			kamarad = if druhy then { druh = druhy.druh, faze = Druhy.faze(druhy.level) }
				else { druh = if prvni.druh == "vodni" then "ohnivy" else "vodni", faze = 1 }
			postavitScenky()
		end
	end)

	for _, model in CollectionService:GetTagged(Pravidla.STITEK) do
		task.spawn(nastenka, model)
	end
	CollectionService:GetInstanceAddedSignal(Pravidla.STITEK):Connect(nastenka)
	prekreslit()
	zprava:FireServer("stav")

	while true do
		local v = gui.AbsoluteSize
		local m = math.clamp(math.min(v.X / 790, v.Y / 500), 0.25, 1) -- stejne jako Hud
		tlMera.Scale = math.max(m, 0.77) -- na telefonu aspon 44 px
		local videt = stav ~= nil and Okna.volno()
		tl.t.Visible = videt
		tl.t.Position = UDim2.new(1, -16 * m, 0, 74 * m)
		bublina.Position = UDim2.new(1, -16 * m - 70 * tlMera.Scale, 0, 74 * m + 29 * tlMera.Scale)
		bublina.Visible = videt and os.clock() < bublinaDo
		if tecka.Visible then
			tl.t.Rotation = math.sin(os.clock() * 9) * (if os.clock() % 4 < 0.7 then 5 else 0)
		else
			tl.t.Rotation = 0
		end
		hlaska.Visible = stav == nil or os.clock() < hlaskaDo
		zbyva.Text = if stav then Texty.ukolyZa(Pravidla.DEN - math.floor(workspace:GetServerTimeNow()) % Pravidla.DEN) else ""
		task.wait(if videt and tecka.Visible then 0.03 else 0.2)
	end
end

return Ukoly
