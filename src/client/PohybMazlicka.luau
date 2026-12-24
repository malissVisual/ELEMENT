--!strict
-- Drobne pohyby jednotlivych kostek v souradnicich Vzhledu. Prochazka a Pozdrav
-- vlastni sve pivoty, proto nikdy nevracime zvire na stare misto ve svete.
local Pohyb = {}
local nahoda = Random.new()
type Kostka = { dil: BasePart, zaklad: CFrame, velikost: Vector3, skupina: string }
export type Kostra = {
	tvor: Model, roste: boolean,
	model: Model, dily: { Kostka }, krk: CFrame, krok: number,
	faze: number, rytmus: number, mrknout: number, zavrene: boolean,
	dalsi: number, vPohybu: number, daleko: boolean,
}

function Pohyb.priprav(tvor: Model): Kostra?
	local model = tvor:FindFirstChild("Vzhled")
	if not model or not model:IsA("Model") then return nil end
	local hlava = model:FindFirstChild("Head")
	local krok = model:GetAttribute("Krok")
	if not hlava or not hlava:IsA("BasePart") or typeof(krok) ~= "number" then return nil end
	local zaklad = model:GetPivot()
	local krk = zaklad:ToObjectSpace(hlava.CFrame) * CFrame.new(0, -2 * krok, 1.6 * krok)
	local dily: { Kostka } = {}
	for _, dil in model:GetChildren() do
		if not dil:IsA("BasePart") then continue end
		local j = dil.Name
		local poloha = zaklad:ToObjectSpace(dil.CFrame)
		local skupina = "hlava"
		if j == "Body" or j == "Chest" or j == "Ruff" or j == "Shell" or j == "Leaf" or j == "Flame" or j == "Spine" then
			-- Stoji s telem. Zapamatujeme si je jen kvuli nafouknuti pri rustu.
			skupina = "telo"
		elseif j == "Tail" then
			skupina = "ocas"
		elseif j == "Wing" or j == "Claw" then
			skupina = if poloha.X < 0 then "leve" else "prave"
		elseif j == "Paw" or j == "Toe" then
			skupina = if poloha.X * poloha.Z > 0 then "krokA" else "krokB"
		end
		table.insert(dily, { dil = dil, zaklad = poloha, velikost = dil.Size, skupina = skupina })
	end
	local druh = model:GetAttribute("Druh")
	return {
		tvor = tvor, roste = false,
		model = model, dily = dily, krk = krk, krok = krok, faze = nahoda:NextNumber(0, 6.28),
		rytmus = (if druh == "zemni" then 1.4 elseif druh == "blesk" then 3.2 else 2.2) * nahoda:NextNumber(0.9, 1.1),
		mrknout = os.clock() + nahoda:NextNumber(0.8, 4), zavrene = false,
		dalsi = 0, vPohybu = 0, daleko = false,
	}
end

local function otoc(bod: CFrame, otoceni: CFrame): CFrame
	return bod * otoceni * bod:Inverse()
end

-- Rust do dalsi faze. Controllers/Krmeni nastavi na novem (vetsim) modelu Tvor_<id> atributy
-- Roste = os.clock(), kdy rust zacne (smi byt v budoucnu), a RosteOd = pomer stare a nove velikosti.
-- Do zacatku ma model starou velikost, pak se kratce smrskne, vyskoci nad plnou velikost a usadi se.
Pohyb.RUST_TRVA = 0.8
Pohyb.RUST_SMRSK = 0.3 -- podil doby, po ktery se smrskava; pak vyskoci
local SMRSK = 0.84 -- na kolik stare velikosti se pred vyskokem stahne
Pohyb.RUST_STAH = SMRSK
local function nafouknuti(u: number, od: number): number
	if u <= 0 then
		return od
	elseif u < Pohyb.RUST_SMRSK then
		local v = u / Pohyb.RUST_SMRSK
		return od * (1 - (1 - SMRSK) * v * (2 - v))
	end
	local v = (u - Pohyb.RUST_SMRSK) / (1 - Pohyb.RUST_SMRSK) - 1
	local zpet = 2.6 -- sila prestreleni (asi 10 % nad plnou velikost)
	local zdola = od * SMRSK
	return zdola + (1 - zdola) * (1 + (zpet + 1) * v * v * v + zpet * v * v)
end

