local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local function setup(mode)
 local rt=Runtime.new();local e=rt.Env;e.game.JobId='same-server'
 local player=rt.Services.Players.LocalPlayer;local other=e.Instance.new('Player',rt.Services.Players)
 rt.Services.Players.GetPlayers=function()return {player,other}end
 local queued={};e.queue_on_teleport=function(source)queued[#queued+1]=source end
 local soul=rt:Run(fs.readFile('WinterSoul.lua'));local w=soul:CreateWindow({Images={}})
 local running=false;local tab=w:CreateTab({Name='Main'})
 local control=tab:CreateToggle({Name='Running',Flag='Running',Callback=function(value)running=value end})
 control:Set(true);w:EnableAutoConfig();e.advance(3.2)
 local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
 w:AddCleanup(function()bridge:Destroy()end)
 local tp=e.game:GetService('TeleportService');local same,public=0,0
 tp.TeleportToPlaceInstance=function(_,place,id,who)
  assert(not running and id==(mode=='event'and'edffc082-228b-4bb4-b061-a2ab89033d6a'or'same-server')and who==player,'Movement must pause before sending the join')
  same+=1
  if mode=='raise'then error('Current instance unavailable')end
  if mode=='started'then player.OnTeleport:Fire(e.Enum.TeleportState.Started)end
 end
 tp.Teleport=function()
  public+=1
  if mode=='started'then error('A confirmed handoff must not send another teleport')end
  error('Matchmaking unavailable')
 end
 local function saved()return rt.Services.HttpService:JSONDecode(rt.Files['WinterSoul/config-123-2.json'])end
 return {R=rt,E=e,W=w,B=bridge,C=control,Q=queued,TP=tp,Player=player,Saved=saved,Counts=function()return same,public end,Running=function()return running end}
end
local h=setup('waiting');assert(h.B:Rejoin())
assert(h.W.TeleportPending and not h.Running()and not h.C:Get())
assert(h.Saved().Flags.Running==true and not h.W:SaveConfig(),'A pending rejoin must not overwrite wanted settings with paused controls')
assert(not h.B:Rejoin()and select(1,h.Counts())==1,'Repeated clicks must coalesce')
h.E.advance(11)
local same,public=h.Counts();assert(same==1 and public==1)
assert(not h.W.TeleportPending and h.Running()and h.C:Get()and not h.W.ConfigLoading,'Failure must restore the previous controls')
local intent='WinterSoul-Rejoin-123.txt';assert(h.E.readfile(intent)=='0')
h.W:Destroy();assert(h.R:CountInputListeners()==0)
print('PASS single pending rejoin, pause before teleport, preserved wanted settings, one matchmaking fallback and failure rollback')

local started=setup('started');assert(started.B:Rejoin());started.E.advance(.2)
assert(select(1,started.Counts())==1 and select(2,started.Counts())==0 and started.W.TeleportPending)
assert(not started.B:Rejoin());local script=assert(started.Q[1]);started.W:Destroy()
assert(started.E.readfile(intent)~='0','A received handoff must retain the guarded reload intent')
local boots=0;started.E.game.HttpGet=function()return 'fixture'end
started.E.loadstring=function()return function()boots+=1 end end
started.R:Run(script);started.R:Run(script)
assert(boots==1 and started.E.readfile(intent)=='0','Queued reload must be consumed once')
assert(started.R:CountInputListeners()==0)

local early=setup('waiting');early.B:Rejoin();early.W:Destroy();early.E.advance(25)
assert(early.E.readfile(intent)=='0'and early.R:CountInputListeners()==0)
print('PASS acknowledged handoff, guarded once-only reload, early destruction and owned listener cleanup')

local draining=setup('waiting')
local extra=draining.R:Run(fs.readFile('Scope.lua')).new()
draining.B.Modules['modules/supplied/gravity_bounty.lua']={Value={Engine={Transfer={}}},Scope=extra}
draining.B:Rejoin();draining.E.advance(1)
assert(select(1,draining.Counts())==0,'A rejoin must wait for owned Gravity cleanup')
draining.E.advance(7.5)
assert(select(1,draining.Counts())==0 and not draining.W.TeleportPending and draining.Running())
draining.W:Destroy()
print('PASS active Gravity cleanup prevents early teleport and rolls back safely on timeout')

local event=setup('event')
assert(not event.B:Rejoin({PlaceId=1,JobId='malformed'})and event.Running()and not event.W.TeleportPending,'Invalid event IDs must fail before pausing controls')
assert(event.B:Rejoin({PlaceId=85211729168715,JobId='edffc082-228b-4bb4-b061-a2ab89033d6a'}))
assert(event.Saved().Flags.Running and not event.Running())
event.E.advance(21)
local selected,random=event.Counts();assert(selected==2 and random==0,'Event joins retry the selected destination twice without switching to random matchmaking')
assert(event.Running()and not event.W.TeleportPending,'Failed event joins must restore the previous automation')
event.W:Destroy()
print('PASS event destination validation, two bounded selected-instance attempts, wanted config preservation and rollback')

local cancelled=setup('waiting');assert(cancelled.B:Rejoin())
cancelled.C:Set(false,true);assert(cancelled.B.RejoinController.Cancel(cancelled.C))
assert(not cancelled.W.TeleportPending and not cancelled.C:Get()and not cancelled.Running(),'Cancelling via Off must not restore the switch being disabled')
cancelled.E.advance(1);assert(cancelled.Saved().Flags.Running==false)
cancelled.W:Destroy()
local alternatives=setup('event');local destinations={}
alternatives.TP.TeleportToPlaceInstance=function(_,place,id)destinations[#destinations+1]=id;error('Server unavailable')end
assert(alternatives.B:Rejoin({Candidates={{PlaceId=85211729168715,JobId='edffc082-228b-4bb4-b061-a2ab89033d6a'},{PlaceId=85211729168715,JobId='22222222-2222-2222-2222-222222222222'}}}))
alternatives.E.advance(1);assert(#destinations==2 and destinations[1]~=destinations[2]and alternatives.Running(),'A failed candidate must advance to the next validated destination, then restore controls on exhaustion')
alternatives.W:Destroy()
print('PASS Off cancellation excludes the disabled switch from rollback, and rejected joins advance through alternative candidates')
