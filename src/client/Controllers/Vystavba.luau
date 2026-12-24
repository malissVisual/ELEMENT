--!strict
-- Vystavba (zadani autora 20. 12.: vizualni stranka). Stavby se nemeni strihem:
--   nova farma, arena, chovna, dojo a habitat    -> staveniste se stavebnikem, stavi se cely svuj cas. Ridi ho
--                                                   Controllers/Stavebnik, tady se jen zapise, ze pribyly.
--   nova ozdoba a budova dostavena z ruiny       -> stoji hned: dily vyskoci na svem miste od zeme nahoru (1,2 s)
--   vylepsena farma nebo habitat (konec          -> novy model se rychle prestavi (0,6 s), hvezdy
--   rekonstrukce)                                   Zadny dil neleti vzduchem (autor 24. 12.).
--   presunuta stavba                             -> kratke dosednuti z vysky s prachem (0,22 s)
-- Jen na klientovi a jen na pohled. Server posila hotovy model a nic noveho po siti nechodi:
-- zmenu pozname podle toho, co se objevilo ve slozce Obsah ostrova, a porovname to s tim, co tam bylo.
--   Arena, BreedingDen   atribut Misto (Systems/Budovy)
--   Ozdoba_<i>           atribut Misto (Systems/Dekorace); hybe s ni Controllers/Dekorace, ktery na konec rustu pocka
--   Habitat_<id>         atribut Podpis "zivel,uroven,ostrov,x,z,strana,otoceni;..." (Systems/Tvorove), hybe se model Home
--   Farma                stavi se znovu pri kazde obnove ostrova; farmy v ni pozname podle Dum_<i>
--                        (atribut Uroven) a mista desky Zahon_<i> (Systems/Farma)
--
-- Pri nacteni ostrova (prichod hrace, navsteva) efekt nehraje: dokud na ostrove nestoji vez (Lihen)
-- a od posledniho prirustku neubehla sekunda klidu, jen si zapisujeme, co tam je.
-- Se zapnutym StreamingEnabled se cizi ostrovy nacitaji po kouskach podle vzdalenosti, proto se tam
-- efekty hraji jen na vlastnim ostrove (ten ma hrac nacteny cely).
--
-- Co se nehybe:
--   neviditelne dily (ArenaDoor, DenDoor, Hit): visi na nich vyzvy a klikani,
--   zakladova deska (plocha podlaha u zeme): muze na ni stat postava,
--   State (rodice a vejce v chovne), Fight (souboj v arene), mazlicci a mince: ridi je jine moduly,
--   dily, kterymi hybe Controllers/Pohyby (plameny, srdce, vetrnik...): ty jsou po dobu rustu jen
--   skryte pres LocalTransparencyModifier, at si Pohyby nezapamatuji posunute misto.
-- Puvodni CFrame a velikost kazdeho dilu si pamatujeme a na konci je vracime presne.
local Debris = game:GetService("Debris")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Staveniste = require(ReplicatedStorage.Shared.Staveniste)
local Texty = require(ReplicatedStorage.Shared.Texty)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sceny = require(script.Parent.Parent.Sceny)
local Zem = require(script.Parent.Parent.Zem)
local Okna = require(script.Parent.Parent.Okna)
local Prochazka = require(script.Parent.Prochazka)
local Zvuky = require(script.Parent.Zvuky)

local Vystavba = {}

local hrac = Players.LocalPlayer

local ROZFAZOVANI = 0.9 -- o kolik pozdeji nez spodek vyskoci nejvyssi dil
local ROZFAZOVANI_PRESTAVBY = 0.3
local VYSKOK = 0.3 -- jak dlouho roste jeden dil
local DOSKOK = 0.42 -- hotova stavba se smrskne, protahne a usadi
local ZESPODU = 0.55 -- o kolik studu niz dil na svem miste zacina
local KLEPANI = 0.1 -- nejmin sekund mezi dvema klepnutimi
local SLYSET = 90
local DOBA_DOSEDU = 0.22
local VYSKA_DOSEDU = 1.6
local KLID = 1 -- sekund bez prirustku, po kterych je ostrov nacteny
local NEJMENSI = 0.02 -- meritko dilu, ktery jeste nevyrostl
local POKUSU = 60 -- kolikrat (dvakrat za snimek) zkusime, jestli uz dorazily deti noveho modelu
local PRESAH = 1.25 -- prekmit: dil prerostne asi o 6 % a vrati se

