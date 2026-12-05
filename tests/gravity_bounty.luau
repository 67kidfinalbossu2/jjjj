local Runtime=require('./runtime')
local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env
e.game.IsLoaded=function()return true end
e.game.JobId='local-job'
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local players=rt.Services.Players;local me=players.LocalPlayer;me.Team={Name='Pirates'}
local world=rt.Services.Workspace
local char=obj('Model','LocalCharacter',world);me.Character=char
local root=obj('Part','HumanoidRootPart',char);root.Position=e.Vector3.new(0,40,0);root.CFrame=e.CFrame.new(root.Position)
root.AssemblyLinearVelocity=e.Vector3.zero
local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.MaxHealth=100;hum.Sit=false;hum.GetState=function()return e.Enum.HumanoidStateType.Running end;hum.ChangeState=function()end
local swimming,seatedEnabled=true,true
hum.GetStateEnabled=function(_,state)if state==e.Enum.HumanoidStateType.Swimming then return swimming end;return seatedEnabled end
hum.SetStateEnabled=function(_,state,value)if state==e.Enum.HumanoidStateType.Swimming then swimming=value elseif state==e.Enum.HumanoidStateType.Seated then seatedEnabled=value end end
local busy=obj('BoolValue','Busy',char);busy.Value=false
local bag=obj('Backpack','Backpack',me)
local gravity=obj('Tool','Gravity-Gravity',bag);gravity.ToolTip='Blox Fruit';gravity.Enabled=true
local inFlight=obj('BoolValue','InFlight',gravity);inFlight.Value=false
local mastery=obj('IntValue','Level',gravity);mastery.Value=50
local tools={gravity}
for _,kind in {'Sword','Gun','Melee'}do
 local tool=obj('Tool',kind,bag);tool.ToolTip=kind;tool.Enabled=true;tool.Activate=function()end;tools[#tools+1]=tool
end
local equips={}
hum.EquipTool=function(_,tool)
 for _,t in tools do if t.Parent==char then t.Parent=bag end end
 tool.Parent=char;equips[#equips+1]={Tool=tool,At=e.os.clock(),InFlight=inFlight.Value}
end
local enemy=obj('Player','Target',players);enemy.UserId=456;enemy.DisplayName='Target display'
enemy.Character=obj('Model','TargetCharacter',world)
local er=obj('Part','HumanoidRootPart',enemy.Character);er.Position=e.Vector3.new(2000,40,0);er.AssemblyLinearVelocity=e.Vector3.zero
local eh=obj('Humanoid','Humanoid',enemy.Character);eh.Health=100;eh.MaxHealth=100
players.GetPlayers=function()return {me,enemy}end
players.GetPlayerByUserId=function(_,id)return id==enemy.UserId and enemy or(id==me.UserId and me or nil)end
local stats=obj('Folder','leaderstats',me);local bounty=obj('IntValue','Bounty/Honor',stats);bounty.Value=2500000
local estats=obj('Folder','leaderstats',enemy);local eb=obj('IntValue','Bounty/Honor',estats);eb.Value=3000000
-- ValueBase inheritance is part of Roblox; expose it in this lightweight mock.
for _,v in {bounty,eb}do local old=v.IsA;v.IsA=function(self,class)return class=='ValueBase'or old(self,class)end end
local pg=me:FindFirstChildOfClass('PlayerGui');local main=obj('ScreenGui','Main',pg);local skills=obj('Frame','Skills',main)
for _,tool in tools do
 local panel=obj('Frame',tool.Name,skills)
 for _,key in {'F','Z','X','C'}do
  local row=obj('Frame',key,panel);local bar=obj('Frame','Cooldown',row);bar.Size=e.UDim2.new(0,0,1,-1);bar.Visible=false
 end
end
local packets={};local native=obj('RemoteFunction','',hum)
native.InvokeServer=function(_,...)
 local args=table.pack(...);packets[#packets+1]=args
 if args[2]==true then
  e.task.wait(.4);root.CFrame=args[3];root.Position=args[3].Position;inFlight.Value=true
 else e.task.wait(.1);inFlight.Value=false end
end
local input={}
local vim=e.game:GetService('VirtualInputManager')
vim.SendKeyEvent=function(_,down,key)table.insert(input,{Down=down,Key=key,At=e.os.clock(),InFlight=inFlight.Value})end
world.CurrentCamera.CFrame=e.CFrame.new(0,45,20)

e.tick=e.os.clock
local Soul=rt:Run(fs.readFile('WinterSoul.lua'));local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'))
local sources={}
for _,path in ipairs({'FeatureRuntime.lua','modules/supplied/gravity_bounty.lua','modules/supplied/bounty.lua'})do sources[path]=fs.readFile(path)end
local bridge;local w=rt:Run(fs.readFile('Monody.lua'))(Soul,{},catalog,function(window)
 bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(window,{Folder='.',Read=function(path)return sources[path:gsub('^%./','')]or error('Uncached fixture source: '..path)end,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
 return bridge
end)
e.advance(3.2)
assert(not bridge.Modules['modules/supplied/gravity_bounty.lua'],'Gravity backend must stay lazy')
local index;for i,page in ipairs(w.Pages)do if page.Name=='Auto Bounty kit'then index=i end end
assert(index and w.Pages[index+1].Name=='Auto Bounty Gravity','Bounty tabs must be adjacent')
local function countGui()local n=0;for _,o in ipairs(rt.Instances)do if o:IsA('ScreenGui')and o.Parent then n+=1 end end;return n end
local before=countGui();local toggle=w:ResolveControl('Gravity bounty')
-- Native Gravity values/remotes are created only after equipping, as on first use in-game.
native.Parent=nil;inFlight.Parent=nil
local originalEquip=hum.EquipTool
hum.EquipTool=function(self,tool)
 originalEquip(self,tool)
 if tool==gravity then e.task.delay(.1,function()native.Parent=hum;inFlight.Parent=gravity end)end
end
e.task.spawn(function()toggle:Set(true)end);e.advance(.2)

local m=bridge.Modules['modules/supplied/gravity_bounty.lua'].Value
assert(m.Engine.Running and toggle:Get()and countGui()==before,'Embedded bounty must reuse Winter UI: '..tostring(m.Engine.Running)..' / '..tostring(toggle:Get())..' / '..countGui()..' vs '..before..' / '..m.Engine.Status)
local function advance(t)for _=1,math.ceil(t/.05)do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05)end end
advance(2.5);assert(m.Engine.Transfers==1 and #input>0,m.Engine.Status)
for _,event in ipairs(input)do assert(not event.InFlight)end
assert(#w:GetAutomationLogs('gravity_bounty')>0)
assert(m.KitLifecycle and m.KitLifecycle.State.TweenTPCount>0,'Nearby movement must use the actual Kit TweenTo')
local beforeDown=0;for _,event in ipairs(input)do if event.Down then beforeDown+=1 end end
local targetCharacter=enemy.Character;enemy.Character=nil;advance(1)
assert(m.Engine.Running and m.KitLifecycle.State.Target==enemy and m.KitLifecycle.State.TargetSuspended)
assert(not m.Engine.Skipped[enemy.UserId]and not m.Adapter.Defeated[enemy.UserId])
local afterDown=0;for _,event in ipairs(input)do if event.Down then afterDown+=1 end end
assert(afterDown==beforeDown,'A disappeared target must not receive new attack requests')
enemy.Character=targetCharacter;advance(.3)
assert(m.Engine.TargetId==enemy.UserId and not m.KitLifecycle.State.TargetSuspended and m.Engine.Running)
targetCharacter.Parent=nil;advance(.3);assert(m.KitLifecycle.State.TargetSuspended and m.Engine.Running)
targetCharacter.Parent=world;advance(.3);assert(not m.KitLifecycle.State.TargetSuspended)
enemy.Character=nil;advance(10.3)
assert(m.Engine.Running and not m.KitLifecycle.State.Killed[enemy]and not m.Engine.Skipped[enemy.UserId])
enemy.Character=targetCharacter;advance(.3);assert(m.Engine.TargetId==enemy.UserId,'A target returning after the grace window must remain eligible')
-- V4 is farming-owned, charge-gated and stops after transformation or Off.
local energy=obj('NumberValue','RaceEnergy',char);energy.Value=.5
local transformed=obj('BoolValue','RaceTransformed',char);transformed.Value=false
local events=obj('Folder','Events',rt.Services.ReplicatedStorage);local activate=obj('BindableEvent','ActivateRaceV4',events)
local v4Requests=0;activate.Event:Connect(function()v4Requests+=1 end)
advance(.6);assert(v4Requests==0)
energy.Value=1;advance(.6);assert(v4Requests==1)
transformed.Value=true;advance(2.2);assert(v4Requests==1)
local v4=w:ResolveControl('Gravity bounty Auto V4');v4:Set(false);transformed.Value=false;advance(.6);assert(v4Requests==1)
v4:Set(true);advance(.6);assert(v4Requests==2)

-- Marking the current death excludes that identity across a fast respawn.
eh.Health=0;eh.Died:Fire();advance(.05);assert(m.Adapter.Defeated[enemy.UserId])
eh.Health=100;assert(m.Adapter:Choose({},enemy.UserId)==nil)
-- An invalid first target must not hide other eligible players.
local second=obj('Player','Nearby',players);second.UserId=789;second.DisplayName='Nearby'
second.Character=obj('Model','NearbyCharacter',world)
local sr=obj('Part','HumanoidRootPart',second.Character);sr.Position=root.Position+e.Vector3.new(20,0,0)
local sh=obj('Humanoid','Humanoid',second.Character);sh.Health=100;sh.MaxHealth=100
local sd=obj('Folder','leaderstats',second);local sb=obj('IntValue','Bounty/Honor',sd);sb.Value=3000000
players.GetPlayers=function()return {me,enemy,second}end
players.GetPlayerByUserId=function(_,id)return id==second.UserId and second or(id==enemy.UserId and enemy or me)end
assert(m.Adapter:Choose({},enemy.UserId).Id==second.UserId)
advance(.25);assert(m.Engine.TargetId==second.UserId,'Nearby target must replace defeated one without idling')
toggle:Set(false);assert(not m.Engine.Running and swimming);advance(2.2);assert(v4Requests==2,'Stopping bounty must stop V4 requests')
-- Test mutual ownership using the actual Kit backend, not a stub.
local data=obj('Folder','Data',me);local fruit=obj('StringValue','DevilFruit',data);fruit.Value='Kitsune'
local kit=w:ResolveControl('Auto bounty');kit:Set(true)
local km=bridge.Modules['modules/supplied/bounty.lua'].Value;assert(km.State.Running)
gravity.Parent=nil;toggle:Set(true);assert(km.State.Running and not toggle:Get(),'Invalid Gravity preflight must not stop a working Kit owner');gravity.Parent=bag
toggle:Set(true);assert(not km.State.Running and not kit:Get()and m.Engine.Running)
kit:Set(true);assert(km.State.Running and not m.Engine.Running and not toggle:Get())
assert(w:ResetConfiguration());assert(not km.State.Running and not m.Engine.Running)
w:Destroy();advance(.5);assert(rt:CountInputListeners()==0 and not m.Adapter.Alive)
print('PASS equip-created native remotes, Portal disappearance/reappearance, Kit tween/hunt core, V4 lifecycle, adjacent bounty tabs, lazy embedded UI, native handoff, logs, death exclusion, nearby reacquisition, movement ownership and reset/unload')
