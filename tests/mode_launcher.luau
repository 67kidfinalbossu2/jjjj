local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env
for _,name in ipairs({'tostring','tonumber','type','assert','error','pcall','xpcall','pairs','ipairs','next','select','table','math','string','coroutine','setmetatable','getmetatable','rawget','rawset','warn','print','debug'})do if e[name]==nil then e[name]=getfenv()[name]end end
e.getfenv=function()return e end;e.loadstring=function(source,name)return luau.load(source,{debugName=name,environment=e})end
local script=fs.readFile('Loader.lua');local release=assert(script:match('local release%s*=%s*"(%x+)"'))
local downloads={};e.game.HttpGet=function(_,url)local path=assert(url:match('/'..release..'/(.+)$'));downloads[path]=(downloads[path]or 0)+1;return fs.readFile(path)end
e.getcustomasset=function(path)return path end
rt.Services.Workspace.CurrentCamera.ViewportSize=e.Vector2.new(390,844)
e._G.WinterSoulConfig={CinematicIntro=false}
local initial=rt:Run(script)
assert(initial.IsLauncher and #initial.Pages==1 and #initial.Controls==0,'First execution must show only the selector')
assert(initial.Mobile and initial.ModeCards.pvp.Root.Size.X.Offset<=342,'The mode cards must fit the phone layout')
assert(not initial.ModeCards.farm.Disabled and not initial.ModeCards.hvh and initial.ModeCards.fragments and initial.ModeCards.hop)
for path in pairs(downloads)do assert(not path:match('^modules/')and path~='MonodyCatalog.lua'and path~='MonodyRuntime.lua','The picker must not download gameplay: '..path)end
local character=e.Instance.new('Model',rt.Services.Workspace);rt.Services.Players.LocalPlayer.Character=character
local hum=e.Instance.new('Humanoid',character);hum.Health=12000;hum.MaxHealth=12000
local root=e.Instance.new('Part',character);root.Name='HumanoidRootPart';root.CFrame=e.CFrame.new(0,40,0)
initial.ModeCards.pvp.Select();local pvp=e._G.WinterSoulActiveWindow
assert(initial.Destroyed and pvp~=initial and pvp.ModeId=='pvp'and pvp.Title=='Winter Soul (PvP)'and #pvp.Pages==23)
assert(not pvp.PageMap['Auto Bounty kit']and not pvp.PageMap['Tiki Kaitun']and not pvp.PageMap.Dungeons,'Dedicated automations must be absent from PvP')
rt.Env.advance(3.2);pvp:SetTheme('Midnight');assert(pvp:SaveConfig())
local function switch(window,id)
 window:EnsurePage('Config');local button
 for _,c in ipairs(window.Controls)do if c.Options.Name=='Change Winter Soul mode'then button=c end end
 assert(button,'Every mode must allow returning to the picker');button.Options.Callback()
 local picker=e._G.WinterSoulActiveWindow;assert(window.Destroyed and picker.IsLauncher)
 picker.ModeCards[id].Select();return e._G.WinterSoulActiveWindow
end
local farm=switch(pvp,'farm');assert(farm.PageMap['Level Farm']and farm.PageMap['Tiki Kaitun']and farm.PageMap.Dungeons and not farm.PageMap.HUD and not farm.PageMap.Keybinds)
assert(farm.Options.SuppressInitialIntro==true,'Switching modes must not replay the intro')
rt.Env.advance(3.2);farm:SetTheme('Light');assert(farm:SaveConfig());farm:Destroy()
local again=rt:Run(script);e.advance(3.2);assert(not again.IsLauncher and again.ModeId=='farm'and again.Theme=='Light','Saved mode and preferences must return directly')
assert(not again.Options.SuppressInitialIntro,'A fresh script execution gets its own entrance')
local kit=switch(again,'kit');assert(kit.PageMap['Auto Bounty kit']and not kit.PageMap['Auto Bounty Gravity']and not kit.PageMap.PvP)
assert(not kit.PageMap.HUD and not kit.PageMap.Keybinds)
local gravity=switch(kit,'gravity');assert(gravity.PageMap['Auto Bounty Gravity']and not gravity.PageMap['Auto Bounty kit'])
local fragments=switch(gravity,'fragments');assert(fragments.PageMap['Tiki Kaitun']and not fragments.PageMap.PvP)
local dungeon=switch(fragments,'dungeons');assert(dungeon.PageMap.Dungeons and not dungeon.PageMap['Tiki Kaitun'])
local back=switch(dungeon,'pvp');e.advance(3.2);assert(back.Theme=='Midnight','Another mode must not overwrite PvP preferences')
local modes=rt:Run(fs.readFile('Modes.lua'));local isolated={}
local preference=modes.Selection(e,isolated,rt.Services.Players.LocalPlayer,rt.Services.HttpService,e.game.GameId)
e.isfile=function()return false end
assert(preference.Read()=='pvp','Selection reads must tolerate stale isfile checks')
local ok=preference.Save('farm','hop');assert(ok)
assert(modes.Selection(e,{},rt.Services.Players.LocalPlayer,rt.Services.HttpService,e.game.GameId).Read()=='farm','Selection must survive a fresh session table')
local primary,secondary=modes.Selection(e,{},rt.Services.Players.LocalPlayer,rt.Services.HttpService,e.game.GameId).Read();assert(primary=='farm'and secondary=='hop')
local success=pcall(preference.Save,'hvh');assert(not success)
assert(modes.Resolve(preference,{WinterSoulResumeTiki=true},{})=='farm','Queued resume must preserve a selected composite containing Tiki')
-- One shared window and remembered composite profile.
back:EnsurePage('Config');local second,apply
for _,c in ipairs(back.Controls)do if c.Options.Name=='Second mode'then second=c elseif c.Options.Name=='Apply second mode'then apply=c end end
assert(second and apply);second:Set('Kit Bounty');apply.Options.Callback()
local combined=e._G.WinterSoulActiveWindow;assert(back.Destroyed and combined.PageMap.PvP and combined.PageMap['Auto Bounty kit']and combined.Options.ProfileKey=='pvp-kit')
e.advance(.1);assert(combined.Options.SuppressInitialIntro and combined.Theme=='Midnight','Combining modes must seed current preferences and skip the intro')
e.advance(3.2);assert(combined:SaveConfig());combined:Destroy()
local restored=rt:Run(script);e.advance(3.2);assert(restored.Options.ProfileKey=='pvp-kit'and restored.PageMap.PvP and restored.PageMap['Auto Bounty kit'])
local hop=switch(restored,'hop');hop:EnsurePage('Hop Server');assert(not hop.PageMap.HUD and not hop.PageMap.Keybinds)
local fixtureRaw=fs.readFile('tests/event-report-fixture.json');local fixture=rt.Services.HttpService:JSONDecode(fixtureRaw)
local loaderGet=e.game.HttpGet;e.game.PlaceId=tonumber(fixture.fruit[1].placeId)
e.game.HttpGet=function(self,url)if url:find('api.quantumonyx.cc',1,true)then return fixtureRaw end;return loaderGet(self,url)end
e.os.time=function()return 1796556626 end
local refresh=hop:ResolveControl('Refresh event reports');assert(refresh);refresh.Options.Callback();e.advance(1)
local matches;for _,control in ipairs(hop.Controls)do if control.Options.Name=='Matching server'then matches=control end end
local report=hop.MonodyRuntime.Modules['modules/utility/event_servers.lua'];assert(matches and matches:Get()~='None','Real Hop UI must receive validated rows through its runtime callback · '..tostring(matches and matches:Get())..' / '..tostring(report and report.Value.Status)..' busy '..tostring(report.Value.Busy)..' scope '..tostring(report.Scope.Destroyed))
assert(#hop:GetAutomationLogs('hop_search')>0)
hop:Destroy()
back:Destroy();assert(rt:CountInputListeners()==0)
print('PASS lazy launcher, removed HVH, Farm/Hop modes, automation page filters, intro once per execution and remembered composite profiles')
