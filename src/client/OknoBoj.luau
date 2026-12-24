--!strict
-- Okno Battle podle navrhu z Figmy (24. 12.): vyber bojovnika. Nahore arena, kde proti sobe stoji hracuv
-- mazlicek a dalsi souper z pribehu, dychaji a rvou na sebe. Dole rada mazlicku serazena podle toho, kdo
-- ma nejlepsi sanci; karta ma barvu zivlu, zeleny prouzek znamena vyhodu, cerveny nevyhodu (stejny vypocet jako na serveru).
-- Samotny souboj se ovlada kartami pres obrazovku (client/PruhSouboje) a hraje v arene (Controllers/Zapas).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local CestaPribehu = require(script.Parent.Controllers.CestaPribehu)
local Obrazky = require(script.Parent.Obrazky)
local Okna = require(script.Parent.Okna)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)

local OknoBoj = {}

export type Stav = {
	arena: unknown,
	arenaZdarma: boolean?,
	patro: number,
	kral: number?,
	tvorove: { { id: number, druh: string, level: number, utoky: { [string]: number }?, sloty: { string }?, trenink: Trenink.Stupne? } },
	dojo: unknown, -- Training Dojo (nil = nestoji)
}
type Karta = { b: TextButton, obtah: UIStroke, druh: Druhy.Druh, tvor: number }

local hex = Color3.fromHex
local W, H = 732, 214
local OBLOHA, OBZOR = hex("5DB4F2"), hex("FFE3B0")
local BILA = Color3.new(1, 1, 1)
local ctiStav: (() -> Stav?)? = nil
local bojuje = 0

-- Pro radu po souboji (client/PruhSouboje): posledni stav hrace a id mazlicka, se kterym sel do areny
function OknoBoj.souboj(): (Stav?, number)
	return if ctiStav then ctiStav() else nil, bojuje
end

-- Krizenec prechazi z barvy prvniho zivlu do druheho
local function barvyDruhu(druh: Druhy.Druh): (Color3, Color3)
	return Druhy.BARVY_ELEMENTU[druh.elementy[1]], Druhy.BARVY_ELEMENTU[druh.elementy[2] or druh.elementy[1]]
end