-- Film nove velke stavby
local FILM_TRVA = 3.9
local FILM_NAJEZD = 0.5
local FILM_NAPIS = 0.7
local FILM_DALKA = 60 -- hrac dal od stavby ho nedostane
local VELKE: { [string]: { jmeno: string, strana: number } } = {
	Arena = { jmeno = Texty.ARENA, strana = Stavby.ARENA },
	BreedingDen = { jmeno = Texty.CHOVNA, strana = Stavby.CHOVNA },
	TrainingDojo = { jmeno = Texty.DOJO.jmeno, strana = Stavby.DOJO },
}

local PRACH = Color3.fromRGB(226, 214, 190)
local ZLATA = Color3.fromRGB(255, 214, 92)
local BILA = Color3.fromRGB(255, 255, 255)

-- Dily, kterymi hybe Controllers/Pohyby (jmena z V_HABITATU a ozdobyBudovy)
local CIZI: { [string]: boolean } = {
	ArenaFlame = true,
	Heart = true,
	Blade = true,
	Hub = true,
	Flame = true,
	Crystal = true,
	Jet = true,
	Spray = true,
	Lily = true,
	Cloud = true,
}
-- Podstromy, ktere ridi jiny modul nebo server meni za behu
local MIMO: { [string]: boolean } = { State = true, Fight = true, Coin = true }

type Dil = {
	dil: BasePart,
	cf: CFrame,
	velikost: Vector3,
	spodek: number, -- vyska spodni hrany nad zemi
	skryty: boolean, -- jen schovany (dil ridi Pohyby), jinak se hybe a roste
	hotovo: boolean,
	pevny: boolean, -- puvodni CanCollide: rostouci dily do hrace nestrkaji
}

type Animace = {
	druh: string, -- "rust", "prestavba", "dosed"
	od: number,
	rozfazovani: number,
	koren: Instance,
	patri: (dil: BasePart) -> boolean,
	dily: { Dil },
	zname: { [BasePart]: boolean },
	zeme: number,
	vyska: number?, -- vyska stavby nad zemi, znama od prvniho snimku
	spojeni: RBXScriptConnection?,
	prach: boolean, -- prach na zacatku uz vyletel
	moje: boolean, -- vlastni ostrov: je i slyset
	stred: Vector3,
	klepOd: number,
}

type Ceka = { vec: Instance, pokusu: number, ticho: boolean }

type Ostrov = {
	id: number,
	model: Instance,
	obsah: Instance,
	usazeno: boolean,
	maVez: boolean,
	klidDo: number,
	zname: { [string]: string }, -- co na ostrove stoji: klic stavby -> podpis (uroven a misto)
	cekaji: { Ceka },
	spojeni: { RBXScriptConnection },
	efektu: number,
}

local ostrovy: { [Instance]: Ostrov } = {}
local dalsiId = 0
local animace: { [string]: Animace } = {}

------------------------------------------------------------------------
-- Castice
------------------------------------------------------------------------

local function kotva(misto: CFrame, velikost: Vector3, zivot: number): Part
	local dil = Instance.new("Part")
	dil.Name = "Effect"
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanQuery = false
	dil.CanTouch = false
	dil.CastShadow = false
	dil.Transparency = 1
	dil.Size = velikost
	dil.CFrame = misto
	dil.Parent = workspace
	Debris:AddItem(dil, zivot)
	return dil
end

-- Oblacky prachu po cele plose pudorysu
function Vystavba.prach(stred: CFrame, sirka: number, hloubka: number, kolik: number)
	local dil = kotva(stred * CFrame.new(0, 0.4, 0), Vector3.new(math.max(sirka, 2), 0.4, math.max(hloubka, 2)), 2.5)
	local zdroj = Instance.new("ParticleEmitter")
	zdroj.Name = "Dust"
	zdroj.Enabled = false
	zdroj.Texture = "rbxasset://textures/particles/smoke_main.dds" -- stejna jako prach pod nohama (Drobnosti)
	zdroj.Color = ColorSequence.new(PRACH)
	zdroj.EmissionDirection = Enum.NormalId.Top
	zdroj.SpreadAngle = Vector2.new(75, 75)
	zdroj.Speed = NumberRange.new(3, 7)
	zdroj.Lifetime = NumberRange.new(0.6, 1.1)
	zdroj.Drag = 3
	zdroj.Acceleration = Vector3.new(0, 1.5, 0)
	zdroj.Rotation = NumberRange.new(0, 360)
	zdroj.RotSpeed = NumberRange.new(-60, 60)
	zdroj.LightEmission = 0
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.4) })
	zdroj.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	zdroj.Parent = dil
	zdroj:Emit(kolik)
