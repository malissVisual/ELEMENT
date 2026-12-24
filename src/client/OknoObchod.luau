--!strict
-- Okno Shop podle navrhu z Figmy (24. 12.). Vlevo pult: na nem vejce, ktere se klepe, a za nim vykukuje
-- mazlicek, co se z nej vylihne. Vpravo ctyri vejce na vyber a dole tri hnizda. Koupene vejce prileti
-- z pultu do hnizda. O nakupu rozhoduje server, okno jen posila zpravu KoupitVejce.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local OknoObchod = {}

export type Sluzby = {
	vejceV: (hnizdo: number) -> (string?, number?), -- druh vejce v hnizde a kolik sekund mu zbyva
	pocetHnizd: () -> number,
	volneHnizdo: () -> boolean,
	muzeVejce: (druh: Druhy.Druh) -> boolean,
	zlato: () -> number,
	vybratMisto: (hnizdo: number) -> (),
	hnizda: () -> (), -- otevre okno Nests
	stavet: () -> (), -- otevre Build
}

type Karta = { b: TextButton, obtah: UIStroke, vejce: Frame, cena: TextLabel, druh: Druhy.Druh, barva: Color3 }
type Misto = { b: TextButton, obtah: UIStroke, obrazek: Frame, napis: TextLabel, akce: Styl.Tlacitko, podklad: string }

local HNIZD = 3
local PULT = 3.3 -- jak vysoky je pult, za kterym se mazlicek schova
local HNIZDO_X, HNIZDO_Y, HNIZDO_KROK = 290, 316, 154 -- rada hnizd dole
local BILA = Color3.new(1, 1, 1)

