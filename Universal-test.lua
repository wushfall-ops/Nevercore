local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local Plr = Players.LocalPlayer
local Workspace = game:GetService("Workspace")
local Camera = Workspace.CurrentCamera

local DrawingLib = Drawing
if not DrawingLib then
    pcall(function()
        loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/ESP-Drawing-Library/main/source.lua"))()
    end)
    DrawingLib = Drawing
end

local Config = {
    Aimbot = false, AimFOV = 80, AimPart = "Head",
    Smoothness = 3, LockTarget = true, Prediction = true, AutoShoot = false,
    TriggerBot = false, RapidFire = false, WallCheck = true, TeamCheck = true,
    WalkSpeed = 16, JumpPower = 50, InfJump = false,
    Noclip = false, Fly = false, FlySpeed = 50,
    AirWalk = false, AirWalkSpeed = 30,
    SpinBot = false, SpinSpeed = 10,
    Orbit = false, OrbitTarget = "Auto (Closest Enemy)", OrbitSpeed = 5, OrbitDistance = 10,
    BHop = false, BHopSpeed = 50,
    ESPEnabled = false, FOV = 70,
    ESPBoxes = false, ESPCorners = false, ESP3DBox = false,
    ESPNames = false, ESPDistance = false,
    ESPTracers = false, ESPHealth = false, ESPWeapon = false,
    RainbowESP = false,
    Fullbright = false, NoFog = false,
    ThirdPerson = false, TPDistance = 10,
    AntiVoid = false, AntiAFK = false,
    Friends = {}, LockedTarget = nil
}

if _G.NevercoreESP then
    for _, d in pairs(_G.NevercoreESP) do
        for _, v in pairs(d) do pcall(function() v:Remove() end) end
    end
end
_G.NevercoreESP = {}

local Window = WindUI:CreateWindow({
    Title = "NEVERCORE",
    Author = "v3.0",
    Icon = "infinity",
    Folder = "NevercoreX",
    Size = UDim2.fromOffset(620, 480),
    MinSize = Vector2.new(560, 350),
    MaxSize = Vector2.new(850, 560),
    Resizable = true,
    OpenButton = {Title = "OPEN", Enabled = true, Draggable = true},
    Topbar = {Height = 44, ButtonsType = "Default"}
})
WindUI.TransparencyValue = 0.63

local Combat = Window:Tab({Title = "Combat", Icon = "sword"})
local Movement = Window:Tab({Title = "Movement", Icon = "footprints"})
local Visuals = Window:Tab({Title = "Visuals", Icon = "eye"})
local Misc = Window:Tab({Title = "Misc", Icon = "box"})
local Settings = Window:Tab({Title = "Settings", Icon = "settings"})

local function GetCharacter()
    local c = Plr.Character
    if not c then return nil end
    local r = c:FindFirstChild("HumanoidRootPart")
    local h = c:FindFirstChildOfClass("Humanoid")
    if not r or not h or h.Health <= 0 then return nil end
    return c, r, h
end

local function IsTeam(pl)
    if not Config.TeamCheck then return false end
    local res = false
    pcall(function()
        if Plr.Team and pl.Team and Plr.Team == pl.Team then res = true end
        if Plr.TeamColor and pl.TeamColor and Plr.TeamColor == pl.TeamColor then res = true end
    end)
    return res
end

local function IsFriend(pl)
    local n = string.lower(pl.Name)
    for _, f in pairs(Config.Friends) do
        if string.lower(f) == n then return true end
    end
    return false
end

local function CheckVisibility(tp)
    if not Config.WallCheck then return true end
    if not Camera or not tp then return true end
    local suc, res = pcall(function()
        local o = Camera.CFrame.Position
        local d = tp.Position - o
        local dist = d.Magnitude
        if dist <= 0 then return nil end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Blacklist
        rp.FilterDescendantsInstances = {Plr.Character, tp.Parent}
        rp.IgnoreWater = true
        return Workspace:Raycast(o, d.Unit * dist, rp)
    end)
    if not suc or not res then return true end
    local hd = (Camera.CFrame.Position - res.Position).Magnitude
    local td = (Camera.CFrame.Position - tp.Position).Magnitude
    return hd >= td - 0.01
