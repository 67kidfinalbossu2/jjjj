-- Dragon Anchor experiment by Darling. Separate from Winter Soul.
-- Supplied Dragon core retained; persistent anchor replaces its post-cast reset.
if not game:IsLoaded() then game.Loaded:Wait() end
local realGlobal=(getgenv and getgenv())or _G
local previous=realGlobal.DragonAnchorExperiment
if previous and previous.Destroy then pcall(previous.Destroy) end
local private=realGlobal.DragonAnchorPrivate or {}
realGlobal.DragonAnchorPrivate=private
local getgenv=function()return private end
local connections={}
local tasks={}
local closed=false
local Scope={Hooks={},TweenService=game:GetService('TweenService')}
function Scope:Connect(signal,fn)local c=signal:Connect(fn);connections[#connections+1]=c;return c end
local Rayfield=loadstring(game:HttpGet('https://sirius.menu/rayfield'))()
local function notify(text)pcall(function()Rayfield:Notify({Title='Dragon Anchor',Content=tostring(text),Duration=4})end)end
local function createCore()
-- Supplied dragon core; original UI replaced by Winter Soul controls.
local CONFIG = {
    M1_OFFSET = Vector3.new(0, 100, 0),
    M1_TRAIL_OFFSET = Vector3.new(0, 100, 0),
    Z_OFFSET = Vector3.new(10, 100, 35),
}

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local g = getgenv()
g.__DTrailCfg = CONFIG

if type(g.__DTrailCleanup) == "function" then
    pcall(g.__DTrailCleanup)
end
g.__DTrailCleanup = nil

g.__DTrailOff = nil
g.__DTrailTo = nil
g.__DTrailAim = nil
g.__DTrailRem = nil
g.__DTrailAimRem = nil
g.__DTrailSent = 0
g.__DStraight = nil
g.__DStretchVec = nil

local function findTool()
    local char = LocalPlayer.Character
    local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
    return (char and char:FindFirstChild("Dragon-Dragon")) or (bp and bp:FindFirstChild("Dragon-Dragon"))
end

local function bindRemotes()
    local tool = findTool()
    g.__DTrailRem = tool and tool:FindFirstChild("DragonTrailingPositionsRemote") or nil
    g.__DTrailAimRem = tool and tool:FindFirstChild("DragonHeadAimRemote") or nil
end
bindRemotes()

if not g.__DTrailHooked then
    g.__DTrailHooked = true
    g.__DTrailHookV = 2
    local old
    old = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local G = getgenv()
        local rem = rawget(G, "__DTrailRem")
        local aimRem = rawget(G, "__DTrailAimRem")
        if (self == rem or self == aimRem) and self ~= nil and getnamecallmethod() == "FireServer" then
            local h, b = ...
            if typeof(h) == "Vector3" then
                if self == rem then
                    local to = rawget(G, "__DTrailTo")
                    local off = rawget(G, "__DTrailOff")
                    if to then
                        rawset(G, "__DTrailSent", (rawget(G, "__DTrailSent") or 0) + 1)
                        return old(self, to, b)
                    end
                    if off then
                        rawset(G, "__DTrailSent", (rawget(G, "__DTrailSent") or 0) + 1)
                        return old(self, h + off, b)
                    end
                else
                    local aim = rawget(G, "__DTrailAim")
                    if aim then
                        return old(self, aim)
                    end
                end
            end
        end
        return old(self, ...)
    end))
end

local alive = true
local conns = {}
local function track(c)
    table.insert(conns, c)
    return c
end

local selectedPlayer = nil
local playerRows = {}
local stealthOn = false
local anchorOn = false
local anchorMode = "m1"
local STEALTH_POS = Vector3.new(99999, 9999, 99999)
local burst = false
local busy = false

local WARMUP = 0.45
local TAIL = 0.25

