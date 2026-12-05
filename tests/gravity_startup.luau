local Runtime=require('./runtime');local fs=require('@lune/fs')
local backend=fs.readFile('modules/supplied/gravity_bounty.lua');local scopeSource=fs.readFile('Scope.lua')
local function setup(mode)
 local rt=Runtime.new();local e=rt.Env;local players=rt.Services.Players;local me=players.LocalPlayer
 local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
 local scope=rt:Run(scopeSource).new();e.Scope=scope
 local bag=obj('Backpack','Backpack',me)
 local rs=rt.Services.ReplicatedStorage;local folder=obj('Folder','Remotes',rs)
 local comm=obj('RemoteFunction','CommF_',folder);local ken=obj('RemoteEvent','CommE',folder)
 local incoming=obj('BindableEvent','IncomingKen');ken.OnClientEvent=incoming.Event
 local global=obj('ModuleScript','Global',rs);local manager={active=false}
 manager.setActive=function(self,value)self.active=value end
 e.require=function(m)if m==global then return {OM=manager}end;error('Optional module unavailable')end
 local teamCalls,kenCalls,equips=0,0,0
 ken.FireServer=function(_,kind,value)if kind=='Ken'and value then kenCalls+=1 end end
 local spawned
 local function spawnCharacter()
  local char=obj('Model','Character',rt.Services.Workspace);me.Character=char
  local root=obj('Part','HumanoidRootPart',char);root.Position=e.Vector3.new(0,40,0);root.CFrame=e.CFrame.new(root.Position)
  root.AssemblyLinearVelocity=e.Vector3.zero
  local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.MaxHealth=100;hum.Sit=false
  hum.GetState=function()return e.Enum.HumanoidStateType.Running end
  hum.GetStateEnabled=function()return true end;hum.SetStateEnabled=function()end;hum.ChangeState=function()end
  local disabled=obj('BoolValue','KenDisabled',char);disabled.Value=false
  local tool=obj('Tool','Gravity-Gravity',bag);tool.ToolTip='Blox Fruit'
  local level=obj('IntValue','Level',tool);level.Value=50
  local flight=obj('BoolValue','InFlight',tool);flight.Value=false
  local native=obj('RemoteFunction','',hum);native.InvokeServer=function()end
  hum.EquipTool=function(_,t)equips+=1;t.Parent=char end
  spawned={Character=char,Tool=tool}
 end
 comm.InvokeServer=function(_,kind,team)
  if kind~='SetTeam'then return end
  assert(team=='Marines','The saved team preference must survive startup')
  teamCalls+=1
  if mode=='timeout'then return false end
  if mode=='slow'then e.task.wait(4)end
  e.task.delay(.1,function()me.Team={Name=team}end)
  e.task.delay(.3,spawnCharacter)
  return true
 end
 local module=rt:Run(backend);module.Settings.Team='Marines';module.Settings.AutoHop=false
 local function advance(time)for _=1,math.ceil(time/.05)do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05)end end
 return {R=rt,E=e,M=module,Manager=manager,Advance=advance,Counts=function()return teamCalls,kenCalls,equips end,
  Spawned=function()return spawned end,Destroy=function()module:Destroy();scope:Destroy()end}
end
local h=setup();assert(h.M.CanStart(),'Team selection must not require a fruit or character')
h.M.SetEnabled(true);h.M.SetEnabled(true)
assert(h.M.IsEnabled()and h.M.Engine.StartPending and not h.M.Engine.Running)
h.Advance(.05);local teams,ken=h.Counts();assert(teams==1 and ken==0)
h.Advance(1);assert(h.M.Engine.Running and not h.M.Engine.StartPending and h.Manager.active)
teams,ken=h.Counts();assert(teams==1 and ken==1 and h.M.KitLifecycle.Settings.Team=='Marines')
local listeners=h.R.Services.RunService.Heartbeat.Listeners
h.M.Engine.Transfer={};h.Manager.active=false
listeners[#listeners][2](.6);local _,blocked=h.Counts();assert(blocked==ken,'Ken must not activate during Gravity flight')
h.M.Engine.Transfer=nil
h.M.SetOption('AutoKen',false);h.Advance(2.5);local _,disabled=h.Counts();assert(disabled==ken)
h.M.SetOption('AutoKen',true);h.Advance(.6);local _,enabled=h.Counts();assert(enabled==ken+1 and h.Manager.active)
h.M.Stop();h.Manager.active=false;h.Advance(2.5);local _,stopped=h.Counts();assert(stopped==enabled and not h.Manager.active)
h.Destroy();assert(h.R:CountInputListeners()==0)
print('PASS characterless team-first startup, saved team, coalesced Start, native Ken, flight gate, toggle and Stop')

local cancel=setup();cancel.M.SetEnabled(true);cancel.M.SetEnabled(false);cancel.Advance(1)
local _,requests,equips=cancel.Counts();assert(not cancel.M.IsEnabled()and requests==0 and equips==0,'Off must prevent late equip or farming after spawn')
cancel.Destroy()
local slow=setup('slow');slow.M.SetEnabled(true);slow.Advance(3)
assert(select(1,slow.Counts())==1 and slow.M.Engine.StartPending,'Slow team requests must not overlap')
slow.Advance(2);assert(slow.M.Engine.Running);slow.Destroy()
local timeout=setup('timeout');timeout.M.SetEnabled(true);timeout.Advance(20.5)
assert(not timeout.M.IsEnabled()and timeout.M.Engine.Status:find('timed out'))
assert(select(1,timeout.Counts())<=11);timeout.Destroy()
local choose=setup();choose.M.SetOption('Team','Marines');choose.Advance(1)
local count,k,equip=choose.Counts();assert(count==1 and k==0 and equip==0 and not choose.M.IsEnabled(),'Choosing a team alone must not start farming or Ken')
choose.Destroy()
print('PASS cancelled startup, bounded timeout, slow request coalescing and team-only selection without Gravity activation')
