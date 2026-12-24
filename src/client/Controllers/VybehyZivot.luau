--!strict
-- Zivot ve vybezich (24. 12.): kazdy zivel ma vlastni maly svet, ktery se hybe. Lava bubla a pousti jiskry,
-- voda dela kruhy a pada z vodopadu, v lese se vznasi pyl, houby dychaji a podel plotu leze snek,
-- nad vzdusnym vybehem krouzi bourkovy mracek s blesky. Hracky z Vybehy se hybou take.
--
-- Vsechno je mistni a jen u nejvys CTI vybehu do DOSAH studu od postavy; kdyz hrac odejde, dily zmizi a vybeh
-- se vrati do puvodniho stavu. Polohy se pocitaji od podlahy (dil Base), takze presunuty vybeh nic neutrhne.
-- Dily vybehu, ktere hybe Controllers/Pohyby (prime deti Home), se tu nemeni. Cerstve postaveny vybeh nejdriv
-- doroste (Controllers/Vystavba), zit zacne az potom.
--
-- Vybeh mimo zaber kamery (client/Zaber) stoji. Skoro vsechno se pocita z casu, po navratu je hned na spravnem miste.
-- Barva a velikost se pisou, jen kdyz se opravdu zmenily: kazdy zapis znamena novou geometrii dilu.
--
-- Vybaveni pouzivaji mazlicci (Controllers/Prochazka): strcit() rozpohybuje hracku na jeden cyklus, jist()
-- vyprazdni misku a za chvili se zase naplni, nasypat() shodi sousta shora. V noci se ve dverich domecku sviti.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Sceny = require(script.Parent.Parent.Sceny)
local Zaber = require(script.Parent.Parent.Zaber)
local DenNoc = require(script.Parent.DenNoc)

local VybehyZivot = {}

local hrac = Players.LocalPlayer
local rgb = Color3.fromRGB

local DOSAH = 55
local CTI = 4
local PREHLED = 0.5 -- jak casto se vybira, ktere vybehy ziji
local DOROST = 1.6 -- jak stary musi model byt, nez se ho dotkneme
local DVE_PI = math.pi * 2
local BILA = Color3.new(1, 1, 1)
local PODLAHA = 0.37 -- vrch kruhu nad stredem dilu Base
-- Jak dlouho trva jedno strceni do hracky, nez je zase na svem miste
local CYKLUS: { [string]: number } = { mic = 2.4, kachna = 1.5, houpacka = 1.5, drak = 2.6 }
local CYKLUS_JINY = 2.4
local PRAZDNA = 3 -- jak dlouho po jidle zustane miska prazdna
local PLNENI = 0.6
local SYPANI = 0.8
local OKNO = rgb(255, 196, 104) -- svetlo ve dverich domecku

type Usporadani = { dil: BasePart, rel: CFrame, barva: Color3, velikost: Vector3, stupen: number? }
type Vybeh = {
	domov: Model,
	zaklad: BasePart,
	slozka: Folder, -- nase vlastni dily
	puvodni: { Usporadani }, -- dily vybehu, ktere se hybou nebo meni barvu
	krok: ((ted: number, dt: number, stred: CFrame) -> ())?,
	hracka: Model?,
	hrackaRel: CFrame,
	pohyb: string,
	faze: number,
	kopnuto: number, -- os.clock(), kdy do hracky nekdo strcil naposled
	dosah: number, -- jak daleko se mic odkutali
	snurka: Usporadani?, -- provazek draka
	napln: Usporadani?, -- obsah misky
	sousta: { Usporadani },
	jiOd: number,
	jiDo: number,
	sypOd: number,
	miskaKlid: boolean, -- miska je plna a nehybe se
	dvere: Usporadani?,
	zije: boolean, -- uz probehl prvni krok (nase dily jsou na svych mistech)
	mimo: boolean, -- kamera ho nezabira
	zhasnout: (() -> ())?, -- pred zastavenim mimo zaber: svetlo by jinak zustalo svitit do okoli
}

local vybehy: { [Model]: Vybeh } = {}
local videno: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any

