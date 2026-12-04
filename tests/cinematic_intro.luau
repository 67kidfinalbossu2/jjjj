local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local factory=rt:Run(fs.readFile('modules/ui/entrance.lua'))
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={},IntroFactory=factory})
local function listeners()
 local n=0;for _,record in ipairs(rt.Services.RunService.RenderStepped.Listeners)do if record[1].Connected then n+=1 end end;return n
end
local function step(time)e.advance(time);rt.Services.RunService.RenderStepped:Fire(time)end
assert(w.Cinematic and w.Cinematic.Skip.BackgroundTransparency==1 and w.Cinematic.Skip.TextColor3==e.Color3.new(1,1,1))
assert(not w.Cinematic.Skip:FindFirstChildOfClass('UIStroke')and not w.Intro.Visible)
for _,o in ipairs(w.Cinematic.Gui:GetDescendants())do if o:IsA('TextLabel')then assert(not o.Text:lower():find('loading',1,true)and not o.Text:find('A NEW POWER',1,true))end end
assert(listeners()==1 and w.Main.GroupTransparency==1)
for i=1,37 do step(.25)end
e.advance(1);assert(not w.Cinematic and w.Main.GroupTransparency==0 and listeners()==0,'Timeline completion must reveal the UI and release its frame connection')
w:ReplayEntrance();step(.3);w.Cinematic.Skip.Activated:Fire();e.advance(.9)
assert(not w.Cinematic and w.Main.GroupTransparency==0 and listeners()==0)
w:ReplayEntrance();step(.3);w:SetMinimized(true);e.advance(1)
assert(not w.Cinematic and not w.Main.Visible and listeners()==0)
w:SetMinimized(false);w:ReplayEntrance();w:SetReducedMotion(true);e.advance(1)
assert(not w.Cinematic and w.Main.GroupTransparency==0 and listeners()==0)
w:SetReducedMotion(false);w:ReplayEntrance();step(.2);w:Destroy();e.advance(15)
assert(listeners()==0 and rt:CountInputListeners()==0)
for _,o in ipairs(rt.Instances)do if o.Name=='WinterSoulCinematic'then assert(not o.Parent)end end
print('PASS supplied cinematic timeline, removed loading, transparent white Skip, completion/skip, minimize, reduced motion and unload cleanup')
