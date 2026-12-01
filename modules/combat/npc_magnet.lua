-- Project Spooky MagnetNpc: original 250-stud range, offset and 0.15-second cadence.
local player=game:GetService('Players').LocalPlayer
local api={Enabled=false};local version=0
function api.SetEnabled(value)
 version+=1;local token=version;api.Enabled=value==true
 if not api.Enabled then return end
 local function pulse()
  if token~=version or not api.Enabled then return end
  local char=player.Character;local myHrp=char and char:FindFirstChild('HumanoidRootPart');local enemies=workspace:FindFirstChild('Enemies')
  if myHrp and enemies then
   for _,npc in ipairs(enemies:GetChildren())do
    local hum=npc:FindFirstChildOfClass('Humanoid');local hrp=npc:FindFirstChild('HumanoidRootPart')
    if hum and hum.Health>0 and hrp and(hrp.Position-myHrp.Position).Magnitude<=250 then
     hrp.CFrame=myHrp.CFrame*CFrame.new(0,-6,-8);hrp.AssemblyLinearVelocity=Vector3.zero
    end
   end
  end
  task.delay(.15,pulse)
 end
 task.delay(.15,pulse)
end
api.Destroy=function()api.SetEnabled(false)end
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
