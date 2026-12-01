return function()
local SoruPage = RegisterTab("Soru", "Soru", "zap")
local soruMod = nil
    local function getSoruMod()
        if not soruMod then soruMod = RequireModule("modules/soru/soru_controller.lua") end
        return soruMod
    end
    task.spawn(function() pcall(getSoruMod) end)

    -- 1. Soru Flashstep Engine
    local cdCard = CreateCard(SoruPage, "Infinite Soru [Ban Risk]")

    AddToggle(cdCard, "Infinite Soru [Ban Risk]", "Remove flashstep cooldown [Ban Risk]", false, function(state)
        local sm = getSoruMod(); if sm and sm.setInfinite then sm.setInfinite(state) end
        Notify("Soru", "Infinite Soru: " .. (state and "Enabled" or "Disabled"))
    end)

    -- 2. Soru Combat Aimbot
    local aimCard = CreateCard(SoruPage, "Soru Aimbot")

    AddToggle(aimCard, "Soru Aimbot", "Teleport soru directly to enemy", false, function(state)
        local sm = getSoruMod(); if sm and sm.setAimbot then sm.setAimbot(state) end
        Notify("Soru", "Soru Aimbot: " .. (state and "Enabled" or "Disabled"))
    end)

    AddChoice(aimCard, "Soru Target Mode", { "Nearest Player", "Selected Player" }, 1, function(val)
        local sm = getSoruMod(); if sm then sm.TargetMode = val end
    end)

    local playerList = { "None" }
    pcall(function()
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then table.insert(playerList, p.Name) end
        end
    end)
    AddChoice(aimCard, "Target Player Selection", playerList, 1, function(val)
        local sm = getSoruMod(); if sm then sm.SelectedPlayer = (val ~= "None" and val or nil) end
    end)

    AddSlider(aimCard, "Max Soru Range", 200, 3000, 2000, 100, function(val)
        local sm = getSoruMod(); if sm then sm.MaxDistance = val end
    end)

    -- 3. Soru Skill Combo Automation
    local comboCard = CreateCard(SoruPage, "Soru Skill Combo")

    AddToggle(comboCard, "Auto Skill on Soru", "Use skill instantly after Soru", false, function(state)
        local sm = getSoruMod(); if sm and sm.setSkillCombo then sm.setSkillCombo(state) end
        Notify("Soru", "Skill Combo: " .. (state and "Enabled" or "Disabled"))
    end)

    AddChoice(comboCard, "Combo Weapon", { "Fruit", "Melee", "Sword", "Gun" }, 1, function(val)
        local sm = getSoruMod(); if sm then sm.SkillWeapon = val end
    end)

    AddChoice(comboCard, "Combo Key", { "Z", "X", "C", "V", "F" }, 1, function(val)
        local sm = getSoruMod(); if sm then sm.SkillKey = val end
    end)

    AddSlider(comboCard, "Skill Delay", 50, 800, 300, 25, function(val)
        local sm = getSoruMod(); if sm then sm.SkillDelay = val / 1000 end
    end)

end
