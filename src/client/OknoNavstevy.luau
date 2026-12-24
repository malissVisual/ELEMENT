--!strict
-- Okno Islands (24. 12., prototyp navstev): karta kazdeho hrace na serveru se zivym mazlickem, tvari,
-- poctem srdci a druhu a tlacitkem Visit. Kdyz je hrac sam, pluje misto karet lodka a dve tlacitka radi,
-- co delat. Pod jednou radou karet je vlastni ostrov: partak u srdicka a kolik srdci chybi k dalsimu ramu.
-- Udaje cte z atributu hracu (Systems/Navstevy), plavbu posila zpravou Cestovat.
-- Otevira se pres Okna.otevrit("Ostrovy"): rozcestnik u mola doma a clun v pristavu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Navstevy = require(ReplicatedStorage.Shared.Navstevy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Lodka = require(script.Parent.Lodka)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local OknoNavstevy = {}

type Hostitel = { id: number, jmeno: string, srdci: number, druhu: number, druh: string?, level: number }
type Karta = {
	ram: Frame,
	scena: Frame,
	pohled: ViewportFrame,
	tvar: ImageLabel,
	jmeno: TextLabel,
	srdci: TextLabel,
	druhu: TextLabel,
	nej: TextLabel,
	navstivit: Styl.Tlacitko,
	id: number,
	klic: string, -- co stoji ve scence (druh a faze)
	herec: Scenka.Herec?,
}

local hrac = Players.LocalPlayer
local hex = Color3.fromHex
local RUZOVA = hex("A34D68")
local W, H, MEZERA = 236, 160, 9
-- Prahy ramu cedulky u srdicka, stejne jako RAMY v shared/Navstevy
local STRIBRNY, ZLATY = 10, 50
local BILA = Color3.new(1, 1, 1)
local OBLOHY = { hex("8FD3FF"), hex("FFC7A8"), hex("C5B4FF"), hex("A5EBC4") }

-- Zkusebni nabidka: karty s vymyslenymi hraci, dokud se okno nezavre
local ukazka: { Hostitel }? = nil

-- Stitek s cislem a tmavym obrysem, at vystoupi z barevne karty
local function cip(rodic: Instance, jmeno: string, x: number, y: number, w: number, h: number, barva: Color3, klic: string, velikost: number): TextLabel
	local t = Styl.cip(rodic, jmeno, x, y, w, h, barva, klic, velikost)
	local ram = t.Parent
	if ram and ram:IsA("GuiObject") then
		Styl.obtah(ram, Styl.OKRAJ, 2)
	end
	return t
end

local function cislo(p: Player, atribut: string): number
	local v = p:GetAttribute(atribut)
	return if typeof(v) == "number" then v else 0
end

local function udaje(p: Player): Hostitel
	local druh, level = p:GetAttribute("NejDruh"), cislo(p, "NejLevel")
	return { id = p.UserId, jmeno = p.DisplayName, srdci = cislo(p, "Srdce"), druhu = cislo(p, "Druhu"), druh = if typeof(druh) == "string" then druh else nil, level = level }
end

local function hostitele(): { Hostitel }
	local vymysleni = ukazka
	if vymysleni then
		return vymysleni
	end
	local seznam: { Hostitel } = {}
	for _, p in Players:GetPlayers() do
		if p ~= hrac and p:GetAttribute("Ostrov") ~= nil then
			table.insert(seznam, udaje(p))
		end
	end
	table.sort(seznam, function(a: Hostitel, b: Hostitel): boolean
		return if a.srdci ~= b.srdci then a.srdci > b.srdci else a.id < b.id
	end)
	return seznam
end

function OknoNavstevy.ukazat()
	local jmena: { string } = Texty.NAVSTEVY.zkusebni
	ukazka = {
		{ id = 0, jmeno = jmena[1], srdci = 128, druhu = 9, druh = "led", level = 10 },
		{ id = 0, jmeno = jmena[2], srdci = 14, druhu = 5, druh = "lava", level = 6 },
		{ id = 0, jmeno = jmena[3], srdci = 0, druhu = 1, druh = nil, level = 0 },
	}
	Okna.otevrit("Ostrovy")
end

function OknoNavstevy.postavit()
	local T = Texty.NAVSTEVY
	local okno = Okna.nove("Ostrovy", "IslandsWindow", "Pristav", T.titul, 176)
	local panel = okno.panel

	-- Muj ostrov: srdce a druhy, at je s cim se porovnat
	local muj = Styl.ram(panel, "Mine", 206, -14, 484, 36, Styl.VNITREK, 11)
	Styl.obtah(muj, Styl.OKRAJ, 2)
	local mujNadpis = Styl.text(muj, "Name", 12, 4, 200, 28, 19, Styl.TEXT, Enum.TextXAlignment.Left)
	Styl.obrys(mujNadpis, 2)
	mujNadpis.Text = T.muj
	local mojeSrdce = cip(muj, "Hearts", 226, 4, 120, 28, RUZOVA, "Krizeni", 18)
	local mojeDruhy = cip(muj, "Species", 354, 4, 120, 28, Styl.KARTA, "Kniha", 18)

	------------------------------------------------------------------------
	-- Karty
	------------------------------------------------------------------------
	local posuv = Instance.new("ScrollingFrame")
	posuv.Name = "List"
	posuv.Position = UDim2.fromOffset(12, 56)
	posuv.Size = UDim2.fromOffset(740, 336)
	posuv.BackgroundTransparency = 1
	posuv.BorderSizePixel = 0
	posuv.ScrollBarThickness = 6
	posuv.ScrollBarImageColor3 = Styl.TLUMENA
	posuv.ScrollingDirection = Enum.ScrollingDirection.Y
	posuv.Parent = panel

	local karty: { Karta } = {}
	local function novaKarta(i: number): Karta
		local ram = Styl.ram(posuv, "Island" .. i, 4 + (i - 1) % 3 * (W + MEZERA), 4 + (i - 1) // 3 * (H + 8), W, H, Styl.KARTA, 13)
		Styl.obtah(ram, Styl.OKRAJ, 2)
		local scena = Styl.ram(ram, "Stage", 8, 8, 96, 100, Color3.new(1, 1, 1), 11)
		scena.ClipsDescendants = true
		Styl.obtah(scena, Styl.OKRAJ, 2.5)
		Scenka.prechod(scena, OBLOHY[(i - 1) % #OBLOHY + 1], hex("4DA8EA"))
		local pohled, kamera = Scenka.pohled(scena, 24)
		local stred = Vector3.new(0, 1.15, 0)
		kamera.CFrame = CFrame.lookAt(stred + Vector3.new(0, 1.2, -8), stred)
		Scenka.kvadr(pohled, "Grass", 0, -0.5, 1, 7, 1, 5, hex("6CC25B"))
		Scenka.kvadr(pohled, "Sand", 0, -0.7, 1, 9, 0.9, 7, hex("FFE0A0"))
		local tvar = Instance.new("ImageLabel")
		tvar.Name = "Face"
		tvar.BackgroundColor3 = Styl.VNITREK
		tvar.BorderSizePixel = 0
		tvar.Position = UDim2.fromOffset(4, 4)
		tvar.Size = UDim2.fromOffset(36, 36)
		tvar.ZIndex = 4
		tvar.Parent = scena
		Styl.zaoblit(tvar, 18)
		Styl.obtah(tvar, Styl.BILA, 2)
		local navstivit = Styl.tlacitko(ram, "Visit", 8, 114, 220, 38, Styl.ZELENA, 20, "Pristav", 26)
		navstivit.napis.Text = T.navstivit
		local k: Karta = {
			ram = ram, scena = scena, pohled = pohled, tvar = tvar,
			jmeno = Styl.text(ram, "Name", 112, 5, 118, 27, 20, Styl.TEXT, Enum.TextXAlignment.Left),
			srdci = cip(ram, "Hearts", 112, 35, 56, 26, RUZOVA, "Krizeni", 15),
			druhu = cip(ram, "Species", 172, 35, 58, 26, Styl.VNITREK, "Kniha", 15),
			nej = Styl.text(ram, "Best", 112, 66, 118, 40, 18, Styl.ZLATA, Enum.TextXAlignment.Left),
			navstivit = navstivit, id = math.huge, klic = "", herec = nil,
		}
		k.nej.TextWrapped = true
		Styl.obrys(k.jmeno, 2)
		Styl.obrys(k.nej, 1.8)
		okno.prst(navstivit.t, function()
			local id = k.id
			okno.zavrit()
			if id ~= 0 then
				Sit.zprava("Cestovat"):FireServer("navsteva", id)
			end
		end)
		return k
	end

	local function naplnit(k: Karta, h: Hostitel)
		if k.id ~= h.id then
			k.id = h.id
			-- Zaporna id ma jen mistni zkouska se dvema klienty, tam zadna tvar neni
			k.tvar.Image = if h.id > 0 then `rbxthumb://type=AvatarHeadShot&id={h.id}&w=150&h=150` else ""
			k.tvar.Visible = h.id > 0
		end
		k.jmeno.Text = h.jmeno
		k.srdci.Text = Styl.kratce(h.srdci)
		k.druhu.Text = T.druhu(h.druhu, #Druhy.PORADI)
		local druh = if h.druh then Druhy.najit(h.druh) else nil
		k.nej.Text = if druh then T.nejlepsi(druh.jmeno, h.level) else T.zacina
		local faze = Druhy.faze(math.max(1, h.level))
		local klic = if druh then `{druh.id}_{faze}` else "-"
		if klic ~= k.klic then
			k.klic = klic
			-- Karta ma barvu nejlepsiho mazlicka toho ostrova
			local prvni = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[1]] else Styl.MODRA
			local druha = if druh then Druhy.BARVY_ELEMENTU[druh.elementy[2] or druh.elementy[1]] else Styl.MODRA
			Scenka.prechod(k.ram, Styl.KARTA:Lerp(prvni, 0.24), Styl.VNITREK:Lerp(druha, 0.25))
			local stary = k.herec
			if stary then
				stary.model:Destroy()
			end
			k.herec = if druh then Scenka.tvor(k.pohled, druh.id, faze, 1.6 + faze * 0.25) else nil
		end
	end

	------------------------------------------------------------------------
	-- Vlastni ostrov pod jednou radou karet. Pri vic nez trech hracich patri cele okno jim.
	------------------------------------------------------------------------
	local doma = Styl.ram(panel, "MyIsland", 16, 234, 728, 156, Styl.KARTA, 13)
	Scenka.prechod(doma, Styl.KARTA:Lerp(Styl.AKCENT.Pristav, 0.21), Styl.VNITREK:Lerp(Styl.AKCENT.Pristav, 0.15))
	Styl.obtah(doma, Styl.OKRAJ, 2)
	doma.Visible = false
	local domaScena = Styl.ram(doma, "Stage", 8, 8, 316, 136, Color3.new(1, 1, 1), 11)
	domaScena.ClipsDescendants = true
	Styl.obtah(domaScena, Styl.OKRAJ, 2.5)
	Scenka.prechod(domaScena, hex("8FD3FF"), hex("4DA8EA"))
	local domaPohled, domaKamera = Scenka.pohled(domaScena, 24)
	do
		local stred = Vector3.new(0, 3.3, 0)
		domaKamera.CFrame = CFrame.lookAt(stred + Vector3.new(0, 3.4, -20.5), stred)
	end
	cip(doma, "HeartIcon", 338, 12, 44, 40, RUZOVA, "Krizeni", 26).Visible = false
	local domaPocet = Styl.text(doma, "Count", 392, 10, 324, 44, 32, Styl.TEXT, Enum.TextXAlignment.Left)
	Styl.obrys(domaPocet, 2.5)
	local domaKolik = Styl.text(doma, "Next", 338, 58, 378, 28, 20, Styl.ZLATA, Enum.TextXAlignment.Left)
	Styl.obrys(domaKolik, 2)
	local pruh = Styl.ram(doma, "Bar", 338, 90, 374, 22, Styl.VNITREK, 11)
	Styl.obtah(pruh, Styl.OKRAJ, 2.5)
	local vypln = Styl.ram(pruh, "Fill", 0, 0, 0, 22, RUZOVA, 11)
	Styl.text(doma, "Tip", 338, 118, 378, 24, 17, Styl.TEXT, Enum.TextXAlignment.Left).Text = T.ramRada

	local cedule: Model? = nil
	local srdicko: Model? = nil
	local srdickoDoma = CFrame.identity
	local mala: { Model } = {} -- srdicka, ktera stoupaji od cedulky, kdyz uz nejaka jsou
	local domaHerec: Scenka.Herec? = nil
	local domaKlic, domaSrdci = "", -1

	local function domaPostavit()
		Scenka.kvadr(domaPohled, "Grass", 0, -0.5, 2, 15, 1, 8, hex("6CC25B"))
		Scenka.kvadr(domaPohled, "Sand", 0, -0.8, 1.5, 18, 1, 10, hex("FFE0A0"))
		-- Zacatek mola vlevo (divak ma +X vlevo) a palma vpravo vzadu
		for i = 0, 3 do
			Scenka.kvadr(domaPohled, "Plank", 6.4, 0.1, -2.6 + i * 1.3, 3.4, 0.3, 1.1, if i % 2 == 0 then hex("A9713F") else hex("96643E"))
		end
		Scenka.kvadr(domaPohled, "Trunk", -6.6, 2.4, 3.4, 0.7, 4.8, 0.7, hex("9A6B43"))
		for i = 0, 2 do
			Scenka.kvadr(domaPohled, "Leaf", -6.6, 4.9 + i * 0.25, 3.4, if i == 1 then 1.1 else 4.6 - i, 0.35, if i == 1 then 4.4 else 1.1, hex("3E9E52"))
		end
		local nova = Navstevy.postavitSrdce(CFrame.identity)
		nova:PivotTo(CFrame.new(2, 0, 0.6))
		nova.Parent = domaPohled
		cedule = nova
		local s = nova:FindFirstChild("IslandHeart")
		if s and s:IsA("Model") then
			srdicko, srdickoDoma = s, s:GetPivot()
		end
		for i = 1, 3 do
			mala[i] = Navstevy.srdce(CFrame.new(0, -20, 0), 0.13)
		end
	end

	local function domaPrekreslit(ja: Hostitel)
		if not cedule then
			domaPostavit()
		end
		if ja.srdci ~= domaSrdci then
			domaSrdci = ja.srdci
			local dalsi = if ja.srdci < STRIBRNY then STRIBRNY elseif ja.srdci < ZLATY then ZLATY else nil
			local od = if dalsi == ZLATY then STRIBRNY else 0
			domaPocet.Text = T.srdci(Styl.kratce(ja.srdci))
			domaKolik.Text = if dalsi then T.kRamu(dalsi - ja.srdci, if dalsi == ZLATY then T.ramy.zlaty else T.ramy.stribrny) else T.ramNejvyssi
			local podil = if dalsi then (ja.srdci - od) / (dalsi - od) else 1
			vypln.Visible = podil > 0
			vypln.Size = UDim2.new(math.max(podil, 0.06), 0, 1, 0)
			vypln.BackgroundColor3 = if dalsi then RUZOVA:Lerp(BILA, 0.2) else Styl.ZLATA
			if cedule then
				Navstevy.napsatSrdce(cedule, ja.srdci)
			end
			for i, m in mala do
				m.Parent = if i <= ja.srdci then domaPohled else nil
			end
		end
		-- Partak, bez nej nejlepsi mazlicek
		local partak, level = hrac:GetAttribute("PartakDruh"), ja.level
		local druh = if typeof(partak) == "string" then partak else ja.druh
		if typeof(partak) == "string" then
			level = cislo(hrac, "PartakLevel")
		end
		local faze = Druhy.faze(math.max(1, level))
		local klic = if druh then `{druh}_{faze}` else "-"
		if klic ~= domaKlic then
			domaKlic = klic
			if domaHerec then
				domaHerec.model:Destroy()
			end
			domaHerec = if druh then Scenka.tvor(domaPohled, druh, faze, 2.8 + faze * 0.4) else nil
		end
	end

	local function domaHybat(ted: number)
		if srdicko then
			srdicko:PivotTo(srdickoDoma * CFrame.new(0, 0.18 * math.sin(ted * 2), 0) * CFrame.Angles(0, 0.35 * math.sin(ted * 1.3), 0))
		end
		for i, m in mala do
			if m.Parent then
				local u = (ted * 0.35 + i / 3) % 1
				m:PivotTo(CFrame.new(2 + 1.9 * math.sin(i * 2.1 + ted * 0.8), 4.2 + 3.4 * u, -0.8))
			end
		end
		local h = domaHerec
		if h then
			local poza, vyskok, otoceni = Pohyb.predstaveni(ted)
			Scenka.hrej(h, CFrame.new(-2.6, vyskok * h.vyska, -0.6) * CFrame.Angles(0, otoceni - 0.25, 0), poza)
		end
	end

	------------------------------------------------------------------------
	-- Nikdo jiny tu neni
	------------------------------------------------------------------------
	local sam = Styl.ram(panel, "Alone", 0, 0, 760, 400)
	local more = Styl.ram(sam, "Ship", 16, 60, 330, 326, Color3.new(1, 1, 1), 12)
	more.ClipsDescendants = true
	Styl.obtah(more, Styl.OKRAJ, 4)
	Scenka.prechod(more, Lodka.NAHORE, Lodka.DOLE)
	local morePohled, moreKamera = Scenka.pohled(more, 24)
	local lod: Lodka.Lodka? = nil
	local nadpis = Styl.text(sam, "Title", 364, 74, 380, 40, 26, Styl.ZLATA)
	Styl.obrys(nadpis, 2.5)
	nadpis.Text = T.sam
	local popis = Styl.text(sam, "Text", 372, 120, 364, 84, 20, Styl.TEXT)
	popis.TextWrapped = true
	popis.Text = T.samPopis
	local pozvat = Styl.tlacitko(sam, "Invite", 372, 222, 364, 70, Styl.ZELENA, 25, "Najit", 40)
	pozvat.napis.Text = T.pozvat
	local zveSe = false
	okno.prst(pozvat.t, function()
		if zveSe then
			return
		end
		zveSe = true
		local ok, smi = pcall(function(): boolean
			return SocialService:CanSendGameInviteAsync(hrac)
		end)
		local otevreno = ok and smi and pcall(function()
			SocialService:PromptGameInvite(hrac)
		end)
		if not otevreno then
			pozvat.napis.Text = T.pozvatNejde
			task.wait(2)
			pozvat.napis.Text = T.pozvat
		end
		zveSe = false
	end)
	local pristav = Styl.tlacitko(sam, "Harbor", 372, 306, 364, 70, Styl.MODRA, 25, "Pristav", 40)
	pristav.napis.Text = T.pristav
	okno.prst(pristav.t, function()
		okno.zavrit()
		if hrac:GetAttribute("VPristavu") ~= true then
			Sit.zprava("Cestovat"):FireServer("pristav")
		end
	end)

	------------------------------------------------------------------------
	local function prekreslit()
		local seznam = hostitele()
		local ja = udaje(hrac)
		mojeSrdce.Text = Styl.kratce(ja.srdci)
		mojeDruhy.Text = T.druhu(ja.druhu, #Druhy.PORADI)
		sam.Visible = #seznam == 0
		posuv.Visible = #seznam > 0
		doma.Visible = #seznam > 0 and #seznam <= 3
		posuv.Size = UDim2.fromOffset(740, if doma.Visible then H + 16 else 336)
		if doma.Visible then
			domaPrekreslit(ja)
		end
		for i, h in seznam do
			if not karty[i] then
				karty[i] = novaKarta(i)
			end
			naplnit(karty[i], h)
		end
		for i, k in karty do
			k.ram.Visible = i <= #seznam
		end
		posuv.CanvasSize = UDim2.fromOffset(0, 8 + math.ceil(#seznam / 3) * (H + 8))
		if #seznam == 0 and not lod then
			local nova = Lodka.postavit(morePohled, moreKamera, ja.druh or "vodni")
			local vzor = hrac:GetAttribute("Vzor")
			if typeof(vzor) == "string" and vzor ~= "" then
				nova.vlajka(vzor)
			end
			lod = nova
		end
	end

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			posuv.CanvasPosition = Vector2.zero
			prekreslit()
		else
			ukazka = nil
		end
	end)

	local minule, udajeKdy = 0, 0
	RunService.RenderStepped:Connect(function()
		local ted = os.clock()
		if not okno.jeOtevrene() or ted - minule < 1 / 31 then
			return
		end
		minule = ted
		if ted - udajeKdy > 0.5 then -- nekdo prisel, odesel nebo dostal srdce
			udajeKdy = ted
			prekreslit()
		end
		if sam.Visible then
			if lod then
				lod.hybat(ted)
			end
			return
		end
		if doma.Visible then
			domaHybat(ted)
		end
		local nahore, dole = posuv.AbsolutePosition.Y, posuv.AbsolutePosition.Y + posuv.AbsoluteSize.Y
		for i, k in karty do
			local y = k.scena.AbsolutePosition.Y
			local h = k.herec
			if h and k.ram.Visible and y < dole and y + k.scena.AbsoluteSize.Y > nahore then
				local poza, vyskok, otoceni = Pohyb.predstaveni(ted + i * 3.7)
				Scenka.hrej(h, CFrame.new(0, vyskok * h.vyska, 0) * CFrame.Angles(0, otoceni, 0), poza)
			end
		end
	end)
end

return OknoNavstevy
