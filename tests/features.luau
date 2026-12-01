local Runtime=require('./runtime')
local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new()
local soul=rt:Run(fs.readFile('WinterSoul.lua'));local w=soul:CreateWindow({Images={}})
rt.Env.advance(3.2)
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{
 Folder='.',Read=fs.readFile,BaseEnvironment=rt.Env,
 Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),
 Compile=function(source,name,env) local merged=table.clone(rt.Env);for k,v in pairs(env) do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged}) end,
})
local function count(signal) local n=0;for _,item in ipairs(signal.Listeners) do if item[1].Connected then n+=1 end end;return n end
local function frames() return count(rt.Services.RunService.Heartbeat)+count(rt.Services.RunService.RenderStepped)+count(rt.Services.RunService.Stepped) end
local workspace,lighting=rt.Services.Workspace,rt.Services.Lighting
lighting.GlobalShadows=true;lighting.ClockTime=18;lighting.Brightness=3;lighting.OutdoorAmbient=rt.Env.Color3.fromRGB(40,50,60)
local part=rt.Env.Instance.new('Part',workspace);part.Name='MapPart';part.Material=rt.Env.Enum.Material.Marble;part.Reflectance=.25;part.CastShadow=true
local bloom=rt.Env.Instance.new('BloomEffect',lighting);bloom.Name='GameBloom';bloom.Enabled=true
local char=rt.Env.Instance.new('Model',workspace);char.Name='TestPlayer';local hum=rt.Env.Instance.new('Humanoid',char)
local body=rt.Env.Instance.new('Part',char);body.Material=rt.Env.Enum.Material.Neon;body.CastShadow=true
rt.Services.Players.LocalPlayer.Character=char
local graphics=bridge:Load('modules/misc/client_tweaks.lua')
graphics.SetFFlags1(true);rt.Env.advance(.1)
assert(part.Material==rt.Env.Enum.Material.SmoothPlastic and not part.CastShadow and part.Reflectance==0)
assert(body.Material==rt.Env.Enum.Material.Neon and body.CastShadow)
assert(not bloom.Enabled and w.Blur.Size==8)
assert(frames()==0,'Graphics profile must not poll on a frame loop')
graphics.SetFFlags1(false)
assert(part.Material==rt.Env.Enum.Material.Marble and part.CastShadow and part.Reflectance==.25)
assert(bloom.Enabled and lighting.GlobalShadows)
print('PASS graphics apply/restore, character protection and zero frame polling')
local animator=rt.Env.Instance.new('Animator',hum)
local idle=rt.Env.Instance.new('AnimationTrack');idle.Name='Idle';idle.Priority=rt.Env.Enum.AnimationPriority.Idle;local stopped=0;idle.Stop=function() stopped+=1 end
local attack=rt.Env.Instance.new('AnimationTrack');attack.Name='Ability';attack.Priority=rt.Env.Enum.AnimationPriority.Action2;attack.Stop=function() error('Attack was stopped') end
animator.GetPlayingAnimationTracks=function() return {idle,attack} end
graphics.SetNoAnimations(true);assert(stopped==1 and frames()==0)
local late=rt.Env.Instance.new('AnimationTrack');late.Name='NewTrack';late.Priority=rt.Env.Enum.AnimationPriority.Idle;late.Stop=function() error('Late configured attack was stopped') end
animator.AnimationPlayed:Fire(late);late.Priority=rt.Env.Enum.AnimationPriority.Action4;rt.Env.advance(0)
graphics.SetNoAnimations(false);assert(count(animator.AnimationPlayed)==0)
print('PASS animation filter protects Action2/Action4 and uses AnimationPlayed events')
local fruit=bridge:Load('modules/combat/fast_attack_fruits.lua')
assert(not fruit.isEnabled() and count(rt.Services.RunService.Heartbeat)==0)
fruit.enable();assert(count(rt.Services.RunService.Heartbeat)==1)
rt.Services.UserInputService.InputBegan:Fire({KeyCode=rt.Env.Enum.KeyCode.RightControl,UserInputType=rt.Env.Enum.UserInputType.Keyboard},false)
assert(fruit.isEnabled() and w.Minimized,'Right Control must only toggle the UI')
fruit.disable();assert(count(rt.Services.RunService.Heartbeat)==0)
print('PASS fruit attack defaults off, disconnects its loop and has no UI key conflict')
local original=rt.Env.Instance.new('Sky',lighting);original.Name='OriginalSky';original.SkyboxBk='original'
local sky=bridge:Load('modules/visuals/sky_changer.lua')
sky.SetEnabled(true);assert(original.Parent==nil and lighting.ClockTime==14 and frames()==0)
lighting.ClockTime=9;assert(lighting.ClockTime==14)
sky.SetEnabled(false);assert(original.Parent==lighting and original.SkyboxBk=='original' and lighting.ClockTime==18)
print('PASS sky change restores the same original Sky and uses ClockTime events')
bridge:Destroy();w:Destroy();rt.Env.advance(3)
assert(rt:CountInputListeners()==0 and frames()==0)
print('PASS all feature/UI service listeners are disconnected on teardown')
