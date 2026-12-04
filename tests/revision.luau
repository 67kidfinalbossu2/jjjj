local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env
rt.Services.Workspace.CurrentCamera.ViewportSize=e.Vector2.new(853,393)
rt.Services.UserInputService.TouchEnabled=true
local Soul=rt:Run(fs.readFile('WinterSoul.lua'))
local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'))
local w=rt:Run(fs.readFile('Monody.lua'))(Soul,{Rain='rain',Room='room',Night='night'},catalog,nil,{Preview=true})
e.advance(3.2)
assert(w.FittedLandscape and w.LayoutScale<1)
assert(w.Width*w.LayoutScale<=853-24 and w.Height*w.LayoutScale<=393-60)
assert(w.MainScale.Scale==w.LayoutScale,'Entrance must finish at the fitted scale')
local pvp,bounty
for i,page in ipairs(w.Pages)do if page.Name=='PvP'then pvp=i elseif page.Name=='Auto Bounty kit'then bounty=i end end
assert(bounty==pvp+1 and w.Pages[bounty+1].Name=='Auto Bounty Gravity')
for _,tab in ipairs(catalog)do if tab.Id=='OpStuff'then for _,item in ipairs(tab.Controls)do assert(item.Name~='Gravity cooldown'and item.Name~='Z hold'and item.Name~='M1 Delay'and item.Name~='Pose speed')end end end
for _,page in ipairs(w.Pages)do w:SelectPage(page.Name)end
for _,object in ipairs(w.Gui:GetDescendants())do
 if object.ClassName=='TextLabel'or object.ClassName=='TextBox'or object.ClassName=='TextButton'then assert(object.AutoLocalize==false,'UI text must not be automatically translated')end
end
local picked
local list=w:CreateFloatingList({Id='Test',Name='Dragon poses',Items={'Pillar','Infinity','Heart'},Current='Pillar',Callback=function(v)picked=v end})
assert(list.Root.Parent==w.Gui and list.Root.Parent~=w.Main)
list.Rows[2].Button.Activated:Fire();assert(picked=='Infinity'and list.Selected=='Infinity')
w:SetMinimized(true);e.advance(.3);assert(list.Root.Visible,'External list remains usable outside the minimized UI')
list:SetVisible(false);w:Destroy();assert(rt:CountInputListeners()==0)
print('PASS fitted phone landscape, adjacent bounty, fixed timings, English localization and external pose picker')
-- Save only on request; restore lazy controls when Load is explicitly requested.
local s=Soul:CreateWindow({Images={}});local calls=0
local main=s:CreateTab({Name='Main'})
local toggle=main:CreateToggle({Name='Remember',Flag='Remember',Callback=function()calls+=1 end})
local slider=main:CreateSlider({Name='Distance',Flag='Distance',Min=1,Max=100,CurrentValue=5})
toggle:Set(true);slider:Set(42);s:SetTheme('Light')
local ok=s:SaveConfig();assert(ok)
s:Destroy()
local nextWindow=Soul:CreateWindow({Images={}});local loadedToggle,loadedSlider
nextWindow:CreateTab({Name='Main',Content=function(page)
 loadedToggle=page:CreateToggle({Name='Remember',Flag='Remember',Callback=function()calls+=1 end})
 loadedSlider=page:CreateSlider({Name='Distance',Flag='Distance',Min=1,Max=100,CurrentValue=5})
end})
assert(not loadedToggle:Get(),'The library does not restore until its configuration mode is initialized')
assert(nextWindow:LoadConfig());assert(loadedToggle:Get()and loadedSlider:Get()==42 and nextWindow.Theme=='Light')
nextWindow:Destroy()
print('PASS manual configuration APIs remain usable independently of automatic mode')
-- The Soru action should call the game's handler rather than relying only on key simulation.
local rt2=Runtime.new();local f=rt2.Env;local pl=rt2.Services.Players.LocalPlayer
local ch=f.Instance.new('Model',rt2.Services.Workspace);pl.Character=ch
local hum=f.Instance.new('Humanoid',ch);hum.Name='Humanoid';hum.Health=100
pl.GetMouse=function()return {}end
local nativeScript=f.Instance.new('LocalScript',ch);nativeScript.Name='Soru'
local requests=0
local native=function(input,processed)assert(input.KeyCode==f.Enum.KeyCode.R and processed==false);requests+=1 end
f.getfenv=function(fn)if fn==native then return {script=nativeScript}else return {}end end
f.getconnections=function(signal)if signal==rt2.Services.UserInputService.InputBegan then return {{Function=native}}end;return {}end
local scope=rt2:Run(fs.readFile('Scope.lua')).new();f.Scope=scope
local soru=rt2:Run(fs.readFile('modules/soru/soru_controller.lua'))
assert(soru.Step()and requests==1 and soru.LastStepPath=='Native input handler')
assert(soru.Step()==false and requests==1)
f.advance(.2);assert(soru.Step()and requests==2)
soru.Destroy();scope:Destroy()
print('PASS Soru native handler dispatch, input shape, tap guard and teardown')
