-- Client-only fruit props, temporary storage display and gacha previews.
-- No inventory/eating/purchase remote is called and no ability scripts are retained.
local Players=game:GetService('Players')
local RS=game:GetService('ReplicatedStorage')
local Workspace=game:GetService('Workspace')
local player=Players.LocalPlayer
local api={}
local fruits,byName,byFull={},{},{}
local originals,overrides,templates={},{},{}
local scanned,scanBusy,modelsIndexed=false,false,false
local modelSources={}
local held,heldFruit,handJoint,eating
local activeRoll
local dead=false
local IRS
local maintaining=false
local rarityNames={'Common','Uncommon','Rare','Legendary','Mythical','Premium'}
local rarityColors={Color3.fromRGB(177,183,190),Color3.fromRGB(109,180,235),Color3.fromRGB(171,147,226),Color3.fromRGB(227,148,209),Color3.fromRGB(239,124,137),Color3.fromRGB(232,202,132)}
local fallback={
 {'Rocket',0},{'Spin',0},{'Blade',0},{'Spring',0},{'Bomb',0},{'Smoke',0},{'Spike',0},
 {'Flame',1},{'Ice',1},{'Sand',1},{'Dark',1},{'Eagle',1},{'Diamond',1},
 {'Light',2},{'Rubber',2},{'Ghost',2},{'Magma',2},
 {'Quake',3},{'Buddha',3},{'Love',3},{'Creation',3},{'Spider',3},{'Sound',3},{'Phoenix',3},
 {'Portal',3},{'Lightning',3},{'Pain',3},{'Blizzard',3},
 {'Gravity',4},{'Mammoth',4},{'T-Rex',4},{'Dough',4},{'Shadow',4},{'Venom',4},{'Gas',4},
 {'Spirit',4},{'Tiger',4},{'Yeti',4},{'Magnet',4},{'Kitsune',4},{'Control',4},{'Dragon',4},
}
local function color(f)return rarityColors[math.clamp(f.Rarity+1,1,#rarityColors)]end
local function new(class,parent,props)
 local object=Instance.new(class)
 for key,value in pairs(props or {})do object[key]=value end
 object.Parent=parent;return object
end
local function own(object)
 Scope.Objects[object]=true
 object.Destroying:Once(function()Scope.Objects[object]=nil end)
 return object
end
local function tw(object,seconds,props,style,direction)
 local tween=Scope.TweenService:Create(object,TweenInfo.new(seconds,style or Enum.EasingStyle.Quint,direction or Enum.EasingDirection.Out),props)
 tween:Play();return tween
end
local function tell(text)if Notify then Notify('Fruits',text)end end
local function shortName(full)
 local half=(#full-1)/2
 if half==math.floor(half)and full:sub(1,half)==full:sub(half+2)then return full:sub(1,half)end
 return full:gsub(' Fruit$','')
end
local function addFruit(f)
 byFull[f.Full]=f;byName[f.Name:lower()]=f
end
for _,v in ipairs(fallback)do addFruit({Full=v[1]..'-'..v[1],Name=v[1],Rarity=v[2]})end
local function scanCatalog()
 if scanned then return end
 assert(not scanBusy,'Fruit catalog is loading. Try again in a moment.')
 scanBusy=true
 local module=RS:FindFirstChild('ItemConfig')
 if module then
  local ok,IC=pcall(require,module)
  if ok then
   for id=1,3000 do
    if dead then scanBusy=false;return end
    local matched,result=pcall(IC.match,id)
    if matched and result then
     pcall(function()
      if result:isErr()then return end
      local entry=result:unwrap();local index=entry.Index
      local tags=entry.Inventory and entry.Inventory.Tags or {}
      if not index or index.IdType~='PhysicalMoveset'or table.find(tags,'HasInvisibleTile')then return end
      local full=index.StorageKey;if type(full)~='string'then return end
      local f=byFull[full]or {Full=full,Name=shortName(full),Rarity=0}
      local r=entry.Quality and entry.Quality.Rarity
      if type(r)=='table'then r=r.Value or r.Name end
      if type(r)=='string'then r=(table.find(rarityNames,r)or 1)-1 end
      f.Rarity=math.clamp(tonumber(r)or f.Rarity,0,5)
      f.Id=index.ItemId;f.Label=index.DebugLabel
      f.Sprite=entry.Display and entry.Display.Sprite
      f.Description=entry.Display and entry.Display.Description or ''
      addFruit(f)
     end)
    end
    -- One bounded scan on first use; no idle catalog polling.
    if id%150==0 then task.wait()end
   end
  end
 end
 table.clear(fruits)
 for _,f in pairs(byFull)do fruits[#fruits+1]=f end
 table.sort(fruits,function(a,b)if a.Rarity~=b.Rarity then return a.Rarity>b.Rarity end;return a.Name<b.Name end)
 scanned=true;scanBusy=false
end
local function fruit(name)
 scanCatalog();assert(not dead,'Fruit visuals have been destroyed.')
 return assert(byName[tostring(name):lower()]or byFull[name],'Choose an available fruit.')
end
function api.GetFruits()scanCatalog();return fruits end
local function storage()
 if not IRS then IRS=require(assert(RS:FindFirstChild('ItemReplicationService'),'The game fruit inventory is not available.'))end
 return IRS
end
local function read(id)return storage():ReadItem('Quantity',id,nil)end
local function isShown(current,n)return current==n or(current==nil and n==0)end
local function maintain()
 if maintaining or dead or next(overrides)==nil then return end
 maintaining=true
 local function tick()
  if dead then maintaining=false;return end
  for id,n in pairs(overrides)do
   pcall(function()
    local current=read(id)
    if not isShown(current,n)then
     originals[id].Value=current
     storage():WriteTempItem('Quantity',id,nil,n>0 and n or nil)
    end
   end)
  end
  if next(overrides)then task.delay(1,tick)else maintaining=false end
 end
 task.delay(1,tick)
end
local function setQuantity(f,n)
 assert(f.Id,'This fruit has no physical inventory entry in this game version.')
 local current=read(f.Id)
 if not originals[f.Id]then originals[f.Id]={Value=current}
 elseif current~=overrides[f.Id]and not(current==nil and overrides[f.Id]==0)then originals[f.Id].Value=current end
 overrides[f.Id]=n
 storage():WriteTempItem('Quantity',f.Id,nil,n>0 and n or nil)
 if n==0 and originals[f.Id].Value==nil then overrides[f.Id]=nil;originals[f.Id]=nil end
 maintain()
end
function api.SetQuantity(name,n,silent)
 local f=fruit(name);n=math.max(0,math.floor(tonumber(n)or 1))
 setQuantity(f,n);if not silent then tell(f.Name..' · '..n..' shown in storage (visual only).')end
end
function api.GetState(name)
 local f=fruit(name)
 if not f.Id then return {Quantity=0,Real=0,Modified=false,Supported=false}end
 local current=read(f.Id);local original=originals[f.Id];local n=overrides[f.Id]
 local real=current
 if original and isShown(current,n)then real=original.Value end
 return {Quantity=n~=nil and n or(tonumber(current)or 0),Real=tonumber(real)or 0,Modified=n~=nil,Supported=true}
end
function api.Adjust(name,delta)
 local state=api.GetState(name);api.SetQuantity(name,state.Quantity+delta,true)
end
function api.ResetOne(name)
 local f=fruit(name);local original=f.Id and originals[f.Id]
 if not original then return end
 local current=read(f.Id)
 if isShown(current,overrides[f.Id])then storage():WriteTempItem('Quantity',f.Id,nil,original.Value)end
 originals[f.Id]=nil;overrides[f.Id]=nil
end
function api.AddAll(n)
 scanCatalog();n=math.max(0,math.floor(tonumber(n)or 1));local count=0
 for _,f in ipairs(fruits)do if f.Id then local state=api.GetState(f.Name);setQuantity(f,state.Quantity+n);count+=1 end end
 return count
end
function api.AddMissing(n)
 scanCatalog();n=math.max(1,math.floor(tonumber(n)or 1))
 for _,f in ipairs(fruits)do if f.Id then
  if api.GetState(f.Name).Real<=0 then setQuantity(f,n)end
 end end
 tell('Missing fruits added to the local storage display.')
end
-- Reset uses the latest read-back if a server update has replaced our temporary value.
local function restoreStorage()
 for id,original in pairs(originals)do
  pcall(function()
   local current=read(id);local shown=overrides[id]
   if current==shown or(current==nil and shown==0)then storage():WriteTempItem('Quantity',id,nil,original.Value)end
  end)
 end
 table.clear(originals);table.clear(overrides)
end
local function identify(instance)
 if instance:GetAttribute('WinterSoulVisualFruit')then return end
 local full=instance:GetAttribute('OriginalName')
 if type(full)=='string'and byFull[full]then return full end
 local name=instance.Name:gsub(' Fruit$',''):gsub(' %[%d+%]$','')
 if byFull[name]then return name end
 local f=byName[name:lower()];return f and f.Full
end
local function register(source)
 local full=identify(source)
 if full and(not modelSources[full]or not modelSources[full].Parent)and(source:IsA('Tool')or source:IsA('Model')or source:IsA('BasePart'))then
  if source:IsA('BasePart')or source:FindFirstChildWhichIsA('BasePart',true)then modelSources[full]=source end
 end
end
local function scanLiveModels()
 for _,p in ipairs(Players:GetPlayers())do
  for _,container in pairs({p:FindFirstChild('Backpack'),p.Character})do
   for _,source in ipairs(container:GetChildren())do register(source)end
  end
 end
 for _,source in ipairs(Workspace:GetChildren())do register(source)end
 local pg=player:FindFirstChild('PlayerGui');local holder=pg and pg:FindFirstChild('__ReplicatedSpinnerInstances')
 if holder then for _,source in ipairs(holder:GetChildren())do register(source)end end
end
local function indexModels()
 scanLiveModels()
 if modelsIndexed then return end
 modelsIndexed=true
 -- Index existing game assets once. Clone only the selected model, never entire folders.
 local nodes=RS:GetDescendants()
 for i,source in ipairs(nodes)do
  register(source)
  if i%750==0 then task.wait();if dead then return end end
 end
end
function api.RefreshModels()scanCatalog();indexModels()end
function api.HasModel(name)
 local f=fruit(name);local source=modelSources[f.Full]
 return f.Id~=nil and(templates[f.Full]~=nil or(source~=nil and source.Parent~=nil))
end
local function strip(source)
 for _,d in ipairs(source:GetDescendants())do
  if d:IsA('LuaSourceContainer')or d:IsA('BaseRemoteEvent')or d:IsA('RemoteEvent')or d:IsA('RemoteFunction')or d:IsA('BindableEvent')or d:IsA('BindableFunction')or d:IsA('ProximityPrompt')or d:IsA('ClickDetector')or d:IsA('Sound')or d:IsA('JointInstance')or d:IsA('Constraint')or d:IsA('BodyMover')then d:Destroy()end
 end
end
local function cloneTemplate(f)
 if templates[f.Full]then return templates[f.Full]:Clone(),true end
 indexModels()
 local source=modelSources[f.Full]
 if source and source.Parent then
  local before=source.Archivable
  local ok,copy=pcall(function()source.Archivable=true;return source:Clone()end)
  source.Archivable=before
  if ok and copy then
   strip(copy)
   -- Keep only a fruit visual; accessory/body pieces must not enter the held prop.
   local core=copy:FindFirstChild('Fruit',true)
   if core and core:IsA('Model')then local isolated=core:Clone();copy:Destroy();copy=isolated end
   templates[f.Full]=own(copy)
   return copy:Clone(),true
  end
 end
 -- A named local prop is available even if this fruit's 3D asset has not replicated.
 local model=new('Model',nil,{Name=f.Name})
 local body=new('Part',model,{Name='Fruit',Shape=Enum.PartType.Ball,Size=Vector3.new(1.3,1.35,1.3),Color=color(f),Material=Enum.Material.SmoothPlastic,CFrame=CFrame.new()})
 new('Part',model,{Name='Stem',Shape=Enum.PartType.Cylinder,Size=Vector3.new(.48,.12,.12),Color=Color3.fromRGB(111,143,117),CFrame=CFrame.new(0,.76,0)*CFrame.Angles(0,0,math.rad(72))})
 model.PrimaryPart=body
 return model,false
end
local function visualModel(f)
 local source,original=cloneTemplate(f)
 local model=own(new('Model',nil,{Name=f.Name..' visual'}))
 local parts={}
 if source:IsA('BasePart')then source.Parent=model;parts={source}
 else
  for _,d in ipairs(source:GetDescendants())do if d:IsA('BasePart')then parts[#parts+1]=d end end
  -- Preserve mesh/surface children while discarding the original Tool container.
  for _,p in ipairs(parts)do p.Parent=model end
  source:Destroy()
 end
 assert(#parts>0,'The replicated fruit model has no visible parts.')
 for _,p in ipairs(parts)do p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true end
 model.PrimaryPart=parts[1]
 model:PivotTo(CFrame.new())
 local _,size=model:GetBoundingBox()
 local longest=math.max(size.X,size.Y,size.Z)
 if longest>0 then model:ScaleTo(model:GetScale()*1.7/longest)end
 model:SetAttribute('WinterSoulVisualFruit',true)
 return model,original
end
local function clearHeld()
 eating=nil
 if held then held:Destroy()end
 held,heldFruit,handJoint=nil,nil,nil
end
function api.Equip(name)
 local f=fruit(name)
 local character=assert(player.Character,'Wait for your character to spawn.')
 local hand=character:FindFirstChild('RightHand')or character:FindFirstChild('Right Arm')
 assert(hand and hand:IsA('BasePart'),'The character hand is not ready.')
 local model,original=visualModel(f)
 clearHeld()
 local tool=own(new('Tool',nil,{Name=f.Name..' Fruit',ToolTip='Winter Soul · visual only',RequiresHandle=false,CanBeDropped=false}))
 tool:SetAttribute('WinterSoulVisualFruit',true)
 model.Parent=tool
 local handle=model.PrimaryPart;model:PivotTo(hand.CFrame*CFrame.new(0,-.7,-.35))
 for _,part in ipairs(model:GetChildren())do if part:IsA('BasePart')then
  part.Anchored=false
  if part~=handle then new('WeldConstraint',handle,{Part0=handle,Part1=part})end
 end end
 local joint=new('Weld',handle,{Name='VisualGrip',Part0=hand,Part1=handle,C0=hand.CFrame:ToObjectSpace(handle.CFrame),C1=CFrame.new()})
 held,heldFruit,handJoint=tool,f,joint
 -- This is a new, script-free local tool. Its name is never attached to a real fruit tool.
 tool.Parent=player:FindFirstChild('Backpack')or character
 tool.Parent=character
 Scope:Connect(tool.Activated,function()if held==tool then local ok,err=pcall(api.Eat);if not ok then tell(tostring(err))end end end)
 Scope:Connect(tool.Unequipped,function()if held==tool then clearHeld()end end)
 tell(f.Name..' equipped · tap to eat (visual only).'..(original and ''or' Replicated model unavailable; using a local prop.'))
 return tool
end
function api.Eat()
 assert(held and held.Parent==player.Character and handJoint,'Equip a visual fruit first.')
 if eating then return false end
 local tool,f,joint=held,heldFruit,handJoint
 local character=player.Character;local head=character and character:FindFirstChild('Head')
 assert(head and joint.Part0,'Wait for your character to finish spawning.')
 local token={};eating=token
 local function valid()return not dead and held==tool and eating==token and tool.Parent==player.Character and joint.Parent end
 local origin=joint.C0
 local mouth=joint.Part0.CFrame:ToObjectSpace(head.CFrame*CFrame.new(.05,-.35,-.65))
 -- A local grip tween supplies a reliable bite pose without loading an arbitrary animation ID.
 tw(joint,.4,{C0=mouth})
 task.delay(.5,function()
  if not valid()then return end
  tw(joint,.13,{C0=mouth*CFrame.Angles(.12,0,.08)})
 end)
 task.delay(.83,function()
  if not valid()then return end
  for _,d in ipairs(tool:GetDescendants())do if d:IsA('BasePart')then tw(d,.24,{Transparency=1})end end
  tw(joint,.3,{C0=origin})
 end)
 task.delay(1.2,function()
  if not valid()then return end
  if f.Id and overrides[f.Id]then
   local ok=pcall(setQuantity,f,math.max(0,overrides[f.Id]-1));if not ok then tell('The storage display could not be updated.')end
  end
  clearHeld();tell(f.Name..' eaten visually. Your real fruit and abilities are unchanged.')
 end)
 return true
end
local function icon(image,f)
 if f.Sprite then pcall(function()image.Image=f.Sprite.Image;image.ImageRectOffset=f.Sprite.ImageRectOffset;image.ImageRectSize=f.Sprite.ImageRectSize end)end
end
local spriteModules
function api.ApplyIcon(image,name)
 local f=fruit(name)
 if f.Sprite then icon(image,f);return end
 if spriteModules==nil then
  local ok,sheets,util=pcall(function()return require(RS.Spritesheets),require(RS.Modules.Asset.ImageUtil)end)
  spriteModules=ok and {Sheets=sheets,Util=util}or false
 end
 if spriteModules then pcall(function()
  local sprite=spriteModules.Sheets.match(f.Full..'1'):asNullable()
  if sprite then spriteModules.Util.applySprite(spriteModules.Util.getImageFromSprite(sprite),{Icon=image})end
 end)end
end
local function text(parent,name,value,size,position,height,tint)
 return new('TextLabel',parent,{Name=name,Text=value,Font=Enum.Font.GothamMedium,TextSize=size,TextColor3=tint or Color3.fromRGB(242,242,244),TextWrapped=true,BackgroundTransparency=1,Size=UDim2.new(1,-40,0,height),Position=position,AnchorPoint=Vector2.new(.5,0)})
end
local function round(parent,radius)new('UICorner',parent,{CornerRadius=UDim.new(0,radius)})end
local function closeRoll()
 local roll=activeRoll;if not roll then return end
 activeRoll=nil
 if roll.NativeClose then pcall(roll.NativeClose)end
 for _,c in ipairs(roll.Connections)do c:Disconnect()end
 for _,t in ipairs(roll.Tweens)do t:Cancel()end
 if roll.Stage then roll.Stage()end
 if roll.Gui then roll.Gui:Destroy()end
end
function api.CloseRoll()closeRoll()end
local function fallbackRoll(f,revealOnly)
 local pg=assert(player:FindFirstChild('PlayerGui'),'Player UI is not ready.')
 local roll={Connections={},Tweens={}};activeRoll=roll
 local gui=new('ScreenGui',pg,{Name='WinterSoulFruitRoll',ResetOnSpawn=false,IgnoreGuiInset=false,DisplayOrder=180});roll.Gui=gui
 local backdrop=new('TextButton',gui,{Name='Backdrop',Text='',AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(10,12,17),BackgroundTransparency=1})
 local center=new('Frame',backdrop,{Name='RollStage',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(700,520),BackgroundTransparency=1})
 local scale=new('UIScale',center,{Scale=1})
 local camera=Workspace.CurrentCamera
 local function fit()local v=camera.ViewportSize;scale.Scale=math.min(1,(v.X-24)/700,(v.Y-24)/520)end
 fit();roll.Connections[#roll.Connections+1]=Scope:Connect(camera:GetPropertyChangedSignal('ViewportSize'),fit)
 local panel=new('Frame',center,{Name='Reel',Size=UDim2.fromOffset(660,210),Position=UDim2.fromOffset(20,140),BackgroundColor3=Color3.fromRGB(29,31,38),BackgroundTransparency=.1,ClipsDescendants=true});round(panel,24)
 new('UIStroke',panel,{Color=Color3.fromRGB(214,218,228),Transparency=.78,Thickness=1})
 local ribbon=new('Frame',panel,{Name='FruitRibbon',Size=UDim2.fromOffset(26*132,210),BackgroundTransparency=1})
 local heading=text(center,'Heading','FRUIT GACHA',13,UDim2.new(.5,0,0,83),32)
 text(center,'LocalPreview','Visual preview',12,UDim2.new(.5,0,0,42),25,Color3.fromRGB(171,178,191))
 local winner=23
 panel.Visible=not revealOnly
 for i=1,(revealOnly and 0 or 26)do
  local choice=i==winner and f or fruits[math.random(1,#fruits)]
  local card=new('Frame',ribbon,{Name='FruitCard',Position=UDim2.fromOffset((i-1)*132+8,16),Size=UDim2.fromOffset(116,176),BackgroundColor3=color(choice),BackgroundTransparency=.91});round(card,17)
  local image=new('ImageLabel',card,{Name='FruitIcon',Position=UDim2.fromOffset(14,18),Size=UDim2.fromOffset(88,96),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit});api.ApplyIcon(image,choice.Name)
  text(card,'Name',choice.Name,13,UDim2.new(.5,0,0,121),40,color(choice))
 end
 local marker=new('Frame',panel,{Name='WinnerMarker',Position=UDim2.new(.5,-1,0,10),Size=UDim2.new(0,2,1,-20),BackgroundColor3=Color3.fromRGB(236,239,245),BackgroundTransparency=.12});round(marker,1)
 local close=new('TextButton',center,{Name='Close',Text='Cancel',Font=Enum.Font.GothamMedium,TextSize=14,TextColor3=Color3.fromRGB(224,228,236),BackgroundColor3=Color3.fromRGB(47,51,61),Size=UDim2.fromOffset(110,38),Position=UDim2.new(.5,-55,1,-50)});round(close,19)
 roll.Connections[#roll.Connections+1]=Scope:Connect(close.Activated,closeRoll)
 roll.Tweens[#roll.Tweens+1]=tw(backdrop,.25,{BackgroundTransparency=.17})
 local duration=revealOnly and 0 or(WinterSoulWindow and WinterSoulWindow.ReducedMotion and .1 or 3.2)
 roll.Tweens[#roll.Tweens+1]=tw(ribbon,duration,{Position=UDim2.fromOffset(330-((winner-1)*132+66),0)},Enum.EasingStyle.Quint)
 task.delay(duration+.1,function()
  if activeRoll~=roll then return end
  panel.Visible=false;heading.Text='YOU GOT'
  pcall(function()require(RS.Controllers.UI.Spinner.SpinnerUtil).playSound('Blox_UnboxingReveal_01')end)
  if f.Rarity>=3 then pcall(function()
   local v=camera.ViewportSize
   require(RS.Controllers.UI.Spinner.Components.Confetti)().spawnAt(Vector2.new(v.X/2,v.Y/2),{CONFETTI_COUNT=f.Rarity>=4 and 60 or 30,CONFETTI_LIFETIME=10,CONFETTI_AIR_DRAG=.7,CONFETTI_GRAVITY=Vector2.new(0,600)})
  end)end
  local reveal=new('Frame',center,{Name='FruitReveal',Size=UDim2.fromOffset(660,290),Position=UDim2.fromOffset(20,105),BackgroundTransparency=1})
  local view=new('ViewportFrame',reveal,{Name='FruitModel',Size=UDim2.fromOffset(300,205),Position=UDim2.fromOffset(180,-5),BackgroundTransparency=1,Ambient=Color3.fromRGB(214,218,230),LightColor=Color3.new(1,1,1),LightDirection=Vector3.new(-1,-1,-1)})
  local model,original=visualModel(f)
  if activeRoll~=roll then model:Destroy();return end
  if original then
   model.Parent=new('WorldModel',view)
   local _,size=model:GetBoundingBox();local distance=math.max(size.X,size.Y,size.Z)*2.1
   local cam=new('Camera',view,{CFrame=CFrame.lookAt(Vector3.new(distance*.65,distance*.35,distance),Vector3.zero),FieldOfView=35});view.CurrentCamera=cam
  else
   model:Destroy();view.Visible=false
   local image=new('ImageLabel',reveal,{Name='FruitSprite',Size=UDim2.fromOffset(205,205),Position=UDim2.fromOffset(227,-5),BackgroundTransparency=1,ScaleType=Enum.ScaleType.Fit})
   api.ApplyIcon(image,f.Name)
  end
  text(reveal,'FruitName',f.Name..' Fruit',30,UDim2.new(.5,0,0,208),45)
  text(reveal,'Rarity',rarityNames[f.Rarity+1],14,UDim2.new(.5,0,0,258),26,color(f))
  text(center,'FruitDescription',f.Description or '',12,UDim2.new(.5,0,0,390),28,Color3.fromRGB(192,198,208))
  local entry=new('UIScale',reveal,{Scale=.86})
  roll.Tweens[#roll.Tweens+1]=tw(entry,.45,{Scale=1},Enum.EasingStyle.Back)
  close.Text='Done'
  local equip=new('TextButton',center,{Name='Equip',Text='Equip visual fruit',Font=Enum.Font.GothamMedium,TextSize=14,TextColor3=Color3.fromRGB(20,23,29),BackgroundColor3=Color3.fromRGB(227,231,239),Size=UDim2.fromOffset(180,38),Position=UDim2.new(.5,-90,1,-98)});round(equip,19)
  roll.Connections[#roll.Connections+1]=Scope:Connect(equip.Activated,function()local ok,err=pcall(api.Equip,f.Name);if ok then closeRoll()else tell(tostring(err))end end)
  task.delay(12,function()if activeRoll==roll then closeRoll()end end)
 end)
end
local function makeItem(f,winner)
 return {StorageName=f.Full,ImageName=f.Full..'1',DisplayName=f.Name,Rarity=rarityNames[f.Rarity+1],ItemType='PhysicalMoveset',ItemId=f.Id,Attributes=winner and f.Rarity>=3 and {['Particles.Celebration']=true}or {}}
end
local function stageNativeModel(f)
 if not f.Id or not f.Label then return end
 local pg=player:FindFirstChild('PlayerGui');if not pg then return end
 local holder=pg:FindFirstChild('__ReplicatedSpinnerInstances')
 if not holder then holder=new('Folder',pg,{Name='__ReplicatedSpinnerInstances'})end
 -- Never replace an original model belonging to a real roll.
 if holder:FindFirstChild(f.Label)then return function()end end
 local model,original=visualModel(f)
 if not original then
  model:Destroy()
  if #holder:GetChildren()==0 and holder:GetAttribute('WinterSoulOwned')then holder:Destroy()end
  return
 end
 model.Name=f.Label;model:SetAttribute('ItemId',f.Id);model:SetAttribute('OriginalName',f.Full);model:SetAttribute('GachaVisualFake',true)
 local _,size=model:GetBoundingBox();model:SetAttribute('__Size',size);model.Parent=holder
 return function()model:Destroy();if #holder:GetChildren()==0 and holder:GetAttribute('WinterSoulOwned')then holder:Destroy()end end
end
local function nativeRoll(f)
 if type(getconnections)~='function'and type(firesignal)~='function'then return false end
 local ok,Spinner,Net=pcall(function()
  return require(RS.Controllers.UI.Spinner),require(RS.Modules.Net)
 end)
 if not ok then return false end
 if Spinner:IsOpen()then error('Close the current game spinner before previewing a roll.')end
 local stage=stageNativeModel(f)
 local found,re=pcall(function()return Net:RemoteEvent('SpinGacha')end)
 if not found then if stage then stage()end;return false end
 local callback
 local connectionsOk,connections=pcall(function()return getconnections(re.OnClientEvent)end)
 if connectionsOk then for _,c in ipairs(connections)do if type(c.Function)=='function'then callback=c.Function;break end end end
 if not callback and type(firesignal)=='function'then callback=function(data)firesignal(re.OnClientEvent,data)end end
 if not callback then if stage then stage()end;return false end
 local raffle={};for _,entry in ipairs(fruits)do raffle[#raffle+1]=makeItem(entry,false)end
 local roll={Connections={},Tweens={},Stage=stage,NativeOpen=true};activeRoll=roll
 roll.NativeClose=function()if roll.NativeOpen and Spinner:IsOpen()then Spinner:Close()end end
 local onClose=Spinner.OnClose(function()
  if activeRoll~=roll then return end
  roll.NativeOpen=false
  if not stage then closeRoll();fallbackRoll(f,true);return end
  -- The native controller owns its reveal. Keep its staged model until that reveal finishes.
  task.delay(15,function()if activeRoll==roll then closeRoll()end end)
 end)
 if onClose then roll.Connections[#roll.Connections+1]=onClose end
 task.spawn(function()
  local setIdentity=setthreadidentity or set_thread_identity or setidentity
  local getIdentity=getthreadidentity or get_thread_identity or getidentity
  local identityOk,before=false,nil
  if getIdentity then identityOk,before=pcall(getIdentity)end
  if setIdentity then pcall(setIdentity,2)end
  local success=pcall(callback,{BoxName='ZiolesGacha',Winners={makeItem(f,true)},RaffleData=raffle})
  if setIdentity and identityOk and before then pcall(setIdentity,before)end
  if not success and activeRoll==roll then closeRoll();fallbackRoll(f)end
 end)
 task.delay(35,function()if activeRoll==roll then closeRoll()end end)
 tell(f.Name..' · native gacha preview (visual only).')
 return true
end
function api.Roll(name)
 local f=fruit(name)
 assert(not activeRoll,'Finish or close the current fruit preview first.')
 local ok,result=pcall(nativeRoll,f)
 if not ok then closeRoll();error(result,0)end
 if not result then fallbackRoll(f)end
end
function api.RollRandom()scanCatalog();return api.Roll(fruits[math.random(1,#fruits)].Name)end
function api.ResetStorage()restoreStorage()end
function api.ResetAll()closeRoll();clearHeld();restoreStorage()end
function api.Destroy()
 if dead then return end
 dead=true;api.ResetAll()
 for _,model in pairs(templates)do model:Destroy()end
 table.clear(templates);table.clear(modelSources)
end
Scope:Connect(player.CharacterRemoving,function()clearHeld()end)
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