local function dil(rodic: Instance, jmeno: string, velikost: Vector3, barva: Color3, neon: boolean?, tvar: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Shape = tvar or Enum.PartType.Block
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = barva
	p.Size = velikost
	p.Parent = rodic
	return p
end

-- Zdroj castic na neviditelnem dilu; dil se posune na misto v prvnim kroku
local function castice(rodic: Instance, velikostDilu: Vector3, barva: Color3, barva2: Color3, velikost: number, zivot: NumberRange, rychlost: NumberRange, za: number): (Part, ParticleEmitter)
	local kotva = dil(rodic, "Emitter", velikostDilu, barva)
	kotva.Transparency = 1
	local z = Instance.new("ParticleEmitter")
	z.Color = ColorSequence.new(barva, barva2)
	z.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, velikost), NumberSequenceKeypoint.new(1, 0) })
	z.Lifetime = zivot
	z.Speed = rychlost
	z.EmissionDirection = Enum.NormalId.Top
	z.SpreadAngle = Vector2.new(25, 25)
	z.LightEmission = 0.5
	z.Rate = za
	z.Parent = kotva
	return kotva, z
end

-- Dily modelu Inside podle jmena, s polohou vzhledem k podlaze
local function najit(v: Vybeh, uvnitr: Instance, jmena: { [string]: boolean }): { Usporadani }
	local out = {}
	for _, p in uvnitr:GetChildren() do
		if p:IsA("BasePart") and jmena[p.Name] then
			local u = { dil = p, rel = v.zaklad.CFrame:ToObjectSpace(p.CFrame), barva = p.Color, velikost = p.Size }
			table.insert(out, u)
			table.insert(v.puvodni, u)
		end
	end
	return out
end

-- Barva dilu na ceste k jine barve, vaha 0 az 1 po 1/32
local function obarvit(u: Usporadani, kam: Color3, vaha: number)
	local stupen = math.round(vaha * 32)
	if u.stupen ~= stupen then
		u.stupen = stupen
		u.dil.Color = u.barva:Lerp(kam, stupen / 32)
	end
end

-- Velikost dilu; zmenu mensi nez 0,015 studu nikdo nepozna
local function zvetsit(p: BasePart, velikost: Vector3)
	local o = p.Size - velikost
	if math.max(math.abs(o.X), math.abs(o.Y), math.abs(o.Z)) > 0.015 then
		p.Size = velikost
	end
end

local function nahodne(a: number, b: number): number
	return a + math.random() * (b - a)
end

---------------------------------------------------------------------------------------------------
-- Ohen
---------------------------------------------------------------------------------------------------

