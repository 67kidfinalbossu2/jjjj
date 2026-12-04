-- Winter Soul migration: owned signals/Instances; original feature logic below.
--[[
    Darling Hub / Spooky Tracker Module
    Provides back-sticking player lock at 3.5 studs with velocity synchronization.
    Features draggable floating widget and PvP toggle integration.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local Tracker = {
    Enabled = false,
    WidgetVisible = false,
    StickEnabled = false,
    Distance = 3.5,
    MaxRange = 650,
}

local trackerGui = nil
local floatBtn = nil
local fStroke = nil
local trackerConn = nil
local trackerLockedChar = nil
local collisionRoot, collisionBefore
local function restoreCollision()
    if collisionRoot and collisionRoot.Parent then
        local noclip=WinterSoulWindow:ResolveControl("Noclip Wallpass")
        if not(noclip and noclip:Get())then collisionRoot.CanCollide=collisionBefore end
    end
    collisionRoot=nil;collisionBefore=nil
end

local function isPlayerBlacklisted(player)
    if not player then return false end
    if _G.DarlingBlacklistedPlayers then
        if _G.DarlingBlacklistedPlayers[player.UserId] or _G.DarlingBlacklistedPlayers[player.Name] then
            return true
        end
    end
    if _G.PlayerBlacklist then
        if _G.PlayerBlacklist[player.UserId] or _G.PlayerBlacklist[player.Name] then
            return true
        end
    end
    return false
end

local function makeDraggable(targetFrame, dragHandle, onClick)
    dragHandle = dragHandle or targetFrame
    local dragging = false
    local dragStart = nil
    local startPos = nil
    local isDrag = false
    local moveConn = nil
    local endConn = nil

    local function cleanupDrag()
        if moveConn then moveConn:Disconnect(); moveConn = nil end
        if endConn then endConn:Disconnect(); endConn = nil end
        dragging = false
    end

    Scope:Connect(dragHandle.InputBegan,function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            cleanupDrag()

            local isLocked = (_G.DarlingX and _G.DarlingX.LockWidgets) == true
            if isLocked then
                if onClick then onClick() end
                return
            end

            dragging = true
            isDrag = false
            dragStart = input.Position
            startPos = targetFrame.Position

            moveConn = Scope:Connect(UserInputService.InputChanged,function(moveInput)
                if dragging and (moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch) then
                    if dragStart and startPos then
                        local delta = moveInput.Position - dragStart
                        if delta.Magnitude > 6 then
                            isDrag = true
                            targetFrame.Position = UDim2.new(
                                startPos.X.Scale,
                                startPos.X.Offset + delta.X,
                                startPos.Y.Scale,
                                startPos.Y.Offset + delta.Y
                            )
                        end
                    end
                end
            end)

            endConn = Scope:Connect(UserInputService.InputEnded,function(endInput)
                if endInput.UserInputType == Enum.UserInputType.MouseButton1 or endInput.UserInputType == Enum.UserInputType.Touch then
                    if dragging then
                        local wasDrag = isDrag
                        cleanupDrag()
                        if not wasDrag and onClick then
                            onClick()
                        end
                    end
                end
            end)
        end
    end)
end

local function stopTracker()
    Tracker.StickEnabled = false
    restoreCollision()
    trackerLockedChar = nil
    if trackerConn then
        trackerConn:Disconnect()
        trackerConn = nil
    end
    if fStroke then
        fStroke.Color = Color3.fromRGB(48, 48, 55)
    end
    if floatBtn then
        floatBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
    end
end

local function startTrackingLoop()
    if trackerConn then trackerConn:Disconnect(); trackerConn = nil end

    trackerConn = Scope:Connect(RunService.Stepped,function()
        if not Tracker.StickEnabled then
            stopTracker()
            return
        end

        local char = LocalPlayer.Character
        local myHRP = char and char:FindFirstChild("HumanoidRootPart")
        if not myHRP then restoreCollision();return end
        if collisionRoot~=myHRP then restoreCollision();collisionRoot=myHRP;collisionBefore=myHRP.CanCollide end

        myHRP.CanCollide = false

        local targetChar = nil
        if trackerLockedChar and trackerLockedChar.Parent and trackerLockedChar:FindFirstChild("HumanoidRootPart") then
            local hum = trackerLockedChar:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                targetChar = trackerLockedChar
            end
        end

        if not targetChar then
            local closest = nil
            local closestDist = Tracker.MaxRange or 650

            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
                    if not isPlayerBlacklisted(p) then
                        local hum = p.Character:FindFirstChildOfClass("Humanoid")
                        if hum and hum.Health > 0 then
                            local d = (p.Character.HumanoidRootPart.Position - myHRP.Position).Magnitude
                            if d < closestDist then
                                closest = p.Character
                                closestDist = d
                            end
                        end
                    end
                end
            end

            trackerLockedChar = closest
            targetChar = closest
        end

        if targetChar and targetChar:FindFirstChild("HumanoidRootPart") then
            local tHrp = targetChar.HumanoidRootPart
            local tHum = targetChar:FindFirstChildOfClass("Humanoid")
            if tHum and tHum.Health > 0 and (myHRP.Position - tHrp.Position).Magnitude <= 700 then
                local dist = Tracker.Distance or 3.5
                myHRP.CFrame = tHrp.CFrame * CFrame.new(0, 0, dist)
                myHRP.AssemblyLinearVelocity = tHrp.AssemblyLinearVelocity
            else
                trackerLockedChar = nil
            end
        end
    end)
end

function Tracker.CreateWidget()
    if trackerGui then trackerGui:Destroy()end
    trackerGui=WinterSoulWindow:CreateWidget({Id='Tracker',Label='Tracker',Type='Toggle',Default=Tracker.StickEnabled,Callback=function(value)
        if value and _G.WinterSoulPulseTracker then _G.WinterSoulPulseTracker.SetEnabled(false)end
        if value and _G.WinterSoulClaimMovement then _G.WinterSoulClaimMovement()end
        Tracker.StickEnabled=value
        if value then startTrackingLoop()else stopTracker()end
    end})
    floatBtn=trackerGui.TextLabel
end

function Tracker.RemoveWidget()
    stopTracker()
    if trackerGui then
        trackerGui:Destroy()
        trackerGui = nil
        floatBtn = nil
        fStroke = nil
    end
end

function Tracker.SetEnabled(state)
    Tracker.Enabled = (state == true)
    if Tracker.Enabled then
        Tracker.CreateWidget()
    else
        Tracker.RemoveWidget()
    end
end

Tracker.Destroy=Tracker.RemoveWidget
Scope.Hooks[#Scope.Hooks+1]=Tracker.RemoveWidget
_G.DarlingX_Tracker = Tracker
return Tracker
