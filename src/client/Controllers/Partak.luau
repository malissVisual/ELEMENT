--!strict
-- Partak (prototyp, Config.PROTOTYP.PARTAK): mazlicek, ktery chodi s hracem. Kazdy klient si modely vsech
-- hracu stavi a vodi sam podle atributu PartakId, PartakDruh a PartakLevel (Systems/Partak), nic se neposila.
--   na zemi      jde nebo bezi kousek za hracem a skace s nim; kdyz hrac stoji, rozhlizi se po okoli
--                a po hraci, sedne si, protahne se, otrepe a po pul minute usne
--   radost       z povyseni, z pokladu a spadle hvezdy
--   utok         vyrazi na priseru, dopadne na ni a vrati se (Controllers/Prisery po zprave "vypad", i z ramene)
--   na rameni    kdyz hrac plave, sedi, bezi parkour nebo mazlicek nema pod sebou zem
--   pozdravy     opakuje po hraci, co prave ukazuje ostatnim (Controllers/Pozdravy)
--   hra          dva partaci u sebe k sobe dobehnou, pozdravi se, vyzvou se ke hre a chvili se honi
--   schovany     pri souboji majitele, pri scenach s vlastni kamerou a dal nez DOHLED
-- Dily nemaji kolize ani dotazy (StudsPets), takze neprekazi kamere, kliknuti ani vyzvam.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Pravidla = require(ReplicatedStorage.Shared.Partak)
local PravidlaPriser = require(ReplicatedStorage.Shared.Prisery)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Jmenovky = require(script.Parent.Parent.Jmenovky)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Evoluce = require(script.Parent.Parent.Evoluce)
local Sceny = require(script.Parent.Parent.Sceny)
local Okna = require(script.Parent.Parent.Okna)
local Stavba = require(script.Parent.Parent.Stavba)
local Styl = require(script.Parent.Parent.Styl)
local Zaber = require(script.Parent.Parent.Zaber)
local Efekty = require(script.Parent.Efekty)
local Prochazka = require(script.Parent.Prochazka)
local Zvuky = require(script.Parent.Zvuky)

local Partak = {}

local MERITKA = StudsPets.KROK_U_HRACE
-- Jak daleko od hrace stoji pri hlazeni a pri ukazce (podle faze): Max ma hlavu az 3,8 studu pred stredem, ocas 5 za nim
local HLAZENI, UKAZKA = { 2.3, 2.3, 2.3, 4.3 }, { 3.6, 3.6, 3.6, 6 }
local BOKEM = { 1.8, 2.2, 3.1, 5.8 } -- jak daleko vpravo od hrace jde podle faze: dospely by jinak postavu zakryl
local DOHLED = 120
local VODOROVNE = Vector3.new(1, 0, 1)
local TRIK_TRVA = 0.9
local UTOK_ZPET = 0.42 -- navrat od prisery; tam to trva PravidlaPriser.VYPAD, aby dopad a cislo rany prisly spolu
local SEDNE_PO = 2.5
local USNE_PO = 30
local SKOK_TRVA = 0.55
local BEZI_OD, BEZI_NAPLNO = 5, 11 -- studu za sekundu: mezi nimi prechazi z klusu do behu
local ROZBEH, BRZDA = 45, 60 -- studu za sekundu na druhou
local SCHOD = 1.4 -- nizsi schod vybehne, vyssi preskoci
local SKOK_VYSKA = 2.7
local POZDRAV_DO = 15 -- hraci stoji proti sobe a partaci az za nimi
local POZDRAV_PO = 40
-- Hra dvou partaku v sekundach od zacatku: dobehnou k sobe, pozdravi se, vyzvou se, honi se a naposled vyskoci
local HRA = { pozdrav = 1.5, vyzva = 2.7, honicka = 3.9, zaver = 8, konec = 9.2 }
local HRA_POLOMER = 2.3
local HRA_RYCHLOST = 3.1 -- radianu za sekundu
local HRA_DOSAH = 17 -- majitel dal od hriste hru ukonci
local PAPRSKY = 0.1 -- jak casto cizi partak hleda zed a zem (sekundy)
local POLOMER = 6 -- partak i s jmenovkou a skokem: mimo zaber se jen posouva, postoj se nepocita
local OKOLI_PRISTAVU = 200 -- blize stredu mola vyhody pohybu neplati: trate jsou pro vsechny stejne

type Hra = {
	a: any, b: any, -- Parta
	od: number,
	stred: Vector3,
	osa: Vector3, -- od a k b
	honi: boolean, -- kolem hriste je rovna zem
	krok: number, -- kolik casti uz probehlo
}
type Podoba = { model: Model, kostra: Pohyb.Kostra?, vyska: number, vypln: Frame? }
type Parta = {
	hrac: Player,
	podpis: string,
	zem: Podoba,
	rameno: Podoba,
	videt: boolean, -- smi se kreslit (pocita se ctyrikrat za sekundu)
	kresli: boolean, -- byl nakresleny v minulem snimku
	pos: Vector3,
	smer: number,
	krok: number,
	jde: boolean,
	stojiOd: number,
	ospaly: boolean, -- spi
	dalsiCin: number, -- kdy se protahne, otrepe nebo zivne
	zzz: number,
	kam: Vector3?, -- za cim otaci hlavu, kdyz stoji
	kamDo: number,
	rychlost: number,
	kudy: Vector3, -- kterym smerem se prave pohybuje
	osa: number, -- kam mirila cesta hrace; za prudkym otocenim jde plynule
	skokOd: number,
	skokVyska: number,
	hracLeti: boolean,
	vozi: boolean,
	zmena: number, -- kdy presel ze zeme na rameno nebo zpet
	odkud: Vector3,
	bezZeme: number, -- jak dlouho pod nim neni zem
	trik: number,
	trikOd: number,
	pozdravil: number,
	kDruhemu: Vector3?,
	id: number,
	level: number,
	cekaXp: number, -- XP z krmeni, ktere se jeste neukazalo (partak je pri souboji schovany)
	cekaPred: number?, -- uroven pred povysenim, ktere se jeste neukazalo
	dluh: number, -- cas od posledniho kroku
	tuli: Model?, -- postava, ktera ho hladi (Controllers/Prani)
	tuliOd: number,
	tuliDo: number,
	povel: string?, -- pozdrav, ktery opakuje po hraci
	povelOd: number,
	povelDo: number,
	hra: Hra?,
	paprskyOd: number, -- kdy naposled hledal zed a zem
	zed: number?, -- jak daleko od hrace smi, nez narazi (nil = volno)
	pod: Vector3?, -- bod na zemi pod nim
	svah: Vector3, -- kolmice zeme v tom bode
	mimo: boolean, -- posledni krok byl mimo zaber, bez postoje
	citi: string?,
	citiOd: number,
	utokOd: number, -- vypad na priseru: kdy vyrazil, na co a jak daleko od stredu se zastavi
	utokCil: BasePart?,
	utokOdstup: number,
	promenaDo: number, -- dokdy misto nej hraje promena (client/Evoluce)
}

local ja = Players.LocalPlayer
local party: { [Player]: Parta } = {}
local slozka: Folder
local paprsek = RaycastParams.new()
paprsek.RespectCanCollide = true
paprsek.IgnoreWater = false

-- Okno My Pets: vzit s sebou mazlicka `id`, 0 = nechat vsechny doma. Rozhoduje server, vysledek je v zvoleny().
function Partak.zvolit(id: number)
	if Config.PROTOTYP.PARTAK then
		Sit.zprava("Partak"):FireServer("volba", id)
	end
