-- Winter Soul player overlay. Cached players, 30 Hz geometry, 4 Hz text; no world scan.
local Players=game:GetService('Players');local Workspace=game:GetService('Workspace');local RunService=game:GetService('RunService')
local localPlayer=Players.LocalPlayer
local ESP={Enabled=false,Style='2D Boxes',Boxes=true,Names=true,Health=true,Distance=true,Fruit=true,Bounty=true,Level=true,Tool=true,PvPStatus=true,Chams=false,Tracers=false,BoxColor=Color3.fromRGB(216,229,201),NameColor=Color3.fromRGB(248,247,240),TracerColor=Color3.fromRGB(216,229,201),ChamsColor=Color3.fromRGB(190,207,172),TextSize=13,MaxDistance=3000,Cache={}}
local gui,added,removed;local elapsed,textElapsed=0,0
local function make(class,parent,props)local o=Scope:New(class,parent);for k,v in pairs(props or {})do o[k]=v end;return o end
local function label(parent,position,size,color)
 return make('TextLabel',parent,{BackgroundTransparency=1,Position=position,Size=size,Font=Enum.Font.Gotham,TextSize=13,TextColor3=color,TextStrokeTransparency=.65,Text='',TextTruncate=Enum.TextTruncate.AtEnd})
end
local function value(player,names)
 for _,folder in ipairs({'Data','leaderstats'})do local data=player:FindFirstChild(folder);if data then for _,name in ipairs(names)do local item=data:FindFirstChild(name);if item then return item.Value end end end end
end
local function compact(n)n=tonumber(n)or 0;if n>=1000000 then return string.format('%.1fM',n/1000000)elseif n>=1000 then return string.format('%.0fK',n/1000)end;return tostring(n)end
local function remove(player)
 local e=ESP.Cache[player];if not e then return end
 if e.Highlight then e.Highlight:Destroy()end;e.Root:Destroy();if e.CharConnection then e.CharConnection:Disconnect()end;ESP.Cache[player]=nil
end
local function add(player)
 if player==localPlayer or ESP.Cache[player]then return end
 local root=make('Frame',gui,{Name='Player_'..player.Name,BackgroundTransparency=1,Visible=false})
 local e={Player=player,Root=root,Lines={}}
 for i=1,8 do e.Lines[i]=make('Frame',root,{BorderSizePixel=0,BackgroundColor3=ESP.BoxColor})end
 e.Name=label(root,UDim2.new(.5,-100,0,-24),UDim2.fromOffset(200,20),ESP.NameColor)
 e.Details=label(root,UDim2.new(.5,-115,1,6),UDim2.fromOffset(230,34),Color3.fromRGB(205,211,196));e.Details.TextWrapped=true
 e.Health=make('Frame',root,{BorderSizePixel=0,Position=UDim2.fromOffset(-7,0),Size=UDim2.new(0,3,1,0),BackgroundColor3=Color3.fromRGB(18,22,17),BackgroundTransparency=.25})
 e.Fill=make('Frame',e.Health,{BorderSizePixel=0,AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),Size=UDim2.fromScale(1,1),BackgroundColor3=ESP.BoxColor})
 e.Tracer=make('Frame',root,{BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=ESP.TracerColor,BackgroundTransparency=.4,Visible=false})
 e.CharConnection=Scope:Connect(player.CharacterRemoving,function()root.Visible=false;if e.Highlight then e.Highlight:Destroy();e.Highlight=nil end end)
 ESP.Cache[player]=e
