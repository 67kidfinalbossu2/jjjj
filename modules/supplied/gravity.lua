-- Supplied gravity core; original UI replaced by Winter Soul controls.
if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local CONFIG = {
    TpEnabled = false,
    ToggleKey = Enum.KeyCode.P,
    TpMode = "HOLD_TP",
    TpTriggerDistance = 35,
    PreTpHoldTime = 0.05,
    PostTpHoldTime = 0.08,
    PostTpLockDuration = 0.08, -- Missing in the supplied config; match its existing post-TP hold.
    RiseBurstDuration = 0.14,
    FCooldown = 1.4,
    CloseStickOffset = Vector3.new(0, 3.2, 0),
    WaterMinY = 8.0,
    RetreatHealthPercent = 22,
    RetreatHeight = 3500,
    MaxTargetTime = 6.5,
    DeadCacheDuration = 10,
    ServerHopInterval = 45
}

local selection={Mode='Auto players',Player='None',Destination=nil}
local stateChanged
local currentTarget = nil
local targetCursor = 0
local deadPlayersCache = {}
local targetAcquiredClock = 0
local lastFSequenceClock = 0
local fSequenceToken = 0
local isExecutingFSequence = false
local lockUntilClock = 0
local serverHopTimer = 0
local isHopping = false
local toggleButtonRef = nil
local mainLoopConn = nil
local lastError
local sequenceThread

local function releaseFKey(expectedToken)
    if expectedToken and expectedToken~=fSequenceToken then return end
    pcall(function()
        VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.F, false, game)
    end)
end

local function preventSwimming(hum)
    if not hum then return end
    pcall(function()
        hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
        if hum:GetState() == Enum.HumanoidStateType.Swimming then
            hum:ChangeState(Enum.HumanoidStateType.Freefall)
        end
    end)
end

local function restoreNormalCharacterState()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end

    if hum then
        pcall(function()
            hum.PlatformStand = false
            hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, true)
            if hum:GetState() == Enum.HumanoidStateType.PlatformStand or hum:GetState() == Enum.HumanoidStateType.Ragdoll then
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end)
    end

    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                part.CanCollide = true
            end
        end
    end
end

local function hardStopF(expectedToken)
    if expectedToken and expectedToken~=fSequenceToken then return end
    fSequenceToken += 1
    isExecutingFSequence = false
    releaseFKey()
    local releaseToken=fSequenceToken
    task.delay(0.02,function()releaseFKey(releaseToken)end)
    task.delay(0.06,function()releaseFKey(releaseToken)end)
    restoreNormalCharacterState()
end

local function clampAboveWater(pos)
    if pos.Y < CONFIG.WaterMinY then
        return Vector3.new(pos.X, CONFIG.WaterMinY, pos.Z)
    end
    return pos
end

local function updateToggleVisual()
    if toggleButtonRef and toggleButtonRef.Parent then
        toggleButtonRef.Text = CONFIG.TpEnabled
            and ("GRAVITY TP: ON [" .. CONFIG.TpMode .. "]")
            or "GRAVITY TP: OFF [P]"
        toggleButtonRef.TextColor3 = CONFIG.TpEnabled
            and Color3.fromRGB(110, 240, 150)
            or Color3.fromRGB(245, 115, 115)
    end
end

local function setTpEnabled(state)
    state=state==true
    if state==CONFIG.TpEnabled and not(not state and isExecutingFSequence)then
        if stateChanged then stateChanged(state)end
        return
    end
    CONFIG.TpEnabled = state and true or false
    currentTarget = nil
    lockUntilClock = 0

    if not CONFIG.TpEnabled then
        hardStopF()
    else
        restoreNormalCharacterState()
    end

    updateToggleVisual()
    if stateChanged then stateChanged(CONFIG.TpEnabled)end
end

getgenv().ToggleGravityTP = function(forceState)
    if forceState ~= nil then
        setTpEnabled(forceState)
    else
        setTpEnabled(not CONFIG.TpEnabled)
    end
end

