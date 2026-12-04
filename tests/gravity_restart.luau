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
gravity.AttachControl(control,function(v)synced=v end)
local function beat()rt.Services.RunService.Heartbeat:Fire(.016)end
control:Set(true);beat();e.advance(.16)
assert(gravity.IsEnabled()and control:Get()and synced==true,'Original Gravity must remain On after teleport')
for _,component in ipairs({root.CFrame:GetComponents()})do assert(component==component and math.abs(component)<math.huge,'Gravity must produce a finite destination rotation')end
assert(w.Widgets.GravityTP.Type=='Toggle'and w.Widgets.GravityTP.Pill:FindFirstChild('OnOff').Text=='ON')
e.advance(1.5);beat();e.advance(.16);assert(gravity.IsEnabled()and not keys[#keys].Down)
local firstWidget=w.Widgets.GravityTP
firstWidget.Pill.Activated:Fire();assert(not gravity.IsEnabled()and not control:Get())
assert(firstWidget.Destroyed and w.Widgets.GravityTP==nil,'Off must remove the floating Gravity control')
e.advance(1.5);control:Set(true);beat();e.advance(.16);assert(gravity.IsEnabled()and w.Widgets.GravityTP~=firstWidget)
assert(control.Root:FindFirstChild('Toggle_Gravity TP').Size==e.UDim2.fromOffset(64,44))
assert(control.Root:FindFirstChild('SwitchTrack',true).Size==e.UDim2.fromOffset(52,28))
w:SetWidgetStyle('size',80);w:SetWidgetStyle('shape','Square')
assert(w.Widgets.GravityTP.Pill.Size==e.UDim2.fromOffset(80,80))
assert(w.Widgets.GravityTP.Pill:FindFirstChildOfClass('UICorner').CornerRadius.Offset==4)
local another=w:CreateWidget({Id='Another',Type='Toggle'});assert(another.Pill.Size==e.UDim2.fromOffset(80,80))
assert(control.Root.Size.X.Offset<=340 and w.Width<=880)
-- Selection must use the unchanged F path and remain a persistent On/Off control.
gravity.SetEnabled(false);gravity.SelectPlayer('Target');gravity.SetMode('Player')
e.advance(1.5);gravity.SetEnabled(true);beat();e.advance(.16)
assert(root.CFrame.Position.X==enemy.Position.X and gravity.GetStatus().Mode=='Player')
gravity.SetEnabled(false);gravity.SetIsland(e.CFrame.new(8000,80,100),'Test island');gravity.SetMode('Island')
e.advance(1.5);gravity.SetEnabled(true);beat();e.advance(.16)
assert(root.CFrame.Position.X==8000 and gravity.IsEnabled(),'Island uses original sequence and stays On')
e.advance(1.5);beat();e.advance(.03);assert(gravity.GetStatus().Busy)
gravity.SetIsland(e.CFrame.new(9000,90,100),'Next island')
e.advance(.14);beat();e.advance(1.5);beat();e.advance(.16)
assert(root.CFrame.Position.X==9000 and gravity.IsEnabled(),'Changing destination waits for the current F sequence')
gravity.SetEnabled(false)
local pg=player:FindFirstChildOfClass('PlayerGui');local skillsGui=obj('ScreenGui','Main',pg)
local skills=obj('Frame','Skills',skillsGui);local panel=obj('Frame','Gravity-Gravity',skills);local f=obj('Frame','F',panel);local cooldown=obj('Frame','Cooldown',f)
cooldown.Visible=true;cooldown.Size=e.UDim2.fromScale(1,1)
e.advance(1.5);gravity.SetEnabled(true);local waitingKeys=#keys;beat();e.advance(.2)
assert(#keys==waitingKeys and gravity.GetStatus().Phase=='Waiting for Gravity F cooldown','No new F sequence may start during native cooldown')
cooldown.Size=e.UDim2.fromScale(0,1);beat();e.advance(.16);assert(#keys>waitingKeys)
gravity.SetEnabled(false);skillsGui:Destroy()
-- A protected player remains a valid manual travel destination; automatic hunting
-- retains the original protection filters.
local protected=obj('BoolValue','PvpDisabled',other.Character);protected.Value=true
gravity.SetMode('Player');gravity.SelectPlayer('Target');e.advance(1.5)
gravity.SetEnabled(true);local protectedKeys=#keys;beat();e.advance(.16)
assert(#keys>protectedKeys and root.CFrame.Position.X==enemy.Position.X,'Manual travel must not be rejected by hunting protection flags')
gravity.SetEnabled(false);gravity.SetMode('Automatic');e.advance(1.5)
gravity.SetEnabled(true);local automaticKeys=#keys;beat();e.advance(.16)
assert(#keys==automaticKeys,'Automatic targeting must retain original protection filters')
gravity.SetEnabled(false);protected:Destroy();gravity.SetMode('Player')
-- A focused UI input must release before synthetic F is delivered.
local focused=true;rt.Services.UserInputService.GetFocusedTextBox=function()return focused and{ReleaseFocus=function()focused=false end}or nil end
e.advance(1.5);gravity.SetEnabled(true);beat();e.advance(.16);assert(not focused)
gravity.SetEnabled(false)
-- Rejected F input must not perform a bare teleport or leave a ghost switch.
local send=rt.Services.VirtualInputManager.SendKeyEvent
rt.Services.VirtualInputManager.SendKeyEvent=function(_,down,...)if down then error('Input unavailable')end;return send(_,down,...)end
e.advance(1.5);gravity.SetEnabled(true);local before=root.CFrame;beat();e.advance(.16)
assert(not gravity.IsEnabled()and not gravity.GetStatus().Busy and root.CFrame.Position==before.Position,require('@lune/serde').encode('json',gravity.GetStatus())..' changed='..tostring(root.CFrame.Position~=before.Position))
assert(gravity.GetStatus().Error:find('F input rejected',1,true)and w.Widgets.GravityTP==nil)
rt.Services.VirtualInputManager.SendKeyEvent=send;rt.Services.UserInputService.GetFocusedTextBox=function()return nil end
gravity.SetMode('Island')
assert(w.Widgets.GravityTP==nil)
gravity.AttachControl(control);assert(w.Widgets.GravityTP==nil,'Selecting destinations while Off must not create a widget')
-- Pending Off callbacks cannot release a newer F hold.
e.advance(1.5);gravity.SetEnabled(false);gravity.SetEnabled(true)
local keyStart=#keys;beat();e.advance(.071)
assert(#keys==keyStart+1 and keys[#keys].Down,'A previous stop must not release the new F sequence')
e.advance(.09);assert(not keys[#keys].Down)
-- A thrown equip must release busy state and allow a later attempt.
gravity.SetEnabled(false);e.advance(1.5);fruit.Parent=bag
hum.EquipTool=function()error('Injected equip failure')end
gravity.SetEnabled(true);beat()
assert(not gravity.GetStatus().Busy and gravity.GetStatus().Error:find('Injected equip failure',1,true))
hum.EquipTool=equip;e.advance(1.5);beat();e.advance(.16)
assert(not gravity.GetStatus().Busy and not keys[#keys].Down)
gravity.SetEnabled(false);assert(w.Widgets.GravityTP==nil)
-- Actual paired card gap and vertical rhythm, without changing approved window size.
local pair=w:CreateTab({Name='Spacing',TwoColumns=true})
local a=pair:CreateToggle({Name='A'});local b=pair:CreateButton({Name='B'});local c=pair:CreateToggle({Name='C'})
w:SelectPage('Spacing');e.advance(.1)
assert(b.Root.Position.X.Offset-(a.Root.Position.X.Offset+a.Root.Size.X.Offset)==10,'Compact controls must have a 10px gutter')
assert(c.Root.Position.Y.Offset-(a.Root.Position.Y.Offset+a.Root.Size.Y.Offset)==8,'Rows must have an 8px gap')
player.DisplayName='Winter Player';player.Name='WinterUser'
local homePage=w:CreateTab({Name='Identity'});homePage:CreateHome();local account=homePage.Scroll:FindFirstChild('Account')
assert(account:FindFirstChild('Username').Text==player.DisplayName)
assert(account:FindFirstChild('ProfileCaption').Text=='@'..player.Name)

assert(w.SnowLayer.Visible and #w.SnowParticles<=12 and #w.SnowTweens<=12)
w:SetMinimized(true);assert(not w.SnowLayer.Visible and #w.SnowTweens==0)
w:SetMinimized(false);assert(w.SnowLayer.Visible)
w:SetReducedMotion(true);assert(not w.SnowLayer.Visible and #w.SnowTweens==0)
w:SetReducedMotion(false);w:SetSnowflakes(false);assert(not w.SnowLayer.Visible)
local fscope=rt:Run(fs.readFile('Scope.lua')).new();env.Scope=fscope
local fov=luau.load(fs.readFile('modules/combat/fov.lua'),{environment=env})()
fov.enable();fov.setRainbow(true);fov.setColor(e.Color3.new(1,0,0))
local gui=player:FindFirstChildOfClass('PlayerGui'):FindFirstChild('WinterSoulFocus');local strokes=0
for _,o in ipairs(gui:GetDescendants())do if o:IsA('UIStroke')then strokes+=1;assert(o.Color==e.Color3.new(1,1,1))end end
assert(strokes==1,'FOV must have one white outline, without a halo or ticks')
fov.destroy();fscope:Destroy();gravity.Destroy();scope:Destroy();w:Destroy();e.advance(8)
assert(rt:CountInputListeners()==0)
print('PASS original continuous Gravity On/Off, restored inside switches, HUD styles, snowfall lifecycle and white FOV')
