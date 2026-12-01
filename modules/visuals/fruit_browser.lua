-- Full fruit storage editor and gacha cards from the supplied tools, in Winter Soul.
local window=WinterSoulWindow
local panel={Rows={},Cards={},Mode='storage',Filter='All',Search='',Amount=1}
local root,header,body,search,filter,bulk,actions,scroll,status,loading
local backend
local generation=0
local dead=false
local U=UDim2.fromOffset
local C=Color3.fromRGB
local rarityNames={'Common','Uncommon','Rare','Legendary','Mythical','Premium'}
local colors={C(177,183,190),C(109,180,235),C(171,147,226),C(227,148,209),C(239,124,137),C(232,202,132)}
local function new(class,parent,props)
 local o=Instance.new(class);for k,v in pairs(props or {})do o[k]=v end;o.Parent=parent;return o
end
local function connect(signal,fn)return Scope:Connect(signal,fn)end
local function label(parent,name,value,x,y,width,height,size)
 return window:_text(parent,name,value,x,y,width,height,size or 13)
end
local function button(parent,name,value,x,y,width,fn)
 local b=window:_button(parent,name,x,y,width,34,fn)
 local t=label(b,'Label',value,0,0,width,34,13);t.TextXAlignment=Enum.TextXAlignment.Center
 return b,t
end
local function field(parent,name,value,x,y,width)
 local surface=window:_surface(parent,name..'Field',x,y,width,34,17,'field',.35);surface.ClipsDescendants=true
 local box=new('TextBox',surface,{Name=name,Text=value,PlaceholderText='',Font=Enum.Font.GothamMedium,TextSize=13,TextXAlignment=Enum.TextXAlignment.Center,BackgroundTransparency=1,ClearTextOnFocus=false,Size=UDim2.new(1,-16,1,0),Position=U(8,0)})
 window:_bind(box,'TextColor3','text');window:_bind(box,'PlaceholderColor3','muted')
 return box,surface
end
local function attempt(fn)
 local ok,err=pcall(fn)
 if not ok and status then status.Text=tostring(err):gsub('^.-:%d+: ','')end
 return ok
end
local function eachRow(fn)for _,row in ipairs(panel.Rows)do fn(row)end end
local function refresh()
 if not backend or dead then return end
 eachRow(function(row)
  local ok,state=pcall(backend.GetState,row.Fruit.Name)
  if ok then
   row.State=state
   if not row.Editing then row.Quantity.Text=tostring(state.Quantity)end
   row.Detail.Text=state.Modified and('Real '..state.Real..'  ·  Shown '..state.Quantity)or(state.Real>0 and('Owned '..state.Real)or'Not owned')
  end
 end)
 panel:LayoutItems()
end
local function matches(f,state)
 local q=panel.Search:lower()
 local name=q==''or f.Name:lower():find(q,1,true)or f.Full:lower():find(q,1,true)
 return name and(panel.Mode~='storage'or panel.Filter=='All'or(panel.Filter=='Owned'and state and state.Real>0)or(panel.Filter=='Missing'and state and state.Real<=0))
end
function panel:LayoutItems()
 if not scroll then return end
 local width=self.Width-24
 local narrow=width<510
 local count,y=0,0
 for _,row in ipairs(self.Rows)do
  local visible=self.Mode=='storage'and matches(row.Fruit,row.State)
  row.Root.Visible=visible==true or type(visible)=='number'
  if visible then
   local h=narrow and 100 or 66;row.Root.Position=U(0,y);row.Root.Size=U(width-8,h);y+=h+8;count+=1
   row.Name.Size=U(narrow and width-88 or math.max(100,width-300),24)
   row.Detail.Size=U(narrow and width-88 or math.max(100,width-300),22)
   local x=narrow and 8 or width-268;local top=narrow and 58 or 16
   row.Minus.Position=U(x,top);row.NumberField.Position=U(x+36,top)
   row.Plus.Position=U(x+92,top);row.Reset.Position=U(x+128,top);row.Equip.Position=U(x+180,top)
  end
 end
 if self.Mode=='gacha'then
  local columns=math.max(2,math.floor(width/118));local gap=10;local cardWidth=(width-8-gap*(columns-1))/columns
  count=0
  for _,card in ipairs(self.Cards)do
   local visible=matches(card.Fruit)
   card.Root.Visible=visible==true or type(visible)=='number'
   if visible then
    local i=count;count+=1
    card.Root.Position=U((i%columns)*(cardWidth+gap),math.floor(i/columns)*140)
    card.Root.Size=U(cardWidth,130);card.Name.Size=U(cardWidth-12,22);card.Detail.Size=U(cardWidth-12,18)
    card.Image.Position=U((cardWidth-72)/2,10);card.Badge.Position=U(cardWidth-32,8)
   end
  end
  y=math.ceil(count/columns)*140
 end
 scroll.CanvasSize=U(0,y+8)
 local maximum=math.max(0,y+8-scroll.Size.Y.Offset)
 scroll.CanvasPosition=Vector2.new(0,math.clamp(scroll.CanvasPosition.Y,0,maximum))
 self.VisibleItems=count
