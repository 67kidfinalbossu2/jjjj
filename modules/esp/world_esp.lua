-- Event-indexed NPC, boss, chest and dropped-fruit markers; no per-frame world scans.
local Players=game:GetService('Players');local player=Players.LocalPlayer
local api={Config={NPCs=false,Bosses=false,Chests=false,Fruits=false,Range=30000,Limit=80},Cache={}}
local connections={};local version=0;local candidates={}
local function trackedPlayer(model)for _,p in ipairs(Players:GetPlayers())do if p.Character==model then return true end end end
local function kind(o)
 if o:IsA('Model')and o:FindFirstChildOfClass('Humanoid')and not trackedPlayer(o)then
  local enemies=workspace:FindFirstChild('Enemies');if not enemies or not o:IsDescendantOf(enemies)then return end
  return(o:GetAttribute('Boss')or o:GetAttribute('IsBoss')or o.Name:lower():find('boss',1,true)or o.Name:lower():find('ancient beast',1,true)or o.Name:lower():find('kitsune lord',1,true)or o.Name:lower():find('gas knight',1,true)or o.Name:lower():match('^zero'))and'Bosses'or'NPCs'
 end
 local name=o.Name:lower()
 if(o:IsA('Model')or o:IsA('BasePart'))and(name:match('^chest%d*$')or name:match('^%w+chest$'))then return 'Chests'end
 if(o:IsA('Tool')or o:IsA('Model'))and(name:match(' fruit$')or tostring(o:GetAttribute('OriginalName')or''):match('^(.+)%-%1$'))then
  for _,p in ipairs(Players:GetPlayers())do if p.Character and o:IsDescendantOf(p.Character)then return end end
  local holder=o:FindFirstAncestorWhichIsA('Model');if holder and holder:FindFirstChildOfClass('Humanoid')then return end
  return 'Fruits'
 end
end
local function clear(o)local e=api.Cache[o];if e then e.Gui:Destroy();e.Highlight:Destroy();api.Cache[o]=nil end end
local function attach(o)
 if api.Cache[o]or not o.Parent then return end
 local category=kind(o);if not category or not api.Config[category]then return end
 local root=o:IsA('BasePart')and o or o:FindFirstChild('HumanoidRootPart')or o:FindFirstChild('Handle')or o:FindFirstChildWhichIsA('BasePart',true)
 if not root then return end
 local gui=Instance.new('BillboardGui',o);gui.Name='WinterSoulWorldESP';gui.Adornee=root;gui.Size=UDim2.fromOffset(220,44);gui.StudsOffsetWorldSpace=Vector3.new(0,3,0);gui.AlwaysOnTop=true;gui.MaxDistance=api.Config.Range<=0 and math.huge or api.Config.Range
 local text=Instance.new('TextLabel',gui);text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Font=Enum.Font.GothamMedium;text.TextSize=12;text.TextStrokeTransparency=.4;text.TextWrapped=true
 text.TextColor3=({NPCs=Color3.fromRGB(220,229,207),Bosses=Color3.fromRGB(235,156,156),Chests=Color3.fromRGB(232,210,153),Fruits=Color3.fromRGB(186,160,232)})[category]
 local highlight=Instance.new('Highlight',o);highlight.Name='WinterSoulWorldOutline'
 highlight.Adornee=o:IsA('Model')and o or root;highlight.FillColor=text.TextColor3;highlight.OutlineColor=text.TextColor3
 highlight.FillTransparency=.88;highlight.OutlineTransparency=.1;highlight.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
 api.Cache[o]={Gui=gui,Text=text,Root=root,Kind=category,Highlight=highlight}
end
local function add(o)
 if o.Parent then local category=kind(o);if category and api.Config[category]then candidates[o]=true end end
end
local function active()for _,key in ipairs({'NPCs','Bosses','Chests','Fruits'})do if api.Config[key]then return true end end;return false end
local function rebuild()
 version+=1;local token=version;table.clear(candidates)
 for _,c in ipairs(connections)do c:Disconnect()end;table.clear(connections)
 local old={};for o in pairs(api.Cache)do old[#old+1]=o end;for _,o in ipairs(old)do clear(o)end
 if not active()then return end
 connections[#connections+1]=Scope:Connect(workspace.DescendantAdded,function(o)
  if o.Name=='WinterSoulWorldESP'or o:FindFirstAncestorWhichIsA('BillboardGui')then return end
  add(o);local model=o:FindFirstAncestorWhichIsA('Model');if model then add(model)end
 end)
 connections[#connections+1]=Scope:Connect(workspace.DescendantRemoving,function(o)candidates[o]=nil;clear(o);if o:IsA('Humanoid')then candidates[o.Parent]=nil;clear(o.Parent)end end)
 task.spawn(function()for i,o in ipairs(workspace:GetDescendants())do if token~=version then return end;add(o);if i%500==0 then task.wait()end end end)
 local function refresh()
  if token~=version then return end
  local char=player.Character;local root=char and char:FindFirstChild('HumanoidRootPart');local origin=root and root.Position or workspace.CurrentCamera.CFrame.Position
  local ordered={}
  for o in pairs(candidates)do
   local part=o.Parent and(o:IsA('BasePart')and o or o:FindFirstChild('HumanoidRootPart')or o:FindFirstChild('Handle')or o:FindFirstChildWhichIsA('BasePart',true))
   if part then
    local d=(origin-part.Position).Magnitude;local hum=o:FindFirstChildOfClass('Humanoid')
    if(api.Config.Range<=0 or d<=api.Config.Range)and(not hum or hum.Health>0)then ordered[#ordered+1]={Object=o,Distance=d}end
   elseif not o.Parent then candidates[o]=nil end
  end
  table.sort(ordered,function(a,b)return a.Distance<b.Distance end)
  local selected={};for i=1,math.min(#ordered,api.Config.Limit)do selected[ordered[i].Object]=true end
  for o in pairs(api.Cache)do if not selected[o]then clear(o)end end
  for o in pairs(selected)do attach(o)end
  for o,e in pairs(api.Cache)do
   if not o.Parent or not e.Root.Parent then clear(o)
   else
    local distance=(origin-e.Root.Position).Magnitude;local hum=o:FindFirstChildOfClass('Humanoid')
    e.Gui.Enabled=(api.Config.Range<=0 or distance<=api.Config.Range)and(not hum or hum.Health>0)
    e.Highlight.Enabled=e.Gui.Enabled
    e.Text.Text=o.Name..' · '..math.floor(distance)..' studs'..(hum and('\n'..math.floor(hum.Health)..' HP')or'')
   end
  end
  task.delay(.25,refresh)
 end
 refresh()
end
function api.Set(key,value)assert(api.Config[key]~=nil,'Unknown world ESP option');api.Config[key]=value;rebuild()end
function api.Destroy()for _,key in ipairs({'NPCs','Bosses','Chests','Fruits'})do api.Config[key]=false end;rebuild()end
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
