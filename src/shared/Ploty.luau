--!strict
-- Ploty na mape (zadani autora 20. 12.: "na mape vic oplotneni"). Jen vzhled ve studs stylu:
-- kuly a prkna mezi nimi. Dily nekoliduji a nejdou zasahnout mysi ani paprskem, takze plot
-- neprekazi chuzi, kamere ani klikani na mince a neporadek. O nicem nerozhoduje.
local Obrys = require(script.Parent.Obrys)
local Studs = require(script.Parent.Studs)

local Ploty = {}
local rgb = Color3.fromRGB

export type Vzhled = {
	kul: Color3,
	prkno: Color3,
	sirka: number, -- strana kulu
	vrch: number, -- jak vysoko nad povrch kul vycniva
	spodek: number, -- jak hluboko pod povrch saha (trava u brehu mistama konci driv nez obrys)
	prkna: { number }, -- vysky prken nad povrchem
	tloustka: number, -- tloustka prkna
	vyska: number, -- vyska prkna
	roztec: number, -- nejvetsi vzdalenost dvou kulu
	hladke: boolean?, -- bez vystupku (tenky provaz)
}

local DREVO = rgb(120, 84, 56)

-- Plot kolem ostrova: Farmland ma bily farmarsky, Blossom ruzovy, Frost ledovy
Ploty.OSTROVY = {
	{ kul = DREVO, prkno = rgb(244, 236, 214), sirka = 1, vrch = 2.8, spodek = 1.2, prkna = { 1.1, 2.1 }, tloustka = 0.4, vyska = 0.5, roztec = 7 },
	{ kul = DREVO, prkno = rgb(255, 208, 224), sirka = 1, vrch = 2.8, spodek = 1.2, prkna = { 1.1, 2.1 }, tloustka = 0.4, vyska = 0.5, roztec = 7 },
	{ kul = rgb(70, 104, 132), prkno = rgb(196, 232, 250), sirka = 1, vrch = 2.8, spodek = 1.2, prkna = { 1.1, 2.1 }, tloustka = 0.4, vyska = 0.5, roztec = 7 },
} :: { Vzhled }
-- Parcela na prodej: koliky a provaz, v rozich vyssi kul s praporkem
Ploty.PROVAZ = { kul = rgb(170, 128, 84), prkno = rgb(232, 208, 150), sirka = 0.5, vrch = 2, spodek = 0.3, prkna = { 1.5 }, tloustka = 0.2, vyska = 0.2, roztec = 6, hladke = true } :: Vzhled
Ploty.PRAPOREK = rgb(232, 72, 72)
-- Nizka ohradka kolem zahonu
Ploty.ZAHON = { kul = DREVO, prkno = rgb(214, 170, 110), sirka = 0.6, vrch = 1.5, spodek = 0, prkna = { 0.6, 1.2 }, tloustka = 0.25, vyska = 0.3, roztec = 8 } :: Vzhled

-- Ohradka roste s farmou (24. 12.): jedno prkno, dve prkna, bily plot, kamenna zidka a bila zidka se zlatymi sloupky
Ploty.FARMY = {
	{ kul = DREVO, prkno = rgb(188, 146, 96), sirka = 0.6, vrch = 1.3, spodek = 0, prkna = { 0.85 }, tloustka = 0.25, vyska = 0.3, roztec = 8 },
	Ploty.ZAHON,
	{ kul = rgb(250, 246, 234), prkno = rgb(244, 238, 222), sirka = 0.6, vrch = 1.9, spodek = 0, prkna = { 0.45, 0.95, 1.45 }, tloustka = 0.25, vyska = 0.32, roztec = 3.6 },
	{ kul = rgb(128, 124, 118), prkno = rgb(164, 160, 150), sirka = 0.7, vrch = 1.9, spodek = 0, prkna = { 0.6 }, tloustka = 0.5, vyska = 1.2, roztec = 4.8 },
	{ kul = rgb(255, 206, 84), prkno = rgb(244, 242, 232), sirka = 0.7, vrch = 2.2, spodek = 0, prkna = { 0.65 }, tloustka = 0.5, vyska = 1.3, roztec = 4.8 },
} :: { Vzhled }

