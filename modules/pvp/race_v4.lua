-- Native V4 activation, with the supplied Kit's two-second retry interval.
local players=game:GetService('Players');local rs=game:GetService('ReplicatedStorage')
local api={Enabled=false,Status='Off'};local player=players.LocalPlayer
local links={};local heartbeat;local last=-math.huge;local lastChar
local function request()
 if not api.Enabled then return false end
 local char=player.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
 if char~=lastChar then lastChar=char;last=-math.huge end
 local energy=char and char:FindFirstChild('RaceEnergy');local trans=char and char:FindFirstChild('RaceTransformed')
 if not hum or hum.Health<=0 then api.Status='Waiting for character';return false end
 if trans and trans.Value==true then api.Status='V4 active';return false end
 if not energy or(tonumber(energy.Value)or 0)<1 then api.Status='Waiting for charge';return false end
 if os.clock()-last<2 then return false end
 local events=rs:FindFirstChild('Events');local event=events and events:FindFirstChild('ActivateRaceV4')
 last=os.clock()
 local ok,why=pcall(function()
  if event and event:IsA('BindableEvent')then event:Fire();return end
  local remotes=rs:FindFirstChild('Remotes');local comm=remotes and remotes:FindFirstChild('CommE')
  assert(comm,'Native V4 activation is unavailable');comm:FireServer('ActivateAwakening',true)
 end)
 api.Status=ok and'Activation requested'or tostring(why);return ok
end
local function bind(char)
 for _,link in ipairs(links)do link:Disconnect()end;table.clear(links)
 if not api.Enabled or not char then return end
 local function watch(item)
  if item.Name=='RaceEnergy'or item.Name=='RaceTransformed'then
   links[#links+1]=Scope:Connect(item:GetPropertyChangedSignal('Value'),request)
  end
 end
 for _,item in ipairs(char:GetChildren())do watch(item)end
 links[#links+1]=Scope:Connect(char.ChildAdded,function(item)watch(item);request()end)
 request()
end
function api.SetEnabled(on)
 api.Enabled=on==true
 if heartbeat then heartbeat:Disconnect();heartbeat=nil end
 bind(player.Character)
 if on then
  local elapsed=0;heartbeat=Scope:Connect(game:GetService('RunService').Heartbeat,function(dt)
   elapsed+=dt;if elapsed>=.25 then elapsed=0;request()end
  end)
 else api.Status='Off'end
end
Scope:Connect(player.CharacterAdded,bind)
Scope:Connect(player.CharacterRemoving,function()bind(nil)end)
api.Destroy=function()api.SetEnabled(false)end
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
