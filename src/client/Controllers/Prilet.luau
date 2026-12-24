--!strict
-- Prvni minuta hry (24. 12.): novy hrac ma hned videt, kam prijel a co ma delat.
--   prilet  jednou za pripojeni, dokud nema prvni vejce: kamera (Sceny.film, asi 5 s) prileti od more,
--           ukaze ostrov, hnizdo na vezi a slepici dvorek, kde je zakopane prvni vejce
--   cil     kdyz hrac nese vejce (postava ma CarriedEgg) a veze je blizko: nad branou veze poskakuje
--           velka zlata sipka, v brane stoji svetelny sloup a po zemi k ni bezi zlate sipky
--   hotovo  prvni vejce lezi v hnizde: z veze vyslehne svetlo a hvezdicky
-- Vsechno je jen na pohled a jen u tohoto hrace. Vejce vydava i prijima server (Systems/Start).
-- Mistni dily lezi ve slozce workspace.EggGoal a zmizi, jakmile je vejce v hnizde.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Dvur = require(ReplicatedStorage.Shared.Dvur)
local Obrys = require(ReplicatedStorage.Shared.Obrys)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Sceny = require(script.Parent.Parent.Sceny)
local Smerovka = require(script.Parent.Parent.Smerovka)
local Styl = require(script.Parent.Parent.Styl)
local Zvuky = require(script.Parent.Zvuky)

local Prilet = {}

local hrac = Players.LocalPlayer

-- Prilet (sekundy)
local LET = 3.7 -- kamera doletela k dvorku
local KONEC = 5.2
local NAPIS_OSTROV = 0.5
local NAPIS_CIL = 3.1
local POLE = 62
local CEKANI = 25 -- kdyz se do te doby prilet nespusti (jina scena, stavba), uz neprijde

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

local function prilet(povrch: CFrame)
	local dvorek = Stavby.DVOREK
	local function bod(x: number, y: number, z: number): Vector3
		return (povrch * CFrame.new(x, y, z)).Position
	end
	-- Od more obloukem az sikmo za zada postavy, ktera stoji u mola celem k vejcim
	local body = {
		bod(46, 44, -178),
		bod(30, 34, -130),
		bod(22, 26, -74),
		bod(dvorek.x - 9, 12, dvorek.z - 17), -- sikma nad slepicim dvorkem
	}
	local cile = {
		bod(0, 6, 10),
		bod(0, 14, -30),
		bod(Config.HRAD.X, 16, Config.HRAD.Z), -- hnizdo na vezi
		bod(dvorek.x, 1, dvorek.z),
	}
	local napsano = 0
	local f: Sceny.Film? = nil
	f = Sceny.film({
		jmeno = "ArrivalScene",
		vaha = 2,
		najezd = 0.01, -- prvni zaber je strih ze tmy
		nejdele = KONEC + 2,
		zaber = function(t: number)
			if t >= KONEC then
				return nil
			end
			if napsano == 0 and t >= NAPIS_OSTROV then
				napsano = 1
				Sceny.napsat(f, { maly = Texty.PRILET_VITEJ, velky = Config.OSTROVY[1].jmeno })
			elseif napsano == 1 and t >= NAPIS_CIL then
				napsano = 2
				Sceny.napsat(f, { velky = Texty.PRILET_CIL, barva = Sceny.ZLATA })
			end
			local u = Sceny.hladce(t / LET)
			-- Na konci se jeste pomalu priblizuje k dvorku
			local bliz = math.clamp((t - LET) / (KONEC - LET), 0, 1) * 2.5
			local kde, kam = Sceny.poCeste(body, u), Sceny.poCeste(cile, u)
			return CFrame.lookAt(kde, kam) * CFrame.new(0, 0, -bliz), POLE
		end,
	})
	Sceny.zablesk(f, 1, 0.8, Styl.INK)
end

-- Pocka, az postava stoji na ostrove a dvorek je nacteny
local function cekatNaPrilet()
	local konec: number? = nil
	while true do
		task.wait(0.2)
		if stav == nil then
			continue
		elseif not novacek() then
			return
		end
		local model = mujOstrov()
		local obsah = model and model:FindFirstChild("Obsah")
		local dil = koren()
		if not model or not obsah or not dil or not obsah:FindFirstChild("StartEggs") or not obsah:FindFirstChild("Lihen") then
			continue
		end
		local povrch = model:GetPivot()
		if (dil.Position - povrch.Position).Magnitude > Config.OSTROV.POLOMER_PLAZE + 30 then
			continue -- postava se na ostrov teprve presouva
		end
		local limit = konec or os.clock() + CEKANI
		konec = limit
		if os.clock() > limit then
			return
		end
		if Sceny.muzeFilm(2) then
			task.wait(0.35) -- Stavba mezitim nastavi prvni pohled, ke kteremu se film vrati
			if novacek() and Sceny.muzeFilm(2) then
				prilet(povrch)
				return
			end
		end
	end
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
	c.sipka:PivotTo(c.povrch * CFrame.new(if uvnitr then VRATA + Vector3.new(2.5, 0, 0) else VCHOD) * CFrame.new(0, (if uvnitr then 8.6 else 10.5) + 0.8 * math.sin(c.cas * 4), 0) * CFrame.Angles(0, c.cas * 1.4, 0))
	-- Cesta po zemi se kresli jen na rovine (z terasy ani z more by nesedela). Hrac vpravo za zidkou dvora
	-- jde nejdriv na cestu k jeho rohu a teprve potom ke vchodu.
	local od, kam = Vector3.new(mistne.X, 0.12, mistne.Z), konec + Vector3.new(0, 0.12, 0)
	if not uvnitr and mistne.X < VCHOD.X + 1 then
		kam = Vector3.new(VCHOD.X + 4, 0.12, (if mistne.Z > VCHOD.Z then Dvur.Z1 + 3 else Dvur.Z0 - 3))
	end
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
	local chci = s ~= nil and postava ~= nil and postava:FindFirstChild("CarriedEgg") ~= nil and Sceny.jsemDoma() and volneHnizdo(s)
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
	task.spawn(cekatNaPrilet)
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
