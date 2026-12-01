-- Supplied Dragon M1 visual invocation. No attack remote or input boost.
local player=game:GetService('Players').LocalPlayer
local api={};local active;local serial=0
function api.Reset()
 serial+=1
 if active then active.Hold.Value=false;for _,o in ipairs(active.Values)do o:Destroy()end;active=nil end
end
function api.Play()
 local char=assert(player.Character,'Wait for your character.');local root=assert(char:FindFirstChild('HumanoidRootPart'),'Character root is not ready.')
 local module=game:GetService('ReplicatedStorage'):FindFirstChild('Effect');assert(module,'The game effect module is unavailable.')
 local effect=require(module);local camera=workspace.CurrentCamera
 api.Reset();local token=serial
 local hold=Instance.new('BoolValue');hold.Value=true
 local mouse=Instance.new('Vector3Value');mouse.Value=root.Position+camera.CFrame.LookVector*100
 local aim=Instance.new('Vector3Value');aim.Value=mouse.Value
 active={Hold=hold,Values={hold,mouse,aim}}
 local ok,err=pcall(function()effect.new('Dragon2.Transformed.M1'):play({MaxDistance=15000000,Lifetime=5,FadeIn=.005,FadeOut=2,percentageofMax=2,realMaxDistance=15000000,player=player,Character={FindFirstChild=function()return root end},Head=root,position=root.Position,Mouse=mouse,Holding=hold,headAim=aim})end)
 if not ok then api.Reset();error(err,0)end
 task.delay(3,function()if token==serial and active then hold.Value=false end end)
 task.delay(8,function()if token==serial then api.Reset()end end)
end
Scope:Connect(player.CharacterRemoving,api.Reset);Scope.Hooks[#Scope.Hooks+1]=api.Reset
api.Destroy=api.Reset
return api
