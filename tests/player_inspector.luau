local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local players=rt.Services.Players
local function node(class,name,parent,value)local x=e.Instance.new(class,parent);x.Name=name;if value~=nil then x.Value=value end;return x end
local alice=node('Player','Alice',players);alice.DisplayName='Alice';alice.UserId=22
local bob=node('Player','Bob',players);bob.DisplayName='Bobby';bob.UserId=33
local roster={players.LocalPlayer,alice,bob};players.GetPlayers=function()return roster end
local data=node('Folder','Data',alice);local fruit=node('StringValue','DevilFruit',data,'Control-Control');node('IntValue','Level',data,2800);node('StringValue','Race',data,'Human')
local char=node('Model','Alice',rt.Services.Workspace);alice.Character=char
local body=node('Part','Torso',char);body.Size=e.Vector3.new(2,5,1);body.CFrame=e.CFrame.new()
local hum=node('Humanoid','Humanoid',char);hum.Health=100;hum.MaxHealth=200
local blade=node('Tool','Dark Blade',char);blade.ToolTip='Sword';node('LocalScript','Combat',blade)
local pack=node('Backpack','Backpack',alice);local melee=node('Tool','Sanguine Art',pack);melee.ToolTip='Melee'
local leader=node('Folder','leaderstats',alice);node('IntValue','Bounty/Honor',leader,30000000)
local ui=rt:Run(fs.readFile('WinterSoul.lua'));local w=ui:CreateWindow({Images={}});local page=w:CreateTab({Name='Player List'});local inspect=page:CreatePlayerInspector()
e.advance(3.2);inspect.Rows[alice].Root.Activated:Fire();e.advance(0)
assert(inspect.Player==alice and inspect.Values.Fruit=='Control-Control'and inspect.Values.Sword=='Dark Blade'and inspect.Values.Melee=='Sanguine Art')
assert(inspect.Values.Level==2800 and inspect.Values['Bounty / Honor']==30000000 and inspect.Values.Health=='100 / 200')
assert(inspect.Viewport.Visible and inspect.Viewport:FindFirstChild('AvatarWorld'):FindFirstChild('Alice'))
assert(not inspect.Viewport:FindFirstChild('Combat',true),'Avatar preview must be stripped of gameplay scripts')
local oldPreview=inspect.Viewport:FindFirstChild('AvatarWorld'):GetChildren()[1]
fruit.Value='Kitsune-Kitsune';assert(inspect.Values.Fruit=='Kitsune-Kitsune')
hum.Health=80;hum.HealthChanged:Fire(80);assert(inspect.Values.Health=='80 / 200')
blade.Parent=pack;char.ChildRemoved:Fire(blade);e.advance(0)
assert(inspect.Values.Equipped=='Not replicated'and inspect.Values.Sword=='Dark Blade')
assert(inspect.Viewport:FindFirstChild('AvatarWorld'):GetChildren()[1]==oldPreview,'Tool swaps must not repeatedly clone the whole character')
inspect:SetSearch('bobby');assert(not inspect.Rows[alice].Root.Visible and inspect.Rows[bob].Root.Visible)
inspect.Rows[bob].Root.Activated:Fire();assert(inspect.Values.Fruit=='Not replicated'and inspect.Values.Sword=='Not replicated')
fruit.Value='Ghost-Ghost';assert(inspect.Values.Fruit=='Not replicated','Detached player data must not update another profile')
inspect:SetSearch('');local savedRow=inspect.Rows[bob].Root
players.PlayerRemoving:Fire(bob);assert(inspect.Player==nil)
local clara=node('Player','Clara',players);clara.DisplayName='Clara';clara.UserId=44
roster={players.LocalPlayer,alice,clara};players.PlayerAdded:Fire(clara)
assert(inspect.Rows[clara].Root==savedRow,'Roster rows must be reused after a player leaves')
inspect.Rows[clara].Root.Activated:Fire();assert(inspect.Player==clara,'A reused row must select its new player')
for _,size in ipairs({e.Vector2.new(320,700),e.Vector2.new(390,844),e.Vector2.new(853,393),e.Vector2.new(1440,960)})do
 rt.Services.Workspace.CurrentCamera.ViewportSize=size
 for _,field in pairs(inspect.Fields)do assert(field.Value.Size.X.Offset>0 and field.Card.Position.X.Offset>=0)end
end
w:Destroy();assert(rt:CountInputListeners()==0)
for _,signal in ipairs({fruit:GetPropertyChangedSignal('Value'),hum.HealthChanged,players.PlayerAdded,players.PlayerRemoving})do for _,listener in ipairs(signal.Listeners)do assert(not listener[1].Connected)end end
print('PASS full-body player preview, replicated equipment/stats, event updates, unknown fields, bounded row reuse, responsive layout and teardown')