end

-- Hvezdicky do vsech stran nad hotovou stavbou
function Vystavba.hvezdy(misto: Vector3)
	local dil = kotva(CFrame.new(misto), Vector3.one, 2.5)
	for _, barva in { ZLATA, BILA } do
		local zdroj = Instance.new("ParticleEmitter")
		zdroj.Name = "Stars"
		zdroj.Enabled = false
		zdroj.Color = ColorSequence.new(barva, ZLATA)
		zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		zdroj.Lifetime = NumberRange.new(0.7, 1.2)
		zdroj.Speed = NumberRange.new(9, 17)
		zdroj.EmissionDirection = Enum.NormalId.Top
		zdroj.SpreadAngle = Vector2.new(180, 180)
		zdroj.Acceleration = Vector3.new(0, -16, 0)
		zdroj.RotSpeed = NumberRange.new(-200, 200)
		zdroj.Rotation = NumberRange.new(0, 360)
		zdroj.LightEmission = 0.6
		zdroj.Parent = dil
		zdroj:Emit(14)
	end
end

------------------------------------------------------------------------
-- Pohyb dilu
------------------------------------------------------------------------

-- Polovina vysky dilu ve svete (i kdyz je natoceny)
local function pulVysky(cf: CFrame, velikost: Vector3): number
	return (math.abs(cf.RightVector.Y) * velikost.X + math.abs(cf.UpVector.Y) * velikost.Y + math.abs(cf.LookVector.Y) * velikost.Z) / 2
end

-- Dil v podstromu, ktery ridi nekdo jiny (souboj, rodice v chovne, mince)?
function Vystavba.mimo(dil: Instance, koren: Instance): boolean
	local rodic = dil.Parent
	while rodic and rodic ~= koren do
		if MIMO[rodic.Name] then
			return true
		end
		rodic = rodic.Parent
	end
	return false
end

-- Dily, se kterymi za behu hybe jiny modul: na stavenisti se jen schovaji a ukazou
function Vystavba.cizi(dil: BasePart): boolean
	return CIZI[dil.Name] == true
end

-- Poskok hotove stavby: u = 0 az 1. Kazdy dil se posune vuci stredu na zemi, velikost se nemeni.
function Vystavba.smrsteni(cf: CFrame, stred: Vector3, u: number): CFrame
	local vlna = math.sin(u * 2 * math.pi) * (1 - u)
	local r = cf.Position - stred
	return CFrame.new(stred.X + r.X * (1 + 0.035 * vlna), stred.Y + r.Y * (1 - 0.08 * vlna), stred.Z + r.Z * (1 + 0.035 * vlna)) * cf.Rotation
end

local function vratitDil(d: Dil)
	d.hotovo = true
	local dil = d.dil
	if dil.Parent == nil then
		return -- server mezitim model vymenil
	end
	if d.skryty then
		dil.LocalTransparencyModifier = 0
	else
		dil.Size = d.velikost
		dil.CFrame = d.cf
		dil.CanCollide = d.pevny
	end
end

-- Stav dilu na zacatku efektu: malinky u zeme, nebo zvednuty nad svym mistem, nebo skryty
local function pripravitDil(a: Animace, d: Dil)
	local dil = d.dil
	if d.skryty then
		dil.LocalTransparencyModifier = 1
	elseif a.druh == "dosed" then
		dil.CFrame = d.cf + Vector3.new(0, VYSKA_DOSEDU, 0)
	else
		if a.druh == "rust" then
			dil.CanCollide = false
		end
		dil.Size = d.velikost * NEJMENSI
		dil.CFrame = d.cf - Vector3.new(0, ZESPODU, 0)
	end
end

