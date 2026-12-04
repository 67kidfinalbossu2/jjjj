local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;rt.Services.UserInputService.TouchEnabled=true
local camera=rt.Services.Workspace.CurrentCamera;camera.ViewportSize=e.Vector2.new(390,844)
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}})
local items={};for i=1,40 do items[i]='Pose '..i end
local panel=w:CreateFloatingList({Id='MobilePoses',Items=items,Name='Poses'})
for _,size in ipairs({e.Vector2.new(390,844),e.Vector2.new(844,390),e.Vector2.new(320,700)})do
 camera.ViewportSize=size;panel:Layout()
 local root=panel.Root;assert(root.Size.X.Offset<=228 and root.Size.Y.Offset<=320)
 assert(root.Position.X.Offset>=8 and root.Position.Y.Offset>=0)
 assert(root.Position.X.Offset+root.Size.X.Offset<=size.X and root.Position.Y.Offset+root.Size.Y.Offset<=size.Y)
 local header=root:FindFirstChild('ListHeader');local close=header:FindFirstChild('Close list')
 assert(close.Position.X.Offset+close.Size.X.Offset<=root.Size.X.Offset)
 local origin=root.Position;local touch={UserInputType=e.Enum.UserInputType.Touch,Position=e.Vector3.new(origin.X.Offset+20,origin.Y.Offset+20,0)}
 header.InputBegan:Fire(touch);touch.Position=touch.Position-e.Vector3.new(10,10,0)
 rt.Services.UserInputService.InputChanged:Fire(touch);rt.Services.UserInputService.InputEnded:Fire(touch)
 assert(root.Position.Y.Offset<=origin.Y.Offset,'Compact lists must keep touch dragging')
end
panel:SetVisible(false);assert(not panel.Root.Visible);panel:SetVisible(true)
w:Destroy();assert(rt:CountInputListeners()==0)
print('PASS compact mobile pose/player lists, portrait/landscape bounds, close placement, touch dragging and teardown')
