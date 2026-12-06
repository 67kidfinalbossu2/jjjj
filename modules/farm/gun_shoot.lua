-- Darling's GuitarShoot route, with scoped async calls and one outstanding request per remote.
local player=game:GetService('Players').LocalPlayer;local RS=game:GetService('ReplicatedStorage')
local api={Bypass=true,Requests=0,Status='Ready'}
local pending=setmetatable({},{__mode='k'});local alive=true
local function request(remote,...)
 if pending[remote]then return true end
 local args=table.pack(...);local char=player.Character;pending[remote]=true
 Scope.Task.spawn(function()
  if alive and player.Character==char and remote.Parent then
   local ok,why=pcall(remote.InvokeServer,remote,table.unpack(args,1,args.n));if alive then api.Status=ok and'Shot requested'or tostring(why):sub(1,120)end
  end
  pending[remote]=nil
 end)
 api.Requests+=1;return true
end
function api.GuitarShoot(pos,guitar)
 if not pos then return false end
 if api.Bypass then
  local char=player.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
  if hum then
   local blanks,all={},{}
   for _,v in ipairs(hum:GetChildren())do if v:IsA('RemoteFunction')then all[#all+1]=v;if v.Name:match('^%s*$')then blanks[#blanks+1]=v end end end
   local list=#blanks>0 and blanks or all
   if #list>0 then for _,rf in ipairs(list)do request(rf,'TAP',pos)end;return true end
  end
  local remote=guitar and guitar:FindFirstChild('RemoteEvent')
  if remote and remote:IsA('RemoteEvent')then local ok=pcall(remote.FireServer,remote,'TAP',pos);if ok then api.Requests+=1;return true end end
 end
 local events=RS:FindFirstChild('Events');local shoot=events and events:FindFirstChild('ShootSoulGuitar')
 if shoot and shoot:IsA('BindableFunction')then local ok=pcall(shoot.Invoke,shoot,pos);if ok then api.Requests+=1;return true end end
 if type(GuitarTap)=='function'then return GuitarTap(pos)==true end
 api.Status='No compatible Guitar M1 route';return false
end
function api.Shoot(tool,pos,head)
 if not alive or not tool or not pos then return false end
 local name=tool.Name:lower()
 if name:find('guitar',1,true)then return api.GuitarShoot(pos,tool)end
 local remote=tool:FindFirstChild('RemoteFunctionShoot')
 if remote and remote:IsA('RemoteFunction')then return request(remote,pos,head)end
 local click=tool:FindFirstChild('LeftClickRemote')
 if click and click:IsA('RemoteEvent')then local ok=pcall(click.FireServer,click,pos);if ok then api.Requests+=1;return true end end
 local ok=pcall(tool.Activate,tool);if ok then api.Requests+=1 end;return ok
end
function api.Destroy()alive=false end;Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
