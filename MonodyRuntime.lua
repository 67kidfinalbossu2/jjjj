-- Reviewable bridge from Winter Soul controls to isolated Monody feature modules.
-- The monolithic source, WebSocket listener and old startup UI are never run.
return function(window,config)
    config=config or {}
    local base=config.BaseEnvironment or getfenv();local folder=config.Folder or 'WinterSoul'
    local read=config.Read or readfile
    local compile=config.Compile or function(source,name,env)
        local fn,err=loadstring(source,name);assert(fn,err);setfenv(fn,env);return fn
    end
    local Scope=config.Scope or loadstring(read(folder..'/Scope.lua'),'WinterSoulScope')()
    local Capture=config.Capture or loadstring(read(folder..'/Capture.lua'),'WinterSoulCapture')()
    local moduleInfo=config.ModuleInfo or loadstring(read(folder..'/ModuleInfo.lua'),'WinterSoulModuleInfo')()
    local runtime={Window=window,Modules={},Pending={},Pages={},Contexts=config.Contexts or {},Scopes={},Values={},Globals={},Destroyed=false,Bindings={}}
    local globals=runtime.Globals
    globals.WinterSoulV3Gate={NextAt=0}
    runtime.ExternalFields={}
    function runtime:RememberField(object,key,readValue)
        self.ExternalFields[object]=self.ExternalFields[object]or {}
        if not self.ExternalFields[object][key]then self.ExternalFields[object][key]={Before=rawget(object,key),ReadValue=readValue}end
    end
    function runtime:CaptureExternalFields()
        for object,fields in pairs(self.ExternalFields)do for key,record in pairs(fields)do record.Last=rawget(object,key)end end
    end
    globals.DarlingLanguage="English"
    local getters={getFastAttack='pvp/fast_attack',getFruitFastAttack='combat/fast_attack_fruits',getMacro='macro/macro_engine',getDragonGun='pvp/dragon_gun_m1',getSanguineBoost='pvp/sanguine_boost',getExtraWidgets='pvp/extra_widgets',getAutoCombat='pvp/auto_combat',getCamlock='pvp/camlock',getMoveMod='mobility/movement_engine',getMika='ai/mika',getKitOneShot='combat/kit_one_shot',getSaishiOneShot='combat/saishi_one_shot',getTracker='pvp/tracker',getBuddhaRainbow='visuals/buddha_rainbow'}
    local function notify(title,text) window:Notify(tostring(title or 'Winter Soul'),text and tostring(text) or '') end
    local function pathFor(path)
        path=tostring(path):gsub('\\','/'):gsub('^WinterSoul/',''):gsub('^modules/','')
        if path:sub(-4)~='.lua' then path..='.lua' end
        assert(not path:find('..',1,true) and path:match('^[%w_/-]+%.lua$'),'Invalid module path')
        if path=='visuals/esp.lua' then path='esp/esp_pvp.lua' end
        assert(path~='special/delta_ui.lua' and path~='combat/auto_bounty.lua' and path~='core/embedded_assets.lua','This legacy loader is excluded from Winter Soul')
        return 'modules/'..path
    end
    local skyNames={'Realistic','Cloudy','FPS Boost','Mountains','Midnight','Galaxy','Purple Night','Blue Space','Flaming Sunset','Winter','Beach','Red Night','Nebula'}
    local function proxy(path)
        path=pathFor(path)
        return setmetatable({}, {
            __index=function(_,key)
                if runtime.Modules[path] then return runtime.Modules[path].Value[key] end
                if path=='modules/visuals/sky_changer.lua' and key=='PresetNames' then return skyNames end
                if (moduleInfo[path] or {})[key] then
                    return function(...) return runtime:Load(path)[key](...) end
                end
                return runtime:Load(path)[key]
            end,
            __newindex=function(_,key,value)
                if runtime.Modules[path] then runtime.Modules[path].Value[key]=value
                else runtime.Pending[path]=runtime.Pending[path] or {};runtime.Pending[path][key]=value end
            end,
        })
    end
    function runtime:Environment(scope)
        local env=setmetatable({Scope=scope,_G=globals,shared=globals,task=scope.Task,Instance={new=function(class,parent) return scope:New(class,parent) end}}, {__index=base})
        if base.Drawing and type(base.Drawing.new)=='function' then
            env.Drawing=setmetatable({new=function(kind)
                local object=base.Drawing.new(kind);scope.Drawings[object]=true;return object
            end},{__index=base.Drawing})
        end
        env.getgenv=function() return globals end
        env.TweenService=scope.TweenService
        env.RequireModule=function(path) return env.Building and proxy(path) or self:Load(path) end
        env.Notify=notify;env.ScreenGui=window.Gui;env.Main=window.Main
        env.WinterSoulWindow=window
        env.WinterSoulAsset=config.Asset
        env.require=function(module)
            local result=base.require(module)
            if type(result)=='table' and module and module.Name=='DragonMoverClass'then
                self:RememberField(result,'getTrailingBonePositions');self:RememberField(result,'getBonePositions')
            elseif type(result)=='table' and module and module.Name=='Mouse'then
                local mt=getmetatable(result)
                if type(mt)=='table'then
                    self:RememberField(result,'Hit',true);self:RememberField(result,'Target',true)
                    self:RememberField(mt,'__index');self:RememberField(mt,'__newindex')
                end
            end
            return result
        end
        env.Players=game:GetService('Players');env.lp=env.Players.LocalPlayer;env.LocalPlayer=env.lp
        env.Workspace=game:GetService('Workspace');env.RunService=game:GetService('RunService');env.UserInputService=game:GetService('UserInputService');env.TweenService=scope.TweenService;env.HttpService=game:GetService('HttpService')
        env.CurrentAccent=window.Palette.accent;env.CurrentLanguage='English';env.TRANSLATIONS_DICT={}
        env.GetCreatorAsset=function() return window.Avatar.Image end
        env.GetLogoAsset=function() return window.Avatar.Image end
        env.THEMES={White=Color3.new(1,1,1),Purple=Color3.fromRGB(186,115,255),Blue=Color3.fromRGB(56,175,255),Pink=Color3.fromRGB(255,118,188),Green=Color3.fromRGB(34,219,155),Yellow=Color3.fromRGB(255,198,45),Orange=Color3.fromRGB(255,138,55),Red=Color3.fromRGB(255,59,85),Cyan=Color3.fromRGB(18,225,245)}
        env.M={get=function(path) return self:Load(path) end}
        for getter,path in pairs(getters) do local fullPath='modules/'..path..'.lua';env.M[getter]=function() return self:Load(fullPath) end end
        env.getSoruMod=function() return self:Load('modules/soru/soru_controller.lua') end
        env.getEspMod=function() return self:Load('modules/esp/esp_pvp.lua') end
        env.getHUDMod=function() return self:Load('modules/ui/controls_hud.lua') end
        env.getSkinsMod=function() return self:Load('modules/visuals/skins_system.lua') end
        env.getMikaModule=function() return self:Load('modules/ai/mika.lua') end
        env.getClientTweaks=function() return self:Load('modules/misc/client_tweaks.lua') end
        env.IsAutomationRunning=function(owner)
            local path=({tiki='modules/supplied/tiki.lua',dungeon='modules/supplied/dungeon.lua',farm='modules/farm/farm_controller.lua'})[owner]
            local record=path and self.Modules[path];if not record then return false end
            local m=record.Value
            if owner=='tiki'then return m.Config.Enabled==true elseif owner=='dungeon'then return m.GetLogStatus().Running==true else return m.Enabled==true end
        end
        env.WinterSoulBootstrapURL=config.LoaderURL or'https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua'
        env.SaveConfigProfile=function() return self:Save() end
        env.PersistBountyProfile=function(mode,enabled)
            if window.Destroyed or window.TeleportPending then return false end
            local name=mode=='Gravity'and'Gravity bounty'or'Auto bounty'
            local control=window:ResolveControl(name)
            local flag=control and control.Options.Flag or(mode=='Gravity'and'AutoBountyGravity/Gravity bounty'or'AutoBounty/Auto bounty')
            return window:SaveConfig({[flag]=enabled==true})
        end
        env.TriggerAutoSave=env.SaveConfigProfile
        env.ApplyTheme=function(name) window:SetTheme(name=='Light' and 'Light' or 'Dark') end
        env.ResetTheme=function() window:SetTheme('Dark') end
        env.RejoinServer=function()return self:Rejoin()end
        env.JoinEventServer=function(place,id)return self:Rejoin({PlaceId=place,JobId=id})end
        env.JoinServerCandidates=function(candidates)return self:Rejoin({Candidates=candidates})end
        env.CancelServerChange=function()if self.RejoinController then return self.RejoinController.Cancel()end;return false end
        env.GetAutomationTarget=function(owner)
            local path=owner=='dungeon'and'modules/supplied/dungeon.lua'or owner=='farm'and'modules/farm/farm_controller.lua'
            local record=path and self.Modules[path];if not record then return end
            return record.Value.GetCombatTarget and record.Value.GetCombatTarget()or(record.Value.State and record.Value.State.Target)
        end
        env.FormatNumber=function(n) return tostring(n or '—') end
        env.espControls={};env.espConfig={};env.UI_TOGGLES={};env.UI_SLIDERS={};env.UI_CHOICES={};env.UI_INPUTS={}
        env.SetFFlags1=function(v) return env.getClientTweaks().SetFFlags1(v) end
        env.ApplyFastFFlags=function() return env.getClientTweaks().ApplyFastFFlags() end
        env.SetNoAnimations=function(v) return env.getClientTweaks().SetNoAnimations(v) end
        if type(base.hookmetamethod)=='function' then
            env.hookmetamethod=function(object,method,replacement)
                local previous=base.hookmetamethod(object,method,replacement)
                scope.Hooks[#scope.Hooks+1]=function()
                    if type(base.getrawmetatable)=='function' and base.getrawmetatable(object)[method]==replacement then base.hookmetamethod(object,method,previous) end
                end
                return previous
            end
        end
        return env
    end
    globals.DarlingHub={Require=function(_,path) return runtime:Load(path) end}
    globals.RequireModule=function(path) return runtime:Load(path) end
    globals.DarlingX={Require=function(_,path) return runtime:Load(path) end,Settings={Aim={},FOV={},Tracers={}},CurrentLanguage="en",Gui=window.Gui,Main=window.Main}
    function runtime:Load(path)
        assert(not self.Destroyed,'Winter Soul has been destroyed')
        path=pathFor(path)
        if path=='modules/utility/music_engine.lua' then return self:Music() end
        if self.Modules[path] then return self.Modules[path].Value end
        local scope=Scope.new();local env=self:Environment(scope)
        if path=='modules/supplied/fruit_storage.lua'or path=='modules/supplied/fruit_gacha.lua'then scope.HideFirstScreen=true end
        local channel=({['modules/supplied/tiki.lua']='tiki',['modules/supplied/dungeon.lua']='dungeon',['modules/supplied/bounty.lua']='bounty',['modules/supplied/gravity_bounty.lua']='gravity_bounty'})[path]
        if channel then
            env.AutomationLog=function(level,message)window:LogAutomation(channel,level,message)end
            scope.OnError=function(message)window:LogAutomation(channel,'ERROR',message)end
            window:LogAutomation(channel,'INFO','Loading controller.')
        end
        if path=='modules/utility/streaming_mode.lua'then
            local actual=base.getgenv and base.getgenv()or base._G
            if actual and actual.WinterSoulStreamingCleanup then pcall(actual.WinterSoulStreamingCleanup);actual.WinterSoulStreamingCleanup=nil end
            local intent='WinterSoul-Streaming-Resume-'..game:GetService('Players').LocalPlayer.UserId..'.txt'
            env.StreamingIntent=function(enabled)
                if type(base.writefile)=='function'then pcall(base.writefile,intent,enabled and'1'or'0')end
            end
            env.StreamingStop=function()
                env.StreamingIntent(false)
                local cleanup=actual and actual.WinterSoulStreamingCleanup
                if cleanup then actual.WinterSoulStreamingCleanup=nil;pcall(cleanup)end
            end
            env.StreamingQueue=function(settings)
                local queue=base.queue_on_teleport or(base.syn and base.syn.queue_on_teleport)
                if type(queue)~='function'or type(base.readfile)~='function'or type(base.writefile)~='function'then return false end
                local build=compile(read(folder..'/StreamingBootstrap.lua'),'WinterSoulStreamingBootstrap',base)()
                queue(build(read(folder..'/Scope.lua'),read(folder..'/modules/utility/streaming_mode.lua'),settings,intent));return true
            end
        end
        if path=='modules/supplied/tiki.lua'then
            local real=base.getgenv and base.getgenv()or {}
            globals.TikiKaitunResume=real.TikiKaitunResume;real.TikiKaitunResume=nil
            globals.TikiKaitunSource="local e=(getgenv and getgenv())or _G;e.WinterSoulResumeTiki=true;loadstring(game:HttpGet("..string.format('%q',config.LoaderURL or'https://raw.githubusercontent.com/67kidfinalbossu2/jjjj/main/Loader.lua').."))()"
            local intent='WinterSoul-Tiki-Resume-'..game:GetService('Players').LocalPlayer.UserId..'.txt'
            env.TikiResumeIntent=function(value)if type(base.writefile)=='function'then pcall(base.writefile,intent,value and'1'or'0')end end
            local queue=base.queue_on_teleport or base.queueonteleport or(base.syn and base.syn.queue_on_teleport)
            if type(queue)=='function'then env.queue_on_teleport=function(source)
                if type(base.readfile)~='function'or type(base.writefile)~='function'then return false end
                return queue(string.format("local ok,wanted=pcall(readfile,%q);if not ok or wanted~='1'then return end;\n",intent)..source)
            end end
        end
        local ok,result=pcall(function()
            local source=read(folder..'/'..path)
            assert(not self.Destroyed,'Winter Soul was closed while downloading '..path)
            return compile(source,path,env)()
        end)
        if not ok then if channel then window:LogAutomation(channel,'ERROR',result)end;scope:Destroy();error(result,0) end
        if self.Destroyed then scope:Destroy();error('Winter Soul has been destroyed',0)end
        assert(result~=nil,'Module returned no API: '..path)
        if (path=='modules/supplied/dragon.lua'or path=='modules/supplied/dragon_pose.lua')and type(result)=='table'then
            for key,fn in pairs(result)do if type(fn)=='function'then result[key]=function(...)
                local output=table.pack(fn(...));self:CaptureExternalFields();return table.unpack(output,1,output.n)
            end end end
        end
        self.Modules[path]={Value=result,Scope=scope}
        if path=='modules/supplied/fruit_storage.lua'or path=='modules/supplied/fruit_gacha.lua'then self:FruitPreferences().Attach(path:find('storage',1,true)and'storage'or'gacha',result)end
        if path:match('^modules/special/')then
            scope.OnError=function(message)
                for _,name in ipairs({'Stop','stop','Cancel','cancel'})do if type(result[name])=='function'then pcall(result[name]);break end end
                scope:ReleaseGuis();notify('Cinematic stopped',tostring(message):sub(1,150))
            end
        end
        if path=='modules/supplied/tiki.lua'and env.TikiResumeIntent then
            local setEnabled=result.SetEnabled
            result.SetEnabled=function(value,...)
                env.TikiResumeIntent(value==true)
                local output=table.pack(pcall(setEnabled,value,...))
                env.TikiResumeIntent(output[1]and result.Config.Enabled==true)
                if not output[1]then error(output[2],0)end
                return table.unpack(output,2,output.n)
            end
            scope.Hooks[#scope.Hooks+1]=function()env.TikiResumeIntent(false)end
        end
        if path=='modules/supplied/bounty.lua' and result.OnNotify then result.OnNotify(function(text)notify('Auto Bounty',text)end)end
        if(channel=='bounty'or channel=='gravity_bounty')and result.OnLog and result.GetLogs then
            local lastEntry,lastCount
            local function flush()
                local entries=result.GetLogs();local entry=entries[#entries]
                if not entry then lastEntry=nil;lastCount=0;return end
                if entry~=lastEntry or entry.Count~=lastCount then
                    window:LogAutomation(channel,entry.Kind,entry.Message);lastEntry=entry;lastCount=entry.Count
                end
            end
            result.OnLog(flush);flush()
        end
        for key,value in pairs(self.Pending[path] or {}) do result[key]=value end;self.Pending[path]=nil
        return result
    end
    local function selectedPlayer(name)
        local players=game:GetService('Players')
        for _,p in ipairs(players:GetPlayers()) do if p.Name==name and p~=players.LocalPlayer then return p end end
    end
    function runtime:IsBlacklisted(name)
        local p=selectedPlayer(name);local list=globals.DarlingBlacklistedPlayers
        return p and list and (list[p.UserId] or list[p.Name])==true or false
    end
    function runtime:Blacklist(name,value)
        local p=assert(selectedPlayer(name),'Select a player first')
        globals.DarlingBlacklistedPlayers=globals.DarlingBlacklistedPlayers or {}
        globals.DarlingBlacklistedPlayers[p.UserId]=value==true;globals.DarlingBlacklistedPlayers[p.Name]=value==true
    end
    function runtime:Spectate(name,enabled)
        local camera=game:GetService('Workspace').CurrentCamera
        if not enabled then
            local player=game:GetService('Players').LocalPlayer
            local humanoid=player.Character and player.Character:FindFirstChildOfClass('Humanoid')
            if camera and humanoid and (not self.SpectatedSubject or camera.CameraSubject==self.SpectatedSubject) then camera.CameraSubject=humanoid end
            self.SpectatedSubject=nil;return
        end
        local p=assert(selectedPlayer(name),'Select a player first')
        local humanoid=p.Character and p.Character:FindFirstChildOfClass('Humanoid')
        assert(humanoid and camera,'Player character is unavailable')
        camera.CameraSubject=humanoid;self.SpectatedSubject=humanoid
    end
    function runtime:RegisterKeybindControl(name)
        local control=assert(window:ResolveControl(name),'This control is unavailable')
        local module=self:Load('modules/ui/keybinds_system.lua')
        module.RegisterBindable(name,control.Kind=='Button' and 'Button' or 'Toggle',{
            get=function() return control.Get and control:Get() end,
            set=function(v) if control.Set then control:Set(v) end end,
            toggle=function() if control.Set then control:Set(not control:Get()) end end,
            trigger=function() if control.Click then control.Click() end end,
        })
        return module
    end
    function runtime:AddKeybind(name,key,mode)
        assert(Enum.KeyCode[key] and key~='RightControl','Choose a valid key')
        local module=self:RegisterKeybindControl(name)
        module.Init();module.AddKeybind(name,key,mode)
    end
    function runtime:RestoreKeybinds()
        local exists=base.isfile or base.is_file
        if type(exists)~='function'then return end
        local ok,found=pcall(exists,'WinterSoul_Keybinds.json');if not ok or not found then return end
        local module=self:Load('modules/ui/keybinds_system.lua');module.Init()
        for _,entry in ipairs(module.List)do pcall(function()self:RegisterKeybindControl(entry.target)end)end
    end
    function runtime:ClearKeybinds() self:Load('modules/ui/keybinds_system.lua').ClearAll() end
    function runtime:KeybindSummary()
        local rows={}
        for _,entry in ipairs(self:Load('modules/ui/keybinds_system.lua').List) do rows[#rows+1]=entry.target..' · '..entry.key..' · '..entry.mode end
        return #rows>0 and table.concat(rows,'\n') or 'None'
    end
    function runtime:RunDeveloper(name)
        if not self.DeveloperTools then self.DeveloperTools=compile(read(folder..'/DeveloperTools.lua'),'WinterSoulDeveloperTools',base)()end
        local entry;for _,tool in ipairs(self.DeveloperTools)do if tool.Name==name then entry=tool;break end end
        assert(entry,'Unknown developer tool')
        self.StartingDevelopers=self.StartingDevelopers or{};assert(not self.StartingDevelopers[name],'This tool is already starting')
        self.StartingDevelopers[name]=true
        local ok,result=pcall(function()
            local source=entry.Path and read(folder..'/'..entry.Path)or game:HttpGet(entry.Url)
            assert(type(source)=='string'and #source>0,'The developer tool returned an empty response')
            return compile(source,name,base)()
        end)
        self.StartingDevelopers[name]=nil
        if not ok then error(result,0)end
        return result
    end
    function runtime:FruitPreferences()
        if not self.FruitPrefs then
            local scope=Scope.new();self.Scopes[#self.Scopes+1]=scope
            local factory=config.FruitFactory or compile(read(folder..'/FruitPreferences.lua'),'WinterSoulFruitPreferences',self:Environment(scope))()
            self.FruitPrefs=factory(scope,window,{Players=game:GetService('Players'),HttpService=game:GetService('HttpService')},base,function(kind)return self:Load('modules/supplied/fruit_'..kind..'.lua')end)
        end
        return self.FruitPrefs
    end
    function runtime:RestoreFruitPreferences()return self:FruitPreferences().Restore()end
    function runtime:GetScriptCatalog()
        if not self.ScriptCatalog then self.ScriptCatalog=compile(read(folder..'/ScriptCatalog.lua'),'WinterSoulScripts',base)()end
        return self.ScriptCatalog
    end
    function runtime:RunScript(entry)
        assert(table.find(self:GetScriptCatalog(),entry),'Unknown script entry')
        self.RunningScripts=self.RunningScripts or {};assert(not self.RunningScripts[entry],'This script is already starting.')
        self.RunningScripts[entry]=true
        local ok,err=pcall(function()return compile(entry.Code,entry.Name,base)()end)
        self.RunningScripts[entry]=nil;if not ok then error(err,0)end
    end
    function runtime:Music()
        if globals.MonodyMusic then return globals.MonodyMusic end
        local scope=Scope.new();self.Scopes[#self.Scopes+1]=scope
        local sound=scope:New('Sound',game:GetService('SoundService'));sound.Name='MonodyBGM';sound.Volume=1;sound.Looped=true
        local music={Sound=sound}
        function music.Play(raw)
            local id=tostring(raw):match('^rbxassetid://(%d+)$') or tostring(raw):match('^(%d+)$')
            assert(id,'Enter a numeric Roblox audio asset ID')
            sound.SoundId='rbxassetid://'..id;sound:Play()
        end
        function music.Pause() sound:Pause() end
        function music.Resume() sound:Resume() end
        function music.Stop() sound:Stop() end
        function music.SetVolume(n) sound.Volume=math.clamp(tonumber(n) or 1,0,1) end
        function music.SetPitch(n) sound.PlaybackSpeed=math.clamp(tonumber(n) or 1,.5,2) end
        function music.SetLooped(value) sound.Looped=value==true end
        globals.MonodyMusic=music;return music
    end
    function runtime:Page(id)
        if self.Pages[id] then return self.Pages[id] end
        if id=='Music' then self:Music() end
        local scope=Scope.new();local env=self:Environment(scope)
        local context=self.Contexts[id] or {};local captured={};local deferred={}
        local page={Scope=scope,Environment=env,Handlers=captured,Deferred=deferred};self.Pages[id]=page
        local dummy=Capture.new('ScreenGui');dummy.Name='WinterSoulCapture'
        local captureScope=setmetatable({}, {__index=scope})
        local uiClasses={Frame=true,TextLabel=true,TextButton=true,TextBox=true,ImageLabel=true,ImageButton=true,ScrollingFrame=true,ScreenGui=true,CanvasGroup=true,UICorner=true,UIStroke=true,UIScale=true,UIPadding=true,UIListLayout=true,UIGridLayout=true}
        function captureScope:New(class,parent)
            if env.Building and uiClasses[class] then return Capture.new(class,parent) end
            return scope:New(class,parent)
        end
        function captureScope:Connect(event,fn)
            if type(event)=='table' and event._CaptureSignal then return event:Connect(fn) end
            return scope:Connect(event,fn)
        end
        env.Scope=captureScope
        env.ScreenGui=dummy;env.parentGui=dummy;env.ParentGui=dummy;env.Pages={};env.UI_BINDABLES={};env.DockButtons={}
        env.ApplyLanguage=function(language) assert(language=='English','Language migration currently supports English') end
        env.SetFPSPingVisible=function() notify('Telemetry','The event-based account stats are on Home.') end
        env.ResetConfigProfile=function()return window:ResetConfiguration()end
        env.RuntimeBuilding=true
        env.RegisterTab=function(tabId)
            local frame=Capture.new('ScrollingFrame',dummy);frame.Name=tabId;env.Pages[tabId]=frame;return frame
        end
        env.CreateCard=function(parent,title) local frame=Capture.new('Frame',parent);frame.Name=tostring(title or 'Section');return frame end
        env.UpdateCardGeometry=function() end;env.UpdatePageCanvas=function() end
        env.RegisterTranslatable=function(label,text) label.Text=tostring(text or '') end
        env.RegisterThemeStroke=function(o) o.Color=window.Palette.accent end
        env.RegisterThemeText=function(o) o.TextColor3=window.Palette.text end
        env.RegisterThemeFill=function(o) o.BackgroundColor3=window.Palette.accent end
        env.RegisterThemeImage=function(o) o.ImageColor3=window.Palette.text end
        env.ConnectButton=function(button,fn) return captureScope:Connect(button.Activated,fn) end
        local function facade(name,default,choices)
            local f={}
            local function control() return (self.Bindings[id] or {})[name] end
            function f.get() local c=control();return c and c.Get and c:Get() or default end
            function f.set(value,run)
                if choices and type(value)=='number' then value=choices[value] end
                local c=control();if c and c.Set then c:Set(value,not run) else default=value end
            end
            f.GetText=f.get;f.SetText=f.set;f.SetState=f.set;f.SetValue=f.set
            function f.SetValues(values,index)
                choices=values;default=values[index or 1]
                local c=control();if c and c.SetOptions then c:SetOptions(values,default,true) end
            end
            return setmetatable(f,{__index=function(_,key) if key=='Text' or key=='Value' then return f.get() end end,__newindex=function(_,key,value) if key=='Text' or key=='Value' then f.set(value,false) else rawset(f,key,value) end end})
        end
        local function capture(name,callback,default,choices,kind)
            if callback then captured[name]=callback end
            local f=facade(name,default,choices)
            local group=kind=='Toggle' and env.UI_TOGGLES or kind=='Slider' and env.UI_SLIDERS or kind=='Choice' and env.UI_CHOICES or env.UI_INPUTS
            group[name]=f;return f
        end
        env.AddToggle=function(_,name,_,default,callback) return capture(name,callback,default,nil,'Toggle') end
        env.AddSlider=function(_,name,_,_,default,_,callback) return capture(name,callback,default,nil,'Slider') end
        env.AddChoice=function(_,name,choices,index,callback)
            local f=capture(name,callback,choices[index or 1],choices,'Choice')
            local c=(self.Bindings[id] or {})[name];if c and c.SetOptions then local value=c:Get();c:SetOptions(choices,table.find(choices,value) and value or choices[index or 1],true) end
            return f
        end
        env.AddInput=function(_,name,_,default,callback) local f=capture(name,callback,default,nil,'Input');return f,f end
        env.AddButton=function(_,name,callback) captured[name]=callback;return facade(name) end
        local ordinaryTasks=env.task
        env.task=setmetatable({spawn=function(fn,...) if env.Building then deferred[#deferred+1]={fn,table.pack(...)};return nil end;return ordinaryTasks.spawn(fn,...) end,defer=function(fn,...) if env.Building then deferred[#deferred+1]={fn,table.pack(...)};return nil end;return ordinaryTasks.defer(fn,...) end},{__index=ordinaryTasks})
        env.Building=true
        local ok,err=pcall(function() local factory=compile(read(folder..'/factories/'..id..'.lua'),id,env)();factory() end)
        env.Building=false;env.ScreenGui=window.Gui
        if id=='FFlags' then
        captured['Apply FFlags JSON']=function()
            local binding=(self.Bindings.FFlags or {})['FFlags JSON'];assert(binding,'FFlags input is unavailable')
            local result=self:Load('modules/misc/client_tweaks.lua').ApplyFlagJSON(binding:Get())
            notify('FFlags',string.format('%d accepted, %d rejected; %d verified.',result.Accepted,result.Rejected,result.Verified))
        end
        captured['Apply graphics preset']=function()
            local graphics=self:Load('modules/misc/client_tweaks.lua');graphics.ApplyFastFFlags()
            self.Values['FFlags 1 (FPS Booster)']=true
            for _,group in pairs(self.Bindings) do local c=group['FFlags 1 (FPS Booster)'];if c then c:Set(true,true) end end
            local result=graphics.LastFlagResult
            notify('Graphics',result.Supported and string.format('Profile enabled. Flag requests: %d accepted, %d rejected; %d read back.',result.Accepted,result.Rejected,result.Verified) or 'Graphics profile enabled. This runtime does not support flag changes.')
        end end
        if not ok then self.Pages[id]=nil;scope:Destroy();error('Cannot initialize '..id..': '..tostring(err),0) end
        return page
    end
    function runtime:Register(tab,item,control)
        local id=item.SourceTab or tab.Id
        self.Bindings[id]=self.Bindings[id] or {};self.Bindings[id][item.Name]=control
    end
    function runtime:PrepareStartup(session)
        if self.Startup then return self.Startup end
        local scope=Scope.new();self.Scopes[#self.Scopes+1]=scope
        local factory=config.StartupFactory or compile(read(folder..'/Startup.lua'),'WinterSoulStartup',self:Environment(scope))()
        self.Startup=factory(scope,window,{Players=game:GetService('Players'),ReplicatedStorage=game:GetService('ReplicatedStorage'),HttpService=game:GetService('HttpService')},session,base)
        if self.Startup.Mode=='Kit'then globals.WinterSoulKitInitialTeam=self.Startup.Team end
        window.Options.ConfigReadyToRestore=function()return self.Startup.Done end
        return self.Startup
    end
    function runtime:RestoreGravityResume(savedConfig,stats)
        if not self.Features then
            local scope=Scope.new();self.Scopes[#self.Scopes+1]=scope
            self.Features=compile(read(folder..'/FeatureRuntime.lua'),'WinterSoulFeatures',self:Environment(scope))()(self,window,config)
        end
        return self.Features:RestoreGravityResume(savedConfig,stats)
    end
    function runtime:Rejoin(destination)
        if not self.RejoinController then
            local scope=Scope.new();self.Scopes[#self.Scopes+1]=scope
            local factory=compile(read(folder..'/Rejoin.lua'),'WinterSoulRejoin',base)()
            local rejoinEnv=setmetatable({WinterSoulBootstrapURL=config.LoaderURL},{__index=base})
            local hooks={Status=function(text,level)window:LogAutomation('hop_search',level or'INFO',text)end}
            hooks.Pause=function()
                window:SaveConfig()
                window.TeleportPending=true;window.ConfigLoading=true
                if window.ConfigSaveDelay then
                    local old=window.ConfigSaveDelay
                    if old.thread then pcall(base.task.cancel,old.thread)end
                    window.Delays[old]=nil;window.ConfigSaveDelay=nil
                end
                if window.Cinematic then window.Cinematic.Stop();window.Cinematic=nil end
                for path,record in pairs(self.Modules)do
                    if path:match('^modules/special/')then
                        for _,name in ipairs({'Stop','stop','Cancel','cancel'})do if type(record.Value[name])=='function'then pcall(record.Value[name]);break end end
                        record.Scope:ReleaseGuis()
                    end
                end
                local snapshot={};self.RejoinApplying=true
                for _,control in ipairs(window.Controls)do
                    if control.Kind=='Toggle'and control.Get and control:Get()and not control.Options.AppearancePreference then
                        snapshot[#snapshot+1]=control;control:Set(false)
                    end
                end
                if self.Features then self.Features:Reset()end
                self.RejoinApplying=nil
                return snapshot
            end
            hooks.Ready=function()
                local gravity=self.Modules['modules/supplied/gravity_bounty.lua']
                if gravity and gravity.Value.Engine.Transfer then return false end
                local manual=self.Modules['modules/supplied/gravity.lua']
                return not manual or not manual.Value.GetStatus().Busy
            end
            hooks.Restore=function(snapshot,message,excluded)
                if window.Destroyed or self.Destroyed then return end
                window.TeleportPending=nil;self.RejoinApplying=true
                for _,control in ipairs(snapshot or{})do if control~=excluded then control:Set(true)end end
                self.RejoinApplying=nil;window.ConfigLoading=false;window:_queueConfigSave()
                window:Notify('Rejoin',message..' · previous controls restored')
            end
            self.RejoinController=factory(scope,{Players=game:GetService('Players'),TeleportService=game:GetService('TeleportService'),HttpService=game:GetService('HttpService')},hooks,rejoinEnv)
        end
        local ok,message=self.RejoinController.Start(destination)
        window:Notify('Rejoin',message or self.RejoinController.Status)
        return ok,message
    end
    function runtime:Dispatch(tab,item,value)
        assert(not self.Destroyed,'Winter Soul has been destroyed')
        if item.Name=='Rejoin Current Server'then return self:Rejoin()end
        if item.Feature=='controls_hud'and item.Key=='restore_game'then
            local player=game:GetService('Players').LocalPlayer
            local pg=player:FindFirstChildOfClass('PlayerGui');local main=pg and pg:FindFirstChild('Main')
            if main then if main:IsA('ScreenGui')then main.Enabled=true elseif main:IsA('GuiObject')then main.Visible=true end end
            pcall(function()game:GetService('StarterGui'):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,true)end)
            window:Notify('Game HUD','Native HUD restored.');return
        end
        if window.TeleportPending and not self.RejoinApplying and self.RejoinController then
            if item.Kind=='Toggle'and value==false then self.RejoinController.Cancel(window:ResolveControl(item.Name))
            elseif(item.Feature=='hop_search'or item.Feature=='general_hop')and item.Key=='cancel'then self.RejoinController.Cancel()end
        end
        assert(not window.TeleportPending or self.RejoinApplying,'A server change is pending; cancel it before starting another feature')
        if item.Name=='Fly'and value==true and globals.WinterSoulClaimMovement then globals.WinterSoulClaimMovement()end
        if item.Feature then
            if not self.Features then local scope=Scope.new();self.Scopes[#self.Scopes+1]=scope;self.Features=compile(read(folder..'/FeatureRuntime.lua'),'WinterSoulFeatures',self:Environment(scope))()(self,window,config)end
            assert(not self.Destroyed,'Winter Soul has been destroyed')
            local result=self.Features:Invoke(tab,item,value);self.Values[item.Name]=value;return result
        end
        if item.SourceTab then local original=table.clone(item);original.SourceTab=nil;return self:Dispatch({Id=item.SourceTab},original,value)end
        local page=self:Page(tab.Id);local env=page.Environment
        local bound=(self.Bindings[tab.Id] or {})[item.Name]
        if item.Kind=='Dropdown' and bound and bound.Options.Options and not table.find(bound.Options.Options,value) then value=bound:Get() end
        local handler=page.Handlers[item.Name]
        if not handler then error('This control needs a dedicated migration: '..item.Name,0) end
        self.Values[item.Name]=value
        local index=item.Options and table.find(item.Options,value)
        local result=handler(value,index)
        if value==true and not page.Started then
            page.Started=true
            for _,entry in ipairs(page.Deferred) do page.Scope.Task.spawn(entry[1],table.unpack(entry[2],1,entry[2].n)) end
            table.clear(page.Deferred)
        end
        return result
    end
    function runtime:Save()
        if not config.Save then return false,'Session preferences only' end
        return config.Save(self.Values)
    end
    function runtime:ShouldStopControl(control)
        local item=control.SourceItem or {};local feature=item.Feature
        local paths={race_v4='pvp/race_v4',dragon_fury='pvp/dragon_fury',equipment_visibility='visuals/equipment_visibility',esp_options='esp/esp_pvp',world_esp='esp/world_esp',pulse_tracker='pvp/pulse_tracker',controls_hud='ui/controls_hud',streaming='utility/streaming_mode',boats='visuals/boats',fruit_visual='visuals/fruit_skills',npc_magnet='combat/npc_magnet',graphics='misc/client_tweaks',soru='soru/soru_controller'}
        if feature then return self.Modules['modules/'..(paths[feature]or('supplied/'..feature))..'.lua']~=nil end
        return self.Values[item.Name]~=nil
    end
    function runtime:ResetEffects()
        if self.FruitPrefs then self.FruitPrefs.Reset()end
        local world=self.Modules['modules/esp/world_esp.lua'];if world then world.Value.Destroy()end
        for _,path in ipairs({'modules/esp/esp_pvp.lua','modules/combat/fov.lua','modules/combat/tracers.lua'})do
            local record=self.Modules[path];if record and record.Value.disable then record.Value.disable()end
        end
        for _,path in ipairs({'modules/supplied/fruit_storage.lua','modules/supplied/fruit_gacha.lua'})do
            local record=self.Modules[path]
            if record then pcall(record.Value.Destroy);record.Scope:Destroy();self.Modules[path]=nil end
        end
        local previews=self.Modules['modules/visuals/fruit_skills.lua'];if previews then previews.Value.Reset()end
        if globals.MonodyMusic then globals.MonodyMusic.Stop()end
        local keys=self.Modules['modules/ui/keybinds_system.lua'];if keys then keys.Value.ClearAll()end
        self.Values={};self.Pending={}
        local actual=base.getgenv and base.getgenv()or base._G
        if actual then actual.WinterSoulResumeBounty=nil;actual.WinterSoulResumeTiki=nil;actual.WinterSoulResumeGravityBounty=nil;actual.WinterSoulResumeGravityConfig=nil;actual.WinterSoulResumeGravityStats=nil end
        if self.Features then self.Features:Reset()end
    end
    function runtime:Destroy()
        if self.Destroyed then return end
        pcall(function() self:Spectate('',false) end)
        for id,page in pairs(self.Pages) do
            for name,control in pairs(self.Bindings[id] or {}) do
                if control.Kind=='Toggle' and self.Values[name]==true and page.Handlers[name] then pcall(page.Handlers[name],false) end
            end
        end
        if self.FruitPrefs then self.FruitPrefs.Flush()end
        self.Destroyed=true
        if self.RejoinController then self.RejoinController.Destroy()end
        for _,record in pairs(self.Modules) do
            local m=record.Value
            if type(m)=='table' then
                if m.PlayerAimEnabled~=nil then m.PlayerAimEnabled=false;m.NPCAimEnabled=false;m.PlayerLockEnabled=false;m.LockPlayer=false end
                for _,name in ipairs({'ResetAll','SetEnabled','Stop','disable','stop','stopMacro','stopLoop','StopLoop','Unlock','SetPlayerLock','destroy','Destroy','dismiss'}) do
                    if type(m[name])=='function' then pcall(m[name],false) end
                end
            end
            record.Scope:Destroy()
        end
        for _,page in pairs(self.Pages) do page.Scope:Destroy() end
        for _,scope in ipairs(self.Scopes) do scope:Destroy() end
        -- Restore shared game modules before their private closure environment is cleared.
        for object,fields in pairs(self.ExternalFields)do for key,record in pairs(fields)do
            if record.ReadValue then local ok,current=pcall(function()return object[key]end);if ok then record.Before=current end end
        end end
        for object,fields in pairs(self.ExternalFields)do
            local readonly=type(base.isreadonly)=='function'and base.isreadonly(object)
            if readonly and type(base.setreadonly)=='function'then pcall(base.setreadonly,object,false)end
            for key,record in pairs(fields)do if rawget(object,key)==record.Last then pcall(rawset,object,key,record.Before)end end
            if readonly and type(base.setreadonly)=='function'then pcall(base.setreadonly,object,true)end
        end
        table.clear(self.ExternalFields)
        table.clear(self.Scopes)
        table.clear(self.Modules);table.clear(self.Pages);table.clear(self.Bindings);table.clear(globals)
    end
    return runtime
end
