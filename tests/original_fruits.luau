local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local rs=rt.Services.ReplicatedStorage
local function node(class,name,parent)local x=e.Instance.new(class,parent);x.Name=name;return x end
local modules=node('Folder','Modules',rs);local asset=node('Folder','Asset',modules);node('ModuleScript','RarityUtil',asset);local net=node('ModuleScript','Net',modules)
local ic=node('ModuleScript','ItemConfig',rs);local irs=node('ModuleScript','ItemReplicationService',rs)
local controllers=node('Folder','Controllers',rs);local ui=node('Folder','UI',controllers);local spinner=node('ModuleScript','Spinner',ui)
local remotes=node('Folder','Remotes',rs);local comm=node('RemoteFunction','CommF_',remotes)
local nativeClose=node('BindableEvent','NativeClose');local incoming=node('RemoteEvent','SpinGacha',rs)
local qty=2;local payload;local reads=0
comm.InvokeServer=function(_,action,includePermanent)assert(action=='GetFruits'and includePermanent==false);reads+=1;return {{Name='Kitsune-Kitsune',Rarity=4}}end
e.require=function(module)
 if module==ic then return {match=function(id)return {isErr=function()return id~=1 end,unwrap=function()return {Index={IdType='PhysicalMoveset',ItemId=1,StorageKey='Kitsune-Kitsune',DebugLabel='Kitsune [1]'},Display={Name='Kitsune'},Quality={Rarity=4}}end}end}
 elseif module==irs then return {ReadItem=function()return qty end,WriteTempItem=function(_,key,id,_,n)assert(key=='Quantity'and id==1);qty=n end}
 elseif module==spinner then return {IsOpen=function()return false end,OnClose=function(fn)return nativeClose.Event:Connect(fn)end}
 elseif module==net then return {RemoteEvent=function(_,name)assert(name=='SpinGacha');return incoming end}
 else error('Optional game asset unavailable')end
end
e.getconnections=function()return {{Function=function(data)payload=data end}}end
e.setthreadidentity=function(value)assert(value==2)end
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}})
local bridge=rt:Run(fs.readFile('MonodyRuntime.lua'))(w,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=rt:Run(fs.readFile('Scope.lua')),Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local merged=table.clone(e);for k,v in pairs(env)do merged[k]=v end;return luau.load(source,{debugName=name,environment=merged})end})
local baselineBindings=#w.Bindings
local storage=bridge:Load('modules/supplied/fruit_storage.lua')
assert(not storage.Equip and not storage.Eat)
local initial=rt.Services.Players.LocalPlayer:FindFirstChildOfClass('PlayerGui'):FindFirstChild('FruitStorageVisual')
assert(initial.Enabled==false,'The original window must remain hidden until its skin is ready')
storage.Open();assert(initial.Enabled and initial:FindFirstChild('WinterSoulFruitWindow'))
bridge.Globals.FruitStorageSet('Kitsune',5);assert(qty==5)
qty=3;e.advance(1.1);assert(qty==5,'Original quantity maintenance must remain unchanged')
bridge.Globals.FruitStorageReset();assert(qty==3)
storage.Restore({['1']=8});assert(qty==8 and storage.Snapshot()['1']==8)
bridge.Globals.FruitStorageReset();assert(qty==3,'A restored override must still reset to the freshly observed real quantity')
local pg=rt.Services.Players.LocalPlayer:FindFirstChild('PlayerGui');local gui=pg:FindFirstChild('FruitStorageVisual')
for _,item in ipairs(gui:GetDescendants())do if item:IsA('TextButton')and item.Text=='X'then item.MouseButton1Click:Fire();break end end
assert(not gui.Enabled);storage.Open();assert(gui.Enabled)
local gacha=bridge:Load('modules/supplied/fruit_gacha.lua');gacha.Open();bridge.Globals.GachaVisualSpin('Kitsune');e.advance(.05)
assert(reads==1 and payload.BoxName=='ZiolesGacha'and payload.Winners[1].StorageName=='Kitsune-Kitsune')
nativeClose:Fire();e.advance(.1);assert(pg:FindFirstChild('GachaVisualReveal'),'The supplied original final reveal must still execute')
local skin=bridge.Modules['modules/ui/fruit_windows.lua'].Value
local storageSkin=skin.Attach({Gui=gui});local gachaGui=pg:FindFirstChild('GachaVisual');local gachaSkin=skin.Attach({Gui=gachaGui})
assert(storageSkin.Ref.Title.Text=='Fruit storage'and gachaSkin.Ref.Title.Text=='Gacha simulator')
for _,size in ipairs({e.Vector2.new(320,700),e.Vector2.new(390,844),e.Vector2.new(853,393),e.Vector2.new(390,393),e.Vector2.new(1440,960)})do
 rt.Services.UserInputService.TouchEnabled=true;rt.Services.Workspace.CurrentCamera.ViewportSize=size
 for _,panel in ipairs({storageSkin,gachaSkin})do
  local ref=panel.Ref;local main=ref.Main
  assert(main.Position.X.Offset>=0 and main.Position.Y.Offset>=0 and main.Position.X.Offset+main.Size.X.Offset<=size.X and main.Position.Y.Offset+main.Size.Y.Offset<=size.Y)
  assert(ref.Scroll.Position.Y.Offset+ref.Scroll.Size.Y.Offset<=ref.Status.Position.Y.Offset,'Fruit list overlaps its status footer')
  if ref.Kind=='storage'then for _,row in ipairs(panel.Rows)do
   assert(row.Quantity.TextXAlignment==e.Enum.TextXAlignment.Center)
   assert(row.Reset.Position.X.Offset+row.Reset.Size.X.Offset<=main.Size.X.Offset-44)
  end end
 end
