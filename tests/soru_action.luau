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
local target=e.Instance.new('Player',rt.Services.Players);target.Name='AimTarget';target.DisplayName='AimTarget';target.UserId=456
local tc=e.Instance.new('Model',rt.Services.Workspace);tc.Name='Target';target.Character=tc
local tr=e.Instance.new('Part',tc);tr.Name='HumanoidRootPart';tr.Position=e.Vector3.new(100,20,0)
local th=e.Instance.new('Humanoid',tc);th.Health=100;th.MaxHealth=100
rt.Services.Players.GetPlayers=function()return {pl,target}end
local mouseModule=e.Instance.new('ModuleScript',rt.Services.ReplicatedStorage);mouseModule.Name='Mouse'
local nativeMouse={Hit=e.CFrame.new(9,9,9),Target=root};local originalHit=nativeMouse.Hit
e.require=function(o)assert(o==mouseModule);return nativeMouse end
local camera=rt.Services.Workspace.CurrentCamera;camera.CFrame=e.CFrame.new(0,20,30)
camera.WorldToViewportPoint=function()return e.Vector3.new(800,300,10),true end
local scope=rt:Run(fs.readFile('Scope.lua')).new();e.Scope=scope
local m=rt:Run(fs.readFile('modules/soru/soru_controller.lua'))
assert(m.Step()and begins==1 and m.LastStepPath=='Native Soru action')
e.advance(.3);assert(ends==1 and m.GetDiagnostics().MovementObserved)
m.TargetMode='Selected Player';m.SelectedPlayer='AimTarget';m.setAimbot(true)
assert(nativeMouse.Target==tr and nativeMouse.Hit.Position==tr.Position)
local saved=camera.CFrame;assert(m.Step()and begins==2 and m.GetDiagnostics().AimTarget=='Target')
e.advance(.31);assert(ends==2 and camera.CFrame==saved)
th.Health=0;assert(not m.Step()and begins==2 and m.GetDiagnostics().Error:find('No living'))
th.Health=100;m.setAimbot(false);assert(nativeMouse.Hit==originalHit and nativeMouse.Target==root)
assert(m.Step()and begins==3);m.Destroy();assert(ends==3,'Unload must release an active native action immediately')
scope:Destroy();e.advance(.3);assert(ends==3,'Release must occur exactly once')
assert(nativeMouse.Hit==originalHit and getmetatable(nativeMouse)==nil)
print('PASS selected native Mouse Soru aim, camera restoration, missing-target rejection and native Soru action dispatch, movement observation and exactly-once input release')
