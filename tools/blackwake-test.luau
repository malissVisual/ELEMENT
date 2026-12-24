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
if workspace:GetAttribute("ExportPose") then exportPose() end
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
local last = {id="", step=0, at=0}
local moving, captainSeen, drill, on, current = false, 0, true, 0, course.COURSES[1]
local function projected(p)
	local point, visible = workspace.CurrentCamera:WorldToViewportPoint(p)
	return visible and point.Z > 0
end
-- Walks and jumps with the real character. Progress comes only from the server's step events.
local function jumpCourse(id)
	-- The first landing can be reported before this walker starts, do not forget it.
	current, captainSeen = course.find(id), 0
	on = if last.id == id and os.clock()-last.at < 4 then last.step else 0
	local pads = current.pads
	local deadline, jumps, nextJump, reached = os.clock()+(if id=="blackwake" then 60 else 150), 0, 0, {}
	moving = true
	local dodge = false
	local flat = Vector3.new(1,0,1)
	local function half(pad) return math.min(pad.size.X, pad.size.Z)/2 end
	Run:BindToRenderStep("QAJump", Enum.RenderPriority.Input.Value+10, function()
		local c = pl.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if not moving or os.clock() > deadline then
			Run:UnbindFromRenderStep("QAJump")
			if h then h:Move(Vector3.zero,false) end
			send("End of movement "..id.." step "..on.." jumps "..jumps.." captain seen "..captainSeen)
			moving = false
			return
		end
		if not h or not root or h.Health <= 0 or root.Anchored then return end
		local now = workspace:GetServerTimeNow()
		local grounded = h.FloorMaterial ~= Enum.Material.Air
		local own, target = pads[on], pads[on+1]
		-- On the last pad walk to the egg. On a plank walk to its end before looking further.
		if own and own.exit and not reached[on] then
			local way = (own.exit - root.Position)*flat
			if way.Magnitude < 0.6 then reached[on] = true end
			h:Move(way.Unit,false)
			return
		end
		if not target then
			local way = (current.prize - root.Position)*flat
			h:Move(if way.Magnitude > 2.4 then way.Unit else Vector3.zero,false)
			return
		end
		if own and own.launch then
			local way = (own.top - root.Position)*flat
			h:Move(if grounded and way.Magnitude > 0.8 then way.Unit else Vector3.zero,false)
			return
		end
		if target.exit then
			h:Move(((target.exit - root.Position)*flat).Unit,false)
			return
		end
		-- Tentacles sweep the deck: jump over an arm on the spot, like a player would.
		local s = current.sweep
		if s and own and half(own) > 6 then
			if not grounded and dodge then
				h:Move(Vector3.zero,false)
				return
			end
			dodge = false
			local at = (root.Position - s.center)*flat
			if at.Magnitude < s.length + 1 then
				for arm = 1, s.arms do
					local function ahead(t)
						local a = course.sweepAngle(s, t) + (arm-1)*2*math.pi/s.arms
						local dir = Vector3.new(math.cos(a), 0, math.sin(a))
						return if at:Dot(dir) > 0 then math.abs(at:Cross(dir).Y) else math.huge
					end
					if ahead(now+0.12) < 1.5 or ahead(now+0.25) < 1.2 then
						dodge = true
						h.Jump = true
						h:Move(Vector3.zero,false)
						return
					end
				end
			end
		else
			dodge = false
		end
		local way = (course.place(target, now+(if grounded then 0.45 else 0)).Position - root.Position)*flat
		if on == 0 or not grounded then
			h:Move(if way.Magnitude > 0.4 then way.Unit else Vector3.zero,false)
			return
		end
		local ownAt = course.place(own, now)
		local toEdge = half(own) - ((root.Position - ownAt.Position)*flat).Magnitude
		if way.Magnitude > 0.1 then
			-- Distance to its real edge in the walking direction
			local at = ownAt:PointToObjectSpace(root.Position)
			local dir = ownAt:VectorToObjectSpace(way.Unit)
			local function along(p, d, h) return if math.abs(d) < 0.01 then math.huge else (h - p*math.sign(d))/math.abs(d) end
			toEdge = math.min(along(at.X, dir.X, own.size.X/2), along(at.Z, dir.Z, own.size.Z/2))
		end
		-- At the very edge of its own pad there is nowhere closer to go: 6.8 is still well inside a normal jump.
		local ready = way.Magnitude - half(target) <= (if toEdge <= 0.9 then 6.8 else 5.9) and course.solid(target, now+0.45) > 0 and course.solid(target, now+1.1) > 0
			and course.place(target, now+0.45).Position.Y - ownAt.Position.Y < 4.1
		if ready and os.clock() >= nextJump then
			nextJump = os.clock()+0.35
			jumps += 1
			h.Jump = true
			h:Move(way.Unit,false)
		else
			local go = if toEdge > 0.6 or (own.exit and way.Magnitude > 0.5) then way.Unit else Vector3.zero
			if go == Vector3.zero and half(own) > 6 then
				-- A tentacle can throw it into a far corner of the deck: follow the edge to the spot nearest to the goal.
				local goal = ownAt:PointToObjectSpace(course.place(target, now).Position)
				local x, z = math.max(own.size.X/2-0.8, 0), math.max(own.size.Z/2-0.8, 0)
				local near = (ownAt * Vector3.new(math.clamp(goal.X,-x,x), 0, math.clamp(goal.Z,-z,z)) - root.Position)*flat
				if near.Magnitude > 1.2 then go = near.Unit end
			end
			h:Move(go,false)
		end
	end)
