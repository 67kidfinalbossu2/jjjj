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
local er=obj('Part','HumanoidRootPart',enemy.Character);er.Position=e.Vector3.new(2000,40,0);er.CFrame=e.CFrame.new(er.Position);er.AssemblyLinearVelocity=e.Vector3.zero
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

e.tick=function()return 1700000000+e.os.clock()end
local queued={};e.queue_on_teleport=function(source)queued[#queued+1]=source end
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
local function advance(t)for _=1,math.ceil(t/.05)do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05);rt.Services.RunService.Stepped:Fire(0,.05)end end
advance(2.5);assert(m.Engine.Requests>0)
local energy=obj('NumberValue','RaceEnergy',char);energy.Value=.5
local transformed=obj('BoolValue','RaceTransformed',char);transformed.Value=false
local events=obj('Folder','Events',rt.Services.ReplicatedStorage);local activate=obj('BindableEvent','ActivateRaceV4',events)
local requests=0;activate.Event:Connect(function()requests+=1 end);char.ChildAdded:Fire(energy)
local busy=char:FindFirstChild('Busy')or obj('BoolValue','Busy',char);busy.Value=true
m.Engine:Press('Z');local attacks=m.Engine.Requests
energy.Value=1
assert(m.KitLifecycle.State.V4Pending and not m.Engine.Held.Z and requests==0,'Full V4 must release owned skills before waiting for Busy')
advance(.6);assert(m.Engine.Requests==attacks and m.Engine.Phase=='V4')
busy.Value=false;advance(.2);assert(requests==1)
advance(1.2);assert(m.Engine.Requests==attacks and requests==1 and m.Tracker.Following==false,'V4 confirmation must own attacks/tracking beyond the old quarter-second window')
transformed.Value=true;advance(.8);assert(not m.KitLifecycle.State.V4Pending and m.Engine.Requests>attacks)
transformed.Value=false;advance(.2);local before=m.Engine.Requests
advance(6.1);assert((m.KitLifecycle.State.V4BackoffUntil or 0)>e.tick(),'Missing acknowledgement must get a bounded combat/retry window')
advance(.6);assert(m.Engine.Requests>before,'Failed V4 confirmation must not leave the farmer permanently AFK')
m.SetOption('AutoV4',false);advance(.1);assert(not root:FindFirstChild('WinterGravityV4Hold'))
-- Healing at a 350-stud height difference must use F even below normal 600-stud travel range.
hum.Health=20;advance(.15);assert(m.Engine.Retreating)
root.Position=er.Position+e.Vector3.new(0,350,0);root.CFrame=e.CFrame.new(root.Position)
local function transfers()local n=0;for _,packet in ipairs(packets)do if packet[2]==true then n+=1 end end;return n end
local casts=transfers();m.Engine.NextGravityAt=0
local cooldown=skills:FindFirstChild(gravity.Name):FindFirstChild('F'):FindFirstChild('Cooldown');cooldown.Visible=true;cooldown.Size=e.UDim2.new(1,0,1,0)
hum.Health=90;advance(.4);assert(not m.Engine.Retreating and m.Engine.Transfer and transfers()==casts,'Recovered return must wait for F cooldown')
cooldown.Visible=false;advance(1.6);assert(transfers()==casts+1 and not m.Engine.Transfer and m.Engine.Running,'Recovered high return must use the existing native Gravity protocol once')
assert(root.Position.Y<er.Position.Y+150)
w:Destroy();e.advance(.3);assert(not root:FindFirstChild('WinterGravityV4Hold'))
print('PASS V4 input release/confirmation priority/bounded retry and healed high return through F cooldown/native transport')
-- Check the precise follow/release interval independently from combat/tool scheduling.
local pulseRt=Runtime.new();local pe=pulseRt.Env;local pw=pulseRt.Services.Workspace
local own=pe.Instance.new('Model',pw);local ph=pe.Instance.new('Humanoid',own);ph.Health=100
local pr=pe.Instance.new('Part',own);pr.CFrame=pe.CFrame.new()
local enemyModel=pe.Instance.new('Model',pw);local enemyHum=pe.Instance.new('Humanoid',enemyModel);enemyHum.Health=100
local enemyRoot=pe.Instance.new('Part',enemyModel);enemyRoot.CFrame=pe.CFrame.new(40,40,0);enemyRoot.AssemblyLinearVelocity=pe.Vector3.zero
local engine={Running=true,Snapshot={Target={Token=enemyModel,Root=enemyRoot}}}
local adapter={Settings={WaterMinY=18},Character=function()return own,pr,ph end,GravityTool=function()end}
local pulse=pulseRt:Run(fs.readFile('standalone/gravity-source/src/tracker.luau'))(adapter,engine,pulseRt.Services)
pulse.Chase();pulseRt.Services.RunService.Stepped:Fire();assert(pulse.Following and(pr.Position-enemyRoot.Position).Magnitude<4)
pulseRt.Env.advance(.3);local stopped=pr.CFrame;enemyRoot.CFrame=pe.CFrame.new(100,40,0);pulseRt.Services.RunService.Stepped:Fire()
assert(not pulse.Following and pr.CFrame==stopped)
pulseRt.Env.advance(.3);pulseRt.Services.RunService.Stepped:Fire();assert(pulse.Following and(pr.Position-enemyRoot.Position).Magnitude<4)
engine.V4Reserved=true;pulseRt.Services.RunService.Stepped:Fire();assert(not pulse.Following)
pulse.Destroy();print('PASS Gravity follow/release pulse at 0.3 seconds, direct follow and V4 movement exclusion')
