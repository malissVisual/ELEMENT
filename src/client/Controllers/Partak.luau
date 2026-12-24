--!strict
-- Partak (prototyp, Config.PROTOTYP.PARTAK): mazlicek, ktery chodi s hracem. Kazdy klient si modely vsech
-- hracu stavi a vodi sam podle atributu PartakId, PartakDruh a PartakLevel (Systems/Partak), nic se neposila.
--   na zemi      jde nebo bezi kousek za hracem a skace s nim; kdyz hrac stoji, rozhlizi se po okoli
--                a po hraci, sedne si, protahne se, otrepe a po pul minute usne
--   radost       z povyseni, z odklizene prekazky nebo sklizne (zprava xp), z pokladu a spadle hvezdy
--   na rameni    kdyz hrac plave, sedi, bezi parkour nebo mazlicek nema pod sebou zem
--   schovany     pri souboji majitele, pri scenach s vlastni kamerou a dal nez DOHLED
-- Dily nemaji kolize ani dotazy (StudsPets), takze neprekazi kamere, kliknuti ani vyzvam.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Arena = require(ReplicatedStorage.Shared.Arena)
local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Molo = require(ReplicatedStorage.Shared.Molo)
local Pravidla = require(ReplicatedStorage.Shared.Partak)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Texty = require(ReplicatedStorage.Shared.Texty)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local Sceny = require(script.Parent.Parent.Sceny)
local Stavba = require(script.Parent.Parent.Stavba)
local Prochazka = require(script.Parent.Prochazka)
local Zvuky = require(script.Parent.Zvuky)

local Partak = {}

local MERITKA = { 0.12, 0.14, 0.15 } -- mlade ke kolenum, dospely k pasu
local MERITKO_RAMENO = 0.07
local DOHLED = 120
local VODOROVNE = Vector3.new(1, 0, 1)
local TRIK_TRVA = 0.9
local SEDNE_PO = 2.5
local USNE_PO = 30
local SKOK_TRVA = 0.55
local BEZI_OD = 10 -- od teto rychlosti skace misto klusu
local POZDRAV_DO = 7
local POZDRAV_PO = 25
local OKOLI_PRISTAVU = 200 -- blize stredu mola vyhody pohybu neplati: trate jsou pro vsechny stejne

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
	skokOd: number,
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
	cekaXp: number, -- ziskane XP, ktere se jeste neukazalo (partak je pri souboji schovany)
	cekaPred: number?, -- uroven pred povysenim, ktere se jeste neukazalo
	dluh: number, -- cas od posledniho kroku
	tuli: Model?, -- postava, ktera ho hladi (Controllers/Prani)
	tuliOd: number,
	tuliDo: number,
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

Partak.vyhoda = Pravidla.vyhoda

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
		tabule.Size = UDim2.fromScale(5, 0.85)
		tabule.StudsOffset = Vector3.new(0, vyska - hlava.Position.Y + 0.5, 0)
		tabule.MaxDistance = if moje then 60 else 40 -- meri se od kamery, ta stoji asi 30 studu za hracem
		tabule.Parent = hlava
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 0.68)
		text.BackgroundTransparency = 1
		text.FontFace = Sceny.FONT
		text.TextScaled = true
		text.TextColor3 = Sceny.BILA
		text.TextStrokeColor3 = Sceny.TMAVA
		text.TextStrokeTransparency = 0.2
		text.Text = napis
		text.Parent = tabule
		if moje then
			-- Tenky pruh XP do dalsi urovne vidi jen majitel
			local pruh = Instance.new("Frame")
			pruh.Name = "Xp"
			pruh.AnchorPoint = Vector2.new(0.5, 0)
			pruh.Position = UDim2.fromScale(0.5, 0.76)
			pruh.Size = UDim2.fromScale(0.5, 0.18)
			pruh.BackgroundColor3 = Sceny.TMAVA
			pruh.BorderSizePixel = 0
			pruh.Parent = tabule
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

