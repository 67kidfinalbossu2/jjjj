local NativeGravity=(function()
-- Protocol reference: user-supplied open-source RJR GravityTeleport.
-- Activation: F,true,target CFrame,aim,true. Exit: F,current root CFrame.
-- Multiple unnamed Humanoid RemoteFunctions are tried as in the supplied source.
-- One outstanding call per remote prevents slow servers from accumulating requests.
local Transport = {}
Transport.__index = Transport
function Transport.new(spawn)
    return setmetatable({Spawn = spawn or task.spawn, Sessions = {}, Destroyed = false}, Transport)
end

function Transport:Validate(tool, humanoid)
    if not tool or not tool.Parent then return false, 'Gravity tool unavailable' end
    local flight = tool:FindFirstChild('InFlight')
    if not flight or not flight:IsA('BoolValue') then return false, 'Gravity InFlight BoolValue unavailable' end
    local level = tool:FindFirstChild('Level')
    if level and tonumber(level.Value) and level.Value < 50 then return false, 'Gravity mastery 50 is required' end
    if not humanoid or humanoid.Health <= 0 or humanoid.Sit then return false, 'Living, unseated character required' end
    local remotes = {}
    for _, remote in humanoid:GetChildren() do
        if remote:IsA('RemoteFunction') and remote.Name == '' then table.insert(remotes, remote) end
    end
    if #remotes == 0 then return false, 'Native Gravity skill remotes unavailable' end
    return true, {Tool = tool, Flight = flight, Humanoid = humanoid, Remotes = remotes,
        Pending = {}, Calls = 0, Failures = 0, Errors = {}}
end

function Transport:Dispatch(session, args, kind, spawn)
    if self.Destroyed then return 0 end
    local sent = 0
    for _, remote in session.Remotes do
        if remote.Parent == session.Humanoid and not session.Pending[remote] then
            local call = {Kind = kind}
            session.Pending[remote] = call
            session.Calls += 1; sent += 1
            (spawn or self.Spawn)(function()
                -- Cancelled queued activations must never run after Stop/Destroy.
                if self.Destroyed or (kind == 'Begin' and session.Cancelled) then
                    session.Pending[remote] = nil; return
                end
                call.Entered = true
                local ok, why = pcall(remote.InvokeServer, remote, table.unpack(args, 1, args.n))
                if not ok then
                    session.Failures += 1
                    session.Errors[remote] = tostring(why)
                end
                if session.Pending[remote] == call then session.Pending[remote] = nil end
            end)
        end
    end
    return sent
end

function Transport:Begin(tool, humanoid, root, goal, aim)
    assert(not self.Destroyed, 'Gravity transport destroyed')
    assert(not self.Session, 'Previous Gravity session has not been finalized')
    local ok, session = self:Validate(tool, humanoid)
    assert(ok, session)
    assert(not session.Flight.Value, 'Already in Gravity flight')
    session.Root, session.Character, session.Goal = root, humanoid.Parent, goal
    self.Session = session
    table.insert(self.Sessions, session)
    self:Dispatch(session, table.pack('F', true, goal, aim or goal.Position, true), 'Begin')
    return session
end

function Transport:Adopt(tool, humanoid, root)
    if self.Session then return self.Session end
    local ok, session = self:Validate(tool, humanoid)
    assert(ok, session)
    session.Root, session.Character = root, humanoid.Parent
    self.Session = session; table.insert(self.Sessions, session)
    return session
end

function Transport:Cancel()
    if self.Session then self.Session.Cancelled = true end
end

function Transport:Stop(spawn)
    local session = self.Session
    if not session then return 0 end
    session.Cancelled = true
    if not session.Root.Parent or session.Humanoid.Parent ~= session.Character then return 0 end
    return self:Dispatch(session, table.pack('F', session.Root.CFrame), 'End', spawn)
end

function Transport:Pending()
    local n = 0
    for _ in pairs(self.Session and self.Session.Pending or {}) do n += 1 end
    return n
end

function Transport:Finish()
    local s = self.Session
    if not s then return end
    assert(self:Pending() == 0, 'Native Gravity requests still pending')
    assert(not (s.Flight.Parent and s.Flight.Value), 'Gravity flight is still active')
    self.Session = nil
    for i = #self.Sessions, 1, -1 do if self.Sessions[i] == s then table.remove(self.Sessions, i) end end
end

function Transport:DiscardCharacter(character)
    local s = self.Session
    if s and s.Character ~= character then s.Cancelled = true; self.Session = nil end
    for i = #self.Sessions, 1, -1 do
        if self.Sessions[i].Character ~= character then table.remove(self.Sessions, i) end
    end
end

function Transport:Destroy()
    if self.Destroyed then return end
    self:Cancel()
    -- A dispatched InvokeServer cannot be unsent. Attempt an owned release;
    -- the caller must not interpret destruction as a server acknowledgment.
    if self.Session and self.Session.Flight.Parent and self.Session.Flight.Value then
        self:Stop(function(fn) coroutine.wrap(fn)() end)
    end
    self.Destroyed = true
    self.Session = nil; table.clear(self.Sessions)
end
return Transport

end)()
local prepareGravity=(function()
-- Equip before looking for tool-created values/remotes. Never dispatch a skill here.
return function(tool,humanoid,character,validate,active)
    if not tool or not tool.Parent then return false,'Gravity tool unavailable'end
    if not humanoid or humanoid.Health<=0 or humanoid.Sit then return false,'Living, unseated character required'end
    local level=tool:FindFirstChild('Level')
    if level and tonumber(level.Value)and tonumber(level.Value)<50 then return false,'Gravity mastery 50 is required'end
    local previous=character:FindFirstChildOfClass('Tool')
    local changed=tool.Parent~=character
    if changed then
        local ok,why=pcall(humanoid.EquipTool,humanoid,tool)
        if not ok then return false,'Could not equip Gravity: '..tostring(why)end
    end
    local deadline=os.clock()+(changed and 2 or 0)
    local ok,why
    repeat
        if active and not active()then ok,why=false,'Gravity preparation cancelled';break end
        if humanoid.Parent~=character or humanoid.Health<=0 or not tool.Parent then ok,why=false,'Character or tool changed during preparation';break end
        if tool.Parent~=character then ok,why=false,'Gravity must remain equipped during preparation';break end
        ok,why=validate(tool,humanoid)
        if ok then return true,why end
        if os.clock()>=deadline then break end
        task.wait(.05)
    until false
    if changed and previous and previous.Parent and tool.Parent==character and humanoid.Parent==character and humanoid.Health>0 then
        pcall(humanoid.EquipTool,humanoid,previous)
    end
    return false,why
end

end)()
local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local LocalPlayer = Players.LocalPlayer
local transport = NativeGravity.new(task.spawn)
local CONFIG = {TpEnabled = false, FCooldown = 4, TpTriggerDistance = 35, WaterMinY = 8,
    MaxTargetTime = 6.5, DeadCacheDuration = 10}