local function isTargetProtected(player)
    if not player or not player.Character then return true end
    local char = player.Character
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then return true end

    if char:FindFirstChildOfClass("ForceField") then
        return true
    end

    local safeFlags = {
        "CombatPD", "InSafeZone", "SafeZone", "PvpDisabled", "InSafe", "SpawnIn"
    }
    for _, name in ipairs(safeFlags) do
        if player:FindFirstChild(name) or char:FindFirstChild(name) then
            return true
        end
    end

    return false
end

local function pickNextGlobalTarget()
    if selection.Mode=='Island'then return selection.Destination end
    if selection.Mode=='Selected player'then
        local chosen=Players:FindFirstChild(selection.Player)
        return chosen and chosen~=LocalPlayer and not isTargetProtected(chosen)and chosen or nil
    end
    local list = Players:GetPlayers()
    local count = #list
    if count <= 1 then return nil end

    for i = 1, count do
        targetCursor = (targetCursor % count) + 1
        local candidate = list[targetCursor]
        if candidate and candidate ~= LocalPlayer then
            local recentlySkipped = deadPlayersCache[candidate.Name]
                and ((os.clock() - deadPlayersCache[candidate.Name]) < CONFIG.DeadCacheDuration)
            if not recentlySkipped and not isTargetProtected(candidate) then
                return candidate
            end
        end
    end

    return nil
end

local function findToolByKeywords(keywords)
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")

    local function scan(container)
        if not container then return nil end
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") then
                local low = string.lower(item.Name)
                for _, kw in ipairs(keywords) do
                    if string.find(low, kw, 1, true) then
                        return item
                    end
                end
            end
        end
        return nil
    end

    return scan(char) or scan(backpack)
end

local function equipTool(tool)
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not char or not hum or not tool then return nil end

    if tool.Parent ~= char then
        hum:EquipTool(tool)
    end
    return tool
end

local function stickToTarget(myHRP, myHum, targetPos)
    if not CONFIG.TpEnabled then return end
    preventSwimming(myHum)
    local dest = clampAboveWater(targetPos + CONFIG.CloseStickOffset)

    myHRP.AssemblyLinearVelocity = Vector3.zero
    myHRP.AssemblyAngularVelocity = Vector3.zero
    myHRP.CFrame = CFrame.lookAt(dest, targetPos)

    local cam = workspace.CurrentCamera
    if cam then
        cam.CFrame = CFrame.lookAt(dest + Vector3.new(0, 5, 7), targetPos)
    end
end

-- Ownership wrapper: errors and cancelled workers cannot lock or release a newer attempt.
local function runFSequence(fn,token)
    sequenceThread=task.spawn(function()
        if token~=fSequenceToken then return end
        local ok,err=pcall(fn)
        if token~=fSequenceToken then return end
        isExecutingFSequence=false
        if not ok then
            hardStopF(token)
            local message=tostring(err)
            if lastError~=message then WinterSoulWindow:Notify('Gravity TP','Attempt stopped: '..message:sub(1,130)..'. It can retry after cooldown.')end
            lastError=message
        else lastError=nil end
    end)
    task.delay(math.max(2,CONFIG.PreTpHoldTime+CONFIG.PostTpHoldTime+CONFIG.RiseBurstDuration+.5),function()
        if token~=fSequenceToken or not isExecutingFSequence then return end
        if sequenceThread then pcall(task.cancel,sequenceThread);sequenceThread=nil end
        hardStopF(token);lastError='The Gravity attempt timed out; ready to retry after cooldown.'
    end)
end

