-- Winter Soul migration: owned signals/Instances; original feature logic below.
--[[
    Darling X - Auto Combat Module
    Automated PvP passives: Armament Haki (Buso), Race V3, and Race V4 Awakening.
    Zero emojis, zero third-party references.
    Strict gating: loop only runs while at least one combat passive is enabled.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer

local AutoCombat = {
    AutoBusoEnabled = false,
    AutoV3Enabled = false,
    AutoV4Enabled = false,

    CombatThread = nil,
}

local function hasBusoActive(char)
    if not char then return false end
    if char:GetAttribute("HasBuso") == true or char:GetAttribute("Buso") == true or char:GetAttribute("Aura") == true then
        return true
    end
    if char:FindFirstChild("HasBuso") or char:FindFirstChild("Buso") or char:FindFirstChild("Aura") then
        return true
    end
    for _, part in ipairs(char:GetChildren()) do
        if part:IsA("BasePart") and (part:FindFirstChild("Buso") or part:FindFirstChild("Aura")) then
            return true
        end
    end
    return false
end

local remotes=ReplicatedStorage:FindFirstChild('Remotes')
local commE=remotes and remotes:FindFirstChild('CommE')
local combatEvent
local v3Gate=WinterSoulV3Gate or{NextAt=0}
if commE and commE.OnClientEvent then Scope:Connect(commE.OnClientEvent,function(kind,active)
    if kind=='InCombat'then combatEvent=active==true end
end)end
Scope:Connect(LocalPlayer.CharacterAdded,function()combatEvent=nil end)
local function inCombat(char)
    local native=char:GetAttribute('InCombat')
    if type(native)=='boolean'then return native end
    if type(combatEvent)=='boolean'then return combatEvent end
    local pg=LocalPlayer:FindFirstChildOfClass('PlayerGui')
    local main=pg and pg:FindFirstChild('Main');local bottom=main and main:FindFirstChild('BottomHUDList')
    local notice=bottom and bottom:FindFirstChild('InCombat')
    if not notice or notice.Visible~=true then return false end
    local parent=notice.Parent
    while parent and parent~=pg do
        if(parent:IsA('GuiObject')and not parent.Visible)or(parent:IsA('ScreenGui')and not parent.Enabled)then return false end
        parent=parent.Parent
    end
    return true
end
local function checkLoopGating()
    local needLoop = AutoCombat.AutoBusoEnabled or AutoCombat.AutoV3Enabled or AutoCombat.AutoV4Enabled

    if needLoop and not AutoCombat.CombatThread then
        AutoCombat.CombatThread = task.spawn(function()
            while AutoCombat.AutoBusoEnabled or AutoCombat.AutoV3Enabled or AutoCombat.AutoV4Enabled do
                -- 1. Auto Buso Haki (only activate if not already active to avoid toggling off)
                if AutoCombat.AutoBusoEnabled then
                    pcall(function()
                        local char = LocalPlayer and LocalPlayer.Character
                        if char and not hasBusoActive(char) then
                            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                            local commF = remotes and (remotes:FindFirstChild("CommF_") or remotes:FindFirstChild("CommF"))
                            if commF then
                                commF:InvokeServer("Buso")
                            end
                        end
                    end)
                end

                -- 2. Auto Race V3
                if AutoCombat.AutoV3Enabled then
                    pcall(function()
                        local char = LocalPlayer and LocalPlayer.Character
                        local hum=char and char:FindFirstChildOfClass('Humanoid')
                        local transformed=char and char:FindFirstChild('RaceTransformed')
                        local busy=char and char:FindFirstChild('Busy')
                        local equipped=char and char:FindFirstChildOfClass('Tool');local flight=equipped and equipped:FindFirstChild('InFlight')
                        if char and hum and hum.Health>0 and not hum.Sit and inCombat(char)
                            and not(flight and flight.Value==true)and not char:GetAttribute('Busy')and not(busy and busy:IsA('BoolValue')and busy.Value)
                            and not(transformed and transformed.Value)and os.clock()>=(v3Gate.NextAt or 0)
                            and not char:GetAttribute('V3Active')and not char:GetAttribute('AbilityActive')then
                            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                            local commE = remotes and remotes:FindFirstChild("CommE")
                            if commE then
                                v3Gate.NextAt=os.clock()+1.5
                                commE:FireServer("ActivateAbility")
                            end
                        end
                    end)
                end

                -- 3. Auto Race V4 Awakening
                if AutoCombat.AutoV4Enabled then
                    pcall(function()
                        local awk = (LocalPlayer.Backpack and LocalPlayer.Backpack:FindFirstChild("Awakening"))
                            or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Awakening"))
                        if awk and awk:FindFirstChild("RemoteFunction") then
                            awk.RemoteFunction:InvokeServer(true)
                        end
                    end)
                end

                task.wait(1.2)
            end
            AutoCombat.CombatThread = nil
        end)
    elseif not needLoop and AutoCombat.CombatThread then
        pcall(task.cancel, AutoCombat.CombatThread)
        AutoCombat.CombatThread = nil
    end
end

function AutoCombat.SetAutoBuso(state)
    AutoCombat.AutoBusoEnabled = (state == true)
    _G.DarlingX_AutoBuso = AutoCombat.AutoBusoEnabled
    checkLoopGating()
end

function AutoCombat.SetAutoV3(state)
    AutoCombat.AutoV3Enabled = (state == true)
    _G.DarlingX_AutoV3 = AutoCombat.AutoV3Enabled
    checkLoopGating()
end

function AutoCombat.SetAutoV4(state)
    AutoCombat.AutoV4Enabled = (state == true)
    _G.DarlingX_AutoV4 = AutoCombat.AutoV4Enabled
    checkLoopGating()
end

function AutoCombat.ResetAll()
    AutoCombat.SetAutoBuso(false)
    AutoCombat.SetAutoV3(false)
    AutoCombat.SetAutoV4(false)
end

return AutoCombat