end

local function GetAimRadius()
    local aimFOV = math.min(Config.AimFOV, 179)
    if Camera.ViewportSize.X <= 0 or Camera.FieldOfView <= 0 then return 100 end
    local halfFOV = math.rad(aimFOV) / 2
    local camHalfFOV = math.rad(Camera.FieldOfView) / 2
    return (math.tan(halfFOV) / math.tan(camHalfFOV)) * (Camera.ViewportSize.X / 2)
end

local function GetVisualAimRadius()
    local minFOV, maxFOV, minR, maxR = 10, 360, 10, 300
    local clamped = math.clamp(Config.AimFOV, minFOV, maxFOV)
    return minR + (clamped - minFOV) / (maxFOV - minFOV) * (maxR - minR)
end

local function GetBestTarget()
    if Config.LockTarget and Config.LockedTarget then
        local c = Config.LockedTarget.Character
        if c then
            local tp = c:FindFirstChild(Config.AimPart)
            local h = c:FindFirstChildOfClass("Humanoid")
            if tp and h and h.Health > 0 and CheckVisibility(tp) then
                local sp, on = Camera:WorldToViewportPoint(tp.Position)
                if on then
                    local sc = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
                    if (Vector2.new(sp.X, sp.Y) - sc).Magnitude <= GetAimRadius() then
                        return tp
                    end
                end
            end
        end
        Config.LockedTarget = nil
    end
    local targets = {}
    local sc = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    local aimRadius = GetAimRadius()
    for _, pl in pairs(Players:GetPlayers()) do
        if pl == Plr or IsFriend(pl) or IsTeam(pl) then continue end
        local c = pl.Character
        if not c then continue end
        local tp = c:FindFirstChild(Config.AimPart)
        local h = c:FindFirstChildOfClass("Humanoid")
        if not tp or not h or h.Health <= 0 then continue end
        if not CheckVisibility(tp) then continue end
        local sp, on = Camera:WorldToViewportPoint(tp.Position)
        if on then
            local df = (Vector2.new(sp.X, sp.Y) - sc).Magnitude
            if df <= aimRadius then
                table.insert(targets, {Part = tp, Player = pl, Distance = df})
            end
        end
    end
    table.sort(targets, function(a, b) return a.Distance < b.Distance end)
    if #targets > 0 then
        Config.LockedTarget = targets[1].Player
        return targets[1].Part
    end
    return nil
end

local function GetPredictedPosition(tp)
    if not Config.Prediction then return tp.Position end
    local vel = tp.Velocity or Vector3.zero
    if vel.Magnitude > 0 then
        local dist = (Camera.CFrame.Position - tp.Position).Magnitude
        return tp.Position + vel * (dist / 500)
    end
    return tp.Position
end

local ESPData = {}
local function CreateESP(pl)
    if not DrawingLib then return end
    if ESPData[pl] then return end
    local d = {}
    local function SD(typ, props)
        local suc, obj = pcall(function()
            local o = DrawingLib.new(typ)
            for k, v in pairs(props) do pcall(function() o[k] = v end) end
            return o
        end)
        return suc and obj or nil
    end
    d.Box = SD("Square", {Visible = false, Color = Color3.new(255,0,0), Thickness = 1, Filled = false})
    d.Name = SD("Text", {Visible = false, Color = Color3.new(1,1,1), Size = 14, Center = true, Outline = true})
    d.Distance = SD("Text", {Visible = false, Color = Color3.new(1,1,1), Size = 13, Center = true, Outline = true})
    d.Tracer = SD("Line", {Visible = false, Color = Color3.new(255,0,0), Thickness = 1.5})
    d.HealthBar = SD("Square", {Visible = false, Color = Color3.new(0,1,0), Thickness = 1, Filled = true})
    d.Weapon = SD("Text", {Visible = false, Color = Color3.new(1,1,1), Size = 12, Center = true, Outline = true})
    d.CornerLines = {}
    for i = 1, 8 do
        local l = SD("Line", {Visible = false, Color = Color3.new(1,1,1), Thickness = 2})
        if l then table.insert(d.CornerLines, l) end
    end
    d.Box3DLines = {}
    for i = 1, 12 do
        local l = SD("Line", {Visible = false, Color = Color3.new(1,1,1), Thickness = 1.5})
        if l then table.insert(d.Box3DLines, l) end
    end
    ESPData[pl] = d
    _G.NevercoreESP[pl.UserId] = d
