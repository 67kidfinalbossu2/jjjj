-- One rejoin attempt owns pause/resume and teleport state; failed attempts restore the UI.
return function(scope,services,hooks,environment)
 local api={Active=false,Status='Ready'}
 local generation=0
 local env=environment or getfenv()
 local player=services.Players.LocalPlayer
 local intent='WinterSoul-Rejoin-'..player.UserId..'.txt'
 local snapshot,expected,started,failure
 local function write(value)if type(env.writefile)=='function'then pcall(env.writefile,intent,value)end end
 local function restore(message)
  if not api.Active then return end
  generation+=1;api.Active=false;expected=nil;write('0');api.Status=message
  if hooks.Restore then hooks.Restore(snapshot,message)end;snapshot=nil
 end
 scope:Connect(services.TeleportService.TeleportInitFailed,function(who,code,message)
  if api.Active and expected and who==player then failure=tostring(message or code);started=false end
 end)
 scope:Connect(player.OnTeleport,function(state)
  if not api.Active or not expected then return end
  if state==Enum.TeleportState.Failed then failure='Teleport failed';started=false
  elseif state==Enum.TeleportState.Started or state==Enum.TeleportState.RequestedFromServer or state==Enum.TeleportState.WaitingForServer or state==Enum.TeleportState.InProgress then started=true;api.Status='Rejoin handoff received'end
 end)
 local function valid(version)return api.Active and version==generation and not scope.Destroyed end
 local function wait(version,seconds,stop)
  local untilTime=os.clock()+seconds
  while valid(version)and os.clock()<untilTime do if stop and stop()then return true end;scope.Task.wait(.1)end
  return valid(version)
 end
 function api.Start(destination)
  if destination then
   if type(destination)~='table'or type(destination.PlaceId)~='number'or destination.PlaceId<=0 or destination.PlaceId%1~=0 or type(destination.JobId)~='string'or not destination.JobId:match('^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$')then return false,'Invalid event server destination'end
   destination={PlaceId=destination.PlaceId,JobId=destination.JobId}
  end
  if api.Active then return false,'A rejoin is already pending'end
  api.Active=true;generation+=1;local version=generation
  local ok,value=pcall(hooks.Pause)
  if not ok then api.Active=false;api.Status=tostring(value);if hooks.Restore then hooks.Restore(nil,api.Status)end;return false,api.Status end
  snapshot=value;api.Status='Finishing owned movement before rejoining'
  scope.Task.spawn(function()
   local good,why=pcall(function()
    if not wait(version,8,function()return not hooks.Ready or hooks.Ready()end)then return end
    if hooks.Ready and not hooks.Ready()then error('Gravity flight has not finished; rejoin cancelled',0)end
    local queue=env.queue_on_teleport or env.queueonteleport or(env.syn and env.syn.queue_on_teleport)or(env.fluxus and env.fluxus.queue_on_teleport)
    if type(queue)=='function'and type(env.readfile)=='function'and type(env.writefile)=='function'then
     local token=tostring(services.HttpService:GenerateGUID(false))..':'..version;write(token)
     queue(string.format([[local ok,value=pcall(readfile,%q)
if not ok or value~=%q then return end
pcall(writefile,%q,'0')
loadstring(game:HttpGet(%q))()]],intent,token,intent,env.WinterSoulBootstrapURL or'https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua'))
    end
    for attempt=1,2 do
     if not valid(version)then return end
     expected=true;started=false;failure=nil
     local same=attempt==1 and #services.Players:GetPlayers()>1 and type(game.JobId)=='string'and game.JobId~=''
     api.Status=destination and('Joining selected event server · attempt '..attempt..'/2')or(same and'Rejoining current server'or'Rejoining through Roblox matchmaking')
     local sent,message=pcall(function()
      if destination then services.TeleportService:TeleportToPlaceInstance(destination.PlaceId,destination.JobId,player)
      elseif same then services.TeleportService:TeleportToPlaceInstance(game.PlaceId,game.JobId,player)
      else services.TeleportService:Teleport(game.PlaceId,player)end
     end)
     if not sent then failure=tostring(message)end
     if not wait(version,10,function()return started or failure end)then return end
     if started then
      if not wait(version,25,function()return failure~=nil end)then return end
      if not failure then error('Rejoin did not leave the current session',0)end
     end
     if attempt==2 then error(failure or'Rejoin request timed out',0)end
    end
   end)
   if valid(version)then restore(good and'Rejoin cancelled'or tostring(why))end
  end)
  return true
 end
 function api.Destroy()
  if not started then write('0')end
  generation+=1;api.Active=false;snapshot=nil
 end
 return api
end
