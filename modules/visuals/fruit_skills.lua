-- Local, finite native effects. Payloads follow the supplied game effect sources.
local RS=game:GetService('ReplicatedStorage')
local player=game:GetService('Players').LocalPlayer
local presets={['Flame eruption']='FlameEruption',['Flame burst']='FlameExplosionMesh',['Ice burst']='IceRockExplosion',['Light arrow']='LightArrow',['Magma hound']='MagmaC'}
local api={Selected='Flame eruption'}
local anchor,timer;local generation=0;local busy=false
function api.Select(name)assert(presets[name],'Unknown fruit preview.');api.Selected=name end
function api.Reset()
 generation+=1;busy=false
 if timer then task.cancel(timer);timer=nil end
 if anchor then anchor:Destroy();anchor=nil end
end
function api.Play()
 assert(not busy,'Wait for the current fruit preview to finish.')
 local char=player.Character;local root=char and char:FindFirstChild('HumanoidRootPart')
 assert(root and workspace.CurrentCamera,'Wait for your character and camera.')
 local module=RS:FindFirstChild('Effect');assert(module,'The game effect module is unavailable.')
 local effect=require(module);local name=presets[api.Selected]
 local origin=CFrame.lookAt(root.Position+Vector3.new(0,2,0),root.Position+Vector3.new(0,2,0)+workspace.CurrentCamera.CFrame.LookVector)
 local destination=origin*CFrame.new(0,0,-60)
 local payload
 if name=='FlameEruption'or name=='LightArrow'then
  local util=RS:FindFirstChild('Util');assert(util,'The game effect clock is unavailable.')
  local clock=require(util).MasterClock;assert(clock and clock.GetTime,'The game effect clock is unavailable.')
  local timestamp=clock:GetTime()
  if name=='FlameEruption'then payload={Position=destination.Position,Length=60,Scale=30,Duration=.7,Timestamp=timestamp}
  else payload={CFrame=origin,TargetCFrame=destination,Timestamp=timestamp}end
 elseif name=='MagmaC'then
  anchor=Instance.new('Part');anchor.Name='WinterSoulMagmaPreview';anchor.Anchored=true;anchor.Transparency=1
  anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.Size=Vector3.new(7,7,18)
  anchor.CFrame=destination;anchor.Parent=workspace
  payload={Anchor=anchor,Size=anchor.Size,Duration=.6,Rate=.1}
 else payload={CFrame=destination,Scale=25,Duration=.75}end
 busy=true;local token=generation
 local ok,err=pcall(function()effect.new(name):play(payload)end)
 if not ok then api.Reset();error(err,0)end
 timer=task.delay(3,function()if generation==token then timer=nil;api.Reset()end end)
end
api.Destroy=api.Reset
Scope:Connect(player.CharacterRemoving,api.Reset);Scope.Hooks[#Scope.Hooks+1]=api.Reset
return api
