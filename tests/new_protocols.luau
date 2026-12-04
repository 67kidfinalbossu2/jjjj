local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local rs=rt.Services.ReplicatedStorage;local player=rt.Services.Players.LocalPlayer
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local char=obj('Model','Character',rt.Services.Workspace);player.Character=char
local root=obj('Part','HumanoidRootPart',char);root.CFrame=e.CFrame.new();root.Position=e.Vector3.zero
rt.Services.Workspace.CurrentCamera.CFrame=e.CFrame.new()
local calls={};local modules=obj('Folder','Modules',rs);local net=obj('ModuleScript','Net',modules);local remotes=obj('Folder','Remotes',rs);local comm=obj('RemoteFunction','CommF_',remotes)
comm.InvokeServer=function(_,...)calls[#calls+1]=table.pack(...);return 1 end
local effect=obj('ModuleScript','Effect',rs);local payload
local function requireGame(module)
 if module==net then return {RemoteFunction=function(_,name)assert(name=='InteractDragonQuest');return {InvokeServer=function(_,request)calls[#calls+1]={request};return true end}end}
 elseif module==effect then return {new=function(name)assert(name=='Dragon2.Transformed.M1');return {play=function(_,data)payload=data end}end}end
 error('Missing fixture module')
end
e.require=requireGame
local scopeClass=rt:Run(fs.readFile('Scope.lua'));local scopes={}
local function load(path)
 local scope=scopeClass.new();scopes[#scopes+1]=scope;local env=table.clone(e);env.Scope=scope;env.task=scope.Task;env.Instance={new=function(class,parent)return scope:New(class,parent)end}
 return luau.load(fs.readFile(path),{debugName=path,environment=env})()
end
local shop=load('modules/utility/shop.lua');assert(#calls==0,'No purchase request may run on load')
shop.Run('stats');assert(calls[1][1]=='BlackbeardReward'and calls[1][2]=='Refund'and calls[1][3]=='1'and calls[2][3]=='2')
shop.Run('race');assert(calls[3][2]=='Reroll')
shop.Run('cyborg');assert(calls[4][1]=='CyborgTrainer'and calls[4][2]=='Buy')
shop.Run('ghoul');assert(calls[5][1]=='Ectoplasm'and calls[5][2]=='BuyCheck'and calls[6][2]=='Change')
shop.Run('draco');assert(calls[7][1].NPC=='Dragon Wizard'and calls[7][1].Command=='DragonRace')
assert(not pcall(shop.Run,'arbitrary remote'))
local dragon=load('modules/visuals/dragon_m1.lua');dragon.Play();assert(payload.MaxDistance==15000000 and payload.Lifetime==5 and payload.Holding.Value)
e.advance(3.1);assert(not payload.Holding.Value);dragon.Reset()
for _,o in ipairs(rt.Instances)do assert(o.ClassName~='LinearVelocity','The cancelled boost must remain excluded')end
print('PASS source-verified shop requests, no automatic purchases, exact Dragon visual payload/hold and cancelled boost exclusion')
-- Execute two standalone privacy continuations, including the recursively queued third source.
local environments={};e.getfenv=function()return e end
e.loadstring=function(source,name)
 local fn;fn=function()local env=table.clone(e);for k,v in pairs(environments[fn]or {})do env[k]=v end;return luau.load(source,{debugName=name or 'queued',environment=env})()end;return fn
end
e.setfenv=function(fn,env)environments[fn]=env;return fn end
local queued={};e.queue_on_teleport=function(source)queued[#queued+1]=source end
local label=obj('TextLabel','Identity',rt.Services.CoreGui);label.Text='TestPlayer';label.TextTransparency=0
local build=rt:Run(fs.readFile('StreamingBootstrap.lua'))
local source=build(fs.readFile('Scope.lua'),fs.readFile('modules/utility/streaming_mode.lua'),{AllPlayers=false,Names=true,Avatars=true,Overheads=true,Resume=true,PlayerList=false,Chat=false})
rt:Run(source);assert(label:FindFirstChild('WinterSoulPrivacyCover').Visible and #queued==1)
rt:Run(queued[1]);assert(label:FindFirstChild('WinterSoulPrivacyCover').Visible and #queued==2)
assert(type(e._G.WinterSoulStreamingCleanup)=='function');e._G.WinterSoulStreamingCleanup();assert(not label:FindFirstChild('WinterSoulPrivacyCover'))
for _,scope in ipairs(scopes)do scope:Destroy()end;e.advance(10);assert(rt:CountInputListeners()==0)
print('PASS standalone privacy continuation, repeat teleport queue, settings and cleanup without full UI reload')

local intent='test-streaming-intent.txt';e.writefile(intent,'1')
local guarded=build(fs.readFile('Scope.lua'),fs.readFile('modules/utility/streaming_mode.lua'),{AllPlayers=false,Names=true,Avatars=true,Overheads=true,Resume=true,PlayerList=false,Chat=false},intent)
rt:Run(guarded);assert(label:FindFirstChild('WinterSoulPrivacyCover'))
e._G.WinterSoulStreamingCleanup();assert(e.readfile(intent)=='0'and not label:FindFirstChild('WinterSoulPrivacyCover'))
local n=#queued;rt:Run(guarded);assert(#queued==n and not label:FindFirstChild('WinterSoulPrivacyCover'),'Disabled intent must block old queued privacy code')
print('PASS Streamer Off invalidates queued continuation and restores original identity')
