-- Original supplied Gravity logic. Only standalone UI/startup graphics are replaced.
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
    PostTpLockDuration = 0.08, -- Supplied code reads this key but omits it from CONFIG.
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

-- UI-only adapter; the supplied movement and target loop below is unchanged.
local control,widget,onStateChanged,ensureWidget
local lastError
local function releaseFKey()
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

local function hardStopF()
    fSequenceToken += 1
    isExecutingFSequence = false
    releaseFKey()
    local stopToken = fSequenceToken
    task.delay(0.02, function() if fSequenceToken == stopToken then releaseFKey() end end)
    task.delay(0.06, function() if fSequenceToken == stopToken then releaseFKey() end end)
    restoreNormalCharacterState()
end

local function clampAboveWater(pos)
    if pos.Y < CONFIG.WaterMinY then
        return Vector3.new(pos.X, CONFIG.WaterMinY, pos.Z)
    end
    return pos
end

local function updateToggleVisual()
    if control and control:Get()~=CONFIG.TpEnabled then control:Set(CONFIG.TpEnabled,true)end
    if CONFIG.TpEnabled then
        if ensureWidget then ensureWidget()end
        if widget and not widget.Destroyed then widget:Refresh()end
    elseif widget then widget:Destroy();widget=nil end
    if onStateChanged then onStateChanged(CONFIG.TpEnabled)end
end

local function setTpEnabled(state)
    CONFIG.TpEnabled = state and true or false
    currentTarget = nil
    lockUntilClock = 0

    if not CONFIG.TpEnabled then
        hardStopF()
    else
        restoreNormalCharacterState()
    end

    updateToggleVisual()
end

getgenv().ToggleGravityTP = function(forceState)
    if forceState ~= nil then
        setTpEnabled(forceState)
    else
        setTpEnabled(not CONFIG.TpEnabled)
    end
end

Scope:Connect(UserInputService.InputBegan,function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == CONFIG.ToggleKey then
        setTpEnabled(not CONFIG.TpEnabled)
    end
end)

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
    myHRP.CFrame = CFrame.lookAt(dest, targetPos, Vector3.new(0, 0, -1))

    local cam = workspace.CurrentCamera
    if cam then
        cam.CFrame = CFrame.lookAt(dest + Vector3.new(0, 5, 7), targetPos)
    end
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

    task.spawn(function()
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
            hardStopF()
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
            releaseFKey()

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
                hardStopF()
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
            releaseFKey()
        end

        if fSequenceToken == myToken then
            isExecutingFSequence = false
        end
    end)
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

    serverHopTimer += dt
    if serverHopTimer >= CONFIG.ServerHopInterval then
        serverHopTimer = 0
        task.spawn(doServerHop)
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

        local expired = (os.clock() - targetAcquiredClock) > CONFIG.MaxTargetTime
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
-- Destination adapter only. The supplied helpers, F sequence and Heartbeat above stay intact.
local destination={Mode='Automatic',Player='None'}
local phase='Off'
-- Manual destinations are travel targets, not candidates for automatic hunting.
local originalProtected=isTargetProtected
isTargetProtected=function(candidate)
    if destination.Mode=='Player'and candidate and candidate.Name==destination.Player then
        local char=candidate.Character
        local root=char and char:FindFirstChild('HumanoidRootPart')
        local hum=char and char:FindFirstChildOfClass('Humanoid')
        return not(root and hum and hum.Health>0)
    end
    return originalProtected(candidate)
end
-- Keep the original key events and timings, but surface rejected input and release UI focus.
local nativeInput=VirtualInputManager
VirtualInputManager={SendKeyEvent=function(_,down,key,...)
    if down then
        local focused=UserInputService:GetFocusedTextBox()
        if focused then focused:ReleaseFocus(false)end
    end
    local ok,result=pcall(nativeInput.SendKeyEvent,nativeInput,down,key,...)
    if not ok then
        lastError='F input rejected: '..tostring(result)
        if down then
            setTpEnabled(false)
            if not WinterSoulWindow.Destroyed then WinterSoulWindow:Notify('Gravity TP',lastError:sub(1,170))end
        end
        error(lastError,0)
    end
    if key==Enum.KeyCode.F then phase=down and 'F held'or'F released'end
    return result
end}

local pendingSelection
local function clearSelection()
    currentTarget=nil;lockUntilClock=0
end
local function selectionChanged()
    if not isExecutingFSequence then clearSelection();return end
    if pendingSelection then return end
    pendingSelection=Scope:Connect(RunService.Heartbeat,function()
        if not isExecutingFSequence then
            pendingSelection:Disconnect();pendingSelection=nil;clearSelection()
        end
    end)
