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
local storage=bridge:Load('modules/supplied/fruit_storage.lua')
assert(not storage.Equip and not storage.Eat)
bridge.Globals.FruitStorageSet('Kitsune',5);assert(qty==5)
qty=3;e.advance(1.1);assert(qty==5,'Original quantity maintenance must remain unchanged')
bridge.Globals.FruitStorageReset();assert(qty==3)
local pg=rt.Services.Players.LocalPlayer:FindFirstChild('PlayerGui');local gui=pg:FindFirstChild('FruitStorageVisual')
for _,item in ipairs(gui:GetDescendants())do if item:IsA('TextButton')and item.Text=='X'then item.MouseButton1Click:Fire();break end end
assert(not gui.Enabled);storage.Open();assert(gui.Enabled)
local gacha=bridge:Load('modules/supplied/fruit_gacha.lua');gacha.Open();bridge.Globals.GachaVisualSpin('Kitsune');e.advance(.05)
assert(reads==1 and payload.BoxName=='ZiolesGacha'and payload.Winners[1].StorageName=='Kitsune-Kitsune')
nativeClose:Fire();e.advance(.1);assert(pg:FindFirstChild('GachaVisualReveal'),'The supplied original final reveal must still execute')
for _,instance in ipairs(rt.Instances)do assert(instance.ClassName~='Tool','Original fruit tools must never add equip/eat props')end
bridge:Destroy();w:Destroy();e.advance(35);assert(rt:CountInputListeners()==0)
assert(not pg:FindFirstChild('FruitStorageVisual')and not pg:FindFirstChild('GachaVisual'))
print('PASS original fruit storage, replication/reset, close/reopen, native gacha payload, supplied reveal, no equip props and teardown')
