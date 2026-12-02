local Runtime=require('./runtime');local fs,serde=require('@lune/fs'),require('@lune/serde')
-- The instant-tween mock cannot detect animations that never play. Advance native
-- tween goals over time in this fixture, including repeating particle motion.
local rt=Runtime.new({timedTweens=true});local e=rt.Env
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={Snowflake='local-snowflake'}})
e.advance(3.2)
local flake=w.SnowParticles[1];assert(flake.Image=='local-snowflake')
local start=flake.Position;e.advance(.5);assert(flake.Position~=start,'Visible snowfall must actually move over time')
w.Main.Position=e.UDim2.fromOffset(200,180);w:SetMinimized(true)
e.advance(.1);assert(w.Main.Visible and w.Main.GroupTransparency>0 and w.Main.GroupTransparency<1)
assert(w.MainScale.Scale<1 and not w.SnowLayer.Visible)
e.advance(.2);assert(not w.Main.Visible and w.Toggle.Visible and #w.SnowTweens==0)
w:SetMinimized(false);assert(w.Main.Visible and w.Main.GroupTransparency==1)
e.advance(.1);assert(w.Main.GroupTransparency>0 and w.Main.GroupTransparency<1)
e.advance(.3);assert(w.Main.Position==e.UDim2.fromScale(.5,.5)and w.Main.GroupTransparency==0)
w:SetMinimized(true);e.advance(.05);w:SetMinimized(false);e.advance(.4)
assert(w.Main.Visible and not w.Toggle.Visible and w.Main.GroupTransparency==0,'Interrupted minimize must finish restored')
w:Destroy();e.advance(1);assert(rt:CountInputListeners()==0)
print('PASS timed snow motion, visible minimize/restore transitions, recentering and interruption')

local prefs=Runtime.new();local p=prefs.Env;local Soul=prefs:Run(fs.readFile('WinterSoul.lua'))
local character=p.Instance.new('Model',prefs.Services.Workspace);prefs.Services.Players.LocalPlayer.Character=character
local root=p.Instance.new('Part',character);root.Name='HumanoidRootPart'
p.Instance.new('Humanoid',character)
local catalog=prefs:Run(fs.readFile('MonodyCatalog.lua'));local build=prefs:Run(fs.readFile('Monody.lua'))
local function create()return build(Soul,{},catalog,nil,{Preview=true})end
local path='WinterSoul/config-123-2.json'
local first=create();first:SelectPage('Themes')
first.FlagMap.Motion:Set(false);first.FlagMap.Snowflakes:Set(false)
assert(first:SaveConfig());first:Destroy()
local legacy=serde.decode('json',prefs.Files[path]);legacy.EffectsVersion=nil
prefs.Files[path]=serde.encode('json',legacy)
local repaired=create();repaired:EnableAutoConfig();p.advance(.1)
assert(not repaired.ReducedMotion and repaired.SnowEnabled and repaired.FlagMap.Motion:Get(),'Legacy reset must not suppress the requested effects '..serde.encode('json',{Reduced=repaired.ReducedMotion,Snow=repaired.SnowEnabled,Flags=repaired.Flags,ConfigReady=repaired.ConfigReady}))
repaired:ResetConfiguration();assert(not repaired.ReducedMotion and repaired.SnowEnabled,'Reset must stop features without disabling appearance')
repaired.FlagMap.Motion:Set(false);assert(repaired.ReducedMotion)
repaired.FlagMap.Snowflakes:Set(false);assert(repaired:SaveConfig());repaired:Destroy()
local again=create();again:EnableAutoConfig();p.advance(.1)
assert(again.ReducedMotion and not again.SnowEnabled,'New explicit appearance choices must survive reload')
again.FlagMap.Snowflakes:Set(true)
assert(not again.ReducedMotion and again.SnowLayer.Visible and again.FlagMap.Motion:Get(),'Enabling snow must not remain blocked by reduced motion')
again:Destroy();assert(prefs:CountInputListeners()==0)
print('PASS legacy effects migration, reset preference isolation, explicit Off persistence and Snowflakes opt-in')
