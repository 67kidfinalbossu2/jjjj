local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local S=rt.Services;local me=S.Players.LocalPlayer
local function obj(kind,name,parent)local v=e.Instance.new(kind,parent);v.Name=name;return v end
local c=obj('Model','Character',S.Workspace);me.Character=c;me.Team={Name='Pirates'}
local h=obj('Humanoid','Humanoid',c);h.Health=100
local root=obj('Part','HumanoidRootPart',c);root.CFrame=e.CFrame.new(0,30,0);root.CanCollide=true
local bag=obj('Backpack','Backpack',me);local tool=obj('Tool','Soul Guitar',c);tool.ToolTip='Gun'
h.EquipTool=function(_,v)for _,t in ipairs(c:GetChildren())do if t:IsA('Tool')then t.Parent=bag end end;v.Parent=c end
local folder=obj('Folder','Enemies',S.Workspace)
local function npc(name,x,parent)
 local m=obj('Model',name,parent or folder);local hum=obj('Humanoid','Humanoid',m);hum.Health=100
 local r=obj('Part','HumanoidRootPart',m);r.CFrame=e.CFrame.new(x,30,0)
 local head=obj('Part','Head',m);head.CFrame=r.CFrame;return m,hum,r
end
local a,ah,ar=npc('Bandit [Lv. 5]',10);local b,bh,br=npc('Reborn Skeleton [Lv. 1975]',25)
local playerModel,ph,pr=npc('Other player',5);S.Players.GetPlayerFromCharacter=function(_,m)return m==playerModel and{}or nil end
local questData={BanditQuest1={{Task={Bandit='5'},LevelReq=1}},JungleQuest={{Task={Monkey=6},LevelReq=10},{Task={Gorilla=8},LevelReq=15}},BartiloQuest={{Task={SwanPirate=50},LevelReq=200}},MarineQuest={{Task={Trainee=8},LevelReq=1}}}
local guide={Data={NPCList={
 {InternalQuestName='BanditQuest1',Levels={1},Position=e.Vector3.new(0,30,0)},
 {InternalQuestName='JungleQuest',Levels={10,15},Position=e.Vector3.new(40,30,0)},
 {InternalQuestName='BartiloQuest',Levels={200},Position=e.Vector3.new(0,30,0)},
 {InternalQuestName='MarineQuest',Levels={1},Position=e.Vector3.new(0,30,0)},
}}}
obj('ModuleScript','Quests',S.ReplicatedStorage);obj('ModuleScript','GuideModule',S.ReplicatedStorage)
e.require=function(m)return m.Name=='Quests'and questData or guide end
local pd=obj('Folder','Data',me);local level=obj('IntValue','Level',pd);level.Value=1
local remotes=obj('Folder','Remotes',S.ReplicatedStorage);local comm=obj('RemoteFunction','CommF_',remotes)
local starts=0;comm.InvokeServer=function(_,cmd,q,index)assert(cmd=='StartQuest'and q=='BanditQuest1'and index==1);starts+=1;e.task.wait(.3)end
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}})
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local all=table.clone(e);for k,v in pairs(env)do all[k]=v end;return luau.load(source,{debugName=name,environment=all})end})
local gun=bridge:Load('modules/farm/gun_shoot.lua');local named=obj('RemoteFunction','Named',h);local blank=obj('RemoteFunction',' ',h);local shots=0;local namedShots=0
named.InvokeServer=function()namedShots+=1 end
blank.InvokeServer=function(_,cmd,pos)assert(cmd=='TAP'and pos==ar.Position);shots+=1;e.task.wait(.3)end
assert(gun.GuitarShoot(ar.Position,tool));assert(gun.GuitarShoot(ar.Position,tool));assert(shots==1 and namedShots==0,'Blank remotes must win, with one in-flight request')
e.advance(.4);blank:Destroy();assert(gun.GuitarShoot(ar.Position,tool)and namedShots==1)
named:Destroy();local native=obj('RemoteEvent','RemoteEvent',tool);native.FireServer=function(_,cmd,pos)assert(cmd=='TAP');shots+=1 end
assert(gun.GuitarShoot(ar.Position,tool))
native:Destroy();local events=obj('Folder','Events',S.ReplicatedStorage);local bind=obj('BindableFunction','ShootSoulGuitar',events);bind.Invoke=function(_,pos)assert(pos==ar.Position);shots+=1 end
assert(gun.GuitarShoot(ar.Position,tool));bind:Destroy()
local normal=obj('Tool','Acidum Rifle',bag);normal.ToolTip='Gun';local shoot=obj('RemoteFunction','RemoteFunctionShoot',normal)
local generic=0;shoot.InvokeServer=function(_,pos,head)assert(pos==head.Position and head.Parent~=playerModel);generic+=1 end
assert(gun.Shoot(normal,ar.Position,a:FindFirstChild('Head'))and generic==1)
local farm=bridge:Load('modules/farm/farm_controller.lua');local aura=bridge:Load('modules/farm/npc_aura.lua')
assert(farm.SelectQuest(questData,guide.Data,14,'Pirates').Mob=='Monkey')
assert(farm.SelectQuest(questData,guide.Data,500,'Pirates').Mob=='Gorilla','One-time Bartilo quests must not replace level farming')
assert(farm.SelectQuest(questData,guide.Data,1,'Marines').Mob=='Trainee')
assert(farm.SelectQuest(questData,guide.Data,1,'Pirates').Mob=='Bandit')
local function step(n)for _=1,n do e.advance(.1);S.RunService.Heartbeat:Fire(.1)end end
bridge:Dispatch({Id='Farm'},{Feature='farm',Key='enabled',Name='Auto farm'},true);step(2);assert(starts==1);step(4);assert(starts==1,'The pending quest request must not repeat each tick')
guide.Data.QuestData={Task={Bandit=1}};farm.Dispatch('weapon','Gun',w);normal.Parent=c;tool.Parent=bag
step(5);assert(farm.State.Target==a and generic>1 and starts==1,'Active quests with one NPC remaining must continue farming')
local old=generic;h.Health=0;step(3);assert(farm.Enabled and generic==old and root.CanCollide)
h.Health=100;step(4);assert(farm.Enabled and generic>old,'Farm must resume after a live character returns')
farm.Dispatch('method','Bones',w);farm.Dispatch('weapon','Melee',w)
local melee=obj('Tool','Melee',bag);melee.ToolTip='Melee';local hits=0;melee.Activate=function()hits+=1 end
step(5);assert(farm.State.Target==b and hits>0,'NPC group names must tolerate level suffixes')
step(125);assert(farm.Status:find('Waiting',1,true),'A non-damaging target must be skipped rather than stall forever')
farm.SetEnabled(false);assert(root.CanCollide and not root:FindFirstChild('WinterFarmHold'))
-- Aura has no player targets, no equipment ownership and no idle packet loop.
normal.Parent=c;melee.Parent=bag;local before=generic;aura.Set('farm',true);step(3);assert(generic==before)
farm.SetEnabled(true);farm.Dispatch('method','Selected NPC',w);farm.Dispatch('target','Bandit',w);farm.Dispatch('weapon','Gun',w);step(4)
local targets=aura.Targets(root,200);assert(#targets==2,'Only live NPC models may be included')
assert(aura.Status~='Off'and aura.Requests>0)
local fruit=obj('Tool','Kitsune',c);fruit.ToolTip='Blox Fruit';normal.Parent=bag
local netFolder=obj('Folder','Modules',S.ReplicatedStorage);local net=obj('Folder','Net',netFolder)
local attack=obj('RemoteEvent','RE/RegisterAttack',net);local hit=obj('RemoteEvent','RE/RegisterHit',net);local bursts=0
attack.FireServer=function(_,interval)assert(interval==.15)end
hit.FireServer=function(_,head,targets)bursts+=1;for _,entry in ipairs(targets)do assert(entry[1]~=playerModel)end end
local click=obj('RemoteEvent','LeftClickRemote',fruit);click.FireServer=function()end
aura.Set('farm_fruit',true);farm.Dispatch('weapon','Blox Fruit',w);step(4);assert(bursts>0,'Fruit bursts must use only the current NPC target set')
local beforeFallback=bursts;netFolder:Destroy()
local altAttack=obj('RemoteEvent','RE/RegisterAttack',remotes);altAttack.FireServer=function()end
local altHit=obj('RemoteEvent','RE/RegisterHit',remotes);altHit.FireServer=function()bursts+=1 end
step(15);assert(bursts>beforeFallback,'Replaced attack remotes must resolve through the original fallback locations')
local beforeBusy=bursts;c:SetAttribute('Busy',true);step(4);assert(bursts==beforeBusy);c:SetAttribute('Busy',false)
bridge:ResetEffects();assert(not farm.Enabled);farm.Dispatch('enabled',true,w);step(2);assert(farm.Enabled,'Config reset must not permanently disable the farm controller')
local tiki={Config={Enabled=false},State={}};tiki.SetEnabled=function(v)tiki.Config.Enabled=v end
bridge.Modules['modules/supplied/tiki.lua']={Value=tiki,Scope=rt:Run(fs.readFile('Scope.lua')).new()}
bridge:Dispatch({Id='TikiKaitun'},{Feature='tiki',Key='enabled',Name='Tiki Kaitun'},true)
assert(tiki.Config.Enabled and not farm.Enabled,'Tiki must take movement ownership from Farm')
bridge:Dispatch({Id='Farm'},{Feature='farm',Key='enabled',Name='Auto farm'},true)
assert(farm.Enabled and not tiki.Config.Enabled,'Farm must take movement ownership from Tiki')
bridge:Destroy();w:Destroy();local sent=generic;step(10);assert(generic==sent and rt:CountInputListeners()==0)
print('PASS supplied GuitarShoot routing/coalescing, generic gun packets, live quest selection, confirmation wait, last NPC, respawn, group filters, watchdog and cleanup')
