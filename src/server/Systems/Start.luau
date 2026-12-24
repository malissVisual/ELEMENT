--!strict
-- Zacatek hry (zadani autora 24. 12.): prvni vejce si novy hrac najde na Farmlandu. Je zahrabane v jedne z hromadek
-- hliny na slepicim dvorku. Vykope ho lopatou jako kazdou jinou vec (Systems/Kopani), kohout zakokrha a slepice
-- hrace honi. Bezpeci je dvur pred vezi (Shared.Dvur), vejce se odevzda ve vratech veze.
-- Slepice kresli a hybe jimi klient majitele (Controllers/Slepice). Kdyz hrace trikrat klovnou, klient to ohlasi
-- (zprava Slepice) a server vrati vejce do hliny: hrac muze jen prijit o to, co nese, a hned kope znovu.
-- Kdo vejce nese, je ulozeno v profilu (data.nese), takze o nej neprijde ani po odchodu.
-- Stary profil zacatek preskoci.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Dvur = require(ReplicatedStorage.Shared.Dvur)
local Prekazky = require(ReplicatedStorage.Shared.Prekazky)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Vajicko = require(ReplicatedStorage.Shared.Vajicko)
local Data = require(script.Parent.Data)
local Kopani = require(script.Parent.Kopani)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Start = {}

local NESENE = "CarriedEgg"
local MERITKO_V_RUKOU = 0.65 -- autor 20. 12.: vejce bylo v ruce moc male
local DOSAH_BRANY = Config.HRAD.PUL_HLOUBKY + 1 -- vejce se odevzda ve vratech veze
local UDERU = 2 -- uderu lopatou na jednu hromadku
local NEJVIC_KOPANI = 3 -- nejpozdeji ve treti hromadce vejce je

-- Vejce druhu jako model s jednim korenem. Dily nekoliduji a nic nevazi, aby neprekazely postave.
local function vejce(druh: Druhy.Druh, misto: CFrame, meritko: number, ukotvit: boolean): (Model, BasePart)
	local model = Vajicko.postavit(druh, misto, meritko)
	local koren: BasePart? = nil
	for _, prvek in model:GetDescendants() do
		if prvek:IsA("BasePart") then
			koren = koren or prvek
			prvek.CanCollide = false
			prvek.CanQuery = false
			prvek.CanTouch = false
			prvek.Massless = true
			prvek.Anchored = ukotvit
			if not ukotvit and prvek ~= koren then
				local svar = Instance.new("WeldConstraint")
				svar.Part0 = koren
				svar.Part1 = prvek
				svar.Parent = prvek
			end
		end
	end
	return model, koren :: BasePart
end

-- Sunda vejce z rukou (model i obe IK ovladani)
local function odlozit(hrac: Player)
	local postava = hrac.Character
	if not postava then
		return
	end
	local stare = postava:FindFirstChild(NESENE)
	if stare then
		stare:Destroy()
	end
	local humanoid = postava:FindFirstChildOfClass("Humanoid")
	if humanoid then
		for _, prvek in humanoid:GetChildren() do
			if prvek:IsA("IKControl") and prvek.Name:match("^Carry") then
				prvek:Destroy()
			end
		end
	end
end

