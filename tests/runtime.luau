-- Headless Roblox mock with real Roblox datatypes from Lune.
local roblox,luau,serde,fs=require('@lune/roblox'),require('@lune/luau'),require('@lune/serde'),require('@lune/fs')
local Runtime={}
function Runtime.new(options)
    options=options or {}
    local env={}
    for _,key in ipairs({'Color3','Vector2','Vector3','UDim','UDim2','Enum','CFrame','ColorSequence','ColorSequenceKeypoint','NumberSequence','NumberSequenceKeypoint','NumberRange','Font'}) do env[key]=roblox[key] end
    local pending,now={},0
    local updateTweens=function()end
    local function signal()
        local s={Listeners={}}
        function s:Connect(fn)
            local c={Connected=true};function c:Disconnect() self.Connected=false end
            self.Listeners[#self.Listeners+1]={c,fn};return c
        end
        function s:Fire(...) for _,listener in ipairs(table.clone(self.Listeners)) do if listener[1].Connected then listener[2](...) end end end
        function s:Once(fn) local c;c=self:Connect(function(...) c:Disconnect();fn(...) end);return c end
        function s:Wait() return coroutine.yield() end
        return s
    end
    env.Random={new=function()
        return {NextNumber=function(_,a,b)if a==nil then return math.random()end;return a+math.random()*((b or 1)-a)end,NextInteger=function(_,a,b)return math.random(a,b)end}
    end}
    env.task={}
    function env.task.spawn(fn,...)
        local thread=type(fn)=='thread' and fn or coroutine.create(fn)
        local ok,err=coroutine.resume(thread,...);assert(ok,err);return thread
    end
    function env.task.delay(delay,fn,...)
        local thread=coroutine.create(fn);pending[#pending+1]={Due=now+delay,Thread=thread,Args=table.pack(...)};return thread
    end
    function env.task.defer(fn,...) return env.task.delay(0,fn,...) end
    function env.task.wait(delay)
        pending[#pending+1]={Due=now+(delay or 1/60),Thread=coroutine.running(),Args=table.pack(delay or 1/60)}
        return coroutine.yield()
    end
    function env.task.cancel(thread) if coroutine.status(thread)~='dead' then coroutine.close(thread) end end
    function env.advance(seconds)
        local target=now+seconds;local count=0
        while true do
            table.sort(pending,function(a,b) return a.Due<b.Due end)
            if not pending[1] or pending[1].Due>target then break end
            local event=table.remove(pending,1);now=event.Due;updateTweens(now)
            if coroutine.status(event.Thread)=='suspended' then env.task.spawn(event.Thread,table.unpack(event.Args,1,event.Args.n)) end
            count+=1;assert(count<10000,'Unsettled scheduler')
        end
        now=target;updateTweens(now)
    end
    env.os=setmetatable({clock=function() return now end},{__index=os});env.tick=function() return now end
    env.warn=function(...) if options.verbose then print('WARN',...) end end
    local eventNames={Unequipped=true,Died=true,Event=true,TeleportInitFailed=true,OnTeleport=true,Seated=true,Idled=true,ChildAdded=true,ChildRemoved=true,Destroying=true,AncestryChanged=true,InputBegan=true,InputEnded=true,InputChanged=true,MouseButton1Click=true,Activated=true,MouseEnter=true,MouseLeave=true,FocusLost=true,Focused=true,Changed=true,WindowFocusReleased=true,RenderStepped=true,Heartbeat=true,PlayerAdded=true,PlayerRemoving=true,CharacterAdded=true,CharacterRemoving=true,Stepped=true,JumpRequest=true,AnimationPlayed=true,HealthChanged=true,DescendantAdded=true,DescendantRemoving=true,Completed=true}
    local methods,meta={},{}
    local allInstances = {}
    function methods:Play(...)if self._properties.Play then return self._properties.Play(self,...)end;self.IsPlaying=true end
    function methods:Stop(...)if self._properties.Stop then return self._properties.Stop(self,...)end;self.IsPlaying=false end
    function methods:Emit(count)self.Emitted=(self.Emitted or 0)+count end
    function methods:Fire(...)local event=self._events.Event;if event then event:Fire(...)end end
    function methods:GetChildren() return table.clone(self._children) end
    function methods:GetDescendants()
        local result={};local function visit(parent) for _,child in ipairs(parent._children) do result[#result+1]=child;visit(child) end end
        visit(self);return result
    end
    function methods:FindFirstChild(name,recursive) for _,child in ipairs(recursive and self:GetDescendants() or self._children) do if child.Name==name then return child end end end
    function methods:WaitForChild(name) return self:FindFirstChild(name) end
    function methods:FindFirstChildOfClass(class) for _,child in ipairs(self._children) do if child:IsA(class) then return child end end end
    function methods:FindFirstChildWhichIsA(class,recursive)
        for _,child in ipairs(recursive and self:GetDescendants()or self._children)do if child:IsA(class)then return child end end
    end
    function methods:Clone()
        local mapping={}
        local function copy(source)
            local target=env.Instance.new(source.ClassName);mapping[source]=target
            for key,value in pairs(source._properties)do if key~='Parent'and key~='ClassName'and key~='PreviewId'then target[key]=value end end
            for key,value in pairs(source._attributes)do target:SetAttribute(key,value)end
            for _,child in ipairs(source:GetChildren())do copy(child).Parent=target end
            return target
        end
        local result=copy(self)
        for source,target in pairs(mapping)do for key,value in pairs(source._properties)do if mapping[value]then target[key]=mapping[value]end end end
        return result
    end
    function methods:GetPivot()return self.PrimaryPart and self.PrimaryPart.CFrame or env.CFrame.new()end
    function methods:PivotTo(cf)
        if self._properties.PivotTo then return self._properties.PivotTo(self,cf)end
        local delta=cf*self:GetPivot():Inverse()
        for _,part in ipairs(self:GetDescendants())do if part:IsA('BasePart')then part.CFrame=delta*part.CFrame end end
    end
    function methods:GetBoundingBox()
        local size=env.Vector3.zero
        for _,part in ipairs(self:GetDescendants())do if part:IsA('BasePart')then size=env.Vector3.new(math.max(size.X,part.Size.X),math.max(size.Y,part.Size.Y),math.max(size.Z,part.Size.Z))end end
        return self:GetPivot(),size
    end
    function methods:GetScale()return self._properties.ModelScale or 1 end
    function methods:ScaleTo(scale)
        local ratio=scale/self:GetScale();self.ModelScale=scale
        for _,part in ipairs(self:GetDescendants())do if part:IsA('BasePart')then part.Size=part.Size*ratio end end
    end
    function methods:FindFirstAncestorWhichIsA(class) local p=self.Parent;while p do if p:IsA(class) then return p end;p=p.Parent end end
    methods.FindFirstAncestorOfClass=methods.FindFirstAncestorWhichIsA
    function methods:IsA(class)
        if class=='ValueBase' then return ({BoolValue=true,IntValue=true,NumberValue=true,StringValue=true,ObjectValue=true,Vector3Value=true,CFrameValue=true,Color3Value=true})[self.ClassName]or false end
        if class=='BasePart' then return ({Part=true,MeshPart=true,UnionOperation=true,TrussPart=true,WedgePart=true,CornerWedgePart=true,Seat=true,VehicleSeat=true})[self.ClassName] or false end
        if class=='LuaSourceContainer'then return self.ClassName=='LocalScript'or self.ClassName=='Script'or self.ClassName=='ModuleScript'end
        if class=='JointInstance'then return self.ClassName=='Weld'or self.ClassName=='Motor6D'end
        if class=='Constraint'then return self.ClassName=='WeldConstraint'end
        if class=='GuiButton' then return self.ClassName=='TextButton' or self.ClassName=='ImageButton' end
        if class=='GuiObject' then return ({CanvasGroup=true,ViewportFrame=true,Frame=true,ScrollingFrame=true,TextButton=true,ImageButton=true,TextLabel=true,ImageLabel=true,TextBox=true})[self.ClassName] or false end
        return self.ClassName==class or class=='Instance'
    end
    function methods:GetPropertyChangedSignal(key) self._events[key]=self._events[key] or signal();return self._events[key] end
    function methods:Destroy()
        if self._destroyed then return end
        self._destroyed=true
        if self._events.Destroying then self._events.Destroying:Fire() end
        for _,child in ipairs(self:GetChildren()) do child:Destroy() end
        self.Parent=nil
        for _,event in pairs(self._events) do for _,listener in ipairs(event.Listeners) do listener[1]:Disconnect() end end
    end
    function methods:ClearAllChildren() for _,child in ipairs(self:GetChildren()) do child:Destroy() end end
    function methods:GetAttributeChangedSignal(key)return self:GetPropertyChangedSignal('Attribute/'..key)end
    function methods:SetAttribute(key,value)
        local before=self._attributes[key];self._attributes[key]=value
        if before~=value and self._events['Attribute/'..key]then self._events['Attribute/'..key]:Fire()end
    end
    function methods:GetAttribute(key) return self._attributes[key] end
    function methods:CaptureFocus() self._focused=true end
    function methods:ReleaseFocus() self._focused=false end
    function methods:GetFullName() return self.Name end
    function methods:IsDescendantOf(ancestor) local parent=self.Parent;while parent do if parent==ancestor then return true end;parent=parent.Parent end;return false end
    meta.__index=function(o,key)
        if methods[key] then return methods[key] end
        if eventNames[key] then o._events[key]=o._events[key] or signal();return o._events[key] end
        local value=o._properties[key];if value~=nil then return value end
        if key=='AbsoluteSize' then return env.Vector2.new(400,40) end
        if key=='AbsolutePosition' or key=='AbsoluteContentSize' or key=='CanvasPosition' or key=='TextBounds' then return env.Vector2.zero end
        if key=='Visible' or key=='Active' or key=='Selectable' or key=='Interactable' or key=='TextEditable' or key=='Enabled' then return true end
        if key=='Text' then return '' end
        if key=='Rotation' or key=='BackgroundTransparency' then return 0 end
        if key=='Position'and methods.IsA(o,'BasePart')then local frame=o._properties.CFrame;return frame and frame.Position or env.Vector3.zero end
        if key=='Size' or key=='Position' then return env.UDim2.new() end
        if key=='Scale' then return 1 end
        return methods.FindFirstChild(o,key)
    end
    meta.__newindex=function(o,key,value)
        local previous=o._properties[key]
        if key=='Parent' then
            if previous then local index=table.find(previous._children,o);if index then table.remove(previous._children,index) end end
            if value then value._children[#value._children+1]=o end
        end
        o._properties[key]=value
        if previous~=value and o._events[key] then o._events[key]:Fire() end
    end
    env.Instance={new=function(class,parent)
        local o=setmetatable({_properties={ClassName=class,Name=class},_children={},_events={},_attributes={}},meta)
        allInstances[#allInstances + 1] = o; o._properties.PreviewId = tostring(#allInstances)
        o.Parent=parent;return o
    end}
    env.typeof=function(value) if getmetatable(value)==meta then return 'Instance' end;return typeof(value) end
    env.TweenInfo={new=function(...) return {...} end}
    local services={}
    for _,name in ipairs({'CoreGui','Players','UserInputService','RunService','Workspace','HttpService','GuiService','TextService','Lighting','ReplicatedStorage','ContentProvider','SoundService'}) do services[name]=env.Instance.new(name) end
    services.UserInputService.GetFocusedTextBox=function() return nil end
    services.UserInputService.IsKeyDown=function() return false end
    services.UserInputService.GetMouseLocation=function() return env.Vector2.zero end
    services.GuiService.GetGuiInset=function() return env.Vector2.zero,env.Vector2.zero end
    services.RunService.IsStudio=function() return true end
    services.TextService.GetTextSize=function() return env.Vector2.new(80,14) end
    services.TweenService={Create=function(_,o,_,properties)
        return {Completed=signal(),Play=function() for key,value in pairs(properties) do o[key]=value end end,Cancel=function() end}
    end}
    if options.timedTweens then
        local active={}
        updateTweens=function(time)
            for tween,state in pairs(table.clone(active))do
                if not active[tween]then continue end
                local elapsed=time-state.Started;local duration=math.max(state.Duration,.001)
                local ratio=state.Repeat and(elapsed%duration)/duration or math.clamp(elapsed/duration,0,1)
                for key,goal in pairs(state.Goals)do
                    local start=state.From[key]
                    if type(start)=='number'then state.Object[key]=start+(goal-start)*ratio
                    else state.Object[key]=start:Lerp(goal,ratio)end
                end
                if not state.Repeat and elapsed>=duration then active[tween]=nil;tween.Completed:Fire(env.Enum.PlaybackState.Completed)end
            end
        end
        services.TweenService.Create=function(_,object,info,properties)
            local tween={Completed=signal()}
            function tween:Play()
                local from={};for key in pairs(properties)do from[key]=object[key]end
                active[self]={Object=object,From=from,Goals=properties,Started=now,Duration=info[1],Repeat=info[4]==-1}
            end
            function tween:Cancel()active[self]=nil end
            function tween:Destroy()active[self]=nil end
            return tween
        end
    end
    local player=env.Instance.new('Player');env.Instance.new('PlayerGui',player)
    player.UserId=123;player.Name='TestPlayer';player.DisplayName='Test Player'
    services.Players.LocalPlayer=player;services.Players.GetPlayers=function() return {player} end
    services.Players.GetUserThumbnailAsync=function() return 'rbxassetid://0',true end
    services.Workspace.CurrentCamera=env.Instance.new('Camera');services.Workspace.CurrentCamera.ViewportSize=env.Vector2.new(1280,720)
    services.HttpService.JSONEncode=function(_,data) return serde.encode('json',data) end
    services.HttpService.JSONDecode=function(_,data) return serde.decode('json',data) end
    services.HttpService.GenerateGUID=function() return 'test-guid' end
    env.game={PlaceId=1,GameId=2,GetService=function(_,name) return (services[name] or (function() services[name]=env.Instance.new(name);return services[name] end)()) end};env.workspace=services.Workspace
    env._G={};env.getgenv=function() return env._G end
    local files,writes={},{}
    if options.filesystem~=false then
        env.writefile=function(path,content) if options.failWrite then error('disk unavailable') end;files[path]=content;writes[path]=(writes[path] or 0)+1 end
        env.readfile=function(path) return assert(files[path],'missing file') end
        env.isfile=function(path) return files[path]~=nil end
        env.makefolder=function(path) files[path]=true end;env.isfolder=function(path) return files[path]==true end
        env.delfile=function(path) files[path]=nil end
        env.listfiles=function(folder) local result={};for path,value in pairs(files) do if type(value)=='string' and path:sub(1,#folder+1)==folder..'/' then result[#result+1]=path end end;return result end
    end
    local root=env.Instance.new('ModuleScript');root.Name='WinterSoul'
    env.require=function() error('Load the standalone UI through rt:Run') end
    local rt={Env=env,Services=services,Files=files,Writes=writes,Root=root,Instances=allInstances}
    function rt:Run(source, name)
        return luau.load(source,{debugName=name or "test",environment=env})()
    end
    function rt:CountInputListeners()
        local count=0;for _,event in pairs(services.UserInputService._events) do for _,listener in ipairs(event.Listeners) do if listener[1].Connected then count+=1 end end end;return count
    end
    return rt
end
return Runtime
