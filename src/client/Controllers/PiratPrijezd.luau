--!strict
-- Prijezd kapitana Blackwakea (autor 24. 12.): na zacatku lovu priplave lod, kapitan se zasmeje, dupne a z more
-- vyjede trat (plosiny posouva BlackwakeMotion). Tady je lod, velky kapitan na palube, pruh s textem, zvuk
-- a kratky zaber kamery. Vsechno vychazi ze spolecneho casu (Lov.show), serveru se odsud nic neposila.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Course = require(ReplicatedStorage.Shared.Blackwake)
local Druhy = require(ReplicatedStorage.Shared.Druhy)
local Krizeni = require(ReplicatedStorage.Shared.Krizeni)
local Lov = require(ReplicatedStorage.Shared.Lov)
local Sit = require(ReplicatedStorage.Shared.Sit)
local Text = require(ReplicatedStorage.Shared.Texty).BLACKWAKE
local Odemceni = require(script.Parent.Parent.Odemceni)
local Okna = require(script.Parent.Parent.Okna)
local Pirate = require(script.Parent.Parent.BlackwakePirate)
local Sceny = require(script.Parent.Parent.Sceny)
local Styl = require(script.Parent.Parent.Styl)
local Ship = require(script.Parent.Parent.BlackwakeShip)
local Dojem = require(script.Parent.Parent.TrateDojem)
local UtokEfekt = require(script.Parent.Parent.UtokEfekt)

local Prijezd = {}
local player = Players.LocalPlayer
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local FONT = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
local CREAM = Color3.fromRGB(255, 247, 217)

local LAUGH = Lov.SAIL + 0.2
local RAISE = Lov.SLAM - 1.1
local LOOK = Lov.SLAM - 1.1 -- zaber kamery: naprah, dupnuti a prvni plosiny
local LOOK_TIME = 9.2 -- az vyjede posledni plosina
local PIER = v(0, 8, 0)
local AHOY = Lov.SAIL - 4.2 -- lod uz je blizko, kapitan mava
local FOAM = Color3.fromRGB(236, 250, 255)

local function label(parent: Instance, name: string, y: number, height: number, size: number): TextLabel
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Position, t.Size = UDim2.new(0, 14, 0, y), UDim2.new(1, -28, 0, height)
	t.BackgroundTransparency = 1
	t.FontFace, t.TextColor3, t.TextScaled, t.Text = FONT, CREAM, true, ""
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = t
	t.Parent = parent
	return t
end

-- Pruh pod horni listou. Neni to tlacitko a nezachytava klepnuti.
local function banner()
	local gui = Instance.new("ScreenGui")
	gui.Name = "CaptainArrives"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 41 -- i nad vrstvou, kterou se preskakuje zaber kamery
	gui.Parent = player:WaitForChild("PlayerGui")
	local frame = Instance.new("Frame")
	frame.Name = "Banner"
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.Size = UDim2.fromOffset(520, 76)
	frame.BackgroundColor3 = Styl.PANEL
	frame.Visible = false
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Parent = frame
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	Styl.stin(frame)
	local title, info = label(frame, "Title", 7, 36, 30), label(frame, "Info", 44, 24, 20)
	title.TextColor3 = Styl.TEXT
	Styl.citelny(title, 30)
	Styl.citelny(info, 20)

	local since, till = 0, 0
	return {
		gui = gui,
		show = function(head: string, line: string, color: Color3, time: number)
			title.Text, info.Text = head, line
			info.TextColor3 = color
			stroke.Color = color
			since, till = os.clock(), os.clock() + time
			frame.Visible = true
		end,
		update = function(low: boolean)
			if not frame.Visible then return end
			gui.Enabled = not Okna.jeOtevrene() -- pres otevrene okno se neplete
			local now = os.clock()
			if now >= till then
				frame.Visible = false
				return
			end
			local size = gui.AbsoluteSize
			local k = math.clamp(math.min(size.X / 790, size.Y / 500), 0.6, 1)
			scale.Scale = math.min(k, (size.X - 16) / 520) * (0.7 + 0.3 * Sceny.pruzne((now - since) / 0.35))
			-- Pod pozvankou na lov, kdyz je zrovna vysunuta
			local y = size.Y * 0.24
			local hunt = player.PlayerGui:FindFirstChild("EggHunt")
			for _, name in { "Invite", "First" } do
				local other = hunt and hunt:FindFirstChild(name)
				if other and other:IsA("GuiObject") and other.Visible then
					y = math.max(y, other.AbsolutePosition.Y - gui.AbsolutePosition.Y + other.AbsoluteSize.Y + 8)
				end
			end
			-- Pri zaberu kamery dole, at nezakryva kapitana
			frame.Position = UDim2.new(0.5, 0, 0, if low then size.Y * 0.7 else y)
		end,
	}
