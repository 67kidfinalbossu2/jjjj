-- Port of Sweet-Bounty-fixed.lua's hop flow: native UI/browser, public API,
-- TeleportService fallback, combat wait, acknowledgment and retry.
local Hop = {}
Hop.__index = Hop

function Hop.new(adapter)
    local self=setmetatable({Adapter=adapter,Generation=0,Visited={},Connections={},Active=false},Hop)
    local teleport=adapter.S.TeleportService
    if teleport and teleport.TeleportInitFailed then
        table.insert(self.Connections,teleport.TeleportInitFailed:Connect(function(who,result,message)
            if self.Active and who==adapter.Player and self.Expected then
                self.Failure=tostring(message or result);self.Started=false
                adapter.HopStatus='Teleport rejected: '..self.Failure
            end
        end))
    end
    if adapter.Player.OnTeleport then
        table.insert(self.Connections,adapter.Player.OnTeleport:Connect(function(state)
            if not self.Active or not self.Expected then return end
            if state==Enum.TeleportState.Failed then self.Failure='Teleport failed';self.Started=false
            elseif state==Enum.TeleportState.RequestedFromServer or state==Enum.TeleportState.Started
                or state==Enum.TeleportState.WaitingForServer or state==Enum.TeleportState.InProgress then
                self.Started=true;adapter.HopStatus='Teleport handoff received'
            end
        end))
    end
    return self
end

function Hop:Valid(generation)
    return self.Active and self.Adapter.Alive and self.Generation==generation
end

function Hop:RestoreBrowser()
    local saved=self.BrowserUI;self.BrowserUI=nil
    if saved then pcall(function()
        saved.Screen.Enabled=saved.Enabled;saved.Frame.Visible=saved.Visible;saved.Frame.Position=saved.Position
        if saved.Scroll then saved.Scroll.CanvasPosition=saved.Canvas end
    end)end
end

function Hop:Cancel()
    self.Generation+=1;self.Active=false
    self:RestoreBrowser()
    self.Adapter.HopStatus=nil
end

function Hop:Wait(generation,seconds,stop)
    local deadline=os.clock()+seconds
    repeat
        if not self:Valid(generation)then return false end
        if stop and stop()then return true end
        if os.clock()>=deadline then return true end
        task.wait(.1)
    until false
end

function Hop:BeforeJoin(generation)
    while self:Valid(generation)and self.Adapter:InCombat()do
        self.Adapter.HopStatus='Waiting for combat to end · ascending'
        task.wait(.1)
    end
    if not self:Valid(generation)then return false end
    if self.Adapter.ShouldHop and not self.Adapter.ShouldHop()then self:Cancel();return false end
    return true
end

function Hop:BrowserCall(generation,browser,...)
    if self.BrowserPending then return false,'Native browser still responding',true end
    local args=table.pack(...);local call={Done=false}
    self.BrowserPending=call
    task.spawn(function()
        if not self:Valid(generation)then call.Done=true;self.BrowserPending=nil;return end
        call.Ok,call.Result=pcall(browser.InvokeServer,browser,table.unpack(args,1,args.n))
        call.Done=true
        if self.BrowserPending==call then self.BrowserPending=nil end
    end)
    self:Wait(generation,8,function()return call.Done or self.Started end)
    if self.Started then return true,nil,false end
    if not call.Done then return false,'Native browser did not respond',true end
    return call.Ok and call.Result~=false,call.Result,false
end

