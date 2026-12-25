--!strict
-- Drobne pohyby jednotlivych kostek v souradnicich Vzhledu. Prochazka a Pozdrav
-- vlastni sve pivoty, proto nikdy nevracime zvire na stare misto ve svete.
local Pohyb = {}
local nahoda = Random.new()
type Kostka = { dil: BasePart, zaklad: CFrame, velikost: Vector3, skupina: string }
export type Kostra = {
	tvor: Model, roste: boolean,
	model: Model, dily: { Kostka }, krk: CFrame, krok: number,
	kloubOcasu: CFrame, kloubPravy: CFrame, kloubLevy: CFrame,
	dohled: number, -- dal od kamery se dily nehybou
	faze: number, rytmus: number, mrknout: number, zavrene: boolean,
	dalsi: number, vPohybu: number, daleko: boolean,
	naposled: number, -- kdy se naposled kreslil
	naRadian: number, rytmusNejvic: number, -- jak daleko dojde za radian kroku a kolik radianu za sekundu nohy stihnou
	-- Vyrazy ve svete (Pohyb.zij): figurka vznikne, az kdyz je mazlicek poprve blizko
	hladky: boolean, -- model z Blenderu: ma vicka a presne klouby
	hlava: BasePart, figurka: any, bezFigurky: boolean, vyraz: boolean,
	nalada: string, naladaOd: number, minula: string, minulaOd: number, zmena: number,
	pohledX: number, pohledY: number,
}

-- S cim se dil hybe. Co tu neni (oci, usi, rohy, hriva, cupynka...), patri k hlave.
local TELO: { [string]: boolean } = {
	Body = true, Chest = true, Belly = true, Ruff = true, Shell = true, Leaf = true, Flame = true, Spine = true, Stripe = true, Glow = true,
}
local function skupinaDilu(jmeno: string, misto: CFrame): string
	if TELO[jmeno] then
		return "telo"
	elseif jmeno == "Tail" then
		return "ocas"
	elseif jmeno == "Wing" or jmeno == "Claw" then
		return if misto.X < 0 then "leve" else "prave"
	elseif jmeno == "Paw" or jmeno == "Toe" then
		return if misto.X * misto.Z > 0 then "krokA" else "krokB"
	elseif jmeno == "Noha" then
		return if misto.X > 0 then "krokA" else "krokB" -- dvounozec: cela noha s prsty drzi pohromade
	end
	return "hlava"
end

-- Klouby jsou zadane v mrizce juniora. Mlade ma telicko male a nizke, dospely velke a vysoke, proto se bod
-- prepocte podle skutecneho trupu. Druhy vysledek = kolikrat je trup delsi nez u juniora.
local function naTrupu(model: Model, s: number): ((x: number, y: number, z: number) -> CFrame, number)
	local trup: BasePart? = nil
	for _, dil in model:GetChildren() do
		-- Nektere druhy maji dilu Body vic (krunyr, bricho), trup je nejvyssi
		if dil:IsA("BasePart") and dil.Name == "Body" and (not trup or dil.Size.Y > trup.Size.Y) then
			trup = dil
		end
	end
	if not trup then
		return function(x, y, z)
			return CFrame.new(x * s, y * s, z * s)
		end, 1
	end
	local stred, k = model:GetPivot():ToObjectSpace(trup.CFrame).Position, trup.Size / Vector3.new(7, 5.6, 8.1)
	return function(x, y, z)
		return CFrame.new(x * k.X, stred.Y + (y - 4.35) * k.Y, stred.Z + (z - 1.45) * k.Z)
	end, k.Z / s
end

-- Hladky model ma u kazdeho dilu zapsany presny kloub, u modelu z kostek se odhaduje podle trupu
local function kloubDilu(model: Model, jmeno: string, strana: number?): CFrame?
	for _, dil in model:GetChildren() do
		local bod = if dil.Name == jmeno then dil:GetAttribute("Kloub") else nil
		if typeof(bod) == "Vector3" and (not strana or bod.X * strana > 0) then
			return CFrame.new(bod * model:GetScale())
		end
	end
	return nil
end
local function kloubKridla(model: Model, strana: number): CFrame?
	return kloubDilu(model, "Wing", strana) or kloubDilu(model, "Claw", strana)
end

-- Hladky mazlicek zavira oci vickem, z kostek je splosti
local function vicka(dily: { Kostka }, zavrit: boolean)
	for _, k in dily do
		local j = k.dil.Name
		if j == "Lid" then
			k.dil.Transparency = if zavrit then 0 else 1
		elseif j == "Eye" or j == "Shine" then
			k.dil.Transparency = if zavrit then 1 else 0
		end
	end
end

-- Obr na nejvyssi urovni je videt pres cely ostrov, proto zije i dal od kamery (jen se hybe ridceji)
local DOHLED, DOHLED_OBRA = 46, 90
-- Zblizka v kazdem snimku: telo jede plynule, a kdyby nohy kreslily ridceji, cukaly by pod nim
local function perioda(vzdalenost: number): number
	return if vzdalenost < 45 then 0 elseif vzdalenost < 70 then 1 / 30 else 1 / 15
end

