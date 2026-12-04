-- Winter Soul migration: owned signals/Instances; original feature logic below.
--[[
    Darling X - Soru Controller Module
    Authentic Blox Fruits Soru / Flashstep integration.
    Includes Infinite Soru, Soru Aimbot, and Auto Skill Combo.
    Based on proven patterns with direct R-key & animation listeners.
    Zero emojis, zero third-party references.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local stepAimTarget
local aimBridge,aimConnection
local savedCamera,aimVersion=nil,0

local SoruController = {
    MasterEnabled = false,
    InfiniteEnabled = false,
    AimbotEnabled = false,
    TargetMode = "Nearest Player",
    SelectedPlayer = nil,
    MaxDistance = 2000,
    SkillComboEnabled = false,
    SkillWeapon = "Fruit",
    SkillKey = "Z",
    SkillDelay = 0.25,
    
    Hooked = false,
    InfiniteLoopRunning = false,
}

local FLASH_NAMES = { "FlashStepRegular", "FlashStepDraco", "FlashStep", "Flashstep", "Soru" }
local FLASH_IDS = { "17555632156", "18461649274", "616006778", "616010882", "5403485593", "5403491911" }

local function isFlashstepAnim(track)
    if not track then return false end
    local name = track.Name and track.Name:lower() or ""
    for _, n in ipairs(FLASH_NAMES) do
        if name:find(n:lower(), 1, true) then return true end
    end
    local anim = track.Animation
    local id = anim and anim.AnimationId:match("%d+") or ""
    for _, fid in ipairs(FLASH_IDS) do
        if id == fid then return true end
    end
    return false
end

local function getAimbotTarget()
    local myChar = LocalPlayer.Character
    local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if not myHRP then return nil end

    if SoruController.TargetMode ~= "Nearest Player" then
        if not SoruController.SelectedPlayer then return nil end
        local targetPlayer = Players:FindFirstChild(SoruController.SelectedPlayer)
        if targetPlayer and targetPlayer.Character then
            local eHRP = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
            local eHum = targetPlayer.Character:FindFirstChildOfClass("Humanoid")
            if eHRP and eHum and eHum.Health > 0 then
                local dist = (myHRP.Position - eHRP.Position).Magnitude
                if dist <= SoruController.MaxDistance then
                    return eHRP
                end
            end
        end
        return nil
    end

    local closestDist = SoruController.MaxDistance
    local bestHRP = nil

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local eHRP = p.Character:FindFirstChild("HumanoidRootPart")
            local eHum = p.Character:FindFirstChildOfClass("Humanoid")
            if eHRP and eHum and eHum.Health > 0 then
                local dist = (myHRP.Position - eHRP.Position).Magnitude
                if dist < closestDist then
                    closestDist = dist
                    bestHRP = eHRP
                end
            end
        end
    end

    return bestHRP
end

local createNativeAim=(function()
-- Adapt only the game's native Mouse table, keeping original writes/restoration.
return function(mouse)
    if type(mouse) ~= 'table' then return nil, 'Native Mouse module unavailable' end
    local prior = getmetatable(mouse)
    if prior ~= nil and type(prior) ~= 'table' then return nil, 'Native Mouse metatable is protected' end
    local stored = {Hit = rawget(mouse, 'Hit'), Target = rawget(mouse, 'Target')}
    local meta = table.clone(prior or {})
    local part, hit
    local function original(t, k)
        if stored[k] ~= nil then return stored[k] end
        local index = prior and prior.__index
        if type(index) == 'function' then return index(t, k) end
        return type(index) == 'table' and index[k] or nil
    end
    meta.__index = function(t, k)
        if k == 'Hit' then return hit or original(t, k) end
        if k == 'Target' then return part or original(t, k) end
        local index = prior and prior.__index
        if type(index) == 'function' then return index(t, k) end
        return type(index) == 'table' and index[k] or nil
    end
    meta.__newindex = function(t, k, v)
        if k == 'Hit' or k == 'Target' then stored[k] = v; return end
        local index = prior and prior.__newindex
        if type(index) == 'function' then index(t, k, v)
        elseif type(index) == 'table' then index[k] = v else rawset(t, k, v) end
    end
    local ok, why = pcall(function()
        setmetatable(mouse, meta)
        rawset(mouse, 'Hit', nil); rawset(mouse, 'Target', nil)
    end)
    if not ok then return nil, tostring(why) end
    return {
        Set = function(_, nextPart, nextHit) part, hit = nextPart, nextHit end,
        Destroy = function()
            part, hit = nil, nil
            if getmetatable(mouse) ~= meta then return end
            setmetatable(mouse, prior)
            rawset(mouse, 'Hit', stored.Hit); rawset(mouse, 'Target', stored.Target)
        end,
    }
end

end)()
local function restoreAimCamera()
    local saved=savedCamera;savedCamera=nil
    if saved and Workspace.CurrentCamera==saved.Camera then pcall(function()saved.Camera.CFrame=saved.Frame end)end
end
local function nativeAimBridge()
    if aimBridge then return end
    local module=game:GetService('ReplicatedStorage'):FindFirstChild('Mouse')
    if module then local ok,mouse=pcall(require,module);if ok then aimBridge=createNativeAim(mouse)end end
end
local function refreshNativeAim()
    local target=SoruController.AimbotEnabled and(stepAimTarget or getAimbotTarget())or nil
    if aimBridge then aimBridge:Set(target,target and CFrame.new(target.Position)or nil)end
end
local function prepareStepAim()
    aimVersion+=1;local version=aimVersion
    stepAimTarget=nil
    if not SoruController.AimbotEnabled then return true end
    local target=getAimbotTarget()
    if not target then SoruController.LastAimError='No living Soru target in range';return false end
    SoruController.LastAimError=nil
    nativeAimBridge();stepAimTarget=target;refreshNativeAim()
    SoruController.LastAimTarget=target.Parent and target.Parent.Name or'Unknown'
    local camera=Workspace.CurrentCamera
    if camera and(camera.CFrame.Position-target.Position).Magnitude>.001 then
        savedCamera=savedCamera or{Camera=camera,Frame=camera.CFrame}
        local direction=(target.Position-camera.CFrame.Position).Unit
        local up=math.abs(direction:Dot(Vector3.yAxis))>.99 and Vector3.zAxis or Vector3.yAxis
        camera.CFrame=CFrame.lookAt(camera.CFrame.Position,target.Position,up)
    end
    Scope.Task.delay(.3,function()
        if aimVersion~=version then return end
        stepAimTarget=nil;restoreAimCamera();refreshNativeAim()
    end)
    return true
end

local function setupMetamethodHook()
    if SoruController.Hooked then return end
    if not hookmetamethod then return end

    pcall(function()
        local oldIndex = nil
        oldIndex = hookmetamethod(game, "__index", newcclosure(function(self, key)
            if self == Mouse and (key == "Hit" or key == "Target") and(stepAimTarget or not checkcaller or not checkcaller())then
                if SoruController.AimbotEnabled then
                    local targetHRP = stepAimTarget or getAimbotTarget()
                    if targetHRP then
                        if key == "Hit" then
                            return CFrame.new(targetHRP.Position)
                        elseif key == "Target" then
                            return targetHRP
                        end
                    end
                end
            end
            return oldIndex(self, key)
        end))
        SoruController.Hooked = true
    end)
end

local function isToolMatchingType(tool, targetType)
    if not tool or not tool:IsA("Tool") then return false end
    local tt = tool.ToolTip or ""
    local name = tool.Name:lower()
    local tType = (targetType or "Fruit"):lower()

    if tType:find("fruit") then
        return tt:lower():find("fruit") ~= nil or name:find("fruit") ~= nil or name:find("portal") ~= nil
    elseif tType:find("melee") then
        return tt:lower():find("melee") ~= nil or name:find("combat") ~= nil or name:find("fist") ~= nil or name:find("sanguine") ~= nil or name:find("karate") ~= nil
    elseif tType:find("sword") then
        return tt:lower():find("sword") ~= nil or name:find("blade") ~= nil or name:find("katana") ~= nil or name:find("saber") ~= nil
    elseif tType:find("gun") then
        return tt:lower():find("gun") ~= nil or name:find("rifle") ~= nil or name:find("cannon") ~= nil or name:find("flintlock") ~= nil
    end
    return name:find(tType) ~= nil
end

local isComboRunning = false

local function executeSkillCombo()
    if not SoruController.SkillComboEnabled then return end
    if isComboRunning then return end
    isComboRunning = true

    task.spawn(function()
        local d = tonumber(SoruController.SkillDelay) or 0.25
        task.wait(d)
        if not SoruController.SkillComboEnabled then
            isComboRunning = false
            return
        end

        local myChar = LocalPlayer.Character
        local hum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if not hum then
            isComboRunning = false
            return
        end

        local targetToolName = SoruController.SkillWeapon or "Fruit"
        local foundTool = nil

        for _, item in ipairs(myChar:GetChildren()) do
            if isToolMatchingType(item, targetToolName) then
                foundTool = item
                break
            end
        end

        if not foundTool and LocalPlayer:FindFirstChild("Backpack") then
            for _, item in ipairs(LocalPlayer.Backpack:GetChildren()) do
                if isToolMatchingType(item, targetToolName) then
                    foundTool = item
                    pcall(function() hum:EquipTool(foundTool) end)
                    task.wait(0.08)
                    break
                end
            end
        end

        local key = SoruController.SkillKey or "Z"
        local keyEnum = Enum.KeyCode[key]

        -- Safe VirtualInputManager key event dispatch wrapped in pcall
        pcall(function()
            if keyEnum then
                local vim = game:GetService("VirtualInputManager")
                if vim then
                    vim:SendKeyEvent(true, keyEnum, false, game)
                    task.wait(0.06)
                    vim:SendKeyEvent(false, keyEnum, false, game)
                end
            end
        end)

        task.wait(0.5) -- Debounce cooldown lock
        isComboRunning = false
    end)
end

local function setupCharacter(char)
    if not char then return end

    if SoruController.InfiniteEnabled then
        pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
        Scope:Connect(char:GetAttributeChangedSignal("FlashstepCooldown"),function()
            if SoruController.InfiniteEnabled and char:GetAttribute("FlashstepCooldown") ~= 1 then
                pcall(function() char:SetAttribute("FlashstepCooldown", 1) end)
            end
        end)
    end

    local hum = char:WaitForChild("Humanoid", 4)
    if hum then
        Scope:Connect(hum.AnimationPlayed,function(track)
            if isFlashstepAnim(track) then
                executeSkillCombo()
            end
        end)
    end
end

-- Direct R Key listener for Soru
Scope:Connect(UserInputService.InputBegan,function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.R then
        if SoruController.SkillComboEnabled then
            executeSkillCombo()
        end
    end
end)

function SoruController.setInfinite(state)
    SoruController.InfiniteEnabled = (state == true)
    local char = LocalPlayer.Character
    if char then setupCharacter(char) end

    if state then
        if not SoruController.InfiniteLoopRunning then
            SoruController.InfiniteLoopRunning = true
            task.spawn(function()
                while SoruController.InfiniteEnabled do
                    task.wait(0.5)
                    local c = LocalPlayer.Character
                    if c and c:GetAttribute("FlashstepCooldown") ~= 1 then
                        pcall(function() c:SetAttribute("FlashstepCooldown", 1) end)
                    end
                end
                SoruController.InfiniteLoopRunning = false
            end)
        end
    end
end

function SoruController.setAimbot(state)
    SoruController.AimbotEnabled = (state == true)
    if state then
        setupMetamethodHook();nativeAimBridge()
        if not aimConnection then aimConnection=Scope:Connect(RunService.RenderStepped,refreshNativeAim)end
        refreshNativeAim()
    else
        aimVersion+=1;stepAimTarget=nil;restoreAimCamera()
        if aimConnection then aimConnection:Disconnect();aimConnection=nil end
        if aimBridge then aimBridge:Set(nil,nil)end
    end
end

function SoruController.setSkillCombo(state)
    SoruController.SkillComboEnabled = (state == true)
end

if LocalPlayer.Character then
    setupCharacter(LocalPlayer.Character)
end
Scope:Connect(LocalPlayer.CharacterAdded,setupCharacter)

local nextStep=0
local activeStepRelease
local nativeCharacter,nativeHandlers,nativeActions
local last={Path='Not used',MovementObserved=false}
local function sourceIsFlashstep(fn)
 if type(getfenv)~='function'then return false end
 local ok,env=pcall(getfenv,fn);local owner=ok and env and env.script
 if not owner then return false end
 local name=tostring(owner.Name):lower():gsub('[%s_%-]','')
 return name=='soru'or name:find('flashstep',1,true)~=nil
end
local function nativeInputHandlers(character)
 if nativeCharacter==character and nativeHandlers and #nativeHandlers>0 then return nativeHandlers end
 nativeCharacter=character;nativeHandlers={};nativeActions=nil
 if type(getconnections)=='function'then
  local ok,connections=pcall(getconnections,UserInputService.InputBegan)
  if ok then for _,connection in ipairs(connections)do
   local fn=connection.Function or connection.Callback
   if type(fn)=='function'and sourceIsFlashstep(fn)then nativeHandlers[#nativeHandlers+1]=fn end
  end end
 end
 return nativeHandlers
end
local function nativeActionHandlers()
 if nativeActions then return nativeActions end
 nativeActions={}
 if type(getgc)~='function'or not debug or type(debug.info)~='function'then return nativeActions end
 local ok,closures=pcall(getgc,false);if not ok then return nativeActions end
 for _,fn in ipairs(closures)do
  if type(fn)=='function'and sourceIsFlashstep(fn)then
   local named,name=pcall(debug.info,fn,'n');name=named and tostring(name):lower()or ''
   if name=='handleaction'or name=='casfunc'or name=='onaction'or name=='actionhandler'then nativeActions[#nativeActions+1]={Call=fn,Mode='Action'}
   elseif name=='oninputbegan'or name=='inputbeganhandler'then nativeActions[#nativeActions+1]={Call=fn,Mode='Input'}
   elseif name=='soru'or name=='performsoru'or name=='flashstep'then
    local sized,count=pcall(debug.info,fn,'a')
    if sized and count==0 then nativeActions[#nativeActions+1]={Call=fn,Mode='Ability'}end
   end
  end
 end
 return nativeActions
end
local function actionName()
 local ok,names=pcall(function()return game:GetService('ContextActionService'):GetAllBoundActionInfo()end)
 if ok and type(names)=='table'then for name in pairs(names)do
  local lower=tostring(name):lower():gsub('[%s_%-]','')
  if lower:find('soru',1,true)or lower:find('flashstep',1,true)then return name end
 end end
 return 'BoundActionSoru'
end
local function inputObject()
 local changed=Scope:New('BindableEvent');local mouse=UserInputService:GetMouseLocation()
 if stepAimTarget and Workspace.CurrentCamera then local point=Workspace.CurrentCamera:WorldToViewportPoint(stepAimTarget.Position);mouse=Vector2.new(point.X,point.Y)end
 local input={KeyCode=Enum.KeyCode.R,UserInputType=Enum.UserInputType.Keyboard,UserInputState=Enum.UserInputState.Begin,Position=Vector3.new(mouse.X,mouse.Y,0),Delta=Vector3.zero,Changed=changed.Event}
 input.GetPropertyChangedSignal=function()return changed.Event end;input.IsModifierKeyDown=function()return false end
 local released=false
 local function release(after)
  if released then return end;released=true;input.UserInputState=Enum.UserInputState.End
  pcall(function()changed:Fire('UserInputState')end);if after then pcall(after,input)end;changed:Destroy()
 end
 return input,release
end
local function scheduleRelease(release)
 if activeStepRelease then pcall(activeStepRelease)end
 activeStepRelease=release
 Scope.Task.delay(.04,function()if activeStepRelease==release then activeStepRelease=nil end;release()end)
end
local function activateNativeMobileButton()
 if type(firesignal)~='function'then return false end
 local pg=LocalPlayer:FindFirstChildOfClass('PlayerGui');if not pg then return false end
 for _,object in ipairs(pg:GetDescendants())do
  if not object:IsA('GuiButton')then continue end
  local name=object.Name:lower():gsub('[%s_%-]','')
  if name~='boundactionsoru'and name~='boundactionflashstep'and name~='soru'and name~='flashstep'then continue end
  local signal=object.Activated
  if type(getconnections)=='function'then
   for _,candidate in ipairs({object.MouseButton1Down,object.Activated,object.MouseButton1Click})do
    local ok,list=pcall(getconnections,candidate);if ok and #list>0 then signal=candidate;break end
   end
  end
  local mouse=UserInputService:GetMouseLocation()
  local ok,err=pcall(firesignal,signal,mouse.X,mouse.Y)
  if ok then scheduleRelease(function()pcall(firesignal,object.MouseButton1Up,mouse.X,mouse.Y)end);return true end
  last.Error=tostring(err)
 end
 return false
end
local function observe(root,path,origin)
 last.Path=path;last.MovementObserved=false
 if not root then return end
 local before=origin or root.Position
 Scope.Task.delay(.25,function()
  if root.Parent then last.MovementObserved=(root.Position-before).Magnitude>1 end
 end)
end
function SoruController.Step()
 if os.clock()<nextStep then return false end
 local char=LocalPlayer.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
 if not hum or hum.Health<=0 then last.Error='Wait for your character to spawn.';return false end
 if not prepareStepAim()then last.Error=SoruController.LastAimError;return false end
 nextStep=os.clock()+.15;last.Error=nil
 local root=char:FindFirstChild('HumanoidRootPart');local origin=root and root.Position
 local handlers=nativeInputHandlers(char)
 for _,fn in ipairs(handlers)do
  local input,release=inputObject();local ok,err=pcall(fn,input,false)
  if ok then scheduleRelease(function()release()end);SoruController.LastStepPath='Native input handler';observe(root,SoruController.LastStepPath,origin);return true end
  release();last.Error=tostring(err)
 end
 for _,handler in ipairs(nativeActionHandlers())do
  local input,release=inputObject();local name=actionName()
  local ok,err=pcall(function()
   if handler.Mode=='Action'then handler.Call(name,Enum.UserInputState.Begin,input)
   elseif handler.Mode=='Input'then handler.Call(input,false)else handler.Call()end
  end)
  if ok then
   scheduleRelease(function()release(handler.Mode=='Action'and function(ended)handler.Call(name,Enum.UserInputState.End,ended)end or nil)end)
   SoruController.LastStepPath='Native Soru action';observe(root,SoruController.LastStepPath,origin);return true
  end
  release();last.Error=tostring(err)
 end
 if activateNativeMobileButton()then SoruController.LastStepPath='Native mobile button';observe(root,SoruController.LastStepPath,origin);return true end
 local vim=game:GetService('VirtualInputManager')
 local ok,err=pcall(function()vim:SendKeyEvent(true,Enum.KeyCode.R,false,game)end)
 scheduleRelease(function()pcall(function()vim:SendKeyEvent(false,Enum.KeyCode.R,false,game)end)end)
 assert(ok,'Native Flashstep input is unavailable: '..tostring(err));SoruController.LastStepPath='Keyboard fallback';observe(root,SoruController.LastStepPath,origin);return true
end
function SoruController.GetDiagnostics()
 return {Path=last.Path,MovementObserved=last.MovementObserved,Error=last.Error,NativeInputHandlers=nativeHandlers and #nativeHandlers or 0,NativeActions=nativeActions and #nativeActions or 0,AimTarget=SoruController.LastAimTarget,NativeAim=aimBridge~=nil,ConnectionAccess=type(getconnections)=='function',ClosureAccess=type(getgc)=='function'}
end
function SoruController.Destroy()
 SoruController.InfiniteEnabled=false;SoruController.setAimbot(false);SoruController.SkillComboEnabled=false
 if aimBridge then aimBridge:Destroy();aimBridge=nil end
 if activeStepRelease then pcall(activeStepRelease);activeStepRelease=nil end
end
Scope.Hooks[#Scope.Hooks+1]=SoruController.Destroy
return SoruController
