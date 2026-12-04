-- Self-contained teleport continuation; does not load a second full Winter Soul UI.
return function(scopeSource,moduleSource,settings,intent)
 local prefix=string.format('local scopeSource=%q\nlocal moduleSource=%q\nlocal initial=%q\n',scopeSource,moduleSource,game:GetService('HttpService'):JSONEncode(settings))
 prefix..='local intentPath='..(intent and string.format('%q',intent)or'nil')..'\n'
 local body=[==[
local function build(config)
 return string.format('local scopeSource=%q\nlocal moduleSource=%q\nlocal initial=%q\n',scopeSource,moduleSource,game:GetService('HttpService'):JSONEncode(config))..'local intentPath='..(intentPath and string.format('%q',intentPath)or'nil')..'\nlocal BODY='..string.format('%q',BODY)..'\n'..BODY
end
if intentPath then local ok,value=pcall(readfile,intentPath);if not ok or value~='1'then return end end
local g=(getgenv and getgenv())or _G
if g.WinterSoulStreamingCleanup then pcall(g.WinterSoulStreamingCleanup)end
local scope=loadstring(scopeSource)().new()
local base=getfenv()
local env=setmetatable({Scope=scope,task=scope.Task,Instance={new=function(class,parent)return scope:New(class,parent)end}},{__index=base})
env.StreamingIntent=function(enabled)if intentPath and type(writefile)=='function'then pcall(writefile,intentPath,enabled and'1'or'0')end end
env.StreamingStop=function()env.StreamingIntent(false)end
env.StreamingQueue=function(config)
 local queue=queue_on_teleport or(syn and syn.queue_on_teleport)
 if queue then queue(build(config))end
end
local fn=loadstring(moduleSource);setfenv(fn,env);local module=fn()
for key,value in pairs(game:GetService('HttpService'):JSONDecode(initial))do module.Config[key]=value end
module.SetEnabled(true)
g.WinterSoulStreamingCleanup=function()module.SetEnabled(false);scope:Destroy()end
]==]
 local literal='local BODY='..string.format('%q',body)..'\n'
 return prefix..literal..body
end
