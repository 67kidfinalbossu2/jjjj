-- Separate movement tracker with a configurable follow/release interval.
local Players=game:GetService('Players')
local RunService=game:GetService('RunService')
local player=Players.LocalPlayer
local api={Enabled=false,Following=false,Target=nil,Distance=3.5,MaxRange=650,Interval=.4}
local control,widget,connection,timer
local generation=0;local capturedRoot,originalCollision;local nextScan=0
local function restoreCollision()
 if capturedRoot and capturedRoot.Parent then
  local noclip=WinterSoulWindow:ResolveControl('Noclip Wallpass')
  if not(noclip and noclip:Get())then capturedRoot.CanCollide=originalCollision end
 end
 capturedRoot=nil;originalCollision=nil
end
local function release()
 api.Following=false
 if connection then connection:Disconnect();connection=nil end
 restoreCollision()
end
local function blacklisted(p)
 for _,list in ipairs({_G.DarlingBlacklistedPlayers or {},_G.PlayerBlacklist or {}})do
  if list[p.UserId]or list[p.Name]then return true end
 end
 return false
end
local function valid(p,root,range)
 if not p or p==player or p.Parent~=Players or blacklisted(p)then return nil end
 local char=p.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
 local target=char and char:FindFirstChild('HumanoidRootPart')
 if char and char.Parent and target and hum and hum.Health>0 and(root.Position-target.Position).Magnitude<=range then return target end
end
local function step()
 local char=player.Character;local root=char and char:FindFirstChild('HumanoidRootPart')
 local hum=char and char:FindFirstChildOfClass('Humanoid')
 if not root or not hum or hum.Health<=0 then restoreCollision();return end
 local target=valid(api.Target,root,700)
 if not target then
  api.Target=nil;restoreCollision()
  if os.clock()<nextScan then return end;nextScan=os.clock()+.2
  local nearest=api.MaxRange
  for _,p in ipairs(Players:GetPlayers())do
   local candidate=valid(p,root,nearest)
   if candidate then nearest=(root.Position-candidate.Position).Magnitude;api.Target=p;target=candidate end
  end
 end
 if not target then return end
 if capturedRoot~=root then restoreCollision();capturedRoot=root;originalCollision=root.CanCollide end
 root.CanCollide=false
 root.CFrame=target.CFrame*CFrame.new(0,0,api.Distance)
 root.AssemblyLinearVelocity=target.AssemblyLinearVelocity
end
local function sync(value)
 if control and control:Get()~=value then control:Set(value,true)end
 if widget then widget:Refresh()end
end
local function cycle(token,following)
 if token~=generation or not api.Enabled then return end
 timer=nil;release()
 if following then api.Following=true;connection=Scope:Connect(RunService.Stepped,step)end
 timer=task.delay(api.Interval,function()cycle(token,not following)end)
end
function api.AttachControl(value)control=value;_G.WinterSoulPulseTracker=api end
function api.SetInterval(value)
 api.Interval=math.clamp(tonumber(value)or .4,.05,2)
 if api.Enabled then
  generation+=1;if timer then task.cancel(timer);timer=nil end
  cycle(generation,true)
 end
end
function api.SetEnabled(value)
 value=value==true
 if value==api.Enabled then sync(value);return end
 if value and _G.WinterSoulClaimMovement then _G.WinterSoulClaimMovement()end
 generation+=1;api.Enabled=value
 if timer then task.cancel(timer);timer=nil end
 release();api.Target=nil;nextScan=0
 if value then
  local normal=_G.DarlingX_Tracker
  if normal then normal.SetEnabled(false)end
  local normalControl=WinterSoulWindow:ResolveControl('Combat Tracker')
  if normalControl and normalControl:Get()then normalControl:Set(false,true)end
  if not widget or widget.Destroyed then
   widget=WinterSoulWindow:CreateWidget({Id='PulseTracker',Label='Pulse tracker',Type='Toggle',Control=control,Default=value,Callback=function(v)api.SetEnabled(v)end})
  end
  cycle(generation,true)
 end
 sync(value)
end
function api.Destroy()
 api.SetEnabled(false)
 if widget then widget:Destroy();widget=nil end
 if _G.WinterSoulPulseTracker==api then _G.WinterSoulPulseTracker=nil end
end
Scope:Connect(player.CharacterRemoving,function()release();api.Target=nil;nextScan=0 end)
Scope:Connect(Players.PlayerRemoving,function(p)if api.Target==p then api.Target=nil;restoreCollision();nextScan=0 end end)
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
_G.WinterSoulPulseTracker=api
return api
