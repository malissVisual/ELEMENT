--!strict
-- Studio CLI --task RunScript --localPlaceFile ... --runScriptFile ... --quitAfterExecution
-- Runs in Edit on an isolated local test build only. Never save the injected probes.
local SSS = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local RS = game:GetService("ReplicatedStorage")
local tests = game:GetService("StudioTestService")
assert(string.find(SSS.Server.Systems.Data.Source, "Local session only", 1, true), "Not the disposable test profile")
assert(not string.find(StarterPlayer.StarterPlayerScripts.Client.Controllers.Hud.Source, ":PromptGamePassPurchase(", 1, true))
local count = 0
for _, obj in game:GetDescendants() do
	if obj:IsA("LuaSourceContainer") and (obj:IsDescendantOf(SSS) or obj:IsDescendantOf(StarterPlayer.StarterPlayerScripts) or obj:IsDescendantOf(RS)) then
		count += 1
	end
end
print("[Blackwake] Edit scripts", count)
-- Export the actual geometry in two poses so the same rig can be inspected in Blender.
local function exportPose()
	local rig = require(StarterPlayer.StarterPlayerScripts.Client.BlackwakePirate).new()
	local json = game:GetService("HttpService")
	for _, mode in {"watch", "grab"} do
		local grabbing = mode=="grab"
		rig.pose(CFrame.identity,Vector3.new(0,8,-14),0.93,0,if grabbing then 1 else 0,grabbing)
		local rows = {}
		local function flush()
			print("[Pose:"..mode.."] "..json:JSONEncode(rows))
			table.clear(rows)
		end
		for _, part in rig.model:GetDescendants() do
			if part:IsA("Part") then
				local row: {any} = {part.Name, part:FindFirstChildOfClass("SpecialMesh")~=nil, part.Material.Name,
					part.TopSurface == Enum.SurfaceType.Studs, part.Color:ToHex(), part.Size.X, part.Size.Y, part.Size.Z, part.CFrame:GetComponents()}
				for i=6,#row do row[i]=math.round(row[i]*100000)/100000 end
				table.insert(rows,row)
				if #rows == 9 then flush() end
			end
		end
		if #rows > 0 then flush() end
	end
	rig.model:Destroy()
