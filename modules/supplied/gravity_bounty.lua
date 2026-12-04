-- Darling Gravity Bounty v0.2.0.
-- Native Gravity protocol adapted from the user-supplied RJR source.

local function makeSettings()
-- All distances are studs. Gravity uses the subsequently supplied RJR protocol.
return {
    Version = '0.2.0',
    TweenDistance = 600, TweenSpeed = 300, MaxHorizontal = 30000,
    AttackRange = 60, ApproachDistance = 14,
    EquipDelay = 0.08, SettleTime = 0.25,
    GravityRecovery = 4, FailedGravityRetry = 1.5, FlightStopInterval = 0.2,
    GravityTimeout = 15, CooldownTimeout = 30,
    ArrivalTolerance = 120, ArrivalTimeout = 2,
    WaterMinY = 8, TargetOffset = 3.2,
    SkillHold = 0.1, SkillInterval = 0.25, M1Interval = 0.2,
    MinLevel = 0, MinBounty = 2500000, TeamCheck = true,
    ScanInterval = 0.15, SkipDuration = 60, MaxTargetTime = 90, NoDamageSeconds = 12,
    RetreatAt = 0.25, ReturnAt = 0.65, RetreatHeight = 650,
    AutoHop = true, NoTargetSeconds = 20, EmptyServerDelay = 0, ResumeAfterHop = true,
    HopMinPlayers = 1, HopMaxPlayers = 12, HopMaxAttempts = 10,
    IdleMinHeight = 650, IdleRiseDistance = 100, HopAscentSpeed = 200,
    Aimbot = true, CameraAim = true, Prediction = 0.08,
    AutoBuso = true, AutoPvP = true,
    Categories = {Sword = true, Gun = true, Melee = true, Fruit = true},
    Skills = {Sword = {'Z', 'X'}, Gun = {'Z', 'X'}, Melee = {'Z', 'X', 'C'}, Fruit = {'Z', 'X', 'C'}},
}

end

local NativeGravity=(function()
-- Protocol reference: user-supplied open-source RJR GravityTeleport.
-- Activation: F,true,target CFrame,aim,true. Exit: F,current root CFrame.
-- Multiple unnamed Humanoid RemoteFunctions are tried as in the supplied source.
-- One outstanding call per remote prevents slow servers from accumulating requests.
local Transport = {}
Transport.__index = Transport
function Transport.new(spawn)
    return setmetatable({Spawn = spawn or task.spawn, Sessions = {}, Destroyed = false}, Transport)
end

function Transport:Validate(tool, humanoid)
    if not tool or not tool.Parent then return false, 'Gravity tool unavailable' end
    local flight = tool:FindFirstChild('InFlight')
    if not flight or not flight:IsA('BoolValue') then return false, 'Gravity InFlight BoolValue unavailable' end
    local level = tool:FindFirstChild('Level')
    if level and tonumber(level.Value) and level.Value < 50 then return false, 'Gravity mastery 50 is required' end
    if not humanoid or humanoid.Health <= 0 or humanoid.Sit then return false, 'Living, unseated character required' end
    local remotes = {}
    for _, remote in humanoid:GetChildren() do
        if remote:IsA('RemoteFunction') and remote.Name == '' then table.insert(remotes, remote) end
    end
    if #remotes == 0 then return false, 'Native Gravity skill remotes unavailable' end
    return true, {Tool = tool, Flight = flight, Humanoid = humanoid, Remotes = remotes,
        Pending = {}, Calls = 0, Failures = 0, Errors = {}}
end

function Transport:Dispatch(session, args, kind, spawn)
    if self.Destroyed then return 0 end
    local sent = 0
    for _, remote in session.Remotes do
        if remote.Parent == session.Humanoid and not session.Pending[remote] then
            local call = {Kind = kind}
            session.Pending[remote] = call
            session.Calls += 1; sent += 1
            (spawn or self.Spawn)(function()
                -- Cancelled queued activations must never run after Stop/Destroy.
                if self.Destroyed or (kind == 'Begin' and session.Cancelled) then
                    session.Pending[remote] = nil; return
                end
                call.Entered = true
                local ok, why = pcall(remote.InvokeServer, remote, table.unpack(args, 1, args.n))
                if not ok then
                    session.Failures += 1
                    session.Errors[remote] = tostring(why)
                end
                if session.Pending[remote] == call then session.Pending[remote] = nil end
            end)
        end
    end
    return sent
end

function Transport:Begin(tool, humanoid, root, goal, aim)
    assert(not self.Destroyed, 'Gravity transport destroyed')
    assert(not self.Session, 'Previous Gravity session has not been finalized')
    local ok, session = self:Validate(tool, humanoid)
    assert(ok, session)
    assert(not session.Flight.Value, 'Already in Gravity flight')
    session.Root, session.Character, session.Goal = root, humanoid.Parent, goal
    self.Session = session
    table.insert(self.Sessions, session)
    self:Dispatch(session, table.pack('F', true, goal, aim or goal.Position, true), 'Begin')
    return session
end

function Transport:Adopt(tool, humanoid, root)
    if self.Session then return self.Session end
    local ok, session = self:Validate(tool, humanoid)
    assert(ok, session)
    session.Root, session.Character = root, humanoid.Parent
    self.Session = session; table.insert(self.Sessions, session)
    return session
end

function Transport:Cancel()
    if self.Session then self.Session.Cancelled = true end
end

function Transport:Stop(spawn)
    local session = self.Session
    if not session then return 0 end
    session.Cancelled = true
    if not session.Root.Parent or session.Humanoid.Parent ~= session.Character then return 0 end
    return self:Dispatch(session, table.pack('F', session.Root.CFrame), 'End', spawn)
end

function Transport:Pending()
    local n = 0
    for _ in pairs(self.Session and self.Session.Pending or {}) do n += 1 end
    return n
end

function Transport:Finish()
    local s = self.Session
    if not s then return end
    assert(self:Pending() == 0, 'Native Gravity requests still pending')
    assert(not (s.Flight.Parent and s.Flight.Value), 'Gravity flight is still active')
    self.Session = nil
    for i = #self.Sessions, 1, -1 do if self.Sessions[i] == s then table.remove(self.Sessions, i) end end
end

function Transport:DiscardCharacter(character)
    local s = self.Session
    if s and s.Character ~= character then s.Cancelled = true; self.Session = nil end
    for i = #self.Sessions, 1, -1 do
        if self.Sessions[i].Character ~= character then table.remove(self.Sessions, i) end
    end
end

function Transport:Destroy()
    if self.Destroyed then return end
    self:Cancel()
    -- A dispatched InvokeServer cannot be unsent. Attempt an owned release;
    -- the caller must not interpret destruction as a server acknowledgment.
    if self.Session and self.Session.Flight.Parent and self.Session.Flight.Value then
        self:Stop(function(fn) coroutine.wrap(fn)() end)
    end
    self.Destroyed = true
    self.Session = nil; table.clear(self.Sessions)
end
return Transport

end)()

