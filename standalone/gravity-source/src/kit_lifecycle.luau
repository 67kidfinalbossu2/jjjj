-- The actual Kitsune hunt/scan/hop/tween core drives this mode; only its combat is replaced.
return function(app)
    local engine,adapter,c=app.Engine,app.Adapter,app.Settings
    local original={Start=engine.Start,Stop=engine.Stop,Skip=engine.Skip,Hop=engine.RequestHop}
    local scope=createKitScope.new()
    local kit,pendingHop,suspended
    local driver={Scope=scope,Globals={}}
    driver.Validate=function(who,maxDistance)
        local t=adapter:Target(who)
        if not t then return false end
        local _,root=adapter:Character();if not root then return false end
        local delta=t.Position-root.Position;local horizontal=Vector3.new(delta.X,0,delta.Z).Magnitude
        return horizontal<=math.min(c.MaxHorizontal,maxDistance or c.MaxHorizontal),horizontal,t.Token,t.Root
    end
    driver.BlockSkills=function()return engine.Transfer~=nil end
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
    driver.Tick=function(state)
        engine.Now=os.clock()
        if not state.Running then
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
        if not engine.Running then kit.Stop();return end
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
            if not drain()then adapter:IdleRise('Search')end
            engine.ProgressAt,engine.ProgressHealth,engine.WasInRange=nil,nil,nil
            engine:SetPhase('WaitingTarget','Waiting for target to reappear');return
        end
        local target=state.Target and adapter:Target(state.Target)
        if not target then
            if not drain()then adapter:IdleRise('Search')end
            engine.TargetId,engine.TargetToken=nil,nil
            engine:SetPhase('Searching',state.ScanStatus or'Ascending while scanning');return
        end
        if target.Id~=engine.TargetId or target.Token~=engine.TargetToken or suspended then
            engine:ClearInputs();engine.Skill=nil
            engine:Select(target);suspended=nil
        end
        engine:Step(os.clock(),.05)
        if not engine.Running then kit.Stop()end
    end
    kit=createKitBounty(driver)
    local function sync()
        local settings=kit.Settings
        settings.Team=adapter.Player.Team and adapter.Player.Team.Name or'Pirates'
        settings.AutoBuso=false;settings.AutoInstinct=false;settings.AutoV4=c.AutoV4==true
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
    adapter.NativeChase=function(position)
        local _,root=adapter:Character();if not root then return end
        local distance=(root.Position-position).Magnitude
        if distance<=300 then kit.State.ReachedTarget=true end
        local goal
        if distance<40 then goal=CFrame.new(position)*CFrame.new(0,0,-5)
        elseif distance<120 then goal=CFrame.new(position)*CFrame.new(0,5,-10)
        else goal=CFrame.new(position.X,math.max(position.Y+30,60),position.Z)end
        kit.TweenTo(goal)
    end
    adapter.NativeCleanup=kit.CleanupMovement
    engine.Start=function(self)
        local ok,why=adapter:PrepareGravity();assert(ok,why)
        sync();adapter.Defeated={};original.Start(self)
        local started,reason=pcall(kit.Start)
        if not started then pcall(kit.Stop);original.Stop(self);error(reason,0)end
    end
    engine.Stop=function(self)
        pendingHop=nil;kit.Stop();original.Stop(self)
    end
    engine.Skip=function(self,reason)
        kit.Skip();original.Skip(self,reason)
    end
    engine.RequestHop=function()
        if engine.Transfer then pendingHop=true else kit.Hop()end
    end
    engine.OnSettingsChanged=function()local before=kit.Settings.AutoV4;sync();if before~=c.AutoV4 then kit.SetOption('AutoV4',c.AutoV4)end;if c.ResumeAfterHop==false then adapter.ClearResumeIntent()end end
    app.KitLifecycle=kit
    local setOption=app.SetOption
    app.SetOption=function(key,value)setOption(key,value);sync();if key=='AutoV4'then kit.SetOption('AutoV4',value)end end
    local selectPlayer=app.SelectPlayer
    app.SelectPlayer=function(name)
        selectPlayer(name)
        local who=adapter.S.Players:FindFirstChild(name)
        kit.State.ManualTarget=who~=adapter.Player and who or nil
        kit.State.Target=nil;kit.State.LastTargetAt=-math.huge
    end
    return {Destroy=function()pendingHop=nil;kit.Destroy();scope:Destroy()end}
end
