local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local pl=rt.Services.Players.LocalPlayer
local ch=e.Instance.new('Model',rt.Services.Workspace);pl.Character=ch
local hum=e.Instance.new('Humanoid',ch);hum.Name='Humanoid';hum.Health=100
local root=e.Instance.new('Part',ch);root.Name='HumanoidRootPart';root.Position=e.Vector3.new(0,20,0)
pl.GetMouse=function()return {}end
local script=e.Instance.new('LocalScript',ch);script.Name='Soru'
local begins,ends=0,0
local cas=function(name,state,input)
 assert(name=='BoundActionSoru'and input.KeyCode==e.Enum.KeyCode.R and typeof(input.Position)=='Vector3')
 if state==e.Enum.UserInputState.Begin then begins+=1;root.Position+=e.Vector3.new(0,0,-15)else ends+=1 end
end
local unrelated=function()error('Unrelated closures must never run')end
local originalDebug=debug
local nativeDebug=setmetatable({info=function(fn,key)if fn==cas and key=='n' then return 'handleAction'end;return originalDebug.info(fn,key)end},{__index=debug})
e.debug=nativeDebug;e.getfenv=function(fn)if fn==cas then return {script=script}else return {}end end
e.getgc=function()return {unrelated,cas}end;e.getconnections=function()return {}end
rt.Services.ContextActionService=e.Instance.new('ContextActionService')
rt.Services.ContextActionService.GetAllBoundActionInfo=function()return {BoundActionSoru={}}end
local scope=rt:Run(fs.readFile('Scope.lua')).new();e.Scope=scope
local m=rt:Run(fs.readFile('modules/soru/soru_controller.lua'))
assert(m.Step()and begins==1 and m.LastStepPath=='Native Soru action')
e.advance(.3);assert(ends==1 and m.GetDiagnostics().MovementObserved)
assert(m.Step()and begins==2);m.Destroy();assert(ends==2,'Unload must release an active native action immediately')
scope:Destroy();e.advance(.3);assert(ends==2,'Release must occur exactly once')
print('PASS native Soru action dispatch, movement observation and exactly-once input release')
