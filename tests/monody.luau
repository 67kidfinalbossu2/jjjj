local Runtime=require('./runtime')
local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new()
local Soul=rt:Run(fs.readFile('WinterSoul.lua'))
local create=rt:Run(fs.readFile('Monody.lua'))
local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'))
local w=create(Soul,{Rain='rain',Room='room',Night='night'},catalog,nil,{Preview=true})
rt.Env.advance(3.2)
assert(#w.Pages==27 and w:GetDiagnostics().BuiltPages==1)
for _,page in ipairs(w.Pages) do w:SelectPage(page.Name);rt.Env.advance(.5) end
local d=w:GetDiagnostics();assert(d.BuiltPages==27)
print('All Monody tabs construct:',#w.Pages,'controls:',#w.Controls,'instances:',d.Instances)
assert(rt:CountInputListeners()==4)
w:Destroy();assert(rt:CountInputListeners()==0)
local w2=Soul:CreateWindow({Images={}})
local scopeClass=rt:Run(fs.readFile('Scope.lua'))
local createRuntime=rt:Run(fs.readFile('MonodyRuntime.lua'))
local bridge=createRuntime(w2,{Folder='.',Read=fs.readFile,Scope=scopeClass,Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),BaseEnvironment=rt.Env,Compile=function(source,name,env) local merged=table.clone(rt.Env);for key,value in pairs(env) do merged[key]=value end;return luau.load(source,{debugName=name,environment=merged}) end})
local failures=0
local beforeCapture=#w2.Gui:GetDescendants()
for _,id in ipairs({'Aimbot','PvP','Macro','Soru','Esp','Players','Dungeon','Teleport','HUD','Skins','Music','Visuals','Keybinds','Config','WaifuAI','FFlags'}) do
 local ok,result=pcall(function() return bridge:Page(id) end)
 if not ok then failures+=1;print('CAPTURE FAIL',id,result)
 else local n=0;for _ in pairs(result.Handlers) do n+=1 end;assert(n>0,'No callbacks captured for '..id);print('CAPTURE',id,n) end
end
assert(failures==0,'Callback capture failed')
assert(#w2.Gui:GetDescendants()==beforeCapture,'Legacy UI should not create renderable Instances')
local ok,err=pcall(function()
 bridge:Dispatch({Id='PvP'},{Name='WalkSpeed Value'},200)
 local movement=bridge:Load('modules/mobility/movement_engine.lua')
 assert(movement.WalkSpeedValue==200)
 bridge:Dispatch({Id='Skins'},{Name='Skin Preset Catalog'},'Silver')
 print('DISPATCH movement value and skin selection passed')
end)
assert(ok,err)
rt.Services.Players.LocalPlayer.Character=nil
for _=1,5 do
 bridge:Dispatch({Id='Dungeon'},{Kind='Toggle',Name='Start Auto Dungeon'},true)
 bridge:Dispatch({Id='Dungeon'},{Kind='Toggle',Name='Start Auto Dungeon'},false)
end
rt.Env.advance(3.2)
local pending=0;for _ in pairs(bridge.Pages.Dungeon.Scope.Threads) do pending+=1 end
assert(pending==0,'Stopped dungeon workers must settle instead of polling')
print('DISPATCH dungeon rapid start/stop settles with no remaining workers')
bridge:Destroy();w2:Destroy();assert(rt:CountInputListeners()==0)
print('Monody UI lifecycle passed')
