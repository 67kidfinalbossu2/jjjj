local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local s=rt.Services;local me=s.Players.LocalPlayer
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local char=obj('Model','Local',s.Workspace);me.Character=char
local hum=obj('Humanoid','Humanoid',char);hum.Health=12000;hum.MaxHealth=12000
hum.GetStateEnabled=function()return true end;hum.SetStateEnabled=function()end;hum.ChangeState=function()hum.SeatPart=nil end
local root=obj('Part','HumanoidRootPart',char);root.CFrame=e.CFrame.new(0,65,0);root.CanCollide=true
local water=obj('Part','WaterBase-Plane',s.Workspace);water.CFrame=e.CFrame.new(0,30,0)
local boats=obj('Folder','Boats',s.Workspace);local ship=obj('Model','Dinghy',boats);ship:SetAttribute('Owner',me.UserId)
local hull=obj('Part','Hull',ship);hull.CFrame=e.CFrame.new(0,5,0)*e.CFrame.Angles(.5,0,.6);hull.CanCollide=true;ship.PrimaryPart=hull
local driver=obj('VehicleSeat','Driver',ship);driver.CFrame=hull.CFrame
local passenger=obj('Seat','Passenger',ship);passenger.CFrame=hull.CFrame*e.CFrame.new(0,-6,-10);passenger.CanTouch=true;passenger.CanCollide=true
local down=obj('BodyForce','DownwardForce',hull);down.Force=e.Vector3.new(0,-900000,0)
local native=obj('BodyPosition','NativePosition',hull);native.MaxForce=e.Vector3.new(1e7,1e7,1e7);native.Position=e.Vector3.new(0,-80,0)
driver.Sit=function(_,h)h.SeatPart=driver;h.Sit=true;driver.Occupant=h;root.CFrame=driver.CFrame end
ship.PivotTo=function(_,goal)
 local delta=goal*hull.CFrame:Inverse()
 for _,part in ipairs(ship:GetDescendants())do if part:IsA('BasePart')then part.CFrame=delta*part.CFrame end end
 if hum.SeatPart==driver then root.CFrame=driver.CFrame end
end
local origin=obj('Folder','_WorldOrigin',s.Workspace);local zones=obj('Folder','SafeZones',origin)
local zone=obj('Part','Cafe',zones);zone.CFrame=e.CFrame.new(100,50,0);zone.Size=e.Vector3.new(100,100,100)
local who=obj('Player','Target',s.Players);who.Character=obj('Model','TargetCharacter',s.Workspace)
local targetHum=obj('Humanoid','Humanoid',who.Character);targetHum.Health=12000
local targetRoot=obj('Part','HumanoidRootPart',who.Character);targetRoot.CFrame=e.CFrame.new(100,50,0)*e.CFrame.Angles(1,.3,1)
s.Players.GetPlayers=function()return{me,who}end
e.Scope=rt:Run(fs.readFile('Scope.lua')).new();local api=rt:Run(fs.readFile('modules/pvp/boat_workflow.lua'));api.Mode='Selected player';api.Target='Target'
api.Start();assert(hull:FindFirstChild('WinterBoatWaterHold')and hull:FindFirstChild('WinterBoatUpright'),'The boat must be protected before boarding')
assert(driver.Position.Y>=38 and hull.CFrame.UpVector.Y>.999,'Preparing a submerged tilted boat must raise and level it')
assert(down.Force==e.Vector3.zero and native.MaxForce==e.Vector3.zero)
local function step(n)
 for _=1,n do e.advance(.1);s.RunService.Stepped:Fire();s.RunService.Heartbeat:Fire(.1)end
end
step(30);assert(api.Active and hum.SeatPart==driver,api.Status)
assert(hull.CFrame.UpVector.Y>.999 and driver.Position.Y>=38 and passenger.Position.Y>=38,'A tilted target must not pitch or submerge the boat')
down.Force=e.Vector3.new(0,-1e9,0);native.MaxForce=e.Vector3.new(1e9,1e9,1e9);s.RunService.Stepped:Fire()
assert(down.Force==e.Vector3.zero and native.MaxForce==e.Vector3.zero,'Native steering must not retake control between travel steps')
ship:PivotTo(ship:GetPivot()*e.CFrame.Angles(1,0,.7)*e.CFrame.new(0,-200,0));s.RunService.Stepped:Fire()
assert(driver.Position.Y>=38 and passenger.Position.Y>=38 and hull.CFrame.UpVector.Y>.999,'The whole hull and each participating seat must recover from a rotated underwater correction: '..tostring(driver.Position.Y)..' / '..tostring(passenger.Position.Y)..' / '..tostring(hull.CFrame.UpVector.Y))
api.Stop();assert(down.Force==e.Vector3.new(0,-900000,0)and native.MaxForce==e.Vector3.new(1e7,1e7,1e7))
assert(not hull:FindFirstChild('WinterBoatWaterHold')and not hull:FindFirstChild('WinterBoatUpright'))
local late=obj('BodyForce','AfterStop',hull);late.Force=e.Vector3.new(0,42,0);ship.DescendantAdded:Fire(late);s.RunService.Stepped:Fire();assert(late.Force.Y==42,'Stop must release the native mover watcher')
-- Boat meshes can have an authored pivot axis different from the driver's upright axis.
hull.CFrame=e.CFrame.new(100,50,0)*e.CFrame.Angles(math.pi/2,0,0)
driver.CFrame=e.CFrame.new(100,55,0);passenger.CFrame=e.CFrame.new(100,50,-10)
api.Start();assert(driver.CFrame.UpVector.Y>.999 and driver.Position.Y>=38,'Upright correction must respect an offset boat mesh pivot')
assert(hull:FindFirstChild('WinterBoatUpright').CFrame.UpVector:Dot(hull.CFrame.UpVector)>.999,'The gyro must hold the actual hull orientation rather than assuming its mesh axis')
api.Stop()
e.Scope:Destroy();assert(rt:CountInputListeners()==0)
print('PASS pre-boarding water hold, real water height, upright tilt-independent travel, native-force resets, deep correction recovery and exact restoration')
