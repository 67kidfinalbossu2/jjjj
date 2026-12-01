local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env
local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}});e.advance(3.2)
local scope=rt:Run(fs.readFile('Scope.lua')).new()
local env=table.clone(e);env.Scope=scope;env.task=scope.Task;env.WinterSoulWindow=w
env.Instance={new=function(class,parent)return scope:New(class,parent)end}
local panel=luau.load(fs.readFile('modules/visuals/fruit_browser.lua'),{debugName='fruit_browser',environment=env})()
local quantity={Kitsune=2,Control=0};local real={Kitsune=2,Control=0};local rolled,equipped,amount
local catalog={{Name='Kitsune',Full='Kitsune-Kitsune',Rarity=4,Id=1},{Name='Control',Full='Control-Control',Rarity=4,Id=2},{Name='Rocket',Full='Rocket-Rocket',Rarity=0}}
local backend={GetFruits=function()return catalog end,GetState=function(name)return {Quantity=quantity[name],Real=real[name],Modified=quantity[name]~=real[name]}end,
 Adjust=function(name,n)quantity[name]=math.max(0,quantity[name]+n)end,SetQuantity=function(name,n)quantity[name]=n end,
 ResetOne=function(name)quantity[name]=real[name]end,AddAll=function(n)amount=n;for k in pairs(quantity)do quantity[k]+=n end end,
 AddMissing=function(n)amount=n;for k in pairs(quantity)do if real[k]==0 then quantity[k]=n end end end,
 ResetStorage=function()for k in pairs(quantity)do quantity[k]=real[k]end end,
 ApplyIcon=function(image)image.Image='fixture-icon'end,HasModel=function(name)return name=='Kitsune'end,RefreshModels=function()end,
 Equip=function(name)equipped=name end,Roll=function(name)rolled=name end,RollRandom=function()rolled='random'end}
panel.Open('storage',backend)
assert(panel.Root.Parent==w.Gui and #panel.Rows==2 and panel.VisibleItems==2)
local row=panel.Rows[1]
row.Plus.Activated:Fire();assert(quantity.Kitsune==3 and row.Quantity.Text=='3')
row.Minus.Activated:Fire();assert(quantity.Kitsune==2)
row.Quantity:CaptureFocus();row.Quantity.Focused:Fire();row.Quantity.Text='555';e.advance(2.1);assert(row.Quantity.Text=='555','Refresh must not replace an active edit')
row.Quantity.FocusLost:Fire();assert(quantity.Kitsune==555)
row.Reset.Activated:Fire();assert(quantity.Kitsune==2)
row.Equip.Activated:Fire();assert(equipped=='Kitsune')
panel.Root:FindFirstChild('Ownership filter',true).Activated:Fire();assert(panel.Filter=='Owned'and panel.VisibleItems==1)
panel.Root:FindFirstChild('Ownership filter',true).Activated:Fire();assert(panel.Filter=='Missing'and panel.VisibleItems==1 and not row.Root.Visible)
panel.Root:FindFirstChild('Ownership filter',true).Activated:Fire()
local search=panel.Root:FindFirstChild('Search fruits',true);search.Text='control';assert(panel.VisibleItems==1 and not row.Root.Visible);search.Text=''
local bulk=panel.Root:FindFirstChild('Bulk amount',true);bulk.Text='150';bulk.FocusLost:Fire()
panel.Missing.Activated:Fire();assert(amount==150 and quantity.Control==150)
panel.All.Activated:Fire();assert(quantity.Control==300 and quantity.Kitsune==152)
panel.Reset.Activated:Fire();assert(quantity.Control==0 and quantity.Kitsune==2)
print('PASS full storage search/filter, focused quantity edits, +/-/reset/equip, uncapped bulk and reset-all')
for _,size in ipairs({e.Vector2.new(320,700),e.Vector2.new(390,844),e.Vector2.new(853,393),e.Vector2.new(1440,960)})do
 rt.Services.Workspace.CurrentCamera.ViewportSize=size
 assert(panel.Root.Position.X.Offset>=0 and panel.Root.Position.X.Offset+panel.Root.Size.X.Offset<=size.X)
 assert(panel.Root.Position.Y.Offset+panel.Root.Size.Y.Offset<=size.Y)
 for _,r in ipairs(panel.Rows)do
  for _,control in ipairs({r.Minus,r.NumberField,r.Plus,r.Reset,r.Equip})do assert(control.Position.X.Offset+control.Size.X.Offset<=r.Root.Size.X.Offset,control.Name..' overflows at '..size.X)end
 end
end
panel.Open('gacha',backend);assert(#panel.Cards==3 and panel.VisibleItems==3 and panel.Cards[1].Badge.Visible and not panel.Cards[2].Badge.Visible)
panel.Cards[2].Root.Activated:Fire();assert(rolled=='Control')
panel.Random.Activated:Fire();assert(rolled=='random')
search.Text='kit';assert(panel.VisibleItems==1);search.Text=''
local instances=#rt.Instances
panel.Open('storage',backend);panel.Open('gacha',backend);assert(#rt.Instances==instances,'Reopening must reuse existing rows/cards')
panel.Minimize.Activated:Fire();assert(panel.Root.Size.Y.Offset==58)
panel.Minimize.Activated:Fire();assert(panel.Root.Size.Y.Offset>58)
panel.Close.Activated:Fire();assert(not panel.Root.Visible)
e.advance(20);panel.Destroy();scope:Destroy();w:Destroy();assert(rt:CountInputListeners()==0)
print('PASS full gacha search/cards/random/3D badges, panel resize/minimize/reuse and cleanup')
