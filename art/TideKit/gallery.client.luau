--!strict
-- Private model gallery only. Does not read or write player profiles.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local root = Instance.new("ScreenGui")
root.Name = "Gallery"
root.ResetOnSpawn = false
root.Parent = player:WaitForChild("PlayerGui")
local ids = {"ohnivy","vodni","zemni","vzdusny","para","lava","blesk","priroda","led","pisek","organ","skiff","hatchery","egg_ohnivy","egg_vodni","egg_zemni","egg_vzdusny"}
local names = {"Cindrake","Puddlefin","Mossback","Zephyrl","Vapurr","Magmaw","Voltail","Bloomtail","Frostnip","Dunerake","Tide Organ","Sailboat","Shell Hatchery","Fire Egg","Water Egg","Earth Egg","Air Egg"}
local flags = {"slunce","vlna","musle","hvezda"}
for i=5,10 do
    table.insert(ids,"egg_"..ids[i])
    table.insert(names,names[i].." Egg")
end
local words = {"Sun","Wave","Shell","Star"}
for a,x in flags do
    for b,y in flags do
        for c,z in flags do
            if a~=b and b~=c then
                table.insert(ids,x.."-"..y.."-"..z)
                table.insert(names,words[a].." "..words[b].." "..words[c])
            end
        end
    end
end
local habitats = {"Ember reef","Pearl cove","Moss garden","Cloud bank"}
for i,key in {"Ohen","Voda","Zeme","Vzduch"} do
    table.insert(ids,key)
    table.insert(names,habitats[i])
end
local selected, high, free = 1, false, false
local ink = Color3.fromRGB(20,46,57)
local gold = Color3.fromRGB(252,199,102)
local function btn(x:number,w:number,txt:string,primary:boolean): TextButton
    local b = Instance.new("TextButton")
    b.Position = UDim2.new(.5,x,1,-65)
    b.Size = UDim2.fromOffset(w,47)
    b.BackgroundColor3 = if primary then gold else ink
    b.TextColor3 = if primary then ink else Color3.fromRGB(255,244,211)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 17
    b.Text = txt
    b.Parent = root
    Instance.new("UICorner",b).CornerRadius=UDim.new(0,12)
    return b
end
local prev = btn(-168,49,"<",true)
local change = btn(-110,110,"Overhead",false)
local walk = btn(9,101,"Walk",false)
local nextBtn = btn(119,49,">",true)
local title = btn(-154,308,"",false)
title.Position=UDim2.new(.5,-154,0,20)
title.AutoButtonColor=false
local function isolate(id:string?)
    for _,section in {"Pets","Pier","Flags","Homes"} do
        local folder=workspace:WaitForChild(section)
        for _,asset in folder:GetChildren() do
            local hide=id~=nil and asset.Name~=id
            for _,p in asset:GetChildren() do
                if p:IsA("BasePart") then p.LocalTransparencyModifier=if hide then 1 else 0 end
            end
        end
    end
end
local function update()
    free=false
    isolate(ids[selected])
    walk.Text="Walk"
    change.Text=if high then "Front" else "Overhead"
    title.Text=string.format("%02d / %02d    %s",selected,#ids,names[selected])
end
prev.Activated:Connect(function() selected=(selected-2)%#ids+1 update() end)
nextBtn.Activated:Connect(function() selected=selected%#ids+1 update() end)
change.Activated:Connect(function() high=not high update() end)
walk.Activated:Connect(function()
    if free then update() return end
    free=true
    isolate(nil)
    walk.Text="Inspect"
    title.Text="ELEMENT ISLES   /   GALLERY"
    local cam=workspace.CurrentCamera
    if cam then
        cam.CameraType=Enum.CameraType.Custom
        cam.FieldOfView=70
        local avatar=player.Character
        local hum=avatar and avatar:FindFirstChildOfClass("Humanoid")
        if hum then cam.CameraSubject=hum end
    end
end)
update()
local greeting = require(script.Parent:WaitForChild("Pozdrav"))
greeting.start(workspace:WaitForChild("Pets"), function() return free end)
RunService:BindToRenderStep("Gallery",Enum.RenderPriority.Camera.Value+1,function()
    local cam=workspace.CurrentCamera
    if free or not cam then return end
    local folder=workspace:FindFirstChild(if selected<=10 then "Pets" elseif selected<=23 then "Pier" elseif selected<=59 then "Flags" else "Homes")
    local model=folder and folder:FindFirstChild(ids[selected])
    if not model or not model:IsA("Model") then return end
    local center,size=model:GetBoundingBox()
    local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
    local dist=math.max(size.X/aspect,size.Y,size.Z)*2.46
    local eye=if high then Vector3.new(0,.84,-.54) else Vector3.new(-.18,.34,-.94)
    cam.CameraType=Enum.CameraType.Scriptable
    cam.FieldOfView=40
    cam.CFrame=CFrame.lookAt(center.Position+eye*dist,center.Position)
    cam.Focus=CFrame.new(center.Position)
    player:Move(Vector3.zero,false)
end)
