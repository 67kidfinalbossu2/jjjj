local Adapter = {}
Adapter.__index = Adapter
local function normalized(name) return name:lower():gsub('[^%w]', '') end
local function flag(owner, name)
    if not owner then return nil end
    local a = owner:GetAttribute(name)
    if type(a) == 'boolean' then return a end
    local v = owner:FindFirstChild(name)
    if v and v:IsA('BoolValue') then return v.Value end
    return nil
end
local function value(parent, names)
    if not parent then return nil end
    for _, name in names do
        local object = parent:FindFirstChild(name)
        if object and object:IsA('ValueBase') then return tonumber(object.Value) end
    end
    return nil
end
local function frameAt(position, target)
    local delta = target - position
    if delta.Magnitude < 0.001 then return CFrame.new(position) end
    local up = math.abs(delta.Unit:Dot(Vector3.yAxis)) > 0.99 and Vector3.zAxis or Vector3.yAxis
    return CFrame.lookAt(position, target, up)
end

function Adapter.new(services, settings, Transport, Hop)
    local self=setmetatable({S = services, Settings = settings, Player = services.Players.LocalPlayer,
        Keys = {}, SavedParts = {}, Connections = {}, Capability = 'Initializing native modules',
        CombatFlag = nil, HopGeneration = 0, Alive = true, Transport = Transport.new(),Defeated={}}, Adapter)
    self.Hopper=Hop and Hop.new(self)or nil
    return self
end

function Adapter:TeamReady()
    local team=self.Player.Team
    return team~=nil and team.Name==self.Settings.Team
end
function Adapter:GravityTool()
    for _,tool in self:Tools()do if normalized(tool.Name):find('gravity',1,true)then return tool end end
end
function Adapter:OwnsGravity()
    if self:GravityTool()then return true end
    local data=self.Player:FindFirstChild('Data');local fruit=data and data:FindFirstChild('DevilFruit')
    return fruit and normalized(tostring(fruit.Value)):find('gravity',1,true)~=nil or false
end
function Adapter:RequestTeam()
    if self:TeamReady()then return true end
    if not self.Alive or self.TeamPending or os.clock()<(self.NextTeamAttempt or 0)then return false end
    local folder=self.S.ReplicatedStorage:FindFirstChild('Remotes');local remote=folder and folder:FindFirstChild('CommF_')
    if not remote then return false end
    self.NextTeamAttempt=os.clock()+2;self.TeamPending=true
    local team=self.Settings.Team
    task.spawn(function()
        if not self.Alive then self.TeamPending=false;return end
        local ok,why=pcall(remote.InvokeServer,remote,'SetTeam',team)
        self.TeamPending=false
        if self.Alive then self.TeamError=not ok and tostring(why)or nil end
    end)
    return false
end
function Adapter:CanPrepareStart()
    local _,root,hum=self:Character()
    if self.Player.Team and root and hum and hum.Health>0 and not self:OwnsGravity()then return false,'Gravity tool unavailable'end
    if not self:TeamReady()or not root or not hum or hum.Health<=0 then return true end
    if self:GravityTool()then return self:PrepareGravity()end
    if self:OwnsGravity()then return true end
    return false,'Gravity tool unavailable'
end

function Adapter:PrepareGravity()
    self.PrepareVersion=(self.PrepareVersion or 0)+1;local version=self.PrepareVersion
    local char,_,hum=self:Character();local gravity
    for _,item in self:Tools()do if normalized(item.Name):find('gravity',1,true)then gravity=item;break end end
    return prepareGravity(gravity,hum,char,function(tool,h)return self.Transport:Validate(tool,h)end,function()return self.Alive and self.PrepareVersion==version and self.Player.Character==char end)
end

