-- Farm starter: live Quests/GuideModule selection (Devx/Teddy), bounded travel and respawn-safe ownership.
local player=game:GetService('Players').LocalPlayer;local RS=game:GetService('ReplicatedStorage');local run=game:GetService('RunService')
local aura=RequireModule('farm/npc_aura')
local api={Enabled=false,Status='Off',Method='Level quest',Weapon='Melee',TargetName='',Speed=250,Range=80,Kills=0,State={}}
local connection,tween,goal,hold,rootToken;local saved={};local skipped={};local nextScan=0;local nextAttack=0;local nextQuest=0;local questPending=false
local cachedFloor,nextWater=10,0
local questModule,guideModule;local questData,guide;local target,targetHum,lastHealth,progressAt
local groups={Bones={['Reborn Skeleton']=true,['Living Zombie']=true,['Demonic Soul']=true,['Posessed Mummy']=true},['Cake enemies']={['Cookie Crafter']=true,['Cake Guard']=true,['Baking Staff']=true,['Head Baker']=true}}
local function log(message)
 if api.Status==message then return end;api.Status=message
 if api.Window then api.Window:LogAutomation('farm','INFO',message)end
end
local function normalized(name)return tostring(name):gsub('%s*%[Lv%.?%s*%d+%]',''):gsub('%s*%[Boss%]',''):lower()end
local function body()
 local c=player.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local r=c and c:FindFirstChild('HumanoidRootPart')
 if c and h and h.Health>0 and r then return c,h,r end
end
local function cleanup()
 if tween then tween:Cancel();tween=nil end;goal=nil
 if hold then hold:Destroy();hold=nil end
 for part,value in pairs(saved)do if part.Parent then part.CanCollide=value end end;table.clear(saved);rootToken=nil
end
local function position(value)
 if typeof(value)=='Vector3' then return value elseif typeof(value)=='CFrame'then return value.Position end
 if typeof(value)=='Instance'and value:IsA('BasePart')then return value.Position end
end
local function modules()
 local q=RS:FindFirstChild('Quests');local g=RS:FindFirstChild('GuideModule')
 if q and q~=questModule then local ok,data=pcall(require,q);if ok and type(data)=='table'then questModule,questData=q,data end end
 if g and g~=guideModule then local ok,data=pcall(require,g);if ok and type(data)=='table'then guideModule,guide=g,data end end
end
local excluded={BartiloQuest=true,CitizenQuest=true,Trainees=true,TrainingDummyQuest=true}
function api.SelectQuest(data,info,level,team)
 local best
 for _,npc in pairs(info and info.NPCList or{})do
  if type(npc)=='table'and type(npc.Levels)=='table'and type(npc.InternalQuestName)=='string'and not excluded[npc.InternalQuestName]and not(level<15 and((team=='Marines'and npc.InternalQuestName=='BanditQuest1')or(team~='Marines'and npc.InternalQuestName=='MarineQuest')))then
   local stages=data[npc.InternalQuestName]
   for index,required in pairs(npc.Levels)do
    local entry=stages and stages[index];required=tonumber(required)or(entry and tonumber(entry.LevelReq))
    if entry and entry.Name~='Town Raid'and required and required<=level and type(entry.Task)=='table'then
     for mob,count in pairs(entry.Task)do if type(mob)=='string'and tonumber(count)and tonumber(count)>1 and(not best or required>best.Level)then
      local p=position(npc.Position)
      if p then best={Name=npc.InternalQuestName,Index=index,Mob=mob,Level=required,Position=p}end
     end end
    end
   end
  end
 end
 return best
end
local function move(c,r,desired,face)
 if rootToken~=r then cleanup();rootToken=r end
 for _,part in ipairs(c:GetDescendants())do if part:IsA('BasePart')then if saved[part]==nil then saved[part]=part.CanCollide end;part.CanCollide=false end end
 if not hold then hold=Scope:New('BodyVelocity',r);hold.Name='WinterFarmHold';hold.MaxForce=Vector3.new(1e8,1e8,1e8);hold.Velocity=Vector3.zero end
 if os.clock()>=nextWater then nextWater=os.clock()+2;local water=workspace:FindFirstChild('WaterBase-Plane',true);cachedFloor=(water and water.Position.Y or 0)+10 end;local floor=cachedFloor
 desired=Vector3.new(desired.X,math.max(floor,desired.Y),desired.Z)
 if r.Position.Y<floor then r.CFrame=CFrame.new(r.Position.X,floor+.25,r.Position.Z)end
 local distance=(desired-r.Position).Magnitude
 if distance<5 then if tween then tween:Cancel();tween=nil end;if face then r.CFrame=CFrame.lookAt(r.Position,face)end;return true end
 if not tween or tween.PlaybackState~=Enum.PlaybackState.Playing or not goal or(goal-desired).Magnitude>15 then
  if tween then tween:Cancel()end;goal=desired
  local segment=r.Position+(desired-r.Position).Unit*math.min(distance,400)
  tween=Scope.TweenService:Create(r,TweenInfo.new(math.max(.05,(segment-r.Position).Magnitude/api.Speed),Enum.EasingStyle.Linear),{CFrame=face and CFrame.lookAt(segment,face)or CFrame.new(segment)});tween:Play()
 end
 return false
