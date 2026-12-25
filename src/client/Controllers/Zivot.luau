--!strict
-- Zivot sveta (zadani autora 20. 12.: vizualni stranka). Drobny pohyb, ktery dela ostrov zivym:
-- motyli u kvetin, racci krouzici nad ostrovem, kde hrac stoji, a obcas rybka, ktera vyskoci z more u brehu.
-- Vecer motyli a racci zmizi a rano se vrati (Controllers/DenNoc), v noci zustava rybka.
-- Vsechno je jen na pohled a jen u tohoto hrace: dily vznikaji na klientovi, s nicim nekoliduji,
-- nic se neposila na server a nic se necte ze vstupu.
--
-- Rozpocet: nejvys 33 dilu (6 motylu po 3, 3 racci po 3, rybka 2 + 4 kapky) v jedne slozce
-- workspace.Wildlife a jedno spojeni (PreRender). Bez postavy se vsechno uklidi a smycka jen ceka.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local DenNoc = require(script.Parent.DenNoc)

local Zivot = {}

local rgb = Color3.fromRGB
local hrac = Players.LocalPlayer
local nahoda = Random.new()

local DOHLED = 120 -- dal od kamery nic nezije
local PREHLED = 2 -- jak casto se hledaji kvetiny a ostrov pod hracem (sekundy)
local MOTYLU = 6
local RACKU = 3
local KAPEK = 4
local TIHA = 30 -- pro skok rybky (study za sekundu na druhou)
local RYCHLOST_RYBY = 5 -- vodorovne, study za sekundu
local DOBA_CAKU = 0.5 -- jak dlouho leti kapky
local BREH_DALSICH = Obrys.DALSI + Obrys.PLAZ_DALSICH -- polomer brehu dalsich ostrovu (Krajina.ostrov, kruh "Shore")
local OSTROV = Obrys.S_PLAZI -- nejvetsi polomer ostrova i s plazi
local JMENO_ZIMY = Config.OSTROVY[3].jmeno

local BARVY_MOTYLU = { rgb(255, 170, 60), rgb(255, 226, 110), rgb(120, 200, 255), rgb(255, 140, 190), rgb(250, 250, 250), rgb(180, 140, 255) }
local BARVY_ZIMY = { rgb(240, 250, 255), rgb(170, 225, 255), rgb(200, 210, 255) }
local BARVY_RYB = { rgb(255, 150, 60), rgb(200, 215, 230), rgb(255, 120, 130) }

-- Ostrov, na kterem hrac stoji: domovsky (Ostrov_<n>) nebo dalsi (Blossom, Frost) za mostem
type Ostrov = {
	stred: CFrame, -- stred ostrova na urovni travy
	domaci: boolean, -- domovsky ma nepravidelny breh (Shared.Obrys), dalsi jsou kruhy
}

type Motyl = {
	telo: Part,
	leve: Part,
	prave: Part,
	kvet: BasePart, -- kolem ktereho krouzi
	odkud: Vector3, -- pri preletu: odkud leti
	prelet: number, -- 0 az 1, 1 = uz krouzi u kvetu
	doba: number, -- jak dlouho prelet trva
	dalsi: number, -- kdy zkusi preletet jinam (os.clock)
	faze: number,
	rychlost: number,
	polomer: number,
	vek: number,
	videt: boolean, -- uz je cely videt (po objeveni se rozsveci)
	misto: Vector3,
	smer: Vector3,
}

type Racek = {
	telo: Part,
	leve: Part,
	prave: Part,
	uhel: number,
	polomer: number,
	vyska: number, -- nad travou
	rychlost: number, -- radiany za sekundu, znamenko je smer krouzeni
	faze: number,
	vek: number,
	pruhlednost: number,
}

type Ryba = {
	telo: Part,
	ocas: Part,
	kapky: { Part },
	start: Vector3, -- kousek pod hladinou
	smer: Vector3, -- vodorovny jednotkovy
	vzlet: number, -- svisla rychlost na zacatku
	doba: number, -- jak dlouho je ve vzduchu
	cas: number,
	dopadla: boolean,
	cak: Vector3, -- odkud leti kapky
	odCaku: number,
	natoceni: number,
	kapkyVidet: boolean,
}

