--!strict
-- Most, ktery se stavi sam (napad autora N2, 20. 12.): po zaplaceni useku u cedule na rozcesti server
-- usek rovnou postavi (Systems/Uklid, znacka BridgeBuild a cas v atributu Stavi) a tady ho klient jen
-- na pohled poklada: prkna priletaji jedno po druhem od rozcesti k ostrovu, potom vyskoci sloupky,
-- zabradli a svetla. Skutecne dily stoji od zacatku (da se po nich jit), po dobu skladani jsou jen
-- schovane a letaji jejich mistni kopie. Vidi to majitel i kazdy, kdo stoji poblic.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Sceny = require(script.Parent.Parent.Sceny)

local MostStavba = {}

local ZNACKA = "BridgeBuild"
local NEJSTARSI = 4 -- usek postaveny pred vic sekundami uz se neskla da (model se nacetl pozde)
local DOHLED = 260
local MEZI_PRKNY = 0.15 -- sekund mezi dvema prkny (usek ma 6 az 8 prken: stavba trva asi 2 s)
local LET = 0.42 -- jak dlouho prkno leti
local Z_VYSKY = 7
local ZVUK = "rbxasset://sounds/switch.wav"

type Kus = { skutecny: BasePart, kopie: BasePart, cil: CFrame, od: number, trva: number, shora: boolean, hotovo: boolean }

local stavby: { [Instance]: { kusy: { Kus }, cas: number, slozka: Folder, zvuku: number } } = {}

local function pruzne(u: number): number
	-- Doskok s malym prekmitem
	local c = 1.70158
	local t = u - 1
	return 1 + (c + 1) * t * t * t + c * t * t
end

local function klap(misto: Vector3, vyska: number)
	local kotva = Instance.new("Attachment")
	kotva.WorldPosition = misto
	kotva.Parent = workspace.Terrain
	local zvuk = Instance.new("Sound")
	zvuk.SoundId = ZVUK
	zvuk.Volume = 0.35
	zvuk.PlaybackSpeed = vyska
	zvuk.RollOffMaxDistance = 90
	zvuk.Parent = kotva
	zvuk:Play()
	task.delay(1.5, function()
		kotva:Destroy()
	end)
end

local function zacit(model: Instance, pokus: number?)
	if stavby[model] or not model:IsA("Model") or not model:IsDescendantOf(workspace) then
		return
	end
	local postaveno = model:GetAttribute("Stavi")
	local kamera = workspace.CurrentCamera
	if typeof(postaveno) ~= "number" or workspace:GetServerTimeNow() - postaveno > NEJSTARSI or not kamera then
		return
	end
	if (model:GetPivot().Position - kamera.CFrame.Position).Magnitude > DOHLED then
		return
	end
	local prkna: { BasePart } = {}
	local ostatni: { BasePart } = {}
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			if d.Name == "Board" then
				table.insert(prkna, d)
			elseif d.Name ~= "Pad" and d.Name ~= "Wall" then
				table.insert(ostatni, d)
			end
		end
	end
	if #prkna == 0 then
		-- Dily jeste nedorazily (usek je Atomic, ale znacka muze prijit driv): par kratkych pokusu a dost
		local kolikaty = pokus or 1
		if kolikaty < 6 then
			task.delay(0.25, zacit, model, kolikaty + 1)
		end
		return
	end
	table.sort(prkna, function(a, b)
		return (a:GetAttribute("I") or 0) < (b:GetAttribute("I") or 0)
	end)
	local slozka = Instance.new("Folder")
	slozka.Name = "BridgeBuildFx"
	slozka.Parent = workspace
	local kusy: { Kus } = {}
	local function pridat(d: BasePart, od: number, trva: number, shora: boolean)
		local kopie = d:Clone()
		kopie.Anchored = true
		kopie.CanCollide = false
		kopie.CanTouch = false
		kopie.CanQuery = false
		kopie.Transparency = 1
		kopie.Parent = slozka
		d.LocalTransparencyModifier = 1
		table.insert(kusy, { skutecny = d, kopie = kopie, cil = d.CFrame, od = od, trva = trva, shora = shora, hotovo = false })
	end
	for i, d in prkna do
		pridat(d, (i - 1) * MEZI_PRKNY, LET, true)
	end
	local poPrknech = #prkna * MEZI_PRKNY + 0.1
	for _, d in ostatni do
		-- Nosnik pod prkny je videt hned, at prkna nedopadaji do prazdna; sloupky a zabradli az nakonec
		if d.Name == "Bridge" then
			pridat(d, 0, 0.25, false)
		else
			pridat(d, poPrknech, 0.3, false)
		end
	end
	stavby[model] = { kusy = kusy, cas = 0, slozka = slozka, zvuku = 0 }
end

local function skoncit(model: Instance)
	local s = stavby[model]
	if not s then
		return
	end
	stavby[model] = nil
	for _, k in s.kusy do
		if k.skutecny.Parent then
			k.skutecny.LocalTransparencyModifier = 0
		end
	end
	s.slozka:Destroy()
end

local function krok(dt: number)
	for model, s in stavby do
		if not model:IsDescendantOf(workspace) then
			skoncit(model)
			continue
		end
		-- Jen ve Studiu jde stavbu zpomalit nebo zastavit: workspace:SetAttribute("BridgeBuildSpeed", 0.2)
		s.cas += dt * Sceny.rychlost("BridgeBuildSpeed")
		local zbyva = false
		for i, k in s.kusy do
			if k.hotovo then
				continue
			end
			local u = (s.cas - k.od) / k.trva
			if u < 0 then
				zbyva = true
				continue
			end
			if u >= 1 then
				k.hotovo = true
				k.kopie:Destroy()
				if k.skutecny.Parent then
					k.skutecny.LocalTransparencyModifier = 0
				end
				if k.shora and s.zvuku < 24 then
					s.zvuku += 1
					klap(k.cil.Position, 0.9 + (i % 5) * 0.07)
				end
				continue
			end
			zbyva = true
			k.kopie.Transparency = k.skutecny.Transparency + (1 - k.skutecny.Transparency) * math.max(0, 1 - u * 2.5)
			if k.shora then
				-- Prkno prileti shora, lehce natocene, a s prekmitem dosedne
				local e = pruzne(u)
				local natoceni = (1 - u) * (if i % 2 == 0 then 0.5 else -0.5)
				k.kopie.CFrame = k.cil * CFrame.new(0, Z_VYSKY * (1 - e), 0) * CFrame.Angles(0, natoceni, natoceni * 0.6)
			else
				-- Ostatni dily vyrostou zdola
				local e = pruzne(u)
				k.kopie.CFrame = k.cil * CFrame.new(0, -1.2 * (1 - e), 0)
			end
		end
		if not zbyva then
			skoncit(model)
		end
	end
end

function MostStavba.start()
	-- Zvuk z balicku Robloxu: nacist predem, at prvni prkno neklapne opozdene
	local predem = Instance.new("Sound")
	predem.SoundId = ZVUK
	predem.Volume = 0
	predem.Parent = SoundService
	CollectionService:GetInstanceAddedSignal(ZNACKA):Connect(function(model: Instance)
		-- Dily modelu dorazi tesne po nem
		task.defer(zacit, model)
	end)
	CollectionService:GetInstanceRemovedSignal(ZNACKA):Connect(skoncit)
	for _, model in CollectionService:GetTagged(ZNACKA) do
		zacit(model)
	end
	RunService.RenderStepped:Connect(krok)
end

return MostStavba
