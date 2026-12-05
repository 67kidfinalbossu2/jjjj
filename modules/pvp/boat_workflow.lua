-- Dealer -> purchase -> driver -> populated zone -> passenger handshake -> zone exit.
-- Source reference: Darling's message.txt. No automatic bounty activation.
local player=game:GetService('Players').LocalPlayer;local players=game:GetService('Players')
local rs=game:GetService('ReplicatedStorage');local run=game:GetService('RunService')
local api={Active=false,Status='Ready',BoatType='Dinghy',Mode='Most populated safe zone',Speed=250,Completed=0}
local link,tween,operation,purchasePending;local generation=0
local function status(text)if api.Status==text then return end;api.Status=text;if api.OnStatus then api.OnStatus(text)end end
local function body(who)
 local c=who and who.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local r=c and c:FindFirstChild('HumanoidRootPart')
 if h and h.Health>0 and r then return c,h,r end
end
local function normalized(value)return tostring(value):lower():gsub('[^%w]','')end
local function boatName(name)
 if name=='Dinghy'or name=='Miracle'then return name end
 local team=player.Team and player.Team.Name=='Marines'and'Marine'or'Pirate'
 return team..name:gsub('%s','')
end
local function folder()return workspace:FindFirstChild('Boats')or workspace:FindFirstChild('Ships')end
local function driver(boat)return boat and boat:FindFirstChildWhichIsA('VehicleSeat',true)end
local function owner(boat)
 local value=boat:GetAttribute('Owner');local object=boat:FindFirstChild('Owner')
 if object and object:IsA('ValueBase')then value=object.Value end
 return value
end
local function belongs(value)return value==player or value==player.Name or value==player.UserId or tostring(value)==tostring(player.UserId)end
local function ownedBoat()
 local _,h=body(player);local boats=folder()
 for _,boat in ipairs(boats and boats:GetChildren()or{})do
  if boat:IsA('Model')and driver(boat)and(belongs(owner(boat))or(h and h.SeatPart and h.SeatPart:IsDescendantOf(boat)))then return boat end
 end
end
local function dealer()
 local _,_,root=body(player);if not root then return end
 local npcs=workspace:FindFirstChild('NPCs');local best,bestRoot,distance
 local luxury=api.BoatType=='Miracle'or api.BoatType=='Guardian'or api.BoatType=='Lantern'
 for _,npc in ipairs(npcs and npcs:GetChildren()or{})do
  local name=normalized(npc.Name);local r=npc:FindFirstChild('HumanoidRootPart')or npc.PrimaryPart or npc:FindFirstChild('Head')
  if r and name:find('boatdealer',1,true)and(luxury==(name:find('luxury',1,true)~=nil))then
   local d=(root.Position-r.Position).Magnitude;if not distance or d<distance then best,bestRoot,distance=npc,r,d end
  end
 end
 return best,bestRoot
end
local function zoneAt(position)
 local origin=workspace:FindFirstChild('_WorldOrigin');local zones=origin and origin:FindFirstChild('SafeZones')
 for _,zone in ipairs(zones and zones:GetChildren()or{})do
  if zone:IsA('BasePart')then
   local mesh=zone:FindFirstChildOfClass('SpecialMesh');local radius=(mesh and mesh.Scale.X or zone.Size.X)*.5
   if(position-zone.Position).Magnitude<=radius then return zone,radius end
  end
 end
