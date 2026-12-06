local R=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local source=fs.readFile('modules/utility/server_hop.lua')
local ids={'11111111-1111-1111-1111-111111111111','22222222-2222-2222-2222-222222222222','33333333-3333-3333-3333-333333333333','44444444-4444-4444-4444-444444444444'}
local function fixture(mode)
 local rt=R.new();local e=rt.Env;e.game.PlaceId=2753915549;e.game.JobId=ids[1]
 local scope=rt:Run(fs.readFile('Scope.lua')).new();local env=table.clone(e);env.Scope=scope
 local joined,requests,native,cancelled={},0,0,0
 env.JoinServerCandidates=function(rows)joined[#joined+1]=rows;return true end
 env.CancelServerChange=function()cancelled+=1 end
 rt.Services.HttpService.UrlEncode=function(_,v)return v end
 local remote=e.Instance.new('RemoteFunction',rt.Services.ReplicatedStorage);remote.Name='__ServerBrowser'
 remote.InvokeServer=function(_,page)
  native+=1
  if mode=='public'or mode=='cancel'then error('Native unavailable')end
  if page==1 then return{[ids[1]]={Count=6},[ids[4]]={Count=12,Capacity=12}}end
  if page==2 then return{[ids[2]]={Count=3,Capacity=12},[ids[3]]={Count=6,Capacity=12}}end
  return{}
 end
 local page1=rt.Services.HttpService:JSONEncode({data={{id=ids[1],playing=5,maxPlayers=12},{id=ids[4],playing=12,maxPlayers=12}},nextPageCursor='next'})
 local page2=rt.Services.HttpService:JSONEncode({data={{id=ids[2],playing=3,maxPlayers=12},{id=ids[3],playing=6,maxPlayers=12}}})
 e.game.HttpGet=function(_,url)
  requests+=1;if mode=='cancel'then e.task.wait(5)end
  if url:find('cursor=next',1,true)then return page2 end
  return page1
 end
 local logs={};local w={LogAutomation=function(_,_,_,text)logs[#logs+1]=text end,Notify=function()end}
 local api=luau.load(source,{environment=env})()
 return {R=rt,E=e,A=api,W=w,S=scope,Joined=joined,Counts=function()return native,requests,cancelled end}
end
local n=fixture('native');assert(n.A.Start(n.W));assert(#n.Joined==1)
assert(n.Joined[1][1].JobId==ids[3]and#n.Joined[1]==2,'Balance eligible servers and reject current/full instances')
assert(select(1,n.Counts())==3 and select(2,n.Counts())==0)
assert(#n.A.Filter({{Id=ids[2],Count=3,Capacity=12}})==0,'Recent destinations must not be repeated')
n.S:Destroy()
local p=fixture('public');assert(p.A.Start(p.W));assert(p.A.Active and not p.A.Start(p.W),'One search at a time')
p.E.advance(1);assert(#p.Joined==1 and select(2,p.Counts())==2,'Unavailable native browser must fall back to paginated public servers')
p.S:Destroy()
local c=fixture('cancel');c.A.Start(c.W);assert(c.A.Active);c.A.Dispatch('cancel',nil,c.W);assert(not c.A.Active and select(3,c.Counts())==1)
c.E.advance(6);assert(#c.Joined==0,'Cancellation must discard late native/HTTP responses')
c.A.Minimum=12;c.A.Maximum=1;assert(not pcall(c.A.Start,c.W),'Invalid population filters must fail before searching')
c.S:Destroy()
print('PASS native/public discovery, cursor pagination, population ranking, current/full/recent exclusion, coalescing, cancellation and late-response suppression')

-- Use the real bridge/pause/reset path: resetting the discovery worker must not cancel its own join.
local rt=R.new();local e=rt.Env;e.game.PlaceId=2753915549;e.game.JobId=ids[1]
local wanted=true;local soul=rt:Run(fs.readFile('WinterSoul.lua'));local w=soul:CreateWindow({Images={}})
local page=w:CreateTab({Name='Test'});local toggle=page:CreateToggle({Name='Running',Flag='Running',Callback=function(v)wanted=v end});toggle:Set(true);w:EnableAutoConfig();e.advance(11)
local cache={};for _,path in ipairs({'Rejoin.lua','FeatureRuntime.lua','modules/utility/server_hop.lua'})do cache[path]=fs.readFile(path)end
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=function(path)return assert(cache[path:gsub('^%./','')],path)end,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(text,name,env)local all=table.clone(e);for k,v in pairs(env)do all[k]=v end;return luau.load(text,{debugName=name,environment=all})end})
local json=rt.Services.HttpService:JSONEncode({data={{id=ids[2],playing=5,maxPlayers=12}}});e.game.HttpGet=function()return json end
local teleports=0;e.game:GetService('TeleportService').TeleportToPlaceInstance=function(_,place,id)assert(not wanted and w.TeleportPending and id==ids[2]);teleports+=1;rt.Services.Players.LocalPlayer.OnTeleport:Fire(e.Enum.TeleportState.Started)end
bridge:Dispatch({Id='HopServer'},{Feature='general_hop',Key='start',Name='Find another server'})
assert(teleports==1 and w.TeleportPending and bridge.RejoinController.Active,'The real pause/reset path must preserve the in-flight server change')
local saved=rt.Services.HttpService:JSONDecode(rt.Files['WinterSoul/config-123-2.json']);assert(saved.Flags.Running,'Wanted controls must remain saved while movement is paused')
bridge.RejoinController.Cancel();assert(wanted and not w.TeleportPending)
bridge:Destroy();w:Destroy();assert(rt:CountInputListeners()==0)
print('PASS real general-hop -> pause/reset -> selected teleport, wanted configuration preservation and cancel restoration')