function OknoObchod.postavit(sluzby: Sluzby): () -> ()
	local okno = Okna.nove("Obchod", "Shop", "Obchod", Texty.OBCHOD, 176)
	local panel, prst = okno.panel, okno.prst
	local penize = Styl.cip(panel, "Gold", 556, -16, 138, 40, Styl.VNITREK, "Zlato", 19)

	local vyzva = Styl.text(panel, "Pick", 292, -13, 250, 34, 23, nil, Enum.TextXAlignment.Left)
	Styl.obrys(vyzva, 2.2)
	vyzva.Text = Texty.OBCHOD_VYBER

	-- Pult s vejcem a mazlickem, cely v barve zivlu vybraneho vejce
	local jeviste = Styl.ram(panel, "Stage", 14, 44, 264, 342, Styl.VNITREK, 16)
	local ramJeviste = Styl.obtah(jeviste, Styl.KARTA, 3)
	local pozadi = Instance.new("CanvasGroup")
	pozadi.Name = "Backdrop"
	pozadi.Size = UDim2.fromOffset(264, 204)
	pozadi.BorderSizePixel = 0
	pozadi.Parent = jeviste
	Styl.zaoblit(pozadi, 16)
	local nebe = Styl.ram(pozadi, "Backlight", 0, 0, 264, 204) -- prechod patri na vlastni ram, CanvasGroup by obarvil i mazlicka
	nebe.BackgroundTransparency = 0
	local paprsky = Styl.ram(pozadi, "Rays", 132, 104, 480, 480)
	paprsky.AnchorPoint = Vector2.new(0.5, 0.5)
	for i = 0, 5 do
		local p = Styl.ram(paprsky, "Ray", 240, 240, 36, 480, BILA)
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Rotation = i * 30
		p.BackgroundTransparency = 0.86
	end
	local pohled, kamera = Scenka.pohled(pozadi, 26)
	Scenka.kvadr(pohled, "Counter", 0, -PULT / 2, 0, 9, PULT, 2.6, Color3.fromHex("A5663A"))
	Scenka.kvadr(pohled, "Top", 0, -0.12, 0, 9.4, 0.36, 3, Color3.fromHex("D39A5E"))
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 2.6, -12.4), Vector3.new(0, 1.35, 0))

	local jmeno = Styl.text(jeviste, "Name", 14, 209, 200, 32, 25, nil, Enum.TextXAlignment.Left)
	Styl.obrys(jmeno, 2.4)
	local zivel = Obrazky.misto(jeviste, UDim2.fromOffset(236, 225), 28)
	local cas = Styl.cip(jeviste, "HatchTime", 12, 246, 116, 30, Styl.DRAHA, "Cas", 18)
	local prijem = Styl.cip(jeviste, "Income", 136, 246, 116, 30, Styl.DRAHA, "Zlato", 18)
	for _, udaj in { cas, prijem } do
		(udaj.Parent :: Frame).BackgroundTransparency = 0.35
	end
	local koupit = Styl.tlacitko(jeviste, "Buy", 12, 286, 240, 46, Styl.ZELENA, 21, "Zlato", 28)

	-- Ctyri vejce na vyber
	local karty: { Karta } = {}
	local vybrany = "ohnivy"
	local kreslit: () -> ()
	local poradi = 0
	for _, id in Druhy.PORADI do
		local druh = Druhy.najit(id)
		if not druh or not druh.cenaVejce or poradi >= 4 then
			continue
		end
		poradi += 1
		local x, y = 290 + (poradi - 1) % 2 * 230, 62 + (poradi - 1) // 2 * 126
		local barva = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
		local b = Instance.new("TextButton")
		b.Name = druh.id
		b.Position = UDim2.fromOffset(x, y)
		b.Size = UDim2.fromOffset(222, 118)
		b.Text = ""
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.Parent = panel
		Styl.nastred(b)
		Styl.zaoblit(b, 14)
		local obtah = Styl.obtah(b, Styl.OKRAJ, 2)
		b.MouseEnter:Connect(function()
			b.ZIndex = 3
			Styl.poskocit(b, 1.04)
		end)
		b.MouseLeave:Connect(function()
			b.ZIndex = 1
		end)
		local podklad = Styl.ram(b, "Plate", 7, 7, 98, 104, nil, 10)
		podklad.BackgroundTransparency = 0
		Scenka.prechod(podklad, barva:Lerp(BILA, 0.75), barva:Lerp(BILA, 0.45))
		local mazlicek = Obrazky.misto(b, UDim2.fromOffset(70, 46), 92)
		Obrazky.portret(mazlicek, druh.id, false, 1)
		local vejce = Obrazky.misto(b, UDim2.fromOffset(38, 78), 74)
		vejce.ZIndex += 1
		Obrazky.portret(vejce, druh.id, true)
		Obrazky.ikona(b, druh.elementy[1], UDim2.fromOffset(202, 20), 26)
		local popis = Styl.text(b, "Name", 110, 35, 108, 28, 21)
		popis.ZIndex = 4
		Styl.obrys(popis, 2.2)
		popis.Text = druh.jmeno
		local cena = Styl.cip(b, "Price", 113, 70, 102, 38, Styl.DRAHA, "Zlato", 22);
		(cena.Parent :: Frame).BackgroundTransparency = 0.25
		cena.Text = tostring(druh.cenaVejce)
		table.insert(karty, { b = b, obtah = obtah, vejce = vejce, cena = cena, druh = druh, barva = barva })
		prst(b, function()
			if vybrany ~= druh.id then
				vybrany = druh.id
				kreslit()
				Styl.poskocit(vejce, 1.3)
			end
		end)
	end

	-- Hnizda: kazde ma barvu vejce, ktere v nem lezi
	local pas = Styl.ram(panel, "MyNests", HNIZDO_X, HNIZDO_Y, 452, 68)
	local mista: { Misto } = {}
	for n = 1, HNIZD do
		local b = Instance.new("TextButton")
		b.Name = "Nest" .. n
		b.Position = UDim2.fromOffset((n - 1) * HNIZDO_KROK, 0)
		b.Size = UDim2.fromOffset(144, 68)
		b.Text = ""
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.Parent = pas
		Styl.zaoblit(b, 13)
		local obtah = Styl.obtah(b, Styl.OKRAJ, 2)
		local obrazek = Obrazky.misto(b, UDim2.fromOffset(32, 34), 52)
		local napis = Styl.text(b, "State", 60, 14, 78, 40, 20)
		Styl.obrys(napis, 2)
		local akce = Styl.tlacitko(b, "Hatch", 58, 11, 80, 46, Styl.ZELENA, 18)
		akce.napis.Text = Texty.VYLIHNOUT
		local function stisk()
			local druh, zbyva = sluzby.vejceV(n)
			if druh and zbyva == 0 then
				sluzby.vybratMisto(n)
			elseif n > sluzby.pocetHnizd() or druh then
				sluzby.hnizda()
			end
		end
		prst(b, stisk, 1)
		prst(akce.t, stisk, 1)
		mista[n] = { b = b, obtah = obtah, obrazek = obrazek, napis = napis, akce = akce, podklad = "" }
	end

	local herec: Scenka.Herec? = nil
	local vejceNaPultu: Model? = nil
	local naPultu = ""
	local vykoukl = 0 -- cas, kdy se na pultu vymenilo vejce
	local minule: { [number]: string } = {}
	local prvni = true
	local duvod = "koupit" -- co dela velke tlacitko: "koupit", "stavet" nebo "hnizda"

	function kreslit()
		if not okno.jeOtevrene() then
			return
		end
		local druh = Druhy.najit(vybrany)
		if not druh then
			return
		end
		local mam = sluzby.zlato()
		penize.Text = Styl.kratce(mam)
		if naPultu ~= druh.id then
			naPultu = druh.id
			vykoukl = os.clock()
			if herec then
				herec.model:Destroy()
			end
			if vejceNaPultu then
				vejceNaPultu:Destroy()
			end
			herec = Scenka.tvor(pohled, druh.id, 1, 2.9)
			vejceNaPultu = Scenka.vejce(pohled, druh.id, 2.7)
			local barva = Druhy.BARVY_ELEMENTU[druh.elementy[1]]
			Scenka.prechod(nebe, barva:Lerp(BILA, 0.75), barva:Lerp(BILA, 0.4))
			Scenka.prechod(jeviste, Styl.KARTA:Lerp(barva, 0.19), Styl.VNITREK:Lerp(barva, 0.18))
			ramJeviste.Color = barva:Lerp(Styl.PANEL, 0.25)
			-- Vybrana karta sviti naplno, ostatni jsou tlumenejsi
			for _, k in karty do
				local ma = k.druh.id == druh.id
				Scenka.prechod(k.b, Styl.KARTA:Lerp(k.barva, if ma then 0.3 else 0.12), Styl.VNITREK:Lerp(k.barva, if ma then 0.4 else 0.2))
			end
			jmeno.Text = druh.jmeno
			Obrazky.nastav(zivel, druh.elementy[1])
			cas.Text = Texty.casLihnuti(druh.casLihnuti)
			prijem.Text = Texty.petsZaMinutu(tostring(druh.prijem))
		end
		for _, k in karty do
			local ma = k.druh.id == vybrany
			k.obtah.Color = if ma then Styl.VYBER else Styl.OKRAJ
			k.obtah.Thickness = if ma then 4 else 2
			k.cena.TextColor3 = if mam >= (k.druh.cenaVejce or 0) then Styl.TEXT else Styl.CHYBI
		end
		-- Tlacitko vzdy rekne, co chybi, a zavede hrace tam, kde to napravi
		local cena = druh.cenaVejce or 0
		local znak = koupit.znak :: Frame
		if not sluzby.volneHnizdo() then
			duvod = "hnizda"
			koupit.napis.Text = Texty.OBCHOD_PLNO
			Obrazky.nastav(znak, "Hnizdo")
			Styl.zapnout(koupit, true, Styl.VYLEPSENI)
		elseif not sluzby.muzeVejce(druh) then
			duvod = "stavet"
			koupit.napis.Text = Texty.obchodDomov(Druhy.JMENA_ELEMENTU[druh.elementy[1]])
			Obrazky.nastav(znak, "Build")
			Styl.zapnout(koupit, true, Styl.VYLEPSENI)
		else
			duvod = "koupit"
			koupit.napis.Text = `{Texty.KOUPIT}  {cena}`
			Obrazky.nastav(znak, "Zlato")
			Styl.zapnout(koupit, mam >= cena, Styl.ZELENA)
		end
		koupit.napis.TextSize = if duvod == "koupit" then 23 else 18
		koupit.napis.TextColor3 = if duvod == "koupit" and mam < cena then Styl.CHYBI else Styl.TEXT

		local hnizd = sluzby.pocetHnizd()
		for n, m in mista do
			local id, zbyva = sluzby.vejceV(n)
			local hotove = id ~= nil and zbyva == 0
			m.akce.t.Visible = hotove
			m.napis.Visible = not hotove
			m.obtah.Color = if hotove then Styl.ZLATA else Styl.OKRAJ
			local zamcene = id == nil and n > hnizd
			local podklad = id or (if zamcene then "zamek" else "prazdne")
			if podklad ~= m.podklad then
				m.podklad = podklad
				local v = if id then Druhy.najit(id) else nil
				local barva = if v then Druhy.BARVY_ELEMENTU[v.elementy[1]] else Styl.AKCENT.Hrad
				local sila = if v then 1 elseif zamcene then 0 else 0.45
				Scenka.prechod(m.b, Styl.KARTA:Lerp(barva, 0.26 * sila), Styl.VNITREK:Lerp(barva, 0.28 * sila))
			end
			if id then
				Obrazky.portret(m.obrazek, id, true)
				m.napis.Text = Texty.casLihnuti(zbyva or 0)
				m.napis.TextColor3 = Styl.TEXT
			else
				Obrazky.nastav(m.obrazek, if zamcene then "Zamek" else "Hnizdo")
				m.napis.Text = if zamcene then Texty.HNIZDO_ZAMCENE else Texty.HNIZDO_PRAZDNE
				m.napis.TextColor3 = Styl.TLUMENA
			end
			-- Nove vejce prileti z pultu do hnizda
			if id and not prvni and minule[n] ~= id then
				local let = Obrazky.misto(panel, UDim2.fromOffset(100, 160), 110)
				let.ZIndex = 12
				Obrazky.portret(let, id, true)
				m.obrazek.Visible = false
				local cil = UDim2.fromOffset(HNIZDO_X + (n - 1) * HNIZDO_KROK + 32, HNIZDO_Y + 34)
				local pohyb = TweenService:Create(let, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = cil, Size = UDim2.fromOffset(52, 52), Rotation = 360 })
				pohyb:Play()
				task.delay(0.55, function()
					let:Destroy()
					m.obrazek.Visible = true
					Styl.poskocit(m.obrazek, 1.6)
				end)
				vykoukl = os.clock()
			end
			minule[n] = id or ""
		end
		prvni = false
	end

	prst(koupit.t, function()
		if duvod == "hnizda" then
			sluzby.hnizda()
		elseif duvod == "stavet" then
			sluzby.stavet()
		else
			Sit.zprava("KoupitVejce"):FireServer(vybrany)
		end
	end, 1)

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			prvni = true
			vykoukl = os.clock()
			kreslit()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not okno.jeOtevrene() then
			return
		end
		local t = os.clock()
		paprsky.Rotation = t * 8 % 360
		local v = t - vykoukl
		if vejceNaPultu then
			local dosedl = Scenka.pruzne(v / 0.35)
			local naklon, skok = Scenka.kyvani(v + 1, 3.6)
			vejceNaPultu:PivotTo(CFrame.new(1.25, 0.06 + skok * 0.35 + (1 - dosedl) * 2, -0.35) * CFrame.Angles(0, 0.2, naklon))
		end
		if herec then
			-- Vykoukne zpoza pultu, predvede se a zase se schova
			local c = (v - 0.4) % 7
			local venku = if v < 0.4 then 0 elseif c < 0.4 then Scenka.pruzne(c / 0.4) elseif c < 5.6 then 1 else 1 - math.clamp((c - 5.6) / 0.25, 0, 1)
			local poza = if c < 0.4 then Pohyb.nalada("radost", c) elseif c < 2.4 then Pohyb.nalada("mava", c) elseif c > 3.6 and c < 4.4 then Pohyb.nalada("rev", c - 3.6) else Pohyb.nalada("klid", t)
			Scenka.hrej(herec, CFrame.new(-1.5, -0.35 - (1 - venku) * 3.3, 2.7) * CFrame.Angles(0, -0.22, 0), poza)
		end
		for i, k in karty do
			local naklon, skok = Scenka.kyvani(t + i * 1.7, 5.2)
			k.vejce.Rotation = math.deg(naklon) * (if k.druh.id == vybrany then 1.6 else 1)
			k.vejce.Position = UDim2.fromOffset(38, 78 - skok * 10)
		end
		for n, m in mista do
			local id, zbyva = sluzby.vejceV(n)
			m.obrazek.Rotation = if id and zbyva == 0 then math.sin(t * 13) * 11 elseif id then math.sin(t * 2 + n) * 4 else 0
		end
	end)
	return kreslit
end

return OknoObchod
