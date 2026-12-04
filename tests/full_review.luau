local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local players=rt.Services.Players;local me=players.LocalPlayer
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local function character(player,x)
 local c=obj('Model',player.Name,rt.Services.Workspace);player.Character=c
 local h=obj('Humanoid','Humanoid',c);h.Health=100;h.MaxHealth=100;h.GetState=function()return e.Enum.HumanoidStateType.Running end;h.SetStateEnabled=function()end;h.ChangeState=function()end
 local root=obj('Part','HumanoidRootPart',c);root.Position=e.Vector3.new(x,30,0);root.CFrame=e.CFrame.new(root.Position);root.Velocity=e.Vector3.zero;root.Size=e.Vector3.new(2,2,1)
 local head=obj('Part','Head',c);head.Position=root.Position+e.Vector3.new(0,2,0);head.Velocity=e.Vector3.zero
 h.EquipTool=function(_,tool)tool.Parent=c end
 return c,root,h,head
end
local char,root,hum=character(me,0);local bag=obj('Backpack','Backpack',me);obj('Tool','Gravity-Gravity',bag)
local target=obj('Player','Target',players);target.UserId=456;target.DisplayName='Target';local tc,tr,th,head=character(target,100)
players.GetPlayers=function()return {me,target}end;players.GetPlayerFromCharacter=function(_,c)return c==tc and target or(c==char and me or nil)end
local camera=rt.Services.Workspace.CurrentCamera;camera.CFrame=e.CFrame.new(0,35,20)
camera.WorldToViewportPoint=function(_,p)return e.Vector3.new(640+p.X,360-p.Y,5),true end
local rs=rt.Services.ReplicatedStorage;local mm=obj('ModuleScript','Mouse',rs)
local nativeHit=e.CFrame.new(1,2,3);local nativeTarget=obj('Part','NativeTarget',rt.Services.Workspace)
local oldIndex=function(_,key)if key=='NativeExtra'then return 'preserved'end end
local mouse=setmetatable({Hit=nativeHit,Target=nativeTarget},{__index=oldIndex})
me.GetMouse=function()return {}end;e.require=function(module)assert(module==mm);return mouse end
e.game.IsLoaded=function()return true end;e.getrawmetatable=nil;e.hookmetamethod=nil;e.newcclosure=nil
local input={};rt.Services.VirtualInputManager=e.Instance.new('VirtualInputManager');rt.Services.VirtualInputManager.SendKeyEvent=function(_,down,key)input[#input+1]={Down=down,Key=key}end
local remotes=obj('Folder','Remotes',rs);local comm=obj('RemoteFunction','CommF_',remotes);comm.InvokeServer=function()return 0 end
local sources={};for _,path in ipairs({'FeatureRuntime.lua','modules/combat/player_aimbot.lua','modules/combat/aimbot_core.lua','modules/pvp/extra_widgets.lua','modules/pvp/camlock.lua','modules/pvp/pulse_tracker.lua','modules/pvp/tracker.lua','modules/supplied/gravity.lua','modules/supplied/tiki.lua','modules/utility/islands.lua','factories/Aimbot.lua','factories/PvP.lua'})do sources[path]=fs.readFile(path)end
local environments={}
local bridge;local w=rt:Run(fs.readFile('Monody.lua'))(rt:Run(fs.readFile('WinterSoul.lua')),{},rt:Run(fs.readFile('MonodyCatalog.lua')),function(window)
 bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(window,{Folder='.',Read=function(path)path=path:gsub('^%./','');return sources[path]or fs.readFile(path)end,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;environments[name]=merged;return luau.load(source,{debugName=name,environment=merged})end})
 return bridge
end);e.advance(3.2)
local aim=w:ResolveControl('Player Silent Aim');aim:Set(true)
local core=bridge.Modules['modules/combat/aimbot_core.lua'].Value
assert(core.IsHooked and aim:Get(),'Native Mouse hook must initialize without executor-only metatable APIs')
core.CurrentTargetPart=head;core.CurrentTargetRawPosition=head.Position;core.CurrentTargetPosition=head.Position
assert(mouse.Target==head and mouse.Hit.Position==head.Position and mouse.NativeExtra=='preserved')
local hookedIndex=getmetatable(mouse).__index;e.advance(1.1)
assert(getmetatable(mouse).__index==hookedIndex,'Delayed setup must not replace its own Mouse adapter')
local latest=e.CFrame.new(30,40,50);mouse.Hit=latest;aim:Set(false)
assert(mouse.Hit==latest and mouse.Target==nativeTarget,'Disabling aim must expose the latest native mouse data')
core.SetPlayerLock(true);e.advance(.1);rt.Services.RunService.RenderStepped:Fire(.1);assert(mouse.Target==head,'Target lock must work through the native Mouse path')
core.SetPlayerLock(false);assert(mouse.Hit==latest)
local styleTool=obj('Tool','UnknownStyle',bag);styleTool.ToolTip='Melee';assert(core.getToolCategory(styleTool)=='Melee')
local cam=w:ResolveControl('Camlock');cam:Set(true);local widget=w.Widgets.Camlock
widget.Pill.Activated:Fire();assert(cam:Get()and bridge.Modules['modules/pvp/camlock.lua'].Value.Active and widget.Pill.Visible)
widget.Pill.Activated:Fire();assert(cam:Get()and not bridge.Modules['modules/pvp/camlock.lua'].Value.Active and widget.Pill.Visible)
cam:Set(false);assert(not widget.Pill.Visible)
print('PASS native aim initialization, one-time Mouse adaptation, native data and camlock master/action separation')

local gravity=w:ResolveControl('Gravity TP')
w:ResolveControl('Pulse tracker'):Set(true)
local gravityFruit=bag:FindFirstChild('Gravity-Gravity');require('./gravity_fixture')(e,gravityFruit,hum,root);gravityFruit.Name='OtherFruit'
gravity:Set(true);assert(not gravity:Get()and w:ResolveControl('Pulse tracker'):Get(),'Rejected Gravity start must preserve existing movement')
gravityFruit.Name='Gravity-Gravity';w:ResolveControl('Pulse tracker'):Set(false)
gravity:Set(true)
local data=obj('Folder','Data',me);local fruit=obj('StringValue','DevilFruit',data);fruit.Value='Gravity-Gravity'
w:ResolveControl('Auto bounty'):Set(true)
assert(gravity:Get()and not w:ResolveControl('Auto bounty'):Get(),'Rejected bounty start must preserve existing movement ownership')
w:ResolveControl('Pulse tracker'):Set(true);assert(not gravity:Get())
gravity:Set(true);assert(gravity:Get()and not w:ResolveControl('Pulse tracker'):Get())
w:ResolveControl('Combat Tracker'):Set(true);w.Widgets.Tracker.Pill.Activated:Fire();assert(not gravity:Get())
w:ResolveControl('Combat Tracker'):Set(false)
local testPage=w:CreateTab({Name='Error rollback'});local broken=testPage:CreateToggle({Name='Failing feature',Flag='Test/Broken',Callback=function()error('Activation failed')end})
broken:Set(true);assert(not broken:Get()and w.Flags['Test/Broken']==false)
rt.Services.Workspace:SetAttribute('MAP','Sea2');gravity:Set(true)
w:ResolveControl('Tiki Kaitun'):Set(true)
assert(gravity:Get()and not w:ResolveControl('Tiki Kaitun'):Get(),'Rejected Tiki start must preserve current movement')
gravity:Set(false)
print('PASS movement handoff, invalid bounty/Tiki preflight and failed-toggle rollback')

rt.Services.Workspace:SetAttribute('MAP','Sea3');local events=obj('Folder','Events',rs);local activation=obj('BindableEvent','ActivateRaceV4',events)
local calls=0;activation.Event:Connect(function()calls+=1 end)
local energy=obj('NumberValue','RaceEnergy',char);energy.Value=.5;local transformed=obj('BoolValue','RaceTransformed',char);transformed.Value=false
local tiki=bridge:Load('modules/supplied/tiki.lua');assert(tiki.Config.AutoV4 and not tiki.Config.Enabled)
tiki.SetEnabled(true);e.advance(.6);assert(calls==0,'V4 must wait for full charge')
energy.Value=1;e.advance(.6);assert(calls==1,'Tiki must request native V4 when full')
e.advance(.5);assert(calls==1,'V4 requests must respect their retry interval')
transformed.Value=true;e.advance(2);assert(calls==1,'Active V4 must not be requested again')
tiki.SetEnabled(false);assert(tiki.Config.AutoV4,'Stopping must preserve the helper preference')
transformed.Value=false;e.advance(2.5);assert(calls==1,'Stopped Tiki must not activate V4')
tiki.SetEnabled(true);e.advance(.6);assert(calls==2,'Restarting must restore the helper')
tiki.SetAutoV4(false);e.advance(2.5);assert(calls==2 and not tiki.Config.AutoV4)
tiki.SetEnabled(false)
print('PASS Tiki native V4 charge gating, retry cadence, active state, stop/restart and explicit helper Off')
w:Destroy();e.advance(1.5)
assert(getmetatable(mouse).__index==oldIndex and mouse.Hit==latest and mouse.Target==nativeTarget,'Unloading must restore the shared game Mouse module')
assert(rt:CountInputListeners()==0)
print('PASS shared module restoration and input teardown')

-- Exercise the alternate executor capability set in a fresh environment.
local raw=Runtime.new();local r=raw.Env;local owner=raw:Run(fs.readFile('Scope.lua')).new()
local originalIndex=function()return 'native index'end;local originalCall=function()return 'native call'end
local gameMeta={__index=originalIndex,__namecall=originalCall}
raw.Services.Players.LocalPlayer.GetMouse=function()return {}end
local renv=table.clone(r);renv.Scope=owner;renv.task=owner.Task
renv.getrawmetatable=function(object)if object==r.game then return gameMeta end;return getmetatable(object)end
renv.getnamecallmethod=function()return 'FireServer'end
local fallback=luau.load(fs.readFile('modules/combat/aimbot_core.lua'),{environment=renv})()
assert(fallback.IsHooked and gameMeta.__index~=originalIndex and gameMeta.__namecall~=originalCall,'Raw fallback must initialize when supported')
owner:Destroy();r.advance(2)
assert(gameMeta.__index==originalIndex and gameMeta.__namecall==originalCall,'Raw fallback must restore owned hooks')
assert(raw:CountInputListeners()==0)
print('PASS alternate raw-metatable capability initialization and ownership restoration')

local protected=Runtime.new();local q=protected.Env;local owned=protected:Run(fs.readFile('Scope.lua')).new()
local protectedModule=q.Instance.new('ModuleScript',protected.Services.ReplicatedStorage);protectedModule.Name='Mouse'
local hit=q.CFrame.new(8,9,10);local untouched=setmetatable({Hit=hit},{__metatable='locked'})
protected.Services.Players.LocalPlayer.GetMouse=function()return {}end
local penv=table.clone(q);penv.Scope=owned;penv.task=owned.Task;penv.require=function()return untouched end
local unsupported=luau.load(fs.readFile('modules/combat/aimbot_core.lua'),{environment=penv})()
assert(not unsupported.IsHooked and untouched.Hit==hit,'Unavailable protected-module hooks must not corrupt native Mouse data')
owned:Destroy();q.advance(2);assert(protected:CountInputListeners()==0)
print('PASS protected unsupported Mouse module remains intact')
