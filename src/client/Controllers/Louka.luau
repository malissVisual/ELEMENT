--!strict
-- Louka (kontrola vzhledu 20. 12.): po zvetseni ostrovu je uklizeny travnik velka jednobarevna plocha.
-- Klient na nej proto rozsype drobnosti podle ostrova: na Farmlandu tmavsi a svetlejsi skvrny travy,
-- trsy a kvitky, na Blossomu spadane platky, trsy a ruzove kere, na Frostu ledove plochy, zaveje
-- a zmrzle trsy s krystalem.
--
-- Stavebnim mistum neprekazi: kazda drobnost zmizi, jakmile na jejim miste neco stoji (stavba, prekazka,
-- cedule, cesta, vez, dominanta), a vrati se, kdyz to zmizi. Zjistuje se to z dilu, ktere na ostrove
-- opravdu stoji (slozka Obsah, Dekorace a dalsi ostrovy), ne ze stavu hrace: funguje to tak i na navsteve.
-- Vsechno je jen na pohled a jen u tohoto hrace: dily vznikaji na klientovi, s nicim nekoliduji,
-- nejdou zasahnout mysi ani paprskem, nic se neposila na server a nic se necte ze vstupu.
--
-- Rozpocet: nejvys 150 dilu na ostrov (Farmland 150, Blossom 110, Frost 106), jen na ostrovech
-- te skupiny, u ktere hrac prave je, v jedne slozce workspace.Meadow. Zadne spojeni na snimek:
-- smycka se jednou za pul sekundy podiva, jestli se na ostrove neco zmenilo, a jen tehdy prepocita,
-- ktere drobnosti jsou videt. Stavi i pocita po davkach (client/Davky), zadny snimek na ni neceka.
-- Rozmisteni je podle cisla ostrova vzdy stejne, u vsech hracu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Davky = require(script.Parent.Parent.Davky)

local Louka = {}

local rgb = Color3.fromRGB
local hrac = Players.LocalPlayer

local PREHLED = 0.5 -- jak casto se smycka diva po zmenach (sekundy)
local DOSTAVENO = 4 -- tak dlouho po zmene uz stavba stoji (Controllers/Vystavba)
-- Dal od stredu nejblizsiho ostrova louka neni. Trate z pristavu konci asi 157 studu od ostrova: s delsim
-- dohledem by se louka pri kazdem pokusu stavela a po padu zase bourala.
local DOHLED = 150
local MRIZ = 2 -- strana ctverce mrize obsazenych mist (study)
local OKOLI = 0.8 -- o kolik studu kolem dilu je misto jeste obsazene
local NAD_ZEMI = 2.5 -- dil, ktery zacina vys (koruna stromu, stresni presah), louce neprekazi
local TLOUSTKA = 0.1 -- tloustka skvrny na travniku
local OD_CESTY = 5 -- drobnosti nelezi bliz stredu cesty
local OD_BREHU = Obrys.OKRAJ + 1 -- v pruhu u brehu rostou stromy a kvetiny, tam nic nepridavame
local MEZERA = 1.5 -- nejmensi mezera mezi dvema drobnostmi
local POKUSU = 6000 -- kolikrat nejvys se hleda misto pro drobnosti jednoho ostrova

-- Jeden dil drobnosti: misto vzhledem k jejimu stredu na urovni travy
type Navrh = { jmeno: string, x: number, y: number, z: number, velikost: Vector3, barva: Color3, naklon: number? }
-- Druh drobnosti: kolik jich na ostrove je a jak jedna vypada (vraci pul strany pudorysu a dily)
type Druh = { pocet: number, tvar: (nahoda: Random) -> (number, { Navrh }) }

type Kus = {
	x: number, -- stred v souradnicich skupiny (stred domovskeho ostrova, +Z k dalsim ostrovum)
	z: number,
	pul: number,
	dily: { Part },
	videt: boolean,
}

type Cast = { policka: { number }, pribylo: RBXScriptConnection, ubylo: RBXScriptConnection }