end
exportPose()
local report = Instance.new("RemoteEvent")
report.Name = "RunProbe"
report.Parent = RS
local client = Instance.new("LocalScript")
client.Name = "RunProbeClient"
client.Source = [==[
local pl = game.Players.LocalPlayer
local RS = game.ReplicatedStorage
local Run = game:GetService("RunService")
local probe = RS:WaitForChild("RunProbe")
local net = RS:WaitForChild("Zpravy")
local course = require(RS.Shared.Blackwake)
local ui = pl:WaitForChild("PlayerGui")
local function send(msg) probe:FireServer(msg) end
game:GetService("LogService").MessageOut:Connect(function(msg, kind)
	if kind == Enum.MessageType.MessageError then send("CLIENT ERROR: "..msg:sub(1,180)) end
end)
local moving, captainSeen, airOnWalk = false, 0, false
local function projected(p)
	local point, visible = workspace.CurrentCamera:WorldToViewportPoint(p)
	return visible and point.Z > 0
end
local function jumpCourse()
	local c = pl.Character
	local h = c.Humanoid
	local root = c.HumanoidRootPart
	local index = 1
	local jumped, deadline, jumps = false, os.clock()+38, 0
	moving = true
	Run:BindToRenderStep("QAJump", Enum.RenderPriority.Input.Value+10, function()
		if not moving or h.Health <= 0 or os.clock() > deadline or index > #course.PADS then
			Run:UnbindFromRenderStep("QAJump")
			h:Move(Vector3.zero,false)
			send("End of movement "..(index-1).." jumps "..jumps.." captain seen "..captainSeen)
			if not airOnWalk and index > #course.PADS then send("walked") end
			moving = false
			return
		end
		local def = course.PADS[index]
		local aim = def.exit or def.top
		local walk = def.exit or (index>1 and course.PADS[index-1].exit)
		local dir = (aim - root.Position)*Vector3.new(1,0,1)
		local grounded = h.FloorMaterial ~= Enum.Material.Air
		local d = dir.Magnitude
		if walk and root.Position.X > 76 and root.Position.X < 108 and not grounded then airOnWalk = true end
		if d < (if walk then 0.52 else 0.89) and grounded then
			index += 1
			jumped = false
			h:Move(Vector3.zero,false)
		else
			h:Move(if d>0.38 then dir.Unit else Vector3.zero,false)
			if index > 1 and not walk and not jumped and d <= 8.95 and grounded then
				jumped = true
				jumps += 1
				h.Jump = true
			end
		end
	end)
end
net.Blackwake.OnClientEvent:Connect(function(action, val)
	if action ~= "pursue" then send(action..(if action=="step" then tostring(val) else "")) end
	if action=="step" and moving then
		local m = workspace:FindFirstChild("CaptainBlackwake")
		if m and projected(m.EvilEye.Iris.Position) then captainSeen += 1 end
		if val==#course.PADS and captainSeen >= #course.PADS-2 then send("eyes on course") end
	end
	if action == "chase" then
		moving = false
		net.Cestovat:FireServer("domov")
		task.wait(0.65)
		local m = workspace:FindFirstChild("CaptainBlackwake")
		if m and m:FindFirstChild("Hook",true) and m:FindFirstChild("Shin",true) and game.Lighting.BlackwakeStorm.Enabled and projected(m.EvilEye.Iris.Position) then send("hunter") end
	elseif action == "dead" then
		task.wait(0.4)
		local screen = ui:FindFirstChild("BlackwakeCapture")
		if screen and screen.Enabled and screen.Night.Death.Visible and screen.Night.Result.Visible and screen:FindFirstChild("CaptainBlackwake",true) and screen.Night.Death.TextFits and screen.Night.Result.TextFits then
			send("death UI")
		end
	elseif action == "win" then
		moving = false
		task.wait(0.5)
		send("win UI "..ui.BlackwakeHUD.Run.Status.Text)
	end
end)
probe.OnClientEvent:Connect(function(action)
	if action=="visit" then
		net.Cestovat:FireServer("pristav")
		task.wait(1.5)
		local captain = workspace:FindFirstChild("CaptainBlackwake")
		if captain and captain:FindFirstChild("EvilEye") and workspace:FindFirstChild("GhostSkiff") and captain:FindFirstChild("GnawedLeg") and captain:FindFirstChild("Stitch",true) then
			local iris = 0
			for _,p in captain.EvilEye:GetChildren() do if p.Name == "Iris" then iris += 1 end end
			if iris == 2 and captain.Captain:FindFirstChild("Grin") then send("watching") end
		end
		if ui:FindFirstChild("Sails") and ui:FindFirstChild("Harbor") and not ui.Harbor:FindFirstChild("Song",true) then send("sails") end
	elseif action=="witness" then
		local cap = workspace:FindFirstChild("CaptainBlackwake")
		if cap and not ui.BlackwakeCapture.Enabled and not game.Lighting.BlackwakeStorm.Enabled then send("witness safe") end
	elseif action=="select" then
		net.Plachta:FireServer("cil","hvezda-vlna-slunce")
	elseif action=="jump" then jumpCourse()
	elseif action=="home" then net.Cestovat:FireServer("domov")
	elseif action=="stop" then moving = false end
end)
repeat task.wait(0.2) until ui:FindFirstChild("BlackwakeHUD") and ui:FindFirstChild("Harbor") and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
task.wait(1)
send("ready")
]==]
client.Parent = StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "RunProbeServer"
server.Source = [==[
local tests = game:GetService("StudioTestService")
local RS = game:GetService("ReplicatedStorage")
local probe = RS.RunProbe
local messages, flags, failures = {}, {}, {}
local function note(msg) table.insert(messages, msg) end
local function check(ok, label)
	if ok then note("PASS "..label) else table.insert(failures,label); note("FAIL "..label) end
end
local finished = false
local function done()
	if finished then return end
	finished = true
	tests:EndTest(table.concat(messages," | ").." / failures="..#failures)
end
task.delay(100, function() check(false, "timeout"); done() end)
game:GetService("LogService").MessageOut:Connect(function(msg, kind)
	if not finished and kind == Enum.MessageType.MessageError and #messages < 130 then check(false, msg:sub(1,200)) end
end)
probe.OnServerEvent:Connect(function(player,msg)
	flags[msg] = true
	if #messages < 130 then note(msg) end
end)
local function waitFor(seconds, fun)
	local stop = os.clock()+seconds
	repeat task.wait(0.08) until fun() or os.clock()>stop
	return fun()
end
local function test()
	local player = game.Players:GetPlayers()[1] or game.Players.PlayerAdded:Wait()
	local Data = require(game.ServerScriptService.Server.Systems.Data)
	local Rules = require(game.ServerScriptService.Server.Systems.Parkour)
	local course = require(RS.Shared.Blackwake)
	local K = require(RS.Shared.Krizeni)
	check(K.popis(course.EGG).jmeno=="Rare","rare classification")
	check(waitFor(20, function() return flags.ready and Data.data(player) end),"client and server ready")
	local data = assert(Data.data(player))
	local track = workspace.Harbor.BlackwakeRun
	for i, def in course.PADS do
		local pad = track["Jump"..i]
		assert(pad and pad.CanCollide and pad.CanQuery and pad:GetAttribute("Step")==i and pad.TopSurface==Enum.SurfaceType.Studs)
	end
	check(not RS.Zpravy:FindFirstChild("Pisen") and RS.Zpravy:FindFirstChild("Plachta"),"sails without song handler")
	local function warp(point)
		local c = player.Character
		local r = c.HumanoidRootPart
		r.AssemblyLinearVelocity = Vector3.zero
		c:PivotTo(CFrame.new(point))
	end
	local function land(i)
		warp(course.PADS[i].top+Vector3.new(0,4,0))
		task.wait(0.6)
	end
	probe:FireClient(player,"visit")
	task.wait(2.5)
	check(player:GetAttribute("VPristavu") and flags.watching and flags.sails,"Harbor, watching captain and Sails")
	land(#course.PADS)
	task.wait(0.85)
	check(Data.vajec(data)==0 and not player:GetAttribute("OnCourse"),"skip rejected")
	land(1)
	land(2)
	local original = player.Character
	check(flags.step1 and flags.step2,"ordered landings")
	warp(Vector3.new(50,1,1))
	check(waitFor(2,function() return Rules.lovi(player) end),"water starts pursuit")
	check(waitFor(7,function() return original.Humanoid.Health==0 end),"caught and dead, Home blocked")
	task.wait(0.85)
	check(flags.hunter and flags.grab and flags["death UI"],"moving hunter, grab, 3D death UI")
	check(Data.vajec(data)==0 and #data.melodie==0,"no reward on death")
	check(waitFor(10,function() return player.Character and player.Character~=original and player.Character.Parent and player.Character:FindFirstChild("HumanoidRootPart") and (player.Character.HumanoidRootPart.Position-course.START).Magnitude<18 end),"respawn on pier")
	task.wait(0.65)
	local old = {druh="vodni",konec=os.time()+1000,cas=1000}
	Data.doHnizda(data,1,old)
	probe:FireClient(player,"jump")
	waitFor(25,function() return flags.full or Rules.lovi(player) end)
	check(flags.full and flags["step"..#course.PADS],"physical jumps to treasure")
	check(flags.walked, "crossed all three planks on foot")
	check(flags["eyes on course"], "captain in shot on the course")
	probe:FireClient(player,"stop")
	if not flags.full then
		waitFor(12,function() return player.Character and player.Character.Parent and player.Character:FindFirstChild("HumanoidRootPart") and (player.Character.HumanoidRootPart.Position-course.START).Magnitude<18 end)
		for i=1,#course.PADS do land(i) end
		task.wait(1.2)
	end
	check(flags.full and Data.hnizdo(data,1)==old and #data.melodie==0,"full nest preserved")
	Data.doHnizda(data,1,nil)
	task.wait(1.7)
	local egg = Data.hnizdo(data,1)
	check(egg and egg.druh==course.EGG and Data.vajec(data)==1 and flags.win and data.startHotov,"one usable Magmaw egg")
	check(#data.melodie==1 and data.vzor~="","sail unlock")
	check(not player:GetAttribute("OnCourse") and (player.Character.HumanoidRootPart.Position-course.START).Magnitude<18,"win safe on pier")
	probe:FireClient(player,"home")
	task.wait(1.2)
	check(not player:GetAttribute("VPristavu") and Data.hnizdo(data,1)==egg,"Home with egg")
	-- A second run reaches the treasure but falls in before the claim can finish.
	data.hrad = 1
	flags.chase = nil
	flags.hold = nil
	flags.dead = nil
	for i=1,#course.PADS-1 do land(i) end
	warp(course.PRIZE+Vector3.new(0,4,0))
	check(waitFor(1.7,function() return flags.hold end),"last step pending")
	warp(course.PRIZE+Vector3.new(0,-3.7,9.5))
	check(waitFor(7,function() return flags.dead end),"fall at treasure still fatal")
	check(Data.vajec(data)==1 and Data.hnizdo(data,1)==egg and #data.melodie==1, "old egg kept, no second prize")
end
local ok, err = xpcall(test, debug.traceback)
if not ok then check(false,tostring(err)) end
done()
]==]
server.Parent = SSS
-- Studio CLI can start this script before the initial PlaceIdle transition.
-- Wait until plugin startup has settled so it cannot cancel PlaySolo.
task.wait(7)
print("[Blackwake] starting Play")
local result = tests:ExecutePlayModeAsync("Blackwake")
print("[Blackwake] RESULT", result)
if result == nil then
	task.wait(5)
	local expires = os.clock() + 105
	while not tests.EditModeActive and os.clock() < expires do task.wait(0.5) end
end
-- Second pass: one player dies while the other completes the run.
if result and string.find(tostring(result),"failures=0",1,true) then
	task.wait(3)
	server.Source = [==[
local Players = game.Players
local probe = game.ReplicatedStorage.RunProbe
local tests = game:GetService("StudioTestService")
local course = require(game.ReplicatedStorage.Shared.Blackwake)
local Data = require(game.ServerScriptService.Server.Systems.Data)
local received = {}
local finished = false
local function done(msg)
	if finished then return end
	finished = true
	tests:EndTest(msg)
end
task.delay(70, function() done("FAIL multiplayer timeout") end)
probe.OnServerEvent:Connect(function(player,msg)
	received[player] = received[player] or {}
	received[player][msg] = true
end)
local function test()
	local function bothReady()
		if #Players:GetPlayers() < 2 then return false end
		for _,p in Players:GetPlayers() do
			if not received[p] or not received[p].ready or not Data.data(p) then return false end
		end
		return true
	end
	repeat task.wait(0.2) until bothReady()
	local a,b = table.unpack(Players:GetPlayers())
	local function warp(player, point)
		local c = player.Character
		c.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
		c:PivotTo(CFrame.new(point))
	end
	warp(a,Vector3.new(-72,0,10))
	task.wait(1.2)
	assert(not received[a].chase and a.Character.Humanoid.Health>0,"normal swimming")
	probe:FireAllClients("visit")
	task.wait(2.5)
	assert(received[a].watching and received[b].watching,"captains for both clients")
	probe:FireClient(b,"select")
	warp(a,course.PADS[1].top + Vector3.new(0,4,0))
	task.wait(0.65)
	warp(a,course.PADS[2].top + Vector3.new(0,4,0))
	task.wait(0.65)
	warp(a,Vector3.new(51,1,1))
	task.wait(0.85)
	probe:FireClient(b,"witness")
	for _, pad in course.PADS do
		warp(b,pad.top + Vector3.new(0,4,0))
		task.wait(0.65)
	end
	task.wait(1.7)
	local first, second = Data.data(a), Data.data(b)
	assert(received[a]["death UI"] and not received[b].dead and not received[b].chase and received[b]["witness safe"],"private chase")
	assert(Data.vajec(first)==0 and #first.melodie==0 and Data.vajec(second)==1 and received[b].win,"separate rewards")
	assert(second.vzor=="hvezda-vlna-slunce" and second.cil=="","selected sail")
	done("PASS two clients, open sea, private chase, separate eggs, selected sail")
end
local ok, err = xpcall(test,debug.traceback)
if not ok then done("FAIL "..tostring(err)) end
]==]
	local ok, multi = pcall(function() return tests:ExecuteMultiplayerTestAsync(2, "BlackwakeTwo") end)
	print("[Blackwake] MULTI", ok, multi)
end