local Controller=(function()
-- Synchronous state machine. No task.delay, yielded action, or competing loop owns input.
local Controller = {}
Controller.__index = Controller

function Controller.new(adapter, settings)
    return setmetatable({
        Adapter = adapter, Settings = settings, Running = false, Phase = 'Idle',
        Status = 'Ready', TargetId = nil, Skipped = {}, Logs = {}, Held = {},
        NextScan = 0, NextAttack = 0, ToolCursor = 0, SkillCursors = setmetatable({}, {__mode = 'k'}),
        Requests = 0, Transfers = 0, Failures = 0, Now = 0,
    }, Controller)
end

function Controller:Log(message)
    table.insert(self.Logs, 1, {At = self.Now, Text = message})
    if #self.Logs > 40 then table.remove(self.Logs) end
    if self.OnLog then pcall(self.OnLog,message)end
end

function Controller:SetPhase(phase, status)
    self.Phase, self.Status, self.PhaseAt = phase, status or phase, self.Now
end

function Controller:ReleaseAll()
    local failures = {}
    for key in pairs(self.Held) do
        local ok, why = pcall(self.Adapter.Release, self.Adapter, key)
        if ok then self.Held[key] = nil else table.insert(failures, key .. ': ' .. tostring(why)) end
    end
    return #failures == 0, table.concat(failures, '; ')
end

function Controller:ClearInputs()
    local ok, why = self:ReleaseAll()
    assert(ok, 'Input release failed: ' .. why)
end

function Controller:Press(key)
    assert(not self.Held[key], 'Input already owned: ' .. key)
    -- Record ownership before calling an input API; it can fail after dispatch.
    self.Held[key] = true
    self.Adapter:Press(key)
end

function Controller:Release(key)
    if self.Held[key] then
        self.Adapter:Release(key)
        self.Held[key] = nil
    end
end

function Controller:Fault(reason)
    self.Running = false
    self.Hopping=nil;pcall(self.Adapter.CancelHop,self.Adapter)
    pcall(self.Adapter.CancelGravity, self.Adapter)
    if self.Transfer then self.Transfer.Recovering = true end
    local ok, cleanup = self:ReleaseAll()
    pcall(self.Adapter.ClearAim, self.Adapter)
    pcall(self.Adapter.RestoreMovement, self.Adapter)
    self.Skill = nil
    self.Failures += 1
    self:SetPhase('Paused', reason .. (ok and '' or ' | Input release failed: ' .. cleanup))
    self:Log(self.Status)
end

function Controller:Start()
    if self.Hopping then self.Adapter:CancelHop();self.Hopping,self.HopNeedsStart=nil,nil;self.Adapter:EndIdle()end
    if self.Running then return end
    local ok, reason = self:ReleaseAll()
    if not ok then self:Fault('Cannot restart until input releases: ' .. reason); return end
    -- A previously interrupted flight must be recovered before movement/combat.
    if self.Transfer then
        self.Adapter:CancelGravity()
        self.Transfer.Recovering = true
        self.Transfer.Deadline = self.Now + self.Settings.GravityTimeout
        self.Transfer.TimedOut = nil
        self:SetPhase('RecoverFlight', 'Recovering interrupted Gravity flight')
    else self:SetPhase('Searching', 'Searching for an eligible target') end
    self.Running = true
    self:Log('Started')
end

function Controller:Stop()
    self.Running = false
    self.Adapter:CancelGravity()
    self.Adapter:CancelHop();self.Hopping,self.PendingHop=nil,nil
    local ok, why = self:ReleaseAll()
    self.Adapter:ClearAim()
    self.Adapter:RestoreMovement()
    self.Skill = nil
    if self.Transfer then self.Transfer.Recovering = true end
    self:SetPhase('Paused', ok and 'Paused' or ('Input release failed: ' .. why))
    self:Log(self.Status)
end

function Controller:Skip(reason,keepPreference)
    if self.TargetId then self.Skipped[self.TargetId] = self.Now + self.Settings.SkipDuration end
    self.TargetId, self.TargetToken, self.Skill = nil, nil, nil
    self.ProgressAt,self.ProgressHealth,self.WasInRange=nil,nil,nil
    if not keepPreference then self.PreferredTarget=nil end
    local ok, why = self:ReleaseAll()
    self.Adapter:ClearAim()
    self.Adapter:RestoreMovement()
    if not ok then self:Fault('Skip input cleanup: ' .. why); return end
    if self.Transfer then
        self.Adapter:CancelGravity()
        self.Transfer.Recovering = true
        self.Transfer.Deadline = self.Now + self.Settings.GravityTimeout
        self.Transfer.TimedOut = nil
        self:SetPhase('RecoverFlight', 'Skipped target; finishing flight exit first')
    elseif self.Running then self:SetPhase('Searching', 'Target skipped') end
    self.NextScan = 0
    self:Log(reason or'Target skipped')
end

function Controller:Select(target)
    self.TargetId,self.TargetToken,self.TargetAt=target.Id,target.Token,self.Now
    self.NoTargetSince,self.TransferMisses=nil,0
    self.ProgressAt,self.ProgressHealth,self.WasInRange=nil,nil,nil
    self.Adapter:EndIdle()
    self:Log('Target: '..target.Name)
    self:SetPhase('Chasing','Target acquired')
end

function Controller:HopStep(dt)
    if self.HopNeedsStart then
        self.HopNeedsStart=nil
        local ok,why=self.Adapter:Hop()
        if not ok then self.Hopping=false;self.Status=tostring(why);return end
    end
    if not self.HopManual and self.Running and self.Now>=(self.NextScan or 0)then
        self.NextScan=self.Now+self.Settings.ScanInterval
        local candidate=self.Adapter:Choose(self.Skipped,self.PreferredTarget)
        if candidate then
            self.Adapter:CancelHop();self.Hopping=false;self:Select(candidate)
            self:Log('New target found; pending automatic hop cancelled');return
        end
    end
    if not self.Adapter:HopActive()then
        self.Hopping=false;self.NextScan=0;self.Adapter:EndIdle();return
    end
    self.Adapter:ClearAim();self.Adapter:IdleRise('Hop',dt)
    self:SetPhase('ServerHop',self.Adapter.HopStatus or'Ascending while changing server')
end

-- Native protocol follows the supplied RJR GravityTeleport / InFlight logic.
function Controller:GravityStep(s)
    local a, c, now = self.Transfer, self.Settings, self.Now
    if s.OwnToken ~= a.OwnToken or not s.Alive then
        self:ClearInputs(); self.Adapter:RestoreMovement(); self.Adapter:EndFlight()
        self.Transfer = nil
        self:SetPhase('Waiting', 'Character changed; old Gravity session discarded')
        return
    end
    if not a.Recovering and (not s.Target or s.Target.Id ~= a.TargetId or s.Target.Token ~= a.TargetToken) then
        a.Recovering = true
        self:SetPhase('RecoverFlight', 'Target changed; finishing owned flight first')
    end
    if a.Recovering and not a.Started then
        self.Transfer = nil; self.Adapter:RestoreMovement()
        self:SetPhase('Searching', 'Cancelled before activation'); return
    end
    if self.Phase == 'EquipGravity' then
        if s.Equipped ~= a.Tool or now < a.EquipAt then return end
        if now >= a.Deadline then self:Fault('Gravity preparation timed out: ' .. tostring(s.FlightReason)); return end
        if s.Flight == 'Unknown' then
            self.Status = 'Gravity tool has no readable InFlight state'; return
        end
        if s.Flight == 'Active' then
            a.Started, a.Recovering, a.SawFlight = true, true, true
            self:SetPhase('RecoverFlight', 'Ending existing Gravity flight first'); return
        end
        if s.FCooldown == 'Cooling' or now < (self.NextGravityAt or 0) then
            self.Status = 'Gravity F cooling down; no teleport request'; return
        end
        if s.Busy or s.Stunned then self.Status = 'Waiting for current action before Gravity'; return end
        a.Started, a.StartedAt, a.Deadline = true, now, now + c.GravityTimeout
        a.Destination = self.Adapter:BeginGravity(s.Target.Position)
        self:SetPhase('CastGravity', 'Native Gravity cast sent; waiting for InFlight')
        return
    end
    local pending = self.Adapter:GravityPending()
    if s.Flight == 'Active' then
        a.QuietSince = nil
        a.SawFlight = true
        if not a.LastStopAt or now - a.LastStopAt >= c.FlightStopInterval then
            self.Adapter:StopGravity()
            a.LastStopAt = now
        end
        if not a.Recovering then self:SetPhase('ExitGravity', 'Flight active; retrying the native stop after cast completion') end
    end
    if now >= a.Deadline and (pending > 0 or s.Flight ~= 'Inactive') then
        -- Keep the session for cleanup: a timed-out InvokeServer can reply late.
        -- Paused ticks continue only cancellation of that owned flight.
        if not a.TimedOut then
            a.TimedOut, a.Recovering = true, true
            self:Fault('Gravity acknowledgement timed out; monitoring late flight cleanup')
        end
        return
    end
    if pending > 0 then a.QuietSince = nil; self.Status = 'Waiting for native Gravity request completion'; return end
    if s.Flight == 'Unknown' then self.Status = 'Waiting for native InFlight feedback'; return end
    if s.Flight == 'Active' or s.Busy or s.Stunned then a.QuietSince = nil; return end
    if not a.SawFlight and now - (a.StartedAt or now) < 0.3 then return end
    local near = a.Destination and self.Adapter:Near(a.Destination, c.ArrivalTolerance)
    if not a.Recovering and (not a.SawFlight or not near) then a.Missed = true end
    if s.FCooldown == 'Cooling' then self.Status = 'Flight ended; waiting for F cooldown before weapon handoff'; return end
    a.QuietSince = a.QuietSince or now
    if now - a.QuietSince < c.SettleTime then return end
    self.Adapter:RestoreMovement(); self.Adapter:EndFlight()
    self.Transfer = nil
    self.NextAttack, self.NextGravityAt = now + c.EquipDelay, now + c.GravityRecovery
    if a.Missed then
        self.TransferMisses = (self.TransferMisses or 0) + 1
        self.NextGravityAt = now + c.FailedGravityRetry
        self:Log('Gravity did not confirm arrival; attempt ' .. self.TransferMisses .. '/2')
        if self.TransferMisses >= 2 then self:Skip(); return end
    elseif not a.Recovering then self.Transfers += 1; self.TransferMisses = 0 end
    self:SetPhase(self.Running and 'Chasing' or 'Paused', 'Gravity InFlight is false; equipment unlocked')
end

function Controller:CombatStep(s)
    local c, now = self.Settings, self.Now
    local skill = self.Skill
    if skill then
        if s.Equipped ~= skill.Tool then
            if not skill.Done and now - skill.At < 0.6 then return end
            self:ClearInputs(); self.Skill = nil; self.NextAttack = now + c.SkillInterval; return
        end
        self.Adapter:Aim(s.Target, skill.Kind)
        if skill.Key and self.Held[skill.Key] then
            if now < skill.ReleaseAt then return end
            self:Release(skill.Key)
            skill.ReleasedAt = now
            return
        end
        if s.Busy or s.Stunned then
            if now - skill.At > 10 then self:Skip('Combat action stalled; released input and selecting another player') end
            return
        end
        if skill.Done then
            if now < (skill.ReleasedAt or skill.At) + c.EquipDelay then return end
            self.Skill, self.NextAttack = nil, now + c.SkillInterval
            return
        end
        if now < skill.At + c.EquipDelay then return end
        self.Adapter:Aim(s.Target, skill.Kind)
        local choices = c.Skills[skill.Kind] or {}
        local cursor = self.SkillCursors[skill.Tool] or 0
        for i = 1, #choices do
            local index = (cursor + i - 1) % #choices + 1
            local key = choices[index]
            if self.Adapter:Cooldown(skill.Tool, key) == 'Ready' then
                self:Press(key)
                self.LastCombatAt = now
                skill.Key, skill.ReleaseAt, skill.Done = key, now + c.SkillHold, true
                self.SkillCursors[skill.Tool] = index
                self.Requests += 1
                self.Status = skill.Kind .. ' · ' .. key
                return
            end
        end
        if self.Adapter:CanM1(skill.Tool) then
            self.Adapter:Click(skill.Tool)
            self.LastCombatAt = now
            self.Requests += 1
            self.Status = skill.Kind .. ' · M1 request'
            skill.Done, skill.ReleasedAt = true, now + c.M1Interval
        elseif now - skill.At > 0.6 then
            skill.Done = true
            self.Status = skill.Kind .. ' · no ready skills'
        end
        return
    end
    if now < self.NextAttack or s.Busy or s.Stunned then return end
    local tools = self.Adapter:CombatTools(c.Categories)
    if #tools == 0 then self.Status = 'No enabled combat tools found'; return end
    self.ToolCursor = self.ToolCursor % #tools + 1
    local selected = tools[self.ToolCursor]
    self.Adapter:Equip(selected.Tool)
    self.Skill = {Tool = selected.Tool, Kind = selected.Kind, At = now}
end

function Controller:Tick(now, dt)
    self.Now = now
    if self.Hopping and not self.Transfer then self:HopStep(dt);return end
    -- Retry failed key-up while paused; never issue any new key-down here.
    if not self.Running then
        if next(self.Held) then self:ReleaseAll() end
        if self.Transfer then
            local sample = self.Adapter:Read(self.TargetId)
            if self.Transfer.Started then self.Transfer.Recovering = true; self:GravityStep(sample)
            else self.Transfer = nil end
        end
        return
    end
    local s, c = self.Adapter:Read(self.TargetId), self.Settings
    self.Snapshot = s
    if self.Transfer then self:GravityStep(s); return end
    if self.OwnToken and self.OwnToken ~= s.OwnToken then
        self:ClearInputs(); self.Adapter:RestoreMovement(); self.Skill = nil
        self.TargetId, self.TargetToken = nil, nil
    end
    self.OwnToken = s.OwnToken
    if not s.Alive then
        self:ClearInputs(); self.Adapter:ClearAim(); self.Skill = nil
        self:SetPhase('Waiting', 'Waiting for a living character'); return
    end
    if s.InputError then self:Fault('Input failed: ' .. s.InputError); return end
    if self.TargetId and (not s.Target or s.Target.Token ~= self.TargetToken) then
        self:Skip(s.TargetFailure=='Defeated'and'Target defeated; selecting another player'or'Target unavailable; selecting another player')
        if self.Transfer then return end
    end
    if not self.TargetId then
        self.Adapter:ClearAim()
        self.Adapter:IdleRise('Search',dt)
        if now < self.NextScan then return end
        self.NextScan = now + c.ScanInterval
        for id, untilTime in pairs(self.Skipped) do if now >= untilTime then self.Skipped[id] = nil end end
        local target = self.Adapter:Choose(self.Skipped, self.PreferredTarget)
        if target then
            self:Select(target)
        else
            self.NoTargetSince = self.NoTargetSince or now
            local scan=self.Adapter.LastScan
            local detail=scan and scan.BountyFilter and(' · '..scan.BountyFilter..' below bounty filter')or''
            self:SetPhase('Searching', 'Ascending while scanning'..detail..(not c.AutoHop and' · auto hop is off'or''))
            local exhausted=scan and scan.Others>0 and scan.Defeated+scan.Skipped>=scan.Others
            local delay=scan and scan.Others==0 and c.EmptyServerDelay or c.NoTargetSeconds
            if c.AutoHop and(exhausted or now-self.NoTargetSince>=delay)then self:RequestHop(false) end
        end
        return
    end
    if now - self.TargetAt > c.MaxTargetTime then self:Skip(); return end
    if type(s.Target.Health)=='number'and s.Target.Distance<=c.AttackRange then
        if not self.WasInRange or not self.ProgressHealth or s.Target.Health<self.ProgressHealth then self.ProgressAt=now end
        self.WasInRange,self.ProgressHealth=true,s.Target.Health
        if now-(self.ProgressAt or now)>=c.NoDamageSeconds then self:Skip('No damage progress; selecting another player');return end
    else self.WasInRange=false end
    if s.HealthFraction <= c.RetreatAt then self.Retreating = true end
    if self.Retreating then
        self:ClearInputs(); self.Skill = nil; self.Adapter:ClearAim()
        if s.HealthFraction >= c.ReturnAt then self.Retreating = false
        else self:SetPhase('Retreating', 'Recovering health'); self.Adapter:Retreat(dt); return end
    end
    if s.Flight == 'Active' then
        if not s.Gravity then self:Fault('Flight is active but Gravity tool is unavailable'); return end
        self:ClearInputs(); self.Skill = nil
        self.Transfer = {OwnToken = s.OwnToken, Tool = s.Gravity, Started = true, Recovering = true,
            SawFlight = true, Deadline = now + c.CooldownTimeout}
        self.Adapter:Equip(s.Gravity)
        self:SetPhase('RecoverFlight', 'Recovering existing flight before combat'); return
    end
    if s.Target.Distance >= c.TweenDistance and s.Gravity then
        if s.Busy or s.Stunned or now-(self.LastCombatAt or -math.huge)<0.5 then
            self:ClearInputs();self.Skill=nil
            self.Status='Waiting for the combat action to finish before equipping Gravity'
            return
        end
        self:ClearInputs(); self.Skill = nil; self.Adapter:ClearAim(); self.Adapter:RestoreMovement()
        self.Transfer = {OwnToken = s.OwnToken, TargetId = s.Target.Id, TargetToken = s.Target.Token,
            Tool = s.Gravity, EquipAt = now + c.EquipDelay, Deadline = now + c.CooldownTimeout}
        self.Adapter:Equip(s.Gravity)
        self:SetPhase('EquipGravity', 'Equipping Gravity for long-distance travel'); return
    end
    self.Adapter:Chase(s.Target.Position, dt)
    if s.Target.Distance > c.AttackRange then
        self:ClearInputs(); self.Skill = nil
        self:SetPhase('Chasing', s.Gravity and 'Closing distance' or 'Gravity unavailable; using tween movement')
        return
    end
    if s.LocalProtected then self:ClearInputs(); self.Skill = nil; self.Adapter:ClearAim(); self.Status = 'Waiting for local PvP / safe-zone protection'; return end
    self:SetPhase('Hunting', self.Status)
    self:CombatStep(s)
end

function Controller:Step(now, dt)
    local ok, reason = xpcall(function() self:Tick(now, math.min(dt, 0.1)) end, debug.traceback)
    if not ok then self:Fault('Controller error: ' .. tostring(reason)) end
end

function Controller:RequestHop(manual)
    if self.Hopping then return end
    self:ClearInputs();self.Skill=nil;self.Adapter:ClearAim()
    self.TargetId,self.TargetToken=nil,nil
    self.Hopping,self.HopNeedsStart,self.HopManual=true,true,manual~=false
    if self.Transfer then
        self.Adapter:CancelGravity();self.Transfer.Recovering=true
        self.Status='Hop queued until Gravity exits'
    else self:SetPhase('ServerHop','Preparing server hop · ascending')end
    self:Log(self.Status)
end

return Controller

end)()