local destination = {Mode = 'Automatic', Player = 'None'}
local control, widget, onChanged, session, lastError
local phase, nextCast, elapsed, cursor = 'Off', 0, 0, 0
local skipped = {}
local destroyed = false
local prepareVersion=0
local api = {Config = CONFIG}
local function character()
    local char = LocalPlayer.Character
    return char, char and char:FindFirstChild('HumanoidRootPart'), char and char:FindFirstChildOfClass('Humanoid')
end
local function tool()
    local char, bag = LocalPlayer.Character, LocalPlayer:FindFirstChildOfClass('Backpack')
    for _, container in {char or false, bag or false} do
        if container then for _, item in container:GetChildren() do
            if item:IsA('Tool') and item.Name:lower():find('gravity', 1, true) then return item end
        end end
    end
end
local function trueFlag(owner, name)
    if not owner then return false end
    if owner:GetAttribute(name) == true then return true end
    local flag = owner:FindFirstChild(name)
    return flag and flag:IsA('BoolValue') and flag.Value == true or false
end
local function rootOf(player, automatic)
    if not player or player == LocalPlayer or not player.Parent then return nil end
    local char = player.Character
    local root = char and char:FindFirstChild('HumanoidRootPart')
    local hum = char and char:FindFirstChildOfClass('Humanoid')
    if not root or not hum or hum.Health <= 0 then return nil end
    if automatic then
        if char:FindFirstChildOfClass('ForceField') then return nil end
        for _, name in {'SafeZone', 'InSafeZone', 'PvpDisabled', 'SpawnIn'} do
            if trueFlag(char, name) or trueFlag(player, name) then return nil end
        end
    end
    return root
