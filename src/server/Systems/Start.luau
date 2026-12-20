--!strict
-- Zacatek hry (zadani autora 19. 12.): novy hrac si u brehu vybere prvni vejce zdarma,
-- postava ho nese v obou rukou a donese ho do hradu lihne, ktery stoji hned za spawnem jako brana ostrova.
-- Kdo vejce nese, je ulozeno v profilu (data.nese), takze o nej hrac neprijde ani po odchodu.
-- O vyberu, noseni i polozeni rozhoduje server. Stary profil zacatek preskoci.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local HarborKit = require(ReplicatedStorage.Shared.HarborKit)
local Stavby = require(ReplicatedStorage.Shared.Stavby)
local Studs = require(ReplicatedStorage.Shared.Studs)
local Texty = require(ReplicatedStorage.Shared.Texty)
local Tvary = require(ReplicatedStorage.Shared.Tvary)
local Data = require(script.Parent.Data)
local Ostrovy = require(script.Parent.Ostrovy)
local Tvorove = require(script.Parent.Tvorove)

local Start = {}

local NESENE = "CarriedEgg"
local MERITKO_V_RUKOU = 0.42
local MERITKO_NA_STOJANU = 0.6
local DOSAH_VYBERU = 14 -- studu od stojanu; vyzva sama pusti hrace jen z 10
local DOSAH_BRANY = Config.HRAD.PUL_HLOUBKY - 1 -- vejce se odevzda az v brane, at ho hrac od stojanu par kroku nese

-- Vejce druhu jako model s jednim korenem. Dily nekoliduji a nic nevazi, aby neprekazely postave.
local function vejce(druh: Druhy.Druh, misto: CFrame, meritko: number, ukotvit: boolean): (Model, BasePart)
	local model = Tvary.elipsoidy(HarborKit.create("egg_" .. druh.id, misto, meritko))
	if not model then
		local nahradni = Instance.new("Model")
		local koule = Instance.new("Part")
		koule.Shape = Enum.PartType.Ball
		koule.Size = Vector3.new(4, 4, 4) * meritko
		koule.CFrame = misto * CFrame.new(0, 2 * meritko, 0)
		koule.Color = druh.barva
		koule.Material = Enum.Material.SmoothPlastic
		koule.Parent = nahradni
		model = nahradni
	end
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
	local misto = trup.CFrame * CFrame.new(0, -0.9, -(trup.Size.Z / 2 + 1.0))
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

local function vzit(hrac: Player, ostrov: Ostrovy.Ostrov, idDruhu: string, stojan: BasePart)
	local data = Data.data(hrac)
	local postava = hrac.Character
	local koren = postava and postava:FindFirstChild("HumanoidRootPart")
	if not data or hrac ~= ostrov.vlastnik or not ostrov.platny or data.startHotov or data.nese ~= "" then
		return
	end
	if not table.find(Config.START.VEJCE, idDruhu) or not Druhy.najit(idDruhu) then
		return
	end
	if not koren or not koren:IsA("BasePart") or (koren.Position - stojan.Position).Magnitude > DOSAH_VYBERU then
		return
	end
	data.nese = idDruhu
	Data.zmeneno(hrac)
	Tvorove.obnovit(hrac)
end

-- Dve vejce na stojanech mezi spawnem a branou hradu. Stoji tam, dokud si hrac nevybere.
local function postavit(data: Data.DataHrace, ostrov: Ostrovy.Ostrov)
	srovnat(ostrov.vlastnik, data)
	local nabidka = ostrov.obsah:FindFirstChild("StartEggs")
	local maByt = not data.startHotov and data.nese == ""
	if nabidka and not maByt then
		nabidka:Destroy()
	end
	if nabidka or not maByt then
		return
	end
	local slozka = Instance.new("Folder")
	slozka.Name = "StartEggs"
	local pocet = #Config.START.VEJCE
	for i, idDruhu in Config.START.VEJCE do
		local druh = Druhy.najit(idDruhu)
		if not druh then
			continue
		end
		local misto = ostrov.povrch * CFrame.new((i - (pocet + 1) / 2) * 9, 0, Stavby.STOJANY_Z)
		local stojan = Studs.dil(slozka, "Stand_" .. idDruhu, misto * CFrame.new(0, 0.5, 0), Vector3.new(4, 1, 4), Color3.fromRGB(245, 240, 225))
		local model = vejce(druh, misto * CFrame.new(0, 1, 0), MERITKO_NA_STOJANU, true)
		model.Name = "Egg"
		model.Parent = stojan

		local vyzva = Instance.new("ProximityPrompt")
		vyzva.ActionText = Texty.VZIT_VEJCE
		vyzva.ObjectText = Texty.vejceDruhu(druh.jmeno, Druhy.JMENA_ELEMENTU[druh.elementy[1]])
		vyzva.HoldDuration = 0
		vyzva.MaxActivationDistance = 10
		vyzva.RequiresLineOfSight = false
		vyzva.Parent = stojan
		vyzva.Triggered:Connect(function(kdo: Player)
			vzit(kdo, ostrov, idDruhu, stojan)
		end)

		local tabule = Instance.new("BillboardGui")
		tabule.Size = UDim2.fromScale(6.5, 2.4) -- stojany jsou 9 studu od sebe, napisy se nesmi prekryt
		tabule.StudsOffset = Vector3.new(0, 6.5, 0)
		tabule.MaxDistance = 90
		tabule.Parent = stojan
		local napis = Instance.new("TextLabel")
		napis.Size = UDim2.fromScale(1, 1)
		napis.BackgroundTransparency = 1
		napis.FontFace = Font.fromEnum(Enum.Font.FredokaOne)
		napis.TextScaled = true
		napis.TextColor3 = Color3.new(1, 1, 1)
		napis.Text = Texty.vejceNaStojanu(druh.jmeno, Druhy.JMENA_ELEMENTU[druh.elementy[1]])
		napis.Parent = tabule
		local obrys = Instance.new("UIStroke")
		obrys.Thickness = 2
		obrys.Color = Color3.fromRGB(30, 30, 30)
		obrys.Parent = napis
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
	local rozdil = ostrov.povrch:PointToObjectSpace(koren.Position)
	if math.abs(rozdil.X) > 4 or math.abs(rozdil.Z - Config.HRAD.Z) > DOSAH_BRANY or math.abs(rozdil.Y) > 10 then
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

function Start.start()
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
