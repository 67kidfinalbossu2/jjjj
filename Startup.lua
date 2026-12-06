-- Restore the active bounty's team before character-dependent profile callbacks run.
return function(scope,window,services,session,env)
 local player=services.Players.LocalPlayer
 local api={Done=false,Status='Reading saved bounty'}
 local function read(path)
  if type(env.readfile)~='function'then return end
  local ok,data=pcall(function()local raw=env.readfile(path);assert(#raw<=524288);return services.HttpService:JSONDecode(raw)end)
  return ok and type(data)=='table'and data or nil
 end
 local saved
 if window.ReadSavedConfig then saved=window:ReadSavedConfig()else
  for _,path in ipairs({'WinterSoul/config-'..player.UserId..'-'..tostring(game.GameId or 0)..'.json','WinterSoul-config-'..player.UserId..'-'..tostring(game.GameId or 0)..'.json'})do
   local data=read(path)
   if data and data.Version==1 and data.UserId==player.UserId and data.GameId==game.GameId then
    local at,revision=tonumber(data.SavedAt)or 0,tonumber(data.SavedRevision)or 0
    if not saved or at>(tonumber(saved.SavedAt)or 0)or(at==(tonumber(saved.SavedAt)or 0)and revision>(tonumber(saved.SavedRevision)or 0))then saved=data end
   end
  end
 end
 if saved and(saved.Version~=1 or saved.UserId~=player.UserId or saved.GameId~=game.GameId)then saved=nil end
 local flags=table.clone(saved and type(saved.Flags)=='table'and saved.Flags or{})
 local mode=window.Options and window.Options.ModeId
 local modes=window.Options and window.Options.BountyModes
 local kitAllowed=modes and modes.kit or(not modes and(mode==nil or mode=='kit'))
 local gravityAllowed=modes and modes.gravity or(not modes and(mode==nil or mode=='gravity'))
 if not kitAllowed and not gravityAllowed then api.Done=true;api.Status='Mode has no bounty startup';return api end
 if not gravityAllowed then flags['AutoBountyGravity/Gravity bounty']=nil end
 if not kitAllowed then flags['AutoBounty/Auto bounty']=nil end
 if session.WinterSoulResumeGravityBounty and gravityAllowed then api.Mode='Gravity'
 elseif session.WinterSoulResumeBounty and kitAllowed then api.Mode='Kit'
 elseif flags['AutoBountyGravity/Gravity bounty']==true then api.Mode='Gravity'
 elseif flags['AutoBounty/Auto bounty']==true then api.Mode='Kit'end
 if not api.Mode then api.Done=true;api.Status='No bounty to resume';return api end
 local native=api.Mode=='Kit'and read('SweetBounty/config-'..player.UserId..'.json')
 if native and tonumber(native.UserId)~=player.UserId then native=nil end
 local cfg=type(session.WinterSoulResumeGravityConfig)=='table'and session.WinterSoulResumeGravityConfig or{}
 api.Team=api.Mode=='Gravity'and(cfg.Team or flags['AutoBountyGravity/Gravity join team'])or(session.WinterSoulResumeBountyTeam or flags['AutoBounty/Join team']or(native and native.Settings and native.Settings.Team))
 if api.Team~='Marines'and api.Team~='Pirates'then api.Team='Pirates'end
 session[api.Mode=='Gravity'and'WinterSoulResumeGravityBounty'or'WinterSoulResumeBounty']=true
 if api.Mode=='Kit'then session.WinterSoulResumeBountyTeam=api.Team end
 local alive,pending,nextAttempt=true,false,0
 scope.Hooks[#scope.Hooks+1]=function()alive=false end
 scope.Task.spawn(function()
  local deadline=os.clock()+30
  while alive and not window.Destroyed do
   local team=player.Team;local selected=team and team.Name==api.Team
   local char=player.Character;local root=char and char:FindFirstChild('HumanoidRootPart');local hum=char and char:FindFirstChildOfClass('Humanoid')
   if selected and root and hum and hum.Health>0 and char:IsDescendantOf(game:GetService('Workspace'))then api.Done=true;api.Status='Ready to resume '..api.Mode;return end
   if os.clock()>=deadline then api.Done=true;api.Status='Saved team/character startup timed out';window:Notify('Bounty resume',api.Status);return end
   api.Status=selected and'Waiting for character'or('Selecting '..api.Team)
   if not selected and not pending and os.clock()>=nextAttempt then
    local remotes=services.ReplicatedStorage:FindFirstChild('Remotes');local comm=remotes and remotes:FindFirstChild('CommF_')
    if comm and comm:IsA('RemoteFunction')then
     pending=true;nextAttempt=os.clock()+2
     scope.Task.spawn(function()pcall(comm.InvokeServer,comm,'SetTeam',api.Team);pending=false end)
    end
   end
   scope.Task.wait(.1)
  end
 end)
 return api
end
