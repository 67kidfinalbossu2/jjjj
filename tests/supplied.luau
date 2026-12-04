local Runtime=require('./runtime')
local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env
local warnings={};e.warn=function(text)warnings[#warnings+1]=tostring(text)end
local soul=rt:Run(fs.readFile('WinterSoul.lua'));local w=soul:CreateWindow({Images={}});e.advance(3.2)
e.game.IsLoaded=function()return true end;e.tick=e.os.clock
local player=rt.Services.Players.LocalPlayer
local char=e.Instance.new('Model',rt.Services.Workspace);char.Name=player.Name;player.Character=char
local hum=e.Instance.new('Humanoid',char);hum.Name='Humanoid';hum.Health=100;hum.MaxHealth=100
hum.GetState=function()return e.Enum.HumanoidStateType.Running end;hum.SetStateEnabled=function()end;hum.ChangeState=function()end
local root=e.Instance.new('Part',char);root.Name='HumanoidRootPart';root.Position=e.Vector3.new(0,20,0);root.CFrame=e.CFrame.new(root.Position)
local backpack=e.Instance.new('Backpack',player);backpack.Name='Backpack';hum.EquipTool=function(_,tool)tool.Parent=char end
local other=e.Instance.new('Player');other.Name='Target';other.DisplayName='Target'
local target=e.Instance.new('Model',rt.Services.Workspace);target.Name='Target';other.Character=target
local th=e.Instance.new('Humanoid',target);th.Health=100;th.MaxHealth=100
local tr=e.Instance.new('Part',target);tr.Name='HumanoidRootPart';tr.Position=e.Vector3.new(10,20,0)
rt.Services.Players.GetPlayers=function()return {player,other}end
rt.Services.Players.FindFirstChild=function(_,name)if name=='Target'then return other end end
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{
 Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),
 Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end,
})
local function count(s)local n=0;for _,listener in ipairs(s.Listeners)do if listener[1].Connected then n+=1 end end;return n end
local fruit=e.Instance.new('Tool',char);fruit.Name='Pain-Pain';fruit.ToolTip='Blox Fruit'
local remote=e.Instance.new('RemoteEvent',fruit);remote.Name='LeftClickRemote';local packets={}
remote.FireServer=function(_,...)packets[#packets+1]=table.pack(...)end
local pain=bridge:Load('modules/supplied/pain.lua');assert(not pain.Enabled and count(rt.Services.RunService.Heartbeat)==0)
pain.Start();rt.Services.RunService.Heartbeat:Fire(.016)
assert(#packets==2 and packets[1][1]==e.Vector3.new(9e30,9e30,9e30)and packets[1][2]==4 and packets[1][3]==false)
assert(packets[2][1]==e.Vector3.new(1,0,0)and packets[2][2]==1 and packets[2][3]==true)
rt.Services.RunService.Heartbeat:Fire(.016);assert(#packets==2,'Pain cooldown must prevent duplicate packets')
e.advance(.19);rt.Services.RunService.Heartbeat:Fire(.016);assert(#packets==4 and packets[4][2]==2)
pain.Stop();assert(count(rt.Services.RunService.Heartbeat)==0)
print('PASS supplied Pain packet order, combo, cooldown, default-off and stop')
local inputEvents={};rt.Services.VirtualInputManager=e.Instance.new('VirtualInputManager');rt.Services.VirtualInputManager.SendKeyEvent=function(_,down,key)inputEvents[#inputEvents+1]={Down=down,Key=key,At=e.os.clock()}end
local gravityFruit=e.Instance.new('Tool',char);gravityFruit.Name='Gravity-Gravity'
local flight,nativePackets=require('./gravity_fixture')(e,gravityFruit,hum,root)
local gravity=bridge:Load('modules/supplied/gravity.lua');assert(not gravity.Config.TpEnabled and gravity.Config.FCooldown==4)
other.Parent=rt.Services.Players
tr.Position=e.Vector3.new(1000,20,0);gravity.SetMode('Player');gravity.SelectPlayer('Target');gravity.SetEnabled(true)
for _=1,15 do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05)end
assert(#nativePackets>=2 and nativePackets[1][2]==true and nativePackets[2].n==2)
assert(#inputEvents==0,'Native Gravity must not use synthetic F hold timings')
assert(not flight.Value and not gravity.GetStatus().Busy)
local starts=#nativePackets;tr.Position=e.Vector3.new(2000,20,0)
for _=1,15 do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05)end
assert(#nativePackets==starts,'Gravity cannot reactivate during native recovery')
gravity.Destroy();e.advance(.1);assert(not gravity.IsEnabled())
print('PASS native Gravity payloads, flight exit, recovery delay and stop')
local oldRequire=e.require;local mover={getTrailingBonePositions=function()return {}end}
e.game.ReplicatedStorage=rt.Services.ReplicatedStorage
local fx=e.Instance.new('Folder',rt.Services.ReplicatedStorage);fx.Name='EffectContainer'
local d=e.Instance.new('Folder',fx);d.Name='Dragon2';local eastern=e.Instance.new('Folder',d);eastern.Name='TransformedEastern';local module=e.Instance.new('ModuleScript',eastern);module.Name='DragonMoverClass'
e.require=function(object)if object==module then return mover else return oldRequire(object)end end
local pose=bridge:Load('modules/supplied/dragon_pose.lua');pose.SetEnabled(true);rt.Services.RunService.Heartbeat:Fire(.016)
assert(bridge.Globals.__DPoseBones and #bridge.Globals.__DPoseBones==30)
pose.Select('Heart');pose.SetSize(55);rt.Services.RunService.Heartbeat:Fire(.016);assert(#bridge.Globals.__DPoseBones==30)
pose.Destroy();assert(bridge.Globals.__DPoseBones==nil)
print('PASS supplied Dragon pose formulas produce 30 bones and cleanly stop')
bridge:Destroy();assert(#mover.getTrailingBonePositions()==0,'Original Dragon mover must be restored before globals are cleared');w:Destroy();e.advance(.2)
assert(#warnings==0,table.concat(warnings,'\n'))
assert(rt:CountInputListeners()==0 and count(rt.Services.RunService.Heartbeat)==0)
print('PASS supplied feature teardown leaves no owned input/heartbeat listeners')
