--!strict
-- Okno My Pets (napad autora N5d, 20. 12.: "svoje mazlicky udelat vlastni menu a v tom collection book
-- nekde v rohu"). Tady je logika: vyber, filtr, razeni a co se po klepnuti stane. Kresli client/OknoMazlicku.
-- Vlevo velky mazlicek, jeho rust, tri cisla a hlavni akce: Feed (client/OknoKrmeni), na nejvyssi urovni Take along.
-- Lupa natoci kameru k mazlickovi, ukaze nad nim sipku a zblizka otevre panel jeho vybehu.
-- Okno otevira dlazdice Pets v Hud (client/Okna). Tlacitko Book ukaze ve stejnem okne sbirku druhu
-- (Controllers/Kniha); novy objev ma na nem odznak a Hud ho podle Mazlicci.novinka() ukaze i dole.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local PravidlaPartaka = require(ReplicatedStorage.Shared.Partak)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Trenink = require(ReplicatedStorage.Shared.Trenink)
local Davky = require(script.Parent.Parent.Davky)
local Okna = require(script.Parent.Parent.Okna)
local OknoKrmeni = require(script.Parent.Parent.OknoKrmeni)
local OknoMazlicku = require(script.Parent.Parent.OknoMazlicku)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local PraniMazlicka = require(script.Parent.Parent.PraniMazlicka)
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
-- Okno
---------------------------------------------------------------------------------------------------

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

local function postavit()
	local pohled: OknoMazlicku.Okno
	local okno: Okna.Vlastni
	local kniha: Kniha.Ovladani

	local vybrany = 0 -- id mazlicka na jevisti
	local filtr: string? = nil -- zivel
	local razeni = 1
	local poradi: { number } = {} -- id mazlicku tak, jak jsou v mrizce
	local pocet = -1
	local minule: { id: number, level: number, xp: number }? = nil
	local minulyRadek = "" -- co rikal radek o partakovi naposled: zmena poskoci
	local predstaveniOd, skokOd = 0, 0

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

	local function detail(s: Stav): OknoMazlicku.Detail?
		local tvor = najitTvora(vybrany)
		local druh = if tvor then Druhy.najit(tvor.druh) else nil
		if not tvor or not druh then
			minule = nil
			return nil
		end
		local jde = Partak.zvoleny() == tvor.id
		local faze = Druhy.faze(tvor.level)
		local naMaximu = tvor.level >= Config.TVOROVE.MAX_LEVEL
		local m = minule
		local zisk = if m and m.id == tvor.id then ziskXp(m.level, m.xp, tvor) else 0
		if zisk > 0 then
			skokOd = os.clock()
		end
		minule = { id = tvor.id, level = tvor.level, xp = tvor.xp }
		local bojovnik = Boj.bojovnik(druh, tvor.level, nil, tvor.trenink)

		-- Radek pod cisly bezne rika, co mazlicek da hraci, kdyz s nim jde. Kdyz si neco preje, je v nem prani.
		local prani = PraniMazlicka.ceho(tvor.id)
		local sPartakem = Config.PROTOTYP.PARTAK == true
		local dava = PravidlaPartaka.staty(tvor.druh, tvor.level, tvor.trenink)
		local radek = `{tvor.id}:{prani or ""}:{jde}`
		local upozornit = radek ~= minulyRadek and (prani ~= nil or jde)
		minulyRadek = radek
		return {
			id = tvor.id,
			druh = druh,
			faze = faze,
			uroven = Texty.panelUroven(tvor.level),
			fazeText = if naMaximu then Texty.PETS_MAX else Texty.FAZE[faze],
			chybi = if naMaximu then "" else (PraniMazlicka.doUrovne(tvor.level, tvor.xp, s.jidlo)),
			maloJidla = not naMaximu and s.jidlo < Druhy.davka(tvor.level, tvor.xp),
			rust = rust(tvor),
			zisk = if zisk > 0 then Texty.petsZiskXp(zisk) else nil,
			sila = Styl.sCarkami(bojovnik.sila),
			zivoty = Styl.sCarkami(bojovnik.maxZivoty),
			prijem = Texty.petsZaMinutu(Styl.sCarkami(zlatychZaMinutu(tvor))),
			prosba = if prani then { ikona = PraniMazlicka.IKONY[prani], text = Texty.PRANI[prani] } else nil,
			staty = if sPartakem then {
				nadpis = if jde then Texty.PETS_SEBOU.jde else Texty.PETS_SEBOU.kdyby,
				mec = `+{dava.mec}`,
				srdce = if dava.srdce > 0 then `+{dava.srdce}` else nil,
				umi = PravidlaPartaka.schopnost(tvor.druh),
			} else nil,
			upozornit = upozornit,
			krmit = not naMaximu,
			vzit = if sPartakem then (if jde then Texty.PETS_DOMU else Texty.PETS_VZIT) else nil,
			jde = jde,
			najit = modelTvora(tvor) ~= nil, -- partak ve vybehu neni
		}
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

	local function prekreslit()
		local s = stav
		if not s then
			return
		end
		if pocet ~= #s.tvorove then
			pocet = #s.tvorove
			seradit()
		end
		local podleId: { [number]: Tvor } = {}
		for _, tvor in s.tvorove do
			podleId[tvor.id] = tvor
		end
		local seznam: { OknoMazlicku.Polozka } = {}
		for _, id in poradi do
			local tvor = podleId[id]
			local druh = if tvor then Druhy.najit(tvor.druh) else nil
			if tvor and druh then
				local prani = PraniMazlicka.ceho(id)
				table.insert(seznam, {
					id = id, druh = druh, faze = Druhy.faze(tvor.level), level = tvor.level,
					prani = if prani then PraniMazlicka.IKONY[prani] else nil, jde = Partak.zvoleny() == id,
				})
			end
		end
		pohled.ukaz({
			jidlo = Styl.zasoba(s.jidlo), prazdno = #s.tvorove == 0, filtr = filtr, razeni = Texty.PETS_RAZENI[razeni],
			poradi = seznam, vybrany = vybrany, detail = detail(s),
		})
	end

	local function zmenitVyber()
		pohled.nahoru()
		seradit()
		prekreslit()
		pohled.predvest()
	end

	-- Okno se zavira 0,08 s, klepnuti behem toho uz neplati
	local function kdyzOtevrene(f: () -> ()): () -> ()
		return function()
			if okno.jeOtevrene() then
				f()
			end
		end
	end
	local akce: OknoMazlicku.Akce = {
		zavrit = function()
			okno.zavrit()
		end,
		kniha = kdyzOtevrene(function()
			pohled.strana(true)
			kniha.otevrit()
		end),
		krizit = kdyzOtevrene(function()
			sluzby.otevrit("Krizeni")
		end),
		hnizda = kdyzOtevrene(function()
			sluzby.otevrit("Hrad")
		end),
		filtr = function(zivel: string?)
			if okno.jeOtevrene() then
				filtr = zivel
				zmenitVyber()
			end
		end,
		radit = kdyzOtevrene(function()
			razeni = razeni % #RAZENI + 1
			zmenitVyber()
		end),
		vybrat = function(id: number)
			if okno.jeOtevrene() and id ~= 0 and id ~= vybrany then
				vybrany = id
				predstaveniOd, skokOd = os.clock(), os.clock()
				prekreslit()
			end
		end,
		pohladit = function()
			skokOd = os.clock()
		end,
		najit = kdyzOtevrene(function()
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
		end),
		krmit = kdyzOtevrene(function()
			if najitTvora(vybrany) then
				OknoKrmeni.otevrit(vybrany, function()
					Okna.otevrit("Sbirka") -- vybrany mazlicek zustal
				end)
			end
		end),
		vzit = kdyzOtevrene(function()
			local tvor = najitTvora(vybrany)
			if tvor then
				Partak.zvolit(if Partak.zvoleny() == tvor.id then 0 else tvor.id)
			end
		end),
	}

	okno = Okna.vlastni("Sbirka", "MyPets", function(gui: ScreenGui)
		pohled = OknoMazlicku.postavit(gui, USEKU, akce)
		return pohled.f, pohled.umistit
	end)
	kniha = Kniha.postavit(pohled.p, pohled.kniha, function(): Stav?
		return stav
	end, function()
		pohled.strana(false)
		prekreslit()
		pohled.vybratOvladacem()
	end, nove)
	table.insert(pohled.ubrat, kniha.ubrat)
	pohled.strana(false)

	for _, atribut in { "PartakId", "Prani" } do
		hrac:GetAttributeChangedSignal(atribut):Connect(function()
			if okno.jeOtevrene() then
				prekreslit() -- i odznak na karte
			end
		end)
	end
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
			task.delay(0.1, function() -- az okno zmizi
				if not okno.jeOtevrene() then
					pohled.strana(false)
				end
			end)
			return
		end
		pohled.strana(false) -- okno se vzdy otevira na mazliccich
		predstaveniOd, skokOd, minule = os.clock(), os.clock(), nil
		zmenitVyber()
		pohled.vybratOvladacem()
		hybani = RunService.RenderStepped:Connect(function()
			if pohled.kniha.Visible then
				return
			end
			local ted = os.clock()
			local poza, vyskok, otoceni = Pohyb.predstaveni(ted - predstaveniOd)
			local t = (ted - skokOd) / 0.38
			pohled.hrej(poza, vyskok + (if t < 1 then math.sin(t * math.pi) * 0.16 else 0), otoceni)
			pohled.odznaky(next(nove) ~= nil, sluzby.vejceVChovne())
		end)
	end)

	task.spawn(Davky.postavit, pohled.pripravit)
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
