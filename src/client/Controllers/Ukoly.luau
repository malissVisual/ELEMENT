--!strict
-- Kapitanova nastenka (prototyp 24. 12., vypinac Config.PROTOTYP.UKOLY): okno s dennimi ukoly, bonusovou
-- truhlou a razitky za kazdy den, bunka s poctem odmen v prave liste a listky s vikem truhly na nastence ve svete.
-- Vlevo tri ukoly v radcich (predvadi je hracuv mazlicek, client/ScenyUkolu), pod nimi sedm dni, vpravo truhla
-- a pod ni jedine hlavni tlacitko: vezme odmenu, ktera je prave zlute oramovana. Klepnout jde i primo na ni.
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
local PravaLista = require(script.Parent.Parent.PravaLista)
local Scenka = require(script.Parent.Parent.Scenka)
local ScenyUkolu = require(script.Parent.Parent.ScenyUkolu)
local Styl = require(script.Parent.Parent.Styl)
local Zivly = require(script.Parent.Parent.Zivly)
local Zvuky = require(script.Parent.Zvuky)

local Ukoly = {}

local Text = Texty.UKOLY
local hrac = Players.LocalPlayer
local DREVO, DREVO_TMAVE = Color3.fromHex("9F4F2A"), Color3.fromHex("6B3A22")

type Karta = { t: TextButton, obtah: UIStroke }
type Radek = {
	karta: Karta, scena: Frame, scenka: string, hybat: ScenyUkolu.Hybat?, text: TextLabel, pruh: Frame, podil: number,
	pocet: TextLabel, odmena: Frame, hotovo: Frame, ceka: boolean,
}

-- Plocha, na kterou jde klepnout. V klidu bez okraje, odmena na rade ma okraj Styl.VYBER.
local function novaKarta(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number): Karta
	local t = Instance.new("TextButton")
	t.Name = jmeno
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, h)
	t.BackgroundColor3 = Styl.KARTA
	t.BorderSizePixel = 0
	t.Text = ""
	t.AutoButtonColor = false
	t.Active = false
	t.Parent = rodic
	Styl.zaoblit(t, 10)
	return { t = t, obtah = Styl.obtah(t, Styl.OKRAJ, 3, true) }
end

-- Obrazek a cislo za kazdou cast odmeny
local function ukazOdmenu(rada: Frame, o: Pravidla.Odmena, znak: number, pismo: number, zarovnani: Enum.HorizontalAlignment)
	local gemy = Gemy.kolik(o.gemy)
	local klic = `{o.zlato},{o.jidlo},{gemy},{o.vejce}`
	if rada:GetAttribute("Odmena") == klic then
		return
	end
	rada:SetAttribute("Odmena", klic)
	rada:ClearAllChildren()
	Styl.rada(rada, 4, zarovnani)
	local poradi = 0
	for _, cast in { { "Zlato", o.zlato }, { "bobule", o.jidlo }, { "Gemy", gemy } } :: { { any } } do
		if cast[2] > 0 then
			poradi += 2
			Styl.znak(rada, cast[1], znak, poradi)
			Styl.volnyText(rada, "Value", znak, pismo, Styl.TEXT, poradi + 1).Text = Styl.kratce(cast[2])
		end
	end
	if o.vejce then
		Styl.znak(rada, "Hnizdo", znak, 1)
		Styl.volnyText(rada, "Value", znak, pismo, Styl.TEXT, 2).Text = Text.vzacne
	end
end

type Truhla = { nastavit: (otevrena: boolean, ceka: boolean, hned: boolean) -> (), hybat: (t: number) -> () }

-- Truhla ve 3D scence. Ceka-li odmena, poskakuje a viko nadskakuje; otevrena ma viko dozadu a plno zlata.
local function truhla(rodic: GuiObject): Truhla
	local pohled, kamera = Scenka.pohled(rodic, 22)
	local stred = Vector3.new(0, 2.4, 0)
	kamera.CFrame = CFrame.lookAt(stred + Vector3.new(-0.42, 0.5, -1).Unit * 27.5, stred)
	-- Pisek natoceny ke kamere, jeho zadni hrana je vodorovny obzor za truhlou
	Scenka.kvadr(pohled, "Sand", 0, 0, 0, 40, 1, 13, Color3.fromHex("E8CE8C")).CFrame = CFrame.new(0, -0.5, 0)
		* CFrame.Angles(0, math.atan(0.42), 0) * CFrame.new(0, 0, -1.5)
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

