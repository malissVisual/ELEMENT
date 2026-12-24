--!strict
-- 3D jeviste okna krmeni (client/OknoKrmeni, zadani autora 24. 12.: "hazet mu jidlo v UI, at vidim, jak ho ji,
-- a at to s nim na obrazovce trochu interaguje"). Vzadu stoji mazlicek na kostkovem pudiku sveho zivlu, vpredu
-- bedna s plodinami z hracovy farmy.
--   hod         sousto leti obloukem k puse, mazlicek ho sleduje, vyskoci a chytne
--   vedle       sousto se odrazi od zeme, mazlicek si pro nej dobehne a sni ho
--   z ruky      hrac mu sousto prinese az k puse
--   hlazeni     klepnuti nebo podrzeni na mazlickovi
--   predzvest   posledni hod pred promenou: jeviste ztmavne, sousto leti pomaleji a sviti, kostky se zvedaji
--   promena     hraje ji client/Evoluce, jeviste k ni prida tmu, kameru a schova bednu pod podlahu
-- Kazde sousto skonci bud v puse (sluzby.snedl), nebo se vrati do bedny. Nic neposila serveru a o jidle
-- nerozhoduje, to dela okno. Scena se sama nehybe: okno vola krok(dt), jen kdyz je otevrene.
-- Kamera stoji na strane -Z a diva se k +Z, takze kladne X je na obrazovce VLEVO (viz Scenka).
-- Poloha na jevisti se s oknem vymenuje v podilech ramecku: x a y od 0 (vlevo nahore) do 1.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Plodiny = require(ReplicatedStorage.Shared.Plodiny)
local StudsPets = require(ReplicatedStorage.Shared.StudsPets)
local Evoluce = require(script.Parent.Evoluce)
local EvoluceKostky = require(script.Parent.EvoluceKostky)
local Kvalita = require(script.Parent.Kvalita)
local Pohyb = require(script.Parent.PohybMazlicka)
local Scenka = require(script.Parent.Scenka)
local Styl = require(script.Parent.Styl)
local Zvuky = require(script.Parent.Controllers.Zvuky)

local KrmeniScena = {}

local rgb = Color3.fromRGB
local POLE = 33 -- zorne pole
local OKO = Vector3.new(0, 7, -15.5)
local KAMERA = CFrame.lookAt(OKO, Vector3.new(0, 1.6, -1.8))
-- Podoba Max je dvakrat vyssi nez dospely: kamera stoji dal a hledi vys, at okno skoro vyplni
local KAMERA_MAX = CFrame.lookAt(Vector3.new(0, 7.2, -22), Vector3.new(0, 4.2, 0))
local function zaberFaze(faze: number): CFrame
	return if faze >= 4 then KAMERA_MAX else KAMERA
end
local TANGENS = math.tan(math.rad(POLE / 2))
-- Junior je na jevisti vzdy stejny, mlade a dospely podle skutecneho pomeru modelu. Meze: mlade musi jit pohladit,
-- dospely se musi vejit pod horni okraj a pritom byt zretelne vetsi.
local JUNIOR = 3.5
local MEZE = { { 1.8, 2.6 }, { JUNIOR, JUNIOR }, { 4.9, 5.2 }, { 8.4, 9 } }
local BEDNA = Vector3.new(-2.5, 0, -5.2) -- vpravo v obraze, at bedna nezakryva mazlicka
local VRCH_BEDNY = BEDNA + Vector3.new(0, 1.7, 0)
local TIHA = 30
local MEZ_X, MEZ_PRED, MEZ_ZA = 5.6, -2.6, 2.6 -- kam smi sousto dopadnout
local CHYTI = 1.15 -- tak blizko u pusy letici sousto chytne
local BEH = 9 -- studu za sekundu
local SKOK = 0.42
local NA_HROMADE = 9
local DROBKU = 40
local PREDZVEST = 0.6 -- jak moc jeviste ztmavne pri poslednim hodu pred promenou
local PONOR = 4.5 -- jak hluboko se pri promene schova bedna
local OSLAVA = 1.35 -- povyseni bez promeny (s)

type Kus = {
	model: Model,
	barva: Color3,
	stav: string, -- "leti" k puse | "volny" podle fyziky | "lezi" | "ruka" | "zpet" do bedny
	p: Vector3,
	v: Vector3,
	od: number,
	start: Vector3,
	trva: number,
	oblouk: number,
	odrazu: number,
	skocil: boolean, -- mazlicek uz po nem vyskocil
	jiOd: number?,
	slavny: boolean, -- posledni sousto pred promenou
}
type Drobek = { dil: Part, p: Vector3, v: Vector3, od: number, trva: number, velikost: number }
type Jiskra = { dil: Part, a: number, b: number }
type Nalada = { druh: string, trva: number, od: number? }

export type Sluzby = {
	snedl: (barva: Color3, x: number, y: number) -> (),
	srdce: (x: number, y: number) -> (), -- hlazeny mazlicek ma radost
}
export type Scena = {
	tvor: (druh: Druhy.Druh, faze: number) -> (),
	zasoba: (kusu: number, plodiny: { Plodiny.Plodina }, trofej: boolean) -> (),
	hodit: () -> (), -- presny hod z bedny
	hoditNa: (x: number, y: number) -> (), -- na misto, kam hrac klepl
	vzit: (x: number, y: number) -> (),
	tahnout: (x: number, y: number) -> (),
	drzi: () -> boolean,
	pustit: (vx: number, vy: number, klepnuti: boolean) -> (), -- rychlost v podilech vysky za sekundu, vy kladne = nahoru
	letiKusu: () -> number, -- kolik soust uz opustilo bednu a jeste neni v puse
	naBedne: (x: number, y: number) -> boolean,
	naTvorovi: (x: number, y: number) -> boolean,
	hladit: (ano: boolean) -> (),
	divatSe: (x: number?, y: number?) -> (), -- kde je prst nebo mys
	povysil: () -> (),
	predzvest: (ano: boolean) -> (), -- hozeny hod ho promeni
	promena: (druh: Druhy.Druh, pred: number, level: number, vybuch: () -> (), dopad: () -> (), konec: () -> ()) -> boolean,
	preskocit: () -> (), -- promenu; poprve k nove podobe, podruhe na konec
	pomer: (druh: Druhy.Druh, fazePred: number, faze: number) -> number, -- vyska modelu predtim / potom
	krok: (dt: number) -> (),
	uklidit: () -> (), -- okno se zavrelo: rozletena sousta zmizi (server o nich nevi, jidlo hraci zustalo)
}

local function dil(rodic: Instance, jmeno: string, misto: CFrame, velikost: Vector3, barva: Color3): Part
	local p = Instance.new("Part")
	p.Name = jmeno
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = velikost
	p.Color = barva
	p.CFrame = misto
	p.Parent = rodic
	return p
end

---------------------------------------------------------------------------------------------------
-- Kulisy: pudik v barve zivlu a par kostek za nim. { x, spodek, z, sirka, vyska, hloubka, barva }
---------------------------------------------------------------------------------------------------

type Kostka = { any }
type Vzhled = { zem: Color3, okraj: Color3, kulisy: { Kostka } }
local OHEN, ZAR, KAMEN = rgb(240, 96, 48), rgb(255, 190, 70), rgb(84, 66, 70)
local VODA, KORAL, PISEK = rgb(88, 176, 236), rgb(240, 112, 128), rgb(236, 212, 158)
local LIST, KMEN, KVET = rgb(88, 168, 78), rgb(128, 88, 58), rgb(244, 132, 170)
local MRAK, NEBE = rgb(244, 249, 255), rgb(150, 200, 232)
local VZHLED: { [string]: Vzhled } = {
	Ohen = { zem = rgb(134, 84, 70), okraj = rgb(86, 58, 60), kulisy = {
		{ -7, 0, 3, 2.6, 2.4, 2, KAMEN }, { -6.6, 2.4, 3, 1.4, 1.2, 1.2, OHEN }, { -6.6, 3.6, 3, 0.7, 0.8, 0.7, ZAR },
		{ -4.7, 0, 3.8, 1.4, 1.1, 1.2, KAMEN }, { 6.8, 0, 3.2, 2.2, 1.4, 2, KAMEN }, { 7.2, 1.4, 3.2, 1.2, 1.4, 1.2, KAMEN },
		{ 7.2, 2.8, 3.2, 0.8, 1, 0.8, OHEN }, { 5, 0, 3.6, 0.8, 0.9, 0.8, OHEN }, { 5, 0.9, 3.6, 0.4, 0.5, 0.4, ZAR },
	} },
	Voda = { zem = PISEK, okraj = rgb(70, 134, 200), kulisy = {
		{ -6.6, 0, 3, 3.4, 0.3, 2.6, VODA }, { -7.2, 0.3, 3.4, 0.6, 2.4, 0.6, KORAL }, { -6.4, 1.2, 3.4, 1.2, 0.5, 0.5, KORAL },
		{ -5.8, 1.7, 3.4, 0.5, 1, 0.5, KORAL }, { 6.6, 0, 3.2, 1.8, 1.6, 1.8, rgb(120, 150, 176) }, { 7.4, 0, 2, 1, 0.8, 1, rgb(142, 170, 194) },
		{ 5.2, 0, 3.8, 0.5, 2.2, 0.5, LIST }, { 4.7, 1, 3.8, 0.5, 1.8, 0.5, LIST }, { 6.6, 1.6, 3.2, 1, 0.3, 1, KORAL },
	} },
	Zeme = { zem = rgb(124, 176, 88), okraj = rgb(120, 88, 60), kulisy = {
		{ -6.8, 0, 3.2, 0.9, 2.4, 0.9, KMEN }, { -6.8, 2.2, 3.2, 3, 1.6, 2.4, LIST }, { -6.8, 3.8, 3.2, 1.8, 1, 1.6, rgb(112, 190, 92) },
		{ 6.4, 0, 3.4, 2.4, 1.3, 1.8, rgb(150, 146, 138) }, { 7.3, 0, 2.4, 1.2, 0.8, 1.1, rgb(168, 164, 154) }, { 6.2, 1.3, 3.4, 1.2, 0.3, 1.2, LIST },
		{ 4.7, 0, 3.6, 0.3, 0.9, 0.3, LIST }, { 4.7, 0.9, 3.6, 0.8, 0.4, 0.8, KVET }, { -4.8, 0, 3.8, 0.3, 0.7, 0.3, LIST }, { -4.8, 0.7, 3.8, 0.7, 0.4, 0.7, ZAR },
	} },
	Vzduch = { zem = rgb(214, 230, 242), okraj = NEBE, kulisy = {
		{ -6.8, 0.4, 3.2, 3.4, 1.1, 1.8, MRAK }, { -6.4, 1.5, 3.2, 1.8, 0.9, 1.4, MRAK }, { 6.6, 0.8, 3.4, 3, 1, 1.6, MRAK },
		{ 7, 1.8, 3.4, 1.4, 0.8, 1.2, MRAK }, { 4.6, 0, 3.8, 0.3, 2.6, 0.3, rgb(120, 136, 156) }, { 4.6, 2.2, 3.6, 1.7, 0.4, 0.15, NEBE },
		{ 4.6, 1.55, 3.6, 0.4, 1.7, 0.15, KVET },
	} },
}

---------------------------------------------------------------------------------------------------
-- Sousta: male kostkove plodiny, stred v pocatku. { x, y, z, sirka, vyska, hloubka, barva nil = plodiny }
---------------------------------------------------------------------------------------------------

local LISTEK, STOPKA = rgb(96, 178, 84), rgb(76, 132, 64)
local SOUSTA: { [string]: { Kostka } } = {
	bobule = {
		{ 0, 0, 0, 0.64, 0.64, 0.64 }, { 0.36, -0.12, -0.12, 0.46, 0.46, 0.46 }, { -0.34, -0.14, -0.1, 0.42, 0.42, 0.42 },
		{ 0, 0.36, 0, 0.44, 0.12, 0.44, LISTEK }, { 0, 0.5, 0, 0.12, 0.2, 0.12, STOPKA },
	},
	meloun = {
		{ 0, 0, 0, 1, 0.8, 0.8 }, { -0.27, 0, 0, 0.16, 0.84, 0.84, rgb(44, 128, 64) }, { 0.27, 0, 0, 0.16, 0.84, 0.84, rgb(44, 128, 64) },
		{ 0, 0.48, 0, 0.16, 0.2, 0.16, STOPKA },
	},
	dyne = {
		{ 0, 0, 0, 0.98, 0.76, 0.86 }, { 0, 0, -0.02, 0.34, 0.84, 0.92, rgb(255, 176, 72) }, { 0, 0.5, 0, 0.2, 0.26, 0.2, STOPKA },
	},
	kukurice = {
		{ 0, 0.1, 0, 0.46, 1, 0.46 }, { 0, 0.66, 0, 0.26, 0.18, 0.26, rgb(255, 232, 140) }, { -0.22, -0.22, 0, 0.26, 0.62, 0.52, rgb(150, 200, 90) },
		{ 0.22, -0.22, 0, 0.26, 0.62, 0.52, rgb(120, 180, 78) },
	},
	hvezda = {
		{ 0, 0, 0, 1.04, 0.36, 0.42 }, { 0, 0, 0, 0.36, 1.04, 0.42 }, { 0, 0, 0, 0.62, 0.62, 0.5 }, { 0, 0, -0.27, 0.26, 0.26, 0.08, rgb(255, 214, 92) },
	},
}

local function postavitSousto(rodic: Instance?, plodina: Plodiny.Plodina): Model
	local model = Instance.new("Model")
	model.Name = "Bite"
	for _, k in SOUSTA[plodina.id] or SOUSTA.bobule do
		dil(model, "Crop", CFrame.new(k[1], k[2], k[3]), Vector3.new(k[4], k[5], k[6]), k[7] or plodina.barva)
	end
	model.WorldPivot = CFrame.identity
	model.Parent = rodic
	return model
end

-- Kde na hromade sousta lezi: pet dole, tri nad nimi, jedno na vrcholu. Bere se od konce.
local HROMADA: { CFrame } = {}
for i, m in { { -1.1, 1, 0.2 }, { -0.55, 1, -0.35 }, { 0.05, 1, 0.25 }, { 0.6, 1, -0.35 }, { 1.1, 1, 0.2 }, { -0.6, 1.55, 0 }, { 0, 1.6, -0.25 }, { 0.6, 1.55, 0 }, { 0, 2.15, 0 } } do
	HROMADA[i] = CFrame.new(BEDNA + Vector3.new(m[1], m[2], m[3])) * CFrame.Angles(0.2 * math.sin(i * 2), i * 1.3, 0.25 * math.cos(i * 3))
end

local function postavitBednu(rodic: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Crate"
	local prkno, tmave = rgb(196, 146, 92), rgb(150, 104, 64)
	local function kus(x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3)
		dil(model, "Plank", CFrame.new(BEDNA + Vector3.new(x, y, z)), Vector3.new(sx, sy, sz), barva)
	end
	kus(0, 0.15, 0, 3.2, 0.3, 1.8, tmave)
	for i, y in { 0.35, 0.85 } do
		kus(0, y, -0.95, 3.4, 0.42, 0.22, if i == 1 then prkno else prkno:Lerp(Color3.new(1, 1, 1), 0.12))
		kus(0, y, 0.95, 3.4, 0.42, 0.22, tmave)
		kus(-1.65, y, 0, 0.22, 0.42, 1.8, prkno)
		kus(1.65, y, 0, 0.22, 0.42, 1.8, prkno)
	end
	for _, x in { -1.6, 1.6 } do
		kus(x, 0.6, -1, 0.4, 1.3, 0.34, tmave)
	end
	model.Parent = rodic
	return model
end

-- Nejvyssi uroven: misto bedny zlaty pohar
local function postavitTrofej(rodic: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Trophy"
	local zlato, svetle, tmave = rgb(245, 190, 72), rgb(255, 224, 130), rgb(66, 88, 122)
	local function kus(x: number, y: number, z: number, sx: number, sy: number, sz: number, barva: Color3)
		dil(model, "Gold", CFrame.new(BEDNA + Vector3.new(x, y, z)), Vector3.new(sx, sy, sz), barva)
	end
	kus(0, 0.2, 0, 2.2, 0.4, 1.6, tmave)
	kus(0, 0.5, 0, 1.4, 0.25, 1.1, zlato)
	kus(0, 0.8, 0, 0.45, 0.4, 0.45, zlato)
	kus(0, 1.45, 0, 1.5, 0.95, 1.2, zlato)
	kus(0, 2, 0, 1.75, 0.2, 1.4, svetle)
	kus(0, 1.45, -0.63, 0.5, 0.5, 0.1, svetle)
	for _, x in { -1, 1 } do
		kus(x, 1.75, 0, 0.5, 0.2, 0.3, zlato)
		kus(x * 1.18, 1.45, 0, 0.2, 0.6, 0.3, zlato)
		kus(x, 1.2, 0, 0.4, 0.2, 0.3, zlato)
	end
	model.Parent = rodic
	return model
end

-- Vysky fazi zmerene na modelech tak, jak stoji ve vybehu (StudsPets.krok)
local zmereno: { [string]: { number } } = {}
local function zmerit(id: string): { number }
	local hotove = zmereno[id]
	if not hotove then
		local merene: { number } = {}
		for f = 1, #MEZE do
			local model = StudsPets.create(id, CFrame.identity, StudsPets.krok(f, 0), f)
			if model then
				local stred, rozmery = model:GetBoundingBox()
				merene[f] = math.max(0.1, stred.Position.Y + rozmery.Y / 2)
				model:Destroy()
			else
				merene[f] = 1
			end
		end
		zmereno[id] = merene
		return merene
	end
	return hotove
end
local function vyskaFaze(id: string, faze: number): number
	local merene, meze = zmerit(id), MEZE[faze] or MEZE[2]
	return math.clamp(JUNIOR * (merene[faze] or merene[2]) / merene[2], meze[1], meze[2])
end

-- Co mazlicek dela, kdyz se nic nedeje, a jak dlouho
local KLID: { { any } } = { { "klid", 5 }, { "zvedavy", 2.4 }, { "klid", 4 }, { "mava", 1.7 }, { "sedi", 4.5 }, { "hraje", 2 }, { "klid", 5 }, { "protahne", 1.6 }, { "otrepe", 0.75 } }

function KrmeniScena.postavit(rodic: GuiObject, pomer: number, sluzby: Sluzby): Scena
	local pohled, kamera = Scenka.pohled(rodic, POLE)
	local zaber = KAMERA -- odkud se kamera diva na tuhle podobu
	kamera.CFrame = zaber
	pohled.BackgroundColor3 = rgb(12, 16, 28)
	Styl.zaoblit(pohled, 14) -- ztmavene pozadi nesmi pretect pres rohy ramecku
	local svetlo, stiny = pohled.LightColor, pohled.Ambient

	local kulisy: Model? = nil
	local kulisyZivel = ""
	local bedna = postavitBednu(pohled)
	local trofej = postavitTrofej(pohled)
	trofej.Parent = nil
	local bednaDoma, trofejDoma = bedna:GetPivot(), trofej:GetPivot()
	local hromada: { Model } = {}
	local hromadaKlic = ""
	local hromadaVidet = 0
	local hromadaOd = -10
	local nabidka: { Plodiny.Plodina } = { Plodiny.SEZNAM[1] }
	local dalsiPlodina = 0

	local stin = dil(pohled, "Shadow", CFrame.new(0, 0.03, 0), Vector3.new(3, 0.03, 3), rgb(20, 24, 34))
	stin.Transparency = 0.72

	local cas = 0
	local herec: Scenka.Herec? = nil
	local herecKlic = ""
	local vyska = JUNIOR
	local dosah = 1.6 -- jak daleko pred stredem ma mazlicek pusu
	local pos, uhel = Vector3.zero, 0
	local fazeBehu, silaBehu = 0, 0
	local skokOd, skokH = -10, 0.6
	local velkyOd = -10 -- oslava povyseni
	local nalady: { Nalada } = {}
	local ted, tedOd = "klid", 0
	local minula, minulaOd, zmena = "klid", 0, -10
	local klidCislo, klidDo = 1, 4
	local pohledX, pohledY = 0, 0
	local prst: Vector3? = nil
	local hladi = false
	local srdceDalsi = 0
	local rada = 0 -- kolik soust snedl hned po sobe (zvuk stoupa)
	local posledniSousto = -10
	local stopaDalsi = 0 -- jiskry za poslednim soustem pred promenou

	local kusy: { Kus } = {}
	local vRuce: Kus? = nil
	local cilRuky = VRCH_BEDNY
	local promena: Evoluce.NaJevisti? = nil
	local poPromene: (() -> ())? = nil
	local bliziSe = false -- hozeny hod mazlicka promeni, ceka se na server
	local tma, tmaVidet = 0, 0
	local bednaDole, bednaVidet = 0, 0 -- 1 = bedna je pod podlahou, aby kamera videla na promenu
	local oslavaBezi = false

	-- Kostky v barve zivlu: zvedaji se pri predzvesti a krouzi kolem mazlicka pri povyseni. Kruh = razova vlna.
	local function sadaJisker(jmeno: string, plno: number): { Jiskra }
		local seznam: { Jiskra } = {}
		for i = 1, math.max(6, math.floor(plno * Kvalita.podil())) do
			local d = dil(pohled, jmeno, CFrame.identity, Vector3.one * 0.2, Color3.new(1, 1, 1))
			d.Transparency = 1
			seznam[i] = { dil = d, a = math.random(), b = math.random() }
		end
		return seznam
	end
	local jiskry = sadaJisker("Spark", 14)
	local kruh = sadaJisker("Ring", 16)

	-- Drobky: pevna zasoba kostek, nepouzite cekaji pod podlahou
	local PRYC = CFrame.new(0, -60, 0)
	local drobky: { Drobek } = {}
	local drobekDalsi = 0
	for i = 1, DROBKU do
		drobky[i] = { dil = dil(pohled, "Crumb", PRYC, Vector3.one * 0.2, Color3.new(1, 1, 1)), p = Vector3.zero, v = Vector3.zero, od = -10, trva = 0, velikost = 0.2 }
	end
	local function drobit(p: Vector3, barva: Color3, kolik: number, sila: number, velikost: number)
		for _ = 1, kolik do
			drobekDalsi = drobekDalsi % DROBKU + 1
			local d = drobky[drobekDalsi]
			local a = math.random() * 2 * math.pi
			d.p = p
			d.v = Vector3.new(math.cos(a) * sila * (0.4 + math.random()), sila * (0.8 + math.random()), math.sin(a) * sila * (0.3 + 0.5 * math.random()) - 1)
			d.od = cas
			d.trva = 0.55 + math.random() * 0.4
			d.velikost = velikost * (0.7 + 0.6 * math.random())
			d.dil.Color = barva:Lerp(Color3.new(1, 1, 1), math.random() * 0.35)
		end
	end
	local function krokDrobku(dt: number)
		for _, d in drobky do
			if d.trva > 0 then
				local u = (cas - d.od) / d.trva
				if u >= 1 then
					d.trva = 0
					d.dil.CFrame = PRYC
					continue
				end
				d.v -= Vector3.new(0, TIHA * dt, 0)
				d.p += d.v * dt
				if d.p.Y < 0.1 and d.v.Y < 0 then
					d.p = Vector3.new(d.p.X, 0.1, d.p.Z)
					d.v = Vector3.new(d.v.X * 0.5, -d.v.Y * 0.35, d.v.Z * 0.5)
				end
				d.dil.Size = Vector3.one * math.max(0.03, d.velikost * (1 - u * u))
				d.dil.CFrame = CFrame.new(d.p) * CFrame.Angles(u * 9, u * 7, 0)
			end
		end
	end

	-- Bod sveta sceny -> podil jeviste a zpatky
	local function naObraz(w: Vector3): (number, number, number)
		local m = zaber:PointToObjectSpace(w)
		local dal = math.max(0.1, -m.Z) * TANGENS
		return 0.5 + m.X / (dal * pomer) / 2, 0.5 - m.Y / dal / 2, 1 / (2 * dal)
	end
	local function paprsek(x: number, y: number): Vector3
		return zaber:VectorToWorldSpace(Vector3.new((x * 2 - 1) * TANGENS * pomer, (1 - y * 2) * TANGENS, -1))
	end
	local function naRovine(x: number, y: number, z: number): Vector3
		local smer = paprsek(x, y)
		local w = zaber.Position + smer * ((z - zaber.Position.Z) / math.max(smer.Z, 0.05))
		return Vector3.new(math.clamp(w.X, -6.5, 6.5), math.clamp(w.Y, 0.45, 7), z)
	end
	local function naZemi(x: number, y: number): Vector3
		local smer = paprsek(x, y)
		local w = if smer.Y < -0.02 then zaber.Position + smer * (-zaber.Position.Y / smer.Y) else Vector3.new(0, 0, MEZ_ZA)
		return Vector3.new(math.clamp(w.X, -MEZ_X, MEZ_X), 0, math.clamp(w.Z, MEZ_PRED, MEZ_ZA))
	end

	local function usta(): Vector3
		local f = if herec then herec.figurka else nil
		if f then
			local prvni = f.usta[1]
			if prvni then
				return prvni.dil.Position
			elseif f.usmev then
				return f.usmev.Position
			elseif f.zobak then
				return f.zobak.dil.Position
			end
		end
		return pos + Vector3.new(-math.sin(uhel) * dosah, vyska * 0.55, -math.cos(uhel) * dosah)
	end

	local function naladit(druh: string, trva: number)
		table.insert(nalady, { druh = druh, trva = trva, od = nil })
	end

	local function tvor(druh: Druhy.Druh, faze: number)
		local zivel = druh.elementy[1]
		if zivel ~= kulisyZivel then
			kulisyZivel = zivel
			if kulisy then
				kulisy:Destroy()
			end
			local vzhled = VZHLED[zivel] or VZHLED.Zeme
			local m = Instance.new("Model")
			m.Name = "Stage"
			Scenka.kvadr(m, "Floor", 0, -0.5, -1.2, 18, 1, 12, vzhled.zem)
			Scenka.kvadr(m, "Base", 0, -1.5, -1.2, 18.8, 1, 12.8, vzhled.okraj)
			for _, k in vzhled.kulisy do
				Scenka.kvadr(m, "Prop", k[1], k[2] + k[5] / 2, k[3], k[4], k[5], k[6], k[7])
			end
			m.Parent = pohled
			kulisy = m
			local paleta = EvoluceKostky.PALETA[zivel]
			for i, j in jiskry do
				j.dil.Color = if i % 3 == 0 then paleta.svetla elseif i % 3 == 1 then paleta.hlavni else paleta.tmava
			end
			for _, j in kruh do
				j.dil.Color = paleta.svetla
			end
		end
		local klic = `{druh.id}:{faze}`
		if klic == herecKlic then
			return
		end
		herecKlic = klic
		if herec then
			herec.model:Destroy()
		end
		vyska = vyskaFaze(druh.id, faze)
		zaber = zaberFaze(faze)
		kamera.CFrame = zaber
		local novy = Scenka.tvor(pohled, druh.id, faze, vyska)
		herec = novy
		pos, uhel = Vector3.zero, 0
		table.clear(nalady)
		dosah = 1.6
		if novy then
			Scenka.hrej(novy, CFrame.identity, {})
			dosah = math.clamp(-usta().Z, 0.8, 3.2)
			stin.Size = Vector3.new(novy.polomer * 1.5, 0.03, novy.polomer * 1.5)
		end
	end

	-- Hromada ukazuje, kolik soust jeste zbyva (nejvys devet), z plodin, ktere hrac umi pestovat
	local function zasoba(kusu: number, plodiny: { Plodiny.Plodina }, jeTrofej: boolean)
		bedna.Parent = if jeTrofej then nil else pohled
		trofej.Parent = if jeTrofej then pohled else nil
		local klic = ""
		for _, p in plodiny do
			klic ..= p.id .. ","
		end
		if klic ~= hromadaKlic and #plodiny > 0 then
			hromadaKlic = klic
			nabidka = plodiny
			for _, m in hromada do
				m:Destroy()
			end
			table.clear(hromada)
			for i = 1, NA_HROMADE do
				local m = postavitSousto(nil, plodiny[(i - 1) % #plodiny + 1])
				m:PivotTo(CFrame.new(0, -PONOR * bednaDole, 0) * HROMADA[i]) -- behem promeny je bedna pod podlahou
				hromada[i] = m
			end
			hromadaVidet = 0
		end
		local videt = if jeTrofej then 0 else math.clamp(kusu, 0, #hromada)
		if videt ~= hromadaVidet then
			for i, m in hromada do
				m.Parent = if i <= videt then pohled else nil
			end
			hromadaVidet = videt
		end
	end

	local function novyKus(stav: string): Kus
		dalsiPlodina = dalsiPlodina % #nabidka + 1
		local plodina = nabidka[dalsiPlodina]
		local k: Kus = {
			model = postavitSousto(pohled, plodina), barva = plodina.barva, stav = stav, p = VRCH_BEDNY, v = Vector3.zero, od = cas,
			start = VRCH_BEDNY, trva = 0.55, oblouk = 2, odrazu = 0, skocil = false, jiOd = nil, slavny = false,
		}
		k.model:PivotTo(CFrame.new(k.p))
		table.insert(kusy, k)
		hromadaOd = cas
		-- Rozdelana radost ustoupi dalsimu soustu, zvykani dobehne
		if nalady[1] and nalady[1].druh ~= "zvyka" then
			table.clear(nalady)
		end
		return k
	end

	local function kPuse(k: Kus, trva: number, oblouk: number)
		if k.slavny and trva > 0.2 then
			trva, oblouk = math.max(0.6, trva * 1.6), math.max(1.5, oblouk * 1.3) -- posledni sousto si vsichni prohlednou
		end
		k.stav, k.od, k.start, k.trva, k.oblouk, k.skocil = "leti", cas, k.p, trva, oblouk, false
	end
	-- Volny hod: dopadne na `kam`, pak uz ho vede fyzika
	local function naMisto(k: Kus, kam: Vector3)
		local T = 0.62
		k.stav, k.od, k.odrazu = "volny", cas, 0
		k.v = Vector3.new((kam.X - k.p.X) / T, (0.35 - k.p.Y + 0.5 * TIHA * T * T) / T, (kam.Z - k.p.Z) / T)
	end
	local function hoditNaBod(k: Kus, kam: Vector3)
		if ((kam - pos) * Vector3.new(1, 0, 1)).Magnitude < 1.9 then
			kPuse(k, 0.55, 2)
		else
			naMisto(k, kam)
		end
		Zvuky.hrat("klik", 1.5)
	end

	local function zivelBarva(): Color3
		return if kulisyZivel ~= "" then Druhy.BARVY_ELEMENTU[kulisyZivel :: Druhy.Element] else rgb(255, 214, 92)
	end

	local function sousto(k: Kus)
		local kde = table.find(kusy, k)
		if kde then
			table.remove(kusy, kde)
		end
		k.model:Destroy()
		rada = if cas - posledniSousto < 1.6 then math.min(rada + 1, 12) else 0
		posledniSousto = cas
		Zvuky.hrat("krmeni", 1 + rada * 0.045)
		local pusa = usta()
		if k.slavny then
			-- Snedl ho: ztuhne, zavre oci a ceka se na server
			drobit(pusa, zivelBarva(), 14, 4.5, 0.26)
			Zvuky.hrat("uderSilny", 0.5)
			table.clear(nalady)
			naladit("premena", 3)
			local px, py = naObraz(pusa)
			sluzby.snedl(k.barva, px, py)
			return
		end
		drobit(pusa, k.barva, 7, 3.2, 0.24)
		if not (nalady[1] and nalady[1].druh == "zvyka") then
			table.clear(nalady)
			naladit("zvyka", 0.6)
		elseif nalady[1].od then
			nalady[1].trva = cas - (nalady[1].od :: number) + 0.6 -- dalsi sousto zvykani prodlouzi
		end
		if #kusy == 0 and not nalady[2] then
			naladit("radost", 0.9)
			naladit("oblizne", 1)
		end
		local x, y = naObraz(pusa)
		sluzby.snedl(k.barva, x, y)
	end

	local function vratit(k: Kus)
		k.stav, k.od, k.start = "zpet", cas, k.p
	end

	local function krokKusu(dt: number)
		local pusa = usta()
		for i = #kusy, 1, -1 do
			local k = kusy[i]
			if not k then
				continue -- sousto() mezitim seznam zkratilo
			end
			local t = cas - k.od
			if k.stav == "leti" then
				local u = math.clamp(t / k.trva, 0, 1)
				k.p = k.start:Lerp(pusa, u) + Vector3.new(0, 4 * u * (1 - u) * k.oblouk, 0)
				if not k.skocil and k.trva - t < SKOK / 2 then
					k.skocil = true
					if cas > skokOd + SKOK and k.trva > 0.2 then
						skokOd, skokH = cas, 0.45 + 0.25 * k.oblouk
					end
				end
				if u >= 1 then
					sousto(k)
					continue
				end
			elseif k.stav == "volny" then
				k.v -= Vector3.new(0, TIHA * dt, 0)
				k.p += k.v * dt
				if math.abs(k.p.X) > MEZ_X + 0.8 then
					k.p = Vector3.new(math.sign(k.p.X) * (MEZ_X + 0.8), k.p.Y, k.p.Z)
					k.v = Vector3.new(-k.v.X * 0.5, k.v.Y, k.v.Z)
				end
				if k.p.Z > MEZ_ZA + 0.8 or (k.p.Z < MEZ_PRED and k.odrazu > 0) then
					k.p = Vector3.new(k.p.X, k.p.Y, math.clamp(k.p.Z, MEZ_PRED, MEZ_ZA + 0.8))
					k.v = Vector3.new(k.v.X, k.v.Y, -k.v.Z * 0.4)
				end
				if k.p.Y < 0.42 and k.v.Y < 0 then
					k.p = Vector3.new(k.p.X, 0.42, k.p.Z)
					k.odrazu += 1
					drobit(k.p, k.barva, 2, 1.6, 0.16)
					Zvuky.hrat("klik", 0.8 - 0.1 * math.min(k.odrazu, 3))
					if k.odrazu >= 3 then
						k.stav, k.od = "lezi", cas
					else
						k.v = Vector3.new(k.v.X * 0.55, -k.v.Y * 0.48, k.v.Z * 0.55)
					end
				elseif t > 0.1 and (k.p - pusa).Magnitude < CHYTI then
					sousto(k) -- chytil ho za letu
					continue
				end
			elseif k.stav == "ruka" then
				k.p = k.p:Lerp(cilRuky, 1 - math.exp(-24 * dt))
			elseif k.stav == "zpet" then
				local u = math.clamp(t / 0.2, 0, 1)
				k.p = k.start:Lerp(VRCH_BEDNY, u)
				if u >= 1 then
					k.model:Destroy()
					table.remove(kusy, i)
					hromadaOd = cas
					continue
				end
			end
			if k.slavny and k.stav ~= "zpet" and cas >= stopaDalsi then
				stopaDalsi = cas + 0.05
				drobit(k.p, zivelBarva(), 1, 0.9, 0.24)
			end
			local toci = if k.stav == "leti" or k.stav == "volny" then CFrame.Angles(t * 8, t * 5, 0) elseif k.stav == "ruka" then CFrame.Angles(0, 0, 0.15 * math.sin(cas * 9)) else CFrame.identity
			k.model:PivotTo(CFrame.new(k.p) * toci)
		end
	end

	-- Kam mazlicek jde a kam se diva telem. Vraci, jestli bezi.
	local function krokChuze(dt: number): boolean
		local cil: Kus? = nil
		local ceka = false
		for _, k in kusy do
			if k.stav == "lezi" or (k.stav == "volny" and k.odrazu >= 1) then
				cil = cil or k
			elseif k.stav ~= "zpet" then
				ceka = true
			end
		end
		local kUhlu = 0
		local bezi = false
		if cil then
			local ke = (cil.p - pos) * Vector3.new(1, 0, 1)
			local dal = ke.Magnitude
			if dal > 0.05 then
				kUhlu = math.atan2(-ke.X, -ke.Z)
			end
			if dal > dosah + 0.2 then
				pos += ke.Unit * math.min(BEH * dt, dal - dosah)
				bezi = true
			elseif cil.stav == "lezi" then
				local od = cil.jiOd or cas
				cil.jiOd = od
				if cas - od > 0.22 then
					sousto(cil)
				end
			end
		elseif not ceka and pos.Magnitude > 0.12 then
			-- Vsechno snedl: zpatky doprostred
			kUhlu = math.atan2(pos.X, pos.Z)
			pos -= pos.Unit * math.min(BEH * 0.7 * dt, pos.Magnitude)
			bezi = true
		elseif not ceka and #nalady == 0 then
			kUhlu = 0.22 * math.sin(cas * 0.6)
		end
		local rozdil = (kUhlu - uhel + math.pi) % (2 * math.pi) - math.pi
		uhel += rozdil * (1 - math.exp(-11 * dt))
		return bezi
	end

	local function vybratNaladu(): (string, number)
		if hladi then
			return "mazli", if ted == "mazli" then tedOd else cas
		end
		local n = nalady[1]
		while n do
			local od = n.od or cas
			n.od = od
			if cas - od < n.trva then
				return n.druh, od
			end
			table.remove(nalady, 1)
			n = nalady[1]
		end
		for _, k in kusy do
			if k.stav == "lezi" and k.jiOd then
				return "ji", k.jiOd :: number
			elseif k.stav ~= "zpet" then
				return "ceka", if ted == "ceka" then tedOd else cas
			end
		end
		if cas >= klidDo then
			klidCislo = klidCislo % #KLID + 1
			klidDo = cas + KLID[klidCislo][2]
		end
		local druh = KLID[klidCislo][1] :: string
		return druh, if ted == druh then tedOd else cas
	end

	local function krokHerce(dt: number)
		local h = herec
		if not h then
			return
		end
		local bezi = krokChuze(dt)
		local druh, od = vybratNaladu()
		if druh ~= ted then
			minula, minulaOd, zmena = ted, tedOd, cas
			ted = druh
		end
		tedOd = od
		local p = Pohyb.nalada(druh, cas - od)
		local prechod = (cas - zmena) / 0.18
		if prechod < 1 then
			p = Pohyb.mezi(Pohyb.nalada(minula, cas - minulaOd), p, prechod)
		end

		-- Beh za soustem
		silaBehu += ((if bezi then 1 else 0) - silaBehu) * (1 - math.exp(-14 * dt))
		if silaBehu > 0.05 then
			fazeBehu += dt * 17
			p.krok, p.krokSila, p.klus = fazeBehu, silaBehu, false
			p.zdvih = (p.zdvih or 0) + 0.7 * silaBehu * math.abs(math.sin(fazeBehu))
		end

		-- Vyskok po soustu a oslava povyseni
		local nahoru, mira = 0, 1
		local s = (cas - skokOd) / SKOK
		if s >= 0 and s < 1 then
			nahoru = math.sin(s * math.pi) * skokH
			mira = 1 + 0.08 * math.sin(s * math.pi)
		elseif s >= 1 and s < 1.35 then
			mira = 1 - 0.1 * math.sin((s - 1) / 0.35 * math.pi)
		end
		local v = cas - velkyOd
		if v < 0.16 then
			mira = 1 - 0.24 * math.sin(v / 0.16 * math.pi / 2)
		elseif v < 0.76 then
			local u = (v - 0.16) / 0.6
			nahoru = math.sin(u * math.pi) * math.min(1.35, vyska * 0.35)
			mira = 1 + 0.2 * math.abs(math.cos(u * math.pi))
		elseif v < 1.05 then
			mira = 1 - 0.2 * math.sin((v - 0.76) / 0.29 * math.pi)
		end

		-- Oci sleduji sousto, prst, nebo hrace
		local kam = prst or zaber.Position
		local nejbliz = math.huge
		for _, k in kusy do
			if k.stav ~= "zpet" then
				kam = k.p
				if k.stav == "leti" then
					nejbliz = math.min(nejbliz, k.trva - (cas - k.od))
				elseif k.stav == "ruka" or k.stav == "volny" then
					local dal = (k.p - usta()).Magnitude
					if dal < 3 then
						nejbliz = math.min(nejbliz, dal * 0.1)
					end
				end
				break
			end
		end
		-- Pred promenou se chveje cim dal vic
		local tres = if Kvalita.klid() then 0 else 0.05 * tma * math.sin(cas * 50)
		local koren = CFrame.new(pos + Vector3.new(tres, nahoru, 0)) * CFrame.Angles(0, uhel, 0)
		local cilX, cilY = 0, 0
		if druh ~= "mazli" and druh ~= "ji" and druh ~= "radost" and druh ~= "otrepe" then
			local m = koren:PointToObjectSpace(kam)
			cilY = math.clamp(math.deg(math.atan2(-m.X, -m.Z)), -55, 55)
			cilX = math.clamp(math.deg(math.atan2(m.Y - vyska * 0.6, math.max(1, math.sqrt(m.X * m.X + m.Z * m.Z)))), -26, 34)
		end
		local rychle = 1 - math.exp(-13 * dt)
		pohledX += (cilX - pohledX) * rychle
		pohledY += (cilY - pohledY) * rychle
		local hlava = p.hlava or Vector3.zero
		p.hlava = Vector3.new(hlava.X + pohledX, math.clamp(hlava.Y + pohledY, -60, 60), hlava.Z)
		-- Pusa se otevre, jak se sousto blizi
		if nejbliz < 0.32 then
			p.pusa = math.max(p.pusa or 0, 1 - nejbliz / 0.32)
			if s >= 0 and s < 1 then
				p.kridla, p.tlapkaL, p.tlapkaP, p.oci = 34, 0.7, 0.7, nil
			end
		end
		Scenka.hrej(h, koren, p)
		Scenka.zmacknout(h, koren, mira)
		stin.CFrame = CFrame.new(pos.X, 0.03, pos.Z)
		stin.Transparency = 0.72 + 0.16 * math.min(1, nahoru)

		if hladi and cas >= srdceDalsi then
			srdceDalsi = cas + 0.45
			local x, y = naObraz(pos + Vector3.new(0, vyska, 0))
			sluzby.srdce(x, y)
		end
	end

	-- Kostky v barve zivlu a kamera pri povyseni. Kdyz se nic nedeje, jsou jiskry i kruh pruhledne.
	local function krokJisker()
		local v = cas - velkyOd
		local slavi = v < OSLAVA and not promena
		if not slavi and oslavaBezi then
			oslavaBezi = false
			kamera.FieldOfView = POLE
			for _, j in kruh do
				j.dil.Transparency = 1
			end
		end
		local sila = tma / PREDZVEST -- predzvest zvedne kostky ze zeme
		local vtazeno = 0
		local p = promena
		if p then
			vtazeno = p.obraz.nabito
		end
		for i, j in jiskry do
			local uhelJ = i / #jiskry * 2 * math.pi + j.a * 0.5
			local d = j.dil
			if slavi then
				-- Sroubovice od zeme nad hlavu, nahore se rozleti
				local u = math.clamp((v - 0.12 - 0.12 * j.a) / 0.75, 0, 1)
				local ven = math.clamp((v - 0.85) / 0.45, 0, 1)
				local r = (1.2 + vyska * 0.25) * (1 + 0.9 * ven * (2 - ven))
				uhelJ += u * 5
				d.Transparency = if u <= 0 or ven >= 1 then 1 else 0
				d.Size = Vector3.one * (0.2 + 0.12 * j.b) * (1 - 0.8 * ven)
				d.CFrame = CFrame.new(pos + Vector3.new(math.cos(uhelJ) * r, 0.1 + vyska * (0.15 + 0.85 * u) - ven * ven * 1.2, math.sin(uhelJ) * r)) * CFrame.Angles(u * 6, uhelJ, 0)
			elseif sila < 0.03 or vtazeno >= 1 then
				d.Transparency = 1
			else
				local velikost = (0.22 + 0.2 * j.b) * (1 - 0.8 * vtazeno)
				local r = (2 + 2.6 * j.a) * (1 - vtazeno * vtazeno)
				uhelJ += vtazeno * vtazeno * 2
				local y = -velikost + math.min(1, sila) * (0.5 + 1.8 * j.b) + 0.08 * math.sin(cas * 3 + i)
				d.Transparency = 0
				d.Size = Vector3.one * velikost
				d.CFrame = CFrame.new(pos + Vector3.new(math.cos(uhelJ) * r, y, math.sin(uhelJ) * r)) * CFrame.Angles(cas + i, cas * 0.7, 0)
			end
		end
		if slavi then
			oslavaBezi = true
			local dopad = v - 0.76 -- vyskoci, a kdyz dosedne, rozbehne se po zemi vlna
			local u = math.clamp(dopad / 0.45, 0, 1)
			for i, j in kruh do
				local uhelK = i / #kruh * 2 * math.pi
				local r = 1 + 3.8 * u * (2 - u)
				j.dil.Transparency = if dopad < 0 or u >= 1 then 1 else 0.05 + 0.9 * u * u
				j.dil.Size = Vector3.new(0.4, math.max(0.03, 0.5 * (1 - u)), 2 * math.pi * r / #kruh * 0.82)
				j.dil.CFrame = CFrame.new(pos + Vector3.new(math.cos(uhelK) * r, 0.25 * (1 - u), math.sin(uhelK) * r)) * CFrame.Angles(0, -uhelK, 0)
			end
			if not Kvalita.klid() then
				kamera.FieldOfView = POLE - 1.8 * math.sin(math.clamp(v / 0.76, 0, 1) * math.pi)
			end
		end
	end

	-- Tma na jevisti a bedna pod podlahou
	local function nastavitJeviste(novaTma: number, dole: number)
		tma, bednaDole = novaTma, dole
		if tma ~= tmaVidet then
			tmaVidet = tma
			pohled.Ambient = stiny:Lerp(rgb(58, 62, 92), 0.85 * tma)
			pohled.LightColor = svetlo:Lerp(rgb(70, 76, 116), 0.85 * tma)
			pohled.BackgroundTransparency = 1 - 0.7 * tma
		end
		if bednaDole ~= bednaVidet then
			bednaVidet = bednaDole
			local posun = CFrame.new(0, -PONOR * bednaDole, 0)
			bedna:PivotTo(bednaDoma * posun)
			trofej:PivotTo(trofejDoma * posun)
			for i, m in hromada do
				m:PivotTo(posun * HROMADA[i])
			end
		end
	end
	local function krokJeviste(dt: number)
		local p = promena
		local cil = if p then p.obraz.tma elseif bliziSe then PREDZVEST else 0
		-- Do promeny se jde z predzvesti: tma uz neklesne, dokud ji promena nedozene
		local nova = if p and p.obraz.nabito <= 0 then math.max(tma, cil) elseif p then cil else tma + (cil - tma) * (1 - math.exp(-5 * dt))
		if not p and math.abs(nova - cil) < 0.004 then
			nova = cil
		end
		local dole = math.clamp(bednaDole + (if p then dt / 0.35 else -dt / 0.35), 0, 1)
		nastavitJeviste(nova, dole)
	end

	local function krokHromady()
		if hromadaVidet == 0 or bednaDole > 0 then
			return
		end
		local t = cas - hromadaOd
		if t > 3.5 and #kusy == 0 then
			hromadaOd, t = cas, 0 -- obcas se sama ozve
		end
		if t < 0.5 then
			for i = 1, hromadaVidet do
				local u = math.clamp((t - i * 0.015) / 0.3, 0, 1)
				hromada[i]:PivotTo(HROMADA[i] + Vector3.new(0, 0.2 * math.sin(u * math.pi), 0))
			end
		end
	end

	local function zahodit()
		for _, k in kusy do
			k.model:Destroy()
		end
		table.clear(kusy)
		vRuce = nil
		hladi = false
	end

	return {
		tvor = function(druh: Druhy.Druh, faze: number)
			if not promena then
				tvor(druh, faze)
			end
		end,
		zasoba = zasoba,
		predzvest = function(ano: boolean)
			if ano == bliziSe then
				return
			end
			bliziSe = ano
			if ano then
				-- Sousto, ktere prave opustilo bednu
				local k = kusy[#kusy]
				if k and k.stav ~= "zpet" then
					k.slavny = true
					k.model:ScaleTo(1.35)
					if k.stav == "leti" then
						kPuse(k, k.trva, k.oblouk)
					end
				end
			else
				for _, k in kusy do
					k.slavny = false
				end
				if not promena and nalady[1] and nalady[1].druh == "premena" then
					table.clear(nalady) -- server hod neprijal
				end
			end
		end,
		hodit = function()
			kPuse(novyKus("leti"), 0.5 + math.random() * 0.1, 1.5 + math.random() * 1.2)
			Zvuky.hrat("klik", 1.5)
		end,
		hoditNa = function(x: number, y: number)
			hoditNaBod(novyKus("volny"), naZemi(x, y))
		end,
		vzit = function(x: number, y: number)
			cilRuky = naRovine(x, y, BEDNA.Z)
			vRuce = novyKus("ruka")
		end,
		tahnout = function(x: number, y: number)
			cilRuky = naRovine(x, y, BEDNA.Z)
		end,
		drzi = function(): boolean
			return vRuce ~= nil
		end,
		pustit = function(vx: number, vy: number, klepnuti: boolean)
			local k = vRuce
			vRuce = nil
			if not k then
				return
			end
			local px, py = naObraz(usta())
			local kx, ky = naObraz(k.p)
			if klepnuti then
				kPuse(k, 0.55, 1.9)
				Zvuky.hrat("klik", 1.5)
			elseif vy > 0.7 then
				-- Svih: smer urcuje prst, silu dorovnava hra. Kousek vedle mazlicek dosahne, hodne vedle si dobehne.
				local dal = pos.Z - k.p.Z
				local x = k.p.X - vx / vy * dal * 1.25
				if math.abs(x - pos.X) < 1.9 then
					kPuse(k, math.clamp(0.72 - 0.06 * vy, 0.36, 0.66), math.clamp(1 + 0.45 * vy, 1.2, 3.2))
				else
					naMisto(k, Vector3.new(math.clamp(x, -MEZ_X, MEZ_X), 0, math.clamp(k.p.Z + 2.2 * vy, MEZ_PRED, MEZ_ZA)))
				end
				Zvuky.hrat("klik", 1.5)
			elseif math.abs(kx - px) < 0.11 and math.abs(ky - py) < 0.2 then
				kPuse(k, 0.14, 0) -- primo z ruky
			elseif ky > 0.6 and math.abs(kx - 0.5) < 0.2 then
				vratit(k)
			else
				k.stav, k.od, k.odrazu = "volny", cas, 0
				k.v = Vector3.new(-vx * 2, 0, 3.5) -- pusteno ve vzduchu: spadne pred nej
			end
		end,
		letiKusu = function(): number
			local n = 0
			for _, k in kusy do
				if k.stav ~= "zpet" then
					n += 1
				end
			end
			return n
		end,
		naBedne = function(x: number, y: number): boolean
			local sx = naObraz(VRCH_BEDNY)
			return y > 0.6 and math.abs(x - sx) < 0.2
		end,
		naTvorovi = function(x: number, y: number): boolean
			local h = herec
			if not h or promena then
				return false
			end
			local sx, sy, mera = naObraz(pos + Vector3.new(0, vyska / 2, 0))
			return math.abs(y - sy) < vyska / 2 * mera * 1.1 and math.abs(x - sx) < math.max(1.5, h.polomer) * mera / pomer
		end,
		hladit = function(ano: boolean)
			hladi = ano and promena == nil
			srdceDalsi = cas + 0.12
		end,
		divatSe = function(x: number?, y: number?)
			prst = if x and y then naRovine(x, y, -7) else nil
		end,
		povysil = function()
			velkyOd = cas
			table.clear(nalady)
			naladit("radost", 1.3)
			naladit("mava", 1.2)
			local barvy = zivelBarva()
			drobit(pos + Vector3.new(0, vyska * 0.5, 0), barvy, 18, 6, 0.34)
			drobit(pos + Vector3.new(0, vyska * 0.5, 0), Color3.new(1, 1, 1), 8, 6.5, 0.26)
		end,
		promena = function(druh: Druhy.Druh, pred: number, level: number, vybuch: () -> (), dopad: () -> (), konec: () -> ()): boolean
			zahodit()
			local fazePred, faze = Druhy.faze(pred), Druhy.faze(level)
			local nova = Evoluce.naJevisti({
				rodic = pohled, druh = druh, pred = pred, level = level,
				vyskaPred = vyskaFaze(druh.id, fazePred), vyskaPo = vyskaFaze(druh.id, faze),
				kamera = zaber, kameraPo = zaberFaze(faze), pole = POLE,
				vybuch = vybuch, dopad = dopad,
			})
			if not nova then
				return false
			end
			if herec then
				herec.model:Destroy()
				herec = nil
			end
			herecKlic = ""
			pos, uhel = Vector3.zero, 0
			table.clear(nalady)
			velkyOd = -10
			stin.CFrame = CFrame.new(0, 0.03, 0)
			stin.Transparency = 0.72
			promena = nova
			poPromene = function()
				tvor(druh, faze)
				naladit("mava", 1.4)
				konec()
			end
			return true
		end,
		pomer = function(druh: Druhy.Druh, fazePred: number, faze: number): number
			local merene = zmerit(druh.id)
			return merene[fazePred] / merene[faze]
		end,
		preskocit = function()
			if promena then
				promena.preskocit()
			end
		end,
		krok = function(dt: number)
			local d = math.min(dt, 0.05) -- po zaseknuti sousto neproleti podlahou
			cas += d
			local p = promena
			if p then
				local dohrano = p.krok(d)
				if promena ~= p then
					return -- oslava okno zavrela a jeviste uklidila
				end
				kamera.CFrame = p.obraz.kamera
				stin.Size = Vector3.new(p.obraz.stin * 1.5, 0.03, p.obraz.stin * 1.5)
				if dohrano then
					promena = nil
					local potom = poPromene
					poPromene = nil
					if potom then
						potom()
					end
				end
			else
				krokHerce(d)
				krokKusu(d)
			end
			krokJeviste(d)
			krokJisker()
			krokHromady()
			krokDrobku(d)
		end,
		uklidit = function()
			zahodit()
			local p = promena
			if p then
				promena, poPromene = nil, nil
				p.zrusit()
			end
			prst = nil
			table.clear(nalady)
			pos, uhel = Vector3.zero, 0
			skokOd, velkyOd = -10, -10
			-- Obraz jako na zacatku: kamera, svetlo, bedna i kostky
			bliziSe = false
			kamera.CFrame, kamera.FieldOfView = zaber, POLE
			nastavitJeviste(0, 0)
			oslavaBezi = false
			for _, sada in { jiskry, kruh } do
				for _, j in sada do
					j.dil.Transparency = 1
				end
			end
			for _, d in drobky do
				if d.trva > 0 then
					d.trva = 0
					d.dil.CFrame = PRYC
				end
			end
		end,
	}
end

return KrmeniScena
