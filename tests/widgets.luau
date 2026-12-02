local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local Soul=rt:Run(fs.readFile('WinterSoul.lua'))
local w=Soul:CreateWindow({Images={}});local page=w:CreateTab({Name='Controls'})
local changes=0;local toggle=page:CreateToggle({Name='Test',Flag='Test',Callback=function()changes+=1 end})
local widget=w:CreateWidget({Id='Test',Label='Test',Type='Toggle',Control=toggle})
widget.Pill.Activated:Fire();assert(toggle:Get()and widget.Enabled and changes==1)
toggle:Set(false);assert(not widget.Enabled and changes==2)
local buttonTaps=0;local sourceButton=page:CreateButton({Name='Button action',Callback=function()buttonTaps+=1 end});local linked=w:CreateWidget({Id='Linked',Label='Linked',Type='Action',Control=sourceButton});linked.Pill.Activated:Fire();assert(buttonTaps==1);sourceButton:SetVisible(false);assert(sourceButton.Root.Visible==false)
local taps=0;local button=w:CreateWidget({Id='Tap',Label='Flashstep',Type='Action',Callback=function()taps+=1 end})
button.Pill.Activated:Fire();assert(taps==1)
local begin={UserInputType=e.Enum.UserInputType.Touch,Position=e.Vector3.new(30,110,0)}
button.Pill.InputBegan:Fire(begin);begin.Position=e.Vector3.new(100,150,0);rt.Services.UserInputService.InputChanged:Fire(begin)
rt.Services.UserInputService.InputEnded:Fire(begin);button.Pill.Activated:Fire();assert(taps==1,'Dragging must never execute an action')
w:ClearWidgets();e.advance(3.2)
local before=#w.Gui:GetDescendants();local connections=#w.Connections
for i=1,25 do local instance=w:CreateWidget({Id='Reuse',Label='Reuse'});instance:Destroy()end
assert(#w.Gui:GetDescendants()==before and #w.Connections==connections,'Widget replacement must not retain instances or window connections')
-- Exercise the same imported-widget wiring used by the live UI.
local scope=rt:Run(fs.readFile('Scope.lua')).new();local env=table.clone(e)
env.Scope=scope;env.task=scope.Task;env.WinterSoulWindow=w;env._G={}
local jumps=0;env.RequireModule=function()return {DoSuperJump=function()jumps+=1 end}end
local sources={}
function w:ResolveControl(name)
 if not sources[name]then sources[name]=page:CreateToggle({Name=name})end
 return sources[name]
end
local shared=luau.load(fs.readFile('modules/pvp/extra_widgets.lua'),{environment=env})()
shared.SetSuperJumpWidgetVisible(true);local jump=w.Widgets.SuperJump
jump.Pill.Activated:Fire();jump.Pill.Activated:Fire()
assert(jumps==2 and jump.Pill.Visible and jump.Control==nil,'Super Jump taps must run the action without switching it off')
for _,name in ipairs({'Camlock','DragonM1','FruitFastAttack','Macro','KitOneShot','AimLock'})do
 shared['Set'..name..'WidgetVisible'](true);local item=w.Widgets[name]
 item.Pill.Activated:Fire();assert(item.Control:Get()and item.Pill.Visible)
 item.Pill.Activated:Fire();assert(not item.Control:Get()and item.Pill.Visible,'On/Off widgets must remain available to turn back on')
 shared['Set'..name..'WidgetVisible'](false);assert(not item.Pill.Visible)
end
shared.Destroy();scope:Destroy()
assert(rt:CountInputListeners()==4)
w:Destroy();e.advance(1);assert(rt:CountInputListeners()==0)
print('PASS shared tap/toggle widgets, state synchronization, touch drag isolation, bounded allocation and teardown')
