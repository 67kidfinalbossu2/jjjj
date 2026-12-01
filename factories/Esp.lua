return function()
local ESPPage = RegisterTab("Esp", "ESP", "scan")
local espMod = nil
    local function getEspMod()
        if not espMod then espMod = RequireModule("modules/esp/esp_pvp.lua") end
        return espMod
    end
    task.spawn(function() pcall(getEspMod) end)
    local espControls = {}

    -- 1. Master Visuals & Chams
    local radarCard = CreateCard(ESPPage, "ESP Visuals")

    local masterToggle = AddToggle(radarCard, "Master ESP", "Enable player visual highlights", false, function(state)
        local em = getEspMod(); if em and em.toggle then em.toggle(state) end
        Notify("ESP", "Player ESP: " .. (state and "Enabled" or "Disabled"))
    end)

    AddChoice(radarCard, "ESP Style", { "2D Boxes", "Overhead Billboard" }, 1, function(val)
        local em = getEspMod(); if em then em.Style = val:find("Billboard") and "Overhead Billboard" or "2D Boxes" end
        Notify("ESP", "Style: " .. val)
    end)

    -- Quick Action Row: Enable All / Disable All
    local quickRow = Scope:New("Frame", radarCard)
    quickRow.Size = UDim2.new(1, 0, 0, 26)
    quickRow.BackgroundTransparency = 1
    local qLayout = Scope:New("UIGridLayout", quickRow)
    qLayout.CellSize = UDim2.new(0.5, -4, 1, 0)
    qLayout.CellPadding = UDim2.new(0, 8, 0, 0)

    local function makeQuickBtn(txt, callback)
        local btn = Scope:New("TextButton", quickRow)
        btn.BackgroundColor3 = Color3.fromRGB(22, 18, 32)
        btn.BackgroundTransparency = 0.45
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Active = true
        btn.Selectable = true
        Scope:New("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local bStr = Scope:New("UIStroke", btn)
        bStr.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        bStr.Color = CurrentAccent
        bStr.Thickness = 0.8
        bStr.Transparency = 0.5
        RegisterThemeStroke(bStr)

        local bLbl = Scope:New("TextLabel", btn)
        bLbl.Size = UDim2.new(1, 0, 1, 0)
        bLbl.BackgroundTransparency = 1
        bLbl.Font = Enum.Font.GothamBold
        bLbl.TextSize = 8.5
        bLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
        bLbl.Text = txt
        RegisterTranslatable(bLbl, txt)

        ConnectButton(btn, callback)
        return btn
    end

    makeQuickBtn("Enable All Visuals", function()
        if espMod and espMod.toggle then espMod.toggle(true) end
        if masterToggle and masterToggle.SetState then masterToggle.SetState(true, false) end
        for name, ctrl in pairs(espControls) do
            if ctrl and ctrl.SetState then ctrl.SetState(true, true) end
        end
        Notify("ESP", "All Player ESP Visuals: Enabled")
    end)

    makeQuickBtn("Disable All Visuals", function()
        if espMod and espMod.toggle then espMod.toggle(false) end
        if masterToggle and masterToggle.SetState then masterToggle.SetState(false, false) end
        for name, ctrl in pairs(espControls) do
            if ctrl and ctrl.SetState then ctrl.SetState(false, true) end
        end
        Notify("ESP", "All Player ESP Visuals: Disabled")
    end)

    -- 2. Player Radar Elements
    local elementsCard = CreateCard(ESPPage, "Radar Elements")

    espControls.Boxes = AddToggle(elementsCard, "Player 2D Boxes", "Draws dynamic bounding boxes around enemy players", false, function(state)
        if espMod then espMod.Boxes = state end
    end)

    espControls.Names = AddToggle(elementsCard, "Player Names", "Displays formatted usernames above character heads", false, function(state)
        if espMod then espMod.Names = state end
    end)

    espControls.Health = AddToggle(elementsCard, "Player Health Status", "Displays live gradient health bars and HP percentage", false, function(state)
        if espMod then espMod.Health = state end
    end)

    espControls.Distance = AddToggle(elementsCard, "Distance Indicator", "Shows distance measurement in studs below player feet", false, function(state)
        if espMod then espMod.Distance = state end
    end)

    espControls.Tool = AddToggle(elementsCard, "Equipped Tool / Weapon", "Shows weapon, sword, fruit or gun held by the player", false, function(state)
        if espMod then espMod.Tool = state end
    end)

    espControls.Fruit = AddToggle(elementsCard, "Devil Fruit Tracker", "Identifies equipped Devil Fruit power (Kitsune, Portal, etc.)", false, function(state)
        if espMod then espMod.Fruit = state end
    end)

    espControls.Bounty = AddToggle(elementsCard, "Player Bounty Tracker", "Displays player bounty or honor value in millions", false, function(state)
        if espMod then espMod.Bounty = state end
    end)

    espControls.Level = AddToggle(elementsCard, "Player Level Display", "Shows player rank and numerical level tag", false, function(state)
        if espMod then espMod.Level = state end
    end)

    espControls.PvPStatus = AddToggle(elementsCard, "Combat PvP Status", "Detects safe zone and in-combat status indicators", false, function(state)
        if espMod then espMod.PvPStatus = state end
    end)

    -- 3. Chams & Tracers
    local chamsCard = CreateCard(ESPPage, "Chams & Tracers")

    espControls.Chams = AddToggle(chamsCard, "Player Chams (Highlight)", "Illuminates full player character models through walls", false, function(state)
        if espMod then espMod.Chams = state end
        Notify("ESP", "Chams: " .. (state and "Enabled" or "Disabled"))
    end)

    AddChoice(chamsCard, "Chams Highlight Color", { "Red", "Purple", "Pink", "Blue", "Green", "Cyan", "Yellow", "White" }, 1, function(val)
        if espMod then
            local col = THEMES[val] or Color3.fromRGB(244, 63, 94)
            espMod.ChamsColor = col
        end
    end)

    espControls.Tracers = AddToggle(chamsCard, "Player Tracers", "Draws line from bottom of screen to tracked players", false, function(state)
        if espMod then espMod.Tracers = state end
        Notify("ESP", "Tracers: " .. (state and "Enabled" or "Disabled"))
    end)

    AddChoice(chamsCard, "Player Tracer Color", { "White", "Red", "Purple", "Pink", "Blue", "Green", "Cyan", "Yellow" }, 1, function(val)
        if espMod then
            local col = THEMES[val] or Color3.fromRGB(255, 255, 255)
            espMod.TracerColor = col
        end
    end)

    AddSlider(chamsCard, "ESP Text Font Size", 10, 22, 13, 1, function(val)
        if espMod then espMod.TextSize = val end
    end)

    -- 4. X-Ray Wall Vision (Quantum Onyx Engine)
    local xrayCard = CreateCard(ESPPage, "X-Ray Wall Vision")
    local xrayActive = false
    local xrayConn = nil

    local function applyXray(enabled)
        xrayActive = enabled
        for _, descendant in ipairs(Workspace:GetDescendants()) do
            if descendant:IsA("BasePart") and not descendant.Parent:FindFirstChildOfClass("Humanoid") and not (descendant.Parent.Parent and descendant.Parent.Parent:FindFirstChildOfClass("Humanoid")) then
                descendant.LocalTransparencyModifier = enabled and 0.7 or 0
            end
        end
        if enabled and not xrayConn then
            xrayConn = Scope:Connect(Workspace.DescendantAdded,function(descendant)
                if xrayActive and descendant:IsA("BasePart") then
                    task.wait()
                    if not descendant.Parent:FindFirstChildOfClass("Humanoid") and not (descendant.Parent.Parent and descendant.Parent.Parent:FindFirstChildOfClass("Humanoid")) then
                        descendant.LocalTransparencyModifier = 0.7
                    end
                end
            end)
        elseif not enabled and xrayConn then
            xrayConn:Disconnect()
            xrayConn = nil
        end
    end

    AddToggle(xrayCard, "X-Ray Vision", "Makes map walls and objects transparent to spot players and chests easily", false, function(state)
        applyXray(state)
        Notify("ESP", "X-Ray Vision: " .. (state and "Enabled" or "Disabled"), 2.5)
        pcall(SaveConfigProfile)
    end)

end
