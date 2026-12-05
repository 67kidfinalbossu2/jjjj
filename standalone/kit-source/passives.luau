local v4Last = -math.huge
local v4AwaitingUntil,v4Character=0,nil
local function tryActivateV4()
if not Settings.AutoV4 then return false end
local now = tick()
if now - v4Last < .75 then return false end
local char = LocalPlayer.Character
if not char then return false end
local energy = char:FindFirstChild("RaceEnergy")
if not energy or (tonumber(energy.Value) or 0) < 1 then return false end
local trans = char:FindFirstChild("RaceTransformed")
if trans and trans.Value == true then return false end
v4Last = now
pcall(function() if CommE then CommE:FireServer("ActivateAwakening", true) end end)
if not CommE and UserInputService.TouchEnabled~=true then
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
if not STATE.Running or not Settings.AutoInstinct then return false end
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
local function busoActive(char)
local marker=char:FindFirstChild('HasBuso')
if char:GetAttribute('HasBuso')==true then return true end
if marker then return not marker:IsA('BoolValue')or marker.Value==true end
return false
end
fireBuso=function()
if not Settings.AutoBuso or busoPending or tick()-lastBusoAttempt<2 then return end
local char=LocalPlayer.Character
local hum=char and char:FindFirstChildOfClass('Humanoid')
if not hum or hum.Health<=0 or busoActive(char)or not CommF then return end
lastBusoAttempt=tick();busoPending=true
task.spawn(function()
local ok,reason=pcall(function()CommF:InvokeServer('Buso')end)
busoPending=false
if not ok then recordLog('Haki','Auto Buso request failed: '..tostring(reason))end
end)
end
local kenGlobal,kenAttempt,kenKeyHeld=nil,-math.huge,false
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
if not STATE.Running or not Settings.AutoInstinct then return false end
local char=LocalPlayer.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
if not hum or hum.Health<=0 then return false end
local disabled=char:FindFirstChild('KenDisabled')
if char:GetAttribute('KenDisabled')==true or(disabled and(not disabled:IsA('BoolValue')or disabled.Value==true))then return false end
local manager=observationManager()
if observationActive(manager,char)then return true end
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
if not STATE.Running or not Settings.AutoV4 then STATE.V4Status='Off';return false end
local char=LocalPlayer.Character
local hum=char and char:FindFirstChildOfClass('Humanoid')
local energy=char and char:FindFirstChild('RaceEnergy')
local transformed=char and char:FindFirstChild('RaceTransformed')
if not hum or hum.Health<=0 then STATE.V4Status='Waiting for character';return false end
if not energy or(tonumber(energy.Value)or 0)<1 then STATE.V4Status='Waiting for full charge';return false end
if transformed and transformed.Value==true then v4AwaitingUntil=0;STATE.V4Status='V4 active';return false end
if char~=v4Character then v4Character=char;v4AwaitingUntil=0;v4Last=-math.huge end
if tick()<v4AwaitingUntil then STATE.V4Status='Waiting for transformation confirmation';return false end
if tick()-v4Last<.75 then STATE.V4Status='Waiting for retry';return false end
local busy=char:FindFirstChild('Busy');local stun=char:FindFirstChild('Stun')
if char:GetAttribute('Busy')==true or(busy and busy:IsA('BoolValue')and busy.Value)or(stun and(tonumber(stun.Value)or 0)>0)then STATE.V4Status='Waiting for current action to release';return false end
STATE.V4PriorityUntil=tick()+.25
local events=ReplicatedStorage:FindFirstChild('Events')
local activation=events and events:FindFirstChild('ActivateRaceV4')
if activation and activation:IsA('BindableEvent')then
v4Last=tick();v4AwaitingUntil=tick()+6
local ok,reason=pcall(function()activation:Fire()end)
STATE.V4Status=ok and'Request sent'or'Activation failed'
recordLog('V4',ok and'Native V4 activation requested.'or('V4 activation failed: '..tostring(reason)))
return ok
end
local ok=previousV4Activation()
if ok then v4AwaitingUntil=tick()+6 end
return ok
end
local v3Gate=WinterSoulV3Gate or{NextAt=0}
local function tryActivateV3()
if not STATE.Running or not Settings.AutoV3 or not inCombat()then return false end
if(STATE.V4PriorityUntil or 0)>tick()or tick()<v4AwaitingUntil then return false end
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
if not STATE.Running or(not Settings.AutoInstinct and not Settings.AutoBuso and not Settings.AutoV3 and not Settings.AutoV4)then return end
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