function OknoBoj.postavit(dejStav: () -> Stav?, stavetArenu: () -> ()): () -> ()
	ctiStav = dejStav
	local okno = Okna.nove("Souboj", "Battle", "Souboj", Texty.SOUBOJ, 184)
	local panel, prst = okno.panel, okno.prst

	local arena = Styl.ram(panel, "Arena", 14, 56, W, H, nil, 16)
	arena.BackgroundTransparency = 0
	arena.ClipsDescendants = true
	Styl.obtah(arena, Styl.INK, 2)
	Scenka.prechod(arena, OBLOHA, OBZOR)
	local pohled, kamera = Scenka.pohled(arena, 22)
	pohled.ZIndex = 1
	kamera.CFrame = CFrame.lookAt(Vector3.new(0, 3.2, -20), Vector3.new(0, 1.55, 0))
	Scenka.kvadr(pohled, "Sand", 0, -0.5, 6, 44, 1, 20, hex("E2C27E"))
	Scenka.kvadr(pohled, "Ring", 0, 0.02, 1, 17, 0.1, 6, hex("D0A862"))
	for i = -3, 3 do
		local x = i * 5.2
		Scenka.kvadr(pohled, "Wall", x, 1, 11, 5.2, 2.6, 1.4, if i % 2 == 0 then hex("8F99AE") else hex("838DA3"))
		Scenka.kvadr(pohled, "Pillar", x + 2.6, 2.2, 10.4, 1.1, 5.4, 1.1, hex("A5AEC0"))
		Scenka.kvadr(pohled, "Cap", x + 2.6, 5, 10.4, 1.6, 0.5, 1.6, hex("BCC4D2"))
	end
	local vlajky: { Part } = {}
	for i, x in { -7.8, -2.6, 2.6, 7.8 } do
		vlajky[i] = Scenka.kvadr(pohled, "Banner", x, 3.2, 9.7, 1, 2.4, 0.16, if i % 2 == 0 then hex("E8505B") else hex("FFC93C"))
	end

	-- Pruh pribehu a dalsi etapa
	local nahore = Styl.ram(arena, "Path", 0, 0, W, 46, Styl.PANEL)
	nahore.BackgroundTransparency = 0.2
	nahore.ZIndex = 3
	local drzak = Styl.ram(nahore, "Holder", 14, 3, W - 28, 40)
	drzak.ZIndex = 3
	local pruhCesty, ukazCestu = CestaPribehu.postavit(drzak, W - 28)
	pruhCesty.ZIndex = 3
	local etapaText = Styl.text(panel, "Stage", 216, 4, 480, 27, 22, Styl.ZLATA, Enum.TextXAlignment.Left)
	Styl.obrys(etapaText, 2)
	local pribeh = Styl.text(panel, "Story", 216, 30, 480, 21, 16, Styl.KREM, Enum.TextXAlignment.Left)

	-- Jmenovky pod bojovniky, v barve jejich zivlu
	local function jmenovka(jmenoRamu: string, x: number): (Frame, TextLabel, TextLabel, TextLabel, Frame, Frame)
		local f = Styl.ram(arena, jmenoRamu, x, 156, 218, 52, Styl.INK, 12)
		f.ZIndex = 4
		Styl.obtah(f, Styl.INK, 2)
		local jmeno = Styl.text(f, "Name", 10, 3, 152, 24, 19, nil, Enum.TextXAlignment.Left)
		Styl.obrys(jmeno, 2)
		local rada = Styl.ram(f, "Stats", 10, 26, 198, 22)
		Styl.rada(rada, 5, Enum.HorizontalAlignment.Left)
		Styl.znak(rada, "Krizeni", 19, 1)
		local zivoty = Styl.volnyText(rada, "Health", 22, 18, nil, 2)
		Styl.obrys(zivoty, 1.8)
		Styl.znak(rada, "Souboj", 19, 3)
		local sila = Styl.volnyText(rada, "Attack", 22, 18, nil, 4)
		Styl.obrys(sila, 1.8)
		local zivel1 = Obrazky.misto(f, UDim2.fromOffset(200, 15), 22)
		local zivel2 = Obrazky.misto(f, UDim2.fromOffset(176, 15), 22)
		return f, jmeno, zivoty, sila, zivel1, zivel2
	end
	local moje_, mojeJmeno, mojeZivoty, mojeSila, mujZivel1, mujZivel2 = jmenovka("Mine", 12)
	local jeho_, jehoJmeno, jehoZivoty, jehoSila, jehoZivel1, jehoZivel2 = jmenovka("Rival", W - 230)
	local strazceNalepka = Styl.nalepka(jeho_, -12, -19, 84, 17)
	strazceNalepka.Rotation = -8
	strazceNalepka.TextColor3 = hex("FF8A7A")
	strazceNalepka.Text = Texty.BOJ_STRAZCE
	local proti = Styl.nalepka(arena, 326, 86, 80, 42)
	proti.Rotation = -8
	proti.ZIndex = 4
	proti.Text = Texty.BOJ_PROTI
	local bojovat = Styl.tlacitko(arena, "Fight", 268, 146, 196, 60, Styl.ZELENA, 27, "Souboj", 32)
	bojovat.t.ZIndex = 5
	bojovat.napis.Text = Texty.BOJOVAT

	-- Rada bojovniku
	local pas = Styl.ram(panel, "Fighters", 14, 278, W, 112, Styl.VNITREK, 14)
	Styl.obtah(pas, Styl.INK, 2)
	local seznam = Instance.new("ScrollingFrame")
	seznam.Name = "List"
	seznam.Position = UDim2.fromOffset(6, 4)
	seznam.Size = UDim2.fromOffset(W - 12, 104)
	seznam.BackgroundTransparency = 1
	seznam.BorderSizePixel = 0
	seznam.ScrollBarThickness = 5
	seznam.ScrollBarImageColor3 = Styl.TLUMENA
	seznam.ScrollingDirection = Enum.ScrollingDirection.X
	seznam.CanvasSize = UDim2.new()
	seznam.Parent = pas
	local zadny = Styl.text(pas, "Empty", 20, 30, W - 40, 50, 22, Styl.TLUMENA)
	zadny.Text = Texty.ZADNY_TVOR

	-- Arena jeste nestoji: na jevisti je zarostla ruina, kterou prohledava hracuv mazlicek, dole rada
	local bezAreny = Styl.ram(panel, "NoArena", 14, 278, W, 112, Styl.VNITREK, 14)
	Scenka.prechod(bezAreny, Styl.KARTA:Lerp(hex("C98A4B"), 0.6), Styl.VNITREK:Lerp(hex("C98A4B"), 0.18))
	Styl.obtah(bezAreny, Styl.INK, 2)
	local znakAreny = Obrazky.ikona(bezAreny, "Arena", UDim2.fromOffset(58, 56), 76)
	local titulAreny = Styl.text(bezAreny, "Title", 112, 14, 600, 32, 24, Styl.ZLATA, Enum.TextXAlignment.Left)
	local popisAreny = Styl.text(bezAreny, "Info", 112, 48, 600, 48, 17, nil, Enum.TextXAlignment.Left)
	Styl.obrys(titulAreny, 2)
	popisAreny.TextWrapped = true
	Styl.obrys(popisAreny, 1.5)
	local postavArenu = Styl.tlacitko(bezAreny, "BuildArena", 496, 28, 220, 54, Styl.ZELENA, 20, "Build", 28)
	postavArenu.napis.Text = Texty.STAVET_ARENU
	local ruina: { Part } = {}
	local KUSY = {
		{ -7.6, 0.7, 2.4, 2.4, 1.4, 1.6, 12, "8F99AE" }, { -5.6, 0.4, 0.4, 1.4, 0.8, 1.2, -20, "A5AEC0" }, { -8.6, 1.6, 3.4, 1.4, 3.2, 1.4, 6, "838DA3" },
		{ 7.2, 0.6, 1.8, 2.6, 1.2, 1.8, -14, "8F99AE" }, { 9, 1.8, 3.2, 1.5, 3.6, 1.5, -5, "A5AEC0" }, { 5.3, 0.35, -0.6, 1.1, 0.7, 1, 30, "838DA3" },
		{ -3.4, 0.5, 4.4, 2.2, 1, 1.6, 8, "5FB548" }, { 3.2, 0.6, 4.8, 2.6, 1.2, 1.8, -10, "4C9E3C" }, { -7.4, 1.6, 2.4, 1.5, 0.5, 1.2, 12, "5FB548" }, { 7, 1.4, 1.8, 1.8, 0.5, 1.4, -14, "6CC453" },
	}
	for i, k in KUSY do
		local dil = Scenka.kvadr(pohled, "Rubble", k[1], k[2], k[3], k[4], k[5], k[6], hex(k[8]))
		dil.CFrame *= CFrame.Angles(0, math.rad(k[7]), if i % 3 == 0 then 0.12 else 0)
		ruina[i] = dil
	end
	prst(postavArenu.t, stavetArenu)

	local vybrany = 0
	local karty: { Karta } = {}
	local otisk = ""
	local ja: Scenka.Herec? = nil
	local on: Scenka.Herec? = nil
	local klicMuj, klicJeho = "", ""
	local prisel, prisla = 0, 0
	local kreslit: () -> ()

	local function zivly(prvni: Frame, druhyZnak: Frame, elementy: { string })
		Obrazky.nastav(prvni, elementy[1])
		druhyZnak.Visible = elementy[2] ~= nil
		if elementy[2] then
			Obrazky.nastav(druhyZnak, elementy[2])
		end
	end

	local function postavMeho(id: number, druh: string, faze: number)
		local klic = `{id}:{druh}:{faze}`
		if klic == klicMuj then
			return
		end
		klicMuj = klic
		prisla = os.clock()
		if ja then
			ja.model:Destroy()
			ja = nil
		end
		if druh ~= "" then
			ja = Scenka.tvor(pohled, druh, faze, 2.7 + faze * 0.3)
		end
	end

	function kreslit()
		local s = dejStav()
		if not okno.jeOtevrene() or not s then
			return
		end
		local stoji = s.arena ~= nil
		bezAreny.Visible = not stoji
		pas.Visible = stoji
		nahore.Visible = stoji
		bojovat.t.Visible = stoji
		moje_.Visible, jeho_.Visible = stoji, stoji
		for _, dil in ruina do
			dil.Transparency = if stoji then 1 else 0
		end
		etapaText.Visible = s.arena ~= nil
		pribeh.Visible = s.arena ~= nil
		proti.Visible = stoji and #s.tvorove > 0
		if s.arena == nil then
			-- Arena se nekupuje: hrac ji objevi jako ruinu. Tlacitko do Build ma jen stary profil se stavbou v zasobe.
			titulAreny.Text = if s.arenaZdarma then Texty.arenaChybi(0) else Texty.ARENA_RUINA
			popisAreny.Text = if s.arenaZdarma then Texty.ARENA_POPIS else Texty.ARENA_RUINA_POPIS
			postavArenu.t.Visible = s.arenaZdarma == true
			local sirka = if s.arenaZdarma then 370 else 600
			titulAreny.Size, popisAreny.Size = UDim2.fromOffset(sirka, 32), UDim2.fromOffset(sirka, 48)
			if on then
				Scenka.prechod(arena, OBLOHA, OBZOR)
				on.model:Destroy()
				on = nil
				klicJeho = ""
			end
			local hledac = s.tvorove[1]
			for _, tvor in s.tvorove do
				if tvor.level > hledac.level then
					hledac = tvor
				end
			end
			postavMeho(if hledac then hledac.id else 0, if hledac then hledac.druh else "", if hledac then Druhy.faze(hledac.level) else 1)
			return
		end
		local patro = math.min(s.patro + 1, Boj.POCET_PATER)
		local korun = s.kral or 0
		local koruna = Boj.koruna(s.patro, korun)
		local odveta = if koruna > 0 and korun < Boj.KORUN then Boj.odveta(koruna) else nil
		local souper = Boj.souper(patro, if koruna > 0 then koruna else nil)
		local druhSoupere = Druhy.najit(souper.druh)
		local etapa = Boj.etapa(patro)
		etapaText.Text = if koruna == 0 then Boj.nazev(patro)
			elseif odveta then Texty.odvetaNazev(etapa.jmeno or "", koruna, Boj.KORUN)
			else Texty.odvetaHotovoNazev(etapa.jmeno or "", Boj.KORUN)
		pribeh.Text = if koruna == 0 then etapa.uvod
			elseif odveta then Texty.odvetaUvod(koruna, odveta.zlato, odveta.gemy)
			else Texty.ODVETA_HOTOVO
		ukazCestu(s.patro, korun)
		if druhSoupere then
			jehoJmeno.Text = Texty.level(etapa.jmeno or druhSoupere.jmeno, souper.level)
			jehoJmeno.TextColor3 = if etapa.strazce then Styl.ZLATA else Styl.KREM
			strazceNalepka.Visible = etapa.strazce
			jehoZivoty.Text = Styl.sCarkami(souper.maxZivoty)
			jehoSila.Text = Styl.sCarkami(souper.sila)
			zivly(jehoZivel1, jehoZivel2, druhSoupere.elementy)
			local klic = `{souper.druh}:{patro}`
			if klic ~= klicJeho then
				klicJeho = klic
				vybrany = 0 -- novy souper: nabidne se mazlicek s nejlepsi sanci
				prisel = os.clock()
				-- Obloha i jmenovka maji nadech soupere
				local prvni, druha = barvyDruhu(druhSoupere)
				Scenka.prechod(arena, OBLOHA:Lerp(prvni, 0.5), OBZOR:Lerp(druha, 0.18))
				Scenka.prechod(jeho_, Styl.KARTA:Lerp(prvni, 0.75), Styl.VNITREK:Lerp(druha, 0.3))
				if on then
					on.model:Destroy()
				end
				on = Scenka.tvor(pohled, souper.druh, if etapa.strazce then 3 else Druhy.faze(souper.level), if etapa.strazce then 4 else 3.2)
			end
		end

		-- Kdo ma nejlepsi sanci, stoji prvni
		type Radek = { id: number, druh: Druhy.Druh, level: number, bojovnik: Boj.Bojovnik, pomer: number, sance: number }
		local rada: { Radek } = {}
		for _, tvor in s.tvorove do
			local druh = Druhy.najit(tvor.druh)
			if druh and druhSoupere then
				local b = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink)
				local muj = Boj.nasobekElementu(druh.elementy, druhSoupere.elementy)
				local jeho = Boj.nasobekElementu(druhSoupere.elementy, druh.elementy)
				table.insert(rada, { id = tvor.id, druh = druh, level = tvor.level, bojovnik = b, pomer = muj / jeho, sance = b.sila * math.max(muj, 1) * b.maxZivoty / jeho })
			end
		end
		table.sort(rada, function(a: Radek, b: Radek): boolean
			return if a.sance ~= b.sance then a.sance > b.sance else a.id < b.id
		end)
		zadny.Visible = #rada == 0
		local moje: Radek? = nil
		local casti = { souper.druh }
		for _, r in rada do
			if r.id == vybrany then
				moje = r
			end
			table.insert(casti, `{r.id}.{r.level}`)
		end
		if not moje then
			moje = rada[1]
			vybrany = if moje then moje.id else 0
		end
		local novy = table.concat(casti, "|")
		if novy ~= otisk then
			otisk = novy
			for _, k in karty do
				k.b:Destroy()
			end
			table.clear(karty)
			for i, r in rada do
				local b = Instance.new("TextButton")
				b.Name = "Fighter" .. i
				b.AnchorPoint = Vector2.new(0.5, 0.5)
				b.Position = UDim2.fromOffset(6 + (i - 1) * 102 + 47, 49)
				b.Size = UDim2.fromOffset(94, 88)
				b.BorderSizePixel = 0
				b.Text = ""
				b.AutoButtonColor = false
				b.Parent = seznam
				Styl.zaoblit(b, 12)
				local obtah = Styl.obtah(b, Styl.INK, 2)
				Obrazky.portret(Obrazky.misto(b, UDim2.fromOffset(47, 34), 66), r.druh.id, false, Druhy.faze(r.level))
				local uroven = Styl.ram(b, "Level", 3, 3, 27, 21, Styl.INK, 7)
				uroven.ZIndex = 4
				local cislo = Styl.text(uroven, "Text", 0, 1, 27, 19, 15)
				cislo.ZIndex = 5
				cislo.Text = tostring(r.level)
				local pruh = Styl.ram(b, "EdgePlate", 5, 64, 84, 20, if r.pomer > 1 then Styl.ZELENA elseif r.pomer < 1 then Styl.CERVENA else Styl.MODRA, 7)
				pruh.ZIndex = 4
				Styl.obtah(pruh, Styl.INK, 1.5)
				local sance = Styl.text(pruh, "Edge", 2, 0, 80, 20, 16)
				Styl.obrys(sance, 1.5)
				if i == 1 and #rada > 1 then
					Styl.nalepka(b, 34, -1, 62, 17).Text = Texty.BOJ_NEJLEPSI
				end
				sance.Text = if r.pomer > 1 then Texty.BOJ_VYHODA elseif r.pomer < 1 then Texty.BOJ_NEVYHODA else Texty.BOJ_NASTEJNO
				local id = r.id
				prst(b, function()
					if vybrany ~= id then
						vybrany = id
						Styl.poskocit(b, 1.12)
						kreslit()
					end
				end)
				table.insert(karty, { b = b, obtah = obtah, druh = r.druh, tvor = id })
			end
			seznam.CanvasSize = UDim2.fromOffset(12 + #rada * 102, 0)
		end
		for _, k in karty do
			local vybrana = k.tvor == vybrany
			local prvni, druha = barvyDruhu(k.druh)
			Scenka.prechod(k.b, if vybrana then prvni:Lerp(BILA, 0.15) else Styl.KARTA:Lerp(prvni, 0.65), Styl.VNITREK:Lerp(druha, if vybrana then 0.55 else 0.25))
			k.obtah.Color = if vybrana then Styl.ZLATA else Styl.INK
			k.obtah.Thickness = if vybrana then 3 else 2
		end

		-- Dokud na arene pracuje stavbar, server souboj nezacne
		local hotova = Stavenist.slouzi(s.arena :: any)
		bojovat.napis.Text = if hotova then Texty.BOJOVAT else Texty.STAVENISTE.stavi
		Styl.zapnout(bojovat, moje ~= nil and hotova, Styl.ZELENA)
		moje_.Visible = moje ~= nil
		if moje then
			mojeJmeno.Text = Texty.level(moje.druh.jmeno, moje.level)
			mojeZivoty.Text = Styl.sCarkami(moje.bojovnik.maxZivoty)
			mojeSila.Text = Styl.sCarkami(moje.bojovnik.sila)
			zivly(mujZivel1, mujZivel2, moje.druh.elementy)
			local prvni, druha = barvyDruhu(moje.druh)
			Scenka.prechod(moje_, Styl.KARTA:Lerp(prvni, 0.75), Styl.VNITREK:Lerp(druha, 0.3))
			local faze = Druhy.faze(moje.level)
			postavMeho(moje.id, moje.druh.id, faze)
		else
			postavMeho(0, "", 1)
		end
	end

	prst(bojovat.t, function()
		local s = dejStav()
		if vybrany ~= 0 and s and Stavenist.slouzi(s.arena :: any) then
			bojuje = vybrany
			Sit.zprava("SoubojStart"):FireServer(vybrany)
		end
	end, 1)

	okno.poZmene(function(otevrene: boolean)
		if otevrene then
			prisel = os.clock() + 0.15
			prisla = os.clock()
			kreslit()
		end
	end)

	-- Oba na sebe stridave rvou, druhy se pritom prikrci
	local function postavit(h: Scenka.Herec, strana: number, od: number, t: number, rve: number, krci: number)
		local u = Scenka.pruzne((t - od) / 0.5)
		local poza = if t - od < 0.5 then Pohyb.nalada("radost", t)
			elseif rve >= 0 and rve < 0.85 then Pohyb.nalada("rev", rve)
			elseif krci >= 0.1 and krci < 0.75 then Pohyb.nalada("bolest", krci)
			else Pohyb.nalada("klid", t + strana)
		local vypad = if rve >= 0 and rve < 0.85 then math.sin(rve / 0.85 * math.pi) * 0.9 else 0
		local couvne = if krci >= 0.1 and krci < 0.75 then math.sin((krci - 0.1) / 0.65 * math.pi) * 0.5 else 0
		local x = 5.9 + (1 - u) * 9 - vypad + couvne
		local skok = math.sin(math.clamp((t - od) / 0.5, 0, 1) * math.pi) * 1.2
		Scenka.hrej(h, CFrame.new(strana * x, 0.1 + skok, 0) * CFrame.Angles(0, strana * 0.85, 0), poza)
	end
	RunService.RenderStepped:Connect(function()
		if not okno.jeOtevrene() then
			return
		end
		local t = os.clock()
		if bezAreny.Visible then
			-- Prochazi ruinu od kraje ke kraji, na koncich se rozhledne a zaraduje
			znakAreny.Rotation = math.sin(t * 1.6) * 5
			if ja then
				local c = t % 9
				local tam = c < 4.5
				local u = math.clamp((c % 4.5) / 3, 0, 1)
				local x = if tam then 4 - 8 * u else -4 + 8 * u
				local jde = u < 1
				local krok = if jde then math.abs(math.sin(t * 9)) * 0.28 else 0
				local otoc = if jde then (if tam then 1.25 else -1.25) else math.sin(t * 2) * 0.5
				Scenka.hrej(ja, CFrame.new(x, krok, -0.5) * CFrame.Angles(0, otoc, 0), Pohyb.nalada(if jde then "klid" else "radost", t))
			end
			return
		end
		local c = t % 7
		if ja then
			postavit(ja, 1, prisla, t, c - 1.5, c - 4.8)
		end
		if on then
			postavit(on, -1, prisel, t, c - 4.8, c - 1.5)
		end
		for i, v in vlajky do
			v.CFrame = CFrame.new(v.Position.X, 3.2, 9.7) * CFrame.Angles(math.sin(t * 2 + i) * 0.12, 0, math.sin(t * 1.5 + i * 2) * 0.05)
		end
		bojovat.t.Rotation = if t % 3 < 0.4 and bojovat.t.Active then math.sin(t % 3 * 45) * 2.2 else 0
	end)
	return kreslit
end

return OknoBoj
