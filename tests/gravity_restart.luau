local Runtime=require('./runtime')
local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;e.game.IsLoaded=function()return true end
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local me=rt.Services.Players.LocalPlayer;local world=rt.Services.Workspace
local char=obj('Model','Character',world);me.Character=char
local root=obj('Part','HumanoidRootPart',char);root.Position=e.Vector3.new(0,30,0);root.CFrame=e.CFrame.new(root.Position)
local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.Sit=false
local bag=obj('Backpack','Backpack',me);local fruit=obj('Tool','Gravity-Gravity',bag)
fruit.ToolTip='Blox Fruit'
local flight=obj('BoolValue','InFlight',fruit);flight.Value=false
local level=obj('IntValue','Level',fruit);level.Value=50
local remote=obj('RemoteFunction','',hum)
hum.EquipTool=function(_,tool)tool.Parent=char end
local other=obj('Player','Target',rt.Services.Players);other.Character=obj('Model','TargetCharacter',world)
local enemy=obj('Part','HumanoidRootPart',other.Character);enemy.Position=e.Vector3.new(2000,30,0)
local health=obj('Humanoid','Humanoid',other.Character);health.Health=100
rt.Services.Players.GetPlayers=function()return {me,other}end
local packets={};local pending,maxPending=0,0
local beginDelay,stopIgnores=1,0
remote.InvokeServer=function(_, ...)
 local args=table.pack(...);packets[#packets+1]={Args=args,At=e.os.clock()};pending+=1;maxPending=math.max(maxPending,pending)
 assert(args[1]=='F')
 if args[2]==true then
  assert(args.n==5 and typeof(args[3])=='CFrame'and typeof(args[4])=='Vector3'and args[5]==true,'Exact RJR activation payload')
  e.task.wait(beginDelay)
  root.CFrame=args[3];root.Position=args[3].Position;flight.Value=true
 else
  assert(args.n==2 and typeof(args[2])=='CFrame','Exact RJR stop payload')
  e.task.wait(.1)
  if stopIgnores>0 then stopIgnores-=1 else flight.Value=false end
 end
 pending-=1
end
local soul=rt:Run(fs.readFile('WinterSoul.lua'))
local w=soul:CreateWindow({Images={}});local tab=w:CreateTab({Name='Controls'});e.advance(3.2)
local scope=rt:Run(fs.readFile('Scope.lua')).new()
local env=table.clone(e);env.Scope=scope;env.task=scope.Task;env.WinterSoulWindow=w
local gravity=luau.load(fs.readFile('modules/supplied/gravity.lua'),{environment=env})()
local control=tab:CreateToggle({Name='Gravity TP',Callback=gravity.SetEnabled})
gravity.AttachControl(control)
gravity.SelectPlayer('Target');gravity.SetMode('Player')
local function advance(t)
 for _=1,math.ceil(t/.05)do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05)end
end
local function starts()local n=0;for _,p in packets do if p.Args[2]==true then n+=1 end end;return n end
assert(gravity.CanStart())
stopIgnores=2
control:Set(true);advance(2.5)
assert(gravity.IsEnabled()and control:Get()and w.Widgets.GravityTP.Type=='Toggle')
assert(root.Position.X==2000 and not flight.Value and not gravity.GetStatus().Busy,'Native InFlight must end before completing')
assert(starts()==1 and #packets>=4 and maxPending==1,'Repeated stops must be bounded to one outstanding call per remote')
enemy.Position=e.Vector3.new(4000,30,0);advance(1)
assert(starts()==1,'No new activation during four-second native recovery')
advance(4.5);assert(starts()==2 and root.Position.X==4000)
-- Manual player travel does not apply automatic PvP filters.
control:Set(false);assert(not gravity.IsEnabled()and w.Widgets.GravityTP==nil)
local disabled=obj('BoolValue','PvpDisabled',other.Character);disabled.Value=true
enemy.Position=e.Vector3.new(6000,30,0);advance(4.1)
control:Set(true);advance(2);assert(root.Position.X==6000)
control:Set(false);gravity.SetMode('Automatic');enemy.Position=e.Vector3.new(8000,30,0)
advance(4.1);local before=starts();control:Set(true);advance(.5)
assert(starts()==before,'True protection flags exclude automatic targets')
disabled.Value=false;advance(2);assert(starts()==before+1,'False flags must not exclude automatic targets')
control:Set(false)
-- A dispatched request can reply after Off; only its stop is allowed afterward.
gravity.SetMode('Island');gravity.SetIsland(e.CFrame.new(10000,80,100),'Test island')
advance(4.1);beginDelay=.7
control:Set(true);advance(.15);local activeWidget=w.Widgets.GravityTP
assert(gravity.GetStatus().Busy)
control:Set(false);assert(activeWidget.Destroyed and w.Widgets.GravityTP==nil)
local offStarts=starts();advance(2)
assert(starts()==offStarts and not flight.Value and not gravity.GetStatus().Busy,'Off must drain a late native flight without another activation')
-- Missing native requirements fail preflight before creating a widget.
flight.Name='MissingFlight';local can,why=gravity.CanStart();assert(not can and why:find('InFlight'))
flight.Name='InFlight';level.Value=49;assert(not gravity.CanStart());level.Value=50
-- An error while equipping must not leave the switch or an owned sequence stuck.
advance(4.1);fruit.Parent=bag;hum.EquipTool=function()error('Injected equip failure')end
control:Set(true);advance(.1);assert(not gravity.IsEnabled()and not control:Get()and not gravity.GetStatus().Busy and w.Widgets.GravityTP==nil)
hum.EquipTool=function(_,t)t.Parent=char end
advance(4.1);control:Set(true);advance(2);assert(gravity.IsEnabled()and root.Position.X==10000)
control:Set(false);gravity.Destroy();scope:Destroy();w:Destroy();e.advance(3)
assert(rt:CountInputListeners()==0)
print('PASS native Gravity payloads, InFlight exit, ignored-stop retries, coalescing, recovery, player/island destinations, late Off cleanup, preflight and error rollback')