local function zrusit(hrac: Player)
	local p = party[hrac]
	if p then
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
	local rameno = podoba(popis.id, MERITKO_RAMENO, faze, napis, hrac == ja)
	if zem and rameno then
		local novy: Parta = {
			hrac = hrac, podpis = podpis, zem = zem, rameno = rameno, videt = false, kresli = false,
			pos = Vector3.zero, smer = 0, krok = 0, jde = false, stojiOd = 0, vozi = false, zmena = 0,
			odkud = Vector3.zero, bezZeme = 0, trik = 0, trikOd = 0, pozdravil = 0, kDruhemu = nil,
			id = id, level = level, cekaXp = 0, cekaPred = nil,
			ospaly = false, dalsiCin = 0, zzz = 0, kam = nil, kamDo = 0, skokOd = 0, hracLeti = false,
			dluh = 0, tuli = nil, tuliOd = 0, tuliDo = 0,
		}
		if stary and stary.id == id then
			-- Tentyz mazlicek po povyseni: pokracuje tam, kde byl, a povyseni se oslavi, az bude videt
			novy.videt, novy.kresli = stary.videt, stary.kresli
			novy.pos, novy.smer, novy.krok, novy.jde = stary.pos, stary.smer, stary.krok, stary.jde
			novy.stojiOd = stary.stojiOd
			novy.vozi, novy.zmena, novy.odkud = stary.vozi, stary.zmena, stary.odkud
			novy.trik, novy.trikOd, novy.pozdravil = stary.trik, stary.trikOd, stary.pozdravil
			novy.tuli, novy.tuliOd, novy.tuliDo = stary.tuli, stary.tuliOd, stary.tuliDo
			novy.cekaXp = stary.cekaXp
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
	if p.hrac == ja then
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
	p.skokOd = ted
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

-- Nalada na zemi podle toho, jak dlouho uz stoji
local function nalada(p: Parta, ted: number): string?
	if p.trik ~= 0 then
		return if p.trik == 1 then "leti" else "radost"
	elseif ted - p.skokOd < SKOK_TRVA then
		return "leti"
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

local function vyskaZeme(bod: Vector3, odY: number): number?
	local zasah = workspace:Raycast(Vector3.new(bod.X, odY, bod.Z), Vector3.new(0, -12, 0), paprsek)
	return if zasah and zasah.Material ~= Enum.Material.Water then zasah.Position.Y else nil
end

