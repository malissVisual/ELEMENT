--!strict
-- Kostky a casova osa promeny (client/Evoluce): kokon, proud energie, vybuch podle zivlu, razova vlna a prach.
-- Stejne hraji ve svete i na jevisti okna (ViewportFrame), proto jsou to jen dily bez castic a svetel.
-- Vsechno je funkce casu: krok(t) smi preskocit dopredu a po znicit() nic nezbude. Rozmery jsou nasobky
-- zmerene vysky a sirky mazlicka. Mistni osa -Z miri ke kamere.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)

local EvoluceKostky = {}

-- Sekundy od zacatku promeny
local CAS = {
	NABITI = 0.8, -- konec predzvesti, sklada se kokon
	TICHO = 2.6, -- vsechno se zastavi, silueta roste
	VYBUCH = 3.3,
	DOPAD = 4, -- nova podoba dopadne na zem
	KONEC = 6.6,
}
EvoluceKostky.CAS = CAS

local rgb = Color3.fromRGB
export type Paleta = { hlavni: Color3, svetla: Color3, tmava: Color3 }
EvoluceKostky.PALETA = {
	Ohen = { hlavni = rgb(240, 96, 48), svetla = rgb(255, 156, 96), tmava = rgb(146, 46, 40) },
	Voda = { hlavni = rgb(64, 148, 240), svetla = rgb(156, 216, 255), tmava = rgb(36, 86, 170) },
	Zeme = { hlavni = rgb(150, 116, 74), svetla = rgb(126, 186, 88), tmava = rgb(94, 74, 56) },
	Vzduch = { hlavni = rgb(190, 230, 245), svetla = rgb(246, 252, 255), tmava = rgb(126, 174, 210) },
} :: { [string]: Paleta }
local PRACH = rgb(224, 218, 208)
local PI2 = 2 * math.pi

-- Plny pocet; Kvalita.podil ho na slabem zarizeni zmensi
local KOKON, ZIVEL, VLNA, ZEM = 54, 36, 20, 14
EvoluceKostky.NEJVIC = KOKON + ZIVEL + VLNA + ZEM + 1

export type Popis = {
	rodic: Instance,
	zaklad: CFrame, -- zem pod mazlickem, celem (-Z) ke kamere
	elementy: { Druhy.Element },
	vyskaPred: number,
	vyskaPo: number,
	polomerPred: number,
	polomerPo: number,
	podil: number, -- 0 az 1 z plneho poctu kostek
	klid: boolean, -- hrac si preje mene pohybu
}
export type Kostky = { krok: (t: number) -> (), znicit: () -> () }

type Kus = { dil: Part, a: number, b: number, c: number, zivel: string }
type Zed = { k: Kus, uhel: number, r: number, y: number, smer: number, od: number }

local function ven(u: number): number
	local v = 1 - math.clamp(u, 0, 1)
	return 1 - v * v * v