end

function Partak.zvoleny(): number
	local id = ja:GetAttribute("PartakId")
	return if typeof(id) == "number" then id else 0
end

local function podoba(druh: string, krok: number, faze: number, napis: string, moje: boolean): Podoba?
	local vzhled = StudsPets.create(druh, CFrame.identity, krok, faze)
	if not vzhled then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Buddy"
	vzhled.Name = "Vzhled"
	vzhled.Parent = model
	model.WorldPivot = CFrame.identity
	local stred, rozmery = vzhled:GetBoundingBox()
	local vyska = stred.Position.Y + rozmery.Y / 2
	local vypln: Frame? = nil
	local hlava = vzhled:FindFirstChild("Head")
	if hlava and hlava:IsA("BasePart") then
		local tabule = Instance.new("BillboardGui")
		tabule.Name = "Name"
		tabule:AddTag(Jmenovky.PREDNOST)
		tabule.Size = UDim2.fromOffset(220, 34) -- v bodech: jmenovka je citelna i z oddalene kamery
		tabule.StudsOffset = Vector3.new(0, vyska - hlava.Position.Y + 0.8, 0)
		tabule.MaxDistance = if moje then 60 else 40 -- meri se od kamery, ta stoji asi 30 studu za hracem
		tabule.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		tabule.Parent = hlava
		-- Stejna kosticka s nadechem zivlu, jakou maji mazlicci ve vybehu (server/Tvorove.stitek)
		local popis = Druhy.najit(druh)
		local deska = Instance.new("Frame")
		deska.Name = "Plate"
		deska.AnchorPoint = Vector2.new(0.5, 1)
		deska.Position = UDim2.fromScale(0.5, 1)
		deska.Size = UDim2.fromOffset(0, if moje then 28 else 22)
		deska.AutomaticSize = Enum.AutomaticSize.X
		deska.BackgroundColor3 = if popis then Styl.PANEL:Lerp(Druhy.BARVY_ELEMENTU[popis.elementy[1]], 0.1) else Styl.PANEL
		deska.BorderSizePixel = 0
		deska.Parent = tabule
		Styl.zaoblit(deska, 7)
		local obtah = Instance.new("UIStroke")
		obtah.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		obtah.Thickness = 2
		obtah.Color = Styl.OKRAJ
		obtah.Parent = deska
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromOffset(0, 20)
		text.AutomaticSize = Enum.AutomaticSize.X
		text.BackgroundTransparency = 1
		text.FontFace = Sceny.FONT
		text.TextSize = 14
		text.TextColor3 = Styl.TEXT
		text.Text = napis
		text.Parent = deska
		Styl.citelny(text, 14)
		local okraj = Instance.new("UIPadding")
		okraj.PaddingLeft, okraj.PaddingRight = UDim.new(0, 9), UDim.new(0, 9)
		okraj.Parent = deska
		if moje then
			-- Tenky pruh XP do dalsi urovne vidi jen majitel
			local pruh = Instance.new("Frame")
			pruh.Name = "Xp"
			pruh.AnchorPoint = Vector2.new(0.5, 0)
			pruh.Position = UDim2.new(0.5, 0, 0, 20)
			pruh.Size = UDim2.new(1, 0, 0, 4)
			pruh.BackgroundColor3 = Styl.DRAHA
			pruh.BorderSizePixel = 0
			pruh.Parent = deska
			local kulate = Instance.new("UICorner")
			kulate.CornerRadius = UDim.new(1, 0)
			kulate.Parent = pruh
			local plno = Instance.new("Frame")
			plno.BackgroundColor3 = Sceny.ZLATA
			plno.BorderSizePixel = 0
			plno.Size = UDim2.fromScale(0, 1)
			plno.Parent = pruh
			kulate:Clone().Parent = plno
			vypln = plno
		end
	end
	return { model = model, kostra = Pohyb.priprav(model), vyska = vyska, vypln = vypln }
end

local function konecHry(h: Hra, ted: number)
	for _, p in { h.a, h.b } do
		local q = p :: Parta
		if q.hra == h then
			q.hra = nil
			q.kDruhemu = nil
			q.pozdravil = ted
			q.stojiOd = ted
		end
	end
end

local function zrusit(hrac: Player)
	local p = party[hrac]
	if p then
		if p.hra then
			konecHry(p.hra, os.clock())
		end
		p.zem.model:Destroy()
		p.rameno.model:Destroy()
		party[hrac] = nil
	end
end

local function ukazatXp(p: Parta)
	local xp = p.hrac:GetAttribute("PartakXp")
	local podil = if p.level >= Config.TVOROVE.MAX_LEVEL then 1
		elseif typeof(xp) == "number" then math.clamp(xp / Druhy.xpNaDalsi(p.level), 0, 1) else 0
	for _, podobaPartaka in { p.zem, p.rameno } do
		local vypln = podobaPartaka.vypln
		if vypln then
			vypln.Size = UDim2.fromScale(podil, 1)
		end
	end
end

-- Postavi nebo vymeni model podle atributu hrace
local function obnovit(hrac: Player)
	local druh, level, id = hrac:GetAttribute("PartakDruh"), hrac:GetAttribute("PartakLevel"), hrac:GetAttribute("PartakId")
	local popis = if typeof(druh) == "string" then Druhy.najit(druh) else nil
	if not popis or typeof(level) ~= "number" or typeof(id) ~= "number" then
		zrusit(hrac)
		return
	end
	local podpis = `{id},{popis.id},{level}`
	local stary = party[hrac]
	if stary and stary.podpis == podpis then
		return
	end
	zrusit(hrac)
	local faze = Druhy.faze(level)
	local napis = if hrac == ja then Pravidla.stitek(popis.jmeno, level) else `{hrac.DisplayName}'s {popis.jmeno}`
	local zem = podoba(popis.id, MERITKA[faze], faze, napis, hrac == ja)
	local rameno = podoba(popis.id, StudsPets.KROK_NA_RAMENI[faze], faze, napis, hrac == ja)
	if zem and rameno then
		local novy: Parta = {
			hrac = hrac, podpis = podpis, zem = zem, rameno = rameno, videt = false, kresli = false,
			pos = Vector3.zero, smer = 0, krok = 0, rychlost = 0, kudy = Vector3.zAxis, osa = 0, skokVyska = 0, jde = false, stojiOd = 0, vozi = false, zmena = 0,
			odkud = Vector3.zero, bezZeme = 0, trik = 0, trikOd = 0, pozdravil = 0, kDruhemu = nil,
			id = id, level = level, cekaXp = 0, cekaPred = nil,
			ospaly = false, dalsiCin = 0, zzz = 0, kam = nil, kamDo = 0, skokOd = 0, hracLeti = false,
			dluh = 0, tuli = nil, tuliOd = 0, tuliDo = 0,
			povel = nil, povelOd = 0, povelDo = 0, hra = nil,
			paprskyOd = 0, zed = nil, pod = nil, svah = Vector3.yAxis, mimo = false, citi = nil, citiOd = 0,
			utokOd = 0, utokCil = nil, utokOdstup = 0, promenaDo = 0,
		}
		if stary and stary.id == id then
			-- Tentyz mazlicek po povyseni: pokracuje tam, kde byl, a povyseni se oslavi, az bude videt
			novy.videt, novy.kresli = stary.videt, stary.kresli
			novy.pos, novy.smer, novy.krok, novy.jde = stary.pos, stary.smer, stary.krok, stary.jde
			novy.osa, novy.rychlost, novy.kudy, novy.skokVyska = stary.osa, stary.rychlost, stary.kudy, stary.skokVyska
			novy.stojiOd = stary.stojiOd
			novy.vozi, novy.zmena, novy.odkud = stary.vozi, stary.zmena, stary.odkud
			novy.trik, novy.trikOd, novy.pozdravil = stary.trik, stary.trikOd, stary.pozdravil
			novy.tuli, novy.tuliOd, novy.tuliDo = stary.tuli, stary.tuliOd, stary.tuliDo
			novy.povel, novy.povelOd, novy.povelDo = stary.povel, stary.povelOd, stary.povelDo
			novy.cekaXp = stary.cekaXp
			novy.promenaDo = stary.promenaDo
			novy.cekaPred = stary.cekaPred or (if level > stary.level then stary.level else nil)
		end
		party[hrac] = novy
		ukazatXp(novy)
	end