local function pohnout(p: Parta, ted: number, dt: number, oko: Vector3)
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
		end
	elseif nahoru < 5 then
		p.hracLeti = false
	end

	-- Misto za hracem; kdyz je za nim zed, zustane pred ni
	local cil = kde - vpred * 3.4 + vpravo * 1.8
	-- Hladi ho nekdo? Prijde az k nemu a zustane u nej
	local tuli = if ted < p.tuliDo and not p.vozi then p.tuli else nil
	if tuli and tuli.Parent and p.kresli then
		local u = tuli:GetPivot().Position
		local od = (p.pos - u) * VODOROVNE
		cil = u + (if od.Magnitude > 0.1 then od.Unit else vpravo) * 2.3
		p.kDruhemu = Vector3.new(u.X, p.pos.Y + 1.5, u.Z)
	else
		tuli = nil
	end
	local zed = workspace:Raycast(kde, cil - kde, paprsek)
	if zed then
		cil = kde + (cil - kde).Unit * math.max(0, zed.Distance - 1)
	end
	if not p.kresli then
		p.pos = Vector3.new(cil.X, nohy, cil.Z)
		p.smer = math.atan2(-vpred.X, -vpred.Z)
		p.bezZeme = 0
		p.zmena = 0
	end

	local pod = vyskaZeme(if p.vozi then cil else p.pos, kde.Y + 1)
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
		p.stojiOd = ted
	else
		local kCili = (cil - p.pos) * VODOROVNE
		local dal = kCili.Magnitude
		if dal > 30 or math.abs(p.pos.Y - nohy) > 14 then
			p.pos = Vector3.new(cil.X, nohy, cil.Z)
			dal = 0
		end
		-- Rozbehne se, az kdyz se hrac vzdali, a dobehne az na misto
		if dal > 2.4 and (rychlost > 1 or dal > 6) or (tuli and dal > 0.6) then
			p.jde = true
			if p.ospaly then
				p.ospaly = false
				Pohyb.naladit(p.zem.model, "otrepe", 0.6)
			end
			p.dalsiCin = 0
		elseif dal < 0.4 then
			p.jde = false
		end
		if p.jde and dal > 0 then
			ujel = math.min(dal, math.max(8, dal * 4) * dt)
			p.pos += kCili.Unit * ujel
			chciSmer = math.atan2(-kCili.X, -kCili.Z)
			p.stojiOd = ted
			if not tuli then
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
		if p.jde and math.abs(y - p.pos.Y) > 0.7 and ted - p.skokOd > SKOK_TRVA then
			p.skokOd = ted
		end
		p.pos = Vector3.new(p.pos.X, p.pos.Y + (y - p.pos.Y) * math.min(1, dt * 14), p.pos.Z)
		local rozdil = (chciSmer - p.smer + math.pi) % (2 * math.pi) - math.pi
		p.smer += rozdil * math.min(1, dt * 8)
	end

	local podobaTed = if p.vozi then p.rameno else p.zem
	local jina = if p.vozi then p.zem else p.rameno
	local pozice = p.pos
	local u = (ted - p.zmena) / 0.35
	if u < 1 then
		pozice = p.odkud:Lerp(p.pos, u) + Vector3.new(0, 6 * u * (1 - u), 0)
	end
	local bezi = ujel > BEZI_OD * dt
	local poskok = if ujel > 0 then math.abs(math.sin(p.krok)) * (if bezi then 0.5 else 0.18) else 0
	local s = (ted - p.skokOd) / SKOK_TRVA
	local houpani = if bezi then 0.13 * math.cos(p.krok) else 0
	if s > 0 and s < 1 then
		-- Skok: nahoru cumakem vzhuru, dolu tlapkami napred
		poskok = 4 * s * (1 - s) * (if p.vozi then 0.6 else 2.7)
		houpani = 0.4 * math.cos(s * math.pi)
	end
	-- Pri hlazeni se naklani ze strany na stranu a opira se o ruku
	local naklon = 0
	if tuli and not p.jde then
		naklon = 0.13 * math.sin((ted - p.tuliOd) * 6.5) * math.clamp((p.tuliDo - ted) / 0.25, 0, 1)
	end
	podobaTed.model:PivotTo(CFrame.new(pozice + Vector3.new(0, poskok, 0)) * CFrame.Angles(0, p.smer, 0)
		* CFrame.Angles(houpani, 0, naklon) * pozaTriku(p, podobaTed.vyska, ted))
	jina.model.Parent = nil
	podobaTed.model.Parent = slozka
	p.kresli = true
	local kostra = podobaTed.kostra
	if kostra then
		p.krok += ujel / (1.85 * kostra.krok) * 0.35 -- mene kroku, nez odpovida draze: jinak nohy jen kmitaji
		local citi = nalada(p, ted)
		local vzdalenost = (oko - pozice).Magnitude
		-- Vlastni partak ma pohyby plynule i pri oddalene kamere
		Pohyb.zij(kostra, ted, p.krok, ujel > 0.001, if p.hrac == ja then vzdalenost * 0.6 else vzdalenost, citi,
			if p.jde or p.vozi then nil else p.kDruhemu or p.kam, bezi)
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
			-- Za chuzi jsou jen 4 XP (na urovni 1); za uklid, sklizen, vejce a vyhru vic: z toho ma radost
			if p.cekaXp > Pravidla.XP.chuze * 1.5 * (1 + Pravidla.XP_ZA_UROVEN * (p.level - 1)) then
				zaradovat(p, 1.2)
			end
			vyletet(p, Pravidla.zisk(p.cekaXp), Color3.fromRGB(140, 236, 255), 3, 0.8, 0.3)
			p.cekaXp = 0
		end
		local pred = p.cekaPred
		if p.kresli and pred then
			p.cekaPred = nil
			povysit(p, pred, ted)
		end
		local postava = hrac.Character
		p.videt = postava ~= nil and not scena and (postava:GetPivot().Position - kamera.CFrame.Position).Magnitude < DOHLED
			and not (hrac == ja and prvniOsoba and p.vozi) and not bojuje(hrac)
		if p.kresli and not p.vozi and not p.jde and ted - p.stojiOd > 1 and ted - p.pozdravil > POZDRAV_PO then
			for _, q in stojici do
				if (q.pos - p.pos).Magnitude < POZDRAV_DO and ted - q.pozdravil > POZDRAV_PO then
					p.pozdravil, q.pozdravil = ted, ted
					p.kDruhemu, q.kDruhemu = q.pos, p.pos
					trik(p, 3)
					trik(q, 3)
					break
				end
			end
			table.insert(stojici, p)
		end
	end