Ploty.OD_BREHU = 1.5 -- plot stoji takhle daleko od okraje travy (stromy rostou az za nim)
Ploty.PUL_BRANKY = 7 -- pul sirky mezery v plotu (most ma sirku 10)

-- Bod na care plotu Farmlandu ve smeru `stupne` (jako v Obrysu: 0 = +Z k mostu, 180 = ke clunu)
function Ploty.bod(stupne: number): Vector2
	local sx, sz = math.sin(math.rad(stupne)), math.cos(math.rad(stupne))
	local r = Obrys.polomer(1, sx, sz) - Ploty.OD_BREHU
	return Vector2.new(sx * r, sz * r)
end

local function ozdoba(p: BasePart)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end

local function dil(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3, hladke: boolean?): Part
	local p: Part
	if hladke then
		p = Instance.new("Part")
		p.Name = jmeno
		p.Anchored = true
		p.Size = velikost
		p.CFrame = cf
		p.Color = barva
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CastShadow = false
		p.Parent = rodic
	else
		p = Studs.dil(rodic, jmeno, cf, velikost, barva)
	end
	ozdoba(p)
	return p
end

-- U steny terasy konci plot kulem pul studu pred ni. Stoji-li tam jiny kul bliz nez tohle, staci on.
local KUL_U_STENY = 1.2

