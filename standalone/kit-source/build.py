"""Build Kit from the supplied core with explicit Winter lifecycle and requested post-kill policy adapters."""
from pathlib import Path
ROOT=Path(__file__).resolve().parent
REPO=ROOT.parents[1]
def build():
    source=(ROOT/'OriginalCore.luau').read_text()
    def change(old,new):
        nonlocal source
        assert old in source,old[:100]
        source=source.replace(old,new)
    change('local connection=signal:Connect(', 'local connection=Scope:Connect(signal,')
    change('local TweenService         = game:GetService("TweenService")','local TweenService         = Scope.TweenService')
    # Keep the requested passive controls independent of the original hunt/attack loops.
    change('AutoInstinct    = true,','AutoInstinct    = false,\nAutoV3          = true,')
    a=source.index('local v4Last =');b=source.index('local function enablePvP()',a)
    source=source[:a]+(ROOT/'passives.luau').read_text()+source[b:]
    a=source.index('local teleportBootstrapQueued=false');b=source.index('local function cancelServerHop()',a)
    source=source[:a]+(ROOT/'teleport_adapter.luau').read_text()+source[b:]
    change('\nloadConfig()\n', "\nloadConfig()\nSettings.MeleeInterval=.25 -- Darling: fixed Kit melee interval.\nlocal initialTeam=getgenv().WinterSoulKitInitialTeam\nif initialTeam=='Pirates'or initialTeam=='Marines'then Settings.Team=initialTeam end\n")
    change('local function stopAutoBounty()', (ROOT/'water_guard.luau').read_text()+'\n'+(ROOT/'target_policy.luau').read_text()+'\n'+(ROOT/'target_recovery.luau').read_text()+'\n'+(ROOT/'post_kill_policy.luau').read_text()+'\nlocal antiSeat\nlocal function stopAutoBounty()')
    change('STATE.Running = false\nSTATE.Killed', 'STATE.Running = false\nresetKitPostKill()\nif antiSeat then antiSeat.Refresh()end\nrefreshSkillKeepers();releaseKenKey()\nSTATE.Killed')
    change('STATE.Running = true\nqueueTeleportResume()', 'STATE.Running = true\nresetKitPostKill()\nif antiSeat then antiSeat.Refresh()end\nrefreshSkillKeepers()\nif Settings.AutoV4 then pcall(tryActivateV4)end\nqueueTeleportResume()')
    change('local antiSeat=(function()', 'antiSeat=(function()')
    change('if not Settings.AntiSeat or not humanoid', 'if not STATE.Running or not Settings.AntiSeat or not humanoid')
    change('if not Settings.AntiSeat or not character', 'if not STATE.Running or not Settings.AntiSeat or not character')
    change('controller.PerformanceStatus=performance.Status', 'controller.TryV4=tryActivateV4\ncontroller.TryV3=tryActivateV3\ncontroller.PerformanceStatus=performance.Status')
    change('controller.CanAttack=canAttackCurrentTarget', '''controller.CanAttack=canAttackCurrentTarget
controller.SetWaterGuard=setKitWaterGuard
controller.SetPassiveOwner=function(enabled)
STATE.PassivesOwned=enabled==true
kenAttempt,lastBusoAttempt=-math.huge,-math.huge
refreshSkillKeepers()
if enabled then fireBuso();pcall(tryInstinct);if Settings.AutoPvPOnDeath then task.spawn(enablePvP)end end
end
controller.SetCoordinatorResume=function(enabled,settings)
coordinatorResumeEnabled=enabled==true;coordinatorResumeSettings=enabled and table.clone(settings or Settings)or nil
writeRunIntent(STATE.Running)
if enabled then queueTeleportResume()end
end
controller.IsEligible=kitTargetBeforePolicy
controller.CanBoard=canKitBoard
controller.GetTargetFilter=function()return kitTargetPolicy end
controller.SetTargetFilter=function(fn)assert(fn==nil or type(fn)=='function','Expected a target filter');kitTargetPolicy=fn end''')
    change("if key=='GraphicsFlags'then performance.Flags(value)end", "if key=='GraphicsFlags'then performance.Flags(value)end\nif key=='ResumeAfterHop'then writeRunIntent(STATE.Running)end")
    change("key=='AutoBuso'or key=='AutoV4'", "key=='AutoBuso'or key=='AutoV3'or key=='AutoV4'")
    change('controller.GetView=function()', '''controller.DisableKen=function()
Settings.AutoInstinct=false;refreshSkillKeepers();releaseKenKey()
local manager=observationManager()
if manager and type(manager.setActive)=='function'then pcall(function()manager:setActive(false)end)end
if CommE then pcall(function()CommE:FireServer('Ken',false)end)end
saveConfig()
end
controller.GetView=function()''')
    return '-- Original Sweet Bounty Kit core. Rebuild with standalone/kit-source/build.py.\n'+source+'\nreturn createBountyEngine()\n'
if __name__=='__main__':
    (REPO/'modules/supplied/bounty.lua').write_text(build())
    print('Restored supplied Kit hunt, movement, attack, retreat and scan algorithms')