local rgb=Color3.fromRGB
local C={close=rgb(235,120,120),text=rgb(250,249,245),ok=rgb(190,218,179),okB=rgb(150,187,162)}
local EnableTitle={};local zHold=1.5;local zLiveStart;local activeSkillInput
local ZLiveFill={Size=UDim2.fromScale(0,1)}
local function paintZBar()end
local function updateDistances()end
local function paintEnable()end
local function paintStealth()end
local function log(text)print('[Dragon Anchor] '..text)end
local function flashTarget(text)notify(text)end
local function setSelected(p)selectedPlayer=p end
local function setStealth(on)stealthOn=on;if not burst then g.__DTrailTo=on and STEALTH_POS or nil end end
local function tween(o,_,props)for k,v in pairs(props)do o[k]=v end end
local function feedback(text)return {btn={Text=text},bg={},grad={},text=text,colA=rgb(220,224,208),colB=rgb(165,180,154)}end
local M1Fire,ZFire=feedback('Dragon M1'),feedback('Dragon Z')
local function installStraightOverride()
    if g.__DStraightOv then return true end
    local ok, M = pcall(function()
        return require(game.ReplicatedStorage.EffectContainer.Dragon2.TransformedEastern.DragonMoverClass)
    end)
    if not ok or type(M) ~= "table" or type(rawget(M, "getTrailingBonePositions")) ~= "function" then
        return false
    end
    local orig = rawget(M, "getTrailingBonePositions")
    local UP = Vector3.new(0, 1, 0)
    M.getTrailingBonePositions = function(self, ...)
        if rawget(getgenv(), "__DStraight") and self.player == Players.LocalPlayer and self.dragonPart then
            local pts = { self.dragonPart.Position }
            local lens = self.lengthBetweenConsecutiveBones
            local base = self.LENGTH_BETWEEN_BONES or 17
            for i = 2, self.NUM_BONES do
                pts[i] = pts[i - 1] + UP * ((lens and lens[i - 1]) or base)
            end
            return pts
        end
        return orig(self, ...)
    end
    g.__DStraightOv = true
    return true
end

local straightOn = false
local function setStraight(on)
    if on and not installStraightOverride() then
        EnableTitle.Text = "Enable · failed"
        EnableTitle.TextColor3 = C.close
        task.delay(1.6, function()
            if alive then
                EnableTitle.Text = "Enable"
                EnableTitle.TextColor3 = C.text
            end
        end)
        return
    end
    straightOn = on
    g.__DStraight = on or nil
    paintEnable(on)
    log(on and "Enabled: straight dragon, head down" or "Straight dragon off")
end



local function targetRoot()
    local plr = selectedPlayer
    local char = plr and plr.Parent and plr.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function installMouseOverride()
    local ok, M = pcall(require, game.ReplicatedStorage:FindFirstChild("Mouse"))
    if not ok or type(M) ~= "table" then return false end
    local mt = getmetatable(M)
    if type(mt) ~= "table" then return false end
    local wasRO = isreadonly and isreadonly(mt)
    if wasRO and setreadonly then setreadonly(mt, false) end
    local okSet = pcall(function()

    if rawget(M, "Hit") ~= nil and not g.__DMouseBase then
        local baseIndex = mt.__index
        local realHit = rawget(M, "Hit")
        local realTarget = rawget(M, "Target")
        rawset(M, "Hit", nil)
        rawset(M, "Target", nil)
        mt.__index = function(t, k)
            if k == "Hit" then return realHit end
            if k == "Target" then return realTarget end
            if type(baseIndex) == "function" then return baseIndex(t, k) end
            if type(baseIndex) == "table" then return baseIndex[k] end
            return nil
        end
        mt.__newindex = function(t, k, v)
            if k == "Hit" then realHit = v
            elseif k == "Target" then realTarget = v
            else rawset(t, k, v) end
        end
        g.__DMouseBase = true
    end

    if mt.__index ~= g.__DMouseIdx then
        local prevIndex = mt.__index
        local myIdx
        myIdx = function(t, k)
            if k == "Hit" or k == "Target" then
                local G = getgenv()
                local p = rawget(G, "__DMouseHitPos")
                if p then
                    if k == "Hit" then return CFrame.new(p) end
                    return rawget(G, "__DMouseTarget")
                end
            end
            if type(prevIndex) == "function" then return prevIndex(t, k) end
            if type(prevIndex) == "table" then return prevIndex[k] end
            return nil
        end
        mt.__index = myIdx
        g.__DMouseIdx = myIdx
    end

    end)
    if wasRO and setreadonly then setreadonly(mt, true) end
    if not okSet then return false end

    local saved = g.__DMouseHitPos
    g.__DMouseHitPos = Vector3.new(0, -12345, 0)
    local okHit = M.Hit
    g.__DMouseHitPos = saved
    return typeof(okHit) == "CFrame" and okHit.Position.Y == -12345
