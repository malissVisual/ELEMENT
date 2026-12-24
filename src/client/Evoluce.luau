--!strict
-- Promena mazlicka do dalsi faze (Baby > Junior > Adult > Max), nejsilnejsi chvile hry (autor 24. 12.: "udelej to
-- brutalni"). Casova osa je v client/EvoluceKostky (CAS), stejna ve svete i na jevisti okna krmeni:
--   predzvest   obraz ztmavne, mazlicek se chveje, kostky kolem se zvedaji ze zeme
--   nabijeni    slozi se kokon v barvach zivlu, energie se stahuje dovnitr, kamera se blizi, ton stoupa
--   ticho       vsechno stoji, zustane svetla silueta stare podoby a preroste v novou
--   vybuch      kokon se rozleti, razova vlna a efekt podle zivlu
--   odhaleni    nova podoba dopadne vlastni vahou: junior skace radosti, dospely se vztyci
-- Majitel to ve svete vidi jako kratky film (Sceny.film), ostatni bez filmu, s mene kostkami a kratsi.
-- Jen na pohled: o urovni rozhodl server. Skutecneho partaka po tu dobu schova Controllers/Partak. Ve vybehu
-- ma mazlicek svou scenu Controllers/Krmeni.
-- Dokud je okno krmeni otevrene, promena ve svete bezi bez filmu a bez zvuku (tise), at kamera hraci okno
-- nezavre a nehraje se dvakrat.
-- Blikani: kazda silueta zesvetla jednou a pohasne jednou, pres obrazovku jde jedine slabe rozjasneni.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Boj = require(ReplicatedStorage.Shared.Boj)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Texty = require(ReplicatedStorage.Shared.Texty)
local EvoluceKarta = require(script.Parent.EvoluceKarta)
local EvoluceKostky = require(script.Parent.EvoluceKostky)
local Kvalita = require(script.Parent.Kvalita)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local TreninkMazlicka = require(script.Parent.TreninkMazlicka)
local Sceny = require(script.Parent.Sceny)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local Evoluce = {}

local CAS = EvoluceKostky.CAS
local LET = CAS.DOPAD - CAS.VYBUCH
local HOST_KONEC = CAS.DOPAD + 1.7 -- bez filmu staci kratsi predvadeni
local POLE = 45
local SKLON = math.rad(14)
local BILA = Color3.fromRGB(255, 252, 236)

export type Popis = {
	misto: Vector3, -- zem pod partakem
	druh: Druhy.Druh,
	pred: number, -- uroven predtim a potom
	level: number,
	krokPred: number, -- velikost kostky modelu predtim a potom (StudsPets.create)
	krok: number,
	moje: boolean,
	konec: () -> (), -- zavola se prave jednou
}

Evoluce.NEJDELE = CAS.KONEC + 2

-- Okno krmeni je otevrene: promeny ve svete nesmi vzit kameru ani hrat zvuky
local potichu = false
function Evoluce.tise(ano: boolean)
	potichu = ano
end
function Evoluce.jeTise(): boolean
	return potichu
end

-- Odkud se divat: co nejbliz soucasnemu pohledu, ale tak, aby v ceste nic nestalo
local function vybratSmer(stred: Vector3, dal: number): Vector3
	local kamera = workspace.CurrentCamera
	local k = if kamera then (kamera.CFrame.Position - stred) * Vector3.new(1, 0, 1) else Vector3.zAxis
	k = if k.Magnitude > 0.5 then k.Unit else Vector3.zAxis
	local filtr = RaycastParams.new()
	local mimo: { Instance } = {}
	for _, kdo in Players:GetPlayers() do
		-- Vlastni postava v ceste vadi: jinak by film ukazoval zada hrace
		if kdo.Character and kdo ~= Players.LocalPlayer then
			table.insert(mimo, kdo.Character)
		end
	end
	filtr.FilterDescendantsInstances = mimo
	-- Hrac nesmi stat ani za mazlickem: zabiral by mu pozadi. Kdyz to jinak nejde, staci volna cesta.
	local postava = Players.LocalPlayer.Character
	local kHraci = if postava then (postava:GetPivot().Position - stred) * Vector3.new(1, 0, 1) else Vector3.zero
	local blizko = kHraci.Magnitude > 0.1 and kHraci.Magnitude < 9
	local nouzovy: Vector3? = nil
	for _, stupne in { 0, 30, -30, 60, -60, 90, -90, 120, -120, 150, -150, 180 } do
		local smer = CFrame.Angles(0, math.rad(stupne), 0):VectorToWorldSpace(k)
		local ke = smer * dal * math.cos(SKLON) + Vector3.new(0, dal * math.sin(SKLON), 0)
		if not workspace:Raycast(stred, ke * 1.1, filtr) then
			if not blizko or -smer:Dot(kHraci.Unit) < 0.45 then
				return smer
			end
			nouzovy = nouzovy or smer
		end
	end
	if nouzovy then
		return nouzovy
	end
	return k
end

-- Napis nad promenenym mazlickem pro toho, kdo nema film
local function napis(misto: Vector3, text: string)
	local kotva = Sceny.kotva(workspace, "EvolveText", misto, 2)
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(7, 1.1)
	tabule.MaxDistance = 90
	tabule.Parent = kotva
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = Sceny.FONT
	t.TextScaled = true
	t.TextColor3 = Sceny.ZLATA
	t.TextStrokeColor3 = Sceny.TMAVA
	t.TextStrokeTransparency = 0.1
	t.Text = text
	t.Parent = tabule
	TweenService:Create(tabule, TweenInfo.new(1.8), { StudsOffset = Vector3.new(0, 1.6, 0) }):Play()
end

---------------------------------------------------------------------------------------------------
-- Spolecne pro svet i jeviste: tela obou podob, kostky a zvuky podle casu
---------------------------------------------------------------------------------------------------

type Odstin = { dil: BasePart, barva: Color3, material: Enum.Material, textura: string }

local function odstiny(model: Model): { Odstin }
	local seznam: { Odstin } = {}
	for _, dil in model:GetChildren() do
		if dil:IsA("BasePart") then
			table.insert(seznam, { dil = dil, barva = dil.Color, material = dil.Material, textura = if dil:IsA("MeshPart") then dil.TextureID else "" })
		end
	end
	return seznam
end

-- sila 0 = vlastni barvy, 1 = cista svetla silueta
local function rozsvitit(seznam: { Odstin }, sila: number)
	for _, o in seznam do
		o.dil.Color = o.barva:Lerp(BILA, sila)
		o.dil.Material = if sila > 0.55 then Enum.Material.Neon else o.material
		if o.textura ~= "" then
			-- Textura by svetlo prekryla: pri rozzareni zustane jen barva dilu
			local textura = if sila > 0.2 then "" else o.textura
			local sit = o.dil :: MeshPart
			if sit.TextureID ~= textura then sit.TextureID = textura end
		end
	end
end

type Zvuk = { t: number, jmeno: string, vyska: number }
local function zvukyPromeny(faze: number): { Zvuk }
	local z: { Zvuk } = {
		{ t = 0, jmeno = "uderSilny", vyska = 0.45 }, -- dva udery srdce
		{ t = 0.5, jmeno = "uderSilny", vyska = 0.52 },
		{ t = CAS.NABITI, jmeno = "krizeni", vyska = 0.7 },
	}
	-- Kostky kokonu cvakaji cim dal rychleji a vys
	local t = CAS.NABITI
	while t < CAS.TICHO - 0.05 do
		local s = (t - CAS.NABITI) / (CAS.TICHO - CAS.NABITI)
		table.insert(z, { t = t, jmeno = "plod", vyska = 0.55 + 1.5 * s })
		t += 0.25 - 0.16 * s
	end
	table.insert(z, { t = CAS.VYBUCH, jmeno = "rust", vyska = 1 })
	table.insert(z, { t = CAS.VYBUCH, jmeno = "lihnuti", vyska = 0.85 })
	table.insert(z, { t = CAS.VYBUCH, jmeno = "uder", vyska = 0.45 })
	table.insert(z, { t = CAS.DOPAD, jmeno = "uderSilny", vyska = if faze >= 3 then 0.5 else 0.8 })
	table.insert(z, { t = CAS.DOPAD + 0.12, jmeno = "vyhra", vyska = if faze >= 3 then 1 else 1.25 })
	return z
end

-- Jak se nova podoba predvede. d = sekundy od dopadu. Vraci pozu, vyskok (nasobek vysky), otoceni a zmacknuti tela.
local function predvest(faze: number, d: number, klid: boolean): (Pohyb.Poza, number, number, number)
	local dospely = faze >= 3
	local mira = if d < 0.3 then 1 - (if dospely then 0.2 else 0.28) * math.sin(d / 0.3 * math.pi) else 1
	local prikrceny: Pohyb.Poza = { hlava = Vector3.new(-14, 0, 0), telo = -10, oci = "mrk", kridla = -12 }
	if dospely then
		-- Tezce dosedne, chvili zustane u zeme, pak se pomalu vztyci a zarve
		local hrdy: Pohyb.Poza = { hlava = Vector3.new(12, 0, 0), telo = 7, kridla = 30 + 3 * math.sin(d * 3), ocas = 10 * math.sin(d * 2.4) }
		if d < 0.9 then
			return Pohyb.mezi(prikrceny, hrdy, Sceny.hladce((d - 0.3) / 0.6)), 0, 0, mira
		elseif d < 1.7 then
			return Pohyb.mezi(hrdy, Pohyb.nalada("rev", d - 0.9), math.min(1, (d - 0.9) / 0.12)), 0, 0, 1
		end
		return Pohyb.mezi(Pohyb.nalada("rev", 0.8), hrdy, math.min(1, (d - 1.7) / 0.25)), 0, 0, 1
	end
	if d < 0.26 then
		return prikrceny, 0, 0, mira
	end
	local n = (d - 0.26) / 0.48 -- tri skoky, druhy s otockou
	if n < 3 then
		local skok = math.sin(n % 1 * math.pi) * (0.32 - 0.07 * math.floor(n))
		local otocka = if n >= 1 and n < 2 and not klid then Sceny.hladce(n - 1) * 2 * math.pi else 0
		return Pohyb.nalada("radost", d), if klid then skok * 0.4 else skok, otocka, mira
	end
	return Pohyb.mezi(Pohyb.nalada("radost", d), Pohyb.nalada("mava", d), math.min(1, (n - 3) / 0.5)), 0, 0, 1
end

-- Jak vysoko je nova podoba mezi vybuchem a dopadem (nasobek jeji vysky): vybuch ji vynese, nahore se na okamzik
-- zastavi a pak tezce spadne
local function vyskaLetu(t: number, klid: boolean): number
	local x = math.clamp((t - CAS.VYBUCH) / LET, 0, 1)
	local vrch = if klid then 0.28 else 0.42
	return if x < 0.6 then 0.2 + (vrch - 0.2) * Sceny.ven(x / 0.6) else vrch * (1 - ((x - 0.6) / 0.4) ^ 2)
end

type Vstup = {
	rodic: Instance, -- kostky
	tela: Instance, -- modely obou podob
	zaklad: CFrame, -- zem pod mazlickem, celem (-Z) ke kamere
	druh: Druhy.Druh,
	faze: number,
	stary: Scenka.Herec,
	novy: Scenka.Herec,
	podil: number,
	klid: boolean,
	zvuk: boolean,
	vybuch: (vcas: boolean) -> (), -- vcas = false po preskoceni, bez jisker
	dopad: () -> (),
}
type Predstaveni = { krok: (t: number) -> (), ztichnout: () -> (), znicit: () -> () }

local function predstaveni(v: Vstup): Predstaveni
	local stary, novy = v.stary, v.novy
	local stareBarvy, noveBarvy = odstiny(stary.model), odstiny(novy.model)
	local staraMira, novaMira = stary.model:GetScale(), novy.model:GetScale()
	local pomer = math.clamp(stary.vyska / novy.vyska, 0.2, 1)
	local kostky = EvoluceKostky.nove({
		rodic = v.rodic, zaklad = v.zaklad, elementy = v.druh.elementy, podil = v.podil, klid = v.klid,
		vyskaPred = stary.vyska, vyskaPo = novy.vyska, polomerPred = stary.polomer, polomerPo = novy.polomer,
	})
	rozsvitit(noveBarvy, 1)
	stary.model.Parent, novy.model.Parent = nil, nil

	local zvuky = zvukyPromeny(v.faze)
	local dalsiZvuk = 1
	local zahrano: { [string]: boolean } = {}
	local function ztichnout()
		for jmeno in zahrano do
			Zvuky.zastavit(jmeno)
		end
		table.clear(zahrano)
	end
	local ticho, vybuchl, dopadl, znicene = false, false, false, false
	local svetloStare, svetloNove = -1, 1

	local function krok(t: number)
		if znicene then
			return
		end
		if t >= CAS.TICHO and not ticho then
			ticho = true
			ztichnout()
		end
		while v.zvuk and dalsiZvuk <= #zvuky and t >= zvuky[dalsiZvuk].t do
			local z = zvuky[dalsiZvuk]
			dalsiZvuk += 1
			if t - z.t < 0.2 then -- preskocene uz nehraji
				zahrano[z.jmeno] = true
				Zvuky.hrat(z.jmeno, z.vyska)
			end
		end
		kostky.krok(t)

		local rust = EvoluceKostky.rust(t)
		local vidStary, vidNovy = t < CAS.VYBUCH and rust < 0.5, t >= CAS.VYBUCH or rust > 0.12
		stary.model.Parent = if vidStary then v.tela else nil
		novy.model.Parent = if vidNovy then v.tela else nil
		if t < CAS.VYBUCH then
			local u = math.clamp(t / CAS.NABITI, 0, 1)
			local s = math.clamp((t - CAS.NABITI) / (CAS.TICHO - CAS.NABITI), 0, 1)
			local tres = if v.klid or t >= CAS.TICHO then 0 else stary.vyska * (0.01 * u + 0.018 * s) * math.sin(t * 55)
			local kde = v.zaklad * CFrame.new(tres, EvoluceKostky.vznos(t, stary.vyska, novy.vyska), 0)
			-- V tichu se nehybe ani poza
			local ted = math.min(t, CAS.TICHO)
			local poza = Pohyb.mezi(Pohyb.nalada("klid", ted), Pohyb.nalada("premena", ted), u)
			if vidStary then
				local svetlo = Sceny.hladce((t - 0.4) / (CAS.TICHO - 0.5))
				if svetlo ~= svetloStare then
					svetloStare = svetlo
					rozsvitit(stareBarvy, svetlo)
				end
				if rust > 0 then
					stary.model:ScaleTo(staraMira * (1 + 0.3 * rust))
				end
				Scenka.hrej(stary, kde, poza)
			end
			if vidNovy then
				novy.model:ScaleTo(novaMira * (pomer + (1 - pomer) * rust))
				Scenka.hrej(novy, kde, poza)
			end
			return
		end
		if not vybuchl then
			vybuchl = true
			novy.model:ScaleTo(novaMira)
			v.vybuch(t - CAS.VYBUCH < 0.3)
		end
		if t >= CAS.DOPAD and not dopadl then
			dopadl = true
			v.dopad()
		end
		local svetlo = math.clamp(1 - (t - CAS.VYBUCH) / 0.55, 0, 1)
		if svetlo ~= svetloNove then
			svetloNove = svetlo
			rozsvitit(noveBarvy, svetlo)
		end
		local kde: CFrame, mira: number
		if t < CAS.DOPAD then
			local x = (t - CAS.VYBUCH) / LET
			kde, mira = v.zaklad * CFrame.new(0, vyskaLetu(t, v.klid) * novy.vyska, 0), 1 + 0.1 * math.max(0, x - 0.6) / 0.4
			Scenka.hrej(novy, kde, Pohyb.mezi(Pohyb.nalada("premena", 0.5), Pohyb.nalada("leti", t), math.min(1, x * 2)))
		else
			local poza, skok, otocka, zmacknuti = predvest(v.faze, t - CAS.DOPAD, v.klid)
			kde, mira = v.zaklad * CFrame.new(0, skok * novy.vyska, 0) * CFrame.Angles(0, otocka, 0), zmacknuti
			Scenka.hrej(novy, kde, poza)
		end
		Scenka.zmacknout(novy, kde, mira)
	end

	return {
		krok = krok,
		ztichnout = ztichnout,
		znicit = function()
			if znicene then
				return
			end
			znicene = true
			ztichnout()
			kostky.znicit()
			stary.model:Destroy()
			novy.model:Destroy()
		end,
	}
end

-- Jak moc je obraz ztmaveny (0 az 1): od predzvesti do vybuchu
local function tma(t: number): number
	return if t < CAS.VYBUCH then Sceny.hladce(t / 0.7) else 1 - Sceny.ven((t - CAS.VYBUCH) / 0.45)
end

-- Kamera spolecna pro film i jeviste. plny = vyska obrazu ve studech, do ktere se nova podoba pohodlne vejde.
-- Vraci vysku bodu, na ktery se diva, vysku obrazu, sklon a otoceni.
local function zaber(t: number, stary: Scenka.Herec, novy: Scenka.Herec, faze: number, plny: number, klid: boolean): (number, number, number, number)
	local rust = EvoluceKostky.rust(t)
	if t >= CAS.VYBUCH then
		rust = 1
	end
	local bod = stary.vyska + (novy.vyska - stary.vyska) * rust
	if t < CAS.VYBUCH then
		bod = bod * 0.5 + EvoluceKostky.vznos(t, stary.vyska, novy.vyska)
	else
		bod *= 0.5 + 0.9 * vyskaLetu(t, klid) -- za letem kamera zustane kousek pozadu
	end
	if klid then
		return novy.vyska * 0.5, plny * 1.05, SKLON, 0
	end
	local r, v = EvoluceKostky.kokon(stary.vyska, stary.polomer)
	local blizko = math.clamp(math.max(v * 1.5, r * 2.8) / plny, 0.4, 1)
	local vTichu = blizko + math.max(0, novy.vyska * 1.45 / plny - blizko) * rust
	local kolik: number
	if t < CAS.TICHO then
		kolik = 0.9 + (blizko - 0.9) * Sceny.hladce(t / CAS.TICHO)
	elseif t < CAS.VYBUCH then
		kolik = vTichu * (1 - 0.05 * (t - CAS.TICHO) / (CAS.VYBUCH - CAS.TICHO))
	else
		local od = vTichu * 0.95
		kolik = od + (1.1 - od) * Sceny.ven((t - CAS.VYBUCH) / 0.4) - 0.14 * Sceny.hladce((t - CAS.DOPAD) / 1.8)
	end
	-- Na dospeleho se kamera diva skoro zespodu
	local sklon = SKLON + (math.rad(if faze >= 3 then 5 else 11) - SKLON) * Sceny.hladce((t - CAS.VYBUCH) / 1.4)
	local uhel = if t < CAS.VYBUCH then math.rad(-16) * (1 - Sceny.hladce(t / CAS.VYBUCH)) else math.rad(12) * Sceny.hladce((t - CAS.DOPAD) / 2.4)
	return bod, plny * kolik, sklon, uhel
end

---------------------------------------------------------------------------------------------------
-- Ve svete
---------------------------------------------------------------------------------------------------

-- Model ze StudsPets postaveny v pocatku, zmereny tak, jak opravdu je
local function herec(id: string, krok: number, faze: number): Scenka.Herec?
	local model = StudsPets.create(id, CFrame.identity, krok, faze)
	if not model then
		return nil
	end
	local stred, rozmery = model:GetBoundingBox()
	return { model = model, figurka = Pohyb.figurka(model), vyska = math.max(0.1, stred.Position.Y + rozmery.Y / 2), polomer = math.max(rozmery.X, rozmery.Z) / 2, rozmery = nil }
end

-- Prehraje promenu. false = model se nepovedl postavit, volajici si povyseni oslavi sam.
function Evoluce.prehrat(p: Popis): boolean
	local fazePred, faze = Druhy.faze(p.pred), Druhy.faze(p.level)
	local moje = p.moje and not potichu
	-- Partak je vzdy mazlicek z atributu PartakId; u ciziho hrace se srovnani neukazuje
	local partak = if moje then Players.LocalPlayer:GetAttribute("PartakId") else nil
	local trenink = if typeof(partak) == "number" then TreninkMazlicka.stupne(partak) else nil
	local stary, novy = herec(p.druh.id, p.krokPred, fazePred), herec(p.druh.id, p.krok, faze)
	if not stary or not novy then
		if stary then
			stary.model:Destroy()
		end
		if novy then
			novy.model:Destroy()
		end
		return false
	end
	local klid = Kvalita.klid()
	local paleta = EvoluceKostky.PALETA[p.druh.elementy[1]]
	local velky = math.max(stary.vyska, novy.vyska)
	local plny = math.max(novy.vyska / 0.42, novy.polomer * 2 / 0.8)
	local naStud = 1 / (2 * math.tan(math.rad(POLE / 2)))
	local smer = vybratSmer(p.misto + Vector3.new(0, velky * 0.6, 0), plny * naStud)
	local zaklad = CFrame.lookAt(p.misto, p.misto + smer) -- celem ke kamere

	local slozka = Instance.new("Folder")
	slozka.Name = "Evolution"
	local tela = Instance.new("Model")
	tela.Name = "Bodies"
	tela.Parent = slozka
	local obrys = Instance.new("Highlight")
	obrys.Name = "Glow"
	obrys.FillTransparency = 1
	obrys.OutlineColor = paleta.svetla
	obrys.OutlineTransparency = 1
	obrys.DepthMode = Enum.HighlightDepthMode.Occluded
	obrys.Adornee = tela
	obrys.Parent = slozka
	local kotva = Sceny.kotva(slozka, "Light", p.misto + Vector3.new(0, velky * 0.6, 0))
	local svetlo = Instance.new("PointLight")
	svetlo.Color = paleta.svetla
	svetlo.Range = math.clamp(velky * 6, 8, 40)
	svetlo.Brightness = 0
	svetlo.Shadows = false
	svetlo.Parent = kotva
	slozka.Parent = workspace

	-- Vlastni promena naplno, cizi z poloviny; za otevrenym oknem krmeni ji skoro neni videt
	local podil = Kvalita.podil() * (if moje then 1 elseif p.moje then 0.3 else 0.5)
	local hodiny = 0
	local hotovo = false
	local odchodOd: number? = nil -- film skoncil, model pocka, nez se kamera vrati k hraci
	local film: Sceny.Film? = nil
	local karta: Frame? = nil
	local spojeni: RBXScriptConnection? = nil
	local stmavnuti: ColorCorrectionEffect? = nil

	local function otrast(sila: number)
		if not klid then
			Sceny.otrast(film, sila)
		end
	end
	local hra = predstaveni({
		rodic = slozka, tela = tela, zaklad = zaklad, druh = p.druh, faze = faze, stary = stary, novy = novy,
		podil = podil, klid = klid, zvuk = moje,
		vybuch = function(vcas: boolean)
			if not vcas then
				return
			end
			local stred = p.misto + Vector3.new(0, novy.vyska * 0.6, 0)
			local druhy = EvoluceKostky.PALETA[p.druh.elementy[#p.druh.elementy]]
			Sceny.castice("EvolveStars", stred, {
				barva = paleta.svetla, barva2 = druhy.hlavni, pocet = math.ceil(36 * podil), velikost = velky * 0.2,
				rychlost = NumberRange.new(velky * 3, velky * 6), zivot = NumberRange.new(0.6, 1.1), rozptyl = 180, tiha = velky * 5,
			})
			otrast(math.min(0.35, velky * 0.1))
			if not klid then
				Sceny.zablesk(film, 0.3, 0.4, paleta.svetla)
			end
		end,
		dopad = function()
			Sceny.castice("EvolveDust", p.misto + Vector3.new(0, 0.3, 0), {
				barva = Color3.fromRGB(232, 226, 214), barva2 = Color3.fromRGB(190, 182, 170), pocet = math.ceil(26 * podil), velikost = velky * 0.22,
				rychlost = NumberRange.new(velky * 3, velky * 4), zivot = NumberRange.new(0.45, 0.7), rozptyl = 0, tiha = 0, brzda = 3, kolem = true,
			})
			otrast(math.min(0.4, velky * (if faze >= 3 then 0.12 else 0.07)))
			local f = film
			if f then
				Sceny.napsat(f, {
					maly = Texty.vyrostl(p.druh.jmeno, faze),
					velky = string.upper(Texty.FAZE[faze] or ""),
					barva = paleta.svetla,
					srovnani = {
						{ klic = "Souboj", popis = Texty.VYROSTL_SILA, od = Boj.bojovnik(p.druh, p.pred, nil, trenink).sila, na = Boj.bojovnik(p.druh, p.level, nil, trenink).sila },
						{ klic = "Zlato", popis = Texty.VYROSTL_ZLATO, od = Druhy.prijem(p.druh, p.pred, trenink), na = Druhy.prijem(p.druh, p.level, trenink) },
					},
				})
				-- Vlevo nad napisem, mazlicek uprostred zustane volny
				karta = EvoluceKarta.podoby(f.platno, 0, -120, 176, 140, p.druh, fazePred, faze, stary.vyska / novy.vyska)
			else
				napis(p.misto + Vector3.new(0, novy.vyska + 1.2, 0), `{Texty.VYROSTL} {Texty.FAZE[faze]}`)
			end
		end,
	})

	-- Jen to, co patri filmu: smi se volat opakovane
	local function uklidFilm()
		if karta then
			karta:Destroy()
			karta = nil
		end
		if stmavnuti then
			stmavnuti:Destroy()
			stmavnuti = nil
		end
	end
	local function skoncit()
		if hotovo then
			return
		end
		hotovo = true
		if spojeni then
			spojeni:Disconnect()
		end
		uklidFilm()
		hra.znicit()
		slozka:Destroy()
		p.konec()
	end

	local function krok(dt: number)
		hodiny += dt * Sceny.rychlost("PetCareSpeed")
		local t = hodiny
		if odchodOd and t >= odchodOd or not odchodOd and t >= (if film then CAS.KONEC + 1.5 elseif moje then CAS.KONEC else HOST_KONEC) then
			skoncit()
			return
		end
		hra.krok(t)
		local nabito = math.clamp((t - CAS.NABITI) / (CAS.TICHO - CAS.NABITI), 0, 1)
		local dohasina = if t < CAS.VYBUCH then 1 else math.clamp(1 - (t - CAS.VYBUCH) / 0.8, 0, 1)
		obrys.OutlineTransparency = 1 - nabito * dohasina
		svetlo.Brightness = 3 * nabito * dohasina
		if stmavnuti then
			local n = tma(t)
			stmavnuti.Brightness = -0.14 * n
			stmavnuti.Saturation = -0.3 * n
		end
	end

	if moje then
		film = Sceny.film({
			jmeno = "GrowScene",
			vaha = 3,
			atribut = "PetCareSpeed",
			nejdele = 12,
			najezd = 0.7,
			ostrost = 14,
			vratitOkno = true,
			zaber = function(): (CFrame?, number?, Vector3?)
				if hotovo or hodiny >= CAS.KONEC - 0.45 then
					return nil -- zbytek casu patri navratu kamery
				end
				local bod, obraz, sklon, uhel = zaber(hodiny, stary, novy, faze, plny, klid)
				local stred = p.misto + Vector3.new(0, bod, 0)
				local kam = CFrame.Angles(0, uhel, 0):VectorToWorldSpace(smer)
				local kde = stred + (kam * math.cos(sklon) + Vector3.new(0, math.sin(sklon), 0)) * obraz * naStud
				return CFrame.lookAt(kde, stred - Vector3.new(0, obraz * 0.06, 0)), POLE, stred
			end,
			konec = function()
				-- Vola se, jeste nez se kamera vrati. Po preskoceni je nova podoba hned videt.
				film = nil
				uklidFilm()
				if hodiny < CAS.DOPAD then
					hra.ztichnout()
					hodiny = CAS.DOPAD
				end
				odchodOd = hodiny + 0.75
			end,
		})
		local kamera = workspace.CurrentCamera
		if film and kamera then
			local efekt = Instance.new("ColorCorrectionEffect")
			efekt.Name = "EvolveDim"
			efekt.Parent = kamera
			stmavnuti = efekt
		end
	end
	if not hotovo then
		spojeni = RunService.Heartbeat:Connect(krok)
	end
	return true
end

---------------------------------------------------------------------------------------------------
-- Na jevisti okna krmeni (ViewportFrame). Jeviste kresli KrmeniScena, sem patri jen promena; co ma jeviste
-- samo udelat s kamerou a svetlem, je v `obraz`.
---------------------------------------------------------------------------------------------------

export type PopisJeviste = {
	rodic: Instance, -- ViewportFrame
	druh: Druhy.Druh,
	pred: number, -- uroven predtim a potom
	level: number,
	vyskaPred: number, -- jak velky je mazlicek na jevisti predtim a potom (studu)
	vyskaPo: number,
	kamera: CFrame, -- odkud se jeviste diva samo na starou podobu
	kameraPo: CFrame, -- a na novou: tam se pohled na konci vrati
	pole: number,
	vybuch: () -> (), -- nova podoba je poprve videt
	dopad: () -> (), -- stoji na zemi, cas na jmeno a srovnani
}
export type Obraz = {
	kamera: CFrame,
	tma: number, -- 0 az 1
	nabito: number, -- 0 az 1, energie se stahuje k mazlickovi
	stin: number, -- polomer mazlicka, ktery je zrovna videt
}
export type NaJevisti = {
	obraz: Obraz,
	krok: (dt: number) -> boolean, -- volat kazdy snimek, true = dohrano a uklizeno
	preskocit: () -> (), -- poprve k odhaleni nove podoby, podruhe na konec
	zrusit: () -> (),
}

function Evoluce.naJevisti(p: PopisJeviste): NaJevisti?
	local fazePred, faze = Druhy.faze(p.pred), Druhy.faze(p.level)
	local stary = Scenka.tvor(p.rodic, p.druh.id, fazePred, p.vyskaPred)
	local novy = Scenka.tvor(p.rodic, p.druh.id, faze, p.vyskaPo)
	if not stary or not novy then
		if stary then
			stary.model:Destroy()
		end
		if novy then
			novy.model:Destroy()
		end
		return nil
	end
	local klid = Kvalita.klid()
	local plny = math.max(p.vyskaPo / 0.58, novy.polomer * 2 / 0.8)
	local obraz: Obraz = { kamera = p.kamera, tma = 0, nabito = 0, stin = stary.polomer }
	local hra = predstaveni({
		rodic = p.rodic, tela = p.rodic, zaklad = CFrame.identity, druh = p.druh, faze = faze, stary = stary, novy = novy,
		podil = Kvalita.podil(), klid = klid, zvuk = true,
		vybuch = function()
			p.vybuch()
		end,
		dopad = p.dopad,
	})
	local cas = 0
	local hotovo = false
	local function zrusit()
		hotovo = true
		hra.znicit()
	end
	local NAVRAT = 0.6 -- tak dlouho pred koncem se kamera vraci na sve misto
	return {
		obraz = obraz,
		krok = function(dt: number): boolean
			if hotovo then
				return true
			end
			cas += dt
			local t = cas
			if t >= CAS.KONEC then
				zrusit()
				return true
			end
			hra.krok(t)
			if hotovo then
				return true -- oslava okno zavrela
			end
			obraz.tma = tma(t)
			obraz.nabito = math.clamp((t - CAS.NABITI) / 0.9, 0, 1)
			obraz.stin = if t < CAS.VYBUCH then stary.polomer else novy.polomer
			if klid then
				-- Kamera stoji. Od dospeleho jen kousek dal, at se pri letu vejde cely.
				obraz.kamera = if faze >= 3 then p.kameraPo * CFrame.new(0, 0.5, 4.5) else p.kameraPo
				return false
			end
			local bod, vyskaObrazu, sklon, uhel = zaber(t, stary, novy, faze, plny, false)
			local dal = vyskaObrazu / (2 * math.tan(math.rad(p.pole / 2)))
			local stred = Vector3.new(0, bod, 0)
			local kam = CFrame.Angles(0, uhel, 0):VectorToWorldSpace(Vector3.new(0, math.sin(sklon), -math.cos(sklon)))
			local cil = CFrame.lookAt(stred + kam * dal, stred - Vector3.new(0, vyskaObrazu * 0.07, 0))
			local u = math.min(Sceny.hladce(t / 0.8), 1 - Sceny.hladce((t - CAS.KONEC + NAVRAT) / NAVRAT))
			local otres = 0
			for _, uder in { { CAS.VYBUCH, 0.14 }, { CAS.DOPAD, if faze >= 3 then 0.2 else 0.1 } } do
				if t >= uder[1] then
					otres = math.max(otres, uder[2] * math.exp(-6 * (t - uder[1])))
				end
			end
			obraz.kamera = (if t < CAS.VYBUCH then p.kamera else p.kameraPo):Lerp(cil, u) * CFrame.new(otres * math.sin(t * 61), otres * math.sin(t * 73 + 1), 0)
			return false
		end,
		preskocit = function()
			if cas < 1.2 then
				return -- klepnuti jeste patrilo hazeni
			elseif cas < CAS.DOPAD then
				hra.ztichnout()
				cas = CAS.DOPAD
			elseif cas > CAS.DOPAD + 0.5 then
				cas = math.max(cas, CAS.KONEC - NAVRAT)
			end
		end,
		zrusit = zrusit,
	}
end

return Evoluce
