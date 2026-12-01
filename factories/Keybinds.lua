return function()
local KeybindsPage = RegisterTab("Keybinds", "Keybinds", "keyboard")
    Pages["Keybinds"] = KeybindsPage
    local function Translate(text)
            if not text then return "" end
            if CurrentLanguage == "English" then return text end
            local langDict = TRANSLATIONS_DICT[CurrentLanguage]
            return (langDict and langDict[text]) or text
        end

        local kbMod = RequireModule("modules/ui/keybinds_system.lua")
        if kbMod and kbMod.Init then
            pcall(kbMod.Init)
        end

        local cfgCard = CreateCard(KeybindsPage, "General")

        AddToggle(cfgCard, "Lock Widgets & Toggles", "Lock floating widgets and controls from moving", false, function(v)
            _G.DarlingX.LockWidgets = v
            Notify("Widgets", Translate("Widget lock:") .. " " .. (v and Translate("Enabled") or Translate("Disabled")))
            pcall(SaveConfigProfile)
        end)

        local activeCard = CreateCard(KeybindsPage, "Active Keybinds")

        local function refreshKeybindsList()
            for _, child in ipairs(activeCard:GetChildren()) do
                if child.Name:sub(1, 4) == "KB__" or child.Name == "EmptyNotice" then
                    child:Destroy()
                end
            end

            local list = kbMod and kbMod.List or {}
            if #list == 0 then
                local emptyLbl = Scope:New("TextLabel", activeCard)
                emptyLbl.Name = "EmptyNotice"
                emptyLbl.Size = UDim2.new(1, 0, 0, 32)
                emptyLbl.BackgroundTransparency = 1
                emptyLbl.Text = "No keybinds configured. Click '+' to add one."
                emptyLbl.TextColor3 = Color3.fromRGB(150, 145, 170)
                emptyLbl.Font = Enum.Font.Gotham
                emptyLbl.TextSize = 9.5
                emptyLbl.TextXAlignment = Enum.TextXAlignment.Left
                RegisterTranslatable(emptyLbl, "No keybinds configured. Click '+' to add one.")
            else
                for idx, item in ipairs(list) do
                    local row = Scope:New("Frame", activeCard)
                    row.Name = "KB__" .. tostring(idx)
                    row.Size = UDim2.new(1, 0, 0, 32)
                    row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    row.BackgroundTransparency = 0.94
                    Scope:New("UICorner", row).CornerRadius = UDim.new(0, 8)
                    local rStroke = Scope:New("UIStroke", row)
                    rStroke.Color = Color3.fromRGB(255, 255, 255)
                    rStroke.Thickness = 0.8
                    rStroke.Transparency = 0.9

                    local nameLbl = Scope:New("TextLabel", row)
                    nameLbl.Size = UDim2.new(1, -160, 1, 0)
                    nameLbl.Position = UDim2.new(0, 8, 0, 0)
                    nameLbl.BackgroundTransparency = 1
                    nameLbl.Text = item.target
                    nameLbl.TextColor3 = Color3.fromRGB(240, 240, 245)
                    nameLbl.Font = Enum.Font.GothamBold
                    nameLbl.TextSize = 9.5
                    nameLbl.TextXAlignment = Enum.TextXAlignment.Left

                    -- Key Button (press to rebind)
                    local keyBtn = Scope:New("TextButton", row)
                    keyBtn.Size = UDim2.new(0, 48, 0, 22)
                    keyBtn.Position = UDim2.new(1, -148, 0.5, -11)
                    keyBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
                    keyBtn.BackgroundTransparency = 0.2
                    keyBtn.Text = item.key
                    keyBtn.TextColor3 = CurrentAccent
                    keyBtn.Font = Enum.Font.Code
                    keyBtn.TextSize = 10
                    Scope:New("UICorner", keyBtn).CornerRadius = UDim.new(0, 6)

                    local isListeningKey = false
                    Scope:Connect(keyBtn.MouseButton1Click,function()
                        if isListeningKey then return end
                        isListeningKey = true
                        keyBtn.Text = "..."
                        keyBtn.TextColor3 = Color3.fromRGB(255, 200, 50)
                        local conn
                        conn = Scope:Connect(UserInputService.InputBegan,function(input, gp)
                            if input.UserInputType == Enum.UserInputType.Keyboard then
                                conn:Disconnect()
                                isListeningKey = false
                                local newKey = input.KeyCode.Name
                                kbMod.SetKey(idx, newKey)
                                keyBtn.Text = newKey
                                keyBtn.TextColor3 = CurrentAccent
                                Notify("Keybinds", item.target .. " " .. Translate("bound to") .. " " .. newKey)
                            end
                        end)
                    end)

                    -- Mode Button (Toggle / Hold)
                    local modeBtn = Scope:New("TextButton", row)
                    modeBtn.Size = UDim2.new(0, 56, 0, 22)
                    modeBtn.Position = UDim2.new(1, -94, 0.5, -11)
                    modeBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
                    modeBtn.BackgroundTransparency = 0.2
                    modeBtn.Text = item.mode or "Toggle"
                    modeBtn.TextColor3 = Color3.fromRGB(200, 200, 220)
                    modeBtn.Font = Enum.Font.Gotham
                    modeBtn.TextSize = 9
                    Scope:New("UICorner", modeBtn).CornerRadius = UDim.new(0, 6)

                    Scope:Connect(modeBtn.MouseButton1Click,function()
                        local nextMode = (item.mode == "Toggle") and "Hold" or "Toggle"
                        kbMod.SetMode(idx, nextMode)
                        modeBtn.Text = nextMode
                        Notify("Keybinds", Translate("Mode changed to") .. " " .. nextMode)
                    end)

                    -- Delete Button [ X ]
                    local delBtn = Scope:New("TextButton", row)
                    delBtn.Size = UDim2.new(0, 24, 0, 22)
                    delBtn.Position = UDim2.new(1, -32, 0.5, -11)
                    delBtn.BackgroundColor3 = Color3.fromRGB(60, 25, 25)
                    delBtn.BackgroundTransparency = 0.2
                    delBtn.Text = "X"
                    delBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
                    delBtn.Font = Enum.Font.GothamBold
                    delBtn.TextSize = 10
                    Scope:New("UICorner", delBtn).CornerRadius = UDim.new(0, 6)

                    Scope:Connect(delBtn.MouseButton1Click,function()
                        kbMod.RemoveKeybind(idx)
                        refreshKeybindsList()
                    end)
                end
            end
            UpdateCardGeometry(activeCard)
            UpdatePageCanvas(KeybindsPage)
        end

        if kbMod then
            kbMod.OnChanged = refreshKeybindsList
        end

        AddButton(cfgCard, "+ Add Keybind", function()
            local bindables = kbMod and kbMod.GetAllBindablesList() or {}
            if #bindables == 0 then
                Notify("Keybinds", Translate("No buttons or toggles available to bind."))
                return
            end

            local addCard = KeybindsPage:FindFirstChild("Card_AddKeybindSelector")
            if addCard then
                addCard:Destroy()
                UpdatePageCanvas(KeybindsPage)
                return
            end

            addCard = CreateCard(KeybindsPage, "Select a feature to bind")
            addCard.Name = "Card_AddKeybindSelector"
            addCard.LayoutOrder = 2

            local desc = Scope:New("TextLabel", addCard)
            desc.Size = UDim2.new(1, 0, 0, 24)
            desc.BackgroundTransparency = 1
            desc.Text = "Click a feature then press any key:"
            desc.TextColor3 = Color3.fromRGB(180, 175, 200)
            desc.Font = Enum.Font.Gotham
            desc.TextSize = 9.5
            desc.TextXAlignment = Enum.TextXAlignment.Left
            RegisterTranslatable(desc, "Click a feature then press any key:")

            local scroll = Scope:New("ScrollingFrame", addCard)
            scroll.Size = UDim2.new(1, 0, 0, 180)
            scroll.BackgroundTransparency = 0.95
            scroll.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
            scroll.BorderSizePixel = 0
            scroll.ScrollBarThickness = 3
            Scope:New("UICorner", scroll).CornerRadius = UDim.new(0, 6)

            local sList = Scope:New("UIListLayout", scroll)
            sList.Padding = UDim.new(0, 4)
            sList.SortOrder = Enum.SortOrder.LayoutOrder

            local sPad = Scope:New("UIPadding", scroll)
            sPad.PaddingTop = UDim.new(0, 4)
            sPad.PaddingBottom = UDim.new(0, 4)
            sPad.PaddingLeft = UDim.new(0, 4)
            sPad.PaddingRight = UDim.new(0, 4)

            for _, bName in ipairs(bindables) do
                local bRow = Scope:New("TextButton", scroll)
                bRow.Size = UDim2.new(1, 0, 0, 24)
                bRow.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
                bRow.BackgroundTransparency = 0.3
                bRow.Text = "  " .. bName
                bRow.TextColor3 = Color3.fromRGB(220, 220, 230)
                bRow.Font = Enum.Font.Gotham
                bRow.TextSize = 9
                bRow.TextXAlignment = Enum.TextXAlignment.Left
                Scope:New("UICorner", bRow).CornerRadius = UDim.new(0, 4)

                Scope:Connect(bRow.MouseButton1Click,function()
                    bRow.Text = "  [ " .. Translate("PRESS ANY KEY...") .. " ]"
                    bRow.TextColor3 = Color3.fromRGB(255, 200, 50)
                    local pickConn
                    pickConn = Scope:Connect(UserInputService.InputBegan,function(input, gp)
                        if input.UserInputType == Enum.UserInputType.Keyboard then
                            pickConn:Disconnect()
                            local keyName = input.KeyCode.Name
                            kbMod.AddKeybind(bName, keyName, "Toggle")
                            Notify("Keybinds", bName .. " " .. Translate("bound to") .. " [ " .. keyName .. " ]")
                            if addCard and addCard.Parent then addCard:Destroy() end
                            refreshKeybindsList()
                        end
                    end)
                end)
            end

            scroll.CanvasSize = UDim2.new(0, 0, 0, #bindables * 28 + 10)
            UpdateCardGeometry(addCard)
            UpdatePageCanvas(KeybindsPage)
        end)

        AddButton(cfgCard, "Clear All Keybinds", function()
            if kbMod then
                kbMod.ClearAll()
                Notify("Keybinds", Translate("All keybinds were cleared."))
                refreshKeybindsList()
            end
        end)

        refreshKeybindsList()
    
end