local function pridatDil(a: Animace, dil: BasePart)
	if a.zname[dil] or dil.Transparency >= 0.99 or not a.patri(dil) then
		return
	end
	a.zname[dil] = true
	local cf, velikost = dil.CFrame, dil.Size
	local spodek = cf.Position.Y - pulVysky(cf, velikost) - a.zeme
	local vyska = pulVysky(cf, velikost) * 2
	-- Zakladova deska zustava stat: plocha, siroka a u zeme
	if spodek <= 0.6 and vyska <= 1.3 and math.min(velikost.X, velikost.Z) >= 6 then
		return
	end
	local d: Dil = { dil = dil, cf = cf, velikost = velikost, spodek = spodek, skryty = CIZI[dil.Name] == true, hotovo = false, pevny = dil.CanCollide }
	table.insert(a.dily, d)
	pripravitDil(a, d)
end

local function ukoncit(klic: string, a: Animace)
	animace[klic] = nil
	if a.spojeni then
		a.spojeni:Disconnect()
		a.spojeni = nil
	end
	for _, d in a.dily do
		if not d.hotovo or not d.skryty then
			vratitDil(d) -- i ty, ktere na konci poskocily s celou stavbou
		end
	end
	if a.koren.Parent then
		a.koren:SetAttribute("EfektHotov", true)
	end
end

-- Pripoji animaci k (novemu) modelu: sebere dily a nastavi je podle toho, kolik casu uz ubehlo.
local function pripojit(a: Animace, koren: Instance, zdroj: Instance, patri: (dil: BasePart) -> boolean)
	if a.spojeni then
		a.spojeni:Disconnect()
	end
	a.koren = koren
	a.patri = patri
	a.dily = {}
	a.zname = {}
	a.vyska = nil
	for _, d in zdroj:GetDescendants() do
		if d:IsA("BasePart") then
			pridatDil(a, d)
		end
	end
	-- Dily, ktere ze site dorazi az po modelu
	a.spojeni = zdroj.DescendantAdded:Connect(function(d: Instance)
		if d:IsA("BasePart") then
			pridatDil(a, d)
		end
	end)
	koren:SetAttribute("Efekt", a.druh)
end

-- Krivka rustu: vyjede pres 1 a vrati se (back out)
local function prekmit(t: number): number
	local u = t - 1
	return 1 + (PRESAH + 1) * u * u * u + PRESAH * u * u
end

