-- Exercise the actual remote-loader path, including its default compiler bridge.
local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local environments={};local requests={}
e.getfenv=function()return e end
e.loadstring=function(source,name)
 local fn;fn=function()local env=table.clone(e);for key,value in pairs(environments[fn]or {})do env[key]=value end;return luau.load(source,{debugName=name or 'loaded',environment=env})()end
 return fn
end
e.setfenv=function(fn,env)environments[fn]=env;return fn end
e.getcustomasset=function(path)assert(rt.Files[path]);return path end
local fixtures={}
for _,path in ipairs({'App.lua','Modes.lua','Session.lua','Launcher.lua','modes/pvp.lua','Loader.lua','WinterSoul.lua','Monody.lua','MonodyRuntime.lua','MonodyCatalog.lua','Scope.lua','Capture.lua','ModuleInfo.lua','FeatureRuntime.lua','modules/ui/entrance.lua','modules/ui/controls_hud.lua','assets/rain.png','assets/room.png','assets/night.png','assets/home-portrait.png','assets/snowflake-icon.png','assets/intro/winter-intro.bin'})do fixtures[path]=fs.readFile(path)end
local release=assert(fixtures['Loader.lua']:match('local release = "([%x]+)"'))
e.game.HttpGet=function(_,url)
 local path=assert(url:match('/'..release..'/(.+)$'));requests[path]=(requests[path]or 0)+1
 if path=='modules/ui/controls_hud.lua'and requests[path]<3 then error('Temporary network failure')end
 if path=='modules/ui/controls_hud.lua'and e.FailHUD then error('Connection unavailable')end
 return assert(fixtures[path],'Unexpected download '..path)
end
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local player=rt.Services.Players.LocalPlayer;local gui=player:FindFirstChildOfClass('PlayerGui')
local main=obj('ScreenGui','Main',gui);local skills=obj('Frame','Skills',main)
skills.Position=e.UDim2.fromOffset(500,200);skills.AbsolutePosition=e.Vector2.new(500,200);skills.AbsoluteSize=e.Vector2.new(200,250)
local z=obj('TextButton','Z',skills);z.Position=e.UDim2.fromOffset(10,20);z.AbsolutePosition=e.Vector2.new(510,220);z.AbsoluteSize=e.Vector2.new(100,40)
local default=z.Position
e._G.WinterSoulConfig={Mode='pvp'}
local w=rt:Run(fs.readFile('Loader.lua'));e.advance(3.2)
local edit=w:ResolveControl('Unlock Dragging (Edit Controls)')
assert(not requests['modules/ui/controls_hud.lua'],'Building HUD must not download the feature eagerly')
e.task.spawn(function()edit:Set(true)end);e.advance(.61)
local module=w.MonodyRuntime.Modules['modules/ui/controls_hud.lua'].Value
assert(requests['modules/ui/controls_hud.lua']==3 and module.IsEditing and w.Minimized)
assert(not requests['factories/HUD.lua'],'HUD actions use the direct native bridge')
assert(module.EditOverlayGui.DisplayOrder>w.Gui.DisplayOrder and #module.Overlays==2)
local function drag(dx,dy)
 local overlay=assert(module.EditOverlayGui:FindFirstChild('Overlay_Z'))
 local touch={UserInputType=e.Enum.UserInputType.Touch,Position=e.Vector3.new(510,220,0)}
 overlay.InputBegan:Fire(touch);touch.Position=e.Vector3.new(510+dx,220+dy,0)
 rt.Services.UserInputService.InputChanged:Fire(touch);rt.Services.UserInputService.InputEnded:Fire(touch)
end
drag(30,40);assert(z.Position==e.UDim2.fromOffset(40,60))
module.EditTopBanner:FindFirstChild('DoneBtn').MouseButton1Click:Fire()
assert(not module.IsEditing and not edit:Get()and not w.Minimized and #module.Overlays==0)
assert(rt.Files['WinterSoul_controls_layout.json'])
local saved=z.Position
edit:Set(true);drag(10,10);w:ResolveControl('Discard Changes').Options.Callback()
assert(z.Position==saved and not module.IsEditing and not w.Minimized,'Discard must return to the last saved edit, not the initial default')
edit:Set(true);drag(15,15);w:ResolveControl('Reset to Default Layout').Options.Callback()
assert(z.Position==default and not module.IsEditing and #module.Overlays==0 and not edit:Get())
local lock=w:ResolveControl('Lock Widgets & Toggles');lock:Set(true);assert(w.WidgetsLocked);lock:Set(false);assert(not w.WidgetsLocked)
w:Destroy();e.advance(5);assert(rt:CountInputListeners()==0)
print('PASS real loader/compiler HUD path, transient download retries, visible editing, touch drag, save/discard/reset, widget lock and cleanup')
-- A completely failed lazy download remains uncached and can be retried later.
local again=rt:Run(fs.readFile('Loader.lua'));e.advance(3.2);requests['modules/ui/controls_hud.lua']=0;e.FailHUD=true
local retry=again:ResolveControl('Unlock Dragging (Edit Controls)')
e.task.spawn(function()retry:Set(true)end);e.advance(.61)
assert(not retry:Get()and not again.Minimized and not again.MonodyRuntime.Modules['modules/ui/controls_hud.lua'])
e.FailHUD=false;e.task.spawn(function()retry:Set(true)end);e.advance(.01)
assert(retry:Get()and again.MonodyRuntime.Modules['modules/ui/controls_hud.lua'].Value.IsEditing)
again:Destroy();e.advance(5);assert(rt:CountInputListeners()==0)
print('PASS failed download rolls back toggle and leaves the feature retryable')

local closed=rt:Run(fs.readFile('Loader.lua'));e.advance(3.2)
requests['modules/ui/controls_hud.lua']=0
local closing=closed:ResolveControl('Unlock Dragging (Edit Controls)')
e.task.spawn(function()closing:Set(true)end)
closed:Destroy();e.advance(2)
assert(not closed.MonodyRuntime.Modules['modules/ui/controls_hud.lua']and rt:CountInputListeners()==0)
print('PASS closing during a pending download cannot create a late HUD module')
