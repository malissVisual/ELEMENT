--!strict
-- Okno My Pets (napad autora N5d, 20. 12.: "svoje mazlicky udelat vlastni menu a v tom collection book
-- nekde v rohu"; od 25. 12. podle docs/Nas styl UI). Vlevo velky mazlicek, jeho rust, tri cisla a jedna hlavni
-- akce: Feed (client/OknoKrmeni), na nejvyssi urovni Take along. Lupa natoci kameru k mazlickovi, ukaze nad nim
-- sipku a zblizka otevre panel jeho vybehu. Vpravo filtr zivlu, razeni a mrizka karet (dily jsou ve client/Scenka).
-- Okno je samostatne (client/Okna), otevira ho dlazdice Pets v Hud. Tlacitko Collection ukaze ve stejnem okne
-- sbirku druhu (Controllers/Kniha); novy objev ma na nem odznak a Hud ho podle Mazlicci.novinka() ukaze i dole.
-- Vykon: karet je jen tolik, kolik je videt (16), a kresli se jen pri otevrenem okne.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local PravidlaPartaka = require(ReplicatedStorage.Shared.Partak)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Obrazky = require(script.Parent.Parent.Obrazky)
local Okna = require(script.Parent.Parent.Okna)
local OknoKrmeni = require(script.Parent.Parent.OknoKrmeni)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local PraniMazlicka = require(script.Parent.Parent.PraniMazlicka)
local Scenka = require(script.Parent.Parent.Scenka)
local Styl = require(script.Parent.Parent.Styl)
local Kniha = require(script.Parent.Kniha)
local Partak = require(script.Parent.Partak)
local VybehPanel = require(script.Parent.VybehPanel)

local Mazlicci = {}

type Stav = Kniha.Stav
type Tvor = { id: number, druh: string, level: number, xp: number, domov: number, trenink: Trenink.Stupne? }
export type Sluzby = {
	otevrit: (jmeno: string) -> (), -- otevre jine okno ("Krizeni" = Breed, "Hrad" = hnizda)
	vejceVChovne: () -> boolean,
}

local hrac = Players.LocalPlayer

local NOVINKA_TRVA = 20 -- jak dlouho po objevu sviti odznak na dlazdici (sekundy)
local SIPKA_TRVA = 5

local stav: Stav? = nil
local znam: { [string]: boolean }? = nil -- druhy objevene v minulem stavu
local poZmeneStavu: (() -> ())? = nil
local sluzby: Sluzby = {
	otevrit = function(_jmeno: string) end,
	vejceVChovne = function(): boolean
		return false
	end,
}

local nove: { [string]: boolean } = {} -- druhy objevene od posledniho otevreni knihy
local novinkaDo = 0

-- Sviti jeste novy objev? (odznak na dlazdici Pets)
function Mazlicci.novinka(): boolean
	return os.clock() < novinkaDo and next(nove) ~= nil
end

local function modelTvora(tvor: Tvor): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local slozka = obsah and obsah:FindFirstChild("Habitat_" .. tvor.domov)
	local model = slozka and slozka:FindFirstChild("Tvor_" .. tvor.id)
	return if model and model:IsA("Model") then model else nil
end

-- Sipka se jmenem nad mazlickem: par sekund ukazuje, kde je (i pres pul ostrova)
local sipka: Part? = nil
local sipkaPoradi = 0
local function ukazatSipku(model: Model, jmeno: string)
	local stara = sipka
	if stara then
		stara:Destroy()
	end
	sipkaPoradi += 1
	local poradi = sipkaPoradi
	local dil = Instance.new("Part")
	dil.Name = "PetFinder"
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.Transparency = 1
	dil.Size = Vector3.one
	local gui = Instance.new("BillboardGui")
	gui.Name = "Arrow"
	gui.Size = UDim2.fromOffset(160, 48)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1, 0)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.MaxDistance = 700
	gui.Adornee = dil
	local cedulka = Styl.ram(gui, "Chip", 14, 2, 132, 32, Styl.PANEL, Styl.ROH)
	Styl.podlozka(cedulka)
	Styl.text(cedulka, "Name", 8, 0, 116, 32, 19).Text = jmeno
	gui.Parent = dil
	dil.Parent = workspace
	sipka = dil
	local od = os.clock()
	local spojeni: RBXScriptConnection
	spojeni = RunService.Heartbeat:Connect(function()
		local t = os.clock() - od
		if sipkaPoradi ~= poradi or t > SIPKA_TRVA or not model.Parent then
			spojeni:Disconnect()
			if sipka == dil then
				sipka = nil
			end
			dil:Destroy()
			return
		end
		local vyska = model:GetExtentsSize().Y
		dil.Position = model:GetPivot().Position + Vector3.new(0, vyska + 1.2 + math.abs(math.sin(t * 5)) * 0.8, 0)
	end)
