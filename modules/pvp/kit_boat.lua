-- Experimental coordinator. Original Kit combat and native boat seating stay in their own modules.
local players=game:GetService('Players');local player=players.LocalPlayer
local run=game:GetService('RunService')
local api={Active=false,Phase='Off',Status='Ready',Extractions=0,PreferredBoat='Dinghy',ServerHop=true,BoatEnabled=false}
local kit,boat,connection,session
local function status(phase,text)
 api.Phase=phase;if api.Status==text then return end;api.Status=text
 if api.OnStatus then pcall(api.OnStatus,text,phase)end
end
local function body(who)
 local char=who and who.Character;local hum=char and char:FindFirstChildOfClass('Humanoid');local root=char and char:FindFirstChild('HumanoidRootPart')
 if char and hum and hum.Health>0 and root then return char,hum,root end
end
function api.Configure(k,b)
 assert(not api.Active,'Stop the Kit + boat test before reconfiguring it.')
 kit,boat=k,b
end
function api.CanStart()
 if not kit or not boat or not kit.SetTargetFilter or not kit.IsEligible or not kit.CanBoard then return false,'Kit + boat modules are unavailable.'end
 local data=player:FindFirstChild('Data');local fruit=data and data:FindFirstChild('DevilFruit')
 if not fruit or not tostring(fruit.Value):lower():find('kitsune',1,true)then return false,'Kit + boat requires Kitsune.'end
 if not body(player)then return false,'Wait for your character.'end
 return true -- Boat availability is checked only when a protected target needs transport.
