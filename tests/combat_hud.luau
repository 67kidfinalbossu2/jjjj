local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;e.tick=e.os.clock
local function obj(kind,name,parent)local o=e.Instance.new(kind,parent);o.Name=name;return o end
local me=rt.Services.Players.LocalPlayer;local char=obj('Model','Character',rt.Services.Workspace);me.Character=char
local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.Sit=false
local remotes=obj('Folder','Remotes',rt.Services.ReplicatedStorage);local comm=obj('RemoteEvent','CommE',remotes)
local incoming=obj('BindableEvent','Incoming');comm.OnClientEvent=incoming.Event
local requests=0;comm.FireServer=function(_,kind)if kind=='ActivateAbility'then requests+=1 end end
local Scope=rt:Run(fs.readFile('Scope.lua'));local scope=Scope.new();e.Scope=scope
local auto=rt:Run(fs.readFile('modules/pvp/auto_combat.lua'))
auto.SetAutoV3(true);e.advance(3);assert(requests==0,'Nearby/idle is not confirmed combat')
incoming:Fire('InCombat',true);e.advance(1.3);assert(requests==1)
incoming:Fire('InCombat',false);e.advance(3);assert(requests==1,'Combat ending must stop V3')
char:SetAttribute('InCombat',true);e.advance(1.3);assert(requests==2)
char:SetAttribute('InCombat',false);e.advance(3);assert(requests==2,'A native false combat attribute must override stale event state')
auto.ResetAll();scope:Destroy()
local pg=me:FindFirstChildOfClass('PlayerGui');local main=obj('ScreenGui','Main',pg);main.Enabled=true
local disabled=obj('ScreenGui','InitiallyDisabled',pg);disabled.Enabled=false
local owned=obj('ScreenGui','WinterSoul',pg);owned.Enabled=true;owned:SetAttribute('WinterSoulOwned',true)
local a,b=Scope.new(),Scope.new();a:HideGui(main);b:HideGui(main);a:HideGui(disabled);a:HideGui(owned)
assert(not main.Enabled and owned.Enabled);a:ReleaseGuis();assert(not main.Enabled and not disabled.Enabled)
b:Destroy();assert(main.Enabled,'The last cinematic must restore the original game HUD')
a:HideGui(main);a:Destroy();assert(main.Enabled,'Early destruction must also release HUD ownership')
print('PASS combat-only V3, stop/native signal precedence, overlapping cinematic HUD ownership, initial states and early cleanup')
