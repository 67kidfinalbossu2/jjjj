"""Gravity keeps its reviewed adapted hunt core separate from original Kit."""
from pathlib import Path

root = Path(__file__).resolve().parent.parent
source = root / 'standalone/gravity-source'
kit = (source / 'gravity_hunt_core.luau').read_text().rstrip()
kit = kit.removesuffix('return createBountyEngine()') + 'return createBountyEngine(driver)\n'
native = (source / 'src/native_gravity.luau').read_text()
for name in ('modules/supplied/gravity_bounty.lua', 'standalone/Gravity-Bounty.lua'):
    built = (root / name).read_text()
    assert kit in built, f'{name}: shared Kit core drifted'
    assert native in built, f'{name}: native transport drifted'
manual = (root / 'modules/supplied/gravity.lua').read_text()
assert native in manual
assert 'if not driver then\nstartMeleeLockWatcher()' in kit
assert 'driver.Tick(STATE)' in kit
assert 'driver.Tick(STATE)' not in (root/'modules/supplied/bounty.lua').read_text()
print('PASS separate Gravity hunt core, disabled duplicate attack loops and identical native transport')
