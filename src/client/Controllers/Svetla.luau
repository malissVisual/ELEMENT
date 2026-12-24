--!strict
-- Strop svetel (24. 12.): vecer s ozdobami jich na jednom ostrove sviti pres ctyricet a slaby telefon to
-- neutahne. Sviti proto jen nejblizsi bodova svetla: STROP na pocitaci, STROP_DOTYK na dotykovem zarizeni.
-- Zhasina se jen zare do okoli, neonove sklo lucerny nebo plamene sviti dal.
--
-- Hlida vsechna PointLight ve workspace, at je postavil server nebo klient, a prepina jen Enabled.
-- Kdo sve svetlo ridi, meni Brightness; svetlo s nulovym jasem misto nezabira. Kdo ho kresli prubezne
-- (Pohyby, Dekorace), nasobi jas pres Svetla.vaha, aby zhasinalo a rozsvecelo se plynule.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Svetla = {}

local STROP, STROP_DOTYK = 20, 10
local PREHLED = 0.5 -- za tuhle dobu taky svetlo zhasne nebo se rozsviti
local DALEKO = 150 -- studu od hrace k okraji zare, dal nesviti nic
local NASKOK = 6 -- o kolik musi byt nove svetlo bliz, at se dve na hranici nestridaji

type Zaznam = { sviti: boolean, od: number, dal: number }

local svetla: { [PointLight]: Zaznam } = {}
-- Zhasnuta jen na chvili (Pohyby mimo zaber): misto si drzi, jinak by po otoceni kamery problikla dalsi
local drzi: { [PointLight]: boolean } = {}

-- Zarovky v pristavu (PristavZivot) a lucernu nastenky (server) prepina jejich majitel pres Enabled sam
local function cizi(l: PointLight): boolean
	local dil = l.Parent
	local model = dil and dil.Parent
	return dil == nil or dil.Name == "Bulb" or (dil.Name == "Lantern" and model ~= nil and model.Name == "CaptainsBoard")
end

local function pribylo(d: Instance)
	if d:IsA("PointLight") and not svetla[d] then
		svetla[d] = { sviti = true, od = 0, dal = 0 }
	end
end

-- 0 = strop svetlo zhasl, 1 = sviti naplno
function Svetla.vaha(l: PointLight): number
	local z = svetla[l]
	if not z then
		return 1
	end
	local u = math.clamp((os.clock() - z.od) / PREHLED, 0, 1)
	return if z.sviti then u else 1 - u
end

function Svetla.podrzet(l: PointLight, ano: boolean)
	drzi[l] = if ano then true else nil
end

local function prehled(kamera: Camera, ted: number)
	-- Od postavy, ne od kamery: otaceni pohledu nic neprepina
	local kde = if kamera.CameraType == Enum.CameraType.Scriptable then (kamera.CFrame * CFrame.new(0, 0, -12)).Position else kamera.Focus.Position
	local volno = if UserInputService.PreferredInput == Enum.PreferredInput.Touch then STROP_DOTYK else STROP
	local vyber: { PointLight } = {}
	for l, z in svetla do
		local dil = l.Parent
		if not l:IsDescendantOf(workspace) or not dil or not dil:IsA("BasePart") then
			if not z.sviti then
				l.Enabled = true -- kdyby ho nekdo vratil zpatky (schovany model)
			end
			svetla[l], drzi[l] = nil, nil
			continue
		end
		-- Vypnute, a ne od nas (nahled stavby, ozdoba pred zapisem): to patri majiteli, nerozsvecet
		local sviti = l.Enabled and (l.Brightness > 0.01 or drzi[l] == true)
		z.dal = (dil.Position - kde).Magnitude - l.Range
		if cizi(l) then
			if sviti and z.dal < DALEKO then
				volno -= 1
			end
		elseif not z.sviti or sviti then
			-- Zhasnute svetlo muze mit nulovy jas jen kvuli Svetla.vaha, soutezi proto vzdycky
			if z.sviti then
				z.dal -= NASKOK
			end
			table.insert(vyber, l)
		end
	end
	table.sort(vyber, function(a: PointLight, b: PointLight): boolean
		return svetla[a].dal < svetla[b].dal
	end)
	for i, l in vyber do
		local z = svetla[l]
		local ma = i <= volno and z.dal < DALEKO
		if ma ~= z.sviti then
			z.sviti, z.od = ma, ted
			if ma then
				l.Enabled = true
			end
		elseif not ma and l.Enabled then
			l.Enabled = false -- az o prehled pozdeji, mezitim pohaslo
		end
	end
end

function Svetla.start()
	workspace.DescendantAdded:Connect(pribylo)
	for _, d in workspace:GetDescendants() do
		pribylo(d)
	end
	local odPrehledu = PREHLED
	RunService.Heartbeat:Connect(function(dt: number)
		odPrehledu += dt
		local kamera = workspace.CurrentCamera
		if odPrehledu >= PREHLED and kamera then
			odPrehledu = 0
			prehled(kamera, os.clock())
		end
	end)
end

return Svetla
