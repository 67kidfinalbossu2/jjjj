-- Winter Soul optional target policy BEGIN
-- A separate coordinator may narrow eligibility; the original validation always runs first.
local kitTargetBeforePolicy=isTargetValid
local kitTargetPolicy
isTargetValid=function(who,...)
 local valid,distance,char,root=kitTargetBeforePolicy(who,...)
 if not valid then return false end
 if kitTargetPolicy then
  local ok,allowed=pcall(kitTargetPolicy,who)
  if not ok or allowed~=true then return false end
 end
 return valid,distance,char,root
end
local function canKitBoard(who)
 if not who or who==LocalPlayer or not hasPvPEnabled(who)then return false end
 if userSkipped[who]and tick()<userSkipped[who]then return false end
 if Settings.TeamCheck and not isEnemy(who)then return false end
 if not(getPlayerLevel(who)>=Settings.MinLevel or getPlayerBounty(who)>=Settings.MinBounty)then return false end
 local char=who.Character;local hum=char and char:FindFirstChildOfClass('Humanoid');local root=char and char:FindFirstChild('HumanoidRootPart')
 local own=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild('HumanoidRootPart')
 if not hum or hum.Health<=0 or not root or not own or char:FindFirstChildOfClass('ForceField')then return false end
 local delta=root.Position-own.Position
 return Vector3.new(delta.X,0,delta.Z).Magnitude<=math.min(30000,Settings.MaxDist)
end
-- Winter Soul optional target policy END