end
local function pickTarget(op)
 local _,_,own=body(player);local groups={};local nearest,bestZone,bestRadius;local bestCount,bestDistance=0,math.huge
 for _,who in ipairs(players:GetPlayers())do
  if who~=player and not op.Tried[who]and(api.Mode~='Selected player'or who.Name==api.Target)then
   local _,_,root=body(who);local zone,radius;if root then zone,radius=zoneAt(root.Position)end
   if zone then
    local group=groups[zone]or{Count=0,Players={},Radius=radius};groups[zone]=group;group.Count+=1;group.Players[#group.Players+1]=who
   end
  end
 end
 for zone,group in pairs(groups)do
  local distance=(zone.Position-own.Position).Magnitude
  if group.Count>bestCount or(group.Count==bestCount and distance<bestDistance)then bestZone,bestRadius,bestCount,bestDistance=zone,group.Radius,group.Count,distance;nearest=group.Players[1]end
 end
 return nearest,bestZone,bestRadius
end
local function restore(op)
 for object,properties in pairs(op.Saved or{})do
  if object.Parent then for key,value in pairs(properties)do pcall(function()object[key]=value end)end end
 end
 if op.Hull and op.Hull.Parent then op.Hull.AssemblyLinearVelocity=Vector3.zero;op.Hull.AssemblyAngularVelocity=Vector3.zero end
end
function api.Stop(reason)
 generation+=1
 if link then link:Disconnect();link=nil end;if tween then tween:Cancel();tween=nil end
 local op=operation;operation=nil;api.Active=false
 if op then restore(op)end
 status(reason or'Stopped')
end
local function phase(op,name,text,timeout)op.Phase=name;op.Deadline=os.clock()+(timeout or 10);status(text)end
local function moveRoot(op,root,goal)
 if(root.Position-goal.Position).Magnitude<=8 then if tween then tween:Cancel();tween=nil end;return true end
 if not tween or tween.PlaybackState~=Enum.PlaybackState.Playing or op.Goal~=goal then
  if tween then tween:Cancel()end;op.Goal=goal
  tween=Scope.TweenService:Create(root,TweenInfo.new(math.max(.05,(goal.Position-root.Position).Magnitude/api.Speed),Enum.EasingStyle.Linear),{CFrame=goal});tween:Play()
 end
 return false
end
local function align(boat,part,cf)boat:PivotTo(cf*part.CFrame:Inverse()*boat:GetPivot())end
local function prepareBoat(op,boat)
 local seat=driver(boat);assert(seat,'The boat has no driver seat.')
 op.Boat,op.Driver,op.Hull=boat,seat,boat.PrimaryPart or seat.AssemblyRootPart or seat
 phase(op,'Board','Boarding '..boat.Name,8)
end
local function save(op,object,key,value)
 op.Saved[object]=op.Saved[object]or{}
 if op.Saved[object][key]==nil then op.Saved[object][key]=object[key]end
 object[key]=value
end
local function depart(op)
 local passenger=op.Captured[#op.Captured];assert(passenger,'No passenger was confirmed.')
 op.Target,op.Passenger=passenger.Player,passenger.Seat
 local _,_,root=body(passenger.Player);local position=root and root.Position or passenger.Seat.Position
 local away=position-op.Zone.Position;away=Vector3.new(away.X,0,away.Z);if away.Magnitude<1 then away=Vector3.new(1,0,0)end
 op.Exit=op.Zone.Position+away.Unit*(op.Radius+80);op.Exit=Vector3.new(op.Exit.X,math.max(20,position.Y,op.Zone.Position.Y),op.Exit.Z)
 phase(op,'Exit','Transporting confirmed passengers outside the zone',30)
end
local function attach(op,who,zone,radius)
 local seat
 for _,object in ipairs(op.Boat:GetDescendants())do
  if object:IsA('Seat')and not object:IsA('VehicleSeat')and not object.Disabled and not object.Occupant and not op.Reserved[object]then seat=object;break end
 end
 assert(seat,'Choose a boat with a free passenger seat.')
 op.Target,op.Zone,op.Radius,op.Passenger=who,zone,radius,seat;op.Tried[who]=true;op.ConfirmedAt=nil
 save(op,seat,'CanTouch',true);save(op,seat,'CanCollide',true);save(op,seat,'CollisionGroup','Default')
 for _,object in ipairs(op.Boat:GetDescendants())do
  if object:IsA('BodyPosition')then save(op,object,'MaxForce',Vector3.zero)
  elseif object:IsA('BodyVelocity')then save(op,object,'MaxForce',Vector3.zero)
  elseif object:IsA('BodyGyro')then save(op,object,'MaxTorque',Vector3.zero)
  elseif object:IsA('LinearVelocity')then save(op,object,'MaxForce',0)
  elseif object:IsA('AlignPosition')then save(op,object,'Enabled',false)
  elseif object:IsA('AlignOrientation')then save(op,object,'Enabled',false)
  elseif object:IsA('BasePart')and object~=seat and object~=op.Driver then save(op,object,'CanCollide',false)end
 end
 phase(op,'Approach','Travelling to '..who.Name,150)
end
local function step(op,dt)
 local _,hum,root=body(player);assert(root and hum,'Your character is unavailable.')
 assert(os.clock()<=op.Deadline,'Timed out: '..api.Status)
 if op.Phase=='Dealer'then
  assert(op.Dealer.Parent,'The dealer is no longer loaded.')
  if moveRoot(op,root,op.Dealer.CFrame*CFrame.new(0,0,5))then
   local remotes=rs:FindFirstChild('Remotes');local comm=remotes and remotes:FindFirstChild('CommF_');assert(comm,'Boat purchase remote unavailable.')
   phase(op,'Purchase','Requesting '..op.RequestedType,15);purchasePending=true
   Scope.Task.spawn(function()
    local ok,result=pcall(comm.InvokeServer,comm,'BuyBoat',op.RequestedType);purchasePending=nil
    if operation==op then op.PurchaseDone=true;op.PurchaseOK=ok;op.PurchaseResult=result end
   end)
  end
 elseif op.Phase=='Purchase'then
  if not op.PurchaseDone then return end
  assert(op.PurchaseOK,'Boat request failed: '..tostring(op.PurchaseResult))
  local boat=ownedBoat()
  if not boat then local boats=folder();for _,model in ipairs(boats and boats:GetChildren()or{})do
   local seat=driver(model);local who=owner(model)
   if not op.Before[model]and seat and not seat.Occupant and normalized(model.Name)==normalized(op.RequestedType)and(not who or belongs(who))and(seat.Position-root.Position).Magnitude<400 then boat=model;break end
  end end
  if boat then prepareBoat(op,boat)end
  if not boat and type(op.PurchaseResult)=='string'then status('Waiting for '..op.RequestedType..': '..op.PurchaseResult)end
 elseif op.Phase=='Board'then
  assert(op.Boat.Parent and op.Driver.Parent,'Boat disappeared.')
  assert(not op.Driver.Occupant or op.Driver.Occupant==hum,'The boat driver seat is occupied.')
  if hum.SeatPart==op.Driver and op.Driver.Occupant==hum then phase(op,'Choose','Finding a populated safe zone',5);return end
  if moveRoot(op,root,op.Driver.CFrame*CFrame.new(0,2,0))then op.Driver:Sit(hum)end
 elseif op.Phase=='Choose'then
  restore(op);op.Saved={}
  local who,zone,radius=pickTarget(op)
  if not who then api.Stop('Finished: '..api.Completed..' confirmed zone exits; no remaining eligible player in a detected safe zone');return end
  attach(op,who,zone,radius)
 else
  assert(op.Boat.Parent and hum.SeatPart==op.Driver and op.Driver.Occupant==hum,'Driver seat was lost; stopping.')
  local _,targetHum,targetRoot=body(op.Target)
  if not targetRoot then
   if #op.Captured>0 and op.Phase~='Exit'then depart(op)else phase(op,'Choose','Target unavailable; choosing another',5)end
   return
  end
  local seat=op.Passenger;assert(seat.Parent,'Passenger seat disappeared.')
  if op.Phase=='Approach'then
   local desired=targetRoot.CFrame*CFrame.new(0,-.6,0);local delta=desired.Position-seat.Position
   local position=delta.Magnitude<20 and desired.Position or seat.Position+delta.Unit*math.min(delta.Magnitude,api.Speed*dt)
   align(op.Boat,seat,CFrame.new(position)*desired.Rotation)
   if delta.Magnitude<20 then phase(op,'Capture','Waiting for passenger-seat confirmation: '..op.Target.Name,5)end
  elseif op.Phase=='Capture'then
   align(op.Boat,seat,targetRoot.CFrame*CFrame.new(0,-.6,0))
   local weld=seat:FindFirstChild('SeatWeld')
   local attached=seat.Occupant==targetHum or(targetHum.SeatPart==seat and weld and(weld.Part1==targetRoot or(weld.Part1 and weld.Part1:IsDescendantOf(op.Target.Character))))
   if attached then
    op.ConfirmedAt=op.ConfirmedAt or os.clock()
    if os.clock()-op.ConfirmedAt>=.2 then
     op.Reserved[seat]=true;op.Captured[#op.Captured+1]={Player=op.Target,Seat=seat,Humanoid=targetHum}
     local free=false
     for _,s in ipairs(op.Boat:GetDescendants())do if s:IsA('Seat')and not s:IsA('VehicleSeat')and not s.Disabled and not s.Occupant and not op.Reserved[s]then free=true;break end end
     if free then for _,who in ipairs(players:GetPlayers())do
      if who~=player and not op.Tried[who]and(api.Mode~='Selected player'or who.Name==api.Target)then
       local _,_,r=body(who);if r and zoneAt(r.Position)==op.Zone then attach(op,who,op.Zone,op.Radius);return end
      end
     end end
     depart(op)
    end
   else
    op.ConfirmedAt=nil
    if firetouchinterest and os.clock()>=(op.NextTouch or 0)then op.NextTouch=os.clock()+.3;pcall(firetouchinterest,seat,targetRoot,0);pcall(firetouchinterest,seat,targetRoot,1)end
    if op.Deadline-os.clock()<.2 then
     if #op.Captured>0 then depart(op)else phase(op,'Choose','Passenger was not confirmed; choosing another',5)end
    end
   end
  elseif op.Phase=='Exit'then
   local attached=0;for _,passenger in ipairs(op.Captured)do if passenger.Seat.Occupant==passenger.Humanoid or passenger.Humanoid.SeatPart==passenger.Seat then attached+=1 end end
   assert(attached>0,'Passengers detached before the zone exit.')
   local delta=op.Exit-seat.Position
   if delta.Magnitude>3 then align(op.Boat,seat,CFrame.new(seat.Position+delta.Unit*math.min(delta.Magnitude,api.Speed*dt))*seat.CFrame.Rotation)
   else
    local exited=0;for _,passenger in ipairs(op.Captured)do local _,_,r=body(passenger.Player);if r and not zoneAt(r.Position)then exited+=1 end end
    if exited>0 then api.Completed=exited;api.Stop('Confirmed '..exited..' passenger zone exits. Bounty remains manual.');return end
    status('Boat reached the exit; waiting for replicated target movement')
   end
  end
  op.Hull.AssemblyLinearVelocity=Vector3.zero;op.Hull.AssemblyAngularVelocity=Vector3.zero
 end
end
function api.CanStart()
 local _,hum,root=body(player);if not root or not hum then return false,'Wait for your character.'end
 if purchasePending then return false,'A boat purchase is still pending.'end
 if not pickTarget({Tried={}})then return false,'No eligible player is inside a loaded safe zone.'end
 if not ownedBoat()and not dealer()then return false,'No compatible boat dealer is loaded nearby. Move toward a dock first.'end
 return true
end
function api.Start()
 assert(not api.Active,'A boat workflow is already active.');local ok,why=api.CanStart();assert(ok,why)
 generation+=1;local op={Generation=generation,RequestedType=boatName(api.BoatType),Before={},Tried={},Saved={},Captured={},Reserved={}};operation=op;api.Active=true;api.Completed=0
 for _,boat in ipairs(folder()and folder():GetChildren()or{})do op.Before[boat]=true end
 local boat=ownedBoat()
 if boat then prepareBoat(op,boat)else local _,r=dealer();op.Dealer=r;phase(op,'Dealer','Travelling to the nearest compatible boat dealer',150)end
 local elapsed=0;link=Scope:Connect(run.Heartbeat,function(dt)
  elapsed+=dt;if elapsed<.05 then return end;local delta=math.min(elapsed,.1);elapsed=0
  local success,reason=pcall(step,op,delta);if not success then api.Stop(tostring(reason))end
 end)
end
api.Destroy=function()api.Stop('Closed')end;Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
