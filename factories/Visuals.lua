return function()
local VisualsPage = RegisterTab("Visuals", "Visuals", "sparkles")
        Pages["Visuals"] = VisualsPage
        Pages["Animations"] = VisualsPage

        -- Card 1: Darling Hub Cinematics
        local aCard = CreateCard(VisualsPage, "Darling Hub Cinematics")

        local CINEMATIC_NAMES = {
            "Worldbreaker", "The Hollow Lantern", "The Aureate Sanctuary", "Transcendence Dragon", "King's Throne", "Admin Cinematic", "Comeback"
        }
        local CINEMATIC_MODULES = {
            ["Worldbreaker"] = "modules/special/worldbreaker.lua",
            ["The Hollow Lantern"] = "modules/special/halloween_cinematic.lua",
            ["The Aureate Sanctuary"] = "modules/special/sanctuary_cinematic.lua",
            ["Transcendence Dragon"] = "modules/special/transcendence_dragon.lua",
            ["King's Throne"] = "modules/special/kings_throne.lua",
            ["Admin Cinematic"] = "modules/special/admin_cinematic.lua",
            ["Comeback"] = "modules/special/comeback_cinematic.lua",
        }

        local selectedCinematic = "Worldbreaker"
        local activeCinematicMod = nil

        local function StopAllAnimations()
            if activeCinematicMod then
                pcall(function()
                    if activeCinematicMod.stop then
                        activeCinematicMod.stop()
                    elseif activeCinematicMod.dismiss then
                        activeCinematicMod.dismiss()
                    elseif activeCinematicMod.dismount then
                        activeCinematicMod.dismount()
                    end
                end)
                activeCinematicMod = nil
            end
            pcall(function()
                local d = RequireModule("modules/special/transcendence_dragon.lua")
                if d and d.dismiss then d.dismiss() end
            end)
            pcall(function()
                local t = RequireModule("modules/special/kings_throne.lua")
                if t and t.dismiss then t.dismiss() end
            end)
            pcall(function()
                local hl = RequireModule("modules/special/halloween_cinematic.lua")
                if hl and hl.stop then hl.stop() end
            end)
            pcall(function()
                local wb = RequireModule("modules/special/worldbreaker.lua")
                if wb and wb.stop then wb.stop() end
            end)
            pcall(function()
                local cb = RequireModule("modules/special/comeback_cinematic.lua")
                if cb and cb.stop then cb.stop() end
            end)
            pcall(function()
                local char = lp.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum then Workspace.CurrentCamera.CameraSubject = hum end
            end)
            Notify("Visuals", "Cinematic cutscene stopped.")
        end

        local function PlayCinematic(name)
            StopAllAnimations()
            local relPath = CINEMATIC_MODULES[name]
            if not relPath then return end

            Notify("Cinematic", "Loading " .. name .. " engine...")
            local cinematic = RequireModule(relPath)
            if not cinematic then
                Notify("Cinematic", "Failed to load " .. name .. " module.")
                return
            end

            activeCinematicMod = cinematic
            Notify("Cinematic", "Now playing: " .. name)

            task.spawn(function()
                pcall(function()
                    if name == "King's Throne" then
                        if cinematic.play then
                            cinematic.play(StopAllAnimations)
                        elseif cinematic.mount then
                            cinematic.mount()
                        end
                    elseif name == "Admin Cinematic" then
                        if cinematic.play then
                            cinematic.play(nil, StopAllAnimations)
                        end
                    elseif name == "Worldbreaker" then
                        if cinematic.play then
                            cinematic.play(StopAllAnimations)
                        end
                    elseif name == "The Hollow Lantern" then
                        if cinematic.play then
                            cinematic.play(StopAllAnimations)
                        end
                    elseif name == "The Aureate Sanctuary" then
                        if cinematic.play then
                            cinematic.play(StopAllAnimations)
                        end
                    elseif name == "Transcendence Dragon" then
                        if cinematic.play then
                            cinematic.play()
                        end
                    elseif name == "Comeback" then
                        if cinematic.play then
                            cinematic.play(nil, StopAllAnimations)
                        end
                    end
                end)
            end)
        end

        AddChoice(aCard, "Select Cinematic", CINEMATIC_NAMES, 1, function(v)
            selectedCinematic = v
        end)

        AddButton(aCard, "Play Cinematic", function()
            PlayCinematic(selectedCinematic)
        end)

        AddButton(aCard, "Skip Cinematic", StopAllAnimations)

        local hideDragonLoop = nil
        AddToggle(aCard, "Hide Dragon", "Hides or displays dragon model and visual aura", false, function(state)
            local mod = RequireModule("modules/special/transcendence_dragon.lua")
            if mod and mod.setHidden then mod.setHidden(state) end

            if hideDragonLoop then
                pcall(function() hideDragonLoop:Disconnect() end)
                hideDragonLoop = nil
            end

            local function applyCharDragonHidden(hide)
                pcall(function()
                    local char = localPlayer.Character
                    if not char then return end
                    for _, child in ipairs(char:GetChildren()) do
                        local cName = child.Name:lower()
                        if cName:find("dragon") or cName:find("wing") or cName:find("tail") or cName:find("hybrid") then
                            if child:IsA("BasePart") then
                                child.LocalTransparencyModifier = hide and 1 or 0
                            elseif child:IsA("Model") or child:IsA("Folder") then
                                for _, part in ipairs(child:GetDescendants()) do
                                    if part:IsA("BasePart") then
                                        part.LocalTransparencyModifier = hide and 1 or 0
                                    elseif part:IsA("ParticleEmitter") or part:IsA("Light") or part:IsA("Beam") or part:IsA("Trail") then
                                        part.Enabled = not hide
                                    elseif part:IsA("Decal") or part:IsA("Texture") then
                                        part.Transparency = hide and 1 or 0
                                    end
                                end
                            end
                        end
                    end
                end)
            end

            applyCharDragonHidden(state)

            if state then
                hideDragonLoop = Scope:Connect(RunService.RenderStepped,function()
                    applyCharDragonHidden(true)
                end)
            end
        end)

        AddToggle(aCard, "Hide Throne", "Hides or displays the king's throne model", false, function(state)
            local mod = RequireModule("modules/special/kings_throne.lua")
            if mod and mod.setHidden then
                mod.setHidden(state)
            elseif mod and state and mod.dismiss then
                mod.dismiss()
            end
        end)

        -- Card 2: Buddha Rainbow Circle
        local buddhaCard = CreateCard(VisualsPage, "Buddha Rainbow Circle")

        AddToggle(buddhaCard, "Buddha Rainbow Circle", "Recolors your Buddha circle with animated rainbow gradient (Client-only)", false, function(state)
            local br = M.getBuddhaRainbow()
            if br then br.toggle(state) end
            Notify("Visuals", "Buddha Rainbow Circle: " .. (state and "Enabled" or "Disabled"))
            pcall(SaveConfigProfile)
        end)

        AddToggle(buddhaCard, "Only My Buddha Circle", "Only affects your own character instead of all nearby Buddha users", true, function(state)
            local br = M.getBuddhaRainbow()
            if br then br.OnlyMyCircle = state end
        end)

        -- Card 3: Delete Ghost Ship (Sea 2)
        local ghostShipCard = CreateCard(VisualsPage, "Delete Ghost Ship (Sea 2)")

        AddToggle(ghostShipCard, "Delete Ghost Ship", "Removes interior walls and objects from Cursed Ship in Sea 2", false, function(state)
            local gs = RequireModule("modules/misc/ghost_ship.lua")
            if gs and gs.SetEnabled then
                gs.SetEnabled(state)
            end
            Notify("Ghost Ship", state and "Ghost Ship structures deleted." or "Ghost Ship deletion stopped.")
            pcall(SaveConfigProfile)
        end)
    
end
