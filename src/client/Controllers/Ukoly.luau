--!strict
-- Kapitanova nastenka (prototyp 24. 12., vypinac Config.PROTOTYP.UKOLY): okno s dennimi ukoly, bonusovou
-- truhlou a kartou s razitky, tlacitko s teckou u praveho okraje a listky s vikem truhly na nastence ve svete.
-- O nicem nerozhoduje: co je hotove a kolik za to je, posila server (Systems/Ukoly).
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Ukoly)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local Styl = require(script.Parent.Parent.Styl)
local Zvuky = require(script.Parent.Zvuky)

local Ukoly = {}

local Text = Texty.UKOLY
local hrac = Players.LocalPlayer
local FIALOVA = Color3.fromHex("B85AC0")
local DREVO, DREVO_TMAVE = Color3.fromHex("9F4F2A"), Color3.fromHex("6B3A22")

type Karta = { ram: Frame, znak: Frame, text: TextLabel, pruh: Frame, pocet: TextLabel, odmena: Frame, vzit: Styl.Tlacitko, obtah: UIStroke }

-- Obrazek a cislo za kazdou cast odmeny
local function ukazOdmenu(rada: Frame, o: Pravidla.Odmena, znak: number, pismo: number)
	local klic = `{o.zlato},{o.jidlo},{o.gemy},{o.vejce}`
	if rada:GetAttribute("Odmena") == klic then
		return
	end
	rada:SetAttribute("Odmena", klic)
	rada:ClearAllChildren()
	Styl.rada(rada, 4)
	local poradi = 0
	for _, cast in { { "Zlato", o.zlato }, { "bobule", o.jidlo }, { "Gemy", o.gemy } } :: { { any } } do
		if cast[2] > 0 then
			poradi += 2
			Styl.znak(rada, cast[1], znak, poradi)
			Styl.volnyText(rada, "Value", znak, pismo, Styl.KREM, poradi + 1).Text = Styl.kratce(cast[2])
		end
	end
	if o.vejce then
		Styl.znak(rada, "Hnizdo", znak, 1)
	end
end

