if not game:IsLoaded()then game.Loaded:Wait()end
local global=(getgenv and getgenv())or _G
if global.DarlingGravityBounty and global.DarlingGravityBounty.Destroy then global.DarlingGravityBounty:Destroy()end
local services={}
for _,name in {'Players','RunService','Workspace','ReplicatedStorage','VirtualInputManager','UserInputService','TweenService','CoreGui','HttpService','TeleportService'}do services[name]=game:GetService(name)end
local app
app=createApp(services,{UI=createUI,KitLifecycle=true,Config=global.GravityBountyConfig,Resume=global.GravityBountyResume,
 ResumeStats=global.GravityBountyResumeStats,OnDestroy=function()if global.DarlingGravityBounty==app then global.DarlingGravityBounty=nil end end})
global.DarlingGravityBounty=app;global.GravityBountyResume=nil;global.GravityBountyResumeStats=nil
return app