end
function panel:Layout()
 if not root then return end
 local v=workspace.CurrentCamera.ViewportSize
 local inset=game:GetService('GuiService'):GetGuiInset()
 local top=math.max(12,inset.Y+8);local width=math.max(280,math.min(640,v.X-24));local height=math.max(240,math.min(590,v.Y-top-12))
 self.Width=width;self.Height=height
 root.Size=U(width,self.Minimized and 58 or height)
 local x=self.Placed and root.Position.X.Offset or(v.X-width)/2
 local y=self.Placed and root.Position.Y.Offset or math.max(top,(v.Y-height)/2)
 root.Position=U(math.clamp(x,8,math.max(8,v.X-width-8)),math.clamp(y,top,math.max(top,v.Y-root.Size.Y.Offset-8)))
 self.Placed=true
 header.Size=U(width,58);self.Title.Size=U(width-128,42)
 self.Close.Position=U(width-46,11);self.Minimize.Position=U(width-88,11)
 body.Size=U(width,height-58)
 local searching=self.Mode=='gacha'
 search.Parent.Size=U(width-(searching and 146 or 160),34)
 filter.Position=U(width-136,0);filter.Visible=not searching
 self.Random.Position=U(width-122,0);self.Random.Visible=searching
 bulk.Parent.Visible=not searching;actions.Visible=not searching
 local narrow=width<510
 local listTop=searching and 48 or(narrow and 132 or 92)
 actions.Position=U(12,42)
 self.Missing.Position=U(66,0);self.All.Position=U(narrow and 66 or 198,narrow and 42 or 0);self.Reset.Position=U(narrow and 164 or 302,narrow and 42 or 0)
 scroll.Position=U(12,listTop);scroll.Size=U(width-24,math.max(56,height-58-listTop-44))
 status.Position=U(16,height-58-35);status.Size=U(width-32,28)
 self:LayoutItems()
end
function panel:SetVisible(visible)
 if not root or dead then return end
 root.Visible=visible==true;generation+=1
 local token=generation
 if not visible then return end
 self:Layout()
 local elapsed=0
 local function tick()
  if dead or generation~=token or not root.Visible then return end
  if not self.Minimized then
   if self.Mode=='storage'then refresh()
   else elapsed+=2;if elapsed>=10 then elapsed=0;attempt(function()backend.RefreshModels();for _,card in ipairs(self.Cards)do card.Badge.Visible=backend.HasModel(card.Fruit.Name)end end)end end
  end
  task.delay(2,tick)
 end
 task.delay(2,tick)
end
local function build()
 root=window:_surface(window.Gui,'FruitBrowser',0,0,640,590,26,'shade',.04);root.ZIndex=40;root.Active=true;window:_border(root,.55)
 panel.Root=root
 header=new('Frame',root,{Name='FruitHeader',BackgroundTransparency=1,Active=true})
 panel.Title=label(header,'Title','Fruit storage',20,8,450,42,19)
 panel.Minimize=window:_circle(header,'Minimize fruit panel','minus',552,11,34,function()panel.Minimized=not panel.Minimized;body.Visible=not panel.Minimized;panel:Layout()end)
 panel.Close=window:_circle(header,'Close fruit panel','x',594,11,34,function()panel:SetVisible(false)end)
 body=new('Frame',root,{Name='FruitBody',Position=U(0,58),BackgroundTransparency=1})
 search=field(body,'Search fruits','',12,0,492);search.PlaceholderText='Search fruits';search.TextXAlignment=Enum.TextXAlignment.Left
 filter,panel.FilterLabel=button(body,'Ownership filter','Show: All',504,0,124,function()
  local modes={'All','Owned','Missing'};panel.Filter=modes[(table.find(modes,panel.Filter)or 1)%3+1];panel.FilterLabel.Text='Show: '..panel.Filter;panel:LayoutItems()
 end)
 panel.Random=button(body,'Random fruit','Random',518,0,110,function()attempt(backend.RollRandom)end)
 actions=new('Frame',body,{Name='Storage actions',BackgroundTransparency=1,Size=U(610,76)})
 bulk=field(actions,'Bulk amount','1',0,0,56)
 panel.Missing=button(actions,'Add missing','Add Missing',66,0,122,function()attempt(function()backend.AddMissing(panel.Amount);refresh();status.Text='Missing fruits added · '..panel.Amount..' each'end)end)
 panel.All=button(actions,'Add all','All +N',198,0,94,function()attempt(function()backend.AddAll(panel.Amount);refresh();status.Text='All fruits +'..panel.Amount end)end)
 panel.Reset=button(actions,'Reset storage','Reset All',302,0,94,function()attempt(function()backend.ResetStorage();refresh();status.Text='Original storage amounts restored'end)end)
 scroll=new('ScrollingFrame',body,{Name='FruitItems',BackgroundTransparency=1,BorderSizePixel=0,ScrollingDirection=Enum.ScrollingDirection.Y,ScrollingEnabled=true,Active=true,ScrollBarThickness=3,ClipsDescendants=true,CanvasSize=U(0,0)})
 status=label(body,'Fruit status','Loading fruits…',16,0,600,28,12)
 connect(search:GetPropertyChangedSignal('Text'),function()panel.Search=search.Text;panel:LayoutItems()end)
 connect(bulk.FocusLost,function()panel.Amount=math.max(0,math.floor(tonumber(bulk.Text)or 1));bulk.Text=tostring(panel.Amount)end)
 connect(header.InputBegan,function(input)
  if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
  local start,origin=input.Position,root.Position
  window.WidgetDrag={Widget=panel,Input=input,Touch=input.UserInputType==Enum.UserInputType.Touch,Move=function(position)local d=position-start;root.Position=U(origin.X.Offset+d.X,origin.Y.Offset+d.Y);panel:Layout()end}
 end)
 connect(workspace.CurrentCamera:GetPropertyChangedSignal('ViewportSize'),function()panel:Layout()end)
 window.FloatingLists=window.FloatingLists or {};window.FloatingLists.FruitBrowser=panel