local function executeTpWithF(targetPlayer)
    if isExecutingFSequence or not CONFIG.TpEnabled then return end
    if (os.clock() - lastFSequenceClock) < CONFIG.FCooldown then return end

    local gravity = findToolByKeywords({ "gravity" })
    if not gravity then return end

    fSequenceToken += 1
    local myToken = fSequenceToken
    isExecutingFSequence = true
    lastFSequenceClock = os.clock()

    runFSequence(function()
        local function stillValid()
            return CONFIG.TpEnabled and (fSequenceToken == myToken)
        end

        local myChar = LocalPlayer.Character
        local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if not myHRP or not myHum or not stillValid() then
            isExecutingFSequence = false
            return
        end

        preventSwimming(myHum)
        equipTool(gravity)
        task.wait(0.02)
        if not stillValid() then
            hardStopF(myToken)
            return
        end

        if CONFIG.TpMode == "TP_THEN_RISE" then
            if targetPlayer and targetPlayer.Character then
                local eHRP = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
                if myHRP and myHRP.Parent and eHRP then
                    stickToTarget(myHRP, myHum, eHRP.Position)
                    lockUntilClock = os.clock() + CONFIG.PostTpLockDuration
                end
            end

            pcall(function()
                if stillValid() then
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F, false, game)
                end
            end)

            task.wait(CONFIG.RiseBurstDuration)
            releaseFKey(myToken)

            if stillValid() and targetPlayer and targetPlayer.Character then
                local eHRP = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
                if myHRP and myHRP.Parent and eHRP then
                    stickToTarget(myHRP, myHum, eHRP.Position)
                end
            end
        else
            pcall(function()
                if stillValid() then
                    VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.F, false, game)
                end
            end)

            task.wait(CONFIG.PreTpHoldTime)
            if not stillValid() then
                hardStopF(myToken)
                return
            end

            if targetPlayer and targetPlayer.Character then
                local eHRP = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
                if myHRP and myHRP.Parent and eHRP then
                    stickToTarget(myHRP, myHum, eHRP.Position)
                    lockUntilClock = os.clock() + CONFIG.PostTpLockDuration
                end
            end

            task.wait(CONFIG.PostTpHoldTime)
            releaseFKey(myToken)
        end

        if fSequenceToken == myToken then
            isExecutingFSequence = false
        end
    end,myToken)
end

local function doServerHop()
    if isHopping or not CONFIG.TpEnabled then return end
    isHopping = true

    local browser = ReplicatedStorage:FindFirstChild("__ServerBrowser")
    if browser and browser:IsA("RemoteFunction") then
        local ok = pcall(function()
            local servers = browser:InvokeServer(1)
            if type(servers) == "table" then
                for jobId, info in pairs(servers) do
                    if jobId ~= game.JobId and type(info) == "table" then
                        local count = info.Count or 0
                        if count >= 5 and count <= 10 then
                            browser:InvokeServer("teleport", jobId)
                            return
                        end
                    end
                end
            end
        end)
        if ok then
            task.delay(5, function() isHopping = false end)
            return
        end
    end

    pcall(function()
        local url = string.format(
            "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100",
            game.PlaceId
        )
        local raw = game:HttpGet(url)
        local decoded = HttpService:JSONDecode(raw)
        if decoded and type(decoded.data) == "table" then
            for _, server in ipairs(decoded.data) do
                if server.id ~= game.JobId and server.playing < server.maxPlayers then
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, LocalPlayer)
                    break
                end
            end
        end
    end)

    task.delay(5, function() isHopping = false end)
end

if getgenv().GravityTpLoopConn then
    getgenv().GravityTpLoopConn:Disconnect()
end

