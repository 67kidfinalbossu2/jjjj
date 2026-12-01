local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}})
e.advance(3.2)
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Asset=function()return 'test-atlas'end,Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
local m=bridge:Load('modules/ai/mika.lua')
local pet=m.Spawn({Parent=w.Gui,AutoTalk=false,AutoGestures=false,CombatReactions=false,FollowMouse=false})
assert(pet.Rig.ClassName=='CanvasGroup'and pet.Rig.ClipsDescendants)
assert(pet.Sprite.Size==e.UDim2.fromScale(4,4)and pet.Sprite.ImageRectSize==e.Vector2.zero and pet.Sprite.ImageRectOffset==e.Vector2.zero)
for mood,frame in pairs({idle=5,happy=11,love=11,wave=12,think=13,sleep=14,angry=15,surprised=16})do
 pet:Express(mood,10);e.advance(.2);rt.Services.RunService.RenderStepped:Fire(.06)
 assert(pet.CurrentFrame==frame,mood..' selects the wrong frame')
 local index=frame-1;local position=pet.Sprite.Position
 assert(position.X.Scale==-(index%4)and position.Y.Scale==-math.floor(index/4))
 -- The viewport maps to exactly one cell at every runtime texture resolution.
 for _,pixels in ipairs({512,1024,1254})do
  local left=-position.X.Scale*pixels/4;local top=-position.Y.Scale*pixels/4
  assert(left>=0 and top>=0 and left+pixels/4<=pixels and top+pixels/4<=pixels)
 end
end
pet:SetSize(50);assert(pet.Sprite.Size==e.UDim2.fromScale(4,4));pet:SetSize(240);assert(pet.Sprite.Size==e.UDim2.fromScale(4,4))
pet:Destroy();bridge:Destroy();w:Destroy();e.advance(1)
assert(rt:CountInputListeners()==0)
for _,listener in ipairs(rt.Services.RunService.RenderStepped.Listeners)do assert(not listener[1].Connected)end
print('PASS actual companion expressions, resolution-independent single-cell sampling, resize and teardown')
