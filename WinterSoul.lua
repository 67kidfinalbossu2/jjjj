-- Winter Soul · by Darling
-- Native Roblox UI. The audio visualizer updates only during visible playback.
local WinterSoul = { Version = "0.3.0" }
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local C, U, V = Color3.fromRGB, UDim2.fromOffset, Vector2.new
local Icons = {
    ["snowflake"] = "rbxassetid://101235206534566",
    ["search"] = "rbxassetid://121018724060431",
    ["heart"] = "rbxassetid://116559368303288",
    ["sun"] = "rbxassetid://110150589884127",
    ["moon"] = "rbxassetid://83380517901735",
    ["sliders-horizontal"] = "rbxassetid://85538382643347",
    ["arrow-up-right"] = "rbxassetid://129280608535523",
    ["arrow-left"] = "rbxassetid://102531941843733",
    ["arrow-right"] = "rbxassetid://113692007244654",
    ["chevron-down"] = "rbxassetid://134243273101015",
    ["swords"] = "rbxassetid://81872698913435",
    ["map"] = "rbxassetid://95107167260947",
    ["eye"] = "rbxassetid://100033680381365",
    ["user"] = "rbxassetid://81589895647169",
    ["settings-2"] = "rbxassetid://135684703553372",
    ["play"] = "rbxassetid://135609604299893",
    ["pause"] = "rbxassetid://74873705394436",
    ["x"] = "rbxassetid://110786993356448",
    ["minus"] = "rbxassetid://118026365011536",
    ["check"] = "rbxassetid://93898873302694",
    ["star"] = "rbxassetid://136141469398409",
    ["anchor"] = "rbxassetid://92181172123618",
    ["compass"] = "rbxassetid://115123411028382",
    ["sparkles"] = "rbxassetid://138635884129147",
    ["volume-2"] = "rbxassetid://89344380902620",
    ["leaf"] = "rbxassetid://119951075637174",
    ["bookmark"] = "rbxassetid://121093149326239",
    ["chevron-right"] = "rbxassetid://92473583511724",
    ["menu"] = "rbxassetid://77021539815611",
    ["rotate-ccw"] = "rbxassetid://110116685948665",
    ["cloud-rain"] = "rbxassetid://105547081967408",
    ["shield"] = "rbxassetid://110987169760162",
    ["bell"] = "rbxassetid://97392696311902",
    ["check-check"] = "rbxassetid://95183312173858",
    ["music-2"] = "rbxassetid://134397426600888",
}
local palettes = {
    Dark = { shell=C(105,107,99), shade=C(29,31,28), card=C(103,105,96), field=C(139,142,129), text=C(250,249,245), muted=C(204,205,194), line=C(226,227,215), ink=C(36,38,34), accent=C(233,235,218), toggle=C(212,220,193), switchOff=C(139,142,129), white=C(250,249,245) },
    Light = { shell=C(217,218,206), shade=C(191,195,183), card=C(240,239,230), field=C(255,254,248), text=C(39,43,36), muted=C(91,98,83), line=C(107,117,97), ink=C(33,38,29), accent=C(62,76,54), toggle=C(72,91,59), switchOff=C(142,150,132), white=C(250,249,245) },
}
local themeOrder={'Dark','Light','Obsidian','Midnight','Rose','Frost','Latte','Snow','Sakura','Forest','Ocean','Amethyst','Graphite','Sand','Cherry'}
local lightThemes={Light=true,Frost=true,Latte=true,Snow=true,Sakura=true,Sand=true}
local variations={
 Snow={base='Light',shell=C(231,234,239),shade=C(204,212,223),card=C(250,251,254),field=C(255,255,255),text=C(30,38,52),muted=C(86,100,121),accent=C(61,88,120),toggle=C(71,106,145)},
 Sakura={base='Light',shell=C(235,217,225),shade=C(208,183,196),card=C(253,239,246),field=C(255,247,252),text=C(66,40,56),muted=C(126,90,112),accent=C(147,76,117),toggle=C(168,91,130)},
 Forest={base='Dark',shell=C(39,62,50),shade=C(19,35,28),card=C(51,78,62),field=C(70,101,79),accent=C(203,225,187),toggle=C(174,209,154),muted=C(172,197,177)},
 Ocean={base='Dark',shell=C(25,57,70),shade=C(13,30,40),card=C(35,76,91),field=C(47,101,118),accent=C(178,230,234),toggle=C(132,208,216),muted=C(164,201,212)},
 Amethyst={base='Dark',shell=C(55,43,76),shade=C(29,22,43),card=C(72,56,98),field=C(99,79,128),accent=C(225,209,249),toggle=C(199,168,232),muted=C(196,181,216)},
 Graphite={base='Dark',shell=C(34,35,37),shade=C(15,16,18),card=C(48,49,52),field=C(68,70,74),accent=C(236,236,239),toggle=C(213,215,220),muted=C(184,186,191)},
 Sand={base='Light',shell=C(229,220,200),shade=C(201,187,157),card=C(248,242,225),field=C(255,250,236),text=C(60,51,34),muted=C(119,105,75),accent=C(124,101,50),toggle=C(148,122,67)},
 Cherry={base='Dark',shell=C(70,34,44),shade=C(37,17,24),card=C(92,44,56),field=C(124,63,76),accent=C(251,210,214),toggle=C(233,169,181),muted=C(218,178,187)},
 Obsidian={base='Dark',shell=C(35,36,40),shade=C(17,18,22),card=C(48,49,55),field=C(69,71,80),accent=C(222,223,232),toggle=C(200,203,219),muted=C(178,181,194)},
 Midnight={base='Dark',shell=C(41,54,70),shade=C(21,30,43),card=C(57,73,91),field=C(79,101,123),accent=C(192,214,231),toggle=C(169,198,219),muted=C(184,203,218)},
 Rose={base='Dark',shell=C(71,53,63),shade=C(37,27,34),card=C(91,68,81),field=C(120,91,106),accent=C(235,207,216),toggle=C(223,185,202),muted=C(213,189,202)},
 Frost={base='Light',shell=C(211,224,231),shade=C(180,201,213),card=C(233,242,247),field=C(246,252,255),text=C(31,49,63),muted=C(79,105,123),accent=C(56,99,126),toggle=C(68,118,148)},
 Latte={base='Light',shell=C(223,210,191),shade=C(193,174,150),card=C(246,236,220),field=C(255,247,233),text=C(61,48,36),muted=C(119,96,73),accent=C(116,81,54),toggle=C(133,96,66)},
}
for name,variation in pairs(variations)do
 local palette=table.clone(palettes[variation.base]);for key,value in pairs(variation)do if key~='base'then palette[key]=value end end
 palette.switchOff=palette.field;palettes[name]=palette
end
function WinterSoul:GetThemes()return table.clone(themeOrder)end
local font = Font.new("rbxasset://fonts/families/Roboto.json")
local medium = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Medium)
local bold = Font.new("rbxasset://fonts/families/Roboto.json", Enum.FontWeight.Bold)
local function new(class, parent, props)
    local item = Instance.new(class)
    if item:IsA("GuiObject") or class=="ScreenGui" then item.AutoLocalize=false end
    if item:IsA("GuiObject") then item.BorderSizePixel=0; item.BackgroundTransparency=1; item.ZIndex=1 end
    if item:IsA("TextLabel") or item:IsA("TextButton") or item:IsA("TextBox") then
        item.FontFace=font; item.TextSize=16; item.Text=""; item.TextColor3=C(250,249,245)
    end
    for k,v in pairs(props or {}) do item[k]=v end
    item.Parent=parent
    return item
end
local function corner(item,radius)
    local o=item:FindFirstChildOfClass("UICorner") or new("UICorner",item)
    o.CornerRadius=UDim.new(0,radius or 20);return o
