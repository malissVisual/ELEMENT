--!strict
-- Prvni minuta hry (24. 12.): novy hrac ma hned videt, kam prijel a co ma delat.
--   uvod    kazdy hrac po pripojeni: svet zakryva zed z kostek (client/Uvod), dokud klient nedostavi okoli a
--           snimky nejdou pravidelne. Tady se rozhoduje, kdy se otevre. Nikdo neceka dele nez LIMIT_NOVY.
--   prilet  jednou za pripojeni, dokud hrac nema prvni vejce: kamera (Sceny.film, asi 7 s) prileti od more,
--           ukaze ostrov, vez s hnizdem a slepici dvorek, kde je zakopane prvni vejce, a plynule dojede k hraci.
--           Prvni zaber ceka pod zdi, za letu stoji vsechny davky stavby (client/Davky). Se zapnutym omezenim
--           pohybu se neleti. Ze se leti, rika atribut hrace "Prilet" (popis v client/Uvod).
--   cil     kdyz hrac nese vejce (postava ma CarriedEgg) a veze je blizko: nad branou veze poskakuje
--           velka zlata sipka, v brane stoji svetelny sloup a po zemi k ni bezi zlate sipky
--   hotovo  prvni vejce lezi v hnizde: z veze vyslehne svetlo a hvezdicky
-- Vsechno je jen na pohled a jen u tohoto hrace. Vejce vydava i prijima server (Systems/Start).
-- Mistni dily lezi ve slozce workspace.EggGoal a zmizi, jakmile je vejce v hnizde.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Dvur = require(ReplicatedStorage.Shared.Dvur)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Davky = require(script.Parent.Parent.Davky)
local Odemceni = require(script.Parent.Parent.Odemceni)
local Sceny = require(script.Parent.Parent.Sceny)
local Smerovka = require(script.Parent.Parent.Smerovka)
local Styl = require(script.Parent.Parent.Styl)
local Uvod = require(script.Parent.Parent.Uvod)
local Zvuky = require(script.Parent.Zvuky)

local Prilet = {}

local hrac = Players.LocalPlayer

-- Uvod (sekundy)
local NEJMENE = 1.3 -- zed jen neblikne
local KLID = 0.5 -- tak dlouho uz nic noveho nepribylo a obraz se nezasekl
local LIMIT = 9 -- hrac, ktery se vraci
local LIMIT_NOVY = 14 -- novacek (a kdo jeste nedostal stav ze serveru)

-- Prilet (sekundy)
local LET = 5.4 -- kamera doletela k dvorku
local ROZJEZD, DOJEZD = 1.5, 2.3 -- z toho plynule zrychleni a zpomaleni, mezi nimi leti stale stejne rychle
local KONEC = 6.1
local NAVRAT = 1.2 -- od dvorku k postave
local NAPIS_OSTROV = 0.7
local NAPIS_CIL = 4
local POLE_OD, POLE_DO = 66, 58
local KLID_ZABERU = 0.35 -- pod zdi: prvni pohled od more se nacetl
local KLID_NEJDELE = 2

-- Cil
-- Vejce se nese vchodem do dvora (Shared.Dvur) a dvorem k vratum veze
local VCHOD = Dvur.vchod()
local VRATA = Vector3.new(Config.HRAD.X + Config.HRAD.PUL_HLOUBKY, 0, Config.HRAD.Z)
local DOHLED = 170
local SIPEK = 6 -- na zemi
local ROZESTUP = 3.2
local BEH = 3 -- studu za sekundu

type Stav = { startHotov: boolean?, nese: string?, lihen: any, lihen2: any, lihen3: any, hrad: number? }
type Cil = {
	slozka: Folder,
	povrch: CFrame,
	sipka: Model,
	sipky: { Model },
	cas: number,
}

local stav: Stav? = nil
local cil: Cil? = nil

local function mujOstrov(): Model?
	local cislo = hrac:GetAttribute("Ostrov")
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	local model = if ostrovy and typeof(cislo) == "number" then ostrovy:FindFirstChild("Ostrov_" .. cislo) else nil
	return if model and model:IsA("Model") then model else nil
