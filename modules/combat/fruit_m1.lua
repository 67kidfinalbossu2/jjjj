-- Shared native fruit M1: aim at the target, then use Dragon Fury's working click/hit packet shape.
local player=game:GetService('Players').LocalPlayer;local RS=game:GetService('ReplicatedStorage')
local api={};local attack,hit,nextScan=nil,nil,0
local function remotes()
 if attack and hit and attack.Parent and hit.Parent then return attack,hit end
 attack,hit=nil,nil;if os.clock()<nextScan then return end;nextScan=os.clock()+1
 local modules=RS:FindFirstChild('Modules');local net=(modules and modules:FindFirstChild('Net'))or RS:FindFirstChild('Net')
 for _,folder in pairs({net,RS:FindFirstChild('Remotes'),RS:FindFirstChild('Common'),RS})do
  attack=attack or folder:FindFirstChild('RE/RegisterAttack')or folder:FindFirstChild('RegisterAttack')
  hit=hit or folder:FindFirstChild('RE/RegisterHit')or folder:FindFirstChild('RegisterHit')
 end
 return attack,hit
end
function api.Busy(char)
 if not char then return true end
 for _,name in ipairs({'Busy','UsingSkill','isUsingSkill'})do if char:GetAttribute(name)==true then return true end end
 local busy,stun=char:FindFirstChild('Busy'),char:FindFirstChild('Stun')
 return(busy and busy.Value==true)or(stun and(tonumber(stun.Value)or 0)>0)or false
end
function api.Fire(tool,target,hits)
 local char=player.Character;local root=char and char:FindFirstChild('HumanoidRootPart');local hum=char and char:FindFirstChildOfClass('Humanoid')
 if not root or not hum or hum.Health<=0 then return false,'Waiting for character'end
 if not tool or tool.Parent~=char or tool.ToolTip=='Gun'then return false,'Waiting for an equipped fruit or melee weapon'end
 if api.Busy(char)then return false,'Waiting for current action'end
 if not target or not target.Parent or not hits or#hits==0 then return false,'No NPC in range'end
 local direction=target.Position-root.Position;if direction.Magnitude<.001 then return false,'Target overlaps character'end
 pcall(function()tool:SetAttribute('LocalOverheat',0);tool:SetAttribute('Cooldown',0)end)
 local click=tool:FindFirstChild('LeftClickRemote')or tool:FindFirstChild('ClickRemote');local sent=false;local reason
 if click and click:IsA('RemoteEvent')then
  local ok,why=pcall(click.FireServer,click,direction.Unit,1);sent=ok;if not ok then reason=tostring(why)end
 else local ok,why=pcall(tool.Activate,tool);sent=ok;if not ok then reason=tostring(why)end end
 local a,h=remotes()
 if a and h then
  local ok,why=pcall(function()a:FireServer(.15);h:FireServer(hits[1][2],hits)end)
  sent=sent or ok;if not ok then reason=tostring(why)end
 end
 return sent,sent and'M1 requested'or(reason or'No compatible fruit M1 path')
end
return api
