local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local rs=rt.Services.ReplicatedStorage
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local player=rt.Services.Players.LocalPlayer;local char=obj('Model','Character',rt.Services.Workspace);player.Character=char
local root=obj('Part','HumanoidRootPart',char);root.Position=e.Vector3.zero;root.CFrame=e.CFrame.new()
local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.MaxHealth=100;hum.SetStateEnabled=function()end;hum.GetState=function()return e.Enum.HumanoidStateType.Running end;hum.ChangeState=function()end
local seated=true;hum.GetStateEnabled=function(_,state)return seated end;hum.SetStateEnabled=function(_,state,v)if state==e.Enum.HumanoidStateType.Seated then seated=v end end
local remotes=obj('Folder','Remotes',rs);local comm=obj('RemoteEvent','CommE',remotes);local calls={};local v3Calls=0
comm.OnClientEvent=obj('BindableEvent','IncomingKen').Event
comm.FireServer=function(_,name,value)if name=='Ken'then calls[#calls+1]=value elseif name=='ActivateAbility'then v3Calls+=1 end end
local global=obj('ModuleScript','Global',rs);local manager={active=false}
manager.setActive=function(self,v)self.active=v end;e.require=function(m)if m==global then return {OM=manager}end;error('Optional fixture module unavailable')end
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}})
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
local bounty=bridge:Load('modules/supplied/bounty.lua');assert(not bounty.Settings.AutoInstinct and #calls==0);assert(seated,'Loading bounty while stopped must allow sitting')
bounty.SetOption('AutoInstinct',true);rt.Services.RunService.Heartbeat:Fire(.6);assert(#calls==0,'Opening the module or selecting Auto Ken while bounty is off must not enable Ken')
bounty.State.Running=true;bounty.SetOption('AntiSeat',true);assert(not seated,'Anti Seat should apply only during active farming');local before=#rt.Services.RunService.Heartbeat.Listeners
bounty.SetOption('AutoInstinct',true);local listeners=rt.Services.RunService.Heartbeat.Listeners;assert(#listeners>before)
listeners[#listeners][2](.6);assert(manager.active and calls[#calls]==true)
bounty.Stop();assert(seated,'Stopping bounty must restore sitting');bounty.SetOption('AntiSeat',true);assert(seated,'Idle config changes must not disable sitting');manager.active=false;local count=#calls
rt.Services.RunService.Heartbeat:Fire(.6);assert(#calls==count and not manager.active,'Stopping bounty must stop the Ken keeper')
manager.active=true;bounty.DisableKen();assert(not manager.active and calls[#calls]==false and not bounty.Settings.AutoInstinct)
bounty.State.Running=true;bounty.SetOption('AutoV3',true)
assert(not bounty.TryV3()and v3Calls==0,'Bounty V3 must stay off while idle')
char:SetAttribute('InCombat',true);assert(bounty.TryV3()and v3Calls==1)
assert(not bounty.TryV3()and v3Calls==1,'V3 requests must be bounded')
char:SetAttribute('InCombat',false);e.advance(2);assert(not bounty.TryV3()and v3Calls==1)
bounty.Stop()
local energy=obj('NumberValue','RaceEnergy',char);energy.Value=.5
local transformed=obj('BoolValue','RaceTransformed',char);transformed.Value=false
local events=obj('Folder','Events',rs);local activation=obj('BindableEvent','ActivateRaceV4',events)
local requests=0;activation.Event:Connect(function()requests+=1 end)
bounty.SetOption('AutoV4',true);rt.Services.RunService.Heartbeat:Fire(.6);assert(requests==0)
bounty.Start();rt.Services.RunService.Heartbeat:Fire(.6);assert(requests==0)
energy.Value=1;rt.Services.RunService.Heartbeat:Fire(.6);assert(requests==1)
transformed.Value=true;e.advance(2.1);rt.Services.RunService.Heartbeat:Fire(.6);assert(requests==1)
transformed.Value=false;bounty.Stop();rt.Services.RunService.Heartbeat:Fire(.6);assert(requests==1)
bridge:Destroy();w:Destroy();e.advance(5);assert(rt:CountInputListeners()==0)
print('PASS Kit V4 charge/transformation/stop, Anti Seat idle/start/stop restoration and Ken defaults off, no idle activation, running-only maintenance, stop and explicit disable')
