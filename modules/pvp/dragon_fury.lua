-- NPC-only Dragon fury farming. Real damage/fury remains authoritative on the server.
local player=game:GetService('Players').LocalPlayer;local run=game:GetService('RunService')
local rs=game:GetService('ReplicatedStorage')
local api={Enabled=false,Speed=250,Aura=true,Status='Off',Requests=0,Kills=0}
local connection,tween,tweenGoal,hold,ownRoot,target,targetHum,targetRoot
local targetHealth,progressAt,nextScan,nextAttack=0,0,0,0;local skipped={};local collisions={}
local function character()
 local c=player.Character;return c,c and c:FindFirstChildOfClass('Humanoid'),c and c:FindFirstChild('HumanoidRootPart')
end
local function fruit()
 for _,container in pairs({player.Character,player:FindFirstChildOfClass('Backpack')})do
  for _,tool in ipairs(container and container:GetChildren()or{})do
   if tool:IsA('Tool')and tool.ToolTip=='Blox Fruit'and tool.Name:lower():find('dragon',1,true)then return tool end
  end
 end
end
function api.CanStart()
 local c,h,r=character()
 if not c or not h or h.Health<=0 or not r then return false,'Wait for your character.'end
 if not fruit()then return false,'Equip the Dragon fruit before starting fury farming.'end
 return true
end
local function stopMovement()
 if tween then tween:Cancel();tween=nil end;tweenGoal=nil
 if hold then hold:Destroy();hold=nil end
 if ownRoot and ownRoot.Parent then ownRoot.AssemblyLinearVelocity=Vector3.zero end
 for part,value in pairs(collisions)do if part.Parent then part.CanCollide=value end end;table.clear(collisions)
 ownRoot=nil
end
local function valid(model)
 local folder=workspace:FindFirstChild('Enemies')
 if not folder or not model or model.Parent~=folder then return end
 local h=model:FindFirstChildOfClass('Humanoid');local r=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart
 if h and h.Health>0 and r then return h,r end
end
local function choose(root,now)
 local best,distance;local folder=workspace:FindFirstChild('Enemies')
 for _,model in ipairs(folder and folder:GetChildren()or{})do
  local h,r=valid(model)
  if h and(not skipped[model]or skipped[model]<=now)then
   local d=(r.Position-root.Position).Magnitude
   if not distance or d<distance then best,distance=model,d end
  end
 end
 return best
end
local function step()
 local now=os.clock();local c,h,r=character()
 if not r or not h or h.Health<=0 then stopMovement();api.Status='Waiting for respawn';return end
 if ownRoot~=r then stopMovement();ownRoot=r end
 local th,tr=valid(target)
 if not th then
  if targetHum and targetHum.Health<=0 then api.Kills+=1 end
  target,targetHum,targetRoot=nil,nil,nil
  if now<nextScan then return end;nextScan=now+.25
  target=choose(r,now);th,tr=valid(target)
  if not th then stopMovement();api.Status='Waiting for nearby NPCs';return end
  targetHum,targetRoot=th,tr;targetHealth,progressAt=th.Health,now
 end
 local tool=fruit();if not tool then stopMovement();api.Status='Waiting for Dragon fruit';return end
 if tool.Parent~=c then h:EquipTool(tool);api.Status='Equipping Dragon';return end
 if c:GetAttribute('Busy')==true then api.Status='Waiting for current action';progressAt=now;return end
 local busy=c:FindFirstChild('Busy');local stun=c:FindFirstChild('Stun')
 if(busy and busy.Value==true)or(stun and(tonumber(stun.Value)or 0)>0)then progressAt=now;return end
 if h.Sit then api.Status='Leave your seat to farm';stopMovement();return end
 for _,part in ipairs(c:GetDescendants())do
  if part:IsA('BasePart')then if collisions[part]==nil then collisions[part]=part.CanCollide end;part.CanCollide=false end
 end
 if not hold then hold=Scope:New('BodyVelocity');hold.Name='WinterFuryHold';hold.MaxForce=Vector3.new(1e8,1e8,1e8);hold.Velocity=Vector3.zero;hold.Parent=r end
 local goal=CFrame.lookAt(tr.Position+Vector3.new(0,8,4),tr.Position);local distance=(r.Position-goal.Position).Magnitude
 if distance<=math.min(320,api.TPRange or 120)then
  if tween then tween:Cancel();tween=nil end;tweenGoal=nil;r.CFrame=goal;r.AssemblyLinearVelocity=Vector3.zero
 elseif not tween or not tweenGoal or(tweenGoal-goal.Position).Magnitude>25 or tween.PlaybackState~=Enum.PlaybackState.Playing then
  if tween then tween:Cancel()end
  local segment=r.Position+(goal.Position-r.Position).Unit*math.min(400,distance)
  tweenGoal=goal.Position;tween=Scope.TweenService:Create(r,TweenInfo.new(math.max(.04,(segment-r.Position).Magnitude/api.Speed),Enum.EasingStyle.Linear),{CFrame=CFrame.lookAt(segment,tr.Position)});tween:Play()
 end
 api.Status=distance>50 and('Travelling to '..target.Name)or('Farming '..target.Name)
 if distance>50 then progressAt=now;return end
 if th.Health<targetHealth then progressAt=now end;targetHealth=th.Health
 if now-progressAt>8 then skipped[target]=now+20;target=nil;api.Status='NPC did not take damage; selecting another';return end
 if now<nextAttack then return end;nextAttack=now+.15
 local direction=tr.Position-r.Position;local remote=tool:FindFirstChild('LeftClickRemote')or tool:FindFirstChild('ClickRemote')
 if remote and remote:IsA('RemoteEvent')and direction.Magnitude>0 then remote:FireServer(direction.Unit,1);api.Requests+=1
 else tool:Activate();api.Requests+=1 end
 if api.Aura then
  local modules=rs:FindFirstChild('Modules');local net=modules and modules:FindFirstChild('Net')
  local attack=net and net:FindFirstChild('RE/RegisterAttack');local hit=net and net:FindFirstChild('RE/RegisterHit')
  if attack and hit then
   local hits={};local folder=workspace:FindFirstChild('Enemies')
   for _,model in ipairs(folder and folder:GetChildren()or{})do
    local health,root=valid(model)
    if health and(root.Position-r.Position).Magnitude<=60 then hits[#hits+1]={model,model:FindFirstChild('Head')or root};if #hits>=4 then break end end
   end
   if #hits>0 then attack:FireServer(.15);hit:FireServer(hits[1][2],hits)end
  end
 end
end
function api.SetEnabled(on)
 if on then local ok,why=api.CanStart();assert(ok,why)end
 if connection then connection:Disconnect();connection=nil end
 api.Enabled=on==true;stopMovement();target,targetHum,targetRoot=nil,nil,nil;skipped={}
 if on then
  local elapsed=0;connection=Scope:Connect(run.Heartbeat,function(dt)
   elapsed+=dt;if elapsed<.1 then return end;elapsed=0
   local ok,why=pcall(step);if not ok then api.SetEnabled(false);api.Status='Stopped: '..tostring(why);if api.OnStopped then api.OnStopped(api.Status)end end
  end)
 else api.Status='Off'end
end
function api.SetSpeed(n)api.Speed=math.clamp(tonumber(n)or 250,100,300)end
function api.SetAura(on)api.Aura=on==true end
api.Destroy=function()api.SetEnabled(false)end;Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
