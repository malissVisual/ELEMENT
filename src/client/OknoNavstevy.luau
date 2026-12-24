--!strict
-- Okno Islands (24. 12., prototyp navstev): karta kazdeho hrace na serveru se zivym mazlickem, tvari,
-- poctem srdci a druhu a tlacitkem Visit. Kdyz je hrac sam, pluje misto karet lodka a dve tlacitka radi,
-- co delat. Udaje cte z atributu hracu (Systems/Navstevy), plavbu posila zpravou Cestovat.
-- Otevira se pres Okna.otevrit("Ostrovy"): rozcestnik u mola doma a clun v pristavu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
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
local BARVA = hex("398E89")
local RUZOVA = hex("C9476F")
local W, H, MEZERA = 236, 160, 9
local OBLOHY = { hex("8FD3FF"), hex("FFC7A8"), hex("C5B4FF"), hex("A5EBC4") }

-- Zkusebni nabidka: karty s vymyslenymi hraci, dokud se okno nezavre
local ukazka: { Hostitel }? = nil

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
	local okno = Okna.nove("Ostrovy", "IslandsWindow", "Pristav", T.titul, BARVA, 176)
	local panel = okno.panel

	-- Muj ostrov: srdce a druhy, at je s cim se porovnat
	local muj = Styl.ram(panel, "Mine", 206, 12, 484, 36, Styl.VNITREK, 11)
	Styl.text(muj, "Name", 12, 4, 200, 28, 17, Styl.TLUMENA, Enum.TextXAlignment.Left).Text = T.muj
	local mojeSrdce = Styl.cip(muj, "Hearts", 226, 4, 120, 28, RUZOVA, "Krizeni", 17)
	local mojeDruhy = Styl.cip(muj, "Species", 354, 4, 120, 28, Styl.KARTA, "Kniha", 17)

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
		Styl.okraj(ram, H, 4)
		Styl.obtah(ram, Styl.INK, 2.5)
		local scena = Styl.ram(ram, "Stage", 8, 8, 96, 100, Color3.new(1, 1, 1), 11)
		scena.ClipsDescendants = true
		Styl.obtah(scena, Styl.INK, 2.5)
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
		Styl.obtah(tvar, Styl.KREM, 2)
		local navstivit = Styl.tlacitko(ram, "Visit", 8, 114, 220, 38, Styl.ZELENA, 20, "Pristav", 26)
		navstivit.napis.Text = T.navstivit
		local k: Karta = {
			ram = ram, scena = scena, pohled = pohled, tvar = tvar,
			jmeno = Styl.text(ram, "Name", 112, 6, 118, 26, 19, Styl.KREM, Enum.TextXAlignment.Left),
			srdci = Styl.cip(ram, "Hearts", 112, 35, 56, 26, RUZOVA, "Krizeni", 15),
			druhu = Styl.cip(ram, "Species", 172, 35, 58, 26, Styl.VNITREK, "Kniha", 15),
			nej = Styl.text(ram, "Best", 112, 66, 118, 40, 17, Styl.ZLATA, Enum.TextXAlignment.Left),
			navstivit = navstivit, id = math.huge, klic = "", herec = nil,
		}
		k.nej.TextWrapped = true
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
			local stary = k.herec
			if stary then
				stary.model:Destroy()
			end
			k.herec = if druh then Scenka.tvor(k.pohled, druh.id, faze, 1.6 + faze * 0.25) else nil
		end
	end

	------------------------------------------------------------------------
	-- Nikdo jiny tu neni
	------------------------------------------------------------------------
	local sam = Styl.ram(panel, "Alone", 0, 0, 760, 400)
	local more = Styl.ram(sam, "Ship", 16, 60, 330, 326, Color3.new(1, 1, 1), 12)
	more.ClipsDescendants = true
	Styl.obtah(more, Styl.INK, 4)
	Scenka.prechod(more, Lodka.NAHORE, Lodka.DOLE)
	local morePohled, moreKamera = Scenka.pohled(more, 24)
	local lod: Lodka.Lodka? = nil
	local nadpis = Styl.text(sam, "Title", 364, 74, 380, 40, 26, Styl.ZLATA)
	nadpis.Text = T.sam
	local popis = Styl.text(sam, "Text", 372, 120, 364, 84, 20, Styl.KREM)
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