function Pohyb.kresli(k: Kostra, cas: number, fazeKroku: number, jde: boolean, vzdalenost: number)
	local daleko = vzdalenost > 46
	local zacatek = k.tvor:GetAttribute("Roste")
	local meritko = 1
	if typeof(zacatek) == "number" then
		local u = (cas - zacatek) / Pohyb.RUST_TRVA
		if u < 1 then
			local od = k.tvor:GetAttribute("RosteOd")
			meritko = nafouknuti(u, if typeof(od) == "number" then math.clamp(od, 0.4, 1) else 0.78)
			k.roste = true
		else
			k.tvor:SetAttribute("Roste", nil)
			k.tvor:SetAttribute("RosteOd", nil)
		end
	end
	local dorostl = k.roste and meritko == 1 -- posledni snimek vrati presne rozmery
	if dorostl then k.roste = false end
	local meni = meritko ~= 1 or dorostl
	if daleko and k.daleko and not meni then return end
	if not daleko and not meni and cas < k.dalsi then return end
	local uvnitr = not daleko
	k.dalsi = cas + (if vzdalenost < 25 then 1/30 else 1/15)
	k.daleko = daleko
	local t = cas * k.rytmus + k.faze
	local dech = math.sin(t)
	local naklon = math.sin(t * 0.53)
	local s = k.krok
	k.vPohybu += ((if jde then 1 else 0) - k.vPohybu) * 0.48
	local pohyb = k.vPohybu
	local zdvih = math.sin(fazeKroku) * pohyb
	local posun = math.cos(fazeKroku) * pohyb * 1.12 * s
	local mavnuti = 0.058 * dech + 0.19 * zdvih
	local rameno = CFrame.new(3.2 * s, 4 * s, 1 * s)
	local postoj: { [string]: CFrame } = {
		telo = CFrame.identity,
		hlava = CFrame.new(0, (0.18 * dech + 0.26 * math.abs(zdvih)) * s, 0)
			* otoc(k.krk, CFrame.Angles(0.035 * dech, 0.115 * naklon, 0.053 * naklon)),
		ocas = otoc(CFrame.new(0, 3 * s, 4.7 * s), CFrame.Angles(0.06 * dech, 0.21 * math.sin(t + 0.45) + 0.1 * zdvih, 0)),
		prave = otoc(rameno, CFrame.Angles(0, 0, mavnuti)),
		leve = otoc(CFrame.new(-3.2 * s, 4 * s, s), CFrame.Angles(0, 0, -mavnuti)),
		krokA = CFrame.new(0, math.max(0, zdvih) * 0.82 * s, posun),
		krokB = CFrame.new(0, math.max(0, -zdvih) * 0.82 * s, -posun),
	}
	if cas > k.mrknout + 0.14 then k.mrknout = cas + nahoda:NextNumber(2.4, 5.7) end
	local mrka = uvnitr and cas >= k.mrknout
	local zaklad = k.model:GetPivot()
	for _, cast in k.dily do
		local dil = cast.dil
		if not dil.Parent then continue end
		if mrka ~= k.zavrene or meni then
			if dil.Name == "Eye" then
				dil.Size = (if mrka then cast.velikost * Vector3.new(1, 0.16, 1) else cast.velikost) * meritko
			elseif dil.Name == "Iris" or dil.Name == "Shine" then
				dil.LocalTransparencyModifier = if mrka then 1 else 0
			end
		end
		if meni then
			if dil.Name ~= "Eye" then
				dil.Size = cast.velikost * meritko
			end
			local misto = cast.zaklad
			dil.CFrame = zaklad * postoj[cast.skupina] * (misto.Rotation + misto.Position * meritko)
			continue
		end
		if cast.skupina == "telo" then continue end -- telo se samo nehybe, drzi se pivotu modelu
		dil.CFrame = zaklad * (if daleko then CFrame.identity else postoj[cast.skupina]) * cast.zaklad
	end
	k.zavrene = mrka
end

---------------------------------------------------------------------------------------------------
-- Vyrazy a pozy pro okna, souboj, dojo a fotky (autor 24. 12.: "vic zivota do toho"). Na rozdil od
-- kresli() bezi i mimo svet (ViewportFrame) a kazdy snimek dostane celou pozu.

