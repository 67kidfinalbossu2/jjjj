-- Gravity-only version of Darling's follow/release pulse tracker.
-- One owned physics connection; no tween, orbit, timer tasks or nearest-target rescan.
return function(adapter,engine,services)
    local c=adapter.Settings
    local tracker={Steps=0,Following=false,Interval=.3}
    local link,token,started
    local function stop()
        if link then link:Disconnect();link=nil end
        token,started=nil,nil;tracker.Following=false
    end
    local function step()
        local _,root,hum=adapter:Character()
        local target=engine.Snapshot and engine.Snapshot.Target
        local targetHum=target and target.Token and target.Token:FindFirstChildOfClass('Humanoid')
        local gravity=adapter:GravityTool();local flight=gravity and gravity:FindFirstChild('InFlight')
        if not engine.Running or engine.Transfer or engine.Retreating or engine.Hopping or engine.V4Reserved
            or not root or not hum or hum.Health<=0 or not target or target.Token~=token
            or not targetHum or targetHum.Health<=0 or not target.Root.Parent
            or(flight and flight.Value)then stop();return end
        tracker.Following=math.floor((os.clock()-started+1e-6)/tracker.Interval)%2==0
        if not tracker.Following then return end
        local goal=target.Root.CFrame*CFrame.new(0,0,3.5)
        local floor=c.WaterMinY
        local map=services.Workspace:FindFirstChild('Map');local water=map and map:FindFirstChild('WaterBase-Plane')
        if water and water:IsA('BasePart')then floor=math.max(floor,water.Position.Y+water.Size.Y*.5+12)end
        root.CFrame=goal.Rotation+Vector3.new(goal.Position.X,math.max(floor,goal.Position.Y),goal.Position.Z)
        root.AssemblyLinearVelocity=target.Root.AssemblyLinearVelocity or Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero;tracker.Steps+=1
    end
    function tracker.Chase()
        local target=engine.Snapshot and engine.Snapshot.Target
        if not target then stop();return end
        if token~=target.Token then stop();token=target.Token end
        if not link then
            started=os.clock();tracker.Following=true
            link=services.RunService.Stepped:Connect(function()
                local ok,why=pcall(step)
                if not ok then stop();engine:Fault('Gravity pulse tracker: '..tostring(why))end
            end)
        end
    end
    tracker.Stop=stop;tracker.Destroy=stop
    return tracker
end
