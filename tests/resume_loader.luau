-- Full Loader -> saved profile -> team menu -> spawn -> running bounty integration.
local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local sources={}
for _,name in ipairs({'App.lua','Modes.lua','Session.lua','Launcher.lua','modes/kit.lua','modes/gravity.lua','WinterSoul.lua','Monody.lua','MonodyCatalog.lua','MonodyRuntime.lua','ModuleInfo.lua','Scope.lua','Capture.lua','Startup.lua','FruitPreferences.lua','FeatureRuntime.lua','modules/ui/entrance.lua','modules/supplied/bounty.lua','modules/supplied/gravity_bounty.lua','modules/pvp/kit_boat.lua','modules/pvp/boat_workflow.lua'})do sources[name]=fs.readFile(name)end
local loader=fs.readFile('Loader.lua');local release=assert(loader:match('local release%s*=%s*"(%x+)"'))
for _,kind in ipairs({'Kit','Gravity'})do
 local rt=Runtime.new();local e=rt.Env
 for _,name in ipairs({'tostring','tonumber','type','assert','error','pcall','xpcall','pairs','ipairs','next','select','table','math','string','coroutine','setmetatable','getmetatable','rawget','rawset','warn','print','debug'})do if e[name]==nil then e[name]=getfenv()[name]end end
 e.getfenv=function()return e end;e.loadstring=function(source,name)return luau.load(source,{debugName=name,environment=e})end
 e.game.IsLoaded=function()return true end;e.tick=function()return 1700000000+e.os.clock()end
 e._G.WinterSoulConfig={Mode=kind=='Kit'and'kit'or'gravity',Images={Rain='rbxassetid://1',Room='rbxassetid://2',Night='rbxassetid://3',HomePortrait='rbxassetid://4',Snowflake='rbxassetid://5'}}
 e.game.HttpGet=function(_,url)local path=assert(url:match('/'..release..'/(.+)$'));return assert(sources[path],'Uncached test source: '..path)end
 local function obj(class,name,parent)local x=e.Instance.new(class,parent);x.Name=name;return x end
 local p=rt.Services.Players.LocalPlayer;local flags=kind=='Kit'and{['AutoBounty/Auto bounty']=true,['AutoBounty/Join team']='Marines'}or{['AutoBountyGravity/Gravity bounty']=true,['AutoBountyGravity/Gravity join team']='Marines'}
 local page=kind=='Kit'and'Auto Bounty kit'or'Auto Bounty Gravity';local pages={};for flag in pairs(flags)do pages[flag]=page end
 rt.Files['WinterSoul/config-'..p.UserId..'-'..e.game.GameId..'.json']=rt.Services.HttpService:JSONEncode({Version=1,UserId=p.UserId,GameId=e.game.GameId,Flags=flags,Pages=pages,StartupAnimationEnabled=false,EffectsVersion=1})
 local bag=obj('Backpack','Backpack',p);local rs=rt.Services.ReplicatedStorage
 local remotes=obj('Folder','Remotes',rs);local comm=obj('RemoteFunction','CommF_',remotes);local incoming=obj('RemoteEvent','CommE',remotes)
 incoming.OnClientEvent=obj('BindableEvent','Events').Event;incoming.FireServer=function()end
 local enemy=obj('Player','Enemy',rt.Services.Players);enemy.UserId=456;enemy.DisplayName='Enemy';enemy.Team={Name='Pirates'}
 enemy.Character=obj('Model','EnemyCharacter',rt.Services.Workspace)
 local er=obj('Part','HumanoidRootPart',enemy.Character);er.CFrame=e.CFrame.new(2000,40,0);er.AssemblyLinearVelocity=e.Vector3.zero
 local eh=obj('Humanoid','Humanoid',enemy.Character);eh.Health=12000;eh.MaxHealth=12000
 local ed=obj('Folder','Data',enemy);obj('IntValue','Level',ed).Value=2800
 local es=obj('Folder','leaderstats',enemy);local bounty=obj('IntValue','Bounty/Honor',es);bounty.Value=3000000
 local isa=bounty.IsA;bounty.IsA=function(self,c)return c=='ValueBase'or isa(self,c)end
 rt.Services.Players.GetPlayers=function()return {p,enemy}end;rt.Services.Players.GetPlayerByUserId=function(_,id)return id==456 and enemy or p end
 local teams,clicks=0,0
 rt.Services.Workspace.CurrentCamera.CFrame=e.CFrame.new(0,45,20)
 e.game:GetService('VirtualInputManager').SendKeyEvent=function(_,down)if down then clicks+=1 end end
 comm.InvokeServer=function(_,name,team)
  if name~='SetTeam'then return end
  assert(team=='Marines');teams+=1;e.task.wait(.3);p.Team={Name=team}
  local char=obj('Model','Character',rt.Services.Workspace);p.Character=char
  local root=obj('Part','HumanoidRootPart',char);root.CFrame=e.CFrame.new(0,40,0);root.AssemblyLinearVelocity=e.Vector3.zero
  local hum=obj('Humanoid','Humanoid',char);hum.Health=12000;hum.MaxHealth=12000;hum.Sit=false
  hum.GetState=function()return e.Enum.HumanoidStateType.Running end;hum.ChangeState=function()end;hum.GetStateEnabled=function()return true end;hum.SetStateEnabled=function()end
  hum.EquipTool=function(_,tool)for _,t in ipairs(char:GetChildren())do if t:IsA('Tool')then t.Parent=bag end end;tool.Parent=char end
  local d=obj('Folder','Data',p);obj('StringValue','DevilFruit',d).Value=kind=='Kit'and'Kitsune'or'Gravity'
  local fruit=obj('Tool',kind=='Kit'and'Kitsune-Kitsune'or'Gravity-Gravity',bag);fruit.ToolTip='Blox Fruit'
  local click=obj('RemoteEvent','LeftClickRemote',fruit);click.FireServer=function()clicks+=1 end
  local main=obj('ScreenGui','Main',p:FindFirstChildOfClass('PlayerGui'));local skills=obj('Frame','Skills',main)
  if kind=='Gravity'then
   local flight=obj('BoolValue','InFlight',fruit);flight.Value=false;obj('IntValue','Level',fruit).Value=50
   local native=obj('RemoteFunction','',hum);native.InvokeServer=function(_,key,start,goal)
    if start==true then root.CFrame=goal;flight.Value=true else flight.Value=false end
   end
   local melee=obj('Tool','Sanguine Art',bag);melee.ToolTip='Melee';melee.Activate=function()clicks+=1 end
   for _,tool in ipairs({fruit,melee})do local panel=obj('Frame',tool.Name,skills)
    for _,key in ipairs({'F','Z','X','C'})do local row=obj('Frame',key,panel);local cooldown=obj('Frame','Cooldown',row);cooldown.Visible=false;cooldown.Size=e.UDim2.new()end
   end
  end
 end
 local w=rt:Run(loader)
 assert(not p.Team and w.MonodyRuntime.Startup and not w.ConfigReady)
 for _=1,100 do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05);rt.Services.RunService.Stepped:Fire(0,.05)end
 local path=kind=='Kit'and'modules/supplied/bounty.lua'or'modules/supplied/gravity_bounty.lua'
 local record=w.MonodyRuntime.Modules[path]

 assert(w.ConfigReady and teams==1 and p.Team.Name=='Marines','Saved mode must choose its saved team before profile activation')
 assert(record and(kind=='Kit'and record.Value.State.Running or kind=='Gravity'and record.Value.Engine.Running),'Saved '..kind..' must run automatically after spawning: '..tostring(record and record.Value.State and record.Value.State.Running)..' / '..tostring(record and record.Value.Engine and record.Value.Engine.Status)..' / '..tostring(w.ConfigError)..' / '..tostring(w:ResolveControl(kind=='Kit'and'Auto bounty'or'Gravity bounty'):Get()))
 if kind=='Gravity'then assert(record.Value.Engine.Requests>0,'Resumed Gravity must reach its combat loop')else assert(clicks>0,'Resumed Kit must send its original fruit M1')end
 w:Destroy()
end
print('PASS full Loader saved Kit/Gravity profile -> automatic saved-team selection -> spawn -> resumed combat')
