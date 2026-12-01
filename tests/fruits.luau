local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local player=rt.Services.Players.LocalPlayer;local rs=rt.Services.ReplicatedStorage
local function obj(class,name,parent)local x=e.Instance.new(class,parent);x.Name=name;return x end
local char=obj('Model','Character',rt.Services.Workspace);player.Character=char
local hand=obj('Part','RightHand',char);hand.Size=e.Vector3.new(1,1,1);hand.CFrame=e.CFrame.new(0,2,0)
local head=obj('Part','Head',char);head.Size=e.Vector3.new(1,1,1);head.CFrame=e.CFrame.new(0,3,0)
local backpack=obj('Backpack','Backpack',player)
local data=obj('Folder','Data',player);local realFruit=obj('StringValue','DevilFruit',data);realFruit.Value='Control-Control'
local quantities={[1]=2};local writes=0;local configCalls=0
local ic=obj('ModuleScript','ItemConfig',rs);local irs=obj('ModuleScript','ItemReplicationService',rs)
local template=obj('Tool','Kitsune Fruit',rs);template.Archivable=false
local core=obj('MeshPart','Fruit',template);core.Size=e.Vector3.new(2,2,2);core.CFrame=e.CFrame.new()
obj('LocalScript','Abilities',template);obj('RemoteEvent','EatRemote',template);obj('RemoteFunction','AttackRemote',template);obj('Sound','Audio',template)
template:SetAttribute('OriginalName','Kitsune-Kitsune')
e.require=function(module)
 if module==ic then return {match=function(id)
  configCalls+=1
  return {isErr=function()return id>2 end,unwrap=function()return {Index={IdType='PhysicalMoveset',StorageKey=id==1 and 'Kitsune-Kitsune'or'Control-Control',ItemId=id,DebugLabel=id==1 and 'Kitsune [1]'or'Control [2]'},Display={Name=id==1 and'Kitsune'or'Control',Description='Fixture fruit'},Quality={Rarity='Mythical'}}end}
 end}
 elseif module==irs then return {ReadItem=function(_,key,id)assert(key=='Quantity');return quantities[id]end,WriteTempItem=function(_,key,id,_,n)assert(key=='Quantity');writes+=1;quantities[id]=n end}
 end
 error('Native spinner unavailable in this scenario')
end
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}});e.advance(3.2)
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
local api=bridge:Load('modules/visuals/fruit_visuals.lua')
assert(configCalls==0,'Fruit catalog must not scan at module startup')
e.task.spawn(function()api.SetQuantity('Kitsune',5)end);e.advance(1)
assert(quantities[1]==5 and configCalls==3000)
api.SetQuantity('Kitsune',7);assert(configCalls==3000)
api.ResetAll();assert(quantities[1]==2)
api.SetQuantity('Control',1);api.ResetAll();assert(quantities[2]==nil,'Missing original must restore nil')
api.SetQuantity('Kitsune',9);quantities[1]=3;api.SetQuantity('Kitsune',8);api.ResetAll();assert(quantities[1]==3,'A newer replicated quantity must survive restoration')
api.SetQuantity('Control',1);api.AddMissing(4);assert(quantities[2]==4,'Add missing must use real ownership, not our displayed quantity');api.ResetAll()
api.SetQuantity('Kitsune',10);quantities[1]=4;e.advance(1.1)
assert(quantities[1]==10 and api.GetState('Kitsune').Real==4,'Original-style overrides must survive replication and retain the new real value')
api.Adjust('Kitsune',1);assert(api.GetState('Kitsune').Quantity==11)
api.ResetOne('Kitsune');assert(quantities[1]==4)
api.AddAll(150);assert(quantities[1]==154 and quantities[2]==150,'Bulk +N must not silently cap the original amounts')
api.ResetStorage();assert(quantities[1]==4 and quantities[2]==nil)
local settled=writes;e.advance(3);assert(writes==settled,'Override maintenance must stop when nothing is overridden')
print('PASS cached catalog, temporary quantities, replication maintenance, individual reset, uncapped bulk and stopped idle writes')
api.SetQuantity('Kitsune',2)
local tool=api.Equip('Kitsune')
assert(tool.Parent==char and tool.RequiresHandle==false and tool:GetAttribute('WinterSoulVisualFruit'))
assert(template.Archivable==false and template:FindFirstChild('Abilities'),'Original asset must remain untouched')
local visible=tool:FindFirstChild('Fruit',true);assert(visible and visible:IsA('MeshPart'),'Use the real replicated fruit geometry')
for _,d in ipairs(tool:GetDescendants())do assert(not d:IsA('LuaSourceContainer')and not d:IsA('RemoteEvent')and not d:IsA('RemoteFunction')and not d:IsA('Sound'),'Held fruit must be script-free')end
local grip=tool:FindFirstChild('VisualGrip',true);local originalGrip=grip.C0
assert(api.Eat()and not api.Eat(),'Eating must reject overlapping runs')
assert(grip.C0~=originalGrip,'Eating must visibly lift the fruit to the mouth')
e.advance(1.3);assert(tool.Parent==nil and quantities[1]==1 and realFruit.Value=='Control-Control')
local another=api.Equip('Control');api.Eat();player.CharacterRemoving:Fire(char);e.advance(2)
assert(another.Parent==nil and realFruit.Value=='Control-Control','Respawn cancels the visual bite')
local tap=api.Equip('Kitsune');tap.Activated:Fire();e.advance(1.3);assert(tap.Parent==nil,'Tap activation must eat the held local prop')
print('PASS script-free original model, visual hand grip/bite, repeated action guard, tap-to-eat and respawn cancellation')
api.Roll('Kitsune')
local pg=player:FindFirstChild('PlayerGui');local roll=pg:FindFirstChild('WinterSoulFruitRoll')
assert(roll and not pcall(api.Roll,'Control'),'Only one visual roll may run at a time')
rt.Services.Workspace.CurrentCamera.ViewportSize=e.Vector2.new(390,700)
local scale=roll:FindFirstChild('UIScale',true);assert(scale.Scale<1,'Roll UI must fit a small viewport')
e.advance(3.4);local reveal=roll:FindFirstChild('FruitReveal',true);assert(reveal and reveal:FindFirstChild('FruitName').Text=='Kitsune Fruit')
roll:FindFirstChild('Equip',true).Activated:Fire();assert(roll.Parent==nil and char:FindFirstChild('Kitsune Fruit'))
api.Roll('Control');api.ResetAll();e.advance(4);assert(not pg:FindFirstChild('WinterSoulFruitRoll'),'Reset must cancel delayed reveal work')
print('PASS bounded fallback roll, resize, selected winner, equip-from-reveal and cancellation')
-- Exercise the native path with supplied protocol and a real staged asset.
local controllers=obj('Folder','Controllers',rs);local ui=obj('Folder','UI',controllers);local spinnerModule=obj('ModuleScript','Spinner',ui)
local modules=obj('Folder','Modules',rs);local netModule=obj('ModuleScript','Net',modules)
local incoming=obj('RemoteEvent','SpinGacha',rs);local closeEvent=obj('BindableEvent','Close',rs)
local payload;local identity=7
local baseRequire=e.require
e.require=function(module)
 if module==spinnerModule then return {IsOpen=function()return false end,OnClose=function(fn)return closeEvent.Event:Connect(fn)end}
 elseif module==netModule then return {RemoteEvent=function(_,name)assert(name=='SpinGacha');return incoming end}
 end
 return baseRequire(module)
