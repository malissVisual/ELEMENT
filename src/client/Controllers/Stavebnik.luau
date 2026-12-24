--!strict
-- Staveniste (zadani autora 24. 12.: "at tam jde nejaky stavebnik a stavi to, at to nejakou dobu trva" a "budova
-- vypada, ze je v rekonstrukci"). Server stavbu oznaci stitkem Staveniste a atributy s koncem (Shared.Staveniste),
-- vsechno ostatni je tady, jen na pohled:
--   nova stavba      obrys z koliku a provazu, dily se po celou dobu objevuji na svem miste od zeme nahoru
--                    (client/RustDilu), kolem roste leseni; na konci se stavba zhoupne a leseni spadne
--   rekonstrukce     stavba stoji a slouzi dal, kolem ma leseni, plachty a pribyvaji cihly pristi urovne;
--                    na konci novy model prestavi Controllers/Vystavba a vyskoci napis LEVEL n!
--   stavebnik        prijde od cesty, chodi kolem, busi tam, kam stavba zrovna dorostla (i z lavky leseni),
--                    utre si celo, na konci zajasa, zamava a odejde (client/StavebnikModel)
--   tabulka          postup a zbyvajici cas
-- Postup se pocita z casu serveru (Stavenist.podil), takze kdo prijde pozdeji, vidi spravne rozestavenou stavbu.
-- Leseni, panacek a tabulka jsou jen do VIDET studu od kamery, dal se jen odkryvaji dily stavby.
-- Dokud nova stavba nestoji, ma jeji model atribut Efekt bez EfektHotov: cekaji na nej VybehyZivot a Farmy.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Staveniste = require(ReplicatedStorage.Shared.Staveniste)
local Stavenist = require(ReplicatedStorage.Shared.Stavenist)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Uroda = require(ReplicatedStorage.Shared.Uroda)

local Kvalita = require(script.Parent.Parent.Kvalita)
local Leseni = require(script.Parent.Parent.Leseni)
local Panacek = require(script.Parent.Parent.StavebnikModel)
local RustDilu = require(script.Parent.Parent.RustDilu)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local Zaber = require(script.Parent.Parent.Zaber)
local Zem = require(script.Parent.Parent.Zem)
local Prochazka = require(script.Parent.Prochazka)
local Vystavba = require(script.Parent.Vystavba)
local Zvuky = require(script.Parent.Zvuky)

local Stavebnik = {}

local hrac = Players.LocalPlayer
local nahoda = Random.new()

local VIDET = 170 -- studu od kamery: leseni a stavebnik
local SCHOVAT = 195
local MERENI = 0.25 -- jak casto se meri vzdalenost a prepisuje tabulka
local POKUSU = 120 -- snimku, po ktere cekame na deti noveho modelu
local ZTRATA = 1.5 -- sekund bez modelu, nez staveniste zmizi
local VRSTVA = 1.2 -- studu, po kterych stavba roste
local TABULKA = 75 -- odkud je videt tabulka
local SKOK = 0.5 -- zhoupnuti hotove stavby
local PAD = 0.55 -- pad jednoho dilu leseni
local RYCHLOST = 7.5 -- studu za sekundu
local LEZE = 4
local UDER = 0.46 -- jeden uder kladivem
local SLYSET = 60
local HLASITOST = 0.2

local PRACH = Color3.fromRGB(226, 214, 190)
local CIHLA = Color3.fromRGB(214, 120, 74)

type Vec = {
	vec: Instance, -- na cem je stitek
	koren: Instance, -- na co se pisou atributy Efekt a EfektHotov
	zdroj: Instance, -- kde hledat dily
	patri: (dil: BasePart) -> boolean,
	stred: CFrame, -- stred pudorysu na zemi, -Z = predek
	strana: number,
	typ: string,
	uroven: number,
	barva: Color3,
}

type Krok = { kam: Vector3, leze: boolean }
type Delnik = {
	p: Panacek.Panacek,
	poza: Panacek.Poza,
	kde: Vector3,
	smer: Vector3,
	cesta: { Krok },
	cinnost: string, -- "", "busi", "otira", "jasa", "mava"
	od: number,
	doba: number,
	uderu: number,
	zastavka: number,
	otoc: number, -- smer obchuzky kolem stavby
	patro: number, -- 0 = na zemi
	prichod: number,
	odejit: Vector3?, -- kudy pujde domu
	odchazi: number?,
	kroku: number,
	konci: boolean,
	slezl: boolean, -- prave slezl ze zebriku: jde dal po zemi, ne hned zpatky
}
type Zastavka = { misto: Vector3, jde: boolean }
type Detail = {
	slozka: Folder,
	sada: RustDilu.Sada,
	leseni: Leseni.Vysledek,
	zem: CFrame, -- stred steny s lesenim, leseni je na strane +Z
	px: number,
	pz: number,
	zastavky: { Zastavka },
	delnik: Delnik?,
	tabule: BillboardGui,
	pruh: Frame,
	cas: TextLabel,
	napsano: string,
}
type Misto = {
	klic: string,
	jmeno: string,
	model: Model, -- ostrov
	obsah: Instance,
	v: Vec,
	stavi: Stavenist.Stavi,
	moje: boolean,
	sada: RustDilu.Sada?, -- dily nove stavby
	spojeni: RBXScriptConnection?,
	gui: { LayerCollector },
	kolize: { RustDilu.Kus }, -- pevne dily, ktere uz stoji, ale jeste nekoliduji (hrac je v nich)
	vyska: number,
	detail: Detail?,
	dal: number,
	mereni: number,
	chybi: number?,
	padlDil: boolean, -- pribyl dil, ktery se musi zaradit
}
-- Dohrava po dokonceni: zhoupnuti stavby, pad leseni a rozlouceni stavebnika
type Dohra = {
	od: number,
	detail: Detail?,
	zeme: number,
	kusy: { RustDilu.Kus }, -- dily nove stavby
	koren: Instance?, -- nova stavba, ktere se po zhoupnuti zapise EfektHotov
	stred: Vector3,
	uklizeno: boolean,
}

local mista: { [string]: Misto } = {}
local dohry: { Dohra } = {}
local ceka: { { vec: Instance, pokusu: number } } = {}
local rodicVseho: Folder

------------------------------------------------------------------------
-- Zvuk: klepnuti kladivem slabne se vzdalenosti
------------------------------------------------------------------------

local klepnuti: AudioPlayer? = nil
local klepnutoV = 0

local function klepnout(kde: Vector3, vyska: number)
	local kamera = workspace.CurrentCamera
	local ted = os.clock()
	if not klepnuti or not kamera or ted - klepnutoV < 0.12 then
		return
	end
	local dal = (kamera.CFrame.Position - kde).Magnitude
	if dal < SLYSET then
		klepnutoV = ted
		klepnuti.Volume = HLASITOST * (1 - dal / SLYSET)
		klepnuti.PlaybackSpeed = vyska
		klepnuti.TimePosition = 0
		klepnuti:Play()
	end
end

local function pripravitZvuk()
	local slozka = Instance.new("Folder")
	slozka.Name = "BuilderSounds"
	slozka.Parent = hrac:WaitForChild("PlayerGui")
	local vystup = Instance.new("AudioDeviceOutput")
	vystup.Parent = slozka
	local p = Instance.new("AudioPlayer")
	p.Name = "Knock"
	p.Asset = "rbxassetid://9120914507" -- stejny jako ostatni zvuky staveb (Controllers/Zvuky)
	p.Volume = 0
	p.Parent = slozka
	local drat = Instance.new("Wire")
	drat.SourceInstance = p
	drat.TargetInstance = vystup
	drat.Parent = p
	klepnuti = p
end

------------------------------------------------------------------------
-- Co se stavi
------------------------------------------------------------------------

local BUDOVY: { [string]: { typ: string, strana: number } } = {
	Arena = { typ = "arena", strana = Stavby.ARENA },
	BreedingDen = { typ = "chovna", strana = Stavby.CHOVNA },
	TrainingDojo = { typ = "dojo", strana = Stavby.DOJO },
}

-- Popis stavby podle toho, na cem je stitek. nil = jeste nedorazily deti modelu.
local function poznat(vec: Instance): Vec?
	local budova = BUDOVY[vec.Name]
	if budova then
		if not vec:IsA("Model") then
			return nil
		end
		return {
			vec = vec, koren = vec, zdroj = vec, stred = vec:GetPivot(), strana = budova.strana, typ = budova.typ, uroven = 1, barva = CIHLA,
			patri = function(dil: BasePart): boolean
				return not Vystavba.mimo(dil, vec)
			end,
		}
	end
	if string.sub(vec.Name, 1, 8) == "Habitat_" then
		local domov = vec:FindFirstChild("Home")
		local podpis, podlaha, vybeh = vec:GetAttribute("Podpis"), vec:GetAttribute("Podlaha"), vec:GetAttribute("Vybeh")
		if not domov or typeof(podpis) ~= "string" or typeof(podlaha) ~= "CFrame" or typeof(vybeh) ~= "number" then
			return nil
		end
		local casti = string.split(podpis, ",") -- "zivel,uroven,..." (Systems/Tvorove)
		return {
			vec = vec, koren = domov, zdroj = domov, stred = podlaha * CFrame.new(0, -0.49, 0), strana = (vybeh + 2.8) * 2,
			typ = "habitat", uroven = tonumber(casti[2]) or 1, barva = (Druhy.BARVY_ELEMENTU :: { [string]: Color3 })[casti[1]] or CIHLA,
			patri = function(_: BasePart): boolean
				return true
			end,
		}
	end
	local cislo = string.match(vec.Name, "^Dum_(%d+)$")
	local farma = vec.Parent
	local deska = if cislo and farma then farma:FindFirstChild("Zahon_" .. cislo) else nil
	local uroven = vec:GetAttribute("Uroven")
	if not farma or not deska or not deska:IsA("BasePart") or typeof(uroven) ~= "number" then
		return nil
	end
	return {
		vec = vec, koren = vec, zdroj = farma, stred = deska.CFrame * CFrame.new(0, -Uroda.VRCH_ZAHONU / 2, 0), strana = math.round(deska.Size.X + 0.2),
		typ = "zahon", uroven = uroven, barva = CIHLA, patri = Vystavba.patriFarme(farma, vec, deska),
	}
end

local function najit(obsah: Instance, jmeno: string): Instance?
	if string.sub(jmeno, 1, 4) == "Dum_" then
		local farma = obsah:FindFirstChild("Farma")
		return farma and farma:FindFirstChild(jmeno)
	end
	return obsah:FindFirstChild(jmeno)
end

local function pulVysky(cf: CFrame, velikost: Vector3): number
	return (math.abs(cf.RightVector.Y) * velikost.X + math.abs(cf.UpVector.Y) * velikost.Y + math.abs(cf.LookVector.Y) * velikost.Z) / 2
end

------------------------------------------------------------------------
-- Dily nove stavby
------------------------------------------------------------------------

-- Poradi dilu: po vrstvach od zeme, ve vrstve dokola. Prahy se rozlozi pres cely cas stavby.
local function rozlozit(m: Misto, sada: RustDilu.Sada)
	local stred = m.v.stred
	local kusy = sada.kusy
	local rada: { [RustDilu.Kus]: number } = {}
	local vrch = 1
	for _, k in kusy do
		local pul = pulVysky(k.cf, k.velikost)
		local p = stred:PointToObjectSpace(k.cf.Position)
		local spodek = math.max(0, p.Y - pul)
		vrch = math.max(vrch, p.Y + pul)
		local deska = pul < 0.7 and math.min(k.velikost.X, k.velikost.Z) >= 6 -- podlaha jde pred tim, co na ni stoji
		rada[k] = math.floor(spodek / VRSTVA) * 10 + (if deska then 0 else 1 + math.atan2(p.X, p.Z) / math.pi)
	end
	table.sort(kusy, function(a: RustDilu.Kus, b: RustDilu.Kus): boolean
		return rada[a] < rada[b]
	end)
	for i, k in kusy do
		k.prah = 0.03 + 0.92 * (i - 1) / #kusy
	end
	sada.neserazeno = true
	m.vyska = vrch
end

local function zaradit(m: Misto, d: Instance)
	if d:IsA("BasePart") then
		if d.Transparency < 0.99 and m.v.patri(d) then
			local k = RustDilu.kus(d, 1, Vystavba.cizi(d))
			if d.CanCollide then
				d.CanCollide = false
				table.insert(m.kolize, k)
			end
			local sada = m.sada
			if sada then
				RustDilu.pridat(sada, k)
				m.padlDil = true
			end
		end
	elseif d:IsA("LayerCollector") and d.Enabled then
		local dil = d:FindFirstAncestorWhichIsA("BasePart")
		if dil and m.v.patri(dil) then
			d.Enabled = false -- cedulka patri az k hotove stavbe
			table.insert(m.gui, d)
		end
	end
end

-- Vrati pevnost dilum, ktere uz stoji. Vyssi dil, ve kterem hrac zrovna stoji, pocka, az odejde.
local function vratitPevnost(m: Misto, vsechno: boolean)
	local postava = hrac.Character
	local kde = if postava then postava:GetPivot().Position else nil
	for i = #m.kolize, 1, -1 do
		local k = m.kolize[i]
		if k.stav == 2 or vsechno then
			local uvnitr = false
			if kde and not vsechno then
				local p = k.cf:PointToObjectSpace(kde)
				local v = k.velikost / 2
				uvnitr = math.abs(p.X) < v.X + 1.6 and math.abs(p.Y) < v.Y + 2.4 and math.abs(p.Z) < v.Z + 1.6 and v.Y > 0.65
			end
			if not uvnitr then
				k.dil.CanCollide = true
				m.kolize[i] = m.kolize[#m.kolize]
				m.kolize[#m.kolize] = nil
			end
		end
	end
end

-- Pripoji staveniste k modelu. Farmu server stavi znovu i kvuli sousedni farme, potom se pokracuje na novych dilech.
local function pripojit(m: Misto, v: Vec)
	if m.spojeni then
		m.spojeni:Disconnect()
		m.spojeni = nil
	end
	m.v = v
	m.chybi = nil
	m.dal, m.mereni = math.huge, 0 -- co uz stalo, se ukaze hned a nevyskakuje znovu
	table.clear(m.gui)
	table.clear(m.kolize)
	if m.stavi.nova then
		m.sada = RustDilu.nova({})
		for _, d in v.zdroj:GetDescendants() do
			zaradit(m, d)
		end
		m.spojeni = v.zdroj.DescendantAdded:Connect(function(d: Instance)
			zaradit(m, d)
		end)
		v.koren:SetAttribute("EfektHotov", nil)
		v.koren:SetAttribute("Efekt", "stavba")
	else
		local vrch = 1
		for _, d in v.zdroj:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.99 and v.patri(d) then
				vrch = math.max(vrch, v.stred:PointToObjectSpace(d.Position).Y + pulVysky(d.CFrame, d.Size))
			end
		end
		m.vyska = vrch
	end
end

------------------------------------------------------------------------
-- Tabulka s postupem a napis nove urovne
------------------------------------------------------------------------

local function tabule(rodic: Instance, kde: Vector3, jmeno: string, sirka: number, vyska: number, dohled: number): BillboardGui
	local dil = Sceny.kotva(rodic, "Board", kde)
	local g = Instance.new("BillboardGui")
	g.Name = jmeno
	g.Size = UDim2.fromOffset(sirka, vyska)
	g.LightInfluence = 0
	g.MaxDistance = dohled
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.ResetOnSpawn = false
	g.ClipsDescendants = false
	g.Parent = dil
	return g
end

local function postup(slozka: Folder, kde: Vector3, nova: boolean, uroven: number, co: string?): (BillboardGui, Frame, TextLabel)
	local W, H = 204, 62
	local barva = if nova then Styl.ZLATA else Styl.VYLEPSENI
	local g = tabule(slozka, kde, "BuildProgress", W + 8, H + 14, TABULKA)
	local f = Styl.ram(g, "Panel", 4, 10, W, H, Styl.PANEL, 8)
	Styl.obtah(f, Styl.INK, 2)
	Styl.vystupky(f, Styl.PANEL, W, 4)
	local t = Styl.text(f, "Title", 10, 6, W - 74, 22, 16, Styl.KREM, Enum.TextXAlignment.Left)
	t.Text = if nova then Texty.STAVENISTE.stavi elseif co then Texty.VYBAVA[co] else Texty.STAVENISTE.uroven(uroven + 1)
	local cas = Styl.text(f, "Time", W - 66, 6, 56, 22, 16, barva, Enum.TextXAlignment.Right)
	local zlabek = Styl.ram(f, "Track", 10, 34, W - 20, 17, Styl.INK, 5)
	local pruh = Styl.ram(zlabek, "Fill", 2, 2, 13, 13, if nova then Styl.ZALOZKA else barva, 4)
	Styl.plastika(pruh, 13, 3)
	return g, pruh, cas
end

local function napisCas(sekund: number): string
	local s = math.max(0, math.ceil(sekund))
	return if s >= 60 then string.format("%d:%02d", s // 60, s % 60) else `{s}s`
end

-- LEVEL n!: kazde pismeno je kostka, vyskakuji jedna po druhe
local function napisUrovne(kde: Vector3, uroven: number, co: string?)
	local text = if co then Texty.STAVENISTE.vybaveno else Texty.STAVENISTE.hotovo(uroven)
	local W, H, MEZERA = 32, 38, 3
	local znaku = #text
	local g = tabule(rodicVseho, kde, "LevelUp", znaku * (W + MEZERA) + 8, H + 24, 110)
	for i = 1, znaku do
		local znak = string.sub(text, i, i)
		if znak == " " then
			continue
		end
		local cislice = tonumber(znak) ~= nil
		local f = Styl.ram(g, "Brick", 4 + (i - 1) * (W + MEZERA) + W / 2, 14 + H / 2, W, H, if cislice then Styl.ZALOZKA else Styl.VYLEPSENI, 6)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		Styl.obtah(f, Styl.INK, 2)
		Styl.vystupky(f, f.BackgroundColor3, W, 1)
		Styl.plastika(f, H, 5)
		local t = Styl.text(f, "Letter", 0, 2, W, H - 8, 26)
		t.Text = znak
		Styl.obrys(t, 2)
		Styl.poskocit(f, 0, 0.1 + i * 0.05)
	end
	task.delay(2.8, function()
		for i, f in g:GetChildren() do
			task.delay(i * 0.03, function()
				local mira = f:FindFirstChild("Pop")
				if mira and mira:IsA("UIScale") then
					TweenService:Create(mira, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
				end
			end)
		end
		task.wait(0.7)
		if g.Parent then
			g.Parent:Destroy()
		end
	end)
end

------------------------------------------------------------------------
-- Stavebnik
------------------------------------------------------------------------

local function prah(kde: Vector3)
	if nahoda:NextNumber() <= Kvalita.podil() then
		Sceny.castice("BuildKnock", kde, {
			barva = PRACH, barva2 = PRACH, pocet = 4, velikost = 0.5, rychlost = NumberRange.new(2, 5),
			zivot = NumberRange.new(0.2, 0.4), rozptyl = 70, tiha = 10,
		})
	end
end

-- Kudy stavebnik prijde: kraj cesty uprostred ostrova naproti stavenisti. Na stejne terase, at nejde pres sraz.
local function odCesty(m: Misto): Vector3
	local povrch = m.model:GetPivot()
	local ostrov, x, z = Zem.kde(povrch, m.v.stred.Position)
	local kraj = if x < 0 then -Stavby.CESTA + 1 else Stavby.CESTA - 1
	local svet = Pozemky.stred(povrch, ostrov) * CFrame.new(kraj, 0, z)
	return Vector3.new(svet.Position.X, Zem.vyska(povrch, ostrov, kraj, z), svet.Position.Z)
end

-- Zastavky kolem stavby (dokola). Kde je sraz, voda nebo jina pevna vec, tam nechodi.
local function najitZastavky(m: Misto, d: Detail): { Zastavka }
	local povrch = m.model:GetPivot()
	local zakladna = m.v.stred.Position.Y
	local farma = m.v.typ == "zahon" and not m.stavi.nova
	local zem, px, pz = d.zem, d.px, d.pz
	-- U nove farmy se chodi kolem celeho pole, leseni ale stoji jen u domku
	local predek = if m.v.typ == "zahon" then zem:PointToObjectSpace((m.v.stred * CFrame.new(0, 0, -m.v.strana / 2)).Position).Z else -pz
	local x, vzadu, vpredu = px + 1.4, pz + Leseni.HLOUBKA + 1.6, predek - 1.3
	local body = {
		Vector3.new(x, 0, vzadu), Vector3.new(x, 0, 0), Vector3.new(x, 0, vpredu), Vector3.new(0, 0, vpredu),
		Vector3.new(-x, 0, vpredu), Vector3.new(-x, 0, 0), Vector3.new(-x, 0, vzadu), Vector3.new(d.leseni.zebrikX, 0, vzadu),
	}
	local filtr = OverlapParams.new()
	filtr.FilterType = Enum.RaycastFilterType.Exclude
	filtr.FilterDescendantsInstances = { m.v.vec, m.v.koren, rodicVseho }
	local zastavky: { Zastavka } = {}
	for i, bod in body do
		local kde = (zem * CFrame.new(bod)).Position
		local ostrov, mx, mz = Zem.kde(povrch, kde)
		local jde = Obrys.uvnitr(ostrov, mx, mz, 0) and math.abs(Zem.vyska(povrch, ostrov, mx, mz) - zakladna) < 0.6
			and not (farma and i >= 3 and i <= 5) -- pred domkem je pole
		if jde then
			for _, dil in workspace:GetPartBoundsInBox(CFrame.new(kde + Vector3.new(0, 2.2, 0)), Vector3.new(1.2, 2.6, 1.2), filtr) do
				if dil.Anchored and dil.CanCollide and dil.Transparency < 0.99 then
					jde = false
					break
				end
			end
		end
		zastavky[i] = { misto = kde, jde = jde }
	end
	-- Uplne zastavene staveniste: aspon predek (u rekonstruovane farmy zebrik)
	local nejaka = false
	for _, z in zastavky do
		nejaka = nejaka or z.jde
	end
	if not nejaka then
		zastavky[if farma then 8 else 4].jde = true
	end
	return zastavky
end

local function volnaZastavka(d: Detail, kde: Vector3): number
	local nej, dal = 1, math.huge
	for i, z in d.zastavky do
		local v = (z.misto - kde).Magnitude
		if z.jde and v < dal then
			nej, dal = i, v
		end
	end
	return nej
end

local function prijde(m: Misto, d: Detail, podil: number, zbyva: number)
	local cesta = odCesty(m)
	local pan = Panacek.postavit(d.slozka)
	local b: Delnik = {
		p = pan, poza = Panacek.poza(), kde = cesta, smer = Vector3.zAxis, cesta = {}, cinnost = "", od = 0, doba = 0, uderu = 0,
		zastavka = 1, otoc = 1, patro = 0, prichod = os.clock(), odejit = cesta, odchazi = nil, kroku = 0, konci = false, slezl = false,
	}
	b.zastavka = volnaZastavka(d, cesta)
	local cil = d.zastavky[b.zastavka].misto
	if podil > 0.15 or (cil - cesta).Magnitude / RYCHLOST > zbyva * 0.4 then
		b.kde = cil -- na prichod uz neni cas: vyskoci rovnou u stavby
	else
		table.insert(b.cesta, { kam = cil, leze = false })
	end
	local k = m.v.stred.Position - b.kde
	b.smer = if k.Magnitude > 0.1 then k.Unit else Vector3.zAxis
	d.delnik = b
end

local function delat(b: Delnik, co: string, doba: number, ted: number)
	b.cinnost = co
	b.od = ted
	b.doba = doba
	b.uderu = 0
end

-- Nejvyssi patro leseni, ktere uz stoji a ke kteremu stavba dorostla
local function patroPrace(m: Misto, d: Detail, podil: number): number
	local vyska = m.vyska
	if m.stavi.nova then
		local posledni = if m.sada then m.sada.posledni else nil
		vyska = if posledni then posledni.cf.Position.Y - m.v.stred.Position.Y else 0
	end
	local nej = 0
	for i, p in d.leseni.patra do
		if podil >= p.prah and vyska >= p.y - 0.4 then
			nej = i
		end
	end
	return nej
end

local function nalavce(d: Detail, patro: number, x: number): Vector3
	return (d.zem * CFrame.new(x, d.leseni.patra[patro].y, d.pz + Leseni.LAVKA)).Position
end

-- Kam dal, kdyz je prace hotova
local function rozhodnout(m: Misto, d: Detail, b: Delnik, podil: number, ted: number)
	local zem = d.zem
	if b.patro > 0 then
		-- Na lavce: jeste kousek vedle, nebo dolu po zebriku
		local nejvic = patroPrace(m, d, podil)
		if nahoda:NextNumber() < 0.6 and not (nejvic > b.patro) then
			b.cesta = { { kam = nalavce(d, b.patro, nahoda:NextNumber(-d.px + 0.8, d.px - 0.8)), leze = false } }
			delat(b, "", 0, ted)
			return
		end
		local dole = d.zastavky[8].misto
		local uZebriku = zem * CFrame.new(d.leseni.zebrikX, 0, d.pz + Leseni.HLOUBKA + 0.75)
		b.cesta = {
			{ kam = nalavce(d, b.patro, d.leseni.zebrikX), leze = false },
			{ kam = uZebriku.Position + Vector3.new(0, d.leseni.patra[b.patro].y, 0), leze = false },
			{ kam = uZebriku.Position, leze = true },
			{ kam = dole, leze = false },
		}
		b.patro = 0
		b.zastavka = 8
		b.slezl = true
		delat(b, "", 0, ted)
		return
	end
	local patro = patroPrace(m, d, podil)
	if b.zastavka == 8 and not b.slezl and patro > 0 and nahoda:NextNumber() < 0.75 then
		local uZebriku = zem * CFrame.new(d.leseni.zebrikX, 0, d.pz + Leseni.HLOUBKA + 0.75)
		b.cesta = {
			{ kam = uZebriku.Position, leze = false },
			{ kam = uZebriku.Position + Vector3.new(0, d.leseni.patra[patro].y, 0), leze = true },
			{ kam = nalavce(d, patro, d.leseni.zebrikX), leze = false },
			{ kam = nalavce(d, patro, nahoda:NextNumber(-d.px + 0.8, d.px - 0.8)), leze = false },
		}
		b.patro = patro
		delat(b, "", 0, ted)
		return
	end
	-- Po zemi na sousedni zastavku. Kdyz je v ceste prekazka, otoci se.
	for _ = 1, 2 do
		local dalsi = (b.zastavka - 1 + b.otoc) % 8 + 1
		if d.zastavky[dalsi].jde then
			b.zastavka = dalsi
			b.slezl = false
			b.cesta = { { kam = d.zastavky[dalsi].misto, leze = false } }
			delat(b, "", 0, ted)
			return
		end
		b.otoc = -b.otoc
	end
	delat(b, "busi", nahoda:NextInteger(3, 5) * UDER, ted) -- nikam se neda: pracuje dal tady
end

-- Jeden snimek stavebnika. Vraci false, kdyz uz odesel.
local function krokDelnika(m: Misto?, d: Detail, b: Delnik, podil: number, ted: number, dt: number, videt: boolean): boolean
	local poza = b.poza
	-- Prichod a odchod: malinky vyskoci a doroste, na konci naopak
	local mira = math.clamp((ted - b.prichod) / 0.35, 0, 1)
	local odchazi = b.odchazi
	if odchazi then
		mira = math.clamp(1 - (ted - odchazi) / 0.35, 0, 1)
		if mira <= 0 then
			return false
		end
	end
	local skok = if mira < 1 then math.sin(mira * math.pi) * 1.4 else 0
	local krok = b.cesta[1]
	poza.rukaP, poza.rukaL, poza.stranouP, poza.stranouL = 0.25, 0, 0.08, 0.08
	poza.nohaP, poza.nohaL, poza.predklon, poza.pohled, poza.otocit, poza.zdvih = 0, 0, 0, 0, 0, skok
	local cilSmeru: Vector3? = nil
	if krok then
		local k = krok.kam - b.kde
		local rychlost = if krok.leze then LEZE elseif b.patro > 0 then RYCHLOST * 0.6 else RYCHLOST
		local delka = k.Magnitude
		b.kroku += dt * rychlost
		if delka <= rychlost * dt then
			b.kde = krok.kam
			table.remove(b.cesta, 1)
		else
			b.kde += k / delka * rychlost * dt
		end
		local mavnuti = math.sin(b.kroku * 1.6)
		if krok.leze then
			-- Na zebriku celem k lesni, ruce a nohy stridave nahoru
			cilSmeru = -d.zem.ZVector
			poza.rukaP, poza.rukaL = 2.3 + mavnuti * 0.5, 2.3 - mavnuti * 0.5
			poza.nohaP, poza.nohaL = 0.5 - mavnuti * 0.5, 0.5 + mavnuti * 0.5
		else
			cilSmeru = Vector3.new(k.X, 0, k.Z)
			poza.nohaP, poza.nohaL = mavnuti * 0.75, -mavnuti * 0.75
			poza.rukaP, poza.rukaL = 0.35 - mavnuti * 0.45, mavnuti * 0.6
			poza.predklon = 0.06
			poza.zdvih += math.abs(mavnuti) * 0.1
			if k.Y < -1.5 then -- seskakuje z leseni
				poza.rukaP, poza.rukaL, poza.nohaP, poza.nohaL = 2.6, 2.6, 0.5, -0.4
			end
		end
		if #b.cesta == 0 then
			if b.konci then
				if b.odejit == nil then
					b.odchazi = ted -- dosel k ceste
				else
					delat(b, "jasa", 1.5, ted)
				end
			else
				delat(b, "busi", nahoda:NextInteger(3, 5) * UDER, ted)
			end
		end
	elseif b.cinnost == "busi" and m then
		local t = ted - b.od
		cilSmeru = if b.patro > 0 then -d.zem.ZVector else m.v.stred.Position - b.kde
		local u = (t / UDER) % 1
		-- Napriah (0 az 0,6) a rychly uder dolu
		local zdvih = if u < 0.6 then Sceny.hladce(u / 0.6) else 1 - ((u - 0.6) / 0.4) ^ 2
		poza.rukaP = 0.75 + zdvih * 1.7
		poza.rukaL = 0.7
		poza.predklon = 0.22 - zdvih * 0.2
		poza.pohled = -0.12 + zdvih * 0.12
		local uderu = math.floor(t / UDER)
		if uderu > b.uderu then
			b.uderu = uderu
			if videt then
				prah(b.kde + b.smer * 1.7 + Vector3.new(0, 1.9, 0))
			end
			klepnout(b.kde, 1.5 + 0.5 * podil + nahoda:NextNumber(-0.06, 0.06))
		end
		if t >= b.doba then
			if nahoda:NextNumber() < 0.22 then
				delat(b, "otira", 1.3, ted)
			else
				rozhodnout(m, d, b, podil, ted)
			end
		end
	elseif b.cinnost == "otira" then
		-- Levou rukou pres celo, hlava trochu nahoru
		local u = math.clamp((ted - b.od) / b.doba, 0, 1)
		local nahoru = math.min(1, math.min(u, 1 - u) * 6)
		poza.rukaL = 2.5 * nahoru
		poza.stranouL = 0.08 - (0.5 + 0.35 * math.sin(u * math.pi * 6)) * nahoru
		poza.pohled = 0.18 * nahoru
		if u >= 1 and m then
			rozhodnout(m, d, b, podil, ted)
		end
	elseif b.cinnost == "jasa" then
		-- Hotovo: ruce nad hlavu a tri poskoky
		local t = ted - b.od
		local u = (t / 0.5) % 1
		poza.rukaP, poza.rukaL = 2.9, 2.9
		poza.stranouP, poza.stranouL = 0.3, 0.3
		poza.pohled = 0.2
		if not Kvalita.klid() then
			poza.zdvih += 4 * u * (1 - u) * 1.1
		end
		local kamera = workspace.CurrentCamera
		cilSmeru = if kamera then (kamera.CFrame.Position - b.kde) * Vector3.new(1, 0, 1) else nil
		if t >= b.doba then
			delat(b, "mava", 1.4, ted)
		end
	elseif b.cinnost == "mava" then
		local t = ted - b.od
		poza.rukaL = 2.7
		poza.stranouL = 0.35 + 0.35 * math.sin(t * 11)
		local kamera = workspace.CurrentCamera
		cilSmeru = if kamera then (kamera.CFrame.Position - b.kde) * Vector3.new(1, 0, 1) else nil
		if t >= b.doba then
			local domu = b.odejit
			b.odejit = nil
			delat(b, "", 0, ted)
			if domu and (domu - b.kde).Magnitude < 60 then
				b.cesta = { { kam = domu, leze = false } }
			else
				b.odchazi = ted
			end
		end
	elseif m and not b.konci then
		rozhodnout(m, d, b, podil, ted)
	end
	if cilSmeru then
		local k = Vector3.new(cilSmeru.X, 0, cilSmeru.Z)
		if k.Magnitude > 0.05 then
			local novy = b.smer:Lerp(k.Unit, math.min(1, dt * 10))
			b.smer = if novy.Magnitude > 0.05 then novy.Unit else k.Unit
		end
	end
	if videt or mira < 1 then
		Panacek.ukazat(b.p, CFrame.lookAlong(b.kde, b.smer), poza, if mira < 1 then math.max(0.05, Sceny.pruzne(mira)) else 1)
	end
	return true
end

-- Konec prace: kdo je na leseni, seskoci; potom jasa
local function oslavit(m: Misto, d: Detail, b: Delnik, ted: number)
	b.konci = true
	b.cesta = {}
	b.odejit = odCesty(m)
	b.odchazi = nil
	local dole = d.zastavky[volnaZastavka(d, b.kde)].misto
	b.patro = 0
	if (dole - b.kde).Magnitude < 2 then
		delat(b, "jasa", 1.5, ted)
	else
		b.cesta = { { kam = dole, leze = false } }
	end
end

------------------------------------------------------------------------
-- Leseni, tabulka a stavebnik jednoho staveniste
------------------------------------------------------------------------

-- Za kterou stranou stoji leseni: nejradsi vzadu, jinak vlevo nebo vpravo, kde je pod nim rovna zem
local function stranaLeseni(m: Misto, stred: CFrame, px: number, pz: number): (CFrame, number, number)
	local povrch = m.model:GetPivot()
	local zakladna = stred.Position.Y
	if m.v.typ == "zahon" then
		return stred, px, pz -- domek stoji u zadniho plotu, vedle nej by leseni stalo v poli
	end
	for _, otoc in { 0, 1, -1 } do
		local cf = stred * CFrame.Angles(0, otoc * math.pi / 2, 0)
		local x, z = if otoc == 0 then px else pz, if otoc == 0 then pz else px
		local rovne = true
		for _, k in { -x, 0, x } do
			local bod = (cf * CFrame.new(k, 0, z + Leseni.HLOUBKA)).Position
			local ostrov, mx, mz = Zem.kde(povrch, bod)
			rovne = rovne and Obrys.uvnitr(ostrov, mx, mz, 0) and math.abs(Zem.vyska(povrch, ostrov, mx, mz) - zakladna) < 0.6
		end
		if rovne then
			return cf, x, z
		end
	end
	return stred, px, pz
end

local function postavitDetail(m: Misto, podil: number, zbyva: number, ted: number)
	local v = m.v
	local slozka = Instance.new("Folder")
	slozka.Name = "Site_" .. m.jmeno
	local pul = v.strana / 2
	local px, pz, stred = pul, pul, v.stred
	local cihly: number? = nil
	if v.typ == "zahon" then
		local plan = Uroda.plan(v.strana)
		px, pz, stred = 3.8 * plan.dum, 1.3 * plan.dum, v.stred * CFrame.new(plan.dx, 0, 2.3 * plan.dum + plan.dz) -- jen domek, pole pred nim zustava volne
	elseif v.typ == "habitat" and not m.stavi.nova then
		pul = Stavby.strana("habitat", v.uroven + 1) / 2
		px, pz, cihly = pul, pul, pul
	end
	local zem, sx, sz = stranaLeseni(m, stred, px, pz)
	local vyska = math.min(m.vyska, 10)
	local leseni = Leseni.postavit(slozka, {
		zem = zem, px = sx, pz = sz, vyska = vyska, nova = m.stavi.nova, pudorys = v.stred, pul = pul, cihly = cihly, barva = v.barva,
	})
	local sada = RustDilu.nova(leseni.kusy)
	RustDilu.krok(sada, podil, ted, false) -- co uz stat ma, stoji hned
	local g, pruh, cas = postup(slozka, v.stred.Position + Vector3.new(0, math.max(vyska, #leseni.patra * Leseni.PATRO) + 3.6, 0), m.stavi.nova, v.uroven, m.stavi.co)
	local d: Detail = {
		slozka = slozka, sada = sada, leseni = leseni, zem = zem, px = sx, pz = sz, zastavky = {}, delnik = nil,
		tabule = g, pruh = pruh, cas = cas, napsano = "",
	}
	slozka.Parent = rodicVseho
	d.zastavky = najitZastavky(m, d)
	m.detail = d
	prijde(m, d, podil, zbyva)
end

local function zrusitDetail(m: Misto)
	if m.detail then
		m.detail.slozka:Destroy()
		m.detail = nil
	end
end

------------------------------------------------------------------------
-- Zivot staveniste
------------------------------------------------------------------------

-- Nova stavba stoji cela: dily, cedulky a pevnost zpatky
local function odkryt(m: Misto)
	if m.spojeni then
		m.spojeni:Disconnect()
		m.spojeni = nil
	end
	if m.sada then
		RustDilu.vratit(m.sada)
	end
	for _, g in m.gui do
		g.Enabled = true
	end
	table.clear(m.gui)
end

local function zrusit(m: Misto)
	mista[m.klic] = nil
	odkryt(m)
	if m.stavi.nova then
		m.v.koren:SetAttribute("EfektHotov", true)
	end
	vratitPevnost(m, true)
	zrusitDetail(m)
end

local function hotovo(m: Misto, ted: number)
	mista[m.klic] = nil
	local v = m.v
	local stred = v.stred.Position
	local d = m.detail
	m.detail = nil
	local blizko = m.dal < VIDET
	local dohra: Dohra = { od = ted, detail = d, zeme = stred.Y, kusy = {}, koren = if m.stavi.nova then v.koren else nil, stred = stred, uklizeno = false }
	table.insert(dohry, dohra) -- hned: chyba v oslave nesmi nechat leseni stat
	odkryt(m)
	if m.stavi.nova then
		if blizko and m.sada and not Kvalita.klid() then
			for _, k in m.sada.kusy do
				if not k.jenUkazat then
					table.insert(dohra.kusy, k)
				end
			end
		end
		if #m.kolize > 0 then
			-- Pevnost se vraci hned, jen dil, ve kterem hrac stoji, pocka
			task.spawn(function()
				for _ = 1, 40 do
					vratitPevnost(m, false)
					if #m.kolize == 0 then
						return
					end
					task.wait(0.5)
				end
				vratitPevnost(m, true)
			end)
		end
	end
	if blizko then
		Vystavba.prach(v.stred, v.strana, v.strana, math.ceil(26 * Kvalita.podil()))
		if m.stavi.nova then
			Vystavba.hvezdy(stred + Vector3.new(0, m.vyska + 1, 0))
			Prochazka.oslava(stred, 34, 1.2)
			if m.moje and m.dal < 90 then
				Zvuky.hrat("vylepseni")
			end
			Vystavba.film(m.model, v.vec, stred.Y)
		else
			napisUrovne(stred + Vector3.new(0, math.min(m.vyska, 10) + 3.5, 0), v.uroven + 1, m.stavi.co)
		end
	end
	if d then
		d.tabule.Enabled = false
		local b = d.delnik
		if b then
			oslavit(m, d, b, ted)
		end
	end
end

local function krokDohry(h: Dohra, ted: number, dt: number, kamera: Camera?): boolean
	local t = ted - h.od
	if #h.kusy > 0 then
		local u = math.min(1, t / SKOK)
		for _, k in h.kusy do
			if k.dil.Parent then
				k.dil.CFrame = if u < 1 then Vystavba.smrsteni(k.cf, h.stred, u) else k.cf
			end
		end
		if u >= 1 then
			table.clear(h.kusy)
		end
	end
	-- Az ted smi do stavby sahat jine moduly: pamatuji si, kde jeji dily stoji
	if #h.kusy == 0 and h.koren then
		h.koren:SetAttribute("EfektHotov", true)
		h.koren = nil
	end
	local d = h.detail
	if not d then
		return #h.kusy > 0
	end
	if not h.uklizeno then
		-- Leseni pada odshora: kazdy dil se svali na zem a zmizi
		local zbylo = false
		local klid = Kvalita.klid()
		for _, k in d.sada.kusy do
			local dil = k.dil
			local vys = k.cf.Position.Y - h.zeme
			local u = if klid then 2 else (t - 0.12 - math.max(0, 0.45 - vys * 0.045)) / PAD
			if u >= 1 or k.stav == 0 then
				dil.LocalTransparencyModifier = 1
			else
				zbylo = true
				if u > 0 then
					dil.CFrame = CFrame.new(k.cf.Position - Vector3.new(0, math.max(0, vys - 0.2) * u * u, 0)) * CFrame.Angles(u * 0.5, 0, u * 0.35) * k.cf.Rotation
					dil.Size = k.velikost * (1 - math.clamp((u - 0.65) / 0.35, 0, 0.95))
				end
			end
		end
		if not zbylo then
			h.uklizeno = true
			for _, k in d.sada.kusy do
				k.dil:Destroy()
			end
			table.clear(d.sada.kusy)
		end
	end
	local b = d.delnik
	if b then
		local videt = kamera ~= nil and Zaber.vidi(kamera, b.kde + Vector3.new(0, 2, 0), 4)
		if t > 20 or not krokDelnika(nil, d, b, 1, ted, dt, videt) then
			b.p.model:Destroy()
			d.delnik = nil
		end
	end
	if h.uklizeno and not d.delnik then
		d.slozka:Destroy()
		return false
	end
	return true
end

local postaveno = false -- v tomto snimku uz jedno leseni vzniklo, dalsi pocka

local function krokMista(m: Misto, ted: number, server: number, dt: number, kamera: Camera?)
	-- Stavba dokoncena (server sundal stitek nebo postavil hotovy model), nebo pryc i s ostrovem
	local vec = m.v.vec
	if vec.Parent == nil or not CollectionService:HasTag(vec, Staveniste.STITEK) then
		local novy = if m.obsah.Parent then najit(m.obsah, m.jmeno) else nil
		if novy and not CollectionService:HasTag(novy, Staveniste.STITEK) then
			hotovo(m, ted)
			return
		end
		-- Novy rozestaveny model ceka ve fronte na sve dily. Kdyz nic neprijde, staveniste zmizi.
		local od = m.chybi or ted
		m.chybi = od
		if m.obsah.Parent == nil or ted - od > ZTRATA then
			zrusit(m)
		end
		return
	end
	m.chybi = nil
	local podil = Stavenist.podil(m.stavi, server)
	local zbyva = Stavenist.zbyva(m.stavi, server)
	local sada = m.sada
	if sada then
		if m.padlDil then
			m.padlDil = false
			rozlozit(m, sada)
		end
		local novych = RustDilu.krok(sada, podil, ted, m.dal < VIDET and not Kvalita.klid())
		local posledni = sada.posledni
		if novych > 0 and posledni and m.detail and nahoda:NextNumber() < 0.25 then
			klepnout(posledni.cf.Position, 1.25 + 0.6 * podil)
		end
	end
	if ted >= m.mereni then
		m.mereni = ted + MERENI
		m.dal = if kamera then (kamera.CFrame.Position - m.v.stred.Position).Magnitude else math.huge
		if sada then
			RustDilu.dohlednout(sada)
			vratitPevnost(m, false)
		end
		if not m.detail and m.dal < VIDET and zbyva > 0 and not postaveno and (not sada or #sada.kusy > 8) then
			postaveno = true
			postavitDetail(m, podil, zbyva, ted)
		elseif m.detail and m.dal > SCHOVAT then
			zrusitDetail(m)
		end
		local d = m.detail
		if d then
			d.pruh.Size = UDim2.new(math.max(podil, 0.06), -4, 0, 13)
			local text = napisCas(zbyva)
			if text ~= d.napsano then
				d.napsano = text
				d.cas.Text = text
			end
		end
	end
	local d = m.detail
	if d then
		RustDilu.krok(d.sada, podil, ted, not Kvalita.klid())
		local b = d.delnik
		if b then
			local videt = kamera ~= nil and Zaber.vidi(kamera, b.kde + Vector3.new(0, 2, 0), 4)
			krokDelnika(m, d, b, podil, ted, dt, videt)
		end
	end
end

-- Nove staveniste. Vraci false, kdyz deti modelu jeste nedorazily.
local function zacit(vec: Instance): boolean
	local stavi = Staveniste.precist(vec)
	if not stavi or vec.Parent == nil then
		return vec.Parent == nil
	end
	local v = poznat(vec)
	local obsah: Instance? = if v and v.typ == "zahon" then v.zdroj.Parent else vec.Parent
	local ostrov = obsah and obsah.Parent
	if not v or not obsah or obsah.Name ~= "Obsah" or not ostrov or not ostrov:IsA("Model") then
		return false
	end
	local klic = `{ostrov.Name}/{vec.Name}`
	local stare = mista[klic]
	if stare and stare.v.vec == vec and stare.stavi.nova == stavi.nova then
		stare.stavi = stavi
		return true
	end
	if stare and stare.obsah == obsah and stare.stavi.nova == stavi.nova and stare.stavi.konec == stavi.konec then
		pripojit(stare, v) -- stejna stavba, jen novy model
		return true
	elseif stare then
		zrusit(stare)
	end
	local m: Misto = {
		klic = klic, jmeno = vec.Name, model = ostrov, obsah = obsah, v = v, stavi = stavi,
		moje = ostrov:GetAttribute("VlastnikId") == hrac.UserId, sada = nil, spojeni = nil, gui = {}, kolize = {}, vyska = 1,
		detail = nil, dal = math.huge, mereni = 0, chybi = nil, padlDil = false,
	}
	mista[klic] = m
	pripojit(m, v)
	return true
end

local function fronta()
	if #ceka == 0 then
		return
	end
	local dal = {}
	for _, c in ceka do
		local ok, vysledek = pcall(zacit, c.vec)
		if not ok then
			warn("[Stavebnik]", vysledek)
		elseif not vysledek and c.pokusu > 1 then
			c.pokusu -= 1
			table.insert(dal, c)
		end
	end
	ceka = dal
end

local function snimek(dt: number)
	fronta()
	local ted = os.clock()
	local kamera = workspace.CurrentCamera
	postaveno = false
	if next(mista) ~= nil then
		local server = workspace:GetServerTimeNow()
		for _, m in mista do
			local ok, chyba = pcall(krokMista, m, ted, server, dt, kamera)
			if not ok then
				warn("[Stavebnik]", chyba)
				zrusit(m) -- chyba nesmi nechat stavbu schovanou
			end
		end
	end
	for i = #dohry, 1, -1 do
		local h = dohry[i]
		local ok, bezi = pcall(krokDohry, h, ted, dt, kamera)
		if not ok or not bezi then
			if not ok then
				warn("[Stavebnik]", bezi)
				for _, k in h.kusy do
					k.dil.CFrame = k.cf
				end
				if h.koren then
					h.koren:SetAttribute("EfektHotov", true)
				end
				if h.detail then
					h.detail.slozka:Destroy()
				end
			end
			table.remove(dohry, i)
		end
	end
end

function Stavebnik.start()
	rodicVseho = Instance.new("Folder")
	rodicVseho.Name = "BuildSites"
	rodicVseho.Parent = workspace
	task.spawn(pripravitZvuk)
	local function pribylo(vec: Instance)
		if vec:IsDescendantOf(workspace) then
			table.insert(ceka, { vec = vec, pokusu = POKUSU })
		end
	end
	CollectionService:GetInstanceAddedSignal(Staveniste.STITEK):Connect(pribylo)
	for _, vec in CollectionService:GetTagged(Staveniste.STITEK) do
		pribylo(vec)
	end
	RunService.PreRender:Connect(snimek)
	RunService.Heartbeat:Connect(fronta)
end

return Stavebnik
