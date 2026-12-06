local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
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
 local commF=obj('RemoteFunction','CommF_',remotes)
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
 local queued={};e.queueonteleport=function(source)queued[#queued+1]=source end
 local dryGround=false
 e.RaycastParams={new=function()return{}end}
 rt.Services.Workspace.Raycast=function()if dryGround then return{Instance={Name='CafeFloor'},Material=e.Enum.Material.Grass,Position=e.Vector3.new(0,0,0),Normal=e.Vector3.new(0,1,0)}end end
 local m=rt:Run(fs.readFile('modules/supplied/bounty.lua'))
 for _,key in ipairs({'AutoInstinct','AutoV4','AutoBuso','AutoServerHop','LowEffects','GraphicsFlags'})do m.SetOption(key,false)end
 m.SetOption('MeleeInterval',.25) -- requested timing in both comparison runs
 if m.Settings.AutoV3~=nil then m.SetOption('AutoV3',false)end

local playerData=obj('Folder','Data',me);local eaten=obj('StringValue','DevilFruit',playerData);eaten.Value='Kitsune-Kitsune'
local origin=obj('Folder','_WorldOrigin',rt.Services.Workspace);local zones=obj('Folder','SafeZones',origin)
local safe=obj('Part','Cafe',zones);safe.CFrame=e.CFrame.new(500,40,0);safe.Size=e.Vector3.new(100,100,100)
targets[2].Root.CFrame=e.CFrame.new(500,40,0)
local gamma=obj('Player','Gamma',players);gamma.DisplayName='Gamma';gamma.UserId=500;gamma.Team={Name='Pirates'}
gamma.Character=obj('Model','GammaCharacter',rt.Services.Workspace)
local gammaRoot=obj('Part','HumanoidRootPart',gamma.Character);gammaRoot.CFrame=e.CFrame.new(520,40,0)
local gammaHum=obj('Humanoid','Humanoid',gamma.Character);gammaHum.Health=12000
local gammaData=obj('Folder','Data',gamma);local gammaLevel=obj('IntValue','Level',gammaData);gammaLevel.Value=2800
local disabled=obj('Player','Disabled',players);disabled.Character=gamma.Character;disabled:SetAttribute('PvpDisabled',true)
players.GetPlayers=function()return{me,targets[1].Player,targets[2].Player,gamma,disabled}end
local npcs=obj('Folder','NPCs',rt.Services.Workspace);local dealer=obj('Model','Boat Dealer',npcs)
local dealerRoot=obj('Part','HumanoidRootPart',dealer);dealerRoot.CFrame=e.CFrame.new(0,40,0)
local luxury=obj('Model','Luxury Boat Dealer',npcs);local luxuryRoot=obj('Part','HumanoidRootPart',luxury);luxuryRoot.CFrame=dealerRoot.CFrame
local requested={}
local boats=obj('Folder','Boats',rt.Services.Workspace);local ship,driver,passenger,second;local purchases=0
commF.InvokeServer=function(_,command,kind)
 if command~='BuyBoat'then return true end
 requested[#requested+1]=kind
 if kind=='Miracle'then return 'Not owned' end
 assert(kind=='Dinghy','Unavailable Miracle must fall back to Dinghy');purchases+=1
 ship=obj('Model','Dinghy',boats);ship:SetAttribute('Owner',me.UserId)
 local hull=obj('Part','Hull',ship);hull.CFrame=dealerRoot.CFrame;hull.CanCollide=true;ship.PrimaryPart=hull
 driver=obj('VehicleSeat','Driver',ship);driver.CFrame=hull.CFrame;driver.CanCollide=true
 passenger=obj('Seat','Passenger',ship);passenger.CFrame=hull.CFrame*e.CFrame.new(0,0,-6);passenger.CanCollide=true
 second=obj('Seat','Passenger2',ship);second.CFrame=hull.CFrame*e.CFrame.new(0,0,6);second.CanCollide=true
 driver.Sit=function(_,h)driver.Occupant=h;h.SeatPart=driver;h.Sit=true end
 ship.PivotTo=function(_,cf)
  local delta=cf*hull.CFrame:Inverse()
  for _,part in ipairs(ship:GetDescendants())do if part:IsA('BasePart')then part.CFrame=delta*part.CFrame end end
  for _,who in ipairs(players:GetPlayers())do
   local c=who.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local r=c and c:FindFirstChild('HumanoidRootPart')
   if h and r and h.SeatPart and h.SeatPart:IsDescendantOf(ship)then r.CFrame=h.SeatPart.CFrame end
  end
 end
 return true
end
hum.ChangeState=function(_,state)
 if state==e.Enum.HumanoidStateType.Jumping and hum.SeatPart then hum.SeatPart.Occupant=nil;hum.SeatPart=nil end
end
local b=rt:Run(fs.readFile('modules/pvp/boat_workflow.lua'))
local hakiRequests,kenRequests=0,0
local nativeInvoke=commF.InvokeServer
commF.InvokeServer=function(self,command,...)if command=='Buso'then hakiRequests+=1;return true end;return nativeInvoke(self,command,...)end
comm.FireServer=function(_,command,value)if command=='Ken'and value==true then kenRequests+=1 end end
local combo=rt:Run(fs.readFile('modules/pvp/kit_boat.lua'));combo.Configure(m,b);combo.PreferredBoat='Miracle';assert(combo.ServerHop and not combo.BoatEnabled);combo.SetBoatEnabled(true);combo.SetServerHop(false)
m.SetOption('AutoServerHop',true);m.SetOption('ResumeAfterHop',true)
local function step(n)
 for _=1,n do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05);rt.Services.RunService.Stepped:Fire(0,.05)end
end
local function waitFor(predicate,label)
 for _=1,800 do if predicate()then return end;step(1)end
 error(label..': '..combo.Status..' / '..b.Status)
end
assert(combo.CanStart());combo.Start();step(20)
root.CFrame=e.CFrame.new(1200,40,0);rt.Services.RunService.Heartbeat:Fire(.001)
local originalTween=assert(m.State.TweenObj,'The real original Kit tween must exist for this check')
root.CFrame=e.CFrame.new(root.Position.X,-40,root.Position.Z);rt.Services.RunService.Stepped:Fire(0,.05)
assert(root.Position.Y>=8,'Owned Kit travel must recover above water')
assert(originalTween==m.State.TweenObj,'Water safety must preserve the original tween object')
local travelPart=assert(m.State.PartTele);local x,z=travelPart.Position.X,travelPart.Position.Z
travelPart.CFrame=e.CFrame.new(x,-50,z);rt.Services.RunService.Stepped:Fire(0,.05)
assert(travelPart.Position.Y>=8 and travelPart.Position.X==x and travelPart.Position.Z==z and originalTween==m.State.TweenObj,'Water recovery must preserve original horizontal travel and its tween')
dryGround=true;e.advance(.3);root.CFrame=e.CFrame.new(root.Position.X,0,root.Position.Z);travelPart.CFrame=root.CFrame
assert(root.Position.Y==0 and travelPart.Position.Y==0,'Low solid ground must keep the original route without a water snap')
dryGround=false;e.advance(.3);root.CFrame=e.CFrame.new(root.Position.X,40,root.Position.Z)
assert(combo.Phase=='Hunt'and m.State.Target==targets[1].Player and purchases==0,'Outside combat must happen before buying a boat')
assert(#packets>0,'The original Kit engine must actually attack the outside player')
assert(not m.Settings.AutoServerHop and not m.Settings.ResumeAfterHop)
local resumePath='WinterSoul-Kit-Resume-'..me.UserId..'.json'
local function replayQueue()
 local env=table.clone(e);local globals={};env._G=globals;env.getgenv=function()return globals end
 local calls=0;env.game=table.clone(e.game);env.game.HttpGet=function(_,url)assert(url:find('/main/Loader.lua',1,true));calls+=1;return'return true'end
 env.loadstring=function(source)return function()return true end end
 luau.load(queued[1],{environment=env})()
 return calls,globals
end
local persisted=rt.Services.HttpService:JSONDecode(rt.Files[resumePath]);assert(persisted.Enabled and persisted.Settings.ResumeAfterHop and #queued==1,'The coordinator must retain portable resume intent while the original engine is temporarily stopped')
assert(m.IsEligible(targets[2].Player),'The original core would accept this unflagged player; geometry must narrow it')
targets[1].Humanoid.Health=0
waitFor(function()return combo.Phase=='Extract'end,'Expected boat stage after outside players were exhausted')
local before=#packets
waitFor(function()return b.Status:find('confirmation: Beta',1,true)~=nil end,'Expected native passenger handshake')
assert(rt.Services.HttpService:JSONDecode(rt.Files[resumePath]).Enabled,'Boat handoff must not clear the resume intent')
local reloads,resumed=replayQueue();assert(reloads==1 and resumed.WinterSoulResumeBounty and resumed.WinterSoulResumeBountyTeam==m.Settings.Team,'The queued callback must actually reload Kit during boat handoff')
assert(not m.State.Running and #packets==before and purchases==1 and b.MaxPassengers==1 and b.StrictBoatType,'Kit movement and attacks must be stopped during boat travel')
assert(requested[1]=='Miracle'and requested[2]=='Dinghy'and #requested==2,'Miracle must be tried once before the small-boat fallback')
targets[2].Humanoid.SeatPart=passenger;passenger.Occupant=targets[2].Humanoid
targets[2].Player:SetAttribute('SafeZone',true)
waitFor(function()return combo.Phase=='Release'end,'Expected successful single-passenger extraction')
assert(combo.Extractions==1 and b.Completed==1 and #b.LastPassengers==1 and b.LastPassengers[1]==targets[2].Player)
assert((targets[2].Root.Position-safe.Position).Magnitude>=747 and not second.Occupant)
step(10);assert(not m.State.Running and #packets==before,'Protection flags must clear before combat resumes')
targets[2].Player:SetAttribute('SafeZone',false)
waitFor(function()return combo.Phase=='Hunt'end,'Expected original Kit handoff after native protection clears')
step(10);assert(m.State.Running and m.State.Target==targets[2].Player)
root.CFrame=targets[2].Root.CFrame;step(20);assert(#packets>before,'Original attacks must resume after successful extraction')
targets[2].Humanoid.Health=0
waitFor(function()return combo.Phase=='Extract'end,'Expected next single-passenger run')
gamma:SetAttribute('PvpDisabled',true)
waitFor(function()return combo.Phase=='Empty'end,'PvP disabling must prevent the later capture');assert(combo.Active,'An empty server must keep scanning when hop is disabled');combo.Stop()
assert(combo.Extractions==1 and not m.State.Running and not b.Active and m.GetTargetFilter()==nil)
assert(m.Settings.AutoServerHop and m.Settings.ResumeAfterHop and b.MaxPassengers==nil and b.StrictBoatType==nil,'Stop must restore scoped preferences and boat settings')
assert(not m.State.HopQueued and gammaRoot.Position==e.Vector3.new(520,40,0))
-- Off during a fresh run cancels every stage and all later callbacks.
targets[1].Humanoid.Health=12000;combo.Start();step(10);combo.Stop();local stopped=#packets;step(30)
assert(not combo.Active and not m.State.Running and not b.Active and #packets==stopped)
-- Boat travel never continues through low health, even while a pickup is pending.
targets[1].Humanoid.Health=0;gamma:SetAttribute('PvpDisabled',false)
ship.Name='Miracle';local requestsBefore=#requested
combo.Start();waitFor(function()return b.Status:find('confirmation: Gamma',1,true)~=nil end,'Expected the already-owned Miracle')
assert(b.BoatType=='Miracle'and #requested==requestsBefore and purchases==1,'An owned Miracle must be reused without buying the fallback')
combo.Stop();ship.Name='Dinghy'
combo.Start();assert(combo.Phase=='Extract');hum.Health=1000;step(5)
assert(combo.Active and combo.Phase=='Recover'and not b.Active and not m.State.Running and combo.Status:find('Low health',1,true))
combo.Stop();assert(m.Settings.AutoServerHop and m.Settings.ResumeAfterHop and m.GetTargetFilter()==nil)
hum.Health=12000;targets[1].Humanoid.Health=12000
combo.Start();step(5)
local nativeStop=b.Stop;b.Stop=function(...)nativeStop(...);error('Injected cleanup failure')end
combo.Stop();b.Stop=nativeStop
assert(not m.State.Running and m.GetTargetFilter()==nil and m.Settings.AutoServerHop and combo.Status:find('Cleanup warning',1,true),'A cleanup error must not skip the remaining restoration')
combo.Start();local previousCharacter=me.Character;me.Character=nil;step(5)
assert(combo.Active and combo.Phase=='Respawn'and not b.Active and not m.State.Running,'Character loss must pause all stages without disabling the selected mode')
me.Character=previousCharacter;step(20);assert(combo.Active and combo.Phase=='Hunt'and m.State.Running and m.Settings.AutoBuso and m.Settings.AutoInstinct,'A live character must resume with Haki and Ken enabled')
local busoBefore,kenBefore=hakiRequests,kenRequests;hum.Health=0;step(5);assert(combo.Active and combo.Phase=='Respawn')
for _,tool in ipairs(char:GetChildren())do if tool:IsA('Tool')then tool.Parent=bag end end
char=obj('Model','RespawnedLocal',rt.Services.Workspace);hum=obj('Humanoid','Humanoid',char);hum.Health=12000;hum.MaxHealth=12000
root=obj('Part','HumanoidRootPart',char);root.CFrame=e.CFrame.new(0,40,0)
hum.GetState=function()return e.Enum.HumanoidStateType.Running end;hum.GetStateEnabled=function()return true end;hum.SetStateEnabled=function()end;hum.ChangeState=function()end
hum.EquipTool=function(_,tool)for _,item in ipairs(char:GetChildren())do if item:IsA('Tool')then item.Parent=bag end end;tool.Parent=char end
me.Character=char;e.task.spawn(function()me.CharacterAdded:Fire(char)end);step(25)
assert(combo.Active and combo.Phase=='Hunt'and m.State.Running and hakiRequests>busoBefore and kenRequests>kenBefore,'A genuinely new character must resume and request Haki and Ken: '..tostring(combo.Active)..' / '..combo.Phase..' / '..combo.Status..' / '..tostring(m.State.Running)..' / '..hakiRequests..':'..busoBefore..' / '..kenRequests..':'..kenBefore)
combo.Stop();assert(not rt.Services.HttpService:JSONDecode(rt.Files[resumePath]).Enabled,'Off must clear portable resume intent');assert(replayQueue()==0,'An old queued callback must not re-enable a stopped bounty')
targets[1].Root.CFrame=e.CFrame.new(500,40,0);targets[2].Root.CFrame=e.CFrame.new(510,40,0);targets[2].Humanoid.Health=12000
gammaRoot.CFrame=e.CFrame.new(520,40,0);gamma:SetAttribute('PvpDisabled',false)
local nativeStart=b.Start;b.Start=function()nativeStart();b.Stop('Injected pickup failure')end
local attempts={}
b.Start=function()local name=b.Target;attempts[name]=(attempts[name]or 0)+1;nativeStart();b.Stop('Injected pickup failure')end
combo.Start();waitFor(function()return combo.Phase=='Empty'end,'Expected bounded retry and skip after failed pickups');b.Start=nativeStart
assert(combo.Active and not m.State.Running and not b.Active and m.GetTargetFilter()~=nil)
assert(attempts.Alpha==2 and attempts.Beta==2 and attempts.Gamma==2,'Each failed pickup must have exactly two attempts')
step(40);assert(combo.Active and combo.Phase=='Empty','Failed pickups must not turn the bounty off');combo.Stop()
-- Integrated Kit starts without a dealer requirement and hops once after exhaustion.
for _,who in ipairs({targets[1].Player,targets[2].Player,gamma})do who:SetAttribute('PvpDisabled',true)end
combo.ServerHop=true;combo.SetBoatEnabled(false);combo.PreferredBoat='Dinghy'
local nativeHop=m.Hop;local hops=0;m.Hop=function()hops+=1;m.State.HopQueued=true;assert(m.State.Running and m.Settings.ResumeAfterHop and m.Settings.AutoServerHop)end
local requestsAtEmpty=#requested;combo.Start();assert(combo.Phase=='Empty'and combo.Active)
step(190);assert(hops==0 and #requested==requestsAtEmpty,'No target must not buy boats or hop early')
step(20);assert(combo.Phase=='Hop'and hops==1 and #requested==requestsAtEmpty)
step(20);assert(hops==1,'An in-progress hop must not be requested repeatedly')
combo.SetServerHop(false);assert(combo.Active and not m.State.HopQueued and combo.Phase=='Recovery','Turning server hop Off must cancel a queued hop without disabling bounty');step(10);assert(combo.Phase=='Empty'and combo.Active and hops==1)
combo.Stop();m.Hop=nativeHop
m.Destroy();e.Scope:Destroy()
print('PASS real Kit + boat outside-first combat, geometry gate, Miracle-first/Dinghy fallback, single capture, 700-stud exit, protection wait, sequential pickup, PvP recheck and scoped cleanup')