local createMouseBridge=(function()
-- Adapt only the game's native Mouse table, keeping original writes/restoration.
return function(mouse)
    if type(mouse) ~= 'table' then return nil, 'Native Mouse module unavailable' end
    local prior = getmetatable(mouse)
    if prior ~= nil and type(prior) ~= 'table' then return nil, 'Native Mouse metatable is protected' end
    local stored = {Hit = rawget(mouse, 'Hit'), Target = rawget(mouse, 'Target')}
    local meta = table.clone(prior or {})
    local part, hit
    local function original(t, k)
        if stored[k] ~= nil then return stored[k] end
        local index = prior and prior.__index
        if type(index) == 'function' then return index(t, k) end
        return type(index) == 'table' and index[k] or nil
    end
    meta.__index = function(t, k)
        if k == 'Hit' then return hit or original(t, k) end
        if k == 'Target' then return part or original(t, k) end
        local index = prior and prior.__index
        if type(index) == 'function' then return index(t, k) end
        return type(index) == 'table' and index[k] or nil
    end
    meta.__newindex = function(t, k, v)
        if k == 'Hit' or k == 'Target' then stored[k] = v; return end
        local index = prior and prior.__newindex
        if type(index) == 'function' then index(t, k, v)
        elseif type(index) == 'table' then index[k] = v else rawset(t, k, v) end
    end
    local ok, why = pcall(function()
        setmetatable(mouse, meta)
        rawset(mouse, 'Hit', nil); rawset(mouse, 'Target', nil)
    end)
    if not ok then return nil, tostring(why) end
    return {
        Set = function(_, nextPart, nextHit) part, hit = nextPart, nextHit end,
        Destroy = function()
            part, hit = nil, nil
            if getmetatable(mouse) ~= meta then return end
            setmetatable(mouse, prior)
            rawset(mouse, 'Hit', stored.Hit); rawset(mouse, 'Target', stored.Target)
        end,
    }
end

end)()

local ServerHop=(function()
-- Port of Sweet-Bounty-fixed.lua's hop flow: native UI/browser, public API,
-- TeleportService fallback, combat wait, acknowledgment and retry.
local Hop = {}
Hop.__index = Hop

function Hop.new(adapter)
    local self=setmetatable({Adapter=adapter,Generation=0,Visited={},Connections={},Active=false},Hop)
    local teleport=adapter.S.TeleportService
    if teleport and teleport.TeleportInitFailed then
        table.insert(self.Connections,teleport.TeleportInitFailed:Connect(function(who,result,message)
            if self.Active and who==adapter.Player and self.Expected then
                self.Failure=tostring(message or result);self.Started=false
                adapter.HopStatus='Teleport rejected: '..self.Failure
            end
        end))
    end
    if adapter.Player.OnTeleport then
        table.insert(self.Connections,adapter.Player.OnTeleport:Connect(function(state)
            if not self.Active or not self.Expected then return end
            if state==Enum.TeleportState.Failed then self.Failure='Teleport failed';self.Started=false
            elseif state==Enum.TeleportState.RequestedFromServer or state==Enum.TeleportState.Started
                or state==Enum.TeleportState.WaitingForServer or state==Enum.TeleportState.InProgress then
                self.Started=true;adapter.HopStatus='Teleport handoff received'
            end
        end))
    end
    return self
end

function Hop:Valid(generation)
    return self.Active and self.Adapter.Alive and self.Generation==generation
end

function Hop:RestoreBrowser()
    local saved=self.BrowserUI;self.BrowserUI=nil
    if saved then pcall(function()
        saved.Screen.Enabled=saved.Enabled;saved.Frame.Visible=saved.Visible;saved.Frame.Position=saved.Position
        if saved.Scroll then saved.Scroll.CanvasPosition=saved.Canvas end
    end)end
end

function Hop:Cancel()
    self.Generation+=1;self.Active=false
    self:RestoreBrowser()
    self.Adapter.HopStatus=nil
end

function Hop:Wait(generation,seconds,stop)
    local deadline=os.clock()+seconds
    repeat
        if not self:Valid(generation)then return false end
        if stop and stop()then return true end
        if os.clock()>=deadline then return true end
        task.wait(.1)
    until false
end

function Hop:BeforeJoin(generation)
    while self:Valid(generation)and self.Adapter:InCombat()do
        self.Adapter.HopStatus='Waiting for combat to end · ascending'
        task.wait(.1)
    end
    if not self:Valid(generation)then return false end
    if self.Adapter.ShouldHop and not self.Adapter.ShouldHop()then self:Cancel();return false end
    return true
end

function Hop:BrowserCall(generation,browser,...)
    if self.BrowserPending then return false,'Native browser still responding',true end
    local args=table.pack(...);local call={Done=false}
    self.BrowserPending=call
    task.spawn(function()
        if not self:Valid(generation)then call.Done=true;self.BrowserPending=nil;return end
        call.Ok,call.Result=pcall(browser.InvokeServer,browser,table.unpack(args,1,args.n))
        call.Done=true
        if self.BrowserPending==call then self.BrowserPending=nil end
    end)
    self:Wait(generation,8,function()return call.Done or self.Started end)
    if self.Started then return true,nil,false end
    if not call.Done then return false,'Native browser did not respond',true end
    return call.Ok and call.Result~=false,call.Result,false
end

function Hop:Candidates(generation)
    local adapter,c=self.Adapter,self.Adapter.Settings
    local candidates,seen={},{}
    local function add(id,count,capacity)
        count,capacity=tonumber(count),tonumber(capacity)
        if type(id)~='string'or id==''or id==game.JobId or seen[id]then return end
        if count and(count<c.HopMinPlayers or count>c.HopMaxPlayers or(capacity and count>=capacity))then return end
        if self.Visited[id]and os.clock()-self.Visited[id]<1800 then return end
        seen[id]=true;table.insert(candidates,{Id=id,Count=count or 0})
    end
    local pg=adapter.Player:FindFirstChildOfClass('PlayerGui')
    local screen=pg and pg:FindFirstChild('ServerBrowser')
    local frame=screen and screen:FindFirstChild('Frame')
    if frame then
        local scroll=frame:FindFirstChild('ScrollingFrame')
        self.BrowserUI={Screen=screen,Frame=frame,Scroll=scroll,Enabled=screen.Enabled,
            Visible=frame.Visible,Position=frame.Position,Canvas=scroll and scroll.CanvasPosition}
        pcall(function()
            frame.Position=UDim2.new(2,0,0,0);frame.Visible=true;screen.Enabled=true
            if not self:Wait(generation,.15)then return end
            local total=scroll and math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteSize.Y)or 0
            local stride=scroll and math.max(200,scroll.AbsoluteSize.Y*.9)or 400
            for index=0,math.min(50,math.ceil(total/stride))do
                if not self:Valid(generation)then return end
                if scroll then scroll.CanvasPosition=Vector2.new(0,math.min(total,index*stride))end
                if not self:Wait(generation,.05)then return end
                for _,join in screen:GetDescendants()do
                    if join:IsA('GuiButton')and join.Name=='Join'then
                        local label=join.Parent and join.Parent:FindFirstChild('TextLabel',true)
                        local count,capacity
                        if label then count,capacity=label.Text:match('Players:%s*(%d+)%s*/%s*(%d+)')end
                        add(join:GetAttribute('Job'),count,capacity)
                    end
                end
                if #candidates>0 then break end
            end
        end)
        self:RestoreBrowser()
    end
    local browser=adapter.S.ReplicatedStorage:FindFirstChild('__ServerBrowser')
    if #candidates==0 and browser and browser:IsA('RemoteFunction')then
        for page=1,15 do
            if not self:Valid(generation)then return candidates,browser end
            adapter.HopStatus='Reading native server page '..page
            local good,data,pending=self:BrowserCall(generation,browser,page)
            if good and type(data)=='table'then
                for id,info in pairs(data)do
                    if type(info)=='table'then add(info.Job or info.JobId or id,info.Count or info.playing,info.Capacity or info.MaxPlayers or info.maxPlayers)end
                end
            end
            if pending or #candidates>0 then break end
        end
    end
    if #candidates==0 then
        local cursor
        for _=1,6 do
            if not self:Valid(generation)then return candidates,browser end
            adapter.HopStatus='Reading public server list'
            local url='https://games.roblox.com/v1/games/'..game.PlaceId..'/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true'
            if cursor then url..='&cursor='..adapter.S.HttpService:UrlEncode(cursor)end
            local good,data=pcall(function()
                local fetch=request or http_request or(syn and syn.request)or(http and http.request)or(fluxus and fluxus.request)
                local raw
                if type(fetch)=='function'then
                    local response=fetch({Url=url,Method='GET'})
                    assert(tonumber(response.StatusCode or response.Status)==200,'Server list request failed')
                    raw=response.Body
                else raw=game:HttpGet(url,true)end
                return adapter.S.HttpService:JSONDecode(raw)
            end)
            if not self:Valid(generation)then return candidates,browser end
            if not good or type(data)~='table'then break end
            for _,info in data.data or{}do add(info.id,info.playing,info.maxPlayers)end
            cursor=data.nextPageCursor
            if #candidates>0 or type(cursor)~='string'or cursor==''then break end
            if not self:Wait(generation,.3)then break end
        end
    end
    table.sort(candidates,function(a,b)return a.Count==b.Count and a.Id<b.Id or a.Count>b.Count end)
    return candidates,browser
