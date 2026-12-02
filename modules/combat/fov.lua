-- A single white FOV circle, positioned by input and camera events.
local UIS=game:GetService('UserInputService')
local Workspace=game:GetService('Workspace')
local M={};local enabled=false;local radius=100;local thickness=1;local mode='Center';local color=Color3.new(1,1,1)
local gui,ring,stroke;local listeners={}
local function make(class,parent,props)local o=Scope:New(class,parent);for k,v in pairs(props or {})do o[k]=v end;return o end
local function position()
 if not ring then return end
 local camera=Workspace.CurrentCamera;if not camera then return end
 local p=mode=='Mouse' and not UIS.TouchEnabled and UIS:GetMouseLocation() or camera.ViewportSize/2
 ring.Position=UDim2.fromOffset(p.X,p.Y)
end
local function disconnect()for _,c in ipairs(listeners)do c:Disconnect()end;table.clear(listeners)end
local function build()
 if gui then return end
 gui=make('ScreenGui',game:GetService('Players').LocalPlayer:WaitForChild('PlayerGui'),{Name='WinterSoulFocus',IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=65})
 ring=make('Frame',gui,{Name='FocusRing',BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(radius*2,radius*2)})
 make('UICorner',ring,{CornerRadius=UDim.new(1,0)})
 stroke=make('UIStroke',ring,{Thickness=thickness,Transparency=.18,Color=color})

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
 listeners[#listeners+1]=Scope:Connect(Workspace:GetPropertyChangedSignal('CurrentCamera'),camera);camera()
end
function M.disable()enabled=false;disconnect();if gui then gui.Enabled=false end end
function M.toggle(v)if v==nil then v=not enabled end;if v then M.enable()else M.disable()end end
function M.setRadius(v)radius=math.clamp(tonumber(v)or 100,20,1200);if ring then ring.Size=UDim2.fromOffset(radius*2,radius*2)end end
function M.setThickness(v)thickness=math.clamp(tonumber(v)or 1,1,6);if stroke then stroke.Thickness=thickness end end
-- Retained for older integrations; the requested style is always white.
function M.setColor(_)if stroke then stroke.Color=Color3.new(1,1,1)end end
function M.setRainbow(_)M.setColor(nil)end
function M.setMode(v)if v=='Center'or v=='Mouse'then mode=v;position()end end
function M.setAimMode(_)end
function M.getRadius()return radius end
function M.isEnabled()return enabled end
function M.destroy()M.disable();if gui then gui:Destroy();gui=nil;ring=nil;stroke=nil end end
return M