end
local function createRow(f)
 local surface=window:_surface(scroll,'Storage_'..f.Name,0,0,600,66,18,'card',.3)
 local border=window:_border(surface,.65);border.Color=colors[f.Rarity+1]
 local image=new('ImageLabel',surface,{Name='FruitIcon',Position=U(12,10),Size=U(38,38),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit});backend.ApplyIcon(image,f.Name)
 local row={Fruit=f,Root=surface,State={Quantity=0,Real=0}}
 row.Name=label(surface,'FruitName',f.Name,60,7,180,24,14)
 row.Detail=label(surface,'Ownership','',60,30,180,22,11)
 row.Minus=button(surface,'Decrease','−',0,0,30,function()attempt(function()backend.Adjust(f.Name,-1);refresh()end)end)
 row.Quantity,row.NumberField=field(surface,'Quantity','0',0,0,52)
 row.Plus=button(surface,'Increase','+',0,0,30,function()attempt(function()backend.Adjust(f.Name,1);refresh()end)end)
 row.Reset=button(surface,'Reset fruit','Reset',0,0,50,function()attempt(function()backend.ResetOne(f.Name);refresh()end)end)
 row.Equip=button(surface,'Equip fruit','Equip',0,0,54,function()attempt(function()backend.Equip(f.Name);status.Text=f.Name..' equipped · visual only'end)end)
 connect(row.Quantity.Focused,function()row.Editing=true end)
 connect(row.Quantity.FocusLost,function()row.Editing=false;attempt(function()backend.SetQuantity(f.Name,tonumber(row.Quantity.Text)or row.State.Quantity,true);refresh()end)end)
 panel.Rows[#panel.Rows+1]=row
end
local function createCard(f)
 local surface=window:_button(scroll,'Gacha_'..f.Name,0,0,110,130,function()attempt(function()backend.Roll(f.Name);status.Text='Spinning: '..f.Name..' · '..rarityNames[f.Rarity+1]end)end)
 local card={Fruit=f,Root=surface}
 window:_border(surface,.7)
 card.Image=new('ImageLabel',surface,{Name='FruitIcon',Size=U(72,72),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit});backend.ApplyIcon(card.Image,f.Name)
 card.Name=label(surface,'FruitName',f.Name,6,85,100,22,14);card.Name.TextXAlignment=Enum.TextXAlignment.Center
 card.Detail=label(surface,'Rarity',rarityNames[f.Rarity+1],6,108,100,18,11);card.Detail.TextXAlignment=Enum.TextXAlignment.Center;card.Detail.TextColor3=colors[f.Rarity+1]
 card.Badge=label(surface,'Model available','3D',0,0,26,18,10);card.Badge.Visible=backend.HasModel(f.Name)
 panel.Cards[#panel.Cards+1]=card
end
function panel.Open(mode,api)
 assert(not dead,'Fruit panel has been destroyed.');backend=api
 if not root then build()end
 panel.Mode=mode;panel.Title.Text=mode=='gacha'and'Fruit gacha'or'Fruit storage';panel.Minimized=false;body.Visible=true
 panel:SetVisible(true)
 if loading then return panel end
 local existing=mode=='storage'and panel.Rows or panel.Cards
 if #existing==0 then
  loading=true
  local ok,result=pcall(backend.GetFruits)
  if dead then return panel end
  if not ok then loading=false;status.Text=tostring(result);return panel end
  if mode=='gacha'then attempt(backend.RefreshModels)end
  for _,f in ipairs(result)do
   if mode=='gacha'then createCard(f)elseif f.Id then createRow(f)end
  end
  loading=false
 end
 panel.Search=search.Text
 if mode=='storage'then refresh();status.Text=#panel.Rows..' fruits · open Treasure to see visual quantities'
 else status.Text='Choose a fruit to spin · '..#panel.Cards..' fruits';panel:LayoutItems()end
 panel:Layout();return panel
end
function panel.Destroy()
 if dead then return end
 dead=true;generation+=1
 if root then root:Destroy()end
 if window.FloatingLists then window.FloatingLists.FruitBrowser=nil end
end
Scope.Hooks[#Scope.Hooks+1]=panel.Destroy
return panel
