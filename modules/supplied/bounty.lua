-- Original Sweet Bounty Kit core. Rebuild with standalone/kit-source/build.py.
local function createBountyEngine()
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
AutoV4          = true,
AutoInstinct    = false,
AutoV3          = true,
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
Settings.MeleeInterval=.25 -- Darling: fixed Kit melee interval.
local initialTeam=getgenv().WinterSoulKitInitialTeam
if initialTeam=='Pirates'or initialTeam=='Marines'then Settings.Team=initialTeam end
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
if not p or p == LocalPlayer or not p.Character then return false end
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
local valid,_,char,root=validateTargetInRange(who,math.huge)
if not valid then return false end
local own=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild('HumanoidRootPart')
if not own then return false end
local dx,dz=root.Position.X-own.Position.X,root.Position.Z-own.Position.Z
local horizontal=math.sqrt(dx*dx+dz*dz)
if horizontal>math.min(30000,Settings.MaxDist,distance or Settings.MaxDist)then return false end
return true,horizontal,char,root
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
local v4Last = 0
local function tryActivateV4()
if not Settings.AutoV4 then return false end
local now = tick()
if now - v4Last < 2 then return false end
local char = LocalPlayer.Character
if not char then return false end
local energy = char:FindFirstChild("RaceEnergy")
if not energy or (tonumber(energy.Value) or 0) < 1 then return false end
local trans = char:FindFirstChild("RaceTransformed")
if trans and trans.Value == true then return false end
v4Last = now
pcall(function() if CommE then CommE:FireServer("ActivateAwakening", true) end end)
if UserInputService.TouchEnabled~=true then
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
if not(STATE.Running or STATE.PassivesOwned)or not Settings.AutoInstinct then return false end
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
local busoCharacter
local function busoActive(char)
local marker=char:FindFirstChild('HasBuso')
if char:GetAttribute('HasBuso')==true then return true end
if marker then return not marker:IsA('BoolValue')or marker.Value==true end
return false
end
fireBuso=function()
local char=LocalPlayer.Character
if char~=busoCharacter then busoCharacter=char;busoPending=false;lastBusoAttempt=-math.huge end
if not Settings.AutoBuso or busoPending or tick()-lastBusoAttempt<2 then return end
local hum=char and char:FindFirstChildOfClass('Humanoid')
if not hum or hum.Health<=0 or busoActive(char)or not CommF then return end
lastBusoAttempt=tick();busoPending=true
task.spawn(function()
local ok,reason=pcall(function()CommF:InvokeServer('Buso')end)
if busoCharacter==char then busoPending=false end
if not ok then recordLog('Haki','Auto Buso request failed: '..tostring(reason))end
end)
end
local kenGlobal,kenAttempt,kenKeyHeld=nil,-math.huge,false
local kenCharacter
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
if not(STATE.Running or STATE.PassivesOwned)or not Settings.AutoInstinct then return false end
local char=LocalPlayer.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
if not hum or hum.Health<=0 then return false end
local disabled=char:FindFirstChild('KenDisabled')
if char:GetAttribute('KenDisabled')==true or(disabled and(not disabled:IsA('BoolValue')or disabled.Value==true))then return false end
local manager=observationManager()
local fresh=kenCharacter~=char;kenCharacter=char
if fresh then kenAttempt=-math.huge end
if not fresh and observationActive(manager,char)then return true end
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
tryActivateV4=function()
if not Settings.AutoV4 then return false end
local char=LocalPlayer.Character
local hum=char and char:FindFirstChildOfClass('Humanoid')
local energy=char and char:FindFirstChild('RaceEnergy')
local transformed=char and char:FindFirstChild('RaceTransformed')
if not hum or hum.Health<=0 or not energy or(tonumber(energy.Value)or 0)<1 or(transformed and transformed.Value==true)then return false end
if tick()-v4Last<2 then return false end
local events=ReplicatedStorage:FindFirstChild('Events')
local activation=events and events:FindFirstChild('ActivateRaceV4')
if activation and activation:IsA('BindableEvent')then
v4Last=tick()
local ok,reason=pcall(function()activation:Fire()end)
recordLog('V4',ok and'Native V4 activation requested.'or('V4 activation failed: '..tostring(reason)))
return ok
end
return previousV4Activation()
end
local originalV4Request=tryActivateV4
tryActivateV4=function()
if not STATE.Running then STATE.V4Status='Off';return false end
local requested=originalV4Request()
if requested then STATE.V4PriorityUntil=tick()+.25;STATE.V4Status='Activation requested'
else STATE.V4Status='Waiting for charge or original retry interval'end
return requested
end
local v3Gate=WinterSoulV3Gate or{NextAt=0}
local function tryActivateV3()
if not STATE.Running or not Settings.AutoV3 or not inCombat()then return false end
if(STATE.V4PriorityUntil or 0)>tick()then return false end
local char=LocalPlayer.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
if not hum or hum.Health<=0 or hum.Sit then return false end
local transformed=char:FindFirstChild('RaceTransformed');local busy=char:FindFirstChild('Busy');local stun=char:FindFirstChild('Stun')
if(transformed and transformed.Value)or char:GetAttribute('V3Active')or char:GetAttribute('AbilityActive')or char:GetAttribute('Busy')or(busy and busy:IsA('BoolValue')and busy.Value)or(stun and(tonumber(stun.Value)or 0)>0)then return false end
if os.clock()<(v3Gate.NextAt or 0)or not CommE then return false end
v3Gate.NextAt=os.clock()+1.5
return pcall(function()CommE:FireServer('ActivateAbility')end)
end
local function refreshSkillKeepers()
if skillKeeper then skillKeeper:Disconnect();skillKeeper=nil end
if not(STATE.Running or STATE.PassivesOwned)or(not Settings.AutoInstinct and not Settings.AutoBuso and not Settings.AutoV3 and not Settings.AutoV4)then return end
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
if old and killed then
STATE.Killed[old] = true
Notify("Killed: " .. old.DisplayName, true)
end
end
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
if not force and tick()-pursuitScanAt<.5 then return false end
pursuitScanAt=tick()
STATE.PendingNearbyTarget=findTarget()
return false
end
local function mainLoop()
if not STATE.Running then return end
if STATE.FlyingUp or STATE.WaitingToHop then return end
local char = LocalPlayer.Character
local myHrp = char and char:FindFirstChild("HumanoidRootPart")
local myHum = char and char:FindFirstChildOfClass("Humanoid")
if not myHrp or not myHum or myHum.Health <= 0 then return end
if Settings.AutoBuso then fireBuso() end
if Settings.AutoV4 then pcall(tryActivateV4) end
if Settings.AutoInstinct then pcall(tryInstinct) end
local t = STATE.Target
if t then
local ok, valid = pcall(isTargetValid, t, Settings.MaxDist + 500)
if not ok or not valid then
skipTarget(false)
t = nil
end
end
if not t then
if tick() - STATE.LastTargetAt > 0.4 then
STATE.LastTargetAt = tick()
t = findTarget()
if t then STATE.Target = t; STATE.ReachedTarget = false end
end
end
if t and t.Character then
local tHrp = t.Character:FindFirstChild("HumanoidRootPart")
local tHum = t.Character:FindFirstChildOfClass("Humanoid")
if not tHrp or not tHum or tHum.Health <= 0 then
skipTarget(true)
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
if not t.Character or tHum.Health <= 0 then skipTarget(true) end
end
local myB = getPlayerBounty(LocalPlayer)
if myB > 0 and STATE.StartBounty > 0 then
STATE.Earned = myB - STATE.StartBounty
end
end
-- Winter Soul water guard BEGIN
-- Clamp vertical safety only; the supplied tween's timing, X/Z path and attack logic stay intact.
local waterGuardOwned,waterGuardRoot,waterGuardPart=false,nil,nil
local waterGuardLinks={};local waterGuardPhysics;local waterGuardBusy=false
local waterGuardFloor,waterGuardScan,waterGuardLog=8,0,-math.huge
local function clearWaterLinks()
 for _,link in ipairs(waterGuardLinks)do link:Disconnect()end;table.clear(waterGuardLinks)
 waterGuardRoot,waterGuardPart=nil,nil
