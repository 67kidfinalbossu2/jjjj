-- Tiki Kaitun v3: self-contained source for executor teleport queues.
-- This wrapper is required for automatic restart after reconnect.
local source = [====[
-- Tiki Kaitun | Blox Fruits Third Sea | Darling custom UI
-- Run in a Roblox executor supporting loadstring and the required game APIs.
-- Live game compatibility is unverified. This does not grant invulnerability.
-- Arena destruction follows the supplied Quantum guitar M1 / skill sequence.

if not game:IsLoaded() then game.Loaded:Wait() end
assert(type(loadstring) == "function", "Your executor must support loadstring.")

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local player = Players.LocalPlayer
while not player do task.wait(); player = Players.LocalPlayer end
local reconnectPlaceId = game.PlaceId
local function detectThirdSea()
    local ok, mapName = pcall(function() return workspace:GetAttribute("MAP") end)
    if ok and (mapName == "Sea1" or mapName == "Sea2" or mapName == "Sea3") then
        return mapName == "Sea3", "workspace.MAP = " .. mapName
    end
    if game.PlaceId == 7449423635 then return true, "recognized Third Sea place" end
    local gui = player:FindFirstChild("PlayerGui")
    if gui then
        for _, item in ipairs(gui:GetDescendants()) do
            if item:IsA("TextLabel") or item:IsA("TextButton") then
                local text = tostring(item.Text or ""):lower()
                if #text < 160 and (text:match("v%d+%.") or item.Name:lower():find("version", 1, true)) then
                    local sea = text:match("sea%s*(%d+)")
                    if sea then return sea == "3", "game version footer: Sea" .. sea end
                end
            end
        end
    end
    local landmarks = { tikioutpost = true, floatingturtle = true, hydraisland = true, hauntedcastle = true }
    local map = workspace:FindFirstChild("Map")
    if map then
        for _, item in ipairs(map:GetChildren()) do
            if landmarks[item.Name:lower():gsub("[^%w]", "")] then return true, "Third Sea map landmark: " .. item.Name end
        end
    end
    return false, "Sea not identified yet (place " .. tostring(game.PlaceId) .. ")"
end
local env = (getgenv and getgenv()) or _G
local resume = env.TikiKaitunResume
env.TikiKaitunResume = nil
local function optionalService(name)
    local ok, service = pcall(function() return game:GetService(name) end)
    if ok then return service end
end
local TeleportService = optionalService("TeleportService")
local CoreGui = optionalService("CoreGui")
local VirtualUser = optionalService("VirtualUser")
local HttpService = optionalService("HttpService")
local settingsPath = "TikiKaitun_v3_" .. tostring(player.UserId or "local") .. ".json"
local function savedSnapshot()
    local memory = env.TikiKaitunSaved
    if type(memory) == "table" and memory.UserId == player.UserId then return memory end
    local read = readfile or env.readfile
    if type(read) == "function" and HttpService then
        local ok, saved = pcall(function() return HttpService:JSONDecode(read(settingsPath)) end)
        if ok and type(saved) == "table" and saved.Version == 3 and saved.UserId == player.UserId then return saved end
    end
end
if env.TikiKaitun and type(env.TikiKaitun.Destroy) == "function" then
    env.TikiKaitun:Destroy()
end
if type(resume) ~= "table" then resume = savedSnapshot() end

local cfg = {
    Enabled = false,
    FarmNPCs = true,
    SpawnBoss = true,
    KillBoss = true,
    NPCTarget = "Tyrant farm group",
    Protection = false,
    ResetAfterEscape = false,
    LowHP = 25,
    ResumeHP = 75,
    EscapeHeight = 600,
    ResetDelay = 2,
    TPRange = 320,
    TweenSpeed = 210,
    Distance = 8,
    WeaponType = "Melee",
    WeaponName = "",
    CombatRemotes = true,
    FastAttack = true,
    AutoBuso = true,
    Skills = false,
    BreakableMode = "Guitar M1 + skills",
    WebhookEnabled = true,
    WebhookURL = "",
    WebhookIntervalMinutes = 60,
    AutoV4 = false,
    ESPNPCs = false,
    ESPBoss = false,
    AntiAFK = true,
    AutoReconnect = true,
    AutoResume = true,
    AutoRecovery = true,
    ReconnectDelay = 5,
    MaxReconnectAttempts = 10,
}
local resumeEnabled=false
if type(resume) == "table" and type(resume.Config) == "table" then
    for key, default in pairs(cfg) do
        if type(resume.Config[key]) == type(default) then cfg[key] = resume.Config[key] end
    end
    cfg.TweenSpeed = math.max(100, math.min(300, cfg.TweenSpeed))
    resumeEnabled=cfg.Enabled
    cfg.Enabled, cfg.AutoV4, cfg.ESPNPCs, cfg.ESPBoss = false, false, false, false
end
local ctx={Summon={NextLoad=0,NextShot=0},Safety={},Report={Queue={},NextAt=0,Generation=0}}
ctx.Continue=type(resume)=="table"and resume.StatsVersion==2 and type(resume.Stats)=="table"
    and(resume==env.TikiKaitunSaved or resume.ContinueSession==true)
local stats={ElapsedSeconds=0,ActiveSeconds=0,Deaths=0,Reconnects=0,Recoveries=0}
if ctx.Continue then
    for key,value in pairs(resume.Stats)do
        if type(value)=="number"and value==value and math.abs(value)<1e15 then stats[key]=value end
    end
end
stats.SessionID=ctx.Continue and resume.Stats.SessionID or(tostring(player.UserId)..":"..os.time()..":"..os.clock())
local sessionStart, lastActiveTick = os.clock(), os.clock()
local elapsedBefore = stats.ElapsedSeconds
local state = {
    Alive = true, Phase = "Idle", Target = nil,
    Escaping = false, LastError = "None",
    PotCount = 0, ErrorCount = 0, V4Status = "Off", WeaponStatus = "Not checked",
    Reconnecting = false, ReconnectStatus = "Armed while Kaitun is enabled",
    AFKStatus = "Ready", ResumeStatus = "Not checked", RecoveryStatus = "Ready",
    SaveStatus = "Not saved yet",
    BossDefeats = ctx.Continue and tonumber(resume.BossDefeats) or 0,
}
local arena = Vector3.new(-16194, 155, 1421)
local tikiEntry = Vector3.new(-16257, 22, 1062)
local lastTravelCharacter
local npcNames = {
    ["Isle Outlaw"] = true, ["Island Boy"] = true,
    ["Sun-kissed Warrior"] = true, ["Isle Champion"] = true,
    ["Serpent Hunter"] = true, ["Skull Slayer"] = true,
}
local connections, hover, movementActive = {}, nil, false
local approachTween, approachRoot
local approachGoal, travelGoal, movementWatch, movementFallback
local spawnCache, spawnVisit, nextSpawnScan = {}, nil, 0
local streamThread, streamGeneration, streamBusy = nil, 0, false
local nativeCombat, nativeUtil, nativeThread, nextNativeResolve = nil, nil, nil, 0
local nativeResolving = false
local fast={Owner={},WindowUntil=0,HitPartIndex=0}
local damageWatch
local eyeProgress = { Found = 0, Lit = nil, Text = "Eyes not read yet" }
local nextEyeRead = 0
local espObjects = {}
local collision = setmetatable({}, { __mode = "k" })
local tracked = setmetatable({}, { __mode = "k" })
local mobDeathConnections = {}
local pots,potIndex={},1
local nextPotScan, nextSweep, sweepUntil = 0, 0, 0
local nextAttack, nextSkill, skillIndex = 0, 0, 0
local nextAura = 0
local escapePosition, escapeStarted, protectionCharacter
local window, masterToggle
local v4Thread, v4Generation = nil, 0
local weaponThread, weaponGeneration = nil, 0
local auraThread, auraGeneration = nil, 0
local netResolverThread, nextHitResolve, resolvedHit, resolvingHit = nil, 0, nil, false
local weaponBusy, auraBusy = false, false
local reconnectThread, reconnectAttempts, reconnectNext, reconnectGeneration = nil, 0, 0, 0
local reconnectPendingSince, queuedResume = nil, false
local recoveryUntil, recoveryFailures = 0, 0
local maintenanceSuspended = false
local deathConnection, watchedHumanoid
local lastAFK = -math.huge
local targetWatch, nextMaintenance = nil, 0
local suppressSaving, lastSavedConfig, nextDiskSave = false, nil, 0
local keysDown = {}
local vimOK, VIM = pcall(function() return game:GetService("VirtualInputManager") end)
if not vimOK then VIM = nil end

function ctx.Finite(value)
    return type(value)=="number"and value==value and math.abs(value)<1e15
end
local function wallet()
    if env.Darling and type(env.Darling.ReadOriginalWallet)=="function"then
        local ok,beli,fragments=pcall(function()return env.Darling:ReadOriginalWallet()end)
        if ok then return ctx.Finite(beli)and beli or nil,ctx.Finite(fragments)and fragments or nil end
        state.WalletStatus="Original wallet reader unavailable"
        return nil,nil
    end
    local data=player:FindFirstChild("Data")
    local beli=data and data:FindFirstChild("Beli")
    local fragments=data and data:FindFirstChild("Fragments")
    local b,f=beli and tonumber(beli.Value),fragments and tonumber(fragments.Value)
    return ctx.Finite(b)and b or nil,ctx.Finite(f)and f or nil
end
local function updateStatsTime()
    local now=os.clock()
    stats.ElapsedSeconds=elapsedBefore+math.max(0,now-sessionStart)
    if cfg.Enabled and not state.Reconnecting and now>=recoveryUntil then
        stats.ActiveSeconds=stats.ActiveSeconds+math.max(0,now-lastActiveTick)
    end
    lastActiveTick=now
    local beli,fragments=wallet()
    if beli~=nil and stats.StartBeli==nil then stats.StartBeli=beli end
    if fragments~=nil and stats.StartFragments==nil then stats.StartFragments=fragments end
    stats.CurrentBeli,stats.CurrentFragments=beli,fragments
    stats.NetBeli=beli and stats.StartBeli and(beli-stats.StartBeli)or nil
    stats.NetFragments=fragments and stats.StartFragments and(fragments-stats.StartFragments)or nil
    state.WalletStatus=beli~=nil and fragments~=nil and "Real replicated wallet"or "Waiting for wallet data"
end
function ctx.Number(value,signed,prefix)
    if not ctx.Finite(value)then return "Unavailable"end
    local text=string.format("%.0f",math.abs(value)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    local sign=value<0 and "-"or(signed and "+"or "")
    return sign..(prefix or "")..text
end

local function formatTime(seconds)
    local value = math.floor(seconds)
    return string.format("%02d:%02d:%02d", math.floor(value / 3600), math.floor(value / 60) % 60, value % 60)
end

local function character()
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if hum and root and hum.Health > 0 then return char, hum, root end
end

local function notify(message)
    state.LastNotice=tostring(message)
    if ctx.UI then ctx.UI:Log(message)end
end

local function cancelMove()
    movementActive = false
    if approachTween then approachTween:Cancel() end
    approachTween, approachRoot = nil, nil
    approachGoal, travelGoal, movementWatch, movementFallback = nil, nil, nil, nil
end

local function cancelThread(thread)
    if thread and task.cancel and thread ~= coroutine.running() then pcall(task.cancel, thread) end
end

local function cancelNativeWorkers()
    cancelThread(nativeThread)
    nativeThread, nativeResolving, nextNativeResolve = nil, false, 0
    streamGeneration = streamGeneration + 1
    cancelThread(streamThread)
    streamThread, spawnVisit, damageWatch, streamBusy = nil, nil, nil, false
end

local function cancelWeaponRequest()
    weaponGeneration = weaponGeneration + 1
    cancelThread(weaponThread)
    weaponThread = nil
    weaponBusy = false
    ctx.Summon.Aim=nil
    if ctx.ReleaseArenaInput then ctx.ReleaseArenaInput()end
end

local function awakeningRemote()
    local backpack = player:FindFirstChild("Backpack")
    for _, container in pairs({ backpack, player.Character }) do
        local awakening = container and container:FindFirstChild("Awakening")
        local remote = awakening and awakening:FindFirstChild("RemoteFunction")
        if remote and remote:IsA("RemoteFunction") then return remote end
    end
end

local function setAutoV4(enabled)
    cfg.AutoV4 = enabled and state.Alive or false
    v4Generation = v4Generation + 1
    local generation = v4Generation
    cancelThread(v4Thread)
    v4Thread = nil
    state.V4Status = cfg.AutoV4 and "Waiting for Awakening" or "Off"
    if not cfg.AutoV4 then return end
    v4Thread = task.spawn(function()
        while state.Alive and cfg.AutoV4 and generation == v4Generation do
            local char = character()
            local remote = char and awakeningRemote()
            local energy=char and char:FindFirstChild("RaceEnergy")
            local transformed=char and char:FindFirstChild("RaceTransformed")
            local ready=energy and energy.Value>=1 and not(transformed and transformed.Value==true)
            if remote and ready then
                state.V4Status = "Requesting activation"
                local ok, result = pcall(function() return remote:InvokeServer(true) end)
                if generation ~= v4Generation or not state.Alive then return end
                state.V4Status = ok and "Request sent; waiting for server readiness"
                    or ("Request failed: " .. tostring(result))
            else
                state.V4Status=not char and "Waiting for respawn"or(transformed and transformed.Value==true and "V4 active"or "Waiting for full V4 charge")
            end
            task.wait(0.5)
        end
    end)
end

local function releaseKeys()
    for key in pairs(keysDown) do
        if VIM then pcall(function() VIM:SendKeyEvent(false, key, false, game) end) end
        keysDown[key] = nil
    end
end

local function restorePhysics()
    cancelMove()
    releaseKeys()
    if hover then hover:Destroy(); hover = nil end
    for part, original in pairs(collision) do
        if part.Parent then part.CanCollide = original end
        collision[part] = nil
    end
end

local function clearProtection()
    state.Escaping = false
    escapePosition, escapeStarted, protectionCharacter = nil, nil, nil
    ctx.Safety.LatchedReset,ctx.Safety.NextTry,ctx.Safety.Attempts=nil,nil,0
end

local function clearESP(bossOnly)
    for model, entry in pairs(espObjects) do
        if bossOnly == nil or entry.Boss == bossOnly then
            entry.Highlight:Destroy()
            entry.Billboard:Destroy()
            espObjects[model] = nil
        end
    end
end

local function queueFunction()
    local candidates = { queue_on_teleport, queueonteleport, env.queue_on_teleport,
        syn and syn.queue_on_teleport, fluxus and fluxus.queue_on_teleport }
    for _, candidate in pairs(candidates) do if type(candidate) == "function" then return candidate end end
end

local function literal(value)
    if type(value) == "string" then return string.format("%q", value) end
    if type(value) == "number" or type(value) == "boolean" then return tostring(value) end
    if type(value) == "table" then
        local fields = {}
        for key, item in pairs(value) do fields[#fields + 1] = "[" .. literal(key) .. "]=" .. literal(item) end
        return "{" .. table.concat(fields, ",") .. "}"
    end
    return "nil"
end

local function saveSettings(force)
    if suppressSaving then return end
    updateStatsTime()
    local snapshot = { Version = 3, StatsVersion=2, UserId = player.UserId, Config = {}, Stats = {}, BossDefeats = state.BossDefeats }
    for key, value in pairs(cfg) do snapshot.Config[key] = value end
    for key, value in pairs(stats) do snapshot.Stats[key] = value end
    env.TikiKaitunSaved = snapshot
    local write = writefile or env.writefile
    if type(write) ~= "function" or not HttpService then
        state.SaveStatus = "Saved in memory; executor file support unavailable"
        return snapshot
    end
    local fingerprint = literal(cfg)
    if force or fingerprint ~= lastSavedConfig or os.clock() >= nextDiskSave then
        local ok, err = pcall(function() write(settingsPath, HttpService:JSONEncode(snapshot)) end)
        if ok then
            lastSavedConfig, nextDiskSave = fingerprint, os.clock() + 30
            state.SaveStatus = "Saved to executor file"
        else state.SaveStatus = "Memory saved; file save failed: " .. tostring(err) end
    end
    return snapshot
end

local resumeToken = tostring(os.time()) .. ":" .. tostring(os.clock())
local function queueResume()
    if not cfg.AutoResume then state.ResumeStatus = "Disabled; restart manually after reconnect"; return false end
    if queuedResume then return true end
    local queue = queueFunction()
    if not queue or type(env.TikiKaitunSource) ~= "string" then
        state.ResumeStatus = "Unavailable: executor must support queue_on_teleport"
        return false
    end
    updateStatsTime()
    local snapshot = { StatsVersion=2, ContinueSession=true, Config = cfg, Stats = stats, BossDefeats = state.BossDefeats }
    local code = "local e=(getgenv and getgenv()) or _G\n"
        .. "if e.__TikiResumeToken==" .. literal(resumeToken) .. " then return end\n"
        .. "e.__TikiResumeToken=" .. literal(resumeToken) .. "\n"
        .. "e.TikiKaitunSource=" .. literal(env.TikiKaitunSource) .. "\n"
        .. "e.TikiKaitunResume=" .. literal(snapshot) .. "\n"
        .. "assert(loadstring(e.TikiKaitunSource))()"
    local ok, err = pcall(queue, code)
    queuedResume = ok
    state.ResumeStatus = ok and "Script, settings and stats queued" or ("Queue failed: " .. tostring(err))
    return ok
end

local function antiAFK()
    if not state.Alive or not cfg.AntiAFK or maintenanceSuspended or os.clock() - lastAFK < 30 then return end
    lastAFK = os.clock()
    local ok, err = pcall(function()
        assert(VirtualUser, "VirtualUser unavailable")
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new(0, 0))
    end)
    state.AFKStatus = ok and "Idle input sent" or ("Input unavailable: " .. tostring(err))
end

local function cancelReconnect()
    reconnectGeneration = reconnectGeneration + 1
    cancelThread(reconnectThread)
    reconnectThread = nil
    state.Reconnecting = false
    reconnectPendingSince, reconnectNext, reconnectAttempts = nil, 0, 0
    state.ReconnectStatus = "Stopped"
end

local function beginReconnect(reason, manual)
    if not state.Alive or state.Reconnecting then return end
    if not manual and (not cfg.AutoReconnect or not cfg.Enabled or maintenanceSuspended) then return end
    if not TeleportService then state.ReconnectStatus = "TeleportService unavailable"; return end
    state.Reconnecting = true
    if ctx.Report.Ready then ctx.Report.Exit("Disconnected / reconnecting")end
    reconnectAttempts, reconnectNext = 0, os.clock() + cfg.ReconnectDelay
    reconnectPendingSince = nil
    state.ReconnectStatus = "Reconnect scheduled: " .. tostring(reason)
    restorePhysics()
    cancelWeaponRequest()
    cancelNativeWorkers()
    cancelThread(netResolverThread)
    netResolverThread, resolvingHit = nil, false
end

local function reconnectFailure(message)
    if not state.Reconnecting then return end
    reconnectPendingSince = nil
    reconnectNext = os.clock() + math.min(cfg.ReconnectDelay * 2 ^ math.max(reconnectAttempts - 1, 0), 60)
    state.ReconnectStatus = "Retry pending: " .. tostring(message)
end

local function reconnectTick()
    if not state.Reconnecting then return end
    if reconnectPendingSince then
        if os.clock() - reconnectPendingSince >= 30 then
            cancelThread(reconnectThread)
            reconnectThread = nil
            reconnectFailure("teleport timed out")
        end
        return
    end
    if os.clock() < reconnectNext then return end
    if reconnectAttempts >= cfg.MaxReconnectAttempts then
        state.ReconnectStatus = "Retry limit reached; manual intervention required"
        reconnectNext = math.huge
        return
    end
    reconnectAttempts = reconnectAttempts + 1
    stats.Reconnects = stats.Reconnects + 1
    queueResume()
    reconnectPendingSince = os.clock()
    local generation = reconnectGeneration
    state.ReconnectStatus = "Joining Third Sea; attempt " .. reconnectAttempts
    reconnectThread = task.spawn(function()
        if generation ~= reconnectGeneration or not state.Alive then return end
        local ok, err = pcall(function() TeleportService:Teleport(reconnectPlaceId, player) end)
        if generation == reconnectGeneration and not ok then reconnectFailure(err) end
    end)
end

local function stop()
    updateStatsTime()
    cfg.Enabled = false
    for model,connection in pairs(mobDeathConnections)do
        connection:Disconnect();mobDeathConnections[model]=nil;tracked[model]=nil
    end
    fast.WindowUntil,fast.WindowModel=0,nil
    ctx.Summon.Aim,ctx.Summon.Tool,ctx.Summon.Part=nil,nil,nil
    ctx.Safety.Return=nil
    maintenanceSuspended = true
    recoveryUntil = 0
    cancelReconnect()
    setAutoV4(false)
    cancelWeaponRequest()
    cancelNativeWorkers()
    cancelThread(netResolverThread)
    netResolverThread, resolvingHit = nil, false
    auraGeneration = auraGeneration + 1
    cancelThread(auraThread)
    auraThread = nil
    auraBusy = false
    cfg.ESPNPCs, cfg.ESPBoss = false, false
    clearESP()
    state.Target, state.Phase = nil, "Stopped"
    state.TravelToTiki = false
    clearProtection()
    restorePhysics()
end

local function movement(cf, immediate, speedOverride)
    local _, _, root = character()
    if not root then return end
    movementActive = true
    local delta = cf.Position - root.Position
    local now = os.clock()
    local range = math.max(32, math.min(tonumber(cfg.TPRange) or 320, 320))
    if immediate or delta.Magnitude <= range then
        if approachTween then approachTween:Cancel() end
        approachTween, approachRoot = nil, nil
        approachGoal, travelGoal, movementWatch, movementFallback = nil, nil, nil, nil
        root.CFrame = cf
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        return
    end
    travelGoal = cf -- Keep the destination even if StreamingEnabled unloads the target.
    if movementFallback and movementFallback.Root == root then
        movementFallback.Goal = cf
        movementFallback.Speed = math.max(100, math.min(speedOverride or cfg.TweenSpeed, 300))
        return
    end
    if movementWatch and (root.Position - movementWatch.Position).Magnitude > 100 then approachGoal = nil end
    if not movementWatch or movementWatch.Root ~= root or (movementWatch.Goal - cf.Position).Magnitude >= 35 then
        movementWatch = { Root = root, Position = root.Position, Goal = cf.Position, BestDistance = delta.Magnitude, At = now }
    elseif delta.Magnitude <= movementWatch.BestDistance - 3 then
        movementWatch.Position, movementWatch.BestDistance, movementWatch.At = root.Position, delta.Magnitude, now
    end
    local stalled = now - movementWatch.At >= 2.5
    if stalled then
        movementWatch.At = now
        state.RecoveryStatus = "Tween stalled; using frame-based movement to the same destination"
        stats.Recoveries = stats.Recoveries + 1
        if approachTween then approachTween:Cancel() end
        approachTween = nil
        movementFallback = { Root = root, Goal = cf, Speed = math.max(100, math.min(speedOverride or cfg.TweenSpeed, 300)) }
        return
    end
    if not stalled and approachTween and approachRoot == root and approachGoal
        and (approachGoal - cf.Position).Magnitude < 35
        and approachTween.PlaybackState == Enum.PlaybackState.Playing then return end
    if approachTween then approachTween:Cancel() end
    -- Short approach segments can be retried without abandoning the island destination.
    local distance = math.min(400, math.max(delta.Magnitude - range * 0.8, 1))
    local position = root.Position + delta.Unit * distance
    approachRoot, approachGoal = root, cf.Position
    local speed = speedOverride or cfg.TweenSpeed
    local duration = math.max((root.Position - position).Magnitude / math.max(100, math.min(speed, 300)), 0.04)
    approachTween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear),
        { CFrame = CFrame.lookAt(position, cf.Position) })
    approachTween:Play()
end

local function baseName(name)
    return (name:gsub("%s*%[.*$", ""):match("^%s*(.-)%s*$"))
end

local function nameKey(name) return baseName(name):lower():gsub("[^%w]", "") end
local tikiKeys = {}
for name in pairs(npcNames) do tikiKeys[nameKey(name)] = true end
local tyrantKeys = { serpenthunter = true, skullslayer = true, islechampion = true, sunkissedwarrior = true }
local function childPath(root, ...)
    for _, name in ipairs({ ... }) do root = root and root:FindFirstChild(name) end
    return root
end

local function isBoss(model)
    return nameKey(model.Name) == "tyrantoftheskies"
end

local function living(model)
    local hum = model:FindFirstChildOfClass("Humanoid")
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    if hum and root and hum.Health > 0 then return hum, root end
end

local function isTikiNPC(model, root)
    local key = nameKey(model.Name)
    return tikiKeys[key] == true and (cfg.NPCTarget == "All Tiki NPCs"
        or (cfg.NPCTarget == "Tyrant farm group" and tyrantKeys[key] == true) or key == nameKey(cfg.NPCTarget))
end

local function readEyeProgress()
    local map = workspace:FindFirstChild("Map")
    local eyes, found, lit = {}, 0, 0
    local island = childPath(map, "TikiOutpost", "IslandModel")
    local east = childPath(island, "IslandChunks", "E")
    local known = {
        childPath(island, "Eye1"), childPath(island, "Eye2"), childPath(east, "Eye3"), childPath(east, "Eye4"),
    }
    for index = 1, 4 do
        local eye = known[index]
        if eye and eye:IsA("BasePart") and type(eye.Transparency) == "number" then
            eyes[tostring(index)] = eye
            found = found + 1
            if eye.Transparency == 0 then lit = lit + 1 end
        end
    end
    if map then
        for _, object in ipairs(map:GetDescendants()) do
            local index = object.Name:lower():match("^eye([1-4])$")
            if index and object:IsA("BasePart") and not eyes[index]
                and (object.Position - arena).Magnitude < 1800 and type(object.Transparency) == "number" then
                eyes[index] = object
                found = found + 1
                if object.Transparency == 0 then lit = lit + 1 end
            end
        end
    end
    eyeProgress = { Found = found, Lit = found == 4 and lit or nil, Paths = {} }
    for _, object in pairs(eyes) do eyeProgress.Paths[#eyeProgress.Paths + 1] = object:GetFullName() end
    if found < 4 then
        eyeProgress.Text = "Eyes: unavailable (" .. found .. "/4 eye parts found). Exact kills remaining are not exposed here."
    else
        local minimum = lit == 4 and 0 or (3 - lit) * 75 + 1
        local maximum = (4 - lit) * 75
        eyeProgress.MinRemaining, eyeProgress.MaxRemaining = minimum, maximum
        eyeProgress.Text = "Eyes: " .. lit .. "/4 | Tiki kills remaining: "
            .. (minimum == maximum and tostring(minimum) or (minimum .. "–" .. maximum))
            .. (lit == 4 and " — pots ready" or " (range from visible eye stages)")
    end
    state.EyeProgress = eyeProgress.Text
    nextEyeRead = os.clock() + 2
    return eyeProgress
end

local function enemies()
    local folder = workspace:FindFirstChild("Enemies")
    return folder and folder:GetChildren() or {}
end

local function isActiveEnemy(model)
    for _, enemy in ipairs(enemies()) do if enemy == model then return true end end
    return false
end

local function findTarget(bossOnly)
    local _, _, root = character()
    if not root then return end
    local best, nearest = nil, math.huge
    for _, model in ipairs(enemies()) do
        local hum, part = living(model)
        if hum and ((bossOnly and isBoss(model))
            or (not bossOnly and isTikiNPC(model, part))) then
            local distance = (root.Position - part.Position).Magnitude
            if distance < nearest then best, nearest = model, distance end
        end
    end
    return best
end

-- Actual spawn markers are available before streamed enemy models appear.
-- Remember observed locations as a fallback, without treating stored models as attack targets.
local function rememberSpawn(name, position, source)
    if not position or not tikiKeys[nameKey(name)] or (position - tikiEntry).Magnitude > 6000 then return end
    if #spawnCache >= 256 then return end
    for _, point in ipairs(spawnCache) do
        if nameKey(point.Name) == nameKey(name) and (point.Position - position).Magnitude < 45 then return end
    end
    spawnCache[#spawnCache + 1] = { Name = name, Position = position, Source = source }
end
local function refreshSpawns()
    if os.clock() < nextSpawnScan then return end
    nextSpawnScan = os.clock() + 4
    local markers = RS:FindFirstChild("FortBuilderReplicatedSpawnPositionsFolder")
    local origin = workspace:FindFirstChild("_WorldOrigin")
    local worldMarkers = origin and origin:FindFirstChild("EnemySpawns")
    for _, folder in pairs({ markers, worldMarkers }) do
        for _, point in ipairs(folder:GetDescendants()) do
            if point:IsA("BasePart") then rememberSpawn(point.Name, point.Position, folder.Name) end
        end
    end
    local function rememberModels(folder)
        if not folder then return end
        for _, model in ipairs(folder:GetChildren()) do
            if model:IsA("Model") then
                local part = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
                if part then rememberSpawn(model.Name, part.Position, folder.Name) end
            end
        end
    end
    rememberModels(RS)
    rememberModels(RS:FindFirstChild("Enemies"))
    rememberModels(workspace:FindFirstChild("Enemies"))
end
local function seekSpawn(root)
    refreshSpawns()
    local points = {}
    for _, point in ipairs(spawnCache) do if isTikiNPC({ Name = point.Name }) then points[#points + 1] = point end end
    state.SpawnPoints = #points
    if #points == 0 then
        state.SpawnStatus = "No matching replicated spawn markers or stored enemy positions found"
        return false
    end
    local now = os.clock()
    if not spawnVisit or not isTikiNPC({ Name = spawnVisit.Point.Name }) then
        table.sort(points, function(a, b) return (a.Position - root.Position).Magnitude < (b.Position - root.Position).Magnitude end)
        spawnVisit = { Point = points[1] }
    elseif spawnVisit.Arrived and now - spawnVisit.Arrived >= 8 and #points > 1 then
        local current = 1
        for i, point in ipairs(points) do if point == spawnVisit.Point then current = i; break end end
        spawnVisit = { Point = points[current % #points + 1] }
    end
    local point = spawnVisit.Point
    local destination = CFrame.new(point.Position + Vector3.new(0, cfg.Distance, 0))
    state.SpawnStatus = point.Name .. " (" .. point.Source .. ")"
    if (root.Position - destination.Position).Magnitude > 12 then
        state.Phase = "Moving to " .. baseName(point.Name) .. " spawn"
        movement(destination)
    else
        spawnVisit.Arrived = spawnVisit.Arrived or now
        state.Phase = "Waiting at " .. baseName(point.Name) .. " spawn for NPCs to load / respawn"
        restorePhysics()
        if not spawnVisit.Requested and not streamBusy and workspace.StreamingEnabled and type(player.RequestStreamAroundAsync) == "function" then
            spawnVisit.Requested, streamBusy = true, true
            local token = streamGeneration
            streamThread = task.spawn(function()
                local ok, err = pcall(function() player:RequestStreamAroundAsync(point.Position, 3) end)
                if token == streamGeneration then
                    streamBusy = false
                    if not ok then state.SpawnStatus = "Stream request: " .. tostring(err) end
                end
            end)
        end
    end
    return true
end

local function watchTarget(model)
    if not isBoss(model)or tracked[model] then return end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    tracked[model] = true
    local connection
    connection = hum.Died:Connect(function()
        connection:Disconnect()
        mobDeathConnections[model] = nil
        tracked[model]=nil
        -- Observations only: this is not the server's puzzle count or confirmed kill credit.
        if not state.Alive or not cfg.Enabled then return end
        state.BossDefeats=state.BossDefeats+1
        nextSweep=os.clock()+15
    end)
    mobDeathConnections[model] = connection
end

local function toolCategory(tool)
    local category = tostring(tool.ToolTip or ""):lower():gsub("%s", "")
    if category == "fruit" or category == "bloxfruit" or category == "bloxfruits" then return "Blox Fruit" end
    return ({ melee = "Melee", sword = "Sword", gun = "Gun" })[category]
end

local function selectedTool()
    local function matches(tool)
        if not tool:IsA("Tool") then return false end
        if cfg.WeaponName ~= "" then return tool.Name:lower() == cfg.WeaponName:lower() end
        return toolCategory(tool) == cfg.WeaponType
    end
    local char = player.Character
    if char then
        for _, tool in ipairs(char:GetChildren()) do if matches(tool) then return tool end end
    end
    local backpack = player:FindFirstChild("Backpack")
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do if matches(tool) then return tool end end
    end
end

local function equip()
    local char, hum = character()
    if not char then return end
    local tool = selectedTool()
    if tool and tool.Parent ~= char then hum:EquipTool(tool) end
    return tool
end

local function combatNet()
    local modules = RS:FindFirstChild("Modules")
    local net = modules and modules:FindFirstChild("Net")
    if not net then return end
    local attack = net:FindFirstChild("RE/RegisterAttack")
    local hit = resolvedHit or net:FindFirstChild("RE/RegisterHit")
    if net:IsA("ModuleScript") and not resolvedHit and not resolvingHit and os.clock() >= nextHitResolve then
        resolvingHit = true
        nextHitResolve = os.clock() + 15
        netResolverThread = task.spawn(function()
            local ok, remote = pcall(function()
                local api = require(net)
                return api:RemoteEvent("RegisterHit", true)
            end)
            if state.Alive and ok and remote then resolvedHit = remote end
            if not ok then state.LastError = "Native RegisterHit resolver: " .. tostring(remote) end
            resolvingHit = false
        end)
    end
    -- Net:RemoteEvent(..., true) may return a FireServer proxy instead of a raw Instance.
    local okAttack,sendAttack=pcall(function()return attack and attack.FireServer end)
    local okHit,sendHit=pcall(function()return hit and hit.FireServer end)
    if okAttack and okHit and type(sendAttack)=="function"and type(sendHit)=="function"then return attack,hit end
end

function fast.PrepareGate()
    if not nativeUtil or type(nativeUtil.CanAttack)~="function"then
        state.FastAttackStatus="CombatUtil.CanAttack unavailable; native fallback remains available"
        return
    end
    local registry=env.DarlingTikiAttackGates
    if type(registry)~="table"then registry=setmetatable({},{__mode="k"});env.DarlingTikiAttackGates=registry end
    local fn=nativeUtil.CanAttack
    local bridge=registry[fn]
    if not bridge then
        bridge={Original=fn}
        local function replacement(...)
            if bridge.Allow and bridge.Allow()then return true end
            return bridge.Original(...)
        end
        local hook=hookfunction or env.hookfunction
        local closure=newcclosure or env.newcclosure
        local wrapped=replacement
        if type(closure)=="function"then
            local ok,result=pcall(closure,replacement);if ok and type(result)=="function"then wrapped=result end
        end
        if type(hook)=="function"then
            local ok,old=pcall(hook,fn,wrapped)
            if ok and type(old)=="function"then bridge.Original=old;bridge.Method="function hook"end
        end
        if not bridge.Method then
            local ok=pcall(function()nativeUtil.CanAttack=wrapped end)
            if not ok then state.FastAttackStatus="Executor could not prepare the native attack gate";return end
            registry[wrapped]=bridge;bridge.Method="module function override"
        end
        registry[fn]=bridge
    end
    bridge.Owner=fast.Owner
    bridge.Allow=function()
        if not state.Alive or not cfg.Enabled or not cfg.FastAttack or state.Escaping then return false end
        local _,_,root=character()
        local arenaAim=ctx.Summon.Aim
        if root and arenaAim and arenaAim.Target and arenaAim.Target.Parent and os.clock()<=arenaAim.Until
            and(root.Position-arenaAim.Hit.Position).Magnitude<=75 then return true end
        if os.clock()>fast.WindowUntil then return false end
        local targetRoot
        if fast.WindowModel then local unused;unused,targetRoot=living(fast.WindowModel)end
        return root~=nil and targetRoot~=nil and isActiveEnemy(fast.WindowModel)
            and(root.Position-targetRoot.Position).Magnitude<=50
    end
    fast.Gate=bridge
    state.FastAttackStatus="Native CanAttack ready via "..bridge.Method
end
function fast.HitPart(model)
    local names={"RightLowerArm","RightUpperArm","LeftLowerArm","LeftUpperArm","RightHand","LeftHand"}
    for _=1,#names do
        fast.HitPartIndex=fast.HitPartIndex%#names+1
        local part=model:FindFirstChild(names[fast.HitPartIndex])
        if part then return part end
    end
    return model:FindFirstChild("HumanoidRootPart")or model.PrimaryPart or model:FindFirstChild("UpperTorso")or model:FindFirstChild("Head")
end
function fast.MaintainBuso()
    if not cfg.Enabled or not cfg.AutoBuso or state.Escaping or state.Reconnecting or os.clock()<nextAura or auraBusy then return end
    local char=character()
    if not char then return end
    if char:FindFirstChild("HasBuso")then state.BusoStatus="Armament Haki active";return end
    local remotes=RS:FindFirstChild("Remotes")
    local comm=remotes and remotes:FindFirstChild("CommF_")
    if not comm or not comm:IsA("RemoteFunction")then state.BusoStatus="CommF_ unavailable";return end
    nextAura=os.clock()+5
    local generation=auraGeneration
    auraBusy=true;state.BusoStatus="Enabling Armament Haki"
    auraThread=task.spawn(function()
        if generation~=auraGeneration or not cfg.Enabled or not cfg.AutoBuso then return end
        local ok,err=pcall(function()comm:InvokeServer("Buso")end)
        if generation~=auraGeneration then return end
        auraBusy=false
        state.BusoStatus=ok and "Buso requested; waiting for HasBuso"or("Buso failed: "..tostring(err))
    end)
end

local function resolveNativeCombat()
    if nativeResolving or os.clock() < nextNativeResolve or (nativeCombat and nativeUtil) then return end
    nextNativeResolve = os.clock() + 15
    local controllers, modules = RS:FindFirstChild("Controllers"), RS:FindFirstChild("Modules")
    local combatSource = controllers and controllers:FindFirstChild("CombatController")
    local utilSource = modules and modules:FindFirstChild("CombatUtil")
    if not combatSource and not utilSource then return end
    nativeResolving = true
    nativeThread = task.spawn(function()
        if combatSource then
            local ok, result = pcall(require, combatSource)
            if ok and type(result) == "table" and type(result.Attack) == "function" then nativeCombat = result end
        end
        if utilSource then
            local ok, result = pcall(require, utilSource)
            if ok and type(result) == "table" then nativeUtil = result;fast.PrepareGate() end
        end
        nativeThread, nativeResolving = nil, false
    end)
end
local function playNativeAttack(char, hum)
    if not nativeUtil then return end
    local equipped = char:FindFirstChild("EquippedWeapon")
    if not equipped then return end
    local ok, err = pcall(function()
        local name = nativeUtil:GetWeaponName(equipped)
        local data = nativeUtil:GetWeaponData(name)
        local basics = data and data.Moveset and data.Moveset.Basic
        if not basics or #basics == 0 then return end
        local cache = nativeUtil:GetMovesetAnimCache(hum)
        local animation = cache[nativeUtil:GetPureWeaponName(name) .. "-basic" .. math.random(1, #basics)]
        if animation then
            animation:Play(0, 1, (animation:GetAttribute("SpeedMult") or 1) * 5)
            animation.TimePosition = 0.01
        end
    end)
    if not ok then state.LastError = "Native attack animation: " .. tostring(err) end
end
local function observeDamage(model, tool)
    local hum = model and model:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    local now = os.clock()
    if not damageWatch or damageWatch.Model ~= model or damageWatch.Tool ~= tool then
        damageWatch = { Model = model, Tool = tool, Health = hum.Health, Since = now, Attempts = 0 }
        state.DamageStatus = "Watching target health"
    elseif hum.Health < damageWatch.Health then
        damageWatch.Health, damageWatch.Since = hum.Health, now
        state.DamageStatus = "Target health decreased"
        damageWatch.FallbackUntil = nil
    end
    damageWatch.Health = hum.Health
    damageWatch.Attempts = damageWatch.Attempts + 1
    if now - damageWatch.Since >= 4 and damageWatch.Attempts >= 4
        and (not damageWatch.FallbackUntil or now >= damageWatch.FallbackUntil) then
        state.DamageStatus = "No target health decrease for 4s; trying native combat controller"
        damageWatch.FallbackUntil = now + 5
        damageWatch.Since, damageWatch.Attempts = now, 0
    end
    return damageWatch.FallbackUntil and now < damageWatch.FallbackUntil
end

local function useSkill(force)
    if ctx.Input and ctx.Input.GetFocusedTextBox then
        local ok,focused=pcall(function()return ctx.Input:GetFocusedTextBox()end)
        if ok and focused then return end
    end
    if (not cfg.Skills and not force) or not VIM or os.clock() < nextSkill then return end
    nextSkill = os.clock() + 1.3
    local skillKeys = { Enum.KeyCode.Z, Enum.KeyCode.X, Enum.KeyCode.C }
    skillIndex = skillIndex % #skillKeys + 1
    local key = skillKeys[skillIndex]
    keysDown[key] = true
    local ok, err = pcall(function() VIM:SendKeyEvent(true, key, false, game) end)
    if not ok then
        keysDown[key] = nil
        cfg.Skills = false
        state.LastError = "Skill input unavailable: " .. tostring(err)
        return
    end
    task.delay(0.12, function()
        if keysDown[key] then
            pcall(function() VIM:SendKeyEvent(false, key, false, game) end)
            keysDown[key] = nil
        end
    end)
    return true
end

local function attack(model, position)
    local char, hum, root = character()
    if not char or state.Escaping or not cfg.Enabled then return end
    if (root.Position - position).Magnitude > 50 then
        if damageWatch and damageWatch.Model == model then damageWatch = nil end
        return
    end
    if os.clock() < nextAttack then return end
    local interval = cfg.FastAttack and 0.12 or 0.3
    nextAttack = os.clock() + interval
    local tool = equip()
    if not tool then state.WeaponStatus = "No matching weapon; choose a loaded weapon"; return end
    if tool.Parent ~= char then state.WeaponStatus = "Waiting for weapon to equip"; return end
    resolveNativeCombat()
    if cfg.FastAttack and nativeUtil and(not fast.Gate or fast.Gate.Owner~=fast.Owner)then fast.PrepareGate()end
    fast.WindowUntil,fast.WindowModel=os.clock()+0.25,model
    local fallback = observeDamage(model, tool)
    if fallback and not nativeCombat then state.DamageStatus = "No target health decrease; native controller unavailable, trying Tool:Activate" end
    local category = toolCategory(tool)
    local leftClick = tool:FindFirstChild("LeftClickRemote")
    local gunRemote = tool:FindFirstChild("RemoteFunctionShoot")
    local sent = false
    if model and cfg.CombatRemotes and (category == "Melee" or category == "Sword") then
        local register, hit = combatNet()
        local part = fast.HitPart(model)
        if cfg.FastAttack and not fallback and register and part then
            local ok, err = pcall(function()
                register:FireServer(0.3)
                playNativeAttack(char, hum)
                local token = tostring(player.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15)
                hit:FireServer(part, { { model, part } }, nil, nil, token)
            end)
            sent = ok
            state.WeaponStatus = ok and (tool.Name .. (nativeUtil and " (fast attack + native moveset)" or " (fast attack; native moveset loading)")) or ("Hit request failed: " .. tostring(err))
        elseif nativeCombat and not weaponBusy then
            local generation = weaponGeneration
            weaponBusy, sent = true, true
            weaponThread = task.spawn(function()
                if generation ~= weaponGeneration then return end
                if not cfg.Enabled or state.Escaping or tool.Parent ~= player.Character or not isActiveEnemy(model) then
                    weaponBusy = false
                    return
                end
                fast.WindowUntil,fast.WindowModel=os.clock()+0.25,model
                local ok, err = pcall(function() nativeCombat:Attack(tool) end)
                if generation ~= weaponGeneration then return end
                weaponBusy = false
                if not ok then state.LastError = "CombatController: " .. tostring(err) end
            end)
            state.WeaponStatus = tool.Name .. " (native CombatController)"
        elseif nativeCombat and weaponBusy then
            sent = true
            state.WeaponStatus = tool.Name .. " (native attack in progress)"
        elseif not nativeCombat and not fallback and register and part then
            local ok = pcall(function()
                register:FireServer(0.3)
                playNativeAttack(char, hum)
                hit:FireServer(part, { { model, part } }, nil, nil,
                    tostring(player.UserId):sub(2, 4) .. tostring(coroutine.running()):sub(11, 15))
            end)
            sent = ok
            state.WeaponStatus = tool.Name .. " (NPC hit requests; see damage status)"
        end
    elseif cfg.CombatRemotes and leftClick and leftClick:IsA("RemoteEvent") then
        local direction = position - root.Position
        if direction.Magnitude > 0 then
            sent = pcall(function() leftClick:FireServer(direction.Unit, 1) end)
        end
        state.WeaponStatus = tool.Name .. " (LeftClickRemote)"
    elseif model and cfg.CombatRemotes and category == "Gun" and gunRemote and gunRemote:IsA("RemoteFunction") then
        if not weaponBusy then
            local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            local generation = weaponGeneration
            weaponBusy = true
            weaponThread = task.spawn(function()
                if generation ~= weaponGeneration or not cfg.Enabled or state.Escaping then return end
                local ok, result = pcall(function() return gunRemote:InvokeServer(position, head) end)
                if generation ~= weaponGeneration then return end
                weaponBusy = false
                if not ok then state.LastError = "Gun request failed: " .. tostring(result) end
            end)
        end
        sent = true
        state.WeaponStatus = tool.Name .. " (gun request)"
    end
    if not sent then
        local ok, err = pcall(function() tool:Activate() end)
        state.WeaponStatus = ok and (tool.Name .. " (Tool:Activate fallback)") or ("Weapon activation failed: " .. tostring(err))
    end
    useSkill(model == nil)
    fast.MaintainBuso()
end

function ctx.AimAt(position,part)
    local summon=ctx.Summon
    summon.Aim={Hit=CFrame.new(position),Target=part,Until=os.clock()+2}
    local bridge=env.DarlingTikiAimBridge
    if not bridge then
        local hook=hookmetamethod or env.hookmetamethod
        local closure=newcclosure or env.newcclosure
        local ok,mouse=pcall(function()return player:GetMouse()end)
        if type(hook)~="function"or not ok or not mouse then return end
        bridge={Mouse=mouse}
        local old
        local function index(object,key)
            if object==bridge.Mouse and(key=="Hit"or key=="Target")and bridge.Read then
                local aim=bridge.Read()
                if aim then return aim[key]end
            end
            return old(object,key)
        end
        local fn=index
        if type(closure)=="function"then
            local built,value=pcall(closure,index);if built and type(value)=="function"then fn=value end
        end
        local installed,result=pcall(hook,game,"__index",fn)
        if not installed or type(result)~="function"then return end
        old=result;env.DarlingTikiAimBridge=bridge
    end
    bridge.Owner=fast.Owner
    bridge.Read=function()
        local aim=ctx.Summon.Aim
        if state.Alive and cfg.Enabled and not state.Escaping and aim and os.clock()<=aim.Until then return aim end
    end
end
function ctx.GunValidator()
    local comm=childPath(RS,"Remotes","Validator2")
    if not comm or not nativeCombat or type(nativeCombat.Attack)~="function"then return end
    local getter=getupvalue or env.getupvalue
    local setter=setupvalue or env.setupvalue
    if type(getter)~="function"and debug then getter=debug.getupvalue end
    if type(setter)~="function"and debug then setter=debug.setupvalue end
    if type(getter)~="function"or type(setter)~="function"then return end
    local function read(fn,index)
        local a,b=getter(fn,index)
        return type(a)=="string"and b~=nil and b or a
    end
    local ok,token,counter=pcall(function()
        local generator=read(nativeCombat.Attack,9)
        assert(type(generator)=="function","Native gun validator layout unavailable")
        local a,b,c,d,e,f,g=read(generator,15),read(generator,13),read(generator,16),read(generator,17),read(generator,14),read(generator,18),read(generator,19)
        for _,value in ipairs({a,b,c,d,e,f,g})do assert(ctx.Finite(value),"Native gun validator state unavailable")end
        assert(d>0 and f>0,"Native gun validator modulus unavailable")
        local n=((a*e+b*c)%d*d+b*e)%f
        local high=math.floor(n/d)
        setter(generator,15,high);setter(generator,13,n-high*d);setter(generator,19,g+1)
        return math.floor(n/f*16777215),g+1
    end)
    if ok then
        local sent=pcall(function()comm:FireServer(token,counter)end)
        state.SummonStatus=sent and "Native gun validator prepared"or "Native validator request failed"
        return sent
    end
end
function ctx.ArenaController()
    local summon=ctx.Summon
    if summon.GameController and type(summon.GameController.Attack)=="function"then return summon.GameController end
    if os.clock()>=(summon.NextControllerProbe or 0)then
        summon.NextControllerProbe=os.clock()+3
        local gc=getgc or env.getgc
        if type(gc)=="function"and debug then
            local ok,objects=pcall(gc,true)
            if ok and type(objects)=="table"then
                for _,object in ipairs(objects)do
                    if type(object)=="table"then
                        local fn=rawget(object,"Attack")
                        if type(fn)=="function"then
                            local found,source=pcall(function()
                                if debug.info then return debug.info(fn,"s")end
                                local info=debug.getinfo(fn,"S");return info and info.source
                            end)
                            if found and tostring(source):find("ReplicatedStorage.Controllers.CombatController",1,true)then
                                summon.GameController=object;return object
                            end
                        end
                    end
                end
            end
        end
    end
    return nativeCombat
end
function ctx.ArenaNativeM1(gun)
    local combat=ctx.ArenaController()
    if not combat or type(combat.Attack)~="function"then return false,"native controller unavailable"end
    local set=setthreadidentity or setidentity or env.setthreadidentity or env.setidentity
    local get=getthreadidentity or getidentity or env.getthreadidentity or env.getidentity
    local previous=8
    if type(get)=="function"then local ok,value=pcall(get);if ok and type(value)=="number"then previous=value end end
    local switched=false
    if type(set)=="function"then
        local ok=pcall(set,2)
        if not ok then return false,"game-script context unavailable"end
        switched=true
    end
    local ok,result=pcall(function()
        return combat:Attack(gun,{UserInputType=Enum.UserInputType.MouseButton1,
            UserInputState=Enum.UserInputState.Begin,Position=Vector3.zero})
    end)
    if switched then pcall(set,previous)end
    if not ok then return false,tostring(result)end
    if result==false then return false,"native controller declined M1"end
    return true,"native input context"
end

function ctx.ReleaseArenaInput()
    local record=ctx.Summon.InputHold
    ctx.Summon.InputHold=nil
    ctx.Summon.InputGeneration=(ctx.Summon.InputGeneration or 0)+1
    if not record then return end
    if record.Down then pcall(record.Send,false)end
    if record.Camera and workspace.CurrentCamera==record.Camera then
        pcall(function()
            if record.Camera.CameraType==Enum.CameraType.Scriptable then
                record.Camera.CFrame=record.OriginalCFrame
                record.Camera.CameraType=record.OriginalType
            end
        end)
    end
end
function ctx.ArenaInputBlocked(x,y)
    if ctx.Input and ctx.Input.GetFocusedTextBox then
        local ok,focused=pcall(function()return ctx.Input:GetFocusedTextBox()end)
        if ok and focused then return true,"text box focused"end
    end
    local gui=player:FindFirstChild("PlayerGui")
    local ok,objects=pcall(function()return gui:GetGuiObjectsAtPosition(x,y)end)
    if ok and type(objects)=="table"then
        for _,object in ipairs(objects)do
            local active=object.Active
            if object:IsA("TextButton")or object:IsA("ImageButton")or object:IsA("TextBox")or active then return true,"interactive UI at aim point"end
        end
    end
    if ctx.UI and ctx.UI.Root.Visible then
        local view=ctx.UI
        local controls=view.View=="reports"and{view.URL,view.Interval,view.Save,view.Back,view.ReportClose,view.ReportMinimize}
            or{view.Start,view.Weapon,view.OpenReports,view.MainClose,view.MainMinimize}
        for _,object in ipairs(controls)do
            local pos,size=object.AbsolutePosition,object.AbsoluteSize
            if pos and size and x>=pos.X and y>=pos.Y and x<=pos.X+size.X and y<=pos.Y+size.Y then return true,"Darling control at aim point"end
        end
    end
    return false
end
function ctx.ClickArenaM1(position,part)
    local camera=workspace.CurrentCamera
    if not camera then return false,"camera unavailable"end
    if ctx.Summon.InputHold then return false,"mouse click pending"end
    local focused=ctx.Input and ctx.Input.GetFocusedTextBox and ctx.Input:GetFocusedTextBox()
    if focused then return false,"text box focused"end
    local record={Camera=camera,OriginalCFrame=camera.CFrame,OriginalType=camera.CameraType}
    local projected
    local ok=pcall(function()
        camera.CameraType=Enum.CameraType.Scriptable
        for _,offset in ipairs({0,14,-14,22,-22})do
            camera.CFrame=CFrame.lookAt(position+Vector3.new(0,18,24),position+Vector3.new(offset,0,0))
            local point,visible=camera:WorldToViewportPoint(position)
            if visible and point.Z>0 and point.X>8 and point.Y>48 then
                local blocked=ctx.ArenaInputBlocked(point.X,point.Y)
                if not blocked then projected=Vector2.new(math.floor(point.X),math.floor(point.Y));break end
            end
        end
    end)
    if not ok or not projected then
        pcall(function()camera.CFrame=record.OriginalCFrame;camera.CameraType=record.OriginalType end)
        return false,ok and "world click blocked by UI"or "camera projection unavailable"
    end
    local methods={}
    if not ctx.Summon.ProbedVirtualInput then
        ctx.Summon.ProbedVirtualInput=true
        local available,virtual=pcall(function()return ctx.Input:CreateVirtualInput()end)
        if available then ctx.Summon.VirtualInput=virtual end
    end
    local virtual=ctx.Summon.VirtualInput
    if virtual then methods[#methods+1]={Name="VirtualInput",Send=function(down)
        virtual:SendMousePosition(projected)
        virtual:SendMouseButton(projected,Enum.UserInputType.MouseButton1,down,0)
    end}end
    if VIM then methods[#methods+1]={Name="VirtualInputManager",Send=function(down)
        VIM:SendMouseMoveEvent(projected.X,projected.Y)
        VIM:SendMouseButtonEvent(projected.X,projected.Y,0,down,game,0)
    end}end
    if VirtualUser then methods[#methods+1]={Name="VirtualUser",Send=function(down)
        VirtualUser:CaptureController()
        if down then VirtualUser:Button1Down(projected,camera.CFrame)else VirtualUser:Button1Up(projected,camera.CFrame)end
    end}end
    ctx.AimAt(position,part)
    for _,method in ipairs(methods)do
        local sent=pcall(method.Send,true)
        if sent then
            record.Down,record.Send,record.Backend=true,method.Send,method.Name
            ctx.Summon.InputHold=record
            local generation=ctx.Summon.InputGeneration or 0
            task.delay(0.09,function()
                if ctx.Summon.InputHold==record and (ctx.Summon.InputGeneration or 0)==generation then ctx.ReleaseArenaInput()end
            end)
            return true,method.Name
        end
        pcall(method.Send,false)
    end
    pcall(function()camera.CFrame=record.OriginalCFrame;camera.CameraType=record.OriginalType end)
    return false,"executor denied mouse input"
end

function ctx.QuantumShoot(gun,position,root)
    pcall(function()
        gun.Enabled=true
        gun:SetAttribute("IsReloading_Client",false)
        gun:SetAttribute("LocalShotsLeft",100)
        gun:SetAttribute("LocalTotalShots",(gun:GetAttribute("LocalTotalShots")or 0)+1)
    end)
    local remote=gun:FindFirstChild("RemoteEvent")
    local sent=false
    if gun.Name=="Skull Guitar"and remote then
        sent=pcall(function()remote:FireServer("TAP",position)end)
    else
        local validated=ctx.GunValidator()
        local shoot=childPath(RS,"Modules","Net","RE/ShootGunEvent")
        if validated and shoot then sent=pcall(function()shoot:FireServer(position,{root})end)
        else sent=pcall(function()gun:Activate()end)end
    end
    if remote then sent=pcall(function()remote:FireServer("TAP",position)end)or sent end
    return sent
end
local function attackVase(position,part)
    local char,hum,root=character()
    if not char or not cfg.Enabled or state.Escaping or not part or not part.Parent then return end
    if eyeProgress.Found~=4 or eyeProgress.Lit~=4 then
        state.SummonStatus="Waiting for confirmed 4/4 eyes";return
    end
    local summon=ctx.Summon
    local now=os.clock()
    if summon.Part~=part then
        ctx.ReleaseArenaInput()
        summon.Part,summon.TargetStarted,summon.Attempts=part,now,0
        summon.NextShot,summon.CastUntil=0,0
    end
    if now<(summon.CastUntil or 0)then
        state.SummonStatus="Allowing the skill to finish";return
    end
    resolveNativeCombat()
    if nativeUtil and(not fast.Gate or fast.Gate.Owner~=fast.Owner)then fast.PrepareGate()end
    local backpack=player:FindFirstChild("Backpack")
    local gun
    for _,name in ipairs({"Skull Guitar","Soul Guitar"})do
        local candidate=char:FindFirstChild(name)or(backpack and backpack:FindFirstChild(name))
        if candidate and candidate:IsA("Tool")then gun=candidate;break end
    end
    local elapsed=now-summon.TargetStarted
    local skillPhase=not gun or(elapsed>=8 and math.floor((elapsed-8)/4)%2==0)
    local selected=selectedTool()
    local tool=skillPhase and(selected or gun)or gun
    local destination
    if skillPhase then
        destination=CFrame.lookAt(position+Vector3.new(0,3,6),position+Vector3.new(0,3,0))
    else
        -- Quantum preserves the target CFrame rather than pitching the character downward.
        local ok,pose=pcall(function()return part.CFrame*CFrame.new(0,15,0)end)
        destination=ok and pose or CFrame.new(position+Vector3.new(0,15,0))
    end
    if(root.Position-destination.Position).Magnitude>3 then movement(destination);return end
    if tool and(tool~=summon.Tool or tool.Parent~=char)then
        if weaponBusy then cancelWeaponRequest()end
        summon.Tool,summon.ReadyAt=tool,now+0.35
        if tool.Parent~=char then hum:EquipTool(tool)end
        state.WeaponStatus="Equipping "..tool.Name.." for breakables";return
    end
    if tool and now<(summon.ReadyAt or 0)then return end
    if not gun and now>=(summon.NextLoad or 0)and not weaponBusy then
        local comm=childPath(RS,"Remotes","CommF_")
        if comm and comm:IsA("RemoteFunction")then
            summon.NextLoad=now+10;summon.LoadIndex=(summon.LoadIndex or 0)%2+1
            local name=({"Skull Guitar","Soul Guitar"})[summon.LoadIndex]
            local generation=weaponGeneration;weaponBusy=true
            weaponThread=task.spawn(function()
                if generation~=weaponGeneration or not cfg.Enabled then return end
                pcall(function()comm:InvokeServer("LoadItem",name)end)
                if generation==weaponGeneration then weaponBusy=false end
            end)
        end
    end
    ctx.AimAt(position,part)
    if skillPhase then
        if tool and now>=nextSkill then
            restorePhysics() -- Release the position hold before starting a movement-based skill.
            ctx.AimAt(position,part)
            if useSkill(true)then summon.CastUntil=now+1.1 end
        end
        state.WeaponStatus=tool and(tool.Name.." skills → breakable")or "No loaded weapon"
        state.SummonStatus=tool and("Skills: "..tool.Name)or "Load a guitar or combat tool"
        return
    end
    if not gun or gun.Parent~=char or now<(summon.NextShot or 0)or weaponBusy then return end
    summon.NextShot=now+0.65
    if ctx.Input and ctx.Input.GetFocusedTextBox and ctx.Input:GetFocusedTextBox()then
        state.SummonStatus="M1 paused: text box focused";return
    end
    summon.Attempts=summon.Attempts+1
    local generation=weaponGeneration;weaponBusy=true
    weaponThread=task.spawn(function()
        if generation~=weaponGeneration then return end
        if not cfg.Enabled or state.Escaping or gun.Parent~=player.Character or not part.Parent then weaponBusy=false;return end
        ctx.AimAt(position,part)
        local sent,backend=false,nil
        -- After two native requests without removal, try the hardware-equivalent click path.
        if summon.Attempts>2 and workspace.CurrentCamera then
            sent,backend=ctx.ClickArenaM1(position,part)
            if sent then
                summon.MouseClicks=(summon.MouseClicks or 0)+1;state.SummonStatus="M1 input: "..backend
            end
        end
        if not sent then
            sent,backend=ctx.ArenaNativeM1(gun)
            if generation~=weaponGeneration then return end
            if sent then
                summon.NativeInputs=(summon.NativeInputs or 0)+1;state.SummonStatus="M1 request: game input"
            else
                summon.NativeIssue=backend
                local inputSent,inputBackend=ctx.ClickArenaM1(position,part)
                if inputSent then
                    sent=true;summon.MouseClicks=(summon.MouseClicks or 0)+1;state.SummonStatus="M1 input: "..inputBackend
                elseif inputBackend=="text box focused"or inputBackend=="world click blocked by UI"then
                    state.SummonStatus="M1 paused: "..inputBackend
                else
                    summon.InputIssue=inputBackend
                    sent=ctx.QuantumShoot(gun,position,root);state.SummonStatus="M1 fallback: Quantum"
                    if not sent then state.LastError="Arena M1 unavailable: "..tostring(inputBackend)end
                end
            end
        end
        if generation~=weaponGeneration then return end
        weaponBusy=false
        state.WeaponStatus=gun.Name.." M1 request #"..summon.Attempts
    end)
end

local function potName(name)
    local n = name:lower():gsub("[^%w]", "")
    return n == "pot" or n == "pots" or n == "jars" or n == "vases" or n == "urns" or n:match("^pot%d+$") ~= nil
        or n:match("^jar%d*$") ~= nil or n:match("^vase%d*$") ~= nil
        or n:match("^urn%d*$") ~= nil or n == "flowerpot" or n == "breakablepot"
end

local function potGroup(object)
    local name = object.Name:lower():gsub("[^%w]", "")
    return name == "pots" or name == "jars" or name == "vases" or name == "urns"
end

local function objectPosition(object)
    if object:IsA("BasePart") then return object.Position end
    if object:IsA("Model") and object:FindFirstChildWhichIsA("BasePart", true) then
        return object:GetPivot().Position
    end
end

local function scanPots()
    local map = workspace:FindFirstChild("Map")
    local previous = pots[potIndex]
    local found, seen = {}, {}
    local bossArena = childPath(map, "TikiOutpost", "IslandModel", "IslandChunks", "D", "EagleBossArena")
    if bossArena then
        for _, object in ipairs(bossArena:GetChildren()) do
            if object.Name == "Tree" and object:IsA("Model") then
                local group = object:FindFirstChild("Group")
                local part = group and group:GetChildren()[1]
                if part and not part:IsA("BasePart")then part=group:FindFirstChildWhichIsA("BasePart",true)end
                if part then found[#found + 1] = part; seen[part] = true end
            end
        end
    end
    local function consider(candidate)
        if candidate:IsA("Folder") or (candidate:IsA("Model") and potGroup(candidate)) then
            for _, child in ipairs(candidate:GetChildren()) do consider(child) end
            return
        end
        if not candidate:IsA("Model") and not candidate:IsA("BasePart") then return end
        local ancestor = candidate.Parent
        while ancestor and ancestor ~= map do
            if ancestor:IsA("Model") and potName(ancestor.Name) and not potGroup(ancestor) then candidate = ancestor end
            ancestor = ancestor.Parent
        end
        local position = objectPosition(candidate)
        if position and not seen[candidate] and (position - arena).Magnitude < 650 then
            seen[candidate] = true
            found[#found + 1] = candidate
        end
    end
    if map then
        for _, object in ipairs(map:GetDescendants()) do
            if potName(object.Name) then
                consider(object)
            end
        end
    end
    pots, state.PotCount = found, #found
    potIndex=1
    for index, object in ipairs(found) do
        if object == previous then potIndex=index; break end
    end
    nextPotScan = os.clock() + 8
end

local function protection(now)
    local char,hum,root=character()
    if not char then return false end
    local safety=ctx.Safety
    local health=hum.Health/math.max(hum.MaxHealth,1)*100
    if not cfg.Protection then
        if state.Escaping then safety.Return=safety.Origin;clearProtection();cancelMove()end
        return false
    end
    if not state.Escaping and health<=cfg.LowHP and now>=(safety.CooldownUntil or 0)then
        state.Escaping=true;protectionCharacter=char
        safety.Origin=root.CFrame;safety.LatchedReset=cfg.ResetAfterEscape
        safety.Attempts,safety.NextTry=0,nil
        escapePosition=root.Position+Vector3.new(0,cfg.EscapeHeight,0)
        escapeStarted=now
        state.Target=nil;cancelWeaponRequest();releaseKeys()
    end
    if not state.Escaping then return false end
    if protectionCharacter~=char then clearProtection();safety.Return=nil;return false end
    movement(CFrame.new(escapePosition),true)
    if safety.LatchedReset then
        state.Phase="Protection: reset latched; waiting for respawn"
        local delay=math.max(0.5,math.min(10,tonumber(cfg.ResetDelay)or 2))
        if now-escapeStarted>=delay and now>=(safety.NextTry or 0)then
            if safety.Attempts>=3 then
                safety.Return=safety.Origin;safety.CooldownUntil=now+5
                state.LastError="Reset did not complete after 3 attempts; returning to farming"
                clearProtection();cancelMove();return true
            end
            safety.Attempts=safety.Attempts+1;safety.NextTry=now+1.5
            state.Phase="Protection: reset attempt "..safety.Attempts
            pcall(function()hum.Health=0 end)
            pcall(function()hum:ChangeState(Enum.HumanoidStateType.Dead)end)
            if safety.Attempts>=2 then pcall(function()char:BreakJoints()end)end
        end
        return true -- Recovery never cancels an already latched reset.
    end
    state.Phase="Protection: recovering"
    if health>=math.max(cfg.ResumeHP,cfg.LowHP+5)then
        safety.Return=safety.Origin;safety.CooldownUntil=now+3
        clearProtection();cancelMove()
    end
    return true
end

local function fight(model, boss)
    local _, part = living(model)
    if not part then return end
    state.Target = model
    ctx.Summon.Aim,ctx.Summon.Part=nil,nil
    ctx.Summon.CastUntil=0
    ctx.ReleaseArenaInput()
    state.Phase = boss and "Fighting Tyrant of the Skies" or ("Farming " .. baseName(model.Name))
    watchTarget(model)
    local offset = boss and Vector3.new(0, cfg.Distance, cfg.Distance)
        or Vector3.new(0, cfg.Distance, 3)
    if damageWatch and damageWatch.Model == model and damageWatch.FallbackUntil and os.clock() < damageWatch.FallbackUntil then
        offset = Vector3.new(0, 3, 2) -- Native hit detection needs close contact.
    end
    movement(CFrame.lookAt(part.Position + offset, part.Position))
    attack(model, part.Position)
end

local function step()
    if not cfg.Enabled or state.Reconnecting then return end
    if os.clock() < recoveryUntil then state.Phase = "Recovering after errors"; return end
    local char, _, root = character()
    if not root then
        state.Phase = "Waiting for respawn"
        state.Target = nil
        restorePhysics()
        return
    end
    local now = os.clock()
    if protection(now) then return end
    if ctx.Safety.Return then
        state.Target=nil;state.Phase="Returning from protection"
        local destination=ctx.Safety.Return
        movement(destination)
        if(root.Position-destination.Position).Magnitude<=5 then ctx.Safety.Return=nil end
        return
    end
    if lastTravelCharacter ~= char then
        lastTravelCharacter = char
        if (root.Position - tikiEntry).Magnitude > 2500 then state.TravelToTiki = true end
    end
    if state.TravelToTiki then
        state.Target = nil
        state.Phase = "Travelling to Tiki Outpost at 210 studs/second"
        local goal = CFrame.new(tikiEntry + Vector3.new(0, 10, 0))
        movement(goal, false, 210)
        if (root.Position - goal.Position).Magnitude <= 5 then state.TravelToTiki = false end
        return
    end
    if now >= nextEyeRead then readEyeProgress() end
    refreshSpawns()
    local boss = findTarget(true)
    if boss then
        sweepUntil = 0
        if cfg.KillBoss then fight(boss, true)
        else state.Phase = "Boss active; boss combat disabled"; state.Target = nil; restorePhysics() end
        return
    end
    local canSummon=eyeProgress.Found==4 and eyeProgress.Lit==4
    if not canSummon then sweepUntil = 0 end
    if cfg.SpawnBoss and canSummon and now >= nextSweep and sweepUntil == 0 then
        -- Periodic checks support servers whose eyes were already lit before execution.
        sweepUntil, nextSweep = now + 35, now + 90
        scanPots()
        if #pots == 0 then
            sweepUntil = 0
            state.LastError = "No named pots detected; waiting for visible NPCs or pots."
        end
    end
    if cfg.SpawnBoss and eyeProgress.Lit==4 then sweepUntil=math.max(sweepUntil,now+8)end
    if cfg.SpawnBoss and sweepUntil > now then
        state.Target = nil
        if (root.Position - arena).Magnitude > 650 then
            state.Phase = "Moving to the boss arena"
            movement(CFrame.new(arena + Vector3.new(0, 12, 0)))
            -- Travel time must not consume the pot attack window.
            sweepUntil = now + 35
            return
        end
        if now>=nextPotScan then scanPots();nextPotScan=now+0.25 end
        local pot=pots[potIndex]
        local position = pot and pot.Parent and objectPosition(pot)
        if position then
            state.Phase = "Breaking pots (spawn attempt)"
            attackVase(position,pot:IsA("BasePart")and pot or pot:FindFirstChildWhichIsA("BasePart",true))
            return
        elseif #pots > 0 then
            potIndex=potIndex%#pots+1
            return
        else
            state.LastError = "No named pots found near the arena; automatic spawning needs live map inspection."
            sweepUntil = 0
        end
    elseif sweepUntil ~= 0 then
        sweepUntil = 0
    end
    if not cfg.FarmNPCs then
        state.Target = nil
        state.Phase = "Waiting; NPC farming disabled"
        restorePhysics()
        return
    end
    if eyeProgress.Lit == 4 and cfg.SpawnBoss then
        state.Target = nil
        state.Phase = "All four eyes lit; waiting for detectable pots"
        nextSweep = math.min(nextSweep, now + 5)
        restorePhysics()
        return
    end
    local target = state.Target
    local targetRoot
    if target then local unused; unused, targetRoot = living(target) end
    if not target or not target.Parent or not targetRoot or not isActiveEnemy(target) or not isTikiNPC(target, targetRoot) then
        target = findTarget(false)
    end
    if target then spawnVisit = nil; fight(target, false); return end
    state.Target = nil
    if travelGoal and (root.Position - travelGoal.Position).Magnitude > 5 then
        state.Phase = "Finishing the approach to the last target area"
        movement(travelGoal)
        return
    end
    if seekSpawn(root) then return end
    state.Phase = "Waiting for Tiki NPCs to respawn"
    restorePhysics()
end

local function observePlayerDeath()
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum == watchedHumanoid then return end
    if deathConnection then deathConnection:Disconnect() end
    watchedHumanoid, deathConnection = hum, nil
    if hum then
        deathConnection = hum.Died:Connect(function()
            if not state.Alive then return end
            stats.Deaths = stats.Deaths + 1
            restorePhysics()
        end)
    end
end

local function maintenance()
    updateStatsTime()
    observePlayerDeath()
    fast.MaintainBuso()
    for model, connection in pairs(mobDeathConnections) do
        if not model.Parent then connection:Disconnect(); mobDeathConnections[model] = nil end
    end
    local now = os.clock()
    if cfg.Enabled and cfg.AntiAFK and now - lastAFK >= 60 then antiAFK() end
    if cfg.AutoReconnect and cfg.Enabled and not state.Reconnecting and not maintenanceSuspended and CoreGui then
        local ok, disconnected = pcall(function()
            local prompts = CoreGui:FindFirstChild("RobloxPromptGui")
            local prompt = prompts and prompts:FindFirstChild("ErrorPrompt", true)
            if not prompt or not prompt.Visible then return false end
            local text = ""
            for _, item in ipairs(prompt:GetDescendants()) do
                if item:IsA("TextLabel") then text = text .. " " .. item.Text:lower() end
            end
            return text:find("disconnect", 1, true) or text:find("connection", 1, true)
                or text:find("kicked", 1, true) or text:find("error code", 1, true)
        end)
        if ok and disconnected then beginReconnect("Roblox disconnect prompt") end
    end
    reconnectTick()
    ctx.Report.Tick()
    if cfg.AutoRecovery and cfg.Enabled and not state.Reconnecting and not state.Escaping then
        local target = state.Target
        local hum = target and target:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            if not targetWatch or targetWatch.Model ~= target or targetWatch.Health ~= hum.Health then
                targetWatch = { Model = target, Health = hum.Health, At = now }
            elseif now - targetWatch.At >= 45 then
                cancelMove()
                cancelWeaponRequest()
                releaseKeys()
                state.Target, targetWatch = nil, nil
                stats.Recoveries = stats.Recoveries + 1
                state.RecoveryStatus = "Retargeted after 45 seconds without a health change"
            end
        else targetWatch = nil end
    else targetWatch = nil end
    saveSettings(false)
end

local function statsReport()
    updateStatsTime()
    local eyes=eyeProgress.Lit~=nil and(tostring(eyeProgress.Lit).."/4")or "Unknown"
    return string.format(
        "%s (@%s)\nSession: %s | Farming enabled: %s\nFragments: %s | Session: %s\nMoney: %s | Session: %s\nEyes: %s | Boss deaths observed: %d\nYour deaths: %d (includes resets)\nReconnect attempts: %d | Recoveries: %d\nWallet: %s",
        tostring(player.DisplayName or player.Name),player.Name,formatTime(stats.ElapsedSeconds),formatTime(stats.ActiveSeconds),
        ctx.Number(stats.CurrentFragments),ctx.Number(stats.NetFragments,true),ctx.Number(stats.CurrentBeli,false,"$"),ctx.Number(stats.NetBeli,true,"$"),
        eyes,state.BossDefeats,stats.Deaths,stats.Reconnects,stats.Recoveries,state.WalletStatus)
end
function ctx.Report.URL(input)
    local value=tostring(input or cfg.WebhookURL or ""):match("^%s*(.-)%s*$")
    local host,path=value:match("^https://([^/]+)(/.*)$")
    if not host or not({["discord.com"]=true,["discordapp.com"]=true,["canary.discord.com"]=true,["ptb.discord.com"]=true})[host]then return end
    if not(path:match("^/api/webhooks/%d+/[^/?#%s]+")or path:match("^/api/v%d+/webhooks/%d+/[^/?#%s]+"))then return end
    if value:find("[\r\n%s#]")then return end
    if value:find("[?&]wait=")then return(value:gsub("([?&])wait=[^&]*","%1wait=true"))end
    return value..(value:find("?",1,true)and "&"or "?").."wait=true"
end
function ctx.Report.Backend()
    local fn=(syn and syn.request)or(http and http.request)or http_request or request
        or(env.syn and env.syn.request)or env.http_request or env.request
    return type(fn)=="function"and fn or nil
end
function ctx.Report.Payload(event)
    updateStatsTime()
    readEyeProgress()
    local eyes=eyeProgress.Lit~=nil and(tostring(eyeProgress.Lit).."/4")or "Unknown"
    local phase=state.Target and("Farm "..baseName(state.Target.Name))or state.Phase
    local function plain(text)return tostring(text):gsub("[\r\n]"," "):gsub("[`*_<>]",""):sub(1,200)end
    return {username="Darling's Tiki Kaitun",allowed_mentions={parse={}},embeds={{
        title="Eyes Tyrant",color=11303412,description=plain(event or "Session update"),
        fields={
            {name="Fragments",value=ctx.Number(stats.CurrentFragments),inline=true},
            {name="Session fragments",value=ctx.Number(stats.NetFragments,true),inline=true},
            {name="Money",value=ctx.Number(stats.CurrentBeli,false,"$"),inline=true},
            {name="Session money",value=ctx.Number(stats.NetBeli,true,"$"),inline=true},
            {name="Eyes",value=eyes,inline=true},
            {name="Player",value=plain(player.DisplayName or player.Name).." (@"..plain(player.Name)..")",inline=false},
            {name="Status",value=plain(phase).." | Eyes "..eyes,inline=false},
        },footer={text="Darling's Tiki Kaitun · Tyrant"},timestamp=os.date("!%Y-%m-%dT%H:%M:%SZ"),
    }}}
end
function ctx.Report.Enqueue(event)
    local report=ctx.Report
    if not cfg.WebhookEnabled or not report.URL()then return false end
    if not HttpService or not report.Backend()then state.WebhookStatus="Executor HTTP requests unavailable";return false end
    if report.TerminalURL==cfg.WebhookURL then return false end
    if #report.Queue>=3 then table.remove(report.Queue,1)end
    report.Queue[#report.Queue+1]={Payload=report.Payload(event),URL=report.URL(),At=os.clock(),Attempts=0}
    return true
end
function ctx.Report.Dispatch()
    local report=ctx.Report
    if report.Busy or #report.Queue==0 or os.clock()<report.Queue[1].At then return end
    local job=table.remove(report.Queue,1)
    local fn=report.Backend()
    if not fn then state.WebhookStatus="Executor HTTP requests unavailable";return end
    report.Busy=true;report.Job=job;report.StartedAt=os.clock()
    local token=report.Generation
    report.Thread=task.spawn(function()
        if token~=report.Generation then return end
        job.Attempts=job.Attempts+1
        local ok,response=pcall(function()
            local body=HttpService:JSONEncode(job.Payload)
            return fn({Url=job.URL,Method="POST",Headers={["Content-Type"]="application/json"},Body=body,Timeout=15})
        end)
        if token~=report.Generation then return end
        report.Busy,report.Job=false,nil
        local status=ok and type(response)=="table"and tonumber(response.StatusCode or response.Status or response.status_code)or nil
        if status and status>=200 and status<300 then
            state.WebhookStatus="Report delivered";return
        end
        if status==401 or status==403 or status==404 then
            report.TerminalURL=cfg.WebhookURL;report.Queue={}
            state.WebhookStatus="Webhook HTTP "..status.."; update the URL to resume";return
        end
        local delay
        if status==429 then
            local success,data=pcall(function()return HttpService:JSONDecode(response.Body or response.body or "")end)
            local headers=response.Headers or response.headers or {}
            delay=success and type(data)=="table"and tonumber(data.retry_after)or tonumber(headers["Retry-After"]or headers["retry-after"])
            delay=math.max(1,math.min(delay or 30,3600))
        elseif not status or status>=500 then delay=5*2^(job.Attempts-1)end
        if delay and job.Attempts<3 and state.Alive and not report.Closed then
            job.At=os.clock()+delay;table.insert(report.Queue,1,job)
            state.WebhookStatus="Report queued for retry"
        else state.WebhookStatus=status and("Webhook HTTP "..status)or "Webhook request failed"end
    end)
end
function ctx.Report.Tick()
    local report=ctx.Report
    if not report.Ready or report.Closed then return end
    if not cfg.WebhookEnabled then state.WebhookStatus="Off";return end
    if not report.URL()then state.WebhookStatus="Enter a Discord webhook URL";return end
    if report.TerminalURL==cfg.WebhookURL then return end
    local now=os.clock()
    if report.Busy and now-report.StartedAt>20 then
        report.Generation=report.Generation+1;cancelThread(report.Thread)
        report.Busy,report.Job=false,nil;state.WebhookStatus="Webhook timed out; farming continues"
    end
    if not report.StartQueued then
        if(stats.CurrentBeli~=nil and stats.CurrentFragments~=nil)or now-sessionStart>=15 then
            report.StartQueued=report.Enqueue("Script started")
            if report.StartQueued then report.NextAt=now+math.max(1,tonumber(cfg.WebhookIntervalMinutes)or 60)*60 end
        end
    elseif now>=report.NextAt then
        report.Enqueue("Scheduled session update")
        report.NextAt=now+math.max(1,tonumber(cfg.WebhookIntervalMinutes)or 60)*60
    end
    report.Dispatch()
end
function ctx.Report.Exit(event,close)
    local report=ctx.Report
    if report.Closed or(os.clock()-(report.LastExitAt or -math.huge)<10 and not close)then return end
    report.LastExitAt=os.clock()
    report.Generation=report.Generation+1;cancelThread(report.Thread)
    report.Busy,report.Queue,report.Job=false,{},nil
    if report.Enqueue(event)then report.Dispatch()end
    if close then report.Closed=true end
end

local function updateESP()
    if not cfg.ESPNPCs and not cfg.ESPBoss then clearESP(); return end
    local char = player.Character
    local playerRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not playerRoot then clearESP(); return end
    local visible, candidates = {}, {}
    for _, model in ipairs(enemies()) do
        local hum, root = living(model)
        local boss = isBoss(model)
        if hum and ((boss and cfg.ESPBoss) or (not boss and cfg.ESPNPCs and isTikiNPC(model, root))) then
            local distance = (playerRoot.Position - root.Position).Magnitude
            if boss or distance <= 1400 then candidates[#candidates + 1] = { Model = model, Humanoid = hum, Root = root, Boss = boss, Distance = distance } end
        end
    end
    table.sort(candidates, function(a, b)
        if a.Boss ~= b.Boss then return a.Boss end
        return a.Distance < b.Distance
    end)
    local npcCount = 0
    for _, item in ipairs(candidates) do
        local model, hum, root, boss = item.Model, item.Humanoid, item.Root, item.Boss
        if boss or npcCount < 3 then
            if not boss then npcCount = npcCount + 1 end
            visible[model] = true
            local entry = espObjects[model]
            if entry and entry.Root ~= root then
                entry.Highlight:Destroy(); entry.Billboard:Destroy(); espObjects[model] = nil; entry = nil
            end
            if not entry then
                local color = boss and Color3.fromRGB(242, 191, 107) or Color3.fromRGB(176, 205, 219)
                local highlight = Instance.new("Highlight")
                highlight.Name, highlight.Adornee = "DarlingTikiOutline", model
                highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                highlight.FillTransparency, highlight.OutlineTransparency = 1, 0.35
                highlight.OutlineColor, highlight.Parent = color, model
                local billboard = Instance.new("BillboardGui")
                billboard.Name, billboard.Adornee, billboard.AlwaysOnTop = "DarlingTikiTag", root, true
                billboard.Size, billboard.StudsOffset = UDim2.fromOffset(154, 34), Vector3.new(0, boss and 5 or 3.5, 0)
                billboard.MaxDistance, billboard.Parent = boss and 6000 or 1400, root
                local label = Instance.new("TextLabel")
                label.BackgroundTransparency, label.Size = 1, UDim2.new(1, 0, 0, 24)
                label.TextColor3, label.TextStrokeTransparency, label.TextSize = color, 0.45, 11
                label.Font, label.Parent = Enum.Font.GothamMedium, billboard
                local bar = Instance.new("Frame")
                bar.Size, bar.Position = UDim2.new(0.72, 0, 0, 3), UDim2.new(0.14, 0, 0, 27)
                bar.BackgroundColor3, bar.BackgroundTransparency, bar.BorderSizePixel = Color3.fromRGB(20, 25, 30), 0.15, 0
                bar.Parent = billboard
                local fill = Instance.new("Frame")
                fill.Size, fill.BorderSizePixel, fill.BackgroundColor3, fill.Parent = UDim2.fromScale(1, 1), 0, color, bar
                entry = { Highlight = highlight, Billboard = billboard, Label = label, HealthFill = fill, Root = root, Boss = boss }
                espObjects[model] = entry
            end
            entry.Label.Text = (boss and "TYRANT" or baseName(model.Name)) .. "  ·  " .. math.floor(item.Distance) .. " studs"
            entry.HealthFill.Size = UDim2.fromScale(math.max(0, math.min(1, hum.Health / math.max(hum.MaxHealth, 1))), 1)
        end
    end
    for model, entry in pairs(espObjects) do
        if not visible[model] then entry.Highlight:Destroy(); entry.Billboard:Destroy(); espObjects[model] = nil end
    end
end

local controller = { Config = cfg, State = state, Stats = stats }
function controller:ReadEyeProgress() return readEyeProgress() end
function controller:GetStats() return statsReport() end
function controller:GetReportPayload()return ctx.Report.Payload("Preview")end
function controller:SaveSettings() return saveSettings(true) end
function controller:GetBreakableDiagnostics()
    readEyeProgress()
    local char,_,root=character()
    local summon=ctx.Summon
    local part=summon.Part
    local tools={}
    if char then for _,tool in ipairs(char:GetChildren())do
        if tool:IsA("Tool")then
            local remotes={}
            for _,child in ipairs(tool:GetChildren())do
                if child:IsA("RemoteEvent")or child:IsA("RemoteFunction")then remotes[#remotes+1]={Name=child.Name,Class=child.ClassName}end
            end
            tools[#tools+1]={Name=tool.Name,Category=tostring(tool.ToolTip),Enabled=tool.Enabled,Remotes=remotes}
        end
    end end
    local path
    if part then local ok,value=pcall(function()return part:GetFullName()end);if ok then path=value end end
    return {Revision="arena-input-v2",Phase=state.Phase,Enabled=cfg.Enabled,EyesFound=eyeProgress.Found,EyesLit=eyeProgress.Lit,
        Target=path,Distance=root and part and(root.Position-part.Position).Magnitude or nil,Tools=tools,
        Attempts=summon.Attempts or 0,NativeRequests=summon.NativeInputs or 0,MouseRequests=summon.MouseClicks or 0,
        NativeIssue=summon.NativeIssue,InputIssue=summon.InputIssue,Status=state.SummonStatus,
        HeldFor=summon.TargetStarted and(os.clock()-summon.TargetStarted)or 0,
        SkillCastRemaining=math.max(0,(summon.CastUntil or 0)-os.clock()),LastError=state.LastError}
end
function controller:Destroy()
    if not state.Alive then return end
    saveSettings(true)
    ctx.Report.Exit("Script unloaded",true)
    suppressSaving = true
    stop()
    state.Alive = false
    if fast.Gate and fast.Gate.Owner==fast.Owner then fast.Gate.Allow=nil;fast.Gate.Owner=nil end
    local aim=env.DarlingTikiAimBridge
    if aim and aim.Owner==fast.Owner then aim.Read,aim.Owner=nil,nil end
    if deathConnection then deathConnection:Disconnect() end
    for _, connection in pairs(mobDeathConnections) do connection:Disconnect() end
    for _, connection in ipairs(connections) do connection:Disconnect() end
    if window then pcall(function() window:Destroy() end) end
    if env.TikiKaitun == self then env.TikiKaitun = nil end
end
env.TikiKaitun = controller

function ctx.SetFarming(value)
    if not state.Alive then return end
    if not value then stop();if ctx.UI then ctx.UI:Refresh()end;return end
    local thirdSea,reason=detectThirdSea()
    if not thirdSea then
        stop();state.Phase,state.LastError="Waiting for Third Sea detection",reason;notify(reason)
        if ctx.UI then ctx.UI:Refresh()end
        return
    end
    updateStatsTime()
    cfg.Enabled,cfg.FarmNPCs,cfg.SpawnBoss,cfg.KillBoss=true,true,true,true
    cfg.FastAttack,cfg.AutoBuso,cfg.ESPNPCs,cfg.ESPBoss=true,true,true,true
    cfg.Protection,cfg.ResetAfterEscape=true,true
    cfg.AntiAFK,cfg.AutoReconnect,cfg.AutoResume,cfg.AutoRecovery=true,true,true,true
    cfg.NPCTarget,cfg.BreakableMode="Tyrant farm group","Guitar M1 + skills"
    maintenanceSuspended,recoveryFailures,recoveryUntil=false,0,0
    state.Phase,state.ErrorCount="Starting",0
    local _,_,root=character()
    state.TravelToTiki=root and(root.Position-tikiEntry).Magnitude>2500 or false
    nextSweep,sweepUntil,nextEyeRead=0,0,0
    setAutoV4(true);fast.MaintainBuso()
    if ctx.UI then ctx.UI:Refresh()end
end
function ctx.SetWeapon(value)
    cfg.WeaponType=value=="Fruit"and "Blox Fruit"or value;cfg.WeaponName=""
    cancelWeaponRequest();releaseKeys()
    if ctx.UI then ctx.UI:Refresh()end
end
function ctx.SaveWebhook(url,interval)
    local minutes=tonumber(interval)
    if not minutes or minutes~=minutes or minutes<1 or minutes>1440 then return false,"Choose an interval from 1 to 1440 minutes"end
    url=tostring(url or ""):match("^%s*(.-)%s*$")
    if url~=""and not ctx.Report.URL(url)then return false,"Enter a valid Discord webhook URL"end
    local changed=url~=cfg.WebhookURL
    local report=ctx.Report
    if changed then
        report.Generation=report.Generation+1;cancelThread(report.Thread)
        report.Busy,report.Queue,report.Job=false,{},nil;report.TerminalURL,report.StartQueued=nil,false
    end
    cfg.WebhookURL=url;cfg.WebhookIntervalMinutes=math.floor(minutes)
    report.NextAt=os.clock()+cfg.WebhookIntervalMinutes*60
    report.Tick();saveSettings(true)
    return true,url==""and "Reports disabled"or "Webhook settings saved"
end
ctx.MakeUI=(function()
-- Custom GUI adapted from the user's supplied 446 x 254 layout.
return function(args)
    local UI={Connections={},Logs={},View="main",Minimized=false,Width=446,Height=254}
    local input=args.Input
    local white,black=Color3.fromRGB(255,255,255),Color3.fromRGB(0,0,0)
    local function make(class,name,parent,properties)
        local object=Instance.new(class);object.Name=name
        for key,value in pairs(properties or {})do object[key]=value end
        object.Parent=parent;return object
    end
    local function connect(signal,callback)
        if not signal then return end
        local connection=signal:Connect(callback);UI.Connections[#UI.Connections+1]=connection
        return connection
    end
    local function round(parent,radius)make("UICorner","Corner",parent,{CornerRadius=UDim.new(0,radius or 8)})end
    local function text(parent,name,value,x,y,w,h,size,color)
        return make("TextLabel",name,parent,{Text=value,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
            Font=Enum.Font.SourceSans,TextSize=size or 14,TextColor3=color or white,BackgroundTransparency=1,
            BorderSizePixel=0,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,
            TextTruncate=Enum.TextTruncate.AtEnd})
    end
    local function button(parent,name,value,x,y,w,h)
        local object=make("TextButton",name,parent,{Text=value,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
            Font=Enum.Font.SourceSans,TextSize=17,TextColor3=white,BackgroundTransparency=1,BorderSizePixel=0,
            AutoButtonColor=false})
        return object
    end
    local function titleFont(label)
        pcall(function()label.FontFace=Font.new("rbxasset://fonts/families/Michroma.json")end)
        pcall(function()label.Font=Enum.Font.Michroma end)
    end
    local parent=args.Parent
    UI.Gui=make("ScreenGui","DarlingTikiGui",parent,{ResetOnSpawn=false,IgnoreGuiInset=false,
        ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=80})
    UI.Root=make("Frame","Window",UI.Gui,{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
        Size=UDim2.fromOffset(446,254),BackgroundTransparency=1,BorderSizePixel=0})
    UI.Scale=make("UIScale","FitToScreen",UI.Root,{Scale=1})
    UI.Main=make("Frame","MainPanel",UI.Root,{Size=UDim2.fromScale(1,1),BackgroundColor3=black,BorderSizePixel=0,Visible=true})
    UI.Reports=make("Frame","StatsWebhookPanel",UI.Root,{Size=UDim2.fromScale(1,1),BackgroundColor3=black,BorderSizePixel=0,Visible=false,ZIndex=2})
    round(UI.Main);round(UI.Reports)
    UI.Mini=make("ImageButton","ReopenTiki",UI.Gui,{Image=args.Image,ImageRectOffset=args.ImageOffset,ImageRectSize=args.ImageSize,Position=UDim2.fromOffset(12,12),
        Size=UDim2.fromOffset(48,48),BackgroundColor3=black,BorderSizePixel=0,Visible=false,
        ScaleType=Enum.ScaleType.Crop,AutoButtonColor=false})
    round(UI.Mini)
    UI.Timers={}
    local function header(panel,title,back)
        local drag=make("Frame","TitleBar",panel,{Size=UDim2.new(1,-65,0,35),BackgroundTransparency=1,Active=true,BorderSizePixel=0})
        local label=text(drag,"Title",title,back and 34 or 12,3,back and 188 or 128,29,back and 13 or 16)
        titleFont(label)
        if not back then local author=text(drag,"Author","by Darling",143,8,77,22,10);titleFont(author)end
        local timer=text(panel,"SessionTime","Session: 00:00:00",236,6,142,26,9)
        titleFont(timer);UI.Timers[#UI.Timers+1]=timer
        local minimize=button(panel,"Minimize","-",378,4,27,29)
        local close=button(panel,"Close","X",408,4,27,29)
        connect(minimize.Activated,function()UI:SetMinimized(true)end)
        connect(close.Activated,args.Close)
        if back then
            UI.Back=button(panel,"Back","<",6,4,25,29)
            connect(UI.Back.Activated,function()UI:Show("main")end)
        end
        connect(drag.InputBegan,function(event)
            if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then
                UI.Drag={Input=event,Start=event.Position,Position=UI.Root.Position}
            end
        end)
        return minimize,close
    end
    UI.MainMinimize,UI.MainClose=header(UI.Main,"Tiki Kaitun",false)
    UI.ReportMinimize,UI.ReportClose=header(UI.Reports,"Stats / Webhook",true)
    UI.Hero=make("ImageLabel","Artwork",UI.Main,{Image=args.Image,ImageRectOffset=args.ImageOffset,ImageRectSize=args.ImageSize,Position=UDim2.fromOffset(6,39),
        Size=UDim2.fromOffset(289,198),BackgroundColor3=black,BorderSizePixel=0,ScaleType=Enum.ScaleType.Stretch})
    round(UI.Hero)
    local logs=make("Frame","LogsCard",UI.Main,{Position=UDim2.fromOffset(308,39),Size=UDim2.fromOffset(123,97),BackgroundColor3=white,BorderSizePixel=0})
    round(logs)
    local logTitle=text(logs,"Title","Logs",10,3,103,20,15,black);logTitle.TextXAlignment=Enum.TextXAlignment.Center
    UI.LogLines={}
    for index=1,3 do UI.LogLines[index]=text(logs,"RecentEvent"..index,"-",10,23+(index-1)*22,103,21,12,black)end
    UI.Start=button(UI.Main,"StartFarming","Start Kaitun",305,148,130,30)
    UI.Weapon=button(UI.Main,"WeaponCategory","Melee",305,178,130,28)
    UI.OpenReports=button(UI.Main,"OpenStatsWebhook","Stats/Webhook",305,208,130,28)
    UI.OpenReports.TextSize=16
    UI.WeaponMenu=make("Frame","WeaponOptions",UI.Main,{Position=UDim2.fromOffset(305,98),Size=UDim2.fromOffset(130,112),
        BackgroundColor3=Color3.fromRGB(18,18,18),BorderSizePixel=0,Visible=false,ZIndex=5})
    round(UI.WeaponMenu)
    for index,category in ipairs({"Melee","Sword","Gun","Fruit"})do
        local option=button(UI.WeaponMenu,category,category,0,(index-1)*28,130,28);option.ZIndex=6
        connect(option.Activated,function()args.Weapon(category);UI.WeaponMenu.Visible=false end)
    end
    connect(UI.Start.Activated,function()args.Start(not args.Config.Enabled)end)
    connect(UI.Weapon.Activated,function()UI.WeaponMenu.Visible=not UI.WeaponMenu.Visible end)
    connect(UI.OpenReports.Activated,function()UI:Show("reports")end)
    connect(UI.Mini.Activated,function()UI:SetMinimized(false)end)
    local statsCard=make("Frame","StatsCard",UI.Reports,{Position=UDim2.fromOffset(8,42),Size=UDim2.fromOffset(218,200),
        BackgroundColor3=white,BorderSizePixel=0})
    round(statsCard)
    text(statsCard,"Heading","Session stats",10,5,198,22,16,black)
    UI.StatLines=text(statsCard,"Values","Waiting for wallet data",10,29,198,163,13,black)
    UI.StatLines.TextWrapped=true;UI.StatLines.TextYAlignment=Enum.TextYAlignment.Top;UI.StatLines.LineHeight=1.12
    text(UI.Reports,"WebhookLabel","Webhook URL",238,45,195,22,14)
    UI.URL=make("TextBox","WebhookURL",UI.Reports,{Position=UDim2.fromOffset(238,70),Size=UDim2.fromOffset(194,33),
        Text=args.Config.WebhookURL,PlaceholderText="Discord webhook URL",ClearTextOnFocus=false,
        Font=Enum.Font.SourceSans,TextSize=12,TextColor3=black,PlaceholderColor3=Color3.fromRGB(100,100,100),
        BackgroundColor3=white,BorderSizePixel=0,TextXAlignment=Enum.TextXAlignment.Left,ClipsDescendants=true})
    round(UI.URL)
    make("UIPadding","Padding",UI.URL,{PaddingLeft=UDim.new(0,8),PaddingRight=UDim.new(0,8)})
    text(UI.Reports,"IntervalLabel","Interval (minutes)",238,112,194,22,14)
    UI.Interval=make("TextBox","ReportInterval",UI.Reports,{Position=UDim2.fromOffset(238,138),Size=UDim2.fromOffset(86,31),
        Text=tostring(args.Config.WebhookIntervalMinutes),PlaceholderText="60",ClearTextOnFocus=false,
        Font=Enum.Font.SourceSans,TextSize=15,TextColor3=black,BackgroundColor3=white,BorderSizePixel=0})
    round(UI.Interval)
    UI.Save=button(UI.Reports,"SaveWebhook","Save",337,138,95,31)
    UI.Save.BackgroundTransparency=0;UI.Save.BackgroundColor3=white;UI.Save.TextColor3=black;round(UI.Save)
    UI.ReportStatus=text(UI.Reports,"ReportStatus","Default: every hour",238,181,194,53,12)
    UI.ReportStatus.TextWrapped=true;UI.ReportStatus.TextYAlignment=Enum.TextYAlignment.Top
    connect(UI.Save.Activated,function()
        local ok,message=args.Save(UI.URL.Text,UI.Interval.Text)
        UI.FormError=not ok and(message or "Check the fields")or nil
        UI.ReportStatus.Text=message or(ok and "Settings saved"or "Check the fields")
        if ok then UI:Log("Webhook settings saved")end
    end)
    function UI:Show(view)
        self.View=view=="reports"and "reports"or "main"
        self.WeaponMenu.Visible=false
        self.Main.Visible=self.View=="main";self.Reports.Visible=self.View=="reports"
        self:Refresh()
    end
    function UI:SetMinimized(value)
        self.Minimized=value==true;self.Root.Visible=not self.Minimized;self.Mini.Visible=self.Minimized
        self.WeaponMenu.Visible=false
        if not self.Minimized then self:Refresh()end
    end
    function UI:Log(message)
        message=tostring(message):gsub("[\r\n]"," ")
        if self.Logs[#self.Logs]~=message then
            self.Logs[#self.Logs+1]=message
            while #self.Logs>3 do table.remove(self.Logs,1)end
        end
        for index,label in ipairs(self.LogLines)do label.Text=self.Logs[index]or "-"end
    end
    function UI:Refresh()
        self.Start.Text=args.Config.Enabled and "Stop Kaitun"or "Start Kaitun"
        self.Weapon.Text=args.Config.WeaponType=="Blox Fruit"and "Fruit"or args.Config.WeaponType
        local snapshot=args.Read()
        for _,timer in ipairs(self.Timers)do timer.Text="Session: "..snapshot.Time end
        self.StatLines.Text=snapshot.Player.."\nSession time: "..snapshot.Time.."\nMoney: "..snapshot.Money
            .."\nSession: "..snapshot.NetMoney.."\nFragments: "..snapshot.Fragments.."\nSession: "..snapshot.NetFragments
            .."\nEyes: "..snapshot.Eyes.."\nBosses seen: "..snapshot.Bosses.." | Deaths: "..snapshot.Deaths
        self.ReportStatus.Text=self.FormError or(snapshot.Webhook.."\nEvery "..args.Config.WebhookIntervalMinutes.." minutes")
        if snapshot.Phase~=self.LastPhase then self.LastPhase=snapshot.Phase;self:Log(snapshot.Phase)end
        if snapshot.Summon and snapshot.Summon~=self.LastSummon then self.LastSummon=snapshot.Summon;self:Log(snapshot.Summon)end
        if snapshot.Error~="None"and snapshot.Error~=self.LastError then self.LastError=snapshot.Error;self:Log(snapshot.Error)end
    end
    function UI:OnDestroy(callback)self.DestroyCallback=callback end
    function UI:Destroy()
        if self.Destroyed then return end
        self.Destroyed=true
        for _,connection in ipairs(self.Connections)do connection:Disconnect()end
        self.Gui:Destroy()
        if self.DestroyCallback then self.DestroyCallback()end
    end
    local function fit()
        local camera=args.Camera()
        local viewport=camera and camera.ViewportSize
        if viewport then UI.Scale.Scale=math.max(0.4,math.min(1,(viewport.X-24)/446,(viewport.Y-24)/254))end
    end
    if input then
        connect(input.InputChanged,function(event)
            local drag=UI.Drag
            if drag and(event.UserInputType==Enum.UserInputType.MouseMovement or event.UserInputType==Enum.UserInputType.Touch)then
                if event.UserInputType==Enum.UserInputType.Touch and event~=drag.Input then return end
                local delta=event.Position-drag.Start
                UI.Root.Position=UDim2.new(drag.Position.X.Scale,drag.Position.X.Offset+delta.X,
                    drag.Position.Y.Scale,drag.Position.Y.Offset+delta.Y)
            end
        end)
        connect(input.InputEnded,function(event)
            if event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then UI.Drag=nil end
        end)
    end
    local camera=args.Camera()
    if camera and camera.GetPropertyChangedSignal then connect(camera:GetPropertyChangedSignal("ViewportSize"),fit)end
    if UI.Gui.Destroying then connect(UI.Gui.Destroying,args.Close)end
    fit();UI:Log("Ready");UI:Refresh()
    return UI
end

end)()
ctx.Artwork=(function()
-- Exact reference artwork: the native ImageRect selects its photo without changing the PNG.
return function(env)
    local result={Image="rbxassetid://110231274303137",Offset=Vector2.new(0,0),Size=Vector2.new(0,0)}
    local asset=getcustomasset or getsynasset or env.getcustomasset or env.getsynasset
    local write=writefile or env.writefile
    if type(asset)~="function"or type(write)~="function"then return result end
    local encoded=[==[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yQBEZTmKY6Qs1m6pylKhsepc/MAQP5QJ15devde7xpd1wINHjWUYfsUQVBWSmtj8Ji8mfPjtrrvuOv7446cerr322rvuuutZZ5311a9+dcG3zjvvvJWYY1VfAbDHHnv8/d///YMPPvi6173u5JNPXoURVnnqWZu1WftNaz0+lGMJfDod0roHnvwbkhJHdqKk2xP2NkjJEmXRml+/7coOkrrAap2b5NfSFfYJUJEmbTwajUaj5lUJ7mQ1yKi18dh+isrpbjVsozYaj0bulpmboipAa6PxyH6Kr8mJQhua/TQajUTKZaZAa621kb3k87tqQmujkS+A62JReGujXyjqFmqvfOUrb7zxxnvuuWfffffN6OjKtMc97nFnnnnmMcccc/7552+zzTYLKqE99tjja1/72i233HLfffdNJpO5ubmlS5deddVVxx577BOf+MQVDH7OOedMxRvf/e53x6+33nrrBRdcsLx3L7jggltvvdX+fdVVV1111VWbbbbZxz/+8csvv3zp0qVzc3P33nvvjTfe+PnPf/7lL3/5Kmx81lbQ/nzPPS/5xjd+cOWVd37/+3fdcMOPr7/+9muvvfV73zvzlFM23XjjR2qWV+244ymf+cwjMtRoNHrVjjueeuKJy370o72GgYddX/e6JV/72s1XXGF7uf3aa2+49NL//MIXnrzVVlOD/NSeK5hl1laqKbPuiPyIeLald6sT8GK0EZMq9hNfaU1kFIkb91ystC2CeBG7UoVKY7Sutbib1BI0Y9NaKgg/x4vfvCoO5WI7ukcA8qgs0qGxuByEHwaKinAfr6M3ka78+sTgJ/sgVQ8fiO4WtHWgaZ/Yt4byDKuIrExcbtXa9ddff9dddz3rWc+a/9OGG254xBFH7Lrrrmefffaf/dmfRfhrBa/Mb7vttttRRx01Ho/33nvvT37ykwv2eelLX3rMMcdceOGFRx555J133jk3N6eqa6yxxuMf//jdd9/9la985VOf+lQL4s2f+oMf/OBVVw1uIv/ud1fxTtj111//G9/4xnXXXXfqqafeeuut999//+LFizfffPM//uM/PvPMM3feeefPf/7zqzbyrE21pzzpSQcfcMDTt9/+zh8PjmmPx+NjPvrRt+29918deugjMtEZZ511xllnPSJDXfCVr9x+552f/bd/s4B2tNFo9Kkjj9z2BS+4+tpr6/P99tjjI+9//6t32WWlei5vlllbhaaqk7iMmleuiX/JVCaTybAWDiLiCgr1yw4AbyKw23VKcoXivat/tCjrHOLKNwUwHo/H5TQPE1a8Z46pIIj4F9fLT4BXRYjddiqRx/K5/YCPMC8VqsW+MmtukMB/8vpu/wWtjYT1F2pb5seWxedZFefjkWq77LLLUUcdtfrqq++5556f+tSnVurdddddd5NNNnnUox71d3/3dzvttNM3v/nN3XbbbQUVEJPJ5JhjjvmHf/iHyy+/fOqn888///TTT99pp51OOOGEBd8988wzzz333JVa3vLaRhtttNtuu5144olTz4888sjrrrtu//33n+mhR6o97rGPvfb666eUEIC5ubnTzjjjxb/zOwD+cv/937Lbbo/ecENVXbZs2Te//e19Djzw9jvvPPn441+w/faj0aj3/tBDD/347rv3evvbv/ntby/4/Lxv+B3BB7z1rXu+8Y0bPeYxACaTyaVXXPG2d77zf2222UF//ucXXXrpH+2885prrAHguxdfvPeBB37v6qvnr/mFr3jFAw8+COD/fclL6vNF4/G+Bx00pVoAXHjRRbvvuuvK9lzeLL/27cUvfvG5555brb1DDz30rW9961ZbbXX33XevwoCjkRWUdY3MjaXzBRiNYPUL/LSpy2kIRqDT4bkRqxnwL4vzTgKX4TzXChfw8Iuxba4IZ6m23nUymbM26QwSau9de+9zk7m5ubnJZK73iaemVLv23ru/MplY4Xa8Npn4W30yYcqq+099wrfciTMHaDLpk+6r8Ou0+dGHSbw14eps+q6TPpmbzD0SKF659tjHPva000476aSTLrzwwmc84xkrq4QAHHHEEbfccst///d/77TTTqeddtoLX/jCFZfhfe1rX9trr70uv/zyRYsWrbfeehtvvPEmm2yyySabrLHGGkuWLAHw9Kc/fdX387Db7bffPl8JAbjlllsuvvjiZzzjGSt499Uvf/lXTztt1ea95wc/uPvGG++64Yb4z4+vv/62q6/+8r//+1Of9KSHP84Dt9663rrrPoKRqJ9fu+XWW7d6whO2XKjW8T/OPPMv3vOe5/32b+/z5jf/3h/+4fpbbLHBE56w+TbbfO/qq//6ne989rbbPvEJT3jMVlutt/nmGzzhCZs85SmHf/Sje++++/Ke7/yqV515yim//Vu/9fZ99nn5H/zB+ltssf4WW2z85Cf/yymnnPDJTwL4nec+95v/9V9P2Hbb9TbffKMnPenCiy766Ac+sCAMTT3Mbw88+OCx//zPUw/H4/ELn//8m37wAxvK/nvFPVc8y699O++880499dQPfOADo9EIwKMf/egDDjjgkEMOWTUlBGAymUzi3jdAtU8mFvKfm0z6ZNL9shyNn/pkMjfpk4nXlIn6T3P2Yu8Thuxgst16T+Ym/pMC5lF1nZtMJnOTydzEBP7YSiAQvk6LbwVlDExYRV1+4jkhq6Fr4R+h+xJNhTJ8KCxkaFDVkeTV3lSTQIP28hZLKXiXBOqAmsdjf6Fto402uuKKK9Zdd923ve1tRx555KoN8pGPfOQrX/nKWmut9d73vnfnnXf+9Kc/fcABB6ygOm6dddY5/PDDf//3f3+zzTarKShV/dGPfgRgvfXWW7WVrFRbwbGku+++e/311//5Tf3E7ba7fTj74sWL99tjj+OOPvp5v/u7KzXUIxiJ+vm1K773vaP/6Z/OOvXUDTfYoGJ8bm7u6uuue/s73/mc7bY746yzrv3+9+35Aw8++IUvfen973lPV22trbZoUcjrfznllM+dfvrTnvKUBZ/v8KIXAXjus599+pe/fP2NN9pPk8nkH0844WMf+tBqq6122ZVXnnTqqfb8oYce+vQJJ5zzH/+xsjD83Ze+9K/f+c4nbbnlokWL7ImqXnX11Xu9/e0XX3aZDWX/vYKeqwLHX6920EEHXXHFFbvttttxxx138MEH33TTTatgBEfz0zaK1kQh0prFxOxsp9W/8dY4vyDO0ikSEbmRxBEdvwDHyuNEMLITq3SP/LsKdns3PSdzj1Ql7tuGnyrVPom721j1plB0gUwm4n5V2YZq1yadP1lheWPNQmt9ovFTtq4qrU8GmSffQ+/+ky8j4AX0Dv9J4/jUL7rddttt733ve48++ui3v/3tF1544de//vVVGOTSSy8988wzAXz+858/6KCDDjnkkFe84hX77LPP5z73uQX7H3bYYXvvvfdhhx329a9/fXglOdZaa61TTjll8eLFD3PqJz3pSdtuu+1pp502NzcHYG5ubtVqK6aaqrb2U663WHeddf79hBNesP32q622mqp+/4Yb3nvYYf/Ps5/9lK222mX33aPbrq973cEHHviM7bevycj57cEHH/zo0Ue/713vWmvNNffafff999rrUWuvDWDZsmXnf/Obb95vv6223PKET37yW9/5zqt23PFLX/3qG/beu77+6pe/fHkRp33f8pb99thjo8c8RlXvu//+f//CF978p3+69mabrTp0Vqn99Qc/+Ncf/ODUw0WLFr31z/7s/e95z1fPPffNu+76J3/0R/GTiHxnyZIll1xy9bXX/uDKK81qVtV777vv0MMPP+GkkxZ8btr9UWuvfd9999WJVPXBhx5affXVp9T/fffdZ+B6+G00Gn32U5/a8+1vP+Ossx566KFHpOdvZrvuuuuOPPLI973vfeeff/7ee+/92te+9mdJklF/YMIjNo03bUfaf8ILSZtIXKMQFQRxn05WTHfJS9oQuRgGuACo5rV1gAUGzXgatTYaj8fj8biNeH2dCIBRk/KTV0Y03vowGo3G4/F4Uf5kp47GrbVReUs8AyR8a9F47AV4Et/VE1bL5U8tfhL7adF4PBq1EQ9HCSRPJv0i22c/+9ntttvu1ltvPffcc//mb/7GjruuWpubmzvssMO22WabK6+88tRTTz355JM3XqgU6nnPe973v//9gw8++Itf/OKZw2anVhfUJaZpptTDzjvvfPLJJ5swAnDnnXeuwI959KMfvcpbm99+a9ttTzjppE2f+tT1t9hiwy23/PO/+qvPfvrTnzr++B132OEpJby2xxvfeMQnPrFiJWRtMpncfscdmz32se/+i7940StfaTGlzbfZRlX322MPAE/YfPOj/+mfNn7yk6sSskgUlhNx2ubpTz/4wAMj3vXE7babUvy/mPbi3/mdc08/ff7zZcuW/f//9V8bbrDBT5Yu/fQJJ6y3+ebxn/W32OLVu+yybNmy1+6664ZbbhkP37zffnvvvvvyntuwP1m6dK0116wTtdYWr7baA/ffP38NK2u4PGbDDddYY43PnX76T1UtD7/nb2x7//vfPx6PzznnnHPOOcds2VVu4/F4NBqPTdiyQsGq2fInq5EGAPAnq2oet9GIDhXKWyN7ER61Qmsyal6MbY034vh049F4NBo1RYeq5WAeWrbMQn2WvOoW/uuTuclk2bJlnkGyzJVq/PSQ/WQJJfe08q1lc8vmJvaa54nKT3Pxk6V8uk7mJr38pPypT3Qy1/uyubllJVc05Wb9wtp11133ghe84EMf+tC73vWu888/f8stt/xZRrvmmmt22GGH3XfffYcddrjiiive8IY3THXovS/P41l33XWXN+xtt90GYJNNNqkPN91007vvvvtBBmeWLFmy1VZbLZja2WmnnVZcEb6ybckll3z+i1/klbf6jW996+prr33cYx/7iWOPfcfb3mZ9nvbkJz/tyU8+8aSTHuaYDz300Hg0Wn+LLSKmdP8DD3zu9NO3ftrTAFx/443f/u53l6fSLOJkoLCI07Zbb/385z73i2ed9f0bbrA+Dz744Mc+/emfYdOr2K6+9tpnbbPN/PzQeDx++Q473HDTTd+68MKX77DDJhttFD+9buedT/7MZ579rGdd9s1vrl6oZfXFi5ctW7a85/bvb1144ate/vL/RZ+vtfamP/mTK//7vx9aznHslcqxjcfjB5ef1Kn5oRX3/FVpW221VT0mcdqqpkUXbD/5yU/OO++8xz3ucSc9bB5ZXpvMzXUX57Ay5TlP2cx1E8vd42rd8vRzc3MTLwjo2nmTQdYKzM3NdUp6c6g6CwIo6dWPkVohgSej5iaTPh61Efzcj9t9tYbNSu5E1b4Wbg5TpHzyS+SKxl/i+7IK9S8zsMYurnhQ8Su46dWUn6AdDei2hmb+WxytFXRo/PQzYuJnaXNzcwcffPBXv/rVE0888aKLLtp3332XV7H2MNtxxx13xhlnHHnkkccff/zrX//6Pffc8wZKw7PPPvsv//IvP/WpT11wwQXVPF9zzTX/8A//cHkDnn322UuXLv3ABz7w+Mc//rbbbhORTTfd9E1vetM555wTfY444ohddtnlvPPOO/HEE6+55horxd54442333775z3veabJHqn2k6VLp57cd//9a6+99kc+/vGrL7zw0MMPv+Gmm/Z805uOOf74+x944GGOudpqq81NJv941FG/+9KXrrXmmuPxeNmyZffce+8V3/seeCPG8tqCEad1HvWoe4cRqqX33PMwF/MItv+59dZ3HHroF//t39Zdd93VFy8O7pibm7v4ssv2f8c7Lr/qqk+fcMLXzzxzg/XXB/DQQw/94JZb9jrggCWXXPLdiy++4dJLFy1aZG/98Lbb9vmLv1je83Ue9SgA31my5Khjjjn39NNttN775Vdd9aa3vnWzTTddcHkL5oeuXbJkww02ALDmGmu87rWvPfzQQwHssvvul1955Qbrr38Xibm2wz/60cOPOCLyQ4977GNX3HMFs3x5OTdp/eLbNddc84jEuhdsz3rWs6xk7uCDD/7Xf/3XVbu3pTbLAI3syoPIklhSiMmhcrWOqkKaf7JOpbH6mteh0qnyFBIH7Kxf4J2l/JAEr+geL5ubU+U5objMB4oJ1NJSQORhmiqgc8pv6RVDs3WgubE75aYItPcGUfT44mokfQB0u0S8d54c8uvw0DomMhFIj8v0eFOedPFDvL/U9p//+Z/PfOYzjz322M985jOvfOUr99prr1W4jCfabbfd9vrXv/6EE074xCc+cdlll73zne/8+Mc/rqqHHHLIPffc85rXvOa1r33tOuuss2jRoslksnTp0muuueaUU0556UtfuuBod9xxx4477njooYcecMABFny74447zj777P333z/6LFmy5LnPfe5BBx200047bbzxxmuuueYDDzzwwx/+8IILLnjRi150zDHHPILX0627zjpTT9ZcY42l99xz+x13/OMJJ/zl/vsf+K53/X//+39v96IXPcwBFy1atOEGGzzh8Y9//nOf+5TnPCcy8Du/6lWrdsJRRJYuXbr2WmvVh5Z2+sW3Tx533CePO24FHT581FEfPuqo+c933WOPBfsv7/lpZ5yxvNGWXHLJ6V/+cn1y8//8z3qbb77gOE/cbrvlLbVtsMHyfpoa/Kf2XMEsvwntox/96EknnXTggQdee+21++2330c+8pFVHkrVjg/B3AHAUrxxh419jlUzU0NVo92+xAAeEuLlAq6PMCnXpwKIGgeZZMLJfAlXftrH9jU+u4hbBn4J0HrrANBGpVDN6hZaRwdEmxexNauIcO3Ueldt/hlW+9CDdNd2doC2hUMj/i0K++5Fty8E8oY7P0sE9Qvlmkhrzb77+oiE5D72sY997GMfW0GHKoi33nrr+R3uuOOO17zmNct7ZaqddtppP9VW+tKXvjQ1woMPPvi+973vfe9734L9P/ShDy1v6gsuuOD3fu/3VjzdxRdfvOvwGEe07bffPv791Kc+dQWD/NRZADxrm21eteOOYUdv/5znbLXllpddcQWAD//DP1z5rW/dePPNZ51zzi0//OFPHQrAaqut9vZ99vnOkiUPPvTQ3Nzcsrms4N/qZwiTfuNb3zr0He/Yasstr7nuOgCrL178tr33fjjJqlmbtZ93+4M/+IPnP//5u+++++2333744YcfcsghJ554olXMrkIbj8fFyVFe+Ol3eLIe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xt133/3Wt771/vvv39jYSO/ccccdv/ZrvzabzZLFatv2pptuevvb3/6e97xnZWXl4MGDb3vb2xZg4FVXXfXud7973759V1555W233XbPPfd8/vOff5qTDSHcdNNN73znO2+44YbxePyyl73s1ltv/fjHP/7d7373aTalzz7wwAMPPfSQiLztbW9785vffM548b8wiqKw1mrHSdlpYiegotZk+rVqxwwgJDLJzVUVa6jwvixKa1M1tAIAEmQlagVQIEPW2qS4kMG2zmokq2UMOe/KosyqbsmSOeessaAoIABARKX32fzkaDGXGaTYLbGnugRXjsScdc556CwsIvrCl0VhjAHAXNmKybTkc0qT6K4smTXGeQ85baIK4J0rfYYXNS/ET1cl0V2aBA0Ci4QQ67qZTScbm+tnV8+cPn3y1OmTq2dOb6yvTSeTpm5CDJzxQICEbpFJaCKSILIiAyohOesGw2FvOPLFgIzL34TGlf3xnv37Dx85fPSS85912cELLlrae6gYLLneaDBa3rNy4ODB8/ftO9gfDImMAgiLhCgxKfuhc84X1jqDBoBEMQJGTboW3MbYsgRNGYNUwI+c8gICTNYsEl3dmacrp6AaOUZOfGvy3ltrOZl5BdzlT3BXV4VEitDGMKtm8/mknU9j3bRtE0MbQwihbUJbN20bQmBOJDdjiAwgKVCWMVdVUCaApqq3NqdVFWPUtuF5HbZmcxUofeGsS3wCVmQwYPzmZLa+vd22IcQ4r9t5kFa0VW0Dx6hJORZEEa31BSM8fOz0qdWJgI0MbdAYNAaOISCoN2RRSoeHloYXHt43Hg5nIZxZX/MGDu8ZGJPqTlEBmWU+r9sQmlCLROZI1iChMlfz5tTa5NhafWx1/ujJjUceP3vixNnJ1tZka2synUc1rJgJDEIswEIsFBUDILtiuGcEJm7NFYqyPx740iFpx1wV1CbG6enVVVX03klm64OqsIqodKiaxgVkpiIQRVMst9BcENSUHooqrNkyMQhD96cKK+eQKYVXqSs8qoCm0CkraYCqMQjAnbLD4tUhpM/EWFtbe8lLXrK6uvrXf/3X29vbX/7yl0+dOvWKV7xiNpsBwL/927/9/u///i233HLy5MlXvepVb3rTm66//vqNjY1PfvKTv/Vbv/XQQw+lSXbvdvHFF3/1q1/9zGc+M5lMPvvZz958882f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]==]
    local ok,uri=pcall(function()
        local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local values={}
        for index=1,#alphabet do values[alphabet:byte(index)]=index-1 end
        local chunks={}
        for index=1,#encoded,4 do
            local a,b,c,d=encoded:byte(index,index+3)
            local n=(values[a]or 0)*262144+(values[b]or 0)*4096+(values[c]or 0)*64+(values[d]or 0)
            chunks[#chunks+1]=string.char(math.floor(n/65536)%256)
            if c~=61 then chunks[#chunks+1]=string.char(math.floor(n/256)%256)end
            if d~=61 then chunks[#chunks+1]=string.char(n%256)end
        end
        local path="DarlingTikiReference_46ad0200.png"
        write(path,table.concat(chunks))
        return asset(path)
    end)
    if ok and type(uri)=="string"and uri~=""then
        result.Image=uri;result.Offset=Vector2.new(70,75);result.Size=Vector2.new(289,198)
    end
    return result
end

end)()(env)
ctx.Input=optionalService("UserInputService")
ctx.UI=ctx.MakeUI({Config=cfg,Image=ctx.Artwork.Image,ImageOffset=ctx.Artwork.Offset,ImageSize=ctx.Artwork.Size,
    Parent=(function()
        local fn=gethui or env.gethui
        if type(fn)=="function"then local ok,parent=pcall(fn);if ok and parent then return parent end end
        return player:FindFirstChild("PlayerGui")or CoreGui
    end)(),Input=ctx.Input,Camera=function()return workspace.CurrentCamera end,
    Start=ctx.SetFarming,Weapon=ctx.SetWeapon,Save=ctx.SaveWebhook,Close=function()controller:Destroy()end,
    Read=function()
        updateStatsTime()
        return {Time=formatTime(stats.ElapsedSeconds),Player=tostring(player.DisplayName or player.Name).." (@"..player.Name..")",
            Money=ctx.Number(stats.CurrentBeli,false,"$"),NetMoney=ctx.Number(stats.NetBeli,true,"$"),
            Fragments=ctx.Number(stats.CurrentFragments),NetFragments=ctx.Number(stats.NetFragments,true),
            Eyes=eyeProgress.Lit~=nil and(tostring(eyeProgress.Lit).."/4")or "Unknown",
            Bosses=tostring(state.BossDefeats),Deaths=tostring(stats.Deaths),Webhook=state.WebhookStatus or "Enter a webhook URL",
            Phase=state.Phase,Summon=state.Phase:find("pots",1,true)and state.SummonStatus or nil,Error=state.LastError}
    end})
controller.UI=ctx.UI
window=ctx.UI
masterToggle={Set=function(_,value)ctx.SetFarming(value)end}

connections[#connections + 1] = player.CharacterAdded:Connect(function()
    restorePhysics()
    cancelWeaponRequest()
    cancelNativeWorkers()
    ctx.Safety.Return=nil
    auraGeneration = auraGeneration + 1
    cancelThread(auraThread)
    auraThread, auraBusy = nil, false
    clearProtection()
    state.Target = nil
    targetWatch = nil
    observePlayerDeath()
end)
if player.Idled then connections[#connections + 1] = player.Idled:Connect(antiAFK) end
if player.OnTeleport then
    connections[#connections + 1] = player.OnTeleport:Connect(function(teleportState, placeId)
        if teleportState==Enum.TeleportState.Started and ctx.Report.Ready then ctx.Report.Exit("Leaving server / teleporting")end
        if teleportState == Enum.TeleportState.Failed then reconnectFailure("Teleport failed")
        elseif placeId == reconnectPlaceId and cfg.Enabled and cfg.AutoResume and not maintenanceSuspended then queueResume() end
    end)
end
if Players.PlayerRemoving then
    connections[#connections+1]=Players.PlayerRemoving:Connect(function(who)
        if who==player then ctx.Report.Exit("Player leaving")end
    end)
end
if TeleportService and TeleportService.TeleportInitFailed then
    connections[#connections + 1] = TeleportService.TeleportInitFailed:Connect(function(who, result, message)
        if who == player then reconnectFailure(tostring(result) .. ": " .. tostring(message)) end
    end)
end
connections[#connections + 1] = RunService.Heartbeat:Connect(function(dt)
    if not state.Alive or not cfg.Enabled or not movementActive then
        if hover or next(collision) then restorePhysics() end
        return
    end
    local char, _, root = character()
    if not char then return end
    if movementFallback and movementFallback.Root == root then
        local goal = movementFallback.Goal
        local delta = goal.Position - root.Position
        local range = math.max(32, math.min(tonumber(cfg.TPRange) or 320, 320))
        if delta.Magnitude <= range then
            root.CFrame = goal
            movementFallback, travelGoal, movementWatch = nil, nil, nil
        else
            local distance = math.min(delta.Magnitude, movementFallback.Speed * math.max(0, math.min(tonumber(dt) or 1/60, 0.1)))
            root.CFrame = CFrame.lookAt(root.Position + delta.Unit * distance, goal.Position)
        end
        root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
    end
    if not hover or hover.Parent ~= root then
        if hover then hover:Destroy() end
        hover = Instance.new("BodyVelocity")
        hover.Name = "TikiKaitunHover"
        hover.MaxForce = Vector3.new(1e8, 1e8, 1e8)
        hover.Velocity = Vector3.zero
        hover.Parent = root
    end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            if collision[part] == nil then collision[part] = part.CanCollide end
            part.CanCollide = false
        end
    end
    if cfg.FastAttack and not state.Escaping and not state.Reconnecting and state.Target and isActiveEnemy(state.Target)then
        local _,part=living(state.Target)
        if part then
            local ok,err=pcall(attack,state.Target,part.Position)
            if not ok then state.LastError="Fast attack pulse: "..tostring(err)end
        end
    end
end)
if window.OnDestroy then window:OnDestroy(function() controller:Destroy() end) end

task.spawn(function()
    local nextStatus, nextESP = 0, 0
    while state.Alive do
        local ok, err = xpcall(step, debug.traceback)
        if not ok then
            state.LastError = tostring(err)
            state.ErrorCount = state.ErrorCount + 1
            restorePhysics()
            if state.ErrorCount >= 3 then
                if cfg.Enabled and cfg.AutoRecovery and recoveryFailures < 3 then
                    recoveryFailures = recoveryFailures + 1
                    stats.Recoveries = stats.Recoveries + 1
                    recoveryUntil = os.clock() + 30 * recoveryFailures
                    state.ErrorCount = 0
                    state.Target = nil
                    state.RecoveryStatus = "Error recovery pause; attempt " .. recoveryFailures .. " / 3"
                else
                    stop()
                    if masterToggle.Set then masterToggle:Set(false) end
                    notify("Stopped after repeated errors. See Current task.")
                end
            end
        else
            state.ErrorCount = 0
        end
        if os.clock() >= nextMaintenance then
            nextMaintenance = os.clock() + 1
            local maintenanceOK, maintenanceError = xpcall(maintenance, debug.traceback)
            if not maintenanceOK then state.LastError = "Overnight: " .. tostring(maintenanceError) end
        end
        if os.clock() >= nextESP then
            nextESP = os.clock() + 0.25
            local espOK, espError = xpcall(updateESP, debug.traceback)
            if not espOK then
                state.LastError = "ESP: " .. tostring(espError)
                cfg.ESPNPCs, cfg.ESPBoss = false, false
                clearESP()
            end
        end
        if os.clock() >= nextStatus then
            nextStatus = os.clock() + 1
            if ctx.UI then pcall(function()ctx.UI:Refresh()end)end
        end
        task.wait(0.1)
    end
end)
observePlayerDeath()
updateStatsTime()
state.ResumeStatus = queueFunction() and "Executor queue support detected" or "No executor queue support; manual restart required"
if type(resume) == "table" and type(resume.Config) == "table" then
    -- Some UI constructors invoke callbacks; restore saved values once construction finishes.
    for key, value in pairs(resume.Config) do
        if type(cfg[key]) == type(value) and key ~= "Enabled" and key ~= "AutoV4" and key ~= "ESPNPCs" and key ~= "ESPBoss" then
            cfg[key] = value
        end
    end
    cfg.TweenSpeed = math.max(100, math.min(300, cfg.TweenSpeed))
end
cfg.WebhookIntervalMinutes=math.max(1,math.min(1440,tonumber(cfg.WebhookIntervalMinutes)or 60))
if resumeEnabled then masterToggle:Set(true) end
saveSettings(false)
ctx.Report.Ready=true;ctx.Report.Tick()
notify("Ready. Choose a weapon category and start farming; helpers run automatically.")
]====]
local bootstrapEnv = (getgenv and getgenv()) or _G
bootstrapEnv.TikiKaitunSource = source
assert(loadstring(source))()
