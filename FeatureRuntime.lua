-- Native controls for supplied modules. Gameplay algorithms stay in modules/supplied.
return function(runtime,window,config)
 local api={};local modules={};local movementOwner
 local function get(name)
  if not modules[name]then
   modules[name]=runtime:Load('modules/supplied/'..name..'.lua')
   local settings=modules[name].Config or modules[name].Settings or modules[name]
   for _,control in ipairs(window.Controls)do
    if control.Options and control.Options.FeatureOwner==name and control.Set then
     local key=control.Options.FeatureKey;local value=settings[key]
     if value~=nil and type(value)==type(control:Get())then control:Set(value,true)end
    end
   end
  end
  return modules[name]
 end
 local function enabled(name,value)
  local m=get(name)
  if name=='pain'then if value then m.Start()else m.Stop()end
  elseif name=='buddha'then if value then m.Start()else m.Stop()end
  else m.SetEnabled(value)end
 end
 local function stopOthers(name)
  if movementOwner and movementOwner~=name then
   enabled(movementOwner,false)
   for _,control in ipairs(window.Controls)do if control.Options and control.Options.FeatureOwner==movementOwner and control.Options.FeatureKey=='enabled' and control.Set then control:Set(false,true)end end
  end
  movementOwner=name
 end
 function api:Invoke(tab,item,value)
  local f,key=item.Feature,item.Key
  if f=='soru'then
   if key=='step'then return runtime:Load('modules/soru/soru_controller.lua').Step()end
   if key=='status'then local d=runtime:Load('modules/soru/soru_controller.lua').GetDiagnostics();window:Notify('Flashstep',d.Path..' · '..(d.MovementObserved and 'movement observed'or 'movement not observed')..(d.Error and(' · '..d.Error)or ''));return end
   if key=='widget'then
    if not self.SoruWidget then self.SoruWidget=window:CreateWidget({Id='Flashstep',Label='Flashstep',Type='Action',Callback=function()runtime:Load('modules/soru/soru_controller.lua').Step()end})end
    self.SoruWidget:SetVisible(value);return
   end
  end
  if f=='graphics'then
   local m=runtime:Load('modules/misc/client_tweaks.lua')
   if key=='profile'then m.SetFFlags1(value)
   elseif key=='effects'then if m.SetLowEffects then m.SetLowEffects(value)else m.SetFFlags1(value)end
   elseif key=='restore'then m.RestoreGraphics();window:Notify('Graphics','Original graphics restored.')
   elseif key=='status'then local r=m.LastFlagResult or {};window:Notify('Graphics',string.format('Flag requests: %d accepted, %d rejected, %d verified.',r.Accepted or 0,r.Rejected or 0,r.Verified or 0))end
   return
  end
  if key=='enabled'then
   if value and (f=='gravity'or f=='bounty'or f=='tiki'or f=='dungeon')then stopOthers(f)end
   if value and f=='dragon_pose' and modules.dragon then modules.dragon.SetEnabled(false);for _,c in ipairs(window.Controls)do if c.Options.FeatureOwner=='dragon'and c.Options.FeatureKey=='enabled'then c:Set(false,true)end end end
   if value and f=='dragon' and modules.dragon_pose then modules.dragon_pose.SetEnabled(false);if self.DragonList then self.DragonList:SetVisible(false)end;for _,c in ipairs(window.Controls)do if c.Options.FeatureOwner=='dragon_pose'and c.Options.FeatureKey=='enabled'then c:Set(false,true)end end end
   if f=='bounty'then
    local m=get(f)
    if value then
     local fruit=game:GetService('Players').LocalPlayer:FindFirstChild('Data');fruit=fruit and fruit:FindFirstChild('DevilFruit')
     assert(fruit and tostring(fruit.Value):lower():find('kitsune',1,true),'Auto Bounty currently requires Kitsune.')
     m.Start()
    else m.Stop()end
   else enabled(f,value)end
   if f=='dragon_pose'then
    if value and not self.DragonList then
     local m=get('dragon_pose')
     self.DragonList=window:CreateFloatingList({Id='DragonPoses',Name='Dragon poses',Items=m.Names,Current=m.Names[1],Callback=m.Select,OnClose=function()
      local control=window:ResolveControl('Dragon pose');if control then control:Set(false)end
     end})
    end
    if self.DragonList then self.DragonList:SetVisible(value)end
   end
   return
  end
  local m=get(f)
  if f=='dragon_pose'then if key=='pose'then m.Select(value)elseif key=='size'then m.SetSize(value)elseif key=='speed'then m.SetSpeed(value)end
  elseif f=='dragon'then if key=='target'then m.Select(value)elseif key=='m1'then m.FireM1()elseif key=='z'then m.FireZ()elseif key=='stealth'then m.SetStealth(value)elseif key=='hold'then m.SetHold(value)end
  elseif f=='gravity'then assert(type(m.Config[key])==type(value),'Invalid Gravity setting');m.Config[key]=value
  elseif f=='pain'then m[key]=value
  elseif f=='bounty'then
   if key=='skip'then m.Skip()elseif key=='hop'then m.Hop()elseif key=='report'then local ok,msg=m.SendReport();window:Notify('Bounty',tostring(msg or ok))
   elseif key=='status'then local s=m.GetSession();window:Notify('Bounty',string.format('%s · net %s',m.State.Running and 'Running'or'Stopped',tostring(s.Net or s.NetChange or 0)))
   elseif key=='Team'then m.SetTeam(value)else m.SetOption(key,value)end
  elseif f=='tiki'then
   if key=='weapon'then m.SetWeapon(value)
   elseif key=='status'then window:Notify('Tiki Kaitun',m:GetStats())
   elseif key=='diagnostics'then window:Notify('Arena',game:GetService('HttpService'):JSONEncode(m:GetBreakableDiagnostics()):sub(1,400))
   elseif key=='save'then local ok,msg=m.SaveWebhook(m.Config.WebhookURL,m.Config.WebhookIntervalMinutes);assert(ok,msg);m:SaveSettings()
   else assert(type(m.Config[key])==type(value),'Invalid Tiki setting');m.Config[key]=value end
  elseif f=='dungeon'then local methods={weapon='SetWeapon',height='SetHeight',v4='SetV4',void='SetVoid',boss='SetBossOnly',interval='SetInterval'};assert(methods[key],'Unknown Dungeon control');m[methods[key]](value)end
 end
 return api
end