local function ohen(v: Vybeh, uvnitr: Instance, R: number)
	local lava = najit(v, uvnitr, { LavaPool = true, LavaCrack = true })
	local proud = najit(v, uvnitr, { LavaFlow = true })
	local krater = najit(v, uvnitr, { CraterGlow = true })[1]
	-- Bubliny: vyrostou ze spary, nafouknou se a prasknou
	local bubliny = {}
	for i = 1, 4 do
		bubliny[i] = { dil = dil(v.slozka, "Bubble", Vector3.one * 0.05, rgb(255, 150, 50), true, Enum.PartType.Ball), t = i * 0.35, trva = 1.2, misto = Vector3.zero, velka = 0.5 }
	end
	local jiskry = castice(v.slozka, if krater then Vector3.new(1, 0.2, 1) else Vector3.new(R, 0.2, R), rgb(255, 190, 80), rgb(255, 80, 40), 0.22, NumberRange.new(1, 1.9), NumberRange.new(1.5, 3.4), 5)
	v.krok = function(ted, dt, stred)
		for i, u in lava do
			local vlna = 0.5 + 0.5 * math.sin(ted * 1.7 + i * 0.9)
			obarvit(u, rgb(255, 226, 120), vlna * 0.55)
		end
		for i, u in proud do -- svetly pruh bezi po proudu dolu
			local vlna = math.max(0, math.sin(ted * 3.2 - i * 1.05))
			obarvit(u, rgb(255, 236, 150), vlna * 0.8)
		end
		jiskry.CFrame = stred * (if krater then krater.rel else CFrame.new(0, PODLAHA + 0.1, 0))
		for _, b in bubliny do
			b.t += dt
			if b.t >= b.trva then
				b.t = 0
				b.trva = nahodne(0.9, 1.7)
				b.velka = nahodne(0.4, 0.85)
				local kde = lava[math.random(1, math.max(1, #lava))]
				b.misto = if kde then kde.rel.Position else Vector3.new(0, PODLAHA, 0)
			end
			local u = b.t / b.trva
			local velikost = if u < 0.85 then b.velka * math.sin(u / 0.85 * math.pi / 2) else b.velka * (1.25 - (u - 0.85) * 2)
			zvetsit(b.dil, Vector3.one * math.max(0.05, velikost))
			b.dil.Transparency = if u < 0.85 then 0 else (u - 0.85) / 0.15
			b.dil.CFrame = stred * CFrame.new(b.misto + Vector3.new(0, velikost * 0.15, 0))
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Voda
---------------------------------------------------------------------------------------------------

local function voda(v: Vybeh, uvnitr: Instance, R: number)
	local vlnky = najit(v, uvnitr, { Ripple = true })
	local pady = {}
	for _, u in najit(v, uvnitr, { Fall = true }) do
		if u.velikost.Y > u.velikost.Z * 2 then -- jen svisle kusy vodopadu
			table.insert(pady, u)
		end
	end
	local tun = najit(v, uvnitr, { Splash = true })[1]
	-- Kruhy na hladine
	local kruhy = {}
	for i = 1, 3 do
		kruhy[i] = { dil = dil(v.slozka, "Ring", Vector3.new(0.03, 0.1, 0.1), rgb(226, 250, 255), false, Enum.PartType.Cylinder), t = i * 0.8, x = 0, z = 0 }
	end
	-- Bile pruhy, ktere sjizdeji po vodopadu
	local pruhy = {}
	for i, u in pady do
		for j = 1, 2 do
			table.insert(pruhy, { dil = dil(v.slozka, "Foam", Vector3.new(u.velikost.X * 0.42, u.velikost.Y * 0.22, u.velikost.Z + 0.05), rgb(244, 253, 255), true), pad = u, posun = i * 0.3 + j * 0.5, strana = if j == 1 then -1 else 1 })
		end
	end
	local trist: Part? = nil
	if tun then
		trist = castice(v.slozka, Vector3.new(1.6, 0.2, 0.6), BILA, rgb(150, 226, 255), 0.4, NumberRange.new(0.4, 0.8), NumberRange.new(2, 4), 12)
	end
	v.krok = function(ted, dt, stred)
		for i, u in vlnky do
			local posun = math.sin(ted * 0.9 + i * 1.7)
			u.dil.CFrame = stred * u.rel * CFrame.new(posun * 0.5, 0, 0)
			u.dil.Transparency = 0.35 + 0.3 * math.sin(ted * 1.3 + i)
		end
		for _, k in kruhy do
			k.t += dt
			if k.t >= 2.4 then
				k.t = nahodne(0, 0.4)
				local uhel, r = nahodne(0, DVE_PI), math.sqrt(math.random()) * R * 0.75
				k.x, k.z = math.cos(uhel) * r, math.sin(uhel) * r
			end
			local u = k.t / 2.4
			local prumer = 0.2 + u * 2.4
			zvetsit(k.dil, Vector3.new(0.03, prumer, prumer))
			k.dil.Transparency = 0.45 + u * 0.55
			k.dil.CFrame = stred * CFrame.new(k.x, PODLAHA + 0.115, k.z) * CFrame.Angles(0, 0, math.pi / 2)
		end
		for _, p in pruhy do
			local u = (ted * 0.9 + p.posun) % 1
			local vyska = p.pad.velikost.Y
			p.dil.CFrame = stred * p.pad.rel * CFrame.new(p.strana * p.pad.velikost.X * 0.23, vyska * (0.39 - u * 0.78), 0)
			p.dil.Transparency = 0.15 + math.abs(u - 0.5) * 1.2
		end
		if trist and tun then
			trist.CFrame = stred * tun.rel
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Zeme
---------------------------------------------------------------------------------------------------

local function zeme(v: Vybeh, uvnitr: Instance, _R: number)
	local houby = najit(v, uvnitr, { Cap = true, GiantCap = true })
	local s = v.zaklad.Size.X
	-- Pyl ve dne, svetlusky v noci
	local pyl, zdroj = castice(v.slozka, Vector3.new(s * 0.8, 2.5, s * 0.8), rgb(255, 236, 160), rgb(196, 240, 130), 0.24, NumberRange.new(2.5, 4), NumberRange.new(0.2, 0.7), 5)
	zdroj.SpreadAngle = Vector2.new(180, 180)
	zdroj.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.24), NumberSequenceKeypoint.new(0.7, 0.2), NumberSequenceKeypoint.new(1, 0) })
	-- Snek leze podel leveho plotu tam a zpatky
	local telo = dil(v.slozka, "Snail", Vector3.new(0.36, 0.2, 1), rgb(236, 206, 150))
	local hlava = dil(v.slozka, "Snail", Vector3.new(0.3, 0.42, 0.28), rgb(236, 206, 150))
	local ulita = dil(v.slozka, "Snail", Vector3.new(0.42, 0.68, 0.68), rgb(214, 110, 82), false, Enum.PartType.Cylinder)
	local spirala = dil(v.slozka, "Snail", Vector3.new(0.48, 0.34, 0.34), rgb(255, 196, 120), false, Enum.PartType.Cylinder)
	local delka = s - 7.5
	v.krok = function(ted, _dt, stred)
		for i, u in houby do
			local dech = math.sin(ted * 1.4 + i * 1.3)
			u.dil.CFrame = stred * u.rel * CFrame.new(0, dech * 0.035, 0) * CFrame.Angles(0, 0, dech * 0.025)
		end
		pyl.CFrame = stred * CFrame.new(0, 2.2, 0)
		zdroj.LightEmission = 0.3 + DenNoc.noc() * 0.7
		local cesta = ted * 0.35 + v.faze
		local kus = cesta % (2 * delka)
		local tam = kus < delka
		local z = -delka / 2 - 0.6 + (if tam then kus else 2 * delka - kus)
		-- Tlapka se pri lezeni natahuje a smrstuje
		local tah = 0.5 + 0.5 * math.sin(ted * 3)
		local m = stred * CFrame.new(-(s / 2 - 1.95), 0.34, z) * CFrame.Angles(0, if tam then math.pi else 0, 0)
		zvetsit(telo, Vector3.new(0.36, 0.2, 0.95 + tah * 0.2))
		telo.CFrame = m * CFrame.new(0, 0.1, 0)
		hlava.CFrame = m * CFrame.new(0, 0.32, -0.5 - tah * 0.1)
		ulita.CFrame = m * CFrame.new(0, 0.48, 0.12)
		spirala.CFrame = m * CFrame.new(0, 0.5, 0.12)
	end
