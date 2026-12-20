--!strict
-- Collection Book (napad autora N5d, 20. 12.: "knizku na collection ... v tom collection book nekde v rohu").
-- Kniha se otevira tlacitkem v rohu okna My Pets (Controllers/Mazlicci) a zabere jeho obsah. Dvoustrana
-- ukazuje dva druhy z Druhy.PORADI: objeveny barevne s portretem dospeleho, zivly, vzacnosti
-- (Krizeni.popis), poctem, kolik jich hrac ma, a zakladnimi cisly; neobjeveny jako tmava silueta
-- s napovedou, jak ho ziskat (obchod a hnizda na skalkach, nebo ktere dva zivly krizit).
-- Nahore je pocitadlo "7 / 10 discovered", listuje se sipkami po dvoustranach. Druh objeveny od
-- posledniho otevreni ma na strance razitko NEW!.
-- Nic se tu neposila: objevene druhy jsou v profilu (data.objevene) a prijdou se zpravou Stav.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Obrazky = require(script.Parent.Parent.Obrazky)

local Kniha = {}

-- Co Hud dava oknum, ktera bydli v jeho zalozce (Controllers/Mazlicci a tato kniha)
export type Okno = {
	stav: () -> any, -- posledni Stav ze serveru nebo nil
	poStavu: (f: () -> ()) -> (), -- zavolat po kazdem novem stavu
	liny: (rodic: GuiObject, kreslit: () -> (), podpis: (() -> string)?) -> (() -> ()), -- kreslit, jen kdyz je videt
	obnovovat: (f: () -> ()) -> (), -- zavolat petkrat za sekundu
	text: (rodic: Instance, velikost: number, zarovnani: Enum.TextXAlignment?) -> TextLabel,
	tlacitko: (rodic: Instance, popis: string, barva: Color3) -> TextButton,
	prst: (t: GuiButton, akce: () -> (), nejvicDole: number?) -> (), -- klik s plochou pro prst
	zaoblit: (prvek: GuiObject, polomer: number) -> (),
	otevritKrizeni: () -> (),
	zavrit: () -> (), -- zavre cele okno
	vejceVChovne: () -> boolean,
}
export type Stav = {
	habitaty: { { id: number, element: string, uroven: number, o: number } },
	tvorove: { { id: number, druh: string, level: number, xp: number, domov: number } },
	jidlo: number,
	objevene: { [string]: boolean },
}

local rgb = Color3.fromRGB
local TMAVA = rgb(21, 36, 61)
local PAPIR = rgb(255, 249, 223)
local PAPIR_TMAVY = rgb(238, 226, 190)
local DESKY = rgb(122, 78, 46)
local INKOUST = rgb(52, 44, 60)
local SEDY_INKOUST = rgb(128, 112, 100)
local STIN = rgb(10, 16, 30) -- silueta neobjeveneho druhu

type Strana = {
	ram: Frame,
	portret: Frame,
	jmeno: TextLabel,
	vzacnost: TextLabel,
	zivly: { { ram: Frame, znak: Frame, jmeno: TextLabel } },
	mam: TextLabel,
	jak: TextLabel,
	cisla: TextLabel,
	novy: TextLabel,
	cislo: TextLabel,
}

export type Ovladani = {
	otevrit: (id: string?) -> (), -- nalistuje dvoustranu s druhem (nil = prvni neobjeveny, jinak zacatek)
	objeveno: () -> (number, number), -- kolik druhu hrac objevil a kolik jich je
}

local function objeveno(s: Stav?): (number, number)
	local n = 0
	if s then
		for _, id in Druhy.PORADI do
			if s.objevene[id] == true then
				n += 1
			end
		end
	end
	return n, #Druhy.PORADI
end

