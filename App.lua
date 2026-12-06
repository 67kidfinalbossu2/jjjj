-- Selection survives re-execution; only the chosen mode entry and its lazy features are opened.
return function(ctx)
 local modes=ctx.Load('Modes.lua');ctx.Modes=modes
 local env=getfenv();local session=ctx.Session
 local selection=modes.Selection(env,session,game:GetService('Players').LocalPlayer,game:GetService('HttpService'),game.GameId)
 local current
 local function activate(window)
  current=window;session.WinterSoulActiveWindow=window
  window:AddCleanup(function()if session.WinterSoulActiveWindow==window then session.WinterSoulActiveWindow=nil end end)
  return window
 end
 local open,show
 ctx.OpenPicker=function()
  session.WinterSoulResumeBounty=nil;session.WinterSoulResumeGravityBounty=nil;session.WinterSoulResumeTiki=nil
  if current and not current.Destroyed then current:Destroy()end
  return show()
 end
 ctx.Create=function(mode)return ctx.Load('Session.lua')(ctx,mode)end
 ctx.Combine=function(id)
  if id=='None'then id=nil end
  assert(not id or(id~=ctx.PrimaryMode and modes.ById[id]),'Choose a different second mode')
  assert(not current or not current.TeleportPending,'Wait for the pending teleport before changing modes')
  local seed
  if current and not current.Destroyed then current:SaveConfig();seed=current:ReadSavedConfig();current:Destroy()end
  local ok,result=pcall(open,ctx.PrimaryMode,id,seed)
  if ok then return result end
  local picker=show();picker:Notify('Could not combine modes',tostring(result):sub(1,160));return picker
 end
 open=function(id,secondary,seed)
  ctx.PrimaryMode=id;ctx.SecondaryMode=secondary;ctx.ConfigSeed=seed
  local entry=ctx.Load('modes/'..id..'.lua')
  local window=entry(ctx)
  ctx.IntroPlayed=true
  local ok,why=selection.Save(id,secondary)
  activate(window)
  if not ok then window:Notify('Mode selection',why)end
  return window
 end
 show=function()
  local picker=ctx.Load('Launcher.lua')(ctx.Soul,ctx.Images,modes,function(id)
   assert(not session.WinterSoulModeOpening,'A mode is already opening')
   session.WinterSoulModeOpening=true
   local ok,result=pcall(open,id)
   session.WinterSoulModeOpening=nil
   if not ok then show();error(result,0)end
   return result
  end)
  return activate(picker)
 end
 local id,secondary=modes.Resolve(selection,session,ctx.Config)
 return id and open(id,secondary)or show()
end
