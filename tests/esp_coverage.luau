local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local players=rt.Services.Players;local me=players.LocalPlayer
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local function rig(p,name,pos)
 local c=obj('Model',p.Name,rt.Services.Workspace);p.Character=c
 local root=obj('Part',name,c);root.Position=pos
 local hum=obj('Humanoid','Humanoid',c);hum.Health=100;hum.MaxHealth=100
 return c,root,hum
end
rig(me,'HumanoidRootPart',e.Vector3.zero)
local far=obj('Player','Far',players);far.DisplayName='Far';far.UserId=456
local c,root=rig(far,'UpperTorso',e.Vector3.new(12000,0,0))
local missing=obj('Player','NotStreamed',players);missing.UserId=789
players.GetPlayers=function()return {me,far,missing}end
local camera=rt.Services.Workspace.CurrentCamera;camera.CFrame=e.CFrame.new();camera.ViewportSize=e.Vector2.new(1280,720)
local offscreen=false
camera.WorldToViewportPoint=function(_,p)return e.Vector3.new(offscreen and 1800 or 640,360-p.Y*8,10),not offscreen end
local scope=rt:Run(fs.readFile('Scope.lua')).new();e.Scope=scope
local esp=rt:Run(fs.readFile('modules/esp/esp_pvp.lua'));esp.Chams=true;esp.enable()
local function render()rt.Services.RunService.RenderStepped:Fire(.3)end
render();local overlay=esp.Cache[far]
assert(overlay.Root.Visible and overlay.Name.Text:find('Far')and overlay.Highlight.Enabled,'Far player with torso fallback must render')
assert(esp.Diagnostics.Live==1 and esp.Diagnostics.Unavailable==1)
offscreen=true;render();assert(overlay.Edge.Visible and overlay.Highlight.Enabled and not overlay.Health.Visible)
assert(overlay.Root.Position.X.Offset<1280 and overlay.Edge.Text:find('12000',1,true))
esp.Offscreen=false;render();assert(not overlay.Root.Visible and overlay.Highlight.Enabled,'Offscreen boxes must not suppress character highlights')
esp.Offscreen=true;esp.MaxDistance=5000;render();assert(not overlay.Root.Visible and not overlay.Highlight.Enabled)
esp.MaxDistance=0;render();assert(overlay.Root.Visible,'Zero means unlimited client-visible range')
local old=overlay.Highlight;local nextChar=rig(far,'HumanoidRootPart',e.Vector3.new(100,0,0));render()
assert(old.Parent==nil and overlay.Highlight.Adornee==nextChar,'Character replacement must replace cached highlights')
esp.disable();assert(next(esp.Cache)==nil and not overlay.Root.Parent and not overlay.Highlight.Parent)
local enemies=obj('Folder','Enemies',rt.Services.Workspace)
local distant=obj('Model','Distant NPC',enemies);local dr=obj('Part','HumanoidRootPart',distant);dr.Position=e.Vector3.new(10000,0,0)
local dh=obj('Humanoid','Humanoid',distant);dh.Health=100
local nearest=obj('Model','Near NPC',enemies);local nr=obj('Part','HumanoidRootPart',nearest);nr.Position=e.Vector3.new(20,0,0)
local nh=obj('Humanoid','Humanoid',nearest);nh.Health=100
e.Instance={new=function(class,parent)return scope:New(class,parent)end}
local world=rt:Run(fs.readFile('modules/esp/world_esp.lua'));world.Set('Limit',1);world.Set('NPCs',true);e.advance(.3)
assert(world.Cache[nearest]and not world.Cache[distant],'Marker cap must prefer nearest indexed object')
nearest:Destroy();e.advance(.3);assert(world.Cache[distant],'Vacant marker slots must reconsider indexed objects')
world.Destroy();scope:Destroy();assert(next(world.Cache)==nil)
print('PASS far/partial-rig ESP, edge markers, range, respawn, truthful availability, nearest world budget and cleanup')