-- rodic = ramecek, ktery kniha vyplni (je videt jen pri otevrene knize).
-- zpet = navrat na seznam mazlicku. nove = druhy objevene od posledniho otevreni (kniha z nej odebira,
-- co hrac videl).
function Kniha.postavit(rodic: Frame, okno: Okno, zpet: () -> (), nove: { [string]: boolean }): Ovladani
	local text, tlacitko, prst, zaoblit = okno.text, okno.tlacitko, okno.prst, okno.zaoblit
	local dvoustrana = 1
	local dvoustran = math.ceil(#Druhy.PORADI / 2)

	local zpatky = tlacitko(rodic, Texty.KNIHA_ZPET, rgb(80, 150, 235))
	zpatky.Name = "Back"
	zpatky.Size = UDim2.fromOffset(130, 44)
	zpatky.TextSize = 19
	-- Pod tlacitkem je jen papir knihy bez ovladani: plocha pro prst smi presahnout dolu
	prst(zpatky, zpet, 18)
	local nadpis = text(rodic, 24)
	nadpis.Name = "Title"
	nadpis.Position = UDim2.fromOffset(140, 0)
	nadpis.Size = UDim2.new(1, -420, 0, 40)
	nadpis.Text = Texty.KNIHA
	Obrazky.limit(nadpis, 24)
	local pocitadlo = text(rodic, 20, Enum.TextXAlignment.Right)
	pocitadlo.Name = "Discovered"
	pocitadlo.AnchorPoint = Vector2.new(1, 0)
	pocitadlo.Position = UDim2.new(1, -4, 0, 0)
	pocitadlo.Size = UDim2.fromOffset(270, 40)
	pocitadlo.TextColor3 = rgb(255, 214, 92)
	Obrazky.limit(pocitadlo, 20)

	local desky = Instance.new("Frame")
	desky.Name = "Cover"
	desky.Position = UDim2.fromOffset(0, 46)
	desky.Size = UDim2.new(1, 0, 1, -46)
	desky.BackgroundColor3 = DESKY
	desky.Parent = rodic
	zaoblit(desky, 14)
	local hrbet = Instance.new("Frame")
	hrbet.Name = "Spine"
	hrbet.AnchorPoint = Vector2.new(0.5, 0)
	hrbet.Position = UDim2.new(0.5, 0, 0, 6)
	hrbet.Size = UDim2.new(0, 6, 1, -12)
	hrbet.BackgroundColor3 = rgb(84, 52, 30)
	hrbet.BorderSizePixel = 0
	hrbet.Parent = desky

	local function novaStrana(leva: boolean): Strana
		-- Strana se pri listovani sklada ke hrbetu, proto je ukotvena u nej
		local ram = Instance.new("Frame")
		ram.Name = if leva then "PageLeft" else "PageRight"
		ram.AnchorPoint = Vector2.new(if leva then 1 else 0, 0)
		ram.Position = UDim2.new(0.5, if leva then -3 else 3, 0, 8)
		ram.Size = UDim2.new(0.5, -11, 1, -16)
		ram.BackgroundColor3 = PAPIR
		ram.ClipsDescendants = true
		ram.Parent = desky
		zaoblit(ram, 8)
		local podklad = Instance.new("Frame")
		podklad.Name = "Plate"
		podklad.Position = UDim2.fromOffset(10, 10)
		podklad.Size = UDim2.fromOffset(104, 104)
		podklad.BackgroundColor3 = PAPIR_TMAVY
		podklad.Parent = ram
		zaoblit(podklad, 10)
		local portret = Obrazky.misto(podklad, UDim2.fromScale(0.5, 0.5), 96)
		local jmeno = text(ram, 24, Enum.TextXAlignment.Left)
		jmeno.Name = "Name"
		jmeno.Position = UDim2.fromOffset(124, 8)
		jmeno.Size = UDim2.new(1, -132, 0, 30)
		jmeno.TextColor3 = INKOUST
		Obrazky.limit(jmeno, 24)
		local vzacnost = text(ram, 16) -- 16 = na telefonu (okno v meritku 0,70) 11 px, T45
		vzacnost.Name = "Rarity"
		vzacnost.Position = UDim2.fromOffset(124, 40)
		vzacnost.Size = UDim2.fromOffset(104, 22)
		vzacnost.BackgroundTransparency = 0
		vzacnost.TextColor3 = TMAVA
		zaoblit(vzacnost, 8)
		local zivly = {}
		for i = 1, 2 do
			local chip = Instance.new("Frame")
			chip.Name = "Element" .. i
			chip.Position = UDim2.fromOffset(124 + (i - 1) * 92, 68)
			chip.Size = UDim2.fromOffset(88, 24)
			chip.BackgroundColor3 = PAPIR_TMAVY
			chip.Parent = ram
			zaoblit(chip, 8)
			local znak = Obrazky.misto(chip, UDim2.new(0, 14, 0.5, 0), 20)
			local nazev = text(chip, 15, Enum.TextXAlignment.Left)
			nazev.Position = UDim2.fromOffset(28, 0)
			nazev.Size = UDim2.new(1, -30, 1, 0)
			nazev.TextColor3 = INKOUST
			Obrazky.limit(nazev, 15)
			zivly[i] = { ram = chip, znak = znak, jmeno = nazev }
		end
		local mam = text(ram, 16, Enum.TextXAlignment.Left)
		mam.Name = "Owned"
		mam.Position = UDim2.fromOffset(124, 94)
		mam.Size = UDim2.new(1, -132, 0, 22)
		mam.TextColor3 = SEDY_INKOUST
		Obrazky.limit(mam, 16)
		local ramecek = Instance.new("Frame")
		ramecek.Name = "HowTo"
		ramecek.Position = UDim2.fromOffset(10, 122)
		ramecek.Size = UDim2.new(1, -20, 1, -150)
		ramecek.BackgroundColor3 = PAPIR_TMAVY
		ramecek.Parent = ram
		zaoblit(ramecek, 10)
		local hlavicka = text(ramecek, 16, Enum.TextXAlignment.Left)
		hlavicka.Position = UDim2.fromOffset(10, 4)
		hlavicka.Size = UDim2.new(1, -20, 0, 18)
		hlavicka.TextColor3 = SEDY_INKOUST
		hlavicka.Text = Texty.KNIHA_JAK
		local jak = text(ramecek, 17, Enum.TextXAlignment.Left)
		jak.Name = "Hint"
		jak.Position = UDim2.fromOffset(10, 22)
		jak.Size = UDim2.new(1, -20, 0.5, -14)
		jak.TextColor3 = INKOUST
		jak.TextWrapped = true
		jak.TextYAlignment = Enum.TextYAlignment.Top
		Obrazky.limit(jak, 17)
		local cisla = text(ramecek, 14, Enum.TextXAlignment.Left)
		cisla.Name = "Stats"
		cisla.AnchorPoint = Vector2.new(0, 1)
		-- V dolnim vnejsim rohu stranky stoji sipka listovani, cisla ji proto uhybaji
		cisla.Position = UDim2.new(0, if leva then 54 else 10, 1, -4)
		cisla.Size = UDim2.new(1, -64, 0.5, -14)
		cisla.TextColor3 = SEDY_INKOUST
		cisla.TextWrapped = true
		cisla.TextYAlignment = Enum.TextYAlignment.Bottom
		Obrazky.limit(cisla, 14)
		local novy = text(ram, 17)
		novy.Name = "New"
		novy.Position = UDim2.fromOffset(4, 4)
		novy.Size = UDim2.fromOffset(64, 26)
		novy.Rotation = -10
		novy.BackgroundTransparency = 0
		novy.BackgroundColor3 = rgb(255, 214, 92)
		novy.TextColor3 = TMAVA
		novy.Text = Texty.KNIHA_NOVY
		novy.ZIndex = 4
		novy.Visible = false
		zaoblit(novy, 8)
		local cislo = text(ram, 16)
		cislo.Name = "PageNumber"
		cislo.AnchorPoint = Vector2.new(0.5, 1)
		cislo.Position = UDim2.new(0.5, 0, 1, -4)
		cislo.Size = UDim2.fromOffset(60, 18)
		cislo.TextColor3 = SEDY_INKOUST
		return { ram = ram, portret = portret, jmeno = jmeno, vzacnost = vzacnost, zivly = zivly, mam = mam, jak = jak, cisla = cisla, novy = novy, cislo = cislo }
	end
	local strany = { novaStrana(true), novaStrana(false) }

	local function sipka(jmeno: string, znak: string, vlevo: boolean): TextButton
		local t = tlacitko(desky, znak, rgb(80, 150, 235))
		t.Name = jmeno
		t.AnchorPoint = Vector2.new(if vlevo then 0 else 1, 1)
		t.Position = UDim2.new(if vlevo then 0 else 1, if vlevo then 14 else -14, 1, -12)
		t.Size = UDim2.fromOffset(52, 44)
		t.TextSize = 26
		t.ZIndex = 5
		return t
	end
	local predchozi = sipka("Previous", "<", true)
	local dalsi = sipka("Next", ">", false)

	local function vyplnit(strana: Strana, poradi: number, s: Stav)
		local id = Druhy.PORADI[poradi]
		local druh = if id then Druhy.najit(id) else nil
		strana.ram.Visible = druh ~= nil
		if not druh then
			return
		end
		local mamHo = s.objevene[druh.id] == true
		strana.ram:SetAttribute("Druh", druh.id)
		strana.ram:SetAttribute("Objeven", mamHo)
		Obrazky.portret(strana.portret, druh.id, false, 3)
		local pohled = strana.portret:FindFirstChildOfClass("ViewportFrame")
		if pohled then
			pohled.ImageColor3 = if mamHo then Color3.new(1, 1, 1) else STIN
		end
		strana.jmeno.Text = if mamHo then druh.jmeno else Texty.KNIHA_NEZNAMY
		local stupen = Krizeni.popis(druh.id)
		strana.vzacnost.Text = stupen.jmeno
		strana.vzacnost.BackgroundColor3 = stupen.barva
		for i, chip in strana.zivly do
			local zivel = druh.elementy[i]
			chip.ram.Visible = zivel ~= nil
			if zivel then
				Obrazky.nastav(chip.znak, zivel)
				chip.jmeno.Text = Druhy.JMENA_ELEMENTU[zivel]
			end
		end
		local kolik = 0
		for _, tvor in s.tvorove do
			if tvor.druh == druh.id then
				kolik += 1
			end
		end
		strana.mam.Text = if mamHo then Texty.knihaMam(kolik) else Texty.KNIHA_NEOBJEVEN
		local zivelA = Druhy.JMENA_ELEMENTU[druh.elementy[1]]
		local zivelB = if druh.elementy[2] then Druhy.JMENA_ELEMENTU[druh.elementy[2]] else nil
		strana.jak.Text = if zivelB then Texty.knihaKrizit(zivelA, zivelB) else Texty.KNIHA_OBCHOD
		strana.cisla.Text = if mamHo then Texty.knihaCisla(druh.sila, druh.zivoty, druh.prijem) else Texty.KNIHA_CISLA_NEZNAMA
		strana.novy.Visible = mamHo and nove[druh.id] == true
		strana.cislo.Text = tostring(poradi)
		-- Hrac stranku videl: razitko zustane do prelistovani, tlacitko knihy uz zvyraznene neni
		if mamHo and nove[druh.id] then
			task.delay(0.1, function()
				nove[druh.id] = nil
			end)
		end
	end

	local function prekreslit()
		local s = okno.stav() :: Stav?
		if not s then
			return
		end
		local mam, celkem = objeveno(s)
		pocitadlo.Text = Texty.knihaObjeveno(mam, celkem)
		vyplnit(strany[1], dvoustrana * 2 - 1, s)
		vyplnit(strany[2], dvoustrana * 2, s)
		for _, t in { predchozi, dalsi } do
			local jde = if t == predchozi then dvoustrana > 1 else dvoustrana < dvoustran
			t.Active = jde
			t.AutoButtonColor = jde
			t.BackgroundColor3 = if jde then rgb(80, 150, 235) else rgb(110, 116, 130)
		end
		rodic:SetAttribute("Dvoustrana", dvoustrana)
	end

	-- Listovani: strana, ktera se otaci, se slozi ke hrbetu, obsah se vymeni a strana se zase rozlozi
	local lista = false
	local function listovat(o: number)
		local cil = math.clamp(dvoustrana + o, 1, dvoustran)
		if cil == dvoustrana or lista then
			return
		end
		lista = true
		local strana = strany[if o > 0 then 2 else 1].ram
		local plna = strana.Size
		local slozit = TweenService:Create(strana, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.new(0, 4, plna.Y.Scale, plna.Y.Offset) })
		slozit:Play()
		slozit.Completed:Wait()
		dvoustrana = cil
		prekreslit()
		local rozlozit = TweenService:Create(strana, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = plna })
		rozlozit:Play()
		rozlozit.Completed:Wait()
		strana.Size = plna
		lista = false
	end
	prst(predchozi, function()
		listovat(-1)
	end)
	prst(dalsi, function()
		listovat(1)
	end)

	okno.poStavu(okno.liny(rodic, prekreslit))

	return {
		otevrit = function(id: string?)
			local s = okno.stav() :: Stav?
			local poradi: number? = if id then table.find(Druhy.PORADI, id) else nil
			if not poradi and s then
				-- Bez urceni: prvni nove objeveny, jinak zacatek knihy
				for i, druh in Druhy.PORADI do
					if nove[druh] and s.objevene[druh] == true then
						poradi = i
						break
					end
				end
			end
			dvoustrana = math.clamp(math.ceil((poradi or 1) / 2), 1, dvoustran)
			prekreslit()
		end,
		objeveno = function(): (number, number)
			return objeveno(okno.stav() :: Stav?)
		end,
	}
end

return Kniha
