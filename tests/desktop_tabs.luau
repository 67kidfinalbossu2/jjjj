local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local ui=rt:Run(fs.readFile('WinterSoul.lua'))
local w=ui:CreateWindow({Images={}})
for i=1,22 do w:CreateTab({Name='Tab '..i})end
e.advance(3.2)
assert(w.Nav.ScrollingEnabled==true and w.Nav.ScrollBarThickness>0 and w.Filter.Name=='All tabs')
-- Direct input on a tab works even when global pointer coordinates cannot identify the strip.
rt.Services.UserInputService.GetMouseLocation=function()return e.Vector2.new(-100,-100)end
local wheel={UserInputType=e.Enum.UserInputType.MouseWheel,Position=e.Vector3.new(0,0,-1)}
w.Pages[1].Button.InputChanged:Fire(wheel);assert(w.Nav.CanvasPosition.X==130)
w.Nav.InputChanged:Fire(wheel);assert(w.Nav.CanvasPosition.X==130,'One wheel event must not be handled twice')
local pointer={UserInputType=e.Enum.UserInputType.MouseButton1,Position=e.Vector3.new(500,120,0)}
w.Pages[2].Button.InputBegan:Fire(pointer)
rt.Services.UserInputService.InputChanged:Fire({UserInputType=e.Enum.UserInputType.MouseMovement,Position=e.Vector3.new(200,120,0)})
assert(w.Nav.CanvasPosition.X==430)
rt.Services.UserInputService.InputEnded:Fire(pointer)
w.Filter.Activated:Fire();assert(w.TabsList.Root.Visible and #w.TabsList.Rows==22)
w.TabsList.Rows[22].Button.Activated:Fire()
assert(w.ActivePage.Name=='Tab 22'and not w.TabsList.Root.Visible and w.Nav.CanvasPosition.X>0)
w:Destroy();assert(rt:CountInputListeners()==0)
-- The existing touch navigation and preferences affordance stay unchanged.
local mobile=Runtime.new();mobile.Services.UserInputService.TouchEnabled=true
local m=mobile:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}})
assert(m.Nav.ScrollingEnabled==false and m.Nav.ScrollBarThickness==0 and m.Filter.Name=='Preferences')
m:Destroy()
print('PASS desktop direct wheel/drag, native scrollbar, all-tabs access and unchanged touch navigation')