function Hop:Candidates(generation)
    local adapter,c=self.Adapter,self.Adapter.Settings
    local candidates,seen={},{}
    local function add(id,count,capacity)
        count,capacity=tonumber(count),tonumber(capacity)
        if type(id)~='string'or id==''or id==game.JobId or seen[id]then return end
        if count and(count<c.HopMinPlayers or count>c.HopMaxPlayers or(capacity and count>=capacity))then return end
        if self.Visited[id]and os.clock()-self.Visited[id]<1800 then return end
        seen[id]=true;table.insert(candidates,{Id=id,Count=count or 0})
    end
    local pg=adapter.Player:FindFirstChildOfClass('PlayerGui')
    local screen=pg and pg:FindFirstChild('ServerBrowser')
    local frame=screen and screen:FindFirstChild('Frame')
    if frame then
        local scroll=frame:FindFirstChild('ScrollingFrame')
        self.BrowserUI={Screen=screen,Frame=frame,Scroll=scroll,Enabled=screen.Enabled,
            Visible=frame.Visible,Position=frame.Position,Canvas=scroll and scroll.CanvasPosition}
        pcall(function()
            frame.Position=UDim2.new(2,0,0,0);frame.Visible=true;screen.Enabled=true
            if not self:Wait(generation,.15)then return end
            local total=scroll and math.max(0,scroll.AbsoluteCanvasSize.Y-scroll.AbsoluteSize.Y)or 0
            local stride=scroll and math.max(200,scroll.AbsoluteSize.Y*.9)or 400
            for index=0,math.min(50,math.ceil(total/stride))do
                if not self:Valid(generation)then return end
                if scroll then scroll.CanvasPosition=Vector2.new(0,math.min(total,index*stride))end
                if not self:Wait(generation,.05)then return end
                for _,join in screen:GetDescendants()do
                    if join:IsA('GuiButton')and join.Name=='Join'then
                        local label=join.Parent and join.Parent:FindFirstChild('TextLabel',true)
                        local count,capacity
                        if label then count,capacity=label.Text:match('Players:%s*(%d+)%s*/%s*(%d+)')end
                        add(join:GetAttribute('Job'),count,capacity)
                    end
                end
                if #candidates>0 then break end
            end
        end)
        self:RestoreBrowser()
    end
    local browser=adapter.S.ReplicatedStorage:FindFirstChild('__ServerBrowser')
    if #candidates==0 and browser and browser:IsA('RemoteFunction')then
        for page=1,15 do
            if not self:Valid(generation)then return candidates,browser end
            adapter.HopStatus='Reading native server page '..page
            local good,data,pending=self:BrowserCall(generation,browser,page)
            if good and type(data)=='table'then
                for id,info in pairs(data)do
                    if type(info)=='table'then add(info.Job or info.JobId or id,info.Count or info.playing,info.Capacity or info.MaxPlayers or info.maxPlayers)end
                end
            end
            if pending or #candidates>0 then break end
        end
    end
    if #candidates==0 then
        local cursor
        for _=1,6 do
            if not self:Valid(generation)then return candidates,browser end
            adapter.HopStatus='Reading public server list'
            local url='https://games.roblox.com/v1/games/'..game.PlaceId..'/servers/Public?sortOrder=Asc&limit=100&excludeFullGames=true'
            if cursor then url..='&cursor='..adapter.S.HttpService:UrlEncode(cursor)end
            local good,data=pcall(function()
                local fetch=request or http_request or(syn and syn.request)or(http and http.request)or(fluxus and fluxus.request)
                local raw
                if type(fetch)=='function'then
                    local response=fetch({Url=url,Method='GET'})
                    assert(tonumber(response.StatusCode or response.Status)==200,'Server list request failed')
                    raw=response.Body
                else raw=game:HttpGet(url,true)end
                return adapter.S.HttpService:JSONDecode(raw)
            end)
            if not self:Valid(generation)then return candidates,browser end
            if not good or type(data)~='table'then break end
            for _,info in data.data or{}do add(info.id,info.playing,info.maxPlayers)end
            cursor=data.nextPageCursor
            if #candidates>0 or type(cursor)~='string'or cursor==''then break end
            if not self:Wait(generation,.3)then break end
        end
    end
    table.sort(candidates,function(a,b)return a.Count==b.Count and a.Id<b.Id or a.Count>b.Count end)
    return candidates,browser
end

function Hop:Round(generation)
    local adapter=self.Adapter
    self.Started,self.Failure,self.Expected=false,nil,nil
    if adapter.QueueResume then
        local ok,why=pcall(adapter.QueueResume)
        if not ok then adapter.HopStatus='Resume queue unavailable: '..tostring(why)end
    end
    local candidates,browser=self:Candidates(generation)
    if not self:Valid(generation)then return false end
    if #candidates==0 then
        if not self:BeforeJoin(generation)then return false end
        self.Expected='public-matchmaking';self.Started,self.Failure=false,nil
        adapter.HopStatus='No filtered servers; requesting Roblox matchmaking'
        local ok,why=pcall(adapter.S.TeleportService.Teleport,adapter.S.TeleportService,game.PlaceId,adapter.Player)
        if not ok then self.Failure=tostring(why);return false end
        self:Wait(generation,10,function()return self.Started or self.Failure end)
        return self.Started==true
    end
    for index=1,math.min(#candidates,adapter.Settings.HopMaxAttempts)do
        if not self:BeforeJoin(generation)then return false end
        local chosen=candidates[index]
        self.Visited[chosen.Id]=os.clock();self.Expected=chosen.Id;self.Started,self.Failure=false,nil
        adapter.HopStatus='Joining server · attempt '..index
        if browser and not self.BrowserPending then
            local _,_,pending=self:BrowserCall(generation,browser,'teleport',chosen.Id)
            if self.Started then return true end
            if pending then adapter.HopStatus='Join service still responding; no overlapping join sent';return false end
            self:Wait(generation,.3,function()return self.Started or self.Failure end)
        end
        if self.Started then return true end
        if not self:BeforeJoin(generation)then return false end
        self.Failure=nil
        local ok,why=pcall(adapter.S.TeleportService.TeleportToPlaceInstance,adapter.S.TeleportService,game.PlaceId,chosen.Id,adapter.Player)
        if not ok then self.Failure=tostring(why)end
        self:Wait(generation,10,function()return self.Started or self.Failure end)
        if self.Started then return true end
        adapter.HopStatus=self.Failure or'Join timed out; trying another server'
        if not self:Wait(generation,.75)then return false end
    end
    return false
end

function Hop:Begin()
    if self.Active then return true end
    self.Generation+=1;local generation=self.Generation
    self.Active=true;self.Adapter.HopStatus='Preparing server hop · ascending'
    task.spawn(function()
        while self:Valid(generation)do
            if self.BrowserPending then
                self.Adapter.HopStatus='Waiting for outstanding native browser response'
                if not self:Wait(generation,.5)then break end
                continue
            end
            local ok,sent=pcall(self.Round,self,generation)
            self:RestoreBrowser()
            if not self:Valid(generation)then break end
            if ok and sent then
                self:Wait(generation,15,function()return self.Failure end)
            elseif not ok then self.Adapter.HopStatus='Server hop error: '..tostring(sent)end
            if not self:Valid(generation)then break end
            self.Adapter.HopStatus='Retrying server hop in 3s · ascending'
            if not self:Wait(generation,3)then break end
        end
        if self.Generation==generation then self.Active=false end
    end)
    return true
end

function Hop:Destroy()
    self:Cancel()
    for _,c in self.Connections do c:Disconnect()end
    table.clear(self.Connections)
end
return Hop