end

---------------------------------------------------------------------------------------------------
-- Vzduch
---------------------------------------------------------------------------------------------------

local function vzduch(v: Vybeh, uvnitr: Instance, R: number)
	local ruzice = najit(v, uvnitr, { Compass = true })
	local mrak = {
		{ d = dil(v.slozka, "Storm", Vector3.new(2.6, 0.9, 1.7), rgb(112, 124, 156)), cf = CFrame.new(0, 0, 0) },
		{ d = dil(v.slozka, "Storm", Vector3.new(1.5, 0.8, 1.3), rgb(136, 148, 180)), cf = CFrame.new(-0.4, 0.7, 0) },
		{ d = dil(v.slozka, "Storm", Vector3.new(1.2, 0.6, 1.1), rgb(94, 104, 136)), cf = CFrame.new(1.2, -0.1, 0.3) },
	}
	local blesk = {}
	for i = 1, 4 do
		blesk[i] = dil(v.slozka, "Bolt", Vector3.new(0.2, 1, 0.2), rgb(255, 244, 150), true)
		blesk[i].Transparency = 1
	end
	local svetlo = Instance.new("PointLight")
	svetlo.Color = rgb(214, 230, 255)
	svetlo.Range = 14
	svetlo.Brightness = 0
	svetlo.Parent = mrak[1].d
	local jiskry, zdrojJisker = castice(v.slozka, Vector3.new(0.6, 0.2, 0.6), BILA, rgb(150, 210, 255), 0.35, NumberRange.new(0.25, 0.5), NumberRange.new(5, 9), 0)
	zdrojJisker.SpreadAngle = Vector2.new(70, 70)
	-- Dva pruhy vetru prelitaji vybeh
	local vitr = {}
	for i = 1, 2 do
		vitr[i] = dil(v.slozka, "Wind", Vector3.new(2, 0.06, 0.12), rgb(236, 248, 255), true)
	end
	local s = v.zaklad.Size.X
	local dalsi, uder = nahodne(1, 3), -10
	local minulaSila = -1
	local function bliknout(sila: number)
		if sila == minulaSila then
			return
		end
		minulaSila = sila
		for _, b in blesk do
			b.Transparency = 1 - sila
		end
		svetlo.Brightness = sila * 3
		mrak[1].d.Color = rgb(112, 124, 156):Lerp(BILA, sila * 0.6)
		for _, u in ruzice do
			obarvit(u, BILA, sila * 0.7)
		end
	end
	v.zhasnout = function()
		uder = -10
		bliknout(0)
	end
	v.krok = function(ted, dt, stred)
		local uhel = ted * 0.28 + v.faze
		local kde = Vector3.new(math.cos(uhel) * R * 0.55, 6.1 + math.sin(ted * 1.1) * 0.2, math.sin(uhel) * R * 0.45)
		dalsi -= dt
		if dalsi <= 0 then
			dalsi = nahodne(2.5, 5)
			uder = ted
			-- Blesk: lomena cara z mraku k zemi
			local bod = kde - Vector3.new(0, 0.5, 0)
			for i, b in blesk do
				local cil = Vector3.new(kde.X + nahodne(-0.7, 0.7), kde.Y - 0.5 - (kde.Y - 0.5 - PODLAHA) * i / #blesk, kde.Z + nahodne(-0.5, 0.5))
				local a, c = stred * bod, stred * cil
				b.Size = Vector3.new(0.24 - i * 0.03, 0.24 - i * 0.03, (c - a).Magnitude + 0.1)
				b.CFrame = CFrame.lookAt((a + c) / 2, c, stred.RightVector)
				bod = cil
			end
			jiskry.CFrame = stred * CFrame.new(bod)
			zdrojJisker:Emit(14)
		end
		local od = ted - uder
		-- Dve bliknuti po sobe
		local sila = if od < 0.09 then 1 elseif od < 0.15 then 0.2 elseif od < 0.26 then 0.9 else math.max(0, 0.6 - (od - 0.26) * 4)
		bliknout(sila)
		for _, m in mrak do
			m.d.CFrame = stred * CFrame.new(kde) * m.cf
		end
		for i, p in vitr do
			local u = (ted * 0.33 + i * 0.5) % 1
			p.CFrame = stred * CFrame.new((u - 0.5) * (s - 3), 1.4 + i * 1.1 + math.sin(u * 7 + i) * 0.35, (i - 1.5) * R * 0.9)
			zvetsit(p, Vector3.new(0.4 + math.sin(u * math.pi) * 2.2, 0.06, 0.12))
			p.Transparency = 1 - math.sin(u * math.pi) * 0.6
		end
	end
end

local ZIVLY: { [string]: (v: Vybeh, uvnitr: Instance, R: number) -> () } = { Ohen = ohen, Voda = voda, Zeme = zeme, Vzduch = vzduch }

-- Kde je hracka v case: posun a natoceni proti mistu, kde ji postavil server
local function pohybHracky(pohyb: string, ted: number): CFrame
	if pohyb == "mic" then
		-- Obcas dvakrat poskoci, jinak se jen pootaci
		local u = ted % 5
		local skok = if u < 0.7 then math.sin(u / 0.7 * math.pi) * 1.3 elseif u < 1.15 then math.sin((u - 0.7) / 0.45 * math.pi) * 0.5 else 0
		return CFrame.new(0, skok, 0) * CFrame.Angles(ted * 0.7, ted * 0.4, 0)
	elseif pohyb == "kachna" then
		return CFrame.new(0, math.sin(ted * 2) * 0.07, 0) * CFrame.Angles(math.sin(ted * 1.6) * 0.06, math.sin(ted * 0.5) * 0.9, math.sin(ted * 2.1) * 0.08)
	elseif pohyb == "houpacka" then
		return CFrame.Angles(0, 0, math.sin(ted * 1.8) * 0.24)
	end
	return CFrame.new(math.sin(ted * 0.9) * 0.3, math.sin(ted * 1.7) * 0.25, 0) * CFrame.Angles(math.sin(ted * 1.1) * 0.15, math.sin(ted * 0.6) * 0.35, math.sin(ted * 1.4) * 0.2)
end

-- Hracka po strceni, u = 0 az 1. Na zacatku i na konci je na svem miste, takze na sebe strceni navazuji.
local function strcenaHracka(pohyb: string, u: number, dosah: number): CFrame
	if pohyb == "mic" then
		-- Odkutali se podel plotu k brance a vrati se
		local ujel = math.sin(u * math.pi) * dosah
		return CFrame.new(-ujel, math.abs(math.sin(u * math.pi * 3)) * 0.9 * (1 - u), 0) * CFrame.Angles(0, 0, ujel / 0.7)
	elseif pohyb == "kachna" then
		return CFrame.new(0, math.sin(u * math.pi) * 1.2, 0) * CFrame.Angles(0, u * DVE_PI, math.sin(u * DVE_PI * 2) * 0.25)
	elseif pohyb == "houpacka" then
		return CFrame.Angles(0, 0, math.sin(u * DVE_PI) * 0.34)
	end
	local uhel = u * DVE_PI -- drak opise kolecko nad kolikem
	return CFrame.new(math.sin(uhel) * 1.4, 0.4 + (1 - math.cos(uhel)) * 0.6, 0) * CFrame.Angles(0, 0, -math.sin(uhel) * 0.6)
end

local function hybatHrackou(v: Vybeh, hracka: Model, ted: number, stred: CFrame)
	local klid = pohybHracky(v.pohyb, ted + v.faze)
	local od = ted - v.kopnuto
	local trva = CYKLUS[v.pohyb] or CYKLUS_JINY
	local vaha = math.min(od / 0.15, 1 - (od - trva) / 0.5)
	if vaha > 0 then
		klid = klid:Lerp(strcenaHracka(v.pohyb, math.clamp(od / trva, 0, 1), v.dosah), math.min(vaha, 1))
	end
	local kde = v.hrackaRel * klid
	hracka:PivotTo(stred * kde)
	local s = v.snurka
	if s and s.dil.Parent then
		-- Provazek vede od koliku k drakovi, at leti kamkoli
		local dole = s.rel * Vector3.new(0, -s.velikost.Y / 2, 0)
		local vektor = kde.Position - dole
		local a, b = stred * dole, stred * kde.Position
		zvetsit(s.dil, Vector3.new(s.velikost.X, s.velikost.Z, vektor.Magnitude))
		s.dil.CFrame = CFrame.lookAt((a + b) / 2, b, stred.RightVector)
	end
end

-- Miska: sousta ubyvaji, chvili je prazdno a pak se zase naplni. Nasypana sousta spadnou shora a odskoci.
local function hybatMiskou(v: Vybeh, ted: number, stred: CFrame)
	if v.miskaKlid then
		return
	end
	local konec = math.max(v.jiDo + PRAZDNA + PLNENI, v.sypOd + SYPANI)
	v.miskaKlid = ted >= konec
	local ji = math.clamp((ted - v.jiOd) / math.max(0.1, v.jiDo - v.jiOd), 0, 1)
	local plni = math.clamp((ted - v.jiDo - PRAZDNA) / PLNENI, 0, 1)
	if ted >= v.sypOd and v.sypOd > v.jiOd then
		ji, plni = 0, 1 -- po jidle prisla nova davka
	end
	local n = v.napln
	if n and n.dil.Parent then
		n.dil.CFrame = stred * n.rel * CFrame.new(0, -0.1 * ji * (1 - plni), 0)
	end
	for i, u in v.sousta do
		if not u.dil.Parent then
			continue
		end
		local kus = math.max(1 - math.clamp(ji * #v.sousta - (i - 1), 0, 1), Sceny.pruzne(plni))
		if ji <= 0 or v.miskaKlid then
			kus = 1
		end
		local q = math.clamp((ted - v.sypOd - (i - 1) * 0.12) / 0.6, 0, 1)
		local vys = math.abs(math.cos(q * math.pi * 1.5)) * 2.2 * (1 - q)
		local velikost = u.velikost * math.max(kus, 0.05)
		if u.dil.Size ~= velikost then
			u.dil.Size = velikost
		end
		u.dil.CFrame = stred * u.rel * CFrame.new(0, (kus - 1) * u.velikost.Y / 2 + vys, 0)
	end
end

local function zacit(domov: Model)
	local zivel = domov:GetAttribute("Zivel")
	local R = domov:GetAttribute("Kruh")
	local zaklad = domov:FindFirstChild("Base")
	local uvnitr = domov:FindFirstChild("Inside")
	local stavitel = if typeof(zivel) == "string" then ZIVLY[zivel] else nil
	if not stavitel or typeof(R) ~= "number" or not zaklad or not zaklad:IsA("BasePart") or not uvnitr then
		return
	end
	local slozka = Instance.new("Folder")
	slozka.Name = "PenLife"
	local hracka = uvnitr:FindFirstChild("Toy")
	local v: Vybeh = {
		domov = domov,
		zaklad = zaklad,
		slozka = slozka,
		puvodni = {},
		krok = nil,
		hracka = if hracka and hracka:IsA("Model") then hracka else nil,
		hrackaRel = if hracka and hracka:IsA("Model") then zaklad.CFrame:ToObjectSpace(hracka:GetPivot()) else CFrame.identity,
		pohyb = if hracka then tostring(hracka:GetAttribute("Pohyb")) else "",
		faze = (zaklad.Position.X * 0.31 + zaklad.Position.Z * 0.17) % DVE_PI,
		kopnuto = -100,
		dosah = 0,
		snurka = nil,
		napln = nil,
		sousta = {},
		jiOd = -100,
		jiDo = -100,
		sypOd = -100,
		miskaKlid = true,
		dvere = nil,
		zije = false,
		mimo = false,
		zhasnout = nil,
	}
	v.dosah = if v.pohyb == "mic" then math.clamp(v.hrackaRel.X - 2, 1.2, 4.4) else 0
	v.snurka = najit(v, uvnitr, { String = true })[1]
	v.napln = najit(v, uvnitr, { BowlFood = true })[1]
	v.sousta = najit(v, uvnitr, { Morsel = true })
	v.dvere = najit(v, uvnitr, { Door = true })[1]
	stavitel(v, uvnitr, R)
	slozka.Parent = workspace
	vybehy[domov] = v
end

local function skoncit(v: Vybeh)
	vybehy[v.domov] = nil
	v.slozka:Destroy()
	if not v.domov.Parent then
		return
	end
	for _, u in v.puvodni do
		if u.dil.Parent then
			u.dil.Size = u.velikost
			u.dil.CFrame = v.zaklad.CFrame * u.rel
			u.dil.Color = u.barva
			if u.dil.Name == "Ripple" then
				u.dil.Transparency = 0
			end
		end
	end
	if v.hracka and v.hracka.Parent then
		v.hracka:PivotTo(v.zaklad.CFrame * v.hrackaRel)
	end
end

local function dorostl(domov: Model): boolean
	local ted = os.clock()
	local odkdy = videno[domov]
	if not odkdy then
		videno[domov] = ted
		return false
	end
	return ted - odkdy >= DOROST and (domov:GetAttribute("Efekt") == nil or domov:GetAttribute("EfektHotov") == true)
end

local function prehled()
	local postava = hrac.Character
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local blizke: { { domov: Model, dal: number } } = {}
	if postava and ostrovy then
		local kde = postava:GetPivot().Position
		for _, ostrov in ostrovy:GetChildren() do
			local obsah = ostrov:FindFirstChild("Obsah")
			for _, slozka in if obsah then obsah:GetChildren() else {} do
				local podlaha = slozka:GetAttribute("Podlaha")
				if typeof(podlaha) ~= "CFrame" or (podlaha.Position - kde).Magnitude > DOSAH then
					continue
				end
				local domov = slozka:FindFirstChild("Home")
				if domov and domov:IsA("Model") and dorostl(domov) then
					table.insert(blizke, { domov = domov, dal = (podlaha.Position - kde).Magnitude })
				end
			end
		end
	end
	table.sort(blizke, function(a, b)
		return a.dal < b.dal
	end)
	local chci: { [Model]: boolean } = {}
	for i = 1, math.min(CTI, #blizke) do
		chci[blizke[i].domov] = true
	end
	for domov, v in vybehy do
		if not chci[domov] then
			skoncit(v)
		end
	end
	for domov in chci do
		if not vybehy[domov] then
			zacit(domov)
		end
	end
end

-- Mazlicek strcil do hracky. Vraci, za jak dlouho bude zase na miste (i kdyz vybeh zrovna nezije).
function VybehyZivot.strcit(domov: Model): number
	local v = vybehy[domov]
	local hracka = v and v.hracka
	if not v or not hracka or not hracka.Parent then
		return CYKLUS_JINY
	end
	v.kopnuto = os.clock()
	if v.mimo then
		return CYKLUS[v.pohyb] or CYKLUS_JINY -- jiskry za zady nikdo nevidi
	end
	local misto = hracka:GetPivot().Position
	if v.pohyb == "mic" then
		Sceny.castice("ToySpark", misto - Vector3.new(0, 0.4, 0), {
			barva = rgb(255, 206, 96), barva2 = rgb(255, 92, 40), pocet = 8, velikost = 0.26,
			rychlost = NumberRange.new(4, 7), zivot = NumberRange.new(0.3, 0.55), rozptyl = 75, tiha = 16,
		})
	elseif v.pohyb == "kachna" then
		Sceny.castice("ToySplash", misto - Vector3.new(0, 0.4, 0), {
			barva = BILA, barva2 = rgb(120, 214, 255), pocet = 12, velikost = 0.3,
			rychlost = NumberRange.new(4, 8), zivot = NumberRange.new(0.35, 0.6), rozptyl = 50, tiha = 26,
		})
	end
	return CYKLUS[v.pohyb] or CYKLUS_JINY
end

-- Kde hracka prave je (mazlicek se za ni otaci)
function VybehyZivot.kdeHracka(domov: Model): Vector3?
	local v = vybehy[domov]
	local hracka = v and v.hracka
	return if hracka and hracka.Parent then hracka:GetPivot().Position else nil
end

-- Jak daleko podel plotu se hracka po strceni dostane (na druhem konci ceka spoluhrac)
function VybehyZivot.dosah(domov: Model): number
	local v = vybehy[domov]
	return if v then v.dosah else 0
end

function VybehyZivot.jist(domov: Model, doba: number)
	local v = vybehy[domov]
	if v then
		v.jiOd = os.clock()
		v.jiDo = v.jiOd + doba
		v.miskaKlid = false
	end
end

function VybehyZivot.nasypat(domov: Model)
	local v = vybehy[domov]
	if v then
		v.sypOd = os.clock()
		v.miskaKlid = false
	end
end

function VybehyZivot.start()
	local odPrehledu = 0
	RunService.PreRender:Connect(function(dt: number)
		odPrehledu += dt
		if odPrehledu >= PREHLED then
			odPrehledu = 0
			prehled()
		end
		local ted = os.clock()
		local kamera = workspace.CurrentCamera
		for _, v in vybehy do
			if not v.domov.Parent or not v.zaklad.Parent then
				continue -- uklidi ho dalsi prehled
			end
			local stred = v.zaklad.CFrame
			-- Prvni krok probehne vzdy: nase dily do te doby lezi ve stredu sveta
			if v.zije and kamera and not Zaber.vidi(kamera, stred.Position + Vector3.new(0, 4, 0), v.zaklad.Size.X * 0.71 + 5) then
				if not v.mimo then
					v.mimo = true
					if v.zhasnout then
						v.zhasnout()
					end
				end
				continue
			end
			v.zije, v.mimo = true, false
			if v.krok then
				v.krok(ted, dt, stred)
			end
			if v.hracka and v.hracka.Parent then
				hybatHrackou(v, v.hracka, ted, stred)
			end
			hybatMiskou(v, ted, stred)
			local dvere = v.dvere
			if dvere and dvere.dil.Parent then
				obarvit(dvere, OKNO, DenNoc.noc() * 0.9)
			end
		end
	end)
end

return VybehyZivot
