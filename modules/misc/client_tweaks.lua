-- Winter Soul client rendering profile. Event-driven and reversible.
local Players=game:GetService('Players')
local Workspace=game:GetService('Workspace')
local Lighting=game:GetService('Lighting')
local player=Players.LocalPlayer
local M={FFlags1Enabled=false,NoAnimEnabled=false,LastFlagResult={Supported=false,Requested=0,Accepted=0,Rejected=0,Verified=0}}
local snapshots,connections,pending={}, {}, {}
local version,queued,applying=0,false,false
local scanThread,flushThread
local savedFlags,previousCap={},nil
local function disconnect(list)
    for _,c in ipairs(list) do c:Disconnect() end;table.clear(list)
end
local function set(object,key,value)
    local ok,current=pcall(function() return object[key] end)
    if not ok or current==value then return end
    snapshots[object]=snapshots[object] or {}
    if not snapshots[object][key] then snapshots[object][key]={Before=current} end
    local entry=snapshots[object][key]
    local success=pcall(function() object[key]=value end)
    if success then entry.Applied=value end
end
local function protected(object)
    local node=object
    while node and node~=Workspace do
        if node:GetAttribute('WinterSoulOwned') then return true end
        if node:IsA('Model') and node:FindFirstChildOfClass('Humanoid') then return true end
        node=node.Parent
    end
    return false
end
local function optimize(object)
    if not object.Parent or protected(object) then return end
    if object:IsA('BasePart') then
        set(object,'Material',Enum.Material.SmoothPlastic);set(object,'Reflectance',0);set(object,'CastShadow',false)
    elseif object:IsA('Decal') or object:IsA('Texture') then set(object,'Transparency',1)
    elseif object:IsA('ParticleEmitter') or object:IsA('Trail') or object:IsA('Beam') or object:IsA('Smoke') or object:IsA('Fire') or object:IsA('Sparkles') then set(object,'Enabled',false) end
end
local function atmosphere()
    if applying or not M.FFlags1Enabled then return end;applying=true
    set(Lighting,'GlobalShadows',false)
    for _,effect in ipairs(Lighting:GetDescendants()) do
        if effect:GetAttribute('WinterSoulOwned') or effect.Name:find('WinterSoul',1,true) then continue end
        if effect:IsA('ColorCorrectionEffect') or effect:IsA('BlurEffect') or effect:IsA('BloomEffect') or effect:IsA('DepthOfFieldEffect') or effect:IsA('SunRaysEffect') then set(effect,'Enabled',false)
        elseif effect:IsA('Atmosphere') then set(effect,'Density',0);set(effect,'Haze',0);set(effect,'Glare',0) end
    end
    applying=false
end
local function flagRequests()
    local setter=type(setfflag)=='function' and setfflag
    local getter=type(getfflag)=='function' and getfflag
    local report={Supported=setter~=nil,Requested=0,Accepted=0,Rejected=0,Verified=0}
    if setter then
        for name,value in pairs({FFlagGlobalWindRendering='False',FIntFRMMinGrassDistance='0',FIntFRMMaxGrassDistance='0'}) do
            local oldOk,old=false,nil
            if getter then oldOk,old=pcall(getter,name) end
            local ok=pcall(setter,name,value);report.Requested+=1
            if ok then
                report.Accepted+=1
                if oldOk then savedFlags[name]={Before=old,Applied=value} end
                if getter then local readOk,read=pcall(getter,name);if readOk and tostring(read):lower()==value:lower() then report.Verified+=1 end end
            else report.Rejected+=1 end
        end
    end
    M.LastFlagResult=report