end
local originalPick=pickNextGlobalTarget
pickNextGlobalTarget=function()
    if destination.Mode=='Automatic'then
        local target=originalPick();if not target then phase='No eligible automatic target'end;return target
    end
    if destination.Mode=='Player' then
        local selected=Players:FindFirstChild(destination.Player)
        if not selected or isTargetProtected(selected)then phase='Waiting for selected player character'end
        return selected~=LocalPlayer and not isTargetProtected(selected)and selected or nil
    end
    return destination.Island
end
-- Read the same native skill cooldown bar used by the supplied movement engine.
local originalSequence=executeTpWithF
executeTpWithF=function(target)
    local tool=findToolByKeywords({'gravity'})
    local pg=LocalPlayer:FindFirstChildOfClass('PlayerGui')
    local main=pg and pg:FindFirstChild('Main');local skills=main and main:FindFirstChild('Skills')
    local panel=tool and skills and skills:FindFirstChild(tool.Name)
    if tool and skills and not panel then
        local wanted=tool.Name:lower():gsub('[^%w]','')
        for _,child in ipairs(skills:GetChildren())do
            local actual=child.Name:lower():gsub('[^%w]','')
            if actual==wanted or actual==wanted..wanted or wanted==actual..actual then panel=child;break end
        end
    end
    local entry=panel and panel:FindFirstChild('F');local bar=entry and entry:FindFirstChild('Cooldown')
    if bar and bar:IsA('GuiObject')and bar.Visible~=false and(math.abs(bar.Size.X.Scale)>.002 or math.abs(bar.Size.X.Offset)>1)then
        phase='Waiting for Gravity F cooldown';return
    end
    return originalSequence(target)
end
local originalHop=doServerHop
doServerHop=function()
    if destination.Mode=='Automatic'then return originalHop()end
end
local api={Config=CONFIG}
function api.SetMode(mode)
    assert(mode=='Automatic'or mode=='Player'or mode=='Island','Choose a Gravity destination mode.')
    destination.Mode=mode;selectionChanged()
end
function api.SelectPlayer(name)destination.Player=name;selectionChanged()end
function api.SetIsland(frame,name)
    assert(typeof(frame)=='CFrame','Choose an island in the selected sea.')
    local root={Position=frame.Position};local humanoid={Health=100}
    -- Read-only target facade lets the original sequence consume an island position.
    local character={FindFirstChild=function(_,key)return key=='HumanoidRootPart'and root or nil end,
        FindFirstChildOfClass=function(_,class)return class=='Humanoid'and humanoid or nil end}
    destination.Island={Name='Island: '..name,Character=character,FindFirstChild=function()return nil end}
    selectionChanged()
end
function api.CanStart()
    if not findToolByKeywords({'gravity'})then return false,'Gravity fruit is not in your character or backpack.'end
    if destination.Mode=='Player'then
        local selected=Players:FindFirstChild(destination.Player)
        if not selected or selected==LocalPlayer then return false,'Choose a player currently in this server.'end
    elseif destination.Mode=='Island'and not destination.Island then return false,'Choose a Gravity island.'end
    return true
end
function api.SetEnabled(enabled)
    if enabled then local ok,reason=api.CanStart();assert(ok,reason)end
    if enabled then lastError=nil;phase='Waiting for target'end
    setTpEnabled(enabled)
end
ensureWidget=function()
    if not CONFIG.TpEnabled or not control or WinterSoulWindow.Destroyed then return end
    if not widget or widget.Destroyed then
        widget=WinterSoulWindow:CreateWidget({Id='GravityTP',Label='Gravity TP',Type='Toggle',Control=control,Default=CONFIG.TpEnabled,Callback=api.SetEnabled})
    end
end
function api.AttachControl(value,changed)
    control=value;onStateChanged=changed;ensureWidget()
end
local previousError=Scope.OnError
local function recoverSequence(message)
    if isExecutingFSequence then hardStopF();clearSelection()end
    local text=tostring(message)
    if text~=lastError and not WinterSoulWindow.Destroyed then WinterSoulWindow:Notify('Gravity TP',text:sub(1,170))end
    lastError=text
    if previousError then previousError(message)end
end
Scope.OnError=recoverSequence
function api.IsEnabled()return CONFIG.TpEnabled end
function api.GetStatus()return {Enabled=CONFIG.TpEnabled,Busy=isExecutingFSequence,Error=lastError,Phase=CONFIG.TpEnabled and phase or 'Off',Mode=destination.Mode,Player=destination.Player,Island=destination.Island and destination.Island.Name,Cooldown=math.max(0,CONFIG.FCooldown-(os.clock()-lastFSequenceClock))}end
function api.Destroy()
    if Scope.OnError==recoverSequence then Scope.OnError=previousError end
    setTpEnabled(false)
    if pendingSelection then pendingSelection:Disconnect();pendingSelection=nil end
    if mainLoopConn then mainLoopConn:Disconnect()end
    if widget then widget:Destroy();widget=nil end
end
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
