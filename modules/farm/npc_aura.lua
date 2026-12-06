-- NPC-only support derived from Darling's existing Aurora X fruit burst and supplied GuitarShoot.
local player=game:GetService('Players').LocalPlayer;local players=game:GetService('Players')
local RS=game:GetService('ReplicatedStorage');local run=game:GetService('RunService')
local gun=RequireModule('farm/gun_shoot');local api={Range=85,MaxTargets=4,Status='Off',Requests=0}
local options={guitar=true};local connection;local last=0
local attackRemote,hitRemote,nextRemote=nil,nil,0
local function resolveRemotes()
 if attackRemote and hitRemote and attackRemote.Parent and hitRemote.Parent then return attackRemote,hitRemote end
 attackRemote,hitRemote=nil,nil
 if os.clock()<nextRemote then return end;nextRemote=os.clock()+1
 local modules=RS:FindFirstChild('Modules');local net=(modules and modules:FindFirstChild('Net'))or RS:FindFirstChild('Net')
 for _,container in pairs({net,RS:FindFirstChild('Remotes'),RS:FindFirstChild('Common'),RS})do
  attackRemote=attackRemote or container:FindFirstChild('RE/RegisterAttack')or container:FindFirstChild('RegisterAttack')
  hitRemote=hitRemote or container:FindFirstChild('RE/RegisterHit')or container:FindFirstChild('RegisterHit')
 end
 return attackRemote,hitRemote
end
local function aliveModel(model,own)
 if not model or model==own or players:GetPlayerFromCharacter(model)then return end
 local h=model:FindFirstChildOfClass('Humanoid');local r=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart
 if h and h.Health>0 and r then return r,model:FindFirstChild('Head')or r end
end
function api.Targets(root,range)
 local out={};local folder=workspace:FindFirstChild('Enemies');local seen={}
 local function add(model)
  if not model or seen[model]or#out>=api.MaxTargets then return end;seen[model]=true
  local r,head=aliveModel(model,player.Character);if r and(r.Position-root.Position).Magnitude<=(range or api.Range)then out[#out+1]={model,head}end
 end
 if type(GetAutomationTarget)=='function'then for _,owner in ipairs({'dungeon','farm'})do if IsAutomationRunning(owner)then add(GetAutomationTarget(owner))end end end
 for _,model in ipairs(folder and folder:GetChildren()or{})do
  add(model);if #out>=api.MaxTargets then break end
 end
 return out
end
function api.FruitBurst(tool,hits)
 local char=player.Character;local root=char and char:FindFirstChild('HumanoidRootPart')
 if not root or not tool or tool.ToolTip=='Gun'or#hits==0 then return false end
 if char:GetAttribute('Busy')or char:GetAttribute('UsingSkill')or char:GetAttribute('isUsingSkill')then return false end
 local attack,hit=resolveRemotes()
 local ok=pcall(function()
  tool:SetAttribute('LocalOverheat',0);tool:SetAttribute('Cooldown',0)
  local click=tool:FindFirstChild('LeftClickRemote');if click then click:FireServer(root.CFrame.LookVector,1)end
  if attack and hit then attack:FireServer(0);hit:FireServer(hits[1][2],hits)else tool:Activate()end
 end)
 if ok then api.Requests+=1 end;return ok
end
function api.Shoot(tool,pos,head)gun.Bypass=options.guitar;return gun.Shoot(tool,pos,head)end
local function step()
 local now=os.clock();if now-last<.08 then return end;last=now
 local gunOn,fruitOn=false,false
 for _,owner in ipairs({'tiki','dungeon','farm'})do
  if type(IsAutomationRunning)=='function'and IsAutomationRunning(owner)then gunOn=gunOn or options[owner];fruitOn=fruitOn or options[owner..'_fruit']end
 end
 if not gunOn and not fruitOn then api.Status='Waiting for farming to start';return end
 local char=player.Character;local h=char and char:FindFirstChildOfClass('Humanoid');local root=char and char:FindFirstChild('HumanoidRootPart')
 if not root or not h or h.Health<=0 then api.Status='Waiting for character';return end
 local tool=char:FindFirstChildOfClass('Tool');if not tool then api.Status='Waiting for equipped weapon';return end
 local hits=api.Targets(root)
 if gunOn and tool.ToolTip=='Gun'and now>=(api.NextGun or 0)then
  api.NextGun=now+.15
  for _,item in ipairs(hits)do if api.Shoot(tool,item[2].Position,item[2])then api.Requests+=1 end end
  api.Status=gun.Status
 elseif fruitOn then api.FruitBurst(tool,hits);api.Status='NPC fruit burst active'end
end
function api.Set(key,value)
 assert(type(value)=='boolean','Aura option must be a toggle');options[key]=value
 local enabled=false;for k,v in pairs(options)do if k~='guitar'and v then enabled=true end end
 if enabled and not connection then connection=Scope:Connect(run.Heartbeat,function()local ok,why=pcall(step);if not ok then api.Status=tostring(why):sub(1,140)end end)
 elseif not enabled and connection then connection:Disconnect();connection=nil;api.Status='Off'end
end
function api.Destroy()if connection then connection:Disconnect();connection=nil end;table.clear(options)end;Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
