local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env
local pack=fs.readFile('assets/intro/winter-intro.bin');local source=fs.readFile('modules/ui/entrance.lua')
e.game.IsLoaded=function()return true end
local me=rt.Services.Players.LocalPlayer;me.Team={Name='Pirates'}
local character=e.Instance.new('Model',rt.Services.Workspace);me.Character=character
local humanoid=e.Instance.new('Humanoid',character);humanoid.Health=100
local root=e.Instance.new('Part',character);root.Name='HumanoidRootPart'
local nativeNew=e.Instance.new
e.Instance.new=function(class,parent)local o=nativeNew(class,parent);if class=='Sound'then o.IsLoaded=true end;return o end
e.getcustomasset=function(path)assert(rt.Files[path]);return path end
local largestBatch=0
rt.Services.ContentProvider.PreloadAsync=function(_,batch)largestBatch=math.max(largestBatch,#batch)end
local factory=rt:Run(source);local Soul=rt:Run(fs.readFile('WinterSoul.lua'));local fetched=0
local function resource()fetched+=1;return pack end
local w=Soul:CreateWindow({Images={},IntroFactory=factory,IntroPack=resource})
local function listeners()local n=0;for _,c in ipairs(rt.Services.RunService.RenderStepped.Listeners)do if c[1].Connected then n+=1 end end;return n end
local function step(t)e.advance(t);rt.Services.RunService.RenderStepped:Fire(t)end
local intro=w.Cinematic
assert(not w.Gui.Enabled and not w.Main.Visible,'Winter controls must be hidden from the first preparation frame')
assert(intro and intro.Skip.BackgroundTransparency==1 and intro.Skip.TextColor3==e.Color3.new(1,1,1))
assert(not intro.Skip:FindFirstChildOfClass('UIStroke')and intro.Skip.Size.Y.Offset>=44 and not w.Intro.Visible)
assert(intro.Gui:FindFirstChild('Backdrop').BackgroundTransparency==1,'Asset preparation must not show a black loading screen')
for _,o in ipairs(intro.Gui:GetDescendants())do if o:IsA('TextLabel')or o:IsA('TextButton')then assert(not o.Text:lower():find('loading',1,true))end end
step(.8);assert(intro.Stage=='Playing',intro.Error or intro.Stage)
assert(not w.Gui.Enabled and not w.Main.Visible)
assert(listeners()==1 and intro.Duration==265/29 and intro.Sound.IsPlaying)
for _=1,655 do step(1/60);assert(intro.PeakSheetCount<=7)end
e.advance(.7)
assert(not w.Cinematic and w.Main.GroupTransparency==0 and listeners()==0 and intro.IsFinished())
assert(largestBatch<=7 and fetched==1)
assert(not intro.Gui.Parent and intro.Sound==nil)
w:ReplayEntrance();step(.5);assert(w.Cinematic.Stage=='Playing'and fetched==1)
w.Cinematic.Skip.Activated:Fire();e.advance(.6)
assert(not w.Cinematic and w.Main.GroupTransparency==0 and listeners()==0)
w:ReplayEntrance();step(.5);w:SetMinimized(true);e.advance(.4)
assert(not w.Cinematic and not w.Main.Visible and listeners()==0)
w:SetMinimized(false);w:ReplayEntrance();w:SetReducedMotion(true);e.advance(.5)
assert(not w.Cinematic and w.Main.GroupTransparency==0 and listeners()==0)
w:SetReducedMotion(false);w:ReplayEntrance();step(.5);w:Destroy();e.advance(15)
assert(listeners()==0 and rt:CountInputListeners()==0)
for _,o in ipairs(rt.Instances)do if o.Name=='WinterSoulCinematic'or o.Name=='WinterSoulIntroAudio'then assert(not o.Parent)end end
print('PASS supplied clip/audio duration, silent preparation, white Skip, seven-sheet limit, cached replay and completion/minimize/reduced-motion/unload cleanup')
-- Cancelling during preparation, malformed packs and a stalled provider must reveal the UI.
local function failureCase(kind)
 local r=Runtime.new();local env=r.Env;env.getcustomasset=function(path)return path end
 local f=r:Run(source);local soul=r:Run(fs.readFile('WinterSoul.lua'))
 local calls=0;local window=soul:CreateWindow({Images={},IntroFactory=f,IntroPack=function()
  calls+=1;if kind=='slow'then env.task.wait(20)end
  return kind=='corrupt'and'broken'or pack
 end})
 local handle=window.Cinematic
 if kind=='skip'then handle.Skip.Activated:Fire();env.advance(.5)
 elseif kind=='corrupt'then env.advance(.5);assert(handle.Error)
 else env.advance(12.5);assert(handle.Error and handle.Error:find('timed out'))end
 assert(not window.Cinematic and window.Main.GroupTransparency==0 and handle.IsFinished())
 env.advance(25);assert(handle.SheetCount==0)
 window:Destroy();assert(r:CountInputListeners()==0)
end
failureCase('skip');failureCase('corrupt');failureCase('slow')
print('PASS Skip before preparation, invalid pack and bounded preparation timeout with no late writes/objects')

local waiting=Runtime.new();local x=waiting.Env;x.getcustomasset=function(path)return path end
local loaded=false;x.game.IsLoaded=function()return loaded end
local factory2=waiting:Run(source);local soul2=waiting:Run(fs.readFile('WinterSoul.lua'))
local pending=soul2:CreateWindow({Images={},IntroFactory=factory2,IntroPack=function()return pack end})
x.advance(1);assert(pending.Cinematic.Stage=='WaitingGame'and not pending.Main.Visible and not pending.Gui.Enabled)
assert(not pending.Cinematic.Skip.Visible and not pending.Cinematic.Gui:FindFirstChild('Clip').Visible and not pending.Cinematic.Sound)
local player=waiting.Services.Players.LocalPlayer;loaded=true;player.Team={Name='Pirates'}
local char=x.Instance.new('Model',waiting.Services.Workspace);player.Character=char
local h=x.Instance.new('Humanoid',char);h.Health=100
local r=x.Instance.new('Part',char);r.Name='HumanoidRootPart'
local main=x.Instance.new('ScreenGui',player:FindFirstChildOfClass('PlayerGui'));main.Name='Main'
local choose=x.Instance.new('Frame',main);choose.Name='ChooseTeam';choose.Visible=true
x.advance(.6);assert(pending.Cinematic.Stage=='WaitingGame')
choose.Visible=false;x.advance(.2);assert(pending.Cinematic.Stage=='WaitingGame')
x.advance(.4);assert(pending.Cinematic.Stage=='Playing'and not pending.Main.Visible and not pending.Gui.Enabled)
pending:Destroy();x.advance(1);assert(waiting:CountInputListeners()==0)
print('PASS intro waits for loaded game, selected team, living character and closed team menu before playback')
