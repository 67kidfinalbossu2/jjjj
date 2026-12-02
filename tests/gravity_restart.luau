local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;e.game.IsLoaded=function()return true end
local function obj(class,name,parent)local o=e.Instance.new(class,parent);o.Name=name;return o end
local player=rt.Services.Players.LocalPlayer;local world=rt.Services.Workspace
local char=obj('Model','Character',world);player.Character=char
local root=obj('Part','HumanoidRootPart',char);root.Position=e.Vector3.new(0,30,0);root.CFrame=e.CFrame.new(root.Position)
local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.MaxHealth=100;hum.GetState=function()return e.Enum.HumanoidStateType.Running end;hum.SetStateEnabled=function()end;hum.ChangeState=function()end
local bag=obj('Backpack','Backpack',player);local fruit=obj('Tool','Gravity-Gravity',bag)
local equip=function(_,tool)tool.Parent=char end;hum.EquipTool=equip
local other=obj('Player','Target',rt.Services.Players);other.Character=obj('Model','TargetCharacter',world)
local enemy=obj('Part','HumanoidRootPart',other.Character);enemy.Position=e.Vector3.new(2000,30,0)
local health=obj('Humanoid','Humanoid',other.Character);health.Health=100
rt.Services.Players.GetPlayers=function()return {player,other}end
local keys={};rt.Services.VirtualInputManager=e.Instance.new('VirtualInputManager');rt.Services.VirtualInputManager.SendKeyEvent=function(_,down,key)keys[#keys+1]={Down=down,Key=key,Time=e.os.clock()}end
world.CurrentCamera.CFrame=e.CFrame.new()
local soul=rt:Run(fs.readFile('WinterSoul.lua'));local w=soul:CreateWindow({Images={}});local page=w:CreateTab({Name='Controls'});e.advance(3.2)
local gravity;local synced
local control=page:CreateToggle({Name='Gravity TP',Callback=function(v)gravity.SetEnabled(v)end})
local scope=rt:Run(fs.readFile('Scope.lua')).new();local env=table.clone(e);env.Scope=scope;env.task=scope.Task;env.WinterSoulWindow=w
gravity=luau.load(fs.readFile('modules/supplied/gravity.lua'),{environment=env})()
gravity.AttachControl(control,function(v)synced=v end);gravity.SetMode('Selected player');gravity.SelectPlayer('Target')
local function beat()rt.Services.RunService.Heartbeat:Fire(.016)end
control:Set(true);beat();e.advance(.16);assert(not keys[#keys].Down and not gravity.GetStatus().Busy)
-- Stop after cooldown and immediately start again: old delayed key-up callbacks must not release the new F hold.
e.advance(1.5);control:Set(false);control:Set(true);beat();e.advance(.021);assert(keys[#keys].Down)
e.advance(.04);assert(keys[#keys].Down,'A previous stop must never release a newer F sequence early')
e.advance(.1);assert(not keys[#keys].Down and not gravity.GetStatus().Busy)
-- An exception used to strand isExecutingFSequence forever.
e.advance(1.5);fruit.Parent=bag;hum.EquipTool=function()error('Injected equip failure')end
beat();assert(not gravity.GetStatus().Busy and gravity.GetStatus().Error)
hum.EquipTool=equip;e.advance(1.5);beat();e.advance(.16)
assert(not gravity.GetStatus().Busy and not gravity.GetStatus().Error and not keys[#keys].Down)
-- A stalled native equip must time out, release and permit another attempt.
e.advance(1.5);fruit.Parent=bag;hum.EquipTool=function()e.task.wait(5)end;beat();assert(gravity.GetStatus().Busy)
e.advance(2.01);assert(not gravity.GetStatus().Busy and gravity.GetStatus().Error)
hum.EquipTool=equip;beat();e.advance(.16);assert(not gravity.GetStatus().Busy and not gravity.GetStatus().Error)
control:Set(false)
for i=1,3 do
 e.advance(1.5);gravity.SetMode('Island');gravity.SetIsland(e.CFrame.new(4000*i,40,0),'Island '..i)
 control:Set(true);beat();e.advance(.16);root.Position=root.CFrame.Position;beat()
 assert(not control:Get()and synced==false and not gravity.IsEnabled(),'Each island trip must stop and synchronize the actual switch state')
end
assert(control.Root:FindFirstChild('Toggle_Gravity TP').Size==e.UDim2.fromOffset(44,44))
assert(control.Root:FindFirstChild('SwitchTrack',true).Size==e.UDim2.fromOffset(40,40))
assert(w.Widgets.GravityTP.Pill.Size==e.UDim2.fromOffset(56,56))
assert(w.Widgets.GravityTP.Pill:FindFirstChild('Icon_sparkles').Image~='')
assert(control.Root.Size.X.Offset<=340 and w.Width<=880)
local fscope=rt:Run(fs.readFile('Scope.lua')).new();env.Scope=fscope
local fov=luau.load(fs.readFile('modules/combat/fov.lua'),{environment=env})()
fov.enable();fov.setRainbow(true);fov.setColor(e.Color3.new(1,0,0))
local gui=player:FindFirstChildOfClass('PlayerGui'):FindFirstChild('WinterSoulFocus');local strokes=0
for _,o in ipairs(gui:GetDescendants())do if o:IsA('UIStroke')then strokes+=1;assert(o.Color==e.Color3.new(1,1,1))end end
assert(strokes==1,'FOV must have one white outline, without a halo or ticks')
fov.destroy();fscope:Destroy();gravity.Destroy();scope:Destroy();w:Destroy();e.advance(8)
assert(rt:CountInputListeners()==0)
print('PASS Gravity repeat/cancel/error/timeout recovery, repeated island trips, state sync, compact circles and plain white FOV')
