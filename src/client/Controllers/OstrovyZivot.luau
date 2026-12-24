--!strict
-- Zivot na dalsich ostrovech (24. 12.): vybere nejblizsi Blossom nebo Frost v dohledu hrace a pusti na nem
-- ZivotBlossom nebo ZivotFrost. Plati i pro ostrovy ostatnich hracu, tedy i pri navsteve. Vzdy zije nejvys
-- jeden ostrov: kdyz hrac odejde nebo se ostrov uvolni, zivot zmizi a dily se vrati do puvodniho stavu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Pozemky = require(ReplicatedStorage.Shared.Pozemky)
local ZivotBlossom = require(script.Parent.Parent.ZivotBlossom)
local ZivotFrost = require(script.Parent.Parent.ZivotFrost)

local OstrovyZivot = {}

local hrac = Players.LocalPlayer
local PREHLED = 0.5
local ZACIT, SKONCIT = 105, 130 -- studu od stredu ostrova
-- Podle poradi v Config.OSTROVY, stejne jako Pocasi
local DRUHY: { [number]: (Model, CFrame) -> ZivotBlossom.Zivot } = { [2] = ZivotBlossom.nova, [3] = ZivotFrost.nova }

type Bezi = { model: Model, stred: CFrame, zivot: ZivotBlossom.Zivot }
local bezi: Bezi? = nil
local odPrehledu = PREHLED
-- Kolik dilu mel ostrov minule: zivot zacne, az kdyz uz dalsi neprichazeji
local dilu: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any

local function skoncit()
	local b = bezi
	if b then
		bezi = nil
		b.zivot.zrusit()
	end
end

local function prehled(kde: Vector3)
	local b = bezi
	if b and (not b.model:IsDescendantOf(workspace) or (b.stred.Position - kde).Magnitude > SKONCIT) then
		skoncit()
		b = nil
	end
	local ostrovy = workspace:FindFirstChild("Ostrovy")
	if not ostrovy then
		return
	end
	-- Na jiny ostrov prejde, az kdyz je zretelne bliz (Blossom a Frost lezi vedle sebe)
	local nejmene = if b then (b.stred.Position - kde).Magnitude - 15 else ZACIT
	local novy: Model?, stredNoveho, index = nil, CFrame.identity, 0
	for _, domov in ostrovy:GetChildren() do
		local dalsi = domov:IsA("Model") and domov:FindFirstChild("Islands")
		if not dalsi then
			continue
		end
		-- Model ostrova ma pivot ve stredu na urovni travy (Svet.postavitOstrov)
		local povrch = (domov :: Model):GetPivot()
		for i in DRUHY do
			local model = dalsi:FindFirstChild(Config.OSTROVY[i].jmeno)
			if not model or not model:IsA("Model") or (b and b.model == model) then
				continue
			end
			local stred = Pozemky.stred(povrch, i)
			local dal = (stred.Position - kde).Magnitude
			if dal >= nejmene then
				continue -- dily pocitat jen u ostrova, ktery pripada v uvahu: ma jich stovky
			end
			local pocet = #model:GetChildren()
			local dorazil = dilu[model] == pocet
			dilu[model] = pocet
			if dorazil then
				novy, stredNoveho, index, nejmene = model, stred, i, dal
			end
		end
	end
	if novy then
		skoncit()
		bezi = { model = novy, stred = stredNoveho, zivot = DRUHY[index](novy, stredNoveho) }
	end
end

local function krok(dt: number)
	local kamera = workspace.CurrentCamera
	if not kamera then
		return
	end
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	local humanoid = postava and postava:FindFirstChildOfClass("Humanoid")
	local kde = if koren and koren:IsA("BasePart") then koren.Position else nil
	odPrehledu += dt
	if odPrehledu >= PREHLED then
		odPrehledu = 0
		prehled(kde or kamera.CFrame.Position)
	end
	local b = bezi
	if b then
		local stav = if humanoid then humanoid:GetState() else nil
		b.zivot.krok(math.min(dt, 0.1), os.clock(), kde, stav == Enum.HumanoidStateType.Jumping or stav == Enum.HumanoidStateType.Freefall)
	end
end

function OstrovyZivot.start()
	RunService.PreRender:Connect(krok)
end

return OstrovyZivot