end

-- Vyhody vlastniho pohybu (voda, vzduch). Zaklad si pamatujeme pro kazdou postavu zvlast.
local zaklad: { [Humanoid]: { chuze: number, sila: number, vyska: number } } = setmetatable({}, { __mode = "k" }) :: any
local function vyhody()
	local postava = ja.Character
	local clovek = postava and postava:FindFirstChildOfClass("Humanoid")
	if not postava or not clovek then
		return
	end
	local z = zaklad[clovek]
	if not z then
		z = { chuze = clovek.WalkSpeed, sila = clovek.JumpPower, vyska = clovek.JumpHeight }
		zaklad[clovek] = z
	end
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
		if p.kresli and not p.vozi and not p.jde and p.trik == 0 and ted - p.stojiOd > (if prednost then 0.3 else 1.8) then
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

-- Partak hrace se zaraduje (splnene prani)
function Partak.zaraduj(hrac: Player, doba: number)
	local p = party[hrac]
	if p then
		zaradovat(p, doba)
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

	Sit.zprava("Partak").OnClientEvent:Connect(function(hrac: Player, co: string, cislo: number)
		local p = party[hrac]
		if not p then
			return
		elseif co == "xp" then
			p.cekaXp += cislo
		elseif co == "krmeni" then
			trik(p, 3)
			Pohyb.naladit(if p.vozi then p.rameno.model else p.zem.model, "zvyka", 0.8)
			Pohyb.naladit(if p.vozi then p.rameno.model else p.zem.model, "oblizne", 1, TRIK_TRVA)
			if hrac == ja then
				p.cekaXp += cislo
				Zvuky.hrat("krmeni")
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

	-- Ohnivy partak: vyzvu k uklidu staci drzet kratsi dobu (server ji overuje v Systems/Uklid)
	local puvodni: { [ProximityPrompt]: number } = setmetatable({}, { __mode = "k" }) :: any
	ProximityPromptService.PromptShown:Connect(function(vyzva: ProximityPrompt)
		local prekazka = vyzva.Parent and vyzva.Parent.Parent
		local kroku = prekazka and prekazka:GetAttribute("Kroku")
		if vyzva.Name == "Work" and typeof(kroku) == "number" and kroku > 0 then
			local doba = puvodni[vyzva] or vyzva.HoldDuration
			puvodni[vyzva] = doba
			vyzva.HoldDuration = doba - Pravidla.OHEN_SEKUND * Pravidla.sila(ja:GetAttribute("PartakDruh"), "Ohen") / kroku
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
			-- Cizi partaci v dalce se hybou jen dvacetkrat za sekundu (kazdy krok jsou dva paprsky a cely postoj)
			p.dluh += dt
			if p.hrac == ja or not p.kresli or p.dluh >= 0.05 or (p.pos - oko).Magnitude < 55 then
				pohnout(p, ted, math.min(p.dluh, 0.1), oko)
				p.dluh = 0
			end
		end
	end)
end

return Partak
