--!strict
-- Okno Shop. Vlevo ctyri vejce na vyber a pod nimi tri hnizda, vpravo pult: na nem vybrane vejce a za nim
-- vykukuje mazlicek, co se z nej vylihne, dole velke tlacitko. Koupene vejce prileti z pultu do hnizda.
-- O nakupu rozhoduje server, okno jen posila zpravu KoupitVejce.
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
local Zivly = require(script.Parent.Zivly)

local OknoObchod = {}

export type Sluzby = {
	vejceV: (hnizdo: number) -> (string?, number?), -- druh vejce v hnizde a kolik sekund mu zbyva
	pocetHnizd: () -> number,
	volneHnizdo: () -> boolean,
	muzeVejce: (druh: Druhy.Druh) -> boolean,
	zlato: () -> number,
	vybratMisto: (hnizdo: number) -> (),
	hnizda: () -> (), -- otevre okno Nests
	stavet: (zivel: string) -> (), -- otevre Build rovnou s habitatem tohoto zivlu
}

type Karta = { b: TextButton, obtah: UIStroke, vejce: Frame, cena: TextLabel, druh: Druhy.Druh }
type Misto = { b: TextButton, obrazek: Frame, napis: TextLabel, akce: Styl.Tlacitko }

local HNIZD = 3
local PULT = 3.3 -- jak vysoky je pult, za kterym se mazlicek schova
local KARTA_W, KARTA_H = 212, 136
local HNIZDO_X, HNIZDO_Y, HNIZDO_KROK = 8, 328, 147 -- rada hnizd dole
local VPRAVO_X, VPRAVO_W = 452, 300
local VEJCE_X, VEJCE_Y = 60, 56 -- stred vejce na karte

