--!strict
-- Naradi v ruce (zadani autora 20. 12.): kdyz hrac odklizi prekazku, postava vytahne krumpac, sekeru
-- nebo lopatu a pracuje s ni. Jen vzhled na klientovi, pro vsechny postavy ve hre.
-- Server (Systems/Uklid) dava postave po dobu drzeni vyzvy atributy:
--   Nastroj  = "krumpac" | "sekera" | "lopata"
--   PraceCil = Vector3, kde prekazka stoji
-- O uklidu a odmene rozhoduje server, tady se nic neposila.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Prekazky = require(ReplicatedStorage.Shared.Prekazky)

local Naradi = {}

-- Jeden pracovni pohyb: uhly ve stupnich podle faze 0 az 1.
-- paze = zdvih obou pazi dopredu (0 visi, 90 pred sebe, 180 nad hlavu), predklon a otoceni trupu.
type Poza = { paze: number, predklon: number, otoceni: number }
type Pohyb = {
	doba: number, -- sekund na jeden uder
	uder: number, -- faze, kdy naradi dopadne
	klice: { { t: number, poza: Poza } }, -- prvni klic ma t = 0, posledni t = 1 a stejnou pozu
	barva: Color3, -- co odletuje
	vyska: number, -- rychlost zvuku uderu
}

local POHYBY: { [string]: Pohyb } = {
	-- Krumpac: velky naprah nad hlavu a prudky uder dolu
	krumpac = {
		doba = 0.95,
		uder = 0.62,
		klice = {
			{ t = 0, poza = { paze = 55, predklon = 12, otoceni = 0 } },
			{ t = 0.45, poza = { paze = 168, predklon = -10, otoceni = 0 } },
			{ t = 0.62, poza = { paze = 42, predklon = 26, otoceni = 0 } },
			{ t = 0.78, poza = { paze = 50, predklon = 18, otoceni = 0 } },
			{ t = 1, poza = { paze = 55, predklon = 12, otoceni = 0 } },
		},
		barva = Color3.fromRGB(140, 144, 152),
		vyska = 0.75,
	},
	-- Sekera: naprah pres rameno a sek sikmo do kmene
	sekera = {
		doba = 0.85,
		uder = 0.58,
		klice = {
			{ t = 0, poza = { paze = 80, predklon = 6, otoceni = -12 } },
			{ t = 0.4, poza = { paze = 138, predklon = -4, otoceni = 52 } },
			{ t = 0.58, poza = { paze = 66, predklon = 14, otoceni = -30 } },
			{ t = 0.75, poza = { paze = 72, predklon = 10, otoceni = -22 } },
			{ t = 1, poza = { paze = 80, predklon = 6, otoceni = -12 } },
		},
		barva = Color3.fromRGB(214, 176, 120),
		vyska = 1.05,
	},
	-- Lopata: zapichnout, zaprit se a odhodit hlinu stranou
	lopata = {
		doba = 1.25,
		uder = 0.3,
		klice = {
			{ t = 0, poza = { paze = 70, predklon = 8, otoceni = 0 } },
			{ t = 0.3, poza = { paze = 30, predklon = 34, otoceni = 0 } },
			{ t = 0.48, poza = { paze = 36, predklon = 30, otoceni = 0 } },
			{ t = 0.72, poza = { paze = 104, predklon = 2, otoceni = -55 } },
			{ t = 1, poza = { paze = 70, predklon = 8, otoceni = 0 } },
		},
		barva = Color3.fromRGB(120, 84, 54),
		vyska = 0.5,
	},
}

local NASTUP = 0.28 -- sekund, nez postava naradi vytahne a zaujme postoj
local UKLID = 0.2 -- sekund, nez ho zase schova
local ZAPESTI = CFrame.Angles(math.rad(-70), 0, 0) -- naklon naradi v ruce: pri uderu miri hlavou dolu pred postavu
local ZVUK = "rbxassetid://12221976"
local DOHLED = 160 -- z vetsi dalky ulomky ani zvuk nedelame