end
local function quest(c,r)
 modules()
 if not questData or not guide or type(guide.Data)~='table'then log('Waiting for live Quests and GuideModule; no old level table is assumed');return end
 local level=player:FindFirstChild('Data');level=level and level:FindFirstChild('Level');level=level and tonumber(level.Value)or 1
 local active=guide.Data.QuestData
 if active and type(active.Task)=='table'and next(active.Task)then for mob,count in pairs(active.Task)do if type(mob)=='string'and tonumber(count)and tonumber(count)>0 then return mob end end;log('Waiting for quest completion');return end
 local selected=api.SelectQuest(questData,guide.Data,level,player.Team and player.Team.Name)
 if not selected then log('No eligible quest giver in the current live guide');return end
 api.State.Quest=selected.Name..' / '..tostring(selected.Index)
 if(r.Position-selected.Position).Magnitude>12 then move(c,r,selected.Position+Vector3.new(0,4,2));log('Quest giver · '..selected.Name);return end
 if not questPending and os.clock()>=nextQuest then
  nextQuest=os.clock()+3;questPending=true;local character=c
  Scope.Task.spawn(function()
   local remotes=RS:FindFirstChild('Remotes');local remote=remotes and remotes:FindFirstChild('CommF_')
   if api.Enabled and player.Character==character and remote then
    local ok,why=pcall(remote.InvokeServer,remote,'StartQuest',selected.Name,selected.Index)
    if not ok then log('Quest request failed · '..tostring(why):sub(1,130))end
   end
   questPending=false
  end)
 end
 log('Waiting for quest confirmation · '..selected.Mob)
