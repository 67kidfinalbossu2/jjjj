local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local source=fs.readFile('modules/pvp/boat_workflow.lua');local scopeSource=fs.readFile('Scope.lua')
local function scenario(place,delayed)
 local rt=Runtime.new();local e=rt.Env;local S=rt.Services;local player=S.Players.LocalPlayer;e.game.PlaceId=place
 local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
 local char=obj('Model','Character',S.Workspace);player.Character=char
 local hum=obj('Humanoid','Humanoid',char);hum.Health=100
 local seatedEnabled=true;local unrelated=obj('Seat','Cafe chair',S.Workspace)
 hum.GetStateEnabled=function(_,state)assert(state==e.Enum.HumanoidStateType.Seated);return seatedEnabled end
 hum.SetStateEnabled=function(_,state,value)assert(state==e.Enum.HumanoidStateType.Seated);seatedEnabled=value end
 hum.ChangeState=function(_,state)assert(state==e.Enum.HumanoidStateType.Jumping);hum.SeatPart=nil end
 hum.SeatPart=unrelated;hum.Sit=true
 local root=obj('Part','HumanoidRootPart',char);root.CFrame=e.CFrame.new(-16000,30,100);root.CanCollide=true
 local npcs=obj('Folder','NPCs',S.Workspace);local remotes=obj('Folder','Remotes',S.ReplicatedStorage);local comm=obj('RemoteFunction','CommF_',remotes)
 local buys,streams,tweens=0,0,0;local destination,streamPoint
 comm.InvokeServer=function()buys+=1;return true end
 local nativeTween=S.TweenService.Create
 S.TweenService.Create=function(service,object,info,properties)
  if object==root then tweens+=1;assert(info[1]>0,'Dock travel must use a timed tween');destination=properties.CFrame.Position end
  return nativeTween(service,object,info,properties)
 end
 player.RequestStreamAroundAsync=function(_,position,timeout)
  streams+=1;streamPoint=position;assert(timeout==3)
  if delayed then e.task.wait(3)end
  local dealer=obj('Model','Boat Dealer',npcs);local r=obj('Part','HumanoidRootPart',dealer);r.CFrame=e.CFrame.new(position+e.Vector3.new(40,0,0))
 end
 local scope=rt:Run(scopeSource).new();local env=table.clone(e);env.Scope=scope
 local api=luau.load(source,{environment=env})()
 local function step(n)for _=1,n do e.advance(.1);S.RunService.Heartbeat:Fire(.1);S.RunService.Stepped:Fire()end end
 assert(api.CanStart(),'An unloaded dealer must not require the user to walk to a dock')
 api.Start();assert(not seatedEnabled,'Dealer travel must temporarily block cafe seating');step(4);assert(tweens>0 and streams==1 and not root.CanCollide)
 assert(hum.SeatPart==nil and hum.Sit==false,'Travel must leave a cafe chair before moving to the dealer')
 if delayed then
  api.Stop();local stopped=root.CFrame;step(40)
  assert(buys==0 and root.CFrame==stopped and not api.Active,'Late streaming results must not revive a stopped route')
 else
  step(5);assert(buys==1 and tweens>=2,'Once the dealer loads its actual position must get a final approach tween before purchase')
  assert((destination-e.Vector3.new(streamPoint.X+40,math.max(12,streamPoint.Y),streamPoint.Z+5)).Magnitude<1,'The final destination must use the loaded dealer, not the scouting point')
  api.Stop()
 end
 assert(root.CanCollide and not root:FindFirstChild('WinterBoatDealerHold')and seatedEnabled,'Stop must restore collisions, travel hold and the original seating state')
 scope:Destroy();return rt
end
for _,place in ipairs({2753915549,85211729168715,4442272183,79091703265657,7449423635,100117331123089})do scenario(place,false)end
scenario(7449423635,true)
print('PASS unloaded-dealer dock tween, bounded streaming, live NPC approach/purchase and cancellation of late streaming results')