-- Skupina = domovsky ostrov jednoho hrace a jeho dalsi ostrovy za mostem (model Ostrov_<n>)
type Skupina = {
	model: Model,
	slozka: Folder,
	kusy: { [number]: { Kus } }, -- podle cisla ostrova
	obsah: Instance?, -- slozka staveb, ktera se prave sleduje
	dalsi: Instance?, -- slozka dalsich ostrovu, ktera se prave sleduje
	ozdoby: Instance?, -- slozka Dekorace, ktera se prave sleduje
	spojeni: { RBXScriptConnection },
	zmena: boolean, -- od posledniho prepoctu na ostrove neco pribylo nebo ubylo
	-- Obsazena policka po castech (jeden vybeh, jedna parcela, jeden dalsi ostrov): po zmene se projde jen
	-- jeji cast, ne tisice dilu cele skupiny
	casti: { [Instance]: Cast },
	spinave: { [Instance]: boolean },
	znovu: { [Instance]: number }, -- stavba se pri staveni zveda a zvetsuje: po dostaveni se premeri jeste jednou
}

---------------------------------------------------------------------------------------------------
-- Jak drobnosti vypadaji
---------------------------------------------------------------------------------------------------

local function vyber<T>(nahoda: Random, z: { T }): T
	return z[nahoda:NextInteger(1, #z)]
end

local function znamenko(nahoda: Random): number
	return if nahoda:NextInteger(0, 1) == 0 then -1 else 1
end

-- Plocha skvrna jine barvy. Strany jsou suda cisla a stred lezi na celem studu, takze vystupky
-- navazuji na vystupky travniku.
local function skvrna(jmeno: string, barvy: { Color3 }, strany: { number }): (Random) -> (number, { Navrh })
	return function(nahoda: Random): (number, { Navrh })
		local sx, sz = vyber(nahoda, strany), vyber(nahoda, strany)
		return math.max(sx, sz) / 2, {
			{ jmeno = jmeno, x = 0, y = TLOUSTKA / 2, z = 0, velikost = Vector3.new(sx, TLOUSTKA, sz), barva = vyber(nahoda, barvy) },
		}
	end
end

-- Trs: vyssi kostka a nizsi vedle ni
local function trs(tmava: Color3, svetla: Color3): (Random) -> (number, { Navrh })
	return function(nahoda: Random): (number, { Navrh })
		local vyska = nahoda:NextInteger(9, 14) / 10
		return 1.5, {
			{ jmeno = "Tuft", x = 0, y = vyska / 2, z = 0, velikost = Vector3.new(1, vyska, 1), barva = tmava },
			{ jmeno = "Tuft", x = znamenko(nahoda), y = 0.3, z = znamenko(nahoda), velikost = Vector3.new(1, 0.6, 1), barva = svetla },
		}
	end
end

-- Kvitek: stonek a kvet (mensi nez kvetiny u plotu, at je nikdo neplete s ozdobou u brehu)
local function kvitek(stonek: Color3, kvety: { Color3 }): (Random) -> (number, { Navrh })
	return function(nahoda: Random): (number, { Navrh })
		local vyska = nahoda:NextInteger(8, 13) / 10
		return 0.7, {
			{ jmeno = "Stalk", x = 0, y = vyska / 2, z = 0, velikost = Vector3.new(0.4, vyska, 0.4), barva = stonek },
			{ jmeno = "Petal", x = 0, y = vyska + 0.25, z = 0, velikost = Vector3.new(1, 0.5, 1), barva = vyber(nahoda, kvety) },
		}
	end
end

-- Hromadka: siroky spodek a mensi vrsek (ker na Blossomu, zavej na Frostu)
local function hromadka(jmeno: string, spodek: Vector3, vrsek: Vector3, dole: { Color3 }, nahore: { Color3 }): (Random) -> (number, { Navrh })
	return function(nahoda: Random): (number, { Navrh })
		local posun = (spodek.X - vrsek.X) / 2 - 0.1
		return spodek.X / 2 + 0.3, {
			{ jmeno = jmeno, x = 0, y = spodek.Y / 2, z = 0, velikost = spodek, barva = vyber(nahoda, dole) },
			{ jmeno = jmeno, x = znamenko(nahoda) * posun, y = spodek.Y + vrsek.Y / 2, z = znamenko(nahoda) * posun, velikost = vrsek, barva = vyber(nahoda, nahore) },
		}
	end
end

-- Spadane platky: tri mala plocha policka vedle sebe
local function platky(barvy: { Color3 }): (Random) -> (number, { Navrh })
	return function(nahoda: Random): (number, { Navrh })
		local dily: { Navrh } = {}
		for _, misto in { { 0, 0, 2 }, { 2, 1, 1 }, { -1, 2, 1 } } do
			table.insert(dily, {
				jmeno = "Petals",
				x = misto[1] * znamenko(nahoda),
				y = TLOUSTKA / 2,
				z = misto[2],
				velikost = Vector3.new(misto[3], TLOUSTKA, misto[3]),
				barva = vyber(nahoda, barvy),
			})
		end
		return 3, dily
	end
end

-- Zmrzly trs s ledovym krystalem
local function zmrzlyTrs(trava: Color3, led: Color3): (Random) -> (number, { Navrh })
	return function(nahoda: Random): (number, { Navrh })
		local strana = znamenko(nahoda)
		return 1.4, {
			{ jmeno = "FrozenTuft", x = 0, y = 0.5, z = 0, velikost = Vector3.new(1, 1, 1), barva = trava },
			{ jmeno = "Shard", x = strana * 0.9, y = 0.7, z = 0, velikost = Vector3.new(0.5, 1.7, 0.5), barva = led, naklon = -strana * 0.3 },
		}
	end
end

-- Co lezi na kterem ostrove. Pocet dilu: Farmland 34 + 68 + 48 = 150, Blossom 42 + 32 + 36 = 110,
-- Frost 26 + 40 + 40 = 106.
local DRUHY: { { Druh } } = {
	{
		{ pocet = 34, tvar = skvrna("Patch", { rgb(78, 164, 66), rgb(100, 188, 80), rgb(82, 170, 76) }, { 4, 6, 8 }) },
		{ pocet = 34, tvar = trs(rgb(64, 150, 60), rgb(112, 196, 84)) },
		{ pocet = 24, tvar = kvitek(rgb(72, 150, 84), { rgb(250, 250, 244), rgb(255, 214, 90), rgb(255, 150, 190), rgb(180, 150, 255) }) },
	},
	{
		{ pocet = 14, tvar = platky({ rgb(255, 201, 219), rgb(255, 176, 203), rgb(255, 224, 234) }) },
		{ pocet = 16, tvar = trs(rgb(120, 176, 84), rgb(190, 226, 120)) },
		{
			pocet = 18,
			tvar = hromadka("Bush", Vector3.new(2, 1.4, 2), Vector3.new(1.2, 0.8, 1.2), { rgb(249, 124, 167), rgb(249, 158, 167) }, { rgb(255, 201, 219), rgb(255, 224, 234) }),
		},
	},
	{
		{ pocet = 26, tvar = skvrna("Ice", { rgb(160, 208, 238), rgb(184, 222, 244), rgb(140, 196, 232) }, { 4, 6, 8 }) },
		{
			pocet = 20,
			tvar = hromadka("Drift", Vector3.new(3, 0.7, 3), Vector3.new(2, 0.5, 2), { rgb(246, 254, 255) }, { rgb(255, 255, 255), rgb(232, 246, 255) }),
		},
		{ pocet = 20, tvar = zmrzlyTrs(rgb(39, 148, 128), rgb(126, 234, 255)) },
	},
}

---------------------------------------------------------------------------------------------------
-- Rozmisteni
---------------------------------------------------------------------------------------------------

local function novyDil(n: Navrh, stred: CFrame): Part
	local p = Instance.new("Part")
	p.Name = n.jmeno
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = n.velikost
	p.CFrame = stred * CFrame.new(n.x, n.y, n.z) * CFrame.Angles(0, 0, n.naklon or 0)
	p.Color = n.barva
	Studs.povrch(p)
	return p
end

-- Smi drobnost s pudorysem 2 * pul lezet na miste x, z ostrova? (travnik dal od brehu, mimo cestu a vez)
local function volno(ostrov: number, x: number, z: number, pul: number): boolean
	if math.abs(x) - pul < OD_CESTY then
		return false
	end
	for _, roh in { { -pul, -pul }, { pul, -pul }, { -pul, pul }, { pul, pul } } do
		if not Obrys.uvnitr(ostrov, x + roh[1], z + roh[2], OD_BREHU) then
			return false
		end
	end
	-- Na hrane terasy, tesne pod skalni stenou ani na vrcholu nic neroste (kus by lezel napul ve stene)
	if Obrys.presHranu(ostrov, z - pul - 1, z + pul + 1) or Obrys.uVrcholu(ostrov, x, z, pul + 1) then
		return false
	end
	return not Stavby.uHradu(ostrov, x, z, pul * 2 + 4)
end

-- Drobnosti jednoho ostrova. Zatim nejsou ve svete: ukaze je az prepocet obsazenych mist.
local function rozsypat(ostrov: number, povrch: CFrame, dech: () -> ()): { Kus }
	local kusy: { Kus } = {}
	local druhy = DRUHY[ostrov]
	if not druhy then
		return kusy
	end
	-- Stred ostrova vuci domovskemu: dalsi ostrovy lezi sikmo za rozcestim a jsou k nemu natocene (Pozemky.stred)
	local ram = Pozemky.stred(CFrame.identity, ostrov)
	local mistni: { { x: number, z: number, pul: number } } = {}
	local dosah = if ostrov == 1 then Obrys.NEJVETSI else Obrys.DALSI
	local nahoda = Random.new(4000 + ostrov * 17)
	local pokusu = 0
	for _, druh in druhy do
		local hotovo = 0
		while hotovo < druh.pocet and pokusu < POKUSU do
			pokusu += 1
			if pokusu % 40 == 0 then
				dech()
			end
			local pul, navrhy = druh.tvar(nahoda)
			local x, z = nahoda:NextInteger(-dosah, dosah), nahoda:NextInteger(-dosah, dosah)
			if not volno(ostrov, x, z, pul) then
				continue
			end
			local samo = true
			for _, jiny in mistni do
				local nejmene = pul + jiny.pul + MEZERA
				if math.abs(jiny.x - x) < nejmene and math.abs(jiny.z - z) < nejmene then
					samo = false
					break
				end
			end
			if not samo then
				continue
			end
			local stred = povrch * ram * CFrame.new(x, Obrys.vyska(ostrov, x, z), z)
			local dily: { Part } = {}
			for _, n in navrhy do
				table.insert(dily, novyDil(n, stred))
			end
			-- V mrizi obsazenych mist (prepocitat) se pocita v souradnicich domovskeho ostrova
			local bod = ram * Vector3.new(x, 0, z)
			table.insert(mistni, { x = x, z = z, pul = pul })
			table.insert(kusy, { x = bod.X, z = bod.Z, pul = pul, dily = dily, videt = false })
			hotovo += 1
			dech()
		end
	end
	return kusy
end

---------------------------------------------------------------------------------------------------
-- Obsazena mista
---------------------------------------------------------------------------------------------------

local function klic(ix: number, iz: number): number
	return (ix + 512) * 1024 + (iz + 512)
end

local function preskocit(jmeno: string): boolean
	return jmeno == "Shore" or jmeno == "Ground" or string.sub(jmeno, 1, 5) == "Tvor_" or string.sub(jmeno, 1, 8) == "Preview_"
end

-- Zapise do mrize `d` a vsechny dily pod nim, ktere stoji na zemi. Zem dalsich ostrovu (Shore, Ground),
-- nahled zamceneho ostrova a mazlicky (ti se prochazeji) vynechava.
local function zapsat(d: Instance, povrch: CFrame, mriz: { [number]: boolean })
	if preskocit(d.Name) then
		return
	end
	if d:IsA("BasePart") and d.Transparency < 0.99 then
		local m = povrch:ToObjectSpace(d.CFrame)
		local pul = d.Size / 2
		local px, py, pz = m.RightVector, m.UpVector, m.LookVector
		local ey = math.abs(px.Y) * pul.X + math.abs(py.Y) * pul.Y + math.abs(pz.Y) * pul.Z
		local my = m.Y - Obrys.vyska(1, m.X, m.Z) -- vyska nad zemi terasy (dalsi ostrovy jsou rovne)
		if my - ey <= NAD_ZEMI and my + ey >= 0.02 then
			local ex = math.abs(px.X) * pul.X + math.abs(py.X) * pul.Y + math.abs(pz.X) * pul.Z + OKOLI
			local ez = math.abs(px.Z) * pul.X + math.abs(py.Z) * pul.Y + math.abs(pz.Z) * pul.Z + OKOLI
			for ix = math.floor((m.X - ex) / MRIZ), math.floor((m.X + ex) / MRIZ) do
				for iz = math.floor((m.Z - ez) / MRIZ), math.floor((m.Z + ez) / MRIZ) do
					mriz[klic(ix, iz)] = true
				end
			end
		end
	end
	for _, dite in d:GetChildren() do
		zapsat(dite, povrch, mriz)
	end
end

-- Mazlicek, mince nad vybehem a rostliny na zahonu se meni porad, ale louce na nich nezalezi:
-- policka pod nimi zabira uz jejich stavba.
local function zanedbat(prvek: Instance, cast: Instance): boolean
	local d: Instance? = prvek
	while d and d ~= cast do
		local jmeno = d.Name
		if preskocit(jmeno) or jmeno == "Coin" or string.sub(jmeno, 1, 6) == "Uroda_" then
			return true
		end
		d = d.Parent
	end
	return false
end

-- Od ted sleduje jednu cast skupiny. nova = prave se stavi, ne ze uz stala, kdyz hrac prisel
local function pridatCast(s: Skupina, cast: Instance, nova: boolean)
	if s.casti[cast] or preskocit(cast.Name) then
		return
	end
	-- Kdyz prvek ze sveta uz zmizel, rodice nema: cast proto zna spojeni samo
	local function zmena(prvek: Instance)
		if prvek:IsA("BasePart") and s.casti[cast] and not zanedbat(prvek, cast) then
			s.spinave[cast] = true
			s.znovu[cast] = os.clock() + DOSTAVENO
			s.zmena = true
		end
	end
	s.casti[cast] = {
		policka = {},
		pribylo = cast.DescendantAdded:Connect(zmena),
		ubylo = cast.DescendantRemoving:Connect(zmena),
	}
	s.spinave[cast] = true
	if nova then
		s.znovu[cast] = os.clock() + DOSTAVENO
	end
	s.zmena = true
end

local function zapomenoutCast(s: Skupina, cast: Instance)
	local c = s.casti[cast]
	if c then
		c.pribylo:Disconnect()
		c.ubylo:Disconnect()
	end
	s.casti[cast] = nil
	s.spinave[cast] = nil
	s.znovu[cast] = nil
	s.zmena = true
end

-- Ukaze drobnosti na volnych mistech a schova ty, na kterych neco stoji
local function prepocitat(s: Skupina, dech: () -> ())
	local povrch = s.model:GetPivot()
	-- Pri cekani v dech() muze ostrov oznacit dalsi casti, proto se prochazi opis. Ty nove prijdou na radu priste.
	local fronta: { Instance } = {}
	for cast in s.spinave do
		table.insert(fronta, cast)
	end
	table.clear(s.spinave)
	for _, cast in fronta do
		local c = s.casti[cast]
		if c then
			local obsazene: { [number]: boolean } = {}
			zapsat(cast, povrch, obsazene)
			table.clear(c.policka)
			for policko in obsazene do
				table.insert(c.policka, policko)
			end
			dech()
		end
	end
	local mriz: { [number]: boolean } = {}
	for _, c in s.casti do
		for _, policko in c.policka do
			mriz[policko] = true
		end
	end
	for _, kusy in s.kusy do
		for _, kus in kusy do
			local videt = true
			for ix = math.floor((kus.x - kus.pul) / MRIZ), math.floor((kus.x + kus.pul) / MRIZ) do
				for iz = math.floor((kus.z - kus.pul) / MRIZ), math.floor((kus.z + kus.pul) / MRIZ) do
					if mriz[klic(ix, iz)] then
						videt = false
						break
					end
				end
				if not videt then
					break
				end
			end
			if videt ~= kus.videt then
				kus.videt = videt
				for _, p in kus.dily do
					p.Parent = if videt then s.slozka else nil
				end
				dech()
			end
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Skupina ostrovu u hrace
---------------------------------------------------------------------------------------------------

local skupina: Skupina? = nil

local function zahodit(kusy: { Kus })
	for _, kus in kusy do
		for _, p in kus.dily do
			p:Destroy()
		end
	end
end

local function zrusit()
	local s = skupina
	if not s then
		return
	end
	skupina = nil
	for _, spoj in s.spojeni do
		spoj:Disconnect()
	end
	for cast in s.casti do
		zapomenoutCast(s, cast)
	end
	for _, kusy in s.kusy do
		zahodit(kusy)
	end
	s.slozka:Destroy()
end

-- Sleduje, co na ostrove pribyva a ubyva. Slozku staveb server vymeni, kdyz ostrov dostane noveho hrace.
local function sledovat(s: Skupina)
	for _, spoj in s.spojeni do
		spoj:Disconnect()
	end
	table.clear(s.spojeni)
	for cast in s.casti do
		zapomenoutCast(s, cast)
	end
	-- Deti slozky jsou casti; parcely lezi o slozku hloubeji (Obsah.Zones)
	local function slozka(koren: Instance)
		local function dite(d: Instance, nova: boolean)
			if koren == s.obsah and d.Name == "Zones" then
				slozka(d)
			else
				pridatCast(s, d, nova)
			end
		end
		table.insert(s.spojeni, koren.ChildAdded:Connect(function(d: Instance)
			dite(d, true)
		end))
		for _, d in koren:GetChildren() do
			dite(d, false)
		end
	end
	local obsah = s.model:FindFirstChild("Obsah")
	local dalsi = s.model:FindFirstChild("Islands")
	local ozdoby = s.model:FindFirstChild("Dekorace")
	s.obsah, s.dalsi, s.ozdoby = obsah, dalsi, ozdoby
	if obsah then
		slozka(obsah)
	end
	if dalsi then
		slozka(dalsi)
	end
	if ozdoby then
		pridatCast(s, ozdoby, false)
	end
	s.zmena = true
end

-- Skupina ostrovu, u ktere hrac je (podle nejblizsiho stredu ostrova), nebo nil daleko od vsech
local function nejblizsi(kde: Vector3): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if not ostrovy then
		return nil
	end
	local nej: Model? = nil
	local nejDal = DOHLED
	for _, model in ostrovy:GetChildren() do
		if model:IsA("Model") then
			local povrch = model:GetPivot()
			for _, popis in Config.OSTROVY do
				local stred = Pozemky.stred(povrch, table.find(Config.OSTROVY, popis) or 1).Position
				local daleko = Vector3.new(stred.X - kde.X, 0, stred.Z - kde.Z).Magnitude
				if daleko < nejDal then
					nejDal = daleko
					nej = model
				end
			end
		end
	end
	return nej
end

local function krok(dech: () -> ())
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local kamera = workspace.CurrentCamera
	local kde: Vector3? = if koren and koren:IsA("BasePart") then koren.Position elseif kamera then kamera.CFrame.Position else nil
	local model = if kde then nejblizsi(kde) else nil
	local stara = skupina
	if stara and stara.model ~= model then
		zrusit()
		stara = nil
	end
	if not model then
		return
	end
	local s: Skupina
	if stara then
		s = stara
	else
		local slozka = Instance.new("Folder")
		slozka.Name = "Meadow"
		slozka.Parent = workspace
		s = { model = model, slozka = slozka, kusy = {}, obsah = nil, dalsi = nil, ozdoby = nil, spojeni = {}, zmena = true, casti = {}, spinave = {}, znovu = {} }
		skupina = s
		sledovat(s)
	end
	if s.model:FindFirstChild("Obsah") ~= s.obsah or s.model:FindFirstChild("Islands") ~= s.dalsi or s.model:FindFirstChild("Dekorace") ~= s.ozdoby then
		sledovat(s)
	end
	-- Louka je na domovskem ostrove a na dalsich, ktere uz stoji (zamceny ostrov je jen nahled)
	local dalsi = s.dalsi
	local rozsypano = false
	for i, popis in Config.OSTROVY do
		local stoji = i == 1 or (dalsi ~= nil and dalsi:FindFirstChild(popis.jmeno) ~= nil)
		local kusy = s.kusy[i]
		if stoji and not kusy and not rozsypano then
			rozsypano = true -- jeden ostrov za krok, at se snimek nezasekne
			s.kusy[i] = rozsypat(i, s.model:GetPivot(), dech)
			s.zmena = true
		elseif not stoji and kusy then
			zahodit(kusy)
			s.kusy[i] = nil
		end
	end
	local ted = os.clock()
	for cast in s.casti do
		if not cast:IsDescendantOf(s.model) then
			zapomenoutCast(s, cast)
		end
	end
	for cast, kdy in s.znovu do
		if ted >= kdy then
			s.znovu[cast] = nil
			s.spinave[cast] = true
			s.zmena = true
		end
	end
	if s.zmena then
		s.zmena = false
		prepocitat(s, dech)
	end
end

function Louka.start()
	while true do
		local ok, chyba = pcall(Davky.postavit, krok)
		if not ok then
			warn("[Louka] " .. tostring(chyba))
		end
		task.wait(PREHLED)
	end
end

return Louka
