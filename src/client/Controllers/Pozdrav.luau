--!strict
-- A short local greeting. Only one nearby pet moves. No profile writes or remotes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Pohyb = require(script.Parent.Parent.PohybMazlicka)
local player = Players.LocalPlayer
local Pozdrav = {}
local running = false
local last: {[Model]: number} = setmetatable({}, {__mode="k"}) :: any
local function walking(): Vector3?
    local char = player.Character
    local h = char and char:FindFirstChildOfClass("Humanoid")
    local gui = player:FindFirstChildOfClass("PlayerGui")
    local build = gui and gui:FindFirstChild("IslandBuilder")
    if build and build:IsA("ScreenGui") and build.Enabled then return nil end
    if not char or not h or h.Health <= 0 then return nil end
    return char:GetPivot().Position
end

-- In the standalone gallery a model is static XML and has its pivot at the center.
local function nearest(point: Vector3, gallery: Instance?): (Model?, CFrame, number)
    local pet: Model? = nil
    local ground = CFrame.identity
    local turn = 0
    local distance = if gallery then 7 else 14
    local function consider(m: Instance?)
        if not m or not m:IsA("Model") or not m:FindFirstChild("Head") then return end
        local center = m:GetPivot()
        local delta = center:PointToObjectSpace(point)
        if delta.Z > 1 or math.abs(delta.Y) > 8 then return end
        local d = Vector2.new(delta.X,delta.Z).Magnitude
        if d >= distance then return end
        distance = d
        pet = m
        if gallery then
            local cf,size = m:GetBoundingBox()
            ground = cf * CFrame.new(0,-size.Y/2,0)
        else
            ground = center
        end
        turn = math.clamp(math.atan2(-delta.X,math.max(1,-delta.Z)),-0.48,0.48)
    end
    if gallery then
        for _,m in gallery:GetChildren() do consider(m) end
    else
        local islands = workspace:FindFirstChild("Ostrovy")
        if islands then
            for _,island in islands:GetChildren() do
                local content = island:FindFirstChild("Obsah")
                if not content then continue end
                for _,plot in content:GetChildren() do
                    local floor = plot:GetAttribute("Podlaha")
                    if typeof(floor) ~= "CFrame" or (floor.Position-point).Magnitude > 45 then continue end
                    -- Habitat (od 0.29.0) ma mazlicku vic: kazdy je model Tvor_<id> primo ve slozce habitatu
                    for _,holder in plot:GetChildren() do
                        if string.sub(holder.Name,1,5)=="Tvor_" then consider(holder:FindFirstChild("Vzhled")) end
                    end
                end
            end
        end
    end
    return pet,ground,turn
end

-- A guest has landed: every pet on the island waves (Controllers/Navstevy adds the hop afterwards).
function Pozdrav.vitat(island: Instance)
    local content = island:FindFirstChild("Obsah")
    local camera = workspace.CurrentCamera
    if not content or not camera then return end
    for _,plot in content:GetChildren() do
        local floor = plot:GetAttribute("Podlaha")
        if typeof(floor) ~= "CFrame" or (floor.Position-camera.CFrame.Position).Magnitude > 220 then continue end
        for _,pet in plot:GetChildren() do
            if pet:IsA("Model") and string.sub(pet.Name,1,5)=="Tvor_" then
                Pohyb.naladit(pet,"mava",2.2,math.random()*0.5)
            end
        end
    end
end

local function smooth(t: number): number
    local u = math.clamp(t,0,1)
    return u*u*(3-2*u)
end

function Pozdrav.start(gallery: Instance?, enabled: (() -> boolean)?)
    if running then return end
    running = true
    local nextScan = 0
    local nextFrame = 0
    local start = 0
    local active: Model? = nil
    local home, floor = CFrame.identity,CFrame.identity
    local yaw = 0
    local previous: Model? = nil
    -- In the game the pet's outer model (Tvor_<id>) may keep turning toward the player while the
    -- inner model greets, so the pose is kept relative to the outer model.
    local holder: Model? = nil
    local rel = CFrame.identity
    RunService.Heartbeat:Connect(function()
        local t = os.clock()
        if t < nextFrame then return end
        nextFrame = t + 1/30
        local m = active
        if m then
            local age = t-start
            if not m:IsDescendantOf(workspace) then
                active = nil
                return
            end
            local point = walking()
            local outer = holder
            if outer then
                home = outer:GetPivot()*rel
                floor = home
                if point then
                    local delta = home:PointToObjectSpace(point)
                    yaw = math.clamp(math.atan2(-delta.X,math.max(1,-delta.Z)),-0.48,0.48)
                end
            end
            if age >= 1.65 or (enabled and not enabled()) or not point then
                m:PivotTo(home)
                active = nil
                return
            end
            -- Turn, spring upward with a ballistic arc, then settle and face forward.
            local look = smooth(age/.31)*(1-smooth((age-1.10)/.55))
            local u = math.clamp((age-.29)/.46,0,1)
            local hop = 4*u*(1-u)
            local lift = (if gallery then .40 else .72)*hop
            local tilt = .10*hop*math.sin(math.pi*2*u)
            local pose = CFrame.new(0,lift,0)*CFrame.Angles(0,yaw*look,0)*CFrame.Angles(0,0,tilt)
            m:PivotTo(floor*pose*floor:ToObjectSpace(home))
        elseif t >= nextScan then
            nextScan = t+.30
            if enabled and not enabled() then previous=nil return end
            local point = walking()
            if not point then previous=nil return end
            local target,origin,angle = nearest(point,gallery)
            if target == previous then return end
            previous = target
            if not target or t-(last[target] or -100)<14 then return end
            last[target] = t
            start,active,home,floor,yaw = t,target,target:GetPivot(),origin,angle
            local parent = target.Parent
            holder = if not gallery and parent and parent:IsA("Model") then parent else nil
            rel = if holder then holder:GetPivot():ToObjectSpace(home) else CFrame.identity
            if holder then Pohyb.naladit(holder,"radost",1.5) end -- the face; the hop is ours
        end
    end)
end
return Pozdrav
