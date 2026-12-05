local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local Soul=rt:Run(fs.readFile('WinterSoul.lua'))
local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'));local by={}
for _,tab in ipairs(catalog)do by[tab.Id]=tab;for _,c in ipairs(tab.Controls)do
 assert(c.Name~='Silent Aim Lock'and c.Name~='Silent Aim Lock Floating Widget'and c.Name~='Saishi Sword One Shot')
end end
assert(#by.Developers.Controls==4)
local w=rt:Run(fs.readFile('Monody.lua'))(Soul,{},catalog,nil,{Preview=true})
w:SelectPage('Config');w:SetDimensions(720,540);assert(w.Width==720 and w.Height==540)
assert(w:SaveConfig());w:Destroy()
local nextWindow=Soul:CreateWindow({Images={}})
assert(nextWindow.Width==720 and nextWindow.Height==540,'Saved dimensions must apply before entrance')
for _,size in ipairs({e.Vector2.new(320,700),e.Vector2.new(844,390),e.Vector2.new(1440,960)})do
 rt.Services.Workspace.CurrentCamera.ViewportSize=size;nextWindow:_layout()
 assert(nextWindow.Width<=size.X and nextWindow.Height<=size.Y)
end
nextWindow:SetDimensions(nil,nil);assert(nextWindow:SaveConfig());nextWindow:Destroy()
local last=Soul:CreateWindow({Images={}});assert(not last.PreferredWidth and not last.PreferredHeight)
rt.Services.Workspace.CurrentCamera.ViewportSize=e.Vector2.new(844,390);last:SetDimensions(720,320)
assert(last.Height==320,'Short desktop viewports must respect an explicit height')
rt.Services.Workspace.CurrentCamera.ViewportSize=e.Vector2.new(1440,960)
local n=45;local items={};for i=1,30 do items[i]='Pose '..i end
local panel=last:CreateFloatingList({Id='Pose',Name='Dragon poses',Width=268,Height=448,Items=items,Sliders={{Name='Size',Min=10,Max=500,Get=function()return n end,Set=function(v)n=v end}}})
assert(panel.Root.Size.X.Offset==268 and panel.Root.Size.Y.Offset==448)
local track=panel.Sliders[1].Track
local touch={UserInputType=e.Enum.UserInputType.Touch,Position=e.Vector3.new(track.AbsolutePosition.X+track.AbsoluteSize.X,track.AbsolutePosition.Y,0)}
panel.Root:FindFirstChild('Adjust_Size',true).InputBegan:Fire(touch);assert(n==500)
panel:SetVisible(false);assert(not last.SliderDrag)
last:Destroy();assert(rt:CountInputListeners()==0)
-- Exercise the original pose override with its actual size and speed parameters.
local rs=rt.Services.ReplicatedStorage;e.game.ReplicatedStorage=rs
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local effect=obj('Folder','EffectContainer',rs);local dragon=obj('Folder','Dragon2',effect);local eastern=obj('Folder','TransformedEastern',dragon);local module=obj('ModuleScript','DragonMoverClass',eastern)
local native={getTrailingBonePositions=function()return {'original'}end};e.require=function(m)assert(m==module);return native end
local char=obj('Model','Character',rt.Services.Workspace);rt.Services.Players.LocalPlayer.Character=char
local root=obj('Part','HumanoidRootPart',char);root.CFrame=e.CFrame.new()
local scope=rt:Run(fs.readFile('Scope.lua')).new();local env=table.clone(e);env.Scope=scope;env.task=scope.Task
local pose=luau.load(fs.readFile('modules/supplied/dragon_pose.lua'),{environment=env})()
pose.SetEnabled(true);pose.Select('Ring');pose.SetSize(100);pose.SetSpeed(0)
rt.Services.RunService.Heartbeat:Fire();local bones=e._G.__DPoseBones;assert(#bones==30 and math.abs((bones[1]-root.Position).Magnitude-140)<.01)
e.advance(2);rt.Services.RunService.Heartbeat:Fire();assert((e._G.__DPoseBones[1]-bones[1]).Magnitude<.001)
pose.SetSpeed(2);rt.Services.RunService.Heartbeat:Fire();assert((e._G.__DPoseBones[1]-bones[1]).Magnitude>10)
pose.SetEnabled(false);assert(not e._G.__DPoseBones);pose.Destroy();scope:Destroy()
print('PASS compact pose sliders, native size/speed, removed controls, saved window dimensions and viewport bounds')
-- Developer tools are explicit actions, never profile callbacks or startup downloads.
local w2=Soul:CreateWindow({Images={}});local calls={};local started=0
e.game.HttpGet=function(_,url)calls[#calls+1]=url;return 'return 1'end
local tools=fs.readFile('DeveloperTools.lua')
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w2,{Folder='.',Read=function(path)
 if path=='./DeveloperTools.lua'then return tools end
 assert(path=='./tools/CopyUITool.lua');calls[#calls+1]=path;return 'return 1'
end,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),
Compile=function(source,name,env)
 if name=='WinterSoulDeveloperTools'then return luau.load(source,{environment=e})end
 return function()started+=1;return 1 end
end})
assert(#calls==0 and started==0)
for _,name in ipairs({'Copy UI Tool','Dex','Cobalt','Infinite Yield'})do assert(bridge:RunDeveloper(name)==1)end
assert(#calls==4 and started==4 and not pcall(bridge.RunDeveloper,bridge,'Unknown'))
bridge:Destroy();w2:Destroy();assert(rt:CountInputListeners()==0)
print('PASS developer tools load only through explicit validated actions')