local function krokAnimace(klic: string, a: Animace, ted: number)
	local ubehlo = ted - a.od
	-- Rozmery stavby zname az v prvnim snimku, kdy uz jsou dily nactene
	local vyska = a.vyska
	if vyska == nil then
		local nejvys = 1
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, d in a.dily do
			nejvys = math.max(nejvys, d.spodek)
			local p = d.cf.Position
			x0, x1, z0, z1 = math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
		end
		vyska = nejvys
		if #a.dily > 0 then
			a.stred = Vector3.new((x0 + x1) / 2, a.zeme, (z0 + z1) / 2)
			a.vyska = nejvys -- bez dilu (model jeste nedorazil) to zkusime v dalsim snimku znovu
		end
		if not a.prach and #a.dily > 0 then
			a.prach = true
			if a.druh ~= "dosed" then
				Vystavba.prach(CFrame.new((x0 + x1) / 2, a.zeme, (z0 + z1) / 2), x1 - x0 + 2, z1 - z0 + 2, if a.druh == "rust" then 26 else 16)
			end
		end
	end
	local stoji = a.rozfazovani + VYSKOK -- posledni dil je na miste
	local konec = if a.druh == "dosed" then DOBA_DOSEDU else stoji + DOSKOK
	if ubehlo >= konec then
		-- Stred a vrch stavby pro prach a hvezdy
		local x0, x1, z0, z1, vrch = math.huge, -math.huge, math.huge, -math.huge, a.zeme
		for _, d in a.dily do
			local p = d.cf.Position
			x0, x1, z0, z1 = math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
			vrch = math.max(vrch, p.Y + pulVysky(d.cf, d.velikost))
		end
		local zive = #a.dily > 0 and a.koren.Parent ~= nil
		ukoncit(klic, a)
		if zive then
			if a.druh == "dosed" then
				Vystavba.prach(CFrame.new((x0 + x1) / 2, a.zeme, (z0 + z1) / 2), x1 - x0 + 2, z1 - z0 + 2, 18)
			else
				local dole = Vector3.new((x0 + x1) / 2, a.zeme, (z0 + z1) / 2)
				local sirka = math.clamp(math.max(x1 - x0, z1 - z0), 4, 24)
				Vystavba.hvezdy(Vector3.new(dole.X, vrch + 1, dole.Z))
				Sceny.castice("BuildEffect", dole + Vector3.new(0, 0.8, 0), {
					barva = ZLATA,
					barva2 = BILA,
					pocet = 26,
					velikost = 1.1,
					rychlost = NumberRange.new(sirka * 1.6, sirka * 1.8),
					zivot = NumberRange.new(0.5, 0.75),
					rozptyl = 0,
					tiha = 0,
					brzda = 3,
					kolem = true,
				})
				Prochazka.oslava(Vector3.new((x0 + x1) / 2, a.zeme, (z0 + z1) / 2), 34, 1.2)
			end
		end
		return
	end
	if a.druh == "dosed" then
		local p = ubehlo / DOBA_DOSEDU
		local nad = Vector3.new(0, VYSKA_DOSEDU * (1 - p * p), 0) -- pada cim dal rychleji
		for _, d in a.dily do
			if not d.hotovo and not d.skryty and d.dil.Parent then
				d.dil.CFrame = d.cf + nad
			end
		end
		return
	end
	if ubehlo >= stoji then
		-- Vsechno stoji: cela stavba se smrskne, protahne a usadi
		local u = (ubehlo - stoji) / DOSKOK
		for _, d in a.dily do
			if d.skryty or d.dil.Parent == nil then
				if not d.hotovo then
					vratitDil(d)
				end
			else
				d.dil.Size = d.velikost
				d.dil.CFrame = Vystavba.smrsteni(d.cf, a.stred, u)
			end
		end
		return
	end
	for _, d in a.dily do
		if d.hotovo then
			continue
		end
		local rada = math.clamp(d.spodek / vyska, 0, 1)
		local t = (ubehlo - a.rozfazovani * rada) / VYSKOK
		if t <= 0 then
			continue -- jeste ceka malinky na svem miste
		elseif t >= 1 or d.dil.Parent == nil then
			vratitDil(d)
			-- Dil sedi: klepnuti cim dal vys
			if not d.skryty and d.dil.Parent and ubehlo - a.klepOd >= KLEPANI then
				a.klepOd = ubehlo
				local kamera = workspace.CurrentCamera
				if a.moje and kamera and (kamera.CFrame.Position - a.stred).Magnitude < SLYSET then
					Zvuky.hrat("dosed", 0.85 + 0.6 * ubehlo / stoji)
				end
			end
		elseif d.skryty then
			vratitDil(d) -- ukaze se ve chvili, kdy na nej prisla rada
		else
			local p = prekmit(t)
			d.dil.Size = d.velikost * math.max(p, NEJMENSI)
			d.dil.CFrame = d.cf - Vector3.new(0, ZESPODU * (1 - p), 0)
		end
	end
end

-- Vyska zeme pod stavbou: na terasach Farmlandu je vys nez travnik. Bez toho se prach zvedal pod zemi.
local function zemePod(o: Ostrov, koren: Instance): number
	local povrch = (o.model :: Model):GetPivot()
	return if koren:IsA("PVInstance") then Zem.pod(povrch, koren:GetPivot().Position) else povrch.Position.Y
end

-- Spusti efekt, nebo v nem pokracuje na novem modelu (farma se stavi znovu pri kazde obnove ostrova)
local function spustit(o: Ostrov, klic: string, druh: string, koren: Instance, zdroj: Instance, patri: (dil: BasePart) -> boolean)
	local cely = `{o.id}/{klic}`
	local stara = animace[cely]
	if stara then
		ukoncit(cely, stara)
	end
	local a: Animace = {
		druh = druh,
		od = os.clock(),
		rozfazovani = if druh == "prestavba" then ROZFAZOVANI_PRESTAVBY else ROZFAZOVANI,
		koren = koren,
		patri = patri,
		dily = {},
		zname = {},
		zeme = zemePod(o, koren),
		vyska = nil,
		spojeni = nil,
		prach = false,
		moje = o.model:GetAttribute("VlastnikId") == hrac.UserId,
		stred = koren:IsA("PVInstance") and koren:GetPivot().Position or Vector3.zero,
		klepOd = 0,
	}
	animace[cely] = a
	pripojit(a, koren, zdroj, patri)
	o.efektu += 1
	o.obsah:SetAttribute("Efektu", o.efektu)
end