end
local function refresh(e,root,hum,distance,updateText)
 local p=e.Player;local camera=Workspace.CurrentCamera
 local top,visible=camera:WorldToViewportPoint(root.Position+Vector3.new(0,3.3,0));local bottom=camera:WorldToViewportPoint(root.Position-Vector3.new(0,3.3,0))
 if not visible or top.Z<=0 or distance>ESP.MaxDistance then e.Root.Visible=false;if e.Highlight then e.Highlight.Enabled=false end;return end
 local height=math.clamp(math.abs(bottom.Y-top.Y),24,600);local width=height*.54
 e.Root.Visible=true;e.Root.Position=UDim2.fromOffset(top.X-width/2,top.Y);e.Root.Size=UDim2.fromOffset(width,height)
 local segment=math.min(14,width*.23);local overhead=ESP.Style=='Overhead Billboard'
 for i,line in ipairs(e.Lines)do
  local corner=math.floor((i-1)/2);local right=corner%2==1;local down=corner>=2;local horizontal=i%2==1
  line.Visible=ESP.Boxes and not overhead;line.BackgroundColor3=ESP.BoxColor
  line.AnchorPoint=Vector2.new(right and 1 or 0,down and 1 or 0)
  line.Position=UDim2.fromScale(right and 1 or 0,down and 1 or 0)
  line.Size=UDim2.fromOffset(horizontal and segment or 1,horizontal and 1 or segment)
 end
 e.Name.Visible=ESP.Names;e.Name.TextColor3=ESP.NameColor;e.Name.TextSize=ESP.TextSize
 e.Health.Visible=ESP.Health;e.Fill.Size=UDim2.fromScale(1,math.clamp(hum.Health/math.max(1,hum.MaxHealth),0,1));e.Fill.BackgroundColor3=ESP.BoxColor
 if updateText then
  local text={}
  e.Name.Text=p.DisplayName..(ESP.Level and (' · '..tostring(value(p,{'Level'})or '?'))or '')
  if ESP.Distance then text[#text+1]=tostring(math.floor(distance))..' studs'end
  if ESP.Fruit then local fruit=value(p,{'DevilFruit'});if fruit then text[#text+1]=tostring(fruit):gsub('%-',' ')end end
  if ESP.Bounty then text[#text+1]=compact(value(p,{'Bounty/Honor','Bounty','Honor'}))end
  if ESP.Tool then local tool=p.Character:FindFirstChildOfClass('Tool');if tool then text[#text+1]=tool.Name end end
  if ESP.PvPStatus and(p:GetAttribute('PvpDisabled')or p.Character:FindFirstChildOfClass('ForceField'))then text[#text+1]='Protected'end
  e.Details.Text=table.concat(text,' · ');e.Details.Visible=#text>0
 end
 e.Tracer.Visible=ESP.Tracers
 if ESP.Tracers then
  local endpoint=Vector2.new(camera.ViewportSize.X/2,camera.ViewportSize.Y-12)
  local first=Vector2.new(top.X,top.Y+height);local delta=endpoint-first
  e.Tracer.Position=UDim2.fromOffset((endpoint.X+first.X)/2-(top.X-width/2),(endpoint.Y+first.Y)/2-top.Y)
  e.Tracer.Size=UDim2.fromOffset(delta.Magnitude,1);e.Tracer.Rotation=math.deg(math.atan2(delta.Y,delta.X));e.Tracer.BackgroundColor3=ESP.TracerColor
 end
 if ESP.Chams then
  if not e.Highlight then e.Highlight=make('Highlight',p.Character,{Name='WinterSoulPlayerOutline',Adornee=p.Character,FillTransparency=.92,OutlineTransparency=.35,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop})end
  e.Highlight.Enabled=true;e.Highlight.FillColor=ESP.ChamsColor;e.Highlight.OutlineColor=ESP.ChamsColor
 elseif e.Highlight then e.Highlight.Enabled=false end
end
local function render(dt)
 elapsed+=dt;textElapsed+=dt;if elapsed<1/30 then return end;elapsed=0
 local camera=Workspace.CurrentCamera;if not camera then return end
 local mine=localPlayer.Character;local origin=mine and mine:FindFirstChild('HumanoidRootPart');local updateText=textElapsed>=.25
 for _,e in pairs(ESP.Cache)do
  local char=e.Player.Character;local root=char and char:FindFirstChild('HumanoidRootPart');local hum=char and char:FindFirstChildOfClass('Humanoid')
  if root and hum and hum.Health>0 then refresh(e,root,hum,(root.Position-(origin and origin.Position or camera.CFrame.Position)).Magnitude,updateText)
  else e.Root.Visible=false;if e.Highlight then e.Highlight.Enabled=false end end
 end
 if updateText then textElapsed=0 end
end
function ESP.enable()
 if ESP.Enabled then return end;ESP.Enabled=true;textElapsed=1
 gui=make('ScreenGui',localPlayer:WaitForChild('PlayerGui'),{Name='WinterSoulPlayers',IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=63})
 for _,player in ipairs(Players:GetPlayers())do add(player)end
 added=Scope:Connect(Players.PlayerAdded,add);removed=Scope:Connect(Players.PlayerRemoving,remove)
 ESP.RenderConnection=Scope:Connect(RunService.RenderStepped,render)
end
function ESP.disable()
 ESP.Enabled=false
 for _,c in ipairs({added,removed,ESP.RenderConnection})do if c then c:Disconnect()end end
 added,removed,ESP.RenderConnection=nil,nil,nil
 local players={}for player in pairs(ESP.Cache)do players[#players+1]=player end;for _,player in ipairs(players)do remove(player)end
 if gui then gui:Destroy();gui=nil end
end
function ESP.toggle(v)if v==nil then v=not ESP.Enabled end;if v then ESP.enable()else ESP.disable()end end
ESP.Destroy=ESP.disable
return ESP