mainLoopConn = Scope:Connect(RunService.Heartbeat,function(dt)
    if not CONFIG.TpEnabled then return end

    if selection.Mode=='Auto players'then
    serverHopTimer += dt
    if serverHopTimer >= CONFIG.ServerHopInterval then
        serverHopTimer = 0
        task.spawn(doServerHop)
    end

    end
    local myChar = LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not myHRP or not myHum or myHum.Health <= 0 then return end

    if ((myHum.Health / math.max(myHum.MaxHealth, 1)) * 100) < CONFIG.RetreatHealthPercent then
        preventSwimming(myHum)
        myHRP.AssemblyLinearVelocity = Vector3.zero
        local safeRetreat = clampAboveWater(Vector3.new(myHRP.Position.X, CONFIG.RetreatHeight, myHRP.Position.Z))
        myHRP.CFrame = CFrame.new(safeRetreat)
        currentTarget = nil
        return
    end

    if currentTarget then
        local eChar = currentTarget.Character
        local eHRP = eChar and eChar:FindFirstChild("HumanoidRootPart")
        local eHum = eChar and eChar:FindFirstChildOfClass("Humanoid")

        local expired = selection.Mode=='Auto players'and(os.clock() - targetAcquiredClock) > CONFIG.MaxTargetTime
        if not eHRP or not eHum or eHum.Health <= 0 or expired or isTargetProtected(currentTarget) then
            deadPlayersCache[currentTarget.Name] = os.clock()
            currentTarget = nil
            lockUntilClock = 0
            return
        end

        if os.clock() < lockUntilClock then
            stickToTarget(myHRP, myHum, eHRP.Position)
        end

        local dist = (eHRP.Position - myHRP.Position).Magnitude
        if dist > CONFIG.TpTriggerDistance then
            executeTpWithF(currentTarget)
        else
            stickToTarget(myHRP, myHum, eHRP.Position)
            if selection.Mode=='Island'and not isExecutingFSequence and os.clock()>=lockUntilClock then setTpEnabled(false)end
        end
    else
        local nextTarget = pickNextGlobalTarget()
        if nextTarget then
            currentTarget = nextTarget
            targetAcquiredClock = os.clock()
            local eHRP = nextTarget.Character and nextTarget.Character:FindFirstChild("HumanoidRootPart")
            if eHRP and (eHRP.Position - myHRP.Position).Magnitude > CONFIG.TpTriggerDistance then
                executeTpWithF(nextTarget)
            end
        end
    end
end)

getgenv().GravityTpLoopConn = mainLoopConn
local api={Config=CONFIG}
local control,widget,destinationModel
local function clearTarget()
    currentTarget=nil;lockUntilClock=0
    if isExecutingFSequence then hardStopF()end
end
function api.AttachControl(value,onChanged)
    control=value
    stateChanged=function(enabled)
        if control and control:Get()~=enabled then control:Set(enabled,true)end
        if enabled and(not widget or widget.Destroyed)then widget=WinterSoulWindow:CreateWidget({Id='GravityTP',Label='Gravity TP',Type='Toggle',Control=control,Default=enabled,Callback=function(v)api.SetEnabled(v)end})end
        if widget then widget:Refresh()end
        if onChanged then onChanged(enabled)end
    end
end
function api.SetMode(value)
    if selection.Mode==value then return end
    assert(value=='Auto players'or value=='Selected player'or value=='Island','Unknown Gravity target mode.')
    clearTarget();selection.Mode=value
end
function api.SelectPlayer(value)if selection.Player==tostring(value)then return end;clearTarget();selection.Player=tostring(value)end
function api.SetIsland(frame,name)
    clearTarget()
    if destinationModel then destinationModel:Destroy()end
    destinationModel=Scope:New('Model');destinationModel.Name='GravityDestination'
    local root=Scope:New('Part',destinationModel);root.Name='HumanoidRootPart';root.CFrame=frame;root.Position=frame.Position;root.Anchored=true;root.CanCollide=false
    local hum=Scope:New('Humanoid',destinationModel);hum.Health=100;hum.MaxHealth=100
    selection.Destination={Name=tostring(name),Character=destinationModel,FindFirstChild=function()return nil end}
end
function api.SetEnabled(value)
    if value then
        assert(findToolByKeywords({'gravity'}),'Gravity is required. Equip the fruit before enabling Gravity TP.')
        if selection.Mode=='Selected player'then assert(Players:FindFirstChild(selection.Player),'Choose a Gravity player first.')end
        if selection.Mode=='Island'then assert(selection.Destination,'Choose a Gravity island first.')end
    end
    setTpEnabled(value)
end
function api.IsEnabled()return CONFIG.TpEnabled end
function api.GetStatus()return {Enabled=CONFIG.TpEnabled,Busy=isExecutingFSequence,Cooldown=math.max(0,CONFIG.FCooldown-(os.clock()-lastFSequenceClock)),Error=lastError}end
function api.Destroy()
    setTpEnabled(false)
    if mainLoopConn then mainLoopConn:Disconnect()end
    if widget then widget:Destroy();widget=nil end
    if destinationModel then destinationModel:Destroy();destinationModel=nil end
end
Scope:Connect(LocalPlayer.CharacterRemoving,function()setTpEnabled(false)end)
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
