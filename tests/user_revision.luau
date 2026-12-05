local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local players=rt.Services.Players;local player=players.LocalPlayer
player.DisplayName='Winter Player'
e.game.IsLoaded=function()return true end
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local function character(p,position)
 local c=obj('Model',p.Name,rt.Services.Workspace);p.Character=c
 local h=obj('Humanoid','Humanoid',c);h.Health=100;h.MaxHealth=100;h.GetState=function()return e.Enum.HumanoidStateType.Running end;h.SetStateEnabled=function()end;h.ChangeState=function()end
 local root=obj('Part','HumanoidRootPart',c);root.Position=position;root.CFrame=e.CFrame.new(position);root.CanCollide=true
 h.EquipTool=function(_,tool)tool.Parent=c end
 return c,root,h
end
local char,root=character(player,e.Vector3.new(0,30,0));local backpack=obj('Backpack','Backpack',player);obj('Tool','Gravity-Gravity',backpack)
local target=obj('Player','Target',players);target.UserId=456;local targetChar,targetRoot=character(target,e.Vector3.new(2000,30,0))
players.GetPlayers=function()return {player,target}end
local camera=rt.Services.Workspace.CurrentCamera;camera.CFrame=e.CFrame.new()
camera.WorldToViewportPoint=function(_,pos)return e.Vector3.new(640+pos.X,360-pos.Y,10),true end
local input={};rt.Services.VirtualInputManager=e.Instance.new('VirtualInputManager');rt.Services.VirtualInputManager.SendKeyEvent=function(_,down,key)input[#input+1]={Down=down,Key=key,Time=e.os.clock()}end
local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'));local Soul=rt:Run(fs.readFile('WinterSoul.lua'))
local sources={}
for _,path in ipairs({'FeatureRuntime.lua','modules/pvp/extra_widgets.lua','modules/pvp/sanguine_boost.lua','modules/utility/islands.lua','modules/supplied/gravity.lua','modules/esp/esp_pvp.lua','modules/pvp/pulse_tracker.lua','factories/Music.lua','factories/PvP.lua','ScriptCatalog.lua','modules/esp/world_esp.lua','modules/supplied/pain.lua'})do sources[path]=fs.readFile(path)end
local function create()
 local bridge;local w=rt:Run(fs.readFile('Monody.lua'))(Soul,{},catalog,function(window)
  bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(window,{Folder='.',Read=function(path)path=path:gsub('^%./','');return sources[path]or fs.readFile(path)end,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
  return bridge
 end);e.advance(3.2);return w,bridge
end
local w,bridge=create()
assert(w.Profile:FindFirstChild('DisplayName').Text=='WINTER PLAYER')
assert(w.PageMap.Home.Scroll:FindFirstChild('Account'):FindFirstChild('Username').Text=='Winter Player')
for _,tab in ipairs(catalog)do for _,item in ipairs(tab.Controls)do assert(item.Feature=='race_v4'or((item.Feature=='tiki'or item.Feature=='bounty'or item.Feature=='gravity_bounty')and item.Key=='AutoV4')or(not item.Name:lower():find('v4',1,true)and item.Feature~='v4_visual'))end end
assert(not fs.isFile('modules/visuals/race_v4.lua'))
local gravity=w:ResolveControl('Gravity TP');require('./gravity_fixture')(e,backpack:FindFirstChild('Gravity-Gravity'),char:FindFirstChildOfClass('Humanoid'),root);gravity:Set(true)
assert(gravity:Get()and w.Widgets.GravityTP.Type=='Toggle')
for _=1,12 do e.advance(.05);rt.Services.RunService.Heartbeat:Fire(.05)end
assert(gravity:Get(),'Native Gravity must remain On after arriving')
w.Widgets.GravityTP.Pill.Activated:Fire();assert(not gravity:Get())
assert(w.Widgets.GravityTP==nil)
local boost=w:ResolveControl('Sanguine Boost');boost:Set(true)
local boostWidget=w.Widgets.Sanguine;assert(boostWidget and boostWidget.Type=='Action'and boostWidget.Control==nil)
boostWidget.Pill.Activated:Fire()
assert(boost:Get()and boostWidget.Pill.Visible and root:FindFirstChildOfClass('LinearVelocity'),'Sanguine tap must boost without disabling its switch')
e.advance(.91);assert(not root:FindFirstChildOfClass('LinearVelocity'))
boostWidget.Pill.Activated:Fire();assert(boost:Get()and root:FindFirstChildOfClass('LinearVelocity'))
boost:Set(false);assert(not boostWidget.Pill.Visible);e.advance(.91)

w:ResolveControl('Tracker pulse interval'):Set(.1);local pulseControl=w:ResolveControl('Pulse tracker');pulseControl:Set(true)
local pulse=bridge.Modules['modules/pvp/pulse_tracker.lua'].Value;assert(pulse.Interval==.1)
e.advance(.101);assert(not pulse.Following);e.advance(.101);assert(pulse.Following);pulseControl:Set(false)
w:ResolveControl('Player Names'):Set(false);w:ResolveControl('Master ESP'):Set(true)
local esp=bridge.Modules['modules/esp/esp_pvp.lua'].Value;assert(esp.Enabled and not esp.Names,'Saved off choices must override module defaults before rendering')
local enemies=obj('Folder','Enemies',rt.Services.Workspace);local npc=obj('Model','Enemy',enemies);local nr=obj('Part','HumanoidRootPart',npc);nr.Position=root.Position;local nh=obj('Humanoid','Humanoid',npc);nh.Health=100
w:ResolveControl('NPC ESP'):Set(true);e.advance(.3)
local world=bridge.Modules['modules/esp/world_esp.lua'].Value;assert(world.Cache[npc]and world.Cache[npc].Highlight.Enabled,'World ESP must have a body outline, not just labels')
-- The UI and backend can disagree after legacy callbacks. Reset must reconcile both.
esp.Tracers=true;w:ResolveControl('Player Tracers'):Set(false,true)
assert(w:ResetConfiguration());assert(not esp.Enabled and not esp.Tracers and next(world.Cache)==nil)
for _,control in ipairs(w.Controls)do if control.Kind=='Toggle'and not control.Options.AppearancePreference then assert(not control:Get(),control.Options.Name)end end
local flash=w:ResolveControl('Flashstep button');assert(flash,'Native flashstep widget switch must resolve')
flash:Set(true);local firstWidget=w.Widgets.Flashstep;assert(firstWidget)
w:ResetConfiguration();flash:Set(true);assert(w.Widgets.Flashstep and w.Widgets.Flashstep~=firstWidget,'Reset widgets must recreate on activation')
flash:Set(false)
local writes=rt.Files['WinterSoul/config-123-2.json'];assert(writes)
w:ResolveControl('Gravity sea'):Set('Sea 2');w:ResolveControl('Gravity island'):Set('The Cafe')
assert(w:ResolveControl('Gravity destination'):Get()=='Island')
w:ResolveControl('Gravity player'):Set('Target');assert(w:ResolveControl('Gravity destination'):Get()=='Player')
w:ResolveControl('Gravity destination'):Set('Island')
w:ResolveControl('Floating toggle size'):Set(80);w:ResolveControl('Floating toggle shape'):Set('Rounded');assert(w:SaveConfig())
w:Destroy();e.advance(.3)
local again,restored=create();again:EnableAutoConfig();e.advance(.05)
assert(again:ResolveControl('Gravity sea'):Get()=='Sea 2'and again:ResolveControl('Gravity island'):Get()=='The Cafe')
assert(again:ResolveControl('Gravity destination'):Get()=='Island','Restoring player parameters must not overwrite the saved mode')
local restoredGravity=restored.Modules['modules/supplied/gravity.lua'].Value
assert(restoredGravity.GetStatus().Mode=='Island'and restoredGravity.GetStatus().Island=='Island: The Cafe')
assert(again.WidgetSize==80 and again.WidgetShape=='Rounded','HUD floating styles must restore before features turn on')
assert(not again:ResolveControl('Master ESP'):Get()and not again:ResolveControl('NPC ESP'):Get()and not again:ResolveControl('Pulse tracker'):Get())
local restoredESP=restored.Modules['modules/esp/esp_pvp.lua'];assert(not restoredESP or not restoredESP.Value.Enabled)
print('PASS persistent original Gravity, tracker interval, real reset, saved HUD styles and fresh-runtime off states')
local launches=0;e.loadstring=function(source)return function()assert(source=='external fixture');launches+=1 end end
e.game.HttpGet=function(_,url)assert(url:find('cokeboys_keyless.lua',1,true));return 'external fixture'end
again:SelectPage('Script Hub');assert(launches==0)
local hub=again.PageMap['Script Hub'];local button
for _,control in ipairs(again.Controls)do if control.Page==hub and control.Options.Name=='Cokeboys Keyless'then button=control end end
assert(button);button.Options.Callback();assert(launches==1 and again.ActivePage==hub)
again:SelectPage('Music');local music=restored:Music();local sound=music.Sound
sound.Pause=function(self)self.IsPlaying=false end;sound.Resume=function(self)self.IsPlaying=true end
sound.PlaybackLoudness=400;music.Play('123');rt.Services.RunService.Heartbeat:Fire(.1)
local visual=again.PageMap.Music.MusicVisualizer;assert(visual.Bars[1].Size.Y.Offset>2)
music.Pause();assert(visual.Bars[1].Size.Y.Offset==2);music.Resume();rt.Services.RunService.Heartbeat:Fire(.1);assert(visual.Bars[1].Size.Y.Offset>2)
again:SelectPage('Home');assert(visual.Bars[1].Size.Y.Offset==2)
again:Destroy();e.advance(5);assert(rt:CountInputListeners()==0)
print('PASS external Script Hub launch only on click and music bars during visible playback, pause/resume and cleanup')