end
local function target()
    if destination.Mode == 'Island' then return destination.IslandFrame and destination.IslandFrame.Position end
    if destination.Mode == 'Player' then
        local root = rootOf(Players:FindFirstChild(destination.Player), false)
        return root and root.Position
    end
    local list = Players:GetPlayers()
    for _ = 1, #list do
        cursor = cursor % #list + 1
        local player = list[cursor]
        local root = rootOf(player, true)
        if root and (not skipped[player] or os.clock() >= skipped[player]) then return root.Position, player end
    end
end
local function cooling(gravity)
    local pg = LocalPlayer:FindFirstChildOfClass('PlayerGui')
    local main = pg and pg:FindFirstChild('Main')
    local skills = main and main:FindFirstChild('Skills')
    local panel = skills and gravity and skills:FindFirstChild(gravity.Name)
    local row = panel and panel:FindFirstChild('F')
    local bar = row and row:FindFirstChild('Cooldown')
    return bar and bar:IsA('GuiObject') and bar.Visible and (math.abs(bar.Size.X.Scale) > .002 or math.abs(bar.Size.X.Offset) > 1) or false
end
local function sync()
    if control and control:Get() ~= CONFIG.TpEnabled then control:Set(CONFIG.TpEnabled, true) end
    if not CONFIG.TpEnabled then
        if widget then widget:Destroy(); widget = nil end
    elseif control and not WinterSoulWindow.Destroyed and (not widget or widget.Destroyed) then
        widget = WinterSoulWindow:CreateWidget({Id = 'GravityTP', Label = 'Gravity TP', Type = 'Toggle',
            Control = control, Default = true, Callback = api.SetEnabled})
    end
    if onChanged then onChanged(CONFIG.TpEnabled) end
end
local function fail(reason)
    lastError = tostring(reason)
    CONFIG.TpEnabled = false
    transport:Cancel()
    phase = session and 'Recovering owned flight' or 'Off'
    sync()
    if not WinterSoulWindow.Destroyed then WinterSoulWindow:Notify('Gravity TP', lastError:sub(1, 170)) end
end
function api.CanStart()
    prepareVersion+=1;local version=prepareVersion
    local char, _, hum = character()
    local ok, why = prepareGravity(tool(),hum,char,function(t,h)return transport:Validate(t,h)end,function()return not destroyed and prepareVersion==version and LocalPlayer.Character==char end)
    if not ok then return false, why end
    if destination.Mode == 'Player' and not rootOf(Players:FindFirstChild(destination.Player), false) then
        return false, 'Choose a living player currently in this server.'
    end
    if destination.Mode == 'Island' and not destination.IslandFrame then return false, 'Choose a Gravity island.' end
    return true
end
function api.SetEnabled(enabled)
    if enabled then local ok, why = api.CanStart(); assert(ok, why); lastError = nil end
    CONFIG.TpEnabled = enabled == true
    if not CONFIG.TpEnabled then prepareVersion+=1;transport:Cancel() end
    phase = CONFIG.TpEnabled and 'Waiting for destination' or (session and 'Recovering owned flight' or 'Off')
    sync()
end
local function changeSelection()
    if session then session.Cancelled = true; transport:Cancel() end
    table.clear(skipped)
end
function api.SetMode(mode)
    assert(mode == 'Automatic' or mode == 'Player' or mode == 'Island', 'Choose a Gravity destination mode.')
    destination.Mode = mode; changeSelection()
end
function api.SelectPlayer(name) destination.Player = name; changeSelection() end
function api.SetIsland(frame, name)
    assert(typeof(frame) == 'CFrame', 'Choose an island in the selected sea.')
    destination.IslandFrame, destination.IslandName = frame, 'Island: ' .. name
    changeSelection()