end
net.Blackwake.OnClientEvent:Connect(function(action, val, id)
	if action=="step" then on = val; last = {id=id, step=val, at=os.clock()} end
	if action ~= "pursue" then send(action..(if action=="step" then tostring(val) else "")) end
	if action=="step" and val==#current.pads then send("top "..id) end
	if action=="step" and moving then
		local m = workspace:FindFirstChild("CaptainBlackwake")
		if m and projected(m.EvilEye.Iris.Position) then captainSeen += 1 end
		if val==#current.pads and captainSeen >= #current.pads-4 then send("eyes on course") end
	end
	if action == "chase" and drill then
		drill = false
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
	elseif action == "win" or action == "again" then
		moving = false
		send(action.." "..id)
		task.wait(0.5)
		send("win UI "..ui.BlackwakeHUD.Run.Status.Text)
	end
end)
probe.OnClientEvent:Connect(function(action, id)
	if action=="visit" then
		net.Cestovat:FireServer("pristav")
		task.wait(1.5)
		local captain = workspace:FindFirstChild("CaptainBlackwake")
		if captain and captain:FindFirstChild("EvilEye") and workspace:FindFirstChild("GhostSkiff") and captain:FindFirstChild("GnawedLeg") and captain:FindFirstChild("Stitch",true) then
			local iris = 0
			for _,p in captain.EvilEye:GetChildren() do if p.Name == "Iris" then iris += 1 end end
			if iris == 2 and captain.Captain:FindFirstChild("Grin") then send("watching") end
		end
		if ui:FindFirstChild("SailsButton") and ui:FindFirstChild("SailsWindow") and ui:FindFirstChild("Harbor") and not ui.Harbor:FindFirstChild("Song",true) then send("sails") end
	elseif action=="witness" then
		local cap = workspace:FindFirstChild("CaptainBlackwake")
		if cap and not ui.BlackwakeCapture.Enabled and not game.Lighting.BlackwakeStorm.Enabled then send("witness safe") end
	elseif action=="select" then
		net.Plachta:FireServer("cil","hvezda-vlna-slunce")
	elseif action=="jump" then jumpCourse(id)
	elseif action=="gate" then
		task.wait(1.6)
		for _, c in course.COURSES do
			local wall = workspace.Harbor["Track_"..c.id]:FindFirstChild("Wall",true)
			-- A course that is under water has no gate in the world: nobody can start on it.
			send("gate "..c.id..(if not wall or wall.CanCollide then " shut" else " open"))
		end
		send("banner "..tostring(ui.EggHunt.Invite.Visible))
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
task.delay(560, function() check(false, "timeout"); done() end)
game:GetService("LogService").MessageOut:Connect(function(msg, kind)
	if not finished and kind == Enum.MessageType.MessageError and #messages < 400 then check(false, msg:sub(1,200)) end
end)
probe.OnServerEvent:Connect(function(player,msg)
	flags[msg] = true
	if #messages < 400 then note(msg) end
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
	local first = course.find("blackwake")
	check(K.popis(first.egg).jmeno=="Rare" and K.popis(course.find("lagoon").egg).jmeno=="Epic" and K.popis(course.find("kraken").egg).jmeno=="Epic","egg rarities")
	workspace:SetAttribute("LovTrat","blackwake")
	workspace:SetAttribute("LovFaze","closed")
	check(waitFor(20, function() return flags.ready and Data.data(player) end),"client and server ready")
	local Lov = require(RS.Shared.Lov)
	local function solid(id)
		local n = 0
		for i in course.find(id).pads do
			if workspace.Harbor["Track_"..id]["Step_"..i]["Jump"..i].CanCollide then n += 1 end
		end
		return n
	end
	task.wait(0.3)
	if Lov.PIRATE then check(solid("blackwake")+solid("lagoon")+solid("kraken")==0,"empty sea outside a hunt") end
	workspace:SetAttribute("LovFaze","lobby")
	task.wait(0.3)
	check(solid("blackwake")==18 and (not Lov.PIRATE or solid("lagoon")+solid("kraken")==0),"only this hunt's course is out")
	local data = assert(Data.data(player))
	for _, c in course.COURSES do
		local track = workspace.Harbor["Track_"..c.id]
		for i in c.pads do
			local pad = track["Step_"..i]["Jump"..i]
			assert(pad and pad.CanQuery and pad:GetAttribute("Step")==i and pad.TopSurface==Enum.SurfaceType.Studs)
		end
	end
	note("harbor parts "..#workspace.Harbor:GetDescendants())
	check(not RS.Zpravy:FindFirstChild("Pisen") and RS.Zpravy:FindFirstChild("Plachta"),"sails without song handler")
	local function warp(point)
		local c = player.Character
		local r = c.HumanoidRootPart
		r.AssemblyLinearVelocity = Vector3.zero
		c:PivotTo(CFrame.new(point))
	end
	local function land(i)
		warp(course.place(first.pads[i], workspace:GetServerTimeNow()+0.2).Position+Vector3.new(0,4,0))
		task.wait(0.6)
	end
	local function climb(list: {string})
		-- The other two courses with the real character. A death on the way is allowed, the walker carries on.
		for _, id in list do
			local c = course.find(id)
			waitFor(12,function() return player.Character and player.Character.Parent and player.Character:FindFirstChild("HumanoidRootPart") and player.Character.Humanoid.Health>0 end)
			workspace:SetAttribute("LovTrat",id)
			for n=1,3 do Data.doHnizda(data,n,nil) end
			data.lov = 0
			task.wait(1)
			warp(c.start+Vector3.new(0,4,0))
			task.wait(1)
			probe:FireClient(player,"jump",id)
			waitFor(155,function() return flags["win "..id] end)
			check(flags["top "..id],"physical jumps up "..id)
			local prize = Data.hnizdo(data,1)
			check(flags["win "..id] and prize and prize.druh==c.egg and data.lov>0,"epic egg from "..id)
			if id=="kraken" then check(flags.check,"checkpoint on the deck") end
		end
	end
	local only = workspace:GetAttribute("OnlyCourse")
	if only then
		workspace:SetAttribute("LovFaze","open")
		probe:FireClient(player,"visit")
		task.wait(2.5)
		climb({only})
		return
	end
	probe:FireClient(player,"visit")
	task.wait(2.5)
	check(player:GetAttribute("VPristavu") and flags.watching and flags.sails,"Harbor, watching captain and Sails")
	land(1)
	land(2)
	check(not flags.step1 and not player:GetAttribute("OnCourse"),"no run while the gate is shut")
	workspace:SetAttribute("LovFaze","open")
	flags["gate blackwake open"] = nil
	probe:FireClient(player,"gate")
	check(waitFor(4,function() return flags["gate blackwake open"] and flags["gate lagoon shut"] and flags["gate kraken shut"] end),"only the chosen gate opens")
	land(#first.pads)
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
	check(waitFor(10,function() return player.Character and player.Character~=original and player.Character.Parent and player.Character:FindFirstChild("HumanoidRootPart") and (player.Character.HumanoidRootPart.Position-first.start).Magnitude<18 end),"respawn on pier")
	task.wait(0.65)
	local old = {druh="vodni",konec=os.time()+1000,cas=1000}
	Data.doHnizda(data,1,old)
	-- The crew of this hunt already paid on another server: two mates wait here, but no gold comes again
	local paid = math.floor(workspace:GetServerTimeNow()/600)
	local goldBefore, gemsBefore = data.zlato, data.gemy
	data.lovParta = paid
	workspace:SetAttribute("LovParta",2)
	probe:FireClient(player,"jump","blackwake")
	waitFor(60,function() return flags.full or Rules.lovi(player) end)
	check(flags.full and flags["step"..#first.pads],"physical jumps to treasure")
	check(data.lov==0,"full nest does not use up the hunt")
	check(flags["eyes on course"], "captain in shot on the course")
	probe:FireClient(player,"stop")
	if not flags.full then
		waitFor(12,function() return player.Character and player.Character.Parent and player.Character:FindFirstChild("HumanoidRootPart") and (player.Character.HumanoidRootPart.Position-first.start).Magnitude<18 end)
		for i=1,#first.pads do land(i) end
		task.wait(1.2)
	end
	check(flags.full and Data.hnizdo(data,1)==old and #data.melodie==0,"full nest preserved")
	Data.doHnizda(data,1,nil)
	task.wait(1.7)
	local egg = Data.hnizdo(data,1)
	check(egg and egg.druh==first.egg and Data.vajec(data)==1 and flags.win and data.startHotov,"one usable Magmaw egg")
	check(data.lov==math.floor(workspace:GetServerTimeNow()/600) or data.lov==math.floor(workspace:GetServerTimeNow()/600)-1,"hunt marked as claimed")
	check(data.zlato==goldBefore and data.gemy==gemsBefore and data.lovParta==paid,"crew pays once per hunt")
	workspace:SetAttribute("LovParta",nil)
	check(string.find(workspace.Harbor.HuntBoard.Panel.Gui.List.Place1.Text,"1. ",1,true)==1,"finisher on the board")
	check(#data.melodie==1 and data.vzor~="","sail unlock")
	check(not player:GetAttribute("OnCourse") and (player.Character.HumanoidRootPart.Position-first.start).Magnitude<18,"win safe on pier")
	probe:FireClient(player,"home")
	task.wait(1.2)
	check(not player:GetAttribute("VPristavu") and Data.hnizdo(data,1)==egg,"Home with egg")
	-- A second run reaches the treasure but falls in before the claim can finish.
	data.hrad = 1
	flags.chase = nil
	flags.hold = nil
	flags.dead = nil
	for i=1,#first.pads-1 do land(i) end
	warp(first.prize+Vector3.new(0,4,0))
	check(waitFor(1.7,function() return flags.hold end),"last step pending")
	warp(first.prize+Vector3.new(0,-3.7,9.5))
	check(waitFor(7,function() return flags.dead end),"fall at treasure still fatal")
	check(Data.vajec(data)==1 and Data.hnizdo(data,1)==egg and #data.melodie==1, "old egg kept, no second prize")
	climb({"lagoon","kraken"})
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
	local expires = os.clock() + 580
	while not tests.EditModeActive and os.clock() < expires do task.wait(0.5) end
end
if workspace:GetAttribute("OnePlayer") then return result end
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
task.delay(110, function() done("FAIL multiplayer timeout") end)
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
	local first = course.find("blackwake")
	workspace:SetAttribute("LovTrat","blackwake")
	workspace:SetAttribute("LovFaze","open")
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
	warp(a,first.pads[1].top + Vector3.new(0,4,0))
	task.wait(0.65)
	warp(a,first.pads[2].top + Vector3.new(0,4,0))
	task.wait(0.65)
	warp(a,Vector3.new(51,1,1))
	task.wait(0.85)
	probe:FireClient(b,"witness")
	for _, pad in first.pads do
		warp(b,course.place(pad, workspace:GetServerTimeNow()+0.2).Position + Vector3.new(0,4,0))
		task.wait(0.65)
	end
	task.wait(1.7)
	local mine, second = Data.data(a), Data.data(b)
	assert(received[a]["death UI"] and not received[b].dead and not received[b].chase and received[b]["witness safe"],"private chase")
	assert(Data.vajec(mine)==0 and #mine.melodie==0 and Data.vajec(second)==1 and received[b].win,"separate rewards")
	assert(second.vzor=="hvezda-vlna-slunce" and second.cil=="","selected sail")
	-- The first player comes back and finishes too: both get crew gold once
	local ga, gb = mine.zlato, second.zlato
	repeat task.wait(0.2) until a.Character and a.Character:FindFirstChild("HumanoidRootPart") and a.Character.Humanoid.Health>0 and not a:GetAttribute("OnCourse")
	task.wait(1.2)
	for _, pad in first.pads do
		warp(a,course.place(pad, workspace:GetServerTimeNow()+0.2).Position + Vector3.new(0,4,0))
		task.wait(0.65)
	end
	task.wait(1.7)
	assert(Data.vajec(mine)==1,"second finisher has an egg")
	assert(mine.zlato>=ga+60 and second.zlato>=gb+60 and mine.lovParta==second.lovParta and (mine.lovParta or 0)>0,"crew gold for both "..(mine.zlato-ga).." "..(second.zlato-gb))
	done("PASS two clients, crew gold, open sea, private chase, separate eggs, selected sail")
end
local ok, err = xpcall(test,debug.traceback)
if not ok then done("FAIL "..tostring(err)) end
]==]
	local ok, multi = pcall(function() return tests:ExecuteMultiplayerTestAsync(2, "BlackwakeTwo") end)
	print("[Blackwake] MULTI", ok, multi)
end
