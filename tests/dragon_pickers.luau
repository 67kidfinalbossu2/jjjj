local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'))
local state={Enabled=false,Pose='Ring',Size=45,Speed=1.5};local straight=false;local selected='None'
local pose={Names={'Ring','Spiral'},GetState=function()return state end,IsEnabled=function()return state.Enabled end,SetEnabled=function(on)state.Enabled=on end,Select=function(n)state.Pose=n end,SetSize=function(n)state.Size=n end,SetSpeed=function(n)state.Speed=n end}
local dragon={SetEnabled=function(on)straight=on end,Select=function(n)selected=n end}
local backend={Modules={},Globals={},Values={},Register=function()end,Destroy=function()end,Load=function(_,path)
 if path=='modules/supplied/dragon_pose.lua'then return pose end
 assert(path=='modules/supplied/dragon.lua');return dragon
end}
local w=rt:Run(fs.readFile('Monody.lua'))(rt:Run(fs.readFile('WinterSoul.lua')),{},catalog,function()return backend end)
local features=rt:Run(fs.readFile('FeatureRuntime.lua'))(backend,w,{})
backend.Dispatch=function(_,tab,item,value)return features:Invoke(tab,item,value)end
local toggle=w:ResolveControl('Dragon pose');toggle:Set(true);local panel=w.FloatingLists.DragonPoses
assert(state.Enabled and panel.Root.Visible)
panel.Root:FindFirstChild('Close list',true).Activated:Fire();assert(state.Enabled and toggle:Get()and not panel.Root.Visible)
w:ResolveControl('Show pose picker').Root:FindFirstChild('Button_Show pose picker').Activated:Fire();assert(panel.Root.Visible and w.FloatingLists.DragonPoses==panel)
toggle:Set(false);assert(not state.Enabled)
local target=w:ResolveControl('Dragon target');local effect=w:ResolveControl('Straight dragon');effect:Set(true)
local who=e.Instance.new('Player',rt.Services.Players);who.Name='Target';rt.Services.Players.GetPlayers=function()return {rt.Services.Players.LocalPlayer,who}end
target:Set(true);local list=w.FloatingLists.DragonTargets;list.Rows[2].Button.Activated:Fire();assert(selected=='Target')
list.Root:FindFirstChild('Close list',true).Activated:Fire();assert(straight and effect:Get()and selected=='Target'and not list.Root.Visible)
target:Set(true);assert(list.Root.Visible);w:Destroy();assert(rt:CountInputListeners()==0)
print('PASS Dragon picker hide/reopen does not disable poses, straight Dragon or selected username')
