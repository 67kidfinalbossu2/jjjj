return function()
local PvPPage = RegisterTab("PvP", "PvP", "swords")
local combatCard = CreateCard(PvPPage, "Auto Combat")

    AddToggle(combatCard, "Fast Attack", "Rapid melee and weapon strikes", false, function(state)
        _G.DarlingX_FastAttack = state
        local fa = M.getFastAttack(); if fa then
            if state then fa.enable() else fa.disable() end
        end
        Notify("PvP", "Fast Attack: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(combatCard, "Fruit Fast Attack", "Fast Attack supporting Devil Fruits (By Darling)", false, function(state)
        _G.DarlingX_FruitFastAttack = state
        local ffa = M.getFruitFastAttack()
        if ffa then ffa.toggle(state) end
        local ew = _G.DarlingX_ExtraWidgets or M.getExtraWidgets()
        if ew and ew.UpdateFruitFastAttackVisual then
            ew.UpdateFruitFastAttackVisual(state)
        end
        Notify("PvP", "Fruit Fast Attack: " .. (state and "Enabled" or "Disabled"))
        pcall(SaveConfigProfile)
    end)

    AddToggle(combatCard, "Fruit Fast Attack Floating Widget", "Movable on-screen toggle for Fruit Fast Attack", false, function(state)
        local ew = _G.DarlingX_ExtraWidgets or M.getExtraWidgets()
        if ew and ew.SetFruitFastAttackWidgetVisible then
            ew.SetFruitFastAttackWidgetVisible(state)
        end
        pcall(SaveConfigProfile)
    end)

    AddToggle(combatCard, "Auto Buso Haki", "Keep Armament Haki active", false, function(state)
        local ac = M.getAutoCombat(); if ac then ac.SetAutoBuso(state) end
        Notify("PvP", "Auto Buso: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(combatCard, "Auto Race V3", "Cast Race V3 when in combat", false, function(state)
        local ac = M.getAutoCombat(); if ac then ac.SetAutoV3(state) end
        Notify("PvP", "Auto V3: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(combatCard, "Auto Race V4", "Cast Race V4 when gauge is full", false, function(state)
        local ac = M.getAutoCombat(); if ac then ac.SetAutoV4(state) end
        Notify("PvP", "Auto V4: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(combatCard, "Dragon Gun M1 [Ban Risk]", "Rapid fire M1 gun shots [Ban Risk]", false, function(state)
        _G.DarlingX_DragonM1Enabled = state
        local dg = M.getDragonGun(); if dg then dg.SetEnabled(state) end
        local ew = M.getExtraWidgets(); if ew then ew.SetDragonM1WidgetVisible(state); ew.UpdateDragonM1Visual(state) end
        Notify("PvP", "Dragon Gun M1: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(combatCard, "Saishi Sword One Shot", "Teleport combo with velocity reset (Mobile widget & Z/F keys)", false, function(state)
        local s = M.getSaishiOneShot()
        if s then s.SetEnabled(state) end
        Notify("PvP", "Saishi One Shot: " .. (state and "Enabled" or "Disabled"))
        pcall(SaveConfigProfile)
    end)

    AddToggle(combatCard, "Combat Tracker", "Lock behind target with floating button (Darling/Spooky)", false, function(state)
        local t = M.getTracker()
        if t then t.SetEnabled(state) end
        Notify("PvP", "Combat Tracker: " .. (state and "Enabled" or "Disabled"))
        pcall(SaveConfigProfile)
    end)

    -- 2. Kit One Shot (Fruits M1 One Shot / Kitsune Void)
    local kitCard = CreateCard(PvPPage, "Kit One Shot")

    AddToggle(kitCard, "Kit One Shot", "Instant 18k+ Fruit M1 Void Remote attack", false, function(state)
        local kos = M.getKitOneShot()
        if kos then kos.toggle(state) end
        Notify("PvP", "Kit One Shot: " .. (state and "Enabled" or "Disabled"))
        pcall(SaveConfigProfile)
    end)

    AddChoice(kitCard, "M1 Delay", { "0.05s (Fast)", "0.10s", "0.15s (Def)", "0.25s", "0.50s" }, 3, function(choice)
        local val = tonumber(string.match(choice, "[%d%.]+")) or 0.15
        local kos = M.getKitOneShot()
        if kos and kos.setDelay then kos.setDelay(val) end
        Notify("PvP", "Kit One Shot Delay: " .. tostring(val) .. "s")
    end)

    AddToggle(kitCard, "Kit One Shot Floating Widget", "Movable on-screen toggle for Kit One Shot", false, function(state)
        local ew = _G.DarlingX_ExtraWidgets or M.getExtraWidgets()
        if ew and ew.SetKitOneShotWidgetVisible then
            ew.SetKitOneShotWidgetVisible(state)
        end
    end)

    -- 3. PvP Tech, Camlock & Universal Keybinds
    local techCard = CreateCard(PvPPage, "Combat Tech")

    AddToggle(techCard, "Camlock", "Lock camera onto enemy", false, function(state)
        local cl = M.getCamlock(); if cl then cl.SetEnabled(state) end
    end)

    AddToggle(techCard, "Sanguine Boost", "Forward velocity boost", false, function(state)
        _G.DarlingX_SanguineBoost = state
        local sb = M.getSanguineBoost(); if sb then sb.SetEnabled(state) end
        local ew = M.getExtraWidgets(); if ew then ew.SetSanguineWidgetVisible(state) end
        Notify("PvP", "Sanguine Boost: " .. (state and "Active" or "Inactive"))
    end)

    local sanguineKey = "None"
    AddChoice(techCard, "Camlock Keybind", { "C", "Q", "E", "R", "T", "X", "V", "B", "None" }, 1, function(val)
        local cl = M.getCamlock(); if cl then cl.SetKeybind(val) end
    end)

    AddChoice(techCard, "Sanguine Keybind", { "None", "Z", "Q", "E", "R", "T", "X", "C", "V", "B" }, 1, function(val)
        sanguineKey = val
    end)

    AddSlider(techCard, "Camera FOV", 70, 120, 70, 5, function(val)
        local cl = M.getCamlock(); if cl then cl.SetCameraFOV(val) end
    end)

    local hitboxMod = RequireModule("modules/pvp/hitbox_expander.lua")
    local staticCamMod = RequireModule("modules/pvp/static_cam.lua")

    AddToggle(techCard, "Hitbox Expander", "Expand enemy hitboxes for guaranteed hits", false, function(state)
        if hitboxMod then hitboxMod.SetEnabled(state) end
        Notify("PvP", "Hitbox Expander: " .. (state and "Enabled" or "Disabled"))
    end)

    AddSlider(techCard, "Hitbox Size", 15, 45, 25, 5, function(val)
        if hitboxMod then hitboxMod.SetSize(val) end
    end)

    AddToggle(techCard, "Hitbox Visual Forcefield", "Translucent pulse shader on expanded target", false, function(state)
        if hitboxMod then hitboxMod.SetVisuals(state) end
    end)

    AddToggle(techCard, "Static Camera", "Eliminates camera shake, recoil, and bobbing during PvP", false, function(state)
        if staticCamMod then staticCamMod.SetEnabled(state) end
        Notify("PvP", "Static Camera: " .. (state and "Enabled" or "Disabled"))
    end)

    Scope:Connect(UserInputService.InputBegan,function(input, gpe)
        if gpe then return end
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local key = input.KeyCode.Name
        if sanguineKey ~= "None" and key == sanguineKey then
            local sb = M.getSanguineBoost(); if sb then sb.Trigger() end
        end
    end)

    -- 3. Movement & Agility (PvP Physics)
    local moveCard = CreateCard(PvPPage, "Movement")

    AddToggle(moveCard, "Custom WalkSpeed", "Speed up player movement", false, function(state)
        local mm = M.getMoveMod(); if mm then mm.SetWalkSpeed(state) end
        Notify("PvP", "WalkSpeed: " .. (state and "Enabled" or "Disabled"))
    end)

    AddSlider(moveCard, "WalkSpeed Value", 16, 500, 150, 5, function(val)
        local mm = M.getMoveMod(); if mm then mm.SetWalkSpeedValue(val) end
    end)

    AddToggle(moveCard, "Custom Dash Length", "Increase dash distance", false, function(state)
        local mm = M.getMoveMod(); if mm then mm.SetDashLength(state) end
        Notify("PvP", "Dash Length: " .. (state and "Enabled" or "Disabled"))
    end)

    AddSlider(moveCard, "Dash Distance", 15, 150, 30, 5, function(val)
        local mm = M.getMoveMod(); if mm then mm.SetDashDistance(val) end
    end)

    AddToggle(moveCard, "Super Jump", "High jump leap", false, function(state)
        local mm = M.getMoveMod(); if mm then mm.SetSuperJump(state) end
        Notify("PvP", "Super Jump: " .. (state and "Enabled" or "Disabled"))
    end)

    AddSlider(moveCard, "Super Jump Force", 50, 350, 216, 5, function(val)
        local mm = M.getMoveMod(); if mm then mm.SetSuperJumpPower(val) end
    end)

    AddToggle(moveCard, "Infinite Jump", "Jump continuously in mid-air", false, function(state)
        local mm = M.getMoveMod(); if mm then mm.SetInfiniteJump(state) end
        Notify("PvP", "Infinite Jump: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(moveCard, "Noclip Wallpass", "Pass through walls and objects", false, function(state)
        local mm = M.getMoveMod(); if mm then mm.SetNoclip(state) end
        Notify("PvP", "Noclip: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(moveCard, "Walk on Water", "Walk on ocean surface", false, function(state)
        local mm = M.getMoveMod(); if mm then mm.SetWalkOnWater(state) end
        Notify("PvP", "Walk on Water: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(moveCard, "Anti-Lava Damage", "Immunity to lava damage", false, function(state)
        local mm = M.getMoveMod(); if mm then mm.SetAntiLava(state) end
        Notify("PvP", "Anti-Lava: " .. (state and "Active" or "Disabled"))
    end)

    AddToggle(moveCard, "Fly", "Glide freely through the air", false, function(state)
        local mm = M.getMoveMod(); if mm then mm.SetFly(state) end
        Notify("PvP", "Fly: " .. (state and "Enabled" or "Disabled"))
    end)

    AddSlider(moveCard, "Fly Speed", 20, 500, 70, 5, function(val)
        local mm = M.getMoveMod(); if mm then mm.SetFlySpeed(val) end
    end)

end