end

local FLOAT16_MAX = 65000
local function installStretchOverride()
    if g.__DStretchOv then return true end
    local ok, M = pcall(function()
        return require(game.ReplicatedStorage.EffectContainer.Dragon2.TransformedEastern.DragonMoverClass)
    end)
    if not ok or type(M) ~= "table" or type(rawget(M, "getBonePositions")) ~= "function" then
        return false
    end
    local orig = rawget(M, "getBonePositions")
    M.getBonePositions = function(self, ...)
        local pts = orig(self, ...)
        local D = rawget(getgenv(), "__DStretchVec")
        if D and type(pts) == "table" and #pts > 1 and self.player == Players.LocalPlayer
            and debug.info(2, "n") == "updateReplication" then
            local n = #pts
            local step = D / (n - 1)
            local m = math.max(math.abs(step.X), math.abs(step.Y), math.abs(step.Z))
            if m > FLOAT16_MAX then step = step * (FLOAT16_MAX / m) end
            local out = { pts[1] }
            for i = 2, n do
                out[i] = out[i - 1] + step
            end
            return out
        end
        return pts
    end
    g.__DStretchOv = true
    return true
end

local function installAnchorRig()
    if g.__DAnchorRigVersion == 2 then return true end
    local ok, mover = pcall(function()
        return require(game.ReplicatedStorage.EffectContainer.Dragon2.TransformedEastern.DragonMoverClass)
    end)
    if not ok or type(mover) ~= 'table' then return false end
    local installed = false
    for _, name in {'getTrailingBonePositions', 'getBonePositions'} do
        local original = mover[name]
        if type(original) == 'function' then
            mover[name] = function(self, ...)
                local replication = name == 'getBonePositions' and debug.info(2, 'n') == 'updateReplication'
                local points = original(self, ...)
                local point = rawget(g, '__DAnchorPoint')
                if point and self.player == Players.LocalPlayer and type(points) == 'table' and typeof(points[1]) == 'Vector3' then
                    local shift = point - points[1]
                    local out = {}
                    local stretch = rawget(g, '__DStretchVec')
                    if replication and stretch and #points > 1 then
                        -- Preserve the supplied FLOAT16-limited body stretch even
                        -- though this wrapper adds a stack frame around the core.
                        local step = stretch / (#points - 1)
                        local maximum = math.max(math.abs(step.X), math.abs(step.Y), math.abs(step.Z))
                        if maximum > 65000 then step *= 65000 / maximum end
                        out[1] = point
                        for i=2,#points do out[i] = out[i-1] + step end
                    else
                        for i,p in ipairs(points) do out[i] = typeof(p)=='Vector3' and p+shift or p end
                    end
                    return out
                end
                return points
            end
            installed = true
        end
    end
    g.__DAnchorRigHooked = installed
    if installed then g.__DAnchorRigVersion = 2 end
    return installed
end
local aimInfo = ""
local aimMode = "m1"

local function updateAimM1(hrp)
    local pos = hrp.Position
    local head = pos + CONFIG.M1_OFFSET
    local d = pos - head
    local dist = d.Magnitude
    if dist < 0.01 then
        g.__DTrailAim = nil
        g.__DMouseHitPos = pos
        aimInfo = "zero offset, aiming straight at target"
        return
    end
    local dir = d.Unit
    g.__DTrailAim = dir
    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local origin = myRoot and myRoot.Position or head
    local hit = origin + dir * dist
    local flat = Vector3.new(dir.X, 0, dir.Z)
    if flat.Magnitude < 0.05 then
        local toT = (pos - origin) * Vector3.new(1, 0, 1)
        if toT.Magnitude > 0.01 then
            hit = hit + toT.Unit * (dist * 0.05)
        end
    end
    g.__DMouseHitPos = hit
    local yaw = math.deg(math.atan2(-dir.X, -dir.Z))
    local pitch = math.deg(math.asin(math.clamp(dir.Y, -1, 1)))
    aimInfo = ("yaw %.0f° pitch %.0f°"):format(yaw, pitch)
end

local function updateAim(hrp)
    local pos = hrp.Position
    if aimMode ~= "z" then
        local head = pos + CONFIG.M1_TRAIL_OFFSET
        g.__DTrailTo = head
        g.__DAnchorPoint = anchorOn and head or nil
        g.__DStretchVec = STEALTH_POS - head
        g.__DMouseTarget = hrp
        updateAimM1(hrp)
        return
    end

    local off = CONFIG.Z_OFFSET or CONFIG.M1_OFFSET
    local yOff = rawget(g, "__DZHeadY")
    if type(yOff) == "number" then
        off = Vector3.new(off.X, yOff, off.Z)
    end
    local head = pos + off
    g.__DTrailTo = head
        g.__DAnchorPoint = anchorOn and head or nil
    g.__DStretchVec = STEALTH_POS - head
    g.__DMouseTarget = hrp
    local d = pos - head
    local dir = (d.Magnitude > 0.01) and d.Unit or Vector3.new(0, -1, 0)
    g.__DTrailAim = dir
    g.__DMouseHitPos = pos
    local pitch = math.deg(math.asin(math.clamp(dir.Y, -1, 1)))
    aimInfo = ("aim %s head %.0f,%.0f,%.0f pitch %.0f°"):format(
        hrp.Parent and hrp.Parent.Name or "?", off.X, off.Y, off.Z, pitch)
end

local function fireFeedback(fb, text, ok)
    fb.btn.Text = text
    fb.grad.Color = ok and ColorSequence.new(C.ok, C.okB)
        or ColorSequence.new(rgb(96, 99, 120), rgb(70, 72, 92))
    tween(fb.bg, 0.15, { BackgroundTransparency = 0 })
    task.delay(1.1, function()
        if alive and not busy then
            fb.btn.Text = fb.text
            fb.grad.Color = ColorSequence.new(fb.colA, fb.colB)
        end
    end)
end

local function releaseHook()
    if anchorOn and alive and targetRoot() then
        burst = true
        aimMode = anchorMode
        updateAim(targetRoot())
        return
    end
    g.__DMouseHitPos = nil
    g.__DMouseTarget = nil
    burst = false
    aimMode = "m1"
    g.__DTrailAim = nil
    g.__DStretchVec = nil
    g.__DTrailTo = stealthOn and STEALTH_POS or nil
end

local function castSkill(fb, name, mode, perform)
    if busy then return end
    local thrp = targetRoot()
    if not thrp then
        flashTarget(selectedPlayer and "Target has no character" or "Select a player first")
        return
    end
    local tool = findTool()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (tool and hum) then
        fireFeedback(fb, "No Dragon fruit", false)
        return
    end
    if not installMouseOverride() then
        fireFeedback(fb, "Mouse hook failed", false)
        return
    end

    busy = true
    fb.btn.Text = "Casting..."
    tween(fb.bg, 0.15, { BackgroundTransparency = 0.35 })

    task.spawn(function()
        local started = false
        local ok, err = pcall(function()
            if tool.Parent ~= char then
                hum:EquipTool(tool)
                task.wait(0.3)
            end
            bindRemotes()

            local isT = tool:FindFirstChild("IsTransformed")
            local transformed = isT and isT.Value

            if not installStretchOverride() then
                log("body stretch unavailable (no Eastern dragon module), head-on-target only")
            end
            g.__DTrailSent = 0
            aimMode = mode
            burst = true
            updateAim(thrp)
            if transformed then
                task.wait(WARMUP)
            else
                task.wait()
            end

            if not alive then return end
            started = perform(tool, tool:FindFirstChild("DragonClient"), tool:FindFirstChild("Holding"))
            task.wait(TAIL)
            if started then
                log(("%s cast (%s, %s), trail rewritten %d times"):format(name, transformed and "transformed" or "human", aimInfo, rawget(g, "__DTrailSent") or 0))
            else
                log("Game did not run " .. name .. " (cooldown / busy / stunned / low energy / another skill?)")
            end
        end)
        releaseHook()
        busy = false
        if not alive then return end
        if not ok then
            log(name .. " failed: " .. tostring(err))
            fireFeedback(fb, "Failed", false)
        elseif started then
            fireFeedback(fb, "Done ✓", true)
        else
            fireFeedback(fb, "Cooldown", false)
        end
    end)
end

local function fireDragonM1()
    castSkill(M1Fire, "M1", "m1", function(tool, dc, holding)
        local m1a = dc and dc:FindFirstChild("M1Active")
        local haim = dc and dc:FindFirstChild("HeadAimModeActive")
        local isT = tool:FindFirstChild("IsTransformed")
        local transformed = isT and isT.Value and haim ~= nil
        local started = false
        local t0 = os.clock()
        tool:Activate()
        task.wait(0.12)
        tool:Deactivate()

        if transformed then
            while os.clock() - t0 < 0.8 do
                if haim.Value or (holding and holding.Value) then started = true break end
                task.wait()
            end
            if started then
                local t1 = os.clock()
                while os.clock() - t1 < 4 and (haim.Value or (holding and holding.Value)) do
                    task.wait()
                end
            end
            return started
        end

        while os.clock() - t0 < 2 do
            local active = (m1a and m1a.Value) or (holding and holding.Value)
            if active then started = true end
            if started and not active then break end
            if not started and os.clock() - t0 > 0.6 then break end
            task.wait()
        end
        return started
    end)
end

local casCache = setmetatable({}, { __mode = "k" })
local function getCasFunc(tool)
    local f = casCache[tool]
    if f then return f end
    for _, fn in ipairs(getgc()) do
        if type(fn) == "function" and islclosure(fn) and debug.info(fn, "n") == "casFunc" then
            for _, u in pairs(debug.getupvalues(fn)) do
                if u == tool then
                    casCache[tool] = fn
                    return fn
                end
            end
        end
    end
    return nil
end

local function fireDragonZ()
    castSkill(ZFire, "Z", "z", function(tool, dc, holding)
        local cas = getCasFunc(tool)
        if not cas then error("casFunc (game skill handler) not found") end
        local zA = dc and dc:FindFirstChild("ZActive")
        local zClient = zA and zA:FindFirstChild("ZActiveClient")
        local ended = zA and zA:FindFirstChild("FullyEnded")
        local char = LocalPlayer.Character
        local busyV = char and char:FindFirstChild("Busy")
        local stunV = char and char:FindFirstChild("Stun")

        local function blocked()
            return (busyV and busyV.Value) or (stunV and stunV.Value > 0) or (holding and holding.Value)
                or (zA and zA.Value) or (zClient and zClient.Value) or false
        end
        local tw = os.clock()
        while os.clock() - tw < 3 and blocked() do
            task.wait()
        end
        if blocked() then
            log("Z skipped: character still busy / stunned / holding")
            return false
        end

        local be, fake, t0
        local started = false
        for attempt = 1, 3 do
            be = Instance.new("BindableEvent")
            fake = {
                KeyCode = Enum.KeyCode.Z,
                UserInputState = Enum.UserInputState.Begin,
                Changed = be.Event,
                Position = UserInputService:GetMouseLocation(),
            }
            activeSkillInput = {Input = fake, Signal = be} -- Winter Soul cleanup ownership
            t0 = os.clock()
            task.spawn(cas, "DevilFruit", Enum.UserInputState.Begin, fake, Enum.KeyCode.Z)
            while os.clock() - t0 < 0.5 do
                if (holding and holding.Value) or (zClient and zClient.Value) then
                    started = true
                    break
                end
                task.wait()
            end
            if started then break end
            fake.UserInputState = Enum.UserInputState.End
            be:Fire("UserInputState")
            task.delay(1, function() be:Destroy() end)
            log(("Z press %d not accepted, retrying"):format(attempt))
            task.wait(0.15)
        end
        if not started then
            return false
        end

        zLiveStart = t0
        local left = zHold - (os.clock() - t0)
        if left > 0 then task.wait(left) end

        zLiveStart = nil
        fake.UserInputState = Enum.UserInputState.End
        be:Fire("UserInputState")
        task.delay(1, function() be:Destroy() end)

        local t1 = os.clock()
        while os.clock() - t1 < 8 do
            local active = (zA and zA.Value) or (ended and not ended.Value) or (zClient and zClient.Value)
                or (holding and holding.Value) or (busyV and busyV.Value)
            if not active and os.clock() - t1 > 0.5 then break end
            task.wait()
        end
        log(("Z finished %.2fs after release"):format(os.clock() - t1))
        return true
    end)
end




local function cleanup()
    anchorOn = false
    g.__DAnchorPoint = nil
    if not alive then return end
    if activeSkillInput then
        pcall(function()activeSkillInput.Input.UserInputState=Enum.UserInputState.End;activeSkillInput.Signal:Fire('UserInputState')end)
        activeSkillInput=nil
    end
    local tool=findTool();if tool then pcall(function()tool:Deactivate()end)end
    alive = false
    stealthOn = false
    burst = false
    g.__DTrailTo = nil
    g.__DTrailAim = nil
    g.__DMouseHitPos = nil
    g.__DMouseTarget = nil
    g.__DStraight = nil
    g.__DStretchVec = nil
    g.__DTrailRem = nil
    g.__DTrailAimRem = nil
    for _, c in ipairs(conns) do
        pcall(function() c:Disconnect() end)
    end
    conns = {}
    if ScreenGui then ScreenGui:Destroy() end
    if g.__DTrailCleanup == cleanup then
        g.__DTrailCleanup = nil
    end
end
g.__DTrailCleanup = cleanup
g.__DTrailFireM1 = fireDragonM1
g.__DTrailFireZ = fireDragonZ
g.__DTrailSelect = function(name) setSelected(Players:FindFirstChild(name)) end
g.__DTrailSetStraight = setStraight
g.__DTrailSetStealth = setStealth




task.spawn(function()
    local lastRebind, lastDist = 0, 0
    while alive do
        local now = os.clock()

        if now - lastRebind >= 0.5 then
            lastRebind = now
            bindRemotes()
        end

        if burst or anchorOn then
            local hrp = targetRoot()
            if hrp then updateAim(hrp) end
        elseif stealthOn then
            g.__DTrailTo = STEALTH_POS
        end

        if zLiveStart or ZLiveFill.Size.X.Scale > 0 then
            paintZBar()
        end

        if now - lastDist >= 0.5 then
            lastDist = now
            updateDistances()
        end

        task.wait()
    end
end)

log("GUI loaded")
local function setAnchor(on)
    anchorOn = on == true
    if anchorOn then
        assert(targetRoot(), 'Select a living player first')
        assert(findTool(), 'Dragon fruit is not available')
        assert(installMouseOverride(), 'Native Mouse hook unavailable')
        installStraightOverride()
        installStretchOverride()
        if not installAnchorRig() then log('Local Eastern rig anchoring unavailable; remote trail and camera anchor remain available') end
        aimMode = anchorMode; burst = true; updateAim(targetRoot())
    else
        g.__DAnchorPoint = nil
        releaseHook()
        if activeSkillInput then
            pcall(function() activeSkillInput.Input.UserInputState=Enum.UserInputState.End;activeSkillInput.Signal:Fire('UserInputState') end)
        end
    end
end
return {SetAnchor=setAnchor,SetAnchorMode=function(mode)anchorMode=mode;aimMode=mode end,
    SetHeadHeight=function(height)CONFIG.M1_TRAIL_OFFSET=Vector3.new(0,height,0);CONFIG.M1_OFFSET=CONFIG.M1_TRAIL_OFFSET;CONFIG.Z_OFFSET=Vector3.new(10,height,35)end,
    SetEnabled=setStraight,SetStealth=setStealth,Select=function(name)setSelected(Players:FindFirstChild(name))end,FireM1=fireDragonM1,FireZ=fireDragonZ,SetHold=function(v)zHold=v end,Destroy=cleanup,IsEnabled=function()return straightOn end}

end
local coreOk,api=pcall(createCore)
if not coreOk then notify('Dragon core could not start: '..tostring(api));return end
local Players=game:GetService('Players')
local player=Players.LocalPlayer
local Run=game:GetService('RunService')
local selected, enabled, saved, cameraTarget
local cameraDistance=18
local window=Rayfield:CreateWindow({Name='Dragon Anchor · experiment',LoadingTitle='Dragon Anchor',LoadingSubtitle='by Darling',
    ConfigurationSaving={Enabled=false},Discord={Enabled=false},KeySystem=false})
local tab=window:CreateTab('Experiment', 'crosshair')
local function names()
    local list={}
    for _,p in Players:GetPlayers()do if p~=player then list[#list+1]=p.Name end end
    table.sort(list);return list
end
local function rootOf(p)
    local c=p and p.Parent and p.Character
    local h=c and c:FindFirstChildOfClass('Humanoid')
    return h and h.Health>0 and c:FindFirstChild('HumanoidRootPart')or nil
end
local function restoreCamera()
    if saved then
        local s=saved;saved=nil
        pcall(function()
            s.Camera.CameraType=s.Type;s.Camera.CameraSubject=s.Subject
            s.Camera.CFrame=s.Frame;s.Camera.Focus=s.Focus;s.Camera.FieldOfView=s.Fov
        end)
    end
end
local function setEnabled(on)
    if on and enabled then return end
    if not on then
        enabled=false;pcall(api.SetAnchor,false);restoreCamera();return
    end
    assert(rootOf(selected),'Select a living player')
    local camera=workspace.CurrentCamera
    assert(camera,'Camera unavailable')
    api.SetAnchor(true)
    enabled=true
    saved={Camera=camera,Type=camera.CameraType,Subject=camera.CameraSubject,Frame=camera.CFrame,Focus=camera.Focus,Fov=camera.FieldOfView}
    camera.CameraType=Enum.CameraType.Scriptable
end
local picker=tab:CreateDropdown({Name='Target player',Options=names(),CurrentOption={},MultipleOptions=false,Flag='DragonAnchorTarget',Callback=function(option)
    local name=type(option)=='table'and option[1]or option
    local was=enabled;setEnabled(false)
    selected=Players:FindFirstChild(name or '')
    if selected then api.Select(selected.Name)end
    if was then local ok,why=pcall(setEnabled,true);if not ok then notify(why)end end
end})
local toggle
toggle=tab:CreateToggle({Name='Keep head and camera at target',CurrentValue=false,Flag='DragonAnchorEnabled',Callback=function(on)
    local ok,why=pcall(setEnabled,on)
    if not ok then setEnabled(false);notify(why);if toggle then toggle:Set(false)end end
end})
tab:CreateDropdown({Name='Head aim mode',Options={'M1','Z'},CurrentOption={'M1'},MultipleOptions=false,Flag='DragonAnchorMode',Callback=function(option)
    local mode=type(option)=='table'and option[1]or option;api.SetAnchorMode(mode=='Z'and'z'or'm1')
end})
tab:CreateSlider({Name='Head height above target',Range={0,150},Increment=1,Suffix='studs',CurrentValue=100,Flag='DragonAnchorHeight',Callback=api.SetHeadHeight})
tab:CreateSlider({Name='Camera distance',Range={6,50},Increment=1,Suffix='studs',CurrentValue=18,Flag='DragonAnchorDistance',Callback=function(v)cameraDistance=v end})
tab:CreateButton({Name='Cast Dragon M1',Callback=api.FireM1})
tab:CreateButton({Name='Cast Dragon Z',Callback=api.FireZ})
tab:CreateButton({Name='Stop and restore camera',Callback=function()setEnabled(false);toggle:Set(false)end})
local function refresh()if not closed then picker:Refresh(names())end end
connections[#connections+1]=Players.PlayerAdded:Connect(refresh)
connections[#connections+1]=Players.PlayerRemoving:Connect(function(p)
    if p==selected then setEnabled(false);toggle:Set(false);selected=nil end
    task.defer(refresh)
end)
connections[#connections+1]=player.CharacterAdded:Connect(function()setEnabled(false);toggle:Set(false)end)
connections[#connections+1]=Run.RenderStepped:Connect(function()
    if not enabled then return end
    local root=rootOf(selected)
    local camera=workspace.CurrentCamera
    if not root or not camera or not saved or camera~=saved.Camera then
        setEnabled(false);toggle:Set(false);return
    end
    local point=root.Position+Vector3.new(0,2,0)
    camera.CameraType=Enum.CameraType.Scriptable
    camera.CFrame=CFrame.lookAt(point+Vector3.new(cameraDistance*.65,cameraDistance*.35,cameraDistance),point)
    camera.Focus=CFrame.new(point)
end)
local experiment={}
function experiment.Destroy()
    if closed then return end;closed=true
    setEnabled(false);api.Destroy()
    for _,c in connections do pcall(c.Disconnect,c)end
    for _,hook in Scope.Hooks do pcall(hook)end
    pcall(function()Rayfield:Destroy()end)
    if realGlobal.DragonAnchorExperiment==experiment then realGlobal.DragonAnchorExperiment=nil end
end
tab:CreateButton({Name='Unload experiment',Callback=experiment.Destroy})
realGlobal.DragonAnchorExperiment=experiment
notify('Select a player, enable the anchor, then test M1 or Z. Stop restores your camera.')
return experiment
