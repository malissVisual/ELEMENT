--!strict
-- Zakopane poklady (prototyp, pravidla v Shared.Poklady). Server losuje kusy mapy, vybira misto pro X, meri dobu
-- kopani a rozhoduje o odmene. Vzhled udalosti hraje Controllers/Poklady podle zpravy "Poklad".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Pravidla = require(ReplicatedStorage.Shared.Poklady)
local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Poklady = {}
local rgb = Color3.fromRGB
local nahoda = Random.new()
local OD_STREDU = 4.2 -- kde se stoji pri dalsim kroku

local zacatek: { [Player]: number } = {} -- odkdy hrac drzi vyzvu
local plno: { [Player]: number } = {} -- kdy se pro X naposled nenaslo misto (hledani je drahe, chvili se neopakuje)
local ZNOVU = 5

local KRIZENCI: { Druhy.Druh } = {}
for _, id in Druhy.PORADI do
	local druh = Druhy.najit(id)
	if druh and not druh.cenaVejce then
		table.insert(KRIZENCI, druh)
	end
end

local function pustit(hrac: Player)
	local postava = hrac.Character
	if postava then
		postava:SetAttribute("Nastroj", nil)
		postava:SetAttribute("PraceCil", nil)
	end
end

-- Truhla je venku: odmena podle vydelku hrace, vejce jen do volneho hnizda
local function otevrit(hrac: Player, data: Data.DataHrace, misto: CFrame)
	local p = data.poklad
	p.o, p.x, p.z, p.krok = nil, nil, nil, 0
	p.nalezeno += 1
	local zlato = math.clamp(math.floor(Pravidla.prijem(data.tvorove) * Pravidla.MINUT / 10) * 10, Pravidla.ZLATO_OD, Pravidla.ZLATO_DO)
	local gemy = nahoda:NextInteger(Pravidla.GEMY_OD, Pravidla.GEMY_DO)
	local vejce: string? = nil
	if nahoda:NextNumber() < Pravidla.SANCE_VEJCE then
		local druh = KRIZENCI[nahoda:NextInteger(1, #KRIZENCI)]
		if Tvorove.datVejce(hrac, data, druh, true) then
			vejce = druh.id
		else
			gemy += Pravidla.GEMY_MISTO_VEJCE
		end
	end
	Data.pridatZlato(hrac, zlato)
	Data.pridatGemy(hrac, gemy)
	Data.zmeneno(hrac)
	Sit.zprava("Poklad"):FireAllClients({ akce = "truhla", majitel = hrac.UserId, misto = misto, zlato = zlato, gemy = gemy, vejce = vejce })
	Tvorove.obnovit(hrac)
end

-- Kde se kope dal: jina strana diry, kam se da dojit (nil = odkudkoli)
local function dalsiStrana(model: Model, stred: Vector3, hrac: Player): Vector3?
	local postava = hrac.Character
	if not postava then
		return nil
	end
	local od = postava:GetPivot().Position - stred
	local paprsek = RaycastParams.new()
	paprsek.FilterDescendantsInstances = { model, postava }
	paprsek.RespectCanCollide = true
	local telo = OverlapParams.new()
	telo.FilterDescendantsInstances = { model, postava }
	telo.RespectCanCollide = true
	for _, posun in { 120, 150, 90, 180, 210, 240, 60 } do
		local a = math.atan2(od.Z, od.X) + math.rad(posun)
		local bod = stred + Vector3.new(math.cos(a), 0, math.sin(a)) * OD_STREDU
		local zem = workspace:Raycast(bod + Vector3.new(0, 5, 0), Vector3.new(0, -8, 0), paprsek)
		if zem and math.abs(zem.Position.Y - stred.Y) < 1.2 and #workspace:GetPartBoundsInBox(CFrame.new(zem.Position + Vector3.new(0, 3.2, 0)), Vector3.new(1.8, 4.6, 1.8), telo) == 0 then
			return zem.Position
		end
	end
	return nil
end

local function dil(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3)
	local p = Studs.dil(rodic, jmeno, cf, velikost, barva)
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
end

-- Hlina, na ni cervene X, nebo po prvnim kroku cim dal vetsi a tmavsi jama s hromadkami kolem
local function vzhled(model: Model, m: CFrame, krok: number)
	local stare = model:FindFirstChild("Look")
	if stare then
		stare:Destroy()
	end
	local v = Instance.new("Folder")
	v.Name = "Look"
	dil(v, "Dirt", m * CFrame.new(0, 0.1, 0), Vector3.new(6, 0.24, 6), rgb(198, 160, 104))
	if krok == 0 then
		for i, uhel in { 45, -45 } do
			dil(v, "X", m * CFrame.new(0, 0.3 + i * 0.03, 0) * CFrame.Angles(0, math.rad(uhel), 0), Vector3.new(6, 0.3, 1.2), rgb(224, 58, 50))
		end
	else
		local s = 1.8 + krok * 1.1
		dil(v, "Hole", m * CFrame.new(0, 0.18, 0), Vector3.new(s, 0.24, s), rgb(72, 48, 34):Lerp(rgb(24, 16, 14), (krok - 1) * 0.7))
		for i = 0, 3 do
			local h = 0.35 + krok * 0.3 + (i % 2) * 0.2
			dil(v, "Pile", m * CFrame.Angles(0, math.rad(45 + i * 90), 0) * CFrame.new(0, h / 2 + 0.1, s * 0.75 + 0.4), Vector3.new(1.4 + krok * 0.3, h, 1.2), rgb(124, 86, 56))
		end
	end
	v.Parent = model
end

local function postavitX(ostrov: Ostrovy.Ostrov, m: CFrame, krokNaZacatku: number)
	local majitel = ostrov.vlastnik
	local model = Instance.new("Model")
	model.Name = Pravidla.MODEL
	model.WorldPivot = m
	model:SetAttribute("Majitel", majitel.UserId)
	model:SetAttribute("Krok", krokNaZacatku) -- kruh dalsi strany a odletujici hlina: Controllers/Znacky
	vzhled(model, m, krokNaZacatku)

	-- Vysoky mekky sloup svetla a napis, at je X videt pres cely ostrov
	local kotva = Instance.new("Part")
	kotva.Name = "Light"
	kotva.Anchored, kotva.CanCollide, kotva.CanQuery, kotva.CanTouch = true, false, false, false
	kotva.Transparency = 1
	kotva.Size = Vector3.one
	kotva.CFrame = m
	local dole, nahore = Instance.new("Attachment"), Instance.new("Attachment")
	nahore.Position = Vector3.new(0, 80, 0)
	dole.Parent, nahore.Parent = kotva, kotva
	local paprsek = Instance.new("Beam")
	paprsek.Attachment0, paprsek.Attachment1 = dole, nahore
	paprsek.Width0, paprsek.Width1 = 3.4, 6
	paprsek.FaceCamera = true
	paprsek.LightEmission, paprsek.LightInfluence = 0.8, 0
	paprsek.Color = ColorSequence.new(rgb(255, 214, 90))
	paprsek.Transparency = NumberSequence.new(0.45, 1)
	paprsek.Parent = kotva
	local tabule = Instance.new("BillboardGui")
	tabule.Size = UDim2.fromScale(9, 1.8)
	tabule.StudsOffset = Vector3.new(0, 5.5, 0)
	tabule.MaxDistance = 90
	local napis = Instance.new("TextLabel")
	napis.Size = UDim2.fromScale(1, 1)
	napis.BackgroundTransparency = 1
	napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
	napis.TextScaled = true
	napis.TextColor3 = rgb(255, 223, 75)
	napis.TextStrokeColor3 = rgb(20, 32, 57)
	napis.TextStrokeTransparency = 0
	napis.Text = Texty.POKLADY.tady
	napis.Parent = tabule
	tabule.Parent = kotva
	kotva.Parent = model

	-- Stitek prekazky: Znacky u nej ukazou lopatu a kruh "Now this side!", vyzvy budov s nim pocitaji
	local zasah = Instance.new("Part")
	zasah.Name = "Hit"
	zasah.Anchored, zasah.CanCollide, zasah.CanQuery, zasah.CanTouch = true, false, false, false
	zasah.Transparency = 1
	zasah.Size = Vector3.one * 2
	zasah.CFrame = m * CFrame.new(0, 2, 0)
	zasah:SetAttribute("Nastroj", "lopata")
	zasah:AddTag(Prekazky.STITEK)
	local vyzva = Instance.new("ProximityPrompt")
	vyzva.Name = "Work"
	vyzva.ActionText = Texty.PRACE.lopata
	vyzva.ObjectText = Texty.krokPrace(Texty.POKLADY.truhla, krokNaZacatku + 1, Pravidla.KROKU)
	vyzva.HoldDuration = Pravidla.DOBA
	vyzva.MaxActivationDistance = 8
	vyzva.RequiresLineOfSight = false
	vyzva:SetAttribute("Majitel", majitel.UserId)
	vyzva:AddTag("OwnerPrompt") -- hostovi se vyzva schova (Controllers/Naradi)
	vyzva.Parent = zasah
	zasah.Parent = model

	vyzva.PromptButtonHoldBegan:Connect(function(kdo: Player)
		local postava = kdo.Character
		if kdo == majitel and postava then
			zacatek[kdo] = os.clock()
			postava:SetAttribute("PraceCil", m.Position)
			postava:SetAttribute("Nastroj", "lopata")
		end
	end)
	vyzva.PromptButtonHoldEnded:Connect(pustit)
	vyzva.Triggered:Connect(function(kdo: Player)
		local od = zacatek[kdo]
		zacatek[kdo] = nil
		pustit(kdo)
		local data = Data.data(kdo)
		local postava = kdo.Character
		if kdo ~= majitel or not od or os.clock() - od < Pravidla.DOBA - 0.35 or not data or not data.poklad.x or not postava or not model.Parent then
			return
		end
		if (postava:GetPivot().Position - zasah.Position).Magnitude > vyzva.MaxActivationDistance + 4 then
			return
		end
		local krok = data.poklad.krok + 1
		if krok >= Pravidla.KROKU then
			otevrit(kdo, data, m)
			return
		end
		data.poklad.krok = krok
		Data.zmeneno(kdo)
		vzhled(model, m, krok)
		local kam = dalsiStrana(model, m.Position, kdo)
		zasah.CFrame = CFrame.new((kam or m.Position) + Vector3.new(0, 2, 0))
		zasah:SetAttribute("Misto", kam)
		vyzva.MaxActivationDistance = if kam then 4.5 else 8
		vyzva.ObjectText = Texty.krokPrace(Texty.POKLADY.truhla, krok + 1, Pravidla.KROKU)
		model:SetAttribute("Krok", krok)
	end)
	model.Parent = ostrov.obsah
end

-- Vola se po kazde zmene ostrova: slozi mapu ze tri kusu, a kdyz hrac X zastavi, presune ho jinam.
-- Kdyz se X nikam nevejde, zustane zapsane na starem miste a jen se nekresli: vrati se, az bude kde kopat.
-- Kusy dalsi mapy (p.kusy) se pritom nemeni.
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local p = data.poklad
	local stary = ostrov.obsah:FindFirstChild(Pravidla.MODEL)
	local hledat = os.clock() - (plno[ostrov.vlastnik] or -ZNOVU) >= ZNOVU
	local videt = p.x ~= nil
	if p.x and p.z and p.o and not Poklady.plati(data, p.o, p.x, p.z) then
		local o, x, z = nil :: number?, nil :: number?, nil :: number?
		if hledat then
			o, x, z = Pravidla.misto(data :: any, nahoda)
		end
		if o then
			p.o, p.x, p.z, p.krok = o, x, z, 0
			Data.zmeneno(ostrov.vlastnik)
			if not stary then -- X chvili nebylo videt: hrac se dozvi, kde je ted
				Sit.zprava("Poklad"):FireClient(ostrov.vlastnik, { akce = "mapa", ostrov = Config.OSTROVY[o].jmeno })
			end
		else
			videt = false
			if hledat then
				plno[ostrov.vlastnik] = os.clock()
			end
		end
	elseif not p.x and p.kusy >= Pravidla.KUSU and hledat then
		local o, x, z = Pravidla.misto(data :: any, nahoda)
		if o then
			p.o, p.x, p.z, p.krok, p.kusy = o, x, z, 0, 0
			videt = true
			Data.zmeneno(ostrov.vlastnik)
			Sit.zprava("Poklad"):FireClient(ostrov.vlastnik, { akce = "mapa", ostrov = Config.OSTROVY[o].jmeno })
		else
			plno[ostrov.vlastnik] = os.clock()
		end
	end
	local podpis = if videt then `{p.o},{p.x},{p.z}` else ""
	if stary then
		if stary:GetAttribute("Podpis") == podpis then
			return
		end
		stary:Destroy()
	end
	if videt and p.o and p.x and p.z then
		postavitX(ostrov, Stavby.svet(ostrov.povrch, p.o, p.x, p.z), p.krok)
		local novy = ostrov.obsah:FindFirstChild(Pravidla.MODEL)
		if novy then
			novy:SetAttribute("Podpis", podpis)
		end
	end
end

function Poklady.plati(data: Data.DataHrace, o: number, x: number, z: number): boolean
	return Pravidla.volne(data :: any, o, x, z, 6)
end

-- Hrac opravdu dokoncil prekazku (vola Systems/Uklid): losuje se kus mapy. Kus patri tomu, kdo pracoval.
function Poklady.odklizeno(hrac: Player, misto: Vector3)
	local data = Data.data(hrac)
	if not Config.PROTOTYP.POKLADY or not data then
		return
	end
	local p = data.poklad
	if p.kusy >= Pravidla.KUSU then
		return -- ma celou dalsi mapu, nejdriv vykope X, ktere uz lezi
	end
	p.bez += 1
	local jiste = if p.nalezeno == 0 and p.kusy == 0 and not p.x then Pravidla.JISTE_PRVNI else Pravidla.JISTE
	if p.bez < jiste and nahoda:NextNumber() >= Pravidla.SANCE then
		Data.zmeneno(hrac)
		return
	end
	p.bez = 0
	p.kusy += 1
	Data.zmeneno(hrac)
	Sit.zprava("Poklad"):FireAllClients({ akce = "kus", majitel = hrac.UserId, misto = misto, kusy = p.kusy })
	if p.kusy >= Pravidla.KUSU then
		task.delay(2.2, function() -- az kus doleti k hraci
			if hrac.Parent then
				Tvorove.obnovit(hrac)
			end
		end)
	end
end

-- Jen Studio (zkusebni nabidka): tri kusy naraz, tedy nove X
function Poklady.zkusebne(hrac: Player)
	local data = Data.data(hrac)
	if not RunService:IsStudio() or not Config.PROTOTYP.POKLADY or not data then
		return
	end
	local p = data.poklad
	p.o, p.x, p.z, p.krok, p.kusy = nil, nil, nil, 0, Pravidla.KUSU
	Tvorove.obnovit(hrac)
end

function Poklady.start()
	if not Config.PROTOTYP.POKLADY then
		return
	end
	Tvorove.pridatStavitele(postavit)
	game:GetService("Players").PlayerRemoving:Connect(function(hrac: Player)
		zacatek[hrac] = nil
		plno[hrac] = nil
	end)
end

return Poklady