end

function Hop:Round(generation)
    local adapter=self.Adapter
    self.Started,self.Failure,self.Expected=false,nil,nil
    if adapter.QueueResume then
        local ok,why=pcall(adapter.QueueResume)
        if not ok then adapter.HopStatus='Resume queue unavailable: '..tostring(why)end
    end
    local candidates,browser=self:Candidates(generation)
    if not self:Valid(generation)then return false end
    if #candidates==0 then
        if not self:BeforeJoin(generation)then return false end
        self.Expected='public-matchmaking';self.Started,self.Failure=false,nil
        adapter.HopStatus='No filtered servers; requesting Roblox matchmaking'
        local ok,why=pcall(adapter.S.TeleportService.Teleport,adapter.S.TeleportService,game.PlaceId,adapter.Player)
        if not ok then self.Failure=tostring(why);return false end
        self:Wait(generation,10,function()return self.Started or self.Failure end)
        return self.Started==true
    end
    for index=1,math.min(#candidates,adapter.Settings.HopMaxAttempts)do
        if not self:BeforeJoin(generation)then return false end
        local chosen=candidates[index]
        self.Visited[chosen.Id]=os.clock();self.Expected=chosen.Id;self.Started,self.Failure=false,nil
        adapter.HopStatus='Joining server · attempt '..index
        if browser and not self.BrowserPending then
            local _,_,pending=self:BrowserCall(generation,browser,'teleport',chosen.Id)
            if self.Started then return true end
            if pending then adapter.HopStatus='Join service still responding; no overlapping join sent';return false end
            self:Wait(generation,.3,function()return self.Started or self.Failure end)
        end
        if self.Started then return true end
        if not self:BeforeJoin(generation)then return false end
        self.Failure=nil
        local ok,why=pcall(adapter.S.TeleportService.TeleportToPlaceInstance,adapter.S.TeleportService,game.PlaceId,chosen.Id,adapter.Player)
        if not ok then self.Failure=tostring(why)end
        self:Wait(generation,10,function()return self.Started or self.Failure end)
        if self.Started then return true end
        adapter.HopStatus=self.Failure or'Join timed out; trying another server'
        if not self:Wait(generation,.75)then return false end
    end
    return false
end

function Hop:Begin()
    if self.Active then return true end
    self.Generation+=1;local generation=self.Generation
    self.Active=true;self.Adapter.HopStatus='Preparing server hop · ascending'
    task.spawn(function()
        while self:Valid(generation)do
            if self.BrowserPending then
                self.Adapter.HopStatus='Waiting for outstanding native browser response'
                if not self:Wait(generation,.5)then break end
                continue
            end
            local ok,sent=pcall(self.Round,self,generation)
            self:RestoreBrowser()
            if not self:Valid(generation)then break end
            if ok and sent then
                self:Wait(generation,15,function()return self.Failure end)
            elseif not ok then self.Adapter.HopStatus='Server hop error: '..tostring(sent)end
            if not self:Valid(generation)then break end
            self.Adapter.HopStatus='Retrying server hop in 3s · ascending'
            if not self:Wait(generation,3)then break end
        end
        if self.Generation==generation then self.Active=false end
    end)
    return true
end

function Hop:Destroy()
    self:Cancel()
    for _,c in self.Connections do c:Disconnect()end
    table.clear(self.Connections)
end
return Hop

end)()

