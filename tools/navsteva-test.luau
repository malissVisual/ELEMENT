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
	if kind == Enum.MessageType.MessageError and not msg:find("Kick Message") and not msg:find("CoreGuiChatConnections") and not msg:find("Requested module") and not msg:find("StarterScript") then probe:FireServer("ERROR " .. msg:sub(1, 180)) end
end)
net:WaitForChild("Navsteva").OnClientEvent:Connect(function(z) probe:FireServer("got " .. z.akce) end)
probe.OnClientEvent:Connect(function(what, id, extra)
	if what == "sail" then net.Cestovat:FireServer("navsteva", id)
	elseif what == "heart" then net.Navsteva:FireServer("srdce", id)
	elseif what == "pet" then net.Prani:FireServer(id, extra)
	elseif what == "hi" then net.Pozdravy:FireServer(id)
	elseif what == "buddy" then net.Partak:FireServer("volba", id)
	elseif what == "store" then net.Ozdoba:FireServer("schovat", id)
	elseif what == "go" then net.Cestovat:FireServer(id)
	elseif what == "look" then
		local bar = me.PlayerGui:FindFirstChild("GuestBar", true)
		local cam = workspace.CurrentCamera.CameraType.Name
		probe:FireServer("bar " .. tostring(bar ~= nil and bar.Visible) .. " " .. cam)
	end
end)
net:WaitForChild("Pozdravy").OnClientEvent:Connect(function(z) probe:FireServer("greet " .. z.akce) end)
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
task.delay(130, function() table.insert(out, "FAIL timeout") done() end)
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
	-- Greetings: a high five of two real players gives XP to both buddies, once per pair
	local function xp(p) local t = Data.data(p).tvorove[1] return t.level * 100000 + t.xp end
	probe:FireClient(a, "buddy", 1) probe:FireClient(b, "buddy", 1)
	task.wait(1.5)
	a.Character:PivotTo(b.Character:GetPivot() * CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0))
	task.wait(1)
	local xa, xb = xp(a), xp(b)
	probe:FireClient(a, "hi", "petka")
	task.wait(1.2)
	check(has(b, "greet pozdrav") and not has(b, "greet placnuti"), "friend sees the raised hand")
	probe:FireClient(b, "hi", "petka")
	task.wait(1.5)
	check(has(a, "greet placnuti") and has(b, "greet placnuti"), "high five for both")
	check(xp(a) > xa and xp(b) > xb, "both buddies got XP")
	xa, xb = xp(a), xp(b)
	probe:FireClient(a, "hi", "petka")
	task.wait(1)
	probe:FireClient(b, "hi", "petka")
	task.wait(1.5)
	check(xp(a) == xa and xp(b) == xb, "second high five has no XP")
	-- Decorations: the guest sits, the owner stores the decoration; then sailing away from a swing
	require(S.Dekorace).zkusebne(a)
	task.wait(2)
	local island = require(S.Ostrovy).ostrovHrace(a).obsah
	local function find(kind)
		for _, m in island:GetChildren() do
			if m:GetAttribute("Druh") == kind and m.Name:sub(1, 7) == "Ozdoba_" then return m, m:FindFirstChildWhichIsA("Seat", true) end
		end
	end
	local function human() return b.Character and b.Character:FindFirstChildOfClass("Humanoid") end
	local bench, seat = find("lavicka")
	check(seat ~= nil and #Data.data(a).ozdoby >= 10, "decorations placed (" .. #(Data.data(a).ozdoby or {}) .. ")")
	seat:Sit(human())
	task.wait(1)
	check(human().Sit, "guest sits on the bench")
	probe:FireClient(a, "store", tonumber(bench.Name:sub(8)))
	task.wait(1.5)
	check(find("lavicka") == nil and not human().Sit and human().Health > 0, "bench stored, guest stands safe")
	local swing, swingSeat = find("houpacka")
	local home = swingSeat.Position
	swingSeat:Sit(human())
	task.wait(1.5)
	check(human().Sit, "guest swings")
	probe:FireClient(b, "go", "domov")
	task.wait(3.5)
	check(not human().Sit and (b.Character:GetPivot().Position - home).Magnitude > 60 and b.Character:GetPivot().Position.Y > 0, "sailed home from the swing (" .. math.round((b.Character:GetPivot().Position - home).Magnitude) .. " studs away)")
	check(swing.Parent ~= nil and (swingSeat.Position - home).Magnitude < 1, "swing stayed on the island")
	probe:FireClient(b, "sail", a.UserId)
	task.wait(4)
	check(b:GetAttribute("Hostitel") == a.UserId, "guest is back")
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
