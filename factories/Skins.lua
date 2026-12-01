return function()
local SkinsPage = RegisterTab("Skins", "Skins", "gem")

        local skinsMod = nil
        local function getSkinsMod()
            if not skinsMod then
                skinsMod = RequireModule("modules/visuals/skins_system.lua")
            end
            return skinsMod
        end

        local VFX_PRESET_NAMES = {
            "Purple", "Red", "Blue", "Cyan", "Green", "Gold",
            "Pink", "Magenta", "White", "Black", "Midnight", "Orange",
            "Crimson", "Lime", "Silver", "Teal", "Ice Blue"
        }

        local TOOL_CATALOG_NAMES = {
            "Purple", "Red", "Blue", "Cyan", "Green", "Gold",
            "Pink", "White", "Black", "Crimson", "Lime", "Magenta",
            "Midnight", "Silver", "Orange"
        }

        local CHAR_TONE_NAMES = {
            "Darling Pink", "White", "Black", "Gold", "Cyan",
            "Crimson", "Green", "Purple", "Silver", "Orange"
        }

        local CHAR_MATERIALS = { "SmoothPlastic", "Neon", "ForceField", "Glass" }
        local TOOL_CATEGORIES = { "Fruits", "Swords", "Guns", "Melee" }

        local selectedVFXPreset = "Purple"
        local selectedToolCategory = "Fruits"
        local selectedToolPreset = "Purple"
        local selectedCharTone = "Darling Pink"
        local selectedCharMaterial = "SmoothPlastic"
        local avatarCloneInput = ""

        -- ----------------------------------------------------
        -- SECTION 1: MONODY VFX ENGINE
        -- ----------------------------------------------------
        local vfxCard = CreateCard(SkinsPage, "Monody VFX Engine")
        AddToggle(vfxCard, "Monody VFX Engine", "Dynamically recolors combat particles, fruit emitters and slashes", false, function(v)
            local mod = getSkinsMod()
            if mod then
                mod.setVFXEnabled(v)
                Notify("VFX Engine", v and "Monody VFX Enabled" or "Monody VFX Disabled")
            end
        end)

        AddChoice(vfxCard, "VFX Color Preset", VFX_PRESET_NAMES, 1, function(preset)
            selectedVFXPreset = preset
            local mod = getSkinsMod()
            if mod then
                local col = mod.Presets and mod.Presets[preset] or Color3.fromRGB(165, 80, 235)
                mod.setVFXColor(col)
                Notify("VFX Color", "VFX Color set to " .. preset)
            end
        end)

        AddToggle(vfxCard, "Affect Skills", "Recolors fruit and fighting style particle emitters", false, function(v)
            local mod = getSkinsMod()
            if mod then
                mod.VFX.AffectSkills = v
                if mod.VFX.Enabled then mod.refreshAllVFX() end
            end
        end)

        AddToggle(vfxCard, "Affect Swords", "Recolors sword slash highlights and trails", false, function(v)
            local mod = getSkinsMod()
            if mod then
                mod.VFX.AffectSwords = v
                if mod.VFX.Enabled then mod.refreshAllVFX() end
            end
        end)

        AddToggle(vfxCard, "Affect Transform", "Recolors Buddha, Dragon and Race V4 auras", false, function(v)
            local mod = getSkinsMod()
            if mod then
                mod.VFX.AffectTransform = v
                if mod.VFX.Enabled then mod.refreshAllVFX() end
            end
        end)

        AddToggle(vfxCard, "Affect Environment", "Recolors world origin ground and ambient effects", false, function(v)
            local mod = getSkinsMod()
            if mod then
                mod.VFX.AffectEnvironment = v
                if mod.VFX.Enabled then mod.refreshAllVFX() end
            end
        end)

        AddButton(vfxCard, "Reset Original VFX", function()
            local mod = getSkinsMod()
            if mod then
                mod.setVFXEnabled(false)
                mod.resetOriginalVFX()
                Notify("VFX Engine", "All combat particles restored to default colors.")
            end
        end)

        -- ----------------------------------------------------
        -- SECTION 2: TOOL SKINS & HOTBAR
        -- ----------------------------------------------------
        local toolCard = CreateCard(SkinsPage, "Tool Skins & Hotbar")

        AddChoice(toolCard, "Equipment Category", TOOL_CATEGORIES, 1, function(cat)
            selectedToolCategory = cat
            local mod = getSkinsMod()
            if mod then mod.Tools.SelectedCategory = cat end
        end)

        AddChoice(toolCard, "Skin Preset Catalog", TOOL_CATALOG_NAMES, 1, function(preset)
            selectedToolPreset = preset
        end)

        AddInput(toolCard, "Custom Asset ID (Optional)", "rbxassetid://... or image asset", "", function(val)
            local mod = getSkinsMod()
            if mod then mod.Tools.CustomAssetId = val or "" end
        end)

        AddButton(toolCard, "Apply Skin to Category", function()
            local mod = getSkinsMod()
            if mod then
                local cat = tostring(selectedToolCategory or "Fruits")
                local pr = tostring(selectedToolPreset or "Purple")
                mod.applyToolSkin(cat, pr)
                Notify(cat .. " Skin", pr .. " applied to " .. cat .. " and hotbar!")
            end
        end)

        AddButton(toolCard, "Apply Skin to All Hotbar Slots & Tools", function()
            local mod = getSkinsMod()
            if mod then
                local pr = tostring(selectedToolPreset or "Purple")
                local count = mod.recolorAllHotbarSlots(pr)
                Notify("Hotbar & Tools Skin", pr .. " applied to " .. tostring(count) .. " slots and inventory!")
            end
        end)

        AddButton(toolCard, "Reset Category Skin", function()
            local mod = getSkinsMod()
            if mod then
                mod.resetCategoryToolSkin(selectedToolCategory)
                Notify(selectedToolCategory .. " Skin", selectedToolCategory .. " skin reset to default.")
            end
        end)

        AddButton(toolCard, "Reset All Tool Skins", function()
            local mod = getSkinsMod()
            if mod then
                mod.resetAllToolSkins()
                Notify("Skins Reset", "All weapon skins and hotbar slots reset to default.")
            end
        end)

        -- ----------------------------------------------------
        -- SECTION 3: CHARACTER APPEARANCE
        -- ----------------------------------------------------
        local charCard = CreateCard(SkinsPage, "Character Appearance")

        AddToggle(charCard, "Enable Character Skin Changer", "Recolors avatar body parts with the selected skin preset", false, function(v)
            local mod = getSkinsMod()
            if mod then
                if v then
                    mod.applyCharacterSkin(selectedCharTone)
                    Notify("Character Skin", "Skin applied: " .. tostring(selectedCharTone))
                else
                    mod.resetCharacterSkin()
                    Notify("Character Skin", "Character appearance restored.")
                end
            end
        end)

        AddChoice(charCard, "Character Tone Preset", CHAR_TONE_NAMES, 1, function(preset)
            selectedCharTone = preset
            local mod = getSkinsMod()
            if mod and mod.Character and mod.Character.Enabled then
                mod.applyCharacterSkin(preset)
            end
        end)

        AddChoice(charCard, "Character Material", CHAR_MATERIALS, 1, function(matName)
            selectedCharMaterial = matName
            local mod = getSkinsMod()
            if mod then
                mod.Character.Material = Enum.Material[matName] or Enum.Material.SmoothPlastic
                if mod.Character.Enabled then
                    mod.applyCharacterSkin(selectedCharTone)
                end
            end
        end)

        AddToggle(charCard, "Character Particle Aura", "Adds holographic glowing outline aura to avatar", false, function(v)
            local mod = getSkinsMod()
            if mod then
                mod.setAuraEnabled(v)
            end
        end)

        AddButton(charCard, "Reset Character Appearance", function()
            local mod = getSkinsMod()
            if mod then
                mod.resetCharacterSkin()
                Notify("Character Skin", "Appearance restored to original game character.")
            end
        end)

        -- ----------------------------------------------------
        -- SECTION 4: AVATAR CLONER (CHARACTER SKIN / ASSET / USER)
        -- ----------------------------------------------------
        local clonerCard = CreateCard(SkinsPage, "Avatar Cloner (Character Changer)")

        AddButton(clonerCard, "Clone Nearest Player", function()
            local mod = getSkinsMod()
            if mod then
                local ok, msg = mod.cloneNearestPlayer()
                Notify("Avatar Cloner", msg or (ok and "Cloned nearest player avatar!" or "Failed to clone avatar"))
            end
        end)

        AddInput(clonerCard, "Player Name or User ID", "e.g. 12345678 or Roblox username...", "", function(val)
            avatarCloneInput = val or ""
        end)

        AddButton(clonerCard, "Clone by Name / User ID", function()
            if avatarCloneInput == "" then
                Notify("Avatar Cloner", "Please enter a valid Username or User ID first.")
                return
            end
            local mod = getSkinsMod()
            if mod then
                local ok, msg = mod.cloneByUserId(avatarCloneInput)
                Notify("Avatar Cloner", msg or (ok and "Target avatar applied!" or "Failed to load avatar"))
            end
        end)

        AddButton(clonerCard, "Restore Original Avatar", function()
            local mod = getSkinsMod()
            if mod and mod.resetClonedAvatar then
                local ok, msg = mod.resetClonedAvatar()
                Notify("Avatar Cloner", msg or (ok and "Restored original avatar appearance!" or "Avatar restored"))
            end
        end)
    
end
