local Runtime=require('./runtime')
local fs=require('@lune/fs')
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
e.Scope=rt:Run(fs.readFile('Scope.lua')).new()
local m=rt:Run(fs.readFile('modules/supplied/gravity_bounty.lua'))
for _,name in ipairs({'AutoV4','AutoV3','AutoKen','AutoBuso','AutoPvP','AutoHop'})do m.SetOption(name,false)end
local function advance(t)for _=1,math.ceil(t/.05)do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05);rt.Services.RunService.Stepped:Fire(0,.05)end end
me:SetAttribute('SafeZone',true)
m.Start();advance(13.5)
assert(m.Engine.Running and m.Engine.TargetId==enemy.UserId and not m.Engine.Skipped[enemy.UserId],'Local protection must not consume the no-damage timer or skip an untouched target')
assert(m.Engine.Requests==0,'Protected local player must not issue combat attacks')
me:SetAttribute('SafeZone',false);advance(2)
assert(m.Engine.Running and m.Engine.TargetId==enemy.UserId and m.Engine.Requests>0,'Combat must resume automatically after local protection clears')
m.Stop();advance(95);m.Start();advance(1)
assert(m.Engine.TargetId==enemy.UserId and not m.Engine.Skipped[enemy.UserId],'Restart must not reuse an expired pursuit clock and skip the same target')
m.Stop()
local origin=obj('Folder','_WorldOrigin',world);local zones=obj('Folder','SafeZones',origin)
local zone=obj('Part','Zone',zones);zone.Position=er.Position;zone.Size=e.Vector3.new(100,100,100)
local target,reason=m.Adapter:Target(enemy);assert(not target and reason=='SafeZone','Native safe-zone geometry must exclude protected targets')
zone.Position=er.Position+e.Vector3.new(1000,0,0)
assert(m.Adapter:Target(enemy),'Moving out of a live zone must clear protection immediately')
-- RJR's exception belongs only to a confirmed current engagement, not merely a visible HUD.
m.Adapter:WatchTarget(enemy.UserId);char:SetAttribute('InCombat',true);enemy.Character:SetAttribute('InCombat',true)
root.Position=er.Position+e.Vector3.new(10,0,0);root.CFrame=e.CFrame.new(root.Position)
m.Adapter:Read(enemy.UserId);zone.Position=er.Position
local engaged=m.Adapter:Read(enemy.UserId);assert(engaged.Target and not engaged.LocalProtected,'Confirmed nearby combat must retain the current target across a zone boundary')
char:SetAttribute('InCombat',false);engaged=m.Adapter:Read(enemy.UserId);assert(not engaged.Target and engaged.TargetFailure=='SafeZone')
zone.Position=er.Position+e.Vector3.new(1000,0,0)
local session=obj('Folder','PvpSessionComponent',enemy);local pointer=obj('ObjectValue','pvpArenaPointer',session);pointer.Value=enemy.Character
target,reason=m.Adapter:Target(enemy);assert(not target and reason=='Arena');session:Destroy()
enemy:SetAttribute('PvpDisabled',true);target,reason=m.Adapter:Target(enemy);assert(not target and reason=='PvPDisabled')
enemy:SetAttribute('PvpDisabled',false)
eb.Value=1000000;target,reason=m.Adapter:Target(enemy);assert(not target and reason=='BountyFilter');eb.Value=3000000
origin:Destroy()
local remotes=obj('Folder','Remotes',rt.Services.ReplicatedStorage);local comm=obj('RemoteFunction','CommF_',remotes)
local calls={};comm.InvokeServer=function(_,name)
 calls[#calls+1]=name
 if name=='Buso'then e.task.wait(100)elseif name=='EnablePvp'then me:SetAttribute('PvpDisabled',false)end
end
m.SetOption('AutoPvP',true);m.SetOption('AutoBuso',true);m.Adapter.NextSupport=0
me:SetAttribute('PvpDisabled',true);er.Position=root.Position+e.Vector3.new(20,0,0);er.CFrame=e.CFrame.new(er.Position)
m.Start();advance(1)
assert(calls[1]=='EnablePvp'and me:GetAttribute('PvpDisabled')==false,'A delayed Buso RPC must not block Auto PvP')
local busoCalls=0;for _,name in ipairs(calls)do if name=='Buso'then busoCalls+=1 end end
advance(3.2);local after=0;for _,name in ipairs(calls)do if name=='Buso'then after+=1 end end
assert(busoCalls==1 and after==1,'A pending Buso request must not be duplicated')
m.Stop();for _,name in ipairs({'Sword','Melee','Gun','Fruit'})do m.SetCategory(name,false)end
local canStart,why=m.CanStart();assert(not canStart and why:find('combat category',1,true),'An all-Off combat configuration must explain why it cannot attack')
m:Destroy();e.Scope:Destroy()
print('PASS local safe-zone pause beyond watchdog timeout, retained target and automatic combat resumption')