end
local waterProbe=setmetatable({},{__mode='k'})
local function overWater(root,char)
 local now=os.clock();local cached=waterProbe[root]
 if cached and now<cached.Until and(root.Position-cached.Position).Magnitude<12 then return cached.Water end
 local unsafe=true
 pcall(function()
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={char}
  local origin=Vector3.new(root.Position.X,waterGuardFloor+12,root.Position.Z)
  local result=workspace:Raycast(origin,Vector3.new(0,-36,0),params)
  if result and result.Material~=Enum.Material.Water and result.Instance.Name~='WaterBase-Plane'and result.Position.Y>=waterGuardFloor-10 and result.Normal.Y>.25 then unsafe=false end
 end)
 waterProbe[root]={Until=now+.25,Position=root.Position,Water=unsafe};return unsafe
end
local function protectKitWater()
 if not waterGuardOwned or not STATE.Running or waterGuardBusy then return end
 local char=LocalPlayer.Character;local root=char and char:FindFirstChild('HumanoidRootPart');local hum=char and char:FindFirstChildOfClass('Humanoid')
 if not root or not hum or hum.Health<=0 then return end
 if os.clock()>=waterGuardScan then
  waterGuardScan=os.clock()+2
  local water=workspace:FindFirstChild('WaterBase-Plane',true)
  waterGuardFloor=(water and water:IsA('BasePart')and water.Position.Y or 0)+8
 end
 local pt=STATE.PartTele
 if waterGuardRoot~=root or waterGuardPart~=pt then
  clearWaterLinks();waterGuardRoot,waterGuardPart=root,pt
  waterGuardLinks[#waterGuardLinks+1]=ownedConnect(root:GetPropertyChangedSignal('CFrame'),protectKitWater)
  if pt then waterGuardLinks[#waterGuardLinks+1]=ownedConnect(pt:GetPropertyChangedSignal('CFrame'),protectKitWater)end
 end
 waterGuardBusy=true;local corrected=false
 for _,part in pairs({root,pt})do if part and part.Parent and part.Position.Y<waterGuardFloor-7 and overWater(root,char)then
  part.CFrame=CFrame.new(part.Position.X,waterGuardFloor+.25,part.Position.Z)*part.CFrame.Rotation
  if part==root then part.AssemblyLinearVelocity=Vector3.zero end;corrected=true
 end end
 waterGuardBusy=false
 if corrected and os.clock()-waterGuardLog>3 then waterGuardLog=os.clock();recordLog('Water','Kept the original Kit tween above the water floor.')end
end
local function setKitWaterGuard(value)
 waterGuardOwned=value==true
 if waterGuardPhysics then waterGuardPhysics:Disconnect();waterGuardPhysics=nil end
 clearWaterLinks();table.clear(waterProbe)
 if waterGuardOwned then waterGuardScan=0;waterGuardPhysics=ownedConnect(RunService.PreSimulation or RunService.Stepped,protectKitWater);protectKitWater()end
end
-- Winter Soul water guard END

-- Winter Soul optional target policy BEGIN
-- A separate coordinator may narrow eligibility; the original validation always runs first.
local kitTargetBeforePolicy=isTargetValid
local kitTargetPolicy
isTargetValid=function(who,...)
 local valid,distance,char,root=kitTargetBeforePolicy(who,...)
 if not valid then return false end
 if kitTargetPolicy then
  local ok,allowed=pcall(kitTargetPolicy,who)
  if not ok or allowed~=true then return false end
 end
 return valid,distance,char,root
end
local function canKitBoard(who)
 if not who or who==LocalPlayer or not hasPvPEnabled(who)then return false end
 if userSkipped[who]and tick()<userSkipped[who]then return false end
 if Settings.TeamCheck and not isEnemy(who)then return false end
 if not(getPlayerLevel(who)>=Settings.MinLevel or getPlayerBounty(who)>=Settings.MinBounty)then return false end
 local char=who.Character;local hum=char and char:FindFirstChildOfClass('Humanoid');local root=char and char:FindFirstChild('HumanoidRootPart')
 local own=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild('HumanoidRootPart')
 if not hum or hum.Health<=0 or not root or not own or char:FindFirstChildOfClass('ForceField')then return false end
 local delta=root.Position-own.Position
 return Vector3.new(delta.X,0,delta.Z).Magnitude<=math.min(30000,Settings.MaxDist)
end
-- Winter Soul optional target policy END

-- Winter Soul target recovery BEGIN
-- Preserve a living target briefly through Portal/streaming loss; never count it as a kill.
local recoveryTarget,recoveryAt
local function waitingForKitTarget()
 local who=STATE.Target
 if not STATE.Running or not who or not who.Parent or STATE.Killed[who]then
  recoveryTarget,recoveryAt=nil,nil;STATE.TargetSuspended=nil;return false
 end
 local char=who.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
 if hum and hum.Health<=0 then recoveryTarget,recoveryAt=nil,nil;STATE.TargetSuspended=nil;return false end
 local temporary=char and char:FindFirstChild('TempSafeZone')
 local unavailable=not char or not char.Parent or not char:FindFirstChild('HumanoidRootPart')or not hum
 local transient=unavailable or(temporary and(not temporary:IsA('BoolValue')or temporary.Value==true))
 if not transient then recoveryTarget,recoveryAt=nil,nil;STATE.TargetSuspended=nil;return false end
 if recoveryTarget~=who then recoveryTarget,recoveryAt=who,tick();recordLog('Target','Waiting briefly for '..who.Name..' to return from a temporary state.')end
 if tick()-recoveryAt>=10 then STATE.TargetSuspended=nil;return false end
 STATE.TargetSuspended=true;STATE.NoTargetSince=nil
 STATE.ScanStatus='Waiting for target to reappear';cleanupMovement()
 return true
end
local kitMainBeforeRecovery,kitScanBeforeRecovery=mainLoop,scanServerPlayers
local kitValidateBeforeRecovery=isTargetValid
isTargetValid=function(who,...)
 if STATE.TargetSuspended and who==STATE.Target then return false end
 return kitValidateBeforeRecovery(who,...)
end
mainLoop=function()if waitingForKitTarget()then return end;return kitMainBeforeRecovery()end
scanServerPlayers=function()if waitingForKitTarget()then return end;return kitScanBeforeRecovery()end
-- Winter Soul target recovery END

-- Winter Soul Kit post-kill policy BEGIN
-- Requested differences: keep the original chase/attacks, search for 10 seconds after
-- a confirmed target death, then use the original hop routine if no target appeared.
local kitPostKillUntil,kitDeathLink,kitDeathHumanoid
local function resetKitPostKill()
    kitPostKillUntil=nil
    if kitDeathLink then kitDeathLink:Disconnect();kitDeathLink=nil end
    kitDeathHumanoid=nil
end
local function noteKitDeath(who)
    if not STATE.Running or STATE.HopQueued or STATE.Target~=who or STATE.Killed[who]then return end
    kitPostKillUntil=tick()+10
    skipTarget(true)
    STATE.NoTargetSince=tick()
    recordLog('Target','Target defeated. Searching for another player for 10 seconds.')
end
local function observeKitTargetDeath()
    local who=STATE.Target
    local hum=who and who.Character and who.Character:FindFirstChildOfClass('Humanoid')
    if hum~=kitDeathHumanoid then
        if kitDeathLink then kitDeathLink:Disconnect();kitDeathLink=nil end
        kitDeathHumanoid=hum
        if hum then kitDeathLink=ownedConnect(hum.Died,function()noteKitDeath(who)end)end
    end
    if hum and hum.Health<=0 then noteKitDeath(who)end
end
local originalKitExhaustionCheck=hopIfTargetsExhausted
hopIfTargetsExhausted=function()
    if kitPostKillUntil then return false end
    return originalKitExhaustionCheck()
end
local originalKitScan=scanServerPlayers
scanServerPlayers=function()
    observeKitTargetDeath()
    if STATE.Running and kitPostKillUntil and not STATE.HopQueued then
        if findTarget()then
            kitPostKillUntil=nil
        elseif Settings.AutoServerHop then
            STATE.NoTargetSince=kitPostKillUntil-10
            local left=math.max(0,kitPostKillUntil-tick())
            STATE.ScanStatus='Searching after kill · hop in '..math.ceil(left)..'s'
            if left<=0 then cancelHealthRetreat();smartHop(true)end
            return
        end
    end
    local result=originalKitScan()
    observeKitTargetDeath()
    return result
end
local originalKitMainLoop=mainLoop
mainLoop=function()
    observeKitTargetDeath()
    originalKitMainLoop()
    observeKitTargetDeath()
    if kitPostKillUntil and STATE.Target then
        local ok,valid=pcall(isTargetValid,STATE.Target,Settings.MaxDist)
        if ok and valid then kitPostKillUntil=nil;STATE.NoTargetSince=nil end
    end
    if kitPostKillUntil and Settings.AutoServerHop and tick()>=kitPostKillUntil and not STATE.HopQueued then scanServerPlayers()end
end
-- Winter Soul Kit post-kill policy END

local antiSeat
local function stopAutoBounty()
if stopKitOneShot then stopKitOneShot()end
STATE.AfterKillRiseUntil=nil
writeRunIntent(false)
cancelHealthRetreat()
cancelServerHop()
releaseAirHold()
STATE.Running = false
resetKitPostKill()
if antiSeat then antiSeat.Refresh()end
refreshSkillKeepers();releaseKenKey()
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
resetKitPostKill()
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
startMeleeLockWatcher()
startFruitFastAttack()
startMeleeFastAttack()
if refreshKitOneShot then refreshKitOneShot()end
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
if not STATE.Running then updateAirHold();return end
if not isCurrentSession() then stopAutoBounty(); return end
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
controller.PerformanceStatus=performance.Status
controller.CanAttack=canAttackCurrentTarget
controller.SetWaterGuard=setKitWaterGuard
controller.SetPassiveOwner=function(enabled)
STATE.PassivesOwned=enabled==true
kenAttempt,lastBusoAttempt=-math.huge,-math.huge
refreshSkillKeepers()
if enabled then fireBuso();pcall(tryInstinct);if Settings.AutoPvPOnDeath then task.spawn(enablePvP)end end
end
controller.SetCoordinatorResume=function(enabled,settings)
coordinatorResumeEnabled=enabled==true;coordinatorResumeSettings=enabled and table.clone(settings or Settings)or nil
writeRunIntent(STATE.Running)
if enabled then queueTeleportResume()end
end
controller.IsEligible=kitTargetBeforePolicy
controller.CanBoard=canKitBoard
controller.GetTargetFilter=function()return kitTargetPolicy end
controller.SetTargetFilter=function(fn)assert(fn==nil or type(fn)=='function','Expected a target filter');kitTargetPolicy=fn end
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
return createBountyEngine()
