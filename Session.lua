-- Shared Winter UI/runtime. Each mode entry selects its own pages and profile.
return function(ctx,mode)
 local load=ctx.Load;local global=ctx.Session
 local catalog=ctx.Modes.Catalog(load('MonodyCatalog.lua'),mode.Id)
 local has={};for _,tab in ipairs(catalog)do has[tab.Id]=true end
 local createRuntime=load('MonodyRuntime.lua')
 local window=load('Monody.lua')(ctx.Soul,ctx.Images,catalog,function(w)
  return createRuntime(w,{Folder='WinterSoul',Read=ctx.Read,LoaderURL='https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua?runtime='..ctx.Release,StartupFactory=load('Startup.lua'),FruitFactory=has.Fruits and load('FruitPreferences.lua')or nil,Asset=ctx.Asset})
 end,{Preview=ctx.Preview==true,ProfileKey=mode.Id,ModeId=mode.Id,ModeName=mode.Name,Title='Winter Soul ('..mode.Name..')',EmptyMode=mode.Id=='hvh',OnChangeMode=ctx.OpenPicker,
 IntroFactory=ctx.Config.CinematicIntro~=false and load('modules/ui/entrance.lua')or nil,IntroPack=function()return ctx.Fetch('assets/intro/winter-intro.bin')end})
 window.Release=ctx.Release:sub(1,12)
 if mode.Configure then mode.Configure(window,window.MonodyRuntime)end
 window.MonodyRuntime:PrepareStartup(global)
 local migrate=window.Options.MigrateConfig
 window.Options.MigrateConfig=function(saved)
  migrate(saved)
  if mode.Id~='kit'then saved.Flags['AutoBounty/Auto bounty']=nil end
  if mode.Id~='gravity'then saved.Flags['AutoBountyGravity/Gravity bounty']=nil end
  if mode.Id~='fragments'then saved.Flags['TikiKaitun/Tiki Kaitun']=nil end
  if global.WinterSoulResumeGravityBounty or global.WinterSoulResumeBounty then
   saved.Flags['AutoBountyGravity/Gravity bounty']=nil;saved.Flags['AutoBounty/Auto bounty']=nil
  end
 end
 window:EnableAutoConfig(function()
  if has.Keybinds then window.MonodyRuntime:RestoreKeybinds()end
  if has.Fruits then
   local ok,why=pcall(window.MonodyRuntime.RestoreFruitPreferences,window.MonodyRuntime)
   if not ok then window:Notify('Visual fruits',tostring(why):sub(1,150))end
  end
  if mode.Id=='kit'and global.WinterSoulResumeBountyTeam then window.MonodyRuntime.Globals.WinterSoulKitInitialTeam=global.WinterSoulResumeBountyTeam;global.WinterSoulResumeBountyTeam=nil end
  local flag,name
  if mode.Id=='kit'then flag,name='WinterSoulResumeBounty','Auto bounty'
  elseif mode.Id=='gravity'then flag,name='WinterSoulResumeGravityBounty','Gravity bounty'
  elseif mode.Id=='fragments'then flag,name='WinterSoulResumeTiki','Tiki Kaitun'end
  if flag and global[flag]then
   if mode.Id=='gravity'and(global.WinterSoulResumeGravityConfig or global.WinterSoulResumeGravityStats)then
    window.MonodyRuntime:RestoreGravityResume(global.WinterSoulResumeGravityConfig,global.WinterSoulResumeGravityStats)
    global.WinterSoulResumeGravityConfig=nil;global.WinterSoulResumeGravityStats=nil
   end
   global[flag]=nil;local control=window:ResolveControl(name);if control then control:Set(true)end
  end
 end)
 return window
end