-- Truhla z par ramecku. Vraci funkci, ktera ji otevre nebo zavre.
local function truhla(rodic: GuiObject, x: number, y: number): (boolean) -> ()
	local telo = Styl.ram(rodic, "Chest", x, y + 26, 84, 40, DREVO, 6)
	Styl.obtah(telo, Styl.INK, 3)
	local viko = Styl.ram(rodic, "Lid", x - 2, y, 88, 28, DREVO_TMAVE, 8)
	Styl.obtah(viko, Styl.INK, 3)
	local zlato = Styl.ram(rodic, "Gold", x + 8, y + 16, 68, 12, Styl.ZLATA, 5)
	local zamek = Styl.ram(rodic, "Lock", x + 34, y + 20, 16, 18, Styl.ZLATA, 4)
	zamek.ZIndex = 3
	return function(otevrena: boolean)
		viko.Position = UDim2.fromOffset(x - 2, if otevrena then y - 14 else y)
		viko.Rotation = if otevrena then -8 else 0
		zlato.Visible = otevrena
		zamek.Visible = not otevrena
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
		Obrazky.ikona(plocha, Pravidla.OBRAZKY[cast[1]] or "Passy", UDim2.fromOffset(90, 100), 100)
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

	local okno = Okna.nove("Ukoly", "DailyTasks", "Fajfka", Text.nazev, FIALOVA, 262)
	local panel = okno.panel
	local zbyva = Styl.text(panel, "Reset", 292, 14, 396, 28, 18, Styl.TLUMENA, Enum.TextXAlignment.Right)

	local karty: { Karta } = {}
	for i = 1, 3 do
		local ram = Styl.ram(panel, "Task" .. i, 16 + (i - 1) * 246, 58, 236, 182, Styl.KARTA, 16)
		Styl.okraj(ram, 182, 5)
		local obtah = Styl.obtah(ram, Styl.INK, 2.5)
		local znak = Obrazky.misto(ram, UDim2.fromOffset(42, 42), 56)
		local text = Styl.text(ram, "Name", 78, 10, 150, 62, 19, Styl.KREM, Enum.TextXAlignment.Left)
		text.TextWrapped = true
		local zlab = Styl.ram(ram, "Track", 12, 80, 212, 22, Styl.INK, 11)
		local pruh = Styl.ram(zlab, "Fill", 0, 0, 0, 22, Styl.TYRKYS, 11)
		local pocet = Styl.text(zlab, "Count", 0, 0, 212, 22, 16, Styl.KREM)
		pocet.ZIndex = 3
		pocet.TextStrokeTransparency = 0.3
		pocet.TextStrokeColor3 = Styl.INK
		local odmena = Styl.ram(ram, "Reward", 8, 106, 220, 26)
		local vzit = Styl.tlacitko(ram, "Claim", 38, 134, 160, 38, Styl.ZELENA, 20)
		okno.prst(vzit.t, function()
			zprava:FireServer("ukol", i)
		end, 1)
		karty[i] = { ram = ram, znak = znak, text = text, pruh = pruh, pocet = pocet, odmena = odmena, vzit = vzit, obtah = obtah }
	end

	-- Karta s razitky
	local karta = Styl.ram(panel, "Stamps", 16, 252, 482, 132, Styl.VNITREK, 16)
	Styl.text(karta, "Title", 14, 6, 250, 24, 19, Styl.KREM, Enum.TextXAlignment.Left).Text = Text.karta
	Styl.text(karta, "Egg", 268, 6, 200, 24, 16, Styl.ZLATA, Enum.TextXAlignment.Right).Text = Text.kartaVejce
	local dny: { { ram: Frame, obtah: UIStroke, znak: Frame } } = {}
	for i = 1, 7 do
		local ram = Styl.ram(karta, "Day" .. i, 14 + (i - 1) * 65, 34, 60, 50, Styl.KARTA, 12)
		local den = Styl.text(ram, "Day", 3, 2, 14, 18, 15, Styl.KREM)
		den.Text = tostring(i)
		den.ZIndex = 3
		local o = Pravidla.darek(i, 0)
		local klic = if o.vejce then "Hnizdo" elseif o.gemy > 0 then "Gemy" elseif o.jidlo > 0 then "bobule" else "Zlato"
		local znak = Obrazky.ikona(ram, klic, UDim2.fromOffset(34, 26), 34)
		dny[i] = { ram = ram, obtah = Styl.obtah(ram, Styl.INK, 2.5), znak = znak }
	end
	local darekRada = Styl.ram(karta, "Gift", 14, 92, 220, 34)
	local darek = Styl.tlacitko(karta, "Claim", 308, 90, 160, 36, Styl.ZELENA, 20)
	okno.prst(darek.t, function()
		zprava:FireServer("razitko")
	end, 1)

	-- Bonusova truhla
	local bonus = Styl.ram(panel, "Bonus", 508, 252, 236, 132, Styl.VNITREK, 16)
	Styl.text(bonus, "Title", 104, 6, 124, 24, 18, Styl.KREM).Text = Text.truhla
	local prepnoutTruhlu = truhla(bonus, 12, 22)
	local bonusRada = Styl.ram(bonus, "Reward", 100, 32, 132, 50)
	local otevrit = Styl.tlacitko(bonus, "Open", 38, 92, 160, 36, FIALOVA, 20)
	okno.prst(otevrit.t, function()
		zprava:FireServer("truhla")
	end, 1)

	-- Hrac jeste nema mazlicka, nebo kratka zprava po vyzvednuti
	local hlaska = Styl.text(panel, "Message", 120, 150, 520, 60, 24, Styl.ZLATA)
	hlaska.ZIndex = 9
	hlaska.TextStrokeTransparency = 0
	hlaska.TextStrokeColor3 = Styl.INK
	local hlaskaDo = 0

	-- Tlacitko u praveho okraje pod tlacitkem Harbor
	local gui = Instance.new("ScreenGui")
	gui.Name = "DailyButton"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = -1
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = hrac:WaitForChild("PlayerGui")
	local tl = Styl.tlacitko(gui, "Tasks", 0, 0, 58, 58, FIALOVA, 18, "Fajfka", 38)
	tl.t.AnchorPoint = Vector2.new(1, 0)
	tl.t.Visible = false
	local tlMera = Instance.new("UIScale")
	tlMera.Parent = tl.t
	local tecka = Styl.ram(tl.t, "Dot", 42, -6, 22, 22, Styl.CERVENA, 11)
	tecka.ZIndex = 5
	Styl.obtah(tecka, Styl.INK, 2)
	local bublina = Styl.text(gui, "Toast", 0, 0, 300, 30, 20, Styl.ZLATA, Enum.TextXAlignment.Right)
	bublina.AnchorPoint = Vector2.new(1, 0.5)
	bublina.TextStrokeTransparency = 0
	bublina.TextStrokeColor3 = Styl.INK
	local bublinaDo = 0
	tl.t.Activated:Connect(function()
		Zvuky.hrat("klik")
		Okna.otevrit("Ukoly")
	end)

	local function prekreslit()
		local z = stav
		for i, k in karty do
			local u = if z then z.seznam[i] else nil
			k.ram.Visible = u ~= nil
			if z and u then
				local hotovo = u.ma >= u.cil
				Obrazky.nastav(k.znak, Pravidla.OBRAZKY[u.druh] or "Passy")
				k.text.Text = Text.druhy[u.druh] or u.druh
				k.pocet.Text = `{u.ma}/{u.cil}`
				k.pruh.Size = UDim2.fromScale(math.clamp(u.ma / u.cil, 0, 1), 1)
				k.pruh.BackgroundColor3 = if hotovo then Styl.ZELENA else Styl.MODRA
				ukazOdmenu(k.odmena, Pravidla.odmena(i, z.prijem), 24, 18)
				k.vzit.napis.Text = if u.vzato then Text.hotovo else Text.vzit
				Styl.zapnout(k.vzit, hotovo and not u.vzato, Styl.ZELENA)
				k.obtah.Color = if hotovo and not u.vzato then Styl.ZLATA else Styl.INK
			end
		end
		karta.Visible = z ~= nil
		bonus.Visible = z ~= nil
		tecka.Visible = z ~= nil and Pravidla.ceka(z)
		if not z then
			hlaska.Text = Text.zacatek
			return
		end
		for i, d in dny do
			local ma = i <= z.razitko
			d.ram.BackgroundColor3 = if ma then (if i == z.razitko and z.darek then FIALOVA else Styl.ZELENA) else Styl.KARTA
			d.obtah.Color = if i == z.razitko then Styl.ZLATA else Styl.INK
		end
		ukazOdmenu(darekRada, Pravidla.darek(z.razitko, z.prijem), 28, 20)
		darek.napis.Text = if z.darek then Text.vzit else Text.hotovo
		Styl.zapnout(darek, z.darek, Styl.ZELENA)
		prepnoutTruhlu(z.truhla)
		ukazOdmenu(bonusRada, Pravidla.truhla(z.prijem), 20, 15)
		otevrit.napis.Text = if z.truhla then Text.hotovo else Text.otevritTruhlu
		Styl.zapnout(otevrit, Pravidla.truhlaJde(z), FIALOVA)
	end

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
			local o: Pravidla.Odmena = udalost.odmena
			local druh = if udalost.vejce then Druhy.najit(udalost.vejce) else nil
			if druh then
				rict(Texty.ukolyVejce(druh.jmeno))
			else
				local x = prvek.Position.X.Offset + prvek.Size.X.Offset / 2
				Styl.vyletet(panel, x, prvek.Position.Y.Offset + 40, `+{Styl.sCarkami(math.max(o.zlato, o.jidlo, o.gemy))}`, Styl.ZLATA)
			end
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