------------------------------------------------------------------------
-- Co se na ostrove zmenilo
------------------------------------------------------------------------

-- Zmena podpisu "uroven|misto": nova stavba, vyssi uroven, nebo jine misto
-- ticho = vec dorazila pri nacitani ostrova: jen si ji zapiseme
local function coSeStalo(o: Ostrov, klic: string, uroven: number, misto: string, ticho: boolean): string?
	local novy = `{uroven}|{misto}`
	local stary = o.zname[klic]
	o.zname[klic] = novy
	if ticho or stary == novy then
		return nil
	end
	if stary == nil then
		return "rust"
	end
	local casti = string.split(stary, "|")
	local driv = tonumber(casti[1]) or 0
	if uroven > driv then
		return "prestavba"
	elseif casti[2] ~= misto then
		return "dosed"
	end
	return nil
end

-- Novou stavbu, na ktere se teprve pracuje, ukazuje po dilech Controllers/Stavebnik
local function naStavenisti(vec: Instance): boolean
	return CollectionService:HasTag(vec, Staveniste.STITEK) and vec:GetAttribute("StaveniNova") == true
end

local function vsechno(_: BasePart): boolean
	return true
end

-- Kratky film dokoncene velke stavby (arena, chovna, dojo) na vlastnim ostrove. Jen kdyz hrac stoji u ni a nema
-- otevrene okno: na stavbu se cekalo a mezitim muze delat neco jineho. Kamera zacne na strane, odkud se hrac diva.
function Vystavba.film(ostrovModel: Instance, model: Instance, zeme: number)
	local velka = VELKE[model.Name]
	local kamera = workspace.CurrentCamera
	local postava = hrac.Character
	if not velka or not kamera or not postava or not model:IsA("PVInstance") or ostrovModel:GetAttribute("VlastnikId") ~= hrac.UserId then
		return
	end
	local p = model:GetPivot().Position
	local stred = Vector3.new(p.X, zeme + 2, p.Z)
	if (postava:GetPivot().Position - stred).Magnitude > FILM_DALKA or not Okna.volno() or not Sceny.muzeFilm(1) then
		return
	end
	local ode = (kamera.CFrame.Position - stred) * Vector3.new(1, 0, 1)
	local smer = if ode.Magnitude > 1 then ode.Unit else Vector3.zAxis
	local napsano = false
	local f: Sceny.Film? = nil
	f = Sceny.film({
		jmeno = "BuildScene",
		vaha = 1,
		najezd = FILM_NAJEZD,
		nejdele = FILM_TRVA + 2,
		zaber = function(t: number)
			if t >= FILM_TRVA or model.Parent == nil then
				return nil
			end
			if t >= FILM_NAPIS and not napsano then
				napsano = true
				Sceny.napsat(f, { maly = Texty.STAVBA_HOTOVA, velky = velka.jmeno })
			end
			local u = t / FILM_TRVA
			local kam = CFrame.Angles(0, math.rad(-20 + 40 * Sceny.hladce(u)), 0):VectorToWorldSpace(smer)
			local kde = stred + kam * (velka.strana * 1.35 - 2 * u) + Vector3.new(0, 11 - 2 * u, 0)
			return CFrame.lookAt(kde, stred), 58
		end,
	})
end

-- Co patri k jedne farme v modelu Farma: domek a k nemu plot, radky a cedule nad jeho deskou (bez rostlin a cizich domku)
function Vystavba.patriFarme(model: Instance, dum: Instance, deska: BasePart): (dil: BasePart) -> boolean
	local stred, pul = deska.CFrame, deska.Size.X / 2 + 0.6
	return function(dil: BasePart): boolean
		if dil:IsDescendantOf(dum) then
			return true
		end
		local rodic = dil.Parent
		while rodic and rodic ~= model do
			if string.sub(rodic.Name, 1, 4) == "Dum_" or string.sub(rodic.Name, 1, 6) == "Uroda_" then
				return false
			end
			rodic = rodic.Parent
		end
		local p = stred:PointToObjectSpace(dil.Position)
		return math.abs(p.X) <= pul and math.abs(p.Z) <= pul
	end
end

