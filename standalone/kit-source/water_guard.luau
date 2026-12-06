-- Winter Soul water guard BEGIN
-- Clamp vertical safety only; the supplied tween's timing, X/Z path and attack logic stay intact.
local waterGuardOwned,waterGuardRoot,waterGuardPart=false,nil,nil
local waterGuardLinks={};local waterGuardPhysics;local waterGuardBusy=false
local waterGuardFloor,waterGuardScan,waterGuardLog=8,0,-math.huge
local function clearWaterLinks()
 for _,link in ipairs(waterGuardLinks)do link:Disconnect()end;table.clear(waterGuardLinks)
 waterGuardRoot,waterGuardPart=nil,nil
end
local waterProbe=setmetatable({},{__mode='k'})
local function overWater(root,char)
 local now=os.clock();local cached=waterProbe[root]
 if cached and now<cached.Until and(root.Position-cached.Position).Magnitude<12 then return cached.Water end
 local unsafe=true
 pcall(function()
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={char}
  local origin=Vector3.new(root.Position.X,waterGuardFloor+12,root.Position.Z)
  local result=workspace:Raycast(origin,Vector3.new(0,-36,0),params)
  if result and result.Material~=Enum.Material.Water and result.Instance.Name~='WaterBase-Plane'and result.Position.Y>=waterGuardFloor-10 and result.Normal.Y>.25 then unsafe=false end
 end)
 waterProbe[root]={Until=now+.25,Position=root.Position,Water=unsafe};return unsafe
end
local function protectKitWater()
 if not waterGuardOwned or not STATE.Running or waterGuardBusy then return end
 local char=LocalPlayer.Character;local root=char and char:FindFirstChild('HumanoidRootPart');local hum=char and char:FindFirstChildOfClass('Humanoid')
 if not root or not hum or hum.Health<=0 then return end
 if os.clock()>=waterGuardScan then
  waterGuardScan=os.clock()+2
  local water=workspace:FindFirstChild('WaterBase-Plane',true)
  waterGuardFloor=(water and water:IsA('BasePart')and water.Position.Y or 0)+8
 end
 local pt=STATE.PartTele
 if waterGuardRoot~=root or waterGuardPart~=pt then
  clearWaterLinks();waterGuardRoot,waterGuardPart=root,pt
  waterGuardLinks[#waterGuardLinks+1]=ownedConnect(root:GetPropertyChangedSignal('CFrame'),protectKitWater)
  if pt then waterGuardLinks[#waterGuardLinks+1]=ownedConnect(pt:GetPropertyChangedSignal('CFrame'),protectKitWater)end
 end
 waterGuardBusy=true;local corrected=false
 for _,part in pairs({root,pt})do if part and part.Parent and part.Position.Y<waterGuardFloor-7 and overWater(root,char)then
  part.CFrame=CFrame.new(part.Position.X,waterGuardFloor+.25,part.Position.Z)*part.CFrame.Rotation
  if part==root then part.AssemblyLinearVelocity=Vector3.zero end;corrected=true
 end end
 waterGuardBusy=false
 if corrected and os.clock()-waterGuardLog>3 then waterGuardLog=os.clock();recordLog('Water','Kept the original Kit tween above the water floor.')end
end
local function setKitWaterGuard(value)
 waterGuardOwned=value==true
 if waterGuardPhysics then waterGuardPhysics:Disconnect();waterGuardPhysics=nil end
 clearWaterLinks();table.clear(waterProbe)
 if waterGuardOwned then waterGuardScan=0;waterGuardPhysics=ownedConnect(RunService.PreSimulation or RunService.Stepped,protectKitWater);protectKitWater()end
end
-- Winter Soul water guard END