function Adapter:Initialize(bridgeFactory)
    -- This may yield; main calls it once before connecting the action scheduler.
    local rs = self.S.ReplicatedStorage
    local global = rs:FindFirstChild('Global')
    if global then local ok, g = pcall(require, global); if ok and type(g) == 'table' then self.Global = g end end
    if not self.Alive then return end
    local mod = rs:FindFirstChild('Mouse')
    if mod then
        local ok, mouse = pcall(require, mod)
        if ok and self.Alive then self.Bridge, self.BridgeError = bridgeFactory(mouse) end
    end
    if not self.Alive then return end
    self.Capability = self.Bridge and 'Native Mouse aim' or 'Camera / tool aim'
    local remotes = rs:FindFirstChild('Remotes')
    local comm = remotes and remotes:FindFirstChild('CommE')
    if comm and comm:IsA('RemoteEvent') then
        table.insert(self.Connections, comm.OnClientEvent:Connect(function(kind, active)
            if kind == 'InCombat' and type(active) == 'boolean' then self.CombatFlag = active end
        end))
    end
    table.insert(self.Connections, self.Player.CharacterAdded:Connect(function()
        self.CombatFlag, self.GravitySession, self.InputError = nil, nil, nil
        self:RestoreMovement()
    end))
end

function Adapter:Character()
    local char = self.Player.Character
    return char, char and char:FindFirstChild('HumanoidRootPart'), char and char:FindFirstChildOfClass('Humanoid')
end

function Adapter:Tools()
    local result = {}
    local char, backpack = self.Player.Character, self.Player:FindFirstChildOfClass('Backpack')
    if char then for _, t in char:GetChildren() do if t:IsA('Tool') then table.insert(result, t) end end end
    if backpack then for _, t in backpack:GetChildren() do if t:IsA('Tool') then table.insert(result, t) end end end
    return result
end

function Adapter:Cooldown(tool, key)
    if not tool or not tool.Parent then return 'Unknown' end
    local pg = self.Player:FindFirstChildOfClass('PlayerGui')
    local main = pg and pg:FindFirstChild('Main')
    local skills = main and main:FindFirstChild('Skills')
    if not skills then return 'Unknown' end
    local panel = skills:FindFirstChild(tool.Name)
    if not panel then
        local expected = normalized(tool.Name)
        for _, item in skills:GetChildren() do
            local name = normalized(item.Name)
            if name == expected or name == expected .. expected then panel = item; break end
        end
    end
    local entry = panel and panel:FindFirstChild(key)
    local bar = entry and entry:FindFirstChild('Cooldown')
    if not bar or not bar:IsA('GuiObject') then return 'Unknown' end
    local title = entry:FindFirstChild('Title')
    if title and title:IsA('TextLabel') and title.TextColor3 ~= Color3.new(1,1,1) then return 'Unavailable' end
    return bar.Visible and (math.abs(bar.Size.X.Scale) > 0.002 or math.abs(bar.Size.X.Offset) > 1) and 'Cooling' or 'Ready'
end

-- Read live protection and zones; no remembered flag survives leaving a zone.
function Adapter:Protection(player)
    local char=player and player.Character
    if not player then return nil end
    if char and char:FindFirstChildOfClass('ForceField')then return 'SpawnProtection'end
    for _,name in {'SafeZone','InSafeZone','SafeZoneShield','PvpDisabled','SpawnIn'}do
        if flag(player,name)==true or flag(char,name)==true then
            return name=='PvpDisabled'and'PvPDisabled'or(name=='SpawnIn'and'SpawnProtection'or'SafeZone')
        end
    end
    local temporary=char and char:FindFirstChild('TempSafeZone')
    if temporary and(not temporary:IsA('BoolValue')or temporary.Value==true)then return 'SafeZone'end
    local root=char and char:FindFirstChild('HumanoidRootPart')
    if not root then return nil end
    local origin=workspace:FindFirstChild('_WorldOrigin');local folder=origin and origin:FindFirstChild('SafeZones')
    if folder~=self.SafeZoneFolder or os.clock()>=(self.SafeZoneRefreshAt or 0)then
        self.SafeZoneFolder=folder;self.SafeZoneRefreshAt=os.clock()+.5
        self.SafeZones=folder and folder:GetChildren()or{}
    end
    for _,zone in ipairs(self.SafeZones or{})do
        if zone.Parent==folder and zone:IsA('BasePart')then
            local mesh=zone:FindFirstChildOfClass('SpecialMesh')
            local radius=(mesh and mesh.Scale.X or zone.Size.X)*.5
            if(root.Position-zone.Position).Magnitude<=radius then return 'SafeZone'end
        end
    end
