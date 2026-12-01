return function()
local HUDPage = RegisterTab("HUD", "HUD", "layout-dashboard")
        local hudCard1 = CreateCard(HUDPage, "Blox Fruits Controls HUD")

        local hudMod = nil
        local function getHUDMod()
            if not hudMod then
                hudMod = RequireModule("modules/ui/controls_hud.lua")
            end
            return hudMod
        end

        local editToggle = nil
        editToggle = AddToggle(hudCard1, "Unlock Dragging (Edit Controls)", "Allows dragging skill buttons (Z, X, C, V, F), dash, jump, and hotbar", false, function(v)
            local mod = getHUDMod()
            if mod then
                mod.SetEditMode(v)
            end
        end)

        AddToggle(hudCard1, "Lock Widgets & Toggles", "Lock floating widgets and controls from moving", false, function(v)
            _G.DarlingX.LockWidgets = v
            local langDict = TRANSLATIONS_DICT[CurrentLanguage]
            local lockTxt = (CurrentLanguage ~= "English" and langDict and langDict["Widget lock:"]) or "Widget lock:"
            local stateTxt = v and ((CurrentLanguage ~= "English" and langDict and langDict["Enabled"]) or "Enabled") or ((CurrentLanguage ~= "English" and langDict and langDict["Disabled"]) or "Disabled")
            Notify("Widgets", lockTxt .. " " .. stateTxt)
            pcall(SaveConfigProfile)
        end)

        local mod = getHUDMod()
        if mod then
            mod.OnModeChanged = function(active, reason)
                if editToggle and editToggle.set then
                    pcall(function() editToggle.set(active == true, true) end)
                end
            end
        end

        AddButton(hudCard1, "Save & Lock Custom Layout", function()
            local m = getHUDMod()
            if m then
                m.SetEditMode(false)
                Notify("HUD Editor", "Controls layout saved successfully.")
            end
        end)

        AddButton(hudCard1, "Discard Changes", function()
            local m = getHUDMod()
            if m then
                m.CancelEdit()
                Notify("HUD Editor", "Changes discarded. Restored last layout.")
            end
        end)

        AddButton(hudCard1, "Reset to Default Layout", function()
            local m = getHUDMod()
            if m then
                m.ResetLayout()
                Notify("HUD Editor", "Controls restored to default game positions.")
            end
        end)
    
end
