-- The actual Kitsune hunt/scan/hop/tween core drives this mode; only its combat is replaced.
return function(app,services)
    local engine,adapter,c=app.Engine,app.Adapter,app.Settings
    local original={Start=engine.Start,Stop=engine.Stop,Skip=engine.Skip,Hop=engine.RequestHop}
    local scope=createKitScope.new()
    local kit,pendingHop,suspended
    local startVersion=0
    local driver={Scope=scope,Globals={}}
    local v4Hold
    local function releaseV4Hold()if v4Hold then v4Hold:Destroy();v4Hold=nil end;engine.V4Reserved=nil end
    scope.Hooks[#scope.Hooks+1]=releaseV4Hold
    driver.Validate=function(who,maxDistance)
        local t=adapter:Target(who)
        if not t then return false end
        local _,root=adapter:Character();if not root then return false end
        local delta=t.Position-root.Position;local horizontal=Vector3.new(delta.X,0,delta.Z).Magnitude
        return horizontal<=math.min(c.MaxHorizontal,maxDistance or c.MaxHorizontal),horizontal,t.Token,t.Root
    end
    driver.EnsureTeam=function()if engine.Running or engine.StartPending then adapter:RequestTeam()end end
    driver.BlockSkills=function()
        if engine.Transfer then return true end
        local gravity=adapter:GravityTool();local flight=gravity and gravity:FindFirstChild('InFlight')
        return flight~=nil and flight.Value==true
    end
    driver.PrepareV4=function()
        local _,root=adapter:Character();if v4Hold and v4Hold.Parent~=root then releaseV4Hold()end
        engine:ClearInputs();engine.Skill=nil;adapter:ClearAim();engine.NextAttack=os.clock()+.25
        local sample=adapter:Read(engine.TargetId)
        -- A transfer which has not sent F may yield to V4 without starting a flight.
        if engine.Transfer and not engine.Transfer.Started then
            if sample.Flight=='Inactive'then engine.Transfer=nil;adapter:RestoreMovement()end
        end
        if not engine.Transfer and sample.Flight=='Inactive'and not engine.V4Reserved then
            if adapter.NativeCleanup then adapter.NativeCleanup()end
            engine.V4Reserved=true
            local _,root=adapter:Character()
            if root then v4Hold=scope:New('BodyVelocity',root);v4Hold.Name='WinterGravityV4Hold';v4Hold.MaxForce=Vector3.new(1e8,1e8,1e8);v4Hold.Velocity=Vector3.zero end
        end
    end
    driver.BeforeV4=function()
        local sample=adapter:Read(engine.TargetId)
        if sample.Busy or sample.Stunned then return false end
        return true
    end
    driver.QueueResume=function()if engine.Running then adapter.QueueResume()end;return true end
    driver.DeferHop=function()
        if engine.Transfer then pendingHop=true;return true end
        return false
    end
    local function drain()
        engine:ClearInputs();engine.Skill=nil;adapter:ClearAim()
        if engine.Transfer then
            adapter:CancelGravity();engine.Transfer.Recovering=true
            engine:GravityStep(adapter:Read(engine.TargetId))
            return engine.Transfer~=nil
        end
        return false
    end
    local function prioritizeV4(state)
        if not state.V4Pending or not c.AutoV4 then releaseV4Hold();return false end
        if engine.Transfer then return false end
        local gravity=adapter:GravityTool();local flight=gravity and gravity:FindFirstChild('InFlight')
        if flight and flight.Value==true then return false end
        driver.PrepareV4()
        engine.Snapshot=adapter:Read(engine.TargetId)
        engine.ProgressAt,engine.ProgressHealth,engine.WasInRange=nil,nil,nil
        engine:SetPhase('V4',state.V4Status or'Prioritizing race transformation');return true
    end
    local function tickDriver(state)
        engine.Now=os.clock()
        if not state.Running then
            releaseV4Hold()
            if pendingHop then
                if drain()then return end
                pendingHop=nil;kit.Hop();return
            end
            if state.HopQueued or state.WaitingToHop then
                if not drain()then adapter:IdleRise('Hop')end
                return
            end
            if engine.Running then original.Stop(engine)end
            if engine.Transfer then engine:Step(os.clock(),.05)end
            return
        end
        if not engine.Running then releaseV4Hold();kit.Stop();return end
        if pendingHop then
            if drain()then return end
            pendingHop=nil;kit.Hop();return
        end
        if state.HopQueued or state.WaitingToHop then
            if drain()then return end
            adapter:IdleRise('Hop');engine:SetPhase('ServerHop',state.HopStatus or'Ascending while changing server');return
        end
        if state.TargetSuspended then
            suspended=true
            if prioritizeV4(state)then return end
            if not drain()then adapter:IdleRise('Search')end
            engine.ProgressAt,engine.ProgressHealth,engine.WasInRange=nil,nil,nil
            engine:SetPhase('WaitingTarget','Waiting for target to reappear');return
        end
        local target=state.Target and adapter:Target(state.Target)
        if not target then
            if prioritizeV4(state)then return end
            if not drain()then adapter:IdleRise('Search')end
            engine.TargetId,engine.TargetToken=nil,nil
            if os.clock()>=(adapter.NextDiagnosticScan or 0)then
                adapter.NextDiagnosticScan=os.clock()+1;adapter:Choose(engine.Skipped,engine.PreferredTarget)
            end
            engine:SetPhase('Searching',adapter:ScanSummary());return
        end
        if target.Id~=engine.TargetId or target.Token~=engine.TargetToken or suspended then
            if adapter.NativeCleanup then adapter.NativeCleanup()end
            engine:ClearInputs();engine.Skill=nil
            engine:Select(target);suspended=nil
        end
        if prioritizeV4(state)then return end
        engine:Step(os.clock(),.05)
        if not engine.Running then kit.Stop()end
    end
    driver.Tick=function(state)
        local ok,why=xpcall(function()tickDriver(state)end,debug.traceback)
        if not ok then engine:Fault('Gravity lifecycle: '..tostring(why));if kit then kit.Stop()end end
    end
    kit=createKitBounty(driver)
    local function sync()
        local settings=kit.Settings
        settings.Team=c.Team
        settings.AutoBuso=false;settings.AutoInstinct=c.AutoKen==true;settings.AutoV3=c.AutoV3==true;settings.AutoV4=c.AutoV4==true
        settings.FruitM1Enabled=false;settings.MeleeEnabled=false;settings.MeleeLock=false;settings.KitOneShot=false
        settings.LowEffects=false;settings.GraphicsFlags=false
        settings.TweenSpeed=c.TweenSpeed;settings.MaxDist=c.MaxHorizontal
        settings.NoTargetTimeout=c.NoTargetSeconds;settings.EmptyServerDelay=c.EmptyServerDelay
        settings.IdleMinHeight=c.IdleMinHeight;settings.IdleRiseDistance=c.IdleRiseDistance;settings.HopAscentSpeed=c.HopAscentSpeed
        settings.AutoServerHop=c.AutoHop;settings.ResumeAfterHop=c.ResumeAfterHop;settings.HopMinPlayers=c.HopMinPlayers
        settings.HopMaxPlayers=c.HopMaxPlayers;settings.HopMaxAttempts=c.HopMaxAttempts
    end
    sync();kit.OnLog(function()
        local logs=kit.GetLogs();local entry=logs[#logs]
        if entry then engine:Log(entry.Kind..': '..entry.Message)end
    end)
    local tracker=createGravityTracker(adapter,engine,services)
    app.Tracker=tracker
    adapter.NativeChase=function(position)
        local _,root=adapter:Character();if root and(root.Position-position).Magnitude<=300 then kit.State.ReachedTarget=true end
        tracker.Chase()
    end
    adapter.NativeCleanup=function()tracker.Stop();kit.CleanupMovement()end
    local function begin(self,version)
        local ok,why=adapter:PrepareGravity()
        if version~=startVersion or not adapter.Alive then return false end
        assert(ok,why)
        self.StartPending=nil;sync();adapter.Defeated={};original.Start(self)
        local started,reason=pcall(kit.Start)
        if not started then pcall(kit.Stop);original.Stop(self);error(reason,0)end
        return true
    end
    engine.Start=function(self)
        if self.Running or self.StartPending then return end
        startVersion+=1;local version=startVersion
        local _,root,hum=adapter:Character()
        if adapter:TeamReady()and root and hum and hum.Health>0 and adapter:GravityTool()then begin(self,version);return end
        self.StartPending=true
        self:SetPhase('JoiningTeam','Selecting '..c.Team..' before checking Gravity')
        task.spawn(function()
            local ok,why=pcall(function()
                local deadline=os.clock()+20
                while adapter.Alive and version==startVersion do
                    adapter:RequestTeam()
                    local char,part,h=adapter:Character()
                    if not adapter:TeamReady()then self:SetPhase('JoiningTeam','Selecting '..c.Team)
                    elseif not char or not part or not h or h.Health<=0 then self:SetPhase('WaitingCharacter','Waiting for the selected team to spawn')
                    elseif adapter:GravityTool()then begin(self,version);return
                    else self:SetPhase('WaitingGravity','Waiting for Gravity to appear in the backpack')end
                    if os.clock()>=deadline then error(adapter.TeamError or self.Status..' · start timed out',0)end
                    task.wait(.1)
                end
            end)
            if not ok and adapter.Alive and version==startVersion then
                self.StartPending=nil;pcall(kit.Stop);original.Stop(self)
                self:SetPhase('Paused',tostring(why));self:Log(self.Status)
            end
        end)
    end
    engine.Stop=function(self)
        startVersion+=1;self.StartPending=nil
        pendingHop=nil;releaseV4Hold();kit.Stop();original.Stop(self)
    end
    engine.Skip=function(self,reason)
        kit.Skip();original.Skip(self,reason)
    end
    engine.RequestHop=function()
        if engine.Transfer then pendingHop=true else kit.Hop()end
    end
    engine.OnSettingsChanged=function()
        local v4,ken=kit.Settings.AutoV4,kit.Settings.AutoInstinct;sync()
        if v4~=c.AutoV4 then kit.SetOption('AutoV4',c.AutoV4)end
        if ken~=c.AutoKen then kit.SetOption('AutoInstinct',c.AutoKen)end
        if c.ResumeAfterHop==false then adapter.ClearResumeIntent()end
    end
    app.KitLifecycle=kit
    local setOption=app.SetOption
    app.SetOption=function(key,value)setOption(key,value);sync();if key=='AutoV4'then kit.SetOption('AutoV4',value)elseif key=='AutoKen'then kit.SetOption('AutoInstinct',value)elseif key=='Team'then adapter.NextTeamAttempt=0;adapter:RequestTeam()end end
    local selectPlayer=app.SelectPlayer
    app.SelectPlayer=function(name)
        selectPlayer(name)
        local who=adapter.S.Players:FindFirstChild(name)
        kit.State.ManualTarget=who~=adapter.Player and who or nil
        kit.State.Target=nil;kit.State.LastTargetAt=-math.huge
    end
    return {Destroy=function()startVersion+=1;engine.StartPending=nil;pendingHop=nil;kit.Destroy();scope:Destroy()end}
end
