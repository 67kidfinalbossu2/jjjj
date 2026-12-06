-- Scoped Farm hub adapters. Native commands and mob groups are from the supplied Devx/Teddy/Quantum references.
local P=game:GetService('Players');local player=P.LocalPlayer;local RS=game:GetService('ReplicatedStorage')
local data=RequireModule('farm/data');local farm=RequireModule('farm/farm_controller');local run=game:GetService('RunService')
local api={Config={Material='Bones',Boss='Any boss',Finisher='Blox Fruit',FinishHealth=25,Raid='Flame',SeaTarget='Terrorshark',Style='Dark Step',Stat='Melee',Batch=3,Fruit='',AutoStats=false,AutoStore=false},Status='Ready'}
local window,connection;local pending=false;local alive=true;local lastStore=setmetatable({},{__mode='k'});local nextStats,nextStore=0,0
local names={material_enabled='Farm material',boss_enabled='Farm bosses',mastery_enabled='Farm mastery',raid_enabled='Clear raid islands',sea_enabled='Farm sea NPCs',elite_enabled='Farm elite hunters'}
local function panel(id,text,level)
 api.Status=text
 if window then window:LogAutomation('farm',level or'INFO',text)end
 local callback=_G.WinterSoulFarmPanels and _G.WinterSoulFarmPanels[id];if callback then callback(text)end
end
local function sync(name,value)
 if not window then return end;local c=window:ResolveControl(name);if c then c:Set(value,true)end;window:SyncFeatureState(name,value)
end
local function clearPreset()
 for _,name in pairs(names)do sync(name,false)end;api.Active=nil