export type Poza = {
	hlava: Vector3?, -- sklon (kladny = nahoru), otoceni, naklon do strany ve stupnich
	kridla: number?, -- zvednuti ve stupnich
	ocas: number?, -- vychyleni do strany ve stupnich
	telo: number?, -- vzepreni predku ve stupnich
	tlapkaL: number?, -- 0 az 1: zvednuta predni tlapka
	tlapkaP: number?,
	krok: number?, -- faze behu; bez udani stoji
	pusa: number?, -- 0 az 1
	oci: string?, -- "mrk" zavrene, "stesti" jako ^ ^
}
type Noha = { dil: BasePart, zaklad: CFrame, pant: CFrame, predni: boolean, prava: boolean }
export type Figurka = {
	model: Model, krok: number, mera: number, krk: CFrame,
	dily: { Kostka }, nohy: { Noha }, usta: { Kostka }, oblouky: { Kostka }, zobak: Kostka?,
	oci: string,
}

local function novyDil(model: Model, jmeno: string, zaklad: CFrame, velikost: Vector3, barva: Color3): Kostka
	local dil = Instance.new("Part")
	dil.Name = jmeno
	dil.Anchored = true
	dil.CanCollide = false
	dil.CanTouch = false
	dil.CanQuery = false
	dil.CastShadow = false
	dil.Material = Enum.Material.Plastic
	dil.TopSurface = Enum.SurfaceType.Smooth
	dil.BottomSurface = Enum.SurfaceType.Smooth
	dil.Color = barva
	dil.Size = velikost
	dil.Transparency = 1
	dil.CFrame = model:GetPivot() * zaklad
	dil.Parent = model
	return { dil = dil, zaklad = zaklad, velikost = velikost, skupina = "hlava" }
end

-- Model ze StudsPets.create v zakladnim postoji. Pusu a vesele oci si prida sam.
function Pohyb.figurka(model: Model): Figurka?
	local s = model:GetAttribute("Krok")
	local hlava = model:FindFirstChild("Head")
	if typeof(s) ~= "number" or not hlava or not hlava:IsA("BasePart") then
		return nil
	end
	local mera = model:GetScale()
	s *= mera
	local koren = model:GetPivot()
	local krk = koren:ToObjectSpace(hlava.CFrame) * CFrame.new(0, -2 * s, 1.6 * s)
	local f: Figurka = { model = model, krok = s, mera = mera, krk = krk, dily = {}, nohy = {}, usta = {}, oblouky = {}, zobak = nil, oci = "" }
	local usmev: Kostka? = nil
	local oci: { Kostka } = {}
	for _, dil in model:GetChildren() do
		if not dil:IsA("BasePart") then
			continue
		end
		local j = dil.Name
		if j == "Mouth" or j == "Tongue" or j == "HappyEye" then
			dil:Destroy()
			continue
		end
		local misto = koren:ToObjectSpace(dil.CFrame)
		if j == "Paw" or j == "Toe" then
			table.insert(f.nohy, { dil = dil, zaklad = misto, pant = CFrame.new(misto.X, 2.4 * s, if misto.Z < 0 then -1.6 * s else 3.8 * s), predni = misto.Z < 0, prava = misto.X > 0 })
			continue
		end
		local skupina = "hlava"
		if j == "Body" or j == "Chest" or j == "Ruff" or j == "Shell" or j == "Leaf" or j == "Flame" or j == "Spine" then
			skupina = "telo"
		elseif j == "Tail" then
			skupina = "ocas"
		elseif j == "Wing" or j == "Claw" then
			skupina = if misto.X < 0 then "leve" else "prave"
		end
		local k: Kostka = { dil = dil, zaklad = misto, velikost = dil.Size, skupina = skupina }
		table.insert(f.dily, k)
		if j == "Smile" and math.abs(misto.X) < 0.2 * s then
			usmev = k
		elseif j == "Eye" then
			table.insert(oci, k)
		elseif j == "Beak" and (not f.zobak or misto.Y < (f.zobak :: Kostka).zaklad.Y) then
			f.zobak = k
		end
	end
	local barvaOka = if oci[1] then oci[1].dil.Color else Color3.new(0.13, 0.1, 0.2)
	if usmev then
		-- Uzky usmev je na cumaku (tam je pusa mensi), siroky primo na hlave
		local cumak = usmev.velikost.X < 0.6 * s
		local w, h = if cumak then 1.5 * s else 2.1 * s, if cumak then 1.05 * s else 1.5 * s
		local y = if cumak then -0.3 * s else -0.1 * s
		local z = if cumak then 0.02 * s else 0
		table.insert(f.usta, novyDil(model, "Mouth", usmev.zaklad * CFrame.new(0, y, z), Vector3.new(w, h, 0.46 * s), Color3.fromHex("5A1830")))
		table.insert(f.usta, novyDil(model, "Tongue", usmev.zaklad * CFrame.new(0, y - h * 0.24, z - 0.03 * s), Vector3.new(w * 0.6, h * 0.42, 0.46 * s), Color3.fromHex("FF8394")))
	end
	for _, oko in oci do
		local b = oko.velikost.X * 0.74
		for _, strana in { -1, 1 } do
			table.insert(f.oblouky, novyDil(model, "HappyEye",
				oko.zaklad * CFrame.new(strana * b * 0.38, 0, -0.04 * s) * CFrame.Angles(0, 0, -strana * 0.72),
				Vector3.new(b, 0.44 * s, oko.velikost.Z), barvaOka))
		end
	end
	return f
