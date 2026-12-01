return function()
local PlayersPage = RegisterTab("Players", "Players", "users")
        local pCard = CreateCard(PlayersPage, "Player Management")
        
        local filterText = ""

        local SpectateGui = Scope:New("ScreenGui")
        SpectateGui.Name = "MonodySpectateGui"
        SpectateGui.ResetOnSpawn = false
        SpectateGui.DisplayOrder = 999
        pcall(function() SpectateGui.Parent = parentGui or (lp and lp:FindFirstChild("PlayerGui")) or CoreGui end)

        local StopSpecBtn = Scope:New("TextButton", SpectateGui)
        StopSpecBtn.Name = "StopSpectateBtn"
        StopSpecBtn.Size = UDim2.new(0, 140, 0, 30)
        StopSpecBtn.Position = UDim2.new(0.5, -70, 0, 15)
        StopSpecBtn.BackgroundColor3 = Color3.fromRGB(20, 16, 28)
        StopSpecBtn.BackgroundTransparency = 0.3
        StopSpecBtn.Text = ""
        StopSpecBtn.AutoButtonColor = false
        StopSpecBtn.Visible = false
        Scope:New("UICorner", StopSpecBtn).CornerRadius = UDim.new(0, 8)
        local specStroke = Scope:New("UIStroke", StopSpecBtn)
        specStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        specStroke.Color = Color3.fromRGB(255, 90, 90)
        specStroke.Thickness = 1

        local specLbl = Scope:New("TextLabel", StopSpecBtn)
        specLbl.Size = UDim2.new(1, 0, 1, 0)
        specLbl.BackgroundTransparency = 1
        specLbl.Font = Enum.Font.GothamBold
        specLbl.TextSize = 10
        specLbl.TextColor3 = Color3.fromRGB(255, 90, 90)
        specLbl.Text = "Stop Spectating"
        RegisterTranslatable(specLbl, "Stop Spectating")

        local currentSpectating = nil
        local function StopSpectate()
            currentSpectating = nil
            StopSpecBtn.Visible = false
            pcall(function()
                local char = lp.Character or lp.CharacterAdded:Wait()
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then Workspace.CurrentCamera.CameraSubject = hum end
            end)
        end
        ConnectButton(StopSpecBtn, StopSpectate)

        local function RenderPlayers()
            for _, ch in ipairs(pCard:GetChildren()) do
                if ch.Name:find("^PlayerRow_") then
                    ch:Destroy()
                end
            end

            local allPlayers = Players:GetPlayers()
            for idx, p in ipairs(allPlayers) do
                local pName = p.Name
                local pDisp = p.DisplayName
                if filterText == "" or pName:lower():find(filterText:lower(), 1, true) or pDisp:lower():find(filterText:lower(), 1, true) then
                    local pRow = Scope:New("Frame", pCard)
                    pRow.Name = "PlayerRow_" .. p.UserId
                    pRow.Size = UDim2.new(1, 0, 0, 48)
                    pRow.BackgroundColor3 = Color3.fromRGB(15, 12, 22)
                    pRow.BackgroundTransparency = 0.75
                    pRow.BorderSizePixel = 0
                    pRow.LayoutOrder = 10 + idx
                    Scope:New("UICorner", pRow).CornerRadius = UDim.new(0, 8)
                    local rStroke = Scope:New("UIStroke", pRow)
                    rStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                    rStroke.Color = Color3.fromRGB(45, 40, 60)
                    rStroke.Thickness = 0.8
                    rStroke.Transparency = 0.6

                    local avatarImg = Scope:New("ImageLabel", pRow)
                    avatarImg.Size = UDim2.new(0, 32, 0, 32)
                    avatarImg.Position = UDim2.new(0, 8, 0.5, -16)
                    avatarImg.BackgroundColor3 = Color3.fromRGB(25, 20, 35)
                    avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150"
                    Scope:New("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)

                    local nameLbl = Scope:New("TextLabel", pRow)
                    nameLbl.Size = UDim2.new(1, -178, 0, 15)
                    nameLbl.Position = UDim2.new(0, 46, 0, 6)
                    nameLbl.BackgroundTransparency = 1
                    nameLbl.Font = Enum.Font.GothamBold
                    nameLbl.TextSize = 10
                    nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
                    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
                    nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
                    nameLbl.Text = pDisp .. (p == lp and " (You)" or "")

                    local uLbl = Scope:New("TextLabel", pRow)
                    uLbl.Size = UDim2.new(1, -178, 0, 11)
                    uLbl.Position = UDim2.new(0, 46, 0, 20)
                    uLbl.BackgroundTransparency = 1
                    uLbl.Font = Enum.Font.GothamMedium
                    uLbl.TextSize = 8
                    uLbl.TextColor3 = Color3.fromRGB(180, 175, 200)
                    uLbl.TextXAlignment = Enum.TextXAlignment.Left
                    uLbl.TextTruncate = Enum.TextTruncate.AtEnd
                    uLbl.Text = "@" .. pName

                    local hpTrack = Scope:New("Frame", pRow)
                    hpTrack.Size = UDim2.new(0, 75, 0, 4)
                    hpTrack.Position = UDim2.new(0, 46, 0, 33)
                    hpTrack.BackgroundColor3 = Color3.fromRGB(30, 26, 42)
                    Scope:New("UICorner", hpTrack).CornerRadius = UDim.new(1, 0)

                    local hpFill = Scope:New("Frame", hpTrack)
                    hpFill.Size = UDim2.new(1, 0, 1, 0)
                    hpFill.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
                    Scope:New("UICorner", hpFill).CornerRadius = UDim.new(1, 0)

                    local hpLbl = Scope:New("TextLabel", pRow)
                    hpLbl.Size = UDim2.new(0, 35, 0, 10)
                    hpLbl.Position = UDim2.new(0, 125, 0, 30)
                    hpLbl.BackgroundTransparency = 1
                    hpLbl.Font = Enum.Font.GothamMedium
                    hpLbl.TextSize = 7.5
                    hpLbl.TextColor3 = Color3.fromRGB(210, 205, 225)
                    hpLbl.TextXAlignment = Enum.TextXAlignment.Left
                    hpLbl.Text = "100%"

                    local function UpdateHealth()
                        local char = p.Character
                        local hum = char and char:FindFirstChildOfClass("Humanoid")
                        if hum and hum.MaxHealth > 0 then
                            local frac = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                            hpFill.Size = UDim2.new(frac, 0, 1, 0)
                            hpLbl.Text = math.floor(hum.Health) .. " (" .. math.floor(frac * 100) .. "%)"
                            if frac > 0.5 then
                                hpFill.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
                            elseif frac > 0.25 then
                                hpFill.BackgroundColor3 = Color3.fromRGB(241, 196, 15)
                            else
                                hpFill.BackgroundColor3 = Color3.fromRGB(231, 76, 60)
                            end
                        else
                            hpFill.Size = UDim2.new(0, 0, 1, 0)
                            hpLbl.Text = "0%"
                        end
                    end
                    UpdateHealth()

                    if p.Character then
                        local hum = p.Character:FindFirstChildOfClass("Humanoid")
                        if hum then Scope:Connect(hum.HealthChanged,UpdateHealth) end
                    end
                    Scope:Connect(p.CharacterAdded,function(char)
                        task.wait(0.2)
                        local hum = char:WaitForChild("Humanoid", 3)
                        if hum then Scope:Connect(hum.HealthChanged,UpdateHealth) end
                        UpdateHealth()
                    end)

                    if p ~= lp then
                        local btnBox = Scope:New("Frame", pRow)
                        btnBox.Name = "ActionBox"
                        btnBox.Size = UDim2.new(0, 124, 0, 24)
                        btnBox.Position = UDim2.new(1, -128, 0.5, -12)
                        btnBox.BackgroundTransparency = 1

                        local bList = Scope:New("UIListLayout", btnBox)
                        bList.FillDirection = Enum.FillDirection.Horizontal
                        bList.HorizontalAlignment = Enum.HorizontalAlignment.Right
                        bList.VerticalAlignment = Enum.VerticalAlignment.Center
                        bList.Padding = UDim.new(0, 5)

                        local blBtn = Scope:New("TextButton", btnBox)
                        blBtn.Size = UDim2.new(0, 58, 0, 24)
                        local isBl = _G.DarlingBlacklistedPlayers and _G.DarlingBlacklistedPlayers[p.UserId]
                        blBtn.BackgroundColor3 = isBl and Color3.fromRGB(231, 76, 60) or Color3.fromRGB(255, 255, 255)
                        blBtn.BackgroundTransparency = isBl and 0.25 or 0.92
                        blBtn.Text = ""
                        blBtn.AutoButtonColor = false
                        Scope:New("UICorner", blBtn).CornerRadius = UDim.new(0, 6)
                        local blStroke = Scope:New("UIStroke", blBtn)
                        blStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                        blStroke.Color = CurrentAccent
                        blStroke.Thickness = 0.8
                        blStroke.Transparency = 0.85
                        RegisterThemeStroke(blStroke)

                        local blLbl = Scope:New("TextLabel", blBtn)
                        blLbl.Size = UDim2.new(1, 0, 1, 0)
                        blLbl.BackgroundTransparency = 1
                        blLbl.Font = Enum.Font.GothamBold
                        blLbl.TextSize = 8
                        blLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
                        blLbl.Text = isBl and "Blacklisted" or "Blacklist"
                        RegisterTranslatable(blLbl, blLbl.Text)

                        ConnectButton(blBtn, function()
                            _G.DarlingBlacklistedPlayers = _G.DarlingBlacklistedPlayers or {}
                            local nextState = not _G.DarlingBlacklistedPlayers[p.UserId]
                            _G.DarlingBlacklistedPlayers[p.UserId] = nextState
                            _G.DarlingBlacklistedPlayers[p.Name] = nextState
                            blBtn.BackgroundColor3 = nextState and Color3.fromRGB(231, 76, 60) or Color3.fromRGB(255, 255, 255)
                            blBtn.BackgroundTransparency = nextState and 0.25 or 0.92
                            blLbl.Text = nextState and "Blacklisted" or "Blacklist"
                            RegisterTranslatable(blLbl, blLbl.Text)
                            Notify("Blacklist", (nextState and "Added " or "Removed ") .. pName)
                        end)

                        local specBtn = Scope:New("TextButton", btnBox)
                        specBtn.Size = UDim2.new(0, 58, 0, 24)
                        specBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                        specBtn.BackgroundTransparency = 0.92
                        specBtn.Text = ""
                        specBtn.AutoButtonColor = false
                        Scope:New("UICorner", specBtn).CornerRadius = UDim.new(0, 6)
                        local spStroke = Scope:New("UIStroke", specBtn)
                        spStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                        spStroke.Color = CurrentAccent
                        spStroke.Thickness = 0.8
                        spStroke.Transparency = 0.85
                        RegisterThemeStroke(spStroke)

                        local spLbl = Scope:New("TextLabel", specBtn)
                        spLbl.Size = UDim2.new(1, 0, 1, 0)
                        spLbl.BackgroundTransparency = 1
                        spLbl.Font = Enum.Font.GothamBold
                        spLbl.TextSize = 8
                        spLbl.TextColor3 = CurrentAccent
                        spLbl.Text = "Spectate"
                        RegisterTranslatable(spLbl, "Spectate")

                        ConnectButton(specBtn, function()
                            if currentSpectating == p then
                                StopSpectate()
                            else
                                local char = p.Character
                                local hum = char and char:FindFirstChildOfClass("Humanoid")
                                if hum then
                                    currentSpectating = p
                                    Workspace.CurrentCamera.CameraSubject = hum
                                    StopSpecBtn.Visible = true
                                    Notify("Spectate", "Observing " .. pName)
                                else
                                    Notify("Spectate", "Player character not available.")
                                end
                            end
                        end)
                    end
                end
            end
            UpdateCardGeometry(pCard)
            UpdatePageCanvas(PlayersPage)
        end

        AddInput(pCard, "Search Player...", "Search player...", "", function(val)
            filterText = tostring(val or "")
            RenderPlayers()
        end)
        AddButton(pCard, "Refresh Player List", RenderPlayers)

        Scope:Connect(Players.PlayerAdded,function() task.wait(0.5); RenderPlayers() end)
        Scope:Connect(Players.PlayerRemoving,function(rem)
            if currentSpectating == rem then StopSpectate() end
            task.wait(0.2)
            RenderPlayers()
        end)

        _G.Monody_RefreshPlayers = RenderPlayers
        task.defer(RenderPlayers)
    
end
