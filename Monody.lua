-- Monody's actual control catalog rendered by Winter Soul.
return function(Soul,images,catalog,runtimeFactory,options)
    options=options or {}
    local w=Soul:CreateWindow({Name=game:GetService('Players').LocalPlayer.DisplayName,Images=images,Theme='Dark',PreferencesPage='Config',ProfilePage='Home',Preview=options.Preview==true,ProfileKey=options.ProfileKey,ConfigSeed=options.ConfigSeed,ModeId=options.ModeId,BountyModes=options.BountyModes,SuppressInitialIntro=options.SuppressInitialIntro,IntroFactory=options.IntroFactory,IntroPack=options.IntroPack})
    w.ModeId=options.ModeId;w.Title=options.Title or'Winter Soul'
    if options.ModeName then w.Brand:FindFirstChild('Byline').Text=options.ModeName..' · by Darling'end
    w.Options.MigrateConfig=function(saved)
        -- Earlier resets saved all switches Off, including appearance preferences.
        -- Repair that legacy profile once; later explicit appearance choices persist.
        if saved.EffectsVersion~=1 then
            saved.ReducedMotion=false;saved.SnowEnabled=true
            saved.Flags.Motion=true;saved.Flags.Snowflakes=true
            saved.Pages=saved.Pages or {};saved.Pages.Motion='Themes';saved.Pages.Snowflakes='Themes'
        end
        local espStyle=saved.Flags['Esp/ESP Style'];if espStyle=='2D Boxes'then saved.Flags['Esp/ESP Style']='Corner boxes'elseif espStyle=='Overhead Billboard'then saved.Flags['Esp/ESP Style']='Overhead labels'end
        local previous=saved.Flags['OpStuff/Dragon target']
        if type(previous)=='string'then
            saved.Flags['OpStuff/Dragon selected player']=previous
            saved.Flags['OpStuff/Dragon target']=previous~='None'and previous~=''
            saved.Pages=saved.Pages or {};saved.Pages['OpStuff/Dragon selected player']='Op Stuff'
        end
        local pageNames={Players='Player List',Dungeon='Dungeons',['Auto Bounty']='Auto Bounty kit'}
        if w.PageMap['Level Farm']then pageNames.Farm='Level Farm'end
        for flag,name in pairs(saved.Pages or {})do saved.Pages[flag]=pageNames[name]or name end
        for _,tab in ipairs(catalog)do for _,entry in ipairs(tab.Controls)do
            if entry.LegacyFlag and saved.Flags[entry.LegacyFlag]~=nil then
                local flag=tab.Id..'/'..entry.Name
                if saved.Flags[flag]==nil then saved.Flags[flag]=saved.Flags[entry.LegacyFlag]end;saved.Flags[entry.LegacyFlag]=nil
                saved.Pages=saved.Pages or {};saved.Pages[flag]=tab.Name
            end
        end end
        if saved.Flags['Config/FFlags 1 (FPS Booster)']~=nil and saved.Flags['FFlags/Graphics profile']==nil then
            saved.Flags['FFlags/Graphics profile']=saved.Flags['Config/FFlags 1 (FPS Booster)']
            saved.Pages=saved.Pages or {};saved.Pages['FFlags/Graphics profile']='FFlags'
        end
    end
    local runtime=runtimeFactory and runtimeFactory(w) or nil
    local featureValues={};local controlsByName={}
    function w:SyncFeatureState(name,value)featureValues[name]=value;if runtime then runtime.Values[name]=value end end
    function w:ResolveControl(name)
        if controlsByName[name] and controlsByName[name][1] then return controlsByName[name][1] end
        for _,tab in ipairs(catalog) do for _,item in ipairs(tab.Controls) do if item.Name==name or item.DisplayName==name then
            self:EnsurePage(tab.Name);return controlsByName[name] and controlsByName[name][1]
        end end end
    end
    local function invoke(tab,item,value,control)
        if options.Preview then
            if item.Feature=='widget_style'then w:SetWidgetStyle(item.Key,value)end
            featureValues[item.Name]=value
            if tab.Id=='Teleport' and item.Name=='Select Sea' and tab.Islands then
                local target=w.FlagMap['Teleport/Target Island'];local choices=tab.Islands[value]
                if target and choices then target:SetOptions(choices,choices[1],true) end
            end
            return
        end
        if not runtime then error('Feature runtime is unavailable') end
        local ok,err=pcall(function() runtime:Dispatch(tab,item,value) end)
        if w.Destroyed then return false end
        if not ok then
            if item.Feature=='tiki'or item.Feature=='dungeon'or item.Feature=='bounty'or item.Feature=='gravity_bounty'or item.Feature=='farm'or item.Feature=='hop_search'then w:LogAutomation(item.Feature,'ERROR',err)end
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
        if item.Feature=='fruit_original'and item.Key=='remember'and runtime and runtime.FruitPreferences then current=runtime:FruitPreferences().Data.Remember end
        local control
        local base={Name=item.DisplayName or item.Name,Flag=flag,Description='',FeatureOwner=item.Feature,FeatureKey=item.Key}
        base.Callback=function(value)return invoke(tab,item,value,control)end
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
    function w:ResetConfiguration()
        self.ConfigLoading=true
        for _,control in ipairs(table.clone(self.Controls))do
            if control.Kind=='Toggle'and not control.Options.AppearancePreference then
                -- Reconcile disabled controls too: their runtime effect may still be active.
                local needsStop=control:Get()or not runtime or runtime:ShouldStopControl(control)
                control:Set(false,true)
                if needsStop and control.Options.Callback then pcall(control.Options.Callback,false)end
            end
        end
        if runtime then runtime:ResetEffects()end
        self:ClearWidgets();self.ConfigLoading=false
        local ok,message=self:SaveConfig();self:Notify('Configuration',ok and 'All features stopped and settings reset.'or message)
        return ok,message
    end
    w:Batch(function()
        for _,tab in ipairs(catalog) do
            w:CreateTab({Name=tab.Name,Content=function(page)
                if tab.Id=='Home' then
                    if options.EmptyMode then page:CreateSection({Name=options.ModeName,Description=''});page:CreateParagraph({Name='Winter Soul',Content='No features configured.'})
                    else page:CreateHome({Sea='Blox Fruits'})end;return end
                if tab.Id=='Themes' then
                    page:CreateSection({Name='Appearance'})
                    page:CreateDropdown({Name='Theme',Options=Soul:GetThemes(),CurrentOption=w.Theme,Flag='Theme',Callback=function(v) w:SetTheme(v) end})
                    page:CreateSlider({Name='Background blur',Min=0,Max=16,CurrentValue=8,Flag='Blur',Callback=function(n) w.Options.BackgroundBlur=n;if w.Blur then w:_tween(w.Blur,{Size=n}) end end})
                    page:CreateToggle({Name='Snowflakes',AppearancePreference=true,CurrentValue=w.SnowEnabled~=false,Flag='Snowflakes',Callback=function(v)w:SetSnowflakes(v)end})
                    page:CreateToggle({Name='Animations',AppearancePreference=true,CurrentValue=not w.ReducedMotion,Flag='Motion',Callback=function(v) w:SetReducedMotion(not v) end})
                    page:CreateButton({Name='Replay entrance',Icon='sparkles',Callback=function() w:ReplayEntrance() end})
                    return
                end
                if tab.Id=='Config'then
                    page:CreateButton({Name='Hop to another server',Icon='globe',Callback=function()if runtime then runtime:Dispatch({Id='HopServer'},{Name='Find another server',Feature='general_hop',Key='start'})end end})
                    page:CreateButton({Name='Cancel server change',Icon='x',Callback=function()if runtime then runtime:Dispatch({Id='HopServer'},{Name='Cancel server hop',Feature='general_hop',Key='cancel'})end end})
                    if options.OnChangeMode then page:CreateButton({Name='Change Winter Soul mode',Icon='layout-grid',Callback=options.OnChangeMode})end
                    if options.OnCombine then
                        local choices={'None'};for _,mode in ipairs(options.AvailableModes or{})do if mode.Id~=options.ModeId then choices[#choices+1]=mode.Name end end
                        local selected=options.SecondaryMode;for _,mode in ipairs(options.AvailableModes or{})do if mode.Id==selected then selected=mode.Name;break end end
                        local second=page:CreateDropdown({Name='Second mode',Options=choices,CurrentOption=selected or'None'})
                        page:CreateButton({Name='Apply second mode',Icon='layers',Callback=function()
                            local choice=second:Get();local id='None';for _,mode in ipairs(options.AvailableModes or{})do if mode.Name==choice then id=mode.Id;break end end
                            options.OnCombine(id)
                        end})
                        page:CreateParagraph({Name='Combined modes',Content='Two modes share this window. Starting a movement automation pauses the previous one.'})
                    end
                    page:CreateToggle({Name='Startup animation',AppearancePreference=true,CurrentValue=w.StartupAnimationEnabled~=false,Flag='StartupAnimation',Callback=function(v)w:SetStartupAnimation(v)end})
                    page:CreateSlider({Name='UI width',Min=320,Max=1400,Increment=10,CurrentValue=w.PreferredWidth or w.Width or 800,Flag='WindowWidth',Callback=function(v)w:SetDimensions(v,w.PreferredHeight)end})
                    page:CreateSlider({Name='UI height',Min=320,Max=1100,Increment=10,CurrentValue=w.PreferredHeight or w.Height or 720,Flag='WindowHeight',Callback=function(v)w:SetDimensions(w.PreferredWidth,v)end})
                    page:CreateButton({Name='Reset UI size',Icon='rotate-ccw',Callback=function()w:SetDimensions(nil,nil)end})
                    page:CreateButton({Name='Close Winter Soul',Icon='x',Callback=function()w:Destroy()end})
                    page:CreateButton({Name='Reset configuration',Icon='rotate-ccw',Callback=function()w:ResetConfiguration()end})
                    page:CreateSection({Name='Configuration'})
                    page:CreateParagraph({Name='Build',Content=w.Release or Soul.Version})
                    page:CreateButton({Name='Save configuration',Icon='check',Callback=function()local ok,message=w:SaveConfig();w:Notify(ok and 'Saved'or'Configuration',message)end})
                    page:CreateButton({Name='Load configuration',Icon='rotate-ccw',Callback=function()local ok,message=w:LoadConfig();w:Notify(ok and 'Loaded'or'Configuration',message)end})
                end
                if tab.Id=='ScriptHub' then
                    page:CreateSection({Name='Script Hub'})
                    local entries=options.ScriptCatalog or (runtime and runtime:GetScriptCatalog())or {}
                    local buttons={}
                    page:CreateInput({Name='Find a script',PlaceholderText='Search scripts',Flag='ScriptHub/Search',Callback=function(text)
                        text=tostring(text):lower();for i,entry in ipairs(entries)do buttons[i]:SetVisible(text==''or entry.Name:lower():find(text,1,true)~=nil)end
                    end})
                    for i,entry in ipairs(entries)do buttons[i]=page:CreateButton({Name=entry.Name,Icon='play',Callback=function()
                        if options.Preview then w:Notify('Script Hub','External scripts run in Roblox.');return end
                        local ok,err=pcall(function()runtime:RunScript(entry)end)
                        if not ok then w:Notify('Script Hub',tostring(err):sub(1,170))end
                    end})end
                    return
                end
                if tab.Id=='Players' then
                    page:CreateSection({Name='Player List'})
                    local spectate,blacklist,inspector,selection
                    page:CreateInput({Name='Search player',PlaceholderText='Username or display name',Flag='Players/Search',Callback=function(text)if inspector then inspector:SetSearch(text)end end})
                    selection=page:CreateInput({Name='Selected player',Flag='Players/Player',CurrentValue='None',Callback=function(name)
                        local selected
                        for _,player in ipairs(game:GetService('Players'):GetPlayers())do if player.Name==name then selected=player;break end end
                        if inspector then inspector:SetPlayer(selected)end
                    end});selection:SetVisible(false)
                    inspector=page:CreatePlayerInspector({OnSelection=function(selected)
                        selection:Set(selected and selected.Name or 'None',true)
                        if spectate then spectate:Set(false)end
                        if blacklist then blacklist:Set(runtime and selected and runtime:IsBlacklisted(selected.Name)or false,true)end
                    end})
                    w.PlayerInspector=inspector
                    spectate=page:CreateToggle({Name='Spectate',CurrentValue=false,Flag='Players/Spectate',Callback=function(value)
                        if not options.Preview and runtime then
                            local selected=inspector.Player
                            local ok,err=pcall(function()runtime:Spectate(selected and selected.Name or '',value)end)
                            if not ok then spectate:Set(false,true);w:Notify('Spectate',tostring(err))end
                        end
                    end})
                    blacklist=page:CreateToggle({Name='Blacklist player',CurrentValue=false,Flag='Players/Blacklist',Callback=function(value)
                        if not options.Preview and runtime then
                            local selected=inspector.Player
                            local ok,err=pcall(function()runtime:Blacklist(selected and selected.Name or '',value)end)
                            if not ok then blacklist:Set(false,true);w:Notify('Blacklist',tostring(err))end
                        end
                    end})
                    page:CreateButton({Name='Refresh players',Icon='rotate-ccw',Callback=function()inspector:RefreshRoster();inspector:Refresh();inspector:RefreshBody()end})
                    return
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
                if tab.Id=='AutoBountyGravity'then
                    local stats=page:CreateParagraph({Name='Gravity session',Content='Stopped · no target'})
                    local lastText
                    local function refresh()
                        if w.Destroyed then return end
                        if page.Body.Visible then
                            local record=runtime and runtime.Modules['modules/supplied/gravity_bounty.lua']
                            if record then
                                local s=record.Value.GetStatus()
                                local target=s.Target and s.Target.Name or'None'
                                local message=string.format('%s · %s\nTarget: %s · Earned: %s · Lost: %s\nTransfers: %d · Attack requests: %d',s.Phase,s.Status..(s.Hop and(' · '..s.Hop)or''),target,tostring(s.Earned),tostring(s.Lost),s.Transfers,s.Requests)
                                if message~=lastText then lastText=message;stats:Set(message)end
                            end
                        end
                        w:_later(.5,refresh)
                    end
                    w:_later(.5,refresh)
                end
                if tab.Id=='PvP'then
                    local boatStatus=page:CreateParagraph({Name='Boat run',Content='Ready · Choose a boat, then Start boat run.'})
                    if runtime and runtime.Globals then runtime.Globals.WinterSoulBoatStatus=function(text)boatStatus:Set(text)end end
                end
                if tab.Id:match('^Farm')and tab.Id~='Farm'and tab.Id~='FarmActivity'then
                    local info=page:CreateParagraph({Name='Status',Content='Ready'})
                    if runtime then runtime.Globals.WinterSoulFarmPanels=runtime.Globals.WinterSoulFarmPanels or{};runtime.Globals.WinterSoulFarmPanels[tab.Id]=function(text)info:Set(text)end end
                end
                local logChannels={TikiKaitun='tiki',Dungeon='dungeon',AutoBounty='bounty',AutoBountyGravity='gravity_bounty',Farm='farm',FarmActivity='farm',HopServer='hop_search'}
                if logChannels[tab.Id]then page:CreateAutomationLog({Channel=logChannels[tab.Id]})end
                if tab.Id=='HopServer'then
                    local reports=page:CreateDropdown({Name='Matching server',Options={'None'},Callback=function(value)if runtime then runtime:Dispatch(tab,{Name='Matching server',Feature='hop_search',Key='selected'},value)end end})
                    local summary=page:CreateParagraph({Name='Reports',Content='Refresh event reports to search.'})
                    if runtime then runtime.Globals.WinterSoulEventResults=function(values,selected,text)reports:SetOptions(values,selected,false);summary:Set(text)end end
                end
                if tab.Id=='Music'then page:CreateMusicVisualizer(runtime and runtime:Music().Sound or nil)end
                local section
                for _,item in ipairs(tab.Controls) do
                    if item.Name=='Launch Universal YouTube Player' or item.Name=='Show Top Music Bar' or item.Name=='Interface Language' or item.Name:find('Discord') or item.Name:find('TikTok') then continue end
                    if section~=item.Section then section=item.Section;page:CreateSection({Name=section}) end
                    if item.Name~='Reset Config'then add(page,tab,item)end
                end
            end})
        end
    end)
    w.PageMap.Players=w.PageMap['Player List'];w.PageMap.Dungeon=w.PageMap.Dungeons
    w.MonodyRuntime=runtime
    if runtime then w:AddCleanup(function() runtime:Destroy() end) end
    return w
end