end
farm.OnDisabled=clearPreset
local function root(model)return model and(model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart)end
local function clean(name)return tostring(name):gsub('%s*%[Lv%.?%s*%d+%]',''):gsub('%s*%[Boss%]',''):gsub('%s*%[Raid Boss%]','')end
local function bosses()
 local out,known={},{}
 local q=RS:FindFirstChild('Quests');if q then local ok,quests=pcall(require,q);if ok and type(quests)=='table'then for _,stages in pairs(quests)do if type(stages)=='table'then for _,stage in pairs(stages)do if type(stage)=='table'then for name,count in pairs(stage.Task or{})do if tonumber(count)==1 then known[name]=true end end end end end end end end
 local locations=workspace:FindFirstChild('_WorldOrigin');locations=locations and locations:FindFirstChild('EnemySpawns')
 for _,folder in pairs({workspace:FindFirstChild('Enemies'),locations,RS})do for _,model in ipairs(folder:GetChildren())do if model.Name:find('Boss',1,true)or model:GetAttribute('IsBoss')then known[clean(model.Name)]=true end end end
 for name in pairs(known)do out[#out+1]=name end;table.sort(out);return out,known
end
local function raidIsland()
 local origin=workspace:FindFirstChild('_WorldOrigin');local locations=origin and origin:FindFirstChild('Locations');local best,index
 for _,part in ipairs(locations and locations:GetChildren()or{})do local n=tonumber(part.Name:match('Island%s*(%d+)'));if n and part:IsA('BasePart')and(not index or n>index)then best,index=part,n end end
 return best,index
end
local function raidActive()
 if player:GetAttribute('IslandRaiding')==true then return true end
 local gui=player:FindFirstChildOfClass('PlayerGui');local main=gui and gui:FindFirstChild('Main');local timer=main and main:FindFirstChild('RaidTimer',true)
 return timer and timer.Visible==true or false
end
local function request(id,description,args,format)
 if pending then panel(id,'Waiting for the previous native request','WARN');return false end
 pending=true;panel(id,description)
 Scope.Task.spawn(function()
  local remotes=RS:FindFirstChild('Remotes');local rf=remotes and remotes:FindFirstChild('CommF_')
  local ok,result=pcall(function()assert(rf,'Native request service unavailable');return rf:InvokeServer(table.unpack(args,1,args.n or#args))end)
  pending=false;if not alive then return end
  if not ok then panel(id,'Request failed · '..tostring(result):sub(1,160),'ERROR')
  elseif format then local good,text=pcall(format,result);panel(id,good and text or('Unexpected native response · '..tostring(text):sub(1,120)),good and'INFO'or'WARN')
  else panel(id,'Game response · '..tostring(result))end
 end)
 return true
end
local function listing(value)
 if type(value)~='table'then return tostring(value)end
 local lines={};for name,row in pairs(value)do if type(row)=='number'then lines[#lines+1]=tostring(name)..' ×'..row elseif type(row)=='table'then lines[#lines+1]=tostring(row.Name or row.Type or'Item')..(row.Count and(' ×'..row.Count)or'')..(row.OnSale~=nil and(row.OnSale and' · On sale'or' · Unavailable')or'')..(row.Price and(' · $'..row.Price)or'')end;if #lines>=35 then break end end
 table.sort(lines);return#lines>0 and table.concat(lines,'\n')or'No matching inventory entries'
end
local function begin(key,method,id)
 farm.Dispatch('method',method,window);clearPreset();api.Active=key
 if key=='material_enabled'then farm.TargetNames=data.Materials[api.Config.Material]
 elseif key=='boss_enabled'then local _,known=bosses();farm.TargetFilter=function(m)return api.Config.Boss=='Any boss'and(known[clean(m.Name)]or m.Name:find('Boss',1,true)~=nil)or clean(m.Name)==api.Config.Boss end
 elseif key=='mastery_enabled'then farm.Finisher=api.Config.Finisher;farm.FinishHealth=api.Config.FinishHealth
 elseif key=='elite_enabled'then farm.TargetNames={'Diablo','Deandre','Urban'};farm.TargetFilter=function(m)return table.find(farm.TargetNames,clean(m.Name))~=nil end
 elseif key=='sea_enabled'then farm.TargetNames={api.Config.SeaTarget};farm.TargetFilter=function(m)return clean(m.Name):lower():gsub('%s',''):find(api.Config.SeaTarget:lower():gsub('%s',''),1,true)~=nil end
 elseif key=='raid_enabled'then
  farm.TargetFilter=function(m)local island=raidIsland();local r=root(m);return raidActive()and island and r and(r.Position-island.Position).Magnitude<700 end
  farm.GetWaitGoal=function()local island=raidIsland();return raidActive()and island and(island.Position+Vector3.new(0,35,0))or nil end
 end
 farm.Dispatch('enabled',true,window);sync('Auto farm',true);if names[key]then sync(names[key],true)end
 panel(id,'Started · '..method)
end
local function equipped()
 local lines={}
 for _,folder in pairs({player.Character,player:FindFirstChildOfClass('Backpack')})do for _,tool in ipairs(folder:GetChildren())do if tool:IsA('Tool')then local lv=tool:FindFirstChild('Level');lines[#lines+1]=tool.Name..' · '..tostring(tool.ToolTip)..' · mastery '..tostring(lv and lv.Value or'?')end end end
 return#lines>0 and table.concat(lines,'\n')or'No weapons available'
end
local function stats()
 local d=player:FindFirstChild('Data');local result={'Available points · '..tostring(d and d:FindFirstChild('Points')and d.Points.Value or 0)}
 local s=d and d:FindFirstChild('Stats');for _,key in ipairs({'Melee','Defense','Sword','Gun','Demon Fruit'})do local v=s and s:FindFirstChild(key);local lv=v and v:FindFirstChild('Level');result[#result+1]=key..' · '..tostring(lv and lv.Value or 0)end
 return table.concat(result,'\n')
end
local function allocate()
 local d=player:FindFirstChild('Data');local points=d and d:FindFirstChild('Points');local n=points and tonumber(points.Value)or 0
 if n<1 then return false end
 return request('FarmStats','Allocating '..api.Config.Stat,{'AddPoint',api.Config.Stat,math.min(n,api.Config.Batch)})
end
local function store()
 local bag=player:FindFirstChildOfClass('Backpack')
 for _,tool in ipairs(bag and bag:GetChildren()or{})do
  if tool:IsA('Tool')and tool.Name:match(' Fruit$')and os.clock()>=(lastStore[tool]or 0)then
   local name=tool.Name:gsub(' Fruit$','');local aliases={['Bird: Phoenix']='Bird-Bird: Phoenix',['Bird: Falcon']='Bird-Bird: Falcon',['Human: Buddha']='Human-Human: Buddha'}
   lastStore[tool]=os.clock()+30;return request('FarmFruits','Storing '..tool.Name,{'StoreFruit',aliases[name]or(name..'-'..name)})
  end
 end
 return false
end
local function monitor()
 if connection then connection:Disconnect();connection=nil end
 if not api.Config.AutoStats and not api.Config.AutoStore then return end
 local elapsed=0;connection=Scope:Connect(run.Heartbeat,function(dt)
  elapsed+=dt;if elapsed<1 then return end;elapsed=0;if pending then return end
  local now=os.clock()
  if api.Config.AutoStats and now>=nextStats then nextStats=now+2;if allocate()then return end end
  if api.Config.AutoStore and now>=nextStore then nextStore=now+3;store()end
 end)
end
local function summonPart()
 local map=workspace:FindFirstChild('Map');local summon=map and map:FindFirstChild('RaidSummon2',true);local click=summon and summon:FindFirstChildWhichIsA('ClickDetector',true)
 return click,click and click.Parent
end
function api.Dispatch(id,key,value,w)
 window=w
 local cfg=api.Config
 local options={material='Material',boss='Boss',finisher='Finisher',finish_health='FinishHealth',raid='Raid',sea_target='SeaTarget',style='Style',stat='Stat',stat_batch='Batch',fruit_name='Fruit'}
 if options[key]then cfg[options[key]]=value;if api.Active then farm.TargetNames=api.Active=='material_enabled'and data.Materials[cfg.Material]or farm.TargetNames;farm.Finisher=cfg.Finisher;farm.FinishHealth=cfg.FinishHealth end;return end
 local methods={material_enabled='Materials',boss_enabled='Bosses',mastery_enabled='Mastery',raid_enabled='Raid',sea_enabled='Sea NPCs',elite_enabled='Elite hunters'}
 if methods[key]then if value then begin(key,methods[key],id)elseif api.Active==key then farm.SetEnabled(false);clearPreset()end;return end
 if key=='auto_stats'or key=='auto_store'then cfg[key=='auto_stats'and'AutoStats'or'AutoStore']=value==true;monitor();return end
 if key=='refresh_bosses'then local list=bosses();table.insert(list,1,'Any boss');local c=window:ResolveControl('Boss');if c then c:SetOptions(list,table.find(list,cfg.Boss)and cfg.Boss or'Any boss',true)end;panel(id,table.concat(list,'\n'))
 elseif key=='boss_status'then local list=bosses();panel(id,'Selected · '..cfg.Boss..'\nKnown bosses · '..math.max(0,#list)..'\n'..farm.Status)
 elseif key=='inventory'or key=='materials_inventory'then request(id,'Reading inventory',{'getInventory'},function(rows)
  if key=='materials_inventory'and type(rows)=='table'then local materials={};for _,row in pairs(rows)do if type(row)=='table'and(row.Type=='Material'or data.Materials[row.Name])then materials[#materials+1]=row end end;return listing(materials)end;return listing(rows)
 end)
 elseif key=='stored_fruits'then request(id,'Reading stored fruits',{'getInventoryFruits'},listing)
 elseif key=='fruit_stock'then request(id,'Reading fruit stock',{'GetFruits'},listing)
 elseif key=='buy_fruit'then assert(cfg.Fruit~='','Enter the fruit storage name first');request(id,'Buying '..cfg.Fruit..' with Beli',{'PurchaseRawFruit',cfg.Fruit,false})
 elseif key=='store_fruits'then if not store()then panel(id,'No unstored physical fruit in your Backpack')end
 elseif key=='buy_style'then request(id,'Requesting '..cfg.Style,{assert(data.Styles[cfg.Style],'Choose a style')})
 elseif key=='bones_roll'then request(id,'Requesting a bones reward',{'Bones','Buy',1,1})
 elseif key=='buy_chip'then request(id,'Requesting '..cfg.Raid..' chip',{'RaidsNpc','Select',cfg.Raid})
 elseif key=='raid_status'then local island,n=raidIsland();panel(id,'Raid active · '..tostring(raidActive())..'\nIsland · '..tostring(n or'None')..'\n'..farm.Status)
 elseif key=='raid_lobby'or key=='summon_raid'then
  local click,part=summonPart();assert(part and part:IsA('BasePart'),'The raid summon must be streamed before travelling to it')
  if key=='summon_raid'then assert(type(fireclickdetector)=='function','This executor has no native click-detector support')end
  begin(nil,'Route',id);farm.Destination=part.Position+Vector3.new(0,4,2)
  farm.OnArrive=function()if key=='summon_raid'and click.Parent then fireclickdetector(click);panel(id,'Raid summon requested')else panel(id,'Arrived at raid summon')end end
 elseif key=='allocate_once'then if not allocate()then panel(id,'No stat points available')end
 elseif key=='stats_status'then panel(id,stats())
 elseif key=='mastery_status'then panel(id,equipped())
 elseif key=='quest_status'then local m=RS:FindFirstChild('GuideModule');local ok,g=pcall(require,m);panel(id,ok and listing(g.Data and g.Data.QuestData and g.Data.QuestData.Task)or'Quest guide unavailable')
 elseif key=='second_progress'then request(id,'Reading Second Sea progress',{'DressrosaQuestProgress','Dressrosa'})
 elseif key=='third_progress'then request(id,'Reading Third Sea progress',{'ZQuestProgress','Check'})
 elseif key=='bartilo_progress'then request(id,'Reading Bartilo progress',{'BartiloQuestProgress','Bartilo'})
 elseif key=='citizen_progress'then request(id,'Reading Citizen progress',{'CitizenQuestProgress','Citizen'})
 elseif key=='sea_status'then local lines={};for _,name in ipairs({'MysticIsland','KitsuneIsland','PrehistoricIsland','SeaBeasts','Sea Beast'})do local m=workspace:FindFirstChild(name,true);lines[#lines+1]=name..' · '..(m and'Visible to client'or'Not streamed')end;panel(id,table.concat(lines,'\n'))
 elseif key=='combat_status'then local a=RequireModule('farm/npc_aura');panel(id,a.Status..'\nRequested attacks · '..a.Requests..'\n'..farm.Status)
 elseif key=='overview'then panel(id,farm.Status..' · NPC defeats '..farm.Kills)
 elseif key=='stop'then farm.SetEnabled(false);clearPreset()end
end
function api.Stop()
 farm.SetEnabled(false);clearPreset();api.Config.AutoStats=false;api.Config.AutoStore=false;monitor()
end
function api.Destroy()api.Stop();alive=false end
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
