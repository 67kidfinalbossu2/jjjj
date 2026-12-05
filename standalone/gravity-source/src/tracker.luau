-- Gravity-only chase adapted from RJRHub/AutoBounty (realkismile).
-- Preserve its sampled prediction, orbit and pullback correction; own the connection
-- and reuse a CFrame cursor instead of allocating a hidden Part for every chase.
return function(adapter,engine,services)
    local c=adapter.Settings
    local tracker={Steps=0}
    local accessorySpeeds={PilotHelmet=320,HunterCapeBlack=300}
    local link,token,sample,cursor,lastSet,angle,nextOffset
    local function stop()
        if link then link:Disconnect();link=nil end
        token,sample,cursor,lastSet,angle,nextOffset=nil,nil,nil,nil,nil,nil
    end
    local function step(dt)
        local char,root,hum=adapter:Character()
        local target=engine.Snapshot and engine.Snapshot.Target
        local targetHum=target and target.Token and target.Token:FindFirstChildOfClass('Humanoid')
        local gravity=adapter:GravityTool();local flight=gravity and gravity:FindFirstChild('InFlight')
        if not engine.Running or engine.Transfer or engine.Retreating or engine.Hopping
            or not root or not hum or hum.Health<=0 or not target or target.Token~=token
            or not targetHum or targetHum.Health<=0 or not target.Root.Parent
            or(flight and flight.Value)then stop();return end
        local position=target.Root.Position;local now=os.clock();local velocity=Vector3.zero
        if sample then
            local interval=now-sample.At;local delta=position-sample.Position
            if interval>0 and interval<1 and delta.Magnitude<=300 then velocity=delta/interval end
        end
        if not sample or now-sample.At>=.08 then sample={At=now,Position=position}end
        if not nextOffset or now>=nextOffset then angle=math.random()*math.pi*2;nextOffset=now+.7 end
        local goal=target.Root.CFrame+velocity*.162+Vector3.new(math.cos(angle)*10,0,math.sin(angle)*10)
        local floor=c.WaterMinY
        local map=services.Workspace:FindFirstChild('Map');local water=map and map:FindFirstChild('WaterBase-Plane')
        if water and water:IsA('BasePart')then floor=math.max(floor,water.Position.Y+water.Size.Y*.5+12)end
        goal=goal.Rotation+Vector3.new(goal.Position.X,math.max(floor,goal.Position.Y),goal.Position.Z)
        if not cursor or(lastSet and(root.Position-lastSet).Magnitude>10)then cursor=root.CFrame end
        local transformed=char:FindFirstChild('RaceTransformed')
        local speed=transformed and transformed.Value and math.max(c.TweenSpeed,250)or c.TweenSpeed
        for name,value in pairs(accessorySpeeds)do
            local accessory=char:FindFirstChild(name)
            if accessory and accessory:IsA('Accessory')then speed=math.max(speed,value)end
        end
        local delta=goal.Position-cursor.Position;local distance=delta.Magnitude
        local stride=math.max(1,speed)*math.clamp(dt or 1/60,0,.1)
        cursor=distance<=stride and goal or CFrame.new(cursor.Position+delta.Unit*stride)*goal.Rotation
        root.CFrame=cursor;root.AssemblyLinearVelocity=Vector3.zero;root.AssemblyAngularVelocity=Vector3.zero
        lastSet=cursor.Position;tracker.Steps+=1
    end
    function tracker.Chase()
        local target=engine.Snapshot and engine.Snapshot.Target
        if not target then stop();return end
        if token~=target.Token then stop();token=target.Token end
        if not link then
            local _,root=adapter:Character();cursor=root and root.CFrame
            link=services.RunService.Stepped:Connect(function(_,dt)
                local ok,why=pcall(step,dt)
                if not ok then stop();engine:Fault('Gravity tracker: '..tostring(why))end
            end)
        end
    end
    tracker.Stop=stop;tracker.Destroy=stop
    return tracker
end
