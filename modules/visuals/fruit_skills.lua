-- Native local fruit effects. Finite preview sessions never send attack requests.
local RS=game:GetService('ReplicatedStorage')
local player=game:GetService('Players').LocalPlayer
local presets={['Flame eruption']='FlameEruption',['Flame burst']='FlameExplosionMesh',['Ice burst']='IceRockExplosion',['Light arrow']='LightArrow',['Magma hound']='MagmaC'}
local api={Selected='Flame eruption',Duration=8,Scale=40,Active=false}
local anchor,timer;local generation=0
function api.Select(name)assert(presets[name],'Unknown fruit preview.');api.Selected=name end
function api.SetDuration(value)api.Duration=math.clamp(tonumber(value)or 8,3,20)end
function api.SetScale(value)api.Scale=math.clamp(tonumber(value)or 40,10,80)end
function api.Reset()
 generation+=1;api.Active=false
 if timer then task.cancel(timer);timer=nil end
 if anchor then anchor:Destroy();anchor=nil end
end
function api.Play()
 assert(not api.Active,'Stop the current fruit preview before starting another.')
 local char=player.Character;local root=char and char:FindFirstChild('HumanoidRootPart')
 assert(root and workspace.CurrentCamera,'Wait for your character and camera.')
 local module=RS:FindFirstChild('Effect');assert(module,'The game effect module is unavailable.')
 local effect=require(module);local name=presets[api.Selected];local duration=api.Duration
 local origin=CFrame.lookAt(root.Position+Vector3.new(0,2,0),root.Position+Vector3.new(0,2,0)+workspace.CurrentCamera.CFrame.LookVector)
 local destination=origin*CFrame.new(0,0,-28)
 local clock
 if name=='FlameEruption'or name=='LightArrow'then
  local util=RS:FindFirstChild('Util');assert(util,'The game effect clock is unavailable.')
  clock=require(util).MasterClock;assert(clock and clock.GetTime,'The game effect clock is unavailable.')
 end
 if name=='MagmaC'then
  anchor=Instance.new('Part');anchor.Name='WinterSoulMagmaPreview';anchor.Anchored=true;anchor.Transparency=1
  anchor.CanCollide=false;anchor.CanTouch=false;anchor.CanQuery=false;anchor.Size=Vector3.new(7,7,18)*(api.Scale/25)
  anchor.CFrame=destination;anchor.Parent=workspace
 end
 api.Active=true;local token=generation;local started=os.clock()
 local function emit()
  if name=='FlameEruption'then return {Position=destination.Position,Length=60,Scale=api.Scale,Duration=2.4,Timestamp=clock:GetTime()}
  elseif name=='LightArrow'then return {CFrame=origin,TargetCFrame=origin*CFrame.new(0,0,-250),Timestamp=clock:GetTime()}
  elseif name=='MagmaC'then return {Anchor=anchor,Size=anchor.Size,Duration=duration,Rate=math.max(.3,duration/32)}
  else return {CFrame=destination,Scale=api.Scale,Duration=2.4}end
 end
 local function pulse()
  if token~=generation or not api.Active then return end;timer=nil
  if not root.Parent or player.Character~=char or os.clock()-started>=duration then api.Reset();return end
  local ok,err=pcall(function()effect.new(name):play(emit())end)
  if not ok then api.Reset();error(err,0)end
  local interval=name=='MagmaC'and duration or(name=='IceRockExplosion'and 1.2 or 2.4)
  local remaining=math.max(0,duration-(os.clock()-started))
  timer=task.delay(math.min(interval,remaining),pulse)
 end
 pulse()
end
api.Destroy=api.Reset
Scope:Connect(player.CharacterRemoving,api.Reset);Scope.Hooks[#Scope.Hooks+1]=api.Reset
return api