end
function api.Stop(reason)
 if connection then connection:Disconnect();connection=nil end
 local old=session;session=nil;api.Active=false
 local errors={}
 local function cleanup(label,fn,...)
  local ok,why=pcall(fn,...);if not ok then errors[#errors+1]=label..': '..tostring(why)end
 end
 if old then
  if kit.SetCoordinatorResume then cleanup('Resume cleanup',kit.SetCoordinatorResume,false)end
  if kit.SetPassiveOwner then cleanup('Haki cleanup',kit.SetPassiveOwner,false)end
  if kit.SetWaterGuard then cleanup('Water guard',kit.SetWaterGuard,false)end
  cleanup('Boat cleanup',boat.Stop,'Kit + boat stopped');cleanup('Kit cleanup',kit.Stop)
  cleanup('Target filter',kit.SetTargetFilter,old.Filter)
  for name,value in pairs(old.KitSettings)do kit.Settings[name]=value end
  for _,name in ipairs({'BoatType','Mode','Target','MaxPassengers','TargetFilter','StrictBoatType'})do boat[name]=old.BoatSettings[name]end
  if kit.SaveConfig then pcall(kit.SaveConfig)end
 end
 local message=reason or'Stopped'
 if #errors>0 then message=message..' · Cleanup warning: '..table.concat(errors,'; ')end
 status('Off',message)
 if old and api.OnStopped then pcall(api.OnStopped,api.Status)end
end
local function allowed(s,who,outside)
 local char,_,root=body(who)
 if not char or who==player or s.Done[who]==char or not boat.IsPvPEnabled(who)then return false end
 if outside then return not boat.ZoneAt(root.Position)and kit.IsEligible(who)==true end
 return api.BoatEnabled and(not s.Skipped[who]or s.Skipped[who]<=os.clock())and s.Attempted[who]~=char and boat.ZoneAt(root.Position)~=nil and kit.CanBoard(who)==true
end
local function nearest(s,outside)
 local _,_,root=body(player);local best,distance
 for _,who in ipairs(players:GetPlayers())do
  if allowed(s,who,outside)then
   local _,_,target=body(who);local d=(root.Position-target.Position).Magnitude
   if not distance or d<distance then best,distance=who,d end
  end
 end
 return best
end
local function hunt(s,preferred)
 s.EmptyAt=nil;s.Target=nil
 kit.Start()
 if preferred and allowed(s,preferred,true)then kit.State.ManualTarget=preferred end
 status('Hunt','Hunting PvP-enabled players outside safe zones')
end
local function extract(s,who)
 s.Target=who;s.TargetCharacter=who.Character
 local attempt=s.Attempts[who];if not attempt or attempt.Character~=who.Character then attempt={Character=who.Character,Count=0};s.Attempts[who]=attempt end;attempt.Count+=1
 boat.BoatType=s.BoatType;boat.StrictBoatType=true;boat.Mode='Selected player';boat.Target=who.Name;boat.MaxPassengers=1
 boat.TargetFilter=function(candidate)return api.Active and session==s and candidate==s.Target and boat.IsPvPEnabled(candidate)and kit.CanBoard(candidate)end
 local ok,why=pcall(boat.Start)
 if not ok then boat.Stop(tostring(why))end
 s.BoatUntil=os.clock()+45
 status('Extract','Taking '..who.Name..' 700 studs beyond the safe zone with '..s.BoatType)
end
local function choose(s)
 local outside=nearest(s,true)
 if outside then hunt(s,outside);return end
 local who=nearest(s,false)
 if not who then
  if api.ServerHop then s.HopAt=os.clock()+10;status('Empty','No eligible players · boats '..(api.BoatEnabled and'on'or'off')..' · changing server in 10s')
  else s.HopAt=nil;status('Empty','No eligible players · boats '..(api.BoatEnabled and'on'or'off')..' · server hop off; continuing scan')end
  return
 end
 kit.Stop()
 extract(s,who)
end
local function tick(s)
 local char,hum=body(player)
 if not char or char~=s.Character then
  if api.Phase~='Respawn' then boat.Stop('Waiting for respawn');kit.Stop();s.Target=nil;s.EmptyAt=nil;s.Failures=0;status('Respawn','Waiting for your character to respawn')end
  if not char then s.ReadyAt=nil;return end
  s.Character=char;s.ReadyAt=os.clock()+.5
 end
 if api.Phase=='Respawn'then
  s.ReadyAt=s.ReadyAt or os.clock()+.5
  if os.clock()<s.ReadyAt or hum.Health<math.min(tonumber(kit.Settings.ReturnAtHP)or hum.Health,hum.MaxHealth or hum.Health)then return end
  local ok=api.CanStart();if not ok then return end
  s.Attempted={};s.BoatType=api.PreferredBoat
  kit.Settings.AutoBuso=true;kit.Settings.AutoInstinct=true
  if kit.SetPassiveOwner then kit.SetPassiveOwner(true)end
  choose(s);return
 end
 if api.Phase=='Recover'then
  if hum.Health>=math.min(tonumber(kit.Settings.ReturnAtHP)or hum.Health,hum.MaxHealth or hum.Health)then choose(s)end
  return
 end
 if api.Phase~='Hunt'and hum.Health<=(tonumber(kit.Settings.RetreatAtHP)or 0)then
  if s.Target then s.Attempted[s.Target]=nil end
  boat.Stop('Recovering health');kit.Stop();status('Recover','Low health; waiting to recover before restarting');return
 end
 if api.Phase=='Hunt'then
  if not kit.State.Running then s.RetryAt=os.clock()+2;status('Recovery','Hunt interrupted; restarting in 2s');return end
  for who,killed in pairs(kit.State.Killed or{})do if killed then s.Done[who]=who.Character end end
  -- The filter is also checked inside Kit's original target validation on every attack.
  if nearest(s,true)or kit.State.TargetSuspended then s.EmptyAt=nil;return end
  s.EmptyAt=s.EmptyAt or os.clock()
  if os.clock()-s.EmptyAt>=1 then kit.Stop();choose(s)end
 elseif api.Phase=='Extract'then
  if boat.Active then
   local preparing=boat.Phase=='LeaveBoat'or boat.Phase=='ScoutDock'or boat.Phase=='Dealer'or boat.Phase=='Purchase'or boat.Phase=='Board'
   if s.BoatType=='Miracle'and preparing and os.clock()>=s.BoatUntil then boat.Stop('Miracle did not become ready before the test deadline.')else return end
  end
  if boat.Completed==1 and boat.LastPassengers and boat.LastPassengers[1]==s.Target then
   api.Extractions+=1;s.Failures=0;s.WaitUntil=os.clock()+10;s.Attempted[s.Target]=s.TargetCharacter
   status('Release','Leaving the driver seat before resuming Kit')
  else
   local phase=boat.LastPhase
   local unavailable=not phase or phase=='LeaveBoat'or phase=='ScoutDock'or phase=='Dealer'or phase=='Purchase'or phase=='Board'or tostring(boat.Status):find('free passenger seat',1,true)
   if s.BoatType=='Miracle'and unavailable and s.Target and s.Target.Character==s.TargetCharacter and boat.IsPvPEnabled(s.Target)then
    s.BoatType='Dinghy';boat.BoatType='Dinghy';s.FallbackUntil=os.clock()+20
    status('Fallback','Miracle unavailable; switching to Dinghy');return
   end
   s.Failures+=1
   local attempt=s.Target and s.Attempts[s.Target]
   if s.Target and s.Target.Character==s.TargetCharacter and boat.IsPvPEnabled(s.Target)and attempt and attempt.Count<2 then
    s.RetryAt=os.clock()+1.5;s.RetryDeadline=os.clock()+20
    status('Retry','Retry 2/2 · '..s.Target.Name..' · '..tostring(boat.Status));return
   end
   if s.Target then s.Skipped[s.Target]=os.clock()+60 end
   status('Choose','Skipping '..tostring(s.Target and s.Target.Name or 'target')..' for 60s after two attempts · '..tostring(boat.Status));choose(s)
  end
 elseif api.Phase=='Retry'then
  if not api.BoatEnabled or not s.Target or s.Target.Character~=s.TargetCharacter or not body(s.Target)or not boat.IsPvPEnabled(s.Target)then choose(s);return end
  if allowed(s,s.Target,true)then hunt(s,s.Target);return end
  if os.clock()>=s.RetryAt then
   local ready=boat.CanStart()
   if ready then extract(s,s.Target)
   elseif os.clock()>=s.RetryDeadline then s.Skipped[s.Target]=os.clock()+60;choose(s)end
  end
 elseif api.Phase=='Fallback'then
  if not s.Target or s.Target.Character~=s.TargetCharacter or not body(s.Target)or not boat.IsPvPEnabled(s.Target)then choose(s);return end
  if allowed(s,s.Target,true)then hunt(s,s.Target);return end
  local ok=boat.CanStart()
  if ok then extract(s,s.Target)
  elseif os.clock()>=s.FallbackUntil then s.Skipped[s.Target]=os.clock()+60;choose(s)end
 elseif api.Phase=='Release'then
  if hum.SeatPart then
   hum.Sit=false
   if os.clock()>=(s.NextUnseat or 0)then s.NextUnseat=os.clock()+.25;pcall(hum.ChangeState,hum,Enum.HumanoidStateType.Jumping)end
   assert(os.clock()<s.WaitUntil,'Could not leave the driver seat; no attack was started.')
   return
  end
  -- Wait for native protection to clear; never bypass safe-zone/PvP checks to attack.
  if s.Target and s.Target.Character==s.TargetCharacter and allowed(s,s.Target,true)then hunt(s,s.Target)
  elseif os.clock()>=s.WaitUntil then choose(s)end
 elseif api.Phase=='Empty'then
  if nearest(s,true)or nearest(s,false)then choose(s)
  elseif api.ServerHop and s.HopAt and os.clock()>=s.HopAt then
   boat.Stop('Changing server');kit.Settings.AutoServerHop=true
   kit.Settings.ResumeAfterHop=s.KitSettings.ResumeAfterHop
   kit.Start();kit.Hop();s.HopDeadline=os.clock()+math.clamp(30+(tonumber(kit.Settings.HopMaxAttempts)or 5)*20,60,240)
   status('Hop','No eligible targets · requesting original Kit server hop')
  end
 elseif api.Phase=='Hop'then
  if kit.State.HopQueued==false and not kit.State.JoinRequested then s.RetryAt=os.clock()+5;status('Recovery','Server change finished without a handoff; checking targets again');return end
  if os.clock()>=s.HopDeadline then kit.Stop();s.RetryAt=os.clock()+5;status('Recovery','Server hop was not acknowledged; retrying after 5s')end
 elseif api.Phase=='Recovery'then if os.clock()>=(s.RetryAt or 0)then choose(s)end
 elseif api.Phase=='Choose'then choose(s)end
end
function api.Start()
 assert(not api.Active,'Kit + boat is already running.')
 local ok,why=api.CanStart();assert(ok,why)
 local s={Character=player.Character,Done={},Attempted={},Attempts={},Skipped={},Failures=0,BoatType=api.PreferredBoat,KitSettings={},BoatSettings={},Filter=kit.GetTargetFilter()}
 for _,name in ipairs({'AutoServerHop','ResumeAfterHop','SafeZoneCheck','AutoBuso','AutoInstinct'})do s.KitSettings[name]=kit.Settings[name]end
 for _,name in ipairs({'BoatType','Mode','Target','MaxPassengers','TargetFilter','StrictBoatType'})do s.BoatSettings[name]=boat[name]end
 session=s;api.Active=true;api.Extractions=0
 local success,reason=pcall(function()
  if kit.SetCoordinatorResume then kit.SetCoordinatorResume(true,s.KitSettings)end
  if kit.SetWaterGuard then kit.SetWaterGuard(true)end
  kit.Stop();boat.Stop('Movement handed to Kit + boat')
  kit.Settings.AutoServerHop=false;kit.Settings.ResumeAfterHop=false;kit.Settings.SafeZoneCheck=true
  kit.Settings.AutoBuso=true;kit.Settings.AutoInstinct=true
  if kit.SetPassiveOwner then kit.SetPassiveOwner(true)end
  kit.SetTargetFilter(function(who)return session==s and api.Active and allowed(s,who,true)and(not s.Filter or s.Filter(who)==true)end)
  status('Choose','Checking players outside safe zones first');choose(s)
 end)
 if not success then api.Stop(tostring(reason));error(reason)end
 if not api.Active then return end
 local elapsed=0;connection=Scope:Connect(run.Heartbeat,function(dt)
  elapsed+=dt;if elapsed<.2 then return end;elapsed=0
  local healthy,message=pcall(tick,s);if not healthy and api.Active then pcall(boat.Stop,'Recovering workflow');pcall(kit.Stop);s.RetryAt=os.clock()+3;status('Recovery','Recovering in 3s · '..tostring(message):sub(1,180))end
 end)
end
function api.SetBoatEnabled(value)api.BoatEnabled=value==true;if session and not value and(api.Phase=='Extract'or api.Phase=='Retry'or api.Phase=='Fallback')then boat.Stop('Boat extraction disabled');status('Choose','Boat extraction disabled')end end
function api.SetServerHop(value)
 api.ServerHop=value==true
 if session then
  session.KitSettings.AutoServerHop=api.ServerHop
  if api.Phase=='Empty'then session.HopAt=api.ServerHop and os.clock()+10 or nil
  elseif not api.ServerHop and api.Phase=='Hop'then kit.Stop();kit.Settings.AutoServerHop=false;session.RetryAt=os.clock()+.2;status('Recovery','Automatic server hop cancelled; bounty remains enabled')end
 end
end
api.Destroy=function()api.Stop('Closed')end;Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
