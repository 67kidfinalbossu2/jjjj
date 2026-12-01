return function()
local WaifuPage = RegisterTab("WaifuAI", "Waifu AI", "sparkles")
Pages["WaifuAI"] = WaifuPage
Pages["Ai"] = WaifuPage
Pages["MonodyAI"] = WaifuPage
WaifuPage.ScrollingEnabled = true
    WaifuPage.Active = true
    WaifuPage.Selectable = true
    WaifuPage.ScrollBarThickness = 3
    WaifuPage.CanvasSize = UDim2.new(0, 0, 0, 850)

    local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    local defaultCompanionSize = isMobile and 88 or 115

    _G.DarlingX.MikaSize = _G.DarlingX.MikaSize or defaultCompanionSize
    _G.DarlingX.MikaCombatReactions = (_G.DarlingX.MikaCombatReactions ~= false)
    _G.DarlingX.MikaFollow = (_G.DarlingX.MikaFollow ~= false)
    _G.DarlingX.MikaAutoTalk = (_G.DarlingX.MikaAutoTalk ~= false)
    _G.DarlingX.MikaTintReactive = (_G.DarlingX.MikaTintReactive ~= false)

    local function getMikaModule()
        local m = M.get("modules/ai/mika.lua")
        if not m then
            pcall(function() m = RequireModule("modules/ai/mika.lua") end)
        end
        return m
    end

    local function destroyMika()
        if _G.MikaCompanion and type(_G.MikaCompanion.Destroy) == "function" then
            pcall(function() _G.MikaCompanion:Destroy() end)
        end
        _G.MikaCompanion = nil

        local mod = getMikaModule()
        if mod and mod.Destroy then
            pcall(function() mod.Destroy() end)
        end

        if ScreenGui then
            pcall(function()
                for _, child in ipairs(ScreenGui:GetChildren()) do
                    if child.Name == "MikaCompanion" then
                        child:Destroy()
                    end
                end
            end)
        end
        local pGui = lp and lp:FindFirstChild("PlayerGui")
        if pGui then
            pcall(function()
                local oldGui = pGui:FindFirstChild("MikaCompanionGui")
                if oldGui then oldGui:Destroy() end
            end)
        end
    end

    local function spawnMika()
        destroyMika()
        local mod = getMikaModule()
        if mod and mod.Spawn then
            mod.Spawn({
                Parent = ScreenGui,
                Size = _G.DarlingX.MikaSize or defaultCompanionSize,
                ThemeColor = CurrentAccent,
                TintReactive = _G.DarlingX.MikaTintReactive,
                CombatReactions = _G.DarlingX.MikaCombatReactions,
                FollowMouse = _G.DarlingX.MikaFollow,
                AutoTalk = _G.DarlingX.MikaAutoTalk,
                Language = _G.DarlingX.CurrentLanguage or "en"
            })
        end
    end

    -- CARD 1: WAIFU AI COMPANION
    local waifuCard = CreateCard(WaifuPage, "Waifu AI Companion")
    waifuCard.LayoutOrder = 1

    AddToggle(waifuCard, "Enable Waifu", "Summons your floating anime companion with kawaii reactions and expressions", false, function(state)
        _G.DarlingX.MikaActive = state
        if state then
            spawnMika()
            Notify("Waifu AI", "Mika is ready to join you on your adventure! ♡", 2.5)
        else
            destroyMika()
            Notify("Waifu AI", "Mika went to take a sweet nap. (⁠-⁠_⁠-⁠)⁠z⁠z⁠Z", 2.0)
        end
    end)

    AddButton(waifuCard, "Talk to Waifu", function()
        if _G.MikaCompanion and _G.MikaCompanion.RandomPhrase then
            _G.MikaCompanion:RandomPhrase()
        else
            Notify("Waifu AI", "Enable Waifu first to talk to her.", 2.5)
        end
    end)

    AddButton(waifuCard, "Dance Animation", function()
        if _G.MikaCompanion and _G.MikaCompanion.Express then
            _G.MikaCompanion:Express("dance", 6)
            if _G.MikaCompanion.Speak then
                _G.MikaCompanion:Speak("Look at me dance for you! ♡ (⁠｡⁠♡⁠‿⁠♡⁠｡⁠)", "dance", 5)
            end
        else
            Notify("Waifu AI", "Enable Waifu first.", 2.0)
        end
    end)

    AddButton(waifuCard, "Cheer Up / Kawaii Quote", function()
        if _G.MikaCompanion and _G.MikaCompanion.Express then
            _G.MikaCompanion:Express("love", 5)
            if _G.MikaCompanion.Speak then
                _G.MikaCompanion:Speak("You can do anything! I believe in you! ♡", "love", 5)
            end
        else
            Notify("Waifu AI", "Enable Waifu first.", 2.0)
        end
    end)

    AddButton(waifuCard, "Combat / Danger Alert", function()
        if _G.MikaCompanion and _G.MikaCompanion.ReactToLowHp then
            _G.MikaCompanion:ReactToLowHp()
        else
            Notify("Waifu AI", "Enable Waifu first.", 2.0)
        end
    end)

    -- CARD 2: WAIFU SETTINGS
    local settingsCard = CreateCard(WaifuPage, "Waifu Settings")
    settingsCard.LayoutOrder = 2

    AddToggle(settingsCard, "Combat & Danger Reactions", "Waifu reacts to enemy kills, low HP, and player death", true, function(state)
        _G.DarlingX.MikaCombatReactions = state
        if _G.MikaCompanion then _G.MikaCompanion.combatReactions = state end
        Notify("Waifu AI", "Combat Reactions: " .. (state and "Enabled" or "Disabled"))
    end)

    AddToggle(settingsCard, "Follow Cursor / Touch", "Companion eyes and head follow cursor or touch pointer", true, function(state)
        _G.DarlingX.MikaFollow = state
        if _G.MikaCompanion and _G.MikaCompanion.SetFollow then _G.MikaCompanion:SetFollow(state) end
    end)

    AddToggle(settingsCard, "Automatic Thoughts", "Occasional thoughts and cute comments while playing", true, function(state)
        _G.DarlingX.MikaAutoTalk = state
        if _G.MikaCompanion and _G.MikaCompanion.SetAutoTalk then _G.MikaCompanion:SetAutoTalk(state) end
    end)

    AddToggle(settingsCard, "Theme Color Reactive", "Adapts companion accent details to current UI theme", true, function(state)
        _G.DarlingX.MikaTintReactive = state
        if _G.MikaCompanion and _G.MikaCompanion.SetThemeColor then
            _G.MikaCompanion.tintReactive = state
            _G.MikaCompanion:SetThemeColor(CurrentAccent)
        end
    end)

    AddSlider(settingsCard, "Waifu Size", 55, 180, defaultCompanionSize, 5, function(val)
        _G.DarlingX.MikaSize = val
        if _G.MikaCompanion and _G.MikaCompanion.SetSize then
            _G.MikaCompanion:SetSize(val)
        end
    end)

    UpdateCardGeometry(waifuCard)
    UpdateCardGeometry(settingsCard)
    UpdatePageCanvas(WaifuPage)

end