end

local function RemoveESP(pl)
    local d = ESPData[pl]
    if d then
        for _, v in pairs(d) do
            if type(v) == "table" then
                for _, l in ipairs(v) do pcall(function() l:Remove() end) end
            else
                pcall(function() v:Remove() end)
            end
        end
        ESPData[pl] = nil
        _G.NevercoreESP[pl.UserId] = nil
    end
end

local function UpdateESP()
    if not DrawingLib then return end
    for _, pl in pairs(Players:GetPlayers()) do
        if pl ~= Plr and not ESPData[pl] then CreateESP(pl) end
    end
    local toRemove = {}
    for pl, _ in pairs(ESPData) do
        if not Players:GetPlayerByUserId(pl.UserId) then table.insert(toRemove, pl) end
    end
    for _, pl in ipairs(toRemove) do RemoveESP(pl) end

    if not Config.ESPEnabled then
        for _, d in pairs(ESPData) do
            for _, v in pairs(d) do
                if type(v) == "table" then for _, l in ipairs(v) do l.Visible = false end else v.Visible = false end
            end
        end
        return
    end

    for _, pl in pairs(Players:GetPlayers()) do
        if pl == Plr then continue end
        local d = ESPData[pl]
        if not d then continue end
        local c = pl.Character
        if not c then
            for _, v in pairs(d) do if type(v) == "table" then for _, l in ipairs(v) do l.Visible = false end else v.Visible = false end end
            continue
        end
        local root = c:FindFirstChild("HumanoidRootPart")
        local hum = c:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then
            for _, v in pairs(d) do if type(v) == "table" then for _, l in ipairs(v) do l.Visible = false end else v.Visible = false end end
            continue
        end
        local pos = root.Position
        local sp, on = Camera:WorldToViewportPoint(pos)
        if not on then
            for _, v in pairs(d) do if type(v) == "table" then for _, l in ipairs(v) do l.Visible = false end else v.Visible = false end end
            continue
        end
        local dist = (Camera.CFrame.Position - pos).Magnitude
        local scale = 1000 / math.max(dist, 1)
        local w = math.clamp(scale * 2, 30, 200)
        local h = math.clamp(scale * 3.5, 50, 350)
        local x, y = sp.X, sp.Y
        local hp = hum.Health / hum.MaxHealth
        local isVis = CheckVisibility(root)
        local col = isVis and Color3.fromRGB(0,255,100) or Color3.fromRGB(255,50,50)
        if IsFriend(pl) then col = Color3.fromRGB(50,150,255)
        elseif IsTeam(pl) then col = Color3.fromRGB(100,255,100) end
        if Config.RainbowESP then col = Color3.fromHSV(tick() % 5 / 5, 1, 1) end

        for _, line in ipairs(d.CornerLines) do line.Visible = false end
        for _, line in ipairs(d.Box3DLines) do line.Visible = false end

        if Config.ESPBoxes then
            if d.Box then d.Box.Visible = true; d.Box.Size = Vector2.new(w,h); d.Box.Position = Vector2.new(x-w/2, y-h/2); d.Box.Color = col end
        else
            if d.Box then d.Box.Visible = false end
        end

        if Config.ESPCorners and #d.CornerLines >= 8 then
            local off = math.min(15, w*0.15, h*0.15)
            local corners = {
                {Vector2.new(x-w/2, y-h/2), Vector2.new(x-w/2+off, y-h/2)},
                {Vector2.new(x-w/2, y-h/2), Vector2.new(x-w/2, y-h/2+off)},
                {Vector2.new(x+w/2-off, y-h/2), Vector2.new(x+w/2, y-h/2)},
                {Vector2.new(x+w/2, y-h/2), Vector2.new(x+w/2, y-h/2+off)},
                {Vector2.new(x-w/2, y+h/2-off), Vector2.new(x-w/2, y+h/2)},
                {Vector2.new(x-w/2, y+h/2), Vector2.new(x-w/2+off, y+h/2)},
                {Vector2.new(x+w/2-off, y+h/2), Vector2.new(x+w/2, y+h/2)},
                {Vector2.new(x+w/2, y+h/2-off), Vector2.new(x+w/2, y+h/2)},
            }
            for i = 1, 8 do
                local line = d.CornerLines[i]
                if line then
                    line.Visible = true; line.From = corners[i][1]; line.To = corners[i][2]; line.Color = col
                end
            end
        end

        if Config.ESP3DBox and #d.Box3DLines >= 12 then
            local head = c:FindFirstChild("Head")
            local bottom = root.Position - Vector3.new(0,3.5,0)
            local top = head and head.Position+Vector3.new(0,0.5,0) or root.Position+Vector3.new(0,2.5,0)
            local c3d = {top+Vector3.new(-1,0,-1), top+Vector3.new(1,0,-1), top+Vector3.new(1,0,1), top+Vector3.new(-1,0,1),
                        bottom+Vector3.new(-1,0,-1), bottom+Vector3.new(1,0,-1), bottom+Vector3.new(1,0,1), bottom+Vector3.new(-1,0,1)}
            local p2d = {}
            for _, p3 in ipairs(c3d) do
                local sp2, vis2 = Camera:WorldToViewportPoint(p3)
                p2d[#p2d+1] = vis2 and Vector2.new(sp2.X, sp2.Y) or nil
            end
            local edges = {{1,2},{2,3},{3,4},{4,1},{5,6},{6,7},{7,8},{8,5},{1,5},{2,6},{3,7},{4,8}}
            for i = 1, math.min(12, #d.Box3DLines) do
                local e = edges[i]
                if p2d[e[1]] and p2d[e[2]] then
                    local line = d.Box3DLines[i]
                    line.Visible = true; line.From = p2d[e[1]]; line.To = p2d[e[2]]; line.Color = col
                end
            end
        end

        if Config.ESPNames and d.Name then
            d.Name.Visible = true; d.Name.Text = pl.Name; d.Name.Position = Vector2.new(x, y-h/2-16); d.Name.Color = col
        elseif d.Name then d.Name.Visible = false end

        if Config.ESPDistance and d.Distance then
            d.Distance.Visible = true; d.Distance.Text = math.floor(dist).."m"; d.Distance.Position = Vector2.new(x, y+h/2+4)
        elseif d.Distance then d.Distance.Visible = false end

        if Config.ESPTracers and d.Tracer then
            d.Tracer.Visible = true; d.Tracer.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
            d.Tracer.To = Vector2.new(x, y); d.Tracer.Color = col
        elseif d.Tracer then d.Tracer.Visible = false end

        if Config.ESPHealth and Config.ESPBoxes and d.HealthBar then
            d.HealthBar.Visible = true; d.HealthBar.Size = Vector2.new(3, h*hp)
            d.HealthBar.Position = Vector2.new(x-w/2-5, y+h/2 - h*hp)
            d.HealthBar.Color = Color3.fromRGB(255*(1-hp), 255*hp, 0)
        elseif d.HealthBar then d.HealthBar.Visible = false end

        if Config.ESPWeapon and d.Weapon then
            d.Weapon.Visible = true
            local tool = c:FindFirstChildOfClass("Tool")
            d.Weapon.Text = tool and tool.Name or "None"
            d.Weapon.Position = Vector2.new(x, y+h/2+18)
        elseif d.Weapon then d.Weapon.Visible = false end
    end
end

local AimCircle
local smoothAimRadius = 0
if DrawingLib then
    pcall(function()
        AimCircle = DrawingLib.new("Circle")
        AimCircle.Visible = false
        AimCircle.Color = Color3.fromRGB(255,255,255)
        AimCircle.Thickness = 1.5
        AimCircle.Filled = false
        AimCircle.Radius = 0
        AimCircle.Position = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    end)
end

local function GetPlayerNames()
    local names = {}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= Plr then table.insert(names, pl.Name) end
    end
    return names
end

local function GetOrbitPlayerNames()
    local names = {"Auto (Closest Enemy)"}
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= Plr then table.insert(names, pl.Name) end
    end
    return names
end

local aimSection = Combat:Section({Title = "Aimbot"})
aimSection:Toggle({Title = "Aimbot", Default = false, Callback = function(v) Config.Aimbot = v end})
aimSection:Slider({Title = "Aim FOV", Value = {Min = 10, Max = 360, Default = 80}, Callback = function(v) Config.AimFOV = v end})
aimSection:Slider({Title = "Smoothness", Value = {Min = 1, Max = 10, Default = 3}, Callback = function(v) Config.Smoothness = v end})
aimSection:Dropdown({
    Title = "Target Part",
    Values = {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"},
    Value = "Head",
    Callback = function(v) Config.AimPart = v end
})
aimSection:Toggle({Title = "Lock Target", Default = true, Callback = function(v) Config.LockTarget = v; if not v then Config.LockedTarget = nil end end})
aimSection:Toggle({Title = "Prediction", Default = true, Callback = function(v) Config.Prediction = v end})
aimSection:Toggle({Title = "Auto Shoot", Default = false, Callback = function(v) Config.AutoShoot = v end})

local weaponsSection = Combat:Section({Title = "Weapons"})
weaponsSection:Toggle({Title = "Trigger Bot", Default = false, Callback = function(v) Config.TriggerBot = v end})
weaponsSection:Toggle({Title = "Rapid Fire", Default = false, Callback = function(v) Config.RapidFire = v end})
weaponsSection:Toggle({Title = "Wall Check", Default = true, Callback = function(v) Config.WallCheck = v end})
weaponsSection:Toggle({Title = "Team Check", Default = true, Callback = function(v) Config.TeamCheck = v end})

local speedSection = Movement:Section({Title = "Speed & Jump"})
speedSection:Slider({Title = "WalkSpeed", Value = {Min = 16, Max = 300, Default = 16}, Callback = function(v) Config.WalkSpeed = v end})
speedSection:Slider({Title = "JumpPower", Value = {Min = 50, Max = 400, Default = 50}, Callback = function(v) Config.JumpPower = v end})
speedSection:Toggle({Title = "Infinite Jump", Default = false, Callback = function(v) Config.InfJump = v end})
speedSection:Toggle({Title = "Bunny Hop", Default = false, Callback = function(v) Config.BHop = v end})
speedSection:Slider({Title = "BHop Speed", Value = {Min = 30, Max = 100, Default = 50}, Callback = function(v) Config.BHopSpeed = v end})

local flightSection = Movement:Section({Title = "Flight"})
flightSection:Toggle({Title = "Noclip", Default = false, Callback = function(v) Config.Noclip = v end})
flightSection:Toggle({Title = "Fly", Default = false, Callback = function(v) Config.Fly = v end})
flightSection:Slider({Title = "Fly Speed", Value = {Min = 10, Max = 150, Default = 50}, Callback = function(v) Config.FlySpeed = v end})
flightSection:Toggle({Title = "AirWalk", Default = false, Callback = function(v) Config.AirWalk = v end})
flightSection:Slider({Title = "AirWalk Speed", Value = {Min = 10, Max = 100, Default = 30}, Callback = function(v) Config.AirWalkSpeed = v end})

local spinOrbitSection = Movement:Section({Title = "Spin & Orbit"})
spinOrbitSection:Toggle({Title = "SpinBot", Default = false, Callback = function(v) Config.SpinBot = v end})
spinOrbitSection:Slider({Title = "Spin Speed", Value = {Min = 1, Max = 50, Default = 10}, Callback = function(v) Config.SpinSpeed = v end})
spinOrbitSection:Toggle({Title = "Orbit", Default = false, Callback = function(v) Config.Orbit = v end})

local OrbitDropdown
local function CreateOrbitDropdown()
    if OrbitDropdown then pcall(function() OrbitDropdown:Destroy() end) end
    OrbitDropdown = spinOrbitSection:Dropdown({
        Title = "Orbit Target",
        Values = GetOrbitPlayerNames(),
        Value = Config.OrbitTarget,
        Callback = function(v) Config.OrbitTarget = v end
    })
end
CreateOrbitDropdown()

spinOrbitSection:Slider({Title = "Orbit Speed", Value = {Min = 1, Max = 30, Default = 5}, Callback = function(v) Config.OrbitSpeed = v end})
spinOrbitSection:Slider({Title = "Orbit Distance", Value = {Min = 5, Max = 30, Default = 10}, Callback = function(v) Config.OrbitDistance = v end})

local espSection = Visuals:Section({Title = "ESP"})
espSection:Toggle({Title = "Enable ESP", Default = false, Callback = function(v) Config.ESPEnabled = v end})
espSection:Dropdown({
    Title = "ESP Elements",
    Multi = true,
    Values = {"Boxes", "Corners", "3D Box", "Names", "Distance", "Tracers", "Health", "Weapon"},
    Value = {},
    Callback = function(v)
        Config.ESPBoxes = false; Config.ESPCorners = false; Config.ESP3DBox = false;
        Config.ESPNames = false; Config.ESPDistance = false; Config.ESPTracers = false;
        Config.ESPHealth = false; Config.ESPWeapon = false
        for _, item in ipairs(v) do
            if item == "Boxes" then Config.ESPBoxes = true
            elseif item == "Corners" then Config.ESPCorners = true
            elseif item == "3D Box" then Config.ESP3DBox = true
            elseif item == "Names" then Config.ESPNames = true
            elseif item == "Distance" then Config.ESPDistance = true
            elseif item == "Tracers" then Config.ESPTracers = true
            elseif item == "Health" then Config.ESPHealth = true
            elseif item == "Weapon" then Config.ESPWeapon = true
            end
        end
    end
})
espSection:Toggle({Title = "Rainbow ESP", Default = false, Callback = function(v) Config.RainbowESP = v end})

local worldSection = Visuals:Section({Title = "World"})
worldSection:Slider({Title = "FOV", Value = {Min = 30, Max = 120, Default = 70}, Callback = function(v) Config.FOV = v; Camera.FieldOfView = v end})
worldSection:Toggle({Title = "Fullbright", Default = false, Callback = function(v) Config.Fullbright = v end})
worldSection:Toggle({Title = "No Fog", Default = false, Callback = function(v) Config.NoFog = v end})
worldSection:Toggle({Title = "Third Person", Default = false, Callback = function(v) Config.ThirdPerson = v end})
worldSection:Slider({Title = "TP Distance", Value = {Min = 5, Max = 20, Default = 10}, Callback = function(v) Config.TPDistance = v end})

local teleportSection = Misc:Section({Title = "Teleport"})
local TeleportDropdown
local function CreateTeleportDropdown()
    if TeleportDropdown then pcall(function() TeleportDropdown:Destroy() end) end
    TeleportDropdown = teleportSection:Dropdown({
        Title = "Teleport to Player",
        Values = GetPlayerNames(),
        Value = "",
        Callback = function(v)
            if v and v ~= "" then
                local target = Players:FindFirstChild(v)
                if target and target.Character then
                    local char, root = GetCharacter()
                    if char and root then
                        root.CFrame = target.Character:FindFirstChild("HumanoidRootPart").CFrame + Vector3.new(0,3,0)
                    end
                end
            end
        end
    })
end
CreateTeleportDropdown()

local whitelistSection = Misc:Section({Title = "Whitelist"})
whitelistSection:Input({Title = "Add Friend", Placeholder = "PlayerName", Callback = function(txt)
    if txt ~= "" then
        local exists = false
        for _, f in ipairs(Config.Friends) do if string.lower(f) == string.lower(txt) then exists = true break end end
        if not exists then table.insert(Config.Friends, txt) end
    end
end})
whitelistSection:Button({Title = "Clear Whitelist", Callback = function() Config.Friends = {} end})

local protectSection = Misc:Section({Title = "Protection"})
protectSection:Toggle({Title = "Anti-Void", Default = false, Callback = function(v) Config.AntiVoid = v end})
protectSection:Toggle({Title = "Anti-AFK", Default = false, Callback = function(v) Config.AntiAFK = v end})

local transSection = Settings:Section({Title = "Transparency"})
transSection:Slider({Title = "Transparency", Value = {Min = 0, Max = 1, Default = 0.63, Step = 0.01}, Callback = function(v) WindUI.TransparencyValue = v end})
transSection:Button({Title = "Reset Transparency", Callback = function() WindUI.TransparencyValue = 0.63 end})

local function UpdateDropdowns()
    CreateOrbitDropdown()
    CreateTeleportDropdown()
end
Players.PlayerAdded:Connect(UpdateDropdowns)
Players.PlayerRemoving:Connect(UpdateDropdowns)

local orbitAngle = 0
local lastVoidCheck = 0
local lastAFKAction = 0

RunService.RenderStepped:Connect(function(deltaTime)
    UpdateESP()

    if AimCircle then
        if Config.Aimbot then
            AimCircle.Visible = true
            local targetRadius = GetVisualAimRadius()
            smoothAimRadius = smoothAimRadius + (targetRadius - smoothAimRadius) * math.min(deltaTime * 10, 1)
            AimCircle.Radius = smoothAimRadius
            AimCircle.Position = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
        else
            AimCircle.Visible = false
            smoothAimRadius = 0
        end
    end

    local char, root, hum = GetCharacter()
    if not char or not root or not hum then return end

    hum.WalkSpeed = Config.WalkSpeed
    hum.JumpPower = Config.JumpPower
    Camera.FieldOfView = Config.FOV

    if Config.Noclip then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    else
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = true end
        end
    end

    if Config.RapidFire then
        pcall(function()
            local tool = char:FindFirstChildOfClass("Tool")
            if tool and tool:FindFirstChild("Handle") then tool:Activate() end
        end)
    end

    if Config.AntiVoid and root.Position.Y < -50 and tick() - lastVoidCheck > 0.5 then
        lastVoidCheck = tick()
        root.CFrame = CFrame.new(root.Position.X, 50, root.Position.Z)
    end

    local shouldFly = Config.Fly
    local shouldAirWalk = Config.AirWalk and not Config.Fly

    if shouldFly then
        hum.PlatformStand = true
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.E) then dir = dir + Vector3.yAxis end
        if UIS:IsKeyDown(Enum.KeyCode.Q) then dir = dir - Vector3.yAxis end
        root.Velocity = (dir.Magnitude > 0) and (dir.Unit * Config.FlySpeed) or Vector3.zero
    elseif shouldAirWalk then
        hum.PlatformStand = true
        local dir = Vector3.zero
        if UIS:IsKeyDown(Enum.KeyCode.W) then dir = dir + Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir = dir - Camera.CFrame.LookVector end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir = dir - Camera.CFrame.RightVector end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir = dir + Camera.CFrame.RightVector end
        root.Velocity = Vector3.new(dir.X * Config.AirWalkSpeed, 0, dir.Z * Config.AirWalkSpeed)
    else
        if hum.PlatformStand == true then
            hum.PlatformStand = false
        end
    end

    if Config.SpinBot then
        root.CFrame = root.CFrame * CFrame.Angles(0, Config.SpinSpeed * 0.1, 0)
    end

    if Config.Orbit then
        local targetRoot = nil
        if Config.OrbitTarget == "Auto (Closest Enemy)" then
            local closest, minDist = nil, 200
            for _, v in ipairs(Players:GetPlayers()) do
                if v ~= Plr and v.Character then
                    local er = v.Character:FindFirstChild("HumanoidRootPart")
                    if er then
                        local d = (root.Position - er.Position).Magnitude
                        if d < minDist then minDist = d; closest = er end
                    end
                end
            end
            targetRoot = closest
        else
            local pl = Players:FindFirstChild(Config.OrbitTarget)
            if pl and pl.Character then targetRoot = pl.Character:FindFirstChild("HumanoidRootPart") end
        end
        if targetRoot then
            orbitAngle = (orbitAngle + Config.OrbitSpeed * 0.05) % (math.pi * 2)
            local offset = Vector3.new(math.cos(orbitAngle) * Config.OrbitDistance, 3, math.sin(orbitAngle) * Config.OrbitDistance)
            root.CFrame = CFrame.new(targetRoot.Position + offset, targetRoot.Position)
        end
    end

    if Config.BHop and hum.MoveDirection.Magnitude > 0 and hum.FloorMaterial ~= Enum.Material.Air then
        hum.Jump = true
        root.Velocity = Vector3.new(root.Velocity.X, 0, root.Velocity.Z) + hum.MoveDirection * Config.BHopSpeed
    end

    if Config.InfJump and not Config.Fly and not Config.AirWalk then
        if UIS:IsKeyDown(Enum.KeyCode.Space) then
            hum.JumpPower = Config.JumpPower
            root.Velocity = Vector3.new(root.Velocity.X, Config.JumpPower * 1.5, root.Velocity.Z)
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end

    Lighting.Brightness = Config.Fullbright and 3 or 1
    Lighting.FogEnd = Config.NoFog and 99999 or 9999

    if Config.ThirdPerson then
        Plr.CameraMode = Enum.CameraMode.Classic
        hum.CameraOffset = Vector3.new(0, 2, -Config.TPDistance)
    else
        Plr.CameraMode = Enum.CameraMode.LockFirstPerson
        hum.CameraOffset = Vector3.zero
    end

    if Config.Aimbot then
        local target = GetBestTarget()
        if target then
            if Config.AutoShoot or Config.TriggerBot then
                pcall(function()
                    local tool = char:FindFirstChildOfClass("Tool")
                    if tool then tool:Activate() end
                end)
            end
            local tp = GetPredictedPosition(target)
            local smooth = math.clamp(Config.Smoothness/10, 0.1, 1)
            Camera.CFrame = Camera.CFrame:Lerp(CFrame.new(Camera.CFrame.Position, tp), smooth)
        end
    end
end)

task.spawn(function()
    while task.wait(10) do
        if Config.AntiAFK and tick() - lastAFKAction > 30 then
            lastAFKAction = tick()
            pcall(function()
                VirtualUser:Button2Down(Vector2.new(0,0), Camera.CFrame)
                task.wait(0.1)
                VirtualUser:Button2Up(Vector2.new(0,0), Camera.CFrame)
            end)
        end
    end
end)