end
local function hladce(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function pruzne(u: number): number
	local x = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * x * x * x + 1.7 * x * x
end

-- Kokon: jak velky je kolem stare a kolem nove podoby. Podle nej se ridi i kamera.
function EvoluceKostky.kokon(vyska: number, polomer: number): (number, number)
	return math.max(polomer * 1.2, vyska * 0.55), vyska * 1.25
end

-- O kolik je mazlicek nad zemi, nez kokon praskne, a jak daleko je silueta v rustu (0 az 1)
function EvoluceKostky.rust(t: number): number
	return hladce(((t - CAS.TICHO) / (CAS.VYBUCH - CAS.TICHO) - 0.25) / 0.65)
end
function EvoluceKostky.vznos(t: number, vyskaPred: number, vyskaPo: number): number
	local s = hladce((t - CAS.NABITI) / (CAS.TICHO - CAS.NABITI))
	return s * 0.2 * (vyskaPred + (vyskaPo - vyskaPred) * EvoluceKostky.rust(t))
end

function EvoluceKostky.nove(p: Popis): Kostky
	local nahoda = Random.new()
	local U, U1 = p.vyskaPo, p.vyskaPred
	local r1, v1 = EvoluceKostky.kokon(p.vyskaPred, p.polomerPred)
	local r2, v2 = EvoluceKostky.kokon(p.vyskaPo, p.polomerPo)
	local pomalu = if p.klid then 0.4 else 1
	local vsechny: { Kus } = {}

	local function sada(plno: number, nejmin: number): { Kus }
		local seznam: { Kus } = {}
		for i = 1, math.max(nejmin, math.floor(plno * math.clamp(p.podil, 0, 1))) do
			local dil = Instance.new("Part")
			dil.Name = "Spark"
			dil.Anchored = true
			dil.CanCollide = false
			dil.CanQuery = false
			dil.CanTouch = false
			dil.CastShadow = false
			dil.Material = Enum.Material.SmoothPlastic
			dil.TopSurface = Enum.SurfaceType.Smooth
			dil.BottomSurface = Enum.SurfaceType.Smooth
			dil.Transparency = 1
			dil.Size = Vector3.one * 0.05
			dil.CFrame = p.zaklad
			dil.Parent = p.rodic
			local k = { dil = dil, a = nahoda:NextNumber(), b = nahoda:NextNumber(), c = nahoda:NextNumber(), zivel = p.elementy[(i - 1) % #p.elementy + 1] :: string }
			seznam[i] = k
			table.insert(vsechny, k)
		end
		return seznam
	end
	local function paleta(k: Kus): Paleta
		return EvoluceKostky.PALETA[k.zivel] or EvoluceKostky.PALETA.Vzduch
	end
	local function polozit(k: Kus, kde: CFrame, velikost: Vector3, pruhlednost: number)
		local dil = k.dil
		if pruhlednost >= 0.99 or math.min(velikost.X, velikost.Y, velikost.Z) < 0.012 then
			dil.Transparency = 1
			return
		end
		dil.Transparency = pruhlednost
		dil.Size = velikost
		dil.CFrame = p.zaklad * kde
	end
	local function skryt(seznam: { Kus })
		for _, k in seznam do
			k.dil.Transparency = 1
		end
	end
	local function obarvit(k: Kus, barva: Color3, sviti: boolean)
		k.dil.Color = barva
		k.dil.Material = if sviti then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end

	-- Kokon: vrstvy se toci proti sobe, kostky do nej postupne doleti od zeme
	local kokon = sada(KOKON, 16)
	local zdi: { Zed } = {}
	do
		local vrstev = if #kokon >= 40 then 5 elseif #kokon >= 24 then 4 else 3
		local sirky: { number } = {}
		local celkem = 0
		for j = 1, vrstev do
			sirky[j] = math.cos(math.rad(-58 + 116 * (j - 1) / (vrstev - 1)))
			celkem += sirky[j]
		end
		local i = 0
		for j = 1, vrstev do
			local pocet = if j == vrstev then #kokon - i else math.round(#kokon * sirky[j] / celkem)
			for n = 1, pocet do
				i += 1
				local k = kokon[i]
				if k then
					local pal = paleta(k)
					local vzor = i % 4
					obarvit(k, if vzor == 0 then pal.svetla elseif vzor == 2 then pal.tmava else pal.hlavni, vzor == 0)
					zdi[i] = {
						k = k, uhel = n / pocet * PI2 + j * 0.6, r = sirky[j],
						y = 0.5 + 0.46 * math.sin(math.rad(-58 + 116 * (j - 1) / (vrstev - 1))) / math.sin(math.rad(58)),
						smer = if j % 2 == 0 then -1 else 1,
						od = CAS.NABITI + ((j - 1) / vrstev * 0.7 + k.a * 0.3) * (CAS.TICHO - CAS.NABITI - 0.5),
					}
				end
			end
		end
	end
	local velikostZdi = 0.29 * math.min(1.5, math.sqrt(KOKON / #kokon))

	local zivel = sada(ZIVEL, 12)
	local vlna = sada(VLNA, 10)
	local zem = sada(ZEM, 6)
	local jadro = sada(1, 1)[1]
	obarvit(jadro, paleta(jadro).svetla:Lerp(Color3.new(1, 1, 1), 0.6), true)
	for _, k in vlna do
		obarvit(k, paleta(k).svetla, false)
	end

	-- Kde je kostka kokonu v case t (nejpozdeji ve chvili vybuchu)
	local function mistoZdi(z: Zed, t: number): (Vector3, number, number)
		local s = math.clamp((t - CAS.NABITI) / (CAS.TICHO - CAS.NABITI), 0, 1)
		local toceni = 1.8 * (0.8 * s + 1.7 * s * s * s) * pomalu -- v tichu stoji
		local m = EvoluceKostky.rust(t)
		local r, v = r1 + (r2 - r1) * m, v1 + (v2 - v1) * m
		local uhel = z.uhel + z.smer * toceni
		local dolet = ven((t - z.od) / 0.5)
		local daleko = z.r * r + (1 - dolet) * r1 * 1.8
		uhel += (1 - dolet) * 1.6 * z.smer
		local y = (z.y * v + EvoluceKostky.vznos(t, U1, U)) * dolet + 0.05 * U1
		return Vector3.new(math.cos(uhel) * daleko, y, math.sin(uhel) * daleko), uhel, r * velikostZdi
	end

	local function krokKokonu(t: number)
		for i, z in zdi do
			if t < z.od then
				z.k.dil.Transparency = 1
			elseif t < CAS.VYBUCH then
				local kde, uhel, velikost = mistoZdi(z, t)
				local prichod = math.clamp((t - z.od) / 0.25, 0, 1)
				-- V tichu kokon zpruhledni, zustane jen silueta
				local ticho = math.clamp((t - CAS.TICHO) / 0.18, 0, 1)
				local toci = (1 - ven((t - z.od) / 0.5)) * 5
				polozit(z.k, CFrame.new(kde) * CFrame.Angles(0, -uhel, 0) * CFrame.Angles(toci, toci, 0), Vector3.one * velikost * prichod, 0.78 * ticho)
			else
				local po = t - CAS.VYBUCH
				local zivot = 0.85 + 0.45 * z.k.b
				if po >= zivot then
					z.k.dil.Transparency = 1
					continue
				end
				local od, uhel, velikost = mistoZdi(z, CAS.VYBUCH)
				local let = (1 - math.exp(-2.6 * po)) / 2.6
				local rychle = U * (2.1 + 1.5 * z.k.c)
				local y = od.Y + (U * (0.7 + 1.6 * z.k.a) + (od.Y - v2 * 0.5) * 1.6) * po - U * 2.6 * po * po
				local kde = Vector3.new(od.X + math.cos(uhel) * rychle * let, math.max(y, velikost * 0.3), od.Z + math.sin(uhel) * rychle * let * 0.75)
				local u = po / zivot
				local toci = po * (4 + 7 * z.k.b) * pomalu + i
				polozit(z.k, CFrame.new(kde) * CFrame.Angles(toci, toci * 0.8, 0), Vector3.one * velikost * (1 - u * u), 0)
			end
		end
	end

	-- Nabijeni: tenke kostky se stahuji ze vsech stran dovnitr
	local function krokEnergie(t: number)
		local x = t - CAS.NABITI
		local sila = math.clamp(x / 0.3, 0, 1)
		for i, k in zivel do
			local ph = (0.75 * x + 0.32 * x * x) * pomalu + k.a
			ph %= 1
			local uhel = (i / #zivel + 0.2 * k.b) * PI2
			local sklon = k.c * 1.2
			local smer = Vector3.new(math.cos(uhel) * math.cos(sklon), math.sin(sklon), math.sin(uhel) * math.cos(sklon) * 0.8)
			local stred = Vector3.new(0, v1 * 0.45, 0)
			local kde = stred + smer * r1 * (3 * (1 - ph) + 0.2)
			local w = U1 * 0.045 * sila * math.min(1, ph * 5) * (1 - 0.6 * ph)
			polozit(k, CFrame.lookAt(kde, stred), Vector3.new(w, w, w * (3 + 6 * ph)), 0.1)
		end
	end

	-- Kostka vyhozena do vzduchu
	local function hozena(k: Kus, po: number, vpred: number, nahoru: number, velikost: number, doba: number)
		local uhel = k.a * PI2
		local r = r2 * 0.5 + U * vpred * po
		local y = U * 0.25 + U * nahoru * po - U * 2.3 * po * po
		if y < velikost / 2 then
			y = velikost / 2
		end
		local u = po / doba
		polozit(k, CFrame.new(math.cos(uhel) * r, y, math.sin(uhel) * r * 0.8) * CFrame.Angles(po * 8 * pomalu, uhel + po * 5 * pomalu, 0), Vector3.one * velikost * (1 - u * u), 0)
	end

	-- Z peti kostek zivlu delaji tri jednu vec (plamen, gejzir, skala) a dve druhou (jiskry, vlna, kameni)
	local naZivel = math.ceil(#zivel / #p.elementy)
	local trojic = naZivel // 5 * 3 + math.min(naZivel % 5, 3)
	local dvojek = math.max(1, naZivel // 5 * 2 + math.max(naZivel % 5 - 3, 0))

	-- Vybuch podle zivlu. j = poradi kostky, po = sekundy od vybuchu
	local EFEKTY: { [string]: (k: Kus, j: number, po: number) -> () } = {
		-- Plameny kolem dokola, mezi nimi odletuji zhave kostky
		Ohen = function(k: Kus, j: number, po: number)
			if j % 5 < 3 then
				local s = 1 - po / 2
				if s <= 0 then
					k.dil.Transparency = 1
					return
				end
				local ph = (po * 1.5 * pomalu + k.a) % 1
				local uhel = (k.b + j / 7) * PI2
				local r = r2 * (0.85 + 0.45 * k.c)
				local w = U * 0.19 * math.min(1, ph * 7) * (1 - ph) * (0.45 + 0.55 * s)
				local barvy = EvoluceKostky.PALETA.Ohen
				k.dil.Color = if ph < 0.4 then barvy.svetla:Lerp(barvy.hlavni, ph / 0.4) else barvy.hlavni:Lerp(barvy.tmava, (ph - 0.4) / 0.6)
				polozit(k, CFrame.new(math.cos(uhel) * r, U * ph * (0.45 + 0.75 * s) + w * 0.5, math.sin(uhel) * r) * CFrame.Angles(0, uhel + ph * 2, 0), Vector3.new(w, w * 1.7, w), 0)
			else
				hozena(k, po, 0.4 + 0.6 * k.b, 1.7 + 1.3 * k.c, U * 0.085, 1.7)
			end
		end,
		-- Gejzir uprostred a vlna, ktera se rozbehne po zemi
		Voda = function(k: Kus, j: number, po: number)
			if j % 5 < 3 then
				local ted = po - k.b * 0.55
				local nahoru = 2.5 + 0.7 * k.c
				local doba = nahoru / 2.1
				if ted <= 0 or ted >= doba then
					k.dil.Transparency = 1
					return
				end
				local uhel = k.a * PI2
				local r = r2 * 0.35 + U * (0.2 + 0.55 * k.c) * ted
				local w = U * 0.13 * (1 - 0.5 * ted / doba)
				-- Sloupec vyrazi za mazlickem, oblicej zustane videt
				polozit(k, CFrame.new(math.cos(uhel) * r, U * nahoru * ted - U * 2.1 * ted * ted, math.sin(uhel) * r + r2 * 0.45) * CFrame.Angles(0, uhel, ted * 4 * pomalu), Vector3.new(w, w * (1.9 - ted / doba), w), 0.12)
			else
				local u = po / 1.15
				if u >= 1 then
					k.dil.Transparency = 1
					return
				end
				local uhel = (j // 5 * 2 + j % 5 - 3) / dvojek * PI2
				local r = r2 * 0.8 + U * 1.15 * ven(u)
				local h = U * 0.42 * math.sin(math.min(1, u * 1.15) * math.pi)
				polozit(k, CFrame.new(math.cos(uhel) * r, h / 2, math.sin(uhel) * r) * CFrame.Angles(0, -uhel, -0.3), Vector3.new(U * 0.14, h, PI2 * r / dvojek * 0.7), 0.12)
			end
		end,
		-- Skaly vyrazi ze zeme a zustanou stat, dokud se nova podoba predvadi
		Zeme = function(k: Kus, j: number, po: number)
			if j % 5 < 3 then
				local uhel = (j // 5 * 3 + j % 5 + 0.4 * k.a) / trojic * PI2
				local vpredu = math.sin(uhel) < -0.35 -- pred mazlickem jen nizke, at je videt
				local h = U * (if vpredu then 0.16 + 0.1 * k.b else 0.4 + 0.4 * k.b)
				local r = r2 * (1.15 + 0.35 * k.c)
				local ven_ = pruzne((po - 0.12 * k.c) / 0.3) - hladce((po - (CAS.KONEC - CAS.VYBUCH - 0.75)) / 0.5)
				if ven_ <= 0.02 then
					k.dil.Transparency = 1
					return
				end
				local w = U * (0.15 + 0.09 * k.c)
				polozit(k, CFrame.new(math.cos(uhel) * r, 0, math.sin(uhel) * r) * CFrame.Angles(0, -uhel, 0) * CFrame.Angles(0, 0, -0.3) * CFrame.new(0, h * (ven_ - 0.5), 0), Vector3.new(w, h, w * 1.2), 0)
			else
				hozena(k, po, 0.4 + 0.6 * k.b, 1.4 + 1.2 * k.c, U * 0.11, 1.5)
			end
		end,
		-- Vir: kostky stoupaji po sroubovici a nahore se rozsiri
		Vzduch = function(k: Kus, j: number, po: number)
			local s = 1 - po / 2.1
			if s <= 0 then
				k.dil.Transparency = 1
				return
			end
			local ph = (po * 0.8 * pomalu + k.a) % 1
			local uhel = (j / 3 + ph * 1.4 + po * 0.75) * PI2 * pomalu
			local r = r2 * (0.8 + 0.35 * po) + U * 0.55 * ph
			local w = U * 0.2 * math.min(1, ph * 6) * math.min(1, s * 2)
			polozit(k, CFrame.new(math.cos(uhel) * r, U * 1.45 * ph + 0.05 * U, math.sin(uhel) * r) * CFrame.Angles(0, -uhel, 0.25), Vector3.new(w * 0.3, w * 0.35, w * 1.6), 0.1 + 0.8 * ph)
		end,
	}

	-- Prstenec z kostek polozenych na zemi: razova vlna
	local function prstenec(u: number, od: number, dal: number, vyska: number)
		local r = od + dal * ven(u)
		for i, k in vlna do
			local uhel = i / #vlna * PI2
			local h = vyska * (1 - u)
			polozit(k, CFrame.new(math.cos(uhel) * r, h / 2, math.sin(uhel) * r) * CFrame.Angles(0, -uhel, 0), Vector3.new(U * 0.13, h, PI2 * r / #vlna * 0.82), 0.05 + 0.9 * u * u)
		end
	end

	-- Kostky ze zeme: nejdriv se zvednou, kokon je vtahne; po dopadu z nich je prach
	local prasne = false
	local function krokZeme(t: number)
		if t < CAS.NABITI + 0.9 then
			for i, k in zem do
				local u = hladce((t - 0.25 * k.a) / CAS.NABITI)
				local w = math.clamp((t - CAS.NABITI) / 0.9, 0, 1)
				local uhel = i / #zem * PI2 + k.b * 0.4 + w * w * 2.2 * pomalu
				local r = r1 * (1.4 + 1.3 * k.c) * (1 - w * w)
				local velikost = U1 * (0.09 + 0.07 * k.b) * (1 - w * 0.8)
				local y = -velikost + u * U1 * (0.25 + 0.6 * k.a) + 0.03 * U1 * math.sin(t * 5 + i)
				polozit(k, CFrame.new(math.cos(uhel) * r, y, math.sin(uhel) * r) * CFrame.Angles(u * k.a * 2, u * k.b * 3 + t * pomalu, 0), Vector3.one * velikost, 0)
			end
		elseif t < CAS.DOPAD or t > CAS.DOPAD + 0.75 then
			skryt(zem)
		else
			if not prasne then
				prasne = true
				for _, k in zem do
					obarvit(k, PRACH:Lerp(paleta(k).hlavni, 0.25), false)
				end
			end
			local u = (t - CAS.DOPAD) / 0.75
			for i, k in zem do
				local uhel = i / #zem * PI2 + k.a
				local r = p.polomerPo * 0.7 + U * (0.5 + 0.4 * k.b) * ven(u)
				local w = U * (0.13 + 0.08 * k.c) * (0.6 + 0.6 * u)
				polozit(k, CFrame.new(math.cos(uhel) * r, w / 2 + U * 0.14 * math.sin(u * math.pi) * k.b, math.sin(uhel) * r) * CFrame.Angles(u * 2, uhel, 0), Vector3.one * w, 0.25 + 0.75 * u)
			end
		end
	end
	for i, k in zem do
		obarvit(k, if i % 2 == 0 then paleta(k).tmava else paleta(k).hlavni, false)
	end

	local faze = 0 -- co prave dela sada `zivel`
	local function krok(t: number)
		krokKokonu(t)
		krokZeme(t)
		local nova = if t < CAS.NABITI then 0 elseif t < CAS.TICHO then 1 elseif t < CAS.VYBUCH then 2 else 3
		if nova ~= faze then
			faze = nova
			skryt(zivel)
			for j, k in zivel do
				local pal = paleta(k)
				if nova == 1 then
					obarvit(k, pal.svetla, true)
				elseif nova == 3 then
					local vzor = j % 3
					obarvit(k, if vzor == 0 then pal.svetla elseif vzor == 1 then pal.hlavni else pal.tmava, k.zivel == "Ohen")
				end
			end
		end
		if nova == 1 then
			krokEnergie(t)
		elseif nova == 3 then
			local po = t - CAS.VYBUCH
			for i, k in zivel do
				-- U krizencu se zivly po kostkach stridaji, poradi se pocita v ramci zivlu
				EFEKTY[k.zivel](k, (i - 1) // #p.elementy, po)
			end
		end
		local po, dopad = t - CAS.VYBUCH, t - CAS.DOPAD
		if po >= 0 and po < 0.6 then
			prstenec(po / 0.6, r2 * 0.5, U * 1.3, U * 0.2)
		elseif dopad >= 0 and dopad < 0.5 then
			prstenec(dopad / 0.5, p.polomerPo * 0.8, U * 0.8, U * 0.12)
		else
			skryt(vlna)
		end
		-- Jadro: jedno rozzareni v miste mazlicka misto blesku pres obrazovku
		if po >= 0 and po < 0.3 then
			local u = po / 0.3
			polozit(jadro, CFrame.new(0, U * 0.55, 0) * CFrame.Angles(0.6 + u, 0.8 + u, 0), Vector3.one * U * (0.5 + 0.8 * ven(u)), (if p.klid then 0.6 else 0.25) * (1 - u) + u)
		else
			jadro.dil.Transparency = 1
		end
	end

	return {
		krok = krok,
		znicit = function()
			for _, k in vsechny do
				k.dil:Destroy()
			end
			table.clear(vsechny)
		end,
	}
end

return EvoluceKostky
