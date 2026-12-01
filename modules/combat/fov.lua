-- Winter Soul focus ring. Event-positioned; animation runs only for requested rainbow.
local UIS=game:GetService('UserInputService')
local Workspace=game:GetService('Workspace')
local RunService=game:GetService('RunService')
local M={};local enabled=false;local radius=100;local thickness=1;local mode='Center';local color=Color3.fromRGB(222,232,208)
local rainbow=false;local gui,ring,stroke,outer,animation;local listeners={};local ticks={}
local function make(class,parent,props)local o=Scope:New(class,parent);for k,v in pairs(props or {})do o[k]=v end;return o end
local function position()
 if not ring then return end
 local camera=Workspace.CurrentCamera;if not camera then return end
 local p=mode=='Mouse' and not UIS.TouchEnabled and UIS:GetMouseLocation() or camera.ViewportSize/2
 ring.Position=UDim2.fromOffset(p.X,p.Y)
end
local function paint(c)
 if not stroke then return end
 stroke.Color=c;outer.Color=c
 for _,tick in ipairs(ticks)do tick.BackgroundColor3=c end
end
local function disconnect()for _,c in ipairs(listeners)do c:Disconnect()end;table.clear(listeners);if animation then animation:Disconnect();animation=nil end end
local function animate()
 if animation then animation:Disconnect();animation=nil end
 if enabled and rainbow then
  local elapsed=0;animation=Scope:Connect(RunService.RenderStepped,function(dt)elapsed+=dt;if elapsed<.05 then return end;elapsed=0;paint(Color3.fromHSV((os.clock()/8)%1,.32,1))end)
 else paint(color)end
end
local function build()
 if gui then return end
 gui=make('ScreenGui',game:GetService('Players').LocalPlayer:WaitForChild('PlayerGui'),{Name='WinterSoulFocus',IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=65})
 ring=make('Frame',gui,{Name='FocusRing',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(radius*2,radius*2)})
 make('UICorner',ring,{CornerRadius=UDim.new(1,0)})
 stroke=make('UIStroke',ring,{Thickness=thickness,Transparency=.18,Color=color})
 local halo=make('Frame',ring,{BackgroundTransparency=1,Position=UDim2.fromOffset(-4,-4),Size=UDim2.new(1,8,1,8)})
 make('UICorner',halo,{CornerRadius=UDim.new(1,0)});outer=make('UIStroke',halo,{Thickness=1,Transparency=.86,Color=color})
 for i,p in ipairs({{.5,0},{1,.5},{.5,1},{0,.5}})do
  local horizontal=i%2==0
  ticks[#ticks+1]=make('Frame',ring,{BorderSizePixel=0,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(p[1],p[2]),Size=UDim2.fromOffset(horizontal and 8 or 1,horizontal and 1 or 8),BackgroundColor3=color,BackgroundTransparency=.2})
 end
end
function M.enable()
 if enabled then return end;enabled=true;build();gui.Enabled=true
 listeners[#listeners+1]=Scope:Connect(UIS.InputChanged,function(input)if input.UserInputType==Enum.UserInputType.MouseMovement then position()end end)
 local cameraListener
 local function camera()
  if cameraListener then cameraListener:Disconnect()end
  if Workspace.CurrentCamera then cameraListener=Scope:Connect(Workspace.CurrentCamera:GetPropertyChangedSignal('ViewportSize'),position);listeners[#listeners+1]=cameraListener end
  position()
 end
 listeners[#listeners+1]=Scope:Connect(Workspace:GetPropertyChangedSignal('CurrentCamera'),camera);camera();animate()
end
function M.disable()enabled=false;disconnect();if gui then gui.Enabled=false end end
function M.toggle(v)if v==nil then v=not enabled end;if v then M.enable()else M.disable()end end
function M.setRadius(v)radius=math.clamp(tonumber(v)or 100,20,1200);if ring then ring.Size=UDim2.fromOffset(radius*2,radius*2)end end
function M.setThickness(v)thickness=math.clamp(tonumber(v)or 1,1,6);if stroke then stroke.Thickness=thickness end end
function M.setColor(v)if v=='Rainbow'then M.setRainbow(true)elseif typeof(v)=='Color3'then color=v;rainbow=false;animate()end end
function M.setRainbow(v)rainbow=v==true;animate()end
function M.setMode(v)if v=='Center'or v=='Mouse'then mode=v;position()end end
function M.setAimMode(_)end
function M.getRadius()return radius end
function M.isEnabled()return enabled end
function M.destroy()M.disable();if gui then gui:Destroy();gui=nil;ring=nil;stroke=nil;outer=nil;table.clear(ticks)end end
return M
