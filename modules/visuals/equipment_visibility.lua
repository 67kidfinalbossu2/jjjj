-- Local presentation only: no Tool, weld, grip, or combat state is removed.
local player=game:GetService('Players').LocalPlayer
local api={};local enabled={};local records={};local links={};local bagLinks={}
local aliases={Fruit='Blox Fruit',Melee='Melee',Sword='Sword',Gun='Gun'}
local names={};local changing=false;local char
local function normalize(s)return tostring(s):lower():gsub('[^%w]','')end
local function category(o)
 local tip=o:IsA('Tool')and o.ToolTip or(o:GetAttribute('WeaponType')or o:GetAttribute('ItemType'))
 for name,value in pairs(aliases)do if tip==value then return name end end
 return names[normalize(o.Name)]
end
local function hidden(o)
 local parent=o
 while parent and parent~=char do
  local cat=category(parent)
  if cat and enabled[cat]then return true end
  parent=parent.Parent
 end
 return false
end
local function release(o,record)
 if record.Link then record.Link:Disconnect()end
 changing=true;pcall(function()o[record.Property]=record.Before end);changing=false
 records[o]=nil
end
local function apply(o)
 local hide=hidden(o);local r=records[o]
 if not hide then if r then release(o,r)end;return end
 if r then return end
 local property,value
 if o:IsA('BasePart')then property,value='LocalTransparencyModifier',1
 elseif o:IsA('Decal')or o:IsA('Texture')then property,value='Transparency',1
 elseif o:IsA('ParticleEmitter')or o:IsA('Trail')or o:IsA('Beam')then property,value='Enabled',false end
 if not property then return end
 r={Property=property,Before=o[property]};records[o]=r
 r.Link=Scope:Connect(o:GetPropertyChangedSignal(property),function()
  if changing or not records[o]then return end
  r.Before=o[property];changing=true;o[property]=value;changing=false
 end)
 changing=true;o[property]=value;changing=false
end
local function refresh()
 names={}
 for _,container in ipairs({player.Character,player:FindFirstChildOfClass('Backpack')})do
  if container then for _,tool in ipairs(container:GetChildren())do
   if tool:IsA('Tool')then local cat=category(tool);if cat then
    local n=normalize(tool.Name);names[n]=cat;names[n..'model']=cat;names[n..'accessory']=cat;names[n..'back']=cat
   end end
  end end
 end
 for o,r in pairs(table.clone(records))do if not char or not o:IsDescendantOf(char)then release(o,r)end end
 if char then for _,o in ipairs(char:GetDescendants())do apply(o)end end
end
local function bind(character)
 for _,link in ipairs(links)do link:Disconnect()end;table.clear(links)
 for o,r in pairs(table.clone(records))do release(o,r)end
 char=character;if not char or not next(enabled)then return end
 links[#links+1]=Scope:Connect(char.DescendantAdded,function(o)apply(o)end)
 links[#links+1]=Scope:Connect(char.ChildAdded,refresh)
 links[#links+1]=Scope:Connect(char.ChildRemoved,refresh)
 refresh()
end
local function watchBag()
 for _,link in ipairs(bagLinks)do link:Disconnect()end;table.clear(bagLinks)
 if next(enabled)then
  local bag=player:FindFirstChildOfClass('Backpack')
  if bag then bagLinks[#bagLinks+1]=Scope:Connect(bag.ChildAdded,refresh);bagLinks[#bagLinks+1]=Scope:Connect(bag.ChildRemoved,refresh)end
 end
end
function api.Set(name,on)
 assert(aliases[name],'Unknown equipment category');enabled[name]=on and true or nil
 watchBag()
 bind(player.Character)
end
function api.ResetAll()
 table.clear(enabled);bind(player.Character)
 for _,link in ipairs(bagLinks)do link:Disconnect()end;table.clear(bagLinks)
end
Scope:Connect(player.CharacterAdded,bind)
Scope:Connect(player.CharacterRemoving,function()bind(nil)end)
Scope:Connect(player.ChildAdded,function(item)if item:IsA('Backpack')then watchBag();refresh()end end)
api.Destroy=api.ResetAll;Scope.Hooks[#Scope.Hooks+1]=api.ResetAll
return api
