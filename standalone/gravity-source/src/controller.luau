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
    -- A new run must not inherit an old target's timeout or retreat state.
    self.TargetId,self.TargetToken,self.TargetAt,self.OwnToken=nil,nil,nil,nil
    self.ProgressAt,self.ProgressHealth,self.WasInRange=nil,nil,nil
    self.Skill,self.Retreating,self.NoTargetSince,self.LastCombatAt=nil,nil,nil,nil
    self.ReengagePending,self.V4Reserved=nil,nil
    self.NextAttack,self.NextScan,self.ToolCursor=0,0,0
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
    self.ReengagePending,self.V4Reserved=nil,nil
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
    if s.Flight == 'Active' or s.Busy or s.Stunned then
        a.QuietSince=nil
        if s.Flight~='Active'then
            self.Status=s.Stunned and'Flight ended; waiting for stun to clear'or'Flight ended; waiting for the current action to finish'
            if now>=a.Deadline then self:Fault('Gravity exited but busy/stun did not clear. Stop the active action before restarting.')end
        end
        return
    end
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
    if s.Busy or s.Stunned then self:SetPhase('WaitingAction',s.Stunned and'Waiting for stun to clear'or'Waiting for the current action to finish');return end
    if now<self.NextAttack then return end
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
    local enabled=c.Categories.Sword or c.Categories.Gun or c.Categories.Melee or c.Categories.Fruit
    if enabled and not s.LocalProtected and(self.LastCombatAt or -math.huge)>=(self.TargetAt or now)and type(s.Target.Health)=='number'and s.Target.Distance<=c.AttackRange then
        if not self.WasInRange or not self.ProgressHealth or s.Target.Health<self.ProgressHealth then self.ProgressAt=now end
        self.WasInRange,self.ProgressHealth=true,s.Target.Health
        if now-(self.ProgressAt or now)>=c.NoDamageSeconds then self:Skip('No damage progress; selecting another player');return end
    else self.WasInRange=false;self.ProgressAt=nil end
    if s.HealthFraction<=c.RetreatAt then
        if not self.Retreating then self.Adapter:RestoreMovement()end
        self.Retreating=true
    end
    if self.Retreating then
        self:ClearInputs(); self.Skill = nil; self.Adapter:ClearAim()
        if s.HealthFraction >= c.ReturnAt then
            self.Retreating=false;self.ReengagePending=true
            self.ProgressAt,self.ProgressHealth,self.WasInRange=nil,nil,nil
            self.Adapter:RestoreMovement();self:Log('Health recovered; checking height before re-engaging')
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
    local highReturn=self.ReengagePending and s.OwnPosition and s.Target.Position
        and(s.OwnPosition.Y-s.Target.Position.Y)>=(c.ReturnTeleportHeight or 150)
    if(s.Target.Distance>=c.TweenDistance or highReturn)and s.Gravity then
        if s.Busy or s.Stunned or now-(self.LastCombatAt or -math.huge)<0.5 then
            self:ClearInputs();self.Skill=nil
            self.Status='Waiting for the combat action to finish before equipping Gravity'
            return
        end
        self:ClearInputs(); self.Skill = nil; self.Adapter:ClearAim(); self.Adapter:RestoreMovement()
        self.Transfer = {OwnToken = s.OwnToken, TargetId = s.Target.Id, TargetToken = s.Target.Token,
            Tool = s.Gravity, EquipAt = now + c.EquipDelay, Deadline = now + c.CooldownTimeout}
        self.Adapter:Equip(s.Gravity)
        self.ReengagePending=nil
        self:SetPhase('EquipGravity',highReturn and'Health recovered; returning to the enemy with Gravity'or'Equipping Gravity for long-distance travel');return
    end
    if s.Target.Distance<=c.AttackRange then self.ReengagePending=nil end
    self.Adapter:Chase(s.Target.Position, dt)
    if s.Target.Distance > c.AttackRange then
        self:ClearInputs(); self.Skill = nil
        self:SetPhase('Chasing', s.Gravity and 'Closing distance' or 'Gravity unavailable; using tween movement')
        return
    end
    if s.LocalProtected then
        self:ClearInputs();self.Skill=nil;self.Adapter:ClearAim()
        local reason=s.LocalProtectionReason or'Protection'
        self:SetPhase('Protected',({SafeZone='Your character is in a safe zone; moving toward the target',PvPDisabled='Your PvP is disabled; waiting for Auto PvP',SpawnProtection='Waiting for your spawn protection to end'})[reason]or'Waiting for your protection to end')
        return
    end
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