local Adapter=(function()
local Adapter = {}
Adapter.__index = Adapter
local function normalized(name) return name:lower():gsub('[^%w]', '') end
local function flag(owner, name)
    if not owner then return nil end
    local a = owner:GetAttribute(name)
    if type(a) == 'boolean' then return a end
    local v = owner:FindFirstChild(name)
    if v and v:IsA('BoolValue') then return v.Value end
    return nil
end
local function protected(player)
    local char = player.Character
    if char and char:FindFirstChildOfClass('ForceField') then return true end
    for _, name in {'SafeZone', 'InSafeZone', 'SafeZoneShield', 'PvpDisabled', 'SpawnIn'} do
        if flag(player, name) == true or flag(char, name) == true then return true end
    end
    return false
end
local function value(parent, names)
    if not parent then return nil end
    for _, name in names do
        local object = parent:FindFirstChild(name)
        if object and object:IsA('ValueBase') then return tonumber(object.Value) end
    end
    return nil
end
local function frameAt(position, target)
    local delta = target - position
    if delta.Magnitude < 0.001 then return CFrame.new(position) end
    local up = math.abs(delta.Unit:Dot(Vector3.yAxis)) > 0.99 and Vector3.zAxis or Vector3.yAxis
    return CFrame.lookAt(position, target, up)
end

function Adapter.new(services, settings, Transport, Hop)
    local self=setmetatable({S = services, Settings = settings, Player = services.Players.LocalPlayer,
        Keys = {}, SavedParts = {}, Connections = {}, Capability = 'Initializing native modules',
        CombatFlag = nil, HopGeneration = 0, Alive = true, Transport = Transport.new(),Defeated={}}, Adapter)
    self.Hopper=Hop.new(self)
    return self
end

function Adapter:Initialize(bridgeFactory)
    -- This may yield; main calls it once before connecting the action scheduler.
    local rs = self.S.ReplicatedStorage
    local global = rs:FindFirstChild('Global')
    if global then local ok, g = pcall(require, global); if ok and type(g) == 'table' then self.Global = g end end
    if not self.Alive then return end
    local mod = rs:FindFirstChild('Mouse')
    if mod then
        local ok, mouse = pcall(require, mod)
        if ok and self.Alive then self.Bridge, self.BridgeError = bridgeFactory(mouse) end
    end
    if not self.Alive then return end
    self.Capability = self.Bridge and 'Native Mouse aim' or 'Camera / tool aim'
    local remotes = rs:FindFirstChild('Remotes')
    local comm = remotes and remotes:FindFirstChild('CommE')
    if comm and comm:IsA('RemoteEvent') then
        table.insert(self.Connections, comm.OnClientEvent:Connect(function(kind, active)
            if kind == 'InCombat' and type(active) == 'boolean' then self.CombatFlag = active end
        end))
    end
    table.insert(self.Connections, self.Player.CharacterAdded:Connect(function()
        self.CombatFlag, self.GravitySession, self.InputError = nil, nil, nil
        self:RestoreMovement()
    end))
end

function Adapter:Character()
    local char = self.Player.Character
    return char, char and char:FindFirstChild('HumanoidRootPart'), char and char:FindFirstChildOfClass('Humanoid')
end

function Adapter:Tools()
    local result = {}
    local char, backpack = self.Player.Character, self.Player:FindFirstChildOfClass('Backpack')
    if char then for _, t in char:GetChildren() do if t:IsA('Tool') then table.insert(result, t) end end end
    if backpack then for _, t in backpack:GetChildren() do if t:IsA('Tool') then table.insert(result, t) end end end
    return result
end

function Adapter:Cooldown(tool, key)
    if not tool or not tool.Parent then return 'Unknown' end
    local pg = self.Player:FindFirstChildOfClass('PlayerGui')
    local main = pg and pg:FindFirstChild('Main')
    local skills = main and main:FindFirstChild('Skills')
    if not skills then return 'Unknown' end
    local panel = skills:FindFirstChild(tool.Name)
    if not panel then
        local expected = normalized(tool.Name)
        for _, item in skills:GetChildren() do
            local name = normalized(item.Name)
            if name == expected or name == expected .. expected then panel = item; break end
        end
    end
    local entry = panel and panel:FindFirstChild(key)
    local bar = entry and entry:FindFirstChild('Cooldown')
    if not bar or not bar:IsA('GuiObject') then return 'Unknown' end
    local title = entry:FindFirstChild('Title')
    if title and title:IsA('TextLabel') and title.TextColor3 ~= Color3.new(1,1,1) then return 'Unavailable' end
    return bar.Visible and (math.abs(bar.Size.X.Scale) > 0.002 or math.abs(bar.Size.X.Offset) > 1) and 'Cooling' or 'Ready'
end

function Adapter:Target(player)
    if not player or player == self.Player or not player.Parent then return nil,'Unavailable'end
    if self.Defeated[player.UserId]then return nil,'Defeated'end
    if protected(player)then return nil,'Protected'end
    local c = self.Settings
    local char = player.Character
    local root = char and char:FindFirstChild('HumanoidRootPart')
    local hum = char and char:FindFirstChildOfClass('Humanoid')
    local _, own = self:Character()
    if not root or not hum or hum.Health <= 0 or not own then return nil,'Unavailable' end
    if c.TeamCheck then
        -- Pirates can fight pirates; two Marines cannot fight one another.
        if player.Team and self.Player.Team and player.Team.Name == 'Marines' and self.Player.Team.Name == 'Marines' then return nil,'Ally' end
        local main = self.Player:FindFirstChildOfClass('PlayerGui')
        main = main and main:FindFirstChild('Main')
        local allies = main and main:FindFirstChild('Allies')
        if allies and allies:FindFirstChild(player.Name, true) then return nil,'Ally' end
    end
    local bounty = value(player:FindFirstChild('leaderstats'), {'Bounty/Honor', 'Bounty', 'Honor'})
    local level = value(player:FindFirstChild('Data'), {'Level'}) or value(player:FindFirstChild('leaderstats'), {'Level', 'Lvl'})
    if c.MinBounty > 0 and (not bounty or bounty < c.MinBounty) then return nil,'BountyFilter' end
    if c.MinLevel > 0 and (not level or level < c.MinLevel) then return nil,'LevelFilter' end
    local delta = root.Position - own.Position
    if Vector3.new(delta.X, 0, delta.Z).Magnitude > c.MaxHorizontal then return nil,'DistanceFilter' end
    return {Id = player.UserId, Token = char, Player = player, Root = root, Position = root.Position,
        Name = player.DisplayName, Username = player.Name, Distance = delta.Magnitude,
        Health = hum.Health, MaxHealth = hum.MaxHealth, Bounty = bounty, Level = level}
end

function Adapter:Choose(skipped, preferred)
    local chosen;local scan={Others=0,Eligible=0,Skipped=0,Defeated=0}
    for _, player in self.S.Players:GetPlayers() do
        if player==self.Player then continue end
        scan.Others+=1
        if self.Defeated[player.UserId]then scan.Defeated+=1
        elseif skipped[player.UserId]then scan.Skipped+=1 end
        if not skipped[player.UserId] then
            local target,reason = self:Target(player)
            if target then scan.Eligible+=1 elseif reason~='Defeated'then scan[reason or'Unavailable']=(scan[reason or'Unavailable']or 0)+1 end
            if target and(not chosen or target.Id==preferred or(chosen.Id~=preferred and(target.Distance<chosen.Distance or(target.Distance==chosen.Distance and target.Id<chosen.Id))))then chosen=target end
        end
    end
    self.LastScan=scan
    return chosen
end

function Adapter:WatchTarget(id)
    local player=id and self.S.Players:GetPlayerByUserId(id)
    local char=player and player.Character
    local hum=char and char:FindFirstChildOfClass('Humanoid')
    if hum~=self.WatchedHumanoid then
        if self.DeathConnection then self.DeathConnection:Disconnect();self.DeathConnection=nil end
        self.WatchedHumanoid=hum
        if hum then self.DeathConnection=hum.Died:Connect(function()
            if self.Alive then self.Defeated[id]=true end
        end)end
    end
    if hum and hum.Health<=0 then self.Defeated[id]=true end
end

function Adapter:Read(targetId)
    self:WatchTarget(targetId)
    local char, root, hum = self:Character()
    if char ~= self.LastCharacter then
        self:RestoreMovement(); self.Transport:DiscardCharacter(char); self.InputError = nil; self.LastCharacter = char
    end
    local gravity, equipped
    for _, tool in self:Tools() do
        if tool.Parent == char then equipped = tool end
        if normalized(tool.Name):find('gravity', 1, true) then gravity = tool end
    end
    local busy = flag(char, 'Busy')
    if busy == nil and self.Global then
        local b = self.Global.busy
        if type(b) == 'boolean' then busy = b elseif type(b) == 'number' then busy = b > 0 end
    end
    local inFlight = gravity and gravity:FindFirstChild('InFlight')
    local flight = inFlight and inFlight:IsA('BoolValue') and (inFlight.Value and 'Active' or 'Inactive') or 'Unknown'
    local reason = flight == 'Unknown' and 'Gravity InFlight BoolValue unavailable' or 'Native tool.InFlight'
    local stun = char and char:FindFirstChild('Stun')
    local target,why
    if targetId then target,why=self:Target(self.S.Players:GetPlayerByUserId(targetId))end
    return {OwnToken = char, Alive = hum ~= nil and hum.Health > 0 and root ~= nil,
        HealthFraction = hum and hum.Health / math.max(1, hum.MaxHealth) or 0,
        Gravity = gravity, Equipped = equipped, FCooldown = self:Cooldown(gravity, 'F'),
        Busy = busy == true, Stunned = stun ~= nil and (tonumber(stun.Value) or 0) > 0,
        Flight = flight, FlightReason = reason, InputError = self.InputError,
        LocalProtected = protected(self.Player),
        Target = target,TargetFailure=why}
end

function Adapter:Equip(tool)
    local char, _, hum = self:Character()
    assert(tool and tool.Parent and hum and hum.Health > 0, 'Character or tool unavailable')
    if tool.Parent ~= char then hum:EquipTool(tool) end
end

function Adapter:Press(key)
    local code = assert(Enum.KeyCode[key], 'Invalid skill key')
    local input = {Backend = 'Keyboard'}
    self.Keys[key] = input
    local ok, why = pcall(self.S.VirtualInputManager.SendKeyEvent, self.S.VirtualInputManager, true, code, false, game)
    if ok then return end
    if key ~= 'F' or not self.Global or type(self.Global.casFunc) ~= 'function' then error(tostring(why)) end
    -- The original keyboard route is preferred. Native fallback owns a
    -- cancellable input token; its queued callback cannot start after release.
    local event = Instance.new('BindableEvent')
    input.Backend, input.Event, input.Callback = 'Native', event, self.Global.casFunc
    input.Object = {KeyCode = code, UserInputType = Enum.UserInputType.Keyboard,
        UserInputState = Enum.UserInputState.Begin, Changed = event.Event, Position = Vector3.zero}
    task.spawn(function()
        if not self.Alive or self.Keys[key] ~= input then return end
        input.Entered = true
        local success, reason = pcall(input.Callback, 'DevilFruit', Enum.UserInputState.Begin, input.Object, code)
        if not success and self.Keys[key] == input then self.InputError = tostring(reason) end
    end)
end

function Adapter:Release(key)
    local input = self.Keys[key]
    if not input then return end
    if input.Backend == 'Native' then
        input.Object.UserInputState = Enum.UserInputState.End
        input.Event:Fire('UserInputState')
        if input.Entered then
            local ok, why = pcall(input.Callback, 'DevilFruit', Enum.UserInputState.End, input.Object, Enum.KeyCode[key])
            if not ok then error(tostring(why)) end
        end
        self.Keys[key] = nil
        input.Event:Destroy()
    else
        self.S.VirtualInputManager:SendKeyEvent(false, Enum.KeyCode[key], false, game)
        self.Keys[key] = nil
    end
end

function Adapter:PrepareMovement(noclip)
    local char, _, hum = self:Character()
    if hum and not self.SavedHumanoid then
        self.SavedHumanoid, self.SwimmingEnabled = hum, hum:GetStateEnabled(Enum.HumanoidStateType.Swimming)
        hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
    end
    if noclip and char then
        for _, part in char:GetDescendants() do
            if part:IsA('BasePart') then
                if self.SavedParts[part] == nil then self.SavedParts[part] = part.CanCollide end
                if part.CanCollide then part.CanCollide = false end
            end
        end
    end
end

function Adapter:RestoreMovement()
    self:EndIdle()
    if self.SavedHumanoid then
        pcall(self.SavedHumanoid.SetStateEnabled, self.SavedHumanoid, Enum.HumanoidStateType.Swimming, self.SwimmingEnabled)
        self.SavedHumanoid = nil
    end
    for part, original in pairs(self.SavedParts) do
        if part.Parent then pcall(function() part.CanCollide = original end) end
    end
    table.clear(self.SavedParts)
end

function Adapter:EndIdle()
    if self.IdleTween then self.IdleTween:Cancel();self.IdleTween=nil end
    if self.AirHold then self.AirHold:Destroy();self.AirHold=nil end
    self.IdleRoot,self.IdleMode,self.IdleGoal=nil,nil,nil
end

function Adapter:IdleRise(mode)
    local _,root,hum=self:Character()
    if not root or not hum or hum.Health<=0 then self:EndIdle();return end
    if self.IdleRoot~=root or self.IdleMode~=mode then
        self:EndIdle();self.IdleRoot,self.IdleMode=root,mode
        self.IdleGoal=CFrame.new(root.Position.X,math.max(self.Settings.IdleMinHeight,root.Position.Y+self.Settings.IdleRiseDistance),root.Position.Z)
        self.AirHold=Instance.new('BodyVelocity');self.AirHold.Name='DarlingGravityAirHold'
        self.AirHold.MaxForce=Vector3.new(100000000,100000000,100000000);self.AirHold.Velocity=Vector3.zero;self.AirHold.Parent=root
    end
    self:PrepareMovement(true)
    root.AssemblyLinearVelocity,root.AssemblyAngularVelocity=Vector3.zero,Vector3.zero
    if mode=='Hop'then
        if not self.IdleTween or os.clock()>=(self.IdleEnds or 0)then
            if self.IdleTween then self.IdleTween:Cancel()end
            local goal=root.CFrame+Vector3.new(0,self.Settings.HopAscentSpeed*.5,0)
            self.IdleTween=self.S.TweenService:Create(root,TweenInfo.new(.5,Enum.EasingStyle.Linear),{CFrame=goal})
            self.IdleEnds=os.clock()+.5;self.IdleTween:Play()
        end
    elseif not self.IdleTween then
        local time=math.max(.1,(self.IdleGoal.Position-root.Position).Magnitude/self.Settings.TweenSpeed)
        self.IdleTween=self.S.TweenService:Create(root,TweenInfo.new(time,Enum.EasingStyle.Linear),{CFrame=self.IdleGoal})
        self.IdleTween:Play()
    end
end

function Adapter:EndFlight() self.Transport:Finish() end
function Adapter:GravityPending() return self.Transport:Pending() end
function Adapter:BeginGravity(target)
    local _, root, hum = self:Character()
    assert(root and hum, 'Character unavailable before Gravity cast')
    local tool
    for _, item in self:Tools() do if normalized(item.Name):find('gravity', 1, true) then tool = item; break end end
    local destination = Vector3.new(target.X, math.max(self.Settings.WaterMinY, target.Y + self.Settings.TargetOffset), target.Z)
    local goal = root.CFrame.Rotation + destination
    self.Transport:Begin(tool, hum, root, goal, target)
    return destination
end
function Adapter:StopGravity()
    local _, root, hum = self:Character()
    if not self.Transport.Session then
        local tool
        for _, item in self:Tools() do if normalized(item.Name):find('gravity', 1, true) then tool = item; break end end
        self.Transport:Adopt(tool, hum, root)
    end
    return self.Transport:Stop()
end
function Adapter:CancelGravity() self.Transport:Cancel() end

function Adapter:Near(destination, tolerance)
    local _, root = self:Character()
    return root ~= nil and (root.Position - destination).Magnitude <= tolerance
end

function Adapter:Move(position, look, dt)
    local _, root = self:Character()
    if not root then return end
    self:PrepareMovement(true)
    local delta = position - root.Position
    local alpha = math.min(1, self.Settings.TweenSpeed * dt / math.max(0.001, delta.Magnitude))
    root.CFrame = frameAt(root.Position:Lerp(position, alpha), look)
    root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
end

function Adapter:Chase(target, dt)
    self:Move(Vector3.new(target.X, math.max(self.Settings.WaterMinY, target.Y + self.Settings.TargetOffset), target.Z), target, dt)
end

function Adapter:Retreat(dt)
    local _, root = self:Character()
    if not root then return end
    self.RetreatGoal = self.RetreatGoal or root.Position + Vector3.new(0, self.Settings.RetreatHeight, 0)
    self:Move(self.RetreatGoal, self.RetreatGoal + Vector3.zAxis, dt)
end

function Adapter:CombatTools(categories)
    local result, rank = {}, {Sword = 1, Gun = 2, Melee = 3, Fruit = 4}
    for _, tool in self:Tools() do
        local tip = tool.ToolTip:lower()
        local kind = tip:find('sword') and 'Sword' or tip:find('gun') and 'Gun'
            or tip:find('melee') and 'Melee' or tip:find('fruit') and 'Fruit'
        if not kind and normalized(tool.Name):find('gravity', 1, true) then kind = 'Fruit' end
        if kind and categories[kind] then table.insert(result, {Tool = tool, Kind = kind}) end
    end
    table.sort(result, function(a, b) return rank[a.Kind] == rank[b.Kind] and a.Tool.Name < b.Tool.Name or rank[a.Kind] < rank[b.Kind] end)
    return result
end

function Adapter:CanM1(tool)
    if not tool or tool.Enabled == false then return false end
    if normalized(tool.Name):find('gravity', 1, true) then return false end
    return true
end
function Adapter:Click(tool) tool:Activate() end

function Adapter:Aim(target, kind)
    if self.Settings.Aimbot==false then self:ClearAim();return end
    if not target or not target.Root.Parent then self:ClearAim(); return end
    local root, velocity = target.Root, target.Root.AssemblyLinearVelocity
    local position = target.Position + (kind ~= 'Sword' and velocity * self.Settings.Prediction or Vector3.zero)
    if self.Bridge then self.Bridge:Set(root, CFrame.new(position)) end
    local char, own = self:Character()
    if char then
        local tool = char:FindFirstChildOfClass('Tool')
        for _, name in {'MousePos', 'MousePosition'} do
            local v = tool and tool:FindFirstChild(name)
            if v and v:IsA('Vector3Value') then v.Value = position end
        end
    end
    if own then own.CFrame = frameAt(own.Position, position) end
    local camera = workspace.CurrentCamera
    if self.Settings.CameraAim and camera and (camera.CFrame.Position - position).Magnitude > 0.01 then
        camera.CFrame = frameAt(camera.CFrame.Position, position)
    end
end

function Adapter:ClearAim()
    self.RetreatGoal = nil
    if self.Bridge then self.Bridge:Set(nil, nil) end
end

function Adapter:InCombat()
    local native = flag(self.Player.Character, 'InCombat')
    if native ~= nil then return native end
    if self.CombatFlag ~= nil then return self.CombatFlag end
    local gui = self.Player:FindFirstChildOfClass('PlayerGui')
    local main = gui and gui:FindFirstChild('Main')
    local bottom = main and main:FindFirstChild('BottomList')
    local notice = bottom and bottom:FindFirstChild('InCombat')
    return notice and notice:IsA('GuiObject') and notice.Visible or false
end

function Adapter:Hop()return self.Hopper:Begin()end
function Adapter:HopActive()return self.Hopper.Active end
function Adapter:CancelHop()
    self.HopGeneration+=1;self.Hopper:Cancel()
    if self.ClearResumeIntent then self.ClearResumeIntent()end
end
function Adapter:Bounty()
    return value(self.Player:FindFirstChild('leaderstats'), {'Bounty/Honor', 'Bounty', 'Honor'})
end

function Adapter:Support(now, running)
    if not running or self.Transport.Session or self.SupportPending or now < (self.NextSupport or 0) then return end
    self.NextSupport = now + 3
    local char, _, hum = self:Character()
    if not hum or hum.Health <= 0 then return end
    local remotes = self.S.ReplicatedStorage:FindFirstChild('Remotes')
    local comm = remotes and remotes:FindFirstChild('CommF_')
    if not comm or not comm:IsA('RemoteFunction') then return end
    local requests = {}
    if self.Settings.AutoBuso and not char:FindFirstChild('HasBuso') then table.insert(requests,'Buso') end
    if self.Settings.AutoPvP then table.insert(requests,'EnablePvp') end
    if #requests == 0 then return end
    self.SupportPending = true
    task.spawn(function()
        for _, name in requests do
            if not self.Alive or self.Player.Character ~= char or self.Transport.Session
                or not self.IsRunning or not self.IsRunning() then break end
            pcall(comm.InvokeServer,comm,name)
        end
        self.SupportPending = false
    end)
end

function Adapter:Destroy()
    self.Alive = false; self:CancelHop(); self.Transport:Destroy();self.Hopper:Destroy()
    if self.DeathConnection then self.DeathConnection:Disconnect();self.DeathConnection=nil end
    for _, connection in self.Connections do connection:Disconnect() end
    for key in pairs(self.Keys) do pcall(self.Release, self, key) end
    self:RestoreMovement(); self:ClearAim()
    if self.Bridge then self.Bridge:Destroy(); self.Bridge = nil end
end

return Adapter

end)()