-- Da postave vejce do naruce. Vejce je privarene pred hrudnik a obe ruce se k nemu natahnou pres IKControl
-- (funguje nad beznymi animacemi chuze i skoku). Postava R6 ruce nenatahne, vejce nese pred sebou.
local function nasadit(hrac: Player, idDruhu: string)
	local postava = hrac.Character
	local druh = Druhy.najit(idDruhu)
	if not postava or not druh then
		return
	end
	local stare = postava:FindFirstChild(NESENE)
	if stare and stare:GetAttribute("Druh") == idDruhu then
		return
	end
	odlozit(hrac)
	local humanoid = postava:FindFirstChildOfClass("Humanoid")
	local trup = postava:FindFirstChild("UpperTorso") or postava:FindFirstChild("Torso")
	if not humanoid or not trup or not trup:IsA("BasePart") then
		return
	end
	-- Spodek vejce je kousek pod stredem hrudniku, vejce pred telem
	local misto = trup.CFrame * CFrame.new(0, -1.2, -(trup.Size.Z / 2 + 0.3 + Vajicko.SIRKA / 2 * MERITKO_V_RUKOU))
	local model, koren = vejce(druh, misto, MERITKO_V_RUKOU, false)
	model.Name = NESENE
	model:SetAttribute("Druh", idDruhu)
	local svar = Instance.new("WeldConstraint")
	svar.Part0 = trup
	svar.Part1 = koren
	svar.Parent = koren

	-- Mista pro dlane: po stranach vejce, trochu pod stredem
	local stred, rozmery = model:GetBoundingBox()
	local doTrupu = trup.CFrame:ToObjectSpace(CFrame.new(stred.Position))
	for _, strana in { { jmeno = "Left", smer = -1 }, { jmeno = "Right", smer = 1 } } do
		local rameno = postava:FindFirstChild(strana.jmeno .. "UpperArm")
		local dlan = postava:FindFirstChild(strana.jmeno .. "Hand")
		if rameno and dlan and rameno:IsA("BasePart") and dlan:IsA("BasePart") then
			local uchop = Instance.new("Attachment")
			uchop.Name = strana.jmeno .. "Grip"
			uchop.Parent = koren
			uchop.WorldPosition = (trup.CFrame * doTrupu * CFrame.new(strana.smer * (rozmery.X / 2 + 0.15), -rozmery.Y * 0.12, 0)).Position
			local ik = Instance.new("IKControl")
			ik.Name = "Carry" .. strana.jmeno
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot = rameno
			ik.EndEffector = dlan
			ik.Target = uchop
			ik.SmoothTime = 0.08
			ik.Parent = humanoid
		end
	end
	model.Parent = postava
end

-- Ruce podle profilu: nese vejce, nebo nic
local function srovnat(hrac: Player, data: Data.DataHrace)
	if data.nese ~= "" then
		nasadit(hrac, data.nese)
	else
		odlozit(hrac)
	end
end

local SLOZKA = "StartEggs"
local rgb = Color3.fromRGB
local HLINA, HLINA_SVETLA, HLINA_TMAVA = rgb(126, 86, 54), rgb(152, 108, 68), rgb(88, 58, 38)
local DREVO, DREVO_SVETLE, SLAMA, STRECHA = rgb(132, 88, 54), rgb(176, 122, 76), rgb(234, 200, 104), rgb(206, 74, 62)

-- Co hrac prave hleda: druh vejce a v kolikate dalsi hromadce ho najde
local hledani: { [Player]: { druh: string, zbyva: number } } = {}
local nahoda = Random.new()

-- Hromadky na dvorku, od jeho stredu
local HROMADKY = { { -5, 3 }, { 0.5, -4 }, { 5.5, 2.5 }, { -5.5, -4.5 }, { 1, 5.5 } }

local function ozdoba(rodic: Instance, jmeno: string, cf: CFrame, velikost: Vector3, barva: Color3): Part
	local p = Studs.dil(rodic, jmeno, cf, velikost, barva)
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	return p
end

-- Hromadka hliny. krok 0 = cela, 1 = rozkopana, 2 = dira
local function nahrabat(model: Model, m: CFrame, krok: number)
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d.Name ~= "Hit" then
			d:Destroy()
		end
	end
	if krok >= UDERU then
		ozdoba(model, "Dirt", m * CFrame.new(0, 0.1, 0), Vector3.new(3, 0.2, 3), HLINA_TMAVA)
	elseif krok == 0 then
		ozdoba(model, "Hlavni", m * CFrame.new(0, 0.5, 0), Vector3.new(4, 1, 4), HLINA)
		ozdoba(model, "Dirt", m * CFrame.new(0.2, 1.35, -0.1) * CFrame.Angles(0, 0.4, 0), Vector3.new(2.8, 0.8, 2.6), HLINA_SVETLA)
		ozdoba(model, "Dirt", m * CFrame.new(-0.1, 2, 0.1) * CFrame.Angles(0, -0.3, 0), Vector3.new(1.5, 0.7, 1.4), HLINA)
	else
		ozdoba(model, "Hlavni", m * CFrame.new(0, 0.35, 0), Vector3.new(3.6, 0.7, 3.6), HLINA)
		ozdoba(model, "Dirt", m * CFrame.new(0, 0.75, 0), Vector3.new(1.8, 0.2, 1.8), HLINA_TMAVA)
	end
	for i = 1, 6 do
		local uhel = i * 1.05 + krok
		local r = 2.3 + (i % 3) * 0.4 + krok * 0.3
		ozdoba(model, "Clod", m * CFrame.new(math.cos(uhel) * r, 0.25, math.sin(uhel) * r) * CFrame.Angles(0, uhel, 0), Vector3.one * (0.5 + (i % 3) * 0.2), if i % 2 == 0 then HLINA_SVETLA else HLINA_TMAVA)
	end
