local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local warnings={};e.warn=function(s)warnings[#warnings+1]=tostring(s)end
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local players=rt.Services.Players;local player=players.LocalPlayer;local world=rt.Services.Workspace
local function character(p,pos)
 local char=obj('Model',p.Name,world);p.Character=char
 local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.MaxHealth=100
 local root=obj('Part','HumanoidRootPart',char);root.Position=pos;root.CFrame=e.CFrame.new(pos);root.CanCollide=true;root.AssemblyLinearVelocity=e.Vector3.new(2,0,0)
 return char,root,hum
end
local char,root=character(player,e.Vector3.zero)
local other=obj('Player','Target',players);other.UserId=456
local target,tr,th=character(other,e.Vector3.new(15,0,0))
players.GetPlayers=function()return {player,other}end
local function count(signal)local n=0;for _,c in ipairs(signal.Listeners)do if c[1].Connected then n+=1 end end;return n end
world.CurrentCamera.CFrame=e.CFrame.new()
local effect=obj('ModuleScript','Effect',rt.Services.ReplicatedStorage)
local util=obj('ModuleScript','Util',rt.Services.ReplicatedStorage)
local calls={};e.require=function(module)
 if module==effect then return {new=function(name)return {play=function(_,data)calls[#calls+1]={Name=name,Data=data}end}end}end
 if module==util then return {MasterClock={GetTime=function()return 12345 end}}end
 error('Unexpected game module')
end
local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'));local bridge
local w=rt:Run(fs.readFile('Monody.lua'))(rt:Run(fs.readFile('WinterSoul.lua')),{Rain='rain',Room='room',Night='night'},catalog,function(window)
 bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(window,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
 return bridge
end);e.advance(3.2)
assert(next(bridge.Modules)==nil,'New features must remain lazy')
local pvp;for _,tab in ipairs(catalog)do if tab.Id=='PvP'then pvp=tab end;for _,item in ipairs(tab.Controls)do assert(item.Name~='V4 visual HUD')end end
assert(pvp.Controls[1].Name=='NPC Magnet'and pvp.Controls[2].Name=='Pulse tracker')
local toggle=w:ResolveControl('Pulse tracker');toggle:Set(true)
local pulse=bridge.Modules['modules/pvp/pulse_tracker.lua'].Value
local signal=rt.Services.RunService.Stepped
assert(pulse.Enabled and pulse.Following and count(signal)==1)
signal:Fire();assert(pulse.Target==other and not root.CanCollide and root.CFrame==tr.CFrame*e.CFrame.new(0,0,3.5))
e.advance(.39);assert(pulse.Following);e.advance(.01)
assert(not pulse.Following and count(signal)==0 and root.CanCollide,'Release at exactly 0.4 seconds must restore collision')
local stoppedAt=root.CFrame;tr.CFrame=e.CFrame.new(30,0,0);signal:Fire();assert(root.CFrame==stoppedAt)
e.advance(.4);assert(pulse.Following and count(signal)==1);signal:Fire();assert(root.CFrame~=stoppedAt)
local widget=w.Widgets.PulseTracker;assert(widget and widget.Pill.Parent==w.Gui and widget.Enabled)
widget.Pill.Activated:Fire();assert(not pulse.Enabled and not toggle:Get()and root.CanCollide and count(signal)==0)
e.advance(1.6);assert(not pulse.Following,'Cancelled phases must never restart')
widget.Pill.Activated:Fire();signal:Fire();assert(pulse.Enabled and toggle:Get())
bridge.Globals.PlayerBlacklist={[other.UserId]=true};signal:Fire();assert(not pulse.Target and root.CanCollide)
bridge.Globals.PlayerBlacklist={};e.advance(.21);signal:Fire();assert(pulse.Target==other)
e.advance(.19);assert(not pulse.Following);widget.Pill.Activated:Fire();e.advance(.8);assert(not pulse.Enabled and count(signal)==0)
toggle:Set(true);signal:Fire();player.CharacterRemoving:Fire(char);assert(root.CanCollide and count(signal)==0)
local newChar,newRoot=character(player,e.Vector3.zero);root=newRoot
e.advance(.81);signal:Fire();assert(pulse.Following and not root.CanCollide)
toggle:Set(false);root.CanCollide=false;toggle:Set(true);signal:Fire();e.advance(.4);assert(not root.CanCollide,'Pre-existing noclip must be retained')
toggle:Set(false);root.CanCollide=true
local normal=bridge:Load('modules/pvp/tracker.lua');normal.SetEnabled(true);w.Widgets.Tracker.Pill.Activated:Fire();signal:Fire();assert(normal.StickEnabled and not root.CanCollide)
toggle:Set(true);assert(not normal.Enabled and not normal.StickEnabled and not w.Widgets.Tracker);signal:Fire();assert(pulse.Enabled)
normal.SetEnabled(true);w.Widgets.Tracker.Pill.Activated:Fire();assert(not pulse.Enabled and not toggle:Get());signal:Fire();normal.SetEnabled(false);assert(root.CanCollide and count(signal)==0)
toggle:Set(true)
for _=1,120 do signal:Fire();e.advance(.4)end
assert(w.Widgets.PulseTracker==widget and count(signal)<=1)
assert(#bridge.Modules['modules/pvp/pulse_tracker.lua'].Scope.Connections<66,'Phase subscriptions must stay bounded')
toggle:Set(false)
print('PASS exact pulse timing, external toggle, lock/blacklist, collision, respawn, tracker handoff and bounded ownership')
local selection=w:ResolveControl('Fruit skill preview');local play=w:ResolveControl('Play fruit skill visual')
local expected={['Flame eruption']='FlameEruption',['Flame burst']='FlameExplosionMesh',['Ice burst']='IceRockExplosion',['Light arrow']='LightArrow',['Magma hound']='MagmaC'}
for name,native in pairs(expected)do
 selection:Set(name);play.Options.Callback();local call=calls[#calls];assert(call.Name==native)
 local data=call.Data
 if native=='FlameEruption'then assert(data.Position and data.Timestamp==12345 and data.Length==60 and data.Duration==.7)
 elseif native=='LightArrow'then assert(data.CFrame and data.TargetCFrame and data.Timestamp==12345 and math.abs((data.CFrame.Position-data.TargetCFrame.Position).Magnitude-60)<.001)
 elseif native=='MagmaC'then assert(data.Anchor.Parent==world and not data.Anchor.CanCollide and data.Anchor.Anchored and data.Duration==.6)
 else assert(data.CFrame and data.Scale==25)end
 local fruit=bridge.Modules['modules/visuals/fruit_skills.lua'].Value;assert(not pcall(fruit.Play),'Duplicate previews must be blocked')
 e.advance(3.01);if data.Anchor then assert(not data.Anchor.Parent)end
end
local fruit=bridge.Modules['modules/visuals/fruit_skills.lua'].Value
assert(not pcall(fruit.Select,'Invented effect'))
fruit.Select('Magma hound');fruit.Play();local anchor=calls[#calls].Data.Anchor;player.CharacterRemoving:Fire(newChar);assert(not anchor.Parent)
fruit.Select('Ice burst');fruit.Play();fruit.Reset();e.advance(4)
local v4=bridge:Load('modules/visuals/race_v4.lua');v4.SetHUD(true);v4.SetSound(false);v4.SetPermanent(true)
for _,o in ipairs(rt.Instances)do assert(o.Name~='ClientV4_AwakeningHUD','Removed V4 status overlay must never be created')end
v4.Reset()
print('PASS five native fruit payloads, exact clock/geometry, duplicate guard, anchor cleanup and removed V4 HUD')
w:Destroy();e.advance(10);assert(count(signal)==0 and rt:CountInputListeners()==0)
assert(#warnings==0,table.concat(warnings,'\n'))
print('PASS all new native controls dispatch and clean up without residual movement/input listeners')
