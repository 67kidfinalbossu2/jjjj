local Runtime=require('./runtime');local fs=require('@lune/fs')
local source=fs.readFile('Startup.lua');local scopeSource=fs.readFile('Scope.lua')
for _,kind in ipairs({'Kit','Gravity'})do
 local rt=Runtime.new();local e=rt.Env;local p=rt.Services.Players.LocalPlayer
 local function obj(class,name,parent)local x=e.Instance.new(class,parent);x.Name=name;return x end
 local scope=rt:Run(scopeSource).new();local messages={};local window={Notify=function(_,_,text)messages[#messages+1]=text end}
 local flags=kind=='Kit'and{['AutoBounty/Auto bounty']=true,['AutoBounty/Join team']='Marines'}or{['AutoBountyGravity/Gravity bounty']=true,['AutoBountyGravity/Gravity join team']='Marines'}
 rt.Files['WinterSoul/config-'..p.UserId..'-'..e.game.GameId..'.json']=rt.Services.HttpService:JSONEncode({Version=1,UserId=p.UserId,GameId=e.game.GameId,Flags=flags})
 local remotes=obj('Folder','Remotes',rt.Services.ReplicatedStorage);local rpc=obj('RemoteFunction','CommF_',remotes);local calls=0
 rpc.InvokeServer=function(_,name,team)
  assert(name=='SetTeam'and team=='Marines');calls+=1;e.task.wait(.4);p.Team={Name=team}
  local char=obj('Model','Character',rt.Services.Workspace);p.Character=char
  obj('Part','HumanoidRootPart',char);local hum=obj('Humanoid','Humanoid',char);hum.Health=100
 end
 local session={};local api=rt:Run(source)(scope,window,rt.Services,session,e)
 assert(not api.Done and calls==1 and api.Mode==kind)
 e.advance(.2);assert(not api.Done and calls==1,'Characterless startup must coalesce team RPCs')
 e.advance(.5);assert(api.Done and calls==1 and p.Team.Name=='Marines')
 assert(session[kind=='Kit'and'WinterSoulResumeBounty'or'WinterSoulResumeGravityBounty'])
 scope:Destroy()
end
-- Explicit hop team wins over an older general profile.
local rt=Runtime.new();local e=rt.Env;local scope=rt:Run(scopeSource).new();local p=rt.Services.Players.LocalPlayer
local session={WinterSoulResumeGravityBounty=true,WinterSoulResumeGravityConfig={Team='Marines'}}
local api=rt:Run(source)(scope,{Notify=function()end},rt.Services,session,e);assert(api.Team=='Marines')
scope:Destroy();e.advance(31)
print('PASS Kit/Gravity saved active mode and team startup before spawn, coalesced RPC, readiness and explicit-hop team precedence')
