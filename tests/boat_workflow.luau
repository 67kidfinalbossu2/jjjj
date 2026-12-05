local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local S=rt.Services;local me=S.Players.LocalPlayer
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local function character(player,x)
 local c=obj('Model',player.Name,S.Workspace);player.Character=c
 local h=obj('Humanoid','Humanoid',c);h.Health=100;local r=obj('Part','HumanoidRootPart',c);r.CFrame=e.CFrame.new(x,20,0);r.CanCollide=true;return c,h,r
end
local _,hum,root=character(me,0);local npcs=obj('Folder','NPCs',S.Workspace)
local vendor=obj('Model','Boat Dealer',npcs);local vendorRoot=obj('Part','HumanoidRootPart',vendor);vendorRoot.CFrame=e.CFrame.new(5,20,0)
local boats=obj('Folder','Boats',S.Workspace);local origin=obj('Folder','_WorldOrigin',S.Workspace);local zones=obj('Folder','SafeZones',origin)
local crowded=obj('Part','Crowded',zones);crowded.CFrame=e.CFrame.new(500,20,0);crowded.Size=e.Vector3.new(100,100,100)
local empty=obj('Part','Less populated',zones);empty.CFrame=e.CFrame.new(100,20,0);empty.Size=e.Vector3.new(60,60,60)
local target=obj('Player','Alpha',S.Players);local _,targetHum,targetRoot=character(target,500)
local beta=obj('Player','Beta',S.Players);local _,betaHum,betaRoot=character(beta,510)
local near=obj('Player','Nearby',S.Players);character(near,100)
near:SetAttribute('PvpDisabled',true);beta:SetAttribute('PvpDisabled',true)
S.Players.GetPlayers=function()return {me,near,target,beta}end
local ship,hull,driver,passenger,buoyancy;local purchases=0
local remotes=obj('Folder','Remotes',S.ReplicatedStorage);local comm=obj('RemoteFunction','CommF_',remotes)
comm.InvokeServer=function(_,command,kind)
 assert(command=='BuyBoat'and kind=='Dinghy');purchases+=1
 ship=obj('Model','Dinghy',boats);ship:SetAttribute('Owner',me.UserId)
 hull=obj('Part','Hull',ship);hull.CFrame=e.CFrame.new(10,20,0);hull.CanCollide=true;hull.AssemblyLinearVelocity=e.Vector3.zero;hull.AssemblyAngularVelocity=e.Vector3.zero;ship.PrimaryPart=hull
 driver=obj('VehicleSeat','Driver',ship);driver.CFrame=hull.CFrame;driver.CanCollide=true;driver.CanTouch=true
 passenger=obj('Seat','Passenger',ship);passenger.CFrame=hull.CFrame*e.CFrame.new(0,0,-6);passenger.CanCollide=true;passenger.CanTouch=true;passenger.CollisionGroup='Boats'
 buoyancy=obj('BodyPosition','Buoyancy',hull);buoyancy.MaxForce=e.Vector3.new(0,100000,0)
 driver.Sit=function(_,h)driver.Occupant=h;h.SeatPart=driver;h.Sit=true end
 ship.PivotTo=function(_,cf)
  local delta=cf*hull.CFrame:Inverse()
  for _,part in ipairs(ship:GetDescendants())do if part:IsA('BasePart')then part.CFrame=delta*part.CFrame end end
  if hum.SeatPart==driver then root.CFrame=driver.CFrame end
  for _,who in ipairs(S.Players:GetPlayers())do
   local c=who.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local r=c and c:FindFirstChild('HumanoidRootPart')
   if h and r and h.SeatPart and h.SeatPart:IsDescendantOf(ship)then r.CFrame=h.SeatPart.CFrame end
  end
 end
 return true