end

-- Pivot modelu ostrova = jeho stred na urovni travy, -Z k mori (Svet.postavitOstrov)
local function povrchOstrova(): CFrame?
	local model = mujOstrov()
	return if model then model:GetPivot() else nil
end

local function koren(): BasePart?
	local postava = hrac.Character
	local dil = postava and postava:FindFirstChild("HumanoidRootPart")
	return if dil and dil:IsA("BasePart") then dil else nil
end

------------------------------------------------------------------------
-- Prilet
------------------------------------------------------------------------

local function novacek(): boolean
	local s = stav
	return s ~= nil and s.startHotov == false and (s.nese == nil or s.nese == "")
end

local function prilet(povrch: CFrame): boolean
	local dvorek = Stavby.DVOREK
	local function bod(x: number, y: number, z: number): Vector3
		return (povrch * CFrame.new(x, y, z)).Position
	end
	-- Od more nad branou az sikmo nad slepici dvorek. Krivka body jen sleduje (Sceny.krivka), v rozich nezatoci ostre.
	local draha = Sceny.draha({
		bod(44, 42, -182),
		bod(36, 37, -144),
		bod(24, 30, -106),
		bod(15, 23, -72),
		bod(dvorek.x - 12, 13, dvorek.z - 20),
	})
	-- Pohled drzi ostrov s vezi vpravo a pak se jednim klidnym obloukem otoci na dvorek (nejvys asi 38 stupnu za sekundu)
	local cile = {
		bod(0, 6, -4),
		bod(-4, 8, -16),
		bod(-4, 9, -26),
		bod(14, 6, -26),
		bod(dvorek.x, 1, dvorek.z),
	}
	local napsano = 0
	local cas = 0 -- cas letu, bezi az s otevrenou zdi
	local zadano, leti, hotovo = false, false, false
	local f: Sceny.Film? = nil
	Uvod.odZnovu()
	f = Sceny.film({
		jmeno = "ArrivalScene",
		vaha = 2,
		atribut = "ArrivalSceneSpeed",
		najezd = 0.01, -- strih na prvni zaber zakryva zed
		nejdele = KLID_NEJDELE + KONEC + 5,
		navrat = NAVRAT,
		plynule = true,
		skokPreskoci = true,
		smiPreskocit = function()
			return leti
		end,
		zaber = function(t: number, dt: number)
			if not zadano and (Uvod.klid() > KLID_ZABERU or t > KLID_NEJDELE) then
				zadano = true
				hrac:SetAttribute(Uvod.ATRIBUT, "leti")
				Uvod.otevrit(function()
					if not hotovo then
						leti = true
						Davky.pozastavit(true)
					end
				end)
			end
			if leti then
				cas += dt
			end
			if cas >= KONEC then
				return nil
			end
			if napsano == 0 and cas >= NAPIS_OSTROV then
				napsano = 1
				Sceny.napsat(f, { maly = Texty.PRILET_VITEJ, velky = Config.OSTROVY[1].jmeno })
			elseif napsano == 1 and cas >= NAPIS_CIL then
				napsano = 2
				Sceny.napsat(f, { velky = Texty.PRILET_CIL, barva = Sceny.ZLATA })
			end
			local u = Sceny.jizda(cas, LET, ROZJEZD, DOJEZD)
			return CFrame.lookAt(draha(u), Sceny.krivka(cile, u)), POLE_OD + (POLE_DO - POLE_OD) * Sceny.jemne(cas / LET)
		end,
	})
	local film = f
	if not film then
		return false
	end
	-- Probehne vzdy: konec letu, preskoceni, smrt i dulezitejsi scena
	table.insert(film.uklid, function()
		hotovo = true
		Davky.pozastavit(false)
		hrac:SetAttribute(Uvod.ATRIBUT, if Uvod.bezi() then "nacita" else nil)
		Uvod.otevrit()
	end)
	return true
end