end

local function speech(hat: Model): (string?) -> ()
	local gui = Instance.new("BillboardGui")
	gui.Name = "Laugh"
	gui.Size = UDim2.fromScale(30, 6)
	gui.StudsOffsetWorldSpace = v(0, 9, 0)
	gui.MaxDistance = 420
	gui.Enabled = false
	gui.Parent = hat:FindFirstChild("Crown")
	local t = label(gui, "Line", 0, 0, 100)
	t.Position, t.Size = UDim2.new(), UDim2.fromScale(1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Color, stroke.Thickness = Color3.fromRGB(22, 16, 35), 3
	stroke.Parent = t
	return function(line: string?)
		gui.Enabled = line ~= nil
		if line then t.Text = line end
	end
end

function Prijezd.start()
	if not Lov.PIRATE then return end
	local ship, captain = Ship.build(), Pirate.new(Ship.SCALE)
	captain.model.Name = "CaptainOnDeck" -- CaptainBlackwake je kapitan v clunu, ktereho ma kazdy hrac vlastniho
	local say = speech(captain.hat)
	local strip = banner()
	-- Mimo pristav uz totez rika pruh s tlacitkem Join (Controllers/Lov), dvoji napis by jen prekazel
	local function vPristavu(): boolean
		return Players.LocalPlayer:GetAttribute("VPristavu") == true
	end

	local function sound(file: string, rate: number, volume: number)
		if not Odemceni.ma("Pristav") then return end -- novacek o lovu jeste nevi, at ho neleka
		local s = Instance.new("Sound")
		s.SoundId = "rbxasset://sounds/" .. file
		s.PlaybackSpeed, s.Volume = rate, volume
		s.Parent = strip.gui
		s:Play()
		Debris:AddItem(s, 5)
	end

	-- Novacek ma nejdriv vylihnout prvniho mazlicka, kameru mu nic nebere
	local newcomer = true
	Sit.zprava("Stav").OnClientEvent:Connect(function(state: { startHotov: boolean?, tvorove: { any }? })
		newcomer = state.startHotov == false or state.tvorove == nil or #state.tvorove == 0
	end)

	local before, beforeStart = -1, -1
	local painted, seen = "", -1
	local aim = PIER
	local frame = 0
	local look: { at: number, last: CFrame, skip: ScreenGui?, focus: Vector3, hud: ScreenGui? }? = nil

	local function human(): Humanoid?
		local character = player.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		return if h and h.Health > 0 then h else nil
	end

	local function endLook(give: boolean)
		local l = look
		if not l then return end
		look = nil
		if l.skip then l.skip:Destroy() end
		if l.hud then l.hud.Enabled = true end
		if give then Sceny.vratitKameru() end
	end

	local function startLook(show: Lov.Show)
		local h = human()
		local camera = workspace.CurrentCamera
		if seen == show.start or newcomer or not Odemceni.ma("Pristav") or not h or not camera or not Okna.volno() or h.Sit or h.MoveDirection.Magnitude > 0.1 then return end
		seen = show.start
		camera.CameraType = Enum.CameraType.Scriptable
		local hud = player.PlayerGui:FindFirstChild("Hud")
		local hide = if hud and hud:IsA("ScreenGui") and hud.Enabled then hud else nil
		if hide then hide.Enabled = false end
		look = { at = os.clock(), last = camera.CFrame, focus = PIER, hud = hide, skip = Sceny.preskoceni("CaptainSkip", function() endLook(true) end) }
	end

	-- Nejdriv kapitan zblizka od mola, po dupnuti let nad trati za plosinou, ktera zrovna vyjizdi z vody
	local function film(c: Course.Course, u: number, dt: number)
		local l = look
		if not l then return end
		local camera, h = workspace.CurrentCamera, human()
		local t = os.clock() - l.at
		-- Kameru si mezitim vzala jina scena: nebrat ji zpatky
		local taken = not camera or camera.CameraType ~= Enum.CameraType.Scriptable
			or (t > 0.1 and (camera.CFrame.Position - l.last.Position).Magnitude > 0.5)
		if taken then
			endLook(false)
			return
		end
		if t >= LOOK_TIME or not h or h.MoveDirection.Magnitude > 0.1 then
			endLook(true)
			return
		end
		local f = c.forward
		local side = Ship.TO_PIER:Cross(Vector3.yAxis)
		local eye = Ship.STOP + Ship.TO_PIER * (43 - t) - side * 10 + v(0, 21, 0)
		local at = Ship.STOP + Ship.TO_PIER * 12 + v(0, 18, 0)
		local step = math.clamp((u - Lov.FIRST) / Lov.STEP + 1, 1, #c.pads)
		local pad = c.pads[math.floor(step)].top:Lerp(c.pads[math.ceil(step)].top, step % 1)
		l.focus = l.focus:Lerp(pad, 1 - math.exp(-3 * dt))
		local wideAt = l.focus
		local wideEye = wideAt - f * 44 + f:Cross(Vector3.yAxis) * 20 + v(0, 28 + 1.5 * t, 0)
		local k = Sceny.hladce((t - 1.5) / 1)
		local shake = math.max(0, 1 - math.abs(t - 1.3) / 0.4) * 0.5
		eye = eye:Lerp(wideEye, k) + v(math.sin(t * 71), math.cos(t * 83), 0) * shake
		l.last = CFrame.lookAt(eye, at:Lerp(wideAt, k))
		camera.CFrame = l.last
	end

	local function slam(color: Color3)
		local bow = Ship.STOP + Ship.TO_PIER * 22 + v(0, 0.5, 0)
		for i = 1, 3 do
			task.delay((i - 1) * 0.12, UtokEfekt.vlna, bow, color, 16 + i * 14)
		end
		Sceny.castice("CaptainSlam", bow, {
			barva = Color3.fromRGB(214, 246, 255), barva2 = color, pocet = 46, velikost = 4,
			rychlost = NumberRange.new(24, 52), zivot = NumberRange.new(0.8, 1.6), rozptyl = 55, tiha = 52,
		})
	end

	-- Lod zabrzdi a jeji vlna dobehne k molu: oblouk peny, ktery se o okraj roztristi
	local function tide(color: Color3)
		local side = Ship.TO_PIER:Cross(Vector3.yAxis)
		local center = -Ship.TO_PIER
		for i = -4, 4 do
			local p = Instance.new("Part")
			p.Name = "TideWave"
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = if i % 2 == 0 then FOAM else color:Lerp(FOAM, 0.55)
			p.Transparency = 0.15
			p.Size = v(4, 1, 2.4)
			local from = Ship.STOP + Ship.TO_PIER * (14 - math.abs(i) * 3) + side * (i * 4.5)
			local out = (CFrame.fromAxisAngle(Vector3.yAxis, i * 0.13) * center) * 42
			local to = v(out.X, Course.SEA + 0.6, out.Z)
			p.CFrame = CFrame.lookAt(from, v(to.X, from.Y, to.Z))
			p.Parent = workspace
			Debris:AddItem(p, 2.6)
			local face = CFrame.lookAt(to, v(0, to.Y, 0))
			TweenService:Create(p, TweenInfo.new(1.3, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { CFrame = face, Size = v(6.4, 3.2, 3) }):Play()
			task.delay(1.3, function()
				TweenService:Create(p, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = face * cf(0, -3.4, 0), Transparency = 1 }):Play()
				if i % 2 ~= 0 then return end
				Sceny.castice("TideSplash", to + v(0, 1, 0), {
					barva = FOAM, barva2 = color, pocet = 14, velikost = 2.6,
					rychlost = NumberRange.new(14, 28), zivot = NumberRange.new(0.6, 1.1), rozptyl = 26, tiha = 46,
				})
			end)
		end
		task.delay(1.3, function()
			local here = player:GetAttribute("VPristavu") == true
			if here then Dojem.otres(0.4) end
			sound("impact_water.mp3", 0.7, if here then 0.5 else 0.15)
		end)
	end

	-- Poloha kapitana na palube v case u
	local function act(deck: CFrame, c: Course.Course, u: number, dt: number)
		local n = #c.pads
		local target, grab, hop, shake, angry = PIER, 0.12, 0, 0, false
		local line: string? = nil
		if u < LAUGH then
			-- Mava uz z dalky
			if u >= AHOY then
				grab = 0.45 + 0.3 * math.sin(u * 8)
				line = Text.shouts.ahoy
			end
		elseif u < RAISE then
			shake, angry, line = 1, true, Text.laugh
			grab = 0.12 + 0.2 * math.abs(math.sin(u * 5))
		elseif u >= RAISE and u < Lov.SLAM then
			angry = true
			grab = Sceny.ven((u - RAISE) / 0.5)
			hop = 5 * math.sin(math.pi * math.clamp((u - Lov.SLAM + 0.5) / 0.5, 0, 1))
		elseif u >= Lov.SLAM and u < Lov.END then
			-- Hakem ukazuje na plosinu, ktera zrovna vyjizdi
			local step = (u - Lov.FIRST) / Lov.STEP
			target = c.pads[math.clamp(math.floor(step) + 1, 1, n)].top
			angry = true
			grab = if u < Lov.FIRST then 1 - Sceny.ven((u - Lov.SLAM) / 0.18) else 0.55 * math.abs(math.sin(math.pi * step))
			if u >= Lov.SLAM + 0.3 and u < Lov.SLAM + 4 then line = Text.dare end
		elseif u >= Lov.END and u < Lov.AWAY then
			-- Tlaci trat zpatky pod vodu: od konce, plosinu po plosine
			local step = (u - Lov.END) / Lov.SINK_STEP
			target = c.pads[math.clamp(n - math.floor(step), 1, n)].top
			angry, line = true, Text.shouts.sink
			grab = 0.35 + 0.6 * math.abs(math.cos(math.pi * step / 2))
			shake = 0.35
		elseif u >= Lov.AWAY then
			grab = 0.45 + 0.3 * math.sin(u * 8)
			line = Text.shouts.bye
		end
		aim = aim:Lerp(target, 1 - math.exp(-7 * dt))
		local base = deck * cf(0, hop + shake * 0.5 * math.abs(math.sin(u * 11)), 0)
		-- Cele telo se natoci nejvys o 40 stupnu od pride, zbytek dohledne hlavou
		local to = base:PointToObjectSpace(aim)
		local yaw = math.clamp(math.atan2(-to.X, -to.Z), -0.7, 0.7)
		base *= rot(-0.07 * shake, yaw, 0.04 * shake * math.sin(u * 22))
		captain.pose(base, aim, u, 0, grab, angry)
		say(line)
	end

	RunService:BindToRenderStep("CaptainArrives", Enum.RenderPriority.Camera.Value + 6, function(dt)
		local now = workspace:GetServerTimeNow()
		local show = Lov.show(now)
		local c = Course.find(show.id)
		if not c then return end
		local u = show.u
		-- Okamzik se prehraje, jen kdyz ho cas opravdu preslo: ne pri pozdnim prichodu ani pri prepnuti ve Studiu
		if beforeStart ~= show.start then before, beforeStart = if u < 1 then -1 else u, show.start end
		local last = before
		before = u
		local function crossed(at: number): boolean
			return last < at and u >= at and u - at < 0.8
		end
		local rarity = Krizeni.popis(c.egg)

		if crossed(0) then
			local druh = Druhy.najit(c.egg)
			if vPristavu() then strip.show(Text.coming, Text.brings(Text.egg(rarity.jmeno, if druh then druh.jmeno else "")), rarity.barva, 4.5) end
			sound("volume_slider.ogg", 0.28, 0.9)
			sound("volume_slider.ogg", 0.21, 0.9)
		end
		if crossed(LAUGH) then sound("volume_slider.ogg", 0.36, 0.5) end
		if crossed(Lov.SAIL - 1) then tide(rarity.barva) end
		if crossed(LOOK) then startLook(show) end
		if crossed(Lov.SLAM) then
			-- Film bere hraci kameru i doma, proto k nemu patri vysvetleni
			if vPristavu() or look ~= nil then strip.show(Text.spreads(rarity.jmeno), Text.spreadsInfo(Text.courses[c.id].title, Lov.clock(Lov.OPEN - u)), rarity.barva, 5) end
			sound("impact_explosion_03.mp3", 0.5, 0.6)
			sound("impact_water.mp3", 0.6, 0.7)
			slam(rarity.barva)
		end
		strip.update(look ~= nil)
		film(c, u, dt)

		local at = Ship.at(u)
		if not at then
			if ship.model.Parent then
				ship.model.Parent, captain.model.Parent = nil, nil
				say(nil)
			end
			return
		end
		if painted ~= c.id then
			painted = c.id
			ship.paint(rarity.barva)
		end
		local fresh = ship.model.Parent == nil
		ship.model.Parent = workspace
		-- Kdyz je trat venku, kapitan sedi v clunu u trati (Controllers/Blackwake) a lod jen kotvi
		local aboard = u < Lov.READY or u >= Lov.END
		local camera = workspace.CurrentCamera
		local far = if camera then (camera.CFrame.Position - at.Position).Magnitude else 0
		frame += 1
		-- Z dalky a na kotve staci mene snimku
		local every = if not aboard then (if far > 260 then 30 else 3) elseif far > 260 then 2 else 1
		if not fresh and frame % every ~= 0 and aboard == (captain.model.Parent ~= nil) then return end
		local dip = if u >= Lov.SLAM and u < Lov.SLAM + 0.9 then math.sin(math.pi * (u - Lov.SLAM) / 0.9) else 0
		local rock = now % 1000
		local deck = at * cf(0, 0.35 * math.sin(rock * 1.3) - 1.8 * dip, 0) * rot(-0.05 * dip, 0, 0.02 * math.sin(rock * 0.9))
		-- Posadka: pri plavbe pracuje, pri smichu se raduje, pri dupnuti se krci a pri louceni mava
		local mood = if u < AHOY then "" elseif u < LAUGH then "mava" elseif u < RAISE then "radost"
			elseif u < Lov.SLAM + 1.4 then "strach" elseif u < Lov.READY then "radost"
			elseif u >= Lov.END and u < Lov.AWAY then "maka" elseif u >= Lov.AWAY and u < Lov.AWAY + 4 then "mava" else ""
		ship.move(deck, rock, mood, Ship.way(u))
		if aboard then
			captain.model.Parent = workspace
			act(deck * Ship.DECK, c, u, dt * every)
		elseif captain.model.Parent then
			captain.model.Parent = nil
			say(nil)
			Sceny.castice("CaptainSlam", at * v(0, 1, -26), {
				barva = Color3.fromRGB(214, 246, 255), pocet = 24, velikost = 3,
				rychlost = NumberRange.new(16, 34), zivot = NumberRange.new(0.6, 1.1), rozptyl = 30, tiha = 50,
			})
		end
	end)
end

return Prijezd