-- Arena a chovna: cely model krome souboje a stavu krizeni
local function budova(o: Ostrov, model: Instance, ticho: boolean)
	local misto = model:GetAttribute("Misto")
	local udalost = coSeStalo(o, model.Name, 1, if typeof(misto) == "string" then misto else "", ticho)
	if udalost and not naStavenisti(model) then
		spustit(o, model.Name, udalost, model, model, function(dil: BasePart): boolean
			return not Vystavba.mimo(dil, model)
		end)
	end
end

-- Habitat: hybe se jen model Home (plot, podlaha, kulisy). Vraci false, kdyz jeste nedorazil.
local function habitat(o: Ostrov, slozka: Instance, ticho: boolean): boolean
	local podpis = slozka:GetAttribute("Podpis")
	if typeof(podpis) ~= "string" then
		return true
	end
	-- "zivel,uroven,ostrov,x,z,strana;mazlicci"
	local stavba = string.split(string.split(podpis, ";")[1], ",")
	local uroven = tonumber(stavba[2]) or 1
	local misto = `{stavba[3]}:{stavba[4]}:{stavba[5]}:{stavba[7] or "0"}` -- ostrov, x, z a otoceni
	local domov = slozka:FindFirstChild("Home")
	if not domov then
		return false
	end
	local udalost = coSeStalo(o, slozka.Name, uroven, misto, ticho)
	if naStavenisti(slozka) then
		return true
	elseif udalost then
		spustit(o, slozka.Name, udalost, domov, domov, vsechno)
	else
		-- Vybeh se prestavel uprostred efektu (pribyl obyvatel): efekt pokracuje na novem modelu
		local a = animace[`{o.id}/{slozka.Name}`]
		if a and a.koren ~= domov then
			pripojit(a, domov, domov, vsechno)
		end
	end
	return true
end

-- Farma: jednotlive farmy podle Dum_<i>. Vraci false, kdyz deti jeste nedorazily.
local function farma(o: Ostrov, model: Instance, ticho: boolean): boolean
	local nejaky = false
	for _, dum in model:GetChildren() do
		local cislo = string.match(dum.Name, "^Dum_(%d+)$")
		if not cislo then
			continue
		end
		nejaky = true
		local deska = model:FindFirstChild("Zahon_" .. cislo)
		local urovenAtribut = dum:GetAttribute("Uroven")
		if not deska or not deska:IsA("BasePart") or typeof(urovenAtribut) ~= "number" then
			continue
		end
		local stred = deska.CFrame
		-- Misto i otoceni: farma otocena na miste si take "dosedne"
		local _, uhel = stred:ToOrientation()
		local misto = `{math.round(stred.Position.X * 10)}:{math.round(stred.Position.Z * 10)}:{math.round(math.deg(uhel) / 90) % 4}`
		local patri = Vystavba.patriFarme(model, dum, deska)
		local klic = dum.Name
		local udalost = coSeStalo(o, klic, urovenAtribut, misto, ticho)
		if naStavenisti(dum) then
			continue
		elseif udalost == "prestavba" then
			-- Vylepseni: prestavi se jen domek, zahon s plotem zustava
			spustit(o, klic, udalost, dum, dum, vsechno)
		elseif udalost then
			spustit(o, klic, udalost, dum, model, patri)
		else
			-- Farma se prestavela uprostred efektu: ten pokracuje na novem modelu se stejnym casem
			local a = animace[`{o.id}/{klic}`]
			if a and a.druh == "prestavba" then
				pripojit(a, dum, dum, vsechno)
			elseif a then
				pripojit(a, dum, model, patri)
			end
		end
	end
	return nejaky or #model:GetChildren() > 0
end

-- Zpracuje jednu vec, ktera pribyla v Obsah. Vraci false, kdyz je potreba pockat na jeji deti.
local function zpracovat(o: Ostrov, c: Ceka): boolean
	local vec = c.vec
	if vec.Parent ~= o.obsah then
		return true
	end
	local jmeno = vec.Name
	if jmeno == "Arena" or jmeno == "BreedingDen" or jmeno == "TrainingDojo" or string.sub(jmeno, 1, 7) == "Ozdoba_" then
		budova(o, vec, c.ticho)
	elseif string.sub(jmeno, 1, 8) == "Habitat_" then
		return habitat(o, vec, c.ticho)
	elseif jmeno == "Farma" then
		return farma(o, vec, c.ticho)
	end
	return true
end

