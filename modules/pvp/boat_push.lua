-- One bounded contact attempt using the boat the local player is actually piloting.
-- This does not move the target directly; replication depends on server physics.
local Players=game:GetService('Players');local RunService=game:GetService('RunService')
local player=Players.LocalPlayer
local api={Active=false,Status='Ready'};local operation
local function rootOf(who)
 local char=who and who.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
 return char,hum,char and char:FindFirstChild('HumanoidRootPart')
end
local function prepare(name)
 local target=Players:FindFirstChild(name)
 assert(target and target~=player,'Choose another player.')
 local char,hum,own=rootOf(player);local _,enemy,root=rootOf(target)
 assert(hum and hum.Health>0 and own,'Wait for your character.')
 assert(enemy and enemy.Health>0 and root,'The selected player is unavailable.')
 local seat=hum.SeatPart
 assert(seat and seat:IsA('VehicleSeat')and seat.Occupant==hum,'Sit in the driver seat of your boat first.')
 local folder=workspace:FindFirstChild('Boats');assert(folder and seat:IsDescendantOf(folder),'The driver seat must belong to a boat.')
 local boat=seat:FindFirstAncestorWhichIsA('Model');local parent=boat and boat.Parent
 while parent and parent~=folder do if parent:IsA('Model')then boat=parent end;parent=parent.Parent end
 assert(boat and boat~=char,'Boat model unavailable.')
 local part=boat.PrimaryPart or seat
 assert((root.Position-own.Position).Magnitude<=300,'Move your boat within 300 studs of the selected player.')
 return {Boat=boat,Part=part,Seat=seat,Humanoid=hum,Target=root,TargetHumanoid=enemy,Pivot=boat:GetPivot(),Velocity=part.AssemblyLinearVelocity,Angular=part.AssemblyAngularVelocity}
end
function api.CanRun(name)local ok,result=pcall(prepare,name);return ok,ok and nil or tostring(result)end
function api.Stop()
 local item=operation;operation=nil;api.Active=false
 if not item then return end
 if item.Link then item.Link:Disconnect()end
 pcall(function()
  item.Part.AssemblyLinearVelocity=item.Velocity;item.Part.AssemblyAngularVelocity=item.Angular
  if item.Seat.Occupant==item.Humanoid then item.Boat:PivotTo(item.Pivot)end
 end)
 api.Status='Boat contact finished; server physics determine the result'
end
function api.Run(name,power)
 assert(not api.Active,'A boat contact attempt is already running.')
 local item=prepare(name);power=math.clamp(tonumber(power)or 180,50,350)
 local point=item.Target.Position;local away=point-item.Part.Position
 local origin=workspace:FindFirstChild('_WorldOrigin');local zones=origin and origin:FindFirstChild('SafeZones')
 if zones then for _,zone in ipairs(zones:GetChildren())do
  if zone:IsA('BasePart')and(point-zone.Position).Magnitude<=zone.Size.X*.5 then away=point-zone.Position;break end
 end end
 away=Vector3.new(away.X,0,away.Z)
 if away.Magnitude<.01 then local look=item.Pivot.LookVector;away=Vector3.new(look.X,0,look.Z)end
 if away.Magnitude<.01 then away=Vector3.new(0,0,-1)end
 local direction=away.Unit
 operation=item;api.Active=true;api.Status='Boat contact active';item.Started=os.clock()
 local ok,why=pcall(function()
  item.Boat:PivotTo(CFrame.lookAt(point-direction*5-Vector3.new(0,2,0),point+direction))
  item.Part:ApplyImpulse((direction*power+Vector3.new(0,20,0))*math.max(1,item.Part.AssemblyMass))
  item.Link=Scope:Connect(RunService.Heartbeat,function()
   if not item.Part.Parent or not item.Target.Parent or item.Seat.Occupant~=item.Humanoid or item.TargetHumanoid.Health<=0 or os.clock()-item.Started>=.55 then api.Stop();return end
   item.Part.AssemblyLinearVelocity=direction*power+Vector3.new(0,20,0)
   item.Part.AssemblyAngularVelocity=Vector3.new(0,60,0)
  end)
 end)
 if not ok then api.Stop();error(why,0)end
 return api.Status
end
api.Destroy=api.Stop
Scope.Hooks[#Scope.Hooks+1]=api.Stop
return api