end

-- Natoci volnou kameru od postavy smerem k mazlickovi (vzdalenost kamery zustane)
local function natocitKameru(kde: Vector3)
	local kamera = workspace.CurrentCamera
	if not kamera or kamera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local ohnisko = kamera.Focus.Position
	local smer = Vector3.new(kde.X - ohnisko.X, 0, kde.Z - ohnisko.Z)
	if smer.Magnitude < 1 then
		return
	end
	local dalka = math.clamp((kamera.CFrame.Position - ohnisko).Magnitude, 8, 60)
	local pohled = (smer.Unit + Vector3.new(0, -0.38, 0)).Unit
	-- Na dotykovem zarizeni se vychozi kamera (Follow) do pul sekundy vraci za zada postavy. Postava se proto
	-- otoci k mazlickovi taky, kamera pak za ni zustane stat.
	local postava = Players.LocalPlayer.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if koren and koren:IsA("BasePart") and clovek and clovek.SeatPart == nil and clovek.MoveDirection.Magnitude < 0.1 then
		koren.CFrame = CFrame.lookAt(koren.Position, koren.Position + smer.Unit)
	end
	kamera.CFrame = CFrame.lookAt(ohnisko - pohled * dalka, ohnisko)
end

-- Ukaze mazlicka kamerou. Na PC staci kameru natocit. Dotykova kamera si drzi vlastni smer a do pul
-- sekundy se vrati (overeno na simulovanem iPhonu 16): kdyz mazlicek po chvili na obrazovce neni,
-- kamera ho na SLEDOVANI sekund sleduje misto postavy. Krok hrace nebo konec doby ji vrati.
local SLEDOVANI = 3.5
local sledovaniPoradi = 0
local function ukazatKamerou(model: Model)
	natocitKameru(model:GetPivot().Position)
	sledovaniPoradi += 1
	local poradi = sledovaniPoradi
	task.delay(0.35, function()
		local kamera = workspace.CurrentCamera
		if poradi ~= sledovaniPoradi or not kamera or kamera.CameraType ~= Enum.CameraType.Custom or not model:IsDescendantOf(workspace) then
			return
		end
		local bod = kamera:WorldToViewportPoint(model:GetPivot().Position)
		local okno = kamera.ViewportSize
		if bod.Z > 0 and bod.X > okno.X * 0.1 and bod.X < okno.X * 0.9 and bod.Y > okno.Y * 0.1 and bod.Y < okno.Y * 0.9 then
			return -- natoceni drzi, mazlicek je videt
		end
		local postava = Players.LocalPlayer.Character
		local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
		local cil = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
		if not clovek or not cil or kamera.CameraSubject ~= clovek then
			return
		end
		kamera.CameraSubject = cil
		local od = os.clock()
		while os.clock() - od < SLEDOVANI and poradi == sledovaniPoradi and cil:IsDescendantOf(workspace)
			and kamera.CameraSubject == cil and kamera.CameraType == Enum.CameraType.Custom and clovek.MoveDirection.Magnitude < 0.1 do
			task.wait(0.1)
		end
		-- Jina scena si mezitim mohla vzit kameru po svem: vraci se jen predmet, ktery nastavila tahle funkce
		if kamera.CameraSubject == cil or kamera.CameraSubject == nil then
			local ted = Players.LocalPlayer.Character
			kamera.CameraSubject = (ted and ted:FindFirstChildOfClass("Humanoid")) or clovek
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- Okno. Rozmery jsou v bodech navrhu 760 x 400:
--   hlavicka y -16 az 24     jidlo 276 az 380, Collection 392 az 552, Breed 560 az 696, krizek
--   vlevo x 8 az 296         jeviste 36 az 250, uroven 262, pruh rustu 286, cisla 304, tlacitka 336 az 392
--   vpravo x 308 az 752      filtry a razeni 36 az 68, karty 76 az 392 (tri rady po ctyrech)
---------------------------------------------------------------------------------------------------

local SLOUPCU = Scenka.SLOUPCU
local KARET = 16 -- nejvys ctyri rady po ctyrech, z toho dve jen kusem

type Karta = {
	k: Scenka.Karta,
	prani: Frame, -- obrazek prani
	praniZnak: Frame,
	sHracem: Frame, -- odznak With you
	tvor: number, -- id mazlicka na karte (0 = zadny)
	kde: number, -- poradi v mrizce, na ktere karta stoji
	podpis: string,
}

local function zlatychZaMinutu(tvor: Tvor): number
	local druh = Druhy.najit(tvor.druh)
	return if druh then Druhy.prijem(druh, tvor.level, tvor.trenink) else 0
end

local RAZENI: { (Tvor) -> number } = {
	zlatychZaMinutu,
	function(tvor: Tvor): number
		return tvor.level + math.clamp(tvor.xp / Druhy.xpNaDalsi(tvor.level), 0, 0.99)
	end,
	function(tvor: Tvor): number
		return Krizeni.stupen(tvor.druh) * 1000 + tvor.level
	end,
}

-- Rust od vylihnuti po nejvyssi podobu ma tri useky (do Junior, Adult a Max). Vraci 0 az 3.
local USEKU = #Config.TVOROVE.FAZE - 1
local function rust(tvor: Tvor): number
	return math.clamp(Druhy.faze(tvor.level) - 1 + (if Druhy.dalsiFaze(tvor.level) then Druhy.postupFaze(tvor.level, tvor.xp) else 0), 0, USEKU)
end

-- Kolik XP mazlicek dostal mezi dvema stavy (davka mohla prejit pres nekolik urovni)
local function ziskXp(odLevelu: number, odXp: number, tvor: Tvor): number
	if tvor.level < odLevelu or (tvor.level == odLevelu and tvor.xp <= odXp) then
		return 0
	end
	local zisk = tvor.xp - odXp
	for level = odLevelu, tvor.level - 1 do
		zisk += Druhy.xpNaDalsi(level)
	end
	return zisk
end

-- Pruh dole na jevisti. Bezne rika, co mazlicek da hraci, kdyz s nim jde (mec, srdce, schopnost); kdyz si
-- zrovna neco preje, je v nem misto toho prani. Vraci funkci na prekresleni.
local function pruhJeviste(jeviste: GuiObject): (tvor: Tvor?, jde: boolean) -> ()
	local pas = Styl.ram(jeviste, "Strip", 8, jeviste.Size.Y.Offset - 38, 272, 30, Styl.DRAHA, 8)
	pas.BackgroundTransparency = 0.15
	pas.ZIndex = 3
	pas.Visible = false
	Styl.nastred(pas)
	-- Pevna mista a Styl.text: volna rada se na telefonu (vetsi pismo) do stitku nevesla
	local bonus = Styl.ram(pas, "Buddy", 0, 0, 272, 30)
	local nadpis = Styl.text(bonus, "Title", 10, 4, 62, 22, 15, Styl.TLUMENA, Enum.TextXAlignment.Left)
	local function dilek(jmeno: string, klic: string, x: number): (Frame, TextLabel)
		local d = Styl.ram(bonus, jmeno, x, 0, 44, 30)
		Obrazky.ikona(d, klic, UDim2.fromOffset(9, 15), 18)
		return d, Styl.text(d, "Value", 22, 4, 22, 22, 15, nil, Enum.TextXAlignment.Left)
	end
	local mecDilek, mec = dilek("Sword", "Souboj", 80)
	local srdceDilek, srdce = dilek("Hearts", "Krizeni", 126)
	local umi = Styl.text(bonus, "Skill", 172, 4, 90, 22, 15, nil, Enum.TextXAlignment.Right)
	local prosba = Styl.ram(pas, "Wish", 0, 0, 272, 30)
	Styl.rada(prosba, 6)
	local znak = Styl.znak(prosba, "Krizeni", 22, 1)
	local text = Styl.volnyText(prosba, "Caption", 30, 16, nil, 2)
	local minule = "" -- co pruh rikal naposledy: zmena poskoci
	return function(tvor: Tvor?, jde: boolean)
		local prani = if tvor then PraniMazlicka.ceho(tvor.id) else nil
		pas.Visible = tvor ~= nil and (prani ~= nil or Config.PROTOTYP.PARTAK == true)
		if not tvor then
			minule = ""
			return
		end
		bonus.Visible, prosba.Visible = prani == nil, prani ~= nil
		if prani then
			Obrazky.nastav(znak, PraniMazlicka.IKONY[prani])
			text.Text = Texty.PRANI[prani]
		else
			local s = PravidlaPartaka.staty(tvor.druh, tvor.level, tvor.trenink)
			nadpis.Text = if jde then Texty.PETS_SEBOU.jde else Texty.PETS_SEBOU.kdyby
			mec.Text = `+{s.mec}`
			srdce.Text = `+{s.srdce}`
			srdceDilek.Visible = s.srdce > 0 -- mlade srdce navic nedava
			mecDilek.Position = UDim2.fromOffset(if s.srdce > 0 then 80 else 103, 0)
			umi.Text = PravidlaPartaka.schopnost(tvor.druh)
		end
		local ted = `{tvor.id}:{prani or ""}:{jde}`
		if ted ~= minule and (prani or jde) then
			Styl.poskocit(pas, 0.85)
		end
		minule = ted
	end
end

local function postavit()
	local okno = Okna.nove("Sbirka", "MyPets", "Sbirka", Texty.MOJI_MAZLICCI, 190)
	local prst = okno.prst
	local hlavni = Styl.ram(okno.panel, "Main", 0, 0, 760, 400)
	local knihaStrana = Styl.ram(okno.panel, "Book", 0, 0, 760, 400)
	knihaStrana.Visible = false

	local vybrany = 0 -- id mazlicka na jevisti
	local filtr: string? = nil -- zivel
	local razeni = 1
	local poradi: { number } = {} -- id mazlicku tak, jak jsou v mrizce
	local minule: { id: number, level: number, xp: number }? = nil
	local predstaveniOd, skokOd = 0, 0
	local kniha: Kniha.Ovladani

	-- Hlavicka
	local jidlo = Styl.cip(hlavni, "Food", 276, -12, 104, 32, Styl.VNITREK, "bobule", 17)
	local sbirka = Styl.tlacitko(hlavni, "BookButton", 392, -16, 160, 40, Styl.MODRA, 19)
	local krizit = Styl.tlacitko(hlavni, "Breed", 560, -16, 136, 40, Styl.MODRA, 19)
	sbirka.napis.Text = Texty.KNIHA
	krizit.napis.Text = Texty.PETS_KRIZIT
	local function odznak(b: Styl.Tlacitko, popis: string, w: number): Frame
		local f = Styl.ram(b.obsah, "Badge", 0, 0, w, 22, Styl.CERVENA, if w == 22 then 11 else 7)
		f.LayoutOrder = 3 -- v rade za napisem, uvnitr tlacitka
		Scenka.napis(f, "Text", 0, 0, w, 22, 15).Text = popis
		f.Visible = false
		return f
	end
	local novyStitek = odznak(sbirka, Texty.KNIHA_NOVY, 44)
	local vejceStitek = odznak(krizit, "!", 22)
	prst(krizit.t, function()
		sluzby.otevrit("Krizeni")
	end, -1)

	-- Jeviste: velky mazlicek, vpravo nahore lupa (kde je), dole pruh
	local jeviste = Styl.ram(hlavni, "Stage", 8, 36, 288, 214, Styl.KARTA)
	local scena = Scenka.jeviste(jeviste, 170)
	scena.prazdne()
	local najit = Styl.tlacitko(jeviste, "Find", 240, 8, 40, 40, Styl.MODRA, 16, "Najit", 24)
	najit.t.ZIndex = 4
	najit.t.Visible = false
	local pruh = pruhJeviste(jeviste)

	local detail = Styl.ram(hlavni, "Detail", 8, 262, 288, 130)
	detail.Visible = false
	local rustText = Scenka.napis(detail, "Level", 0, 0, 130, 20, 16, nil, Enum.TextXAlignment.Left)
	local chybiText = Scenka.napis(detail, "NextLevel", 130, 0, 158, 20, 16, Styl.TLUMENA, Enum.TextXAlignment.Right)
	local usekW = (288 - (USEKU - 1) * 4) / USEKU
	local useky: { Frame } = {}
	for i = 1, USEKU do
		local draha = Styl.ram(detail, "Growth" .. i, (i - 1) * (usekW + 4), 24, usekW, 8, Styl.DRAHA, 4)
		useky[i] = Styl.ram(draha, "Fill", 0, 0, 0, 8, Styl.TYRKYS, 4)
	end
	local sila, zivoty, prijem = Scenka.cisla(detail, 0, 42)
	-- Feed je hlavni akce. Na nejvyssi urovni uz neni co krmit, hlavni je pak Take along pres celou sirku.
	local sPartakem = Config.PROTOTYP.PARTAK == true
	local krmit = Styl.tlacitko(detail, "Feed", 0, 74, if sPartakem then 156 else 288, 56, Styl.ZELENA, 26)
	krmit.napis.Text = Texty.KRMENI.otevrit
	local vzit = Styl.tlacitko(detail, "TakeAlong", 164, 74, 124, 56, Styl.MODRA, 19)
	local vzitHlavni = Styl.tlacitko(detail, "TakeAlongMain", 0, 74, 288, 56, Styl.ZELENA, 26)

	-- Bez mazlicka: jedna karta pres cele okno a jedina cesta dal, vylihnout vejce
	local prazdno = Styl.ram(hlavni, "Empty", 8, 36, 744, 288, Styl.KARTA, Styl.ROH)
	Obrazky.ikona(prazdno, "Hnizdo", UDim2.fromOffset(372, 112), 96)
	Styl.text(prazdno, "Text", 40, 176, 664, 30, 22).Text = Texty.PETS_ZADNY
	prazdno.Visible = false
	local lihnout = Styl.tlacitko(hlavni, "HatchFirst", 464, 336, 288, 56, Styl.ZELENA, 26)
	lihnout.napis.Text = Texty.PETS_VEJCE
	lihnout.t.Visible = false
	prst(lihnout.t, function()
		sluzby.otevrit("Hrad")
	end)

	local kreslit: () -> () = function() end

	local function najitTvora(id: number): Tvor?
		local s = stav
		if s then
			for _, tvor in s.tvorove do
				if tvor.id == id then
					return tvor
				end
			end
		end
		return nil
	end

	local function kreslitDetail()
		local s = stav
		local tvor = najitTvora(vybrany)
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		local jde = tvor ~= nil and Partak.zvoleny() == tvor.id
		detail.Visible = druh ~= nil
		najit.t.Visible = tvor ~= nil and modelTvora(tvor) ~= nil -- partak ve vybehu neni
		pruh(if druh then tvor else nil, jde)
		if not s or not tvor or not druh then
			scena.prazdne()
			minule = nil
			return
		end
		local faze = Druhy.faze(tvor.level)
		scena.ukaz(druh, faze)
		local naMaximu = tvor.level >= Config.TVOROVE.MAX_LEVEL
		local maloJidla = not naMaximu and s.jidlo < Druhy.davka(tvor.level, tvor.xp)
		rustText.Text = if naMaximu then Texty.panelUroven(tvor.level) else Texty.petsFaze(Texty.FAZE[faze], tvor.level)
		chybiText.Text = PraniMazlicka.doUrovne(tvor.level, tvor.xp, s.jidlo)
		chybiText.TextColor3 = if maloJidla then Styl.CHYBI else Styl.TLUMENA
		local m = minule
		local zisk = if m and m.id == tvor.id then ziskXp(m.level, m.xp, tvor) else 0
		local kolik = rust(tvor)
		for i, plno in useky do
			local cil = UDim2.fromOffset(usekW * math.clamp(kolik - i + 1, 0, 1), 8)
			if zisk > 0 then
				TweenService:Create(plno, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = cil }):Play()
			elseif not m or m.id ~= tvor.id or m.level ~= tvor.level or m.xp ~= tvor.xp then
				plno.Size = cil
			end
		end
		if zisk > 0 then
			Styl.vyletet(detail, math.clamp(288 * kolik / USEKU, 40, 248), 14, Texty.petsZiskXp(zisk), Styl.TYRKYS)
			skokOd = os.clock()
		end
		minule = { id = tvor.id, level = tvor.level, xp = tvor.xp }
		local bojovnik = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink)
		sila.Text = Styl.sCarkami(bojovnik.sila)
		zivoty.Text = Styl.sCarkami(bojovnik.maxZivoty)
		prijem.Text = Texty.petsZaMinutu(Styl.sCarkami(zlatychZaMinutu(tvor)))
		-- Bez jidla jde okno krmeni otevrit taky (ukaze cestu na farmu), ale zelene neni
		krmit.t.Visible = not naMaximu
		krmit.t.BackgroundColor3 = if maloJidla then Styl.MODRA else Styl.ZELENA
		vzit.t.Visible = sPartakem and not naMaximu
		vzitHlavni.t.Visible = sPartakem and naMaximu
		vzit.napis.Text = if jde then Texty.PETS_DOMU else Texty.PETS_VZIT
		vzitHlavni.napis.Text = vzit.napis.Text
		vzitHlavni.t.BackgroundColor3 = if jde then Styl.MODRA else Styl.ZELENA
	end

	prst(krmit.t, function()
		if najitTvora(vybrany) then
			OknoKrmeni.otevrit(vybrany, function()
				Okna.otevrit("Sbirka") -- vybrany mazlicek zustal
			end)
		end
	end)
	local function vzitNeboPoslat()
		local tvor = najitTvora(vybrany)
		if tvor then
			Partak.zvolit(if Partak.zvoleny() == tvor.id then 0 else tvor.id)
		end
	end
	prst(vzit.t, vzitNeboPoslat)
	prst(vzitHlavni.t, vzitNeboPoslat)
	for _, atribut in { "PartakId", "Prani" } do
		hrac:GetAttributeChangedSignal(atribut):Connect(function()
			if okno.jeOtevrene() then
				kreslit() -- i odznak na karte
			end
		end)
	end
	prst(najit.t, function()
		local tvor = najitTvora(vybrany)
		local model = if tvor then modelTvora(tvor) else nil
		if not tvor or not model then
			return
		end
		okno.zavrit()
		local druh = Druhy.najit(tvor.druh)
		local kde = model:GetPivot().Position
		ukazatKamerou(model)
		ukazatSipku(model, if druh then druh.jmeno else "")
		local postava = hrac.Character
		if postava and (postava:GetPivot().Position - kde).Magnitude < 45 then
			VybehPanel.otevrit(tvor.domov)
		end
	end)

	-- Mrizka
	local seznam = Scenka.mrizka(hlavni, "Pets")
	-- Znacka na zacatku platna: podle ni pozname, kam az hrac seznam posunul (v bodech navrhu)
	local zacatek = Styl.ram(seznam, "Top", 0, 0, 1, 1)

	local karty: { Karta } = {}
	local function novaKarta(cislo: number): Karta
		local zaklad = Scenka.karta(seznam, "Card" .. cislo)
		local prani = Styl.ram(zaklad.b, "Wish", 76, 29, 24, 24, Styl.DRAHA, 6)
		prani.ZIndex = 4
		prani.Visible = false
		local praniZnak = Obrazky.misto(prani, UDim2.fromScale(0.5, 0.5), 18)
		local sHracem = Styl.ram(zaklad.b, "WithYou", 5, 55, 76, 20, Styl.DRAHA, 6)
		sHracem.ZIndex = 4
		sHracem.Visible = false
		Scenka.napis(sHracem, "Text", 0, 0, 76, 20, 15).Text = Texty.PETS_SEBOU.jde
		local k: Karta = { k = zaklad, prani = prani, praniZnak = praniZnak, sHracem = sHracem, tvor = 0, kde = 0, podpis = "" }
		prst(zaklad.b, function()
			if k.tvor ~= 0 and k.tvor ~= vybrany then
				vybrany = k.tvor
				predstaveniOd, skokOd = os.clock(), os.clock()
				kreslit()
			end
		end)
		return k
	end
	local vejce = Instance.new("TextButton")
	vejce.Name = "HatchEgg"
	vejce.AnchorPoint = Vector2.new(0.5, 0.5)
	vejce.Position = Scenka.mistoKarty(1)
	vejce.Size = UDim2.fromOffset(Scenka.KARTA_W, Scenka.KARTA_H)
	vejce.BackgroundColor3 = Styl.KARTA
	vejce.BorderSizePixel = 0
	vejce.Text = ""
	vejce.AutoButtonColor = false
	vejce.Parent = seznam
	Styl.zaoblit(vejce, Styl.ROH)
	Scenka.napis(vejce, "Plus", 0, 14, Scenka.KARTA_W, 36, 36, Styl.TLUMENA).Text = "+"
	Styl.text(vejce, "Caption", 4, 58, Scenka.KARTA_W - 8, 24, 15, Styl.TLUMENA).Text = Texty.PETS_VEJCE
	prst(vejce, function()
		sluzby.otevrit("Hrad")
	end)

	local function vyplnit(k: Karta, kde: number, tvor: Tvor)
		if k.kde ~= kde then
			k.kde = kde
			k.k.b.Position = Scenka.mistoKarty(kde)
		end
		k.k.b.Visible = true
		local vybrana = tvor.id == vybrany
		local prani = PraniMazlicka.ceho(tvor.id)
		local jde = Partak.zvoleny() == tvor.id
		local podpis = `{tvor.id}:{tvor.druh}:{tvor.level}:{vybrana}:{prani or ""}:{jde}`
		if k.podpis == podpis then
			return
		end
		k.podpis = podpis
		k.tvor = tvor.id
		local druh = Druhy.najit(tvor.druh)
		if not druh then
			return
		end
		Scenka.oblectKartu(k.k, druh)
		k.k.obtah.Color = if vybrana then Styl.VYBER else Styl.OKRAJ
		Obrazky.portretPozdeji(k.k.portret, druh.id, Druhy.faze(tvor.level))
		k.k.stitekText.Text = Texty.panelUroven(tvor.level)
		k.k.jmeno.Text = druh.jmeno
		k.sHracem.Visible = jde
		k.prani.Visible = prani ~= nil
		if prani then
			Obrazky.nastav(k.praniZnak, PraniMazlicka.IKONY[prani])
		end
	end

	local function kreslitMrizku()
		local n = #poradi
		vejce.Position = Scenka.mistoKarty(n + 1)
		seznam.CanvasSize = UDim2.fromOffset(0, Scenka.vyskaMrizky(n + 1))
		local m = math.max(okno.panel.AbsoluteSize.Y / 400, 0.01)
		local posun = math.max(0, (seznam.AbsolutePosition.Y - zacatek.AbsolutePosition.Y) / m)
		local prvni = math.clamp((posun - Scenka.OKRAJ) // Scenka.KROK_Y, 0, n // SLOUPCU) * SLOUPCU + 1
		local pouzite: { [number]: boolean } = {}
		for kde = prvni, math.min(n, prvni + KARET - 1) do
			local tvor = najitTvora(poradi[kde])
			if tvor then
				local slot = (kde - 1) % KARET + 1
				local k = karty[slot]
				if not k then
					k = novaKarta(slot)
					karty[slot] = k
				end
				pouzite[slot] = true
				vyplnit(k, kde, tvor)
			end
		end
		for slot, k in karty do
			if not pouzite[slot] then
				k.k.b.Visible = false
			end
		end
	end

	-- Mazlicky radi jen pri otevreni, zmene filtru, razeni nebo poctu. Pri krmeni tak karta neutece pod prstem.
	local function seradit()
		local s = stav
		local vyber: { Tvor } = {}
		if s then
			for _, tvor in s.tvorove do
				local druh = Druhy.najit(tvor.druh)
				if druh and (not filtr or table.find(druh.elementy, filtr :: any)) then
					table.insert(vyber, tvor)
				end
			end
		end
		local podle = RAZENI[razeni]
		table.sort(vyber, function(a: Tvor, b: Tvor): boolean
			local x, y = podle(a), podle(b)
			return if x == y then a.id < b.id else x > y
		end)
		table.clear(poradi)
		for i, tvor in vyber do
			poradi[i] = tvor.id
		end
		if not najitTvora(vybrany) then
			vybrany = poradi[1] or (if s and s.tvorove[1] then s.tvorove[1].id else 0)
		end
	end
	local pocet = -1

	local tlacitkaFiltru: { { b: Styl.Tlacitko, zivel: string? } } = {}
	local razeniB = Styl.tlacitko(hlavni, "Sort", 608, 36, 144, 32, Styl.MODRA, 16)
	razeniB.napis.Text = Texty.PETS_RAZENI[razeni]
	razeniB.t.ZIndex = 2 -- plocha pro prst saha kousek pres mrizku

	local function prekreslit()
		local s = stav
		if not s then
			return
		end
		if pocet ~= #s.tvorove then
			pocet = #s.tvorove
			seradit()
		end
		jidlo.Text = Styl.zasoba(s.jidlo)
		local je = #s.tvorove > 0
		prazdno.Visible, lihnout.t.Visible = not je, not je
		jeviste.Visible, seznam.Visible, razeniB.t.Visible = je, je, je
		razeniB.napis.Text = Texty.PETS_RAZENI[razeni]
		for _, f in tlacitkaFiltru do
			f.b.t.Visible = je
			f.b.t.BackgroundColor3 = if f.zivel == filtr then Styl.ZALOZKA else Styl.KARTA
		end
		kreslitDetail()
		kreslitMrizku()
	end
	kreslit = prekreslit

	-- Karty se objevi jedna po druhe
	local function predvest()
		for _, k in karty do
			if k.k.b.Visible then
				Styl.poskocit(k.k.b, 0.85, (k.kde - 1) % KARET * 0.02)
			end
		end
	end
	local function zmenitVyber()
		seznam.CanvasPosition = Vector2.zero
		seradit()
		prekreslit()
		predvest()
	end
	-- Filtry jsou stejne siroke; kdyby zivlu pribylo, zuzi se
	local filtrW = math.min(52, 300 // (#Stavby.ELEMENTY + 1) - 8)
	for i = 0, #Stavby.ELEMENTY do
		local zivel: string? = if i > 0 then Stavby.ELEMENTY[i] else nil
		local b = Styl.tlacitko(hlavni, "Filter" .. (zivel or "All"), 308 + i * (filtrW + 8), 36, filtrW, 32, Styl.KARTA, 16, zivel, 22)
		b.t.ZIndex = 2
		b.napis.Text = if zivel then "" else Texty.PETS_VSE
		table.insert(tlacitkaFiltru, { b = b, zivel = zivel })
		prst(b.t, function()
			filtr = zivel
			zmenitVyber()
		end)
	end
	prst(razeniB.t, function()
		razeni = razeni % #RAZENI + 1
		zmenitVyber()
	end)
	seznam:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
		if okno.jeOtevrene() and hlavni.Visible then
			kreslitMrizku()
		end
	end)

	-- Sbirka druhu zabere vnitrek okna i jeho nadpis
	local hlavicka = okno.panel:FindFirstChild("Header")
	local function prepnoutNaKnihu(ano: boolean)
		hlavni.Visible, knihaStrana.Visible = not ano, ano
		local znak = hlavicka and hlavicka:FindFirstChild("Art")
		local titul = hlavicka and hlavicka:FindFirstChild("Title")
		if znak and znak:IsA("Frame") then
			Obrazky.nastav(znak, if ano then "Kniha" else "Sbirka")
		end
		if titul and titul:IsA("TextLabel") then
			titul.Text = if ano then Texty.KNIHA else Texty.MOJI_MAZLICCI
		end
	end
	kniha = Kniha.postavit(knihaStrana, prst, function(): Stav?
		return stav
	end, function()
		prepnoutNaKnihu(false)
		prekreslit()
	end, nove)
	prst(sbirka.t, function()
		prepnoutNaKnihu(true)
		kniha.otevrit()
	end, -1)

	poZmeneStavu = function()
		if okno.jeOtevrene() then
			prekreslit()
			kniha.prekreslit()
		end
	end

	-- Mazlicek se hybe jen pri otevrenem okne
	local hybani: RBXScriptConnection? = nil
	okno.poZmene(function(otevrene: boolean)
		if hybani then
			hybani:Disconnect()
			hybani = nil
		end
		if not otevrene then
			prepnoutNaKnihu(false) -- okno se vzdy otevira na mazliccich
			return
		end
		predstaveniOd, skokOd, minule = os.clock(), os.clock(), nil
		seznam.CanvasPosition = Vector2.zero
		seradit()
		prekreslit()
		predvest()
		hybani = RunService.RenderStepped:Connect(function()
			if not hlavni.Visible then
				return
			end
			local ted = os.clock()
			local poza, vyskok, otoceni = Pohyb.predstaveni(ted - predstaveniOd)
			local t = (ted - skokOd) / 0.38
			scena.hrej(poza, vyskok + (if t < 1 then math.sin(t * math.pi) * 0.16 else 0), otoceni)
			novyStitek.Visible = next(nove) ~= nil
			vejceStitek.Visible = sluzby.vejceVChovne()
		end)
	end)
end

-- Hud preda cestu do ostatnich oken
function Mazlicci.nastavit(nove_: Sluzby)
	sluzby = nove_
end

function Mazlicci.start()
	-- Nejdriv poslouchat, pak stavet: prvni stav nesmi utect
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		stav = novy
		-- Novy objev (po vylihnuti): kniha se zvyrazni. Prvni stav je jen vychozi.
		local driv = znam
		local ted: { [string]: boolean } = {}
		for _, id in Druhy.PORADI do
			if novy.objevene[id] == true then
				ted[id] = true
				if driv and not driv[id] then
					nove[id] = true
					novinkaDo = os.clock() + NOVINKA_TRVA
				end
			else
				nove[id] = nil -- jiny profil (zkusebni ve Studiu): co objevene neni, nema se zvyraznovat
			end
		end
		znam = ted
		if poZmeneStavu then
			poZmeneStavu()
		end
	end)
	OknoKrmeni.start()
	postavit()
end

return Mazlicci
