local teleportBootstrapQueued=false
local function queueTeleportResume()
saveConfig(true)
writeRunIntent(STATE.Running)
if teleportBootstrapQueued then return true end
local queue=queue_on_teleport or queueonteleport or(syn and syn.queue_on_teleport)or(fluxus and fluxus.queue_on_teleport)
if type(queue)~='function'then recordLog('Hop','Automatic reload requires teleport queue support.');return false end
if type(readfile)~='function'or type(writefile)~='function'then return false end
local script=string.format([[local ok,wanted=pcall(readfile,%q)
if not ok or wanted~='1'then return end
local e=(getgenv and getgenv())or _G
local parsed,data=pcall(function()return game:GetService('HttpService'):JSONDecode(readfile(%q))end)
if parsed and type(data)=='table'and type(data.Settings)=='table'then e.WinterSoulResumeBountyTeam=data.Settings.Team end
e.WinterSoulResumeBounty=true
loadstring(game:HttpGet('https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua'))()]],runIntentPath,configPath)
local ok,reason=pcall(queue,script)
if ok then teleportBootstrapQueued=true;recordLog('Hop','Sweet Bounty queued to reload and resume in the destination server.')
else recordLog('Hop','Could not queue automatic reload: '..tostring(reason))end
return ok
end
local hopVisited, hopFailure, hopStarted = {}, nil, false
local hopBusy, browserBusy = false, false
local hopGeneration=0