end
-- RJR's current-engagement exception: nearby damage/target combat must confirm it.
-- Changing either character or ending local combat invalidates the exception.
function Adapter:Engaged(player)
    if not player or player~=self.WatchedPlayer then return false end
    local char=player.Character;local own,root,hum=self:Character()
    local enemy=char and char:FindFirstChildOfClass('Humanoid');local targetRoot=char and char:FindFirstChild('HumanoidRootPart')
    local fight=self.Engagement
    if not fight or fight.Player~=player or fight.Character~=char or fight.Own~=own then
        fight={Player=player,Character=char,Own=own};self.Engagement=fight
    end
    if not hum or not enemy or hum.Health<=0 or enemy.Health<=0 or not self:InCombat()then fight.Engaged=false
    elseif root and targetRoot and(root.Position-targetRoot.Position).Magnitude<=150 then
        if char:GetAttribute('InCombat')==true or(fight.Health and enemy.Health<fight.Health)or(fight.OwnHealth and hum.Health<fight.OwnHealth)then fight.Engaged=true end
    end
    fight.Health=enemy and enemy.Health;fight.OwnHealth=hum and hum.Health
    return fight.Engaged==true
end
function Adapter:Target(player)
    if not player or player == self.Player or not player.Parent then return nil,'Unavailable'end
    if self.Defeated[player.UserId]then return nil,'Defeated'end
    local session=player:FindFirstChild('PvpSessionComponent',true)
        or(player.Character and player.Character:FindFirstChild('PvpSessionComponent',true))
    local arena=session and session:FindFirstChild('pvpArenaPointer')
    if arena and arena.Value~=nil then return nil,'Arena'end
    local protection=self:Protection(player)
    if protection and not(protection=='SafeZone'and self:Engaged(player))then return nil,protection end
    local c = self.Settings
    local char = player.Character
    local root = char and char:FindFirstChild('HumanoidRootPart')
    local hum = char and char:FindFirstChildOfClass('Humanoid')
    local _, own = self:Character()
    if not char or not char.Parent or not root or not hum or hum.Health<=0 or not own then return nil,'Unavailable'end
    if c.TeamCheck then
        -- Pirates can fight pirates; two Marines cannot fight one another.
        if player.Team and self.Player.Team and player.Team.Name == 'Marines' and self.Player.Team.Name == 'Marines' then return nil,'Ally' end
        local main = self.Player:FindFirstChildOfClass('PlayerGui')
        main = main and main:FindFirstChild('Main')
        local allies = main and main:FindFirstChild('Allies')
        if allies and allies:FindFirstChild(player.Name, true) then return nil,'Ally' end
    end
    local bounty = value(player:FindFirstChild('leaderstats'), {'Bounty/Honor', 'Bounty', 'Honor'})
    local level = value(player:FindFirstChild('Data'), {'Level'}) or value(player:FindFirstChild('leaderstats'), {'Level', 'Lvl'})
    if c.MinBounty > 0 and (not bounty or bounty < c.MinBounty) then return nil,'BountyFilter' end
    if c.MinLevel > 0 and (not level or level < c.MinLevel) then return nil,'LevelFilter' end
    local delta = root.Position - own.Position
    if Vector3.new(delta.X, 0, delta.Z).Magnitude > c.MaxHorizontal then return nil,'DistanceFilter' end
    return {Id = player.UserId, Token = char, Player = player, Root = root, Position = root.Position,
        Name = player.DisplayName, Username = player.Name, Distance = delta.Magnitude,
        Health = hum.Health, MaxHealth = hum.MaxHealth, Bounty = bounty, Level = level}
end

function Adapter:Choose(skipped, preferred)
    local chosen;local scan={Others=0,Eligible=0,Skipped=0,Defeated=0}
    for _, player in self.S.Players:GetPlayers() do
        if player==self.Player then continue end
        scan.Others+=1
        if self.Defeated[player.UserId]then scan.Defeated+=1
        elseif skipped[player.UserId]then scan.Skipped+=1 end
        if not skipped[player.UserId] then
            local target,reason = self:Target(player)
            if target then scan.Eligible+=1 elseif reason~='Defeated'then scan[reason or'Unavailable']=(scan[reason or'Unavailable']or 0)+1 end
            if target and(not chosen or target.Id==preferred or(chosen.Id~=preferred and(target.Distance<chosen.Distance or(target.Distance==chosen.Distance and target.Id<chosen.Id))))then chosen=target end
        end
    end
    self.LastScan=scan
    return chosen
