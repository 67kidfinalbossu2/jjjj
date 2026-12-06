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
assert(initial.ModeCards.farm.Disabled and initial.ModeCards.hvh and initial.ModeCards.fragments)
initial.ModeCards.farm.Select();assert(e._G.WinterSoulActiveWindow==initial and not e._G.WinterSoulSelectedMode,'Soon must not launch or become the saved mode')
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
local hvh=switch(pvp,'hvh');assert(hvh.ModeId=='hvh'and #hvh.Pages==3 and not hvh.PageMap.PvP,'HVH must be an empty UI shell')
rt.Env.advance(3.2);hvh:SetTheme('Light');assert(hvh:SaveConfig());hvh:Destroy()
local again=rt:Run(script);e.advance(3.2);assert(not again.IsLauncher and again.ModeId=='hvh'and again.Theme=='Light','The saved selection and its own theme must return directly')
local kit=switch(again,'kit');assert(kit.PageMap['Auto Bounty kit']and not kit.PageMap['Auto Bounty Gravity']and not kit.PageMap.PvP)
local gravity=switch(kit,'gravity');assert(gravity.PageMap['Auto Bounty Gravity']and not gravity.PageMap['Auto Bounty kit'])
local fragments=switch(gravity,'fragments');assert(fragments.PageMap['Tiki Kaitun']and not fragments.PageMap.PvP)
local dungeon=switch(fragments,'dungeons');assert(dungeon.PageMap.Dungeons and not dungeon.PageMap['Tiki Kaitun'])
local back=switch(dungeon,'pvp');e.advance(3.2);assert(back.Theme=='Midnight','Another mode must not overwrite PvP preferences')
local modes=rt:Run(fs.readFile('Modes.lua'));local isolated={}
local preference=modes.Selection(e,isolated,rt.Services.Players.LocalPlayer,rt.Services.HttpService,e.game.GameId)
e.isfile=function()return false end
assert(preference.Read()=='pvp','Selection reads must tolerate stale isfile checks')
local ok=preference.Save('hvh');assert(ok)
assert(modes.Selection(e,{},rt.Services.Players.LocalPlayer,rt.Services.HttpService,e.game.GameId).Read()=='hvh','Selection must survive a fresh session table')
local success=pcall(preference.Save,'farm');assert(not success)
back:Destroy();assert(rt:CountInputListeners()==0)
print('PASS first-run launcher, disabled Soon, lazy isolated modes, empty HVH, remembered selection, mode-specific configs and Config switching')
