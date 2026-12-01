local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local Soul=rt:Run(fs.readFile('WinterSoul.lua'))
local player=rt.Services.Players.LocalPlayer
local char=e.Instance.new('Model',rt.Services.Workspace);player.Character=char
local hum=e.Instance.new('Humanoid',char);hum.Name='Humanoid';hum.Health=100
local root=e.Instance.new('Part',char);root.Name='HumanoidRootPart'
local enabled,amount
local changes=0
local function create()
 local w=Soul:CreateWindow({Images={}})
 w:CreateTab({Name='Home',Content=function()end})
 w:CreateTab({Name='Settings',Content=function(page)
  enabled=page:CreateToggle({Name='Remember enabled',Flag='Settings/Enabled',Callback=function()changes+=1 end})
  amount=page:CreateSlider({Name='Amount',Flag='Settings/Amount',Min=1,Max=100,CurrentValue=5})
 end})
 return w
end
local w=create();w:EnableAutoConfig();w:SelectPage('Settings');enabled:Set(true);amount:Set(77);w:SetTheme('Light');e.advance(.7)
local path='WinterSoul/config-123-2.json'
assert(rt.Files[path]and rt.Writes[path]==1,'Autosave must debounce a burst of edits into one write')
local writes=rt.Writes[path]
amount:Set(88)
-- Immediate re-execution flushes the latest values before tearing down the old window.
local nextWindow=create();assert(rt.Writes[path]==writes+1)
assert(nextWindow:GetDiagnostics().BuiltPages==1)
nextWindow:EnableAutoConfig();e.advance(.02)
assert(nextWindow.ConfigReady and enabled:Get()and amount:Get()==88 and nextWindow.Theme=='Light')
assert(changes==2,'Restoring a saved enabled toggle must invoke its actual callback once')
nextWindow:Destroy();assert(rt:CountInputListeners()==0)
print('PASS automatic debounce, unload flush, lazy-page restoration and saved enabled callbacks')
-- Dragon target is a toggle opening an external list, matching Dragon poses.
local rt2=Runtime.new();local f=rt2.Env;local players=rt2.Services.Players
local alice=f.Instance.new('Player',players);alice.Name='Alice'
local bob=f.Instance.new('Player',players);bob.Name='Bob'
local list={players.LocalPlayer,bob,alice};players.GetPlayers=function()return list end
local backendTarget
local fake={Values={},Register=function()end,Destroy=function()end,Load=function(_,path)
 assert(path=='modules/supplied/dragon.lua');return {Select=function(name)backendTarget=name end}
end}
local w2=rt2:Run(fs.readFile('Monody.lua'))(rt2:Run(fs.readFile('WinterSoul.lua')),{Rain='rain',Room='room',Night='night'},rt2:Run(fs.readFile('MonodyCatalog.lua')),function()return fake end)
local features=rt2:Run(fs.readFile('FeatureRuntime.lua'))(fake,w2,{})
fake.Dispatch=function(_,tab,item,value)return features:Invoke(tab,item,value)end
local target=w2:ResolveControl('Dragon target');local selected=w2:ResolveControl('Dragon selected player')
assert(target.Kind=='Toggle'and selected:Get()=='None'and not selected.Root.Visible)
target:Set(true)
local panel=w2.FloatingLists.DragonTargets
assert(panel.Root.Parent==w2.Gui and panel.Root.Visible and #panel.Rows==3)
assert(panel.Rows[1].Value=='None'and panel.Rows[2].Value=='Alice'and panel.Rows[3].Value=='Bob')
panel.Rows[3].Button.Activated:Fire();assert(selected:Get()=='Bob'and backendTarget=='Bob')
players.PlayerRemoving:Fire(bob);assert(selected:Get()=='None'and backendTarget=='None'and not panel.Rows[3].Button.Visible)
local clara=f.Instance.new('Player',players);clara.Name='Clara';list={players.LocalPlayer,alice,clara};players.PlayerAdded:Fire(clara)
assert(#panel.Rows==3 and panel.Rows[3].Value=='Clara','Player rows must be reused')
panel.Rows[3].Button.Activated:Fire();assert(selected:Get()=='Clara'and backendTarget=='Clara','Reused rows must select their current player')
panel.Root:FindFirstChild('Close list',true).Activated:Fire();assert(not target:Get()and not panel.Root.Visible and selected:Get()=='Clara')
local legacy={Flags={['OpStuff/Dragon target']='Alice'}};w2.Options.MigrateConfig(legacy)
assert(legacy.Flags['OpStuff/Dragon target']==true and legacy.Flags['OpStuff/Dragon selected player']=='Alice')
w2:Destroy();assert(rt2:CountInputListeners()==0)
for _,event in ipairs({players.PlayerAdded,players.PlayerRemoving})do for _,listener in ipairs(event.Listeners)do assert(not listener[1].Connected)end end
print('PASS Dragon external toggle/list, reused live player rows, selection, close, profile migration and cleanup')
-- Explicit teleport resume runs after automatic profile restoration.
local rt3=Runtime.new();local g=rt3.Env;local soul=rt3:Run(fs.readFile('WinterSoul.lua'))
local ch=g.Instance.new('Model',rt3.Services.Workspace);rt3.Services.Players.LocalPlayer.Character=ch
local h=g.Instance.new('Humanoid',ch);h.Name='Humanoid';local r=g.Instance.new('Part',ch);r.Name='HumanoidRootPart'
local first=soul:CreateWindow({Images={}});local p=first:CreateTab({Name='Home'})
local off=p:CreateToggle({Name='Run',Flag='Run',CurrentValue=false});assert(first:SaveConfig());first:Destroy()
local second=soul:CreateWindow({Images={}});local pg=second:CreateTab({Name='Home'})
local resumed=pg:CreateToggle({Name='Run',Flag='Run',CurrentValue=false})
second:EnableAutoConfig(function()resumed:Set(true)end);g.advance(.1)
assert(resumed:Get(),'Explicit teleport resume must win over an older disabled saved state')
second:Destroy()
print('PASS explicit teleport resume is applied after saved profile restoration')