end
rt.Services.UserInputService.TouchEnabled=true;rt.Services.Workspace.CurrentCamera.ViewportSize=e.Vector2.new(390,844)
for _,panel in ipairs({storageSkin,gachaSkin})do
 local main=panel.Ref.Main;main.Position=e.UDim2.fromOffset(18,100);panel:Layout()
 assert(panel.Ref.Gui.IgnoreGuiInset and panel.Ref.Gui.DisplayOrder>w.Gui.DisplayOrder,'Fruit drag area must render above the main UI')
 local oldY=main.Position.Y.Offset
 local touch={UserInputType=e.Enum.UserInputType.Touch,Position=e.Vector3.new(100,oldY+20,0)}
 panel.DragHandle.InputBegan:Fire(touch);touch.Position=e.Vector3.new(100,oldY,0)
 rt.Services.UserInputService.InputChanged:Fire(touch);rt.Services.UserInputService.InputEnded:Fire(touch)
 assert(main.Position.Y.Offset<oldY,'Fruit panels must drag upward on touch')
 assert(main.Size.Y.Offset<=420 and main.Size.X.Offset<=340,'Phone fruit panels must be compact')
end
storageSkin.Ref.Minimize.MouseButton1Click:Fire();assert(not storageSkin.Ref.Body.Visible and storageSkin.Ref.Main.Size.Y.Offset==44)
storageSkin.Ref.Minimize.MouseButton1Click:Fire();assert(storageSkin.Ref.Body.Visible and storageSkin.Ref.Main.Size.Y.Offset>56)
local beforeQty=qty;storageSkin.Rows[1].Plus.MouseButton1Click:Fire();assert(qty==beforeQty+1,'The redesigned plus button must retain its original callback')
w:SetTheme('Rose');assert(gui:FindFirstChild('WinterSoulFruitWindow').BackgroundColor3==w.Palette.shade)
print('PASS redesigned original fruit windows: responsive bounds, centered quantities, footer clearance, minimize and themes')
for _,instance in ipairs(rt.Instances)do assert(instance.ClassName~='Tool','Original fruit tools must never add equip/eat props')end
bridge:ResetEffects();assert(#w.Bindings<=baselineBindings,'Destroyed fruit windows must release their theme bindings')
bridge:Destroy();w:Destroy();e.advance(35);assert(rt:CountInputListeners()==0)
assert(not pg:FindFirstChild('FruitStorageVisual')and not pg:FindFirstChild('GachaVisual'))
print('PASS original fruit storage, replication/reset, close/reopen, native gacha payload, supplied reveal, no equip props and teardown')