-- Fajfka dopadne shora, kdyz se odmena prave vzala. Pri otevreni okna uz tam jen je.
local function odskrtnout(f: Frame, ma: boolean, dopad: boolean)
	if ma and not f.Visible and dopad then
		Styl.poskocit(f, 2)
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
-- Okno a bunka v prave liste
------------------------------------------------------------------------

-- Ktera odmena je na rade: hotove ukoly, potom truhla a nakonec darek dne (vejce muze cekat na volne hnizdo)
local function dalsiOdmena(z: Pravidla.Zaznam): (string?, number?)
	for i, u in z.seznam do
		if not u.vzato and u.ma >= u.cil then
			return "ukol", i
		end
	end
	if Pravidla.truhlaJde(z) then
		return "truhla", nil
	end
	return if z.darek then "razitko" else nil, nil
end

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
	local zbyva = Styl.text(panel, "Reset", 400, -10, 296, 28, 16, Styl.TLUMENA, Enum.TextXAlignment.Right)

	-- Tri ukoly: 468 x 68, y 40, 116 a 192
	local radky: { Radek } = {}
	for i = 1, 3 do
		local karta = novaKarta(panel, "Task" .. i, 8, 40 + (i - 1) * 76, 468, 68)
		local scena = Styl.ram(karta.t, "Stage", 6, 6, 142, 52, Styl.VNITREK)
		Styl.vyrez(scena)
		local text = Styl.text(karta.t, "Name", 162, 8, 294, 24, 19, Styl.TEXT, Enum.TextXAlignment.Left)
		local zlab = Styl.ram(karta.t, "Track", 162, 45, 96, 8, Styl.DRAHA, 4)
		local pocet = Styl.text(karta.t, "Count", 266, 39, 44, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Left)
		local hotovo = Obrazky.ikona(karta.t, "Fajfka", UDim2.fromOffset(440, 49), 30)
		hotovo.Visible = false
		okno.prst(karta.t, function()
			zprava:FireServer("ukol", i)
		end)
		radky[i] = {
			karta = karta, scena = scena, scenka = "", hybat = nil, text = text, pruh = Styl.ram(zlab, "Fill", 0, 0, 0, 8, Styl.ZELENA, 4),
			podil = 0, pocet = pocet, odmena = Styl.ram(karta.t, "Reward", 310, 36, 146, 26), hotovo = hotovo, ceka = false,
		}
		Styl.nastred(karta.t) -- poskakuje kolem stredu
	end

	-- Sedm dni: 60 x 90, y 302
	local dnyNadpis = Styl.text(panel, "Days", 8, 271, 468, 22, 18, Styl.TEXT, Enum.TextXAlignment.Left)
	dnyNadpis.Text = Text.karta
	local dny: { { karta: Karta, den: TextLabel, znak: Frame, kolik: TextLabel, ma: boolean } } = {}
	for i = 1, 7 do
		local karta = novaKarta(panel, "Day" .. i, 8 + (i - 1) * 68, 302, 60, 90)
		local den = Styl.text(karta.t, "Day", 3, 6, 54, 18, 15, Styl.TLUMENA)
		den.Text = Text.den(i)
		dny[i] = {
			karta = karta, den = den, znak = Obrazky.misto(karta.t, UDim2.fromOffset(30, 45), 36),
			kolik = Styl.text(karta.t, "Value", 3, 66, 54, 18, 15, Styl.TEXT), ma = false,
		}
		okno.prst(karta.t, function()
			zprava:FireServer("razitko")
		end)
		Styl.nastred(karta.t)
	end

	-- Bonusova truhla: 264 x 220
	local bonus = novaKarta(panel, "Bonus", 488, 40, 264, 220)
	local bednaRam = Styl.ram(bonus.t, "Chest", 6, 6, 252, 203)
	Styl.vyrez(bednaRam)
	Zivly.jeviste(bednaRam, "Voda", 10)
	local bedna = truhla(bednaRam)
	local bonusNadpis = Styl.text(bonus.t, "Title", 12, 8, 160, 28, 20, Styl.TEXT, Enum.TextXAlignment.Left)
	bonusNadpis.ZIndex = 3
	bonusNadpis.Text = Text.truhla
	local bonusPocet = Styl.text(bonus.t, "Count", 192, 8, 60, 28, 20, Styl.TEXT, Enum.TextXAlignment.Right)
	bonusPocet.ZIndex = 3
	local stitek = Styl.ram(bonus.t, "RewardTile", 12, 170, 240, 34, Styl.DRAHA, 8)
	stitek.BackgroundTransparency = 0.15
	stitek.ZIndex = 3
	local bonusRada = Styl.ram(stitek, "Reward", 0, 0, 240, 34)
	local bonusHotovo = Styl.text(stitek, "Done", 8, 4, 232, 26, 18, Styl.TEXT)
	bonusHotovo.Text = Text.hotovo
	okno.prst(bonus.t, function()
		zprava:FireServer("truhla")
	end)
	Styl.nastred(bonus.t)

	-- Vpravo dole odmena na rade a hlavni tlacitko
	local naRade = Styl.ram(panel, "Reward", 488, 280, 264, 36)
	local duvod = Styl.text(panel, "Reason", 488, 280, 264, 36, 18, Styl.TLUMENA)
	local hlavni = Styl.tlacitko(panel, "Claim", 488, 336, 264, 56, Styl.ZELENA, 26)
	okno.prst(hlavni.t, function()
		local z = stav
		if z then
			local co, index = dalsiOdmena(z)
			if co then
				zprava:FireServer(co, index)
			end
		end
	end)

	-- Hrac jeste nema mazlicka, nebo kratka zprava po vyzvednuti
	local hlaska = Styl.ram(panel, "Message", 150, 158, 460, 48, Styl.DRAHA, 10)
	hlaska.ZIndex = 9
	local hlaskaText = Styl.text(hlaska, "Text", 8, 0, 444, 48, 20, Styl.TEXT)
	local hlaskaDo = 0
	-- Bez mazlicka je okno jinak prazdne: nad vetou stoji hnizdo s vejcem
	local bezMazlicka = Obrazky.ikona(panel, "Hnizdo", UDim2.fromOffset(380, 112), 80)

	-- Prvni bunka prave listy s poctem odmen a kratkou zpravou vedle
	local function otevritOkno()
		Zvuky.hrat("klik")
		Okna.otevrit("Ukoly")
	end
	local bunka = PravaLista.bunka(1, "DailyButton", "Tasks", "Fajfka", function(): boolean
		return stav ~= nil and Okna.volno()
	end, otevritOkno)
	local bublinaDo = 0
	local bublina = PravaLista.hlaska(bunka, function(): boolean
		return os.clock() < bublinaDo
	end, otevritOkno)
	bunka.kyvat = function(t: number): number
		return if bunka.odznak.Visible and t % 4 < 0.7 then 7 * math.sin(t * 18) else 0
	end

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
		for i, k in radky do
			local u = z.seznam[i]
			local klic = if u then `{u.druh}:{hrdina.druh}:{hrdina.faze}:{kamarad.druh}:{kamarad.faze}` else ""
			if u and klic ~= k.scenka then
				k.scenka = klic
				k.hybat = ScenyUkolu.postavit(k.scena, u.druh, hrdina, kamarad)
			end
		end
	end

	local function oznacit(k: Karta, jde: boolean, jeNaRade: boolean)
		k.t.Active = jde
		k.obtah.Color = if jeNaRade then Styl.VYBER else Styl.OKRAJ
	end

	-- otevira = okno se prave otevrelo: fajfky i truhla uz jsou na svem miste, nic nedopada
	local function prekreslit(otevira: boolean?)
		local z = stav
		local dopad = okno.jeOtevrene() and not otevira
		PravaLista.odznak(bunka, if z then cekaOdmen(z) else 0)
		for _, k in radky do
			k.karta.t.Visible = z ~= nil
		end
		for _, d in dny do
			d.karta.t.Visible = z ~= nil
		end
		bezMazlicka.Visible = z == nil
		dnyNadpis.Visible, bonus.t.Visible, hlavni.t.Visible = z ~= nil, z ~= nil, z ~= nil
		if not z then
			naRade.Visible, duvod.Visible = false, false
			hlaskaText.Text = Text.zacatek
			hlaska.BackgroundTransparency = 0.99 -- vrstvy desky zmizi, prvek uz pruhledny je (Styl.deska)
			return
		end
		hlaska.BackgroundTransparency = 0
		local co, index = dalsiOdmena(z)
		local splneno = 0
		for i, k in radky do
			local u = z.seznam[i]
			splneno += if u.ma >= u.cil then 1 else 0
			k.ceka = u.ma >= u.cil and not u.vzato
			k.text.Text = Text.druhy[u.druh] or u.druh
			k.text.TextColor3 = if u.vzato then Styl.TLUMENA else Styl.TEXT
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
			ukazOdmenu(k.odmena, Pravidla.odmena(i, z.prijem), 22, 17, Enum.HorizontalAlignment.Right)
			k.odmena.Visible = not u.vzato
			odskrtnout(k.hotovo, u.vzato, dopad)
			oznacit(k.karta, k.ceka, co == "ukol" and index == i)
		end
		for i, d in dny do
			local dnesni = i == z.razitko and z.darek
			local ma = i <= z.razitko and not dnesni
			local o = Pravidla.darek(i, z.prijem, Gemy.videt())
			Obrazky.nastav(d.znak, if ma then "Fajfka" elseif o.vejce then "Hnizdo" elseif o.gemy > 0 then "Gemy" elseif o.jidlo > 0 then "bobule" else "Zlato")
			d.kolik.Text = if o.vejce then Text.vzacne else Styl.kratce(math.max(o.zlato, o.jidlo, o.gemy))
			d.kolik.TextColor3 = if ma then Styl.TLUMENA else Styl.TEXT
			d.den.TextColor3 = if dnesni then Styl.TEXT else Styl.TLUMENA
			if ma and not d.ma and dopad then
				Styl.poskocit(d.znak, 2)
			end
			d.ma = ma
			oznacit(d.karta, dnesni, dnesni and co == "razitko")
		end
		local truhlaCeka = Pravidla.truhlaJde(z)
		bedna.nastavit(z.truhla, truhlaCeka, not dopad)
		bonusPocet.Text = `{splneno}/{#z.seznam}`
		ukazOdmenu(bonusRada, Pravidla.truhla(z.prijem), 22, 18, Enum.HorizontalAlignment.Center)
		bonusRada.Visible, bonusHotovo.Visible = not z.truhla, z.truhla
		oznacit(bonus, truhlaCeka, co == "truhla")

		naRade.Visible, duvod.Visible = co ~= nil, co == nil
		if co then
			ukazOdmenu(naRade, if co == "ukol" then Pravidla.odmena(index or 1, z.prijem) elseif co == "truhla" then Pravidla.truhla(z.prijem)
				else Pravidla.darek(z.razitko, z.prijem, Gemy.videt()), 28, 22, Enum.HorizontalAlignment.Center)
		end
		duvod.Text = if z.truhla then Text.vse else Text.nic
		hlavni.napis.Text = if co == "truhla" then Text.otevritTruhlu else Text.vzit
		Styl.zapnout(hlavni, co ~= nil, Styl.ZELENA)
	end

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			prekreslit(true)
			postavitScenky()
			-- Radky prijdou jeden po druhem
			for i, k in radky do
				Styl.poskocit(k.karta.t, 0.94, 0.04 * i)
			end
			Styl.poskocit(bonus.t, 0.94, 0.16)
		end
	end)
	-- V otevrenem okne se hybou scenky ukolu a truhla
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
		for i, k in radky do
			local hrat = k.hybat
			if hrat and k.karta.t.Visible then
				hrat(t + i * 0.8, k.ceka)
			end
		end
	end)

	local function rict(text: string)
		if okno.jeOtevrene() then
			hlaskaText.Text = text
			hlaskaDo = os.clock() + 2.5
			Styl.poskocit(hlaska, 0.8)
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
			local prvek: GuiObject = if typ == "truhla" then bonus.t
				elseif typ == "razitko" then dny[math.clamp(if z then z.razitko else 1, 1, 7)].karta.t
				else radky[udalost.index].karta.t
			Styl.poskocit(prvek, 0.94)
			if typ == "truhla" and okno.jeOtevrene() then
				vysypat(panel, bonus.t.Position.X.Offset, bonus.t.Position.Y.Offset)
			end
			local o: Pravidla.Odmena = udalost.odmena
			local druh = if udalost.vejce then Druhy.najit(udalost.vejce) else nil
			if druh then
				rict(Texty.ukolyVejce(druh.jmeno))
			else
				Styl.vyletet(panel, prvek.Position.X.Offset, prvek.Position.Y.Offset + 6, `+{Styl.sCarkami(math.max(o.zlato, o.jidlo, Gemy.kolik(o.gemy)))}`, Styl.ZLATA)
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
		hlaska.Visible = stav == nil or os.clock() < hlaskaDo
		zbyva.Text = if stav then Texty.ukolyZa(Pravidla.DEN - math.floor(workspace:GetServerTimeNow()) % Pravidla.DEN) else ""
		task.wait(0.2)
	end
end

return Ukoly
