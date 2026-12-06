-- Shared Winter UI/runtime. Each mode entry selects its own pages and profile.
return function(ctx,mode)
 local load=ctx.Load;local global=ctx.Session
 local secondary=ctx.SecondaryMode and ctx.Modes.ById[ctx.SecondaryMode]
 local profile=mode.Id..(secondary and('-'..secondary.Id)or'')
 local name=mode.Name..(secondary and(' + '..secondary.Name)or'')
 local sourceCatalog=load('MonodyCatalog.lua')
 if mode.Id=='farm'or(secondary and secondary.Id=='farm')then sourceCatalog=load('FarmCatalog.lua')(sourceCatalog)end
 local catalog=ctx.Modes.Catalog(sourceCatalog,mode.Id,secondary and secondary.Id)
 local has={};for _,tab in ipairs(catalog)do has[tab.Id]=true end
 local createRuntime=load('MonodyRuntime.lua')
 local window=load('Monody.lua')(ctx.Soul,ctx.Images,catalog,function(w)
  return createRuntime(w,{Folder='WinterSoul',Read=ctx.Read,LoaderURL='https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua?runtime='..ctx.Release,StartupFactory=load('Startup.lua'),FruitFactory=has.Fruits and load('FruitPreferences.lua')or nil,Asset=ctx.Asset})
 end,{Preview=ctx.Preview==true,ProfileKey=profile,ConfigSeed=ctx.ConfigSeed,ModeId=mode.Id,ModeName=name,Title='Winter Soul ('..name..')',SecondaryMode=secondary and secondary.Id,AvailableModes=ctx.Modes.List,OnCombine=ctx.Combine,BountyModes={kit=has.AutoBounty,gravity=has.AutoBountyGravity},SuppressInitialIntro=ctx.IntroPlayed==true,OnChangeMode=ctx.OpenPicker,
 IntroFactory=ctx.Config.CinematicIntro~=false and load('modules/ui/entrance.lua')or nil,IntroPack=function()return ctx.Fetch('assets/intro/winter-intro.bin')end})
 window.Release=ctx.Release:sub(1,12)
 if mode.Configure then mode.Configure(window,window.MonodyRuntime)end
 window.MonodyRuntime:PrepareStartup(global)
 local migrate=window.Options.MigrateConfig
 window.Options.MigrateConfig=function(saved)
  migrate(saved)
  if not has.AutoBounty then saved.Flags['AutoBounty/Auto bounty']=nil end
  if not has.AutoBountyGravity then saved.Flags['AutoBountyGravity/Gravity bounty']=nil end
  if not has.TikiKaitun then saved.Flags['TikiKaitun/Tiki Kaitun']=nil end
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
  if has.AutoBounty and global.WinterSoulResumeBountyTeam then window.MonodyRuntime.Globals.WinterSoulKitInitialTeam=global.WinterSoulResumeBountyTeam;global.WinterSoulResumeBountyTeam=nil end
  for _,entry in ipairs({{'AutoBounty','WinterSoulResumeBounty','Auto bounty'},{'AutoBountyGravity','WinterSoulResumeGravityBounty','Gravity bounty'},{'TikiKaitun','WinterSoulResumeTiki','Tiki Kaitun'}})do
   local page,flag,controlName=entry[1],entry[2],entry[3]
   if has[page]and global[flag]then
    if page=='AutoBountyGravity'and(global.WinterSoulResumeGravityConfig or global.WinterSoulResumeGravityStats)then
     window.MonodyRuntime:RestoreGravityResume(global.WinterSoulResumeGravityConfig,global.WinterSoulResumeGravityStats)
     global.WinterSoulResumeGravityConfig=nil;global.WinterSoulResumeGravityStats=nil
    end
    global[flag]=nil;local control=window:ResolveControl(controlName);if control then control:Set(true)end
   end
  end
 end)
 return window
end
