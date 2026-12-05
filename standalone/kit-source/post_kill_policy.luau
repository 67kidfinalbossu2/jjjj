-- Winter Soul Kit post-kill policy BEGIN
-- Requested differences: keep the original chase/attacks, search for 10 seconds after
-- a confirmed target death, then use the original hop routine if no target appeared.
local kitPostKillUntil,kitDeathLink,kitDeathHumanoid
local function resetKitPostKill()
    kitPostKillUntil=nil
    if kitDeathLink then kitDeathLink:Disconnect();kitDeathLink=nil end
    kitDeathHumanoid=nil
end
local function noteKitDeath(who)
    if not STATE.Running or STATE.HopQueued or STATE.Target~=who or STATE.Killed[who]then return end
    kitPostKillUntil=tick()+10
    skipTarget(true)
    STATE.NoTargetSince=tick()
    recordLog('Target','Target defeated. Searching for another player for 10 seconds.')
end
local function observeKitTargetDeath()
    local who=STATE.Target
    local hum=who and who.Character and who.Character:FindFirstChildOfClass('Humanoid')
    if hum~=kitDeathHumanoid then
        if kitDeathLink then kitDeathLink:Disconnect();kitDeathLink=nil end
        kitDeathHumanoid=hum
        if hum then kitDeathLink=ownedConnect(hum.Died,function()noteKitDeath(who)end)end
    end
    if hum and hum.Health<=0 then noteKitDeath(who)end
end
local originalKitExhaustionCheck=hopIfTargetsExhausted
hopIfTargetsExhausted=function()
    if kitPostKillUntil then return false end
    return originalKitExhaustionCheck()
end
local originalKitScan=scanServerPlayers
scanServerPlayers=function()
    observeKitTargetDeath()
    if STATE.Running and kitPostKillUntil and not STATE.HopQueued then
        if findTarget()then
            kitPostKillUntil=nil
        elseif Settings.AutoServerHop then
            STATE.NoTargetSince=kitPostKillUntil-10
            local left=math.max(0,kitPostKillUntil-tick())
            STATE.ScanStatus='Searching after kill · hop in '..math.ceil(left)..'s'
            if left<=0 then cancelHealthRetreat();smartHop(true)end
            return
        end
    end
    local result=originalKitScan()
    observeKitTargetDeath()
    return result
end
local originalKitMainLoop=mainLoop
mainLoop=function()
    observeKitTargetDeath()
    originalKitMainLoop()
    observeKitTargetDeath()
    if kitPostKillUntil and STATE.Target then
        local ok,valid=pcall(isTargetValid,STATE.Target,Settings.MaxDist)
        if ok and valid then kitPostKillUntil=nil;STATE.NoTargetSince=nil end
    end
    if kitPostKillUntil and Settings.AutoServerHop and tick()>=kitPostKillUntil and not STATE.HopQueued then scanServerPlayers()end
end
-- Winter Soul Kit post-kill policy END