-- Postava stoji na svem ostrove a server na nem uz postavil vez (novackovi i dvorek). Vrati povrch ostrova.
local function svetStoji(): CFrame?
	local model = mujOstrov()
	local obsah = model and model:FindFirstChild("Obsah")
	local dil = koren()
	if not model or not obsah or not dil or not obsah:FindFirstChild("Lihen") or (novacek() and not obsah:FindFirstChild("StartEggs")) then
		return nil
	end
	local povrch = model:GetPivot()
	-- Dal: postava se na ostrov teprve presouva
	return if (dil.Position - povrch.Position).Magnitude <= Config.OSTROV.POLOMER_PLAZE + 30 then povrch else nil
end

-- Drzi uvodni zed, dokud neni co ukazat, a pak ji otevre: novackovi priletem, ostatnim rovnou k postave
local function uvod()
	local od = os.clock()
	while true do
		task.wait(0.1)
		local ubehlo = os.clock() - od
		if ubehlo > (if stav and not novacek() then LIMIT else LIMIT_NOVY) then
			break
		end
		if stav then
			local stoji = svetStoji() ~= nil
			local klid = if stoji then Uvod.klid() else 0
			Uvod.postup(if stoji then 0.8 + 0.15 * math.min(klid / KLID, 1) else 0.7)
			if klid > KLID and ubehlo > NEJMENE then
				break
			end
		end
	end
	local povrch = svetStoji()
	if povrch and novacek() and not GuiService.ReducedMotionEnabled and Sceny.muzeFilm(2) and prilet(povrch) then
		return
	end
	Uvod.otevrit()
end

------------------------------------------------------------------------
-- Cil s vejcem v naruci
------------------------------------------------------------------------

local function volneHnizdo(s: Stav): boolean
	-- Prvni vejce ma hnizdo vzdycky. U vejce ze skalky staci, ze je volne to hlavni.
	return s.startHotov == false or s.lihen == nil
end

local function schovatCil()
	local c = cil
	if c then
		cil = nil
		c.slozka:Destroy()
	end
end

local function ukazatCil(povrch: CFrame)
	local slozka = Instance.new("Folder")
	slozka.Name = "EggGoal"
	local sipka = Smerovka.dolu(slozka)
	local tabule = Instance.new("BillboardGui")
	tabule.Name = "GoalLabel"
	tabule.Size = UDim2.fromScale(13, 1.9)
	tabule.StudsOffsetWorldSpace = Vector3.new(0, 6.2, 0) -- nad spicku sipky i pri pohledu shora
	tabule.LightInfluence = 0
	tabule.MaxDistance = DOHLED
	tabule.Adornee = sipka:FindFirstChildWhichIsA("BasePart")
	local napis = Instance.new("TextLabel")
	napis.BackgroundTransparency = 1
	napis.Size = UDim2.fromScale(1, 1)
	napis.FontFace = Sceny.FONT
	napis.TextScaled = true
	napis.Text = Texty.CIL_VEZ
	napis.TextColor3 = Sceny.BILA
	napis.TextStrokeColor3 = Sceny.TMAVA
	napis.TextStrokeTransparency = 0
	napis.Parent = tabule
	tabule.Parent = sipka
	-- Svetlo v pruchodu
	local sloup = Sceny.kotva(slozka, "GoalBeam", Vector3.zero)
	sloup.CastShadow = false
	sloup.Material = Enum.Material.Neon
	sloup.Color = Sceny.ZLATA
	sloup.Transparency = 0.72
	sloup.Size = Vector3.new(5, 0.2, 5)
	sloup.CFrame = povrch * CFrame.new(VRATA + Vector3.new(-1, 0.4, 0))
	local svetlo = Instance.new("PointLight")
	svetlo.Color = Sceny.ZLATA
	svetlo.Range = 14
	svetlo.Brightness = 1.6
	svetlo.Parent = sloup
	local sipky: { Model } = {}
	for i = 1, SIPEK do
		sipky[i] = Smerovka.naZemi(slozka)
	end
	slozka.Parent = workspace
	cil = { slozka = slozka, povrch = povrch, sipka = sipka, sipky = sipky, cas = 0 }
end

