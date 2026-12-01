return function()
local MacroPage = RegisterTab("Macro", "Macro", "bot")
local macroTabMod = RequireModule("modules/macro/macro_tab.lua")
    if macroTabMod and macroTabMod.Build then
        macroTabMod.Build(MacroPage, {
            CreateCard = CreateCard,
            AddToggle = AddToggle,
            AddChoice = AddChoice,
            AddButton = AddButton,
            Notify = Notify,
            RequireModule = RequireModule
        })
    end

end