-- Krok podle delky nohou: tlapka na zemi neklouze. Velky mazlicek kraci pomalu, maly drobi, ale nikdo nekmita.
local VYKYV = 0.75 -- jak daleko noha vykyvne (radiany)
local function krokNohou(model: Model, s: number): (number, number)
	local mera = model:GetScale()
	local koren = model:GetPivot()
	local kycel, dvounohy = 0, false
	for _, dil in model:GetChildren() do
		if dil:IsA("BasePart") and (dil.Name == "Paw" or dil.Name == "Noha") then
			local bod = dil:GetAttribute("Kloub")
			dvounohy = dvounohy or dil.Name == "Noha"
			kycel = math.max(kycel, if typeof(bod) == "Vector3" then bod.Y * mera else koren:ToObjectSpace(dil.CFrame).Y + 0.42 * dil.Size.Y)
		end
	end
	if kycel < 0.5 * s then
		kycel = 2.7 * s
	end
	local vykyv = VYKYV * (if dvounohy then math.clamp(3.4 * s / kycel, 0.45, 1) else 1)
	return 2 * kycel * math.sin(vykyv) / math.pi, 2 * math.pi * 2.6 / kycel ^ 0.25
end

-- O kolik se posune faze kroku pri teto rychlosti (studu za sekundu)
function Pohyb.postup(k: Kostra, rychlost: number, dt: number): number
	return k.rytmusNejvic * math.tanh(rychlost / k.naRadian / k.rytmusNejvic) * dt
end

-- Rozejde se a zastavi plynule, at uz se kresli jakkoli casto. Vraci cas od minuleho kresleni.
local function rozejit(k: Kostra, cas: number, jde: boolean): number
	local dt = math.clamp(cas - k.naposled, 0, 0.2)
	k.naposled = cas
	k.vPohybu += ((if jde then 1 else 0) - k.vPohybu) * (1 - math.exp(-14 * dt))
	return dt
end

