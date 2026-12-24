--!strict
--!nocheck
-- Two-client check of island visits. Run in Edit of a local build: loadstring(source)()
-- It adds temporary scripts named Visit*, plays with two clients and prints [Visit] RESULT.
local SSS, RS = game.ServerScriptService, game.ReplicatedStorage
for _, place in { SSS, RS, game.StarterPlayer.StarterPlayerScripts } do
	for _, d in place:GetChildren() do
		if d.Name:sub(1, 10) == "VisitProbe" then d:Destroy() end
	end
end
local event = Instance.new("RemoteEvent")
event.Name = "VisitProbe"
event.Parent = RS
local client = Instance.new("LocalScript")
client.Name = "VisitProbeClient"
client.Source = [==[
local me, RS = game.Players.LocalPlayer, game.ReplicatedStorage
local probe, net = RS:WaitForChild("VisitProbe"), RS:WaitForChild("Zpravy")
game:GetService("LogService").MessageOut:Connect(function(msg, kind)
	if kind == Enum.MessageType.MessageError and not msg:find("Kick Message") and not msg:find("Requested module") and not msg:find("StarterScript") then probe:FireServer("ERROR " .. msg:sub(1, 180)) end
end)
net:WaitForChild("Navsteva").OnClientEvent:Connect(function(z) probe:FireServer("got " .. z.akce) end)
probe.OnClientEvent:Connect(function(what, id, extra)
	if what == "sail" then net.Cestovat:FireServer("navsteva", id)
	elseif what == "heart" then net.Navsteva:FireServer("srdce", id)
	elseif what == "pet" then net.Prani:FireServer(id, extra)
	elseif what == "look" then
		local bar = me.PlayerGui:FindFirstChild("GuestBar", true)
		local cam = workspace.CurrentCamera.CameraType.Name
		probe:FireServer("bar " .. tostring(bar ~= nil and bar.Visible) .. " " .. cam)
	end
end)
probe:FireServer("ready")
]==]
client.Parent = game.StarterPlayer.StarterPlayerScripts
local server = Instance.new("Script")
server.Name = "VisitProbeServer"
server.Source = [==[
local Players, Http = game.Players, game:GetService("HttpService")
local tests = game:GetService("StudioTestService")
local ok, args = pcall(function() return tests:GetTestArgs() end)
if not ok or args ~= "Visit" then return end
local probe = game.ReplicatedStorage.VisitProbe
local S = game.ServerScriptService.Server.Systems
local Data, Tvorove = require(S.Data), require(S.Tvorove)
local got, out, over = {}, {}, false
probe.OnServerEvent:Connect(function(p, msg)
	got[p] = got[p] or {}
	table.insert(got[p], msg)
	if msg:sub(1, 5) == "ERROR" then table.insert(out, "FAIL " .. msg) end
end)
local function has(p, msg) return got[p] ~= nil and table.find(got[p], msg) ~= nil end
local function done()
	if over then return end
	over = true
	tests:EndTest(table.concat(out, " | "))
end
local function check(v, name) table.insert(out, (v and "PASS " or "FAIL ") .. name) end
task.delay(75, function() table.insert(out, "FAIL timeout") done() end)
local function ready()
	local list = Players:GetPlayers()
	if #list < 2 then return false end
	for _, p in list do if not has(p, "ready") or not Data.data(p) or not p.Character then return false end end
	return true
end
local good, err = xpcall(function()
	repeat task.wait(0.3) until ready()
	task.wait(3)
	local a, b = table.unpack(Players:GetPlayers())
	for _, p in { a, b } do
		local d = Http:JSONDecode(Http:JSONEncode(Data.data(p)))
		d.startHotov, d.zlato, d.jidlo = true, 500, 300
		d.habitaty = { { id = 1, element = "Ohen", uroven = 2, o = 1, x = 20, z = -19 } }
		d.tvorove = { { id = 1, druh = "ohnivy", level = 5, domov = 1 } }
		Data.zkusebniProfil(p, d)
		Tvorove.obnovit(p)
	end
	task.wait(3)
	probe:FireClient(b, "heart", a.UserId)
	task.wait(1)
	check((Data.data(a).srdce or 0) == 0, "no heart from far away")
	probe:FireClient(b, "sail", a.UserId)
	task.wait(4)
	check(b:GetAttribute("Hostitel") == a.UserId, "guest arrived")
	check(b:GetAttribute("MuzeSrdce") == true, "guest may give a heart")
	check(has(a, "got prisel"), "owner told about the guest")
	probe:FireClient(b, "look") probe:FireClient(a, "look")
	task.wait(1)
	check(has(b, "bar true Custom"), "guest bar and free camera (" .. tostring(got[b][#got[b]]) .. ")")
	check(has(a, "bar false Custom"), "owner has no guest bar (" .. tostring(got[a][#got[a]]) .. ")")
	local ga, gb = Data.data(a).zlato, Data.data(b).zlato
	probe:FireClient(b, "heart", a.UserId)
	task.wait(1.2)
	check(Data.data(a).srdce == 1 and Data.data(a).zlato == ga + 10 and Data.data(b).zlato == gb + 10, "one heart, 10 gold each")
	probe:FireClient(b, "heart", a.UserId)
	task.wait(1.2)
	check(Data.data(a).srdce == 1 and Data.data(b).zlato == gb + 10, "second heart rejected")
	probe:FireClient(b, "heart", b.UserId)
	probe:FireClient(b, "heart", 0 / 0)
	probe:FireClient(b, "sail", 1.5)
	task.wait(1)
	check((Data.data(b).srdce or 0) == 0 and b:GetAttribute("Hostitel") == a.UserId, "own heart and nonsense rejected")
	a:Kick("test")
	task.wait(3)
	local h = b.Character and b.Character:FindFirstChildOfClass("Humanoid")
	check(b:GetAttribute("Hostitel") == nil and has(b, "got zavreno") and h ~= nil and h.Health > 0, "owner left, guest is safe in the harbor")
	table.insert(out, "guest at " .. tostring(b.Character:GetPivot().Position))
end, debug.traceback)
if not good then table.insert(out, "FAIL " .. tostring(err)) end
done()
]==]
server.Parent = SSS
task.wait(2)
print("[Visit] RESULT", pcall(function()
	return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "Visit")
end))
for _, d in { event, client, server } do d:Destroy() end