function OknoObchod.postavit(sluzby: Sluzby): () -> ()
	local okno = Okna.nove("Obchod", "Shop", "Obchod", Texty.OBCHOD, 176)
	local panel, prst = okno.panel, okno.prst
	local penize = Styl.cip(panel, "Gold", 574, -16, 122, 40, Styl.VNITREK, "Zlato", 19)

	-- Pult s vejcem a mazlickem pred obrazkem jeho zivlu
	local jeviste = Styl.ram(panel, "Stage", VPRAVO_X, 36, VPRAVO_W, 200, Styl.VNITREK, 10)
	local pohled, kamera = Scenka.pohled(jeviste, 22)
	Scenka.kvadr(pohled, "Counter", 0, -PULT / 2, 0, 10, PULT, 2.6, Color3.fromHex("A5663A"))
	Scenka.kvadr(pohled, "Top", 0, -0.12, 0, 10.4, 0.36, 3, Color3.fromHex("D39A5E"))
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 2.7, -12.4), Vector3.new(0, 1.5, 0)) -- z pultu je videt jen deska, ne prazdny bok

	local jmeno = Styl.text(panel, "Name", VPRAVO_X, 244, 130, 32, 26, nil, Enum.TextXAlignment.Left)
	local proc = Styl.text(panel, "Reason", VPRAVO_X + 136, 248, VPRAVO_W - 136, 24, 16, Styl.TLUMENA, Enum.TextXAlignment.Right) -- proc koupit nejde
	local cas = Styl.cip(panel, "HatchTime", VPRAVO_X, 284, 146, 40, Styl.KARTA, "Cas", 19)
	local prijem = Styl.cip(panel, "Income", VPRAVO_X + 154, 284, 146, 40, Styl.KARTA, "Zlato", 19)
	local koupit = Styl.tlacitko(panel, "Buy", VPRAVO_X, 336, VPRAVO_W, 56, Styl.ZELENA, 26)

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
		local zivel = druh.elementy[1]
		local b = Instance.new("TextButton")
		b.Name = druh.id
		b.Position = UDim2.fromOffset(8 + (poradi - 1) % 2 * (KARTA_W + 8), 36 + (poradi - 1) // 2 * (KARTA_H + 8))
		b.Size = UDim2.fromOffset(KARTA_W, KARTA_H)
		b.Text = ""
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.Parent = panel
		Styl.nastred(b)
		Styl.zaoblit(b, 10)
		Zivly.karta(b, zivel, 10)
		local obtah = Styl.obtah(b, Styl.OKRAJ, 3, true)
		b.MouseEnter:Connect(function()
			Styl.poskocit(b, 1.03)
		end)
		-- Pod napisem a cenou obrazek ztmavne
		local pata = Styl.ram(b, "Foot", 0, 0, KARTA_W, KARTA_H, Styl.INK, 10)
		local stin = Instance.new("UIGradient")
		stin.Rotation = 90
		stin.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.6, 1),
			NumberSequenceKeypoint.new(0.8, 0.3),
			NumberSequenceKeypoint.new(1, 0.15),
		})
		stin.Parent = pata
		local mazlicek = Obrazky.misto(b, UDim2.fromOffset(148, 54), 100)
		Obrazky.portret(mazlicek, druh.id, false, 1)
		local vejce = Obrazky.misto(b, UDim2.fromOffset(VEJCE_X, VEJCE_Y), 92)
		vejce.ZIndex = 3
		Obrazky.portret(vejce, druh.id, true)
		Obrazky.ikona(b, zivel, UDim2.fromOffset(21, 118), 22)
		local popis = Styl.text(b, "Element", 38, 105, 72, 26, 19, nil, Enum.TextXAlignment.Left)
		popis.ZIndex = 4
		popis.Text = Druhy.JMENA_ELEMENTU[zivel]
		local radekCeny = Styl.ram(b, "Price", 112, 104, 90, 28)
		radekCeny.ZIndex = 4
		Styl.rada(radekCeny, 5, Enum.HorizontalAlignment.Right)
		Styl.znak(radekCeny, "Zlato", 24, 1)
		local cena = Styl.volnyText(radekCeny, "Value", 28, 19, nil, 2)
		cena.Text = Styl.sCarkami(druh.cenaVejce)
		table.insert(karty, { b = b, obtah = obtah, vejce = vejce, cena = cena, druh = druh })
		prst(b, function()
			if vybrany ~= druh.id then
				vybrany = druh.id
				kreslit()
				Styl.poskocit(vejce, 1.2)
			end
		end)
	end

	-- Hnizda na vezi: cekajici vejce s casem, hotove s tlacitkem
	local pas = Styl.ram(panel, "MyNests", HNIZDO_X, HNIZDO_Y, 432, 64)
	local mista: { Misto } = {}
	for n = 1, HNIZD do
		local b = Instance.new("TextButton")
		b.Name = "Nest" .. n
		b.Position = UDim2.fromOffset((n - 1) * HNIZDO_KROK, 0)
		b.Size = UDim2.fromOffset(138, 64)
		b.BackgroundColor3 = Styl.KARTA
		b.Text = ""
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.Parent = pas
		Styl.zaoblit(b, 10)
		local obrazek = Obrazky.misto(b, UDim2.fromOffset(29, 32), 44)
		local napis = Styl.text(b, "State", 60, 18, 70, 28, 19, nil, Enum.TextXAlignment.Left)
		local akce = Styl.tlacitko(b, "Hatch", 54, 16, 76, 32, Styl.MODRA, 16) -- zelene je v okne jen velke tlacitko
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
		mista[n] = { b = b, obrazek = obrazek, napis = napis, akce = akce }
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
		penize.Text = Styl.zasoba(mam)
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
			Zivly.jeviste(jeviste, druh.elementy[1], 10)
			jmeno.Text = druh.jmeno
			cas.Text = Texty.casLihnuti(druh.casLihnuti)
			prijem.Text = Texty.petsZaMinutu(tostring(druh.prijem))
		end
		for _, k in karty do
			k.obtah.Color = if k.druh.id == vybrany then Styl.VYBER else Styl.OKRAJ
			k.cena.TextColor3 = if mam >= (k.druh.cenaVejce or 0) then Styl.TEXT else Styl.CHYBI
		end
		-- Kdyz koupit nejde, vedle jmena stoji proc a tlacitko zavede hrace tam, kde to napravi
		local cena = druh.cenaVejce or 0
		if not sluzby.volneHnizdo() then
			duvod = "hnizda"
			proc.Text = Texty.OBCHOD_PLNO
			koupit.napis.Text = Texty.OBCHOD_HNIZDA
			Styl.zapnout(koupit, true, Styl.MODRA)
		elseif not sluzby.muzeVejce(druh) then
			duvod = "stavet"
			proc.Text = Texty.obchodBezDomova(Druhy.JMENA_ELEMENTU[druh.elementy[1]])
			koupit.napis.Text = Texty.OBCHOD_DOMOV
			Styl.zapnout(koupit, true, Styl.ZELENA)
		else
			duvod = "koupit"
			proc.Text = if mam < cena then Texty.obchodChybi(Styl.sCarkami(cena - mam)) else ""
			koupit.napis.Text = Texty.KOUPIT
			Styl.zapnout(koupit, mam >= cena, Styl.ZELENA)
		end
		proc.TextColor3 = if duvod == "koupit" then Styl.CHYBI else Styl.TLUMENA

		local hnizd = sluzby.pocetHnizd()
		for n, m in mista do
			local id, zbyva = sluzby.vejceV(n)
			local hotove = id ~= nil and zbyva == 0
			local zamcene = id == nil and n > hnizd
			m.akce.t.Visible = hotove
			m.napis.Visible = not hotove
			m.b.Active = id ~= nil or zamcene -- prazdne hnizdo nema co otevrit
			if id then
				Obrazky.portret(m.obrazek, id, true)
				m.napis.Text = Texty.casLihnuti(zbyva or 0)
				m.napis.TextColor3 = Styl.TEXT
			else
				Obrazky.nastav(m.obrazek, if zamcene then "Zamek" else "Hnizdo")
				m.napis.Text = if zamcene then Texty.HNIZDO_ZAMCENE else Texty.HNIZDO_PRAZDNE
				m.napis.TextColor3 = Styl.TLUMENA
				-- Obrazek hnizda ma v sobe vejce. V prazdnem je proto jen naznaceny, aby nevypadal jako skutecne.
				local obraz = m.obrazek:FindFirstChild("Obrazek")
				if obraz and obraz:IsA("ImageLabel") then
					obraz.ImageTransparency = if zamcene then 0 else 0.6
				end
			end
			-- Nove vejce prileti z pultu do hnizda
			if id and not prvni and minule[n] ~= id then
				local let = Obrazky.misto(panel, UDim2.fromOffset(VPRAVO_X + 97, 142), 130)
				let.ZIndex = 12
				Obrazky.portret(let, id, true)
				m.obrazek.Visible = false
				local cil = UDim2.fromOffset(HNIZDO_X + (n - 1) * HNIZDO_KROK + 29, HNIZDO_Y + 32)
				local pohyb = TweenService:Create(let, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = cil, Size = UDim2.fromOffset(44, 44), Rotation = 360 })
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
			local druh = Druhy.najit(vybrany)
			sluzby.stavet(if druh then druh.elementy[1] else "Zeme")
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
			k.vejce.Position = UDim2.fromOffset(VEJCE_X, VEJCE_Y - skok * 10)
		end
		for n, m in mista do
			local id, zbyva = sluzby.vejceV(n)
			m.obrazek.Rotation = if id and zbyva == 0 then math.sin(t * 13) * 11 elseif id then math.sin(t * 2 + n) * 4 else 0
		end
	end)
	return kreslit
end

return OknoObchod