-- Plot podel lomene cary. body = mistni souradnice (X a Z jako Vector2) vzhledem k povrchu,
-- v kazdem bode stoji kul. uzavrit = posledni bod se spoji s prvnim.
-- svetla = krajni kuly dostanou lucernu (stoji u branky).
-- rohy = cisla bodu, kde stoji vyssi rohovy kul s praporkem.
-- zabrana = plot zastavi chuzi (neviditelna stena do vysky 4 studu, da se preskocit).
-- vyska(x, z) = vyska zeme nad povrchem v miste kulu (Farmland ma terasy); nil = rovna zem.
function Ploty.cara(rodic: Instance, povrch: CFrame, body: { Vector2 }, vzhled: Vzhled, uzavrit: boolean?, svetla: boolean?, rohy: { [number]: boolean }?, zabrana: boolean?, vyska: ((x: number, z: number) -> number)?)
	local kul = Vector3.new(vzhled.sirka, vzhled.vrch + vzhled.spodek, vzhled.sirka)
	-- Prkna (a neviditelna zabrana) mezi dvema misty ve svete
	-- jenZabrana = bez viditelnych rahen (kratky kus mezi kulem a stenou terasy)
	local function prkna(a: Vector3, b: Vector3, jenZabrana: boolean?)
		local delka = (b - a).Magnitude
		if delka <= 0.1 then
			return
		end
		local smer = CFrame.lookAt(a:Lerp(b, 0.5), b, povrch.UpVector)
		if not jenZabrana then
			for _, y in vzhled.prkna do
				dil(rodic, "Rail", smer * CFrame.new(0, y, 0), Vector3.new(vzhled.tloustka, vzhled.vyska, delka), vzhled.prkno, vzhled.hladke)
			end
		end
		if zabrana then
			local stena = Instance.new("Part")
			stena.Name = "Wall"
			stena.Anchored = true
			stena.Transparency = 1
			stena.Size = Vector3.new(0.8, 4, delka + 0.8)
			stena.CFrame = smer * CFrame.new(0, 2, 0)
			stena.CanTouch = false
			stena.CanQuery = false
			stena.CastShadow = false
			stena.Parent = rodic
		end
	end
	for i, bod in body do
		local misto = povrch * CFrame.new(bod.X, if vyska then vyska(bod.X, bod.Y) else 0, bod.Y)
		if rohy and rohy[i] then
			local s = vzhled.sirka + 0.3
			local vrch = vzhled.vrch + 1.6
			dil(rodic, "Corner", misto * CFrame.new(0, (vrch - vzhled.spodek) / 2, 0), Vector3.new(s, vrch + vzhled.spodek, s), vzhled.kul)
			dil(rodic, "Flag", misto * CFrame.new(0.9, vrch - 0.5, 0), Vector3.new(1.4, 0.9, 0.16), Ploty.PRAPOREK, true)
			dil(rodic, "Band", misto * CFrame.new(0, vzhled.prkna[1] or 1, 0), Vector3.new(s + 0.16, 0.4, s + 0.16), Color3.new(1, 1, 1), true)
		else
			dil(rodic, "Post", misto * CFrame.new(0, (vzhled.vrch - vzhled.spodek) / 2, 0), kul, vzhled.kul, vzhled.hladke)
		end
		if svetla and not uzavrit and (i == 1 or i == #body) then
			local lucerna = Instance.new("Part")
			lucerna.Name = "Light"
			lucerna.Anchored = true
			lucerna.Size = Vector3.one * (vzhled.sirka - 0.1)
			lucerna.CFrame = misto * CFrame.new(0, vzhled.vrch + lucerna.Size.Y / 2, 0)
			lucerna.Color = rgb(255, 215, 136)
			lucerna.Material = Enum.Material.Neon
			ozdoba(lucerna)
			lucerna.Parent = rodic
		end
		local dalsi: Vector2? = body[i + 1]
		if not dalsi and uzavrit and #body > 2 then
			dalsi = body[1]
		end
		if dalsi then
			local cil: Vector2 = dalsi
			-- Bod na spojnici kulu (t = 0 az 1), vyska zeme v nem a jeho misto ve svete ve vysce h
			local function zem(t: number): number
				return if vyska then vyska(bod.X + (cil.X - bod.X) * t, bod.Y + (cil.Y - bod.Y) * t) else 0
			end
			local function svet(t: number, h: number): CFrame
				return povrch * CFrame.new(bod.X + (cil.X - bod.X) * t, h, bod.Y + (cil.Y - bod.Y) * t)
			end
			-- Pres hranu terasy plot nevede sikmo skalou: dole dobehne ke stene, nahore pokracuje
			-- od hrany dalsim kulem. Hranu hleda puleni intervalu (vyska je po kusech konstantni).
			local od, vOd, vCil = 0, zem(0), zem(1)
			local rovne = (cil - bod).Magnitude
			local pokusu = 0
			local uSteny = false -- usek zacina dole u steny terasy (plot pres hranu klesl)
			-- Usek plotu po jedne rovine od t0 do t1. Konec u steny terasy (stenaOd, stenaDo) dostane vlastni kul
			-- pul studu pred stenou a rahna konci u nej, ne ve skale. Je-li sousedni kul bliz nez KUL_U_STENY,
			-- staci on a rahna se vynechaji. Neviditelna zabrana vede dal az ke stene.
			local function usek(t0: number, t1: number, h0: number, h1: number, stenaOd: boolean, stenaDo: boolean)
				if not stenaOd and not stenaDo then
					prkna(svet(t0, h0).Position, svet(t1, h1).Position)
					return
				end
				local a = if stenaOd then math.min(t1, t0 + 0.5 / rovne) else t0
				local b = if stenaDo then math.max(a, t1 - 0.5 / rovne) else t1
				if (b - a) * rovne <= KUL_U_STENY then
					prkna(svet(t0, h0).Position, svet(t1, h1).Position, true)
					return
				end
				local nadZemi = CFrame.new(0, (vzhled.vrch - vzhled.spodek) / 2, 0)
				if stenaOd then
					dil(rodic, "Post", svet(a, h0) * nadZemi, kul, vzhled.kul, vzhled.hladke)
					prkna(svet(t0, h0).Position, svet(a, h0).Position, true)
				end
				if stenaDo then
					dil(rodic, "Post", svet(b, h1) * nadZemi, kul, vzhled.kul, vzhled.hladke)
					prkna(svet(b, h1).Position, svet(t1, h1).Position, true)
				end
				prkna(svet(a, h0).Position, svet(b, h1).Position)
			end
			while math.abs(vCil - vOd) > 1 and pokusu < 4 do
				pokusu += 1
				local pred, za = od, 1
				for _ = 1, 14 do
					local pul = (pred + za) / 2
					if math.abs(zem(pul) - vOd) > 0.01 then
						za = pul
					else
						pred = pul
					end
				end
				local vZa = zem(za)
				-- Kul na hrane stoji vzdy na vyssi strane, pul studu od okraje
				local nahore = if vZa > vOd then math.min(1, za + 0.5 / rovne) else math.max(od, pred - 0.5 / rovne)
				dil(rodic, "Post", svet(nahore, math.max(vOd, vZa)) * CFrame.new(0, (vzhled.vrch - vzhled.spodek) / 2, 0), kul, vzhled.kul, vzhled.hladke)
				if vZa > vOd then
					usek(od, pred, vOd, vOd, uSteny, true)
					od = nahore
					uSteny = false
				else
					usek(od, nahore, vOd, vOd, uSteny, false)
					od = za
					uSteny = true
				end
				vOd = vZa
			end
			usek(od, 1, vOd, vCil, uSteny, false)
		end
	end
end

-- Plot kolem ostrova, kousek od brehu (v pruhu, kde se nestavi). ostrov = cislo ostrova pro Obrys,
-- povrch = stred jeho travy. mezery = uhly ve stupnich jako v Obrysu (0 = +Z k dalsimu ostrovu,
-- 180 = -Z ke spawnu a clunu), kde zustane branka s lucernami.
function Ploty.obvod(rodic: Instance, povrch: CFrame, ostrov: number, vzhled: Vzhled, mezery: { number }): Model
	local model = Instance.new("Model")
	model.Name = "Fence"
	local function bod(uhel: number): Vector2
		local sx, sz = math.sin(uhel), math.cos(uhel)
		local r = Obrys.polomer(ostrov, sx, sz) - Ploty.OD_BREHU
		return Vector2.new(sx * r, sz * r)
	end
	local function usek(od: number, po: number, uzavrit: boolean)
		-- Delka oblouku po kouscich (polomer se meni), z ni pocet kulu
		local KROKU = 64
		local delka = 0
		local minuly = bod(od)
		for k = 1, KROKU do
			local b = bod(od + (po - od) * k / KROKU)
			delka += (b - minuly).Magnitude
			minuly = b
		end
		local n = math.max(1, math.ceil(delka / vzhled.roztec))
		local body: { Vector2 } = {}
		for k = 0, if uzavrit then n - 1 else n do
			table.insert(body, bod(od + (po - od) * k / n))
		end
		Ploty.cara(model, povrch, body, vzhled, uzavrit, true, nil, true, function(x: number, z: number): number
			return Obrys.vyska(ostrov, x, z)
		end)
	end
	-- Branka k mostu na Farmlandu je sirsi: plot konci vedle skaly vrcholu, na vrchol neleze
	local function branka(stupne: number): number
		return if ostrov == 1 and stupne % 360 == 0 then math.max(Ploty.PUL_BRANKY, Obrys.VRCHOL.pul + 1.5) else Ploty.PUL_BRANKY
	end
	local uhly = table.clone(mezery)
	table.sort(uhly)
	if #uhly == 0 then
		usek(0, 2 * math.pi, true)
	else
		for i, stupne in uhly do
			local dalsi = if i == #uhly then uhly[1] + 360 else uhly[i + 1]
			local a, b = math.rad(stupne), math.rad(dalsi)
			usek(a + branka(stupne) / bod(a).Magnitude, b - branka(dalsi) / bod(b).Magnitude, false)
		end
	end
	model.WorldPivot = povrch
	model.Parent = rodic
	return model
end

-- Parcela ohranicena provazem (puda na prodej, zadani autora 20. 12.): uzavrena smycka koliku s provazem
-- a ctyrmi rohovymi kuly s praporkem. Lezi na jedne strane cesty (strana = -1 vlevo, 1 vpravo),
-- mezi mistnimi souradnicemi z0 a z1 (math.huge = az kam ostrov saha) a od cesty (x = pruchod)
-- ke brehu, kousek pred plot kolem ostrova. Vraci false, kdyz se tam parcela nevejde.
function Ploty.parcela(rodic: Instance, povrch: CFrame, ostrov: number, z0: number, z1: number, strana: number, pruchod: number, vzhled: Vzhled): boolean
	local OD_PLOTU = Ploty.OD_BREHU + 2.5
	-- Kam az parcela na dane z saha smerem ke brehu (nil = tam uz ostrov neni dost siroky)
	local function kraj(z: number): number?
		if not Obrys.uvnitr(ostrov, strana * (pruchod + 4), z, OD_PLOTU) then
			return nil
		end
		local x = pruchod + 4
		while x < Obrys.NEJVETSI and Obrys.uvnitr(ostrov, strana * (x + 0.5), z, OD_PLOTU) do
			x += 0.5
		end
		return x
	end
	local dole = math.max(z0, -Obrys.NEJVETSI)
	local nahore = math.min(z1, Obrys.NEJVETSI)
	while dole < nahore and not kraj(dole) do
		dole += 0.5
	end
	while nahore > dole and not kraj(nahore) do
		nahore -= 0.5
	end
	-- Pod skalni stenou terasy drzi provaz odstup, at kuly nestoji v rimsach steny
	for _, t in (if ostrov == 1 then Obrys.TERASY else {}) do
		if nahore <= t.z and nahore > t.z - 1.6 then
			nahore = t.z - 1.6
		end
	end
	if nahore - dole < 6 then
		return false
	end
	local body: { Vector2 } = {}
	local rohy: { [number]: boolean } = {}
	local function usek(ax: number, az: number, bx: number, bz: number)
		-- Body od A (vcetne) k B (bez nej), A je roh parcely
		local n = math.max(1, math.ceil(math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2) / vzhled.roztec))
		rohy[#body + 1] = true
		for k = 0, n - 1 do
			table.insert(body, Vector2.new(strana * (ax + (bx - ax) * k / n), az + (bz - az) * k / n))
		end
	end
	local krajDole, krajNahore = kraj(dole) :: number, kraj(nahore) :: number
	usek(pruchod, dole, krajDole, dole)
	-- Vnejsi strana sleduje breh
	rohy[#body + 1] = true
	local n = math.max(1, math.ceil((nahore - dole) / vzhled.roztec))
	for k = 0, n - 1 do
		local z = dole + (nahore - dole) * k / n
		table.insert(body, Vector2.new(strana * (kraj(z) or pruchod + 4), z))
	end
	usek(krajNahore, nahore, pruchod, nahore)
	usek(pruchod, nahore, pruchod, dole)
	-- Parcela lezi cela na jedne rovine (rady parcel se kryji s terasami): provaz stoji ve vysce jejiho stredu
	local naTerase = povrch * CFrame.new(0, Obrys.vyska(ostrov, strana * (pruchod + 6), (dole + nahore) / 2), 0)
	Ploty.cara(rodic, naTerase, body, vzhled, true, false, rohy)
	return true
end

-- Ohradka kolem ctvercove stavby (zahon). misto = stred na povrchu, strana = strana pudorysu,
-- branka = sirka mezery uprostred predni strany (-Z, ke spawnu).
function Ploty.ohrada(rodic: Instance, misto: CFrame, strana: number, branka: number, vzhled: Vzhled)
	local r = strana / 2 - vzhled.sirka / 2
	local g = branka / 2
	local rohy = { Vector2.new(-g, -r), Vector2.new(-r, -r), Vector2.new(-r, r), Vector2.new(r, r), Vector2.new(r, -r), Vector2.new(g, -r) }
	local body: { Vector2 } = { rohy[1] }
	for i = 2, #rohy do
		local a, b = rohy[i - 1], rohy[i]
		local kusu = math.max(1, math.ceil((b - a).Magnitude / vzhled.roztec - 0.01))
		for k = 1, kusu do
			table.insert(body, a:Lerp(b, k / kusu))
		end
	end
	Ploty.cara(rodic, misto, body, vzhled, false, false)
end

return Ploty