type Prace = {
	nastroj: string,
	model: Model,
	zacatek: number,
	konec: number?, -- os.clock(), kdy hrac prestal (naradi se jeste chvili schovava)
	minulaFaze: number,
	cil: Vector3,
}

local prace: { [Model]: Prace } = {}
local nahoda = Random.new()

local function hladce(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

local function poza(pohyb: Pohyb, faze: number): Poza
	local klice = pohyb.klice
	for i = 1, #klice - 1 do
		local a, b = klice[i], klice[i + 1]
		if faze <= b.t then
			local u = hladce((faze - a.t) / math.max(0.001, b.t - a.t))
			return {
				paze = a.poza.paze + (b.poza.paze - a.poza.paze) * u,
				predklon = a.poza.predklon + (b.poza.predklon - a.poza.predklon) * u,
				otoceni = a.poza.otoceni + (b.poza.otoceni - a.poza.otoceni) * u,
			}
		end
	end
	return klice[#klice].poza
end

-- Kloub postavy. Postavy R15 maji od roku 2026 klouby AnimationConstraint, starsi a R6 Motor6D.
-- Oba maji Transform, ktery animace kazdy snimek prepise.
type Kloub = Motor6D | AnimationConstraint

local function kloub(postava: Model, dil: string, jmeno: string): Kloub?
	local cast = postava:FindFirstChild(dil)
	local motor = cast and cast:FindFirstChild(jmeno)
	if motor and (motor:IsA("Motor6D") or motor:IsA("AnimationConstraint")) then
		return motor
	end
	return nil
end

-- Nastavi klouby postavy. vaha 0 = jak je hraje animace postavy, 1 = pracovni poza.
local function nastavit(postava: Model, p: Poza, vaha: number)
	local paze = math.rad(p.paze)
	local predklon = math.rad(p.predklon)
	local otoceni = math.rad(p.otoceni)
	local pas = kloub(postava, "UpperTorso", "Waist")
	if pas then
		-- R15: paze se zvedaji kolem osy X, trup se predklani a otaci v pase
		pas.Transform = pas.Transform:Lerp(CFrame.Angles(-predklon, otoceni, 0), vaha)
		local prava = kloub(postava, "RightUpperArm", "RightShoulder")
		local leva = kloub(postava, "LeftUpperArm", "LeftShoulder")
		if prava then
			prava.Transform = prava.Transform:Lerp(CFrame.Angles(paze, 0, math.rad(-12)), vaha)
		end
		if leva then
			leva.Transform = leva.Transform:Lerp(CFrame.Angles(paze, 0, math.rad(22)), vaha)
		end
		for _, jmeno in { "Right", "Left" } do
			local loket = kloub(postava, jmeno .. "LowerArm", jmeno .. "Elbow")
			if loket then
				loket.Transform = loket.Transform:Lerp(CFrame.Angles(math.rad(18), 0, 0), vaha)
			end
		end
		return
	end
	-- R6: ramena maji osu otoceni v Z a kazde na opacnou stranu
	local prava = kloub(postava, "Torso", "Right Shoulder")
	local leva = kloub(postava, "Torso", "Left Shoulder")
	if prava then
		prava.Transform = prava.Transform:Lerp(CFrame.Angles(0, 0, paze), vaha)
	end
	if leva then
		leva.Transform = leva.Transform:Lerp(CFrame.Angles(0, 0, -paze), vaha)
	end
end

-- Kde postava naradi drzi
local function ruka(postava: Model): CFrame?
	local dlan = postava:FindFirstChild("RightHand")
	if dlan and dlan:IsA("BasePart") then
		return dlan.CFrame
	end
	local pazeR6 = postava:FindFirstChild("Right Arm")
	if pazeR6 and pazeR6:IsA("BasePart") then
		return pazeR6.CFrame * CFrame.new(0, -1, 0)
	end
	return nil
end

-- Prekazka, na ktere se pracuje (model Junk_<n> nejbliz cili)
local function prekazka(cil: Vector3): Model?
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if not ostrovy then
		return nil
	end
	for _, ostrov in ostrovy:GetChildren() do
		local obsah = ostrov:FindFirstChild("Obsah")
		local zony = obsah and obsah:FindFirstChild("Zones")
		if not zony then
			continue
		end
		for _, zona in zony:GetChildren() do
			for _, vec in zona:GetChildren() do
				if vec:IsA("Model") and string.sub(vec.Name, 1, 5) == "Junk_" and (vec:GetPivot().Position - cil).Magnitude < 1.5 then
					return vec
				end
			end
		end
	end
	return nil
end

-- Uder: prekazka se otrese, odleti par kousku a ozve se tuknuti
local function uder(p: Prace, pohyb: Pohyb)
	local kde = p.cil + Vector3.new(0, 1.6, 0)
	local kamera = workspace.CurrentCamera
	if kamera and (kamera.CFrame.Position - kde).Magnitude > DOHLED then
		return -- daleko od nas: usetrime dily i zvuk
	end
	for _ = 1, 5 do
		local kousek = Instance.new("Part")
		kousek.Name = "Chip"
		kousek.Size = Vector3.one * nahoda:NextNumber(0.3, 0.6)
		kousek.Color = pohyb.barva
		kousek.Material = Enum.Material.SmoothPlastic
		kousek.CanCollide = false
		kousek.CanQuery = false
		kousek.CanTouch = false
		kousek.CastShadow = false
		kousek.Position = kde + Vector3.new(nahoda:NextNumber(-1, 1), nahoda:NextNumber(0, 1), nahoda:NextNumber(-1, 1))
		kousek.AssemblyLinearVelocity = Vector3.new(nahoda:NextNumber(-9, 9), nahoda:NextNumber(12, 22), nahoda:NextNumber(-9, 9))
		kousek.AssemblyAngularVelocity = Vector3.new(nahoda:NextNumber(-12, 12), nahoda:NextNumber(-12, 12), nahoda:NextNumber(-12, 12))
		kousek.Parent = workspace
		Debris:AddItem(kousek, 0.7)
	end
	local kotva = Instance.new("Part")
	kotva.Name = "ToolHit"
	kotva.Anchored = true
	kotva.CanCollide = false
	kotva.CanQuery = false
	kotva.CanTouch = false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.Position = kde
	local zvuk = Instance.new("Sound")
	zvuk.SoundId = ZVUK
	zvuk.Volume = 0.5
	zvuk.PlaybackSpeed = pohyb.vyska * nahoda:NextNumber(0.92, 1.08)
	zvuk.RollOffMaxDistance = 90
	zvuk.Parent = kotva
	kotva.Parent = workspace
	zvuk:Play()
	Debris:AddItem(kotva, 1)
	-- Otres jen u nas: model patri serveru a my ho hned vratime na misto
	local vec = prekazka(p.cil)
	if vec then
		local puvodni = vec:GetPivot()
		local krokPred = vec:GetAttribute("Krok")
		task.spawn(function()
			for i = 1, 4 do
				if not vec.Parent or vec:GetAttribute("Krok") ~= krokPred then
					return -- krok je hotovy: server uz prekazku zmensil nebo naklonil
				end
				local sila = (5 - i) * 0.02
				vec:PivotTo(puvodni * CFrame.Angles(nahoda:NextNumber(-sila, sila), 0, nahoda:NextNumber(-sila, sila)))
				task.wait(0.03)
			end
			if vec.Parent and vec:GetAttribute("Krok") == krokPred then
				vec:PivotTo(puvodni)
			end
		end)
	end
end

local function schovat(postava: Model, p: Prace)
	p.model:Destroy()
	prace[postava] = nil
	if postava == Players.LocalPlayer.Character then
		local clovek = postava:FindFirstChildOfClass("Humanoid")
		if clovek then
			clovek.AutoRotate = true
		end
	end
end

-- Pred fyzikou: animace postavy uz klouby nastavila, my je pro tento snimek prepiseme pracovni pozou
local function krok()
	local ted = os.clock()
	for _, hrac in Players:GetPlayers() do
		local postava = hrac.Character
		if not postava then
			continue
		end
		local nastroj = postava:GetAttribute("Nastroj")
		local cil = postava:GetAttribute("PraceCil")
		local stara: Prace? = prace[postava]
		local pohyb = if typeof(nastroj) == "string" then POHYBY[nastroj] else nil
		if pohyb and typeof(nastroj) == "string" and typeof(cil) == "Vector3" then
			if stara and (stara.nastroj ~= nastroj or stara.konec) then
				schovat(postava, stara)
				stara = nil
			end
			if stara then
				stara.cil = cil
			else
				local model = Prekazky.naradi(nastroj :: any)
				model.Parent = workspace -- mimo postavu: ukotvene dily do ni nepatri
				local nova: Prace = { nastroj = nastroj, model = model, zacatek = ted, minulaFaze = 0, cil = cil }
				prace[postava] = nova
				stara = nova
			end
		elseif stara and not stara.konec then
			stara.konec = ted
		end
		if not stara then
			continue
		end
		local p: Prace = stara
		local jeho = POHYBY[p.nastroj]
		local konec = p.konec
		if konec and ted - konec >= UKLID then
			schovat(postava, p)
			continue
		end
		local vek = ted - p.zacatek
		local vaha = hladce(vek / NASTUP) * (if konec then 1 - hladce((ted - konec) / UKLID) else 1)
		local faze = if vek < NASTUP then 0 else ((vek - NASTUP) / jeho.doba) % 1
		nastavit(postava, poza(jeho, faze), vaha)
		if not konec and vek >= NASTUP and p.minulaFaze < jeho.uder and faze >= jeho.uder then
			uder(p, jeho)
		end
		p.minulaFaze = faze
		-- Vlastni postava se otoci celem k prekazce (ostatni otaci jejich klient)
		if hrac == Players.LocalPlayer and not konec then
			local koren = postava:FindFirstChild("HumanoidRootPart")
			local clovek = postava:FindFirstChildOfClass("Humanoid")
			if koren and koren:IsA("BasePart") and clovek then
				clovek.AutoRotate = false
				local smer = Vector3.new(p.cil.X - koren.Position.X, 0, p.cil.Z - koren.Position.Z)
				if smer.Magnitude > 0.5 then
					local chci = CFrame.lookAt(koren.Position, koren.Position + smer)
					koren.CFrame = koren.CFrame:Lerp(chci, 0.25)
				end
			end
		end
	end
	-- Postavy, ktere zmizely (odchod, respawn)
	for postava, p in prace do
		if not postava.Parent then
			p.model:Destroy()
			prace[postava] = nil
		end
	end
end

-- Pred vykreslenim: naradi se drzi ruky (dily jsou ukotvene, bez fyziky)
local function drzet()
	for postava, p in prace do
		local dlan = ruka(postava)
		if dlan then
			p.model:PivotTo(dlan * ZAPESTI)
		end
	end
end

-- Vyzvu ke koupi parcely nebo useku mostu ma videt jen majitel ostrova (server by koupi hosta stejne
-- odmitl). Schova se hned, jak hostovi dorazi (stitek OwnerPrompt), ne az ve chvili, kdy by se ukazala.
local function skrytCizi(vyzva: Instance)
	if not vyzva:IsA("ProximityPrompt") then
		return
	end
	local majitel = vyzva:GetAttribute("Majitel")
	if typeof(majitel) == "number" and majitel ~= Players.LocalPlayer.UserId then
		vyzva.Enabled = false
	end
end

-- U dveri vlastni veze, areny a chovny ma prednost vyzva budovy pred vyzvou uklidu. Roblox z vyzev na stejne
-- klavese ukaze jen jednu a vybira podle pohledu kamery, ne podle vzdalenosti: s prekazkou vedle dveri by hrac
-- misto Breed videl Dig. Proto se vyzvy uklidu v dosahu mistne vypinaji a po odchodu zase zapinaji:
--   kdo stoji do U_DVERI studu od dveri, tomu vsechny;
--   kdo stoji dal, ale jeste v dosahu vyzvy budovy (arena 10 studu), tomu ty, ke kterym ma dal nez ke dverim.
-- Plati tedy "bliz vyhrava": u prekazky, ktera lezi bliz nez dvere, zustava vyzva uklidu.
-- Uklid to nerozbije: o par kroku dal od dveri jde prekazka odklidit jako vzdy.
-- Vyzva, kterou hrac prave drzi, se nevypina. Server o tom nevi a nic se neposila.
local DVERE = { { "Lihen", "NestDoor" }, { "Arena", "ArenaDoor" }, { "BreedingDen", "DenDoor" }, { "TrainingDojo", "DojoDoor" } }
local U_DVERI = 6
local potlacene: { [ProximityPrompt]: boolean } = {}
local drzena: ProximityPrompt? = nil

-- Jak daleko jsou nejblizsi dvere vlastni budovy, jejichz vyzva je zapnuta a v dosahu (nil = zadne)
local function dvereVDosahu(kde: Vector3): number?
	local cislo = Players.LocalPlayer:GetAttribute("Ostrov")
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if typeof(cislo) ~= "number" or not ostrovy then
		return nil
	end
	local ostrov = ostrovy:FindFirstChild("Ostrov_" .. cislo)
	local obsah = ostrov and ostrov:FindFirstChild("Obsah")
	if not obsah then
		return nil
	end
	local nejbliz: number? = nil
	for _, jmena in DVERE do
		local budova = obsah:FindFirstChild(jmena[1])
		local dil = budova and budova:FindFirstChild(jmena[2])
		if dil and dil:IsA("BasePart") then
			local vyzva = dil:FindFirstChildWhichIsA("ProximityPrompt", true) -- u veze visi na kotve v dilu
			local daleko = (dil.Position - kde).Magnitude
			if vyzva and vyzva.Enabled and daleko <= math.max(U_DVERI, vyzva.MaxActivationDistance) and (not nejbliz or daleko < nejbliz) then
				nejbliz = daleko
			end
		end
	end
	return nejbliz
end

local function prednostBudov()
	local postava = Players.LocalPlayer.Character
	local kde = if postava then postava:GetPivot().Position else nil
	local dvere = if kde then dvereVDosahu(kde) else nil
	local vypnout: { [ProximityPrompt]: boolean } = {}
	if kde and dvere then
		for _, dil in CollectionService:GetTagged(Prekazky.STITEK) do
			local vyzva = dil:FindFirstChild("Work")
			if vyzva and vyzva:IsA("ProximityPrompt") and (vyzva.Enabled or potlacene[vyzva]) and vyzva ~= drzena and dil:IsA("BasePart") then
				local daleko = (dil.Position - kde).Magnitude
				if daleko <= vyzva.MaxActivationDistance + 4 and (dvere <= U_DVERI or dvere < daleko) then
					vypnout[vyzva] = true
				end
			end
		end
	end
	for vyzva in potlacene do
		if not vypnout[vyzva] then
			if vyzva.Parent then
				vyzva.Enabled = true
			end
			potlacene[vyzva] = nil
		end
	end
	for vyzva in vypnout do
		if not potlacene[vyzva] then
			potlacene[vyzva] = true
			vyzva.Enabled = false
		end
	end
end

function Naradi.start()
	ProximityPromptService.PromptShown:Connect(skrytCizi)
	CollectionService:GetInstanceAddedSignal("OwnerPrompt"):Connect(skrytCizi)
	for _, vyzva in CollectionService:GetTagged("OwnerPrompt") do
		skrytCizi(vyzva)
	end
	ProximityPromptService.PromptButtonHoldBegan:Connect(function(vyzva: ProximityPrompt)
		drzena = vyzva
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(vyzva: ProximityPrompt)
		if drzena == vyzva then
			drzena = nil
		end
	end)
	task.spawn(function()
		while true do
			prednostBudov()
			task.wait(0.2)
		end
	end)
	RunService.PreSimulation:Connect(krok)
	RunService.PreRender:Connect(drzet)
end

return Naradi
