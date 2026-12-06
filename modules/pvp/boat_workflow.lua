-- Dealer -> purchase -> driver -> populated zone -> passenger handshake -> zone exit.
-- Source reference: Darling's message.txt. No automatic bounty activation.
local player=game:GetService('Players').LocalPlayer;local players=game:GetService('Players')
local rs=game:GetService('ReplicatedStorage');local run=game:GetService('RunService')
local api={Active=false,Phase='Off',Status='Ready',BoatType='Dinghy',Mode='Most populated safe zone',Speed=250,Completed=0}
local link,tween,operation,purchasePending;local generation=0
local function waterFloor()
 local water=workspace:FindFirstChild('WaterBase-Plane',true)
 return(water and water:IsA('BasePart')and water.Position.Y or 0)+8
end
local function status(text)if api.Status==text then return end;api.Status=text;if api.OnStatus then api.OnStatus(text)end end
local function body(who)
 local c=who and who.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local r=c and c:FindFirstChild('HumanoidRootPart')
 if h and h.Health>0 and r then return c,h,r end
end
local function normalized(value)return tostring(value):lower():gsub('[^%w]','')end
local function boatName(name)
 if name=='Dinghy'or name=='Miracle'or name=='Beast Hunter'then return name end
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
  local selected=not(api.StrictBoatType or api.BoatType=='Beast Hunter')or normalized(boat.Name)==normalized(boatName(api.BoatType))
  if selected and boat:IsA('Model')and driver(boat)and(belongs(owner(boat))or(h and h.SeatPart and h.SeatPart:IsDescendantOf(boat)))then return boat end
 end
end
-- Coastal scouting points are used only to stream a dealer in. Purchase still
-- requires a live compatible NPC and a final tween to that NPC's actual root.
-- Exact Tiki/Sea 2 dock points: black73634/BLACK-HUB README sea-event travel code.
local seas={[2753915549]=1,[85211729168715]=1,[4442272183]=2,[79091703265657]=2,[7449423635]=3,[100117331123089]=3}
local docks={
 [1]={{'Starter dock',Vector3.new(980,17,1429)},{'Marine dock',Vector3.new(-2566,7,2045)},{'Middle Town coast',Vector3.new(-690,16,1582)},{'Pirate Village coast',Vector3.new(-1181,6,3804)}},
 [2]={{'Sea 2 dock',Vector3.new(-4513.901,16.764,-2658.821)},{'Kingdom of Rose coast',Vector3.new(-11,29,2772)},{'Green Zone coast',Vector3.new(-2449,16,-3211)},{'Hot and Cold coast',Vector3.new(-6128,16,-5040)}},
 [3]={{'Tiki dock',Vector3.new(-16927.451,9.086,433.864)},{'Port Town coast',Vector3.new(-290,17,5344)},{'Castle coast',Vector3.new(-5085,315,-3156)},{'Haunted Castle coast',Vector3.new(-9517,143,5535)}},
}
local rememberedDocks={}
local function dealer()
 local _,_,root=body(player);if not root then return end
 local npcs=workspace:FindFirstChild('NPCs');local best,bestRoot,distance
 local luxury=api.BoatType=='Miracle'or api.BoatType=='Guardian'or api.BoatType=='Lantern'
 for _,npc in ipairs(npcs and npcs:GetChildren()or{})do
  local name=normalized(npc.Name);local r=npc:FindFirstChild('HumanoidRootPart')or npc.PrimaryPart or npc:FindFirstChild('Head')
  if r and name:find('boatdealer',1,true)and(luxury==(name:find('luxury',1,true)~=nil))then
   rememberedDocks[npc]={npc.Name,r.Position,Luxury=luxury}
   local d=(root.Position-r.Position).Magnitude;if not distance or d<distance then best,bestRoot,distance=npc,r,d end
  end
 end
 return best,bestRoot