local createUI=(function()
-- Compact independent dashboard. Updates are diffed; controls are built once.
return function(services, engine, adapter, settings, changed)
    local input, tween = services.UserInputService, services.TweenService
    local gui = Instance.new('ScreenGui')
    gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = 'DarlingGravityBounty', false, true
    gui.DisplayOrder = 1000
    local parent = services.Players.LocalPlayer:FindFirstChildOfClass('PlayerGui')
    local ok = pcall(function() gui.Parent = type(gethui) == 'function' and gethui() or services.CoreGui end)
    if not ok or not gui.Parent then gui.Parent = parent end
    local connections, tweens = {}, {}
    local ui = {Gui = gui, Minimized = false, SettingsOpen = false}
    local color = {Bg=Color3.fromRGB(18,23,30),Card=Color3.fromRGB(28,35,44),Line=Color3.fromRGB(51,61,73),
        Text=Color3.fromRGB(241,243,246),Muted=Color3.fromRGB(151,164,181),Green=Color3.fromRGB(173,218,191)}
    local function connect(signal, callback)
        local c=signal:Connect(callback);table.insert(connections,c);return c
    end
    local function make(class, properties, owner)
        local object=Instance.new(class)
        if object:IsA('GuiObject') then object.BorderSizePixel=0;object.AutoLocalize=false end
        for k,v in pairs(properties) do object[k]=v end
        object.Parent=owner;return object
    end
    local function round(object,radius)make('UICorner',{CornerRadius=UDim.new(0,radius or 14)},object)end
    local function border(object)make('UIStroke',{Color=color.Line,Transparency=.4,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},object)end
    local function text(owner,name,value,size,shade)
        return make('TextLabel',{Name=name,BackgroundTransparency=1,Text=value,TextColor3=shade or color.Text,
            Font=Enum.Font.GothamMedium,TextSize=size,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},owner)
    end
    local function place(object,x,y,w,h)object.Position=UDim2.fromOffset(x,y);object.Size=UDim2.fromOffset(w,h)end
    local function animate(object,props,time)
        if ui.Destroyed then return end
        local t=tween:Create(object,TweenInfo.new(time or .18,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props)
        local finished
        finished=t.Completed:Connect(function()tweens[t]=nil;finished:Disconnect()end)
        tweens[t]=finished;t:Play()
    end
    local function button(owner,name,callback,light)
        local b=make('TextButton',{Name=name,Text=name,TextSize=13,Font=Enum.Font.GothamMedium,AutoButtonColor=true,
            BackgroundColor3=light and color.Text or color.Card,TextColor3=light and color.Bg or color.Text},owner)
        round(b,12)
        connect(b.Activated,function()local success,why=pcall(callback);if not success then engine:Fault(tostring(why))end end)
        return b
    end
    local main=make('CanvasGroup',{Name='Dashboard',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(520,348),BackgroundColor3=color.Bg,GroupTransparency=1},gui)
    round(main,20);border(main)
    local header=make('Frame',{Name='Header',BackgroundTransparency=1,Active=true},main)
    local title=text(header,'Title','Auto Bounty',16)
    local byline=text(header,'Byline','by Darling',11,color.Muted)
    local minimize=button(header,'−',function()ui:SetMinimized(true)end)
    local config=button(header,'Settings',function()ui.SettingsOpen=not ui.SettingsOpen;ui:Layout()end)
    local close=button(header,'×',function()if ui.OnUnload then ui.OnUnload()end end)
    local session=make('Frame',{Name='Session',BackgroundColor3=color.Card},main);round(session,14)
    local targetCard=make('Frame',{Name='Target',BackgroundColor3=color.Card},main);round(targetCard,14)
    local sessionTitle=text(session,'Caption','SESSION',10,color.Muted)
    local gained=text(session,'Earned','+0',29)
    local gainedLabel=text(session,'EarnedLabel','Bounty earned',11,color.Muted)
    local net=text(session,'Net','Net 0 · Lost 0',11,color.Muted)
    local runtime=text(session,'Time','00:00:00',12)
    local total=text(session,'Total','Total —',11,color.Muted)
    local targetTitle=text(targetCard,'Caption','TARGET',10,color.Muted)
    local avatar=make('ImageLabel',{Name='Avatar',BackgroundTransparency=1,Image=''},targetCard);round(avatar,20)
    local targetName=text(targetCard,'DisplayName','Searching',16)
    local username=text(targetCard,'Username','No target selected',10,color.Muted)
    local distance=text(targetCard,'Distance','Distance —',12)
    local health=text(targetCard,'Health','Health —',12)
    local bounty=text(targetCard,'Bounty','Bounty —',12)
    local counts=text(targetCard,'Counts','Transfers 0',11,color.Muted)
    local status=text(main,'Status','Ready · Start when you are ready',11,color.Muted)
    status.TextWrapped=true;status.TextTruncate=Enum.TextTruncate.None
    local log=text(main,'Log','',10,color.Muted)
    local start=button(main,'Start',function()
        adapter:CancelHop()
        if engine.Running then engine:Stop()else engine:Start()end
    end,true)
    local skip=button(main,'Skip target',function()engine:Skip()end)
    local hop=button(main,'Hop server',function()engine:RequestHop()end)
    local dock=button(gui,'Auto Bounty',function()ui:SetMinimized(false)end)
    dock.Visible=false;dock.AnchorPoint=Vector2.zero;place(dock,16,64,174,44);round(dock,22);border(dock)
    local options=make('ScrollingFrame',{Name='Settings',BackgroundColor3=color.Bg,ScrollBarThickness=3,
        ScrollingDirection=Enum.ScrollingDirection.Y,CanvasSize=UDim2.new(),Visible=false},main)
    local fields={};local rowY=4
    local function field(label,read,write,numeric)
        local row=make('Frame',{Name=label,BackgroundColor3=color.Card},options);round(row,11)
        local caption=text(row,'Caption',label,12)
        local control
        if numeric then
            control=make('TextBox',{Text=tostring(read()),ClearTextOnFocus=false,TextSize=13,Font=Enum.Font.GothamMedium,
                BackgroundColor3=color.Bg,TextColor3=color.Text,PlaceholderText='Number',TextXAlignment=Enum.TextXAlignment.Center},row)
            connect(control.FocusLost,function()
                local number=tonumber(control.Text)
                if number then write(number);changed()end
                control.Text=tostring(read())
            end)
        else
            control=button(row,read()and'On'or'Off',function()write(not read());control.Text=read()and'On'or'Off';changed()end)
        end
        round(control,9)
        fields[#fields+1]={Row=row,Caption=caption,Control=control,Y=rowY};rowY+=54
    end
    field('Tween speed',function()return settings.TweenSpeed end,function(v)settings.TweenSpeed=math.clamp(v,50,1000)end,true)
    field('Minimum bounty',function()return settings.MinBounty end,function(v)settings.MinBounty=math.clamp(v,0,30000000)end,true)
    field('Minimum level',function()return settings.MinLevel end,function(v)settings.MinLevel=math.clamp(math.floor(v),0,10000)end,true)
    field('Camera aim',function()return settings.CameraAim end,function(v)settings.CameraAim=v end)
    field('Aimbot',function()return settings.Aimbot end,function(v)settings.Aimbot=v end)
    field('Auto Buso',function()return settings.AutoBuso end,function(v)settings.AutoBuso=v end)
    field('Auto enable PvP',function()return settings.AutoPvP end,function(v)settings.AutoPvP=v end)
    field('Auto hop when empty',function()return settings.AutoHop end,function(v)settings.AutoHop=v end)
    field('Resume after hop',function()return settings.ResumeAfterHop end,function(v)settings.ResumeAfterHop=v end)
    for _,kind in {'Sword','Gun','Melee','Fruit'}do
        field(kind..' attacks',function()return settings.Categories[kind]end,function(v)settings.Categories[kind]=v end)
    end
    local selectButton
    selectButton=button(options,'Target: automatic',function()
        local list=adapter.S.Players:GetPlayers();local ids={false}
        for _,p in list do if p~=adapter.Player then ids[#ids+1]=p.UserId end end
        local index=table.find(ids,engine.PreferredTarget or false)or 1
        engine:Skip('First target selection changed',true)
        engine.PreferredTarget=ids[index%#ids+1]or nil
        -- Explicitly choosing the same player should override its temporary skip.
        if engine.PreferredTarget then engine.Skipped[engine.PreferredTarget]=nil end
        local chosen=engine.PreferredTarget and adapter.S.Players:GetPlayerByUserId(engine.PreferredTarget)
        selectButton.Text=chosen and('Target: @'..chosen.Name)or'Target: automatic'
    end)
    local dragging
    connect(header.InputBegan,function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            dragging={Input=i,From=i.Position,Position=main.Position}
        end
    end)
    connect(input.InputChanged,function(i)
        if not dragging then return end
        if i.UserInputType==Enum.UserInputType.MouseMovement or i==dragging.Input then
            local delta=i.Position-dragging.From
            main.Position=UDim2.new(dragging.Position.X.Scale,dragging.Position.X.Offset+delta.X,dragging.Position.Y.Scale,dragging.Position.Y.Offset+delta.Y)
        end
    end)
    connect(input.InputEnded,function(i)if dragging and(i==dragging.Input or i.UserInputType==Enum.UserInputType.MouseButton1)then dragging=nil end end)
    function ui:Layout()
        local viewport=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
        local width=math.max(280,math.min(520,viewport.X-28))
        local height=math.min(348,viewport.Y-24)
        main.Size=UDim2.fromOffset(width,height)
        place(header,0,0,width,64);place(title,18,13,width-220,22);place(byline,18,37,140,15)
        place(config,width-176,15,86,36);place(minimize,width-82,15,30,36);place(close,width-46,15,30,36)
        local cardW=(width-42)/2;local cardH=math.max(120,height-174)
        place(session,14,70,cardW,cardH);place(targetCard,28+cardW,70,cardW,cardH)
        place(sessionTitle,14,12,cardW-28,16);place(gained,14,36,cardW-28,38);place(gainedLabel,14,76,cardW-28,18)
        place(net,14,100,cardW-28,18);place(runtime,14,cardH-42,cardW-28,18);place(total,14,cardH-22,cardW-28,16)
        place(targetTitle,14,12,cardW-28,16);place(avatar,14,38,32,32)
        place(targetName,54,36,cardW-66,22);place(username,54,59,cardW-66,14)
        place(distance,14,83,cardW-28,18);place(health,14,106,cardW-28,18)
        place(bounty,14,129,cardW-28,18);place(counts,14,cardH-22,cardW-28,16)
        local compact=cardH<158
        gainedLabel.Visible=not compact;net.Visible=not compact
        counts.Visible=not compact;bounty.Visible=not compact
        if compact then place(distance,14,78,cardW-28,18);place(health,14,98,cardW-28,18)end
        local footer=height-52;local bw=(width-44)/3
        place(start,14,footer,bw,40);place(skip,22+bw,footer,bw,40);place(hop,30+2*bw,footer,bw,40)
        place(status,16,70+cardH+8,width-32,32);place(log,16,70+cardH+40,width-32,18)
        place(options,14,66,width-28,height-126);options.Visible=self.SettingsOpen
        session.Visible=not self.SettingsOpen;targetCard.Visible=not self.SettingsOpen
        status.Visible=not self.SettingsOpen;log.Visible=not self.SettingsOpen
        for _,f in fields do
            place(f.Row,0,f.Y,width-32,48);place(f.Caption,12,0,width-154,48);place(f.Control,width-128,7,82,34)
        end
        place(selectButton,0,rowY,width-32,44);options.CanvasSize=UDim2.fromOffset(0,rowY+52)
    end
    function ui:SetMinimized(value)
        self.Minimized=value;dock.Visible=value
        if value then
            animate(main,{GroupTransparency=1},.14)
            task.delay(.15,function()if not ui.Destroyed and ui.Minimized then main.Visible=false end end)
        else
            main.Position=UDim2.fromScale(.5,.5);main.Visible=true;main.GroupTransparency=1
            animate(main,{GroupTransparency=0},.22)
        end
    end
    local function set(label,value)if label.Text~=value then label.Text=value end end
    local function number(v)
        if v==nil then return '—'end
        if math.abs(v)>=1000000 then return string.format('%.2fM',v/1000000)end
        if math.abs(v)>=1000 then return string.format('%.1fK',v/1000)end
        return tostring(math.floor(v))
    end
    local lastAvatar
    function ui:Refresh(stats)
        if self.Destroyed then return end
        local s=engine.Snapshot;local t=s and s.Target
        set(gained,'+'..number(stats.Earned));set(net,'Net '..number(stats.Earned-stats.Lost)..' · Lost '..number(stats.Lost))
        local seconds=math.floor(stats.Seconds)
        set(runtime,string.format('%02d:%02d:%02d',seconds//3600,seconds//60%60,seconds%60))
        set(total,'Total '..number(stats.Total));set(start,engine.Running and'Pause'or'Start')
        set(targetName,t and t.Name or'Searching');set(username,t and('@'..t.Username)or'No target selected')
        set(distance,'Distance '..(t and number(t.Distance)..' studs'or'—'))
        set(health,'Health '..(t and math.floor(t.Health/math.max(t.MaxHealth,1)*100)..'%'or'—'))
        set(bounty,'Bounty '..number(t and t.Bounty));set(counts,'Transfers '..engine.Transfers..' · Requests '..engine.Requests)
        set(status,engine.Phase..' · '..engine.Status)
        set(log,adapter.HopStatus or(stats.SaveStatus and stats.SaveStatus~=''and stats.SaveStatus)or adapter.Capability)
        set(dock,'Bounty '..number(stats.Earned-stats.Lost)..' · '..(engine.Running and'Running'or'Paused'))
        local id=t and t.Id
        if id~=lastAvatar then
            lastAvatar=id
            avatar.Image=id and('rbxthumb://type=AvatarHeadShot&id='..id..'&w=150&h=150')or''
        end
    end
    local viewportConnection
    local function watchCamera()
        if viewportConnection then viewportConnection:Disconnect()end
        local camera=workspace.CurrentCamera
        viewportConnection=camera and camera:GetPropertyChangedSignal('ViewportSize'):Connect(function()ui:Layout()end)
        ui:Layout()
    end
    watchCamera()
    connect(workspace:GetPropertyChangedSignal('CurrentCamera'),watchCamera)
    function ui:Destroy()
        if self.Destroyed then return end;self.Destroyed=true
        if viewportConnection then viewportConnection:Disconnect()end
        for t,c in pairs(tweens)do c:Disconnect();t:Cancel()end
        for _,c in connections do c:Disconnect()end
        gui:Destroy()
    end
    ui:Layout();animate(main,{GroupTransparency=0},.28)
    return ui
end

end)()

local createApp=(function()
return function(services,options)
options=options or {}
local settings = makeSettings()
local configPath = options.ConfigPath or 'Darling-Gravity-Bounty.json'
local ranges = {NoTargetSeconds={1,120},IdleMinHeight={100,5000},HopAscentSpeed={50,500},NoDamageSeconds={5,60},TweenSpeed={50,1000},MinBounty={0,30000000},MinLevel={0,10000},
    MaxHorizontal={600,30000},AttackRange={10,120},RetreatAt={.05,.5},ReturnAt={.51,1}}
local function apply(config)
    if type(config)~='table' then return end
    for key, range in pairs(ranges) do
        local v=config[key]
        if type(v)=='number'and v==v then settings[key]=math.clamp(v,range[1],range[2])end
    end
    for _,key in {'CameraAim','AutoHop','TeamCheck','AutoBuso','AutoPvP','Aimbot','ResumeAfterHop'}do if type(config[key])=='boolean'then settings[key]=config[key]end end
    if type(config.Categories)=='table'then
        for key in pairs(settings.Categories)do if type(config.Categories[key])=='boolean'then settings.Categories[key]=config.Categories[key]end end
    end
end
if options.Persistent~=false and type(isfile)=='function'and type(readfile)=='function'then
    pcall(function()if isfile(configPath)then apply(services.HttpService:JSONDecode(readfile(configPath)))end end)
end
apply(options.Config)
local adapter = Adapter.new(services, settings, NativeGravity, ServerHop)
local engine = Controller.new(adapter, settings)
adapter.IsRunning=function()return engine.Running end
local stats = {Earned=0,Lost=0,Seconds=0,Total=nil,SaveStatus=''}
local dirtyAt, alive, elapsed, uiElapsed = nil,true,0,0
local previousBounty, previousTeam
local started = os.clock()
local function changed()dirtyAt=os.clock()+.5 end
local ui = options.UI and options.UI(services,engine,adapter,settings,changed)or{Refresh=function()end,Destroy=function()end}
local app={Engine=engine,Adapter=adapter,UI=ui,Settings=settings,Stats=stats}
local resumeFile='Darling-Gravity-Bounty-Resume-'..adapter.Player.UserId..'.json'
local function savedSettings()
    local saved={Categories=table.clone(settings.Categories),Schema=2}
    for key in pairs(ranges)do saved[key]=settings[key]end
    for _,key in {'CameraAim','AutoHop','TeamCheck','AutoBuso','AutoPvP','Aimbot','ResumeAfterHop'}do saved[key]=settings[key]end
    return saved
end
adapter.ShouldHop=function()
    return engine.Hopping and(engine.HopManual or not adapter:Choose(engine.Skipped,engine.PreferredTarget))
end
adapter.ClearResumeIntent=function()
    adapter.ResumeQueued=false
    if type(writefile)=='function'then pcall(writefile,resumeFile,'{"Enabled":false}')end
end
adapter.QueueResume=function()
    if not settings.ResumeAfterHop or adapter.ResumeQueued then return end
    local queue=queue_on_teleport or(syn and syn.queue_on_teleport)
    if type(queue)~='function'or type(readfile)~='function'or type(writefile)~='function'then
        engine:Log('Automatic reload unavailable; hop continues without resuming.');return
    end
    local payload={Enabled=true,Winter=options.Winter==true,Config=savedSettings(),Stats={Earned=stats.Earned,Lost=stats.Lost,Seconds=stats.Seconds}}
    writefile(resumeFile,services.HttpService:JSONEncode(payload))
    local script=string.format([[local ok,raw=pcall(readfile,%q)
if not ok then return end
local parsed,data=pcall(function()return game:GetService('HttpService'):JSONDecode(raw)end)
if not parsed or type(data)~='table'or data.Enabled~=true then return end
pcall(writefile,%q,'{"Enabled":false}')
local g=(getgenv and getgenv())or _G
if data.Winter then
 g.WinterSoulResumeGravityBounty=true
 loadstring(game:HttpGet('https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua'))()
else
 g.GravityBountyConfig=data.Config;g.GravityBountyResumeStats=data.Stats;g.GravityBountyResume=true
 loadstring(game:HttpGet('https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/standalone/Gravity-Bounty.lua'))()
end]],resumeFile,resumeFile)
    queue(script);adapter.ResumeQueued=true;engine:Log('Automatic reload and resume queued for the next server.')
end
if type(options.ResumeStats)=='table'then
    stats.Earned=math.max(0,tonumber(options.ResumeStats.Earned)or 0)
    stats.Lost=math.max(0,tonumber(options.ResumeStats.Lost)or 0)
    started-=math.max(0,tonumber(options.ResumeStats.Seconds)or 0)
end
engine.OnLog=options.Log
function app.Start()adapter:CancelHop();engine:Start()end
function app.Stop()engine:Stop()end
function app.Skip()engine:Skip()end
function app.Hop()engine:RequestHop()end
function app.SetOption(key,value)
    assert(type(settings[key])==type(value),'Invalid Gravity Bounty option: '..tostring(key))
    apply({[key]=value});changed()
    if key=='ResumeAfterHop'and value==false then adapter.ClearResumeIntent()end
end
function app.SetCategory(kind,value)assert(settings.Categories[kind]~=nil);settings.Categories[kind]=value==true;changed()end
function app.SelectPlayer(name)
    engine:Skip('First target selection changed',true)
    local player=services.Players:FindFirstChild(name)
    engine.PreferredTarget=player and player~=adapter.Player and player.UserId or nil
    if engine.PreferredTarget then engine.Skipped[engine.PreferredTarget]=nil end
end
function app.GetStatus()return {Running=engine.Running,Phase=engine.Phase,Status=engine.Status,Target=engine.Snapshot and engine.Snapshot.Target,
    Earned=stats.Earned,Lost=stats.Lost,Net=stats.Earned-stats.Lost,Seconds=stats.Seconds,Hop=adapter.HopStatus,Transfers=engine.Transfers,Requests=engine.Requests}end
function app.GetLogs()
    local entries={}
    for i=#engine.Logs,1,-1 do entries[#entries+1]={Kind='INFO',Message=engine.Logs[i].Text,Count=1,At=engine.Logs[i].At}end
    return entries
end
function app.OnLog(callback)engine.OnLog=callback end
local lastHopStatus,lastRunning
local heartbeat
function app:Destroy()
    if not alive then return end;alive=false
    if heartbeat then heartbeat:Disconnect()end
    engine:Stop();adapter:Destroy();ui:Destroy()
    if options.OnDestroy then options.OnDestroy()end
end
ui.OnUnload=function()app:Destroy()end

task.spawn(function()
    local ok,why=pcall(adapter.Initialize,adapter,createMouseBridge)
    if not ok and alive then adapter.Capability='Native aim initialization failed: '..tostring(why):sub(1,80)end
end)
heartbeat=services.RunService.Heartbeat:Connect(function(dt)
    if not alive then return end
    elapsed+=dt;uiElapsed+=dt
    if elapsed>=.05 then
        local step=elapsed;elapsed=0
        engine:Step(os.clock(),step)
        adapter:Support(os.clock(),engine.Running)
    end
    if uiElapsed<.2 then return end
    uiElapsed=0
    local now=os.clock()
    stats.Seconds=now-started
    if adapter.HopStatus and adapter.HopStatus~=lastHopStatus then engine:Log('Hop: '..adapter.HopStatus)end
    lastHopStatus=adapter.HopStatus
    if engine.Running~=lastRunning then
        lastRunning=engine.Running
        if app.OnStateChanged then app.OnStateChanged(lastRunning)end
    end
    local bounty=adapter:Bounty()
    local team=adapter.Player.Team
    if bounty then
        if previousBounty and previousTeam==team then
            local difference=bounty-previousBounty
            if difference>0 then stats.Earned+=difference elseif difference<0 then stats.Lost-=difference end
        end
        previousBounty,previousTeam=bounty,team;stats.Total=bounty
    end
    if dirtyAt and now>=dirtyAt and options.Persistent~=false then
        dirtyAt=nil
        if type(writefile)=='function'then
            local ok,why=pcall(function()
                writefile(configPath,services.HttpService:JSONEncode(savedSettings()))
            end)
            stats.SaveStatus=ok and 'Preferences saved'or('Save failed: '..tostring(why):sub(1,80))
        else stats.SaveStatus='Preferences: filesystem unavailable'end
    end
    ui:Refresh(stats)
end)
ui:Refresh(stats)
if options.Resume then app.Start()end
return app
end

end)()

local services={}
for _,name in {'Players','RunService','ReplicatedStorage','VirtualInputManager','UserInputService','TweenService','CoreGui','HttpService','TeleportService'}do services[name]=game:GetService(name)end
local app=createApp(services,{Persistent=false,Winter=true})
app.Config=app.Settings
function app.CanStart()
 local _,_,hum=app.Adapter:Character()
 local gravity
 for _,tool in app.Adapter:Tools()do if tool.Name:lower():find('gravity',1,true)then gravity=tool;break end end
 return app.Adapter.Transport:Validate(gravity,hum)
end
function app.SetEnabled(value)
 if value then local ok,why=app.CanStart();assert(ok,why);app.Start()else app.Stop()end
end
function app.IsEnabled()return app.Engine.Running end
function app.AttachControl(control,changed)
 app.OnStateChanged=function(value)
  if control and control:Get()~=value then control:Set(value,true)end
  if changed then changed(value)end
 end
end
Scope.Hooks[#Scope.Hooks+1]=app.Destroy
return app
