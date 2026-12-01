return function()
local AimbotPage = RegisterTab("Aimbot", "Aimbot", "crosshair")
local function isPlayerAlly(player)
        if not player or player == lp then return false end
        if not _G.DarlingX_IgnoreAllies then return false end
        local ok, ally = pcall(function()
            local main = lp and lp:FindFirstChild("PlayerGui") and lp.PlayerGui:FindFirstChild("Main")
            local frame = main and main:FindFirstChild("Allies")
                and main.Allies:FindFirstChild("Container")
                and main.Allies.Container:FindFirstChild("Allies")
                and main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
                and main.Allies.Container.Allies:FindFirstChild("Frame")
            if frame and frame:FindFirstChild(player.Name) then return true end

            local myTeam = lp and lp.Team
            local targetTeam = player.Team
            if myTeam and targetTeam and myTeam.Name == "Marines" and targetTeam.Name == "Marines" then return true end
            return false
        end)
        return ok and ally
    end

    local function isPlayerPvPEnabled(player)
        if not player or player == lp then return false end
        local ok, enabled = pcall(function()
            if player:GetAttribute("PvpDisabled") == true then return false end
            local char = player.Character
            if char then
                if char:FindFirstChildOfClass("ForceField") then return false end
                if char:GetAttribute("PvpDisabled") == true then return false end
            end
            return true
        end)
        return not ok or enabled
    end

    local function isPlayerInSafeZone(player)
        if not player or player == lp then return false end
        local ok, inZone = pcall(function()
            local char = player.Character
            if not char then return false end
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Sit == true then return true end
            if char:FindFirstChildOfClass("ForceField") then return true end
            if char:GetAttribute("SafeZone") == true then return true end
            if player:GetAttribute("SafeZone") == true then return true end

            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return false end
            local hrpPos = hrp.Position

            local function checkFolder(folder)
                if not folder then return false end
                for _, zone in ipairs(folder:GetChildren()) do
                    if zone:IsA("BasePart") then
                        local mesh = zone:FindFirstChild("Mesh")
                        local radius = 0
                        if mesh and mesh:IsA("SpecialMesh") then
                            radius = (zone.Size.X * mesh.Scale.X) / 2
                        else
                            radius = math.min(zone.Size.X, zone.Size.Z) / 2
                        end
                        if radius > 500 then radius = 350 end
                        if radius <= 0 then radius = 350 end
                        if (zone.Position - hrpPos).Magnitude <= radius then return true end

                        local localPos = zone.CFrame:PointToObjectSpace(hrpPos)
                        local halfSize = zone.Size / 2
                        if math.abs(localPos.X) <= halfSize.X and math.abs(localPos.Y) <= halfSize.Y + 25 and math.abs(localPos.Z) <= halfSize.Z then
                            return true
                        end
                    end
                end
                return false
            end

            local wo = Workspace:FindFirstChild("_WorldOrigin")
            if wo and checkFolder(wo:FindFirstChild("SafeZones")) then return true end
            if wo and checkFolder(wo:FindFirstChild("TempSafeZones")) then return true end
            if checkFolder(Workspace:FindFirstChild("SafeZones")) then return true end
            local map = Workspace:FindFirstChild("Map")
            if map and checkFolder(map:FindFirstChild("SafeZones")) then return true end
            return false
        end)
        return ok and inZone
    end

    local function hookAimbotTargetFilter()
        pcall(function()
            local core = RequireModule("modules/combat/aimbot_core.lua")
            if core and not core._DarlingFilterHooked then
                core._DarlingFilterHooked = true
                local origBlacklisted = core.isPlayerBlacklisted
                core.isPlayerBlacklisted = function(player)
                    if not player then return false end
                    if (core.PlayerLockEnabled or _G.DarlingX_TargetLock) and (core.LockedTargetPlayer == player or _G.DarlingX_LockedTarget == player) then
                        return false
                    end
                    if origBlacklisted and origBlacklisted(player) then return true end

                    if _G.DarlingX_IgnoreAllies and isPlayerAlly(player) then
                        return true
                    end
                    if _G.DarlingX_IgnorePvPOff and not isPlayerPvPEnabled(player) then
                        return true
                    end
                    if _G.DarlingX_IgnoreSafeZone and isPlayerInSafeZone(player) then
                        return true
                    end
                    return false
                end
            end
        end)
    end
    task.spawn(hookAimbotTargetFilter)

    -- 1. Silent Aim & Combat Lock System (Top Card for Direct Access)
    local aimCard = CreateCard(AimbotPage, "Silent Aim")

    AddToggle(aimCard, "Player Silent Aim", "Redirect skills toward enemy players", false, function(state)
        local mod = RequireModule("modules/combat/player_aimbot.lua")
        if mod then
            if state then mod.enable() else mod.disable() end
        end
        Notify("Aimbot", "Player Silent Aim: " .. (state and "Enabled" or "Disabled"))
    end)

    _G.DarlingX_SyncAimLockUI = function(state)
        if UI_TOGGLES["Silent Aim Lock"] and UI_TOGGLES["Silent Aim Lock"].set then
            pcall(function() UI_TOGGLES["Silent Aim Lock"].set(state == true, false) end)
        end
        if UI_TOGGLES["Silent Aim Player Lock"] and UI_TOGGLES["Silent Aim Player Lock"].set then
            pcall(function() UI_TOGGLES["Silent Aim Player Lock"].set(state == true, false) end)
        end
    end

    AddToggle(aimCard, "Silent Aim Lock", "Lock onto targeted player without moving camera", false, function(state)
        _G.DarlingX_TargetLock = state
        local core = RequireModule("modules/combat/aimbot_core.lua")
        if core and core.SetPlayerLock then
            local locked = core.SetPlayerLock(state)
            if state and locked then
                Notify("Aimbot", "Locked: " .. tostring(locked.DisplayName or locked.Name))
            else
                Notify("Aimbot", "Silent Aim Lock: " .. (state and "Enabled (Aiming)" or "Disabled (Free)"))
            end
        end
    end)

    AddToggle(aimCard, "Silent Aim Lock Floating Widget", "Movable on-screen toggle for Silent Aim Lock", false, function(state)
        local ew = _G.DarlingX_ExtraWidgets or (M and M.getExtraWidgets and M.getExtraWidgets())
        if ew and ew.SetAimLockWidgetVisible then
            ew.SetAimLockWidgetVisible(state)
        end
    end)

    AddButton(aimCard, "Lock Current Target", function()
        local core = RequireModule("modules/combat/aimbot_core.lua")
        if core and core.SetPlayerLock then
            local isLocked = not (core.PlayerLockEnabled or _G.DarlingX_TargetLock)
            if UI_TOGGLES["Silent Aim Lock"] then
                UI_TOGGLES["Silent Aim Lock"].set(isLocked, true)
            elseif UI_TOGGLES["Silent Aim Player Lock"] then
                UI_TOGGLES["Silent Aim Player Lock"].set(isLocked, true)
            else
                local locked = core.SetPlayerLock(isLocked)
                if isLocked and locked then
                    Notify("Aimbot", "Locked: " .. tostring(locked.DisplayName or locked.Name))
                else
                    Notify("Aimbot", "Silent Aim Lock: " .. (isLocked and "Enabled" or "Disabled"))
                end
            end
        end
    end)

    AddToggle(aimCard, "NPC Silent Aim", "Redirect skills toward mobs and bosses", false, function(state)
        local mod = RequireModule("modules/combat/npc_aimbot.lua")
        if mod then
            if state then mod.enable() else mod.disable() end
        end
        Notify("Aimbot", "NPC Silent Aim: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(aimCard, "Show FOV Circle", "Display aim boundary circle", false, function(state)
        local fovMod = RequireModule("modules/combat/fov.lua")
        if fovMod then
            if state then fovMod.enable() else fovMod.disable() end
        end
        Notify("FOV", "FOV Circle: " .. (state and "Visible" or "Hidden"))
    end)

    AddToggle(aimCard, "Ignore Allies", "Do not target allied players", false, function(state)
        _G.DarlingX_IgnoreAllies = state
        hookAimbotTargetFilter()
        Notify("Aimbot", "Ignore Allies: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(aimCard, "Ignore PvP Off", "Do not target players with PvP disabled", false, function(state)
        _G.DarlingX_IgnorePvPOff = state
        hookAimbotTargetFilter()
        Notify("Aimbot", "Ignore PvP Off: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(aimCard, "Ignore Safe Zone", "Do not target players inside safe zones", false, function(state)
        _G.DarlingX_IgnoreSafeZone = state
        hookAimbotTargetFilter()
        Notify("Aimbot", "Ignore Safe Zone: " .. (state and "Enabled" or "Disabled"))
    end)



    AddChoice(aimCard, "Target Priority", { "Nearest", "Low HP", "Looking At Me" }, 1, function(val)
        local core = RequireModule("modules/combat/aimbot_core.lua")
        if core then core.TargetPriority = val end
        _G.DarlingX.Settings.Aim.Priority = val
    end)

    AddChoice(aimCard, "Aim Mode", { "360", "FOV", "180" }, 1, function(val)
        local core = RequireModule("modules/combat/aimbot_core.lua")
        if core then core.AimMode = val end
        _G.DarlingX.Settings.Aim.Mode = val
        local fovMod = RequireModule("modules/combat/fov.lua")
        if fovMod and fovMod.setAimMode then
            fovMod.setAimMode(val)
        end
    end)

    AddChoice(aimCard, "Target Hitbox", { "HumanoidRootPart", "Head", "UpperTorso" }, 1, function(val)
        local core = RequireModule("modules/combat/aimbot_core.lua")
        if core then
            core.TargetHitbox = val
            core.TargetPart = val
        end
        _G.DarlingX.Settings.Aim.TargetPart = val
    end)

    AddSlider(aimCard, "Max Range", 100, 3000, 1000, 50, function(val)
        local core = RequireModule("modules/combat/aimbot_core.lua")
        if core then core.MaxRange = val end
        _G.DarlingX.Settings.Aim.MaxRange = val
    end)

    AddToggle(aimCard, "Enable Target Prediction", "Calculates lead vector based on enemy velocity and ping", false, function(state)
        local core = RequireModule("modules/combat/aimbot_core.lua")
        if core then core.PredictionEnabled = state end
        _G.DarlingX.Settings.Aim.Prediction = state
    end)

    AddSlider(aimCard, "Prediction Amount", 5, 30, 12, 1, function(val)
        local core = RequireModule("modules/combat/aimbot_core.lua")
        local factor = val / 100
        if core then core.PredictionAmount = factor end
        _G.DarlingX.Settings.Aim.PredictionAmount = factor
    end)

    -- 2. FOV Circle Customization Card
    local fovCard = CreateCard(AimbotPage, "Field of View")

    AddSlider(fovCard, "FOV Radius", 20, 600, 100, 5, function(val)
        local fovMod = RequireModule("modules/combat/fov.lua")
        if fovMod and fovMod.setRadius then fovMod.setRadius(val) end
        local core = RequireModule("modules/combat/aimbot_core.lua")
        if core and core.setFOVRadius then core.setFOVRadius(val) end
        _G.DarlingX.Settings.FOV.Radius = val
    end)

    AddChoice(fovCard, "FOV Position", { "Center", "Mouse" }, 1, function(val)
        local fovMod = RequireModule("modules/combat/fov.lua")
        if fovMod and fovMod.setMode then fovMod.setMode(val) end
        _G.DarlingX.Settings.FOV.Mode = val
    end)

    AddChoice(fovCard, "FOV Color", { "Rainbow", "Purple", "Blue", "Pink", "Green", "Yellow", "Orange", "Red", "Cyan", "White" }, 1, function(val)
        local fovMod = RequireModule("modules/combat/fov.lua")
        if fovMod then
            if val == "Rainbow" then
                if fovMod.setRainbow then fovMod.setRainbow(true) end
            else
                if fovMod.setRainbow then fovMod.setRainbow(false) end
                local col = THEMES[val] or Color3.fromRGB(255, 255, 255)
                if fovMod.setColor then fovMod.setColor(col) end
            end
        end
    end)

    AddSlider(fovCard, "FOV Thickness", 1, 8, 2, 1, function(val)
        local fovMod = RequireModule("modules/combat/fov.lua")
        if fovMod and fovMod.setThickness then fovMod.setThickness(val) end
    end)

    -- 3. Tracers Card (Hardware 3D Beams & 2D Lines)
    local tracersCard = CreateCard(AimbotPage, "Tracers")

    AddToggle(tracersCard, "Show Tracers", "Renders hardware 3D Beams and 2D lines to target", false, function(state)
        local mod = RequireModule("modules/combat/tracers.lua")
        if mod then
            if state then mod.enable() else mod.disable() end
        end
        Notify("Tracers", "Tracers: " .. (state and "Enabled" or "Disabled"))
    end)

    AddChoice(tracersCard, "Tracer Mode", { "Both", "3D Beam", "2D Line" }, 1, function(val)
        local mod = RequireModule("modules/combat/tracers.lua")
        if mod and mod.setType then mod.setType(val) end
        _G.DarlingX.Settings.Tracers.Type = val
    end)

    AddChoice(tracersCard, "Tracer Origin", { "Player", "Bottom", "Center", "Mouse" }, 1, function(val)
        local mod = RequireModule("modules/combat/tracers.lua")
        if mod and mod.setOrigin then mod.setOrigin(val) end
        _G.DarlingX.Settings.Tracers.Origin = val
    end)

    AddChoice(tracersCard, "Tracer Color", { "Rainbow", "Purple", "Blue", "Pink", "Green", "Yellow", "Orange", "Red", "Cyan", "White" }, 1, function(val)
        local mod = RequireModule("modules/combat/tracers.lua")
        if mod then
            if val == "Rainbow" then
                if mod.setRainbow then mod.setRainbow(true) end
            else
                if mod.setRainbow then mod.setRainbow(false) end
                local col = THEMES[val] or Color3.fromRGB(255, 255, 255)
                if mod.setColor then mod.setColor(col) end
            end
        end
    end)

    AddSlider(tracersCard, "Tracer Thickness", 1, 6, 2, 1, function(val)
        local mod = RequireModule("modules/combat/tracers.lua")
        if mod and mod.setThickness then mod.setThickness(val) end
    end)

    -- 4. Skill Blacklist Card
    local blCard = CreateCard(AimbotPage, "Skill Blacklist")
    local blSkills = {
        { name = "Melee Z", cat = "Melee", key = "Z" },
        { name = "Melee X", cat = "Melee", key = "X" },
        { name = "Melee C", cat = "Melee", key = "C" },
        { name = "Sword Z", cat = "Sword", key = "Z" },
        { name = "Sword X", cat = "Sword", key = "X" },
        { name = "Fruit Z", cat = "Fruit", key = "Z" },
        { name = "Fruit X", cat = "Fruit", key = "X" },
        { name = "Fruit C", cat = "Fruit", key = "C" },
        { name = "Fruit V", cat = "Fruit", key = "V" },
        { name = "Fruit F", cat = "Fruit", key = "F" },
        { name = "Fruit TAP", cat = "Fruit", key = "TAP" },
        { name = "Gun Z", cat = "Gun", key = "Z" },
        { name = "Gun X", cat = "Gun", key = "X" },
    }

    local blGrid = Scope:New("Frame", blCard)
    blGrid.Name = "BlacklistGrid"
    blGrid.Size = UDim2.new(1, 0, 0, 225)
    blGrid.BackgroundTransparency = 1
    blGrid.ZIndex = 11
    local blLayout = Scope:New("UIGridLayout", blGrid)
    blLayout.CellSize = UDim2.new(0.5, -4, 0, 26)
    blLayout.CellPadding = UDim2.new(0, 8, 0, 5)
    Scope:Connect(blLayout:GetPropertyChangedSignal("AbsoluteContentSize"),function()
        blGrid.Size = UDim2.new(1, 0, 0, math.max(blLayout.AbsoluteContentSize.Y, 225))
        UpdateCardGeometry(blCard)
    end)

    for _, s in ipairs(blSkills) do
        local isBlacklisted = false
        local bBtn = Scope:New("TextButton", blGrid)
        bBtn.Name = "BL_" .. s.name:gsub("%s+", "_")
        bBtn.BackgroundColor3 = Color3.fromRGB(22, 18, 30)
        bBtn.BackgroundTransparency = 0.5
        bBtn.Text = ""
        bBtn.AutoButtonColor = false
        bBtn.Active = true
        bBtn.Selectable = true
        bBtn.ZIndex = 12
        Scope:New("UICorner", bBtn).CornerRadius = UDim.new(0, 6)
        local stroke = Scope:New("UIStroke", bBtn)
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Thickness = 0.8
        stroke.Color = Color3.fromRGB(55, 50, 75)

        local bLbl = Scope:New("TextLabel", bBtn)
        bLbl.Size = UDim2.new(1, 0, 1, 0)
        bLbl.BackgroundTransparency = 1
        bLbl.Font = Enum.Font.GothamBold
        bLbl.TextSize = 8
        bLbl.TextColor3 = Color3.fromRGB(200, 195, 215)
        bLbl.Text = s.name .. ": ALLOWED"
        bLbl.ZIndex = 13

        ConnectButton(bBtn, function()
            isBlacklisted = not isBlacklisted
            bLbl.Text = s.name .. ": " .. (isBlacklisted and "EXCLUDED" or "ALLOWED")
            bLbl.TextColor3 = isBlacklisted and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(200, 195, 215)
            stroke.Color = isBlacklisted and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(55, 50, 75)

            local blMod = RequireModule("modules/combat/blacklist.lua")
            if blMod then
                if isBlacklisted then
                    blMod.add(s.cat, s.key)
                else
                    blMod.remove(s.cat, s.key)
                end
            end
        end)
    end
    UpdateCardGeometry(blCard)

end