end

local function schovat(p: Parta)
	if p.kresli then
		p.kresli = false
		p.zem.model.Parent = nil
		p.rameno.model.Parent = nil
	end
end

local function bojuje(hrac: Player): boolean
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local ostrov = ostrovy and ostrovy:FindFirstChild("Ostrov_" .. tostring(hrac:GetAttribute("Ostrov")))
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	local arena = obsah and obsah:FindFirstChild("Arena")
	return arena ~= nil and arena:FindFirstChild(Arena.JMENO_SOUBOJE) ~= nil
end

-- Napis, ktery nad partakem vyleti a zmizi
local function vyletet(p: Parta, text: string, barva: Color3, sirka: number, vyska: number, nad: number)
	if not p.kresli then
		return
	end
	local vrch = if p.vozi then p.rameno.vyska else p.zem.vyska
	local kotva = Sceny.kotva(workspace, "BuddyText", p.pos + Vector3.new(0, vrch + nad, 0), 1.6)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(sirka, vyska)
	tabule.MaxDistance = 80
	tabule.Parent = kotva
	local napis = Instance.new("TextLabel")
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.FontFace = Sceny.FONT
	napis.TextScaled = true
	napis.TextColor3 = barva
	napis.TextStrokeColor3 = Sceny.TMAVA
	napis.TextStrokeTransparency = 0.2
	napis.Text = text
	napis.Parent = tabule
	TweenService:Create(tabule, TweenInfo.new(1.4), { StudsOffset = Vector3.new(0, 1.8, 0) }):Play()
	TweenService:Create(napis, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function trik(p: Parta, ktery: number)
	p.trik = ktery
	p.trikOd = os.clock()
	if not p.jde then
		p.stojiOd = p.trikOd -- spici se probudi
	end
	vyletet(p, "❤️", Sceny.BILA, 1.3, 1.3, 0.6)
end

-- Povyseni: jiskry a "Level 6!", pri dorusteni navic stejny rust jako ve vybehu (PohybMazlicka)
local function povysit(p: Parta, pred: number, ted: number)
	local faze, fazePred = Druhy.faze(p.level), Druhy.faze(pred)
	local dorostl = faze > fazePred
	local druh = p.hrac:GetAttribute("PartakDruh")
	local popis = if typeof(druh) == "string" then Druhy.najit(druh) else nil
	if dorostl and popis then
		-- Promena ma vlastni scenu. Na rameni ani ve vode na ni neni misto, hraje se pred hracem.
		local misto = p.pos
		local postava = p.hrac.Character
		if p.vozi and postava then
			local stoji = postava:GetPivot()
			local vpred = stoji.LookVector * VODOROVNE
			misto = stoji.Position + (if vpred.Magnitude > 0.05 then vpred.Unit else Vector3.zAxis) * 5
			misto = Vector3.new(misto.X, math.max(stoji.Position.Y - 3, Config.MORE.HLADINA), misto.Z)
		end
		local kdo = p.hrac
		p.promenaDo = ted + Evoluce.NEJDELE
		if Evoluce.prehrat({
			misto = misto, druh = popis, pred = pred, level = p.level,
			krokPred = MERITKA[fazePred], krok = MERITKA[faze], moje = kdo == ja,
			konec = function()
				local ted_ = party[kdo]
				if ted_ then
					ted_.promenaDo = 0
					ted_.videt = true -- hned, ne az s dalsim prehledem
				end
			end,
		}) then
			schovat(p)
			return
		end
		p.promenaDo = 0
	end
	if dorostl then
		for _, model in { p.zem.model, p.rameno.model } do
			model:SetAttribute("RosteOd", 0.78)
			model:SetAttribute("Roste", ted)
		end
		vyletet(p, `{Texty.VYROSTL} {Texty.FAZE[faze]}`, Sceny.ZLATA, 7, 1.1, 2.4)
	end
	vyletet(p, Pravidla.uroven(p.level), Sceny.ZLATA, 4.5, 1.2, 1.2)
	Sceny.castice("BuddyLevel", p.pos + Vector3.new(0, 1.5, 0), {
		barva = Sceny.ZLATA, pocet = if dorostl then 34 else 18, velikost = 0.6,
		rychlost = NumberRange.new(6, 11), zivot = NumberRange.new(0.6, 1), rozptyl = 180, tiha = 12,
	})
	p.trik, p.trikOd = 3, ted
	if p.hrac == ja and not Evoluce.jeTise() then
		Zvuky.hrat(if dorostl then "rust" else "level")
	end
end

-- Hrac neco nasel nebo dokoncil: partak se zaraduje. Na zemi u toho poskoci.
local function zaradovat(p: Parta, doba: number)
	if not p.kresli then
		return
	end
	local ted = os.clock()
	Pohyb.naladit(if p.vozi then p.rameno.model else p.zem.model, "radost", doba)
	p.skokOd, p.skokVyska = ted, SKOK_VYSKA
	if not p.jde then
		p.stojiOd = ted -- spici se probudi
	end
end

-- Co by partaka mohlo zajimat: nejcasteji hrac sam, jinak truhla, jiny partak, mazlicek ve vybehu nebo dalsi hrac
local function zajimavost(p: Parta, hlava: Vector3): Vector3?
	if math.random() < 0.4 then
		return hlava
	end
	local truhla = workspace:FindFirstChild("TreasureChest")
	local kus = truhla and truhla:FindFirstChildWhichIsA("BasePart", true)
	if kus and (kus.Position - p.pos).Magnitude < 40 then
		return kus.Position + Vector3.new(0, 2, 0)
	end
	local moznosti: { Vector3 } = {}
	for jiny, q in party do
		if jiny ~= p.hrac then
			if q.kresli and (q.pos - p.pos).Magnitude < 25 then
				table.insert(moznosti, q.pos + Vector3.new(0, 1, 0))
			end
			local postava = jiny.Character
			if postava and (postava:GetPivot().Position - p.pos).Magnitude < 25 then
				table.insert(moznosti, postava:GetPivot().Position + Vector3.new(0, 1.5, 0))
			end
		end
	end
	local soused = Prochazka.nejblizsi(p.pos, 26)
	if soused then
		table.insert(moznosti, soused + Vector3.new(0, 1, 0))
	end
	if #moznosti > 0 then
		return moznosti[math.random(1, #moznosti)]
	end
	-- Jen tak nekam do okoli
	local uhel = p.smer + (math.random() - 0.5) * 2.4
	return p.pos + Vector3.new(-math.sin(uhel) * 12, math.random() * 6, -math.cos(uhel) * 12)
end

-- Jak partak opakuje pozdrav hrace. Co tu neni (sednuti, ukazka na rameni), udela bezna nalada nebo trik.
local NALADY_POVELU: { [string]: string } = {
	mava = "mava", tanec = "radost", jasa = "radost", petka = "zvedavy", placnuti = "radost", ukaz = "mava", sedi = "sedi",
}
local function povelTed(p: Parta, ted: number): string?
	return if p.povel and ted >= p.povelOd and ted < p.povelDo and not p.jde then p.povel else nil
end

-- Nalada na zemi podle toho, jak dlouho uz stoji
local function nalada(p: Parta, ted: number): string?
	if p.trik ~= 0 then
		return if p.trik == 1 then "leti" else "radost"
	elseif p.utokCil or ted - p.skokOd < SKOK_TRVA then
		return "leti"
	end
	local povel = povelTed(p, ted)
	if povel then
		if povel == "ukaz" and ted - p.povelOd > 2.6 then
			return "radost"
		end
		return NALADY_POVELU[povel]
	end
	local h = p.hra
	if h then
		local t = ted - h.od
		return if t < HRA.pozdrav then nil elseif t < HRA.vyzva then "mava" elseif t < HRA.honicka then "hraje" else "radost"
	elseif p.vozi then
		return "sedi"
	elseif ted < p.tuliDo and not p.jde then
		return "radost"
	elseif p.jde or ted - p.zmena < 0.4 then
		return nil
	end
	local stoji = ted - p.stojiOd
	if stoji > USNE_PO then
		p.ospaly = true
		return "spi"
	elseif stoji > SEDNE_PO then
		if ted > p.dalsiCin then
			-- Obcas neco udela; ke konci uz jen ziva
			if p.dalsiCin > 0 then
				local cin = if stoji > USNE_PO * 0.6 then "ziva" else ({ "protahne", "otrepe", "zvedavy", "ziva" })[math.random(1, 4)]
				Pohyb.naladit(p.zem.model, cin, if cin == "otrepe" then 0.8 elseif cin == "zvedavy" then 2.2 elseif cin == "ziva" then 1.3 else 1.6)
			end
			p.dalsiCin = ted + 5 + math.random() * 5
		end
		return "sedi"
	end
	return nil
end

-- Posun a otoceni behem triku: salto, otocka, dva radostne skoky
local function pozaTriku(p: Parta, vyska: number, ted: number): CFrame
	local u = (ted - p.trikOd) / TRIK_TRVA
	if p.trik == 0 or u >= 1 then
		p.trik = 0
		return CFrame.identity
	end
	local stred = CFrame.new(0, vyska / 2, 0)
	if p.trik == 1 then
		return CFrame.new(0, 7 * u * (1 - u), 0) * stred * CFrame.Angles(2 * math.pi * Sceny.hladce(u), 0, 0) * stred:Inverse()
	elseif p.trik == 2 then
		return CFrame.new(0, 2.4 * u * (1 - u), 0) * CFrame.Angles(0, 4 * math.pi * Sceny.hladce(u), 0)
	end
	return CFrame.new(0, 1.1 * math.abs(math.sin(2 * math.pi * u)), 0) * CFrame.Angles(0, 0, 0.2 * math.sin(4 * math.pi * u))
end

local function zemPod(bod: Vector3, odY: number): RaycastResult?
	local zasah = workspace:Raycast(Vector3.new(bod.X, odY, bod.Z), Vector3.new(0, -12, 0), paprsek)
	return if zasah and zasah.Material ~= Enum.Material.Water then zasah else nil
end

local function vyskaZeme(bod: Vector3, odY: number): number?
	local zasah = zemPod(bod, odY)
	return if zasah then zasah.Position.Y else nil
end

-- Rovna zem kolem bodu, kde se da behat dokola?
local function rovina(stred: Vector3): boolean
	for i = 0, 6 do
		local uhel = i / 6 * 2 * math.pi
		local r = if i == 0 then 0 else HRA_POLOMER + 0.6
		local y = vyskaZeme(stred + Vector3.new(math.cos(uhel) * r, 0, math.sin(uhel) * r), stred.Y + 3)
		if not y or math.abs(y - stred.Y) > 1.1 then
			return false
		end
	end
	return true
end

local function zacitHru(p: Parta, q: Parta, ted: number)
	local mezi = (q.pos - p.pos) * VODOROVNE
	local osa = if mezi.Magnitude > 0.2 then mezi.Unit else Vector3.xAxis
	local pul = (p.pos + q.pos) / 2
	-- Hriste je kousek stranou, at se partaci nemotaji majitelum pod nohama
	local bok = osa:Cross(Vector3.yAxis)
	local stred = pul
	local honi = false
	for _, posun in { 4, -4, 0 } do
		local kde = pul + bok * posun
		if (posun == 0 or not workspace:Raycast(pul + Vector3.new(0, 1.2, 0), bok * posun, paprsek)) and rovina(kde) then
			stred, honi = kde, true
			break
		end
	end
	local h: Hra = { a = p, b = q, od = ted, stred = stred, osa = osa, honi = honi, krok = 0 }
	p.hra, q.hra = h, h
	p.pozdravil, q.pozdravil = ted, ted
	p.ospaly, q.ospaly = false, false
end

-- Casti hry, ktere se stanou jednou: pozdrav se srdicky a zaverecny vyskok. Vola se ctyrikrat za sekundu.
local function vestHru(h: Hra, ted: number)
	local a, b = h.a :: Parta, h.b :: Parta
	local t = ted - h.od
	for _, p in { a, b } do
		local postava = p.hrac.Character
		if t > HRA.konec or not p.kresli or p.vozi or p.povel or ted < p.tuliDo or not postava
			or ((postava:GetPivot().Position - h.stred) * VODOROVNE).Magnitude > HRA_DOSAH then
			konecHry(h, ted)
			return
		end
	end
	if h.krok == 0 and t >= HRA.pozdrav then
		h.krok = 1
		vyletet(a, "❤️", Sceny.BILA, 1.3, 1.3, 0.6)
		vyletet(b, "❤️", Sceny.BILA, 1.3, 1.3, 0.6)
	elseif h.krok == 1 and t >= HRA.zaver then
		h.krok = 2
		trik(a, 1)
		trik(b, 2)
	elseif not h.honi and t >= HRA.honicka and t < HRA.zaver and a.trik == 0 and ted - a.skokOd > SKOK_TRVA then
		-- Neni kde behat: aspon na sebe vesele poskakuji
		a.skokOd, b.skokOd = ted, ted + 0.3
		a.skokVyska, b.skokVyska = SKOK_VYSKA, SKOK_VYSKA
	end
end

-- Kam ma partak pri hre bezet a jestli se zrovna honi
local function mistoHry(h: Hra, p: Parta, ted: number): (Vector3, boolean)
	local t = ted - h.od
	local strana = if h.a == p then -1 else 1
	local honi = h.honi and t > HRA.honicka and t < HRA.zaver
	if honi then
		-- Honicka vychazi z mist, kde proti sobe stali; ten vzadu ma o kousek blizsi naskok
		local uhel = (t - HRA.honicka) * HRA_RYCHLOST + (if strana > 0 then 0.7 * math.sin(t * 1.7) else 0)
		return h.stred + CFrame.Angles(0, uhel, 0) * (h.osa * strana * HRA_POLOMER), true
	end
	return h.stred + h.osa * strana * 1.5, false
end

-- vidi = je v zaberu kamery. Mimo zaber jde dal svou cestou (hry, hlazeni a pozdravy bezi), jen se nehybou koncetiny.
local function pohnout(p: Parta, ted: number, dt: number, oko: Vector3, vidi: boolean)
	local postava = p.hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not p.videt or not postava or not clovek or clovek.Health <= 0 or not koren or not koren:IsA("BasePart") then
		schovat(p)
		return
	end
	local kde = koren.Position
	local vpred = koren.CFrame.LookVector * VODOROVNE
	vpred = if vpred.Magnitude > 0.05 then vpred.Unit else -Vector3.zAxis
	local vpravo = vpred:Cross(Vector3.yAxis)
	local rychlost = (koren.AssemblyLinearVelocity * VODOROVNE).Magnitude
	local nohy = kde.Y - koren.Size.Y / 2 - clovek.HipHeight

	-- Hrac vyskocil: partak skoci chvilku po nem
	local nahoru = koren.AssemblyLinearVelocity.Y
	if nahoru > 22 and not p.hracLeti then
		p.hracLeti = true
		if not p.vozi and ted - p.skokOd > SKOK_TRVA then
			p.skokOd = ted + 0.1
			p.skokVyska = SKOK_VYSKA
		end
	elseif nahoru < 5 then
		p.hracLeti = false
	end

	-- Misto za hracem; kdyz je za nim zed, zustane pred ni
	-- Kdyz se hrac otoci na miste, misto vedle nej obejde oblouk a mazlicek nevystreli na druhou stranu
	local osaTed = math.atan2(-vpred.X, -vpred.Z)
	p.osa = if p.kresli then p.osa + ((osaTed - p.osa + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-3.5 * dt)) else osaTed
	local cesta = CFrame.Angles(0, p.osa, 0)
	local cil = kde + cesta.LookVector * -3.4 + cesta.RightVector * BOKEM[Druhy.faze(p.level)]
	-- Hladi ho nekdo? Prijde az k nemu a zustane u nej
	local tuli = if ted < p.tuliDo and not p.vozi then p.tuli else nil
	if tuli and tuli.Parent and p.kresli then
		local u = tuli:GetPivot().Position
		local od = (p.pos - u) * VODOROVNE
		cil = u + (if od.Magnitude > 0.1 then od.Unit else vpravo) * HLAZENI[Druhy.faze(p.level)]
		p.kDruhemu = Vector3.new(u.X, p.pos.Y + 1.5, u.Z)
	else
		tuli = nil
	end
	-- Pozdrav: krok hrace ukonci vsechno, co se dela na miste; pri ukazce vybehne pred hrace, celem k divakum
	if p.povel and (ted > p.povelDo or (rychlost > 3 and p.povel ~= "placnuti" and ted - p.povelOd > 0.3)) then
		p.povel = nil
		p.kDruhemu = nil
	end
	local hra = p.hra
	local vlastniCil = tuli ~= nil -- jde na sve misto, ne za hracem
	local honi = false
	if p.povel == "ukaz" and not p.vozi and p.kresli then
		cil = kde + vpred * UKAZKA[Druhy.faze(p.level)]
		p.kDruhemu = Vector3.new(cil.X, nohy + 1.5, cil.Z) + vpred * 8
		vlastniCil = true
	elseif hra and not tuli and not p.vozi then
		cil, honi = mistoHry(hra, p, ted)
		cil = Vector3.new(cil.X, kde.Y, cil.Z) -- paprsek ke zdi vede ve vysce hrace, ne do zeme
		local druhy = (if hra.a == p then hra.b else hra.a) :: Parta
		p.kDruhemu = druhy.pos + Vector3.new(0, 1, 0)
		vlastniCil = true
	end
	-- Vlastni partak hleda zed a zem v kazdem kroku, cizi nejvys desetkrat za sekundu
	local hledat = p.hrac == ja or not p.kresli or ted - p.paprskyOd >= PAPRSKY
	if hledat then
		p.paprskyOd = ted
		local zasah = workspace:Raycast(kde, cil - kde, paprsek)
		p.zed = if zasah then math.max(0, zasah.Distance - 1) else nil
	end
	local zed = p.zed
	if zed and (cil - kde).Magnitude > zed then
		cil = kde + (cil - kde).Unit * zed
	end
	if not p.kresli then
		p.pos = Vector3.new(cil.X, nohy, cil.Z)
		p.smer = math.atan2(-vpred.X, -vpred.Z)
		p.bezZeme = 0
		p.zmena = 0
		p.rychlost = 0
	end

	if hledat then
		local zasah = zemPod(if p.vozi then cil else p.pos, kde.Y + 1)
		p.pod = if zasah then zasah.Position else nil
		p.svah = if zasah and zasah.Normal.Y > 0.5 then zasah.Normal else Vector3.yAxis
	end
	local pod: number? = nil
	local bodZeme = p.pod
	if bodZeme then
		-- Mezi paprsky pokracuje po stejnem svahu, jinak by do kopce poskakoval
		local od = p.pos - bodZeme
		pod = bodZeme.Y - (if p.vozi then 0 else (od.X * p.svah.X + od.Z * p.svah.Z) / p.svah.Y)
	end
	p.bezZeme = if pod then 0 else p.bezZeme + dt
	local vozit = p.hrac:GetAttribute("OnCourse") == true or clovek.Sit or nohy < Config.MORE.HLADINA - 0.3 or p.bezZeme > 0.3
	if vozit ~= p.vozi and (ted - p.zmena > 0.7 or not p.kresli) then
		p.vozi = vozit
		p.zmena = ted
		p.odkud = p.pos
	end

	local ujel = 0
	local chciSmer = p.smer
	if p.vozi then
		local trup = postava:FindFirstChild("UpperTorso") or koren
		local dil = trup :: BasePart
		p.pos = if nohy < Config.MORE.HLADINA - 0.3 then kde + Vector3.new(0, 0.9, 0)
			else (dil.CFrame * CFrame.new(dil.Size.X / 2 + 0.2, dil.Size.Y / 2, 0.1)).Position
		p.smer = math.atan2(-vpred.X, -vpred.Z)
		p.jde = false
		p.rychlost = 0
		p.stojiOd = ted
	else
		local kCili = (cil - p.pos) * VODOROVNE
		local dal = kCili.Magnitude
		if dal > 30 or math.abs(p.pos.Y - nohy) > 14 then
			p.pos = Vector3.new(cil.X, nohy, cil.Z)
			p.paprskyOd = 0 -- jinde je jina zem
			p.rychlost = 0
			dal = 0
		end
		-- Rozbehne se, az kdyz se hrac vzdali, a dobehne az na misto
		if dal > 2.4 and (rychlost > 1 or dal > 6) or (vlastniCil and dal > 0.6) or honi then
			p.jde = true
			if p.ospaly then
				p.ospaly = false
				Pohyb.naladit(p.zem.model, "otrepe", 0.6)
			end
			p.dalsiCin = 0
		elseif dal < 0.3 then
			p.jde = false
		end
		-- Rozbehne se a zabrzdi postupne; cim bliz je u cile, tim pomaleji jde
		local chce = if p.jde and dal > 0 then math.max(3, dal * 4) else 0
		p.rychlost += math.clamp(chce - p.rychlost, -BRZDA * dt, ROZBEH * dt)
		if p.jde and dal > 0 then
			p.kudy = kCili.Unit
			ujel = math.min(dal, p.rychlost * dt)
		else
			ujel = p.rychlost * dt
		end
		p.pos += p.kudy * ujel
		if p.jde and dal > 0 then
			chciSmer = math.atan2(-kCili.X, -kCili.Z)
			p.stojiOd = ted
			if not vlastniCil then
				p.kDruhemu = nil
			end
		else
			-- Stoji: diva se na kamarada, na hrace nebo po okoli. Telo otoci, az kdyz by hlava nestacila.
			if ted > p.kamDo then
				p.kamDo = ted + 2.5 + math.random() * 3
				p.kam = zajimavost(p, kde + Vector3.new(0, 1.8, 0))
			end
			local bod = p.kDruhemu or p.kam or kde
			local k = bod - p.pos
			local uhel = math.atan2(-k.X, -k.Z)
			local odklon = math.abs((uhel - p.smer + math.pi) % (2 * math.pi) - math.pi)
			if ted - p.stojiOd < USNE_PO and (p.kDruhemu or odklon > 0.75 or ted - p.stojiOd < 0.6) then
				chciSmer = uhel
			end
		end
		local y = pod or p.pos.Y
		-- Schod nebo prekazka v ceste: preskoci ji, ne vyjede
		if p.jde and math.abs(y - p.pos.Y) > SCHOD and ted - p.skokOd > SKOK_TRVA then
			p.skokOd = ted
			p.skokVyska = math.clamp(0.4 + 0.6 * math.abs(y - p.pos.Y), 0, SKOK_VYSKA)
		end
		p.pos = Vector3.new(p.pos.X, p.pos.Y + (y - p.pos.Y) * math.min(1, dt * 14), p.pos.Z)
		local rozdil = (chciSmer - p.smer + math.pi) % (2 * math.pi) - math.pi
		p.smer += rozdil * math.min(1, dt * 8)
	end

	local utokCil = p.utokCil
	local utokT = ted - p.utokOd
	if utokCil and utokT >= PravidlaPriser.VYPAD + UTOK_ZPET then
		p.utokCil, utokCil = nil, nil
	end
	-- Z ramene vyrazi ve skutecne velikosti, na dalku by maleho nebylo videt
	local naZemi = not p.vozi or utokCil ~= nil
	local podobaTed = if naZemi then p.zem else p.rameno
	local jina = if naZemi then p.rameno else p.zem
	local pozice = p.pos
	local u = (ted - p.zmena) / 0.35
	if u < 1 then
		pozice = p.odkud:Lerp(p.pos, u) + Vector3.new(0, 6 * u * (1 - u), 0)
	end
	local bezi = math.clamp((p.rychlost - BEZI_OD) / (BEZI_NAPLNO - BEZI_OD), 0, 1)
	local poskok, houpani = 0, 0 -- pohupovani pri chuzi a behu kresli Pohyb.zij
	local s = (ted - p.skokOd) / SKOK_TRVA
	if s > 0 and s < 1 then
		-- Skok: nahoru cumakem vzhuru, dolu tlapkami napred
		poskok = 4 * s * (1 - s) * (if p.vozi then 0.6 else p.skokVyska)
		houpani = 0.1 * p.skokVyska * math.sin(2 * math.pi * s)
	end
	local smer = p.smer
	if utokCil then
		-- Obloukem k prisere, v miste dopadu ji trefi a odrazi se zpatky
		local k = (pozice - utokCil.Position) * VODOROVNE
		local bok = if k.Magnitude > 0.1 then k.Unit else Vector3.zAxis
		local dopad = Vector3.new(utokCil.Position.X, utokCil.Position.Y, utokCil.Position.Z) + bok * p.utokOdstup
		local ven = utokT < PravidlaPriser.VYPAD
		local v = math.clamp(if ven then utokT / PravidlaPriser.VYPAD else 1 - (utokT - PravidlaPriser.VYPAD) / UTOK_ZPET, 0, 1)
		pozice = pozice:Lerp(dopad, if ven then v * v else Sceny.hladce(v))
		poskok = (if ven then 7 else 4) * v * (1 - v)
		houpani = if ven then 0.45 - 0.95 * v else 0.3 * v
		smer = math.atan2(bok.X, bok.Z)
	end
	-- Pri hlazeni se naklani ze strany na stranu a opira se o ruku
	local naklon, natocit = 0, 0
	if tuli and not p.jde then
		naklon = 0.13 * math.sin((ted - p.tuliOd) * 6.5) * math.clamp((p.tuliDo - ted) / 0.25, 0, 1)
	end
	if povelTed(p, ted) == "tanec" then
		-- Tanec ve stejnem rytmu jako postava (client/PozaPostavy)
		local takt = (ted - p.povelOd) * 6
		poskok += (if p.vozi then 0.2 else 0.55) * math.abs(math.sin(takt))
		naklon = 0.2 * math.sin(takt)
		natocit = 0.6 * math.sin(takt / 2)
	end
	podobaTed.model:PivotTo(CFrame.new(pozice + Vector3.new(0, poskok, 0)) * CFrame.Angles(0, smer + natocit, 0)
		* CFrame.Angles(houpani, 0, naklon) * pozaTriku(p, podobaTed.vyska, ted))
	jina.model.Parent = nil
	podobaTed.model.Parent = slozka
	p.kresli = true
	local kostra = podobaTed.kostra
	if kostra then
		local jde = p.rychlost > 0.5
		p.krok += Pohyb.postup(kostra, p.rychlost, dt)
		local citi = nalada(p, ted)
		if citi ~= p.citi then
			p.citi, p.citiOd = citi, ted
		end
		if not vidi and podobaTed.model:GetAttribute("Roste") == nil then -- rust po povyseni kresli taky Pohyb
			p.mimo = true
			return
		end
		local navrat = p.mimo
		if navrat then
			-- Zpatky v zaberu: rovnou v kroku a v nalade, ktera mezitim bezela
			p.mimo = false
			kostra.dalsi = 0
			kostra.vPohybu = if jde then 1 else 0
			kostra.nalada, kostra.naladaOd = citi or "zije", p.citiOd
		end
		local vzdalenost = (oko - pozice).Magnitude
		-- Vlastni partak ma pohyby plynule i pri oddalene kamere
		Pohyb.zij(kostra, ted, p.krok, jde, if p.hrac == ja then vzdalenost * 0.6 else vzdalenost, citi,
			if p.jde or p.vozi then nil else p.kDruhemu or p.kam, bezi)
		if navrat and kostra.zmena == ted then
			-- Nalada z Pohyb.naladit (protahuje se, otrepava): take hned cela, bez prolnuti
			kostra.zmena, kostra.dalsi = 0, 0
			Pohyb.zij(kostra, ted, p.krok, jde, vzdalenost, citi,
				if p.jde or p.vozi then nil else p.kDruhemu or p.kam, bezi)
		end
		if citi == "spi" and vzdalenost < 45 and ted > p.zzz then
			p.zzz = ted + 1.6
			Sceny.zzz(kostra.hlava.Position + Vector3.new(0, 0.6, 0), 0.8)
		end
	end
end

-- Ctyrikrat za sekundu: kdo je videt, koho paprsky vynechaji a kdo se s kym pozdravi
local function prehled(ted: number, kamera: Camera)
	local vynechat: { Instance } = {}
	for _, hrac in Players:GetPlayers() do
		if hrac.Character then
			table.insert(vynechat, hrac.Character)
		end
	end
	paprsek.FilterDescendantsInstances = vynechat
	local scena = kamera.CameraType == Enum.CameraType.Scriptable
	local prvniOsoba = (kamera.CFrame.Position - kamera.Focus.Position).Magnitude < 1.5
	local stojici: { Parta } = {}
	for hrac, p in party do
		if p.kresli and p.cekaXp > 0 then
			vyletet(p, Pravidla.zisk(p.cekaXp), Color3.fromRGB(140, 236, 255), 3, 0.8, 0.3)
			p.cekaXp = 0
		end
		local pred = p.cekaPred
		if p.kresli and pred then
			p.cekaPred = nil
			povysit(p, pred, ted)
		end
		local postava = hrac.Character
		p.videt = postava ~= nil and not scena and ted >= p.promenaDo and (postava:GetPivot().Position - kamera.CFrame.Position).Magnitude < DOHLED
			and not (hrac == ja and prvniOsoba and p.vozi) and not bojuje(hrac)
		if p.hra then
			if p.hra.a == p then
				vestHru(p.hra, ted)
			end
		elseif p.kresli and not p.vozi and not p.jde and not p.povel and p.trik == 0 and ted > p.tuliDo and ted - p.stojiOd > 1 and ted - p.pozdravil > POZDRAV_PO then
			for _, q in stojici do
				if (q.pos - p.pos).Magnitude < POZDRAV_DO and math.abs(q.pos.Y - p.pos.Y) < 3 and not q.hra then
					zacitHru(p, q, ted)
					break
				end
			end
			if not p.hra then
				table.insert(stojici, p)
			end
		end
	end
end

-- Vyhody vlastniho pohybu (voda, vzduch). Zaklad si pamatujeme pro soucasnou postavu pevne: slaba tabulka by ho
-- mohla zahodit a vyhoda by se pak nasobila z uz zvyseneho skoku.
local zakladKoho: Humanoid? = nil
local zaklad = { chuze = 16, sila = 50, vyska = 7.2 }
local function vyhody()
	local postava = ja.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not clovek then
		return
	end
	if zakladKoho ~= clovek then
		zakladKoho = clovek
		zaklad = { chuze = clovek.WalkSpeed, sila = clovek.JumpPower, vyska = clovek.JumpHeight }
	end
	local z = zaklad
	local plati = ja:GetAttribute("OnCourse") ~= true
		and ((postava:GetPivot().Position - Molo.STRED.Position) * VODOROVNE).Magnitude > OKOLI_PRISTAVU
	local druh = if plati then ja:GetAttribute("PartakDruh") else nil
	local plave = clovek:GetState() == Enum.HumanoidStateType.Swimming
	local skok = 1 + Pravidla.VZDUCH_SKOK * Pravidla.sila(druh, "Vzduch")
	clovek.WalkSpeed = z.chuze * (if plave then 1 + Pravidla.VODA_PLAVANI * Pravidla.sila(druh, "Voda") else 1)
	if clovek.UseJumpPower then
		clovek.JumpPower = z.sila * skok
	else
		clovek.JumpHeight = z.vyska * skok * skok
	end
end

-- Kde je partak hrace a jeho hlava (bublina s pranim). nil = zrovna neni videt.
function Partak.kde(hrac: Player): (Model?, BasePart?)
	local p = party[hrac]
	if not p or not p.kresli then
		return nil, nil
	end
	local podobaTed = if p.vozi then p.rameno else p.zem
	return podobaTed.model, if podobaTed.kostra then podobaTed.kostra.hlava else nil
end

-- Partaci, ktere jde pohladit: stoji na zemi do `dosah` studu od mista. Vraci majitele a polohu nejblizsiho.
-- prosi = vlastni partak ma prani: vyzva u nej pocka jen chvilku a ma prednost.
function Partak.kPohlazeni(misto: Vector3, dosah: number, prosi: boolean): (Player?, Vector3?)
	local ted = os.clock()
	local nej: Parta? = nil
	for _, p in party do
		local prednost = prosi and p.hrac == ja
		if p.kresli and not p.vozi and not p.jde and not p.hra and p.trik == 0 and ted - p.stojiOd > (if prednost then 0.3 else 1.8) then
			local d = if prednost then 0 else ((p.pos - misto) * VODOROVNE).Magnitude
			if d < dosah and math.abs(p.pos.Y - misto.Y) < 9 then
				dosah = d
				nej = p
			end
		end
	end
	if nej then
		return nej.hrac, nej.pos
	end
	return nil, nil
end

-- Partak hrace vyrazi na priseru (kotva z Workspace.Monsters). O zasahu rozhodl server, tady je jen pohyb.
function Partak.zautocit(hrac: Player, kotva: BasePart, polomer: number)
	local p = party[hrac]
	if not p or not p.kresli then
		return
	end
	local ted = os.clock()
	if p.hra then
		konecHry(p.hra, ted)
	end
	p.utokOd, p.utokCil, p.utokOdstup = ted, kotva, polomer + 0.8
	p.trik = 0
	p.stojiOd = ted -- spici se probudi
	p.ospaly = false
end

-- Hlaska nad hracem, kdyz si mazlicka vzal: co mu dava. Vetsinou ho vybral v okne, pocka se tedy na zavreni.
local hlasek = 0
local function pridalSe(staty: Pravidla.Staty)
	hlasek += 1
	local tahle = hlasek
	task.wait(0.3) -- atributy prijdou zvlast
	local id = Partak.zvoleny()
	for _ = 1, 60 do
		if id == 0 or hlasek ~= tahle or Partak.zvoleny() ~= id then
			return -- mezitim ho poslal domu nebo si vybral jineho
		end
		local druh = Druhy.najit(tostring(ja:GetAttribute("PartakDruh")))
		local postava = ja.Character
		if druh and postava and not Okna.jeOtevrene() then
			Efekty.cislo(postava:GetPivot().Position + Vector3.new(0, 4.5, 0), Pravidla.pridalSe(druh.jmeno, staty),
				Druhy.BARVY_ELEMENTU[druh.elementy[1]], nil, 3.6, "Sbirka")
			return
		end
		task.wait(0.4)
	end
end

-- Partak hrace se zaraduje (splnene prani)
function Partak.zaraduj(hrac: Player, doba: number)
	local p = party[hrac]
	if p then
		zaradovat(p, doba)
	end
end

-- Hrac ukazuje ostatnim pozdrav `co` (Shared.Pozdravy, navic "placnuti"): partak ho po nem zopakuje
function Partak.zopakovat(hrac: Player, co: string, doba: number)
	local p = party[hrac]
	if not p then
		return
	end
	local ted = os.clock()
	if p.hra then
		konecHry(p.hra, ted)
	end
	p.povel, p.povelOd, p.povelDo = co, ted, ted + (if co == "sedi" then 3 else doba)
	p.stojiOd = ted -- spici se probudi
	p.ospaly = false
	if co == "jasa" or co == "placnuti" then
		trik(p, 1)
	elseif co == "ukaz" then
		task.delay(1.5, function()
			if party[hrac] == p and p.povel == "ukaz" then
				trik(p, 2)
			end
		end)
		task.delay(3.2, function()
			if party[hrac] == p and p.povel == "ukaz" then
				trik(p, 1)
			end
		end)
	end
end

function Partak.konecPozdravu(hrac: Player)
	local p = party[hrac]
	if p and p.povel then
		p.povel = nil
		p.kDruhemu = nil
	end
end

-- `postava` hladi partaka hrace
function Partak.pritulit(hrac: Player, postava: Model, doba: number)
	local p = party[hrac]
	if p and p.kresli and not p.vozi then
		p.tuli, p.tuliOd, p.tuliDo = postava, os.clock(), os.clock() + doba
		p.stojiOd = p.tuliOd -- spici se probudi
		p.ospaly = false
	end
end

-- Vlastni partak predvede nahodny trik (klepnuti na nej, nebo vyzva pri prani)
function Partak.predved(): boolean
	local p = party[ja]
	if not p or not p.kresli or os.clock() - p.trikOd < Pravidla.MEZI_TRIKY then
		return false
	end
	local ktery = math.random(1, Pravidla.TRIKU)
	trik(p, ktery)
	Sit.zprava("Partak"):FireServer("trik", ktery)
	return true
end

-- Controllers/Prani: klepnuti na vlastniho partaka splni jeho prani. true = trik se uz nedela.
local priKlepnuti: (() -> boolean)? = nil
function Partak.klepnutim(funkce: () -> boolean)
	priKlepnuti = funkce
end

-- Kratke klepnuti na vlastniho partaka. Vstup se jen cte, takze nic neblokuje; stavba pod prstem ma prednost.
local function klepnuti(bod: Vector3)
	local p = party[ja]
	local kamera = workspace.CurrentCamera
	if not p or not p.kresli or not kamera or Stavba.poklada() or os.clock() - p.trikOd < Pravidla.MEZI_TRIKY then
		return
	end
	local vyska = if p.vozi then p.rameno.vyska else p.zem.vyska
	local stred, videt = kamera:WorldToScreenPoint(p.pos + Vector3.new(0, vyska / 2, 0))
	local ohnisko = kamera.ViewportSize.Y / (2 * math.tan(math.rad(kamera.FieldOfView) / 2))
	if not videt or (Vector2.new(stred.X, stred.Y) - Vector2.new(bod.X, bod.Y)).Magnitude > math.max(24, vyska * 0.6 * ohnisko / stred.Z) then
		return
	end
	local smer = kamera:ScreenPointToRay(bod.X, bod.Y)
	local zasah = workspace:Raycast(smer.Origin, smer.Direction * 200)
	local dil: Instance? = zasah and zasah.Instance
	while dil and dil ~= workspace do
		if dil:FindFirstChildOfClass("ClickDetector") then
			return
		end
		dil = dil.Parent
	end
	if not (priKlepnuti and priKlepnuti()) then
		Partak.predved()
	end
end

function Partak.start()
	if not Config.PROTOTYP.PARTAK then
		return
	end
	slozka = Instance.new("Folder")
	slozka.Name = "Buddies"
	slozka.Parent = workspace

	local function pridat(hrac: Player)
		-- Server meni druh a level tesne po sobe: model se stavi az po obou
		local ceka = false
		local function zmena()
			if not ceka then
				ceka = true
				task.defer(function()
					ceka = false
					if hrac.Parent then
						obnovit(hrac)
					end
				end)
			end
		end
		hrac:GetAttributeChangedSignal("PartakDruh"):Connect(zmena)
		hrac:GetAttributeChangedSignal("PartakLevel"):Connect(zmena)
		hrac:GetAttributeChangedSignal("PartakId"):Connect(zmena)
		hrac:GetAttributeChangedSignal("PartakXp"):Connect(function()
			local p = party[hrac]
			if p then
				ukazatXp(p)
			end
		end)
		zmena()
	end
	Players.PlayerAdded:Connect(pridat)
	for _, hrac in Players:GetPlayers() do
		pridat(hrac)
	end
	Players.PlayerRemoving:Connect(zrusit)

	Sit.zprava("Partak").OnClientEvent:Connect(function(hrac: Player, co: string, cislo: any)
		if co == "vzal" then
			task.spawn(pridalSe, cislo)
			return
		end
		local p = party[hrac]
		if not p then
			return
		elseif co == "krmeni" then
			trik(p, 3)
			Pohyb.naladit(if p.vozi then p.rameno.model else p.zem.model, "zvyka", 0.8)
			Pohyb.naladit(if p.vozi then p.rameno.model else p.zem.model, "oblizne", 1, TRIK_TRVA)
			if hrac == ja then
				p.cekaXp += cislo
				if not Evoluce.jeTise() then
					Zvuky.hrat("krmeni") -- jinak ho hraje okno krmeni
				end
			end
		elseif co == "trik" and hrac ~= ja then
			trik(p, cislo)
		end
	end)

	-- Nalezy: kus mapy raduje partaka nalezce, otevrena truhla vsechny okolo
	Sit.zprava("Poklad").OnClientEvent:Connect(function(z: any)
		if typeof(z) ~= "table" then
			return
		elseif z.akce == "kus" then
			for hrac, p in party do
				if hrac.UserId == z.majitel then
					zaradovat(p, 1.6)
				end
			end
		elseif z.akce == "truhla" and typeof(z.misto) == "CFrame" then
			task.delay(1.3, function() -- viko se otevre
				for _, p in party do
					if (p.pos - z.misto.Position).Magnitude < 40 then
						zaradovat(p, 2)
					end
				end
			end)
		end
	end)
	Sit.zprava("Hvezda").OnClientEvent:Connect(function()
		local p = party[ja]
		if p then
			zaradovat(p, 1.6)
		end
	end)

	local stiskOd, stiskKde = 0, Vector3.zero
	local function jeStisk(vstup: InputObject): boolean
		return vstup.UserInputType == Enum.UserInputType.MouseButton1 or vstup.UserInputType == Enum.UserInputType.Touch
	end
	UserInputService.InputBegan:Connect(function(vstup: InputObject, gui: boolean)
		if jeStisk(vstup) then
			stiskOd = if gui then 0 else os.clock()
			stiskKde = vstup.Position
		end
	end)
	UserInputService.InputEnded:Connect(function(vstup: InputObject)
		if jeStisk(vstup) and os.clock() - stiskOd < 0.3 and (vstup.Position - stiskKde).Magnitude < 14 then
			klepnuti(vstup.Position)
		end
	end)

	local dalsi = 0
	RunService.PreRender:Connect(function(dt: number)
		local kamera = workspace.CurrentCamera
		if not kamera then
			return
		end
		local ted = os.clock()
		if ted >= dalsi then
			dalsi = ted + 0.25
			prehled(ted, kamera)
			vyhody()
		end
		local oko = kamera.CFrame.Position
		for _, p in party do
			-- Cizi partaci v dalce se hybou jen dvacetkrat za sekundu, mimo zaber desetkrat a bez postoje.
			-- Kdo se do zaberu vraci (nebo se teprve ukaze), udela krok hned v tomhle snimku.
			p.dluh += dt
			if p.hrac == ja or not p.kresli then
				pohnout(p, ted, math.min(p.dluh, 0.1), oko, true)
				p.dluh = 0
			else
				local vidi = Zaber.vidi(kamera, p.pos + Vector3.new(0, 2, 0), POLOMER)
				if p.dluh >= 0.1 or (vidi and (p.mimo or p.dluh >= 0.05 or (p.pos - oko).Magnitude < 55)) then
					pohnout(p, ted, math.min(p.dluh, if vidi then 0.1 else 0.2), oko, vidi)
					p.dluh = 0
				end
			end
		end
	end)
end

return Partak
