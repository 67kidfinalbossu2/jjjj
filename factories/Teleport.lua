return function()
local TeleportPage = RegisterTab("Teleport", "Teleport", "map-pin")
        
        local IslandsData = {
            ["Sea 1"] = {
                ["WindMill"] = CFrame.new(979.79, 16.51, 1429.04),
                ["Marine"] = CFrame.new(-2566.42, 6.85, 2045.25),
                ["Middle Town"] = CFrame.new(-690.33, 15.09, 1582.23),
                ["Jungle"] = CFrame.new(-1612.79, 36.85, 149.12),
                ["Pirate Village"] = CFrame.new(-1181.30, 4.75, 3803.54),
                ["Desert"] = CFrame.new(894.48, 6.43, 4392.43),
                ["Snow Island"] = CFrame.new(1347.80, 104.66, -1319.73),
                ["MarineFord"] = CFrame.new(-4914.82, 50.96, 4281.02),
                ["Colosseum"] = CFrame.new(-1427.62, 7.28, -2792.77),
                ["Sky 1"] = CFrame.new(-4922.39, 717.70, -2622.35),
                ["Sky 2"] = CFrame.new(-4607.82, 872.54, -1667.55),
                ["Sky 3"] = CFrame.new(-7894.61, 5547.14, -380.29),
                ["Prison"] = CFrame.new(4875.33, 5.65, 734.85),
                ["Magma Village"] = CFrame.new(-5234.07, 8.59, 8467.06),
                ["Underwater"] = CFrame.new(61163.85, 11.67, 1819.78),
                ["Fountain City"] = CFrame.new(5127.12, 59.50, 4105.44),
                ["Shank Room"] = CFrame.new(-1442.16, 29.87, -28.35),
                ["Mob Island"] = CFrame.new(-2850.20, 7.39, 5354.99)
            },
            ["Sea 2"] = {
                ["The Cafe"] = CFrame.new(-380.47, 77.22, 255.82),
                ["First Spot"] = CFrame.new(-11.31, 29.27, 2771.52),
                ["Dark Area"] = CFrame.new(3780.03, 22.65, -3498.58),
                ["Flamingo Mansion"] = CFrame.new(-435.39, 332.21, 597.57),
                ["Flamingo Room"] = CFrame.new(2284.91, 15.15, 905.48),
                ["Green Zone"] = CFrame.new(-2448.53, 73.01, -3210.63),
                ["Factory"] = CFrame.new(424.12, 211.16, -429.45),
                ["Colosseum"] = CFrame.new(-1503.62, 219.79, 1369.31),
                ["Zombie Island"] = CFrame.new(-5622.03, 492.19, -781.78),
                ["Two Snow Mountain"] = CFrame.new(753.14, 408.23, -5274.61),
                ["Punk Hazard"] = CFrame.new(-6127.65, 15.95, -5040.28),
                ["Cursed Ship"] = CFrame.new(923.21, 125.05, 32852.83),
                ["Ice Castle"] = CFrame.new(6148.41, 294.38, -6741.11),
                ["Forgotten Island"] = CFrame.new(-3032.76, 237.78, -10175.69),
                ["Ussop Island"] = CFrame.new(4816.86, 8.45, 2863.81),
                ["Mini Sky"] = CFrame.new(-260.65, 49.32, -895.90)
            },
            ["Sea 3"] = {
                ["Mansion"] = CFrame.new(-12463.87, 374.91, -7523.77),
                ["Port Town"] = CFrame.new(-290.07, 6.72, 5343.55),
                ["Great Tree"] = CFrame.new(2281.54, 15.15, 905.48),
                ["Castle On The Sea"] = CFrame.new(-5085.23, 314.51, -3156.20),
                ["MiniSky"] = CFrame.new(-260.65, 49.32, -895.90),
                ["Hydra Island"] = CFrame.new(5749.34, 610.42, -267.78),
                ["Floating Turtle"] = CFrame.new(-13274.52, 531.82, -7579.22),
                ["Haunted Castle"] = CFrame.new(-9516.99, 142.13, 5534.54),
                ["Ice Cream"] = CFrame.new(-902.58, 65.81, -10965.78),
                ["Peanut"] = CFrame.new(-2010.46, 38.00, -10255.74),
                ["Cake"] = CFrame.new(-1914.85, 38.14, -12849.95),
                ["Cocoa"] = CFrame.new(169.11, 24.96, -12073.41),
                ["Candy"] = CFrame.new(-1149.28, 13.56, -14445.67),
                ["Tiki Outpost"] = CFrame.new(-16234.36, 9.38, 437.07),
                ["Dragon Dojo"] = CFrame.new(5832.83, 1277.24, 77.24)
            }
        }

        local detectedSea = "Sea 1"
        local pId = game.PlaceId
        if pId == 4442272183 then detectedSea = "Sea 2"
        elseif pId == 7449423635 then detectedSea = "Sea 3" end

        local currentSea = detectedSea
        local currentIsland = "WindMill"
        local tweenSpeed = 350
        local travelAltitude = 250
        local noclipEnabled = true

        local activeTween = nil
        local noclipConn = nil
        local isTweening = false

        local function StopTween()
            isTweening = false
            if activeTween then
                pcall(function() activeTween:Cancel() end)
                activeTween = nil
            end
            if noclipConn then
                pcall(function() noclipConn:Disconnect() end)
                noclipConn = nil
            end
            pcall(function()
                local root = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
                if root then
                    for _, v in ipairs(root:GetChildren()) do
                        if v:IsA("BodyVelocity") or v:IsA("BodyGyro") or v.Name == "Monody_TweenBV" then v:Destroy() end
                    end
                end
            end)
            Notify("Teleport", "Teleport cancelled.")
        end

        local function StartTween(targetCF)
            StopTween()
            local char = lp.Character
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not root or not targetCF then return end

            isTweening = true

            -- Safe Sky Altitude to clear all terrain, mountains, barriers
            local safeY = math.max(root.Position.Y, math.max(targetCF.Position.Y + 220, 500))

            -- Anti-gravity & Anti-fling BodyVelocity during flight
            local bv = Scope:New("BodyVelocity")
            bv.Name = "Monody_TweenBV"
            bv.Velocity = Vector3.new(0, 0, 0)
            bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
            bv.Parent = root

            -- Continuous Multi-Part Noclip on Stepped
            noclipConn = Scope:Connect(RunService.Stepped,function()
                if not isTweening or not lp.Character then return end
                for _, part in ipairs(lp.Character:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.CanCollide = false
                    end
                end
            end)

            task.spawn(function()
                -- Phase 1: Vertical ascent to clear obstacles
                local ascendCF = CFrame.new(root.Position.X, safeY, root.Position.Z)
                local dist1 = math.abs(safeY - root.Position.Y)
                local dur1 = math.clamp(dist1 / math.max(tweenSpeed, 80), 0.3, 3)
                activeTween = TweenService:Create(root, TweenInfo.new(dur1, Enum.EasingStyle.Linear), { CFrame = ascendCF })
                activeTween:Play()
                activeTween.Completed:Wait()

                if not isTweening then return end

                -- Phase 2: High altitude cruise across ocean
                local cruiseCF = CFrame.new(targetCF.Position.X, safeY, targetCF.Position.Z)
                local dist2 = (Vector3.new(ascendCF.Position.X, 0, ascendCF.Position.Z) - Vector3.new(cruiseCF.Position.X, 0, cruiseCF.Position.Z)).Magnitude
                local dur2 = math.max(dist2 / math.max(tweenSpeed, 80), 0.5)
                activeTween = TweenService:Create(root, TweenInfo.new(dur2, Enum.EasingStyle.Linear), { CFrame = cruiseCF })
                activeTween:Play()
                activeTween.Completed:Wait()

                if not isTweening then return end

                -- Phase 3: Smooth descent to island destination
                local dur3 = math.clamp(math.abs(safeY - targetCF.Position.Y) / math.max(tweenSpeed, 80), 0.4, 3)
                local landTween = TweenService:Create(root, TweenInfo.new(dur3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = targetCF })
                activeTween = landTween
                landTween:Play()
                landTween.Completed:Wait()

                StopTween()
                Notify("Teleport", "Arrived at " .. currentIsland)
            end)
        end

        local tpCard = CreateCard(TeleportPage, "Island Teleport")

        local islandChoice = nil
        local function GetIslandsForSea(sea)
            local list = {}
            for name in pairs(IslandsData[sea] or IslandsData["Sea 1"]) do
                table.insert(list, name)
            end
            table.sort(list)
            if #list == 0 then table.insert(list, "None") end
            return list
        end

        local function UpdateIslands(sea)
            currentSea = sea
            local newList = GetIslandsForSea(sea)
            currentIsland = newList[1] or "None"
            if islandChoice and islandChoice.SetValues then
                islandChoice.SetValues(newList, 1)
            end
        end

        AddChoice(tpCard, "Select Sea", {"Sea 1", "Sea 2", "Sea 3"}, detectedSea == "Sea 2" and 2 or (detectedSea == "Sea 3" and 3 or 1), function(v)
            UpdateIslands(v)
        end)

        local initialIslands = GetIslandsForSea(currentSea)
        currentIsland = initialIslands[1] or "WindMill"
        islandChoice = AddChoice(tpCard, "Target Island", initialIslands, 1, function(v)
            currentIsland = v
        end)
        AddSlider(tpCard, "Tween Speed", 150, 800, 350, 25, function(v)
            tweenSpeed = v
        end)
        AddSlider(tpCard, "Travel Altitude", 50, 500, 250, 25, function(v)
            travelAltitude = v
        end)
        AddToggle(tpCard, "Noclip during Tween", "Prevents getting stuck in terrain or barriers", false, function(v)
            noclipEnabled = v
        end)
        AddButton(tpCard, "Start Teleport", function()
            local seaData = IslandsData[currentSea] or IslandsData["Sea 1"]
            local cf = seaData[currentIsland]
            if cf then
                Notify("Teleport", "Teleporting to " .. currentIsland)
                StartTween(cf)
            else
                Notify("Teleport", "Island location not found.")
            end
        end)
        AddButton(tpCard, "Stop Teleport", StopTween)
    
end