end
local scope=rt:Run(fs.readFile('Scope.lua')).new();local env=table.clone(e);env.Scope=scope
local api=luau.load(fs.readFile('modules/pvp/boat_workflow.lua'),{environment=env})()
local function step(n)for _=1,n do e.advance(.1);S.RunService.Heartbeat:Fire(.1)end end
assert(api.CanStart());api.Start();step(6);assert(purchases==1 and hum.SeatPart==driver)
assert(not hull.CanCollide and not driver.CanCollide and not passenger.CanCollide and not root.CanCollide,'Travel must include the driver, passenger seat and driver character in noclip')
local detail=obj('MeshPart','LateHull',ship);detail.CFrame=hull.CFrame;detail.CanCollide=false;ship.DescendantAdded:Fire(detail)
hull.CanCollide=true;detail.CanCollide=true;S.RunService.Stepped:Fire();assert(not hull.CanCollide and not detail.CanCollide,'Noclip must survive native collision resets and new boat parts')
step(30);assert(api.Active and api.Status:find('Alpha',1,true),'The populated zone must win over the nearer sparse zone: '..api.Status)
assert(not passenger.CanCollide and passenger.CanTouch and not driver.CanCollide,'Pickup must retain native touch while the active passenger seat passes walls')
passenger.CanCollide=true;S.RunService.Stepped:Fire()
assert(not passenger.CanCollide and passenger.CanTouch,'Native resets must not turn the pickup seat into a wall blocker')
assert(api.Completed==0 and targetRoot.Position==e.Vector3.new(500,20,0),'No zone exit may be claimed without a passenger handshake')
targetHum.SeatPart=passenger;passenger.Occupant=targetHum
step(140);assert(not api.Active and api.Completed==1,api.Status..' target='..tostring(targetRoot.Position)..' seat='..tostring(passenger.Position))
assert((targetRoot.Position-crowded.Position).Magnitude>=747 and buoyancy.MaxForce==e.Vector3.new(0,100000,0)and hull.CanCollide)
assert(purchases==1 and passenger.CollisionGroup=='Boats')
assert(root.CanCollide and targetRoot.CanCollide and driver.CanCollide and driver.CanTouch and not detail.CanCollide,'Stop must restore each original collision value, including originally noncollidable hull details')
api.Start();api.Stop();local before=hull.CFrame;step(3);assert(hull.CFrame==before and not api.Active)
targetHum.SeatPart=nil;targetHum.Sit=true;passenger.Occupant=nil;targetRoot.CFrame=e.CFrame.new(500,20,0)
api.Start();step(200)
assert(api.Completed==0 and targetRoot.Position==e.Vector3.new(500,20,0),'Sit alone is not a boat attachment; failed captures must never report success or move the target')
api.Stop();targetHum.Sit=false;beta:SetAttribute('PvpDisabled',false)
ship.Name='Beast Hunter';api.BoatType='Beast Hunter'
local second=obj('VehicleSeat','Passenger2',ship);second.Disabled=true;second.CFrame=passenger.CFrame*e.CFrame.new(120,0,0);second.CanCollide=true;second.CanTouch=true;second.CollisionGroup='Boats'
api.Start();step(35);targetHum.SeatPart=passenger;passenger.Occupant=targetHum
step(20);assert(api.Status:find('Beta',1,true),api.Status)
betaHum.SeatPart=second;second.Occupant=betaHum
step(6);assert(api.Active,api.Status)
assert(hull:FindFirstChild('WinterBoatWaterHold'),'Loaded travel must hold the boat against gravity')
ship:PivotTo(ship:GetPivot()*e.CFrame.new(0,-100,0));S.RunService.Stepped:Fire()
assert(driver.Position.Y>=4 and passenger.Position.Y>=4 and second.Position.Y>=4 and root.Position.Y>=4,'A downward physics correction must raise the whole seated group above the water floor')
local pausedAt=hull.CFrame;second.Occupant=nil
step(2);assert(api.Active and hull.CFrame==pausedAt and api.Status=='Waiting for passenger-seat replication','Transient seat loss must pause the whole boat without dropping the group')
second.Occupant=betaHum
step(180);assert(not api.Active and api.Completed==2,api.Status)
assert((targetRoot.Position-crowded.Position).Magnitude>=747 and(betaRoot.Position-crowded.Position).Magnitude>=747,'Every confirmed passenger must clear the zone by 700 studs, including widely separated seats')
assert(second.Disabled==true,'The extra VehicleSeat must restore its original disabled state after the Beast Hunter group run')
assert(not hull:FindFirstChild('WinterBoatWaterHold'),'Stop must release the temporary water hold')
-- A failed second pickup must not abandon later eligible players in the same zone.
local gamma=obj('Player','Gamma',S.Players);local _,gammaHum,gammaRoot=character(gamma,520)
S.Players.GetPlayers=function()return{me,near,target,beta,gamma}end
targetHum.SeatPart=nil;passenger.Occupant=nil;targetRoot.CFrame=e.CFrame.new(500,20,0)
betaHum.SeatPart=nil;second.Occupant=nil;betaRoot.CFrame=e.CFrame.new(510,20,0)
local function waitFor(text)
 for _=1,250 do if api.Status:find(text,1,true)then return end;step(1)end
 error('Did not reach '..text..': '..api.Status)
end
api.Start();waitFor('confirmation: Alpha');targetHum.SeatPart=passenger;passenger.Occupant=targetHum
waitFor('confirmation: Beta');waitFor('confirmation: Gamma')
gammaHum.SeatPart=second;second.Occupant=gammaHum
step(200);assert(not api.Active and api.Completed==2,api.Status)
assert(betaRoot.Position==e.Vector3.new(510,20,0),'A failed attachment must not move that player')
assert((gammaRoot.Position-crowded.Position).Magnitude>=747,'Later confirmed passengers must still complete the 700-stud route')
api.Stop();ship.Parent=nil;hum.SeatPart=nil;root.CFrame=vendorRoot.CFrame
targetHum.SeatPart=nil;targetRoot.CFrame=e.CFrame.new(500,20,0)
comm.InvokeServer=function()purchases+=1;e.task.wait(2);return true end
api.Start();step(2);local ready,why=api.CanStart();assert(not ready and why:find('pending',1,true))
api.Stop();step(30);assert(not api.Active and purchases==2,'Cancelled delayed purchases must not resume movement or repeat the purchase')
-- Experimental selection must reuse the owned Beast Hunter rather than a nearer Dinghy.
ship.Parent=boats;ship.Name='Beast Hunter';hum.SeatPart=driver;driver.Occupant=hum
local decoy=obj('Model','Dinghy',boats);decoy:SetAttribute('Owner',me.UserId);local decoySeat=obj('VehicleSeat','Driver',decoy);decoySeat.CFrame=root.CFrame
api.BoatType='Beast Hunter';api.Mode='Most populated safe zone'
api.Start();assert(api.Status=='Boarding Beast Hunter'and purchases==2);api.Stop()
api.Mode='Selected player';api.Target=near.Name;local permitted=api.CanStart()
assert(not permitted and not api.Active,'A selected PvP-disabled player must be rejected before buying or boarding')
api.Target=target.Name;passenger.Occupant=nil;second.Occupant=nil;ship.PivotTo=function()end
api.Start();step(100)
assert(not api.Active and api.Status:find('stalled',1,true)and api.Completed==0,'Repeatedly rejected boat movement must stop instead of running indefinitely: '..api.Status)
scope:Destroy();assert(not api.Active)
print('PASS nearest dealer, exactly-once purchase, driver boarding, densest safe zone, seat handshake, observed zone exit, restore and cancellation; no bounty activation')