end

-- Postavi figurku na koren v dane poze
function Pohyb.poza(f: Figurka, koren: CFrame, p: Poza)
	local s = f.krok
	local m = f.model:GetScale() / f.mera
	f.model.WorldPivot = koren
	local h = p.hlava or Vector3.zero
	local kridla, ocas = math.rad(p.kridla or 0), math.rad(p.ocas or 0)
	-- Vzepreni: telo se otaci kolem zadnich nohou, ty zustanou na zemi
	local telo = otoc(CFrame.new(0, 1.2 * s, 4.4 * s), CFrame.Angles(math.rad(p.telo or 0), 0, 0))
	local beh = p.krok
	local postoj: { [string]: CFrame } = {
		telo = telo,
		hlava = telo * otoc(f.krk, CFrame.Angles(math.rad(h.X), math.rad(h.Y), math.rad(h.Z))),
		ocas = telo * otoc(CFrame.new(0, 3 * s, 4.7 * s), CFrame.Angles(0, ocas, 0)),
		prave = telo * otoc(CFrame.new(3.2 * s, 4 * s, s), CFrame.Angles(0, 0, kridla)),
		leve = telo * otoc(CFrame.new(-3.2 * s, 4 * s, s), CFrame.Angles(0, 0, -kridla)),
	}
	local function polozit(dil: BasePart, zaklad: CFrame)
		dil.CFrame = koren * (if m == 1 then zaklad else zaklad.Rotation + zaklad.Position * m)
	end
	local oci = p.oci or ""
	local zmena = oci ~= f.oci
	f.oci = oci
	for _, k in f.dily do
		local dil = k.dil
		if zmena then
			if dil.Name == "Eye" then
				dil.Size = k.velikost * m * (if oci == "mrk" then Vector3.new(1, 0.16, 1) else Vector3.one)
				dil.Transparency = if oci == "stesti" then 1 else 0
			elseif dil.Name == "Iris" or dil.Name == "Shine" then
				dil.Transparency = if oci == "" then 0 else 1
			end
		end
		polozit(dil, postoj[k.skupina] * k.zaklad)
	end
	if zmena then
		for _, k in f.oblouky do
			k.dil.Transparency = if oci == "stesti" then 0 else 1
		end
	end
	for _, k in f.oblouky do
		polozit(k.dil, postoj.hlava * k.zaklad)
	end
	local pusa = math.clamp(p.pusa or 0, 0, 1)
	for _, k in f.usta do
		k.dil.Transparency = if pusa > 0.05 then 0 else 1
		local v = k.velikost
		k.dil.Size = Vector3.new(v.X, math.max(v.Y * pusa, 0.02), v.Z) * m
		polozit(k.dil, postoj.hlava * k.zaklad * CFrame.new(0, v.Y * (1 - pusa) * 0.5, 0))
	end
	local zobak = f.zobak
	if zobak then
		polozit(zobak.dil, postoj.hlava * CFrame.new(0, -0.55 * s * pusa, 0) * zobak.zaklad)
	end
	for _, n in f.nohy do
		local zdvih = if n.predni then (if n.prava then p.tlapkaP else p.tlapkaL) or 0 else 0
		local uhel = zdvih * 1.25
		if beh then
			uhel += 0.75 * math.sin(beh + (if n.predni then 0 else 2.4) + (if n.prava then 0.5 else 0))
		end
		local noha = otoc(n.pant, CFrame.Angles(uhel, 0, 0)) + Vector3.new(0, zdvih * 0.7 * s, 0)
		polozit(n.dil, (if n.predni then telo else CFrame.identity) * noha * n.zaklad)
	end