local slozka: Folder? = nil
local kvety: { BasePart } = {} -- kvetiny v dohledu kamery
local kvetyBlizko: { BasePart } = {} -- z nich ty, ktere jsou blizko postavy
local ostrov: Ostrov? = nil
local motyli: { Motyl } = {}
local racci: { Racek } = {}
local kruh: Vector3? = nil -- stred, kolem ktereho racci krouzi
local ryba: Ryba? = nil
local dalsiRyba = 0
local odPrehledu = PREHLED
local bezi = false
local spi = 0 -- 1 = noc, motyli a racci nejsou videt

local function hladce(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

local function kam(): Folder
	local s = slozka
	if s and s.Parent == workspace then
		return s
	end
	local nova = Instance.new("Folder")
	nova.Name = "Wildlife"
	nova.Parent = workspace
	slozka = nova
	return nova
end

local function novyDil(jmeno: string, velikost: Vector3, barva: Color3, misto: CFrame, pruhlednost: number): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Size = velikost
	p.Color = barva
	p.Transparency = pruhlednost
	p.CFrame = misto
	p.Parent = kam()
	return p
end

---------------------------------------------------------------------------------------------------
-- Co je kolem: ostrov pod hracem a kvetiny v dohledu
---------------------------------------------------------------------------------------------------

local function prehled(oko: Vector3, kde: Vector3)
	table.clear(kvety)
	table.clear(kvetyBlizko)
	local nej: Ostrov? = nil
	local nejDal = OSTROV + 27
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if ostrovy then
		local nejdelsi = Pozemky.NEJDAL
		for _, model in ostrovy:GetChildren() do
			if not model:IsA("Model") then
				continue
			end
			-- Model ostrova ma pivot ve stredu na urovni travy (Svet.postavitOstrov)
			local povrch = (model :: Model):GetPivot()
			if (povrch.Position - oko).Magnitude > nejdelsi + OSTROV + DOHLED then
				continue
			end
			local dalsi = model:FindFirstChild("Islands")
			for i, popis in Config.OSTROVY do
				local zdroj: Instance? = nil
				if i == 1 then
					zdroj = model:FindFirstChild("Dekorace")
				elseif dalsi then
					zdroj = dalsi:FindFirstChild(popis.jmeno)
				end
				if not zdroj then
					continue
				end
				local stred = Pozemky.stred(povrch, i)
				local odHrace = Vector3.new(stred.X - kde.X, 0, stred.Z - kde.Z).Magnitude
				if odHrace < nejDal then
					nejDal = odHrace
					nej = { stred = stred, domaci = i == 1 }
				end
				if (stred.Position - oko).Magnitude > OSTROV + DOHLED then
					continue
				end
				for _, d in zdroj:GetChildren() do
					if d.Name == "Bloom" and d:IsA("BasePart") then
						local kvet = d :: BasePart
						if (kvet.Position - oko).Magnitude < DOHLED - 12 then
							table.insert(kvety, kvet)
							if (kvet.Position - kde).Magnitude < 55 then
								table.insert(kvetyBlizko, kvet)
							end
						end
					end
				end
			end
		end
	end
	ostrov = nej
end

---------------------------------------------------------------------------------------------------
-- Motyli
---------------------------------------------------------------------------------------------------

local function novyMotyl(kvet: BasePart): Motyl
	local rodic = kvet.Parent
	local barvy = if rodic and rodic.Name == JMENO_ZIMY then BARVY_ZIMY else BARVY_MOTYLU
	local barva = barvy[nahoda:NextInteger(1, #barvy)]
	local misto = kvet.Position + Vector3.new(0, 1.4, 0)
	local cf = CFrame.new(misto)
	return {
		telo = novyDil("Butterfly", Vector3.new(0.2, 0.2, 0.7), rgb(60, 48, 44), cf, 1),
		leve = novyDil("ButterflyWing", Vector3.new(0.8, 0.06, 0.7), barva, cf, 1),
		prave = novyDil("ButterflyWing", Vector3.new(0.8, 0.06, 0.7), barva, cf, 1),
		kvet = kvet,
		odkud = misto,
		prelet = 1,
		doba = 1,
		dalsi = os.clock() + nahoda:NextNumber(4, 12),
		faze = nahoda:NextNumber(0, math.pi * 2),
		rychlost = nahoda:NextNumber(1.1, 1.8),
		polomer = nahoda:NextNumber(1.2, 2.6),
		vek = 0,
		videt = false,
		misto = misto,
		smer = Vector3.zAxis,
	}
end

local function zrusitMotyla(m: Motyl)
	m.telo:Destroy()
	m.leve:Destroy()
	m.prave:Destroy()
end

-- Nahodna jina kvetina do 28 studu, kam motyl preleti
local function kvetPobliz(kvet: BasePart): BasePart?
	local vybrany: BasePart? = nil
	local pocet = 0
	for _, jiny in kvety do
		if jiny ~= kvet and jiny.Parent ~= nil and (jiny.Position - kvet.Position).Magnitude < 28 then
			pocet += 1
			if nahoda:NextInteger(1, pocet) == 1 then
				vybrany = jiny
			end
		end
	end
	return vybrany
end

-- Po prehledu: zrusi motyly, jejichz kvetina zmizela ze sveta, a prida nejvys dva nove
local function osaditMotyly()
	for i = #motyli, 1, -1 do
		if not motyli[i].kvet:IsDescendantOf(workspace) then
			zrusitMotyla(motyli[i])
			table.remove(motyli, i)
		end
	end
	local chybi = if spi > 0 then 0 else math.min(2, math.min(MOTYLU, #kvety) - #motyli)
	for _ = 1, chybi do
		local zdroj = if #kvetyBlizko > 0 and nahoda:NextNumber() < 0.75 then kvetyBlizko else kvety
		table.insert(motyli, novyMotyl(zdroj[nahoda:NextInteger(1, #zdroj)]))
	end
end

local function pohnoutMotyly(dt: number, ted: number, oko: Vector3)
	for i = #motyli, 1, -1 do
		local m = motyli[i]
		local kvet = m.kvet
		if spi >= 1 or kvet.Parent == nil or (m.misto - oko).Magnitude > DOHLED then
			zrusitMotyla(m)
			table.remove(motyli, i)
			continue
		end
		m.vek += dt
		local cil = kvet.Position + Vector3.new(0, 0.3, 0)
		local kotva = cil
		if m.prelet < 1 then
			-- Prelet na jinou kvetinu obloukem
			m.prelet = math.min(1, m.prelet + dt / m.doba)
			local u = hladce(m.prelet)
			kotva = m.odkud:Lerp(cil, u) + Vector3.new(0, math.sin(math.pi * u) * 1.5, 0)
		elseif ted >= m.dalsi then
			m.dalsi = ted + nahoda:NextNumber(6, 14)
			local jiny = kvetPobliz(kvet)
			if jiny then
				m.odkud = cil
				m.kvet = jiny
				m.prelet = 0
				m.doba = math.clamp((jiny.Position - kvet.Position).Magnitude / 5, 1.5, 5)
			end
		end
		-- Trepotani kolem kvetu: dve ruzne rychle kruznice a drobne poskakovani ve vysce
		local a = ted * m.rychlost + m.faze
		local vyska = 1.1 + 0.6 * math.sin(a * 1.7 + m.faze) + 0.12 * math.sin(ted * 14 + m.faze)
		local misto = kotva + Vector3.new(math.cos(a) * m.polomer, vyska, math.sin(a * 1.3) * m.polomer)
		local posun = Vector3.new(misto.X - m.misto.X, 0, misto.Z - m.misto.Z)
		if posun.Magnitude > 1e-4 then
			m.smer = m.smer:Lerp(posun.Unit, math.min(1, dt * 8))
		end
		if m.smer.Magnitude < 1e-3 then
			m.smer = Vector3.zAxis
		end
		m.misto = misto
		local zaklad = CFrame.lookAt(misto, misto + m.smer)
		local mavnuti = 0.2 + 0.9 * math.abs(math.sin(ted * 14 + m.faze))
		m.telo.CFrame = zaklad
		m.leve.CFrame = zaklad * CFrame.new(-0.1, 0.06, 0) * CFrame.Angles(0, 0, -mavnuti) * CFrame.new(-0.4, 0, 0)
		m.prave.CFrame = zaklad * CFrame.new(0.1, 0.06, 0) * CFrame.Angles(0, 0, mavnuti) * CFrame.new(0.4, 0, 0)
		if not m.videt or spi > 0 then
			local pruhlednost = math.max(0, 1 - m.vek / 0.6, spi)
			m.telo.Transparency = pruhlednost
			m.leve.Transparency = pruhlednost
			m.prave.Transparency = pruhlednost
			m.videt = pruhlednost == 0
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Racci
---------------------------------------------------------------------------------------------------

local function zrusitRacky()
	for _, r in racci do
		r.telo:Destroy()
		r.leve:Destroy()
		r.prave:Destroy()
	end
	table.clear(racci)
end

local function novyRacek(i: number, stred: Vector3): Racek
	local polomer = 16 + 7 * i
	local cf = CFrame.new(stred + Vector3.new(0, 30, 0))
	local kridlo = Vector3.new(2.6, 0.18, 1.1)
	return {
		telo = novyDil("Gull", Vector3.new(0.9, 0.7, 2.4), rgb(248, 248, 244), cf, 1),
		leve = novyDil("GullWing", kridlo, rgb(206, 214, 222), cf, 1),
		prave = novyDil("GullWing", kridlo, rgb(206, 214, 222), cf, 1),
		uhel = nahoda:NextNumber(0, math.pi * 2),
		polomer = polomer,
		vyska = 28 + 4 * i,
		-- Prostredni krouzi opacne, at to neni kolotoc
		rychlost = (8 + i) / polomer * (if i == 2 then -1 else 1),
		faze = nahoda:NextNumber(0, math.pi * 2),
		vek = 0,
		pruhlednost = 1,
	}
end

local function pohnoutRacky(dt: number, ted: number, oko: Vector3, kde: Vector3)
	local o = ostrov
	if not o or spi >= 1 then
		-- Hrac neni u zadneho ostrova (pristav, more), ostrov zmizel nebo je noc
		if #racci > 0 then
			zrusitRacky()
		end
		kruh = nil
		return
	end
	-- Krouzi nad ostrovem, stred kruhu je o tretinu posunuty k hraci, at je ma casteji v zaberu.
	-- Kdyz hrac prejde na jiny ostrov, hejno se tam presune letem, neskoci.
	local stred = o.stred.Position
	local cil = stred:Lerp(Vector3.new(kde.X, stred.Y, kde.Z), 0.35)
	local predtim = kruh
	local k: Vector3 = cil
	if predtim then
		local rozdil = cil - predtim
		local kousek = 30 * dt
		if rozdil.Magnitude > kousek then
			k = predtim + rozdil.Unit * kousek
		end
	end
	kruh = k
	if #racci == 0 then
		for i = 1, RACKU do
			table.insert(racci, novyRacek(i, k))
		end
	end
	for _, r in racci do
		r.vek += dt
		r.uhel += r.rychlost * dt
		local polomer = r.polomer + 3 * math.sin(ted * 0.21 + r.faze)
		local vyska = r.vyska + 1.5 * math.sin(ted * 0.4 + r.faze * 2)
		local misto = k + Vector3.new(math.sin(r.uhel) * polomer, vyska, math.cos(r.uhel) * polomer)
		local smysl = if r.rychlost < 0 then -1 else 1
		local tecna = Vector3.new(math.cos(r.uhel), 0, -math.sin(r.uhel)) * smysl
		-- Naklon do zatacky, kridla vetsinu casu plachti a obcas parkrat mavnou
		local zaklad = CFrame.lookAt(misto, misto + tecna) * CFrame.Angles(0, 0, 0.28 * smysl)
		local mavnuti = 0.1 + 0.4 * math.sin(ted * 5 + r.faze) * math.max(0, math.sin(ted * 0.45 + r.faze))
		r.telo.CFrame = zaklad
		r.leve.CFrame = zaklad * CFrame.new(-0.4, 0.1, 0) * CFrame.Angles(0, 0, -mavnuti) * CFrame.new(-1.3, 0, 0)
		r.prave.CFrame = zaklad * CFrame.new(0.4, 0.1, 0) * CFrame.Angles(0, 0, mavnuti) * CFrame.new(1.3, 0, 0)
		-- U hranice dohledu se rozplyne, po objeveni se rozsviti
		local pruhlednost = math.clamp(((misto - oko).Magnitude - (DOHLED - 20)) / 20, 0, 1)
		pruhlednost = math.max(pruhlednost, math.clamp(1 - r.vek / 1.2, 0, 1), spi)
		local skok = (pruhlednost == 0 or pruhlednost == 1) and pruhlednost ~= r.pruhlednost
		if skok or math.abs(pruhlednost - r.pruhlednost) > 0.02 then
			r.pruhlednost = pruhlednost
			r.telo.Transparency = pruhlednost
			r.leve.Transparency = pruhlednost
			r.prave.Transparency = pruhlednost
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Rybka
---------------------------------------------------------------------------------------------------

local function zrusitRybu()
	local r = ryba
	if r then
		r.telo:Destroy()
		r.ocas:Destroy()
		for _, k in r.kapky do
			k:Destroy()
		end
		ryba = nil
	end
end

local function novaRyba(start: Vector3, smer: Vector3): Ryba
	local barva = BARVY_RYB[nahoda:NextInteger(1, #BARVY_RYB)]
	local cf = CFrame.new(start)
	local vzlet = nahoda:NextNumber(11, 15)
	local hladina = Vector3.new(start.X, Config.MORE.HLADINA + 0.1, start.Z)
	local kapky: { Part } = {}
	for i = 1, KAPEK do
		kapky[i] = novyDil("Splash", Vector3.new(0.45, 0.45, 0.45), rgb(235, 248, 255), CFrame.new(hladina), 0.15)
	end
	return {
		telo = novyDil("Fish", Vector3.new(0.5, 0.8, 1.8), barva, cf, 0),
		ocas = novyDil("FishTail", Vector3.new(0.14, 0.9, 0.6), barva:Lerp(rgb(255, 255, 255), 0.35), cf, 0),
		kapky = kapky,
		start = start,
		smer = smer,
		vzlet = vzlet,
		doba = 2 * vzlet / TIHA,
		cas = 0,
		dopadla = false,
		cak = hladina,
		odCaku = 0,
		natoceni = nahoda:NextNumber(0, math.pi * 2),
		kapkyVidet = true,
	}
end

-- Misto u brehu ostrova, na ktere je z kamery videt. Mimo clun a mosty (ty lezi na mistni ose Z).
local function pustitRybu(ted: number, kamera: Camera, oko: Vector3)
	local o = ostrov
	if not o then
		dalsiRyba = ted + 2
		return
	end
	for _ = 1, 6 do
		local uhel = math.rad(nahoda:NextNumber(35, 145) + (if nahoda:NextNumber() < 0.5 then 180 else 0))
		local sx, sz = math.sin(uhel), math.cos(uhel)
		if not o.domaci and math.abs(sx) > 0.9 then
			continue -- timhle smerem lezi poloostrov se zriceninou (Obrys.ZRICENINA)
		end
		local breh = if o.domaci then Obrys.polomer(1, sx, sz) + Obrys.PLAZ else BREH_DALSICH
		local dal = breh + nahoda:NextNumber(5, 14)
		local bod = (o.stred * CFrame.new(sx * dal, 0, sz * dal)).Position
		local start = Vector3.new(bod.X, Config.MORE.HLADINA - 0.5, bod.Z)
		if (start - oko).Magnitude > DOHLED - 10 then
			continue
		end
		local _, vObraze = kamera:WorldToViewportPoint(start + Vector3.new(0, 2, 0))
		if not vObraze then
			continue
		end
		-- Skace podel brehu, nahodne na jednu nebo druhou stranu
		local tecna = o.stred:VectorToWorldSpace(Vector3.new(sz, 0, -sx))
		ryba = novaRyba(start, if nahoda:NextNumber() < 0.5 then tecna else -tecna)
		return
	end
	dalsiRyba = ted + 1.5
end

local function pohnoutRybu(dt: number, ted: number, kamera: Camera, oko: Vector3)
	local r = ryba
	if not r then
		if ted >= dalsiRyba then
			pustitRybu(ted, kamera, oko)
		end
		return
	end
	r.cas += dt
	local t = r.cas
	if t < r.doba then
		-- Oblouk nad hladinou, cumak miri po smeru letu, ocas kmita
		local misto = r.start + r.smer * (RYCHLOST_RYBY * t) + Vector3.new(0, r.vzlet * t - 0.5 * TIHA * t * t, 0)
		local rychlost = r.smer * RYCHLOST_RYBY + Vector3.new(0, r.vzlet - TIHA * t, 0)
		local zaklad = CFrame.lookAt(misto, misto + rychlost)
		r.telo.CFrame = zaklad
		r.ocas.CFrame = zaklad * CFrame.new(0, 0, 0.8) * CFrame.Angles(0, 0.5 * math.sin(t * 34), 0) * CFrame.new(0, 0, 0.3)
	elseif not r.dopadla then
		-- Zpatky ve vode: rybka zmizi a z mista dopadu vyletnou kapky podruhe
		r.dopadla = true
		r.telo.Transparency = 1
		r.ocas.Transparency = 1
		local dopad = r.start + r.smer * (RYCHLOST_RYBY * r.doba)
		r.cak = Vector3.new(dopad.X, Config.MORE.HLADINA + 0.1, dopad.Z)
		r.odCaku = 0
		r.natoceni = nahoda:NextNumber(0, math.pi * 2)
		r.kapkyVidet = true
		for _, k in r.kapky do
			k.Transparency = 0.15
		end
	end
	r.odCaku += dt
	local s = r.odCaku
	if s < DOBA_CAKU then
		for i, k in r.kapky do
			local uhel = r.natoceni + i * (math.pi * 2 / KAPEK)
			k.CFrame = CFrame.new(r.cak + Vector3.new(math.cos(uhel) * 2.4 * s, 8 * s - 16 * s * s, math.sin(uhel) * 2.4 * s))
		end
	elseif r.kapkyVidet then
		r.kapkyVidet = false
		for _, k in r.kapky do
			k.Transparency = 1
		end
	end
	if r.dopadla and s >= DOBA_CAKU then
		zrusitRybu()
		dalsiRyba = ted + nahoda:NextNumber(4, 9)
	end
end

---------------------------------------------------------------------------------------------------

local function uklid()
	for _, m in motyli do
		zrusitMotyla(m)
	end
	table.clear(motyli)
	zrusitRacky()
	kruh = nil
	zrusitRybu()
	ostrov = nil
	table.clear(kvety)
	table.clear(kvetyBlizko)
	odPrehledu = PREHLED -- az se postava vrati, rozhledne se hned
end

local function krok(dt: number)
	local kamera = workspace.CurrentCamera
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local s = slozka
	if not kamera or not koren or not koren:IsA("BasePart") or (s ~= nil and s.Parent ~= workspace) then
		-- Bez postavy (nebo kdyz nekdo smazal slozku s dily) nic nezije
		uklid()
		if s ~= nil and s.Parent ~= workspace then
			slozka = nil -- dily zmizely se slozkou, priste vznikne nova
		end
		return
	end
	local krat = math.min(dt, 0.1)
	local ted = os.clock()
	local oko = kamera.CFrame.Position
	local kde = (koren :: BasePart).Position
	spi = hladce((DenNoc.noc() - 0.25) / 0.5)
	odPrehledu += krat
	if odPrehledu >= PREHLED then
		odPrehledu = 0
		prehled(oko, kde)
		osaditMotyly()
	end
	pohnoutMotyly(krat, ted, oko)
	pohnoutRacky(krat, ted, oko, kde)
	pohnoutRybu(krat, ted, kamera, oko)
end

function Zivot.start()
	if bezi then
		return
	end
	bezi = true
	RunService.PreRender:Connect(krok)
end

return Zivot
