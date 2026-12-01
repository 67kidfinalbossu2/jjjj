return function()
local ConfigPage = RegisterTab("Config", "Config", "sliders-horizontal")
local MiscPage = ConfigPage
Pages["Misc"] = ConfigPage
Pages["Config"] = ConfigPage
local playerCard = CreateCard(ConfigPage, "Player Profile")

    local playerRow = Scope:New("Frame", playerCard)
    playerRow.Name = "PlayerInfoRow"
    playerRow.Size = UDim2.new(1, 0, 0, 68)
    playerRow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    playerRow.BackgroundTransparency = 0.92
    playerRow.ZIndex = 12
    Scope:New("UICorner", playerRow).CornerRadius = UDim.new(0, 8)
    local plStroke = Scope:New("UIStroke", playerRow)
    plStroke.Color = Color3.fromRGB(255, 255, 255)
    plStroke.Thickness = 0.8
    plStroke.Transparency = 0.88

    local pAvatar = Scope:New("ImageLabel", playerRow)
    pAvatar.Name = "PlayerAvatar"
    pAvatar.Size = UDim2.new(0, 48, 0, 48)
    pAvatar.Position = UDim2.new(0, 10, 0.5, -24)
    pAvatar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    pAvatar.BackgroundTransparency = 0.88
    pAvatar.ZIndex = 13
    Scope:New("UICorner", pAvatar).CornerRadius = UDim.new(0, 8)
    local paStroke = Scope:New("UIStroke", pAvatar)
    paStroke.Color = CurrentAccent
    paStroke.Thickness = 0.8
    paStroke.Transparency = 0.85
    RegisterThemeStroke(paStroke)

    pcall(function()
        if lp and lp.UserId then
            pAvatar.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. tostring(lp.UserId) .. "&width=150&height=150&format=png"
        end
    end)

    local pInfo = Scope:New("Frame", playerRow)
    pInfo.Name = "PlayerDetails"
    pInfo.Size = UDim2.new(1, -72, 1, 0)
    pInfo.Position = UDim2.new(0, 68, 0, 0)
    pInfo.BackgroundTransparency = 1
    pInfo.ZIndex = 13

    local pName = Scope:New("TextLabel", pInfo)
    pName.Name = "DisplayName"
    pName.Size = UDim2.new(1, 0, 0, 20)
    pName.Position = UDim2.new(0, 0, 0, 8)
    pName.BackgroundTransparency = 1
    pName.Text = (lp and lp.DisplayName) and (lp.DisplayName .. " (@" .. lp.Name .. ")") or "Player"
    pName.TextColor3 = Color3.fromRGB(255, 255, 255)
    pName.Font = Enum.Font.GothamBold
    pName.TextSize = 12.5
    pName.TextXAlignment = Enum.TextXAlignment.Left
    pName.ZIndex = 13

    local pSub = Scope:New("TextLabel", pInfo)
    pSub.Name = "AccountMeta"
    pSub.Size = UDim2.new(1, 0, 0, 16)
    pSub.Position = UDim2.new(0, 0, 0, 28)
    pSub.BackgroundTransparency = 1
    local accAge = (lp and lp.AccountAge) and tostring(lp.AccountAge) .. " days" or "Unknown"
    local uid = (lp and lp.UserId) and tostring(lp.UserId) or "0"
    pSub.Text = "Account Age: " .. accAge .. "  •  UID: " .. uid
    pSub.TextColor3 = CurrentAccent
    pSub.Font = Enum.Font.GothamMedium
    pSub.TextSize = 9
    pSub.TextXAlignment = Enum.TextXAlignment.Left
    pSub.ZIndex = 13
    RegisterThemeText(pSub)

    local pRank = Scope:New("TextLabel", pInfo)
    pRank.Name = "StatusRank"
    pRank.Size = UDim2.new(1, 0, 0, 14)
    pRank.Position = UDim2.new(0, 0, 0, 44)
    pRank.BackgroundTransparency = 1
    pRank.Text = "Premium User  •  Active Session"
    RegisterTranslatable(pRank, "Premium User  •  Active Session")
    pRank.TextColor3 = Color3.fromRGB(180, 175, 200)
    pRank.Font = Enum.Font.Gotham
    pRank.TextSize = 8.5
    pRank.TextXAlignment = Enum.TextXAlignment.Left
    pRank.ZIndex = 13

    UpdateCardGeometry(playerCard)

    -- 2. Official Community & Discord
    local communityCard = CreateCard(ConfigPage, "Community")

    AddButton(communityCard, "Copy Discord Invite Link", function()
        local discordUrl = "https://discord.gg/DyG2BSMfVg"
        local copied = false
        local setclip = (type(setclipboard) == "function" and setclipboard)
            or (type(getgenv) == "function" and type(getgenv().setclipboard) == "function" and getgenv().setclipboard)
            or (type(toclipboard) == "function" and toclipboard)
            or (type(getgenv) == "function" and type(getgenv().toclipboard) == "function" and getgenv().toclipboard)
            or (syn and syn.write_clipboard)
        if setclip then
            pcall(setclip, discordUrl)
            copied = true
        end
        Notify("Discord", copied and "Link copied to clipboard!" or discordUrl, 3)
    end)

    -- 3. Language & Localization
    local langCard = CreateCard(ConfigPage, "Language")
    AddChoice(langCard, "Interface Language", { "English", "Spanish", "Portuguese", "French", "Vietnamese" }, 1, function(val)
        ApplyLanguage(val)
        Notify("Language", "Language set to " .. val)
    end)

    -- 4. World & Client Optimization
    local clientCard = CreateCard(ConfigPage, "Performance")

    AddToggle(clientCard, "FFlags 1 (FPS Booster)", "120 FPS cap, smooth plastic textures, removes atmosphere fog, hides debris", false, function(state)
        SetFFlags1(state)
    end)

    AddToggle(clientCard, "No Animations", "Stops non-attack animations to fix sideways bug and character freezes", false, function(state)
        SetNoAnimations(state)
    end)

    AddButton(clientCard, "Apply Fast FFlags (Potato Mode)", function()
        ApplyFastFFlags()
    end)

    AddButton(clientCard, "Rejoin Current Server", function()
        RejoinServer()
    end)

    -- 5. Configuration Profiles
    local configCard = CreateCard(ConfigPage, "Config")

    AddButton(configCard, "Reset Config", function()
        if ResetConfigProfile then
            ResetConfigProfile()
        end
    end)

    -- 6. Development Team & Content Creators
    local creditsCard = CreateCard(ConfigPage, "Credits")

    local creatorRow = Scope:New("Frame", creditsCard)
    creatorRow.Size = UDim2.new(1, 0, 0, 70)
    creatorRow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    creatorRow.BackgroundTransparency = 0.92
    Scope:New("UICorner", creatorRow).CornerRadius = UDim.new(0, 8)
    local crStroke = Scope:New("UIStroke", creatorRow)
    crStroke.Color = Color3.fromRGB(255, 255, 255)
    crStroke.Thickness = 0.8
    crStroke.Transparency = 0.88

    local avatarImg = Scope:New("ImageLabel", creatorRow)
    avatarImg.Size = UDim2.new(0, 50, 0, 50)
    avatarImg.Position = UDim2.new(0, 10, 0.5, -25)
    avatarImg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    avatarImg.BackgroundTransparency = 0.88
    avatarImg.Image = GetCreatorAsset()
    Scope:New("UICorner", avatarImg).CornerRadius = UDim.new(0, 8)
    local avStroke = Scope:New("UIStroke", avatarImg)
    avStroke.Color = CurrentAccent
    avStroke.Thickness = 0.8
    avStroke.Transparency = 0.85
    RegisterThemeStroke(avStroke)

    local infoContainer = Scope:New("Frame", creatorRow)
    infoContainer.Size = UDim2.new(1, -75, 1, 0)
    infoContainer.Position = UDim2.new(0, 70, 0, 0)
    infoContainer.BackgroundTransparency = 1

    local nameLbl = Scope:New("TextLabel", infoContainer)
    nameLbl.Size = UDim2.new(1, 0, 0, 22)
    nameLbl.Position = UDim2.new(0, 0, 0, 10)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Text = "Darling"
    nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 13
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left

    local roleLbl1 = Scope:New("TextLabel", infoContainer)
    roleLbl1.Size = UDim2.new(1, 0, 0, 20)
    roleLbl1.Position = UDim2.new(0, 0, 0, 32)
    roleLbl1.BackgroundTransparency = 1
    roleLbl1.Text = "Developer & Content Creator"
    roleLbl1.TextColor3 = CurrentAccent
    roleLbl1.Font = Enum.Font.GothamMedium
    roleLbl1.TextSize = 9.5
    roleLbl1.TextXAlignment = Enum.TextXAlignment.Left
    RegisterThemeText(roleLbl1)
    RegisterTranslatable(roleLbl1, "Developer & Content Creator")

    UpdateCardGeometry(creditsCard)

end