end

-- Pohyblive nalady. t = sekundy od zacatku nalady.
function Pohyb.nalada(druh: string, t: number): Poza
	if druh == "rev" then
		local sila = math.sin(math.clamp(t / 0.75, 0, 1) * math.pi) ^ 0.6
		return { hlava = Vector3.new(16 * sila, 4 * math.sin(t * 40) * sila, 0), pusa = sila, kridla = 34 * sila, telo = 12 * sila, tlapkaL = 0.5 * sila, tlapkaP = 0.5 * sila, ocas = 14 * math.sin(t * 14) }
	elseif druh == "bolest" then
		return { hlava = Vector3.new(-14, 0, 12 * math.sin(t * 22) * math.max(0, 1 - t * 2)), oci = "mrk", pusa = 0.35, kridla = -14 }
	elseif druh == "radost" then
		return { hlava = Vector3.new(6, 0, 11 * math.sin(t * 7)), oci = "stesti", pusa = 0.8, kridla = 20 + 22 * math.sin(t * 16), ocas = 26 * math.sin(t * 13), telo = 5, tlapkaL = math.max(0, math.sin(t * 7)) * 0.6, tlapkaP = math.max(0, -math.sin(t * 7)) * 0.6 }
	elseif druh == "mava" then
		return { hlava = Vector3.new(3, 0, -12), oci = "stesti", pusa = 0.55, tlapkaP = 0.85 + 0.3 * math.sin(t * 12), telo = 7, ocas = 18 * math.sin(t * 9), kridla = 8 }
	end
	-- klid: dycha, rozhlizi se a mrka
	return {
		hlava = Vector3.new(2 * math.sin(t * 2.1), 9 * math.sin(t * 0.7), 5 * math.sin(t * 1.1)),
		kridla = 4 * math.sin(t * 2.1), ocas = 13 * math.sin(t * 2.6), oci = if t % 3.4 > 3.24 then "mrk" else nil,
	}
end

-- Predstaveni v okne: chvili se kouka na hrace, zamava, zarve, poskakuje. Vraci pozu, vyskok (nasobek
-- vysky) a otoceni. Zadna cast neni zady dele nez na mrknuti (jedna otocka pri radosti).
function Pohyb.predstaveni(t: number): (Poza, number, number)
	local c = t % 13
	local kolem = 0.42 * math.sin(t * 0.55)
	if c > 2.2 and c < 4 then
		return Pohyb.nalada("mava", c - 2.2), 0, kolem * 0.4
	elseif c > 6.4 and c < 7.25 then
		return Pohyb.nalada("rev", c - 6.4), 0, kolem * 0.6
	elseif c > 9.4 and c < 11.4 then
		local u = c - 9.4
		local tocka = if u > 0.8 and u < 1.4 then (u - 0.8) / 0.6 else 0
		return Pohyb.nalada("radost", u), 0.13 * math.abs(math.sin(u * math.pi / 0.5)), kolem + tocka * 2 * math.pi
	end
	return Pohyb.nalada("klid", t), 0, kolem
end

-- Nehybne pozy do seznamu, at karty nevypadaji jako jedna rada sosek
local KARTY: { Poza } = {
	{ hlava = Vector3.new(3, 8, 9), pusa = 0.6, tlapkaP = 0.5, kridla = 12 },
	{ hlava = Vector3.new(5, -8, -10), oci = "stesti", pusa = 0.7, kridla = 24 },
	{ hlava = Vector3.new(-2, 12, 5), kridla = 5, ocas = 16 },
	{ hlava = Vector3.new(12, -4, 0), pusa = 1, kridla = 32, telo = 9, tlapkaL = 0.6, tlapkaP = 0.4 },
	{ hlava = Vector3.new(4, 0, -13), pusa = 0.45, tlapkaL = 0.8, ocas = -18, kridla = 9 },
}
function Pohyb.kartickova(cislo: number): Poza
	return KARTY[cislo % #KARTY + 1]
end

return Pohyb
