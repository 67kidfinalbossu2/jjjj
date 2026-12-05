local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local players=rt.Services.Players;local world=rt.Services.Workspace
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local function character(player,x)
 local c=obj('Model',player.Name,world);player.Character=c
 local h=obj('Humanoid','Humanoid',c);h.Health=100
 local r=obj('Part','HumanoidRootPart',c);r.CFrame=e.CFrame.new(x,0,0)
 return h,r
end
local hum,own=character(players.LocalPlayer,0);local target=obj('Player','Target',players);local _,root=character(target,20)
local scope=rt:Run(fs.readFile('Scope.lua')).new();local env=table.clone(e);env.Scope=scope
local api=luau.load(fs.readFile('modules/pvp/boat_push.lua'),{environment=env})()
assert(not api.CanRun('Target')and not api.Active,'An unseated activation must not mutate anything')
local boats=obj('Folder','Boats',world);local boat=obj('Model','Boat',boats);local seat=obj('VehicleSeat','Driver',boat)
seat.CFrame=e.CFrame.new()
local part=obj('Part','Hull',boat);part.CFrame=e.CFrame.new(0,0,0);part.Size=e.Vector3.new(8,3,12);part.CanCollide=true;part.CollisionGroup='Boats';part.AssemblyMass=10;boat.PrimaryPart=part
part.AssemblyLinearVelocity=e.Vector3.zero;part.AssemblyAngularVelocity=e.Vector3.zero
hum.SeatPart=seat;seat.Occupant=hum;local impulse
part.ApplyImpulse=function(_,v)impulse=v end
local pivot=boat:GetPivot();local enemyPosition=root.Position
assert(api.CanRun('Target'));api.Run('Target',9999);assert(api.Active and impulse.Magnitude<=3600)
rt.Services.RunService.Heartbeat:Fire();assert(part.AssemblyLinearVelocity.Magnitude<=360)
e.advance(1.6);rt.Services.RunService.Heartbeat:Fire(.1)
assert(not api.Active and boat:GetPivot()==pivot and part.AssemblyLinearVelocity==e.Vector3.zero)
assert(root.Position==enemyPosition,'The tool must never directly move the target')
assert(part.CanCollide and part.CollisionGroup=='Boats','Contact collision settings must be restored')
api.Run('Target',100);scope:Destroy();assert(not api.Active and boat:GetPivot()==pivot)
print('PASS boat driver validation, bounded own-boat contact, target isolation, timeout and unload restoration')