end
local function pick(r,name)
 local folder=workspace:FindFirstChild('Enemies');local best,distance;local candidates=folder and folder:GetChildren()or{}
 if api.Method=='Sea NPCs'then local sea=workspace:FindFirstChild('SeaBeasts');for _,model in ipairs(sea and sea:GetChildren()or{})do candidates[#candidates+1]=model end end
 for _,model in ipairs(candidates)do
  local h=model:FindFirstChildOfClass('Humanoid');local part=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart
  local custom=api.Method=='Mastery'or api.Method=='Bosses'or api.Method=='Raid'or api.Method=='Sea NPCs'or api.Method=='Elite hunters'
  local allowed=(custom and(not api.TargetFilter or api.TargetFilter(model)))or(not custom and api.TargetNames and table.find(api.TargetNames,(model.Name:gsub('%s*%[Lv%.?%s*%d+%]',''))))or api.Method=='Nearest NPCs'or(api.Method=='Bones'or api.Method=='Cake enemies')and groups[api.Method][(model.Name:gsub('%s*%[Lv%.?%s*%d+%]',''))]or((api.Method=='Level quest'or api.Method=='Selected NPC')and name and normalized(model.Name)==normalized(name))
  if allowed and not game:GetService('Players'):GetPlayerFromCharacter(model)and h and h.Health>0 and part and(not skipped[model]or skipped[model]<=os.clock())then
   local d=(r.Position-part.Position).Magnitude;if not distance or d<distance then best,distance=model,d end
  end
 end
 return best
end
local function step()
 local c,h,r=body();if not r then cleanup();target=nil;log('Waiting for respawn');return end
 if rootToken and rootToken~=r then cleanup();target=nil end
 if h.Sit then h.Sit=false;pcall(h.ChangeState,h,Enum.HumanoidStateType.Jumping);log('Leaving seat');return end
 local name=api.TargetName
 if api.Method=='Route'then
  local goal=type(api.Destination)=='function'and api.Destination()or api.Destination
  if not goal then log('Waiting for destination to stream');return end
  if move(c,r,goal)then local done=api.OnArrive;api.OnArrive=nil;api.SetEnabled(false);if done then Scope.Task.spawn(done)end end;return
 end
 if api.Method=='Level quest'then name=quest(c,r);if not name then target=nil;return end end
 if api.Method=='Selected NPC'and name==''then log('Choose a Farm NPC name');return end
 local now=os.clock();local th=target and target:FindFirstChildOfClass('Humanoid');local tr=target and(target:FindFirstChild('HumanoidRootPart')or target.PrimaryPart)
 if not target or not target.Parent or not th or th.Health<=0 or not tr then
  if th and th.Health<=0 then api.Kills+=1 end;target=nil
  if now<nextScan then return end;nextScan=now+.3
  target=pick(r,name);th=target and target:FindFirstChildOfClass('Humanoid');tr=target and(target:FindFirstChild('HumanoidRootPart')or target.PrimaryPart)
  if not target then
   local origin=workspace:FindFirstChild('_WorldOrigin');local spawns=origin and origin:FindFirstChild('EnemySpawns');local closest,distance
   for _,spawn in ipairs(spawns and spawns:GetChildren()or{})do if spawn:IsA('BasePart')and name and normalized(spawn.Name)==normalized(name)then local d=(spawn.Position-r.Position).Magnitude;if not distance or d<distance then closest,distance=spawn,d end end end
   if not closest and api.TargetNames then for _,spawn in ipairs(spawns and spawns:GetChildren()or{})do if spawn:IsA('BasePart')and table.find(api.TargetNames,(spawn.Name:gsub('%s*%[Lv%.?%s*%d+%]','')))then local d=(spawn.Position-r.Position).Magnitude;if not distance or d<distance then closest,distance=spawn,d end end end end
   local waitGoal=api.GetWaitGoal and api.GetWaitGoal()
   if closest then move(c,r,closest.Position+Vector3.new(0,15,0))elseif waitGoal then move(c,r,waitGoal)end
   log('Waiting for NPC spawns · '..tostring(name~=''and name or api.Method));return
  end
  targetHum=th;lastHealth=th.Health;progressAt=now
 end
 api.State.Target=target
 local desired=tr.Position+Vector3.new(0,12,4)
 if(r.Position-tr.Position).Magnitude>api.Range then move(c,r,desired,tr.Position);progressAt=now;log('Travelling · '..target.Name);return end
 move(c,r,desired,tr.Position)
 if th.Health<lastHealth then progressAt=now end;lastHealth=th.Health
 if now-progressAt>12 then skipped[target]=now+30;log('No damage after 12s; skipping '..target.Name);target=nil;return end
 local weapon=api.Method=='Mastery'and th.Health/math.max(th.MaxHealth or th.Health,1)*100<=(api.FinishHealth or 25)and(api.Finisher or'Blox Fruit')or api.Weapon
 local tool=c:FindFirstChildOfClass('Tool')
 if not tool or tool.ToolTip~=weapon then
  local bag=player:FindFirstChild('Backpack');tool=nil
  for _,item in ipairs(bag and bag:GetChildren()or{})do if item:IsA('Tool')and item.ToolTip==weapon then tool=item;break end end
  if tool then h:EquipTool(tool)else log('Missing '..weapon..' weapon');return end
 end
 if now<nextAttack or c:GetAttribute('Busy')==true then return end;nextAttack=now+.15
 if weapon=='Gun'then aura.Shoot(tool,tr.Position,target:FindFirstChild('Head')or tr)elseif weapon=='Blox Fruit'then aura.FruitBurst(tool,{{target,target:FindFirstChild('Head')or tr}})else pcall(tool.Activate,tool)end
 log('Farming · '..target.Name)
end
function api.SetEnabled(value)
 local wasEnabled=api.Enabled;api.Enabled=value==true
 if not api.Enabled and api.Window and api.Window.SyncFeatureState then local control=api.Window:ResolveControl('Auto farm');if control then control:Set(false,true)end;api.Window:SyncFeatureState('Auto farm',false)end
 if connection then connection:Disconnect();connection=nil end
 if not api.Enabled then cleanup();target=nil;api.State.Target=nil;log('Off');if wasEnabled and api.OnDisabled then pcall(api.OnDisabled)end;return end
 log('Starting '..api.Method)
 local elapsed=0;connection=Scope:Connect(run.Heartbeat,function(dt)
  elapsed+=dt;if elapsed<.1 then return end;elapsed=0
  local ok,why=pcall(step);if not ok then cleanup();target=nil;log('Recovering · '..tostring(why):sub(1,160))end
 end)
end
function api.Dispatch(key,value,window)
 api.Window=window
 if key=='enabled'then api.SetEnabled(value)
 elseif key=='method'then api.Method=value;api.TargetNames=nil;api.TargetFilter=nil;api.GetWaitGoal=nil;api.OnArrive=nil;api.State.Target=nil;target=nil;cleanup()
 elseif key=='weapon'then api.Weapon=value
 elseif key=='target'then api.TargetName=tostring(value);target=nil;cleanup()
 elseif key=='speed'then api.Speed=math.clamp(value,50,500)
 elseif key=='range'then api.Range=math.clamp(value,20,200)
 elseif key=='status'then window:Notify('Farm',api.Status..' · NPC defeats: '..api.Kills)end
end
function api.Destroy()api.SetEnabled(false)end;Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
