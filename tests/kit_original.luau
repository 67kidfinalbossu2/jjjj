-- Compare production Kit with the supplied core under the same gameplay timeline.
local Runtime=require('./runtime');local fs=require('@lune/fs')
local supplied=fs.readFile('standalone/kit-source/OriginalCore.luau')..'\nreturn createBountyEngine()'
local production=fs.readFile('modules/supplied/bounty.lua')
local function scenario(source)
 local rt=Runtime.new();local e=rt.Env;e.tick=function()return 1700000000+e.os.clock()end
 local random=table.clone(math);random.random=function(a,b)if b then return a elseif a then return 1 else return .4 end end;e.math=random
 local function obj(kind,name,parent)local o=e.Instance.new(kind,parent);o.Name=name;return o end
 local players=rt.Services.Players;local me=players.LocalPlayer;me.Team={Name='Marines'}
 local char=obj('Model','Local',rt.Services.Workspace);me.Character=char
 local root=obj('Part','HumanoidRootPart',char);root.CFrame=e.CFrame.new(0,40,0);root.AssemblyLinearVelocity=e.Vector3.zero
 local hum=obj('Humanoid','Humanoid',char);hum.Health=12000;hum.MaxHealth=12000;hum.Sit=false
 hum.GetState=function()return e.Enum.HumanoidStateType.Running end;hum.ChangeState=function()end
 hum.GetStateEnabled=function()return true end;hum.SetStateEnabled=function()end
 local bag=obj('Backpack','Backpack',me)
 local fruit=obj('Tool','Kitsune-Kitsune',bag);fruit.ToolTip='Blox Fruit'
 local fruitClick=obj('RemoteEvent','LeftClickRemote',fruit)
 local melee=obj('Tool','Sanguine Art',bag);melee.ToolTip='Melee';melee.Activate=function()end
 hum.EquipTool=function(_,tool)
  for _,item in ipairs(char:GetChildren())do if item:IsA('Tool')then item.Parent=bag end end
  tool.Parent=char
 end
 local packets={};local function packet(label,...)
  local args=table.pack(...);local values={label}
  for i=1,args.n do
   local v=args[i]
   if typeof(v)=='Vector3' then values[#values+1]=tostring(v)
   elseif type(v)=='table'and v.ClassName then values[#values+1]=v.Name
   elseif type(v)=='table'then values[#values+1]='hits:'..#v
   else values[#values+1]=tostring(v)end
  end
  packets[#packets+1]=table.concat(values,'|')
 end
 fruitClick.FireServer=function(_,...)packet('Fruit',...)end
 local modules=obj('Folder','Modules',rt.Services.ReplicatedStorage);local net=obj('Folder','Net',modules)
 for _,name in ipairs({'RE/RegisterAttack','RE/RegisterHit'})do
  local remote=obj('RemoteEvent',name,net);remote.FireServer=function(_,...)packet(name,...)end
 end
 local remotes=obj('Folder','Remotes',rt.Services.ReplicatedStorage);local comm=obj('RemoteEvent','CommE',remotes)
 comm.OnClientEvent=obj('BindableEvent','CombatEvents').Event;comm.FireServer=function()end
 local pg=me:FindFirstChildOfClass('PlayerGui');obj('ScreenGui','Main',pg)
 local targets={}
 for i,name in ipairs({'Alpha','Beta'})do
  local player=obj('Player',name,players);player.DisplayName=name;player.UserId=400+i;player.Team={Name='Pirates'}
  player.Character=obj('Model',name..'Character',rt.Services.Workspace)
  local tr=obj('Part','HumanoidRootPart',player.Character);tr.CFrame=e.CFrame.new(i*20,40,0)
  local th=obj('Humanoid','Humanoid',player.Character);th.Health=12000;th.MaxHealth=12000
  local head=obj('Part','Head',player.Character);head.CFrame=tr.CFrame
  local data=obj('Folder','Data',player);local level=obj('IntValue','Level',data);level.Value=2800
  local stats=obj('Folder','leaderstats',player);local bounty=obj('IntValue','Bounty/Honor',stats);bounty.Value=3000000
  local old=bounty.IsA;bounty.IsA=function(self,c)return c=='ValueBase'or old(self,c)end
  targets[#targets+1]={Player=player,Root=tr,Humanoid=th}
 end
 players.GetPlayers=function()return {me,targets[1].Player,targets[2].Player}end
 e.Scope=rt:Run(fs.readFile('Scope.lua')).new()
 local m=rt:Run(source)
 for _,key in ipairs({'AutoInstinct','AutoV4','AutoBuso','AutoServerHop','LowEffects','GraphicsFlags'})do m.SetOption(key,false)end
 m.SetOption('MeleeInterval',.25) -- requested timing in both comparison runs
 if m.Settings.AutoV3~=nil then m.SetOption('AutoV3',false)end
 local snapshots={}
 local function step(time)
  for _=1,math.ceil(time/.05)do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05);rt.Services.RunService.Stepped:Fire(0,.05)end
 end
 local function snap(label)
  local s=m.State;local p=root.CFrame.Position
  snapshots[#snapshots+1]=table.concat({label,tostring(s.Running),s.Target and s.Target.Name or'None',tostring(s.HealthRetreat==true),tostring(s.FlyingUp),tostring(s.WaitingToHop),#packets,string.format('%.3f %.3f %.3f',p.X,p.Y,p.Z)},'|')
 end
 m.Start();step(1);snap('hunt')
 assert(#packets>0 and m.State.Running and m.State.Target,'Normal M1 and melee must run with the original target selection')
 local sawFruit,sawMelee=false,false
 for _,value in ipairs(packets)do if value:sub(1,6)=='Fruit|'then sawFruit=true elseif value:sub(1,14)=='RE/RegisterHit'then sawMelee=true end end
 assert(sawFruit and sawMelee,'Both original fruit and melee packet paths must actually execute')
 targets[1].Humanoid.Health=0;step(.7);snap('next-target')
 step(1.4);snap('continued-hunt')
 hum.Health=2500;step(.2);snap('retreat');assert(m.State.HealthRetreat)
 hum.Health=10000;step(.7);snap('recovered');assert(not m.State.HealthRetreat)
 m.Stop();local stopped=#packets;step(.6);snap('stop');assert(#packets==stopped)
 m.Start();step(.7);snap('restart');assert(m.State.Running)
 -- The supplied one-shot remains optional and keeps its own remote packets/timing.
 m.SetOption('KitOneShot',true);root.CFrame=targets[2].Root.CFrame;step(.7);snap('one-shot');assert(m.State.OneShotStatus and m.State.OneShotStatus:find('Kit combo',1,true),'Original optional one-shot packets must execute')
 local tracePackets=table.clone(packets)
 if source==production then
  m.SetOption('KitOneShot',false)
  local savedParent=targets[2].Root.Parent;targets[2].Root.Parent=nil;local sent=#packets;step(2)
  assert(m.State.Target==targets[2].Player and m.State.TargetSuspended and not m.State.Killed[targets[2].Player]and #packets==sent,'Temporary disappearance must preserve the target without attacking or marking a kill')
  targets[2].Root.Parent=savedParent;step(.7)
  assert(not m.State.TargetSuspended and m.State.Target==targets[2].Player and #packets>sent,'A returning target must resume normal attacks')
  local portal=obj('BoolValue','TempSafeZone',targets[2].Player.Character);portal.Value=true
  step(1);assert(m.State.TargetSuspended and not m.State.Killed[targets[2].Player]);portal:Destroy();step(.6);assert(not m.State.TargetSuspended)
  assert(m.Settings.MeleeInterval==.25)
  m.Stop();targets[1].Humanoid.Health=12000;targets[2].Humanoid.Health=0
  m.SetOption('AutoServerHop',true);m.SetOption('KitOneShot',false)
  m.Start();step(.6);assert(m.State.Target==targets[1].Player)
  targets[1].Humanoid.Health=0;targets[1].Humanoid.Died:Fire();step(.1);assert(not m.State.HopQueued)
  step(9.7);assert(not m.State.HopQueued,'Neither exhaustion nor the old timeout may bypass the ten-second search')
  step(.4);assert(m.State.HopQueued,'No target after ten seconds must request the original server hop')
  m.Stop();targets[1].Humanoid.Health=12000;targets[2].Humanoid.Health=0
  m.Start();step(.6);targets[1].Humanoid.Health=0;step(2)
  targets[2].Humanoid.Health=12000;step(.6)
  assert(m.State.Target==targets[2].Player and not m.State.HopQueued,'A new eligible target must cancel the post-kill wait')
  step(11);assert(m.State.Running and not m.State.HopQueued,'The old deadline must not hop while hunting the new target')
 end
 m.Destroy();e.Scope:Destroy();step(.6)
 return snapshots,tracePackets
end
local original,originalPackets=scenario(supplied)
local restored,restoredPackets=scenario(production)
assert(#original==#restored)
for i,value in ipairs(original)do assert(value==restored[i],value..'\nvs\n'..restored[i])end
assert(#originalPackets==#restoredPackets,#originalPackets..' vs '..#restoredPackets)
for i,value in ipairs(originalPackets)do assert(value==restoredPackets[i],'Packet '..i..': '..value..' vs '..restoredPackets[i])end
print('PASS original Kit normal-combat traces/packets; production-only transient/Portal recovery; 0.25s melee, ten-second post-kill hop and cancellation')
