local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local S=rt.Services;local me=S.Players.LocalPlayer
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local c=obj('Model','Character',S.Workspace);me.Character=c
local h=obj('Humanoid','Humanoid',c);h.Health=100
local root=obj('Part','HumanoidRootPart',c);root.CFrame=e.CFrame.new();root.CanCollide=true
local bag=obj('Backpack','Backpack',me);local fruit=obj('Tool','Dragon-Dragon',bag);fruit.ToolTip='Blox Fruit'
h.EquipTool=function(_,tool)tool.Parent=c end
local packets=0;local click=obj('RemoteEvent','LeftClickRemote',fruit);click.FireServer=function()packets+=1 end
local enemies=obj('Folder','Enemies',S.Workspace);local function npc(name,x)
 local m=obj('Model',name,enemies);local hum=obj('Humanoid','Humanoid',m);hum.Health=100
 local part=obj('Part','HumanoidRootPart',m);part.CFrame=e.CFrame.new(x,0,0);return m,hum,part
end
local a,ah,ar=npc('Near',10);local b,bh,br=npc('Next',30)
local scope=rt:Run(fs.readFile('Scope.lua')).new();local env=table.clone(e);env.Scope=scope
local api=luau.load(fs.readFile('modules/pvp/dragon_fury.lua'),{environment=env})()
assert(api.CanStart());api.SetEnabled(true)
local function step(n)for _=1,n do e.advance(.1);S.RunService.Heartbeat:Fire(.1)end end
step(6);assert(fruit.Parent==c and packets>0 and api.Status=='Farming Near'and not root.CanCollide)
ah.Health=0;step(3);assert(api.Kills==1 and api.Status=='Farming Next')
local before=packets;c:SetAttribute('Busy',true);step(90);assert(packets==before)
c:SetAttribute('Busy',false);step(3);assert(packets>before and api.Status=='Farming Next')
step(90);assert(api.Status~='Farming Next','A non-damaging NPC must not stall the worker forever')
api.SetEnabled(false);assert(root.CanCollide and not root:FindFirstChild('WinterFuryHold'))
fruit.Name='Kitsune';assert(not api.CanStart()and not pcall(api.SetEnabled,true))
scope:Destroy();local sent=packets;step(3);assert(packets==sent)
print('PASS Dragon-only NPC farming, automatic next NPC, busy gate, damage watchdog and cancellation cleanup')
