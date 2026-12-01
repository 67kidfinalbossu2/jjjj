-- Monody's actual control catalog rendered by Winter Soul.
return function(Soul,images,catalog,runtimeFactory,options)
    options=options or {}
    local w=Soul:CreateWindow({Name='Darling',Images=images,Theme='Dark',PreferencesPage='Config',ProfilePage='Home',Preview=options.Preview==true})
    w.Options.MigrateConfig=function(saved)
        local previous=saved.Flags['OpStuff/Dragon target']
        if type(previous)=='string'then
            saved.Flags['OpStuff/Dragon selected player']=previous
            saved.Flags['OpStuff/Dragon target']=previous~='None'and previous~=''
            saved.Pages=saved.Pages or {};saved.Pages['OpStuff/Dragon selected player']='Op Stuff'
        end
    end
    local runtime=runtimeFactory and runtimeFactory(w) or nil
    local featureValues={};local controlsByName={}
    function w:ResolveControl(name)
        if controlsByName[name] and controlsByName[name][1] then return controlsByName[name][1] end
        for _,tab in ipairs(catalog) do for _,item in ipairs(tab.Controls) do if item.Name==name or item.DisplayName==name then
            self:EnsurePage(tab.Name);return controlsByName[name] and controlsByName[name][1]
        end end end
    end
    local function invoke(tab,item,value,control)
        if options.Preview then
            featureValues[item.Name]=value
            if tab.Id=='Teleport' and item.Name=='Select Sea' and tab.Islands then
                local target=w.FlagMap['Teleport/Target Island'];local choices=tab.Islands[value]
                if target and choices then target:SetOptions(choices,choices[1],true) end
            end
            return
        end
        if not runtime then error('Feature runtime is unavailable') end
        local ok,err=pcall(function() runtime:Dispatch(tab,item,value) end)
        if not ok then
            if control and control.Set then local previous=featureValues[item.Name];if previous==nil then previous=item.Default end;control:Set(previous,true) end
            w:Notify('Feature unavailable',tostring(err):sub(1,170));return false
        end
        featureValues[item.Name]=value
        for _,other in ipairs(controlsByName[item.Name] or {}) do if other~=control and other.Set then other:Set(value,true) end end
        return true
    end
    local function add(page,tab,item)
        local flag=tab.Id..'/'..item.Name
        local current=featureValues[item.Name];if runtime and runtime.Values[item.Name]~=nil then current=runtime.Values[item.Name] end;if current==nil then current=item.Default end
        local control
        local base={Name=item.DisplayName or item.Name,Flag=flag,Description='',FeatureOwner=item.Feature,FeatureKey=item.Key}
        base.Callback=function(value) invoke(tab,item,value,control) end
        if item.Kind=='Toggle' then base.CurrentValue=current==true;control=page:CreateToggle(base)
        elseif item.Kind=='Slider' then
            base.Min=item.Min or 0;base.Max=item.Max or 100
            if base.Max<=base.Min then base.Max=base.Min+1 end
            base.Increment=math.max(.001,item.Increment or 1);base.StepOrigin=0;base.CurrentValue=tonumber(current) or base.Min
            control=page:CreateSlider(base)
        elseif item.Kind=='Dropdown' then
            base.Options=item.Options
            if item.LivePlayers then
                base.Options={'None'};for _,player in ipairs(game:GetService('Players'):GetPlayers())do if player~=game:GetService('Players').LocalPlayer then base.Options[#base.Options+1]=player.Name end end
                table.sort(base.Options,function(a,b)if a=='None'then return true elseif b=='None'then return false end;return a:lower()<b:lower()end)
            end
            base.CurrentOption=table.find(base.Options,current) and current or base.Options[math.clamp(item.DefaultIndex or 1,1,#base.Options)]
            control=page:CreateDropdown(base)
        elseif item.Kind=='Input' then base.CurrentValue=tostring(current or '');base.PlaceholderText=item.Placeholder or '';control=page:CreateInput(base)
        elseif item.Kind=='Button' then
            local lower=item.Name:lower();base.Icon=lower:find('pause') and 'pause' or lower:find('play') and 'play' or lower:find('stop') and 'x' or lower:find('clear') and 'x' or (lower:find('reset') or lower:find('refresh')) and 'rotate-ccw' or lower:find('clone') and 'user' or 'check'
            control=page:CreateButton(base) end
        if control then
            control.SourceItem=item
            if item.Hidden then control:SetVisible(false)end
            if item.LivePlayers then
                local function refresh(excluded)
                    local values={'None'}
                    for _,player in ipairs(game:GetService('Players'):GetPlayers())do if player~=game:GetService('Players').LocalPlayer and player~=excluded then values[#values+1]=player.Name end end
                    table.sort(values,function(a,b)if a=='None'then return true elseif b=='None'then return false end;return a:lower()<b:lower()end)
                    local current=control:Get();control:SetOptions(values,table.find(values,current)and current or 'None',false)
                end
                w:_connect(game:GetService('Players').PlayerAdded,function()refresh()end)
                w:_connect(game:GetService('Players').PlayerRemoving,refresh)
            end
            control.Kind=control.Kind or item.Kind
            controlsByName[item.Name]=controlsByName[item.Name] or {};table.insert(controlsByName[item.Name],control)
            if control.Get and featureValues[item.Name]==nil then featureValues[item.Name]=control:Get() end
            if item.DisplayName and item.DisplayName~=item.Name then controlsByName[item.DisplayName]=controlsByName[item.Name]end
            if runtime then runtime:Register(tab,item,control) end
        end
    end
    w:Batch(function()
        for _,tab in ipairs(catalog) do
            w:CreateTab({Name=tab.Name,Content=function(page)
                if tab.Id=='Home' then page:CreateHome({Name='Darling',Sea='Blox Fruits'});return end
                if tab.Id=='Themes' then
                    page:CreateSection({Name='Appearance'})
                    page:CreateDropdown({Name='Theme',Options={'Dark','Light'},CurrentOption=w.Theme,Flag='Theme',Callback=function(v) w:SetTheme(v) end})
                    page:CreateSlider({Name='Background blur',Min=0,Max=16,CurrentValue=8,Flag='Blur',Callback=function(n) w.Options.BackgroundBlur=n;if w.Blur then w:_tween(w.Blur,{Size=n}) end end})
                    page:CreateToggle({Name='Animations',CurrentValue=not w.ReducedMotion,Flag='Motion',Callback=function(v) w:SetReducedMotion(not v) end})
                    page:CreateButton({Name='Replay entrance',Icon='sparkles',Callback=function() w:ReplayEntrance() end})
                    return
                end
                if tab.Id=='Config'then
                    page:CreateSection({Name='Configuration'})
                    page:CreateButton({Name='Save configuration',Icon='check',Callback=function()local ok,message=w:SaveConfig();w:Notify(ok and 'Saved'or'Configuration',message)end})
                    page:CreateButton({Name='Load configuration',Icon='rotate-ccw',Callback=function()local ok,message=w:LoadConfig();w:Notify(ok and 'Loaded'or'Configuration',message)end})
                end
                if tab.Id=='ScriptHub' then
                    page:CreateSection({Name='Script Hub'})
                    local entries={{'Dragon tools','Op Stuff'},{'Gravity TP','Op Stuff'},{'Pain sequence','Op Stuff'},{'Auto Bounty','Auto Bounty'},{'Tiki Kaitun','Tiki Kaitun'},{'Dungeon','Dungeon'},{'Skins','Skins'}}
                    local buttons={}
                    page:CreateInput({Name='Find a script',PlaceholderText='Search library',Flag='ScriptHub/Search',Callback=function(text)
                        text=tostring(text):lower();for i,entry in ipairs(entries)do buttons[i]:SetVisible(text==''or entry[1]:lower():find(text,1,true)~=nil)end
                    end})
                    for i,entry in ipairs(entries)do buttons[i]=page:CreateButton({Name=entry[1],Icon='play',Callback=function()w:SelectPage(entry[2])end})end
                    return
                end
                if tab.Id=='Players' then
                    page:CreateSection({Name='Players'})
                    local selected,spectate,blacklist;local filter=''
                    local function refresh()
                        local names={'None'}
                        for _,p in ipairs(game:GetService('Players'):GetPlayers()) do
                            if p~=game:GetService('Players').LocalPlayer and (filter=='' or p.Name:lower():find(filter,1,true) or p.DisplayName:lower():find(filter,1,true)) then names[#names+1]=p.Name end
                        end
                        table.sort(names,function(a,b) if a=='None' then return true elseif b=='None' then return false end;return a:lower()<b:lower() end)
                        if selected then selected:SetOptions(names,selected:Get(),true) end
                    end
                    page:CreateInput({Name='Search player',PlaceholderText='Username',Flag='Players/Search',Callback=function(v) filter=tostring(v):lower();refresh() end})
                    selected=page:CreateDropdown({Name='Player',Options={'None'},Flag='Players/Player',Callback=function()
                        if spectate and spectate:Get() then spectate:Set(false) end
                        if blacklist then blacklist:Set(runtime and runtime:IsBlacklisted(selected:Get()) or false,true) end
                    end})
                    spectate=page:CreateToggle({Name='Spectate',CurrentValue=false,Flag='Players/Spectate',Callback=function(v)
                        if not options.Preview and runtime then local ok,err=pcall(function() runtime:Spectate(selected:Get(),v) end);if not ok then spectate:Set(false,true);w:Notify('Spectate',tostring(err)) end end
                    end})
                    blacklist=page:CreateToggle({Name='Blacklist player',CurrentValue=false,Flag='Players/Blacklist',Callback=function(v)
                        if not options.Preview and runtime then local ok,err=pcall(function() runtime:Blacklist(selected:Get(),v) end);if not ok then blacklist:Set(false,true);w:Notify('Blacklist',tostring(err)) end end
                    end})
                    page:CreateButton({Name='Refresh players',Icon='rotate-ccw',Callback=refresh})
                    w:_connect(game:GetService('Players').PlayerAdded,refresh)
                    w:_connect(game:GetService('Players').PlayerRemoving,function(p) if selected:Get()==p.Name then spectate:Set(false);selected:Set('None',true) end;w:_later(0,refresh) end)
                    refresh();return
                end
                if tab.Id=='Keybinds' then
                    page:CreateSection({Name='Keybinds'})
                    local targets={};local seen={}
                    for _,entry in ipairs(catalog) do
                        if entry.Id~='Home' and entry.Id~='ScriptHub' and entry.Id~='Themes' and entry.Id~='Keybinds' and entry.Id~='Players' then
                            for _,item in ipairs(entry.Controls) do if (item.Kind=='Toggle' or item.Kind=='Button') and not seen[item.Name] and item.Name~='Launch Universal YouTube Player' and item.Name~='Show Top Music Bar' and not item.Name:find('Discord') and not item.Name:find('TikTok') then seen[item.Name]=true;targets[#targets+1]=item.DisplayName or item.Name end end
                        end
                    end
                    table.sort(targets)
                    local target=page:CreateDropdown({Name='Control',Options=targets,Flag='Keybinds/Target'})
                    local key=page:CreateDropdown({Name='Key',Options={'Q','E','R','T','Y','F','G','H','J','K','L','Z','X','C','V','B','N','M'},Flag='Keybinds/Key'})
                    local mode=page:CreateDropdown({Name='Mode',Options={'Toggle','Hold','Press'},Flag='Keybinds/Mode'})
                    local list=page:CreateParagraph({Name='Active keybinds',Content='None'})
                    local previewBinds={}
                    page:CreateButton({Name='Add keybind',Icon='check',Callback=function()
                        if options.Preview then previewBinds[#previewBinds+1]=target:Get()..' · '..key:Get()..' · '..mode:Get();list:Set(table.concat(previewBinds,'\n'));return end
                        local ok,err=pcall(function() runtime:AddKeybind(target:Get(),key:Get(),mode:Get());list:Set(runtime:KeybindSummary()) end)
                        if not ok then w:Notify('Keybinds',tostring(err)) end
                    end})
                    page:CreateButton({Name='Clear keybinds',Icon='x',Callback=function()
                        if options.Preview then table.clear(previewBinds) else runtime:ClearKeybinds() end;list:Set('None')
                    end})
                    page:CreateSection({Name='Floating controls'})
                    page:CreateToggle({Name='Lock floating controls',CurrentValue=false,Flag='Widgets/Locked',Callback=function(value)w.WidgetsLocked=value end})
                    page:CreateButton({Name='Add floating control',Icon='plus',Callback=function()
                        local control=w:ResolveControl(target:Get());assert(control,'Choose an available control')
                        local widgetType=control.Kind=='Button' and 'Action'or'Toggle'
                        w:CreateWidget({Id='Control/'..target:Get(),Label=target:Get(),Type=widgetType,Control=control,Visible=true})
                    end})
                    page:CreateButton({Name='Remove floating controls',Icon='x',Callback=function()w:ClearWidgets()end})
                    return
                end
                local section
                for _,item in ipairs(tab.Controls) do
                    if item.Name=='Launch Universal YouTube Player' or item.Name=='Show Top Music Bar' or item.Name=='Interface Language' or item.Name:find('Discord') or item.Name:find('TikTok') then continue end
                    if section~=item.Section then section=item.Section;page:CreateSection({Name=section}) end
                    add(page,tab,item)
                end
            end})
        end
    end)
    w.MonodyRuntime=runtime
    if runtime then w:AddCleanup(function() runtime:Destroy() end) end
    return w
end
