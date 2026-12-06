local teleportBootstrapQueued=false
local coordinatorResumeEnabled=false
local coordinatorResumeSettings
local flatResumePath='WinterSoul-Kit-Resume-'..tostring(LocalPlayer.UserId)..'.json'
local nativeIntentWriter=writeRunIntent
writeRunIntent=function(enabled)
nativeIntentWriter(enabled)
local saved={};for key,value in pairs(Settings)do if type(value)=='number'or type(value)=='string'or type(value)=='boolean'then saved[key]=value end end
for key,value in pairs(coordinatorResumeSettings or{})do saved[key]=value end
local active=(enabled or coordinatorResumeEnabled)and saved.ResumeAfterHop==true
if type(writefile)=='function'then pcall(writefile,flatResumePath,HttpService:JSONEncode({Enabled=active,Settings=saved,UserId=LocalPlayer.UserId}))end
if active and type(PersistBountyProfile)=='function'then pcall(PersistBountyProfile,'Kit',true)end
end
local function queueTeleportResume()
saveConfig(true)
writeRunIntent(STATE.Running)
if teleportBootstrapQueued then return true end
local queue=queue_on_teleport or queueonteleport or(syn and syn.queue_on_teleport)or(fluxus and fluxus.queue_on_teleport)
if type(queue)~='function'then recordLog('Hop','Automatic reload requires teleport queue support.');return false end
if type(readfile)~='function'or type(writefile)~='function'then return false end
local script=string.format([[local e=(getgenv and getgenv())or _G
local parsed,data=pcall(function()return game:GetService('HttpService'):JSONDecode(readfile(%q))end)
if parsed and type(data)=='table'then
 if data.Enabled~=true then return end
 e.WinterSoulResumeBountyTeam=data.Settings and data.Settings.Team
else
 local ok,wanted=pcall(readfile,%q);if not ok or wanted~='1'then return end
 local okConfig,native=pcall(function()return game:GetService('HttpService'):JSONDecode(readfile(%q))end)
 if okConfig and type(native)=='table'and type(native.Settings)=='table'then e.WinterSoulResumeBountyTeam=native.Settings.Team end
end
e.WinterSoulResumeBounty=true
loadstring(game:HttpGet(%q))()]],flatResumePath,runIntentPath,configPath,WinterSoulBootstrapURL or'https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua')
local ok,reason=pcall(queue,script)
if ok then teleportBootstrapQueued=true;recordLog('Hop','Sweet Bounty queued to reload and resume in the destination server.')
else recordLog('Hop','Could not queue automatic reload: '..tostring(reason))end
return ok
end
local hopVisited, hopFailure, hopStarted = {}, nil, false
local hopBusy, browserBusy = false, false
local hopGeneration=0
