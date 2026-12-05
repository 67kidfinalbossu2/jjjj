local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local S=rt.Services;local player=S.Players.LocalPlayer
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local char=obj('Model','Character',S.Workspace);player.Character=char
local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.PlatformStand=false;hum.MoveDirection=e.Vector3.zero
local root=obj('Part','HumanoidRootPart',char);root.CFrame=e.CFrame.new();root.CanCollide=true;root.LocalTransparencyModifier=0;root.AssemblyLinearVelocity=e.Vector3.zero;root.AssemblyAngularVelocity=e.Vector3.zero
local scopes={};local Scope=rt:Run(fs.readFile('Scope.lua'))
local function load(path)
 local scope=Scope.new();scopes[#scopes+1]=scope;local env=table.clone(e);env.Scope=scope;env.task=scope.Task
 return luau.load(fs.readFile(path),{environment=env})(),scope
end
-- V4 responds to the real charge value, and retries use the original two-second gate.
local energy=obj('NumberValue','RaceEnergy',char);energy.Value=.5
local transformed=obj('BoolValue','RaceTransformed',char);transformed.Value=false
local events=obj('Folder','Events',S.ReplicatedStorage);local native=obj('BindableEvent','ActivateRaceV4',events)
local calls=0;native.Event:Connect(function()calls+=1 end)
local v4=load('modules/pvp/race_v4.lua');v4.SetEnabled(true);assert(calls==0)
energy.Value=1;assert(calls==1);e.advance(1);S.RunService.Heartbeat:Fire(1);assert(calls==1)
e.advance(1.1);S.RunService.Heartbeat:Fire(.3);assert(calls==2)
transformed.Value=true;e.advance(3);S.RunService.Heartbeat:Fire(.3);assert(calls==2)
v4.SetEnabled(false);transformed.Value=false;assert(calls==2)
-- Hide Tools and separate back models, leave the body/combat objects intact, restore latest native state.
local bag=obj('Backpack','Backpack',player);local gun=obj('Tool','Soul Guitar',bag);gun.ToolTip='Gun'
local back=obj('Model','SoulGuitar',char);local mesh=obj('MeshPart','Mesh',back);mesh.LocalTransparencyModifier=.2
local beam=obj('Beam','Beam',mesh);beam.Enabled=true
local sword=obj('Tool','Katana',char);sword.ToolTip='Sword';local blade=obj('Part','Handle',sword);blade.LocalTransparencyModifier=.1
local hide=load('modules/visuals/equipment_visibility.lua');hide.Set('Gun',true)
assert(mesh.LocalTransparencyModifier==1 and not beam.Enabled and root.LocalTransparencyModifier==0 and blade.LocalTransparencyModifier==.1)
mesh.LocalTransparencyModifier=.4;assert(mesh.LocalTransparencyModifier==1)
hide.Set('Sword',true);assert(blade.LocalTransparencyModifier==1 and sword.Parent==char)
hide.Set('Gun',false);assert(mesh.LocalTransparencyModifier==.4 and beam.Enabled and blade.LocalTransparencyModifier==1)
local later=obj('Part','NewBlade',sword);later.LocalTransparencyModifier=0;char.DescendantAdded:Fire(later);assert(later.LocalTransparencyModifier==1)
hide.ResetAll();assert(blade.LocalTransparencyModifier==.1 and later.LocalTransparencyModifier==0)
-- Fly retargets movers to the piloted boat and returns to character flight after unseating.
local boats=obj('Folder','Boats',S.Workspace);local boat=obj('Model','Boat',boats);local seat=obj('VehicleSeat','Driver',boat)
local hull=obj('Part','Hull',boat);boat.PrimaryPart=hull;hull.CFrame=e.CFrame.new();hull.AssemblyMass=500
hull.CanCollide=true;seat.CanCollide=true
hull.AssemblyLinearVelocity=e.Vector3.new(1,0,0);hull.AssemblyAngularVelocity=e.Vector3.zero
local buoyancy=obj('BodyPosition','Buoyancy',hull);buoyancy.MaxForce=e.Vector3.new(0,589000000,0)
S.Workspace.CurrentCamera.CFrame=e.CFrame.new()
local fly,flyScope=load('modules/mobility/movement_engine.lua');fly.SetFly(true,80);assert(hum.PlatformStand and fly.FlyBodyVelocity.Parent==root)
hum.SeatPart=seat;seat.Occupant=hum;seat.ThrottleFloat=1;hum.Sit=true
S.RunService.Stepped:Fire();assert(fly.FlyBodyVelocity.Parent==hull and not hum.PlatformStand)
assert(not hull.CanCollide and not seat.CanCollide and not root.CanCollide)
hull.CanCollide=true;S.RunService.Stepped:Fire();assert(not hull.CanCollide)
local trim=obj('MeshPart','Trim',boat);trim.CanCollide=false;boat.DescendantAdded:Fire(trim);trim.CanCollide=true;S.RunService.Stepped:Fire();assert(not trim.CanCollide)
assert(buoyancy.MaxForce==e.Vector3.zero,'Boat buoyancy must not fight the flight mover')
assert(fly.FlyBodyVelocity.Velocity.Magnitude==80 and fly.FlyBodyVelocity.MaxForce.X>=1e8)
hum.SeatPart=nil;hum.Sit=false;S.RunService.Stepped:Fire();assert(fly.FlyBodyVelocity.Parent==root and hull.AssemblyLinearVelocity==e.Vector3.new(1,0,0))
assert(buoyancy.MaxForce==e.Vector3.new(0,589000000,0))
assert(hull.CanCollide and seat.CanCollide and root.CanCollide and not trim.CanCollide,'Unseating must restore exact pre-flight collision values')
flyScope:Destroy();assert(not hum.PlatformStand and not root:FindFirstChild('DarlingFlyVelocity'))
for _,scope in ipairs(scopes)do scope:Destroy()end;assert(rt:CountInputListeners()==0)
print('PASS native V4 charge/retry/off, reversible category/back-model visibility and boat/character flight handoff')
