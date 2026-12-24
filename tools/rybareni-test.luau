--!strict
--!nocheck
-- Two-client check of fishing. Run in Edit of a local build: loadstring(source)()
-- It adds temporary scripts named FishProbe*, plays with two clients and prints [Fish] RESULT.
local SSS, RS = game.ServerScriptService, game.ReplicatedStorage
for _, place in { SSS, RS, game.StarterPlayer.StarterPlayerScripts } do
	for _, d in place:GetChildren() do
		if d.Name:sub(1, 9) == "FishProbe" then d:Destroy() end
	end
end
local event = Instance.new("RemoteEvent")
event.Name = "FishProbe"
event.Parent = RS
local client = Instance.new("LocalScript")
client.Name = "FishProbeClient"
client.Source = [==[
local me, RS = game.Players.LocalPlayer, game.ReplicatedStorage
local probe, net = RS:WaitForChild("FishProbe"), RS:WaitForChild("Zpravy")
local fish, auto = net:WaitForChild("Rybareni"), true
game:GetService("LogService").MessageOut:Connect(function(msg, kind)
	if kind == Enum.MessageType.MessageError and not msg:find("Kick Message") and not msg:find("CoreGuiChatConnections") and not msg:find("Requested module") and not msg:find("StarterScript") then probe:FireServer("ERROR " .. msg:sub(1, 180)) end
end)
fish.OnClientEvent:Connect(function(z)
	probe:FireServer((z.hrac == me and "me " or "friend ") .. z.akce)
	if z.hrac ~= me or not auto then return end
	if z.akce == "zaber" then task.wait(0.3) fish:FireServer("sekl")
	elseif z.akce == "tah" then task.wait(z.doba + 0.2) fish:FireServer("vytahl") end
end)
local function rods()
	local n = 0
	for _, d in workspace.Fishing:GetChildren() do if d.Name == "FishingRod" then n += 1 end end
	return n
end
-- Rods are drawn only in view and the camera does not follow the player when Studio is not rendering
local function aim()
	local at = me.Character:GetPivot().Position
	workspace.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(0, 14, 22), at)
	task.wait(0.3)
end
probe.OnClientEvent:Connect(function(what, id)
	if what == "cast" then fish:FireServer("nahodil", id)
	elseif what == "stop" then fish:FireServer("dost")
	elseif what == "say" then fish:FireServer(id)
	elseif what == "auto" then auto = id
	elseif what == "go" then net.Cestovat:FireServer(id)
	elseif what == "rods" then aim() probe:FireServer("rods " .. rods())
	elseif what == "free" then
		local h = me.Character.Humanoid
		probe:FireServer("free " .. tostring(h.AutoRotate and not RS.FishingInput.Enabled))
	end
end)
probe:FireServer("ready")
]==]
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "FishProbeServer"
server.Source = [==[
local Players = game.Players
local tests = game:GetService("StudioTestService")
local ok, args = pcall(function() return tests:GetTestArgs() end)
if not ok or args ~= "Fish" then return end
local probe = game.ReplicatedStorage.FishProbe
local S = game.ServerScriptService.Server.Systems
local Data = require(S.Data)
local Ryby = require(game.ReplicatedStorage.Shared.Ryby)
local got, out, over = {}, {}, false
probe.OnServerEvent:Connect(function(p, msg)
	got[p] = got[p] or {}
	table.insert(got[p], msg)
	if msg:sub(1, 5) == "ERROR" then table.insert(out, "FAIL " .. msg) end
end)
local function count(p, msg)
	local n = 0
	for _, m in got[p] or {} do if m == msg then n += 1 end end
	return n
end
local function done()
	if over then return end
	over = true
	tests:EndTest(table.concat(out, " | "))
end
local function check(v, name) table.insert(out, (v and "PASS " or "FAIL ") .. name) end
task.delay(150, function() table.insert(out, "FAIL timeout") done() end)
local function ready()
	local list = Players:GetPlayers()
	if #list < 2 then return false end
	for _, p in list do if count(p, "ready") == 0 or not Data.data(p) or not p.Character then return false end end
	return true
end
local function where(p) return p:GetAttribute("Rybari") end
local function to(p, id) p.Character:PivotTo(Ryby.misto(id).sed * CFrame.new(0, 3.6, 2.5)) end
local good, err = xpcall(function()
	repeat task.wait(0.3) until ready()
	task.wait(3)
	local a, b = table.unpack(Players:GetPlayers())
	probe:FireClient(a, "go", "pristav") probe:FireClient(b, "go", "pristav")
	task.wait(4)
	to(a, "p1") to(b, "p1")
	task.wait(1)
	probe:FireClient(a, "cast", "p1")
	task.wait(1)
	probe:FireClient(b, "cast", "p1")
	task.wait(1)
	check(where(a) == "p1" and where(b) == nil, "one spot, one player")
	to(b, "p2")
	task.wait(1)
	probe:FireClient(b, "cast", "p2")
	task.wait(1.5)
	check(where(b) == "p2", "friend sits next to me")
	probe:FireClient(a, "rods") probe:FireClient(b, "rods")
	task.wait(0.7)
	check(count(a, "rods 2") == 1 and count(b, "rods 2") == 1, "both see two rods (" .. got[a][#got[a]] .. ")")
	local fa, fb = Data.data(a).jidlo + Data.data(a).zlato, Data.data(b).jidlo + Data.data(b).zlato
	local limit = os.clock() + 40
	repeat task.wait(0.3) until (count(a, "me ulovek") > 0 and count(b, "me ulovek") > 0) or os.clock() > limit
	check(count(a, "me ulovek") > 0 and count(b, "me ulovek") > 0, "both caught something")
	check(count(a, "friend ulovek") > 0 and count(b, "friend ulovek") > 0, "both saw the friend's catch")
	task.wait(1)
	check(Data.data(a).jidlo + Data.data(a).zlato > fa and Data.data(b).jidlo + Data.data(b).zlato > fb, "both got the reward")
	-- Someone else's messages, nonsense and spam change nothing
	probe:FireClient(b, "auto", false)
	for _, x in { "vytahl", "ulovek", 0 / 0, { 1 } } do probe:FireClient(b, "say", x) task.wait(0.3) end
	check(where(a) == "p1" and where(b) == "p2", "nonsense changes nothing")
	-- Walking away and the freed spot
	a.Character:PivotTo(a.Character:GetPivot() + Vector3.new(0, 0, 0) - Ryby.misto("p1").sed.LookVector * 12)
	task.wait(1.5)
	check(where(a) == nil and count(a, "me ulovek") > 0, "walking away ends it")
	probe:FireClient(a, "free")
	task.wait(0.7)
	check(count(a, "free true") == 1, "controls are back")
	probe:FireClient(b, "stop")
	task.wait(1)
	to(b, "p1")
	task.wait(1)
	probe:FireClient(b, "cast", "p1")
	task.wait(1.5)
	check(where(b) == "p1", "the freed spot can be used")
	-- Death and leaving
	b.Character.Humanoid.Health = 0
	task.wait(1)
	check(where(b) == nil, "death ends it")
	to(a, "p1")
	task.wait(1)
	probe:FireClient(a, "cast", "p1")
	task.wait(1.5)
	check(where(a) == "p1", "spot free after death")
	repeat task.wait(0.3) until b.Character and b.Character:FindFirstChildOfClass("Humanoid") and b.Character.Humanoid.Health > 0
	a:Kick("test")
	task.wait(6)
	to(b, "p1")
	task.wait(1)
	probe:FireClient(b, "rods")
	task.wait(0.8)
	probe:FireClient(b, "cast", "p1")
	task.wait(1.5)
	check(count(b, "rods 0") == 1, "no rod left behind")
	check(where(b) == "p1", "spot free after leaving")
end, debug.traceback)
if not good then table.insert(out, "FAIL " .. tostring(err)) end
done()
]==]
server.Parent = SSS
task.wait(2)
print("[Fish] RESULT", pcall(function()
	return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "Fish")
end))
for _, d in { event, client, server } do d:Destroy() end