end
function api.AttachControl(value, changed) control, onChanged = value, changed; sync() end
function api.IsEnabled() return CONFIG.TpEnabled end
function api.GetStatus()
    return {Enabled = CONFIG.TpEnabled, Busy = session ~= nil, Error = lastError, Phase = phase,
        Mode = destination.Mode, Player = destination.Player, Island = destination.IslandName,
        Cooldown = math.max(0, nextCast - os.clock()), Pending = transport:Pending()}
end
local function step()
    local now = os.clock()
    local char, root, hum = character()
    transport:DiscardCharacter(char)
    if session then
        local s = session
        if s.Character ~= char or not root or not hum or hum.Health <= 0 then
            session = nil; phase = CONFIG.TpEnabled and 'Waiting for character' or 'Off'; return
        end
        if s.Flight.Parent and s.Flight.Value then
            s.SawFlight = true; s.QuietSince = nil
            phase = 'Flight active; waiting for native cast completion and exit'
            if not s.LastStop or now - s.LastStop >= .2 then transport:Stop(); s.LastStop = now end
        elseif transport:Pending() == 0 then
            if not s.SawFlight and now - s.At < .3 then return end
            if cooling(s.Tool) then phase = 'Flight ended; waiting for F cooldown'; return end
            s.QuietSince = s.QuietSince or now
            if now - s.QuietSince < .25 then return end
            local near = (root.Position - s.Goal.Position).Magnitude <= 120
            transport:Finish(); session = nil
            nextCast = now + ((s.SawFlight and near) and CONFIG.FCooldown or 1.5)
            if s.Player then skipped[s.Player] = now + CONFIG.DeadCacheDuration end
            if not s.Cancelled and (not s.SawFlight or not near) then
                lastError = 'Gravity did not confirm arrival; retrying after recovery.'
                phase = lastError
            else phase = CONFIG.TpEnabled and 'Arrived; Gravity flight ended' or 'Off' end
            return
        end
        if now - s.At > 6 and not s.Warned then
            s.Warned = true
            fail('Gravity response timed out; activation paused while owned flight cleanup continues.')
        end
        return
    end
    if not CONFIG.TpEnabled then return end
    if not char or not root or not hum or hum.Health <= 0 then phase = 'Waiting for character'; return end
    if now < nextCast then phase = 'Waiting for Gravity recovery'; return end
    local gravity = tool()
    if gravity and gravity.Parent~=char then hum:EquipTool(gravity);phase='Equipping Gravity';return end
    local ok, why = transport:Validate(gravity, hum)
    if not ok then fail(why);return end
    if gravity.InFlight.Value then
        local adopted = transport:Adopt(gravity, hum, root)
        session = adopted; session.At = now; session.Goal = root.CFrame; session.SawFlight = true
        phase = 'Recovering existing Gravity flight'; return
    end
    if cooling(gravity) then phase = 'Waiting for Gravity F cooldown'; return end
    local pos, player = target()
    if not pos then phase = 'Waiting for selected destination'; return end
    if (pos - root.Position).Magnitude <= CONFIG.TpTriggerDistance then
        if player then skipped[player] = now + CONFIG.DeadCacheDuration end
        phase = 'At destination'; return
    end
    local goal = root.CFrame.Rotation + Vector3.new(pos.X, math.max(CONFIG.WaterMinY, pos.Y + 3), pos.Z)
    session = transport:Begin(gravity, hum, root, goal, pos)
    session.At, session.Player = now, player
    phase = 'Native Gravity cast sent; waiting for InFlight'
end
local heartbeat = Scope:Connect(RunService.Heartbeat, function(dt)
    elapsed += dt
    if elapsed < .05 then return end
    elapsed = 0
    local ok, why = pcall(step)
    if not ok then fail(why) end
end)
function api.Destroy()
    if destroyed then return end
    destroyed = true;prepareVersion+=1;CONFIG.TpEnabled = false
    sync(); heartbeat:Disconnect(); transport:Destroy(); session = nil
end
Scope.Hooks[#Scope.Hooks + 1] = api.Destroy
return api
