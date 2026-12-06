local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local S=rt.Services;local p=S.Players.LocalPlayer
local function obj(k,n,parent)local v=e.Instance.new(k,parent);v.Name=n;return v end
local c=obj('Model','Character',S.Workspace);p.Character=c;local hum=obj('Humanoid','Humanoid',c);hum.Health=100
local root=obj('Part','HumanoidRootPart',c);root.CFrame=e.CFrame.new(0,20,0)
local fruit=obj('Tool','Dragon-Dragon',c);fruit.ToolTip='Blox Fruit';fruit.Activate=function()error('Native click should be preferred')end
local folder=obj('Folder','Enemies',S.Workspace);local npc=obj('Model','Enemy',folder);local h=obj('Humanoid','Humanoid',npc);h.Health=100;h.MaxHealth=100
local nr=obj('Part','HumanoidRootPart',npc);nr.CFrame=e.CFrame.new(30,20,10);local head=obj('Part','Head',npc);head.CFrame=nr.CFrame
S.Players.GetPlayerFromCharacter=function()end
local scope=rt:Run(fs.readFile('Scope.lua')).new();local env=table.clone(e);env.Scope=scope
local native=luau.load(fs.readFile('modules/combat/fruit_m1.lua'),{environment=env})()
local calls=0;local click=obj('RemoteEvent','LeftClickRemote',fruit)
click.FireServer=function(_,direction,combo)
 assert(combo==1 and direction:Dot((head.Position-root.Position).Unit)>.999,'The working Fury packet must aim at the NPC, independently of camera/facing')
 calls+=1;h.Health-=5
end
local m=obj('Folder','Modules',S.ReplicatedStorage);local net=obj('Folder','Net',m)
local attack=obj('RemoteEvent','RE/RegisterAttack',net);local hit=obj('RemoteEvent','RE/RegisterHit',net)
attack.FireServer=function(_,interval)assert(interval==.15,'Keep the working Dragon Fury attack registration shape')end
hit.FireServer=function(_,part,list)assert(part==head and list[1][1]==npc)end
assert(native.Fire(fruit,head,{{npc,head}})and h.Health==95)
c:SetAttribute('Busy',0);assert(native.Fire(fruit,head,{{npc,head}}),'Numeric zero must not block M1 as a busy flag')
c:SetAttribute('Busy',true);local before=calls;assert(not native.Fire(fruit,head,{{npc,head}})and calls==before);c:SetAttribute('Busy',false)
local stun=obj('NumberValue','Stun',c);stun.Value=1;assert(not native.Fire(fruit,head,{{npc,head}}));stun.Value=0
click.Name='ClickRemote';assert(native.Fire(fruit,head,{{npc,head}}),'Fruits using ClickRemote must also work')
env.RequireModule=function(path)assert(path=='combat/fruit_m1');return native end
env.getgenv=function()return env._G end
local fast=luau.load(fs.readFile('modules/combat/fast_attack_fruits.lua'),{environment=env})()
fast.enable();e.advance(.2);S.RunService.Heartbeat:Fire(.2);assert(h.Health<90,'The actual PvP fruit-fast-attack module must hit the NPC fixture')
fast.disable();before=calls;e.advance(1);S.RunService.Heartbeat:Fire(1);assert(calls==before)
scope:Destroy();assert(rt:CountInputListeners()==0)
print('PASS NPC-directed native fruit clicks, Fury registration shape, ClickRemote fallback, numeric-zero/busy/stun gates, actual fast-attack integration and Off')
