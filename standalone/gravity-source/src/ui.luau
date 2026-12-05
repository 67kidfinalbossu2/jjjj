-- Compact independent dashboard. Updates are diffed; controls are built once.
return function(services, engine, adapter, settings, changed)
    local input, tween = services.UserInputService, services.TweenService
    local gui = Instance.new('ScreenGui')
    gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = 'DarlingGravityBounty', false, true
    gui.DisplayOrder = 1000
    local parent = services.Players.LocalPlayer:FindFirstChildOfClass('PlayerGui')
    local ok = pcall(function() gui.Parent = type(gethui) == 'function' and gethui() or services.CoreGui end)
    if not ok or not gui.Parent then gui.Parent = parent end
    local connections, tweens = {}, {}
    local ui = {Gui = gui, Minimized = false, SettingsOpen = false}
    local color = {Bg=Color3.fromRGB(18,23,30),Card=Color3.fromRGB(28,35,44),Line=Color3.fromRGB(51,61,73),
        Text=Color3.fromRGB(241,243,246),Muted=Color3.fromRGB(151,164,181),Green=Color3.fromRGB(173,218,191)}
    local function connect(signal, callback)
        local c=signal:Connect(callback);table.insert(connections,c);return c
    end
    local function make(class, properties, owner)
        local object=Instance.new(class)
        if object:IsA('GuiObject') then object.BorderSizePixel=0;object.AutoLocalize=false end
        for k,v in pairs(properties) do object[k]=v end
        object.Parent=owner;return object
    end
    local function round(object,radius)make('UICorner',{CornerRadius=UDim.new(0,radius or 14)},object)end
    local function border(object)make('UIStroke',{Color=color.Line,Transparency=.4,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},object)end
    local function text(owner,name,value,size,shade)
        return make('TextLabel',{Name=name,BackgroundTransparency=1,Text=value,TextColor3=shade or color.Text,
            Font=Enum.Font.GothamMedium,TextSize=size,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},owner)
    end
    local function place(object,x,y,w,h)object.Position=UDim2.fromOffset(x,y);object.Size=UDim2.fromOffset(w,h)end
    local function animate(object,props,time)
        if ui.Destroyed then return end
        local t=tween:Create(object,TweenInfo.new(time or .18,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),props)
        local finished
        finished=t.Completed:Connect(function()tweens[t]=nil;finished:Disconnect()end)
        tweens[t]=finished;t:Play()
    end
    local function button(owner,name,callback,light)
        local b=make('TextButton',{Name=name,Text=name,TextSize=13,Font=Enum.Font.GothamMedium,AutoButtonColor=true,
            BackgroundColor3=light and color.Text or color.Card,TextColor3=light and color.Bg or color.Text},owner)
        round(b,12)
        connect(b.Activated,function()local success,why=pcall(callback);if not success then engine:Fault(tostring(why))end end)
        return b
    end
    local main=make('CanvasGroup',{Name='Dashboard',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(520,348),BackgroundColor3=color.Bg,GroupTransparency=1},gui)
    round(main,20);border(main)
    local header=make('Frame',{Name='Header',BackgroundTransparency=1,Active=true},main)
    local title=text(header,'Title','Auto Bounty',16)
    local byline=text(header,'Byline','by Darling',11,color.Muted)
    local minimize=button(header,'−',function()ui:SetMinimized(true)end)
    local config=button(header,'Settings',function()ui.SettingsOpen=not ui.SettingsOpen;ui:Layout()end)
    local close=button(header,'×',function()if ui.OnUnload then ui.OnUnload()end end)
    local session=make('Frame',{Name='Session',BackgroundColor3=color.Card},main);round(session,14)
    local targetCard=make('Frame',{Name='Target',BackgroundColor3=color.Card},main);round(targetCard,14)
    local sessionTitle=text(session,'Caption','SESSION',10,color.Muted)
    local gained=text(session,'Earned','+0',29)
    local gainedLabel=text(session,'EarnedLabel','Bounty earned',11,color.Muted)
    local net=text(session,'Net','Net 0 · Lost 0',11,color.Muted)
    local runtime=text(session,'Time','00:00:00',12)
    local total=text(session,'Total','Total —',11,color.Muted)
    local targetTitle=text(targetCard,'Caption','TARGET',10,color.Muted)
    local avatar=make('ImageLabel',{Name='Avatar',BackgroundTransparency=1,Image=''},targetCard);round(avatar,20)
    local targetName=text(targetCard,'DisplayName','Searching',16)
    local username=text(targetCard,'Username','No target selected',10,color.Muted)
    local distance=text(targetCard,'Distance','Distance —',12)
    local health=text(targetCard,'Health','Health —',12)
    local bounty=text(targetCard,'Bounty','Bounty —',12)
    local counts=text(targetCard,'Counts','Transfers 0',11,color.Muted)
    local status=text(main,'Status','Ready · Start when you are ready',11,color.Muted)
    status.TextWrapped=true;status.TextTruncate=Enum.TextTruncate.None
    local log=text(main,'Log','',10,color.Muted)
    local start=button(main,'Start',function()
        adapter:CancelHop()
        if engine.Running or engine.StartPending then engine:Stop()else engine:Start()end
    end,true)
    local skip=button(main,'Skip target',function()engine:Skip()end)
    local hop=button(main,'Hop server',function()engine:RequestHop()end)
    local dock=button(gui,'Auto Bounty',function()ui:SetMinimized(false)end)
    dock.Visible=false;dock.AnchorPoint=Vector2.zero;place(dock,16,64,174,44);round(dock,22);border(dock)
    local options=make('ScrollingFrame',{Name='Settings',BackgroundColor3=color.Bg,ScrollBarThickness=3,
        ScrollingDirection=Enum.ScrollingDirection.Y,CanvasSize=UDim2.new(),Visible=false},main)
    local fields={};local rowY=4
    local function field(label,read,write,numeric,choices)
        local row=make('Frame',{Name=label,BackgroundColor3=color.Card},options);round(row,11)
        local caption=text(row,'Caption',label,12)
        local control
        if numeric then
            control=make('TextBox',{Text=tostring(read()),ClearTextOnFocus=false,TextSize=13,Font=Enum.Font.GothamMedium,
                BackgroundColor3=color.Bg,TextColor3=color.Text,PlaceholderText='Number',TextXAlignment=Enum.TextXAlignment.Center},row)
            connect(control.FocusLost,function()
                local number=tonumber(control.Text)
                if number then write(number);changed()end
                control.Text=tostring(read())
            end)
        elseif choices then
            control=button(row,read(),function()local index=table.find(choices,read())or 1;write(choices[index%#choices+1]);control.Text=read();changed()end)
        else
            control=button(row,read()and'On'or'Off',function()write(not read());control.Text=read()and'On'or'Off';changed()end)
        end
        round(control,9)
        fields[#fields+1]={Row=row,Caption=caption,Control=control,Y=rowY};rowY+=54
    end
    field('Join team',function()return settings.Team end,function(v)settings.Team=v end,false,{'Pirates','Marines'})
    field('Tween speed',function()return settings.TweenSpeed end,function(v)settings.TweenSpeed=math.clamp(v,50,1000)end,true)
    field('Minimum bounty',function()return settings.MinBounty end,function(v)settings.MinBounty=math.clamp(v,0,30000000)end,true)
    field('Minimum level',function()return settings.MinLevel end,function(v)settings.MinLevel=math.clamp(math.floor(v),0,10000)end,true)
    field('Camera aim',function()return settings.CameraAim end,function(v)settings.CameraAim=v end)
    field('Aimbot',function()return settings.Aimbot end,function(v)settings.Aimbot=v end)
    field('Auto Ken',function()return settings.AutoKen end,function(v)settings.AutoKen=v end)
    field('Auto Buso',function()return settings.AutoBuso end,function(v)settings.AutoBuso=v end)
    field('Auto V4',function()return settings.AutoV4 end,function(v)settings.AutoV4=v end)
    field('Auto enable PvP',function()return settings.AutoPvP end,function(v)settings.AutoPvP=v end)
    field('Auto hop when empty',function()return settings.AutoHop end,function(v)settings.AutoHop=v end)
    field('Resume after hop',function()return settings.ResumeAfterHop end,function(v)settings.ResumeAfterHop=v end)
    for _,kind in {'Sword','Gun','Melee','Fruit'}do
        field(kind..' attacks',function()return settings.Categories[kind]end,function(v)settings.Categories[kind]=v end)
    end
    local selectButton
    selectButton=button(options,'Target: automatic',function()
        local list=adapter.S.Players:GetPlayers();local ids={false}
        for _,p in list do if p~=adapter.Player then ids[#ids+1]=p.UserId end end
        local index=table.find(ids,engine.PreferredTarget or false)or 1
        engine:Skip('First target selection changed',true)
        engine.PreferredTarget=ids[index%#ids+1]or nil
        -- Explicitly choosing the same player should override its temporary skip.
        if engine.PreferredTarget then engine.Skipped[engine.PreferredTarget]=nil end
        local chosen=engine.PreferredTarget and adapter.S.Players:GetPlayerByUserId(engine.PreferredTarget)
        selectButton.Text=chosen and('Target: @'..chosen.Name)or'Target: automatic'
    end)
    local dragging
    connect(header.InputBegan,function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
            dragging={Input=i,From=i.Position,Position=main.Position}
        end
    end)
    connect(input.InputChanged,function(i)
        if not dragging then return end
        if i.UserInputType==Enum.UserInputType.MouseMovement or i==dragging.Input then
            local delta=i.Position-dragging.From
            main.Position=UDim2.new(dragging.Position.X.Scale,dragging.Position.X.Offset+delta.X,dragging.Position.Y.Scale,dragging.Position.Y.Offset+delta.Y)
        end
    end)
    connect(input.InputEnded,function(i)if dragging and(i==dragging.Input or i.UserInputType==Enum.UserInputType.MouseButton1)then dragging=nil end end)
    function ui:Layout()
        local viewport=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280,720)
        local width=math.max(280,math.min(520,viewport.X-28))
        local height=math.min(348,viewport.Y-24)
        main.Size=UDim2.fromOffset(width,height)
        place(header,0,0,width,64);place(title,18,13,width-220,22);place(byline,18,37,140,15)
        place(config,width-176,15,86,36);place(minimize,width-82,15,30,36);place(close,width-46,15,30,36)
        local cardW=(width-42)/2;local cardH=math.max(120,height-174)
        place(session,14,70,cardW,cardH);place(targetCard,28+cardW,70,cardW,cardH)
        place(sessionTitle,14,12,cardW-28,16);place(gained,14,36,cardW-28,38);place(gainedLabel,14,76,cardW-28,18)
        place(net,14,100,cardW-28,18);place(runtime,14,cardH-42,cardW-28,18);place(total,14,cardH-22,cardW-28,16)
        place(targetTitle,14,12,cardW-28,16);place(avatar,14,38,32,32)
        place(targetName,54,36,cardW-66,22);place(username,54,59,cardW-66,14)
        place(distance,14,83,cardW-28,18);place(health,14,106,cardW-28,18)
        place(bounty,14,129,cardW-28,18);place(counts,14,cardH-22,cardW-28,16)
        local compact=cardH<158
        gainedLabel.Visible=not compact;net.Visible=not compact
        counts.Visible=not compact;bounty.Visible=not compact
        if compact then place(distance,14,78,cardW-28,18);place(health,14,98,cardW-28,18)end
        local footer=height-52;local bw=(width-44)/3
        place(start,14,footer,bw,40);place(skip,22+bw,footer,bw,40);place(hop,30+2*bw,footer,bw,40)
        place(status,16,70+cardH+8,width-32,32);place(log,16,70+cardH+40,width-32,18)
        place(options,14,66,width-28,height-126);options.Visible=self.SettingsOpen
        session.Visible=not self.SettingsOpen;targetCard.Visible=not self.SettingsOpen
        status.Visible=not self.SettingsOpen;log.Visible=not self.SettingsOpen
        for _,f in fields do
            place(f.Row,0,f.Y,width-32,48);place(f.Caption,12,0,width-154,48);place(f.Control,width-128,7,82,34)
        end
        place(selectButton,0,rowY,width-32,44);options.CanvasSize=UDim2.fromOffset(0,rowY+52)
    end
    function ui:SetMinimized(value)
        self.Minimized=value;dock.Visible=value
        if value then
            animate(main,{GroupTransparency=1},.14)
            task.delay(.15,function()if not ui.Destroyed and ui.Minimized then main.Visible=false end end)
        else
            main.Position=UDim2.fromScale(.5,.5);main.Visible=true;main.GroupTransparency=1
            animate(main,{GroupTransparency=0},.22)
        end
    end
    local function set(label,value)if label.Text~=value then label.Text=value end end
    local function number(v)
        if v==nil then return '—'end
        if math.abs(v)>=1000000 then return string.format('%.2fM',v/1000000)end
        if math.abs(v)>=1000 then return string.format('%.1fK',v/1000)end
        return tostring(math.floor(v))
    end
    local lastAvatar
    function ui:Refresh(stats)
        if self.Destroyed then return end
        local s=engine.Snapshot;local t=s and s.Target
        set(gained,'+'..number(stats.Earned));set(net,'Net '..number(stats.Earned-stats.Lost)..' · Lost '..number(stats.Lost))
        local seconds=math.floor(stats.Seconds)
        set(runtime,string.format('%02d:%02d:%02d',seconds//3600,seconds//60%60,seconds%60))
        set(total,'Total '..number(stats.Total));set(start,(engine.Running or engine.StartPending)and'Pause'or'Start')
        set(targetName,t and t.Name or'Searching');set(username,t and('@'..t.Username)or'No target selected')
        set(distance,'Distance '..(t and number(t.Distance)..' studs'or'—'))
        set(health,'Health '..(t and math.floor(t.Health/math.max(t.MaxHealth,1)*100)..'%'or'—'))
        set(bounty,'Bounty '..number(t and t.Bounty));set(counts,'Transfers '..engine.Transfers..' · Requests '..engine.Requests)
        set(status,engine.Phase..' · '..engine.Status)
        set(log,adapter.HopStatus or(stats.SaveStatus and stats.SaveStatus~=''and stats.SaveStatus)or adapter.Capability)
        set(dock,'Bounty '..number(stats.Earned-stats.Lost)..' · '..(engine.Running and'Running'or'Paused'))
        local id=t and t.Id
        if id~=lastAvatar then
            lastAvatar=id
            avatar.Image=id and('rbxthumb://type=AvatarHeadShot&id='..id..'&w=150&h=150')or''
        end
    end
    local viewportConnection
    local function watchCamera()
        if viewportConnection then viewportConnection:Disconnect()end
        local camera=workspace.CurrentCamera
        viewportConnection=camera and camera:GetPropertyChangedSignal('ViewportSize'):Connect(function()ui:Layout()end)
        ui:Layout()
    end
    watchCamera()
    connect(workspace:GetPropertyChangedSignal('CurrentCamera'),watchCamera)
    function ui:Destroy()
        if self.Destroyed then return end;self.Destroyed=true
        if viewportConnection then viewportConnection:Disconnect()end
        for t,c in pairs(tweens)do c:Disconnect();t:Cancel()end
        for _,c in connections do c:Disconnect()end
        gui:Destroy()
    end
    ui:Layout();animate(main,{GroupTransparency=0},.28)
    return ui
end