end
function M.SetFFlags1(enabled)
    enabled=enabled==true;if enabled==M.FFlags1Enabled then return end
    M.FFlags1Enabled=enabled;version+=1;local token=version
    if not enabled then
        disconnect(connections);queued=false;table.clear(pending)
        if scanThread then pcall(task.cancel,scanThread);scanThread=nil end
        if flushThread then pcall(task.cancel,flushThread);flushThread=nil end
        for object,properties in pairs(snapshots) do
            for property,record in pairs(properties) do pcall(function() if object[property]==record.Applied then object[property]=record.Before end end) end
        end
        table.clear(snapshots)
        if type(setfflag)=='function' then for name,record in pairs(savedFlags) do pcall(setfflag,name,tostring(record.Before)) end end
        table.clear(savedFlags)
        if M.LowEffectsEnabled then M.SetLowEffects(false);M.SetLowEffects(true)end
        if previousCap and type(setfpscap)=='function' then pcall(setfpscap,previousCap) end;previousCap=nil
        return
    end
    flagRequests()
    if type(setfpscap)=='function' then
        if type(getfpscap)=='function' then local ok,current=pcall(getfpscap);if ok then previousCap=tonumber(current) end end
        pcall(setfpscap,math.max(120,previousCap or 120))
    end
    atmosphere()
    local function flush()
        local count=0
        while M.FFlags1Enabled and version==token and next(pending) do
            local batch=pending;pending={}
            for object in pairs(batch) do
                if not M.FFlags1Enabled or version~=token then queued=false;return end
                optimize(object);count+=1;if count%200==0 then task.wait() end
            end
        end
        queued=false;flushThread=nil
    end
    connections[#connections+1]=Scope:Connect(Workspace.DescendantAdded,function(object)
        if object:GetAttribute('WinterSoulOwned') then return end
        pending[object]=true;if not queued then queued=true;flushThread=task.defer(flush) end
    end)
    connections[#connections+1]=Scope:Connect(Workspace.DescendantRemoving,function(object) snapshots[object]=nil;pending[object]=nil end)
    connections[#connections+1]=Scope:Connect(Lighting.DescendantAdded,atmosphere)
    connections[#connections+1]=Scope:Connect(Lighting:GetPropertyChangedSignal('GlobalShadows'),atmosphere)
    scanThread=task.spawn(function()
        local count=0
        for _,object in ipairs(Workspace:GetDescendants()) do
            if not M.FFlags1Enabled or version~=token then return end
            optimize(object);count+=1;if count%200==0 then task.wait() end
        end
    end)
end
function M.ApplyFastFFlags() M.SetFFlags1(true) end
local animConnections,charConnections={},{}
local keywords={'attack','slash','punch','m1','combo','hit','tool','ability','skill','kamehameha','bullet','gun','sword','melee','fruit','dash','airdash','step','dodge'}
local function attack(track)
    if track.Priority.Value>=Enum.AnimationPriority.Action.Value then return true end
    local name=track.Name:lower()
    for _,word in ipairs(keywords) do if name:find(word,1,true) then return true end end
    return false
end
function M.SetNoAnimations(enabled)
    enabled=enabled==true;if enabled==M.NoAnimEnabled then return end
    M.NoAnimEnabled=enabled;disconnect(animConnections);disconnect(charConnections)
    if not enabled then return end
    local animatorConnection,discovery
    local function bind(character)
        disconnect(charConnections)
        if animatorConnection then animatorConnection:Disconnect();animatorConnection=nil end
        if discovery then discovery:Disconnect();discovery=nil end
        local function discover()
            if not M.NoAnimEnabled or not character then return end
            local hum=character:FindFirstChildOfClass('Humanoid')
            local animator=hum and hum:FindFirstChildOfClass('Animator');if not animator then return end
            if discovery then discovery:Disconnect();discovery=nil end
            local function inspect(track) if M.NoAnimEnabled and not attack(track) then pcall(function() track:Stop(0) end) end end
            for _,track in ipairs(animator:GetPlayingAnimationTracks()) do inspect(track) end
            animatorConnection=Scope:Connect(animator.AnimationPlayed,function(track) task.defer(function() inspect(track) end) end)
            charConnections[#charConnections+1]=animatorConnection
        end
        if character then
            discovery=Scope:Connect(character.DescendantAdded,function() if not animatorConnection then discover() end end)
            charConnections[#charConnections+1]=discovery;discover()
        end
    end
    animConnections[#animConnections+1]=Scope:Connect(player.CharacterAdded,bind);bind(player.Character)
end
function M.ResetAll() M.SetFFlags1(false);M.SetNoAnimations(false) end
-- Explicit, reversible effects-only profile and honest custom-flag reporting.
local effectRecords,effectConnections={},{}
function M.SetLowEffects(value)
 value=value==true
 disconnect(effectConnections)
 if not value then
  for object,record in pairs(effectRecords)do
   pcall(function()
    if M.FFlags1Enabled then
     snapshots[object]=snapshots[object]or {};snapshots[object].Enabled=snapshots[object].Enabled or {Before=record,Applied=false}
    elseif object.Enabled==false then object.Enabled=record end
   end)
  end
  table.clear(effectRecords);M.LowEffectsEnabled=false;return
 end
 M.LowEffectsEnabled=true
 local function apply(object)
  if protected(object)or object.Name:find('WinterSoul',1,true)then return end
  if object:IsA('ParticleEmitter')or object:IsA('Trail')or object:IsA('Beam')or object:IsA('Smoke')or object:IsA('Fire')or object:IsA('Sparkles')or object:IsA('PostEffect')then
   pcall(function()if effectRecords[object]==nil then effectRecords[object]=object.Enabled end;object.Enabled=false end)
  end
 end
 for _,root in ipairs({Workspace,Lighting})do
  for _,object in ipairs(root:GetDescendants())do apply(object)end
  effectConnections[#effectConnections+1]=Scope:Connect(root.DescendantAdded,apply)
  effectConnections[#effectConnections+1]=Scope:Connect(root.DescendantRemoving,function(object)effectRecords[object]=nil end)
 end
end
function M.ApplyFlagJSON(text)
 assert(type(text)=='string'and #text<=32768,'Enter at most 32 KB of flag JSON.')
 local flags=game:GetService('HttpService'):JSONDecode(text)
 assert(type(flags)=='table','Expected a JSON object of flags.')
 local report={Supported=type(setfflag)=='function',Requested=0,Accepted=0,Rejected=0,Verified=0}
 for name,value in pairs(flags)do
  assert(type(name)=='string'and #name<=160 and name:match('^[%w_]+$'),'Invalid flag name.')
  assert(type(value)=='string'or type(value)=='number'or type(value)=='boolean','Flag values must be strings, numbers or booleans.')
 end
 for name,value in pairs(flags)do
  local textValue=tostring(value);report.Requested+=1
  if type(setfflag)~='function'then report.Rejected+=1;continue end
  local before,readable
  if type(getfflag)=='function'then readable,before=pcall(getfflag,name)end
  local ok=pcall(setfflag,name,textValue)
  if ok then
   report.Accepted+=1
   if readable then savedFlags[name]=savedFlags[name]or {Before=before};savedFlags[name].Applied=textValue end
   if type(getfflag)=='function'then local readOk,current=pcall(getfflag,name);if readOk and tostring(current):lower()==textValue:lower()then report.Verified+=1 end end
  else report.Rejected+=1 end
 end
 M.LastFlagResult=report;return report
end
function M.RestoreGraphics()
 M.SetLowEffects(false);M.SetFFlags1(false)
 if type(setfflag)=='function'then for name,record in pairs(savedFlags)do pcall(setfflag,name,tostring(record.Before))end end
 table.clear(savedFlags)
end
local destroyBeforeEffects=M.Destroy
function M.Destroy()M.RestoreGraphics();if destroyBeforeEffects then destroyBeforeEffects()end end

return M
