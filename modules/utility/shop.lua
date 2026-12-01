-- Native requests found in the supplied local shop/dialogue implementations.
-- Calls run only on an explicit button press; the game enforces cost and prerequisites.
local RS=game:GetService('ReplicatedStorage');local api={};local busy=false
function api.Run(action)
 if busy then return 'A shop request is already in progress.'end
 local allowed={stats=true,race=true,cyborg=true,ghoul=true,draco=true};assert(allowed[action],'Unknown shop action.')
 busy=true
 local ok,result=pcall(function()
  if action=='draco'then
   local net=require(RS:WaitForChild('Modules'):WaitForChild('Net'))
   return net:RemoteFunction('InteractDragonQuest'):InvokeServer({NPC='Dragon Wizard',Command='DragonRace'})
  end
  local remote=RS:WaitForChild('Remotes'):WaitForChild('CommF_')
  if action=='stats'then remote:InvokeServer('BlackbeardReward','Refund','1');return remote:InvokeServer('BlackbeardReward','Refund','2')
  elseif action=='race'then return remote:InvokeServer('BlackbeardReward','Reroll','2')
  elseif action=='cyborg'then return remote:InvokeServer('CyborgTrainer','Buy')
  elseif action=='ghoul'then remote:InvokeServer('Ectoplasm','BuyCheck',4);return remote:InvokeServer('Ectoplasm','Change',4)end
 end)
 busy=false
 if not ok then error(result,0)end
 if result==false then return 'The game declined the request. Check its current requirements.'end
 return result~=nil and('Game response: '..tostring(result))or'Request sent to the game.'
end
return api
