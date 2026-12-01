-- Boat size/color tools adapted from the supplied seat detection and ScaleTo scripts.
local Players=game:GetService('Players');local player=Players.LocalPlayer
local api={Config={Scale=1,Rainbow=false,Material='Neon',Color='FFFFFF'}}
local selected,baseScale;local originals={};local links={};local generation=0;local painted=false;local paintRequested=false
local function disconnect()for _,c in ipairs(links)do c:Disconnect()end;table.clear(links)end
local function snapshot(o)
 if originals[o]then return end
 local before={}
 if o:IsA('BasePart')then before.Color=o.Color;before.Material=o.Material
 elseif o:IsA('Decal')or o:IsA('Texture')then before.Transparency=o.Transparency
 elseif o:IsA('SurfaceAppearance')then pcall(function()before.Color=o.Color end)end
 if next(before)then originals[o]={Before=before,Last={}}end
end
local function color()
 local hex=api.Config.Color:gsub('#','');assert(hex:match('^%x%x%x%x%x%x$'),'Use a six-digit color, such as A8C9E8.')
 return Color3.fromRGB(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16))
end
local function paint(c)
 for o,state in pairs(originals)do
  local values={}
  if o:IsA('BasePart')then values.Color=c;if api.Config.Material~='Original'then values.Material=Enum.Material[api.Config.Material]end
  elseif o:IsA('SurfaceAppearance')then values.Color=c else values.Transparency=1 end
  for key,value in pairs(values)do local ok=pcall(function()o[key]=value end);if ok then state.Last[key]=value end end
 end
 painted=true
end
local function restorePaint()
 for o,state in pairs(originals)do for key,value in pairs(state.Before)do pcall(function()if o[key]==state.Last[key]then o[key]=value end end)end;table.clear(state.Last)end
 painted=false
end
local function run()
 generation+=1;local token=generation
 if not selected or not selected.Parent or(not api.Config.Rainbow and api.Config.Scale==1)then return end
 local step=0
 local function tick()
  if token~=generation or not selected or not selected.Parent then return end
  step+=1
  if api.Config.Rainbow then paint(Color3.fromHSV((os.clock()%5)/5,1,1))end
  if step%5==0 then pcall(function()local target=baseScale*api.Config.Scale;if math.abs(selected:GetScale()-target)>.001 then selected:ScaleTo(target)end end)end
  task.delay(.1,tick)
 end
 task.delay(.1,tick)
end
function api.Reset()
 generation+=1;restorePaint()
 if selected and selected.Parent then pcall(function()selected:ScaleTo(baseScale)end)end
 api.Config.Scale=1;api.Config.Rainbow=false;paintRequested=false
end
function api.Detect()
 local char=assert(player.Character,'Wait for your character.');local root=assert(char:FindFirstChild('HumanoidRootPart'),'Character root is not ready.')
 local hum=char:FindFirstChildOfClass('Humanoid');local seat=hum and hum.SeatPart
 local boatFolder=workspace:FindFirstChild('Boats')or workspace:FindFirstChild('Ships')
 if not seat then
  local distance=500
  for _,o in ipairs((boatFolder or workspace):GetDescendants())do if o:IsA('VehicleSeat')or o:IsA('Seat')then
   local d=(o.Position-root.Position).Magnitude;if d<distance then distance=d;seat=o end
  end end
 end
 assert(seat,'No boat seat found within 500 studs.')
 local model=seat:FindFirstAncestorWhichIsA('Model');assert(model,'The selected seat has no boat model.')
 local p=model.Parent
 while p and p~=boatFolder and p~=workspace do if p:IsA('Model')then model=p end;p=p.Parent end
 assert(model.Name~='Map'and model~=char,'The nearest seat belongs to the map. Sit in your boat and retry.')
 if selected==model then return selected.Name end
 local scale,rainbow,request=api.Config.Scale,api.Config.Rainbow,paintRequested;api.Reset();disconnect();table.clear(originals)
 selected=model;baseScale=model:GetScale();api.Config.Scale=scale;api.Config.Rainbow=rainbow;paintRequested=request
 for _,o in ipairs(model:GetDescendants())do snapshot(o)end
 links[#links+1]=Scope:Connect(model.DescendantAdded,function(o)snapshot(o);if painted then paint(api.Config.Rainbow and Color3.fromHSV((os.clock()%5)/5,1,1)or color())end end)
 model:ScaleTo(baseScale*scale);if paintRequested then paint(color())end;run();return model.Name
end
function api.SetScale(value)api.Config.Scale=math.clamp(tonumber(value)or 1,.1,20);if selected and selected.Parent then selected:ScaleTo(baseScale*api.Config.Scale)end;run()end
function api.SetColor(hex)
 local before=api.Config.Color;api.Config.Color=tostring(hex);local ok,c=pcall(color);if not ok then api.Config.Color=before;error(c,0)end
 paintRequested=true;api.Config.Rainbow=false;if selected then paint(c)end;run()
end
function api.SetRainbow(value)api.Config.Rainbow=value==true;run()end
function api.SetMaterial(value)assert(value=='Original'or Enum.Material[value],'Unknown material');api.Config.Material=value;if selected and painted then paint(color())end end
function api.Apply()assert(selected and selected.Parent,"Detect your boat first.");paintRequested=true;paint(color())end
function api.ResetColor()paintRequested=false;api.Config.Rainbow=false;restorePaint();run()end
function api.ResetSize()api.SetScale(1)end
function api.GetStatus()return selected and selected.Parent and('Selected boat: '..selected.Name)or'No boat selected'end
function api.Destroy()api.Reset();disconnect();selected=nil;table.clear(originals)end
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
