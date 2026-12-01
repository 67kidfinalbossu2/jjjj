return function()
local FFlagsPage = RegisterTab("FFlags", "FFlags", "sliders-horizontal")
Pages["FFlags"] = FFlagsPage
FFlagsPage.ScrollingEnabled = true
    FFlagsPage.Active = true
    FFlagsPage.Selectable = true
    FFlagsPage.ScrollBarThickness = 3
    FFlagsPage.CanvasSize = UDim2.new(0, 0, 0, 950)

    local function getSetFFlag()
        return (type(setfflag) == "function" and setfflag)
            or (type(getgenv) == "function" and type(getgenv().setfflag) == "function" and getgenv().setfflag)
            or (type(_G) == "table" and type(_G.setfflag) == "function" and _G.setfflag)
    end

    local function applyFlagsFromJson(jsonText)
        local sff = getSetFFlag()
        local okDecode, flags = pcall(function() return HttpService:JSONDecode(jsonText) end)
        if not okDecode or type(flags) ~= "table" then
            Notify("FFlags", "Invalid JSON syntax. Please check formatting.", 4)
            return
        end
        local count, failed = 0, 0
        if sff then
            task.spawn(function()
                for name, val in pairs(flags) do
                    local strVal = type(val) == "boolean" and (val and "true" or "false") or tostring(val)
                    local ok = pcall(sff, tostring(name), strVal)
                    if ok then count = count + 1 else failed = failed + 1 end
                    task.wait(0.02)
                end
                Notify("FFlags", string.format("FFlags: %d applied, %d failed.", count, failed), 3.5)
            end)
        else
            pcall(function()
                settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
                local ugs = UserSettings():GetService("UserGameSettings")
                if ugs then ugs.SavedQualityLevel = Enum.SavedQualitySetting.QualityLevel1 end
            end)
            Notify("FFlags", "Executor lacks setfflag. Applied client graphics reduction.", 3.5)
        end
    end

    -- Card 1: Master Button (Activar FFlags)
    local masterCard = CreateCard(FFlagsPage, "Optimizacion FFlags")
    masterCard.LayoutOrder = 1

    local POTATO_JSON = [[{
  "TextureQualityOverrideEnabled": "True",
  "TextureQualityOverride": "0",
  "DebugTextureManagerSkipMips": "3",
  "DebugFRMQualityLevelOverride": "1",
  "DebugForceMSAASamples": "0",
  "FastGPULightCulling3": "True",
  "IncludePowerSaverMode": "True",
  "TerrainMaterialTable2022": "",
  "RenderUseTextureManager224": "False"
}]]

    local descLabel = Scope:New("TextLabel", masterCard)
    descLabel.Size = UDim2.new(1, 0, 0, 32)
    descLabel.BackgroundTransparency = 1
    descLabel.Text = "Activa todas las optimizaciones al maximo: 120 FPS, texturas SmoothPlastic, sin sombras y sin niebla."
    descLabel.TextColor3 = Color3.fromRGB(180, 175, 200)
    descLabel.Font = Enum.Font.Gotham
    descLabel.TextSize = 10
    descLabel.TextWrapped = true
    descLabel.TextXAlignment = Enum.TextXAlignment.Left
    RegisterTranslatable(descLabel, "Activa todas las optimizaciones al maximo: 120 FPS, texturas SmoothPlastic, sin sombras y sin niebla.")

    AddButton(masterCard, "Activar FFlags", function()
        applyFlagsFromJson(POTATO_JSON)
        task.spawn(function()
            pcall(function()
                local terrain = Workspace:FindFirstChildOfClass("Terrain")
                if terrain then
                    terrain.WaterWaveSize = 0
                    terrain.WaterWaveSpeed = 0
                    terrain.WaterReflectance = 0
                    terrain.WaterTransparency = 0
                end

                local lighting = game:GetService("Lighting")
                lighting.GlobalShadows = false
                lighting.FogEnd = 9e9
                pcall(function() settings().Rendering.QualityLevel = 1 end)

                for _, descendant in ipairs(lighting:GetDescendants()) do
                    if descendant:IsA("BlurEffect") or descendant:IsA("SunRaysEffect") or descendant:IsA("ColorCorrectionEffect") or descendant:IsA("BloomEffect") or descendant:IsA("DepthOfFieldEffect") or descendant:IsA("PostProcessEffect") then
                        if not descendant.Name:find("WinterSoul",1,true) then descendant.Enabled = false end
                    end
                end

                local descendants = Workspace:GetDescendants()
                local batchCount = 0
                for i = 1, #descendants do
                    local descendant = descendants[i]
                    if descendant then
                        if descendant:IsA("Part") or descendant:IsA("UnionOperation") or descendant:IsA("MeshPart") or descendant:IsA("CornerWedgePart") or descendant:IsA("TrussPart") then
                            descendant.Material = Enum.Material.Plastic
                            descendant.Reflectance = 0
                            descendant.CastShadow = false
                        elseif descendant:IsA("Decal") or descendant:IsA("Texture") then
                            descendant.Transparency = 1
                        elseif descendant:IsA("ParticleEmitter") then
                            descendant.Lifetime = NumberRange.new(0);descendant.Enabled = false
                        elseif descendant:IsA("Trail") then
                            descendant.Lifetime = 0;descendant.Enabled = false
                        elseif descendant:IsA("Explosion") then
                            descendant.BlastPressure = 1
                            descendant.BlastRadius = 1
                        elseif descendant:IsA("ForceField") or descendant:IsA("Sparkles") or descendant:IsA("Smoke") or descendant:IsA("Fire") then
                            pcall(function() descendant:Destroy() end)
                        end
                    end
                    batchCount = batchCount + 1
                    if batchCount >= 150 then
                        batchCount = 0
                        task.wait()
                    end
                end

                -- Quantum Onyx Native Blox Fruits Fast Mode trigger
                pcall(function()
                    local pGui = lp and (lp:FindFirstChildOfClass("PlayerGui") or lp:FindFirstChild("PlayerGui"))
                    local fastBtn = pGui and pGui:FindFirstChild("Main") and pGui.Main:FindFirstChild("SettingsMenu") and pGui.Main.SettingsMenu:FindFirstChild("Content") and pGui.Main.SettingsMenu.Content:FindFirstChild("ScrollingFrame") and pGui.Main.SettingsMenu.Content.ScrollingFrame:FindFirstChild("FastMode")
                    if fastBtn and fastBtn:FindFirstChild("FirstButton") and firesignal then
                        firesignal(fastBtn.FirstButton.MouseButton1Click)
                    end
                end)

                pcall(function() collectgarbage("collect") end)
            end)
            pcall(SetFFlags1, true)
            pcall(SetNoAnimations, true)
            Notify("FFlags", "Optimizacion progresiva activada con exito!", 3)
        end)
    end)

    -- Card 2: Editor de FFlags Personalizadas
    local editorCard = CreateCard(FFlagsPage, "Editor de FFlags Personalizadas")
    editorCard.LayoutOrder = 2
    local customJsonInput = ""
    local jsonInputObj = AddInput(editorCard, "Pegar FFlags JSON", "{\"TextureQualityOverrideEnabled\":\"True\"}", "{\"TextureQualityOverrideEnabled\":\"True\"}", function(v)
        customJsonInput = tostring(v or "")
    end)

    AddButton(editorCard, "Aplicar FFlags", function()
        local txt = (jsonInputObj and jsonInputObj.GetText and jsonInputObj.GetText()) or customJsonInput
        if txt and #txt > 5 then
            applyFlagsFromJson(txt)
        else
            Notify("FFlags", "Pega un JSON valido de FFlags primero.", 2.5)
        end
    end)

    -- Card 3: Sky Changer
    local skyCard = CreateCard(FFlagsPage, "Sky Changer")
    skyCard.LayoutOrder = 3

    local skyMod = RequireModule("modules/visuals/sky_changer.lua")
    local skyPresetNames = (skyMod and skyMod.PresetNames) or {
        "Realistic", "Cloudy", "FPS Boost", "Mountains", "Midnight", "Galaxy",
        "Purple Night", "Blue Space", "Flaming Sunset", "Winter", "Beach", "Red Night", "Nebula"
    }
    local currentSkyPreset = "Galaxy"

    AddToggle(skyCard, "Custom Sky", "Replaces the sky with custom skybox", false, function(state)
        if skyMod and skyMod.SetEnabled then
            skyMod.SetEnabled(state)
        end
        Notify("Sky Changer", state and ("Sky enabled (" .. currentSkyPreset .. ")") or "Custom sky disabled", 2)
    end)

    AddChoice(skyCard, "Sky Preset", skyPresetNames, 6, function(val)
        currentSkyPreset = val
        if skyMod and skyMod.SetPreset then
            skyMod.SetPreset(val)
        end
        Notify("Sky Changer", "Preset: " .. val, 2)
    end)

    UpdateCardGeometry(masterCard)
    UpdateCardGeometry(editorCard)
    UpdateCardGeometry(skyCard)
    UpdatePageCanvas(FFlagsPage)

end
