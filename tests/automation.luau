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

local rs=rt.Services.ReplicatedStorage
local modules=e.Instance.new('Folder',rs);modules.Name='Modules'
local net=e.Instance.new('Folder',modules);net.Name='Net'
local remotes=e.Instance.new('Folder',rs);remotes.Name='Remotes'
for _,name in ipairs({'RE/RegisterAttack','RE/RegisterHit'})do local r=e.Instance.new('RemoteEvent',net);r.Name=name;r.FireServer=function()end end
local comm=e.Instance.new('RemoteFunction',remotes);comm.Name='CommF_';comm.InvokeServer=function()end
local enemyFolder=e.Instance.new('Folder',rt.Services.Workspace);enemyFolder.Name='Enemies'
rt.Services.Workspace.CurrentCamera.CFrame=e.CFrame.new(0,20,0)
rt.Services.Workspace.CurrentCamera.WorldToViewportPoint=function(_,p)return e.Vector3.new(640+p.X,360-p.Y,10),true end
for _,name in ipairs({'fov','tracers'})do
 local m=bridge:Load('modules/combat/'..name..'.lua');m.enable();rt.Services.RunService.RenderStepped:Fire(.04);m.disable()
end
local esp=bridge:Load('modules/esp/esp_pvp.lua');esp.enable();rt.Services.RunService.RenderStepped:Fire(.26);assert(esp.Cache[other]);for _,style in ipairs({'Full boxes','Skeleton','Minimal tags','Overhead labels'})do esp.Style=style;esp.HeadMarker=true;rt.Services.RunService.RenderStepped:Fire(.26);assert(esp.Cache[other].Head and esp.Cache[other].Head.Visible)end;esp.disable();assert(next(esp.Cache)==nil)
print('PASS rebuilt FOV, tracer and player ESP startup/render/stop')
local dungeon=bridge:Load('modules/supplied/dungeon.lua');dungeon.SetWeapon('Melee');dungeon.SetHeight(35)
for i=1,4 do dungeon.SetEnabled(true);dungeon.SetEnabled(false)end
e.advance(.6);dungeon.Destroy()
print('PASS supplied Dungeon controller load and rapid start/stop')
local bounty=bridge:Load('modules/supplied/bounty.lua');assert(type(bounty.Start)=='function'and not bounty.State.Running);bounty.SetOption('MinBounty',2500000);assert(bounty.Settings.MinBounty==2500000);bounty.Notify('Native bounty log test',true);local logs=w:GetAutomationLogs('bounty');assert(logs[#logs].Message=='Native bounty log test');bounty.Destroy()
print('PASS extracted Bounty controller configuration and teardown')
local tiki=bridge:Load('modules/supplied/tiki.lua');assert(type(tiki.SetEnabled)=='function'and not tiki.Config.Enabled);tiki.SetWeapon('Sword');assert(tiki.Config.WeaponType=='Sword');tiki:Destroy()
print('PASS supplied Tiki controller configuration and teardown')
bridge:Destroy();w:Destroy();e.advance(1)
assert(#warnings==0,table.concat(warnings,'\n'))
assert(rt:CountInputListeners()==0)
print('PASS all integrated automation modules leave no owned input listeners')
