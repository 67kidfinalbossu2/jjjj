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
    for _,key in {'CameraAim','AutoHop','TeamCheck','AutoBuso','AutoPvP','Aimbot','AutoKen','AutoV3','AutoV4','ResumeAfterHop'}do if type(config[key])=='boolean'then settings[key]=config[key]end end
    if config.Team=='Pirates'or config.Team=='Marines'then settings.Team=config.Team end
    if type(config.Categories)=='table'then
        for key in pairs(settings.Categories)do if type(config.Categories[key])=='boolean'then settings.Categories[key]=config.Categories[key]end end
    end
end
if options.Persistent~=false and type(isfile)=='function'and type(readfile)=='function'then
    pcall(function()if isfile(configPath)then apply(services.HttpService:JSONDecode(readfile(configPath)))end end)
end
apply(options.Config)
local hopFactory=not options.KitLifecycle and ServerHop or nil
local adapter = Adapter.new(services, settings, NativeGravity, hopFactory)
local engine = Controller.new(adapter, settings)
adapter.IsRunning=function()return engine.Running end
local stats = {Earned=0,Lost=0,Seconds=0,Total=nil,SaveStatus=''}
local dirtyAt, alive, elapsed, uiElapsed = nil,true,0,0
local previousBounty, previousTeam
local started = os.clock()
local function changed()dirtyAt=os.clock()+.5;if engine.OnSettingsChanged then engine.OnSettingsChanged()end end
local ui = options.UI and options.UI(services,engine,adapter,settings,changed)or{Refresh=function()end,Destroy=function()end}
local app={Engine=engine,Adapter=adapter,UI=ui,Settings=settings,Stats=stats}
local resumeFile='Darling-Gravity-Bounty-Resume-'..adapter.Player.UserId..'.json'
local function savedSettings()
    local saved={Categories=table.clone(settings.Categories),Schema=3,Team=settings.Team}
    for key in pairs(ranges)do saved[key]=settings[key]end
    for _,key in {'CameraAim','AutoHop','TeamCheck','AutoBuso','AutoPvP','Aimbot','AutoKen','AutoV3','AutoV4','ResumeAfterHop'}do saved[key]=settings[key]end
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
    if options.Winter and type(PersistBountyProfile)=='function'then pcall(PersistBountyProfile,'Gravity',true)end
    if not settings.ResumeAfterHop then return end
    local queue=queue_on_teleport or queueonteleport or(syn and syn.queue_on_teleport)or(fluxus and fluxus.queue_on_teleport)
    if type(queue)~='function'or type(readfile)~='function'or type(writefile)~='function'then
        engine:Log('Automatic reload unavailable; hop continues without resuming.');return
    end
    local payload={Enabled=true,Winter=options.Winter==true,Config=savedSettings(),Stats={Earned=stats.Earned,Lost=stats.Lost,Seconds=stats.Seconds}}
    writefile(resumeFile,services.HttpService:JSONEncode(payload))
    if adapter.ResumeQueued then return end
    local script=string.format([[local ok,raw=pcall(readfile,%q)
if not ok then return end
local parsed,data=pcall(function()return game:GetService('HttpService'):JSONDecode(raw)end)
if not parsed or type(data)~='table'or data.Enabled~=true then return end
pcall(writefile,%q,'{"Enabled":false}')
local g=(getgenv and getgenv())or _G
if data.Winter then
 g.WinterSoulResumeGravityConfig=data.Config;g.WinterSoulResumeGravityStats=data.Stats
 g.WinterSoulResumeGravityBounty=true
 loadstring(game:HttpGet(%q))()
else
 g.GravityBountyConfig=data.Config;g.GravityBountyResumeStats=data.Stats;g.GravityBountyResume=true
 loadstring(game:HttpGet('https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/standalone/Gravity-Bounty.lua'))()
end]],resumeFile,resumeFile,WinterSoulBootstrapURL or'https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua')
    queue(script);adapter.ResumeQueued=true;engine:Log('Automatic reload and resume queued for the next server.')
end
function app.RestoreSession(config,resumeStats)
    assert(not engine.Running and not engine.StartPending,'Stop Gravity bounty before restoring its session')
    apply(config)
    local function finite(value)local n=tonumber(value);return n and n==n and math.abs(n)<1e12 and math.max(0,n)or 0 end
    if type(resumeStats)=='table'then
        stats.Earned=finite(resumeStats.Earned);stats.Lost=finite(resumeStats.Lost)
        stats.Seconds=finite(resumeStats.Seconds);started=os.clock()-stats.Seconds
        previousBounty,previousTeam=nil,nil
    end
    changed()
end
if options.ResumeStats then app.RestoreSession(nil,options.ResumeStats)end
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
function app.GetStatus()return {Running=engine.Running or engine.StartPending==true,Pending=engine.StartPending==true,Phase=engine.Phase,Status=engine.Status,Target=engine.Snapshot and engine.Snapshot.Target,
    Earned=stats.Earned,Lost=stats.Lost,Net=stats.Earned-stats.Lost,Seconds=stats.Seconds,Hop=app.KitLifecycle and app.KitLifecycle.State.HopStatus or adapter.HopStatus,V4=app.KitLifecycle and app.KitLifecycle.State.V4Status,Transfers=engine.Transfers,Requests=engine.Requests}end
function app.GetLogs()
    local entries={}
    for i=#engine.Logs,1,-1 do entries[#entries+1]={Kind='INFO',Message=engine.Logs[i].Text,Count=1,At=engine.Logs[i].At}end
    return entries
end
function app.OnLog(callback)engine.OnLog=callback end
local lastHopStatus,lastRunning
local heartbeat,lifecycle
function app:Destroy()
    if not alive then return end;alive=false
    if heartbeat then heartbeat:Disconnect()end
    engine:Stop();if lifecycle then lifecycle.Destroy()end;adapter:Destroy();ui:Destroy()
    if options.OnDestroy then options.OnDestroy()end
end
ui.OnUnload=function()app:Destroy()end

if options.KitLifecycle then lifecycle=createKitLifecycle(app,services)end

task.spawn(function()
    local ok,why=pcall(adapter.Initialize,adapter,createMouseBridge)
    if not ok and alive then adapter.Capability='Native aim initialization failed: '..tostring(why):sub(1,80)end
end)
heartbeat=services.RunService.Heartbeat:Connect(function(dt)
    if not alive then return end
    elapsed+=dt;uiElapsed+=dt
    if elapsed>=.05 then
        local step=elapsed;elapsed=0
        if not options.KitLifecycle then engine:Step(os.clock(),step)end
        adapter:Support(os.clock(),engine.Running)
    end
    if uiElapsed<.2 then return end
    uiElapsed=0
    local now=os.clock()
    stats.Seconds=now-started
    if adapter.HopStatus and adapter.HopStatus~=lastHopStatus then engine:Log('Hop: '..adapter.HopStatus)end
    lastHopStatus=adapter.HopStatus
    local requested=engine.Running or engine.StartPending==true
    if requested~=lastRunning then
        lastRunning=requested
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