end
local function rect(item,x,y,w,h) item.Position=U(x,y); item.Size=U(w,h) end
local function label(parent,name,text,x,y,w,h,size,weight,color)
    return new("TextLabel",parent,{Name=name,Text=text,Position=U(x,y),Size=U(w,h),TextSize=size or 16,FontFace=weight or font,TextColor3=color or C(250,249,245),TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
end
local function image(parent,name,url,x,y,w,h,radius)
    local o=new("ImageLabel",parent,{Name=name,Image=url or "",Position=U(x,y),Size=U(w,h),ScaleType=Enum.ScaleType.Crop})
    if radius then corner(o,radius) end
    return o
end
local function clamp(n,a,b) return math.clamp(n,a,b) end
local function safe(fn,...)
    if not fn then return end
    local ok,err=pcall(fn,...); if not ok then warn("[Winter Soul callback] "..tostring(err)) end
end
local registry = shared or _G
local Window={};Window.__index=Window
local Page={};Page.__index=Page
function Window:_connect(signal,fn)
    local c=signal:Connect(function(...) if not self.Destroyed then fn(...) end end)
    self.Connections[#self.Connections+1]=c;return c
end
function Window:_later(delay,fn)
    local token={};self.Delays[token]=true
    token.thread=task.delay(delay,function()
        if not self.Destroyed then local ok,err=pcall(fn);if not ok then warn("[Winter Soul task] "..tostring(err)) end end
        self.Delays[token]=nil
    end)
    return token
end
function Window:_tween(o,props,duration)
    if self.Destroyed then return end
    if self.Tweens[o] then self.Tweens[o]:Cancel();self.Tweens[o]=nil;self.TweenGoals[o]=nil end
    local changed={}
    for key,v in pairs(props) do if o[key]~=v then changed[key]=v end end
    if not next(changed) then return end
    if self.ReducedMotion then for key,v in pairs(changed) do o[key]=v end;return end
    local t=TweenService:Create(o,TweenInfo.new(duration or .24,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),changed)
    self.Tweens[o]=t;self.TweenGoals[o]=changed
    t.Completed:Once(function() if self.Tweens[o]==t then self.Tweens[o]=nil;self.TweenGoals[o]=nil end end)
    t:Play()
end
function Window:_bind(o,property,key,alpha)
    local owner=o.Parent;local pageName
    while owner and owner~=self.Gui do pageName=owner:GetAttribute("SoulPage");if pageName then break end;owner=owner.Parent end
    local record={o=o,property=property,key=key,page=pageName};self.Bindings[#self.Bindings+1]=record
    o[property]=self.Palette[key]
    if alpha then o.BackgroundTransparency=alpha end
    return o
end
function Window:_text(parent,name,text,x,y,w,h,size,weight,key)
    return self:_bind(label(parent,name,text,x,y,w,h,size,weight),"TextColor3",key or "text")
end
function Window:_surface(parent,name,x,y,w,h,radius,key,alpha)
    local o=new("Frame",parent,{Name=name,Position=U(x,y),Size=U(w,h),BackgroundTransparency=alpha or 0})
    corner(o,radius);self:_bind(o,"BackgroundColor3",key or "card")
    return o
end
function Window:_border(o,alpha)
    local line=new("UIStroke",o,{Thickness=1,Transparency=alpha or .78,ApplyStrokeMode=Enum.ApplyStrokeMode.Border})
    self:_bind(line,"Color","line");return line
end
function Window:_icon(parent,name,x,y,size,color)
    local o=new("ImageLabel",parent,{Name="Icon_"..name,Image=Icons[name] or "",Position=U(x,y),Size=U(size,size),ImageColor3=color or self.Palette.text})
    o:SetAttribute("SoulIcon",name)
    if not color then self:_bind(o,"ImageColor3","text") end
    return o
end
function Window:_button(parent,name,x,y,w,h,onClick,style)
    local o=new("TextButton",parent,{Name=name,Position=U(x,y),Size=U(w,h),AutoButtonColor=false,BackgroundTransparency=style=="clear" and 1 or 0})
    corner(o,math.min(h/2,24))
    local key=style=="primary" and "white" or "field"
    if style~="clear" then self:_bind(o,"BackgroundColor3",key);o.BackgroundTransparency=style=="primary" and 0 or .4 end
    if onClick then self:_connect(o.Activated,function() if self.DragConsumed or (parent==self.Nav and self.NavConsumed) then return end;safe(onClick) end) end
    if parent==self.Nav and not UIS.TouchEnabled then
        self:_connect(o.InputBegan,function(input)
            if input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
            self.NavConsumed=false
            self.NavDrag={Input=input,Touch=false,Start=input.Position.X,Origin=self.Nav.CanvasPosition.X}
            self:_scrollNav(self.Nav.CanvasPosition.X,false)
        end)
        self:_connect(o.InputChanged,function(input)if input.UserInputType==Enum.UserInputType.MouseWheel then self:_navWheel(input)end end)
    end
    if style~="clear" then self:_connect(o.MouseEnter,function() if style~="clear" and not o:GetAttribute("KeepOpacity") then self:_tween(o,{BackgroundTransparency=style=="primary" and .13 or .16},.16) end end)
    self:_connect(o.MouseLeave,function() if style~="clear" and not o:GetAttribute("KeepOpacity") then self:_tween(o,{BackgroundTransparency=style=="primary" and 0 or .4},.2) end end) end
    return o
end
function Window:_circle(parent,name,icon,x,y,size,fn,white)
    local o=self:_button(parent,name,x,y,size,size,fn,white and "primary" or nil)
    self:_icon(o,icon,math.floor((size-20)/2),math.floor((size-20)/2),20,white and C(40,43,37) or nil)
    return o
end
function Window:SetTheme(theme)
    assert(palettes[theme],"Unknown Winter Soul theme")
    local selector=self.FlagMap.Theme;if selector and selector:Get()~=theme then selector:Set(theme,true)end
    if self.Theme==theme then return end
    self.Theme=theme;self.Palette=palettes[theme]
    local updates={}
    for _,b in ipairs(self.Bindings) do if b.o.Parent then if b.page and (not self.ActivePage or b.page~=self.ActivePage.Name) then b.o[b.property]=self.Palette[b.key]
        else updates[b.o]=updates[b.o] or {};updates[b.o][b.property]=self.Palette[b.key] end end end
    for o,properties in pairs(updates) do self:_tween(o,properties,.3) end
    self.ThemeIcon.Image=Icons[lightThemes[theme] and "moon" or "sun"]
    self.ThemeIcon:SetAttribute("SoulIcon",lightThemes[theme] and "moon" or "sun")
    self:_refreshTabs();self:_refreshControls()
    for _,widget in pairs(self.Widgets or {})do widget:Refresh()end
    safe(self.Options.OnThemeChanged,theme)
    self:_queueConfigSave()
end
function Window:_finishEntrance()
    self.EntrancePending=false
    if self.Destroyed then return end
    self.Gui.Enabled=true
    self.Main.Visible=not self.Minimized
    self.Main.GroupTransparency=self.Minimized and 1 or 0
    self.MainScale.Scale=self.LayoutScale or 1
    self.Intro.Visible=false
    if self.Blur then self:_tween(self.Blur,{Size=self.Minimized and 0 or(self.Options.BackgroundBlur or 8)},.3)end
end
function Window:SetDimensions(width,height)
    local function dimension(value,min,max)
        local n=tonumber(value);return n and n==n and math.clamp(n,min,max)or nil
    end
    self.PreferredWidth=dimension(width,320,1400)
    self.PreferredHeight=dimension(height,320,1100)
    self.Main.Position=UDim2.fromScale(.5,.5);self:_layout()
    if self.FlagMap.WindowWidth then self.FlagMap.WindowWidth:Set(self.PreferredWidth or self.Width,true)end
    if self.FlagMap.WindowHeight then self.FlagMap.WindowHeight:Set(self.PreferredHeight or self.Height,true)end
    self:_queueConfigSave()
end
function Window:SetStartupAnimation(enabled)
    self.StartupAnimationEnabled=enabled==true
    local selector=self.FlagMap.StartupAnimation
    if selector and selector:Get()~=self.StartupAnimationEnabled then selector:Set(self.StartupAnimationEnabled,true)end
    if not self.StartupAnimationEnabled then
        self.EntranceVersion=(self.EntranceVersion or 0)+1
        if self.Cinematic then self.Cinematic.Stop();self.Cinematic=nil end
        for _,object in ipairs({self.Main,self.MainScale,self.Intro,self.IntroScale,self.IntroIcon})do
            local tween=self.Tweens[object]
            if tween then tween:Cancel();self.Tweens[object]=nil;self.TweenGoals[object]=nil end
        end
        self.Intro.Visible=false
        self.Main.GroupTransparency=self.Minimized and 1 or 0
        self.MainScale.Scale=self.LayoutScale or 1
        self:_finishEntrance()
    end
    self:_queueConfigSave()
end
function Window:SetReducedMotion(enabled)
    self:_queueConfigSave()
    self.ReducedMotion=enabled==true
    local selector=self.FlagMap.Motion;if selector and selector:Get()==self.ReducedMotion then selector:Set(not self.ReducedMotion,true)end
    if self.ReducedMotion and self.Cinematic then self.Cinematic.Stop();self.Cinematic=nil;self:_finishEntrance()end
    if self.ReducedMotion then for o,t in pairs(self.Tweens) do t:Cancel();for k,v in pairs(self.TweenGoals[o] or {}) do o[k]=v end;self.Tweens[o]=nil;self.TweenGoals[o]=nil end end
    if self.ReducedMotion and self.Intro and self.Intro.Visible then
        self.EntranceVersion=(self.EntranceVersion or 0)+1;self.Intro.Visible=false
        self.Main.GroupTransparency=self.Minimized and 1 or 0;self.MainScale.Scale=self.LayoutScale or 1
    end
    if self.ReducedMotion and self.EntrancePending then self:_finishEntrance()end
    self:_refreshSnowfall()
end
function Window:SetSnowflakes(value)
    self.SnowEnabled=value==true
    if self.SnowEnabled and self.ReducedMotion then self:SetReducedMotion(false)else self:_refreshSnowfall()end
end
function Window:_refreshSnowfall()
    for _,tween in ipairs(self.SnowTweens or {})do tween:Cancel();if tween.Destroy then tween:Destroy()end end
    self.SnowTweens={}
    if not self.SnowLayer then return end
    local active=self.SnowEnabled~=false and not self.ReducedMotion and not self.Minimized and not self.Destroyed
    self.SnowLayer.Visible=active
    if not active then return end
    for i,flake in ipairs(self.SnowParticles)do
        local x=((i*37)%100)/100;local y=((i*19)%90)/100
        flake.Position=UDim2.fromScale(x,y);flake.Rotation=(i*13)%70-35;flake.ImageTransparency=.42
        if not self.Options.Preview then
            local tween=TweenService:Create(flake,TweenInfo.new(10+i*.65,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,-1,false),{Position=UDim2.fromScale(x+.035,1.08),Rotation=flake.Rotation+75,ImageTransparency=.68})
            self.SnowTweens[#self.SnowTweens+1]=tween;tween:Play()
        end
    end
end
function Window:_initSnowfall()
    self.SnowLayer=new('Frame',self.Main,{Name='Snowfall',Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ClipsDescendants=true,Active=false,ZIndex=2})
    self.SnowParticles={}
    local viewport=Workspace.CurrentCamera.ViewportSize;local count=(UIS.TouchEnabled or viewport.X<680)and 8 or 12
    for i=1,count do
        local size=14+(i*3)%10
        local flake=self:_icon(self.SnowLayer,'snowflake',0,0,size)
        if self.Images.Snowflake then flake.Image=self.Images.Snowflake end
        flake.Name='Snowflake_'..i;flake.Active=false;flake:SetAttribute('WinterSnowflake',true);flake:SetAttribute('SnowflakeDuration',10+i*.65)
        self.SnowParticles[#self.SnowParticles+1]=flake
    end
    self:AddCleanup(function()self:_refreshSnowfall()end)
    self:_refreshSnowfall()
end
function Window:_scrollNav(x,smooth)
    local maximum=math.max(0,self.Nav.CanvasSize.X.Offset-self.Nav.Size.X.Offset)
    self.NavScrollTarget=clamp(x,0,maximum)
    if smooth then self:_tween(self.Nav,{CanvasPosition=V(self.NavScrollTarget,0)},.16)
    else
        if self.Tweens[self.Nav] then self.Tweens[self.Nav]:Cancel();self.Tweens[self.Nav]=nil;self.TweenGoals[self.Nav]=nil end
        self.Nav.CanvasPosition=V(self.NavScrollTarget,0)
    end
end
function Window:_overNav(position)
    if self.Minimized or not self.Main.Visible then return false end
    local origin,size=self.Nav.AbsolutePosition,self.Nav.AbsoluteSize
    return position.X>=origin.X and position.X<=origin.X+size.X and position.Y>=origin.Y and position.Y<=origin.Y+size.Y
end
function Window:_navWheel(input)
    local now=os.clock()
    if self.LastNavWheel==input and now-(self.LastNavWheelAt or -1)<.01 then return end
    self.LastNavWheel=input;self.LastNavWheelAt=now
    local origin=self.Tweens[self.Nav]and self.NavScrollTarget or self.Nav.CanvasPosition.X
    self:_scrollNav((origin or 0)-input.Position.Z*130,true)
end
function Window:ShowTabsMenu()
    if not self.TabsList then
        local names={};for _,page in ipairs(self.Pages)do names[#names+1]=page.Name end
        self.TabsList=self:CreateFloatingList({Id='AllTabs',Name='All tabs',Items=names,Current=self.ActivePage and self.ActivePage.Name,Callback=function(name)
            self:SelectPage(name);self.TabsList:SetVisible(false)
        end})
    end
    self.TabsList:Select(self.ActivePage and self.ActivePage.Name)
    self.TabsList:SetVisible(not self.TabsList.Root.Visible or not self.TabsList.Opened)
    self.TabsList.Opened=true
end
function Window:_refreshTabs()
    for _,page in ipairs(self.Pages) do
        page.Button.BackgroundTransparency=page==self.ActivePage and .1 or .65
        page.TabText.TextColor3=self.Palette.text
    end
end
function Window:_refreshControls()
    for _,control in ipairs(self.Controls) do if control.Page==self.ActivePage and control.Refresh then control.Refresh() end end
end
function Window:SelectPage(name)
    local target=self.PageMap[name];if not target then return false end
    if target==self.ActivePage then return true end
    if target.Factory and not target.Built then
        target.Built=true
        self:Batch(function() target.Factory(target) end)
    end
    self.ActivePage=target
    self:_layout();self:_refreshControls()
    local left=target.Button.Position.X.Offset;local right=left+target.Button.Size.X.Offset
    local scroll=self.Nav.CanvasPosition.X;local width=self.Nav.Size.X.Offset
    if left<scroll then self:_scrollNav(left,true) elseif right>scroll+width then self:_scrollNav(right-width,true) end
    for _,p in ipairs(self.Pages) do p.Body.Visible=p==target end
    self:_refreshTabs()
    if not self.ReducedMotion then
        target.Body.Position=U(0,6)
        self:_tween(target.Body,{Position=U(0,0)},.24)
    end
    return true
end
function Window:Notify(title,description)
    if self.Destroyed or self.Flags.Quiet then return end
    self.ToastTitle.Text=title;self.ToastDescription.Text=description or ""
    self.Toast.Visible=true;self.Toast.GroupTransparency=0
    self.ToastVersion+=1;local version=self.ToastVersion
    self:_later(3.2,function() if self.ToastVersion==version then
        self:_tween(self.Toast,{GroupTransparency=1},.25)
        self:_later(.25,function() if self.ToastVersion==version then self.Toast.Visible=false end end)
    end end)
end
function Window:ReplayEntrance()
    if self.Destroyed or self.Minimized then return end
    self.EntranceVersion=(self.EntranceVersion or 0)+1;local version=self.EntranceVersion
    if self.Cinematic then self.Cinematic.Stop();self.Cinematic=nil end
    if self.StartupAnimationEnabled==false or self.ReducedMotion then self:_finishEntrance();return end
    self.EntrancePending=true;self.Main.Visible=false
    if self.Blur then self.Blur.Size=0 end
    if self.Options.IntroFactory then
        -- The supplied clip owns a separate ScreenGui. Keep every Winter control hidden.
        self.Gui.Enabled=false;self.Intro.Visible=false;self.Main.GroupTransparency=1
        local completed=false
        local ok,result=pcall(self.Options.IntroFactory,self,function()
            completed=true
            if self.Destroyed or self.EntranceVersion~=version then return end
            self.Cinematic=nil;self:_finishEntrance()
        end)
        if ok then if not completed then self.Cinematic=result end
        else self:_finishEntrance();self:Notify('Intro',tostring(result):sub(1,160))end
        return
    end
    self.Gui.Enabled=true
    self.Intro.Visible=true;self.Intro.GroupTransparency=1;self.IntroScale.Scale=.9;self.IntroIcon.Rotation=-28
    self.Main.GroupTransparency=1;self.MainScale.Scale=.94*(self.LayoutScale or 1)
    self:_tween(self.Intro,{GroupTransparency=0},.35);self:_tween(self.IntroScale,{Scale=1},1.7);self:_tween(self.IntroIcon,{Rotation=0},2.2)
    self:_later(2.35,function()
        if self.EntranceVersion~=version or self.Minimized then return end
        self:_tween(self.Intro,{GroupTransparency=1},.3)
        self:_later(.32,function()if self.EntranceVersion==version then self:_finishEntrance()end end)
    end)
end

-- Both tap actions and on/off widgets share this themed, touch-sized control.
function Window:SetWidgetStyle(key,value)
    if key=='size'then self.WidgetSize=clamp(tonumber(value)or 56,44,96)
    elseif key=='shape'then
        assert(value=='Circle'or value=='Rounded'or value=='Square','Unknown floating control shape')
        self.WidgetShape=value
    else error('Unknown floating control style')end
    local items={};for _,widget in pairs(self.Widgets or {})do widget:ApplyStyle();items[#items+1]=widget end
    table.sort(items,function(a,b)return a.Order<b.Order end)
    local step=(self.WidgetSize or 56)+10
    local rows=math.max(1,math.floor((Workspace.CurrentCamera.ViewportSize.Y-98)/step))
    for i,widget in ipairs(items)do if not widget.Dragged then widget.Pill.Position=U(18+math.floor((i-1)/rows)*step,90+((i-1)%rows)*step)end end
end
function Window:CreateWidget(options)
    options=options or {};self.Widgets=self.Widgets or {}
    local id=options.Id or options.Label or 'Action'
    if self.Widgets[id] then self.Widgets[id]:Destroy()end
    local count=0;for _ in pairs(self.Widgets)do count+=1 end
    self.WidgetSerial=(self.WidgetSerial or 0)+1
    local widget={Order=self.WidgetSerial,Window=self,Id=id,Type=options.Type or 'Toggle',Enabled=options.Default==true,Control=options.Control,Connections={},BaseLabel=options.Label or 'Action'}
    local size=self.WidgetSize or 56;local step=size+10
    local rows=math.max(1,math.floor((Workspace.CurrentCamera.ViewportSize.Y-98)/step))
    local root=new('TextButton',self.Gui,{Name='Widget_'..id,Position=U(18+math.floor(count/rows)*step,90+(count%rows)*step),Size=U(size,size),AutoButtonColor=false,Active=true,ZIndex=25,Visible=options.Visible~=false});self:_bind(root,'BackgroundColor3','field')
    root.BackgroundTransparency=.12;corner(root,28);self:_border(root,.4)
    local tip=self:_surface(root,'Tooltip',64,8,140,40,14,'shade',.08);tip.Visible=false
    local name=self:_text(tip,'WidgetLabel',widget.BaseLabel,10,0,120,40,12,medium)
    local symbol=({GravityTP='sparkles',PulseTracker='compass',Tracker='eye',Flashstep='arrow-up-right',Camlock='compass',Macro='play'})[id]or (widget.Type=='Action'and 'play'or 'snowflake')
    local icon=self:_icon(root,symbol,16,16,24)
    local status=self:_surface(root,'State',40,40,8,8,4,'muted',.2)
    local stateLabel=self:_text(root,'OnOff','OFF',0,0,24,12,9,medium,'text');stateLabel.TextXAlignment=Enum.TextXAlignment.Center;stateLabel.Visible=widget.Type=='Toggle'
    status.Visible=widget.Type=='Action'
    widget.Pill=root;widget.TextLabel=name
    local function showTip()tip.Position=U(root.Position.X.Offset>Workspace.CurrentCamera.ViewportSize.X-210 and -148 or 64,8);tip.Visible=true end
    widget.Connections[#widget.Connections+1]=root.MouseEnter:Connect(showTip)
    widget.Connections[#widget.Connections+1]=root.MouseLeave:Connect(function()tip.Visible=false end)
    function widget:Refresh()
        if self.Control and self.Control.Get then self.Enabled=self.Control:Get()==true end
        status.BackgroundColor3=self.Type=='Action' and self.Window.Palette.muted or (self.Enabled and self.Window.Palette.toggle or self.Window.Palette.muted)
        status.BackgroundTransparency=self.Type=='Action' and .25 or (self.Enabled and 0 or .65)
        stateLabel.Text=self.Enabled and 'ON'or'OFF'
        name.Text=self.BaseLabel..(self.Type=='Toggle'and(self.Enabled and ' · ON'or' · OFF')or'')
        local border=root:FindFirstChildOfClass('UIStroke');if border then border.Thickness=self.Enabled and 1.5 or 1;border.Transparency=self.Enabled and .15 or .55 end
    end
    function widget:ApplyStyle()
        local side=self.Window.WidgetSize or 56;local shape=self.Window.WidgetShape or 'Circle'
        root.Size=U(side,side)
        local c=root:FindFirstChildOfClass('UICorner');c.CornerRadius=UDim.new(0,shape=='Circle'and side/2 or(shape=='Rounded'and math.floor(side*.25)or 4))
        local iconSize=clamp(math.floor(side*.43),20,36)
        icon.Size=U(iconSize,iconSize);icon.Position=U((side-iconSize)/2,(side-iconSize)/2-(self.Type=='Toggle'and 4 or 0))
        status.Position=U(side-16,side-16);stateLabel.Position=U((side-24)/2,side-16);stateLabel.TextSize=clamp(math.floor(side*.17),9,14)
        local viewport=Workspace.CurrentCamera.ViewportSize
        root.Position=U(clamp(root.Position.X.Offset,8,math.max(8,viewport.X-side-8)),clamp(root.Position.Y.Offset,8,math.max(8,viewport.Y-side-8)))
    end
    function widget:Set(value,silent)
        if self.Destroyed then return end;self.Enabled=value==true
        if not silent then
            if self.Control and self.Control.Set then self.Control:Set(self.Enabled)else safe(options.Callback,self.Enabled)end
        end
        if not self.Destroyed then self:Refresh()end
    end
    widget.SetState=function(me,v)me:Set(v,true)end
    widget.Toggle=function(me)me:Set(not me.Enabled)end
    function widget:TriggerAction()
        if self.Destroyed then return end
        if self.Control and self.Control.Get and self.Control.Set then self.Control:Set(not self.Control:Get())
        elseif self.Control and self.Control.Options then safe(self.Control.Options.Callback)else safe(options.Callback)end
        self.Window:_tween(root,{BackgroundTransparency=.4},.12)
        self.Window:_later(.14,function()if not self.Destroyed then self.Window:_tween(root,{BackgroundTransparency=.16},.2)end end)
    end
    function widget:SetVisible(v)root.Visible=v==true end
    function widget:SetLabel(v)self.BaseLabel=v;self:Refresh()end
    local gesture,consumed
    widget.Connections[#widget.Connections+1]=root.InputBegan:Connect(function(input)
        if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
        if input.UserInputType==Enum.UserInputType.Touch then showTip();self:_later(1.4,function()if not widget.Destroyed then tip.Visible=false end end)end
        if self.WidgetsLocked then return end
        consumed=false;self.WidgetDrag={Widget=widget,Input=input,Touch=input.UserInputType==Enum.UserInputType.Touch,Start=input.Position,Origin=root.Position,Move=function(position)
            local delta=position-input.Position -- Start is stored separately because touch InputObject.Position changes.
            if gesture then delta=position-gesture end
            if delta.Magnitude>6 then consumed=true;widget.Dragged=true end
            if consumed then
                local viewport=Workspace.CurrentCamera.ViewportSize
                root.Position=U(clamp(self.WidgetDrag.Origin.X.Offset+delta.X,8,math.max(8,viewport.X-root.Size.X.Offset-8)),clamp(self.WidgetDrag.Origin.Y.Offset+delta.Y,8,math.max(8,viewport.Y-root.Size.Y.Offset-8)))
            end
        end};gesture=input.Position
    end)
    widget.Connections[#widget.Connections+1]=root.Activated:Connect(function()if consumed or self.Destroyed then return end;if widget.Type=='Action'then widget:TriggerAction()else widget:Toggle()end end)
    function widget:Destroy()
        if self.Destroyed then return end;self.Destroyed=true
        for _,c in ipairs(self.Connections)do c:Disconnect()end
        if self.Window.WidgetDrag and self.Window.WidgetDrag.Widget==self then self.Window.WidgetDrag=nil end
        root:Destroy();self.Window.Widgets[id]=nil
        for i=#self.Window.Bindings,1,-1 do if not self.Window.Bindings[i].o.Parent then table.remove(self.Window.Bindings,i)end end
    end
    self.Widgets[id]=widget;widget:ApplyStyle();widget:Refresh();return widget
end
function Window:ClearWidgets()for _,widget in pairs(table.clone(self.Widgets or {}))do widget:Destroy()end end
function Window:GetDiagnostics()
    local built,pending=0,0
    for _,page in ipairs(self.Pages) do if page.Built then built+=1 end end
    for _ in pairs(self.Delays) do pending+=1 end
    return {BuiltPages=built,TotalPages=#self.Pages,Controls=#self.Controls,Instances=#self.Gui:GetDescendants()+1,Connections=#self.Connections,StatConnections=#self.StatsConnections,PendingTasks=pending,FrameLoops=0,Destroyed=self.Destroyed==true}
end
function Window:CreateFloatingList(options)
    self.FloatingLists=self.FloatingLists or {}
    local id=options.Id or options.Name
    if self.FloatingLists[id]then return self.FloatingLists[id]end
    local panel={Window=self,Rows={},Selected=options.Current}
    local root=self:_surface(self.Gui,'FloatingList_'..id,0,0,250,340,14,'shade',.02);root.ZIndex=35;root.Active=true;self:_border(root,.5);panel.Root=root
    local header=new('Frame',root,{Name='ListHeader',Size=UDim2.new(1,0,0,44),Active=true})
    self:_text(header,'ListTitle',options.Name or 'Choose',14,0,170,44,14,medium)
    self:_circle(header,'Close list','x',184,7,30,function()panel:SetVisible(false);safe(options.OnClose)end)
    local scroll=new('ScrollingFrame',root,{Name='ListChoices',Position=U(10,46),Size=UDim2.new(1,-20,1,-58),CanvasSize=U(0,#options.Items*36),ScrollingDirection=Enum.ScrollingDirection.Y,ScrollingEnabled=true,Active=true,ScrollBarThickness=3,ClipsDescendants=true})
    function panel:Select(value)
        self.Selected=value
        for _,row in ipairs(self.Rows)do row.Button.BackgroundTransparency=row.Value==value and .12 or .68 end
    end
    function panel:SetItems(values,current)
        for i,value in ipairs(values)do
            local row=self.Rows[i]
            if not row then
                row={};self.Rows[i]=row
                row.Button=self.Window:_button(scroll,'Choice',0,(i-1)*36,224,32,function()
                    safe(options.Callback,row.Value);panel:Select(row.Value)
                end)
                row.Button.Size=UDim2.new(1,-6,0,32);row.Button:SetAttribute('KeepOpacity',true)
                row.Text=self.Window:_text(row.Button,'Choice','',12,0,196,32,13,medium);row.Text.Size=UDim2.new(1,-28,1,0)
            end
            row.Value=value;row.Text.Text=tostring(value);row.Button.Name='Choose_'..tostring(value);row.Button.Visible=true
        end
        for i=#values+1,#self.Rows do self.Rows[i].Button.Visible=false end
        scroll.CanvasSize=U(0,#values*36)
        local maximum=math.max(0,#values*36-math.max(1,root.Size.Y.Offset-58-#(options.Sliders or{})*44))
        scroll.CanvasPosition=V(0,clamp(scroll.CanvasPosition.Y,0,maximum))
        self:Select(current)
    end
    local sliderRows={};local footerHeight=#(options.Sliders or{})*44
    local footer=new('Frame',root,{Name='ListSettings',Position=UDim2.new(0,10,1,-footerHeight-8),Size=UDim2.new(1,-20,0,footerHeight),BackgroundTransparency=1})
    for i,spec in ipairs(options.Sliders or{})do
        local spec=spec
        local row=new('Frame',footer,{Name=spec.Name,Position=U(0,(i-1)*44),Size=UDim2.new(1,0,0,42),BackgroundTransparency=1})
        self:_text(row,'Caption',spec.Name,2,0,140,19,12,medium)
        local value=self:_text(row,'Value','',0,0,48,19,12,medium);value.Position=UDim2.new(1,-50,0,0);value.TextXAlignment=Enum.TextXAlignment.Right
        local track=self:_surface(row,'Track',4,29,100,6,3,'field',.15);track.Size=UDim2.new(1,-8,0,6)
        local fill=self:_surface(track,'Fill',0,0,0,6,3,'accent')
        local thumb=self:_surface(track,'Thumb',0,-4,14,14,7,'white');thumb.AnchorPoint=V(.5,0)
        local hit=self:_button(row,'Adjust_'..spec.Name,0,18,100,24,nil,'clear');hit.Size=UDim2.new(1,0,0,24)
        local item={Spec=spec,Track=track,Value=value,Fill=fill,Thumb=thumb};sliderRows[#sliderRows+1]=item
        local function move(position)
            local ratio=clamp((position.X-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)
            local step=spec.Step or 1;local n=spec.Min+math.floor(((spec.Max-spec.Min)*ratio)/step+.5)*step
            safe(spec.Set,clamp(n,spec.Min,spec.Max));panel:RefreshSliders()
        end
        self:_connect(hit.InputBegan,function(input)
            if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
                self.SliderDrag={Input=input,Move=move,Touch=input.UserInputType==Enum.UserInputType.Touch,Panel=panel};move(input.Position)
            end
        end)
    end
    panel.Sliders=sliderRows
    function panel:RefreshSliders()
        for _,item in ipairs(sliderRows)do
            local n=item.Spec.Get();local ratio=clamp((n-item.Spec.Min)/(item.Spec.Max-item.Spec.Min),0,1)
            item.Value.Text=item.Spec.Step and item.Spec.Step<1 and string.format('%.1f',n)or tostring(n)
            item.Fill.Size=UDim2.new(ratio,0,1,0);item.Thumb.Position=UDim2.new(ratio,0,0,-4)
        end
    end
    panel:RefreshSliders()
    panel:SetItems(options.Items,options.Current)
    function panel:Layout()
        local viewport=Workspace.CurrentCamera.ViewportSize
        local topInset=game:GetService('GuiService'):GetGuiInset();local top=math.max(12,topInset.Y+8)
        local touch=UIS.TouchEnabled
        local width=math.min(options.Width or(touch and 204 or 224),viewport.X-24)
        local height=math.max(120,math.min(touch and(viewport.Y<520 and 220 or 320)or(options.Height or 340),viewport.Y-top-20))
        root.Size=U(width,height)
        header:FindFirstChild('Close list').Position=U(width-40,7)
        header:FindFirstChild('ListTitle').Size=U(width-60,44)
        scroll.Size=UDim2.new(1,-20,0,math.max(42,height-58-footerHeight))
        footer.Position=UDim2.new(0,10,1,-footerHeight-8)
        local position=root.Position
        local x=self.Placed and position.X.Offset or viewport.X-width-12;local y=self.Placed and position.Y.Offset or math.max(top,48)
        root.Position=U(clamp(x,8,math.max(8,viewport.X-width-8)),clamp(y,top,math.max(top,viewport.Y-height-8)));self.Placed=true
    end
    self:_connect(header.InputBegan,function(input)
        if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
        local start,origin=input.Position,root.Position
        self.WidgetDrag={Widget=panel,Input=input,Touch=input.UserInputType==Enum.UserInputType.Touch,Move=function(position)local delta=position-start;root.Position=U(origin.X.Offset+delta.X,origin.Y.Offset+delta.Y);panel:Layout()end}
    end)
    function panel:SetVisible(value)root.Visible=value==true;if value then self:Layout();self:RefreshSliders()elseif self.Window.SliderDrag and self.Window.SliderDrag.Panel==self then self.Window:_endSliderDrag()end end
    function panel:Destroy()root:Destroy();self.Window.FloatingLists[id]=nil end
    panel:Select(options.Current);panel:Layout();self.FloatingLists[id]=panel;return panel
end

function Window:_endSliderDrag()
    local drag=self.SliderDrag;self.SliderDrag=nil
    if drag and drag.Scroll and drag.Scroll.Parent then drag.Scroll.ScrollingEnabled=drag.ScrollEnabled end
end
function Window:SetMinimized(minimized)
    if self.Minimized==minimized then return end
    self.Minimized=minimized
    if minimized and self.Cinematic then self.Cinematic.Stop();self.Cinematic=nil;self:_finishEntrance()end
    self:_refreshSnowfall()
    self:_endSliderDrag();self.NavDrag=nil;self.Drag=nil;self.DragConsumed=false
    if minimized then self.EntranceVersion=(self.EntranceVersion or 0)+1;self.Intro.Visible=false;self.EntrancePending=false;self.Gui.Enabled=true end
    self.AnimationVersion+=1;local version=self.AnimationVersion
    if minimized then
        if self.Blur then self:_tween(self.Blur,{Size=0},.22) end
        self:_tween(self.Main,{GroupTransparency=1},.22)
        self:_tween(self.MainScale,{Scale=.88*(self.LayoutScale or 1)},.22)
        self:_later(self.ReducedMotion and 0 or .23,function()
            if self.AnimationVersion==version then self.Main.Visible=false;self.Toggle.Visible=true;self.Toggle.ImageTransparency=0 end
        end)
    else
        self.Main.Position=UDim2.fromScale(.5,.5);self:_layout()
        local center=self.Main.Position
        self.Main.Position=UDim2.new(center.X.Scale,center.X.Offset,center.Y.Scale,center.Y.Offset+14)
        self.Main.GroupTransparency=1;self.MainScale.Scale=.92*(self.LayoutScale or 1)
        self.Toggle.Visible=false;self.Main.Visible=true
        self:_tween(self.Main,{GroupTransparency=0,Position=center},.32)
        if self.Blur then self:_tween(self.Blur,{Size=self.Options.BackgroundBlur or 8},.4) end
        self:_tween(self.MainScale,{Scale=self.LayoutScale or 1},.32)
    end
end
local function configPath(self)
    local player=Players.LocalPlayer
    local key=self.Options.ProfileKey;local suffix=type(key)=='string'and key:match('^[%w_-]+$')and('-'..key)or''
    return 'WinterSoul/config-'..tostring(player and player.UserId or 0)..'-'..tostring(game.GameId or 0)..suffix..'.json'
end
local function savedNumber(value)local n=tonumber(value);return n and n==n and math.abs(n)<1e15 and n or 0 end
local criticalBountyFlags={['AutoBounty/Auto bounty']=true,['AutoBounty/Join team']=true,['AutoBountyGravity/Gravity bounty']=true,['AutoBountyGravity/Gravity join team']=true}
local function readSavedConfig(self)
    if type(readfile)~='function'then return self.Options.ConfigSeed end
    local best,chosen
    for _,path in ipairs({configPath(self),(configPath(self):gsub('WinterSoul/','WinterSoul-'))})do
        local ok,data=pcall(function()local raw=readfile(path);assert(#raw<=524288);return game:GetService('HttpService'):JSONDecode(raw)end)
        if ok and type(data)=='table'and data.Version==1 and data.UserId==Players.LocalPlayer.UserId and data.GameId==game.GameId then
            local at,revision=savedNumber(data.SavedAt),savedNumber(data.SavedRevision)
            if not best or at>savedNumber(best.SavedAt)or(at==savedNumber(best.SavedAt)and revision>savedNumber(best.SavedRevision))then best,chosen=data,path end
        end
    end
    if not best and type(self.Options.ConfigSeed)=='table'then best=self.Options.ConfigSeed end
    if not best and self.Options.ProfileKey then
        local legacy='WinterSoul/config-'..Players.LocalPlayer.UserId..'-'..tostring(game.GameId or 0)..'.json'
        for _,path in ipairs({legacy,(legacy:gsub('WinterSoul/','WinterSoul-'))})do
            local ok,data=pcall(function()local raw=readfile(path);assert(#raw<=524288);return game:GetService('HttpService'):JSONDecode(raw)end)
            if ok and type(data)=='table'and data.Version==1 and data.UserId==Players.LocalPlayer.UserId and data.GameId==game.GameId then best=data;break end
        end
    end
    if best then self.ConfigStoragePath=chosen;self.ConfigRevision=savedNumber(best.SavedRevision)end
    return best
end
function Window:ReadSavedConfig()return readSavedConfig(self)end
function Window:SaveConfig(overrides)
    if self.TeleportPending then return false,'Rejoin is pending.'end
    if type(writefile)~='function'then return false,'This runtime cannot save files.'end
    local flags,owners={},{}
    for flag,control in pairs(self.FlagMap)do
        local value=control.Get and control:Get()
        if type(overrides)=='table'and type(overrides[flag])==type(value)then value=overrides[flag]end
        if type(value)=='boolean'or type(value)=='string'or(type(value)=='number'and value==value and math.abs(value)<1e15)then
            if not((flag=='WindowWidth'and not self.PreferredWidth)or(flag=='WindowHeight'and not self.PreferredHeight))then flags[flag]=value;owners[flag]=control.Page.Name end
        end
    end
    if type(makefolder)=='function'then pcall(makefolder,'WinterSoul')end
    local data={Version=1,UserId=Players.LocalPlayer.UserId,GameId=game.GameId,Flags=flags,Pages=owners,Theme=self.Theme,EffectsVersion=1,SnowEnabled=self.SnowEnabled~=false,ReducedMotion=self.ReducedMotion,StartupAnimationEnabled=self.StartupAnimationEnabled~=false,WindowWidth=self.PreferredWidth,WindowHeight=self.PreferredHeight,Blur=self.Options.BackgroundBlur or 8,SavedAt=os.time(),SavedRevision=(self.ConfigRevision or 0)+1}
    local encoded=game:GetService('HttpService'):JSONEncode(data)
    local lastError;local attempted={}
    for _,path in ipairs({self.ConfigStoragePath or configPath(self),configPath(self),(configPath(self):gsub('WinterSoul/','WinterSoul-'))})do
        if attempted[path]then continue end;attempted[path]=true
        local ok,err=pcall(function()
            writefile(path,encoded)
            if type(readfile)=='function'then assert(readfile(path)==encoded,'The saved file could not be read back.')end
        end)
        if ok then self.ConfigStoragePath=path;self.ConfigRevision=data.SavedRevision;return true,'Settings saved on this device.'end
        lastError=err
    end
    return false,'Could not save settings: '..tostring(lastError)
end
function Window:LoadConfig()
    if type(readfile)~='function'then return false,'This runtime cannot read saved files.'end
    local saved=readSavedConfig(self)
    if not saved then return false,'No readable saved configuration was found.'end
    if type(saved)~='table'or saved.Version~=1 or saved.UserId~=Players.LocalPlayer.UserId or saved.GameId~=game.GameId or type(saved.Flags)~='table'then return false,'This configuration does not match your account and game.'end
    if self.Options.MigrateConfig then local migrated,err=pcall(self.Options.MigrateConfig,saved);if not migrated then return false,'Saved settings could not be migrated.'end end
    self.ConfigLoading=true
    for flag,value in pairs(saved.Flags)do
        if type(flag)=='string'and #flag<=256 and(type(value)=='boolean'or type(value)=='string'or(type(value)=='number'and value==value and math.abs(value)<1e15))then
            local page=type(saved.Pages)=='table'and saved.Pages[flag]
            if type(page)=='string'and self.PageMap[page]then self:EnsurePage(page)end
        end
    end
    local applied,skipped=0,0
    -- Apply parameters first, then off states, then explicitly requested on states.
    for flag,value in pairs(saved.Flags)do
        local c=self.FlagMap[flag]
        if not(c and c.Set and c.Get and type(c:Get())==type(value))then skipped+=1 end
    end
    -- Registration order preserves dependencies such as sea before island.
    for phase=1,3 do for _,control in ipairs(self.Controls)do
        local flag=control.Options.Flag;local value=flag and saved.Flags[flag]
        local matches=value~=nil and control.Set and control.Get and type(control:Get())==type(value)
        local turn=matches and(control.Kind=='Toggle'and(value and 3 or 2)or 1)or 0
        if turn==phase then
            local success=pcall(function()
                if value==false and control.Kind=='Toggle'and control:Get()==false and self.MonodyRuntime and self.MonodyRuntime:ShouldStopControl(control)and control.Options.Callback then
                    control.Options.Callback(false)
                else control:Set(value)end
            end)
            if success and control:Get()==value then applied+=1 else skipped+=1 end
        end
    end end
    if type(saved.WindowWidth)=='number'or type(saved.WindowHeight)=='number'then self:SetDimensions(saved.WindowWidth,saved.WindowHeight)end
    if type(saved.StartupAnimationEnabled)=='boolean'then self:SetStartupAnimation(saved.StartupAnimationEnabled)end
    if type(saved.SnowEnabled)=='boolean'then self:SetSnowflakes(saved.SnowEnabled)end
    if palettes[saved.Theme]then self:SetTheme(saved.Theme)end
    if type(saved.ReducedMotion)=='boolean'then self:SetReducedMotion(saved.ReducedMotion)end
    if type(saved.Blur)=='number'and saved.Blur==saved.Blur then self.Options.BackgroundBlur=clamp(saved.Blur,0,16);if self.Blur then self:_tween(self.Blur,{Size=self.Minimized and 0 or self.Options.BackgroundBlur})end end
    self.ConfigLoading=false;self:_queueConfigSave()
    return true,string.format('Restored %d settings%s.',applied,skipped>0 and(' · '..skipped..' unavailable')or'')
end

function Window:_queueConfigSave()
    if not self.AutoConfig or not self.ConfigReady or self.ConfigLoading or self.Destroyed then return end
    if self.ConfigSaveDelay then
        local old=self.ConfigSaveDelay
        if old.thread then pcall(task.cancel,old.thread)end
        self.Delays[old]=nil;self.ConfigSaveDelay=nil
    end
    self.ConfigSaveDelay=self:_later(.6,function()
        self.ConfigSaveDelay=nil
        local ok,message=self:SaveConfig()
        if not ok and self.ConfigError~=message then self:Notify('Configuration',message)end
        self.ConfigError=not ok and message or nil
    end)
end
function Window:EnableAutoConfig(onReady)
    if self.AutoConfig then return end
    self.AutoConfig=true;self.ConfigReady=false
    -- Some PC executors report a stale false from isfile even when readfile works.
    local found=readSavedConfig(self)~=nil
    if not found and not self.Options.ConfigReadyToRestore then self.ConfigReady=true;safe(onReady,self);self:_queueConfigSave();return end
    local attempts=0
    local function restore()
        if self.Destroyed then return end
        if self.Options.ConfigReadyToRestore and not self.Options.ConfigReadyToRestore()then self:_later(.1,restore);return end
        local player=Players.LocalPlayer
        local char=player and player.Character;local ready=char and char:FindFirstChild('HumanoidRootPart')and char:FindFirstChildOfClass('Humanoid')
        if not ready and attempts<40 then attempts+=1;self:_later(.25,restore);return end
        local ran,ok,message=true,true,nil
        if found then ran,ok,message=pcall(self.LoadConfig,self)end
        if not ran then self.ConfigLoading=false;message="Saved settings could not be fully restored.";ok=false end
        self.ConfigReady=true;safe(onReady,self)
        if not ok then self.ConfigError=message;self:Notify('Configuration',message)else self:_queueConfigSave()end
    end
    self:_later(0,restore)
end

function Window:AddCleanup(callback)
    assert(type(callback)=="function","Cleanup must be a function")
    self.Cleanups[#self.Cleanups+1]=callback;return callback
end
function Window:Destroy()
    if self.Destroyed then return end
    if self.AutoConfig and self.ConfigReady then self:SaveConfig()end
    self:_endSliderDrag();self:ClearWidgets()
    for _,panel in pairs(table.clone(self.FloatingLists or {}))do panel:Destroy()end
    self.Destroyed=true
    if self.Cinematic then self.Cinematic.Stop();self.Cinematic=nil end
    for i=#self.Cleanups,1,-1 do safe(self.Cleanups[i]) end;table.clear(self.Cleanups)
    for _,c in ipairs(self.Connections) do c:Disconnect() end
    for _,t in pairs(self.Tweens) do t:Cancel() end
    for token in pairs(self.Delays) do if token.thread then pcall(task.cancel,token.thread) end end
    for _,c in ipairs(self.StatsConnections) do c:Disconnect() end
    table.clear(self.StatsConnections)
    if self.Blur then self.Blur:Destroy() end
    table.clear(self.Tweens);table.clear(self.TweenGoals);table.clear(self.FlagMap);table.clear(self.Pages);table.clear(self.PageMap);self.Home=nil;self.ActivePage=nil
    self.Gui:Destroy();table.clear(self.Connections);table.clear(self.Delays);table.clear(self.Bindings);table.clear(self.Controls)
    if WinterSoul.Active==self then WinterSoul.Active=nil end
    if registry.__WinterSoulByDarling==self then registry.__WinterSoulByDarling=nil end
end
function Window:Batch(callback)
    self.BatchDepth+=1
    local ok,err=pcall(callback)
    self.BatchDepth-=1
    if self.BatchDepth==0 then self:_layout() end
    if not ok then error(err,0) end
end
function WinterSoul.FormatNumber(value)
    local n=tonumber(value);if not n then return "—" end
    if math.abs(n)>=1e9 then return string.format("%.2fB",n/1e9):gsub("%.00B","B")
    elseif math.abs(n)>=1e6 then return string.format("%.2fM",n/1e6):gsub("%.00M","M")
    elseif math.abs(n)>=1e3 then return string.format("%.1fK",n/1e3):gsub("%.0K","K") end
    return tostring(math.floor(n))
end
function Window:_bindStats(player)
    if not player then return end
    local function bind()
        for _,c in ipairs(self.StatsConnections) do c:Disconnect() end
        table.clear(self.StatsConnections)
        local data,leader=player:FindFirstChild("Data"),player:FindFirstChild("leaderstats")
        local watched={}
        local function update()
            local nextStats={}
            for key,node in pairs(watched) do nextStats[key]=tonumber(node.Value) end
            self.Stats=nextStats
            if self.Home then self.Home:SetStats(nextStats) end
            safe(self.Options.OnStatsChanged,nextStats)
        end
        local function connect(signal,fn) self.StatsConnections[#self.StatsConnections+1]=signal:Connect(function(...) if not self.Destroyed then fn(...) end end) end
        local function find(container,names)
            if container then for _,name in ipairs(names) do local node=container:FindFirstChild(name);if node then return node end end end
        end
        watched.Level=find(data,{"Level"})
        watched.Beli=find(data,{"Beli","Money","Cash"})
        watched.Fragments=find(data,{"Fragments","Fragment"})
        local teamName=player.Team and player.Team.Name or ""
        watched.Bounty=find(leader,teamName=="Marines" and {"Bounty/Honor","Honor","Bounty"} or {"Bounty/Honor","Bounty","Honor"}) or find(data,{"Bounty/Honor","Bounty","Honor"})
        for _,container in ipairs({data or false,leader or false}) do if container then connect(container.ChildAdded,bind);connect(container.ChildRemoved,bind) end end
        for _,node in pairs(watched) do connect(node:GetPropertyChangedSignal("Value"),update) end
        update()
    end
    self:_connect(player.ChildAdded,function(node) if node.Name=="Data" or node.Name=="leaderstats" then bind() end end)
    self:_connect(player.ChildRemoved,function(node) if node.Name=="Data" or node.Name=="leaderstats" then bind() end end)
    self:_connect(player:GetPropertyChangedSignal("Team"),bind)
    bind()
end
function Window:EnsurePage(name)
    local page=self.PageMap[name];if not page then return nil end
    if page.Factory and not page.Built then page.Built=true;self:Batch(function() page.Factory(page) end) end
    return page
end
function Window:CreateTab(options)
    assert(type(options.Name)=="string" and not self.PageMap[options.Name],"Tab name must be unique")
    local page=setmetatable({Window=self,Name=options.Name,Rows={},Height=0,Factory=options.Content,TwoColumns=options.Columns~=1},Page)
    page.Body=new("Frame",self.Content,{Name=options.Name,Size=UDim2.fromScale(1,1),Visible=false})
    page.Body:SetAttribute("SoulPage",options.Name)
    page.Scroll=new("ScrollingFrame",page.Body,{Name=options.Name.."Scroll",Size=UDim2.fromScale(1,1),CanvasSize=U(0,0),ScrollBarThickness=2,ScrollBarImageTransparency=.5,ScrollingEnabled=true,Active=true,ScrollingDirection=Enum.ScrollingDirection.Y,ElasticBehavior=Enum.ElasticBehavior.WhenScrollable,ClipsDescendants=true})
    page.Button=self:_button(self.Nav,options.Name,0,0,100,44,function() self:SelectPage(options.Name) end)
    page.TabText=self:_text(page.Button,"TabText",options.Name,0,0,100,44,15,medium)
    page.TabText.TextXAlignment=Enum.TextXAlignment.Center
    self.Pages[#self.Pages+1]=page;self.PageMap[options.Name]=page
    if not self.ActivePage then self:SelectPage(options.Name) end
    self:_layout();return page
end
function Page:_row(name,height)
    local w=self.Window
    local section=name:sub(1,8)=="Section_"
    local root=section and new("Frame",self.Scroll,{Name=name,Size=U(100,height)}) or w:_surface(self.Scroll,name,0,0,100,height,22,"card",.27)
    if not section then w:_border(root,.9) end
    local row={Root=root,Height=height};self.Rows[#self.Rows+1]=row
    return row
end
function Page:CreateSection(options)
    local row=self:_row("Section_"..options.Name,68);row.FullWidth=true;row.Root.BackgroundTransparency=1
    local border=row.Root:FindFirstChildOfClass("UIStroke");if border then border.Enabled=false end
    local title=self.Window:_text(row.Root,"SectionTitle",options.Name,0,4,300,28,23,medium)
    local sub=self.Window:_text(row.Root,"SectionDescription",options.Description or "",0,35,300,24,14,nil,"muted");sub.TextWrapped=true;sub.TextYAlignment=Enum.TextYAlignment.Top
    title.TextSize=21;title.TextWrapped=true
    row.Layout=function(width)
        local lines=math.max(1,math.ceil(#options.Name*21*.55/math.max(80,width)))
        local titleH=lines*26;title.Size=U(width,titleH)
        if options.Description and options.Description~="" then
            sub.Visible=true;sub.Position=U(0,titleH+9);sub.Size=U(width,width<420 and 42 or 24);row.Height=titleH+15+sub.Size.Y.Offset
        else sub.Visible=false;row.Height=math.max(48,titleH+12) end
    end
    self.Window:_layout();return row
end
local function register(page,options,kind,row,initial)
    local w=page.Window
    local control={Kind=kind,Options=options,Root=row.Root,Value=initial,Page=page}
    if options.Flag then
        assert(not w.FlagMap[options.Flag],"Duplicate flag: "..options.Flag)
        w.FlagMap[options.Flag]=control;w.Flags[options.Flag]=initial
    end
    w.Controls[#w.Controls+1]=control
    function control:_change(value,silent)
        if self.Value==value then return end
        local previous=self.Value
        self.Value=value;if options.Flag then w.Flags[options.Flag]=value end
        if self.Refresh then self.Refresh() end
        if not silent and options.Callback then
            local ok,result=pcall(options.Callback,value)
            if not ok or result==false then
                self.Value=previous;if options.Flag then w.Flags[options.Flag]=previous end
                if self.Refresh then self.Refresh()end
                if not ok then w:Notify(options.Name,tostring(result):sub(1,170))end
            end
        end
        for _,widget in pairs(w.Widgets or {})do if widget.Control==self then widget:Refresh()end end
        if criticalBountyFlags[options.Flag]and w.AutoConfig and w.ConfigReady and not w.ConfigLoading and not w.Destroyed then
            local ok,message=w:SaveConfig();w.ConfigError=not ok and message or nil
            if not ok then w:Notify('Configuration',message)end
        end
        w:_queueConfigSave()
    end
    function control:Get() return self.Value end
    function control:SetVisible(visible) row.Hidden=not visible;row.Root.Visible=visible;w:_layout() end
    return control
end
function Page:CreateToggle(options)
    local w=self.Window;local row=self:_row(options.Name,82);row.Compact=true
    local name=w:_text(row.Root,"Name",options.Name,18,12,250,27,16,medium)
    local desc=w:_text(row.Root,"Description",options.Description or "",18,41,250,28,12,nil,"muted");desc.TextWrapped=true;desc.TextYAlignment=Enum.TextYAlignment.Top
    local control=register(self,options,"Toggle",row,options.CurrentValue==true)
    local button=w:_button(row.Root,"Toggle_"..options.Name,0,19,64,44,function() control:Set(not control.Value) end,"clear")
    local track=w:_surface(button,"SwitchTrack",6,8,52,28,14,"field",.32)
    local knob=w:_surface(track,"Knob",3,3,22,22,11,"white")
    local check=w:_icon(knob,"check",5,5,12,C(40,50,34))
    local outline=w:_border(track,.55)
    control.Refresh=function()
        outline.Transparency=control.Value and .18 or .55
        w:_tween(track,{BackgroundColor3=control.Value and w.Palette.toggle or w.Palette.switchOff,BackgroundTransparency=control.Value and .05 or .42},.2)
        w:_tween(knob,{Position=U(control.Value and 27 or 3,3)},.2);check.Visible=control.Value
    end
    function control:Set(value,silent) self:_change(value==true,silent) end
    name.TextWrapped=true
    row.Layout=function(width)
        local textWidth=math.max(80,width-108)
        local titleH=math.max(20,math.ceil(#options.Name*16*.56/textWidth)*20)
        local compact=not options.Description or options.Description==""
        if compact then row.Height=math.max(58,titleH+22);name.Position=U(18,(row.Height-titleH)/2);desc.Visible=false
        else
            local descH=math.max(18,math.ceil(#options.Description*12*.58/textWidth)*17)
            row.Height=math.max(82,12+titleH+3+descH+12);name.Position=U(18,12);desc.Position=U(18,15+titleH);desc.Size=U(textWidth,descH);desc.Visible=true
        end
        name.Size=U(textWidth,titleH);button.Position=U(width-78,(row.Height-44)/2)
    end
    control.Refresh();w:_layout();return control
end
function Page:CreateSlider(options)
    local w=self.Window
    local min,max=options.Min or (options.Range and options.Range[1]) or 0,options.Max or (options.Range and options.Range[2]) or 100
    local step=options.Increment or 1;assert(max>min and step>0,"Slider needs Max > Min and Increment > 0")
    local row=self:_row(options.Name,118)
    local name=w:_text(row.Root,"Name",options.Name,22,18,200,26,17,medium)
    local valuePill=w:_surface(row.Root,"ValueBadge",0,16,108,28,14,"field",.65)
    local value=w:_text(valuePill,"Value","",0,0,108,28,14,medium)
    value.TextXAlignment=Enum.TextXAlignment.Center
    local track=w:_surface(row.Root,"Track",22,76,100,9,5,"field",.25)
    local fill=w:_surface(track,"Fill",0,0,0,9,5,"accent")
    local knob=w:_surface(track,"Thumb",0,-7,23,23,12,"white");knob.AnchorPoint=V(.5,0)
    w:_border(knob,.88)
    local desc=w:_text(row.Root,"Description",options.Description or "",22,45,280,22,13,nil,"muted")
    local control=register(self,options,"Slider",row,clamp(options.CurrentValue or min,min,max))
    local hit=w:_button(row.Root,"Slider_"..options.Name,22,62,100,44,nil,"clear")
    hit:SetAttribute("SoulSlider",true)
    local function normalize(n)
        local value=tonumber(n);if not value or value~=value then value=min end
        local origin=options.StepOrigin or min
        return clamp(origin+math.floor((clamp(value,min,max)-origin)/step+.5)*step,min,max)
    end
    function control:Set(n,silent) self:_change(normalize(n),silent) end
    control.Value=normalize(control.Value)
    if options.Flag then w.Flags[options.Flag]=control.Value end
    control.Refresh=function()
        local ratio=(control.Value-min)/(max-min)
        local formatted=step<1 and string.format("%.2f",control.Value):gsub("0+$",""):gsub("%.$","") or tostring(control.Value)
        value.Text=formatted..(options.Suffix and " "..options.Suffix or "")
        fill.Size=UDim2.new(ratio,0,1,0);knob.Position=UDim2.new(ratio,0,0,-7)
    end
    control.FromRatio=function(r) control:Set(min+clamp(r,0,1)*(max-min)) end
    local function move(position) control.FromRatio((position.X-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X)) end
    w:_connect(hit.InputBegan,function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            if w.SliderDrag then return end
            local scroll=hit:FindFirstAncestorWhichIsA("ScrollingFrame")
            w.SliderDrag={Input=input,Move=move,Touch=input.UserInputType==Enum.UserInputType.Touch,Scroll=scroll,ScrollEnabled=scroll and scroll.ScrollingEnabled~=false}
            if scroll then scroll.ScrollingEnabled=false end
            move(input.Position)
        elseif input.KeyCode==Enum.KeyCode.Left then control:Set(control.Value-step)
        elseif input.KeyCode==Enum.KeyCode.Right then control:Set(control.Value+step)
        end
    end)
    row.Layout=function(width)
        local narrow=width<380;local compact=not options.Description or options.Description=="";row.Height=narrow and 130 or (compact and 90 or 106)
        valuePill.Position=U(width-130,narrow and 72 or 16);name.Size=U(narrow and width-44 or width-176,26)
        track.Position=U(22,narrow and 104 or (compact and 62 or 76));hit.Position=U(22,narrow and 88 or (compact and 46 or 60));desc.Visible=not compact
        track.Size=U(width-44,9);hit.Size=U(width-44,44);desc.Size=U(width-44,22)
    end
    control.Refresh();w:_layout();return control
end
function Page:CreateButton(options)
    local w=self.Window;local row=self:_row(options.Name,88);row.Compact=true
    local name=w:_text(row.Root,"Name",options.Name,18,12,260,27,16,medium)
    local desc=w:_text(row.Root,"Description",options.Description or "",18,41,260,28,12,nil,"muted")
    local button=w:_circle(row.Root,"Button_"..options.Name,options.Icon or "check",0,22,44,function() safe(options.Callback) end,true)
    desc.TextWrapped=true
    name.TextWrapped=true
    row.Layout=function(width)
        local textWidth=math.max(80,width-96);local titleH=math.max(20,math.ceil(#options.Name*16*.56/textWidth)*20)
        if not options.Description or options.Description=="" then row.Height=math.max(62,titleH+24);name.Position=U(18,(row.Height-titleH)/2);desc.Visible=false
        else
            local descH=math.max(18,math.ceil(#options.Description*12*.58/textWidth)*17)
            row.Height=math.max(82,12+titleH+3+descH+12);name.Position=U(18,12);desc.Position=U(18,titleH+15);desc.Size=U(textWidth,descH);desc.Visible=true
        end
        name.Size=U(textWidth,titleH);button.Position=U(width-62,(row.Height-44)/2)
    end
    local control=register(self,options,'Button',row,nil);control.Click=function()safe(options.Callback)end
    w:_layout();return control
end
function Page:CreateDropdown(options)
    local w=self.Window;assert(type(options.Options)=="table" and #options.Options>0,"Dropdown needs Options")
    assert(not options.CurrentOption or table.find(options.Options,options.CurrentOption),"Unknown current dropdown option")
    local row=self:_row(options.Name,104)
    local title=w:_text(row.Root,"Name",options.Name,18,10,300,27,16,medium)
    local control=register(self,options,"Dropdown",row,options.CurrentOption or options.Options[1])
    local button
    local function open()
        control.Open=not control.Open
        if not control.List then
            local viewportHeight=math.min(220,#options.Options*44)
            control.List=new("ScrollingFrame",row.Root,{Name="Options",Position=U(14,100),Size=U(row.Root.Size.X.Offset-28,viewportHeight),CanvasSize=U(0,#options.Options*44),ScrollBarThickness=2,ClipsDescendants=true,ScrollingDirection=Enum.ScrollingDirection.Y,BackgroundTransparency=0})
            corner(control.List,16);w:_bind(control.List,"BackgroundColor3","shade")
            local pool={}
            local function updateChoices()
                local first=math.floor(control.List.CanvasPosition.Y/44)+1
                first=math.clamp(first,1,math.max(1,#options.Options-#pool+1))
                for i,entry in ipairs(pool) do
                    local index=first+i-1;entry.Button:SetAttribute("ChoiceIndex",index)
                    entry.Button.Name="Choose_"..tostring(options.Options[index]);entry.Text.Text=tostring(options.Options[index])
                    entry.Button.Position=U(6,(index-1)*44)
                end
            end
            for _=1,math.min(7,#options.Options) do
                local choice
                choice=w:_button(control.List,"Choice",6,0,200,44,function()
                    control:Set(options.Options[choice:GetAttribute("ChoiceIndex")]);control.Open=false;control.List.Visible=false;row.Height=104;w:_layout()
                end,"clear")
                local text=w:_text(choice,"Option","",10,0,180,44,14);text.TextWrapped=true
                pool[#pool+1]={Button=choice,Text=text}
            end
            w:_connect(control.List:GetPropertyChangedSignal("CanvasPosition"),updateChoices);updateChoices()
        end
        row.Height=control.Open and 108+math.min(220,#options.Options*44) or 104;control.List.Visible=control.Open;w:_layout()
    end
    button=w:_button(row.Root,"Dropdown_"..options.Name,14,46,200,44,open);corner(button,15)
    local val=w:_text(button,"Selected",tostring(control.Value),14,0,200,44,14,medium)
    local chevron=w:_icon(button,"chevron-down",160,12,20)
    function control:Set(value,silent) assert(table.find(options.Options,value),"Unknown dropdown option");self:_change(value,silent) end
    function control:SetOptions(values,current,silent)
        assert(type(values)=="table" and #values>0,"Dropdown needs options")
        options.Options=values
        if self.List then self.List:Destroy();self.List=nil end
        self.Open=false;row.Height=104
        local nextValue=table.find(values,current or self.Value) and (current or self.Value) or values[1]
        self:_change(nextValue,silent~=false);self.Refresh();w:_layout()
    end
    control.Refresh=function() val.Text=tostring(control.Value) end
    row.Layout=function(width)
        title.Size=U(width-36,27);button.Size=U(width-28,44);val.Size=U(width-84,44);chevron.Position=U(width-66,12)
        if control.List then
            control.List.Size=U(width-28,math.min(220,#options.Options*44))
            for _,child in ipairs(control.List:GetChildren()) do if child:IsA("TextButton") then child.Size=U(width-40,44);local text=child:FindFirstChild("Option");text.Size=U(width-60,44) end end
        end
    end
    w:_layout();return control
end
function Page:CreateInput(options)
    local w=self.Window;local row=self:_row(options.Name,104)
    local title=w:_text(row.Root,"Name",options.Name,18,10,300,27,16,medium)
    local field=w:_surface(row.Root,"InputField",14,46,200,44,15,"field",.45);field.ClipsDescendants=true
    local box=new("TextBox",field,{Name="Input_"..options.Name,Text=options.CurrentValue or "",PlaceholderText=options.PlaceholderText or "Type here…",Size=UDim2.new(1,-28,1,0),Position=U(14,0),ClearTextOnFocus=false,ClipsDescendants=true,TextXAlignment=Enum.TextXAlignment.Left,TextSize=16})
    w:_bind(box,"TextColor3","text");w:_bind(box,"PlaceholderColor3","muted")
    local control=register(self,options,"Input",row,options.CurrentValue or "")
    function control:Set(value,silent) self:_change(tostring(value),silent) end
    control.Refresh=function() box.Text=control.Value end
    w:_connect(box.FocusLost,function() control:Set(box.Text) end)
    row.Layout=function(width) title.Size=U(width-44,27);field.Size=U(width-28,44) end
    w:_layout();return control
end
function Page:CreateParagraph(options)
    local w=self.Window;local row=self:_row(options.Name,132);row.FullWidth=true
    local title=w:_text(row.Root,"Name",options.Name,18,14,200,28,16,medium)
    local desc=w:_text(row.Root,"Description",options.Content or "",18,47,200,64,13,nil,"muted");desc.TextWrapped=true;desc.TextYAlignment=Enum.TextYAlignment.Top
    row.Layout=function(width)
        local textWidth=math.max(80,width-36)
        -- A conservative bound avoids clipping long user notes without per-frame measurement.
        local lines=0
        for line in (desc.Text.."\n"):gmatch("([^\n]*)\n") do lines+=math.max(1,math.ceil(#line*13*.61/textWidth)) end
        lines=math.max(2,lines)
        local textHeight=math.ceil(lines*18)
        row.Height=math.max(112,47+textHeight+16)
        title.Size=U(textWidth,28);desc.Size=U(textWidth,textHeight)
    end
    w:_layout();return {Set=function(_,text) desc.Text=tostring(text);w:_layout() end,Root=row.Root}
end
function Window:LogAutomation(channel,level,message)
    if self.Destroyed then return end
    self.AutomationLogs=self.AutomationLogs or {}
    local log=self.AutomationLogs[channel]or {Entries={},Version=0};self.AutomationLogs[channel]=log
    level=tostring(level or 'INFO'):upper()
    message=tostring(message or ''):gsub('https?://[^%s]+','[URL]'):gsub('gh[pousr]_[%w]+','[token]'):sub(1,700)
    local last=log.Entries[#log.Entries]
    if last and last.Level==level and last.Message==message then last.Count+=1;last.Time=os.date('%H:%M:%S')
    else log.Entries[#log.Entries+1]={Level=level,Message=message,Count=1,Time=os.date('%H:%M:%S')};if #log.Entries>100 then table.remove(log.Entries,1)end end
    log.Version+=1
    if log.View then log.View:RequestRefresh()end
end
function Window:GetAutomationLogs(channel)
    return self.AutomationLogs and self.AutomationLogs[channel]and self.AutomationLogs[channel].Entries or {}
end
function Page:CreateAutomationLog(options)
    local w=self.Window;local channel=options.Channel
    w.AutomationLogs=w.AutomationLogs or {};local log=w.AutomationLogs[channel]or {Entries={},Version=0};w.AutomationLogs[channel]=log
    local row=self:_row('AutomationLog_'..channel,254);row.FullWidth=true
    local title=w:_text(row.Root,'LogTitle','Activity log',18,12,180,30,16,medium)
    local copy=w:_circle(row.Root,'Copy logs','copy',0,12,32,function()
        local lines={};for _,entry in ipairs(log.Entries)do lines[#lines+1]=entry.Time..' ['..entry.Level..'] '..entry.Message..(entry.Count>1 and(' ×'..entry.Count)or'')end
        local fn=setclipboard or toclipboard or set_clipboard
        if type(fn)=='function'then local ok=pcall(fn,table.concat(lines,'\n'));w:Notify('Logs',ok and 'Copied to clipboard.'or'Copy failed.')else w:Notify('Logs','Clipboard is unavailable in this runtime.')end
    end)
    local copyText=w:_text(copy,'CopyLabel','Copy',0,0,32,32,10,medium);copyText.TextXAlignment=Enum.TextXAlignment.Center
    local clear=w:_circle(row.Root,'Clear logs','x',0,12,32,function()table.clear(log.Entries);log.Version+=1;if log.View then log.View:Refresh()end end)
    local scroll=new('ScrollingFrame',row.Root,{Name='LogScroll',CanvasSize=U(0,0),Position=U(14,54),Size=U(400,182),BackgroundTransparency=1,BorderSizePixel=0,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollingEnabled=true,Active=true,ScrollBarThickness=3,ClipsDescendants=true})
    local content=w:_text(scroll,'LogContents','No activity yet.',4,0,380,180,12,nil,'muted');content.TextWrapped=true;content.TextYAlignment=Enum.TextYAlignment.Top
    local view={Width=400,Scroll=scroll,Content=content}
    function view:RequestRefresh()
        if w.ActivePage~=self.Page or w.Minimized then return end
        if self.Queued then return end
        if os.clock()-(self.LastRefresh or -1)>=.2 then self:Refresh();return end
        self.Queued=true
        w:_later(.2,function()self.Queued=false;if w.ActivePage==self.Page and not w.Minimized then self:Refresh()end end)
    end
    view.Page=self
    function view:Refresh()
        if self.LastVersion==log.Version and self.LastWidth==self.Width then return end
        local nearBottom=scroll.CanvasPosition.Y>=math.max(0,scroll.CanvasSize.Y.Offset-scroll.Size.Y.Offset-36)
        self.LastVersion=log.Version;self.LastWidth=self.Width;self.LastRefresh=os.clock()
        local lines={};local height=0;local chars=math.max(20,math.floor((self.Width-16)/6.5))
        for _,entry in ipairs(log.Entries)do
            local line=entry.Time..'  '..entry.Level..'  '..entry.Message..(entry.Count>1 and(' ×'..entry.Count)or'')
            lines[#lines+1]=line
            for part in (line..'\n'):gmatch('(.-)\n')do height+=math.max(1,math.ceil(#part/chars))*18 end
            height+=7
        end
        content.Text=#lines>0 and table.concat(lines,'\n\n')or'No activity yet.'
        content.Size=U(self.Width-12,math.max(176,height));scroll.CanvasSize=U(0,math.max(182,height+8))
        if nearBottom then scroll.CanvasPosition=V(0,math.max(0,scroll.CanvasSize.Y.Offset-scroll.Size.Y.Offset))end
    end
    row.Layout=function(width)
        title.Size=U(width-112,30);copy.Position=U(width-94,12);clear.Position=U(width-52,12)
        scroll.Size=U(width-28,182);view.Width=width-28;view:Refresh()
    end
    log.View=view;w:_layout();return view
end

function Page:CreateMusicVisualizer(sound)
    local w=self.Window;local page=self;local row=self:_row('MusicVisualizer',160);row.FullWidth=true
    local title=w:_text(row.Root,'VisualizerTitle','Now playing',18,10,240,28,16,medium)
    local baseline=w:_surface(row.Root,'Baseline',18,132,300,2,1,'muted',.5)
    local bars={};local levels={};local width=300;local elapsed=0;local connection
    for i=1,40 do
        local bar=w:_surface(row.Root,'AudioBar_'..i,0,0,4,2,2,'accent',.15)
        bar.AnchorPoint=Vector2.new(0,1);bars[i]=bar;levels[i]=0
    end
    local function flat()
        for i,bar in ipairs(bars)do levels[i]=0;bar.Size=U(bar.Size.X.Offset,2)end
    end
    local function refresh()
        local active=sound and(sound.IsPlaying or sound.Playing)and page.Body.Visible and not w.Minimized and not w.Destroyed
        if not active then if connection then connection:Disconnect();connection=nil end;flat();return end
        if connection then return end
        connection=game:GetService('RunService').Heartbeat:Connect(function(dt)
            elapsed+=dt;if elapsed<1/30 then return end;local delta=elapsed;elapsed=0
            local amplitude=clamp((tonumber(sound.PlaybackLoudness)or 0)/600,0,1)
            for i,bar in ipairs(bars)do
                local weight=.25+.75*math.abs(math.sin(i*.67+os.clock()*2))
                local target=amplitude*weight
                levels[i]+=(target-levels[i])*math.min(1,delta*(target>levels[i]and 18 or 8))
                bar.Size=U(bar.Size.X.Offset,2+levels[i]*86)
            end
        end)
    end
    row.Layout=function(available)
        width=math.max(80,available-36);baseline.Size=U(width,2);title.Size=U(width,28)
        local count=available<430 and 24 or 40;local gap=3;local barWidth=(width-gap*(count-1))/count
        for i,bar in ipairs(bars)do bar.Visible=i<=count;bar.Position=U(18+(i-1)*(barWidth+gap),130);bar.Size=U(barWidth,math.max(2,bar.Size.Y.Offset))end
    end
    w:_connect(page.Body:GetPropertyChangedSignal('Visible'),refresh)
    w:_connect(w.Main:GetPropertyChangedSignal('Visible'),refresh)
    if sound then for _,property in ipairs({'IsPlaying','Playing'})do w:_connect(sound:GetPropertyChangedSignal(property),refresh)end end
    w:AddCleanup(function()if connection then connection:Disconnect();connection=nil end end)
    local view={Root=row.Root,Bars=bars,Refresh=refresh,Sound=sound};self.MusicVisualizer=view
    refresh();w:_layout();return view
end

function Page:CreatePlayerInspector(options)
    options=options or {};local w=self.Window;local page=self
    local row=self:_row('PlayerInspector',470);row.FullWidth=true;row.Root.ClipsDescendants=true
    local inspector={Rows={},Player=nil,Connections={},Version=0,Filter='',Values={}}
    local roster=new('ScrollingFrame',row.Root,{Name='PlayerRoster',BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,ScrollingEnabled=true,Active=true,ClipsDescendants=true})
    local profile=new('Frame',row.Root,{Name='PlayerDetails',BackgroundTransparency=1})
    local name=w:_text(profile,'DisplayName','Choose a player',18,10,300,30,21,medium)
    local username=w:_text(profile,'Username','',18,42,300,24,13,nil,'muted')
    local portrait=w:_surface(profile,'AvatarBackdrop',18,82,180,270,22,'shade',.35)
    local thumbnail=new('ImageLabel',portrait,{Name='FullBodyThumbnail',Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit})
    local view=new('ViewportFrame',portrait,{Name='CharacterPreview',Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false,Ambient=C(208,212,225),LightColor=Color3.new(1,1,1),LightDirection=Vector3.new(-1,-1,-1)})
    local fields={'Health','Level','Bounty / Honor','Team','Fruit','Sword','Melee','Gun','Equipped','Race'}
    local labels={};for _,field in ipairs(fields)do
        local card=w:_surface(profile,field,0,0,200,58,15,'field',.6)
        local title=w:_text(card,'Label',field,12,5,180,18,11,nil,'muted')
        local value=w:_text(card,'Value','Not replicated',12,25,180,26,14,medium)
        labels[field]={Card=card,Title=title,Value=value}
    end
    local note=w:_text(profile,'ReplicationNote','Only information shared with your client is shown.',18,0,400,38,11,nil,'muted');note.TextWrapped=true
    local function disconnect()
        for _,c in ipairs(inspector.Connections)do c:Disconnect()end;table.clear(inspector.Connections)
    end
    local function bind(signal,fn)inspector.Connections[#inspector.Connections+1]=signal:Connect(fn)end
    local function dataValue(parent,names)
        for _,key in ipairs(names)do local node=parent and parent:FindFirstChild(key);if node and node.Value~=nil then return node.Value end end
    end
    local function weapon(kind)
        local selected=inspector.Player;if not selected then return end
        for _,container in pairs({selected.Character,selected:FindFirstChild('Backpack')})do
            for _,tool in ipairs(container:GetChildren())do if tool:IsA('Tool')then
                local category=tool.ToolTip;if not category or category==''then category=tool:GetAttribute('WeaponType')or tool:GetAttribute('ItemType')end
                if category==kind then return tool.Name end
            end end
        end
    end
    function inspector:Refresh()
        local selected=self.Player;local data=selected and selected:FindFirstChild('Data')
        local leader=selected and selected:FindFirstChild('leaderstats')
        local char=selected and selected.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
        local tool=char and char:FindFirstChildOfClass('Tool')
        local function stringData(names)local v=dataValue(data,names);return type(v)=='string'and v~=''and v or nil end
        local health=hum and type(hum.Health)=='number'and type(hum.MaxHealth)=='number'and(math.floor(hum.Health)..' / '..math.floor(hum.MaxHealth))
        local values={Health=health,Level=dataValue(data,{'Level'}),['Bounty / Honor']=dataValue(leader,{'Bounty/Honor','Bounty / Honor','Bounty','Honor'}),
            Team=selected and selected.Team and selected.Team.Name,Fruit=stringData({'DevilFruit','Fruit'}),
            Sword=weapon('Sword')or stringData({'EquippedSword','Sword'}),Melee=weapon('Melee')or stringData({'FightingStyle','Melee'}),
            Gun=weapon('Gun')or stringData({'EquippedGun','Gun'}),Equipped=tool and tool.Name,Race=stringData({'Race'})}
        for _,field in ipairs(fields)do
            local value=values[field];if value==nil or value==''then value='Not replicated'end
            labels[field].Value.Text=tostring(value);self.Values[field]=value
        end
    end
    local previewModel,lastPreviewCharacter
    local function refreshBody()
        local selected=inspector.Player;local char=selected and selected.Character
        if char==lastPreviewCharacter and previewModel then return end
        lastPreviewCharacter=char
        if previewModel then previewModel:Destroy();previewModel=nil end
        view.Visible=false;thumbnail.Visible=true
        local selected=inspector.Player;local char=selected and selected.Character
        if not char then return end
        local original=char.Archivable
        local ok,copy=pcall(function()char.Archivable=true;return char:Clone()end)
        char.Archivable=original
        if not ok or not copy then return end
        local rendered=pcall(function()
            for _,d in ipairs(copy:GetDescendants())do
                if d:IsA('Tool')or d:IsA('LuaSourceContainer')or d:IsA('BaseRemoteEvent')or d:IsA('RemoteFunction')or d:IsA('Sound')or d:IsA('ParticleEmitter')or d:IsA('Beam')or d:IsA('Trail')or d:IsA('BodyMover')then d:Destroy()
                elseif d:IsA('BasePart')then d.Anchored=true;d.CanCollide=false;d.CanTouch=false;d.CanQuery=false end
            end
            copy:PivotTo(CFrame.new())
            local box,size=copy:GetBoundingBox();assert(size.Magnitude>0 and size.Magnitude<150)
            local world=view:FindFirstChild('AvatarWorld')or new('WorldModel',view,{Name='AvatarWorld'})
            copy.Parent=world
            local camera=view:FindFirstChildOfClass('Camera')or new('Camera',view,{FieldOfView=32})
            camera.CFrame=CFrame.lookAt(box.Position+Vector3.new(size.Y*.18,size.Y*.04,-math.max(size.Y*1.85,size.X*2)),box.Position)
            view.CurrentCamera=camera;previewModel=copy;view.Visible=true;thumbnail.Visible=false
        end)
        if not rendered then copy:Destroy()end
    end
    function inspector:RefreshBody()lastPreviewCharacter=nil;refreshBody()end
    local queued=false;local reconnect
    local function schedule()
        if queued then return end;queued=true
        w:_later(0,function()queued=false;if not w.Destroyed then reconnect();inspector:Refresh();refreshBody()end end)
    end
    reconnect=function()
        disconnect();local selected=inspector.Player;if not selected then return end
        bind(selected.CharacterAdded,schedule);bind(selected.CharacterRemoving,schedule)
        bind(selected.ChildAdded,schedule);bind(selected.ChildRemoved,schedule)
        bind(selected:GetPropertyChangedSignal('Team'),function()inspector:Refresh()end)
        for _,container in pairs({selected:FindFirstChild('Data'),selected:FindFirstChild('leaderstats'),selected.Character,selected:FindFirstChild('Backpack')})do
            bind(container.ChildAdded,schedule);bind(container.ChildRemoved,schedule)
            for _,child in ipairs(container:GetChildren())do
                if child:IsA('ValueBase')or child:IsA('StringValue')or child:IsA('NumberValue')or child:IsA('IntValue')then bind(child:GetPropertyChangedSignal('Value'),function()inspector:Refresh()end)
                elseif child:IsA('Humanoid')then bind(child.HealthChanged,function()inspector:Refresh()end);bind(child:GetPropertyChangedSignal('MaxHealth'),function()inspector:Refresh()end)
                elseif child:IsA('Tool')then bind(child:GetPropertyChangedSignal('ToolTip'),function()inspector:Refresh()end)end
            end
        end
    end
    function inspector:SetPlayer(selected)
        if self.Player==selected then return end
        self.Version+=1;local version=self.Version;self.Player=selected
        name.Text=selected and selected.DisplayName or 'Choose a player';username.Text=selected and('@'..selected.Name)or''
        thumbnail.Image='';thumbnail:SetAttribute('WinterSoulIdentityUserId',selected and selected.UserId or nil);view:SetAttribute('WinterSoulIdentityUserId',selected and selected.UserId or nil);reconnect();self:Refresh();refreshBody()
        for player,entry in pairs(self.Rows)do entry.Root.BackgroundTransparency=player==selected and .12 or .65 end
        if options.OnSelection then options.OnSelection(selected)end
        if selected then w:_later(0,function()
            local ok,url=pcall(function()return Players:GetUserThumbnailAsync(selected.UserId,Enum.ThumbnailType.AvatarThumbnail,Enum.ThumbnailSize.Size420x420)end)
            if ok and not w.Destroyed and self.Version==version then thumbnail.Image=url end
        end)end
    end
    function inspector:SetSearch(query)self.Filter=tostring(query or ''):lower();self:LayoutRoster()end
    function inspector:LayoutRoster()
        local i=0
        for _,selected in ipairs(self.Order or {})do
            local entry=self.Rows[selected];local visible=self.Filter==''or selected.Name:lower():find(self.Filter,1,true)or selected.DisplayName:lower():find(self.Filter,1,true)
            entry.Root.Visible=visible~=nil and visible~=false
            if visible then
                entry.Root.Position=U(self.Narrow and i*148 or 0,self.Narrow and 0 or i*62)
                entry.Root.Size=U(self.Narrow and 140 or 178,54);entry.Name.Size=U(self.Narrow and 90 or 128,24);entry.Handle.Size=U(self.Narrow and 90 or 128,18);i+=1
            end
        end
        roster.CanvasSize=self.Narrow and U(i*148,0)or U(0,i*62)
    end
    function inspector:RefreshRoster(excluded)
        local present={};self.Order={}
        for _,selected in ipairs(Players:GetPlayers())do if selected~=excluded then present[selected]=true;self.Order[#self.Order+1]=selected end end
        table.sort(self.Order,function(a,b)return a.Name:lower()<b.Name:lower()end)
        self.FreeRows=self.FreeRows or {}
        for selected,entry in pairs(self.Rows)do if not present[selected]then
            entry.Root.Visible=false;entry.Player=nil;self.Rows[selected]=nil;self.FreeRows[#self.FreeRows+1]=entry
        end end
        for _,selected in ipairs(self.Order)do if not self.Rows[selected]then
            local entry=table.remove(self.FreeRows)
            if not entry then
                entry={}
                entry.Root=w:_button(roster,'Player',0,0,178,54,function()if entry.Player then self:SetPlayer(entry.Player)end end)
                entry.Avatar=new('ImageLabel',entry.Root,{Name='Avatar',BackgroundTransparency=1,Position=U(8,10),Size=U(32,32),ScaleType=Enum.ScaleType.Fit})
                entry.Name=w:_text(entry.Root,'DisplayName','',46,6,128,24,13,medium)
                entry.Handle=w:_text(entry.Root,'Username','',46,29,128,18,10,nil,'muted')
            end
            entry.Player=selected;entry.Root.Name='Player_'..selected.Name
            entry.Avatar.Image='rbxthumb://type=AvatarHeadShot&id='..selected.UserId..'&w=150&h=150'
            entry.Name.Text=selected.DisplayName;entry.Handle.Text='@'..selected.Name;self.Rows[selected]=entry
        end end
        if self.Player and not present[self.Player]then self:SetPlayer(nil)end
        self:LayoutRoster()
    end
    row.Layout=function(width)
        inspector.Narrow=width<720
        local narrow=inspector.Narrow
        rect(roster,14,14,narrow and width-28 or 190,narrow and 66 or 438)
        roster.ScrollingDirection=narrow and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
        local x=narrow and 0 or 212;local top=narrow and 88 or 0;local available=width-x
        rect(profile,x,top,available,narrow and 640 or 470)
        name.Size=U(available-36,30);username.Size=U(available-36,24)
        local avatarWidth=narrow and math.min(180,available-36)or math.max(140,math.min(210,available*.34))
        rect(portrait,narrow and(available-avatarWidth)/2 or 18,76,avatarWidth,narrow and 202 or 280)
        local gridX=narrow and 18 or avatarWidth+32;local gridY=narrow and 296 or 76
        local gridWidth=narrow and available-36 or available-gridX-18
        local columns=narrow and 2 or 1
        local cell=(gridWidth-(columns-1)*10)/columns
        for i,field in ipairs(fields)do
            local item=labels[field];rect(item.Card,gridX+((i-1)%columns)*(cell+10),gridY+math.floor((i-1)/columns)*64,cell,58)
            item.Title.Size=U(cell-24,18);item.Value.Size=U(cell-24,26)
        end
        local gridEnd=gridY+math.ceil(#fields/columns)*64
        note.Position=U(18,gridEnd+6);note.Size=U(available-36,34)
        row.Height=top+gridEnd+52;profile.Size=U(available,row.Height-top);roster.Size=U(roster.Size.X.Offset,narrow and 66 or row.Height-28)
        inspector:LayoutRoster()
    end
    w:_connect(Players.PlayerAdded,function()inspector:RefreshRoster()end)
    w:_connect(Players.PlayerRemoving,function(selected)inspector:RefreshRoster(selected)end)
    w:AddCleanup(function()inspector.Version+=1;disconnect();if previewModel then previewModel:Destroy()end end)
    inspector:RefreshRoster()
    if options.AutoSelect~=false then inspector:SetPlayer(Players.LocalPlayer)else inspector:Refresh()end
    w:_layout()
    inspector.Root=row.Root;inspector.Viewport=view;inspector.Fields=labels
    return inspector
end

function Window:_layout()
    if self.Destroyed then return end
    if self.BatchDepth>0 then self.LayoutDirty=true;return end
    self.LayoutDirty=false
    local viewport=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or V(1280,800)
    local fitted=viewport.X>=680 and viewport.Y<520
    local mobile=viewport.X<680
    local width=mobile and math.max(240,viewport.X-48) or math.min(800,viewport.X-80)
    local height=mobile and math.max(200,viewport.Y-32) or math.min(720,viewport.Y-72,math.max(660,width*.667))
    local scale=1
    local safeTop=12
    if fitted then
        local topInset=game:GetService('GuiService'):GetGuiInset()
        safeTop=math.max(UIS.TouchEnabled and 48 or 12,topInset.Y+8)
        width,height=920,640
        scale=math.min((viewport.X-(UIS.TouchEnabled and 40 or 24))/width,(viewport.Y-safeTop-12)/height,1)
    end
    if self.PreferredWidth or self.PreferredHeight then
        local inset=game:GetService('GuiService'):GetGuiInset();safeTop=math.max(UIS.TouchEnabled and 40 or 12,inset.Y+8)
        width=math.max(240,math.min(self.PreferredWidth or width,viewport.X-24))
        height=math.max(200,math.min(self.PreferredHeight or height,viewport.Y-safeTop-12))
        scale=1;mobile=width<680;fitted=false
        if self.Main.Position.X.Scale~=0 then self.Main.Position=U(viewport.X/2,safeTop+(viewport.Y-safeTop-12)/2)end
    end
    self.LayoutScale=scale;self.FittedLandscape=fitted
    if self.MainScale then self.MainScale.Scale=scale end
    if self.TweenGoals[self.MainScale]then self.TweenGoals[self.MainScale].Scale=scale end
    if fitted and self.Main.Position.X.Scale~=0 then self.Main.Position=U(viewport.X/2,safeTop+(viewport.Y-safeTop-12)/2-(UIS.TouchEnabled and 3 or 0))end
    if mobile and UIS.TouchEnabled and self.Main.Position.Y.Scale==.5 and self.Main.Position.Y.Offset==0 then self.Main.Position=UDim2.new(self.Main.Position.X.Scale,self.Main.Position.X.Offset,.5,-4)end
    self.Mobile=mobile;self.Width=width;self.Height=height
    self.Main.Size=U(width,height)
    if self.Toast then
        local toastWidth=math.min(350,viewport.X-24);self.Toast.Size=U(toastWidth,88)
        self.ToastTitle.Size=U(toastWidth-44,26);self.ToastDescription.Size=U(toastWidth-44,34)
    end
    local inset=mobile and 16 or 28
    local navY=mobile and 142 or 96
    if viewport.Y<520 and not mobile and not fitted then
        navY=78
        if not self.PreferredHeight then height=viewport.Y-24;self.Height=height;self.Main.Size=U(width,height)end
    end
    local top=navY+58
    rect(self.Header,0,0,width,mobile and 138 or 78)
    rect(self.Brand, inset,22,mobile and 166 or 184,44)
    self.BrandTitle.TextSize=mobile and 17 or 18
    rect(self.Search,mobile and inset or 224,mobile and 84 or 24,mobile and width-2*inset-56 or math.max(130,width-524),44)
    self.SearchBox.Size=UDim2.new(1,-58,1,0)
    rect(self.ThemeButton,width-(mobile and 112 or 280),24,44,44)
    rect(self.MinimizeButton,width-(mobile and 60 or 226),24,44,44)
    self.Profile.Visible=true
    rect(self.Profile,mobile and width-60 or width-170,mobile and 84 or 24,mobile and 44 or 142,44)
    self.Profile:FindFirstChild("DisplayName").Visible=not mobile
    self.Avatar.Position=U(mobile and 7 or 106,7)
    rect(self.Filter,inset,navY,44,44)
    rect(self.Nav,inset+56,navY,width-2*inset-56,48)
    local tabWidth=mobile and 94 or 112
    for i,page in ipairs(self.Pages) do rect(page.Button,(i-1)*(tabWidth+10),0,tabWidth,44);page.TabText.Size=U(tabWidth,44) end
    self.Nav.CanvasSize=U(math.max(0,#self.Pages*(tabWidth+10)-10),0)
    local maxScroll=math.max(0,self.Nav.CanvasSize.X.Offset-self.Nav.Size.X.Offset)
    self.Nav.CanvasPosition=V(clamp(self.Nav.CanvasPosition.X,0,maxScroll),0)
    rect(self.Content,inset,top,width-2*inset,height-top-inset)
    local contentWidth=width-2*inset
    local contentHeight=height-top-inset
    for _,page in ipairs(self.Pages) do
        if page~=self.ActivePage then continue end
        if page.HomeLayout then page.HomeLayout(contentWidth,contentHeight,mobile)
        else
            local columns=contentWidth>=700 and page.TwoColumns and 2 or 1
            local gutter,rowGap=10,8
            local cellWidth=columns==2 and (contentWidth-gutter)/2 or contentWidth
            local left,right=0,0
            for _,row in ipairs(page.Rows) do
                if row.Hidden then continue end
                local full=row.FullWidth or columns==1
                local slotWidth=full and contentWidth or cellWidth
                local rowWidth=row.Compact and math.min(310,slotWidth)or slotWidth
                local offset=(slotWidth-rowWidth)/2
                if row.Layout then row.Layout(rowWidth) end
                if full then
                    local y=math.max(left,right);rect(row.Root,offset,y,rowWidth,row.Height);left=y+row.Height+rowGap;right=left
                elseif left<=right then rect(row.Root,slotWidth-rowWidth,left,rowWidth,row.Height);left+=row.Height+rowGap
                else rect(row.Root,cellWidth+gutter,right,rowWidth,row.Height);right+=row.Height+rowGap end
            end
            page.Scroll.CanvasSize=U(0,math.max(left,right)+8)
        end
    end
    if not self.ToggleDragged then
        local inset=game:GetService("GuiService"):GetGuiInset();self.Toggle.Position=U(18,math.max(18,inset.Y+10))
    else self.Toggle.Position=U(clamp(self.Toggle.Position.X.Offset,8,viewport.X-56),clamp(self.Toggle.Position.Y.Offset,8,viewport.Y-56)) end
    local toastW=math.min(350,viewport.X-32)
    self.Toast.Size=U(toastW,88)
    self.ToastTitle.Size=U(toastW-44,26);self.ToastDescription.Size=U(toastW-44,34)
    for _,panel in pairs(self.FloatingLists or {})do panel:Layout()end
end
function Page:CreateHome(options)
    options=options or {};local w=self.Window
    local hero=w:_surface(self.Scroll,"HomeArtwork",0,0,320,470,28,"shade");hero.ClipsDescendants=true
    local backdrop=image(hero,"City",w.Images.Rain,0,0,320,470,28)
    local inset=w:_surface(hero,"PhotoCard",24,40,272,390,26,"white")
    local title=label(inset,"Title","Winter Soul",18,13,230,26,20,medium,C(35,37,33))
    local subtitle=label(inset,"Subtitle","BLOX FRUITS",18,42,230,20,10,medium,C(95,97,91))
    local portrait=image(inset,"Portrait",w.Images.Room,0,75,272,315,25)
    local feature=w:_surface(self.Scroll,"Artwork",0,0,320,290,28,"shade");feature.ClipsDescendants=true
    local featureImage=image(feature,"Silver",w.Images.Night,0,0,320,290,28)
    local badge=w:_surface(feature,"SeaBadge",16,240,132,34,17,"shade",.2)
    w:_icon(badge,"anchor",10,8,18,C(240,240,235))
    local sea=label(badge,"Sea",options.Sea or "Blox Fruits",36,0,96,34,13,medium)
    local lower=w:_surface(self.Scroll,"CityArtwork",0,0,320,166,28,"shade");lower.ClipsDescendants=true
    local lowerImage=image(lower,"HomePortrait",w.Images.HomePortrait or w.Images.Rain,0,0,320,166,28)
    local account=w:_surface(self.Scroll,"Account",0,0,220,148,26,"card",.18)
    w:_text(account,"AccountLabel","ACCOUNT",16,14,170,24,10,medium,"muted")
    local avatar=image(account,"Avatar",w.Avatar.Image,16,59,44,44,22);avatar:SetAttribute("WinterSoulIdentityUserId",Players.LocalPlayer.UserId)
    w:_connect(w.Avatar:GetPropertyChangedSignal("Image"),function() avatar.Image=w.Avatar.Image end)
    local username=w:_text(account,"Username",Players.LocalPlayer.DisplayName,72,58,130,26,16,medium)
    local accountCaption=w:_text(account,"ProfileCaption","@"..Players.LocalPlayer.Name,72,85,130,22,12,nil,"muted")
    local player=w:_surface(self.Scroll,"PlayerStats",0,0,220,148,26,"card",.18)
    w:_text(player,"PlayerLabel","PLAYER",16,14,170,24,10,medium,"muted")
    local money=w:_text(player,"Money","—",16,52,190,32,24,medium)
    local fragments=w:_text(player,"Fragments","— fragments",16,88,190,21,12,nil,"muted")
    local level=w:_text(player,"Level","Level —",16,116,190,22,12,medium)
    local bounty=w:_surface(self.Scroll,"BountyStats",0,0,220,150,26,"card",.18)
    w:_text(bounty,"BountyLabel","BOUNTY / HONOR",16,14,170,24,10,medium,"muted")
    local bountyValue=w:_text(bounty,"Bounty","—",16,56,190,38,27,medium)
    local team=w:_text(bounty,"Team","—",16,102,190,22,12,nil,"muted")
    self.HomeLayout=function(width,height,mobile)
        local gap=14;local hh=math.max(420,height);local a,b,c
        if mobile then
            a=width;b=width;c=width
            rect(hero,0,0,a,430);rect(feature,0,444,b,280);rect(lower,0,738,b,170)
            rect(account,0,922,c,144);rect(player,0,1080,c,158);rect(bounty,0,1252,c,146)
            self.Scroll.CanvasSize=U(0,1412)
        elseif width<690 then
            a=math.floor((width-gap)*.5);b=width-a-gap;c=(width-gap*2)/3
            rect(hero,0,0,a,hh);rect(feature,a+gap,0,b,hh*.6);rect(lower,a+gap,hh*.6+gap,b,hh*.4-gap)
            rect(account,0,hh+gap,c,158);rect(player,c+gap,hh+gap,c,158);rect(bounty,(c+gap)*2,hh+gap,c,158)
            self.Scroll.CanvasSize=U(0,hh+186)
        else
            a=math.floor((width-2*gap)*.38);b=a;c=width-2*gap-a-b
            rect(hero,0,0,a,hh);rect(feature,a+gap,0,b,hh*.6);rect(lower,a+gap,hh*.6+gap,b,hh*.4-gap)
            local sh=(hh-2*gap)/3
            rect(account,a+b+2*gap,0,c,sh);rect(player,a+b+2*gap,sh+gap,c,sh);rect(bounty,a+b+2*gap,(sh+gap)*2,c,sh)
            self.Scroll.CanvasSize=U(0,hh)
        end
        local heroH=hero.Size.Y.Offset;local cw=a-48;local ch=heroH-80
        rect(backdrop,0,0,a,heroH);rect(inset,24,40,cw,ch)
        title.Size=U(cw-36,26);subtitle.Size=U(cw-36,20);rect(portrait,0,75,cw,ch-75)
        rect(featureImage,0,0,b,feature.Size.Y.Offset);badge.Position=U(16,feature.Size.Y.Offset-50)
        rect(lowerImage,0,0,b,lower.Size.Y.Offset)
        username.Size=U(c-88,26);accountCaption.Size=U(c-88,22)
        money.Size=U(c-32,32);fragments.Size=U(c-32,21);level.Size=U(c-32,22)
        level.Position=U(16,player.Size.Y.Offset-31);bountyValue.Size=U(c-32,38);team.Size=U(c-32,22)
    end
    local home={Page=self}
    function home:SetStats(stats)
        money.Text=stats.Beli and "$"..WinterSoul.FormatNumber(stats.Beli) or "—"
        fragments.Text=(stats.Fragments and WinterSoul.FormatNumber(stats.Fragments) or "—").." fragments"
        level.Text=stats.Level and "Level "..tostring(stats.Level) or "Level —"
        bountyValue.Text=stats.Bounty and WinterSoul.FormatNumber(stats.Bounty) or "—"
        local p=Players.LocalPlayer;team.Text=p and p.Team and p.Team.Name or "Roblox"
    end
    function home:SetSea(value) sea.Text=tostring(value) end
    function home:SetGreeting(value) username.Text=tostring(value) end
    w.Home=home;home:SetStats(w.Stats)
    if not w.ReducedMotion then
        for i,card in ipairs({hero,feature,lower,account,player,bounty}) do
            local scale=new("UIScale",card,{Scale=.96})
            w:_later(.08+(i-1)*.045,function() w:_tween(scale,{Scale=1},.65) end)
        end
    end
    w:_layout();return home
end
function Window:_drag(button,isWindow)
    self:_connect(button.InputBegan,function(input)
        if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
        if isWindow and self.Mobile then return end
        self.Drag={Input=input,Touch=input.UserInputType==Enum.UserInputType.Touch,Start=input.Position,Origin=isWindow and self.Main.Position or self.Toggle.Position,Window=isWindow}
        self.DragConsumed=false
    end)
end
function WinterSoul:CreateWindow(options)
    options=options or {}
    if registry.__WinterSoulByDarling then registry.__WinterSoulByDarling:Destroy() end
    if WinterSoul.Active then WinterSoul.Active:Destroy() end
    local w=setmetatable({Options=options,Connections={},Bindings={},Controls={},Pages={},PageMap={},Flags={},FlagMap={},Tweens=setmetatable({},{__mode="k"}),TweenGoals=setmetatable({},{__mode="k"}),Delays={},Theme=options.Theme or "Dark",Images=options.Images or {},ReducedMotion=options.ReducedMotion==true,BatchDepth=0,Stats={},StatsConnections={},Cleanups={},ToastVersion=0,AnimationVersion=0},Window)
    assert(palettes[w.Theme],"Unknown Winter Soul theme");w.Palette=palettes[w.Theme]
    local player=Players.LocalPlayer
    w.StartupAnimationEnabled=options.StartupAnimationEnabled~=false
    -- Read this preference before either entrance can start, including at the team menu.
    if type(readfile)=='function'then pcall(function()
        local saved=readSavedConfig(w)
        if type(saved)=='table'and saved.Version==1 and saved.UserId==player.UserId and saved.GameId==game.GameId then
            if options.StartupAnimationEnabled==nil and type(saved.StartupAnimationEnabled)=='boolean'then w.StartupAnimationEnabled=saved.StartupAnimationEnabled end
            if type(saved.WindowWidth)=='number'and saved.WindowWidth==saved.WindowWidth then w.PreferredWidth=math.clamp(saved.WindowWidth,320,1400)end
            if type(saved.WindowHeight)=='number'and saved.WindowHeight==saved.WindowHeight then w.PreferredHeight=math.clamp(saved.WindowHeight,320,1100)end
        end
    end)end
    local parent=options.Parent or (player and player:WaitForChild("PlayerGui"))
    assert(parent,"Pass a PlayerGui parent to Winter Soul")
    w.Gui=new("ScreenGui",parent,{Name="WinterSoul",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=70,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    w.Main=new("CanvasGroup",w.Gui,{Name="WinterSoulWindow",Size=U(1080,720),Position=UDim2.fromScale(.5,.5),AnchorPoint=V(.5,.5),GroupTransparency=0,GroupColor3=C(255,255,255),ClipsDescendants=true});corner(w.Main,34)
    w.MainScale=new("UIScale",w.Main,{Scale=1})
    local glass=w:_surface(w.Main,"FrostedGlass",0,0,1080,720,34,"shell",.16);glass.Size=UDim2.fromScale(1,1)
    w:_border(glass,.55)
    local gradient=new("UIGradient",glass,{Rotation=20,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,C(255,255,245)),ColorSequenceKeypoint.new(1,C(140,144,136))})})
    w:_initSnowfall()
    -- Gradient lives on the background Frame: text and image colors stay intact.
    w.Header=new("Frame",w.Main,{Name="Header",Active=true})
    w.Brand=w:_button(w.Header,"Winter Soul",28,22,184,44,function() w:SelectPage("Home") end,"clear")
    w:_icon(w.Brand,"snowflake",0,8,28)
    w.BrandTitle=w:_text(w.Brand,"BrandName","Winter Soul",40,0,145,26,18,medium)
    w:_text(w.Brand,"Byline","by Darling",40,25,140,17,11,nil,"muted")
    w.Search=w:_surface(w.Header,"Search",224,24,300,44,22,"field",.45);w.Search.ClipsDescendants=true
    w.SearchBox=new("TextBox",w.Search,{Name="Search pages",PlaceholderText="Search tabs",ClearTextOnFocus=false,Position=U(16,0),Size=U(242,44),TextSize=16,TextWrapped=false,TextScaled=false,MultiLine=false,TextXAlignment=Enum.TextXAlignment.Left})
    w:_bind(w.SearchBox,"TextColor3","text");w:_bind(w.SearchBox,"PlaceholderColor3","muted")
    local searchIcon=w:_icon(w.Search,"search",0,12,20);searchIcon.Position=UDim2.new(1,-34,0,12)
    w:_connect(w.SearchBox.FocusLost,function(enter)
        if enter then local query=string.lower(w.SearchBox.Text)
            if query~="" then
                for _,p in ipairs(w.Pages) do if string.find(string.lower(p.Name),query,1,true) then w:SelectPage(p.Name);w.SearchBox.Text="";return end end
                w:Notify("No matching tab","")
            end
        end
    end)
    w.ThemeButton=w:_button(w.Header,"Switch theme",800,24,44,44,function() w:SetTheme(lightThemes[w.Theme] and "Dark" or "Light") end)
    w.ThemeIcon=w:_icon(w.ThemeButton,lightThemes[w.Theme] and "moon" or "sun",12,12,20)
    w.MinimizeButton=w:_circle(w.Header,"Minimize Winter Soul","minus",854,24,44,function() w:SetMinimized(true) end)
    w.Profile=w:_button(w.Header,"Profile",910,24,142,44,function() w:SelectPage(options.ProfilePage or "Player") end)
    w:_text(w.Profile,"DisplayName",string.upper(options.Name or (player and player.DisplayName) or "DARLING"),14,0,88,44,10,medium)
    w.Avatar=image(w.Profile,"RobloxAvatar",w.Images.Avatar,106,7,30,30,15)
    w.Avatar:SetAttribute('WinterSoulIdentityUserId',Players.LocalPlayer.UserId)
    if not w.Images.Avatar and player then
        w:_later(0,function()
            local ok,url=pcall(function() return Players:GetUserThumbnailAsync(player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size150x150) end)
            if ok and not w.Destroyed then w.Avatar.Image=url end
        end)
    end
    w.Filter=w:_circle(w.Main,UIS.TouchEnabled and "Preferences"or"All tabs",UIS.TouchEnabled and "sliders-horizontal"or"menu",28,96,44,function()
        if UIS.TouchEnabled then w:SelectPage(options.PreferencesPage or "Settings")else w:ShowTabsMenu()end
    end)
    w.Nav=new("ScrollingFrame",w.Main,{Name="Categories",Position=U(84,96),Size=U(968,48),CanvasSize=U(0,0),ScrollBarThickness=UIS.TouchEnabled and 0 or 3,ScrollBarImageTransparency=.55,ScrollingDirection=Enum.ScrollingDirection.X,ScrollingEnabled=not UIS.TouchEnabled,Active=true,ClipsDescendants=true})
    w:_bind(w.Nav,'ScrollBarImageColor3','muted')
    if not UIS.TouchEnabled then
        w:_connect(w.Nav.MouseEnter,function()w.NavHovered=true end)
        w:_connect(w.Nav.MouseLeave,function()w.NavHovered=false end)
        w:_connect(w.Nav.InputChanged,function(input)if input.UserInputType==Enum.UserInputType.MouseWheel then w:_navWheel(input)end end)
    end
    w.Content=new("Frame",w.Main,{Name="Pages",Position=U(28,154),Size=U(1024,538)})
    w.Toggle=new("ImageButton",w.Gui,{Name="Open Winter Soul",Image="",Size=U(48,48),Position=U(18,18),BackgroundTransparency=.16,AutoButtonColor=false,Visible=false,ZIndex=20});corner(w.Toggle,24);w:_bind(w.Toggle,"BackgroundColor3","shell");w:_border(w.Toggle,.4)
    w:_icon(w.Toggle,"snowflake",11,11,26)
    w:_connect(w.Toggle.Activated,function() if not w.DragConsumed then w:SetMinimized(false) end end)
    w:_drag(w.Toggle,false)
    -- Header background supports window dragging without intercepting its controls.
    w:_drag(w.Header,true)
    w.Toast=new("CanvasGroup",w.Gui,{Name="Toast",AnchorPoint=V(.5,1),Position=UDim2.new(.5,0,1,-20),Size=U(350,88),Visible=false,GroupColor3=C(255,255,255),ZIndex=30});corner(w.Toast,24)
    local toastBG=w:_surface(w.Toast,"ToastGlass",0,0,350,88,24,"shade",.08);toastBG.Size=UDim2.fromScale(1,1);w:_border(toastBG,.6)
    w.ToastTitle=w:_text(w.Toast,"ToastTitle","",22,13,306,26,16,medium)
    w.ToastDescription=w:_text(w.Toast,"ToastDescription","",22,42,306,34,13,nil,"muted");w.ToastDescription.TextWrapped=true
    w.Intro=new("CanvasGroup",w.Gui,{Name="SnowflakeEntrance",AnchorPoint=V(.5,.5),Position=UDim2.fromScale(.5,.5),Size=U(196,112),Visible=false,GroupTransparency=1,ZIndex=40});corner(w.Intro,30)
    local introGlass=w:_surface(w.Intro,"IntroGlass",0,0,196,112,30,"shade",.12);w:_border(introGlass,.55)
    w.IntroScale=new("UIScale",w.Intro,{Scale=1})
    w.IntroIcon=w:_icon(w.Intro,"snowflake",81,14,34)
    local introTitle=w:_text(w.Intro,"IntroTitle","Winter Soul",14,57,168,24,18,medium);introTitle.TextXAlignment=Enum.TextXAlignment.Center
    local introByline=w:_text(w.Intro,"IntroByline","by Darling",14,84,168,16,11,nil,"muted");introByline.TextXAlignment=Enum.TextXAlignment.Center
    w:_connect(UIS.InputChanged,function(input)
        if w.WidgetDrag then local d=w.WidgetDrag
            if (d.Touch and input==d.Input)or(not d.Touch and input.UserInputType==Enum.UserInputType.MouseMovement)then d.Move(input.Position)end
        elseif input.UserInputType==Enum.UserInputType.MouseWheel and(w.NavHovered or w:_overNav(UIS:GetMouseLocation()))and not(w.TabsList and w.TabsList.Root.Visible)then
            w:_navWheel(input)
        elseif w.NavDrag then local d=w.NavDrag
            if (d.Touch and input==d.Input) or (not d.Touch and input.UserInputType==Enum.UserInputType.MouseMovement) then
                local delta=input.Position.X-d.Start
                if math.abs(delta)>6 then w.NavConsumed=true end
                if w.NavConsumed then w:_scrollNav(d.Origin-delta/(w.LayoutScale or 1),false) end
            end
        elseif w.SliderDrag then local d=w.SliderDrag
            if (d.Touch and input==d.Input) or (not d.Touch and input.UserInputType==Enum.UserInputType.MouseMovement) then d.Move(input.Position) end
        elseif w.Drag then local d=w.Drag
            if (d.Touch and input==d.Input) or (not d.Touch and input.UserInputType==Enum.UserInputType.MouseMovement) then
                local delta=input.Position-d.Start
                if delta.Magnitude>6 then w.DragConsumed=true end
                if w.DragConsumed then
                    local target=d.Window and w.Main or w.Toggle
                    local viewport=Workspace.CurrentCamera.ViewportSize
                    local x=d.Origin.X.Scale*viewport.X+d.Origin.X.Offset+delta.X
                    local y=d.Origin.Y.Scale*viewport.Y+d.Origin.Y.Offset+delta.Y
                    if d.Window then
                        x=clamp(x,w.Width*(w.LayoutScale or 1)*.5,viewport.X-w.Width*(w.LayoutScale or 1)*.5);y=clamp(y,w.Height*(w.LayoutScale or 1)*.5,viewport.Y-w.Height*(w.LayoutScale or 1)*.5)
                    else x=clamp(x,8,viewport.X-66);y=clamp(y,8,viewport.Y-66);w.ToggleDragged=true end
                    target.Position=U(x,y)
                end
            end
        end
    end)
    w:_connect(UIS.InputEnded,function(input)
        if w.WidgetDrag and((w.WidgetDrag.Touch and input==w.WidgetDrag.Input)or(not w.WidgetDrag.Touch and input.UserInputType==Enum.UserInputType.MouseButton1))then w.WidgetDrag=nil end
        if w.NavDrag and ((w.NavDrag.Touch and input==w.NavDrag.Input) or (not w.NavDrag.Touch and input.UserInputType==Enum.UserInputType.MouseButton1)) then w.NavDrag=nil end
        if w.SliderDrag and ((w.SliderDrag.Touch and input==w.SliderDrag.Input) or (not w.SliderDrag.Touch and input.UserInputType==Enum.UserInputType.MouseButton1)) then w:_endSliderDrag() end
        if w.Drag and ((w.Drag.Touch and input==w.Drag.Input) or (not w.Drag.Touch and input.UserInputType==Enum.UserInputType.MouseButton1)) then
            w.Drag=nil;w:_later(.05,function() w.DragConsumed=false end)
        end
    end)
    w:_connect(UIS.WindowFocusReleased,function() w:_endSliderDrag();w.WidgetDrag=nil;w.NavDrag=nil;w.Drag=nil;w.DragConsumed=false end)
    w:_connect(UIS.InputBegan,function(input,processed)
        if input.UserInputType==Enum.UserInputType.Keyboard then w.NavConsumed=false end
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            w.NavConsumed=false
            local onScrollbar=not UIS.TouchEnabled and input.Position.Y>w.Nav.AbsolutePosition.Y+44*(w.LayoutScale or 1)
            if not w.NavDrag and not onScrollbar and w:_overNav(input.Position) then
                w.NavDrag={Input=input,Touch=input.UserInputType==Enum.UserInputType.Touch,Start=input.Position.X,Origin=w.Nav.CanvasPosition.X}
                w:_scrollNav(w.Nav.CanvasPosition.X,false)
            end
        end
        if not processed and not UIS:GetFocusedTextBox() and input.KeyCode==(options.ToggleKey or Enum.KeyCode.RightControl) then w:SetMinimized(not w.Minimized) end
    end)
    local cameraConnection
    local function bindCamera()
        if cameraConnection then cameraConnection:Disconnect() end
        if Workspace.CurrentCamera then cameraConnection=w:_connect(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"),function()
            w.Main.Position=UDim2.fromScale(.5,.5);w:_endSliderDrag();w.NavDrag=nil;w:_layout()
        end) end
        w:_layout()
    end
    w:_connect(Workspace:GetPropertyChangedSignal("CurrentCamera"),bindCamera);bindCamera()
    w:_bindStats(player)
    w:_connect(w.Gui.Destroying,function() if not w.Destroyed then w:Destroy() end end)
    if options.SuppressInitialIntro then w:_finishEntrance()else w:ReplayEntrance()end
    if options.BackgroundBlur~=0 then
        w.Blur=new("BlurEffect",game:GetService("Lighting"),{Name="WinterSoulBlur",Size=not w.EntrancePending and w.ReducedMotion and (options.BackgroundBlur or 8) or 0})
        if not w.EntrancePending then w:_tween(w.Blur,{Size=options.BackgroundBlur or 8},.7)end
    end
    WinterSoul.Active=w;registry.__WinterSoulByDarling=w;return w
end
return WinterSoul
