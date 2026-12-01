local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local player=rt.Services.Players.LocalPlayer
local function obj(class,name,parent)local x=e.Instance.new(class,parent);x.Name=name;return x end
local char=obj('Model','Character',rt.Services.Workspace);player.Character=char
local root=obj('Part','HumanoidRootPart',char);root.Size=e.Vector3.new(2,2,1);root.CFrame=e.CFrame.new();root.Position=e.Vector3.zero
local torso=obj('Part','UpperTorso',char);torso.Size=e.Vector3.new(2,2,1);torso.CFrame=e.CFrame.new();torso.Position=e.Vector3.zero
local head=obj('Part','Head',char);head.CFrame=e.CFrame.new(0,3,0);head.Position=e.Vector3.new(0,3,0);head.Size=e.Vector3.new(1,1,1)
local hum=obj('Humanoid','Humanoid',char);hum.Health=100;hum.MaxHealth=100;hum.DisplayDistanceType=e.Enum.HumanoidDisplayDistanceType.Viewer
local data=obj('Folder','Data',player);local race=obj('StringValue','Race',data);race.Value='Human'
local core=rt.Services.CoreGui;local label=obj('TextLabel','Identity',core);label.Text='TestPlayer';label.TextTransparency=0
local image=obj('ImageLabel','Avatar',core);image.Image='rbxthumb://type=Avatar&id=123&w=150';image.ImageTransparency=0
local other=obj('Player','SomeoneElse',rt.Services.Players);other.UserId=456;other.DisplayName='Other Person'
rt.Services.Players.GetPlayers=function()return {player,other}end
local otherText=obj('TextLabel','OtherName',core);otherText.Text='SomeoneElse';otherText.TextTransparency=0
local starter=e.game:GetService('StarterGui');local coreState={}
starter.GetCoreGuiEnabled=function(_,kind)if coreState[tostring(kind)]==nil then return true end;return coreState[tostring(kind)]end
starter.SetCoreGuiEnabled=function(_,kind,value)coreState[tostring(kind)]=value end
local camera=rt.Services.Workspace.CurrentCamera;camera.CFrame=e.CFrame.new();camera.FieldOfView=93
local debris=e.game:GetService('Debris');debris.AddItem=function(_,o,seconds)e.task.delay(seconds,function()o:Destroy()end)end
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}});e.advance(3.2)
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
local streaming=bridge:Load('modules/utility/streaming_mode.lua');streaming.Config.Resume=false;streaming.Config.PlayerList=true
streaming.SetEnabled(true);e.advance(.1)
assert(label:FindFirstChild('WinterSoulPrivacyCover').Visible and image:FindFirstChild('WinterSoulPrivacyCover').Visible and otherText:FindFirstChild('WinterSoulPrivacyCover').Visible)
assert(hum.DisplayDistanceType==e.Enum.HumanoidDisplayDistanceType.None and coreState[tostring(e.Enum.CoreGuiType.PlayerList)]==false)
label.Text='Public text';assert(not label:FindFirstChild('WinterSoulPrivacyCover').Visible)
label.Text='TestP…';assert(label:FindFirstChild('WinterSoulPrivacyCover').Visible,'Truncated identity must be covered')
streaming.SetOption('AllPlayers',false);assert(not otherText:FindFirstChild('WinterSoulPrivacyCover'))
local viewport=obj('ViewportFrame','Body',w.Gui);viewport:SetAttribute('WinterSoulIdentityUserId',123);local ancestor=viewport.Parent;while ancestor do ancestor.DescendantAdded:Fire(viewport);ancestor=ancestor.Parent end
assert(viewport:FindFirstChild('WinterSoulPrivacyCover').Visible)
streaming.SetEnabled(false);assert(not label:FindFirstChild('WinterSoulPrivacyCover')and hum.DisplayDistanceType==e.Enum.HumanoidDisplayDistanceType.Viewer and coreState[tostring(e.Enum.CoreGuiType.PlayerList)])
print('PASS streaming identity/avatar/truncation/body masks, self/all modes, core UI and overhead restoration')
local boatsFolder=obj('Folder','Boats',rt.Services.Workspace);local boat=obj('Model','Ship',boatsFolder)
local hull=obj('Part','Hull',boat);hull.Size=e.Vector3.new(4,2,8);hull.Color=e.Color3.fromRGB(25,60,90);hull.Material=e.Enum.Material.Wood;hull.CFrame=e.CFrame.new()
local seat=obj('VehicleSeat','Seat',boat);seat.Size=e.Vector3.new(2,1,2);seat.CFrame=e.CFrame.new();seat.Position=e.Vector3.new(5,0,0);seat.Color=e.Color3.new(1,1,1);seat.Material=e.Enum.Material.Metal
boat.PrimaryPart=hull;boat:ScaleTo(1.4)
local boats=bridge:Load('modules/visuals/boats.lua');assert(boats.Detect()=='Ship');boats.SetScale(2);assert(math.abs(boat:GetScale()-2.8)<.001)
boats.SetColor('AA4499');assert(hull.Color==e.Color3.fromRGB(170,68,153));boats.ResetColor();assert(hull.Color==e.Color3.fromRGB(25,60,90)and hull.Material==e.Enum.Material.Wood)
boats.SetRainbow(true);e.advance(.2);boats.Reset();assert(boat:GetScale()==1.4 and hull.Color==e.Color3.fromRGB(25,60,90))
print('PASS boat seat detection, relative scaling, paint/rainbow and actual-original restoration')
local enemies=obj('Folder','Enemies',rt.Services.Workspace);local npc=obj('Model','Isle Outlaw',enemies)
local npcHum=obj('Humanoid','Humanoid',npc);npcHum.Health=200;npcHum.MaxHealth=200
local npcRoot=obj('Part','HumanoidRootPart',npc);npcRoot.Position=e.Vector3.new(30,0,0);npcRoot.CFrame=e.CFrame.new(30,0,0)
local magnet=bridge:Load('modules/combat/npc_magnet.lua');magnet.SetEnabled(true);e.advance(.16);assert(npcRoot.CFrame==root.CFrame*e.CFrame.new(0,-6,-8));magnet.SetEnabled(false)
local world=bridge:Load('modules/esp/world_esp.lua');world.Set('NPCs',true);e.advance(.3);assert(world.Cache[npc]and world.Cache[npc].Text.Text:find('Isle Outlaw',1,true));world.Destroy()
local v4=bridge:Load('modules/visuals/race_v4.lua');v4.SetSound(false)
v4.Select('Ghoul');v4.SetPermanent(true);assert(char:FindFirstChild('Part')and race.Value=='Human');v4.Reset();assert(camera.FieldOfView==93 and race.Value=='Human')
v4.Select('Human');v4.Play(true);e.advance(.4);v4.Reset();v4.SetPermanent(true);e.advance(3.5);v4.Reset();assert(race.Value=='Human')
print('PASS Spooky NPC magnet, world labels, V4 accessories/sequence cancellation and unchanged real race')
bridge:Destroy();w:Destroy();e.advance(10);assert(rt:CountInputListeners()==0)
print('PASS new feature cleanup')