end
e.getconnections=function()return {{Function=function(data)
 assert(identity==2);payload=data
 local holder=pg:FindFirstChild('__ReplicatedSpinnerInstances');local model=holder and holder:FindFirstChild('Kitsune [1]')
 if data.Winners[1].StorageName=='Kitsune-Kitsune'then assert(model and model:GetAttribute('ItemId')==1 and model.PrimaryPart,'Native reveal must have a staged original 3D model')end
end}}end
e.getthreadidentity=function()return identity end;e.setthreadidentity=function(v)identity=v end
-- Reload just the isolated module environment so it sees newly provided executor primitives.
api.Destroy();bridge:Destroy()
local function createBridge()return rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})end
bridge=createBridge();api=bridge:Load('modules/visuals/fruit_visuals.lua')
e.task.spawn(function()api.Roll('Kitsune')end);e.advance(1)
assert(payload and payload.BoxName=='ZiolesGacha'and payload.Winners[1].StorageName=='Kitsune-Kitsune'and identity==7)
assert(not pg:FindFirstChild('WinterSoulFruitRoll'),'Native original reveal must not be covered by a custom replacement')
closeEvent:Fire();e.advance(15.1);assert(not pg:FindFirstChild('__ReplicatedSpinnerInstances'))
api.Roll('Control');assert(payload.Winners[1].StorageName=='Control-Control','Missing geometry must not replace the native spinner')
assert(not pg:FindFirstChild('WinterSoulFruitRoll'))
closeEvent:Fire();e.advance(.2)
local fallback=pg:FindFirstChild('WinterSoulFruitRoll');assert(fallback and fallback:FindFirstChild('FruitReveal',true))
local ribbon=fallback:FindFirstChild('FruitRibbon',true);assert(#ribbon:GetChildren()==0,'Native spin must lead directly to the fallback reveal, without a second reel')
api.CloseRoll()
bridge:Destroy();w:Destroy();e.advance(40)
assert(realFruit.Value=='Control-Control'and rt:CountInputListeners()==0)
for _,service in ipairs({rt.Services.RunService.Heartbeat,rt.Services.RunService.RenderStepped,player.CharacterRemoving})do for _,listener in ipairs(service.Listeners)do assert(not listener[1].Connected)end end
print('PASS native protocol, staged 3D original reveal, identity restoration, timed cleanup and no real fruit change')