local function krokCile(dt: number)
	local c = cil
	local ja = koren()
	if not c or not ja then
		return
	end
	c.cas += dt
	local mistne = c.povrch:PointToObjectSpace(ja.Position)
	local uvnitr = Dvur.bezpeci(mistne)
	local konec = if uvnitr then VRATA else VCHOD
	c.sipka:PivotTo(c.povrch * CFrame.new(if uvnitr then VRATA + Vector3.new(2.5, 0, 0) else VCHOD) * CFrame.new(0, (if uvnitr then 8.6 else 5.5) + 0.8 * math.sin(c.cas * 4), 0) * CFrame.Angles(0, c.cas * 1.4, 0))
	-- Cesta po zemi se kresli jen na rovine (z terasy ani z more by nesedela). Dvur je otevreny, vede do nej primo.
	local od, kam = Vector3.new(mistne.X, 0.12, mistne.Z), konec + Vector3.new(0, 0.12, 0)
	local cesta = kam - od
	local delka = cesta.Magnitude
	local jde = delka > 1 and mistne.Z < Obrys.TERASY[1].z and mistne.Z > -Config.OSTROV.SPAWN_OD_STREDU - 5 and mistne.Y > -1 and mistne.Y < 14 and delka < 70
	for i, s in c.sipky do
		local kde = (i - 1) * ROZESTUP + (c.cas * BEH) % ROZESTUP + 2.2
		local videt = jde and kde < delka
		local prusvitnost = if videt then 0.15 + 0.6 * math.clamp(1 - (kde - 1.5) / 2, 0, 1) else 1
		Smerovka.pruhlednost(s, prusvitnost)
		if videt then
			local bod = od + cesta.Unit * kde
			s:PivotTo(c.povrch * CFrame.lookAt(bod, bod + cesta.Unit))
		end
	end
end

local function hlidatCil()
	local postava = hrac.Character
	local s = stav
	-- Jen u prvniho vejce a prvnich kroku: dal uz hrac cestu k vezi zna (autor 24. 12.)
	local chci = s ~= nil and (s.startHotov == false or Odemceni.prvniKroky()) and postava ~= nil and postava:FindFirstChild("CarriedEgg") ~= nil and Sceny.jsemDoma() and volneHnizdo(s)
	if not chci then
		schovatCil()
	elseif not cil then
		local povrch = povrchOstrova()
		local ja = koren()
		if povrch and ja and (ja.Position - (povrch * CFrame.new(VRATA)).Position).Magnitude < DOHLED then
			ukazatCil(povrch)
		end
	end
end

-- Prvni krok hry je hotovy: vejce dosedlo do hnizda na vezi
local function oslava()
	local povrch = povrchOstrova()
	if not povrch or not Sceny.jsemDoma() then
		return
	end
	local vrch = (povrch * CFrame.new(Config.HRAD.X, 22, Config.HRAD.Z)).Position
	Zvuky.hrat("vyhra", 1.25)
	Sceny.sloup(workspace, vrch - Vector3.new(0, 3, 0), 7, 46, Sceny.ZLATA, 1.1)
	for i, barva in { Sceny.ZLATA, Styl.TYRKYS, Color3.fromRGB(255, 122, 168) } do
		task.delay((i - 1) * 0.16, Sceny.castice, "FirstEggHome", vrch, {
			barva = barva, pocet = 26, velikost = 1.1, rychlost = NumberRange.new(16, 34),
			zivot = NumberRange.new(1, 1.8), rozptyl = 55, tiha = 34, brzda = 0.6,
		})
	end
end

function Prilet.start()
	Sit.zprava("Stav").OnClientEvent:Connect(function(novy: Stav)
		if typeof(novy) == "table" then
			local bylo = stav
			stav = novy
			if bylo and bylo.startHotov == false and novy.startHotov and novy.lihen then
				oslava()
			end
		end
	end)
	task.spawn(function()
		local ok, chyba = pcall(uvod)
		if not ok then
			warn("[Prilet]", chyba)
			Uvod.otevrit()
		end
	end)
	local od = 0
	RunService.PreRender:Connect(function(dt: number)
		od += dt
		if od >= 0.25 then
			od = 0
			hlidatCil()
		end
		krokCile(math.min(dt, 0.1))
	end)
end

return Prilet
