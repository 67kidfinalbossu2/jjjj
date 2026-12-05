-- Presentation adapter for the supplied fruit tools. Existing callbacks own all behavior.
local window=WinterSoulWindow
local api={};local panels={}
local U=UDim2.fromOffset
local font=Font.new('rbxasset://fonts/families/Roboto.json')
local medium=Font.new('rbxasset://fonts/families/Roboto.json',Enum.FontWeight.Medium)
local function rect(o,x,y,w,h)o.Position=U(x,y);o.Size=U(w,h)end
local function round(o,r)
 local c=o:FindFirstChildOfClass('UICorner')or Instance.new('UICorner',o);c.CornerRadius=UDim.new(0,r)
end
function api.Attach(ref)
 if panels[ref.Gui]then return panels[ref.Gui]end
 local self={Connections={},Ref=ref};panels[ref.Gui]=self
 local gui,main,body=ref.Gui,ref.Main,ref.Body
 gui.IgnoreGuiInset=true;gui.DisplayOrder=window.Gui.DisplayOrder+10
 local UIS=game:GetService('UserInputService')
 local function connect(signal,fn)local c=Scope:Connect(signal,fn);self.Connections[#self.Connections+1]=c;return c end
 local function bind(o,property,key)window:_bind(o,property,key)end
 local function text(o,size,key)
  o.FontFace=font;o.TextSize=size;o.TextScaled=false;o.TextStrokeTransparency=1
  bind(o,'TextColor3',key or 'text')
 end
 local function surface(o,r,key,alpha)
  round(o,r);o.BorderSizePixel=0;bind(o,'BackgroundColor3',key or 'field');o.BackgroundTransparency=alpha or .3
 end
 local function button(o)
  surface(o,9,'field',.22);text(o,13);o.AutoButtonColor=false
  o.TextXAlignment=Enum.TextXAlignment.Center;o.TextYAlignment=Enum.TextYAlignment.Center
  connect(o.MouseEnter,function()window:_tween(o,{BackgroundTransparency=.18},.15)end)
  connect(o.MouseLeave,function()window:_tween(o,{BackgroundTransparency=.4},.18)end)
 end
 local function field(o)
  surface(o,9,'field',.22);text(o,14);o.TextXAlignment=Enum.TextXAlignment.Center;o.TextYAlignment=Enum.TextYAlignment.Center
  o.ClipsDescendants=true;bind(o,'PlaceholderColor3','muted')
  if not o:FindFirstChildOfClass('UIPadding')then local p=Instance.new('UIPadding',o);p.PaddingLeft=UDim.new(0,12);p.PaddingRight=UDim.new(0,12)end
 end
 main.Name='WinterSoulFruitWindow';main.Active=true;main.Draggable=false;main.ClipsDescendants=true;main.AnchorPoint=Vector2.zero
 surface(main,14,'shade',.02)
 local line=main:FindFirstChildOfClass('UIStroke')or Instance.new('UIStroke',main)
 bind(line,'Color','line');line.Transparency=.64;line.Thickness=1
 ref.Title.Text=ref.Kind=='storage'and 'Fruit storage'or 'Gacha simulator';text(ref.Title,15);ref.Title.FontFace=medium;ref.Title.TextTruncate=Enum.TextTruncate.AtEnd
 local snow=window:_icon(main,'snowflake',14,14,20)
 local subtitle=window:_text(main,'FruitSubtitle',ref.Kind=='storage'and 'Visual inventory'or 'Fruit previews',64,42,220,18,11,nil,'muted')
 ref.Close.Name='CloseFruitWindow';ref.Minimize.Name='MinimizeFruitWindow'
 button(ref.Close);button(ref.Minimize);ref.Close.TextTransparency=1;ref.Minimize.TextTransparency=1
 local closeIcon=window:_icon(ref.Close,'x',9,9,18)
 local minusIcon=window:_icon(ref.Minimize,'minus',9,9,18)
 local plusIcon=window:_text(ref.Minimize,'Expand','+',9,7,18,20,19,medium);plusIcon.TextXAlignment=Enum.TextXAlignment.Center;plusIcon.Visible=false
 field(ref.Search);ref.Search.TextXAlignment=Enum.TextXAlignment.Left;ref.Search.PlaceholderText='Search fruits'
 text(ref.Status,11,'muted');ref.Status.TextWrapped=true;ref.Status.TextYAlignment=Enum.TextYAlignment.Center
 ref.Scroll.ScrollBarThickness=3;ref.Scroll.ScrollBarImageTransparency=.4;ref.Scroll.ClipsDescendants=true
 ref.Scroll.ScrollingEnabled=true;ref.Scroll.Active=true;bind(ref.Scroll,'ScrollBarImageColor3','muted')
 local scaler=Instance.new('UIScale',main);scaler.Scale=1
 local handle=Instance.new('TextButton',main);handle.Name='FruitDragHandle';handle.Text='';handle.BackgroundTransparency=1;handle.AutoButtonColor=false;handle.Active=true
 handle.ZIndex=(main.ZIndex or 1)+3;ref.Close.ZIndex=(main.ZIndex or 1)+5;ref.Minimize.ZIndex=(main.ZIndex or 1)+5
 local drag
 connect(handle.InputBegan,function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
   drag={Input=input,Touch=input.UserInputType==Enum.UserInputType.Touch,Start=input.Position,Origin=main.Position}
  end
 end)
 connect(UIS.InputChanged,function(input)
  if not drag then return end
  if(drag.Touch and input==drag.Input)or(not drag.Touch and input.UserInputType==Enum.UserInputType.MouseMovement)then
   local delta=input.Position-drag.Start
   main.Position=UDim2.new(drag.Origin.X.Scale,drag.Origin.X.Offset+delta.X,drag.Origin.Y.Scale,drag.Origin.Y.Offset+delta.Y)
  end
 end)
 connect(UIS.InputEnded,function(input)if drag and(input==drag.Input or(not drag.Touch and input.UserInputType==Enum.UserInputType.MouseButton1))then drag=nil end end)
 connect(UIS.WindowFocusReleased,function()drag=nil end)
 connect(gui:GetPropertyChangedSignal('Enabled'),function()if not gui.Enabled then drag=nil end end)
 self.DragHandle=handle
 local rows={}
 if ref.Kind=='storage'then
  button(ref.Filter);field(ref.Amount);button(ref.Missing);button(ref.All);button(ref.Reset);ref.Help.Visible=false
  ref.List.Padding=UDim.new(0,10)
  for _,source in ipairs(ref.Rows)do
   local row={Root=source.Frame,Quantity=source.Qty,Info=source.Info}
   for _,child in ipairs(source.Frame:GetChildren())do
    if child:IsA('ImageLabel')then row.Icon=child
    elseif child:IsA('TextLabel')and child~=source.Info then row.Name=child
    elseif child:IsA('TextButton')then
     if child.Text=='-'then row.Minus=child elseif child.Text=='+'then row.Plus=child elseif child.Text=='R'then row.Reset=child end
    end
   end
   surface(row.Root,10,'card',.12);field(row.Quantity);text(row.Name,15);row.Name.FontFace=medium;text(row.Info,11,'muted')
   button(row.Minus);button(row.Plus);button(row.Reset);row.Reset.Text='Reset';row.Minus.Text='−'
   local border=row.Root:FindFirstChildOfClass('UIStroke');if border then border.Thickness=1;border.Transparency=.72 end
   local painting=false
   connect(row.Info:GetPropertyChangedSignal('TextColor3'),function()
    if painting then return end;painting=true
    row.Info.TextColor3=window.Palette[row.Info.Text:sub(1,4)=='Real'and 'accent'or 'muted'];painting=false
   end)
   rows[#rows+1]=row
  end
 else
  button(ref.Random);ref.Random.Text='Random'
  ref.Grid.CellPadding=U(12,12)
  for root,fruit in pairs(ref.Cards)do
   local card={Root=root,Fruit=fruit}
   for _,child in ipairs(root:GetChildren())do
    if child:IsA('ImageLabel')then card.Icon=child
    elseif child:IsA('TextLabel')then
     if child.Name=='Badge3D'then card.Badge=child elseif child.Text==fruit.Short then card.Name=child else card.Rarity=child end
    end
   end
   button(root);surface(root,10,'card',.12)
   local border=root:FindFirstChildOfClass('UIStroke');if border then border.Thickness=1;border.Transparency=.7 end
   text(card.Name,14);card.Name.FontFace=medium;card.Name.TextTruncate=Enum.TextTruncate.AtEnd
   text(card.Rarity,11,'muted');card.Rarity.TextColor3=ref.RarityColors[fruit.Rarity]
   surface(card.Badge,9,'field',.1);text(card.Badge,10);card.Badge.TextXAlignment=Enum.TextXAlignment.Center
   rows[#rows+1]=card
  end
 end
 self.Rows=rows
 local layingOut=false
 function self:Layout()
  if layingOut or not main.Parent then return end;layingOut=true
  local viewport=workspace.CurrentCamera.ViewportSize
  local inset=game:GetService('GuiService'):GetGuiInset()
  local top=math.max(12,inset.Y+8,(game:GetService('UserInputService').TouchEnabled and viewport.Y<520)and 48 or 0)
  local touch=game:GetService('UserInputService').TouchEnabled
  local width=math.max(240,math.min(touch and math.min(288,viewport.X*.84)or 320,viewport.X-24))
  local height=math.max(220,math.min(touch and(viewport.Y<520 and 280 or math.min(380,viewport.Y*.62))or 430,viewport.Y-top-20))
  local headerHeight=44
  local minimized=not body.Visible;local h=minimized and headerHeight or height
  if touch and self.Viewport~=viewport then self.Placed=false end;self.Viewport=viewport
  local x=self.Placed and(main.Position.X.Scale*viewport.X+main.Position.X.Offset)or(viewport.X-width)/2
  local y=self.Placed and(main.Position.Y.Scale*viewport.Y+main.Position.Y.Offset)or(touch and top+8 or math.max(top,(viewport.Y-height)/2))
  main.Size=U(width,h);main.Position=U(math.clamp(x,8,math.max(8,viewport.X-width-8)),math.clamp(y,top,math.max(top,viewport.Y-h-8)))
  self.Placed=true;self.Width=width;self.Height=h
  if self.LastWidth==width and self.LastHeight==height and self.LastMinimized==minimized then layingOut=false;return end
  self.LastWidth=width;self.LastHeight=height;self.LastMinimized=minimized
  rect(handle,0,0,width-82,headerHeight)
  rect(ref.Title,42,4,width-134,headerHeight-8);subtitle.Visible=false;ref.Title.Active=true
  rect(ref.Close,width-40,6,30,30);rect(ref.Minimize,width-76,6,30,30)
  minusIcon.Visible=not minimized;plusIcon.Visible=minimized
  rect(body,0,headerHeight+2,width,height-headerHeight-2)
  local narrow=width<460
  rect(ref.Search,20,10,width-(ref.Kind=='storage'and 170 or 154),40)
  local start=66
  if ref.Kind=='storage'then
   rect(ref.Filter,width-138,10,118,40)
   rect(ref.Amount,20,66,54,38);rect(ref.Missing,84,66,120,38)
   local actionWidth=(width-52)/2
   rect(ref.All,narrow and 20 or 214,narrow and 114 or 66,narrow and actionWidth or 94,38)
   rect(ref.Reset,narrow and 32+actionWidth or 318,narrow and 114 or 66,narrow and actionWidth or 94,38)
   start=narrow and 166 or 118
   if narrow and height<370 then
    local bw=(width-98)/3
    rect(ref.Amount,20,58,40,30);rect(ref.Missing,66,58,bw,30)
    rect(ref.All,72+bw,58,bw,30);rect(ref.Reset,78+bw*2,58,bw,30)
    start=100
   end
   local cardWidth=width-44
   for _,row in ipairs(rows)do
    row.Root.Size=UDim2.new(1,-4,0,narrow and 90 or 72)
    rect(row.Icon,14,12,44,44)
    rect(row.Name,72,9,narrow and cardWidth-90 or cardWidth-294,24)
    rect(row.Info,72,34,narrow and cardWidth-90 or cardWidth-294,18)
    local x=narrow and 14 or cardWidth-212;local y=narrow and 54 or 18
    if narrow and cardWidth<220 then
     local available=cardWidth-28;local gap=6;local buttonWidth=32;local quantityWidth=42
     rect(row.Minus,x,y,buttonWidth,34);rect(row.Quantity,x+buttonWidth+gap,y,quantityWidth,34)
     rect(row.Plus,x+buttonWidth+quantityWidth+gap*2,y,buttonWidth,34)
     rect(row.Reset,x+buttonWidth*2+quantityWidth+gap*3,y,available-buttonWidth*2-quantityWidth-gap*3,34)
    else
     rect(row.Minus,x,y,34,34);rect(row.Quantity,x+42,y,52,34);rect(row.Plus,x+102,y,34,34);rect(row.Reset,x+144,y,54,34)
    end
   end
  else
   rect(ref.Random,width-122,10,102,40)
   local available=width-40;local columns=math.max(2,math.floor((available+12)/132));local cell=(available-12*(columns-1))/columns
   ref.Grid.CellSize=U(cell,132)
   for _,card in ipairs(rows)do
    local iconSize=60
    rect(card.Icon,(cell-iconSize)/2,12,iconSize,iconSize);rect(card.Name,10,80,cell-20,22);rect(card.Rarity,10,105,cell-20,18)
    rect(card.Badge,cell-38,10,28,18)
   end
  end
  rect(ref.Scroll,20,start,width-40,math.max(44,height-headerHeight-2-start-50))
  rect(ref.Status,20,height-headerHeight-2-44,width-40,38)
  layingOut=false
 end
 function self:Show()
  self:Layout()
  if window.ReducedMotion then scaler.Scale=1;return end
  scaler.Scale=.975;window:_tween(scaler,{Scale=1},.24)
 end
 connect(main:GetPropertyChangedSignal('Size'),function()self:Layout()end)
 connect(main:GetPropertyChangedSignal('Position'),function()self:Layout()end)
 connect(body:GetPropertyChangedSignal('Visible'),function()self:Layout()end)
 connect(workspace.CurrentCamera:GetPropertyChangedSignal('ViewportSize'),function()self:Layout()end)
 connect(gui.Destroying,function()
  for _,c in ipairs(self.Connections)do c:Disconnect()end
  for i=#window.Bindings,1,-1 do
   local binding=window.Bindings[i];local object=binding.o
   if not object.Parent or object:IsDescendantOf(gui)then
    local tween=window.Tweens[object];if tween then tween:Cancel();window.Tweens[object]=nil;window.TweenGoals[object]=nil end
    table.remove(window.Bindings,i)
   end
  end
  panels[gui]=nil
 end)
 self:Show();return self
end
function api.Destroy()for _,panel in pairs(panels)do for _,c in ipairs(panel.Connections)do c:Disconnect()end end;table.clear(panels)end
return api
