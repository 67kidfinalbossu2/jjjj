-- Darling Gravity Bounty v0.3.1.
-- Native Gravity protocol adapted from the user-supplied RJR source.

local createKitScope=(function()
-- Ownership for imported features. No update loop and no automatic feature startup.
local Scope={};Scope.__index=Scope
local hiddenGuis=setmetatable({},{__mode="k"})
function Scope.new()
    local self=setmetatable({Connections={},Threads={},Objects={},Drawings={},Hooks={},ThreadByRef=setmetatable({},{__mode="k"}),Tweens={},Bound={},Destroyed=false},Scope)
    local tasks={wait=task.wait}
    tasks.cancel=function(thread)
        local token=self.ThreadByRef[thread];if token then self.Threads[token]=nil;self.ThreadByRef[thread]=nil end
        return task.cancel(thread)
    end
    local function schedule(mode,delay,fn,...)
        if self.Destroyed then return nil end
        local args=table.pack(...);local token={};self.Threads[token]=true
        local function run()
            if not self.Destroyed then
                local ok,err=pcall(fn,table.unpack(args,1,args.n));if not ok and not self.Destroyed then if self.OnError then pcall(self.OnError,err)end;warn('[Winter Soul feature] '..tostring(err)) end
            end
            self.Threads[token]=nil;if token.Thread then self.ThreadByRef[token.Thread]=nil end
        end
        if mode=='spawn' then token.Thread=task.spawn(run)
        elseif mode=='defer' then token.Thread=task.defer(run)
        else token.Thread=task.delay(delay,run) end
        if self.Threads[token] then self.ThreadByRef[token.Thread]=token end
        return token.Thread
    end
    tasks.spawn=function(fn,...) return schedule('spawn',0,fn,...) end
    tasks.defer=function(fn,...) return schedule('defer',0,fn,...) end
    tasks.delay=function(n,fn,...) return schedule('delay',n,fn,...) end
    self.Task=tasks
    self.TweenService={Create=function(_,object,info,properties)
        local t=game:GetService("TweenService"):Create(object,info,properties);self.Tweens[t]=true
        t.Completed:Once(function() self.Tweens[t]=nil end);return t
    end}
    return self
end
function Scope:Connect(signal,callback)
    assert(not self.Destroyed,'Feature has been destroyed')
    self.ConnectionAdds=(self.ConnectionAdds or 0)+1
    if self.ConnectionAdds%64==0 then for i=#self.Connections,1,-1 do if not self.Connections[i].Connected then table.remove(self.Connections,i) end end end
    local c=signal:Connect(function(...) if not self.Destroyed then return callback(...) end end)
    self.Connections[#self.Connections+1]=c;return c
end
function Scope:New(class,parent)
    assert(not self.Destroyed,'Feature has been destroyed')
    local object=Instance.new(class);if object:IsA("GuiObject")or class=="ScreenGui"then object.AutoLocalize=false end;object:SetAttribute("WinterSoulOwned",true);self.Objects[object]=true
    if class=='ScreenGui'and self.HideFirstScreen then object.Enabled=false;self.HideFirstScreen=false end
    object.Destroying:Once(function() self.Objects[object]=nil end)
    if parent then object.Parent=parent end
    return object
end
function Scope:BindToRenderStep(name,priority,callback)
    self.Bound[name]=true
    game:GetService("RunService"):BindToRenderStep(name,priority,function(...) if not self.Destroyed then callback(...) end end)
end
function Scope:UnbindFromRenderStep(name)
    self.Bound[name]=nil;game:GetService("RunService"):UnbindFromRenderStep(name)
end
function Scope:HideGui(gui)
    if self.Destroyed or gui.Name=='WinterSoul'or gui:GetAttribute('WinterSoulOwned')then return end
    local record=hiddenGuis[gui]
    if not record then record={Enabled=gui.Enabled,Owners={}};hiddenGuis[gui]=record end
    record.Owners[self]=true;self.HiddenGuis=self.HiddenGuis or {};self.HiddenGuis[gui]=true
    gui.Enabled=false
end
function Scope:ShowGui(gui)
    local record=hiddenGuis[gui]
    if not record or not record.Owners[self]then return end
    record.Owners[self]=nil
    if self.HiddenGuis then self.HiddenGuis[gui]=nil end
    if not next(record.Owners)then hiddenGuis[gui]=nil;pcall(function()gui.Enabled=record.Enabled end)end
end
function Scope:ReleaseGuis()
    for gui in pairs(self.HiddenGuis or{})do self:ShowGui(gui)end
end
function Scope:Destroy()
    if self.Destroyed then return end;self.Destroyed=true
    for name in pairs(self.Bound) do pcall(function() game:GetService("RunService"):UnbindFromRenderStep(name) end) end
    for t in pairs(table.clone(self.Tweens)) do pcall(function() t:Cancel() end) end
    for _,c in ipairs(self.Connections) do pcall(function() c:Disconnect() end) end
    for token in pairs(self.Threads) do if token.Thread and token.Thread~=coroutine.running() then pcall(task.cancel,token.Thread) end end
    for object in pairs(self.Drawings) do pcall(function() if object.Remove then object:Remove() elseif object.Destroy then object:Destroy() end end) end
    for object in pairs(table.clone(self.Objects)) do pcall(function() object:Destroy() end) end
    for i=#self.Hooks,1,-1 do pcall(self.Hooks[i]) end
    self:ReleaseGuis()
    table.clear(self.Threads);table.clear(self.ThreadByRef);table.clear(self.Connections);table.clear(self.Objects);table.clear(self.Drawings);table.clear(self.Hooks);table.clear(self.Bound);table.clear(self.Tweens)
end
return Scope

end)()
local createKitBounty=function(driver)
local Scope=driver.Scope
local private=driver.Globals
local getgenv=function()return private end
local _G=private
local tick=tick or os.clock
local function namespaced(fn)
 if type(fn)~='function'then return nil end
 return function(path,...)return fn(path:gsub('^SweetBounty','SweetGravityBounty'),...)end
end
local readfile,writefile,isfile,makefolder=namespaced(readfile),namespaced(writefile),namespaced(isfile),namespaced(makefolder)
-- Supplied bounty core; original UI replaced by Winter Soul controls.
local function createBountyEngine(driver)
local engineAlive=true
local cancelHealthRetreat
local resumeNearbyHunt
local refreshKitOneShot,stopKitOneShot
local combatSignalState,combatRemote,combatRemoteConnection
local userSkipped={}
local notificationSink
local logSink,lastLoggedTarget
local eventLogs={}
local function recordLog(kind,message)
message=tostring(message or ''):sub(1,400)
local previous=eventLogs[#eventLogs]
if previous and previous.Kind==kind and previous.Message==message and tick()-previous.At<3 then
previous.Count=previous.Count+1;previous.At=tick()
else
eventLogs[#eventLogs+1]={Kind=kind,Message=message,At=tick(),Count=1}
if #eventLogs>120 then table.remove(eventLogs,1)end
end
if logSink then pcall(logSink)end
end
local nativeTask=task
local engineTasks,engineConnections={},{}
local function ownedConnect(signal,callback)
local connection=Scope:Connect(signal,function(...)if engineAlive then return callback(...)end end)
engineConnections[#engineConnections+1]=connection;return connection
end
local task=setmetatable({},{__index=nativeTask})
for _,method in ipairs({'spawn','defer'})do task[method]=function(fn,...)
local thread=nativeTask[method](function(...)if engineAlive then return fn(...)end end,...)
engineTasks[#engineTasks+1]=thread;return thread
end end
task.delay=function(seconds,fn,...)
local thread=nativeTask.delay(seconds,function(...)if engineAlive then return fn(...)end end,...)
engineTasks[#engineTasks+1]=thread;return thread
end
local Players              = game:GetService("Players")
local RunService           = game:GetService("RunService")
local TweenService         = Scope.TweenService
local UserInputService     = game:GetService("UserInputService")
local ReplicatedStorage    = game:GetService("ReplicatedStorage")
local TeleportService      = game:GetService("TeleportService")
local StarterGui           = game:GetService("StarterGui")
local HttpService          = game:GetService("HttpService")
local VirtualInputManager  = game:GetService("VirtualInputManager")
local CollectionService    = game:GetService("CollectionService")
local Workspace            = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:FindFirstChildOfClass("PlayerGui")
local Remotes, CommF, CommE
local function refreshRemotes()
Remotes = ReplicatedStorage:FindFirstChild("Remotes")
CommF = Remotes and Remotes:FindFirstChild("CommF_")
CommE = Remotes and Remotes:FindFirstChild("CommE")
if combatRemote~=CommE then
if combatRemoteConnection then combatRemoteConnection:Disconnect();combatRemoteConnection=nil end
combatRemote=CommE;combatSignalState=nil
if CommE then combatRemoteConnection=ownedConnect(CommE.OnClientEvent,function(kind,value)
if kind=='InCombat'and type(value)=='boolean'then
combatSignalState=value
recordLog('Combat',value and'Combat active.'or'Combat cleared by the game.')
end
end)end
end
end
refreshRemotes()
ownedConnect(ReplicatedStorage.DescendantAdded, refreshRemotes)
ownedConnect(ReplicatedStorage.DescendantRemoving, function() task.defer(refreshRemotes) end)
local SESSION = tick()
local function isCurrentSession() return getgenv().AB_Session == SESSION end
getgenv().AB_Session = SESSION
local function Notify(text,isGood)
recordLog(isGood and 'Info' or 'Notice',tostring(text or ''))
if notificationSink then pcall(notificationSink,tostring(text or ''),isGood)end
end
local Settings = {
Team            = "Marines",
MinLevel        = 100,
MinBounty       = 1000000,
MaxDist         = 5000,
TeamCheck       = true,
SafeZoneCheck   = true,
FarSpeed        = 185,
NearSpeed       = 250,
FruitM1Enabled  = true,
FruitM1Interval = 0.1,
MeleeEnabled    = true,
MeleeInterval   = 0.1,
VoidVector      = Vector3.new(-1e38, -1e38, -1e38),
MeleeLock       = true,
TweenSpeed      = 185,
FlyUpHeight     = 30000,
CombatWaitMax   = 20,
HopMinPlayers   = 1,
HopMaxPlayers   = 12,
HopMaxAttempts  = 5,
HopCheckDelay   = 4,
NoTargetTimeout = 15,
AutoBuso        = true,
AutoV3          = true,
AutoV4          = false,
AutoInstinct    = false,
AutoPvPOnDeath  = true,
}
getgenv().AB_Settings = Settings
Settings.HealthRetreatEnabled = true
Settings.RetreatAtHP = 3000
Settings.ReturnAtHP = 5000
Settings.RetreatHeight = 1800
Settings.RetreatSpeed = 600
Settings.MaxDist = 30000
Settings.ESPEnabled = false
Settings.ESPNames = true
Settings.ESPHealth = true
Settings.ESPDistance = true
Settings.ESPOutline = true
Settings.ScanWholeServer = true
Settings.AutoServerHop = true
Settings.NoTargetTimeout = 5
Settings.HopCooldownSeconds = 45
Settings.IdleMinHeight = 500
Settings.IdleRiseDistance = 250
Settings.EmptyServerDelay = 0
Settings.HopAscentSpeed = 350
Settings.SkipTargetSeconds = 60
Settings.ResumeAfterHop = true
Settings.WebhookEnabled = false
Settings.WebhookURL = ''
Settings.WebhookInterval = 300
Settings.LowEffects = true
Settings.GraphicsFlags = true
Settings.AntiSeat = true
Settings.CloseRangeAttacks = true
Settings.KitOneShot = false
local runIntentPath='SweetBounty/resume-'..tostring(LocalPlayer.UserId)..'.txt'
local function writeRunIntent(enabled)
if not writefile then return end
pcall(function()
if makefolder then pcall(makefolder,'SweetBounty')end
writefile(runIntentPath,enabled and Settings.ResumeAfterHop and'1'or'0')
end)
end
local settingRanges = {
MinLevel={1,10000},MinBounty={0,1000000000},MaxDist={100,30000},
FarSpeed={50,700},NearSpeed={50,700},TweenSpeed={50,700},
FruitM1Interval={.05,2},MeleeInterval={.05,2},FlyUpHeight={500,30000},
CombatWaitMax={0,90},HopMinPlayers={1,12},HopMaxPlayers={1,12},
HopMaxAttempts={1,10},HopCheckDelay={2,30},NoTargetTimeout={0,300},HopCooldownSeconds={30,300},
RetreatAtHP={100,20000},ReturnAtHP={200,25000},RetreatHeight={500,10000},RetreatSpeed={200,900},IdleMinHeight={100,3000},IdleRiseDistance={50,1500},EmptyServerDelay={0,30},SkipTargetSeconds={5,300},HopAscentSpeed={50,700},WebhookInterval={60,3600}
}
local viewSettings = {PlayerSort='Nearest',PlayerSearch='',CompactNumbers=true,ShowDim=true}
local configPath = 'SweetBounty/config-'..tostring(LocalPlayer.UserId)..'.json'
local configSaveThread
local configStatus = {Loaded=false,Saved=false,Error=nil}
local function validSetting(key,value)
if key=='WebhookURL'then return type(value)=='string'and #value<=512 and(value==''or value:match('^https://discord%.com/api/webhooks/%d+/[%w_%-]+$')~=nil or value:match('^https://discordapp%.com/api/webhooks/%d+/[%w_%-]+$')~=nil)end
if key=='Team'then return value=='Pirates'or value=='Marines'end
if type(Settings[key])=='boolean'then return type(value)=='boolean'end
local range=settingRanges[key]
return range and type(value)=='number'and value==value and math.abs(value)<math.huge
end
local function applySetting(key,value)
if not validSetting(key,value)then return false end
if settingRanges[key]then value=math.clamp(value,settingRanges[key][1],settingRanges[key][2])end
Settings[key]=value
return true
end
local function normalizeSettings()
Settings.ReturnAtHP=math.max(Settings.RetreatAtHP+100,Settings.ReturnAtHP)
Settings.HopMaxPlayers=math.max(Settings.HopMinPlayers,Settings.HopMaxPlayers)
end
local function loadConfig()
if not readfile then return end
for _,path in ipairs({configPath,configPath..'.bak'})do
local ok,decoded=pcall(function()return HttpService:JSONDecode(readfile(path))end)
if ok and type(decoded)=='table'and type(decoded.Settings)=='table'and tonumber(decoded.UserId)==LocalPlayer.UserId then
for key,value in pairs(decoded.Settings)do applySetting(key,value)end
if type(decoded.View)=='table'then for key,value in pairs(decoded.View)do if type(viewSettings[key])==type(value)then viewSettings[key]=value end end end
if(tonumber(decoded.Version)or 0)<3 then
if Settings.IdleMinHeight<=100 then Settings.IdleMinHeight=500 end
Settings.AutoServerHop=true
end
if(tonumber(decoded.Version)or 0)<4 then Settings.EmptyServerDelay=0 end
if(tonumber(decoded.Version)or 0)<5 and Settings.RetreatSpeed<=700 then Settings.RetreatSpeed=1200 end
if(tonumber(decoded.Version)or 0)<6 then Settings.MaxDist=30000;Settings.NoTargetTimeout=5 end
if(tonumber(decoded.Version)or 0)<7 and Settings.RetreatSpeed>=900 then Settings.RetreatSpeed=600 end
normalizeSettings();configStatus.Loaded=true;return
end
end
end
local function saveConfig(immediate)
if configSaveThread then pcall(task.cancel,configSaveThread);configSaveThread=nil end
local function write()
configSaveThread=nil
local ok,reason=pcall(function()
assert(type(writefile)=='function','This executor does not provide writefile')
if makefolder then pcall(makefolder,'SweetBounty')end
local values={}
for key,value in pairs(Settings)do if validSetting(key,value)then values[key]=value end end
local encoded=HttpService:JSONEncode({Version=7,UserId=LocalPlayer.UserId,Settings=values,View=viewSettings})
if readfile then
local had,previous=pcall(readfile,configPath)
if had and type(previous)=='string'then
local valid=pcall(function()assert(type(HttpService:JSONDecode(previous))=='table')end)
if valid then writefile(configPath..'.bak',previous)end
end
end
writefile(configPath,encoded)
end)
configStatus.Saved=ok;configStatus.Error=not ok and tostring(reason)or nil
return ok,reason
end
if immediate then return write()end
configSaveThread=task.delay(.3,write)
end
loadConfig()
local STATE = {
Running          = false,
Target           = nil,
ManualTarget     = nil,
TweenObj         = nil,
PartTele         = nil,
PartTeleConn     = nil,
NoclipConn       = nil,
LastTargetAt     = 0,
ReachedTarget    = false,
Killed           = {},
Earned           = 0,
StartBounty      = 0,
MeleeLockConn    = nil,
LastMeleeSwap    = 0,
FruitThread      = nil,
MeleeThread      = nil,
LastMeleeSwing   = 0,
NoTargetSince    = nil,
FlyingUp         = false,
WaitingToHop     = false,
HopCooldown      = 0,
TweenTPCount     = 0,
}
local function getCurrentTeam()
if LocalPlayer.Team and LocalPlayer.Team.Name ~= "" then
return LocalPlayer.Team.Name
end
local d = LocalPlayer:FindFirstChild("Data")
local tv = d and d:FindFirstChild("Team")
if tv and tostring(tv.Value) ~= "" then return tostring(tv.Value) end
return nil
end
local function ensureTeam()
if driver and driver.EnsureTeam then driver.EnsureTeam();return end
local cur = getCurrentTeam()
if cur == Settings.Team then return end
pcall(function()
ReplicatedStorage.Remotes.CommF_:InvokeServer("SetTeam", Settings.Team)
end)
end
task.spawn(function()
while task.wait(5) do pcall(ensureTeam) end
end)
ownedConnect(LocalPlayer.CharacterAdded,function()
task.wait(2)
pcall(ensureTeam)
end)
local function getPlayerBounty(p)
if not p then return 0 end
local ls = p:FindFirstChild("leaderstats")
if not ls then return 0 end
local b = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty") or ls:FindFirstChild("Honor")
return b and tonumber(b.Value) or 0
end
local function getPlayerLevel(p)
if not p then return 0 end
local lvl = 0
local d = p:FindFirstChild("Data")
if d and d:FindFirstChild("Level") then lvl = tonumber(d.Level.Value) or 0 end
if lvl <= 0 then
local ls = p:FindFirstChild("leaderstats")
if ls then
local l = ls:FindFirstChild("Level") or ls:FindFirstChild("Lvl")
if l then lvl = tonumber(l.Value) or 0 end
end
end
return lvl
end
local function isAlly(player)
if not player or player == LocalPlayer then return false end
local ok, isA = pcall(function()
local pg = LocalPlayer:FindFirstChild("PlayerGui")
local main = pg and pg:FindFirstChild("Main")
local allies = main and main:FindFirstChild("Allies")
local container = allies and allies:FindFirstChild("Container")
local list = container and container:FindFirstChild("Allies")
local scroll = list and list:FindFirstChild("ScrollingFrame")
if scroll and scroll:FindFirstChild(player.Name, true) then return true end
return false
end)
return ok and isA == true
end
local function isEnemy(player)
if not player or player == LocalPlayer then return false end
if isAlly(player) then return false end
local myTeam, tTeam = LocalPlayer.Team, player.Team
if myTeam and tTeam and myTeam.Name == "Marines" and tTeam.Name == "Marines" then
return false
end
return true
end
local function inSafeZone(p)
if not p then return false end
local ok, inZone = pcall(function()
local char = p.Character
if not char then return false end
if char:FindFirstChildOfClass("ForceField") then return true end
for _, attr in ipairs({"SafeZone", "InSafeZone", "SafeZoneShield"}) do
if char:GetAttribute(attr) == true then return true end
if p:GetAttribute(attr) == true then return true end
end
return false
end)
return ok and inZone == true
end
local function hasPvPEnabled(p)
if not p then return false end
local ok, on = pcall(function()
if p:GetAttribute("PvpDisabled") == true then return false end
local char = p.Character
if char and char:GetAttribute("PvpDisabled") == true then return false end
return true
end)
return ok and on == true
end
local function isTargetValid(p, maxDist)
if not p or p == LocalPlayer or not p.Character or not p.Character.Parent then return false end
local lvl = getPlayerLevel(p)
local bounty = getPlayerBounty(p)
if not (lvl >= Settings.MinLevel or bounty >= Settings.MinBounty) then return false end
local char = p.Character
local hum = char:FindFirstChildOfClass("Humanoid")
local hrp = char:FindFirstChild("HumanoidRootPart")
if not hum or hum.Health <= 0 or not hrp then return false end
if Settings.SafeZoneCheck then
if inSafeZone(p) then return false end
if not hasPvPEnabled(p) then return false end
end
if Settings.TeamCheck and not isEnemy(p) then return false end
local myChar = LocalPlayer.Character
local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
if not myHrp then return false end
local dist = (hrp.Position - myHrp.Position).Magnitude
if dist > (maxDist or Settings.MaxDist) then return false end
return true, dist, char, hrp
end
local validateTargetInRange=isTargetValid
isTargetValid=function(who,distance)
local skipUntil=userSkipped[who]
if skipUntil then
if tick()<skipUntil then return false end
userSkipped[who]=nil
end
if driver and driver.Validate then return driver.Validate(who,distance)end
local valid,_,char,root=validateTargetInRange(who,math.huge)
if not valid then return false end
local own=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild('HumanoidRootPart')
if not own then return false end
local dx,dz=root.Position.X-own.Position.X,root.Position.Z-own.Position.Z
local horizontal=math.sqrt(dx*dx+dz*dz)
if horizontal>math.min(30000,Settings.MaxDist,distance or Settings.MaxDist)then return false end
return true,horizontal,char,root
end
-- A missing/protected target is not a death. Hold its identity briefly for Portal X/streaming.
local function waitForTarget(who)
if not who or not who.Parent or STATE.Killed[who]then STATE.TargetSuspended=nil;STATE.TargetMissingAt=nil;return false end
local char=who.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
if hum and hum.Health<=0 then STATE.TargetSuspended=nil;STATE.TargetMissingAt=nil;return false end
local ok,valid=pcall(isTargetValid,who,Settings.MaxDist+500)
if ok and valid then STATE.TargetSuspended=nil;STATE.TargetMissingAt=nil;return false end
local temporary=char and char:FindFirstChild('TempSafeZone')
local unavailable=not char or not char.Parent or not char:FindFirstChild('HumanoidRootPart')or not hum
    or(temporary and(not temporary:IsA('BoolValue')or temporary.Value==true))
if not unavailable then STATE.TargetSuspended=nil;STATE.TargetMissingAt=nil;return false end
STATE.TargetMissingAt=STATE.TargetMissingAt or tick()
if tick()-STATE.TargetMissingAt>=10 then STATE.TargetSuspended=nil;return false end
STATE.TargetSuspended=true;STATE.NoTargetSince=nil
STATE.ScanStatus='Waiting for target to reappear'
if STATE.TweenObj then STATE.TweenObj:Cancel();STATE.TweenObj=nil end
return true
end
local function allPlayersKilled()
local totalEnemies = 0
local killedOrInvalid = 0
for _, p in ipairs(Players:GetPlayers()) do
if p ~= LocalPlayer and isEnemy(p) then
totalEnemies = totalEnemies + 1
if STATE.Killed[p] or not isTargetValid(p, Settings.MaxDist) then
killedOrInvalid = killedOrInvalid + 1
end
end
end
if totalEnemies == 0 then return true end
return killedOrInvalid >= totalEnemies
end
local function inCombat()
local ok, result = pcall(function()
local pg = LocalPlayer:FindFirstChild("PlayerGui")
local main = pg and pg:FindFirstChild("Main")
local bList = main and main:FindFirstChild("BottomHUDList")
local ic = bList and bList:FindFirstChild("InCombat")
if ic and ic.Visible then
local text = string.lower(ic.Text or "")
if string.find(text, "risk") or string.find(text, "combat") then
return true
end
end
return false
end)
return ok and result == true
end
inCombat=function()
local char=LocalPlayer.Character
local native=char and char:GetAttribute('InCombat')
if type(native)=='boolean'then return native end
if type(combatSignalState)=='boolean'then return combatSignalState end
local pg=LocalPlayer:FindFirstChildOfClass('PlayerGui')
local main=pg and pg:FindFirstChild('Main')
local bottom=main and main:FindFirstChild('BottomHUDList')
local notice=bottom and bottom:FindFirstChild('InCombat')
if not notice or notice.Visible~=true then return false end
local parent=notice.Parent
while parent and parent~=pg do
if parent:IsA('GuiObject')and parent.Visible==false then return false end
if parent:IsA('ScreenGui')and parent.Enabled==false then return false end
parent=parent.Parent
end
return true
end
ownedConnect(LocalPlayer.CharacterAdded,function()combatSignalState=nil end)
local function cleanupMovement()
if STATE.PartTeleConn then pcall(function() STATE.PartTeleConn:Disconnect() end); STATE.PartTeleConn = nil end
if STATE.TweenObj then pcall(function() STATE.TweenObj:Cancel() end); STATE.TweenObj = nil end
if STATE.PartTele then pcall(function() STATE.PartTele:Destroy() end); STATE.PartTele = nil end
if STATE.NoclipConn then pcall(function() STATE.NoclipConn:Disconnect() end); STATE.NoclipConn = nil end
end
local function startNoclip()
if STATE.NoclipConn then return end
STATE.NoclipConn = ownedConnect(RunService.Stepped,function()
if not STATE.Running then return end
local char = LocalPlayer.Character
if char then
for _, p in ipairs(char:GetDescendants()) do
if p:IsA("BasePart") and p.CanCollide then
p.CanCollide = false
end
end
end
end)
end
local function TweenTo(targetCF)
if not STATE.Running then return end
local char = LocalPlayer.Character
if not char then return end
local hrp = char:FindFirstChild("HumanoidRootPart")
local hum = char:FindFirstChildOfClass("Humanoid")
if not hrp or not hum or hum.Health <= 0 then return end
if typeof(targetCF) ~= "CFrame" then return end
local distance = (targetCF.Position - hrp.Position).Magnitude
STATE.TweenTPCount = STATE.TweenTPCount + 1
startNoclip()
if distance <= 25 then
if STATE.TweenObj then pcall(function() STATE.TweenObj:Cancel() end); STATE.TweenObj = nil end
local speed = STATE.ReachedTarget and Settings.NearSpeed or Settings.FarSpeed
local newCF = hrp.CFrame:Lerp(targetCF, math.min(1, speed * 0.016 / math.max(distance, 0.001)))
hrp.CFrame = newCF
if STATE.PartTele and STATE.PartTele.Parent then STATE.PartTele.CFrame = newCF end
return
end
if not (STATE.PartTele and STATE.PartTele.Parent == char) then
local stale = char:FindFirstChild("PartTele")
if stale then stale:Destroy() end
if STATE.PartTeleConn then STATE.PartTeleConn:Disconnect(); STATE.PartTeleConn = nil end
local pt = Instance.new("Part")
pt.Size = Vector3.new(10, 1, 10)
pt.Name = "PartTele"
pt.Anchored = true
pt.Transparency = 1
pt.CanCollide = false
pt.CFrame = hrp.CFrame
pt.Parent = char
STATE.PartTele = pt
STATE.PartTeleConn = ownedConnect(pt:GetPropertyChangedSignal("CFrame"),function()
if STATE.Running and LocalPlayer.Character == char then
local h = char:FindFirstChild("HumanoidRootPart")
if h then
h.CFrame = pt.CFrame
h.AssemblyLinearVelocity = Vector3.zero
end
end
end)
end
local pt = STATE.PartTele
pt.Anchored = true
pt.CanCollide = false
if (pt.Position - hrp.Position).Magnitude > 40 then pt.CFrame = hrp.CFrame end
if STATE.TweenObj then pcall(function() STATE.TweenObj:Cancel() end) end
local speed = Settings.TweenSpeed
local duration = math.max(distance / speed, 0.05)
STATE.TweenObj = TweenService:Create(pt, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = targetCF })
STATE.TweenObj:Play()
end
local function forceTPToPlayer(player)
if not player or not player.Character then return false end
local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
local tHrp = player.Character:FindFirstChild("HumanoidRootPart")
if not hrp or not tHrp then return false end
local targetCF = tHrp.CFrame * CFrame.new(0, 0, -3)
pcall(function()
hrp.Velocity = Vector3.zero
hrp.AssemblyLinearVelocity = Vector3.zero
hrp.AssemblyAngularVelocity = Vector3.zero
end)
pcall(function()
hrp.CFrame = targetCF
end)
pcall(function()
hrp.AssemblyLinearVelocity = Vector3.zero
hrp.AssemblyAngularVelocity = Vector3.zero
end)
return true
end
local function flyUp()
local char = LocalPlayer.Character
if not char then return end
local hrp = char:FindFirstChild("HumanoidRootPart")
if not hrp then return end
local targetPos = hrp.Position + Vector3.new(0, Settings.FlyUpHeight, 0)
local pt = STATE.PartTele
if not pt or not pt.Parent then
pt = Instance.new("Part")
pt.Size = Vector3.new(10, 1, 10)
pt.Name = "PartTele"
pt.Anchored = true
pt.Transparency = 1
pt.CanCollide = false
pt.CFrame = hrp.CFrame
pt.Parent = char
STATE.PartTele = pt
if STATE.PartTeleConn then STATE.PartTeleConn:Disconnect() end
STATE.PartTeleConn = ownedConnect(pt:GetPropertyChangedSignal("CFrame"),function()
if STATE.Running and LocalPlayer.Character == char then
local h = char:FindFirstChild("HumanoidRootPart")
if h then
h.CFrame = pt.CFrame
h.AssemblyLinearVelocity = Vector3.zero
end
end
end)
end
if STATE.TweenObj then pcall(function() STATE.TweenObj:Cancel() end) end
local duration = Settings.FlyUpHeight / Settings.FarSpeed
STATE.TweenObj = TweenService:Create(pt, TweenInfo.new(duration, Enum.EasingStyle.Linear), { CFrame = CFrame.new(targetPos) })
STATE.TweenObj:Play()
print("[AB]  Flying up to " .. Settings.FlyUpHeight)
end
local MELEE_KEYWORDS = {
"godhuman", "electric claw", "superhuman", "dragon talon", "death step",
"sharkman karate", "combat", "black leg", "electro", "fishman karate",
"dragon breath", "sanguine", "claw"
}
local function isMeleeTool(tool)
if not tool or not tool:IsA("Tool") then return false end
if tool.ToolTip == "Melee" then return true end
local name = string.lower(tool.Name)
for _, kw in ipairs(MELEE_KEYWORDS) do
if string.find(name, kw) then return true end
end
return false
end
local function findMeleeTool()
local char = LocalPlayer.Character
local bp = LocalPlayer:FindFirstChildOfClass("Backpack")
if char then
for _, t in ipairs(char:GetChildren()) do
if t:IsA("Tool") and isMeleeTool(t) then return t end
end
end
if bp then
for _, t in ipairs(bp:GetChildren()) do
if t:IsA("Tool") and isMeleeTool(t) then return t end
end
end
return nil
end
local function enforceMeleeLock()
if not Settings.MeleeLock or not STATE.Running then return end
local now = tick()
if now - STATE.LastMeleeSwap < 0.2 then return end
local char = LocalPlayer.Character
if not char then return end
local equipped = char:FindFirstChildOfClass("Tool")
if equipped and isMeleeTool(equipped) then return end
STATE.LastMeleeSwap = now
local melee = findMeleeTool()
if not melee then return end
local hum = char:FindFirstChildOfClass("Humanoid")
if hum then pcall(function() hum:EquipTool(melee) end) end
end
local function startMeleeLockWatcher()
if STATE.MeleeLockConn then return end
STATE.MeleeLockConn = ownedConnect(RunService.Heartbeat,function()
if not STATE.Running then return end
enforceMeleeLock()
end)
end
local function stopMeleeLockWatcher()
if STATE.MeleeLockConn then
pcall(function() STATE.MeleeLockConn:Disconnect() end)
STATE.MeleeLockConn = nil
end
end
local function getPlayerFruit()
local char = LocalPlayer.Character
if not char then return nil end
for _, tool in pairs(char:GetChildren()) do
if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then return tool end
end
local bp = LocalPlayer:FindFirstChild("Backpack")
if bp then
for _, tool in pairs(bp:GetChildren()) do
if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then return tool end
end
end
return nil
end
local function canAttackCurrentTarget()
if(STATE.V4PriorityUntil or 0)>tick()then return false end
if not Settings.CloseRangeAttacks then return true end
if not STATE.Running or STATE.HealthRetreat or STATE.FlyingUp or STATE.WaitingToHop then return false end
local target=STATE.Target
if not target or STATE.Killed[target]then return false end
local own=LocalPlayer.Character
local root=own and own:FindFirstChild('HumanoidRootPart')
local hum=own and own:FindFirstChildOfClass('Humanoid')
if not root or not hum or hum.Health<=0 then return false end
local valid,_,_,targetRoot=isTargetValid(target,Settings.MaxDist)
if not valid or not targetRoot then return false end
return(targetRoot.Position-root.Position).Magnitude<=60
end
local function startFruitFastAttack()
if STATE.FruitThread then task.cancel(STATE.FruitThread) end
STATE.FruitThread = task.spawn(function()
while STATE.Running do
task.wait(Settings.FruitM1Interval)
if not Settings.FruitM1Enabled then continue end
if STATE.FlyingUp or STATE.WaitingToHop then continue end
if Settings.CloseRangeAttacks and not canAttackCurrentTarget()then continue end
if Settings.KitOneShot then continue end
local fruit = getPlayerFruit()
if not fruit then continue end
local remote = fruit:FindFirstChild("LeftClickRemote")
if not remote then continue end
pcall(function()
remote:FireServer(Settings.VoidVector, 1, true)
end)
end
end)
end
local function stopFruitFastAttack()
if STATE.FruitThread then task.cancel(STATE.FruitThread); STATE.FruitThread = nil end
end
local Net = ReplicatedStorage:FindFirstChild("Modules") and ReplicatedStorage.Modules:FindFirstChild("Net")
local RegisterAttack = Net and Net:FindFirstChild("RE/RegisterAttack")
local RegisterHit    = Net and Net:FindFirstChild("RE/RegisterHit")
local function fireMeleeAttack(targetPlayer)
local char = LocalPlayer.Character
local myHrp = char and char:FindFirstChild("HumanoidRootPart")
if not myHrp then return end
local tool = char:FindFirstChildOfClass("Tool")
if tool then pcall(function() tool:Activate() end) end
if not RegisterAttack or not RegisterHit then return end
local hitList = {}
local t = targetPlayer
if t and t.Character then
local tChar = t.Character
local tHum = tChar:FindFirstChildOfClass("Humanoid")
local tPart = tChar:FindFirstChild("Head") or tChar:FindFirstChild("HumanoidRootPart")
if tHum and tHum.Health > 0 and tPart then
table.insert(hitList, {tChar, tPart})
end
end
if #hitList > 0 then
pcall(function()
RegisterAttack:FireServer(0)
RegisterHit:FireServer(hitList[1][2], hitList)
end)
end
end
local function startMeleeFastAttack()
if STATE.MeleeThread then task.cancel(STATE.MeleeThread) end
STATE.MeleeThread = task.spawn(function()
while STATE.Running do
task.wait(Settings.MeleeInterval)
if not Settings.MeleeEnabled then continue end
if STATE.FlyingUp or STATE.WaitingToHop then continue end
if Settings.CloseRangeAttacks and not canAttackCurrentTarget()then continue end
enforceMeleeLock()
local t = STATE.Target
if t then pcall(fireMeleeAttack, t) end
end
end)
end
local function stopMeleeFastAttack()
if STATE.MeleeThread then task.cancel(STATE.MeleeThread); STATE.MeleeThread = nil end
end
local function fireBuso()
if not Settings.AutoBuso then return end
local char = LocalPlayer.Character
if not char then return end
if char:FindFirstChild("HasBuso") or char:GetAttribute("HasBuso") == true then return end
if CommF then pcall(function() CommF:InvokeServer("Buso") end) end
end
local v4Last = -math.huge
local v4AwaitingUntil,v4Character=0,nil
local function tryActivateV4()
if not Settings.AutoV4 then return false end
local now = tick()
if now - v4Last < .75 then return false end
local char = LocalPlayer.Character
if not char then return false end
local energy = char:FindFirstChild("RaceEnergy")
if not energy or (tonumber(energy.Value) or 0) < 1 then return false end
local trans = char:FindFirstChild("RaceTransformed")
if trans and trans.Value == true then return false end
v4Last = now
pcall(function() if CommE then CommE:FireServer("ActivateAwakening", true) end end)
if not CommE and UserInputService.TouchEnabled~=true then
pcall(function()
VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Y, false, game)
task.wait(0.05)
VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Y, false, game)
end)
end
return true
end
local instLast = 0
local function tryInstinct()
if not STATE.Running or not Settings.AutoInstinct then return false end
local char = LocalPlayer.Character
if not char then return false end
local hum = char:FindFirstChildOfClass("Humanoid")
if not hum or hum.Health <= 0 then return false end
if char:GetAttribute("Busy") == true then return false end
local now = tick()
if now - instLast < 1.5 then return false end
if CollectionService:HasTag(char, "Ken") then return false end
instLast = now
pcall(function() if CommE then CommE:FireServer("Ken", true) end end)
return true
end
local skillKeeper,lastBusoAttempt,busoPending=nil,-math.huge,false
local function busoActive(char)
local marker=char:FindFirstChild('HasBuso')
if char:GetAttribute('HasBuso')==true then return true end
if marker then return not marker:IsA('BoolValue')or marker.Value==true end
return false
end
fireBuso=function()
if not Settings.AutoBuso or busoPending or tick()-lastBusoAttempt<2 then return end
local char=LocalPlayer.Character
local hum=char and char:FindFirstChildOfClass('Humanoid')
if not hum or hum.Health<=0 or busoActive(char)or not CommF then return end
lastBusoAttempt=tick();busoPending=true
task.spawn(function()
local ok,reason=pcall(function()CommF:InvokeServer('Buso')end)
busoPending=false
if not ok then recordLog('Haki','Auto Buso request failed: '..tostring(reason))end
end)
end
local kenGlobal,kenAttempt,kenKeyHeld=nil,-math.huge,false
local function observationManager()
if not kenGlobal then
local module=ReplicatedStorage:FindFirstChild('Global')
if module and module:IsA('ModuleScript')then
local ok,value=pcall(require,module)
if ok and type(value)=='table'then kenGlobal=value end
end
end
return kenGlobal and kenGlobal.OM
end
local function observationActive(manager,char)
if manager and type(manager.active)=='boolean'then return manager.active end
return char:GetAttribute('KenActive')==true or char:GetAttribute('ObservationActive')==true
end
local function releaseKenKey()
if kenKeyHeld then
kenKeyHeld=false
pcall(function()VirtualInputManager:SendKeyEvent(false,Enum.KeyCode.E,false,game)end)
end
end
tryInstinct=function()
if driver and driver.BlockSkills and driver.BlockSkills()then return false end
if not STATE.Running or not Settings.AutoInstinct then return false end
local char=LocalPlayer.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
if not hum or hum.Health<=0 then return false end
local disabled=char:FindFirstChild('KenDisabled')
if char:GetAttribute('KenDisabled')==true or(disabled and(not disabled:IsA('BoolValue')or disabled.Value==true))then return false end
local manager=observationManager()
if observationActive(manager,char)then return true end
if tick()-kenAttempt<2 then return false end
kenAttempt=tick()
if manager and type(manager.setActive)=='function'and CommE then
local ok,reason=pcall(function()
manager.radius=0;manager:setActive(true);CommE:FireServer('Ken',true)
end)
recordLog('Haki',ok and'Ken enabled through the native observation manager.'or('Ken failed: '..tostring(reason)))
return ok
end
local pg=LocalPlayer:FindFirstChildOfClass('PlayerGui')
local mobile=pg and pg:FindFirstChild('MobileContextButtons')
local frame=mobile and mobile:FindFirstChild('ContextButtonFrame')
local button=frame and(frame:FindFirstChild('BoundActionKen')or frame:FindFirstChild('Instinct'))
if button and button:GetAttribute('Selected')==true then return true end
if button and firesignal then
local ok=pcall(firesignal,button.Activated)
if ok then recordLog('Haki','Ken activation sent through the native mobile button.');return true end
end
releaseKenKey()
if UserInputService.TouchEnabled==true then
local ok=CommE and pcall(function()CommE:FireServer('Ken',true)end)or false
recordLog('Haki',ok and'Ken activation sent without keyboard input.'or'Ken is waiting for the game remotes.')
return ok
end
local ok,reason=pcall(function()
VirtualInputManager:SendKeyEvent(true,Enum.KeyCode.E,false,game);kenKeyHeld=true
end)
if ok then task.delay(.08,releaseKenKey)end
if CommE then pcall(function()CommE:FireServer('Ken',true)end)end
recordLog('Haki',ok and'Ken activation sent through the native E input.'or('Ken input failed: '..tostring(reason)))
return ok
end
local previousV4Activation=tryActivateV4
local function resetV4Priority()
v4AwaitingUntil=0;STATE.V4Pending=false;STATE.V4PriorityUntil=0;STATE.V4AwaitingUntil=0;STATE.V4BackoffUntil=nil
end
tryActivateV4=function()
if not STATE.Running or not Settings.AutoV4 then resetV4Priority();STATE.V4Status='Off';return false end
local char=LocalPlayer.Character
local hum=char and char:FindFirstChildOfClass('Humanoid')
local energy=char and char:FindFirstChild('RaceEnergy')
local transformed=char and char:FindFirstChild('RaceTransformed')
if char~=v4Character then v4Character=char;resetV4Priority();v4Last=-math.huge end
if not hum or hum.Health<=0 then resetV4Priority();STATE.V4Status='Waiting for character';return false end
if transformed and transformed.Value==true then resetV4Priority();STATE.V4Status='V4 active';return false end
if not energy or(tonumber(energy.Value)or 0)<1 then resetV4Priority();STATE.V4Status='Waiting for full charge';return false end
local now=tick()
if now<(STATE.V4BackoffUntil or 0)then STATE.V4Pending=false;STATE.V4Status='V4 not confirmed; combat continues before retry';return false end
if v4AwaitingUntil>0 and now>=v4AwaitingUntil then
v4AwaitingUntil=0;STATE.V4AwaitingUntil=0;STATE.V4Pending=false;STATE.V4PriorityUntil=0;STATE.V4BackoffUntil=now+2
STATE.V4Status='V4 not confirmed; combat continues before retry';recordLog('V4',STATE.V4Status);return false
end
STATE.V4Pending=true;STATE.V4PriorityUntil=math.max(now+.25,v4AwaitingUntil)
if driver and driver.PrepareV4 then driver.PrepareV4()end
if driver and driver.BlockSkills and driver.BlockSkills()then STATE.V4Status='Waiting for Gravity flight exit';return false end
if now<v4AwaitingUntil then STATE.V4Status='Waiting for transformation confirmation';return false end
if now-v4Last<.75 then STATE.V4Status='Waiting for retry';return false end
if driver and driver.BeforeV4 and not driver.BeforeV4()then STATE.V4Status='Waiting for current action to release';return false end
local busy=char:FindFirstChild('Busy');local stun=char:FindFirstChild('Stun')
if char:GetAttribute('Busy')==true or(busy and busy:IsA('BoolValue')and busy.Value)or(stun and(tonumber(stun.Value)or 0)>0)then STATE.V4Status='Waiting for current action to release';return false end
local events=ReplicatedStorage:FindFirstChild('Events');local activation=events and events:FindFirstChild('ActivateRaceV4')
local ok,reason
if activation and activation:IsA('BindableEvent')then
v4Last=now;v4AwaitingUntil=now+6;STATE.V4AwaitingUntil=v4AwaitingUntil;STATE.V4PriorityUntil=v4AwaitingUntil
ok,reason=pcall(function()activation:Fire()end)
recordLog('V4',ok and'Native V4 activation requested.'or('V4 activation failed: '..tostring(reason)))
else
ok=previousV4Activation()
if ok then v4AwaitingUntil=now+6;STATE.V4AwaitingUntil=v4AwaitingUntil;STATE.V4PriorityUntil=v4AwaitingUntil end
end
if transformed and transformed.Value==true then resetV4Priority();STATE.V4Status='V4 active'
else STATE.V4Status=ok and'Waiting for transformation confirmation'or'Activation failed'end
return ok
end
local v3Gate=WinterSoulV3Gate or{NextAt=0}
local function tryActivateV3()
if not STATE.Running or not Settings.AutoV3 or not inCombat()then return false end
if(driver and driver.BlockSkills and driver.BlockSkills())or(STATE.V4PriorityUntil or 0)>tick()or tick()<v4AwaitingUntil then return false end
local char=LocalPlayer.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
if not hum or hum.Health<=0 or hum.Sit then return false end
local transformed=char:FindFirstChild('RaceTransformed');local busy=char:FindFirstChild('Busy');local stun=char:FindFirstChild('Stun')
if(transformed and transformed.Value)or char:GetAttribute('V3Active')or char:GetAttribute('AbilityActive')or char:GetAttribute('Busy')or(busy and busy:IsA('BoolValue')and busy.Value)or(stun and(tonumber(stun.Value)or 0)>0)then return false end
if os.clock()<(v3Gate.NextAt or 0)or not CommE then return false end
v3Gate.NextAt=os.clock()+1.5
return pcall(function()CommE:FireServer('ActivateAbility')end)
end
local function refreshSkillKeepers()
if not STATE.Running or not Settings.AutoV4 then resetV4Priority()end
if skillKeeper then skillKeeper:Disconnect();skillKeeper=nil end
if not STATE.Running or(not Settings.AutoInstinct and not Settings.AutoBuso and not Settings.AutoV3 and not Settings.AutoV4)then return end
local elapsed=0
skillKeeper=ownedConnect(RunService.Heartbeat,function(dt)
elapsed=elapsed+dt;if elapsed<.5 then return end;elapsed=0
if Settings.AutoV4 and STATE.Running then pcall(tryActivateV4)end
if Settings.AutoV3 then pcall(tryActivateV3)end
if Settings.AutoInstinct then pcall(tryInstinct)end
if Settings.AutoBuso then fireBuso()end
end)
end
local v4Links={}
local function bindV4(character)
for _,link in ipairs(v4Links)do link:Disconnect()end;table.clear(v4Links)
if not character then return end
local function watch(item)
if item.Name=='RaceEnergy'or item.Name=='RaceTransformed'then
v4Links[#v4Links+1]=ownedConnect(item:GetPropertyChangedSignal('Value'),function()pcall(tryActivateV4)end)
pcall(tryActivateV4)
end
end
for _,item in ipairs(character:GetChildren())do watch(item)end
v4Links[#v4Links+1]=ownedConnect(character.ChildAdded,watch)
end
ownedConnect(LocalPlayer.CharacterAdded,bindV4)
ownedConnect(LocalPlayer.CharacterRemoving,function()bindV4(nil)end)
bindV4(LocalPlayer.Character)
refreshSkillKeepers()
local function enablePvP()
if not CommF then return false end
return pcall(function() CommF:InvokeServer("EnablePvp") end)
end
ownedConnect(LocalPlayer.CharacterAdded,function(newChar)
if not STATE.Running or not Settings.AutoPvPOnDeath then return end
task.spawn(function()
for i = 1, 8 do
task.wait(0.5)
if not STATE.Running then return end
local c = LocalPlayer.Character
if c == newChar then
local h = c:FindFirstChildOfClass("Humanoid")
if h and h.Health > 0 then
if enablePvP() then break end
end
end
end
end)
end)
local function findTarget()
if STATE.ManualTarget then
local ok, valid = pcall(isTargetValid, STATE.ManualTarget, Settings.MaxDist)
if ok and valid then
return STATE.ManualTarget, 0
else
STATE.ManualTarget = nil
end
end
local best, bd = nil, math.huge
for _, p in ipairs(Players:GetPlayers()) do
if p ~= LocalPlayer and not STATE.Killed[p] then
local ok, valid, d = pcall(isTargetValid, p, Settings.MaxDist)
if ok and valid and d < bd then best, bd = p, d end
end
end
return best, bd
end
local function skipTarget(killed)
local old = STATE.Target
STATE.Target = nil
STATE.ReachedTarget = false
STATE.ManualTarget = nil
STATE.TargetSuspended,STATE.TargetMissingAt=nil,nil
if old and killed then
STATE.Killed[old] = true
Notify("Killed: " .. old.DisplayName, true)
end
end
local teleportBootstrapQueued=false
local function queueTeleportResume()
if driver and driver.QueueResume then return driver.QueueResume()end
writeRunIntent(STATE.Running)
if teleportBootstrapQueued then return true end
local queue=queue_on_teleport or queueonteleport or(syn and syn.queue_on_teleport)or(fluxus and fluxus.queue_on_teleport)
if type(queue)~='function'then recordLog('Hop','Automatic reload requires teleport queue support.');return false end
if type(readfile)~='function'or type(writefile)~='function'then return false end
local script=string.format("local ok,wanted=pcall(readfile,%q);if not ok or wanted~='1'then return end;local e=(getgenv and getgenv())or _G;e.WinterSoulResumeBounty=true;loadstring(game:HttpGet('https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua'))()",runIntentPath)
local ok,reason=pcall(queue,script)
if ok then teleportBootstrapQueued=true;recordLog('Hop','Sweet Bounty queued to reload and resume in the destination server.')
else recordLog('Hop','Could not queue automatic reload: '..tostring(reason))end
return ok
end
local hopVisited, hopFailure, hopStarted = {}, nil, false
local hopBusy, browserBusy = false, false
local hopGeneration=0
local function cancelServerHop()
hopGeneration=hopGeneration+1
if STATE.HopQueued then recordLog('Hop','Pending server hop cancelled.')end
STATE.HopQueued=false;STATE.WaitingToHop=false;STATE.FlyingUp=false
STATE.JoinRequested=false;STATE.ScanWhileHopping=nil
end
local expectedJob
local function releaseHop()
if not hopBusy then STATE.WaitingToHop,STATE.FlyingUp=STATE.HopQueued==true,false end
end
ownedConnect(TeleportService.TeleportInitFailed,function(who,result,message)
if who==LocalPlayer and expectedJob then hopStarted=false;hopFailure=tostring(message or result);recordLog('Hop','Teleport rejected: '..hopFailure);releaseHop()end
end)
ownedConnect(LocalPlayer.OnTeleport,function(status)
if not expectedJob then return end
recordLog('Hop','Teleport state: '..tostring(status))
if status==Enum.TeleportState.Failed then hopStarted=false;hopFailure='Teleport failed';releaseHop()
elseif status==Enum.TeleportState.RequestedFromServer or status==Enum.TeleportState.Started or status==Enum.TeleportState.WaitingForServer or status==Enum.TeleportState.InProgress then hopStarted=true end
end)
local function actualHop()
if hopBusy then return false end
hopBusy=true
hopStarted,hopFailure,expectedJob=false,nil,nil
local generation=hopGeneration
local wasRunning=STATE.Running
local function active()return engineAlive and generation==hopGeneration and isCurrentSession()and(not wasRunning or STATE.Running)end
local function waitForCombatEnd()
if inCombat()then
STATE.HopStatus='Waiting for combat to end'
Notify('Server hop queued. Waiting for combat to end.',false)
end
while active()and inCombat()do task.wait(.1)end
STATE.HopStatus='Combat cleared · sending join request'
return active()
end
local function invokeBrowser(browser,...)
if browserBusy then return false,'Server browser is still responding',true end
browserBusy=true
local args=table.pack(...)
recordLog('Hop',args[1]=='teleport'and('Native join request: '..tostring(args[2]))or('Reading native server page '..tostring(args[1])))
local done,ok,result=false,false,nil
task.spawn(function()
ok,result=pcall(function()return browser:InvokeServer(table.unpack(args,1,args.n))end)
done=true;browserBusy=false
if not ok or result==false then recordLog('Hop','Native browser response failed: '..tostring(result))end
end)
local began=tick()
while active()and not done and not hopStarted and tick()-began<8 do task.wait(.1)end
if hopStarted then return true,nil,false end
if not done then return false,'Server join service did not respond',true end
return ok and result~=false,result,false
end
local ok,outcome=pcall(function()
if not active()then return false end
queueTeleportResume()
local candidates,seen={},{}
local function add(id,count,capacity)
count,capacity=tonumber(count),tonumber(capacity)
if type(id)~='string'or id==''or id==game.JobId or seen[id]then return end
if count and(count<Settings.HopMinPlayers or count>Settings.HopMaxPlayers or(capacity and count>=capacity))then return end
if hopVisited[id]and tick()-hopVisited[id]<1800 then return end
seen[id]=true;candidates[#candidates+1]={Id=id,Count=count or 0}
end
local browser=ReplicatedStorage:FindFirstChild('__ServerBrowser')
recordLog('Hop',browser and'Native server browser found.'or'Native browser unavailable; public server API will be used.')
local pg=LocalPlayer:FindFirstChildOfClass('PlayerGui')
local screen=pg and pg:FindFirstChild('ServerBrowser')
local frame=screen and screen:FindFirstChild('Frame')
if frame then
local enabled,visible,position=screen.Enabled,frame.Visible,frame.Position
local scroll=frame:FindFirstChild('ScrollingFrame')
local canvas=scroll and scroll.CanvasPosition
pcall(function()
frame.Position=UDim2.new(2,0,0,0);frame.Visible=true;screen.Enabled=true
task.wait(.15)
local total=scroll and math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteSize.Y)or 0
local stride=scroll and math.max(200,scroll.AbsoluteSize.Y*.9)or 400
for index=0,math.min(50,math.ceil(total/stride))do
if not active()then break end
if scroll then scroll.CanvasPosition=Vector2.new(0,math.min(total,index*stride))end
task.wait(.05)
for _,join in ipairs(screen:GetDescendants())do
if join:IsA('GuiButton')and join.Name=='Join'then
local label=join.Parent and join.Parent:FindFirstChild('TextLabel',true)
local count,max=label and label.Text:match('Players:%s*(%d+)%s*/%s*(%d+)')
add(join:GetAttribute('Job'),count,max)
end
end
if #candidates>=1 then break end
end
end)
pcall(function()screen.Enabled=enabled;frame.Visible=visible;frame.Position=position;if scroll then scroll.CanvasPosition=canvas end end)
end
if #candidates==0 and browser and browser:IsA('RemoteFunction')then
for page=1,15 do
if not active()then return false end
local good,data,pending=invokeBrowser(browser,page)
if good and type(data)=='table'then
for id,info in pairs(data)do if type(info)=='table'then add(info.Job or info.JobId or id,info.Count or info.playing,info.Capacity or info.MaxPlayers or info.maxPlayers)end end
end
if pending or #candidates>=1 then break end
task.wait(.1)
end
end
if #candidates==0 then
local cursor
for page=1,6 do
if not active()then return false end
local url='https://games.roblox.com/v1/games/'..game.PlaceId..'/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true'
if cursor then url=url..'&cursor='..HttpService:UrlEncode(cursor)end
local good,data=pcall(function()
local requestFn=request or http_request or(syn and syn.request)or(http and http.request)or(fluxus and fluxus.request)
local raw
if requestFn then
local response=requestFn({Url=url,Method='GET'})
assert(tonumber(response.StatusCode or response.Status)==200,'Server list request failed');raw=response.Body
else raw=game:HttpGet(url,true)end
return HttpService:JSONDecode(raw)
end)
if not good then recordLog('Hop','Public server list failed: '..tostring(data))end
if not good or type(data)~='table'then break end
for _,info in ipairs(data.data or{})do add(info.id,info.playing,info.maxPlayers)end
cursor=data.nextPageCursor
if #candidates>0 or type(cursor)~='string'or cursor==''then break end
task.wait(.3)
end
end
if #candidates==0 then
recordLog('Hop','No filtered destinations found. Using Roblox public matchmaking.')
if not active()then return false end
expectedJob='public-matchmaking';hopStarted,hopFailure=false,nil
if not waitForCombatEnd()then return false end
STATE.JoinRequested=true
Notify('Requesting a public server through Roblox matchmaking.',true)
local sent,reason=pcall(function()TeleportService:Teleport(game.PlaceId,LocalPlayer)end)
if not sent then Notify(reason,false);return false end
local began=tick()
while active()and not hopFailure and tick()-began<10 do if hopStarted then return true end;task.wait(.2)end
return false
end
table.sort(candidates,function(a,b)return a.Count>b.Count end)
recordLog('Hop',tostring(#candidates)..' eligible destinations found.')
for index=1,math.min(#candidates,Settings.HopMaxAttempts)do
if not active()then return false end
local candidate=candidates[index]
if not waitForCombatEnd()then return false end
hopVisited[candidate.Id]=tick();expectedJob=candidate.Id;hopStarted,hopFailure=false,nil
Notify('Joining another server. Attempt '..index..'.',true)
STATE.JoinRequested=true
if browser and not browserBusy then
local _,_,pending=invokeBrowser(browser,'teleport',candidate.Id)
if hopStarted then return true end
if pending then Notify('The join service did not respond. No overlapping join request was sent.',false);return false end
local began=tick()
while active()and not hopStarted and not hopFailure and tick()-began<.3 do task.wait(.05)end
end
if hopStarted then return true end
if not active()then return false end
if not waitForCombatEnd()then return false end
hopFailure=nil
local sent,reason=pcall(function()TeleportService:TeleportToPlaceInstance(game.PlaceId,candidate.Id,LocalPlayer)end)
if not sent then hopFailure=tostring(reason)end
local began=tick()
while active()and not hopFailure and tick()-began<10 do if hopStarted then return true end;task.wait(.2)end
Notify(hopFailure or 'The teleport timed out. Trying another server.',false)
task.wait(.75)
end
return false
end)
hopBusy=false
if not hopStarted and not browserBusy then STATE.JoinRequested=false end
if not ok then Notify(outcome,false);return false end
return outcome
end
local function smartHop(manual,scanDuringAscent)
if driver and driver.DeferHop and driver.DeferHop()then return true end
if STATE.HopQueued or STATE.HealthRetreat then return end
if not STATE.Running and not manual then return end
if not manual and tick()-STATE.HopCooldown<Settings.HopCooldownSeconds then return end
STATE.HopCooldown=tick();STATE.HopQueued=true;STATE.WaitingToHop=true
STATE.ScanWhileHopping=scanDuringAscent~=false
STATE.HopStatus='Preparing server hop'
cleanupMovement()
recordLog('Hop','Hop queued. Continuous ascent remains active until teleport completes or you stop bounty.')
if inCombat()and STATE.Running then
local char=LocalPlayer.Character;local root=char and char:FindFirstChild('HumanoidRootPart')
if root then TweenTo(CFrame.new(root.Position.X,math.max(root.Position.Y,Settings.RetreatHeight),root.Position.Z))end
end
local generation=hopGeneration
task.spawn(function()
while engineAlive and isCurrentSession()and STATE.HopQueued and generation==hopGeneration do
STATE.WaitingToHop=true
local sent=actualHop()
if generation~=hopGeneration or not STATE.HopQueued then break end
if sent then
Notify('Teleport handoff received. Waiting for Roblox to move the session.',true)
local began=tick()
while engineAlive and STATE.HopQueued and generation==hopGeneration and not hopFailure and tick()-began<15 do task.wait(.5)end
if generation~=hopGeneration or not STATE.HopQueued then break end
if not hopFailure then recordLog('Hop','The old session is still active after the handoff. Retrying another destination.')end
end
if not engineAlive or generation~=hopGeneration or not STATE.HopQueued then break end
STATE.HopStatus='Retrying server hop · ascending'
recordLog('Hop','Retry in 3 seconds. Continuous ascent remains active.')
task.wait(3)
end
end)
return true
end
local function hopIfTargetsExhausted()
if not STATE.Running or not Settings.AutoServerHop or STATE.HopQueued then return false end
local excluded=0
for _,who in ipairs(Players:GetPlayers())do
if who~=LocalPlayer then
if STATE.Killed[who]or(userSkipped[who]and userSkipped[who]>tick())then
excluded=excluded+1
else
local ok,valid=pcall(isTargetValid,who,Settings.MaxDist)
if not ok or valid then return false end
end
end
end
if excluded==0 then return false end
STATE.Target=nil;STATE.ManualTarget=nil;STATE.NoTargetSince=nil
cancelHealthRetreat()
STATE.ScanStatus='No remaining targets · ascending and changing server'
recordLog('Hop','All remaining targets were skipped or defeated. Queuing a hop without the scan delay.')
return smartHop(true)==true
end
local function scanServerPlayers()
if not STATE.Running then STATE.NoTargetSince=nil;STATE.ScanStatus=nil;return end
if STATE.HopQueued or STATE.WaitingToHop then return end
local others=0
for _,who in ipairs(Players:GetPlayers())do if who~=LocalPlayer then others=others+1 end end
if others==0 then
STATE.Target=nil;STATE.ManualTarget=nil
if not Settings.AutoServerHop then STATE.ScanStatus='Empty server · automatic hop is off';return end
STATE.NoTargetSince=STATE.NoTargetSince or tick()
local left=math.max(0,Settings.EmptyServerDelay-(tick()-STATE.NoTargetSince))
STATE.ScanStatus='Empty server · hop in '..math.ceil(left)..'s'
if left<=0 then cancelHealthRetreat();smartHop(true)end
return
end
if STATE.Target and waitForTarget(STATE.Target)then return end
if hopIfTargetsExhausted()then return end
resumeNearbyHunt(true)
if STATE.Target then
local ok,valid=pcall(isTargetValid,STATE.Target,Settings.MaxDist)
if not ok or not valid or STATE.Killed[STATE.Target]then STATE.Target=nil;STATE.ManualTarget=nil end
end
local candidate=STATE.Target or findTarget()
if candidate then
if not STATE.HealthRetreat and not STATE.FlyingUp then
if STATE.Target~=candidate then STATE.ReachedTarget=false end
STATE.Target=candidate
end
STATE.PendingNearbyTarget=candidate;STATE.NoTargetSince=nil
STATE.ScanStatus=STATE.HealthRetreat and'Recovering health · nearby target found'or'Target acquired'
return
end
STATE.Target=nil;STATE.ManualTarget=nil
if not Settings.AutoServerHop then STATE.NoTargetSince=nil;STATE.ScanStatus='No eligible targets · automatic hop is off';return end
STATE.NoTargetSince=STATE.NoTargetSince or tick()
local left=math.max(0,Settings.NoTargetTimeout-(tick()-STATE.NoTargetSince))
STATE.ScanStatus='No eligible targets in '..math.floor(Settings.MaxDist)..' studs · hop in '..math.ceil(left)..'s'
if left<=0 then
cancelHealthRetreat()
if smartHop(true)then recordLog('Hop','No eligible target after scanning '..others..' players. Changing server.');STATE.NoTargetSince=nil end
end
end
local scanLastAt=-math.huge
local function protectedServerScan()
scanLastAt=tick()
local ok,reason=pcall(scanServerPlayers)
if not ok then
STATE.ScanStatus='Scan error · retrying'
recordLog('Error','Server scan: '..tostring(reason))
end
end
task.spawn(function()
while task.wait(1)do protectedServerScan()end
end)
ownedConnect(RunService.Heartbeat,function()
if STATE.Running and tick()-scanLastAt>=1.25 then protectedServerScan()end
end)
ownedConnect(Players.PlayerRemoving,function(leaving)
if leaving==LocalPlayer then return end
task.defer(function()
if not engineAlive or not STATE.Running or not Settings.AutoServerHop or STATE.HopQueued then return end
for _,who in ipairs(Players:GetPlayers())do if who~=LocalPlayer and who~=leaving then return end end
STATE.Target=nil;STATE.ManualTarget=nil;STATE.NoTargetSince=nil
cancelHealthRetreat();smartHop(true)
end)
end)
local retreatCharacter,retreatGoal,retreatHold,retreatNextAt
cancelHealthRetreat=function()
local wasRetreating=STATE.HealthRetreat
STATE.HealthRetreat=false
if retreatHold then retreatHold:Destroy();retreatHold=nil end
retreatCharacter,retreatGoal,retreatNextAt=nil,nil,nil
if wasRetreating then STATE.FlyingUp=false;cleanupMovement()end
end
local function retreatStep(root)
local nearest,nearestDistance=nil,math.huge
for _,who in ipairs(Players:GetPlayers())do
if who~=LocalPlayer and isEnemy(who)then
local char=who.Character;local part=char and char:FindFirstChild('HumanoidRootPart')
local hum=char and char:FindFirstChildOfClass('Humanoid')
if part and hum and hum.Health>0 then
local d=(part.Position-root.Position).Magnitude
if d<nearestDistance then nearest,nearestDistance=part,d end
end
end
end
local dx,dz=1,0
if nearest then
dx=root.Position.X-nearest.Position.X;dz=root.Position.Z-nearest.Position.Z
local length=math.sqrt(dx*dx+dz*dz)
if length>.01 then dx,dz=dx/length,dz/length else dx,dz=1,0 end
end
local duration=.25
local travel=Settings.RetreatSpeed*duration
local lateral=root.Position.Y<Settings.RetreatHeight and .35 or .5
retreatGoal=CFrame.new(root.Position.X+dx*travel*lateral,root.Position.Y+travel,root.Position.Z+dz*travel*lateral)
retreatNextAt=tick()+duration
if not STATE.PartTele or not STATE.PartTele.Parent then TweenTo(retreatGoal)end
if STATE.PartTele then
if STATE.TweenObj then STATE.TweenObj:Cancel()end
STATE.PartTele.CFrame=root.CFrame
STATE.TweenObj=TweenService:Create(STATE.PartTele,TweenInfo.new(duration,Enum.EasingStyle.Linear),{CFrame=retreatGoal})
STATE.TweenObj:Play()
end
end
local function healthRetreatTick()
local char=LocalPlayer.Character
local hum=char and char:FindFirstChildOfClass('Humanoid')
local root=char and char:FindFirstChild('HumanoidRootPart')
if not STATE.Running or not Settings.HealthRetreatEnabled or not hum or not root or hum.Health<=0 then cancelHealthRetreat();return false end
if retreatCharacter and retreatCharacter~=char then cancelHealthRetreat()end
local low=math.min(Settings.RetreatAtHP,math.max(0,hum.MaxHealth-1))
local recovered=math.min(hum.MaxHealth,math.max(low+1,Settings.ReturnAtHP))
STATE.RecoveryGoal=recovered
if STATE.HealthRetreat then
if hum.Health>=recovered then
cancelHealthRetreat();Notify('Health recovered. Returning to the nearest target.',true);return false
end
root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
if tick()>=(retreatNextAt or 0)then retreatStep(root)end
return true
end
if STATE.FlyingUp or STATE.WaitingToHop or hum.Health>low then return false end
cleanupMovement()
STATE.HealthRetreat,STATE.FlyingUp=true,true
retreatCharacter=char
retreatHold=Instance.new('BodyVelocity')
retreatHold.Name='SweetBountyRetreatHold';retreatHold.MaxForce=Vector3.new(100000000,100000000,100000000);retreatHold.Velocity=Vector3.zero;retreatHold.Parent=root
retreatStep(root)
Notify('Low health. Moving upward and away while scanning for targets.',false)
return true
end
local airHold,airRoot,airMode,airLift,airGoal,hopLiftEnds
local function releaseAirHold()
if airHold then airHold:Destroy();airHold=nil end
if airLift then airLift:Cancel();airLift=nil end
airRoot,airMode,airGoal,hopLiftEnds=nil,nil,nil,nil
STATE.HoldingAir=false
end
local function updateAirHold()
local char=LocalPlayer.Character
local root=char and char:FindFirstChild('HumanoidRootPart')
local hum=char and char:FindFirstChildOfClass('Humanoid')
local waiting=STATE.WaitingToHop or STATE.FlyingUp
if not STATE.Running and not waiting then releaseAirHold();return end
if not root or not hum or hum.Health<=0 or STATE.HealthRetreat or(STATE.Target and not waiting)then releaseAirHold();return end
local mode=waiting and'Hop'or'Search'
if airRoot~=root then releaseAirHold()end
if not airHold then
airHold=Instance.new('BodyVelocity');airHold.Name='SweetBountyAirHold'
airHold.MaxForce=Vector3.new(100000000,100000000,100000000);airHold.Velocity=Vector3.zero;airHold.Parent=root
airRoot=root
end
if airMode~=mode then
airMode=mode
if airLift then airLift:Cancel();airLift=nil end
hopLiftEnds=nil
if mode=='Hop'then
if STATE.TweenObj then STATE.TweenObj:Cancel();STATE.TweenObj=nil end
if STATE.PartTele and STATE.PartTele.Parent then STATE.PartTele.CFrame=root.CFrame end
end
local height=math.max(Settings.IdleMinHeight,root.Position.Y+Settings.IdleRiseDistance)
if mode=='Hop'and inCombat()then height=math.max(height,Settings.RetreatHeight)end
if airGoal then height=math.max(height,airGoal.Position.Y)end
airGoal=CFrame.new(root.Position.X,height,root.Position.Z)
if mode=='Search'then
if STATE.TweenObj then STATE.TweenObj:Cancel();STATE.TweenObj=nil end
if STATE.PartTele and STATE.PartTele.Parent then STATE.PartTele.CFrame=root.CFrame end
recordLog('Movement','Holding position in the air while scanning players.')
else recordLog('Movement','Ascending continuously until the server changes.')end
end
root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
if mode=='Hop'then
if not airLift or tick()>=(hopLiftEnds or 0)then
if airLift then airLift:Cancel()end
local duration=.5
local goal=CFrame.new(root.Position.X,root.Position.Y+Settings.HopAscentSpeed*duration,root.Position.Z)
airLift=TweenService:Create(root,TweenInfo.new(duration,Enum.EasingStyle.Linear),{CFrame=goal})
hopLiftEnds=tick()+duration;airLift:Play()
end
STATE.HoldingAir=true
return
end
if airGoal and root.Position.Y<airGoal.Position.Y-2 then
local goal=airGoal
if STATE.Running then TweenTo(goal)
elseif not airLift then
airLift=TweenService:Create(root,TweenInfo.new(math.max(.1,(goal.Position-root.Position).Magnitude/Settings.TweenSpeed),Enum.EasingStyle.Linear),{CFrame=goal})
airLift:Play()
end
end
STATE.HoldingAir=true
end
local pursuitScanAt=-math.huge
resumeNearbyHunt=function(force)
if not STATE.Running then return false end
if not force and tick()-pursuitScanAt<.15 then return false end
pursuitScanAt=tick()
STATE.PendingNearbyTarget=findTarget()
if STATE.HopQueued and STATE.ScanWhileHopping and not STATE.JoinRequested and STATE.PendingNearbyTarget then
cancelServerHop();cleanupMovement()
STATE.Target=STATE.PendingNearbyTarget;STATE.ReachedTarget=false;STATE.NoTargetSince=nil
recordLog('Target','New target found; cancelled pending hop.')
return true
end
return false
end
local function mainLoop()
if not STATE.Running then return end
if STATE.FlyingUp or STATE.WaitingToHop then if not resumeNearbyHunt(false)then return end end
local char = LocalPlayer.Character
local myHrp = char and char:FindFirstChild("HumanoidRootPart")
local myHum = char and char:FindFirstChildOfClass("Humanoid")
if not myHrp or not myHum or myHum.Health <= 0 then return end
if Settings.AutoBuso then fireBuso() end
if Settings.AutoV4 then pcall(tryActivateV4) end
if Settings.AutoInstinct then pcall(tryInstinct) end
local t = STATE.Target
if t then
local observed=t.Character and t.Character:FindFirstChildOfClass('Humanoid')
if observed and observed.Health<=0 then skipTarget(true);STATE.LastTargetAt=-math.huge;t=nil end
end
if t and waitForTarget(t)then return end
if t then
local ok, valid = pcall(isTargetValid, t, Settings.MaxDist + 500)
if not ok or not valid then
skipTarget(false)
t = nil
end
end
if not t then
if tick() - STATE.LastTargetAt > 0.15 then
STATE.LastTargetAt = tick()
t = findTarget()
if t then STATE.Target = t; STATE.ReachedTarget = false end
end
end
if driver then return end
if t and t.Character then
local tHrp = t.Character:FindFirstChild("HumanoidRootPart")
local tHum = t.Character:FindFirstChildOfClass("Humanoid")
if not tHrp or not tHum or tHum.Health <= 0 then
skipTarget(tHum~=nil and tHum.Health<=0)
return
end
local d = (tHrp.Position - myHrp.Position).Magnitude
if d <= 300 then STATE.ReachedTarget = true end
local goal
if d < 40 then
goal = tHrp.CFrame * CFrame.new(0, 0, -5)
elseif d < 120 then
goal = tHrp.CFrame * CFrame.new(0, 5, -10)
else
goal = CFrame.new(tHrp.Position.X, math.max(tHrp.Position.Y + 30, 60), tHrp.Position.Z)
end
TweenTo(goal)
if tHum.Health<=0 then skipTarget(true) end
end
local myB = getPlayerBounty(LocalPlayer)
if myB > 0 and STATE.StartBounty > 0 then
STATE.Earned = myB - STATE.StartBounty
end
end
local antiSeat
local function stopAutoBounty()
if stopKitOneShot then stopKitOneShot()end
STATE.AfterKillRiseUntil=nil
writeRunIntent(false)
cancelHealthRetreat()
cancelServerHop()
releaseAirHold()
STATE.Running = false
STATE.TargetSuspended,STATE.TargetMissingAt=nil,nil
if antiSeat then antiSeat.Refresh()end
refreshSkillKeepers()
releaseKenKey()
STATE.Killed = {}
STATE.Target = nil
STATE.ManualTarget = nil
STATE.FlyingUp = false
STATE.WaitingToHop = false
cleanupMovement()
stopMeleeLockWatcher()
stopFruitFastAttack()
stopMeleeFastAttack()
Notify("Auto Bounty STOPPED", false)
if _G.AB_UpdateUI then _G.AB_UpdateUI() end
end
local function startAutoBounty()
writeRunIntent(true)
if STATE.Running then return end
STATE.Running = true
STATE.TargetSuspended,STATE.TargetMissingAt=nil,nil
if antiSeat then antiSeat.Refresh()end
refreshSkillKeepers()
if Settings.AutoV4 then pcall(tryActivateV4)end
queueTeleportResume()
STATE.Killed = {}
STATE.Target = nil
STATE.FlyingUp = false
STATE.WaitingToHop = false
STATE.NoTargetSince = nil
STATE.TweenTPCount = 0
STATE.StartBounty = getPlayerBounty(LocalPlayer)
pcall(ensureTeam)
if not driver then
startMeleeLockWatcher()
startFruitFastAttack()
startMeleeFastAttack()
if refreshKitOneShot then refreshKitOneShot()end
end
Notify("Auto Bounty STARTED", true)
if _G.AB_UpdateUI then _G.AB_UpdateUI() end
end
local function toggleAutoBounty()
if STATE.Running then stopAutoBounty() else startAutoBounty() end
end
getgenv().AB_Start = startAutoBounty
getgenv().AB_Stop = stopAutoBounty
getgenv().AB_Toggle = toggleAutoBounty
ownedConnect(RunService.Heartbeat,function()
if not STATE.Running then if driver then driver.Tick(STATE)else updateAirHold()end;return end
if not isCurrentSession() then stopAutoBounty(); return end
if driver then
local ok,reason=pcall(mainLoop)
if not ok then recordLog('Error','Target scan: '..tostring(reason))end
driver.Tick(STATE)
return
end
local recovering=healthRetreatTick()
updateAirHold()
if not recovering then
local ok,reason=pcall(mainLoop)
if not ok then recordLog('Error','Movement or target scan: '..tostring(reason))end
end
updateAirHold()
if STATE.Target~=lastLoggedTarget then
lastLoggedTarget=STATE.Target
recordLog('Target',STATE.Target and('Hunting '..STATE.Target.Name)or'No target. Scanning players while holding in the air.')
end
end)
local sessionTracker=(function()
local path='SweetBounty/session-'..tostring(LocalPlayer.UserId)..'.json'
local session={Earned=0,Lost=0,Elapsed=0,Current=nil,Last=nil}
if getgenv().SweetBountyFromTeleport and readfile then
local ok,stored=pcall(function()return HttpService:JSONDecode(readfile(path))end)
if ok and type(stored)=='table'and stored.UserId==LocalPlayer.UserId then
if type(stored.Source)=='string'then session.Source=stored.Source end
for _,key in ipairs({'Earned','Lost','Elapsed','Current','Last'})do
local v=stored[key]
if type(v)=='number'and v==v and v>=0 and v<math.huge then session[key]=v end
end
end
end
local started=tick()
local elapsedBase=session.Elapsed
local savedAt=-math.huge
local dirty=true
local nextReport=tick()+Settings.WebhookInterval
local busy=false
local status=Settings.WebhookEnabled and(Settings.WebhookURL==''and'Add a Discord webhook URL'or'Report scheduled')or'Reports disabled'
local function duration(seconds)
seconds=math.max(0,math.floor(seconds))
return string.format('%02d:%02d:%02d',math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
end
local watched,watchConnection
local sample
sample=function()
session.Elapsed=elapsedBase+math.max(0,tick()-started)
local current,source,value
local marine=LocalPlayer.Team and LocalPlayer.Team.Name=='Marines'
local names=marine and{'Bounty/Honor','Honor','Bounty'}or{'Bounty/Honor','Bounty','Honor'}
for _,container in ipairs({'Data','leaderstats','Stats','Player'})do
local stats=container=='Player'and LocalPlayer or LocalPlayer:FindFirstChild(container)
if stats then
for _,name in ipairs(names)do
local item=stats:FindFirstChild(name)
local v=item and tonumber(item.Value)or tonumber(stats:GetAttribute(name))
if v and v>=0 and v<math.huge then current=v;source=container..'/'..name;value=item;break end
end
end
if current~=nil then break end
end
if value~=watched then
if watchConnection then watchConnection:Disconnect();watchConnection=nil end
watched=value
if value then watchConnection=ownedConnect(value:GetPropertyChangedSignal('Value'),function()sample()end)end
end
session.Ready=current~=nil
if current and current>=0 and current<math.huge then
if session.Last~=nil and(not session.Source or session.Source==source)and current~=session.Last then
local delta=current-session.Last
if delta>0 then session.Earned=session.Earned+delta else session.Lost=session.Lost-delta end
dirty=true
end
session.Last=current;session.Current=current;session.Source=source
end
return session
end
local function persist()
sample()
savedAt=tick();dirty=false
if not writefile then return end
local ok=pcall(function()
if makefolder then pcall(makefolder,'SweetBounty')end
writefile(path,HttpService:JSONEncode({UserId=LocalPlayer.UserId,Earned=session.Earned,Lost=session.Lost,Elapsed=session.Elapsed,Last=session.Last,Current=session.Current,Source=session.Source}))
end)
if not ok then dirty=true end
end
local function send()
if busy then return false,'A report is already being sent.'end
if Settings.WebhookURL==''then status='Add a Discord webhook URL';return false,status end
local requestFn=request or http_request or(syn and syn.request)or(http and http.request)
if type(requestFn)~='function'then status='Executor HTTP requests are unavailable';return false,status end
sample();busy=true;status='Sending report'
nextReport=tick()+Settings.WebhookInterval
task.spawn(function()
local net=session.Earned-session.Lost
local fields={
{name='Player',value=LocalPlayer.DisplayName..' (@'..LocalPlayer.Name..')',inline=false},
{name='Bounty / honor earned',value=tostring(math.floor(session.Earned)),inline=true},
{name='Bounty / honor lost',value=tostring(math.floor(session.Lost)),inline=true},
{name='Net change',value=(net>=0 and'+'or'')..tostring(math.floor(net)),inline=true},
{name='Current bounty / honor',value=session.Current and tostring(math.floor(session.Current))or'Unavailable',inline=true},
{name='Session time',value=duration(session.Elapsed),inline=true},
{name='Auto bounty',value=STATE.Running and'Running'or'Stopped',inline=true}
}
local ok,response=pcall(function()
return requestFn({Url=Settings.WebhookURL,Method='POST',Headers={['Content-Type']='application/json'},
Body=HttpService:JSONEncode({username='Sweet Bounty',allowed_mentions={parse={}},embeds={{title='Session report',color=13158600,fields=fields,footer={text='Sweet Bounty by Darling'}}}})})
end)
busy=false
local code=ok and type(response)=='table'and tonumber(response.StatusCode or response.Status)
if code and code>=200 and code<300 then
status='Last report sent successfully';recordLog('Webhook',status)
else
status=code and('Report failed (HTTP '..code..')')or'Report failed: executor request error'
if code==429 then nextReport=math.max(nextReport,tick()+60)end
recordLog('Webhook',status)
end
end)
return true,'Sending session report.'
end
local elapsed=0
sample();persist()
ownedConnect(LocalPlayer.DescendantAdded,function()sample()end)
ownedConnect(LocalPlayer.DescendantRemoving,function()task.defer(sample)end)
ownedConnect(RunService.Heartbeat,function(dt)
elapsed=elapsed+dt;if elapsed<1 then return end;elapsed=0
sample()
if tick()-savedAt>=30 or(dirty and tick()-savedAt>=3)then persist()end
if Settings.WebhookEnabled and tick()>=nextReport then
nextReport=tick()+Settings.WebhookInterval
send()
end
end)
ownedConnect(LocalPlayer.OnTeleport,function()persist()end)
return {
Get=sample,Save=persist,Send=send,Duration=duration,
Configure=function()
nextReport=tick()+Settings.WebhookInterval
status=Settings.WebhookEnabled and(Settings.WebhookURL==''and'Add a Discord webhook URL'or'Report scheduled')or'Reports disabled'
end,
Status=function()
return Settings.WebhookEnabled and(status..' · next in '..math.max(0,math.ceil(nextReport-tick()))..'s')or status
end
}
end)()
local performance=(function()
local lighting=game:GetService('Lighting')
local changed=setmetatable({},{__mode='k'})
local connections={}
local generation=0
local originals={}
local flagsStatus='Graphics flags disabled'
local flagValues={DFFlagTextureQualityOverrideEnabled='True',DFIntTextureQualityOverride='0',FIntFRMMinGrassDistance='0',FIntFRMMaxGrassDistance='0'}
local function restoreEffects()
generation=generation+1
for _,c in ipairs(connections)do c:Disconnect()end
table.clear(connections)
for object,properties in pairs(changed)do
for key,value in pairs(properties)do pcall(function()object[key]=value end)end
end
table.clear(changed)
end
local function lower(object)
local key
if object:IsA('ParticleEmitter')or object:IsA('Trail')or object:IsA('Beam')or object:IsA('Fire')or object:IsA('Smoke')or object:IsA('Sparkles')then key='Enabled'
elseif object:IsA('BloomEffect')or object:IsA('BlurEffect')or object:IsA('DepthOfFieldEffect')or object:IsA('SunRaysEffect')then key='Enabled'end
if not key then return end
pcall(function()
if not changed[object]then changed[object]={[key]=object[key]}end
object[key]=false
end)
end
local function effects(enabled)
restoreEffects()
if not enabled then return end
changed[lighting]={GlobalShadows=lighting.GlobalShadows}
pcall(function()lighting.GlobalShadows=false end)
local version=generation
for _,root in ipairs({Workspace,lighting})do
connections[#connections+1]=ownedConnect(root.DescendantAdded,lower)
task.spawn(function()
for index,object in ipairs(root:GetDescendants())do
if version~=generation or not engineAlive then return end
lower(object)
if index%150==0 then task.wait()end
end
end)
end
end
local function flags(enabled)
local setter=setfflag or set_fflag
local getter=getfflag or get_fflag
if type(setter)~='function'or type(getter)~='function'then
flagsStatus='Graphics flags unavailable: executor must support reading and writing flags'
return
end
if not enabled then
for key,value in pairs(originals)do pcall(setter,key,tostring(value))end
table.clear(originals);flagsStatus='Original graphics flags restored';return
end
local applied,skipped=0,0
for key,value in pairs(flagValues)do
local ok,before=pcall(getter,key)
if ok and before~=nil then
if originals[key]==nil then originals[key]=before end
local sent=pcall(setter,key,value)
local checked,after=pcall(getter,key)
if sent and checked and tostring(after):lower()==value:lower()then applied=applied+1 else skipped=skipped+1 end
else skipped=skipped+1 end
end
flagsStatus=applied..' graphics flags verified · '..skipped..' unsupported or unchanged'
recordLog('Performance',flagsStatus)
end
return {Effects=effects,Flags=flags,Status=function()return flagsStatus end,Destroy=function()restoreEffects();flags(false)end}
end)()
if driver then Settings.LowEffects=false;Settings.GraphicsFlags=false end
performance.Effects(Settings.LowEffects)
performance.Flags(Settings.GraphicsFlags)
antiSeat=(function()
local humanoid,previousState,childConnection,seatedConnection
local function detach()
if childConnection then childConnection:Disconnect();childConnection=nil end
if seatedConnection then seatedConnection:Disconnect();seatedConnection=nil end
if humanoid and previousState~=nil then
pcall(function()humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated,previousState)end)
end
humanoid,previousState=nil,nil
end
local function standUp()
if not STATE.Running or not Settings.AntiSeat or not humanoid or humanoid.Health<=0 then return end
if humanoid.Sit or humanoid:GetState()==Enum.HumanoidStateType.Seated then
humanoid.Sit=false
humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
end
end
local function bind(character)
detach()
if not STATE.Running or not Settings.AntiSeat or not character then return end
local function attach(item)
if humanoid or not item:IsA('Humanoid')then return end
humanoid=item
local ok,value=pcall(function()return item:GetStateEnabled(Enum.HumanoidStateType.Seated)end)
if ok then previousState=value end
item:SetStateEnabled(Enum.HumanoidStateType.Seated,false)
seatedConnection=ownedConnect(item.Seated,function(active)if active then standUp()end end)
standUp()
end
childConnection=ownedConnect(character.ChildAdded,attach)
local current=character:FindFirstChildOfClass('Humanoid')
if current then attach(current)end
end
ownedConnect(LocalPlayer.CharacterAdded,function(character)bind(character)end)
return {Refresh=function()bind(LocalPlayer.Character)end,Destroy=detach}
end)()
antiSeat.Refresh()
local kitOneShot=(function()
local connection
local combo,nextAt,lastAt=1,0,-math.huge
local lastTool,lastTarget,lastCharacter
local maxVector=Vector3.new(9e30,9e30,9e30)
local function reset()
combo,nextAt,lastAt=1,0,-math.huge
lastTool,lastTarget,lastCharacter=nil,nil,nil
end
local function stop()
if connection then connection:Disconnect();connection=nil end
reset();STATE.OneShotStatus='Off'
end
local function step()
if not STATE.Running or not Settings.KitOneShot then return end
if STATE.HealthRetreat or STATE.FlyingUp or STATE.WaitingToHop then STATE.OneShotStatus='Paused';return end
local target=STATE.Target
local char=LocalPlayer.Character
local hum=char and char:FindFirstChildOfClass('Humanoid')
local root=char and char:FindFirstChild('HumanoidRootPart')
if not target or not root or not hum or hum.Health<=0 then STATE.OneShotStatus='Waiting for target';return end
local valid,_,_,targetRoot=isTargetValid(target,Settings.MaxDist)
if not valid or STATE.Killed[target]or not targetRoot then STATE.OneShotStatus='Waiting for valid target';return end
if(targetRoot.Position-root.Position).Magnitude>60 then STATE.OneShotStatus='Approaching target';return end
local fruit=getPlayerFruit()
if not fruit or not fruit.Name:lower():find('kitsune',1,true)then STATE.OneShotStatus='Requires Kitsune';return end
local remote=fruit:FindFirstChild('LeftClickRemote')or fruit:FindFirstChild('ClickRemote')
if not remote then STATE.OneShotStatus='Waiting for fruit remote';return end
local stun=char:FindFirstChild('Stun')
local busy=char:FindFirstChild('Busy')
if(stun and(tonumber(stun.Value)or 0)>0)or(busy and busy.Value==true)or char:GetAttribute('Busy')==true then STATE.OneShotStatus='Waiting for stun or busy state';return end
if lastTool~=fruit or lastTarget~=target or lastCharacter~=char then
reset();lastTool,lastTarget,lastCharacter=fruit,target,char
end
local now=tick()
if now<nextAt then return end
if now-lastAt>1 then combo=1 end
local dx,dz=targetRoot.Position.X-root.Position.X,targetRoot.Position.Z-root.Position.Z
local length=math.sqrt(dx*dx+dz*dz)
local direction=length>.001 and Vector3.new(dx/length,0,dz/length)or Vector3.new(0,0,-1)
local firedCombo=combo
local fireDirection=firedCombo>=5 and maxVector or direction
local interval=firedCombo>=5 and .5 or math.max(.05,.2-(tonumber(char:GetAttribute('FruitTAPCooldown'))or 0))
lastAt=now;nextAt=now+interval
local first=pcall(function()remote:FireServer(maxVector,5,false)end)
local second=pcall(function()remote:FireServer(fireDirection,firedCombo,true)end)
combo=firedCombo<5 and firedCombo+1 or 1
STATE.OneShotStatus=first and second and('Kit combo '..firedCombo..'/5')or'Kit request failed'
end
local function refresh()
stop()
if not Settings.KitOneShot or not STATE.Running then return end
STATE.OneShotStatus='Waiting for target'
local elapsed=0
connection=ownedConnect(RunService.Heartbeat,function(dt)
elapsed=elapsed+dt;if elapsed<.05 then return end;elapsed=0
local ok,reason=pcall(step)
if not ok then STATE.OneShotStatus='Kit error';recordLog('Error','Kit mode: '..tostring(reason))end
end)
end
return {Refresh=refresh,Stop=stop}
end)()
refreshKitOneShot=kitOneShot.Refresh
stopKitOneShot=kitOneShot.Stop
local controller={Settings=Settings,State=STATE,Start=startAutoBounty,Stop=stopAutoBounty,Skip=function()skipTarget(false)end,Notify=Notify}
controller.TryV4=tryActivateV4
controller.TryV3=tryActivateV3
controller.TweenTo=TweenTo
controller.CleanupMovement=cleanupMovement
controller.PerformanceStatus=performance.Status
controller.CanAttack=canAttackCurrentTarget
controller.GetSession=sessionTracker.Get
controller.FormatDuration=sessionTracker.Duration
controller.SendReport=sessionTracker.Send
controller.ReportStatus=sessionTracker.Status
controller.Skip=function()
local who=STATE.Target or STATE.ManualTarget
if not who then Notify('There is no current target to skip.',false);return end
userSkipped[who]=tick()+Settings.SkipTargetSeconds
skipTarget(false);cleanupMovement();STATE.NoTargetSince=nil
STATE.Target=findTarget();STATE.LastTargetAt=tick();STATE.ReachedTarget=false
Notify('Skipped '..who.DisplayName..' for '..Settings.SkipTargetSeconds..' seconds.',true)
if not STATE.Target then hopIfTargetsExhausted()end
return STATE.Target
end
controller.ConfigStatus=configStatus
controller.SaveConfig=function()return saveConfig(true)end
controller.OnNotify=function(fn)notificationSink=fn end
controller.GetLogs=function()return eventLogs end
controller.OnLog=function(fn)logSink=fn end
controller.ClearLogs=function()table.clear(eventLogs);if logSink then pcall(logSink)end end
controller.SetOption=function(key,value)
assert(applySetting(key,value),'Invalid setting: '..tostring(key))
if key=='WebhookEnabled'or key=='WebhookURL'or key=='WebhookInterval'then sessionTracker.Configure()end
if key=='LowEffects'then performance.Effects(value)end
if key=='GraphicsFlags'then performance.Flags(value)end
if key=='ResumeAfterHop'then writeRunIntent(STATE.Running)end
if key=='AntiSeat'then antiSeat.Refresh()end
if key=='KitOneShot'then kitOneShot.Refresh()end
if key=='AutoInstinct'or key=='AutoBuso'or key=='AutoV3'or key=='AutoV4'then refreshSkillKeepers()end
normalizeSettings();saveConfig();return Settings[key]
end
controller.DisableKen=function()
Settings.AutoInstinct=false;refreshSkillKeepers();releaseKenKey()
local manager=observationManager()
if manager and type(manager.setActive)=='function'then pcall(function()manager:setActive(false)end)end
if CommE then pcall(function()CommE:FireServer('Ken',false)end)end
saveConfig()
end
controller.GetView=function()return viewSettings end
controller.SetView=function(key,value)
if type(viewSettings[key])~=type(value)then return end
if type(value)=='string'then value=value:sub(1,80)end
viewSettings[key]=value;saveConfig()
end
controller.SetTeam=function(name)
controller.SetOption('Team',name)
task.spawn(function()pcall(ensureTeam)end)
end
function controller.Select(who)userSkipped[who]=nil;STATE.ManualTarget=who;return forceTPToPlayer(who)end
function controller.Hop()
if STATE.HealthRetreat then Notify('Recover health before changing servers.',false);return end
smartHop(true,false)
end
function controller.Destroy()
if not engineAlive then return end
sessionTracker.Save()
performance.Destroy()
antiSeat.Destroy()
saveConfig(true)
stopAutoBounty();engineAlive=false
releaseKenKey()
for _,connection in ipairs(engineConnections)do pcall(function()connection:Disconnect()end)end
for _,thread in ipairs(engineTasks)do if thread~=coroutine.running()then pcall(nativeTask.cancel,thread)end end
if getgenv().AB_Session==SESSION then
getgenv().AB_Session=nil;getgenv().AB_Start=nil;getgenv().AB_Stop=nil;getgenv().AB_Toggle=nil
if getgenv().AB_Settings==Settings then getgenv().AB_Settings=nil end
end
end
return controller
end

return createBountyEngine(driver)

end

local function makeSettings()
-- All distances are studs. Gravity uses the subsequently supplied RJR protocol.
return {
    Version = '0.3.1',
    TweenDistance = 600, TweenSpeed = 185, MaxHorizontal = 30000,
    AttackRange = 60, ApproachDistance = 14,
    EquipDelay = 0.08, SettleTime = 0.25,
    GravityRecovery = 4, FailedGravityRetry = 1.5, FlightStopInterval = 0.2,
    GravityTimeout = 15, CooldownTimeout = 30,
    ArrivalTolerance = 120, ArrivalTimeout = 2,
    WaterMinY = 18, TargetOffset = 3.2,
    SkillHold = 0.1, SkillInterval = 0.25, M1Interval = 0.2,
    MinLevel = 0, MinBounty = 2500000, TeamCheck = true,
    ScanInterval = 0.15, SkipDuration = 60, MaxTargetTime = 90, NoDamageSeconds = 12,
    RetreatAt = 0.25, ReturnAt = 0.65, RetreatHeight = 650,
    AutoHop = true, NoTargetSeconds = 20, EmptyServerDelay = 0, ResumeAfterHop = true,
    HopMinPlayers = 1, HopMaxPlayers = 12, HopMaxAttempts = 10,
    IdleMinHeight = 650, IdleRiseDistance = 100, HopAscentSpeed = 200,
    Aimbot = true, CameraAim = true, Prediction = 0.08,
    Team = 'Pirates', AutoKen = true, AutoBuso = true, AutoPvP = true, AutoV3 = true, AutoV4 = true,
    Categories = {Sword = true, Gun = true, Melee = true, Fruit = true},
    Skills = {Sword = {'Z', 'X'}, Gun = {'Z', 'X'}, Melee = {'Z', 'X', 'C'}, Fruit = {'Z', 'X', 'C'}},
}

end

local NativeGravity=(function()
-- Protocol reference: user-supplied open-source RJR GravityTeleport.
-- Activation: F,true,target CFrame,aim,true. Exit: F,current root CFrame.
-- Multiple unnamed Humanoid RemoteFunctions are tried as in the supplied source.
-- One outstanding call per remote prevents slow servers from accumulating requests.
local Transport = {}
Transport.__index = Transport
function Transport.new(spawn)
    return setmetatable({Spawn = spawn or task.spawn, Sessions = {}, Destroyed = false}, Transport)
end

function Transport:Validate(tool, humanoid)
    if not tool or not tool.Parent then return false, 'Gravity tool unavailable' end
    local flight = tool:FindFirstChild('InFlight')
    if not flight or not flight:IsA('BoolValue') then return false, 'Gravity InFlight BoolValue unavailable' end
    local level = tool:FindFirstChild('Level')
    if level and tonumber(level.Value) and level.Value < 50 then return false, 'Gravity mastery 50 is required' end
    if not humanoid or humanoid.Health <= 0 or humanoid.Sit then return false, 'Living, unseated character required' end
    local remotes = {}
    for _, remote in humanoid:GetChildren() do
        if remote:IsA('RemoteFunction') and remote.Name == '' then table.insert(remotes, remote) end
    end
    if #remotes == 0 then return false, 'Native Gravity skill remotes unavailable' end
    return true, {Tool = tool, Flight = flight, Humanoid = humanoid, Remotes = remotes,
        Pending = {}, Calls = 0, Failures = 0, Errors = {}}
end

function Transport:Dispatch(session, args, kind, spawn)
    if self.Destroyed then return 0 end
    local sent = 0
    for _, remote in session.Remotes do
        if remote.Parent == session.Humanoid and not session.Pending[remote] then
            local call = {Kind = kind}
            session.Pending[remote] = call
            session.Calls += 1; sent += 1
            (spawn or self.Spawn)(function()
                -- Cancelled queued activations must never run after Stop/Destroy.
                if self.Destroyed or (kind == 'Begin' and session.Cancelled) then
                    session.Pending[remote] = nil; return
                end
                call.Entered = true
                local ok, why = pcall(remote.InvokeServer, remote, table.unpack(args, 1, args.n))
                if not ok then
                    session.Failures += 1
                    session.Errors[remote] = tostring(why)
                end
                if session.Pending[remote] == call then session.Pending[remote] = nil end
            end)
        end
    end
    return sent
end

function Transport:Begin(tool, humanoid, root, goal, aim)
    assert(not self.Destroyed, 'Gravity transport destroyed')
    assert(not self.Session, 'Previous Gravity session has not been finalized')
    local ok, session = self:Validate(tool, humanoid)
    assert(ok, session)
    assert(not session.Flight.Value, 'Already in Gravity flight')
    session.Root, session.Character, session.Goal = root, humanoid.Parent, goal
    self.Session = session
    table.insert(self.Sessions, session)
    self:Dispatch(session, table.pack('F', true, goal, aim or goal.Position, true), 'Begin')
    return session
end

function Transport:Adopt(tool, humanoid, root)
    if self.Session then return self.Session end
    local ok, session = self:Validate(tool, humanoid)
    assert(ok, session)
    session.Root, session.Character = root, humanoid.Parent
    self.Session = session; table.insert(self.Sessions, session)
    return session
end

function Transport:Cancel()
    if self.Session then self.Session.Cancelled = true end
end

function Transport:Stop(spawn)
    local session = self.Session
    if not session then return 0 end
    session.Cancelled = true
    if not session.Root.Parent or session.Humanoid.Parent ~= session.Character then return 0 end
    return self:Dispatch(session, table.pack('F', session.Root.CFrame), 'End', spawn)
end

function Transport:Pending()
    local n = 0
    for _ in pairs(self.Session and self.Session.Pending or {}) do n += 1 end
    return n
end

function Transport:Finish()
    local s = self.Session
    if not s then return end
    assert(self:Pending() == 0, 'Native Gravity requests still pending')
    assert(not (s.Flight.Parent and s.Flight.Value), 'Gravity flight is still active')
    self.Session = nil
    for i = #self.Sessions, 1, -1 do if self.Sessions[i] == s then table.remove(self.Sessions, i) end end
end

function Transport:DiscardCharacter(character)
    local s = self.Session
    if s and s.Character ~= character then s.Cancelled = true; self.Session = nil end
    for i = #self.Sessions, 1, -1 do
        if self.Sessions[i].Character ~= character then table.remove(self.Sessions, i) end
    end
end

function Transport:Destroy()
    if self.Destroyed then return end
    self:Cancel()
    -- A dispatched InvokeServer cannot be unsent. Attempt an owned release;
    -- the caller must not interpret destruction as a server acknowledgment.
    if self.Session and self.Session.Flight.Parent and self.Session.Flight.Value then
        self:Stop(function(fn) coroutine.wrap(fn)() end)
    end
    self.Destroyed = true
    self.Session = nil; table.clear(self.Sessions)
end
return Transport

end)()

local prepareGravity=(function()
-- Equip before looking for tool-created values/remotes. Never dispatch a skill here.
return function(tool,humanoid,character,validate,active)
    if not tool or not tool.Parent then return false,'Gravity tool unavailable'end
    if not humanoid or humanoid.Health<=0 or humanoid.Sit then return false,'Living, unseated character required'end
    local level=tool:FindFirstChild('Level')
    if level and tonumber(level.Value)and tonumber(level.Value)<50 then return false,'Gravity mastery 50 is required'end
    local previous=character:FindFirstChildOfClass('Tool')
    local changed=tool.Parent~=character
    if changed then
        local ok,why=pcall(humanoid.EquipTool,humanoid,tool)
        if not ok then return false,'Could not equip Gravity: '..tostring(why)end
    end
    local deadline=os.clock()+(changed and 2 or 0)
    local ok,why
    repeat
        if active and not active()then ok,why=false,'Gravity preparation cancelled';break end
        if humanoid.Parent~=character or humanoid.Health<=0 or not tool.Parent then ok,why=false,'Character or tool changed during preparation';break end
        if tool.Parent~=character then ok,why=false,'Gravity must remain equipped during preparation';break end
        ok,why=validate(tool,humanoid)
        if ok then return true,why end
        if os.clock()>=deadline then break end
        task.wait(.05)
    until false
    if changed and previous and previous.Parent and tool.Parent==character and humanoid.Parent==character and humanoid.Health>0 then
        pcall(humanoid.EquipTool,humanoid,previous)
    end
    return false,why
end

end)()

local Controller=(function()
-- Synchronous state machine. No task.delay, yielded action, or competing loop owns input.
local Controller = {}
Controller.__index = Controller

function Controller.new(adapter, settings)
    return setmetatable({
        Adapter = adapter, Settings = settings, Running = false, Phase = 'Idle',
        Status = 'Ready', TargetId = nil, Skipped = {}, Logs = {}, Held = {},
        NextScan = 0, NextAttack = 0, ToolCursor = 0, SkillCursors = setmetatable({}, {__mode = 'k'}),
        Requests = 0, Transfers = 0, Failures = 0, Now = 0,
    }, Controller)
end

function Controller:Log(message)
    table.insert(self.Logs, 1, {At = self.Now, Text = message})
    if #self.Logs > 40 then table.remove(self.Logs) end
    if self.OnLog then pcall(self.OnLog,message)end
end

function Controller:SetPhase(phase, status)
    self.Phase, self.Status, self.PhaseAt = phase, status or phase, self.Now
end

function Controller:ReleaseAll()
    local failures = {}
    for key in pairs(self.Held) do
        local ok, why = pcall(self.Adapter.Release, self.Adapter, key)
        if ok then self.Held[key] = nil else table.insert(failures, key .. ': ' .. tostring(why)) end
    end
    return #failures == 0, table.concat(failures, '; ')
end

function Controller:ClearInputs()
    local ok, why = self:ReleaseAll()
    assert(ok, 'Input release failed: ' .. why)
end

function Controller:Press(key)
    assert(not self.Held[key], 'Input already owned: ' .. key)
    -- Record ownership before calling an input API; it can fail after dispatch.
    self.Held[key] = true
    self.Adapter:Press(key)
end

function Controller:Release(key)
    if self.Held[key] then
        self.Adapter:Release(key)
        self.Held[key] = nil
    end
end

function Controller:Fault(reason)
    self.Running = false
    self.Hopping=nil;pcall(self.Adapter.CancelHop,self.Adapter)
    pcall(self.Adapter.CancelGravity, self.Adapter)
    if self.Transfer then self.Transfer.Recovering = true end
    local ok, cleanup = self:ReleaseAll()
    pcall(self.Adapter.ClearAim, self.Adapter)
    pcall(self.Adapter.RestoreMovement, self.Adapter)
    self.Skill = nil
    self.Failures += 1
    self:SetPhase('Paused', reason .. (ok and '' or ' | Input release failed: ' .. cleanup))
    self:Log(self.Status)
end

function Controller:Start()
    if self.Hopping then self.Adapter:CancelHop();self.Hopping,self.HopNeedsStart=nil,nil;self.Adapter:EndIdle()end
    if self.Running then return end
    -- A new run must not inherit an old target's timeout or retreat state.
    self.TargetId,self.TargetToken,self.TargetAt,self.OwnToken=nil,nil,nil,nil
    self.ProgressAt,self.ProgressHealth,self.WasInRange=nil,nil,nil
    self.Skill,self.Retreating,self.NoTargetSince,self.LastCombatAt=nil,nil,nil,nil
    self.ReengagePending,self.V4Reserved=nil,nil
    self.NextAttack,self.NextScan,self.ToolCursor=0,0,0
    local ok, reason = self:ReleaseAll()
    if not ok then self:Fault('Cannot restart until input releases: ' .. reason); return end
    -- A previously interrupted flight must be recovered before movement/combat.
    if self.Transfer then
        self.Adapter:CancelGravity()
        self.Transfer.Recovering = true
        self.Transfer.Deadline = self.Now + self.Settings.GravityTimeout
        self.Transfer.TimedOut = nil
        self:SetPhase('RecoverFlight', 'Recovering interrupted Gravity flight')
    else self:SetPhase('Searching', 'Searching for an eligible target') end
    self.Running = true
    self:Log('Started')
end

function Controller:Stop()
    self.Running = false
    self.Adapter:CancelGravity()
    self.Adapter:CancelHop();self.Hopping,self.PendingHop=nil,nil
    local ok, why = self:ReleaseAll()
    self.Adapter:ClearAim()
    self.Adapter:RestoreMovement()
    self.Skill = nil
    self.ReengagePending,self.V4Reserved=nil,nil
    if self.Transfer then self.Transfer.Recovering = true end
    self:SetPhase('Paused', ok and 'Paused' or ('Input release failed: ' .. why))
    self:Log(self.Status)
end

function Controller:Skip(reason,keepPreference)
    if self.TargetId then self.Skipped[self.TargetId] = self.Now + self.Settings.SkipDuration end
    self.TargetId, self.TargetToken, self.Skill = nil, nil, nil
    self.ProgressAt,self.ProgressHealth,self.WasInRange=nil,nil,nil
    if not keepPreference then self.PreferredTarget=nil end
    local ok, why = self:ReleaseAll()
    self.Adapter:ClearAim()
    self.Adapter:RestoreMovement()
    if not ok then self:Fault('Skip input cleanup: ' .. why); return end
    if self.Transfer then
        self.Adapter:CancelGravity()
        self.Transfer.Recovering = true
        self.Transfer.Deadline = self.Now + self.Settings.GravityTimeout
        self.Transfer.TimedOut = nil
        self:SetPhase('RecoverFlight', 'Skipped target; finishing flight exit first')
    elseif self.Running then self:SetPhase('Searching', 'Target skipped') end
    self.NextScan = 0
    self:Log(reason or'Target skipped')
end

function Controller:Select(target)
    self.TargetId,self.TargetToken,self.TargetAt=target.Id,target.Token,self.Now
    self.NoTargetSince,self.TransferMisses=nil,0
    self.ProgressAt,self.ProgressHealth,self.WasInRange=nil,nil,nil
    self.Adapter:EndIdle()
    self:Log('Target: '..target.Name)
    self:SetPhase('Chasing','Target acquired')
end

function Controller:HopStep(dt)
    if self.HopNeedsStart then
        self.HopNeedsStart=nil
        local ok,why=self.Adapter:Hop()
        if not ok then self.Hopping=false;self.Status=tostring(why);return end
    end
    if not self.HopManual and self.Running and self.Now>=(self.NextScan or 0)then
        self.NextScan=self.Now+self.Settings.ScanInterval
        local candidate=self.Adapter:Choose(self.Skipped,self.PreferredTarget)
        if candidate then
            self.Adapter:CancelHop();self.Hopping=false;self:Select(candidate)
            self:Log('New target found; pending automatic hop cancelled');return
        end
    end
    if not self.Adapter:HopActive()then
        self.Hopping=false;self.NextScan=0;self.Adapter:EndIdle();return
    end
    self.Adapter:ClearAim();self.Adapter:IdleRise('Hop',dt)
    self:SetPhase('ServerHop',self.Adapter.HopStatus or'Ascending while changing server')
end

-- Native protocol follows the supplied RJR GravityTeleport / InFlight logic.
function Controller:GravityStep(s)
    local a, c, now = self.Transfer, self.Settings, self.Now
    if s.OwnToken ~= a.OwnToken or not s.Alive then
        self:ClearInputs(); self.Adapter:RestoreMovement(); self.Adapter:EndFlight()
        self.Transfer = nil
        self:SetPhase('Waiting', 'Character changed; old Gravity session discarded')
        return
    end
    if not a.Recovering and (not s.Target or s.Target.Id ~= a.TargetId or s.Target.Token ~= a.TargetToken) then
        a.Recovering = true
        self:SetPhase('RecoverFlight', 'Target changed; finishing owned flight first')
    end
    if a.Recovering and not a.Started then
        self.Transfer = nil; self.Adapter:RestoreMovement()
        self:SetPhase('Searching', 'Cancelled before activation'); return
    end
    if self.Phase == 'EquipGravity' then
        if s.Equipped ~= a.Tool or now < a.EquipAt then return end
        if now >= a.Deadline then self:Fault('Gravity preparation timed out: ' .. tostring(s.FlightReason)); return end
        if s.Flight == 'Unknown' then
            self.Status = 'Gravity tool has no readable InFlight state'; return
        end
        if s.Flight == 'Active' then
            a.Started, a.Recovering, a.SawFlight = true, true, true
            self:SetPhase('RecoverFlight', 'Ending existing Gravity flight first'); return
        end
        if s.FCooldown == 'Cooling' or now < (self.NextGravityAt or 0) then
            self.Status = 'Gravity F cooling down; no teleport request'; return
        end
        if s.Busy or s.Stunned then self.Status = 'Waiting for current action before Gravity'; return end
        a.Started, a.StartedAt, a.Deadline = true, now, now + c.GravityTimeout
        a.Destination = self.Adapter:BeginGravity(s.Target.Position)
        self:SetPhase('CastGravity', 'Native Gravity cast sent; waiting for InFlight')
        return
    end
    local pending = self.Adapter:GravityPending()
    if s.Flight == 'Active' then
        a.QuietSince = nil
        a.SawFlight = true
        if not a.LastStopAt or now - a.LastStopAt >= c.FlightStopInterval then
            self.Adapter:StopGravity()
            a.LastStopAt = now
        end
        if not a.Recovering then self:SetPhase('ExitGravity', 'Flight active; retrying the native stop after cast completion') end
    end
    if now >= a.Deadline and (pending > 0 or s.Flight ~= 'Inactive') then
        -- Keep the session for cleanup: a timed-out InvokeServer can reply late.
        -- Paused ticks continue only cancellation of that owned flight.
        if not a.TimedOut then
            a.TimedOut, a.Recovering = true, true
            self:Fault('Gravity acknowledgement timed out; monitoring late flight cleanup')
        end
        return
    end
    if pending > 0 then a.QuietSince = nil; self.Status = 'Waiting for native Gravity request completion'; return end
    if s.Flight == 'Unknown' then self.Status = 'Waiting for native InFlight feedback'; return end
    if s.Flight == 'Active' or s.Busy or s.Stunned then
        a.QuietSince=nil
        if s.Flight~='Active'then
            self.Status=s.Stunned and'Flight ended; waiting for stun to clear'or'Flight ended; waiting for the current action to finish'
            if now>=a.Deadline then self:Fault('Gravity exited but busy/stun did not clear. Stop the active action before restarting.')end
        end
        return
    end
    if not a.SawFlight and now - (a.StartedAt or now) < 0.3 then return end
    local near = a.Destination and self.Adapter:Near(a.Destination, c.ArrivalTolerance)
    if not a.Recovering and (not a.SawFlight or not near) then a.Missed = true end
    if s.FCooldown == 'Cooling' then self.Status = 'Flight ended; waiting for F cooldown before weapon handoff'; return end
    a.QuietSince = a.QuietSince or now
    if now - a.QuietSince < c.SettleTime then return end
    self.Adapter:RestoreMovement(); self.Adapter:EndFlight()
    self.Transfer = nil
    self.NextAttack, self.NextGravityAt = now + c.EquipDelay, now + c.GravityRecovery
    if a.Missed then
        self.TransferMisses = (self.TransferMisses or 0) + 1
        self.NextGravityAt = now + c.FailedGravityRetry
        self:Log('Gravity did not confirm arrival; attempt ' .. self.TransferMisses .. '/2')
        if self.TransferMisses >= 2 then self:Skip(); return end
    elseif not a.Recovering then self.Transfers += 1; self.TransferMisses = 0 end
    self:SetPhase(self.Running and 'Chasing' or 'Paused', 'Gravity InFlight is false; equipment unlocked')
end

function Controller:CombatStep(s)
    local c, now = self.Settings, self.Now
    local skill = self.Skill
    if skill then
        if s.Equipped ~= skill.Tool then
            if not skill.Done and now - skill.At < 0.6 then return end
            self:ClearInputs(); self.Skill = nil; self.NextAttack = now + c.SkillInterval; return
        end
        self.Adapter:Aim(s.Target, skill.Kind)
        if skill.Key and self.Held[skill.Key] then
            if now < skill.ReleaseAt then return end
            self:Release(skill.Key)
            skill.ReleasedAt = now
            return
        end
        if s.Busy or s.Stunned then
            if now - skill.At > 10 then self:Skip('Combat action stalled; released input and selecting another player') end
            return
        end
        if skill.Done then
            if now < (skill.ReleasedAt or skill.At) + c.EquipDelay then return end
            self.Skill, self.NextAttack = nil, now + c.SkillInterval
            return
        end
        if now < skill.At + c.EquipDelay then return end
        self.Adapter:Aim(s.Target, skill.Kind)
        local choices = c.Skills[skill.Kind] or {}
        local cursor = self.SkillCursors[skill.Tool] or 0
        for i = 1, #choices do
            local index = (cursor + i - 1) % #choices + 1
            local key = choices[index]
            if self.Adapter:Cooldown(skill.Tool, key) == 'Ready' then
                self:Press(key)
                self.LastCombatAt = now
                skill.Key, skill.ReleaseAt, skill.Done = key, now + c.SkillHold, true
                self.SkillCursors[skill.Tool] = index
                self.Requests += 1
                self.Status = skill.Kind .. ' · ' .. key
                return
            end
        end
        if self.Adapter:CanM1(skill.Tool) then
            self.Adapter:Click(skill.Tool)
            self.LastCombatAt = now
            self.Requests += 1
            self.Status = skill.Kind .. ' · M1 request'
            skill.Done, skill.ReleasedAt = true, now + c.M1Interval
        elseif now - skill.At > 0.6 then
            skill.Done = true
            self.Status = skill.Kind .. ' · no ready skills'
        end
        return
    end
    if s.Busy or s.Stunned then self:SetPhase('WaitingAction',s.Stunned and'Waiting for stun to clear'or'Waiting for the current action to finish');return end
    if now<self.NextAttack then return end
    local tools = self.Adapter:CombatTools(c.Categories)
    if #tools == 0 then self.Status = 'No enabled combat tools found'; return end
    self.ToolCursor = self.ToolCursor % #tools + 1
    local selected = tools[self.ToolCursor]
    self.Adapter:Equip(selected.Tool)
    self.Skill = {Tool = selected.Tool, Kind = selected.Kind, At = now}
end

function Controller:Tick(now, dt)
    self.Now = now
    if self.Hopping and not self.Transfer then self:HopStep(dt);return end
    -- Retry failed key-up while paused; never issue any new key-down here.
    if not self.Running then
        if next(self.Held) then self:ReleaseAll() end
        if self.Transfer then
            local sample = self.Adapter:Read(self.TargetId)
            if self.Transfer.Started then self.Transfer.Recovering = true; self:GravityStep(sample)
            else self.Transfer = nil end
        end
        return
    end
    local s, c = self.Adapter:Read(self.TargetId), self.Settings
    self.Snapshot = s
    if self.Transfer then self:GravityStep(s); return end
    if self.OwnToken and self.OwnToken ~= s.OwnToken then
        self:ClearInputs(); self.Adapter:RestoreMovement(); self.Skill = nil
        self.TargetId, self.TargetToken = nil, nil
    end
    self.OwnToken = s.OwnToken
    if not s.Alive then
        self:ClearInputs(); self.Adapter:ClearAim(); self.Skill = nil
        self:SetPhase('Waiting', 'Waiting for a living character'); return
    end
    if s.InputError then self:Fault('Input failed: ' .. s.InputError); return end
    if self.TargetId and (not s.Target or s.Target.Token ~= self.TargetToken) then
        self:Skip(s.TargetFailure=='Defeated'and'Target defeated; selecting another player'or'Target unavailable; selecting another player')
        if self.Transfer then return end
    end
    if not self.TargetId then
        self.Adapter:ClearAim()
        self.Adapter:IdleRise('Search',dt)
        if now < self.NextScan then return end
        self.NextScan = now + c.ScanInterval
        for id, untilTime in pairs(self.Skipped) do if now >= untilTime then self.Skipped[id] = nil end end
        local target = self.Adapter:Choose(self.Skipped, self.PreferredTarget)
        if target then
            self:Select(target)
        else
            self.NoTargetSince = self.NoTargetSince or now
            local scan=self.Adapter.LastScan
            local detail=scan and scan.BountyFilter and(' · '..scan.BountyFilter..' below bounty filter')or''
            self:SetPhase('Searching', 'Ascending while scanning'..detail..(not c.AutoHop and' · auto hop is off'or''))
            local exhausted=scan and scan.Others>0 and scan.Defeated+scan.Skipped>=scan.Others
            local delay=scan and scan.Others==0 and c.EmptyServerDelay or c.NoTargetSeconds
            if c.AutoHop and(exhausted or now-self.NoTargetSince>=delay)then self:RequestHop(false) end
        end
        return
    end
    if now - self.TargetAt > c.MaxTargetTime then self:Skip(); return end
    local enabled=c.Categories.Sword or c.Categories.Gun or c.Categories.Melee or c.Categories.Fruit
    if enabled and not s.LocalProtected and(self.LastCombatAt or -math.huge)>=(self.TargetAt or now)and type(s.Target.Health)=='number'and s.Target.Distance<=c.AttackRange then
        if not self.WasInRange or not self.ProgressHealth or s.Target.Health<self.ProgressHealth then self.ProgressAt=now end
        self.WasInRange,self.ProgressHealth=true,s.Target.Health
        if now-(self.ProgressAt or now)>=c.NoDamageSeconds then self:Skip('No damage progress; selecting another player');return end
    else self.WasInRange=false;self.ProgressAt=nil end
    if s.HealthFraction<=c.RetreatAt then
        if not self.Retreating then self.Adapter:RestoreMovement()end
        self.Retreating=true
    end
    if self.Retreating then
        self:ClearInputs(); self.Skill = nil; self.Adapter:ClearAim()
        if s.HealthFraction >= c.ReturnAt then
            self.Retreating=false;self.ReengagePending=true
            self.ProgressAt,self.ProgressHealth,self.WasInRange=nil,nil,nil
            self.Adapter:RestoreMovement();self:Log('Health recovered; checking height before re-engaging')
        else self:SetPhase('Retreating', 'Recovering health'); self.Adapter:Retreat(dt); return end
    end
    if s.Flight == 'Active' then
        if not s.Gravity then self:Fault('Flight is active but Gravity tool is unavailable'); return end
        self:ClearInputs(); self.Skill = nil
        self.Transfer = {OwnToken = s.OwnToken, Tool = s.Gravity, Started = true, Recovering = true,
            SawFlight = true, Deadline = now + c.CooldownTimeout}
        self.Adapter:Equip(s.Gravity)
        self:SetPhase('RecoverFlight', 'Recovering existing flight before combat'); return
    end
    local highReturn=self.ReengagePending and s.OwnPosition and s.Target.Position
        and(s.OwnPosition.Y-s.Target.Position.Y)>=(c.ReturnTeleportHeight or 150)
    if(s.Target.Distance>=c.TweenDistance or highReturn)and s.Gravity then
        if s.Busy or s.Stunned or now-(self.LastCombatAt or -math.huge)<0.5 then
            self:ClearInputs();self.Skill=nil
            self.Status='Waiting for the combat action to finish before equipping Gravity'
            return
        end
        self:ClearInputs(); self.Skill = nil; self.Adapter:ClearAim(); self.Adapter:RestoreMovement()
        self.Transfer = {OwnToken = s.OwnToken, TargetId = s.Target.Id, TargetToken = s.Target.Token,
            Tool = s.Gravity, EquipAt = now + c.EquipDelay, Deadline = now + c.CooldownTimeout}
        self.Adapter:Equip(s.Gravity)
        self.ReengagePending=nil
        self:SetPhase('EquipGravity',highReturn and'Health recovered; returning to the enemy with Gravity'or'Equipping Gravity for long-distance travel');return
    end
    if s.Target.Distance<=c.AttackRange then self.ReengagePending=nil end
    self.Adapter:Chase(s.Target.Position, dt)
    if s.Target.Distance > c.AttackRange then
        self:ClearInputs(); self.Skill = nil
        self:SetPhase('Chasing', s.Gravity and 'Closing distance' or 'Gravity unavailable; using tween movement')
        return
    end
    if s.LocalProtected then
        self:ClearInputs();self.Skill=nil;self.Adapter:ClearAim()
        local reason=s.LocalProtectionReason or'Protection'
        self:SetPhase('Protected',({SafeZone='Your character is in a safe zone; moving toward the target',PvPDisabled='Your PvP is disabled; waiting for Auto PvP',SpawnProtection='Waiting for your spawn protection to end'})[reason]or'Waiting for your protection to end')
        return
    end
    self:SetPhase('Hunting', self.Status)
    self:CombatStep(s)
end

function Controller:Step(now, dt)
    local ok, reason = xpcall(function() self:Tick(now, math.min(dt, 0.1)) end, debug.traceback)
    if not ok then self:Fault('Controller error: ' .. tostring(reason)) end
end

function Controller:RequestHop(manual)
    if self.Hopping then return end
    self:ClearInputs();self.Skill=nil;self.Adapter:ClearAim()
    self.TargetId,self.TargetToken=nil,nil
    self.Hopping,self.HopNeedsStart,self.HopManual=true,true,manual~=false
    if self.Transfer then
        self.Adapter:CancelGravity();self.Transfer.Recovering=true
        self.Status='Hop queued until Gravity exits'
    else self:SetPhase('ServerHop','Preparing server hop · ascending')end
    self:Log(self.Status)
end

return Controller

end)()

local createMouseBridge=(function()
-- Adapt only the game's native Mouse table, keeping original writes/restoration.
return function(mouse)
    if type(mouse) ~= 'table' then return nil, 'Native Mouse module unavailable' end
    local prior = getmetatable(mouse)
    if prior ~= nil and type(prior) ~= 'table' then return nil, 'Native Mouse metatable is protected' end
    local stored = {Hit = rawget(mouse, 'Hit'), Target = rawget(mouse, 'Target')}
    local meta = table.clone(prior or {})
    local part, hit
    local function original(t, k)
        if stored[k] ~= nil then return stored[k] end
        local index = prior and prior.__index
        if type(index) == 'function' then return index(t, k) end
        return type(index) == 'table' and index[k] or nil
    end
    meta.__index = function(t, k)
        if k == 'Hit' then return hit or original(t, k) end
        if k == 'Target' then return part or original(t, k) end
        local index = prior and prior.__index
        if type(index) == 'function' then return index(t, k) end
        return type(index) == 'table' and index[k] or nil
    end
    meta.__newindex = function(t, k, v)
        if k == 'Hit' or k == 'Target' then stored[k] = v; return end
        local index = prior and prior.__newindex
        if type(index) == 'function' then index(t, k, v)
        elseif type(index) == 'table' then index[k] = v else rawset(t, k, v) end
    end
    local ok, why = pcall(function()
        setmetatable(mouse, meta)
        rawset(mouse, 'Hit', nil); rawset(mouse, 'Target', nil)
    end)
    if not ok then return nil, tostring(why) end
    return {
        Set = function(_, nextPart, nextHit) part, hit = nextPart, nextHit end,
        Destroy = function()
            part, hit = nil, nil
            if getmetatable(mouse) ~= meta then return end
            setmetatable(mouse, prior)
            rawset(mouse, 'Hit', stored.Hit); rawset(mouse, 'Target', stored.Target)
        end,
    }
end

end)()

local ServerHop=(function()
-- Port of Sweet-Bounty-fixed.lua's hop flow: native UI/browser, public API,
-- TeleportService fallback, combat wait, acknowledgment and retry.
local Hop = {}
Hop.__index = Hop

function Hop.new(adapter)
    local self=setmetatable({Adapter=adapter,Generation=0,Visited={},Connections={},Active=false},Hop)
    local teleport=adapter.S.TeleportService
    if teleport and teleport.TeleportInitFailed then
        table.insert(self.Connections,teleport.TeleportInitFailed:Connect(function(who,result,message)
            if self.Active and who==adapter.Player and self.Expected then
                self.Failure=tostring(message or result);self.Started=false
                adapter.HopStatus='Teleport rejected: '..self.Failure
            end
        end))
    end
    if adapter.Player.OnTeleport then
        table.insert(self.Connections,adapter.Player.OnTeleport:Connect(function(state)
            if not self.Active or not self.Expected then return end
            if state==Enum.TeleportState.Failed then self.Failure='Teleport failed';self.Started=false
            elseif state==Enum.TeleportState.RequestedFromServer or state==Enum.TeleportState.Started
                or state==Enum.TeleportState.WaitingForServer or state==Enum.TeleportState.InProgress then
                self.Started=true;adapter.HopStatus='Teleport handoff received'
            end
        end))
    end
    return self
end

function Hop:Valid(generation)
    return self.Active and self.Adapter.Alive and self.Generation==generation
end

function Hop:RestoreBrowser()
    local saved=self.BrowserUI;self.BrowserUI=nil
    if saved then pcall(function()
        saved.Screen.Enabled=saved.Enabled;saved.Frame.Visible=saved.Visible;saved.Frame.Position=saved.Position
        if saved.Scroll then saved.Scroll.CanvasPosition=saved.Canvas end
    end)end
end

function Hop:Cancel()
    self.Generation+=1;self.Active=false
    self:RestoreBrowser()
    self.Adapter.HopStatus=nil
end

function Hop:Wait(generation,seconds,stop)
    local deadline=os.clock()+seconds
    repeat
        if not self:Valid(generation)then return false end
        if stop and stop()then return true end
        if os.clock()>=deadline then return true end
        task.wait(.1)
    until false
end

function Hop:BeforeJoin(generation)
    while self:Valid(generation)and self.Adapter:InCombat()do
        self.Adapter.HopStatus='Waiting for combat to end · ascending'
        task.wait(.1)
    end
    if not self:Valid(generation)then return false end
    if self.Adapter.ShouldHop and not self.Adapter.ShouldHop()then self:Cancel();return false end
    return true
end

function Hop:BrowserCall(generation,browser,...)
    if self.BrowserPending then return false,'Native browser still responding',true end
    local args=table.pack(...);local call={Done=false}
    self.BrowserPending=call
    task.spawn(function()
        if not self:Valid(generation)then call.Done=true;self.BrowserPending=nil;return end
        call.Ok,call.Result=pcall(browser.InvokeServer,browser,table.unpack(args,1,args.n))
        call.Done=true
        if self.BrowserPending==call then self.BrowserPending=nil end
    end)
    self:Wait(generation,8,function()return call.Done or self.Started end)
    if self.Started then return true,nil,false end
    if not call.Done then return false,'Native browser did not respond',true end
    return call.Ok and call.Result~=false,call.Result,false
end

function Hop:Candidates(generation)
    local adapter,c=self.Adapter,self.Adapter.Settings
    local candidates,seen={},{}
    local function add(id,count,capacity)
        count,capacity=tonumber(count),tonumber(capacity)
        if type(id)~='string'or id==''or id==game.JobId or seen[id]then return end
        if count and(count<c.HopMinPlayers or count>c.HopMaxPlayers or(capacity and count>=capacity))then return end
        if self.Visited[id]and os.clock()-self.Visited[id]<1800 then return end
        seen[id]=true;table.insert(candidates,{Id=id,Count=count or 0})
    end
    local pg=adapter.Player:FindFirstChildOfClass('PlayerGui')
    local screen=pg and pg:FindFirstChild('ServerBrowser')
    local frame=screen and screen:FindFirstChild('Frame')
    if frame then
        local scroll=frame:FindFirstChild('ScrollingFrame')
        self.BrowserUI={Screen=screen,Frame=frame,Scroll=scroll,Enabled=screen.Enabled,
            Visible=frame.Visible,Position=frame.Position,Canvas=scroll and scroll.CanvasPosition}
        pcall(function()
            frame.Position=UDim2.new(2,0,0,0);frame.Visible=true;screen.Enabled=true
            if not self:Wait(generation,.15)then return end
            local total=scroll and math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteSize.Y)or 0
            local stride=scroll and math.max(200,scroll.AbsoluteSize.Y*.9)or 400
            for index=0,math.min(50,math.ceil(total/stride))do
                if not self:Valid(generation)then return end
                if scroll then scroll.CanvasPosition=Vector2.new(0,math.min(total,index*stride))end
                if not self:Wait(generation,.05)then return end
                for _,join in screen:GetDescendants()do
                    if join:IsA('GuiButton')and join.Name=='Join'then
                        local label=join.Parent and join.Parent:FindFirstChild('TextLabel',true)
                        local count,capacity
                        if label then count,capacity=label.Text:match('Players:%s*(%d+)%s*/%s*(%d+)')end
                        add(join:GetAttribute('Job'),count,capacity)
                    end
                end
                if #candidates>0 then break end
            end
        end)
        self:RestoreBrowser()
    end
    local browser=adapter.S.ReplicatedStorage:FindFirstChild('__ServerBrowser')
    if #candidates==0 and browser and browser:IsA('RemoteFunction')then
        for page=1,15 do
            if not self:Valid(generation)then return candidates,browser end
            adapter.HopStatus='Reading native server page '..page
            local good,data,pending=self:BrowserCall(generation,browser,page)
            if good and type(data)=='table'then
                for id,info in pairs(data)do
                    if type(info)=='table'then add(info.Job or info.JobId or id,info.Count or info.playing,info.Capacity or info.MaxPlayers or info.maxPlayers)end
                end
            end
            if pending or #candidates>0 then break end
        end
    end
    if #candidates==0 then
        local cursor
        for _=1,6 do
            if not self:Valid(generation)then return candidates,browser end
            adapter.HopStatus='Reading public server list'
            local url='https://games.roblox.com/v1/games/'..game.PlaceId..'/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true'
            if cursor then url..='&cursor='..adapter.S.HttpService:UrlEncode(cursor)end
            local good,data=pcall(function()
                local fetch=request or http_request or(syn and syn.request)or(http and http.request)or(fluxus and fluxus.request)
                local raw
                if type(fetch)=='function'then
                    local response=fetch({Url=url,Method='GET'})
                    assert(tonumber(response.StatusCode or response.Status)==200,'Server list request failed')
                    raw=response.Body
                else raw=game:HttpGet(url,true)end
                return adapter.S.HttpService:JSONDecode(raw)
            end)
            if not self:Valid(generation)then return candidates,browser end
            if not good or type(data)~='table'then break end
            for _,info in data.data or{}do add(info.id,info.playing,info.maxPlayers)end
            cursor=data.nextPageCursor
            if #candidates>0 or type(cursor)~='string'or cursor==''then break end
            if not self:Wait(generation,.3)then break end
        end
    end
    table.sort(candidates,function(a,b)return a.Count==b.Count and a.Id<b.Id or a.Count>b.Count end)
    return candidates,browser
end

function Hop:Round(generation)
    local adapter=self.Adapter
    self.Started,self.Failure,self.Expected=false,nil,nil
    if adapter.QueueResume then
        local ok,why=pcall(adapter.QueueResume)
        if not ok then adapter.HopStatus='Resume queue unavailable: '..tostring(why)end
    end
    local candidates,browser=self:Candidates(generation)
    if not self:Valid(generation)then return false end
    if #candidates==0 then
        if not self:BeforeJoin(generation)then return false end
        self.Expected='public-matchmaking';self.Started,self.Failure=false,nil
        adapter.HopStatus='No filtered servers; requesting Roblox matchmaking'
        local ok,why=pcall(adapter.S.TeleportService.Teleport,adapter.S.TeleportService,game.PlaceId,adapter.Player)
        if not ok then self.Failure=tostring(why);return false end
        self:Wait(generation,10,function()return self.Started or self.Failure end)
        return self.Started==true
    end
    for index=1,math.min(#candidates,adapter.Settings.HopMaxAttempts)do
        if not self:BeforeJoin(generation)then return false end
        local chosen=candidates[index]
        self.Visited[chosen.Id]=os.clock();self.Expected=chosen.Id;self.Started,self.Failure=false,nil
        adapter.HopStatus='Joining server · attempt '..index
        if browser and not self.BrowserPending then
            local _,_,pending=self:BrowserCall(generation,browser,'teleport',chosen.Id)
            if self.Started then return true end
            if pending then adapter.HopStatus='Join service still responding; no overlapping join sent';return false end
            self:Wait(generation,.3,function()return self.Started or self.Failure end)
        end
        if self.Started then return true end
        if not self:BeforeJoin(generation)then return false end
        self.Failure=nil
        local ok,why=pcall(adapter.S.TeleportService.TeleportToPlaceInstance,adapter.S.TeleportService,game.PlaceId,chosen.Id,adapter.Player)
        if not ok then self.Failure=tostring(why)end
        self:Wait(generation,10,function()return self.Started or self.Failure end)
        if self.Started then return true end
        adapter.HopStatus=self.Failure or'Join timed out; trying another server'
        if not self:Wait(generation,.75)then return false end
    end
    return false
end

function Hop:Begin()
    if self.Active then return true end
    self.Generation+=1;local generation=self.Generation
    self.Active=true;self.Adapter.HopStatus='Preparing server hop · ascending'
    task.spawn(function()
        while self:Valid(generation)do
            if self.BrowserPending then
                self.Adapter.HopStatus='Waiting for outstanding native browser response'
                if not self:Wait(generation,.5)then break end
                continue
            end
            local ok,sent=pcall(self.Round,self,generation)
            self:RestoreBrowser()
            if not self:Valid(generation)then break end
            if ok and sent then
                self:Wait(generation,15,function()return self.Failure end)
            elseif not ok then self.Adapter.HopStatus='Server hop error: '..tostring(sent)end
            if not self:Valid(generation)then break end
            self.Adapter.HopStatus='Retrying server hop in 3s · ascending'
            if not self:Wait(generation,3)then break end
        end
        if self.Generation==generation then self.Active=false end
    end)
    return true
end

function Hop:Destroy()
    self:Cancel()
    for _,c in self.Connections do c:Disconnect()end
    table.clear(self.Connections)
end
return Hop

end)()

local Adapter=(function()
local Adapter = {}
Adapter.__index = Adapter
local function normalized(name) return name:lower():gsub('[^%w]', '') end
local function flag(owner, name)
    if not owner then return nil end
    local a = owner:GetAttribute(name)
    if type(a) == 'boolean' then return a end
    local v = owner:FindFirstChild(name)
    if v and v:IsA('BoolValue') then return v.Value end
    return nil
end
local function value(parent, names)
    if not parent then return nil end
    for _, name in names do
        local object = parent:FindFirstChild(name)
        if object and object:IsA('ValueBase') then return tonumber(object.Value) end
    end
    return nil
end
local function frameAt(position, target)
    local delta = target - position
    if delta.Magnitude < 0.001 then return CFrame.new(position) end
    local up = math.abs(delta.Unit:Dot(Vector3.yAxis)) > 0.99 and Vector3.zAxis or Vector3.yAxis
    return CFrame.lookAt(position, target, up)
end

function Adapter.new(services, settings, Transport, Hop)
    local self=setmetatable({S = services, Settings = settings, Player = services.Players.LocalPlayer,
        Keys = {}, SavedParts = {}, Connections = {}, Capability = 'Initializing native modules',
        CombatFlag = nil, HopGeneration = 0, Alive = true, Transport = Transport.new(),Defeated={}}, Adapter)
    self.Hopper=Hop and Hop.new(self)or nil
    return self
end

function Adapter:TeamReady()
    local team=self.Player.Team
    return team~=nil and team.Name==self.Settings.Team
end
function Adapter:GravityTool()
    for _,tool in self:Tools()do if normalized(tool.Name):find('gravity',1,true)then return tool end end
end
function Adapter:OwnsGravity()
    if self:GravityTool()then return true end
    local data=self.Player:FindFirstChild('Data');local fruit=data and data:FindFirstChild('DevilFruit')
    return fruit and normalized(tostring(fruit.Value)):find('gravity',1,true)~=nil or false
end
function Adapter:RequestTeam()
    if self:TeamReady()then return true end
    if not self.Alive or self.TeamPending or os.clock()<(self.NextTeamAttempt or 0)then return false end
    local folder=self.S.ReplicatedStorage:FindFirstChild('Remotes');local remote=folder and folder:FindFirstChild('CommF_')
    if not remote then return false end
    self.NextTeamAttempt=os.clock()+2;self.TeamPending=true
    local team=self.Settings.Team
    task.spawn(function()
        if not self.Alive then self.TeamPending=false;return end
        local ok,why=pcall(remote.InvokeServer,remote,'SetTeam',team)
        self.TeamPending=false
        if self.Alive then self.TeamError=not ok and tostring(why)or nil end
    end)
    return false
end
function Adapter:CanPrepareStart()
    local _,root,hum=self:Character()
    if self.Player.Team and root and hum and hum.Health>0 and not self:OwnsGravity()then return false,'Gravity tool unavailable'end
    if not self:TeamReady()or not root or not hum or hum.Health<=0 then return true end
    if self:GravityTool()then return self:PrepareGravity()end
    if self:OwnsGravity()then return true end
    return false,'Gravity tool unavailable'
end

function Adapter:PrepareGravity()
    self.PrepareVersion=(self.PrepareVersion or 0)+1;local version=self.PrepareVersion
    local char,_,hum=self:Character();local gravity
    for _,item in self:Tools()do if normalized(item.Name):find('gravity',1,true)then gravity=item;break end end
    return prepareGravity(gravity,hum,char,function(tool,h)return self.Transport:Validate(tool,h)end,function()return self.Alive and self.PrepareVersion==version and self.Player.Character==char end)
end

function Adapter:Initialize(bridgeFactory)
    -- This may yield; main calls it once before connecting the action scheduler.
    local rs = self.S.ReplicatedStorage
    local global = rs:FindFirstChild('Global')
    if global then local ok, g = pcall(require, global); if ok and type(g) == 'table' then self.Global = g end end
    if not self.Alive then return end
    local mod = rs:FindFirstChild('Mouse')
    if mod then
        local ok, mouse = pcall(require, mod)
        if ok and self.Alive then self.Bridge, self.BridgeError = bridgeFactory(mouse) end
    end
    if not self.Alive then return end
    self.Capability = self.Bridge and 'Native Mouse aim' or 'Camera / tool aim'
    local remotes = rs:FindFirstChild('Remotes')
    local comm = remotes and remotes:FindFirstChild('CommE')
    if comm and comm:IsA('RemoteEvent') then
        table.insert(self.Connections, comm.OnClientEvent:Connect(function(kind, active)
            if kind == 'InCombat' and type(active) == 'boolean' then self.CombatFlag = active end
        end))
    end
    table.insert(self.Connections, self.Player.CharacterAdded:Connect(function()
        self.CombatFlag, self.GravitySession, self.InputError = nil, nil, nil
        self:RestoreMovement()
    end))
end

function Adapter:Character()
    local char = self.Player.Character
    return char, char and char:FindFirstChild('HumanoidRootPart'), char and char:FindFirstChildOfClass('Humanoid')
end

function Adapter:Tools()
    local result = {}
    local char, backpack = self.Player.Character, self.Player:FindFirstChildOfClass('Backpack')
    if char then for _, t in char:GetChildren() do if t:IsA('Tool') then table.insert(result, t) end end end
    if backpack then for _, t in backpack:GetChildren() do if t:IsA('Tool') then table.insert(result, t) end end end
    return result
end

function Adapter:Cooldown(tool, key)
    if not tool or not tool.Parent then return 'Unknown' end
    local pg = self.Player:FindFirstChildOfClass('PlayerGui')
    local main = pg and pg:FindFirstChild('Main')
    local skills = main and main:FindFirstChild('Skills')
    if not skills then return 'Unknown' end
    local panel = skills:FindFirstChild(tool.Name)
    if not panel then
        local expected = normalized(tool.Name)
        for _, item in skills:GetChildren() do
            local name = normalized(item.Name)
            if name == expected or name == expected .. expected then panel = item; break end
        end
    end
    local entry = panel and panel:FindFirstChild(key)
    local bar = entry and entry:FindFirstChild('Cooldown')
    if not bar or not bar:IsA('GuiObject') then return 'Unknown' end
    local title = entry:FindFirstChild('Title')
    if title and title:IsA('TextLabel') and title.TextColor3 ~= Color3.new(1,1,1) then return 'Unavailable' end
    return bar.Visible and (math.abs(bar.Size.X.Scale) > 0.002 or math.abs(bar.Size.X.Offset) > 1) and 'Cooling' or 'Ready'
end

-- Read live protection and zones; no remembered flag survives leaving a zone.
function Adapter:Protection(player)
    local char=player and player.Character
    if not player then return nil end
    if char and char:FindFirstChildOfClass('ForceField')then return 'SpawnProtection'end
    for _,name in {'SafeZone','InSafeZone','SafeZoneShield','PvpDisabled','SpawnIn'}do
        if flag(player,name)==true or flag(char,name)==true then
            return name=='PvpDisabled'and'PvPDisabled'or(name=='SpawnIn'and'SpawnProtection'or'SafeZone')
        end
    end
    local temporary=char and char:FindFirstChild('TempSafeZone')
    if temporary and(not temporary:IsA('BoolValue')or temporary.Value==true)then return 'SafeZone'end
    local root=char and char:FindFirstChild('HumanoidRootPart')
    if not root then return nil end
    local origin=workspace:FindFirstChild('_WorldOrigin');local folder=origin and origin:FindFirstChild('SafeZones')
    if folder~=self.SafeZoneFolder or os.clock()>=(self.SafeZoneRefreshAt or 0)then
        self.SafeZoneFolder=folder;self.SafeZoneRefreshAt=os.clock()+.5
        self.SafeZones=folder and folder:GetChildren()or{}
    end
    for _,zone in ipairs(self.SafeZones or{})do
        if zone.Parent==folder and zone:IsA('BasePart')then
            local mesh=zone:FindFirstChildOfClass('SpecialMesh')
            local radius=(mesh and mesh.Scale.X or zone.Size.X)*.5
            if(root.Position-zone.Position).Magnitude<=radius then return 'SafeZone'end
        end
    end
end
-- RJR's current-engagement exception: nearby damage/target combat must confirm it.
-- Changing either character or ending local combat invalidates the exception.
function Adapter:Engaged(player)
    if not player or player~=self.WatchedPlayer then return false end
    local char=player.Character;local own,root,hum=self:Character()
    local enemy=char and char:FindFirstChildOfClass('Humanoid');local targetRoot=char and char:FindFirstChild('HumanoidRootPart')
    local fight=self.Engagement
    if not fight or fight.Player~=player or fight.Character~=char or fight.Own~=own then
        fight={Player=player,Character=char,Own=own};self.Engagement=fight
    end
    if not hum or not enemy or hum.Health<=0 or enemy.Health<=0 or not self:InCombat()then fight.Engaged=false
    elseif root and targetRoot and(root.Position-targetRoot.Position).Magnitude<=150 then
        if char:GetAttribute('InCombat')==true or(fight.Health and enemy.Health<fight.Health)or(fight.OwnHealth and hum.Health<fight.OwnHealth)then fight.Engaged=true end
    end
    fight.Health=enemy and enemy.Health;fight.OwnHealth=hum and hum.Health
    return fight.Engaged==true
end
function Adapter:Target(player)
    if not player or player == self.Player or not player.Parent then return nil,'Unavailable'end
    if self.Defeated[player.UserId]then return nil,'Defeated'end
    local session=player:FindFirstChild('PvpSessionComponent',true)
        or(player.Character and player.Character:FindFirstChild('PvpSessionComponent',true))
    local arena=session and session:FindFirstChild('pvpArenaPointer')
    if arena and arena.Value~=nil then return nil,'Arena'end
    local protection=self:Protection(player)
    if protection and not(protection=='SafeZone'and self:Engaged(player))then return nil,protection end
    local c = self.Settings
    local char = player.Character
    local root = char and char:FindFirstChild('HumanoidRootPart')
    local hum = char and char:FindFirstChildOfClass('Humanoid')
    local _, own = self:Character()
    if not char or not char.Parent or not root or not hum or hum.Health<=0 or not own then return nil,'Unavailable'end
    if c.TeamCheck then
        -- Pirates can fight pirates; two Marines cannot fight one another.
        if player.Team and self.Player.Team and player.Team.Name == 'Marines' and self.Player.Team.Name == 'Marines' then return nil,'Ally' end
        local main = self.Player:FindFirstChildOfClass('PlayerGui')
        main = main and main:FindFirstChild('Main')
        local allies = main and main:FindFirstChild('Allies')
        if allies and allies:FindFirstChild(player.Name, true) then return nil,'Ally' end
    end
    local bounty = value(player:FindFirstChild('leaderstats'), {'Bounty/Honor', 'Bounty', 'Honor'})
    local level = value(player:FindFirstChild('Data'), {'Level'}) or value(player:FindFirstChild('leaderstats'), {'Level', 'Lvl'})
    if c.MinBounty > 0 and (not bounty or bounty < c.MinBounty) then return nil,'BountyFilter' end
    if c.MinLevel > 0 and (not level or level < c.MinLevel) then return nil,'LevelFilter' end
    local delta = root.Position - own.Position
    if Vector3.new(delta.X, 0, delta.Z).Magnitude > c.MaxHorizontal then return nil,'DistanceFilter' end
    return {Id = player.UserId, Token = char, Player = player, Root = root, Position = root.Position,
        Name = player.DisplayName, Username = player.Name, Distance = delta.Magnitude,
        Health = hum.Health, MaxHealth = hum.MaxHealth, Bounty = bounty, Level = level}
end

function Adapter:Choose(skipped, preferred)
    local chosen;local scan={Others=0,Eligible=0,Skipped=0,Defeated=0}
    for _, player in self.S.Players:GetPlayers() do
        if player==self.Player then continue end
        scan.Others+=1
        if self.Defeated[player.UserId]then scan.Defeated+=1
        elseif skipped[player.UserId]then scan.Skipped+=1 end
        if not skipped[player.UserId] then
            local target,reason = self:Target(player)
            if target then scan.Eligible+=1 elseif reason~='Defeated'then scan[reason or'Unavailable']=(scan[reason or'Unavailable']or 0)+1 end
            if target and(not chosen or target.Id==preferred or(chosen.Id~=preferred and(target.Distance<chosen.Distance or(target.Distance==chosen.Distance and target.Id<chosen.Id))))then chosen=target end
        end
    end
    self.LastScan=scan
    return chosen
end

function Adapter:ScanSummary()
    local scan=self.LastScan or{};local parts={}
    for _,entry in ipairs({{'Arena','friendly PvP arena'},{'SafeZone','safe zone'},{'PvPDisabled','PvP disabled'},{'SpawnProtection','spawn protection'},{'Ally','allies'},{'BountyFilter','below bounty filter'},{'LevelFilter','below level filter'},{'DistanceFilter','out of range'},{'Defeated','defeated'},{'Skipped','temporarily skipped'},{'Unavailable','character unavailable'}})do
        if(scan[entry[1]]or 0)>0 then parts[#parts+1]=scan[entry[1]]..' '..entry[2]end
    end
    return #parts>0 and table.concat(parts,' · ')or'No eligible player found'
end
function Adapter:WatchTarget(id)
    local player=id and self.S.Players:GetPlayerByUserId(id)
    if player~=self.WatchedPlayer then self.WatchedPlayer=player;self.Engagement=nil end
    local char=player and player.Character
    local hum=char and char:FindFirstChildOfClass('Humanoid')
    if hum~=self.WatchedHumanoid then
        if self.DeathConnection then self.DeathConnection:Disconnect();self.DeathConnection=nil end
        self.WatchedHumanoid=hum
        if hum then self.DeathConnection=hum.Died:Connect(function()
            if self.Alive then self.Defeated[id]=true end
        end)end
    end
    if hum and hum.Health<=0 then self.Defeated[id]=true end
end

function Adapter:Read(targetId)
    self:WatchTarget(targetId)
    local char, root, hum = self:Character()
    if char ~= self.LastCharacter then
        self:RestoreMovement(); self.Transport:DiscardCharacter(char); self.InputError = nil; self.LastCharacter = char
    end
    local gravity, equipped
    for _, tool in self:Tools() do
        if tool.Parent == char then equipped = tool end
        if normalized(tool.Name):find('gravity', 1, true) then gravity = tool end
    end
    local busy = flag(char, 'Busy')
    if busy == nil and self.Global then
        local b = self.Global.busy
        if type(b) == 'boolean' then busy = b elseif type(b) == 'number' then busy = b > 0 end
    end
    local inFlight = gravity and gravity:FindFirstChild('InFlight')
    local flight = inFlight and inFlight:IsA('BoolValue') and (inFlight.Value and 'Active' or 'Inactive') or 'Unknown'
    local reason = flight == 'Unknown' and 'Gravity InFlight BoolValue unavailable' or 'Native tool.InFlight'
    local stun = char and char:FindFirstChild('Stun')
    local target,why
    local localProtection=self:Protection(self.Player)
    if targetId then target,why=self:Target(self.S.Players:GetPlayerByUserId(targetId))end
    if target then
        local engaged=self:Engaged(target.Player)
        if localProtection=='SafeZone'and engaged then localProtection=nil end
    end
    return {OwnToken = char, OwnPosition=root and root.Position, Alive = hum ~= nil and hum.Health > 0 and root ~= nil,
        HealthFraction = hum and hum.Health / math.max(1, hum.MaxHealth) or 0,
        Gravity = gravity, Equipped = equipped, FCooldown = self:Cooldown(gravity, 'F'),
        Busy = busy == true, Stunned = stun ~= nil and (tonumber(stun.Value) or 0) > 0,
        Flight = flight, FlightReason = reason, InputError = self.InputError,
        LocalProtected = localProtection~=nil, LocalProtectionReason = localProtection,
        Target = target,TargetFailure=why}
end

function Adapter:Equip(tool)
    local char, _, hum = self:Character()
    assert(tool and tool.Parent and hum and hum.Health > 0, 'Character or tool unavailable')
    if tool.Parent ~= char then hum:EquipTool(tool) end
end

function Adapter:Press(key)
    local code = assert(Enum.KeyCode[key], 'Invalid skill key')
    local input = {Backend = 'Keyboard'}
    self.Keys[key] = input
    local ok, why = pcall(self.S.VirtualInputManager.SendKeyEvent, self.S.VirtualInputManager, true, code, false, game)
    if ok then return end
    if key ~= 'F' or not self.Global or type(self.Global.casFunc) ~= 'function' then error(tostring(why)) end
    -- The original keyboard route is preferred. Native fallback owns a
    -- cancellable input token; its queued callback cannot start after release.
    local event = Instance.new('BindableEvent')
    input.Backend, input.Event, input.Callback = 'Native', event, self.Global.casFunc
    input.Object = {KeyCode = code, UserInputType = Enum.UserInputType.Keyboard,
        UserInputState = Enum.UserInputState.Begin, Changed = event.Event, Position = Vector3.zero}
    task.spawn(function()
        if not self.Alive or self.Keys[key] ~= input then return end
        input.Entered = true
        local success, reason = pcall(input.Callback, 'DevilFruit', Enum.UserInputState.Begin, input.Object, code)
        if not success and self.Keys[key] == input then self.InputError = tostring(reason) end
    end)
end

function Adapter:Release(key)
    local input = self.Keys[key]
    if not input then return end
    if input.Backend == 'Native' then
        input.Object.UserInputState = Enum.UserInputState.End
        input.Event:Fire('UserInputState')
        if input.Entered then
            local ok, why = pcall(input.Callback, 'DevilFruit', Enum.UserInputState.End, input.Object, Enum.KeyCode[key])
            if not ok then error(tostring(why)) end
        end
        self.Keys[key] = nil
        input.Event:Destroy()
    else
        self.S.VirtualInputManager:SendKeyEvent(false, Enum.KeyCode[key], false, game)
        self.Keys[key] = nil
    end
end

function Adapter:PrepareMovement(noclip)
    local char, _, hum = self:Character()
    if hum and not self.SavedHumanoid then
        self.SavedHumanoid, self.SwimmingEnabled = hum, hum:GetStateEnabled(Enum.HumanoidStateType.Swimming)
        hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
    end
    if noclip and char then
        for _, part in char:GetDescendants() do
            if part:IsA('BasePart') then
                if self.SavedParts[part] == nil then self.SavedParts[part] = part.CanCollide end
                if part.CanCollide then part.CanCollide = false end
            end
        end
    end
end

function Adapter:RestoreMovement()
    self.RetreatGoal=nil
    if self.NativeCleanup then self.NativeCleanup()end
    self:EndIdle()
    if self.SavedHumanoid then
        pcall(self.SavedHumanoid.SetStateEnabled, self.SavedHumanoid, Enum.HumanoidStateType.Swimming, self.SwimmingEnabled)
        self.SavedHumanoid = nil
    end
    for part, original in pairs(self.SavedParts) do
        if part.Parent then pcall(function() part.CanCollide = original end) end
    end
    table.clear(self.SavedParts)
end

function Adapter:EndIdle()
    if self.IdleTween then self.IdleTween:Cancel();self.IdleTween=nil end
    if self.AirHold then self.AirHold:Destroy();self.AirHold=nil end
    self.IdleRoot,self.IdleMode,self.IdleGoal=nil,nil,nil
end

function Adapter:IdleRise(mode)
    local _,root,hum=self:Character()
    if not root or not hum or hum.Health<=0 then self:EndIdle();return end
    if self.IdleRoot~=root or self.IdleMode~=mode then
        if self.NativeCleanup then self.NativeCleanup()end
        self:EndIdle();self.IdleRoot,self.IdleMode=root,mode
        self.IdleGoal=CFrame.new(root.Position.X,math.max(self.Settings.IdleMinHeight,root.Position.Y+self.Settings.IdleRiseDistance),root.Position.Z)
        self.AirHold=Instance.new('BodyVelocity');self.AirHold.Name='DarlingGravityAirHold'
        self.AirHold.MaxForce=Vector3.new(100000000,100000000,100000000);self.AirHold.Velocity=Vector3.zero;self.AirHold.Parent=root
    end
    self:PrepareMovement(true)
    root.AssemblyLinearVelocity,root.AssemblyAngularVelocity=Vector3.zero,Vector3.zero
    if mode=='Hop'then
        if not self.IdleTween or os.clock()>=(self.IdleEnds or 0)then
            if self.IdleTween then self.IdleTween:Cancel()end
            local goal=root.CFrame+Vector3.new(0,self.Settings.HopAscentSpeed*.5,0)
            self.IdleTween=self.S.TweenService:Create(root,TweenInfo.new(.5,Enum.EasingStyle.Linear),{CFrame=goal})
            self.IdleEnds=os.clock()+.5;self.IdleTween:Play()
        end
    elseif not self.IdleTween then
        local time=math.max(.1,(self.IdleGoal.Position-root.Position).Magnitude/self.Settings.TweenSpeed)
        self.IdleTween=self.S.TweenService:Create(root,TweenInfo.new(time,Enum.EasingStyle.Linear),{CFrame=self.IdleGoal})
        self.IdleTween:Play()
    end
end

function Adapter:EndFlight() self.Transport:Finish() end
function Adapter:GravityPending() return self.Transport:Pending() end
function Adapter:BeginGravity(target)
    local _, root, hum = self:Character()
    assert(root and hum, 'Character unavailable before Gravity cast')
    local tool
    for _, item in self:Tools() do if normalized(item.Name):find('gravity', 1, true) then tool = item; break end end
    local destination = Vector3.new(target.X, math.max(self.Settings.WaterMinY, target.Y + self.Settings.TargetOffset), target.Z)
    local goal = root.CFrame.Rotation + destination
    self.Transport:Begin(tool, hum, root, goal, target)
    return destination
end
function Adapter:StopGravity()
    local _, root, hum = self:Character()
    if not self.Transport.Session then
        local tool
        for _, item in self:Tools() do if normalized(item.Name):find('gravity', 1, true) then tool = item; break end end
        self.Transport:Adopt(tool, hum, root)
    end
    return self.Transport:Stop()
end
function Adapter:CancelGravity()self.PrepareVersion=(self.PrepareVersion or 0)+1; self.Transport:Cancel() end

function Adapter:Near(destination, tolerance)
    local _, root = self:Character()
    return root ~= nil and (root.Position - destination).Magnitude <= tolerance
end

function Adapter:Move(position, look, dt)
    local _, root = self:Character()
    if not root then return end
    self:PrepareMovement(true)
    local delta = position - root.Position
    local alpha = math.min(1, self.Settings.TweenSpeed * dt / math.max(0.001, delta.Magnitude))
    root.CFrame = frameAt(root.Position:Lerp(position, alpha), look)
    root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
end

function Adapter:Chase(target, dt)
    if self.NativeChase then self:EndIdle();self:PrepareMovement(true);self.NativeChase(target,dt);return end
    self:Move(Vector3.new(target.X, math.max(self.Settings.WaterMinY, target.Y + self.Settings.TargetOffset), target.Z), target, dt)
end

function Adapter:Retreat(dt)
    local _, root = self:Character()
    if not root then return end
    self.RetreatGoal = self.RetreatGoal or root.Position + Vector3.new(0, self.Settings.RetreatHeight, 0)
    self:Move(self.RetreatGoal, self.RetreatGoal + Vector3.zAxis, dt)
end

function Adapter:CombatTools(categories)
    local result, rank = {}, {Sword = 1, Gun = 2, Melee = 3, Fruit = 4}
    for _, tool in self:Tools() do
        local tip = tool.ToolTip:lower()
        local kind = tip:find('sword') and 'Sword' or tip:find('gun') and 'Gun'
            or tip:find('melee') and 'Melee' or tip:find('fruit') and 'Fruit'
        if not kind and normalized(tool.Name):find('gravity', 1, true) then kind = 'Fruit' end
        if kind and categories[kind] then table.insert(result, {Tool = tool, Kind = kind}) end
    end
    table.sort(result, function(a, b) return rank[a.Kind] == rank[b.Kind] and a.Tool.Name < b.Tool.Name or rank[a.Kind] < rank[b.Kind] end)
    return result
end

function Adapter:CanM1(tool)
    if not tool or tool.Enabled == false then return false end
    if normalized(tool.Name):find('gravity', 1, true) then return false end
    return true
end
function Adapter:Click(tool) tool:Activate() end

function Adapter:Aim(target, kind)
    if self.Settings.Aimbot==false then self:ClearAim();return end
    if not target or not target.Root.Parent then self:ClearAim(); return end
    local root, velocity = target.Root, target.Root.AssemblyLinearVelocity
    local position = target.Position + (kind ~= 'Sword' and velocity * self.Settings.Prediction or Vector3.zero)
    if self.Bridge then self.Bridge:Set(root, CFrame.new(position)) end
    local char, own = self:Character()
    if char then
        local tool = char:FindFirstChildOfClass('Tool')
        for _, name in {'MousePos', 'MousePosition'} do
            local v = tool and tool:FindFirstChild(name)
            if v and v:IsA('Vector3Value') then v.Value = position end
        end
    end
    if own then own.CFrame = frameAt(own.Position, position) end
    local camera = workspace.CurrentCamera
    if self.Settings.CameraAim and camera and (camera.CFrame.Position - position).Magnitude > 0.01 then
        camera.CFrame = frameAt(camera.CFrame.Position, position)
    end
end

function Adapter:ClearAim()
    if self.Bridge then self.Bridge:Set(nil, nil) end
end

function Adapter:InCombat()
    local native = flag(self.Player.Character, 'InCombat')
    if native ~= nil then return native end
    if self.CombatFlag ~= nil then return self.CombatFlag end
    local gui = self.Player:FindFirstChildOfClass('PlayerGui')
    local main = gui and gui:FindFirstChild('Main')
    local bottom = main and main:FindFirstChild('BottomList')
    local notice = bottom and bottom:FindFirstChild('InCombat')
    return notice and notice:IsA('GuiObject') and notice.Visible or false
end

function Adapter:Hop()if not self.Hopper then return false,'Kit lifecycle owns hopping'end;return self.Hopper:Begin()end
function Adapter:HopActive()return self.Hopper and self.Hopper.Active or false end
function Adapter:CancelHop()
    self.HopGeneration+=1;if self.Hopper then self.Hopper:Cancel()end
    if self.ClearResumeIntent then self.ClearResumeIntent()end
end
function Adapter:Bounty()
    return value(self.Player:FindFirstChild('leaderstats'), {'Bounty/Honor', 'Bounty', 'Honor'})
end

function Adapter:Support(now, running)
    if not running or self.Transport.Session or now<(self.NextSupport or 0)then return end
    self.NextSupport=now+3
    local char,_,hum=self:Character();if not hum or hum.Health<=0 then return end
    local remotes=self.S.ReplicatedStorage:FindFirstChild('Remotes')
    local comm=remotes and remotes:FindFirstChild('CommF_')
    if not comm or not comm:IsA('RemoteFunction')then return end
    self.SupportPending=self.SupportPending or{}
    -- PvP must not wait behind a delayed Buso response.
    for _,name in {'EnablePvp','Buso'}do
        local wanted=name=='EnablePvp'and self.Settings.AutoPvP or(name=='Buso'and self.Settings.AutoBuso and not char:FindFirstChild('HasBuso'))
        local pending=self.SupportPending[name]
        if wanted and(not pending or pending.Character~=char)then
            local token={Character=char};self.SupportPending[name]=token
            task.spawn(function()
                if self.Alive and self.Player.Character==char and not self.Transport.Session and self.IsRunning and self.IsRunning()then
                    pcall(comm.InvokeServer,comm,name)
                end
                if self.SupportPending[name]==token then self.SupportPending[name]=nil end
            end)
        end
    end
end

function Adapter:Destroy()
    self.Alive = false; self:CancelHop(); self.Transport:Destroy();if self.Hopper then self.Hopper:Destroy()end
    if self.DeathConnection then self.DeathConnection:Disconnect();self.DeathConnection=nil end
    for _, connection in self.Connections do connection:Disconnect() end
    for key in pairs(self.Keys) do pcall(self.Release, self, key) end
    self:RestoreMovement(); self:ClearAim()
    if self.Bridge then self.Bridge:Destroy(); self.Bridge = nil end
end

return Adapter

end)()

local createUI=(function()
-- Compact independent dashboard. Updates are diffed; controls are built once.
return function(services, engine, adapter, settings, changed)
    local input, tween = services.UserInputService, services.TweenService
    local gui = Instance.new('ScreenGui')
    gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = 'DarlingGravityBounty', false, true
    gui.DisplayOrder = 1000
    local parent = services.Players.LocalPlayer:FindFirstChildOfClass('PlayerGui')
    local ok = pcall(function() gui.Parent = type(gethui) == 'function' and gethui() or services.CoreGui end)
    if not ok or not gui.Parent then gui.Parent = parent end
    local connections, tweens = {}, {}
    local ui = {Gui = gui, Minimized = false, SettingsOpen = false}
    local color = {Bg=Color3.fromRGB(18,23,30),Card=Color3.fromRGB(28,35,44),Line=Color3.fromRGB(51,61,73),
        Text=Color3.fromRGB(241,243,246),Muted=Color3.fromRGB(151,164,181),Green=Color3.fromRGB(173,218,191)}
    local function connect(signal, callback)
        local c=signal:Connect(callback);table.insert(connections,c);return c
    end
    local function make(class, properties, owner)
        local object=Instance.new(class)
        if object:IsA('GuiObject') then object.BorderSizePixel=0;object.AutoLocalize=false end
        for k,v in pairs(properties) do object[k]=v end
        object.Parent=owner;return object
    end
    local function round(object,radius)make('UICorner',{CornerRadius=UDim.new(0,radius or 14)},object)end
    local function border(object)make('UIStroke',{Color=color.Line,Transparency=.4,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},object)end
    local function text(owner,name,value,size,shade)
        return make('TextLabel',{Name=name,BackgroundTransparency=1,Text=value,TextColor3=shade or color.Text,
            Font=Enum.Font.GothamMedium,TextSize=size,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},owner)
    end
    local function place(object,x,y,w,h)object.Position=UDim2.fromOffset(x,y);object.Size=UDim2.fromOffset(w,h)end
    local function animate(object,props,time)
        if ui.Destroyed then return end
        local t=tween:Create(object,TweenInfo.new(time or .18,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props)
        local finished
        finished=t.Completed:Connect(function()tweens[t]=nil;finished:Disconnect()end)
        tweens[t]=finished;t:Play()
    end
    local function button(owner,name,callback,light)
        local b=make('TextButton',{Name=name,Text=name,TextSize=13,Font=Enum.Font.GothamMedium,AutoButtonColor=true,
            BackgroundColor3=light and color.Text or color.Card,TextColor3=light and color.Bg or color.Text},owner)
        round(b,12)
        connect(b.Activated,function()local success,why=pcall(callback);if not success then engine:Fault(tostring(why))end end)
        return b
    end
    local main=make('CanvasGroup',{Name='Dashboard',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(520,348),BackgroundColor3=color.Bg,GroupTransparency=1},gui)
    round(main,20);border(main)
    local header=make('Frame',{Name='Header',BackgroundTransparency=1,Active=true},main)
    local title=text(header,'Title','Auto Bounty',16)
    local byline=text(header,'Byline','by Darling',11,color.Muted)
    local minimize=button(header,'−',function()ui:SetMinimized(true)end)
    local config=button(header,'Settings',function()ui.SettingsOpen=not ui.SettingsOpen;ui:Layout()end)
    local close=button(header,'×',function()if ui.OnUnload then ui.OnUnload()end end)
    local session=make('Frame',{Name='Session',BackgroundColor3=color.Card},main);round(session,14)
    local targetCard=make('Frame',{Name='Target',BackgroundColor3=color.Card},main);round(targetCard,14)
    local sessionTitle=text(session,'Caption','SESSION',10,color.Muted)
    local gained=text(session,'Earned','+0',29)
    local gainedLabel=text(session,'EarnedLabel','Bounty earned',11,color.Muted)
    local net=text(session,'Net','Net 0 · Lost 0',11,color.Muted)
    local runtime=text(session,'Time','00:00:00',12)
    local total=text(session,'Total','Total —',11,color.Muted)
    local targetTitle=text(targetCard,'Caption','TARGET',10,color.Muted)
    local avatar=make('ImageLabel',{Name='Avatar',BackgroundTransparency=1,Image=''},targetCard);round(avatar,20)
    local targetName=text(targetCard,'DisplayName','Searching',16)
    local username=text(targetCard,'Username','No target selected',10,color.Muted)
    local distance=text(targetCard,'Distance','Distance —',12)
    local health=text(targetCard,'Health','Health —',12)
    local bounty=text(targetCard,'Bounty','Bounty —',12)
    local counts=text(targetCard,'Counts','Transfers 0',11,color.Muted)
    local status=text(main,'Status','Ready · Start when you are ready',11,color.Muted)
    status.TextWrapped=true;status.TextTruncate=Enum.TextTruncate.None
    local log=text(main,'Log','',10,color.Muted)
    local start=button(main,'Start',function()
        adapter:CancelHop()
        if engine.Running or engine.StartPending then engine:Stop()else engine:Start()end
    end,true)
    local skip=button(main,'Skip target',function()engine:Skip()end)
    local hop=button(main,'Hop server',function()engine:RequestHop()end)
    local dock=button(gui,'Auto Bounty',function()ui:SetMinimized(false)end)
    dock.Visible=false;dock.AnchorPoint=Vector2.zero;place(dock,16,64,174,44);round(dock,22);border(dock)
    local options=make('ScrollingFrame',{Name='Settings',BackgroundColor3=color.Bg,ScrollBarThickness=3,
        ScrollingDirection=Enum.ScrollingDirection.Y,CanvasSize=UDim2.new(),Visible=false},main)
    local fields={};local rowY=4
    local function field(label,read,write,numeric,choices)
        local row=make('Frame',{Name=label,BackgroundColor3=color.Card},options);round(row,11)
        local caption=text(row,'Caption',label,12)
        local control
        if numeric then
            control=make('TextBox',{Text=tostring(read()),ClearTextOnFocus=false,TextSize=13,Font=Enum.Font.GothamMedium,
                BackgroundColor3=color.Bg,TextColor3=color.Text,PlaceholderText='Number',TextXAlignment=Enum.TextXAlignment.Center},row)
            connect(control.FocusLost,function()
                local number=tonumber(control.Text)
                if number then write(number);changed()end
                control.Text=tostring(read())
            end)
        elseif choices then
            control=button(row,read(),function()local index=table.find(choices,read())or 1;write(choices[index%#choices+1]);control.Text=read();changed()end)
        else
            control=button(row,read()and'On'or'Off',function()write(not read());control.Text=read()and'On'or'Off';changed()end)
        end
        round(control,9)
        fields[#fields+1]={Row=row,Caption=caption,Control=control,Y=rowY};rowY+=54
    end
    field('Join team',function()return settings.Team end,function(v)settings.Team=v end,false,{'Pirates','Marines'})
    field('Tween speed',function()return settings.TweenSpeed end,function(v)settings.TweenSpeed=math.clamp(v,50,1000)end,true)
    field('Minimum bounty',function()return settings.MinBounty end,function(v)settings.MinBounty=math.clamp(v,0,30000000)end,true)
    field('Minimum level',function()return settings.MinLevel end,function(v)settings.MinLevel=math.clamp(math.floor(v),0,10000)end,true)
    field('Camera aim',function()return settings.CameraAim end,function(v)settings.CameraAim=v end)
    field('Aimbot',function()return settings.Aimbot end,function(v)settings.Aimbot=v end)
    field('Auto Ken',function()return settings.AutoKen end,function(v)settings.AutoKen=v end)
    field('Auto Buso',function()return settings.AutoBuso end,function(v)settings.AutoBuso=v end)
    field('Auto V4',function()return settings.AutoV4 end,function(v)settings.AutoV4=v end)
    field('Auto enable PvP',function()return settings.AutoPvP end,function(v)settings.AutoPvP=v end)
    field('Auto hop when empty',function()return settings.AutoHop end,function(v)settings.AutoHop=v end)
    field('Resume after hop',function()return settings.ResumeAfterHop end,function(v)settings.ResumeAfterHop=v end)
    for _,kind in {'Sword','Gun','Melee','Fruit'}do
        field(kind..' attacks',function()return settings.Categories[kind]end,function(v)settings.Categories[kind]=v end)
    end
    local selectButton
    selectButton=button(options,'Target: automatic',function()
        local list=adapter.S.Players:GetPlayers();local ids={false}
        for _,p in list do if p~=adapter.Player then ids[#ids+1]=p.UserId end end
        local index=table.find(ids,engine.PreferredTarget or false)or 1
        engine:Skip('First target selection changed',true)
        engine.PreferredTarget=ids[index%#ids+1]or nil
        -- Explicitly choosing the same player should override its temporary skip.
        if engine.PreferredTarget then engine.Skipped[engine.PreferredTarget]=nil end
        local chosen=engine.PreferredTarget and adapter.S.Players:GetPlayerByUserId(engine.PreferredTarget)
        selectButton.Text=chosen and('Target: @'..chosen.Name)or'Target: automatic'
    end)
    local dragging
    connect(header.InputBegan,function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            dragging={Input=i,From=i.Position,Position=main.Position}
        end
    end)
    connect(input.InputChanged,function(i)
        if not dragging then return end
        if i.UserInputType==Enum.UserInputType.MouseMovement or i==dragging.Input then
            local delta=i.Position-dragging.From
            main.Position=UDim2.new(dragging.Position.X.Scale,dragging.Position.X.Offset+delta.X,dragging.Position.Y.Scale,dragging.Position.Y.Offset+delta.Y)
        end
    end)
    connect(input.InputEnded,function(i)if dragging and(i==dragging.Input or i.UserInputType==Enum.UserInputType.MouseButton1)then dragging=nil end end)
    function ui:Layout()
        local viewport=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
        local width=math.max(280,math.min(520,viewport.X-28))
        local height=math.min(348,viewport.Y-24)
        main.Size=UDim2.fromOffset(width,height)
        place(header,0,0,width,64);place(title,18,13,width-220,22);place(byline,18,37,140,15)
        place(config,width-176,15,86,36);place(minimize,width-82,15,30,36);place(close,width-46,15,30,36)
        local cardW=(width-42)/2;local cardH=math.max(120,height-174)
        place(session,14,70,cardW,cardH);place(targetCard,28+cardW,70,cardW,cardH)
        place(sessionTitle,14,12,cardW-28,16);place(gained,14,36,cardW-28,38);place(gainedLabel,14,76,cardW-28,18)
        place(net,14,100,cardW-28,18);place(runtime,14,cardH-42,cardW-28,18);place(total,14,cardH-22,cardW-28,16)
        place(targetTitle,14,12,cardW-28,16);place(avatar,14,38,32,32)
        place(targetName,54,36,cardW-66,22);place(username,54,59,cardW-66,14)
        place(distance,14,83,cardW-28,18);place(health,14,106,cardW-28,18)
        place(bounty,14,129,cardW-28,18);place(counts,14,cardH-22,cardW-28,16)
        local compact=cardH<158
        gainedLabel.Visible=not compact;net.Visible=not compact
        counts.Visible=not compact;bounty.Visible=not compact
        if compact then place(distance,14,78,cardW-28,18);place(health,14,98,cardW-28,18)end
        local footer=height-52;local bw=(width-44)/3
        place(start,14,footer,bw,40);place(skip,22+bw,footer,bw,40);place(hop,30+2*bw,footer,bw,40)
        place(status,16,70+cardH+8,width-32,32);place(log,16,70+cardH+40,width-32,18)
        place(options,14,66,width-28,height-126);options.Visible=self.SettingsOpen
        session.Visible=not self.SettingsOpen;targetCard.Visible=not self.SettingsOpen
        status.Visible=not self.SettingsOpen;log.Visible=not self.SettingsOpen
        for _,f in fields do
            place(f.Row,0,f.Y,width-32,48);place(f.Caption,12,0,width-154,48);place(f.Control,width-128,7,82,34)
        end
        place(selectButton,0,rowY,width-32,44);options.CanvasSize=UDim2.fromOffset(0,rowY+52)
    end
    function ui:SetMinimized(value)
        self.Minimized=value;dock.Visible=value
        if value then
            animate(main,{GroupTransparency=1},.14)
            task.delay(.15,function()if not ui.Destroyed and ui.Minimized then main.Visible=false end end)
        else
            main.Position=UDim2.fromScale(.5,.5);main.Visible=true;main.GroupTransparency=1
            animate(main,{GroupTransparency=0},.22)
        end
    end
    local function set(label,value)if label.Text~=value then label.Text=value end end
    local function number(v)
        if v==nil then return '—'end
        if math.abs(v)>=1000000 then return string.format('%.2fM',v/1000000)end
        if math.abs(v)>=1000 then return string.format('%.1fK',v/1000)end
        return tostring(math.floor(v))
    end
    local lastAvatar
    function ui:Refresh(stats)
        if self.Destroyed then return end
        local s=engine.Snapshot;local t=s and s.Target
        set(gained,'+'..number(stats.Earned));set(net,'Net '..number(stats.Earned-stats.Lost)..' · Lost '..number(stats.Lost))
        local seconds=math.floor(stats.Seconds)
        set(runtime,string.format('%02d:%02d:%02d',seconds//3600,seconds//60%60,seconds%60))
        set(total,'Total '..number(stats.Total));set(start,(engine.Running or engine.StartPending)and'Pause'or'Start')
        set(targetName,t and t.Name or'Searching');set(username,t and('@'..t.Username)or'No target selected')
        set(distance,'Distance '..(t and number(t.Distance)..' studs'or'—'))
        set(health,'Health '..(t and math.floor(t.Health/math.max(t.MaxHealth,1)*100)..'%'or'—'))
        set(bounty,'Bounty '..number(t and t.Bounty));set(counts,'Transfers '..engine.Transfers..' · Requests '..engine.Requests)
        set(status,engine.Phase..' · '..engine.Status)
        set(log,adapter.HopStatus or(stats.SaveStatus and stats.SaveStatus~=''and stats.SaveStatus)or adapter.Capability)
        set(dock,'Bounty '..number(stats.Earned-stats.Lost)..' · '..(engine.Running and'Running'or'Paused'))
        local id=t and t.Id
        if id~=lastAvatar then
            lastAvatar=id
            avatar.Image=id and('rbxthumb://type=AvatarHeadShot&id='..id..'&w=150&h=150')or''
        end
    end
    local viewportConnection
    local function watchCamera()
        if viewportConnection then viewportConnection:Disconnect()end
        local camera=workspace.CurrentCamera
        viewportConnection=camera and camera:GetPropertyChangedSignal('ViewportSize'):Connect(function()ui:Layout()end)
        ui:Layout()
    end
    watchCamera()
    connect(workspace:GetPropertyChangedSignal('CurrentCamera'),watchCamera)
    function ui:Destroy()
        if self.Destroyed then return end;self.Destroyed=true
        if viewportConnection then viewportConnection:Disconnect()end
        for t,c in pairs(tweens)do c:Disconnect();t:Cancel()end
        for _,c in connections do c:Disconnect()end
        gui:Destroy()
    end
    ui:Layout();animate(main,{GroupTransparency=0},.28)
    return ui
end

end)()

local createGravityTracker=(function()
-- Gravity-only version of Darling's follow/release pulse tracker.
-- One owned physics connection; no tween, orbit, timer tasks or nearest-target rescan.
return function(adapter,engine,services)
    local c=adapter.Settings
    local tracker={Steps=0,Following=false,Interval=.3}
    local link,token,started
    local function stop()
        if link then link:Disconnect();link=nil end
        token,started=nil,nil;tracker.Following=false
    end
    local function step()
        local _,root,hum=adapter:Character()
        local target=engine.Snapshot and engine.Snapshot.Target
        local targetHum=target and target.Token and target.Token:FindFirstChildOfClass('Humanoid')
        local gravity=adapter:GravityTool();local flight=gravity and gravity:FindFirstChild('InFlight')
        if not engine.Running or engine.Transfer or engine.Retreating or engine.Hopping or engine.V4Reserved
            or not root or not hum or hum.Health<=0 or not target or target.Token~=token
            or not targetHum or targetHum.Health<=0 or not target.Root.Parent
            or(flight and flight.Value)then stop();return end
        tracker.Following=math.floor((os.clock()-started+1e-6)/tracker.Interval)%2==0
        if not tracker.Following then return end
        local goal=target.Root.CFrame*CFrame.new(0,0,3.5)
        local floor=c.WaterMinY
        local map=services.Workspace:FindFirstChild('Map');local water=map and map:FindFirstChild('WaterBase-Plane')
        if water and water:IsA('BasePart')then floor=math.max(floor,water.Position.Y+water.Size.Y*.5+12)end
        root.CFrame=goal.Rotation+Vector3.new(goal.Position.X,math.max(floor,goal.Position.Y),goal.Position.Z)
        root.AssemblyLinearVelocity=target.Root.AssemblyLinearVelocity or Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero;tracker.Steps+=1
    end
    function tracker.Chase()
        local target=engine.Snapshot and engine.Snapshot.Target
        if not target then stop();return end
        if token~=target.Token then stop();token=target.Token end
        if not link then
            started=os.clock();tracker.Following=true
            link=services.RunService.Stepped:Connect(function()
                local ok,why=pcall(step)
                if not ok then stop();engine:Fault('Gravity pulse tracker: '..tostring(why))end
            end)
        end
    end
    tracker.Stop=stop;tracker.Destroy=stop
    return tracker
end

end)()

local createKitLifecycle=(function()
-- The actual Kitsune hunt/scan/hop/tween core drives this mode; only its combat is replaced.
return function(app,services)
    local engine,adapter,c=app.Engine,app.Adapter,app.Settings
    local original={Start=engine.Start,Stop=engine.Stop,Skip=engine.Skip,Hop=engine.RequestHop}
    local scope=createKitScope.new()
    local kit,pendingHop,suspended
    local startVersion=0
    local driver={Scope=scope,Globals={}}
    local v4Hold
    local function releaseV4Hold()if v4Hold then v4Hold:Destroy();v4Hold=nil end;engine.V4Reserved=nil end
    scope.Hooks[#scope.Hooks+1]=releaseV4Hold
    driver.Validate=function(who,maxDistance)
        local t=adapter:Target(who)
        if not t then return false end
        local _,root=adapter:Character();if not root then return false end
        local delta=t.Position-root.Position;local horizontal=Vector3.new(delta.X,0,delta.Z).Magnitude
        return horizontal<=math.min(c.MaxHorizontal,maxDistance or c.MaxHorizontal),horizontal,t.Token,t.Root
    end
    driver.EnsureTeam=function()if engine.Running or engine.StartPending then adapter:RequestTeam()end end
    driver.BlockSkills=function()
        if engine.Transfer then return true end
        local gravity=adapter:GravityTool();local flight=gravity and gravity:FindFirstChild('InFlight')
        return flight~=nil and flight.Value==true
    end
    driver.PrepareV4=function()
        local _,root=adapter:Character();if v4Hold and v4Hold.Parent~=root then releaseV4Hold()end
        engine:ClearInputs();engine.Skill=nil;adapter:ClearAim();engine.NextAttack=os.clock()+.25
        local sample=adapter:Read(engine.TargetId)
        -- A transfer which has not sent F may yield to V4 without starting a flight.
        if engine.Transfer and not engine.Transfer.Started then
            if sample.Flight=='Inactive'then engine.Transfer=nil;adapter:RestoreMovement()end
        end
        if not engine.Transfer and sample.Flight=='Inactive'and not engine.V4Reserved then
            if adapter.NativeCleanup then adapter.NativeCleanup()end
            engine.V4Reserved=true
            local _,root=adapter:Character()
            if root then v4Hold=scope:New('BodyVelocity',root);v4Hold.Name='WinterGravityV4Hold';v4Hold.MaxForce=Vector3.new(1e8,1e8,1e8);v4Hold.Velocity=Vector3.zero end
        end
    end
    driver.BeforeV4=function()
        local sample=adapter:Read(engine.TargetId)
        if sample.Busy or sample.Stunned then return false end
        return true
    end
    driver.QueueResume=function()if engine.Running then adapter.QueueResume()end;return true end
    driver.DeferHop=function()
        if engine.Transfer then pendingHop=true;return true end
        return false
    end
    local function drain()
        engine:ClearInputs();engine.Skill=nil;adapter:ClearAim()
        if engine.Transfer then
            adapter:CancelGravity();engine.Transfer.Recovering=true
            engine:GravityStep(adapter:Read(engine.TargetId))
            return engine.Transfer~=nil
        end
        return false
    end
    local function prioritizeV4(state)
        if not state.V4Pending or not c.AutoV4 then releaseV4Hold();return false end
        if engine.Transfer then return false end
        local gravity=adapter:GravityTool();local flight=gravity and gravity:FindFirstChild('InFlight')
        if flight and flight.Value==true then return false end
        driver.PrepareV4()
        engine.Snapshot=adapter:Read(engine.TargetId)
        engine.ProgressAt,engine.ProgressHealth,engine.WasInRange=nil,nil,nil
        engine:SetPhase('V4',state.V4Status or'Prioritizing race transformation');return true
    end
    local function tickDriver(state)
        engine.Now=os.clock()
        if not state.Running then
            releaseV4Hold()
            if pendingHop then
                if drain()then return end
                pendingHop=nil;kit.Hop();return
            end
            if state.HopQueued or state.WaitingToHop then
                if not drain()then adapter:IdleRise('Hop')end
                return
            end
            if engine.Running then original.Stop(engine)end
            if engine.Transfer then engine:Step(os.clock(),.05)end
            return
        end
        if not engine.Running then releaseV4Hold();kit.Stop();return end
        if pendingHop then
            if drain()then return end
            pendingHop=nil;kit.Hop();return
        end
        if state.HopQueued or state.WaitingToHop then
            if drain()then return end
            adapter:IdleRise('Hop');engine:SetPhase('ServerHop',state.HopStatus or'Ascending while changing server');return
        end
        if state.TargetSuspended then
            suspended=true
            if prioritizeV4(state)then return end
            if not drain()then adapter:IdleRise('Search')end
            engine.ProgressAt,engine.ProgressHealth,engine.WasInRange=nil,nil,nil
            engine:SetPhase('WaitingTarget','Waiting for target to reappear');return
        end
        local target=state.Target and adapter:Target(state.Target)
        if not target then
            if prioritizeV4(state)then return end
            if not drain()then adapter:IdleRise('Search')end
            engine.TargetId,engine.TargetToken=nil,nil
            if os.clock()>=(adapter.NextDiagnosticScan or 0)then
                adapter.NextDiagnosticScan=os.clock()+1;adapter:Choose(engine.Skipped,engine.PreferredTarget)
            end
            engine:SetPhase('Searching',adapter:ScanSummary());return
        end
        if target.Id~=engine.TargetId or target.Token~=engine.TargetToken or suspended then
            if adapter.NativeCleanup then adapter.NativeCleanup()end
            engine:ClearInputs();engine.Skill=nil
            engine:Select(target);suspended=nil
        end
        if prioritizeV4(state)then return end
        engine:Step(os.clock(),.05)
        if not engine.Running then kit.Stop()end
    end
    driver.Tick=function(state)
        local ok,why=xpcall(function()tickDriver(state)end,debug.traceback)
        if not ok then engine:Fault('Gravity lifecycle: '..tostring(why));if kit then kit.Stop()end end
    end
    kit=createKitBounty(driver)
    local function sync()
        local settings=kit.Settings
        settings.Team=c.Team
        settings.AutoBuso=false;settings.AutoInstinct=c.AutoKen==true;settings.AutoV3=c.AutoV3==true;settings.AutoV4=c.AutoV4==true
        settings.FruitM1Enabled=false;settings.MeleeEnabled=false;settings.MeleeLock=false;settings.KitOneShot=false
        settings.LowEffects=false;settings.GraphicsFlags=false
        settings.TweenSpeed=c.TweenSpeed;settings.MaxDist=c.MaxHorizontal
        settings.NoTargetTimeout=c.NoTargetSeconds;settings.EmptyServerDelay=c.EmptyServerDelay
        settings.IdleMinHeight=c.IdleMinHeight;settings.IdleRiseDistance=c.IdleRiseDistance;settings.HopAscentSpeed=c.HopAscentSpeed
        settings.AutoServerHop=c.AutoHop;settings.ResumeAfterHop=c.ResumeAfterHop;settings.HopMinPlayers=c.HopMinPlayers
        settings.HopMaxPlayers=c.HopMaxPlayers;settings.HopMaxAttempts=c.HopMaxAttempts
    end
    sync();kit.OnLog(function()
        local logs=kit.GetLogs();local entry=logs[#logs]
        if entry then engine:Log(entry.Kind..': '..entry.Message)end
    end)
    local tracker=createGravityTracker(adapter,engine,services)
    app.Tracker=tracker
    adapter.NativeChase=function(position)
        local _,root=adapter:Character();if root and(root.Position-position).Magnitude<=300 then kit.State.ReachedTarget=true end
        tracker.Chase()
    end
    adapter.NativeCleanup=function()tracker.Stop();kit.CleanupMovement()end
    local function begin(self,version)
        local ok,why=adapter:PrepareGravity()
        if version~=startVersion or not adapter.Alive then return false end
        assert(ok,why)
        self.StartPending=nil;sync();adapter.Defeated={};original.Start(self)
        local started,reason=pcall(kit.Start)
        if not started then pcall(kit.Stop);original.Stop(self);error(reason,0)end
        return true
    end
    engine.Start=function(self)
        if self.Running or self.StartPending then return end
        startVersion+=1;local version=startVersion
        local _,root,hum=adapter:Character()
        if adapter:TeamReady()and root and hum and hum.Health>0 and adapter:GravityTool()then begin(self,version);return end
        self.StartPending=true
        self:SetPhase('JoiningTeam','Selecting '..c.Team..' before checking Gravity')
        task.spawn(function()
            local ok,why=pcall(function()
                local deadline=os.clock()+20
                while adapter.Alive and version==startVersion do
                    adapter:RequestTeam()
                    local char,part,h=adapter:Character()
                    if not adapter:TeamReady()then self:SetPhase('JoiningTeam','Selecting '..c.Team)
                    elseif not char or not part or not h or h.Health<=0 then self:SetPhase('WaitingCharacter','Waiting for the selected team to spawn')
                    elseif adapter:GravityTool()then begin(self,version);return
                    else self:SetPhase('WaitingGravity','Waiting for Gravity to appear in the backpack')end
                    if os.clock()>=deadline then error(adapter.TeamError or self.Status..' · start timed out',0)end
                    task.wait(.1)
                end
            end)
            if not ok and adapter.Alive and version==startVersion then
                self.StartPending=nil;pcall(kit.Stop);original.Stop(self)
                self:SetPhase('Paused',tostring(why));self:Log(self.Status)
            end
        end)
    end
    engine.Stop=function(self)
        startVersion+=1;self.StartPending=nil
        pendingHop=nil;releaseV4Hold();kit.Stop();original.Stop(self)
    end
    engine.Skip=function(self,reason)
        kit.Skip();original.Skip(self,reason)
    end
    engine.RequestHop=function()
        if engine.Transfer then pendingHop=true else kit.Hop()end
    end
    engine.OnSettingsChanged=function()
        local v4,ken=kit.Settings.AutoV4,kit.Settings.AutoInstinct;sync()
        if v4~=c.AutoV4 then kit.SetOption('AutoV4',c.AutoV4)end
        if ken~=c.AutoKen then kit.SetOption('AutoInstinct',c.AutoKen)end
        if c.ResumeAfterHop==false then adapter.ClearResumeIntent()end
    end
    app.KitLifecycle=kit
    local setOption=app.SetOption
    app.SetOption=function(key,value)setOption(key,value);sync();if key=='AutoV4'then kit.SetOption('AutoV4',value)elseif key=='AutoKen'then kit.SetOption('AutoInstinct',value)elseif key=='Team'then adapter.NextTeamAttempt=0;adapter:RequestTeam()end end
    local selectPlayer=app.SelectPlayer
    app.SelectPlayer=function(name)
        selectPlayer(name)
        local who=adapter.S.Players:FindFirstChild(name)
        kit.State.ManualTarget=who~=adapter.Player and who or nil
        kit.State.Target=nil;kit.State.LastTargetAt=-math.huge
    end
    return {Destroy=function()startVersion+=1;engine.StartPending=nil;pendingHop=nil;kit.Destroy();scope:Destroy()end}
end

end)()

local createApp=(function()
return function(services,options)
options=options or {}
local settings = makeSettings()
local configPath = options.ConfigPath or 'Darling-Gravity-Bounty.json'
local ranges = {NoTargetSeconds={1,120},IdleMinHeight={100,5000},HopAscentSpeed={50,500},NoDamageSeconds={5,60},TweenSpeed={50,1000},MinBounty={0,30000000},MinLevel={0,10000},
    MaxHorizontal={600,30000},AttackRange={10,120},RetreatAt={.05,.5},ReturnAt={.51,1}}
local function apply(config)
    if type(config)~='table' then return end
    for key, range in pairs(ranges) do
        local v=config[key]
        if type(v)=='number'and v==v then settings[key]=math.clamp(v,range[1],range[2])end
    end
    for _,key in {'CameraAim','AutoHop','TeamCheck','AutoBuso','AutoPvP','Aimbot','AutoKen','AutoV3','AutoV4','ResumeAfterHop'}do if type(config[key])=='boolean'then settings[key]=config[key]end end
    if config.Team=='Pirates'or config.Team=='Marines'then settings.Team=config.Team end
    if type(config.Categories)=='table'then
        for key in pairs(settings.Categories)do if type(config.Categories[key])=='boolean'then settings.Categories[key]=config.Categories[key]end end
    end
end
if options.Persistent~=false and type(isfile)=='function'and type(readfile)=='function'then
    pcall(function()if isfile(configPath)then apply(services.HttpService:JSONDecode(readfile(configPath)))end end)
end
apply(options.Config)
local hopFactory=not options.KitLifecycle and ServerHop or nil
local adapter = Adapter.new(services, settings, NativeGravity, hopFactory)
local engine = Controller.new(adapter, settings)
adapter.IsRunning=function()return engine.Running end
local stats = {Earned=0,Lost=0,Seconds=0,Total=nil,SaveStatus=''}
local dirtyAt, alive, elapsed, uiElapsed = nil,true,0,0
local previousBounty, previousTeam
local started = os.clock()
local function changed()dirtyAt=os.clock()+.5;if engine.OnSettingsChanged then engine.OnSettingsChanged()end end
local ui = options.UI and options.UI(services,engine,adapter,settings,changed)or{Refresh=function()end,Destroy=function()end}
local app={Engine=engine,Adapter=adapter,UI=ui,Settings=settings,Stats=stats}
local resumeFile='Darling-Gravity-Bounty-Resume-'..adapter.Player.UserId..'.json'
local function savedSettings()
    local saved={Categories=table.clone(settings.Categories),Schema=3,Team=settings.Team}
    for key in pairs(ranges)do saved[key]=settings[key]end
    for _,key in {'CameraAim','AutoHop','TeamCheck','AutoBuso','AutoPvP','Aimbot','AutoKen','AutoV3','AutoV4','ResumeAfterHop'}do saved[key]=settings[key]end
    return saved
end
adapter.ShouldHop=function()
    return engine.Hopping and(engine.HopManual or not adapter:Choose(engine.Skipped,engine.PreferredTarget))
end
adapter.ClearResumeIntent=function()
    adapter.ResumeQueued=false
    if type(writefile)=='function'then pcall(writefile,resumeFile,'{"Enabled":false}')end
end
adapter.QueueResume=function()
    if options.Winter and type(PersistBountyProfile)=='function'then pcall(PersistBountyProfile,'Gravity',true)end
    if not settings.ResumeAfterHop then return end
    local queue=queue_on_teleport or queueonteleport or(syn and syn.queue_on_teleport)or(fluxus and fluxus.queue_on_teleport)
    if type(queue)~='function'or type(readfile)~='function'or type(writefile)~='function'then
        engine:Log('Automatic reload unavailable; hop continues without resuming.');return
    end
    local payload={Enabled=true,Winter=options.Winter==true,Config=savedSettings(),Stats={Earned=stats.Earned,Lost=stats.Lost,Seconds=stats.Seconds}}
    writefile(resumeFile,services.HttpService:JSONEncode(payload))
    if adapter.ResumeQueued then return end
    local script=string.format([[local ok,raw=pcall(readfile,%q)
if not ok then return end
local parsed,data=pcall(function()return game:GetService('HttpService'):JSONDecode(raw)end)
if not parsed or type(data)~='table'or data.Enabled~=true then return end
pcall(writefile,%q,'{"Enabled":false}')
local g=(getgenv and getgenv())or _G
if data.Winter then
 g.WinterSoulResumeGravityConfig=data.Config;g.WinterSoulResumeGravityStats=data.Stats
 g.WinterSoulResumeGravityBounty=true
 loadstring(game:HttpGet(%q))()
else
 g.GravityBountyConfig=data.Config;g.GravityBountyResumeStats=data.Stats;g.GravityBountyResume=true
 loadstring(game:HttpGet('https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/standalone/Gravity-Bounty.lua'))()
end]],resumeFile,resumeFile,WinterSoulBootstrapURL or'https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua')
    queue(script);adapter.ResumeQueued=true;engine:Log('Automatic reload and resume queued for the next server.')
end
function app.RestoreSession(config,resumeStats)
    assert(not engine.Running and not engine.StartPending,'Stop Gravity bounty before restoring its session')
    apply(config)
    local function finite(value)local n=tonumber(value);return n and n==n and math.abs(n)<1e12 and math.max(0,n)or 0 end
    if type(resumeStats)=='table'then
        stats.Earned=finite(resumeStats.Earned);stats.Lost=finite(resumeStats.Lost)
        stats.Seconds=finite(resumeStats.Seconds);started=os.clock()-stats.Seconds
        previousBounty,previousTeam=nil,nil
    end
    changed()
end
if options.ResumeStats then app.RestoreSession(nil,options.ResumeStats)end
engine.OnLog=options.Log
function app.Start()adapter:CancelHop();engine:Start()end
function app.Stop()engine:Stop()end
function app.Skip()engine:Skip()end
function app.Hop()engine:RequestHop()end
function app.SetOption(key,value)
    assert(type(settings[key])==type(value),'Invalid Gravity Bounty option: '..tostring(key))
    apply({[key]=value});changed()
    if key=='ResumeAfterHop'and value==false then adapter.ClearResumeIntent()end
end
function app.SetCategory(kind,value)assert(settings.Categories[kind]~=nil);settings.Categories[kind]=value==true;changed()end
function app.SelectPlayer(name)
    engine:Skip('First target selection changed',true)
    local player=services.Players:FindFirstChild(name)
    engine.PreferredTarget=player and player~=adapter.Player and player.UserId or nil
    if engine.PreferredTarget then engine.Skipped[engine.PreferredTarget]=nil end
end
function app.GetStatus()return {Running=engine.Running or engine.StartPending==true,Pending=engine.StartPending==true,Phase=engine.Phase,Status=engine.Status,Target=engine.Snapshot and engine.Snapshot.Target,
    Earned=stats.Earned,Lost=stats.Lost,Net=stats.Earned-stats.Lost,Seconds=stats.Seconds,Hop=app.KitLifecycle and app.KitLifecycle.State.HopStatus or adapter.HopStatus,V4=app.KitLifecycle and app.KitLifecycle.State.V4Status,Transfers=engine.Transfers,Requests=engine.Requests}end
function app.GetLogs()
    local entries={}
    for i=#engine.Logs,1,-1 do entries[#entries+1]={Kind='INFO',Message=engine.Logs[i].Text,Count=1,At=engine.Logs[i].At}end
    return entries
end
function app.OnLog(callback)engine.OnLog=callback end
local lastHopStatus,lastRunning
local heartbeat,lifecycle
function app:Destroy()
    if not alive then return end;alive=false
    if heartbeat then heartbeat:Disconnect()end
    engine:Stop();if lifecycle then lifecycle.Destroy()end;adapter:Destroy();ui:Destroy()
    if options.OnDestroy then options.OnDestroy()end
end
ui.OnUnload=function()app:Destroy()end

if options.KitLifecycle then lifecycle=createKitLifecycle(app,services)end

task.spawn(function()
    local ok,why=pcall(adapter.Initialize,adapter,createMouseBridge)
    if not ok and alive then adapter.Capability='Native aim initialization failed: '..tostring(why):sub(1,80)end
end)
heartbeat=services.RunService.Heartbeat:Connect(function(dt)
    if not alive then return end
    elapsed+=dt;uiElapsed+=dt
    if elapsed>=.05 then
        local step=elapsed;elapsed=0
        if not options.KitLifecycle then engine:Step(os.clock(),step)end
        adapter:Support(os.clock(),engine.Running)
    end
    if uiElapsed<.2 then return end
    uiElapsed=0
    local now=os.clock()
    stats.Seconds=now-started
    if adapter.HopStatus and adapter.HopStatus~=lastHopStatus then engine:Log('Hop: '..adapter.HopStatus)end
    lastHopStatus=adapter.HopStatus
    local requested=engine.Running or engine.StartPending==true
    if requested~=lastRunning then
        lastRunning=requested
        if app.OnStateChanged then app.OnStateChanged(lastRunning)end
    end
    local bounty=adapter:Bounty()
    local team=adapter.Player.Team
    if bounty then
        if previousBounty and previousTeam==team then
            local difference=bounty-previousBounty
            if difference>0 then stats.Earned+=difference elseif difference<0 then stats.Lost-=difference end
        end
        previousBounty,previousTeam=bounty,team;stats.Total=bounty
    end
    if dirtyAt and now>=dirtyAt and options.Persistent~=false then
        dirtyAt=nil
        if type(writefile)=='function'then
            local ok,why=pcall(function()
                writefile(configPath,services.HttpService:JSONEncode(savedSettings()))
            end)
            stats.SaveStatus=ok and 'Preferences saved'or('Save failed: '..tostring(why):sub(1,80))
        else stats.SaveStatus='Preferences: filesystem unavailable'end
    end
    ui:Refresh(stats)
end)
ui:Refresh(stats)
if options.Resume then app.Start()end
return app
end

end)()

local services={}
for _,name in {'Players','RunService','Workspace','ReplicatedStorage','VirtualInputManager','UserInputService','TweenService','CoreGui','HttpService','TeleportService'}do services[name]=game:GetService(name)end
local app=createApp(services,{Persistent=false,Winter=true,KitLifecycle=true})
app.Config=app.Settings
function app.CanStart()
 local c=app.Settings.Categories
 if not(c.Sword or c.Gun or c.Melee or c.Fruit)then return false,'Enable a combat category: sword, melee, gun or fruit skills.'end
 return app.Adapter:CanPrepareStart()
end
function app.SetEnabled(value)
 if value then local ok,why=app.CanStart();assert(ok,why);app.Start()else app.Stop()end
end
function app.IsEnabled()return app.Engine.Running or app.Engine.StartPending==true end
function app.AttachControl(control,changed)
 app.OnStateChanged=function(value)
  if control and control:Get()~=value then control:Set(value,true)end
  if changed then changed(value)end
 end
end
Scope.Hooks[#Scope.Hooks+1]=app.Destroy
return app
