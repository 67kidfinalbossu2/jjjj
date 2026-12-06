-- Native controls for supplied modules. Gameplay algorithms stay in modules/supplied.
return function(runtime,window,config)
 local api={};local modules={};local movementOwner
 local function get(name)
  if not modules[name]then
   modules[name]=runtime:Load('modules/supplied/'..name..'.lua')
   local settings=modules[name].Config or modules[name].Settings or modules[name]
   for _,control in ipairs(window.Controls)do
    if control.Options and control.Options.FeatureOwner==name and control.Set then
     local key=control.Options.FeatureKey;local value=control:Get()
     if name=='bounty'then
      -- The original interface displayed the engine's loaded settings; defaults must not overwrite them.
      if settings[key]~=nil and type(settings[key])==type(value)then
       control:Set(settings[key],true);window:SyncFeatureState(control.Options.Name or control.Name,control:Get())
      end
     elseif name=='gravity_bounty'and settings.Categories[key]~=nil then modules[name].SetCategory(key,value)
     elseif settings[key]~=nil and type(settings[key])==type(value)then settings[key]=value end
    end
   end
  end
  return modules[name]
 end
 function api:RestoreGravityResume(config,stats)
  window:ResolveControl('Gravity bounty') -- build the page before initializing backend settings
  local m=get('gravity_bounty')
  if m.IsEnabled()then m.SetEnabled(false)end
  m.RestoreSession(config,stats)
  for _,control in ipairs(window.Controls)do
   if control.Options and control.Options.FeatureOwner=='gravity_bounty'and control.Set then
    local key=control.Options.FeatureKey
    local value=m.Settings[key];if m.Settings.Categories[key]~=nil then value=m.Settings.Categories[key]end
    if value~=nil and type(value)==type(control:Get())then control:Set(value,true);value=control:Get();if m.Settings.Categories[key]~=nil then m.SetCategory(key,value)else m.SetOption(key,value)end;window:SyncFeatureState(control.Options.Name or control.Name,value)end
   end
  end
 end
 local monitorVersions={}
 local function monitor(name,m,value)
  if name~='tiki'and name~='dungeon'then return end
  monitorVersions[name]=(monitorVersions[name]or 0)+1;local token=monitorVersions[name]
  window:LogAutomation(name,'INFO',value and 'Start requested.'or'Stopped.')
  if not value then return end
  local previous={};local lastReadError
  local function tick()
   if window.Destroyed or monitorVersions[name]~=token then return end
   local ok,state=pcall(function()
    if name=='dungeon'then return m.GetLogStatus()end
    local state=m.State or {}
    return {Running=m.Config and m.Config.Enabled,Phase=state.Phase,Target=state.Target and state.Target.Name or 'None',Recovery=state.RecoveryStatus,Error=state.LastError,BossDefeats=state.BossDefeats,Webhook=state.WebhookStatus,V4=state.V4Status}
   end)
   if ok then
    for _,key in ipairs({'Phase','Room','Target','Recovering','Recovery','BossDefeats','Webhook','V4','Error'})do
     local current=state[key]
     if current~=nil and current~=previous[key]then
      if not(key=='Error'and(current==''or current=='None'))then window:LogAutomation(name,key=='Error'and'ERROR'or'INFO',key..': '..tostring(current))end
      previous[key]=current
     end
    end
    if state.Running==false then window:LogAutomation(name,'INFO','Stopped by the controller.');return end
   elseif tostring(state)~=lastReadError then lastReadError=tostring(state);window:LogAutomation(name,'ERROR','Status read: '..lastReadError)end
   window:_later(1,tick)
  end
  window:_later(1,tick)
 end
 local function enabled(name,value)
  if name=='farm'then local r=(runtime.Modules or{})['modules/farm/farm_controller.lua'];if r then r.Value.SetEnabled(value)end;return end
  if name=='kit_boat'then local record=runtime.Modules['modules/pvp/kit_boat.lua'];if record and not value then record.Value.Stop('Movement handed to another feature')end;return end
  if name=='dragon_fury'then local record=runtime.Modules['modules/pvp/dragon_fury.lua'];if record then record.Value.SetEnabled(value)end;return end
  local m=get(name)
  if name=='pain'then if value then m.Start()else m.Stop()end
  elseif name=='buddha'or name=='bounty'then if value then m.Start()else m.Stop()end
  else m.SetEnabled(value)end
  monitor(name,m,value)
 end
 local function posePanel()
  if not api.DragonList then
   local m=get('dragon_pose')
   api.DragonList=window:CreateFloatingList({Id='DragonPoses',Name='Dragon poses',Width=268,Height=448,Items=m.Names,Current=m.GetState().Pose,Callback=m.Select,Sliders={
    {Name='Size',Min=10,Max=500,Step=1,Get=function()return window:ResolveControl('Dragon pose size'):Get()end,Set=function(n)window:ResolveControl('Dragon pose size'):Set(n)end},
    {Name='Spin speed',Min=0,Max=5,Step=.1,Get=function()return window:ResolveControl('Dragon pose speed'):Get()end,Set=function(n)window:ResolveControl('Dragon pose speed'):Set(n)end},
   }})
  end
  return api.DragonList
 end
 local function stopOthers(name)
  local farm=(runtime.Modules or{})['modules/farm/farm_controller.lua'];if farm and farm.Value.Enabled and name~='farm'then farm.Value.SetEnabled(false)end
  local combo=(runtime.Modules or{})['modules/pvp/kit_boat.lua'];if combo and combo.Value.Active and name~='kit_boat'then combo.Value.Stop('Movement handed to '..name)end
  local boats=runtime.Modules and runtime.Modules['modules/pvp/boat_workflow.lua'];if boats and boats.Value.Active then boats.Value.Stop('Movement handed to '..name)end
  local fly=runtime.Modules and runtime.Modules['modules/mobility/movement_engine.lua']
  if fly then fly.Value.SetFly(false);local c=window:ResolveControl('Fly');if c then c:Set(false,true)end end
  local fury=runtime.Modules and runtime.Modules['modules/pvp/dragon_fury.lua']
  if fury and name~='dragon_fury'then fury.Value.SetEnabled(false);local c=window:ResolveControl('Auto Dragon fury');if c then c:Set(false,true)end end
  for _,entry in ipairs({{'modules/pvp/pulse_tracker.lua','Pulse tracker'},{'modules/pvp/tracker.lua','Combat Tracker'}})do
   local record=(runtime.Modules or {})[entry[1]]
   if record then
    record.Value.SetEnabled(false)
    local c=window:ResolveControl(entry[2]);if c then c:Set(false,true)end
   end
  end
  if movementOwner and movementOwner~=name then
   enabled(movementOwner,false)
   for _,control in ipairs(window.Controls)do if control.Options and control.Options.FeatureOwner==movementOwner and control.Options.FeatureKey=='enabled' and control.Set then control:Set(false,true)end end
  end
  movementOwner=name
 end
 if runtime.Globals then runtime.Globals.WinterSoulClaimMovement=function(requester)
  local farm=(runtime.Modules or{})['modules/farm/farm_controller.lua'];if farm and requester~='farm'then farm.Value.SetEnabled(false)end
  local combo=(runtime.Modules or{})['modules/pvp/kit_boat.lua'];if combo and combo.Value.Active then combo.Value.Stop('Movement handed to another feature')end
  local boats=runtime.Modules and runtime.Modules['modules/pvp/boat_workflow.lua'];if boats and boats.Value.Active then boats.Value.Stop('Movement handed to another feature')end
  local fly=runtime.Modules and runtime.Modules['modules/mobility/movement_engine.lua']
  if fly then fly.Value.SetFly(false);local c=window:ResolveControl('Fly');if c then c:Set(false,true)end end
  local fury=runtime.Modules and runtime.Modules['modules/pvp/dragon_fury.lua']
  if fury then fury.Value.SetEnabled(false);local c=window:ResolveControl('Auto Dragon fury');if c then c:Set(false,true)end end
  if movementOwner and movementOwner~=requester then
   local previous=movementOwner;movementOwner=nil;enabled(previous,false)
   for _,control in ipairs(window.Controls)do if control.Options.FeatureOwner==previous and control.Options.FeatureKey=='enabled'then control:Set(false,true)end end
  end
 end end
 function api:Reset()
  movementOwner=nil
  for _,path in ipairs({'modules/farm/hub.lua','modules/farm/npc_aura.lua','modules/farm/farm_controller.lua','modules/utility/server_hop.lua','modules/utility/event_servers.lua','modules/pvp/kit_boat.lua','modules/pvp/boat_workflow.lua','modules/pvp/boat_push.lua','modules/pvp/dragon_fury.lua','modules/pvp/race_v4.lua','modules/visuals/equipment_visibility.lua'})do
   local record=runtime.Modules and runtime.Modules[path];if record and record.Value.Destroy then pcall(record.Value.Stop or record.Value.Destroy)end
  end
  for name,m in pairs(modules)do
   if name=='bounty'or name=='buddha'or name=='pain'then if m.Stop then pcall(m.Stop)end
   elseif m.SetEnabled then pcall(m.SetEnabled,false)end
  end
  for _,panel in pairs({self.DragonTargets,self.DragonList})do if panel then panel:SetVisible(false)end end
 end
 function api:Invoke(tab,item,value)
  local f,key=item.Feature,item.Key
  if f=='kit_boat'then
   local m=runtime:Load('modules/pvp/kit_boat.lua')
   if key=='use_boat'then m.SetBoatEnabled(value)
   elseif key=='boat'then m.PreferredBoat=value
   elseif key=='start'then
    local k=get('bounty');local b=runtime:Load('modules/pvp/boat_workflow.lua')
    if m.Active then m.Stop('Restart requested')end
    m.Configure(k,b);local ok,why=m.CanStart();assert(ok,why)
    if runtime.Globals.WinterSoulClaimMovement then runtime.Globals.WinterSoulClaimMovement()end
    stopOthers('kit_boat')
    m.OnStatus=function(text)if not window.Destroyed then window:LogAutomation('boats','INFO',text)end end
    m.OnStopped=function(text)if movementOwner=='kit_boat'then movementOwner=nil end;if not window.Destroyed then window:Notify('Kit bounty + boat',text)end end
    m.Start();window:Notify('Kit bounty + boat',m.Status)
   elseif key=='stop'then m.Stop()
   elseif key=='status'then window:Notify('Kit bounty + boat',m.Status..' · Extractions: '..m.Extractions)end
   return
  end
  if f=='farm_hub'then
   if value==true and key:match('_enabled$')or key=='raid_lobby'or key=='summon_raid'then
    if runtime.Globals.WinterSoulClaimMovement then runtime.Globals.WinterSoulClaimMovement('farm')end;stopOthers('farm')
   end
   return runtime:Load('modules/farm/hub.lua').Dispatch(tab.Id,key,value,window)
  end
  if f=='npc_aura'then
   local m=runtime:Load('modules/farm/npc_aura.lua')
   local owner=key:match('^(.-)_fruit$')or key
   if value and not window.ConfigLoading and(owner=='farm'or owner=='tiki'or owner=='dungeon')then
    local fruit=key:match('_fruit$')~=nil;local names={farm='Farm',tiki='Tiki',dungeon='Dungeon'}
    local weapon=window:ResolveControl(names[owner]..' weapon');if weapon then weapon:Set(fruit and'Blox Fruit'or'Gun')end
    local other=window:ResolveControl(names[owner]..(fruit and' gun aura'or' fruit fast attack'))
    if other then other:Set(false)end;m.Set(fruit and owner or(owner..'_fruit'),false)
   end
   return m.Set(key,value)
  end
  if f=='general_hop'then return runtime:Load('modules/utility/server_hop.lua').Dispatch(key,value,window)end
  if f=='hop_search'then return runtime:Load('modules/utility/event_servers.lua').Dispatch(key,value,window)end
  if f=='farm'then
   local m=runtime:Load('modules/farm/farm_controller.lua')
   if key=='enabled'and value then if runtime.Globals.WinterSoulClaimMovement then runtime.Globals.WinterSoulClaimMovement('farm')end;stopOthers('farm')end
   m.Dispatch(key,value,window);return
  end
  if f=='race_v4'then runtime:Load('modules/pvp/race_v4.lua').SetEnabled(value);return end
  if f=='equipment_visibility'then runtime:Load('modules/visuals/equipment_visibility.lua').Set(key,value);return end
  if f=='dragon_fury'then
   local m=runtime:Load('modules/pvp/dragon_fury.lua')
   if key=='enabled'then
    if value then
     local ok,why=m.CanStart();assert(ok,why)
     if runtime.Globals.WinterSoulClaimMovement then runtime.Globals.WinterSoulClaimMovement()end
     stopOthers('dragon_fury')
     local fly=runtime.Modules['modules/mobility/movement_engine.lua'];if fly then fly.Value.SetFly(false);local c=window:ResolveControl('Fly');if c then c:Set(false,true)end end
    end
    m.OnStopped=function(message)local c=window:ResolveControl('Auto Dragon fury');if c then c:Set(false,true)end;window:SyncFeatureState('Auto Dragon fury',false);window:Notify('Dragon fury',message)end
    m.SetEnabled(value)
   elseif key=='speed'then m.SetSpeed(value)
   elseif key=='aura'then m.SetAura(value)
   elseif key=='status'then window:Notify('Dragon fury',m.Status..' · NPC defeats: '..m.Kills..' · Attack requests: '..m.Requests)end
   return
  end
  if f=='dragon_pose'and key=='panel'then posePanel():SetVisible(true);return end
  if f=='boat_workflow'then
   local m=runtime:Load('modules/pvp/boat_workflow.lua')
   m.OnStatus=function(text)
    if window.Destroyed then return end
    window:LogAutomation('boats','INFO',text)
    if runtime.Globals.WinterSoulBoatStatus then runtime.Globals.WinterSoulBoatStatus(text)end
    if not m.Active then window:Notify('Boat run',text)end
   end
   if key=='type'then m.BoatType=value
   elseif key=='mode'then m.Mode=value
   elseif key=='start'or key=='auto'or key=='levi_test'then
    if key~='start'then window:ResolveControl('Boat route'):Set('Most populated safe zone');m.Mode='Most populated safe zone'end
    if key=='levi_test'then window:ResolveControl('Boat model'):Set('Beast Hunter');m.BoatType='Beast Hunter'end
    m.Target=window:ResolveControl('Boat target'):Get();m.Mode='Selected player'
    local ok,why=m.CanStart();assert(ok,why)
    if runtime.Globals.WinterSoulClaimMovement then runtime.Globals.WinterSoulClaimMovement()end
    m.Start();window:Notify('Boat workflow',m.Status)
   elseif key=='stop'then m.Stop()
   elseif key=='status'then window:Notify('Boat workflow',m.Status..' · Confirmed zone exits: '..m.Completed)end
   return
  end
  if f=='gravity'then
   local m=get('gravity')
   m.AttachControl(window:ResolveControl('Gravity TP'),function(v)window:SyncFeatureState('Gravity TP',v)end)
   local function island()
    local islands=runtime:Load('modules/utility/islands.lua')
    local sea=window:ResolveControl('Gravity sea'):Get()
    m.SetIsland(islands.Get(sea,window:ResolveControl('Gravity island'):Get()),window:ResolveControl('Gravity island'):Get())
   end
   if key=='status'then
    local s=m.GetStatus();window:Notify('Gravity TP',s.Phase..' · '..s.Mode..(s.Error and(' · '..s.Error)or''));return
   elseif key=='mode'then m.SetMode(value);if value=='Island'then island()end
   elseif key=='player'then
    m.SelectPlayer(value)
    if not window.ConfigLoading and value~='None'then window:ResolveControl('Gravity destination'):Set('Player')end
   elseif key=='sea'then
    local islands=runtime:Load('modules/utility/islands.lua');local names=islands.List(value)
    local c=window:ResolveControl('Gravity island');local current=c:Get()
    c:SetOptions(names,table.find(names,current)and current or names[1],true);island()
   elseif key=='island'then island();if not window.ConfigLoading then window:ResolveControl('Gravity destination'):Set('Island')end
   elseif key=='enabled'then
    if value then if m.CanStart then local ok,reason=m.CanStart();assert(ok,reason)end;stopOthers('gravity')end
    m.SetEnabled(value)
   end
   return
  end
  if f=='boat_push'then
   if key=='target'or key=='power'then return end
   local m=runtime:Load('modules/pvp/boat_push.lua')
   if key=='stop'then m.Stop();return end
   local name=window:ResolveControl('Boat target'):Get();local ok,why=m.CanRun(name);assert(ok,why)
   if runtime.Globals.WinterSoulClaimMovement then runtime.Globals.WinterSoulClaimMovement()end
   window:Notify('Boat contact',m.Run(name,window:ResolveControl('Boat push power'):Get()));return
  end
  if f=='developers'then return runtime:RunDeveloper(key)end
  if f=='widget_style'then window:SetWidgetStyle(key,value);return end
  if f=='gravity_bounty'then
   local m=get(f)
   m.AttachControl(window:ResolveControl('Gravity bounty'),function(v)window:SyncFeatureState('Gravity bounty',v)end)
   if key=='enabled'then
    if value then local ok,why=m.CanStart();assert(ok,why);stopOthers(f)end
    m.SetEnabled(value)
   elseif key=='skip'then m.Skip()elseif key=='hop'then
    stopOthers(f);m.Hop()
   elseif key=='target'then m.SelectPlayer(value)
   elseif key=='status'then local s=m.GetStatus();window:Notify('Auto Bounty Gravity',s.Phase..' · '..s.Status..' · V4: '..tostring(s.V4 or'Off'))
   elseif key=='Sword'or key=='Gun'or key=='Melee'or key=='Fruit'then m.SetCategory(key,value)
   else m.SetOption(key,value)end
   return
  end
  if f=='controls_hud'then
   if key=='lock'then window.WidgetsLocked=value==true;runtime.Globals.DarlingX.LockWidgets=value==true;return end
   local m=runtime:Load('modules/ui/controls_hud.lua')
   if not self.HUDConnected then
    self.HUDConnected=true
    m.OnModeChanged=function(active)
     if window.Destroyed then return end
     local c=window:ResolveControl('Unlock Dragging (Edit Controls)');if c and c:Get()~=active then c:Set(active,true)end
     if active then self.HUDWasMinimized=window.Minimized==true;window:SetMinimized(true)
     elseif self.HUDWasMinimized~=nil then window:SetMinimized(self.HUDWasMinimized);self.HUDWasMinimized=nil end
    end
   end
   if key=='edit'then
    if value then assert(#m.GetButtons()>0,'No game skill or mobile controls are available yet. Equip a fruit or weapon and try again.')end
    m.SetEditMode(value)
   elseif key=='save'then m.SetEditMode(false)
   elseif key=='discard'then m.CancelEdit()
   elseif key=='reset'then m.ResetLayout()end
   return
  end
  if f=='streaming'then
   local m=runtime:Load('modules/utility/streaming_mode.lua')
   if key=='enabled'then m.SetEnabled(value)
   elseif key=='restore'then m.SetEnabled(false);window:ResolveControl('Streaming mode'):Set(false,true);window:SyncFeatureState('Streaming mode',false)
   elseif key=='status'then window:Notify('Streaming Mode',m.GetStatus())else m.SetOption(key,value)end;return
  end
  if f=='boats'then
   local m=runtime:Load('modules/visuals/boats.lua')
   local colors={White='FFFFFF',Red='FF3030',Blue='0055FF',Green='00CC66',Purple='AA44FF',Gold='F6CE67',Black='141414',Orange='FF9600'}
   if key=='detect'then window:Notify('Boat',m.Detect())elseif key=='scale'then m.SetScale(value)elseif key=='rainbow'then m.SetRainbow(value)
   elseif key=='color'or key=='preset'then m.SetColor(colors[value]or value);if key=='preset'then window:ResolveControl('Boat color hex'):Set(colors[value],true)end;local c=window:ResolveControl('Rainbow boat');if c then c:Set(false,true)end
   elseif key=='apply'then m.Apply()elseif key=='material'then m.SetMaterial(value)elseif key=='reset_size'then m.ResetSize();window:ResolveControl('Boat size'):Set(1,true)
   elseif key=='reset_color'then m.ResetColor();window:ResolveControl('Rainbow boat'):Set(false,true)
   elseif key=='reset'then m.Reset();window:ResolveControl('Boat size'):Set(1,true);window:ResolveControl('Rainbow boat'):Set(false,true)end;return
  end
  if f=='dragon_visual'then local m=runtime:Load('modules/visuals/dragon_m1.lua');if key=='play'then m.Play()else m.Reset()end;return end
  if f=='fruit_visual'then local m=runtime:Load('modules/visuals/fruit_skills.lua');if key=='select'then m.Select(value)elseif key=='duration'then m.SetDuration(value)elseif key=='scale'then m.SetScale(value)elseif key=='stop'then m.Reset()else m.Play()end;return end
  if f=='pulse_tracker'then local m=runtime:Load('modules/pvp/pulse_tracker.lua');m.AttachControl(window:ResolveControl('Pulse tracker'));if key=='interval'then m.SetInterval(value)else m.SetEnabled(value)end;return end
  if f=='npc_magnet'then runtime:Load('modules/combat/npc_magnet.lua').SetEnabled(value);return end
  if f=='esp_options'then
   if key=='status'then window:Notify('ESP coverage',runtime:Load('modules/esp/esp_pvp.lua').GetStatus());return end
   if key=='Style'and(value=='Overhead Billboard'or value=='Overhead labels'or value=='Minimal tags')then value='Labels'end
   local m=runtime:Load('modules/esp/esp_pvp.lua')
   local function apply(k,v)
    if k=='enabled'then m.toggle(v)
    elseif k=='DepthMode'then m.DepthMode=v=='Occluded'and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
    elseif k=='ChamsColor'or k=='TracerColor'then m[k]=THEMES[v]or Color3.new(1,1,1)
    else m[k]=v end
   end
   if not self.ESPInitialized then
    self.ESPInitialized=true
    for _,c in ipairs(window.Controls)do
     if c.Options.FeatureOwner=='esp_options'and c.Options.FeatureKey~='enabled'and c.Get then apply(c.Options.FeatureKey,c:Get())end
    end
   end
   apply(key,value);return
  end
  if f=='world_esp'then runtime:Load('modules/esp/world_esp.lua').Set(key,value);return end
  if f=='shop'then window:Notify('Shop',runtime:Load('modules/utility/shop.lua').Run(key));return end
  if f=='fruit_original'then
   if key=='remember'then runtime:FruitPreferences().SetRemember(value);return end
   assert(key=='storage'or key=='gacha','Unknown fruit tool')
   return runtime:Load('modules/supplied/fruit_'..key..'.lua').Open()
  end
  if f=='dragon'and key=='panel'then
   if value and not self.DragonTargets then
    local players=game:GetService('Players')
    local selected=window:ResolveControl('Dragon selected player')
    local function choices(excluded)
     local values={'None'}
     for _,player in ipairs(players:GetPlayers())do if player~=players.LocalPlayer and player~=excluded then values[#values+1]=player.Name end end
     table.sort(values,function(a,b)if a=='None'then return true elseif b=='None'then return false end;return a:lower()<b:lower()end)
     return values
    end
    self.DragonTargets=window:CreateFloatingList({Id='DragonTargets',Name='Dragon target',Items=choices(),Current=selected:Get(),Callback=function(name)
     selected:Set(name)
    end,OnClose=function()
     local control=window:ResolveControl('Dragon target');if control then control:Set(false)end
    end})
    local function refresh(excluded)
     local values=choices(excluded);local current=selected:Get()
     if not table.find(values,current)then selected:Set('None');current='None'end
     self.DragonTargets:SetItems(values,current)
    end
    window:_connect(players.PlayerAdded,function()refresh()end)
    window:_connect(players.PlayerRemoving,refresh)
   end
   if self.DragonTargets then self.DragonTargets:SetVisible(value)end
   return
  end
  if f=='soru'then
   if key=='step'then local m=runtime:Load('modules/soru/soru_controller.lua');local ok=m.Step();if not ok then window:Notify('Flashstep',m.GetDiagnostics().Error or'Native Soru unavailable')end;return ok end
   if key=='status'then local d=runtime:Load('modules/soru/soru_controller.lua').GetDiagnostics();window:Notify('Flashstep',d.Path..' · '..(d.MovementObserved and 'movement observed'or 'movement not observed')..(d.Error and(' · '..d.Error)or ''));return end
   if key=='widget'then
    if not self.SoruWidget or self.SoruWidget.Destroyed then self.SoruWidget=window:CreateWidget({Id='Flashstep',Label='Flashstep',Type='Action',Callback=function()local m=runtime:Load('modules/soru/soru_controller.lua');if not m.Step()then window:Notify('Flashstep',m.GetDiagnostics().Error or'Native Soru unavailable')end end})end
    self.SoruWidget:SetVisible(value);return
   end
  end
  if f=='graphics'then
   local m=runtime:Load('modules/misc/client_tweaks.lua')
   if key=='animations'then m.SetNoAnimations(value)
   elseif key=='profile'then m.SetFFlags1(value)
   elseif key=='effects'then if m.SetLowEffects then m.SetLowEffects(value)else m.SetFFlags1(value)end
   elseif key=='restore'then m.RestoreGraphics();window:Notify('Graphics','Original graphics restored.')
   elseif key=='status'then local r=m.LastFlagResult or {};window:Notify('Graphics',string.format('Flag requests: %d accepted, %d rejected, %d verified.',r.Accepted or 0,r.Rejected or 0,r.Verified or 0))end
   return
  end
  if key=='enabled'then
   if value and f=='bounty'then
    local data=game:GetService('Players').LocalPlayer:FindFirstChild('Data');local fruit=data and data:FindFirstChild('DevilFruit')
    assert(fruit and tostring(fruit.Value):lower():find('kitsune',1,true),'Auto Bounty currently requires Kitsune.')
   elseif value and f=='tiki'then local m=get(f);if m.CanStart then local ok,reason=m.CanStart();assert(ok,reason)end end
   if value and(f=='bounty'or f=='tiki'or f=='dungeon')then stopOthers(f=='bounty'and'kit_boat'or f)end
   if value and f=='dragon_pose' and modules.dragon then modules.dragon.SetEnabled(false);for _,c in ipairs(window.Controls)do if c.Options.FeatureOwner=='dragon'and c.Options.FeatureKey=='enabled'then c:Set(false,true)end end end
   if value and f=='dragon' and modules.dragon_pose then modules.dragon_pose.SetEnabled(false);if self.DragonList then self.DragonList:SetVisible(false)end;for _,c in ipairs(window.Controls)do if c.Options.FeatureOwner=='dragon_pose'and c.Options.FeatureKey=='enabled'then c:Set(false,true)end end end
   if f=='bounty'then
    local m=get(f)
    if value then
     local fruit=game:GetService('Players').LocalPlayer:FindFirstChild('Data');fruit=fruit and fruit:FindFirstChild('DevilFruit')
     assert(fruit and tostring(fruit.Value):lower():find('kitsune',1,true),'Auto Bounty currently requires Kitsune.')
     local combo=runtime:Load('modules/pvp/kit_boat.lua');local boat=runtime:Load('modules/pvp/boat_workflow.lua')
     if combo.Active then combo.Stop('Restart requested')end
     combo.Configure(m,boat)
     local useBoat=window:ResolveControl('Use boat for safe-zone targets');combo.SetBoatEnabled(useBoat and useBoat:Get()or false)
     local hopControl=window:ResolveControl('Server hop');combo.SetServerHop(not hopControl or hopControl:Get())
     m.SetOption('AutoInstinct',true);m.SetOption('AutoBuso',true)
     local kenControl=window:ResolveControl('Auto Ken');if kenControl then kenControl:Set(true,true);window:SyncFeatureState('Auto Ken',true)end
     local boatControl=window:ResolveControl('Bounty boat');combo.PreferredBoat=boatControl and boatControl:Get()or'Dinghy'
     combo.OnStatus=function(text,phase)if not window.Destroyed then local warning=phase=='Retry'or phase=='Recovery'or phase=='Fallback';window:LogAutomation('bounty',warning and'WARN'or'INFO',phase..' · '..text)end end
     combo.OnStopped=function(text)
      if movementOwner=='kit_boat'then movementOwner=nil end
      if not window.Destroyed then local c=window:ResolveControl('Auto bounty');if c then c:Set(false,true)end;window:SyncFeatureState('Auto bounty',false);window:Notify('Bounty',text)end
     end
     combo.Start()
    else local record=(runtime.Modules or{})['modules/pvp/kit_boat.lua'];if record and record.Value.Active then record.Value.Stop()end;m.Stop()end
   else enabled(f,value)end
   if f=='dragon_pose'then
    if value then posePanel()end
    if self.DragonList then self.DragonList:SetVisible(value)end
   end
   return
  end
  local m=get(f)
  if f=='dragon_pose'then if key=='pose'then m.Select(value)elseif key=='size'then m.SetSize(value)elseif key=='speed'then m.SetSpeed(value)end;if self.DragonList and self.DragonList.RefreshSliders then self.DragonList:RefreshSliders()end
  elseif f=='dragon'then if key=='target'then m.Select(value)elseif key=='m1'then m.FireM1()elseif key=='z'then m.FireZ()elseif key=='stealth'then m.SetStealth(value)elseif key=='hold'then m.SetHold(value)end
  elseif f=='gravity'then assert(type(m.Config[key])==type(value),'Invalid Gravity setting');m.Config[key]=value
  elseif f=='pain'then m[key]=value
  elseif f=='bounty'then
   if key=='ken_off'then m.DisableKen();window:ResolveControl('Auto Ken'):Set(false,true)elseif key=='skip'then m.Skip()elseif key=='hop'then m.Hop()elseif key=='report'then local ok,msg=m.SendReport();window:Notify('Bounty',tostring(msg or ok))
   elseif key=='status'then local s=m.GetSession();window:Notify('Bounty',string.format('%s · net %s',m.State.Running and 'Running'or'Stopped',tostring(s.Net or s.NetChange or 0))..' · V4: '..tostring(m.State.V4Status or'Off'))
   elseif key=='Team'then m.SetTeam(value)
   elseif key=='AutoServerHop'then local r=(runtime.Modules or{})['modules/pvp/kit_boat.lua'];if r and r.Value.Active then r.Value.SetServerHop(value)else m.SetOption(key,value)end
   else m.SetOption(key,value)end
  elseif f=='tiki'then
   if key=='AutoV4'then m.SetAutoV4(value)
   elseif key=='weapon'then m.SetWeapon(value)
   elseif key=='status'then window:Notify('Tiki Kaitun',m:GetStats())
   elseif key=='diagnostics'then window:Notify('Arena',game:GetService('HttpService'):JSONEncode(m:GetBreakableDiagnostics()):sub(1,400))
   elseif key=='save'then local ok,msg=m.SaveWebhook(m.Config.WebhookURL,m.Config.WebhookIntervalMinutes);assert(ok,msg);m:SaveSettings()
   else assert(type(m.Config[key])==type(value),'Invalid Tiki setting');m.Config[key]=value end
  elseif f=='dungeon'then local methods={weapon='SetWeapon',height='SetHeight',void='SetVoid',boss='SetBossOnly',interval='SetInterval'};assert(methods[key],'Unknown Dungeon control');m[methods[key]](value)end
 end
 return api
end