-- Nova vec v Obsah: nejdriv rozhodne, jestli se ostrov teprve nacita
local function pribylo(o: Ostrov, vec: Instance)
	local ted = os.clock()
	if not o.usazeno then
		if o.maVez and ted >= o.klidDo then
			o.usazeno = true
		else
			if vec.Name == "Lihen" then
				o.maVez = true
			end
			if o.maVez then
				o.klidDo = ted + KLID
			end
		end
	end
	table.insert(o.cekaji, { vec = vec, pokusu = POKUSU, ticho = not o.usazeno })
end

local function opustit(model: Instance)
	local o = ostrovy[model]
	if not o then
		return
	end
	ostrovy[model] = nil
	for _, s in o.spojeni do
		s:Disconnect()
	end
	local predpona = `{o.id}/`
	for klic, a in animace do
		if string.sub(klic, 1, #predpona) == predpona then
			ukoncit(klic, a)
		end
	end
end

local function sledovat(model: Instance, obsah: Instance)
	opustit(model)
	-- Se streamovanim jen vlastni ostrov: cizi se nacita po kouskach a vypadalo by to jako stavba
	if workspace.StreamingEnabled and model:GetAttribute("VlastnikId") ~= hrac.UserId then
		return
	end
	dalsiId += 1
	local o: Ostrov = {
		id = dalsiId,
		model = model,
		obsah = obsah,
		usazeno = false,
		maVez = obsah:FindFirstChild("Lihen") ~= nil,
		klidDo = os.clock() + KLID,
		zname = {},
		cekaji = {},
		spojeni = {},
		efektu = 0,
	}
	ostrovy[model] = o
	-- Co uz stoji, jen zapiseme (usazeno je false, takze se nic nespusti)
	for _, vec in obsah:GetChildren() do
		table.insert(o.cekaji, { vec = vec, pokusu = POKUSU, ticho = true })
	end
	table.insert(o.spojeni, obsah.ChildAdded:Connect(function(vec: Instance)
		pribylo(o, vec)
	end))
	-- Stavba, ktera zmizela a hned se nevratila (presun ji vraci v temze snimku), se zapomene:
	-- kdyby ji hrac postavil znovu, je to zase nova stavba.
	table.insert(o.spojeni, obsah.ChildRemoved:Connect(function(vec: Instance)
		local jmeno = vec.Name
		if o.zname[jmeno] == nil then
			return
		end
		task.delay(0.5, function()
			if ostrovy[model] == o and obsah:FindFirstChild(jmeno) == nil then
				o.zname[jmeno] = nil
			end
		end)
	end))
end

local function ostrov(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local obsah = model:FindFirstChild("Obsah")
	if obsah then
		sledovat(model, obsah)
	end
	model.ChildAdded:Connect(function(dite: Instance)
		if dite.Name == "Obsah" then
			sledovat(model, dite)
		end
	end)
	model.ChildRemoved:Connect(function(dite: Instance)
		local o = ostrovy[model]
		if o and o.obsah == dite then
			opustit(model)
		end
	end)
end

-- Co pribylo na ostrovech: rozhodne, jestli jde o stavbu, vylepseni nebo presun, a pripravi dily.
-- Bezi pred vykreslenim i po simulaci, at se novy model neukaze ani na jeden snimek hotovy.
local function fronta()
	for _, o in ostrovy do
		if #o.cekaji == 0 then
			continue
		end
		local dal: { Ceka } = {}
		for _, c in o.cekaji do
			local ok, hotovo = pcall(zpracovat, o, c)
			if ok and not hotovo and c.pokusu > 1 then
				c.pokusu -= 1
				table.insert(dal, c)
			elseif not ok then
				warn("[Vystavba]", hotovo)
			end
		end
		o.cekaji = dal
	end
end

local function snimek()
	fronta()
	local ted = os.clock()
	for klic, a in animace do
		local ok, chyba = pcall(krokAnimace, klic, a, ted)
		if not ok then
			-- Chyba nesmi nechat stavbu zmensenou: vsechno vratime a efekt zahodime
			warn("[Vystavba]", chyba)
			ukoncit(klic, a)
		end
	end
end

function Vystavba.start()
	local slozka = workspace:WaitForChild("Ostrovy")
	for _, model in slozka:GetChildren() do
		ostrov(model)
	end
	slozka.ChildAdded:Connect(ostrov)
	RunService.PreRender:Connect(snimek)
	RunService.Heartbeat:Connect(fronta)
end

return Vystavba