end
local function nextDock(op,root)
 local points={};for _,point in ipairs(docks[seas[game.PlaceId]]or{})do points[#points+1]=point end
 local luxury=api.BoatType=='Miracle'
 for _,point in pairs(rememberedDocks)do if point.Luxury==luxury then points[#points+1]=point end end
 local chosen,distance
 for _,point in ipairs(points)do
  local key=tostring(point[2]);local d=(point[2]-root.Position).Magnitude
  if not op.DocksVisited[key]and(not distance or d<distance)then chosen,distance=point,d end
 end
 return chosen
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
local function pvpEnabled(who)
 for _,object in pairs({who,who and who.Character})do if object then
  for _,name in ipairs({'PvpDisabled','PvPDisabled'})do
   local marker=object:FindFirstChild(name)
   if object:GetAttribute(name)==true or(marker and marker:IsA('BoolValue')and marker.Value==true)then return false end
  end
  for _,name in ipairs({'PvpEnabled','PvPEnabled'})do if object:GetAttribute(name)==false then return false end end
 end end
 return true
end
local function eligible(who)
 if not pvpEnabled(who)then return false end
 if api.TargetFilter then local ok,value=pcall(api.TargetFilter,who);return ok and value==true end
 return true
end
api.IsPvPEnabled=pvpEnabled;api.ZoneAt=zoneAt
local function pickTarget(op)
 local _,_,own=body(player);local groups={};local nearest,bestZone,bestRadius;local bestCount,bestDistance=0,math.huge
 for _,who in ipairs(players:GetPlayers())do
  if who~=player and eligible(who)and not op.Tried[who]and(api.Mode~='Selected player'or who.Name==api.Target)then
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
 return nearest,bestZone,bestRadius,bestCount
end
local function restore(op,final)
 if op.MoverLink then op.MoverLink:Disconnect();op.MoverLink=nil end
 if final and op.SeatingOriginal~=nil and op.Humanoid then pcall(op.Humanoid.SetStateEnabled,op.Humanoid,Enum.HumanoidStateType.Seated,op.SeatingOriginal);op.SeatingOriginal=nil end
 for _,connection in ipairs(op.NoclipLinks or{})do connection:Disconnect()end
 op.NoclipLinks,op.NoclipParts=nil,nil
 if op.TravelHold then op.TravelHold:Destroy();op.TravelHold=nil end
 if op.BoatHold then op.BoatHold:Destroy();op.BoatHold=nil end
 if op.BoatGyro then op.BoatGyro:Destroy();op.BoatGyro=nil end
 for object,properties in pairs(op.Saved or{})do
  if object.Parent then for key,value in pairs(properties)do pcall(function()object[key]=value end)end end
 end
 if op.Hull and op.Hull.Parent then op.Hull.AssemblyLinearVelocity=Vector3.zero;op.Hull.AssemblyAngularVelocity=Vector3.zero end
end
function api.Stop(reason)
 generation+=1
 if link then link:Disconnect();link=nil end;if tween then tween:Cancel();tween=nil end
 local op=operation;operation=nil;api.Active=false
 if op then api.LastPhase=op.Phase end
 api.Phase='Off'
 if op then restore(op,true)end
 status(reason or'Stopped')
end
local applyNoclip
local function phase(op,name,text,timeout)
 op.Phase=name;op.Deadline=os.clock()+(timeout or 10)
 api.Phase=name
 op.ProgressPosition=nil;op.ProgressAt=nil
 if op.Humanoid and op.SeatingOriginal~=nil then
  local travelling=name=='LeaveBoat'or name=='ScoutDock'or name=='Dealer'or name=='Purchase'
  pcall(op.Humanoid.SetStateEnabled,op.Humanoid,Enum.HumanoidStateType.Seated,not travelling)
 end
 if applyNoclip and op.NoclipParts then applyNoclip(op)end
 status(text)
end
local function moveRoot(op,root,goal)
 goal=CFrame.new(goal.Position.X,math.max(op.WaterFloor+4,goal.Position.Y),goal.Position.Z)*goal.Rotation
 if(root.Position-goal.Position).Magnitude<=8 then if tween then tween:Cancel();tween=nil end;return true end
 if not tween or tween.PlaybackState~=Enum.PlaybackState.Playing or op.Goal~=goal then
  if tween then tween:Cancel()end;op.Goal=goal
  tween=Scope.TweenService:Create(root,TweenInfo.new(math.max(.05,(goal.Position-root.Position).Magnitude/api.Speed),Enum.EasingStyle.Linear),{CFrame=goal});tween:Play()
 end
 return false
end
local function align(op,part,cf)
 local pivot=op.Boat:GetPivot();local offset=pivot:ToObjectSpace(part.CFrame).Position
 local position=cf.Position-op.TravelRotation:VectorToWorldSpace(offset)
 local goal=CFrame.new(position)*op.TravelRotation
 local function height(seat)return goal:PointToWorldSpace(pivot:ToObjectSpace(seat.CFrame).Position).Y end
 local lowest=math.min(height(op.Driver),height(part))
 if op.Passenger then lowest=math.min(lowest,height(op.Passenger))end
 for _,passenger in ipairs(op.Captured)do lowest=math.min(lowest,height(passenger.Seat))end
 if lowest<op.WaterFloor then goal=CFrame.new(position+Vector3.new(0,op.WaterFloor+.25-lowest,0))*op.TravelRotation end
 op.Boat:PivotTo(goal)
 if op.BoatHold then op.BoatHold.Position=op.Hull.Position end
 if op.BoatGyro then op.BoatGyro.CFrame=op.Hull.CFrame.Rotation end
end
local function progress(op,position,remaining)
 if remaining<=8 or not op.ProgressPosition or(position-op.ProgressPosition).Magnitude>=2 then
  op.ProgressPosition=position;op.ProgressAt=os.clock();return
 end
 assert(os.clock()-op.ProgressAt<5,'Boat movement stalled; check collisions and boat ownership before retrying.')
end
local protectBoat
local function prepareBoat(op,boat)
 local seat=driver(boat);assert(seat,'The boat has no driver seat.')
 op.Boat,op.Driver,op.Hull=boat,seat,boat.PrimaryPart or seat.AssemblyRootPart or seat
 local pivot=boat:GetPivot();local look=seat.CFrame.LookVector;local flat=Vector3.new(look.X,0,look.Z)
 op.TravelRotation=CFrame.lookAt(Vector3.zero,flat.Magnitude>.001 and flat.Unit or Vector3.new(0,0,-1)).Rotation*pivot:ToObjectSpace(seat.CFrame).Rotation:Inverse()
 op.WaterFloor=waterFloor()
 protectBoat(op);align(op,seat,seat.CFrame)
 phase(op,'Board','Boarding '..boat.Name,8)
end
local function save(op,object,key,value)
 op.Saved[object]=op.Saved[object]or{}
 if op.Saved[object][key]==nil then op.Saved[object][key]=object[key]end
 object[key]=value
end
applyNoclip=function(op)
 for object,values in pairs(op.NativeMovers or{})do if object.Parent then for key,value in pairs(values)do if object[key]~=value then save(op,object,key,value)end end end end
 for part in pairs(op.NoclipParts or{})do
  if not part.Parent then op.NoclipParts[part]=nil;continue end
  -- Touch stays enabled for native seating; even the active seat must pass walls.
  local capture=op.Phase=='Capture'and part==op.Passenger and not op.Reserved[part]
  if part.CanCollide then save(op,part,'CanCollide',false)end
  if part:IsA('Seat')or part:IsA('VehicleSeat')then
   local touch=capture or part==op.Driver or op.Reserved[part]==true
   if part.CanTouch~=touch then save(op,part,'CanTouch',touch)end
  end
 end
end
local function trackNoclip(op,model)
 if not model then return end
 if not op.NoclipParts then
  op.NoclipParts={};op.NoclipLinks={};op.NoclipModels={}
  op.NoclipLinks[#op.NoclipLinks+1]=Scope:Connect(run.PreSimulation or run.Stepped,function()
   if operation==op then
    applyNoclip(op)
    if os.clock()>=(op.NextWaterCheck or 0)then op.NextWaterCheck=os.clock()+1;op.WaterFloor=math.max(op.WaterFloor,waterFloor())end
    if op.Hull then op.Hull.AssemblyLinearVelocity=Vector3.zero;op.Hull.AssemblyAngularVelocity=Vector3.zero end
    if op.BoatHold and(op.Driver.CFrame.UpVector.Y<.98 or op.Driver.Position.Y<op.WaterFloor or(op.Passenger and op.Passenger.Position.Y<op.WaterFloor))then align(op,op.Driver,op.Driver.CFrame)end
   end
  end)
 end
 if op.NoclipModels[model]then return end;op.NoclipModels[model]=true
 local function remember(part)
  if not part:IsA('BasePart')then return end
  op.NoclipParts[part]=true;op.Saved[part]=op.Saved[part]or{}
  if op.Saved[part].CanCollide==nil then op.Saved[part].CanCollide=part.CanCollide end
  if(part:IsA('Seat')or part:IsA('VehicleSeat'))and op.Saved[part].CanTouch==nil then op.Saved[part].CanTouch=part.CanTouch end
 end
 local function add(object)remember(object);applyNoclip(op)end
 for _,part in ipairs(model:GetDescendants())do remember(part)end
 op.NoclipLinks[#op.NoclipLinks+1]=Scope:Connect(model.DescendantAdded,add)
 applyNoclip(op)
end
protectBoat=function(op)
 op.NativeMovers=op.NativeMovers or{}
 local function mover(object)
  if object:GetAttribute('WinterSoulOwned')or object==op.BoatHold or object==op.BoatGyro then return end
  local values
  if object:IsA('BodyPosition')or object:IsA('BodyVelocity')then values={MaxForce=Vector3.zero}
  elseif object:IsA('BodyGyro')then values={MaxTorque=Vector3.zero}
  elseif object:IsA('BodyForce')or object:IsA('BodyThrust')then values={Force=Vector3.zero}
  elseif object:IsA('LinearVelocity')or object:IsA('VectorForce')or object:IsA('AlignPosition')or object:IsA('AlignOrientation')then values={Enabled=false}end
  if values then op.NativeMovers[object]=values;for key,value in pairs(values)do save(op,object,key,value)end end
 end
 for _,object in ipairs(op.Boat:GetDescendants())do mover(object)end
 if not op.MoverLink then op.MoverLink=Scope:Connect(op.Boat.DescendantAdded,mover);op.NoclipLinks=op.NoclipLinks or{} end
 if not op.BoatHold then
  op.BoatHold=Scope:New('BodyPosition',op.Hull);op.BoatHold.Name='WinterBoatWaterHold';op.BoatHold.MaxForce=Vector3.new(1e9,1e9,1e9);op.BoatHold.P=60000;op.BoatHold.D=2000;op.BoatHold.Position=op.Hull.Position
  op.BoatGyro=Scope:New('BodyGyro',op.Hull);op.BoatGyro.Name='WinterBoatUpright';op.BoatGyro.MaxTorque=Vector3.new(1e9,1e9,1e9);op.BoatGyro.P=90000;op.BoatGyro.D=2000;op.BoatGyro.CFrame=op.Hull.CFrame.Rotation
 end
 trackNoclip(op,op.Boat);trackNoclip(op,player.Character)
end
local function travelHold(op,root)
 if not op.TravelHold then
  local hold=Scope:New('BodyVelocity');hold.Name='WinterBoatDealerHold';hold.MaxForce=Vector3.new(1e8,1e8,1e8);hold.Velocity=Vector3.zero;hold.Parent=root;op.TravelHold=hold
 end
 trackNoclip(op,player.Character)
end
local function seekDealer(op,root)
 local _,live=dealer()
 if live then op.Dealer=live;phase(op,'Dealer','Travelling to the boat dealer',math.max(30,(root.Position-live.Position).Magnitude/api.Speed+15));return end
 local point=nextDock(op,root);assert(point,'No compatible dealer appeared at the checked docks. Try again after the map finishes loading.')
 op.Dock=point;op.DockArrivedAt=nil
 phase(op,'ScoutDock','Travelling to '..point[1]..' to load the boat dealer',math.max(30,(root.Position-point[2]).Magnitude/api.Speed+20))
end
local function depart(op)
 local passenger=op.Captured[#op.Captured];assert(passenger,'No passenger was confirmed.')
 op.Target,op.Passenger=passenger.Player,passenger.Seat
 local _,_,root=body(passenger.Player);local position=root and root.Position or passenger.Seat.Position
 local away=position-op.Zone.Position;away=Vector3.new(away.X,0,away.Z);if away.Magnitude<1 then away=Vector3.new(1,0,0)end
 local span=0;for _,p in ipairs(op.Captured)do span=math.max(span,(p.Seat.Position-passenger.Seat.Position).Magnitude)end
 op.ExitDirection=away.Unit
 op.Exit=op.Zone.Position+away.Unit*(op.Radius+700+span);op.Exit=Vector3.new(op.Exit.X,math.max(20,position.Y,op.Zone.Position.Y),op.Exit.Z)
 phase(op,'Exit','Transporting confirmed passengers 700 studs beyond the zone',math.max(30,(op.Exit-passenger.Seat.Position).Magnitude/math.min(api.Speed,80)+15))
end
local function freeSeat(op,position)
 local best,distance
 for _,seat in ipairs(op.Boat:GetDescendants())do
  if(seat:IsA('Seat')or seat:IsA('VehicleSeat'))and seat~=op.Driver and not seat.Occupant and not op.Reserved[seat]then
   local d=position and(seat.Position-position).Magnitude or 0
   if not distance or d<distance then best,distance=seat,d end
  end
 end
 return best
end
local function attach(op,who,zone,radius)
 local _,_,targetRoot=body(who);local seat=freeSeat(op,targetRoot and targetRoot.Position)
 assert(seat,'Choose a boat with a free passenger seat.')
 op.Target,op.Zone,op.Radius,op.Passenger=who,zone,radius,seat;op.Tried[who]=true;op.ConfirmedAt=nil
 save(op,seat,'Disabled',false);save(op,seat,'CanTouch',true);save(op,seat,'CanCollide',false);save(op,seat,'CollisionGroup','Default')
 phase(op,'Approach','Travelling to '..who.Name,150)
 trackNoclip(op,op.Boat);trackNoclip(op,player.Character)
end
local function nextPickup(op)
 if api.MaxPassengers and #op.Captured>=api.MaxPassengers then depart(op);return end
 if freeSeat(op)then
  local candidate,distance
  for _,who in ipairs(players:GetPlayers())do
   if who~=player and eligible(who)and not op.Tried[who]and(api.Mode~='Selected player'or who.Name==api.Target)then
    local _,_,root=body(who)
    if root and zoneAt(root.Position)==op.Zone then
     local d=(root.Position-op.Passenger.Position).Magnitude
     if not distance or d<distance then candidate,distance=who,d end
    end
   end
  end
  if candidate then attach(op,candidate,op.Zone,op.Radius);return end
 end
 depart(op)
end
local function step(op,dt)
 local _,hum,root=body(player);assert(root and hum,'Your character is unavailable.')
 assert(player.Character==op.Character,'Your character changed; boat travel was cancelled.')
 assert(os.clock()<=op.Deadline,'Timed out: '..api.Status)
 if root.Position.Y<op.WaterFloor then
  if op.Boat and hum.SeatPart==op.Driver then align(op,op.Driver,op.Driver.CFrame)
  else
   if tween then tween:Cancel();tween=nil end
   root.CFrame=CFrame.new(root.Position.X,op.WaterFloor+4,root.Position.Z)*root.CFrame.Rotation
   root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
  end
  if root.Position.Y<op.WaterFloor-3 then
   hum.Sit=false;pcall(hum.ChangeState,hum,Enum.HumanoidStateType.Jumping)
   root.CFrame=CFrame.new(root.Position.X,op.WaterFloor+12,root.Position.Z)
   root.AssemblyLinearVelocity=Vector3.zero
   error('Driver seat replication pulled the character underwater; recovered and stopped boat travel.')
  end
 end
 if hum.SeatPart and hum.SeatPart~=op.Driver then
  hum.Sit=false
  if os.clock()>=(op.NextUnseat or 0)then op.NextUnseat=os.clock()+.25;pcall(hum.ChangeState,hum,Enum.HumanoidStateType.Jumping)end
  if tween then tween:Cancel();tween=nil end
  status('Leaving an unrelated seat before boat travel');return
 end
 if op.Phase=='LeaveBoat'then
  if not hum.SeatPart then
   if op.PendingBoat and op.PendingBoat.Parent then prepareBoat(op,op.PendingBoat)else seekDealer(op,root)end
  elseif os.clock()>=(op.NextUnseat or 0)then op.NextUnseat=os.clock()+.5;hum.Sit=false;pcall(hum.ChangeState,hum,Enum.HumanoidStateType.Jumping)end
 elseif op.Phase=='ScoutDock'then
  travelHold(op,root)
  local _,live=dealer()
  if live then op.Dealer=live;phase(op,'Dealer','Boat dealer loaded; approaching the dock',math.max(30,(root.Position-live.Position).Magnitude/api.Speed+15));return end
  if moveRoot(op,root,CFrame.new(op.Dock[2]+Vector3.new(0,3,0)))then
   op.DockArrivedAt=op.DockArrivedAt or os.clock()
   status('Loading the boat dealer at '..op.Dock[1])
   if not op.StreamPending and os.clock()>=(op.NextStream or 0)and type(player.RequestStreamAroundAsync)=='function'then
    op.StreamPending=true;op.NextStream=os.clock()+3;local position=op.Dock[2]
    Scope.Task.spawn(function()pcall(player.RequestStreamAroundAsync,player,position,3);if operation==op then op.StreamPending=nil end end)
   end
   if os.clock()-op.DockArrivedAt>=5 then op.DocksVisited[tostring(op.Dock[2])]=true;seekDealer(op,root)end
  end
 elseif op.Phase=='Dealer'then
  travelHold(op,root)
  if not op.Dealer.Parent then seekDealer(op,root);return end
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
  if not boat then
   local response=tostring(op.PurchaseResult):lower()
   assert(op.PurchaseResult~=false and not(response:find('not owned',1,true)or response:find('robux',1,true)or response:find('gamepass',1,true)or response:find('not enough',1,true)),'Boat purchase declined: '..tostring(op.PurchaseResult))
  end
  if not boat and type(op.PurchaseResult)=='string'then status('Waiting for '..op.RequestedType..': '..op.PurchaseResult)end
 elseif op.Phase=='Board'then
  assert(op.Boat.Parent and op.Driver.Parent,'Boat disappeared.')
  assert(not op.Driver.Occupant or op.Driver.Occupant==hum,'The boat driver seat is occupied.')
  if hum.SeatPart==op.Driver and op.Driver.Occupant==hum then
   if op.TravelHold then op.TravelHold:Destroy();op.TravelHold=nil end
   phase(op,'Choose','Finding a populated safe zone',5);return
  end
  travelHold(op,root)
  trackNoclip(op,player.Character)
  if moveRoot(op,root,op.Driver.CFrame*CFrame.new(0,2,0))then op.Driver:Sit(hum)end
 elseif op.Phase=='Choose'then
  local who,zone,radius,count=pickTarget(op);op.Candidates=count
  if not who then api.Stop('Finished: '..api.Completed..' confirmed zone exits; no remaining eligible player in a detected safe zone');return end
  attach(op,who,zone,radius)
 else
  assert(op.Boat.Parent and hum.SeatPart==op.Driver and op.Driver.Occupant==hum,'Driver seat was lost; stopping.')
  assert(root.Position.Y>=op.WaterFloor-25,'Driver fell below the water guard; boat travel stopped.')
  local _,targetHum,targetRoot=body(op.Target)
  for _,passenger in ipairs(op.Captured)do
   assert(pvpEnabled(passenger.Player),'A passenger disabled PvP; boat movement stopped.')
   assert(passenger.Player.Character==passenger.Character and passenger.Humanoid.Health>0,'A passenger changed character; boat movement stopped.')
   local weld=passenger.Seat:FindFirstChild('SeatWeld')
   local linked=passenger.Seat.Occupant==passenger.Humanoid and(passenger.Humanoid.SeatPart==passenger.Seat or(weld and weld.Part1 and weld.Part1:IsDescendantOf(passenger.Character)))
   if not linked then
    passenger.LostAt=passenger.LostAt or os.clock()
    op.Hull.AssemblyLinearVelocity=Vector3.zero;op.Hull.AssemblyAngularVelocity=Vector3.zero
    assert(os.clock()-passenger.LostAt<.5,'Passenger seat attachment was lost; boat movement stopped.')
    status('Waiting for passenger-seat replication');return
   else passenger.LostAt=nil end
  end
  if not targetRoot then
   if #op.Captured>0 and op.Phase~='Exit'then nextPickup(op)else phase(op,'Choose','Target unavailable; choosing another',5)end
   return
  end
  local seat=op.Passenger;assert(seat.Parent,'Passenger seat disappeared.')
  if not eligible(op.Target)then
   if #op.Captured>0 then nextPickup(op)else phase(op,'Choose','Target disabled PvP; choosing another',5)end
   return
  end
  if op.Phase=='Approach'then
   local desired=targetRoot.CFrame*CFrame.new(0,-.6,0)
   if #op.Captured>0 then desired=CFrame.new(desired.Position)*seat.CFrame.Rotation end
   local delta=desired.Position-seat.Position;local speed=#op.Captured>0 and math.min(api.Speed,80)or api.Speed
   progress(op,seat.Position,delta.Magnitude)
   local position=delta.Magnitude<.01 and desired.Position or seat.Position+delta.Unit*math.min(delta.Magnitude,speed*dt)
   align(op,seat,CFrame.new(position)*desired.Rotation)
   if delta.Magnitude<20 then phase(op,'Capture','Waiting for passenger-seat confirmation: '..op.Target.Name,5)end
  elseif op.Phase=='Capture'then
   local actual=targetHum.SeatPart
   if actual and actual~=op.Driver and actual:IsDescendantOf(op.Boat)and not op.Reserved[actual]and(actual:IsA('Seat')or actual:IsA('VehicleSeat'))then
    seat=actual;op.Passenger=actual;applyNoclip(op)
   end
   local weld=seat:FindFirstChild('SeatWeld')
   local attached=seat.Occupant==targetHum and(targetHum.SeatPart==seat or(weld and(weld.Part1==targetRoot or(weld.Part1 and weld.Part1:IsDescendantOf(op.Target.Character)))))
   if attached then
    op.ConfirmedAt=op.ConfirmedAt or os.clock()
    if os.clock()-op.ConfirmedAt>=.4 then
     op.Reserved[seat]=true;op.Captured[#op.Captured+1]={Player=op.Target,Character=op.Target.Character,Seat=seat,Humanoid=targetHum}
     trackNoclip(op,op.Target.Character)
     nextPickup(op)
    end
   else
    op.ConfirmedAt=nil
    local desired=targetRoot.CFrame*CFrame.new(0,-.6,0)
    if #op.Captured>0 then desired=CFrame.new(desired.Position)*seat.CFrame.Rotation end
    align(op,seat,desired)
    if firetouchinterest and os.clock()>=(op.NextTouch or 0)then op.NextTouch=os.clock()+.3;pcall(firetouchinterest,seat,targetRoot,0);pcall(firetouchinterest,seat,targetRoot,1)end
    if op.Deadline-os.clock()<.2 then
     if #op.Captured>0 then nextPickup(op)else phase(op,'Choose','Passenger was not confirmed; choosing another',5)end
    end
   end
  elseif op.Phase=='Exit'then
   local attached=0;for _,passenger in ipairs(op.Captured)do if passenger.Seat.Occupant==passenger.Humanoid or passenger.Humanoid.SeatPart==passenger.Seat then attached+=1 end end
   assert(attached==#op.Captured,'A passenger detached before the zone exit; boat stopped.')
   local delta=op.Exit-seat.Position
   progress(op,seat.Position,delta.Magnitude)
   if delta.Magnitude>3 then align(op,seat,CFrame.new(seat.Position+delta.Unit*math.min(delta.Magnitude,math.min(api.Speed,80)*dt))*seat.CFrame.Rotation)
   else
    local exited=0;for _,passenger in ipairs(op.Captured)do
     local _,_,r=body(passenger.Player)
     if r then local d=r.Position-op.Zone.Position;if Vector3.new(d.X,0,d.Z).Magnitude>=op.Radius+700-3 and not zoneAt(r.Position)then exited+=1 end end
    end
    if exited==#op.Captured then
     api.Completed=exited;api.LastPassengers={};for _,passenger in ipairs(op.Captured)do api.LastPassengers[#api.LastPassengers+1]=passenger.Player end
     api.Stop('Confirmed '..exited..' passengers transported 700 studs beyond the zone, of '..tostring(op.Candidates or exited)..' eligible players.');return
    end
    status('Boat reached the exit; waiting for replicated target movement')
   end
  end
  op.Hull.AssemblyLinearVelocity=Vector3.zero;op.Hull.AssemblyAngularVelocity=Vector3.zero
 end
end
function api.CanStart(ignoreTarget)
 local _,hum,root=body(player);if not root or not hum then return false,'Wait for your character.'end
 if purchasePending then return false,'A boat purchase is still pending.'end
 if not ignoreTarget and api.Mode=='Selected player'then
  local target;for _,who in ipairs(players:GetPlayers())do if who.Name==api.Target then target=who;break end end
  local _,_,r=body(target)
  if not target or not r or not eligible(target)or not zoneAt(r.Position)then return false,'Choose a living PvP-enabled player inside a safe zone.'end
 end
 if not ownedBoat()and not dealer()and not docks[seas[game.PlaceId]]then return false,'Select a team in a supported Blox Fruits sea first.'end
 return true
end
function api.Start()
 assert(not api.Active,'A boat workflow is already active.');local ok,why=api.CanStart();assert(ok,why)
 generation+=1;local op={Generation=generation,Character=player.Character,RequestedType=boatName(api.BoatType),Before={},Tried={},Saved={},Captured={},Reserved={},DocksVisited={},WaterFloor=waterFloor()};operation=op;api.Active=true;api.Completed=0;api.LastPassengers={}
 for _,boat in ipairs(folder()and folder():GetChildren()or{})do op.Before[boat]=true end
 local boat=ownedBoat()
 local _,hum,root=body(player)
 op.Humanoid=hum
 local stateOK,seating=pcall(hum.GetStateEnabled,hum,Enum.HumanoidStateType.Seated)
 if stateOK then op.SeatingOriginal=seating end
 if hum.SeatPart and(not boat or not hum.SeatPart:IsDescendantOf(boat))then op.PendingBoat=boat;phase(op,'LeaveBoat','Leaving the previous boat before boarding',5)
 elseif boat then prepareBoat(op,boat)else seekDealer(op,root)end
 local elapsed=0;link=Scope:Connect(run.Heartbeat,function(dt)
  elapsed+=dt;if elapsed<.05 then return end;local delta=math.min(elapsed,.1);elapsed=0
  local success,reason=pcall(step,op,delta);if not success then api.Stop(tostring(reason))end
 end)
end
api.Destroy=function()api.Stop('Closed')end;Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
