-- Winter Soul target recovery BEGIN
-- Preserve a living target briefly through Portal/streaming loss; never count it as a kill.
local recoveryTarget,recoveryAt
local function waitingForKitTarget()
 local who=STATE.Target
 if not STATE.Running or not who or not who.Parent or STATE.Killed[who]then
  recoveryTarget,recoveryAt=nil,nil;STATE.TargetSuspended=nil;return false
 end
 local char=who.Character;local hum=char and char:FindFirstChildOfClass('Humanoid')
 if hum and hum.Health<=0 then recoveryTarget,recoveryAt=nil,nil;STATE.TargetSuspended=nil;return false end
 local temporary=char and char:FindFirstChild('TempSafeZone')
 local unavailable=not char or not char.Parent or not char:FindFirstChild('HumanoidRootPart')or not hum
 local transient=unavailable or(temporary and(not temporary:IsA('BoolValue')or temporary.Value==true))
 if not transient then recoveryTarget,recoveryAt=nil,nil;STATE.TargetSuspended=nil;return false end
 if recoveryTarget~=who then recoveryTarget,recoveryAt=who,tick();recordLog('Target','Waiting briefly for '..who.Name..' to return from a temporary state.')end
 if tick()-recoveryAt>=10 then STATE.TargetSuspended=nil;return false end
 STATE.TargetSuspended=true;STATE.NoTargetSince=nil
 STATE.ScanStatus='Waiting for target to reappear';cleanupMovement()
 return true
end
local kitMainBeforeRecovery,kitScanBeforeRecovery=mainLoop,scanServerPlayers
local kitValidateBeforeRecovery=isTargetValid
isTargetValid=function(who,...)
 if STATE.TargetSuspended and who==STATE.Target then return false end
 return kitValidateBeforeRecovery(who,...)
end
mainLoop=function()if waitingForKitTarget()then return end;return kitMainBeforeRecovery()end
scanServerPlayers=function()if waitingForKitTarget()then return end;return kitScanBeforeRecovery()end
-- Winter Soul target recovery END