function Pohyb.priprav(tvor: Model): Kostra?
	local model = tvor:FindFirstChild("Vzhled")
	if not model or not model:IsA("Model") then return nil end
	local hlava = model:FindFirstChild("Head")
	local krok = model:GetAttribute("Krok")
	if not hlava or not hlava:IsA("BasePart") or typeof(krok) ~= "number" then return nil end
	local zaklad = model:GetPivot()
	local krk = kloubDilu(model, "Head") or zaklad:ToObjectSpace(hlava.CFrame) * CFrame.new(0, -2 * krok, 1.6 * krok)
	local dily: { Kostka } = {}
	for _, dil in model:GetChildren() do
		if not dil:IsA("BasePart") then continue end
		local poloha = zaklad:ToObjectSpace(dil.CFrame)
		-- Skupina "telo" stoji, pamatujeme si ji jen kvuli nafouknuti pri rustu
		table.insert(dily, { dil = dil, zaklad = poloha, velikost = dil.Size, skupina = skupinaDilu(dil.Name, poloha) })
	end
	local druh = model:GetAttribute("Druh")
	local kloub = naTrupu(model, krok)
	local naRadian, rytmusNejvic = krokNohou(model, krok)
	return {
		naposled = 0, naRadian = naRadian, rytmusNejvic = rytmusNejvic,
		kloubOcasu = kloubDilu(model, "Tail") or kloub(0, 3, 4.7),
		kloubPravy = kloubKridla(model, 1) or kloub(3.2, 4, 1), kloubLevy = kloubKridla(model, -1) or kloub(-3.2, 4, 1),
		hladky = model:GetAttribute("Hladky") == true,
		dohled = if model:GetAttribute("Faze") == 4 then DOHLED_OBRA else DOHLED,
		hlava = hlava, figurka = nil, bezFigurky = false, vyraz = false,
		nalada = "", naladaOd = 0, minula = "", minulaOd = 0, zmena = 0, pohledX = 0, pohledY = 0,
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
	local daleko = vzdalenost > k.dohled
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
	k.dalsi = cas + perioda(vzdalenost)
	k.daleko = daleko
	local t = cas * k.rytmus + k.faze
	local dech = math.sin(t)
	local naklon = math.sin(t * 0.53)
	local s = k.krok
	rozejit(k, cas, jde)
	local pohyb = k.vPohybu
	local zdvih = math.sin(fazeKroku) * pohyb
	local posun = math.cos(fazeKroku) * pohyb * 1.12 * s
	local mavnuti = 0.058 * dech + 0.19 * zdvih
	local postoj: { [string]: CFrame } = {
		telo = CFrame.identity,
		hlava = CFrame.new(0, (0.18 * dech + 0.26 * zdvih * zdvih) * s, 0)
			* otoc(k.krk, CFrame.Angles(0.035 * dech, 0.115 * naklon, 0.053 * naklon)),
		ocas = otoc(k.kloubOcasu, CFrame.Angles(0.06 * dech, 0.21 * math.sin(t + 0.45) + 0.1 * zdvih, 0)),
		prave = otoc(k.kloubPravy, CFrame.Angles(0, 0, mavnuti)),
		leve = otoc(k.kloubLevy, CFrame.Angles(0, 0, -mavnuti)),
		krokA = CFrame.new(0, math.max(0, zdvih) * 0.82 * s, posun),
		krokB = CFrame.new(0, math.max(0, -zdvih) * 0.82 * s, -posun),
	}
	if cas > k.mrknout + 0.14 then k.mrknout = cas + nahoda:NextNumber(2.4, 5.7) end
	local mrka = uvnitr and cas >= k.mrknout
	local zaklad = k.model:GetPivot()
	if k.hladky and mrka ~= k.zavrene then vicka(k.dily, mrka) end
	for _, cast in k.dily do
		local dil = cast.dil
		if not dil.Parent then continue end
		if not k.hladky and (mrka ~= k.zavrene or meni) then
			if dil.Name == "Eye" then
				dil.Size = (if mrka then cast.velikost * Vector3.new(1, 0.16, 1) else cast.velikost) * meritko
			elseif dil.Name == "Iris" or dil.Name == "Shine" then
				dil.LocalTransparencyModifier = if mrka then 1 else 0
			end
		end
		if meni then
			if k.hladky or dil.Name ~= "Eye" then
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
	sed: number?, -- 0 az 1: sedi na zadku
	lezi: number?, -- 0 az 1: lezi na brise
	zdvih: number?, -- telo nad tlapkami v dilcich mrizky (dech, poskok)
	jazyk: Vector2?, -- X strana (-1 az 1), Y vyplazeni (0 az 1)
	klus: boolean?, -- nohy do krize (chuze), jinak skoky (beh)
	beh: number?, -- plynule mezi klusem (0) a behem (1), ma prednost pred klus
	chod: CFrame?, -- pohupovani celeho mazlicka i s nohama pri chuzi a behu
	krokSila: number?, -- 0 az 1, jak moc nohy kmitaji
}
local DLOUHE_NOHY = 4 -- dilku mrizky: od teto vysky se nohy pri lehu skladaji
-- velikost = v zakladnim postoji, stisk = o kolik je noha prave stlacena (1 = vubec)
type Noha = { dil: BasePart, zaklad: CFrame, pant: CFrame, predni: boolean, prava: boolean, velikost: Vector3, stisk: number }
export type Figurka = {
	model: Model, krok: number, mera: number, krk: CFrame,
	dily: { Kostka }, nohy: { Noha }, usta: { Kostka }, oblouky: { Kostka }, zobak: Kostka?,
	hladky: boolean, usmev: BasePart?, -- hladky model otevre celist (Beak) a usmev pritom schova
	dvounohy: boolean, kmit: number, -- jak daleko kmitaji nohy pri chuzi (dlouhe mene)
	mavnuti: number, -- kridla zvednuta do V se pri mavnuti otviraji do stran, ne pres hlavu
	oci: string,
	-- O kolik se smi telo sklonit, nez se dotkne zeme (dilky mrizky a stupne)
	lehnuti: number, skrceni: number, kles: number, sedani: number, predklon: number,
	opora: { [string]: { Vector3 } }, -- spodni rohy dilu podle skupiny (jen hladky model), at nic nezajede do zeme
	kyvadlo: CFrame, predek: CFrame, kloubOcasu: CFrame, kloubPravy: CFrame, kloubLevy: CFrame, -- body, kolem kterych se casti otaceji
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

-- O kolik je skupina dilu v dane poloze pod zemi, a jak daleko od bodu "od" je ten nejnizsi roh
local function podZemi(rohy: { Vector3 }?, kde: CFrame, od: Vector3?): (number, number)
	local dno, rameno = 0, 0
	for _, roh in rohy or {} do
		local bod = kde * roh
		if bod.Y < dno then
			dno = bod.Y
			rameno = if od then (bod - od).Magnitude else 0
		end
	end
	return -dno, rameno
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
	local krk = kloubDilu(model, "Head") or koren:ToObjectSpace(hlava.CFrame) * CFrame.new(0, -2 * s, 1.6 * s)
	local hladky = model:GetAttribute("Hladky") == true
	local kloub, delkaTrupu = naTrupu(model, s)
	local f: Figurka = { model = model, krok = s, mera = mera, krk = krk, dily = {}, nohy = {}, usta = {}, oblouky = {}, zobak = nil, hladky = hladky, usmev = nil, dvounohy = false, kmit = 1, mavnuti = 1, oci = "", lehnuti = 0, skrceni = 1, kles = 0, sedani = 0, predklon = 0, opora = {},
		kyvadlo = kloub(0, 1.2, 4.4), predek = kloub(0, 1.6, -2), kloubOcasu = kloubDilu(model, "Tail") or kloub(0, 3, 4.7), kloubPravy = kloubKridla(model, 1) or kloub(3.2, 4, 1), kloubLevy = kloubKridla(model, -1) or kloub(-3.2, 4, 1) }
	local kycle, zadniKycle = kloub(0, 0, -1.6).Z, kloub(0, 0, 3.8).Z
	local vrchTlapky = 0
	for _, dil in model:GetChildren() do
		if dil:IsA("BasePart") and dil.Name == "Paw" then
			vrchTlapky = math.max(vrchTlapky, koren:ToObjectSpace(dil.CFrame).Y + dil.Size.Y / 2)
		end
	end
	local vrchNohy = 0
	local usmev: Kostka? = nil
	local oci: { Kostka } = {}
	local spodekTela, spodekHlavy = math.huge, 4 * s
	local spodekPredku = math.huge -- hlava, zobak a klepeta: co prekazi, kdyz si lehne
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
		local kycel = dil:GetAttribute("Kloub")
		if j == "Paw" or j == "Toe" then
			table.insert(f.nohy, { dil = dil, zaklad = misto, pant = if typeof(kycel) == "Vector3" then CFrame.new(kycel * mera) else CFrame.new(misto.X, 0.92 * vrchTlapky, if misto.Z < 0 then kycle else zadniKycle), predni = misto.Z < 0, prava = misto.X > 0, velikost = dil.Size, stisk = 1 })
			continue
		elseif j == "Noha" then
			f.dvounohy = true
			vrchNohy = math.max(vrchNohy, misto.Y + dil.Size.Y / 2)
			table.insert(f.nohy, { dil = dil, zaklad = misto, pant = CFrame.identity, predni = false, prava = misto.X > 0, velikost = dil.Size, stisk = 1 })
			continue
		end
		if j == "Wing" and model:GetAttribute("Faze") == 4 and misto.Y + (if hladky then dil.Size.Y / 2 else 0) > koren:ToObjectSpace(hlava.CFrame).Y then
			f.mavnuti = -0.6
		end
		if j == "Body" then
			spodekTela = math.min(spodekTela, misto.Y - dil.Size.Y / 2)
		elseif j == "Head" then
			spodekHlavy = misto.Y - dil.Size.Y / 2
		end
		local k: Kostka = { dil = dil, zaklad = misto, velikost = dil.Size, skupina = skupinaDilu(j, misto) }
		table.insert(f.dily, k)
		if hladky and j ~= "Eye" and j ~= "Shine" and j ~= "Lid" and j ~= "Smile" then
			local rohy = f.opora[k.skupina] or {}
			f.opora[k.skupina] = rohy
			local v = dil.Size / 2
			for _, x in { -v.X, v.X } do
				for _, z in { -v.Z, v.Z } do
					table.insert(rohy, misto * Vector3.new(x, -v.Y, z))
				end
			end
			if k.skupina ~= "telo" and k.skupina ~= "ocas" then
				spodekPredku = math.min(spodekPredku, misto.Y - v.Y)
			end
		end
		if j == "Smile" and math.abs(misto.X) < 0.2 * s then
			usmev = k
		elseif j == "Eye" then
			table.insert(oci, k)
		elseif j == "Beak" and (not f.zobak or misto.Y < (f.zobak :: Kostka).zaklad.Y) then
			f.zobak = k
		end
	end
	if f.dvounohy then
		for _, n in f.nohy do
			local kycel = n.dil:GetAttribute("Kloub")
			n.pant = if typeof(kycel) == "Vector3" then CFrame.new(kycel * mera) else CFrame.new(n.zaklad.X, 0.92 * vrchNohy, 0)
		end
		f.kmit = math.clamp(3.4 * s / vrchNohy, 0.45, 1)
	end
	if spodekTela == math.huge then
		spodekTela = 1.6 * s
	end
	local volno, podHlavou = math.max(0, spodekTela / s - 0.1), math.max(0, spodekHlavy / s)
	if hladky then
		volno = math.min(volno, math.max(0, spodekPredku / s) + 2.2) -- hlavu povysi jen kousek, jinak by se utrhla od krku
	end
	f.lehnuti = volno
	-- Dospeli a Max stoji na dlouhych nohach: pri lehu klesnou stehna s telem a tlapky zustanou na zemi (sfinga).
	-- Krab (lava) ma nohy rozkrocene, ty zustanou.
	if not f.dvounohy and vrchTlapky > DLOUHE_NOHY * s and model:GetAttribute("Druh") ~= "lava" then
		f.skrceni = math.clamp(1 - volno * s / vrchTlapky, 0.35, 1)
	end
	f.kles = math.clamp(podHlavou - volno - 0.5, 0, 1.7)
	f.sedani = math.deg(math.asin(math.clamp(volno / (7.4 * delkaTrupu), 0, 0.24))) + 7
	f.predklon = math.deg(math.asin(math.clamp(math.min(volno / 7.2, podHlavou / 9.8) / delkaTrupu, 0, 0.24)))
	if hladky then
		f.usmev = if usmev then usmev.dil else nil
		return f -- pusu i vicka uz ma v modelu
	end
	local barvaOka = if oci[1] then oci[1].dil.Color else Color3.new(0.13, 0.1, 0.2)
	if usmev then
		-- Uzky usmev je na cumaku (tam je pusa mensi), siroky primo na hlave
		local cumak = usmev.velikost.X < 0.6 * s
		local w, h = if cumak then 1.5 * s else 2.1 * s, if cumak then 1.05 * s else 1.5 * s
		if cumak then
			-- Pusa se vejde do sirky spicky cumaku (Bloomtail a Dunerake ho maji uzky)
			local vpredu = math.huge
			local sirka = w
			for _, k in f.dily do
				local j = k.dil.Name
				if (j == "Muzzle" or j == "Snout") and math.abs(k.zaklad.X) < 0.2 * s and k.velikost.X > 0.7 * s and k.zaklad.Z - k.velikost.Z / 2 < vpredu then
					vpredu, sirka = k.zaklad.Z - k.velikost.Z / 2, k.velikost.X
				end
			end
			local mensi = math.min(1, 0.9 * sirka / w)
			w, h = w * mensi, h * mensi
		end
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
	if p.chod then
		koren *= p.chod.Rotation + p.chod.Position * s * m
	end
	local h = p.hlava or Vector3.zero
	local kridla, ocas = math.rad(p.kridla or 0) * f.mavnuti, math.rad(p.ocas or 0)
	local sed, lezi = p.sed or 0, p.lezi or 0
	if f.dvounohy and sed > 0 then
		sed, lezi = 0, math.max(lezi, 0.6 * sed) -- ptak si nesedne na zadek, prikrci se na nohou
	end
	-- Vzepreni: telo se otaci kolem zadnich nohou, ty zustanou na zemi. Zaporne = predklon az k zemi.
	local sklon = math.max(p.telo or 0, -f.predklon)
	local vzepreni = otoc(f.kyvadlo, CFrame.Angles(math.rad(sklon), 0, 0))
	local telo = vzepreni
	if sed ~= 0 or lezi ~= 0 or p.zdvih then
		-- Pri sedu jde zadek k zemi a predek jeste kousek nahoru
		telo = CFrame.new(0, ((p.zdvih or 0) - lezi * f.lehnuti + 0.9 * sed) * s, 0) * vzepreni
			* otoc(f.predek, CFrame.Angles(math.rad(f.sedani * sed), 0, 0))
	end
	telo = CFrame.new(0, podZemi(f.opora.telo, telo), 0) * telo
	-- Predni tlapky jdou s telem jen pri vzepreni, jinak zustanou na zemi a vysunou se dopredu
	local predni = if sklon >= 0 then vzepreni else CFrame.identity
	local vysunuti = 1.3 * lezi + (if sklon < 0 then -sklon / 9 else 0)
	if vysunuti > 0 then
		predni *= CFrame.new(0, 0, -vysunuti * s)
	end
	local beh = p.krok
	local silaKroku = (p.krokSila or 1) * f.kmit
	local skoky = p.beh or (if p.klus then 0 else 1)
	-- Dvounozec nema predni tlapky: mava kridlem
	local mavaP, mavaL = 0, 0
	if f.dvounohy then
		mavaP, mavaL = 0.7 * f.mavnuti * (p.tlapkaP or 0), 0.7 * f.mavnuti * (p.tlapkaL or 0)
	end
	local postoj: { [string]: CFrame } = {
		telo = telo,
		hlava = telo * CFrame.new(0, -lezi * f.kles * s, 0)
			* otoc(f.krk, CFrame.Angles(math.rad(h.X - 0.6 * f.sedani * sed), math.rad(h.Y), math.rad(h.Z))),
		ocas = telo * otoc(f.kloubOcasu, CFrame.Angles(0, ocas, 0)),
		prave = telo * otoc(f.kloubPravy, CFrame.Angles(0, 0, kridla + mavaP)),
		leve = telo * otoc(f.kloubLevy, CFrame.Angles(0, 0, -kridla - mavaL)),
	}
	if f.hladky then
		for _, skupina in { "hlava", "prave", "leve" } do
			postoj[skupina] = CFrame.new(0, podZemi(f.opora[skupina], postoj[skupina]), 0) * postoj[skupina]
		end
		-- Ocas se o zem opre a zvedne kolem korene, zbytek (kratky ocas) se posune
		local zvednuti = 0
		for _ = 1, 3 do
			local hloubka, rameno = podZemi(f.opora.ocas, postoj.ocas, telo * f.kloubOcasu.Position)
			if hloubka < 0.05 * s or rameno < 0.1 * s then break end
			zvednuti = math.min(zvednuti + math.asin(math.min(hloubka / rameno, 0.9)), 1.2)
			postoj.ocas = telo * otoc(f.kloubOcasu, CFrame.Angles(-zvednuti, 0, 0) * CFrame.Angles(0, ocas, 0))
		end
		postoj.ocas = CFrame.new(0, podZemi(f.opora.ocas, postoj.ocas), 0) * postoj.ocas
	end
	local function polozit(dil: BasePart, zaklad: CFrame)
		dil.CFrame = koren * (if m == 1 then zaklad else zaklad.Rotation + zaklad.Position * m)
	end
	local oci = p.oci or ""
	local zmena = oci ~= f.oci
	f.oci = oci
	if zmena and f.hladky then vicka(f.dily, oci ~= "") end
	for _, k in f.dily do
		local dil = k.dil
		if zmena and not f.hladky then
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
	local jazyk = p.jazyk
	for _, k in f.usta do
		local v = k.velikost
		if jazyk and jazyk.Y > 0.05 and k.dil.Name == "Tongue" then
			-- Vyplazeny jazyk: pred pusou, jezdi ze strany na stranu
			k.dil.Transparency = 0
			k.dil.Size = Vector3.new(v.X, math.max(v.Y * jazyk.Y * 1.3, 0.02), v.Z) * m
			polozit(k.dil, postoj.hlava * k.zaklad * CFrame.new(jazyk.X * 0.55 * s, 0.35 * s, -0.22 * s) * CFrame.Angles(0, 0, jazyk.X * 0.5))
			continue
		end
		k.dil.Transparency = if pusa > 0.05 then 0 else 1
		k.dil.Size = Vector3.new(v.X, math.max(v.Y * pusa, 0.02), v.Z) * m
		polozit(k.dil, postoj.hlava * k.zaklad * CFrame.new(0, v.Y * (1 - pusa) * 0.5, 0))
	end
	local usmev = f.usmev
	if usmev then
		usmev.Transparency = if pusa > 0.05 then 1 else 0
	end
	local zobak = f.zobak
	if zobak then
		polozit(zobak.dil, postoj.hlava * CFrame.new(0, -0.55 * s * pusa, 0) * zobak.zaklad)
	end
	for _, n in f.nohy do
		local zdvih = if n.predni then (if n.prava then p.tlapkaP else p.tlapkaL) or 0 else 0
		local uhel = zdvih * 1.25
		local nad = zdvih * 0.7
		if beh then
			-- Dvounozec strida nohy i v behu, jinak by skakal snozmo
			local klusem = if n.predni == n.prava then 0 else math.pi
			local cvalem = if f.dvounohy then klusem else (if n.predni then 0 else 2.4) + (if n.prava then 0.5 else 0)
			local fazeNohy = beh + klusem + (cvalem - klusem) * skoky
			local vykyv, vpred = math.sin(fazeNohy), math.max(0, math.cos(fazeNohy))
			uhel += VYKYV * silaKroku * vykyv
			-- Pri kroku dopredu se tlapka zvedne; vykyvnuta nesmi zajet do zeme
			nad += silaKroku * (0.7 * vpred * vpred + 0.75 * vykyv * vykyv)
		end
		local noha = otoc(n.pant, CFrame.Angles(uhel, 0, 0)) + Vector3.new(0, nad * s, 0)
		local kde = if n.predni then predni elseif sed > 0 then CFrame.new((if n.prava then 0.9 else -0.9) * sed * s, 0, -1.1 * sed * s) else CFrame.identity
		local stisk = 1 + (f.skrceni - 1) * math.clamp(lezi, 0, 1)
		if stisk ~= n.stisk then
			n.stisk = stisk
			n.dil.Size = n.velikost * Vector3.new(1, stisk, 1) * m
		end
		local misto = kde * noha * (n.zaklad - Vector3.new(0, n.zaklad.Y * (1 - stisk), 0))
		if f.hladky then
			-- Vykyvnuta tlapka jde patou po zemi, ne pod ni
			local v = n.velikost * Vector3.new(1, stisk, 1) / 2
			local dno = misto.Y - math.abs(misto.RightVector.Y) * v.X - math.abs(misto.UpVector.Y) * v.Y - math.abs(misto.LookVector.Y) * v.Z
			misto += Vector3.new(0, math.max(0, -dno), 0)
		end
		polozit(n.dil, misto)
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
	elseif druh == "zvyka" then
		local kous = math.sin(t * 21)
		return { hlava = Vector3.new(-8 + 5 * kous, 0, 4 * math.sin(t * 9)), oci = "stesti", pusa = 0.12 + 0.55 * math.max(0, kous), ocas = 22 * math.sin(t * 12), zdvih = 0.12 * kous }
	elseif druh == "ceka" then
		-- Vyhlizi jidlo: hlava nahoru, pusa dokoran, ocas lita
		return { hlava = Vector3.new(15, 0, 5 * math.sin(t * 5)), pusa = 0.55 + 0.15 * math.sin(t * 9), kridla = 12 + 12 * math.sin(t * 13), ocas = 30 * math.sin(t * 15), zdvih = 0.35 * math.abs(math.sin(t * 8)) }
	elseif druh == "ji" then
		-- Z misky na zemi: tri sousta s hlavou dole, pak ji zvedne a prezvykuje
		local c = t % 2.4
		local dole = math.clamp(math.min(c / 0.25, (1.75 - c) / 0.25), 0, 1)
		local kous = math.sin(t * 17)
		return { telo = -13 * dole, hlava = Vector3.new(-20 * dole + 5 * kous, 0, (1 - dole) * 7 * math.sin(t * 5)), oci = if dole < 0.5 then "stesti" else nil,
			pusa = 0.15 + 0.5 * math.max(0, kous), ocas = 24 * math.sin(t * 13), kridla = 5 + 5 * math.sin(t * 6) }
	elseif druh == "mazli" then
		-- Hlazeni: opre se hlavou o ruku, zavre oci, slape tlapkami a vrti se blahem
		local n = math.clamp(t / 0.3, 0, 1)
		return { hlava = Vector3.new(8 * n + 3 * math.sin(t * 4), 6 * math.sin(t * 2.6), (15 + 6 * math.sin(t * 5)) * n), oci = if t % 2.6 < 1.5 then "mrk" else "stesti",
			pusa = 0.22 + 0.1 * math.sin(t * 5), kridla = -6 + 6 * math.sin(t * 9), ocas = 32 * math.sin(t * 12), zdvih = 0.16 * math.sin(t * 12),
			tlapkaL = 0.4 * math.max(0, math.sin(t * 6)), tlapkaP = 0.4 * math.max(0, -math.sin(t * 6)) }
	elseif druh == "oblizne" then
		local ven = math.sin(math.clamp(t / 1, 0, 1) * math.pi)
		return { hlava = Vector3.new(5, 0, 6 * math.sin(t * 5)), oci = "stesti", pusa = 0.3 * ven, jazyk = Vector2.new(math.sin(t * 11), ven), ocas = 18 * math.sin(t * 9) }
	elseif druh == "spi" then
		local dech = math.sin(t * 1.7)
		return { lezi = 1, hlava = Vector3.new(-3 + 2 * dech, 0, 5), oci = "mrk", pusa = 0.1 + 0.1 * dech, zdvih = 0.16 * dech, kridla = -4 + 2 * dech, ocas = 12 }
	elseif druh == "sedi" then
		return { sed = 1, hlava = Vector3.new(2 * math.sin(t * 2), 16 * math.sin(t * 0.8), 6 * math.sin(t * 1.3)), kridla = 3 * math.sin(t * 2), ocas = 20 * math.sin(t * 2.4), oci = if t % 3.1 > 2.94 then "mrk" else nil }
	elseif druh == "protahne" then
		local v = math.sin(math.clamp(t / 1.6, 0, 1) * math.pi) ^ 0.7
		return { telo = -14 * v, hlava = Vector3.new(18 * v, 0, 0), pusa = 0.9 * v, oci = if v > 0.4 then "mrk" else nil, kridla = 28 * v, ocas = 14 * v * math.sin(t * 6) }
	elseif druh == "ziva" then
		local v = math.sin(math.clamp(t / 1.3, 0, 1) * math.pi) ^ 0.8
		return { sed = 1, hlava = Vector3.new(16 * v, 0, 5 * v), pusa = v, oci = if v > 0.35 then "mrk" else nil }
	elseif druh == "otrepe" then
		local v = math.sin(math.clamp(t / 0.75, 0, 1) * math.pi) ^ 0.5
		return { hlava = Vector3.new(0, 24 * v * math.sin(t * 36), 12 * v * math.sin(t * 36 + 1)), oci = "mrk", kridla = 22 * v * math.abs(math.sin(t * 28)), ocas = 26 * v * math.sin(t * 32), zdvih = 0.2 * v }
	elseif druh == "zvedavy" then
		return { hlava = Vector3.new(5, 0, 17 * math.clamp(math.sin(t * 2.6) * 2.5, -1, 1)), tlapkaP = 0.35, ocas = 10 * math.sin(t * 5), oci = if t % 1.9 > 1.76 then "mrk" else nil }
	elseif druh == "hraje" then
		-- Vyzva ke hre: predek k zemi, ocas nahore a vrti se
		return { telo = -14, hlava = Vector3.new(15, 0, 7 * math.sin(t * 6)), pusa = 0.65, kridla = 14 + 8 * math.sin(t * 12), ocas = 34 * math.sin(t * 17), zdvih = 0.25 * math.abs(math.sin(t * 7)) }
	elseif druh == "leti" then
		return { hlava = Vector3.new(9, 0, 5 * math.sin(t * 9)), oci = "stesti", pusa = 0.8, kridla = 16 + 40 * math.sin(t * 27), tlapkaL = 0.9, tlapkaP = 0.8, telo = 8, ocas = 20 * math.sin(t * 14) }
	elseif druh == "premena" then
		local v = math.clamp(t / 0.4, 0, 1)
		return { hlava = Vector3.new(18 * v, 0, 4 * math.sin(t * 30) * v), oci = "mrk", kridla = 40 * v + 6 * math.sin(t * 32), tlapkaL = 0.5 * v, tlapkaP = 0.5 * v, telo = 8 * v, ocas = 10 * math.sin(t * 30) }
	end
	-- klid: dycha, rozhlizi se a mrka
	return {
		hlava = Vector3.new(2 * math.sin(t * 2.1), 9 * math.sin(t * 0.7), 5 * math.sin(t * 1.1)),
		kridla = 4 * math.sin(t * 2.1), ocas = 13 * math.sin(t * 2.6), oci = if t % 3.4 > 3.24 then "mrk" else nil,
	}
end

-- Prechod mezi dvema pozami, u = 0 az 1
local CISLA = { "kridla", "ocas", "telo", "tlapkaL", "tlapkaP", "pusa", "sed", "lezi", "zdvih" }
function Pohyb.mezi(a: Poza, b: Poza, u: number): Poza
	local x, y = a :: any, b :: any
	local c: any = {}
	for _, jmeno in CISLA do
		local od, kam = x[jmeno] or 0, y[jmeno] or 0
		c[jmeno] = od + (kam - od) * u
	end
	c.hlava = (a.hlava or Vector3.zero):Lerp(b.hlava or Vector3.zero, u)
	if a.jazyk or b.jazyk then
		c.jazyk = (a.jazyk or Vector2.zero):Lerp(b.jazyk or Vector2.zero, u)
	end
	if u < 0.5 then c.oci = a.oci else c.oci = b.oci end
	if a.krok or b.krok then
		local silaA, silaB = if a.krok then a.krokSila or 1 else 0, if b.krok then b.krokSila or 1 else 0
		c.krok = b.krok or a.krok
		c.klus = if b.krok then b.klus else a.klus
		c.krokSila = silaA + (silaB - silaA) * u
	end
	return c :: Poza
end

---------------------------------------------------------------------------------------------------
-- Vyrazy mazlicku ve svete (vybehy, partak). Kdo vi, co se deje (Krmeni, Lihnuti, Pozdrav...), rekne
-- naladit(tvor, nalada, na jak dlouho, za jak dlouho); kdo mazlicka vodi, kresli ho pres zij().

type Naladeni = { druh: string, od: number, konec: number }
local naladene: { [Model]: { Naladeni } } = setmetatable({}, { __mode = "k" }) :: any

function Pohyb.naladit(tvor: Model, druh: string, doba: number, za: number?)
	local od = os.clock() + (za or 0)
	local seznam = naladene[tvor]
	if not seznam then
		seznam = {}
		naladene[tvor] = seznam
	end
	table.insert(seznam, { druh = druh, od = od, konec = od + doba })
end

function Pohyb.zrusitNalady(tvor: Model)
	naladene[tvor] = nil
end

-- Server model vymenil: rozdelane nalady pokracuji na novem
function Pohyb.prenest(stary: Model, novy: Model)
	naladene[novy] = naladene[stary]
end

local function naladeni(tvor: Model, cas: number): Naladeni?
	local seznam = naladene[tvor]
	if not seznam then
		return nil
	end
	local plati: Naladeni? = nil
	for i = #seznam, 1, -1 do
		local n = seznam[i]
		if cas >= n.konec then
			table.remove(seznam, i)
		elseif not plati and cas >= n.od then
			plati = n
		end
	end
	if #seznam == 0 then
		naladene[tvor] = nil
	end
	return plati
end

-- Zakladni postoj bez puvodnich pohybu: figurka vraci oci, pusu i tlapky na misto
function Pohyb.vychozi(k: Kostra)
	if k.vyraz then
		k.vyraz = false
		k.daleko = false
		k.dalsi = 0
		Pohyb.poza(k.figurka :: Figurka, k.model:GetPivot(), {})
	end
end

local function pripravFigurku(k: Kostra): boolean
	if k.figurka then
		return true
	elseif k.bezFigurky then
		return false
	end
	-- Figurka si bere zakladni postoj, drobne pohyby z kresli() proto nejdriv vratime
	local koren = k.model:GetPivot()
	for _, cast in k.dily do
		if not cast.dil.Parent then
			k.bezFigurky = true
			return false
		end
		cast.dil.Size = cast.velikost
		cast.dil.CFrame = koren * cast.zaklad
	end
	k.figurka = Pohyb.figurka(k.model)
	k.bezFigurky = k.figurka == nil
	return not k.bezFigurky
end

-- Dychani a rozhlizeni, kdyz se nic nedeje
local function zijici(k: Kostra, cas: number): Poza
	local t = cas * k.rytmus + k.faze
	local dech, naklon = math.sin(t), math.sin(t * 0.53)
	return {
		hlava = Vector3.new(2.4 * dech, 8 * naklon, 4 * naklon),
		kridla = 4.5 * dech,
		ocas = 15 * math.sin(t + 0.45),
		zdvih = 0.13 * dech,
	}
end

-- Jako kresli(), jen s vyrazem. nalada nil = bezny zivot, kam = bod ve svete, za kterym otaci hlavu,
-- beh = 0 kraci, 1 bezi. Zdalky, pri rustu a u schovaneho mazlicka zustava kresli().
function Pohyb.zij(k: Kostra, cas: number, fazeKroku: number, jde: boolean, vzdalenost: number, nalada: string?, kam: Vector3?, beh: number?)
	if k.hlava.LocalTransparencyModifier > 0.5 then
		return -- schovany (scena lihnuti)
	end
	if vzdalenost > k.dohled or k.roste or k.tvor:GetAttribute("Roste") ~= nil or not pripravFigurku(k) then
		Pohyb.vychozi(k)
		Pohyb.kresli(k, cas, fazeKroku, jde, vzdalenost)
		return
	end
	if cas < k.dalsi then
		return
	end
	k.dalsi = cas + perioda(vzdalenost)
	if not k.vyraz then
		k.vyraz = true
		k.zavrene = false
		if k.hladky then vicka(k.dily, false) end
		for _, cast in k.dily do
			if cast.dil.Name == "Eye" then
				cast.dil.Size = cast.velikost
			elseif cast.dil.Name == "Iris" or cast.dil.Name == "Shine" then
				cast.dil.LocalTransparencyModifier = 0
			end
		end
	end
	local dt = rozejit(k, cas, jde)

	local n = naladeni(k.tvor, cas)
	local druh = if n then n.druh else nalada or "zije"
	local od = if n then n.od elseif druh == k.nalada then k.naladaOd else cas
	if druh ~= k.nalada or od ~= k.naladaOd then
		k.minula, k.minulaOd = k.nalada, k.naladaOd
		k.nalada, k.naladaOd = druh, od
		k.zmena = if k.minula == "" then 0 else cas
	end
	local function poza(jaka: string, zacala: number): Poza
		return if jaka == "zije" then zijici(k, cas) else Pohyb.nalada(jaka, cas - zacala)
	end
	local p = poza(druh, k.naladaOd)
	local u = (cas - k.zmena) / 0.22
	if u < 1 then
		p = Pohyb.mezi(poza(k.minula, k.minulaOd), p, u * u * (3 - 2 * u))
	end

	if cas > k.mrknout + 0.14 then
		k.mrknout = cas + nahoda:NextNumber(2.4, 5.7)
	end
	if p.oci == nil and cas >= k.mrknout then
		p.oci = "mrk"
	end
	if k.vPohybu > 0.03 and not p.krok then
		p.krok = fazeKroku
		p.krokSila = k.vPohybu
		local b, sila = beh or 0, k.vPohybu
		p.beh = b
		-- Hladka vlna bez ostreho odrazu. Chuze telo jen pohupuje, v behu se mazlicek od zeme odlepi cely:
		-- ctyrnozec jednou za krok a kolebe se odpredu dozadu, dvounozec pri kazde noze a naklani se do stran.
		local vlna = math.sin(fazeKroku) ^ 2
		p.zdvih = (p.zdvih or 0) + 0.3 * (1 - b) * sila * vlna
		if (k.figurka :: Figurka).dvounohy then
			p.chod = CFrame.new(0, 0.7 * b * sila * vlna, 0) * CFrame.Angles(-0.1 * b * sila, 0, 0.05 * sila * math.sin(fazeKroku))
		else
			p.chod = CFrame.new(0, b * sila * (0.5 - 0.5 * math.cos(fazeKroku)), 0) * CFrame.Angles(0.07 * b * sila * math.sin(fazeKroku), 0, 0)
		end
	end

	-- Hlava za zajimavosti; co je za zady, toho si nevsima
	local cilX, cilY = 0, 0
	local koren = k.model:GetPivot()
	if kam and druh ~= "spi" and druh ~= "otrepe" and druh ~= "ji" and druh ~= "mazli" then
		local m = koren:PointToObjectSpace(kam)
		local uhel = math.deg(math.atan2(-m.X, -m.Z))
		if math.abs(uhel) < 115 then
			cilY = math.clamp(uhel, -48, 48)
			cilX = math.clamp(math.deg(math.atan2(m.Y - 6 * k.krok, math.max(1, math.sqrt(m.X * m.X + m.Z * m.Z)))), -14, 24)
		end
	end
	local otocit = 1 - math.exp(-7 * dt)
	k.pohledX += (cilX - k.pohledX) * otocit
	k.pohledY += (cilY - k.pohledY) * otocit
	if math.abs(k.pohledX) + math.abs(k.pohledY) > 0.2 then
		local h = p.hlava or Vector3.zero
		p.hlava = Vector3.new(h.X + k.pohledX, math.clamp(h.Y + k.pohledY, -52, 52), h.Z)
	end
	Pohyb.poza(k.figurka :: Figurka, koren, p)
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
