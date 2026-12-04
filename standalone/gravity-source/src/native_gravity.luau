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