end

local function vykopano(hrac: Player, model: Model)
	local data = Data.data(hrac)
	local h = hledani[hrac]
	if not data or not h or data.startHotov or data.nese ~= "" then
		return
	end
	h.zbyva -= 1
	if h.zbyva > 0 then
		model:SetAttribute("Zizaly", true) -- klient: "Just worms!"
		return
	end
	data.nese = h.druh
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function postavitHromadku(rodic: Instance, m: CFrame, i: number, majitel: Player)
	local model = Instance.new("Model")
	model.Name = "Mound_" .. i
	model.WorldPivot = m
	nahrabat(model, m, 0)
	model:SetAttribute("Krok", 0)
	model:SetAttribute("Kroku", UDERU)
	local zasah = Instance.new("Part")
	zasah.Name = "Hit"
	zasah.Anchored, zasah.CanCollide, zasah.CanQuery, zasah.CanTouch = true, false, false, false
	zasah.Transparency = 1
	zasah.Size = Vector3.one * 2
	zasah.CFrame = m * CFrame.new(0, 2, 0)
	zasah:SetAttribute("Nastroj", "lopata")
	zasah:AddTag(Prekazky.STITEK)
	local vyzva = Kopani.vyzva(zasah, {
		akce = Texty.PRACE.lopata,
		predmet = Texty.HROMADKA,
		dosah = 8,
		stred = m.Position,
		nastroj = function(): string
			return "lopata"
		end,
		smi = function(kdo: Player): boolean
			local data = Data.data(kdo)
			return kdo == majitel and data ~= nil and data.nese == ""
		end,
		uder = function(kdo: Player)
			local krok = ((model:GetAttribute("Krok") :: number?) or 0) + 1
			if krok > UDERU then
				return
			end
			model:SetAttribute("Krok", krok)
			nahrabat(model, m, krok)
			if krok == UDERU then
				zasah:Destroy()
				vykopano(kdo, model)
			end
		end,
	})
	vyzva:SetAttribute("Majitel", majitel.UserId)
	vyzva:AddTag("OwnerPrompt")
	zasah.Parent = model
	model.Parent = rodic
end