end

function Adapter:ScanSummary()
    local scan=self.LastScan or{};local parts={}
    for _,entry in ipairs({{'Arena','friendly PvP arena'},{'SafeZone','safe zone'},{'PvPDisabled','PvP disabled'},{'SpawnProtection','spawn protection'},{'Ally','allies'},{'BountyFilter','below bounty filter'},{'LevelFilter','below level filter'},{'DistanceFilter','out of range'},{'Defeated','defeated'},{'Skipped','temporarily skipped'},{'Unavailable','character unavailable'}})do
        if(scan[entry[1]]or 0)>0 then parts[#parts+1]=scan[entry[1]]..' '..entry[2]end
    end
    return #parts>0 and table.concat(parts,' · ')or'No eligible player found'
end
function Adapter:WatchTarget(id)
    local player=id and self.S.Players:GetPlayerByUserId(id)
    if player~=self.WatchedPlayer then self.WatchedPlayer=player;self.Engagement=nil end
    local char=player and player.Character
    local hum=char and char:FindFirstChildOfClass('Humanoid')
    if hum~=self.WatchedHumanoid then
        if self.DeathConnection then self.DeathConnection:Disconnect();self.DeathConnection=nil end
        self.WatchedHumanoid=hum
        if hum then self.DeathConnection=hum.Died:Connect(function()
            if self.Alive then self.Defeated[id]=true end
        end)end
    end
    if hum and hum.Health<=0 then self.Defeated[id]=true end
end

function Adapter:Read(targetId)
    self:WatchTarget(targetId)
    local char, root, hum = self:Character()
    if char ~= self.LastCharacter then
        self:RestoreMovement(); self.Transport:DiscardCharacter(char); self.InputError = nil; self.LastCharacter = char
    end
    local gravity, equipped
    for _, tool in self:Tools() do
        if tool.Parent == char then equipped = tool end
        if normalized(tool.Name):find('gravity', 1, true) then gravity = tool end
    end
    local busy = flag(char, 'Busy')
    if busy == nil and self.Global then
        local b = self.Global.busy
        if type(b) == 'boolean' then busy = b elseif type(b) == 'number' then busy = b > 0 end
    end
    local inFlight = gravity and gravity:FindFirstChild('InFlight')
    local flight = inFlight and inFlight:IsA('BoolValue') and (inFlight.Value and 'Active' or 'Inactive') or 'Unknown'
    local reason = flight == 'Unknown' and 'Gravity InFlight BoolValue unavailable' or 'Native tool.InFlight'
    local stun = char and char:FindFirstChild('Stun')
    local target,why
    local localProtection=self:Protection(self.Player)
    if targetId then target,why=self:Target(self.S.Players:GetPlayerByUserId(targetId))end
    if target then
        local engaged=self:Engaged(target.Player)
        if localProtection=='SafeZone'and engaged then localProtection=nil end
    end
    return {OwnToken = char, OwnPosition=root and root.Position, Alive = hum ~= nil and hum.Health > 0 and root ~= nil,
        HealthFraction = hum and hum.Health / math.max(1, hum.MaxHealth) or 0,
        Gravity = gravity, Equipped = equipped, FCooldown = self:Cooldown(gravity, 'F'),
        Busy = busy == true, Stunned = stun ~= nil and (tonumber(stun.Value) or 0) > 0,
        Flight = flight, FlightReason = reason, InputError = self.InputError,
        LocalProtected = localProtection~=nil, LocalProtectionReason = localProtection,
        Target = target,TargetFailure=why}
end

function Adapter:Equip(tool)
    local char, _, hum = self:Character()
    assert(tool and tool.Parent and hum and hum.Health > 0, 'Character or tool unavailable')
    if tool.Parent ~= char then hum:EquipTool(tool) end
end

function Adapter:Press(key)
    local code = assert(Enum.KeyCode[key], 'Invalid skill key')
    local input = {Backend = 'Keyboard'}
    self.Keys[key] = input
    local ok, why = pcall(self.S.VirtualInputManager.SendKeyEvent, self.S.VirtualInputManager, true, code, false, game)
    if ok then return end
    if key ~= 'F' or not self.Global or type(self.Global.casFunc) ~= 'function' then error(tostring(why)) end
    -- The original keyboard route is preferred. Native fallback owns a
    -- cancellable input token; its queued callback cannot start after release.
    local event = Instance.new('BindableEvent')
    input.Backend, input.Event, input.Callback = 'Native', event, self.Global.casFunc
    input.Object = {KeyCode = code, UserInputType = Enum.UserInputType.Keyboard,
        UserInputState = Enum.UserInputState.Begin, Changed = event.Event, Position = Vector3.zero}
    task.spawn(function()
        if not self.Alive or self.Keys[key] ~= input then return end
        input.Entered = true
        local success, reason = pcall(input.Callback, 'DevilFruit', Enum.UserInputState.Begin, input.Object, code)
        if not success and self.Keys[key] == input then self.InputError = tostring(reason) end
    end)
end

function Adapter:Release(key)
    local input = self.Keys[key]
    if not input then return end
    if input.Backend == 'Native' then
        input.Object.UserInputState = Enum.UserInputState.End
        input.Event:Fire('UserInputState')
        if input.Entered then
            local ok, why = pcall(input.Callback, 'DevilFruit', Enum.UserInputState.End, input.Object, Enum.KeyCode[key])
            if not ok then error(tostring(why)) end
        end
        self.Keys[key] = nil
        input.Event:Destroy()
    else
        self.S.VirtualInputManager:SendKeyEvent(false, Enum.KeyCode[key], false, game)
        self.Keys[key] = nil
    end
end

function Adapter:PrepareMovement(noclip)
    local char, _, hum = self:Character()
    if hum and not self.SavedHumanoid then
        self.SavedHumanoid, self.SwimmingEnabled = hum, hum:GetStateEnabled(Enum.HumanoidStateType.Swimming)
        hum:SetStateEnabled(Enum.HumanoidStateType.Swimming, false)
    end
    if noclip and char then
        for _, part in char:GetDescendants() do
            if part:IsA('BasePart') then
                if self.SavedParts[part] == nil then self.SavedParts[part] = part.CanCollide end
                if part.CanCollide then part.CanCollide = false end
            end
        end
    end
end

function Adapter:RestoreMovement()
    self.RetreatGoal=nil
    if self.NativeCleanup then self.NativeCleanup()end
    self:EndIdle()
    if self.SavedHumanoid then
        pcall(self.SavedHumanoid.SetStateEnabled, self.SavedHumanoid, Enum.HumanoidStateType.Swimming, self.SwimmingEnabled)
        self.SavedHumanoid = nil
    end
    for part, original in pairs(self.SavedParts) do
        if part.Parent then pcall(function() part.CanCollide = original end) end
    end
    table.clear(self.SavedParts)
end

function Adapter:EndIdle()
    if self.IdleTween then self.IdleTween:Cancel();self.IdleTween=nil end
    if self.AirHold then self.AirHold:Destroy();self.AirHold=nil end
    self.IdleRoot,self.IdleMode,self.IdleGoal=nil,nil,nil
end

function Adapter:IdleRise(mode)
    local _,root,hum=self:Character()
    if not root or not hum or hum.Health<=0 then self:EndIdle();return end
    if self.IdleRoot~=root or self.IdleMode~=mode then
        if self.NativeCleanup then self.NativeCleanup()end
        self:EndIdle();self.IdleRoot,self.IdleMode=root,mode
        self.IdleGoal=CFrame.new(root.Position.X,math.max(self.Settings.IdleMinHeight,root.Position.Y+self.Settings.IdleRiseDistance),root.Position.Z)
        self.AirHold=Instance.new('BodyVelocity');self.AirHold.Name='DarlingGravityAirHold'
        self.AirHold.MaxForce=Vector3.new(100000000,100000000,100000000);self.AirHold.Velocity=Vector3.zero;self.AirHold.Parent=root
    end
    self:PrepareMovement(true)
    root.AssemblyLinearVelocity,root.AssemblyAngularVelocity=Vector3.zero,Vector3.zero
    if mode=='Hop'then
        if not self.IdleTween or os.clock()>=(self.IdleEnds or 0)then
            if self.IdleTween then self.IdleTween:Cancel()end
            local goal=root.CFrame+Vector3.new(0,self.Settings.HopAscentSpeed*.5,0)
            self.IdleTween=self.S.TweenService:Create(root,TweenInfo.new(.5,Enum.EasingStyle.Linear),{CFrame=goal})
            self.IdleEnds=os.clock()+.5;self.IdleTween:Play()
        end
    elseif not self.IdleTween then
        local time=math.max(.1,(self.IdleGoal.Position-root.Position).Magnitude/self.Settings.TweenSpeed)
        self.IdleTween=self.S.TweenService:Create(root,TweenInfo.new(time,Enum.EasingStyle.Linear),{CFrame=self.IdleGoal})
        self.IdleTween:Play()
    end
end

function Adapter:EndFlight() self.Transport:Finish() end
function Adapter:GravityPending() return self.Transport:Pending() end
function Adapter:BeginGravity(target)
    local _, root, hum = self:Character()
    assert(root and hum, 'Character unavailable before Gravity cast')
    local tool
    for _, item in self:Tools() do if normalized(item.Name):find('gravity', 1, true) then tool = item; break end end
    local destination = Vector3.new(target.X, math.max(self.Settings.WaterMinY, target.Y + self.Settings.TargetOffset), target.Z)
    local goal = root.CFrame.Rotation + destination
    self.Transport:Begin(tool, hum, root, goal, target)
    return destination
end
function Adapter:StopGravity()
    local _, root, hum = self:Character()
    if not self.Transport.Session then
        local tool
        for _, item in self:Tools() do if normalized(item.Name):find('gravity', 1, true) then tool = item; break end end
        self.Transport:Adopt(tool, hum, root)
    end
    return self.Transport:Stop()
end
function Adapter:CancelGravity()self.PrepareVersion=(self.PrepareVersion or 0)+1; self.Transport:Cancel() end

function Adapter:Near(destination, tolerance)
    local _, root = self:Character()
    return root ~= nil and (root.Position - destination).Magnitude <= tolerance
end

function Adapter:Move(position, look, dt)
    local _, root = self:Character()
    if not root then return end
    self:PrepareMovement(true)
    local delta = position - root.Position
    local alpha = math.min(1, self.Settings.TweenSpeed * dt / math.max(0.001, delta.Magnitude))
    root.CFrame = frameAt(root.Position:Lerp(position, alpha), look)
    root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
end

function Adapter:Chase(target, dt)
    if self.NativeChase then self:EndIdle();self:PrepareMovement(true);self.NativeChase(target,dt);return end
    self:Move(Vector3.new(target.X, math.max(self.Settings.WaterMinY, target.Y + self.Settings.TargetOffset), target.Z), target, dt)
end

function Adapter:Retreat(dt)
    local _, root = self:Character()
    if not root then return end
    self.RetreatGoal = self.RetreatGoal or root.Position + Vector3.new(0, self.Settings.RetreatHeight, 0)
    self:Move(self.RetreatGoal, self.RetreatGoal + Vector3.zAxis, dt)
end

function Adapter:CombatTools(categories)
    local result, rank = {}, {Sword = 1, Gun = 2, Melee = 3, Fruit = 4}
    for _, tool in self:Tools() do
        local tip = tool.ToolTip:lower()
        local kind = tip:find('sword') and 'Sword' or tip:find('gun') and 'Gun'
            or tip:find('melee') and 'Melee' or tip:find('fruit') and 'Fruit'
        if not kind and normalized(tool.Name):find('gravity', 1, true) then kind = 'Fruit' end
        if kind and categories[kind] then table.insert(result, {Tool = tool, Kind = kind}) end
    end
    table.sort(result, function(a, b) return rank[a.Kind] == rank[b.Kind] and a.Tool.Name < b.Tool.Name or rank[a.Kind] < rank[b.Kind] end)
    return result
end

function Adapter:CanM1(tool)
    if not tool or tool.Enabled == false then return false end
    if normalized(tool.Name):find('gravity', 1, true) then return false end
    return true
end
function Adapter:Click(tool) tool:Activate() end

function Adapter:Aim(target, kind)
    if self.Settings.Aimbot==false then self:ClearAim();return end
    if not target or not target.Root.Parent then self:ClearAim(); return end
    local root, velocity = target.Root, target.Root.AssemblyLinearVelocity
    local position = target.Position + (kind ~= 'Sword' and velocity * self.Settings.Prediction or Vector3.zero)
    if self.Bridge then self.Bridge:Set(root, CFrame.new(position)) end
    local char, own = self:Character()
    if char then
        local tool = char:FindFirstChildOfClass('Tool')
        for _, name in {'MousePos', 'MousePosition'} do
            local v = tool and tool:FindFirstChild(name)
            if v and v:IsA('Vector3Value') then v.Value = position end
        end
    end
    if own then own.CFrame = frameAt(own.Position, position) end
    local camera = workspace.CurrentCamera
    if self.Settings.CameraAim and camera and (camera.CFrame.Position - position).Magnitude > 0.01 then
        camera.CFrame = frameAt(camera.CFrame.Position, position)
    end
end

function Adapter:ClearAim()
    if self.Bridge then self.Bridge:Set(nil, nil) end
end

function Adapter:InCombat()
    local native = flag(self.Player.Character, 'InCombat')
    if native ~= nil then return native end
    if self.CombatFlag ~= nil then return self.CombatFlag end
    local gui = self.Player:FindFirstChildOfClass('PlayerGui')
    local main = gui and gui:FindFirstChild('Main')
    local bottom = main and main:FindFirstChild('BottomList')
    local notice = bottom and bottom:FindFirstChild('InCombat')
    return notice and notice:IsA('GuiObject') and notice.Visible or false
end

function Adapter:Hop()if not self.Hopper then return false,'Kit lifecycle owns hopping'end;return self.Hopper:Begin()end
function Adapter:HopActive()return self.Hopper and self.Hopper.Active or false end
function Adapter:CancelHop()
    self.HopGeneration+=1;if self.Hopper then self.Hopper:Cancel()end
    if self.ClearResumeIntent then self.ClearResumeIntent()end
end
function Adapter:Bounty()
    return value(self.Player:FindFirstChild('leaderstats'), {'Bounty/Honor', 'Bounty', 'Honor'})
end

function Adapter:Support(now, running)
    if not running or self.Transport.Session or now<(self.NextSupport or 0)then return end
    self.NextSupport=now+3
    local char,_,hum=self:Character();if not hum or hum.Health<=0 then return end
    local remotes=self.S.ReplicatedStorage:FindFirstChild('Remotes')
    local comm=remotes and remotes:FindFirstChild('CommF_')
    if not comm or not comm:IsA('RemoteFunction')then return end
    self.SupportPending=self.SupportPending or{}
    -- PvP must not wait behind a delayed Buso response.
    for _,name in {'EnablePvp','Buso'}do
        local wanted=name=='EnablePvp'and self.Settings.AutoPvP or(name=='Buso'and self.Settings.AutoBuso and not char:FindFirstChild('HasBuso'))
        local pending=self.SupportPending[name]
        if wanted and(not pending or pending.Character~=char)then
            local token={Character=char};self.SupportPending[name]=token
            task.spawn(function()
                if self.Alive and self.Player.Character==char and not self.Transport.Session and self.IsRunning and self.IsRunning()then
                    pcall(comm.InvokeServer,comm,name)
                end
                if self.SupportPending[name]==token then self.SupportPending[name]=nil end
            end)
        end
    end
end

function Adapter:Destroy()
    self.Alive = false; self:CancelHop(); self.Transport:Destroy();if self.Hopper then self.Hopper:Destroy()end
    if self.DeathConnection then self.DeathConnection:Disconnect();self.DeathConnection=nil end
    for _, connection in self.Connections do connection:Disconnect() end
    for key in pairs(self.Keys) do pcall(self.Release, self, key) end
    self:RestoreMovement(); self:ClearAim()
    if self.Bridge then self.Bridge:Destroy(); self.Bridge = nil end
end

return Adapter