-- Slepici dvorek: slama, kurnik, nizky plutek a hromadky. Stoji tu, dokud prvni vejce neni ve vezi.
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	local hrac = ostrov.vlastnik
	srovnat(hrac, data)
	local stary = ostrov.obsah:FindFirstChild(SLOZKA)
	if data.startHotov then
		if stary then
			stary:Destroy()
		end
		hledani[hrac] = nil
		return
	end
	if stary then
		return
	end
	if not hledani[hrac] then
		local vejce = Config.START.VEJCE
		hledani[hrac] = { druh = vejce[nahoda:NextInteger(1, #vejce)], zbyva = nahoda:NextInteger(2, NEJVIC_KOPANI) }
	end
	local slozka = Instance.new("Folder")
	slozka.Name = SLOZKA
	local d = Stavby.DVOREK
	local stred = ostrov.povrch * CFrame.new(d.x, 0, d.z)
	for i, s in { { 0, 0, 7, 6 }, { -5, -2, 4, 5 }, { 5, 4, 5, 4 } } do
		ozdoba(slozka, "Straw", stred * CFrame.new(s[1], 0.06 + i * 0.02, s[2]) * CFrame.Angles(0, i * 0.5, 0), Vector3.new(s[3], 0.12, s[4]), SLAMA)
	end
	-- Plutek: jen rohy a prkna, at jde ze vsech stran projit
	local r = d.polomer
	for i = 0, 7 do
		local uhel = i * math.pi / 4 + math.pi / 8
		local m = stred * CFrame.new(math.sin(uhel) * r, 0, math.cos(uhel) * r) * CFrame.Angles(0, uhel, 0)
		for _, s in { -1.4, 1.4 } do
			ozdoba(slozka, "FencePost", m * CFrame.new(s, 0.9, 0), Vector3.new(0.4, 1.8, 0.4), DREVO)
		end
		ozdoba(slozka, "FenceRail", m * CFrame.new(0, 1.3, 0), Vector3.new(3.6, 0.4, 0.3), DREVO_SVETLE)
	end
	-- Kurnik vzadu
	local k = stred * CFrame.new(7.4, 0, -5.6) * CFrame.Angles(0, math.rad(50), 0)
	local kurnik = Instance.new("Model")
	kurnik.Name = "Coop"
	Studs.dil(kurnik, "CoopWall", k * CFrame.new(0, 2.2, 0), Vector3.new(4.4, 2.8, 3.6), DREVO_SVETLE)
	ozdoba(kurnik, "CoopDoor", k * CFrame.new(0, 1.9, 1.85), Vector3.new(1.6, 1.8, 0.2), HLINA_TMAVA)
	for i = 0, 2 do
		ozdoba(kurnik, "CoopRoof", k * CFrame.new(0, 3.9 + i * 0.6, 0), Vector3.new(5.2, 0.6, 4.4 - i * 1.4), STRECHA)
	end
	for _, x in { -1.8, 1.8 } do
		for _, z in { -1.4, 1.4 } do
			ozdoba(kurnik, "CoopLeg", k * CFrame.new(x, 0.4, z), Vector3.new(0.5, 0.8, 0.5), DREVO)
		end
	end
	kurnik.Parent = slozka
	for i, h in HROMADKY do
		postavitHromadku(slozka, stred * CFrame.new(h[1], 0, h[2]) * CFrame.Angles(0, i, 0), i, hrac)
	end
	slozka.Parent = ostrov.obsah
end

-- Hrac s vejcem v naruci dosel k hradu: vejce jde do hnizda
local function polozit(hrac: Player)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	if not data or data.nese == "" or not ostrov or not ostrov.platny then
		return
	end
	if not koren or not koren:IsA("BasePart") then
		return
	end
	local rozdil = Dvur.hrad(ostrov.povrch):PointToObjectSpace(koren.Position)
	if math.abs(rozdil.X) > 4 or math.abs(rozdil.Z) > DOSAH_BRANY or math.abs(rozdil.Y) > 10 then
		return
	end
	local druh = Druhy.najit(data.nese)
	if not druh or not Tvorove.datPrvniVejce(hrac, data, druh) then
		return -- hnizda jsou plna, hrac vejce nese dal
	end
	data.nese = ""
	data.startHotov = true
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

local function sledovat(hrac: Player)
	hrac.CharacterAdded:Connect(function(postava: Model)
		-- Po respawnu vratime vejce do rukou, az ma postava trup
		postava:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.3)
		local data = Data.data(hrac)
		if data and hrac.Character == postava then
			srovnat(hrac, data)
		end
	end)
end

-- Slepice hrace dohonily: vejce jde zpatky do hliny a je hned v prvni hromadce, kterou hrac vykope
local function vratitVejce(hrac: Player)
	local data = Data.data(hrac)
	local ostrov = Ostrovy.ostrovHrace(hrac)
	if not data or data.startHotov or data.nese == "" or not ostrov or not ostrov.platny then
		return
	end
	hledani[hrac] = { druh = data.nese, zbyva = 1 }
	data.nese = ""
	Data.zmeneno(hrac)
	local dvorek = ostrov.obsah:FindFirstChild(SLOZKA)
	if dvorek then
		dvorek:Destroy() -- hromadky se nahrabou znovu
	end
	Tvorove.obnovit(hrac)
end

function Start.start()
	Sit.zprava("Slepice").OnServerEvent:Connect(vratitVejce)
	Players.PlayerRemoving:Connect(function(hrac: Player)
		hledani[hrac] = nil
	end)
	Tvorove.pridatStavitele(postavit)
	Players.PlayerAdded:Connect(sledovat)
	for _, hrac in Players:GetPlayers() do
		sledovat(hrac)
	end
	task.spawn(function()
		while true do
			task.wait(0.3)
			for _, hrac in Players:GetPlayers() do
				polozit(hrac)
			end
		end
	end)
end

return Start
